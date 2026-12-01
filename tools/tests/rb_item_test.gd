extends SceneTree
## (Dec 1, Rauel Q19-Q29) Racing: RB (use_item_alt) uses the item like B;
## RB no longer drifts; LB still does.
## Run: godot --headless --fixed-fps 60 --path . -s res://tools/tests/rb_item_test.gd -- --no-dev
var main: Node
var rm: Node
var car: RCCar
var t := 0.0
var phase := 0
var fails := 0
func _initialize() -> void:
	OS.set_environment("INTRO", "0")
	OS.set_environment("NO_REPLAY", "1")
	RaceSetup.mode = "race"
	main = load("res://scenes/tracks/backyard_canyon.tscn").instantiate()
	root.add_child(main)
	rm = main.get_node("RaceManager")
func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok: fails += 1
func _has_button(action: String, b: int) -> bool:
	for e in InputMap.action_get_events(action):
		if e is InputEventJoypadButton and (e as InputEventJoypadButton).button_index == b:
			return true
	return false
func _physics_process(delta: float) -> bool:
	t += delta
	if car == null:
		car = rm.get("car")
		return false
	if t < 6.0:
		return false
	match phase:
		0:
			check(not _has_button("drift", JOY_BUTTON_RIGHT_SHOULDER), "RB is off Drift")
			check(_has_button("drift", JOY_BUTTON_LEFT_SHOULDER), "LB still drifts")
			check(_has_button("use_item_alt", JOY_BUTTON_RIGHT_SHOULDER), "RB is the second item button")
			check(car.item_alt, "racing's car has RB for items")
			car.give_item("dart")
			car.item_roll_left = 0.0
			car._reveal_selected()
			phase = 1
		1:
			var ev := InputEventJoypadButton.new()
			ev.button_index = JOY_BUTTON_RIGHT_SHOULDER
			ev.pressed = true
			ev.device = 0
			Input.parse_input_event(ev)
			phase = 2
		2, 3:
			phase += 1
		4:
			var ev := InputEventJoypadButton.new()
			ev.button_index = JOY_BUTTON_RIGHT_SHOULDER
			ev.pressed = false
			Input.parse_input_event(ev)
			check(car.item != "dart", "RB used the dart (item now %s, slots %s, controls %s, state %s)" % [car.item, str(car.slots), car.controls_enabled, rm.get("state")])
			print("RESULT ", "PASS" if fails == 0 else "FAIL")
			quit(fails)
			return true
	return false
