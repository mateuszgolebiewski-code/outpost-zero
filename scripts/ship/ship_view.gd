extends RigidBody2D

# ShipView: Pełny rig 2D (1920x1080), czysta fizyka newtonowska w skali Układu Słonecznego,
# kamera z zoomem, panningiem (MMB) i blokadą [F], Time Warp w dwie strony (,/. lub [/]) do 500x
# z automatycznym zrzutem do 1x przy dowolnej awarii, 6 klikalnych systemów statku
# (hotspoty po przybliżeniu >= 1.2x), losowe awarie oraz dolny panel telemetryczny.

const INTERIOR_ZOOM_THRESHOLD: float = 1.2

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

# Losowe awarie w trakcie lotu (w sekundach czasu gry)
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
var target_zoom: float = 0.45
var min_zoom: float = 0.012
var max_zoom: float = 2.0
var camera_locked: bool = true
var is_panning: bool = false

# Parametry fizyczne i stany systemów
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

# 6 klikalnych komponentów na kadłubie (widoczne przy zoom >= 1.2x)
var hotspots: Array[Dictionary] = [
	{"id": "breaker",      "label": "ELEKTRYKA",   "rect": Rect2(46, -34, 34, 68),  "color": Color(1.0, 0.78, 0.2)},
	{"id": "engine",       "label": "SILNIK",      "rect": Rect2(-86, -20, 30, 40), "color": Color(0.95, 0.38, 0.22)},
	{"id": "rcs",          "label": "RCS",         "rect": Rect2(-86, -40, 26, 14), "color": Color(0.35, 0.85, 1.0)},
	{"id": "cooling",      "label": "CHŁODZENIE",  "rect": Rect2(-86, 26, 26, 14),  "color": Color(0.25, 0.75, 0.95)},
	{"id": "reactor",      "label": "REAKTOR",     "rect": Rect2(-52, -40, 26, 14), "color": Color(0.55, 0.95, 0.35)},
	{"id": "life_support", "label": "O2 / LIFE",   "rect": Rect2(10, -40, 28, 14),  "color": Color(0.85, 0.55, 1.0)}
]
var hovered_hotspot_id: String = ""

var sim: Node
var thruster_active: bool = false
var retro_active: bool = false
var ui_layer: CanvasLayer
var hud_label: Label
var fuel_bar: ProgressBar
var temp_bar: ProgressBar
var cargo_btn: Button
var traj_btn: Button
var warp_btn: Button
var cam_btn: Button

# Dolny pasek telemetryczny
var sys_bar: Panel
var sys_indicators: Dictionary = {}

# Panele inspekcyjne poszczególnych systemów
var breaker_panel: Control
var detail_panel: Panel
var detail_title: Label
var detail_body: Label
var detail_repair_btn: Button
var active_detail_id: String = ""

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

	cam = Camera2D.new()
	cam.top_level = true
	cam.ignore_rotation = true
	cam.global_position = global_position
	cam.zoom = Vector2(target_zoom, target_zoom)
	cam.position_smoothing_enabled = false
	add_child(cam)

	_build_hud()
	_build_bottom_telemetry_bar()
	_build_component_panels()
	_update_mass_and_com()
	prev_pump_ok = _is_pump_powered()
	prev_rcs_ok = _is_rcs_powered()
	queue_redraw()

func _exit_tree() -> void:
	Engine.time_scale = 1.0

