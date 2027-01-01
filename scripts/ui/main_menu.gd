extends Control

# MainMenu: Menu główne gry (Nowa Gra, Wczytaj Grę, Edytor Świata, Wyjście).

var load_btn: Button
var status_lbl: Label

func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(1920, 1080))
	DisplayServer.window_set_position(Vector2i(0, 0))
	RenderingServer.set_default_clear_color(Color(0.015, 0.018, 0.025))
	_build_ui()

func _build_ui() -> void:
	var card := Panel.new()
	card.position = Vector2(730, 310)
	card.size = Vector2(460, 420)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.12, 0.13, 0.96)
	style.border_color = Color(0.36, 0.45, 0.48, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	card.add_theme_stylebox_override("panel", style)
	add_child(card)

	var title := Label.new()
	title.text = "OUTPOST ZERO: HAULER & RIG"
	title.position = Vector2(24, 28)
	title.size = Vector2(412, 34)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.modulate = Color(0.95, 0.82, 0.35)
	card.add_child(title)

	var sub := Label.new()
	sub.text = "HARD SCI-FI ENGINEERING & LOGISTICS PROTOTYPE"
	sub.position = Vector2(24, 62)
	sub.size = Vector2(412, 22)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 11)
	sub.modulate = Color(0.65, 0.78, 0.82)
	card.add_child(sub)

	var new_btn := _make_menu_btn(card, "NOWA GRA", Vector2(70, 118))
	new_btn.pressed.connect(_on_new_game)

	load_btn = _make_menu_btn(card, "WCZYTAJ GRĘ", Vector2(70, 174))
	load_btn.pressed.connect(_on_load_game)

	var editor_btn := _make_menu_btn(card, "EDYTOR ŚWIATA", Vector2(70, 230))
	editor_btn.pressed.connect(_on_open_editor)

	var quit_btn := _make_menu_btn(card, "WYJŚCIE", Vector2(70, 286))
	quit_btn.pressed.connect(func(): get_tree().quit())

	status_lbl = Label.new()
	status_lbl.position = Vector2(24, 366)
	status_lbl.size = Vector2(412, 26)
	status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_lbl.add_theme_font_size_override("font_size", 11)
	status_lbl.modulate = Color(0.6, 0.7, 0.72)
	card.add_child(status_lbl)

	var save_mgr = get_node_or_null("/root/SaveManager")
	var can_load: bool = save_mgr != null and save_mgr.has_save()
	load_btn.disabled = not can_load
	status_lbl.text = "Wykryto zapis: user://savegame.json" if can_load else "Brak zapisu gry — rozpocznij nową przygodę."

func _make_menu_btn(parent: Node, text: String, pos: Vector2) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.position = pos
	btn.size = Vector2(320, 42)
	btn.add_theme_font_size_override("font_size", 14)
	parent.add_child(btn)
	return btn

func _on_new_game() -> void:
	var save_mgr = get_node_or_null("/root/SaveManager")
	var sim = get_node_or_null("/root/ShipSimulation")
	if save_mgr:
		save_mgr.pending_load = false
		save_mgr.start_in_editor = false
		save_mgr.reset_new_game(sim)
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _on_load_game() -> void:
	var save_mgr = get_node_or_null("/root/SaveManager")
	if save_mgr:
		save_mgr.pending_load = true
		save_mgr.start_in_editor = false
	get_tree().change_scene_to_file("res://scenes/main.tscn")

func _on_open_editor() -> void:
	var save_mgr = get_node_or_null("/root/SaveManager")
	if save_mgr:
		save_mgr.pending_load = false
		save_mgr.start_in_editor = true
	get_tree().change_scene_to_file("res://scenes/main.tscn")
