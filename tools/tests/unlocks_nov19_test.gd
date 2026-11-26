extends SceneTree
## (Nov 19, Rauel) T-Henny, the Vice Dean and St. Germain can be unlocked:
## - Basher Career: T-Henny on Meriden Skatepark's leaderboard (just under
##   gold), joins with gold; the Vice Dean on Cheshire Circuit's, joins when
##   you finish above him; old saves count; their boss songs in the run;
## - St. Germain: his race (since Nov 23 the Penultimate Challenge) once Racing's, BattlesVille's and
##   Wheel-Ball's stories and the Basher Career are done; his race at
##   Wadsworth Museum to "The Seat of Earth"; win: he joins;
## - the Finale: the Basher Career instead of the dropped Basher Park Story.
## Run: godot --headless -s tools/tests/unlocks_nov19_test.gd
## (Backs up and restores user://unlocks.cfg.)
const BC := preload("res://scripts/stunt/basher_career.gd")
const MUSIC := preload("res://scripts/music.gd")
const BACKUP := "user://unlocks_nov19_test_backup.cfg"
var fails := 0
var f := 0
var phase := 0

func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok: fails += 1

func _unlocked(id: String) -> bool:
	var cfg := ConfigFile.new()
	cfg.load(Roster.UNLOCKS)
	return bool(cfg.get_value("drivers", id, false))

func _forget(ids: Array) -> void:
	var cfg := ConfigFile.new()
	cfg.load(Roster.UNLOCKS)
	for id in ids:
		if cfg.has_section_key("drivers", id):
			cfg.erase_section_key("drivers", id)
	cfg.save(Roster.UNLOCKS)
	Roster.refresh()

func _initialize() -> void:
	if FileAccess.file_exists(Roster.UNLOCKS):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(Roster.UNLOCKS), ProjectSettings.globalize_path(BACKUP))

func _process(_d: float) -> bool:
	f += 1
	if phase == 0 and f > 2:
		phase = 1
		_unit_checks()
		StoryRacing.active = true
		StoryRacing.driver = "chase"
		StoryRacing.start_secret()   # the race itself
		return false
	if phase == 1:
		var rm := current_scene.get_node_or_null("RaceManager") if current_scene else null
		if rm == null or f < 40:
			return f > 900 and _end()
		var music := root.get_node_or_null("Music")
		check(music != null and str(music.current) == "boss_saint_germain", "his race plays 'The Seat of Earth' (%s)" % (music.current if music else "?"))
		check(String(rm.get("track_id")) == "wadsworth_museum" or current_scene.scene_file_path.ends_with("wadsworth_museum.tscn"), "at Wadsworth Museum")
		var bots := 0
		var sg := false
		for r in rm.get("racers"):
			if (r.car as RCCar).bot:
				bots += 1
				sg = sg or str((r.car as RCCar).driver_id) == "saint_germain"
		check(bots == 1 and sg, "one on one against St. Germain (%d bots)" % bots)
		phase = 2
		# The result: won.
		StoryRacing.active = true
		StoryRacing.secret_race = true
		StoryRacing.after_boss(true)
		check(_unlocked("saint_germain") and Roster.is_available("saint_germain"), "beating him: St. Germain joins")
		check(str(StoryRacing.queue[-1].card).contains("BEATEN") and StoryRacing.then == "racing_menu", "his unlock card, then back to Racing's menu (Nov 23: the Penultimate Challenge)")
		check(RhythmUnlocks.unlocked("boss_saint_germain"), "'The Seat of Earth' unlocks in the Music Lounge")
		return _end()
	return false

