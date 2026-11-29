extends SceneTree
## (Nov 28) Meshes whose box holds a point: LEVEL, AT="x,y,z", R (grow, m).
func _initialize() -> void:
	var main: Node = load(OS.get_environment("LEVEL")).instantiate()
	root.add_child(main)
	await process_frame
	var a := OS.get_environment("AT").split_floats(",")
	var p := Vector3(a[0], a[1], a[2])
	var r := float(OS.get_environment("R"))
	for m in main.find_children("*", OS.get_environment("CLS") if OS.has_environment("CLS") else "MeshInstance3D", true, false):
		var bb: AABB = m.global_transform * m.get_aabb()
		if bb.grow(r).has_point(p):
			print(main.get_path_to(m), " ", bb.position.snapped(Vector3.ONE*0.01), " size ", bb.size.snapped(Vector3.ONE*0.01))
	quit()
