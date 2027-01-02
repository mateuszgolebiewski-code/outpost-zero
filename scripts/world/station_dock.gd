extends Node2D

# StationDock: Dokowanie, tablica kontraktów, serwis statku, terminal stacji i koordynacja modułów świata.

const MapDataScript = preload("res://scripts/world/map_data.gd")
const MapEditorScript = preload("res://scripts/world/map_editor.gd")
const WorldRendererScript = preload("res://scripts/world/world_renderer.gd")
const NpcTrafficScript = preload("res://scripts/world/npc_traffic.gd")
const MarketSystemScript = preload("res://scripts/world/market_system.gd")
const CombatSystemScript = preload("res://scripts/world/combat_system.gd")
const PanelStationScene = preload("res://scenes/panels/panel_station.tscn")
const UiTheme = preload("res://scripts/ui/ui_theme.gd")

@export var dock_radius: float = 160.0
@export var safe_dock_speed: float = 40.0
@export var hard_impact_speed: float = 95.0
@export var contract_payout: int = 500

var map_data
var map_editor: Node2D
var world_renderer: Node2D
var npc_traffic: Node
var market_system: Node
var combat_system: Node

var sim: Node
var ship: RigidBody2D
var docked_index: int = -1
var active_contracts: Array[Dictionary] = []
var tracked_contract_idx: int = 0
var _next_contract_uid: int = 1
var active_target_index: int = -1
var active_contract_type: String = "FREIGHT"
var active_target_pos: Vector2 = Vector2.ZERO
var active_approx_pos: Vector2 = Vector2.ZERO
var active_approx_radius: float = 5500.0
var active_origin_index: int = 0
var active_salvage_collected: bool = false
var salvage_scan_progress: float = 0.0
var fragile_integrity: float = 100.0
var active_contract_payout: int = 500
var contract_offers: Array[Dictionary] = []

var credits: int = 0
var deliveries: int = 0
var hard_impact_cooldown: float = 0.0
var pulse_time: float = 0.0
var _contracts_refresh_timer: float = 180.0

var ui_layer: CanvasLayer
var status_panel: Panel
var status_label: Label
var dock_btn: Button
var terminal_btn: Button
var station_panel: Panel

var _last_zone_idx: int = -1

func _ready() -> void:
	position = Vector2.ZERO
	RenderingServer.set_default_clear_color(Color(0.015, 0.018, 0.025))
	sim = get_node_or_null("/root/ShipSimulation")

	map_data = MapDataScript.new()
	map_data.load_from_json()
	map_data.generate_mining_fields()

	var save_mgr = get_node_or_null("/root/SaveManager")
	var npc_target: int = save_mgr.npc_count if save_mgr else 8

	npc_traffic = NpcTrafficScript.new()
	npc_traffic.name = "NpcTraffic"
	npc_traffic.initialize(map_data, npc_target)
	add_child(npc_traffic)

	market_system = MarketSystemScript.new()
	market_system.name = "MarketSystem"
	market_system.initialize(map_data.stations.size(), map_data.stations)
	add_child(market_system)

	combat_system = CombatSystemScript.new()
	combat_system.name = "CombatSystem"
	add_child(combat_system)

	world_renderer = WorldRendererScript.new()
	world_renderer.map_data = map_data
	world_renderer.dock_node = self
	world_renderer.npc_traffic = npc_traffic
	world_renderer.combat_system = combat_system
	add_child(world_renderer)

	map_editor = MapEditorScript.new()
	map_editor.map_data = map_data
	map_editor.map_changed.connect(_on_editor_map_changed)
	map_editor.remove_requested.connect(_on_editor_remove_requested)
	add_child(map_editor)

	_build_hud()
	world_renderer.queue_redraw()
	call_deferred("_handle_startup_flags")

func _handle_startup_flags() -> void:
	var save_mgr = get_node_or_null("/root/SaveManager")
	if not save_mgr:
		return
	var s = _find_ship()
	if save_mgr.start_in_editor:
		save_mgr.start_in_editor = false
		map_editor.set_editor_mode(true)
		if s and "cam" in s and s.cam:
			s.cam.target_zoom = 0.04
	elif save_mgr.pending_load:
		save_mgr.pending_load = false
		save_mgr.load_game(s, self, sim)

