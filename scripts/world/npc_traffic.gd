extends Node

# NpcTraffic: Symulacja ruchu statków NPC między stacjami z filtrowaniem widoczności przez radar.

const VISUAL_RANGE: float = 1800.0
const NPC_NAMES: Array[String] = [
	"COURIER-04", "HAULER-11", "TANKER-07", "MINER-02",
	"TUG-19", "FREIGHT-08", "SCOUT-03", "RIG-15"
]

var map_data
var npcs: Array[Dictionary] = []

func initialize(data, target_count: int = 8) -> void:
	map_data = data
	npcs.clear()
	if not map_data or map_data.stations.size() < 2 or target_count <= 0:
		return

	for i in range(target_count):
		var from_idx: int = i % map_data.stations.size()
		var to_idx: int = (from_idx + 1 + (i % (map_data.stations.size() - 1))) % map_data.stations.size()
		var p_from: Vector2 = map_data.stations[from_idx]["pos"]
		var p_to: Vector2 = map_data.stations[to_idx]["pos"]
		var t: float = randf_range(0.1, 0.85)
		var pos: Vector2 = p_from.lerp(p_to, t)
		var dir: Vector2 = (p_to - p_from).normalized()
		var speed: float = randf_range(75.0, 145.0)
		var npc_name: String = NPC_NAMES[i] if i < NPC_NAMES.size() else ("SHIP-%02d" % (i + 1))
		var fac: String = str(map_data.stations[from_idx].get("faction", "UN"))
		npcs.append({
			"name": npc_name,
			"faction": fac,
			"pos": pos,
			"dir": dir,
			"speed": speed,
			"to_idx": to_idx,
			"hp": 90.0,
			"max_hp": 90.0,
			"fire_cd": 2.2,
			"hostile_aggro": false
		})

func respawn_npc(idx: int) -> void:
	if idx < 0 or idx >= npcs.size() or not map_data or map_data.stations.size() < 2:
		return
	var from_idx: int = randi() % map_data.stations.size()
	var to_idx: int = (from_idx + 1 + (randi() % (map_data.stations.size() - 1))) % map_data.stations.size()
	var p_from: Vector2 = map_data.stations[from_idx]["pos"]
	var p_to: Vector2 = map_data.stations[to_idx]["pos"]
	npcs[idx]["pos"] = p_from
	npcs[idx]["faction"] = str(map_data.stations[from_idx].get("faction", "UN"))
	npcs[idx]["dir"] = (p_to - p_from).normalized()
	npcs[idx]["to_idx"] = to_idx
	npcs[idx]["hp"] = 90.0
	npcs[idx]["max_hp"] = 90.0
	npcs[idx]["fire_cd"] = 2.2
	npcs[idx]["hostile_aggro"] = false

func _physics_process(delta: float) -> void:
	step_traffic(delta)

func step_traffic(dt: float) -> void:
	if not map_data or map_data.stations.size() < 2 or dt <= 0.0:
		return

	for npc in npcs:
		var target_pos: Vector2 = map_data.stations[npc["to_idx"]]["pos"]
		var diff: Vector2 = target_pos - npc["pos"]
		var dist: float = diff.length()
		if dist < 180.0:
			var next_idx: int = randi() % map_data.stations.size()
			if next_idx == npc["to_idx"]:
				next_idx = (next_idx + 1) % map_data.stations.size()
			npc["to_idx"] = next_idx
			target_pos = map_data.stations[next_idx]["pos"]
			diff = target_pos - npc["pos"]
		npc["dir"] = diff.normalized()
		npc["pos"] += npc["dir"] * float(npc["speed"]) * dt

func get_visible_npcs(ship_pos: Vector2, radar_range: float) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var detect_r: float = maxf(radar_range, VISUAL_RANGE)
	for npc in npcs:
		var dist: float = ship_pos.distance_to(npc["pos"])
		if dist <= detect_r:
			result.append({
				"name": npc["name"],
				"faction": str(npc.get("faction", "UN")),
				"pos": npc["pos"],
				"dir": npc["dir"],
				"dist": dist,
				"by_radar": dist <= radar_range,
				"hp": float(npc.get("hp", 90.0)),
				"max_hp": float(npc.get("max_hp", 90.0)),
				"hostile_aggro": bool(npc.get("hostile_aggro", false))
			})
	result.sort_custom(func(a, b): return a["dist"] < b["dist"])
	return result
