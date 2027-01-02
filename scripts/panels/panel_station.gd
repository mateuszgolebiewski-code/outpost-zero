extends "res://scripts/panels/panel_base.gd"

# PanelStation: Terminal Stacji (Tablica Zleceń, Giełda Surowców, Moduły & Flota, Serwis).

signal contract_accepted(target_idx: int, cargo_mass: float, payout: int, slot: int)

class PriceChartControl extends Control:
	var history: Array[int] = []
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.06, 0.10, 0.08, 1.0), true)
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.25, 0.35, 0.30, 0.8), false, 1.0)
		if history.size() < 2:
			return
		var min_v: float = float(history.min())
		var max_v: float = float(history.max())
		var span: float = maxf(max_v - min_v, 5.0)
		var pad: float = 12.0
		var w: float = size.x - pad * 2.0
		var h: float = size.y - pad * 2.0
		var pts := PackedVector2Array()
		for i in range(history.size()):
			var x: float = pad + (float(i) / float(history.size() - 1)) * w
			var norm_y: float = (float(history[i]) - min_v) / span
			var y: float = pad + (1.0 - norm_y) * h
			pts.append(Vector2(x, y))
		draw_polyline(pts, Color(0.35, 0.95, 0.55), 2.0)
		for p in pts:
			draw_circle(p, 2.5, Color(0.65, 1.0, 0.75))

var dock_node: Node
var current_tab: int = 0
var selected_slot: int = 1
var selected_comm_id: String = "H2"

var tab_btns: Array[Button] = []
var tab_containers: Array[Control] = []

# Zakładka 0: Zlecenia
var slot_btn: Button
var contract_info_label: Label
var contract_buttons: Array[Button] = []

# Zakładka 1: Giełda
var market_info_label: Label
var market_chart: PriceChartControl
var market_price_label: Label
var market_buy_btn: Button
var market_sell_btn: Button

# Zakładka 2: Moduły & Flota
var ship_info_label: Label
var mod_buttons: Dictionary = {}
var next_ship_label: Label
var buy_ship_btn: Button

# Zakładka 3: Serwis
var service_info_label: Label
var buy_fuse_btn: Button
var buy_scrap_btn: Button
var buy_ammo_btn: Button
var repair_hull_btn: Button
var refuel_25_btn: Button
var refuel_full_btn: Button

var _mod_defs: Array[Array] = [
	["fuel_tank",      "ZBIORNIK PALIWA (+30 paliwa)"],
	["reactor_core",   "RDZEŃ REAKTORA (+15% ciągu)"],
	["cooling_unit",   "CHŁODNICA (+25% chłodzenia)"],
	["cargo_bay",      "ŁADOWNIA (+6t ładowności)"],
	["radar_array",    "ANTENA RADARU (zwiększa zasięg)"],
	["mining_laser",   "LASER GÓRNICZY (+wydajność)"],
	["kinetic_turret", "DZIAŁKO KINETYCZNE (+prędkość poc.)"]
]

func _build_ui() -> void:
	_setup_frame("TERMINAL STACJI", Vector2(430, 480))

	var tab_names: Array[String] = ["ZLECENIA", "GIEŁDA", "MODUŁY", "SERWIS"]
	for i in range(tab_names.size()):
		var btn = Button.new()
		btn.text = tab_names[i]
		btn.position = Vector2(12 + i * 103, 38)
		btn.size = Vector2(97, 26)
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
		c.size = Vector2(430, 376)
		add_child(c)
		tab_containers.append(c)

	_build_contracts_tab(tab_containers[0])
	_build_market_tab(tab_containers[1])
	_build_modules_tab(tab_containers[2])
	_build_service_tab(tab_containers[3])

