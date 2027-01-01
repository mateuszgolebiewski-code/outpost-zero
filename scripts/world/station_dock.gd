extends Node2D

# StationDock: Układ planetarny (skala The Expanse) z czarnym tłem kosmosu,
# skalowanymi nazwami planet i stacji, kontraktami A->B oraz edytorem mapy (F2).

const MAP_FILE_PATH: String = "res://data/system_map.json"

@export var dock_radius: float = 160.0
@export var safe_dock_speed: float = 40.0
@export var hard_impact_speed: float = 95.0
@export var contract_payout: int = 500

var star_pos: Vector2 = Vector2.ZERO
var star_radius: float = 420.0

var bodies: Array[Dictionary] = [
	{"name": "VALE-I",  "orbit": 3000.0, "angle": 0.0,  "radius": 180.0, "color": Color(0.32, 0.48, 0.56)},
	{"name": "CRUX-II", "orbit": 5800.0, "angle": 2.9,  "radius": 290.0, "color": Color(0.58, 0.36, 0.28)},
	{"name": "KHOR-III","orbit": 8400.0, "angle": -1.2, "radius": 210.0, "color": Color(0.45, 0.52, 0.46)}
]

var stations: Array[Dictionary] = [
	{"name": "OUTPOST ALPHA", "pos": Vector2(3000, 0)},
	{"name": "OUTPOST BETA",  "pos": Vector2(-5620, 1400)}
]

var asteroids: Array[Dictionary] = []

var sim: Node
var ship: RigidBody2D
var docked_index: int = -1
var active_target_index: int = -1
var credits: int = 0
var deliveries: int = 0
var hard_impact_cooldown: float = 0.0
var pulse_time: float = 0.0

# Tryb edytora mapy (F2)
var editor_mode: bool = false
var selected_tool: int = 0
var editor_panel: Panel
var editor_info_label: Label

var ui_layer: CanvasLayer
var status_label: Label
var buy_fuse_btn: Button

func _ready() -> void:
	position = Vector2.ZERO
	# Głębokie, ciemne tło kosmosu
	RenderingServer.set_default_clear_color(Color(0.015, 0.018, 0.025))
	sim = get_node_or_null("/root/ShipSimulation")
	_load_map_from_json()
	_build_hud()
	_build_editor_ui()
	queue_redraw()

func _build_hud() -> void:
	ui_layer = CanvasLayer.new()
	add_child(ui_layer)

	status_label = Label.new()
	status_label.position = Vector2(20, 360)
	status_label.text = ""
	ui_layer.add_child(status_label)

	buy_fuse_btn = Button.new()
	buy_fuse_btn.text = "KUP BEZPIECZNIK (150 CR)"
	buy_fuse_btn.position = Vector2(20, 424)
	buy_fuse_btn.size = Vector2(240, 34)
	buy_fuse_btn.visible = false
	buy_fuse_btn.pressed.connect(_on_buy_fuse_pressed)
	ui_layer.add_child(buy_fuse_btn)

func _build_editor_ui() -> void:
	editor_panel = Panel.new()
	editor_panel.position = Vector2(280, 16)
	editor_panel.size = Vector2(680, 86)
	editor_panel.visible = false
	ui_layer.add_child(editor_panel)

	var title = Label.new()
	title.text = "EDYTOR MAPY [F2]: LPM = Postaw | PPM = Usuń | Kółko = Zoom"
	title.position = Vector2(12, 8)
	editor_panel.add_child(title)

	var btn_planet = Button.new()
	btn_planet.text = "[1] PLANETA"
	btn_planet.position = Vector2(12, 38)
	btn_planet.size = Vector2(115, 34)
	btn_planet.pressed.connect(func(): selected_tool = 0; _update_editor_label())
	editor_panel.add_child(btn_planet)

	var btn_station = Button.new()
	btn_station.text = "[2] STACJA"
	btn_station.position = Vector2(135, 38)
	btn_station.size = Vector2(115, 34)
	btn_station.pressed.connect(func(): selected_tool = 1; _update_editor_label())
	editor_panel.add_child(btn_station)

	var btn_asteroid = Button.new()
	btn_asteroid.text = "[3] ASTEROIDA"
	btn_asteroid.position = Vector2(258, 38)
	btn_asteroid.size = Vector2(125, 34)
	btn_asteroid.pressed.connect(func(): selected_tool = 2; _update_editor_label())
	editor_panel.add_child(btn_asteroid)

	var btn_save = Button.new()
	btn_save.text = "ZAPISZ JSON"
	btn_save.position = Vector2(400, 38)
	btn_save.size = Vector2(125, 34)
	btn_save.pressed.connect(_save_map_to_json)
	editor_panel.add_child(btn_save)

	var btn_load = Button.new()
	btn_load.text = "WCZYTAJ JSON"
	btn_load.position = Vector2(533, 38)
	btn_load.size = Vector2(135, 34)
	btn_load.pressed.connect(_load_map_from_json)
	editor_panel.add_child(btn_load)

	editor_info_label = Label.new()
	editor_info_label.position = Vector2(430, 8)
	editor_panel.add_child(editor_info_label)
	_update_editor_label()

