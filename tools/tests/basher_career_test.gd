extends SceneTree
## Basher Park CAREER (Oct 15), on the airport (and the high school), with a
## test deck high above the park and test career pieces added to it:
##   free:    Free Play: mode "", the career-only hard drive and the career
##            objects hidden / switched off, the laptop count counted (3),
##            a gap made by flying out of its take-off zone and landing in
##            its landing zone scores its name as a trick; Free Play's save
##            isn't touched
##   career1: a career run: the hard drive and the objects are there; the
##            letters, laptops and the hard drive picked up (saved as they
##            go), a cop car broken by landing on it, a sign by driving into
##            it, an "air" trigger flown through, a "slide" trigger fired, a
##            gap scored, tiers 1 and 2 banked, the run ended: the save
##            (per driver), the goals, and the high school opens
##   career2: the next run: what was found stays found (hidden), broken
##            objects stay broken
##   school:  the high school's five objects (five slide triggers) make its
##            "5 LUNCH TABLE SLIDES" goal
## Run: godot --headless --path . --fixed-fps 60 -s res://tools/tests/basher_career_test.gd
## Saves go to user://test_basher_career.json / test_basher_counts.json.

const BasherCareer := preload("res://scripts/stunt/basher_career.gd")
const Y := 80.0
const TEST_SAVE := "user://test_basher_career.json"
const TEST_COUNTS := "user://test_basher_counts.json"
const FREE_SAVE := "user://basher_park.json"

var main: Node
var mgr: StuntManager
var car: RCCar
var rig: StuntRig
var f := 0
var t := 0
var phase := "load_free"
var fails := 0
var data := {}
var free_before := ""


func _initialize() -> void:
	for p in [TEST_SAVE, TEST_COUNTS]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	BasherCareer.reset(TEST_SAVE, TEST_COUNTS)
	Roster.selected = Roster.index_of("samantha")
	free_before = FileAccess.get_file_as_string(FREE_SAVE) if FileAccess.file_exists(FREE_SAVE) else "<none>"


func _ok(c: bool, what: String) -> void:
	print(("PASS  " if c else "FAIL  ") + what)
	if not c:
		fails += 1


func _go(p: String) -> void:
	phase = p
	t = 0


func _load(scene: String, extras: bool) -> void:
	if main:
		main.queue_free()
	main = load(scene).instantiate()
	mgr = null
	car = null
	if extras:
		_add_extras(main)
	root.add_child(main)


## The test deck and the test career pieces (what park agents will place).
func _add_extras(m: Node) -> void:
	var deck := Node3D.new()
	deck.name = "TestDeck"
	m.add_child(deck)
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = Vector3(300, 1, 300)
	c.shape = s
	b.add_child(c)
	b.position = Vector3(0, Y - 0.5, 0)
	deck.add_child(b)
	var hd := StuntPickup.new()
	hd.name = "HardDrive"
	hd.kind = "hard_drive"
	hd.value = "HD"
	hd.position = Vector3(30, Y, 30)
	deck.add_child(hd)
	var cop := StaticBody3D.new()
	cop.name = "TestCop"
	cop.set_script(load("res://scripts/stunt/career_prop.gd"))
	cop.set("object_id", "cop_1")
	cop.set("look", "cop_car")
	cop.set("size", Vector3(2.4, 1.4, 4.0))
	cop.position = Vector3(-40, Y, 40)
	deck.add_child(cop)
	var sign := StaticBody3D.new()
	sign.name = "TestSign"
	sign.set_script(load("res://scripts/stunt/career_prop.gd"))
	sign.set("object_id", "sign_1")
	sign.set("look", "sign")
	sign.set("size", Vector3(1.6, 2.4, 0.5))
	sign.position = Vector3(-80, Y, 0)
	deck.add_child(sign)
	var air := Area3D.new()
	air.name = "TestAir"
	air.set_script(load("res://scripts/stunt/career_trigger.gd"))
	air.set("object_id", "air_1")
	air.set("mode", "air")
	air.set("size", Vector3(4, 3, 4))
	air.position = Vector3(-40, Y, -40)
	deck.add_child(air)
	var slide := Area3D.new()
	slide.name = "TestSlide"
	slide.set_script(load("res://scripts/stunt/career_trigger.gd"))
	slide.set("object_id", "slide_1")
	slide.set("mode", "slide")
	slide.position = Vector3(-60, Y, -60)
	deck.add_child(slide)
	var gap := Node3D.new()
	gap.name = "TestGap"
	gap.set_script(load("res://scripts/stunt/stunt_gap.gd"))
	gap.set("gap_name", "TEST GAP")
	gap.set("points", 1500)
	gap.set("max_seconds", 3.0)
	gap.set("takeoff", AABB(Vector3(-3, 0, -3), Vector3(6, 7, 6)))
	gap.set("landing", AABB(Vector3(-3, 0, 17), Vector3(6, 4, 6)))
	gap.position = Vector3(60, Y, 60)
	deck.add_child(gap)


