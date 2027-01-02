extends CanvasLayer

# ShipHUD: Kompaktowy HUD lotu (Cassette Futurism), dolny pasek telemetrii oraz panele systemów.

const UiTheme = preload("res://scripts/ui/ui_theme.gd")

signal cargo_panel_requested
signal journal_panel_requested
signal trajectory_toggle_requested
signal time_warp_slower_requested
signal time_warp_faster_requested
signal time_warp_reset_requested
signal camera_lock_requested
signal sos_requested
signal weapon_toggle_requested
signal sas_toggle_requested
signal cockpit_toggle_requested
signal workshop_toggle_requested
signal automation_toggle_requested

var hud_panel: Panel
var hud_label: Label
var hull_bar: ProgressBar
var fuel_bar: ProgressBar
var temp_bar: ProgressBar
var cargo_btn: Button
var traj_btn: Button
var sas_hud_btn: Button
var cam_btn: Button
var time_panel: Panel
var time_val_lbl: Label
var clock_lbl: Label
var time_reset_btn: Button
var time_slower_btn: Button
var time_faster_btn: Button
var log_panel: Panel
var log_text: RichTextLabel
var log_toggle_btn: Button
var log_collapsed: bool = false
var cockpit_btn: Button
var workshop_btn: Button
var auto_btn: Button
var sos_btn: Button
var weapon_btn: Button

var sys_bar: Panel
var sys_indicators: Dictionary = {}
var sys_leds: Dictionary = {}

var panels: Dictionary = {}
var _ship_ref: Node
var pause_panel: Panel
var pause_status_lbl: Label
var game_over_panel: Panel
var game_over_lbl: Label
var help_panel: Panel
var toast_panel: Panel
var toast_label: Label
var toast_timer: float = 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_hud()
	_build_time_panel()
	_build_systems_shortcut_panel()
	_build_event_log_panel()
	_build_bottom_telemetry_bar()
	_build_component_panels()
	_build_pause_panel()
	_build_game_over_panel()
	_build_help_panel()
	_build_toast_banner()

func _exit_tree() -> void:
	if is_inside_tree():
		get_tree().paused = false

func set_ship_reference(ship_node: Node) -> void:
	_ship_ref = ship_node
	for id in ["engine", "cockpit", "radar", "mining", "cargo", "journal"]:
		var p = panels.get(id)
		if p and "ship" in p:
			p.ship = ship_node

func _make_compact_button(parent: Node, text: String, pos: Vector2, sz: Vector2) -> Button:
	var btn = Button.new()
	btn.text = text
	btn.position = pos
	btn.size = sz
	btn.add_theme_font_size_override("font_size", 11)
	UiTheme.apply_button_style(btn)
	parent.add_child(btn)
	return btn

func _make_compact_label(parent: Node, text: String, pos: Vector2, font_sz: int = 12) -> Label:
	var lbl = Label.new()
	lbl.text = text
	lbl.position = pos
	lbl.add_theme_font_size_override("font_size", font_sz)
	parent.add_child(lbl)
	return lbl