func _update_editor_label() -> void:
	if not editor_info_label:
		return
	var names = ["PLANETA", "STACJA", "ASTEROIDA"]
	editor_info_label.text = "Narzędzie: " + names[selected_tool]

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_F2:
			editor_mode = not editor_mode
			editor_panel.visible = editor_mode
			queue_redraw()
			return
		if editor_mode:
			if event.keycode == KEY_1:
				selected_tool = 0
				_update_editor_label()
			elif event.keycode == KEY_2:
				selected_tool = 1
				_update_editor_label()
			elif event.keycode == KEY_3:
				selected_tool = 2
				_update_editor_label()

	if editor_mode and event is InputEventMouseButton and event.pressed:
		var world_pos = get_global_mouse_position()
		if event.button_index == MOUSE_BUTTON_LEFT:
			_place_object_at(world_pos)
		elif event.button_index == MOUSE_BUTTON_RIGHT:
			_remove_object_near(world_pos)

func _place_object_at(world_pos: Vector2) -> void:
	if selected_tool == 0:
		bodies.append({
			"name": "PLANET-%d" % (bodies.size() + 1),
			"orbit": world_pos.length(),
			"angle": world_pos.angle(),
			"radius": randf_range(120.0, 280.0),
			"color": Color(randf_range(0.25, 0.7), randf_range(0.25, 0.65), randf_range(0.3, 0.7))
		})
	elif selected_tool == 1:
		stations.append({
			"name": "OUTPOST %d" % (stations.size() + 1),
			"pos": world_pos
		})
	elif selected_tool == 2:
		asteroids.append({
			"pos": world_pos,
			"radius": randf_range(35.0, 95.0)
		})
	queue_redraw()

func _remove_object_near(world_pos: Vector2) -> void:
	var best_type: String = ""
	var best_idx: int = -1
	var best_dist: float = 350.0

	for i in range(stations.size()):
		var d = world_pos.distance_to(stations[i]["pos"])
		if d < best_dist:
			best_dist = d
			best_type = "station"
			best_idx = i

	for i in range(bodies.size()):
		var p = Vector2.RIGHT.rotated(bodies[i]["angle"]) * bodies[i]["orbit"]
		var d = world_pos.distance_to(p)
		if d < best_dist + bodies[i]["radius"]:
			best_dist = d
			best_type = "body"
			best_idx = i

	for i in range(asteroids.size()):
		var d = world_pos.distance_to(asteroids[i]["pos"])
		if d < best_dist:
			best_dist = d
			best_type = "asteroid"
			best_idx = i

	if best_type == "station" and stations.size() > 1:
		stations.remove_at(best_idx)
		if active_target_index == best_idx:
			active_target_index = -1
	elif best_type == "body":
		bodies.remove_at(best_idx)
	elif best_type == "asteroid":
		asteroids.remove_at(best_idx)

	queue_redraw()

func _save_map_to_json() -> void:
	var data = {"bodies": [], "stations": [], "asteroids": []}
	for b in bodies:
		var c: Color = b["color"]
		data["bodies"].append({
			"name": b["name"], "orbit": b["orbit"], "angle": b["angle"],
			"radius": b["radius"], "color": [c.r, c.g, c.b]
		})
	for st in stations:
		var p: Vector2 = st["pos"]
		data["stations"].append({"name": st["name"], "pos": [p.x, p.y]})
	for a in asteroids:
		var p: Vector2 = a["pos"]
		data["asteroids"].append({"pos": [p.x, p.y], "radius": a["radius"]})

	var dir = DirAccess.open("res://")
	if dir and not dir.dir_exists("data"):
		dir.make_dir("data")

	var f = FileAccess.open(MAP_FILE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data, "\t"))
		f.close()
		if editor_info_label:
			editor_info_label.text = "ZAPISANO!"
	elif editor_info_label:
		editor_info_label.text = "BŁĄD ZAPISU"

