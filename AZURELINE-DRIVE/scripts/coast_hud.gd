extends CanvasLayer
class_name CoastHUD

signal start_requested
signal control_changed(action: String, pressed: bool)
signal pause_requested
signal camera_requested
signal restart_requested
signal paint_requested(paint: Color)
signal sound_requested(enabled: bool)
signal mode_requested(mode: String)
signal traffic_requested(enabled: bool)
signal plate_requested(enabled: bool)
signal gear_shift_requested(direction: int)
signal showroom_view_requested

const GaugeScript = preload("res://scripts/speed_gauge.gd")
const MiniMapScript = preload("res://scripts/mini_map.gd")

var root: Control
var drive_layer: Control
var controls_layer: ColorRect
var gear_up_button: Button
var gear_down_button: Button
var drive_mode_label: Label
var menu_layer: ColorRect
var pause_layer: ColorRect
var speed_gauge: SpeedGauge
var timer_label: Label
var distance_label: Label
var checkpoint_label: Label
var mini_map: Control
var status_label: Label
var points_label: Label
var highscore_label: Label
var line_score_label: Label
var line_multiplier_label: Label
var corner_angle_label: Label
var line_quality_label: Label
var line_bar: ColorRect
var selected_paint := Color(0.93, 0.95, 0.96)
var sound_enabled := true
var _menu_title: Label

func _ready() -> void:
	_build_ui()

func _build_ui() -> void:
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(root)
	_build_drive_hud()
	_build_menu()
	_build_pause()
	_build_controls()

