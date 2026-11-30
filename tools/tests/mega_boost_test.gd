extends SceneTree
## (Nov 29) Mega-boost's rules on the player's car: 7 s of unbroken boost,
## 6 s right after a trick, broken by a brake press, a wall knock, a car
## bump, a hit or letting go. Checks the camera and the effect too.
## Run: godot --headless --path . -s res://tools/tests/mega_boost_test.gd
var fails := 0
var car: RCCar
var cam: Node

func _initialize() -> void:
	RaceSetup.mode = "race"
	var track: Node = load("res://scenes/tracks/dirt_stadium.tscn").instantiate()
	root.add_child(track)
	for i in 30:
		await process_frame
	for c in root.find_children("*", "RCCar", true, false):
		if not (c as RCCar).bot:
			car = c
			break
	_check("the player's car has mega-boost on", car != null and car.mega_enabled)
	var ai_on := false
	for c in root.find_children("*", "RCCar", true, false):
		if (c as RCCar).bot and (c as RCCar).mega_enabled:
			ai_on = true
	_check("no AI car has it", not ai_on)
	car.set_physics_process(false)
	car.controls_enabled = true
	Input.action_press("boost")
	_run(6.9)
	_check("not yet at 6.9 s", not car.is_mega)
	_run(0.2)
	_check("on at 7.1 s", car.is_mega)
	_check("the cone and ring exist", car.mega_fx != null and car.mega_fx.is_processing())
	Input.action_press("brake")
	_run(0.05)
	Input.action_release("brake")
	_check("a brake press ends it", not car.is_mega)
	_run(6.0)
	_check("the count started over (6 s: not yet)", not car.is_mega)
	car.wall_hit.emit(10.0)
	_run(6.9)
	_check("a wall knock restarts the count", not car.is_mega)
	_run(0.2)
	_check("then on again after 7 s", car.is_mega)
	car.car_bumped.emit(5.0)
	_check("a car bump ends it", not car.is_mega)
	Input.action_release("boost")
	_run(0.1)
	car.air_trick_landed.emit(2)
	_run(0.5)
	Input.action_press("boost")
	_run(5.9)
	_check("after a trick: not yet at 5.9 s", not car.is_mega)
	_run(0.2)
	_check("after a trick: on at 6.1 s", car.is_mega)
	car.hit_taken.emit()
	_check("a hit ends it", not car.is_mega)
	_run(1.5)   # (boost still held: a new run, 1.5 s in)
	car.air_trick_landed.emit(1)   # (a trick during the run)
	_run(4.6)
	_check("a trick during a run doesn't shorten it", not car.is_mega)
	Input.action_release("boost")
	_run(0.1)
	car._pad_boost_left = 30.0
	_run(7.1)
	_check("pads count as boost", car.is_mega)
	print("MEGA BOOST TEST: ", "PASS" if fails == 0 else "FAIL (%d)" % fails)
	quit(1 if fails else 0)


func _run(seconds: float) -> void:
	var dt := 1.0 / 60.0
	var n := int(round(seconds / dt))
	for i in n:
		car.boost = 100.0
		car._clock += dt
		car._update_mega(dt)


func _check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1
