extends SceneTree
## (Nov 23) A still of ALL CARS on one car (the blurb box); "paint" as a
## third argument presses X once first (it saves that car's paint).
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --resolution 1600x900 --rendering-driver opengl3 -s res://tools/tests/garage_still.gd -- <out.png> <car id> [paint]
var f := 0


func _initialize() -> void:
	change_scene_to_file("res://scenes/garage.tscn")


func _process(_d: float) -> bool:
	f += 1
	var a := OS.get_cmdline_user_args()
	if f == 15:
		for k in Garage.CARS.size():
			if str(Garage.CARS[k].id) == a[1]:
				current_scene.call("_show", k)
	if f == 25 and a.size() > 2 and a[2] == "paint":
		current_scene.call("_cycle_paint")
	if f == 60:
		var img := root.get_texture().get_image()
		img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
		img.save_png(a[0])
		print("SHOT ", a[0])
		quit()
	return false
