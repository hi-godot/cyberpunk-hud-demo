extends Node

## Select a scene on HUDLoader in main.tscn to compare iterations.
@export_enum("v1", "v2", "v3", "v4") var hud_version: String = "v4"


func _ready() -> void:
	var path := "res://hud_%s.tscn" % hud_version
	var hud_scene: PackedScene = load(path)
	if hud_scene == null:
		push_error("HudLoader: no scene at %s" % path)
		return
	add_child(hud_scene.instantiate())
