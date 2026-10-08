extends SceneTree
## Basher Park: the stunt controls on the airport level, driven by script.
##  1. preload jump + backflip on the runway: lands clean, banks 200
##  2. preload jump + right 360: banks 200 (spin 100 + 100)
##  3. plain jump + flip (not enough air): crash, combo lost
##  4. lock the baggage cart rail, ride it off the end, land: banks
##  5. backflip + spin + roll in one jump (three identities): x3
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
		car.speed = 26.0
		car.velocity = Vector3(0, 0, -26)
	var t := f - t0
	if OS.has_environment("DBG") and t % 8 == 0 and step <= int(OS.get_environment("DBG")):
		print("  s%d t=%d pos %s vel %s floor %s air %s combo %s up.y %.2f spd %.1f" % [step, t, car.global_position.snapped(Vector3.ONE * 0.1), car.velocity.snapped(Vector3.ONE * 0.1), car.is_on_floor(), rig.get("_air"), rig.get("combo_names"), car.global_basis.y.y, car.speed])
	match step:
		1:
			# Roll a bit, hold down (preload), jump, backflip.
			if t == 30: _press("pitch_up")
			if t == 70:
				_press("pitch_up", false)
				_press("jump")
			if t == 72: _press("jump", false)
			if t == 76: _press("stunt_flip")
			if t == 78: _press("stunt_flip", false)
			if t == 200:
				lines.append("1. backflip: banked %s, lost %s, score %d" % [banked, lost, int(mgr.get("score"))])
				_next()
		2:
			if t == 10: _press("pitch_up")
			if t == 50:
				_press("pitch_up", false)
				_press("jump")
			if t == 52: _press("jump", false)
			if t == 56: _press("stunt_spin_right")
			if t == 116: _press("stunt_spin_right", false)
			if t == 220:
				lines.append("2. right 360: banked %s, lost %s, score %d" % [banked, lost, int(mgr.get("score"))])
				_next()
		3:
			if t == 40: _press("jump")
			if t == 42: _press("jump", false)
			if t == 46: _press("stunt_flip")
			if t == 48: _press("stunt_flip", false)
			if t == 200:
				lines.append("3. short flip: banked %s, lost %s (crashed %s)" % [banked, lost, lost.size() > 0])
				_next()
				car.warp_to(Transform3D(Basis.IDENTITY, Vector3(-76, 2.6, 24)))
				car.speed = 16.0
				car.velocity = Vector3(0, 0, -16)
		4:
			if t == 20: _press("stunt_lock")
			if t == 22:
				_press("stunt_lock", false)
				lines.append("   on rail: %s" % rig.call("on_rail"))
			if t == 260:
				lines.append("4. baggage rail: banked %s, lost %s, score %d" % [banked, lost, int(mgr.get("score"))])
				_next()
				_lane()
		5:
			if t == 10: _press("pitch_up")
			if t == 50:
				_press("pitch_up", false)
				_press("jump")
			if t == 52: _press("jump", false)
			if t == 55:
				_press("stunt_flip")
				_press("stunt_roll")
				_press("stunt_spin_left")
			if t == 57:
				_press("stunt_flip", false)
				_press("stunt_roll", false)
			if t == 115: _press("stunt_spin_left", false)
			if t == 240:
				lines.append("5. flip+roll+spin: banked %s, lost %s, score %d" % [banked, lost, int(mgr.get("score"))])
				_next()
				car.warp_to(Transform3D(Basis.IDENTITY, Vector3(-44, 0.6, 33)))
				car.speed = 15.0
				car.velocity = Vector3(0, 0, -15)
		6:
			# Up the U-pipe's north wall, hold the lip, drop back in.
			if t > 10 and t < 60 and not rig.call("on_lip") and car.global_position.y > 2.6:
				_press("stunt_lock")
			else:
				_press("stunt_lock", false)
			if t == 60:
				lines.append("   on lip: %s at %s" % [rig.call("on_lip"), car.global_position.snapped(Vector3.ONE * 0.1)])
			if t == 120: _press("jump")
			if t == 122: _press("jump", false)
			if t == 260:
				lines.append("6. lip hold: banked %s, lost %s, score %d" % [banked, lost, int(mgr.get("score"))])
				for l in lines:
					print(l)
				return true
	if f > 4000:
		for l in lines:
			print(l)
		print("TIMEOUT at step %d" % step)
		return true
	return false


## The taxiway, heading east, clear of everything.
func _lane() -> void:
	car.warp_to(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-10, 0.6, 6)))
	car.speed = 26.0
	car.velocity = Vector3(26, 0, 0)


func _next() -> void:
	if step == 1 or step == 2:
		_lane()
	step += 1
	t0 = f
	banked.clear()
	lost.clear()
	car.bot_input = {}
