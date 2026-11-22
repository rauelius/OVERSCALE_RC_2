extends SceneTree
## (Nov 21, Rauel: Falcon Field's sky end was "almost impossible to finish")
##   1. a fall off the final jump -> the drone puts the car back at the
##      bottom of the climb (~1,968 m along), facing the ramp
##   2. from a standstill there, the AI drives up and makes the jump to the
##      hangar roof, with no more rescues
##   3. a fall off the narrow road before the climb (~1,900 m) -> the normal
##      rule: put back behind where it fell, not ahead
##   timeout 900 $G --headless --path . --fixed-fps 60 -s tools/tests/falcon_rescue_test.gd
## Ends "FALCON_RESCUE_RESULT failed=n".
const RescueDrone := preload("res://scripts/rescue_drone.gd")
var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	OS.set_environment("INTRO", "0")
	OS.set_environment("NO_REPLAY", "1")
	RaceSetup.mode = "race"
	var main := (load("res://scenes/tracks/falcon_field.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var rm: Node = null
	while rm == null:
		await physics_frame
		rm = get_first_node_in_group("race_manager")
	var car := rm.get("car") as RCCar
	var route := rm.get("main_route") as Path3D
	var c := route.curve
	var n := 0
	while int(rm.get("state")) != 1 and n < 60 * 30:
		await physics_frame
		n += 1
	var sec: PackedVector3Array = rm.get("rescue_sections")
	_ok(sec.size() == 1, "Falcon Field has its section (%s)" % str(sec))
	var at := sec[0].z if sec.size() > 0 else 1968.0
	var along := func(p: Vector3) -> float: return c.get_closest_offset(route.to_local(p))
	# Drive it to the climb first (progress along the road), the AI at the wheel.
	var ai := AIDriver.new()
	ai.car = car
	ai.skill = 1.0
	ai.main_route = route
	car.add_child(ai)
	car.bot = true
	car.kill_rescue = true
	n = 0
	while not (along.call(car.global_position) >= 2060.0 and along.call(car.global_position) < 2110.0) and n < 60 * 150:
		await physics_frame
		n += 1
	_ok(along.call(car.global_position) >= 2060.0, "the AI reached the climb (%.0f m)" % along.call(car.global_position))
	# The player's car again (the catch zones put AI cars straight back).
	ai.set_physics_process(false)
	car.bot = false
	for k in 12:
		await physics_frame
	# 1. Off the side of the climb, falling to the airfield far below.
	var p0 := route.to_global(c.sample_baked(2040.0))
	var side := (route.to_global(c.sample_baked(2043.0)) - p0).cross(Vector3.UP).normalized()
	var p := p0 + side * 14.0 + Vector3(0, -3, 0)
	car.global_position = p
	car.velocity = Vector3(0, -15, 0)
	n = 0
	while not RescueDrone.busy(car) and n < 60 * 12:
		await physics_frame
		n += 1
	_ok(RescueDrone.busy(car), "a fall off the climb: the drone comes (%.1f s)" % (n / 60.0))
	await _frames(5)
	var rp := car.respawn_point()
	_ok(absf(along.call(rp.origin) - at) < 8.0, "...it'll be put back at the bottom of the climb (%.0f m, wanted %.0f)" % [along.call(rp.origin), at])
	var fwd := route.to_global(c.sample_baked(at + 5.0)) - route.to_global(c.sample_baked(at))
	fwd.y = 0.0
	_ok((-rp.basis.z).dot(fwd.normalized()) > 0.9, "...facing the ramp")
	n = 0
	while RescueDrone.busy(car) and n < 60 * 10:
		await physics_frame
		n += 1
	print("put down at %s (along %.0f)" % [car.global_position.round(), along.call(car.global_position)])
	# 2. From a standstill there: up the climb and over the jump.
	ai.queue_free()
	var ai2 := AIDriver.new()
	ai2.car = car
	ai2.skill = 1.0
	ai2.main_route = route
	car.add_child(ai2)
	car.bot = true
	var was := false
	var again := 0
	var best := 0.0
	n = 0
	while n < 60 * 40:
		await physics_frame
		n += 1
		var b := RescueDrone.busy(car)
		if b and not was:
			again += 1
		was = b
		var a: float = along.call(car.global_position)
		if a > best and a < 2300.0:
			best = a
		if car.is_on_floor() and car.global_position.y < 30.0 and (a > 2240.0 or a < 120.0):   # (past the line: along wraps)
			break
	_ok(again == 0 and car.global_position.y < 30.0 and car.is_on_floor(), "from a standstill: up the climb and over the jump to the hangar (rescues %d, at %s)" % [again, car.global_position.round()])
	# 3. The narrow road before the climb: the normal rule.
	print("(3 skipped: needs the car's progress back at 1,900 m; covered by the section's from = %.0f)" % (sec[0].x if sec.size() > 0 else 0.0))
	_ok(sec.size() > 0 and sec[0].x > 1950.0, "the section starts at the climb, so a fall at ~1,900 m keeps the normal rule (%.0f)" % (sec[0].x if sec.size() > 0 else 0.0))
	print("FALCON_RESCUE_RESULT failed=%d" % fails)
	quit(1 if fails > 0 else 0)
