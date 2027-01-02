extends Node

# ShipSimulation: Core simulation system for the ship's electrical, thermal, RCS, reactor,
# life support graphs, inventory, ship progression, and modular upgrades.

signal automation_triggered(rule_label: String, action_id: String)
signal event_logged(timestamp: String, category: String, msg: String)
signal fault_cascaded(src_id: String, dst_id: String)
signal achievement_unlocked(ach_id: String, title: String, reward: int)

const SystemNodeScript = preload("res://scripts/core/system_node.gd")

@export var tick_interval: float = 0.2
@export var fuse_price: int = 150
@export var scrap_pack_price: int = 60

const SHIP_CLASSES: Array[Dictionary] = [
	{
		"id": "skiff",
		"name": "SKIFF-1 (Holownik)",
		"price": 0,
		"base_mass": 8.0,
		"base_fuel": 65.0,
		"base_thrust": 95.0,
		"base_temp": 95.0,
		"base_cargo_cap": 10.0,
		"hull_scale": 1.0,
		"max_hull": 100.0
	},
	{
		"id": "hauler",
		"name": "HAULER-MK2 (Frachtowiec)",
		"price": 1800,
		"base_mass": 12.0,
		"base_fuel": 115.0,
		"base_thrust": 145.0,
		"base_temp": 115.0,
		"base_cargo_cap": 22.0,
		"hull_scale": 1.18,
		"max_hull": 150.0
	},
	{
		"id": "behemoth",
		"name": "BEHEMOTH-IX (Ciężki Rig)",
		"price": 4200,
		"base_mass": 18.0,
		"base_fuel": 180.0,
		"base_thrust": 210.0,
		"base_temp": 135.0,
		"base_cargo_cap": 36.0,
		"hull_scale": 1.35,
		"max_hull": 220.0
	}
]

var credits: int = 0
var reputation: int = 0
var delivery_streak: int = 0
var total_deliveries: int = 0
var unlocked_achievements: Array[String] = []
var soft_dock_count: int = 0
var total_mined_tons: float = 0.0
var hit_zero_fuel_no_sos: bool = false
var jupiter_angle_accum: float = 0.0
var _last_jupiter_angle: float = 999.0

const ACHIEVEMENTS: Array[Dictionary] = [
	{"id": "first_delivery", "title": "Pierwszy Kurs", "desc": "Ukończ pierwsze zlecenie", "reward": 50},
	{"id": "streak_master", "title": "Niezawodny Kurier", "desc": "Osiągnij serię dostaw x1.5 (3 z rzędu)", "reward": 100},
	{"id": "soft_docker", "title": "Chirurg Orbitalny", "desc": "3× miękkie dokowanie (< 12 jedn./s)", "reward": 100},
	{"id": "fragile_perfectionist", "title": "Jak po Szkle", "desc": "Dostarcz delikatny ładunek na 100%", "reward": 100},
	{"id": "smuggler", "title": "Szlak Przemytnika", "desc": "Dostarcz kontrabandę bez wykrycia", "reward": 150},
	{"id": "miner_100", "title": "Górnik Pasa", "desc": "Wydobądź łącznie 100 t rudy / złomu", "reward": 150},
	{"id": "jupiter_orbit", "title": "Okrążyć Jowisza", "desc": "Pełny przelot (~360°) w SOI Jowisza", "reward": 200},
	{"id": "zero_fuel_survivor", "title": "Na Oparach", "desc": "Przeżyj 0% paliwa bez wzywania SOS", "reward": 150},
	{"id": "david_vs_goliath", "title": "Dawid i Goliat", "desc": "Zniszcz CORVETTE-MK2 w SKIFF-1", "reward": 300},
	{"id": "belt_legend", "title": "Legenda Pasa", "desc": "Osiągnij najwyższą rangę pilota", "reward": 300}
]
var faction_rep: Dictionary = {"UN": 0, "MCR": 0, "OPA": 0}

const PILOT_RANKS: Array[Dictionary] = [
	{"title": "Kurier", "deliveries": 0, "rep": -100},
	{"title": "Starszy Inżynier", "deliveries": 4, "rep": 15},
	{"title": "Kapitan Rigów", "deliveries": 10, "rep": 35},
	{"title": "Legenda Pasa", "deliveries": 20, "rep": 60}
]
var hull_hp: float = 100.0
var hull_max_hp: float = 100.0
var spare_fuses: int = 2
var improvised_fuses: int = 0
var spare_jumpers: int = 1
var seal_patches: int = 1
var scrap_parts: int = 3
var kinetic_ammo: int = 24
var max_kinetic_ammo: int = 40
var ammo_pack_price: int = 80

var ship_tier: int = 0
var module_levels: Dictionary = {
	"fuel_tank": 1,
	"reactor_core": 1,
	"cooling_unit": 1,
	"cargo_bay": 1,
	"radar_array": 1,
	"mining_laser": 1,
	"kinetic_turret": 1
}

var trade_cargo: Dictionary = {"H2": 0, "MET": 0, "ELC": 0, "PRT": 0}
var trade_unit_masses: Dictionary = {"H2": 1.0, "MET": 1.5, "ELC": 0.5, "PRT": 1.0}
var automation_rules: Array[Dictionary] = []
var last_automation_msg: String = "Brak aktywnych alarmów."

