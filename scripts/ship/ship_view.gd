extends RigidBody2D

# ShipView: Rdzeń fizyki statku (RigidBody2D), ładunek/CoM, sterowanie (klawiatura + kokpit) i Time Warp.
# Kamera, HUD, rysowanie oraz stany podsystemów są w ShipCamera, ShipHUD, ShipRenderer i ShipSimulation.

const ShipCameraScript = preload("res://scripts/ship/ship_camera.gd")
const ShipHUDScript = preload("res://scripts/ship/ship_hud.gd")
const ShipRendererScript = preload("res://scripts/ship/ship_renderer.gd")

@export var thrust_force: float = 95.0
@export var retro_force: float = 90.0
@export var torque_force: float = 3800.0
@export var com_torque_factor: float = 0.35
@export var max_angular_speed: float = 2.8
@export var base_mass: float = 8.0
@export var cargo_mass: float = 0.0

@export var max_fuel: float = 65.0
@export var fuel_burn_rate: float = 0.65
@export var rcs_fuel_rate: float = 0.20
@export var max_temp: float = 95.0
@export var heat_rate: float = 20.0
@export var cool_rate: float = 15.0

@export var fault_frequency: float = 0.40
@export var fault_interval_min: float = 180.0
@export var fault_interval_max: float = 420.0

@export var show_trajectory: bool = true
@export var trajectory_length: float = 250000.0
@export var trajectory_dash_len: float = 80.0
@export var trajectory_gap_len: float = 50.0
@export var trajectory_tick_seconds: float = 25.0

var time_scales: Array[float] = [1.0, 5.0, 25.0, 100.0, 500.0, 1500.0, 3000.0]
var time_scale_idx: int = 0
var warp_factor: float = 1.0

var cam: Camera2D
var hud: CanvasLayer
var renderer: Node2D
var sim: Node
var dock_node: Node

var grav_accel: Vector2 = Vector2.ZERO
var grav_body_name: String = "SOL"

var mining_beam_active: bool = false
var mining_beam_target: Vector2 = Vector2.ZERO
var mining_progress: float = 0.0
var mining_target_desc: String = "CEL: Brak złoża w zasięgu (<= 950 m)"
const MINING_RANGE: float = 950.0

var fuel: float = 100.0
var engine_temp: float = 22.0
var overheat_triggered: bool = false
var jumper_overheat_timer: float = 0.0

var prev_in_danger_zone: bool = false
var planet_hit_cooldown: float = 0.0
var prev_pump_ok: bool = true
var prev_rcs_ok: bool = true
var next_fault_timer: float = 240.0

var thruster_active: bool = false
var retro_active: bool = false
var rcs_firing: bool = false
var sas_mode: int = 0 # 0=OFF, 1=PROGRADE, 2=RETROGRADE
var weapon_armed: bool = false
var aim_world_pos: Vector2 = Vector2.ZERO
var weapon_cooldown: float = 0.0
var is_game_over: bool = false

# Sterowanie z karty Kokpitu (mysz)
var ui_throttle: float = 0.0
var ui_turn_input: float = 0.0
var ui_brake_active: bool = false

var cargo_slot: int = 1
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
	{"id": "life_support", "label": "O2 / LIFE",   "rect": Rect2(10, -40, 28, 14),  "color": Color(0.85, 0.55, 1.0)},
	{"id": "radar",        "label": "RADAR",       "rect": Rect2(10, 26, 28, 14),   "color": Color(0.25, 0.95, 0.65)},
	{"id": "mining",       "label": "GÓRNICTWO",   "rect": Rect2(-52, 26, 28, 14),  "color": Color(1.0, 0.60, 0.20)}
]
var hovered_hotspot_id: String = ""

func _ready() -> void:
	sim = get_node_or_null("/root/ShipSimulation")
	var save_mgr = get_node_or_null("/root/SaveManager")
	if save_mgr:
		fault_frequency = save_mgr.fault_frequency
	Engine.time_scale = 1.0

	gravity_scale = 0.0
	linear_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
	linear_damp = 0.0
	angular_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
	angular_damp = 0.0

	mass = base_mass
	center_of_mass_mode = RigidBody2D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector2.ZERO
	position = Vector2(62750, -320)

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
	hud.set_ship_reference(self)
	_connect_hud_signals()

	sync_ship_stats()
	fuel = max_fuel
	_update_mass_and_com()
	prev_pump_ok = is_pump_powered()
	prev_rcs_ok = is_rcs_powered()
	renderer.queue_redraw()

