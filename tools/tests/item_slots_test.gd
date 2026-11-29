extends SceneTree
## (Rauel, Nov 18 evening; Nov 28: three slots) The item slots, the item odds by tier / gap /
## time, the single Gumdrop, the Golden Espresso Shot, the countdown drone at
## the line, the lap drone's text, the race HUD layout, and the hammer's road
## roll only going forward.
## Run: godot --headless -s tools/tests/item_slots_test.gd
var main: Node
var rm: Node
var car: RCCar
var hud: RaceHUD
var fails := 0
var step := 0
var t := 0.0
var drone_checked := false

func _initialize() -> void:
	OS.set_environment("INTRO", "0")
	OS.set_environment("NO_REPLAY", "1")
	RaceSetup.mode = "race"
	main = load("res://scenes/tracks/backyard_canyon.tscn").instantiate()
	root.add_child(main)
	rm = main.get_node("RaceManager")
	_odds_checks()

func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok: fails += 1

func _sum(d: Dictionary) -> float:
	var s := 0.0
	for k in d: s += float(d[k])
	return s

func _odds_checks() -> void:
	check(ItemOdds.tier(1, 6) == 0 and ItemOdds.tier(2, 6) == 1 and ItemOdds.tier(3, 6) == 2 \
		and ItemOdds.tier(4, 6) == 3 and ItemOdds.tier(5, 6) == 4 and ItemOdds.tier(6, 6) == 4, "six racers: tiers 1st, 2nd, 3rd, 4th, 5th-6th")
	var far := ItemOdds.chances(4, 5000.0)
	check(absf(float(far.get("sus", 0)) - 13.95) < 0.01 and absf(float(far.get("surge", 0)) - 13.95) < 0.01, "'Track-Sus or Battery Surge 27.9%' split evenly")
	check(absf(float(far.get("gold", 0)) - 22.4) < 0.01 and absf(float(far.get("espresso3", 0)) - 16.7) < 0.01, "5th-6th far: Golden 22.4%, Triple Espresso 16.7%")
	var close1 := ItemOdds.chances(0, 0.0)
	check(absf(float(close1.get("combs", 0)) - 69.7) < 0.01 and not close1.has("drone"), "1st: Honeycombs 69.7%, no Drone Attack")
	var close5 := ItemOdds.chances(4, 0.0)
	check(close5.size() == 2 and absf(float(close5.get("espresso", 0)) - 50.0) < 0.01, "5th-6th close: Espresso or Shield 100% (50/50)")
	for t2 in 4:
		var c := ItemOdds.chances(t2, 0.0)
		check(not c.has("spot") and not c.has("drone"), "Spotlight Shy and the Drone only in the bottom tier (tier %d close)" % (t2 + 1))
	var mid := ItemOdds.chances(2, 60.0)
	check(mid.has("top") and mid.has("dart3") and mid.has("gum"), "a mid gap blends the rows (3rd)")
	# Time gates and limits.
	var early := ItemOdds.chances(4, 5000.0)
	ItemOdds._filter(early, null, 10.0, null)
	check(not early.has("drone") and not early.has("sus") and not early.has("gold"), "strong items held back the first 30 s")
	var e20 := ItemOdds.chances(1, 200.0)
	ItemOdds._filter(e20, null, 15.0, null)
	check(not e20.has("top3") and not e20.has("cold") and not e20.has("wrench"), "Triple Top, Cold Shot, Wrenching It after 20 s")

