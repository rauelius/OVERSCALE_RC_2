extends SceneTree
## Steep triangles in a road's collision near a point (folds and lips that
## stop a car dead): -- <track> x y z [radius] [road node path]
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var rootn: Node = load("res://scenes/tracks/%s.tscn" % a[0]).instantiate()
	get_root().add_child(rootn)
	await process_frame
	var p := Vector3(float(a[1]), float(a[2]), float(a[3]))
	var rad := float(a[4]) if a.size() > 4 else 2.0
	var body := rootn.get_node(a[5] if a.size() > 5 else "Roads/MainRoad/RoadBody") as StaticBody3D
	print("body ", body, " kids ", body.get_child_count())
	for cs in body.get_children():
		if not (cs is CollisionShape3D):
			continue
		var sh := (cs as CollisionShape3D).shape as ConcavePolygonShape3D
		if sh == null:
			continue
		var xf := (cs as Node3D).global_transform
		var f := sh.get_faces()
		print("shape faces ", f.size() / 3)
		for i in range(0, f.size(), 3):
			var v0 := xf * f[i]
			var v1 := xf * f[i + 1]
			var v2 := xf * f[i + 2]
			var c := (v0 + v1 + v2) / 3.0
			if c.distance_to(p) > rad:
				continue
			var n := (v1 - v0).cross(v2 - v0).normalized()
			if absf(n.y) < 0.95:
				print("tri %s %s %s n=%s" % [v0.snapped(Vector3.ONE * 0.01), v1.snapped(Vector3.ONE * 0.01), v2.snapped(Vector3.ONE * 0.01), n.snapped(Vector3.ONE * 0.01)])
	quit()
