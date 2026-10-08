extends SceneTree
## Lists visible meshes/bodies within R of P (env TRACK, P="x,y,z", R).
var main: Node3D
var f := 0
func _initialize() -> void:
	main = load("res://scenes/tracks/%s.tscn" % OS.get_environment("TRACK")).instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f < 3:
		return false
	var a := OS.get_environment("P").split(",")
	var o := Vector3(float(a[0]), float(a[1]), float(a[2]))
	var r := float(OS.get_environment("R")) if OS.has_environment("R") else 8.0
	for n in main.find_children("*", "Node3D", true, false):
		if not (n is MeshInstance3D or n is Label3D) or not (n as Node3D).is_visible_in_tree():
			continue
		var gi := n as VisualInstance3D
		var box := gi.global_transform * gi.get_aabb()
		var c := box.get_center()
		var close := box.grow(r).has_point(o)
		if close and box.size.length() < 60.0:
			print("  %s  centre %s size %s" % [n.get_path(), c.snapped(Vector3.ONE * 0.1), box.size.snapped(Vector3.ONE * 0.1)])
	return true
