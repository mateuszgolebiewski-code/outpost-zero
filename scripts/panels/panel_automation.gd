extends "res://scripts/panels/panel_base.gd"

# PanelAutomation: Terminal pokładowy z regułami alarmowymi IF [czujnik] [>/<] [próg] THEN [akcja].

const SENSORS: Array[String] = ["TEMP_SILNIKA", "PALIWO", "TLEN_O2", "CHŁODZENIE", "MOC_REAKTORA"]
const ACTIONS: Array[String] = ["ZRZUĆ_WARP_1X", "ZATRZYMAJ_CIĄG", "WYŁĄCZ_BREAKER", "ALARM_DŹWIĘKOWY"]

var sensor_idx: int = 0
var op_idx: int = 0 # 0: ">", 1: "<"
var threshold_val: float = 80.0
var action_idx: int = 0

var sensor_btn: Button
var op_btn: Button
var thr_label: Label
var action_btn: Button
var add_btn: Button
var rules_container: Control
var last_msg_label: Label
var alarm_player: AudioStreamPlayer

func _ready() -> void:
	super._ready()
	alarm_player = AudioStreamPlayer.new()
	alarm_player.stream = _create_alarm_beep()
	alarm_player.volume_db = -8.0
	add_child(alarm_player)
	if sim and sim.has_signal("automation_triggered"):
		sim.automation_triggered.connect(_on_automation_triggered)

func _create_alarm_beep() -> AudioStreamWAV:
	var sample_rate: int = 22050
	var sample_count: int = int(sample_rate * 0.12)
	var data := PackedByteArray()
	data.resize(sample_count)
	for i in range(sample_count):
		var t: float = float(i) / float(sample_count)
		var env: float = 1.0 - t * 0.5
		var wave: float = sin(t * TAU * 96.0)
		data[i] = clampi(int(wave * env * 90.0) + 128, 0, 255)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_8_BITS
	stream.mix_rate = sample_rate
	stream.stereo = false
	stream.data = data
	return stream

func _on_automation_triggered(_rule_label: String, action_id: String) -> void:
	if action_id == "ALARM_DŹWIĘKOWY" and alarm_player and alarm_player.stream:
		alarm_player.play()

func _build_ui() -> void:
	_setup_frame("TERMINAL AUTOMATYZACJI (IF / THEN)", Vector2(400, 360))

	var info = Label.new()
	info.text = "NOWA REGUŁA:"
	info.position = Vector2(12, 40)
	info.add_theme_font_size_override("font_size", 11)
	add_child(info)

	sensor_btn = Button.new()
	sensor_btn.position = Vector2(12, 62)
	sensor_btn.size = Vector2(160, 26)
	sensor_btn.add_theme_font_size_override("font_size", 11)
	sensor_btn.pressed.connect(func():
		sensor_idx = (sensor_idx + 1) % SENSORS.size()
		_play_click()
		_refresh_ui()
	)
	add_child(sensor_btn)

	op_btn = Button.new()
	op_btn.position = Vector2(178, 62)
	op_btn.size = Vector2(42, 26)
	op_btn.add_theme_font_size_override("font_size", 11)
	op_btn.pressed.connect(func():
		op_idx = 1 - op_idx
		_play_click()
		_refresh_ui()
	)
	add_child(op_btn)

	var minus_btn = Button.new()
	minus_btn.text = "-"
	minus_btn.position = Vector2(226, 62)
	minus_btn.size = Vector2(28, 26)
	minus_btn.pressed.connect(func():
		threshold_val = maxf(5.0, threshold_val - 5.0)
		_play_click()
		_refresh_ui()
	)
	add_child(minus_btn)

	thr_label = Label.new()
	thr_label.position = Vector2(260, 66)
	thr_label.size = Vector2(44, 22)
	thr_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	thr_label.add_theme_font_size_override("font_size", 11)
	add_child(thr_label)

	var plus_btn = Button.new()
	plus_btn.text = "+"
	plus_btn.position = Vector2(310, 62)
	plus_btn.size = Vector2(28, 26)
	plus_btn.pressed.connect(func():
		threshold_val = minf(120.0, threshold_val + 5.0)
		_play_click()
		_refresh_ui()
	)
	add_child(plus_btn)

	action_btn = Button.new()
	action_btn.position = Vector2(12, 96)
	action_btn.size = Vector2(236, 26)
	action_btn.add_theme_font_size_override("font_size", 11)
	action_btn.pressed.connect(func():
		action_idx = (action_idx + 1) % ACTIONS.size()
		_play_click()
		_refresh_ui()
	)
	add_child(action_btn)

	add_btn = Button.new()
	add_btn.text = "+ DODAJ REGUŁĘ"
	add_btn.position = Vector2(256, 96)
	add_btn.size = Vector2(132, 26)
	add_btn.add_theme_font_size_override("font_size", 11)
	add_btn.pressed.connect(_on_add_rule)
	add_child(add_btn)

	rules_container = Control.new()
	rules_container.position = Vector2(12, 134)
	rules_container.size = Vector2(376, 168)
	add_child(rules_container)

	last_msg_label = Label.new()
	last_msg_label.position = Vector2(12, 316)
	last_msg_label.size = Vector2(376, 24)
	last_msg_label.clip_text = true
	last_msg_label.add_theme_font_size_override("font_size", 11)
	last_msg_label.modulate = Color(1.0, 0.8, 0.3)
	add_child(last_msg_label)

