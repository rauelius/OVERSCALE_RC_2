extends SceneTree
## (Nov 10) The online lobby: one push of the left stick moves the focus one
## step, however many small stick movements the push sends.
## Run: godot --headless --path . -s res://tools/tests/lobby_stick_test.gd
var f := 0
var failed := 0
var moves := 0
var last: Control


func _ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c:
		failed += 1


func _initialize() -> void:
	change_scene_to_file("res://scenes/net_lobby.tscn")


var _queue: Array = []


## A real stick sends its movements over several frames: one per frame here.
func _push(values: Array) -> void:
	_queue.append_array(values)


var axis := JOY_AXIS_LEFT_Y
var modes := 0
var mode_seen := ""


func _feed() -> void:
	if _queue.is_empty():
		return
	var m := InputEventJoypadMotion.new()
	m.device = 0
	m.axis = axis
	m.axis_value = _queue.pop_front()
	Input.parse_input_event(m)


func _process(_d: float) -> bool:
	f += 1
	_feed()
	var fo := root.gui_get_focus_owner()
	if fo != last and last != null and f > 30:
		moves += 1
	last = fo
	if mode_seen != "" and str(root.get_node("Net").settings.get("mode", "")) != mode_seen:
		modes += 1
		mode_seen = str(root.get_node("Net").settings.get("mode", ""))
	match f:
		30:
			_ok(fo != null, "something has the focus: %s" % (fo.get("text") if fo else "nothing"))
		32:
			_push([0.25, 0.4, 0.6, 0.8, 0.95, 1.0, 0.97, 1.0, 0.9])
		45:
			_ok(moves == 1, "one push down, one step (%d)" % moves)
			_push([0.5, 0.05, 0.0])
		47:
			_push([0.3, 0.7, 1.0, 0.95])
		60:
			_ok(moves == 2, "back to the middle, push again: one more step (%d)" % moves)
			_push([0.0])
		65:
			# Host a game: the lobby, with its left/right settings.
			for b in current_scene.get("_col").get_children():
				if b is Button and "HOST" in (b as Button).text:
					(b as Button).pressed.emit()
		90:
			for b in current_scene.get("_col").get_children():
				if b is Button and str(b.get_meta("key", "")) == "mode":
					(b as Button).grab_focus()
			mode_seen = str(root.get_node("Net").settings.get("mode", ""))
			_ok(mode_seen != "", "hosting: the lobby's MODE setting (%s)" % mode_seen)
			axis = JOY_AXIS_LEFT_X
			_push([0.25, 0.4, 0.6, 0.8, 0.95, 1.0, 0.97, 1.0, 0.9, 0.95, 1.0])
		110:
			_ok(modes == 1, "one push right, MODE changes once (%d)" % modes)
			root.get_node("Net").leave(false)
			print("LOBBY_STICK_RESULT failed=%d" % failed)
			quit(failed)
	return false
