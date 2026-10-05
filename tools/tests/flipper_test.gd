extends SceneTree
## Park the player car on a flipper paddle and see if it gets flung.
var main: Node
var car: RCCar
var f := 0
var fl: Node3D
func _initialize() -> void:
	RaceSetup.mode = "time_trial"
	main = load("res://scenes/tracks/jesters_courtyard.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	fl = main.find_child("FlipperL", true, false)
func _physics_process(_d: float) -> bool:
	f += 1
	if f == 330:
		car.global_transform = Transform3D(fl.global_basis, fl.to_global(Vector3(4.0, 0.6, 0)))
		car.velocity = Vector3.ZERO
		print("placed at ", car.global_position)
	if f > 330 and f % 10 == 0:
		print("f=%d pos=%s flight=%s" % [f, car.global_position.round(), car.in_cannon_flight()])
	return f > 330 + 60 * 6