func _build_hud() -> void:
	hud_panel = Panel.new()
	hud_panel.position = Vector2(12, 12)
	hud_panel.size = Vector2(380, 234)
	UiTheme.apply_panel_style(hud_panel)
	add_child(hud_panel)

	var header_bg = ColorRect.new()
	header_bg.color = UiTheme.BG_HEADER
	header_bg.position = Vector2(1, 1)
	header_bg.size = Vector2(378, 24)
	hud_panel.add_child(header_bg)

	var amber_bar = ColorRect.new()
	amber_bar.color = UiTheme.AMBER
	amber_bar.position = Vector2(1, 25)
	amber_bar.size = Vector2(378, 2)
	hud_panel.add_child(amber_bar)

	hud_label = _make_compact_label(hud_panel, "", Vector2(10, 6), 11)
	hud_label.modulate = Color(0.88, 0.94, 0.92)

	_make_compact_label(hud_panel, "KADŁUB", Vector2(10, 66), 11)
	hull_bar = ProgressBar.new()
	hull_bar.position = Vector2(68, 67)
	hull_bar.size = Vector2(302, 15)
	hull_bar.add_theme_font_size_override("font_size", 10)
	UiTheme.apply_progress_style(hull_bar, Color(0.28, 0.65, 0.85))
	hud_panel.add_child(hull_bar)

	_make_compact_label(hud_panel, "PALIWO", Vector2(10, 88), 11)
	fuel_bar = ProgressBar.new()
	fuel_bar.position = Vector2(68, 89)
	fuel_bar.size = Vector2(302, 15)
	fuel_bar.add_theme_font_size_override("font_size", 10)
	UiTheme.apply_progress_style(fuel_bar, Color(0.22, 0.72, 0.42))
	hud_panel.add_child(fuel_bar)

	_make_compact_label(hud_panel, "TEMP", Vector2(10, 110), 11)
	temp_bar = ProgressBar.new()
	temp_bar.position = Vector2(68, 111)
	temp_bar.size = Vector2(302, 15)
	temp_bar.add_theme_font_size_override("font_size", 10)
	UiTheme.apply_progress_style(temp_bar, UiTheme.AMBER)
	hud_panel.add_child(temp_bar)

	# Rząd 1: Ładownia | Tor | Broń | SOS
	cargo_btn = _make_compact_button(hud_panel, "[L] ŁAD.", Vector2(10, 138), Vector2(104, 24))
	cargo_btn.pressed.connect(func(): cargo_panel_requested.emit())

	traj_btn = _make_compact_button(hud_panel, "[T] TOR: WŁ", Vector2(120, 138), Vector2(78, 24))
	traj_btn.pressed.connect(func(): trajectory_toggle_requested.emit())

	weapon_btn = _make_compact_button(hud_panel, "[X] BROŃ", Vector2(204, 138), Vector2(88, 24))
	weapon_btn.pressed.connect(func(): weapon_toggle_requested.emit())

	sos_btn = _make_compact_button(hud_panel, "[!] SOS", Vector2(298, 138), Vector2(72, 24))
	sos_btn.disabled = true
	sos_btn.pressed.connect(func(): sos_requested.emit())

	# Rząd 2: SAS | Kamera | Kokpit
	sas_hud_btn = _make_compact_button(hud_panel, "[V] SAS: WYŁ", Vector2(10, 168), Vector2(116, 24))
	sas_hud_btn.pressed.connect(func(): sas_toggle_requested.emit())

	cam_btn = _make_compact_button(hud_panel, "[F] KAM: LOCK", Vector2(132, 168), Vector2(116, 24))
	cam_btn.pressed.connect(func(): camera_lock_requested.emit())

	cockpit_btn = _make_compact_button(hud_panel, "[K] KOKPIT", Vector2(254, 168), Vector2(116, 24))
	cockpit_btn.pressed.connect(func(): cockpit_toggle_requested.emit())

	# Rząd 3: Multimetr / Warsztat + Dziennik + Automatyzacja
	workshop_btn = _make_compact_button(hud_panel, "[M] WARSZTAT", Vector2(10, 198), Vector2(124, 24))
	workshop_btn.pressed.connect(func(): workshop_toggle_requested.emit())

	var journal_btn = _make_compact_button(hud_panel, "[J] DZIENNIK", Vector2(140, 198), Vector2(114, 24))
	journal_btn.pressed.connect(func(): journal_panel_requested.emit())

	auto_btn = _make_compact_button(hud_panel, "[U] AUTOMAT.", Vector2(260, 198), Vector2(110, 24))
	auto_btn.pressed.connect(func(): automation_toggle_requested.emit())

	var help_btn = _make_compact_button(hud_panel, "[?]", Vector2(292, 6), Vector2(28, 20))
	help_btn.pressed.connect(toggle_help_panel)

	var esc_btn = _make_compact_button(hud_panel, "[ESC]", Vector2(326, 6), Vector2(44, 20))
	esc_btn.pressed.connect(toggle_pause_menu)

