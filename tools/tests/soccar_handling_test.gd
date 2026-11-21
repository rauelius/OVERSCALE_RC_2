extends SceneTree
## godot --headless --path . --fixed-fps 60 --script res://tools/tests/soccar_handling_test.gd
## WheelBall (Soc-Car) handling numbers, measured with real physics in
## Trinity Stadium (the manager, AI and camera switched off): kickoff time to
## the ball with a plain boost run, a jump, a front flip and a speedflip
## (diagonal dodge cancelled at once, still boosting); flip duration; jump
## heights; top speeds and how fast you get there; landing settle time and
## bounce; turning slip; air control spin-up and stop; righting off the roof;
## ball hits (exit speed / car speed, straight, dodging, dribble touch).
## Prints a table and checks the targets in SocRig's header (Oct 15).
## NO_CHECK=1 just prints the numbers.
const DT := 1.0 / 60.0

var main: Node
var mgr: SocManager
var car: RCCar
var rig: SocRig
var ball: SocBall
var frame := 0
var fails := 0
var nums := {}
var check := not OS.has_environment("NO_CHECK")

# The run in progress (see _run): a policy fills the inputs each tick.
var runs: Array = []
var ri := -1
var t := 0.0
var run: Dictionary
var st := {}                # per-run scratch the policies use


func _initialize() -> void:
	SocManager.practice = true
	main = load("res://scenes/soccar/trinity.tscn").instantiate()
	root.add_child(main)


func _ok(cond: bool, what: String) -> void:
	if not check:
		print("INFO " + what)
		return
	print(("PASS " if cond else "FAIL ") + what)
	if not cond:
		fails += 1


func _put(pos: Vector3, bas: Basis, vel: Vector3) -> void:
	car.global_transform = Transform3D(bas.orthonormalized(), pos)
	car.velocity = vel
	car.speed = vel.dot(-bas.z)
	car.external_velocity = Vector3.ZERO
	car.is_drifting = false
	car.is_boosting = false
	car._since_land = 99.0
	car._air_time = 0.0
	car._magnet_release_left = 0.0
	car.on_magnetic = false
	car.up_direction = bas.y
	car._jumps_left = car.max_jumps
	car._set_boost(100.0)
	car.bot_input = {}
	car._bot_now = {}
	car._bot_last = {}
	car.controls_enabled = true
	rig.reset_motion()
	car.reset_physics_interpolation()


# ------------------------------------------------------------ the runs

## Kickoff from the middle lane (36 m out, facing the ball).
func _kickoff_setup() -> void:
	ball.reset_to(Vector3(0, SocBall.RADIUS + 0.05, 0))
	ball.freeze = false
	var p := Vector3(-36, 0.05, 0)
	_put(p, Basis.looking_at(Vector3.RIGHT, Vector3.UP), Vector3.ZERO)
	st = {"touch": -1.0, "min_up": 1.0, "touch_speed": 0.0}


func _kick_tick() -> void:
	if t > 0.05 and car.global_basis.y.y < st.min_up and st.touch < 0.0:
		st.min_up = car.global_basis.y.y


## Policies: return the inputs for time `tt` (car `car`).
func _policy(kind: String, p: Dictionary, tt: float) -> Dictionary:
	var d := {"accelerate": 1.0, "boost": 1.0}
	var dist := -car.global_position.x
	match kind:
		"boost":
			pass
		"jump":
			if tt >= p.at and tt < p.at + 0.2:
				d["jump"] = 1.0
		"flip":
			if not st.has("j") and dist < p.dist:
				st.j = tt
			if st.has("j"):
				var ft := tt - float(st.j)
				if ft < 0.07: d["jump"] = 1.0
				elif ft < 0.07 + p.wait: pass
				elif ft < 0.07 + p.wait + DT * 1.5: d.merge({"jump": 1.0, "pitch_down": 1.0})
				elif ft < 0.07 + p.wait + 0.3: d["pitch_down"] = 1.0
				if not p.boost_in_flip and ft > 0.07 + p.wait and rig.in_dodge(): d.erase("boost")
		"speedflip":
			# Jump, a diagonal (or straight) dodge a moment later, the stick
			# pulled straight back at once to cancel it, boost held.
			var ft := tt - float(p.at)
			if ft >= 0.0:
				var hold: float = p.hold
				if ft < hold: d["jump"] = 1.0
				elif ft < hold + p.wait: pass
				elif ft < hold + p.wait + DT * 1.5:
					d["jump"] = 1.0
					d["pitch_down"] = 0.75 if p.diag else 1.0
					if p.diag: d["steer_left"] = 0.75
				elif ft < hold + p.wait + DT * 1.5 + p.cancel:
					d["pitch_up"] = 1.0
	return d