func _build_hud() -> void:
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)

	status_panel = Panel.new()
	status_panel.position = Vector2(12, 254)
	status_panel.size = Vector2(380, 72)
	UiTheme.apply_panel_style(status_panel)
	ui_layer.add_child(status_panel)

	status_label = Label.new()
	status_label.position = Vector2(10, 8)
	status_label.size = Vector2(360, 56)
	status_label.clip_text = true
	status_label.add_theme_font_size_override("font_size", 11)
	status_label.text = ""
	status_panel.add_child(status_label)

	dock_btn = Button.new()
	dock_btn.text = "ZADOKUJ"
	dock_btn.position = Vector2(10, 66)
	dock_btn.size = Vector2(106, 24)
	dock_btn.add_theme_font_size_override("font_size", 10)
	dock_btn.visible = false
	UiTheme.apply_button_style(dock_btn)
	dock_btn.pressed.connect(_on_dock_btn_pressed)
	status_panel.add_child(dock_btn)

	terminal_btn = Button.new()
	terminal_btn.text = "[B] TERMINAL STACJI"
	terminal_btn.position = Vector2(122, 66)
	terminal_btn.size = Vector2(248, 24)
	terminal_btn.add_theme_font_size_override("font_size", 10)
	terminal_btn.visible = false
	UiTheme.apply_button_style(terminal_btn)
	terminal_btn.pressed.connect(_toggle_station_terminal)
	status_panel.add_child(terminal_btn)

	station_panel = PanelStationScene.instantiate()
	station_panel.dock_node = self
	station_panel.position = Vector2(404, 16)
	station_panel.visible = false
	station_panel.contract_accepted.connect(_on_contract_accepted)
	ui_layer.add_child(station_panel)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_B and docked_index != -1 and not map_editor.editor_mode:
			_toggle_station_terminal()

func _toggle_station_terminal() -> void:
	if not station_panel:
		return
	station_panel.visible = not station_panel.visible
	if station_panel.visible:
		station_panel.move_to_front()

func _on_editor_map_changed() -> void:
	if market_system and map_data:
		market_system.initialize(map_data.stations.size(), map_data.stations)
	for i in range(active_contracts.size() - 1, -1, -1):
		var t_idx: int = int(active_contracts[i].get("target_idx", -1))
		if t_idx >= map_data.stations.size():
			active_contracts.remove_at(i)
	_sync_tracked_fields()
	world_renderer.queue_redraw()

func _on_editor_remove_requested(world_pos: Vector2) -> void:
	active_target_index = map_data.remove_object_near(world_pos, active_target_index)
	_on_editor_map_changed()

func _find_ship() -> RigidBody2D:
	if ship and is_instance_valid(ship):
		return ship
	var parent = get_parent()
	if not parent:
		return null
	for child in parent.get_children():
		if child is RigidBody2D:
			ship = child
			return ship
	return null

func get_camera_zoom() -> float:
	var s = _find_ship()
	if s and s.has_method("get_camera_zoom"):
		return max(s.get_camera_zoom(), 0.0022)
	return 0.35

func get_gravity_at(world_pos: Vector2) -> Dictionary:
	return map_data.compute_gravity_at(world_pos)

func step_world_warp(extra_dt: float) -> void:
	if npc_traffic and npc_traffic.has_method("step_traffic"):
		npc_traffic.step_traffic(extra_dt)
	if market_system:
		market_system._tick_timer += extra_dt
		if market_system._tick_timer >= 20.0:
			market_system._tick_timer = 0.0
			market_system.step_market()
	if combat_system and not map_editor.editor_mode and extra_dt > 0.0:
		var s = _find_ship()
		var steps: int = clampi(int(ceil(extra_dt / 0.05)), 1, 16)
		var sub_dt: float = extra_dt / float(steps)
		for _i in range(steps):
			combat_system.step_combat(sub_dt, s, sim, self)

