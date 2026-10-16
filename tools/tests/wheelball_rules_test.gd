extends SceneTree
## godot --headless --path . --fixed-fps 60 --script res://tools/tests/wheelball_rules_test.gd
## Rauel's WheelBall notes of Oct 15, in Trinity Stadium (1v1, not practice):
##   the 3-point goals: the upper mouth scores 3 at both ends, the main goal
##     still 1, a shot just under the mouth doesn't count; reachability:
##     plausible shots (a hit off the floor, an aerial touch, a fling from
##     the carry in the air, a bank off the ceiling) go in, and from the same
##     spot and speed the upper mouth takes a far narrower range of aims
##     than the main goal; a car can't get into the pocket (flying at it, or
##     driving across it on the wall)
##   tackles: the odds (none without boost, none for a soft hit, about even
##     for a solid boosted hit, 95% supersonic head-on); a real boosted ram
##     knocks the ball off the carrier along the hit, an unboosted one
##     doesn't
##   the AI: set on a tackle, it rams a carrier crossing the field while
##     boosting (from behind or the side)
##   the victory roll: after your goal you drive, boost, jump and flip, the
##     other car's hands-off, the kickoff comes on time and resets you; an AI
##     goal gives nobody control; a 3-pointer in overtime wins the match
##   the rename: no player-visible "Soc-Car" left in the UI strings
## Prints WHEELBALL RULES: <n> failed.

const F := preload("res://scripts/soccar/soc_field.gd")

var main: Node
var mgr: SocManager
var ball: SocBall
var human: RCCar
var bot: RCCar
var fails := 0


func _initialize() -> void:
	SocManager.practice = false
	SocManager.team_size = 1
	SocManager.skill = 0.7
	main = load("res://scenes/soccar/trinity.tscn").instantiate()
	root.add_child(main)
	_run.call_deferred()


