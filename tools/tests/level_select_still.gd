extends SceneTree
## (Nov 24) A still of Arcade's track select (the panning no-logo background),
## with the difficulty step closed.
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 --rendering-driver opengl3 -s res://tools/tests/level_select_still.gd -- <out.png> [track index]
var f := 0


func _initialize() -> void:
	RaceSetup.mode = "race"
	change_scene_to_file("res://scenes/level_select.tscn")


func _close_pickers(n: Node) -> void:
	for c in n.get_children():
		var sc: Script = c.get_script()
		if sc and "difficulty" in sc.resource_path:
			c.queue_free()
		else:
			_close_pickers(c)


func _process(_d: float) -> bool:
	f += 1
	var a := OS.get_cmdline_user_args()
	if f == 15:
		_close_pickers(root)
		if a.size() > 1:
			current_scene.call("_show", int(a[1]))
	if f == 120:
		var img := root.get_texture().get_image()
		img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
		img.save_png(a[0])
		print("SHOT ", a[0])
		quit()
	return false
