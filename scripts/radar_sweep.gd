extends Control

## Rotating radar sweep: a line arm from center + fading trail arcs.
## Purely decorative, reads no state. Drives _draw() via _process().

@export var color: Color = Color(0.0, 0.918, 1.0, 0.9)
@export var sweep_period: float = 4.0  # seconds per revolution
@export var trail_steps: int = 5

var _angle: float = 0.0

func _process(delta: float) -> void:
	_angle += (TAU / sweep_period) * delta
	if _angle > TAU:
		_angle -= TAU
	queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	var radius := minf(size.x, size.y) * 0.5 - 4.0
	if radius <= 0.0:
		return
	# Static outer ring (dim)
	var dim := Color(color.r, color.g, color.b, 0.25)
	draw_arc(center, radius, 0.0, TAU, 48, dim, 1.0)
	# Crosshair tick marks at cardinals
	for i in range(4):
		var theta := i * PI / 2
		var p1 := center + Vector2(cos(theta), sin(theta)) * (radius - 4.0)
		var p2 := center + Vector2(cos(theta), sin(theta)) * radius
		draw_line(p1, p2, dim, 1.0)
	# Fading trail arcs behind the arm
	for i in range(trail_steps):
		var a := color.a * (1.0 - float(i + 1) / (trail_steps + 1))
		var trail := Color(color.r, color.g, color.b, a)
		var span := 0.15
		var end_a := _angle - i * span
		var start_a := end_a - span
		draw_arc(center, radius - 1.0, start_a, end_a, 12, trail, 2.0)
	# Main sweep arm
	var arm_end := center + Vector2(cos(_angle), sin(_angle)) * radius
	draw_line(center, arm_end, color, 2.0)
	# Center dot
	draw_circle(center, 2.0, color)
