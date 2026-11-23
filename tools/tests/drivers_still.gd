extends SceneTree
## (Nov 23) A still of the DRIVERS screen on one driver (the bio box).
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 --rendering-driver opengl3 -s res://tools/tests/drivers_still.gd -- <out.png> <driver id>
var f := 0


func _initialize() -> void:
	change_scene_to_file("res://scenes/drivers.tscn")


func _process(_d: float) -> bool:
	f += 1
	var a := OS.get_cmdline_user_args()
	if f == 15:
		for k in Roster.DRIVERS.size():
			if str(Roster.DRIVERS[k].id) == a[1]:
				current_scene.call("_show", k)
	if f == 50:
		var img := root.get_texture().get_image()
		img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
		img.save_png(a[0])
		print("SHOT ", a[0])
		quit()
	return false
