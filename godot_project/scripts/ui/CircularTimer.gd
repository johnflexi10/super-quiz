class_name CircularTimer
extends Control

var max_time: float = 15.0
var time_left: float = 15.0
var _pulse: float = 0.0

func set_timer(left: float, total: float) -> void:
	max_time = maxf(total, 0.1)
	time_left = clampf(left, 0.0, max_time)
	queue_redraw()

func _process(delta: float) -> void:
	if visible and time_left <= 5.5 and time_left > 0.0:
		_pulse += delta * 7.5
		var s := 1.0 + sin(_pulse) * 0.045
		pivot_offset = size * 0.5
		scale = Vector2(s, s)
		queue_redraw()
	elif scale != Vector2.ONE:
		scale = Vector2.ONE

func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.44

	var pct := clampf(time_left / max_time, 0.0, 1.0)
	var ring_color := Color(1.0, 0.78, 0.08, 1.0)
	var glow_color := Color(1.0, 0.72, 0.05, 0.22)
	if time_left <= 5.0:
		ring_color = Color(1.0, 0.22, 0.30, 1.0)
		glow_color = Color(1.0, 0.18, 0.26, 0.32 + 0.15 * sin(_pulse))
	elif time_left <= 9.0:
		ring_color = Color(1.0, 0.52, 0.08, 1.0)
		glow_color = Color(1.0, 0.48, 0.08, 0.24)

	# Outer neon halo + glossy dark disc
	draw_circle(center, radius + 5.0, glow_color)
	draw_circle(center, radius, Color(0.03, 0.08, 0.32, 0.96))
	draw_arc(center, radius - 10.0, -PI * 0.85, -PI * 0.15, 24, Color(0.45, 0.72, 1.0, 0.22), 3.0, true)

	draw_arc(center, radius - 4.5, 0.0, TAU, 56, Color(0.14, 0.22, 0.48, 0.85), 10.0, true)
	if pct > 0.005:
		var end_ang := -PI * 0.5 + TAU * pct
		draw_arc(center, radius - 4.5, -PI * 0.5, end_ang, 56, ring_color, 11.0, true)
		var tip := center + Vector2(cos(end_ang), sin(end_ang)) * (radius - 4.5)
		draw_circle(tip, 6.0, Color(1.0, 0.97, 0.88, 1.0))