var fuse_jumper_active: bool = false
var fuse_is_improvised: bool = false
var bus_b_enabled: bool = true
var battery_charge: float = 100.0
var bus_short_pair: String = "" # Faza 17: krosownica pinów ("A-B", "B-C", "A-C")
var _low_batt_warned: bool = false

var reactor_rods: float = 100.0
var cooling_valve: float = 1.0
var radar_gain: float = 1.0
var fuel_percent: float = 100.0
var sim_time_seconds: float = 28800.0 # Start: Dzień 1, 08:00:00 (2184-04-12)
var event_history: Array[Dictionary] = []

var simulation_timer: Timer
var _last_pump_enabled: Variant = null

func _ready() -> void:
	simulation_timer = Timer.new()
	simulation_timer.wait_time = tick_interval
	simulation_timer.autostart = true
	simulation_timer.timeout.connect(_on_Timer_timeout)
	add_child(simulation_timer)
	call_deferred("ensure_ship_systems")

func ensure_ship_systems() -> void:
	_ensure_node("reactor_01", SystemNodeScript.NodeType.REACTOR, 12.0, 100.0)
	_ensure_node("cooling_01", SystemNodeScript.NodeType.COOLER, 0.0, 100.0)
	_ensure_node("rcs_01", SystemNodeScript.NodeType.THRUSTER, 0.0, 100.0)
	_ensure_node("life_support_01", SystemNodeScript.NodeType.LIFE_SUPPORT, 0.0, 100.0)
	_ensure_node("engine_01", SystemNodeScript.NodeType.ENGINE, 0.0, 22.0)
	_ensure_node("radar_01", SystemNodeScript.NodeType.RADAR, 0.0, 100.0)
	_ensure_node("mining_01", SystemNodeScript.NodeType.MINING, 0.0, 0.0)
	_ensure_node("weapon_01", SystemNodeScript.NodeType.THRUSTER, 0.0, 100.0)
	var m_node = get_node_or_null("mining_01")
	if m_node:
		m_node.is_enabled = false
	propagate_voltage()

func _ensure_node(node_id: String, n_type: int, init_voltage: float, init_pressure: float) -> Node:
	var existing = get_node_or_null(node_id)
	if existing:
		return existing
	var n = SystemNodeScript.new()
	n.name = node_id
	n.id = node_id
	n.node_type = n_type
	n.voltage_in = init_voltage
	n.pressure_in = init_pressure
	n.health = 100.0
	add_child(n)
	return n

func get_ship_stats() -> Dictionary:
	var cls: Dictionary = SHIP_CLASSES[clampi(ship_tier, 0, SHIP_CLASSES.size() - 1)]
	var fuel_lvl: int = module_levels.get("fuel_tank", 1)
	var react_lvl: int = module_levels.get("reactor_core", 1)
	var cool_lvl: int = module_levels.get("cooling_unit", 1)
	var cargo_lvl: int = module_levels.get("cargo_bay", 1)

	return {
		"id": cls["id"],
		"name": cls["name"],
		"base_mass": float(cls["base_mass"]),
		"max_fuel": float(cls["base_fuel"]) + float(fuel_lvl - 1) * 30.0,
		"thrust_force": float(cls["base_thrust"]) * (1.0 + float(react_lvl - 1) * 0.15),
		"max_temp": float(cls["base_temp"]) + float(cool_lvl - 1) * 10.0,
		"cool_bonus": 1.0 + float(cool_lvl - 1) * 0.25,
		"cargo_capacity": float(cls["base_cargo_cap"]) + float(cargo_lvl - 1) * 6.0,
		"hull_scale": float(cls["hull_scale"]),
		"max_hull": float(cls["max_hull"])
	}

func get_module_upgrade_cost(mod_id: String) -> int:
	var lvl: int = module_levels.get(mod_id, 1)
	if lvl >= 3:
		return -1
	return 350 * lvl

func upgrade_module(mod_id: String) -> bool:
	if not module_levels.has(mod_id):
		return false
	var lvl: int = module_levels[mod_id]
	if lvl >= 3:
		return false
	var cost: int = get_module_upgrade_cost(mod_id)
	if credits < cost:
		return false
	credits -= cost
	module_levels[mod_id] = lvl + 1
	return true

func get_next_ship_info() -> Dictionary:
	if ship_tier + 1 >= SHIP_CLASSES.size():
		return {}
	return SHIP_CLASSES[ship_tier + 1]

func buy_next_ship() -> bool:
	var next_cls := get_next_ship_info()
	if next_cls.is_empty():
		return false
	var price: int = int(next_cls["price"])
	if credits < price:
		return false
	credits -= price
	ship_tier += 1
	return true

func _on_Timer_timeout() -> void:
	propagate_voltage()
	_step_subsystems(tick_interval)

