extends RigidBody2D

# ShipView: Rdzeń fizyki statku (RigidBody2D), ładunek/CoM, stany podsystemów i Time Warp.
# Kamera, HUD i rysowanie są wydzielone do ShipCamera, ShipHUD i ShipRenderer.

const ShipCameraScript = preload("res://scripts/ship/ship_camera.gd")
const ShipHUDScript = preload("res://scripts/ship/ship_hud.gd")
const ShipRendererScript = preload("res://scripts/ship/ship_renderer.gd")

@export var thrust_force: float = 420.0
@export var retro_force: float = 320.0
@export var torque_force: float = 4500.0
@export var max_angular_speed: float = 3.2
@export var base_mass: float = 10.0
@export var cargo_mass: float = 8.0

@export var max_fuel: float = 100.0
@export var fuel_burn_rate: float = 5.0
@export var rcs_fuel_rate: float = 1.2
@export var max_temp: float = 100.0
@export var heat_rate: float = 20.0
@export var cool_rate: float = 15.0

@export var random_faults_enabled: bool = true
@export var fault_interval_min: float = 45.0
@export var fault_interval_max: float = 110.0

@export var show_trajectory: bool = true
@export var trajectory_length: float = 80000.0
@export var trajectory_dash_len: float = 40.0
@export var trajectory_gap_len: float = 25.0
@export var trajectory_tick_seconds: float = 15.0

var time_scales: Array[float] = [1.0, 5.0, 20.0, 50.0, 200.0, 500.0]
var time_scale_idx: int = 0

var cam: Camera2D
var hud: CanvasLayer
var renderer: Node2D
var sim: Node

var fuel: float = 100.0
var engine_temp: float = 22.0
var overheat_triggered: bool = false

var cooling_ok: bool = true
var cooling_pressure: float = 100.0
var life_support_ok: bool = true
var oxygen_level: float = 100.0
var reactor_ok: bool = true
var reactor_output: float = 100.0
var rcs_valve_ok: bool = true

var prev_pump_ok: bool = true
var prev_rcs_ok: bool = true
var next_fault_timer: float = 65.0

var thruster_active: bool = false
var retro_active: bool = false

var cargo_slot: int = 0
var cargo_slot_names: Array[String] = ["BRAK", "PRZÓD", "TYŁ LEWO", "TYŁ PRAWO"]
var cargo_slot_rects: Array[Rect2] = [
	Rect2(),
	Rect2(-2, -14, 42, 28),
	Rect2(-44, -28, 38, 24),
	Rect2(-44, 4, 38, 24)
]
var cargo_slot_com: Array[Vector2] = [
	Vector2.ZERO,
	Vector2(18, 0),
	Vector2(-24, -14),
	Vector2(-24, 14)
]

var hotspots: Array[Dictionary] = [
	{"id": "breaker",      "label": "ELEKTRYKA",   "rect": Rect2(46, -34, 34, 68),  "color": Color(1.0, 0.78, 0.2)},
	{"id": "engine",       "label": "SILNIK",      "rect": Rect2(-86, -20, 30, 40), "color": Color(0.95, 0.38, 0.22)},
	{"id": "rcs",          "label": "RCS",         "rect": Rect2(-86, -40, 26, 14), "color": Color(0.35, 0.85, 1.0)},
	{"id": "cooling",      "label": "CHŁODZENIE",  "rect": Rect2(-86, 26, 26, 14),  "color": Color(0.25, 0.75, 0.95)},
	{"id": "reactor",      "label": "REAKTOR",     "rect": Rect2(-52, -40, 26, 14), "color": Color(0.55, 0.95, 0.35)},
	{"id": "life_support", "label": "O2 / LIFE",   "rect": Rect2(10, -40, 28, 14),  "color": Color(0.85, 0.55, 1.0)}
]
var hovered_hotspot_id: String = ""

func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DisplayServer.window_set_position(Vector2i(0, 0))

	sim = get_node_or_null("/root/ShipSimulation")
	Engine.time_scale = 1.0

	gravity_scale = 0.0
	linear_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
	angular_damp = 0.0

	mass = base_mass
	center_of_mass_mode = RigidBody2D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector2.ZERO
	position = Vector2(12550, -180)

	var col = CollisionShape2D.new()
	var rect = RectangleShape2D.new()
	rect.size = Vector2(180, 90)
	col.shape = rect
	add_child(col)

	cam = ShipCameraScript.new()
	cam.global_position = global_position
	add_child(cam)

	renderer = ShipRendererScript.new()
	renderer.ship = self
	add_child(renderer)

	hud = ShipHUDScript.new()
	add_child(hud)
	_connect_hud_signals()

	_update_mass_and_com()
	prev_pump_ok = is_pump_powered()
	prev_rcs_ok = is_rcs_powered()
	renderer.queue_redraw()

