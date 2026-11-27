extends SceneTree
## (Nov 25, 2026) The Basher Park Story's stage 2 and the help, headless
## (--no-dev). Each case loads a park with the missions before it marked done:
## - airport m1: the guidance (beam, NEXT line with the distance, the drawn
##   arrow when he's off screen), the pause help's Story text, Spark Powers
##   off by default;
## - high school m4 (S-C-A-L-E): Spark Powers lights the five letters;
## - East Haven m2: Rob-E is his car; the five NO RC DRIVING signs;
## - Meriden Skatepark boss: T-Henny's competition (a competition run), Gold
##   above him: T-Henny joins, his won lines, the ending, page bpv_03;
## - Cheshire m4: Grey's competition, lost: his lost lines, then the run again;
## - the Estate boss: Sliver drives, outscore 50,000: the Vice Dean joins,
##   page bpv_08, then the park list;
## - Career's gap list in Free Play's pause help (left / right).
##   godot --headless --fixed-fps 60 --path . -s res://tools/tests/basher_story2_test.gd -- --no-dev
const BC := preload("res://scripts/stunt/basher_career.gd")
var fails := 0
var t := 0
var cases := ["airport:m1", "high_school:m4", "east_haven:m2", "meriden_skatepark:boss", "cheshire_skatepark:m4", "twain:boss"]
var ci := -1
var park: BasherStoryPark
var step := 0
var wait := 0
var saved_unlocks := ""
var lines_seen: Array = []
var comps := 0


## Ends of the boss cases, seen from the story's state (the park scene goes).
func _watch() -> bool:
	match str(cases[ci]):
		"meriden_skatepark:boss":
			if step == 3 and BasherStory.then == "park:east_haven":
				check(BasherStory.finished("meriden_skatepark") and _unlocked("thenny"), "Meriden: T-Henny joins, the park is finished")
				check(lines_seen.has("basher/meriden_skatepark_boss_after_01"), "Meriden: his won lines")
				check(BasherStory.queue.size() == 1 and str(BasherStory.queue[0].scene) == "bpv_03", "Meriden: page bpv_03, then East Haven")
				_next_case()
				return true
		"cheshire_skatepark:m4":
			if step == 3 and comps >= 2:
				check(lines_seen.has("basher/cheshire_skatepark_boss_lost_01"), "Cheshire: Grey's lost lines, then the competition again")
				BasherStory.comp_mission = ""
				_next_case()
				return true
		"twain:boss":
			if step == 3 and BasherStory.then == "list" and BasherStory.queue.size() >= 1:
				check(str(BasherStory.queue[0].scene) == "bpv_08" and _unlocked("vice_dean"), "the Estate: won, the Vice Dean joins, page bpv_08")
				_next_case()
				return true
	return false


func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	BasherStory.save_path = "user://basher_story2_test.json"
	BasherStoryPark.test_fast = true
	if FileAccess.file_exists(Roster.UNLOCKS):
		saved_unlocks = FileAccess.get_file_as_string(Roster.UNLOCKS)
	Roster.choose(Roster.index_of("chase"))
	Garage.choose(0)
	_next_case()


func _next_case() -> void:
	ci += 1
	if ci >= cases.size():
		_free_play()
		return
	if FileAccess.file_exists(BasherStory.save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(BasherStory.save_path))
	BasherStory.reload_save()
	BasherStory.driver = "chase"
	var pk := str(cases[ci]).get_slice(":", 0)
	var mid := str(cases[ci]).get_slice(":", 1)
	for p in BasherStory.ORDER:
		if p == pk:
			break
		BasherStory.park_rec(str(p))["finished"] = true
	var r := BasherStory.park_rec(pk)
	for m: Dictionary in BasherStoryPark.PARKS[pk].missions:
		if str(m.id) == mid:
			break
		(r.done as Array).append(str(m.id))
	park = null
	step = 0
	comps = 0
	lines_seen = []
	BasherStory.play_park(pk)


func _process(_d: float) -> bool:
	t += 1
	if wait > 0:
		wait -= 1
		return false
	if ci >= cases.size():
		return _free_tick()
	if park and is_instance_valid(park):
		for f in park.lines_played:
			if not f in lines_seen:
				lines_seen.append(f)
	if _watch():
		return false
	if park == null or not is_instance_valid(park):
		park = current_scene.find_child("BasherStoryPark", true, false) as BasherStoryPark if current_scene else null
		return t > 60000 and _end()
	if park.in_comp:
		return _comp_tick()
	if not park._hooked or park.state == "talk":
		return false
	if park.state == "choose":
		park._choose_stay(false)   # (Nov 27: "hang out or move on?": move on)
		return false
	match str(cases[ci]):
		"airport:m1":
			_airport()
		"high_school:m4":
			_letters()
		"east_haven:m2":
			_signs()
		"meriden_skatepark:boss", "cheshire_skatepark:m4":
			_boss_comp()
		"twain:boss":
			_duel()
	return false


func _giver_pos() -> Vector3:
	var m := park._next_mission()
	var a: Node3D = park.actors.get(str((m.cast[0] as Array)[0]))
	return a.global_position


func _drive_to_giver() -> void:
	var c := park.car()
	c.global_position = _giver_pos() + Vector3(4, 0.6, 0)
	c.velocity = Vector3.ZERO


