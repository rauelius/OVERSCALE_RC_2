extends SceneTree
## (Nov 27) Works out where signs go (with the level loaded, physics on, so
## the ground can be found) and writes the answers into
## tools/signs/overrides/<level>.json as absolute "at" / "face" / "width" (so
## builders and apply_overrides.gd just copy them).
## Requests: tools/signs/place_requests/<level>.json, {sign path: request}
## (only the levels named after -- if any):
##   {"roadside": {"side": "out" | "left" | "right", "width": metres,
##       "lift": metres from the ground to the sign's bottom (1.2),
##       "gap": metres from the road's edge to the sign's near edge (1.5),
##       "along": metres to move it along the road (0)}}
##       beside the main road where it is now, facing the cars coming
##       (Rauel: "WHY IS THIS SIGN IN THE MIDDLE OF THE ROAD? PUT IT WHERE
##       NORMAL SIGNS GO!!")
##   {"rooftop": {"building": node path (a box mesh or a body with one),
##       "height": metres (default: a quarter of the building's height, 2..6),
##       "width_frac": most of the building's width (0.85)}}
##       standing on the roof at its road-facing edge (Rauel: "It should be
##       smaller and on TOP of the building like a sign")
##   godot --path . -s tools/signs/place.gd [-- level.tscn ...]  (needs physics: not --headless-safe
##   for raycasts? it is: physics runs headless)
const REQ := "res://tools/signs/place_requests"
var queue: Array = []
var main: Node
var level := ""
var reqs: Dictionary = {}
var f := 0
var nodes := {}   # (request path -> node, found before the level enters the tree: "@" names change there)


func _initialize() -> void:
	var only := OS.get_cmdline_user_args()
	for fn in DirAccess.get_files_at(REQ):
		var lv := fn.get_basename() + ".tscn"
		if fn.ends_with(".json") and (only.is_empty() or lv in only):
			queue.append([lv, JSON.parse_string(FileAccess.get_file_as_string("%s/%s" % [REQ, fn]))])
	_next()


func _path_of(lv: String) -> String:
	for d in ["res://scenes/tracks", "res://scenes/basher", "res://scenes/battle", "res://scenes/battle/tour", "res://scenes/soccar"]:
		if FileAccess.file_exists("%s/%s" % [d, lv]):
			return "%s/%s" % [d, lv]
	return ""


func _next() -> void:
	if main:
		main.queue_free()
		main = null
	if queue.is_empty():
		quit(0)
		return
	var q: Array = queue.pop_front()
	level = q[0]
	reqs = q[1]
	RaceSetup.mode = "time_trial"
	OS.set_environment("INTRO", "0")
	main = (load(_path_of(level)) as PackedScene).instantiate()
	nodes = {}
	for p in reqs:
		nodes[p] = main.get_node_or_null(NodePath(str(p)))
		var r: Dictionary = reqs[p]
		if r.has("rooftop"):
			nodes[str(r.rooftop.building)] = main.get_node_or_null(NodePath(str(r.rooftop.building)))
	root.add_child(main)
	f = 0


func _physics_process(_d: float) -> bool:
	if main == null:
		return false
	f += 1
	if f < 5:
		return false
	SignOverrides._data = null
	var mine: Dictionary = SignOverrides.for_level(level).duplicate(true)
	var road: Path3D = null
	var rm := main.get_node_or_null("RaceManager")
	if rm and rm.get("main_route") is Path3D:
		road = rm.get("main_route")
	for p in reqs:
		var s := nodes.get(p) as SignArt
		if s == null:
			print("%s: no sign %s" % [level, p])
			continue
		var r: Dictionary = reqs[p]
		var out := {}
		if r.has("roadside") and road:
			out = _roadside(s, road, r.roadside)
		elif r.has("rooftop"):
			out = _rooftop(s, r.rooftop)
		if out.is_empty():
			continue
		var a: Dictionary = mine.get(str(p), {})
		for k in out:
			a[k] = out[k]
		mine[str(p)] = a
		print("%s %s -> %s" % [level, p, out])
	SignOverrides.save_level(level, mine)
	_next()
	return false


func _ground(x: float, z: float, from_y: float) -> float:
	var space := main.get_viewport().world_3d.direct_space_state
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, from_y + 60.0, z), Vector3(x, from_y - 200.0, z))
	var hit := space.intersect_ray(q)
	return float((hit.position as Vector3).y) if not hit.is_empty() else from_y


