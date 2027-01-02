extends "res://scripts/panels/panel_base.gd"

# PanelRadar: Karta radaru z oscyloskopem CRT (Faza 17: dostrajanie częstotliwości i fazy przy awarii anteny).

class OscilloscopeControl extends Control:
	var target_freq: float = 2.0
	var target_phase: float = 1.2
	var player_freq: float = 1.0
	var player_phase: float = 0.0
	var sync_pct: float = 0.0

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.09, 0.07, 1.0), true)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.28, 0.42, 0.34, 0.9), false, 1.0)
		var mid_y: float = size.y * 0.5
		var amp: float = size.y * 0.36
		draw_line(Vector2(0, mid_y), Vector2(size.x, mid_y), Color(0.18, 0.30, 0.22, 0.7), 1.0)

		var target_pts := PackedVector2Array()
		var player_pts := PackedVector2Array()
		var steps: int = 64
		for i in range(steps + 1):
			var u: float = float(i) / float(steps)
			var x: float = u * size.x
			target_pts.append(Vector2(x, mid_y - sin(u * TAU * target_freq + target_phase) * amp))
			player_pts.append(Vector2(x, mid_y - sin(u * TAU * player_freq + player_phase) * amp))

		draw_polyline(target_pts, Color(0.95, 0.72, 0.22, 0.7), 1.8)
		var p_col := Color(0.28, 0.95, 0.45, 0.95) if sync_pct >= 90.0 else Color(0.45, 0.85, 0.95, 0.9)
		draw_polyline(player_pts, p_col, 2.0)

var ship: Node
var power_btn: Button
var gain_label: Label
var gain_slider: HSlider
var status_label: Label
var repair_btn: Button
var contacts_label: Label

# Subpanel oscyloskopu (Faza 17)
var scope_panel: Control
var scope_view: OscilloscopeControl
var freq_slider: HSlider
var phase_slider: HSlider
var sync_label: Label
var _scope_seeded: bool = false

func _build_ui() -> void:
	_setup_frame("RADAR TAKTYCZNY / SKANER", Vector2(360, 468))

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
	status_label.size = Vector2(336, 30)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	status_label.add_theme_font_size_override("font_size", 11)
	add_child(status_label)

	scope_panel = Control.new()
	scope_panel.position = Vector2(12, 166)
	scope_panel.size = Vector2(336, 126)
	scope_panel.visible = false
	add_child(scope_panel)

	scope_view = OscilloscopeControl.new()
	scope_view.position = Vector2(0, 0)
	scope_view.size = Vector2(336, 62)
	scope_panel.add_child(scope_view)

	sync_label = Label.new()
	sync_label.text = "SYNCHRONIZACJA: 0% (wymagane >= 90%)"
	sync_label.position = Vector2(0, 64)
	sync_label.add_theme_font_size_override("font_size", 10)
	scope_panel.add_child(sync_label)

	var f_lbl = Label.new()
	f_lbl.text = "CZĘST."
	f_lbl.position = Vector2(0, 84)
	f_lbl.add_theme_font_size_override("font_size", 10)
	scope_panel.add_child(f_lbl)

	freq_slider = HSlider.new()
	freq_slider.min_value = 1.0
	freq_slider.max_value = 4.0
	freq_slider.step = 0.1
	freq_slider.value = 1.0
	freq_slider.position = Vector2(54, 82)
	freq_slider.size = Vector2(282, 18)
	freq_slider.value_changed.connect(func(_v): _update_scope())
	scope_panel.add_child(freq_slider)

	var ph_lbl = Label.new()
	ph_lbl.text = "FAZA"
	ph_lbl.position = Vector2(0, 106)
	ph_lbl.add_theme_font_size_override("font_size", 10)
	scope_panel.add_child(ph_lbl)

	phase_slider = HSlider.new()
	phase_slider.min_value = 0.0
	phase_slider.max_value = 6.2
	phase_slider.step = 0.1
	phase_slider.value = 0.0
	phase_slider.position = Vector2(54, 104)
	phase_slider.size = Vector2(282, 18)
	phase_slider.value_changed.connect(func(_v): _update_scope())
	scope_panel.add_child(phase_slider)

	repair_btn = Button.new()
	repair_btn.text = "KALIBRUJ / NAPRAW"
	repair_btn.position = Vector2(12, 296)
	repair_btn.size = Vector2(336, 28)
	repair_btn.add_theme_font_size_override("font_size", 11)
	repair_btn.pressed.connect(_on_repair_pressed)
	add_child(repair_btn)

	var contacts_bg = ColorRect.new()
	contacts_bg.color = Color(0.06, 0.11, 0.08, 1.0)
	contacts_bg.position = Vector2(12, 334)
	contacts_bg.size = Vector2(336, 122)
	add_child(contacts_bg)

	contacts_label = Label.new()
	contacts_label.position = Vector2(20, 340)
	contacts_label.size = Vector2(320, 110)
	contacts_label.clip_text = true
	contacts_label.add_theme_font_size_override("font_size", 11)
	contacts_label.modulate = Color(0.45, 0.95, 0.65)
	contacts_label.text = "KONTAKTY W ZASIĘGU: --"
	add_child(contacts_label)