func _build_pause_panel() -> void:
	pause_panel = Panel.new()
	pause_panel.anchor_left = 0.5
	pause_panel.anchor_right = 0.5
	pause_panel.anchor_top = 0.5
	pause_panel.anchor_bottom = 0.5
	pause_panel.offset_left = -150
	pause_panel.offset_right = 150
	pause_panel.offset_top = -115
	pause_panel.offset_bottom = 115
	pause_panel.visible = false
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.10, 0.12, 0.13, 0.97)
	style.border_color = Color(0.45, 0.55, 0.58, 0.95)
	style.set_border_width_all(2)
	style.set_corner_radius_all(5)
	pause_panel.add_theme_stylebox_override("panel", style)
	add_child(pause_panel)

	var title := _make_compact_label(pause_panel, "MENU GRY", Vector2(20, 14), 14)
	title.size = Vector2(260, 24)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var save_btn := _make_compact_button(pause_panel, "ZAPISZ GRĘ", Vector2(40, 54), Vector2(220, 32))
	save_btn.pressed.connect(_on_save_game_pressed)

	var menu_btn := _make_compact_button(pause_panel, "WRÓĆ DO MENU GŁÓWNEGO", Vector2(40, 96), Vector2(220, 32))
	menu_btn.pressed.connect(func():
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)

	var resume_btn := _make_compact_button(pause_panel, "WZNÓW [ESC]", Vector2(40, 138), Vector2(220, 32))
	resume_btn.pressed.connect(toggle_pause_menu)

	pause_status_lbl = _make_compact_label(pause_panel, "", Vector2(20, 184), 11)
	pause_status_lbl.size = Vector2(260, 24)
	pause_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _build_time_panel() -> void:
	time_panel = Panel.new()
	time_panel.anchor_left = 1.0
	time_panel.anchor_right = 1.0
	time_panel.anchor_top = 0.0
	time_panel.anchor_bottom = 0.0
	time_panel.offset_left = -268
	time_panel.offset_right = -12
	time_panel.offset_top = 12
	time_panel.offset_bottom = 76
	UiTheme.apply_panel_style(time_panel, UiTheme.BORDER_STEEL)
	add_child(time_panel)

	time_reset_btn = _make_compact_button(time_panel, "1x", Vector2(8, 8), Vector2(42, 26))
	time_reset_btn.pressed.connect(func(): time_warp_reset_requested.emit())

	time_slower_btn = _make_compact_button(time_panel, "<<", Vector2(56, 8), Vector2(42, 26))
	time_slower_btn.pressed.connect(func(): time_warp_slower_requested.emit())

	time_val_lbl = _make_compact_label(time_panel, "1x", Vector2(104, 10), 14)
	time_val_lbl.size = Vector2(96, 22)
	time_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	time_val_lbl.modulate = UiTheme.CRT_GREEN

	time_faster_btn = _make_compact_button(time_panel, ">>", Vector2(206, 8), Vector2(42, 26))
	time_faster_btn.pressed.connect(func(): time_warp_faster_requested.emit())

	clock_lbl = _make_compact_label(time_panel, "2184-04-12 | 08:00:00", Vector2(8, 40), 12)
	clock_lbl.size = Vector2(240, 20)
	clock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clock_lbl.modulate = Color(0.75, 0.88, 0.85)

func _build_systems_shortcut_panel() -> void:
	var sys_shortcuts := Panel.new()
	sys_shortcuts.anchor_left = 1.0
	sys_shortcuts.anchor_right = 1.0
	sys_shortcuts.anchor_top = 0.0
	sys_shortcuts.anchor_bottom = 0.0
	sys_shortcuts.offset_left = -268
	sys_shortcuts.offset_right = -12
	sys_shortcuts.offset_top = 84
	sys_shortcuts.offset_bottom = 226
	UiTheme.apply_panel_style(sys_shortcuts, UiTheme.BORDER_STEEL)
	add_child(sys_shortcuts)

	var hdr = _make_compact_label(sys_shortcuts, "SYSTEMY STATKU (SKRÓTY)", Vector2(10, 6), 10)
	hdr.modulate = UiTheme.AMBER

	var defs := [
		["ELEKTRYKA", "breaker", 0],
		["REAKTOR", "reactor", 4],
		["CHŁODZENIE", "cooling", 3],
		["SILNIK", "engine", 1],
		["RCS", "rcs", 2],
		["O2 / LIFE", "life_support", 5],
		["RADAR", "radar", 6],
		["GÓRNICTWO", "mining", 7]
	]
	for i in range(defs.size()):
		var col: int = i % 2
		var row: int = i / 2
		var btn = _make_compact_button(sys_shortcuts, defs[i][0], Vector2(8 + col * 122, 26 + row * 28), Vector2(118, 24))
		btn.icon = UiTheme.get_system_icon(int(defs[i][2]))
		btn.expand_icon = true
		btn.add_theme_constant_override("icon_max_width", 18)
		btn.add_theme_font_size_override("font_size", 10)
		var pid: String = defs[i][1]
		btn.pressed.connect(func(): open_component_panel(pid))

