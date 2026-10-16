extends SceneTree
## godot --headless --path . --fixed-fps 60 --script res://tools/tests/soccar_slide_test.gd
## WheelBall (Soc-Car) sliding repro (Rauel, Oct 15: "a few times the cars
## would slide around the ground"). Runs many scripted situations in Trinity
## Stadium with real physics and watches every tick for:
##   WHEEL SLIDE: wheels down on the floor (or a wall), not powersliding, and
##     sideways speed over LAT m/s for more than SLIDE_TIME s;
##   BODY SLIDE: lying on its side / roof / nose on the floor (touching it,
##     not on its wheels) and moving over LAT m/s for more than SLIDE_TIME s
##     (the car skating along on its body with nothing slowing it);
##   STUCK: still not back on its wheels at the end of the situation.
## Situations: dodges in 8 directions at 3 speeds and 3 timings (landing
## mid-flip too), with and without gas after; drops at every roll / pitch;
## off the side wall (dropping off, jumping off, at angles); car-on-car bumps
## from 5 angles at 2 speeds; landing on the ball; kickoffs (straight,
## flipping, diagonal); the floor-to-wall curve; powerslide release.
## ONLY=<substring> runs just the matching situations; VERBOSE=1 prints all;
## TRACE=1 prints both cars and the ball every 0.1 s. A situation that ends
## with a car mid-move (paused up a curve) gets up to SETTLE_EXTRA s more.
const LAT := 2.0
const SLIDE_TIME := 0.5
const SETTLE_EXTRA := 2.0
const DT := 1.0 / 60.0

var main: Node
var mgr: SocManager
var a: RCCar
var b: RCCar
var ra: SocRig
var rb: SocRig
var ball: SocBall
var frame := 0
var list: Array = []
var si := -1
var t := 0.0
var cur: Dictionary
var watch: Array = []          # per watched car: {car, wheel, body, max_wheel, max_body, max_lat}
var fails := 0
var failed_names: Array[String] = []
var counts := {"wheel": 0, "body": 0, "stuck": 0}
var only := OS.get_environment("ONLY")
var verbose := OS.has_environment("VERBOSE")
## PART=match: no scripted situations; a 3v3 of AI for SECS seconds with
## every car watched, each slide logged with what the car was doing.
var match_mode := OS.get_environment("PART") == "match"
var secs := float(OS.get_environment("SECS")) if OS.has_environment("SECS") else 120.0
var mwatch := {}
var events := 0


func _initialize() -> void:
	SocManager.practice = false
	SocManager.team_size = 3 if match_mode else 1
	if match_mode:
		OS.set_environment("SOC_AUTOPLAY", "1")
	main = load("res://scenes/soccar/trinity.tscn").instantiate()
	root.add_child(main)


# ------------------------------------------------------------ set-up helpers

## Basis from yaw (deg, 0 = facing -Z), pitch (nose up +), roll (right side down +).
func _basis(yaw: float, pitch := 0.0, roll := 0.0) -> Basis:
	return Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.RIGHT, deg_to_rad(pitch)) * Basis(Vector3.FORWARD, deg_to_rad(roll))


func _put(c: RCCar, pos: Vector3, bas: Basis, vel: Vector3) -> void:
	var r := c.get_node("SocRig") as SocRig
	c.process_mode = Node.PROCESS_MODE_INHERIT
	c.collision_layer = c.get_meta("layer_was", c.collision_layer)
	c.visible = true
	c.controls_enabled = true
	c.global_transform = Transform3D(bas.orthonormalized(), pos)
	c.velocity = vel
	c.speed = vel.dot(-bas.z)
	c.external_velocity = Vector3.ZERO
	c.is_drifting = false
	c.is_boosting = false
	c._spin_left = 0.0
	c._since_land = 99.0
	c._air_time = 0.0
	c._magnet_release_left = 0.0
	c.on_magnetic = false
	c.up_direction = bas.y
	c._jumps_left = c.max_jumps
	c._set_boost(100.0)
	c.bot_input = {}
	c._bot_now = {}
	c._bot_last = {}
	r.reset_motion()
	c.reset_physics_interpolation()


