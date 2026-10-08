extends SceneTree
## Weapons round 2 on the start straight:
##  1. Gum Drops: three pop out and trail you; a dart fired from behind is
##     stopped by one; one thrown ahead (holding up) lands on the road and
##     gums up the car parked there; the last one dropped behind (the
##     default) gums up the car that drives into it, and the item's gone.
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
		car.hit_taken.connect(func(): lines.append("  (you were hit at f=%d)" % f))
		# 1. Gum Drops
		car.warp_to(road_xf(120.0))
		target.warp_to(road_xf(160.0))
		car.freeze()
		target.freeze()
		car.controls_enabled = true
		target.controls_enabled = true
		car.set_item("gum")
		Input.action_press("use_item")
		step = 1
	if f == 232:
		Input.action_release("use_item")
	if step == 1 and f == 300:
		var behind := 0
		for d in car.gum_drops:
			if ((d as Node3D).global_position - car.global_position).dot(-car.global_basis.z) < -0.5:
				behind += 1
		lines.append("gum out: %d drops, %d behind the car, item '%s'" % [car.gum_drops.size(), behind, car.item])
		# A dart from the car behind.
		target.warp_to(Transform3D(car.global_basis, car.global_position + car.global_basis.z * 14.0))
		target.freeze()
		target.set_item("dart")
		Weapons.use(target)
		lines.append("dart fired from %s toward car at %s; drops at %s" % [target.global_position.round(), car.global_position.round(), car.gum_drops.map(func(d): return (d as Node3D).global_position.snapped(Vector3.ONE * 0.1))])
	if step == 1 and f == 360:
		lines.append("dart from behind: drops left %d" % car.gum_drops.size())
		# Throw one ahead at a car parked on the road.
		target.warp_to(road_xf(101.0))
		target.freeze()
		hit_frame = -1
		Input.action_press("aim_ahead")
		Input.action_press("use_item")
	if step == 1 and f == 362:
		Input.action_release("use_item")
		Input.action_release("aim_ahead")
	if step == 1 and f == 440:
		lines.append("thrown ahead: target gummed %s (f=%d), drops left %d, on the road %d" % [hit_frame > 0, hit_frame, car.gum_drops.size(), get_nodes_in_group("gum_drops").size()])
		# Drop the last one behind, then the target drives into it.
		Input.action_press("use_item")   # (dropping behind is the default now)
	if step == 1 and f == 442:
		Input.action_release("use_item")
		lines.append("dropped behind: item now '%s'" % car.item)
		target.warp_to(road_xf(145.0))
		hit_frame = -1
		target.controls_enabled = true
		target.bot_input = {"accelerate": 0.6}
	if step == 1 and f == 600:
		lines.append("drove into it: target gummed %s (f=%d), gummed now %s" % [hit_frame > 0, hit_frame, target.is_gummed()])
		target.bot_input = {}
		step = 2
	if step == 2 and f == 610:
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
	if step == 3 and f == 614:
		Input.action_press("use_item")
		Input.action_press("accelerate")
	if step == 3 and f == 616:
		Input.action_release("use_item")
		lines.append("surging %s, boost %.0f, race state %d" % [car.is_surging(), car.boost, int(get_first_node_in_group("race_manager").get("state"))])
	if step == 3 and f > 616:
		top = maxf(top, car.speed)
		if f % 30 == 0:
			lines.append("   f=%d speed %.1f gummed %s spin %s floor %s ctl %s pos %s" % [f, car.speed, car.is_gummed(), car.is_spinning(), car.is_on_floor(), car.controls_enabled, car.global_position.round()])
		if f == 650:
			# Something fires a dart at us mid-surge.
			lines.append("hit during surge counted: %s, spinning %s" % [car.take_hit(), car.is_spinning()])
		if not car.is_surging():
			lines.append("surge ended after %.2f s: top speed %.1f (boost speed %.0f), target zapped: %s (f=%d)" % [
				(f - 614) / 60.0, top, car.boost_speed, hit_frame > 0, hit_frame])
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
