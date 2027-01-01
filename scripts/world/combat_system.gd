extends Node

# CombatSystem: Samoobrona kinetyczna z grawitacją na pociskach, przewidywanym celowaniem wrogów i realistycznymi hitboxami.

var projectiles: Array[Dictionary] = []
var enemies: Array[Dictionary] = []

func spawn_bounty_enemy(pos: Vector2, payout: int) -> void:
	enemies.append({
		"pos": pos,
		"vel": Vector2.ZERO,
		"hp": 160.0,
		"max_hp": 160.0,
		"payout": payout,
		"fire_cd": 1.6,
		"strafe_sign": 1.0 if randf() < 0.5 else -1.0,
		"strafe_timer": 2.5,
		"is_bounty": true,
		"name": "PIRAT-RAIDER"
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
	for a in map_data.asteroids:
		if pos.distance_to(a["pos"]) <= float(a["radius"]):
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
				if closest.distance_to(e["pos"]) <= 24.0:
					e["hp"] = float(e["hp"]) - float(p["damage"])
					hit = true
					if float(e["hp"]) <= 0.0:
						_on_enemy_destroyed(j, ship, sim, dock)
					break
		else:
			var closest_s: Vector2 = Geometry2D.get_closest_point_to_segment(ship.global_position, prev_pos, next_pos)
			if closest_s.distance_to(ship.global_position) <= 58.0:
				hit = true
				if sim:
					sim.apply_hull_damage(16.0)
				if "hud" in ship and ship.hud and ship.hud.has_method("show_alert"):
					ship.hud.show_alert("TRAFIENIE W KADŁUB! (-16 HP + USZKODZENIE SYSTEMU)", 4.0)

		if hit or float(p["life"]) <= 0.0:
			projectiles.remove_at(i)

	# 2. Zachowanie wrogów (grawitacja, uniki, strzał z wyprzedzeniem)
	for e in enemies:
		if map_data:
			var g_e: Vector2 = map_data.compute_gravity_at(e["pos"])["accel"]
			e["vel"] += g_e * dt

		e["strafe_timer"] = float(e["strafe_timer"]) - dt
		if float(e["strafe_timer"]) <= 0.0:
			e["strafe_timer"] = randf_range(1.5, 3.2)
			e["strafe_sign"] = -float(e["strafe_sign"])

		var to_player: Vector2 = ship.global_position - e["pos"]
		var dist: float = to_player.length()
		if dist < 24000.0 and dist > 1.0:
			var dir: Vector2 = to_player / dist
			var desired_vel: Vector2
			if dist > 1600.0:
				desired_vel = dir * 420.0 + dir.rotated(PI * 0.5) * 120.0 * float(e["strafe_sign"])
			else:
				desired_vel = dir.rotated(PI * 0.42 * float(e["strafe_sign"])) * 320.0
			e["vel"] = e["vel"].move_toward(desired_vel, 340.0 * dt)
			e["pos"] += e["vel"] * dt

			e["fire_cd"] = float(e["fire_cd"]) - dt
			if dist < 5500.0 and float(e["fire_cd"]) <= 0.0:
				e["fire_cd"] = randf_range(1.4, 2.0)
				var enemy_proj_spd: float = 1650.0
				var lead_dir: Vector2 = _compute_lead_dir(e["pos"], e["vel"], ship.global_position, ship.linear_velocity, enemy_proj_spd)
				lead_dir = lead_dir.rotated(randf_range(-0.045, 0.045))
				var shot_vel: Vector2 = e["vel"] + lead_dir * enemy_proj_spd
				projectiles.append({
					"pos": e["pos"] + lead_dir * 30.0,
					"vel": shot_vel,
					"life": 120.0,
					"from_player": false,
					"damage": 16.0
				})
		else:
			e["pos"] += e["vel"] * dt

func _on_enemy_destroyed(idx: int, ship: RigidBody2D, sim: Node, dock: Node) -> void:
	var e: Dictionary = enemies[idx]
	var pay: int = int(e["payout"])
	var is_bounty: bool = bool(e["is_bounty"])
	enemies.remove_at(idx)

	if sim:
		sim.add_credits(pay)
		sim.add_reputation(10)
		sim.scrap_parts += 1
	if dock and is_bounty and dock.active_contract_type == "COMBAT":
		dock.active_target_index = -1
		dock.active_contract_type = "FREIGHT"
		dock.deliveries += 1
	if "hud" in ship and ship.hud and ship.hud.has_method("show_alert"):
		ship.hud.show_alert("CEL ZNISZCZONY! +%d CR | +10 REP | +1 ZŁOM" % pay, 5.0)
