@tool
extends Control

# Replay the shapes stored in v3 without requiring the editor add-on.
func _draw() -> void:
	for shape in get_meta("_ops", []):
		match shape.draw:
			"rect":
				draw_rect(shape.rect, shape.color)
			"line":
				draw_line(shape.from, shape.to, shape.color, shape.width)
			"circle":
				draw_circle(shape.center, shape.radius, shape.color)
