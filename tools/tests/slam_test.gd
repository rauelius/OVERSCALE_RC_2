extends SceneTree
## Slam and wall ride in the test arena.
##  A) jump, slam down at the top: lands much sooner than a normal hop
##  B) driving along the west wall, jump, steer left + tap drift: slams onto
##     the wall and rides it; falls off when the wall ride runs out
var main: Node
var car: RCCar
var f := 0
var phase := 0
var t0 := 0
var air := 0
var lines := []
func _initialize() -> void:
	main = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	car.slammed.connect(func(w): lines.append("  slammed (to_wall=%s) at dt=%d" % [w, f - t0]))
func start(p: int, pos: Vector3) -> void:
	phase = p
	car.warp_to(Transform3D(Basis.IDENTITY, pos))
	car.speed = 30.0
	car.velocity = -car.global_basis.z * 30.0
	t0 = f
	air = 0
func _physics_process(_d: float) -> bool:
	f += 1
	Input.action_press("accelerate")
	if f == 40: start(1, Vector3(-100, 0.5, 120))
	var dt := f - t0
	if phase == 1 or phase == 2:
		if dt == 5: Input.action_press("jump")
		if dt == 7: Input.action_release("jump")
		if phase == 1 and dt == 25: Input.action_press("drift")
		if phase == 1 and dt == 27: Input.action_release("drift")
		if dt > 7 and not car.is_on_floor(): air += 1
		if dt > 10 and car.is_on_floor():
			lines.append("phase %d (%s): air time %.2f s" % [phase, "slam at the top" if phase == 1 else "plain hop", air / 60.0])
			if phase == 1: start(2, Vector3(-100, 0.5, 120))
			else: start(3, Vector3(-145.5, 0.5, 100))
	if phase == 3:
		if dt == 5: Input.action_press("jump")
		if dt == 7: Input.action_release("jump")
		if dt == 18: Input.action_press("steer_left"); Input.action_press("drift")
		if dt == 20: Input.action_release("drift")
		if dt == 22: Input.action_release("steer_left")
		if dt % 30 == 0 and dt <= 330:
			lines.append("  dt=%3d pos=%s up=%s floor=%s wall_ride=%.1f speed=%.0f magnetic=%s" % [dt, car.global_position.snapped(Vector3.ONE * 0.1), car.global_basis.y.snapped(Vector3.ONE * 0.01), car.is_on_floor(), car.wall_ride_left, car.speed, car.on_magnetic])
		if dt == 330:
			for l in lines: print(l)
			return true
	return false