func _build_drive_hud() -> void:
	drive_layer = Control.new()
	drive_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(drive_layer)

	# Top-left challenge / score stack (visual placement follows the reference image).
	var challenge := _panel(drive_layer, Vector2(16, 14), Vector2(312, 162), Color(0.025, 0.035, 0.055, 0.78))
	highscore_label = _label(challenge, "▏  NO RECORD YET — BUILD YOUR BEST RUN", Vector2(12, 8), 13, Color(0.97, 0.96, 0.94))
	highscore_label.size = Vector2(294, 30)
	for i in range(3):
		var row := _panel(challenge, Vector2(8, 42 + i * 36), Vector2(296, 32), Color(0.09, 0.12, 0.17, 0.78))
		var row_label := _label(row, "□  SCORE %d POINTS" % [6500 + i * 3000], Vector2(11, 5), 12, Color(0.91, 0.94, 0.96))
		row_label.size = Vector2(278, 24)
	points_label = _label(drive_layer, "PTS  :  000000", Vector2(24, 184), 30, Color(0.96, 0.98, 0.99))
	points_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.8))
	points_label.add_theme_constant_override("shadow_offset_x", 2)
	points_label.add_theme_constant_override("shadow_offset_y", 2)

	# Top-centre precision-line meter.
	var line_panel := _panel(drive_layer, Vector2.ZERO, Vector2.ZERO, Color(0.015, 0.035, 0.055, 0.34))
	line_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	line_panel.offset_left = -268
	line_panel.offset_top = 14
	line_panel.offset_right = 268
	line_panel.offset_bottom = 151
	line_score_label = _label(line_panel, "000", Vector2(0, 1), 42, Color(0.97, 0.98, 0.99))
	line_score_label.size = Vector2(430, 42)
	line_score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line_multiplier_label = _label(line_panel, "×1.0", Vector2(400, 10), 23, Color(0.88, 0.93, 0.37))
	line_bar = ColorRect.new()
	line_bar.position = Vector2(34, 54)
	line_bar.size = Vector2(468, 5)
	line_bar.color = Color(1.0, 0.39, 0.06)
	line_panel.add_child(line_bar)
	var degree_marks := _label(line_panel, "110°             60°             20°             0°             20°             60°             110°", Vector2(8, 82), 12, Color(0.75, 0.83, 0.86))
	degree_marks.size = Vector2(520, 18)
	degree_marks.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	corner_angle_label = _label(line_panel, "0°", Vector2(0, 65), 14, Color(0.97, 0.98, 0.99))
	corner_angle_label.size = Vector2(536, 18)
	corner_angle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line_quality_label = _label(line_panel, "HOLD A CLEAN LINE", Vector2(0, 106), 22, Color(0.90, 0.93, 0.95))
	line_quality_label.size = Vector2(536, 30)
	line_quality_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# Top-right driving options.
	var actions := HBoxContainer.new()
	actions.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	actions.offset_left = -358
	actions.offset_top = 16
	actions.offset_right = -16
	actions.offset_bottom = 78
	actions.add_theme_constant_override("separation", 8)
	drive_layer.add_child(actions)
	var cam := _make_button("CAM  ◉", Vector2(104, 60), Color(0.025, 0.12, 0.17, 0.82))
	cam.pressed.connect(func(): camera_requested.emit())
	actions.add_child(cam)
	var sound := _make_button("SOUND  ON", Vector2(112, 60), Color(0.025, 0.12, 0.17, 0.82))
	sound.pressed.connect(func():
		sound_enabled = not sound_enabled
		sound.text = "SOUND  ON" if sound_enabled else "SOUND  OFF"
		sound_requested.emit(sound_enabled)
	)
	actions.add_child(sound)
	var pause := _make_button("Ⅱ  PAUSE", Vector2(108, 60), Color(0.025, 0.12, 0.17, 0.82))
	pause.pressed.connect(func(): pause_requested.emit())
	actions.add_child(pause)

	# Route map, anchored to the lower-left corner.
	var map_panel := _panel(drive_layer, Vector2.ZERO, Vector2.ZERO, Color(0.012, 0.028, 0.04, 0.54))
	map_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	map_panel.offset_left = 18
	map_panel.offset_top = -218
	map_panel.offset_right = 198
	map_panel.offset_bottom = -18
	mini_map = MiniMapScript.new()
	mini_map.position = Vector2(8, 8)
	mini_map.size = Vector2(164, 164)
	map_panel.add_child(mini_map)
	var map_caption := _label(map_panel, "COASTAL LOOP  /  ROUTE 01", Vector2(10, 176), 9, Color(0.87, 0.93, 0.96))
	map_caption.size = Vector2(160, 15)

	# Session telemetry sits above the map, leaving the lower silhouette readable.
	var telemetry := _panel(drive_layer, Vector2(22, 258), Vector2(182, 64), Color(0.012, 0.028, 0.04, 0.52))
	timer_label = _label(telemetry, "00:00.0", Vector2(11, 7), 20, Color(0.96, 0.98, 0.99))
	distance_label = _label(telemetry, "0.00 KM", Vector2(12, 36), 11, Color(0.52, 0.80, 0.88))
	checkpoint_label = _label(drive_layer, "AZURE COAST  •  CLOSED CIRCUIT", Vector2.ZERO, 13, Color(0.96, 0.98, 0.99))
	checkpoint_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	checkpoint_label.offset_left = -205
	checkpoint_label.offset_top = 165
	checkpoint_label.offset_right = 205
	checkpoint_label.offset_bottom = 188
	checkpoint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	# Large instrument cluster at lower-right.
	var gauge_panel := _panel(drive_layer, Vector2.ZERO, Vector2.ZERO, Color(0.01, 0.02, 0.03, 0.32))
	gauge_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	gauge_panel.offset_left = -282
	gauge_panel.offset_top = -282
	gauge_panel.offset_right = -14
	gauge_panel.offset_bottom = -14
	speed_gauge = GaugeScript.new()
	speed_gauge.position = Vector2(6, 6)
	speed_gauge.size = Vector2(256, 256)
	gauge_panel.add_child(speed_gauge)

	# Touch controls are grouped along the lower edge, outside the map and gauge.
	_make_touch_button(drive_layer, "◀", Vector2(218, -144), Vector2(108, 112), "left", Color(0.02, 0.07, 0.10, 0.62), Control.PRESET_BOTTOM_LEFT)
	_make_touch_button(drive_layer, "▶", Vector2(336, -144), Vector2(108, 112), "right", Color(0.02, 0.07, 0.10, 0.62), Control.PRESET_BOTTOM_LEFT)
	_make_touch_button(drive_layer, "BRAKE", Vector2(-528, -128), Vector2(112, 100), "brake", Color(0.28, 0.045, 0.045, 0.78), Control.PRESET_BOTTOM_RIGHT)
	_make_touch_button(drive_layer, "THROTTLE", Vector2(-404, -136), Vector2(120, 108), "throttle", Color(0.025, 0.30, 0.36, 0.82), Control.PRESET_BOTTOM_RIGHT)
	gear_down_button = _make_button("−", Vector2(62, 52), Color(0.045, 0.10, 0.13, 0.88))
	gear_down_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	gear_down_button.offset_left = -432
	gear_down_button.offset_top = -342
	gear_down_button.offset_right = -370
	gear_down_button.offset_bottom = -290
	gear_down_button.add_theme_font_size_override("font_size", 22)
	gear_down_button.visible = false
	gear_down_button.pressed.connect(func(): gear_shift_requested.emit(-1))
	drive_layer.add_child(gear_down_button)
	gear_up_button = _make_button("+", Vector2(62, 52), Color(0.035, 0.22, 0.28, 0.92))
	gear_up_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	gear_up_button.offset_left = -362
	gear_up_button.offset_top = -342
	gear_up_button.offset_right = -300
	gear_up_button.offset_bottom = -290
	gear_up_button.add_theme_font_size_override("font_size", 22)
	gear_up_button.visible = false
	gear_up_button.pressed.connect(func(): gear_shift_requested.emit(1))
	drive_layer.add_child(gear_up_button)
	drive_mode_label = _label(drive_layer, "DRIVE MODE  /  AUTOMATIC", Vector2(22, 226), 11, Color(0.60, 0.84, 0.90))
	drive_mode_label.size = Vector2(250, 22)

	status_label = _label(drive_layer, "FOLLOW THE COAST  •  ENJOY THE DRIVE", Vector2.ZERO, 11, Color(0.78, 0.88, 0.92))
	status_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	status_label.offset_left = -195
	status_label.offset_top = -41
	status_label.offset_right = 195
	status_label.offset_bottom = -21
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _build_menu() -> void:
	menu_layer = ColorRect.new()
	menu_layer.color = Color(0.005, 0.016, 0.026, 0.78)
	menu_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(menu_layer)
	var panel := _panel(menu_layer, Vector2.ZERO, Vector2.ZERO, Color(0.012, 0.045, 0.066, 0.96))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -340
	panel.offset_top = -325
	panel.offset_right = 340
	panel.offset_bottom = 325
	var title := _label(panel, "AZURELINE DRIVE", Vector2(0, 22), 42, Color(0.91, 0.97, 1.0))
	title.size = Vector2(680, 54)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sub := _label(panel, "911 GT3 RS INSPIRED  /  COASTAL LOOP", Vector2(0, 77), 15, Color(0.35, 0.82, 0.92))
	sub.size = Vector2(680, 24)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var strap := _label(panel, "A PREMIUM DRIVE THROUGH THE AZURE COAST", Vector2(0, 106), 10, Color(0.64, 0.78, 0.83))
	strap.size = Vector2(680, 20)
	strap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var divider := ColorRect.new()
	divider.color = Color(0.20, 0.59, 0.69, 0.6)
	divider.position = Vector2(82, 137)
	divider.size = Vector2(516, 1)
	panel.add_child(divider)

	var select_label := _label(panel, "PAINT FINISH", Vector2(0, 154), 12, Color(0.68, 0.85, 0.90))
	select_label.size = Vector2(680, 20)
	select_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var paints := HBoxContainer.new()
	paints.position = Vector2(190, 180)
	paints.size = Vector2(300, 52)
	paints.alignment = BoxContainer.ALIGNMENT_CENTER
	paints.add_theme_constant_override("separation", 12)
	panel.add_child(paints)
	_add_paint_chip(paints, Color(0.93, 0.95, 0.96), "WHITE")
	_add_paint_chip(paints, Color(0.73, 0.035, 0.055), "RACING RED")
	_add_paint_chip(paints, Color(0.55, 0.60, 0.64), "SILVER")

	var mode_label := _label(panel, "DRIVING MODE", Vector2(0, 244), 12, Color(0.68, 0.85, 0.90))
	mode_label.size = Vector2(680, 20)
	mode_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var mode_select := OptionButton.new()
	mode_select.position = Vector2(145, 269)
	mode_select.size = Vector2(390, 46)
	mode_select.add_item("Automatic gears")
	mode_select.add_item("Manual PDK  /  Paddle shift")
	mode_select.add_item("Lane assist cruise")
	mode_select.add_theme_font_size_override("font_size", 14)
	mode_select.add_theme_color_override("font_color", Color(0.93, 0.98, 1.0))
	mode_select.add_theme_stylebox_override("normal", _style(Color(0.045, 0.095, 0.12, 1.0), 10))
	mode_select.add_theme_stylebox_override("hover", _style(Color(0.07, 0.15, 0.18, 1.0), 10))
	mode_select.item_selected.connect(func(index: int):
		var modes := ["automatic", "manual", "cruise"]
		mode_requested.emit(modes[index])
	)
	panel.add_child(mode_select)

	var traffic_check := CheckButton.new()
	traffic_check.text = "TRAFFIC"
	traffic_check.button_pressed = true
	traffic_check.position = Vector2(185, 324)
	traffic_check.size = Vector2(145, 38)
	traffic_check.add_theme_font_size_override("font_size", 12)
	traffic_check.add_theme_color_override("font_color", Color(0.88, 0.95, 0.97))
	traffic_check.toggled.connect(func(enabled: bool): traffic_requested.emit(enabled))
	panel.add_child(traffic_check)
	var plate_check := CheckButton.new()
	plate_check.text = "LICENSE PLATE"
	plate_check.button_pressed = true
	plate_check.position = Vector2(365, 324)
	plate_check.size = Vector2(170, 38)
	plate_check.add_theme_font_size_override("font_size", 12)
	plate_check.add_theme_color_override("font_color", Color(0.88, 0.95, 0.97))
	plate_check.toggled.connect(func(enabled: bool): plate_requested.emit(enabled))
	panel.add_child(plate_check)

	var view_button := _make_button("CENTER VIEW", Vector2(165, 45), Color(0.025, 0.14, 0.18, 0.94))
	view_button.position = Vector2(150, 376)
	view_button.size = Vector2(165, 45)
	view_button.pressed.connect(func(): showroom_view_requested.emit())
	panel.add_child(view_button)
	var controls_button := _make_button("CONTROLS", Vector2(165, 45), Color(0.025, 0.14, 0.18, 0.94))
	controls_button.position = Vector2(365, 376)
	controls_button.size = Vector2(165, 45)
	controls_button.pressed.connect(func(): controls_layer.visible = true)
	panel.add_child(controls_button)

	var start := _make_button("DRIVE THE COAST   ▶", Vector2(360, 68), Color(0.67, 0.13, 0.15, 1.0))
	start.position = Vector2(160, 445)
	start.size = Vector2(360, 68)
	start.add_theme_font_size_override("font_size", 18)
	start.pressed.connect(func():
		controls_layer.visible = false
		menu_layer.visible = false
		start_requested.emit()
	)
	panel.add_child(start)
	var foot := _label(panel, "LANDSCAPE  •  TOUCH / KEYBOARD  •  CHASE / HOOD CAMERA", Vector2(0, 535), 10, Color(0.48, 0.70, 0.76))
	foot.size = Vector2(680, 20)
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var version := _label(panel, "MOBILE DEVELOPMENT BUILD  0.4.0", Vector2(0, 590), 9, Color(0.35, 0.55, 0.61))
	version.size = Vector2(680, 18)
	version.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _build_pause() -> void:
	pause_layer = ColorRect.new()
	pause_layer.color = Color(0.004, 0.018, 0.03, 0.75)
	pause_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_layer.visible = false
	root.add_child(pause_layer)
	var panel := _panel(pause_layer, Vector2.ZERO, Vector2.ZERO, Color(0.012, 0.06, 0.083, 0.97))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -180
	panel.offset_top = -180
	panel.offset_right = 180
	panel.offset_bottom = 180
	var title := _label(panel, "PAUSED", Vector2(0, 36), 34, Color(0.90, 0.97, 1.0))
	title.size = Vector2(360, 48)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var resume := _make_button("CONTINUE DRIVE", Vector2(270, 55), Color(0.04, 0.42, 0.54, 1.0))
	resume.position = Vector2(45, 112)
	resume.size = Vector2(270, 55)
	resume.pressed.connect(func():
		pause_layer.visible = false
		pause_requested.emit()
	)
	panel.add_child(resume)
	var restart := _make_button("RESTART ROUTE", Vector2(270, 48), Color(0.11, 0.20, 0.25, 1.0))
	restart.position = Vector2(45, 184)
	restart.size = Vector2(270, 48)
	restart.pressed.connect(func():
		pause_layer.visible = false
		restart_requested.emit()
	)
	panel.add_child(restart)
	var hint := _label(panel, "TAP CONTINUE WHEN READY", Vector2(0, 282), 9, Color(0.43, 0.68, 0.75))
	hint.size = Vector2(360, 20)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _build_controls() -> void:
	controls_layer = ColorRect.new()
	controls_layer.color = Color(0.003, 0.012, 0.02, 0.88)
	controls_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	controls_layer.visible = false
	root.add_child(controls_layer)
	var panel := _panel(controls_layer, Vector2.ZERO, Vector2.ZERO, Color(0.012, 0.055, 0.075, 0.98))
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -270
	panel.offset_top = -220
	panel.offset_right = 270
	panel.offset_bottom = 220
	var title := _label(panel, "DRIVING CONTROLS", Vector2(0, 26), 27, Color(0.92, 0.98, 1.0))
	title.size = Vector2(540, 42)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var lines := [
		"STEERING     A / D  or  ← / →   •   TOUCH LEFT / RIGHT",
		"THROTTLE     W  or  ↑   •   HOLD THROTTLE",
		"BRAKE        S  or  ↓   •   HOLD BRAKE",
		"MANUAL PDK   Q / E   •   − / + ON-SCREEN SHIFTERS",
		"CAMERA       SWITCH BETWEEN CHASE AND HOOD VIEWS",
		"PAUSE        ESC  or  PAUSE BUTTON"
	]
	for i in range(lines.size()):
		var line := _label(panel, lines[i], Vector2(28, 92 + i * 35), 12, Color(0.75, 0.88, 0.92))
		line.size = Vector2(484, 25)
	var close := _make_button("BACK TO GARAGE", Vector2(220, 48), Color(0.035, 0.36, 0.44, 1.0))
	close.position = Vector2(160, 350)
	close.size = Vector2(220, 48)
	close.pressed.connect(func(): controls_layer.visible = false)
	panel.add_child(close)

