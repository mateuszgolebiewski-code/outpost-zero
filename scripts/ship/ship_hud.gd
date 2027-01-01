extends CanvasLayer

# ShipHUD: Warstwa interfejsu statku (HUD lotu, dolny pasek telemetrii, dedykowane panele systemów).

signal cargo_cycle_requested
signal trajectory_toggle_requested
signal time_warp_cycle_requested
signal camera_lock_requested
signal refuel_requested
signal cockpit_toggle_requested

var hud_label: Label
var fuel_bar: ProgressBar
var temp_bar: ProgressBar
var cargo_btn: Button
var traj_btn: Button
var warp_btn: Button
var cam_btn: Button
var cockpit_btn: Button

var sys_bar: Panel
var sys_indicators: Dictionary = {}

var panels: Dictionary = {}
var _ship_ref: Node

func _ready() -> void:
	_build_hud()
	_build_bottom_telemetry_bar()
	_build_component_panels()

func set_ship_reference(ship_node: Node) -> void:
	_ship_ref = ship_node
	for id in ["engine", "cockpit"]:
		var p = panels.get(id)
		if p and "ship" in p:
			p.ship = ship_node

func _build_hud() -> void:
	hud_label = Label.new()
	hud_label.position = Vector2(20, 16)
	add_child(hud_label)

	var fuel_lbl = Label.new()
	fuel_lbl.text = "PALIWO:"
	fuel_lbl.position = Vector2(20, 92)
	add_child(fuel_lbl)

	fuel_bar = ProgressBar.new()
	fuel_bar.position = Vector2(100, 92)
	fuel_bar.size = Vector2(160, 22)
	add_child(fuel_bar)

	var temp_lbl = Label.new()
	temp_lbl.text = "TEMP:"
	temp_lbl.position = Vector2(20, 122)
	add_child(temp_lbl)

	temp_bar = ProgressBar.new()
	temp_bar.position = Vector2(100, 122)
	temp_bar.size = Vector2(160, 22)
	add_child(temp_bar)

	cargo_btn = Button.new()
	cargo_btn.text = "[C] ŁADUNEK: BRAK"
	cargo_btn.position = Vector2(20, 158)
	cargo_btn.size = Vector2(240, 32)
	cargo_btn.pressed.connect(func(): cargo_cycle_requested.emit())
	add_child(cargo_btn)

	cockpit_btn = Button.new()
	cockpit_btn.text = "[K] KOKPIT (MYSZ)"
	cockpit_btn.position = Vector2(270, 158)
	cockpit_btn.size = Vector2(180, 32)
	cockpit_btn.pressed.connect(func(): cockpit_toggle_requested.emit())
	add_child(cockpit_btn)

	traj_btn = Button.new()
	traj_btn.text = "[T] TOR LOTU: WŁ"
	traj_btn.position = Vector2(20, 194)
	traj_btn.size = Vector2(240, 32)
	traj_btn.pressed.connect(func(): trajectory_toggle_requested.emit())
	add_child(traj_btn)

	warp_btn = Button.new()
	warp_btn.text = "[, / .] CZAS: 1x"
	warp_btn.position = Vector2(20, 230)
	warp_btn.size = Vector2(240, 32)
	warp_btn.pressed.connect(func(): time_warp_cycle_requested.emit())
	add_child(warp_btn)

	cam_btn = Button.new()
	cam_btn.text = "[F] KAMERA: ZABLOKOWANA"
	cam_btn.position = Vector2(20, 266)
	cam_btn.size = Vector2(240, 32)
	cam_btn.pressed.connect(func(): camera_lock_requested.emit())
	add_child(cam_btn)

	var refuel_btn = Button.new()
	refuel_btn.text = "[R] ZATANKUJ (100%)"
	refuel_btn.position = Vector2(20, 302)
	refuel_btn.size = Vector2(240, 32)
	refuel_btn.pressed.connect(func(): refuel_requested.emit())
	add_child(refuel_btn)

func _build_bottom_telemetry_bar() -> void:
	sys_bar = Panel.new()
	sys_bar.anchor_left = 0.0
	sys_bar.anchor_right = 1.0
	sys_bar.anchor_top = 1.0
	sys_bar.anchor_bottom = 1.0
	sys_bar.offset_top = -68
	sys_bar.offset_bottom = 0
	add_child(sys_bar)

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
	var panel_paths = {
		"breaker":      "res://scenes/panels/panel_breaker_box.tscn",
		"cooling":      "res://scenes/panels/panel_cooling.tscn",
		"reactor":      "res://scenes/panels/panel_reactor.tscn",
		"rcs":          "res://scenes/panels/panel_rcs.tscn",
		"life_support": "res://scenes/panels/panel_life_support.tscn",
		"engine":       "res://scenes/panels/panel_engine.tscn",
		"cockpit":      "res://scenes/panels/panel_cockpit.tscn"
	}

	for id in panel_paths.keys():
		var scene = load(panel_paths[id])
		if not scene:
			continue
		var p = scene.instantiate()
		p.anchor_left = 1.0
		p.anchor_right = 1.0
		p.offset_left = -380
		p.offset_right = -20
		p.offset_top = 40
		p.offset_bottom = 380
		p.visible = false
		if p.has_signal("close_requested"):
			p.close_requested.connect(close_all_panels)
		if "ship" in p and _ship_ref:
			p.ship = _ship_ref
		add_child(p)
		panels[id] = p

