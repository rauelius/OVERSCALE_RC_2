extends SceneTree
## Basher Park on the racing controls (Oct 8 rework), on the airport level,
## driven by script.
##  1. jump, double jump, pull back on the stick: a backflip, banked
##  2. jump + steer in the air: a spin, banked
##  3. a flip let go half way round: SLOPPY LANDING, combo lost
##  4. jump onto the baggage cart rail (holding Y): grind it, banked
##  5. backflip, then drift straight out of the landing: POWERSLIDE x2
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
		print("  s%d t=%d pos %s vel %s floor %s grind %s pitch %.2f up.y %.2f spd %.1f combo %s" % [step, t, car.global_position.snapped(Vector3.ONE * 0.1), car.velocity.snapped(Vector3.ONE * 0.1), car.is_on_floor(), car.is_grinding, car._trick_pitch, car.global_basis.y.y, car.speed, rig.get("combo_names")])
	_press("accelerate", true)
	match step:
		1:
			if t == 40: _press("jump")
			if t == 43: _press("jump", false)
			if t == 56: _press("jump")
			if t == 59: _press("jump", false)
			# Pull back until the flip's round, then let go (as a player would).
			if t == 60: _press("pitch_up")
			if t > 60 and "BACKFLIP" in rig.get("combo_names"): _press("pitch_up", false)
			if t == 260:
				lines.append("1. backflip: banked %s, lost %s, score %d" % [banked, lost, int(mgr.get("score"))])
				_next()
		2:
			if t == 30: _press("jump")
			if t == 33: _press("jump", false)
			if t == 46: _press("jump")
			if t == 49: _press("jump", false)
			if t == 50: _press("steer_left")
			if t > 50 and ("LEFT 360" in rig.get("combo_names") or car.is_on_floor()): _press("steer_left", false)
			if t == 240:
				lines.append("2. spin: banked %s, lost %s, score %d" % [banked, lost, int(mgr.get("score"))])
				_next()
		3:
			if t == 30: _press("jump")
			if t == 33: _press("jump", false)
			if t == 34: _press("pitch_up")
			if t == 52: _press("pitch_up", false)
			if t == 200:
				lines.append("3. half flip: banked %s, lost %s" % [banked, lost])
				_next()
				car.warp_to(Transform3D(Basis.IDENTITY, Vector3(-76 * K, 0.6, 62)))
		4:
			_press("stunt_lock", t > 10 and t < 120)
			if car.is_grinding:
				# Balance like a player: lean back against the wobble.
				var b := car.grind_balance
				car.bot_input["steer_right"] = clampf(b * 2.5, 0.0, 1.0)
				car.bot_input["steer_left"] = clampf(-b * 2.5, 0.0, 1.0)
			if t == 30: _press("jump")
			if t == 33: _press("jump", false)
			if t == 60:
				lines.append("   grinding: %s" % car.is_grinding)
			if t == 300:
				lines.append("4. baggage rail: banked %s, lost %s, score %d" % [banked, lost, int(mgr.get("score"))])
				_next()
				_lane()
		5:
			if t == 40: _press("jump")
			if t == 43: _press("jump", false)
			if t == 56: _press("jump")
			if t == 59: _press("jump", false)
			if t == 60: _press("pitch_up")
			if t > 60 and "BACKFLIP" in rig.get("combo_names"): _press("pitch_up", false)
			# Drift as soon as the wheels are down.
			if t > 125 and t < 200 and car.is_on_floor():
				_press("drift")
				_press("steer_left", true)
			if t >= 200:
				_press("drift", false)
				_press("steer_left", false)
			if t == 320:
				lines.append("5. flip + powerslide: banked %s, lost %s, score %d" % [banked, lost, int(mgr.get("score"))])
				_next()
				car.warp_to(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-160, 0.6, 0)))
		6:
			# Full speed up the hangar-door quarter pipe and back.
			if t == 330:
				lines.append("6. quarter pipe: banked %s, lost %s, pos %s, heading %s" % [banked, lost, car.global_position.round(), (-car.global_basis.z).snapped(Vector3.ONE * 0.1)])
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


func _next() -> void:
	if step <= 2:
		_lane()
	step += 1
	t0 = f
	banked.clear()
	lost.clear()
	car.bot_input = {}
