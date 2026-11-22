extends SceneTree
## (Nov 21, Rauel, design/nov21-batch3.md) Basher Park:
##   1. boosting on the ground: the camera pulls back racing's 1.4 m, with
##      racing's boost shake; in the air it eases back in
##   2. the 25,000+ quake: a ground ripple mesh appears, rolls out and is
##      gone after; the old ring doesn't roll out
##   timeout 300 $G --headless --path . --fixed-fps 60 -s tools/tests/basher_cam_quake_test.gd
## Ends "BASHER_CAM_QUAKE_RESULT failed=n".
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
	var main := (load("res://scenes/basher/meriden_skatepark.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var mgr: Node = null
	var n := 0
	while n < 60 * 60:
		await physics_frame
		n += 1
		mgr = get_first_node_in_group("stunt_manager")
		if mgr and bool(mgr.get("running")):
			break
	await _frames(30)
	var car := mgr.get("car") as RCCar
	var cam := mgr.get("camera") as Camera3D
	_ok(bool(cam.get("ground_boost_pull")) and is_equal_approx(float(cam.get("distance")), 4.6), "Basher's camera: close (4.6 m) with the ground pull-back on")
	# 1. Ground boost.
	car._set_boost(100.0)
	Input.action_press(car.input_prefix + "accelerate")
	Input.action_press(car.input_prefix + "boost")
	var shook := 0.0
	var on_t := 0.0
	var pull := 0.0
	for i in 70:
		await physics_frame
		shook = maxf(shook, float(cam.get("_shake")))
		if not car.is_on_floor():
			break
		if car.is_turbo():
			on_t += 1.0 / 60.0
			pull = float(cam.get("_boost_pull"))
	var want := minf(1.4, 1.6 * on_t)
	_ok(on_t > 0.3, "boosting on the ground (%.2f s before leaving the deck)" % on_t)
	_ok(absf(pull - want) < 0.15, "the camera pulls back at racing's rate (%.2f m after %.2f s; racing's 1.6 m/s up to 1.4 m)" % [pull, on_t])
	_ok(shook > 0.04, "with racing's boost shake (%.2f)" % shook)
	Input.action_release(car.input_prefix + "boost")
	Input.action_release(car.input_prefix + "accelerate")
	await _frames(120)
	_ok(float(cam.get("_boost_pull")) < 0.1, "...and eases back in after (%.2f)" % float(cam.get("_boost_pull")))
	# In the air with boost: no pull-back.
	car.global_position += Vector3.UP * 12.0
	car.velocity = Vector3.ZERO
	Input.action_press(car.input_prefix + "boost")
	await _frames(40)
	_ok(not car.is_on_floor() and float(cam.get("_boost_pull")) < 0.3, "boosting in the air: no pull-back (%.2f)" % float(cam.get("_boost_pull")))
	Input.action_release(car.input_prefix + "boost")
	await _frames(120)
	# 2. The quake.
	var q := QuakeRipple.spawn(car.get_parent(), car.global_position, cam)
	await _frames(15)
	var mi: MeshInstance3D = q._mesh
	_ok(mi.mesh != null and mi.mesh.get_surface_count() > 0, "the ground ripples (%d surfaces)" % (mi.mesh.get_surface_count() if mi.mesh else 0))
	var ab := mi.mesh.get_aabb() if mi.mesh else AABB()
	_ok(ab.size.y > 0.5 and ab.size.y < 4.0, "...about 1 m high over the ground (%.2f m tall incl. slope)" % ab.size.y)
	await _frames(30)
	var ab2 := mi.mesh.get_aabb() if mi.mesh else AABB()
	_ok(ab2.size.x > ab.size.x, "...rolling out (%.0f -> %.0f m across)" % [ab.size.x, ab2.size.x])
	await _frames(60 * 3)
	_ok(not is_instance_valid(q), "...and gone after")
	var show_src := FileAccess.get_file_as_string("res://scripts/stunt/big_combo_show.gd")
	_ok(show_src.contains("QuakeRipple.spawn("), "the 25,000+ landing uses the quake, not the ring")
	print("BASHER_CAM_QUAKE_RESULT failed=%d" % fails)
	quit(1 if fails > 0 else 0)