func _build() -> void:
	runs.append({"name": "kickoff boost", "kind": "boost", "p": {}, "secs": 3.0, "setup": _kickoff_setup, "tick": _kick_tick})
	for at: float in [0.0, 0.3, 0.6, 0.9]:
		runs.append({"name": "kickoff jump", "kind": "jump", "p": {"at": at}, "secs": 3.0, "setup": _kickoff_setup, "tick": _kick_tick})
	for dist: float in [6.0, 8.0, 10.0, 12.0, 14.0, 17.0, 20.0, 24.0]:
		for wait: float in [0.05, 0.12]:
			for bif: bool in [false, true]:
				runs.append({"name": "kickoff flip", "kind": "flip", "p": {"dist": dist, "wait": wait, "boost_in_flip": bif}, "secs": 3.0, "setup": _kickoff_setup, "tick": _kick_tick})
	for at: float in [0.0, 0.15, 0.3, 0.45, 0.6, 0.8]:
		for diag: bool in [true, false]:
			for hold: float in [DT * 2.0, 0.1]:
				for wait: float in [DT, DT * 3.0]:
					runs.append({"name": "kickoff speedflip" + (" diag" if diag else " straight"), "kind": "speedflip", "p": {"at": at, "diag": diag, "hold": hold, "wait": wait, "cancel": 0.1}, "secs": 3.0, "setup": _kickoff_setup, "tick": _kick_tick})


func _start_run(i: int) -> void:
	run = runs[i]
	t = 0.0
	run.setup.call()


func _finish_run() -> void:
	var key := str(run.name)
	var tt := float(st.touch)
	if OS.has_environment("VERBOSE"):
		print("  run %-26s %s -> %.3f s, flattest up.y %.2f" % [key, run.p, tt, st.min_up])
	if tt < 0.0:
		return
	var best: Dictionary = nums.get(key, {})
	if best.is_empty() or tt < float(best.t):
		nums[key] = {"t": tt, "p": run.p, "min_up": st.min_up, "speed": st.touch_speed}


# ------------------------------------------------------------ one-off checks (scripted ticks)

## Runs the car with real physics for `secs` with inputs from `inp(tt)`;
## `each(tt)` is called after every tick. Done by the main loop.
var seq: Array = []
var seq_i := -1


func _physics_process(_delta: float) -> bool:
	frame += 1
	if frame < 30:
		return false
	if frame == 30:
		mgr = main.get_node("SocManager")
		mgr.set_physics_process(false)
		car = mgr.human
		rig = car.get_node("SocRig")
		rig.infinite_boost = false
		ball = mgr.ball
		car.bot = true
		mgr.camera.set_physics_process(false)
		ball.touched.connect(func(c):
			if c == car and float(st.get("touch", 0.0)) < 0.0:
				st.touch = t
				st.touch_speed = car.velocity.length())
		_build()
		_build_seq()
		ri = 0
		_start_run(0)
		return false
	if ri >= 0:
		car.bot_input = _policy(str(run.kind), run.p, t)
		t += DT
		run.tick.call()
		if t >= float(run.secs) or float(st.touch) >= 0.0:
			_finish_run()
			ri += 1
			if ri >= runs.size():
				ri = -1
				seq_i = 0
				_start_seq(0)
			else:
				_start_run(ri)
		return false
	if seq_i >= 0:
		var s: Dictionary = seq[seq_i]
		car.bot_input = s.inp.call(t)
		t += DT
		s.each.call(t)
		if t >= float(s.secs):
			s.done.call()
			seq_i += 1
			if seq_i >= seq.size():
				seq_i = -1
				_report()
				return true
			_start_seq(seq_i)
	return false


func _start_seq(i: int) -> void:
	t = 0.0
	st = {}
	(seq[i].setup as Callable).call()