func _physics_process(delta: float) -> void:
	var s = _find_ship()
	var world_dt: float = delta * (s.warp_factor if (s and "warp_factor" in s) else 1.0)
	pulse_time += delta
	if hard_impact_cooldown > 0.0:
		hard_impact_cooldown = max(0.0, hard_impact_cooldown - delta)
	_contracts_refresh_timer -= world_dt
	if _contracts_refresh_timer <= 0.0:
		_contracts_refresh_timer = 180.0
		if docked_index != -1:
			_generate_contract_offers(docked_index)

	if not s:
		status_label.text = "SIEĆ STACJI: Brak wykrytego statku!"
		return

	if map_data.stations.is_empty():
		status_label.text = "BRAK STACJI NA MAPIE [F2 -> Dodaj stację]"
		world_renderer.queue_redraw()
		return

	var speed = s.linear_velocity.length()
	var current_zone: int = -1
	var nearest_idx: int = 0
	var nearest_dist: float = INF

	for i in range(map_data.stations.size()):
		var d = s.global_position.distance_to(map_data.stations[i]["pos"])
		if d < nearest_dist:
			nearest_dist = d
			nearest_idx = i
		if d <= dock_radius:
			current_zone = i

	if nearest_dist < 1400.0 and "time_scale_idx" in s and s.time_scale_idx >= 3:
		s._set_time_warp_idx(0)

	_last_zone_idx = current_zone
	if docked_index != -1:
		if current_zone != docked_index or map_editor.editor_mode:
			_undock_ship()
		else:
			_service_ship(s, delta)
	elif current_zone != -1 and not map_editor.editor_mode:
		if speed >= hard_impact_speed and hard_impact_cooldown <= 0.0:
			_on_hard_impact()

	for c in active_contracts:
		if str(c.get("type", "")) == "SALVAGE" and not bool(c.get("salvage_collected", false)):
			var t_pos: Vector2 = c.get("target_pos", Vector2.ZERO)
			if s.global_position.distance_to(t_pos) <= 450.0:
				var sc: float = minf(1.0, float(c.get("salvage_scan", 0.0)) + world_dt * 0.45)
				c["salvage_scan"] = sc
				if sc >= 1.0:
					c["salvage_collected"] = true
					c["target_idx"] = int(c.get("origin_idx", 0))
					if sim:
						sim.scrap_parts += 1
						sim.log_event("CONTRACT", "Odzyskano czarną skrzynkę (+1 złom)! Wróć na stację.")
					if "hud" in s and s.hud and s.hud.has_method("show_alert"):
						s.hud.show_alert("ODZYSKANO CZARNĄ SKRZYNKĘ (+1 ZŁOM)! WRÓĆ NA STACJĘ!", 5.0)
			else:
				c["salvage_scan"] = maxf(0.0, float(c.get("salvage_scan", 0.0)) - delta * 0.2)

	if combat_system and not map_editor.editor_mode:
		combat_system.step_combat(delta, s, sim, self)
		for c in active_contracts:
			if str(c.get("type", "")) == "COMBAT":
				var uid: int = int(c.get("uid", -1))
				for e in combat_system.enemies:
					if int(e.get("contract_uid", -2)) == uid or (uid == -1 and bool(e.get("is_bounty", false))):
						c["target_pos"] = e["pos"]
						break

	_sync_tracked_fields()
	_update_status(s, current_zone, nearest_idx, nearest_dist, speed)
	world_renderer.queue_redraw()

func _on_dock_btn_pressed() -> void:
	var s = _find_ship()
	if not s:
		return
	if docked_index != -1:
		_undock_ship()
	elif _last_zone_idx != -1 and s.linear_velocity.length() <= safe_dock_speed:
		_on_dock_established(s, _last_zone_idx)

func _undock_ship() -> void:
	docked_index = -1
	if station_panel:
		station_panel.visible = false

