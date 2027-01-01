extends RefCounted

# MapData: Model danych układu planetarnego oraz zapis/odczyt system_map.json.

const MAP_FILE_PATH: String = "res://data/system_map.json"

var star_pos: Vector2 = Vector2.ZERO
var star_radius: float = 420.0

var bodies: Array[Dictionary] = [
	{"name": "VALE-I",  "orbit": 3000.0, "angle": 0.0,  "radius": 180.0, "color": Color(0.32, 0.48, 0.56)},
	{"name": "CRUX-II", "orbit": 5800.0, "angle": 2.9,  "radius": 290.0, "color": Color(0.58, 0.36, 0.28)},
	{"name": "KHOR-III","orbit": 8400.0, "angle": -1.2, "radius": 210.0, "color": Color(0.45, 0.52, 0.46)}
]

var stations: Array[Dictionary] = [
	{"name": "OUTPOST ALPHA", "pos": Vector2(3000, 0)},
	{"name": "OUTPOST BETA",  "pos": Vector2(-5620, 1400)}
]

var asteroids: Array[Dictionary] = []

func place_object_at(tool_idx: int, world_pos: Vector2) -> void:
	if tool_idx == 0:
		bodies.append({
			"name": "PLANET-%d" % (bodies.size() + 1),
			"orbit": world_pos.length(),
			"angle": world_pos.angle(),
			"radius": randf_range(120.0, 280.0),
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
			"radius": randf_range(35.0, 95.0)
		})

func remove_object_near(world_pos: Vector2, active_target_index: int) -> int:
	var best_type: String = ""
	var best_idx: int = -1
	var best_dist: float = 350.0

	for i in range(stations.size()):
		var d = world_pos.distance_to(stations[i]["pos"])
		if d < best_dist:
			best_dist = d
			best_type = "station"
			best_idx = i

	for i in range(bodies.size()):
		var p = Vector2.RIGHT.rotated(bodies[i]["angle"]) * bodies[i]["orbit"]
		var d = world_pos.distance_to(p)
		if d < best_dist + bodies[i]["radius"]:
			best_dist = d
			best_type = "body"
			best_idx = i

	for i in range(asteroids.size()):
		var d = world_pos.distance_to(asteroids[i]["pos"])
		if d < best_dist:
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
			"radius": b["radius"], "color": [c.r, c.g, c.b]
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
			bodies.append({
				"name": str(b["name"]), "orbit": float(b["orbit"]), "angle": float(b["angle"]),
				"radius": float(b["radius"]), "color": Color(float(ca[0]), float(ca[1]), float(ca[2]))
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
