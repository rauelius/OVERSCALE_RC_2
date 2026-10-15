extends SceneTree
## Basher Park career (Oct 15): the high school's career pieces, in a career
## run.
##   static: laptops 4 and 5 and the Hidden Hard Drive aren't inside anything
##           and have a floor (or a rail) under them; the five lunch-table
##           slide zones sit on the tables' tops, each with its two grind
##           edges; each gap's zones have a surface in them; the counts
##   drive:  with the real controls (Input actions, like a player): the hard
##           drive route (dumpster launch -> bus A -> bus B -> off its end:
##           DUMPSTER DIVE and BUS ROOF TRANSFER on the way), the FOUNTAIN
##           GAP, a FIELD GOAL through laptop 4, up the stands to laptop 5,
##           each lunch table slid (four grinding an edge with Y, one
##           powersliding across the top): the "5 LUNCH TABLE SLIDES" goal
## Run: godot --headless --path . --fixed-fps 60 -s res://tools/tests/high_school_career_test.gd
## (Saves go to user://test_high_school_career.json, not the real career.)
## Env VERBOSE=1 prints the car's track for every drive.

const BasherCareer := preload("res://scripts/stunt/basher_career.gd")
const PARK := "high_school"
const SCENE := "res://scenes/basher/high_school.tscn"
const K := 1.0                # (built at full size)
const TEST_SAVE := "user://test_high_school_career.json"
const TEST_COUNTS := "user://test_high_school_counts.json"

var main: Node
var mgr: StuntManager
var car: RCCar
var rig: StuntRig
var f := 0
var t := 0
var fails := 0
var started := false
var scen: Array = []
var idx := -1
var held := {}
var trail: Array[String] = []
var gaps0 := 0


func _initialize() -> void:
	for p in [TEST_SAVE, TEST_COUNTS]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	BasherCareer.reset(TEST_SAVE, TEST_COUNTS)
	Roster.selected = Roster.index_of("samantha")
	BasherCareer.begin(PARK, BasherCareer.CAREER)
	main = load(SCENE).instantiate()
	root.add_child(main)


func _ok(c: bool, what: String) -> void:
	print(("PASS  " if c else "FAIL  ") + what)
	if not c:
		fails += 1


## Group coordinates (the builder's) to world.
func W(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z) * K


func _press(a: String, on := true) -> void:
	if on:
		Input.action_press(car.input_prefix + a)
		held[a] = true
	else:
		Input.action_release(car.input_prefix + a)
		held.erase(a)


func _release_all() -> void:
	for a in held.keys():
		Input.action_release(car.input_prefix + str(a))
	held.clear()


func _place(at: Vector3, fwd: Vector3, spd: float) -> void:
	if car.is_grinding:
		car.call("_end_grind", Vector3.ZERO)
	car.is_hovering = false
	# (What the last drive left: spin, drift, a flip in progress.)
	car.is_drifting = false
	car.set("_yaw_rate", 0.0)
	car.set("_spin_left", 0.0)
	car.set("_trick_pitch", 0.0)
	var d := fwd.normalized()
	car.global_transform = Transform3D(Basis.looking_at(d, Vector3.UP), at)
	car.velocity = d * spd
	car.speed = spd
	car.up_direction = Vector3.UP
	car.reset_physics_interpolation()


func _pickup(kind: String, value: String) -> StuntPickup:
	for pk in main.find_children("*", "StuntPickup", true, false):
		if str(pk.kind) == kind and str(pk.value) == value:
			return pk
	return null


func _gap(name: String) -> Array:
	var out: Array = []
	for g in main.get_tree().get_nodes_in_group("stunt_gaps"):
		if str(g.get("gap_name")).to_upper() == name.to_upper():
			out.append(g)
	return out


func _new_gap(name: String) -> bool:
	for i in range(gaps0, mgr.gaps.size()):
		if mgr.gaps[i] == name.to_upper():
			return true
	return false


# ------------------------------------------------------------ static checks
func _space() -> PhysicsDirectSpaceState3D:
	return (main as Node3D).get_world_3d().direct_space_state


func _hit_down(p: Vector3, depth: float) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * depth)
	q.exclude = [car.get_rid()]
	return _space().intersect_ray(q)


