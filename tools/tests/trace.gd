extends SceneTree
var car: CharacterBody3D
var f := 0
func _initialize() -> void:
	var main: Node = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")
func _physics_process(_d: float) -> bool:
	f += 1
	if f == 10: Input.action_press("accelerate")
	if f >= 120 and f <= 170 and f % 4 == 0:
		print("f=%d z=%.2f y=%.2f vy=%.2f floor=%s n=%s" % [f, car.global_position.z, car.global_position.y, car.velocity.y, car.is_on_floor(), car.get_floor_normal()])
	return f > 170
func _process(_d: float) -> bool:
	if f == 20:
		var space := car.get_world_3d().direct_space_state
		for z in [-29.0, -32.0, -35.0, -39.0, -41.0]:
			var q := PhysicsRayQueryParameters3D.create(Vector3(0, 20, z), Vector3(0, -5, z))
			q.exclude = [car.get_rid()]
			var hit := space.intersect_ray(q)
			print("ray z=", z, " hit y=", hit.get("position", Vector3.ZERO).y, " ", hit.get("collider"))
	return false
