extends SceneTree
## (Nov 18, Rauel's Phase 5 batch 3) Hammer of Tyrone, Bees Knees, Oh Rob-E,
## and the Seismic Slam knocking away a Drone Attack, against a parked bot.
## Run: godot --headless -s tools/tests/weapons_batch3_test.gd
var main: Node
var rm: Node
var car: RCCar
var bot: RCCar
var fails := 0
var step := -1
var t := 0.0
var tossed := false
var drone: DroneAttack
var hits := 0
var hump_h := 0.0
var vy_after := 0.0

func _initialize() -> void:
	OS.set_environment("INTRO", "0")
	OS.set_environment("NO_REPLAY", "1")
	RaceSetup.mode = "race"
	main = load("res://scenes/tracks/backyard_canyon.tscn").instantiate()
	root.add_child(main)
	rm = main.get_node("RaceManager")

func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok: fails += 1

func park(ahead: float) -> void:
	bot._spin_left = 0.0
	bot.shield_left = 0.0
	bot.global_transform = car.global_transform
	bot.global_position = car.global_position - car.global_basis.z * ahead
	bot.velocity = Vector3.ZERO
	bot.speed = 0.0

func use(it: String) -> void:
	car.set_item(it)
	car.item_roll_left = 0.0
	Weapons.use(car)

func _physics_process(delta: float) -> bool:
	if car == null:
		car = rm.get("car")
		return false
	if int(rm.get("state")) == RaceManager.State.COUNTDOWN:
		return false
	if bot == null:
		for r in rm.get("racers"):
			if r.car != car:
				(r.car as Node).process_mode = Node.PROCESS_MODE_DISABLED
				if bot == null:
					bot = r.car
				else:
					(r.car as Node3D).global_position += Vector3.UP * 400.0
		bot.hit_taken.connect(func(): hits += 1)
		bot.process_mode = Node.PROCESS_MODE_INHERIT
		bot.controls_enabled = false
		bot.get_node("AIDriver").process_mode = Node.PROCESS_MODE_DISABLED
		car.controls_enabled = false
		return false
	t += delta
	match step:
		-1:
			# Oh Rob-E: the bot just ahead holds a dart. (The player steps back
			# instead: a bot moved forward past the line counts as a lap behind.)
			park(0.0)
			car.global_position += car.global_basis.z * 30.0
			bot.set_item("dart")
			bot.item_roll_left = 0.0
			t = 0.0
			step = 4
		0:
			park(30.0)
			use("hammer")
			check(root.find_children("*", "HammerWave", true, false).size() == 1, "Hammer of Tyrone: the hammer comes down")
			t = 0.0
			step = 1
		1:
			if bot.velocity.y > 3.0 or bot.global_position.y > car.global_position.y + 0.8:
				tossed = true
			for hw in root.find_children("*", "HammerWave", true, false):
				var hm: MeshInstance3D = hw.get("_hump")
				if hm and hm.mesh and hm.visible:
					hump_h = maxf(hump_h, hm.mesh.get_aabb().size.y)
			if t > 2.0:
				check(hits == 1, "the wave reached the bot 30 m ahead: spin-out")
				check(tossed, "tossed up in the air")
				check(hump_h > 2.5, "the road rolls up into a hump (%.1f m tall incl. the road's slope)" % hump_h)
				check(car._spin_left <= 0.0, "your own car keeps driving")
				park(20.0)
				bot._spin_left = 0.0
				bot.shield_left = 5.0
				use("hammer")
				t = 0.0
				step = 2
		2:
			if t > 1.8:
				check(bot.shield_left <= 0.0 and bot._spin_left <= 0.0, "a shield stops the wave (popped)")
				park(25.0)
				car.speed = 0.0
				hits = 0
				use("bee")
				check(car.bee != null and not (car.get_node("Body") as Node3D).visible, "Bees Knees: you're the bee")
				check(not car.take_hit(-1.0, true), "nothing touches the bee")
				t = 0.0
				step = 3
		3:
			if t > 6.4:
				check(car.bee == null and (car.get_node("Body") as Node3D).visible, "after 6 s the car is back")
				check(car.speed > 40.0, "keeping its speed (%.0f)" % car.speed)
				check(hits >= 1, "the bee hit the bot")
				bot._spin_left = 0.0
				t = 0.0
				step = 9
		4:
			if t > 1.0:
				use("robe")
				# (Teleported test cars confuse the race order: aim him by hand.)
				var r1: RobE = root.find_children("*", "RobE", true, false)[-1]
				r1.target = bot
				r1.steal_combs = false
				t = 0.0
				step = 5
		5:
			if car.item == "dart" or t > 4.0:
				check(car.item == "dart" and bot.item == "", "Oh Rob-E: stole the bot's dart")
				car.set_item("")
				bot.set_item("")
				bot.combs = 5
				car.combs = 0
				use("robe")
				var r2: RobE = root.find_children("*", "RobE", true, false)[-1]
				r2.target = bot
				r2.steal_combs = true
				t = 0.0
				step = 6
		6:
			if car.combs > 0 or t > 4.0:
				check(car.combs == 3, "nobody ahead has an item: 3 combs stolen for you")
				t = 0.0
				step = 0
		9:
			# A Drone Attack comes for us; a slam knocks it away. (First let
			# the car settle on the road.)
			car.set_item("")
			car.speed = 0.0
			car.velocity = Vector3.ZERO
			if t < 1.0 or not car.is_on_floor():
				return false
			if true:
				park(60.0)
				drone = DroneAttack.new()
				main.add_child(drone)
				drone.launch(bot)
				drone.target = car
				drone.cruise_speed = 30.0   # (slowed so the test's timing is steady)
				t = 0.0
				step = 7
		7:
			if drone.global_position.distance_to(car.global_position) < 14.0 or t > 5.0:
				use("slam")
				t = 0.0
				step = 8
		8:
			if t > 1.0:
				check(not is_instance_valid(drone) or drone._state == "leave", "a well-timed slam knocks the drone away")
				check(not car.in_beam(), "and nobody gets beamed")
				print("WEAPONS_BATCH3_TEST %s (%d fails)" % ["PASS" if fails == 0 else "FAIL", fails])
				quit(1 if fails else 0)
	return false
