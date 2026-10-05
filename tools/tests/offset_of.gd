extends SceneTree
## Main-road distance nearest each point: -- <track> x,y,z [x,y,z ...]
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var root: Node = load("res://scenes/tracks/%s.tscn" % a[0]).instantiate()
	get_root().add_child(root)
	var road := root.get_node("Roads/MainRoad") as Path3D
	print("length %.0f" % road.curve.get_baked_length())
	for i in range(1, a.size()):
		var p := a[i].split(",")
		var v := Vector3(float(p[0]), float(p[1]), float(p[2]))
		var off := road.curve.get_closest_offset(road.to_local(v))
		print("%s -> d %.0f (%.1f away)" % [a[i], off, road.to_global(road.curve.sample_baked(off)).distance_to(v)])
	quit()
