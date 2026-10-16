extends SceneTree
## Rauel's Soc-Car notes of Oct 14 (his video): the racing buttons, flips in a
## row, the bigger shockwave that gusts the ball and other cars, the static
## charge (circle at full boost, pull the ball in, carry it, knocked loose by
## an opponent's touch or ram, passed on with the powerslide button), the
## team rosters by the crests and the team-shade paint. A 1v1 at Trinity
## Stadium with the opponent's AI switched off.
## Run: godot --headless --path . --fixed-fps 60 -s res://tools/tests/soccar_static_test.gd
var main: Node
var mgr: SocManager
var car: RCCar
var enemy: RCCar
var rig: SocRig
var ball: SocBall
var f := 0
var fails := 0
var phase := "wait"
var t := 0.0
var charge_time := -1.0
var carry_d: Array = []


func _initialize() -> void:
	SocManager.practice = false
	SocManager.team_size = 1
	main = load("res://scenes/soccar/trinity.tscn").instantiate()
	root.add_child(main)


func _ok(c: bool, what: String) -> void:
	print(("PASS  " if c else "FAIL  ") + what)
	if not c:
		fails += 1


func _go(p: String) -> void:
	phase = p
	t = 0.0


func _physics_process(delta: float) -> bool:
	f += 1
	t += delta
	match phase:
		"wait":
			if f < 20:
				return false
			mgr = main.get_node("SocManager")
			car = mgr.human
			rig = mgr.rigs[car]
			ball = mgr.ball
			for c in mgr.cars:
				if c != car:
					enemy = c
			var ai := enemy.get_node_or_null("SocAI")
			if ai:
				ai.process_mode = Node.PROCESS_MODE_DISABLED
			enemy.bot_input = {}
			car.bot = true
			_static_checks()
			_go("countdown")
		"countdown":
			enemy.bot_input = {}
			if mgr.state == "play":
				ball.reset_to(Vector3(40, SocBall.RADIUS + 0.1, 34))
				_go("charge")
		"charge":
			car._set_boost(100.0)
			car.bot_input = {"accelerate": 0.6, "drift": 1.0, "steer_left": 1.0}
			if rig.is_charged():
				charge_time = t
				car.bot_input = {}
				_ok(charge_time > SocRig.STATIC_FILL * 0.8 and charge_time < SocRig.STATIC_FILL * 2.0, "circling in a powerslide at full boost builds a static charge (%.1f s)" % charge_time)
				_ok(rig._glow != null and rig._glow.visible, "the car glows while charged")
				_go("settle")
			elif t > 8.0:
				_ok(false, "circling in a powerslide at full boost builds a static charge (boost %d, drifting %s)" % [int(car.boost), car.is_drifting])
				_finish()
		"settle":
			car.bot_input = {"brake": 1.0}
			if t > 0.6:
				car.bot_input = {}
				var at := car.global_transform * Vector3(0, 0.7, -8.0)
				ball.reset_to(Vector3(at.x, SocBall.RADIUS + 0.1, at.z))
				_go("catch")
		"catch":
			if ball.carrier == car:
				_ok(rig.carrying, "a charged car pulls the ball in from %.0f m and it sticks (%.1f s)" % [6.0, t])
				_go("carry")
			elif t > 3.0:
				_ok(false, "a charged car pulls the ball in and it sticks (ball %.1f m away)" % ball.global_position.distance_to(car.global_transform * SocBall.CARRY))
				_finish()
		"carry":
			car.bot_input = {"accelerate": 1.0}
			carry_d.append(ball.global_position.distance_to(car.global_transform * SocBall.CARRY))
			if t > 2.0:
				var worst := 0.0
				for d: float in carry_d:
					worst = maxf(worst, d)
				_ok(ball.carrier == car and worst < 2.0, "it stays on the nose while driving (2 s at speed, worst %.2f m off)" % worst)
				_ok(not rig._glow.visible or rig.static_left > 0.0, "the charge holds while carrying (%.1f s left)" % rig.static_left)
				# (Oct 15, WheelBall tackles: only a boosted hit can knock it
				# loose, and then by chance; wheelball_rules_test has the odds.)
				var to_car := car.global_position - enemy.global_position
				to_car.y = 0.0
				enemy.velocity = to_car.normalized() * SocRig.BOOST_BASE
				mgr._boost_ago[enemy] = 9.0
				mgr._on_rammed(enemy, car, SocBall.KNOCK_CLOSING + 4.0)
				_ok(ball.carrier == car and rig.carrying, "an opponent ramming the carrier without boost doesn't knock it loose")
				mgr._boost_ago[enemy] = 0.0
				mgr.fumble_roll = 0.0
				mgr._on_rammed(enemy, car, SocRig.BOOST_BASE)
				mgr.fumble_roll = -1.0
				_ok(ball.carrier == null and not rig.is_charged() and not rig.carrying, "an opponent ramming the carrier boosting (a tackle) knocks it loose and ends the charge")
				_go("recharge_pass")
		"recharge_pass":
			car.bot_input = {}
			if t > 1.4:     # (past the no-catch time)
				rig.static_left = SocRig.STATIC_TIME
				rig.static_charge = 1.0
				var at := car.global_transform * SocBall.CARRY
				ball.reset_to(at)
				_go("pass_wait")
		"pass_wait":
			if ball.carrier == car and t > 0.5:
				car.bot_input = {"drift": 1.0}
				_go("passed")
			elif t > 2.0:
				_ok(false, "caught again for the pass")
				_finish()
		"passed":
			if t > 0.1:
				car.bot_input = {}
				var rel := ball.linear_velocity - car.velocity
				_ok(ball.carrier == null and rel.dot(-car.global_basis.z) > 15.0, "the powerslide button passes it on, off the nose (%.1f m/s)" % rel.dot(-car.global_basis.z))
				_go("touch_setup")
		"touch_setup":
			if t > 1.4:
				rig.static_left = SocRig.STATIC_TIME
				rig.static_charge = 1.0
				ball.reset_to(car.global_transform * SocBall.CARRY)
				_go("touch_wait")
		"touch_wait":
			if ball.carrier == car and t > 0.3:
				var p := ball.global_position + (-car.global_basis.z) * 2.0
				enemy.global_transform = Transform3D(car.global_basis.rotated(Vector3.UP, PI), Vector3(p.x, car.global_position.y, p.z))
				enemy.velocity = Vector3.ZERO
				_go("touched")
			elif t > 2.0:
				_ok(false, "caught again for the touch")
				_finish()
		"touched":
			if t > 0.2:
				_ok(ball.carrier == null and not rig.is_charged(), "another car touching the ball knocks it loose")
				_gust_checks()
				_finish()
	return false


