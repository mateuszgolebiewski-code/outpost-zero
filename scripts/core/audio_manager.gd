extends Node

# AudioManager: Proceduralny silnik audio w stylu Hard Sci-Fi / The Expanse (pętle napędu, RCS, szum kokpitu, SFX).

const SAMPLE_RATE: int = 22050

var master_volume: float = 0.7

var _thruster_player: AudioStreamPlayer
var _rcs_player: AudioStreamPlayer
var _hum_player: AudioStreamPlayer
var _mining_player: AudioStreamPlayer
var _sfx_player: AudioStreamPlayer

var _sfx_streams: Dictionary = {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var save_mgr = get_node_or_null("/root/SaveManager")
	if save_mgr and "audio_volume" in save_mgr:
		master_volume = float(save_mgr.audio_volume)

	_thruster_player = _make_loop_player(_load_or_synth("res://assets/audio/loops/loop_thruster_main.ogg", _synth_thruster_loop()), -40.0)
	_rcs_player = _make_loop_player(_load_or_synth("res://assets/audio/loops/loop_rcs_hiss.ogg", _synth_rcs_loop()), -40.0)
	_hum_player = _make_loop_player(_load_or_synth("res://assets/audio/loops/loop_cockpit_hum.ogg", _synth_hum_loop()), -40.0)
	_mining_player = _make_loop_player(_load_or_synth("res://assets/audio/sfx/sfx_mining_drill.ogg", _synth_mining_loop()), -40.0)

	_sfx_player = AudioStreamPlayer.new()
	add_child(_sfx_player)

	_sfx_streams["railgun"] = _load_or_synth("res://assets/audio/sfx/sfx_railgun_shot.wav", _synth_railgun())
	_sfx_streams["fuse_blow"] = _load_or_synth("res://assets/audio/sfx/sfx_fuse_blow.wav", _synth_fuse_blow())
	_sfx_streams["dock_clamp"] = _load_or_synth("res://assets/audio/sfx/sfx_dock_clamp.wav", _synth_dock_clamp())
	_sfx_streams["alarm"] = _load_or_synth("res://assets/audio/sfx/sfx_alarm_beep.wav", _synth_alarm())
	_sfx_streams["hull_hit"] = _synth_hull_hit()

func _load_or_synth(path: String, fallback: AudioStream) -> AudioStream:
	if ResourceLoader.exists(path):
		var s = load(path)
		if s is AudioStream:
			return s
	return fallback

func _make_loop_player(stream: AudioStream, start_db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = start_db
	add_child(p)
	if stream is AudioStreamWAV:
		stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		stream.loop_begin = 0
		stream.loop_end = int(stream.data.size())
	return p

func set_master_volume(vol: float) -> void:
	master_volume = clampf(vol, 0.0, 1.0)

func _vol_to_db(gain: float) -> float:
	var g: float = gain * master_volume
	if g <= 0.002:
		return -60.0
	return linear_to_db(clampf(g, 0.002, 1.5))

func update_ship_loops(thruster_on: bool, rcs_on: bool, mining_on: bool, in_game: bool) -> void:
	if not in_game or get_tree().paused:
		for p in [_thruster_player, _rcs_player, _hum_player, _mining_player]:
			if p and p.playing:
				p.stop()
		return

	_drive_loop(_hum_player, 0.14)
	_drive_loop(_thruster_player, 0.55 if thruster_on else 0.0)
	_drive_loop(_rcs_player, 0.24 if rcs_on else 0.0)
	_drive_loop(_mining_player, 0.28 if mining_on else 0.0)

func _drive_loop(player: AudioStreamPlayer, target_gain: float) -> void:
	if not player:
		return
	var target_db: float = _vol_to_db(target_gain)
	if target_gain > 0.005 and master_volume > 0.005:
		if not player.playing:
			player.play()
		player.volume_db = lerpf(player.volume_db, target_db, 0.16)
	else:
		player.volume_db = lerpf(player.volume_db, -60.0, 0.22)
		if player.volume_db <= -55.0 and player.playing:
			player.stop()

func play_sfx(id: String, gain: float = 0.65) -> void:
	if master_volume <= 0.005 or not _sfx_streams.has(id):
		return
	var p := AudioStreamPlayer.new()
	p.stream = _sfx_streams[id]
	p.volume_db = _vol_to_db(gain)
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()

func _make_wav(data: PackedByteArray) -> AudioStreamWAV:
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_8_BITS
	s.mix_rate = SAMPLE_RATE
	s.stereo = false
	s.data = data
	return s

func _synth_thruster_loop() -> AudioStreamWAV:
	var count: int = SAMPLE_RATE * 2
	var data := PackedByteArray()
	data.resize(count)
	var brown: float = 0.0
	for i in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		brown = clampf(brown + randf_range(-0.08, 0.08), -1.0, 1.0) * 0.996
		var sub: float = sin(TAU * 42.0 * t) * 0.42 + sin(TAU * 63.0 * t) * 0.22
		var pulse: float = 0.85 + 0.15 * sin(TAU * 7.5 * t)
		var v: float = (sub + brown * 0.55) * pulse
		data[i] = clampi(int(v * 105.0) + 128, 0, 255)
	return _make_wav(data)

func _synth_rcs_loop() -> AudioStreamWAV:
	var count: int = SAMPLE_RATE
	var data := PackedByteArray()
	data.resize(count)
	var prev: float = 0.0
	for i in range(count):
		var n: float = randf_range(-1.0, 1.0)
		var hp: float = (n - prev) * 0.55
		prev = n
		data[i] = clampi(int(hp * 110.0) + 128, 0, 255)
	return _make_wav(data)

func _synth_hum_loop() -> AudioStreamWAV:
	var count: int = SAMPLE_RATE * 2
	var data := PackedByteArray()
	data.resize(count)
	for i in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var v: float = sin(TAU * 54.0 * t) * 0.35 + sin(TAU * 108.0 * t) * 0.15 + sin(TAU * 0.5 * t) * 0.08
		data[i] = clampi(int(v * 90.0) + 128, 0, 255)
	return _make_wav(data)

func _synth_mining_loop() -> AudioStreamWAV:
	var count: int = SAMPLE_RATE
	var data := PackedByteArray()
	data.resize(count)
	for i in range(count):
		var t: float = float(i) / float(SAMPLE_RATE)
		var gate: float = 0.65 + 0.35 * sin(TAU * 14.0 * t)
		var v: float = (sin(TAU * 118.0 * t) * 0.45 + sin(TAU * 236.0 * t) * 0.25 + randf_range(-0.2, 0.2)) * gate
		data[i] = clampi(int(v * 100.0) + 128, 0, 255)
	return _make_wav(data)

func _synth_railgun() -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * 0.32)
	var data := PackedByteArray()
	data.resize(count)
	for i in range(count):
		var t: float = float(i) / float(count)
		var env: float = pow(1.0 - t, 2.2)
		var freq: float = lerpf(620.0, 58.0, pow(t, 0.45))
		var tone: float = sin(TAU * freq * (float(i) / float(SAMPLE_RATE)))
		var crack: float = randf_range(-1.0, 1.0) * pow(1.0 - t, 5.0)
		data[i] = clampi(int((tone * 0.65 + crack * 0.75) * env * 120.0) + 128, 0, 255)
	return _make_wav(data)

func _synth_fuse_blow() -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * 0.26)
	var data := PackedByteArray()
	data.resize(count)
	for i in range(count):
		var t: float = float(i) / float(count)
		var env: float = pow(1.0 - t, 1.8)
		var arc: float = randf_range(-1.0, 1.0) * (0.9 if t < 0.25 else 0.4)
		var zap: float = sin(TAU * lerpf(1800.0, 220.0, t) * (float(i) / float(SAMPLE_RATE))) * 0.45
		data[i] = clampi(int((arc + zap) * env * 115.0) + 128, 0, 255)
	return _make_wav(data)

