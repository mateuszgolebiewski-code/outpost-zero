extends Node2D

# StationDock: Dokowanie, kontrakty A->B, serwis statku i koordynacja modułów świata.
# Dane mapy, edytor F2 oraz rysowanie są wydzielone do MapData, MapEditor i WorldRenderer.

const MapDataScript = preload("res://scripts/world/map_data.gd")
const MapEditorScript = preload("res://scripts/world/map_editor.gd")
const WorldRendererScript = preload("res://scripts/world/world_renderer.gd")

@export var dock_radius: float = 160.0
@export var safe_dock_speed: float = 40.0
@export var hard_impact_speed: float = 95.0
@export var contract_payout: int = 500

var map_data
var map_editor: Node2D
var world_renderer: Node2D

var sim: Node
var ship: RigidBody2D
var docked_index: int = -1
var active_target_index: int = -1
var credits: int = 0
var deliveries: int = 0
var hard_impact_cooldown: float = 0.0
var pulse_time: float = 0.0

var ui_layer: CanvasLayer
var status_panel: Panel
var status_label: Label
var buy_fuse_btn: Button
var buy_scrap_btn: Button

func _ready() -> void:
	position = Vector2.ZERO
	RenderingServer.set_default_clear_color(Color(0.015, 0.018, 0.025))
	sim = get_node_or_null("/root/ShipSimulation")

	map_data = MapDataScript.new()
	map_data.load_from_json()

	world_renderer = WorldRendererScript.new()
	world_renderer.map_data = map_data
	world_renderer.dock_node = self
	add_child(world_renderer)

	map_editor = MapEditorScript.new()
	map_editor.map_data = map_data
	map_editor.map_changed.connect(func(): world_renderer.queue_redraw())
	map_editor.remove_requested.connect(_on_editor_remove_requested)
	add_child(map_editor)

	_build_hud()
	world_renderer.queue_redraw()

func _build_hud() -> void:
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)

	status_panel = Panel.new()
	status_panel.position = Vector2(12, 232)
	status_panel.size = Vector2(380, 72)
	ui_layer.add_child(status_panel)

	status_label = Label.new()
	status_label.position = Vector2(10, 8)
	status_label.size = Vector2(360, 56)
	status_label.clip_text = true
	status_label.add_theme_font_size_override("font_size", 11)
	status_label.text = ""
	status_panel.add_child(status_label)

	buy_fuse_btn = Button.new()
	buy_fuse_btn.text = "KUP BEZPIECZNIK (150 CR)"
	buy_fuse_btn.position = Vector2(10, 66)
	buy_fuse_btn.size = Vector2(178, 24)
	buy_fuse_btn.add_theme_font_size_override("font_size", 10)
	buy_fuse_btn.visible = false
	buy_fuse_btn.pressed.connect(_on_buy_fuse_pressed)
	status_panel.add_child(buy_fuse_btn)

	buy_scrap_btn = Button.new()
	buy_scrap_btn.text = "KUP ZŁOM x2 (60 CR)"
	buy_scrap_btn.position = Vector2(192, 66)
	buy_scrap_btn.size = Vector2(178, 24)
	buy_scrap_btn.add_theme_font_size_override("font_size", 10)
	buy_scrap_btn.visible = false
	buy_scrap_btn.pressed.connect(_on_buy_scrap_pressed)
	status_panel.add_child(buy_scrap_btn)

func _on_editor_remove_requested(world_pos: Vector2) -> void:
	active_target_index = map_data.remove_object_near(world_pos, active_target_index)
	world_renderer.queue_redraw()

func _find_ship() -> RigidBody2D:
	if ship and is_instance_valid(ship):
		return ship
	var parent = get_parent()
	if not parent:
		return null
	for child in parent.get_children():
		if child is RigidBody2D:
			ship = child
			return ship
	return null

func get_camera_zoom() -> float:
	var s = _find_ship()
	if s and s.has_method("get_camera_zoom"):
		return max(s.get_camera_zoom(), 0.012)
	return 0.45

func _physics_process(delta: float) -> void:
	pulse_time += delta
	if hard_impact_cooldown > 0.0:
		hard_impact_cooldown = max(0.0, hard_impact_cooldown - delta)

	var s = _find_ship()
	if not s:
		status_label.text = "SIEĆ STACJI: Brak wykrytego statku!"
		return

	if map_data.stations.is_empty():
		status_label.text = "BRAK STACJI NA MAPIE [F2 -> Dodaj stację]"
		world_renderer.queue_redraw()
		return

	var speed = s.linear_velocity.length()
	var current_zone: int = -1
	var nearest_idx: int = 0
	var nearest_dist: float = INF

	for i in range(map_data.stations.size()):
		var d = s.global_position.distance_to(map_data.stations[i]["pos"])
		if d < nearest_dist:
			nearest_dist = d
			nearest_idx = i
		if d <= dock_radius:
			current_zone = i

	if current_zone != -1 and not map_editor.editor_mode:
		if speed <= safe_dock_speed:
			if docked_index != current_zone:
				_on_dock_established(s, current_zone)
			_service_ship(s, delta)
		elif speed >= hard_impact_speed and hard_impact_cooldown <= 0.0:
			_on_hard_impact()
	else:
		docked_index = -1

	_update_status(s, current_zone, nearest_idx, nearest_dist, speed)
	world_renderer.queue_redraw()

