extends "res://scripts/panels/panel_base.gd"

# PanelCockpit: Karta sterowania lotem myszką (przepustnica ciągu, przyciski RCS, hamowanie).

var ship: Node

var throttle_slider: HSlider
var throttle_label: Label
var cut_btn: Button
var left_btn: Button
var right_btn: Button
var brake_btn: Button
var sas_btn: Button
var telemetry_label: Label

func _build_ui() -> void:
	_setup_frame("KOKPIT - STEROWANIE LOTEM (MYSZ)", Vector2(360, 356))

	throttle_label = Label.new()
	throttle_label.text = "PRZEPUSTNICA CIĄGU: 0%"
	throttle_label.position = Vector2(16, 56)
	add_child(throttle_label)

	throttle_slider = HSlider.new()
	throttle_slider.min_value = -0.6
	throttle_slider.max_value = 1.0
	throttle_slider.step = 0.05
	throttle_slider.value = 0.0
	throttle_slider.position = Vector2(16, 84)
	throttle_slider.size = Vector2(226, 24)
	throttle_slider.value_changed.connect(_on_throttle_changed)
	add_child(throttle_slider)

	cut_btn = Button.new()
	cut_btn.text = "STOP (0%)"
	cut_btn.position = Vector2(252, 78)
	cut_btn.size = Vector2(92, 32)
	cut_btn.pressed.connect(_on_cut_pressed)
	add_child(cut_btn)

	var rcs_lbl = Label.new()
	rcs_lbl.text = "STEROWANIE RCS (PRZYTRZYMAJ):"
	rcs_lbl.position = Vector2(16, 128)
	add_child(rcs_lbl)

	left_btn = Button.new()
	left_btn.text = "< OBRÓT LEWO"
	left_btn.position = Vector2(16, 156)
	left_btn.size = Vector2(158, 36)
	add_child(left_btn)

	right_btn = Button.new()
	right_btn.text = "OBRÓT PRAWO >"
	right_btn.position = Vector2(186, 156)
	right_btn.size = Vector2(158, 36)
	add_child(right_btn)

	brake_btn = Button.new()
	brake_btn.text = "HAMOWANIE RCS (HOLD)"
	brake_btn.position = Vector2(16, 202)
	brake_btn.size = Vector2(328, 36)
	add_child(brake_btn)

	sas_btn = Button.new()
	sas_btn.text = "[V] SAS: WYŁ"
	sas_btn.position = Vector2(16, 246)
	sas_btn.size = Vector2(328, 28)
	sas_btn.pressed.connect(func():
		if ship and "sas_mode" in ship:
			ship.sas_mode = (ship.sas_mode + 1) % 3
			_play_click()
			_refresh_ui()
	)
	add_child(sas_btn)

	telemetry_label = Label.new()
	telemetry_label.text = "PRĘDKOŚĆ: -- | KURS: --"
	telemetry_label.position = Vector2(16, 284)
	add_child(telemetry_label)

func _process(_delta: float) -> void:
	if not ship or not visible:
		return
	ship.ui_turn_input = 0.0
	if left_btn.button_pressed:
		ship.ui_turn_input -= 1.0
	if right_btn.button_pressed:
		ship.ui_turn_input += 1.0
	ship.ui_brake_active = brake_btn.button_pressed

func _refresh_ui() -> void:
	if not ship:
		return
	var pct: int = int(round(ship.ui_throttle * 100.0))
	throttle_label.text = "PRZEPUSTNICA CIĄGU: %d%%" % pct
	if abs(throttle_slider.value - ship.ui_throttle) > 0.01:
		throttle_slider.set_value_no_signal(ship.ui_throttle)
	var deg: int = int(round(rad_to_deg(ship.rotation))) % 360
	telemetry_label.text = "PRĘDKOŚĆ: %.1f | KURS: %d°" % [ship.linear_velocity.length(), deg]
	if sas_btn and "sas_mode" in ship:
		var sas_names := ["[V] SAS: WYŁ", "[V] SAS: PROGRADE", "[V] SAS: RETROGRADE"]
		sas_btn.text = sas_names[clampi(ship.sas_mode, 0, 2)]

func _on_throttle_changed(val: float) -> void:
	if ship:
		ship.ui_throttle = val
		_refresh_ui()

func _on_cut_pressed() -> void:
	if ship:
		ship.ui_throttle = 0.0
		throttle_slider.set_value_no_signal(0.0)
		_play_click()
		_refresh_ui()
