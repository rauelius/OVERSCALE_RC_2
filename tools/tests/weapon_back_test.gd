extends SceneTree
## Firing backward (hold aim_back while using an item), on the start straight:
##  1. dart backward at a car 25 behind -> hit
##  2. balloon dropped behind -> puddle right behind us, we don't slip,
##     the car behind drives into it and slips
##  3. magnet backward at a car 15 behind -> repelled (slowed, shoved)
##  4. magnet backward with no one behind -> keep the item
var main: Node
var car: RCCar
var target: RCCar
var f := 0
var lines := []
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
func fire(it: String) -> void:
	car.controls_enabled = true
	car.set_item(it)
	Input.action_press("aim_back")
	Input.action_press("use_item")
func release() -> void:
	Input.action_release("use_item")
	Input.action_release("aim_back")
func _physics_process(_d: float) -> bool:
	f += 1
	if f == 230:
		target.hit_taken.connect(func(): lines.append("  target hit/repelled at f=%d" % f))
		car.warp_to(road_xf(30.0)); car.freeze()
		target.warp_to(road_xf(55.0)); target.freeze(); target.controls_enabled = true
		fire("dart")
	if f == 232: release()
	if f == 300:
		lines.append("1. dart backward: (see hit line above)")
		car.warp_to(road_xf(30.0)); car.freeze()
		target.warp_to(road_xf(60.0)); target.freeze()
		fire("balloon")
	if f == 302: release()
	if f == 360:
		var pz := main.find_children("*", "", true, false).filter(func(n): return n is Puddle)
		for p in pz:
			var rel: Vector3 = (p as Node3D).global_position - car.global_position
			lines.append("2. puddle %.1f behind us (%.1f to the side); we slipped: %s" % [rel.dot(car.global_basis.z), rel.dot(car.global_basis.x), car.get("_slip_seen")])
		target.bot_input = {"accelerate": 0.6}
	if f == 480:
		lines.append("   car behind drove through it, slipped: %s" % target.get("_slip_seen"))
		target.bot_input = {}
		car.warp_to(road_xf(30.0)); car.freeze()
		target.warp_to(road_xf(45.0)); target.freeze()
		target.speed = 25.0
		fire("magnet")
	if f == 482:
		release()
		lines.append("3. magnet backward: target speed now %.1f, item left '%s'" % [target.speed, car.item])
	if f == 520:
		car.warp_to(road_xf(30.0)); car.freeze()
		target.warp_to(road_xf(0.0)); target.freeze()   # ahead, not behind
		fire("magnet")
	if f == 522:
		release()
		lines.append("4. magnet backward, no one behind: kept '%s'" % car.item)
		for l in lines: print(l)
		return true
	return false
