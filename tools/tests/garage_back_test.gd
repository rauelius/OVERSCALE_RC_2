extends SceneTree
## Back from All Cars / Drivers (Oct 20, Rauel): lands on the main menu's
## Garage list when that's where you came from, on the main menu otherwise.
## Prints GARAGE_BACK_TEST checked=N failed=N.
## godot --headless --path . -s res://tools/tests/garage_back_test.gd
var f := 0
var step := 0
var failed := 0
var checked := 0


func _check(ok: bool, what: String) -> void:
	checked += 1
	if not ok:
		failed += 1
		print("FAIL ", what)


## (The garage script is loaded at run time: it uses the Music autoload,
## which a test script can't name while it's being compiled.)
var gs: GDScript


func _initialize() -> void:
	pass


func _back() -> void:
	var ev := InputEventAction.new()
	ev.action = "ui_cancel"
	ev.pressed = true
	Input.parse_input_event(ev)


func _process(_d: float) -> bool:
	f += 1
	if f == 2:
		gs = load("res://scripts/ui/garage.gd")
		gs.back_to_list = true   # (as the Garage list's buttons set it)
		change_scene_to_file("res://scenes/drivers.tscn")
	elif f == 20:
		_back()
	elif f == 50:
		_check(current_scene.name == "Menu" and str(current_scene.get("_in_sub")) == "garage", "back from Drivers -> the Garage list (%s, %s)" % [current_scene.name, current_scene.get("_in_sub")])
		gs.back_to_list = false   # (the main menu's X shortcut)
		gs.view = "all"
		change_scene_to_file("res://scenes/garage.tscn")
	elif f == 90:
		_back()
	elif f == 120:
		_check(current_scene.name == "Menu" and str(current_scene.get("_in_sub")) == "", "back from the X shortcut -> the main menu (%s)" % current_scene.get("_in_sub"))
		print("GARAGE_BACK_TEST checked=%d failed=%d" % [checked, failed])
		quit(1 if failed else 0)
		return true
	return false
