extends Node

# CombatSystem: Samoobrona kinetyczna, pociski z fizyką newtonowską (dziedziczenie prędkości) i cele wrogie.

var projectiles: Array[Dictionary] = []
var enemies: Array[Dictionary] = []

func spawn_bounty_enemy(pos: Vector2, payout: int) -> void:
	enemies.append({
		"pos": pos,
		"vel": Vector2.ZERO,
		"hp": 100.0,
		"max_hp": 100.0,
		"payout": payout,
		"fire_cd": 2.0,
		"is_bounty": true,
		"name": "PIRAT-RAIDER"
	})

func spawn_player_projectile(origin: Vector2, vel: Vector2, damage: float = 34.0) -> void:
	projectiles.append({
		"pos": origin,
		"vel": vel,
		"life": 3.5,
		"from_player": true,
		"damage": damage
	})

func step_combat(dt: float, ship: RigidBody2D, sim: Node, dock: Node) -> void:
	if not ship:
		return

	# 1. Ruch i trafienia pocisków
	for i in range(projectiles.size() - 1, -1, -1):
		var p: Dictionary = projectiles[i]
		var prev_pos: Vector2 = p["pos"]
		var next_pos: Vector2 = prev_pos + p["vel"] * dt
		p["pos"] = next_pos
		p["life"] = float(p["life"]) - dt

		var hit: bool = false
		if bool(p["from_player"]):
			for j in range(enemies.size() - 1, -1, -1):
				var e: Dictionary = enemies[j]
				var closest: Vector2 = Geometry2D.get_closest_point_to_segment(e["pos"], prev_pos, next_pos)
				if closest.distance_to(e["pos"]) <= 55.0:
					e["hp"] = float(e["hp"]) - float(p["damage"])
					hit = true
					if float(e["hp"]) <= 0.0:
						_on_enemy_destroyed(j, ship, sim, dock)
					break
		else:
			var closest_s: Vector2 = Geometry2D.get_closest_point_to_segment(ship.global_position, prev_pos, next_pos)
			if closest_s.distance_to(ship.global_position) <= 75.0:
				hit = true
				if sim:
					sim.apply_hull_damage(12.0)
				if "hud" in ship and ship.hud and ship.hud.has_method("show_alert"):
					ship.hud.show_alert("TRAFIENIE W KADŁUB! (-12 HP)", 3.5)

		if hit or float(p["life"]) <= 0.0:
			projectiles.remove_at(i)

	# 2. Zachowanie wrogów
	for e in enemies:
		var to_player: Vector2 = ship.global_position - e["pos"]
		var dist: float = to_player.length()
		if dist < 16000.0 and dist > 1.0:
			var dir: Vector2 = to_player / dist
			var desired_vel: Vector2 = dir * 240.0 if dist > 1400.0 else dir.rotated(PI * 0.45) * 180.0
			e["vel"] = e["vel"].move_toward(desired_vel, 180.0 * dt)
			e["pos"] += e["vel"] * dt

			e["fire_cd"] = float(e["fire_cd"]) - dt
			if dist < 4800.0 and float(e["fire_cd"]) <= 0.0:
				e["fire_cd"] = 2.6
				var shot_vel: Vector2 = e["vel"] + dir * 1350.0
				projectiles.append({
					"pos": e["pos"] + dir * 45.0,
					"vel": shot_vel,
					"life": 3.5,
					"from_player": false,
					"damage": 12.0
				})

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