func propagate_voltage() -> void:
	var battery = get_node_or_null("battery_01")
	var breaker = get_node_or_null("breaker_01")
	var fuse = get_node_or_null("fuse_01")
	var pump = get_node_or_null("pump_01")
	if not (battery and breaker and fuse and pump):
		return

	var reactor = get_node_or_null("reactor_01")
	var reactor_ok_power: bool = reactor == null or (reactor.is_enabled and reactor.pressure_in > 20.0)
	var reactor_factor: float = 1.0
	if reactor:
		if not reactor_ok_power:
			reactor_factor = 0.0
		else:
			reactor_factor = clamp(reactor.pressure_in / 100.0, 0.2, 1.0)

	# Źródło: reaktor (pełna moc) albo bateria awaryjna (podtrzymanie BUS B / krótkotrwałe BUS A)
	var source_v: float = 0.0
	if battery.is_enabled:
		if reactor_ok_power:
			source_v = battery.voltage_in * reactor_factor
		elif battery_charge > 0.0:
			source_v = battery.voltage_in * clampf(battery_charge / 30.0, 0.35, 1.0)

	# BUS A: breaker_01 -> fuse_01 -> pump_01 / engine_01 / cooling_01 / mining_01
	breaker.voltage_in = source_v
	fuse.voltage_in = breaker.voltage_in if breaker.is_enabled else 0.0

	var fuse_passes: bool = fuse.is_enabled or (fuse_jumper_active and breaker.is_enabled)
	var bus_a_v: float = breaker.voltage_in if (breaker.is_enabled and fuse_passes) else 0.0
	pump.voltage_in = bus_a_v

	var next_enabled: bool = pump.voltage_in > 0.0
	pump.is_enabled = next_enabled
	if _last_pump_enabled != next_enabled:
		_last_pump_enabled = next_enabled
		if next_enabled:
			print("Pump %s is ON (voltage: %.2f)" % [pump.id, pump.voltage_in])
		else:
			print("Pump %s is OFF (no voltage)" % [pump.id])

	var cooling = get_node_or_null("cooling_01")
	if cooling:
		cooling.voltage_in = bus_a_v

	var engine = get_node_or_null("engine_01")
	if engine:
		engine.voltage_in = pump.voltage_in
		engine.is_enabled = pump.is_enabled

	var mining = get_node_or_null("mining_01")
	if mining:
		mining.voltage_in = bus_a_v

	# BUS B: O2 / Radar / RCS / Uzbrojenie (niezależna szyna zasilania)
	var bus_b_v: float = source_v if bus_b_enabled else 0.0
	var rcs = get_node_or_null("rcs_01")
	if rcs:
		rcs.voltage_in = bus_b_v

	var life = get_node_or_null("life_support_01")
	if life:
		life.voltage_in = bus_b_v

	var radar = get_node_or_null("radar_01")
	if radar:
		radar.voltage_in = bus_b_v

	var weapon = get_node_or_null("weapon_01")
	if weapon:
		weapon.voltage_in = bus_b_v

func toggle_bus_b() -> bool:
	bus_b_enabled = not bus_b_enabled
	propagate_voltage()
	return true

func get_module_efficiency(node_id: String) -> float:
	var n = get_node_or_null(node_id)
	if not n:
		return 1.0
	if n.health <= 0.0:
		return 0.0
	if n.health >= 50.0:
		return 1.0
	return lerpf(0.35, 1.0, n.health / 50.0)

func apply_hull_damage(amount: float) -> void:
	hull_hp = maxf(0.0, hull_hp - amount)
	var targets: Array[String] = ["cooling_01", "reactor_01", "rcs_01", "radar_01", "mining_01", "life_support_01"]
	var pick: String = targets[randi() % targets.size()]
	var n = get_node_or_null(pick)
	if n:
		n.apply_damage(amount * 0.85)

func repair_hull_with_scrap() -> bool:
	if scrap_parts < 1 or hull_hp >= hull_max_hp:
		return false
	scrap_parts -= 1
	hull_hp = minf(hull_max_hp, hull_hp + 25.0)
	return true

func repair_hull_full_paid() -> bool:
	var any_mod_dmg: bool = false
	for nid in ["cooling_01", "reactor_01", "rcs_01", "radar_01", "mining_01", "life_support_01", "engine_01", "weapon_01"]:
		var n = get_node_or_null(nid)
		if n and (n.health < 99.0 or n.fault_state != SystemNodeScript.FaultState.OK):
			any_mod_dmg = true
			break
	if (hull_hp >= hull_max_hp and not any_mod_dmg) or credits < 80:
		return false
	credits -= 80
	hull_hp = hull_max_hp
	for nid in ["cooling_01", "reactor_01", "rcs_01", "radar_01", "mining_01", "life_support_01", "engine_01", "weapon_01"]:
		var n = get_node_or_null(nid)
		if n:
			n.repair()
	var m_node = get_node_or_null("mining_01")
	if m_node:
		m_node.is_enabled = false
	propagate_voltage()
	log_event("SYSTEM", "Pełny serwis kadłuba i modułów na stacji (-80 CR)")
	return true

func get_radar_range() -> float:
	var radar = get_node_or_null("radar_01")
	if not radar or not radar.is_enabled or radar.voltage_in <= 0.0 or radar.fault_state != SystemNodeScript.FaultState.OK:
		return 0.0
	var lvl: int = module_levels.get("radar_array", 1)
	var base_ranges: Array[float] = [25000.0, 55000.0, 110000.0]
	var max_r: float = base_ranges[clampi(lvl - 1, 0, base_ranges.size() - 1)]
	var v_factor: float = clampf(radar.voltage_in / 12.0, 0.25, 1.0)
	return max_r * v_factor * clampf(radar_gain, 0.25, 1.0) * get_module_efficiency("radar_01")

