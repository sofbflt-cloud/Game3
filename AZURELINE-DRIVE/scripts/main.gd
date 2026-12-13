extends Node3D

const RoadWorldScript = preload("res://scripts/road_world.gd")
const CarFactoryScript = preload("res://scripts/car_factory.gd")
const HudScript = preload("res://scripts/coast_hud.gd")
const AudioScript = preload("res://scripts/audio_manager.gd")
const ShowroomScript = preload("res://scripts/showroom.gd")

const MAX_SPEED := 90.0
const ACCELERATION := 24.0
const BRAKE_POWER := 88.0
const ROAD_EDGE := 7.6
const PLAYER_GROUND_OFFSET := 0.13
const MODE_AUTOMATIC := "automatic"
const MODE_MANUAL := "manual"
const MODE_CRUISE := "cruise"
const CRUISE_DEFAULT_KMH := 68.0

var road
var showroom: Node3D
var player: Node3D
var camera: Camera3D
var hud
var audio_manager: AzurelineAudio
var traffic: Array[Dictionary] = []
var selected_paint := Color(0.93, 0.95, 0.96)
var driving_mode := MODE_AUTOMATIC
var manual_gear := 1
var traffic_enabled := true
var plate_visible := true
var cruise_enabled := false
var cruise_target_kmh := CRUISE_DEFAULT_KMH
var showroom_view_index := 0
var controls := {"left": false, "right": false, "throttle": false, "brake": false}

var speed_kmh: float = 0.0
var progress_m: float = 0.0
var total_distance_m: float = 0.0
var elapsed_seconds: float = 0.0
var lateral_offset: float = 0.0
var camera_mode: int = 0
var game_active: bool = false
var paused: bool = false
var total_points: int = 0
var line_chain_points: int = 0
var line_multiplier: float = 1.0
var corner_angle: float = 0.0
var clean_line_active: bool = false
var line_release_timer: float = 0.0
var _last_checkpoint: int = -1
var _collision_cooldown: float = 0.0
var _last_gear: int = 1
var _current_steer: float = 0.0

func _process(delta: float) -> void:
	if not game_active and not paused and showroom and showroom.visible and player:
		player.rotate_y(delta * 0.11)

func _ready() -> void:
	Engine.max_fps = 60
	_setup_input_actions()
	_setup_environment()
	road = RoadWorldScript.new()
	road.name = "Coastal_World"
	add_child(road)
	road.build()
	_create_player()
	_create_showroom()
	_create_traffic()
	_create_camera()
	_create_audio()
	hud = HudScript.new()
	add_child(hud)
	hud.start_requested.connect(_start_drive)
	hud.control_changed.connect(_on_control_changed)
	hud.pause_requested.connect(_toggle_pause)
	hud.camera_requested.connect(_toggle_camera)
	hud.restart_requested.connect(_restart_route)
	hud.paint_requested.connect(_set_paint)
	hud.sound_requested.connect(_set_sound)
	hud.mode_requested.connect(_set_driving_mode)
	hud.traffic_requested.connect(_set_traffic_enabled)
	hud.plate_requested.connect(_set_plate_visible)
	hud.gear_shift_requested.connect(_shift_gear)
	hud.showroom_view_requested.connect(_cycle_showroom_view)
	_position_player_in_showroom()
	_update_showroom_camera()

func _setup_input_actions() -> void:
	_add_key_action("drive_accelerate", KEY_W)
	_add_key_action("drive_accelerate", KEY_UP)
	_add_key_action("drive_brake", KEY_S)
	_add_key_action("drive_brake", KEY_DOWN)
	_add_key_action("drive_left", KEY_A)
	_add_key_action("drive_left", KEY_LEFT)
	_add_key_action("drive_right", KEY_D)
	_add_key_action("drive_right", KEY_RIGHT)
	_add_key_action("drive_gear_up", KEY_E)
	_add_key_action("drive_gear_down", KEY_Q)
	_add_key_action("drive_pause", KEY_ESCAPE)

func _add_key_action(action_name: String, key_code: int) -> void:
	if not InputMap.has_action(action_name):
		InputMap.add_action(action_name)
	var event := InputEventKey.new()
	event.physical_keycode = key_code
	InputMap.action_add_event(action_name, event)

