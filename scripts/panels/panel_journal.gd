extends "res://scripts/panels/panel_base.gd"

# PanelJournal: Dziennik misji ([J]) pokazujący do 4 aktywnych kontraktów, postęp, śledzenie i porzucanie.

var ship: Node
var rank_lbl: Label
var summary_lbl: Label
var faction_lbl: RichTextLabel
var list_container: Control
var _last_sig: String = ""

func _build_ui() -> void:
	_setup_frame("DZIENNIK MISJI [J]", Vector2(430, 424))

	faction_lbl = RichTextLabel.new()
	faction_lbl.position = Vector2(12, 38)
	faction_lbl.size = Vector2(406, 22)
	faction_lbl.bbcode_enabled = true
	faction_lbl.scroll_active = false
	faction_lbl.add_theme_font_size_override("normal_font_size", 11)
	add_child(faction_lbl)

	rank_lbl = Label.new()
	rank_lbl.position = Vector2(12, 62)
	rank_lbl.size = Vector2(406, 20)
	rank_lbl.add_theme_font_size_override("font_size", 11)
	rank_lbl.modulate = UiTheme.AMBER
	add_child(rank_lbl)

	summary_lbl = Label.new()
	summary_lbl.position = Vector2(12, 86)
	summary_lbl.add_theme_font_size_override("font_size", 11)
	add_child(summary_lbl)

	list_container = Control.new()
	list_container.position = Vector2(12, 114)
	list_container.size = Vector2(406, 294)
	add_child(list_container)

func _get_dock() -> Node:
	if ship and ship.has_method("_find_dock_node"):
		return ship._find_dock_node()
	return get_tree().root.find_child("Node2D", true, false)

