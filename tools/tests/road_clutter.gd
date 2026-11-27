extends SceneTree
## (Nov 27) Lists what stands on the racing road: every mesh whose box
## reaches into the driving space (inside the road's edges, 0.3 to 3 m over
## the road) — for finding boxes and junk in the way (Rauel: "This one is
## an obstruction"). Things meant to be there (pickups, ramps, signs over
## the road) show up too; read the names.
##   godot --headless --path . -s tools/tests/road_clutter.gd -- scenes/tracks/x.tscn [from to]
var main: Node
var f := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	RaceSetup.mode = "time_trial"
	OS.set_environment("INTRO", "0")
	main = (load("res://" + args[0].trim_prefix("res://")) as PackedScene).instantiate()
	root.add_child(main)


func _process(_d: float) -> bool:
	f += 1
	if f < 3:
		return false
	var args := OS.get_cmdline_user_args()
	var rm := main.get_node_or_null("RaceManager")
	var road: Path3D = rm.get("main_route") if rm else null
	if road == null:
		print("no main route")
		quit(1)
		return true
	var c := road.curve
	var L := c.get_baked_length()
	var from := float(args[1]) if args.size() > 1 else 0.0
	var to := float(args[2]) if args.size() > 2 else L
	var hits := []
	for n in main.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree() or g is Label3D or g is Sprite3D:
			continue
		var bb := g.global_transform * g.get_aabb()
		if bb.size.x > 40.0 or bb.size.z > 40.0 or bb.size.length() < 0.3:
			continue
		var mid := bb.get_center()
		var off := c.get_closest_offset(road.to_local(mid))
		if off < from or off > to:
			continue
		var on := road.to_global(c.sample_baked(off, true))
		var half := float(road.call("width_at", off)) * 0.5 if road.has_method("width_at") else 8.0
		var flat := Vector2(mid.x - on.x, mid.z - on.z)
		# (Its middle on the road: walls and kerbs along the edges don't count.)
		if flat.length() > half - 0.5:
			continue
		# Its bottom under 3 m over the road and its top over 0.3 m.
		if bb.position.y > on.y + 3.0 or bb.end.y < on.y + 0.3:
			continue
		hits.append([off, g])
	hits.sort_custom(func(a, b): return a[0] < b[0])
	for h in hits:
		var g: GeometryInstance3D = h[1]
		var bb := g.global_transform * g.get_aabb()
		print("%7.1f m  %s  size %s  at %s" % [h[0], main.get_path_to(g), bb.size.snappedf(0.1), bb.get_center().snappedf(0.1)])
	print("%d things on the road" % hits.size())
	quit(0)
	return true
