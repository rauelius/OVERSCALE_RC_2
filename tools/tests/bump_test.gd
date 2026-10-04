extends SceneTree
## Bumps: drive the Dirt Stadium start straight (four rollers + the big hill)
## and the central straight (six whoops) at a few speeds, and log how much
## air the car gets.
var main: Node
var car: RCCar
var route: Path3D
var f := 0
var phase := -1
var t0 := 0
var air := 0
var hops := 0
var was_air := false
var max_h := 0.0
var lines := []
const RUNS := [[7, 25.0, false], [7, 32.0, false], [7, 48.0, true], [40, 32.0, false], [40, 48.0, true]]
func _initialize() -> void:
	RaceSetup.mode = "time_trial"
	main = load("res://scenes/tracks/dirt_stadium.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	route = main.get_node("Roads/MainRoad")
func ctrl_d(i: int) -> float:
	# distances of the start line / central straight, by checkpoint nodes
	var cps := main.get_node("Race/Checkpoints")
	var cp: Node3D = cps.get_child(0) if i == 7 else cps.get_child(6)
	return route.curve.get_closest_offset(route.to_local(cp.global_position))
func start(p: int) -> void:
	phase = p
	var run: Array = RUNS[p]
	var d := ctrl_d(run[0]) - (0.0 if run[0] == 7 else 50.0)
	var c := route.curve
	var pos := route.to_global(c.sample_baked(d))
	var q := route.to_global(c.sample_baked(d + 2.0))
	car.warp_to(Transform3D(Basis.looking_at((q - pos).normalized(), Vector3.UP), pos + Vector3.UP * 0.6))
	car.speed = run[1]
	car.velocity = (q - pos).normalized() * run[1]
	if run[2]:
		car._set_boost(100.0)
	t0 = f; air = 0; hops = 0; max_h = 0.0; was_air = false
func steer() -> void:
	var c := route.curve
	var off := c.get_closest_offset(route.to_local(car.global_position))
	var target := route.to_global(c.sample_baked(off + 15.0))
	var fwd := -car.global_basis.z
	var to := target - car.global_position
	to.y = 0
	var ang := fwd.signed_angle_to(to.normalized(), Vector3.UP)
	Input.action_release("steer_left"); Input.action_release("steer_right")
	if ang > 0.05: Input.action_press("steer_left", clampf(ang * 2.5, 0, 1))
	elif ang < -0.05: Input.action_press("steer_right", clampf(-ang * 2.5, 0, 1))
func _physics_process(_d: float) -> bool:
	f += 1
	if f == 230: start(0)
	if phase < 0: return false
	var run: Array = RUNS[phase]
	Input.action_press("accelerate")
	if run[2]: Input.action_press("boost")
	else: Input.action_release("boost")
	if not run[2] and car.speed > run[1]: Input.action_release("accelerate")
	steer()
	var airborne := not car.is_on_floor()
	if airborne: air += 1
	if airborne and not was_air: hops += 1
	was_air = airborne
	var c := route.curve
	var road_y := route.to_global(c.sample_baked(c.get_closest_offset(route.to_local(car.global_position)))).y
	max_h = maxf(max_h, car.global_position.y - road_y)
	if f - t0 == 300:
		lines.append("%s at %.0f: %d hops, %.2f s in the air of 5 s, highest %.1f above the road, speed now %.0f" % ["start straight" if run[0] == 7 else "central whoops", run[1], hops, air / 60.0, max_h, car.speed])
		if phase + 1 < RUNS.size():
			start(phase + 1)
		else:
			for l in lines: print(l)
			return true
	return false
