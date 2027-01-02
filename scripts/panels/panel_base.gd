extends Panel

# PanelBase: Przeciągalne okno systemowe (Tactile UI, styl Cassette Futurism) z nagłówkiem i przyciskiem [×].

const UiTheme = preload("res://scripts/ui/ui_theme.gd")

signal close_requested

var sim: Node
var click_player: AudioStreamPlayer
var ui_timer: Timer

var _header_bar: ColorRect
var _is_dragging: bool = false
var _drag_offset: Vector2 = Vector2.ZERO

func _ready() -> void:
	sim = get_node_or_null("/root/ShipSimulation")
	mouse_filter = Control.MOUSE_FILTER_STOP

	click_player = AudioStreamPlayer.new()
	click_player.stream = _create_click_sound()
	click_player.volume_db = -6.0
	add_child(click_player)

	_build_ui()
	_clear_focus_recursive(self)

	ui_timer = Timer.new()
	ui_timer.wait_time = 0.1
	ui_timer.autostart = true
	ui_timer.timeout.connect(_refresh_ui)
	add_child(ui_timer)
	_refresh_ui()

func _setup_frame(title_text: String, panel_size: Vector2 = Vector2(360, 300)) -> void:
	custom_minimum_size = panel_size
	size = panel_size
	UiTheme.apply_panel_textured(self, panel_size.x >= 420.0)

	_header_bar = ColorRect.new()
	_header_bar.color = Color(0.05, 0.06, 0.07, 0.38)
	_header_bar.position = Vector2(1, 1)
	_header_bar.size = Vector2(panel_size.x - 2, 28)
	_header_bar.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(_header_bar)

	var accent_line := ColorRect.new()
	accent_line.color = UiTheme.AMBER
	accent_line.position = Vector2(1, 29)
	accent_line.size = Vector2(panel_size.x - 2, 2)
	accent_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(accent_line)

	var title = Label.new()
	title.text = title_text
	title.position = Vector2(10, 6)
	title.add_theme_font_size_override("font_size", 11)
	title.modulate = Color(0.95, 0.85, 0.55)
	add_child(title)

	var close_btn = Button.new()
	close_btn.text = "×"
	close_btn.position = Vector2(panel_size.x - 28, 3)
	close_btn.size = Vector2(24, 24)
	close_btn.add_theme_font_size_override("font_size", 13)
	UiTheme.apply_button_style(close_btn)
	close_btn.pressed.connect(func():
		visible = false
		close_requested.emit()
	)
	add_child(close_btn)

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			move_to_front()
			if event.position.y <= 34.0:
				_is_dragging = true
				_drag_offset = event.position
				accept_event()
		else:
			_is_dragging = false
	elif event is InputEventMouseMotion and _is_dragging:
		var vp_size: Vector2 = get_viewport_rect().size
		var next_pos: Vector2 = position + event.relative
		next_pos.x = clampf(next_pos.x, 0.0, maxf(0.0, vp_size.x - size.x))
		next_pos.y = clampf(next_pos.y, 0.0, maxf(0.0, vp_size.y - size.y))
		position = next_pos
		accept_event()

func _clear_focus_recursive(node: Node) -> void:
	if node is Control:
		if node is Button or node is HSlider:
			node.focus_mode = Control.FOCUS_NONE
		if node is HSlider:
			UiTheme.apply_slider_style(node)
	for child in node.get_children():
		_clear_focus_recursive(child)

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
