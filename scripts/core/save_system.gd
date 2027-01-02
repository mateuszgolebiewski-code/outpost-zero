extends Node

# SaveManager: Zapis i wczytanie stanu gry (user://savegame.json), flagi startowe menu i reset Nowej Gry.

const SAVE_PATH: String = "user://savegame.json"
const OPTIONS_PATH: String = "user://options.json"

var pending_load: bool = false
var start_in_editor: bool = false

var npc_count: int = 8
var fault_frequency: float = 0.40
var audio_volume: float = 0.70

func _ready() -> void:
	load_options()

func save_options() -> bool:
	var f = FileAccess.open(OPTIONS_PATH, FileAccess.WRITE)
	if not f:
		return false
	f.store_string(JSON.stringify({
		"npc_count": npc_count,
		"fault_frequency": fault_frequency,
		"audio_volume": audio_volume
	}, "\t"))
	f.close()
	return true

func load_options() -> void:
	if not FileAccess.file_exists(OPTIONS_PATH):
		return
	var f = FileAccess.open(OPTIONS_PATH, FileAccess.READ)
	if not f:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	npc_count = clampi(int(parsed.get("npc_count", 8)), 0, 20)
	audio_volume = clampf(float(parsed.get("audio_volume", 0.70)), 0.0, 1.0)
	if parsed.has("fault_frequency"):
		fault_frequency = clampf(float(parsed.get("fault_frequency", 0.40)), 0.0, 1.0)
	elif parsed.has("random_faults_enabled"):
		fault_frequency = 1.0 if bool(parsed["random_faults_enabled"]) else 0.0

func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(SAVE_PATH)

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func reset_new_game(sim: Node) -> void:
	if not sim:
		return
	sim.credits = 0
	sim.reputation = 0
	sim.delivery_streak = 0
	sim.total_deliveries = 0
	sim.unlocked_achievements.clear()
	sim.soft_dock_count = 0
	sim.total_mined_tons = 0.0
	sim.hit_zero_fuel_no_sos = false
	sim.jupiter_angle_accum = 0.0
	sim._last_jupiter_angle = 999.0
	sim.faction_rep = {"UN": 0, "MCR": 0, "OPA": 0}
	sim.hull_hp = 100.0
	sim.hull_max_hp = 100.0
	sim.spare_fuses = 2
	sim.improvised_fuses = 0
	sim.spare_jumpers = 1
	sim.seal_patches = 1
	sim.scrap_parts = 3
	sim.kinetic_ammo = 24
	sim.ship_tier = 0
	sim.module_levels = {
		"fuel_tank": 1,
		"reactor_core": 1,
		"cooling_unit": 1,
		"cargo_bay": 1,
		"radar_array": 1,
		"mining_laser": 1,
		"kinetic_turret": 1
	}
	sim.trade_cargo = {"H2": 0, "MET": 0, "ELC": 0, "PRT": 0}
	sim.automation_rules.clear()
	sim.last_automation_msg = "Brak aktywnych alarmów."
	sim.fuse_jumper_active = false
	sim.fuse_is_improvised = false
	sim.bus_b_enabled = true
	sim.battery_charge = 100.0
	sim.bus_short_pair = ""
	sim.reactor_rods = 100.0
	sim.cooling_valve = 1.0
	sim.radar_gain = 1.0
	sim.sim_time_seconds = 28800.0
	sim.event_history.clear()

	for id in ["battery_01", "breaker_01", "fuse_01", "pump_01", "reactor_01", "cooling_01", "rcs_01", "life_support_01", "engine_01", "radar_01", "mining_01", "weapon_01"]:
		var n = sim.get_node_or_null(id)
		if n and n.has_method("repair"):
			n.repair()
	var m_node = sim.get_node_or_null("mining_01")
	if m_node:
		m_node.is_enabled = false
	sim.refuel_ship_systems()
	sim.propagate_voltage()

func _serialize_contracts(contracts: Array) -> Array:
	var out: Array = []
	for c in contracts:
		var item: Dictionary = c.duplicate()
		if item.has("target_pos") and item["target_pos"] is Vector2:
			var v: Vector2 = item["target_pos"]
			item["target_pos"] = [v.x, v.y]
		if item.has("approx_pos") and item["approx_pos"] is Vector2:
			var v2: Vector2 = item["approx_pos"]
			item["approx_pos"] = [v2.x, v2.y]
		out.append(item)
	return out

