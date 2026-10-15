extends SceneTree
## Mark Twain Manor (Basher Park L9, the final competition): the career
## pieces placed on Oct 15 (laptops 4 and 5, the Hidden Hard Drive, the
## named gaps) and the competition run.
##   static: each new pickup isn't inside anything and has a floor (or rail)
##           under it; each gap's boxes have a surface (or a rail) in them
##   drive:  a career (free-roam) run; the car is put at a sensible start and
##           DRIVEN (accelerate held, Y pressed by a rail, A at a lip): the
##           maze (laptop 4), the billiard table (laptop 5), the turret
##           launch onto the roof and up to the ridge (TURRET TO ROOFTOP, the
##           hard drive), the parapet rail to the conservatory ridge, A off
##           the end, X in the air, Y at the ridge (CRESPONIA SKID SLIDE),
##           the cart launch onto the greenhouse (GREENHOUSE GRAB), the hay
##           loft railing out of the hay door
##           (MTMOUSE RAIL)
##   comp:   the competition run: 2 minutes, nothing to collect, the medal
##           line, the MTMouse Rail driven and scored in the combo (and its
##           repeat at 75%), past gold: GOLD, 1st, the career complete
## Run: godot --headless --path . --fixed-fps 60 -s res://tools/tests/twain_career_test.gd
## Saves go to user://test_twain_career.json / test_twain_counts.json.

const BasherCareer := preload("res://scripts/stunt/basher_career.gd")
const PARK := "twain"
const SCENE := "res://scenes/basher/twain.tscn"
const TEST_SAVE := "user://test_twain_career.json"
const TEST_COUNTS := "user://test_twain_counts.json"

const PICKUPS := ["Laptop4", "Laptop5", "HardDrive"]
const PROPS := []
## Drives: start, heading, speed, frames; optional: `way` (waypoints to
## steer through), `cap` (no gas over this speed), `boost_air` (X held
## once off a rail and in the air), `grabs` (press Y within 4.5 m of each in turn), `jump_x` / `jump_z`
## ([axis value, sign]: press A once past it); expected: `gap`, `laptops`,
## `drive` (the hard drive), `object`.
var DRIVES := [
	{"name": "hedge maze", "at": Vector3(6.0, 0.6, 64.0), "fwd": Vector3(0, 0, 1), "speed": 8.0, "frames": 300, "laptops": ["4"]},
	{"name": "billiard table", "at": Vector3(-47.5, 14.6, 25.0), "fwd": Vector3(1, 0, 0), "speed": 9.0, "frames": 300, "laptops": ["5"]},
	{"name": "turret launch to the ridge", "at": Vector3(-1.9, 18.4, 57.5), "fwd": Vector3(0, 0, -1), "speed": 24.0, "frames": 480,
		"jump_z": [51.0, -1.0], "way": [Vector3(-2.0, 0, 18.0)], "gap": "TURRET TO ROOFTOP", "drive": true},
	{"name": "parapet to conservatory", "at": Vector3(112.0, 13.1, -27.0), "fwd": Vector3(-1, 0, 0), "speed": 20.0, "frames": 420,
		"grabs": [Vector3(108.0, 14.1, -24.5), Vector3(52.0, 13.9, -24.5)], "jump_x": [74.0, -1.0], "boost_air": true, "gap": "CRESPONIA SKID SLIDE"},
	{"name": "cart launch to the greenhouse", "at": Vector3(56.0, 0.6, 46.0), "fwd": Vector3(1, 0, 0), "speed": 22.0, "frames": 240,
		"grabs": [Vector3(84.5, 6.8, 46.0)], "gap": "GREENHOUSE GRAB"},
	{"name": "hay loft railing", "at": Vector3(104.0, 13.1, -70.0), "fwd": Vector3(0, 0, 1), "speed": 14.0, "frames": 300,
		"grabs": [Vector3(100.3, 13.8, -66.0)], "gap": "MTMOUSE RAIL"},
]

var main: Node
var mgr: StuntManager
var car: RCCar
var rig: StuntRig
var t := 0
var phase := "load"
var fails := 0
var di := 0
var wi := 0
var data := {}
var trace: Array[String] = []


