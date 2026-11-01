extends SceneTree
## Screenshots (Nov 1): the main menu with the hangout corner (everyone
## unlocked, as in the developer build), the four modes' lists with their
## hosts, the Garage, and the Wheel-Ball team picker.
##   xvfb-run -a godot --path . --rendering-driver opengl3 -s res://tools/tests/menu_art_shots.gd -- <out dir>
## Env SHOTS: a comma list of which (menu,racing,battle,basher,soccar,garage,team).

var out := "/tmp"
var plan: Array = []
var step := -1
var f := 0


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if not a.is_empty():
		out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	var want := OS.get_environment("SHOTS").split(",", false)
	for s in ["menu", "racing", "battle", "basher", "soccar", "garage", "team"]:
		if want.is_empty() or s in want:
			plan.append(s)


func _next() -> void:
	step += 1
	f = 0
	if step >= plan.size():
		quit()
		return
	var s := str(plan[step])
	if s == "menu":
		change_scene_to_file("res://scenes/menu.tscn")
	elif s == "garage":
		change_scene_to_file("res://scenes/garage.tscn")
	elif s == "team":
		load("res://scripts/story/soc_story.gd").set("driver", "chase")
		change_scene_to_file("res://scenes/story_team.tscn")
	else:
		var mm = load("res://scripts/menu.gd")
		mm.set("_open_sub", s)
		mm.set("back_to_sub", true)
		change_scene_to_file("res://scenes/menu.tscn")


func _process(_d: float) -> bool:
	if step < 0:
		_next()
		return false
	f += 1
	if f == 50:
		var img := root.get_texture().get_image()
		img.save_png("%s/%s.png" % [out, plan[step]])
		print("SHOT ", plan[step])
		_next()
	return false