func _build_contracts_tab(root: Control) -> void:
	contract_info_label = Label.new()
	contract_info_label.position = Vector2(12, 4)
	contract_info_label.add_theme_font_size_override("font_size", 11)
	root.add_child(contract_info_label)

	slot_btn = Button.new()
	slot_btn.position = Vector2(12, 28)
	slot_btn.size = Vector2(302, 26)
	slot_btn.add_theme_font_size_override("font_size", 11)
	slot_btn.pressed.connect(_on_cycle_slot)
	root.add_child(slot_btn)

	var refresh_btn := Button.new()
	refresh_btn.text = "ODŚWIEŻ"
	refresh_btn.position = Vector2(320, 28)
	refresh_btn.size = Vector2(98, 26)
	refresh_btn.add_theme_font_size_override("font_size", 11)
	refresh_btn.pressed.connect(func():
		if dock_node and dock_node.has_method("refresh_contracts"):
			dock_node.refresh_contracts()
			_play_click()
			_refresh_ui()
	)
	root.add_child(refresh_btn)

	for i in range(4):
		var btn = Button.new()
		btn.position = Vector2(12, 66 + i * 56)
		btn.size = Vector2(406, 48)
		btn.add_theme_font_size_override("font_size", 11)
		var idx: int = i
		btn.pressed.connect(func(): _on_accept_contract(idx))
		root.add_child(btn)
		contract_buttons.append(btn)

func _build_market_tab(root: Control) -> void:
	market_info_label = Label.new()
	market_info_label.position = Vector2(12, 4)
	market_info_label.add_theme_font_size_override("font_size", 11)
	root.add_child(market_info_label)

	var comm_list: Array[Array] = [
		["H2", "PALIWO H2"], ["MET", "STOPY"], ["ELC", "ELEKTR."], ["PRT", "CZĘŚCI"]
	]
	for i in range(comm_list.size()):
		var btn = Button.new()
		btn.text = comm_list[i][1]
		btn.position = Vector2(12 + i * 103, 30)
		btn.size = Vector2(97, 26)
		btn.add_theme_font_size_override("font_size", 11)
		var cid: String = comm_list[i][0]
		btn.pressed.connect(func():
			selected_comm_id = cid
			_play_click()
			_refresh_ui()
		)
		root.add_child(btn)

	market_chart = PriceChartControl.new()
	market_chart.position = Vector2(12, 66)
	market_chart.size = Vector2(406, 130)
	root.add_child(market_chart)

	market_price_label = Label.new()
	market_price_label.position = Vector2(12, 206)
	market_price_label.add_theme_font_size_override("font_size", 12)
	root.add_child(market_price_label)

	market_buy_btn = Button.new()
	market_buy_btn.text = "KUP 1 szt."
	market_buy_btn.position = Vector2(12, 256)
	market_buy_btn.size = Vector2(198, 34)
	market_buy_btn.add_theme_font_size_override("font_size", 11)
	market_buy_btn.pressed.connect(_on_market_buy)
	root.add_child(market_buy_btn)

	market_sell_btn = Button.new()
	market_sell_btn.text = "SPRZEDAJ 1 szt."
	market_sell_btn.position = Vector2(220, 256)
	market_sell_btn.size = Vector2(198, 34)
	market_sell_btn.add_theme_font_size_override("font_size", 11)
	market_sell_btn.pressed.connect(_on_market_sell)
	root.add_child(market_sell_btn)

