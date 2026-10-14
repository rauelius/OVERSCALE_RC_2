extends SceneTree
## Headless checks for the rhythm mode (Oct 13, 2026):
## 1. the shipped charts load, are sorted, and save back unchanged;
## 2. the timing windows, combo, multiplier, misses and mid-song start;
## 3. the lane actions, including the analogue triggers;
## 4. the audio clock's lead-in runs into the song without a jump;
## 5. each rhythm scene builds and runs a few frames.
## None of this replaces playing it with a controller: timing feel, the
## calibration result and the lane layout need hands-on testing.
##
## Run: godot --headless --path . --script res://tools/rhythm/rhythm_test.gd
## Exit code 1 on failure.

var fails := 0


func _check(ok: bool, msg: String) -> void:
	print(("PASS " if ok else "FAIL ") + msg)
	if not ok:
		fails += 1


func _init() -> void:
	await process_frame
	_test_charts()
	_test_judge()
	_test_input()
	await _test_clock()
	await _test_performer()
	await _test_scenes()
	print("rhythm_test: ", "OK" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails else 0)


func _test_charts() -> void:
	var files := DirAccess.get_files_at(RhythmChart.DIR)
	var count := 0
	for f in files:
		if not f.ends_with(".json"):
			continue
		count += 1
		var path := RhythmChart.DIR + f
		var c := RhythmChart.load_file(path)
		_check(c != null, f + ": loads")
		if c == null:
			continue
		var id := f.get_basename()
		_check(RhythmSession.audio_path(id) != "", f + ": is a song in Music.TRACKS")
		_check(c.notes.size() > 0, f + ": has %d notes" % c.notes.size())
		var sorted := true
		var lanes_ok := true
		for i in c.notes.size():
			if i > 0 and c.notes[i].t < c.notes[i - 1].t:
				sorted = false
			if int(c.notes[i].lane) < 0 or int(c.notes[i].lane) >= RhythmChart.LANES:
				lanes_ok = false
		_check(sorted and lanes_ok, f + ": sorted, lanes 0-4")
		var stream := RhythmSession.load_song(id)
		_check(stream != null and c.end_time() <= stream.get_length() + 0.01, f + ": notes end inside the song (%.1f of %.1f s)" % [c.end_time(), stream.get_length() if stream else 0.0])
		_check(c.to_json() == FileAccess.get_file_as_string(path), f + ": saves back byte-for-byte (stable diffs)")
		var tmp := "user://rhythm_test_chart.json"
		c.save(tmp)
		var back := RhythmChart.load_file(tmp)
		_check(back != null and back.notes == c.notes and is_equal_approx(back.bpm, c.bpm), f + ": save / load round trip")
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
	_check(count > 0, "at least one chart in " + RhythmChart.DIR)
	var snap := RhythmChart.blank("race")
	snap.bpm = 120.0
	snap.first_beat = 0.1
	_check(is_equal_approx(snap.snap_time(0.37, 2), 0.35) and is_equal_approx(snap.snap_time(0.37, 0), 0.37), "snap to the beat grid")