func _setup_environment() -> void:
	var world_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.055, 0.22, 0.39)
	sky_material.sky_horizon_color = Color(0.54, 0.73, 0.82)
	sky_material.ground_bottom_color = Color(0.035, 0.095, 0.12)
	sky_material.ground_horizon_color = Color(0.35, 0.50, 0.50)
	sky_material.sun_angle_max = 18.0
	sky_material.energy_multiplier = 0.98
	sky.sky_material = sky_material
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.78
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.04
	environment.glow_enabled = true
	environment.glow_intensity = 0.22
	environment.glow_strength = 0.58
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.50, 0.68, 0.72)
	environment.fog_density = 0.00058
	environment.fog_sky_affect = 0.34
	world_environment.environment = environment
	add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.name = "Late_Afternoon_Sun"
	sun.rotation_degrees = Vector3(-43.0, -32.0, 0.0)
	sun.light_color = Color(1.0, 0.86, 0.72)
	sun.light_energy = 1.32
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 155.0
	sun.shadow_bias = 0.06
	add_child(sun)

	var fill := DirectionalLight3D.new()
	fill.name = "Ocean_Sky_Fill"
	fill.rotation_degrees = Vector3(-18.0, 148.0, 0.0)
	fill.light_color = Color(0.39, 0.70, 0.83)
	fill.light_energy = 0.30
	fill.shadow_enabled = false
	add_child(fill)

func _create_player() -> void:
	var sample: Dictionary = road.get_sample(0.0)
	player = CarFactoryScript.create_car(selected_paint, "AZURELINE_911_GT3_RS")
	add_child(player)
	player.global_transform = Transform3D(Basis.looking_at(sample["tangent"], Vector3.UP), sample["position"] + Vector3.UP * PLAYER_GROUND_OFFSET)

func _create_showroom() -> void:
	showroom = ShowroomScript.new()
	showroom.name = "AZURELINE_Premium_Showroom"
	add_child(showroom)
	showroom.build()

func _position_player_in_showroom() -> void:
	if player:
		player.global_transform = Transform3D(Basis.IDENTITY, Vector3(0.0, 10.18, 0.0))

func _update_showroom_camera() -> void:
	if not camera:
		return
	var views := [
		Vector3(7.4, 13.7, 10.4),
		Vector3(10.8, 12.5, 0.4),
		Vector3(-7.4, 13.1, 9.2)
	]
	camera.global_position = views[showroom_view_index]
	camera.fov = 43.0
	camera.look_at(Vector3(0.0, 10.95, 0.0), Vector3.UP)

func _cycle_showroom_view() -> void:
	if game_active:
		_toggle_camera()
		return
	showroom_view_index = (showroom_view_index + 1) % 3
	_update_showroom_camera()

func _create_traffic() -> void:
	var paint_colors: Array[Color] = [
		Color(0.78, 0.20, 0.12), Color(0.70, 0.76, 0.78), Color(0.86, 0.62, 0.18),
		Color(0.10, 0.35, 0.24), Color(0.20, 0.24, 0.32), Color(0.70, 0.73, 0.68)
	]
	for i in range(6):
		var car := CarFactoryScript.create_traffic_car(paint_colors[i], "COAST_TRAFFIC_%02d" % (i + 1))
		car.scale = Vector3.ONE * 0.94
		car.visible = false
		add_child(car)
		var lane := -4.4 if i % 2 == 0 else 4.4
		var record := {"car": car, "progress": 190.0 + float(i) * 520.0, "speed": 34.0 + float((i * 7) % 21), "lane": lane}
		traffic.append(record)
		_place_traffic_car(record)

func _create_camera() -> void:
	camera = Camera3D.new()
	camera.name = "GT3_RS_Chase_Camera"
	camera.current = true
	camera.fov = 62.0
	camera.near = 0.10
	camera.far = 1800.0
	add_child(camera)

func _create_audio() -> void:
	audio_manager = AudioScript.new()
	audio_manager.name = "Azureline_Audio"
	add_child(audio_manager)

