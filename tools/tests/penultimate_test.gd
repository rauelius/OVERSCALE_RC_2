extends SceneTree
## (Nov 23, Rauel Q36) The Penultimate Challenge (St. Germain's race):
## - Racing's menu has no button until his race opens, then it's right after
##   Story Mode;
## - Racing Story Mode no longer stops for his card;
## - his race is FREAKIN HARD without touching your saved difficulty;
## - after a loss: RACE AGAIN or RACING MENU, pointing to the Racing menu;
## - the main menu's card shows once per save;
## - on the driver screen he can't pick himself.
## Run as a player (not the developer build):
##   godot --headless --path . -s res://tools/tests/penultimate_test.gd -- --no-dev
## (Backs up and restores the save files it touches.)
const BC := preload("res://scripts/stunt/basher_career.gd")
const KEEP := ["user://unlocks.cfg", "user://difficulty.cfg", "user://story_racing.json"]
var fails := 0
var f := 0
var phase := 0
var _sg := -1
var await_focus := false
var m_focus := ""


func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _backup() -> void:
	for p in KEEP:
		if FileAccess.file_exists(p):
			DirAccess.copy_absolute(ProjectSettings.globalize_path(p), ProjectSettings.globalize_path(p + ".pentest"))


func _restore() -> void:
	for t in ["user://pentest_racing.json", "user://pentest_career.json", "user://pentest_counts.json"]:
		if FileAccess.file_exists(t):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(t))
	for p in KEEP:
		var b: String = p + ".pentest"
		if FileAccess.file_exists(b):
			DirAccess.copy_absolute(ProjectSettings.globalize_path(b), ProjectSettings.globalize_path(p))
			DirAccess.remove_absolute(ProjectSettings.globalize_path(b))
		elif FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


func _everything_done(on: bool) -> void:
	StoryRacing.reset("user://pentest_racing.json")
	StoryBattle.save_data()["runs"] = {"chase": {"done": true}} if on else {}
	SocStory.save_data()["runs"] = {"chase": {"done": true}} if on else {}
	if on:
		StoryRacing.save_data().runs["chase"] = {"done": true, "cup": 5, "stage": "cup", "intro_seen": true}
	BC.reset("user://pentest_career.json", "user://pentest_counts.json")
	if on:
		for i in BC.PARKS.size():
			var p: Dictionary = BC.PARKS[i]
			if bool(p.get("competition", false)):
				BC.record_competition(str(p.id), int(p.medals[2]) + 100, 1, "chase")
			else:
				var rec := BC.record(str(p.id), "chase")
				rec.goals["score2"] = true


