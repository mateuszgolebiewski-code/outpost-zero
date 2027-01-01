extends Node2D

# WorldRenderer: Rysowanie układu planetarnego (orbity, gwiazda, planety, asteroidy, stacje).

var map_data
var dock_node: Node
var npc_traffic: Node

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

	# 2. Gwiazda centralna (Słońce / Helios)
	draw_circle(map_data.star_pos, map_data.star_radius * 1.4, Color(1.0, 0.65, 0.2, 0.14))
	draw_circle(map_data.star_pos, map_data.star_radius, Color(1.0, 0.82, 0.35, 0.95))
	draw_string(font, map_data.star_pos + Vector2(map_data.star_radius + 40.0 * inv_zoom, 0), "SOL", HORIZONTAL_ALIGNMENT_LEFT, -1, label_font_size, Color(1.0, 0.88, 0.55))

	# 3. Planety + strefy SOI + nazwy
	for b in map_data.bodies:
		var p = Vector2.RIGHT.rotated(b["angle"]) * b["orbit"]
		var r: float = b["radius"]
		var soi: float = map_data.get_body_soi(b)
		draw_circle(p, r, b["color"])
		draw_arc(p, r + 24.0, 0.0, TAU, 48, Color(0.7, 0.85, 0.95, 0.3), 1.5 * inv_zoom)
		draw_arc(p, soi, 0.0, TAU, 64, Color(0.35, 0.65, 0.85, 0.12), 1.2 * inv_zoom)
		draw_string(font, p + Vector2(r + 18.0 * inv_zoom, 6.0 * inv_zoom), b["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, label_font_size, Color(0.78, 0.86, 0.94, 0.9))

	# 4. Asteroidy i proceduralne pola górnicze/szczątków
	for a in map_data.asteroids:
		var p: Vector2 = a["pos"]
		var r: float = a["radius"]
		draw_circle(p, r, Color(0.32, 0.3, 0.28))
		draw_arc(p, r, 0.0, TAU, 20, Color(0.55, 0.52, 0.48), 1.0 * inv_zoom)

	for m in map_data.mining_nodes:
		if int(m["amount"]) <= 0:
			continue
		var mp: Vector2 = m["pos"]
		var mr: float = m["radius"]
		if m["kind"] == "ore":
			draw_circle(mp, mr, Color(0.42, 0.30, 0.18))
			draw_arc(mp, mr, 0.0, TAU, 16, Color(0.88, 0.58, 0.24, 0.85), 1.4 * inv_zoom)
		else:
			draw_rect(Rect2(mp.x - mr * 0.7, mp.y - mr * 0.5, mr * 1.4, mr), Color(0.28, 0.33, 0.36), true)
			draw_rect(Rect2(mp.x - mr * 0.7, mp.y - mr * 0.5, mr * 1.4, mr), Color(0.62, 0.72, 0.76, 0.85), false, 1.3 * inv_zoom)

	# 5. Stacje + nazwy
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

		draw_rect(Rect2(p.x - 36, p.y - 36, 72, 72), Color(0.2, 0.23, 0.25), true)
		draw_rect(Rect2(p.x - 36, p.y - 36, 72, 72), Color(0.75, 0.82, 0.85), false, 2.0)

		draw_line(p + Vector2(-18, 0), p + Vector2(18, 0), ring_color, 2.0)
		draw_line(p + Vector2(0, -18), p + Vector2(0, 18), ring_color, 2.0)

		draw_string(font, p + Vector2(-dock_node.dock_radius * 0.6, -dock_node.dock_radius - 14.0 * inv_zoom), st["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, label_font_size, ring_color)

	# 6. Zasięg radaru i wykryte statki NPC
	var s = dock_node._find_ship()
	if s:
		var radar_range: float = dock_node.sim.get_radar_range() if (dock_node.sim and dock_node.sim.has_method("get_radar_range")) else 0.0
		if radar_range > 0.0:
			draw_arc(s.global_position, radar_range, 0.0, TAU, 96, Color(0.2, 0.9, 0.55, 0.28), 1.6 * inv_zoom)
		if "mining_beam_target" in s and s.mining_beam_active:
			draw_line(s.global_position, s.mining_beam_target, Color(1.0, 0.68, 0.2, 0.92), 3.0 * inv_zoom)
			draw_circle(s.mining_beam_target, 18.0 * inv_zoom, Color(1.0, 0.82, 0.35, 0.65))
		if npc_traffic and npc_traffic.has_method("get_visible_npcs"):
			var contacts: Array = npc_traffic.get_visible_npcs(s.global_position, radar_range)
			for c in contacts:
				var np_pos: Vector2 = c["pos"]
				var np_dir: Vector2 = c["dir"]
				var sz: float = 10.0 * clampf(inv_zoom * 0.55, 1.0, 14.0)
				var pts := PackedVector2Array([
					np_pos + np_dir * sz * 1.4,
					np_pos + np_dir.rotated(2.4) * sz,
					np_pos + np_dir.rotated(-2.4) * sz
				])
				var npc_col := Color(0.28, 0.95, 0.62, 0.92) if c["by_radar"] else Color(0.95, 0.85, 0.35, 0.92)
				draw_colored_polygon(pts, npc_col)
				draw_string(font, np_pos + Vector2(sz * 1.4, 4.0 * inv_zoom), "%s (%.0fm)" % [c["name"], c["dist"]], HORIZONTAL_ALIGNMENT_LEFT, -1, int(label_font_size * 0.8), npc_col)
