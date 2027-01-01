extends Node

# ShipSimulation: Core simulation system for the ship's electrical and hydraulic systems

@export var tick_interval: float = 0.2
@export var fuse_price: int = 150

var credits: int = 0
var spare_fuses: int = 2

var simulation_timer: Timer
var _last_pump_enabled: Variant = null

func _ready() -> void:
	# Dynamiczne utworzenie Timera, ponieważ skrypt działa jako Autoload bez sceny
	simulation_timer = Timer.new()
	simulation_timer.wait_time = tick_interval
	simulation_timer.autostart = true
	simulation_timer.timeout.connect(_on_Timer_timeout)
	add_child(simulation_timer)

func _on_Timer_timeout() -> void:
	propagate_voltage()

func propagate_voltage() -> void:
	# Pobieramy węzły bezpiecznie (zabezpieczenie przed brakiem węzła na starcie)
	var battery = get_node_or_null("/root/ShipSimulation/battery_01")
	var breaker = get_node_or_null("/root/ShipSimulation/breaker_01")
	var fuse = get_node_or_null("/root/ShipSimulation/fuse_01")
	var pump = get_node_or_null("/root/ShipSimulation/pump_01")

	if not (battery and breaker and fuse and pump):
		return

	# Propagacja napięcia z zerowaniem w przypadku przerwy w obwodzie
	if battery.is_enabled:
		breaker.voltage_in = battery.voltage_in
	else:
		breaker.voltage_in = 0.0

	if breaker.is_enabled:
		fuse.voltage_in = breaker.voltage_in
	else:
		fuse.voltage_in = 0.0

	if fuse.is_enabled:
		pump.voltage_in = fuse.voltage_in
	else:
		pump.voltage_in = 0.0

	# Sprawdzenie stanu pompy (loguj tylko przy zmianie stanu)
	var next_enabled: bool = pump.voltage_in > 0.0
	pump.is_enabled = next_enabled
	if _last_pump_enabled != next_enabled:
		_last_pump_enabled = next_enabled
		if next_enabled:
			print("Pump %s is ON (voltage: %.2f)" % [pump.id, pump.voltage_in])
		else:
			print("Pump %s is OFF (no voltage)" % [pump.id])

func toggle_breaker(node_name: String = "breaker_01") -> bool:
	var breaker = get_node_or_null(node_name)
	if not breaker:
		return false
	breaker.is_enabled = not breaker.is_enabled
	propagate_voltage()
	return true

func blow_fuse(node_name: String = "fuse_01") -> bool:
	var fuse = get_node_or_null(node_name)
	if not fuse or not fuse.is_enabled:
		return false
	fuse.apply_damage(100.0)
	propagate_voltage()
	return true

func replace_fuse(node_name: String = "fuse_01") -> bool:
	if spare_fuses <= 0:
		return false
	var fuse = get_node_or_null(node_name)
	if not fuse:
		return false
	spare_fuses -= 1
	fuse.health = 100.0
	fuse.fault_state = 0
	fuse.is_enabled = true
	propagate_voltage()
	return true

func add_credits(amount: int) -> void:
	credits = max(0, credits + amount)

func buy_spare_fuse() -> bool:
	if credits < fuse_price:
		return false
	credits -= fuse_price
	spare_fuses += 1
	return true
