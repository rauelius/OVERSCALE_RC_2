extends SceneTree
## Meriden Skatepark, the career pieces (Oct 15) placed by
## tools/build_basher_meriden_skatepark.gd (_career):
##   static: laptops 4 and 5 and the Hidden Hard Drive aren't buried and
##           have a floor (or a rail) under them; every gap's take-off has a
##           surface under it and its landing box holds a surface
##   career: a career run: DRIVEN (real physics, the accelerator held,
##           steering toward an aim point; no forcing): laptop 4 (drop into
##           the kidney, up the island), laptop 5 (down the snake run), the
##           Hidden Hard Drive (along the half pipe's north deck), and each
##           gap: El Viento (the spine transfer), Love Seat Leap, Office
##           Hours (the roof kicker), the Five-Stair
##   comp:   a COMPETITION run on the same park: two minutes, nothing to
##           collect showing, El Viento driven again: in the combo, banked
##           (+5,000 or more), then the run ends on the medal screen
## Run: godot --headless --path . --fixed-fps 60 -s res://tools/tests/meriden_skatepark_career_test.gd
## Saves go to user://test_meriden_career.json / test_meriden_counts.json.
## Env ONLY=<case name> runs one drive case; DBG=1 traces the car.

const BasherCareer := preload("res://scripts/stunt/basher_career.gd")
const PARK := "meriden_skatepark"
const SCENE := "res://scenes/basher/meriden_skatepark.tscn"
const TEST_SAVE := "user://test_meriden_career.json"
const TEST_COUNTS := "user://test_meriden_counts.json"

## Drive cases: start point, aim point (steered toward, flat), start speed,
## seconds; what must happen: a gap name in the manager's list, or a node
## (by name under Skatepark/Career) taken / done. Optional "jump" (frame),
## "lock" ([from, to] frames holding Y), "throttle" (0..1).
var CASES := [
	{"name": "laptop 4 (kidney island)", "node": "Laptop4", "at": Vector3(24, 0.6, -21), "aim": Vector3(-9, 0, -21), "speed": 9.0, "secs": 6.0, "throttle": 0.5},
	{"name": "laptop 5 (snake run roller)", "node": "Laptop5", "at": Vector3(-97, -1.4, 75), "aim": Vector3(-100.2, 0, 46), "speed": 12.0, "secs": 6.0, "path": [Vector3(-94.7, 0, 62), Vector3(-100.2, 0, 46)]},
	{"name": "hard drive (half pipe north deck)", "node": "HardDrive", "at": Vector3(-46, 0.6, -92.4), "aim": Vector3(30, 0, -92.4), "speed": 10.0, "secs": 9.0, "throttle": 0.6},
	{"name": "El Viento Gap", "gap": "EL VIENTO GAP", "at": Vector3(-9, 0.6, 33), "aim": Vector3(-9, 0, -40), "speed": 20.0, "secs": 7.0},
	# (No El Viento for rolling over the spine slowly, or for the transfer
	# the other way, kidney -> medium bowl.)
	{"name": "no gap: rolling over the spine", "none": true, "at": Vector3(-9, -4.4, 16), "aim": Vector3(-9, 0, -30), "speed": 6.0, "secs": 4.0, "throttle": 0.35},
	{"name": "no gap: kidney -> medium bowl", "none": true, "at": Vector3(-9, -5.0, -14), "aim": Vector3(-9, 0, 40), "speed": 20.0, "secs": 4.0},
	{"name": "Love Seat Leap", "gap": "LOVE SEAT LEAP", "at": Vector3(-14, -1.75, 50), "aim": Vector3(-14, 0, 0), "speed": 22.0, "secs": 6.0},
	{"name": "Office Hours", "gap": "OFFICE HOURS", "at": Vector3(10, 2.1, -56.5), "aim": Vector3(-70, 0, -56.5), "speed": 24.0, "secs": 6.0, "jump": 78},
	{"name": "Meriden Five-Stair", "gap": "MERIDEN FIVE-STAIR", "at": Vector3(70, 3.0, 80), "aim": Vector3(70, 0, 30), "speed": 18.0, "secs": 5.0},
]
const COMP_CASE := {"name": "El Viento Gap (competition)", "gap": "EL VIENTO GAP", "at": Vector3(-9, 0.6, 33), "aim": Vector3(-9, 0, -40), "speed": 20.0, "secs": 7.0}