func _solid_at(p: Vector3, r := 0.3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = r
	q.shape = s
	q.transform = Transform3D(Basis.IDENTITY, p)
	q.exclude = [car.get_rid()]
	return not _space().intersect_shape(q, 1).is_empty()


func _rail_near(p: Vector3, reach := 2.5) -> bool:
	for r in main.get_tree().get_nodes_in_group("stunt_rails"):
		var sr := r as Path3D
		if sr.to_global(sr.curve.get_closest_point(sr.to_local(p))).distance_to(p) < reach:
			return true
	return false


func _check_pickup(kind: String, value: String, what: String) -> void:
	var pk := _pickup(kind, value)
	_ok(pk != null, "%s is placed" % what)
	if pk == null:
		return
	var p := pk.global_position
	var hit := _hit_down(p + Vector3.UP * 0.2, 3.5)
	var floor_ok := not hit.is_empty() and (hit.normal as Vector3).y > 0.7
	_ok(not _solid_at(p + Vector3.UP * 0.6) and not _solid_at(p), "%s at %s isn't inside anything" % [what, p.round()])
	_ok(floor_ok or _rail_near(p), "%s has a floor (%s) or a rail under it" % [what, "%.1f m down" % (p.y - (hit.position as Vector3).y) if not hit.is_empty() else "none"])


## A gap's zone has a surface in it (or a rail through it) a car can be on.
func _check_zone(g: Node3D, box: AABB, what: String) -> void:
	var xf := g.global_transform
	var found := false
	var c := box.get_center()
	for dx in [-0.3, 0.0, 0.3]:
		for dz in [-0.3, 0.0, 0.3]:
			var lp := Vector3(c.x + box.size.x * dx, box.end.y, c.z + box.size.z * dz)
			var top := xf * lp
			var bot := xf * Vector3(lp.x, box.position.y - 0.2, lp.z)
			var q := PhysicsRayQueryParameters3D.create(top, bot)
			q.exclude = [car.get_rid()]
			var hit := _space().intersect_ray(q)
			if not hit.is_empty() and (hit.normal as Vector3).y > 0.5:
				found = true
	if not found:
		found = _rail_near(xf * c, box.size.length() * 0.5)
	_ok(found, "%s: there's a surface (or a rail) in it" % what)


func _static() -> void:
	_ok(mgr.mode == "career", "the high school runs as a career run")
	_ok(mgr.laptop_total == 5, "five laptops counted (%d)" % mgr.laptop_total)
	var drives := 0
	for pk in main.find_children("*", "StuntPickup", true, false):
		if str(pk.kind) == "hard_drive":
			drives += 1
	_ok(drives == 1, "one hidden hard drive (%d)" % drives)
	var hd := _pickup("hard_drive", "HD")
	_ok(hd != null and hd.visible and hd.monitoring, "the hard drive is there in a career run")
	_check_pickup("laptop", "4", "laptop 4 (east goalpost crossbar)")
	_check_pickup("laptop", "5", "laptop 5 (top of the home stands)")
	_check_pickup("hard_drive", "HD", "the hard drive (off the end of bus B's roof)")
	var tables := 0
	for o in main.get_tree().get_nodes_in_group("career_object"):
		var tr := o as Area3D
		if tr == null:
			continue
		tables += 1
		var p := tr.global_position
		var hit := _hit_down(p + Vector3.UP * 0.5, 1.0)
		_ok(not hit.is_empty() and absf((hit.position as Vector3).y - p.y) < 0.15 and hit.collider is StaticBody3D,
			"%s sits on a lunch table's top (%s)" % [tr.get("object_id"), (hit.collider as Node).name if not hit.is_empty() else "nothing"])
		var edges := 0
		for r in main.get_tree().get_nodes_in_group("stunt_rails"):
			if str(r.get("display")) == "LUNCH TABLE" and (r as Path3D).to_global((r as Path3D).curve.get_closest_point((r as Path3D).to_local(p))).distance_to(p) < 2.6:
				edges += 1
		_ok(edges == 2, "%s: the table's two long top edges grind (%d)" % [tr.get("object_id"), edges])
		_ok(tr.monitoring and str(tr.get("mode")) == "slide", "%s: a slide zone, on in a career run" % tr.get("object_id"))
	_ok(tables == 5, "five lunch tables (%d)" % tables)
	for nm in ["Dumpster Dive", "Bus Roof Transfer", "Fountain Gap", "Field Goal"]:
		var gs := _gap(nm)
		_ok(not gs.is_empty(), "gap %s is placed (%d)" % [nm, gs.size()])
		for g in gs:
			_check_zone(g, g.get("takeoff"), "%s %s take-off" % [nm, g.name])
			_check_zone(g, g.get("landing"), "%s %s landing" % [nm, g.name])


# ------------------------------------------------------------ the drives
## Each: [name, start (world), heading, speed, frames, input method(t), done method].
func _scenarios() -> Array:
	return [
		["hard drive route: dumpster launch -> bus A -> bus B -> off its end (DUMPSTER DIVE, BUS ROOF TRANSFER, the HARD DRIVE)",
			Vector3(160, 0.6, -122), Vector3(0, 0, 1), 20.0, 600, _in_gas, _done_hd],
		["FOUNTAIN GAP: down the start's line, jump the rim, over the dry fountain",
			Vector3(4, 0.6, 19), Vector3(0, 0, -1), 31.0, 300, _in_fountain, _done_fountain],
		["FIELD GOAL: off the goal kicker, over the east crossbar (laptop 4 over it)",
			Vector3(-12, 0.6, 152), Vector3(1, 0, 0), 22.0, 300, _in_kick, _done_goal],
		["laptop 5: up the home stands to the top deck",
			Vector3(-11.5, 0.6, 186), Vector3(0, 0, 1), 12.0, 400, _in_gas, _done_l5],
		["lunch table 1: Y onto its edge, skid across",
			Vector3(64.5, 0.6, -50.2), Vector3(1, 0, 0), 10.0, 200, _in_grab, _done_t1],
		["lunch table 2: Y onto its edge, skid across",
			Vector3(66.0, 0.6, -31.8), Vector3(1, 0, 0), 10.0, 200, _in_grab, _done_t2],
		["lunch table 3: Y onto its edge, skid across",
			Vector3(70.5, 0.6, -72.8), Vector3(1, 0, 0), 10.0, 200, _in_grab, _done_t3],
		["lunch table 5: Y onto its edge, skid across",
			Vector3(100.5, 0.6, -39.8), Vector3(1, 0, 0), 10.0, 200, _in_grab, _done_t5],
		["lunch table 4: powerslide across its top",
			Vector3(91.5, 3.6, -77.0), Vector3(1, 0, 0), 14.0, 120, _in_slide, _done_t4],
	]


func _in_gas(_tt: int) -> void:
	_press("accelerate", true)


## At the rim, jump.
func _in_fountain(tt: int) -> void:
	_press("accelerate", true)
	if car.global_position.z < 9.5 and not _flags.has("jump"):
		_flags["jump"] = tt
		_press("jump", true)
	elif _flags.has("jump") and tt > int(_flags["jump"]) + 4:
		_press("jump", false)


func _in_kick(tt: int) -> void:
	_press("accelerate", true)
	if car.global_position.x > 16.2 and not _flags.has("jump"):
		_flags["jump"] = tt
		_press("jump", true)
	elif _flags.has("jump") and tt > int(_flags["jump"]) + 4:
		_press("jump", false)


## Beside a table, a little gas and Y: the car takes the table's edge.
func _in_grab(tt: int) -> void:
	_press("accelerate", tt < 40)
	_press("stunt_lock", tt >= 20 and tt < 70)


func _in_slide(tt: int) -> void:
	_press("accelerate", true)
	_press("drift", tt >= 3)
	_press("steer_left", tt >= 3)


func _done_hd() -> bool:
	return mgr.hard_drive and _new_gap("Dumpster Dive") and _new_gap("Bus Roof Transfer")


## (Once the car's down again: one jump scores the gap once, not twice.)
func _done_fountain() -> bool:
	if not _new_gap("Fountain Gap"):
		return false
	if not _flags.has("gap_t"):
		_flags["gap_t"] = t
	if t < int(_flags["gap_t"]) + 40:
		return false
	var n := 0
	for i in range(gaps0, mgr.gaps.size()):
		if mgr.gaps[i] == "FOUNTAIN GAP":
			n += 1
	_ok(n == 1, "...one fountain jump, one FOUNTAIN GAP (%d)" % n)
	return true


func _done_goal() -> bool:
	return _new_gap("Field Goal") and _pickup("laptop", "4").taken


func _done_l5() -> bool:
	return _pickup("laptop", "5").taken


func _done_t1() -> bool:
	return "table_1" in mgr.objects


func _done_t2() -> bool:
	return "table_2" in mgr.objects


func _done_t3() -> bool:
	return "table_3" in mgr.objects


func _done_t5() -> bool:
	return "table_5" in mgr.objects


func _done_t4() -> bool:
	return "table_4" in mgr.objects


var _flags := {}


func _physics_process(_d: float) -> bool:
	f += 1
	if f > 60 * 300:
		_ok(false, "timed out")
		return _finish()
	if not started:
		mgr = main.get_node_or_null("StuntManager") as StuntManager
		car = main.get_node_or_null("Car1") as RCCar
		if mgr == null or car == null or not mgr.running:
			return false
		rig = car.get_node("StuntRig") as StuntRig
		started = true
		_static()
		scen = _scenarios()
		_next()
		return false
	mgr.time_left = 9999.0
	t += 1
	var s: Array = scen[idx]
	(s[5] as Callable).call(t)
	if t % 10 == 0:
		trail.append("    t=%d %s v=%.1f floor=%s grind=%s" % [t, car.global_position.snapped(Vector3.ONE * 0.1), car.velocity.length(), car.is_on_floor(), car.is_grinding])
	if (s[6] as Callable).call():
		_ok(true, "%s (%.1f s)" % [s[0], t / 60.0])
		if OS.get_environment("VERBOSE") != "":
			print("\n".join(trail))
		return _next()
	if t >= int(s[4]):
		_ok(false, "%s: not done in %.1f s; gaps %s" % [s[0], t / 60.0, mgr.gaps.slice(gaps0)])
		print("\n".join(trail))
		return _next()
	return false


func _next() -> bool:
	_release_all()
	idx += 1
	if idx >= scen.size():
		return _finish()
	var s: Array = scen[idx]
	t = 0
	trail.clear()
	_flags.clear()
	gaps0 = mgr.gaps.size()
	_place(s[1], s[2], float(s[3]))
	return false


func _finish() -> bool:
	_release_all()
	BasherCareer.stop()
	_ok(mgr.objects.size() == 5 and bool(mgr._career_goals().get("objects", false)), "five lunch tables slid: the goal is done (%s)" % [mgr.objects])
	print("HIGH SCHOOL CAREER: %d failed" % fails)
	quit(0 if fails == 0 else 1)
	return true