func _build_hud() -> void:
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)

	hud_label = Label.new()
	hud_label.position = Vector2(20, 16)
	ui_layer.add_child(hud_label)

	var fuel_lbl = Label.new()
	fuel_lbl.text = "PALIWO:"
	fuel_lbl.position = Vector2(20, 92)
	ui_layer.add_child(fuel_lbl)

	fuel_bar = ProgressBar.new()
	fuel_bar.position = Vector2(100, 92)
	fuel_bar.size = Vector2(160, 22)
	fuel_bar.max_value = max_fuel
	fuel_bar.value = fuel
	ui_layer.add_child(fuel_bar)

	var temp_lbl = Label.new()
	temp_lbl.text = "TEMP:"
	temp_lbl.position = Vector2(20, 122)
	ui_layer.add_child(temp_lbl)

	temp_bar = ProgressBar.new()
	temp_bar.position = Vector2(100, 122)
	temp_bar.size = Vector2(160, 22)
	temp_bar.max_value = max_temp
	temp_bar.value = engine_temp
	ui_layer.add_child(temp_bar)

	cargo_btn = Button.new()
	cargo_btn.text = "[C] ŁADUNEK: BRAK"
	cargo_btn.position = Vector2(20, 158)
	cargo_btn.size = Vector2(240, 32)
	cargo_btn.pressed.connect(_cycle_cargo_slot)
	ui_layer.add_child(cargo_btn)

	traj_btn = Button.new()
	traj_btn.text = "[T] TOR LOTU: " + ("WŁ" if show_trajectory else "WYŁ")
	traj_btn.position = Vector2(20, 194)
	traj_btn.size = Vector2(240, 32)
	traj_btn.pressed.connect(_toggle_trajectory)
	ui_layer.add_child(traj_btn)

	warp_btn = Button.new()
	warp_btn.text = "[, / .] CZAS: 1x"
	warp_btn.position = Vector2(20, 230)
	warp_btn.size = Vector2(240, 32)
	warp_btn.pressed.connect(_cycle_time_warp)
	ui_layer.add_child(warp_btn)

	cam_btn = Button.new()
	cam_btn.text = "[F] KAMERA: ZABLOKOWANA"
	cam_btn.position = Vector2(20, 266)
	cam_btn.size = Vector2(240, 32)
	cam_btn.pressed.connect(_lock_camera_to_ship)
	ui_layer.add_child(cam_btn)

	var refuel_btn = Button.new()
	refuel_btn.text = "[R] ZATANKUJ (100%)"
	refuel_btn.position = Vector2(20, 302)
	refuel_btn.size = Vector2(240, 32)
	refuel_btn.pressed.connect(_refuel)
	ui_layer.add_child(refuel_btn)

func _build_bottom_telemetry_bar() -> void:
	sys_bar = Panel.new()
	sys_bar.anchor_left = 0.0
	sys_bar.anchor_right = 1.0
	sys_bar.anchor_top = 1.0
	sys_bar.anchor_bottom = 1.0
	sys_bar.offset_top = -68
	sys_bar.offset_bottom = 0
	ui_layer.add_child(sys_bar)

	var keys = [
		["pwr",     "BUS / PWR"],
		["reactor", "REACTOR"],
		["engine",  "MAIN DRV"],
		["rcs",     "RCS THR"],
		["cooling", "COOLING"],
		["life",    "O2 / LIFE"]
	]
	var x_pos = 24
	for pair in keys:
		var lbl = Label.new()
		lbl.position = Vector2(x_pos, 14)
		lbl.text = pair[1] + "\n--"
		sys_bar.add_child(lbl)
		sys_indicators[pair[0]] = lbl
		x_pos += 190

func _build_component_panels() -> void:
	var panel_scene = load("res://scenes/panels/panel_breaker_box.tscn")
	if panel_scene:
		breaker_panel = panel_scene.instantiate()
	else:
		var panel_script = load("res://scripts/panels/panel_breaker_box.gd")
		if panel_script:
			breaker_panel = Control.new()
			breaker_panel.set_script(panel_script)

	if breaker_panel:
		breaker_panel.anchor_left = 1.0
		breaker_panel.anchor_right = 1.0
		breaker_panel.offset_left = -380
		breaker_panel.offset_right = -20
		breaker_panel.offset_top = 40
		breaker_panel.offset_bottom = 380
		breaker_panel.visible = false
		if breaker_panel.has_signal("close_requested"):
			breaker_panel.close_requested.connect(_close_all_panels)
		ui_layer.add_child(breaker_panel)

	detail_panel = Panel.new()
	detail_panel.anchor_left = 1.0
	detail_panel.anchor_right = 1.0
	detail_panel.offset_left = -380
	detail_panel.offset_right = -20
	detail_panel.offset_top = 40
	detail_panel.offset_bottom = 250
	detail_panel.visible = false
	ui_layer.add_child(detail_panel)

	detail_title = Label.new()
	detail_title.position = Vector2(14, 12)
	detail_panel.add_child(detail_title)

	detail_body = Label.new()
	detail_body.position = Vector2(14, 48)
	detail_panel.add_child(detail_body)

	detail_repair_btn = Button.new()
	detail_repair_btn.text = "NAPRAW / RESETUJ"
	detail_repair_btn.position = Vector2(14, 152)
	detail_repair_btn.size = Vector2(180, 36)
	detail_repair_btn.pressed.connect(_repair_active_detail)
	detail_panel.add_child(detail_repair_btn)

	var close_btn = Button.new()
	close_btn.text = "ZAMKNIJ [E]"
	close_btn.position = Vector2(210, 152)
	close_btn.size = Vector2(130, 36)
	close_btn.pressed.connect(_close_all_panels)
	detail_panel.add_child(close_btn)

