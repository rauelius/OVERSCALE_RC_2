extends SceneTree
## (Dec 2) CarMotion, the new looks-only car motion, headless in the test
## arena. For a light, a medium and a heavy car, with the switch ON and OFF:
##  - parked: the pose is exactly the Dec 1 one (no lean, no squash);
##  - speeding up: nose up; a left turn: rolls out (right); braking: nose down;
##  - a drop from a height: squash, a rebound, and settled within the
##    profile's time; per-corner (the corners' compressions differ when tilted);
##  - replay-like (physics off, moved by hand, like a replay): ON still leans
##    in a turn; OFF doesn't (the old stale "in the air");
##  - rough ground (a "sand" floor): each wheel over its own bumps;
##  - handling: the car's path is the SAME with the switch on and off.
##  - RaceReplay._smooth: continuous speed on a curve, a straight line at a hit.
## Prints PASS/FAIL lines, then CAR_MOTION_DONE fails=N.
## Run: godot --headless --path . --fixed-fps 60 -s res://tools/tests/car_motion_test.gd
var main: Node
var f := 0
var fails := 0
const CARS := ["amelia_car", "anthony_car", "noah_car", "winona_car"]   # light, medium, heavy, (tight arches)
var runs: Array = []        # [car id, on]
var run_i := -1
var car: RCCar
var rig: RCRig
var t := 0
var rec := {}
var paths := {}             # car id + on -> Array of positions
var sand: StaticBody3D
const PHASES := [["rest", 60, {}], ["launch", 70, {"accelerate": 1.0}], ["turn", 120, {"accelerate": 1.0, "steer_left": 1.0}],
	["brake", 50, {"brake": 1.0}], ["stop", 60, {}], ["drop", 150, {}], ["replay", 90, {}], ["sand", 140, {"accelerate": 0.6}]]


func _initialize() -> void:
	main = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(main)
	for id in CARS:
		for on in [true, false]:
			runs.append([id, on])


func _ok(c: bool, what: String) -> void:
	print(("PASS  " if c else "FAIL  ") + what)
	if not c:
		fails += 1


func _start_run() -> void:
	run_i += 1
	if car:
		car.queue_free()
		car = null
	if sand:
		sand.queue_free()
		sand = null
	if run_i >= runs.size():
		_finish()
		return
	var id: String = runs[run_i][0]
	var on: bool = runs[run_i][1]
	CarMotion._on = on
	CarMotion._read_ms = Time.get_ticks_msec() + 10000000   # (hold this value for the test)
	car = (load("res://scenes/car.tscn") as PackedScene).instantiate() as RCCar
	car.use_garage = false
	for i in Garage.CARS.size():
		if str(Garage.CARS[i].id) == id:
			Garage.apply(car, i)
	main.add_child(car)
	car.global_position = Vector3(0, 0.6, 60)
	car.global_basis = Basis.IDENTITY
	car.bot = true
	rig = null
	t = 0
	rec = {"pitch_max": 0.0, "pitch_min": 0.0, "roll_turn": 0.0, "rest_dev": 0.0, "rest_sq": 0.0,
		"drop_min": 0.0, "drop_after": [], "drop_corner_spread": 0.0, "replay_roll": 0.0,
		"sand_var": 0.0, "sand_n": 0, "sand_mean": 0.0, "path": []}


func _phase(tt: int) -> Array:
	var total := 0
	for ph in PHASES:
		if tt < total + int(ph[1]):
			return [ph[0], tt - total, ph[2]]
		total += int(ph[1])
	return ["", 0, {}]


