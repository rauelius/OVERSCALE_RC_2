extends SceneTree
## Weapons on the track: you fire at a parked target car ahead on the start
## straight. Checks dart, balloon (direct hit and puddle), and shield.
var main: Node
var car: RCCar
var target: RCCar
var f := 0
var log_lines: Array = []
var step := 0
var t0 := 0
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
func place(dist: float, lateral := 0.0) -> void:
	car.warp_to(road_xf(30.0))
	car.freeze()
	target.warp_to(road_xf(30.0 - dist, lateral))
	target.freeze()
	target.controls_enabled = true
func fire(it: String) -> void:
	car.controls_enabled = true
	car.set_item(it)
	Input.action_press("use_item")
func _physics_process(_d: float) -> bool:
	f += 1
	var rm: Node = main.get_node("RaceManager")
	if f == 230:   # after the countdown
		target.hit_taken.connect(func(): log_lines.append("  target HIT at f=%d (step %d)" % [f, step]))
		target.shield_changed.connect(func(up): log_lines.append("  target shield %s at f=%d" % [up, f]))
		place(25.0)
		step = 1
		fire("dart")
	if f == 232: Input.action_release("use_item")
	if f == 231 or f == 236 or f == 241 or f == 246:
		var darts := main.find_children("*", "", true, false).filter(func(n): return n is FoamDart)
		for d in darts:
			log_lines.append("  dart at %s dist to target %.1f" % [(d as Node3D).global_position.round(), (d as Node3D).global_position.distance_to(target.global_position)])
		if darts.is_empty(): log_lines.append("  (no dart alive at f=%d)" % f)
	if f == 330:
		step = 2
		place(16.0)
		fire("balloon")
	if f == 332: Input.action_release("use_item")
	if f == 430:
		step = 3
		place(40.0, 0.0)
		fire("balloon")   # lands short of the target -> puddle
		target.controls_enabled = false
	if f == 432: Input.action_release("use_item")
	if f == 500:
		var puddles := main.find_children("*", "", true, false).filter(func(n): return n is Puddle)
		log_lines.append("  puddles: %d at %s" % [puddles.size(), puddles.map(func(p): return (p as Node3D).global_position.round())])
		# drive the car through the puddle
		car.controls_enabled = true
		Input.action_press("accelerate")
	if f > 500 and f < 600 and f % 10 == 0:
		var pz := main.find_children("*", "", true, false).filter(func(n): return n is Puddle)
		if pz.size() > 0:
			var pd: Node3D = pz[0]
			log_lines.append("   f=%d car %s spd=%.1f puddle %s up=%s dist=%.1f" % [f, car.global_position.snapped(Vector3.ONE*0.1), car.speed, pd.global_position.snapped(Vector3.ONE*0.1), pd.global_basis.y.snapped(Vector3.ONE*0.01), car.global_position.distance_to(pd.global_position)])
	if f == 600 - 1:
		Input.action_release("accelerate")
		log_lines.append("  you slipped: %s (slip left %.2f)" % [car.get("_slip_left") > 0.0 or car.get("_slip_seen"), car.get("_slip_left")])
	if f == 620:
		step = 4
		place(25.0)
		target.raise_shield()
		fire("dart")
	if f == 622: Input.action_release("use_item")
	if f == 700:
		log_lines.append("  target shield after dart: %.1f s left, spinning=%s" % [target.shield_left, target.is_spinning()])
		for l in log_lines: print(l)
		return true
	return false