func _close_all_panels() -> void:
	if breaker_panel: breaker_panel.visible = false
	if detail_panel: detail_panel.visible = false
	active_detail_id = ""

func _open_component_panel(id: String) -> void:
	if id == "breaker":
		var was_open = breaker_panel and breaker_panel.visible
		_close_all_panels()
		if not was_open and breaker_panel:
			breaker_panel.visible = true
		return

	var was_same = (active_detail_id == id and detail_panel.visible)
	_close_all_panels()
	if was_same:
		return

	active_detail_id = id
	detail_panel.visible = true

func _repair_active_detail() -> void:
	if active_detail_id == "cooling":
		cooling_ok = true
		cooling_pressure = 100.0
	elif active_detail_id == "life_support":
		life_support_ok = true
		oxygen_level = min(100.0, oxygen_level + 25.0)
	elif active_detail_id == "reactor":
		reactor_ok = true
		reactor_output = 100.0
	elif active_detail_id == "rcs":
		rcs_valve_ok = true
	elif active_detail_id == "engine":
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
	# Natychmiastowy powrót prędkości czasu do 1x przy wystąpieniu awarii
	if time_scale_idx > 0:
		_set_time_warp_idx(0)

func _lock_camera_to_ship() -> void:
	camera_locked = true
	is_panning = false
	cam.global_position = global_position
	_update_cam_button()

func _update_cam_button() -> void:
	if cam_btn:
		cam_btn.text = "[F] KAMERA: " + ("ZABLOKOWANA" if camera_locked else "WOLNA (Wyśrodkuj)")

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_MIDDLE:
			is_panning = event.pressed
			if is_panning and camera_locked:
				camera_locked = false
				_update_cam_button()
		elif event.pressed:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				target_zoom = clamp(target_zoom * 1.22, min_zoom, max_zoom)
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				target_zoom = clamp(target_zoom / 1.22, min_zoom, max_zoom)
			elif event.button_index == MOUSE_BUTTON_LEFT and target_zoom >= INTERIOR_ZOOM_THRESHOLD:
				var local_pos = to_local(get_global_mouse_position())
				for h in hotspots:
					if h["rect"].has_point(local_pos):
						_open_component_panel(h["id"])
						get_viewport().set_input_as_handled()
						return

	elif event is InputEventMouseMotion and is_panning:
		cam.global_position -= event.relative / cam.zoom

	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F:
			_lock_camera_to_ship()
		elif event.keycode == KEY_E:
			_close_all_panels()
		elif event.keycode == KEY_C:
			_cycle_cargo_slot()
		elif event.keycode == KEY_T:
			_toggle_trajectory()
		elif event.keycode == KEY_R:
			_refuel()
		# Przyspieszanie czasu: kropka (.), prawy nawias (]), plus (+)
		elif event.keycode == KEY_PERIOD or event.keycode == KEY_BRACKETRIGHT or event.keycode == KEY_EQUAL or event.keycode == KEY_KP_ADD:
			_set_time_warp_idx(min(time_scales.size() - 1, time_scale_idx + 1))
		# Zwalnianie czasu: przecinek (,), lewy nawias ([), minus (-)
		elif event.keycode == KEY_COMMA or event.keycode == KEY_BRACKETLEFT or event.keycode == KEY_MINUS or event.keycode == KEY_KP_SUBTRACT:
			_set_time_warp_idx(max(0, time_scale_idx - 1))