func _start_drive() -> void:
	game_active = true
	paused = false
	elapsed_seconds = 0.0
	_collision_cooldown = 0.0
	if showroom:
		showroom.visible = false
	for record in traffic:
		var traffic_car: Node3D = record["car"]
		traffic_car.visible = traffic_enabled
	_update_vehicle_pose(0.0)
	_update_camera(1.0)
	if audio_manager:
		audio_manager.set_drive_state(speed_kmh, 0.12, false, 0.0, false, true, false)
		audio_manager.notify_engine_start()

func _on_control_changed(action: String, pressed: bool) -> void:
	if controls.has(action):
		controls[action] = pressed

func _toggle_pause() -> void:
	if not game_active:
		return
	paused = not paused
	hud.set_paused(paused)
	if paused:
		for key in controls.keys():
			controls[key] = false
	if audio_manager:
		audio_manager.set_drive_state(speed_kmh, 0.10, false, 0.0, false, game_active, paused)

func _toggle_camera() -> void:
	camera_mode = 1 - camera_mode
	camera.name = "Hood_Camera" if camera_mode == 1 else "GT3_RS_Chase_Camera"

func _set_sound(enabled: bool) -> void:
	if audio_manager:
		audio_manager.set_sound_enabled(enabled)

func _set_paint(color: Color) -> void:
	selected_paint = color
	if player:
		var old_transform := player.global_transform
		player.queue_free()
		player = CarFactoryScript.create_car(selected_paint, "AZURELINE_911_GT3_RS")
		add_child(player)
		player.global_transform = old_transform
		CarFactoryScript.set_license_plate_visible(player, plate_visible)

func _set_driving_mode(mode: String) -> void:
	if mode not in [MODE_AUTOMATIC, MODE_MANUAL, MODE_CRUISE]:
		return
	driving_mode = mode
	manual_gear = _gear_for_speed(speed_kmh)
	cruise_enabled = mode == MODE_CRUISE
	cruise_target_kmh = clampf(maxf(speed_kmh, CRUISE_DEFAULT_KMH), 45.0, MAX_SPEED)

func _set_traffic_enabled(enabled: bool) -> void:
	traffic_enabled = enabled
	for record in traffic:
		var traffic_car: Node3D = record["car"]
		traffic_car.visible = enabled and game_active

func _set_plate_visible(enabled: bool) -> void:
	plate_visible = enabled
	if player:
		CarFactoryScript.set_license_plate_visible(player, enabled)

func _shift_gear(direction: int) -> void:
	if driving_mode != MODE_MANUAL or not game_active or paused:
		return
	var next_gear := clampi(manual_gear + direction, 1, 6)
	if next_gear != manual_gear:
		manual_gear = next_gear

func _restart_route() -> void:
	speed_kmh = 0.0
	progress_m = 0.0
	total_distance_m = 0.0
	elapsed_seconds = 0.0
	lateral_offset = 0.0
	total_points = 0
	line_chain_points = 0
	line_multiplier = 1.0
	corner_angle = 0.0
	clean_line_active = false
	line_release_timer = 0.0
	_last_checkpoint = -1
	_last_gear = 1
	manual_gear = 1
	cruise_enabled = driving_mode == MODE_CRUISE
	cruise_target_kmh = CRUISE_DEFAULT_KMH
	paused = false
	game_active = true
	_current_steer = 0.0
	for key in controls.keys():
		controls[key] = false
	for i in range(traffic.size()):
		traffic[i]["progress"] = 190.0 + float(i) * 520.0
		_place_traffic_car(traffic[i])
	if audio_manager:
		audio_manager.notify_engine_start()
		audio_manager.set_drive_state(0.0, 0.12, false, 0.0, false, true, false)
	hud.set_paused(false)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("drive_pause") and game_active:
		_toggle_pause()
	if event.is_action_pressed("drive_gear_up"):
		_shift_gear(1)
	if event.is_action_pressed("drive_gear_down"):
		_shift_gear(-1)