func _static_checks() -> void:
	_ok(car.action_map.is_empty(), "Soc-Car uses Racing's buttons (boost on X, powerslide on LB / RB)")
	# The team rosters by the crests.
	var blue: String = (mgr.hud._team_l[0] as Label).text
	var orange: String = (mgr.hud._team_l[1] as Label).text
	_ok(blue.contains("(YOU)") and orange.length() > 1, "the HUD names each team's drivers (%s | %s)" % [blue.replace("\n", ", "), orange.replace("\n", ", ")])
	# Team-shade paint.
	var chase := Color(0.040, 0.110, 0.330)
	var on_blue := SocManager.team_paint(chase, 0)
	var on_orange := SocManager.team_paint(chase, 1)
	var grey := SocManager.team_paint(Color(0.58, 0.56, 0.54), 1)
	_ok(on_blue.h > 0.55 and on_blue.h < 0.7 and absf(on_blue.v - chase.v) < 0.02, "a blue car stays its own blue on the blue team (h %.2f)" % on_blue.h)
	_ok((on_orange.h > 0.95 or on_orange.h < 0.09) and on_orange.v < 0.45, "on the orange team it turns a dark red, burgundy (h %.2f v %.2f)" % [on_orange.h, on_orange.v])
	_ok((grey.h > 0.95 or grey.h < 0.09) and grey.s >= 0.6, "a grey car takes the team colour")
	var hb := car.paint_color.h
	var he := enemy.paint_color.h
	_ok(hb > 0.54 and hb < 0.7 and (he > 0.96 or he < 0.09), "every car wears its team's colour (you %.2f, them %.2f)" % [hb, he])
	# Flips in a row.
	rig.set_physics_process(false)
	car.set_physics_process(false)
	var keep := car.global_transform
	car.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 14, 0))
	car.velocity = Vector3.ZERO
	car._set_boost(20.0)
	rig.reset_motion()
	rig._dodge(Vector2(0, 1))
	var first := car.velocity.length()
	var n := 0
	while rig.in_dodge() and n < 80:
		rig._dodge_step(1.0 / 60.0)
		n += 1
	_ok(absf(car.boost - 20.0 - SocRig.FLIP_BOOST) < 0.01, "a flip adds a little boost (+%.0f)" % (car.boost - 20.0))
	car.velocity = Vector3.ZERO
	var before := rig.chained_flips
	rig._dodge(Vector2(1, 0))
	_ok(rig.chained_flips == before + 1 and car.velocity.length() > first + SocRig.CHAIN_BURST - 0.01, "the second flip in a row bursts harder (%.1f vs %.1f m/s)" % [car.velocity.length(), first])
	while rig.in_dodge():
		rig._dodge_step(1.0 / 60.0)
	rig.reset_motion()
	car.global_transform = keep
	car.velocity = Vector3.ZERO
	rig.set_physics_process(true)
	car.set_physics_process(true)


func _gust_checks() -> void:
	var near := ball.shockwave_kick(car, car.global_position + Vector3(0, 0.45, 3.0))
	var far := ball.shockwave_kick(car, car.global_position + Vector3(0, 0.45, 9.5))
	_ok(near.length() > 8.0 and far.length() < near.length() * 0.3, "the shockwave knocks a close ball hard, a far one gently (%.1f / %.1f m/s)" % [near.length(), far.length()])
	enemy.global_position = car.global_position + car.global_basis.x * 4.0
	enemy.external_velocity = Vector3.ZERO
	rig._boom()
	_ok(enemy.external_velocity.length() > 5.0, "the shockwave's gust shoves a car nearby (%.1f m/s)" % enemy.external_velocity.length())


func _finish() -> void:
	print("SOCCAR STATIC: %d failed" % fails)
	quit(1 if fails else 0)