func _build_seq() -> void:
	var none := func(_tt: float) -> Dictionary: return {}
	# Flip duration: a forward dodge high in the air.
	seq.append({"secs": 1.2, "setup": func():
			ball.reset_to(Vector3(30, 1.7, 30)); ball.freeze = true
			_put(Vector3(0, 10, 0), Basis.IDENTITY, Vector3(0, 6, 0))
			rig._on_jumped()
			st = {"start": -1.0, "end": -1.0},
		"inp": func(tt: float) -> Dictionary: return {"jump": 1.0, "pitch_down": 1.0} if tt > 0.1 and tt < 0.1 + DT * 1.5 else {},
		"each": func(tt: float):
			if rig.in_dodge() and st.start < 0.0: st.start = tt
			if st.start >= 0.0 and not rig.in_dodge() and st.end < 0.0: st.end = tt,
		"done": func(): nums["flip_time"] = float(st.end) - float(st.start)})
	# Jump heights from rest: a tap, a full hold, a double jump.
	for kind: String in ["tap", "hold", "double"]:
		seq.append({"secs": 1.6, "setup": func():
				_put(Vector3(0, 0.02, 0), Basis.IDENTITY, Vector3.ZERO)
				st = {"y0": car.global_position.y, "top": 0.0, "land": -1.0},
			"inp": func(tt: float) -> Dictionary:
				if kind == "tap": return {"jump": 1.0} if tt < DT * 1.5 else {}
				if kind == "hold": return {"jump": 1.0} if tt < 0.3 else {}
				if tt < 0.2: return {"jump": 1.0}
				return {"jump": 1.0} if tt > 0.3 and tt < 0.3 + DT * 1.5 else {},
			"each": func(tt: float):
				st.top = maxf(st.top, car.global_position.y - st.y0)
				if tt > 0.2 and car.is_on_floor() and st.land < 0.0: st.land = tt,
			"done": func(): nums["jump_" + kind] = [st.top, st.land]})
	# Top speeds and how long they take from a standstill.
	for kind: String in ["drive", "boost"]:
		seq.append({"secs": 3.0, "setup": func():
				_put(Vector3(-40, 0.02, -20), Basis.looking_at(Vector3.RIGHT, Vector3.UP), Vector3.ZERO)
				st = {"t95": -1.0, "top": 0.0, "sonic": -1.0},
			"inp": func(_tt: float) -> Dictionary: return {"accelerate": 1.0, "boost": 1.0} if kind == "boost" else {"accelerate": 1.0},
			"each": func(tt: float):
				var v := car.velocity.length()
				st.top = maxf(st.top, v)
				var want := SocRig.BOOST_BASE if kind == "boost" else SocRig.DRIVE_SPEED
				if v >= want * 0.95 and st.t95 < 0.0: st.t95 = tt
				if rig.is_supersonic() and st.sonic < 0.0: st.sonic = tt,
			"done": func(): nums["speed_" + kind] = [st.top, st.t95, st.sonic]})
	# Landing: dropped from 2 m moving 10 m/s forward and 7 sideways.
	seq.append({"secs": 1.5, "setup": func():
			_put(Vector3(0, 2.0, 0), Basis.IDENTITY, Vector3(7, -2, -10))
			st = {"touch": -1.0, "settled": -1.0, "bounce": 0.0},
		"inp": none,
		"each": func(tt: float):
			if car.is_on_floor() and st.touch < 0.0: st.touch = tt
			if st.touch >= 0.0:
				st.bounce = maxf(st.bounce, car.global_position.y)
				var lat := absf(car.velocity.dot(car.global_basis.x))
				if lat < 0.5 and car.is_on_floor() and st.settled < 0.0: st.settled = tt,
		"done": func(): nums["landing"] = [float(st.settled) - float(st.touch), st.bounce]})
	# Turning flat out at full lock: how far the motion lags the nose.
	seq.append({"secs": 2.0, "setup": func():
			_put(Vector3(-20, 0.02, 0), Basis.looking_at(Vector3.RIGHT, Vector3.UP), Vector3(20, 0, 0))
			st = {"slip": 0.0, "n": 0},
		"inp": func(_tt: float) -> Dictionary: return {"accelerate": 1.0, "steer_left": 1.0},
		"each": func(tt: float):
			if tt > 1.0:
				var v := car.velocity
				st.slip = maxf(st.slip, rad_to_deg(absf(atan2(v.dot(car.global_basis.x), v.dot(-car.global_basis.z))))),
		"done": func(): nums["turn_slip"] = st.slip})
	# Air control: pitch held 0.4 s high in the air, then let go.
	seq.append({"secs": 1.0, "setup": func():
			_put(Vector3(0, 14, 0), Basis.IDENTITY, Vector3(0, 12, 0))
			rig._on_jumped()
			st = {"rate90": -1.0, "peak": 0.0, "stop": -1.0},
		"inp": func(tt: float) -> Dictionary: return {"pitch_up": 1.0} if tt < 0.4 else {},
		"each": func(tt: float):
			var r := absf(rig._pitch_rate)
			if tt <= 0.4:
				st.peak = maxf(st.peak, r)
				if r >= 0.9 * SocRig.AIR_PITCH_RATE and st.rate90 < 0.0: st.rate90 = tt
			elif r < 0.1 * float(st.peak) and st.stop < 0.0:
				st.stop = tt - 0.4,
		"done": func(): nums["air_pitch"] = [st.rate90, st.stop]})
	# Air roll: the powerslide button and the stick, held 0.3 s, let go.
	seq.append({"secs": 0.8, "setup": func():
			_put(Vector3(0, 14, 0), Basis.IDENTITY, Vector3(0, 12, 0))
			rig._on_jumped()
			st = {"prev": car.global_basis, "rate90": -1.0, "peak": 0.0, "stop": -1.0},
		"inp": func(tt: float) -> Dictionary: return {"drift": 1.0, "steer_right": 1.0} if tt < 0.3 else {},
		"each": func(tt: float):
			var q := Quaternion((st.prev as Basis).orthonormalized().inverse() * car.global_basis.orthonormalized())
			var r := q.get_angle() / DT
			st.prev = car.global_basis
			if tt <= 0.3:
				st.peak = maxf(st.peak, r)
				if r >= 0.9 * SocRig.ROLL_SPEED and st.rate90 < 0.0: st.rate90 = tt
			elif r < 0.1 * float(st.peak) and st.stop < 0.0:
				st.stop = tt - 0.3,
		"done": func(): nums["air_roll"] = [st.rate90, st.stop]})
	# The half flip: back flip, cancelled upside down (stick forward at the
	# half turn), rolled upright (the powerslide button + stick): turned round.
	seq.append({"secs": 2.0, "setup": func():
			_put(Vector3(20, 0.02, 0), Basis.looking_at(Vector3.RIGHT, Vector3.UP), Vector3(12, 0, 0))
			st = {"dodge": -1.0, "cancel": -1.0, "land": -1.0, "fwd": Vector3.ZERO, "vx": 0.0},
		"inp": func(tt: float) -> Dictionary:
			if tt < 0.12: return {"jump": 1.0, "brake": 1.0}
			if tt < 0.16: return {}
			if tt < 0.16 + DT * 1.5: return {"jump": 1.0, "pitch_up": 1.0}
			if st.dodge >= 0.0 and rig.in_dodge() and rig._dodge_turned < PI - 0.05: return {"pitch_up": 1.0}
			if st.cancel < 0.0: return {"pitch_down": 1.0}
			if car.global_basis.y.y < 0.9 and st.land < 0.0: return {"drift": 1.0, "steer_right": 1.0}
			return {"accelerate": 1.0},
		"each": func(tt: float):
			if rig.in_dodge() and st.dodge < 0.0: st.dodge = tt
			if st.dodge >= 0.0 and not rig.in_dodge() and st.cancel < 0.0: st.cancel = tt - float(st.dodge)
			if st.cancel >= 0.0 and car.is_on_floor() and car.global_basis.y.y > 0.9 and st.land < 0.0:
				st.land = tt
				st.fwd = -car.global_basis.z
				st.vx = car.velocity.x,
		"done": func(): nums["half_flip"] = [st.cancel, st.land, (st.fwd as Vector3).x, st.vx]})
	# On its roof, sliding at 9 m/s, stick and gas held: back on its wheels.
	seq.append({"secs": 2.5, "setup": func():
			_put(Vector3(0, 0.82, 0), Basis(Vector3.FORWARD, PI), Vector3(0, 0, -9))
			st = {"wheels": -1.0, "slid": 0.0, "p0": car.global_position},
		"inp": func(_tt: float) -> Dictionary: return {"accelerate": 1.0, "steer_left": 1.0},
		"each": func(tt: float):
			if st.wheels < 0.0:
				st.slid = Vector2(car.global_position.x - st.p0.x, car.global_position.z - st.p0.z).length()
				if car.is_on_floor() and car.global_basis.y.y > 0.95: st.wheels = tt,
		"done": func(): nums["roof"] = [st.wheels, st.slid]})