func _place(at: Vector3, fwd: Vector3, vel: Vector3) -> void:
	car.global_transform = Transform3D(Basis.looking_at(fwd, Vector3.UP), at)
	car.velocity = vel
	car.speed = Vector2(vel.x, vel.z).length()
	car.up_direction = Vector3.UP
	car.reset_physics_interpolation()


func _wait_run() -> bool:
	mgr = main.get_node_or_null("StuntManager") as StuntManager
	car = main.get_node_or_null("Car1") as RCCar
	if mgr == null or car == null or not mgr.running:
		return false
	rig = car.get_node("StuntRig") as StuntRig
	mgr.time_left = 9999.0
	return true


func _deck(n: String) -> Node:
	return main.get_node("TestDeck/" + n)


func _pickups() -> Array:
	return main.find_children("*", "StuntPickup", true, false)


func _physics_process(_d: float) -> bool:
	f += 1
	t += 1
	if t > 60 * 40:
		_ok(false, "phase %s timed out" % phase)
		return _finish()
	match phase:
		"load_free":
			BasherCareer.stop()
			_load("res://scenes/basher/airport.tscn", true)
			_go("free")
		"free":
			if not _wait_run():
				return false
			if t < 5:
				return false
			_ok(mgr.mode == "", "Free Play: the airport runs as Free Play")
			_ok(mgr.laptop_total == 5, "Free Play: the laptops are counted from the park (%d)" % mgr.laptop_total)
			# (Nov 21: the count is racing's digit art now: "n/5")
			_ok(mgr.hud._laptop_key == "%d/5" % mgr.laptops.size(), "Free Play: the HUD shows n / 5 (%s)" % mgr.hud._laptop_key)
			var hd := _deck("HardDrive") as StuntPickup
			_ok(not hd.visible and not hd.monitoring, "Free Play: the hard drive isn't there")
			var cop := _deck("TestCop") as StaticBody3D
			_ok(not cop.visible and cop.collision_layer == 0, "Free Play: a career prop is hidden, no collision")
			var air := _deck("TestAir") as Area3D
			_ok(not air.monitoring, "Free Play: a career trigger is off")
			_ok(not mgr.hud._goals.visible, "Free Play: no goals checklist")
			data["score0"] = mgr.score
			_place(Vector3(60, Y + 4.0, 60), Vector3.FORWARD, Vector3.ZERO)
			_go("free_gap_up")
		"free_gap_up":
			if t == 8:
				_place(Vector3(60, Y + 2.0, 80), Vector3.FORWARD, Vector3.ZERO)
				_go("free_gap_land")
		"free_gap_land":
			if t == 100:
				_ok("TEST GAP" in mgr.gaps, "Free Play: flying off the take-off and landing in the landing zone makes the gap (%s)" % [mgr.gaps])
				_ok(mgr.score - int(data.score0) >= 1500, "...its points banked with the combo (%d)" % (mgr.score - int(data.score0)))
				_ok(BasherCareer.mode_for("airport") == "", "...still Free Play")
				BasherCareer.begin("airport", BasherCareer.CAREER)
				_load("res://scenes/basher/airport.tscn", true)
				_go("career1")
		"career1":
			if not _wait_run():
				return false
			if t < 5:
				return false
			_ok(mgr.mode == "career", "career: the airport runs as a career run")
			_ok(mgr.target_score == 5000, "career: target is tier 1, 5,000 (%d)" % mgr.target_score)
			_ok(mgr.hud._goals.visible and mgr.hud._goals.get_child_count() == 5, "career: the goals checklist (%d lines)" % mgr.hud._goals.get_child_count())
			var hd := _deck("HardDrive") as StuntPickup
			_ok(hd.visible and hd.monitoring, "career: the hard drive is there")
			var cop := _deck("TestCop") as StaticBody3D
			_ok(cop.visible and cop.collision_layer != 0, "career: a career prop is there and solid")
			# Pick up everything but L (S-C-A-L-E since Oct 24), then check the save mid-run.
			for pk in _pickups():
				if pk.kind == "letter" and pk.value == "L":
					continue
				pk._on_body(car)
			BasherCareer.reload_save()
			var r := BasherCareer.record("airport")
			_ok((r.letters as Array).size() == 4 and (r.laptops as Array).size() == 5 and bool(r.hard_drive), "career: pickups saved as they're found (letters %d, laptops %d, drive %s)" % [(r.letters as Array).size(), (r.laptops as Array).size(), r.hard_drive])
			_ok(bool(r.goals.get("laptops", false)) and bool(r.goals.get("hard_drive", false)) and not bool(r.goals.get("letters", false)), "career: goals laptops + hard drive done, letters not yet")
			_ok(not FileAccess.file_exists(FREE_SAVE) or FileAccess.get_file_as_string(FREE_SAVE) == free_before, "career: Free Play's save untouched")
			for pk in _pickups():
				if pk.kind == "letter" and pk.value == "L":
					pk._on_body(car)
			# Land on the cop car.
			_place(Vector3(-40, Y + 6.0, 40), Vector3.FORWARD, Vector3(0, -3, 0))
			_go("career_cop")
		"career_cop":
			if t == 90:
				_ok("cop_1" in mgr.objects and bool(_deck("TestCop").get("done")), "career: landing on the cop car wrecks it (%s)" % [mgr.objects])
				# Drive into the sign.
				_place(Vector3(-80, Y + 0.6, 10), Vector3.FORWARD, Vector3(0, 0, -16))
				_go("career_sign")
		"career_sign":
			car.bot_input = {"accelerate": 1.0}
			if t == 50:
				car.bot_input = {}
				_ok("sign_1" in mgr.objects, "career: driving into the sign fast breaks it (%s)" % [mgr.objects])
				_ok(not (_deck("TestSign") as Node3D).visible, "...and it's gone")
				_place(Vector3(-40, Y + 2.5, -40), Vector3.FORWARD, Vector3.ZERO)
				_go("career_air")
		"career_air":
			if t == 20:
				_ok("air_1" in mgr.objects, "career: flying through an air trigger counts it (%s)" % [mgr.objects])
				_deck("TestSlide").call("fire", car)
				_ok("slide_1" in mgr.objects, "career: a slide trigger counts")
				_place(Vector3(0, Y + 0.6, 0), Vector3.FORWARD, Vector3.ZERO)
				_go("career_gap")
		"career_gap":
			if t == 30:
				data["s1"] = mgr.score
				_deck("TestGap").call("force", car)
				_ok("TEST GAP" in rig.combo_names, "career: a gap goes into the combo (%s)" % [rig.combo_names])
			if t == 120:
				_ok(mgr.score - int(data.s1) == 1500, "career: ...and banks (+%d)" % (mgr.score - int(data.s1)))
				mgr._on_banked(15000, 15000, 1, ["TEST"])
				_ok("score1" in mgr._new_this_run and "score2" in mgr._new_this_run, "career: tiers 1 and 2 reached (%s)" % [mgr._new_this_run])
				_ok(mgr.target_score == 15000, "career: the target moves to tier 2")
				mgr.time_left = 0.05
				_go("career_end")
		"career_end":
			if t == 10:
				_ok(not mgr.running and mgr._overlay != null, "career: the run ends on the career summary")
				BasherCareer.reload_save()
				var all := JSON.parse_string(FileAccess.get_file_as_string(TEST_SAVE)) as Dictionary
				_ok(all.has("samantha") and (all.samantha.parks as Dictionary).has("airport"), "career: saved per driver {samantha: {parks: {airport}}}")
				var r := BasherCareer.record("airport")
				_ok((r.letters as Array).size() == 5 and (r.objects as Array).size() == 4, "career: letters 5, objects 4 (%s)" % [r.objects])
				var g: Dictionary = r.goals
				_ok(bool(g.get("letters")) and bool(g.get("hard_drive")) and bool(g.get("laptops")) and bool(g.get("score1")) and bool(g.get("score2")), "career: goals letters, hard drive, laptops, score 1, score 2 (%s)" % [g])
				_ok(int(r.runs) == 1 and int(r.best) >= 15000 + 1500, "career: runs 1, best %d" % int(r.best))
				_ok(int(r.laptop_total) == 5, "career: the laptop count recorded")
				_ok(BasherCareer.goals_count("airport") == Vector2i(5, 5), "career: airport goals 5 / 5 (%s)" % BasherCareer.goals_count("airport"))
				_ok(BasherCareer.is_unlocked(1) and not BasherCareer.is_unlocked(2) and BasherCareer.unlocked_count() == 2, "career: tier 2 at the airport opens the high school, nothing more (%d open)" % BasherCareer.unlocked_count())
				_ok(not BasherCareer.is_unlocked(1, "noah"), "career: another driver's career is its own (noah: high school locked)")
				_ok(BasherCareer.laptops_seen("airport") == 5, "career: the park's laptop count noted for the menus")
				_ok(not FileAccess.file_exists(FREE_SAVE) or FileAccess.get_file_as_string(FREE_SAVE) == free_before, "career: Free Play's save untouched")
				_load("res://scenes/basher/airport.tscn", true)
				_go("career2")
		"career2":
			if not _wait_run():
				return false
			if t < 5:
				return false
			_ok(mgr.letters.size() == 5 and mgr.laptops.size() == 5 and mgr.hard_drive, "career run 2: found things kept")
			var hidden := true
			for pk in _pickups():
				if pk.visible:
					hidden = false
			_ok(hidden, "career run 2: letters, laptops and the hard drive stay away")
			_ok(bool(_deck("TestCop").get("done")), "career run 2: the cop car stays wrecked")
			_ok(not (_deck("TestSign") as Node3D).visible, "career run 2: the sign stays gone")
			_ok(not (_deck("TestAir") as Area3D).monitoring, "career run 2: a done trigger stays off")
			BasherCareer.begin("high_school", BasherCareer.CAREER)
			_load("res://scenes/basher/high_school.tscn", false)
			_go("school")
		"school":
			if not _wait_run():
				return false
			if t < 5:
				return false
			var goals := BasherCareer.goals_for("high_school")
			var has_obj := false
			for g in goals:
				if g.id == "objects" and str(g.label) == "5 LUNCH TABLE SLIDES":
					has_obj = true
			_ok(has_obj, "high school: the goal \"5 LUNCH TABLE SLIDES\"")
			_ok(mgr.target_score == 7500, "high school: tier 1 7,500")
			for k in 5:
				var tr := Area3D.new()
				tr.set_script(load("res://scripts/stunt/career_trigger.gd"))
				tr.set("object_id", "table_%d" % (k + 1))
				main.add_child(tr)
				tr.position = Vector3(0, -500 - k * 10, 0)
				tr.call("fire", car)
			_ok(mgr.objects.size() == 5 and bool(mgr._career_goals().get("objects", false)), "high school: five tables slid: the goal is done")
			var line := ""
			for ln in mgr._goal_lines():
				if str(ln[0]).begins_with("LUNCH"):
					line = "%s %s" % [ln[0], ln[1]]
			_ok(line == "LUNCH TABLE SLIDES  5/5 true", "high school: HUD line (%s)" % line)
			BasherCareer.reload_save()
			_ok(bool(BasherCareer.record("high_school").goals.get("objects", false)), "high school: saved")
			_ok(not BasherCareer.is_unlocked(2), "high school: the mall still locked (no tier 2)")
			return _finish()
	return false


func _finish() -> bool:
	BasherCareer.stop()
	print("BASHER CAREER: %d failed" % fails)
	quit(0 if fails == 0 else 1)
	return true