func _park(c: RCCar) -> void:
	if not c.has_meta("layer_was"):
		c.set_meta("layer_was", c.collision_layer)
	c.collision_layer = 0
	c.global_transform = Transform3D(Basis.IDENTITY, Vector3(-30, 0.05, 30))
	c.velocity = Vector3.ZERO
	c.process_mode = Node.PROCESS_MODE_DISABLED
	c.visible = false


func _ball_away() -> void:
	ball.reset_to(Vector3(30, SocBall.RADIUS + 0.05, -30))
	ball.freeze = true


## Ground start: car at `pos` (y on the floor), facing yaw, moving `spd` along the nose.
func _ground(c: RCCar, pos: Vector3, yaw: float, spd: float) -> void:
	var bas := _basis(yaw)
	_put(c, pos, bas, -bas.z * spd)


static func _stick_input(dir: int) -> Dictionary:
	# dir 0..7: 0 forward, then clockwise (1 forward-right, 2 right ... 7 forward-left).
	var ang := dir * PI * 0.25
	var x := snappedf(sin(ang), 0.001)
	var y := snappedf(cos(ang), 0.001)
	var d := {}
	if x > 0.0: d["steer_right"] = x
	if x < 0.0: d["steer_left"] = -x
	if y > 0.0: d["pitch_down"] = y
	if y < 0.0: d["pitch_up"] = -y
	return d


# ------------------------------------------------------------ the situations