func _cycle_time_warp() -> void:
	_set_time_warp_idx((time_scale_idx + 1) % time_scales.size())

func _set_time_warp_idx(idx: int) -> void:
	time_scale_idx = idx
	Engine.time_scale = time_scales[time_scale_idx]
	if warp_btn:
		warp_btn.text = "[, / .] CZAS: " + str(int(time_scales[time_scale_idx])) + "x"

func _toggle_trajectory() -> void:
	show_trajectory = not show_trajectory
	if traj_btn:
		traj_btn.text = "[T] TOR LOTU: " + ("WŁ" if show_trajectory else "WYŁ")
	queue_redraw()

func _cycle_cargo_slot() -> void:
	cargo_slot = (cargo_slot + 1) % cargo_slot_names.size()
	_update_mass_and_com()
	if cargo_btn:
		cargo_btn.text = "[C] ŁADUNEK: " + cargo_slot_names[cargo_slot]
	queue_redraw()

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

func _is_pump_powered() -> bool:
	if not sim:
		return false
	var pump = sim.get_node_or_null("pump_01")
	return pump != null and pump.is_enabled and pump.voltage_in > 0.0 and reactor_output > 20.0

func _is_rcs_powered() -> bool:
	if not rcs_valve_ok:
		return false
	if not sim:
		return false
	var rcs = sim.get_node_or_null("rcs_01")
	if rcs != null:
		return rcs.is_enabled and rcs.voltage_in > 0.0
	return _is_pump_powered()

func _physics_process(delta: float) -> void:
	cam.zoom = cam.zoom.lerp(Vector2(target_zoom, target_zoom), 0.15)
	if camera_locked:
		cam.global_position = global_position

	hovered_hotspot_id = ""
	if target_zoom >= INTERIOR_ZOOM_THRESHOLD:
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

	if cooling_ok:
		cooling_pressure = min(100.0, cooling_pressure + 4.0 * delta)
	else:
		cooling_pressure = max(15.0, cooling_pressure - 6.0 * delta)

	if life_support_ok:
		oxygen_level = min(100.0, oxygen_level + 1.5 * delta)
	else:
		oxygen_level = max(0.0, oxygen_level - 0.8 * delta)

	if reactor_ok:
		reactor_output = min(100.0, reactor_output + 5.0 * delta)
	else:
		reactor_output = max(18.0, reactor_output - 7.0 * delta)

	var pump_ok = _is_pump_powered()
	var rcs_ok = _is_rcs_powered()

	# Zrzut czasu do 1x przy utracie zasilania napędu lub RCS (np. awaria obwodu)
	if time_scale_idx > 0 and ((prev_pump_ok and not pump_ok) or (prev_rcs_ok and not rcs_ok)):
		_set_time_warp_idx(0)
	prev_pump_ok = pump_ok
	prev_rcs_ok = rcs_ok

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
			var brake_dir = -linear_velocity.normalized()
			apply_central_force(brake_dir * retro_force)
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

	_update_hud(pump_ok, rcs_ok)
	_update_telemetry_bar(pump_ok, rcs_ok)
	_update_detail_panel(pump_ok, rcs_ok)
	queue_redraw()

func _update_hud(_pump_ok: bool, _rcs_ok: bool) -> void:
	var view_mode = "WNĘTRZE (LPM w komponent)" if target_zoom >= INTERIOR_ZOOM_THRESHOLD else "NAWIGACJA (MMB przesuń | F centruj)"
	hud_label.text = (
		"OUTPOST ZERO | Tryb: " + view_mode + " | Zoom: " + str(snapped(target_zoom, 0.01)) + "x\n"
		+ "Prędkość: " + str(snapped(linear_velocity.length(), 0.1))
		+ " | Masa: " + str(snapped(mass, 0.1)) + " t"
		+ " | CoM: (" + str(int(center_of_mass.x)) + ", " + str(int(center_of_mass.y)) + ")"
	)
	fuel_bar.value = fuel
	temp_bar.value = engine_temp