func _initialize() -> void:
	for p in [TEST_SAVE, TEST_COUNTS]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	BasherCareer.reset(TEST_SAVE, TEST_COUNTS)
	Roster.selected = Roster.index_of("olivia")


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
	car.global_transform = Transform3D(Basis.looking_at(fwd.normalized(), Vector3.UP), at)
	car.velocity = fwd.normalized() * spd
	car.speed = spd
	car.up_direction = Vector3.UP
	car.reset_physics_interpolation()


func _release() -> void:
	for a in ["accelerate", "stunt_lock", "jump", "boost", "steer_left", "steer_right"]:
		Input.action_release(a)


func _physics_process(_d: float) -> bool:
	t += 1
	if t > 60 * 60:
		_ok(false, "phase %s timed out" % phase)
		return _finish()
	match phase:
		"load":
			_load(BasherCareer.CAREER)
			_go("career")
		"career":
			if not _wait_run() or t < 5:
				return false
			mgr.time_left = 9999.0
			_ok(mgr.mode == "career", "career: %s runs as a career run" % PARK)
			_ok(mgr.laptop_total == 5, "career: 5 laptops in the park (%d)" % mgr.laptop_total)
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
			data["grab_i"] = 0
			data["jumped"] = false
			data["was_grinding"] = false
			wi = 0
			_go("drive")
		"drive":
			var dv: Dictionary = DRIVES[di]
			_steer(dv)
			if t % 15 == 0:
				trace.append("%d %s v%.1f%s%s" % [t, car.global_position.snapped(Vector3.ONE * 0.1), car.velocity.length(), " floor" if car.is_on_floor() else "", " GRIND" if car.is_grinding else ""])
			var done := _got_all(dv)
			if t >= int(dv.frames) or (done and t > 20 and car.is_on_floor() and not car.is_grinding):
				_release()
				if dv.has("gap"):
					_ok(str(dv.gap) in mgr.gaps, "drive %s: %s scored (gaps %s)" % [dv.name, dv.gap, mgr.gaps])
				for l in dv.get("laptops", []):
					_ok(str(l) in mgr.laptops, "drive %s: laptop %s collected" % [dv.name, l])
				if bool(dv.get("drive", false)):
					_ok(mgr.hard_drive, "drive %s: the hard drive collected" % dv.name)
				if dv.has("object"):
					_ok(str(dv.object) in mgr.objects, "drive %s: wrecked (%s)" % [dv.name, mgr.objects])
				if not done:
					for ln in trace:
						print("    ", ln)
				di += 1
				_go("drive_settle")
		"drive_settle":
			car.velocity = Vector3.ZERO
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
			_ok(mgr.hud._target.text == "BRONZE 30,000", "comp: the HUD's medal line (%s)" % mgr.hud._target.text)
			_ok(main.get_tree().get_nodes_in_group("stunt_gaps").size() == 4, "comp: the park's 4 gaps are live")
			data["s0"] = mgr.score
			mgr.gaps.clear()
			rig._clear_combo()
			di = DRIVES.size() - 1
			data["grab_i"] = 0
			data["jumped"] = false
			_place(DRIVES[di].at, DRIVES[di].fwd, float(DRIVES[di].speed))
			_go("comp_drive")
		"comp_drive":
			_steer(DRIVES[di])
			if "MTMOUSE RAIL" in mgr.gaps and car.is_on_floor() and not car.is_grinding and t > 30:
				_release()
				_ok(true, "comp: MTMOUSE RAIL made in the competition run")
				_go("comp_bank")
			elif t > 360:
				_release()
				_ok(false, "comp: MTMOUSE RAIL made in the competition run (gaps %s)" % [mgr.gaps])
				_go("comp_bank")
		"comp_bank":
			car.velocity = Vector3.ZERO
			if t < 150:
				return false
			var gained := mgr.score - int(data.s0)
			_ok(not rig.in_combo() and gained >= 2000, "comp: the gap banked with its combo (+%d)" % gained)
			data["s1"] = mgr.score
			mgr._combo_pts = {"MTMOUSE RAIL": 2000}
			mgr._on_banked(2000, 2000, 1, ["MTMOUSE RAIL"])
			_ok(mgr.score - int(data.s1) == 1500, "comp: the gap again scores 75%% (+%d)" % (mgr.score - int(data.s1)))
			for k in 16:
				var nm := "TEST TRICK %d" % k
				mgr._combo_pts = {nm: 4500}
				mgr._on_banked(4500, 4500, 1, [nm])
			_ok(mgr.score >= 70000 and mgr.hud._target.text == "GOLD!", "comp: past the gold line (%d, %s)" % [mgr.score, mgr.hud._target.text])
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
			_ok("BASHER PARK CAREER COMPLETE!" in mgr.end_lines and BasherCareer.gate_done(BasherCareer.PARKS.size() - 1), "comp: gold at Twain completes the career (%s)" % [mgr.end_lines])
			return _finish()
	return false


