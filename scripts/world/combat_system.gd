extends Node

# CombatSystem: Samoobrona kinetyczna z fizyką newtonowską dla wrogów (rotacja, ciąg główny, grawitacja) i klasami statków.

const ENEMY_CLASSES: Array[Dictionary] = [
	{
		"id": "scout", "name": "SCOUT-DRONE", "tier_tag": "NISKI",
		"hp": 80.0, "mass": 6.0, "thrust": 110.0, "turn_speed": 2.4,
		"radius": 18.0, "damage": 10.0, "fire_cd": 1.5, "proj_speed": 1500.0, "pay_mult": 0.9
	},
	{
		"id": "raider", "name": "PIRAT-RAIDER", "tier_tag": "ŚREDNI",
		"hp": 150.0, "mass": 11.0, "thrust": 170.0, "turn_speed": 1.7,
		"radius": 26.0, "damage": 16.0, "fire_cd": 2.0, "proj_speed": 1650.0, "pay_mult": 1.4
	},
	{
		"id": "corvette", "name": "CORVETTE-MK2", "tier_tag": "WYSOKI",
		"hp": 260.0, "mass": 18.0, "thrust": 230.0, "turn_speed": 1.15,
		"radius": 36.0, "damage": 22.0, "fire_cd": 2.5, "proj_speed": 1750.0, "pay_mult": 2.1
	}
]

var projectiles: Array[Dictionary] = []
var enemies: Array[Dictionary] = []

func spawn_bounty_enemy(pos: Vector2, payout: int, class_idx: int = 1, contract_uid: int = -1) -> void:
	var cls: Dictionary = ENEMY_CLASSES[clampi(class_idx, 0, ENEMY_CLASSES.size() - 1)]
	enemies.append({
		"pos": pos,
		"vel": Vector2.ZERO,
		"rot": randf_range(-PI, PI),
		"mass": float(cls["mass"]),
		"thrust": float(cls["thrust"]),
		"turn_speed": float(cls["turn_speed"]),
		"hp": float(cls["hp"]),
		"max_hp": float(cls["hp"]),
		"radius": float(cls["radius"]),
		"damage": float(cls["damage"]),
		"fire_cd_base": float(cls["fire_cd"]),
		"fire_cd": float(cls["fire_cd"]),
		"proj_speed": float(cls["proj_speed"]),
		"payout": payout,
		"contract_uid": contract_uid,
		"is_bounty": true,
		"aggro": false,
		"thrusting": false,
		"name": cls["name"],
		"tier_tag": cls["tier_tag"]
	})

func spawn_player_projectile(origin: Vector2, vel: Vector2, damage: float = 28.0) -> void:
	projectiles.append({
		"pos": origin,
		"vel": vel,
		"life": 120.0,
		"from_player": true,
		"damage": damage
	})

func _hits_celestial_body(pos: Vector2, map_data) -> bool:
	if not map_data:
		return false
	if pos.distance_to(map_data.star_pos) <= map_data.star_radius:
		return true
	for b in map_data.bodies:
		var bp: Vector2 = map_data.get_body_pos(b)
		if pos.distance_to(bp) <= float(b["radius"]):
			return true
	for m in map_data.moons:
		if pos.distance_to(map_data.get_moon_pos(m)) <= float(m["radius"]):
			return true
	for a in map_data.asteroids:
		if pos.distance_to(a["pos"]) <= float(a["radius"]):
			return true
	return false

func _is_near_station(pos: Vector2, map_data, safe_dist: float) -> bool:
	if not map_data:
		return false
	for st in map_data.stations:
		if pos.distance_to(st["pos"]) <= safe_dist:
			return true
	return false

func _compute_lead_dir(shooter_pos: Vector2, shooter_vel: Vector2, target_pos: Vector2, target_vel: Vector2, proj_speed: float) -> Vector2:
	var rel_pos: Vector2 = target_pos - shooter_pos
	var dist: float = rel_pos.length()
	if dist <= 1.0:
		return Vector2.RIGHT
	var t_flight: float = clampf(dist / maxf(proj_speed, 100.0), 0.0, 4.0)
	var predicted_pos: Vector2 = target_pos + (target_vel - shooter_vel) * t_flight
	return (predicted_pos - shooter_pos).normalized()