func _on_dock_established(s: RigidBody2D, station_idx: int) -> void:
	docked_index = station_idx
	s.linear_velocity = Vector2.ZERO
	s.angular_velocity = 0.0
	if sim and station_idx >= 0 and station_idx < map_data.stations.size():
		sim.log_event("SYSTEM", "Zadokowano: %s" % map_data.stations[station_idx]["name"])
	var audio_mgr = get_node_or_null("/root/AudioManager")
	if audio_mgr:
		audio_mgr.play_sfx("dock_clamp", 0.7)

	var completed_any: bool = false
	for i in range(active_contracts.size() - 1, -1, -1):
		var c: Dictionary = active_contracts[i]
		var c_type: String = str(c.get("type", "FREIGHT"))
		var tgt_idx: int = int(c.get("target_idx", -1))
		if tgt_idx == station_idx and (c_type in ["FREIGHT", "FRAGILE"] or (c_type == "SALVAGE" and bool(c.get("salvage_collected", false)))):
			var base_pay: int = int(c.get("payout", 500))
			var final_pay: int = base_pay
			var rep_gain: int = 5
			if c_type == "FRAGILE":
				var integ: float = float(c.get("fragile_integrity", 100.0))
				final_pay = int(roundf(float(base_pay) * (integ / 100.0)))
				rep_gain = 8 if integ >= 80.0 else 2
			elif c_type == "SALVAGE":
				rep_gain = 9
			if sim:
				var st_fac: String = str(map_data.stations[station_idx].get("faction", "UN"))
				sim.add_credits(final_pay)
				if sim.has_method("add_faction_rep"):
					sim.add_faction_rep(st_fac, rep_gain)
				else:
					sim.add_reputation(rep_gain)
				sim.log_event("CONTRACT", "Ukończono [%s]: +%d CR, +%d REP (%s)" % [str(c.get("name", "")), final_pay, rep_gain, st_fac])
			else:
				credits += final_pay
			deliveries += 1
			active_contracts.remove_at(i)
			completed_any = true
			if "hud" in s and s.hud and s.hud.has_method("show_alert"):
				s.hud.show_alert("ZLECENIE UKOŃCZONE! +%d CR | +%d REPUTACJI" % [final_pay, rep_gain], 4.5)

	if completed_any:
		tracked_contract_idx = clampi(tracked_contract_idx, 0, maxi(0, active_contracts.size() - 1))
		_sync_tracked_fields()
		if s.has_method("set_cargo_slot"):
			var rem_m: float = get_total_contract_cargo_mass()
			s.set_cargo_slot(s.cargo_slot if rem_m > 0.0 else 0, rem_m)

	if market_system:
		market_system.step_market()
	_generate_contract_offers(station_idx)

func refresh_contracts() -> void:
	if docked_index != -1:
		_contracts_refresh_timer = 180.0
		_generate_contract_offers(docked_index)

func _generate_contract_offers(origin_idx: int) -> void:
	contract_offers.clear()
	if map_data.stations.size() < 2:
		return

	var origin_pos: Vector2 = map_data.stations[origin_idx]["pos"]
	var candidates: Array[Dictionary] = []
	for i in range(map_data.stations.size()):
		if i == origin_idx:
			continue
		var dist: float = origin_pos.distance_to(map_data.stations[i]["pos"])
		candidates.append({"idx": i, "name": map_data.stations[i]["name"], "dist": dist})

	candidates.shuffle()
	var rep_bonus_mult: float = 1.0 + (clampf(float(sim.reputation), -100.0, 100.0) / 100.0) * 0.15 if sim else 1.0
	var count: int = mini(4, candidates.size())
	for i in range(count):
		var c: Dictionary = candidates[i]
		var dist: float = c["dist"]
		var c_type: String = "FREIGHT"
		if i == 1:
			c_type = "FRAGILE"
		elif i == 2:
			c_type = "SALVAGE"
		elif i == 3:
			c_type = "COMBAT"

		var mass_t: float = clampf(roundf(4.0 + dist / 18000.0 + randf_range(0.0, 12.0)), 4.0, 32.0)
		var base_pay: float = 220.0 + (dist / 1000.0) * 6.5 + mass_t * 22.0
		var target_pos: Vector2 = map_data.stations[c["idx"]]["pos"]
		var label_name: String = c["name"]

		if c_type == "FRAGILE":
			base_pay *= 1.40
		elif c_type == "SALVAGE":
			mass_t = 2.0
			var ang: float = randf_range(0.0, TAU)
			var r_dist: float = randf_range(12000.0, 26000.0)
			target_pos = origin_pos + Vector2.RIGHT.rotated(ang) * r_dist
			dist = r_dist
			base_pay = 360.0 + (dist / 1000.0) * 14.0
			label_name = "WRAK / CZARNA SKRZYNKA"
		elif c_type == "COMBAT":
			mass_t = 0.0
			var ang_c: float = randf_range(0.0, TAU)
			var c_dist: float = randf_range(18000.0, 34000.0)
			target_pos = origin_pos + Vector2.RIGHT.rotated(ang_c) * c_dist
			dist = c_dist
			var cls_idx: int = randi() % 3
			var cls_names := ["SCOUT-DRONE [NISKI]", "PIRAT-RAIDER [ŚREDNI]", "CORVETTE-MK2 [WYSOKI]"]
			var cls_mults := [0.9, 1.4, 2.1]
			base_pay = (450.0 + (dist / 1000.0) * 14.0) * cls_mults[cls_idx]
			label_name = cls_names[cls_idx]

		var payout: int = int(roundf(base_pay * rep_bonus_mult))
		contract_offers.append({
			"type": c_type,
			"target_idx": c["idx"],
			"target_pos": target_pos,
			"origin_idx": origin_idx,
			"name": label_name,
			"dist": dist,
			"mass": mass_t,
			"payout": payout,
			"enemy_class": 1 if c_type != "COMBAT" else (0 if "SCOUT" in label_name else (2 if "CORVETTE" in label_name else 1))
		})