func _aspect(s: SignArt) -> float:
	var t := s.texture()
	return float(t.get_width()) / float(maxi(t.get_height(), 1)) if t else 3.0


func _roadside(s: SignArt, road: Path3D, r: Dictionary) -> Dictionary:
	var c := road.curve
	var L := c.get_baked_length()
	var mid := s.global_transform * Vector3(s.center.x, s.center.y, s.depth)
	var off := fposmod(c.get_closest_offset(road.to_local(mid)) + float(r.get("along", 0.0)), L)
	var on := road.to_global(c.sample_baked(off, true))
	var ahead := road.to_global(c.sample_baked(fposmod(off + 3.0, L), true))
	var fwd := ahead - on
	fwd.y = 0.0
	fwd = fwd.normalized()
	var right := Vector3(-fwd.z, 0.0, fwd.x)
	var side := 1.0
	match str(r.get("side", "out")):
		"left":
			side = -1.0
		"right":
			side = 1.0
		_:
			# The outside of the bend (where a driver looks): the bend turns
			# towards the side the road goes 30 m on.
			var later := road.to_global(c.sample_baked(fposmod(off + 30.0, L), true))
			side = -1.0 if (later - on).dot(right) > 0.0 else 1.0
	var half := float(road.call("width_at", off)) * 0.5 if road.has_method("width_at") else 8.0
	var w := float(r.get("width", minf(s.size().x, 4.0)))
	var h := w / _aspect(s)
	var gap := float(r.get("gap", 1.5))
	# Standing beside the road, turned 30 degrees from facing straight down
	# it, towards it (so it reads from the lane).
	var face := (-fwd).rotated(Vector3.UP, deg_to_rad(30.0) * -side)
	var at := on + right * side * (half + gap + w * 0.5 * absf(face.dot(right)) + 0.3)
	var gy := _ground(at.x, at.z, on.y)
	if gy < on.y - 3.0:
		# (A raised road: nothing beside it but the ground far below. Level
		# with the road, then - check these in a still.)
		print("  (raised road: %s set level with the road, not the ground %.1f m below)" % [s.name, on.y - gy])
		gy = on.y
	at.y = gy + float(r.get("lift", 1.2)) + h * 0.5
	return {"at": [snappedf(at.x, 0.01), snappedf(at.y, 0.01), snappedf(at.z, 0.01)], "face": [snappedf(face.x, 0.001), snappedf(face.z, 0.001)], "width": snappedf(w, 0.01)}


func _rooftop(s: SignArt, r: Dictionary) -> Dictionary:
	var b := nodes.get(str(r.building)) as Node3D
	if b == null:
		print("no building %s" % r.building)
		return {}
	var mi := b as MeshInstance3D
	if mi == null:
		mi = b.find_child("*", true, false) as MeshInstance3D
	var bb := mi.get_aabb()
	var t := mi.global_transform
	# The building's face that looks most the way the sign does.
	var want := s.global_basis.z.normalized()
	var axes := [t.basis.x, t.basis.z]
	var halfs := [bb.size.x * 0.5 * t.basis.x.length(), bb.size.z * 0.5 * t.basis.z.length()]
	var k := 0 if absf(axes[0].normalized().dot(want)) >= absf(axes[1].normalized().dot(want)) else 1
	var n: Vector3 = (axes[k] as Vector3).normalized()
	if n.dot(want) < 0.0:
		n = -n
	n.y = 0.0
	n = n.normalized()
	var across: float = halfs[1 - k] * 2.0
	var centre := t * bb.get_center()
	var top := (t * bb.end).y if (t * bb.end).y > (t * bb.position).y else (t * bb.position).y
	var tall := bb.size.y * t.basis.y.length()
	var h := float(r.get("height", clampf(tall * 0.25, 2.0, 6.0)))
	var w := minf(h * _aspect(s), across * float(r.get("width_frac", 0.85)))
	h = w / _aspect(s)
	var at := centre + n * (float(halfs[k]) - 0.6)
	at.y = top + 0.2 + h * 0.5
	return {"at": [snappedf(at.x, 0.01), snappedf(at.y, 0.01), snappedf(at.z, 0.01)], "face": [snappedf(n.x, 0.001), snappedf(n.z, 0.001)], "width": snappedf(w, 0.01)}