func step_combat(dt: float, ship: RigidBody2D, sim: Node, dock: Node) -> void:
	if not ship:
		return
	var map_data = dock.map_data if (dock and "map_data" in dock) else null

	# 1. Ruch pocisków pod wpływem grawitacji i kolizje
	for i in range(projectiles.size() - 1, -1, -1):
		var p: Dictionary = projectiles[i]
		var prev_pos: Vector2 = p["pos"]
		if map_data:
			var g_acc: Vector2 = map_data.compute_gravity_at(prev_pos)["accel"]
			p["vel"] += g_acc * dt
		var next_pos: Vector2 = prev_pos + p["vel"] * dt
		p["pos"] = next_pos
		p["life"] = float(p["life"]) - dt

		var hit: bool = false
		if _hits_celestial_body(next_pos, map_data) or next_pos.length() > 500000.0:
			hit = true
		elif bool(p["from_player"]):
			for j in range(enemies.size() - 1, -1, -1):
				var e: Dictionary = enemies[j]
				var closest: Vector2 = Geometry2D.get_closest_point_to_segment(e["pos"], prev_pos, next_pos)
				var d_miss: float = closest.distance_to(e["pos"])
				if d_miss <= float(e["radius"]):
					e["hp"] = float(e["hp"]) - float(p["damage"])
					e["aggro"] = true
					hit = true
					if float(e["hp"]) <= 0.0:
						_on_enemy_destroyed(j, ship, sim, dock)
					break
				elif not bool(e["aggro"]) and d_miss <= 1800.0:
					e["aggro"] = true
					if "time_scale_idx" in ship and ship.time_scale_idx > 0:
						ship._set_time_warp_idx(0)
					if "hud" in ship and ship.hud and ship.hud.has_method("show_alert"):
						ship.hud.show_alert("WRÓG WYKRYŁ OSTRZAŁ I RUSZA DO ATAKU!", 4.0)
			if not hit and dock and "npc_traffic" in dock and dock.npc_traffic:
				var npc_list: Array = dock.npc_traffic.npcs
				for ni in range(npc_list.size()):
					var npc: Dictionary = npc_list[ni]
					var closest_n: Vector2 = Geometry2D.get_closest_point_to_segment(npc["pos"], prev_pos, next_pos)
					if closest_n.distance_to(npc["pos"]) <= 26.0:
						npc["hp"] = float(npc.get("hp", 90.0)) - float(p["damage"])
						npc["hostile_aggro"] = true
						var n_fac: String = str(npc.get("faction", "UN"))
						hit = true
						if float(npc["hp"]) <= 0.0:
							if sim:
								sim.add_faction_rep(n_fac, -25)
								sim.scrap_parts += 1
								sim.log_event("COMBAT", "Zniszczono %s [%s]! (-25 REP %s, +1 złom)" % [npc["name"], n_fac, n_fac])
							if "hud" in ship and ship.hud and ship.hud.has_method("show_alert"):
								ship.hud.show_alert("ZNISZCZONO %s [%s]! (-25 REP %s)" % [npc["name"], n_fac, n_fac], 4.5)
							dock.npc_traffic.respawn_npc(ni)
						else:
							if sim:
								sim.add_faction_rep(n_fac, -5)
								sim.log_event("COMBAT", "Ostrzelano %s [%s] (%d HP, -5 REP)" % [npc["name"], n_fac, int(npc["hp"])])
							if "hud" in ship and ship.hud and ship.hud.has_method("show_alert"):
								ship.hud.show_alert("UWAGA! OSTRZELANO %s [%s]!" % [npc["name"], n_fac], 3.0)
						break
		else:
			var closest_s: Vector2 = Geometry2D.get_closest_point_to_segment(ship.global_position, prev_pos, next_pos)
			if closest_s.distance_to(ship.global_position) <= 58.0:
				hit = true
				var dmg: float = float(p["damage"])
				if sim:
					sim.apply_hull_damage(dmg)
					sim.log_event("COMBAT", "Trafienie w kadłub (-%d HP)" % int(dmg))
				var a_mgr = ship.get_node_or_null("/root/AudioManager")
				if a_mgr:
					a_mgr.play_sfx("hull_hit", 0.78)
				if "hud" in ship and ship.hud and ship.hud.has_method("show_alert"):
					ship.hud.show_alert("TRAFIENIE W KADŁUB! (-%d HP + USZKODZENIE SYSTEMU)" % int(dmg), 4.0)

		if hit or float(p["life"]) <= 0.0:
			projectiles.remove_at(i)

	# 2. Fizyka newtonowska wrogów (identyczne zasady jak gracz: obrót RCS + ciąg główny w przód)
	var player_safe: bool = _is_near_station(ship.global_position, map_data, 2000.0)
	for e in enemies:
		e["thrusting"] = false
		if map_data:
			var g_e: Vector2 = map_data.compute_gravity_at(e["pos"])["accel"]
			e["vel"] += g_e * dt

		var to_player: Vector2 = ship.global_position - e["pos"]
		var dist: float = to_player.length()

		if not bool(e["aggro"]):
			if dist < 9000.0 and not player_safe:
				e["aggro"] = true
				if "time_scale_idx" in ship and ship.time_scale_idx > 0:
					ship._set_time_warp_idx(0)
				if "hud" in ship and ship.hud and ship.hud.has_method("show_alert"):
					ship.hud.show_alert("WYKRYTO WROGA (%s) — ZWOLNIONO CZAS DO 1x!" % e["name"], 4.0)
		elif dist > 24000.0 or player_safe:
			e["aggro"] = false

		if bool(e["aggro"]) and dist > 1.0:
			var dir_to_p: Vector2 = to_player / dist
			var desired_vel: Vector2 = dir_to_p * 145.0 if dist > 1900.0 else dir_to_p.rotated(PI * 0.45) * 95.0
			var delta_v: Vector2 = desired_vel - e["vel"]
			if delta_v.length() > 15.0:
				var target_ang: float = delta_v.angle()
				var ang_diff: float = wrapf(target_ang - float(e["rot"]), -PI, PI)
				var max_turn: float = float(e["turn_speed"]) * dt
				e["rot"] = wrapf(float(e["rot"]) + clampf(ang_diff, -max_turn, max_turn), -PI, PI)
				if absf(ang_diff) < 0.45:
					var accel: float = float(e["thrust"]) / maxf(1.0, float(e["mass"]))
					e["vel"] += Vector2.RIGHT.rotated(float(e["rot"])) * accel * dt
					e["thrusting"] = true

			e["fire_cd"] = float(e["fire_cd"]) - dt
			if dist < 5200.0 and float(e["fire_cd"]) <= 0.0:
				e["fire_cd"] = float(e["fire_cd_base"]) * randf_range(0.85, 1.2)
				var p_spd: float = float(e["proj_speed"])
				var lead_dir: Vector2 = _compute_lead_dir(e["pos"], e["vel"], ship.global_position, ship.linear_velocity, p_spd)
				lead_dir = lead_dir.rotated(randf_range(-0.04, 0.04))
				var shot_vel: Vector2 = e["vel"] + lead_dir * p_spd
				projectiles.append({
					"pos": e["pos"] + lead_dir * (float(e["radius"]) + 8.0),
					"vel": shot_vel,
					"life": 120.0,
					"from_player": false,
					"damage": float(e["damage"])
				})

		e["pos"] += e["vel"] * dt

	# 3. Wrogie statki NPC należące do wrogich frakcji (reputacja <= -30 lub ostrzelane) oraz patrole kontrabandy
	if dock and "npc_traffic" in dock and dock.npc_traffic and sim:
		var contraband_factions: Array[String] = []
		if "active_contracts" in dock:
			for ac in dock.active_contracts:
				if str(ac.get("type", "")) == "CONTRABAND":
					var ofac: String = str(ac.get("oppose_faction", ""))
					if not ofac.is_empty() and not contraband_factions.has(ofac):
						contraband_factions.append(ofac)
		for npc in dock.npc_traffic.npcs:
			var n_fac: String = str(npc.get("faction", "UN"))
			var n_pos: Vector2 = npc["pos"]
			var dist_n: float = n_pos.distance_to(ship.global_position)
			if not bool(npc.get("hostile_aggro", false)) and contraband_factions.has(n_fac) and dist_n < 4200.0 and not player_safe:
				if not bool(npc.get("contraband_checked", false)):
					npc["contraband_checked"] = true
					if randf() < 0.65:
						npc["hostile_aggro"] = true
						sim.add_faction_rep(n_fac, -6)
						sim.log_event("ALARM", "Patrol %s wykrył kontrabandę! (-6 REP %s)" % [n_fac, n_fac])
						if "time_scale_idx" in ship and ship.time_scale_idx > 0:
							ship._set_time_warp_idx(0)
						var a_mgr_c = ship.get_node_or_null("/root/AudioManager")
						if a_mgr_c:
							a_mgr_c.play_sfx("alarm", 0.7)
						if "hud" in ship and ship.hud and ship.hud.has_method("show_alert"):
							ship.hud.show_alert("ALARM! PATROL %s WYKRYŁ KONTRABANDĘ!" % n_fac, 4.5)
			var is_hostile: bool = bool(npc.get("hostile_aggro", false)) or (sim.has_method("is_faction_hostile") and sim.is_faction_hostile(n_fac))
			if not is_hostile:
				continue
			if dist_n < 6800.0 and not player_safe:
				if "time_scale_idx" in ship and ship.time_scale_idx > 0:
					ship._set_time_warp_idx(0)
				npc["fire_cd"] = float(npc.get("fire_cd", 2.2)) - dt
				if float(npc["fire_cd"]) <= 0.0:
					npc["fire_cd"] = randf_range(1.9, 2.6)
					var n_vel: Vector2 = npc.get("dir", Vector2.RIGHT) * float(npc.get("speed", 100.0))
					var p_spd: float = 1550.0
					var lead_dir: Vector2 = _compute_lead_dir(n_pos, n_vel, ship.global_position, ship.linear_velocity, p_spd)
					lead_dir = lead_dir.rotated(randf_range(-0.045, 0.045))
					projectiles.append({
						"pos": n_pos + lead_dir * 32.0,
						"vel": n_vel + lead_dir * p_spd,
						"life": 120.0,
						"from_player": false,
						"damage": 12.0
					})

