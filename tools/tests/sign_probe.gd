extends SceneTree
## Prints where some signs are. LEVEL=res path, PATHS="a;b" (paths from the level root).
func _initialize() -> void:
	var main: Node = load(OS.get_environment("LEVEL")).instantiate()
	root.add_child(main)
	await process_frame
	for p in OS.get_environment("PATHS").split(";"):
		var s = main.get_node_or_null(p)
		if s == null:
			print(p, " MISSING"); continue
		var c: Vector3 = s.global_transform * Vector3(s.center.x, s.center.y, 0.0)
		var n: Vector3 = s.global_basis.z.normalized()
		var w: float = s.width * s.global_basis.get_scale().x
		var q := PhysicsRayQueryParameters3D.create(c + n * 0.3, c + n * 8.0)
		var hit := root.world_3d.direct_space_state.intersect_ray(q) if root.world_3d else {}
		print("%s c=%s n=%s w=%.2f parent=%s hit_in_front=%s" % [p, c.snapped(Vector3.ONE*0.1), n.snapped(Vector3.ONE*0.01), w, s.get_parent().name, (str(main.get_path_to(hit.collider)) + "@" + str(hit.position.snapped(Vector3.ONE*0.1))) if hit else "none"])
	quit()
