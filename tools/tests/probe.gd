extends SceneTree
var main: Node
var f := 0
func _initialize() -> void:
	RaceSetup.mode = "time_trial"
	main = load("res://scenes/tracks/%s.tscn" % OS.get_environment("TRACK")).instantiate()
	root.add_child(main)
func _physics_process(_d: float) -> bool:
	f += 1
	if f == 5:
		var a := OS.get_cmdline_user_args()
		var p := Vector3(float(a[0]), float(a[1]), float(a[2]))
		var space: PhysicsDirectSpaceState3D = (main as Node3D).get_world_3d().direct_space_state
		for ang in range(0, 360, 30):
			var dir := Vector3(cos(deg_to_rad(ang)), 0, sin(deg_to_rad(ang)))
			var q := PhysicsRayQueryParameters3D.create(p, p + dir * 6.0)
			q.collide_with_areas = true
			var hit := space.intersect_ray(q)
			if not hit.is_empty():
				print(ang, ": ", (hit.collider as Node).get_path(), " at ", (hit.position as Vector3).snapped(Vector3.ONE * 0.1), " n ", (hit.normal as Vector3).snapped(Vector3.ONE * 0.01))
		var pq := PhysicsPointQueryParameters3D.new()
		pq.position = p
		pq.collide_with_areas = true
		for r in space.intersect_point(pq):
			print("inside: ", (r.collider as Node).get_path())
		return true
	return false
