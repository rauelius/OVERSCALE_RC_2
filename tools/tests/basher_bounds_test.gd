extends SceneTree
## (Nov 21, Rauel: "I've landed outside the play area with no way of getting
## back in") Basher Park:
##   1. on the ground just past the fence line (inside the 3 m grace strip,
##      where a car could be stuck behind the fence) -> the drone within 3.5 s
##   2. BACK held 1 s anywhere -> the drone
##   timeout 300 $G --headless --path . --fixed-fps 60 -s tools/tests/basher_bounds_test.gd
## env PARK (default daffodil). Ends "BASHER_BOUNDS_RESULT failed=n".
const RescueDrone := preload("res://scripts/rescue_drone.gd")
var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _secs(s: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < s * 1000.0:
		await process_frame


func _initialize() -> void:
	OS.set_environment("INTRO", "0")
	var park := OS.get_environment("PARK") if OS.has_environment("PARK") else "daffodil"
	var main := (load("res://scenes/basher/%s.tscn" % park) as PackedScene).instantiate()
	root.add_child(main)
	var mgr: Node = null
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 30000:
		await process_frame
		mgr = get_first_node_in_group("stunt_manager")
		if mgr and bool(mgr.get("running")):
			break
	await _secs(1.0)
	var car := mgr.get("car") as RCCar
	var fence: PackedVector2Array = mgr.get("bounds_polygon")
	var c := Vector2.ZERO
	for p in fence:
		c += p
	c /= float(fence.size())
	var a := fence[0]
	var b := fence[1]
	var m := (a + b) * 0.5
	var out := (m - c).normalized()
	var spot2 := m + out * 1.5
	var spot := Vector3(spot2.x, car.global_position.y + 30.0, spot2.y)
	var deck := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(6, 1, 6)
	cs.shape = bx
	deck.add_child(cs)
	root.add_child(deck)
	deck.global_position = spot - Vector3(0, 0.5, 0)
	_ok(mgr.call("in_bounds", spot) and float(mgr.call("inset", spot)) < 3.0, "the test spot is past the fence line, in the grace strip (%.1f m in)" % float(mgr.call("inset", spot)))
	car.global_position = spot + Vector3.UP * 0.8
	car.velocity = Vector3.ZERO
	var n := 0
	while not RescueDrone.busy(car) and n < 60 * 5:
		await physics_frame
		n += 1
	var took := n / 60.0   # (game time: --fixed-fps 60)
	_ok(RescueDrone.busy(car) and took > 2.0, "past the fence on the ground: the drone after %.1f s" % took)
	var t1 := Time.get_ticks_msec()
	while RescueDrone.busy(car) and Time.get_ticks_msec() - t1 < 8000:
		await process_frame
	_ok(float(mgr.call("inset", car.global_position)) >= 3.0, "...put back inside the fence")
	await _secs(3.0)
	Input.action_press(car.input_prefix + "reset")
	n = 0
	while not RescueDrone.busy(car) and n < 60 * 2:
		await physics_frame
		n += 1
	Input.action_release(car.input_prefix + "reset")
	took = n / 60.0
	_ok(RescueDrone.busy(car) and took >= 0.9, "BACK held: the drone after %.1f s" % took)
	print("BASHER_BOUNDS_RESULT failed=%d" % fails)
	quit(1 if fails > 0 else 0)
