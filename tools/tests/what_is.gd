extends SceneTree
## Lists every mesh whose world bounding box contains a point (or comes
## within `pad` of it): -- <track> <x> <y> <z> [pad]. Or "-- <track> d <distance> [lateral] [up] [pad]"
## to use a point on the main road.
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var root: Node = load("res://scenes/tracks/%s.tscn" % a[0]).instantiate()
	get_root().add_child(root)
	await process_frame
	var p := Vector3.ZERO
	var pad := 0.0
	if a[1] == "d":
		var road := root.get_node("Roads/MainRoad") as Path3D
		var c := road.curve
		var d := float(a[2])
		var o := road.to_global(c.sample_baked(d, true))
		var o2 := road.to_global(c.sample_baked(d + 1.0, true))
		var fwd := (o2 - o).normalized()
		var right := fwd.cross(Vector3.UP).normalized()
		p = o + right * (float(a[3]) if a.size() > 3 else 0.0) + Vector3.UP * (float(a[4]) if a.size() > 4 else 1.0)
		pad = float(a[5]) if a.size() > 5 else 0.0
	else:
		p = Vector3(float(a[1]), float(a[2]), float(a[3]))
		pad = float(a[4]) if a.size() > 4 else 0.0
	print("point ", p)
	for n in root.find_children("*", "GeometryInstance3D", true, false):
		var mi := n as GeometryInstance3D
		if not mi.is_visible_in_tree():
			continue
		var bb := (mi.global_transform * mi.get_aabb()).grow(pad)
		if bb.has_point(p):
			print(root.get_path_to(mi), "  ", (mi.global_transform * mi.get_aabb()))
	quit()
