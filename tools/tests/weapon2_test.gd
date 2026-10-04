extends SceneTree
## Weapons round 2 on the start straight:
##  1. Magnet: target parked 45 ahead, you lock on, get towed, slingshot,
##     steal boost.
##  2. Magnet with no one ahead: keeps the item.
##  3. Battery Surge: top speed > boost speed, full meter, zaps a car you
##     touch, ignores a dart.
var main: Node
var car: RCCar
var target: RCCar
var f := 0
var step := 0
var top := 0.0
var lines: Array = []
var hit_frame := -1


func _initialize() -> void:
	RaceSetup.mode = "time_trial"
	main = load("res://scenes/tracks/backyard_canyon.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	target = load("res://scenes/car.tscn").instantiate()
	target.use_garage = false
	target.bot = true
	main.add_child(target)


func road_xf(back: float, lateral := 0.0) -> Transform3D:
	var route: Path3D = main.get_node("Roads/MainRoad")
	var cp: Node3D = main.get_node("Race/Checkpoints/Checkpoint1")
	var d := route.curve.get_closest_offset(route.to_local(cp.global_position)) - back
	var p := route.to_global(route.curve.sample_baked(d))
	var q := route.to_global(route.curve.sample_baked(d + 1.0))
	var fwd := (q - p).normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	var up := right.cross(fwd).normalized()
	return Transform3D(Basis(right, up, -fwd), p + right * lateral + up * 0.6)


func _physics_process(_d: float) -> bool:
	f += 1
	if f == 230:
		target.hit_taken.connect(func(): hit_frame = f)
		# 1. Magnet
		car.warp_to(road_xf(120.0))
		target.warp_to(road_xf(75.0, 3.0))
		car.controls_enabled = true
		target.controls_enabled = true
		target.bot_input = {"accelerate": 0.5}
		target._set_boost(80.0)
		car._set_boost(0.0)
		car.set_item("magnet")
		lines.append("magnet target found: %s" % (Weapons.magnet_target(car) != null))
		Input.action_press("use_item")
		step = 1
	if f == 232:
		Input.action_release("use_item")
		lines.append("towing: %s item now '%s'" % [car.is_towing(), car.item])
	if step == 1 and f > 232:
		top = maxf(top, car.speed)
		if not car.is_towing():
			lines.append("tow ended at f=%d (%.2f s) gap %.1f, top speed %.1f, speed now %.1f, my boost %.0f, target boost %.0f, turbo %s" % [
				f, (f - 232) / 60.0, car.global_position.distance_to(target.global_position), top, car.speed, car.boost, target.boost, car.is_turbo()])
			step = 2
			car.freeze()
			target.freeze()
	if step == 2 and f == 520:
		# 2. Magnet, no one ahead (target behind us)
		car.warp_to(road_xf(40.0))
		target.warp_to(road_xf(70.0))
		target.freeze()
		car.controls_enabled = true
		car.set_item("magnet")
		Input.action_press("use_item")
	if step == 2 and f == 522:
		Input.action_release("use_item")
		lines.append("magnet with no one ahead: kept item '%s', towing %s" % [car.item, car.is_towing()])
		# 3. Surge
		hit_frame = -1
		car.warp_to(road_xf(120.0, 0.0))
		target.warp_to(road_xf(80.0, 0.0))
		target.freeze()
		target.controls_enabled = true
		target.bot_input = {}
		car.controls_enabled = true
		car._set_boost(10.0)
		car.set_item("surge")
		top = 0.0
		step = 3
	if step == 3 and f == 524:
		Input.action_press("use_item")
		Input.action_press("accelerate")
	if step == 3 and f == 526:
		Input.action_release("use_item")
		lines.append("surging %s, boost %.0f" % [car.is_surging(), car.boost])
	if step == 3 and f > 526:
		top = maxf(top, car.speed)
		if f == 560:
			# Something fires a dart at us mid-surge.
			lines.append("hit during surge counted: %s, spinning %s" % [car.take_hit(), car.is_spinning()])
		if not car.is_surging():
			lines.append("surge ended after %.2f s: top speed %.1f (boost speed %.0f), target zapped: %s (f=%d)" % [
				(f - 524) / 60.0, top, car.boost_speed, hit_frame > 0, hit_frame])
			Input.action_release("accelerate")
			for l in lines:
				print(l)
			return true
	if f > 1400:
		for l in lines:
			print(l)
		print("TIMEOUT step %d" % step)
		return true
	return false
