extends SceneTree
## Drop the car at a distance along a track's main road and autopilot it,
## tracing where it goes. Time trial (no bots).
## Args: <distance> [seconds] [start_speed] [every_n_frames]
## Env TRACK (default hubbard_park).
var main: Node
var car: RCCar
var route: Path3D
var f := 0
var start_d := 0.0
var frames := 600
var start_speed := 30.0
var every := 10
var warped := false

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	start_d = float(a[0])
	if a.size() > 1: frames = int(float(a[1]) * 60)
	if a.size() > 2: start_speed = float(a[2])
	if a.size() > 3: every = int(a[3])
	RaceSetup.mode = "time_trial"
	var track := OS.get_environment("TRACK") if OS.get_environment("TRACK") != "" else "hubbard_park"
	main = load("res://scenes/tracks/%s.tscn" % track).instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	route = main.get_node("Roads/" + (OS.get_environment("ROUTE") if OS.get_environment("ROUTE") != "" else "MainRoad"))
	car.respawned.connect(func(): if warped: print("   RESPAWN f=%d" % f))

func _road_d() -> float:
	return route.curve.get_closest_offset(route.to_local(car.global_position))

func _physics_process(_d: float) -> bool:
	f += 1
	if f == 200:
		var c := route.curve
		var p := route.to_global(c.sample_baked(start_d, true))
		var q := route.to_global(c.sample_baked(start_d + 1.0, true))
		var xf := Transform3D(Basis.looking_at(q - p, Vector3.UP), p + Vector3.UP * 0.6)
		car.warp_to(xf)
		car.speed = start_speed
		car.velocity = (q - p).normalized() * start_speed
		warped = true
		if OS.get_environment("LAP") != "":
			main.get_node("RaceManager").set("lap", int(OS.get_environment("LAP")))
	if not warped:
		return false
	Input.action_press("accelerate")
	var c := route.curve
	var off := _road_d()
	var look := maxf(14.0, car.velocity.length() * 0.45)
	var target := route.to_global(c.sample_baked(minf(off + look, c.get_baked_length())))
	var fwd := -car.global_basis.z
	var to := target - car.global_position
	var up := car.global_basis.y
	to -= up * to.dot(up)
	var ang := fwd.signed_angle_to(to.normalized(), up)
	var s := clampf(ang * 2.5, -1.0, 1.0)
	Input.action_release("steer_left"); Input.action_release("steer_right")
	if car.cannon_left <= 0.0:
		if s > 0.05: Input.action_press("steer_left", s)
		elif s < -0.05: Input.action_press("steer_right", -s)
	if car.speed < 3.0 and f > 260 and f % 30 == 0:
		for i in car.get_slide_collision_count():
			var col := car.get_slide_collision(i)
			var o := col.get_collider() as Node
			print("   touching ", o.get_path() if o else "?", " n=", col.get_normal().snapped(Vector3.ONE * 0.01))
		print("   state spin=", car.is_spinning(), " grind=", car.is_grinding, " wall=", car.wall_ride_left, " hover=", car.is_hovering, " ctrl=", car.controls_enabled, " up=", car.global_basis.y.snapped(Vector3.ONE * 0.01), " fwd=", (-car.global_basis.z).snapped(Vector3.ONE * 0.01), " surge=", car.get("_surge_left"), " slip=", car.get("_slip_left"))
	if (f - 200) % every == 0:
		var rp := route.to_global(c.sample_baked(off))
		print("  f=%d d=%.0f pos=%s spd=%.1f vel=%s floor=%s off_road=%.1f dy=%.1f cannon=%.1f launch=%.2f snap=%.2f" % [f, off, car.global_position.snapped(Vector3.ONE * 0.1), car.speed, car.velocity.snapped(Vector3.ONE * 0.1), car.is_on_floor(), Vector2(rp.x - car.global_position.x, rp.z - car.global_position.z).length(), car.global_position.y - rp.y, car.cannon_left, car.get("_launch_left"), car.floor_snap_length])
	return f > 200 + frames
