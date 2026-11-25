extends SceneTree
## (Nov 25, Rauel) Rob-E's hovers, Basher Park's LB slams and RB rolls, and
## the hover limited by the boost meter.
##   robe:    1.75 s in front of the user, then (picked then) the victim:
##            1.75 s in front of them still holding it, then it's the user's;
##            again, but the victim uses the item meanwhile: 3 honeycombs
##   hover:   (Basher Park) a full meter hovers ~3.3 s, then it ends
##   bounce:  LB tapped in the air: levels out, SLAM BOUNCE, straight back up
##   drift:   LB held: SLAM DRIFT, drifting; let go: banked
##   level:   half a flip, then a slam: upright, not sloppy
##   roll:    RB + stick rolls; LB alone doesn't
## Run: godot --headless --fixed-fps 60 -s res://tools/tests/nov25_fixes_test.gd
var fails := 0
var t := 0
var step := "robe"
var main: Node
var a: RCCar
var b: RCCar
var rob: RobE
var mgr: StuntManager
var car: RCCar
var rig: StuntRig
var s0 := 0
var log := {}


func ok(c: bool, what: String) -> void:
	print(("ok   " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	main = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(main)


func _release_all() -> void:
	for x in ["jump", "stunt_slam", "stunt_spin_right", "stunt_spin_left", "steer_left", "steer_right", "pitch_down", "drift", "accelerate"]:
		Input.action_release(x)


func _physics_process(_d: float) -> bool:
	t += 1
	if t > 60 * 120:
		ok(false, "timed out in %s" % step)
		return _end()
	match step:
		"robe": return _robe()
		"robe2": return _robe2()
		"basher": return _basher()
	return false


# --- Rob-E ---------------------------------------------------------------
func _robe() -> bool:
	if t == 30:
		a = main.get_node("Car")
		a.warp_to(Transform3D(Basis.IDENTITY, Vector3(-100, 0.5, 120)))
		b = load("res://scenes/car.tscn").instantiate()
		b.bot = true
		main.add_child(b)
		b.warp_to(Transform3D(Basis.IDENTITY, Vector3(-100, 0.5, 70)))
	if t == 60:
		b.set_item("dart")
		b.item_roll_left = 0.0
		rob = RobE.new()
		main.add_child(rob)
		rob.launch(a)
		s0 = t
	if t > 60 and is_instance_valid(rob):
		var dt := (t - s0) / 60.0
		if dt > 0.5 and dt < 1.6:
			log["front_a"] = log.get("front_a", true) and rob.phase == 0 and rob.global_position.distance_to(a.global_position + -a.global_basis.z * (a.model_length * 1.2 + 0.6)) < 2.5
		if rob.phase == 1 and not log.has("left_at"):
			log["left_at"] = dt
			log["picked"] = rob.target == b
		if rob.phase == 2 and not log.has("tease_at"):
			log["tease_at"] = dt
		if log.has("tease_at") and dt < float(log.tease_at) + 1.6:
			log["kept"] = b.item == "dart" and a.item == ""
	if t > 60 and (not is_instance_valid(rob) or rob._leaving) and not log.has("done"):
		log["done"] = (t - s0) / 60.0
		ok(absf(float(log.get("left_at", 0.0)) - 1.75) < 0.1, "Rob-E hovered %.2f s in front of the user" % float(log.get("left_at", 0.0)))
		ok(log.get("front_a", false), "...ahead of the user's nose")
		ok(log.get("picked", false), "picked the victim after that")
		ok(log.has("tease_at") and log.get("kept", false), "hovered in front of the victim, item still theirs for 1.75 s")
		ok(float(log.done) - float(log.get("tease_at", 0.0)) > 1.7, "grabbed %.2f s after reaching the victim" % (float(log.done) - float(log.get("tease_at", 0.0))))
		ok(a.item == "dart" and b.item == "", "the item is the user's now (%s / %s)" % [a.item, b.item])
		# Again: the victim uses it in time.
		a.set_item("")
		b.set_item("dart")
		b.item_roll_left = 0.0
		b.combs = 5
		a.combs = 0
		rob = RobE.new()
		main.add_child(rob)
		rob.launch(a)
		s0 = t
		log = {}
		step = "robe2"
	return false


func _robe2() -> bool:
	if is_instance_valid(rob) and rob.phase == 2 and b.item != "":
		b.set_item("")   # (fired it)
	if not is_instance_valid(rob) or rob._leaving:
		ok(a.combs == 3 and b.combs == 2, "used in time: Rob-E took 3 honeycombs instead (user %d, victim %d)" % [a.combs, b.combs])
		main.queue_free()
		main = load("res://scenes/basher/airport.tscn").instantiate()
		root.add_child(main)
		step = "basher"
		s0 = t
		log = {}
	return false


# --- Basher Park ---------------------------------------------------------
var sub := "wait"
var sub_t := 0
var seen := []


func _basher() -> bool:
	if mgr == null:
		var found := main.find_children("*", "StuntManager", true, false)
		if found.is_empty():
			return false
		mgr = found[0]
		rig = mgr.rig
		rig.trick_done.connect(func(label, _p): seen.append(label))
		rig.combo_lost.connect(func(r): seen.append("LOST " + r))
		rig.combo_banked.connect(func(_a, _b, _c, _n): seen.append("BANKED"))
		return false
	car = mgr.car
	sub_t += 1
	match sub:
		"wait":
			if sub_t > 60 * 6:
				_next("hover")
		"hover":
			if sub_t == 60:
				car._set_boost(100.0)
				Input.action_press("jump")
			if sub_t == 63: Input.action_release("jump")
			if sub_t == 80: Input.action_press("jump")
			if sub_t > 80 and car.is_hovering:
				log["hover_t"] = (sub_t - 80) / 60.0
			elif log.has("hover_t") and not log.has("end_boost"):
				log["end_boost"] = car.boost
			if sub_t > 80 + 60 * 10 or (sub_t > 100 and car.is_on_floor()):
				var ht := float(log.get("hover_t", 0.0))
				ok(ht > 2.8 and ht < 4.2, "Basher Park: a full meter hovers %.2f s, then it ends" % ht)
				ok(not car.is_hovering and float(log.get("end_boost", 99.0)) < 1.0, "the hover ended with the meter empty (%.1f)" % float(log.get("end_boost", 99.0)))
				_next("bounce")
		"bounce":
			if sub_t == 30:
				car._set_boost(0.0)
				Input.action_press("jump")
			if sub_t == 34: Input.action_release("jump")
			if sub_t == 50:
				Input.action_press("pitch_down")
			if sub_t == 62:
				Input.action_release("pitch_down")
				Input.action_press("stunt_slam")
			if sub_t == 66: Input.action_release("stunt_slam")
			if sub_t > 66 and car.is_on_floor() and not log.has("landed"):
				log["landed"] = true
			if log.has("landed") and not log.has("upright") and rig._slam == 0:
				log["upright"] = car.global_basis.y.dot(Vector3.UP)
			if log.has("landed") and car.velocity.y > 3.0 and not log.has("up"):
				log["up"] = true
				log["combo_then"] = rig.in_combo()
			if sub_t == 140:
				ok(seen.has("SLAM BOUNCE"), "LB tapped: SLAM BOUNCE (%s)" % [seen])
				ok(float(log.get("upright", 0.0)) > 0.9, "levelled out mid-flip: landed upright (%.2f)" % float(log.get("upright", 0.0)))
				ok(not seen.has("LOST SLOPPY LANDING") and log.get("combo_then", false), "no sloppy landing; the combo goes on (%s)" % [seen])
				ok(log.get("up", false), "bounced straight back up")
				_next("drift")
		"drift":
			if sub_t == 120:
				Input.action_press("accelerate")
			if sub_t == 220:
				Input.action_press("jump")
			if sub_t == 224: Input.action_release("jump")
			if sub_t == 240:
				Input.action_press("stunt_slam")
				Input.action_press("drift")   # (LB is the drift button too)
				Input.action_press("steer_left")
			if sub_t > 240 and car.is_on_floor() and not log.has("landed"):
				log["landed"] = sub_t
			if log.has("landed") and sub_t == int(log.landed) + 25:
				log["drifting"] = car.is_drifting
				log["dir"] = car._drift_direction
				Input.action_release("stunt_slam")
				Input.action_release("drift")
			if log.has("landed") and sub_t == int(log.landed) + 80:
				ok(seen.has("SLAM DRIFT"), "LB held: SLAM DRIFT")
				ok(log.get("drifting", false) and float(log.get("dir", 0.0)) > 0.0, "drifting the stick's way after the slam")
				ok(not car.is_drifting and not rig.in_combo(), "let go: drift over, combo banked")
				_next("roll")
		"roll":
			if sub_t == 30:
				Input.action_press("jump")
			if sub_t == 34: Input.action_release("jump")
			if sub_t == 40:
				Input.action_press("stunt_spin_left")
				log["b0"] = car.global_basis
			if sub_t == 52:
				log["lb_roll"] = absf(car.global_basis.x.dot(Vector3.UP) - (log.b0 as Basis).x.dot(Vector3.UP))
				Input.action_release("stunt_spin_left")
				Input.action_press("stunt_spin_right")
				Input.action_press("steer_right")
				log["b1"] = car.global_basis
			if sub_t == 64:
				log["rb_roll"] = absf(car.global_basis.x.dot(Vector3.UP) - (log.b1 as Basis).x.dot(Vector3.UP))
				_release_all()
				ok(float(log.lb_roll) < 0.05, "LB alone doesn't roll (%.3f)" % float(log.lb_roll))
				ok(float(log.rb_roll) > 0.3, "RB + stick rolls (%.3f)" % float(log.rb_roll))
				return _end()
	return false


func _next(s: String) -> void:
	_release_all()
	sub = s
	sub_t = 0
	log = {}
	seen = []
	if car:
		car.warp_to(Transform3D(Basis.IDENTITY, car.global_position + Vector3.UP * 0.5))
		car.velocity = Vector3.ZERO
		car.speed = 0.0


func _end() -> bool:
	_release_all()
	print("NOV25 FIXES TEST: ", "ok" if fails == 0 else "%d FAILED" % fails)
	quit(0 if fails == 0 else 1)
	return true
