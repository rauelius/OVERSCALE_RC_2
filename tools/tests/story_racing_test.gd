extends SceneTree
## Racing Story Mode (Oct 31): a run with Chase from a brand-new save, as a
## player (-- --no-dev): the opening and his intro play (stepped through with
## A), the first cup starts, a 4th place offers the cup again, a 2nd place
## opens Samantha's scenes and the boss race (one on one at the Merry Den
## Mall, Samantha in her own car), losing offers it again, winning unlocks
## her, then cups 2-5 the same way to the ending and STORY COMPLETE.
## Also: every scene has a picture and lines, and every speaker has a face
## or a name.
##   godot --headless --path . -s res://tools/tests/story_racing_test.gd -- --no-dev
## Prints PASS / FAIL lines and STORY_TEST_RESULT failed=N.

var fails := 0
var f := 0
var step := 0
var wait := 0


func _ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	var P := root.get_node_or_null("Players")
	if P:
		P.call("_ready")
	StoryRacing.reset("user://story_test.json")
	var cfg := ConfigFile.new()
	cfg.save(Roster.UNLOCKS)   # (nobody unlocked)
	Roster.DRIVERS = Roster._available()
	_ok(not Edition.is_dev(), "played as a player (not the developer build)")
	_ok(not Roster.is_available("samantha") and not Roster.is_available("snakes") and Roster.is_available("vincenzo"), "the five bosses start locked; the 7 starters are open (%d drivers)" % Roster.DRIVERS.size())
	# The data.
	var missing := []
	var faces := 0
	var t := FileAccess.get_file_as_string(StoryRacing.DATA)
	var all: Dictionary = (JSON.parse_string(t) as Dictionary).scenes
	for id in all:
		if StoryRacing.still(str(id)) == null or (all[id].lines as Array).is_empty():
			missing.append(id)
		for l in all[id].lines:
			var who := str(l[0])
			if StoryRacing.SPEAKERS.has(who):
				faces += 1
			elif not StoryRacing.ROLES.has(who):
				missing.append("%s (speaker %s)" % [id, who])
	_ok(all.size() == 147 and missing.is_empty(), "147 scenes (Nov 8: + Grey's 7, Mr. E's 5, Winona's 7; Nov 22 the bosses' openings; Nov 24 the 30 pre-cup vignettes), each with a picture, lines and known speakers (%d; missing: %s)" % [all.size(), missing])
	for d in Roster.ALL:
		if not StoryRacing.ending_of(str(d.id)).size() > 0:
			missing.append("ending " + str(d.id))
	_ok(missing.is_empty(), "every driver has an ending")
	Roster.choose(Roster.index_of("chase"))
	Garage.choose(Garage.index_of("chase_car"))
	RaceSetup.mode = "story"
	StoryRacing.begin("chase")


func _player() -> Node:
	return current_scene if current_scene and current_scene.name == "StoryPlayer" else null


func _press() -> void:
	var e := InputEventAction.new()
	e.action = "ui_accept"
	e.pressed = true
	root.push_input(e)
	var u := InputEventAction.new()
	u.action = "ui_accept"
	u.pressed = false
	root.push_input(u)


## (Nov 18 step; test fixed Nov 24, Rauel Q30) Story cups and boss races
## show Difficulty Select first: take the saved difficulty and go on.
func _difficulty() -> bool:
	if current_scene and current_scene.name == "DifficultySelect":
		current_scene.call("_go")
		return true
	return false


## Steps through the queue with A until the player leaves (or a choice card).
func _through(max_frames := 4000) -> bool:
	var sp := _player()
	if sp == null:
		return true
	var it: Dictionary = sp._items[sp._i] if sp._i >= 0 and sp._i < sp._items.size() else {}
	if it.has("choices"):
		return true
	if f % 3 == 0:
		_press()
	return false


