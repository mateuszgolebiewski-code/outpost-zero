extends Node

# SystemNode: Base class for all system components in the ship

enum NodeType { POWER_SOURCE, BREAKER, FUSE, PUMP, COOLER, THRUSTER, REACTOR, LIFE_SUPPORT, ENGINE, RADAR, MINING }
enum FaultState { OK, OPEN_CIRCUIT, SHORT_CIRCUIT, LEAK, JAMMED }

var id: String = ""
var node_type: int = NodeType.POWER_SOURCE
var inputs: Array = []
var outputs: Array = []
var health: float = 100.0
var is_enabled: bool = true
var voltage_in: float = 0.0
var pressure_in: float = 0.0
var fault_state: int = FaultState.OK
var fault_tier: int = 0 # 0=OK, 1=drobna, 2=poważna, 3=krytyczna/kaskadowa
var cascade_timer: float = 0.0

func _ready() -> void:
	pass

func update_simulation() -> void:
	pass

func apply_damage(damage: float) -> void:
	health = max(0.0, health - damage)
	if health <= 0.0:
		fault_state = FaultState.SHORT_CIRCUIT
		is_enabled = false
		print("Node %s failed!" % id)

func repair() -> void:
	health = 100.0
	fault_state = FaultState.OK
	fault_tier = 0
	cascade_timer = 0.0
	is_enabled = true

func get_state() -> Dictionary:
	return {
		"id": id,
		"type": node_type,
		"enabled": is_enabled,
		"voltage": voltage_in,
		"pressure": pressure_in,
		"health": health,
		"fault": fault_state,
		"fault_tier": fault_tier
	}
