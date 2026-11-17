extends SceneTree
## (Nov 17) The developer unlock on the main menu: hold LB + RB and press
## Back three times; saved; the same again turns it off. With it on, as a
## player: every driver, the Finale, every Tour level and Music Lounge open.
## Prints DEV_UNLOCK_OK or FAIL. Run it as a player (--no-dev):
##   godot --headless --path . -s res://tools/tests/dev_unlock_test.gd -- --no-dev
var f := 0
var fails := 0
var menu: Node


func _check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _btn(b: JoyButton, down: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = 0
	e.button_index = b
	e.pressed = down
	Input.parse_input_event(e)


func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Edition.DEV_FILE))
	Edition._dev_saved = -1
	menu = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu)


func _process(_d: float) -> bool:
	f += 1
	if f == 5:
		_check(not Edition.dev_unlocked(), "off to start")
		_btn(JOY_BUTTON_LEFT_SHOULDER, true)
		_btn(JOY_BUTTON_RIGHT_SHOULDER, true)
	if f == 7:
		_btn(JOY_BUTTON_BACK, true)
		_btn(JOY_BUTTON_BACK, false)
	if f == 9:
		_btn(JOY_BUTTON_BACK, true)
		_btn(JOY_BUTTON_BACK, false)
		_check(not Edition.dev_unlocked(), "not yet after two presses")
	if f == 11:
		_btn(JOY_BUTTON_BACK, true)
		_btn(JOY_BUTTON_BACK, false)
	if f == 13:
		_check(Edition.dev_unlocked(), "on after three presses with LB + RB held")
		Edition._dev_saved = -1
		_check(Edition.dev_unlocked(), "saved: still on when read again")
		_check(Edition.demo_earned("vincenzo") and Edition.demo_all_unlocked(), "the Demo's unlocks open with it")
		var locked := Roster.ALL.filter(func(d): return not Roster.is_available(str(d.id))).size()
		_check(locked == 0, "every driver available (%d locked)" % locked)
		_check(Finale.unlocked() and RhythmUnlocks.mode_open() and Edition.is_dev(), "the Finale, Music Lounge and every Tour / Career level open")
		_btn(JOY_BUTTON_RIGHT_SHOULDER, false)
	if f == 15:
		# Back without the shoulders does nothing to it.
		for k in 3:
			_btn(JOY_BUTTON_BACK, true)
			_btn(JOY_BUTTON_BACK, false)
		_check(Edition.dev_unlocked(), "Back alone doesn't touch it")
		Edition.set_dev_unlocked(false)
		_check(not Edition.dev_unlocked(), "off again")
		if "--no-dev" in OS.get_cmdline_user_args():
			_check(not Roster.is_available("shen") and not Finale.unlocked(), "off: locked drivers and the Finale locked again")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Edition.DEV_FILE))
		print("DEV_UNLOCK_OK" if fails == 0 else "DEV_UNLOCK_FAIL %d" % fails)
		quit(1 if fails else 0)
	return false
