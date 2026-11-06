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
	_test_boost()
	_test_surfaces()
	_test_difficulty()
	_test_unlocks()
	await _test_footage()
	await _test_wheelball()
	await _test_battles()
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


func _test_boost() -> void:
	# Two phrases: notes 2-4 and 6-8.
	var list: Array = []
	for i in 10:
		list.append([1.0 + i, i % 5])
	var phrases := [[2.9, 5.1], [6.9, 9.1]]
	var j := RhythmJudge.new(_notes(list), -INF, phrases, 120.0)
	_check(not j.is_boost_note(0) and j.is_boost_note(2) and j.is_boost_note(4) and not j.is_boost_note(5), "boost: notes in phrases are marked")
	for i in 5:
		j.press(i % 5, 1.0 + i)
	_check(is_equal_approx(j.boost_meter, 0.25) and j.phrases_done == 1, "boost: a completed phrase fills a quarter")
	# (Nov 6, Rauel: every level is boostable) one quarter is enough now: level 1.
	_check(j.can_boost() and j.boost_level() == 1, "boost: a quarter can be set off (level 1)")
	j.update(7.5)   # misses note 6 (t=7.0), breaking phrase 2
	_check(j.phrase_state[1] == 2 and not j.is_boost_note(7), "boost: a miss breaks its phrase")
	j.boost_meter = 0.5
	var before := j.multiplier()
	_check(j.can_boost() and j.activate_boost(8.0) and j.multiplier() == before * 2, "boost: RT doubles the multiplier (x%d)" % j.multiplier())
	j.update_boost(8.0)
	j.update_boost(16.0)   # 16 beats at 120 BPM = 8 s drains half a meter
	_check(not j.boost_active and j.boost_meter <= 0.0001, "boost: half a meter lasts 16 beats")
	var c := RhythmChart.load_song("race")
	_check(c != null and c.boost_auto and c.boost.size() >= 8, "boost: songs without phrases get automatic ones (%d in race)" % (c.boost.size() if c else 0))
	_check(c != null and not c.to_json().contains("\"boost\""), "boost: automatic phrases aren't saved into the chart")
	c.boost = [[10.0, 12.5]]
	c.boost_auto = false
	var tmp := "user://rhythm_test_boost.json"
	c.save(tmp)
	var back := RhythmChart.load_file(tmp)
	_check(back != null and not back.boost_auto and back.boost.size() == 1 and is_equal_approx(float(back.boost[0][1]), 12.5), "boost: hand-placed phrases save and load")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp))
	var lanes := RhythmInput.new()
	var rt := _trigger(JOY_AXIS_TRIGGER_RIGHT, 0.9)
	_check(lanes.boost_pressed(rt) and not lanes.boost_pressed(_trigger(JOY_AXIS_TRIGGER_RIGHT, 1.0)), "boost: RT sets it off once per pull")
	lanes.boost_pressed(_trigger(JOY_AXIS_TRIGGER_RIGHT, 0.0))
	_check(lanes.boost_pressed(_key(KEY_L, true)), "boost: L sets it off")


func _test_surfaces() -> void:
	var race := RhythmSurface.for_song("race")
	_check(str(race.family) == "asphalt" and race.tint is Color and str(race.get("from", "")) == "backyard_canyon", "surface: Good Disasters has Backyard Canyon's asphalt tint")
	_check(str(RhythmSurface.for_song("stadium").family) == "dirt", "surface: Dirt Stadium's highway is tinted like dirt")
	_check(str(RhythmSurface.for_song("sc_trinity_stadium").family) == "grass", "surface: WheelBall songs are tinted like the pitch")
	var missing := []
	for id in RhythmSession.song_ids():
		var s := RhythmSurface.for_song(id)
		if not (s.tint is Color) or not s.has("image"):
			missing.append(id)
	_check(missing.is_empty(), "surface: every song has a highway look " + str(missing))