func _ok(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		fails += 1


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	await _frames(30)
	mgr = main.get_node("SocManager")
	ball = mgr.ball
	human = mgr.human
	for c in mgr.cars:
		if c != human:
			bot = c
	_rename_check()
	_odds_check()
	_static_goal_check()
	_hide_cars()
	await _shots()
	await _car_blocked()
	await _tackles()
	await _ai_tackles()
	await _victory_roll()
	await _overtime_three()
	print("WHEELBALL RULES: %d failed" % fails)
	quit(1 if fails > 0 else 0)


# ------------------------------------------------------------ helpers
## (Each parked well apart. Never teleport a car while another one may still
## count it as what it's resting on: the physics treats the jump as a moving
## platform and drags that car along (Oct 16: after the previous ram's
## pile-up the carrier jumped 11 m onto the incoming tackler's nose and the
## carry tore loose before the hit). So a tackler is put at its start and
## woken there, hands-off, a few ticks before the carrier comes back
## (_stage), then launched (_launch).)
func _hide_cars() -> void:
	var k := 0
	for c in mgr.cars:
		k += 1
		c.visible = false
		c.controls_enabled = false
		c.freeze()
		c.global_position = Vector3(k * 30.0, -200, 0)
		c.process_mode = Node.PROCESS_MODE_DISABLED


func _show(c: RCCar, xf: Transform3D, v := Vector3.ZERO) -> void:
	c.process_mode = Node.PROCESS_MODE_INHERIT
	c.visible = true
	c.global_transform = xf
	(mgr.rigs[c] as SocRig).reset_motion()
	c.velocity = v
	c.speed = v.dot(-xf.basis.z)
	c.controls_enabled = true


func _stage(c: RCCar, xf: Transform3D) -> void:
	c.process_mode = Node.PROCESS_MODE_INHERIT
	c.visible = true
	c.global_transform = xf
	(mgr.rigs[c] as SocRig).reset_motion()
	c.freeze()
	c.controls_enabled = false
	c.bot_input = {}
	for i in 3:
		await physics_frame


func _launch(c: RCCar, v: Vector3) -> void:
	c.velocity = v
	c.speed = v.dot(-c.global_basis.z)
	c.controls_enabled = true


## Play from a ball at `p` moving `v`: the points scored (and by whom) in up
## to `secs`, or 0. `top` gets the ball's highest point.
var _top := 0.0
func _shot(p: Vector3, v: Vector3, secs := 3.0) -> int:
	mgr.score = [0, 0]
	mgr.time_left = 300.0
	mgr.zero_ball = false
	mgr.overtime = false
	mgr.last_goal_points = 0
	ball.visible = true
	ball.freeze = false
	ball.reset_to(p, v)
	mgr.state = "play"
	_top = p.y
	var got := 0
	for i in int(secs * 60.0):
		await physics_frame
		_top = maxf(_top, ball.global_position.y)
		if mgr.state == "goal":
			got = mgr.last_goal_points
			break
		if ball.global_position.distance_to(Vector3(0, 8, 0)) < 0.01:
			break    # (left the arena: put back in the middle)
	mgr.state = "test"   # (nothing runs: no kickoff, no second goal)
	ball.freeze = true
	return got


## The launch velocity (speed `s`, the lower arc) that carries a ball from
## `p` through `target` (no drag).
func _aim(p: Vector3, target: Vector3, s: float) -> Vector3:
	var flat := Vector3(target.x - p.x, 0, target.z - p.z)
	var d := flat.length()
	var h := target.y - p.y
	var g := SocBall.GRAVITY
	var disc := s * s * s * s - g * (g * d * d + 2.0 * h * s * s)
	if disc < 0.0:
		return Vector3.ZERO
	var th := atan((s * s - sqrt(disc)) / (g * d))
	return flat.normalized() * s * cos(th) + Vector3.UP * s * sin(th)


# ------------------------------------------------------------ the rename
## String literals (and scene texts) that a player can see: none may still
## say Soc-Car / SOC-CAR / Soc Car. Comments, ids ("soccar") and paths
## don't count.
func _rename_check() -> void:
	var re_str := RegEx.create_from_string("\"(?:[^\"\\\\]|\\\\.)*\"")
	var re_name := RegEx.create_from_string("(?i)soc[- ]car")
	var bad: Array[String] = []
	var files: Array[String] = []
	_collect("res://scripts", ".gd", files)
	for f in DirAccess.get_files_at("res://tools"):
		if f.begins_with("build_soccar_") and f.ends_with(".gd"):
			files.append("res://tools/" + f)
	_collect("res://scenes/soccar", ".tscn", files)
	for f in DirAccess.get_files_at("res://scenes"):
		if f.ends_with(".tscn"):
			files.append("res://scenes/" + f)
	for f in files:
		var text := FileAccess.get_file_as_string(f)
		var n := 0
		for line in text.split("\n"):
			n += 1
			var code := line
			if f.ends_with(".gd"):
				code = _strip_comment(line)
			elif not line.begins_with("text = "):
				continue
			for m in re_str.search_all(code):
				if re_name.search(m.get_string()):
					bad.append("%s:%d %s" % [f, n, line.strip_edges()])
	var how := FileAccess.get_file_as_string("res://demo/HOW TO PLAY.txt")
	if re_name.search(how):
		bad.append("demo/HOW TO PLAY.txt")
	for b in bad:
		print("    still says Soc-Car: ", b)
	_ok(bad.is_empty() and files.size() > 50, "no player-visible \"Soc-Car\" left in %d scripts and scenes (and the demo's how-to-play)" % files.size())
	# ...and the new name where it shows.
	var sel := FileAccess.get_file_as_string("res://scripts/soccar/soccar_select.gd")
	var menu := FileAccess.get_file_as_string("res://scripts/menu.gd")
	var scene := FileAccess.get_file_as_string("res://scenes/soccar/trinity.tscn")
	_ok(sel.contains("title = \"WHEELBALL\"") and menu.contains("_add(\"WheelBall\"") and menu.contains("\"WHEELBALL\"") and scene.contains("text = \"WHEELBALL\""), "WheelBall on the main menu, its sub menu, the arena select and Trinity's scoreboard")


func _collect(dir: String, ext: String, out: Array[String]) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(ext):
			out.append(dir + "/" + f)
	for d in DirAccess.get_directories_at(dir):
		_collect(dir + "/" + d, ext, out)


func _strip_comment(line: String) -> String:
	var q := ""
	var i := 0
	while i < line.length():
		var ch := line[i]
		if q != "":
			if ch == "\\":
				i += 1
			elif ch == q:
				q = ""
		elif ch == "\"" or ch == "'":
			q = ch
		elif ch == "#":
			return line.substr(0, i)
		i += 1
	return line


# ------------------------------------------------------------ tackle odds
func _odds_check() -> void:
	var low := SocManager.fumble_chance(true, 6.0)
	var solid := SocManager.fumble_chance(true, 18.5)
	var sonic := SocManager.fumble_chance(true, SocRig.BOOST_BASE + SocRig.DRIVE_SPEED)   # head-on into a car coming at it
	var sonic_still := SocManager.fumble_chance(true, SocRig.BOOST_BASE)
	_ok(low == 0.0, "a soft boosted bump (6 m/s) never knocks it loose (%.0f%%)" % (low * 100.0))
	_ok(solid > 0.4 and solid < 0.6, "a solid boosted hit (18.5 m/s) is about even (%.0f%%)" % (solid * 100.0))
	_ok(sonic >= 0.94 and sonic_still >= 0.94, "supersonic: head-on %.0f%%, into a car standing still %.0f%%" % [sonic * 100.0, sonic_still * 100.0])
	var none := 0.0
	for closing: float in [5.0, 12.0, 20.0, 30.0, 48.0, 80.0]:
		none = maxf(none, SocManager.fumble_chance(false, closing, 2.0))
	_ok(none == 0.0, "without boost, never (any speed, even a heavier hitter)")
	_ok(SocManager.fumble_chance(true, 15.0, 1.4) > SocManager.fumble_chance(true, 15.0, 1.0) and SocManager.fumble_chance(true, 15.0, 1.0) > SocManager.fumble_chance(true, 15.0, 0.7), "more momentum (a heavier hitter) is likelier: %.0f%% / %.0f%% / %.0f%%" % [SocManager.fumble_chance(true, 15.0, 1.4) * 100.0, SocManager.fumble_chance(true, 15.0, 1.0) * 100.0, SocManager.fumble_chance(true, 15.0, 0.7) * 100.0])
	var mono := true
	var prev := 0.0
	for k in 60:
		var c := SocManager.fumble_chance(true, float(k))
		mono = mono and c >= prev
		prev = c
	_ok(mono, "the harder the hit, the likelier (never less for a harder one)")


func _static_goal_check() -> void:
	var hx := F.L * 0.5
	var ok := true
	for sx: float in [-1.0, 1.0]:
		ok = ok and F.goal_points(Vector3(sx * (hx + 2.0), 15.0, 0.0)) == 3
		ok = ok and F.goal_points(Vector3(sx * (hx + 2.0), 3.0, 0.0)) == 1
		ok = ok and F.goal_points(Vector3(sx * (hx + 1.0), 15.0, 0.0)) == 0    # (not all the way in)
		ok = ok and F.goal_points(Vector3(sx * (hx - 3.0), 15.0, 0.0)) == 0
	_ok(ok, "goal_points: the pocket 3, the net 1, half in or in front 0")
	# The geometry: the shell has the hole; the screen stops cars (layer 1)
	# and the ball goes through it; the pocket's closed behind.
	var space: PhysicsDirectSpaceState3D = (main as Node3D).get_world_3d().direct_space_state if main is Node3D else ball.get_world_3d().direct_space_state
	var holes := 0
	var screens := 0
	for sx: float in [-1.0, 1.0]:
		var q := PhysicsRayQueryParameters3D.create(Vector3(sx * (hx - 3.0), 15.0, 0.0), Vector3(sx * (hx + F.UP_D + 3.0), 15.0, 0.0), 1)
		q.exclude = [ball.get_rid()]
		var hit := space.intersect_ray(q)
		if not hit.is_empty() and (hit.collider as Node).is_in_group("soc_ball_pass"):
			screens += 1
		var ex: Array[RID] = [ball.get_rid()]
		ex.append_array(ball.pass_through)
		q.exclude = ex
		hit = space.intersect_ray(q)
		if not hit.is_empty() and absf((hit.position as Vector3).x) > hx + F.UP_D - 0.1:
			holes += 1
	_ok(screens == 2, "a car screen across both mouths (the first thing a car meets: %d)" % screens)
	_ok(holes == 2 and ball.pass_through.size() == 2, "past it the ball's way is open to the back of the pocket (%d)" % holes)


# ------------------------------------------------------------ shots
func _shots() -> void:
	var hx := F.L * 0.5
	var mid := (F.UP_Y0 + F.UP_Y1) * 0.5
	# Both ends: the main goal (a roller), the upper mouth (a lob), and a lob
	# that hits the wall just under the mouth.
	for sx: float in [1.0, -1.0]:
		var name := "orange's (+X)" if sx > 0.0 else "blue's (-X)"
		var team := 0 if sx > 0.0 else 1
		var got := await _shot(Vector3(sx * 38.0, SocBall.RADIUS + 0.05, 2.0), Vector3(sx * 22.0, 0, 0))
		_ok(got == 1 and mgr.score[team] == 1, "main goal, %s end: 1 point (%d)" % [name, mgr.score[team]])
		var p := Vector3(sx * 30.0, 2.0, 3.0)
		got = await _shot(p, _aim(p, Vector3(sx * hx, mid, 0.0), 30.0))
		_ok(got == 3 and mgr.score[team] == 3 and mgr.score[1 - team] == 0, "3-point mouth, %s end: 3 points (%d)" % [name, mgr.score[team]])
		got = await _shot(p, _aim(p, Vector3(sx * hx, F.UP_Y0 - 1.0, 0.0), 30.0))
		_ok(got == 0, "a shot at the wall just under the mouth doesn't count (%d)" % got)
	# Reachability: plausible shots at the orange end.
	var tries := [
		["a hit off the floor from 22 m (30 m/s)", Vector3(28.0, SocBall.RADIUS, -4.0), 30.0],
		["a long shot from 34 m (36 m/s)", Vector3(16.0, SocBall.RADIUS, 6.0), 36.0],
		["an aerial touch 15 m out, 6 m up (24 m/s)", Vector3(35.0, 6.0, 0.0), 24.0],
		["a chip from 10 m (24 m/s)", Vector3(40.0, SocBall.RADIUS, 0.0), 24.0],
	]
	for t: Array in tries:
		var p: Vector3 = t[1]
		var got := await _shot(p, _aim(p, Vector3(hx, mid, 0.0), float(t[2])))
		_ok(got == 3, "reachable: %s" % t[0])
	# The fling from the carry (SocBall.fling: the car's motion + the nose x
	# FLING_SPEED + FLING_UP) in the air: a car 6 m up at x 30, moving at
	# 22 m/s and rising at 5, nose pitched up. Which pitches go in?
	var ok_pitch: Array = []
	for deg in range(0, 61, 2):
		var a := deg_to_rad(float(deg))
		var nose := Vector3(cos(a), sin(a), 0.0)
		var car_v := Vector3(22.0, 5.0, 0.0)
		var at := Vector3(30.0, 6.0, 0.0) + nose * absf(SocBall.CARRY.z) + Vector3(-sin(a), cos(a), 0) * SocBall.CARRY.y
		if await _shot(at, car_v + nose * SocBall.FLING_SPEED + Vector3.UP * SocBall.FLING_UP, 2.0) == 3:
			ok_pitch.append(deg)
	_ok(not ok_pitch.is_empty() and ok_pitch.size() < 16, "reachable: a fling from the carry in the air goes in with the nose pitched up %s deg" % str(ok_pitch))
	# A bank off the ceiling (a high ball dropping in), from 30 m out:
	# knife-edge (about a degree wide at each speed), but there.
	var bank: Array = []
	for s: float in [34.0, 38.0]:
		for deg in range(50, 71):
			var a := deg_to_rad(float(deg))
			var p := Vector3(20.0, SocBall.RADIUS, 0.0)
			if await _shot(p, Vector3(cos(a), sin(a), 0) * s, 3.0) == 3 and _top > F.H - SocBall.RADIUS - 0.4:
				bank.append("%d m/s at %d deg" % [int(s), deg])
	_ok(not bank.is_empty(), "reachable: a bank off the ceiling from 30 m out (%s)" % ", ".join(PackedStringArray(bank)))
	# Harder than the main goal: from the same spot and speed, the range of
	# elevations (0.5 deg apart) that score in each.
	var p0 := Vector3(26.0, SocBall.RADIUS, 0.0)
	var up_n := 0
	var main_n := 0
	for k in 120:
		var a := deg_to_rad(k * 0.5)
		var got := await _shot(p0, Vector3(cos(a), sin(a), 0) * 30.0, 2.0)
		if got == 3:
			up_n += 1
		elif got == 1:
			main_n += 1
	_ok(up_n > 0 and main_n >= up_n * 2, "clearly harder: from 24 m at 30 m/s, %.1f deg of elevation scores 3, %.1f deg scores 1" % [up_n * 0.5, main_n * 0.5])


# ------------------------------------------------------------ cars kept out
func _car_blocked() -> void:
	var hx := F.L * 0.5
	var mid := (F.UP_Y0 + F.UP_Y1) * 0.5
	var c := human
	c.bot = true
	# Flying straight at the mouth, boosting.
	_show(c, Transform3D(Basis.looking_at(Vector3.RIGHT, Vector3.UP), Vector3(hx - 9.0, mid, 0.0)), Vector3(26.0, 2.0, 0.0))
	c._set_boost(100.0)
	c.bot_input = {"boost": 1.0, "accelerate": 1.0}
	var max_x := 0.0
	var in_pocket := 0
	for i in 90:
		await physics_frame
		var p := c.global_position
		if absf(p.z) < F.UP_W * 0.5 + 1.0 and p.y > F.UP_Y0 - 1.0:
			max_x = maxf(max_x, p.x)
		if p.x > hx + 0.3 and p.y > F.GOAL_H:
			in_pocket += 1
	_ok(max_x < hx and in_pocket == 0, "a car boosting into the mouth is stopped at the screen (got to x %.2f at the mouth; wall %.0f)" % [max_x, hx])
	# Driving across it on the end wall, sideways (wheels on the wall).
	var basis := Basis(Vector3(0, -1, 0), Vector3(-1, 0, 0), Vector3(0, 0, -1))
	_show(c, Transform3D(basis, Vector3(hx - 0.6, mid, -14.0)), Vector3(0, 0, 24.0))
	c._set_boost(100.0)
	c.bot_input = {"boost": 1.0, "accelerate": 1.0}
	max_x = 0.0
	var max_z := -99.0
	var in_mouth_slow := 0
	for i in 120:
		await physics_frame
		var p := c.global_position
		if p.y > F.GOAL_H:
			max_x = maxf(max_x, p.x)
		max_z = maxf(max_z, p.z)
		if absf(p.z) < F.UP_W * 0.5 and p.y > F.UP_Y0 - 1.0 and p.x > hx - 2.0 and c.velocity.length() < 2.0:
			in_mouth_slow += 1
	print("    wall run: max x %.2f, got to z %.1f, end %s" % [max_x, max_z, c.global_position.snappedf(0.1)])
	_ok(max_x < hx + 0.5 and in_mouth_slow < 30, "driving across the mouth on the wall: never into the pocket, never stuck in it")
	c.bot_input = {}
	_hide_cars()


# ------------------------------------------------------------ tackles
func _carry(carrier: RCCar) -> bool:
	var r := mgr.rigs[carrier] as SocRig
	ball.reset_to(Vector3(0, 30, 0))   # (let go of any earlier carry first)
	r.static_left = SocRig.STATIC_TIME
	r.static_charge = 1.0
	ball.visible = true
	ball.freeze = false
	ball.reset_to(carrier.global_transform * SocBall.CARRY)
	for i in 30:
		await physics_frame
		if ball.carrier == carrier:
			return true
	print("    no catch: carrier %s, ball %s, carry point %s, charged %s, no_catch %s, frozen %s, car vis %s pm %d" % [ball.carrier, ball.global_position.snappedf(0.01), (carrier.global_transform * SocBall.CARRY).snappedf(0.01), r.is_charged(), ball._no_catch, ball.freeze, carrier.visible, carrier.process_mode])
	return false


func _ram(boosted: bool, speed: float) -> Array:
	mgr.state = "play"
	mgr.time_left = 300.0
	var face_x := Basis.looking_at(Vector3.RIGHT, Vector3.UP)
	var ai := bot.get_node_or_null("SocAI") as SocAI
	if ai:
		ai.process_mode = Node.PROCESS_MODE_DISABLED
	await _stage(bot, Transform3D(Basis.looking_at(Vector3.FORWARD, Vector3.UP), Vector3(0, 0.6, 12.0)))
	_show(human, Transform3D(face_x, Vector3(0, 0.6, 0)))
	human.bot = true
	human.bot_input = {}
	var caught: bool = await _carry(human)
	_launch(bot, Vector3(0, 0, -speed))
	bot._set_boost(100.0 if boosted else 0.0)
	bot.bot_input = {"accelerate": 1.0, "boost": 1.0} if boosted else {"accelerate": 1.0}
	mgr._boost_ago[bot] = 0.0 if boosted else 9.0
	mgr.fumble_roll = 0.0   # (any chance at all knocks it loose: the odds are above)
	# (car.gd's bump cooldown between two cars is in real milliseconds, and
	# headless runs faster than real time: clear it so this ram registers.)
	bot._shove_cool.clear()
	human._shove_cool.clear()
	# (No demolition here: just the tackle.)
	mgr._demo_guard[human] = 5.0
	mgr._demo_guard[bot] = 5.0
	var n0 := mgr.fumbles
	var rams := [0]
	var count := func(_o: Node, _c: float): rams[0] += 1
	human.rammed.connect(count)
	bot.rammed.connect(count)
	var loose_v := Vector3.ZERO
	var no_catch := false
	var contact := false
	for i in 90:
		await physics_frame
		if bot.global_position.distance_to(human.global_position) < 2.2:
			contact = true
		if ball.carrier == null and loose_v == Vector3.ZERO:
			loose_v = ball.linear_velocity - human.velocity * 0.6
			no_catch = ball._no_catch.has(human)
	human.rammed.disconnect(count)
	bot.rammed.disconnect(count)
	var out := [caught, contact and rams[0] > 0, mgr.fumbles - n0, ball.carrier == human, loose_v, no_catch]
	mgr.fumble_roll = -1.0
	bot.bot_input = {}
	human.bot_input = {}
	_hide_cars()
	mgr.state = "test"
	if ai:
		ai.process_mode = Node.PROCESS_MODE_INHERIT
	return out


func _tackles() -> void:
	var r: Array = await _ram(false, 20.0)
	print("    plain ram: caught %s, hit registered %s, fumbles %d, still carried %s" % [r[0], r[1], r[2], r[3]])
	_ok(r[0] and r[1], "set up: carrying, and the other car rams it side-on at 20 m/s (the hit registers)")
	_ok(r[2] == 0 and r[3], "no boost: a hard ram never knocks it loose (still carried)")
	r = await _ram(true, SocRig.BOOST_BASE)
	print("    boosted ram: caught %s, hit registered %s, fumbles %d, still carried %s" % [r[0], r[1], r[2], r[3]])
	_ok(r[0] and r[1], "set up: carrying, rammed side-on boosting at top speed")
	var v: Vector3 = r[4]
	_ok(r[2] == 1 and not r[3], "boosted: knocked loose (TACKLE)")
	_ok(v.z < -4.0 and v.y > 2.0, "it pops off along the hit and up (%s m/s)" % v.snappedf(0.1))
	_ok(r[5], "the carrier can't take it straight back")
	# Run into (the carrier driving into a car that's boosting the other way
	# isn't a tackle by that car).
	mgr.state = "play"
	_show(human, Transform3D(Basis.looking_at(Vector3.RIGHT, Vector3.UP), Vector3(0, 0.6, 0)))
	await _carry(human)
	# (The other car just behind it, on the -Z side, driving off to -Z.)
	_show(bot, Transform3D(Basis.looking_at(Vector3.FORWARD, Vector3.UP), Vector3(0, 0.6, -2.0)), Vector3(0, 0, -6.0))
	mgr._boost_ago[bot] = 0.0
	mgr.fumble_roll = 0.0
	var t := mgr.try_tackle(bot, human, 20.0)
	mgr.fumble_roll = -1.0
	_ok(not t and ball.carrier == human, "a boosting car driving away from the carrier doesn't count as the hitter")
	# Now coming at it (+Z, into the carrier) at a solid boosted 18.5.
	bot.velocity = Vector3(0, 0, 20.0)
	var chance := SocManager.fumble_chance(true, 18.5, bot.mass / human.mass)
	mgr.fumble_roll = chance + 0.02
	t = mgr.try_tackle(bot, human, 18.5)
	var t2 := false
	if not t:
		mgr.fumble_roll = chance - 0.02
		t2 = mgr.try_tackle(bot, human, 18.5)
	mgr.fumble_roll = -1.0
	_ok(not t and t2, "the roll decides a solid hit (chance %.0f%%: a roll just over holds, just under knocks it loose)" % (chance * 100.0))
	# A sonic boom near a carrier: a far one's puff doesn't drop the ball (it
	# used to, any kick at all: the ball fell before a supersonic tackler
	# arrived); one right by it still knocks it off.
	mgr.state = "play"
	await _carry(human)
	var nose := human.global_transform * SocBall.CARRY
	bot.global_position = nose + Vector3(0, 0, 9.0)
	var far_kick := ball.shockwave_kick(bot, ball.global_position).length()
	ball.shockwave(bot)
	var held := ball.carrier == human
	bot.global_position = nose + Vector3(0, 0, 3.5)
	var near_kick := ball.shockwave_kick(bot, ball.global_position).length()
	ball.shockwave(bot)
	_ok(held and ball.carrier == null, "a sonic boom: far (%.1f m/s) the carry holds, close (%.1f m/s) it knocks it off" % [far_kick, near_kick])
	_hide_cars()
	mgr.state = "test"


# ------------------------------------------------------------ AI tackles
## You carry the ball across the field (not toward a goal); the AI has
## decided to tackle (normally a roll, once a carry). From behind or the
## side it should ram you while boosting: the roll is forced so any boosted
## ram counts as a tackle.
func _ai_tackles() -> void:
	var ai := bot.get_node("SocAI") as SocAI
	var starts := [Vector3(-12, 0.6, -38), Vector3(14, 0.6, -36), Vector3(-26, 0.6, -12), Vector3(28, 0.6, -6), Vector3(-20, 0.6, -34), Vector3(22, 0.6, -20)]
	var boosted_rams := 0
	var tackled := 0
	for st: Vector3 in starts:
		mgr.state = "play"
		mgr.time_left = 300.0
		ball.visible = true
		ball.freeze = false
		var face := Vector3(-st.x, 0, -20.0 - st.z).normalized()
		await _stage(bot, Transform3D(Basis.looking_at(face, Vector3.UP), st))
		_show(human, Transform3D(Basis.looking_at(Vector3.BACK, Vector3.UP), Vector3(0, 0.6, -28)))
		human.bot = true
		human.bot_input = {}
		await _carry(human)
		_launch(bot, Vector3.ZERO)
		bot._set_boost(70.0)
		bot._shove_cool.clear()
		human._shove_cool.clear()
		mgr._demo_guard[human] = 9.0
		mgr._demo_guard[bot] = 9.0
		mgr.fumble_roll = 0.0
		ai.role = "attack"
		ai._tackle_on = human
		ai._tackle = true
		var rams := [0]
		var cb := func(o: Node, _cl: float):
			if ball.carrier == human and mgr.boosted_recently(bot):
				rams[0] += 1
		bot.rammed.connect(cb)
		human.rammed.connect(cb)
		var n0 := mgr.fumbles
		for i in 240:
			human.bot_input = {"accelerate": 0.8}
			await physics_frame
			if ball.carrier != human:
				break
		bot.rammed.disconnect(cb)
		human.rammed.disconnect(cb)
		boosted_rams += rams[0]
		tackled += mgr.fumbles - n0
		mgr.fumble_roll = -1.0
		_hide_cars()
	mgr.state = "test"
	# (Whether a ram knocks it loose is the odds, tested above; a light AI car
	# rear-ending you closes slowly and may have none. This is the behaviour.)
	_ok(boosted_rams >= 1, "the AI, set on a tackle, rams the carrier boosting (%d boosted rams, %d tackles, in %d chases from behind / the side)" % [boosted_rams, tackled, starts.size()])


# ------------------------------------------------------------ victory roll
func _victory_roll() -> void:
	# A normal kickoff, then you score.
	mgr.score = [0, 0]
	mgr.time_left = 300.0
	mgr._kickoff()
	mgr._t = 0.05
	await _frames(5)
	_ok(mgr.state == "play", "kickoff to play")
	human.bot = true
	human.bot_input = {}
	ball.reset_to(Vector3(F.L * 0.5 + 3.0, SocBall.RADIUS + 0.05, 0.0))
	ball.last_touch = human
	await physics_frame
	await physics_frame
	_ok(mgr.state == "goal" and mgr.victory_car == human, "your goal: you're the victory car")
	_ok(human.controls_enabled and not bot.controls_enabled and mgr.camera.celebrate, "you have the controls, the other car doesn't, the camera follows you")
	var p0 := human.global_position
	human.bot_input = {"accelerate": 1.0, "boost": 1.0}
	var bot_hands := true
	var frames := 2
	for i in 50:
		await physics_frame
		frames += 1
		bot_hands = bot_hands and not bot.controls_enabled
	var moved := human.global_position.distance_to(p0)
	_ok(moved > 6.0, "you drive and boost after the goal (%.1f m in 0.8 s)" % moved)
	human.bot_input = {"jump": 1.0}
	var y0 := human.global_position.y
	var top := y0
	for i in 12:
		await physics_frame
		frames += 1
		top = maxf(top, human.global_position.y)
	human.bot_input = {}
	await physics_frame
	frames += 1
	human.bot_input = {"jump": 1.0, "pitch_down": 1.0}
	var flipped := false
	for i in 20:
		await physics_frame
		frames += 1
		flipped = flipped or (mgr.rigs[human] as SocRig).in_dodge()
		top = maxf(top, human.global_position.y)
		bot_hands = bot_hands and not bot.controls_enabled
	human.bot_input = {}
	_ok(top > y0 + 0.8, "...and jump (up %.1f m)" % (top - y0))
	_ok(flipped, "...and flip")
	_ok(bot_hands, "the other car stays hands-off the whole time")
	_ok(not ball.visible and ball.freeze and ball.carrier == null, "the ball's dead in the net meanwhile")
	while mgr.state == "goal" and frames < 400:
		await physics_frame
		frames += 1
		bot_hands = bot_hands and not bot.controls_enabled
	var want := int(round(3.2 * 60.0))
	_ok(mgr.state == "countdown" and absi(frames - want) <= 3, "the kickoff comes on time (%d ticks after the goal, expected %d)" % [frames, want])
	var lane_d := 99.0
	for l: Vector3 in F.lanes(0):
		lane_d = minf(lane_d, Vector2(human.global_position.x - l.x, human.global_position.z - l.z).length())
	_ok(mgr.victory_car == null and not human.controls_enabled and lane_d < 1.0 and not mgr.camera.celebrate, "...and puts you back in your lane, hands-off (%.2f m from it)" % lane_d)
	_ok(ball.global_position.distance_to(Vector3(0, SocBall.RADIUS + 0.05, 0)) < 0.1 and ball.carrier == null, "the ball's back on the spot, nobody carrying it")
	# The AI scores: nobody drives.
	mgr._t = 0.05
	await _frames(5)
	ball.reset_to(Vector3(-F.L * 0.5 - 3.0, SocBall.RADIUS + 0.05, 0.0))
	ball.last_touch = bot
	await physics_frame
	await physics_frame
	var any := false
	for i in 30:
		await physics_frame
		for c in mgr.cars:
			any = any or c.controls_enabled
	_ok(mgr.state == "goal" and mgr.victory_car == null and not any and mgr.score[1] == 1, "an AI goal: nobody gets the controls")
	while mgr.state == "goal":
		await physics_frame


func _overtime_three() -> void:
	mgr._t = 0.05
	await _frames(5)
	mgr.overtime = true
	mgr.score = [2, 2]
	ball.reset_to(Vector3(F.L * 0.5 + 3.0, (F.UP_Y0 + F.UP_Y1) * 0.5, 0.0))
	ball.last_touch = human
	for i in 260:
		await physics_frame
		if mgr.state == "over":
			break
	_ok(mgr.state == "over" and mgr.score[0] == 5 and mgr.score[1] == 2, "a 3-pointer in overtime wins it (%d - %d, %s)" % [mgr.score[0], mgr.score[1], mgr.state])
