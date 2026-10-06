extends SceneTree
## Rays straight down along a line: -- <track> x0,z0 x1,z1 [steps] [top_y]
## Prints the surface height, normal and collider at each step.
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var rootn: Node = load("res://scenes/tracks/%s.tscn" % a[0]).instantiate()
	get_root().add_child(rootn)
	await physics_frame
	await physics_frame
	var p0 := a[1].split(",")
	var p1 := a[2].split(",")
	var n := int(a[3]) if a.size() > 3 else 20
	var top := float(a[4]) if a.size() > 4 else 60.0
	var space := rootn.get_viewport().get_world_3d().direct_space_state
	for i in n + 1:
		var k := float(i) / n
		var x := lerpf(float(p0[0]), float(p1[0]), k)
		var z := lerpf(float(p0[1]), float(p1[1]), k)
		var q := PhysicsRayQueryParameters3D.create(Vector3(x, top, z), Vector3(x, -50, z))
		var h := space.intersect_ray(q)
		if h.is_empty():
			print("%.2f,%.2f  -" % [x, z])
		else:
			print("%.2f,%.2f  y=%.3f n=%s %s shape %d" % [x, z, (h.position as Vector3).y, (h.normal as Vector3).snapped(Vector3.ONE * 0.01), (h.collider as Node).name, h.shape])
	quit()