func _build_event_log_panel() -> void:
	log_panel = Panel.new()
	log_panel.anchor_left = 0.0
	log_panel.anchor_right = 0.0
	log_panel.anchor_top = 1.0
	log_panel.anchor_bottom = 1.0
	log_panel.offset_left = 12
	log_panel.offset_right = 420
	log_panel.offset_top = -238
	log_panel.offset_bottom = -58
	UiTheme.apply_panel_style(log_panel, UiTheme.BORDER_STEEL, Color(0.06, 0.08, 0.09, 0.88))
	add_child(log_panel)

	var hdr = ColorRect.new()
	hdr.color = UiTheme.BG_HEADER
	hdr.position = Vector2(1, 1)
	hdr.size = Vector2(406, 22)
	log_panel.add_child(hdr)

	var title = _make_compact_label(log_panel, "DZIENNIK ZDARZEŃ (LOG)", Vector2(10, 4), 10)
	title.modulate = UiTheme.AMBER

	log_toggle_btn = _make_compact_button(log_panel, "[-]", Vector2(374, 2), Vector2(30, 18))
	log_toggle_btn.pressed.connect(func():
		log_collapsed = not log_collapsed
		log_text.visible = not log_collapsed
		log_toggle_btn.text = "[+]" if log_collapsed else "[-]"
		log_panel.offset_top = -84 if log_collapsed else -238
	)

	log_text = RichTextLabel.new()
	log_text.position = Vector2(8, 26)
	log_text.size = Vector2(392, 148)
	log_text.bbcode_enabled = true
	log_text.scroll_following = true
	log_text.add_theme_font_size_override("normal_font_size", 11)
	log_panel.add_child(log_text)

	var sim = get_node_or_null("/root/ShipSimulation")
	if sim:
		if sim.has_signal("event_logged"):
			sim.event_logged.connect(_on_event_logged)
		if sim.has_signal("achievement_unlocked"):
			sim.achievement_unlocked.connect(func(_id: String, title: String, rew: int):
				show_alert("ODZNACZENIE: %s (+%d CR)!" % [title, rew], 5.0)
			)
		if "event_history" in sim:
			for ev in sim.event_history:
				_on_event_logged(ev["ts"], ev["cat"], ev["msg"])

func _on_event_logged(ts: String, category: String, msg: String) -> void:
	if not log_text:
		return
	var col := "#a8d8ea"
	if category == "FAULT" or category == "ALARM":
		col = "#ff5e4d"
	elif category == "COMBAT":
		col = "#ff9f43"
	elif category == "TRADE" or category == "CONTRACT":
		col = "#48e570"
	log_text.append_text("[color=#7f8c8d][%s][/color] [color=%s]%s[/color]\n" % [ts, col, msg])

func _process(delta: float) -> void:
	if toast_panel and toast_panel.visible and not get_tree().paused:
		toast_timer -= delta
		if toast_timer <= 0.0:
			toast_panel.visible = false

func _build_toast_banner() -> void:
	toast_panel = Panel.new()
	toast_panel.anchor_left = 0.5
	toast_panel.anchor_right = 0.5
	toast_panel.anchor_top = 0.0
	toast_panel.anchor_bottom = 0.0
	toast_panel.offset_left = -350
	toast_panel.offset_right = 350
	toast_panel.offset_top = 14
	toast_panel.offset_bottom = 56
	toast_panel.visible = false
	UiTheme.apply_panel_style(toast_panel, UiTheme.ALERT_RED, Color(0.20, 0.05, 0.05, 0.94))
	add_child(toast_panel)
	toast_panel.add_child(UiTheme.make_hazard_strip(Vector2(1, 1), Vector2(698, 6)))

	toast_label = _make_compact_label(toast_panel, "", Vector2(12, 11), 13)
	toast_label.size = Vector2(676, 22)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.modulate = Color(1.0, 0.85, 0.65)

func show_alert(msg: String, duration: float = 4.5) -> void:
	if not toast_panel or not toast_label:
		return
	toast_label.text = msg
	toast_timer = duration
	toast_panel.visible = true
	toast_panel.move_to_front()