func _exit_tree() -> void:
	Engine.time_scale = 1.0

func _connect_hud_signals() -> void:
	cam.lock_changed.connect(hud.set_camera_locked_text)
	hud.cargo_panel_requested.connect(func(): hud.open_component_panel("cargo"))
	hud.journal_panel_requested.connect(func(): hud.open_component_panel("journal"))
	hud.trajectory_toggle_requested.connect(_toggle_trajectory)
	hud.time_warp_reset_requested.connect(func(): _set_time_warp_idx(0))
	hud.time_warp_slower_requested.connect(func(): _set_time_warp_idx(max(0, time_scale_idx - 1)))
	hud.time_warp_faster_requested.connect(func(): _set_time_warp_idx(min(time_scales.size() - 1, time_scale_idx + 1)))
	hud.camera_lock_requested.connect(func(): cam.lock_to_ship(global_position))
	hud.sos_requested.connect(_on_sos_requested)
	hud.weapon_toggle_requested.connect(_toggle_weapon_armed)
	hud.sas_toggle_requested.connect(_cycle_sas_mode)
	hud.cockpit_toggle_requested.connect(func(): hud.open_component_panel("cockpit"))
	hud.workshop_toggle_requested.connect(func(): hud.open_component_panel("workshop"))
	hud.automation_toggle_requested.connect(func(): hud.open_component_panel("automation"))
	hud.set_trajectory_text(show_trajectory)
	if sim and sim.has_signal("automation_triggered"):
		sim.automation_triggered.connect(_on_automation_triggered)
	if sim and sim.has_signal("fault_cascaded"):
		sim.fault_cascaded.connect(_on_fault_cascaded)

func _on_fault_cascaded(src_id: String, dst_id: String) -> void:
	if time_scale_idx > 0:
		_set_time_warp_idx(0)
	if hud and hud.has_method("show_alert"):
		hud.show_alert("KASKADA [TIER 3]: %s -> %s! CZAS 1x" % [src_id, dst_id], 5.5)
	var a_mgr = get_node_or_null("/root/AudioManager")
	if a_mgr:
		a_mgr.play_sfx("alarm", 0.85)

func _on_automation_triggered(_rule_label: String, action_id: String) -> void:
	if action_id == "ZRZUĆ_WARP_1X" and time_scale_idx > 0:
		_set_time_warp_idx(0)
	elif action_id == "ZATRZYMAJ_CIĄG":
		ui_throttle = 0.0

func get_camera_zoom() -> float:
	return cam.target_zoom if cam else 0.45

func _is_editor_active(dock: Node = null) -> bool:
	var d = dock if dock else _find_dock_node()
	return d != null and "map_editor" in d and d.map_editor != null and d.map_editor.editor_mode

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if cam.handle_mouse_button(event):
			return
		if _is_editor_active():
			return
		if event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			if cam.is_interior_view():
				var local_pos = to_local(get_global_mouse_position())
				for h in hotspots:
					if h["rect"].has_point(local_pos):
						hud.open_component_panel(h["id"])
						get_viewport().set_input_as_handled()
						return
			elif weapon_armed:
				_fire_kinetic_turret()
				get_viewport().set_input_as_handled()
				return

	elif event is InputEventMouseMotion:
		cam.handle_mouse_motion(event)

	elif event is InputEventKey and event.pressed and not event.echo:
		if _is_editor_active():
			return
		var focus_ctrl = get_viewport().gui_get_focus_owner()
		if focus_ctrl is LineEdit or focus_ctrl is TextEdit:
			return
		if event.keycode == KEY_F:
			cam.lock_to_ship(global_position)
		elif event.keycode == KEY_E:
			hud.close_all_panels()
		elif event.keycode == KEY_K:
			hud.open_component_panel("cockpit")
		elif event.keycode == KEY_L:
			hud.open_component_panel("cargo")
		elif event.keycode == KEY_J:
			hud.open_component_panel("journal")
		elif event.keycode == KEY_M:
			hud.open_component_panel("workshop")
		elif event.keycode == KEY_U:
			hud.open_component_panel("automation")
		elif event.keycode == KEY_G:
			hud.open_component_panel("mining")
		elif event.keycode == KEY_X:
			_toggle_weapon_armed()
		elif event.keycode == KEY_V:
			_cycle_sas_mode()
		elif event.keycode == KEY_T:
			_toggle_trajectory()
		elif event.keycode == KEY_PERIOD or event.keycode == KEY_BRACKETRIGHT or event.keycode == KEY_EQUAL or event.keycode == KEY_KP_ADD:
			_set_time_warp_idx(min(time_scales.size() - 1, time_scale_idx + 1))
		elif event.keycode == KEY_COMMA or event.keycode == KEY_BRACKETLEFT or event.keycode == KEY_MINUS or event.keycode == KEY_KP_SUBTRACT:
			_set_time_warp_idx(max(0, time_scale_idx - 1))

