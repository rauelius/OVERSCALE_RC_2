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
		var k := SocRig.DODGE_IMPULSE * 0.7
		_ok(car.velocity.y > k and car.velocity.z < -k and absf(car.velocity.y + car.velocity.z) < 0.01, "pitched dodge follows the car in three dimensions")
		rig.reset_motion()
		_ok(rig._dodge_left == 0 and car._yaw_rate == 0 and rig._pitch_rate == 0 and not rig.in_dodge(), "kickoff/reset clears angular and dodge state")
		# Oct 11 (Rauel's write-ups): a dodge is a one-tick burst plus a fixed
		# full turn; boost along the nose is capped there, the burst isn't.
		car.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 12, 0))
		car.velocity = Vector3(0, 0, -SocRig.BOOST_BASE)
		rig._dodge(Vector2(0.1, 0.9))
		_ok(car.velocity.length() > SocRig.BOOST_BASE + SocRig.DODGE_IMPULSE - 0.01, "a dodge at top speed bursts past the boost cap (%.1f)" % car.velocity.length())
		var ticks := 0
		var mid_up := 1.0
		var want_ticks := roundi(SocRig.DODGE_TIME * 60.0)
		while rig.in_dodge() and ticks < 60:
			rig._dodge_step(1.0 / 60.0)
			ticks += 1
			if ticks == want_ticks / 2:
				mid_up = car.global_basis.y.y
		_ok(ticks >= want_ticks - 1 and ticks <= want_ticks + 1 and mid_up < -0.9 and car.global_basis.y.y > 0.999 and (-car.global_basis.z).z < -0.999, "forward dodge: one full forward turn in %.2f s (upside down halfway, %d ticks)" % [SocRig.DODGE_TIME, ticks])
		_ok(absf(car.global_position.y + 0.4 * car.global_basis.y.y - 12.4) < 0.01, "the dodge turns the car about its middle")
		rig.reset_motion()
		car.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 12, 0))
		car.velocity = Vector3(0, 0, -10)
		car._bot_now = {}
		rig._dodge(Vector2(0, 1))
		for tick in 5:
			rig._dodge_step(1.0 / 60.0)
		var turned := rig._dodge_turned
		car._bot_now = {"pitch_up": 1.0}
		rig._dodge_step(1.0 / 60.0)
		_ok(not rig.in_dodge() and absf(rig._dodge_turned - turned) < 0.001 and car.velocity.z < -17.9, "stick pulled back early cancels the turn, keeps the burst")
		car._bot_now = {}
		rig.reset_motion()
		var booms := [0]
		rig.sonic_boom.connect(func(): booms[0] += 1)
		car.global_basis = Basis.IDENTITY
		car.is_boosting = true
		car.speed = SocRig.BOOST_BASE
		car.velocity = Vector3(0, 0, -SocRig.BOOST_BASE)
		rig._update_supersonic(true)
		rig._update_supersonic(true)
		_ok(rig.is_supersonic() and booms[0] == 1, "boosting up to top speed goes supersonic with one sonic boom")
		car.is_boosting = false
		car.velocity = Vector3(0, 0, -SocRig.BOOST_BASE * 0.96)
		rig._update_supersonic(true)
		_ok(rig.is_supersonic(), "supersonic holds just under top speed")
		car.velocity = Vector3(0, 0, -SocRig.BOOST_BASE * 0.94)
		rig._update_supersonic(true)
		_ok(not rig.is_supersonic(), "supersonic ends below 95% of top speed")
		rig.reset_motion()
		car.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 10, 0))
		car.velocity = Vector3(1, 0, 45)
		mgr.ball._cool.clear()
		var graze := mgr.ball._contact(car, Vector3(2, 10.45, 0), Vector3.ZERO)
		_ok((graze.velocity as Vector3).x < 3.0, "fast sideways grazing touch remains a small nudge")
		car.velocity = Vector3(30, 0, 0)
		mgr.ball._cool.clear()
		var shot := mgr.ball._contact(car, Vector3(2, 10.45, 0), Vector3.ZERO)
		_ok((shot.velocity as Vector3).x > 40, "direct closing contact still produces a strong shot")
		# Oct 13 (Rauel): a forward flip's weight pushes the car on. Oct 14:
		# every finished flip adds a little boost.
		for want in [[Vector2(0, 1), SocRig.FLIP_WEIGHT_PUSH, SocRig.FLIP_BOOST, "forward"], [Vector2(1, 0), 0.0, SocRig.FLIP_BOOST, "side"], [Vector2(0, -1), 0.0, SocRig.FLIP_BOOST, "back"]]:
			rig.reset_motion()
			car.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 12, 0))
			car.velocity = Vector3.ZERO
			car._set_boost(20.0)
			rig._dodge(want[0])
			var burst := Vector2(car.velocity.x, car.velocity.z).length()
			var n := 0
			while rig.in_dodge() and n < 60:
				rig._dodge_step(1.0 / 60.0)
				n += 1
			var gain := Vector2(car.velocity.x, car.velocity.z).length() - burst
			_ok(absf(gain - float(want[1])) < 0.01 and absf(car.boost - 20.0 - float(want[2])) < 0.01, "%s flip: weight push +%.1f m/s, boost +%.0f" % [want[3], gain, car.boost - 20.0])
		rig.reset_motion()
		# Oct 13 (Rauel): boosting next to the ball blows it away (behind the
		# car most), and a sonic boom's shockwave knocks it.
		car.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 10, 0))
		var tail := mgr.ball.blast_from(car, Vector3(0, 10.45, 3.6))
		var side := mgr.ball.blast_from(car, Vector3(3.6, 10.45, 0))
		var front := mgr.ball.blast_from(car, Vector3(0, 10.45, -3.6))
		var far := mgr.ball.blast_from(car, Vector3(0, 10.45, 9.0))
		_ok(tail.z > 10.0 and side.x > 0.5 and side.length() < tail.length() * 0.5 and front == Vector3.ZERO and far == Vector3.ZERO, "boost exhaust pushes the ball: behind %.1f, beside %.1f, ahead 0, far 0 (m/s each second)" % [tail.length(), side.length()])
		var near_kick := mgr.ball.shockwave_kick(car, Vector3(3.0, 10.45, 0))
		var far_kick := mgr.ball.shockwave_kick(car, Vector3(12.0, 10.45, 0))
		_ok(near_kick.x > 3.0 and near_kick.y > 0.0 and far_kick == Vector3.ZERO, "sonic boom shockwave knocks a nearby ball away (%.1f m/s), not a far one" % near_kick.length())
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