func _initialize() -> void:
	_backup()
	check(not Edition.is_dev(), "running as a player (--no-dev)")
	# --- closed
	_everything_done(false)
	check(not StoryRacing.challenge_open(), "nothing done: no button")
	check(not StoryRacing.news_check(), "nothing done: no card")
	# --- open
	_everything_done(true)
	check(StoryRacing.challenge_open(), "everything done: the button shows")
	# Racing Story Mode starts the story, no St. Germain card.
	StoryRacing.begin("amelia")
	var told := false
	for it in StoryRacing.queue:
		if "COUNT" in str((it as Dictionary).get("card", "")) or "PENULTIMATE" in str((it as Dictionary).get("card", "")):
			told = true
	check(not told, "Racing Story Mode: no St. Germain card")
	# The one-time card.
	check(StoryRacing.news_check(), "the main menu's card shows")
	check(str(StoryRacing.queue[0].card) == "THE PENULTIMATE CHALLENGE" and "Racing menu" in str(StoryRacing.queue[0].sub), "the card's text")
	check(not StoryRacing.news_check(), "only once per save")
	# The challenge: his scenes, the card, then the race.
	StoryRacing.begin_challenge("chase")
	check(StoryRacing.queue.size() == 3 and str(StoryRacing.queue[0].scene) == "r_boss_stgermain_01" and str(StoryRacing.queue[2].card) == "THE PENULTIMATE CHALLENGE", "his two scenes, then THE PENULTIMATE CHALLENGE card")
	check(StoryRacing.then == "count_race", "then the race")
	RaceDifficulty.set_level(RaceDifficulty.EZPZ)
	StoryRacing.start_secret()
	check(RaceDifficulty.level() == RaceDifficulty.FREAKIN, "his race: FREAKIN HARD")
	var cfg := ConfigFile.new()
	cfg.load(RaceDifficulty.FILE)
	check(int(cfg.get_value("race", "level", -1)) == RaceDifficulty.EZPZ, "your saved difficulty untouched")
	StoryRacing._after_secret(false)
	check(RaceDifficulty.level() == RaceDifficulty.EZPZ, "after the race: your own difficulty again")
	var last: Dictionary = StoryRacing.queue[-1]
	check(str(last.choices[1][1]) == "racing_menu" and str(last.choices[1][0]) == "RACING MENU", "lost: RACE AGAIN or RACING MENU")
	check("Racing menu" in str(last.sub), "lost: points to the Racing menu")
	# The driver screen: he can't pick himself.
	Roster.unlock(StoryRacing.SECRET_BOSS)
	Roster.refresh()
	_sg = Roster.index_of(StoryRacing.SECRET_BOSS)
	RaceSetup.mode = "penultimate"
	StoryRacing.active = false
	change_scene_to_file("res://scenes/driver_select.tscn")


func _process(_d: float) -> bool:
	f += 1
	if phase == 0 and f >= 5 and current_scene and current_scene.scene_file_path != "res://scenes/driver_select.tscn":
		if f % 60 == 0:
			print("waiting on ", current_scene.scene_file_path)
			change_scene_to_file("res://scenes/driver_select.tscn")
		return false
	if phase == 0 and f >= 5:
		var ds := current_scene
		check(_sg >= 0, "he's on the driver screen once unlocked")
		if _sg >= 0:
			check((ds.get("_pics")[_sg] as Control).modulate.r < 0.5, "he's greyed out")
			ds.call("_to_cars", _sg)
			check(not StoryRacing.active, "picking him does nothing")
		phase = 1
		RaceSetup.mode = "race"
		change_scene_to_file("res://scenes/menu.tscn")
		f = 0
	elif phase == 1 and f >= 10 and current_scene and current_scene.scene_file_path != "res://scenes/menu.tscn":
		if f % 60 == 0:
			print("waiting on ", current_scene.scene_file_path)
		return false
	elif phase == 1 and f >= 10:
		var m := current_scene
		m.call("_sub", "racing", 0)
		var names: Array = []
		for b in m.get("_buttons"):
			names.append((b as Button).text.strip_edges().to_upper())
		check(names.size() > 2 and names[0] == "STORY MODE" and names[1] == "PENULTIMATE CHALLENGE", "Racing's menu: right after Story Mode %s" % [names])
		# Back from his driver screen or race: Racing's menu, on his button.
		m.set("focus_label", "Penultimate Challenge")
		m.call("_sub", "racing", 0)
		await_focus = true
		phase = 2
		f = 0
	elif phase == 2 and f == 2:
		var fo := root.gui_get_focus_owner()
		m_focus = (fo as Button).text.strip_edges().to_upper() if fo is Button else "nothing"
		_everything_done(false)
		current_scene.call("_sub", "racing", 0)
	elif phase == 2 and f == 4:
		check(str(m_focus) == "PENULTIMATE CHALLENGE", "back on Racing's menu: on his button (%s)" % m_focus)
		var names: Array = []
		for b in current_scene.get("_buttons"):
			if is_instance_valid(b) and not (b as Node).is_queued_for_deletion():
				names.append((b as Button).text)
		check(not "Penultimate Challenge" in names, "closed again: no button %s" % [names])
		_restore()
		Roster.refresh()
		print("PENULTIMATE TEST: ", "ok" if fails == 0 else "%d FAILED" % fails)
		return true
	return false