func _build_help_panel() -> void:
	help_panel = Panel.new()
	help_panel.anchor_left = 0.5
	help_panel.anchor_right = 0.5
	help_panel.anchor_top = 0.5
	help_panel.anchor_bottom = 0.5
	help_panel.offset_left = -340
	help_panel.offset_right = 340
	help_panel.offset_top = -280
	help_panel.offset_bottom = 280
	help_panel.visible = false
	UiTheme.apply_panel_style(help_panel, UiTheme.AMBER, Color(0.08, 0.10, 0.12, 0.97))
	add_child(help_panel)

	var header = ColorRect.new()
	header.color = UiTheme.BG_HEADER
	header.position = Vector2(1, 1)
	header.size = Vector2(678, 30)
	help_panel.add_child(header)

	var title = _make_compact_label(help_panel, "INSTRUKCJA PILOTA OUTPOST ZERO [F1]", Vector2(14, 7), 13)
	title.modulate = UiTheme.AMBER

	var close_btn = _make_compact_button(help_panel, "ZAMKNIJ [X]", Vector2(582, 4), Vector2(90, 24))
	close_btn.pressed.connect(toggle_help_panel)

	var body = RichTextLabel.new()
	body.position = Vector2(16, 44)
	body.size = Vector2(648, 500)
	body.bbcode_enabled = true
	body.add_theme_font_size_override("normal_font_size", 13)
	body.text = (
		"[b][color=#eab028]1. CEL GRY I PĘTLA[/color][/b]\n"
		+ "• Wykonuj zlecenia frachtowe między stacjami, handluj surowcami i wydobywaj rudę z asteroid.\n"
		+ "• Zbliż się do stacji z małą prędkością (< 40) i kliknij [b]ZADOKUJ[/b], a potem [b][B] TERMINAL STACJI[/b].\n"
		+ "• Zarobione kredyty (CR) przeznaczaj na ulepszenia modułów, większe statki oraz części zamienne.\n\n"
		+ "[b][color=#eab028]2. STEROWANIE LOTEM[/color][/b]\n"
		+ "• [b]W / S[/b] — Ciąg główny / wsteczny | [b]A / D[/b] — Obrót RCS | [b]SPACJA[/b] — Hamulec bezwładnościowy.\n"
		+ "• [b]V[/b] — Autopilot SAS (WYŁ / PROGRADE / RETROGRADE) do manewrów orbitalnych (PE/AP).\n"
		+ "• [b]Scroll[/b] — Zoom kamery (mocne zbliżenie włącza [b]WIDOK WNĘTRZA[/b] z klikalnymi systemami!).\n"
		+ "• [b]ŚPM / PPM[/b] — Przesuwanie kamery | [b][F][/b] — Powrót blokady kamery na statek.\n"
		+ "• [b][ , ] / [ . ][/b] — Time Warp (1x do 3000x). Każda awaria lub ruch zrzuca czas do 1x.\n\n"
		+ "[b][color=#eab028]3. KARTY SYSTEMÓW I NAPRAWY[/color][/b]\n"
		+ "• [b][L] ŁADOWNIA[/b] — Podgląd ładunku, zmiana rozkładu masy (CoM) i przelewanie zapasowego [b]H2[/b] do baku.\n"
		+ "• [b][G] GÓRNICTWO[/b] — Włącz laser w pobliżu złoża rudy (MET) lub wraku (ZŁOM).\n"
		+ "• [b][M] MULTIMETR / WARSZTAT[/b] — Diagnostyka napięć, tworzenie prowizorycznych bezpieczników i łat ze złomu.\n"
		+ "• [b][K] KOKPIT[/b] / [b][U] AUTOMATYZACJA[/b] — Sterowanie myszką oraz reguły alarmowe (IF/THEN).\n"
		+ "• [b][X] DZIAŁKO KINETYCZNE[/b] — Uzbraja wieżyczkę: śledzi kursor, rysuje tor pocisku i strzela na [b]LPM[/b] (z odrzutem!). Amunicję kupisz na stacji [B] lub stworzysz ze złomu [M].\n\n"
		+ "[b][color=#eab028]4. AWARIE I BRAK PALIWA[/color][/b]\n"
		+ "• Gdy wybuchnie awaria (np. spalony bezpiecznik, wyciek chłodzenia), przybliż kamerę na statek i kliknij migający moduł.\n"
		+ "• Jeśli skończy się paliwo (0%), użyj zapasu [b]H2[/b] z Ładowni [L] albo kliknij [b][!] SOS[/b] w HUD (holownik: +25% paliwa za 300 CR, możliwy kredyt/dług)."
	)
	help_panel.add_child(body)

