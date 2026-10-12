extends SceneTree
## (ba probe) Grind a rail end to end. Env SCENE, RAIL (the rail's node
## name), AT (world x,y,z the car starts at), DIR (heading x,z), SPEED
## (default 22), LOCK_AT (frame to press Y, default 20), BALANCE (1: steer
## against the lean like a player; 0: hands off), CHAIN (1: hold Y after,
## to catch the next rail). Prints the catch, the rails ridden, the highest
## point, whether it bailed, and where the car ended up 2 s after.
var main: Node
var car: RCCar
var f := 0
var t := 0
var started := false
var at := Vector3.ZERO
var dir := Vector3.FORWARD
var spd := 22.0
var lock_at := 20
var rails: Array = []
var max_y := -INF
var bailed := false
var left_rail_t := -1
var min_clear := INF
var probe_y := INF
var probe_rect := Rect2()


func _initialize() -> void:
	main = load(OS.get_environment("SCENE")).instantiate()
	root.add_child(main)
	var a := OS.get_environment("AT").split(",")
	at = Vector3(float(a[0]), float(a[1]), float(a[2]))
	var d := OS.get_environment("DIR").split(",")
	dir = Vector3(float(d[0]), 0, float(d[1])).normalized()
	spd = float(OS.get_environment("SPEED")) if OS.has_environment("SPEED") else 22.0
	lock_at = int(OS.get_environment("LOCK_AT")) if OS.has_environment("LOCK_AT") else 20
	# CLEAR "x0,z0,x1,z1,y": report the car's lowest height over that rect
	# while grinding (y = the top of what's under it, e.g. a fuselage).
	if OS.has_environment("CLEAR"):
		var c := OS.get_environment("CLEAR").split(",")
		probe_rect = Rect2(float(c[0]), float(c[1]), float(c[2]) - float(c[0]), float(c[3]) - float(c[1])).abs()
		probe_y = float(c[4])


func _physics_process(_d: float) -> bool:
	f += 1
	if car == null:
		car = main.get_node_or_null("Car1") as RCCar
		return false
	var mgr := main.get_node_or_null("StuntManager")
	if f < 60 or (mgr != null and not bool(mgr.get("running"))):
		return false
	if not started:
		started = true
		car.bot = true
		car.warp_to(Transform3D(Basis.looking_at(dir, Vector3.UP), at))
		car.bot_input = {"accelerate": 1.0}
		car.bailed.connect(func(): bailed = true)
		return false
	t += 1
	if t <= 3:
		car.velocity = dir * spd
		car.speed = spd
	var inp := {"accelerate": 1.0}
	if t >= lock_at and t < lock_at + 3:
		inp["stunt_lock"] = 1.0
	if OS.get_environment("CHAIN") == "1" and t > lock_at + 3 and not car.is_grinding and left_rail_t > 0 and t - left_rail_t > 22 and t - left_rail_t < 26:
		inp["stunt_lock"] = 1.0
	if car.is_grinding:
		var r := car._grind_rail
		var nm := String(r.name) if r else "?"
		if rails.is_empty() or rails[-1][0] != nm:
			rails.append([nm, t, 0])
		rails[-1][2] = t
		if OS.get_environment("BALANCE") != "0":
			var b := car.grind_balance + car._balance_velocity * 0.25
			# (the car's steer axis is left minus right: left leans it further)
			if b > 0.02:
				inp["steer_right"] = clampf(b * 3.0, 0.0, 1.0)
			elif b < -0.02:
				inp["steer_left"] = clampf(-b * 3.0, 0.0, 1.0)
		if probe_rect.has_area() and probe_rect.has_point(Vector2(car.global_position.x, car.global_position.z)):
			min_clear = minf(min_clear, car.global_position.y - probe_y)
	elif not rails.is_empty() and left_rail_t < 0:
		left_rail_t = t
	car.bot_input = inp
	max_y = maxf(max_y, car.global_position.y)
	if t % 60 == 0:
		print("  t=%d pos %s grinding %s (%s) speed %.1f balance %.2f" % [t, car.global_position.snapped(Vector3.ONE * 0.1), car.is_grinding, String(car._grind_rail.name) if car._grind_rail else "-", car.speed, car.grind_balance])
	if (left_rail_t > 0 and t - left_rail_t > 120) or t > 60 * 30:
		var s := ""
		for r: Array in rails:
			s += "%s (frames %d-%d, %.1f s) " % [r[0], r[1], r[2], (r[2] - r[1]) / 60.0]
		print("RAIL TEST: rails %s; highest y %.1f; bailed %s; ended at %s on floor %s" % [s, max_y, bailed, car.global_position.snapped(Vector3.ONE * 0.1), car.is_on_floor()])
		if probe_rect.has_area():
			print("RAIL TEST: lowest car height over the probe rect while grinding: %.2f above y %.2f" % [min_clear, probe_y])
		quit()
	return false