func _physics_process(delta: float) -> void:
	if not game_active or paused:
		return
	elapsed_seconds += delta
	_collision_cooldown = maxf(0.0, _collision_cooldown - delta)
	var throttle := bool(controls["throttle"]) or Input.is_action_pressed("drive_accelerate")
	var brake := bool(controls["brake"]) or Input.is_action_pressed("drive_brake")
	if driving_mode == MODE_CRUISE and cruise_enabled:
		if brake:
			cruise_enabled = false
			speed_kmh = move_toward(speed_kmh, 0.0, BRAKE_POWER * delta)
		elif throttle:
			cruise_target_kmh = minf(MAX_SPEED, cruise_target_kmh + 7.5 * delta)
			speed_kmh = move_toward(speed_kmh, cruise_target_kmh, ACCELERATION * 0.72 * delta)
		else:
			speed_kmh = move_toward(speed_kmh, cruise_target_kmh, ACCELERATION * 0.62 * delta)
	elif throttle:
		speed_kmh = move_toward(speed_kmh, MAX_SPEED, ACCELERATION * delta)
	elif brake:
		speed_kmh = move_toward(speed_kmh, 0.0, BRAKE_POWER * delta)
	else:
		speed_kmh = move_toward(speed_kmh, 0.0, 5.8 * delta)

	var steer := 0.0
	if bool(controls["right"]):
		steer += 1.0
	if bool(controls["left"]):
		steer -= 1.0
	steer += Input.get_axis("drive_left", "drive_right")
	steer = clampf(steer, -1.0, 1.0)
	_current_steer = steer
	if absf(steer) > 0.01:
		var steer_rate := lerpf(4.4, 7.3, clampf(speed_kmh / MAX_SPEED, 0.0, 1.0))
		var speed_factor := clampf(speed_kmh / 55.0, 0.0, 1.0)
		lateral_offset += steer * steer_rate * speed_factor * delta
	else:
		var centering_rate := 1.25 if driving_mode == MODE_CRUISE else 0.34
		lateral_offset = move_toward(lateral_offset, 0.0, centering_rate * delta)
	lateral_offset = clampf(lateral_offset, -11.2, 11.2)

	var offroad := absf(lateral_offset) > ROAD_EDGE
	if offroad:
		speed_kmh = move_toward(speed_kmh, minf(speed_kmh, 46.0), 18.0 * delta)
	progress_m = fposmod(progress_m + speed_kmh / 3.6 * delta, road.track_length)
	total_distance_m += speed_kmh / 3.6 * delta
	_update_precision_line(steer, delta)
	_update_vehicle_pose(steer, brake)
	_update_traffic(delta)
	_update_camera(delta)
	var gear := _gear_for_speed(speed_kmh)
	if driving_mode == MODE_MANUAL:
		var manual_speed_limits := [18.0, 33.0, 48.0, 63.0, 78.0, MAX_SPEED]
		speed_kmh = minf(speed_kmh, float(manual_speed_limits[manual_gear - 1]))
		gear = manual_gear
	if gear != _last_gear:
		if audio_manager:
			audio_manager.notify_gear_shift()
		_last_gear = gear
	var rpm := _rpm_for_speed(speed_kmh, gear, throttle)
	if audio_manager:
		audio_manager.set_drive_state(speed_kmh, rpm, throttle, steer, offroad, game_active, paused)
	hud.update_drive(speed_kmh, rpm, gear, total_distance_m / 1000.0, elapsed_seconds, progress_m / road.track_length, offroad, total_points, line_chain_points, line_multiplier, corner_angle, clean_line_active, driving_mode, cruise_enabled)
	var checkpoint := int(total_distance_m / 500.0)
	if checkpoint > _last_checkpoint:
		_last_checkpoint = checkpoint
		if checkpoint > 0:
			hud.set_checkpoint("CHECKPOINT %02d  •  %.1f KM COMPLETED" % [checkpoint, total_distance_m / 1000.0])

func _update_precision_line(steer: float, delta: float) -> void:
	# Reward calm, controlled line-holding on the fictional closed circuit.
	# The score is deliberately not tied to slides, stunts, or loss of traction.
	var smooth_line := speed_kmh > 24.0 and absf(steer) < 0.56 and absf(lateral_offset) < 5.5
	if smooth_line:
		if not clean_line_active:
			line_chain_points = 0
			line_multiplier = 1.0
		clean_line_active = true
		line_release_timer = 1.1
		corner_angle = clampf(absf(steer) * 28.0, 0.0, 28.0)
		var points_this_frame := int(delta * (18.0 + (1.0 - absf(steer)) * 10.0) * line_multiplier)
		line_chain_points += points_this_frame
		total_points += points_this_frame
		line_multiplier = clampf(line_multiplier + delta * 0.025, 1.0, 3.0)
	else:
		line_release_timer = maxf(0.0, line_release_timer - delta)
		if line_release_timer <= 0.0:
			clean_line_active = false
			corner_angle = move_toward(corner_angle, 0.0, 50.0 * delta)
			line_multiplier = move_toward(line_multiplier, 1.0, 0.45 * delta)

