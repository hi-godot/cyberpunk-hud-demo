extends Control

## Full-screen scanline overlay — thin horizontal lines at regular intervals.
## Static (no _process). Pass-through mouse. Gives the HUD a CRT feel.

@export var color: Color = Color(1.0, 1.0, 1.0, 0.05)
@export var spacing: int = 3
@export var line_width: float = 1.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	if spacing < 1 or size.y <= 0.0 or size.x <= 0.0:
		return
	var y := 0.0
	while y < size.y:
		draw_line(Vector2(0.0, y), Vector2(size.x, y), color, line_width)
		y += spacing