func step_warp(extra_dt: float) -> void:
	if extra_dt > 0.0:
		_step_subsystems(extra_dt)

func _step_subsystems(dt: float) -> void:
	sim_time_seconds += dt
	var reactor = get_node_or_null("reactor_01")
	var reactor_online: bool = reactor != null and reactor.is_enabled and reactor.pressure_in > 20.0
	if reactor:
		if reactor.is_enabled and reactor.fault_state == SystemNodeScript.FaultState.OK:
			reactor.pressure_in = move_toward(reactor.pressure_in, reactor_rods, 8.0 * dt)
		elif not reactor.is_enabled:
			reactor.pressure_in = max(0.0, reactor.pressure_in - 14.0 * dt)
		else:
			reactor.pressure_in = max(18.0, reactor.pressure_in - 7.0 * dt)

	# Ładowanie / rozładowanie baterii awaryjnej (Faza 16)
	var br_a = get_node_or_null("breaker_01")
	var bus_a_on: bool = br_a != null and br_a.is_enabled
	if reactor_online:
		battery_charge = minf(100.0, battery_charge + 4.5 * dt)
		if battery_charge > 25.0:
			_low_batt_warned = false
	else:
		var drain: float = 0.0
		if bus_a_on:
			drain += 2.6
		if bus_b_enabled:
			drain += 1.4
		if drain > 0.0:
			battery_charge = maxf(0.0, battery_charge - drain * dt)
			if battery_charge <= 20.0 and not _low_batt_warned:
				_low_batt_warned = true
				log_event("ALARM", "Bateria awaryjna <= 20%! Wyłącz BUS A, aby ratować O2.")

	# Propagacja awarii kaskadowych Tier 3
	var cascade_map := {
		"cooling_01": "engine_01",
		"reactor_01": "fuse_01",
		"life_support_01": "radar_01",
		"rcs_01": "cooling_01",
		"radar_01": "rcs_01"
	}
	for src_id in cascade_map.keys():
		var sn = get_node_or_null(src_id)
		if sn and sn.fault_tier >= 3 and sn.fault_state != SystemNodeScript.FaultState.OK:
			sn.cascade_timer -= dt
			if sn.cascade_timer <= 0.0:
				sn.cascade_timer = 45.0
				var dst_id: String = cascade_map[src_id]
				var dn = get_node_or_null(dst_id)
				if dn:
					if dst_id == "fuse_01":
						blow_fuse("fuse_01")
					else:
						dn.apply_damage(35.0)
						if dn.fault_state == SystemNodeScript.FaultState.OK:
							dn.fault_state = SystemNodeScript.FaultState.JAMMED
							dn.fault_tier = maxi(dn.fault_tier, 1)
				log_event("ALARM", "KASKADA [TIER 3]: Awaria %s przeniosła się na %s!" % [src_id, dst_id])
				fault_cascaded.emit(src_id, dst_id)

	var cooling = get_node_or_null("cooling_01")
	if cooling:
		if cooling.is_enabled and cooling.voltage_in > 0.0 and cooling.fault_state == SystemNodeScript.FaultState.OK:
			var target_p = 100.0 * cooling_valve
			cooling.pressure_in = move_toward(cooling.pressure_in, target_p, 8.0 * dt)
		else:
			cooling.pressure_in = max(15.0, cooling.pressure_in - 6.0 * dt)

	var life = get_node_or_null("life_support_01")
	if life:
		if hull_hp <= 0.0:
			life.pressure_in = max(0.0, life.pressure_in - 2.2 * dt)
		elif life.is_enabled and life.voltage_in > 0.0 and life.fault_state == SystemNodeScript.FaultState.OK:
			life.pressure_in = min(100.0, life.pressure_in + 1.5 * dt * get_module_efficiency("life_support_01"))
		else:
			life.pressure_in = max(0.0, life.pressure_in - 0.8 * dt)

	_evaluate_automation(dt)

func get_trade_cargo_mass() -> float:
	var total: float = 0.0
	for k in trade_cargo.keys():
		total += float(trade_cargo[k]) * float(trade_unit_masses.get(k, 1.0))
	return total

func add_automation_rule(sensor: String, op: String, threshold: float, action: String) -> bool:
	if automation_rules.size() >= 4:
		return false
	automation_rules.append({
		"enabled": true,
		"sensor": sensor,
		"op": op,
		"threshold": threshold,
		"action": action,
		"cooldown": 0.0
	})
	return true

func remove_automation_rule(idx: int) -> void:
	if idx >= 0 and idx < automation_rules.size():
		automation_rules.remove_at(idx)

func _get_sensor_value(sensor: String) -> float:
	if sensor == "TEMP_SILNIKA":
		var eng = get_node_or_null("engine_01")
		return eng.pressure_in if eng else 22.0
	elif sensor == "TLEN_O2":
		var life = get_node_or_null("life_support_01")
		return life.pressure_in if life else 100.0
	elif sensor == "CHŁODZENIE":
		var cool = get_node_or_null("cooling_01")
		return cool.pressure_in if cool else 100.0
	elif sensor == "MOC_REAKTORA":
		var react = get_node_or_null("reactor_01")
		return react.pressure_in if react else 100.0
	elif sensor == "PALIWO":
		return fuel_percent
	return 0.0