var main: Node
var mgr: StuntManager
var car: RCCar
var rig: StuntRig
var t := 0
var phase := "static"
var fails := 0
var ci := 0
var cur: Dictionary = {}
var data := {}
var max_y := -INF
var trace: Array[String] = []


func _initialize() -> void:
	for p in [TEST_SAVE, TEST_COUNTS]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	BasherCareer.reset(TEST_SAVE, TEST_COUNTS)
	Roster.selected = Roster.index_of("samantha")
	var only := OS.get_environment("ONLY")
	if only != "":
		CASES = CASES.filter(func(c): return str(c.name) == only)


func _ok(c: bool, what: String) -> void:
	print(("PASS  " if c else "FAIL  ") + what)
	if not c:
		fails += 1


func _load(mode: String) -> void:
	if main:
		main.queue_free()
	BasherCareer.begin(PARK, mode)
	main = load(SCENE).instantiate()
	mgr = null
	car = null
	root.add_child(main)


func _wait_run() -> bool:
	mgr = main.get_node_or_null("StuntManager") as StuntManager
	car = main.get_node_or_null("Car1") as RCCar
	if mgr == null or car == null or not mgr.running:
		return false
	rig = car.get_node("StuntRig") as StuntRig
	mgr.time_left = 9999.0
	return true


func _career_node(n: String) -> Node3D:
	return main.find_child(n, true, false) as Node3D


func _release() -> void:
	for a in ["accelerate", "steer_left", "steer_right", "jump", "stunt_lock", "drift", "brake"]:
		Input.action_release(a)


func _place(at: Vector3, aim: Vector3, spd: float) -> void:
	var fwd := Vector3(aim.x - at.x, 0, aim.z - at.z).normalized()
	car.global_transform = Transform3D(Basis.looking_at(fwd, Vector3.UP), at)
	car.velocity = fwd * spd
	car.speed = spd
	car.up_direction = Vector3.UP
	car.reset_physics_interpolation()


## Hold the throttle and steer (flat) toward the case's next aim point.
func _drive(c: Dictionary) -> void:
	var thr := float(c.get("throttle", 1.0))
	Input.action_press("accelerate", thr)
	var aim: Vector3 = c.aim
	if c.has("path"):
		var path: Array = c.path
		var k := int(data.get("wp", 0))
		while k < path.size() - 1 and Vector2(car.global_position.x - (path[k] as Vector3).x, car.global_position.z - (path[k] as Vector3).z).length() < 4.0:
			k += 1
		data["wp"] = k
		aim = path[k]
	var fwd := -car.global_basis.z
	fwd.y = 0.0
	var to := aim - car.global_position
	to.y = 0.0
	if fwd.length() > 0.1 and to.length() > 1.0 and car.is_on_floor():
		var ang := fwd.normalized().signed_angle_to(to.normalized(), Vector3.UP)
		var s := clampf(ang * 2.0, -1.0, 1.0)
		Input.action_release("steer_left")
		Input.action_release("steer_right")
		if s > 0.02:
			Input.action_press("steer_left", s)
		elif s < -0.02:
			Input.action_press("steer_right", -s)
	else:
		Input.action_release("steer_left")
		Input.action_release("steer_right")
	if c.has("jump"):
		if t == int(c.jump):
			Input.action_press("jump")
		elif t == int(c.jump) + 4:
			Input.action_release("jump")
	if c.has("lock"):
		var w: Array = c.lock
		if t == int(w[0]):
			Input.action_press("stunt_lock")
		elif t == int(w[1]):
			Input.action_release("stunt_lock")


