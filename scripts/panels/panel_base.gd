extends Control

# PanelBase: Wspólna baza dla kart Tactile UI (ramka, dźwięk kliknięcia, timer odświeżania, przycisk zamknięcia).

signal close_requested

var sim: Node
var click_player: AudioStreamPlayer
var ui_timer: Timer
var panel_bg: ColorRect

func _ready() -> void:
	sim = get_node_or_null("/root/ShipSimulation")
	click_player = AudioStreamPlayer.new()
	click_player.stream = _create_click_sound()
	click_player.volume_db = -6.0
	add_child(click_player)

	_build_ui()

	ui_timer = Timer.new()
	ui_timer.wait_time = 0.1
	ui_timer.autostart = true
	ui_timer.timeout.connect(_refresh_ui)
	add_child(ui_timer)
	_refresh_ui()

func _setup_frame(title_text: String, panel_size: Vector2 = Vector2(360, 340)) -> void:
	panel_bg = ColorRect.new()
	panel_bg.color = Color(0.14, 0.16, 0.15, 0.96)
	panel_bg.position = Vector2.ZERO
	panel_bg.size = panel_size
	add_child(panel_bg)

	var border = ReferenceRect.new()
	border.border_color = Color(0.55, 0.62, 0.60, 0.8)
	border.border_width = 2.0
	border.editor_only = false
	border.position = Vector2.ZERO
	border.size = panel_size
	add_child(border)

	var title = Label.new()
	title.text = title_text
	title.position = Vector2(16, 14)
	add_child(title)

	var close_btn = Button.new()
	close_btn.text = "ZAMKNIJ [E]"
	close_btn.position = Vector2(panel_size.x - 146, panel_size.y - 54)
	close_btn.size = Vector2(130, 36)
	close_btn.pressed.connect(func(): close_requested.emit())
	add_child(close_btn)

func _build_ui() -> void:
	pass

func _refresh_ui() -> void:
	pass

func _play_click() -> void:
	if click_player and click_player.stream != null:
		click_player.play()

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
		data[i] = clampi(int(wave * env * 120.0) + 128, 0, 255)

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = data
	return stream