func _add_paint_chip(parent: HBoxContainer, color: Color, name_text: String) -> void:
	var chip := Button.new()
	chip.custom_minimum_size = Vector2(88, 48)
	chip.text = name_text
	chip.add_theme_font_size_override("font_size", 9)
	chip.add_theme_color_override("font_color", Color(0.07, 0.10, 0.12) if color.get_luminance() > 0.56 else Color(0.97, 0.99, 1.0))
	var style := _style(color, 9)
	style.border_width_left = 2
	style.border_width_right = 2
	style.border_width_top = 2
	style.border_width_bottom = 2
	style.border_color = Color(0.75, 0.95, 1.0, 0.8)
	chip.add_theme_stylebox_override("normal", style)
	chip.add_theme_stylebox_override("hover", style)
	chip.add_theme_stylebox_override("pressed", style)
	chip.focus_mode = Control.FOCUS_NONE
	chip.pressed.connect(func():
		selected_paint = color
		paint_requested.emit(color)
	)
	parent.add_child(chip)

func _make_touch_button(parent: Control, text_value: String, offset: Vector2, button_size: Vector2, action: String, color: Color, anchor: int) -> Button:
	var button := _make_button(text_value, button_size, color)
	button.set_anchors_preset(anchor)
	button.offset_left = offset.x
	button.offset_top = offset.y
	button.offset_right = offset.x + button_size.x
	button.offset_bottom = offset.y + button_size.y
	button.add_theme_font_size_override("font_size", 22 if action in ["left", "right"] else 15)
	button.button_down.connect(func(): control_changed.emit(action, true))
	button.button_up.connect(func(): control_changed.emit(action, false))
	parent.add_child(button)
	return button

