extends SceneTree
## Music Lounge with 2-4 people (Nov 6, Rauel): after the join screen and the
## turns on the band screen, the song list's ready room has a column per
## person (own controller: left / right picks the difficulty, A readies);
## everyone ready starts the split screen. Track Select: just the people,
## boost doesn't attack. Music Battles: computer players fill the seats up to
## the total picked.
##   godot --headless --path . -s res://tools/rhythm/music_multi_test.gd
## Prints MUSIC_MULTI_RESULT failed=<n>.

var fails := 0


func _ok(c: bool, what: String) -> void:
	print(("PASS " if c else "FAIL ") + what)
	if not c:
		fails += 1


func _pad(dev: int, button: JoyButton) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.device = dev
	e.button_index = button
	e.pressed = true
	return e


func _key(k: Key) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = true
	return e


func _init() -> void:
	await process_frame
	for battle in [false, true]:
		RhythmSession.set_playlist_mode(false)
		RhythmSession.battle_mode = battle
		RhythmSession.battle_total = 4
		RhythmSession.lead_id = "chase"
		RhythmSession.people = [{"device": -1, "driver": "chase", "difficulty": "normal"}, {"device": 0, "driver": "amelia", "difficulty": "normal"}]
		var dev := (load(RhythmSession.DEV_SCENE) as PackedScene).instantiate()
		root.add_child(dev)
		for i in 10:
			await process_frame
		dev._select("race")
		dev._start_game()
		await process_frame
		_ok(is_instance_valid(dev._versus) and dev._ready_cols.size() == 2, "ready room: a column for each of the 2 people")
		dev._ready_input(_pad(0, JOY_BUTTON_DPAD_RIGHT))
		dev._ready_input(_pad(0, JOY_BUTTON_A))
		_ok(str(dev._ready_cols[1].level) == "hard" and bool(dev._ready_cols[1].ready) and not bool(dev._ready_cols[0].ready), "P2's controller sets P2's difficulty and readies only P2")
		dev._ready_input(_key(KEY_ENTER))
		_ok(RhythmSession.battle_seats.size() == (4 if battle else 2), "%s: %d seats (%s)" % ["Music Battles" if battle else "Track Select", RhythmSession.battle_seats.size(), RhythmSession.battle_seats.map(func(x): return "%s%s/%s" % [x.driver, "(cpu)" if x.cpu else "", x.difficulty])])
		_ok(str(RhythmSession.battle_seats[1].difficulty) == "hard" and int(RhythmSession.battle_seats[1].device) == 0, "P2 plays hard on controller 1")
		dev.queue_free()
		await process_frame
		var b := (load(RhythmSession.BATTLE_SCENE) as PackedScene).instantiate()
		root.add_child(b)
		while b.clock == null or b.clock.time() < 1.0:
			await process_frame
		var p2 = b.seats[1]
		p2.judge.boost_meter = 0.5
		b._boost(p2)
		_ok(p2.judge.boost_active and p2.aiming == battle, "boost: %s" % ("picks a target (Music Battles)" if battle else "just boosts, no attack (Track Select)"))
		_ok(p2.chart.difficulty == "hard" and b.seats[0].chart.difficulty == "normal", "each plays their own difficulty")
		b.queue_free()
		await process_frame
	RhythmSession.people = []
	RhythmSession.battle_mode = false
	print("MUSIC_MULTI_RESULT failed=%d" % fails)
	quit(fails)
