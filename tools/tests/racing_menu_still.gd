extends SceneTree
## (Nov 23) A still of Racing's menu (the Penultimate Challenge button shows
## in the developer build), on that button.
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 --rendering-driver opengl3 -s res://tools/tests/racing_menu_still.gd -- <out.png>
var f := 0


func _initialize() -> void:
	change_scene_to_file("res://scenes/menu.tscn")


func _process(_d: float) -> bool:
	f += 1
	if f == 20 and current_scene:
		current_scene.set("focus_label", "Penultimate Challenge")
		current_scene.call("_sub", "racing", 0)
	if f == 70:
		var img := root.get_texture().get_image()
		img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
		img.save_png(OS.get_cmdline_user_args()[0])
		print("SHOT")
		quit()
	return false
