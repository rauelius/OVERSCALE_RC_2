extends SceneTree
## Rays straight down along a 3D line (env TRACK or SCENE, A "x,y,z", B "x,y,z",
## N samples): prints hit height, normal and collider at each.
var main: Node
var f := 0
func _initialize() -> void:
	var path := OS.get_environment("SCENE") if OS.has_environment("SCENE") else "res://scenes/tracks/%s.tscn" % OS.get_environment("TRACK")
	main = load(path).instantiate()
	root.add_child(main)
func _v(s: String) -> Vector3:
	var p := s.split(",")
	return Vector3(float(p[0]), float(p[1]), float(p[2]))
func _physics_process(_d: float) -> bool:
	f += 1
	if f < 5:
		return false
	var a := _v(OS.get_environment("A"))
	var b := _v(OS.get_environment("B"))
	var n := int(OS.get_environment("N"))
	var space := (main as Node3D).get_world_3d().direct_space_state
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 6.0, p + Vector3.DOWN * 6.0)
		var h := space.intersect_ray(q)
		if h.is_empty():
			print("%s  -" % p)
		else:
			print("%s  y=%.3f n=%s %s" % [p, h.position.y, (h.normal as Vector3).snapped(Vector3.ONE * 0.01), (h.collider as Node).name])
	return true