func close_all_panels() -> void:
	for p in panels.values():
		p.visible = false

func open_component_panel(id: String) -> void:
	var target = panels.get(id)
	if not target:
		return
	var was_open: bool = target.visible
	close_all_panels()
	if not was_open:
		target.visible = true

func set_cargo_text(slot_name: String) -> void:
	if cargo_btn:
		cargo_btn.text = "[C] ŁADUNEK: " + slot_name

func set_trajectory_text(enabled: bool) -> void:
	if traj_btn:
		traj_btn.text = "[T] TOR LOTU: " + ("WŁ" if enabled else "WYŁ")

func set_warp_text(scale_val: float) -> void:
	if warp_btn:
		warp_btn.text = "[, / .] CZAS: " + str(int(scale_val)) + "x"

func set_camera_locked_text(locked: bool) -> void:
	if cam_btn:
		cam_btn.text = "[F] KAMERA: " + ("ZABLOKOWANA" if locked else "WOLNA (Wyśrodkuj)")

func update_hud(ship: Node, cam: Node) -> void:
	var view_mode = "WNĘTRZE (LPM w komponent)" if cam.is_interior_view() else "NAWIGACJA (MMB przesuń | F centruj)"
	hud_label.text = (
		"OUTPOST ZERO | Tryb: " + view_mode + " | Zoom: " + str(snapped(cam.target_zoom, 0.01)) + "x\n"
		+ "Prędkość: " + str(snapped(ship.linear_velocity.length(), 0.1))
		+ " | Masa: " + str(snapped(ship.mass, 0.1)) + " t"
		+ " | CoM: (" + str(int(ship.center_of_mass.x)) + ", " + str(int(ship.center_of_mass.y)) + ")"
	)
	fuel_bar.max_value = ship.max_fuel
	fuel_bar.value = ship.fuel
	temp_bar.max_value = ship.max_temp
	temp_bar.value = ship.engine_temp

func _set_indicator(key: String, title: String, value_str: String, color: Color) -> void:
	var lbl: Label = sys_indicators.get(key)
	if lbl:
		lbl.text = title + "\n" + value_str
		lbl.modulate = color

func update_telemetry(pump_ok: bool, rcs_ok: bool, sim: Node, engine_temp: float) -> void:
	var c_ok = Color(0.35, 0.95, 0.45)
	var c_warn = Color(1.0, 0.78, 0.25)
	var c_bad = Color(1.0, 0.3, 0.25)

	var reactor_out: float = 100.0
	var cooling_p: float = 100.0
	var oxygen_lvl: float = 100.0
	if sim:
		var r_node = sim.get_node_or_null("reactor_01")
		var c_node = sim.get_node_or_null("cooling_01")
		var l_node = sim.get_node_or_null("life_support_01")
		if r_node:
			reactor_out = r_node.pressure_in
		if c_node:
			cooling_p = c_node.pressure_in
		if l_node:
			oxygen_lvl = l_node.pressure_in

	_set_indicator("pwr", "BUS / PWR", "OK" if (pump_ok and reactor_out > 40.0) else "WARN", c_ok if pump_ok else c_bad)
	_set_indicator("reactor", "REACTOR", str(int(reactor_out)) + "%", c_ok if reactor_out > 70.0 else (c_warn if reactor_out > 35.0 else c_bad))
	_set_indicator("engine", "MAIN DRV", str(int(engine_temp)) + "°C", c_ok if engine_temp < 70.0 else (c_warn if engine_temp < 90.0 else c_bad))
	_set_indicator("rcs", "RCS THR", "NOMINAL" if rcs_ok else "CHECK", c_ok if rcs_ok else c_bad)
	_set_indicator("cooling", "COOLING", str(int(cooling_p)) + "%", c_ok if cooling_p > 70.0 else (c_warn if cooling_p > 40.0 else c_bad))
	_set_indicator("life", "O2 / LIFE", str(int(oxygen_lvl)) + "%", c_ok if oxygen_lvl > 65.0 else (c_warn if oxygen_lvl > 30.0 else c_bad))