func _build() -> void:
	# 1. Dodges: jump, then the second press with the stick one of 8 ways.
	for spd: float in [0.0, 14.0, 26.0]:
		for dir in 8:
			for delay: float in [0.15, 0.45, 0.85]:
				for gas_after: bool in ([false, true] if dir % 2 == 1 else [false]):
					var nm := "dodge spd%d dir%d delay%.2f%s" % [spd, dir, delay, " gas" if gas_after else ""]
					list.append({"name": nm, "secs": 3.5, "watch_b": false,
						"setup": func(): _ground(a, Vector3(45, 0.05, 0), 90.0, spd),
						"input": func(tt: float) -> Array:
							var d := {}
							if tt < delay:
								if spd > 0.0: d["accelerate"] = 1.0
								if spd > 20.0: d["boost"] = 1.0
								if tt < 0.07: d["jump"] = 1.0
							elif tt < delay + 0.12:
								d = _stick_input(dir)
								if tt < delay + DT * 1.5: d["jump"] = 1.0
							elif gas_after:
								d["accelerate"] = 1.0
							return [d, {}]})
	# 2. Drops at every attitude, moving forward and sideways: hands off, and
	# holding the stick and gas (or boost) all the way down (a player mid-
	# move: the landing assist only helps with the stick let go).
	for held: String in ["none", "stick", "boost"]:
		for roll: float in [0.0, 30.0, 55.0, 75.0, 90.0, 120.0, 150.0, 180.0]:
			for pitch: float in ([-60.0, -25.0, 0.0, 25.0, 60.0] if held == "none" else [-25.0, 0.0, 25.0]):
				list.append({"name": "drop roll%d pitch%d %s" % [roll, pitch, held], "secs": 4.0, "watch_b": false,
					"setup": func():
						var bas := _basis(30.0, pitch, roll)
						_put(a, Vector3(0, 2.2, 0), bas, Vector3(6, -2, -9)),
					"input": func(tt: float) -> Array:
						var d := {}
						if held == "stick" and tt < 2.0: d = {"accelerate": 1.0, "steer_right": 1.0}
						if held == "boost" and tt < 1.5: d = {"accelerate": 1.0, "boost": 1.0, "steer_left": 0.6}
						return [d, {}]})
	# 3. The side wall: drive up it at an angle, then let go / jump off.
	for ang: float in [90.0, 60.0, 35.0]:
		for let_go: float in [0.9, 1.4]:
			for off: String in ["drop", "jump", "steer"]:
				list.append({"name": "wall ang%d letgo%.1f %s" % [ang, let_go, off], "secs": 5.0, "watch_b": false,
					"setup": func():
						# Heading toward +Z (yaw 180) turned `ang` from along the wall.
						_ground(a, Vector3(-10, 0.05, 18), 180.0 + (90.0 - ang), 20.0),
					"input": func(tt: float) -> Array:
						var d := {}
						if tt < let_go:
							d["accelerate"] = 1.0
						elif off == "jump" and tt < let_go + 0.07:
							d["jump"] = 1.0
						elif off == "steer" and tt < let_go + 0.8:
							d["accelerate"] = 1.0
							d["steer_left"] = 1.0
						return [d, {}]})
	# 4. Car-on-car bumps: B parked (or crossing), A rams from 5 angles.
	for spd: float in [16.0, 27.5]:
		for ang: float in [0.0, 45.0, 90.0, 135.0, 180.0]:
			for b_moving: bool in [false, true]:
				list.append({"name": "bump spd%d ang%d%s" % [spd, ang, " crossing" if b_moving else ""], "secs": 3.5, "watch_b": true,
					"setup": func():
						_ground(b, Vector3(0, 0.05, 0), 0.0, 12.0 if b_moving else 0.0)
						# A comes in from `ang` round B's nose (0 = from behind, 180 = head-on).
						var from := Basis(Vector3.UP, deg_to_rad(ang)) * Vector3(0, 0, 9.0)
						var yaw := rad_to_deg(atan2(from.x, from.z))   # facing back toward B
						var lead := Vector3(0, 0, -12.0 * 0.33) if b_moving else Vector3.ZERO
						_ground(a, from + lead + Vector3(0, 0.05, 0), yaw, spd),
					"input": func(tt: float) -> Array:
						var da := {}
						if tt < 0.5:
							da["accelerate"] = 1.0
							if spd > 20.0: da["boost"] = 1.0
						var db := {"accelerate": 0.6} if b_moving and tt < 0.6 else {}
						return [da, db]})
	# 5. Landing on the ball (it's on the floor) and driving into it.
	for off: Vector3 in [Vector3.ZERO, Vector3(0.5, 0, 0), Vector3(0, 0, 0.9), Vector3(-0.7, 0, -0.6), Vector3(1.4, 0, 0)]:
		for fwd: float in [0.0, 7.0]:
			list.append({"name": "on ball off%s fwd%d" % [off, fwd], "secs": 4.0, "watch_b": false, "ball": true,
				"setup": func():
					ball.freeze = false
					ball.reset_to(Vector3(0, SocBall.RADIUS + 0.05, 0))
					_put(a, Vector3(0, 4.4, 0) + off, _basis(0.0), Vector3(0, -3, -fwd)),
				"input": func(_tt: float) -> Array: return [{}, {}]})
	for spd: float in [10.0, 20.0]:
		list.append({"name": "into ball spd%d jump" % spd, "secs": 4.0, "watch_b": false, "ball": true,
			"setup": func():
				ball.freeze = false
				ball.reset_to(Vector3(0, SocBall.RADIUS + 0.05, 0))
				_ground(a, Vector3(0, 0.05, 9), 0.0, spd),
			"input": func(tt: float) -> Array:
				var d := {}
				if tt < 0.6: d["accelerate"] = 1.0
				if tt > 0.25 and tt < 0.35: d["jump"] = 1.0
				return [d, {}]})
	# 6. Kickoffs: both cars boosting at the ball; with front flips / diagonal.
	for kind: String in ["straight", "both_flip", "a_flip", "diagonal", "diagonal_flip"]:
		list.append({"name": "kickoff %s" % kind, "secs": 4.5, "watch_b": true, "ball": true,
			"setup": func():
				ball.freeze = false
				ball.reset_to(Vector3(0, SocBall.RADIUS + 0.05, 0))
				var za := -12.0 if kind.begins_with("diagonal") else 0.0
				var pa := Vector3(-36, 0.05, za)
				var pb := Vector3(36, 0.05, -za)
				_put(a, pa, Basis.looking_at((Vector3(0, 0.05, 0) - pa).normalized(), Vector3.UP), Vector3.ZERO)
				_put(b, pb, Basis.looking_at((Vector3(0, 0.05, 0) - pb).normalized(), Vector3.UP), Vector3.ZERO),
			"input": func(tt: float) -> Array:
				var out := []
				for k in 2:
					var c := a if k == 0 else b
					var flips := kind == "both_flip" or kind == "diagonal_flip" or (kind == "a_flip" and k == 0)
					var d := {}
					var dist := Vector2(c.global_position.x, c.global_position.z).length()
					if tt < 2.2: d["accelerate"] = 1.0
					if tt < 1.6: d["boost"] = 1.0
					if flips:
						var key := "flip_t%d" % k
						if not cur.has(key) and dist < 11.0:
							cur[key] = tt
						if cur.has(key):
							var ft: float = cur[key]
							if tt - ft < 0.07: d["jump"] = 1.0
							elif tt - ft > 0.12 and tt - ft < 0.12 + DT * 1.5: d = {"jump": 1.0, "pitch_down": 1.0}
							elif tt - ft < 0.3: d = {"pitch_down": 1.0}
					out.append(d)
				return out})
	# 7. The floor-to-wall curve: onto it at an angle, then steer back down.
	for ang: float in [25.0, 50.0]:
		for steer_t: float in [0.5, 0.9]:
			list.append({"name": "ramp ang%d steer%.1f" % [ang, steer_t], "secs": 4.0, "watch_b": false,
				"setup": func(): _ground(a, Vector3(0, 0.05, 30), 180.0 + (90.0 - ang), 18.0),
				"input": func(tt: float) -> Array:
					var d := {"accelerate": 1.0} if tt < 2.0 else {}
					if tt > steer_t and tt < steer_t + 0.9: d["steer_left"] = 1.0
					return [d, {}]})
	# 8. Powerslide, then let go of everything (grip must come back).
	for spd: float in [12.0, 20.0, 27.0]:
		for hold: float in [0.4, 1.2]:
			list.append({"name": "powerslide spd%d hold%.1f" % [spd, hold], "secs": 3.0, "watch_b": false,
				"setup": func(): _ground(a, Vector3(-15, 0.05, 0), 90.0, spd),
				"input": func(tt: float) -> Array:
					var d := {}
					if tt < hold: d = {"accelerate": 1.0, "drift": 1.0, "steer_left": 1.0}
					return [d, {}]})
	# 9. Air roll held into the landing (the powerslide button), then let go.
	for roll_t: float in [0.3, 0.6]:
		list.append({"name": "roll landing %.1f" % roll_t, "secs": 3.5, "watch_b": false,
			"setup": func(): _ground(a, Vector3(0, 0.05, 0), 0.0, 16.0),
			"input": func(tt: float) -> Array:
				var d := {}
				if tt < 0.07: d["jump"] = 1.0
				elif tt < roll_t: d = {"drift": 1.0, "steer_right": 1.0}
				elif tt < 1.4: d = {"drift": 1.0}
				return [d, {}]})
	if only != "":
		list = list.filter(func(s): return str(s.name).contains(only))


