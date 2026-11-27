extends SceneTree
## (Nov 17, Rauel's Phase 2) The race drone (countdown, GO, laps) and the
## honeycombs: rows on the track, +1 each (max 10), the "combs" item gives
## 5, an item hit knocks 3 onto the road (a hazard doesn't), the rescue
## drone costs 3, the loser can't grab their own straight back, the count
## on the HUD, and bots collect them too.
## Run: godot --headless -s tools/tests/honeycomb_test.gd
var main: Node
var rm: Node
var car: RCCar
var f := 0
var fails := 0
var step := 0
var t0 := 0
var saw_count_drone := false
var go_f := -1
var bot: RCCar

func _initialize() -> void:
	OS.set_environment("INTRO", "0")
	OS.set_environment("NO_REPLAY", "1")
	RaceSetup.mode = "race"
	Roster.selected = Roster.index_of("tabitha")
	main = load("res://scenes/tracks/backyard_canyon.tscn").instantiate()
	root.add_child(main)
	rm = main.get_node("RaceManager")

func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok: fails += 1

func combs_in_world(dropped: bool) -> Array:
	return root.find_children("*", "Honeycomb", true, false).filter(func(c): return (c as Honeycomb).dropped == dropped)

func _physics_process(_d: float) -> bool:
	f += 1
	if car == null:
		car = rm.get("car")
		return false
	var st: int = rm.get("state")
	if st == RaceManager.State.COUNTDOWN:
		# (Nov 18 evening) One shared countdown drone at the start line.
		if not (rm.get("_count_drones") as Array).is_empty():

			saw_count_drone = true
			if f % 30 == 0:
				pass
		return false
	if st != RaceManager.State.RACING:
		return false
	if go_f < 0:
		go_f = f
		check(saw_count_drone, "the countdown drone came")
		var on_track := combs_in_world(false)
		check(on_track.size() >= 20, "combs laid on the track (%d)" % on_track.size())
		for c in get_nodes_in_group("cars"):
			if (c as RCCar).bot: bot = c
		return false
	match step:
		0:
			if f < go_f + 150:
				return false
			check(not car.has_meta("race_drone"), "the drone left after GO")
			# One comb, picked up.
			var comb: Honeycomb = combs_in_world(false).filter(func(c): return float(c.get("_gone")) <= 0.0)[0]
			comb.call("_on_body_entered", car)
			check(car.combs == 1, "a comb picked up (%d)" % car.combs)
			check(not comb.monitoring or comb.get("_gone") > 0.0, "it's gone for now (grows back)")
			var hud: Node = rm.get("hud")
			check(str((hud.get("_combs_label") as Label).text) == "x1 / %d" % car.max_combs, "HUD shows x1 / %d" % car.max_combs)
			# The item: five more, capped at 10.
			car.set_item("combs")
			car.item_roll_left = 0.0
			Weapons.use(car)
			check(car.combs == 6, "the combs item gives 5 (%d)" % car.combs)
			car.add_combs(9)
			check(car.combs == car.max_combs, "no more than the cap %d (%d)" % [car.max_combs, car.combs])
			check(str((hud.get("_combs_label") as Label).text) == "MAX", "HUD shows MAX")
			# A hazard: no combs lost.
			car.take_hit()
			check(car.combs == 10, "a track hazard costs no combs")
			car.set("_spin_left", 0.0)
			car.set("_spin_left", 0.0)
			step = 1
			t0 = f
		1:
			if f < t0 + 4:
				return false
			car.set("_spin_left", 0.0)
			car.take_hit(-1.0, true)
			check(car.combs == 7, "an item hit costs 3 (%d)" % car.combs)
			step = 2
			t0 = f
		2:
			if f < t0 + 40:
				return false
			var dropped := combs_in_world(true)
			check(dropped.size() == 3, "3 dropped on the road (%d)" % dropped.size())
			if dropped.size() > 0:
				var dc: Honeycomb = dropped[0]
				dc.call("_on_body_entered", car)
				check(car.combs == 7 and is_instance_valid(dc) and not dc.is_queued_for_deletion(), "the loser can't grab one straight back")
				var bc := bot.combs
				dc.call("_on_body_entered", bot)
				check(bot.combs == bc + 1, "another car can")
			(load("res://scripts/rescue_drone.gd") as GDScript).call("rescue", car)
			check(car.combs == 4, "the rescue drone costs 3 (%d)" % car.combs)
			# The lap drone.
			RaceDrone.show_laps(car, 1, 3)
			check(car.has_meta("race_drone"), "the lap drone came")
			step = 3
			t0 = f
		3:
			if f < t0 + 360:
				return false
			check(not car.has_meta("race_drone"), "the lap drone left")
			var rolled := {}
			for i in 400:
				rolled[Weapons.roll(1, 6)] = true   # (Nov 18 evening odds: combs up front)
			check(rolled.has("combs"), "the item boxes can give combs")
			var got := 0
			for c in get_nodes_in_group("cars"):
				if (c as RCCar).bot and (c as RCCar).combs > 0: got += 1
			print("note: bots holding combs after ~8 s: %d" % got)
			step = 4
			t0 = f
		4:
			if f < t0 + 1500:
				return false
			var got := 0
			for c in get_nodes_in_group("cars"):
				if (c as RCCar).bot:
					got += 1 if (c as RCCar).combs > 0 else 0
			check(got >= 2, "bots collect combs (%d of 5 hold some)" % got)
			print("HONEYCOMB_OK" if fails == 0 else "HONEYCOMB_FAILED %d" % fails)
			return true
	return f > 20000
