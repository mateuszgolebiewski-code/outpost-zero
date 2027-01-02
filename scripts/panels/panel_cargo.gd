extends "res://scripts/panels/panel_base.gd"

# PanelCargo: Dedykowany panel ładowni statku (podgląd rudy, towarów, kontraktu, wyrzucanie i rozkład CoM).

var ship: Node

var cap_label: Label
var com_label: Label
var slot_btn: Button
var items_container: Control
var _last_sig: String = ""

func _build_ui() -> void:
	_setup_frame("ŁADOWNIA STATKU (CARGO BAY)", Vector2(380, 360))

	cap_label = Label.new()
	cap_label.position = Vector2(12, 40)
	cap_label.add_theme_font_size_override("font_size", 12)
	add_child(cap_label)

	com_label = Label.new()
	com_label.position = Vector2(12, 62)
	com_label.add_theme_font_size_override("font_size", 11)
	com_label.modulate = Color(0.85, 0.9, 0.85)
	add_child(com_label)

	slot_btn = Button.new()
	slot_btn.text = "SEKCJA ROZKŁADU: PRZÓD (wyważony)"
	slot_btn.position = Vector2(12, 88)
	slot_btn.size = Vector2(356, 26)
	slot_btn.add_theme_font_size_override("font_size", 11)
	slot_btn.pressed.connect(_on_cycle_slot)
	add_child(slot_btn)

	items_container = Control.new()
	items_container.position = Vector2(12, 126)
	items_container.size = Vector2(356, 220)
	add_child(items_container)

func _on_cycle_slot() -> void:
	if ship and ship.has_method("set_cargo_slot"):
		var next_s: int = (ship.cargo_slot % 3) + 1
		ship.set_cargo_slot(next_s, ship.cargo_mass)
		_play_click()
		_refresh_ui()

func _refresh_ui() -> void:
	if not sim:
		return

	var stats: Dictionary = sim.get_ship_stats()
	var cap: float = float(stats["cargo_capacity"])
	var c_mass: float = float(ship.cargo_mass) if (ship and ship.cargo_slot > 0) else 0.0
	var t_mass: float = sim.get_trade_cargo_mass()
	var total_m: float = c_mass + t_mass

	cap_label.text = "ZAJĘTOŚĆ: %.1f / %.0f t  |  ZŁOM (naprawy): %d szt." % [total_m, cap, sim.scrap_parts]
	cap_label.modulate = Color(1.0, 0.4, 0.3) if total_m >= cap * 0.95 else Color(0.45, 0.95, 0.6)

	if ship:
		var slot_names: Array[String] = ["BRAK", "PRZÓD (wyważony)", "TYŁ LEWO (moment CCW)", "TYŁ PRAWO (moment CW)"]
		var idx: int = clampi(ship.cargo_slot, 1, 3)
		slot_btn.text = "SEKCJA ROZKŁADU: " + slot_names[idx]
		com_label.text = "ŚRODEK CIĘŻKOŚCI (CoM): (%d, %d) | Masa całk.: %.1f t" % [
			int(ship.center_of_mass.x), int(ship.center_of_mass.y), ship.mass
		]

	_rebuild_items(c_mass)

func _rebuild_items(contract_mass: float) -> void:
	var sig_parts: PackedStringArray = [str(int(roundf(contract_mass * 10.0)))]
	for k in ["MET", "H2", "ELC", "PRT"]:
		sig_parts.append(str(int(sim.trade_cargo.get(k, 0))))
	if ship:
		sig_parts.append(str(int(ship.fuel < ship.max_fuel)))
	var sig: String = "|".join(sig_parts)
	if sig == _last_sig:
		return
	_last_sig = sig

	for ch in items_container.get_children():
		ch.queue_free()

	var rows: Array[Dictionary] = []
	if contract_mass > 0.0:
		rows.append({"id": "_contract", "label": "KONTRAKT FRACHTOWY", "qty": 1, "mass": contract_mass, "can_drop": false})

	var names := {"MET": "RUDA METALI (MET)", "H2": "PALIWO H2", "ELC": "ELEKTRONIKA", "PRT": "CZĘŚCI MASZYN"}
	for k in ["MET", "H2", "ELC", "PRT"]:
		var qty: int = int(sim.trade_cargo.get(k, 0))
		if qty > 0:
			var unit_m: float = float(sim.trade_unit_masses.get(k, 1.0))
			rows.append({"id": k, "label": names[k], "qty": qty, "mass": float(qty) * unit_m, "can_drop": true})

	if rows.is_empty():
		var empty_lbl = Label.new()
		empty_lbl.text = "Ładownia jest pusta.\nWydobądź rudę [G] lub kup towary na stacji [B]."
		empty_lbl.position = Vector2(4, 12)
		empty_lbl.add_theme_font_size_override("font_size", 11)
		empty_lbl.modulate = Color(0.65, 0.72, 0.75)
		items_container.add_child(empty_lbl)
		return

	for i in range(rows.size()):
		var r: Dictionary = rows[i]
		var y: float = float(i) * 38.0

		var lbl = Label.new()
		lbl.text = "%s: %d szt. (%.1f t)" % [r["label"], int(r["qty"]), float(r["mass"])]
		lbl.position = Vector2(0, y + 5)
		lbl.size = Vector2(180 if r["id"] == "H2" else 256, 24)
		lbl.add_theme_font_size_override("font_size", 11)
		items_container.add_child(lbl)

		if r["id"] == "H2":
			var refuel_btn = Button.new()
			refuel_btn.text = "DO ZBIORN. +20%"
			refuel_btn.position = Vector2(174, y)
			refuel_btn.size = Vector2(96, 28)
			refuel_btn.focus_mode = Control.FOCUS_NONE
			refuel_btn.add_theme_font_size_override("font_size", 10)
			refuel_btn.pressed.connect(func():
				var cur: int = int(sim.trade_cargo.get("H2", 0))
				if cur > 0 and ship and ship.has_method("add_fuel") and ship.fuel < ship.max_fuel:
					sim.trade_cargo["H2"] = cur - 1
					ship.add_fuel(ship.max_fuel * 0.20)
					if sim.hit_zero_fuel_no_sos and sim.has_method("unlock_achievement"):
						sim.hit_zero_fuel_no_sos = false
						sim.unlock_achievement("zero_fuel_survivor")
					if ship.has_method("_update_mass_and_com"):
						ship._update_mass_and_com()
					_last_sig = ""
					_play_click()
					_refresh_ui()
			)
			items_container.add_child(refuel_btn)

		if r["can_drop"]:
			var drop_btn = Button.new()
			drop_btn.text = "WYRZUĆ" if r["id"] == "H2" else "WYRZUĆ 1"
			drop_btn.position = Vector2(274 if r["id"] == "H2" else 264, y)
			drop_btn.size = Vector2(80 if r["id"] == "H2" else 90, 28)
			drop_btn.focus_mode = Control.FOCUS_NONE
			drop_btn.add_theme_font_size_override("font_size", 10)
			var cid: String = r["id"]
			drop_btn.pressed.connect(func():
				var cur: int = int(sim.trade_cargo.get(cid, 0))
				if cur > 0:
					sim.trade_cargo[cid] = cur - 1
					if ship and ship.has_method("_update_mass_and_com"):
						ship._update_mass_and_com()
					_play_click()
					_refresh_ui()
			)
			items_container.add_child(drop_btn)