func _exit_tree() -> void:
	Engine.time_scale = 1.0

func _connect_hud_signals() -> void:
	cam.lock_changed.connect(hud.set_camera_locked_text)
	hud.cargo_cycle_requested.connect(_cycle_cargo_slot)
	hud.trajectory_toggle_requested.connect(_toggle_trajectory)
	hud.time_warp_cycle_requested.connect(_cycle_time_warp)
	hud.camera_lock_requested.connect(func(): cam.lock_to_ship(global_position))
	hud.refuel_requested.connect(_refuel)
	hud.repair_requested.connect(_repair_system)
	hud.set_trajectory_text(show_trajectory)

func get_camera_zoom() -> float:
	return cam.target_zoom if cam else 0.45

func _repair_system(detail_id: String) -> void:
	if detail_id == "cooling":
		cooling_ok = true
		cooling_pressure = 100.0
	elif detail_id == "life_support":
		life_support_ok = true
		oxygen_level = min(100.0, oxygen_level + 25.0)
	elif detail_id == "reactor":
		reactor_ok = true
		reactor_output = 100.0
	elif detail_id == "rcs":
		rcs_valve_ok = true
	elif detail_id == "engine":
		engine_temp = max(22.0, engine_temp - 25.0)
		overheat_triggered = false

func _trigger_random_fault() -> void:
	var roll = randi() % 5
	if roll == 0:
		cooling_ok = false
	elif roll == 1:
		life_support_ok = false
	elif roll == 2:
		reactor_ok = false
	elif roll == 3:
		rcs_valve_ok = false
	elif roll == 4:
		if not (sim and sim.blow_fuse("fuse_01")):
			cooling_ok = false
	if time_scale_idx > 0:
		_set_time_warp_idx(0)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if cam.handle_mouse_button(event):
			return
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT and cam.is_interior_view():
			var local_pos = to_local(get_global_mouse_position())
			for h in hotspots:
				if h["rect"].has_point(local_pos):
					hud.open_component_panel(h["id"])
					get_viewport().set_input_as_handled()
					return

	elif event is InputEventMouseMotion:
		cam.handle_mouse_motion(event)

	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F:
			cam.lock_to_ship(global_position)
		elif event.keycode == KEY_E:
			hud.close_all_panels()
		elif event.keycode == KEY_C:
			_cycle_cargo_slot()
		elif event.keycode == KEY_T:
			_toggle_trajectory()
		elif event.keycode == KEY_R:
			_refuel()
		elif event.keycode == KEY_PERIOD or event.keycode == KEY_BRACKETRIGHT or event.keycode == KEY_EQUAL or event.keycode == KEY_KP_ADD:
			_set_time_warp_idx(min(time_scales.size() - 1, time_scale_idx + 1))
		elif event.keycode == KEY_COMMA or event.keycode == KEY_BRACKETLEFT or event.keycode == KEY_MINUS or event.keycode == KEY_KP_SUBTRACT:
			_set_time_warp_idx(max(0, time_scale_idx - 1))

func _cycle_time_warp() -> void:
	_set_time_warp_idx((time_scale_idx + 1) % time_scales.size())

func _set_time_warp_idx(idx: int) -> void:
	time_scale_idx = idx
	Engine.time_scale = time_scales[time_scale_idx]
	hud.set_warp_text(time_scales[time_scale_idx])

func _toggle_trajectory() -> void:
	show_trajectory = not show_trajectory
	hud.set_trajectory_text(show_trajectory)
	renderer.queue_redraw()

func set_cargo_slot(slot: int) -> void:
	cargo_slot = clampi(slot, 0, cargo_slot_names.size() - 1)
	_update_mass_and_com()
	hud.set_cargo_text(cargo_slot_names[cargo_slot])
	renderer.queue_redraw()

func _cycle_cargo_slot() -> void:
	set_cargo_slot((cargo_slot + 1) % cargo_slot_names.size())

func _refuel() -> void:
	fuel = max_fuel
	engine_temp = 22.0
	overheat_triggered = false
	oxygen_level = 100.0
	cooling_pressure = 100.0

func _update_mass_and_com() -> void:
	if cargo_slot == 0:
		mass = base_mass
		center_of_mass = Vector2.ZERO
	else:
		mass = base_mass + cargo_mass
		center_of_mass = cargo_slot_com[cargo_slot]