func get_total_contract_cargo_mass() -> float:
	var tot: float = 0.0
	for c in active_contracts:
		tot += float(c.get("mass", 0.0))
	return tot

func _sync_tracked_fields() -> void:
	if active_contracts.is_empty():
		active_target_index = -1
		active_contract_type = "FREIGHT"
		active_target_pos = Vector2.ZERO
		active_approx_pos = Vector2.ZERO
		active_salvage_collected = false
		salvage_scan_progress = 0.0
		fragile_integrity = 100.0
		active_contract_payout = 0
		return
	tracked_contract_idx = clampi(tracked_contract_idx, 0, active_contracts.size() - 1)
	var c: Dictionary = active_contracts[tracked_contract_idx]
	active_contract_type = str(c.get("type", "FREIGHT"))
	active_target_index = int(c.get("target_idx", -1))
	active_target_pos = c.get("target_pos", Vector2.ZERO)
	active_approx_pos = c.get("approx_pos", active_target_pos)
	active_origin_index = int(c.get("origin_idx", 0))
	active_salvage_collected = bool(c.get("salvage_collected", false))
	salvage_scan_progress = float(c.get("salvage_scan", 0.0))
	fragile_integrity = float(c.get("fragile_integrity", 100.0))
	active_contract_payout = int(c.get("payout", 500))

func abandon_contract(idx: int) -> void:
	if idx < 0 or idx >= active_contracts.size():
		return
	var c: Dictionary = active_contracts[idx]
	var uid: int = int(c.get("uid", -1))
	if str(c.get("type", "")) == "COMBAT" and combat_system:
		for j in range(combat_system.enemies.size() - 1, -1, -1):
			if int(combat_system.enemies[j].get("contract_uid", -2)) == uid:
				combat_system.enemies.remove_at(j)
	active_contracts.remove_at(idx)
	if sim:
		sim.add_reputation(-5)
		sim.log_event("CONTRACT", "Porzucono zlecenie: %s (-5 REP)" % str(c.get("name", "")))
	tracked_contract_idx = clampi(tracked_contract_idx, 0, maxi(0, active_contracts.size() - 1))
	_sync_tracked_fields()
	var s = _find_ship()
	if s and s.has_method("set_cargo_slot"):
		var rem_m: float = get_total_contract_cargo_mass()
		s.set_cargo_slot(s.cargo_slot if rem_m > 0.0 else 0, rem_m)

func accept_contract_offer(o: Dictionary, slot: int) -> void:
	var s = _find_ship()
	if not s or active_contracts.size() >= 4:
		return
	var c_type: String = str(o.get("type", "FREIGHT"))
	var t_pos: Vector2 = o.get("target_pos", Vector2.ZERO)
	var approx_p: Vector2 = t_pos + Vector2.RIGHT.rotated(randf_range(0.0, TAU)) * randf_range(1600.0, 3800.0)
	var uid: int = _next_contract_uid
	_next_contract_uid += 1
	var entry := {
		"uid": uid,
		"type": c_type,
		"target_idx": -2 if c_type == "COMBAT" else int(o["target_idx"]),
		"target_pos": t_pos,
		"approx_pos": approx_p,
		"origin_idx": int(o.get("origin_idx", 0)),
		"name": str(o.get("name", "CEL")),
		"mass": float(o.get("mass", 0.0)),
		"payout": int(o["payout"]),
		"salvage_collected": false,
		"salvage_scan": 0.0,
		"fragile_integrity": 100.0
	}
	active_contracts.append(entry)
	tracked_contract_idx = active_contracts.size() - 1
	if c_type == "COMBAT":
		var combat = get_tree().root.find_child("CombatSystem", true, false)
		if combat and combat.has_method("spawn_bounty_enemy"):
			combat.spawn_bounty_enemy(t_pos, int(o["payout"]), int(o.get("enemy_class", 1)), uid)
	if sim:
		sim.log_event("CONTRACT", "Przyjęto [%s]: %s (+%d CR)" % [c_type, entry["name"], entry["payout"]])
	_sync_tracked_fields()
	if s.has_method("set_cargo_slot"):
		var tot_m: float = get_total_contract_cargo_mass()
		s.set_cargo_slot(slot if tot_m > 0.0 else 0, tot_m)

