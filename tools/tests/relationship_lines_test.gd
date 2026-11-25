extends SceneTree
## (Nov 25, Rauel Q24) The drivers' relationship lines:
## - all 1,347 clips are in the game and load, 97 pairs, only the 21 drivers;
## - every pair + moment in the files is found (1-3 takes, from 01);
## - a fitting line is used about half the time; never otherwise;
## - unrelated pairs, non-drivers, yourself, freed cars and nothing: normal lines;
## - a random related one when several are in it;
## - the same take never twice in a row (per speaker + moment + target);
## - the Demo leaves out the lines of the 13 drivers it can't play;
## - the weapons pass their owner to the car they hit.
##   godot --headless --path . -s res://tools/tests/relationship_lines_test.gd
const DIR := "res://assets/sfx/voice/chr/"
const MOMENTS := ["hit", "attack", "overtake", "win", "cheer"]
const DEMO_SPEAKERS := ["amelia", "chase", "tabitha", "noah", "samantha", "vincenzo", "tyrone", "anthony"]
var fails := 0


func check(ok: bool, what: String) -> void:
	if not ok:
		print("FAIL ", what)
		fails += 1


func _initialize() -> void:
	var ids: Array = Roster.ALL.map(func(d): return str(d.id))
	check(ids.size() == 21, "21 drivers")
	# The files.
	var files: Array = Array(DirAccess.get_files_at(DIR)).filter(func(f): return f.ends_with(".ogg") and f.contains("_to_"))
	check(files.size() == 1347, "%d relationship clips, not 1347" % files.size())
	var pairs := {}
	var re := RegEx.create_from_string("^chr_(.+)_(hit|attack|overtake|win|cheer)_to_(.+)_(\\d\\d)\\.ogg$")
	var bad := 0
	for f in files:
		var m := re.search(f)
		if m == null or not ids.has(m.get_string(1)) or not ids.has(m.get_string(3)) or m.get_string(1) == m.get_string(3):
			bad += 1
			print("  odd file ", f)
			continue
		var key := "%s>%s" % [m.get_string(1), m.get_string(3)]
		pairs[key] = true
		if load(DIR + f) == null:
			bad += 1
	check(bad == 0, "%d odd or broken files" % bad)
	check(pairs.size() == 97, "%d pairs, not 97" % pairs.size())
	# Every pair + moment is found.
	var found := 0
	for a in ids:
		for b in ids:
			for mo in MOMENTS:
				var n := DriverVoice.lines_about(a, mo, b).size()
				check(n == 0 or n == 3, "%s %s to %s: %d takes" % [a, mo, b, n])
				found += n
	check(found == 1347, "found %d of 1347 through DriverVoice" % found)
	print("ok   1347 clips, 97 pairs, all found and loading")
	# Half the time.
	var hits := 0
	for i in 4000:
		if DriverVoice.pick_target("chase", "hit", "amelia") == "amelia":
			hits += 1
	check(hits > 1800 and hits < 2200, "Chase hit by Amelia: %d of 4000 relationship lines" % hits)
	check(DriverVoice.pick_target("chase", "hit", "amelia", 1.0) == "amelia", "chance 1.0 always")
	print("ok   a fitting line about half the time (%d / 4000)" % hits)
	# No relationship line: unrelated, non-driver, yourself, nothing, a moment the pair lacks.
	for about in ["eliza", "wb_bulldogs", "chase", "", null, ["mr_e", "shen"]]:
		for i in 50:
			check(DriverVoice.pick_target("chase", "hit", about, 1.0) == "", "Chase about %s" % [about])
	check(DriverVoice.pick_target("noah", "cheer", "chase", 1.0) == "", "Noah has no cheer lines for Chase")
	var gone := Node.new()
	gone.free()
	check(DriverVoice.pick_target("chase", "hit", [gone], 1.0) == "", "a freed car")
	# Cars (their driver_id), and several related: random among them.
	var c1 := RCCar.new()
	c1.driver_id = "amelia"
	var c2 := RCCar.new()
	c2.driver_id = "vincenzo"
	var c3 := RCCar.new()
	c3.driver_id = "eliza"
	var seen := {}
	for i in 400:
		seen[DriverVoice.pick_target("chase", "win", [c1, c2, c3], 1.0)] = true
	check(seen.keys().size() == 2 and seen.has("amelia") and seen.has("vincenzo"), "Chase's win about Amelia or Vincenzo, never Eliza: %s" % [seen.keys()])
	print("ok   unrelated pairs, non-drivers and freed cars: normal lines; several related: random")
	# Never the same take twice in a row (DriverVoice's own pick, run directly).
	var v := DriverVoice.new()
	root.add_child(v)
	if v._player == null:
		v._ready()   # (in _initialize the root isn't running yet)
	var last := ""
	var repeats := 0
	for i in 60:
		v._next_ok = 0.0
		v._player.stop()
		v._say("chase", "hit", -1, "amelia")
		var now := str(v._last.get("chase_hit_to_amelia", ""))
		if now == last:
			repeats += 1
		last = now
	check(last.contains("chr_chase_hit_to_amelia_"), "played Chase's hit-by-Amelia lines (%s)" % last)
	check(repeats == 0, "%d repeats in a row" % repeats)
	v._player.stop()
	print("ok   never the same take twice in a row")
	c1.free()
	c2.free()
	c3.free()
	# The Demo.
	var cfg := ConfigFile.new()
	cfg.load("res://export_presets.cfg")
	var demos := 0
	for sec in cfg.get_sections():
		if not sec.begins_with("preset.") or sec.ends_with(".options"):
			continue
		var ex := str(cfg.get_value(sec, "exclude_filter", ""))
		var is_demo := str(cfg.get_value(sec, "name", "")).contains("Demo")
		for id in ids:
			var cut := ex.contains("assets/sfx/voice/chr/chr_%s_*_to_*" % id)
			if is_demo:
				check(cut != DEMO_SPEAKERS.has(id), "%s: %s's lines %s" % [cfg.get_value(sec, "name"), id, "cut" if cut else "kept"])
			else:
				check(not cut, "%s cuts %s's lines" % [cfg.get_value(sec, "name"), id])
		demos += 1 if is_demo else 0
	check(demos == 3, "3 Demo presets")
	print("ok   the Demo keeps the 8 playable drivers' lines")
	# The weapons tell the car who hit it.
	for f in ["foam_dart", "cold_shot", "water_balloon", "orbit_items", "seismic_slam", "race_tornado", "hammer_wave", "top_of_doom"]:
		var src := FileAccess.get_file_as_string("res://scripts/%s.gd" % f)
		check(src.contains("owner_car if is_instance_valid(") , "%s passes its owner" % f)
	var car_src := FileAccess.get_file_as_string("res://scripts/car.gd")
	check(car_src.count("DriverVoice.say(driver_id, \"hit\", -1, by)") == 2, "spin-outs and freezes say who")
	print("ok   weapons pass their owner")
	print("RELATIONSHIP TEST: ", "ok" if fails == 0 else "%d FAILED" % fails)
	quit(0 if fails == 0 else 1)