func _build_modules_tab(root: Control) -> void:
	ship_info_label = Label.new()
	ship_info_label.position = Vector2(12, 4)
	ship_info_label.add_theme_font_size_override("font_size", 11)
	root.add_child(ship_info_label)

	for i in range(_mod_defs.size()):
		var mod_id: String = _mod_defs[i][0]
		var btn = Button.new()
		btn.position = Vector2(12, 46 + i * 32)
		btn.size = Vector2(406, 28)
		btn.add_theme_font_size_override("font_size", 11)
		btn.pressed.connect(func():
			if sim and sim.upgrade_module(mod_id):
				_play_click()
				_refresh_ui()
		)
		root.add_child(btn)
		mod_buttons[mod_id] = btn

	next_ship_label = Label.new()
	next_ship_label.position = Vector2(12, 276)
	next_ship_label.add_theme_font_size_override("font_size", 11)
	root.add_child(next_ship_label)

	buy_ship_btn = Button.new()
	buy_ship_btn.position = Vector2(12, 318)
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

	repair_hull_btn = Button.new()
	repair_hull_btn.position = Vector2(12, 142)
	repair_hull_btn.size = Vector2(406, 34)
	repair_hull_btn.add_theme_font_size_override("font_size", 11)
	repair_hull_btn.pressed.connect(func():
		if sim and sim.repair_hull_full_paid():
			_play_click()
			_refresh_ui()
	)
	root.add_child(repair_hull_btn)

	buy_ammo_btn = Button.new()
	buy_ammo_btn.position = Vector2(12, 186)
	buy_ammo_btn.size = Vector2(406, 34)
	buy_ammo_btn.add_theme_font_size_override("font_size", 11)
	buy_ammo_btn.pressed.connect(func():
		if sim and sim.buy_kinetic_ammo():
			_play_click()
			_refresh_ui()
	)
	root.add_child(buy_ammo_btn)

	refuel_25_btn = Button.new()
	refuel_25_btn.position = Vector2(12, 232)
	refuel_25_btn.size = Vector2(198, 34)
	refuel_25_btn.add_theme_font_size_override("font_size", 11)
	refuel_25_btn.pressed.connect(func():
		if dock_node and dock_node.has_method("refuel_ship_paid") and dock_node.refuel_ship_paid(false):
			_play_click()
			_refresh_ui()
	)
	root.add_child(refuel_25_btn)

	refuel_full_btn = Button.new()
	refuel_full_btn.position = Vector2(220, 232)
	refuel_full_btn.size = Vector2(198, 34)
	refuel_full_btn.add_theme_font_size_override("font_size", 11)
	refuel_full_btn.pressed.connect(func():
		if dock_node and dock_node.has_method("refuel_ship_paid") and dock_node.refuel_ship_paid(true):
			_play_click()
			_refresh_ui()
	)
	root.add_child(refuel_full_btn)

