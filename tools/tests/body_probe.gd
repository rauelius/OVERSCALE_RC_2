extends SceneTree
## Lists the solid bodies a car-sized box touches at a point:
## -- <track> <x> <y> <z> [half x] [half y] [half z]
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var root: Node = load("res://scenes/tracks/%s.tscn" % a[0]).instantiate()
	get_root().add_child(root)
	await physics_frame
	await physics_frame
	var p := Vector3(float(a[1]), float(a[2]), float(a[3]))
	var he := Vector3(float(a[4]) if a.size() > 4 else 1.2, float(a[5]) if a.size() > 5 else 0.6, float(a[6]) if a.size() > 6 else 2.0)
	var q := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = he * 2.0
	q.shape = box
	q.transform = Transform3D(Basis.IDENTITY, p)
	q.collision_mask = 0xFFFF
	for r in root.get_world_3d().direct_space_state.intersect_shape(q, 32):
		var c := r.collider as Node
		print("hit ", root.get_path_to(c), " ", c.get_class(), " meta surface ", c.get_meta("surface", ""))
	quit()
