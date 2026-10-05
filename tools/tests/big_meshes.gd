extends SceneTree
## Lists big meshes whose world AABB reaches a given height band.
## -- <track> <y0> <y1> <min_size>
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var root: Node = load("res://scenes/tracks/%s.tscn" % a[0]).instantiate()
	get_root().add_child(root)
	await process_frame
	var y0 := float(a[1]); var y1 := float(a[2]); var ms := float(a[3])
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var bb := mi.global_transform * mi.get_aabb()
		if bb.end.y >= y0 and bb.position.y <= y1 and maxf(bb.size.x, maxf(bb.size.y, bb.size.z)) >= ms:
			print(root.get_path_to(mi), "  ", bb)
	quit()