func _load_map_from_json() -> void:
	if not FileAccess.file_exists(MAP_FILE_PATH):
		return
	var f = FileAccess.open(MAP_FILE_PATH, FileAccess.READ)
	if not f:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return

	if parsed.has("bodies"):
		bodies.clear()
		for b in parsed["bodies"]:
			var ca = b["color"]
			bodies.append({
				"name": str(b["name"]), "orbit": float(b["orbit"]), "angle": float(b["angle"]),
				"radius": float(b["radius"]), "color": Color(float(ca[0]), float(ca[1]), float(ca[2]))
			})
	if parsed.has("stations"):
		stations.clear()
		for st in parsed["stations"]:
			var pa = st["pos"]
			stations.append({"name": str(st["name"]), "pos": Vector2(float(pa[0]), float(pa[1]))})
	if parsed.has("asteroids"):
		asteroids.clear()
		for a in parsed["asteroids"]:
			var pa = a["pos"]
			asteroids.append({"pos": Vector2(float(pa[0]), float(pa[1])), "radius": float(a["radius"])})

	if editor_info_label:
		editor_info_label.text = "WCZYTANO!"
	queue_redraw()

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

func _physics_process(delta: float) -> void:
	pulse_time += delta
	if hard_impact_cooldown > 0.0:
		hard_impact_cooldown = max(0.0, hard_impact_cooldown - delta)

	var s = _find_ship()
	if not s:
		status_label.text = "SIEĆ STACJI: Brak wykrytego statku!"
		return

	if stations.is_empty():
		status_label.text = "BRAK STACJI NA MAPIE [F2 -> Dodaj stację]"
		queue_redraw()
		return

	var speed = s.linear_velocity.length()
	var current_zone: int = -1
	var nearest_idx: int = 0
	var nearest_dist: float = INF

	for i in range(stations.size()):
		var d = s.global_position.distance_to(stations[i]["pos"])
		if d < nearest_dist:
			nearest_dist = d
			nearest_idx = i
		if d <= dock_radius:
			current_zone = i

	if current_zone != -1 and not editor_mode:
		if speed <= safe_dock_speed:
			if docked_index != current_zone:
				_on_dock_established(s, current_zone)
			_service_ship(s, delta)
		elif speed >= hard_impact_speed and hard_impact_cooldown <= 0.0:
			_on_hard_impact()
	else:
		docked_index = -1

	_update_status(s, current_zone, nearest_idx, nearest_dist, speed)
	queue_redraw()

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
			s.cargo_slot = 0
			_sync_ship_cargo(s)
		active_target_index = -1

	if active_target_index == -1 and stations.size() >= 2:
		var next_idx = (station_idx + 1) % stations.size()
		active_target_index = next_idx
		if "cargo_slot" in s:
			s.cargo_slot = 2
			_sync_ship_cargo(s)

func _sync_ship_cargo(s: RigidBody2D) -> void:
	if s.has_method("_update_mass_and_com"):
		s._update_mass_and_com()
	if "cargo_btn" in s and s.cargo_btn and "cargo_slot_names" in s:
		s.cargo_btn.text = "[C] ŁADUNEK: " + s.cargo_slot_names[s.cargo_slot]
	s.queue_redraw()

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

func _update_status(s: RigidBody2D, current_zone: int, nearest_idx: int, nearest_dist: float, speed: float) -> void:
	var current_credits: int = sim.credits if sim else credits
	var spare_fuses: int = sim.spare_fuses if sim else 0
	var fuse_price: int = sim.fuse_price if sim else 150

	if buy_fuse_btn:
		buy_fuse_btn.visible = (docked_index != -1 and not editor_mode)
		buy_fuse_btn.text = "KUP BEZPIECZNIK (%d CR)" % fuse_price
		buy_fuse_btn.disabled = current_credits < fuse_price

	var contract_line = ""
	if active_target_index == -1 or active_target_index >= stations.size():
		contract_line = "ZLECENIE: Brak — zadokuj na dowolnej stacji, aby pobrać ładunek"
	else:
		var tgt_pos: Vector2 = stations[active_target_index]["pos"]
		var tgt_dist = s.global_position.distance_to(tgt_pos)
		contract_line = "CEL: %s | DYSTANS: %.0f m (+%d CR)" % [stations[active_target_index]["name"], tgt_dist, contract_payout]

	var dock_line = ""
	if editor_mode:
		dock_line = "TRYB EDYTORA AKTYWNY [F2 aby wrócić do gry]"
	elif docked_index != -1 and docked_index < stations.size():
		dock_line = "DOCK: ZADOKOWANO NA %s (TANKOWANIE + CHŁODZENIE)" % stations[docked_index]["name"]
	elif current_zone != -1 and speed > safe_dock_speed:
		dock_line = "DOCK: ZA SZYBKO! ZWOLNIJ PONIŻEJ %.0f (TERAZ: %.0f)" % [safe_dock_speed, speed]
	else:
		dock_line = "DOCK: Najbliższa %s (DYSTANS: %.0f m)" % [stations[nearest_idx]["name"], nearest_dist]

	status_label.text = (
		"KONTRAKTY: %d | KREDYTY: %d CR | BEZPIECZNIKI: %d | [F2] Edytor\n" % [deliveries, current_credits, spare_fuses]
		+ contract_line + "\n"
		+ dock_line
	)

