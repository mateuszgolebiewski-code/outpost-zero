extends RefCounted

# MapData: Model danych układu planetarnego, masy i grawitacja SOI oraz zapis/odczyt system_map.json.

const MAP_FILE_PATH: String = "res://data/system_map.json"
const USER_MAP_PATH: String = "user://system_map.json"
const GRAV_CONST: float = 1.0

var star_pos: Vector2 = Vector2.ZERO
var star_radius: float = 1800.0
var star_mass: float = 45000000.0

var bodies: Array[Dictionary] = [
	{"name": "VALE-I",  "orbit": 15000.0, "angle": 0.0,  "radius": 450.0, "mass": 1200000.0, "color": Color(0.32, 0.48, 0.56)},
	{"name": "CRUX-II", "orbit": 29000.0, "angle": 2.9,  "radius": 720.0, "mass": 2400000.0, "color": Color(0.58, 0.36, 0.28)},
	{"name": "KHOR-III","orbit": 42000.0, "angle": -1.2, "radius": 520.0, "mass": 1500000.0, "color": Color(0.45, 0.52, 0.46)}
]

var moons: Array[Dictionary] = []

var stations: Array[Dictionary] = [
	{"name": "OUTPOST ALPHA", "pos": Vector2(15000, 0)},
	{"name": "OUTPOST BETA",  "pos": Vector2(-28100, 7000)}
]

var asteroids: Array[Dictionary] = []
var mining_nodes: Array[Dictionary] = []

func generate_mining_fields(seed_val: int = 42107) -> void:
	mining_nodes.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val

	# 1. Lokalne pola szczątków i rudy blisko Ziemi/Marsa (łatwy dostęp dla SKIFF-1)
	var starter_centers: Array[Vector2] = [
		Vector2(65800.0, 2200.0),
		Vector2(56500.0, -4500.0),
		Vector2(21000.0, 84000.0)
	]
	for center in starter_centers:
		for _i in range(6):
			var offset := Vector2.RIGHT.rotated(rng.randf_range(0.0, TAU)) * rng.randf_range(250.0, 1600.0)
			var kind: String = "scrap" if rng.randf() < 0.55 else "ore"
			var amt: int = rng.randi_range(3, 6)
			mining_nodes.append({
				"pos": center + offset,
				"radius": rng.randf_range(95.0, 190.0),
				"kind": kind,
				"amount": amt,
				"max_amount": amt
			})

	# 2. Proceduralny pas asteroid i wraków między Marsem a Jowiszem
	for _j in range(42):
		var ang: float = rng.randf_range(0.0, TAU)
		var orb: float = rng.randf_range(104000.0, 132000.0)
		var kind: String = "ore" if rng.randf() < 0.65 else "scrap"
		var amt: int = rng.randi_range(4, 9)
		mining_nodes.append({
			"pos": Vector2.RIGHT.rotated(ang) * orb,
			"radius": rng.randf_range(140.0, 290.0),
			"kind": kind,
			"amount": amt,
			"max_amount": amt
		})

func find_nearest_mining_node(pos: Vector2, max_dist: float) -> Dictionary:
	var best_idx: int = -1
	var best_dist: float = max_dist
	for i in range(mining_nodes.size()):
		var m: Dictionary = mining_nodes[i]
		if int(m["amount"]) <= 0:
			continue
		var d: float = pos.distance_to(m["pos"])
		if d < best_dist:
			best_dist = d
			best_idx = i
	if best_idx == -1:
		return {}
	return {"index": best_idx, "dist": best_dist, "node": mining_nodes[best_idx]}

func get_body_pos(b: Dictionary) -> Vector2:
	return Vector2.RIGHT.rotated(b["angle"]) * b["orbit"]

func get_body_soi(b: Dictionary) -> float:
	return float(b["radius"]) * 10.0

func get_moon_pos(m: Dictionary) -> Vector2:
	var p_name: String = str(m.get("parent", "")).to_upper()
	for b in bodies:
		if str(b["name"]).to_upper() == p_name:
			return get_body_pos(b) + Vector2.RIGHT.rotated(float(m["angle"])) * float(m["orbit"])
	return Vector2.RIGHT.rotated(float(m["angle"])) * float(m["orbit"])

func get_moon_soi(m: Dictionary) -> float:
	return float(m["radius"]) * 6.5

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

	# Grawitacja księżyców w ich lokalnej strefie wpływu (SOI)
	for m in moons:
		var m_pos: Vector2 = get_moon_pos(m)
		var to_m: Vector2 = m_pos - world_pos
		var dm: float = to_m.length()
		var m_soi: float = get_moon_soi(m)
		if dm <= m_soi:
			var safe_dm: float = maxf(dm, float(m["radius"]) * 1.35)
			var mm: float = float(m.get("mass", float(m["radius"]) * float(m["radius"]) * 2.0))
			var a_m: float = minf((GRAV_CONST * mm) / (safe_dm * safe_dm), 30.0)
			total_accel += to_m.normalized() * a_m
			if a_m > dominant_mag:
				dominant_mag = a_m
				dominant_name = str(m["name"])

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
			"pos": world_pos,
			"type": "HUB"
		})
	elif tool_idx == 2:
		asteroids.append({
			"pos": world_pos,
			"radius": randf_range(120.0, 310.0)
		})