func _cycle_time_warp() -> void:
	_set_time_warp_idx((time_scale_idx + 1) % time_scales.size())

func _set_time_warp_idx(idx: int) -> void:
	time_scale_idx = clampi(idx, 0, time_scales.size() - 1)
	warp_factor = time_scales[time_scale_idx]
	Engine.time_scale = 1.0
	hud.set_warp_text(warp_factor)

func _find_dock_node() -> Node:
	if dock_node and is_instance_valid(dock_node):
		return dock_node
	var p = get_parent()
	if not p:
		return null
	for child in p.get_children():
		if child != self and child.has_method("get_gravity_at"):
			dock_node = child
			return dock_node
	return null

func _toggle_trajectory() -> void:
	show_trajectory = not show_trajectory
	hud.set_trajectory_text(show_trajectory)
	renderer.queue_redraw()

func sync_ship_stats() -> void:
	if not sim or not sim.has_method("get_ship_stats"):
		return
	var stats: Dictionary = sim.get_ship_stats()
	base_mass = stats["base_mass"]
	max_fuel = stats["max_fuel"]
	fuel = min(fuel, max_fuel)
	thrust_force = stats["thrust_force"]
	max_temp = stats["max_temp"]
	sim.hull_max_hp = stats["max_hull"]
	sim.hull_hp = minf(sim.hull_hp, sim.hull_max_hp)
	if renderer:
		var sc: float = stats["hull_scale"]
		renderer.scale = Vector2(sc, sc)
	_update_mass_and_com()

func set_cargo_slot(slot: int, new_cargo_mass: float = 0.0) -> void:
	cargo_slot = clampi(slot, 0, cargo_slot_names.size() - 1)
	cargo_mass = new_cargo_mass if cargo_slot > 0 else 0.0
	_update_mass_and_com()
	renderer.queue_redraw()

func _cycle_sas_mode() -> void:
	sas_mode = (sas_mode + 1) % 3
	var sas_names := ["SAS: WYŁ", "SAS: PROGRADE", "SAS: RETROGRADE"]
	if hud and hud.has_method("show_alert"):
		hud.show_alert(sas_names[sas_mode], 2.0)

func _toggle_weapon_armed() -> void:
	weapon_armed = not weapon_armed

func get_kinetic_muzzle_speed() -> float:
	var lvl: int = sim.module_levels.get("kinetic_turret", 1) if sim else 1
	return 1600.0 + float(lvl - 1) * 300.0

func _fire_kinetic_turret() -> void:
	if not sim or weapon_cooldown > 0.0:
		return
	var dock = _find_dock_node()
	if dock and "docked_index" in dock and dock.docked_index != -1:
		return
	var w_node = sim.get_node_or_null("weapon_01")
	if w_node and w_node.voltage_in <= 0.0:
		if hud and hud.has_method("show_alert"):
			hud.show_alert("DZIAŁKO KINETYCZNE: BRAK ZASILANIA!", 3.0)
		return
	if sim.kinetic_ammo <= 0:
		if hud and hud.has_method("show_alert"):
			hud.show_alert("BRAK AMUNICJI KINETYCZNEJ! KUP NA STACJI [B] LUB STWÓRZ ZE ZŁOMU [M]", 3.5)
		return
	var aim_dir: Vector2 = (get_global_mouse_position() - global_position)
	if aim_dir.length() <= 1.0:
		aim_dir = Vector2.RIGHT.rotated(rotation)
	else:
		aim_dir = aim_dir.normalized()

	var muzzle_spd: float = get_kinetic_muzzle_speed()
	var proj_vel: Vector2 = linear_velocity + aim_dir * muzzle_spd
	if dock and "combat_system" in dock and dock.combat_system:
		dock.combat_system.spawn_player_projectile(global_position + aim_dir * 65.0, proj_vel, 28.0)
	sim.kinetic_ammo -= 1
	weapon_cooldown = 0.32
	engine_temp = minf(max_temp, engine_temp + 3.0)
	apply_central_impulse(-aim_dir * 45.0)
	var audio_mgr = get_node_or_null("/root/AudioManager")
	if audio_mgr:
		audio_mgr.play_sfx("railgun", 0.72)

