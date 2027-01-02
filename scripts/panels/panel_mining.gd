extends "res://scripts/panels/panel_base.gd"

# PanelMining: Karta lasera górniczego oraz naprawy kadłuba ze złomu.

var ship: Node

var toggle_btn: Button
var target_label: Label
var progress_bar: ProgressBar
var status_label: Label
var repair_mod_btn: Button
var hull_label: Label
var patch_hull_btn: Button

func _build_ui() -> void:
	_setup_frame("GÓRNICTWO I KADŁUB", Vector2(360, 340))

	var m_lbl = Label.new()
	m_lbl.text = "LASER WYDOBYWCZY:"
	m_lbl.position = Vector2(12, 46)
	m_lbl.add_theme_font_size_override("font_size", 11)
	add_child(m_lbl)

	toggle_btn = Button.new()
	toggle_btn.text = "OFF"
	toggle_btn.position = Vector2(224, 40)
	toggle_btn.size = Vector2(124, 28)
	toggle_btn.add_theme_font_size_override("font_size", 11)
	toggle_btn.pressed.connect(_on_toggle_pressed)
	add_child(toggle_btn)

	target_label = Label.new()
	target_label.text = "CEL: Szukanie złoża (<= 950 m)..."
	target_label.position = Vector2(12, 80)
	target_label.size = Vector2(336, 22)
	target_label.clip_text = true
	target_label.add_theme_font_size_override("font_size", 11)
	add_child(target_label)

	progress_bar = ProgressBar.new()
	progress_bar.max_value = 100.0
	progress_bar.position = Vector2(12, 106)
	progress_bar.size = Vector2(336, 20)
	progress_bar.add_theme_font_size_override("font_size", 10)
	add_child(progress_bar)

	status_label = Label.new()
	status_label.text = "STAN: --"
	status_label.position = Vector2(12, 134)
	status_label.add_theme_font_size_override("font_size", 11)
	add_child(status_label)

	repair_mod_btn = Button.new()
	repair_mod_btn.text = "NAPRAW LASER"
	repair_mod_btn.position = Vector2(12, 162)
	repair_mod_btn.size = Vector2(336, 28)
	repair_mod_btn.add_theme_font_size_override("font_size", 11)
	repair_mod_btn.pressed.connect(_on_repair_mod)
	add_child(repair_mod_btn)

	hull_label = Label.new()
	hull_label.text = "KADŁUB: 100 / 100 HP"
	hull_label.position = Vector2(12, 212)
	hull_label.add_theme_font_size_override("font_size", 12)
	add_child(hull_label)

	patch_hull_btn = Button.new()
	patch_hull_btn.text = "ZAŁATAJ KADŁUB (+25 HP | -1 ZŁOM)"
	patch_hull_btn.position = Vector2(12, 240)
	patch_hull_btn.size = Vector2(336, 30)
	patch_hull_btn.add_theme_font_size_override("font_size", 11)
	patch_hull_btn.pressed.connect(_on_patch_hull)
	add_child(patch_hull_btn)

func _refresh_ui() -> void:
	if not sim:
		return
	var node = sim.get_node_or_null("mining_01")
	if not node:
		return

	toggle_btn.text = "ON (AKTYWNY)" if node.is_enabled else "OFF"

	if ship:
		progress_bar.value = clampf(ship.mining_progress * 100.0, 0.0, 100.0)
		target_label.text = ship.mining_target_desc

	if node.fault_state != 0 or node.health < 50.0:
		var req: Dictionary = sim.get_repair_requirement("mining_01")
		status_label.text = "AWARIA! " + str(req["hint"])
		status_label.modulate = Color(1.0, 0.35, 0.3) if not bool(req["can_repair"]) else Color(1.0, 0.78, 0.25)
		repair_mod_btn.disabled = not bool(req["can_repair"])
	elif node.voltage_in <= 0.0:
		status_label.text = "STAN: BRAK ZASILANIA"
		status_label.modulate = Color(1.0, 0.78, 0.25)
		repair_mod_btn.disabled = true
	else:
		var eff: int = int(roundf(sim.get_module_efficiency("mining_01") * 100.0))
		status_label.text = "STAN: GOTOWY (SPRAWNOŚĆ: %d%%)" % eff
		status_label.modulate = Color(0.35, 0.95, 0.45)
		repair_mod_btn.disabled = node.health >= 99.0

	hull_label.text = "KADŁUB: %.0f / %.0f HP | ZŁOM: %d | MET: %d" % [
		sim.hull_hp, sim.hull_max_hp, sim.scrap_parts, int(sim.trade_cargo.get("MET", 0))
	]
	patch_hull_btn.disabled = (sim.scrap_parts < 1) or (sim.hull_hp >= sim.hull_max_hp)

func _on_toggle_pressed() -> void:
	if not sim:
		return
	var node = sim.get_node_or_null("mining_01")
	if node:
		node.is_enabled = not node.is_enabled
		_play_click()
		_refresh_ui()

func _on_repair_mod() -> void:
	if sim and sim.repair_system_stepped("mining_01"):
		_play_click()
		_refresh_ui()

func _on_patch_hull() -> void:
	if sim and sim.repair_hull_with_scrap():
		_play_click()
		_refresh_ui()
