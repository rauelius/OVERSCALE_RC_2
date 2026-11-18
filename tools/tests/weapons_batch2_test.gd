extends SceneTree
## (Nov 18, Rauel's Phase 5 batch 2) Cold Shot, Black-Coffee, Da Bomb,
## Wrenching It, fired by the player at a parked bot.
## Run: godot --headless -s tools/tests/weapons_batch2_test.gd
var main: Node
var rm: Node
var car: RCCar
var bot: RCCar
var f := 0
var fails := 0
var step := 0
var t := 0.0
var hud: RaceHUD
var froze_seen := -1.0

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

## Park the bot `ahead` metres in front of the player (negative: behind).
func park(ahead: float) -> void:
	bot._spin_left = 0.0
	bot.frozen_left = 0.0
	bot.coffee_left = 0.0
	bot.shield_left = 0.0
	bot.global_transform = car.global_transform
	bot.global_position = car.global_position - car.global_basis.z * ahead
	bot.velocity = Vector3.ZERO
	bot.speed = 0.0

func use(it: String, fwd := false) -> void:
	car.set_item(it)
	car.item_roll_left = 0.0
	if fwd:
		Input.action_press("aim_ahead")
	Weapons.use(car)
	Input.action_release("aim_ahead")

func _physics_process(delta: float) -> bool:
	f += 1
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
					(r.car as Node3D).global_position += Vector3.UP * 400.0   # (out of the way)
		car.controls_enabled = false
		hud = rm.get("humans")[0].hud
		bot.hit_taken.connect(func(): if froze_seen < 0.0: froze_seen = bot.frozen_left)
		bot.process_mode = Node.PROCESS_MODE_INHERIT
		bot.controls_enabled = false
		var ai := bot.get_node_or_null("AIDriver")
		if ai: ai.process_mode = Node.PROCESS_MODE_DISABLED
		return false
	t += delta
	match step:
		0:
			park(18.0)
			bot.combs = 5
			use("cold")
			t = 0.0
			step = 1
		1:
			if froze_seen >= 0.0 or t > 2.0:
				check(froze_seen > 1.0, "Cold Shot: the bot is frozen (%.2f s)" % froze_seen)
				check(bot._ice != null, "it's in an ice cube")
				check(bot.combs == 2, "it dropped 3 honeycombs")
				t = 0.0
				step = 2
		2:
			if t > 1.4:
				check(bot.frozen_left <= 0.0 and not bot._ice.visible, "the ice shatters after 1.2 s")
				park(25.0)
				bot.shield_left = 5.0
				use("coffee")
				t = 0.0
				step = 3
		3:
			if bot.coffee_left > 0.0 or t > 2.0:
				check(bot.coffee_left > 2.0, "Black-Coffee: it homes in and splashes through a shield")
				check(bot.shield_left > 0.0, "the shield is still up")
				check(bot._spin_left <= 0.0, "no spin-out (a wobble)")
				# The player hit: the splotch.
				car.coffee_hit(3.0)
				check(hud._coffee != null and hud._coffee.visible, "the splotch covers the player's screen")
				park(-9.0)
				bot.shield_left = 5.0
				use("bomb")
				check(root.find_children("*", "DaBomb", true, false).size() == 1, "Da Bomb: dropped behind")
				t = 0.0
				step = 4
		4:
			if t > 1.0:
				check(bot._spin_left > 0.0, "the blast spins out the bot 9 m away, through its shield")
				check(car._spin_left <= 0.0, "never the thrower")
				check(root.find_children("*", "DaBomb", true, false).is_empty(), "the bomb is gone")
				park(-30.0)
				use("bomb", true)
				t = 0.0
				step = 5
		5:
			if t > 2.5:
				var bombs := root.find_children("*", "DaBomb", true, false)
				check(bombs.is_empty(), "lobbed ahead and blown")
				park(14.0)
				bot.shield_left = 5.0
				car.set_item("wrench")
				car.item_roll_left = 0.0
				t = 0.0
				step = 6
		6:
			# Tap as fast as allowed for 2 s.
			if car.item == "wrench":
				Weapons.use(car)
			if t > 0.3 and t < 0.35:
				check(car.wrench_left > 0.0 and car.wrench_left < 2.0, "Wrenching It: the 2 s started on the first throw")
			if t > 2.3:
				check(car.item == "", "after 2 s the item is gone")
				check(bot._spin_left > 0.0, "a wrench hit the bot through its shield")
				print("WEAPONS_BATCH2_TEST %s (%d fails)" % ["PASS" if fails == 0 else "FAIL", fails])
				quit(1 if fails else 0)
	return false