func _on_enemy_destroyed(idx: int, ship: RigidBody2D, sim: Node, dock: Node) -> void:
	var e: Dictionary = enemies[idx]
	var pay: int = int(e["payout"])
	var is_bounty: bool = bool(e["is_bounty"])
	var c_uid: int = int(e.get("contract_uid", -1))
	enemies.remove_at(idx)

	var streak_bonus: int = 0
	var s_mult: float = 1.0
	if sim:
		if is_bounty and sim.has_method("get_streak_multiplier"):
			s_mult = sim.get_streak_multiplier()
			streak_bonus = int(roundf(float(pay) * (s_mult - 1.0)))
			pay += streak_bonus
			sim.delivery_streak += 1
			sim.total_deliveries += 1
			if sim.has_method("unlock_achievement"):
				sim.unlock_achievement("first_delivery")
				if sim.delivery_streak >= 3:
					sim.unlock_achievement("streak_master")
				sim.check_rank_achievement()
		if str(e.get("name", "")) == "CORVETTE-MK2" and sim.ship_tier == 0 and sim.has_method("unlock_achievement"):
			sim.unlock_achievement("david_vs_goliath")
		sim.add_credits(pay)
		sim.add_reputation(10)
		sim.scrap_parts += 1
		sim.log_event("COMBAT", "Zniszczono %s! +%d CR, +10 REP, +1 złom" % [e["name"], pay])
		if streak_bonus > 0:
			sim.log_event("CONTRACT", "BONUS SERII (x%.2f): +%d CR" % [s_mult, streak_bonus])
	if dock and is_bounty:
		if "active_contracts" in dock:
			for ci in range(dock.active_contracts.size() - 1, -1, -1):
				if int(dock.active_contracts[ci].get("uid", -2)) == c_uid:
					dock.active_contracts.remove_at(ci)
					dock.deliveries += 1
					dock._sync_tracked_fields()
					break
		elif dock.active_contract_type == "COMBAT":
			dock.active_target_index = -1
			dock.active_contract_type = "FREIGHT"
			dock.deliveries += 1
	if "hud" in ship and ship.hud and ship.hud.has_method("show_alert"):
		ship.hud.show_alert("CEL ZNISZCZONY! +%d CR | +10 REP | +1 ZŁOM" % pay, 5.0)
