extends Node

const MIX_RATE := 22050.0
const STREAM_BUFFER_SECONDS := 0.25
const WAVE_GAIN := 0.022
const SPLASH_DURATION := 0.42
const ROAR_DURATION := 1.15

var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _stream: AudioStreamGenerator
var _sample_time := 0.0
var _wave_phase := 0.0
var _wave_filter := 0.0
var _drone_level := 0.0
var _target_drone_level := 0.0
var _reeling_active := false
var _reel_clock := 0.0
var _click_remaining := 0.0
var _splash_remaining := 0.0
var _roar_remaining := 0.0
var _radar_enabled := false
var _radar_interval := 2.4
var _radar_clock := 0.0
var _radar_ping_remaining := 0.0

func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.name = "ProceduralAudio"
	_player.bus = "Master"
	_stream = AudioStreamGenerator.new()
	_stream.mix_rate = MIX_RATE
	_stream.buffer_length = STREAM_BUFFER_SECONDS
	_player.stream = _stream
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback
	if _playback == null:
		push_error("AudioStreamGenerator playback could not be created")

func _process(_delta: float) -> void:
	if _playback == null:
		return
	var frames_available := _playback.get_frames_available()
	for _frame_index in range(frames_available):
		_playback.push_frame(_generate_frame())

func play_splash() -> void:
	_splash_remaining = SPLASH_DURATION

func set_reeling_sound(active: bool) -> void:
	_reeling_active = active

func set_tension_drone(level: float) -> void:
	_target_drone_level = clampf(level, 0.0, 1.0)

func play_monster_roar() -> void:
	_roar_remaining = ROAR_DURATION

func set_radar_signal(distance: float, enabled: bool) -> void:
	_radar_enabled = enabled and distance >= 0.0
	if not _radar_enabled:
		_radar_ping_remaining = 0.0
		return
	var proximity := 1.0 - clampf(distance / 240.0, 0.0, 1.0)
	_radar_interval = lerpf(2.4, 0.32, pow(proximity, 0.8))

func _generate_frame() -> Vector2:
	var step := 1.0 / MIX_RATE
	_sample_time += step
	_drone_level = move_toward(_drone_level, _target_drone_level, step * 1.8)
	_wave_phase += step * TAU * 0.12
	_wave_filter = lerpf(_wave_filter, randf_range(-1.0, 1.0), 0.045)
	var wave_modulation := 0.66 + 0.34 * sin(_wave_phase)
	var sample := _wave_filter * WAVE_GAIN * wave_modulation

	if _radar_enabled:
		_radar_clock -= step
		if _radar_clock <= 0.0:
			_radar_clock = _radar_interval
			_radar_ping_remaining = 0.075
	if _radar_ping_remaining > 0.0:
		var ping_progress := 1.0 - _radar_ping_remaining / 0.075
		var ping_envelope := sin(PI * ping_progress)
		sample += sin(TAU * 920.0 * _sample_time) * ping_envelope * 0.035
		_radar_ping_remaining = maxf(_radar_ping_remaining - step, 0.0)

	if _reeling_active:
		_reel_clock -= step
		if _reel_clock <= 0.0:
			_reel_clock = 0.31
			_click_remaining = 0.024
	if _click_remaining > 0.0:
		var click_progress := 1.0 - _click_remaining / 0.024
		var click_envelope := (1.0 - click_progress) * (1.0 - click_progress)
		sample += sin(TAU * 1450.0 * _sample_time) * click_envelope * 0.075
		sample += randf_range(-1.0, 1.0) * click_envelope * 0.018
		_click_remaining = maxf(_click_remaining - step, 0.0)

	if _splash_remaining > 0.0:
		var splash_progress := 1.0 - _splash_remaining / SPLASH_DURATION
		var splash_envelope := (1.0 - splash_progress) * exp(-splash_progress * 5.2)
		var splash_tone := sin(TAU * (175.0 - splash_progress * 105.0) * _sample_time)
		var splash_noise := randf_range(-1.0, 1.0) - _wave_filter * 0.6
		sample += (splash_noise * 0.16 + splash_tone * 0.09) * splash_envelope
		_splash_remaining = maxf(_splash_remaining - step, 0.0)

	if _drone_level > 0.001:
		var drone_tone := sin(TAU * (38.0 + _drone_level * 18.0) * _sample_time)
		var sub_tone := sin(TAU * 24.0 * _sample_time)
		sample += (drone_tone * 0.055 + sub_tone * 0.035) * _drone_level

	if _roar_remaining > 0.0:
		var roar_progress := 1.0 - _roar_remaining / ROAR_DURATION
		var roar_envelope := sin(PI * roar_progress) * (1.0 - roar_progress * 0.45)
		var roar_frequency := lerpf(74.0, 27.0, roar_progress)
		var roar_tone := sin(TAU * roar_frequency * _sample_time)
		var roar_noise := randf_range(-1.0, 1.0)
		sample += (roar_tone * 0.24 + roar_noise * 0.08) * roar_envelope
		_roar_remaining = maxf(_roar_remaining - step, 0.0)

	return Vector2.ONE * clampf(sample, -0.9, 0.9)
