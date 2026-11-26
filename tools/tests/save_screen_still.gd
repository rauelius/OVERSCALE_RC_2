extends SceneTree
## (Nov 23) A still of the save screen with some saves in it (heads, cube
## poses, the selected orb popped). Uses the test machine's user:// saves.
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 --rendering-driver opengl3 -s res://tools/tests/save_screen_still.gd -- <out.png> [select index] [picker]
const Slots := preload("res://scripts/save_slots.gd")
var f := 0


func _initialize() -> void:
	for n in [2, 5, 7]:
		if not Slots.used(n):
			Slots.create(n, "TEST %d" % n)
	Slots.set_head(2, "thenny")
	Slots.set_head(5, "lucius_jozi")
	Slots.set_head(7, "rob_e")
	change_scene_to_file("res://scenes/save_screen.tscn")


func _process(_d: float) -> bool:
	f += 1
	var a := Array(OS.get_cmdline_user_args()).filter(func(x): return not str(x).begins_with("--"))   # (Nov 26: --phone-text passes through)
	if f == 20 and a.size() > 1:
		current_scene.call("_select", int(a[1]))
	if f == 25 and a.size() > 2:
		current_scene.call("_open_picker", 2, "change", "")
	if f == 110:
		var img := root.get_texture().get_image()
		img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
		img.save_png(a[0])
		print("SHOT ", a[0])
		quit()
	return false
