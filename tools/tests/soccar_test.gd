extends SceneTree
## Soc-Car in Trinity Stadium, headless.
## PART=moves (default): practice mode, your car driven by script:
##   1. drive at the ball from the kickoff: it's hit, and goes
##   2. jump, then jump with the stick forward: a dodge (a burst ahead)
##   3. jump, nose up, boost: flies up (air boost along the nose)
##   4. a powerslide in a circle charges the boost (no pads since Oct 11;
##      practice has unlimited boost, so the test turns that off)
##   5. at the side wall fast: drives up it
##   6. the ball rolled into the orange goal: GOAL
##   7. hold the powerslide button in the air with the stick right: no roll (Nov 20)
## PART=match: a 1v1 (or SIZE=2/3) of AI against AI for SECS seconds:
##   touches, goals, kickoffs, demolitions, the ball never leaves.
var main: Node
var mgr: SocManager
var car: RCCar
var rig: SocRig
var f := 0
var step := 0
var t0 := 0
var part := OS.get_environment("PART") if OS.has_environment("PART") else "moves"
var lines: Array[String] = []
var fails := 0
var touches := 0
var goals := 0
var max_y := 0.0
var v0 := 0.0
var y0 := 0.0
var b0 := Vector3.ZERO
var secs := float(OS.get_environment("SECS")) if OS.has_environment("SECS") else 90.0
var last_score := [0, 0]
var ball_max := 0.0
var jumped_off := -1
var escaped_cars := {}


func _initialize() -> void:
	SocManager.practice = part == "moves"
	SocManager.team_size = int(OS.get_environment("SIZE")) if OS.has_environment("SIZE") else 1
	SocManager.skill = 0.7
	if part == "match":
		OS.set_environment("SOC_AUTOPLAY", "1")
	main = load("res://scenes/soccar/trinity.tscn").instantiate()
	root.add_child(main)


func _press(a: String, on := true) -> void:
	car.bot_input[a] = 1.0 if on else 0.0


