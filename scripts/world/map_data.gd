extends RefCounted

# MapData: Model danych układu planetarnego, masy i grawitacja SOI oraz zapis/odczyt system_map.json.

const MAP_FILE_PATH: String = "res://data/system_map.json"
const GRAV_CONST: float = 1.0

var star_pos: Vector2 = Vector2.ZERO
var star_radius: float = 1800.0
var star_mass: float = 45000000.0

var bodies: Array[Dictionary] = [
	{"name": "VALE-I",  "orbit": 15000.0, "angle": 0.0,  "radius": 450.0, "mass": 1200000.0, "color": Color(0.32, 0.48, 0.56)},
	{"name": "CRUX-II", "orbit": 29000.0, "angle": 2.9,  "radius": 720.0, "mass": 2400000.0, "color": Color(0.58, 0.36, 0.28)},
	{"name": "KHOR-III","orbit": 42000.0, "angle": -1.2, "radius": 520.0, "mass": 1500000.0, "color": Color(0.45, 0.52, 0.46)}
]

var stations: Array[Dictionary] = [
	{"name": "OUTPOST ALPHA", "pos": Vector2(15000, 0)},
	{"name": "OUTPOST BETA",  "pos": Vector2(-28100, 7000)}
]

var asteroids: Array[Dictionary] = []

func get_body_pos(b: Dictionary) -> Vector2:
	return Vector2.RIGHT.rotated(b["angle"]) * b["orbit"]

func get_body_soi(b: Dictionary) -> float:
	return float(b["radius"]) * 10.0

func compute_gravity_at(world_pos: Vector2) -> Dictionary:
	var total_accel: Vector2 = Vector2.ZERO
	var dominant_name: String = "SOL"
	var dominant_mag: float = 0.0

	# Grawitacja gwiazdy centralnej SOL
	var to_star: Vector2 = star_pos - world_pos
	var d_star: float = maxf(to_star.length(), star_radius * 1.6)
	var a_star: float = minf((GRAV_CONST * star_mass) / (d_star * d_star), 35.0)
	if a_star > 0.002:
		total_accel += to_star.normalized() * a_star
		dominant_mag = a_star

	# Grawitacja planet w ich strefie wpływu (SOI)
	for b in bodies:
		var b_pos: Vector2 = get_body_pos(b)
		var to_b: Vector2 = b_pos - world_pos
		var d: float = to_b.length()
		var soi: float = get_body_soi(b)
		if d <= soi:
			var safe_d: float = maxf(d, float(b["radius"]) * 1.35)
			var m: float = float(b.get("mass", float(b["radius"]) * float(b["radius"]) * 3.5))
			var a_b: float = minf((GRAV_CONST * m) / (safe_d * safe_d), 45.0)
			total_accel += to_b.normalized() * a_b
			if a_b > dominant_mag:
				dominant_mag = a_b
				dominant_name = b["name"]

	return {"accel": total_accel, "dominant": dominant_name, "mag": total_accel.length()}

func place_object_at(tool_idx: int, world_pos: Vector2) -> void:
	if tool_idx == 0:
		var r: float = randf_range(350.0, 950.0)
		bodies.append({
			"name": "PLANET-%d" % (bodies.size() + 1),
			"orbit": world_pos.length(),
			"angle": world_pos.angle(),
			"radius": r,
			"mass": r * r * 3.8,
			"color": Color(randf_range(0.25, 0.7), randf_range(0.25, 0.65), randf_range(0.3, 0.7))
		})
	elif tool_idx == 1:
		stations.append({
			"name": "OUTPOST %d" % (stations.size() + 1),
			"pos": world_pos
		})
	elif tool_idx == 2:
		asteroids.append({
			"pos": world_pos,
			"radius": randf_range(120.0, 310.0)
		})

func remove_object_near(world_pos: Vector2, active_target_index: int) -> int:
	var best_type: String = ""
	var best_idx: int = -1
	var best_dist: float = 1200.0

	for i in range(stations.size()):
		var d = world_pos.distance_to(stations[i]["pos"])
		if d < best_dist:
			best_dist = d
			best_type = "station"
			best_idx = i

	for i in range(bodies.size()):
		var p = get_body_pos(bodies[i])
		var d = world_pos.distance_to(p)
		if d < best_dist + bodies[i]["radius"]:
			best_dist = d
			best_type = "body"
			best_idx = i

	for i in range(asteroids.size()):
		var d = world_pos.distance_to(asteroids[i]["pos"])
		if d < best_dist + asteroids[i]["radius"]:
			best_dist = d
			best_type = "asteroid"
			best_idx = i

	if best_type == "station" and stations.size() > 1:
		stations.remove_at(best_idx)
		if active_target_index == best_idx:
			return -1
	elif best_type == "body":
		bodies.remove_at(best_idx)
	elif best_type == "asteroid":
		asteroids.remove_at(best_idx)

	return active_target_index

func save_to_json() -> bool:
	var data = {"bodies": [], "stations": [], "asteroids": []}
	for b in bodies:
		var c: Color = b["color"]
		data["bodies"].append({
			"name": b["name"], "orbit": b["orbit"], "angle": b["angle"],
			"radius": b["radius"], "mass": b.get("mass", float(b["radius"]) * float(b["radius"]) * 3.8),
			"color": [c.r, c.g, c.b]
		})
	for st in stations:
		var p: Vector2 = st["pos"]
		data["stations"].append({"name": st["name"], "pos": [p.x, p.y]})
	for a in asteroids:
		var p: Vector2 = a["pos"]
		data["asteroids"].append({"pos": [p.x, p.y], "radius": a["radius"]})

	var dir = DirAccess.open("res://")
	if dir and not dir.dir_exists("data"):
		dir.make_dir("data")

	var f = FileAccess.open(MAP_FILE_PATH, FileAccess.WRITE)
	if not f:
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()
	return true

func load_from_json() -> bool:
	if not FileAccess.file_exists(MAP_FILE_PATH):
		return false
	var f = FileAccess.open(MAP_FILE_PATH, FileAccess.READ)
	if not f:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return false

	if parsed.has("bodies"):
		bodies.clear()
		for b in parsed["bodies"]:
			var ca = b["color"]
			var r: float = float(b["radius"])
			bodies.append({
				"name": str(b["name"]), "orbit": float(b["orbit"]), "angle": float(b["angle"]),
				"radius": r, "mass": float(b.get("mass", r * r * 3.8)),
				"color": Color(float(ca[0]), float(ca[1]), float(ca[2]))
			})
	if parsed.has("stations"):
		stations.clear()
		for st in parsed["stations"]:
			var pa = st["pos"]
			stations.append({"name": str(st["name"]), "pos": Vector2(float(pa[0]), float(pa[1]))})
	if parsed.has("asteroids"):
		asteroids.clear()
		for a in parsed["asteroids"]:
			var pa = a["pos"]
			asteroids.append({"pos": Vector2(float(pa[0]), float(pa[1])), "radius": float(a["radius"])})

	return true
