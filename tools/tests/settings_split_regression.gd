extends SceneTree
## Rebinding/resetting in a split-screen pause menu must update every slot.
var failures := 0

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	print(("PASS " if ok else "FAIL ") + label)
	if not ok:
		failures += 1

func _run() -> void:
	print("TEST USER DIR: ", OS.get_user_data_dir())
	var players := root.get_node("Players")
	var settings := root.get_node("Settings")
	players.slots.assign([{"device": -1}, {"device": 0}, {"device": 1}, {"device": 2}])
	players.build_actions()
	var key := InputEventKey.new()
	key.physical_keycode = KEY_V
	settings.rebind("boost", key, false)
	check(InputMap.event_is_action(key, "p1_boost"), "keyboard slot immediately receives rebind")
	var button := InputEventJoypadButton.new()
	button.button_index = JOY_BUTTON_DPAD_UP
	settings.rebind("boost", button, true)
	for i in range(1, 4):
		button.device = i - 1
		check(InputMap.event_is_action(button, "p%d_boost" % (i + 1)), "controller %d receives rebind" % i)
		button.device = (i % 3)
		check(not InputMap.event_is_action(button, "p%d_boost" % (i + 1)), "controller %d stays isolated" % i)
	settings.reset_controls()
	for i in range(1, 5):
		check(InputMap.has_action("p%d_accelerate" % i), "reset preserves player %d controls" % i)
	check(InputMap.has_action("p1_boost") and not InputMap.event_is_action(key, "p1_boost"), "reset removes custom keyboard binding")
	players.slots.clear()
	players.build_actions()
	print("SETTINGS SPLIT: %d failed" % failures)
	quit(1 if failures else 0)
