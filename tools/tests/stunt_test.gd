extends SceneTree
## Basher Park: the stunt controls (THPS style, Oct 8) on the airport level,
## driven by script.
##  1. gas up, hold A and let go: a jump; X: backflip; land: banks 200
##  2. full-charge jump + RB spin: banks a 360
##  3. a jump with a quarter turn of spin: lands fine (sideways is OK)
##  4. Y by the baggage cart rail: eased on, ride it off the end: banks
##  5. full-charge jump, flip + roll + stick spin together: x3
##  6. up the hangar-door quarter pipe: vert air, back down: no crash
var main: Node
var mgr: Node
var car: RCCar
var rig: Node
var f := 0
var step := 0
var t0 := 0
var lines: Array[String] = []
var banked: Array = []
var lost: Array = []
var K := 1.8


func _initialize() -> void:
	main = load("res://scenes/basher/airport.tscn").instantiate()
	root.add_child(main)


func _press(a: String, on := true) -> void:
	car.bot_input[a] = 1.0 if on else 0.0


func _physics_process(_d: float) -> bool:
	f += 1
	if car == null:
		mgr = main.get_node_or_null("StuntManager")
		car = main.get_node_or_null("Car1") as RCCar
		if car:
			car.bot = true
			car.bot_input = {}
			rig = car.get_node("StuntRig")
			rig.combo_banked.connect(func(p, b, m, n): banked.append([p, b, m, n]); lines.append("   f=%d BANKED %d (%d x%d) %s" % [f, p, b, m, n]))
			rig.combo_lost.connect(func(r): lost.append(r); lines.append("   f=%d LOST: %s" % [f, r]))
		return false
	if not bool(mgr.get("running")):
		return false
	if step == 0:
		step = 1
		t0 = f
		_lane()
	var t := f - t0
	if OS.has_environment("DBG") and t % 6 == 0 and step == int(OS.get_environment("DBG")):
		print("  s%d t=%d state %s pos %s vel %s up.y %.2f spd %.1f combo %s" % [step, t, rig.get("state"), car.global_position.snapped(Vector3.ONE * 0.1), car.velocity.snapped(Vector3.ONE * 0.1), car.global_basis.y.y, float(rig.get("speed")), rig.get("combo_names")])
	match step:
		1:
			_press("accelerate", t < 60)
			if t == 40: _press("jump")
			if t == 60: _press("jump", false)
			if t == 64: _press("stunt_flip")
			if t == 66: _press("stunt_flip", false)
			if t == 200:
				lines.append("1. backflip: banked %s, lost %s, score %d" % [banked, lost, int(mgr.get("score"))])
				_next()
		2:
			_press("accelerate", t < 40)
			if t == 10: _press("jump")
			if t == 52: _press("jump", false)
			if t == 54: _press("stunt_spin_right")
			if t == 108: _press("stunt_spin_right", false)
			if t == 230:
				lines.append("2. spin: banked %s, lost %s, score %d" % [banked, lost, int(mgr.get("score"))])
				_next()
		3:
			_press("accelerate", t < 40)
			if t == 10: _press("jump")
			if t == 30: _press("jump", false)
			if t == 32: _press("steer_left")
			if t == 46: _press("steer_left", false)
			if t == 180:
				lines.append("3. quarter turn: banked %s, lost %s (crashed %s), state %s" % [banked, lost, lost.size() > 0, rig.get("state")])
				_next()
				car.warp_to(Transform3D(Basis.IDENTITY, Vector3(-76 * K, 0.6, 50)))
				rig.set("speed", 20.0)
		4:
			_press("accelerate", t < 30)
			if t == 44: _press("stunt_lock")
			if t == 46:
				_press("stunt_lock", false)
			if t == 70:
				lines.append("   on rail: %s" % rig.call("on_rail"))
			if t == 260:
				lines.append("4. baggage rail: banked %s, lost %s, score %d" % [banked, lost, int(mgr.get("score"))])
				_next()
				_lane()
		5:
			_press("accelerate", t < 50)
			if t == 10: _press("jump")
			if t == 60: _press("jump", false)
			if t == 62:
				_press("stunt_flip")
				_press("stunt_roll")
			if t == 64:
				_press("stunt_flip", false)
				_press("stunt_roll", false)
			if t == 66: _press("stunt_spin_left")
			if t == 112: _press("stunt_spin_left", false)
			if t == 260:
				lines.append("5. flip+roll+spin: banked %s, lost %s, score %d" % [banked, lost, int(mgr.get("score"))])
				_next()
				car.warp_to(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-170, 0.6, 0)))
				rig.set("speed", 30.0)
		6:
			_press("accelerate", t < 40)
			if t == 300:
				lines.append("6. quarter pipe: banked %s, lost %s, state %s, heading %s" % [banked, lost, rig.get("state"), (-car.global_basis.z).snapped(Vector3.ONE * 0.1)])
				for l in lines:
					print(l)
				return true
	if f > 5000:
		for l in lines:
			print(l)
		print("TIMEOUT at step %d" % step)
		return true
	return false


## The taxiway, heading east, clear of everything.
func _lane() -> void:
	car.warp_to(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-10 * K, 0.6, 6 * K)))
	rig.set("speed", 26.0)


func _next() -> void:
	if step == 1 or step == 2:
		_lane()
	step += 1
	t0 = f
	banked.clear()
	lost.clear()
	car.bot_input = {}
