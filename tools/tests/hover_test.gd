extends SceneTree
## Hover: jump, then press and hold jump again in the air.
##  A) full meter: hovers (stays up much longer), meter drains, lands upright
##  B) empty meter: a plain second jump (wobbly), no hover
##  C) only one hop: baseline air time
## Also checks the hover stops when you let go.
var main: Node
var car: RCCar
var f := 0
var phase := 0
var t0 := 0
var air := 0
var max_y := 0.0
var start_y := 0.0
var res := []
func _initialize() -> void:
	main = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")
func start(p: int) -> void:
	phase = p
	car.warp_to(Transform3D(Basis.IDENTITY, Vector3(-100, 0.5, 120)))
	car.speed = 20.0
	car.velocity = -car.global_basis.z * 20.0
	car._set_boost(100.0 if p == 1 or p == 4 else 0.0)
	t0 = f
	air = 0
	max_y = 0.0
	start_y = car.global_position.y
func _physics_process(_d: float) -> bool:
	f += 1
	Input.action_press("accelerate")
	if f == 60: start(1)
	if phase > 0:
		var dt := f - t0
		if dt == 10: Input.action_press("jump")
		if dt == 12: Input.action_release("jump")
		if phase != 3:
			if dt == 30: Input.action_press("jump")
			var hold_until := 30 + (60 if phase == 4 else 400)
			if dt == hold_until: Input.action_release("jump")
		if dt > 12 and not car.is_on_floor(): air += 1
		max_y = maxf(max_y, car.global_position.y - start_y)
		if dt == 45: res.append("  phase %d at 0.5 s into the second press: hovering=%s boost=%.0f vy=%.1f" % [phase, car.is_hovering, car.boost, car.velocity.y])
		if dt > 40 and car.is_on_floor():
			res.append("phase %d: air time %.2f s, highest %.1f, boost left %.0f, hovering=%s, upright=%.2f" % [phase, air / 60.0, max_y, car.boost, car.is_hovering, car.global_basis.y.dot(Vector3.UP)])
			Input.action_release("jump")
			if phase == 4:
				for r in res: print(r)
				return true
			start(phase + 1)
	if f > 3000:
		for r in res: print(r)
		print("TIMEOUT phase %d" % phase)
		return true
	return false
