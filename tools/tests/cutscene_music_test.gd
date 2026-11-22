extends SceneTree
## (Nov 22, Rauel: cutscene music "barely there"; design/nov22-boss-music.md)
## Every story's opening (Racing, BattlesVille, Wheel-Ball), played through
## the Cinematics queue:
##   the scene's character song at the game's full music level (no -10 dB)
##   the music bus dips 8 dB while a voice speaks, and stays down 0.4 s after
##   full again between lines
## Then the fade into a race: the race's song fully in by GO.
##   timeout 900 $G --headless --path . -s tools/tests/cutscene_music_test.gd
## Ends "CUTSCENE_MUSIC_RESULT failed=n".
var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _story(ids: Array, label: String) -> void:
	var mu := root.get_node("Music")
	Cinematics.active = true
	Cinematics.queue.clear()
	for id in ids:
		Cinematics.queue.append({"scene": id})
	var sp: Node = (load("res://scenes/story.tscn") as PackedScene).instantiate()
	root.add_child(sp)
	var duck: AudioEffectAmplify = null
	var held := -1.0
	var was_speaking := false
	var stopped_at := -1.0
	var saw_full := false
	var saw_dip := false
	var hold_ok := true
	var t0 := Time.get_ticks_msec()
	var lvl_ok := true
	var songs := {}
	while Time.get_ticks_msec() - t0 < 25000 and is_instance_valid(sp):
		await process_frame
		duck = sp.get("_duck")
		var v: AudioStreamPlayer = sp.get("_voice")
		if duck == null or v == null:
			continue
		var cur := str(mu.current)
		if cur.begins_with("cine_"):
			songs[cur] = true
			var want: float = mu.BASE_DB + mu.song_gain(str(mu.TRACKS[cur]))
			var fading: bool = mu._fade_tween != null and mu._fade_tween.is_running()
			if not fading and absf(mu.player.volume_db - want) > 0.6:
				lvl_ok = false
		var now := Time.get_ticks_msec() / 1000.0
		if v.playing:
			was_speaking = true
			if absf(duck.volume_db - sp.VOICE_DUCK_DB) < 0.1:
				saw_dip = true
		elif was_speaking:
			was_speaking = false
			stopped_at = now
		if stopped_at > 0.0 and not v.playing:
			var since := now - stopped_at
			if since < sp.DUCK_HOLD - 0.1 and duck.volume_db > sp.VOICE_DUCK_DB + 0.5:
				hold_ok = false
			if since > sp.DUCK_HOLD + 0.6 and absf(duck.volume_db) < 0.1:
				saw_full = true
		# Move on quickly: skip a line once it's been spoken.
		if stopped_at > 0.0 and now - stopped_at > 1.2:
			stopped_at = -1.0
			var e := InputEventAction.new()
			e.action = "ui_accept"
			e.pressed = true
			Input.parse_input_event(e)
			var u := InputEventAction.new()
			u.action = "ui_accept"
			u.pressed = false
			Input.parse_input_event(u)
	print("%s: songs %s" % [label, str(songs.keys())])
	_ok(not songs.is_empty(), "%s: a character song plays" % label)
	_ok(lvl_ok, "%s: at the game's full music level (no -10 dB)" % label)
	_ok(saw_dip, "%s: the music dips 8 dB under a voice" % label)
	_ok(hold_ok, "%s: ...and stays down %.1f s after a line" % [label, sp.DUCK_HOLD if is_instance_valid(sp) else 0.4])
	_ok(saw_full, "%s: full again between lines" % label)
	if is_instance_valid(sp):
		sp.queue_free()
	Cinematics.active = false
	await process_frame


func _initialize() -> void:
	await _story(["r_opening_01", "r_opening_02"], "Racing opening")
	await _story(["bv_open_01", "bv_open_02"], "BattlesVille opening")
	await _story(["wb_open"], "Wheel-Ball opening")
	# Into a race: the race song fully in by GO.
	var mu := root.get_node("Music")
	mu.play_track("cine_crowns")
	await create_timer(1.0).timeout
	OS.set_environment("INTRO", "0")
	RaceSetup.mode = "race"
	var main := (load("res://scenes/tracks/backyard_canyon.tscn") as PackedScene).instantiate()
	root.add_child(main)
	var rm: Node = null
	while rm == null:
		await process_frame
		rm = get_first_node_in_group("race_manager")
	var t0 := Time.get_ticks_msec()
	while int(rm.get("state")) != 1 and Time.get_ticks_msec() - t0 < 30000:
		await process_frame
	var want: float = mu.BASE_DB + mu.song_gain(str(mu.TRACKS[mu.current]))
	_ok(not str(mu.current).begins_with("cine_"), "the race has its own song (%s)" % mu.current)
	_ok(absf(mu.player.volume_db - want) < 0.6 and not mu._old.playing, "...fully in by GO (%.1f dB, want %.1f; old song %s)" % [mu.player.volume_db, want, "still playing" if mu._old.playing else "gone"])
	print("CUTSCENE_MUSIC_RESULT failed=%d" % fails)
	quit(1 if fails > 0 else 0)
