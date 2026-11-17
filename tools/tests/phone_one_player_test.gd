extends SceneTree
## (Nov 17, Rauel) Android plays one player per device: the join screen
## doesn't take a second controller there (Players.split_screen off), and
## does on PC. Prints ONE_PLAYER_OK or FAIL.
##   godot --headless --path . -s res://tools/tests/phone_one_player_test.gd
var f := 0
var fails := 0
var scr: Node


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _press_a(dev: int) -> void:
	var e := InputEventJoypadButton.new()
	e.device = dev
	e.button_index = JOY_BUTTON_A
	e.pressed = true
	Input.parse_input_event(e)


func _open(split: bool) -> void:
	var P: Node = root.get_node("Players")
	P.get_script().set("split_screen", split)
	P.solo()
	if scr:
		scr.queue_free()
	scr = load("res://scenes/player_join.tscn").instantiate()
	root.add_child(scr)


func _process(_d: float) -> bool:
	f += 1
	var P: Node = root.get_node("Players")
	if f == 3:
		_open(false)
	if f == 6:
		_press_a(3)
	if f == 9:
		_check(P.count() == 1, "phone: a second controller can't join (%d players)" % P.count())
		_open(true)
	if f == 12:
		_press_a(3)
	if f == 15:
		_check(P.count() == 2, "PC: a second controller joins (%d players)" % P.count())
		P.get_script().set("split_screen", true)
		P.solo()
		print("ONE_PLAYER_OK" if fails == 0 else "ONE_PLAYER_FAIL %d" % fails)
		quit(1 if fails else 0)
	return false
