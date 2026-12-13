extends Node
class_name AzurelineAudio

const SAMPLE_RATE := 22050.0

var engine_player: AudioStreamPlayer
var ambience_player: AudioStreamPlayer
var tyre_player: AudioStreamPlayer
var sound_enabled := true
var drive_active := false
var drive_paused := false
var speed_kmh := 0.0
var rpm_norm := 0.08
var throttle_amount := 0.0
var steering_amount := 0.0
var offroad_amount := 0.0
var _engine_phase := 0.0
var _engine_phase_b := 0.0
var _amb_phase := 0.0
var _amb_low := 0.0
var _amb_low_r := 0.0
var _noise_prev := 0.0
var _tyre_phase := 0.0
var _shift_envelope := 0.0
var _start_envelope := 0.0
var _random := RandomNumberGenerator.new()

func _ready() -> void:
	_random.randomize()
	engine_player = _make_generator_player("GT3_RS_Engine", -9.0, 0.20)
	ambience_player = _make_generator_player("Coastal_Ambience", -13.0, 0.36)
	tyre_player = _make_generator_player("Tyre_Road_Contact", -12.0, 0.18)

func _make_generator_player(player_name: String, volume: float, buffer_length: float) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.name = player_name
	var generator := AudioStreamGenerator.new()
	generator.mix_rate = SAMPLE_RATE
	generator.buffer_length = buffer_length
	player.stream = generator
	player.volume_db = volume if sound_enabled else -80.0
	add_child(player)
	player.play()
	return player

func set_drive_state(speed: float, rpm: float, throttle: bool, steering: float, offroad: bool, active: bool, paused: bool) -> void:
	speed_kmh = clampf(speed, 0.0, 110.0)
	rpm_norm = clampf(rpm, 0.0, 1.0)
	throttle_amount = 1.0 if throttle and active and not paused else 0.0
	steering_amount = absf(steering) if active and not paused else 0.0
	offroad_amount = 1.0 if offroad and active and not paused else 0.0
	drive_active = active
	drive_paused = paused

func set_sound_enabled(enabled: bool) -> void:
	sound_enabled = enabled
	var target := -9.0 if enabled else -80.0
	if engine_player:
		engine_player.volume_db = target
	if ambience_player:
		ambience_player.volume_db = -13.0 if enabled else -80.0
	if tyre_player:
		tyre_player.volume_db = -12.0 if enabled else -80.0

func notify_gear_shift() -> void:
	_shift_envelope = 1.0

func notify_engine_start() -> void:
	_start_envelope = 1.0

func _process(delta: float) -> void:
	_fill_engine()
	_fill_ambience()
	_fill_tyres(delta)

func _fill_engine() -> void:
	if not engine_player:
		return
	var playback := engine_player.get_stream_playback() as AudioStreamGeneratorPlayback
	if not playback:
		return
	var frames := playback.get_frames_available()
	var rpm_for_sound := rpm_norm if drive_active and not drive_paused else 0.07
	var frequency := 28.0 + rpm_for_sound * 132.0 + throttle_amount * 12.0
	for i in range(frames):
		_engine_phase = fposmod(_engine_phase + TAU * frequency / SAMPLE_RATE, TAU)
		_engine_phase_b = fposmod(_engine_phase_b + TAU * frequency * 0.5 / SAMPLE_RATE, TAU)
		var firing := sin(_engine_phase) + 0.42 * sin(_engine_phase * 2.0 + 0.16) + 0.18 * sin(_engine_phase * 3.0 + 0.31) + 0.07 * sin(_engine_phase * 5.0)
		var boxer_pulse := sin(_engine_phase_b * 3.0 + 0.25) * 0.12
		var intake := _random.randf_range(-1.0, 1.0) * (0.006 + throttle_amount * 0.014)
		var load := 0.048 + throttle_amount * 0.038
		_shift_envelope = maxf(0.0, _shift_envelope - 0.00045)
		var shift_pop := sin(_engine_phase * 7.0) * _shift_envelope * 0.025
		_start_envelope = maxf(0.0, _start_envelope - 0.00034)
		var starter_rumble := sin(_engine_phase * 0.58) * _start_envelope * 0.065
		var sample := (firing * load + boxer_pulse * 0.18 + intake + shift_pop + starter_rumble) * 0.68
		playback.push_frame(Vector2(sample * 0.98, sample * 1.02))

func _fill_ambience() -> void:
	if not ambience_player:
		return
	var playback := ambience_player.get_stream_playback() as AudioStreamGeneratorPlayback
	if not playback:
		return
	var frames := playback.get_frames_available()
	for i in range(frames):
		_amb_phase = fposmod(_amb_phase + TAU * 0.075 / SAMPLE_RATE, TAU)
		var white_l := _random.randf_range(-1.0, 1.0)
		var white_r := _random.randf_range(-1.0, 1.0)
		_amb_low = lerpf(_amb_low, white_l, 0.004)
		_amb_low_r = lerpf(_amb_low_r, white_r, 0.004)
		var swell := pow(maxf(0.0, sin(_amb_phase)), 2.3)
		var surf_l := _amb_low * 0.12 + white_l * (0.012 + swell * 0.032)
		var surf_r := _amb_low_r * 0.12 + white_r * (0.012 + swell * 0.032)
		var wind_l := (white_l - _noise_prev) * 0.006
		var wind_r := (white_r - _noise_prev) * 0.006
		_noise_prev = white_l
		var road_wind := clampf(speed_kmh / 190.0, 0.0, 1.0) * 0.022
		playback.push_frame(Vector2(surf_l + wind_l - road_wind, surf_r + wind_r - road_wind * 0.96))

func _fill_tyres(delta: float) -> void:
	if not tyre_player:
		return
	var playback := tyre_player.get_stream_playback() as AudioStreamGeneratorPlayback
	if not playback:
		return
	var frames := playback.get_frames_available()
	var corner_load := clampf((steering_amount - 0.38) * 1.05, 0.0, 0.32) * clampf(speed_kmh / 85.0, 0.0, 1.0)
	corner_load = maxf(corner_load, offroad_amount * 0.28)
	var target_volume := corner_load if drive_active and not drive_paused else 0.0
	for i in range(frames):
		_tyre_phase = fposmod(_tyre_phase + TAU * (760.0 + corner_load * 420.0) / SAMPLE_RATE, TAU)
		var modulation := 0.78 + 0.22 * sin(_tyre_phase * 0.31)
		var noise := _random.randf_range(-1.0, 1.0)
		var road_hum := sin(_tyre_phase) * 0.010 * target_volume * modulation
		var road_texture := noise * (0.003 + target_volume * 0.008)
		playback.push_frame(Vector2(road_hum + road_texture, road_hum * 0.92 - road_texture * 0.58))
