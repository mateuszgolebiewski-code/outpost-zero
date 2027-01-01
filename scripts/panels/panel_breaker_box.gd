extends "res://scripts/panels/panel_base.gd"

# PanelBreakerBox: Interaktywna karta Rozdzielni Elektrycznej (hebelek, bezpiecznik, zworka bypass).

var breaker_node: Node
var fuse_node: Node
var pump_node: Node

var breaker_btn: Button
var fuse_status_label: Label
var spare_fuses_label: Label
var fuse_replace_btn: Button
var fuse_blow_btn: Button
var jumper_btn: Button
var pump_led: ColorRect
var pump_voltage_label: Label

func _build_ui() -> void:
	_setup_frame("ROZDZIELNIA ELEKTRYCZNA - BUS A", Vector2(360, 360))

	var breaker_label = Label.new()
	breaker_label.text = "BREAKER 01 (POMPA):"
	breaker_label.position = Vector2(16, 56)
	add_child(breaker_label)

	breaker_btn = Button.new()
	breaker_btn.text = "ON"
	breaker_btn.position = Vector2(220, 50)
	breaker_btn.size = Vector2(124, 34)
	breaker_btn.pressed.connect(_on_breaker_pressed)
	add_child(breaker_btn)

	var fuse_title = Label.new()
	fuse_title.text = "FUSE 01:"
	fuse_title.position = Vector2(16, 102)
	add_child(fuse_title)

	fuse_status_label = Label.new()
	fuse_status_label.text = "OK"
	fuse_status_label.position = Vector2(88, 102)
	add_child(fuse_status_label)

	spare_fuses_label = Label.new()
	spare_fuses_label.text = "ZAPAS: 0 | PROWIZ: 0 | ZWORKI: 0"
	spare_fuses_label.position = Vector2(16, 132)
	add_child(spare_fuses_label)

	fuse_replace_btn = Button.new()
	fuse_replace_btn.text = "WYMIEŃ BEZPIECZNIK"
	fuse_replace_btn.position = Vector2(160, 96)
	fuse_replace_btn.size = Vector2(184, 32)
	fuse_replace_btn.pressed.connect(_on_replace_fuse_pressed)
	add_child(fuse_replace_btn)

	fuse_blow_btn = Button.new()
	fuse_blow_btn.text = "SYMULUJ SPALENIE"
	fuse_blow_btn.position = Vector2(16, 164)
	fuse_blow_btn.size = Vector2(158, 32)
	fuse_blow_btn.pressed.connect(_on_blow_fuse_pressed)
	add_child(fuse_blow_btn)

	jumper_btn = Button.new()
	jumper_btn.text = "ZAŁÓŻ ZWORKĘ"
	jumper_btn.position = Vector2(186, 164)
	jumper_btn.size = Vector2(158, 32)
	jumper_btn.pressed.connect(_on_jumper_pressed)
	add_child(jumper_btn)

	var pump_title = Label.new()
	pump_title.text = "PUMP 01:"
	pump_title.position = Vector2(16, 224)
	add_child(pump_title)

	pump_led = ColorRect.new()
	pump_led.color = Color(0.2, 0.9, 0.2, 1.0)
	pump_led.position = Vector2(104, 222)
	pump_led.size = Vector2(24, 24)
	add_child(pump_led)

	pump_voltage_label = Label.new()
	pump_voltage_label.text = "VOLTAGE: 0.00 V"
	pump_voltage_label.position = Vector2(160, 224)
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
		if spares > 0:
			fuse_replace_btn.text = "WYMIEŃ (-1 ZAPAS)"
			fuse_replace_btn.disabled = false
		elif improv > 0:
			fuse_replace_btn.text = "WYMIEŃ (-1 PROWIZ.)"
			fuse_replace_btn.disabled = false
		else:
			fuse_replace_btn.text = "BRAK BEZPIECZNIKÓW!"
			fuse_replace_btn.disabled = true

	if sim.fuse_jumper_active:
		jumper_btn.text = "ZDEJMIJ ZWORKĘ (!)"
		jumper_btn.modulate = Color(1.0, 0.72, 0.25)
		jumper_btn.disabled = false
	else:
		jumper_btn.text = "ZAŁÓŻ ZWORKĘ"
		jumper_btn.modulate = Color(1.0, 1.0, 1.0)
		jumper_btn.disabled = jumpers <= 0

	pump_led.color = Color(0.2, 0.95, 0.2) if (pump_node.is_enabled and pump_node.voltage_in > 0.0) else Color(0.95, 0.2, 0.2)
	pump_voltage_label.text = "VOLTAGE: %.2f V" % pump_node.voltage_in

func _on_breaker_pressed() -> void:
	if sim:
		sim.toggle_breaker("breaker_01")
		_play_click()
		_refresh_ui()

func _on_replace_fuse_pressed() -> void:
	if sim and sim.replace_fuse("fuse_01"):
		_play_click()
	_refresh_ui()

func _on_blow_fuse_pressed() -> void:
	if sim:
		sim.blow_fuse("fuse_01")
		_play_click()
	_refresh_ui()

func _on_jumper_pressed() -> void:
	if sim and sim.toggle_fuse_jumper():
		_play_click()
	_refresh_ui()