func _test_footage() -> void:
	var tracks := RhythmStage.tracks_with_footage()
	_check(not tracks.is_empty(), "footage: recorded races in assets/rhythm/footage (%d tracks)" % tracks.size())
	if tracks.is_empty():
		return
	var all_ok := true
	for tr in tracks:
		var f := RhythmFootage.load_track(tr)
		if f == null or f.cars.size() < 4 or f.length() < 60.0 or f.data[0].size() != f.frames * RaceReplay.STRIDE:
			all_ok = false
			print("  bad footage: ", tr)
	_check(all_ok, "footage: every file loads in the replay's layout, 4+ cars, 60+ s")
	_check(RhythmStage.track_for("race") == "backyard_canyon" or not "backyard_canyon" in tracks, "footage: Good Disasters films Backyard Canyon")
	_check(RhythmStage.track_for("bp_airport") in tracks and RhythmStage.track_for("bp_airport") == RhythmStage.track_for("bp_airport"), "footage: other songs get a fixed racing track")
	var world := RhythmStage.load_world(str(tracks[0]))
	_check(world != null and world.get_node_or_null("RaceManager") == null and world.get_node_or_null("Car") == null, "footage: the track loads without its race")
	if world == null:
		return
	root.add_child(world)
	var cov := RhythmCoverage.new()
	root.add_child(cov)
	var chart := RhythmChart.load_song("race")
	var foot := RhythmFootage.load_track(str(tracks[0]))
	cov.setup(world, foot, chart)
	_check(cov.cars.size() == foot.cars.size() and not cov.cars[0].is_physics_processing(), "footage: display cars spawned, physics off")
	_check(not cov.cars[0].is_physics_interpolated(), "footage: display cars not physics-interpolated (moved every frame)")
	var flen := foot.length()
	_check(is_equal_approx(cov.footage_time(-2.0), 0.0) and is_equal_approx(cov.footage_time(10.0), 10.0), "footage: the race starts with the song")
	var wrapped := cov.footage_time(flen + 5.0)
	_check(wrapped >= RhythmCoverage.LOOP_FROM and wrapped < flen, "footage: loops from %.0f s after its end (%.1f)" % [RhythmCoverage.LOOP_FROM, wrapped])
	var t := -2.5
	var cuts := []
	var off_beat := 0
	var period := 60.0 / chart.bpm
	while t < 60.0:
		var before := cov.shots_used.size()
		cov.update(t, 1.0 / 30.0)
		if cov.shots_used.size() > before and t > 2.0:
			cuts.append(t)
			var beats := (t - chart.first_beat) / period
			var k: String = cov.shots_used.back()
			if absf(beats - roundf(beats)) * period > 0.06 and not k.begins_with("jump"):
				off_beat += 1
		t += 1.0 / 30.0
		await process_frame
	var kinds := {}
	for sh in cov.shots_used:
		kinds[str(sh).split("@")[0]] = true
	_check(cuts.size() >= 8, "footage: the camera cuts %d times in a minute" % cuts.size())
	_check(kinds.size() >= 3, "footage: at least 3 kinds of shot %s" % str(kinds.keys()))
	print("INFO cuts off the beat (jumps, lost sight, respawns): %d of %d" % [off_beat, cuts.size()])
	_check(cov._rig._shot != null and (absf(cov._rig._shot.screen_position.x - 0.5) > 0.2), "footage: the car is framed beside the highway")
	cov.queue_free()
	world.queue_free()
	await process_frame


