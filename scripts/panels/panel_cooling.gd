extends "res://scripts/panels/panel_base.gd"

# PanelCooling: Karta układu chłodzenia z minigrą uszczelniania hold & release (Faza 17).

class SealWeldBar extends Control:
	var val: float = 0.0
	var target_min: float = 0.55
	var target_max: float = 0.80

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.08, 0.09, 1.0), true)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.32, 0.40, 0.42, 0.9), false, 1.0)
		draw_rect(Rect2(target_min * size.x, 2, (target_max - target_min) * size.x, size.y - 4), Color(0.22, 0.75, 0.38, 0.45), true)
		var col := Color(0.35, 0.95, 0.45) if (val >= target_min and val <= target_max) else (Color(1.0, 0.32, 0.25) if val > target_max else Color(0.95, 0.72, 0.2))
		draw_rect(Rect2(2, 4, (size.x - 4) * clampf(val, 0.0, 1.0), size.y - 8), col, true)

var pump_btn: Button
var valve_slider: HSlider
var valve_label: Label
var pressure_bar: ProgressBar
var status_label: Label
var repair_btn: Button

var weld_root: Control
var weld_bar: SealWeldBar
var weld_hint: Label
var _weld_val: float = 0.0
var _was_holding: bool = false

func _build_ui() -> void:
	_setup_frame("UKŁAD CHŁODZENIA - OBIEG GŁÓWNY", Vector2(360, 386))

	var p_lbl = Label.new()
	p_lbl.text = "POMPA CHŁODZIWA:"
	p_lbl.position = Vector2(16, 50)
	add_child(p_lbl)

	pump_btn = Button.new()
	pump_btn.text = "ON"
	pump_btn.position = Vector2(220, 44)
	pump_btn.size = Vector2(124, 30)
	pump_btn.pressed.connect(_on_pump_pressed)
	add_child(pump_btn)

	valve_label = Label.new()
	valve_label.text = "ZAWÓR PRZEPŁYWU: 100%"
	valve_label.position = Vector2(16, 88)
	add_child(valve_label)

	valve_slider = HSlider.new()
	valve_slider.min_value = 20.0
	valve_slider.max_value = 100.0
	valve_slider.step = 5.0
	valve_slider.value = 100.0
	valve_slider.position = Vector2(16, 112)
	valve_slider.size = Vector2(328, 22)
	valve_slider.value_changed.connect(_on_valve_changed)
	add_child(valve_slider)

	var bar_lbl = Label.new()
	bar_lbl.text = "CIŚNIENIE OBIEGU:"
	bar_lbl.position = Vector2(16, 144)
	add_child(bar_lbl)

	pressure_bar = ProgressBar.new()
	pressure_bar.max_value = 100.0
	pressure_bar.position = Vector2(16, 168)
	pressure_bar.size = Vector2(328, 22)
	add_child(pressure_bar)

	status_label = Label.new()
	status_label.text = "STAN: OK"
	status_label.position = Vector2(16, 198)
	status_label.size = Vector2(328, 34)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	status_label.add_theme_font_size_override("font_size", 11)
	add_child(status_label)

	weld_root = Control.new()
	weld_root.position = Vector2(16, 240)
	weld_root.size = Vector2(328, 52)
	weld_root.visible = false
	add_child(weld_root)

	weld_hint = Label.new()
	weld_hint.text = "PRZYTRZYMAJ I PUŚĆ W ZIELONEJ STREFIE (55-80%)"
	weld_hint.position = Vector2(0, 0)
	weld_hint.add_theme_font_size_override("font_size", 10)
	weld_hint.modulate = UiTheme.AMBER
	weld_root.add_child(weld_hint)

	weld_bar = SealWeldBar.new()
	weld_bar.position = Vector2(0, 20)
	weld_bar.size = Vector2(328, 24)
	weld_root.add_child(weld_bar)

	repair_btn = Button.new()
	repair_btn.text = "SPAWAJ / USZCZELNIJ (HOLD & RELEASE)"
	repair_btn.position = Vector2(16, 314)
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
			weld_hint.text = "PRZEGRZANO SPOINĘ! SPRÓBUJ PONOWNIE (55-80%)"
			var a_mgr = get_node_or_null("/root/AudioManager")
			if a_mgr:
				a_mgr.play_sfx("fuse_blow", 0.45)
	elif _was_holding:
		_was_holding = false
		if _weld_val >= weld_bar.target_min and _weld_val <= weld_bar.target_max:
			if sim.repair_system_stepped("cooling_01"):
				_play_click()
				weld_root.visible = false
				_refresh_ui()
		else:
			weld_hint.text = "NIEUDANY ZGRZEW (%d%%) — PUŚĆ W 55-80%%!" % int(roundf(_weld_val * 100.0))
		_weld_val = 0.0

	weld_bar.val = _weld_val
	weld_bar.queue_redraw()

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
