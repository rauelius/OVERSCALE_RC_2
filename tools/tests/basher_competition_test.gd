extends SceneTree
## Basher Park COMPETITION (Oct 15), on Meriden Skatepark:
##   rules:  the repetition penalty's maths (100 / 75 / 50 / 25 / 10%,
##           weighted by each trick's own points in a mixed combo), medals
##           from the park's lines, judges' marks, the rivals' leaderboard
##   run:    a competition run: 2 minutes, no letters / laptops / hard drive
##           / career objects, the medal line in the HUD; the same trick
##           banked six times scores 1000+750+500+250+100+100; a bail
##           costs 500 (once, even with the car's own bail signal); a named
##           gap scores through the combo (and repeats like any trick);
##           then past the gold line, the run ends: GOLD, 1st place, the
##           medal screen, saved to the career, and the next park (East
##           Haven) opens
## Run: godot --headless --path . --fixed-fps 60 -s res://tools/tests/basher_competition_test.gd
## Saves go to user://test_basher_career.json / test_basher_counts.json.

const BasherCareer := preload("res://scripts/stunt/basher_career.gd")
const TEST_SAVE := "user://test_basher_career.json"
const TEST_COUNTS := "user://test_basher_counts.json"

var main: Node
var mgr: StuntManager
var car: RCCar
var rig: StuntRig
var t := 0
var phase := "rules"
var fails := 0
var data := {}


func _initialize() -> void:
	for p in [TEST_SAVE, TEST_COUNTS]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	BasherCareer.reset(TEST_SAVE, TEST_COUNTS)
	Roster.selected = Roster.index_of("tyrone")


func _ok(c: bool, what: String) -> void:
	print(("PASS  " if c else "FAIL  ") + what)
	if not c:
		fails += 1


func _physics_process(_d: float) -> bool:
	t += 1
	if t > 60 * 60:
		_ok(false, "phase %s timed out" % phase)
		return _finish()
	match phase:
		"rules":
			_rules()
			BasherCareer.begin("meriden_skatepark", BasherCareer.COMPETITION)
			main = load("res://scenes/basher/meriden_skatepark.tscn").instantiate()
			# A test hard drive and career prop: hidden in a competition too.
			var hd := StuntPickup.new()
			hd.name = "TestDrive"
			hd.kind = "hard_drive"
			hd.value = "HD"
			hd.position = Vector3(0, 200, 0)
			main.add_child(hd)
			var prop := StaticBody3D.new()
			prop.name = "TestProp"
			prop.set_script(load("res://scripts/stunt/career_prop.gd"))
			prop.set("object_id", "prop_1")
			prop.position = Vector3(0, 300, 0)
			main.add_child(prop)
			var gap := Node3D.new()
			gap.name = "TestGap"
			gap.set_script(load("res://scripts/stunt/stunt_gap.gd"))
			gap.set("gap_name", "El Viento Gap")
			gap.set("points", 5000)
			gap.position = Vector3(0, 400, 0)
			main.add_child(gap)
			root.add_child(main)
			phase = "wait"
		"wait":
			mgr = main.get_node_or_null("StuntManager") as StuntManager
			car = main.get_node_or_null("Car1") as RCCar
			if mgr == null or car == null or not mgr.running:
				return false
			rig = car.get_node("StuntRig") as StuntRig
			phase = "run"
			t = 0
		"run":
			if t < 5:
				return false
			_ok(mgr.mode == "competition", "run: Meriden Skatepark runs as a competition")
			_ok(is_equal_approx(mgr.run_seconds, 120.0) and mgr.time_left <= 120.0 and mgr.time_left > 100.0, "run: two minutes (%.1f left)" % mgr.time_left)
			var shown := 0
			for pk in main.find_children("*", "StuntPickup", true, false):
				if pk.visible or pk.monitoring:
					shown += 1
			_ok(shown == 0, "run: no letters, laptops or hard drive (%d showing)" % shown)
			_ok(not (main.get_node("TestProp") as Node3D).visible, "run: no career objects")
			_ok(not mgr.hud._lrow.visible and not mgr.hud._laptops.visible, "run: the HUD shows no collectibles")
			_ok(mgr.hud._target.text == "BRONZE 10,000", "run: the HUD's medal line (%s)" % mgr.hud._target.text)
			# Repetition: the same trick six times.
			var got: Array[int] = []
			for k in 6:
				var before := mgr.score
				mgr._combo_pts = {"BACKFLIP": 1000}
				mgr._on_banked(1000, 1000, 1, ["BACKFLIP"])
				got.append(mgr.score - before)
			_ok(got == [1000, 750, 500, 250, 100, 100], "run: BACKFLIP x6 scores %s" % [got])
			# A bail: -500, once (the car's bail signal and the rig's combo loss together).
			var s0 := mgr.score
			rig._add_trick("test", "TEST TRICK", 100)
			car.bailed.emit()
			_ok(mgr.score == s0 - 500 and mgr.bails == 1, "run: a bail costs 500, once (%d -> %d, bails %d)" % [s0, mgr.score, mgr.bails])
			_ok(not rig.in_combo(), "run: ...and the combo")
			# The gap, through the combo.
			car.global_position = Vector3(car.global_position.x, car.global_position.y, car.global_position.z)
			data["s1"] = mgr.score
			(main.get_node("TestGap")).call("force", car)
			_ok("EL VIENTO GAP" in rig.combo_names, "run: the gap's in the combo (%s)" % [rig.combo_names])
			phase = "gap"
			t = 0
		"gap":
			if t < 90:
				return false
			var gained := mgr.score - int(data.s1)
			_ok(gained == 5000, "run: EL VIENTO GAP banked +%d" % gained)
			# Again: a repeat (75%).
			data["s2"] = mgr.score
			mgr._combo_pts = {"EL VIENTO GAP": 5000}
			mgr._on_banked(5000, 5000, 1, ["EL VIENTO GAP"])
			_ok(mgr.score - int(data.s2) == 3750, "run: the gap again: 75%% (+%d)" % (mgr.score - int(data.s2)))
			# Over the gold line with fresh tricks.
			for k in 8:
				var nm := "BIG TRICK %d" % k
				mgr._combo_pts = {nm: 4000}
				mgr._on_banked(4000, 4000, 1, [nm])
			_ok(mgr.score >= 35000, "run: past gold (%d)" % mgr.score)
			_ok(mgr.hud._target.text == "GOLD!", "run: HUD says GOLD! (%s)" % mgr.hud._target.text)
			data["final"] = mgr.score
			mgr.time_left = 0.05
			phase = "end"
			t = 0
		"end":
			if t < 10:
				return false
			_ok(not mgr.running and mgr._overlay != null, "end: the medal screen")
			BasherCareer.reload_save()
			var r := BasherCareer.record("meriden_skatepark")
			var c: Dictionary = r.comp
			_ok(str(c.medal) == "gold" and int(c.best) == int(data.final) and int(c.runs) == 1, "end: saved: gold, best %d, runs %d" % [int(c.best), int(c.runs)])
			_ok(int(c.place) == 1, "end: 1st place (%d)" % int(c.place))
			_ok((r.letters as Array).is_empty() and (r.goals as Dictionary).is_empty(), "end: a competition doesn't touch the free-roam goals")
			_ok(BasherCareer.gate_done(3) and "UNLOCKED: EAST HAVEN" in mgr.end_lines, "end: gold at Meriden Skatepark opens East Haven (%s)" % [mgr.end_lines])
			_ok(not BasherCareer.is_unlocked(1) and not BasherCareer.is_unlocked(4), "end: parks open in order (the airport's tier 2 still gates the rest)")
			var all := JSON.parse_string(FileAccess.get_file_as_string(TEST_SAVE)) as Dictionary
			_ok(all.has("tyrone"), "end: saved under the driver (tyrone)")
			return _finish()
	return false


