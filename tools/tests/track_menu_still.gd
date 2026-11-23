extends SceneTree
## (Nov 23) A still of a track menu (Arcade or Grand Prix) without the
## difficulty step, to check the paintings and their cards.
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 --rendering-driver opengl3 -s res://tools/tests/track_menu_still.gd -- <scene> <out.png>
var f := 0


func _initialize() -> void:
	change_scene_to_file(OS.get_cmdline_user_args()[0])


func _process(_d: float) -> bool:
	f += 1
	var a := OS.get_cmdline_user_args()
	if f == 20:
		for c in current_scene.get_children():
			if c is DifficultyPicker:
				c.queue_free()
	if f == 70:
		var img := root.get_texture().get_image()
		img.save_png(a[1])
		print("SHOT ", a[1])
		quit()
	return false
