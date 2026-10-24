extends SceneTree
## Basher Park career (Oct 15): the airport's career pieces, in a career run.
##   static: each new pickup (laptops 4 and 5, the Hidden Hard Drive) isn't
##           inside anything solid and has a floor (or a rail) under it;
##           each gap's take-off and landing zones have a surface in them
##           a car can be on (raycasts); the laptop count is 5
##   drive:  the car is put down and driven with the real controls (Input
##           actions, like a player; bots don't collect or make gaps):
##           the hard drive route (truck roof -> jump + Y onto the wing
##           rail = JET FUEL JUMP; the wing -> the fuselage's spine -> the
##           drive), each gap, laptops 4 and 5
## Run: godot --headless --path . --fixed-fps 60 -s res://tools/tests/airport_career_test.gd
## (Saves go to user://test_airport_career.json, not the real career.)
## Env VERBOSE=1 prints the car's track for every drive.

const BasherCareer := preload("res://scripts/stunt/basher_career.gd")
const PARK := "airport"
const SCENE := "res://scenes/basher/airport.tscn"
const K := 1.8                # the airport is built at 1/1.8 and scaled up
const TEST_SAVE := "user://test_airport_career.json"
const TEST_COUNTS := "user://test_airport_counts.json"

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
	_ok(mgr.mode == "career", "the airport runs as a career run")
	_ok(mgr.laptop_total == 5, "five laptops counted (%d)" % mgr.laptop_total)
	_ok(mgr.hud._laptops.text.ends_with("/ 5"), "the HUD shows n / 5 (%s)" % mgr.hud._laptops.text)
	var drives := 0
	for pk in main.find_children("*", "StuntPickup", true, false):
		if str(pk.kind) == "hard_drive":
			drives += 1
	_ok(drives == 1, "one hidden hard drive (%d)" % drives)
	var hd := _pickup("hard_drive", "HD")
	_ok(hd != null and hd.visible and hd.monitoring, "the hard drive is there in a career run")
	_check_pickup("laptop", "4", "laptop 4 (dock conveyor, over the dock gap)")
	_check_pickup("laptop", "5", "laptop 5 (hangar-door wall ramp's top deck)")
	_check_pickup("hard_drive", "HD", "the hard drive (cargo plane's back)")
	for nm in ["Loading Dock Gap", "Jet Fuel Jump", "Container Drop"]:
		var gs := _gap(nm)
		_ok(not gs.is_empty(), "gap %s is placed (%d)" % [nm, gs.size()])
		for g in gs:
			_check_zone(g, g.get("takeoff"), "%s %s take-off" % [nm, g.name])
			_check_zone(g, g.get("landing"), "%s %s landing" % [nm, g.name])


# ------------------------------------------------------------ the drives
## Each: [name, start (world), heading, speed, frames, input method(t), done method].
func _scenarios() -> Array:
	return [
		# The hard drive route, part 1: on the fuel truck's roof (beside the
		# wing's leading edge), jump and hold Y: onto the wing rail (the gap).
		["hard drive route 1: truck roof -> jump + Y -> the wing rail (JET FUEL JUMP)",
			W(64.6, 5.1, -21.0) + Vector3.UP * 0.6, Vector3(0, 0, -1), 8.0, 240, _in_truck, _done_truck],
		# Part 2: from the wing's middle, aft off its trailing edge onto the
		# fuselage's spine and along it to the drive.
		["hard drive route 2: the wing -> the fuselage's spine -> the HARD DRIVE",
			W(71.23, 7.45, -45.31) + Vector3.UP * 0.6, Vector3(0.982, 0, 0.188), 10.0, 420, _in_gas, _done_hd],  # (Oct 24: the Tripo plane is parked turned 11 degrees)
		["LOADING DOCK GAP: office roof -> jump the gap -> the west dock",
			W(-72.0, 4.0, -56.0) + Vector3.UP * 0.6, Vector3(-1, 0, 0), 20.0, 300, _in_dock, _done_dock],
		["CONTAINER DROP: off the top of the container pyramid, clearing the lower one",
			W(-63.0, 10.0, -8.0) + Vector3.UP * 0.6, Vector3(1, 0, 0), 22.0, 300, _in_gas, _done_drop],
		["laptop 4: along the dock conveyor over the gap",
			W(-100.0, 5.0, -46.6) + Vector3.UP * 0.6, Vector3(1, 0, 0), 10.0, 300, _in_gas, _done_l4],
		["laptop 5: up the hangar-door wall ramp",
			W(-96.0, 0.0, -32.0) + Vector3.UP * 0.6, Vector3(-1, 0, 0), 22.0, 300, _in_gas, _done_l5],
	]


func _in_gas(_tt: int) -> void:
	_press("accelerate", true)


func _in_truck(tt: int) -> void:
	_press("accelerate", tt < 30)
	_press("jump", tt >= 12 and tt < 16)
	_press("stunt_lock", tt >= 16 and tt < 120)


func _in_dock(tt: int) -> void:
	_press("accelerate", true)
	if car.global_position.x < -82.6 * K and not _flags.has("jump"):
		_flags["jump"] = tt
		_press("jump", true)
	elif _flags.has("jump") and tt > int(_flags["jump"]) + 4:
		_press("jump", false)


func _done_truck() -> bool:
	return _new_gap("Jet Fuel Jump") and car.is_grinding


func _done_hd() -> bool:
	return mgr.hard_drive


func _done_dock() -> bool:
	return _new_gap("Loading Dock Gap")


func _done_drop() -> bool:
	return _new_gap("Container Drop")


func _done_l4() -> bool:
	return _pickup("laptop", "4").taken


func _done_l5() -> bool:
	return _pickup("laptop", "5").taken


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
	print("AIRPORT CAREER: %d failed" % fails)
	quit(0 if fails == 0 else 1)
	return true
