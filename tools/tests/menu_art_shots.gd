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
	for s in ["menu", "racing", "battle", "basher", "soccar", "garage", "team", "wbstory", "goal"]:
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
	elif s == "wbstory":
		var ss = load("res://scripts/story/soc_story.gd")
		ss.set("active", true)
		ss.set("queue", [{"card": "SECTIONALS", "sub": "test"}, {"scene": "wb_vim_stadium"}])
		change_scene_to_file("res://scenes/story.tscn")
	elif s == "goal":
		var sm = load("res://scripts/soccar/soc_manager.gd")
		sm.set("team_size", 1)
		change_scene_to_file("res://scenes/soccar/trinity.tscn")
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
	var s := str(plan[step])
	if s == "wbstory" and f == 25:
		var e := InputEventAction.new()
		e.action = "ui_accept"
		e.pressed = true
		root.push_input(e)
	if s == "goal":
		var m := get_first_node_in_group("soc_manager")
		if f == 200 and m:
			m.ball.last_touch = m.human
			m.call("_goal", 0)
		if f == 225 or f == 270:
			root.get_texture().get_image().save_png("%s/goal_%d.png" % [out, f])
			print("SHOT goal ", f)
		if f == 271:
			_next()
		return false
	if f == 50:
		var img := root.get_texture().get_image()
		img.save_png("%s/%s.png" % [out, plan[step]])
		print("SHOT ", plan[step])
		_next()
	return false