func _ball_hits() -> void:
	# The ball at rest in front of the car's nose; the car at speed v.
	car.global_transform = Transform3D(Basis.IDENTITY, Vector3(0, 10, 0))
	rig.reset_motion()
	var at := car.global_transform * Vector3(0, SocBall.HIT_CENTER.y, -(SocBall.HALF.z + SocBall.RADIUS - 0.05))
	var out := {}
	for v: float in [10.0, 20.0, 28.0]:
		car.velocity = Vector3(0, 0, -v)
		ball._cool.clear()
		var c := ball._contact(car, at, Vector3.ZERO)
		out[v] = (c.velocity as Vector3).length() / v
	# Dodging into it at 28.
	rig._dodging = true
	rig._dodge_t = 0.05
	car.velocity = Vector3(0, 0, -28)
	ball._cool.clear()
	out["dodge"] = (ball._contact(car, at, Vector3.ZERO).velocity as Vector3).length() / 28.0
	rig._dodging = false
	# A dribble touch: the ball on the roof, settling on at 1 m/s.
	var top := car.global_transform * Vector3(0, SocBall.HIT_CENTER.y + SocBall.HALF.y + SocBall.RADIUS - 0.05, 0)
	car.velocity = Vector3(0, 0, -10)
	ball._cool.clear()
	var dr := ball._contact(car, top, Vector3(0, -1, -10))
	out["dribble"] = (dr.velocity as Vector3).y
	nums["ball"] = out


