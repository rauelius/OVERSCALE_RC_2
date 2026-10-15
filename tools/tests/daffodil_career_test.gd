extends SceneTree
## Daffodil Festival, the career pieces (Oct 15) placed by
## tools/build_basher_daffodil.gd (_career):
##   static: laptops 4 and 5, the Hidden Hard Drive and the five valves
##           aren't buried and have a floor (or a rail) under them, room
##           round each valve; every gap's take-off has a surface under it
##           and its landing box holds a surface
##   free:   Free Play: the valves and the hard drive aren't there (hidden,
##           no collision); the gaps are live
##   career: a career run, DRIVEN (real physics, the accelerator held,
##           steering toward aim points; no forcing): laptop 4 (Y onto the
##           fallen-log rail), laptop 5 (over the stone arch bridge onto the
##           duck island), the Hidden Hard Drive (along the Ferris wheel's
##           loading platform, Y onto the rim, up to its top), each valve
##           driven into, and the gaps (Ferris Fling off the rim's top,
##           Ring Toss Drop off a booth counter, the Mirror Lake Dock Gap)
## Run: godot --headless --path . --fixed-fps 60 -s res://tools/tests/daffodil_career_test.gd
## Saves go to user://test_daffodil_career.json / test_daffodil_counts.json.
## Env ONLY=<case name> runs one drive case; DBG=1 traces the car.

const BasherCareer := preload("res://scripts/stunt/basher_career.gd")
const PARK := "daffodil"
const SCENE := "res://scenes/basher/daffodil.tscn"
const TEST_SAVE := "user://test_daffodil_career.json"
const TEST_COUNTS := "user://test_daffodil_counts.json"
const STATIC_NODES := ["Laptop4", "Laptop5", "HardDrive", "Valve1", "Valve2", "Valve3", "Valve4", "Valve5"]
const PROPS := ["Valve1", "Valve2", "Valve3", "Valve4", "Valve5"]
const GAP_COUNT := 3

