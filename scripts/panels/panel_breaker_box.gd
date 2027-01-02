extends "res://scripts/panels/panel_base.gd"

# PanelBreakerBox: Interaktywna karta Rozdzielni Elektrycznej (BUS A, BUS B, bezpiecznik, zworka, bateria awaryjna).

var breaker_node: Node
var fuse_node: Node
var pump_node: Node

var breaker_btn: Button
var bus_b_btn: Button
var fuse_status_label: Label
var spare_fuses_label: Label
var fuse_replace_btn: Button
var jumper_btn: Button
var pump_led: ColorRect
var pump_voltage_label: Label
var batt_bar: ProgressBar
var batt_label: Label
var patch_root: Control
var patch_hint: Label

func _build_ui() -> void:
	_setup_frame("ROZDZIELNIA - BUS A / BUS B & BATERIA", Vector2(360, 488))

	var breaker_label = Label.new()
	breaker_label.text = "BUS A (NAPĘD/CHŁODZ.):"
	breaker_label.position = Vector2(16, 48)
	breaker_label.add_theme_font_size_override("font_size", 11)
	add_child(breaker_label)

	breaker_btn = Button.new()
	breaker_btn.text = "ON"
	breaker_btn.position = Vector2(220, 42)
	breaker_btn.size = Vector2(124, 30)
	breaker_btn.pressed.connect(_on_breaker_pressed)
	add_child(breaker_btn)

	var bus_b_label = Label.new()
	bus_b_label.text = "BUS B (O2/RDR/RCS/BROŃ):"
	bus_b_label.position = Vector2(16, 86)
	bus_b_label.add_theme_font_size_override("font_size", 11)
	add_child(bus_b_label)

	bus_b_btn = Button.new()
	bus_b_btn.text = "ON"
	bus_b_btn.position = Vector2(220, 80)
	bus_b_btn.size = Vector2(124, 30)
	bus_b_btn.pressed.connect(_on_bus_b_pressed)
	add_child(bus_b_btn)

	var fuse_title = Label.new()
	fuse_title.text = "FUSE 01:"
	fuse_title.position = Vector2(16, 128)
	add_child(fuse_title)

	fuse_status_label = Label.new()
	fuse_status_label.text = "OK"
	fuse_status_label.position = Vector2(88, 128)
	add_child(fuse_status_label)

	spare_fuses_label = Label.new()
	spare_fuses_label.text = "ZAPAS: 0 | PROWIZ: 0 | ZWORKI: 0"
	spare_fuses_label.position = Vector2(16, 158)
	spare_fuses_label.add_theme_font_size_override("font_size", 11)
	add_child(spare_fuses_label)

	fuse_replace_btn = Button.new()
	fuse_replace_btn.text = "WYMIEŃ BEZPIECZNIK"
	fuse_replace_btn.position = Vector2(160, 122)
	fuse_replace_btn.size = Vector2(184, 30)
	fuse_replace_btn.pressed.connect(_on_replace_fuse_pressed)
	add_child(fuse_replace_btn)

	jumper_btn = Button.new()
	jumper_btn.text = "ZAŁÓŻ ZWORKĘ MOSTKUJĄCĄ"
	jumper_btn.position = Vector2(16, 186)
	jumper_btn.size = Vector2(328, 32)
	jumper_btn.pressed.connect(_on_jumper_pressed)
	add_child(jumper_btn)

	var pump_title = Label.new()
	pump_title.text = "PUMP 01:"
	pump_title.position = Vector2(16, 236)
	add_child(pump_title)

	pump_led = ColorRect.new()
	pump_led.color = Color(0.2, 0.9, 0.2, 1.0)
	pump_led.position = Vector2(104, 234)
	pump_led.size = Vector2(24, 24)
	add_child(pump_led)

	pump_voltage_label = Label.new()
	pump_voltage_label.text = "VOLTAGE: 0.00 V"
	pump_voltage_label.position = Vector2(160, 236)
	add_child(pump_voltage_label)

	batt_label = Label.new()
	batt_label.text = "BATERIA AWARYJNA: 100%"
	batt_label.position = Vector2(16, 290)
	batt_label.add_theme_font_size_override("font_size", 11)
	add_child(batt_label)

	batt_bar = ProgressBar.new()
	batt_bar.max_value = 100.0
	batt_bar.value = 100.0
	batt_bar.position = Vector2(16, 316)
	batt_bar.size = Vector2(328, 22)
	UiTheme.apply_progress_style(batt_bar, UiTheme.CRT_GREEN)
	add_child(batt_bar)

	patch_root = Control.new()
	patch_root.position = Vector2(16, 356)
	patch_root.size = Vector2(328, 72)
	patch_root.visible = false
	add_child(patch_root)

	patch_hint = Label.new()
	patch_hint.text = "KROSOWNICA: ZWARCIE! SPRAWDŹ PINY W [M]"
	patch_hint.position = Vector2(0, 0)
	patch_hint.add_theme_font_size_override("font_size", 10)
	patch_hint.modulate = UiTheme.ALERT_RED
	patch_root.add_child(patch_hint)

	var pairs := ["A-B", "B-C", "A-C"]
	for i in range(pairs.size()):
		var p_btn := Button.new()
		p_btn.text = "MOSTEK " + pairs[i]
		p_btn.position = Vector2(i * 112, 22)
		p_btn.size = Vector2(104, 30)
		p_btn.add_theme_font_size_override("font_size", 10)
		var pair_id: String = pairs[i]
		p_btn.pressed.connect(func():
			if sim and sim.attempt_pin_patch(pair_id):
				_play_click()
			_refresh_ui()
		)
		patch_root.add_child(p_btn)

