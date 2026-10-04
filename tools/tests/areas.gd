extends SceneTree
## List the Area3Ds (catch zones, dark zones, ...) whose box is near a point.
## Env TRACK. Args: x y z
var main: Node
var f := 0
func _initialize() -> void:
	main = load("res://scenes/tracks/%s.tscn" % OS.get_environment("TRACK")).instantiate()
	root.add_child(main)

func _process(_d: float) -> bool:
	f += 1
	if f < 3:
		return false
	var a := OS.get_cmdline_user_args()
	var p := Vector3(float(a[0]), float(a[1]), float(a[2]))
	for n in main.find_children("*", "Area3D", true, false):
		var ar := n as Area3D
		var sz = ar.get("size")
		if typeof(sz) != TYPE_VECTOR3:
			continue
		var l := ar.to_local(p)
		var s: Vector3 = sz
		if absf(l.x) < s.x * 0.5 + 2 and absf(l.y) < s.y * 0.5 + 2 and absf(l.z) < s.z * 0.5 + 2:
			print(ar.get_path(), " at ", ar.global_position.round(), " size ", s)
	return true