func add_fuel(amount: float) -> void:
	fuel = clampf(fuel + amount, 0.0, max_fuel)

func _on_sos_requested() -> void:
	if fuel > 0.01:
		return
	fuel = clampf(max_fuel * 0.25, 1.0, max_fuel)
	if sim and sim.has_method("charge_sos_fee"):
		sim.charge_sos_fee(300)
		sim.log_event("SYSTEM", "Wezwano holownik SOS (+25% paliwa, -300 CR)")
	if hud and hud.has_method("show_alert"):
		hud.show_alert("HOLOWNIK SOS: DOSTARCZONO +25% PALIWA (-300 CR)", 5.0)

func _update_mass_and_com() -> void:
	var trade_m: float = sim.get_trade_cargo_mass() if (sim and sim.has_method("get_trade_cargo_mass")) else 0.0
	var payload_m: float = (cargo_mass if cargo_slot > 0 else 0.0) + trade_m
	mass = base_mass + payload_m
	if payload_m <= 0.01 or cargo_slot == 0:
		center_of_mass = Vector2.ZERO
	else:
		var ratio: float = payload_m / mass
		center_of_mass = cargo_slot_com[cargo_slot] * ratio * 2.0

func is_pump_powered() -> bool:
	return sim != null and sim.is_pump_powered()

func is_rcs_powered() -> bool:
	return sim != null and sim.is_rcs_powered()