func _unit_checks() -> void:
	_forget(["thenny", "vice_dean", "grey", "saint_germain"])
	BC.reset("user://unlocks_test_career.json", "user://unlocks_test_counts.json")
	Roster.selected = Roster.index_of("chase")
	# --- the leaderboards
	var r: Array = BC.rivals("meriden_skatepark", "chase")
	check(str(r[0].id) == "thenny" and int(r[0].score) == 33600, "Meriden: T-Henny on top, just under gold (%s %d)" % [r[0].id, int(r[0].score)])
	var r2: Array = BC.rivals("cheshire_skatepark", "chase")
	check(str(r2[0].id) == "grey" and int(r2[0].score) == 48000, "Cheshire (Nov 25): Grey on top at 48,000 (%s %d)" % [r2[0].id, int(r2[0].score)])
	var r4: Array = BC.rivals("twain", "chase")
	check(str(r4[0].id) == "vice_dean" and int(r4[0].score) == 67200, "the Estate (Nov 25): the Vice Dean on top at 67,200 (%s %d)" % [r4[0].id, int(r4[0].score)])
	check(r.size() == 5 and r2.size() == 5 and r4.size() == 5, "still five rivals")
	var r3: Array = BC.rivals("meriden_skatepark", "thenny")
	check(not r3.any(func(e): return str(e.id) == "thenny"), "playing as T-Henny: a random rival instead")
	check(BC.rivals("airport", "chase").all(func(e): return not e.has("boss")), "no boss at other parks")
	# --- unlocking
	var lines := BC.record_competition("meriden_skatepark", 34000, 2, "chase")
	check(not _unlocked("thenny"), "silver at Meriden: no T-Henny")
	lines = BC.record_competition("meriden_skatepark", 36000, 1, "chase")
	check(_unlocked("thenny") and Roster.is_available("thenny"), "gold at Meriden: T-Henny joins")
	check(lines.any(func(l): return str(l).begins_with("NEW DRIVER: T-HENNY")), "the medal screen says so (%s)" % [lines])
	BC.record_competition("cheshire_skatepark", 47500, 2, "chase")
	check(not _unlocked("grey"), "below Grey: not yet")
	lines = BC.record_competition("cheshire_skatepark", 48500, 1, "chase")
	check(_unlocked("grey") and not _unlocked("vice_dean"), "above Grey at Cheshire: Grey joins (not the Vice Dean)")
	BC.record_competition("twain", 67000, 2, "chase")
	check(not _unlocked("vice_dean"), "below the Vice Dean at the Estate: not yet")
	lines = BC.record_competition("twain", 68000, 1, "chase")
	check(_unlocked("vice_dean"), "above the Vice Dean at the Estate: he joins")
	check(MUSIC.BOSS_LEVELS.get("bp_cheshire_skatepark") == "grey" and MUSIC.TRACKS.has("boss_grey"), "Grey's boss song at Cheshire")
	# --- old saves
	_forget(["thenny", "vice_dean", "grey"])
	BC.reset("user://unlocks_test_career2.json", "user://unlocks_test_counts.json")
	BC.data()["amelia"] = {"parks": {"meriden_skatepark": {"comp": {"best": 35500, "medal": "gold", "runs": 3, "place": 1}},
		"cheshire_skatepark": {"comp": {"best": 49000, "medal": "silver", "runs": 2, "place": 1}}}}
	BC._old_checked = false
	BC.unlock_from_old_saves()
	check(_unlocked("thenny") and _unlocked("grey"), "old saves: T-Henny and (Nov 25) Grey join")
	# --- St. Germain's gate
	StoryRacing.reset("user://unlocks_test_racing.json")
	check(not StoryRacing.secret_open(), "nothing done: his race is secret")
	StoryRacing.save_data().runs["chase"] = {"done": true, "cup": 5, "stage": "cup", "intro_seen": true}
	StoryBattle.save_data()["runs"] = {"chase": {"done": true}}
	SocStory.save_data()["runs"] = {"chase": {"done": true}}
	check(not StoryRacing.secret_open(), "stories done but no Basher Career: still secret")
	check(Finale.missing().has("basher"), "Finale: needs the Basher Career")
	for i in BC.PARKS.size():
		var p: Dictionary = BC.PARKS[i]
		if bool(p.get("competition", false)):
			BC.record_competition(str(p.id), int(p.medals[2]) + 100, 1, "chase")
		else:
			var rec := BC.record(str(p.id), "chase")
			rec.goals["score2"] = true
	check(BC.career_done_any(), "Basher Career done (gold at the Sam L. Clemens Estate)")
	check(StoryRacing.secret_open(), "everything done: 'TIME TO FACE THE COUNT' opens")
	check(not Finale.missing().has("basher"), "Finale: the Basher Career counts, no Basher Park Story needed")
	check(MUSIC.level_of("saint_germain") == "wadsworth_museum", "his song's level: Wadsworth Museum")
	check(ResourceLoader.exists(str(MUSIC.TRACKS.get("boss_saint_germain", ""))), "'The Seat of Earth' is in the game")
	StoryRacing.driver = "chase"
	StoryRacing._queue_secret()
	check(StoryRacing.queue.size() == 3 and str(StoryRacing.queue[0].scene) == "r_boss_stgermain_01" and StoryRacing.then == "count_race", "his two scenes, then the boss race card")
	_forget(["saint_germain"])

func _end() -> bool:
	if FileAccess.file_exists(BACKUP):
		DirAccess.copy_absolute(ProjectSettings.globalize_path(BACKUP), ProjectSettings.globalize_path(Roster.UNLOCKS))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(BACKUP))
	else:
		_forget(["thenny", "vice_dean", "grey", "saint_germain"])
	for p in ["user://unlocks_test_career.json", "user://unlocks_test_career2.json", "user://unlocks_test_racing.json"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
	print("UNLOCKS_NOV19 %s (%d fails)" % ["PASS" if fails == 0 else "FAIL", fails])
	quit(1 if fails else 0)
	return true