func _build_game_over_panel() -> void:
	game_over_panel = Panel.new()
	game_over_panel.anchor_left = 0.5
	game_over_panel.anchor_right = 0.5
	game_over_panel.anchor_top = 0.5
	game_over_panel.anchor_bottom = 0.5
	game_over_panel.offset_left = -250
	game_over_panel.offset_right = 250
	game_over_panel.offset_top = -160
	game_over_panel.offset_bottom = 160
	game_over_panel.visible = false
	UiTheme.apply_panel_style(game_over_panel, UiTheme.ALERT_RED, Color(0.10, 0.05, 0.05, 0.98))
	add_child(game_over_panel)
	game_over_panel.add_child(UiTheme.make_hazard_strip(Vector2(1, 1), Vector2(498, 8)))

	var title := _make_compact_label(game_over_panel, "KATASTROFA — GAME OVER", Vector2(20, 18), 18)
	title.size = Vector2(460, 28)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.modulate = UiTheme.ALERT_RED

	game_over_lbl = _make_compact_label(game_over_panel, "", Vector2(24, 58), 13)
	game_over_lbl.size = Vector2(452, 130)
	game_over_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	var load_btn := _make_compact_button(game_over_panel, "WCZYTAJ OSTATNI ZAPIS", Vector2(90, 198), Vector2(320, 32))
	load_btn.pressed.connect(func():
		var save_mgr = get_node_or_null("/root/SaveManager")
		if save_mgr and save_mgr.has_save():
			save_mgr.pending_load = true
			get_tree().paused = false
			get_tree().change_scene_to_file("res://scenes/main.tscn")
	)

	var restart_btn := _make_compact_button(game_over_panel, "NOWA GRA", Vector2(90, 236), Vector2(320, 32))
	restart_btn.pressed.connect(func():
		var save_mgr = get_node_or_null("/root/SaveManager")
		var sim = get_node_or_null("/root/ShipSimulation")
		if save_mgr and sim:
			save_mgr.reset_new_game(sim)
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/main.tscn")
	)

	var menu_btn := _make_compact_button(game_over_panel, "MENU GŁÓWNE", Vector2(90, 274), Vector2(320, 30))
	menu_btn.pressed.connect(func():
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)

func show_game_over(reason: String, sim: Node, dock: Node) -> void:
	if not game_over_panel or game_over_panel.visible:
		return
	var deliv: int = dock.deliveries if (dock and "deliveries" in dock) else 0
	var cr: int = sim.credits if sim else 0
	var rep: int = sim.reputation if (sim and "reputation" in sim) else 0
	game_over_lbl.text = (
		"PRZYCZYNA: %s\n\n" % reason
		+ "UKOŃCZONE KONTRAKTY: %d\n" % deliv
		+ "KREDYTY: %d CR  |  REPUTACJA: %d" % [cr, rep]
	)
	game_over_panel.visible = true
	game_over_panel.move_to_front()
	get_tree().paused = true

func toggle_help_panel() -> void:
	if not help_panel:
		return
	help_panel.visible = not help_panel.visible
	if help_panel.visible:
		help_panel.move_to_front()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if help_panel and help_panel.visible:
				help_panel.visible = false
			else:
				toggle_pause_menu()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_F1:
			toggle_help_panel()
			get_viewport().set_input_as_handled()

func toggle_pause_menu() -> void:
	if not pause_panel:
		return
	pause_panel.visible = not pause_panel.visible
	get_tree().paused = pause_panel.visible
	if pause_panel.visible:
		pause_panel.move_to_front()
		pause_status_lbl.text = ""

func _on_save_game_pressed() -> void:
	var save_mgr = get_node_or_null("/root/SaveManager")
	var sim = get_node_or_null("/root/ShipSimulation")
	var dock = get_tree().root.find_child("Node2D", true, false)
	if save_mgr and save_mgr.save_game(_ship_ref, dock, sim):
		pause_status_lbl.text = "Zapisano grę!"
		pause_status_lbl.modulate = Color(0.35, 0.95, 0.45)
	else:
		pause_status_lbl.text = "Błąd zapisu gry!"
		pause_status_lbl.modulate = Color(1.0, 0.35, 0.3)

func _build_bottom_telemetry_bar() -> void:
	sys_bar = Panel.new()
	sys_bar.anchor_left = 0.0
	sys_bar.anchor_right = 1.0
	sys_bar.anchor_top = 1.0
	sys_bar.anchor_bottom = 1.0
	sys_bar.offset_top = -50
	sys_bar.offset_bottom = 0
	UiTheme.apply_panel_style(sys_bar)
	add_child(sys_bar)

	var top_line = ColorRect.new()
	top_line.anchor_left = 0.0
	top_line.anchor_right = 1.0
	top_line.offset_top = 0
	top_line.offset_bottom = 2
	top_line.color = UiTheme.BORDER_STEEL
	sys_bar.add_child(top_line)

	var keys = [
		["pwr",     "BUS / PWR"],
		["reactor", "REACTOR"],
		["engine",  "MAIN DRV"],
		["rcs",     "RCS THR"],
		["cooling", "COOLING"],
		["life",    "O2 / LIFE"],
		["radar",   "RADAR"]
	]
	var x_pos = 18
	for pair in keys:
		var led = TextureRect.new()
		led.position = Vector2(x_pos, 13)
		led.size = Vector2(22, 22)
		led.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		led.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		led.texture = UiTheme.get_tex("res://assets/sprites/panels/led_on.png")
		sys_bar.add_child(led)
		sys_leds[pair[0]] = led

		var lbl = _make_compact_label(sys_bar, pair[1] + "\n--", Vector2(x_pos + 26, 8), 11)
		sys_indicators[pair[0]] = lbl
		x_pos += 165

