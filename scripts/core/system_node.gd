extends Node  # Or ReferencePool if you specifically need it

# SystemNode: Base class for all system components in the ship

# Properties
var id: String = ""
var node_type: int = 0 # 0=POWER_SOURCE, 1=BREAKER, 2=FUSE, 3=PUMP, etc.
var inputs: Array = []
var outputs: Array = []
var health: float = 100.0
var is_enabled: bool = true
var voltage_in: float = 0.0
var pressure_in: float = 0.0
var fault_state: int = 0 # 0=OK, 1=OPEN_CIRCUIT, 2=SHORT_CIRCUIT, etc.

# Methods
func _ready():
	pass

func update_simulation():
	# Base update logic for all nodes
	pass

func apply_damage(damage: float):
	health -= damage
	if health <= 0:
		fault_state = 2 # SHORT_CIRCUIT
		is_enabled = false
		print("Node %s failed!" % id)

func get_state():
	return {
		"id": id,
		"type": node_type,
		"enabled": is_enabled,
		"voltage": voltage_in,
		"health": health,
		"fault": fault_state
	}
