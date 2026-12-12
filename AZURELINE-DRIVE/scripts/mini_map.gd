extends Control
class_name MiniMapDisplay

var progress_ratio: float = 0.0

func set_progress(value: float) -> void:
	progress_ratio = fposmod(value, 1.0)
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.44
	draw_circle(center, radius + 5.0, Color(0.01, 0.025, 0.035, 0.90))
	draw_circle(center, radius, Color(0.045, 0.075, 0.085, 0.78))
	# Subtle compass rings.
	draw_arc(center, radius * 0.77, 0.0, TAU, 72, Color(0.36, 0.55, 0.58, 0.25), 1.0, true)
	draw_arc(center, radius * 0.52, 0.0, TAU, 72, Color(0.36, 0.55, 0.58, 0.18), 1.0, true)
	var route := PackedVector2Array()
	for i in range(121):
		var angle := TAU * float(i) / 120.0
		var wobble := 1.0 + 0.055 * sin(angle * 5.0) + 0.025 * cos(angle * 9.0)
		route.append(center + Vector2(sin(angle) * radius * 0.76 * wobble, -cos(angle) * radius * 0.73 * wobble))
	draw_polyline(route, Color(0.10, 0.22, 0.26, 0.95), 8.0, true)
	draw_polyline(route, Color(0.60, 0.78, 0.78, 0.92), 2.4, true)
	# Progress highlight.
	var progress_points := PackedVector2Array()
	var point_count := maxi(2, int(120.0 * progress_ratio))
	for i in range(point_count + 1):
		var angle := TAU * float(i) / 120.0
		var wobble := 1.0 + 0.055 * sin(angle * 5.0) + 0.025 * cos(angle * 9.0)
		progress_points.append(center + Vector2(sin(angle) * radius * 0.76 * wobble, -cos(angle) * radius * 0.73 * wobble))
	if progress_points.size() > 1:
		draw_polyline(progress_points, Color(0.95, 0.49, 0.16), 3.0, true)
	var angle_now := TAU * progress_ratio
	var wobble_now := 1.0 + 0.055 * sin(angle_now * 5.0) + 0.025 * cos(angle_now * 9.0)
	var player_pos := center + Vector2(sin(angle_now) * radius * 0.76 * wobble_now, -cos(angle_now) * radius * 0.73 * wobble_now)
	var forward := Vector2(cos(angle_now), sin(angle_now))
	var side := Vector2(-forward.y, forward.x)
	var marker := PackedVector2Array([
		player_pos + forward * 10.0,
		player_pos - forward * 7.0 + side * 6.5,
		player_pos - forward * 7.0 - side * 6.5
	])
	draw_colored_polygon(marker, Color(0.98, 0.97, 0.88))
	draw_circle(player_pos, 13.0, Color(1.0, 0.58, 0.20, 0.20))
	var font := ThemeDB.fallback_font
	if font:
		draw_string(font, Vector2(center.x - 4.0, center.y - radius + 12.0), "N", HORIZONTAL_ALIGNMENT_CENTER, 14.0, 9, Color(0.90, 0.95, 0.96, 0.8))