func _set_indicator(key: String, title: String, value_str: String, color: Color) -> void:
	var lbl: Label = sys_indicators.get(key)
	if lbl:
		lbl.text = title + "\n" + value_str
		lbl.modulate = color

func _update_telemetry_bar(pump_ok: bool, rcs_ok: bool) -> void:
	var c_ok = Color(0.35, 0.95, 0.45)
	var c_warn = Color(1.0, 0.78, 0.25)
	var c_bad = Color(1.0, 0.3, 0.25)

	_set_indicator("pwr", "BUS / PWR", "OK" if (pump_ok and reactor_output > 40.0) else "WARN", c_ok if pump_ok else c_bad)
	_set_indicator("reactor", "REACTOR", str(int(reactor_output)) + "%", c_ok if reactor_output > 70.0 else (c_warn if reactor_output > 35.0 else c_bad))
	_set_indicator("engine", "MAIN DRV", str(int(engine_temp)) + "°C", c_ok if engine_temp < 70.0 else (c_warn if engine_temp < 90.0 else c_bad))
	_set_indicator("rcs", "RCS THR", "NOMINAL" if rcs_ok else "CHECK", c_ok if rcs_ok else c_bad)
	_set_indicator("cooling", "COOLING", str(int(cooling_pressure)) + "%", c_ok if cooling_pressure > 70.0 else (c_warn if cooling_pressure > 40.0 else c_bad))
	_set_indicator("life", "O2 / LIFE", str(int(oxygen_level)) + "%", c_ok if oxygen_level > 65.0 else (c_warn if oxygen_level > 30.0 else c_bad))

func _update_detail_panel(pump_ok: bool, rcs_ok: bool) -> void:
	if not detail_panel or not detail_panel.visible:
		return

	if active_detail_id == "engine":
		detail_title.text = "SILNIK GŁÓWNY / NAPĘD"
		detail_body.text = (
			"Zasilanie pompy: " + ("OK" if pump_ok else "BRAK") + "\n"
			+ "Temperatura: " + str(snapped(engine_temp, 0.1)) + " / " + str(int(max_temp)) + " °C\n"
			+ "Paliwo: " + str(snapped(fuel, 0.1)) + " %"
		)
	elif active_detail_id == "rcs":
		detail_title.text = "SYSTEM MANEWROWY RCS"
		detail_body.text = (
			"Zawór RCS: " + ("OK" if rcs_valve_ok else "ZACIĘTY / AWARIA") + "\n"
			+ "Zasilanie: " + ("OK" if rcs_ok else "OFFLINE") + "\n"
			+ "Obrót: " + str(snapped(angular_velocity, 0.01)) + " rad/s"
		)
	elif active_detail_id == "cooling":
		detail_title.text = "UKŁAD CHŁODZENIA"
		detail_body.text = (
			"Pompa chłodziwa: " + ("OK" if cooling_ok else "SPADEK CIŚNIENIA") + "\n"
			+ "Ciśnienie obiegu: " + str(int(cooling_pressure)) + " %\n"
			+ "Wpływ: " + ("1.0x" if cooling_ok else "2.5x") + " grzanie silnika"
		)
	elif active_detail_id == "reactor":
		detail_title.text = "REAKTOR GŁÓWNY"
		detail_body.text = (
			"Stan prętów: " + ("STABILNY" if reactor_ok else "SPADEK MOCY") + "\n"
			+ "Moc wyjściowa: " + str(int(reactor_output)) + " %\n"
			+ "(Poniżej 20% odcina napęd)"
		)
	elif active_detail_id == "life_support":
		detail_title.text = "PODTRZYMYWANIE ŻYCIA (O2)"
		detail_body.text = (
			"Filtr / zawór O2: " + ("OK" if life_support_ok else "WYCIEK / USTERKA") + "\n"
			+ "Poziom tlenu: " + str(int(oxygen_level)) + " %"
		)

func _draw_dashed_line(from: Vector2, to: Vector2, color: Color, width: float, dash_len: float, gap_len: float) -> void:
	var diff = to - from
	var total_len = diff.length()
	if total_len <= 0.001:
		return
	var dir = diff / total_len
	var step = dash_len + gap_len
	var d = 0.0
	while d < total_len:
		var seg_end = min(d + dash_len, total_len)
		draw_line(from + dir * d, from + dir * seg_end, color, width)
		d += step