func _done(c: Dictionary) -> bool:
	if c.has("gap"):
		return mgr.gaps.count(str(c.gap)) > int(data.get("g0", 0))
	var n := _career_node(str(c.node))
	if n == null:
		return false
	if n.get("taken") != null:
		return bool(n.get("taken"))
	return bool(n.get("done"))


func _start_case(c: Dictionary) -> void:
	cur = c
	t = 0
	max_y = -INF
	data["wp"] = 0
	data["g0"] = mgr.gaps.count(str(c.get("gap", "")))
	data["gaps0"] = mgr.gaps.size()
	trace.clear()
	_release()
	_place(c.at, c.aim, float(c.speed))


## Returns true when the case is over.
func _tick_case() -> bool:
	_drive(cur)
	max_y = maxf(max_y, car.global_position.y)
	if OS.get_environment("DBG") != "" and t % 10 == 0:
		trace.append("    t=%d pos %s vel %s floor %s grind %s combo %s" % [t, car.global_position.snapped(Vector3.ONE * 0.1), car.velocity.snapped(Vector3.ONE * 0.1), car.is_on_floor(), car.is_grinding, rig.combo_names])
	if cur.has("none"):
		if t > int(float(cur.secs) * 60.0):
			var made := mgr.gaps.slice(int(data.gaps0))
			_ok(made.is_empty(), "drive: %s: no gap (%s; ended at %s, top y %.1f)" % [cur.name, made, car.global_position.round(), max_y])
			_release()
			return true
		return false
	if _done(cur):
		var also := mgr.gaps.slice(int(data.gaps0)).filter(func(n): return n != str(cur.get("gap", "")))
		_ok(true, "drive: %s (%.1f s, top y %.1f)" % [cur.name, t / 60.0, max_y])
		_ok(also.is_empty(), "drive: %s: no other gap fired on the way (%s)" % [cur.name, also])
		_release()
		return true
	if t > int(float(cur.secs) * 60.0):
		_ok(false, "drive: %s: not made in %.0f s (ended at %s, top y %.1f, gaps %s, combo %s)" % [cur.name, float(cur.secs), car.global_position.round(), max_y, mgr.gaps, rig.combo_names])
		for l in trace:
			print(l)
		_release()
		return true
	return false


func _physics_process(_d: float) -> bool:
	t += 1
	if t > 60 * 120:
		_ok(false, "phase %s timed out" % phase)
		return _finish()
	match phase:
		"static":
			_load(BasherCareer.CAREER)
			phase = "static_wait"
			t = 0
		"static_wait":
			if not _wait_run() or t < 10:
				return false
			_static_checks()
			ci = 0
			phase = "case_start"
		"case_start":
			if ci >= CASES.size():
				_load(BasherCareer.COMPETITION)
				phase = "comp_wait"
				t = 0
				return false
			_start_case(CASES[ci])
			phase = "case"
		"case":
			if _tick_case():
				ci += 1
				# (Let a combo bank before the next one.)
				phase = "settle"
				t = 0
		"settle":
			if t > 90:
				phase = "case_start"
		"comp_wait":
			if not _wait_run() or t < 10:
				return false
			_ok(mgr.mode == "competition", "competition: Meriden runs as a competition (%s)" % mgr.mode)
			var shown := 0
			for pk in main.find_children("*", "StuntPickup", true, false):
				if pk.visible or pk.monitoring:
					shown += 1
			_ok(shown == 0, "competition: no letters, laptops or hard drive showing (%d)" % shown)
			_ok(main.get_tree().get_nodes_in_group("stunt_gaps").size() == 4, "competition: the park's 4 gaps are live")
			data["s0"] = mgr.score
			_start_case(COMP_CASE)
			phase = "comp_case"
		"comp_case":
			if _tick_case():
				phase = "comp_bank"
				t = 0
		"comp_bank":
			# Hands off: roll to a stop, the combo banks.
			if t < 240 and rig.in_combo():
				return false
			var gained := mgr.score - int(data.s0)
			_ok("EL VIENTO GAP" in mgr.gaps and gained >= 5000, "competition: EL VIENTO GAP banked into the score (+%d)" % gained)
			mgr.time_left = 0.05
			phase = "comp_end"
			t = 0
		"comp_end":
			if t < 15:
				return false
			_ok(not mgr.running and mgr._overlay != null, "competition: the run ends on the medal screen")
			BasherCareer.reload_save()
			var r := BasherCareer.record(PARK)
			_ok(int((r.comp as Dictionary).get("runs", 0)) == 1, "competition: saved to the career (%s)" % [r.comp])
			return _finish()
	return false


