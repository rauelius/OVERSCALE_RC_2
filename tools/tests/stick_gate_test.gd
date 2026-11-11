extends SceneTree
## (Nov 10, Rauel: "insanely over sensitive") One push of the left stick =
## one step, on the screens with left/right settings: the track select
## screen's mode button and Music Mode's difficulty. (The online lobby has
## its own test, lobby_stick_test.gd.)
## Run: godot --headless --path . -s res://tools/tests/stick_gate_test.gd
var f := 0
var failed := 0
var _queue: Array = []
var changes := 0
var seen := ""
var watch: Callable


func _ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c:
		failed += 1


func _initialize() -> void:
	RaceSetup.mode = "race"
	change_scene_to_file("res://scenes/level_select.tscn")


func _push(values: Array) -> void:
	_queue.append_array(values)


## A real stick sends its movements over several frames: one per frame here.
func _feed() -> void:
	if _queue.is_empty():
		return
	var m := InputEventJoypadMotion.new()
	m.device = 0
	m.axis = JOY_AXIS_LEFT_X
	m.axis_value = _queue.pop_front()
	Input.parse_input_event(m)


func _process(_d: float) -> bool:
	f += 1
	_feed()
	if watch.is_valid():
		var v := str(watch.call())
		if v != seen:
			changes += 1
			seen = v
	match f:
		30:
			(current_scene.get("_mode_button") as Control).grab_focus()
			watch = func(): return RaceSetup.mode
			seen = RaceSetup.mode
			_push([0.25, 0.4, 0.6, 0.8, 0.95, 1.0, 0.97, 1.0, 0.9, 0.95, 1.0, 0.0])
		50:
			_ok(changes == 1, "track select: one push right, the mode flips once (%d)" % changes)
			watch = Callable()
			RaceSetup.mode = "race"
			change_scene_to_file("res://scenes/rhythm/rhythm_dev.tscn")
		90:
			var cs := current_scene
			cs.call("_set_level", "easy")
			watch = func(): return cs.get("_level")
			seen = str(cs.get("_level"))
			changes = 0
			_push([0.25, 0.4, 0.6, 0.8, 0.95, 1.0, 0.97, 1.0, 0.9, 0.95, 1.0, 0.1, 0.0])
		110:
			_ok(changes == 1, "Music Mode: from Easy, one push right steps once (%d, now %s)" % [changes, seen])
			_push([0.5, 0.9, 1.0, 0.95, 1.0, 0.0, -0.8, -1.0, -0.9, 0.0])
		125:
			_ok(changes == 3 and seen == "normal", "one more push right, one push left: hard, then normal (%d, now %s)" % [changes, seen])
			print("STICK_GATE_RESULT failed=%d" % failed)
			quit(failed)
	return false
