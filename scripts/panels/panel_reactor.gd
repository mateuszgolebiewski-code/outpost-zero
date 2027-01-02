extends "res://scripts/panels/panel_base.gd"

# PanelReactor: Karta reaktora z minigrą stabilizacji termicznej (Faza 17).

class ThermalWindowBar extends Control:
	var needle: float = 0.15
	var win_min: float = 0.40
	var win_max: float = 0.68
	var hold_prog: float = 0.0

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.08, 0.09, 1.0), true)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.32, 0.40, 0.42, 0.9), false, 1.0)
		var gx: float = win_min * size.x
		var gw: float = (win_max - win_min) * size.x
		draw_rect(Rect2(gx, 2, gw, size.y - 4), Color(0.22, 0.68, 0.36, 0.45), true)
		var nx: float = clampf(needle, 0.0, 1.0) * size.x
		var in_zone: bool = needle >= win_min and needle <= win_max
		draw_rect(Rect2(nx - 3, 0, 6, size.y), Color(0.35, 1.0, 0.45) if in_zone else Color(1.0, 0.42, 0.25), true)
		# Pasek postępu stabilizacji u dołu
		draw_rect(Rect2(0, size.y - 5, size.x * clampf(hold_prog, 0.0, 1.0), 5), Color(0.95, 0.72, 0.18, 0.95), true)

var power_btn: Button
var rods_label: Label
var rods_slider: HSlider
var output_bar: ProgressBar
var status_label: Label
var repair_btn: Button

var stab_root: Control
var stab_bar: ThermalWindowBar
var stab_hint: Label
var _needle_val: float = 0.15
var _hold_progress: float = 0.0

func _build_ui() -> void:
	_setup_frame("REAKTOR GŁÓWNY - KONTROLA MOCY", Vector2(360, 386))

	var p_lbl = Label.new()
	p_lbl.text = "STAN REAKTORA:"
	p_lbl.position = Vector2(16, 50)
	add_child(p_lbl)

	power_btn = Button.new()
	power_btn.text = "ONLINE"
	power_btn.position = Vector2(220, 44)
	power_btn.size = Vector2(124, 30)
	power_btn.pressed.connect(_on_power_pressed)
	add_child(power_btn)

	rods_label = Label.new()
	rods_label.text = "PRĘTY KONTROLNE: 100%"
	rods_label.position = Vector2(16, 90)
	add_child(rods_label)

	rods_slider = HSlider.new()
	rods_slider.min_value = 25.0
	rods_slider.max_value = 100.0
	rods_slider.step = 5.0
	rods_slider.value = 100.0
	rods_slider.position = Vector2(16, 114)
	rods_slider.size = Vector2(328, 22)
	rods_slider.value_changed.connect(_on_rods_changed)
	add_child(rods_slider)

	var out_lbl = Label.new()
	out_lbl.text = "MOC WYJŚCIOWA (min. 20% dla napędu):"
	out_lbl.position = Vector2(16, 146)
	out_lbl.add_theme_font_size_override("font_size", 11)
	add_child(out_lbl)

	output_bar = ProgressBar.new()
	output_bar.max_value = 100.0
	output_bar.position = Vector2(16, 170)
	output_bar.size = Vector2(328, 22)
	add_child(output_bar)

	status_label = Label.new()
	status_label.text = "STAN: STABILNY"
	status_label.position = Vector2(16, 200)
	status_label.size = Vector2(328, 34)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD
	status_label.add_theme_font_size_override("font_size", 11)
	add_child(status_label)

	stab_root = Control.new()
	stab_root.position = Vector2(16, 240)
	stab_root.size = Vector2(328, 56)
	stab_root.visible = false
	add_child(stab_root)

	stab_hint = Label.new()
	stab_hint.text = "PRZYTRZYMAJ PRZYCISK ABY UTRZYMAĆ WSKAZÓWKĘ W ZIELONYM OKNIE"
	stab_hint.position = Vector2(0, 0)
	stab_hint.size = Vector2(328, 20)
	stab_hint.add_theme_font_size_override("font_size", 9)
	stab_hint.modulate = UiTheme.AMBER
	stab_root.add_child(stab_hint)

	stab_bar = ThermalWindowBar.new()
	stab_bar.position = Vector2(0, 20)
	stab_bar.size = Vector2(328, 28)
	stab_root.add_child(stab_bar)

	repair_btn = Button.new()
	repair_btn.text = "STABILIZUJ PRĘTY (PRZYTRZYMAJ)"
	repair_btn.position = Vector2(16, 314)
	repair_btn.size = Vector2(328, 36)
	add_child(repair_btn)

func _process(delta: float) -> void:
	if not visible or not sim or not stab_root.visible:
		return
	var node = sim.get_node_or_null("reactor_01")
	if not node or (node.fault_state == 0 and node.health >= 50.0):
		return
	var req: Dictionary = sim.get_repair_requirement("reactor_01")
	if not bool(req["can_repair"]):
		_hold_progress = 0.0
		stab_bar.hold_prog = 0.0
		stab_bar.queue_redraw()
		return

	if repair_btn.button_pressed:
		_needle_val = clampf(_needle_val + 0.58 * delta, 0.0, 1.0)
	else:
		_needle_val = clampf(_needle_val - 0.52 * delta, 0.0, 1.0)

	if _needle_val >= stab_bar.win_min and _needle_val <= stab_bar.win_max:
		_hold_progress = minf(1.0, _hold_progress + delta * 0.52)
		if _hold_progress >= 1.0:
			_hold_progress = 0.0
			_needle_val = 0.15
			if sim.repair_system_stepped("reactor_01"):
				_play_click()
				_refresh_ui()
	else:
		_hold_progress = maxf(0.0, _hold_progress - delta * 0.25)

	stab_bar.needle = _needle_val
	stab_bar.hold_prog = _hold_progress
	stab_bar.queue_redraw()
	stab_hint.text = "STABILIZACJA: %d%% — TRZYMAJ WSKAZÓWKĘ W ZIELONYM OKNIE!" % int(roundf(_hold_progress * 100.0))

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
		var ready: bool = bool(req["can_repair"])
		status_label.text = "AWARIA! " + str(req["hint"])
		status_label.modulate = Color(1.0, 0.35, 0.3) if not ready else Color(1.0, 0.78, 0.25)
		stab_root.visible = ready
		repair_btn.disabled = not ready
	elif not node.is_enabled:
		stab_root.visible = false
		status_label.text = "STAN: WYŁĄCZONY (SCRAM)"
		status_label.modulate = Color(1.0, 0.78, 0.25)
		repair_btn.disabled = true
	else:
		stab_root.visible = false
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
