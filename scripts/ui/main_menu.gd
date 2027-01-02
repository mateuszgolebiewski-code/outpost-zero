extends Control

# MainMenu: Menu główne gry (Nowa Gra, Wczytaj Grę, Edytor Świata, Opcje, Wyjście).

const UiTheme = preload("res://scripts/ui/ui_theme.gd")

var load_btn: Button
var status_lbl: Label

var options_panel: Panel
var npc_label: Label
var npc_slider: HSlider
var fault_label: Label
var fault_slider: HSlider
var audio_label: Label
var audio_slider: HSlider

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.015, 0.018, 0.025))
	_build_ui()
	_build_options_panel()

func _build_ui() -> void:
	if ResourceLoader.exists("res://assets/sprites/ui/menu_bg.png"):
		var bg_tex: Texture2D = load("res://assets/sprites/ui/menu_bg.png")
		if bg_tex:
			var bg := TextureRect.new()
			bg.texture = bg_tex
			bg.set_anchors_preset(Control.PRESET_FULL_RECT)
			bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			bg.modulate = Color(0.75, 0.78, 0.82, 1.0)
			add_child(bg)

	var card := Panel.new()
	card.anchor_left = 0.5
	card.anchor_right = 0.5
	card.anchor_top = 0.5
	card.anchor_bottom = 0.5
	card.offset_left = -230
	card.offset_right = 230
	card.offset_top = -240
	card.offset_bottom = 240
	UiTheme.apply_panel_style(card, UiTheme.BORDER_STEEL, UiTheme.BG_DARK)
	add_child(card)

	var accent := ColorRect.new()
	accent.color = UiTheme.AMBER
	accent.position = Vector2(1, 1)
	accent.size = Vector2(458, 3)
	card.add_child(accent)

	var title := Label.new()
	title.text = "OUTPOST ZERO: HAULER & RIG"
	title.position = Vector2(24, 28)
	title.size = Vector2(412, 34)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	title.modulate = UiTheme.AMBER
	card.add_child(title)

	var sub := Label.new()
	sub.text = "HARD SCI-FI ENGINEERING & LOGISTICS PROTOTYPE"
	sub.position = Vector2(24, 62)
	sub.size = Vector2(412, 22)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 11)
	sub.modulate = Color(0.65, 0.78, 0.82)
	card.add_child(sub)

	var new_btn := _make_menu_btn(card, "NOWA GRA", Vector2(70, 114))
	new_btn.pressed.connect(_on_new_game)

	load_btn = _make_menu_btn(card, "WCZYTAJ GRĘ", Vector2(70, 168))
	load_btn.pressed.connect(_on_load_game)

	var editor_btn := _make_menu_btn(card, "EDYTOR ŚWIATA", Vector2(70, 222))
	editor_btn.pressed.connect(_on_open_editor)

	var options_btn := _make_menu_btn(card, "OPCJE", Vector2(70, 276))
	options_btn.pressed.connect(_on_open_options)

	var quit_btn := _make_menu_btn(card, "WYJŚCIE", Vector2(70, 330))
	quit_btn.pressed.connect(func(): get_tree().quit())

	status_lbl = Label.new()
	status_lbl.position = Vector2(24, 412)
	status_lbl.size = Vector2(412, 26)
	status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_lbl.add_theme_font_size_override("font_size", 11)
	status_lbl.modulate = Color(0.6, 0.7, 0.72)
	card.add_child(status_lbl)

	_refresh_save_status()

