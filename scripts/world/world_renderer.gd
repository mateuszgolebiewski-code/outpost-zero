extends Node2D

# WorldRenderer: Rysowanie układu planetarnego (sprite'y gwiazdy, planet, asteroid, stacji i NPC).

const UiTheme = preload("res://scripts/ui/ui_theme.gd")

var map_data
var dock_node: Node
var npc_traffic: Node
var combat_system: Node
var _tex_cache: Dictionary = {}

func _get_tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path)
	_tex_cache[path] = tex
	return tex

func _draw() -> void:
	if not map_data or not dock_node:
		return

	var font = ThemeDB.fallback_font
	var cam_zoom: float = dock_node.get_camera_zoom()
	var inv_zoom = clamp(1.0 / cam_zoom, 1.0, 220.0)
	var label_font_size = int(clamp(14.0 * inv_zoom, 14.0, 2400.0))

	# 1. Linie orbit
	for b in map_data.bodies:
		draw_arc(map_data.star_pos, b["orbit"], 0.0, TAU, 160, Color(0.22, 0.3, 0.38, 0.35), 2.0 * inv_zoom)

	# 2. Gwiazda centralna (SOL)
	var star_tex := _get_tex("res://assets/sprites/world/star_sol.png")
	if star_tex:
		var sr: float = map_data.star_radius * 1.45
		draw_texture_rect(star_tex, Rect2(map_data.star_pos - Vector2(sr, sr), Vector2(sr * 2.0, sr * 2.0)), false)
	else:
		draw_circle(map_data.star_pos, map_data.star_radius * 1.4, Color(1.0, 0.65, 0.2, 0.14))
		draw_circle(map_data.star_pos, map_data.star_radius, Color(1.0, 0.82, 0.35, 0.95))
	draw_string(font, map_data.star_pos + Vector2(map_data.star_radius + 40.0 * inv_zoom, 0), "SOL", HORIZONTAL_ALIGNMENT_LEFT, -1, label_font_size, Color(1.0, 0.88, 0.55))

	# 3. Planety + strefy SOI + nazwy
	var rock_tex := _get_tex("res://assets/sprites/world/planet_rock.png")
	var gas_tex := _get_tex("res://assets/sprites/world/planet_gas.png")
	var planet_tex_map := {
		"MERKURY": "res://assets/sprites/world/planet_mercury.png",
		"WENUS": "res://assets/sprites/world/planet_venus.png",
		"ZIEMIA": "res://assets/sprites/world/planet_earth.png",
		"MARS": "res://assets/sprites/world/planet_mars.png",
		"JOWISZ": "res://assets/sprites/world/planet_jupiter.png",
		"SATURN": "res://assets/sprites/world/planet_saturn.png",
		"URAN": "res://assets/sprites/world/planet_uranus.png",
		"NEPTUN": "res://assets/sprites/world/planet_neptune.png"
	}
	for b in map_data.bodies:
		var p = Vector2.RIGHT.rotated(b["angle"]) * b["orbit"]
		var r: float = b["radius"]
		var soi: float = map_data.get_body_soi(b)
		var unique_path: String = planet_tex_map.get(String(b["name"]).to_upper(), "")
		var unique_tex: Texture2D = _get_tex(unique_path) if not unique_path.is_empty() else null
		if unique_tex:
			var aspect: float = float(unique_tex.get_width()) / maxf(1.0, float(unique_tex.get_height()))
			draw_texture_rect(unique_tex, Rect2(p - Vector2(r * aspect, r), Vector2(r * 2.0 * aspect, r * 2.0)), false, Color.WHITE)
		else:
			var p_tex := gas_tex if r >= 850.0 else rock_tex
			if p_tex:
				var tint: Color = b["color"].lerp(Color.WHITE, 0.55)
				draw_texture_rect(p_tex, Rect2(p - Vector2(r, r), Vector2(r * 2.0, r * 2.0)), false, tint)
			else:
				draw_circle(p, r, b["color"])
				draw_arc(p, r + 24.0, 0.0, TAU, 48, Color(0.7, 0.85, 0.95, 0.3), 1.5 * inv_zoom)
		draw_arc(p, soi, 0.0, TAU, 64, Color(0.35, 0.65, 0.85, 0.12), 1.2 * inv_zoom)
		draw_string(font, p + Vector2(r + 18.0 * inv_zoom, 6.0 * inv_zoom), b["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, label_font_size, Color(0.78, 0.86, 0.94, 0.9))

	# 3b. Księżyce + orbity wokół planet
	var luna_tex := _get_tex("res://assets/sprites/world/moon_luna.png")
	for m in map_data.moons:
		var p_name: String = str(m.get("parent", "")).to_upper()
		var parent_pos := Vector2.ZERO
		for b in map_data.bodies:
			if str(b["name"]).to_upper() == p_name:
				parent_pos = map_data.get_body_pos(b)
				break
		var m_pos: Vector2 = map_data.get_moon_pos(m)
		var m_r: float = float(m["radius"])
		var m_orb: float = float(m["orbit"])
		draw_arc(parent_pos, m_orb, 0.0, TAU, 48, Color(0.42, 0.55, 0.68, 0.22), 1.0 * inv_zoom)
		if str(m["name"]).to_upper() == "KSIĘŻYC" and luna_tex:
			draw_texture_rect(luna_tex, Rect2(m_pos - Vector2(m_r, m_r), Vector2(m_r * 2.0, m_r * 2.0)), false, Color.WHITE)
		elif rock_tex:
			var m_tint: Color = m["color"].lerp(Color.WHITE, 0.4)
			draw_texture_rect(rock_tex, Rect2(m_pos - Vector2(m_r, m_r), Vector2(m_r * 2.0, m_r * 2.0)), false, m_tint)
		else:
			draw_circle(m_pos, m_r, m["color"])
		draw_arc(m_pos, map_data.get_moon_soi(m), 0.0, TAU, 36, Color(0.45, 0.72, 0.88, 0.10), 1.0 * inv_zoom)
		if cam_zoom >= 0.025:
			draw_string(font, m_pos + Vector2(m_r + 10.0 * inv_zoom, 5.0 * inv_zoom), m["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, int(label_font_size * 0.78), Color(0.70, 0.80, 0.88, 0.85))

	# 4. Asteroidy i proceduralne pola górnicze/szczątków
	var ast_textures: Array[Texture2D] = [
		_get_tex("res://assets/sprites/world/asteroid_01.png"),
		_get_tex("res://assets/sprites/world/asteroid_02.png"),
		_get_tex("res://assets/sprites/world/asteroid_03.png")
	]
	for i in range(map_data.asteroids.size()):
		var a = map_data.asteroids[i]
		var p: Vector2 = a["pos"]
		var r: float = a["radius"]
		var a_tex: Texture2D = ast_textures[i % ast_textures.size()]
		if a_tex:
			draw_texture_rect(a_tex, Rect2(p - Vector2(r, r), Vector2(r * 2.0, r * 2.0)), false)
		else:
			draw_circle(p, r, Color(0.32, 0.3, 0.28))
			draw_arc(p, r, 0.0, TAU, 20, Color(0.55, 0.52, 0.48), 1.0 * inv_zoom)

	var ore_tex := _get_tex("res://assets/sprites/world/ore_asteroid.png")
	var scrap_tex := _get_tex("res://assets/sprites/world/scrap_debris_01.png")
	for m in map_data.mining_nodes:
		if int(m["amount"]) <= 0:
			continue
		var mp: Vector2 = m["pos"]
		var mr: float = m["radius"]
		if m["kind"] == "ore":
			if ore_tex:
				draw_texture_rect(ore_tex, Rect2(mp - Vector2(mr, mr), Vector2(mr * 2.0, mr * 2.0)), false)
			else:
				draw_circle(mp, mr, Color(0.42, 0.30, 0.18))
				draw_arc(mp, mr, 0.0, TAU, 16, Color(0.88, 0.58, 0.24, 0.85), 1.4 * inv_zoom)
		else:
			if scrap_tex:
				draw_texture_rect(scrap_tex, Rect2(mp.x - mr * 0.9, mp.y - mr * 0.6, mr * 1.8, mr * 1.2), false)
			else:
				draw_rect(Rect2(mp.x - mr * 0.7, mp.y - mr * 0.5, mr * 1.4, mr), Color(0.28, 0.33, 0.36), true)
				draw_rect(Rect2(mp.x - mr * 0.7, mp.y - mr * 0.5, mr * 1.4, mr), Color(0.62, 0.72, 0.76, 0.85), false, 1.3 * inv_zoom)

	# 5. Stacje + nazwy
	var station_tex := _get_tex("res://assets/sprites/world/station_outpost.png")
	for i in range(map_data.stations.size()):
		var st = map_data.stations[i]
		var p: Vector2 = st["pos"]
		var is_docked_here = (dock_node.docked_index == i)
		var is_tracked_target = (dock_node.active_target_index == i)
		var is_other_target: bool = false
		if not is_tracked_target and "active_contracts" in dock_node:
			for ac in dock_node.active_contracts:
				if int(ac.get("target_idx", -1)) == i and (str(ac.get("type", "")) in ["FREIGHT", "FRAGILE", "CONTRABAND"] or bool(ac.get("salvage_collected", false))):
					is_other_target = true
					break

		var ring_color = Color(0.25, 0.75, 0.95, 0.8)
		if is_docked_here:
			ring_color = Color(0.2, 0.95, 0.3, 0.95)
		elif is_tracked_target:
			var pulse = 0.65 + 0.35 * sin(dock_node.pulse_time * 5.0)
			ring_color = Color(1.0, 0.75, 0.15, pulse)
		elif is_other_target:
			ring_color = Color(0.35, 0.95, 0.75, 0.85)

		draw_arc(p, dock_node.dock_radius, 0.0, TAU, 48, ring_color, 2.5 * inv_zoom)
		draw_circle(p, dock_node.dock_radius, Color(ring_color.r, ring_color.g, ring_color.b, 0.08))

		if station_tex:
			draw_texture_rect(station_tex, Rect2(p.x - 64, p.y - 64, 128, 128), false)
		else:
			draw_rect(Rect2(p.x - 36, p.y - 36, 72, 72), Color(0.2, 0.23, 0.25), true)
			draw_rect(Rect2(p.x - 36, p.y - 36, 72, 72), Color(0.75, 0.82, 0.85), false, 2.0)
			draw_line(p + Vector2(-18, 0), p + Vector2(18, 0), ring_color, 2.0)
			draw_line(p + Vector2(0, -18), p + Vector2(0, 18), ring_color, 2.0)

		var st_fac_lbl: String = str(st.get("faction", "UN"))
		draw_string(font, p + Vector2(-dock_node.dock_radius * 0.6, -dock_node.dock_radius - 14.0 * inv_zoom), "%s [%s | %s]" % [st["name"], st.get("type", "HUB"), st_fac_lbl], HORIZONTAL_ALIGNMENT_LEFT, -1, label_font_size, ring_color)

	# 5b. Znacznik celu kontraktów SALVAGE / COMBAT (przybliżona strefa poza radarem, dokładny cel w zasięgu radaru)
	if dock_node.active_contract_type in ["SALVAGE", "COMBAT"] and not dock_node.active_salvage_collected and dock_node.active_target_pos != Vector2.ZERO:
		if dock_node.active_target_index != -1:
			var ship_ref = dock_node._find_ship()
			var r_range_c: float = dock_node.sim.get_radar_range() if (dock_node.sim and dock_node.sim.has_method("get_radar_range")) else 0.0
			var tp: Vector2 = dock_node.active_target_pos
			var in_radar: bool = ship_ref != null and r_range_c > 0.0 and ship_ref.global_position.distance_to(tp) <= r_range_c
			var pulse_t: float = 0.6 + 0.4 * sin(dock_node.pulse_time * 6.0)
			if in_radar:
				var t_col: Color = Color(1.0, 0.35, 0.25, pulse_t) if dock_node.active_contract_type == "COMBAT" else Color(1.0, 0.80, 0.25, pulse_t)
				draw_arc(tp, 360.0, 0.0, TAU, 36, t_col, 2.2 * inv_zoom)
				var t_lbl: String = "CEL: PIRAT" if dock_node.active_contract_type == "COMBAT" else "CEL: WRAK (SKAN)"
				draw_string(font, tp + Vector2(-60.0 * inv_zoom, -400.0), t_lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, label_font_size, t_col)
			else:
				var ap: Vector2 = dock_node.active_approx_pos
				var ar: float = dock_node.active_approx_radius
				var a_col: Color = Color(1.0, 0.55, 0.25, 0.45 * pulse_t)
				draw_arc(ap, ar, 0.0, TAU, 48, a_col, 2.0 * inv_zoom)
				draw_circle(ap, ar, Color(a_col.r, a_col.g, a_col.b, 0.05))
				draw_string(font, ap + Vector2(-120.0 * inv_zoom, -ar - 20.0 * inv_zoom), "STREFA POSZUKIWAŃ (POZA RADAREM)", HORIZONTAL_ALIGNMENT_LEFT, -1, label_font_size, Color(1.0, 0.68, 0.30, 0.85))

	# 6. Trajektoria orbitalna (KSP-style), zasięg radaru, wiązka lasera górniczego i statki NPC
	var s = dock_node._find_ship()
	if s:
		if "show_trajectory" in s and s.show_trajectory and s.linear_velocity.length() > 1.5:
			_draw_orbital_trajectory(s, font, inv_zoom, label_font_size)

		var radar_range: float = dock_node.sim.get_radar_range() if (dock_node.sim and dock_node.sim.has_method("get_radar_range")) else 0.0
		if radar_range > 0.0:
			draw_arc(s.global_position, radar_range, 0.0, TAU, 96, Color(0.2, 0.9, 0.55, 0.28), 1.6 * inv_zoom)
			if "anomalies" in dock_node:
				var ping_r: float = radar_range * 1.35
				var p_wave: float = 0.5 + 0.5 * sin(dock_node.pulse_time * 4.5)
				for an in dock_node.anomalies:
					if bool(an.get("resolved", false)):
						continue
					var an_pos: Vector2 = an["pos"]
					var d_an: float = s.global_position.distance_to(an_pos)
					if d_an <= ping_r:
						var an_col := Color(0.35, 0.92, 1.0, 0.35 + 0.45 * p_wave)
						draw_arc(an_pos, 180.0 + 180.0 * p_wave, 0.0, TAU, 28, an_col, 1.8 * inv_zoom)
						draw_circle(an_pos, 26.0 * clampf(inv_zoom * 0.25, 1.0, 6.0), Color(0.35, 0.92, 1.0, 0.7))
						draw_string(font, an_pos + Vector2(22.0 * inv_zoom, -10.0 * inv_zoom), "SYGNAŁ SOS / ANOMALIA (%s)" % UiTheme.format_distance(d_an), HORIZONTAL_ALIGNMENT_LEFT, -1, int(label_font_size * 0.8), an_col)

		if "mining_beam_target" in s and s.mining_beam_active:
			var beam_tex := _get_tex("res://assets/sprites/ships/mining_beam.png")
			if beam_tex:
				var diff: Vector2 = s.mining_beam_target - s.global_position
				var b_len: float = diff.length()
				var b_h: float = 16.0 * clampf(inv_zoom * 0.4, 1.0, 8.0)
				draw_set_transform(s.global_position, diff.angle(), Vector2.ONE)
				draw_texture_rect(beam_tex, Rect2(0.0, -b_h * 0.5, b_len, b_h), false)
				draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			else:
				draw_line(s.global_position, s.mining_beam_target, Color(1.0, 0.68, 0.2, 0.92), 3.0 * inv_zoom)
			draw_circle(s.mining_beam_target, 18.0 * inv_zoom, Color(1.0, 0.82, 0.35, 0.65))

		if npc_traffic and npc_traffic.has_method("get_visible_npcs"):
			var npc_tex := _get_tex("res://assets/sprites/world/npc_ship_courier.png")
			var contacts: Array = npc_traffic.get_visible_npcs(s.global_position, radar_range)
			for c in contacts:
				var np_pos: Vector2 = c["pos"]
				var np_dir: Vector2 = c["dir"]
				var sz: float = 10.0 * clampf(inv_zoom * 0.55, 1.0, 14.0)
				var n_fac: String = str(c.get("faction", "UN"))
				var is_n_hostile: bool = bool(c.get("hostile_aggro", false)) or (dock_node.sim != null and dock_node.sim.has_method("is_faction_hostile") and dock_node.sim.is_faction_hostile(n_fac))
				var npc_col := Color(1.0, 0.25, 0.22, 0.95) if is_n_hostile else (Color(0.28, 0.95, 0.62, 0.92) if c["by_radar"] else Color(0.95, 0.85, 0.35, 0.92))
				if npc_tex and cam_zoom >= 0.08:
					var w: float = 48.0 * clampf(inv_zoom * 0.35, 1.0, 6.0)
					var h: float = 32.0 * clampf(inv_zoom * 0.35, 1.0, 6.0)
					draw_set_transform(np_pos, np_dir.angle(), Vector2.ONE)
					draw_texture_rect(npc_tex, Rect2(-w * 0.5, -h * 0.5, w, h), false, npc_col.lerp(Color.WHITE, 0.5))
					draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				else:
					var pts := PackedVector2Array([
						np_pos + np_dir * sz * 1.4,
						np_pos + np_dir.rotated(2.4) * sz,
						np_pos + np_dir.rotated(-2.4) * sz
					])
					draw_colored_polygon(pts, npc_col)
				var dist_str: String = UiTheme.format_distance(float(c["dist"]))
				var f_tag: String = ("WROGI %s" % n_fac) if is_n_hostile else n_fac
				draw_string(font, np_pos + Vector2(sz * 1.4, 4.0 * inv_zoom), "%s [%s] (%s)" % [c["name"], f_tag, dist_str], HORIZONTAL_ALIGNMENT_LEFT, -1, int(label_font_size * 0.8), npc_col)
				var n_hp: float = float(c.get("hp", 90.0))
				var n_max: float = float(c.get("max_hp", 90.0))
				if n_hp < n_max:
					var bw_n: float = 34.0 * inv_zoom
					draw_rect(Rect2(np_pos.x - bw_n * 0.5, np_pos.y - 16.0 * inv_zoom, bw_n * clampf(n_hp / maxf(1.0, n_max), 0.0, 1.0), 3.0 * inv_zoom), Color(1.0, 0.55, 0.25), true)

		# 7. Walka kinetyczna: przewidywana trajektoria balistyczna z grawitacją, wrogowie i pociski
		if "weapon_armed" in s and s.weapon_armed and not (s.cam and s.cam.is_interior_view()):
			var aim_dir: Vector2 = (s.aim_world_pos - s.global_position)
			if aim_dir.length() > 1.0:
				aim_dir = aim_dir.normalized()
				var muzzle_spd: float = s.get_kinetic_muzzle_speed() if s.has_method("get_kinetic_muzzle_speed") else 1600.0
				var sim_pos: Vector2 = s.global_position
				var sim_vel: Vector2 = s.linear_velocity + aim_dir * muzzle_spd
				var steps_p: int = 12
				var dt_step: float = 0.06
				for k in range(steps_p):
					var g_acc: Vector2 = map_data.compute_gravity_at(sim_pos)["accel"]
					sim_vel += g_acc * dt_step
					var next_p: Vector2 = sim_pos + sim_vel * dt_step
					var mid_p: Vector2 = sim_pos.lerp(next_p, 0.55)
					draw_line(sim_pos, mid_p, Color(1.0, 0.38, 0.22, 0.80 - float(k) * 0.05), 1.8 * inv_zoom)
					sim_pos = next_p
				draw_arc(s.aim_world_pos, 14.0 * inv_zoom, 0.0, TAU, 24, Color(1.0, 0.35, 0.22, 0.9), 1.5 * inv_zoom)

		if combat_system:
			var enemy_tex := _get_tex("res://assets/sprites/world/enemy_drone.png")
			var detect_r: float = maxf(radar_range, 1800.0)
			for e in combat_system.enemies:
				var ep: Vector2 = e["pos"]
				if s.global_position.distance_to(ep) > detect_r:
					continue
				var er: float = float(e.get("radius", 24.0))
				var e_rot: float = float(e.get("rot", 0.0))
				var e_col := Color(1.0, 0.25, 0.22, 0.95)
				if enemy_tex and cam_zoom >= 0.08:
					draw_set_transform(ep, e_rot, Vector2.ONE)
					if bool(e.get("thrusting", false)):
						draw_line(Vector2(-er, 0), Vector2(-er * 1.9, 0), Color(1.0, 0.65, 0.2, 0.9), 4.0)
					draw_texture_rect(enemy_tex, Rect2(-er, -er, er * 2.0, er * 2.0), false)
					draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				else:
					var esz: float = maxf(6.0 * inv_zoom, er)
					var dir_e: Vector2 = Vector2.RIGHT.rotated(e_rot)
					var e_pts := PackedVector2Array([
						ep + dir_e * esz * 1.3,
						ep + dir_e.rotated(2.3) * esz,
						ep + dir_e.rotated(-2.3) * esz
					])
					draw_colored_polygon(e_pts, e_col)
				var hp_ratio: float = clampf(float(e["hp"]) / maxf(1.0, float(e["max_hp"])), 0.0, 1.0)
				var bw: float = 36.0 * inv_zoom
				draw_rect(Rect2(ep.x - bw * 0.5, ep.y - 16.0 * inv_zoom, bw * hp_ratio, 3.0 * inv_zoom), e_col, true)
				draw_string(font, ep + Vector2(-bw * 0.5, -22.0 * inv_zoom), "%s [%s]" % [e["name"], e.get("tier_tag", "")], HORIZONTAL_ALIGNMENT_LEFT, -1, int(label_font_size * 0.8), e_col)

			var proj_tex := _get_tex("res://assets/sprites/ships/projectile_slug.png")
			for pr in combat_system.projectiles:
				var pp: Vector2 = pr["pos"]
				var pv: Vector2 = pr["vel"]
				var p_dir: Vector2 = pv.normalized() if pv.length() > 1.0 else Vector2.RIGHT
				var p_col := Color(0.45, 0.95, 1.0, 0.95) if bool(pr["from_player"]) else Color(1.0, 0.32, 0.22, 0.95)
				if proj_tex and cam_zoom >= 0.15:
					draw_set_transform(pp, p_dir.angle(), Vector2.ONE)
					draw_texture_rect(proj_tex, Rect2(-16, -6, 32, 12), false, p_col)
					draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
				else:
					draw_line(pp - p_dir * 18.0 * inv_zoom, pp + p_dir * 18.0 * inv_zoom, p_col, 2.5 * inv_zoom)

func _draw_orbital_trajectory(s: RigidBody2D, font: Font, inv_zoom: float, label_font_size: int) -> void:
	var sim_pos: Vector2 = s.global_position
	var sim_vel: Vector2 = s.linear_velocity

	# Znaczniki Prograde (zielony) i Retrograde (bursztynowy) wokół statku
	var v_dir: Vector2 = sim_vel.normalized()
	var m_dist: float = 115.0 * clampf(inv_zoom, 1.0, 40.0)
	var m_rad: float = 7.0 * clampf(inv_zoom, 1.0, 40.0)
	var pro_pt: Vector2 = sim_pos + v_dir * m_dist
	var ret_pt: Vector2 = sim_pos - v_dir * m_dist
	draw_arc(pro_pt, m_rad, 0.0, TAU, 16, Color(0.28, 0.95, 0.45, 0.9), 1.8 * inv_zoom)
	draw_line(pro_pt, pro_pt + v_dir * m_rad * 1.4, Color(0.28, 0.95, 0.45, 0.9), 1.6 * inv_zoom)
	draw_arc(ret_pt, m_rad, 0.0, TAU, 16, Color(0.95, 0.68, 0.18, 0.9), 1.8 * inv_zoom)
	draw_line(ret_pt + Vector2(-m_rad, -m_rad) * 0.65, ret_pt + Vector2(m_rad, m_rad) * 0.65, Color(0.95, 0.68, 0.18, 0.9), 1.6 * inv_zoom)
	draw_line(ret_pt + Vector2(-m_rad, m_rad) * 0.65, ret_pt + Vector2(m_rad, -m_rad) * 0.65, Color(0.95, 0.68, 0.18, 0.9), 1.6 * inv_zoom)

	# Wybierz ciało dominujące do obliczania PE/AP
	var dom_pos: Vector2 = map_data.star_pos
	var dom_radius: float = map_data.star_radius
	var dom_name: String = "SOL"
	for b in map_data.bodies:
		var bp: Vector2 = map_data.get_body_pos(b)
		if sim_pos.distance_to(bp) <= map_data.get_body_soi(b):
			dom_pos = bp
			dom_radius = float(b["radius"])
			dom_name = str(b["name"])
			break

	var pts := PackedVector2Array([sim_pos])
	var dists: Array[float] = [sim_pos.distance_to(dom_pos)]
	var angle_accum: float = 0.0
	var prev_ang: float = (sim_pos - dom_pos).angle()
	var impact_pos: Vector2 = Vector2.ZERO
	var has_impact: bool = false

	var max_steps: int = 180
	for i in range(max_steps):
		var d_dom: float = sim_pos.distance_to(dom_pos)
		var spd: float = maxf(sim_vel.length(), 12.0)
		var dt: float = clampf((d_dom / spd) * 0.045, 0.35, 12.0)
		var g_acc: Vector2 = map_data.compute_gravity_at(sim_pos)["accel"]
		sim_vel += g_acc * dt
		sim_pos += sim_vel * dt
		pts.append(sim_pos)
		dists.append(sim_pos.distance_to(dom_pos))

		var cur_ang: float = (sim_pos - dom_pos).angle()
		angle_accum += absf(wrapf(cur_ang - prev_ang, -PI, PI))
		prev_ang = cur_ang

		if sim_pos.distance_to(map_data.star_pos) <= map_data.star_radius:
			impact_pos = sim_pos
			has_impact = true
			break
		var hit_body: bool = false
		for b in map_data.bodies:
			if sim_pos.distance_to(map_data.get_body_pos(b)) <= float(b["radius"]):
				impact_pos = sim_pos
				has_impact = true
				hit_body = true
				break
		if not hit_body:
			for m in map_data.moons:
				if sim_pos.distance_to(map_data.get_moon_pos(m)) <= float(m["radius"]):
					impact_pos = sim_pos
					has_impact = true
					hit_body = true
					break
		if hit_body:
			break
		if angle_accum >= TAU * 1.02 and i > 16:
			break
		if sim_pos.length() > 480000.0:
			break

	if pts.size() >= 2:
		draw_polyline(pts, Color(0.35, 0.90, 1.0, 0.62), 1.5 * inv_zoom)

	# Znajdź pierwsze Periapsis (PE) i Apoapsis (AP)
	var pe_found: bool = false
	var ap_found: bool = false
	for i in range(1, dists.size() - 1):
		if not pe_found and dists[i] < dists[i - 1] and dists[i] <= dists[i + 1]:
			pe_found = true
			var pe_alt: float = maxf(0.0, dists[i] - dom_radius)
			var pe_pt: Vector2 = pts[i]
			draw_circle(pe_pt, 5.5 * inv_zoom, Color(0.35, 0.92, 1.0, 0.95))
			draw_string(font, pe_pt + Vector2(10.0 * inv_zoom, -6.0 * inv_zoom), "PE %s (%s)" % [UiTheme.format_distance(pe_alt), dom_name], HORIZONTAL_ALIGNMENT_LEFT, -1, int(label_font_size * 0.85), Color(0.45, 0.95, 1.0))
		elif not ap_found and dists[i] > dists[i - 1] and dists[i] >= dists[i + 1]:
			ap_found = true
			var ap_alt: float = maxf(0.0, dists[i] - dom_radius)
			var ap_pt: Vector2 = pts[i]
			draw_circle(ap_pt, 5.5 * inv_zoom, Color(0.95, 0.72, 0.22, 0.95))
			draw_string(font, ap_pt + Vector2(10.0 * inv_zoom, -6.0 * inv_zoom), "AP %s (%s)" % [UiTheme.format_distance(ap_alt), dom_name], HORIZONTAL_ALIGNMENT_LEFT, -1, int(label_font_size * 0.85), Color(1.0, 0.80, 0.35))
		if pe_found and ap_found:
			break

	if has_impact:
		draw_circle(impact_pos, 6.5 * inv_zoom, Color(1.0, 0.25, 0.20, 0.95))
		draw_string(font, impact_pos + Vector2(10.0 * inv_zoom, 4.0 * inv_zoom), "[!] KOLIZJA", HORIZONTAL_ALIGNMENT_LEFT, -1, int(label_font_size * 0.85), Color(1.0, 0.35, 0.30))
