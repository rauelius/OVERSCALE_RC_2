extends SceneTree
## Cheshire Circuit (Basher Park L7, competition 2): the career pieces placed
## on Oct 15 (laptops 4 and 5, the Hidden Hard Drive, the named gaps) and
## the competition run.
##   static: each new pickup isn't inside anything and has a floor (or rail)
##           under it; each gap's take-off and landing boxes have a surface
##           in them the car can be on (or a rail through them)
##   drive:  a career run; the car is put at a sensible start and DRIVEN
##           (accelerate held, Y pressed by the beam): the I-beam line (the
##           hard drive, the BRIDGE SKID SLIDE), the mega ramp
##           (laptop 4, the CORNER BOWL LAUNCH WALL), the spine both ways
##           (SPINE TRANSFER), the gap decks (laptop 5, MIND THE GAP), the
##           five-stair (THE FIVE-STAIR)
##   comp:   the competition run: 2 minutes, nothing to collect, the medal
##           line, the mega gap driven and scored in the combo (and its
##           repeat at 75%), past gold: GOLD, 1st, Orange Oval unlocked
## Run: godot --headless --path . --fixed-fps 60 -s res://tools/tests/cheshire_skatepark_career_test.gd
## Saves go to user://test_cheshire_career.json / test_cheshire_counts.json.

const BasherCareer := preload("res://scripts/stunt/basher_career.gd")
const PARK := "cheshire_skatepark"
const SCENE := "res://scenes/basher/cheshire_skatepark.tscn"
const TEST_SAVE := "user://test_cheshire_career.json"
const TEST_COUNTS := "user://test_cheshire_counts.json"

## The pieces this park's builder placed (node names under Skatepark/Career).
const PICKUPS := ["Laptop4", "Laptop5", "HardDrive"]
## Drives: start, heading, speed, frames; Y pressed when within 4.5 m of
## `grab` (if set); the gap (upper case) and pickups expected.
var DRIVES := [
	{"name": "I-beam line", "at": Vector3(84.0, 10.2, -26.0), "fwd": Vector3(-1, 0, 0), "speed": 26.0, "frames": 420,
		"grab": Vector3(58.0, 16.3, -26.0), "gap": "BRIDGE SKID SLIDE", "drive": true},
	{"name": "mega ramp", "at": Vector3(-109.0, 22.6, -89.0), "fwd": Vector3(1, 0, 0), "speed": 8.0, "frames": 480,
		"gap": "CORNER BOWL LAUNCH WALL", "laptops": ["4"]},
	{"name": "spine (main to spine bowl)", "at": Vector3(-50.0, -6.4, -34.0), "fwd": Vector3(0, 0, 1), "speed": 17.0, "frames": 240,
		"gap": "SPINE TRANSFER"},
	{"name": "spine (spine bowl to main)", "at": Vector3(-50.0, -3.0, 6.0), "fwd": Vector3(0, 0, -1), "speed": 17.0, "frames": 240,
		"gap": "SPINE TRANSFER"},
	{"name": "gap decks", "at": Vector3(40.0, 0.6, 28.0), "fwd": Vector3(1, 0, 0), "speed": 22.0, "frames": 240,
		"gap": "MIND THE GAP", "laptops": ["5"]},
	{"name": "five-stair", "at": Vector3(18.0, 3.1, 50.0), "fwd": Vector3(0, 0, -1), "speed": 18.0, "frames": 200,
		"gap": "THE FIVE-STAIR"},
]

var main: Node
var mgr: StuntManager
var car: RCCar
var rig: StuntRig
var t := 0
var phase := "load_career"
var fails := 0
var di := 0
var data := {}
var trace: Array[String] = []


func _initialize() -> void:
	for p in [TEST_SAVE, TEST_COUNTS]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	BasherCareer.reset(TEST_SAVE, TEST_COUNTS)
	Roster.selected = Roster.index_of("noah")


func _ok(c: bool, what: String) -> void:
	print(("PASS  " if c else "FAIL  ") + what)
	if not c:
		fails += 1


func _go(p: String) -> void:
	phase = p
	t = 0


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
	return true


func _place(at: Vector3, fwd: Vector3, spd: float) -> void:
	if car.is_grinding:
		car._end_grind(Vector3.ZERO)
	car.global_transform = Transform3D(Basis.looking_at(fwd, Vector3.UP), at)
	car.velocity = fwd * spd
	car.speed = spd
	car.up_direction = Vector3.UP
	car.reset_physics_interpolation()


func _release() -> void:
	for a in ["accelerate", "stunt_lock", "jump", "boost"]:
		Input.action_release(a)


