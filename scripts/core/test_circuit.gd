extends Node

# Test circuit setup and verification

func _ready() -> void:
	var sim = get_node("/root/ShipSimulation")
	
	# Create test nodes
	var battery = preload("res://scripts/core/system_node.gd").new()
	battery.name = "battery_01"
	battery.id = "battery_01"
	battery.node_type = 0 # POWER_SOURCE
	battery.voltage_in = 12.0
	battery.health = 100.0
	
	var breaker = preload("res://scripts/core/system_node.gd").new()
	breaker.name = "breaker_01"
	breaker.id = "breaker_01"
	breaker.node_type = 1 # BREAKER
	breaker.health = 100.0
	
	var fuse = preload("res://scripts/core/system_node.gd").new()
	fuse.name = "fuse_01"
	fuse.id = "fuse_01"
	fuse.node_type = 2 # FUSE
	fuse.health = 100.0
	
	var pump = preload("res://scripts/core/system_node.gd").new()
	pump.name = "pump_01"
	pump.id = "pump_01"
	pump.node_type = 3 # PUMP
	pump.health = 100.0
	
	# Connect nodes (simplified for test)
	battery.outputs = [breaker.id]
	breaker.inputs = [battery.id]
	breaker.outputs = [fuse.id]
	fuse.inputs = [breaker.id]
	fuse.outputs = [pump.id]
	pump.inputs = [fuse.id]
	
	# Add nodes to ShipSimulation
	sim.add_child(battery)
	sim.add_child(breaker)
	sim.add_child(fuse)
	sim.add_child(pump)
	
	# Test 1: Stan początkowy (wszystko sprawne)
	sim.propagate_voltage()
	print("Initial pump state: ", pump.is_enabled)
	
	# Test 2: Wyłączenie hebelka (breaker)
	breaker.is_enabled = false
	sim.propagate_voltage()
	print("After breaker off: ", pump.is_enabled)
	
	# Przywracamy hebelek, żeby przetestować niezależnie spalenie bezpiecznika
	breaker.is_enabled = true
	sim.propagate_voltage()
	print("After breaker reset: ", pump.is_enabled)
	
	# Test 3: Spalenie bezpiecznika (fuse)
	fuse.apply_damage(100.0)
	sim.propagate_voltage()
	print("After fuse failure: ", pump.is_enabled)

	# Przywrócenie sprawnego stanu po teście startowym (BUG-01)
	fuse.repair()
	sim.propagate_voltage()
