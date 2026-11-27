extends SceneTree
## (Nov 26, 2026) The Basher Park Story's new faces, headless (--no-dev):
## - the Airport after mission 3: Noah (the bonus) under the blue beam, his
##   car parked by him, Snakes (the cameo) with his mop; the pause help's
##   "Bonus" line; the cameo's 5 lines, saved; the bonus taken, a bail near
##   the Jet Fuel Jump plays one miss line (no stop, then the 20 s wait), the
##   gap landed, Noah stays for his "done" line, once; the car models' noses
##   (T-Henny's parked car, turned round);
## - Orange after mission 1: Rob-E's cameo (his car, the talk box says
##   "Rob-E", his moves); Tyrone's bonus;
## - Meriden after mission 1: Eliza & Shen, the beam between them; Vincenzo
##   with his phone;
## - the High School: Tyrone's flyers show on "take a flyer";
## - the park list's "Bonus (Noah)".
##   godot --headless --fixed-fps 60 --path . -s res://tools/tests/basher_story3_test.gd -- --no-dev
var fails := 0
var t := 0
var cases := ["airport:m4", "orange:m2", "meriden_skatepark:m2", "high_school:m1"]
var ci := -1
var park: BasherStoryPark
var step := 0
var wait := 0
var saved_unlocks := ""


func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	BasherStory.save_path = "user://basher_story3_test.json"
	BasherStoryPark.test_fast = true
	if FileAccess.file_exists(Roster.UNLOCKS):
		saved_unlocks = FileAccess.get_file_as_string(Roster.UNLOCKS)
	Roster.choose(Roster.index_of("chase"))
	Garage.choose(0)
	check(BasherStoryPark.opt_givers("airport") == "Noah" and BasherStoryPark.opt_givers("meriden_skatepark") == "Eliza & Shen"
		and BasherStoryPark.opt_givers("mall") == "Chase & Amelia" and BasherStoryPark.opt_givers("twain") == "St. Germain",
		"the park list's bonus givers (%s, %s)" % [BasherStoryPark.opt_givers("meriden_skatepark"), BasherStoryPark.opt_givers("mall")])
	_next_case()


func _next_case() -> void:
	ci += 1
	if ci >= cases.size():
		_end()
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
	BasherStory.play_park(pk)


func _process(_d: float) -> bool:
	t += 1
	if t > 90000:
		check(false, "timed out in %s, step %d" % [cases[ci], step])
		return _end()
	if wait > 0:
		wait -= 1
		return false
	if ci >= cases.size():
		return true
	if park == null or not is_instance_valid(park):
		park = current_scene.find_child("BasherStoryPark", true, false) as BasherStoryPark if current_scene else null
		wait = 30
		return false
	if not park._hooked or park.state == "talk":
		return false
	if park.state == "choose":
		park._choose_stay(false)   # (Nov 27: "hang out or move on?": move on)
		return false
	match str(cases[ci]):
		"airport:m4":
			_airport()
		"orange:m2":
			_orange()
		"meriden_skatepark:m2":
			_meriden()
		"high_school:m1":
			_school()
	return false


func _go_to(id: String) -> void:
	var a: Node3D = park.actors.get(id)
	var c := park.car()
	c.global_position = a.global_position + Vector3(4, 0.6, 0)
	c.velocity = Vector3.ZERO


func _away() -> void:
	var c := park.car()
	c.global_position = Vector3(0, 30, 300)
	c.velocity = Vector3.ZERO


func _prop(id: String) -> Node3D:
	var a: Node = park.actors.get(id)
	return a.find_child("StoryProp", true, false) as Node3D if a else null


