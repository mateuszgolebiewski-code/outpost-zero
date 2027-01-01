extends "res://scripts/panels/panel_base.gd"

# PanelStation: Terminal Stacji (Tablica Zleceń, Ulepszenia Modułów & Flota, Serwis & Części).

signal contract_accepted(target_idx: int, cargo_mass: float, payout: int, slot: int)

var dock_node: Node
var current_tab: int = 0
var selected_slot: int = 1

var tab_btns: Array[Button] = []
var tab_containers: Array[Control] = []

# Zakładka 0: Zlecenia
var slot_btn: Button
var contract_info_label: Label
var contract_buttons: Array[Button] = []

# Zakładka 1: Moduły & Flota
var ship_info_label: Label
var mod_buttons: Dictionary = {}
var next_ship_label: Label
var buy_ship_btn: Button

# Zakładka 2: Serwis
var service_info_label: Label
var buy_fuse_btn: Button
var buy_scrap_btn: Button

var _mod_defs: Array[Array] = [
	["fuel_tank",    "ZBIORNIK PALIWA (+30 paliwa)"],
	["reactor_core", "RDZEŃ REAKTORA (+15% ciągu)"],
	["cooling_unit", "CHŁODNICA (+25% chłodzenia)"],
	["cargo_bay",    "ŁADOWNIA (+6t ładowności)"]
]

func _build_ui() -> void:
	_setup_frame("TERMINAL STACJI", Vector2(430, 410))

	var tab_names: Array[String] = ["ZLECENIA", "MODUŁY & FLOTA", "SERWIS"]
	for i in range(tab_names.size()):
		var btn = Button.new()
		btn.text = tab_names[i]
		btn.position = Vector2(12 + i * 137, 38)
		btn.size = Vector2(132, 26)
		btn.add_theme_font_size_override("font_size", 11)
		var idx: int = i
		btn.pressed.connect(func():
			current_tab = idx
			_play_click()
			_refresh_ui()
		)
		add_child(btn)
		tab_btns.append(btn)

		var c = Control.new()
		c.position = Vector2(0, 72)
		c.size = Vector2(430, 338)
		add_child(c)
		tab_containers.append(c)

	_build_contracts_tab(tab_containers[0])
	_build_modules_tab(tab_containers[1])
	_build_service_tab(tab_containers[2])

func _build_contracts_tab(root: Control) -> void:
	contract_info_label = Label.new()
	contract_info_label.position = Vector2(12, 4)
	contract_info_label.add_theme_font_size_override("font_size", 11)
	root.add_child(contract_info_label)

	slot_btn = Button.new()
	slot_btn.position = Vector2(12, 28)
	slot_btn.size = Vector2(406, 26)
	slot_btn.add_theme_font_size_override("font_size", 11)
	slot_btn.pressed.connect(_on_cycle_slot)
	root.add_child(slot_btn)

	for i in range(4):
		var btn = Button.new()
		btn.position = Vector2(12, 66 + i * 56)
		btn.size = Vector2(406, 48)
		btn.add_theme_font_size_override("font_size", 11)
		var idx: int = i
		btn.pressed.connect(func(): _on_accept_contract(idx))
		root.add_child(btn)
		contract_buttons.append(btn)

func _build_modules_tab(root: Control) -> void:
	ship_info_label = Label.new()
	ship_info_label.position = Vector2(12, 4)
	ship_info_label.add_theme_font_size_override("font_size", 11)
	root.add_child(ship_info_label)

	for i in range(_mod_defs.size()):
		var mod_id: String = _mod_defs[i][0]
		var btn = Button.new()
		btn.position = Vector2(12, 48 + i * 36)
		btn.size = Vector2(406, 30)
		btn.add_theme_font_size_override("font_size", 11)
		btn.pressed.connect(func():
			if sim and sim.upgrade_module(mod_id):
				_play_click()
				_refresh_ui()
		)
		root.add_child(btn)
		mod_buttons[mod_id] = btn

	next_ship_label = Label.new()
	next_ship_label.position = Vector2(12, 204)
	next_ship_label.add_theme_font_size_override("font_size", 11)
	root.add_child(next_ship_label)

	buy_ship_btn = Button.new()
	buy_ship_btn.position = Vector2(12, 248)
	buy_ship_btn.size = Vector2(406, 36)
	buy_ship_btn.add_theme_font_size_override("font_size", 11)
	buy_ship_btn.pressed.connect(func():
		if sim and sim.buy_next_ship():
			_play_click()
			_refresh_ui()
	)
	root.add_child(buy_ship_btn)

func _build_service_tab(root: Control) -> void:
	service_info_label = Label.new()
	service_info_label.position = Vector2(12, 6)
	service_info_label.add_theme_font_size_override("font_size", 12)
	root.add_child(service_info_label)

	buy_fuse_btn = Button.new()
	buy_fuse_btn.position = Vector2(12, 54)
	buy_fuse_btn.size = Vector2(406, 34)
	buy_fuse_btn.add_theme_font_size_override("font_size", 11)
	buy_fuse_btn.pressed.connect(func():
		if sim and sim.buy_spare_fuse():
			_play_click()
			_refresh_ui()
	)
	root.add_child(buy_fuse_btn)

	buy_scrap_btn = Button.new()
	buy_scrap_btn.position = Vector2(12, 98)
	buy_scrap_btn.size = Vector2(406, 34)
	buy_scrap_btn.add_theme_font_size_override("font_size", 11)
	buy_scrap_btn.pressed.connect(func():
		if sim and sim.buy_scrap_pack():
			_play_click()
			_refresh_ui()
	)
	root.add_child(buy_scrap_btn)

