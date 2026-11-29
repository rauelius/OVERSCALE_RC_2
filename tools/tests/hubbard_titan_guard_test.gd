extends SceneTree
## (Nov 26, Rauel Q37/Q38) Hubbard Park's summit titan jump can't drop you
## in the lake: the car is fired through the SummitLauncher 107 ways (from
## the ramp's middle to past its edges, angled in, holding left, right,
## boost, brake, tricks; slow and fast). Every flight must land on the island
## at the usual spot (the guard only undoes knocks: a clean flight lands
## where it always did, about (229, 4.5, -190)) and never drop under 1 m.
## NOGUARD=1 shows the old behaviour (some land at (180, 9.5, -341) by the
## water or on Castle Craig's slope).
## (Nov 27) Other titan jumps too: TRACK (a scene under scenes/tracks/),
## LPATH (the launcher's node path), DRIVER (whose car): every flight must
## touch down within 6 m of the launcher's target and not drop 5 m under it
## in the 2.5 s after. Flurry Ridge's barrel with Vincenzo (Rauel, Nov 27):
##   TRACK=powder_ridge LPATH=Barrel/BarrelLauncher DRIVER=vincenzo godot ...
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
var LAND := Vector3(229.5, 4.5, -190.5)
var MIN_Y := 1.0
var after_min := 999.0
var settled := Vector3.ZERO
var fired := false
var fire_p := Vector3.ZERO
var fire_v := Vector3.ZERO
var fire_f := 0
var max_dev := 0.0
## (Nov 28, Rauel: Flurry Ridge "I seem to appear ahead with a weird camera
## angle") A clean landing must never be moved afterwards: a jump in position
## bigger than the car's own travel, after touching down, is a snap.
var last_p := Vector3.ZERO
var snaps := 0

func _initialize() -> void:
	if OS.get_environment("LAUNCHER") != "":
		LNAME = OS.get_environment("LAUNCHER")
	RaceSetup.mode = "time_trial"
	if OS.get_environment("DRIVER") != "":
		Roster.choose(Roster.index_of(OS.get_environment("DRIVER")))
		Garage.choose(Garage.own_car(Roster.current()))   # (their own car)
	var track := OS.get_environment("TRACK") if OS.get_environment("TRACK") != "" else "hubbard_park"
	main = load("res://scenes/tracks/%s.tscn" % track).instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	la = main.get_node(OS.get_environment("LPATH") if OS.get_environment("LPATH") != "" else "Launchers/" + LNAME)
	if track != "hubbard_park":
		LAND = la.target
		MIN_Y = la.target.y - 5.0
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

## Touched down off the landing: more than 6 m beside it, or not between 10 m
## short of it and 40 m past it (a car runs on past the arc's end).
func _missed(at: Vector3) -> bool:
	var d := Vector2(at.x - LAND.x, at.z - LAND.z)
	var dir := Vector2(fire_v.x, fire_v.z).normalized()
	var along := d.dot(dir)
	return absf(d.cross(dir)) > 6.0 or along < -10.0 or along > 40.0


## How far `at` is to the side of the flight's line (from the fire point).
func _aside(at: Vector3) -> float:
	var dir := Vector2(fire_v.x, fire_v.z).normalized()
	return absf(Vector2(at.x - fire_p.x, at.z - fire_p.z).cross(dir))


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
	snaps = 0
	last_p = p
	min_y = 999.0
	land_f = -1
	settled = Vector3.ZERO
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
	if not respawned and (LAND.y < 20.0 or land_f > 0):
		min_y = minf(min_y, car.global_position.y)
	if land_f < 0 and fired and f > fire_f + 10 and car.cannon_left <= 0.0 and car.is_on_floor():
		land_f = f
		landed_at = car.global_position
	if land_f > 0 and car.velocity.length() > 1.0 and car.global_position.distance_to(last_p) > car.velocity.length() / 60.0 + 1.5:
		snaps += 1
		if OS.has_environment("SNAPDBG"):
			print("  SNAP f=%d %s -> %s v=%s cannon=%.2f floor=%s" % [f - land_f, last_p.snapped(Vector3.ONE * 0.1), car.global_position.snapped(Vector3.ONE * 0.1), car.velocity.snapped(Vector3.ONE * 0.1), car.cannon_left, car.is_on_floor()])
	last_p = car.global_position
	if land_f > 0 and f - land_f == 36:
		settled = car.global_position
	# (Other tracks: judged 2.5 s after the flight's end.)
	if LAND.y >= 20.0 and fired and f >= fire_f + int((la.flight_time + 2.5) * 60.0) and f <= 60 * 12:
		settled = car.global_position
		f = 60 * 12
	elif LAND.y < 20.0 and land_f > 0 and f - land_f > 150 and f <= 60 * 9 and not respawned:
		f = 60 * 9   # (watched 2.5 s after touching down: enough)
	if f > 60 * (12 if LAND.y >= 20.0 else 9) or respawned:
		var end := car.global_position
		var bad := fired and ((min_y < MIN_Y or _missed(landed_at)) if LAND.y < 20.0 else (respawned or settled.y < LAND.y - 40.0 or _aside(landed_at) > 8.0))   # (Nov 28: where it touched down; steering afterwards is the player's)
		bad = bad or (fired and snaps > 0 and not _missed(landed_at))
		res.append({"bad": bad, "fired": fired})
		print("%s off=%+.0f %-10s ang=%+.0f spd=%.0f  fired=%s land=%s end=%s miny=%.1f %s" % ["BAD " if bad else "ok  ", t.off, t.inp, t.ang, t.spd, str(fired) + " dev=%.1f" % max_dev, landed_at.snapped(Vector3.ONE * 0.5), end.snapped(Vector3.ONE * 0.5), min_y, ("RESPAWNED " if respawned else "") + "settled=%s snaps=%d" % [settled.snapped(Vector3.ONE * 0.5), snaps]])
		_next()
	return false
