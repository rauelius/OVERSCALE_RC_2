extends SceneTree
## args: <station index> <mode: none|balance|sideways>
var car: RCCar
var main: Node
var f := 0
var station := 4
var mode := "none"
var grind_start := -1
var grind_frames := 0
var bails := 0
var completed := 0
var was_grinding := false
var max_lean := 0.0
var landed_frame := -1
var events: Array = []

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	station = int(a[0]); mode = a[1]
	seed(int(a[2]) if a.size() > 2 else 1)
	main = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")

func _physics_process(_d: float) -> bool:
	f += 1
	if f == 3:
		if mode == "sideways":
			# Jump across the straight rail at 90 degrees.
			car.warp_to(Transform3D(Basis(Vector3.UP, deg_to_rad(90)), Vector3(10, 0.5, -80)))
		else:
			main.call("_warp", station)
	if f == 5: Input.action_press("accelerate")
	if mode == "sideways" and f == 50: Input.action_press("jump")
	if mode == "sideways" and f == 52: Input.action_release("jump")

	if car.is_grinding:
		grind_frames += 1
		max_lean = maxf(max_lean, absf(car.grind_balance))
		if not was_grinding:
			events.append("snap f=%d lean0=%.2f" % [f, car.grind_balance])
		if mode == "sloppy" and f % 6 == 0:
			var lean: float = car.grind_balance
			Input.action_release("steer_left"); Input.action_release("steer_right")
			if lean > 0.3: Input.action_press("steer_right")
			elif lean < -0.3: Input.action_press("steer_left")
		if mode == "balance":
			var predict: float = car.grind_balance + 0.35 * car.get("_balance_velocity")
			Input.action_release("steer_left"); Input.action_release("steer_right")
			if predict > 0.06: Input.action_press("steer_right")
			elif predict < -0.06: Input.action_press("steer_left")
	elif was_grinding:
		Input.action_release("steer_left"); Input.action_release("steer_right")
		if car.get("_jumps_left") == 0:
			bails += 1
			events.append("BAIL f=%d after %.2fs" % [f, grind_frames / 60.0])
		else:
			completed += 1
			events.append("rode off end f=%d (%.2fs on rail)" % [f, grind_frames / 60.0])
		grind_frames = 0
	was_grinding = car.is_grinding
	if f == 420:
		print("station=%d mode=%s  events=%s  max_lean=%.2f  final_y=%.1f boost=%.0f" % [station, mode, events, max_lean, car.global_position.y, car.boost])
		return true
	return false
