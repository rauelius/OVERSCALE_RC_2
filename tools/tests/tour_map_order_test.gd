extends SceneTree
## (Nov 11, Rauel: "just have it go from 1 to 2 to 3") The Connecticut Tour's
## map: right / down step to the next level, left / up back, in order.
## Run: godot --headless --path . -s res://tools/tests/tour_map_order_test.gd -- --no-dev
var f := 0
var failed := 0
var path: Array = []
const PRESSES := ["ui_right", "ui_right", "ui_down", "ui_right", "ui_left", "ui_up", "ui_left", "ui_left", "ui_left"]
const WANT := [1, 2, 3, 4, 3, 2, 1, 0, 0]


func _ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c:
		failed += 1


func _initialize() -> void:
	change_scene_to_file("res://scenes/battle_tour.tscn")


func _press(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action
	e.pressed = true
	Input.parse_input_event(e)
	var r := InputEventAction.new()
	r.action = action
	Input.parse_input_event(r)


func _process(_d: float) -> bool:
	f += 1
	var spots: Array = current_scene.get("_spots") if current_scene else []
	if f == 40:
		(spots[0] as Control).grab_focus()
	var k := (f - 50) / 6
	if f >= 50 and (f - 50) % 6 == 0 and k < PRESSES.size():
		_press(PRESSES[k])
	if f >= 53 and (f - 53) % 6 == 0 and (f - 53) / 6 < PRESSES.size():
		path.append(spots.find(root.gui_get_focus_owner()))
	if f == 50 + 6 * PRESSES.size() + 6:
		_ok(path == WANT, "steps in order: %s" % str(path))
		print("TOUR_MAP_ORDER_RESULT failed=%d" % failed)
		quit(failed)
	return false
