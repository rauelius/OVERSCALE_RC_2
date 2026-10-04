extends SceneTree
## Air flips. Each run drops the car from 25 units up while driving forward.
##  1: hold nose-down for a full flip  -> lands upright, +25 boost
##  2: half flip, then let go          -> still lands upright, no reward
##  3: nose-up + boost + double jump   -> must not climb (no flying)
##  4: drift sparks and boost flame turn on
var main: Node
var car: RCCar
var f := 0
var phase := 0
var t0 := 0
var tricks: Array = []
var max_y := -99.0
var start_y := 0.0
func _initialize() -> void:
	main = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")
func drop(height: float) -> void:
	car.warp_to(Transform3D(Basis.IDENTITY, Vector3(-100, height, 120)))
	car.speed = 30.0
	car.velocity = Vector3(0, 0, -30)
	car.boost = 0.0
	t0 = f
	start_y = height
	max_y = height
func _physics_process(_d: float) -> bool:
	f += 1
	if f == 3:
		car.trick_landed.connect(func(n, g): tricks.append([n, g]))
		phase = 1
		drop(25.0)
	if phase == 0:
		return false
	var dt := f - t0
	Input.action_press("accelerate")
	Input.action_release("pitch_down"); Input.action_release("pitch_up"); Input.action_release("boost")
	if dt != 30 and dt != 45: Input.action_release("jump")
	max_y = maxf(max_y, car.global_position.y)
	match phase:
		1:
			if dt < 75: Input.action_press("pitch_down")
		2:
			if dt < 25: Input.action_press("pitch_down")
		3:
			if dt < 80:
				Input.action_press("pitch_up"); Input.action_press("boost"); car.boost = 100.0
			if dt == 30 or dt == 45: Input.action_press("jump")
			if dt == 31 or dt == 46: print("   3: dt=%d y=%.1f vy=%.1f jumps_left=%d" % [dt, car.global_position.y, car.velocity.y, car.get("_jumps_left")])
		4:
			if dt == 1: car.warp_to(Transform3D(Basis.IDENTITY, Vector3(-100, 0.5, 120)))
			if dt > 40 and dt < 100: Input.action_press("steer_left"); Input.action_press("drift")
			if dt == 95:
				var fx: Node = car.get_node("Effects")
				print("4: drifting=%s sparks=%s flame=%s" % [car.is_drifting, fx.get("_sparks").map(func(s): return s.emitting), fx.get("_flame").emitting])
			if dt == 100: Input.action_release("steer_left"); Input.action_release("drift")
			if dt > 100 and dt < 130:
				car.boost = 100.0; Input.action_press("boost")
			if dt == 125:
				var fx: Node = car.get_node("Effects")
				print("4: boosting=%s flame=%s sparks=%s" % [car.is_turbo(), fx.get("_flame").emitting, fx.get("_sparks").map(func(s): return s.emitting)])
				return true
			return false
	if dt == 200:
		print("%d: jumps used=%d upright=%.2f on_floor=%s boost=%.0f highest=%.1f (dropped from %.0f) tricks=%s" % [phase, 2 - int(car.get("_jumps_left")) if not car.is_on_floor() else -1, car.global_basis.y.dot(Vector3.UP), car.is_on_floor(), car.boost, max_y, start_y, tricks])
		tricks.clear()
		phase += 1
		drop(25.0)
	return false