func _on_dock_established(s: RigidBody2D, station_idx: int) -> void:
	docked_index = station_idx
	s.linear_velocity = Vector2.ZERO
	s.angular_velocity = 0.0

	if active_target_index == station_idx:
		if "cargo_slot" in s and s.cargo_slot > 0:
			if sim:
				sim.add_credits(contract_payout)
			else:
				credits += contract_payout
			deliveries += 1
			if s.has_method("set_cargo_slot"):
				s.set_cargo_slot(0)
		active_target_index = -1

	if active_target_index == -1 and map_data.stations.size() >= 2:
		active_target_index = (station_idx + 1) % map_data.stations.size()
		if s.has_method("set_cargo_slot"):
			s.set_cargo_slot(2)

func _service_ship(s: RigidBody2D, delta: float) -> void:
	if "fuel" in s and "max_fuel" in s:
		s.fuel = min(s.max_fuel, s.fuel + 35.0 * delta)
	if "engine_temp" in s:
		s.engine_temp = max(22.0, s.engine_temp - 40.0 * delta)
	if "overheat_triggered" in s and s.engine_temp < 75.0:
		s.overheat_triggered = false

func _on_hard_impact() -> void:
	hard_impact_cooldown = 2.0
	if sim:
		sim.blow_fuse("fuse_01")

func _on_buy_fuse_pressed() -> void:
	if sim:
		sim.buy_spare_fuse()

func _on_buy_scrap_pressed() -> void:
	if sim:
		sim.buy_scrap_pack()

func _update_status(s: RigidBody2D, current_zone: int, nearest_idx: int, nearest_dist: float, speed: float) -> void:
	var current_credits: int = sim.credits if sim else credits
	var spare_fuses: int = sim.spare_fuses if sim else 0
	var fuse_price: int = sim.fuse_price if sim else 150
	var scrap_parts: int = sim.scrap_parts if sim else 0
	var scrap_price: int = sim.scrap_pack_price if sim else 60

	var show_shop: bool = (docked_index != -1 and not map_editor.editor_mode)
	if status_panel:
		status_panel.size.y = 98 if show_shop else 66

	if buy_fuse_btn:
		buy_fuse_btn.visible = show_shop
		buy_fuse_btn.text = "KUP BEZPIECZNIK (%d CR)" % fuse_price
		buy_fuse_btn.disabled = current_credits < fuse_price

	if buy_scrap_btn:
		buy_scrap_btn.visible = show_shop
		buy_scrap_btn.text = "KUP ZŁOM x2 (%d CR)" % scrap_price
		buy_scrap_btn.disabled = current_credits < scrap_price

	var contract_line = ""
	if active_target_index == -1 or active_target_index >= map_data.stations.size():
		contract_line = "ZLECENIE: Brak — zadokuj na dowolnej stacji, aby pobrać ładunek"
	else:
		var tgt_pos: Vector2 = map_data.stations[active_target_index]["pos"]
		var tgt_dist = s.global_position.distance_to(tgt_pos)
		contract_line = "CEL: %s | DYSTANS: %.0f m (+%d CR)" % [map_data.stations[active_target_index]["name"], tgt_dist, contract_payout]

	var dock_line = ""
	if map_editor.editor_mode:
		dock_line = "TRYB EDYTORA AKTYWNY [F2 aby wrócić do gry]"
	elif docked_index != -1 and docked_index < map_data.stations.size():
		dock_line = "DOCK: ZADOKOWANO NA %s (TANKOWANIE + CHŁODZENIE)" % map_data.stations[docked_index]["name"]
	elif current_zone != -1 and speed > safe_dock_speed:
		dock_line = "DOCK: ZA SZYBKO! ZWOLNIJ PONIŻEJ %.0f (TERAZ: %.0f)" % [safe_dock_speed, speed]
	else:
		dock_line = "DOCK: Najbliższa %s (DYSTANS: %.0f m)" % [map_data.stations[nearest_idx]["name"], nearest_dist]

	status_label.text = (
		"KONTRAKTY: %d | CR: %d | BEZP: %d | ZŁOM: %d | [F2] Edytor\n" % [deliveries, current_credits, spare_fuses, scrap_parts]
		+ contract_line + "\n"
		+ dock_line
	)