func _physics_process(delta: float) -> void:
	if is_game_over:
		return
	var dock = _find_dock_node()
	if _is_editor_active(dock):
		linear_velocity = Vector2.ZERO
		angular_velocity = 0.0
		cam.update_follow(global_position)
		renderer.queue_redraw()
		return
	if weapon_cooldown > 0.0:
		weapon_cooldown = maxf(0.0, weapon_cooldown - delta)
	if planet_hit_cooldown > 0.0:
		planet_hit_cooldown = maxf(0.0, planet_hit_cooldown - delta)
	if weapon_armed:
		aim_world_pos = get_global_mouse_position()

	sync_ship_stats()
	cam.update_follow(global_position)

	hovered_hotspot_id = ""
	if cam.is_interior_view():
		var local_mouse = to_local(get_global_mouse_position())
		for h in hotspots:
			if h["rect"].has_point(local_mouse):
				hovered_hotspot_id = h["id"]
				break

	var sim_dt: float = delta * warp_factor
	if fault_frequency > 0.0 and sim:
		next_fault_timer -= sim_dt * fault_frequency
		if next_fault_timer <= 0.0:
			var fault_id = sim.trigger_random_fault()
			if fault_id != "none":
				var was_warping: bool = time_scale_idx > 0
				if was_warping:
					_set_time_warp_idx(0)
				if hud and hud.has_method("show_alert"):
					var names := {
						"cooling": "WYCIEK CHŁODZENIA",
						"life_support": "WYCIEK TLENU (O2)",
						"reactor": "ZACIĘCIE REAKTORA",
						"rcs": "AWARIA SILNIKÓW RCS",
						"fuse": "SPALONY BEZPIECZNIK GŁÓWNY",
						"radar": "AWARIA ANTENY RADARU"
					}
					var fname: String = names.get(fault_id, "AWARIA SYSTEMU")
					var suffix: String = " — ZWOLNIONO CZAS DO 1x!" if was_warping else " — SPRAWDŹ SYSTEMY!"
					hud.show_alert("ALERT: " + fname + suffix, 4.5)
				if sim:
					sim.log_event("FAULT", "Awaria: %s" % fault_id)
				var a_mgr = get_node_or_null("/root/AudioManager")
				if a_mgr:
					a_mgr.play_sfx("alarm", 0.65)
			next_fault_timer = randf_range(fault_interval_min, fault_interval_max)

	var pump_ok = is_pump_powered()
	var rcs_ok = is_rcs_powered()

	if time_scale_idx > 0 and ((prev_pump_ok and not pump_ok) or (prev_rcs_ok and not rcs_ok)):
		_set_time_warp_idx(0)
	prev_pump_ok = pump_ok
	prev_rcs_ok = rcs_ok

	if dock:
		var g_info: Dictionary = dock.get_gravity_at(global_position)
		grav_accel = g_info["accel"]
		grav_body_name = g_info["dominant"]

	var is_docked: bool = (dock != null and "docked_index" in dock and dock.docked_index != -1)

	_process_flight_controls(delta, pump_ok, rcs_ok)
	_process_mining(delta, dock)

	if is_docked:
		linear_velocity = Vector2.ZERO
		angular_velocity = 0.0
	elif warp_factor > 1.0:
		# BUG-04: integruj dokładnie extra_dt = delta * (warp_factor - 1.0), bo RigidBody2D całkuje bazowe 1.0 * delta
		var extra_dt: float = delta * (warp_factor - 1.0)
		var steps: int = clampi(int(ceil(warp_factor * 0.2)), 8, 32)
		var sub_dt: float = extra_dt / float(steps)
		var actual_extra_dt: float = 0.0
		for _i in range(steps):
			if dock:
				var g_step: Dictionary = dock.get_gravity_at(global_position)
				grav_accel = g_step["accel"]
				grav_body_name = g_step["dominant"]
			linear_velocity += grav_accel * sub_dt
			global_position += linear_velocity * sub_dt
			actual_extra_dt += sub_dt
			# BUG-03: kontrola kolizji i bliskości w każdym podkroku warp (brak tunnelingu!)
			if dock and "map_data" in dock and dock.map_data:
				_check_celestial_proximity_and_collision(dock.map_data, dock)
				if is_game_over or time_scale_idx == 0:
					break
		apply_central_force(grav_accel * mass)
		if actual_extra_dt > 0.0:
			if sim and sim.has_method("step_warp"):
				sim.step_warp(actual_extra_dt)
			if dock and dock.has_method("step_world_warp"):
				dock.step_world_warp(actual_extra_dt)
	else:
		apply_central_force(grav_accel * mass)
		if dock and "map_data" in dock and dock.map_data:
			_check_celestial_proximity_and_collision(dock.map_data, dock)

	if sim:
		sim.fuel_percent = (fuel / max_fuel) * 100.0 if max_fuel > 0.0 else 0.0
		if not is_docked and fuel <= 0.01 and not sim.hit_zero_fuel_no_sos:
			sim.hit_zero_fuel_no_sos = true
		var engine_node = sim.get_node_or_null("engine_01")
		if engine_node:
			engine_node.pressure_in = engine_temp

	hud.update_hud(self, cam)
	hud.update_telemetry(pump_ok, rcs_ok, sim, engine_temp)
	renderer.queue_redraw()
	var audio_loop = get_node_or_null("/root/AudioManager")
	if audio_loop:
		audio_loop.update_ship_loops(thruster_active, rcs_firing, mining_beam_active, not is_game_over)

	if sim and not is_game_over:
		var life_n = sim.get_node_or_null("life_support_01")
		if sim.hull_hp <= 0.0:
			is_game_over = true
			hud.show_game_over("ZNISZCZENIE KADŁUBA (0 HP)", sim, dock)
		elif life_n and life_n.pressure_in <= 0.0:
			is_game_over = true
			hud.show_game_over("BRAK TLENU (O2 = 0%)", sim, dock)

