extends SceneTree
## (Nov 25, 2026) The Basher Park Story, stage 1, run headless (--no-dev):
## - the data: 505 lines (Nov 26: the new faces; Nov 27: 36 hang-out lines), every voice there, every page's panel split inside
##   its lines, every park's clips in its clip set, the comic pages and the
##   opening stills there;
## - Career's three bosses (T-Henny, Grey, the Vice Dean);
## - the story: the opening queued for a new driver, then the airport with
##   only the hangar open (doors shut), each mission in order (driving up
##   plays the lines with the car held, a gap / a score attempt / the
##   letters), the doors open after mission 3, the ending, then the high
##   school; there mission 1 to 4 and the ending queue page bpv_01 and the
##   mall; saved after each mission (quitting mid-park resumes there).
##   godot --headless --fixed-fps 60 --path . -s res://tools/tests/basher_story_test.gd -- --no-dev
const BC := preload("res://scripts/stunt/basher_career.gd")
var fails := 0
var t := 0
var phase := "airport"
var park: BasherStoryPark
var step := 0
var wait := 0
var held_ok := true


func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	BasherStory.save_path = "user://basher_story_test.json"
	if FileAccess.file_exists(BasherStory.save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(BasherStory.save_path))
	BasherStory.reload_save()
	BasherStoryPark.test_fast = true
	_data_checks()
	Roster.choose(Roster.index_of("chase"))
	Garage.choose(0)
	# A new driver: the opening first.
	BasherStory.active = true
	BasherStory.driver = "chase"
	check(not bool(BasherStory.run().get("opening", false)), "a new driver hasn't seen the opening")
	BasherStory.queue = []
	for s in BasherStory.OPENING:
		BasherStory.queue.append({"scene": s})
	BasherStory.then = "after_opening"
	BasherStory.next()   # (as if the player watched it)
	check(bool(BasherStory.run().get("opening", false)) and BasherStory.park_id == "airport", "after the opening: the airport")


func _data_checks() -> void:
	var m := BasherStory.moments()
	var n := 0
	var missing := 0
	for k in m:
		for l in m[k]:
			n += 1
			if not ResourceLoader.exists(BasherStoryPark.VOICE % str(l[3])):
				missing += 1
	check(n == 505, "505 lines (%d)" % n)
	check(missing == 0, "every line has its voice (%d missing)" % missing)
	for pg in BasherStory.PANEL_STARTS:
		var lines: int = (m.get(pg, []) as Array).size()
		var st: Array = BasherStory.PANEL_STARTS[pg]
		check(lines > 0 and int(st[-1]) < lines and BasherStory.still(pg) != null and BasherStory.still(pg).get_width() == 3840, "%s: %d lines, panels from %s, the page there" % [pg, lines, st])
	for s in BasherStory.OPENING:
		check(BasherStory.still(s) != null and (m.get(s, []) as Array).size() > 0, "%s: still and lines" % s)
	check((m.get("bp_opening_04", []) as Array).size() > 2 and str(m.bp_opening_04[2][2]).contains("THE car"), "the name card's line is 'THE car' (%s)" % str(m.get("bp_opening_04", [[], [], ["", "", ""]])[2][2]))
	for p in BasherStoryPark.PARKS:
		var d: Dictionary = BasherStoryPark.PARKS[p]
		var lib := load(str(d.clips)) as AnimationLibrary
		var groups: Array = (d.missions as Array).duplicate()
		groups.append(d.opt)
		var bad: Array = []
		for g: Dictionary in groups:
			for k in ["before", "after"]:
				for id in g.get(k, {}):
					for c in g[k][id]:
						if not lib.has_animation(StoryActor.key(str(c))):
							bad.append(c)
			for k2 in ["before", "after"]:
				var mo := "%s_%s_%s" % [p, str(g.get("id", "opt")), k2]
				if k2 == "before" or g.has("after"):
					if BasherStory.lines(mo).is_empty():
						bad.append(mo)
		# (Nov 26) The bonus's miss / done clips and lines, and the cameo's.
		for c in d.opt.get("miss", []):
			if not lib.has_animation(StoryActor.key(str(c))):
				bad.append(c)
		for id in d.opt.get("done", {}):
			for c in d.opt.done[id]:
				if not lib.has_animation(StoryActor.key(str(c))):
					bad.append(c)
		if d.opt.has("miss") and (BasherStory.lines("%s_opt_miss" % p).size() != (d.opt.miss as Array).size() or BasherStory.lines("%s_opt_done" % p).is_empty()):
			bad.append("%s_opt_miss/done" % p)
		var cam: Dictionary = d.get("cameo", {})
		var n_cam := 0
		for id in cam.get("clips", {}):
			for c in cam.clips[id]:
				n_cam += 1
				if not str(c).begins_with("car:") and not lib.has_animation(StoryActor.key(str(c))):
					bad.append(c)
		if cam.is_empty() or BasherStory.lines("%s_cameo" % p).size() != n_cam:
			bad.append("%s_cameo (%d clips)" % [p, n_cam])
		check(bad.is_empty() and lib.has_animation(StoryActor.key(StoryActor.IDLE)), "%s: every clip in its set, every moment voiced %s" % [p, bad])
	# Career's three bosses (Rauel, Nov 25).
	check(BC.BOSS_PARKS == {"meriden_skatepark": "thenny", "cheshire_skatepark": "grey", "twain": "vice_dean"}, "Career's bosses: T-Henny, Grey, the Vice Dean")
	check(BC.boss_score("cheshire_skatepark") == 48000 and BC.boss_score("twain") == 67200, "Grey 48,000, the Vice Dean 67,200")