## The rules on their own.
func _rules() -> void:
	var counts := {}
	var pts: Array[int] = []
	for k in 7:
		pts.append(BasherCareer.apply_repetition(1000, 1000, ["SPIN"], {"SPIN": 1000}, counts))
	_ok(pts == [1000, 750, 500, 250, 100, 100, 100], "rules: 100/75/50/25/10%% then 10%% (%s)" % [pts])
	# A mixed combo: a repeated small trick doesn't drag down a fresh big one.
	var c2 := {"BACKFLIP": 4}
	var mixed := BasherCareer.apply_repetition(5200 * 2, 5200, ["BACKFLIP", "GAP"], {"BACKFLIP": 200, "GAP": 5000}, c2)
	_ok(mixed == int(round(10400.0 * (200.0 * 0.1 + 5000.0) / 5200.0)), "rules: weighted by each trick's points (%d)" % mixed)
	_ok(int(c2.BACKFLIP) == 5 and int(c2.GAP) == 1, "rules: counts kept")
	# Unknown weights (rail pay): the rest of the base shared out.
	var c3 := {"RAIL": 1}
	var rail := BasherCareer.apply_repetition(600, 300, ["RAIL", "BIG AIR"], {"BIG AIR": 250}, c3)
	_ok(rail == int(round(600.0 * (50.0 * 0.75 + 250.0) / 300.0)), "rules: unknown points shared from the base (%d)" % rail)
	_ok(BasherCareer.medal_for("meriden_skatepark", 9999) == "" and BasherCareer.medal_for("meriden_skatepark", 10000) == "bronze"
		and BasherCareer.medal_for("meriden_skatepark", 20000) == "silver" and BasherCareer.medal_for("meriden_skatepark", 35000) == "gold", "rules: Meriden medals 10k / 20k / 35k")
	_ok(BasherCareer.medal_for("cheshire_skatepark", 49999) == "silver" and BasherCareer.medal_for("twain", 70000) == "gold", "rules: Cheshire and Twain lines")
	var j := BasherCareer.judges("meriden_skatepark", 35000)
	var jok := j.size() == 3
	for x in j:
		jok = jok and x >= 8.5 and x <= 9.5 and is_equal_approx(x, snappedf(x, 0.1))
	_ok(jok, "rules: three judges about 9 at the gold line, one decimal (%s)" % [j])
	var j0 := BasherCareer.judges("meriden_skatepark", 5000)
	_ok(j0[0] < 3.0 and j0 == BasherCareer.judges("meriden_skatepark", 5000), "rules: low score, low marks; same score, same marks (%s)" % [j0])
	var riv := BasherCareer.rivals("meriden_skatepark", "tyrone")
	var ids := {}
	var ok := riv.size() == 5
	for r in riv:
		ok = ok and str(r.id) != "tyrone" and not ids.has(r.id)
		ids[r.id] = true
	_ok(ok, "rules: five different rivals, not the player (%s)" % [riv.map(func(r): return "%s %d" % [r.id, r.score])])
	_ok(int(riv[0].score) < 35000 and int(riv[0].score) > 30000 and int(riv[4].score) < 10000, "rules: the best just under gold, the last under bronze")
	_ok(int(BasherCareer.leaderboard("meriden_skatepark", 35000, "tyrone").place) == 1 and int(BasherCareer.leaderboard("meriden_skatepark", 0, "tyrone").place) == 6, "rules: gold places 1st, nothing places 6th")


func _finish() -> bool:
	BasherCareer.stop()
	print("BASHER COMPETITION: %d failed" % fails)
	quit(0 if fails == 0 else 1)
	return true
