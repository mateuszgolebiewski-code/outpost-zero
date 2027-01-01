extends "res://scripts/panels/panel_base.gd"

# PanelLifeSupport: Karta podtrzymywania życia (płuczka O2, poziom tlenu, wymiana filtra).

var scrubber_btn: Button
var o2_bar: ProgressBar
var status_label: Label
var repair_btn: Button

func _build_ui() -> void:
	_setup_frame("PODTRZYMYWANIE ŻYCIA (O2)", Vector2(360, 270))

	var s_lbl = Label.new()
	s_lbl.text = "GENERATOR / PŁUCZKA O2:"
	s_lbl.position = Vector2(16, 56)
	add_child(s_lbl)

	scrubber_btn = Button.new()
	scrubber_btn.text = "ON"
	scrubber_btn.position = Vector2(220, 50)
	scrubber_btn.size = Vector2(124, 34)
	scrubber_btn.pressed.connect(_on_scrubber_pressed)
	add_child(scrubber_btn)

	var o_lbl = Label.new()
	o_lbl.text = "POZIOM TLENU W KABINIE:"
	o_lbl.position = Vector2(16, 102)
	add_child(o_lbl)

	o2_bar = ProgressBar.new()
	o2_bar.max_value = 100.0
	o2_bar.position = Vector2(16, 128)
	o2_bar.size = Vector2(328, 24)
	add_child(o2_bar)

	status_label = Label.new()
	status_label.text = "STAN: OK"
	status_label.position = Vector2(16, 166)
	add_child(status_label)

	repair_btn = Button.new()
	repair_btn.text = "WYMIEŃ FILTR / USZCZELNIJ"
	repair_btn.position = Vector2(16, 216)
	repair_btn.size = Vector2(194, 36)
	repair_btn.pressed.connect(_on_repair_pressed)
	add_child(repair_btn)

func _refresh_ui() -> void:
	if not sim:
		return
	var node = sim.get_node_or_null("life_support_01")
	if not node:
		return

	scrubber_btn.text = "ON" if node.is_enabled else "OFF"
	o2_bar.value = node.pressure_in

	if node.fault_state != 0 or node.health < 50.0:
		var req: Dictionary = sim.get_repair_requirement("life_support_01")
		status_label.text = "AWARIA! " + str(req["hint"])
		status_label.modulate = Color(1.0, 0.35, 0.3) if not bool(req["can_repair"]) else Color(1.0, 0.78, 0.25)
		repair_btn.disabled = not bool(req["can_repair"])
	elif node.voltage_in <= 0.0:
		status_label.text = "STAN: BRAK ZASILANIA"
		status_label.modulate = Color(1.0, 0.78, 0.25)
		repair_btn.disabled = true
	else:
		status_label.text = "STAN: NOMINALNY (%d%% O2)" % int(node.pressure_in)
		status_label.modulate = Color(0.35, 0.95, 0.45)
		repair_btn.disabled = true

func _on_scrubber_pressed() -> void:
	if not sim:
		return
	var node = sim.get_node_or_null("life_support_01")
	if node:
		node.is_enabled = not node.is_enabled
		_play_click()
		_refresh_ui()

func _on_repair_pressed() -> void:
	if sim and sim.repair_system_stepped("life_support_01"):
		_play_click()
		_refresh_ui()