func _process(_d: float) -> bool:
	t += 1
	if wait > 0:
		wait -= 1
		return false
	if park == null or not is_instance_valid(park):
		park = current_scene.find_child("BasherStoryPark", true, false) as BasherStoryPark if current_scene else null
		if park == null:
			return t > 6000 and _end()
		step = 0
		wait = 30
		return false
	if not park._hooked:
		return false   # (the countdown first)
	if park.state == "talk":
		held_ok = held_ok and not park.car().controls_enabled
		return false
	# (Nov 27, Rauel) After a park's ending its giver asks: hang out here or
	# move on. The airport tries hanging out first, then moves on.
	if park.state == "choose":
		if park.park == "airport" and not has_meta("hung"):
			check(park.lines_played.has("basher/airport_stay_ask_01") and not park.car().controls_enabled, "airport: after the ending T-Henny asks: hang out or move on (car held)")
			set_meta("hung", true)
			park._choose_stay(true)
			return false
		if park.park == "airport":
			check(park.lines_played.has("basher/airport_stay_again_01"), "airport: back at T-Henny, he asks again")
		park._choose_stay(false)
		return false
	if park.park == "airport" and park._hanging and park.state == "idle":
		var g: Node3D = park.actors.get(park._stay_giver)
		var c := park.car()
		if not has_meta("idle_seen"):
			set_meta("idle_seen", true)
			wait = 5   # (the marker line updates on the next physics frame)
			return false
		if not has_meta("back"):
			set_meta("back", true)
			check(BasherStory.finished("airport") and park.lines_played.has("basher/airport_stay_hang_01"), "airport: hanging out: the park counts as done (saved)")
			check(park._next.text.begins_with("NEXT SPOT") and park.car().controls_enabled, "airport: hanging out: free to drive, 'NEXT SPOT: TALK TO T-HENNY' (%s)" % park._next.text)
			c.global_position = g.global_position + Vector3(40, 0.6, 0)
			c.velocity = Vector3.ZERO
			wait = 10
		else:
			c.global_position = g.global_position + Vector3(4, 0.6, 0)
			c.velocity = Vector3.ZERO
		return false
	match park.park:
		"airport":
			return _airport()
		"high_school":
			return _school()
	return false


## Drives the car up to the next giver.
func _drive_to_giver() -> void:
	var m := park._next_mission()
	if m.is_empty():
		return
	var a: StoryActor = park.actors.get(str((m.cast[0] as Array)[0]))
	var c := park.car()
	c.global_position = a.global_position + Vector3(4, 0.6, 0)
	c.velocity = Vector3.ZERO


func _gap(name_: String) -> void:
	for g in get_nodes_in_group("stunt_gaps"):
		if str(g.get("gap_name")) == name_:
			park._on_gap(park.car(), g)
			return