func _report() -> void:
	_ball_hits()
	print("---- WheelBall handling (60 Hz) ----")
	var kb: Dictionary = nums.get("kickoff boost", {"t": 9.0, "min_up": 1.0, "speed": 0.0, "p": {}})
	var kj: Dictionary = nums.get("kickoff jump", {"t": 9.0, "min_up": 1.0, "speed": 0.0, "p": {}})
	var kf: Dictionary = nums.get("kickoff flip", {"t": 9.0, "min_up": 1.0, "speed": 0.0, "p": {}})
	var none := {"t": 9.0, "min_up": 1.0, "speed": 0.0, "p": {}}
	var ksd: Dictionary = nums.get("kickoff speedflip diag", none)
	var kss: Dictionary = nums.get("kickoff speedflip straight", none)
	var ks: Dictionary = ksd if float(ksd.t) <= float(kss.t) else kss
	for pair in [["boost run", kb], ["jump + boost", kj], ["front flip (best)", kf], ["speedflip diagonal", ksd], ["speedflip straight", kss]]:
		var k: Dictionary = pair[1]
		print("kickoff %-18s %.3f s to the ball, %.1f m/s at the touch, flattest up.y %.2f  %s" % [pair[0], k.t, k.speed, k.min_up, k.p])
	print("flip duration          %.3f s (DODGE_TIME %.2f)" % [nums.flip_time, SocRig.DODGE_TIME])
	for kind in ["tap", "hold", "double"]:
		print("jump %-6s            %.2f m high, lands at %.2f s" % [kind, nums["jump_" + kind][0], nums["jump_" + kind][1]])
	print("drive top              %.1f m/s, 95%% at %.2f s" % [nums.speed_drive[0], nums.speed_drive[1]])
	print("boost top              %.1f m/s, 95%% at %.2f s, supersonic at %.2f s" % [nums.speed_boost[0], nums.speed_boost[1], nums.speed_boost[2]])
	print("landing (7 m/s across) sideways < 0.5 m/s %.2f s after touchdown, highest after %.2f m" % [nums.landing[0], nums.landing[1]])
	print("turn slip 20 m/s lock  %.1f deg" % nums.turn_slip)
	print("air pitch              90%% rate at %.2f s, stops (<10%%) %.2f s after letting go" % [nums.air_pitch[0], nums.air_pitch[1]])
	print("air roll               90%% rate at %.2f s, stops (<10%%) %.2f s after letting go" % [nums.air_roll[0], nums.air_roll[1]])
	print("half flip              cancelled %.2f s into the back flip, on its wheels at %.2f s facing x %.2f, moving x %.1f m/s" % nums.half_flip)
	print("roof (9 m/s, stick held) back on wheels at %.2f s, slid %.1f m" % [nums.roof[0], nums.roof[1]])
	var b: Dictionary = nums.ball
	print("ball exit / car speed  %.2fx at 10, %.2fx at 20, %.2fx at 28, %.2fx dodging at 28; dribble touch at 1 m/s pops it %.2f m/s up" % [b[10.0], b[20.0], b[28.0], b.dodge, b.dribble])
	# Targets (Oct 15).
	_ok(ks.t <= kb.t - 0.12, "speedflip kickoff beats a plain boost run by 0.12 s or more (%.3f vs %.3f)" % [ks.t, kb.t])
	_ok(ks.t <= kf.t - 0.03, "speedflip kickoff beats the best front flip kickoff (%.3f vs %.3f)" % [ks.t, kf.t])
	_ok(ksd.t <= kb.t - 0.12 and ksd.t <= kf.t, "the diagonal speedflip (the usual one) beats a boost run and a front flip too (%.3f)" % ksd.t)
	_ok(kj.t >= kb.t - 0.06, "just jumping and boosting isn't a shortcut (%.3f vs boost run %.3f)" % [kj.t, kb.t])
	_ok(ks.min_up >= 0.8, "the speedflip stays nearly flat (up.y >= 0.8, was %.2f)" % ks.min_up)
	_ok(kf.t < kb.t, "a front flip kickoff beats a plain boost run (%.3f vs %.3f)" % [kf.t, kb.t])
	_ok(absf(float(nums.flip_time) - SocRig.DODGE_TIME) <= DT * 1.5, "a flip turns in DODGE_TIME (%.3f s)" % nums.flip_time)
	_ok(nums.jump_tap[0] < nums.jump_hold[0] and nums.jump_hold[0] < nums.jump_double[0], "tap < held < double jump (%.2f / %.2f / %.2f m)" % [nums.jump_tap[0], nums.jump_hold[0], nums.jump_double[0]])
	_ok(nums.speed_boost[0] >= SocRig.BOOST_BASE * 0.97 and nums.speed_drive[0] >= SocRig.DRIVE_SPEED * 0.97, "top speeds reached (drive %.1f, boost %.1f)" % [nums.speed_drive[0], nums.speed_boost[0]])
	_ok(nums.landing[0] >= 0.0 and nums.landing[0] <= 0.25 and nums.landing[1] < 0.3, "landing grips within 0.25 s, no bounce (%.2f s, %.2f m)" % [nums.landing[0], nums.landing[1]])
	_ok(nums.turn_slip <= 8.0, "full-lock turn slip <= 8 deg (%.1f)" % nums.turn_slip)
	_ok(nums.roof[0] > 0.0 and nums.roof[0] <= 0.9 and nums.roof[1] < 4.0, "off the roof: back on wheels within 0.9 s, sliding under 4 m (%.2f s, %.1f m)" % [nums.roof[0], nums.roof[1]])
	_ok(nums.air_roll[0] < 0.0, "(Nov 20) the powerslide button in the air doesn't roll the car (never reached roll speed)")
	# (Nov 20, Rauel: no air roll on the powerslide button, so no half flip
	# turn-round any more; the cancelled back flip still comes down on its wheels.)
	_ok(nums.half_flip[0] > 0.2 and nums.half_flip[1] > 0.0, "a back flip cancelled upside down still lands on its wheels (%.2f s in, down at %.2f s)" % [nums.half_flip[0], nums.half_flip[1]])
	print("SOCCAR handling: %d failed" % fails)
	quit(1 if fails else 0)
