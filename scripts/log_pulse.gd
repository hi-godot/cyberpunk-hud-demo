extends VBoxContainer

## Subtle staggered pulse-glow on child Log* labels. Each Log label gets
## its own looped Tween on modulate:a, phase-offset so the brightness
## moves across the feed like a scan rather than pulsing in sync.

@export var pulse_min: float = 0.7
@export var pulse_max: float = 1.0
@export var pulse_period: float = 2.4

func _ready() -> void:
	var targets: Array[Label] = []
	for child in get_children():
		if child is Label and String(child.name).begins_with("Log"):
			targets.append(child)
	if targets.is_empty():
		return
	var step := pulse_period / float(targets.size())
	for i in range(targets.size()):
		var label := targets[i]
		label.modulate.a = pulse_max
		var tween := create_tween()
		tween.set_loops()
		if i > 0:
			tween.tween_interval(step * float(i))
		tween.tween_property(label, "modulate:a", pulse_min, pulse_period * 0.5)
		tween.tween_property(label, "modulate:a", pulse_max, pulse_period * 0.5)
