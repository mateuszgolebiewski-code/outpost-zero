extends Node2D

# MapEditor: Wbudowany edytor mapy (F2) do stawiania, usuwania i edycji wszystkich parametrów obiektów oraz zapisu JSON.

const UiTheme = preload("res://scripts/ui/ui_theme.gd")

signal map_changed
signal remove_requested(world_pos: Vector2)

var map_data
var editor_mode: bool = false
var selected_tool: int = 3 # 0=Planeta, 1=Stacja, 2=Asteroida, 3=Wybierz/Edytuj

var selected_obj_type: String = ""
var selected_obj_idx: int = -1

var ui_layer: CanvasLayer
var editor_panel: Panel
var editor_info_label: Label

var inspector_panel: Panel
var inspector_title: Label
var fields_root: Control
var name_edit: LineEdit
var type_opt: OptionButton
var spin_a: SpinBox
var spin_b: SpinBox
var spin_c: SpinBox
var spin_d: SpinBox
var color_btn: ColorPickerButton

func _ready() -> void:
	_build_editor_ui()
	_build_inspector_ui()

func _build_editor_ui() -> void:
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)

	editor_panel = Panel.new()
	editor_panel.position = Vector2(400, 12)
	editor_panel.size = Vector2(746, 60)
	editor_panel.visible = false
	UiTheme.apply_panel_style(editor_panel, UiTheme.AMBER)
	ui_layer.add_child(editor_panel)

	var title = Label.new()
	title.text = "EDYTOR MAPY [F2]: LPM = Użyj narzędzia | PPM = Usuń | Scroll = Zoom"
	title.position = Vector2(10, 6)
	title.add_theme_font_size_override("font_size", 11)
	editor_panel.add_child(title)

	var tools := [
		["[1] PLANETA", 10, 92, 0],
		["[2] STACJA", 108, 92, 1],
		["[3] ASTEROIDA", 206, 98, 2],
		["[4] EDYTUJ", 310, 96, 3]
	]
	for t in tools:
		var btn = Button.new()
		btn.text = t[0]
		btn.position = Vector2(t[1], 28)
		btn.size = Vector2(t[2], 24)
		btn.add_theme_font_size_override("font_size", 11)
		UiTheme.apply_button_style(btn)
		var tid: int = t[3]
		btn.pressed.connect(func():
			selected_tool = tid
			_update_editor_label()
		)
		editor_panel.add_child(btn)

	var btn_save = Button.new()
	btn_save.text = "ZAPISZ JSON"
	btn_save.position = Vector2(416, 28)
	btn_save.size = Vector2(102, 24)
	btn_save.add_theme_font_size_override("font_size", 11)
	UiTheme.apply_button_style(btn_save)
	btn_save.pressed.connect(_on_save_pressed)
	editor_panel.add_child(btn_save)

	var btn_load = Button.new()
	btn_load.text = "WCZYTAJ JSON"
	btn_load.position = Vector2(524, 28)
	btn_load.size = Vector2(106, 24)
	btn_load.add_theme_font_size_override("font_size", 11)
	UiTheme.apply_button_style(btn_load)
	btn_load.pressed.connect(_on_load_pressed)
	editor_panel.add_child(btn_load)

	var btn_menu = Button.new()
	btn_menu.text = "MENU GŁÓWNE"
	btn_menu.position = Vector2(636, 28)
	btn_menu.size = Vector2(98, 24)
	btn_menu.add_theme_font_size_override("font_size", 10)
	UiTheme.apply_button_style(btn_menu)
	btn_menu.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/main_menu.tscn"))
	editor_panel.add_child(btn_menu)

	editor_info_label = Label.new()
	editor_info_label.position = Vector2(460, 6)
	editor_info_label.add_theme_font_size_override("font_size", 11)
	editor_info_label.modulate = UiTheme.AMBER
	editor_panel.add_child(editor_info_label)
	_update_editor_label()

