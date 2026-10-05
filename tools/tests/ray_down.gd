extends SceneTree
## Cast rays straight down at x z points: what's under them. Env TRACK.
## Args: x z [x z ...]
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
		var space: PhysicsDirectSpaceState3D = (main as Node3D).get_world_3d().direct_space_state
		for i in range(0, a.size() - 1, 2):
			var p := Vector3(float(a[i]), 80.0, float(a[i + 1]))
			var ex: Array[RID] = []
			for k in 6:
				var q := PhysicsRayQueryParameters3D.create(p, Vector3(p.x, -20, p.z))
				q.exclude = ex
				var hit := space.intersect_ray(q)
				if hit.is_empty():
					break
				print("(%s, %s) hit %s at y %.2f n %s" % [a[i], a[i + 1], (hit.collider as Node).get_path(), (hit.position as Vector3).y, (hit.normal as Vector3).snapped(Vector3.ONE * 0.01)])
				ex.append(hit.rid)
		return true
	return false
