extends SceneTree
## Basher Park career (Oct 15): the mall's career pieces, in a career run.
##   static: laptops 4 and 5 and the Hidden Hard Drive aren't inside anything
##           and have a floor (or a rail) under them; each directory stands
##           on a floor, clear of everything else, with room round it to
##           drive at it; each gap's zones have a surface in them; counts
##   drive:  with the real controls (Input actions, like a player): the hard
##           drive route (planter launch -> the glass elevator's ledge = the
##           GLASS ELEVATOR LEAP -> round the back to the drive), the SOUTH
##           BALCONY GAP, the PRETZEL STAND DROP, SUV TO CART CORRAL,
##           laptops 4 and 5, all five directories smashed by driving into
##           them (the "5 DIRECTORIES" goal)
## Run: godot --headless --path . --fixed-fps 60 -s res://tools/tests/mall_career_test.gd
## (Saves go to user://test_mall_career.json, not the real career.)
## Env VERBOSE=1 prints the car's track for every drive.

const BasherCareer := preload("res://scripts/stunt/basher_career.gd")
const PARK := "mall"
const SCENE := "res://scenes/basher/mall.tscn"
const K := 1.0                # (built at full size)
const TEST_SAVE := "user://test_mall_career.json"
const TEST_COUNTS := "user://test_mall_counts.json"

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


const UP := 14.0
const BAL := 20.0


func _static() -> void:
	_ok(mgr.mode == "career", "the mall runs as a career run")
	_ok(mgr.laptop_total == 5, "five laptops counted (%d)" % mgr.laptop_total)
	var drives := 0
	for pk in main.find_children("*", "StuntPickup", true, false):
		if str(pk.kind) == "hard_drive":
			drives += 1
	_ok(drives == 1, "one hidden hard drive (%d)" % drives)
	var hd := _pickup("hard_drive", "HD")
	_ok(hd != null and hd.visible and hd.monitoring, "the hard drive is there in a career run")
	_check_pickup("laptop", "4", "laptop 4 (on the bed, furniture department)")
	_check_pickup("laptop", "5", "laptop 5 (cinema lobby's concession counter)")
	_check_pickup("hard_drive", "HD", "the hard drive (glass elevator ledge, round the back)")
	var dirs := 0
	for o in main.get_tree().get_nodes_in_group("career_object"):
		var pr := o as StaticBody3D
		if pr == null:
			continue
		dirs += 1
		var id := str(pr.get("object_id"))
		var size: Vector3 = pr.get("size")
		_ok(pr.visible and pr.collision_layer != 0 and str(pr.get("look")) == "directory", "%s: a directory, there and solid in a career run" % id)
		var hit := _hit_down(pr.global_position + Vector3.UP * 0.3, 0.6)
		_ok(not hit.is_empty() and (hit.normal as Vector3).y > 0.95, "%s stands on a floor (%s)" % [id, (hit.collider as Node).name if not hit.is_empty() else "nothing"])
		# Its own box (a little inside) and a ring of approach room round it
		# (1 m each side, from 0.3 up) clear of anything solid.
		var inner := _overlaps(pr.global_transform.translated_local(Vector3.UP * size.y * 0.5), size - Vector3(0.1, 0.1, 0.1), [pr.get_rid()])
		_ok(inner.is_empty(), "%s isn't inside anything (%s)" % [id, inner])
		var room := _overlaps(pr.global_transform.translated_local(Vector3.UP * (size.y * 0.5 + 0.3)), Vector3(size.x + 2.0, size.y - 0.6, size.z + 2.0), [pr.get_rid()])
		_ok(room.is_empty(), "%s has a metre of room round it (%s)" % [id, room])
	_ok(dirs == 5, "five directories (%d)" % dirs)
	for nm in ["South Balcony Gap", "Glass Elevator Leap", "Pretzel Stand Drop", "SUV To Cart Corral"]:
		var gs := _gap(nm)
		_ok(not gs.is_empty(), "gap %s is placed (%d)" % [nm, gs.size()])
		for g in gs:
			_check_zone(g, g.get("takeoff"), "%s take-off" % nm)
			_check_zone(g, g.get("landing"), "%s landing" % nm)


## Names of solid things a box overlaps (the car left out).
func _overlaps(xf: Transform3D, size: Vector3, ex: Array) -> Array:
	var q := PhysicsShapeQueryParameters3D.new()
	var b := BoxShape3D.new()
	b.size = size
	q.shape = b
	q.transform = xf
	q.exclude = ex + [car.get_rid()]
	var out: Array = []
	for r in _space().intersect_shape(q, 8):
		out.append(str((r.collider as Node).name))
	return out


