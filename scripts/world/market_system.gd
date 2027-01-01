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

const TYPE_BIASES: Dictionary = {
	"HUB":         {"H2": 1.00, "MET": 1.00, "ELC": 1.00, "PRT": 1.00},
	"GÓRNICZA":    {"H2": 0.85, "MET": 0.68, "ELC": 1.25, "PRT": 1.20},
	"PRZEMYSŁOWA": {"H2": 0.88, "MET": 1.26, "ELC": 1.12, "PRT": 0.72},
	"BADAWCZA":    {"H2": 1.10, "MET": 1.22, "ELC": 0.70, "PRT": 1.05}
}

func initialize(station_count: int, stations_data: Array = []) -> void:
	station_markets.clear()
	for s_idx in range(station_count):
		var s_type: String = "HUB"
		if s_idx < stations_data.size():
			s_type = str(stations_data[s_idx].get("type", "HUB"))
		var biases: Dictionary = TYPE_BIASES.get(s_type, TYPE_BIASES["HUB"])
		var m: Dictionary = {}
		for c_idx in range(COMMODITIES.size()):
			var c: Dictionary = COMMODITIES[c_idx]
			var cid: String = c["id"]
			var base_p: float = float(c["base"])
			var spec_bias: float = float(biases.get(cid, 1.0))
			var jitter: float = 0.94 + fmod(float((s_idx * 3 + c_idx * 5) % 7) * 0.02, 0.14)
			var station_bias: float = spec_bias * jitter
			var hist: Array[int] = []
			var p: float = base_p * station_bias
			for _h in range(12):
				p = clampf(p * randf_range(0.92, 1.08), base_p * 0.50, base_p * 1.75)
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

func get_buy_price(station_idx: int, comm_id: String, sim: Node) -> int:
	var raw: float = float(get_price(station_idx, comm_id))
	var rep: float = float(sim.reputation) if (sim and "reputation" in sim) else 0.0
	var mult: float = clampf(1.0 - (rep / 100.0) * 0.15, 0.85, 1.15)
	return maxi(1, int(roundf(raw * mult)))

func get_sell_price(station_idx: int, comm_id: String, sim: Node) -> int:
	var raw: float = float(get_price(station_idx, comm_id))
	var rep: float = float(sim.reputation) if (sim and "reputation" in sim) else 0.0
	var mult: float = clampf(1.0 + (rep / 100.0) * 0.15, 0.85, 1.15)
	return maxi(1, int(roundf(raw * mult)))

func buy_unit(station_idx: int, comm_id: String, sim: Node, active_contract_mass: float) -> bool:
	if not sim:
		return false
	var price: int = get_buy_price(station_idx, comm_id, sim)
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
	var price: int = get_sell_price(station_idx, comm_id, sim)
	sim.trade_cargo[comm_id] = owned - 1
	sim.credits += price
	return true
