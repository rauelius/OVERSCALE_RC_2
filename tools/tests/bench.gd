extends SceneTree
var car: CharacterBody3D
var f := 0
func _initialize() -> void:
	var main: Node = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	car.position = Vector3(50, 0.5, 55)
func _physics_process(_d: float) -> bool:
	f += 1
	if f == 5:
		car.respawn()
		car.set("_spawn_transform", car.global_transform)
	if f == 10: Input.action_press("accelerate")
	if f % 15 == 0:
		print("f=%d z=%.1f y=%.2f floor=%s speed=%.1f" % [f, car.global_position.z, car.global_position.y, car.is_on_floor(), car.speed])
	return f > 200
