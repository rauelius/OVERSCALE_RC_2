extends SceneTree
## (Nov 21, Rauel: "in both Basher-Park and BattlesVille I've landed outside
## the play area with no way of getting back in") BattlesVille:
##   1. on the ground far outside the arena (a test deck past its edge) ->
##      put back inside within 2 s, no damage
##   2. near the edge but not that far: left alone; the reset button held
##      1 s -> put back inside
##   timeout 300 $G --headless --path . --fixed-fps 60 -s tools/tests/battle_bounds_test.gd
## env ARENA (default washington_park). Ends "BATTLE_BOUNDS_RESULT failed=n".
var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _secs(s: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < s * 1000.0:
		await process_frame


func _deck(at: Vector3) -> void:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(30, 1, 30)
	cs.shape = bx
	b.add_child(cs)
	root.add_child(b)
	b.global_position = at - Vector3(0, 0.5, 0)


func _initialize() -> void:
	var arena := OS.get_environment("ARENA") if OS.has_environment("ARENA") else "washington_park"
	var main := (load("res://scenes/battle/%s.tscn" % arena) as PackedScene).instantiate()
	root.add_child(main)
	var mgr: Node = null
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 30000:
		await process_frame
		mgr = main.get_node_or_null("BattleManager")
		if mgr and not (mgr.get("cars") as Array).is_empty() and (mgr.get("player") as RCCar).controls_enabled:
			break
	var car := mgr.get("player") as RCCar
	var rig := car.battle as BattleRig
	for c in mgr.get("cars"):
		if c != car:
			(c as RCCar).controls_enabled = false
			(c as RCCar).global_position += Vector3(0, -500, 0)   # (out of the way)
			(c as RCCar).set_physics_process(false)
	await _secs(2.0)   # (safe spots inside)
	rig.area_distance(car.global_position)
	# The arena point farthest from the middle, and outward from it.
	var pts: PackedVector3Array = BattleRig._area_pts
	var mid := Vector3.ZERO
	for p in pts:
		mid += p
	mid /= float(pts.size())
	var edge := pts[0]
	for p in pts:
		if Vector2(p.x - mid.x, p.z - mid.z).length() > Vector2(edge.x - mid.x, edge.z - mid.z).length():
			edge = p
	var out := Vector3(edge.x - mid.x, 0, edge.z - mid.z).normalized()
	# 1. Far out.
	var far := edge + out * (BattleRig.AREA_FAR + 30.0)
	_deck(far)
	var hp := rig.health
	car.global_position = far + Vector3.UP * 0.8
	car.velocity = Vector3.ZERO
	await _secs(0.3)
	_ok(rig.area_distance(far) > BattleRig.AREA_FAR, "the test deck is outside the arena (%.0f m from it)" % rig.area_distance(far))
	await _secs(2.0)
	_ok(rig.area_distance(car.global_position) <= BattleRig.AREA_NEAR + 2.0, "thrown out: put back inside (%.1f m from the arena)" % rig.area_distance(car.global_position))
	_ok(is_equal_approx(rig.health, hp), "...with no damage (%.0f -> %.0f)" % [hp, rig.health])
	# 2. Near the edge.
	await _secs(1.0)
	var near := edge + out * (BattleRig.AREA_NEAR + 14.0)
	_deck(near)
	car.global_position = near + Vector3.UP * 0.8
	car.velocity = Vector3.ZERO
	await _secs(2.0)
	var d := rig.area_distance(car.global_position)
	_ok(d > BattleRig.AREA_NEAR and d < BattleRig.AREA_FAR, "near the edge: left alone (%.1f m)" % d)
	Input.action_press(car.input_prefix + "reset")
	await _secs(1.4)
	Input.action_release(car.input_prefix + "reset")
	await _secs(0.3)
	_ok(rig.area_distance(car.global_position) <= BattleRig.AREA_NEAR + 2.0, "reset held 1 s: put back inside (%.1f m)" % rig.area_distance(car.global_position))
	print("BATTLE_BOUNDS_RESULT failed=%d" % fails)
	quit(1 if fails > 0 else 0)
