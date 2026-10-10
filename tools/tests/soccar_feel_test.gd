extends SceneTree
## Reference-informed behavior checks; run like soccar_regression.gd.
var main: Node
var frame := 0
var fails := 0

func _initialize() -> void:
	SocManager.practice = true
	main = load("res://scenes/soccar/trinity.tscn").instantiate()
	root.add_child(main)

func _ok(condition: bool, label: String) -> void:
	print(("PASS " if condition else "FAIL ") + label)
	if not condition:
		fails += 1

func _physics_process(_delta: float) -> bool:
	frame += 1
	if frame == 30:
		var mgr: SocManager = main.get_node("SocManager")
		mgr.set_physics_process(false)
		var car := mgr.human
		var rig: SocRig = mgr.rigs[car]
		car.set_physics_process(false)
		rig.set_physics_process(false)
		mgr.ball.set_physics_process(false)
		mgr.ball.freeze = true
		car.bot = true
		car.controls_enabled = true
		car._bot_now = {}
		car.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 10, 0))
		car.velocity = Vector3.ZERO
		car.move_and_slide()
		car.on_magnetic = false
		rig.reset_motion()
		car.speed = 8
		for tick in 60:
			rig.steering_step(1.0, true, 1.0 / 60.0)
		var slow := car._yaw_rate
		car.speed = car.boost_speed
		for tick in 60:
			rig.steering_step(1.0, true, 1.0 / 60.0)
		_ok(car._yaw_rate < slow * 0.7, "boost-speed steering produces a wider turn")
		car._bot_now = {"drift": 1.0}
		car.speed = 15
		car._update_drift(1.0, true, 0.6)
		for tick in 60:
			rig.steering_step(-1.0, true, 1.0 / 60.0)
		_ok(car.is_drifting and car._yaw_rate < -3.0, "powerslide reverses steering without a locked drift direction")
		car._bot_now = {}
		car._update_drift(0.0, true, 1.0 / 60.0)
		_ok(not car.is_drifting and car.speed == 15, "powerslide release does not create a speed kick")
		car.global_basis = Basis.IDENTITY
		car.velocity = Vector3(0, 2, -12)
		var incoming := car.velocity
		car._bot_now = {"pitch_up": 1.0}
		for tick in 15:
			rig.air_pitch_step(1.0 / 60.0)
		_ok((-car.global_basis.z).y > 0.4 and incoming.distance_to(car.velocity) < 0.001, "air pitch rotates the nose without redirecting momentum")
		var rate := rig._pitch_rate
		car._bot_now = {}
		for tick in 30:
			rig.air_pitch_step(1.0 / 60.0)
		_ok(absf(rig._pitch_rate) < rate * 0.02, "released air pitch settles smoothly")
		rig.reset_motion()
		car.global_basis = Basis(Vector3.RIGHT, PI * 0.25)
		car.velocity = Vector3.ZERO
		rig._dodge(Vector2(0, 1))
		_ok(car.velocity.y > 7 and car.velocity.z < -7 and absf(car.velocity.y + car.velocity.z) < 0.01, "pitched dodge follows the car in three dimensions")
		rig.reset_motion()
		_ok(rig._dodge_left == 0 and car._yaw_rate == 0 and rig._pitch_rate == 0, "kickoff/reset clears angular and dodge state")
		car.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 10, 0))
		car.velocity = Vector3(1, 0, 45)
		mgr.ball._cool.clear()
		var graze := mgr.ball._contact(car, Vector3(2, 10.45, 0), Vector3.ZERO)
		_ok((graze.velocity as Vector3).x < 3.0, "fast sideways grazing touch remains a small nudge")
		car.velocity = Vector3(30, 0, 0)
		mgr.ball._cool.clear()
		var shot := mgr.ball._contact(car, Vector3(2, 10.45, 0), Vector3.ZERO)
		_ok((shot.velocity as Vector3).x > 40, "direct closing contact still produces a strong shot")
		var cam := mgr.camera
		cam.set_physics_process(false)
		car.global_transform = Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0, 8, 0))
		car.on_magnetic = true
		mgr.ball.reset_to(Vector3(10, 10, -5))
		cam.snap()
		cam._physics_process(1.0 / 60.0)
		_ok(absf(cam.global_basis.x.y) < 0.001, "camera horizon remains level for a sideways wall car")
		car.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 2, 0))
		car.on_magnetic = false
		mgr.ball.reset_to(Vector3(0, 18, -3))
		cam.snap()
		cam._physics_process(1.0 / 60.0)
		_ok((-cam.global_basis.z).y > 0.3, "ball camera follows high aerial targets")
		var corner := cam._inside(Vector3(50, 12, 42))
		_ok(Vector2(corner.x - 38, corner.z - 30).length() <= 11.01, "camera stays inside rounded corners")
		main.queue_free()
	if frame == 32:
		print("SOCCAR feel: %d failed" % fails)
		quit(1 if fails else 0)
	return false