func _refresh_ui() -> void:
	for i in range(tab_containers.size()):
		tab_containers[i].visible = (i == current_tab)
		tab_btns[i].modulate = Color(0.75, 1.0, 0.8) if i == current_tab else Color(0.85, 0.85, 0.85)

	if not sim:
		return

	var stats: Dictionary = sim.get_ship_stats()
	var cap: float = stats["cargo_capacity"]

	if current_tab == 0:
		var slot_names: Array[String] = ["", "PRZÓD (wyważony)", "TYŁ LEWO (moment CCW)", "TYŁ PRAWO (moment CW)"]
		slot_btn.text = "SLOT ZAŁADUNKU: " + slot_names[selected_slot]
		var has_active: bool = dock_node != null and dock_node.active_target_index != -1
		contract_info_label.text = "ŁADOWNOŚĆ: %.0f t | KREDYTY: %d CR | %s" % [
			cap, sim.credits, ("AKTYWNE ZLECENIE W TOKU" if has_active else "WYBIERZ KONTRAKT:")
		]

		var offers: Array = dock_node.contract_offers if dock_node else []
		for i in range(contract_buttons.size()):
			var btn := contract_buttons[i]
			if i >= offers.size():
				btn.visible = false
				continue
			btn.visible = true
			var o: Dictionary = offers[i]
			var too_heavy: bool = float(o["mass"]) > cap
			var can_take: bool = (not has_active) and (not too_heavy) and (dock_node != null and dock_node.docked_index != -1)
			btn.disabled = not can_take
			var heavy_tag: String = " [ZA CIĘŻKI!]" if too_heavy else ""
			btn.text = "%s\nDystans: %.0f m | Masa: %.0ft | Wypłata: +%d CR%s" % [
				o["name"], o["dist"], o["mass"], o["payout"], heavy_tag
			]

	elif current_tab == 1:
		ship_info_label.text = "STATEK: %s\nPaliwo: %.0f | Ciąg: %.0f | Ładowność: %.0ft | Kredyty: %d CR" % [
			stats["name"], stats["max_fuel"], stats["thrust_force"], cap, sim.credits
		]
		for pair in _mod_defs:
			var mod_id: String = pair[0]
			var title: String = pair[1]
			var lvl: int = sim.module_levels.get(mod_id, 1)
			var cost: int = sim.get_module_upgrade_cost(mod_id)
			var btn: Button = mod_buttons[mod_id]
			if cost < 0:
				btn.text = "%s [MAX LVL 3/3]" % title
				btn.disabled = true
			else:
				btn.text = "%s [LVL %d/3] -> ULEPSZ (%d CR)" % [title, lvl, cost]
				btn.disabled = sim.credits < cost

		var next_ship: Dictionary = sim.get_next_ship_info()
		if next_ship.is_empty():
			next_ship_label.text = "FLOTA: Posiadasz najwyższą dostępną klasę statku!"
			buy_ship_btn.text = "MAKSYMALNA KLASA STATKU"
			buy_ship_btn.disabled = true
		else:
			next_ship_label.text = "NASTĘPNA KLASA: %s\nPaliwo: %.0f | Ciąg: %.0f | Ładowność: %.0ft" % [
				next_ship["name"], next_ship["base_fuel"], next_ship["base_thrust"], next_ship["base_cargo_cap"]
			]
			var price: int = int(next_ship["price"])
			buy_ship_btn.text = "KUP %s (%d CR)" % [next_ship["name"], price]
			buy_ship_btn.disabled = sim.credits < price

	elif current_tab == 2:
		service_info_label.text = "KREDYTY: %d CR | BEZPIECZNIKI: %d | ZŁOM: %d" % [
			sim.credits, sim.spare_fuses, sim.scrap_parts
		]
		buy_fuse_btn.text = "KUP ZAPASOWY BEZPIECZNIK (%d CR)" % sim.fuse_price
		buy_fuse_btn.disabled = sim.credits < sim.fuse_price
		buy_scrap_btn.text = "KUP PACZKĘ ZŁOMU x2 (%d CR)" % sim.scrap_pack_price
		buy_scrap_btn.disabled = sim.credits < sim.scrap_pack_price

func _on_cycle_slot() -> void:
	selected_slot = (selected_slot % 3) + 1
	_play_click()
	_refresh_ui()

func _on_accept_contract(offer_idx: int) -> void:
	if not dock_node or offer_idx >= dock_node.contract_offers.size():
		return
	var o: Dictionary = dock_node.contract_offers[offer_idx]
	contract_accepted.emit(int(o["target_idx"]), float(o["mass"]), int(o["payout"]), selected_slot)
	_play_click()
	_refresh_ui()