func _fetch_nodes() -> bool:
	if not sim:
		return false
	breaker_node = sim.get_node_or_null("breaker_01")
	fuse_node = sim.get_node_or_null("fuse_01")
	pump_node = sim.get_node_or_null("pump_01")
	return breaker_node != null and fuse_node != null and pump_node != null

func _refresh_ui() -> void:
	if not _fetch_nodes():
		return

	breaker_btn.text = "ON" if breaker_node.is_enabled else "OFF"
	if bus_b_btn:
		bus_b_btn.text = "ON" if sim.bus_b_enabled else "OFF"

	var spares: int = sim.spare_fuses
	var improv: int = sim.improvised_fuses
	var jumpers: int = sim.spare_jumpers
	spare_fuses_label.text = "ZAPAS: %d | PROWIZ: %d | ZWORKI: %d" % [spares, improv, jumpers]

	if fuse_node.is_enabled and fuse_node.health > 0.0:
		if sim.fuse_is_improvised:
			fuse_status_label.text = "PROWIZ."
			fuse_status_label.modulate = Color(1.0, 0.78, 0.25)
		else:
			fuse_status_label.text = "OK"
			fuse_status_label.modulate = Color(0.3, 1.0, 0.3)
		fuse_replace_btn.text = "WYMIEŃ BEZPIECZNIK"
		fuse_replace_btn.disabled = true
	else:
		fuse_status_label.text = "SPALONY!"
		fuse_status_label.modulate = Color(1.0, 0.3, 0.3)
		if not sim.bus_short_pair.is_empty():
			fuse_replace_btn.text = "NAJPIERW USUŃ ZWARCIE!"
			fuse_replace_btn.disabled = true
		elif spares > 0:
			fuse_replace_btn.text = "WYMIEŃ (-1 ZAPAS)"
			fuse_replace_btn.disabled = false
		elif improv > 0:
			fuse_replace_btn.text = "WYMIEŃ (-1 PROWIZ.)"
			fuse_replace_btn.disabled = false
		else:
			fuse_replace_btn.text = "BRAK BEZPIECZNIKÓW!"
			fuse_replace_btn.disabled = true

	if patch_root:
		patch_root.visible = not sim.bus_short_pair.is_empty()

	if sim.fuse_jumper_active:
		jumper_btn.text = "ZDEJMIJ ZWORKĘ (!)"
		jumper_btn.modulate = Color(1.0, 0.72, 0.25)
		jumper_btn.disabled = false
	else:
		jumper_btn.text = "ZAŁÓŻ ZWORKĘ MOSTKUJĄCĄ"
		jumper_btn.modulate = Color(1.0, 1.0, 1.0)
		jumper_btn.disabled = jumpers <= 0

	pump_led.color = Color(0.2, 0.95, 0.2) if (pump_node.is_enabled and pump_node.voltage_in > 0.0) else Color(0.95, 0.2, 0.2)
	pump_voltage_label.text = "VOLTAGE: %.2f V" % pump_node.voltage_in

	if batt_bar and batt_label:
		var bc: float = float(sim.battery_charge)
		batt_bar.value = bc
		var r_n = sim.get_node_or_null("reactor_01")
		var r_on: bool = r_n != null and r_n.is_enabled and r_n.pressure_in > 20.0
		var st_str: String = "ŁADOWANIE" if (r_on and bc < 99.5) else ("CZUWANIE" if r_on else "ROZŁADOWANIE!")
		batt_label.text = "BATERIA AWARYJNA: %d%% [%s]" % [int(bc), st_str]
		var col: Color = UiTheme.CRT_GREEN if bc > 50.0 else (UiTheme.AMBER if bc > 20.0 else UiTheme.ALERT_RED)
		batt_label.modulate = col
		UiTheme.apply_progress_style(batt_bar, col)

func _on_breaker_pressed() -> void:
	if sim:
		sim.toggle_breaker("breaker_01")
		_play_click()
		_refresh_ui()

func _on_bus_b_pressed() -> void:
	if sim and sim.has_method("toggle_bus_b"):
		sim.toggle_bus_b()
		_play_click()
		_refresh_ui()

func _on_replace_fuse_pressed() -> void:
	if sim and sim.replace_fuse("fuse_01"):
		_play_click()
	_refresh_ui()

func _on_jumper_pressed() -> void:
	if sim and sim.toggle_fuse_jumper():
		_play_click()
	_refresh_ui()
