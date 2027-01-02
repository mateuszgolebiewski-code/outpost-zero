extends "res://scripts/panels/panel_base.gd"

# PanelLifeSupport: Karta podtrzymywania życia O2 z minigrą uszczelniania hold & release (Faza 17).

class SealWeldBarO2 extends Control:
	var val: float = 0.0
	var target_min: float = 0.55
	var target_max: float = 0.80

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.08, 0.09, 1.0), true)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.32, 0.40, 0.42, 0.9), false, 1.0)
		draw_rect(Rect2(target_min * size.x, 2, (target_max - target_min) * size.x, size.y - 4), Color(0.22, 0.75, 0.38, 0.45), true)
		var col := Color(0.35, 0.95, 0.45) if (val >= target_min and val <= target_max) else (Color(1.0, 0.32, 0.25) if val > target_max else Color(0.95, 0.72, 0.2))
		draw_rect(Rect2(2, 4, (size.x - 4) * clampf(val, 0.0, 1.0), size.y - 8), col, true)

var scrubber_btn: Button
var o2_bar: ProgressBar
var status_label: Label
var repair_btn: Button

var weld_root: Control
var weld_bar: SealWeldBarO2
var weld_hint: Label
var _weld_val: float = 0.0
var _was_holding: bool = false

func _build_ui() -> void:
	_setup_frame("PODTRZYMYWANIE ŻYCIA (O2)", Vector2(360, 344))

	var s_lbl = Label.new()
	s_lbl.text = "GENERATOR / PŁUCZKA O2:"
	s_lbl.position = Vector2(16, 52)
	add_child(s_lbl)

	scrubber_btn = Button.new()
	scrubber_btn.text = "ON"
	scrubber_btn.position = Vector2(220, 46)
	scrubber_btn.size = Vector2(124, 30)
	scrubber_btn.pressed.connect(_on_scrubber_pressed)
	add_child(scrubber_btn)

	var o_lbl = Label.new()
	o_lbl.text = "POZIOM TLENU W KABINIE:"
	o_lbl.position = Vector2(16, 94)
	add_child(o_lbl)

	o2_bar = ProgressBar.new()
	o2_bar.max_value = 100.0
	o2_bar.position = Vector2(16, 120)
	o2_bar.size = Vector2(328, 22)
	add_child(o2_bar)

	status_label = Label.new()
	status_label.text = "STAN: OK"
	status_label.position = Vector2(16, 152)
	status_label.size = Vector2(328, 36)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	status_label.add_theme_font_size_override("font_size", 11)
	add_child(status_label)

	weld_root = Control.new()
	weld_root.position = Vector2(16, 198)
	weld_root.size = Vector2(328, 52)
	weld_root.visible = false
	add_child(weld_root)

	weld_hint = Label.new()
	weld_hint.text = "PRZYTRZYMAJ I PUŚĆ W ZIELONEJ STREFIE (55-80%)"
	weld_hint.position = Vector2(0, 0)
	weld_hint.add_theme_font_size_override("font_size", 10)
	weld_hint.modulate = UiTheme.AMBER
	weld_root.add_child(weld_hint)

	weld_bar = SealWeldBarO2.new()
	weld_bar.position = Vector2(0, 20)
	weld_bar.size = Vector2(328, 24)
	weld_root.add_child(weld_bar)

	repair_btn = Button.new()
	repair_btn.text = "WYMIEŃ FILTR / USZCZELNIJ (HOLD)"
	repair_btn.position = Vector2(16, 272)
	repair_btn.size = Vector2(328, 36)
	add_child(repair_btn)

func _process(delta: float) -> void:
	if not visible or not weld_root.visible or not sim:
		return
	var holding: bool = repair_btn.button_pressed
	if holding:
		_was_holding = true
		_weld_val += delta * 0.72
		if _weld_val >= 1.0:
			_weld_val = 0.0
			_was_holding = false
			weld_hint.text = "PRZEGRZANO USZCZELKĘ! SPRÓBUJ PONOWNIE"
			var a_mgr = get_node_or_null("/root/AudioManager")
			if a_mgr:
				a_mgr.play_sfx("fuse_blow", 0.45)
	elif _was_holding:
		_was_holding = false
		if _weld_val >= weld_bar.target_min and _weld_val <= weld_bar.target_max:
			if sim.repair_system_stepped("life_support_01"):
				_play_click()
				weld_root.visible = false
				_refresh_ui()
		else:
			weld_hint.text = "NIESZCZELNY FILTR (%d%%) — PUŚĆ W 55-80%%!" % int(roundf(_weld_val * 100.0))
		_weld_val = 0.0

	weld_bar.val = _weld_val
	weld_bar.queue_redraw()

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
		var ready: bool = bool(req["can_repair"])
		status_label.text = "AWARIA! " + str(req["hint"])
		status_label.modulate = Color(1.0, 0.35, 0.3) if not ready else Color(1.0, 0.78, 0.25)
		weld_root.visible = ready
		repair_btn.disabled = not ready
	elif node.voltage_in <= 0.0:
		weld_root.visible = false
		status_label.text = "STAN: BRAK ZASILANIA"
		status_label.modulate = Color(1.0, 0.78, 0.25)
		repair_btn.disabled = true
	else:
		weld_root.visible = false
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