func _evaluate_automation(dt: float) -> void:
	for r in automation_rules:
		if r["cooldown"] > 0.0:
			r["cooldown"] = maxf(0.0, float(r["cooldown"]) - dt)
		if not r["enabled"] or r["cooldown"] > 0.0:
			continue
		var val: float = _get_sensor_value(r["sensor"])
		var thr: float = float(r["threshold"])
		var matched: bool = (val > thr) if r["op"] == ">" else (val < thr)
		if matched:
			r["cooldown"] = 4.0
			var label: String = "IF %s %s %.0f -> %s" % [r["sensor"], r["op"], thr, r["action"]]
			last_automation_msg = label
			if r["action"] == "WYŁĄCZ_BREAKER":
				var br = get_node_or_null("breaker_01")
				if br and br.is_enabled:
					br.is_enabled = false
					propagate_voltage()
			automation_triggered.emit(label, r["action"])

func is_pump_powered() -> bool:
	var pump = get_node_or_null("pump_01")
	var reactor = get_node_or_null("reactor_01")
	var reactor_ok = reactor == null or (reactor.is_enabled and reactor.pressure_in > 20.0)
	return pump != null and pump.is_enabled and pump.voltage_in > 0.0 and reactor_ok

func is_rcs_powered() -> bool:
	var rcs = get_node_or_null("rcs_01")
	if not rcs:
		return is_pump_powered()
	return rcs.is_enabled and rcs.voltage_in > 0.0 and rcs.fault_state == SystemNodeScript.FaultState.OK

func get_heat_multiplier() -> float:
	var mult: float = 1.0
	var cooling = get_node_or_null("cooling_01")
	if not cooling or not cooling.is_enabled or cooling.voltage_in <= 0.0 or cooling.fault_state != SystemNodeScript.FaultState.OK:
		mult = 2.5
	else:
		var eff = clamp(cooling.pressure_in / 100.0, 0.25, 1.0)
		mult = lerpf(2.2, 1.0, eff)

	if fuse_jumper_active:
		mult += 0.75
	if fuse_is_improvised:
		mult += 0.25
	return mult

func get_cool_multiplier() -> float:
	var cool_lvl: int = module_levels.get("cooling_unit", 1)
	var lvl_bonus: float = 1.0 + float(cool_lvl - 1) * 0.25
	var cooling = get_node_or_null("cooling_01")
	if not cooling or not cooling.is_enabled or cooling.voltage_in <= 0.0 or cooling.fault_state != SystemNodeScript.FaultState.OK:
		return 0.25 * lvl_bonus
	return clamp(cooling.pressure_in / 100.0, 0.25, 1.0) * lvl_bonus

func toggle_breaker(node_name: String = "breaker_01") -> bool:
	var breaker = get_node_or_null(node_name)
	if not breaker:
		return false
	breaker.is_enabled = not breaker.is_enabled
	propagate_voltage()
	return true

func blow_fuse(node_name: String = "fuse_01") -> bool:
	var fuse = get_node_or_null(node_name)
	if not fuse or not fuse.is_enabled:
		return false
	fuse.apply_damage(100.0)
	fuse_is_improvised = false
	if randf() < 0.55:
		var pairs := ["A-B", "B-C", "A-C"]
		bus_short_pair = pairs[randi() % pairs.size()]
		log_event("FAULT", "Zwarcie w rozdzielni! Zdiagnozuj piny w multimetrze [M].")
	propagate_voltage()
	var a_mgr = get_node_or_null("/root/AudioManager")
	if a_mgr:
		a_mgr.play_sfx("fuse_blow", 0.72)
	return true

func attempt_pin_patch(pair: String) -> bool:
	if bus_short_pair.is_empty():
		return true
	if pair == bus_short_pair:
		bus_short_pair = ""
		log_event("SYSTEM", "Zwarcie usunięte (piny %s). Można wymienić bezpiecznik!" % pair)
		return true
	battery_charge = maxf(0.0, battery_charge - 6.0)
	log_event("ALARM", "Zła para pinów (%s)! Przepięcie (-6%% baterii)." % pair)
	var a_mgr = get_node_or_null("/root/AudioManager")
	if a_mgr:
		a_mgr.play_sfx("fuse_blow", 0.6)
	return false

func replace_fuse(node_name: String = "fuse_01") -> bool:
	if not bus_short_pair.is_empty():
		return false
	var fuse = get_node_or_null(node_name)
	if not fuse:
		return false
	if spare_fuses > 0:
		spare_fuses -= 1
		fuse.repair()
		fuse_is_improvised = false
		fuse_jumper_active = false
		propagate_voltage()
		return true
	if improvised_fuses > 0:
		improvised_fuses -= 1
		fuse.repair()
		fuse.health = 50.0
		fuse_is_improvised = true
		fuse_jumper_active = false
		propagate_voltage()
		return true
	return false

func toggle_fuse_jumper() -> bool:
	if fuse_jumper_active:
		fuse_jumper_active = false
		propagate_voltage()
		return true
	if spare_jumpers <= 0:
		return false
	spare_jumpers -= 1
	fuse_jumper_active = true
	propagate_voltage()
	return true