func _physics_process(_d: float) -> bool:
	t += 1
	if t > 60 * 60:
		_ok(false, "phase %s timed out" % phase)
		return _finish()
	match phase:
		"load_career":
			_load(BasherCareer.CAREER)
			_go("career")
		"career":
			if not _wait_run() or t < 5:
				return false
			mgr.time_left = 9999.0
			_ok(mgr.mode == "career", "career: %s runs as a career run" % PARK)
			_ok(mgr.laptop_total == 5, "career: 5 laptops in the park (%d)" % mgr.laptop_total)
			var hd := _node("HardDrive") as StuntPickup
			_ok(hd != null and hd.visible and hd.monitoring, "career: the hard drive is there")
			_static_checks()
			di = 0
			_go("drive_start")
		"drive_start":
			if di >= DRIVES.size():
				_check_after_drives()
				_load(BasherCareer.COMPETITION)
				_go("comp")
				return false
			var dv: Dictionary = DRIVES[di]
			mgr.gaps.clear()
			rig._clear_combo()
			_release()
			_place(dv.at, dv.fwd, float(dv.speed))
			trace.clear()
			data["pressed_y"] = false
			_go("drive")
		"drive":
			var dv: Dictionary = DRIVES[di]
			Input.action_press("accelerate")
			if dv.has("grab") and not bool(data.pressed_y) and not car.is_grinding and car.global_position.distance_to(dv.grab) < 4.5:
				Input.action_press("stunt_lock")
				data["pressed_y"] = true
			elif bool(data.pressed_y):
				Input.action_release("stunt_lock")
			if t % 15 == 0:
				trace.append("%d %s v%.1f%s%s" % [t, car.global_position.snapped(Vector3.ONE * 0.1), car.velocity.length(), " floor" if car.is_on_floor() else "", " GRIND" if car.is_grinding else ""])
			var made := str(dv.gap) in mgr.gaps
			if t >= int(dv.frames) or (made and t > 30 and car.is_on_floor() and not car.is_grinding and _got_all(dv)):
				_release()
				_ok(made, "drive %s: %s scored (gaps %s)" % [dv.name, dv.gap, mgr.gaps])
				for l in dv.get("laptops", []):
					_ok(str(l) in mgr.laptops, "drive %s: laptop %s collected" % [dv.name, l])
				if bool(dv.get("drive", false)):
					_ok(mgr.hard_drive, "drive %s: the hard drive collected" % dv.name)
				if not made:
					for ln in trace:
						print("    ", ln)
				di += 1
				_go("drive_settle")
		"drive_settle":
			if t >= 20:
				_go("drive_start")
		"comp":
			if not _wait_run() or t < 5:
				return false
			_ok(mgr.mode == "competition", "comp: %s runs as a competition" % PARK)
			_ok(is_equal_approx(mgr.run_seconds, 120.0), "comp: two minutes (%.0f s)" % mgr.run_seconds)
			var shown := 0
			for pk in main.find_children("*", "StuntPickup", true, false):
				if pk.visible or pk.monitoring:
					shown += 1
			_ok(shown == 0, "comp: no letters, laptops or hard drive (%d showing)" % shown)
			_ok(mgr.hud._target.text == "BRONZE 20,000", "comp: the HUD's medal line (%s)" % mgr.hud._target.text)
			_ok(main.get_tree().get_nodes_in_group("stunt_gaps").size() == 6, "comp: the park's 6 gap zones are live")
			data["s0"] = mgr.score
			mgr.gaps.clear()
			rig._clear_combo()
			_place(Vector3(-109.0, 22.6, -89.0), Vector3(1, 0, 0), 8.0)
			_go("comp_drive")
		"comp_drive":
			Input.action_press("accelerate")
			if "CORNER BOWL LAUNCH WALL" in mgr.gaps and car.is_on_floor() and t > 30:
				_release()
				_ok(true, "comp: CORNER BOWL LAUNCH WALL made in the competition run")
				_go("comp_bank")
			elif t > 480:
				_release()
				_ok(false, "comp: CORNER BOWL LAUNCH WALL made in the competition run (gaps %s)" % [mgr.gaps])
				_go("comp_bank")
		"comp_bank":
			car.velocity = Vector3.ZERO
			if t < 150:
				return false
			var gained := mgr.score - int(data.s0)
			_ok(not rig.in_combo() and gained >= 3000, "comp: the gap banked with its combo (+%d)" % gained)
			data["s1"] = mgr.score
			mgr._combo_pts = {"CORNER BOWL LAUNCH WALL": 3000}
			mgr._on_banked(3000, 3000, 1, ["CORNER BOWL LAUNCH WALL"])
			_ok(mgr.score - int(data.s1) == 2250, "comp: the gap again scores 75%% (+%d)" % (mgr.score - int(data.s1)))
			for k in 12:
				var nm := "TEST TRICK %d" % k
				mgr._combo_pts = {nm: 4500}
				mgr._on_banked(4500, 4500, 1, [nm])
			_ok(mgr.score >= 50000 and mgr.hud._target.text == "GOLD!", "comp: past the gold line (%d, %s)" % [mgr.score, mgr.hud._target.text])
			data["final"] = mgr.score
			mgr.time_left = 0.05
			_go("comp_end")
		"comp_end":
			if t < 10:
				return false
			_ok(not mgr.running and mgr._overlay != null, "comp: the medal screen")
			BasherCareer.reload_save()
			var c: Dictionary = BasherCareer.record(PARK).comp
			_ok(str(c.medal) == "gold" and int(c.best) == int(data.final) and int(c.place) == 1, "comp: saved gold, best %d, place %d" % [int(c.best), int(c.place)])
			_ok("UNLOCKED: ORANGE OVAL" in mgr.end_lines, "comp: gold opens Orange Oval (%s)" % [mgr.end_lines])
			return _finish()
	return false