func _build_inspector_ui() -> void:
	inspector_panel = Panel.new()
	inspector_panel.anchor_left = 1.0
	inspector_panel.anchor_right = 1.0
	inspector_panel.anchor_top = 0.0
	inspector_panel.anchor_bottom = 0.0
	inspector_panel.offset_left = -412
	inspector_panel.offset_right = -16
	inspector_panel.offset_top = 84
	inspector_panel.offset_bottom = 444
	inspector_panel.visible = false
	UiTheme.apply_panel_style(inspector_panel, UiTheme.AMBER)
	ui_layer.add_child(inspector_panel)

	inspector_title = Label.new()
	inspector_title.text = "INSPEKTOR OBIEKTU"
	inspector_title.position = Vector2(12, 10)
	inspector_title.add_theme_font_size_override("font_size", 13)
	inspector_title.modulate = UiTheme.AMBER
	inspector_panel.add_child(inspector_title)

	var close_btn = Button.new()
	close_btn.text = "×"
	close_btn.position = Vector2(360, 6)
	close_btn.size = Vector2(28, 24)
	UiTheme.apply_button_style(close_btn)
	close_btn.pressed.connect(func(): inspector_panel.visible = false)
	inspector_panel.add_child(close_btn)

	fields_root = Control.new()
	fields_root.position = Vector2(12, 42)
	fields_root.size = Vector2(372, 264)
	inspector_panel.add_child(fields_root)

	var apply_btn = Button.new()
	apply_btn.text = "ZASTOSUJ ZMIANY"
	apply_btn.position = Vector2(12, 314)
	apply_btn.size = Vector2(226, 32)
	apply_btn.add_theme_font_size_override("font_size", 11)
	UiTheme.apply_button_style(apply_btn)
	apply_btn.pressed.connect(_on_apply_inspector)
	inspector_panel.add_child(apply_btn)

	var del_btn = Button.new()
	del_btn.text = "USUŃ OBIEKT"
	del_btn.position = Vector2(246, 314)
	del_btn.size = Vector2(138, 32)
	del_btn.add_theme_font_size_override("font_size", 11)
	UiTheme.apply_button_style(del_btn)
	del_btn.modulate = Color(1.0, 0.45, 0.40)
	del_btn.pressed.connect(_on_delete_selected)
	inspector_panel.add_child(del_btn)

func _add_field_label(text: String, y: float) -> void:
	var lbl = Label.new()
	lbl.text = text
	lbl.position = Vector2(0, y + 4)
	lbl.size = Vector2(124, 22)
	lbl.add_theme_font_size_override("font_size", 11)
	fields_root.add_child(lbl)

func _make_spin(min_v: float, max_v: float, step_v: float, val: float, y: float) -> SpinBox:
	var sb = SpinBox.new()
	sb.min_value = min_v
	sb.max_value = max_v
	sb.step = step_v
	sb.value = val
	sb.position = Vector2(130, y)
	sb.size = Vector2(240, 26)
	fields_root.add_child(sb)
	return sb

func _populate_inspector(obj_type: String, idx: int) -> void:
	if not map_data:
		return
	selected_obj_type = obj_type
	selected_obj_idx = idx
	for ch in fields_root.get_children():
		ch.queue_free()

	name_edit = null
	type_opt = null
	spin_a = null
	spin_b = null
	spin_c = null
	spin_d = null
	color_btn = null

	if obj_type == "station" and idx >= 0 and idx < map_data.stations.size():
		var st: Dictionary = map_data.stations[idx]
		inspector_title.text = "STACJA #%d" % (idx + 1)

		_add_field_label("Nazwa:", 0)
		name_edit = LineEdit.new()
		name_edit.text = str(st["name"])
		name_edit.position = Vector2(130, 0)
		name_edit.size = Vector2(240, 26)
		fields_root.add_child(name_edit)

		_add_field_label("Specjalizacja:", 36)
		type_opt = OptionButton.new()
		type_opt.position = Vector2(130, 36)
		type_opt.size = Vector2(240, 26)
		var specs := ["HUB", "GÓRNICZA", "PRZEMYSŁOWA", "BADAWCZA"]
		for s in specs:
			type_opt.add_item(s)
		var cur_spec: String = str(st.get("type", "HUB"))
		type_opt.selected = maxi(0, specs.find(cur_spec))
		fields_root.add_child(type_opt)

		var p: Vector2 = st["pos"]
		_add_field_label("Pozycja X:", 72)
		spin_a = _make_spin(-600000.0, 600000.0, 100.0, p.x, 72)
		_add_field_label("Pozycja Y:", 108)
		spin_b = _make_spin(-600000.0, 600000.0, 100.0, p.y, 108)

	elif obj_type == "body" and idx >= 0 and idx < map_data.bodies.size():
		var b: Dictionary = map_data.bodies[idx]
		inspector_title.text = "CIAŁO NIEBIESKIE #%d" % (idx + 1)

		_add_field_label("Nazwa:", 0)
		name_edit = LineEdit.new()
		name_edit.text = str(b["name"])
		name_edit.position = Vector2(130, 0)
		name_edit.size = Vector2(240, 26)
		fields_root.add_child(name_edit)

		_add_field_label("Orbita (jedn.):", 36)
		spin_a = _make_spin(2000.0, 600000.0, 500.0, float(b["orbit"]), 36)
		_add_field_label("Kąt (rad):", 72)
		spin_b = _make_spin(-6.2832, 6.2832, 0.05, float(b["angle"]), 72)
		_add_field_label("Promień:", 108)
		spin_c = _make_spin(50.0, 5000.0, 10.0, float(b["radius"]), 108)
		_add_field_label("Masa:", 144)
		spin_d = _make_spin(1000.0, 50000000.0, 50000.0, float(b.get("mass", 100000.0)), 144)

		_add_field_label("Kolor (fallback):", 180)
		color_btn = ColorPickerButton.new()
		color_btn.color = b["color"]
		color_btn.position = Vector2(130, 180)
		color_btn.size = Vector2(240, 26)
		fields_root.add_child(color_btn)

	elif obj_type == "asteroid" and idx >= 0 and idx < map_data.asteroids.size():
		var a: Dictionary = map_data.asteroids[idx]
		inspector_title.text = "ASTEROIDA #%d" % (idx + 1)
		var p: Vector2 = a["pos"]
		_add_field_label("Pozycja X:", 0)
		spin_a = _make_spin(-600000.0, 600000.0, 100.0, p.x, 0)
		_add_field_label("Pozycja Y:", 36)
		spin_b = _make_spin(-600000.0, 600000.0, 100.0, p.y, 36)
		_add_field_label("Promień:", 72)
		spin_c = _make_spin(50.0, 2500.0, 10.0, float(a["radius"]), 72)
	else:
		inspector_panel.visible = false
		return

	inspector_panel.visible = true

