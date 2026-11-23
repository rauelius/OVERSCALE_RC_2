extends SceneTree
## (Nov 23) A still of any scene after a moment, for checking menus.
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 --rendering-driver opengl3 -s res://tools/tests/scene_still.gd -- <res://scene.tscn> <out.png> [frames]
var f := 0
var n := 40


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	n = int(a[2]) if a.size() > 2 else 40
	change_scene_to_file(a[0])


func _process(_d: float) -> bool:
	f += 1
	if f == n:
		var a := OS.get_cmdline_user_args()
		var img := root.get_texture().get_image()
		img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
		img.save_png(a[1])
		print("SHOT ", a[1])
		quit()
	return false
