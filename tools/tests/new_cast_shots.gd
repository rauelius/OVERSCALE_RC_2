extends SceneTree
## Rauel's six new drivers in the menus (Oct 29), in the developer build:
## driver select (18 cards, then Lucius & Jozi highlighted), the drivers page
## (Eliza), the garage (Lucius and Jozi dancing beside their car), and Back
## from driver select landing on the Racing list. env OUT (file prefix).
##   xvfb-run -a godot --path . --resolution 1600x900 --rendering-method gl_compatibility -s res://tools/tests/new_cast_shots.gd
var f := 0
var step := 0
const PLAN := [
	["driver_select", "", 40], ["focus", "lucius_jozi", 30], ["drivers", "eliza", 60],
	["garage", "lucius_jozi", 160], ["back", "", 40],
]


func _initialize() -> void:
	root.get_node("Players").call("_ready")
	RaceSetup.mode = "race"
	_go()


func _go() -> void:
	var s: Array = PLAN[step]
	match s[0]:
		"driver_select":
			change_scene_to_file.call_deferred("res://scenes/driver_select.tscn")
		"drivers":
			Roster.selected = Roster.index_of(str(s[1]))
			change_scene_to_file.call_deferred("res://scenes/drivers.tscn")
		"garage":
			Roster.choose(Roster.index_of(str(s[1])))
			Garage.choose(Garage.index_of("lucius_jozi_car"))
			load("res://scripts/ui/garage.gd").set("view", "mine")   # (loaded at run time: it names the autoloads)
			change_scene_to_file.call_deferred("res://scenes/garage.tscn")
		"back":
			var mm = load("res://scripts/menu.gd")
			mm.set("_open_sub", "racing")
			mm.set("back_to_sub", true)
			change_scene_to_file.call_deferred("res://scenes/menu.tscn")


func _process(_d: float) -> bool:
	f += 1
	var s: Array = PLAN[step]
	if s[0] == "focus" and f == 2:
		current_scene.call("_show", Roster.index_of(str(s[1])))
	if f >= int(s[2]):
		root.get_viewport().get_texture().get_image().save_png("%s_%d_%s.png" % [OS.get_environment("OUT"), step, s[0]])
		print("shot ", s[0], " drivers=", Roster.DRIVERS.size())
		step += 1
		f = 0
		if step >= PLAN.size():
			return true
		if PLAN[step][0] != "focus":
			_go()
	return false
