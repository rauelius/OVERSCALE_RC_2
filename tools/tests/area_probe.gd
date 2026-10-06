extends SceneTree
## Which Area3Ds (catch zones, checkpoints, triggers) contain a point?
## godot --headless --path . --script res://tools/tests/area_probe.gd -- <track> x y z [radius]
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var rootn: Node = load("res://scenes/tracks/%s.tscn" % a[0]).instantiate()
	get_root().add_child(rootn)
	await physics_frame
	await physics_frame
	var p := Vector3(float(a[1]), float(a[2]), float(a[3]))
	var r := float(a[4]) if a.size() > 4 else 0.5
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = r
	q.shape = s
	q.transform = Transform3D(Basis.IDENTITY, p)
	q.collide_with_areas = true
	q.collide_with_bodies = false
	q.collision_mask = 0xFFFFFFFF
	# (Many areas sit on layer 0, so test each box by hand.)
	for ar in rootn.find_children("*", "Area3D", true, false):
		for cs in (ar as Node).find_children("*", "CollisionShape3D", true, false):
			var box := (cs as CollisionShape3D).shape as BoxShape3D
			if box == null:
				continue
			var lp: Vector3 = (cs as Node3D).global_transform.affine_inverse() * p
			var h := box.size * 0.5 + Vector3.ONE * r
			if absf(lp.x) <= h.x and absf(lp.y) <= h.y and absf(lp.z) <= h.z:
				print("%s  at %s" % [rootn.get_path_to(ar), (ar as Node3D).global_position.round()])
	if OS.has_environment("NEAR"):
		for ar in rootn.find_children("*", "Area3D", true, false):
			var gp: Vector3 = (ar as Node3D).global_position
			if gp.distance_to(p) < float(OS.get_environment("NEAR")):
				var sz = ar.get("size")
				print("near %s at %s size %s" % [rootn.get_path_to(ar), gp.round(), sz])
	if OS.has_environment("BODIES"):
		q.collide_with_areas = false
		q.collide_with_bodies = true
		for hit in rootn.get_world_3d().direct_space_state.intersect_shape(q, 64):
			print("body %s" % rootn.get_path_to(hit.collider))
	quit()
