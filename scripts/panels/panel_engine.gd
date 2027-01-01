extends "res://scripts/panels/panel_base.gd"

# PanelEngine: Karta silnika głównego (temperatura, stan pompy, awaryjne odpowietrzenie ciepła).

var ship: Node
var pump_led: ColorRect
var temp_bar: ProgressBar
var info_label: Label
var vent_btn: Button

func _build_ui() -> void:
	_setup_frame("SILNIK GŁÓWNY / NAPĘD", Vector2(360, 270))

	var p_lbl = Label.new()
	p_lbl.text = "ZASILANIE POMPY PALIWA:"
	p_lbl.position = Vector2(16, 58)
	add_child(p_lbl)

	pump_led = ColorRect.new()
	pump_led.position = Vector2(236, 56)
	pump_led.size = Vector2(24, 24)
	add_child(pump_led)

	var t_lbl = Label.new()
	t_lbl.text = "TEMPERATURA KOMORY:"
	t_lbl.position = Vector2(16, 102)
	add_child(t_lbl)

	temp_bar = ProgressBar.new()
	temp_bar.max_value = 100.0
	temp_bar.position = Vector2(16, 128)
	temp_bar.size = Vector2(328, 24)
	add_child(temp_bar)

	info_label = Label.new()
	info_label.text = "PALIWO: --"
	info_label.position = Vector2(16, 166)
	add_child(info_label)

	vent_btn = Button.new()
	vent_btn.text = "AWARYJNE CHŁODZENIE (-25°C)"
	vent_btn.position = Vector2(16, 216)
	vent_btn.size = Vector2(194, 36)
	vent_btn.pressed.connect(_on_vent_pressed)
	add_child(vent_btn)

func _refresh_ui() -> void:
	if not sim or not ship:
		return
	var pump_ok: bool = sim.is_pump_powered()
	pump_led.color = Color(0.2, 0.95, 0.2) if pump_ok else Color(0.95, 0.2, 0.2)
	temp_bar.max_value = ship.max_temp
	temp_bar.value = ship.engine_temp

	info_label.text = "TEMP: %.1f°C | PALIWO: %.1f%%" % [ship.engine_temp, ship.fuel]
	if ship.engine_temp >= 85.0:
		info_label.modulate = Color(1.0, 0.35, 0.3)
	elif not pump_ok:
		info_label.modulate = Color(1.0, 0.78, 0.25)
	else:
		info_label.modulate = Color(0.85, 0.92, 0.9)

func _on_vent_pressed() -> void:
	if ship:
		ship.engine_temp = max(22.0, ship.engine_temp - 25.0)
		ship.overheat_triggered = false
		_play_click()
		_refresh_ui()