## Drive: accelerate; steer to the waypoints; Y by each of `grabs`; A past `jump_x` / `jump_z`.
func _steer(dv: Dictionary) -> void:
	Input.action_press("accelerate")
	var way: Array = dv.get("way", [])
	Input.action_release("steer_left")
	Input.action_release("steer_right")
	if wi < way.size():
		var target: Vector3 = way[wi]
		var to := Vector3(target.x - car.global_position.x, 0, target.z - car.global_position.z)
		if to.length() < 2.5:
			wi += 1
		else:
			var fwd := -car.global_basis.z
			fwd.y = 0.0
			var ang := fwd.normalized().signed_angle_to(to.normalized(), Vector3.UP)
			var s := clampf(ang * 2.5, -1.0, 1.0)
			if s > 0.05:
				Input.action_press("steer_left", s)
			elif s < -0.05:
				Input.action_press("steer_right", -s)
		if dv.has("cap") and car.velocity.length() > float(dv.cap):
			Input.action_release("accelerate")
	var grabs: Array = dv.get("grabs", [])
	var gi := int(data.grab_i)
	if gi < grabs.size() and not car.is_grinding and car.global_position.distance_to(grabs[gi]) < 4.5:
		Input.action_press("stunt_lock")
		data["grab_i"] = gi + 1
	else:
		Input.action_release("stunt_lock")
	# X (boost: the jet) once off a rail and in the air.
	if car.is_grinding:
		data["was_grinding"] = true
	if bool(dv.get("boost_air", false)) and bool(data.get("was_grinding", false)) and not car.is_grinding and not car.is_on_floor():
		Input.action_press("boost")
	else:
		Input.action_release("boost")
	var jump_at: Array = dv.get("jump_x", dv.get("jump_z", []))
	if jump_at.size() == 2 and not bool(data.jumped):
		var c := car.global_position.x if dv.has("jump_x") else car.global_position.z
		if (c - float(jump_at[0])) * float(jump_at[1]) > 0.0:
			Input.action_press("jump")
			data["jumped"] = true
	elif bool(data.jumped):
		Input.action_release("jump")


func _got_all(dv: Dictionary) -> bool:
	if dv.has("gap") and not str(dv.gap) in mgr.gaps:
		return false
	for l in dv.get("laptops", []):
		if not str(l) in mgr.laptops:
			return false
	if bool(dv.get("drive", false)) and not mgr.hard_drive:
		return false
	if dv.has("object") and not str(dv.object) in mgr.objects:
		return false
	return true


func _check_after_drives() -> void:
	BasherCareer.reload_save()
	var r := BasherCareer.record(PARK)
	_ok(bool(r.hard_drive) and "4" in r.laptops and "5" in r.laptops, "career: the hard drive and laptops 4 and 5 saved (%s, %s)" % [r.hard_drive, r.laptops])


func _node(n: String) -> Node:
	var found := main.find_children(n, "", true, false)
	return found[0] if found.size() > 0 else null