func _build_component_panels() -> void:
	var panel_defs = {
		"breaker":      ["res://scenes/panels/panel_breaker_box.tscn",  Vector2(1540, 16)],
		"cooling":      ["res://scenes/panels/panel_cooling.tscn",      Vector2(1160, 16)],
		"reactor":      ["res://scenes/panels/panel_reactor.tscn",      Vector2(1160, 340)],
		"rcs":          ["res://scenes/panels/panel_rcs.tscn",          Vector2(780, 16)],
		"life_support": ["res://scenes/panels/panel_life_support.tscn", Vector2(780, 290)],
		"engine":       ["res://scenes/panels/panel_engine.tscn",       Vector2(1160, 670)],
		"cockpit":      ["res://scenes/panels/panel_cockpit.tscn",      Vector2(1540, 660)],
		"workshop":     ["res://scenes/panels/panel_workshop.tscn",     Vector2(1540, 16)],
		"radar":        ["res://scenes/panels/panel_radar.tscn",        Vector2(780, 560)],
		"automation":   ["res://scenes/panels/panel_automation.tscn",   Vector2(380, 460)],
		"mining":       ["res://scenes/panels/panel_mining.tscn",       Vector2(1160, 340)],
		"cargo":        ["res://scenes/panels/panel_cargo.tscn",        Vector2(404, 16)],
		"journal":      ["res://scenes/panels/panel_journal.tscn",      Vector2(404, 390)]
	}

	for id in panel_defs.keys():
		var scene = load(panel_defs[id][0])
		if not scene:
			continue
		var p = scene.instantiate()
		p.position = panel_defs[id][1]
		p.visible = false
		if "ship" in p and _ship_ref:
			p.ship = _ship_ref
		add_child(p)
		panels[id] = p

func close_all_panels() -> void:
	for p in panels.values():
		p.visible = false

func open_component_panel(id: String) -> void:
	var target = panels.get(id)
	if not target:
		return
	target.visible = not target.visible
	if target.visible:
		target.move_to_front()

func set_cargo_text(_slot_name: String) -> void:
	pass

func set_trajectory_text(enabled: bool) -> void:
	if traj_btn:
		traj_btn.text = "[T] TOR: " + ("WŁ" if enabled else "WYŁ")

func set_warp_text(scale_val: float) -> void:
	var txt: String = str(int(scale_val)) + "x"
	if time_val_lbl:
		time_val_lbl.text = txt
		time_val_lbl.modulate = UiTheme.CRT_GREEN if scale_val <= 1.0 else UiTheme.AMBER
	if time_reset_btn:
		time_reset_btn.disabled = (scale_val <= 1.0)
	if time_slower_btn:
		time_slower_btn.disabled = (scale_val <= 1.0)
	if time_faster_btn:
		time_faster_btn.disabled = (scale_val >= 3000.0)

func set_camera_locked_text(locked: bool) -> void:
	if cam_btn:
		cam_btn.text = "[F] KAM: " + ("LOCK" if locked else "WOLNA")

