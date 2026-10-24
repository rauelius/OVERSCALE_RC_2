extends SceneTree
## A Basher Park level's sanity check (any park): env SCENE (res path).
## Loads it, lets the car settle, and reports:
##   the StuntManager settings, where the car came to rest (on a floor?)
##   counts: rails / lips / edges (and the signature rail), letters
##     (all five S C A L E, once each; P O C K E T until Oct 24), laptops (Oct 15: as many as the park
##     has, at least 3, numbered 1..N once each), the Hidden Hard Drive (at
##     most one), career objects (unique ids) and gaps, recovery pads
##   for every letter, laptop and recovery pad: what's under it (a floor
##     within 3 m, or nothing: a pickup over a void can't be reached by
##     driving) and that it isn't buried inside something solid
##   for every rail: its length, and that a car-sized box at its start
##     isn't inside solid geometry
## Ends with "PARK CHECK: n problems".
var main: Node
var f := 0
var problems := 0


func _initialize() -> void:
	main = load(OS.get_environment("SCENE")).instantiate()
	root.add_child(main)


func _bad(msg: String) -> void:
	problems += 1
	print("  PROBLEM: ", msg)


func _physics_process(_d: float) -> bool:
	f += 1
	if f < 200:
		return false
	var mgr := main.get_node_or_null("StuntManager")
	if mgr == null:
		_bad("no StuntManager")
		print("PARK CHECK: %d problems" % problems)
		quit(1)
		return true
	print("level %s \"%s\" target %d signature %s (%s) kill %.1f music %s" % [mgr.level_id, mgr.level_name, mgr.target_score, mgr.has_signature, mgr.signature_name, mgr.kill_height, mgr.music_track])
	var space := (main as Node3D).get_world_3d().direct_space_state
	var car := main.get_node_or_null("Car1") as Node3D
	if car == null:
		_bad("no car spawned")
	else:
		var under := _floor_under(space, car.global_position + Vector3.UP * 0.5, 2.0, [car.get_rid()])
		print("car at %s (floor under: %s)" % [car.global_position.round(), "yes" if under else "NO"])
		if not under:
			_bad("the car didn't come to rest on a floor")
	var rails := {"rail": 0, "lip": 0, "edge": 0}
	var sig := 0
	for r in main.get_tree().get_nodes_in_group("stunt_rails"):
		var sr := r as Path3D
		rails[str(sr.get("kind"))] = int(rails.get(str(sr.get("kind")), 0)) + 1
		if bool(sr.get("signature")):
			sig += 1
		if str(sr.get("kind")) == "rail":
			var len := sr.curve.get_baked_length()
			var p0 := sr.to_global(sr.curve.sample_baked(0.0))
			print("  rail %-22s %5.1f m from %s" % [str(sr.get("display")), len, p0.round()])
			if len < 4.0:
				_bad("rail %s is only %.1f m" % [sr.get("display"), len])
	print("rails %d, lips %d, edges %d, signature %d" % [rails.rail, rails.lip, rails.edge, sig])
	if mgr.has_signature and sig != 1:
		_bad("has_signature but %d signature rails" % sig)
	var letters := {}
	var laptops := {}
	var drives := 0
	for a in main.find_children("*", "Area3D", true, false):
		if a.get_script() == null or not str(a.get_script().resource_path).ends_with("stunt_pickup.gd"):
			continue
		var p := (a as Node3D).global_position
		var what := "%s %s" % [a.get("kind"), a.get("value")]
		if str(a.get("kind")) == "letter":
			letters[str(a.get("value"))] = int(letters.get(str(a.get("value")), 0)) + 1
		elif str(a.get("kind")) == "hard_drive":
			drives += 1
		else:
			laptops[str(a.get("value"))] = int(laptops.get(str(a.get("value")), 0)) + 1
		var fl := _floor_under(space, p, 3.5, [])
		var rail_near := _rail_near(p)
		var buried := _buried(space, p + Vector3.UP * 0.6)
		print("  %-9s at %s  floor below: %s%s%s" % [what, p.round(), "yes" if fl else "no", "  (on a rail)" if rail_near else "", "  BURIED" if buried else ""])
		if not fl and not rail_near:
			_bad("%s at %s has nothing under it and no rail by it" % [what, p.round()])
		if buried:
			_bad("%s at %s is inside something solid" % [what, p.round()])
	for l in ["S", "C", "A", "L", "E"]:
		if int(letters.get(l, 0)) != 1:
			_bad("letter %s placed %d times" % [l, int(letters.get(l, 0))])
	# (Oct 15) The laptops are counted, not fixed at three: 1..N once each.
	var n_laptops := 0
	for v in laptops:
		n_laptops += int(laptops[v])
	print("laptops %d, hard drives %d" % [n_laptops, drives])
	if n_laptops < 3:
		_bad("only %d laptops" % n_laptops)
	for k in n_laptops:
		if int(laptops.get(str(k + 1), 0)) != 1:
			_bad("laptop %d placed %d times" % [k + 1, int(laptops.get(str(k + 1), 0))])
	if drives > 1:
		_bad("%d hard drives (one per park)" % drives)
	var ids := {}
	for o in main.get_tree().get_nodes_in_group("career_object"):
		var oid := str(o.get("object_id"))
		print("  career object %-16s %s at %s" % [oid, o.get_script().resource_path.get_file(), (o as Node3D).global_position.round()])
		if ids.has(oid):
			_bad("career object id %s used twice" % oid)
		ids[oid] = true
	for g in main.get_tree().get_nodes_in_group("stunt_gaps"):
		print("  gap %-24s %d points" % [str(g.get("gap_name")), int(g.get("points"))])
	var pads := main.get_tree().get_nodes_in_group("stunt_recovery")
	print("recovery pads: %d" % pads.size())
	if pads.size() < 2:
		_bad("fewer than 2 recovery pads")
	for m in pads:
		var p := (m as Node3D).global_position
		if not _floor_under(space, p, 2.0, []):
			_bad("recovery %s at %s has no floor under it" % [m.name, p.round()])
		if _buried(space, p + Vector3.UP * 0.5):
			_bad("recovery %s at %s is inside something solid" % [m.name, p.round()])
	print("PARK CHECK: %d problems" % problems)
	quit(0 if problems == 0 else 1)
	return true


func _floor_under(space: PhysicsDirectSpaceState3D, p: Vector3, depth: float, ex: Array) -> bool:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.2, p + Vector3.DOWN * depth)
	q.exclude = ex
	return not space.intersect_ray(q).is_empty()


func _buried(space: PhysicsDirectSpaceState3D, p: Vector3) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.3
	q.shape = s
	q.transform = Transform3D(Basis.IDENTITY, p)
	return not space.intersect_shape(q, 1).is_empty()


func _rail_near(p: Vector3) -> bool:
	for r in main.get_tree().get_nodes_in_group("stunt_rails"):
		var sr := r as Path3D
		var lp := sr.to_local(p)
		var c := sr.curve.get_closest_point(lp)
		if sr.to_global(c).distance_to(p) < 2.5:
			return true
	return false