func _airport() -> bool:
	match step:
		0:
			check(park._doors.size() == 2, "airport: the hangar doors are shut")
			check(park.actors.has("thenny") and park.actors.has("snakes") and park.actors.size() == 2, "airport: T-Henny is there, and Snakes (the cameo)")
			check(park._marker.visible, "airport: his marker is up")
			_drive_to_giver()
			step = 1
		1:
			check(park.state == "active" and park.mission_id == "m1" and held_ok, "airport m1: his lines played with the car held, then the mission")
			check(park.lines_played.has("basher/airport_m1_before_01"), "airport m1: his voice lines")
			_gap("Loading Dock Gap")
			step = 2
		2:
			check("m1" in BasherStory.park_rec("airport").done, "airport m1: the Loading Dock Gap done and saved")
			_drive_to_giver()
			step = 3
		3:
			check(park.state == "active" and park.mission_id == "m2" and park.attempt_left > 100.0, "airport m2: a 2-minute score attempt")
			park.attempt_left = 0.05
			wait = 10
			step = 4
		4:
			check(park.state == "idle" and not "m2" in BasherStory.park_rec("airport").done, "airport m2: time ran out, not done")
			wait = 20
			step = 40
		40:
			check(park.state == "idle", "airport m2: no restart while still by him")
			park.car().global_position += Vector3(30, 0, 0)   # (drive off...)
			wait = 10
			step = 41
		41:
			_drive_to_giver()   # (...and back)
			step = 5
		5:
			check(park.state == "active" and park.mission_id == "m2", "airport m2: the retry starts straight away")
			park.sm.set("score", 5200)
			step = 6
		6:
			check("m2" in BasherStory.park_rec("airport").done, "airport m2: 5,000 done")
			_drive_to_giver()
			step = 7
		7:
			park.sm.set("score", 15500)
			step = 8
		8:
			check("m3" in BasherStory.park_rec("airport").done, "airport m3: 15,000 done")
			wait = 280
			step = 9
		9:
			check(absf(park._doors[0].global_position.z) > 50.0, "airport m3: the doors rolled open (%.1f)" % park._doors[0].global_position.z)
			check(park.actors.has("thenny") and park.actors.thenny.global_position.x > -30.0, "airport m4: T-Henny moved out to the apron")
			_drive_to_giver()
			step = 10
		10:
			var shown := 0
			for n in current_scene.find_children("*", "StuntPickup", true, false):
				if (n as StuntPickup).kind == "letter" and n.visible:
					shown += 1
			check(park.mission_id == "m4" and shown == 5, "airport m4: the five letters show (%d)" % shown)
			for ch in "SCALE":
				(park.sm.get("letters") as Array).append(ch)
			step = 11
		11:
			# The ending plays, then the next park (no page after the airport).
			if BasherStory.park_id == "high_school":
				check(BasherStory.finished("airport"), "airport: finished, saved; the high school loads")
				park = null
				step = 0
	return false


func _school() -> bool:
	match step:
		0:
			check(park.actors.has("vice_dean") and park.actors.has("thenny"), "high school m1: the Vice Dean and T-Henny")
			_drive_to_giver()
			step = 1
		1:
			check(park.lines_played.has("basher/high_school_m1_before_01"), "high school m1: the pop quiz plays")
			_gap("Fountain Gap")
			step = 2
		2:
			_drive_to_giver()
			step = 3
		3:
			_gap("Bus Roof Transfer")
			step = 4
		4:
			_drive_to_giver()
			step = 5
		5:
			park.sm.set("score", 15500)
			step = 6
		6:
			check(park._opt_open() and park.actors.has("thenny"), "high school: after m3 the optional opens (T-Henny at the field)")
			# Quit and come back: m4 is where it resumes.
			check(BasherStory.park_rec("high_school").done == ["m1", "m2", "m3"], "high school: m1-m3 saved")
			_drive_to_giver()
			step = 7
		7:
			for ch in "SCALE":
				(park.sm.get("letters") as Array).append(ch)
			step = 8
		8:
			# The ending, then page bpv_01 and the mall.
			if BasherStory.then == "park:mall":
				check(BasherStory.queue.size() == 1 and str(BasherStory.queue[0].scene) == "bpv_01", "high school: page bpv_01 queued, then the mall")
				return _end()
	return false


func _end() -> bool:
	print("BASHER STORY TEST: ", "ok" if fails == 0 else "%d failed" % fails)
	BasherStoryPark.test_fast = false
	if FileAccess.file_exists(BasherStory.save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(BasherStory.save_path))
	quit(0 if fails == 0 else 1)
	return true
