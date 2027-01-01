extends Node2D

# ShipRenderer: Warstwa rysowania 2D statku (sprite'y kadłubów, ładunek, hotspoty, płomień, trajektoria, CoM).

const RADAR_VIEW_ZOOM_THRESHOLD: float = 0.08

var ship: Node
var _tex_cache: Dictionary = {}

func _get_tex(path: String) -> Texture2D:
	if _tex_cache.has(path):
		return _tex_cache[path]
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		tex = load(path)
	_tex_cache[path] = tex
	return tex

func _draw_dashed_line(from: Vector2, to: Vector2, color: Color, width: float, dash_len: float, gap_len: float) -> void:
	var diff = to - from
	var total_len = diff.length()
	if total_len <= 0.001:
		return
	var dir = diff / total_len
	var step = dash_len + gap_len
	var d = 0.0
	while d < total_len:
		var seg_end = min(d + dash_len, total_len)
		draw_line(from + dir * d, from + dir * seg_end, color, width)
		d += step

func _get_hull_texture() -> Texture2D:
	var tier: int = 0
	if ship.sim and "ship_tier" in ship.sim:
		tier = ship.sim.ship_tier
	if tier == 1:
		return _get_tex("res://assets/sprites/ships/ship_hauler_hull.png")
	if tier >= 2:
		return _get_tex("res://assets/sprites/ships/ship_behemoth_hull.png")
	return _get_tex("res://assets/sprites/ships/ship_skiff_hull.png")