func _notes(list: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for p in list:
		out.append({"t": p[0], "lane": p[1]})
	return out


func _test_judge() -> void:
	var j := RhythmJudge.new(_notes([[1.0, 0], [2.0, 0], [3.0, 1], [4.0, 2], [5.0, 3], [6.0, 4]]))
	_check(j.total == 6, "judge: 6 notes")
	_check(j.press(0, 0.7).is_empty(), "judge: a press 300 ms early is free (nothing judged)")
	_check(j.press(0, 1.02).get("grade") == "perfect", "judge: 20 ms late = perfect")
	_check(j.press(0, 1.94).get("grade") == "great", "judge: 60 ms early = great")
	_check(j.press(1, 3.12).get("grade") == "good", "judge: 120 ms late = good")
	_check(j.combo == 3 and j.score == 300 + 200 + 100, "judge: combo 3, score 600 (x1)")
	var missed := j.update(4.2)
	_check(missed.size() == 1 and j.combo == 0 and j.counts.miss == 1, "judge: a note left 200 ms is a miss and breaks the combo")
	_check(j.press(3, 5.3).is_empty() and j.states[4] == RhythmJudge.MISS, "judge: a late press past the window misses that note")
	_check(j.press(4, 6.0).get("grade") == "perfect" and j.done(), "judge: all judged")
	_check(absf(j.accuracy() - 100.0 * 900.0 / 1800.0) < 0.01, "judge: accuracy %.1f%%" % j.accuracy())
	var many: Array = []
	for i in 40:
		many.append([1.0 + i * 0.5, i % 5])
	var m := RhythmJudge.new(_notes(many))
	for i in 40:
		m.press(i % 5, 1.0 + i * 0.5)
	_check(m.multiplier() == 4 and m.max_combo == 40 and m.rank() == "S", "judge: multiplier tops out at x4, 40 perfects = S")
	var mid := RhythmJudge.new(_notes([[1.0, 0], [2.0, 1], [3.0, 2]]), 1.5)
	_check(mid.total == 2 and mid.states[0] == RhythmJudge.SKIPPED, "judge: a mid-song start skips earlier notes")


func _key(code: Key, pressed: bool, echo := false) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.pressed = pressed
	e.echo = echo
	return e


func _trigger(axis: JoyAxis, v: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = axis
	e.axis_value = v
	return e


func _pad(button: JoyButton, pressed: bool) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = button
	e.pressed = pressed
	return e


func _test_input() -> void:
	RhythmInput.ensure_actions()
	var all_there := true
	for a in RhythmInput.ACTIONS:
		all_there = all_there and InputMap.has_action(a) and InputMap.action_get_events(a).size() == 2
	_check(all_there, "input: 5 lane actions, a key and a pad input each")
	var lanes := RhythmInput.new()
	_check(lanes.pressed_lane(_key(KEY_D, true)) == 0, "input: D = lane 1")
	_check(lanes.pressed_lane(_key(KEY_D, true, true)) == -1, "input: key repeat ignored")
	lanes.pressed_lane(_key(KEY_D, false))
	_check(lanes.pressed_lane(_key(KEY_SPACE, true)) == 2 and lanes.pressed_lane(_key(KEY_K, true)) == 4, "input: Space = lane 3, K = lane 5")
	lanes.release_all()   # Space and K above are still held
	var pad_names := ["LB", "D-pad right", "X", "RB", "B"]
	for i in RhythmInput.PAD_BUTTONS.size():
		_check(lanes.pressed_lane(_pad(RhythmInput.PAD_BUTTONS[i], true)) == i, "input: %s = lane %d" % [pad_names[i], i + 1])
		lanes.pressed_lane(_pad(RhythmInput.PAD_BUTTONS[i], false))
	_check(lanes.pressed_lane(_pad(JOY_BUTTON_LEFT_SHOULDER, true)) == 0 and lanes.pressed_lane(_pad(JOY_BUTTON_LEFT_SHOULDER, true)) == -1, "input: holding LB doesn't repeat")
	_check(lanes.pressed_lane(_pad(JOY_BUTTON_A, true)) == -1 and lanes.pressed_lane(_trigger(JOY_AXIS_TRIGGER_LEFT, 1.0)) == -1, "input: A and the triggers aren't lanes")
	_check(lanes.pressed_lane(_key(KEY_W, true)) == -1, "input: other keys ignored")


func _test_clock() -> void:
	var clock := RhythmClock.new()
	root.add_child(clock)
	clock.set_stream(RhythmSession.load_song("race"))
	clock.start(0.0, 0.3)
	var t0 := clock.time()
	_check(t0 < -0.25 and t0 > -0.5, "clock: lead-in starts at about -0.3 s (%.3f)" % t0)
	var start := Time.get_ticks_msec()
	var last := t0
	var worst_back := 0.0
	var worst_jump := 0.0
	while Time.get_ticks_msec() - start < 900:
		await process_frame
		var t := clock.time()
		worst_back = maxf(worst_back, last - t)
		worst_jump = maxf(worst_jump, t - last)
		last = t
	_check(clock.state == RhythmClock.PLAYING, "clock: song started after the lead-in")
	_check(worst_back <= 0.0, "clock: never runs backwards (worst step back %.3f s)" % worst_back)
	print("INFO clock after 0.9 s: %.3f s, biggest step %.3f s (dummy audio driver: TEST NEEDED on real audio)" % [last, worst_jump])
	clock.set_paused(true)
	var held := clock.time()
	await create_timer(0.2).timeout
	_check(is_equal_approx(clock.time(), held), "clock: holds still while paused")
	clock.queue_free()


func _test_performer() -> void:
	var driver := (load("res://assets/models/characters/anthony.glb") as PackedScene).instantiate() as Node3D
	root.add_child(driver)
	var p := RhythmPerformer.new()
	root.add_child(p)
	p.setup(driver, 136.38, 0.356)
	_check(p.state == "idle" and p.ap.current_animation == "Idle", "performer: starts on the driver's own Idle")
	p.update(10.0, 3, 0.016)
	_check(p.state == "idle", "performer: stays idle under a 10 combo")
	p.update(10.0, 12, 0.016)
	var fit := p._groove_fit()
	_check(p.state == "groove" and p.ap.current_animation == "ual/Dance", "performer: dances from a 10 combo")
	_check(is_equal_approx(fit.x, 2.0 * 60.0 / 136.38) and absf(fit.y - 1.0 / fit.x) < 0.001, "performer: Dance loop fitted to 2 beats at 136 BPM (speed %.3f)" % fit.y)
	p.miss(12)
	_check(p.state == "flinch" and p.ap.current_animation == "ual/Hit_Chest", "performer: flinches when a groove breaks")
	for i in 30:
		p.update(10.5, 0, 0.016)
	_check(p.state == "idle", "performer: back to Idle after the flinch")
	p.results("S", 20.0)
	_check(p.ap.current_animation == "ual/Jump", "performer: jumps for an S")
	p.queue_free()
	driver.queue_free()
	await process_frame


func _test_scenes() -> void:
	RhythmSession.song_id = "race"
	RhythmSession.start_time = 0.0
	RhythmSession.test_chart = null
	for path in [RhythmSession.DEV_SCENE, RhythmSession.GAME_SCENE, RhythmSession.CALIBRATION_SCENE, RhythmSession.EDITOR_SCENE]:
		var packed := load(path) as PackedScene
		_check(packed != null, path.get_file() + ": loads")
		if packed == null:
			continue
		var node := packed.instantiate()
		root.add_child(node)
		for i in 20:
			await process_frame
		match path:
			RhythmSession.GAME_SCENE:
				_check(node.get("judge") != null and node.get("judge").total > 0, "game: chart loaded and judging")
				var faces := node.find_children("Face", "", true, false)
				_check(not faces.is_empty(), "game: driver on stage with face controls")
			RhythmSession.EDITOR_SCENE:
				_check(node.get("chart") != null and node.get("chart").notes.size() > 0, "chart editor: opened the race chart")
			RhythmSession.DEV_SCENE:
				_check((node.get("_ids") as Array).has("race"), "dev launcher: lists the race chart")
		node.queue_free()
		await process_frame
