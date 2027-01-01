extends Control

# PanelBreakerBox: Interaktywna karta Rozdzielni Elektrycznej (Tactile UI)
# Buduje placeholderowy interfejs z kodu i komunikuje się wyłącznie z ShipSimulation.

signal close_requested

var sim: Node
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
var click_player: AudioStreamPlayer

var ui_timer: Timer

func _ready() -> void:
	sim = get_node_or_null("/root/ShipSimulation")
	click_player = AudioStreamPlayer.new()
	click_player.stream = _create_click_sound()
	click_player.volume_db = -6.0
	add_child(click_player)

	_build_ui()

	# Krótki timer do odświeżania stanu kontrolek z symulacji
	ui_timer = Timer.new()
	ui_timer.wait_time = 0.1
	ui_timer.autostart = true
	ui_timer.timeout.connect(_refresh_ui)
	add_child(ui_timer)
	_refresh_ui()

func _create_click_sound() -> AudioStreamWAV:
	var sample_rate: int = 22050
	var duration_sec: float = 0.028
	var sample_count: int = int(sample_rate * duration_sec)
	var data := PackedByteArray()
	data.resize(sample_count)

	for i in range(sample_count):
		var t: float = float(i) / float(sample_count)
		var env: float = pow(1.0 - t, 3.0)
		var wave: float = sin(t * TAU * 7.5) * 0.6 + (randf() * 2.0 - 1.0) * 0.4
		var sample_val: int = clampi(int(wave * env * 120.0) + 128, 0, 255)
		data[i] = sample_val

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = data
	return stream

func _build_ui() -> void:
	# Tło metalowego panelu dopasowane do prawego doku (360x340)
	var bg = ColorRect.new()
	bg.color = Color(0.14, 0.16, 0.15, 0.96)
	bg.position = Vector2(0, 0)
	bg.size = Vector2(360, 340)
	add_child(bg)

	var border = ReferenceRect.new()
	border.border_color = Color(0.55, 0.62, 0.60, 0.8)
	border.border_width = 2.0
	border.editor_only = false
	border.position = Vector2(0, 0)
	border.size = Vector2(360, 340)
	add_child(border)

	# Ramka / tytuł
	var title = Label.new()
	title.text = "ROZDZIELNIA ELEKTRYCZNA - BUS A"
	title.position = Vector2(16, 14)
	add_child(title)

	# 1. Hebelek (Breaker)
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

	# 2. Bezpiecznik (Fuse)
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

	# 3. Kontrolka LED i napięcie pompy (Pump)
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

	var close_btn = Button.new()
	close_btn.text = "ZAMKNIJ [E]"
	close_btn.position = Vector2(214, 286)
	close_btn.size = Vector2(130, 36)
	close_btn.pressed.connect(func(): close_requested.emit())
	add_child(close_btn)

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

	# Hebelek
	breaker_btn.text = "ON" if breaker_node.is_enabled else "OFF"

	# Zapasowe bezpieczniki
	var spares: int = sim.spare_fuses if "spare_fuses" in sim else 0
	spare_fuses_label.text = "ZAPASOWE: %d" % spares

	# Bezpiecznik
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

	# Pompa LED i napięcie
	if pump_node.is_enabled and pump_node.voltage_in > 0.0:
		pump_led.color = Color(0.2, 0.95, 0.2) # zielony
	else:
		pump_led.color = Color(0.95, 0.2, 0.2) # czerwony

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

func _play_click() -> void:
	if click_player.stream != null:
		click_player.play()
