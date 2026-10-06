extends SceneTree
## Screenshot a menu scene: env SCENE (res path), SHOTS (comma list of frame
## numbers to save), KEYS (comma list of frame:action, e.g. 20:ui_right,
## 40:ui_accept), OUT (file prefix). Optional DRIVER / CAR (ids).
const DIR := "/tmp/claude-0/-home-claude-pocket-racing/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/views/"
var f := 0
var shots: Array = []
var keys := {}
var last := 0
func _initialize() -> void:
	if OS.get_environment("DRIVER") != "":
		Roster.selected = Roster.index_of(OS.get_environment("DRIVER"))
	if OS.get_environment("CAR") != "":
		Garage.selected = Garage.index_of(OS.get_environment("CAR"))
	for s in OS.get_environment("SHOTS").split(","):
		shots.append(int(s))
		last = maxi(last, int(s))
	for k in OS.get_environment("KEYS").split(",", false):
		var p := k.split(":")
		keys[int(p[0])] = p[1]
	change_scene_to_file.call_deferred(OS.get_environment("SCENE"))
func _process(_d: float) -> bool:
	f += 1
	if keys.has(f):
		var ev := InputEventAction.new()
		ev.action = keys[f]
		ev.pressed = true
		Input.parse_input_event(ev)
	if keys.has(f - 1):
		var ev := InputEventAction.new()
		ev.action = keys[f - 1]
		ev.pressed = false
		Input.parse_input_event(ev)
	if f in shots and OS.get_environment("FOCUS") != "":
		var fo := root.gui_get_focus_owner()
		print("f=%d focus %s %s" % [f, fo, fo.get_parent().name if fo else ""])
	if f in shots:
		root.get_viewport().get_texture().get_image().save_png(DIR + "%s_%d.png" % [OS.get_environment("OUT"), f])
	if f > last:
		quit()
	return false
