extends SceneTree
## The game's logo on the screens that show it (Oct 20): the main menu, the
## garage, the drivers page and the online lobby (the menu with its Racing
## list open). Saves OUT/logo_<screen>.png.
## Needs a renderer:
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . \
##     --rendering-method gl_compatibility -s res://tools/tests/logo_shots.gd
const SCREENS := ["menu", "garage", "drivers", "net_lobby"]
var f := 0
var i := 0
var out := ""


func _initialize() -> void:
	out = OS.get_environment("OUT") if OS.get_environment("OUT") != "" else "/tmp/logo_shots"
	DirAccess.make_dir_recursive_absolute(out)
	OS.set_environment("INTRO", "0")
	change_scene_to_file("res://scenes/%s.tscn" % SCREENS[0])


func _process(_d: float) -> bool:
	f += 1
	if f == 60 and SCREENS[i] == "menu":
		# (and the Racing list, whose title sits under the logo)
		var e := InputEventAction.new()
		e.action = "ui_accept"
		e.pressed = true
		Input.parse_input_event(e)
	if f == 62 and SCREENS[i] == "menu":
		var e := InputEventAction.new()
		e.action = "ui_accept"
		e.pressed = false
		Input.parse_input_event(e)
	if f == 90:
		root.get_texture().get_image().save_png(out.path_join("logo_%s.png" % SCREENS[i]))
		i += 1
		if i >= SCREENS.size():
			return true
		f = 0
		change_scene_to_file("res://scenes/%s.tscn" % SCREENS[i])
	return false
