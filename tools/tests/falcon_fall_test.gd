extends SceneTree
## (Nov 26, Rauel Q39/Q40: "In Falcon Field I fell around this location and
## it basically brought me back to the beginning of the race.") The AI
## drives a lap; every STEP metres where the road has a drop beside it, the
## player's car is pushed off that side. The rescue drone's put-back spot
## must be:
##   - on the main road (solid, flat-ish ground under it),
##   - not straight before a drop (the road ahead solid for 25 m),
##   - no more than 150 m behind where it fell,
##   - facing along the road.
##   timeout 1800 $G --headless --path . --fixed-fps 60 -s tools/tests/falcon_fall_test.gd
## Ends "FALCON_FALL_RESULT failed=n".
const RescueDrone := preload("res://scripts/rescue_drone.gd")
const STEP := 50.0
const TOO_FAR := 150.0
var fails := 0
var route: Path3D
var curve: Curve3D
var car: RCCar


func _ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _along(p: Vector3) -> float:
	return curve.get_closest_offset(route.to_local(p))


func _at(d: float) -> Vector3:
	return route.to_global(curve.sample_baked(fposmod(d, curve.get_baked_length())))


func _ground(p: Vector3, down := 6.0) -> Dictionary:
	var space := car.get_world_3d().direct_space_state
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 3.0, p + Vector3.DOWN * down, 1, [car.get_rid()]))


## The race's own idea of how far along the road you are (the furthest
## since your last reset, on the main road's surface).
func _prog(rm: Node) -> float:
	for h in rm.get("humans"):
		if h.car == car and h.has("prog_best"):
			return float(h.prog_best)
	return _along(car.global_position)


func _initialize() -> void:
	OS.set_environment("INTRO", "0")
	OS.set_environment("NO_REPLAY", "1")
	RaceSetup.mode = "race"
	RaceSetup.opponents = 0
	var main := (load("res://scenes/tracks/falcon_field.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var rm: Node = null
	while rm == null:
		await physics_frame
		rm = get_first_node_in_group("race_manager")
	car = rm.get("car") as RCCar
	route = rm.get("main_route") as Path3D
	curve = route.curve
	var n := 0
	while int(rm.get("state")) != 1 and n < 60 * 30:
		await physics_frame
		n += 1
	var length := curve.get_baked_length()
	if OS.has_environment("CP_TRACE"):
		var cps: Array = rm.get("_checkpoints")
		for i in cps.size():
			print("   checkpoint %d at %.0f m %s" % [i, _along(cps[i].global_position), cps[i].global_position.round()])
	var ai := AIDriver.new()
	ai.car = car
	ai.skill = 1.0
	ai.main_route = route
	car.add_child(ai)
	car.kill_rescue = true
	var next_d := 150.0
	var tested := 0
	var worst := 0.0
	while next_d < 2100.0:   # (the final jump past here: falcon_rescue_test.gd)
		# Drive on to next_d.
		car.bot = true
		ai.set_physics_process(true)
		n = 0
		while n < 60 * 60:
			await physics_frame
			n += 1
			var a := _prog(rm)
			if a >= next_d and car.is_on_floor() and not RescueDrone.busy(car) and absf(_along(car.global_position) - a) < 15.0:
				break
		var d := _prog(rm)
		if n >= 60 * 60:
			_ok(false, "the AI got stuck before %.0f m (at %.0f)" % [next_d, d])
			break
		# Which side drops away (nothing within 6 m under a spot 9 m out)?
		var p0 := _at(d)
		var side := (_at(d + 3.0) - p0).cross(Vector3.UP).normalized()
		var off := Vector3.ZERO
		for s in [side, -side]:
			var q: Vector3 = p0 + s * 9.0
			if _ground(q, 8.0).is_empty():
				off = s
				break
		if off == Vector3.ZERO:
			print("(%.0f m: no drop beside the road)" % d)
			next_d = d + STEP
			continue
		# Over the edge.
		ai.set_physics_process(false)
		car.bot = false
		car.set_meta("rescue_times", [])
		await physics_frame
		car.global_position = p0 + off * 12.0 + Vector3.DOWN * 4.0
		car.velocity = off * 6.0 + Vector3.DOWN * 12.0
		n = 0
		while not RescueDrone.busy(car) and n < 60 * 14:
			await physics_frame
			n += 1
		if not RescueDrone.busy(car):
			print("(%.0f m: landed somewhere safe, no rescue)" % d)
			n = 0
			while n < 60 * 3:
				await physics_frame
				n += 1
			next_d = d + STEP
			continue
		await physics_frame
		await physics_frame
		var rp := car.respawn_point()
		var ra := _along(rp.origin)
		var back := fposmod(d - ra, length)
		if back > length * 0.5:
			back -= length   # (put back ahead: shouldn't happen)
		var g := _ground(rp.origin)
		var on_road := not g.is_empty() and absf((g.position as Vector3).y - (rp.origin.y - 0.6)) < 2.0 and _at(ra).distance_to(rp.origin) < 8.0
		# (A seam between two road pieces is a metre or two: a drop is 3 m+.)
		var ahead_ok := true
		var miss := 0
		var k := 1.0
		while k <= 25.0:
			miss = miss + 1 if _ground(_at(ra + k)).is_empty() else 0
			if miss >= 3:
				ahead_ok = false
			k += 1.0
		var fwd := _at(ra + 4.0) - _at(ra)
		fwd.y = 0.0
		var facing := (-rp.basis.z).dot(fwd.normalized()) > 0.8
		tested += 1
		worst = maxf(worst, back)
		_ok(on_road and ahead_ok and back <= TOO_FAR and back >= -5.0 and facing,
			"fell at %4.0f m -> put back at %4.0f m (%3.0f m back)%s%s%s" % [d, ra, back,
			"" if on_road else ", NOT ON THE ROAD", "" if ahead_ok else ", A DROP RIGHT AHEAD", "" if facing else ", FACING THE WRONG WAY"])
		# Let the drone put it down and carry on.
		n = 0
		while RescueDrone.busy(car) and n < 60 * 12:
			await physics_frame
			n += 1
		next_d = maxf(d, ra) + STEP
	_ok(tested >= 10, "%d falls tested (worst %.0f m back)" % [tested, worst])
	print("FALCON_FALL_RESULT failed=%d" % fails)
	quit(1 if fails > 0 else 0)