func _airport() -> void:
	match step:
		0:
			check(park.actors.has("noah") and park.actors.has("snakes") and park.actors.has("thenny"), "airport: Noah (the bonus), Snakes (the cameo) and T-Henny")
			check(park._opt_open(), "airport: the bonus is open on the first run (mission 4 next)")
			park._marker_tick()
			check(park._beam2.visible and park._beam2.global_position.distance_to(park.actors.noah.global_position + Vector3(0, 20, 0)) < 0.5, "airport: the blue beam over Noah")
			check(park._beam.visible and park.actors.thenny.global_position.distance_to(park._beam.global_position - Vector3(0, 30, 0)) < 0.5, "airport: the orange beam over T-Henny too")
			check(park._cars.has("noah") and park._cars.has("snakes") and not park._cars.has("thenny"), "airport: Noah's and Snakes' cars parked by them")
			var c: Node3D = park._cars.get("noah")
			check(c != null and c.global_position.distance_to(park.actors.noah.global_position) < 4.5, "airport: Noah's car ~3 m from him")
			check(_prop("snakes") != null and _prop("snakes").visible, "airport: Snakes holds his mop")
			# (Rob-E's fix) every car model inside its holder is turned round.
			var tc: Node3D = null
			for p in park._props:
				if is_instance_valid(p) and not park._cars.values().has(p):
					tc = p
			check(tc != null and absf((tc.get_child(0) as Node3D).rotation.y - PI) < 0.01, "airport: T-Henny's parked car model turned round (nose to +Z of its holder)")
			var h: Dictionary = park.help()
			check(" ".join(h.lines).contains("Bonus: Noah, by the fuel truck on the apron"), "airport: the pause help's Bonus line (%s)" % str(h.lines[-1]))
			_go_to("snakes")
			step = 1
		1:
			if BasherStory.cameo_heard("airport"):
				check(park.lines_played.has("basher/airport_cameo_05") and park.lines_played.has("basher/airport_cameo_01"), "airport: Snakes' 5 cameo lines played, then saved")
				_away()
				step = 2
				wait = 20
		2:
			_go_to("snakes")
			step = 3
			wait = 30
		3:
			check(park.state == "idle" and park.lines_played.count("basher/airport_cameo_01") == 1, "airport: back at Snakes, he just idles (Q4)")
			_go_to("noah")
			step = 4
		4:
			if park.state == "active" and park.mission_id == "opt":
				check(park.lines_played.has("basher/airport_opt_before_03"), "airport: Noah's bonus lines, then the bonus")
				# A bail far from the gap: nothing.
				_away()
				park.car().bailed.emit()
				check(not park.lines_played.has("basher/airport_opt_miss_01"), "airport: a bail far from the Jet Fuel Jump: no miss line")
				var gp: Node = park.mission_gaps()[0]
				park.car().global_position = BasherHelp.zone_center(gp, "landing") + Vector3(3, 1, 0)
				park.car().bailed.emit()
				check(park.lines_played.has("basher/airport_opt_miss_01") and park.state == "active" and park.car().controls_enabled, "airport: a bail near it: Noah's miss line, no stop")
				check(park._box.visible, "airport: in the talk box")
				park.car().bailed.emit()
				check(not park.lines_played.has("basher/airport_opt_miss_02"), "airport: a second bail at once: no line (the 20 s wait)")
				park._miss_cool = 0.0
				park.car().bailed.emit()
				check(park.lines_played.has("basher/airport_opt_miss_02"), "airport: after the wait: his other miss line")
				for g in get_nodes_in_group("stunt_gaps"):
					if str(g.get("gap_name")) == "Jet Fuel Jump":
						park._on_gap(park.car(), g)
				step = 5
		5:
			if park.state == "idle" and bool(BasherStory.park_rec("airport").opt):
				check(park.lines_played.has("basher/airport_opt_after_02"), "airport: the bonus done, his after lines")
				check(park.actors.has("noah") and not park._beam2.visible, "airport: Noah stays, his beam's off")
				_go_to("noah")
				step = 6
		6:
			if park.lines_played.has("basher/airport_opt_done_01"):
				_away()
				step = 7
				wait = 20
		7:
			_go_to("noah")
			step = 8
			wait = 40
		8:
			check(park.lines_played.count("basher/airport_opt_done_01") == 1, "airport: his done line once this visit")
			_next_case()


func _orange() -> void:
	match step:
		0:
			check(park.actors.has("tyrone") and park._opt_open(), "Orange: Tyrone's bonus open after mission 1 (Olivia & Grey busy)")
			check(park.actors.has("rob_e") and not park._cars.has("rob_e"), "Orange: Rob-E (the cameo) is his car, no second car")
			_go_to("rob_e")
			step = 1
		1:
			if BasherStory.cameo_heard("orange"):
				check(park.lines_played.has("basher/orange_cameo_05"), "Orange: Rob-E's 5 cameo lines")
				check(park._text.text.begins_with("Rob-E:"), "Orange: the talk box says 'Rob-E' (%s)" % park._text.text.left(10))
				_next_case()


func _meriden() -> void:
	match step:
		0:
			check(park.actors.has("shen") and park.actors.has("eliza") and park._opt_open(), "Meriden: Eliza & Shen's bonus open after mission 1")
			park._marker_tick()
			var mid: Vector3 = (park.actors.shen.global_position + park.actors.eliza.global_position) / 2.0
			check(park._beam2.visible and Vector2(park._beam2.global_position.x, park._beam2.global_position.z).distance_to(Vector2(mid.x, mid.z)) < 0.5, "Meriden: the blue beam between them")
			check(park._cars.has("shen") and park._cars.has("eliza"), "Meriden: both their cars")
			check(park.actors.has("vincenzo") and _prop("vincenzo") != null and _prop("vincenzo").visible, "Meriden: Vincenzo (the cameo) with his phone")
			_next_case()


func _school() -> void:
	match step:
		0:
			check(park.actors.has("tyrone") and _prop("tyrone") != null and not _prop("tyrone").visible, "High School: Tyrone, his flyers hidden")
			_go_to("tyrone")
			step = 1
		1:
			if BasherStory.cameo_heard("high_school"):
				check(_prop("tyrone").visible, "High School: the flyers showed on 'take a flyer'")
				_next_case()


func _end() -> bool:
	if FileAccess.file_exists(BasherStory.save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(BasherStory.save_path))
	if saved_unlocks != "":
		var f := FileAccess.open(Roster.UNLOCKS, FileAccess.WRITE)
		f.store_string(saved_unlocks)
	print("BASHER STORY 3 TEST: %s" % ("ok" if fails == 0 else "%d FAILED" % fails))
	quit(1 if fails else 0)
	return true