func _ok(cond: bool, what: String) -> void:
	lines.append(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		fails += 1


func _physics_process(_d: float) -> bool:
	f += 1
	if f % 300 == 0:
		print("f=%d step=%d state=%s car=%s" % [f, step, mgr.state if mgr else "-", car.global_position.round() if car else "-"])
	if f > (6000 if part == "moves" else int(secs * 60.0) + 600):
		lines.append("TIMEOUT at step %d" % step)
		fails += 1
		return _done()
	if mgr == null:
		mgr = main.get_node_or_null("SocManager") as SocManager
		return false
	if car == null:
		car = mgr.human
		if car == null:
			return false
		rig = car.get_node("SocRig") as SocRig
		if part == "moves":
			car.bot = true
			car.bot_input = {}
		mgr.ball.touched.connect(func(_c): touches += 1)
		if OS.has_environment("SHORT"):
			mgr.time_left = float(OS.get_environment("SHORT"))
		return false
	if part == "match":
		return _match()
	return _moves()


func _match() -> bool:
	for c in mgr.cars:
		if c.visible and (c.global_position.y < -1.0 or absf(c.global_position.x) > SocField.L * 0.5 + SocField.GOAL_D + 3.0 or absf(c.global_position.z) > SocField.W * 0.5 + 3.0):
			if not escaped_cars.has(c.name):
				escaped_cars[c.name] = c.global_position
				lines.append("car out: %s at %s (f=%d)" % [c.name, c.global_position, f])
	ball_max = maxf(ball_max, mgr.ball.linear_velocity.length())
	var bp := mgr.ball.global_position
	if absf(bp.x) > 70.0 or absf(bp.z) > 50.0 or bp.y < -5.0 or bp.y > 30.0:
		lines.append("ball out at %s (f=%d)" % [bp, f])
	if mgr.overtime and not lines.has("OVERTIME"):
		lines.append("OVERTIME")
	if mgr.score[0] != last_score[0] or mgr.score[1] != last_score[1]:
		lines.append("  %.1fs GOAL  %d-%d" % [f / 60.0, mgr.score[0], mgr.score[1]])
		last_score = [mgr.score[0], mgr.score[1]]
	if f % 600 == 0:
		var cs := ""
		for c in mgr.cars:
			cs += " %s%s b%d" % [c.name, c.global_position.round(), int(c.boost)]
		lines.append("  %.0fs state=%s ball=%s touches=%d%s" % [f / 60.0, mgr.state, bp.round(), touches, cs])
	if f > secs * 60.0 or mgr.state == "over":
		lines.append("touches %d, goals %d-%d, ball top speed %.1f, state %s" % [touches, mgr.score[0], mgr.score[1], ball_max, mgr.state])
		_ok(touches >= 10, "the AI plays the ball (%d touches)" % touches)
		_ok(escaped_cars.is_empty(), "active cars stay in the arena")
		_ok(lines.filter(func(l): return l.begins_with("ball out")).is_empty(), "ball stays in the arena")
		return _done()
	return false


func _moves() -> bool:
	if mgr.state == "countdown":
		t0 = f
		return false
	var t := f - t0
	match step:
		0:
			step = 1
			t0 = f
			b0 = mgr.ball.global_position
			_press("accelerate")
		1:
			if touches > 0 or t > 300:
				_ok(touches > 0, "drove into the ball (touch at %.1fs)" % (t / 60.0))
				step = 2
				t0 = f
		2:
			if t == 60:
				var bv := mgr.ball.linear_velocity.length()
				_ok(bv > 12.0, "the ball flies off the hit (%.1f m/s)" % bv)
				_press("accelerate", false)
				car.bot_input = {}
				mgr._kickoff()
				mgr._t = 0.2
				step = 3
		3:
			if mgr.state != "play":
				return false
			# Dodge: run up a little, jump, then jump + stick forward.
			if t0 < f - 200:
				t0 = f
			step = 4
			t0 = f
			_press("accelerate")
		4:
			if t == 50:
				_press("jump")
			elif t == 54:
				_press("jump", false)
			elif t == 66:
				v0 = Vector2(car.velocity.x, car.velocity.z).length()
				_press("jump")
				_press("pitch_down")
			elif t == 70:
				_press("jump", false)
			elif t == 76:
				var v1 := Vector2(car.velocity.x, car.velocity.z).length()
				_ok(v1 > v0 + 4.5, "dodge takeoff kick: %.1f -> %.1f m/s" % [v0, v1])
				_press("pitch_down", false)
			elif t == 130:
				car.bot_input = {}
				step = 5
				t0 = f
		5:
			# Air boost: jump, pull the nose up, boost.
			if t == 1:
				car.global_transform = Transform3D(Basis.IDENTITY, Vector3(-20, 0.6, 0))
				car.freeze()
			elif t == 30:
				_press("jump")
				y0 = car.global_position.y
			elif t > 30 and t < 62 and t % 4 == 2:
				print("  pre t=%d y=%.1f floor=%s nose=%s tp=%.2f pu=%.1f mag=%s ctl=%s" % [t, car.global_position.y, car.is_on_floor(), (-car.global_basis.z).snappedf(0.1), car._trick_pitch, car._strength("pitch_up"), car.on_magnetic, car.controls_enabled])
			elif t == 40:
				_press("jump", false)
				_press("pitch_up")
			elif t == 62:
				_press("pitch_up", false)
				_press("boost")
			elif t > 62 and t < 140:
				max_y = maxf(max_y, car.global_position.y)
				if t % 8 == 0:
					print("  t=%d y=%.1f v=%s floor=%s mag=%s boost=%d nose=%s pressed=%s" % [t, car.global_position.y, car.velocity.round(), car.is_on_floor(), car.on_magnetic, int(car.boost), (-car.global_basis.z).snappedf(0.1), car._pressed("boost")])
			elif t == 140:
				_press("boost", false)
				_ok(max_y > y0 + 8.0, "air boost along the nose climbs (to %.1f m)" % max_y)
				step = 6
				t0 = f
				max_y = 0.0
		6:
			# No pads (Oct 11): a powerslide in a circle charges the boost.
			if t == 1:
				car.bot_input = {}
				rig.infinite_boost = false
				car._set_boost(10.0)
				car.global_transform = Transform3D(Basis.looking_at(Vector3(0, 0, -1), Vector3.UP), Vector3(-30, 0.6, 0))
				car.freeze()
				_press("accelerate")
			elif t == 40:
				_press("drift")
				_press("steer_left")
			elif t == 160:
				_ok(car.boost > 45.0, "a 2 s powerslide charges the boost (10 -> %d)" % int(car.boost))
				_ok(root.find_children("Pad", "", true, false).is_empty(), "no boost pads on the field")
				car.bot_input = {}
				step = 7
				t0 = f
		7:
			# Up the side wall, boosting: climbs; jump: off it, away.
			if t == 1:
				car.global_transform = Transform3D(Basis.looking_at(Vector3(0.3, 0, 1).normalized(), Vector3.UP), Vector3(-10, 0.6, 10))
				car.freeze()
				car.speed = 30.0
				jumped_off = -1
				_press("accelerate")
				_press("boost")
			elif t > 1 and t < 200:
				max_y = maxf(max_y, car.global_position.y)
				if jumped_off < 0 and car.on_magnetic and car.global_position.y > 8.0 and car.global_basis.y.y < 0.4:
					jumped_off = t
					_press("jump")
				elif jumped_off > 0 and t == jumped_off + 4:
					_press("jump", false)
				elif jumped_off > 0 and t == jumped_off + 20:
					var away := -car.velocity.z
					_ok(not car.on_magnetic and away > 3.0, "jumps off the wall (away at %.1f m/s)" % away)
			elif t == 200:
				_ok(max_y > 7.0, "boosting drives up the side wall (to %.1f m)" % max_y)
				if jumped_off < 0:
					_ok(false, "jumps off the wall (never got on it)")
				car.bot_input = {}
				step = 70
				t0 = f
				max_y = 0.0
		70:
			# Up the wall without boost: gravity wins, back down.
			if t == 1:
				rig.infinite_boost = false
				car._set_boost(0.0)
				car.global_transform = Transform3D(Basis.looking_at(Vector3(0, 0, 1), Vector3.UP), Vector3(10, 0.6, 22))
				car.freeze()
				car.speed = 26.0
				_press("accelerate")
			elif t > 1 and t < 300:
				max_y = maxf(max_y, car.global_position.y)
			elif t == 300:
				_ok(max_y < 21.5 and car.global_position.y < 3.0, "no boost: up the wall but not onto the ceiling (%.1f m), then gravity brings it back (y %.1f)" % [max_y, car.global_position.y])
				car.bot_input = {}
				rig.infinite_boost = true
				step = 8
				t0 = f
		8:
			# The ball rolled into the orange goal.
			if t == 1:
				mgr.ball.reset_to(Vector3(40, SocBall.RADIUS + 0.1, 2), Vector3(30, 0, 0))
				car.global_transform = Transform3D(Basis.IDENTITY, Vector3(-30, 0.6, 30))
				car.freeze()
			elif mgr.state == "goal" or t > 240:
				_ok(mgr.state == "goal", "ball over the line: GOAL (%.1fs)" % (t / 60.0))
				step = 9
				t0 = f
		9:
			if mgr.state != "play":
				t0 = f
				return false
			# Air roll: jump, hold X (drift) with the stick right.
			if t == 1:
				car.global_transform = Transform3D(Basis.IDENTITY, Vector3(-10, 0.6, -10))
				car.freeze()
			elif t == 20:
				_press("jump")
			elif t == 34:
				_press("drift")
				_press("steer_right")
				y0 = car.global_basis.x.y
			elif t == 50:
				var roll := absf(car.global_basis.x.y - y0)
				_ok(roll < 0.15, "(Nov 20) the powerslide button + stick in the air doesn't roll the car (%.2f)" % roll)
				car.bot_input = {}
				return _done()
	return false


func _done() -> bool:
	for l in lines:
		print(l)
	print("SOCCAR %s: %d failed" % [part, fails])
	return true