func is_pump_powered() -> bool:
	if not sim:
		return false
	var pump = sim.get_node_or_null("pump_01")
	return pump != null and pump.is_enabled and pump.voltage_in > 0.0 and reactor_output > 20.0

func is_rcs_powered() -> bool:
	if not rcs_valve_ok or not sim:
		return false
	var rcs = sim.get_node_or_null("rcs_01")
	if rcs != null:
		return rcs.is_enabled and rcs.voltage_in > 0.0
	return is_pump_powered()

func _physics_process(delta: float) -> void:
	cam.update_follow(global_position)

	hovered_hotspot_id = ""
	if cam.is_interior_view():
		var local_mouse = to_local(get_global_mouse_position())
		for h in hotspots:
			if h["rect"].has_point(local_mouse):
				hovered_hotspot_id = h["id"]
				break

	if random_faults_enabled:
		next_fault_timer -= delta
		if next_fault_timer <= 0.0:
			_trigger_random_fault()
			next_fault_timer = randf_range(fault_interval_min, fault_interval_max)

	cooling_pressure = min(100.0, cooling_pressure + 4.0 * delta) if cooling_ok else max(15.0, cooling_pressure - 6.0 * delta)
	oxygen_level = min(100.0, oxygen_level + 1.5 * delta) if life_support_ok else max(0.0, oxygen_level - 0.8 * delta)
	reactor_output = min(100.0, reactor_output + 5.0 * delta) if reactor_ok else max(18.0, reactor_output - 7.0 * delta)

	var pump_ok = is_pump_powered()
	var rcs_ok = is_rcs_powered()

	if time_scale_idx > 0 and ((prev_pump_ok and not pump_ok) or (prev_rcs_ok and not rcs_ok)):
		_set_time_warp_idx(0)
	prev_pump_ok = pump_ok
	prev_rcs_ok = rcs_ok

	_process_flight_controls(delta, pump_ok, rcs_ok)

	hud.update_hud(self, cam)
	hud.update_telemetry(pump_ok, rcs_ok, self)
	hud.update_detail_panel(pump_ok, rcs_ok, self)
	renderer.queue_redraw()

func _process_flight_controls(delta: float, pump_ok: bool, rcs_ok: bool) -> void:
	thruster_active = false
	retro_active = false

	var wants_thrust = Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP) or Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)
	var wants_turn = Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_RIGHT)
	var wants_brake = Input.is_key_pressed(KEY_SPACE)

	if time_scale_idx > 0 and (wants_thrust or wants_turn or wants_brake):
		_set_time_warp_idx(0)

	var effective_heat_rate = heat_rate if cooling_ok else heat_rate * 2.5
	var effective_cool_rate = cool_rate if cooling_ok else cool_rate * 0.25

	if pump_ok and fuel > 0.0:
		var forward_input = 0.0
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			forward_input += 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			forward_input -= 0.6

		if forward_input != 0.0:
			var force_dir = Vector2.RIGHT.rotated(rotation) * forward_input * thrust_force
			apply_central_force(force_dir)
			fuel = max(0.0, fuel - abs(forward_input) * fuel_burn_rate * delta)
			engine_temp = min(max_temp, engine_temp + abs(forward_input) * effective_heat_rate * delta)
			thruster_active = forward_input > 0.0
			retro_active = forward_input < 0.0
		else:
			engine_temp = max(22.0, engine_temp - effective_cool_rate * delta)
	else:
		engine_temp = max(22.0, engine_temp - effective_cool_rate * delta)

	if engine_temp < 75.0:
		overheat_triggered = false

	if engine_temp >= max_temp and not overheat_triggered:
		overheat_triggered = true
		if time_scale_idx > 0:
			_set_time_warp_idx(0)
		if sim:
			sim.blow_fuse("fuse_01")

	if rcs_ok and fuel > 0.0:
		var turn_input = 0.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			turn_input += 1.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			turn_input -= 1.0

		if turn_input != 0.0:
			apply_torque(turn_input * torque_force)

	angular_velocity = clamp(angular_velocity, -max_angular_speed, max_angular_speed)

	if wants_brake and rcs_ok and fuel > 0.0:
		var braking = false
		if linear_velocity.length() > 2.0:
			apply_central_force(-linear_velocity.normalized() * retro_force)
			braking = true
		elif linear_velocity.length() > 0.0:
			linear_velocity = Vector2.ZERO

		if abs(angular_velocity) > 0.04:
			apply_torque(-sign(angular_velocity) * torque_force * 0.9)
			braking = true
		elif abs(angular_velocity) > 0.0:
			angular_velocity = 0.0

		if braking:
			fuel = max(0.0, fuel - rcs_fuel_rate * delta)
			retro_active = true
