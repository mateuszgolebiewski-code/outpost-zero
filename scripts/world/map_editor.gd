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
	editor_panel.position = Vector2(400, 12)
	editor_panel.size = Vector2(640, 60)
	editor_panel.visible = false
	ui_layer.add_child(editor_panel)

	var title = Label.new()
	title.text = "EDYTOR MAPY [F2]: LPM = Postaw | PPM = Usuń | Scroll = Zoom"
	title.position = Vector2(10, 6)
	title.add_theme_font_size_override("font_size", 11)
	editor_panel.add_child(title)

	var btn_planet = Button.new()
	btn_planet.text = "[1] PLANETA"
	btn_planet.position = Vector2(10, 28)
	btn_planet.size = Vector2(96, 24)
	btn_planet.add_theme_font_size_override("font_size", 11)
	btn_planet.pressed.connect(func(): selected_tool = 0; _update_editor_label())
	editor_panel.add_child(btn_planet)

	var btn_station = Button.new()
	btn_station.text = "[2] STACJA"
	btn_station.position = Vector2(112, 28)
	btn_station.size = Vector2(96, 24)
	btn_station.add_theme_font_size_override("font_size", 11)
	btn_station.pressed.connect(func(): selected_tool = 1; _update_editor_label())
	editor_panel.add_child(btn_station)

	var btn_asteroid = Button.new()
	btn_asteroid.text = "[3] ASTEROIDA"
	btn_asteroid.position = Vector2(214, 28)
	btn_asteroid.size = Vector2(104, 24)
	btn_asteroid.add_theme_font_size_override("font_size", 11)
	btn_asteroid.pressed.connect(func(): selected_tool = 2; _update_editor_label())
	editor_panel.add_child(btn_asteroid)

	var btn_save = Button.new()
	btn_save.text = "ZAPISZ JSON"
	btn_save.position = Vector2(328, 28)
	btn_save.size = Vector2(102, 24)
	btn_save.add_theme_font_size_override("font_size", 11)
	btn_save.pressed.connect(_on_save_pressed)
	editor_panel.add_child(btn_save)

	var btn_load = Button.new()
	btn_load.text = "WCZYTAJ JSON"
	btn_load.position = Vector2(436, 28)
	btn_load.size = Vector2(102, 24)
	btn_load.add_theme_font_size_override("font_size", 11)
	btn_load.pressed.connect(_on_load_pressed)
	editor_panel.add_child(btn_load)

	var btn_menu = Button.new()
	btn_menu.text = "MENU GŁÓWNE"
	btn_menu.position = Vector2(544, 28)
	btn_menu.size = Vector2(86, 24)
	btn_menu.add_theme_font_size_override("font_size", 10)
	btn_menu.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	editor_panel.add_child(btn_menu)

	editor_info_label = Label.new()
	editor_info_label.position = Vector2(376, 6)
	editor_info_label.add_theme_font_size_override("font_size", 11)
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

func set_editor_mode(enabled: bool) -> void:
	editor_mode = enabled
	if editor_panel:
		editor_panel.visible = enabled
	map_changed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F2:
			set_editor_mode(not editor_mode)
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