func find_object_near(world_pos: Vector2, search_radius: float = 2200.0) -> Dictionary:
	var best_type: String = ""
	var best_idx: int = -1
	var best_dist: float = search_radius

	for i in range(stations.size()):
		var d: float = world_pos.distance_to(stations[i]["pos"])
		if d < best_dist:
			best_dist = d
			best_type = "station"
			best_idx = i

	for i in range(bodies.size()):
		var p: Vector2 = get_body_pos(bodies[i])
		var d: float = world_pos.distance_to(p)
		if d < best_dist + float(bodies[i]["radius"]):
			best_dist = d
			best_type = "body"
			best_idx = i

	for i in range(asteroids.size()):
		var d: float = world_pos.distance_to(asteroids[i]["pos"])
		if d < best_dist + float(asteroids[i]["radius"]):
			best_dist = d
			best_type = "asteroid"
			best_idx = i

	if best_idx == -1:
		return {}
	return {"type": best_type, "index": best_idx}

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
	var data = {"bodies": [], "moons": [], "stations": [], "asteroids": []}
	for b in bodies:
		var c: Color = b["color"]
		data["bodies"].append({
			"name": b["name"], "orbit": b["orbit"], "angle": b["angle"],
			"radius": b["radius"], "mass": b.get("mass", float(b["radius"]) * float(b["radius"]) * 3.8),
			"color": [c.r, c.g, c.b]
		})
	for m in moons:
		var mc: Color = m["color"]
		data["moons"].append({
			"name": m["name"], "parent": m["parent"], "orbit": m["orbit"], "angle": m["angle"],
			"radius": m["radius"], "mass": m.get("mass", float(m["radius"]) * float(m["radius"]) * 2.0),
			"color": [mc.r, mc.g, mc.b]
		})
	for st in stations:
		var p: Vector2 = st["pos"]
		data["stations"].append({"name": st["name"], "pos": [p.x, p.y], "type": st.get("type", "HUB"), "faction": st.get("faction", "UN")})
	for a in asteroids:
		var p: Vector2 = a["pos"]
		data["asteroids"].append({"pos": [p.x, p.y], "radius": a["radius"]})

	var json_str: String = JSON.stringify(data, "\t")
	var saved_ok: bool = false
	var uf = FileAccess.open(USER_MAP_PATH, FileAccess.WRITE)
	if uf:
		uf.store_string(json_str)
		uf.close()
		saved_ok = true

	if OS.has_feature("editor"):
		var dir = DirAccess.open("res://")
		if dir and not dir.dir_exists("data"):
			dir.make_dir("data")
		var f = FileAccess.open(MAP_FILE_PATH, FileAccess.WRITE)
		if f:
			f.store_string(json_str)
			f.close()
			saved_ok = true
	return saved_ok

func load_from_json() -> bool:
	var path: String = USER_MAP_PATH if FileAccess.file_exists(USER_MAP_PATH) else MAP_FILE_PATH
	if not FileAccess.file_exists(path):
		return false
	var f = FileAccess.open(path, FileAccess.READ)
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
	if parsed.has("moons"):
		moons.clear()
		for m in parsed["moons"]:
			var mca = m["color"]
			var mr: float = float(m["radius"])
			moons.append({
				"name": str(m["name"]), "parent": str(m.get("parent", "")),
				"orbit": float(m["orbit"]), "angle": float(m["angle"]),
				"radius": mr, "mass": float(m.get("mass", mr * mr * 2.0)),
				"color": Color(float(mca[0]), float(mca[1]), float(mca[2]))
			})
	if parsed.has("stations"):
		stations.clear()
		var default_types := {
			"LUNA (LOVELL CITY)": "HUB",
			"DEIMOS / MARS DOCK": "PRZEMYSŁOWA",
			"CERES STATION": "GÓRNICZA",
			"EROS STATION": "GÓRNICZA",
			"TYCHO STATION": "BADAWCZA",
			"PALLAS STATION": "GÓRNICZA",
			"GANYMEDE STATION": "HUB",
			"EUROPA DOCK": "PRZEMYSŁOWA",
			"TITAN STATION": "HUB",
			"PHOEBE STATION": "BADAWCZA"
		}
		var default_factions := {
			"LUNA (LOVELL CITY)": "UN",
			"DEIMOS / MARS DOCK": "MCR",
			"CERES STATION": "OPA",
			"EROS STATION": "OPA",
			"TYCHO STATION": "OPA",
			"PALLAS STATION": "OPA",
			"GANYMEDE STATION": "UN",
			"EUROPA DOCK": "UN",
			"TITAN STATION": "UN",
			"PHOEBE STATION": "MCR"
		}
		for st in parsed["stations"]:
			var pa = st["pos"]
			var s_name: String = str(st["name"])
			var s_type: String = str(st.get("type", default_types.get(s_name, "HUB")))
			var s_fac: String = str(st.get("faction", default_factions.get(s_name, "UN")))
			stations.append({"name": s_name, "pos": Vector2(float(pa[0]), float(pa[1])), "type": s_type, "faction": s_fac})
	if parsed.has("asteroids"):
		asteroids.clear()
		for a in parsed["asteroids"]:
			var pa = a["pos"]
			asteroids.append({"pos": Vector2(float(pa[0]), float(pa[1])), "radius": float(a["radius"])})

	return true
