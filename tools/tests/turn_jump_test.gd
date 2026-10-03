extends SceneTree
## Measures turning before / during / after a mid-turn jump.
## Args: <mode>  turn | drift | release (let go of steering at takeoff)
var main: Node
var car: RCCar
var f := 0
var mode := "turn"
var prev_heading := 0.0
var prev_travel := 0.0
var rows := []
var jump_f := 150
var landed_f := -1
func _initialize() -> void:
	mode = OS.get_cmdline_user_args()[0]
	main = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")
func ang(v: Vector3) -> float:
	return atan2(-v.x, -v.z)
func _physics_process(delta: float) -> bool:
	f += 1
	if f == 2: car.warp_to(Transform3D(Basis.IDENTITY, Vector3(-100, 0.5, 70)))
	if f == 4: Input.action_press("accelerate")
	if f == 70:
		Input.action_press("steer_left")
		if mode == "drift": Input.action_press("drift")
	if f == jump_f: Input.action_press("jump")
	if f == jump_f + 2:
		Input.action_release("jump")
		if mode == "release": Input.action_release("steer_left")
	var fwd := -car.global_basis.z
	var h := ang(fwd)
	var v := Vector3(car.velocity.x, 0, car.velocity.z)
	var tr := ang(v) if v.length() > 1.0 else prev_travel
	var heading_rate := wrapf(h - prev_heading, -PI, PI) / delta
	var travel_rate := wrapf(tr - prev_travel, -PI, PI) / delta
	prev_heading = h
	prev_travel = tr
	if landed_f < 0 and f > jump_f + 5 and car.is_on_floor():
		landed_f = f
	var phase := "ground" if f < jump_f else ("AIR" if landed_f < 0 else "landed")
	if f >= jump_f - 20 and f % 5 == 0 and f <= jump_f + 90:
		print("%s f=%d %-6s heading_rate=%5.2f travel_rate=%5.2f slip=%5.1fdeg drift=%s speed=%.1f body_yaw=%.2f" % [mode, f, phase, heading_rate, travel_rate, rad_to_deg(wrapf(h - tr, -PI, PI)), car.is_drifting, v.length(), car.get_node("Body").rotation.y])
	return f > jump_f + 90
