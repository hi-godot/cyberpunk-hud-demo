extends Node

## Which HUD iteration to instantiate at runtime.
## Flip this dropdown in the Inspector (on the Hud node in main.tscn) to
## compare the pre-polish v1 against the terminal-aesthetic v2 without
## editing any scene files. Add more entries + matching res://hud_vN.tscn
## files as new versions are built.
@export_enum("v1", "v2", "v3") var hud_version: String = "v3"

func _ready() -> void:
	var path := "res://hud_%s.tscn" % hud_version
	var hud_scene: PackedScene = load(path)
	if hud_scene == null:
		push_error("HudLoader: no scene at %s" % path)
		return
	add_child(hud_scene.instantiate())
