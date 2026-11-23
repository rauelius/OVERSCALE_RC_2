extends SceneTree
## (Nov 22) A still of the Music Lounge stage picker.
##   xvfb-run -a godot --path . --resolution 960x540 --rendering-driver opengl3 -s res://tools/tests/stage_select_still.gd -- <out.png> [focus index]
var f := 0
var out := "/tmp/stage_select.png"


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0] if a.size() > 0 else out
	change_scene_to_file("res://scenes/rhythm/rhythm_stage_select.tscn")


func _process(_d: float) -> bool:
	f += 1
	var a := OS.get_cmdline_user_args()
	if f == 10 and a.size() > 1:
		current_scene.get("_cards")[int(a[1])].grab_focus()
	if f == 30:
		root.get_texture().get_image().save_png(out)
		print("SHOT ", out)
		quit()
	return false