# ------------------------------------------------------------ running

func _ok(cond: bool, what: String) -> void:
	if not cond:
		fails += 1
		failed_names.append(what)
	if verbose or not cond:
		print(("PASS " if cond else "FAIL ") + what)


func _start(i: int) -> void:
	cur = list[i]
	t = 0.0
	_park(b)
	if not cur.get("ball", false):
		_ball_away()
	cur.setup.call()
	if not cur.watch_b:
		_park(b)
	watch = [{"car": a, "wheel": 0.0, "body": 0.0, "max_wheel": 0.0, "max_body": 0.0, "max_lat": 0.0, "upright_at": -1.0}]
	if cur.watch_b:
		watch.append({"car": b, "wheel": 0.0, "body": 0.0, "max_wheel": 0.0, "max_body": 0.0, "max_lat": 0.0, "upright_at": -1.0})


func _measure() -> void:
	for w: Dictionary in watch:
		var c := w.car as RCCar
		var lat := absf(c.velocity.dot(c.global_basis.x))
		var wheels := c.is_on_floor() and c.global_basis.y.dot(c.get_floor_normal()) > 0.9
		var sliding_ok := c.is_drifting or c._pressed("drift")
		if wheels and not sliding_ok and lat > LAT:
			w.wheel += DT
		else:
			w.wheel = 0.0
		w.max_wheel = maxf(w.max_wheel, w.wheel)
		if wheels and not sliding_ok:
			w.max_lat = maxf(w.max_lat, lat)
		# Touching the floor with its body (not the wheels): this tick's move
		# hit floor-like ground that isn't under its wheels.
		var touching := _body_contact(c)
		var flat := Vector2(c.velocity.x, c.velocity.z).length()
		if touching and not wheels and not c.is_on_floor() and flat > LAT:
			w.body += DT
		else:
			w.body = 0.0
		w.max_body = maxf(w.max_body, w.body)
		if wheels and w.upright_at < 0.0:
			w.upright_at = t