func _make_button(text_value: String, button_size: Vector2, color: Color) -> Button:
	var button := Button.new()
	button.text = text_value
	button.custom_minimum_size = button_size
	button.size = button_size
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 12)
	button.add_theme_color_override("font_color", Color(0.92, 0.98, 1.0))
	button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	button.add_theme_stylebox_override("normal", _style(color, 13))
	button.add_theme_stylebox_override("hover", _style(color.lightened(0.16), 13))
	button.add_theme_stylebox_override("pressed", _style(color.darkened(0.18), 13))
	return button

func _panel(parent: Control, pos: Vector2, panel_size: Vector2, color: Color) -> Panel:
	var panel := Panel.new()
	if panel_size.x > 0.0 or panel_size.y > 0.0:
		panel.position = pos
		panel.size = panel_size
	panel.add_theme_stylebox_override("panel", _style(color, 14))
	parent.add_child(panel)
	return panel

func _label(parent: Control, text_value: String, pos: Vector2, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.position = pos
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.02, 0.03, 0.65))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	parent.add_child(label)
	return label

func _style(color: Color, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	style.border_width_left = 1
	style.border_width_right = 1
	style.border_width_top = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.36, 0.74, 0.83, 0.28)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.18)
	style.shadow_size = 8
	return style

func set_paused(value: bool) -> void:
	pause_layer.visible = value