func _airport() -> void:
	match step:
		0:
			wait = 10
			step = 1
		1:
			check(park._beam.visible and park._next_panel.visible and park._next.text.begins_with("NEXT: T-HENNY") and park._next.text.ends_with(" m"), "guidance: beam and NEXT line (%s)" % park._next.text)
			check(not BasherHelp.spark_on, "Spark Powers off to start")
			var h := park.help()
			check(str(h.lines[0]).contains("T-Henny") and str(h.lines).contains("Loading Dock Gap"), "pause help: who, where, the gap's how-to (%s)" % str(h.lines[0]))
			# Face away from him: the arrow shows.
			var c := park.car()
			c.look_at(c.global_position - (_giver_pos() - c.global_position).normalized() * 10.0 + Vector3(0, 0, 0.01), Vector3.UP)
			wait = 20
			step = 2
		2:
			check(park._arrow_root.visible or park._beam.visible, "guidance: the arrow when he's off screen (%s)" % park._arrow_root.visible)
			var help := park.sm.get("help") as BasherHelp
			check(help != null and str(help.pause_extra()[0]) == "Spark Powers: Off", "the pause menu's Spark Powers button")
			_next_case()


func _letters() -> void:
	match step:
		0:
			_drive_to_giver()
			step = 1
		1:
			check(park.mission_id == "m4" and park.state == "active", "high school m4 running")
			BasherStory.comp_mission = ""
			BasherHelp.spark_on = true
			wait = 30
			step = 2
		2:
			var help := park.sm.get("help") as BasherHelp
			var placed := park.goal_points().size()
			var shown := help._marks.filter(func(m): return m.visible).size()
			check(placed == 5 and shown >= 4, "Spark Powers: five letters marked, those within 150 m showing (%d, %d)" % [placed, shown])
			check(park.goal_line() == "S-C-A-L-E: 0 OF 5", "NEXT line: %s" % park.goal_line())
			BasherHelp.spark_on = false
			_next_case()


func _signs() -> void:
	match step:
		0:
			check(park.actors.has("rob_e") and not (park.actors.rob_e is StoryActor), "East Haven: Rob-E is his car")
			_drive_to_giver()
			step = 1
		1:
			check(park.lines_played.any(func(f): return str(f).begins_with("basher/east_haven_m2_before")), "East Haven m2: the lines")
			for k in 5:
				park.sm.call("object_done", "sign_%d" % (k + 1))
			step = 2
		2:
			check("m2" in BasherStory.park_rec("east_haven").done, "East Haven m2: five signs, done")
			_next_case()


func _boss_comp() -> void:
	match step:
		0:
			_drive_to_giver()
			step = 1
		_:
			pass   # (the lines, then the competition loads; _watch sees the end)


func _comp_tick() -> bool:
	var sm := park.sm
	if not bool(sm.get("running")):
		return false
	comps += 1
	if comps > 1 and str(cases[ci]) == "cheshire_skatepark:m4":
		step = 3
		return false
	check(str(sm.get("mode")) == "competition", "%s: the competition run" % cases[ci])
	var won := str(cases[ci]) == "meriden_skatepark:boss"
	if not won:
		check(BC.boss_of("cheshire_skatepark", "chase") == "grey", "Cheshire: Grey on the board")
	sm.set("score", 36000 if won else 30000)
	BasherStory.comp_done(park.park, int(sm.get("score")), BC.medal_for(park.park, int(sm.get("score"))))
	step = 3
	park = null
	BasherStory.back_to_park()
	return false


func _duel() -> void:
	match step:
		0:
			_drive_to_giver()
			step = 1
		1:
			check(park.state == "active" and park._sliver != null and park._sliver.bot, "the Estate: Sliver drives")
			wait = 120
			step = 2
		2:
			check(park.rival_score > 0.0 and park.goal_line().begins_with("YOU"), "the Estate: his score climbs (%s)" % park.goal_line())
			park.sm.set("score", 51000)
			park.attempt_left = 0.05
			step = 3
		_:
			pass


func _unlocked(id: String) -> bool:
	var cfg := ConfigFile.new()
	cfg.load(Roster.UNLOCKS)
	return bool(cfg.get_value("drivers", id, false))


# Free Play's pause help: the gap list.
var free_step := 0
var free_sm: Node


func _free_play() -> void:
	BasherStory.active = false
	BasherStory.park_id = ""
	BC.stop()
	RaceSetup.mode = "basher"
	change_scene_to_file("res://scenes/basher/high_school.tscn")


func _free_tick() -> bool:
	if free_sm == null:
		free_sm = current_scene.find_child("StuntManager", true, false) if current_scene else null
		if free_sm == null:
			for n in current_scene.find_children("*", "", true, false) if current_scene else []:
				if n.is_in_group("stunt_manager"):
					free_sm = n
		return t > 70000 and _end()
	var help := free_sm.get("help") as BasherHelp
	if help == null or not bool(free_sm.get("running")):
		return false
	check(help.story() == null and help._list.has("Fountain Gap") and help._list.size() == 4, "Free Play: the high school's 4 gaps listed (%s)" % [help._list])
	check(not BasherHelp.gap_info("Fountain Gap").is_empty() and (BasherHelp.gap_info("Fountain Gap").how as Array).size() >= 3, "the Fountain Gap's how-to")
	var all := true
	for g in get_nodes_in_group("stunt_gaps"):
		if BasherHelp.gap_info(str(g.get("gap_name"))).is_empty():
			all = false
	check(all, "every gap here has a how-to")
	return _end()


func _end() -> bool:
	print("BASHER STORY 2 TEST: ", "ok" if fails == 0 else "%d failed" % fails)
	BasherStoryPark.test_fast = false
	if FileAccess.file_exists(BasherStory.save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(BasherStory.save_path))
	if saved_unlocks != "":
		var f := FileAccess.open(Roster.UNLOCKS, FileAccess.WRITE)
		f.store_string(saved_unlocks)
	quit(0 if fails == 0 else 1)
	return true
