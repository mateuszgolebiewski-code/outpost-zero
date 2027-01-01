extends CanvasLayer

# ShipHUD: Warstwa interfejsu statku (HUD lotu, dolny pasek telemetrii, panele systemów).

signal cargo_cycle_requested
signal trajectory_toggle_requested
signal time_warp_cycle_requested
signal camera_lock_requested
signal refuel_requested
signal repair_requested(detail_id: String)

var hud_label: Label
var fuel_bar: ProgressBar
var temp_bar: ProgressBar
var cargo_btn: Button
var traj_btn: Button
var warp_btn: Button
var cam_btn: Button

var sys_bar: Panel
var sys_indicators: Dictionary = {}

var breaker_panel: Control
var detail_panel: Panel
var detail_title: Label
var detail_body: Label
var detail_repair_btn: Button
var active_detail_id: String = ""

func _ready() -> void:
	_build_hud()
	_build_bottom_telemetry_bar()
	_build_component_panels()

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
			breaker_panel.close_requested.connect(close_all_panels)
		add_child(breaker_panel)

	detail_panel = Panel.new()
	detail_panel.anchor_left = 1.0
	detail_panel.anchor_right = 1.0
	detail_panel.offset_left = -380
	detail_panel.offset_right = -20
	detail_panel.offset_top = 40
	detail_panel.offset_bottom = 250
	detail_panel.visible = false
	add_child(detail_panel)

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
	detail_repair_btn.pressed.connect(func(): repair_requested.emit(active_detail_id))
	detail_panel.add_child(detail_repair_btn)

	var close_btn = Button.new()
	close_btn.text = "ZAMKNIJ [E]"
	close_btn.position = Vector2(210, 152)
	close_btn.size = Vector2(130, 36)
	close_btn.pressed.connect(close_all_panels)
	detail_panel.add_child(close_btn)

func close_all_panels() -> void:
	if breaker_panel:
		breaker_panel.visible = false
	if detail_panel:
		detail_panel.visible = false
	active_detail_id = ""

func open_component_panel(id: String) -> void:
	if id == "breaker":
		var was_open = breaker_panel and breaker_panel.visible
		close_all_panels()
		if not was_open and breaker_panel:
			breaker_panel.visible = true
		return

	var was_same = (active_detail_id == id and detail_panel.visible)
	close_all_panels()
	if was_same:
		return

	active_detail_id = id
	detail_panel.visible = true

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

func update_telemetry(pump_ok: bool, rcs_ok: bool, ship: Node) -> void:
	var c_ok = Color(0.35, 0.95, 0.45)
	var c_warn = Color(1.0, 0.78, 0.25)
	var c_bad = Color(1.0, 0.3, 0.25)

	_set_indicator("pwr", "BUS / PWR", "OK" if (pump_ok and ship.reactor_output > 40.0) else "WARN", c_ok if pump_ok else c_bad)
	_set_indicator("reactor", "REACTOR", str(int(ship.reactor_output)) + "%", c_ok if ship.reactor_output > 70.0 else (c_warn if ship.reactor_output > 35.0 else c_bad))
	_set_indicator("engine", "MAIN DRV", str(int(ship.engine_temp)) + "°C", c_ok if ship.engine_temp < 70.0 else (c_warn if ship.engine_temp < 90.0 else c_bad))
	_set_indicator("rcs", "RCS THR", "NOMINAL" if rcs_ok else "CHECK", c_ok if rcs_ok else c_bad)
	_set_indicator("cooling", "COOLING", str(int(ship.cooling_pressure)) + "%", c_ok if ship.cooling_pressure > 70.0 else (c_warn if ship.cooling_pressure > 40.0 else c_bad))
	_set_indicator("life", "O2 / LIFE", str(int(ship.oxygen_level)) + "%", c_ok if ship.oxygen_level > 65.0 else (c_warn if ship.oxygen_level > 30.0 else c_bad))

func update_detail_panel(pump_ok: bool, rcs_ok: bool, ship: Node) -> void:
	if not detail_panel or not detail_panel.visible:
		return

	if active_detail_id == "engine":
		detail_title.text = "SILNIK GŁÓWNY / NAPĘD"
		detail_body.text = (
			"Zasilanie pompy: " + ("OK" if pump_ok else "BRAK") + "\n"
			+ "Temperatura: " + str(snapped(ship.engine_temp, 0.1)) + " / " + str(int(ship.max_temp)) + " °C\n"
			+ "Paliwo: " + str(snapped(ship.fuel, 0.1)) + " %"
		)
	elif active_detail_id == "rcs":
		detail_title.text = "SYSTEM MANEWROWY RCS"
		detail_body.text = (
			"Zawór RCS: " + ("OK" if ship.rcs_valve_ok else "ZACIĘTY / AWARIA") + "\n"
			+ "Zasilanie: " + ("OK" if rcs_ok else "OFFLINE") + "\n"
			+ "Obrót: " + str(snapped(ship.angular_velocity, 0.01)) + " rad/s"
		)
	elif active_detail_id == "cooling":
		detail_title.text = "UKŁAD CHŁODZENIA"
		detail_body.text = (
			"Pompa chłodziwa: " + ("OK" if ship.cooling_ok else "SPADEK CIŚNIENIA") + "\n"
			+ "Ciśnienie obiegu: " + str(int(ship.cooling_pressure)) + " %\n"
			+ "Wpływ: " + ("1.0x" if ship.cooling_ok else "2.5x") + " grzanie silnika"
		)
	elif active_detail_id == "reactor":
		detail_title.text = "REAKTOR GŁÓWNY"
		detail_body.text = (
			"Stan prętów: " + ("STABILNY" if ship.reactor_ok else "SPADEK MOCY") + "\n"
			+ "Moc wyjściowa: " + str(int(ship.reactor_output)) + " %\n"
			+ "(Poniżej 20% odcina napęd)"
		)
	elif active_detail_id == "life_support":
		detail_title.text = "PODTRZYMYWANIE ŻYCIA (O2)"
		detail_body.text = (
			"Filtr / zawór O2: " + ("OK" if ship.life_support_ok else "WYCIEK / USTERKA") + "\n"
			+ "Poziom tlenu: " + str(int(ship.oxygen_level)) + " %"
		)
