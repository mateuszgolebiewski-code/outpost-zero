extends Node2D

# WorldRenderer: Rysowanie układu planetarnego (sprite'y gwiazdy, planet, asteroid, stacji i NPC).

const UiTheme = preload("res://scripts/ui/ui_theme.gd")

var map_data
var dock_node: Node
var npc_traffic: Node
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
	for b in map_data.bodies:
		var p = Vector2.RIGHT.rotated(b["angle"]) * b["orbit"]
		var r: float = b["radius"]
		var soi: float = map_data.get_body_soi(b)
		var p_tex := gas_tex if r >= 850.0 else rock_tex
		if p_tex:
			var tint: Color = b["color"].lerp(Color.WHITE, 0.55)
			draw_texture_rect(p_tex, Rect2(p - Vector2(r, r), Vector2(r * 2.0, r * 2.0)), false, tint)
		else:
			draw_circle(p, r, b["color"])
			draw_arc(p, r + 24.0, 0.0, TAU, 48, Color(0.7, 0.85, 0.95, 0.3), 1.5 * inv_zoom)
		draw_arc(p, soi, 0.0, TAU, 64, Color(0.35, 0.65, 0.85, 0.12), 1.2 * inv_zoom)
		draw_string(font, p + Vector2(r + 18.0 * inv_zoom, 6.0 * inv_zoom), b["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, label_font_size, Color(0.78, 0.86, 0.94, 0.9))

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
		var is_target = (dock_node.active_target_index == i)

		var ring_color = Color(0.25, 0.75, 0.95, 0.8)
		if is_docked_here:
			ring_color = Color(0.2, 0.95, 0.3, 0.95)
		elif is_target:
			var pulse = 0.65 + 0.35 * sin(dock_node.pulse_time * 5.0)
			ring_color = Color(1.0, 0.75, 0.15, pulse)

		draw_arc(p, dock_node.dock_radius, 0.0, TAU, 48, ring_color, 2.5 * inv_zoom)
		draw_circle(p, dock_node.dock_radius, Color(ring_color.r, ring_color.g, ring_color.b, 0.08))

		if station_tex:
			draw_texture_rect(station_tex, Rect2(p.x - 64, p.y - 64, 128, 128), false)
		else:
			draw_rect(Rect2(p.x - 36, p.y - 36, 72, 72), Color(0.2, 0.23, 0.25), true)
			draw_rect(Rect2(p.x - 36, p.y - 36, 72, 72), Color(0.75, 0.82, 0.85), false, 2.0)
			draw_line(p + Vector2(-18, 0), p + Vector2(18, 0), ring_color, 2.0)
			draw_line(p + Vector2(0, -18), p + Vector2(0, 18), ring_color, 2.0)

		draw_string(font, p + Vector2(-dock_node.dock_radius * 0.6, -dock_node.dock_radius - 14.0 * inv_zoom), st["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, label_font_size, ring_color)

	# 6. Zasięg radaru, wiązka lasera górniczego i statki NPC
	var s = dock_node._find_ship()
	if s:
		var radar_range: float = dock_node.sim.get_radar_range() if (dock_node.sim and dock_node.sim.has_method("get_radar_range")) else 0.0
		if radar_range > 0.0:
			draw_arc(s.global_position, radar_range, 0.0, TAU, 96, Color(0.2, 0.9, 0.55, 0.28), 1.6 * inv_zoom)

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
				var npc_col := Color(0.28, 0.95, 0.62, 0.92) if c["by_radar"] else Color(0.95, 0.85, 0.35, 0.92)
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
				draw_string(font, np_pos + Vector2(sz * 1.4, 4.0 * inv_zoom), "%s (%s)" % [c["name"], dist_str], HORIZONTAL_ALIGNMENT_LEFT, -1, int(label_font_size * 0.8), npc_col)
