extends SceneTree
## (Nov 18, Rauel's Phase 5 batch 1) Triple Foam Dart, Triple Top of Doom,
## Espresso Shot, Espresso Shot x3: the three circle after the roll, each use
## fires one (the slot count goes down), a dart from another car is stopped
## by the ring (one used up, no spin-out), a spin-out loses them all, a dump
## drops them all, the espresso fills the meter with a pad boost.
## Run: godot --headless -s tools/tests/weapons_batch1_test.gd
var main: Node
var rm: Node
var car: RCCar
var other: RCCar
var f := 0
var fails := 0
var go_f := -1
var step := 0
var wait := 0
var counts: Array = []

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

func give(it: String) -> void:
	car.set_item(it)
	wait = 5

func darts() -> int:
	return root.find_children("*", "FoamDart", true, false).size()

func tops() -> int:
	return root.find_children("*", "TopOfDoom", true, false).size()

func _process(_d: float) -> bool:
	f += 1
	if car == null:
		car = rm.get("car")
		if car:
			car.item_count_changed.connect(func(n): counts.append(n))
		return false
	if go_f < 0:
		if int(rm.get("state")) == RaceManager.State.COUNTDOWN:
			return false
		go_f = f
		for r in rm.get("racers"):
			if r.car != car:
				other = r.car
				break
		# Keep the bots out of it: freeze them where they are.
		for r in rm.get("racers"):
			if r.car != car:
				(r.car as Node).process_mode = Node.PROCESS_MODE_DISABLED
	if car.item_roll_left > 0.0 or wait > 0:
		wait -= 1
		return false
	match step:
		0:
			give("dart3")
			step = 1
		1:
			check(car.orbit != null and car.orbit._models.size() == 3, "Triple Foam Dart: three circle after the roll")
			check(counts.has(3), "the slot shows 3")
			var before := darts()
			Weapons.use(car)
			check(darts() == before + 1, "a use fires one dart")
			check(car.orbit != null and car.orbit._models.size() == 2 and car.item == "dart3", "two left, still the item")
			# Another car's dart flies at us: the ring stops it.
			var d := FoamDart.new()
			main.add_child(d)
			d.launch(other, false)
			d._owner_car = other
			d.global_position = car.global_position + car.global_basis.y * 0.5 - car.global_basis.z * 2.0
			var hit := OrbitItems.block(self, d.global_position, 0.6, other)
			d.queue_free()
			check(hit and car.orbit != null and car.orbit._models.size() == 1, "an incoming dart is stopped by the ring (one used up)")
			check(car._spin_left <= 0.0, "no spin-out")
			Weapons.use(car)
			check(car.orbit == null and car.item == "", "the last one fired: the item is gone")
			step = 2
		2:
			give("top3")
			step = 3
		3:
			check(car.orbit != null and car.orbit._models.size() == 3 and car.orbit.kind == "top3", "Triple Top of Doom: three small tops circle")
			var before := tops()
			Weapons.use(car)
			check(tops() == before + 1, "a use sends a full Top of Doom")
			# A spin-out loses them all.
			car.take_hit(-1.0, true)
			check(car.orbit == null and car.item == "", "a spin-out loses the rest")
			car._spin_left = 0.0
			step = 4
		4:
			give("espresso3")
			step = 5
		5:
			check(car.orbit != null and car.orbit._models.size() == 3, "Espresso Shot x3: three mugs circle")
			car._set_boost(0.0)
			Weapons.use(car)
			check(car.boost >= 99.0 and car._pad_boost_left > 0.0, "a mug: full meter and a pad boost")
			check(car.orbit != null and car.orbit._models.size() == 2, "two mugs left")
			# The mugs don't block.
			check(not OrbitItems.block(self, car.global_position + Vector3.UP * 0.5, 0.6, other), "mugs don't stop shots")
			# Dump: all gone.
			car.set_item("")
			check(car.orbit == null, "a dump drops them all")
			step = 6
		6:
			give("espresso")
			step = 7
		7:
			check(car.orbit == null, "Espresso Shot: nothing circles")
			car._set_boost(0.0)
			car._pad_boost_left = 0.0
			Weapons.use(car)
			check(car.boost >= 99.0 and car._pad_boost_left > 0.0 and car.item == "", "Espresso Shot: full meter and a pad boost")
			check(Weapons.NAMES.dart3 == "TRIPLE FOAM DART" and Weapons.NAMES.espresso3 == "ESPRESSO SHOT x3", "names")
			step = 8
			wait = 30
		8:
			print("WEAPONS_BATCH1_TEST %s (%d fails)" % ["PASS" if fails == 0 else "FAIL", fails])
			quit(1 if fails else 0)
	return false