func _on_add_rule() -> void:
	if not sim:
		return
	var op_str: String = ">" if op_idx == 0 else "<"
	if sim.add_automation_rule(SENSORS[sensor_idx], op_str, threshold_val, ACTIONS[action_idx]):
		_play_click()
		_rebuild_rules_list()
		_refresh_ui()

func _rebuild_rules_list() -> void:
	for c in rules_container.get_children():
		c.queue_free()
	if not sim:
		return
	for i in range(sim.automation_rules.size()):
		var r: Dictionary = sim.automation_rules[i]
		var row_y: float = float(i) * 38.0
		var idx: int = i

		var toggle_btn = Button.new()
		toggle_btn.text = "[ON]" if r["enabled"] else "[OFF]"
		toggle_btn.position = Vector2(0, row_y)
		toggle_btn.size = Vector2(48, 28)
		toggle_btn.add_theme_font_size_override("font_size", 10)
		toggle_btn.pressed.connect(func():
			sim.automation_rules[idx]["enabled"] = not sim.automation_rules[idx]["enabled"]
			_play_click()
			_rebuild_rules_list()
		)
		rules_container.add_child(toggle_btn)

		var lbl = Label.new()
		lbl.text = "IF %s %s %.0f -> %s" % [r["sensor"], r["op"], float(r["threshold"]), r["action"]]
		lbl.position = Vector2(54, row_y + 5)
		lbl.size = Vector2(284, 22)
		lbl.clip_text = true
		lbl.add_theme_font_size_override("font_size", 10)
		rules_container.add_child(lbl)

		var del_btn = Button.new()
		del_btn.text = "×"
		del_btn.position = Vector2(344, row_y)
		del_btn.size = Vector2(30, 28)
		del_btn.pressed.connect(func():
			sim.remove_automation_rule(idx)
			_play_click()
			_rebuild_rules_list()
			_refresh_ui()
		)
		rules_container.add_child(del_btn)

func _refresh_ui() -> void:
	sensor_btn.text = SENSORS[sensor_idx]
	op_btn.text = ">" if op_idx == 0 else "<"
	thr_label.text = "%.0f" % threshold_val
	action_btn.text = "THEN: " + ACTIONS[action_idx]

	if sim:
		add_btn.disabled = sim.automation_rules.size() >= 4
		last_msg_label.text = "OSTATNI ALARM: " + sim.last_automation_msg
		if rules_container.get_child_count() != sim.automation_rules.size() * 3:
			_rebuild_rules_list()