func _draw() -> void:
	var font = ThemeDB.fallback_font
	var speed = linear_velocity.length()
	if show_trajectory and speed > 1.5:
		var local_dir = linear_velocity.normalized().rotated(-rotation)
		var end_pt = local_dir * trajectory_length
		var line_color = Color(0.35, 0.9, 1.0, 0.65)
		var inv_zoom = clamp(1.0 / max(target_zoom, 0.012), 1.0, 28.0)
		_draw_dashed_line(Vector2.ZERO, end_pt, line_color, 1.8 * inv_zoom, trajectory_dash_len * inv_zoom, trajectory_gap_len * inv_zoom)

		var tick_dist = speed * trajectory_tick_seconds
		if tick_dist >= 200.0:
			var dist = tick_dist
			while dist <= trajectory_length:
				draw_arc(local_dir * dist, 6.0 * inv_zoom, 0.0, TAU, 16, Color(0.35, 0.9, 1.0, 0.85), 1.5 * inv_zoom)
				dist += tick_dist

	draw_rect(Rect2(-90, -45, 180, 90), Color(0.24, 0.27, 0.28), true)
	draw_rect(Rect2(-90, -45, 180, 90), Color(0.65, 0.72, 0.74), false, 2.0)

	draw_rect(Rect2(55, -28, 28, 56), Color(0.18, 0.38, 0.48), true)
	draw_rect(Rect2(-50, -32, 95, 64), Color(0.15, 0.16, 0.17), true)

	for i in range(1, cargo_slot_rects.size()):
		draw_rect(cargo_slot_rects[i], Color(0.35, 0.38, 0.4, 0.5), false, 1.0)

	if cargo_slot > 0:
		var r = cargo_slot_rects[cargo_slot]
		draw_rect(r, Color(0.82, 0.52, 0.18), true)
		draw_rect(r, Color(1.0, 0.85, 0.5), false, 1.5)

	var led_color = Color(0.2, 0.95, 0.2) if _is_pump_powered() else Color(0.95, 0.2, 0.2)
	draw_circle(Vector2(-72, 0), 8.0, led_color)

	if target_zoom >= INTERIOR_ZOOM_THRESHOLD:
		for h in hotspots:
			var r: Rect2 = h["rect"]
			var c: Color = h["color"]
			var is_hovered = (hovered_hotspot_id == h["id"])
			var fill_alpha = 0.38 if is_hovered else 0.14
			var border_width = 2.5 if is_hovered else 1.2

			draw_rect(r, Color(c.r, c.g, c.b, fill_alpha), true)
			draw_rect(r, Color(c.r, c.g, c.b, 0.95 if is_hovered else 0.65), false, border_width)

			if is_hovered:
				draw_string(font, r.position + Vector2(-4, -6), h["label"] + " [LPM]", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 1.0, 1.0))

	if thruster_active:
		var t = clamp((engine_temp - 22.0) / (max_temp - 22.0), 0.0, 1.0)
		var flame_color = Color(0.3, 0.8, 1.0, 0.9).lerp(Color(1.0, 0.25, 0.1, 0.95), t)
		var flame = PackedVector2Array([
			Vector2(-92, -18),
			Vector2(-135 - randf() * 18.0, 0),
			Vector2(-92, 18)
		])
		draw_colored_polygon(flame, flame_color)

	if retro_active:
		var rcs_color = Color(0.85, 0.95, 1.0, 0.75)
		draw_circle(Vector2(92, -30), 4.0 + randf() * 3.0, rcs_color)
		draw_circle(Vector2(92, 30), 4.0 + randf() * 3.0, rcs_color)

	var c = center_of_mass
	draw_line(c + Vector2(-8, 0), c + Vector2(8, 0), Color(1.0, 0.9, 0.1), 2.0)
	draw_line(c + Vector2(0, -8), c + Vector2(0, 8), Color(1.0, 0.9, 0.1), 2.0)
	draw_circle(c, 3.0, Color(1.0, 0.9, 0.1))