# ------------------------------------------------------------ the drives
## Each: [name, start (world), heading, speed, frames, input method(t), done method].
func _scenarios() -> Array:
	return [
		["hard drive route: planter launch -> the glass elevator's ledge (GLASS ELEVATOR LEAP) -> round the back -> the HARD DRIVE",
			Vector3(-28, 0.6, -12), Vector3(-1, 0, 0), 24.0, 600, _in_elevator, _done_hd],
		["SOUTH BALCONY GAP: off the kicker over the gap in the south ring",
			Vector3(-26, UP + 0.6, 33), Vector3(1, 0, 0), 22.0, 300, _in_gas, _done_balcony],
		["PRETZEL STAND DROP: off the kiosk's roof onto the down escalator",
			Vector3(-36, UP + 0.6, -31.0), Vector3(1, 0, 0), 14.0, 300, _in_pretzel, _done_pretzel],
		["SUV TO CART CORRAL: alongside the SUV holding Y, onto its roof rail, off its end onto the corral",
			Vector3(58, 0.6, 108.0), Vector3(-1, 0, 0), 18.0, 400, _in_suv, _done_corral],
		["laptop 4: up the bed's ramp to the pillows",
			Vector3(4, 0.6, 44), Vector3(0, 0, 1), 12.0, 300, _in_gas, _done_l4],
		["laptop 5: Y onto the concession counter's rail, along it",
			Vector3(-66, BAL + 0.6, -73.2), Vector3(-1, 0, 0), 12.0, 300, _in_counter, _done_l5],
		["directory 1: drive into it (cinema balcony, by the start)",
			Vector3(-92.5, BAL + 0.6, -38.5), Vector3(0, 0, -1), 12.0, 200, _in_gas, _done_d1],
		["directory 2: drive into it (food court)",
			Vector3(88, UP + 0.6, 0), Vector3(-1, 0, 0), 12.0, 200, _in_gas, _done_d2],
		["directory 3: drive into it (center court, by the fountain)",
			Vector3(37, 0.6, 14.5), Vector3(0, 0, -1), 12.0, 200, _in_gas, _done_d3],
		["directory 4: drive into it (north ring)",
			Vector3(-27, UP + 0.6, -36), Vector3(0, 0, -1), 12.0, 200, _in_gas, _done_d4],
		["directory 5: drive into it (the store's middle doorway, the electronics side)",
			Vector3(-24, 0.6, -43.4), Vector3(-1, 0, 0), 12.0, 200, _in_gas, _done_d5],
	]


func _in_gas(_tt: int) -> void:
	_press("accelerate", true)


## Up the planter launch, jump at its lip, hold Y: onto the ledge's rail
## and round.
func _in_elevator(tt: int) -> void:
	_press("accelerate", true)
	if car.global_position.x < -56.0 and not _flags.has("jump"):
		_flags["jump"] = tt
		_press("jump", true)
	elif _flags.has("jump") and tt > int(_flags["jump"]) + 4:
		_press("jump", false)
	_press("stunt_lock", car.global_position.x < -71.0)


## Off the kiosk's roof and down onto the escalator, Y once the handrail's
## the nearest thing (not the kiosk's own lip).
func _in_pretzel(tt: int) -> void:
	_press("accelerate", true)
	_press("stunt_lock", car.global_position.x > -6.0)


func _in_suv(_tt: int) -> void:
	_press("accelerate", true)
	_press("stunt_lock", car.global_position.x < 39.0)


func _in_counter(tt: int) -> void:
	_press("accelerate", tt < 60)
	_press("stunt_lock", tt >= 15 and tt < 80)


func _done_hd() -> bool:
	return mgr.hard_drive and _new_gap("Glass Elevator Leap")


func _done_balcony() -> bool:
	return _new_gap("South Balcony Gap")


func _done_pretzel() -> bool:
	return _new_gap("Pretzel Stand Drop")


func _done_corral() -> bool:
	return _new_gap("SUV To Cart Corral")


func _done_l4() -> bool:
	return _pickup("laptop", "4").taken


func _done_l5() -> bool:
	return _pickup("laptop", "5").taken


func _done_d1() -> bool:
	return "directory_1" in mgr.objects


func _done_d2() -> bool:
	return "directory_2" in mgr.objects


func _done_d3() -> bool:
	return "directory_3" in mgr.objects


func _done_d4() -> bool:
	return "directory_4" in mgr.objects


func _done_d5() -> bool:
	return "directory_5" in mgr.objects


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
	_ok(mgr.objects.size() == 5 and bool(mgr._career_goals().get("objects", false)), "five directories smashed: the goal is done (%s)" % [mgr.objects])
	print("MALL CAREER: %d failed" % fails)
	quit(0 if fails == 0 else 1)
	return true
