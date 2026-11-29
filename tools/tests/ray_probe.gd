extends SceneTree
## (Nov 28) What a ray hits: LEVEL, RAYS="ax,ay,az:bx,by,bz;..." (all hits along it).
func _initialize() -> void:
	var main: Node = load(OS.get_environment("LEVEL")).instantiate()
	root.add_child(main)
	await physics_frame
	await physics_frame
	var ss := root.world_3d.direct_space_state
	for r in OS.get_environment("RAYS").split(";"):
		var p := r.split(":")
		var fa := p[0].split_floats(","); var fb := p[1].split_floats(",")
		var from := Vector3(fa[0], fa[1], fa[2]); var to := Vector3(fb[0], fb[1], fb[2])
		var ex: Array[RID] = []
		print("ray ", from, " -> ", to)
		for k in 6:
			var q := PhysicsRayQueryParameters3D.create(from, to)
			q.exclude = ex
			var h := ss.intersect_ray(q)
			if h.is_empty():
				break
			print("   ", main.get_path_to(h.collider), " @ ", (h.position as Vector3).snapped(Vector3.ONE * 0.1))
			ex.append(h.rid)
	quit()