func _rpm_for_speed(speed: float, gear: int, throttle: bool) -> float:
	var gear_limits := [15.0, 30.0, 45.0, 60.0, 75.0, 90.0]
	var limit := float(gear_limits[clampi(gear - 1, 0, gear_limits.size() - 1)])
	var lower := 0.0 if gear == 1 else float(gear_limits[gear - 2])
	var progress := clampf((speed - lower) / maxf(1.0, limit - lower), 0.0, 1.0)
	return clampf(0.12 + progress * 0.78 + (0.10 if throttle else 0.0), 0.08, 1.0)

func _update_vehicle_pose(steer: float, braking: bool = false) -> void:
	var sample: Dictionary = road.get_sample(progress_m)
	var tangent: Vector3 = sample["tangent"]
	var side: Vector3 = sample["side"]
	var position: Vector3 = sample["position"] + side * lateral_offset + Vector3.UP * PLAYER_GROUND_OFFSET
	var basis := Basis.looking_at(tangent, Vector3.UP)
	player.global_transform = Transform3D(basis, position)
	if absf(steer) > 0.01:
		player.rotate_object_local(Vector3.FORWARD, -steer * 0.032)
	CarFactoryScript.set_wheel_steer(player, steer)
	CarFactoryScript.set_brake_lights(player, braking)
	CarFactoryScript.set_wheel_spin(player, speed_kmh / 3.6 * get_physics_process_delta_time() / 0.43)
	for record in traffic:
		CarFactoryScript.set_wheel_spin(record["car"], float(record["speed"]) / 3.6 * get_physics_process_delta_time() / 0.43)

func _update_traffic(delta: float) -> void:
	if not traffic_enabled:
		return
	for record in traffic:
		record["progress"] = fposmod(float(record["progress"]) + float(record["speed"]) / 3.6 * delta, road.track_length)
		_place_traffic_car(record)
		var a: Vector3 = player.global_position
		var b: Vector3 = (record["car"] as Node3D).global_position
		if a.distance_to(b) < 4.7 and _collision_cooldown <= 0.0:
			speed_kmh = maxf(28.0, speed_kmh - 18.0)
			_collision_cooldown = 1.2

func _place_traffic_car(record: Dictionary) -> void:
	var sample: Dictionary = road.get_sample(float(record["progress"]))
	var car: Node3D = record["car"]
	var pos: Vector3 = sample["position"] + sample["side"] * float(record["lane"]) + Vector3.UP * 0.12
	car.global_transform = Transform3D(Basis.looking_at(sample["tangent"], Vector3.UP), pos)

func _update_camera(delta: float) -> void:
	if not camera or not player:
		return
	var forward: Vector3 = player.global_transform.basis * Vector3.FORWARD
	var desired_position: Vector3
	var target: Vector3
	if camera_mode == 1:
		desired_position = player.global_transform * Vector3(0.0, 1.42, -0.72)
		target = player.global_position + forward * 105.0 + Vector3.UP * 1.5
		camera.fov = 78.0
	else:
		desired_position = player.global_transform * Vector3(0.0, 3.55, 8.8)
		target = player.global_position + forward * 12.5 + Vector3.UP * 1.05
		camera.fov = lerpf(camera.fov, 66.0 + speed_kmh * 0.014, clampf(delta * 2.0, 0.0, 1.0))
	var blend := clampf(delta * (7.5 if game_active else 2.5), 0.0, 1.0)
	camera.global_position = camera.global_position.lerp(desired_position, blend)
	camera.look_at(target, Vector3.UP)

func _gear_for_speed(speed: float) -> int:
	if speed < 15.0:
		return 1
	if speed < 30.0:
		return 2
	if speed < 45.0:
		return 3
	if speed < 60.0:
		return 4
	if speed < 75.0:
		return 5
	return 6