func _on_contract_accepted(target_idx: int, cargo_mass_t: float, payout: int, slot: int) -> void:
	var s = _find_ship()
	if not s:
		return
	active_contract_type = "FREIGHT"
	active_target_index = target_idx
	active_contract_payout = payout
	if s.has_method("set_cargo_slot"):
		s.set_cargo_slot(slot, cargo_mass_t)

func _service_ship(s: RigidBody2D, delta: float) -> void:
	# Paliwo na stacjach nie jest już tankowane automatycznie — wyłącznie płatnie w Terminalu [B] -> SERWIS.
	if "engine_temp" in s:
		s.engine_temp = max(22.0, s.engine_temp - 40.0 * delta)
	if "overheat_triggered" in s and s.engine_temp < 75.0:
		s.overheat_triggered = false

func get_fuel_unit_price(station_idx: int) -> float:
	var h2_p: float = 40.0
	if market_system and station_idx >= 0:
		h2_p = float(market_system.get_buy_price(station_idx, "H2", sim))
	return clampf(h2_p / 20.0, 1.0, 4.5)

func get_refuel_cost(full: bool = true) -> int:
	var s = _find_ship()
	if not s or docked_index < 0:
		return 0
	var missing: float = maxf(0.0, s.max_fuel - s.fuel)
	if missing <= 0.1:
		return 0
	var amount: float = missing if full else minf(missing, s.max_fuel * 0.25)
	return maxi(1, int(roundf(amount * get_fuel_unit_price(docked_index))))

func refuel_ship_paid(full: bool = true) -> bool:
	var s = _find_ship()
	if not s or not sim or docked_index < 0:
		return false
	var missing: float = maxf(0.0, s.max_fuel - s.fuel)
	if missing <= 0.1:
		return false
	var cost: int = get_refuel_cost(full)
	if sim.credits < cost:
		return false
	var amount: float = missing if full else minf(missing, s.max_fuel * 0.25)
	sim.credits -= cost
	s.fuel = minf(s.max_fuel, s.fuel + amount)
	sim.log_event("TRADE", "Zatankowano +%.1f paliwa (-%d CR)" % [amount, cost])
	return true

func _on_hard_impact() -> void:
	hard_impact_cooldown = 2.0
	if sim:
		sim.blow_fuse("fuse_01")
		sim.apply_hull_damage(18.0)
	for c in active_contracts:
		if str(c.get("type", "")) == "FRAGILE":
			c["fragile_integrity"] = maxf(0.0, float(c.get("fragile_integrity", 100.0)) - 35.0)
	_sync_tracked_fields()
	if active_contract_type == "FRAGILE" and active_target_index != -1:
		var s = _find_ship()
		if s and "hud" in s and s.hud and s.hud.has_method("show_alert"):
			s.hud.show_alert("USZKODZONO DELIKATNY ŁADUNEK! STAN: %d%%" % int(fragile_integrity), 4.5)
	if sim:
		sim.log_event("FAULT", "Twarde uderzenie na stacji (-18 HP, spalony bezpiecznik)")

func _fmt_dist(d_m: float) -> String:
	return UiTheme.format_distance(d_m)