func _refresh_ui() -> void:
	for i in range(tab_containers.size()):
		tab_containers[i].visible = (i == current_tab)
		tab_btns[i].modulate = Color(0.75, 1.0, 0.8) if i == current_tab else Color(0.85, 0.85, 0.85)

	if not sim:
		return

	var stats: Dictionary = sim.get_ship_stats()
	var cap: float = stats["cargo_capacity"]
	var trade_mass: float = sim.get_trade_cargo_mass()

	if current_tab == 0:
		var slot_names: Array[String] = ["", "PRZÓD (wyważony)", "TYŁ LEWO (moment CCW)", "TYŁ PRAWO (moment CW)"]
		slot_btn.text = "SLOT ZAŁADUNKU: " + slot_names[selected_slot]
		var active_cnt: int = dock_node.active_contracts.size() if (dock_node and "active_contracts" in dock_node) else 0
		var has_max: bool = active_cnt >= 4
		var contract_m: float = _get_active_contract_mass()
		var free_cap: float = maxf(0.0, cap - trade_mass - contract_m)
		var st_type: String = "HUB"
		var st_fac: String = "UN"
		if dock_node and dock_node.docked_index >= 0 and dock_node.docked_index < dock_node.map_data.stations.size():
			st_type = str(dock_node.map_data.stations[dock_node.docked_index].get("type", "HUB"))
			st_fac = str(dock_node.map_data.stations[dock_node.docked_index].get("faction", "UN"))
		var fac_r: int = sim.get_faction_rep(st_fac) if sim.has_method("get_faction_rep") else sim.reputation
		var s_mult: float = sim.get_streak_multiplier() if sim.has_method("get_streak_multiplier") else 1.0
		contract_info_label.text = "[%s|%s] ZLEC:%d/4 | WOL:%.0f/%.0ft | CR:%d | REP:%d | x%.2f" % [
			st_fac, st_type, active_cnt, free_cap, cap, sim.credits, fac_r, s_mult
		]

		var offers: Array = dock_node.contract_offers if dock_node else []
		for i in range(contract_buttons.size()):
			var btn := contract_buttons[i]
			if i >= offers.size():
				btn.visible = false
				continue
			btn.visible = true
			var o: Dictionary = offers[i]
			var too_heavy: bool = float(o["mass"]) > free_cap
			var can_take: bool = (not has_max) and (not too_heavy) and (dock_node != null and dock_node.docked_index != -1)
			btn.disabled = not can_take
			var heavy_tag: String = " [ZA CIĘŻKI!]" if too_heavy else ""
			var d_txt: String = UiTheme.format_distance(float(o["dist"]))
			var type_map := {"FREIGHT": "FRACHT", "FRAGILE": "DELIKATNY", "SALVAGE": "WRAK", "COMBAT": "BOJOWY", "CONTRABAND": "KONTRAB."}
			var t_tag: String = type_map.get(str(o.get("type", "FREIGHT")), "FRACHT")
			btn.text = "[%s] %s\nDystans: %s | Masa: %.0ft | Wypłata: +%d CR%s" % [
				t_tag, o["name"], d_txt, o["mass"], o["payout"], heavy_tag
			]

	elif current_tab == 1:
		var st_idx: int = dock_node.docked_index if dock_node else -1
		var mkt = dock_node.market_system if dock_node else null
		var st_type_m: String = "HUB"
		if st_idx >= 0 and dock_node and st_idx < dock_node.map_data.stations.size():
			st_type_m = str(dock_node.map_data.stations[st_idx].get("type", "HUB"))
		market_info_label.text = "[%s] CR: %d | REP: %d | ŁAD: %.1f/%.0ft" % [st_type_m, sim.credits, sim.reputation, trade_mass, cap]
		if st_idx >= 0 and mkt:
			var hist: Array[int] = mkt.get_history(st_idx, selected_comm_id)
			market_chart.history = hist
			market_chart.queue_redraw()
			var buy_p: int = mkt.get_buy_price(st_idx, selected_comm_id, sim)
			var sell_p: int = mkt.get_sell_price(st_idx, selected_comm_id, sim)
			var owned: int = int(sim.trade_cargo.get(selected_comm_id, 0))
			var unit_m: float = float(sim.trade_unit_masses.get(selected_comm_id, 1.0))
			market_price_label.text = "%s | KUP: %d CR | SPRZED: %d CR | POSIADASZ: %d" % [
				selected_comm_id, buy_p, sell_p, owned
			]
			var contract_m: float = _get_active_contract_mass()
			market_buy_btn.disabled = (sim.credits < buy_p) or (contract_m + trade_mass + unit_m > cap)
			market_sell_btn.disabled = owned <= 0

	elif current_tab == 2:
		var rk_m: Dictionary = sim.get_pilot_rank() if sim.has_method("get_pilot_rank") else {"title": "Kurier", "is_max": true}
		var rk_str: String = str(rk_m["title"])
		if not bool(rk_m.get("is_max", true)):
			rk_str += " (-> %s: %d zl, %d REP)" % [rk_m["next_title"], int(rk_m["missing_deliveries"]), int(rk_m["missing_rep"])]
		ship_info_label.text = "STATEK: %s | RANGA: %s\nPaliwo: %.0f | Ciąg: %.0f | Ład.: %.0ft | CR: %d" % [
			stats["name"], rk_str, stats["max_fuel"], stats["thrust_force"], cap, sim.credits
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
			var price: int = int(next_ship["price"])
			var miss_cr: int = maxi(0, price - sim.credits)
			var miss_txt: String = ("Brakuje: %d CR" % miss_cr) if miss_cr > 0 else "GOTOWY DO ZAKUPU!"
			next_ship_label.text = "NASTĘPNA KLASA: %s (%s)\nPaliwo: %.0f | Ciąg: %.0f | Ładowność: %.0ft" % [
				next_ship["name"], miss_txt, next_ship["base_fuel"], next_ship["base_thrust"], next_ship["base_cargo_cap"]
			]
			buy_ship_btn.text = "KUP %s (%d CR)" % [next_ship["name"], price]
			buy_ship_btn.disabled = sim.credits < price

	elif current_tab == 3:
		service_info_label.text = "CR: %d | KADŁUB: %.0f/%.0f | BEZP: %d | ZŁOM: %d | AMMO: %d/%d" % [
			sim.credits, sim.hull_hp, sim.hull_max_hp, sim.spare_fuses, sim.scrap_parts, sim.kinetic_ammo, sim.max_kinetic_ammo
		]
		buy_fuse_btn.text = "KUP ZAPASOWY BEZPIECZNIK (%d CR)" % sim.fuse_price
		buy_fuse_btn.disabled = sim.credits < sim.fuse_price
		buy_scrap_btn.text = "KUP PACZKĘ ZŁOMU x2 (%d CR)" % sim.scrap_pack_price
		buy_scrap_btn.disabled = sim.credits < sim.scrap_pack_price
		repair_hull_btn.text = "NAPRAW KADŁUB DO 100%% (80 CR)"
		repair_hull_btn.disabled = (sim.hull_hp >= sim.hull_max_hp) or (sim.credits < 80)
		if buy_ammo_btn:
			buy_ammo_btn.text = "KUP AMUNICJĘ KINETYCZNĄ +16 (%d CR)" % sim.ammo_pack_price
			buy_ammo_btn.disabled = (sim.credits < sim.ammo_pack_price) or (sim.kinetic_ammo >= sim.max_kinetic_ammo)
		if refuel_25_btn and refuel_full_btn and dock_node and dock_node.has_method("get_refuel_cost"):
			var c25: int = dock_node.get_refuel_cost(false)
			var cfull: int = dock_node.get_refuel_cost(true)
			var s_ref = dock_node._find_ship()
			var pct_f: int = int(roundf((s_ref.fuel / maxf(1.0, s_ref.max_fuel)) * 100.0)) if s_ref else 100
			if cfull <= 0:
				refuel_25_btn.text = "BAKI PEŁNE (100%)"
				refuel_full_btn.text = "BAKI PEŁNE (100%)"
				refuel_25_btn.disabled = true
				refuel_full_btn.disabled = true
			else:
				refuel_25_btn.text = "TANKUJ +25%% (%d CR)" % c25
				refuel_full_btn.text = "DO 100%% [%d%%] (%d CR)" % [pct_f, cfull]
				refuel_25_btn.disabled = sim.credits < c25
				refuel_full_btn.disabled = sim.credits < cfull

func _get_active_contract_mass() -> float:
	if dock_node:
		var s = dock_node._find_ship()
		if s and "cargo_slot" in s and s.cargo_slot > 0 and "cargo_mass" in s:
			return float(s.cargo_mass)
	return 0.0

func _on_market_buy() -> void:
	if not dock_node or not dock_node.market_system or dock_node.docked_index < 0:
		return
	if dock_node.market_system.buy_unit(dock_node.docked_index, selected_comm_id, sim, _get_active_contract_mass()):
		_play_click()
		_refresh_ui()

func _on_market_sell() -> void:
	if not dock_node or not dock_node.market_system or dock_node.docked_index < 0:
		return
	if dock_node.market_system.sell_unit(dock_node.docked_index, selected_comm_id, sim):
		_play_click()
		_refresh_ui()

func _on_cycle_slot() -> void:
	selected_slot = (selected_slot % 3) + 1
	_play_click()
	_refresh_ui()

func _on_accept_contract(offer_idx: int) -> void:
	if not dock_node or offer_idx >= dock_node.contract_offers.size():
		return
	var o: Dictionary = dock_node.contract_offers[offer_idx]
	if dock_node.has_method("accept_contract_offer"):
		dock_node.accept_contract_offer(o, selected_slot)
	else:
		contract_accepted.emit(int(o["target_idx"]), float(o["mass"]), int(o["payout"]), selected_slot)
	_play_click()
	_refresh_ui()