func _build_options_panel() -> void:
	options_panel = Panel.new()
	options_panel.anchor_left = 0.5
	options_panel.anchor_right = 0.5
	options_panel.anchor_top = 0.5
	options_panel.anchor_bottom = 0.5
	options_panel.offset_left = -210
	options_panel.offset_right = 210
	options_panel.offset_top = -185
	options_panel.offset_bottom = 185
	options_panel.visible = false
	UiTheme.apply_panel_style(options_panel, UiTheme.AMBER, Color(0.09, 0.11, 0.12, 0.98))
	add_child(options_panel)

	var hdr := Label.new()
	hdr.text = "OPCJE SYMULACJI I ŚWIATA"
	hdr.position = Vector2(20, 16)
	hdr.size = Vector2(380, 24)
	hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hdr.add_theme_font_size_override("font_size", 14)
	hdr.modulate = UiTheme.AMBER
	options_panel.add_child(hdr)

	npc_label = Label.new()
	npc_label.position = Vector2(24, 62)
	npc_label.add_theme_font_size_override("font_size", 12)
	options_panel.add_child(npc_label)

	npc_slider = HSlider.new()
	npc_slider.min_value = 0
	npc_slider.max_value = 20
	npc_slider.step = 1
	npc_slider.position = Vector2(24, 90)
	npc_slider.size = Vector2(372, 22)
	npc_slider.value_changed.connect(_on_npc_slider_changed)
	options_panel.add_child(npc_slider)

	fault_label = Label.new()
	fault_label.position = Vector2(24, 128)
	fault_label.add_theme_font_size_override("font_size", 12)
	options_panel.add_child(fault_label)

	fault_slider = HSlider.new()
	fault_slider.min_value = 0.0
	fault_slider.max_value = 1.0
	fault_slider.step = 0.05
	fault_slider.position = Vector2(24, 154)
	fault_slider.size = Vector2(372, 22)
	fault_slider.value_changed.connect(_on_fault_slider_changed)
	options_panel.add_child(fault_slider)

	var del_save_btn := Button.new()
	del_save_btn.text = "USUŃ PLIK ZAPISU (user://savegame.json)"
	del_save_btn.position = Vector2(24, 250)
	del_save_btn.size = Vector2(372, 32)
	del_save_btn.add_theme_font_size_override("font_size", 11)
	UiTheme.apply_button_style(del_save_btn)
	del_save_btn.pressed.connect(_on_delete_save)
	options_panel.add_child(del_save_btn)

	audio_label = Label.new()
	audio_label.position = Vector2(24, 186)
	audio_label.add_theme_font_size_override("font_size", 12)
	options_panel.add_child(audio_label)

	audio_slider = HSlider.new()
	audio_slider.min_value = 0.0
	audio_slider.max_value = 1.0
	audio_slider.step = 0.05
	audio_slider.position = Vector2(24, 212)
	audio_slider.size = Vector2(372, 22)
	audio_slider.value_changed.connect(_on_audio_slider_changed)
	options_panel.add_child(audio_slider)

	var close_btn := Button.new()
	close_btn.text = "ZAPISZ I ZAMKNIJ"
	close_btn.position = Vector2(110, 304)
	close_btn.size = Vector2(200, 36)
	close_btn.add_theme_font_size_override("font_size", 12)
	UiTheme.apply_button_style(close_btn)
	close_btn.pressed.connect(_on_close_options)
	options_panel.add_child(close_btn)

	_sync_options_ui()

func _refresh_save_status() -> void:
	var save_mgr = get_node_or_null("/root/SaveManager")
	var can_load: bool = save_mgr != null and save_mgr.has_save()
	load_btn.disabled = not can_load
	status_lbl.text = "Wykryto zapis: user://savegame.json" if can_load else "Brak zapisu gry — rozpocznij nową przygodę."

func _sync_options_ui() -> void:
	var save_mgr = get_node_or_null("/root/SaveManager")
	if not save_mgr:
		return
	npc_slider.set_value_no_signal(save_mgr.npc_count)
	npc_label.text = "LICZBA STATKÓW NPC NA MAPIE: %d" % save_mgr.npc_count
	fault_slider.set_value_no_signal(save_mgr.fault_frequency)
	var tag: String = " (WYŁ)" if save_mgr.fault_frequency <= 0.0 else ""
	fault_label.text = "CZĘSTOTLIWOŚĆ AWARII: %.2f%s" % [save_mgr.fault_frequency, tag]
	if audio_slider and audio_label:
		audio_slider.set_value_no_signal(save_mgr.audio_volume)
		audio_label.text = "GŁOŚNOŚĆ AUDIO (EX-AMBIENT): %d%%" % int(roundf(save_mgr.audio_volume * 100.0))

func _on_npc_slider_changed(val: float) -> void:
	var save_mgr = get_node_or_null("/root/SaveManager")
	if save_mgr:
		save_mgr.npc_count = int(val)
		npc_label.text = "LICZBA STATKÓW NPC NA MAPIE: %d" % save_mgr.npc_count

func _on_fault_slider_changed(val: float) -> void:
	var save_mgr = get_node_or_null("/root/SaveManager")
	if save_mgr:
		save_mgr.fault_frequency = snappedf(val, 0.05)
		var tag: String = " (WYŁ)" if save_mgr.fault_frequency <= 0.0 else ""
		fault_label.text = "CZĘSTOTLIWOŚĆ AWARII: %.2f%s" % [save_mgr.fault_frequency, tag]

func _on_audio_slider_changed(val: float) -> void:
	var save_mgr = get_node_or_null("/root/SaveManager")
	if save_mgr:
		save_mgr.audio_volume = snappedf(val, 0.05)
		audio_label.text = "GŁOŚNOŚĆ AUDIO (EX-AMBIENT): %d%%" % int(roundf(save_mgr.audio_volume * 100.0))
	var audio_mgr = get_node_or_null("/root/AudioManager")
	if audio_mgr:
		audio_mgr.set_master_volume(val)

func _on_delete_save() -> void:
	var save_mgr = get_node_or_null("/root/SaveManager")
	if save_mgr:
		save_mgr.delete_save()
		_refresh_save_status()

func _on_open_options() -> void:
	_sync_options_ui()
	options_panel.visible = true
	options_panel.move_to_front()

func _on_close_options() -> void:
	var save_mgr = get_node_or_null("/root/SaveManager")
	if save_mgr:
		save_mgr.save_options()
	options_panel.visible = false

func _make_menu_btn(parent: Node, text: String, pos: Vector2) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.position = pos
	btn.size = Vector2(320, 42)
	btn.add_theme_font_size_override("font_size", 14)
	UiTheme.apply_button_style(btn)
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