func _draw() -> void:
	if not ship:
		return
	var font = ThemeDB.fallback_font
	var speed: float = ship.linear_velocity.length()
	var target_zoom: float = ship.cam.target_zoom if ship.cam else 0.45

	if ship.show_trajectory and speed > 1.5:
		var local_dir = ship.linear_velocity.normalized().rotated(-ship.rotation)
		var end_pt = local_dir * ship.trajectory_length
		var inv_zoom = clamp(1.0 / max(target_zoom, 0.0022), 1.0, 120.0)
		draw_line(Vector2.ZERO, end_pt, Color(0.35, 0.9, 1.0, 0.55), 1.3 * inv_zoom)

	if "grav_accel" in ship and ship.grav_accel.length() > 0.05:
		var g_dir = ship.grav_accel.normalized().rotated(-ship.rotation)
		var g_inv = clamp(1.0 / max(target_zoom, 0.0022), 1.0, 40.0)
		draw_line(g_dir * 60.0 * g_inv, g_dir * 110.0 * g_inv, Color(1.0, 0.55, 0.15, 0.85), 2.0 * g_inv)

	if target_zoom < RADAR_VIEW_ZOOM_THRESHOLD:
		var r_inv: float = clampf(1.0 / max(target_zoom, 0.0022), 1.0, 140.0)
		var sz: float = 11.0 * r_inv / maxf(scale.x, 1.0)
		var pts := PackedVector2Array([
			Vector2(sz * 1.4, 0.0),
			Vector2(-sz, -sz * 0.85),
			Vector2(-sz, sz * 0.85)
		])
		draw_colored_polygon(pts, Color(0.35, 0.92, 1.0, 0.95))
		return

	var hull_tex := _get_hull_texture()
	if hull_tex:
		draw_texture_rect(hull_tex, Rect2(-90, -45, 180, 90), false)
	else:
		var hull_color := Color(0.24, 0.27, 0.28)
		if ship.sim and "ship_tier" in ship.sim:
			if ship.sim.ship_tier == 1:
				hull_color = Color(0.22, 0.28, 0.34)
			elif ship.sim.ship_tier >= 2:
				hull_color = Color(0.32, 0.25, 0.20)
		draw_rect(Rect2(-90, -45, 180, 90), hull_color, true)
		draw_rect(Rect2(-90, -45, 180, 90), Color(0.65, 0.72, 0.74), false, 2.0)
		draw_rect(Rect2(55, -28, 28, 56), Color(0.18, 0.38, 0.48), true)
		draw_rect(Rect2(-50, -32, 95, 64), Color(0.15, 0.16, 0.17), true)

	for i in range(1, ship.cargo_slot_rects.size()):
		draw_rect(ship.cargo_slot_rects[i], Color(0.35, 0.38, 0.4, 0.45), false, 1.0)

	if ship.cargo_slot > 0:
		var r: Rect2 = ship.cargo_slot_rects[ship.cargo_slot]
		var cargo_tex := _get_tex("res://assets/sprites/ships/cargo_container_std.png")
		if cargo_tex:
			draw_texture_rect(cargo_tex, r, false)
		else:
			draw_rect(r, Color(0.82, 0.52, 0.18), true)
			draw_rect(r, Color(1.0, 0.85, 0.5), false, 1.5)

	var mining_tex := _get_tex("res://assets/sprites/ships/module_mining_laser.png")
	if mining_tex:
		draw_texture_rect(mining_tex, Rect2(-50, 21, 24, 24), false)

	var led_color = Color(0.2, 0.95, 0.2) if ship.is_pump_powered() else Color(0.95, 0.2, 0.2)
	draw_circle(Vector2(-72, 0), 6.0, led_color)

	if ship.cam and ship.cam.is_interior_view():
		for h in ship.hotspots:
			var r: Rect2 = h["rect"]
			var c: Color = h["color"]
			var is_hovered = (ship.hovered_hotspot_id == h["id"])
			var fill_alpha = 0.38 if is_hovered else 0.14
			var border_width = 2.5 if is_hovered else 1.2

			draw_rect(r, Color(c.r, c.g, c.b, fill_alpha), true)
			draw_rect(r, Color(c.r, c.g, c.b, 0.95 if is_hovered else 0.65), false, border_width)

			if is_hovered:
				draw_string(font, r.position + Vector2(-4, -6), h["label"] + " [LPM]", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1.0, 1.0, 1.0))

	if ship.thruster_active:
		var t = clamp((ship.engine_temp - 22.0) / (ship.max_temp - 22.0), 0.0, 1.0)
		var flame_tex := _get_tex("res://assets/sprites/ships/thruster_flame_main.png")
		if flame_tex:
			var flicker: float = randf_range(0.92, 1.12)
			var mod_col := Color(1.0, 1.0, 1.0, 0.95).lerp(Color(1.0, 0.45, 0.2, 0.95), t)
			draw_texture_rect(flame_tex, Rect2(-90 - 64.0 * flicker, -20, 64.0 * flicker, 40), false, mod_col)
		else:
			var flame_color = Color(0.3, 0.8, 1.0, 0.9).lerp(Color(1.0, 0.25, 0.1, 0.95), t)
			var flame = PackedVector2Array([
				Vector2(-92, -18),
				Vector2(-135 - randf() * 18.0, 0),
				Vector2(-92, 18)
			])
			draw_colored_polygon(flame, flame_color)

	if ship.retro_active:
		var rcs_tex := _get_tex("res://assets/sprites/ships/rcs_puff.png")
		if rcs_tex:
			var p_sz: float = 20.0 + randf() * 6.0
			draw_texture_rect(rcs_tex, Rect2(86, -34 - p_sz * 0.5, p_sz, p_sz), false, Color(1, 1, 1, 0.85))
			draw_texture_rect(rcs_tex, Rect2(86, 34 - p_sz * 0.5, p_sz, p_sz), false, Color(1, 1, 1, 0.85))
		else:
			var rcs_color = Color(0.85, 0.95, 1.0, 0.75)
			draw_circle(Vector2(92, -30), 4.0 + randf() * 3.0, rcs_color)
			draw_circle(Vector2(92, 30), 4.0 + randf() * 3.0, rcs_color)

	var com: Vector2 = ship.center_of_mass
	draw_line(com + Vector2(-8, 0), com + Vector2(8, 0), Color(1.0, 0.9, 0.1), 2.0)
	draw_line(com + Vector2(0, -8), com + Vector2(0, 8), Color(1.0, 0.9, 0.1), 2.0)
	draw_circle(com, 3.0, Color(1.0, 0.9, 0.1))