func _static_checks() -> void:
	var space := (main as Node3D).get_world_3d().direct_space_state
	for n in ["Laptop4", "Laptop5", "HardDrive"]:
		var a := _career_node(n)
		_ok(a != null, "static: %s placed" % n)
		if a == null:
			continue
		var p := a.global_position
		_ok(not _buried(space, p + Vector3.UP * 0.6), "static: %s at %s isn't inside anything" % [n, p.round()])
		_ok(_ray(space, p + Vector3.UP * 0.2, p + Vector3.DOWN * 3.5) != null or _rail_near(p), "static: %s has a floor or a rail under it" % n)
	var hd := _career_node("HardDrive")
	_ok(hd != null and hd.visible and (hd as Area3D).monitoring, "static: career run: the hard drive is live")
	var gaps := main.get_tree().get_nodes_in_group("stunt_gaps")
	_ok(gaps.size() == 4, "static: 4 gaps (%d)" % gaps.size())
	for g in gaps:
		var tk: AABB = g.get("takeoff")
		var ld: AABB = g.get("landing")
		# (A few points over the take-off box, off the whole metre: a floor
		# within 12 m under one of them, or a rail through the box.)
		var under := false
		for fx: float in [0.5, 0.2, 0.8]:
			for fz: float in [0.5, 0.2, 0.8]:
				var q := tk.position + Vector3(tk.size.x * fx + 0.137, 0, tk.size.z * fz + 0.137)
				if _ray(space, Vector3(q.x, tk.end.y, q.z), Vector3(q.x, tk.position.y - 12.0, q.z)) != null:
					under = true
		_ok(under or _rail_in(tk), "static: gap %s: something to take off from under its take-off zone (or a rail through it)" % g.get("gap_name"))
		var lc := ld.get_center()
		var lh = _ray(space, Vector3(lc.x, ld.end.y, lc.z), Vector3(lc.x, ld.position.y - 0.1, lc.z))
		_ok(lh != null, "static: gap %s: a surface inside its landing zone (at %s)" % [g.get("gap_name"), lh.round() if lh != null else "-"])


func _ray(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> Variant:
	var q := PhysicsRayQueryParameters3D.create(a, b)
	q.exclude = [car.get_rid()] if car else []
	var r := space.intersect_ray(q)
	return null if r.is_empty() else r.position


func _buried(space: PhysicsDirectSpaceState3D, p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.3
	q.shape = s
	q.transform = Transform3D(Basis.IDENTITY, p)
	q.exclude = [car.get_rid()] if car else []
	return not space.intersect_shape(q, 1).is_empty()


func _rail_near(p: Vector3) -> bool:
	for r in main.get_tree().get_nodes_in_group("stunt_rails"):
		var sr := r as Path3D
		var c := sr.curve.get_closest_point(sr.to_local(p))
		if sr.to_global(c).distance_to(p) < 2.5:
			return true
	return false


func _rail_in(box: AABB) -> bool:
	for r in main.get_tree().get_nodes_in_group("stunt_rails"):
		var sr := r as Path3D
		var ln := sr.curve.get_baked_length()
		var o := 0.0
		while o <= ln:
			if box.has_point(sr.to_global(sr.curve.sample_baked(o))):
				return true
			o += 0.5
	return false


func _finish() -> bool:
	_release()
	BasherCareer.stop()
	print("MERIDEN CAREER: %d failed" % fails)
	quit(0 if fails == 0 else 1)
	return true
