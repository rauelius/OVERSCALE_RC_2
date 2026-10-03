extends SceneTree
var main: Node
var f := 0
func _initialize() -> void:
	main = load("res://scenes/tracks/backyard_canyon.tscn").instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 3:
		var ca: Node = main.get_node("Car/CarAudio")
		print("script: ", ca.get_script(), " path: ", ca.get_script().resource_path if ca.get_script() else "none")
		print("_roll: ", ca.get("_roll"), " _engine: ", ca.get("_engine"), " _wind: ", ca.get("_wind"))
		print("children: ", ca.get_child_count())
		return true
	return false
