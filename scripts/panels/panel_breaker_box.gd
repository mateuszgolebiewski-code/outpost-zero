extends "res://scripts/panels/panel_base.gd"

# PanelBreakerBox: Interaktywna karta Rozdzielni Elektrycznej (Tactile UI).

var breaker_node: Node
var fuse_node: Node
var pump_node: Node

var breaker_btn: Button
var fuse_status_label: Label
var spare_fuses_label: Label
var fuse_replace_btn: Button
var fuse_blow_btn: Button
var pump_led: ColorRect
var pump_voltage_label: Label

func _build_ui() -> void:
	_setup_frame("ROZDZIELNIA ELEKTRYCZNA - BUS A", Vector2(360, 340))

	var breaker_label = Label.new()
	breaker_label.text = "BREAKER 01 (POMPA):"
	breaker_label.position = Vector2(16, 58)
	add_child(breaker_label)

	breaker_btn = Button.new()
	breaker_btn.text = "ON"
	breaker_btn.position = Vector2(220, 52)
	breaker_btn.size = Vector2(124, 34)
	breaker_btn.pressed.connect(_on_breaker_pressed)
	add_child(breaker_btn)

	var fuse_title = Label.new()
	fuse_title.text = "FUSE 01:"
	fuse_title.position = Vector2(16, 108)
	add_child(fuse_title)

	fuse_status_label = Label.new()
	fuse_status_label.text = "OK"
	fuse_status_label.position = Vector2(96, 108)
	add_child(fuse_status_label)

	spare_fuses_label = Label.new()
	spare_fuses_label.text = "ZAPASOWE: 0"
	spare_fuses_label.position = Vector2(16, 136)
	add_child(spare_fuses_label)

	fuse_replace_btn = Button.new()
	fuse_replace_btn.text = "WYMIEŃ BEZPIECZNIK"
	fuse_replace_btn.position = Vector2(160, 104)
	fuse_replace_btn.size = Vector2(184, 34)
	fuse_replace_btn.pressed.connect(_on_replace_fuse_pressed)
	add_child(fuse_replace_btn)

	fuse_blow_btn = Button.new()
	fuse_blow_btn.text = "SYMULUJ SPALENIE"
	fuse_blow_btn.position = Vector2(160, 146)
	fuse_blow_btn.size = Vector2(184, 30)
	fuse_blow_btn.pressed.connect(_on_blow_fuse_pressed)
	add_child(fuse_blow_btn)

	var pump_title = Label.new()
	pump_title.text = "PUMP 01:"
	pump_title.position = Vector2(16, 212)
	add_child(pump_title)

	pump_led = ColorRect.new()
	pump_led.color = Color(0.2, 0.9, 0.2, 1.0)
	pump_led.position = Vector2(104, 210)
	pump_led.size = Vector2(24, 24)
	add_child(pump_led)

	pump_voltage_label = Label.new()
	pump_voltage_label.text = "VOLTAGE: 0.00 V"
	pump_voltage_label.position = Vector2(160, 212)
	add_child(pump_voltage_label)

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

	var spares: int = sim.spare_fuses if "spare_fuses" in sim else 0
	spare_fuses_label.text = "ZAPASOWE: %d" % spares

	if fuse_node.is_enabled and fuse_node.health > 0.0:
		fuse_status_label.text = "OK"
		fuse_status_label.modulate = Color(0.3, 1.0, 0.3)
		fuse_replace_btn.text = "WYMIEŃ BEZPIECZNIK"
		fuse_replace_btn.disabled = true
	else:
		fuse_status_label.text = "SPALONY!"
		fuse_status_label.modulate = Color(1.0, 0.3, 0.3)
		if spares > 0:
			fuse_replace_btn.text = "WYMIEŃ (-1 ZAPAS)"
			fuse_replace_btn.disabled = false
		else:
			fuse_replace_btn.text = "BRAK ZAPASOWYCH!"
			fuse_replace_btn.disabled = true

	if pump_node.is_enabled and pump_node.voltage_in > 0.0:
		pump_led.color = Color(0.2, 0.95, 0.2)
	else:
		pump_led.color = Color(0.95, 0.2, 0.2)

	pump_voltage_label.text = "VOLTAGE: %.2f V" % pump_node.voltage_in

func _on_breaker_pressed() -> void:
	if not sim:
		return
	sim.toggle_breaker("breaker_01")
	_play_click()
	_refresh_ui()

func _on_replace_fuse_pressed() -> void:
	if not sim:
		return
	if sim.replace_fuse("fuse_01"):
		_play_click()
	_refresh_ui()

func _on_blow_fuse_pressed() -> void:
	if not sim:
		return
	sim.blow_fuse("fuse_01")
	_play_click()
	_refresh_ui()
