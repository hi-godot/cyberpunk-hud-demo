extends Control

## Ring gauge around an ability icon. Reads GameState.cooldowns[index].
## Fills the ring as cooldown elapses (0 = just used, 1 = ready).

@export var ability_index: int = 0
@export var color: Color = Color(0.0, 0.918, 1.0, 1.0)
@export var ring_radius: float = 30.0
@export var ring_width: float = 3.0

var _game_state: Node = null

func _ready() -> void:
	_game_state = get_node_or_null("/root/GameState")

func _process(_delta: float) -> void:
	queue_redraw()

func _draw() -> void:
	if _game_state == null:
		return
	var remaining: float = _game_state.cooldowns[ability_index]
	var max_cd: float = _game_state.cooldown_max[ability_index]
	var progress: float = 1.0
	if max_cd > 0.0:
		progress = clampf(1.0 - remaining / max_cd, 0.0, 1.0)
	var center := size * 0.5
	var dim := Color(color.r, color.g, color.b, 0.25)
	draw_arc(center, ring_radius, 0.0, TAU, 48, dim, ring_width)
	if progress > 0.0:
		var start_a := -PI / 2
		var end_a := start_a + TAU * progress
		draw_arc(center, ring_radius, start_a, end_a, 48, color, ring_width)