func update_hud(ship: Node, cam: Node) -> void:
	var view_mode = "WNĘTRZE" if cam.is_interior_view() else "NAWIGACJA"
	var g_mag: float = ship.grav_accel.length() if "grav_accel" in ship else 0.0
	var g_body: String = ship.grav_body_name if "grav_body_name" in ship else "SOL"
	var spd: float = ship.linear_velocity.length()
	hud_label.text = (
		"OUTPOST ZERO | " + view_mode + " | Zoom: " + str(snapped(cam.target_zoom, 0.01)) + "x\n"
		+ "V: %.1f (%.0f km/s)" % [spd, spd * UiTheme.KM_PER_UNIT]
		+ " | Masa: " + str(snapped(ship.mass, 0.1)) + "t"
		+ " | G: " + str(snapped(g_mag, 0.01)) + " (" + g_body + ")"
	)
	if hull_bar and ship.sim and "hull_hp" in ship.sim:
		hull_bar.max_value = ship.sim.hull_max_hp
		hull_bar.value = ship.sim.hull_hp
	fuel_bar.max_value = ship.max_fuel
	fuel_bar.value = ship.fuel
	temp_bar.max_value = ship.max_temp
	temp_bar.value = ship.engine_temp
	if clock_lbl and ship.sim and ship.sim.has_method("get_clock_string"):
		clock_lbl.text = ship.sim.get_clock_string()
	if sos_btn:
		var empty_fuel: bool = ship.fuel <= 0.01
		sos_btn.disabled = not empty_fuel
		sos_btn.modulate = Color(1.0, 0.35, 0.30) if empty_fuel else Color(0.65, 0.70, 0.72)
	if weapon_btn and ship.sim and "kinetic_ammo" in ship.sim:
		var armed: bool = bool(ship.weapon_armed) if "weapon_armed" in ship else false
		weapon_btn.text = "[X] %s (%d)" % [("ON" if armed else "OFF"), ship.sim.kinetic_ammo]
		weapon_btn.modulate = Color(1.0, 0.38, 0.25) if armed else Color(0.86, 0.91, 0.92)
	if sas_hud_btn and "sas_mode" in ship:
		var sas_names := ["[V] SAS: WYŁ", "[V] SAS: PRO", "[V] SAS: RET"]
		sas_hud_btn.text = sas_names[clampi(ship.sas_mode, 0, 2)]
		sas_hud_btn.modulate = UiTheme.CRT_GREEN if ship.sas_mode == 1 else (UiTheme.AMBER if ship.sas_mode == 2 else Color(0.86, 0.91, 0.92))

func _set_indicator(key: String, title: String, value_str: String, color: Color) -> void:
	var lbl: Label = sys_indicators.get(key)
	if lbl:
		lbl.text = title + "\n" + value_str
		lbl.modulate = color
	var led: TextureRect = sys_leds.get(key)
	if led:
		var is_bad: bool = color.r > 0.8 and color.g < 0.45
		led.texture = UiTheme.get_tex("res://assets/sprites/panels/led_off.png" if is_bad else "res://assets/sprites/panels/led_on.png")
		led.modulate = Color(1.0, 0.35, 0.3) if is_bad else (Color(1.0, 0.85, 0.3) if color.r > 0.8 else Color.WHITE)

func update_telemetry(pump_ok: bool, rcs_ok: bool, sim: Node, engine_temp: float) -> void:
	var c_ok = Color(0.35, 0.95, 0.45)
	var c_warn = Color(1.0, 0.78, 0.25)
	var c_bad = Color(1.0, 0.3, 0.25)

	var reactor_out: float = 100.0
	var cooling_p: float = 100.0
	var oxygen_lvl: float = 100.0
	if sim:
		var r_node = sim.get_node_or_null("reactor_01")
		var c_node = sim.get_node_or_null("cooling_01")
		var l_node = sim.get_node_or_null("life_support_01")
		if r_node:
			reactor_out = r_node.pressure_in
		if c_node:
			cooling_p = c_node.pressure_in
		if l_node:
			oxygen_lvl = l_node.pressure_in

	_set_indicator("pwr", "BUS / PWR", "OK" if (pump_ok and reactor_out > 40.0) else "WARN", c_ok if pump_ok else c_bad)
	_set_indicator("reactor", "REACTOR", str(int(reactor_out)) + "%", c_ok if reactor_out > 70.0 else (c_warn if reactor_out > 35.0 else c_bad))
	_set_indicator("engine", "MAIN DRV", str(int(engine_temp)) + "°C", c_ok if engine_temp < 70.0 else (c_warn if engine_temp < 90.0 else c_bad))
	_set_indicator("rcs", "RCS THR", "NOMINAL" if rcs_ok else "CHECK", c_ok if rcs_ok else c_bad)
	_set_indicator("cooling", "COOLING", str(int(cooling_p)) + "%", c_ok if cooling_p > 70.0 else (c_warn if cooling_p > 40.0 else c_bad))
	_set_indicator("life", "O2 / LIFE", str(int(oxygen_lvl)) + "%", c_ok if oxygen_lvl > 65.0 else (c_warn if oxygen_lvl > 30.0 else c_bad))
	var r_range: float = sim.get_radar_range() if (sim and sim.has_method("get_radar_range")) else 0.0
	_set_indicator("radar", "RADAR", UiTheme.format_distance(r_range) if r_range > 0.0 else "OFF", c_ok if r_range > 0.0 else c_bad)