func _static_checks() -> void:
	var space := (main as Node3D).get_world_3d().direct_space_state
	for n in PICKUPS:
		var pk := _node(n) as Node3D
		if pk == null:
			_ok(false, "static: %s placed" % n)
			continue
		var p := pk.global_position
		var buried := _buried(space, p + Vector3.UP * 0.6, 0.45, [])
		var fl := _ray(space, p + Vector3.UP * 0.2, p + Vector3.DOWN * 3.5, [])
		_ok(not buried and (not fl.is_empty() or _rail_near(p, 2.5)), "static: %s at %s: clear, %s under it" % [n, p.snapped(Vector3.ONE * 0.1), ("floor %.1f m" % (p.y - (fl.position as Vector3).y)) if not fl.is_empty() else "a rail"])
	for n in PROPS:
		var pr := _node(n) as StaticBody3D
		if pr == null:
			_ok(false, "static: %s placed" % n)
			continue
		var sz: Vector3 = pr.get("size")
		var xf := pr.global_transform
		var ex: Array[RID] = [pr.get_rid()]
		var fl := _ray(space, xf.origin + Vector3.UP * 0.3, xf.origin + Vector3.DOWN * 0.5, ex)
		# Inside anything (the box a little shrunk, lifted off the floor)?
		var inside := _box_hits(space, xf, Vector3(0, sz.y * 0.5 + 0.15, 0), sz - Vector3(0.2, 0.3, 0.2), ex)
		# Open ground round it: the box grown 1.2 m each side, 0.3..1.5 up.
		var round := _box_hits(space, xf, Vector3(0, 0.9, 0), Vector3(sz.x + 2.4, 1.2, sz.z + 2.4), ex)
		_ok(not fl.is_empty() and inside.is_empty() and round.is_empty(), "static: %s at %s: on a floor, clear, open round it%s%s" % [n, xf.origin.snapped(Vector3.ONE * 0.1), " (inside %s)" % [inside] if not inside.is_empty() else "", " (by %s)" % [round] if not round.is_empty() else ""])
	for gp in main.get_tree().get_nodes_in_group("stunt_gaps"):
		for k in ["TakeOff", "Landing"]:
			var a := gp.get_node(k) as Area3D
			var sz := ((a.get_child(0) as CollisionShape3D).shape as BoxShape3D).size
			var xf := a.global_transform
			var hits := 0
			for fx in [-0.3, 0.0, 0.3]:
				for fz in [-0.3, 0.0, 0.3]:
					var top := xf * Vector3(sz.x * fx, sz.y * 0.5 + 0.5, sz.z * fz)
					var h := _ray(space, top, top + Vector3.DOWN * (sz.y + 1.5), [])
					if not h.is_empty() and (h.position as Vector3).y >= xf.origin.y - sz.y * 0.5 - 1.0:
						hits += 1
			var rail := _rail_in(xf, sz)
			_ok(hits > 0 or rail, "static: gap %s %s: a surface in it (%d of 9 probes)%s" % [gp.get("gap_name"), k, hits, " and a rail" if rail else ""])


func _box_hits(space: PhysicsDirectSpaceState3D, xf: Transform3D, off: Vector3, size: Vector3, ex: Array[RID]) -> Array:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := BoxShape3D.new()
	s.size = size
	q.shape = s
	q.transform = Transform3D(xf.basis, xf * off)
	if car:
		ex.append(car.get_rid())
	q.exclude = ex
	var out: Array = []
	for h in space.intersect_shape(q, 4):
		out.append(str((h.collider as Node).name))
	return out


func _ray(space: PhysicsDirectSpaceState3D, a: Vector3, b: Vector3, ex: Array[RID]) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b)
	if car:
		ex.append(car.get_rid())
	q.exclude = ex
	return space.intersect_ray(q)


func _buried(space: PhysicsDirectSpaceState3D, p: Vector3, r: float, ex: Array[RID]) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = r
	q.shape = s
	q.transform = Transform3D(Basis.IDENTITY, p)
	if car:
		ex.append(car.get_rid())
	q.exclude = ex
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
	print("TWAIN CAREER: %d failed" % fails)
	quit(0 if fails == 0 else 1)
	return true
