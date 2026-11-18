extends SceneTree
## (Nov 17, Rauel's Phase 3) Air tricks, tap style: each tap of Y in the air
## does one quick trick (the stick picks it); holding doesn't repeat; a tap
## just before take-off counts; each adds boost; landing after tricks gives a
## speed burst; only the visual body moves (the car stays level); landing
## mid-trick is safe; bots tap tricks on the jumps (long chains on the giant
## ones).
## Run: godot --headless -s tools/tests/air_trick_test.gd   (TRACK=falcon_field)
var main: Node
var rm: Node
var car: RCCar
var f := 0
var fails := 0
var step := 0
var t0 := 0
var go_f := -1
var tricks: Array = []
var landings: Array = []
var bot_tricks := 0
var bot_best := 0
var min_up := 1.0
var max_turn := 0.0
var dir0 := Vector3.ZERO
var yaw0 := 0.0

func _initialize() -> void:
	OS.set_environment("INTRO", "0")
	OS.set_environment("NO_REPLAY", "1")
	RaceSetup.mode = "race"
	var track := OS.get_environment("TRACK") if OS.get_environment("TRACK") != "" else "falcon_field"
	main = load("res://scenes/tracks/%s.tscn" % track).instantiate()
	root.add_child(main)
	rm = main.get_node("RaceManager")

func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok: fails += 1

func lift(h: float) -> void:
	car.global_position += Vector3.UP * h
	car.velocity = Vector3.ZERO
	car.speed = 0.0