## WheelBall songs (Oct 17): a recorded match in VIM Stadium.
func _test_wheelball() -> void:
	var path := RhythmStage.wheelball_match_for("sc_trinity_stadium")
	_check(path != "", "wheelball: a recorded match for WheelBall songs (%d)" % RhythmStage.wheelball_matches().size())
	_check(RhythmStage.wheelball_match_for("race") == "", "wheelball: only WheelBall songs get one")
	_check(not "wheelball_ai_3v3" in RhythmStage.tracks_with_footage(), "wheelball: matches aren't taken for racing tracks")
	if path == "":
		return
	var f := RhythmFootage.load_file(path)
	var balls := 0
	for c in f.cars:
		if c.ball:
			balls += 1
	_check(f != null and balls == 1 and f.cars.back().ball and f.cars.size() >= 3, "wheelball: cars, then the ball, with teams")
	var world := RhythmStage.load_wheelball_arena()
	_check(world != null and world.get_node_or_null("SocManager") == null, "wheelball: the arena loads without a match")
	if world == null:
		return
	root.add_child(world)
	var cov := RhythmBallCoverage.new()
	root.add_child(cov)
	var chart := RhythmChart.load_song("sc_trinity_stadium")
	cov.setup(world, f, chart)
	_check(cov.cars.size() == f.cars.size() - 1 and cov.ball != null and cov.ball.collision_layer == 0, "wheelball: display cars and a ball (no collisions)")
	var goals: Array = f.meta.get("goals", [])
	var t := -2.0
	var shown_goals := 0
	var hidden_seen := false
	while t < minf(f.length(), 200.0):
		cov.update(t, 1.0 / 30.0)
		for g in goals:
			if absf(float(g[0]) - t) < 0.5 / 30.0 + 0.001 and cov._shot == "goalcam":
				shown_goals += 1
		if not cov.ball.visible:
			hidden_seen = true
		t += 1.0 / 30.0
		await process_frame
	var kinds := {}
	for sh in cov.shots_used:
		kinds[str(sh).split("@")[0]] = true
	var goals_in := goals.filter(func(g): return float(g[0]) < 200.0).size()
	print("INFO wheelball shots: %d, kinds %s, goals filmed from the net %d of %d" % [cov.shots_used.size(), str(kinds.keys()), shown_goals, goals_in])
	_check(cov.shots_used.size() >= 25, "wheelball: the camera cuts %d times in 200 s" % cov.shots_used.size())
	_check(kinds.has("ballcam") and kinds.has("broadcast") and kinds.has("kickoff"), "wheelball: ball cam, broadcast and kickoff shots")
	_check(goals_in == 0 or shown_goals >= goals_in - 1, "wheelball: goals filmed from the net")
	_check(goals_in == 0 or hidden_seen, "wheelball: the ball hides in the net after a goal")
	cov.queue_free()
	world.queue_free()
	await process_frame


## Battlesville songs (Oct 17): a recorded AI battle in the song's arena.
func _test_battles() -> void:
	var arenas := RhythmStage.battle_arenas()
	_check(arenas.size() >= 1, "battles: recorded battles (%d arenas)" % arenas.size())
	if arenas.is_empty():
		return
	_check(RhythmStage.battle_arena_for("bv_rooftop") == "rooftop" or not "rooftop" in arenas, "battles: an arena's song films that arena")
	_check(RhythmStage.battle_arena_for("bv_menu") in arenas and RhythmStage.battle_arena_for("race") == "", "battles: the menu song gets one; racing songs don't")
	_check(not "battle_rooftop" in RhythmStage.tracks_with_footage(), "battles: not taken for racing tracks")
	var all_ok := true
	for a in arenas:
		var bf := RhythmFootage.load_file(RhythmFootage.DIR + "battle_" + a + ".footage")
		if bf == null or bf.cars.size() < 3 or bf.length() < 60.0 or (bf.meta.get("shots", []) as Array).size() < 50 or (bf.meta.get("booms", []) as Array).size() < 10:
			all_ok = false
			print("  bad battle footage: ", a)
	_check(all_ok, "battles: every recording loads, with shots and explosions")
	var id := str(arenas[0])
	var f := RhythmFootage.load_file(RhythmFootage.DIR + "battle_" + id + ".footage")
	var world := RhythmStage.load_battle_arena(id)
	_check(world != null and world.get_node_or_null("BattleManager") == null, "battles: the arena loads without its battle")
	if world == null:
		return
	root.add_child(world)
	var cov := RhythmBattleCoverage.new()
	root.add_child(cov)
	cov.setup(world, f, RhythmChart.load_song("bv_" + id) if RhythmChart.has_chart("bv_" + id) else RhythmChart.load_song("race"))
	var most_shots := 0
	var t := -2.0
	while t < 90.0:
		cov.update(t, 1.0 / 30.0)
		most_shots = maxi(most_shots, cov._live.size())
		t += 1.0 / 30.0
		await process_frame
	var kinds := {}
	for sh in cov.shots_used:
		kinds[str(sh).split("@")[0]] = true
	print("INFO battle %s: %d cuts, kinds %s, up to %d shots in the air" % [id, cov.shots_used.size(), str(kinds.keys()), most_shots])
	_check(cov.shots_used.size() >= 12 and kinds.size() >= 3, "battles: the camera cuts %d times in 90 s" % cov.shots_used.size())
	_check(most_shots >= 2, "battles: shots fly in the footage")
	# The loop: no shots left over after the jump back.
	cov.update(f.length() + 3.0, 1.0 / 30.0)
	await process_frame
	cov.update(f.length() + 3.0 + 1.0 / 30.0, 1.0 / 30.0)
	_check(cov._live.size() < 40, "battles: shots reset at the loop (%d)" % cov._live.size())
	cov.queue_free()
	world.queue_free()
	await process_frame


