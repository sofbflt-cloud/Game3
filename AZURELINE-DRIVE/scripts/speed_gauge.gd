extends Control
class_name SpeedGauge

var speed_value: float = 0.0
var max_speed: float = 110.0
var rpm_value: float = 0.0
var gear_value: int = 1

func set_speed(value: float) -> void:
	set_reading(value, rpm_value, gear_value)

func set_reading(value: float, rpm: float, gear: int) -> void:
	speed_value = clampf(value, 0.0, max_speed)
	rpm_value = clampf(rpm, 0.0, 1.0)
	gear_value = clampi(gear, 1, 6)
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.45
	draw_circle(center, radius + 12.0, Color(0.012, 0.020, 0.027, 0.90))
	draw_circle(center, radius + 4.0, Color(0.80, 0.85, 0.87, 0.96))
	draw_circle(center, radius - 2.0, Color(0.035, 0.045, 0.052, 0.99))
	var start_angle := deg_to_rad(135.0)
	var end_angle := deg_to_rad(405.0)
	var rpm_fraction := clampf(rpm_value, 0.0, 1.0)
	draw_arc(center, radius - 10.0, start_angle, end_angle, 100, Color(0.30, 0.36, 0.39), 5.0, true)
	draw_arc(center, radius - 10.0, start_angle, lerpf(start_angle, end_angle, rpm_fraction), 100, Color(0.92, 0.95, 0.96), 7.0, true)
	draw_arc(center, radius - 10.0, lerpf(start_angle, end_angle, 0.84), end_angle, 45, Color(0.72, 0.10, 0.11), 7.0, true)
	for i in range(33):
		var fraction := float(i) / 32.0
		var angle := lerpf(start_angle, end_angle, fraction)
		var major := i % 4 == 0
		var inner_radius := radius - 20.0
		var outer_radius := inner_radius + (16.0 if major else 8.0)
		var a := center + Vector2(cos(angle), sin(angle)) * inner_radius
		var b := center + Vector2(cos(angle), sin(angle)) * outer_radius
		draw_line(a, b, Color(0.93, 0.96, 0.97, 0.95) if major else Color(0.62, 0.70, 0.74, 0.72), 2.5 if major else 1.2, true)
		if major:
			var label_pos := center + Vector2(cos(angle), sin(angle)) * (radius - 43.0)
			var tick_font := ThemeDB.fallback_font
			if tick_font:
				draw_string(tick_font, label_pos + Vector2(-8.0, 4.0), str(int(round(fraction * 8.0))), HORIZONTAL_ALIGNMENT_CENTER, 16.0, 11, Color(0.78, 0.85, 0.88))
	var display_font := ThemeDB.fallback_font
	if display_font:
		draw_string(display_font, center + Vector2(-66.0, 13.0), "%03d" % int(round(speed_value)), HORIZONTAL_ALIGNMENT_CENTER, 132.0, 40, Color(0.98, 0.99, 1.0))
		draw_string(display_font, center + Vector2(-42.0, 37.0), "KM/H", HORIZONTAL_ALIGNMENT_CENTER, 84.0, 12, Color(0.76, 0.84, 0.87))
		draw_string(display_font, center + Vector2(-56.0, 64.0), "GEAR  %d" % gear_value, HORIZONTAL_ALIGNMENT_CENTER, 112.0, 12, Color(0.94, 0.70, 0.34))
		draw_string(display_font, center + Vector2(-62.0, 82.0), "x1000 RPM  %.1f" % (1.0 + rpm_fraction * 7.0), HORIZONTAL_ALIGNMENT_CENTER, 124.0, 10, Color(0.60, 0.76, 0.81))
	var needle_angle := lerpf(start_angle, end_angle, rpm_fraction)
	var needle_tip := center + Vector2(cos(needle_angle), sin(needle_angle)) * (radius - 57.0)
	draw_line(center, needle_tip, Color(0.93, 0.16, 0.13), 4.0, true)
	draw_circle(center, 8.0, Color(0.91, 0.94, 0.95))
	draw_circle(center, 3.7, Color(0.12, 0.15, 0.17))
	# Lower RPM accent arc.
	draw_arc(center, radius * 0.57, deg_to_rad(50.0), deg_to_rad(130.0), 36, Color(0.20, 0.27, 0.30), 4.0, true)
	draw_arc(center, radius * 0.57, deg_to_rad(50.0), lerpf(deg_to_rad(50.0), deg_to_rad(130.0), rpm_fraction), 36, Color(0.98, 0.54, 0.16), 4.0, true)