func _physics_process(_d: float) -> bool:
	f += 1
	if car == null:
		car = rm.get("car")
		return false
	if int(rm.get("state")) != RaceManager.State.RACING:
		return false
	if go_f < 0:
		go_f = f
		check(car.air_tricks, "air tricks on in a race")
		car.air_trick_done.connect(func(n, c, g): tricks.append([n, c, g]))
		car.air_trick_landed.connect(func(n): landings.append(n))
		for c in get_nodes_in_group("cars"):
			if (c as RCCar).bot:
				(c as RCCar).air_trick_done.connect(func(_n, ch, _g): bot_tricks += 1; bot_best = maxi(bot_best, ch))
		return false
	var body: Node3D = car.get_node("Body")
	match step:
		0:
			if f < go_f + 60:
				return false
			# Tapping in a long fall, stick left: tail whips, one per tap.
			lift(140.0)
			car.boost = 0.0
			Input.action_press("steer_left")
			step = 1
			t0 = f
		1:
			min_up = minf(min_up, car.global_basis.y.y)
			max_turn = maxf(max_turn, -body.global_basis.y.dot(Vector3.UP))
			var t := f - t0
			if t % 35 == 4:
				Input.action_press("stunt_lock")
			elif t % 35 == 7:
				Input.action_release("stunt_lock")
			if t == 9:
				check(car.air_trick == "roll_l", "a tap + left: a barrel roll (%s)" % car.air_trick)
				check(car.air_trick_glow > 0.0, "the car glows while it tricks")
			if not car.is_on_floor() and t < 900:
				return false
			Input.action_release("stunt_lock")
			Input.action_release("steer_left")
			check(tricks.size() >= 4, "one trick per tap, several in a long fall (%d)" % tricks.size())
			if tricks.size() >= 2:
				check(str(tricks[0][0]) == "BARREL ROLL" and int(tricks[1][1]) == 2, "named, and the chain counts")
				if tricks.size() >= 3:
					check(str(tricks[2][0]).begins_with("DOUBLE"), "the third in a row is a double (%s)" % tricks[2][0])
				check(float(tricks[1][2]) > float(tricks[0][2]), "more boost further into the chain (%.0f, %.0f)" % [tricks[0][2], tricks[1][2]])
			check(car.boost > 25.0, "boost meter built up (%.0f)" % car.boost)
			check(max_turn > 0.9, "the body went fully upside down mid-roll (%.2f)" % max_turn)
			check(min_up > 0.9, "the car itself stayed level (%.2f)" % min_up)
			step = 2
			t0 = f
		2:
			if f == t0 + 2:
				check(landings.size() == 1 and int(landings[0]) == tricks.size(), "a landing burst after the tricks (%s)" % [landings])
				check(float(car.get("_pad_boost_left")) > 0.0, "the burst is on")
			if f < t0 + 30:
				return false
			check(float(car.get("_spin_left")) <= 0.0, "no spin-out")
			check(body.basis.get_euler().length() < 0.4, "body straight again")
			# Holding Y doesn't repeat: one trick only.
			tricks.clear()
			lift(16.0)
			Input.action_press("stunt_lock")
			step = 3
			t0 = f
		3:
			if f == t0 + 5:
				Input.action_release("stunt_lock")
				Input.action_press("stunt_lock")   # (a fresh press while it plays: buffered? no: too early)
			if f == t0 + 6:
				Input.action_release("stunt_lock")
			if f == t0 + 20:
				Input.action_press("stunt_lock")   # held from here on
			if not car.is_on_floor() and f < t0 + 400:
				return false
			Input.action_release("stunt_lock")
			check(tricks.size() <= 3, "holding Y doesn't keep tricking (%d)" % tricks.size())
			# (Nov 18) The course is locked on titan jumps (Launcher flights):
			# steering in the air doesn't bend the path.
			tricks.clear()
			lift(60.0)
			car.fire_cannon(-car.global_basis.z * 20.0 + Vector3.UP * 6.0, 3.0, 20.0, true)
			dir0 = Vector3(car.velocity.x, 0, car.velocity.z).normalized()
			Input.action_press("steer_left")
			step = 40
			t0 = f
		40:
			var t := f - t0
			if t == 20:
				check(car.air_locked, "titan jump (launcher): the course is locked")
			if t < 50:
				return false
			var d := Vector3(car.velocity.x, 0, car.velocity.z).normalized()
			check(rad_to_deg(dir0.angle_to(d)) < 3.0, "steering on a titan jump doesn't bend the path (%.1f deg)" % rad_to_deg(dir0.angle_to(d)))
			var body2: Node3D = car.get_node("Body")
			check(absf(body2.rotation.z) > 0.1 or absf(body2.rotation.y) > 0.1, "but the body still leans with the stick")
			Input.action_release("steer_left")
			step = 41
			t0 = f
		41:
			if not car.is_on_floor() and f < t0 + 600:
				return false
			# A small hop (ground close below, no trick): steering still works.
			car.global_position += Vector3.UP * 1.5
			car.velocity = -car.global_basis.z * 15.0 + Vector3.UP * 4.0
			car.speed = 15.0
			dir0 = Vector3(car.velocity.x, 0, car.velocity.z).normalized()
			yaw0 = car.global_rotation.y
			Input.action_press("steer_left")
			step = 42
			t0 = f
		42:
			if f < t0 + 20:
				return false
			check(not car.air_locked, "a small hop isn't locked")
			check(absf(angle_difference(yaw0, car.global_rotation.y)) > 0.05, "steering still turns the car on a small hop (%.2f)" % absf(angle_difference(yaw0, car.global_rotation.y)))
			Input.action_release("steer_left")
			car.respawn()
			step = 43
			t0 = f + 40
		43:
			if f < t0:
				return false
			# A big natural jump (40 m drop, no launcher): tricking keeps full
			# air control.
			car.global_position += Vector3.UP * 40.0
			car.velocity = -car.global_basis.z * 15.0
			car.speed = 15.0
			yaw0 = car.global_rotation.y
			Input.action_press("steer_left")
			Input.action_press("stunt_lock")
			step = 44
			t0 = f
		44:
			if f == t0 + 3:
				Input.action_release("stunt_lock")
			if f < t0 + 20:
				return false
			check(car.air_trick != "" or car.air_trick_chain > 0, "tricking on an ordinary jump")
			check(not car.air_locked, "a big natural jump isn't locked, even mid-trick")
			check(absf(angle_difference(yaw0, car.global_rotation.y)) > 0.05, "steering still works mid-trick on a big natural jump (%.2f)" % absf(angle_difference(yaw0, car.global_rotation.y)))
			Input.action_release("steer_left")
			car.respawn()   # (back on the road for the next check)
			# A tap just before leaving the ground counts.
			tricks.clear()
			step = 4
			t0 = f + 60
		4:
			if f < t0:
				return false
			if f == t0 + 30:
				Input.action_press("stunt_lock")
			if f == t0 + 32:
				Input.action_release("stunt_lock")
				lift(6.0)
			if f == t0 + 40:
				check(car.air_trick != "" or tricks.size() > 0, "a tap just before take-off counts")
			if f < t0 + 160:
				return false
			step = 5
			t0 = f
		5:
			Input.action_press("accelerate")
			if f < t0 + 60 * 75:
				return false
			check(bot_tricks > 0, "bots trick on the jumps (%d)" % bot_tricks)
			print("note: bots' longest chain: %d" % bot_best)
			print("AIR_TRICK_OK" if fails == 0 else "AIR_TRICK_FAILED %d" % fails)
			return true
	return f > 30000
