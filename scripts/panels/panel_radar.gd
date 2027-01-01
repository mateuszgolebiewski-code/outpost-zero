extends "res://scripts/panels/panel_base.gd"

# PanelRadar: Karta systemu radarowego (zasilanie, wzmocnienie, kalibracja/naprawa, lista kontaktów NPC).

var ship: Node
var power_btn: Button
var gain_label: Label
var gain_slider: HSlider
var status_label: Label
var repair_btn: Button
var contacts_label: Label

func _build_ui() -> void:
	_setup_frame("RADAR TAKTYCZNY / SKANER", Vector2(360, 340))

	var p_lbl = Label.new()
	p_lbl.text = "ZASILANIE RADARU:"
	p_lbl.position = Vector2(12, 46)
	p_lbl.add_theme_font_size_override("font_size", 11)
	add_child(p_lbl)

	power_btn = Button.new()
	power_btn.text = "ON"
	power_btn.position = Vector2(224, 40)
	power_btn.size = Vector2(124, 28)
	power_btn.add_theme_font_size_override("font_size", 11)
	power_btn.pressed.connect(_on_power_pressed)
	add_child(power_btn)

	gain_label = Label.new()
	gain_label.text = "WZMOCNIENIE (GAIN): 100%"
	gain_label.position = Vector2(12, 82)
	gain_label.add_theme_font_size_override("font_size", 11)
	add_child(gain_label)

	gain_slider = HSlider.new()
	gain_slider.min_value = 25.0
	gain_slider.max_value = 100.0
	gain_slider.step = 5.0
	gain_slider.value = 100.0
	gain_slider.position = Vector2(12, 104)
	gain_slider.size = Vector2(336, 20)
	gain_slider.value_changed.connect(_on_gain_changed)
	add_child(gain_slider)

	status_label = Label.new()
	status_label.text = "ZASIĘG: --"
	status_label.position = Vector2(12, 132)
	status_label.add_theme_font_size_override("font_size", 11)
	add_child(status_label)

	repair_btn = Button.new()
	repair_btn.text = "KALIBRUJ / NAPRAW"
	repair_btn.position = Vector2(12, 158)
	repair_btn.size = Vector2(336, 28)
	repair_btn.add_theme_font_size_override("font_size", 11)
	repair_btn.pressed.connect(_on_repair_pressed)
	add_child(repair_btn)

	var contacts_bg = ColorRect.new()
	contacts_bg.color = Color(0.06, 0.11, 0.08, 1.0)
	contacts_bg.position = Vector2(12, 196)
	contacts_bg.size = Vector2(336, 130)
	add_child(contacts_bg)

	contacts_label = Label.new()
	contacts_label.position = Vector2(20, 202)
	contacts_label.size = Vector2(320, 118)
	contacts_label.clip_text = true
	contacts_label.add_theme_font_size_override("font_size", 11)
	contacts_label.modulate = Color(0.45, 0.95, 0.65)
	contacts_label.text = "KONTAKTY W ZASIĘGU: --"
	add_child(contacts_label)

func _refresh_ui() -> void:
	if not sim:
		return
	var node = sim.get_node_or_null("radar_01")
	if not node:
		return

	power_btn.text = "ON" if node.is_enabled else "OFF"
	gain_label.text = "WZMOCNIENIE (GAIN): %d%%" % int(sim.radar_gain * 100.0)

	var r_range: float = sim.get_radar_range()
	if node.fault_state != 0 or node.health < 50.0:
		var req: Dictionary = sim.get_repair_requirement("radar_01")
		status_label.text = "AWARIA! " + str(req["hint"])
		status_label.modulate = Color(1.0, 0.35, 0.3) if not bool(req["can_repair"]) else Color(1.0, 0.78, 0.25)
		repair_btn.disabled = not bool(req["can_repair"])
	elif node.voltage_in <= 0.0 or not node.is_enabled:
		status_label.text = "STAN: OFFLINE (0 m)"
		status_label.modulate = Color(1.0, 0.78, 0.25)
		repair_btn.disabled = true
	else:
		status_label.text = "ZASIĘG: %s (LVL %d)" % [UiTheme.format_distance(r_range), sim.module_levels.get("radar_array", 1)]
		status_label.modulate = Color(0.35, 0.95, 0.45)
		repair_btn.disabled = true

	var npc_node = get_tree().root.find_child("NpcTraffic", true, false)
	if ship and npc_node and npc_node.has_method("get_visible_npcs"):
		var contacts: Array = npc_node.get_visible_npcs(ship.global_position, r_range)
		if contacts.is_empty():
			contacts_label.text = "KONTAKTY (0):\nBrak jednostek w zasięgu."
		else:
			var lines: PackedStringArray = ["KONTAKTY (%d):" % contacts.size()]
			for i in range(mini(5, contacts.size())):
				var c: Dictionary = contacts[i]
				var tag: String = "RDR" if c["by_radar"] else "VIS"
				var d_txt: String = UiTheme.format_distance(float(c["dist"]))
				lines.append("[%s] %s — %s" % [tag, c["name"], d_txt])
			contacts_label.text = "\n".join(lines)

func _on_power_pressed() -> void:
	if not sim:
		return
	var node = sim.get_node_or_null("radar_01")
	if node:
		node.is_enabled = not node.is_enabled
		_play_click()
		_refresh_ui()

func _on_gain_changed(val: float) -> void:
	if sim:
		sim.radar_gain = val / 100.0
		_refresh_ui()

func _on_repair_pressed() -> void:
	if sim and sim.repair_system_stepped("radar_01"):
		_play_click()
		_refresh_ui()