func update_drive(speed: float, rpm: float, gear: int, distance_km: float, elapsed: float, progress_ratio: float, offroad: bool, points: int, line_score: int, line_multiplier: float, corner_angle: float, clean_line: bool, driving_mode: String, cruise_active: bool) -> void:
	if speed_gauge:
		speed_gauge.set_reading(speed, rpm, gear)
	if drive_mode_label:
		var mode_text := "AUTOMATIC GEARS" if driving_mode == "automatic" else ("MANUAL PDK" if driving_mode == "manual" else "LANE ASSIST CRUISE")
		drive_mode_label.text = "DRIVE MODE  /  " + mode_text + ("  •  ACTIVE" if cruise_active else "")
	if gear_up_button:
		gear_up_button.visible = driving_mode == "manual"
	if gear_down_button:
		gear_down_button.visible = driving_mode == "manual"
	if timer_label:
		timer_label.text = _time_string(elapsed)
	if distance_label:
		distance_label.text = "%.2f KM" % distance_km
	if mini_map:
		mini_map.set_progress(progress_ratio)
	if points_label:
		points_label.text = "PTS  :  %06d" % points
	if line_score_label:
		line_score_label.text = "%03d" % line_score
	if line_multiplier_label:
		line_multiplier_label.text = "×%.1f" % line_multiplier
	if corner_angle_label:
		corner_angle_label.text = "%.0f°" % corner_angle
	if line_quality_label:
		line_quality_label.text = "PERFECT LINE!" if clean_line and corner_angle < 15.0 else ("NICE CORNER" if clean_line else "HOLD A CLEAN LINE")
		line_quality_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.55) if clean_line else Color(0.90, 0.93, 0.95))
	if line_bar:
		line_bar.color = Color(0.28, 0.78, 0.87) if clean_line else Color(0.34, 0.56, 0.62, 0.75)
		line_bar.size.x = lerpf(60.0, 468.0, clampf(corner_angle / 28.0, 0.0, 1.0))
	if status_label:
		status_label.text = "OFF THE LINE  /  SLOW DOWN" if offroad else ("PRECISION LINE BONUS  •  KEEP IT SMOOTH" if clean_line else "FOLLOW THE CIRCUIT  •  ENJOY THE DRIVE")
		status_label.add_theme_color_override("font_color", Color(1.0, 0.67, 0.42) if offroad else Color(0.70, 0.89, 0.94))

func _time_string(seconds: float) -> String:
	var total := int(seconds)
	var minutes := int(total / 60)
	var secs := total % 60
	var tenths := int((seconds - float(total)) * 10.0)
	return "%02d:%02d.%d" % [minutes, secs, tenths]

func set_checkpoint(message: String) -> void:
	if checkpoint_label:
		checkpoint_label.text = message