extends SceneTree
## (Nov 18, Rauel's Phase 5 last batch) Spotlight Shy and Springy.
## Run: godot --headless -s tools/tests/weapons_batch4_test.gd
var main: Node
var rm: Node
var car: RCCar
var bot: RCCar
var fails := 0
var step := 0
var t := 0.0
var top_y := 0.0
var start_y := 0.0
var hud: RaceHUD
var grow_seen := false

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
	bot.global_transform = car.global_transform
	bot.global_position = car.global_position - car.global_basis.z * ahead
	bot.velocity = Vector3.ZERO
	bot.speed = 0.0

func give(it: String) -> void:
	car.set_item(it)
	car.item_roll_left = 0.0

func _physics_process(delta: float) -> bool:
	if car == null:
		car = rm.get("car")
		return false
	if int(rm.get("state")) != RaceManager.State.RACING:
		return false
	if bot == null:
		for r in rm.get("racers"):
			if r.car != car:
				(r.car as Node).process_mode = Node.PROCESS_MODE_DISABLED
				if bot == null:
					bot = r.car
				else:
					(r.car as Node3D).global_position += Vector3.UP * 400.0
		bot.process_mode = Node.PROCESS_MODE_INHERIT
		bot.controls_enabled = false
		bot.get_node("AIDriver").process_mode = Node.PROCESS_MODE_DISABLED
		car.controls_enabled = false
		hud = rm.get("humans")[0].hud
		return false
	t += delta
	match step:
		0:
			park(20.0)
			bot.set_item("dart")
			bot.item_roll_left = 0.0
			give("spot")
			Weapons.use(car)
			check(bot.shrink_left > 0.0 and bot.get_node("Body").scale.x < 0.4, "Spotlight Shy: the bot shrinks to 1/3")
			check(bot.item == "", "it loses its item")
			check(car.shrink_left <= 0.0, "not you")
			check(hud._white != null and hud._white.visible, "the screen flashes white")
			bot.set_item("dart")
			check(not Weapons.can_use(bot), "no items while small")
			bot.speed = 40.0
			t = 0.0
			step = 1
		1:
			if t > 0.05:
				check(bot.speed <= bot.max_speed / 3.0 + 0.5, "a third of the speed (%.1f)" % bot.speed)
				bot.controls_enabled = false
				# A full-size car runs it over: squashed flat.
				bot.combs = 5
				car.global_position = bot.global_position + Vector3.UP * 0.3
				car.speed = 20.0
				t = 0.0
				step = 2
		2:
			if bot.squashed or t > 0.5:
				check(bot.squashed and bot.get_node("Body").scale.y < 0.1, "run over: squashed flat")
				check(bot.combs <= 2, "it dropped 3 honeycombs (%d left)" % bot.combs)
				car.global_position += car.global_basis.z * 8.0   # (drive off it)
				car.speed = 0.0
				t = 0.0
				step = 3
		3:
			if t > 1.7 and t < 1.75:
				check(not bot.squashed and bot.get_node("Body").scale.y < 0.4 and bot.shrink_left > 0.0, "flat ~1.5 s, then small again")
			if bot.shrink_left > 0.0 and bot.shrink_left < 0.5 and not grow_seen:
				grow_seen = true
				check(bot.get_node("Body").scale.x > 0.5 and bot.get_node("Body").scale.x < 1.0, "growing back in steps (%.2f)" % bot.get_node("Body").scale.x)
			if bot.shrink_left <= 0.0 or t > 6.0:
				check(t > 2.0, "shrunk for about 5 s")
				check(not bot.squashed and is_equal_approx(bot.get_node("Body").scale.y, 1.0), "then it's back to full size")
				car.speed = 0.0
				car.velocity = Vector3.ZERO
				park(30.0)
				t = 0.0
				step = 4
		4:
			if t > 0.5 and car.is_on_floor():
				give("spring")
				start_y = car.global_position.y
				top_y = start_y
				var before := car.item
				Weapons.use(car) if Weapons.can_use(car) else null
				check(before == "spring" and car.item == "", "Springy: used from the ground")
				t = 0.0
				step = 5
		5:
			top_y = maxf(top_y, car.global_position.y)
			if t > 0.25 and t < 0.3:
				check(car.springing, "in the air on a spring")
				give("spring")
				check(not Weapons.can_use(car), "can't spring again in the air")
				car.set_item("")
				# A bomb blows next to us mid-spring: cleared.
				var bomb := DaBomb.new()
				main.add_child(bomb)
				bomb.launch(bot, false)
				bomb.global_position = car.global_position + Vector3.DOWN * 3.0
				bomb._fuse = 0.01
			if t > 4.0:
				check(top_y - start_y > 16.0, "a very high jump (%.0f m)" % (top_y - start_y))
				check(car._spin_left <= 0.0, "the bomb missed the springing car")
				print("WEAPONS_BATCH4_TEST %s (%d fails)" % ["PASS" if fails == 0 else "FAIL", fails])
				quit(1 if fails else 0)
	return false
