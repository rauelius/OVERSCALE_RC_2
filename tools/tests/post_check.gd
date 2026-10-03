extends SceneTree
var main: Node
var f := 0
func _initialize() -> void:
	main = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f < 3: return false
	for n in ["RailStraight", "RailBenchHandrail", "RailSCurve"]:
		var rail := main.get_node("TestArena/Tricks/" + n)
		var posts := 0
		var tubes := 0
		for c in rail.get_children():
			if c is CSGPolygon3D: tubes += 1
			elif c is MeshInstance3D: posts += 1
		print(n, ": tubes=", tubes, " posts=", posts)
	return true