func _process(_d: float) -> bool:
	f += 1
	wait += 1
	match step:
		0:
			if _player() and wait > 5:
				var q: Array = StoryRacing.queue
				_ok(q.size() == 10 and str(q[0].get("scene", "")) == "r_opening_01" and str(q[6].get("scene", "")) == "r_chase_01" and str(q[8].get("scene", "")) == "r_shop_01" and str(q[9].get("card", "")) == "INITIATE CUP", "the opening, Chase's intro, then the Initiate Cup card (%d items)" % q.size())
				step = 1
				wait = 0
		1:
			if _through():
				if _difficulty():
					pass
				elif current_scene and current_scene.name != "StoryPlayer":
					_ok(GrandPrix.active and GrandPrix.cup == 0 and RaceSetup.mode == "grand_prix", "A through it all: the Initiate Cup's first race (%s)" % current_scene.name)
					step = 2
					wait = 0
		2:
			if wait > 30:
				StoryRacing.after_cup(4)
				step = 3
				wait = 0
		3:
			if _player() and wait > 5:
				var q: Array = StoryRacing.queue
				_ok(q.size() == 1 and (q[0].choices as Array).size() == 2 and str(q[0].choices[0][1]) == "cup_again", "4th place: race the cup again (its START vignette, if any, again), or the menu")
				StoryRacing.after_cup(2)
				step = 4
				wait = 0
		4:
			if _player() and wait > 5:
				var q: Array = StoryRacing.queue
				_ok(str(q[0].get("scene", "")) == "r_boss_samantha_01" and str(q[2].get("card", "")) == "BOSS RACE", "2nd place: Samantha's two scenes, then the boss race card")
				step = 5
				wait = 0
		5:
			if _through():
				if _difficulty():
					wait = 0
				elif current_scene and current_scene.name != "StoryPlayer" and wait > 20:
					var rm := get_first_node_in_group("race_manager")
					var bots := 0
					var sam := false
					if rm:
						for r in rm.racers:
							if not r.player:
								bots += 1
								sam = sam or (r.car as RCCar).driver_id == "samantha"
					_ok(StoryRacing.boss_race and GrandPrix.track_id() == "meriden_square" and bots == 1 and sam, "the boss race: you and Samantha alone at the Merry Den Mall (%s, %d others)" % [GrandPrix.track_id(), bots])
					StoryRacing.after_boss(false)
					step = 6
					wait = 0
		6:
			if _player() and wait > 5:
				# (Nov 4) Her lost scene first, then the card.
				var q: Array = StoryRacing.queue
				_ok(str(q[0].get("scene", "")) == "r_boss_samantha_02_lost" and str(q[-1].get("card", "")) == "SAMANTHA WINS" and str(q[-1].choices[0][1]) == "boss" and not Roster.is_available("samantha"), "lost: her lost scene, then race her again (still locked)")
				StoryRacing.after_boss(true)
				step = 7
				wait = 0
		7:
			if _player() and wait > 5:
				var q: Array = StoryRacing.queue
				# (Nov 4) Her won scene first, then the cards.
				var cards := q.filter(func(x): return x.has("card")).map(func(x): return str(x.card))
				_ok(Roster.is_available("samantha") and str(q[0].get("scene", "")) == "r_boss_samantha_02_won" and cards == ["SAMANTHA BEATEN", "ASPIRANT CUP"] and int(StoryRacing.run().cup) == 1 and str(StoryRacing.run().stage) == "cup", "won: her won scene, Samantha unlocked in every mode, on to the Aspirant Cup")
				_ok(str(Roster.current().id) == "chase", "still driving Chase after the roster grew")
				# Cups 2 to 5.
				for c in range(1, 5):
					StoryRacing.boss_race = false
					StoryRacing._boss_beaten(c)
				step = 8
				wait = 0
		8:
			if _player() and wait > 5:
				var q: Array = StoryRacing.queue
				var ids := q.filter(func(x): return x.has("scene")).map(func(x): return str(x.scene))
				_ok(ids == ["r_boss_snakes_02_won", "r_end_chase_amelia_01", "r_end_chase_amelia_02", "r_end_chase_amelia_03"] and str(q[-1].card) == "STORY COMPLETE", "after the Elite Cup's boss: Snakes' won scene, Chase & Amelia's ending, then STORY COMPLETE (%s)" % [ids])
				var all5 := true
				for b in ["samantha", "olivia", "casandra", "wilson", "snakes"]:
					all5 = all5 and Roster.is_available(b)
				_ok(all5 and bool(StoryRacing.run().done), "all five bosses unlocked; the run is done")
				# (Nov 5) The secret drivers join only for cups won with Casandra or Vincenzo.
				_ok(not Roster.is_available("mr_e") and not Roster.is_available("grey"), "Chase's cups don't unlock the secret drivers")
				_ok(Roster.cup_won("chase") == "" and Roster.cup_won("casandra") == "mr_e" and Roster.is_available("mr_e") and Roster.cup_won("casandra") == "" and Roster.cup_won("vincenzo") == "grey", "a cup won with Casandra: Mr. E joins (once); with Vincenzo: Grey")
				step = 9
				wait = 0
		9:
			if _through():
				if current_scene and current_scene.name != "StoryPlayer" and wait > 10:
					_ok(not StoryRacing.active, "the story ends on the Racing menu (%s)" % current_scene.name)
					step = 10
		10:
			# A finished story, picked again: a new run (the opening and his intro
			# again: they play until the Initiate Cup is beaten, Nov 2).
			StoryRacing.begin("chase")
			var q: Array = StoryRacing.queue
			var ids := q.filter(func(x): return x.has("scene")).map(func(x): return str(x.scene))
			_ok(ids == StoryRacing.OPENING + ["r_chase_01", "r_chase_02", "r_shop_01"] and str(q[-1].card) == "INITIATE CUP" and int(StoryRacing.run().cup) == 0, "a finished story starts again: the opening, his intro, then the Initiate Cup (%s)" % [ids])
			# (Oct 31, Rauel) Coming back after closing the game: Amelia beat the
			# Initiate Cup and Samantha, so her card says so and she can carry on.
			StoryRacing._save = {}
			var f2 := FileAccess.open(StoryRacing.SAVE, FileAccess.WRITE)
			f2.store_string(JSON.stringify({"opening_seen": true, "runs": {"amelia": {"intro_seen": true, "cup": 1, "stage": "cup", "done": false}, "noah": {"intro_seen": true, "cup": 2, "stage": "boss", "done": false}}}))
			f2.close()
			StoryRacing._save = {}
			_ok(StoryRacing.progress_text("amelia") == "CUPS 1/5" and StoryRacing.progress_text("noah") == "BOSS: CASANDRA" and StoryRacing.progress_text("tyrone") == "", "driver select shows each story's progress (%s / %s)" % [StoryRacing.progress_text("amelia"), StoryRacing.progress_text("noah")])
			StoryRacing.begin("amelia")
			q = StoryRacing.queue
			_ok(q.size() == 1 and (q[0].choices as Array).map(func(c): return c[1]) == ["continue", "new"], "picking Amelia again asks: CONTINUE or NEW STORY")
			StoryRacing.next("continue")
			q = StoryRacing.queue
			_ok(q.size() == 1 and str(q[0].card) == "ASPIRANT CUP" and StoryRacing.then == "cup", "CONTINUE: on to the Aspirant Cup")
			StoryRacing.begin("noah")
			StoryRacing.next("continue")
			q = StoryRacing.queue
			_ok(str(q[0].get("scene", "")) == "r_boss_casandra_01" and StoryRacing.then == "boss", "a cup won before closing the game: CONTINUE goes straight to its boss (Casandra)")
			StoryRacing.begin("amelia")
			StoryRacing.next("new")
			q = StoryRacing.queue
			var has_intro := func(qq: Array) -> bool: return qq.any(func(x): return str(x.get("scene", "")) == "r_amelia_01")
			_ok(has_intro.call(q) and str(q[-1].card) == "INITIATE CUP" and int(StoryRacing.run().cup) == 0, "NEW STORY: her intro again, from the Initiate Cup")
			# (Nov 2, Rauel) Picked again before beating the Initiate Cup: her intro
			# plays again; after beating it (Aspirant Cup), it doesn't.
			StoryRacing.begin("amelia")
			if StoryRacing.queue.size() == 1 and StoryRacing.queue[0].has("choices"):
				StoryRacing.next("continue")
			_ok(has_intro.call(StoryRacing.queue), "Initiate Cup not beaten: her intro plays every time she's picked")
			StoryRacing.run().cup = 1
			StoryRacing.begin("amelia")
			if StoryRacing.queue.size() == 1 and StoryRacing.queue[0].has("choices"):
				StoryRacing.next("continue")
			_ok(not has_intro.call(StoryRacing.queue), "Initiate Cup beaten: no intro")
			cfg_cleanup()
			print("STORY_TEST_RESULT failed=%d" % fails)
			quit(fails)
	if f > 60 * 120:
		_ok(false, "timed out at step %d" % step)
		print("STORY_TEST_RESULT failed=%d" % fails)
		quit(fails + 1)
	return false


func cfg_cleanup() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Roster.UNLOCKS))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(StoryRacing.SAVE))
