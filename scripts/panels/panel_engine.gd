extends "res://scripts/panels/panel_base.gd"

# PanelEngine: Karta silnika głównego (temperatura, HP/sprawność, awaryjne chłodzenie z cooldownem i remont).

var ship: Node
var pump_led: ColorRect
var temp_bar: ProgressBar
var info_label: Label
var health_label: Label
var vent_btn: Button
var repair_btn: Button
var vent_cooldown: float = 0.0

func _build_ui() -> void:
	_setup_frame("SILNIK GŁÓWNY / NAPĘD", Vector2(360, 324))

	var p_lbl = Label.new()
	p_lbl.text = "ZASILANIE POMPY PALIWA:"
	p_lbl.position = Vector2(16, 48)
	add_child(p_lbl)

	pump_led = ColorRect.new()
	pump_led.position = Vector2(236, 46)
	pump_led.size = Vector2(24, 24)
	add_child(pump_led)

	var t_lbl = Label.new()
	t_lbl.text = "TEMPERATURA KOMORY:"
	t_lbl.position = Vector2(16, 86)
	add_child(t_lbl)

	temp_bar = ProgressBar.new()
	temp_bar.max_value = 100.0
	temp_bar.position = Vector2(16, 110)
	temp_bar.size = Vector2(328, 22)
	add_child(temp_bar)

	info_label = Label.new()
	info_label.text = "TEMP: -- | PALIWO: --"
	info_label.position = Vector2(16, 142)
	info_label.add_theme_font_size_override("font_size", 11)
	add_child(info_label)

	health_label = Label.new()
	health_label.text = "STAN SILNIKA: 100% HP"
	health_label.position = Vector2(16, 168)
	health_label.size = Vector2(328, 34)
	health_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	health_label.add_theme_font_size_override("font_size", 11)
	add_child(health_label)

	vent_btn = Button.new()
	vent_btn.text = "AWARYJNE CHŁODZENIE (-25°C | -15% CHŁ.)"
	vent_btn.position = Vector2(16, 214)
	vent_btn.size = Vector2(328, 32)
	vent_btn.add_theme_font_size_override("font_size", 11)
	vent_btn.pressed.connect(_on_vent_pressed)
	add_child(vent_btn)

	repair_btn = Button.new()
	repair_btn.text = "REMONT SILNIKA (-1 ZŁOM)"
	repair_btn.position = Vector2(16, 256)
	repair_btn.size = Vector2(328, 32)
	repair_btn.add_theme_font_size_override("font_size", 11)
	repair_btn.pressed.connect(_on_repair_pressed)
	add_child(repair_btn)

func _process(delta: float) -> void:
	if vent_cooldown > 0.0 and not get_tree().paused:
		vent_cooldown = maxf(0.0, vent_cooldown - delta)

func _refresh_ui() -> void:
	if not sim or not ship:
		return
	var pump_ok: bool = sim.is_pump_powered()
	pump_led.color = Color(0.2, 0.95, 0.2) if pump_ok else Color(0.95, 0.2, 0.2)
	temp_bar.max_value = ship.max_temp
	temp_bar.value = ship.engine_temp

	var fuel_pct: float = (ship.fuel / maxf(1.0, ship.max_fuel)) * 100.0
	info_label.text = "TEMP: %.1f°C | PALIWO: %.0f%% (%.1f/%.0f)" % [ship.engine_temp, fuel_pct, ship.fuel, ship.max_fuel]
	if ship.engine_temp >= ship.max_temp * 0.88:
		info_label.modulate = Color(1.0, 0.35, 0.3)
	elif not pump_ok:
		info_label.modulate = Color(1.0, 0.78, 0.25)
	else:
		info_label.modulate = Color(0.85, 0.92, 0.9)

	var eng_n = sim.get_node_or_null("engine_01")
	if eng_n:
		if eng_n.fault_state != 0 or eng_n.health < 50.0:
			var req: Dictionary = sim.get_repair_requirement("engine_01")
			health_label.text = "USZKODZONY (%d%% HP)! %s" % [int(eng_n.health), str(req["hint"])]
			health_label.modulate = Color(1.0, 0.35, 0.3) if not bool(req["can_repair"]) else Color(1.0, 0.78, 0.25)
			repair_btn.disabled = not bool(req["can_repair"])
		else:
			health_label.text = "STAN SILNIKA: %d%% HP (SPRAWNOŚĆ: %d%%)" % [int(eng_n.health), int(sim.get_module_efficiency("engine_01") * 100.0)]
			health_label.modulate = Color(0.35, 0.95, 0.45)
			repair_btn.disabled = true

	var c_node = sim.get_node_or_null("cooling_01")
	var has_coolant: bool = c_node != null and c_node.pressure_in >= 20.0
	if vent_cooldown > 0.0:
		vent_btn.text = "CHŁODZENIE AWARYJNE (GOTOWE ZA %d s)" % int(ceil(vent_cooldown))
		vent_btn.disabled = true
	else:
		vent_btn.text = "AWARYJNE CHŁODZENIE (-25°C | -15% CHŁ.)"
		vent_btn.disabled = (not has_coolant) or (ship.engine_temp <= 30.0)

func _on_vent_pressed() -> void:
	if not ship or not sim or vent_cooldown > 0.0:
		return
	var c_node = sim.get_node_or_null("cooling_01")
	if not c_node or c_node.pressure_in < 20.0:
		return
	c_node.pressure_in = maxf(0.0, c_node.pressure_in - 15.0)
	ship.engine_temp = maxf(22.0, ship.engine_temp - 25.0)
	ship.overheat_triggered = false
	vent_cooldown = 15.0
	_play_click()
	_refresh_ui()

func _on_repair_pressed() -> void:
	if sim and sim.repair_system_stepped("engine_01"):
		_play_click()
		_refresh_ui()
