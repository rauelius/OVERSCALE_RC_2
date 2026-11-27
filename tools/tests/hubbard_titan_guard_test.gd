extends SceneTree
## (Nov 26, Rauel Q37/Q38) Hubbard Park's summit titan jump can't drop you
## in the lake: the car is fired through the SummitLauncher 107 ways (from
## the ramp's middle to past its edges, angled in, holding left, right,
## boost, brake, tricks; slow and fast). Every flight must land on the island
## at the usual spot (the guard only undoes knocks: a clean flight lands
## where it always did, about (229, 4.5, -190)) and never drop under 1 m.
## NOGUARD=1 shows the old behaviour (some land at (180, 9.5, -341) by the
## water or on Castle Craig's slope).
##   godot --headless --fixed-fps 60 --path . -s res://tools/tests/hubbard_titan_guard_test.gd
var main: Node
var car: RCCar
var la: Launcher
var trials: Array = []
var ti := -1
var f := 0
var res := []
var respawned := false
var min_y := 999.0
var landed_at := Vector3.ZERO
var land_f := -1
var LNAME := "SummitLauncher"
var fired := false
var fire_p := Vector3.ZERO
var fire_v := Vector3.ZERO
var fire_f := 0
var max_dev := 0.0

func _initialize() -> void:
	if OS.get_environment("LAUNCHER") != "":
		LNAME = OS.get_environment("LAUNCHER")
	RaceSetup.mode = "time_trial"
	main = load("res://scenes/tracks/hubbard_park.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	la = main.get_node("Launchers/" + LNAME)
	if OS.get_environment("NOGUARD") != "": la.guard = false
	car.respawned.connect(func(): respawned = true)
	car.pad_boosted.connect(func():
		if car.cannon_left > 0.0 and not fired:
			fired = true
			fire_p = car.global_position
			fire_v = car.velocity
			fire_f = f)
	for off in ([0.0] if OS.has_environment("ONE") else [-7.0, -4.0, 0.0, 4.0, 7.0]):
		for inp in (["none"] if OS.has_environment("ONE") else ["none", "left", "right", "boost", "trick", "boost_left", "brake"]):
			for ang in ([0.0] if OS.has_environment("ONE") else [0.0, 20.0, -20.0]):
				trials.append({"off": off, "inp": inp, "ang": ang, "spd": 35.0})
	for spd in [15.0, 60.0]:
		trials.append({"off": 0.0, "inp": "boost", "ang": 0.0, "spd": spd})
	_next()

func _release() -> void:
	for a in ["steer_left", "steer_right", "boost", "trick", "brake", "accelerate"]:
		if InputMap.has_action(a):
			Input.action_release(a)

func _next() -> void:
	_release()
	ti += 1
	if ti >= trials.size():
		var bad := 0
		for r in res:
			if r.bad: bad += 1
		var fired_n := 0
		for r in res:
			if r.fired: fired_n += 1
		print("HUBBARD TITAN GUARD: %s (%d of %d jumps ended badly, %d fired)" % ["PASS" if bad == 0 and fired_n > 50 else "FAIL", bad, res.size(), fired_n])
		quit(1 if bad > 0 or fired_n <= 50 else 0)
		return
	var t: Dictionary = trials[ti]
	var b := la.global_basis
	var back := b.z
	back.y = 0
	back = back.normalized()
	var side := b.x
	side.y = 0
	side = side.normalized()
	var fwd := (-back).rotated(Vector3.UP, deg_to_rad(t.ang))
	var p: Vector3 = la.global_position + back * 14.0 + side * float(t.off) + Vector3.UP * 1.0
	car.air_tricks = true
	car.controls_enabled = true
	car.global_transform = Transform3D(Basis.looking_at(fwd, Vector3.UP), p)
	car.velocity = fwd * float(t.spd)
	car.speed = float(t.spd)
	respawned = false
	fired = false
	max_dev = 0.0
	min_y = 999.0
	land_f = -1
	f = 0

func _physics_process(_d: float) -> bool:
	if ti >= trials.size():
		return false
	f += 1
	var t: Dictionary = trials[ti]
	if f == 2:
		Input.action_press("accelerate")
		match str(t.inp):
			"left": Input.action_press("steer_left")
			"right": Input.action_press("steer_right")
			"boost": Input.action_press("boost")
			"boost_left":
				Input.action_press("boost"); Input.action_press("steer_left")
			"brake": Input.action_press("brake")
	if str(t.inp) == "trick" and f % 20 == 0:
		if f % 40 == 0: Input.action_press("trick")
		else: Input.action_release("trick")
	if fired and car.cannon_left > 0.0:
		var e := (f - fire_f) / 60.0
		var exp_p := fire_p + fire_v * e + 0.5 * Vector3.DOWN * car.gravity * e * e
		if not Input.is_action_pressed("boost"):
			max_dev = maxf(max_dev, car.global_position.distance_to(exp_p))
	if not respawned:
		min_y = minf(min_y, car.global_position.y)
	if land_f < 0 and f > 30 and car.cannon_left <= 0.0 and car.is_on_floor():
		land_f = f
		landed_at = car.global_position
	if f > 60 * 9 or respawned:
		var end := car.global_position
		var bad := fired and (min_y < 1.0 or landed_at.distance_to(Vector3(229.5, 4.5, -190.5)) > 6.0)
		res.append({"bad": bad, "fired": fired})
		print("%s off=%+.0f %-10s ang=%+.0f spd=%.0f  fired=%s land=%s end=%s miny=%.1f %s" % ["BAD " if bad else "ok  ", t.off, t.inp, t.ang, t.spd, str(fired) + " dev=%.1f" % max_dev, landed_at.snapped(Vector3.ONE * 0.5), end.snapped(Vector3.ONE * 0.5), min_y, "RESPAWNED" if respawned else ""])
		_next()
	return false
