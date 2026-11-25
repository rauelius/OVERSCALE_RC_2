extends SceneTree
## (Nov 25, Rauel Q37) Amelia & Jozi's tutorials, run headless:
## - the data: 4 modes, every line once, every clip there, keys filled
##   (no "[key]" left), the catch steps between Wheel-Ball's trick and goal;
## - each tutorial: the car held during the intro, then every step in order,
##   the step's lines before it moves on, nothing done by itself, a reminder
##   after 12 s (Racing's first step), the goodbye, back to the menu with
##   the checkmark; Racing's final lap is a fresh 1-lap race with 3 dummies;
## - some real done-checks from the car's state (drift, boost, hover, trick,
##   slam, Basher Park's tricks, Wheel-Ball's ball cam);
## - skipping (Tutorial.leave(false)) gives no checkmark;
## - the menus: TUTORIAL last before Back in all four, with the checkmark.
##   godot --headless --fixed-fps 60 --path . -s res://tools/tests/tutorial_test.gd
var fails := 0
var order := ["racing", "battle", "basher", "wheelball"]
var mi := 0
var t := 0
var runner: TutorialRunner
var phase := "load"
var seen_steps: Array = []
var held_ok := true
var auto_done: Array = []
var step_t := 0
var reminder_tested := false
var saved_cfg := ""


func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok:
		fails += 1


func _initialize() -> void:
	if FileAccess.file_exists(Tutorial.SAVE):
		saved_cfg = FileAccess.get_file_as_string(Tutorial.SAVE)
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Tutorial.SAVE))
	Tutorial.reload_save()
	TutorialRunner.test_fast = true
	_data_checks()
	Roster.choose(0)
	Garage.choose(0)
	_start_mode()


func _data_checks() -> void:
	var files := {}
	for m in Tutorial.MODES:
		var d := Tutorial.data(m)
		check(d.has("intro") and d.has("steps") and d.has("goodbye"), "%s: intro, steps, goodbye" % m)
		for l in d.intro + d.goodbye:
			files[str(l[3])] = true
		for s in d.steps:
			check(not str(s.screen).contains("[key]"), "%s %s: keys filled (%s)" % [m, s.id, s.screen])
			for l in s.lines + s.reminder:
				files[str(l[3])] = true
	check(files.size() == 176, "176 lines (%d)" % files.size())
	var missing := 0
	for f in files:
		if not ResourceLoader.exists(Tutorial.VOICE % f):
			missing += 1
	check(missing == 0, "every line has its clip (%d missing)" % missing)
	var ids: Array = Tutorial.data("wheelball").steps.map(func(s): return str(s.id))
	check(ids.slice(6, 11) == ["trick", "fill", "catch", "release", "goal"], "Wheel-Ball: the catch steps after the trick, before the goal %s" % [ids])


func _start_mode() -> void:
	var m: String = order[mi]
	seen_steps = []
	auto_done = []
	held_ok = true
	runner = null
	t = 0
	Tutorial.mode = m
	Tutorial.resume = ""
	Tutorial.launch(self)
	phase = "run"


func _find_runner() -> TutorialRunner:
	var cs := current_scene
	if cs == null:
		return null
	return cs.find_child("TutorialRunner", true, false) as TutorialRunner


func _physics_process(_d: float) -> bool:
	t += 1
	if t > 60 * 240:
		check(false, "%s timed out (phase %s, step %s)" % [order[mi] if mi < order.size() else "?", phase, runner.step_id() if runner and is_instance_valid(runner) else "?"])
		return _end()
	match phase:
		"run":
			return _run()
		"menu":
			return _menu()
	return false


func _run() -> bool:
	var m: String = order[mi]
	if runner == null or not is_instance_valid(runner):
		runner = _find_runner()
		if runner == null:
			# Back on the menu: this tutorial's over.
			if current_scene and current_scene.scene_file_path == "res://scenes/menu.tscn" and seen_steps.size() > 0:
				_mode_done(m)
			return false
		return false
	var a := runner.adapter
	if runner.phase == "intro":
		var c := a.car()
		if c and t > 30 and c.controls_enabled:
			held_ok = false
		return false
	if runner.phase != "step":
		return false
	var id := runner.step_id()
	if seen_steps.is_empty() or seen_steps[-1] != id:
		if not seen_steps.is_empty() and seen_steps[-1] == "final" and id == "final":
			pass
		seen_steps.append(id)
		step_t = 0
		if seen_steps.size() == 1:
			check(held_ok, "%s: car held still during the intro" % m)
	step_t += 1
	if runner._step_done:
		return false
	if not runner._lines_over:
		if a.check(id, 0.0) and step_t < 5:
			auto_done.append(id)
		return false
	# Racing's first step: wait for the reminder once.
	if m == "racing" and id == "drive" and not reminder_tested:
		if runner.reminders_played == 0:
			return false
		reminder_tested = true
		check(true, "racing: the reminder after 12 s")
	if m == "racing" and id == "final" and not a.get("final_race"):
		return false   # (the reaction lines, then it loads the 1-lap race itself)
	if m == "racing" and id == "final":
		var rm: RaceManager = a.get("rm")
		var bots := rm.racers.filter(func(r): return (r.car as RCCar).bot).size()
		if not seen_steps.has("final_checked"):
			seen_steps.append("final_checked")
			check(bots == 3 and rm.laps == 1, "racing final: a 1-lap race against 3 dummies (%d bots, %d laps)" % [bots, rm.laps])
	_real_checks(m, id, a)
	runner.complete_step()
	return false