func _physics_process(_d: float) -> bool:
	f += 1
	if f < 5:
		return false
	var old := main.get_node_or_null("Car") as RCCar
	if old:
		old.visible = false
		old.process_mode = Node.PROCESS_MODE_DISABLED
	if run_i < 0:
		_start_run()
		return false
	if car == null:
		return false
	if rig == null:
		rig = car.rc_rig
		if rig == null:
			return false
		_ok(rig.new_motion == runs[run_i][1], "%s: switch %s reaches the rig" % [runs[run_i][0], "on" if runs[run_i][1] else "off"])
	t += 1
	var ph := _phase(t)
	var name: String = ph[0]
	var k: int = ph[1]
	var on: bool = runs[run_i][1]
	var sp: Transform3D = rig._sprung.transform
	var pitch := rig._pitch.x
	var roll := rig._roll.x
	match name:
		"rest":
			car.bot_input = {}
			if k > 40:
				var dev := sp.origin.length() + absf(pitch) + absf(roll)
				rec.rest_dev = maxf(float(rec.rest_dev), dev)
				if on:
					for c in rig._corners:
						rec.rest_sq = maxf(float(rec.rest_sq), float(c.squash))
		"launch":
			car.bot_input = ph[2]
			rec.pitch_max = maxf(float(rec.pitch_max), pitch)
			(rec.path as Array).append(car.global_position)
		"turn":
			car.bot_input = ph[2]
			if k > 40:
				rec.roll_turn = minf(float(rec.roll_turn), roll) if absf(roll) > 0 else float(rec.roll_turn)
				rec.shown_roll = minf(float(rec.get("shown_roll", 0.0)), sp.basis.get_euler().z)
			(rec.path as Array).append(car.global_position)
		"brake":
			car.bot_input = ph[2]
			rec.pitch_min = minf(float(rec.pitch_min), pitch)
		"stop":
			car.bot_input = {}
			if k == 0:
				car.velocity = Vector3.ZERO
		"drop":
			car.bot_input = {}
			if k == 0:
				car.global_position = Vector3(0, 4.0, 40)
				car.global_basis = Basis(Vector3.RIGHT, 0.12)   # nose down a little: the front lands first
				car.velocity = Vector3.ZERO
				rig.reset_motion()
			else:
				rec.drop_min = minf(float(rec.drop_min), rig._heave.x)
				(rec.drop_after as Array).append(rig._heave.x)
				if on and car.is_on_floor():
					var tr: Array = rig._corners.map(func(c): return float(c.travel))
					rec.drop_corner_spread = maxf(float(rec.drop_corner_spread), (tr.max() as float) - (tr.min() as float))
		"replay":
			# Physics off, moved by hand along a left curve (what a replay does).
			if k == 0:
				car.set_physics_process(false)
				car.global_position = Vector3(0, 0.15, 30)
				car.global_basis = Basis.IDENTITY
				if on:
					car.look_air = 0
			var a := float(k) / 60.0 * 1.2
			var rad := 12.0
			var p := Vector3(-rad + rad * cos(a), car.global_position.y, 30.0 - rad * sin(a))
			var dir := Vector3(-sin(a), 0, -cos(a))
			car.velocity = dir * rad * 1.2
			car.global_transform = Transform3D(Basis.looking_at(dir, Vector3.UP), p)
			car.speed = rad * 1.2
			car.animate_wheels(0.6, 1.0 / 60.0)
			if k > 30:
				rec.replay_roll = maxf(float(rec.replay_roll), absf(rig._roll.x))
			if k == 89:
				car.look_air = -1
				car.set_physics_process(true)
		"sand":
			if k == 0:
				sand = StaticBody3D.new()
				var cs := CollisionShape3D.new()
				var bx := BoxShape3D.new()
				bx.size = Vector3(30, 1, 60)
				cs.shape = bx
				sand.add_child(cs)
				sand.set_meta("surface", "sand")
				main.add_child(sand)
				sand.global_position = Vector3(60, -0.45, 0)
				car.global_position = Vector3(60, 0.6, 25)
				# (A camera beside the car: the wheels only check the ground near one.)
				var cam := Camera3D.new()
				car.add_child(cam)
				cam.position = Vector3(3, 2, 3)
				RCRig.cameras.append(cam)
				car.global_basis = Basis.IDENTITY
				car.velocity = Vector3.ZERO
				rig.reset_motion()
			car.bot_input = ph[2]
			if k == 100 and on:
				print("INFO  sand: on floor %s, corners %s" % [car.is_on_floor(), rig._corners.map(func(c): return [c.surface, c.hit, snappedf(float(c.bump), 0.0001)])])
			if k > 50 and on:
				for c in rig._corners:
					rec.sand_mean = float(rec.sand_mean) + float(c.bump)
					rec.sand_var = float(rec.sand_var) + float(c.bump) * float(c.bump)
					rec.sand_n = int(rec.sand_n) + 1
		"":
			RCRig.cameras.clear()
			_report()
			_start_run()
	return false


