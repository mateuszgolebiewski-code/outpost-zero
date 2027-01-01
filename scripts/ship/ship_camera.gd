extends Camera2D

# ShipCamera: Zarządzanie kamerą statku (zoom, panning MMB, blokada [F]).

const INTERIOR_ZOOM_THRESHOLD: float = 1.2

signal lock_changed(locked: bool)

var target_zoom: float = 0.35
var min_zoom: float = 0.0022
var max_zoom: float = 2.0
var camera_locked: bool = true
var is_panning: bool = false

func _ready() -> void:
	top_level = true
	ignore_rotation = true
	zoom = Vector2(target_zoom, target_zoom)
	position_smoothing_enabled = false

func is_interior_view() -> bool:
	return target_zoom >= INTERIOR_ZOOM_THRESHOLD

func lock_to_ship(ship_pos: Vector2) -> void:
	camera_locked = true
	is_panning = false
	global_position = ship_pos
	lock_changed.emit(camera_locked)

func update_follow(ship_pos: Vector2) -> void:
	zoom = zoom.lerp(Vector2(target_zoom, target_zoom), 0.15)
	if camera_locked:
		global_position = ship_pos

func handle_mouse_button(event: InputEventMouseButton) -> bool:
	if event.button_index == MOUSE_BUTTON_MIDDLE:
		is_panning = event.pressed
		if is_panning and camera_locked:
			camera_locked = false
			lock_changed.emit(camera_locked)
		return true
	if event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			target_zoom = clamp(target_zoom * 1.22, min_zoom, max_zoom)
			return true
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			target_zoom = clamp(target_zoom / 1.22, min_zoom, max_zoom)
			return true
	return false

func handle_mouse_motion(event: InputEventMouseMotion) -> void:
	if is_panning:
		global_position -= event.relative / zoom