func _all_settled() -> bool:
	for w: Dictionary in watch:
		var c := w.car as RCCar
		# (On its wheels on the flat floor: not paused at the top of a climb.)
		if not (c.is_on_floor() and c.global_basis.y.dot(c.get_floor_normal()) > 0.9 and c.global_basis.y.y > 0.9):
			return false
	return true


static func _body_contact(c: RCCar) -> bool:
	for i in c.get_slide_collision_count():
		var k := c.get_slide_collision(i)
		if k.get_normal().y > 0.5 and not (k.get_collider() is RCCar):
			return true
	return false


func _finish_one() -> void:
	for w: Dictionary in watch:
		var c := w.car as RCCar
		var tag := "%s [%s]" % [cur.name, c.name]
		var wheels := c.is_on_floor() and c.global_basis.y.dot(c.get_floor_normal()) > 0.9
		var ok_w: bool = w.max_wheel <= SLIDE_TIME
		var ok_b: bool = w.max_body <= SLIDE_TIME
		var ok_s := wheels
		if not ok_w: counts.wheel += 1
		if not ok_b: counts.body += 1
		if not ok_s: counts.stuck += 1
		_ok(ok_w and ok_b and ok_s, "%s: wheel slide %.2f s (max lat %.1f m/s), body slide %.2f s, on wheels at end %s (up %.2f, at %s, %.2f s)" % [tag, w.max_wheel, w.max_lat, w.max_body, wheels, c.global_basis.y.y, c.global_position.snappedf(0.1), t])


func _physics_process(_delta: float) -> bool:
	frame += 1
	if frame < 30:
		return false
	if match_mode:
		return _match_tick()
	if frame == 30:
		mgr = main.get_node("SocManager")
		mgr.set_physics_process(false)
		ball = mgr.ball
		for c in mgr.cars:
			var ai := c.get_node_or_null("SocAI")
			if ai:
				ai.set_physics_process(false)
			c.bot = true
		a = mgr.human
		for c in mgr.cars:
			if c != a:
				b = c
		ra = a.get_node("SocRig")
		rb = b.get_node("SocRig")
		mgr.camera.set_physics_process(false)
		_build()
		print("SLIDE: %d situations" % list.size())
		si = 0
		_start(0)
		return false
	var inp: Array = cur.input.call(t)
	a.bot_input = inp[0]
	if cur.watch_b:
		b.bot_input = inp[1]
	t += DT
	if OS.has_environment("TRACE") and int(round(t / DT)) % 6 == 0:
		for c: RCCar in [a, b]:
			print("  t=%.2f %s pos %s up %s v %s spd %.1f floor %s mag %s body %s right %.2f dodge %s respawn_t %.1f" % [t, c.name, c.global_position.snappedf(0.1), c.global_basis.y.snappedf(0.01), c.velocity.snappedf(0.1), c.speed, c.is_on_floor(), c.on_magnetic, (c.get_node("SocRig") as SocRig)._on_body, (c.get_node("SocRig") as SocRig)._righting, (c.get_node("SocRig") as SocRig).in_dodge(), c.since_respawn()])
		print("  t=%.2f ball %s v %s" % [t, ball.global_position.snappedf(0.1), ball.linear_velocity.snappedf(0.1)])
	if t > 0.05:
		_measure()
	# A situation can end with a car legitimately mid-move (e.g. coasting up
	# the goal's back curve after the kickoff shot, about to drop off): give
	# it up to SETTLE_EXTRA more seconds to be back on its wheels.
	if t >= float(cur.secs) and (_all_settled() or t >= float(cur.secs) + SETTLE_EXTRA):
		_finish_one()
		si += 1
		if si >= list.size():
			print("SLIDE: wheel slides %d, body slides %d, not back on wheels %d" % [counts.wheel, counts.body, counts.stuck])
			print("SOCCAR slide: %d failed of %d" % [fails, list.size()])
			quit(1 if fails else 0)
			return true
		_start(si)
	return false


