extends SceneTree
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var rootn: Node = load("res://scenes/tracks/%s.tscn" % a[0]).instantiate()
	get_root().add_child(rootn)
	await process_frame
	await process_frame
	var p := Vector3(float(a[1]), float(a[2]), float(a[3]))
	for h in get_nodes_in_group("timed_hazards"):
		var hp: Vector3 = (h as Node3D).global_position
		var d := Vector2(hp.x - p.x, hp.z - p.z).length()
		if d < 45.0:
			print("%s %s at %s flat %.1f dy %.1f" % [h.name, h.get_script().resource_path.get_file(), hp.round(), d, hp.y - p.y])
	quit()