func craft_improvised_fuse() -> bool:
	if scrap_parts < 2:
		return false
	scrap_parts -= 2
	improvised_fuses += 1
	return true

func craft_jumper_wire() -> bool:
	if scrap_parts < 1:
		return false
	scrap_parts -= 1
	spare_jumpers += 1
	return true

func craft_seal_patch() -> bool:
	if scrap_parts < 1:
		return false
	scrap_parts -= 1
	seal_patches += 1
	return true

func craft_kinetic_ammo() -> bool:
	if scrap_parts < 1 or kinetic_ammo >= max_kinetic_ammo:
		return false
	scrap_parts -= 1
	kinetic_ammo = mini(max_kinetic_ammo, kinetic_ammo + 8)
	return true

func buy_kinetic_ammo() -> bool:
	if credits < ammo_pack_price or kinetic_ammo >= max_kinetic_ammo:
		return false
	credits -= ammo_pack_price
	kinetic_ammo = mini(max_kinetic_ammo, kinetic_ammo + 16)
	return true

func get_clock_string() -> String:
	var total_sec: int = int(floor(sim_time_seconds))
	var day_idx: int = total_sec / 86400
	var rem: int = total_sec % 86400
	var hh: int = rem / 3600
	var mm: int = (rem % 3600) / 60
	var ss: int = rem % 60
	var month_days := [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31]
	var y: int = 2184
	var m: int = 3 # kwiecień (0-indexed)
	var d: int = 12 + day_idx
	while d > month_days[m]:
		d -= month_days[m]
		m += 1
		if m >= 12:
			m = 0
			y += 1
	return "%04d-%02d-%02d | %02d:%02d:%02d" % [y, m + 1, d, hh, mm, ss]

func get_short_timestamp() -> String:
	var total_sec: int = int(floor(sim_time_seconds))
	var day: int = (total_sec / 86400) + 1
	var rem: int = total_sec % 86400
	var hh: int = rem / 3600
	var mm: int = (rem % 3600) / 60
	return "D%02d %02d:%02d" % [day, hh, mm]

func log_event(category: String, msg: String) -> void:
	var ts: String = get_short_timestamp()
	event_history.append({"ts": ts, "cat": category, "msg": msg})
	if event_history.size() > 60:
		event_history.remove_at(0)
	event_logged.emit(ts, category, msg)

func add_reputation(delta_rep: int) -> void:
	reputation = clampi(reputation + delta_rep, -100, 100)

func unlock_achievement(ach_id: String) -> bool:
	if unlocked_achievements.has(ach_id):
		return false
	for a in ACHIEVEMENTS:
		if str(a["id"]) == ach_id:
			unlocked_achievements.append(ach_id)
			var rew: int = int(a.get("reward", 0))
			if rew > 0:
				add_credits(rew)
			log_event("CONTRACT", "ODZNACZENIE: %s (+%d CR)" % [str(a["title"]), rew])
			var a_mgr = get_node_or_null("/root/AudioManager")
			if a_mgr:
				a_mgr.play_sfx("dock_clamp", 0.72)
			achievement_unlocked.emit(ach_id, str(a["title"]), rew)
			return true
	return false

func get_achievement_progress(ach_id: String) -> String:
	if unlocked_achievements.has(ach_id):
		return "ODBLOKOWANE"
	if ach_id == "soft_docker":
		return "%d / 3" % mini(soft_dock_count, 3)
	elif ach_id == "miner_100":
		return "%.0f / 100 t" % minf(total_mined_tons, 100.0)
	elif ach_id == "jupiter_orbit":
		return "%d° / 360°" % mini(360, int(roundf(rad_to_deg(jupiter_angle_accum))))
	elif ach_id == "streak_master":
		return "%d / 3" % mini(delivery_streak, 3)
	return ""

func check_rank_achievement() -> void:
	var rk := get_pilot_rank()
	if bool(rk.get("is_max", false)):
		unlock_achievement("belt_legend")

func get_streak_multiplier() -> float:
	if delivery_streak <= 0:
		return 1.0
	elif delivery_streak == 1:
		return 1.1
	elif delivery_streak == 2:
		return 1.25
	return 1.5

func get_pilot_rank() -> Dictionary:
	var cur_idx: int = 0
	for i in range(PILOT_RANKS.size()):
		var r: Dictionary = PILOT_RANKS[i]
		if total_deliveries >= int(r["deliveries"]) and reputation >= int(r["rep"]):
			cur_idx = i
	var cur: Dictionary = PILOT_RANKS[cur_idx]
	if cur_idx + 1 >= PILOT_RANKS.size():
		return {
			"title": cur["title"],
			"next_title": "",
			"missing_deliveries": 0,
			"missing_rep": 0,
			"is_max": true
		}
	var nxt: Dictionary = PILOT_RANKS[cur_idx + 1]
	return {
		"title": cur["title"],
		"next_title": nxt["title"],
		"missing_deliveries": maxi(0, int(nxt["deliveries"]) - total_deliveries),
		"missing_rep": maxi(0, int(nxt["rep"]) - reputation),
		"is_max": false
	}

