extends SceneTree
## Screenshots of Racing Story Mode's scene player (Oct 31): a line with a
## driver's face, a line from someone with no face (Grey), a boss scene and a
## card. env OUT (file prefix).
##   xvfb-run -a godot --path . --resolution 1600x900 --rendering-method gl_compatibility -s res://tools/tests/story_shots.gd
var f := 0
var i := 0
const SHOTS := [["r_opening_01", 1], ["r_vincenzo_01", 4], ["r_boss_samantha_02", 2], ["card", 0], ["r_end_chase_amelia_01", 3]]


func _initialize() -> void:
	_go()


func _go() -> void:
	var s: Array = SHOTS[i]
	if s[0] == "card":
		StoryRacing.queue = [{"card": "BOSS RACE", "sub": "Samantha  ·  one on one at The Merry Den Mall"}]
	else:
		StoryRacing.queue = [{"scene": s[0]}]
	change_scene_to_file("res://scenes/story.tscn")
	f = 0


func _process(_d: float) -> bool:
	f += 1
	var sp = current_scene
	if f == 3 and sp and sp.name == "StoryPlayer" and str(SHOTS[i][0]) != "card":
		for k in int(SHOTS[i][1]):
			sp._next_line()
	if f == 60:
		root.get_viewport().get_texture().get_image().save_png("%s_%d.png" % [OS.get_environment("OUT"), i])
		i += 1
		if i >= SHOTS.size():
			return true
		_go()
	return false
