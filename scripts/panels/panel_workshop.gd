extends "res://scripts/panels/panel_base.gd"

# PanelWorkshop: Multimetr (sondy pomiarowe napięcia/ciągłości) oraz warsztat awaryjny (crafting).

var selected_probe_id: String = "fuse_01"
var measure_continuity: bool = false

var mode_btn: Button
var lcd_label: Label
var scrap_label: Label
var craft_fuse_btn: Button
var craft_jumper_btn: Button
var craft_patch_btn: Button
var craft_ammo_btn: Button

var probe_defs: Array[Array] = [
	["BATT", "battery_01"],
	["BREAKER", "breaker_01"],
	["FUSE", "fuse_01"],
	["PUMP", "pump_01"],
	["REACTOR", "reactor_01"],
	["COOLING", "cooling_01"],
	["RCS", "rcs_01"],
	["O2", "life_support_01"],
	["ENGINE", "engine_01"],
	["RADAR", "radar_01"],
	["MINING", "mining_01"],
	["WEAPON", "weapon_01"]
]

func _build_ui() -> void:
	_setup_frame("MULTIMETR I WARSZTAT AWARYJNY", Vector2(360, 434))

	mode_btn = Button.new()
	mode_btn.text = "TRYB: NAPIĘCIE [VDC]"
	mode_btn.position = Vector2(12, 42)
	mode_btn.size = Vector2(336, 26)
	mode_btn.add_theme_font_size_override("font_size", 11)
	mode_btn.pressed.connect(_on_mode_pressed)
	add_child(mode_btn)

	for i in range(probe_defs.size()):
		var col: int = i % 4
		var row: int = i / 4
		var btn = Button.new()
		btn.text = probe_defs[i][0]
		btn.position = Vector2(12 + col * 85, 76 + row * 30)
		btn.size = Vector2(80, 26)
		btn.add_theme_font_size_override("font_size", 11)
		var target_id: String = probe_defs[i][1]
		btn.pressed.connect(func():
			selected_probe_id = target_id
			_play_click()
			_refresh_ui()
		)
		add_child(btn)

	var lcd_bg = ColorRect.new()
	lcd_bg.color = Color(0.07, 0.13, 0.08, 1.0)
	lcd_bg.position = Vector2(12, 172)
	lcd_bg.size = Vector2(336, 48)
	add_child(lcd_bg)

	lcd_label = Label.new()
	lcd_label.position = Vector2(20, 178)
	lcd_label.add_theme_font_size_override("font_size", 12)
	lcd_label.text = "SONDA: --"
	lcd_label.modulate = Color(0.55, 1.0, 0.6)
	add_child(lcd_label)

	scrap_label = Label.new()
	scrap_label.text = "ZŁOM: 0 | PROW: 0 | ZWR: 0 | ŁAT: 0"
	scrap_label.position = Vector2(12, 232)
	scrap_label.add_theme_font_size_override("font_size", 12)
	add_child(scrap_label)

	craft_fuse_btn = Button.new()
	craft_fuse_btn.text = "BEZPIECZNIK PROWIZORYCZNY (-2 ZŁOM)"
	craft_fuse_btn.position = Vector2(12, 260)
	craft_fuse_btn.size = Vector2(336, 28)
	craft_fuse_btn.add_theme_font_size_override("font_size", 11)
	craft_fuse_btn.pressed.connect(_on_craft_fuse)
	add_child(craft_fuse_btn)

	craft_jumper_btn = Button.new()
	craft_jumper_btn.text = "ZWORKA MOSTKUJĄCA (-1 ZŁOM)"
	craft_jumper_btn.position = Vector2(12, 294)
	craft_jumper_btn.size = Vector2(336, 28)
	craft_jumper_btn.add_theme_font_size_override("font_size", 11)
	craft_jumper_btn.pressed.connect(_on_craft_jumper)
	add_child(craft_jumper_btn)

	craft_patch_btn = Button.new()
	craft_patch_btn.text = "ŁATA USZCZELNIAJĄCA (-1 ZŁOM)"
	craft_patch_btn.position = Vector2(12, 328)
	craft_patch_btn.size = Vector2(336, 28)
	craft_patch_btn.add_theme_font_size_override("font_size", 11)
	craft_patch_btn.pressed.connect(_on_craft_patch)
	add_child(craft_patch_btn)

	craft_ammo_btn = Button.new()
	craft_ammo_btn.text = "AMUNICJA KINETYCZNA +8 (-1 ZŁOM)"
	craft_ammo_btn.position = Vector2(12, 362)
	craft_ammo_btn.size = Vector2(336, 28)
	craft_ammo_btn.add_theme_font_size_override("font_size", 11)
	craft_ammo_btn.pressed.connect(_on_craft_ammo)
	add_child(craft_ammo_btn)

func _refresh_ui() -> void:
	if not sim:
		return

	mode_btn.text = "TRYB: CIĄGŁOŚĆ [Ω]" if measure_continuity else "TRYB: NAPIĘCIE [VDC]"

	var res: Dictionary = sim.probe_node(selected_probe_id)
	if res.get("found", false):
		var t_tag: String = (" [TIER %d]" % int(res.get("fault_tier", 0))) if int(res.get("fault_tier", 0)) > 0 else ""
		var sp: String = str(res.get("short_pair", ""))
		var sp_txt: String = (" | ZWARCIE: " + sp) if not sp.is_empty() else ""
		if measure_continuity:
			lcd_label.text = "SONDA [%s]%s\nSTAN: %s%s" % [res["id"], t_tag, res["continuity"], sp_txt]
		else:
			lcd_label.text = "SONDA [%s]%s\nNAPIĘCIE: %.2f V | ZDROWIE: %d%%%s" % [res["id"], t_tag, res["voltage"], int(res["health"]), sp_txt]
		lcd_label.modulate = Color(1.0, 0.4, 0.35) if (res["fault"] != 0 or not sp.is_empty()) else Color(0.55, 1.0, 0.6)

	var scrap: int = sim.scrap_parts
	scrap_label.text = "ZŁOM: %d  |  PROW: %d  |  ZWR: %d  |  ŁAT: %d" % [
		scrap, sim.improvised_fuses, sim.spare_jumpers, sim.seal_patches
	]

	craft_fuse_btn.disabled = scrap < 2
	craft_jumper_btn.disabled = scrap < 1
	craft_patch_btn.disabled = scrap < 1
	if craft_ammo_btn:
		craft_ammo_btn.disabled = (scrap < 1) or (sim.kinetic_ammo >= sim.max_kinetic_ammo)

func _on_mode_pressed() -> void:
	measure_continuity = not measure_continuity
	_play_click()
	_refresh_ui()

func _on_craft_fuse() -> void:
	if sim and sim.craft_improvised_fuse():
		_play_click()
		_refresh_ui()

func _on_craft_jumper() -> void:
	if sim and sim.craft_jumper_wire():
		_play_click()
		_refresh_ui()

func _on_craft_patch() -> void:
	if sim and sim.craft_seal_patch():
		_play_click()
		_refresh_ui()

func _on_craft_ammo() -> void:
	if sim and sim.craft_kinetic_ammo():
		_play_click()
		_refresh_ui()
