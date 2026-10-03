extends SceneTree
var car: RCCar
var main: Node
var f := 0
var lane := 0.0
var prev_y := 0.0
var events := 0
func _initialize() -> void:
	lane = float(OS.get_cmdline_user_args()[0])
	main = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")
func _physics_process(_d: float) -> bool:
	f += 1
	if f == 3:
		car.warp_to(Transform3D(Basis(Vector3.UP, deg_to_rad(-90)), Vector3(-60, 0.5, 110 + lane)))
	if f == 5: Input.action_press("accelerate")
	var p := car.global_position
	if f > 60 and p.x > -32 and p.x < 32:
		var odd := absf(p.y - prev_y) > 0.02 or not car.is_on_floor() or car.global_basis.y.y < 0.995 or absf(car.velocity.length() - car.speed) > 1.0
		if odd:
			events += 1
			if events < 15:
				print("f=%d x=%.1f y=%.3f dy=%.3f floor=%s mag=%s up=%s vel=%.1f spd=%.1f" % [f, p.x, p.y, p.y - prev_y, car.is_on_floor(), car.on_magnetic, car.global_basis.y, car.velocity.length(), car.speed])
	prev_y = p.y
	if f == 200:
		print("lane ", lane, ": odd frames inside tunnel = ", events)
		return true
	return false
