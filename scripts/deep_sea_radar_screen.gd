extends Control

const DISPLAY_RANGE := 240.0

var _direction := Vector2.UP
var _distance := DISPLAY_RANGE
var _abyss_unlocked := false
var _sweep_angle := 0.0

func set_target(direction: Vector2, distance: float, abyss_unlocked: bool, sweep_angle: float) -> void:
	_direction = direction.normalized() if not direction.is_zero_approx() else Vector2.UP
	_distance = maxf(distance, 0.0)
	_abyss_unlocked = abyss_unlocked
	_sweep_angle = sweep_angle
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.44
	var screen_color := Color(0.018, 0.06, 0.052, 0.98)
	var grid_color := Color(0.12, 0.42, 0.32, 0.72)
	draw_circle(center, radius, screen_color)
	draw_arc(center, radius, 0.0, TAU, 48, grid_color, 2.0, true)
	draw_arc(center, radius * 0.66, 0.0, TAU, 40, grid_color * Color(1.0, 1.0, 1.0, 0.7), 1.0, true)
	draw_arc(center, radius * 0.33, 0.0, TAU, 32, grid_color * Color(1.0, 1.0, 1.0, 0.7), 1.0, true)
	draw_line(Vector2(center.x - radius, center.y), Vector2(center.x + radius, center.y), grid_color, 1.0, true)
	draw_line(Vector2(center.x, center.y - radius), Vector2(center.x, center.y + radius), grid_color, 1.0, true)

	var sweep_direction := Vector2(cos(_sweep_angle), sin(_sweep_angle))
	draw_line(center, center + sweep_direction * radius, Color(0.18, 0.88, 0.61, 0.72), 2.0, true)

	var target_radius := radius * clampf(_distance / DISPLAY_RANGE, 0.035, 1.0)
	var marker_position := center + _direction * target_radius
	var marker_color := Color(1.0, 0.21, 0.14) if _abyss_unlocked else Color(0.5, 1.0, 0.66)
	draw_circle(marker_position, maxf(radius * 0.055, 3.0), marker_color)
	draw_arc(
		marker_position,
		maxf(radius * 0.095, 5.0),
		0.0,
		TAU,
		20,
		Color(marker_color.r, marker_color.g, marker_color.b, 0.6),
		1.0,
		true
	)