func _synth_dock_clamp() -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * 0.42)
	var data := PackedByteArray()
	data.resize(count)
	for i in range(count):
		var t: float = float(i) / float(count)
		var env1: float = pow(maxf(0.0, 1.0 - t * 2.0), 2.5)
		var env2: float = pow(maxf(0.0, 1.0 - absf(t - 0.32) * 5.0), 2.0)
		var thud: float = sin(TAU * 68.0 * (float(i) / float(SAMPLE_RATE))) * env1
		var latch: float = (sin(TAU * 310.0 * (float(i) / float(SAMPLE_RATE))) * 0.5 + randf_range(-0.3, 0.3)) * env2
		data[i] = clampi(int((thud * 0.8 + latch * 0.65) * 120.0) + 128, 0, 255)
	return _make_wav(data)

func _synth_alarm() -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * 0.38)
	var data := PackedByteArray()
	data.resize(count)
	for i in range(count):
		var t: float = float(i) / float(count)
		var freq: float = 880.0 if t < 0.42 else 660.0
		var gate: float = 1.0 if ((t < 0.35) or (t > 0.48 and t < 0.85)) else 0.0
		var v: float = sin(TAU * freq * (float(i) / float(SAMPLE_RATE))) * gate
		data[i] = clampi(int(v * 95.0) + 128, 0, 255)
	return _make_wav(data)

func _synth_hull_hit() -> AudioStreamWAV:
	var count: int = int(SAMPLE_RATE * 0.35)
	var data := PackedByteArray()
	data.resize(count)
	for i in range(count):
		var t: float = float(i) / float(count)
		var env: float = pow(1.0 - t, 2.0)
		var thud: float = sin(TAU * lerpf(130.0, 38.0, t) * (float(i) / float(SAMPLE_RATE)))
		var crunch: float = randf_range(-1.0, 1.0) * pow(1.0 - t, 3.5)
		data[i] = clampi(int((thud * 0.75 + crunch * 0.6) * env * 122.0) + 128, 0, 255)
	return _make_wav(data)