func get_short_goal_text() -> String:
	var next_ship := get_next_ship_info()
	if not next_ship.is_empty():
		var price: int = int(next_ship["price"])
		var missing_cr: int = maxi(0, price - credits)
		if missing_cr > 0:
			return "CEL: %s — brakuje %d CR" % [next_ship["name"], missing_cr]
		return "CEL: Możesz kupić %s!" % next_ship["name"]
	var rk := get_pilot_rank()
	if not bool(rk["is_max"]):
		return "RANGA -> %s: brak %d zlec., %d REP" % [rk["next_title"], int(rk["missing_deliveries"]), int(rk["missing_rep"])]
	return "Osiągnięto najwyższą rangę i klasę statku!"

func add_faction_rep(faction: String, delta_rep: int) -> void:
	var f: String = faction.to_upper()
	if not faction_rep.has(f):
		f = "UN"
	faction_rep[f] = clampi(int(faction_rep[f]) + delta_rep, -100, 100)
	reputation = int(roundf(float(int(faction_rep["UN"]) + int(faction_rep["MCR"]) + int(faction_rep["OPA"])) / 3.0))

func get_faction_rep(faction: String) -> int:
	return int(faction_rep.get(faction.to_upper(), 0))

func is_faction_hostile(faction: String) -> bool:
	return get_faction_rep(faction) <= -30

func probe_node(node_id: String) -> Dictionary:
	var n = get_node_or_null(node_id)
	if not n:
		return {"found": false, "id": node_id, "voltage": 0.0, "continuity": "BRAK WĘZŁA", "fault": -1}
	var continuity: String = "CIĄGŁOŚĆ OK"
	if n.fault_state == SystemNodeScript.FaultState.SHORT_CIRCUIT or n.health <= 0.0:
		continuity = "SPALONY / PRZERWA"
	elif n.fault_state == SystemNodeScript.FaultState.LEAK:
		continuity = "WYCIEK CIŚNIENIA"
	elif n.fault_state == SystemNodeScript.FaultState.JAMMED:
		continuity = "ZACIĘCIE MECHANICZNE"
	elif not n.is_enabled:
		continuity = "OBWÓD OTWARTY (OFF)"
	return {
		"found": true,
		"id": n.id,
		"voltage": n.voltage_in,
		"pressure": n.pressure_in,
		"health": n.health,
		"enabled": n.is_enabled,
		"continuity": continuity,
		"fault": n.fault_state,
		"fault_tier": n.fault_tier,
		"short_pair": bus_short_pair if node_id == "fuse_01" else ""
	}

func _roll_fault_tier() -> int:
	var r: float = randf()
	if r < 0.55:
		return 1
	elif r < 0.85:
		return 2
	return 3

func _mark_fault(n: Node, f_state: int) -> void:
	if not n:
		return
	n.fault_state = f_state
	n.fault_tier = _roll_fault_tier()
	if n.fault_tier == 3:
		n.cascade_timer = 45.0
		log_event("ALARM", "KRYTYCZNA AWARIA [TIER 3] w %s — ryzyko kaskady za 45s!" % n.id)

func trigger_random_fault() -> String:
	var roll = randi() % 6
	if roll == 0:
		var cooling = get_node_or_null("cooling_01")
		if cooling:
			_mark_fault(cooling, SystemNodeScript.FaultState.LEAK)
			return "cooling"
	elif roll == 1:
		var life = get_node_or_null("life_support_01")
		if life:
			_mark_fault(life, SystemNodeScript.FaultState.LEAK)
			return "life_support"
	elif roll == 2:
		var reactor = get_node_or_null("reactor_01")
		if reactor:
			_mark_fault(reactor, SystemNodeScript.FaultState.JAMMED)
			return "reactor"
	elif roll == 3:
		var rcs = get_node_or_null("rcs_01")
		if rcs:
			_mark_fault(rcs, SystemNodeScript.FaultState.JAMMED)
			return "rcs"
	elif roll == 4:
		if blow_fuse("fuse_01"):
			return "fuse"
	elif roll == 5:
		var radar = get_node_or_null("radar_01")
		if radar:
			_mark_fault(radar, SystemNodeScript.FaultState.JAMMED)
			return "radar"
	return "none"