func _on_apply_inspector() -> void:
	if not map_data or selected_obj_idx < 0:
		return
	if selected_obj_type == "station" and selected_obj_idx < map_data.stations.size():
		var st: Dictionary = map_data.stations[selected_obj_idx]
		if name_edit:
			st["name"] = name_edit.text.strip_edges() if not name_edit.text.strip_edges().is_empty() else st["name"]
		if type_opt:
			st["type"] = type_opt.get_item_text(type_opt.selected)
		if spin_a and spin_b:
			st["pos"] = Vector2(spin_a.value, spin_b.value)
	elif selected_obj_type == "body" and selected_obj_idx < map_data.bodies.size():
		var b: Dictionary = map_data.bodies[selected_obj_idx]
		if name_edit:
			b["name"] = name_edit.text.strip_edges() if not name_edit.text.strip_edges().is_empty() else b["name"]
		if spin_a:
			b["orbit"] = spin_a.value
		if spin_b:
			b["angle"] = spin_b.value
		if spin_c:
			b["radius"] = spin_c.value
		if spin_d:
			b["mass"] = spin_d.value
		if color_btn:
			b["color"] = color_btn.color
	elif selected_obj_type == "asteroid" and selected_obj_idx < map_data.asteroids.size():
		var a: Dictionary = map_data.asteroids[selected_obj_idx]
		if spin_a and spin_b:
			a["pos"] = Vector2(spin_a.value, spin_b.value)
		if spin_c:
			a["radius"] = spin_c.value

	editor_info_label.text = "ZMIANY ZASTOSOWANE!"
	map_changed.emit()

func _on_delete_selected() -> void:
	if not map_data or selected_obj_idx < 0:
		return
	if selected_obj_type == "station" and map_data.stations.size() > 1 and selected_obj_idx < map_data.stations.size():
		map_data.stations.remove_at(selected_obj_idx)
	elif selected_obj_type == "body" and selected_obj_idx < map_data.bodies.size():
		map_data.bodies.remove_at(selected_obj_idx)
	elif selected_obj_type == "asteroid" and selected_obj_idx < map_data.asteroids.size():
		map_data.asteroids.remove_at(selected_obj_idx)
	inspector_panel.visible = false
	selected_obj_idx = -1
	selected_obj_type = ""
	map_changed.emit()

func _update_editor_label() -> void:
	if not editor_info_label:
		return
	var names = ["PLANETA", "STACJA", "ASTEROIDA", "EDYTUJ OBIEKT"]
	editor_info_label.text = "Narzędzie: " + names[clampi(selected_tool, 0, 3)]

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
		inspector_panel.visible = false
		editor_info_label.text = "WCZYTANO!"
		map_changed.emit()

func set_editor_mode(enabled: bool) -> void:
	editor_mode = enabled
	if editor_panel:
		editor_panel.visible = enabled
	if not enabled and inspector_panel:
		inspector_panel.visible = false
	map_changed.emit()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var focus_ctrl = get_viewport().gui_get_focus_owner()
		if focus_ctrl is LineEdit or focus_ctrl is TextEdit:
			if event.keycode == KEY_F2:
				set_editor_mode(not editor_mode)
			return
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
			elif event.keycode == KEY_4:
				selected_tool = 3
				_update_editor_label()

	if editor_mode and event is InputEventMouseButton and event.pressed:
		var world_pos = get_global_mouse_position()
		if event.button_index == MOUSE_BUTTON_LEFT and map_data:
			if selected_tool == 3:
				var found: Dictionary = map_data.find_object_near(world_pos, 4500.0)
				if not found.is_empty():
					_populate_inspector(found["type"], int(found["index"]))
				else:
					inspector_panel.visible = false
			else:
				map_data.place_object_at(selected_tool, world_pos)
				map_changed.emit()
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			remove_requested.emit(world_pos)