func _update_scope() -> void:
	if not scope_view:
		return
	scope_view.player_freq = freq_slider.value
	scope_view.player_phase = phase_slider.value
	var df: float = absf(scope_view.player_freq - scope_view.target_freq) / 3.0
	var dp: float = absf(wrapf(scope_view.player_phase - scope_view.target_phase, -PI, PI)) / PI
	var sync: float = clampf((1.0 - (df * 0.65 + dp * 0.55)) * 100.0, 0.0, 100.0)
	scope_view.sync_pct = sync
	sync_label.text = "SYNCHRONIZACJA: %d%% (wymagane >= 90%%)" % int(roundf(sync))
	sync_label.modulate = UiTheme.CRT_GREEN if sync >= 90.0 else UiTheme.AMBER
	scope_view.queue_redraw()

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
		if not _scope_seeded:
			_scope_seeded = true
			scope_view.target_freq = snappedf(randf_range(1.6, 3.6), 0.2)
			scope_view.target_phase = snappedf(randf_range(0.8, 5.4), 0.2)
			freq_slider.set_value_no_signal(1.0)
			phase_slider.set_value_no_signal(0.0)
		var req: Dictionary = sim.get_repair_requirement("radar_01")
		var step1_ok: bool = bool(req["can_repair"])
		scope_panel.visible = step1_ok
		_update_scope()
		var synced: bool = scope_view.sync_pct >= 90.0
		if not step1_ok:
			status_label.text = "AWARIA! " + str(req["hint"])
			status_label.modulate = Color(1.0, 0.35, 0.3)
			repair_btn.disabled = true
		elif not synced:
			status_label.text = "KROK 2/2: Zgraj falę zieloną z żółtą (>= 90%)!"
			status_label.modulate = UiTheme.AMBER
			repair_btn.disabled = true
		else:
			status_label.text = "SYGNAŁ ZSYNCHRONIZOWANY — GOTOWE!"
			status_label.modulate = UiTheme.CRT_GREEN
			repair_btn.disabled = false
	elif node.voltage_in <= 0.0 or not node.is_enabled:
		_scope_seeded = false
		scope_panel.visible = false
		status_label.text = "STAN: OFFLINE (0 m)"
		status_label.modulate = Color(1.0, 0.78, 0.25)
		repair_btn.disabled = true
	else:
		_scope_seeded = false
		scope_panel.visible = false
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
	if scope_view.sync_pct < 90.0:
		return
	if sim and sim.repair_system_stepped("radar_01"):
		_scope_seeded = false
		scope_panel.visible = false
		_play_click()
		_refresh_ui()