func _parse_vec2(val) -> Vector2:
	if val is Vector2:
		return val
	if val is Array and val.size() >= 2:
		return Vector2(float(val[0]), float(val[1]))
	if val is String:
		var parsed = str_to_var("Vector2" + val)
		if parsed is Vector2:
			return parsed
	return Vector2.ZERO

func save_game(ship: Node, dock: Node, sim: Node) -> bool:
	if not ship or not dock or not sim:
		return false

	var nodes_data: Dictionary = {}
	for nid in ["battery_01", "breaker_01", "fuse_01", "pump_01", "reactor_01", "cooling_01", "rcs_01", "life_support_01", "engine_01", "radar_01", "mining_01", "weapon_01"]:
		var n = sim.get_node_or_null(nid)
		if n:
			nodes_data[nid] = {
				"health": n.health,
				"is_enabled": n.is_enabled,
				"pressure_in": n.pressure_in,
				"fault_state": n.fault_state,
				"fault_tier": n.fault_tier,
				"cascade_timer": n.cascade_timer
			}

	var enemies_data: Array = []
	if "combat_system" in dock and dock.combat_system:
		for e in dock.combat_system.enemies:
			var ec: Dictionary = e.duplicate()
			var ep: Vector2 = ec.get("pos", Vector2.ZERO)
			var ev: Vector2 = ec.get("vel", Vector2.ZERO)
			ec["pos"] = [ep.x, ep.y]
			ec["vel"] = [ev.x, ev.y]
			enemies_data.append(ec)

	var data: Dictionary = {
		"ship": {
			"pos": [ship.global_position.x, ship.global_position.y],
			"rot": ship.rotation,
			"vel": [ship.linear_velocity.x, ship.linear_velocity.y],
			"fuel": ship.fuel,
			"engine_temp": ship.engine_temp,
			"cargo_slot": ship.cargo_slot,
			"cargo_mass": ship.cargo_mass
		},
		"sim": {
			"credits": sim.credits,
			"reputation": sim.reputation,
			"delivery_streak": sim.delivery_streak,
			"total_deliveries": sim.total_deliveries,
			"unlocked_achievements": sim.unlocked_achievements,
			"soft_dock_count": sim.soft_dock_count,
			"total_mined_tons": sim.total_mined_tons,
			"hit_zero_fuel_no_sos": sim.hit_zero_fuel_no_sos,
			"jupiter_angle_accum": sim.jupiter_angle_accum,
			"faction_rep": sim.faction_rep,
			"hull_hp": sim.hull_hp,
			"hull_max_hp": sim.hull_max_hp,
			"spare_fuses": sim.spare_fuses,
			"improvised_fuses": sim.improvised_fuses,
			"spare_jumpers": sim.spare_jumpers,
			"seal_patches": sim.seal_patches,
			"scrap_parts": sim.scrap_parts,
			"kinetic_ammo": sim.kinetic_ammo,
			"ship_tier": sim.ship_tier,
			"module_levels": sim.module_levels,
			"trade_cargo": sim.trade_cargo,
			"automation_rules": sim.automation_rules,
			"fuse_jumper_active": sim.fuse_jumper_active,
			"fuse_is_improvised": sim.fuse_is_improvised,
			"bus_b_enabled": sim.bus_b_enabled,
			"battery_charge": sim.battery_charge,
			"bus_short_pair": sim.bus_short_pair,
			"reactor_rods": sim.reactor_rods,
			"cooling_valve": sim.cooling_valve,
			"radar_gain": sim.radar_gain,
			"sim_time_seconds": sim.sim_time_seconds,
			"nodes": nodes_data
		},
		"dock": {
			"active_target_index": dock.active_target_index,
			"active_contract_payout": dock.active_contract_payout,
			"deliveries": dock.deliveries,
			"active_contracts": _serialize_contracts(dock.active_contracts),
			"tracked_contract_idx": dock.tracked_contract_idx,
			"enemies": enemies_data
		}
	}

	var f = FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if not f:
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	return true

