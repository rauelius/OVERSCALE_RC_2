extends SceneTree
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var rootn: Node = load("res://scenes/tracks/%s.tscn" % a[0]).instantiate()
	get_root().add_child(rootn)
	await process_frame
	var p := Vector3(float(a[1]), float(a[2]), float(a[3]))
	for r in rootn.get_node("Roads").find_children("*", "Path3D", true, false):
		var path := r as Path3D
		var off := path.curve.get_closest_offset(path.to_local(p))
		var q := path.to_global(path.curve.sample_baked(off))
		var w := float(path.call("width_at", off)) if path.has_method("width_at") else 0.0
		if Vector2(q.x - p.x, q.z - p.z).length() < 20.0:
			print("%s d=%.0f at %s width %.1f flat %.1f" % [path.name, off, q.round(), w, Vector2(q.x - p.x, q.z - p.z).length()])
	quit()