func _got_all(dv: Dictionary) -> bool:
	for l in dv.get("laptops", []):
		if not str(l) in mgr.laptops:
			return false
	if bool(dv.get("drive", false)) and not mgr.hard_drive:
		return false
	return true


func _check_after_drives() -> void:
	BasherCareer.reload_save()
	var r := BasherCareer.record(PARK)
	_ok(bool(r.hard_drive) and "4" in r.laptops and "5" in r.laptops, "career: the hard drive and laptops 4 and 5 saved (%s, %s)" % [r.hard_drive, r.laptops])


func _node(n: String) -> Node:
	var found := main.find_children(n, "", true, false)
	return found[0] if found.size() > 0 else null


## Not inside anything, a floor (or rail) under each pickup; a surface (or
## rail) in each gap's boxes.
func _static_checks() -> void:
	var space := (main as Node3D).get_world_3d().direct_space_state
	for n in PICKUPS:
		var pk := _node(n) as Node3D
		if pk == null:
			_ok(false, "static: %s placed" % n)
			continue
		var p := pk.global_position
		var buried := _buried(space, p + Vector3.UP * 0.6, 0.45)
		var fl := _ray(space, p + Vector3.UP * 0.2, p + Vector3.DOWN * 3.5)
		_ok(not buried and (not fl.is_empty() or _rail_near(p, 2.5)), "static: %s at %s: clear, %s under it" % [n, p.snapped(Vector3.ONE * 0.1), ("floor %.1f m" % (p.y - (fl.position as Vector3).y)) if not fl.is_empty() else "a rail"])
	for gp in main.get_tree().get_nodes_in_group("stunt_gaps"):
		for k in ["TakeOff", "Landing"]:
			# The zone as the gap built it (a box, maybe turned).
			var a := gp.get_node(k) as Area3D
			var sz := ((a.get_child(0) as CollisionShape3D).shape as BoxShape3D).size
			var xf := a.global_transform
			var hits := 0
			for fx in [-0.3, 0.0, 0.3]:
				for fz in [-0.3, 0.0, 0.3]:
					var top := xf * Vector3(sz.x * fx, sz.y * 0.5 + 0.5, sz.z * fz)
					var h := _ray(space, top, top + Vector3.DOWN * (sz.y + 1.5))
					if not h.is_empty() and (h.position as Vector3).y >= xf.origin.y - sz.y * 0.5 - 1.0:
						hits += 1
			var rail := _rail_in(xf, sz)
			_ok(hits > 0 or rail, "static: gap %s %s: a surface in it (%d of 9 probes)%s" % [gp.get("gap_name"), k, hits, " and a rail" if rail else ""])


func _ray(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b)
	if car:
		q.exclude = [car.get_rid()]
	return space.intersect_ray(q)


func _buried(space: PhysicsDirectSpaceState3D, p: Vector3, r: float) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = r
	q.shape = s
	q.transform = Transform3D(Basis.IDENTITY, p)
	if car:
		q.exclude = [car.get_rid()]
	return not space.intersect_shape(q, 1).is_empty()


func _rail_near(p: Vector3, d: float) -> bool:
	for r in main.get_tree().get_nodes_in_group("stunt_rails"):
		var sr := r as Path3D
		if sr.to_global(sr.curve.get_closest_point(sr.to_local(p))).distance_to(p) < d:
			return true
	return false


func _rail_in(xf: Transform3D, sz: Vector3) -> bool:
	var box := AABB(-sz * 0.5, sz)
	var inv := xf.affine_inverse()
	for r in main.get_tree().get_nodes_in_group("stunt_rails"):
		var sr := r as Path3D
		if str(sr.get("kind")) != "rail":
			continue
		var ln := sr.curve.get_baked_length()
		var o := 0.0
		while o <= ln:
			if box.has_point(inv * sr.to_global(sr.curve.sample_baked(o))):
				return true
			o += 1.0
	return false


func _finish() -> bool:
	_release()
	BasherCareer.stop()
	print("CHESHIRE CAREER: %d failed" % fails)
	quit(0 if fails == 0 else 1)
	return true