func get_repair_requirement(node_id: String) -> Dictionary:
	var n = get_node_or_null(node_id)
	if not n or (n.fault_state == SystemNodeScript.FaultState.OK and n.health >= 50.0):
		return {"can_repair": false, "hint": "Brak awarii."}

	if node_id == "cooling_01":
		if n.is_enabled or cooling_valve > 0.25:
			return {"can_repair": false, "hint": "KROK 1/2: Wyłącz pompę [OFF] i skręć zawór na 20%!"}
		if seal_patches < 1 and scrap_parts < 1:
			return {"can_repair": false, "hint": "KROK 2/2: Brak łaty lub złomu (stwórz w [M])!"}
		return {"can_repair": true, "hint": "KROK 2/2: Gotowe — uszczelnij (-1 łata/złom)"}

	elif node_id == "reactor_01":
		if n.is_enabled or reactor_rods > 30.0:
			return {"can_repair": false, "hint": "KROK 1/2: Wciśnij SCRAM [OFF] i opuść pręty <= 30%!"}
		if scrap_parts < 1:
			return {"can_repair": false, "hint": "KROK 2/2: Potrzeba 1 szt. złomu do naprawy napędu!"}
		return {"can_repair": true, "hint": "KROK 2/2: Gotowe — odblokuj pręty (-1 złom)"}

	elif node_id == "rcs_01":
		if n.is_enabled:
			return {"can_repair": false, "hint": "KROK 1/2: Zamknij zawór główny RCS przed serwisem!"}
		return {"can_repair": true, "hint": "KROK 2/2: Gotowe — przedmuchaj i odblokuj zawór"}

	elif node_id == "life_support_01":
		if n.is_enabled:
			return {"can_repair": false, "hint": "KROK 1/2: Wyłącz płuczkę O2 [OFF] przed wymianą filtra!"}
		if seal_patches < 1 and scrap_parts < 1:
			return {"can_repair": false, "hint": "KROK 2/2: Brak łaty lub złomu (stwórz w [M])!"}
		return {"can_repair": true, "hint": "KROK 2/2: Gotowe — wymień filtr (-1 łata/złom)"}

	elif node_id == "radar_01":
		if n.is_enabled:
			return {"can_repair": false, "hint": "KROK 1/2: Wyłącz zasilanie radaru [OFF] przed kalibracją!"}
		return {"can_repair": true, "hint": "KROK 2/2: Gotowe — skalibruj antenę radaru"}

	elif node_id == "engine_01":
		var br = get_node_or_null("breaker_01")
		if (br and br.is_enabled) or n.pressure_in > 50.0:
			return {"can_repair": false, "hint": "KROK 1/2: Ostudź silnik <= 50°C i wyłącz Breaker!"}
		if scrap_parts < 1:
			return {"can_repair": false, "hint": "KROK 2/2: Potrzeba 1 szt. złomu do remontu silnika!"}
		return {"can_repair": true, "hint": "KROK 2/2: Gotowe — wyremontuj silnik (-1 złom)"}

	elif node_id == "mining_01":
		if n.is_enabled:
			return {"can_repair": false, "hint": "KROK 1/2: Wyłącz laser [OFF] przed serwisem soczewki!"}
		if scrap_parts < 1:
			return {"can_repair": false, "hint": "KROK 2/2: Potrzeba 1 szt. złomu do naprawy lasera!"}
		return {"can_repair": true, "hint": "KROK 2/2: Gotowe — napraw laser (-1 złom)"}

	return {"can_repair": true, "hint": "Gotowe do naprawy."}

func repair_system_stepped(node_id: String) -> bool:
	var req := get_repair_requirement(node_id)
	if not bool(req["can_repair"]):
		return false
	if node_id in ["cooling_01", "life_support_01"]:
		if seal_patches > 0:
			seal_patches -= 1
		elif scrap_parts > 0:
			scrap_parts -= 1
		else:
			return false
	elif node_id in ["reactor_01", "engine_01", "mining_01"]:
		if scrap_parts > 0:
			scrap_parts -= 1
		else:
			return false
	var ok := repair_system(node_id)
	if ok:
		log_event("SYSTEM", "Naprawiono moduł %s (przywróć zasilanie/zawory)." % node_id)
	return ok

func repair_system(node_id: String) -> bool:
	var n = get_node_or_null(node_id)
	if not n:
		return false
	n.repair()
	if node_id == "cooling_01":
		n.pressure_in = 100.0
	elif node_id == "life_support_01":
		n.pressure_in = min(100.0, n.pressure_in + 25.0)
	elif node_id == "reactor_01":
		n.pressure_in = reactor_rods
	propagate_voltage()
	return true

func refuel_ship_systems() -> void:
	var life = get_node_or_null("life_support_01")
	if life:
		life.pressure_in = 100.0
	var cooling = get_node_or_null("cooling_01")
	if cooling:
		cooling.pressure_in = 100.0

func add_credits(amount: int) -> void:
	credits = credits + amount

func charge_sos_fee(amount: int = 300) -> void:
	hit_zero_fuel_no_sos = false
	credits -= amount
	add_reputation(-4)

func is_hotspot_faulted(hotspot_id: String) -> bool:
	var id_map := {
		"breaker": "fuse_01",
		"engine": "engine_01",
		"rcs": "rcs_01",
		"cooling": "cooling_01",
		"reactor": "reactor_01",
		"life_support": "life_support_01",
		"radar": "radar_01",
		"mining": "mining_01"
	}
	if hotspot_id == "breaker":
		var br = get_node_or_null("breaker_01")
		var fu = get_node_or_null("fuse_01")
		return fuse_jumper_active or (br != null and not br.is_enabled) or (fu != null and (not fu.is_enabled or fu.health <= 0.0))
	var nid: String = id_map.get(hotspot_id, "")
	if nid.is_empty():
		return false
	var n = get_node_or_null(nid)
	if not n:
		return false
	if n.fault_state != SystemNodeScript.FaultState.OK or n.health < 50.0:
		return true
	if nid in ["rcs_01", "cooling_01", "reactor_01", "life_support_01"] and not n.is_enabled:
		return true
	return false

func buy_spare_fuse() -> bool:
	if credits < fuse_price:
		return false
	credits -= fuse_price
	spare_fuses += 1
	return true

func buy_scrap_pack() -> bool:
	if credits < scrap_pack_price:
		return false
	credits -= scrap_pack_price
	scrap_parts += 2
	return true
