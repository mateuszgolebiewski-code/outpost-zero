extends Node

# SaveManager: Zapis i wczytanie stanu gry (user://savegame.json), flagi startowe menu i reset Nowej Gry.

const SAVE_PATH: String = "user://savegame.json"
const OPTIONS_PATH: String = "user://options.json"

var pending_load: bool = false
var start_in_editor: bool = false

var npc_count: int = 8
var fault_frequency: float = 0.40

func _ready() -> void:
	load_options()

func save_options() -> bool:
	var f = FileAccess.open(OPTIONS_PATH, FileAccess.WRITE)
	if not f:
		return false
	f.store_string(JSON.stringify({
		"npc_count": npc_count,
		"fault_frequency": fault_frequency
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

func save_game(ship: Node, dock: Node, sim: Node) -> bool:
	if not ship or not dock or not sim:
		return false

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
			"reactor_rods": sim.reactor_rods,
			"cooling_valve": sim.cooling_valve,
			"radar_gain": sim.radar_gain,
			"sim_time_seconds": sim.sim_time_seconds
		},
		"dock": {
			"active_target_index": dock.active_target_index,
			"active_contract_payout": dock.active_contract_payout,
			"deliveries": dock.deliveries,
			"active_contracts": dock.active_contracts,
			"tracked_contract_idx": dock.tracked_contract_idx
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
	sim.reactor_rods = float(sim_d.get("reactor_rods", 100.0))
	sim.cooling_valve = float(sim_d.get("cooling_valve", 1.0))
	sim.radar_gain = float(sim_d.get("radar_gain", 1.0))
	sim.sim_time_seconds = float(sim_d.get("sim_time_seconds", 28800.0))
	sim.propagate_voltage()

	var ship_d: Dictionary = parsed.get("ship", {})
	var pos_a: Array = ship_d.get("pos", [62750.0, -320.0])
	var vel_a: Array = ship_d.get("vel", [0.0, 0.0])
	ship.global_position = Vector2(float(pos_a[0]), float(pos_a[1]))
	ship.rotation = float(ship_d.get("rot", 0.0))
	ship.linear_velocity = Vector2(float(vel_a[0]), float(vel_a[1]))
	ship.sync_ship_stats()
	ship.fuel = float(ship_d.get("fuel", ship.max_fuel))
	ship.engine_temp = float(ship_d.get("engine_temp", 22.0))
	ship.set_cargo_slot(int(ship_d.get("cargo_slot", 0)), float(ship_d.get("cargo_mass", 0.0)))

	var dock_d: Dictionary = parsed.get("dock", {})
	dock.active_target_index = int(dock_d.get("active_target_index", -1))
	dock.active_contract_payout = int(dock_d.get("active_contract_payout", 500))
	dock.deliveries = int(dock_d.get("deliveries", 0))
	if "active_contracts" in dock and dock_d.has("active_contracts"):
		dock.active_contracts.clear()
		for ac in dock_d["active_contracts"]:
			var item: Dictionary = ac.duplicate()
			if item.has("target_pos") and typeof(item["target_pos"]) == TYPE_STRING:
				var v = str_to_var("Vector2" + str(item["target_pos"]))
				item["target_pos"] = v if typeof(v) == TYPE_VECTOR2 else Vector2.ZERO
			if item.has("approx_pos") and typeof(item["approx_pos"]) == TYPE_STRING:
				var v2 = str_to_var("Vector2" + str(item["approx_pos"]))
				item["approx_pos"] = v2 if typeof(v2) == TYPE_VECTOR2 else Vector2.ZERO
			dock.active_contracts.append(item)
		dock.tracked_contract_idx = int(dock_d.get("tracked_contract_idx", 0))
		if dock.has_method("_sync_tracked_fields"):
			dock._sync_tracked_fields()
	return true