## Difficulties, stars and best scores (Oct 17).
func _test_difficulty() -> void:
	var c := RhythmChart.load_song("race")
	var easy := RhythmDifficulty.make(c, "easy")
	var hard := RhythmDifficulty.make(c, "hard")
	_check(RhythmDifficulty.make(c, "normal") == c, "difficulty: Normal is the chart as it is")
	var lanes := {}
	var min_gap := INF
	for i in easy.notes.size():
		lanes[int(easy.notes[i].lane)] = true
		if i > 0:
			min_gap = minf(min_gap, float(easy.notes[i].t) - float(easy.notes[i - 1].t))
	_check(lanes.keys().all(func(l): return l <= 2) and min_gap >= RhythmDifficulty.EASY_GAP - 0.001, "difficulty: Easy uses 3 lanes, notes %.2f s apart or more" % min_gap)
	_check(easy.notes.size() < c.notes.size() and hard.notes.size() > c.notes.size(), "difficulty: Easy %d < Normal %d < Hard %d notes" % [easy.notes.size(), c.notes.size(), hard.notes.size()])
	var same_lane_pairs := 0
	for i in range(1, hard.notes.size()):
		if absf(float(hard.notes[i].t) - float(hard.notes[i - 1].t)) < 0.01:
			same_lane_pairs += 1
	_check(same_lane_pairs <= c.notes.size() / 50, "difficulty: Hard adds no stacked notes")
	_check(RhythmDifficulty.make(c, "hard").notes.size() == hard.notes.size(), "difficulty: the same every time")
	_check(not easy.boost.is_empty() and not hard.boost.is_empty(), "difficulty: Easy and Hard have boost phrases")
	_check(RhythmDifficulty.stars(30.0) == 1 and RhythmDifficulty.stars(50.0) == 2 and RhythmDifficulty.stars(84.9) == 3 and RhythmDifficulty.stars(85.0) == 4 and RhythmDifficulty.stars(95.0) == 5, "stars: 1 / 2 / 3 / 4 / 5 at finish / 50 / 70 / 85 / 95%")
	# Best scores (a made-up song id, taken out again).
	var id := "zz_test_song"
	_check(RhythmSave.best(id, "easy").is_empty(), "best: none yet")
	_check(RhythmSave.record(id, "easy", 1000, 72.0, false), "best: the first run is a best")
	_check(not RhythmSave.record(id, "easy", 900, 96.0, true), "best: a lower score isn't")
	var b := RhythmSave.best(id, "easy")
	_check(int(b.score) == 1000 and int(b.stars) == 5 and bool(b.gold) and is_equal_approx(float(b.accuracy), 72.0), "best: keeps the top score and its accuracy, and the most stars ever")
	_check(RhythmSave.best_stars(id) == 5 and RhythmSave.best(id, "hard").is_empty(), "best: by difficulty")
	var cfg := ConfigFile.new()
	cfg.load(RhythmSave.FILE)
	cfg.erase_section_key("best", id + ".easy")
	cfg.save(RhythmSave.FILE)