func _refresh_ui() -> void:
	var dock = _get_dock()
	if not dock or not ("active_contracts" in dock):
		return

	var contracts: Array = dock.active_contracts
	var tracked_idx: int = int(dock.tracked_contract_idx)
	var streak_val: int = int(sim.delivery_streak) if (sim and "delivery_streak" in sim) else 0
	var s_mult: float = sim.get_streak_multiplier() if (sim and sim.has_method("get_streak_multiplier")) else 1.0
	summary_lbl.text = "ZLECENIA: %d/4  |  UKOŃCZONE: %d  |  SERIA: %d (x%.2f)" % [contracts.size(), int(dock.deliveries), streak_val, s_mult]

	if rank_lbl and sim and sim.has_method("get_pilot_rank"):
		var rk: Dictionary = sim.get_pilot_rank()
		var goal_txt: String = sim.get_short_goal_text() if sim.has_method("get_short_goal_text") else ""
		rank_lbl.text = "RANGA: %s  |  %s" % [str(rk["title"]), goal_txt]

	if faction_lbl and sim and "faction_rep" in sim:
		var parts: PackedStringArray = []
		for fk in ["UN", "MCR", "OPA"]:
			var rv: int = int(sim.faction_rep.get(fk, 0))
			var col := "#a8d8ea"
			var st_txt := "NEU"
			if rv <= -30:
				col = "#ff5e4d"
				st_txt = "WROGI"
			elif rv >= 25:
				col = "#48e570"
				st_txt = "SOJ."
			parts.append("[color=%s]%s: %d (%s)[/color]" % [col, fk, rv, st_txt])
		faction_lbl.text = "FRAKCJE:  " + "  |  ".join(parts)

	var sig_parts: PackedStringArray = [str(tracked_idx), str(contracts.size())]
	for c in contracts:
		sig_parts.append("%s_%s_%d_%d" % [
			str(c.get("uid", "")),
			str(c.get("salvage_collected", false)),
			int(float(c.get("salvage_scan", 0.0)) * 100.0),
			int(c.get("fragile_integrity", 100.0))
		])
	if ship:
		sig_parts.append("%d_%d" % [int(ship.global_position.x * 0.01), int(ship.global_position.y * 0.01)])
	var sig: String = "|".join(sig_parts)
	if sig == _last_sig:
		return
	_last_sig = sig

	for ch in list_container.get_children():
		ch.queue_free()

	if contracts.is_empty():
		var empty_lbl = Label.new()
		empty_lbl.text = "Brak aktywnych zleceń.\nZadokuj na stacji i otwórz Terminal [B], aby przyjąć kontrakty."
		empty_lbl.position = Vector2(4, 12)
		empty_lbl.add_theme_font_size_override("font_size", 11)
		empty_lbl.modulate = Color(0.68, 0.74, 0.76)
		list_container.add_child(empty_lbl)
		return

	var type_map := {"FREIGHT": "FRACHT", "FRAGILE": "DELIKATNY", "SALVAGE": "WRAK", "COMBAT": "BOJOWY", "CONTRABAND": "KONTRAB."}
	for i in range(contracts.size()):
		var c: Dictionary = contracts[i]
		var y: float = float(i) * 66.0
		var is_tracked: bool = (i == tracked_idx)
		var c_type: String = str(c.get("type", "FREIGHT"))
		var tag: String = type_map.get(c_type, "FRACHT")

		var row_bg = ColorRect.new()
		row_bg.position = Vector2(0, y)
		row_bg.size = Vector2(406, 58)
		row_bg.color = Color(0.14, 0.22, 0.18, 0.9) if is_tracked else Color(0.10, 0.12, 0.13, 0.85)
		list_container.add_child(row_bg)

		var dist_str: String = "--"
		if ship:
			var t_pos: Vector2 = c.get("target_pos", Vector2.ZERO)
			if c_type in ["FREIGHT", "FRAGILE", "CONTRABAND"]:
				var t_idx: int = int(c.get("target_idx", -1))
				if t_idx >= 0 and t_idx < dock.map_data.stations.size():
					t_pos = dock.map_data.stations[t_idx]["pos"]
			dist_str = UiTheme.format_distance(ship.global_position.distance_to(t_pos))

		var extra: String = ""
		if c_type == "FRAGILE":
			extra = " | Stan: %d%%" % int(c.get("fragile_integrity", 100.0))
		elif c_type == "SALVAGE":
			extra = " | WRÓĆ NA STACJĘ" if bool(c.get("salvage_collected", false)) else (" | Skan: %d%%" % int(float(c.get("salvage_scan", 0.0)) * 100.0))

		var lbl = Label.new()
		lbl.position = Vector2(8, y + 6)
		lbl.size = Vector2(258, 46)
		lbl.add_theme_font_size_override("font_size", 11)
		lbl.text = "[%s] %s\nDyst: %s | +%d CR%s" % [tag, str(c.get("name", "CEL")), dist_str, int(c.get("payout", 0)), extra]
		lbl.modulate = UiTheme.CRT_GREEN if is_tracked else Color(0.88, 0.92, 0.92)
		list_container.add_child(lbl)

		var track_btn = Button.new()
		track_btn.text = "ŚLEDZONY" if is_tracked else "ŚLEDŹ"
		track_btn.position = Vector2(270, y + 6)
		track_btn.size = Vector2(68, 44)
		track_btn.disabled = is_tracked
		track_btn.focus_mode = Control.FOCUS_NONE
		track_btn.add_theme_font_size_override("font_size", 10)
		var idx: int = i
		track_btn.pressed.connect(func():
			dock.tracked_contract_idx = idx
			if dock.has_method("_sync_tracked_fields"):
				dock._sync_tracked_fields()
			_last_sig = ""
			_play_click()
			_refresh_ui()
		)
		list_container.add_child(track_btn)

		var drop_btn = Button.new()
		drop_btn.text = "PORZUĆ"
		drop_btn.position = Vector2(342, y + 6)
		drop_btn.size = Vector2(58, 44)
		drop_btn.focus_mode = Control.FOCUS_NONE
		drop_btn.add_theme_font_size_override("font_size", 10)
		drop_btn.modulate = Color(1.0, 0.45, 0.4)
		drop_btn.pressed.connect(func():
			if dock.has_method("abandon_contract"):
				dock.abandon_contract(idx)
			_last_sig = ""
			_play_click()
			_refresh_ui()
		)
		list_container.add_child(drop_btn)