func _draw() -> void:
	var font = ThemeDB.fallback_font
	var cam_zoom: float = 0.45
	var s = _find_ship()
	if s and "target_zoom" in s:
		cam_zoom = max(s.target_zoom, 0.012)
	var inv_zoom = clamp(1.0 / cam_zoom, 1.0, 50.0)
	var label_font_size = int(clamp(14.0 * inv_zoom, 14.0, 620.0))

	# 1. Linie orbit
	for b in bodies:
		draw_arc(star_pos, b["orbit"], 0.0, TAU, 160, Color(0.22, 0.3, 0.38, 0.35), 2.0 * inv_zoom)

	# 2. Gwiazda centralna (Słońce / Helios)
	draw_circle(star_pos, star_radius * 1.4, Color(1.0, 0.65, 0.2, 0.14))
	draw_circle(star_pos, star_radius, Color(1.0, 0.82, 0.35, 0.95))
	draw_string(font, star_pos + Vector2(star_radius + 40.0 * inv_zoom, 0), "SOL", HORIZONTAL_ALIGNMENT_LEFT, -1, label_font_size, Color(1.0, 0.88, 0.55))

	# 3. Planety + nazwy
	for b in bodies:
		var p = Vector2.RIGHT.rotated(b["angle"]) * b["orbit"]
		var r: float = b["radius"]
		draw_circle(p, r, b["color"])
		draw_arc(p, r + 16.0, 0.0, TAU, 48, Color(0.7, 0.85, 0.95, 0.3), 1.5 * inv_zoom)
		draw_string(font, p + Vector2(r + 18.0 * inv_zoom, 6.0 * inv_zoom), b["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, label_font_size, Color(0.78, 0.86, 0.94, 0.9))

	# 4. Asteroidy
	for a in asteroids:
		var p: Vector2 = a["pos"]
		var r: float = a["radius"]
		draw_circle(p, r, Color(0.32, 0.3, 0.28))
		draw_arc(p, r, 0.0, TAU, 20, Color(0.55, 0.52, 0.48), 1.0 * inv_zoom)

	# 5. Stacje + nazwy
	for i in range(stations.size()):
		var st = stations[i]
		var p: Vector2 = st["pos"]
		var is_docked_here = (docked_index == i)
		var is_target = (active_target_index == i)

		var ring_color = Color(0.25, 0.75, 0.95, 0.8)
		if is_docked_here:
			ring_color = Color(0.2, 0.95, 0.3, 0.95)
		elif is_target:
			var pulse = 0.65 + 0.35 * sin(pulse_time * 5.0)
			ring_color = Color(1.0, 0.75, 0.15, pulse)

		draw_arc(p, dock_radius, 0.0, TAU, 48, ring_color, 2.5 * inv_zoom)
		draw_circle(p, dock_radius, Color(ring_color.r, ring_color.g, ring_color.b, 0.08))

		draw_rect(Rect2(p.x - 36, p.y - 36, 72, 72), Color(0.2, 0.23, 0.25), true)
		draw_rect(Rect2(p.x - 36, p.y - 36, 72, 72), Color(0.75, 0.82, 0.85), false, 2.0)

		draw_line(p + Vector2(-18, 0), p + Vector2(18, 0), ring_color, 2.0)
		draw_line(p + Vector2(0, -18), p + Vector2(0, 18), ring_color, 2.0)

		draw_string(font, p + Vector2(-dock_radius * 0.6, -dock_radius - 14.0 * inv_zoom), st["name"], HORIZONTAL_ALIGNMENT_LEFT, -1, label_font_size, ring_color)
