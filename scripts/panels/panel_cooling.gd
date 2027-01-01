extends "res://scripts/panels/panel_base.gd"

# PanelCooling: Karta układu chłodzenia (pompa, zawór przepływu, ciśnienie, uszczelnienie wycieku).

var pump_btn: Button
var valve_slider: HSlider
var valve_label: Label
var pressure_bar: ProgressBar
var status_label: Label
var repair_btn: Button

func _build_ui() -> void:
	_setup_frame("UKŁAD CHŁODZENIA - OBIEG GŁÓWNY", Vector2(360, 320))

	var p_lbl = Label.new()
	p_lbl.text = "POMPA CHŁODZIWA:"
	p_lbl.position = Vector2(16, 56)
	add_child(p_lbl)

	pump_btn = Button.new()
	pump_btn.text = "ON"
	pump_btn.position = Vector2(220, 50)
	pump_btn.size = Vector2(124, 34)
	pump_btn.pressed.connect(_on_pump_pressed)
	add_child(pump_btn)

	valve_label = Label.new()
	valve_label.text = "ZAWÓR PRZEPŁYWU: 100%"
	valve_label.position = Vector2(16, 102)
	add_child(valve_label)

	valve_slider = HSlider.new()
	valve_slider.min_value = 20.0
	valve_slider.max_value = 100.0
	valve_slider.step = 5.0
	valve_slider.value = 100.0
	valve_slider.position = Vector2(16, 128)
	valve_slider.size = Vector2(328, 22)
	valve_slider.value_changed.connect(_on_valve_changed)
	add_child(valve_slider)

	var bar_lbl = Label.new()
	bar_lbl.text = "CIŚNIENIE OBIEGU:"
	bar_lbl.position = Vector2(16, 162)
	add_child(bar_lbl)

	pressure_bar = ProgressBar.new()
	pressure_bar.max_value = 100.0
	pressure_bar.position = Vector2(16, 188)
	pressure_bar.size = Vector2(328, 24)
	add_child(pressure_bar)

	status_label = Label.new()
	status_label.text = "STAN: OK"
	status_label.position = Vector2(16, 222)
	add_child(status_label)

	repair_btn = Button.new()
	repair_btn.text = "USZCZELNIJ OBIEG"
	repair_btn.position = Vector2(16, 266)
	repair_btn.size = Vector2(180, 36)
	repair_btn.pressed.connect(_on_repair_pressed)
	add_child(repair_btn)

func _refresh_ui() -> void:
	if not sim:
		return
	var node = sim.get_node_or_null("cooling_01")
	if not node:
		return

	pump_btn.text = "ON" if node.is_enabled else "OFF"
	pressure_bar.value = node.pressure_in
	valve_label.text = "ZAWÓR PRZEPŁYWU: %d%%" % int(sim.cooling_valve * 100.0)

	if node.fault_state != 0 or node.health < 50.0:
		var req: Dictionary = sim.get_repair_requirement("cooling_01")
		status_label.text = "AWARIA! " + str(req["hint"])
		status_label.modulate = Color(1.0, 0.35, 0.3) if not bool(req["can_repair"]) else Color(1.0, 0.78, 0.25)
		repair_btn.disabled = not bool(req["can_repair"])
	elif node.voltage_in <= 0.0:
		status_label.text = "STAN: BRAK ZASILANIA"
		status_label.modulate = Color(1.0, 0.78, 0.25)
		repair_btn.disabled = true
	else:
		status_label.text = "STAN: NOMINALNY (%.2f V)" % node.voltage_in
		status_label.modulate = Color(0.35, 0.95, 0.45)
		repair_btn.disabled = true

func _on_pump_pressed() -> void:
	if not sim:
		return
	var node = sim.get_node_or_null("cooling_01")
	if node:
		node.is_enabled = not node.is_enabled
		_play_click()
		_refresh_ui()

func _on_valve_changed(val: float) -> void:
	if sim:
		sim.cooling_valve = val / 100.0
		_refresh_ui()

func _on_repair_pressed() -> void:
	if sim and sim.repair_system_stepped("cooling_01"):
		_play_click()
		_refresh_ui()