# ------------------------------------------------------------ PART=match

func _match_tick() -> bool:
	if mgr == null:
		mgr = main.get_node_or_null("SocManager") as SocManager
		return false
	if mgr.cars.is_empty():
		return false
	t += DT
	if t > secs:
		print("SLIDE match: %d slide events in %.0f s (%d cars)" % [events, secs, mgr.cars.size()])
		quit(1 if events else 0)
		return true
	if mgr.state != "play":
		for c in mgr.cars:
			mwatch[c] = {"wheel": 0.0, "body": 0.0, "logged_w": false, "logged_b": false, "bump": -9.0}
		return false
	for c: RCCar in mgr.cars:
		if not c.visible or c.process_mode == Node.PROCESS_MODE_DISABLED:
			continue
		if not mwatch.has(c):
			mwatch[c] = {"wheel": 0.0, "body": 0.0, "logged_w": false, "logged_b": false, "bump": -9.0}
			c.car_bumped.connect(func(_i): mwatch[c].bump = t)
		var w: Dictionary = mwatch[c]
		var r := c.get_node("SocRig") as SocRig
		var lat := absf(c.velocity.dot(c.global_basis.x))
		var wheels := c.is_on_floor() and c.global_basis.y.dot(c.get_floor_normal()) > 0.9
		var sliding_ok := c.is_drifting or c._pressed("drift")
		w.wheel = w.wheel + DT if wheels and not sliding_ok and lat > LAT else 0.0
		var touching := _body_contact(c)
		var flat := Vector2(c.velocity.x, c.velocity.z).length()
		w.body = w.body + DT if touching and not wheels and not c.is_on_floor() and flat > LAT else 0.0
		if not w.has("hist"):
			w.hist = []
		(w.hist as Array).append("  %.2f fl %s sl %.2f yaw %.2f lat %.1f spd %.1f v %s up %s st %.2f dr %s mag %s jmp %s air %.2f off %.2f" % [t, c.is_on_floor(), c._since_land, c._yaw_rate, lat, c.speed, c.velocity.snappedf(0.1), c.global_basis.y.snappedf(0.01), c._axis("steer_left", "steer_right"), c.is_drifting, c.on_magnetic, c._bot_now.get("jump", 0), c._air_time, r._off_t])
		if (w.hist as Array).size() > 45:
			(w.hist as Array).pop_front()
		var what := "t=%.1f %s pos %s up %s v %s spd %.1f lat %.1f floor %s mag %s drift %s steer %.2f dodge %s since_bump %.1f ball %.1f in %s" % [t, c.name, c.global_position.snappedf(0.1), c.global_basis.y.snappedf(0.01), c.velocity.snappedf(0.1), c.speed, lat, c.is_on_floor(), c.on_magnetic, c.is_drifting, c._axis("steer_left", "steer_right"), r.in_dodge(), t - float(w.bump), c.global_position.distance_to(mgr.ball.global_position), c.bot_input]
		if w.wheel > SLIDE_TIME and not w.logged_w:
			w.logged_w = true
			events += 1
			print("WHEEL SLIDE " + what)
			if OS.has_environment("HIST"):
				print("\n".join(w.hist))
		elif w.wheel == 0.0:
			w.logged_w = false
		if w.body > SLIDE_TIME and not w.logged_b:
			w.logged_b = true
			events += 1
			print("BODY SLIDE " + what)
			if OS.has_environment("HIST"):
				print("\n".join(w.hist))
		elif w.body == 0.0:
			w.logged_b = false
	return false
