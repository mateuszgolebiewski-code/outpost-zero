extends Node2D

# MapEditor: Wbudowany edytor mapy (F2) do stawiania/usuwania obiektów i zapisu JSON.

signal map_changed
signal remove_requested(world_pos: Vector2)

var map_data
var editor_mode: bool = false
var selected_tool: int = 0

var ui_layer: CanvasLayer
var editor_panel: Panel
var editor_info_label: Label

func _ready() -> void:
	_build_editor_ui()

func _build_editor_ui() -> void:
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)

	editor_panel = Panel.new()
	editor_panel.position = Vector2(280, 16)
	editor_panel.size = Vector2(680, 86)
	editor_panel.visible = false
	ui_layer.add_child(editor_panel)

	var title = Label.new()
	title.text = "EDYTOR MAPY [F2]: LPM = Postaw | PPM = Usuń | Kółko = Zoom"
	title.position = Vector2(12, 8)
	editor_panel.add_child(title)

	var btn_planet = Button.new()
	btn_planet.text = "[1] PLANETA"
	btn_planet.position = Vector2(12, 38)
	btn_planet.size = Vector2(115, 34)
	btn_planet.pressed.connect(func(): selected_tool = 0; _update_editor_label())
	editor_panel.add_child(btn_planet)

	var btn_station = Button.new()
	btn_station.text = "[2] STACJA"
	btn_station.position = Vector2(135, 38)
	btn_station.size = Vector2(115, 34)
	btn_station.pressed.connect(func(): selected_tool = 1; _update_editor_label())
	editor_panel.add_child(btn_station)

	var btn_asteroid = Button.new()
	btn_asteroid.text = "[3] ASTEROIDA"
	btn_asteroid.position = Vector2(258, 38)
	btn_asteroid.size = Vector2(125, 34)
	btn_asteroid.pressed.connect(func(): selected_tool = 2; _update_editor_label())
	editor_panel.add_child(btn_asteroid)

	var btn_save = Button.new()
	btn_save.text = "ZAPISZ JSON"
	btn_save.position = Vector2(400, 38)
	btn_save.size = Vector2(125, 34)
	btn_save.pressed.connect(_on_save_pressed)
	editor_panel.add_child(btn_save)

	var btn_load = Button.new()
	btn_load.text = "WCZYTAJ JSON"
	btn_load.position = Vector2(533, 38)
	btn_load.size = Vector2(135, 34)
	btn_load.pressed.connect(_on_load_pressed)
	editor_panel.add_child(btn_load)

	editor_info_label = Label.new()
	editor_info_label.position = Vector2(430, 8)
	editor_panel.add_child(editor_info_label)
	_update_editor_label()

func _update_editor_label() -> void:
	if not editor_info_label:
		return
	var names = ["PLANETA", "STACJA", "ASTEROIDA"]
	editor_info_label.text = "Narzędzie: " + names[selected_tool]

func _on_save_pressed() -> void:
	if not map_data:
		return
	if map_data.save_to_json():
		editor_info_label.text = "ZAPISANO!"
	else:
		editor_info_label.text = "BŁĄD ZAPISU"

func _on_load_pressed() -> void:
	if not map_data:
		return
	if map_data.load_from_json():
		editor_info_label.text = "WCZYTANO!"
		map_changed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F2:
			editor_mode = not editor_mode
			editor_panel.visible = editor_mode
			map_changed.emit()
			return
		if editor_mode:
			if event.keycode == KEY_1:
				selected_tool = 0
				_update_editor_label()
			elif event.keycode == KEY_2:
				selected_tool = 1
				_update_editor_label()
			elif event.keycode == KEY_3:
				selected_tool = 2
				_update_editor_label()

	if editor_mode and event is InputEventMouseButton and event.pressed:
		var world_pos = get_global_mouse_position()
		if event.button_index == MOUSE_BUTTON_LEFT and map_data:
			map_data.place_object_at(selected_tool, world_pos)
			map_changed.emit()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			remove_requested.emit(world_pos)