func _update_status(s: RigidBody2D, current_zone: int, nearest_idx: int, nearest_dist: float, speed: float) -> void:
	var current_credits: int = sim.credits if sim else credits
	var spare_fuses: int = sim.spare_fuses if sim else 0
	var scrap_parts: int = sim.scrap_parts if sim else 0

	var is_docked: bool = (docked_index != -1 and not map_editor.editor_mode)
	var can_dock: bool = (current_zone != -1 and speed <= safe_dock_speed and not map_editor.editor_mode)
	var show_row: bool = is_docked or can_dock

	if status_panel:
		status_panel.size.y = 98 if show_row else 66
	if dock_btn:
		dock_btn.visible = show_row
		dock_btn.text = "ODDOKUJ" if is_docked else "ZADOKUJ"
	if terminal_btn:
		terminal_btn.visible = is_docked

	var contract_line = ""
	var r_range: float = sim.get_radar_range() if (sim and sim.has_method("get_radar_range")) else 0.0
	var prefix_cnt: String = ("[%d/4] " % active_contracts.size()) if active_contracts.size() > 1 else ""
	if active_contract_type == "COMBAT" and active_target_index == -2:
		var in_rdr: bool = r_range > 0.0 and s.global_position.distance_to(active_target_pos) <= r_range
		if in_rdr:
			var c_dist = s.global_position.distance_to(active_target_pos)
			contract_line = "%sBOJOWY: Cel na radarze | DYST: %s (+%d CR)" % [prefix_cnt, _fmt_dist(c_dist), active_contract_payout]
		else:
			var a_dist = s.global_position.distance_to(active_approx_pos)
			contract_line = "%sBOJOWY: Strefa poszukiwań | DYST: ~%s (+%d CR)" % [prefix_cnt, _fmt_dist(a_dist), active_contract_payout]
	elif active_contract_type == "SALVAGE" and not active_salvage_collected and active_target_index != -1:
		var in_rdr_s: bool = r_range > 0.0 and s.global_position.distance_to(active_target_pos) <= r_range
		if in_rdr_s:
			var s_dist = s.global_position.distance_to(active_target_pos)
			contract_line = "%sRATOWNICTWO: Wrak | DYST: %s | SKAN: %d%%" % [prefix_cnt, _fmt_dist(s_dist), int(salvage_scan_progress * 100.0)]
		else:
			var as_dist = s.global_position.distance_to(active_approx_pos)
			contract_line = "%sRATOWNICTWO: Strefa wraku | DYST: ~%s" % [prefix_cnt, _fmt_dist(as_dist)]
	elif active_target_index == -1 or active_target_index >= map_data.stations.size():
		contract_line = "ZLECENIE: Brak — zadokuj i otwórz [B] Terminal Stacji"
	else:
		var tgt_pos: Vector2 = map_data.stations[active_target_index]["pos"]
		var tgt_dist = s.global_position.distance_to(tgt_pos)
		var tag: String = " [DELIKATNY %d%%]" % int(fragile_integrity) if active_contract_type == "FRAGILE" else ""
		contract_line = "%sCEL: %s%s | DYST: %s (+%d CR)" % [prefix_cnt, map_data.stations[active_target_index]["name"], tag, _fmt_dist(tgt_dist), active_contract_payout]

	var dock_line = ""
	if map_editor.editor_mode:
		dock_line = "TRYB EDYTORA AKTYWNY [F2 aby wrócić do gry]"
	elif is_docked and docked_index < map_data.stations.size():
		dock_line = "DOCK: %s ([B] TERMINAL / SERWIS)" % map_data.stations[docked_index]["name"]
	elif current_zone != -1 and speed <= safe_dock_speed:
		dock_line = "DOCK: W strefie %s — kliknij ZADOKUJ" % map_data.stations[current_zone]["name"]
	elif current_zone != -1 and speed > safe_dock_speed:
		dock_line = "DOCK: ZA SZYBKO! ZWOLNIJ PONIŻEJ %.0f (TERAZ: %.0f)" % [safe_dock_speed, speed]
	else:
		dock_line = "DOCK: Najbliższa %s (DYST: %s)" % [map_data.stations[nearest_idx]["name"], _fmt_dist(nearest_dist)]

	status_label.text = (
		"KONTRAKTY: %d | CR: %d | BEZP: %d | ZŁOM: %d | [F2] Edytor\n" % [deliveries, current_credits, spare_fuses, scrap_parts]
		+ contract_line + "\n"
		+ dock_line
	)