func _physics_process(delta: float) -> bool:
	if car == null:
		car = rm.get("car")
		hud = rm.get("humans")[0].hud if rm.get("humans").size() else null
		return false
	if int(rm.get("state")) == RaceManager.State.COUNTDOWN:
		if not drone_checked and rm.get("_count_drones").size() > 0:
			drone_checked = true
			var ds: Array = rm.get("_count_drones")
			check(ds.size() == 1, "one countdown drone for everyone")
			var fl: Transform3D = rm.call("_finish_line")
			var d := (ds[0] as Node3D)
			check(Vector2(d.get("_line").x - fl.origin.x, d.get("_line").z - fl.origin.z).length() < 15.0, "it sits over the start line")
		return false
	if int(rm.get("state")) != RaceManager.State.RACING:
		return false
	t += delta
	match step:
		0:
			for r in rm.get("racers"):
				if r.car != car:
					(r.car as Node).process_mode = Node.PROCESS_MODE_DISABLED
			car.controls_enabled = false
			# HUD layout.
			check(hud._place.anchor_top == 1.0 and hud._place.anchor_left == 1.0, "place in the lower right")
			check(hud._lap_box.anchor_top == 0.0 and hud._lap_box.anchor_left == 1.0 and not hud._time_label.visible, "lap top-right (Nov 18 late); no times in a race")
			var fr: Array = hud._frames
			var w := func(i: int) -> float: return (fr[i] as Control).offset_right - (fr[i] as Control).offset_left
			check(fr[0].offset_left < fr[1].offset_left and fr[1].offset_left < fr[2].offset_left and w.call(1) > w.call(0) and w.call(1) > w.call(2), "three frames: (small)(BIG)(small), the middle selected")
			# (Nov 28, Rauel Q1/Q2) Three slots: middle, then left, then right.
			check(car.give_item("dart") and car.give_item("balloon") and car.give_item("shield"), "three boxes, three items")
			check(car.slots[1] == "dart" and car.slots[0] == "balloon" and car.slots[2] == "shield" and car.item == "dart", "middle, then left, then right; the middle is the one used")
			check(not car.give_item("gum") and car.slots == ["balloon", "dart", "shield"], "all full: a box gives nothing (no swapping)")
			check(not car.can_take_item(), "a full car can't take from a box")
			t = 0.0
			step = 1
		1:
			if car.slot_roll.max() > 0.0:
				return false
			# (Q5) D-pad left: the left one is selected (and drawn big).
			car.select_slot(car.sel - 1)
			check(car.sel == 0 and car.item == "balloon", "selection moves left: the balloon is next")
			t = 0.0
			step = 10
		10:
			if t < 0.3:
				return false
			var fr: Array = hud._frames
			check((fr[0] as Control).offset_right - (fr[0] as Control).offset_left > (fr[1] as Control).offset_right - (fr[1] as Control).offset_left, "the left frame is the big one now")
			Weapons.use(car)
			# (Q3) The selected slot emptied: the next filled one moves into it.
			check(car.sel == 0 and car.item == "dart" and car.slots[1] == "" and car.slots[2] == "shield", "used: the middle's item moves into the selected slot")
			car.select_slot(2)
			car.set_item("")   # (Q9: the dump's path empties the selected one)
			check(car.item == "dart" and car.slots[0] == "", "dropped the selected (shield); the dart moves into it")
			car.clear_items()
			check(car.slots == ["", "", ""], "all empty")
			car.select_slot(1)
			# Triples circling in the selected slot: a box goes to a side slot.
			car.give_item("dart3")
			step = 2
		2:
			if car.item_roll_left > 0.0:
				return false
			check(car.orbit != null, "the three circle")
			car.give_item("bomb")
			check(car.item == "dart3" and car.slots[0] == "bomb", "a box while they circle goes to the left slot")
			check(not car.select_slot(0) and car.sel == 1, "can't switch away while the three circle")
			# The dump button's path (RCCar: release the trail, empty the slot).
			car.set_item("")
			step = 3
		3:
			check(car.item == "bomb" and car.orbit == null, "dump drops the selected one; the next moves in")
			car.clear_items()
			# Strong items never twice.
			car.give_item("drone")
			var c := ItemOdds.chances(4, 5000.0)
			ItemOdds._filter(c, car, 100.0, self)
			check(not c.has("drone"), "no second Drone Attack while holding one")
			car.clear_items()
			# Single Gumdrop.
			car.give_item("gum1")
			step = 4
		4:
			if car.item_roll_left > 0.0:
				return false
			Weapons.use(car)
			check(car.gum_drops.size() == 1, "the Gumdrop: one drop trails you")
			Weapons.use(car)
			check(car.item == "" and car.gum_drops.is_empty(), "used: gone")
			car.give_item("gold")
			step = 5
		5:
			if car.item_roll_left > 0.0:
				return false
			car._set_boost(0.0)
			Weapons.use(car)
			check(car.gold_left > 7.0 and car.boost > 99.0, "Golden Espresso: ~7.5 s, a shot right away")
			car._set_boost(0.0)
			Weapons.use(car)
			check(car.boost > 99.0 and car.item == "gold", "another tap, another shot")
			t = 0.0
			step = 6
		6:
			if t < 7.8:
				return false
			check(car.item != "gold" and car.gold_left <= 0.0, "after ~7.5 s it's gone")
			# The lap drone's text.
			var d := RaceDrone.show_laps(car, 1, 3)
			# (Nov 18) Grey holds up the sign: pictures, not text.
			var tex: Texture2D = (d._screen_mat as StandardMaterial3D).albedo_texture
			check(tex != null and tex.resource_path.ends_with("grey_lap_2of3.png"), "after lap 1: LAP 2/3")
			var d2 := RaceDrone.show_laps(car, 2, 3)
			var tex2: Texture2D = (d2._screen_mat as StandardMaterial3D).albedo_texture
			check(tex2 != null and tex2.resource_path.ends_with("grey_final_lap.png"), "after lap 2: FINAL LAP!")
			# The hammer: forward only, starting ~20 m ahead.
			var hw := HammerWave.new()
			main.add_child(hw)
			hw.launch(car)
			t = 0.0
			step = 7
		7:
			if t < 0.6:
				return false
			var hws := root.find_children("*", "HammerWave", true, false)
			if hws.size():
				var h: HammerWave = hws[0]
				var at := h._point(h._front)
				var ahead := (at - car.global_position).dot(-car.global_basis.z)
				check(ahead > 20.0, "the road roll is ahead of you, going forward (%.0f m)" % ahead)
				check(h._reach > 0.15 * h._len, "it runs 17%% of a lap (%.0f of %.0f m)" % [h._reach, h._len])
			check(car._spin_left <= 0.0, "it never hits you")
			print("ITEM_SLOTS_TEST %s (%d fails)" % ["PASS" if fails == 0 else "FAIL", fails])
			quit(1 if fails else 0)
	return false
