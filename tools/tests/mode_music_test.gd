extends SceneTree
## godot --headless --path . -s res://tools/tests/mode_music_test.gd
## (Nov 21, Rauel) Each mode's menu song: the mode's page on the main menu
## and its setup screens; shared screens play the mode you came from; the
## main menu keeps its song; 2 s crossfades; a menu song left less than 2
## minutes ago picks up where it was; the five themes are in the Lounge
## (charts, unlocked like the menu song). Prints MODE MUSIC: <n> failed.

var fails := 0
var mu: Node


func _ok(c: bool, what: String) -> void:
	print(("PASS  " if c else "FAIL  ") + what)
	if not c:
		fails += 1


func _initialize() -> void:
	_run.call_deferred()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _scene(path: String) -> Node:
	var s: Node = load(path).instantiate()
	root.add_child(s)
	current_scene = s
	await _frames(5)
	return s


func _drop(s: Node) -> void:
	s.queue_free()
	await _frames(3)


func _run() -> void:
	mu = root.get_node("Music")
	_ok(is_equal_approx(float(mu.FADE_TIME), 2.0), "crossfades take 2 s")
	var menu := await _scene("res://scenes/menu.tscn")
	_ok(mu.current == "menu", "the main menu plays its own song (%s)" % mu.current)
	var pages := {"racing": "theme_racing", "battle": "theme_battlesville", "basher": "theme_basher", "soccar": "theme_wheelball", "music": "theme_lounge", "garage": "menu"}
	for p in pages:
		menu._sub(p, 0)
		await _frames(2)
		_ok(mu.current == pages[p], "the %s page plays %s (%s)" % [p, pages[p], mu.current])
	menu._sub("battle", 0)
	await _frames(2)
	await _drop(menu)
	var ds := await _scene("res://scenes/driver_select.tscn")
	_ok(mu.current == "theme_battlesville", "driver select from BattlesVille keeps its song (%s)" % mu.current)
	await _drop(ds)
	for pair in [["res://scenes/battle_select.tscn", "theme_battlesville"], ["res://scenes/basher_select.tscn", "theme_basher"], ["res://scenes/soccar_select.tscn", "theme_wheelball"], ["res://scenes/level_select.tscn", "theme_racing"], ["res://scenes/grand_prix_select.tscn", "theme_racing"]]:
		if not ResourceLoader.exists(pair[0]):
			continue
		var sc := await _scene(pair[0])
		_ok(mu.current == pair[1], "%s plays %s (%s)" % [pair[0].get_file(), pair[1], mu.current])
		await _drop(sc)
	# Resume: a menu song left a moment ago picks up where it was.
	mu.play_track("theme_basher")
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 3000:
		await process_frame
	var at: float = mu.player.get_playback_position()
	mu.play_track("menu")
	await _frames(5)
	mu.play_track("theme_basher")
	await _frames(2)
	var now: float = mu.player.get_playback_position()
	_ok(now >= at - 0.2 and now > 2.0, "back to a menu song within 2 minutes: it picks up where it was (%.1f s -> %.1f s)" % [at, now])
	# The Lounge.
	for id in RhythmUnlocks.THEMES:
		_ok(ResourceLoader.exists("res://assets/rhythm/charts/%s.json" % id) and RhythmUnlocks.in_build(id), "%s is in the Lounge with a chart" % id)
		_ok(RhythmUnlocks.how(id) == RhythmUnlocks.how("menu"), "%s opens like the menu song" % id)
	# (Nov 21) Story scenes play their mode's menu song, not the main menu's.
	var SP = load("res://scripts/story/story_player.gd")
	_ok(SP.mode_song(StoryRacing, []) == "theme_racing", "Racing story: theme_racing")
	_ok(SP.mode_song(StoryBattle, []) == "theme_battlesville", "BattlesVille story: theme_battlesville")
	_ok(SP.mode_song(SocStory, []) == "theme_wheelball", "Wheel-Ball story: theme_wheelball")
	_ok(SP.mode_song(Cinematics, [{"scene": "bv_open_01"}]) == "theme_battlesville", "a BattlesVille cinematic: theme_battlesville")
	_ok(SP.mode_song(Cinematics, [{"scene": "wb_open"}]) == "theme_wheelball", "a Wheel-Ball cinematic: theme_wheelball")
	# (Nov 21) Each scene's characters' song.
	var expect := {"r_opening_01": "cine_crowns", "r_opening_02": "cine_crowns", "r_opening_04": "cine_wreckage",
		"r_opening_05": "cine_wreckage", "r_opening_06": "cine_crowns", "r_vincenzo_01": "cine_crowns",
		"r_end_chase_amelia_03": "cine_study", "r_boss_stgermain_01": "cine_wisdom", "r_thenny_01": "cine_skill",
		"bv_open_02": "cine_wreckage", "bv_end_grey_02": "cine_study", "wb_open": "cine_supersonic",
		"wb_middletown": "cine_olivia", "wb_farm": "cine_grounds", "wb_temple": "cine_house",
		"wb_cresponia_won": "", "fin_open_01": "cine_house", "r_mr_e_02": "cine_reality", "r_tabitha_03": "cine_grounds"}
	for sid in expect:
		var lines: Array = Cinematics.scene(sid).get("lines", [])
		var got: String = SP.scene_song(sid, lines, "cine_crowns" if sid == "r_opening_02" else "")
		_ok(got == expect[sid], "%s plays %s (%s)" % [sid, expect[sid], got])
	var mu2 = root.get_node("Music")
	for song in SP.CINE_SONGS.values():
		_ok(mu2.TRACKS.has(song) and ResourceLoader.exists(mu2.TRACKS[song]) and mu2.LUFS.has(str(mu2.TRACKS[song]).get_file()), "%s is in, measured" % song)
	print("MODE MUSIC: %d failed" % fails)
	quit(1 if fails > 0 else 0)