## A few done-checks from the car's own state.
func _real_checks(m: String, id: String, a: TutorialMode) -> void:
	var c := a.car()
	if c == null:
		return
	match [m, id]:
		["racing", "drift"]:
			c.is_drifting = true
			c._drift_time = 1.1
			check(a.check(id, 0.016), "racing drift: a 1 s drift counts")
			c.is_drifting = false
		["racing", "slam"]:
			c.slammed.emit(false)
			check(a.check(id, 0.016), "racing slam: a slam counts")
		["racing", "combs"]:
			c.add_combs(4)
			check(a.check(id, 0.016), "racing combs: 4 picked up count")
		["basher", "roll"]:
			(a.get("sm") as StuntManager).rig.trick_done.emit("BARREL ROLL", 150)
			check(a.check(id, 0.016), "basher roll: a BARREL ROLL counts")
		["basher", "combo"]:
			(a.get("sm") as StuntManager).rig.combo_banked.emit(900, 300, 3, ["BACKFLIP", "TRANSFER", "SLAM BOUNCE"])
			check(a.check(id, 0.016), "basher combo: a banked combo of 3 counts")
		["wheelball", "cam"]:
			var rig := (a.get("sm") as SocManager).rigs[c] as SocRig
			check(not rig.ball_cam, "wheelball cam: starts in car cam")
			rig.ball_cam = true
			check(a.check(id, 0.016), "wheelball cam: switching ball cam on counts")


func _mode_done(m: String) -> void:
	var want: Array = Tutorial.data(m).steps.map(func(s): return str(s.id))
	var got := seen_steps.filter(func(s): return s != "final_checked")
	if m == "racing":
		# (final shows twice: before and after the fresh race)
		var dedup: Array = []
		for s in got:
			if dedup.is_empty() or dedup[-1] != s:
				dedup.append(s)
		got = dedup
	check(got == want, "%s: every step in order %s" % [m, got])
	check(auto_done.is_empty(), "%s: no step done by itself %s" % [m, auto_done])
	check(Tutorial.done(m), "%s: checkmark saved" % m)
	check(not Tutorial.active(), "%s: back on the menu, tutorial off" % m)
	mi += 1
	if mi < order.size():
		_start_mode()
	else:
		phase = "menu"
		t = 0


func _menu() -> bool:
	if t == 5:
		# Skipping: no checkmark.
		Tutorial.reload_save()
		var cfg := ConfigFile.new()
		cfg.load(Tutorial.SAVE)
		cfg.set_value("done", "battle", false)
		cfg.save(Tutorial.SAVE)
		Tutorial.reload_save()
		Tutorial.mode = "battle"
		Tutorial.leave(self, false)
	if t == 40:
		check(not Tutorial.done("battle"), "skipped: no checkmark")
		var menu := current_scene
		for sub in ["racing", "battle", "basher", "soccar"]:
			menu.call("_sub", sub, 0)
			var bs: Array = menu.get("_buttons")
			var names: Array = bs.map(func(b): return str((b as Button).text).strip_edges().to_upper())
			var want := "TUTORIAL" if sub == "battle" else "TUTORIAL ✓"
			check(names.size() >= 2 and names[-2] == want and names[-1] == "BACK", "%s menu: %s last before Back %s" % [sub, want, names])
		return _end()
	return false


func _end() -> bool:
	TutorialRunner.test_fast = false
	Tutorial.mode = ""
	if saved_cfg != "":
		var f := FileAccess.open(Tutorial.SAVE, FileAccess.WRITE)
		f.store_string(saved_cfg)
		f.close()
	else:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Tutorial.SAVE))
	print("TUTORIAL TEST: ", "ok" if fails == 0 else "%d FAILED" % fails)
	quit(0 if fails == 0 else 1)
	return true
