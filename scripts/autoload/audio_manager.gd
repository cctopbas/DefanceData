extends Node

const SAMPLE_RATE := 22050

var _sfx_streams: Dictionary = {}
var _music_player: AudioStreamPlayer
var _sfx_players: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0

func _ready() -> void:
	_ensure_buses()
	_build_sfx_library()
	_setup_players()
	_apply_saved_volumes()

func _ensure_buses() -> void:
	if AudioServer.get_bus_index("Music") == -1:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, "Music")
		AudioServer.set_bus_send(idx, "Master")
	if AudioServer.get_bus_index("SFX") == -1:
		var idx := AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, "SFX")
		AudioServer.set_bus_send(idx, "Master")

func _setup_players() -> void:
	for i in range(12):
		var p := AudioStreamPlayer.new()
		p.bus = "SFX"
		add_child(p)
		_sfx_players.append(p)

	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music"
	_music_player.stream = _generate_ambient_loop()
	add_child(_music_player)
	_music_player.play()

func _apply_saved_volumes() -> void:
	var vols: Dictionary = SaveManager.data.get("volumes", {})
	set_bus_volume("Master", float(vols.get("master", 0.85)), false)
	set_bus_volume("Music", float(vols.get("music", 0.45)), false)
	set_bus_volume("SFX", float(vols.get("sfx", 0.85)), false)
	set_muted(bool(vols.get("muted", false)), false)

func set_bus_volume(bus_name: String, linear: float, save: bool = true) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	var clamped := clampf(linear, 0.0, 1.0)
	var db := -80.0 if clamped <= 0.001 else linear_to_db(clamped)
	AudioServer.set_bus_volume_db(idx, db)
	if save:
		var vols: Dictionary = SaveManager.data.get("volumes", {})
		vols[bus_name.to_lower()] = clamped
		SaveManager.data["volumes"] = vols
		SaveManager.save_game()

func set_muted(muted: bool, save: bool = true) -> void:
	var idx := AudioServer.get_bus_index("Master")
	if idx != -1:
		AudioServer.set_bus_mute(idx, muted)
	if save:
		var vols: Dictionary = SaveManager.data.get("volumes", {})
		vols["muted"] = muted
		SaveManager.data["volumes"] = vols
		SaveManager.save_game()

func play_sfx(sfx_name: String) -> void:
	if not _sfx_streams.has(sfx_name):
		return
	var p := _sfx_players[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_players.size()
	p.stream = _sfx_streams[sfx_name]
	p.pitch_scale = randf_range(0.95, 1.05)
	p.play()

func _build_sfx_library() -> void:
	_sfx_streams["shoot_firewall"] = _synth_tone(640.0, 260.0, 0.07, 0.25, "square")
	_sfx_streams["shoot_laser"] = _synth_tone(1100.0, 820.0, 0.045, 0.16, "saw")
	_sfx_streams["shoot_mortar"] = _synth_tone(180.0, 65.0, 0.16, 0.35, "sine")
	_sfx_streams["hit"] = _synth_tone(420.0, 180.0, 0.04, 0.18, "noise")
	_sfx_streams["kill"] = _synth_tone(520.0, 960.0, 0.10, 0.24, "sine")
	_sfx_streams["overheat"] = _synth_tone(320.0, 140.0, 0.25, 0.30, "saw")
	_sfx_streams["core_hit"] = _synth_tone(130.0, 55.0, 0.22, 0.40, "square")
	_sfx_streams["ui_click"] = _synth_tone(780.0, 920.0, 0.035, 0.16, "sine")
	_sfx_streams["skill_unlock"] = _synth_chord([440.0, 554.37, 659.25], 0.22, 0.25)
	_sfx_streams["respec"] = _synth_tone(680.0, 320.0, 0.18, 0.22, "sine")

func _synth_tone(freq_start: float, freq_end: float, duration: float, amp: float, wave: String) -> AudioStreamWAV:
	var sample_count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	var phase := 0.0
	for i in range(sample_count):
		var t := float(i) / float(maxi(1, sample_count - 1))
		var freq := lerpf(freq_start, freq_end, t)
		var env := (1.0 - t) * (1.0 - t)
		phase += TAU * freq / float(SAMPLE_RATE)
		var sample := 0.0
		match wave:
			"sine":
				sample = sin(phase)
			"square":
				sample = 1.0 if sin(phase) >= 0.0 else -1.0
			"saw":
				sample = fmod(phase / PI, 2.0) - 1.0
			"noise":
				sample = randf_range(-1.0, 1.0)
		var val := int(clampf(sample * amp * env, -1.0, 1.0) * 32767.0)
		data[i * 2] = val & 0xFF
		data[i * 2 + 1] = (val >> 8) & 0xFF

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = data
	return stream

func _synth_chord(freqs: Array, duration: float, amp: float) -> AudioStreamWAV:
	var sample_count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	for i in range(sample_count):
		var t := float(i) / float(maxi(1, sample_count - 1))
		var env := (1.0 - t)
		var s := 0.0
		for f in freqs:
			s += sin(TAU * float(f) * (float(i) / float(SAMPLE_RATE)))
		s /= float(maxi(1, freqs.size()))
		var val := int(clampf(s * amp * env, -1.0, 1.0) * 32767.0)
		data[i * 2] = val & 0xFF
		data[i * 2 + 1] = (val >> 8) & 0xFF

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.data = data
	return stream

func _generate_ambient_loop() -> AudioStreamWAV:
	var duration := 4.0
	var sample_count := int(SAMPLE_RATE * duration)
	var data := PackedByteArray()
	data.resize(sample_count * 2)
	for i in range(sample_count):
		var time_s := float(i) / float(SAMPLE_RATE)
		var pulse := 0.65 + 0.35 * sin(TAU * 0.25 * time_s)
		var s := 0.6 * sin(TAU * 55.0 * time_s) + 0.3 * sin(TAU * 82.41 * time_s) + 0.1 * sin(TAU * 110.0 * time_s)
		var val := int(clampf(s * 0.09 * pulse, -1.0, 1.0) * 32767.0)
		data[i * 2] = val & 0xFF
		data[i * 2 + 1] = (val >> 8) & 0xFF

	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.stereo = false
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = sample_count
	stream.data = data
	return stream