func _report() -> void:
	var id: String = runs[run_i][0]
	var on: bool = runs[run_i][1]
	var tag := "%s %s" % [id, "ON " if on else "OFF"]
	print("INFO  %s: shown turn roll %+.2f deg (after the tire cap)" % [tag, rad_to_deg(float(rec.get("shown_roll", 0.0)))])
	print("INFO  %s: launch pitch %+.2f deg, turn roll %+.2f deg, brake pitch %+.2f deg, replay-like roll %.2f deg, drop low %.4f" % [tag,
		rad_to_deg(rec.pitch_max), rad_to_deg(rec.roll_turn), rad_to_deg(rec.pitch_min), rad_to_deg(rec.replay_roll), rec.drop_min])
	paths[tag] = rec.path
	_ok(float(rec.rest_dev) < 0.002, "%s: parked pose as Dec 1 (deviation %.5f)" % [tag, rec.rest_dev])
	if on:
		var prof := CarMotion.profile(str(car.car_class))
		_ok(float(rec.rest_sq) < 0.001, "%s: parked tires not squashed (%.4f)" % [tag, rec.rest_sq])
		_ok(float(rec.pitch_max) > deg_to_rad(0.5), "%s: nose up speeding up" % tag)
		_ok(float(rec.roll_turn) < -deg_to_rad(0.5), "%s: rolls out (right) in a left turn" % tag)
		_ok(absf(float(rec.roll_turn)) <= deg_to_rad(float(prof.roll)) * 1.31, "%s: roll within its profile (%.1f deg max)" % [tag, prof.roll])
		_ok(float(rec.pitch_min) < -deg_to_rad(0.5), "%s: nose down braking" % tag)
		_ok(float(rec.get("shown_roll", 0.0)) <= minf(float(rec.roll_turn), deg_to_rad(-8.4)) + 0.0005 or absf(float(rec.get("shown_roll", 0.0))) >= absf(float(rec.roll_turn)) - 0.0005 or absf(float(rec.get("shown_roll", 0.0))) >= deg_to_rad(8.4), "%s: shown lean at least Dec 1's (%.2f deg)" % [tag, rad_to_deg(float(rec.get("shown_roll", 0.0)))])
		_ok(float(rec.replay_roll) > deg_to_rad(0.5), "%s: leans in a replay-like turn (physics off)" % tag)
		_ok(float(rec.drop_corner_spread) > 0.0005, "%s: corners compress differently on a tilted landing (%.4f)" % [tag, rec.drop_corner_spread])
		# Rebound: the heave crosses back above its low point, then settles.
		var hv: Array = rec.drop_after
		var lo := 0
		for i in hv.size():
			if float(hv[i]) < float(hv[lo]):
				lo = i
		var rebound := false
		for i in range(lo, hv.size()):
			if float(hv[i]) > 0.0:
				rebound = true
		_ok(float(hv[lo]) < -0.001, "%s: the body drops on landing (%.4f)" % [tag, hv[lo]])
		_ok(rebound, "%s: and rebounds" % tag)
		_ok(absf(float(hv.back())) < 0.002, "%s: and settles (%.5f at the end)" % [tag, hv.back()])
		var n := maxi(int(rec.sand_n), 1)
		var sd := sqrt(maxf(float(rec.sand_var) / n - pow(float(rec.sand_mean) / n, 2), 0.0))
		_ok(sd > 0.0005, "%s: wheels over their own bumps on sand (spread %.4f)" % [tag, sd])
	else:
		_ok(float(rec.replay_roll) < deg_to_rad(0.05), "%s: (old) no lean in a replay-like turn: the stale-air bug, as on Dec 1" % tag)


func _finish() -> void:
	# Handling: the same path with the switch on and off.
	for id in CARS:
		var a: Array = paths.get("%s ON " % id, [])
		var b: Array = paths.get("%s OFF" % id, [])
		var worst := 0.0
		for i in mini(a.size(), b.size()):
			worst = maxf(worst, (a[i] as Vector3).distance_to(b[i]))
		_ok(a.size() > 0 and a.size() == b.size() and worst < 0.001, "%s: same path with the switch on and off (worst %.6f)" % [id, worst])
	_smooth_test()
	print("CAR_MOTION_DONE fails=%d" % fails)
	quit(1 if fails > 0 else 0)


## RaceReplay._smooth on made-up samples: a circle (continuous speed), then a
## hit (the speed reverses): the hit piece is a straight line.
func _smooth_test() -> void:
	var rr := RaceReplay.new()
	var d := PackedFloat32Array()
	var n := 60
	for i in n:
		var a := float(i) / RaceReplay.RATE
		var p := Vector3(10.0 * cos(a), 0, 10.0 * sin(a))
		if i >= 40:
			p = Vector3(10.0 * cos(40.0 / RaceReplay.RATE), 0, 10.0 * sin(40.0 / RaceReplay.RATE)) - Vector3(0, 0, 0.3) * (i - 40)
		var row := [p.x, p.y, p.z, 0, 0, 0, 1, 0, 0, 0, 1, 10, 0, 0, 0, 0, 0]
		d.append_array(row)
	rr._data = [d]
	var worst_jump := 0.0
	var last := Vector3.INF
	for j in range(0, 2800):
		var tt := (10.0 + j * 0.01) / RaceReplay.RATE
		if tt * RaceReplay.RATE > 38.0:
			break
		var v: Vector3 = rr._smooth(0, tt)[1]
		if last != Vector3.INF:
			worst_jump = maxf(worst_jump, v.distance_to(last))
		last = v
	_ok(worst_jump < 0.05, "replay curve: the speed changes smoothly on a circle (worst step %.4f)" % worst_jump)
	# The hit at sample 40: between 40 and 41 the curve stays on the straight line.
	var p40 := rr._pt(d, 40)
	var p41 := rr._pt(d, 41)
	var mid: Vector3 = rr._smooth(0, 40.5 / RaceReplay.RATE)[0]
	_ok(mid.distance_to((p40 + p41) * 0.5) < 0.0005, "replay curve: straight through a hit (off by %.5f)" % mid.distance_to((p40 + p41) * 0.5))
	rr.free()
