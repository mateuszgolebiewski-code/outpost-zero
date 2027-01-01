extends "res://scripts/panels/panel_base.gd"

# PanelRCS: Karta systemu manewrowego RCS (zawór odcinający, LED zasilania, odblokowanie).

var valve_btn: Button
var pwr_led: ColorRect
var status_label: Label
var repair_btn: Button

func _build_ui() -> void:
	_setup_frame("SYSTEM MANEWROWY RCS", Vector2(360, 270))

	var v_lbl = Label.new()
	v_lbl.text = "ZAWÓR GŁÓWNY RCS:"
	v_lbl.position = Vector2(16, 58)
	add_child(v_lbl)

	valve_btn = Button.new()
	valve_btn.text = "OTWARTY"
	valve_btn.position = Vector2(220, 52)
	valve_btn.size = Vector2(124, 34)
	valve_btn.pressed.connect(_on_valve_pressed)
	add_child(valve_btn)

	var l_lbl = Label.new()
	l_lbl.text = "ZASILANIE RCS:"
	l_lbl.position = Vector2(16, 114)
	add_child(l_lbl)

	pwr_led = ColorRect.new()
	pwr_led.position = Vector2(160, 112)
	pwr_led.size = Vector2(24, 24)
	add_child(pwr_led)

	status_label = Label.new()
	status_label.text = "STAN: NOMINALNY"
	status_label.position = Vector2(16, 158)
	add_child(status_label)

	repair_btn = Button.new()
	repair_btn.text = "ODBLOKUJ ZAWÓR"
	repair_btn.position = Vector2(16, 216)
	repair_btn.size = Vector2(180, 36)
	repair_btn.pressed.connect(_on_repair_pressed)
	add_child(repair_btn)

func _refresh_ui() -> void:
	if not sim:
		return
	var node = sim.get_node_or_null("rcs_01")
	if not node:
		return

	valve_btn.text = "OTWARTY" if node.is_enabled else "ZAMKNIĘTY"
	var ok: bool = sim.is_rcs_powered()
	pwr_led.color = Color(0.2, 0.95, 0.2) if ok else Color(0.95, 0.2, 0.2)

	if node.fault_state != 0 or node.health < 50.0:
		var req: Dictionary = sim.get_repair_requirement("rcs_01")
		status_label.text = "AWARIA! " + str(req["hint"])
		status_label.modulate = Color(1.0, 0.35, 0.3) if not bool(req["can_repair"]) else Color(1.0, 0.78, 0.25)
		repair_btn.disabled = not bool(req["can_repair"])
	elif node.voltage_in <= 0.0:
		status_label.text = "STAN: BRAK ZASILANIA (%.2f V)" % node.voltage_in
		status_label.modulate = Color(1.0, 0.78, 0.25)
		repair_btn.disabled = true
	else:
		status_label.text = "STAN: NOMINALNY (%.2f V)" % node.voltage_in
		status_label.modulate = Color(0.35, 0.95, 0.45)
		repair_btn.disabled = true

func _on_valve_pressed() -> void:
	if not sim:
		return
	var node = sim.get_node_or_null("rcs_01")
	if node:
		node.is_enabled = not node.is_enabled
		_play_click()
		_refresh_ui()

func _on_repair_pressed() -> void:
	if sim and sim.repair_system_stepped("rcs_01"):
		_play_click()
		_refresh_ui()