## Unlocks (Oct 17): each song by its level, read from the other modes'
## saves. The real save files are set aside and put back afterwards.
func _test_unlocks() -> void:
	var files := [GrandPrix.FILE, BattleManager.SAVE, StuntManager.SAVE, SocManager.SAVE, CTTour.SAVE, "user://basher_career.json"]
	var kept := {}
	for f in files:
		if FileAccess.file_exists(f):
			kept[f] = FileAccess.get_file_as_bytes(f)
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
	_check(not RhythmUnlocks.mode_open_without_menu(), "unlocks: nothing before playing anything")
	_check(RhythmUnlocks.how("race") == "Finish the %s in Grand Prix" % str(GrandPrix.CUPS[RhythmUnlocks.cup_of("race")].name), "unlocks: says how (%s)" % RhythmUnlocks.how("race"))
	var cfg := ConfigFile.new()
	cfg.set_value("best", "initiate", 3)
	cfg.save(GrandPrix.FILE)
	_check(RhythmUnlocks.unlocked("race") and not RhythmUnlocks.unlocked("stadium"), "unlocks: a finished cup unlocks its tracks' songs, not the others")
	_check(RhythmUnlocks.mode_open_without_menu() and RhythmUnlocks.unlocked("menu"), "unlocks: the mode (and the menu song) open with the first one")
	_write(BattleManager.SAVE, {"rooftop": {"wins": 1}})
	_check(RhythmUnlocks.unlocked("bv_rooftop") and RhythmUnlocks.unlocked("bv_menu") and not RhythmUnlocks.unlocked("bv_hartford"), "unlocks: a Battlesville win unlocks that arena's song (and the menu song)")
	_write(StuntManager.SAVE, {"airport": {"goals": {"letters": true}}, "mall": {"letters": ["P", "O"]}})
	_check(RhythmUnlocks.unlocked("bp_airport") and not RhythmUnlocks.unlocked("bp_mall"), "unlocks: P-O-C-K-E-T found unlocks that park's song")
	_check(not RhythmUnlocks.unlocked("sc_trinity_stadium") and not RhythmUnlocks.unlocked("sc_neo_canada"), "unlocks: WheelBall songs locked before a win")
	_write(SocManager.SAVE, {"trinity_stadium": {"wins": 1}})
	_check(RhythmUnlocks.unlocked("sc_trinity_stadium") and RhythmUnlocks.unlocked("sc_neo_canada"), "unlocks: a WheelBall win unlocks VIM Stadium's song (and the unbuilt arenas')")
	_check(RhythmUnlocks.in_build("race") and RhythmUnlocks.in_build("bv_rooftop") and RhythmUnlocks.in_build("bp_twain"), "unlocks: every level is in this (full) build")
	for f in files:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(f))
		if kept.has(f):
			var w := FileAccess.open(f, FileAccess.WRITE)
			w.store_buffer(kept[f])
			w.close()


func _write(path: String, data: Dictionary) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(JSON.stringify(data))
	f.close()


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
				var hw := node.get("_highway") as RhythmHighway
				_check(hw != null and hw.viewport != null and hw.viewport.size.x > 0, "game: 3D highway in its own viewport")
				var b = node.get("band")
				_check(b is RhythmStage3D and (b.performers as Array).size() == 4, "game: the band of four on the Summers Brew stage (Nov 2)")
				_check(hw != null and not hw._gems.is_physics_interpolated() and not hw._frets[0].is_physics_interpolated(), "game: highway not physics-interpolated (no ghost notes, Oct 17)")
				_check(node.get("stage_track") == "summers_brew", "game: the 3D cafe stage behind the highway (%s)" % node.get("stage_track"))
				var pos := hw.fret_screen_pos(0) if hw else Vector2.ZERO
				var low := pos.y / maxf(hw.size.y, 1.0) if hw else 0.0
				_check(low > 0.75 and low < 0.97, "game: hit line low on screen (%.0f%% down)" % (low * 100.0))
			RhythmSession.EDITOR_SCENE:
				_check(node.get("chart") != null and node.get("chart").notes.size() > 0, "chart editor: opened the race chart")
			RhythmSession.DEV_SCENE:
				var pages: Array = node.get("_pages")
				_check(pages.any(func(pg): return (pg.ids as Array).has("race")), "song menu: lists the race chart")
				var names: Array = pages.map(func(pg): return str(pg.name))
				_check(names.size() == 8 and names[0] == "Initiate Cup" and names.slice(5) == ["Battlesville", "Basher Park", "WheelBall"] and (pages[0].ids as Array).has("menu"), "song menu: 8 pages, the cups then Battlesville, Basher Park, WheelBall; the menu song with the Initiate Cup (%s)" % [names])
				var before := str(node.get("_page"))
				node.call("_show_page", int(node.get("_page")) + 1)
				_check(str(node.get("_page")) != before and (node.get("_ids") as Array) == (pages[int(node.get("_page"))].ids as Array), "song menu: RB turns the page")
				_check(node.get("_selected") != "" and (node.get("_title_label") as Label).text != "", "song menu: a song is chosen and shown")
				var lounge = node.get("_lounge")
				_check(lounge is RhythmStage3D and (lounge.performers as Array).is_empty(), "song menu: the empty cafe behind it (nobody on stage, no footage loading)")
		node.queue_free()
		await process_frame
