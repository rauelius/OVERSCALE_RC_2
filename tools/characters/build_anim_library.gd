extends SceneTree
## Saves the retargeted Universal Animation Library clips as one
## AnimationLibrary resource that any of our characters can load:
##   ap.add_animation_library("ual", load("res://assets/animations/ual_library.res"))
##   ap.play("ual/Jog_Fwd")
## The clips address "%GeneralSkeleton:<HumanoidBone>", which every character
## imported with set_retarget_import.py provides. Re-run after changing the
## bone maps or the library's import settings.
##
## Run: godot --headless --path . --script res://tools/characters/build_anim_library.gd

const SRC := "res://assets/animations/ual/UAL1_Standard.glb"
const OUT := "res://assets/animations/ual_library.res"


func _init() -> void:
	var scene := (load(SRC) as PackedScene).instantiate()
	var ap := scene.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var lib := ap.get_animation_library("").duplicate(true) as AnimationLibrary
	var err := ResourceSaver.save(lib, OUT, ResourceSaver.FLAG_COMPRESS)
	print("saved ", lib.get_animation_list().size(), " clips to ", OUT, ": ", error_string(err))
	scene.free()
	quit()