## Drive cases: start point (its y is dropped onto the floor under it),
## aim point (steered toward, flat), start speed, seconds; what must happen:
## a gap name in the manager's list, or a node (by name) taken / done.
## Optional "path" (aim points in turn), "jump" (frame), "keys" ([[from,
## to, action], ...] frames held), "throttle", "allow" (other gaps that may
## fire on the way).
var CASES := [
	{"name": "laptop 4 (fallen-log rail)", "node": "Laptop4", "at": Vector3(75.3, 28, -164.3), "aim": Vector3(66.1, 0, -147.3), "speed": 10.0, "secs": 5.0, "keys": [[6, 10, "stunt_lock"]]},
	{"name": "laptop 5 (duck island, over the bridge)", "node": "Laptop5", "at": Vector3(-10.3, 1, 210.3), "aim": Vector3(-53.7, 0, 206.3), "speed": 10.0, "secs": 7.0, "throttle": 0.6},
	{"name": "hard drive (Ferris wheel rim)", "node": "HardDrive", "at": Vector3(-63.3, 13, 92.5), "aim": Vector3(-30, 0, 92.5), "speed": 12.0, "secs": 6.0, "jump": 22, "keys": [[30, 34, "stunt_lock"], [40, 44, "stunt_lock"]], "allow": ["FERRIS FLING"]},
	{"name": "valve 1 (Mirror Lake boardwalk)", "node": "Valve1", "at": Vector3(-12.7, 1.5, 217.3), "aim": Vector3(-12.7, 0, 229.3), "speed": 14.0, "secs": 3.0},
	{"name": "valve 2 (stage quarter pipe foot)", "node": "Valve2", "at": Vector3(16.3, 1.5, 204.3), "aim": Vector3(28.7, 0, 204.3), "speed": 14.0, "secs": 3.0},
	{"name": "valve 3 (down to the lower park)", "node": "Valve3", "at": Vector3(-4.7, 6.5, 130.3), "aim": Vector3(-4.7, 0, 143.3), "speed": 14.0, "secs": 3.0},
	{"name": "valve 4 (top of the midway)", "node": "Valve4", "at": Vector3(-16.7, 13, -80.3), "aim": Vector3(-16.7, 0, -66.3), "speed": 14.0, "secs": 3.0},
	{"name": "valve 5 (shuttle stop)", "node": "Valve5", "at": Vector3(-60.3, 1.5, 244.3), "aim": Vector3(-73.7, 0, 244.3), "speed": 14.0, "secs": 3.0},
	{"name": "Ferris Fling", "gap": "FERRIS FLING", "at": Vector3(-63.3, 13, 92.5), "aim": Vector3(-30, 0, 92.5), "speed": 12.0, "secs": 7.0, "jump": 22, "keys": [[30, 34, "stunt_lock"], [40, 44, "stunt_lock"]]},
	{"name": "Ring Toss Drop", "gap": "RING TOSS DROP", "at": Vector3(2.7, 6.5, 116.3), "aim": Vector3(2.7, 0, 170), "speed": 18.0, "secs": 4.0},
	{"name": "Mirror Lake Dock Gap", "gap": "MIRROR LAKE DOCK GAP", "at": Vector3(-20.3, 2, 185.3), "aim": Vector3(-64, 0, 185.3), "speed": 18.0, "secs": 3.0},
]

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
	for k: Array in c.get("keys", []):
		if t == int(k[0]):
			Input.action_press(str(k[2]))
		elif t == int(k[1]):
			Input.action_release(str(k[2]))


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
	var at: Vector3 = c.at
	var fl = _ray((main as Node3D).get_world_3d().direct_space_state, at + Vector3.UP * 2.0, at + Vector3.DOWN * 12.0)
	if fl != null:
		at.y = (fl as Vector3).y + 0.6
	_place(at, c.aim, float(c.speed))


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
		var allow: Array = cur.get("allow", [])
		var also := mgr.gaps.slice(int(data.gaps0)).filter(func(n): return n != str(cur.get("gap", "")) and not n in allow)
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
			_load(BasherCareer.FREE)
			phase = "free_wait"
			t = 0
		"free_wait":
			if not _wait_run() or t < 10:
				return false
			_ok(mgr.mode == "", "free: Daffodil runs as Free Play")
			var hd := _career_node("HardDrive")
			_ok(hd != null and not hd.visible and not (hd as Area3D).monitoring, "free: the hard drive isn't there")
			var off := 0
			for n in PROPS:
				var p := _career_node(n) as StaticBody3D
				if p and not p.visible and p.collision_layer == 0:
					off += 1
			_ok(off == PROPS.size(), "free: the valves are hidden, no collision (%d / %d)" % [off, PROPS.size()])
			_ok(main.get_tree().get_nodes_in_group("stunt_gaps").size() == GAP_COUNT, "free: the gaps are live")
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
				BasherCareer.reload_save()
				var r := BasherCareer.record(PARK)
				_ok((r.objects as Array).size() == 5 and bool(r.goals.get("objects", false)), "career: the five valves saved, the goal done (%s)" % [r.objects])
				_ok(bool(r.hard_drive) and (r.laptops as Array).has("4") and (r.laptops as Array).has("5"), "career: the hard drive and laptops 4 and 5 saved (%s)" % [r.laptops])
				return _finish()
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
	return false


func _static_checks() -> void:
	var space := (main as Node3D).get_world_3d().direct_space_state
	for n in STATIC_NODES:
		var a := _career_node(n)
		_ok(a != null, "static: %s placed" % n)
		if a == null:
			continue
		var p := a.global_position
		if not n in PROPS:
			_ok(not _buried(space, p + Vector3.UP * 0.6), "static: %s at %s isn't inside anything" % [n, p.round()])
		if n in PROPS:
			# A prop stands on the floor: the floor right under it, room round it.
			_ok(_ray(space, p + Vector3.UP * 0.3, p + Vector3.DOWN * 0.4) != null, "static: %s stands on a floor" % n)
			var clear := 0
			for d: Vector3 in [Vector3(2, 0, 0), Vector3(-2, 0, 0), Vector3(0, 0, 2), Vector3(0, 0, -2)]:
				if not _buried(space, p + d + Vector3.UP * 0.8):
					clear += 1
			_ok(clear >= 3, "static: %s has room round it to drive in (%d of 4 sides open)" % [n, clear])
		else:
			_ok(_ray(space, p + Vector3.UP * 0.2, p + Vector3.DOWN * 3.5) != null or _rail_near(p), "static: %s has a floor or a rail under it" % n)
	var hd := _career_node("HardDrive")
	_ok(hd != null and hd.visible and (hd as Area3D).monitoring, "static: career run: the hard drive is live")
	var gaps := main.get_tree().get_nodes_in_group("stunt_gaps")
	_ok(gaps.size() == GAP_COUNT, "static: %d gaps (%d)" % [GAP_COUNT, gaps.size()])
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
	print("DAFFODIL CAREER: %d failed" % fails)
	quit(0 if fails == 0 else 1)
	return true
