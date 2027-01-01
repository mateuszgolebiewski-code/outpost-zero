extends Node

# MarketSystem: Giełda surowców między stacjami (ceny popyt/podaż, historia do wykresów, kupno/sprzedaż).

const COMMODITIES: Array[Dictionary] = [
	{"id": "H2",  "name": "PALIWO H2",     "base": 40.0,  "mass": 1.0},
	{"id": "MET", "name": "STOPY METALI",  "base": 95.0,  "mass": 1.5},
	{"id": "ELC", "name": "ELEKTRONIKA",   "base": 180.0, "mass": 0.5},
	{"id": "PRT", "name": "CZĘŚCI MASZYN", "base": 140.0, "mass": 1.0}
]

var station_markets: Dictionary = {}
var _tick_timer: float = 0.0

func initialize(station_count: int) -> void:
	station_markets.clear()
	for s_idx in range(station_count):
		var m: Dictionary = {}
		for c_idx in range(COMMODITIES.size()):
			var c: Dictionary = COMMODITIES[c_idx]
			var cid: String = c["id"]
			var base_p: float = float(c["base"])
			var station_bias: float = 0.72 + fmod(float((s_idx * 3 + c_idx * 5) % 9) * 0.08, 0.64)
			var hist: Array[int] = []
			var p: float = base_p * station_bias
			for _h in range(12):
				p = clampf(p * randf_range(0.92, 1.08), base_p * 0.55, base_p * 1.65)
				hist.append(int(roundf(p)))
			m[cid] = {"bias": station_bias, "history": hist}
		station_markets[s_idx] = m

func _physics_process(delta: float) -> void:
	_tick_timer += delta
	if _tick_timer >= 20.0:
		_tick_timer = 0.0
		step_market()

func step_market() -> void:
	for s_idx in station_markets.keys():
		var m: Dictionary = station_markets[s_idx]
		for c in COMMODITIES:
			var cid: String = c["id"]
			var base_p: float = float(c["base"])
			var entry: Dictionary = m[cid]
			var hist: Array[int] = entry["history"]
			var last_p: float = float(hist[hist.size() - 1])
			var target: float = base_p * float(entry["bias"])
			var next_p: float = lerpf(last_p, target, 0.15) * randf_range(0.91, 1.09)
			next_p = clampf(next_p, base_p * 0.55, base_p * 1.65)
			hist.append(int(roundf(next_p)))
			if hist.size() > 12:
				hist.remove_at(0)

func get_price(station_idx: int, comm_id: String) -> int:
	if not station_markets.has(station_idx):
		return 100
	var m: Dictionary = station_markets[station_idx]
	if not m.has(comm_id):
		return 100
	var hist: Array[int] = m[comm_id]["history"]
	return hist[hist.size() - 1]

func get_history(station_idx: int, comm_id: String) -> Array[int]:
	if not station_markets.has(station_idx):
		return []
	var m: Dictionary = station_markets[station_idx]
	if not m.has(comm_id):
		return []
	return m[comm_id]["history"]

func buy_unit(station_idx: int, comm_id: String, sim: Node, active_contract_mass: float) -> bool:
	if not sim:
		return false
	var price: int = get_price(station_idx, comm_id)
	if sim.credits < price:
		return false
	var unit_mass: float = float(sim.trade_unit_masses.get(comm_id, 1.0))
	var stats: Dictionary = sim.get_ship_stats()
	var total_mass: float = active_contract_mass + sim.get_trade_cargo_mass() + unit_mass
	if total_mass > float(stats["cargo_capacity"]):
		return false
	sim.credits -= price
	sim.trade_cargo[comm_id] = int(sim.trade_cargo.get(comm_id, 0)) + 1
	return true

func sell_unit(station_idx: int, comm_id: String, sim: Node) -> bool:
	if not sim:
		return false
	var owned: int = int(sim.trade_cargo.get(comm_id, 0))
	if owned <= 0:
		return false
	var price: int = get_price(station_idx, comm_id)
	sim.trade_cargo[comm_id] = owned - 1
	sim.credits += price
	return true
