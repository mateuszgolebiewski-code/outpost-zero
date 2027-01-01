extends "res://scripts/panels/panel_base.gd"

# PanelReactor: Karta reaktora głównego (SCRAM/ON, pręty kontrolne, moc wyjściowa, reset).

var power_btn: Button
var rods_label: Label
var rods_slider: HSlider
var output_bar: ProgressBar
var status_label: Label
var repair_btn: Button

func _build_ui() -> void:
	_setup_frame("REAKTOR GŁÓWNY - KONTROLA MOCY", Vector2(360, 320))

	var p_lbl = Label.new()
	p_lbl.text = "STAN REAKTORA:"
	p_lbl.position = Vector2(16, 56)
	add_child(p_lbl)

	power_btn = Button.new()
	power_btn.text = "ONLINE"
	power_btn.position = Vector2(220, 50)
	power_btn.size = Vector2(124, 34)
	power_btn.pressed.connect(_on_power_pressed)
	add_child(power_btn)

	rods_label = Label.new()
	rods_label.text = "PRĘTY KONTROLNE: 100%"
	rods_label.position = Vector2(16, 102)
	add_child(rods_label)

	rods_slider = HSlider.new()
	rods_slider.min_value = 25.0
	rods_slider.max_value = 100.0
	rods_slider.step = 5.0
	rods_slider.value = 100.0
	rods_slider.position = Vector2(16, 128)
	rods_slider.size = Vector2(328, 22)
	rods_slider.value_changed.connect(_on_rods_changed)
	add_child(rods_slider)

	var out_lbl = Label.new()
	out_lbl.text = "MOC WYJŚCIOWA (min. 20% dla napędu):"
	out_lbl.position = Vector2(16, 162)
	add_child(out_lbl)

	output_bar = ProgressBar.new()
	output_bar.max_value = 100.0
	output_bar.position = Vector2(16, 188)
	output_bar.size = Vector2(328, 24)
	add_child(output_bar)

	status_label = Label.new()
	status_label.text = "STAN: STABILNY"
	status_label.position = Vector2(16, 222)
	add_child(status_label)

	repair_btn = Button.new()
	repair_btn.text = "STABILIZUJ PRĘTY"
	repair_btn.position = Vector2(16, 266)
	repair_btn.size = Vector2(180, 36)
	repair_btn.pressed.connect(_on_repair_pressed)
	add_child(repair_btn)

func _refresh_ui() -> void:
	if not sim:
		return
	var node = sim.get_node_or_null("reactor_01")
	if not node:
		return

	power_btn.text = "ONLINE" if node.is_enabled else "SCRAM (OFF)"
	rods_label.text = "PRĘTY KONTROLNE: %d%%" % int(sim.reactor_rods)
	output_bar.value = node.pressure_in

	if node.fault_state != 0 or node.health < 50.0:
		var req: Dictionary = sim.get_repair_requirement("reactor_01")
		status_label.text = "AWARIA! " + str(req["hint"])
		status_label.modulate = Color(1.0, 0.35, 0.3) if not bool(req["can_repair"]) else Color(1.0, 0.78, 0.25)
		repair_btn.disabled = not bool(req["can_repair"])
	elif not node.is_enabled:
		status_label.text = "STAN: WYŁĄCZONY (SCRAM)"
		status_label.modulate = Color(1.0, 0.78, 0.25)
		repair_btn.disabled = true
	else:
		status_label.text = "STAN: STABILNY (%d%%)" % int(node.pressure_in)
		status_label.modulate = Color(0.35, 0.95, 0.45)
		repair_btn.disabled = true

func _on_power_pressed() -> void:
	if not sim:
		return
	var node = sim.get_node_or_null("reactor_01")
	if node:
		node.is_enabled = not node.is_enabled
		sim.propagate_voltage()
		_play_click()
		_refresh_ui()

func _on_rods_changed(val: float) -> void:
	if sim:
		sim.reactor_rods = val
		_refresh_ui()

func _on_repair_pressed() -> void:
	if sim and sim.repair_system_stepped("reactor_01"):
		_play_click()
		_refresh_ui()