func load_game(ship: Node, dock: Node, sim: Node) -> bool:
	if not has_save() or not ship or not dock or not sim:
		return false

	var f = FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not f:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return false

	var sim_d: Dictionary = parsed.get("sim", {})
	sim.credits = int(sim_d.get("credits", 0))
	sim.reputation = int(sim_d.get("reputation", 0))
	sim.delivery_streak = int(sim_d.get("delivery_streak", 0))
	sim.total_deliveries = int(sim_d.get("total_deliveries", int(parsed.get("dock", {}).get("deliveries", 0))))
	sim.unlocked_achievements.clear()
	if sim_d.has("unlocked_achievements") and sim_d["unlocked_achievements"] is Array:
		for aid in sim_d["unlocked_achievements"]:
			sim.unlocked_achievements.append(str(aid))
	sim.soft_dock_count = int(sim_d.get("soft_dock_count", 0))
	sim.total_mined_tons = float(sim_d.get("total_mined_tons", 0.0))
	sim.hit_zero_fuel_no_sos = bool(sim_d.get("hit_zero_fuel_no_sos", false))
	sim.jupiter_angle_accum = float(sim_d.get("jupiter_angle_accum", 0.0))
	sim._last_jupiter_angle = 999.0
	if sim_d.has("faction_rep") and typeof(sim_d["faction_rep"]) == TYPE_DICTIONARY:
		for fk in ["UN", "MCR", "OPA"]:
			sim.faction_rep[fk] = int(sim_d["faction_rep"].get(fk, 0))
	else:
		sim.faction_rep = {"UN": sim.reputation, "MCR": sim.reputation, "OPA": sim.reputation}
	sim.hull_hp = float(sim_d.get("hull_hp", 100.0))
	sim.hull_max_hp = float(sim_d.get("hull_max_hp", 100.0))
	sim.spare_fuses = int(sim_d.get("spare_fuses", 2))
	sim.improvised_fuses = int(sim_d.get("improvised_fuses", 0))
	sim.spare_jumpers = int(sim_d.get("spare_jumpers", 1))
	sim.seal_patches = int(sim_d.get("seal_patches", 1))
	sim.scrap_parts = int(sim_d.get("scrap_parts", 3))
	sim.kinetic_ammo = int(sim_d.get("kinetic_ammo", 24))
	sim.ship_tier = int(sim_d.get("ship_tier", 0))
	if sim_d.has("module_levels"):
		for k in sim_d["module_levels"].keys():
			sim.module_levels[k] = int(sim_d["module_levels"][k])
	if sim_d.has("trade_cargo"):
		for k in sim_d["trade_cargo"].keys():
			sim.trade_cargo[k] = int(sim_d["trade_cargo"][k])
	if sim_d.has("automation_rules"):
		sim.automation_rules.clear()
		for r in sim_d["automation_rules"]:
			sim.automation_rules.append(r)
	sim.fuse_jumper_active = bool(sim_d.get("fuse_jumper_active", false))
	sim.fuse_is_improvised = bool(sim_d.get("fuse_is_improvised", false))
	sim.bus_b_enabled = bool(sim_d.get("bus_b_enabled", true))
	sim.battery_charge = float(sim_d.get("battery_charge", 100.0))
	sim.bus_short_pair = str(sim_d.get("bus_short_pair", ""))
	sim.reactor_rods = float(sim_d.get("reactor_rods", 100.0))
	sim.cooling_valve = float(sim_d.get("cooling_valve", 1.0))
	sim.radar_gain = float(sim_d.get("radar_gain", 1.0))
	sim.sim_time_seconds = float(sim_d.get("sim_time_seconds", 28800.0))
	if sim_d.has("nodes") and typeof(sim_d["nodes"]) == TYPE_DICTIONARY:
		var nd: Dictionary = sim_d["nodes"]
		for nid in nd.keys():
			var n = sim.get_node_or_null(str(nid))
			if n and typeof(nd[nid]) == TYPE_DICTIONARY:
				n.health = float(nd[nid].get("health", 100.0))
				n.is_enabled = bool(nd[nid].get("is_enabled", true))
				n.pressure_in = float(nd[nid].get("pressure_in", 100.0))
				n.fault_state = int(nd[nid].get("fault_state", 0))
				n.fault_tier = int(nd[nid].get("fault_tier", 0))
				n.cascade_timer = float(nd[nid].get("cascade_timer", 0.0))
	else:
		# Starszy zapis bez sekcji nodes — upewnij się, że bezpiecznik nie został spalony z TestCircuit
		var fu = sim.get_node_or_null("fuse_01")
		if fu and fu.health <= 0.0 and not sim.fuse_jumper_active:
			fu.repair()
	sim.propagate_voltage()

	var ship_d: Dictionary = parsed.get("ship", {})
	var pos_a: Array = ship_d.get("pos", [62750.0, -320.0])
	var vel_a: Array = ship_d.get("vel", [0.0, 0.0])
	ship.global_position = Vector2(float(pos_a[0]), float(pos_a[1]))
	ship.rotation = float(ship_d.get("rot", 0.0))
	ship.linear_velocity = Vector2(float(vel_a[0]), float(vel_a[1]))
	if "is_game_over" in ship:
		ship.is_game_over = false
	ship.sync_ship_stats()
	ship.fuel = float(ship_d.get("fuel", ship.max_fuel))
	ship.engine_temp = float(ship_d.get("engine_temp", 22.0))
	ship.set_cargo_slot(int(ship_d.get("cargo_slot", 0)), float(ship_d.get("cargo_mass", 0.0)))

	var dock_d: Dictionary = parsed.get("dock", {})
	dock.active_target_index = int(dock_d.get("active_target_index", -1))
	dock.active_contract_payout = int(dock_d.get("active_contract_payout", 500))
	dock.deliveries = int(dock_d.get("deliveries", 0))
	if "combat_system" in dock and dock.combat_system:
		dock.combat_system.projectiles.clear()
		dock.combat_system.enemies.clear()
		if dock_d.has("enemies") and dock_d["enemies"] is Array:
			for raw_e in dock_d["enemies"]:
				var e_copy: Dictionary = raw_e.duplicate()
				e_copy["pos"] = _parse_vec2(e_copy.get("pos", Vector2.ZERO))
				e_copy["vel"] = _parse_vec2(e_copy.get("vel", Vector2.ZERO))
				dock.combat_system.enemies.append(e_copy)

	if "active_contracts" in dock:
		dock.active_contracts.clear()
		if dock_d.has("active_contracts") and dock_d["active_contracts"] is Array:
			for ac in dock_d["active_contracts"]:
				var item: Dictionary = ac.duplicate()
				item["target_pos"] = _parse_vec2(item.get("target_pos", Vector2.ZERO))
				item["approx_pos"] = _parse_vec2(item.get("approx_pos", item["target_pos"]))
				dock.active_contracts.append(item)
		elif dock.active_target_index >= 0 and dock.active_target_index < dock.map_data.stations.size():
			# Migracja starszego zapisu sprzed Fazy 13.5 (BUG-14)
			var st: Dictionary = dock.map_data.stations[dock.active_target_index]
			dock.active_contracts.append({
				"uid": 1, "type": "FREIGHT", "target_idx": dock.active_target_index,
				"target_pos": st["pos"], "approx_pos": st["pos"], "origin_idx": 0,
				"name": st["name"], "mass": float(ship.cargo_mass),
				"payout": dock.active_contract_payout,
				"salvage_collected": false, "salvage_scan": 0.0, "fragile_integrity": 100.0
			})
		dock.tracked_contract_idx = int(dock_d.get("tracked_contract_idx", 0))
		if dock.has_method("_sync_tracked_fields"):
			dock._sync_tracked_fields()
		# Jeśli kontrakt COMBAT istnieje, a brakuje wroga (stary zapis), odtwórz go
		if "combat_system" in dock and dock.combat_system:
			for c in dock.active_contracts:
				if str(c.get("type", "")) == "COMBAT":
					var uid: int = int(c.get("uid", -1))
					var found: bool = false
					for e in dock.combat_system.enemies:
						if int(e.get("contract_uid", -2)) == uid:
							found = true
							break
					if not found:
						dock.combat_system.spawn_bounty_enemy(c["target_pos"], int(c["payout"]), 1, uid)
	return true