func _check_celestial_proximity_and_collision(md, dock: Node) -> void:
	var near_name: String = ""
	var d_star: float = global_position.distance_to(md.star_pos)
	if d_star <= md.star_radius:
		if sim:
			sim.hull_hp = 0.0
		is_game_over = true
		hud.show_game_over("SPALENIE W KORONIE GWIAZDY SOL", sim, dock)
		return
	elif d_star <= md.star_radius * 1.45:
		near_name = "SOL"

	for b in md.bodies:
		var bp: Vector2 = md.get_body_pos(b)
		var r: float = float(b["radius"])
		var d: float = global_position.distance_to(bp)
		if d <= r:
			var spd: float = linear_velocity.length()
			if spd > 35.0:
				if sim:
					sim.hull_hp = 0.0
				is_game_over = true
				hud.show_game_over("ROZBICIE O POWIERZCHNIĘ PLANETY %s" % b["name"], sim, dock)
				return
			elif planet_hit_cooldown <= 0.0:
				planet_hit_cooldown = 1.5
				var n: Vector2 = (global_position - bp).normalized() if d > 1.0 else Vector2.RIGHT
				global_position = bp + n * (r + 16.0)
				linear_velocity = linear_velocity.bounce(n) * 0.35
				if sim:
					sim.apply_hull_damage(25.0)
				if hud and hud.has_method("show_alert"):
					hud.show_alert("ZDERZENIE Z PLANETĄ %s! (-25 HP)" % b["name"], 4.5)
				return
		elif d <= r * 1.65:
			near_name = str(b["name"])

	for m in md.moons:
		var mp: Vector2 = md.get_moon_pos(m)
		var mr: float = float(m["radius"])
		var dm: float = global_position.distance_to(mp)
		if dm <= mr:
			if linear_velocity.length() > 35.0:
				if sim:
					sim.hull_hp = 0.0
				is_game_over = true
				hud.show_game_over("ROZBICIE O KSIĘŻYC %s" % m["name"], sim, dock)
				return
			elif planet_hit_cooldown <= 0.0:
				planet_hit_cooldown = 1.5
				var mn: Vector2 = (global_position - mp).normalized() if dm > 1.0 else Vector2.RIGHT
				global_position = mp + mn * (mr + 14.0)
				linear_velocity = linear_velocity.bounce(mn) * 0.35
				if sim:
					sim.apply_hull_damage(20.0)
				if hud and hud.has_method("show_alert"):
					hud.show_alert("ZDERZENIE Z KSIĘŻYCEM %s! (-20 HP)" % m["name"], 4.5)
				return
		elif dm <= mr * 1.8:
			near_name = str(m["name"])

	var in_danger: bool = not near_name.is_empty()
	if in_danger and not prev_in_danger_zone and time_scale_idx > 0:
		_set_time_warp_idx(0)
		if hud and hud.has_method("show_alert"):
			hud.show_alert("UWAGA! BLISKO %s — ZWOLNIONO CZAS DO 1x!" % near_name, 4.5)
	prev_in_danger_zone = in_danger

func _process_mining(delta: float, dock: Node) -> void:
	mining_beam_active = false
	if not sim or not dock or not ("map_data" in dock):
		return
	var nearest: Dictionary = dock.map_data.find_nearest_mining_node(global_position, MINING_RANGE)
	if nearest.is_empty():
		mining_target_desc = "CEL: Brak złoża w zasięgu (<= 950 m)"
		mining_progress = 0.0
		return

	var m_node: Dictionary = nearest["node"]
	var kind_txt: String = "RUDA (MET)" if m_node["kind"] == "ore" else "ZŁOM"
	mining_target_desc = "CEL: %s | %.0f m | Pozostało: %d" % [kind_txt, nearest["dist"], int(m_node["amount"])]

	var sys_m = sim.get_node_or_null("mining_01")
	if not sys_m or not sys_m.is_enabled or sys_m.voltage_in <= 0.0 or sys_m.fault_state != 0:
		return

	if m_node["kind"] == "ore":
		var stats: Dictionary = sim.get_ship_stats()
		var cur_m: float = cargo_mass + sim.get_trade_cargo_mass()
		if cur_m + 1.5 > float(stats["cargo_capacity"]):
			sys_m.is_enabled = false
			mining_progress = 0.0
			mining_target_desc = "ŁADOWNIA PEŁNA — LASER WYŁĄCZONY!"
			return

	mining_beam_active = true
	mining_beam_target = m_node["pos"]
	engine_temp = minf(max_temp, engine_temp + 4.5 * delta)
	var lvl: int = sim.module_levels.get("mining_laser", 1)
	var eff: float = sim.get_module_efficiency("mining_01")
	mining_progress += delta * (0.35 + 0.15 * float(lvl - 1)) * eff
	if mining_progress >= 1.0:
		mining_progress = 0.0
		m_node["amount"] = int(m_node["amount"]) - 1
		if m_node["kind"] == "scrap":
			sim.scrap_parts += 1
			sim.total_mined_tons += 1.0
		else:
			sim.trade_cargo["MET"] = int(sim.trade_cargo.get("MET", 0)) + 1
			sim.total_mined_tons += 1.5
		if sim.total_mined_tons >= 100.0 and sim.has_method("unlock_achievement"):
			sim.unlock_achievement("miner_100")

