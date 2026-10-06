extends SceneTree
## Drive the main road from START (env) on autopilot and print, every few
## frames, how the car meets the road: on floor, speed, vertical speed,
## floor normal, what it's touching. Env TRACK, START, FRAMES, EVERY.
var main: Node
var car: RCCar
var route: Path3D
var f := 0
var warped := false
var n := 0
var last_spd := 0.0
var last_pos := Vector3.ZERO
var stalls := 0
func _initialize() -> void:
	RaceSetup.mode = "time_trial"
	main = load("res://scenes/tracks/%s.tscn" % OS.get_environment("TRACK")).instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	route = main.get_node("Roads/MainRoad")
func _physics_process(_d: float) -> bool:
	f += 1
	if not car.controls_enabled:
		return false
	var c := route.curve
	if not warped:
		warped = true
		var d0 := float(OS.get_environment("START"))
		var p := route.to_global(c.sample_baked(d0, true))
		var q := route.to_global(c.sample_baked(d0 + 2.0, true))
		var up := Vector3.UP
		car.warp_to(Transform3D(Basis.looking_at((q - p).normalized(), up), p + up * 0.6))
		car.speed = 40.0
		car.velocity = (q - p).normalized() * 40.0
		return false
	n += 1
	Input.action_press("accelerate")
	var off := c.get_closest_offset(route.to_local(car.global_position))
	var tgt := route.to_global(c.sample_baked(fposmod(off + maxf(16.0, car.velocity.length() * 0.45), c.get_baked_length())))
	var to := tgt - car.global_position
	var up2 := car.global_basis.y
	to -= up2 * to.dot(up2)
	var ang := (-car.global_basis.z).signed_angle_to(to.normalized(), up2)
	Input.action_release("steer_left"); Input.action_release("steer_right")
	var s := clampf(ang * 2.5, -1, 1)
	if s > 0.05: Input.action_press("steer_left", s)
	elif s < -0.05: Input.action_press("steer_right", -s)
	var moved := car.global_position.distance_to(last_pos)
	if n > 5 and moved < last_spd / 60.0 * 0.5:
		stalls += 1
		print("STALL n=%d d=%.0f moved %.2f expected %.2f pos %s up %s" % [n, route.curve.get_closest_offset(route.to_local(car.global_position)), moved, last_spd / 60.0, car.global_position.round(), car.global_basis.y.snapped(Vector3.ONE*0.01)])
	last_pos = car.global_position
	var drop := last_spd - car.velocity.length() > 4.0
	last_spd = car.velocity.length()
	if drop:
		var q := route.to_global(c.sample_baked(off))
		var right := (route.to_global(c.sample_baked(off + 1.0)) - q).cross(Vector3.UP).normalized()
		print("DROP n=%d d=%.0f spd %.1f lateral %.2f wall=%s wn=%s pos=%s" % [n, off, car.speed, (car.global_position - q).dot(right), car.is_on_wall(), car.get_wall_normal().snapped(Vector3.ONE * 0.01) if car.is_on_wall() else Vector3.ZERO, car.global_position.snapped(Vector3.ONE * 0.01)])
		for i in car.get_slide_collision_count():
			var k := car.get_slide_collision(i)
			print("     hit %s n=%s at %s" % [(k.get_collider() as Node).get_path(), k.get_normal().snapped(Vector3.ONE * 0.001), k.get_position().snapped(Vector3.ONE * 0.01)])
	if n % int(OS.get_environment("EVERY") if OS.get_environment("EVERY") != "" else "4") == 0:
		var col := ""
		for i in car.get_slide_collision_count():
			var k := car.get_slide_collision(i)
			col += " [%s n=%s]" % [(k.get_collider() as Node).name, k.get_normal().snapped(Vector3.ONE * 0.01)]
		print("n=%d d=%.0f floor=%s spd=%.1f vy=%.2f up=%s held=%.1f spin=%.1f ctl=%s acc=%.1f%s" % [n, off, car.is_on_floor(), car.velocity.length(), car.velocity.dot(car.global_basis.y), car.global_basis.y.snapped(Vector3.ONE * 0.01), car.held_left, car.get("_spin_left"), car.controls_enabled, Input.get_action_strength("accelerate"), col])
	if n > int(OS.get_environment("FRAMES") if OS.get_environment("FRAMES") != "" else "300"):
		print("stalls: ", stalls)
		quit()
	return false
