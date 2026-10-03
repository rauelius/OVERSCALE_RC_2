extends SceneTree
func _initialize() -> void:
	print("A")
	var ps: PackedScene = load("res://scenes/car.tscn")
	print("B")
	var car = ps.instantiate()
	print("C")
	root.add_child(car)
	print("D")
	quit()