func _process_flight_controls(delta: float, pump_ok: bool, rcs_ok: bool) -> void:
	thruster_active = false
	retro_active = false
	rcs_firing = false

	var forward_input: float = ui_throttle
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		forward_input = 1.0
	elif Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		forward_input = -0.6

	var turn_input: float = ui_turn_input
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		turn_input = 1.0
	elif Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		turn_input = -1.0

	var wants_brake: bool = ui_brake_active or Input.is_key_pressed(KEY_SPACE)

	if time_scale_idx > 0 and (abs(forward_input) > 0.01 or abs(turn_input) > 0.01 or wants_brake):
		_set_time_warp_idx(0)

	var heat_mult: float = sim.get_heat_multiplier() if sim else 1.0
	var cool_mult: float = sim.get_cool_multiplier() if sim else 1.0
	var effective_heat_rate = heat_rate * heat_mult
	var effective_cool_rate = cool_rate * cool_mult

	if pump_ok and fuel > 0.0 and abs(forward_input) > 0.01:
		var eng_eff: float = sim.get_module_efficiency("engine_01") if sim else 1.0
		var force_dir = Vector2.RIGHT.rotated(rotation) * forward_input * thrust_force * eng_eff
		apply_central_force(force_dir)
		if abs(center_of_mass.y) > 0.2:
			apply_torque(forward_input * thrust_force * eng_eff * center_of_mass.y * com_torque_factor)
		fuel = max(0.0, fuel - abs(forward_input) * fuel_burn_rate * delta)
		engine_temp = min(max_temp, engine_temp + abs(forward_input) * effective_heat_rate * delta)
		thruster_active = forward_input > 0.0
		retro_active = forward_input < 0.0
	else:
		engine_temp = max(22.0, engine_temp - effective_cool_rate * delta)

	if engine_temp < 75.0:
		overheat_triggered = false
	if engine_temp < max_temp - 5.0:
		jumper_overheat_timer = maxf(0.0, jumper_overheat_timer - delta)

	if engine_temp >= max_temp:
		if sim and sim.fuse_jumper_active:
			jumper_overheat_timer += delta
			sim.hull_hp = maxf(0.0, sim.hull_hp - 4.0 * delta)
			var eng_n = sim.get_node_or_null("engine_01")
			if eng_n:
				eng_n.apply_damage(6.0 * delta)
			if not overheat_triggered:
				overheat_triggered = true
				if time_scale_idx > 0:
					_set_time_warp_idx(0)
				if hud and hud.has_method("show_alert"):
					hud.show_alert("ALERT: PRZEGRZANIE NA ZWORCE — USZKODZENIA SILNIKA I KADŁUBA!", 5.0)
			if jumper_overheat_timer >= 3.5:
				sim.fuse_jumper_active = false
				sim.propagate_voltage()
				jumper_overheat_timer = 0.0
				if hud and hud.has_method("show_alert"):
					hud.show_alert("ZWORKA STOPIONA! ODCIĘTO ZASILANIE SILNIKA!", 5.0)
		elif not overheat_triggered:
			overheat_triggered = true
			if time_scale_idx > 0:
				_set_time_warp_idx(0)
			if sim:
				sim.blow_fuse("fuse_01")
			if hud and hud.has_method("show_alert"):
				hud.show_alert("ALERT: PRZEGRZANIE SILNIKA — SPALONY BEZPIECZNIK! CZAS 1x", 5.0)

	if rcs_ok and fuel > 0.0:
		if abs(turn_input) > 0.01:
			apply_torque(turn_input * torque_force)
			rcs_firing = true
		elif sas_mode > 0 and linear_velocity.length() > 1.5:
			var target_ang: float = linear_velocity.angle() if sas_mode == 1 else (-linear_velocity).angle()
			var ang_diff: float = wrapf(target_ang - rotation, -PI, PI)
			var cmd: float = clampf(ang_diff * 2.2 - angular_velocity * 0.9, -1.0, 1.0)
			if absf(ang_diff) > 0.04 or absf(angular_velocity) > 0.08:
				apply_torque(cmd * torque_force)
				fuel = max(0.0, fuel - absf(cmd) * rcs_fuel_rate * 0.35 * delta)
				rcs_firing = absf(cmd) > 0.08

	angular_velocity = clamp(angular_velocity, -max_angular_speed, max_angular_speed)

	if wants_brake and rcs_ok and fuel > 0.0:
		var braking = false
		if linear_velocity.length() > 2.0:
			apply_central_force(-linear_velocity.normalized() * retro_force)
			braking = true
			rcs_firing = true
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
