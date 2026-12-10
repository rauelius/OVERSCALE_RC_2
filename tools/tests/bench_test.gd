extends SceneTree
## The graphics bench (Dec 8, Rauel Q7): a short run on the real Forward+
## renderer (software Vulkan is fine in the cloud: it proves the script, the
## files and the page, not the speed), then a simulated crash and resume.
##   BENCH_DIR=/tmp/bench_t BENCH_SIZE=640x360 xvfb-run -a -s "-screen 0 1280x720x24" \
##     godot --path . --rendering-method forward_plus --rendering-driver vulkan -s res://tools/tests/bench_test.gd
## (BENCH_QUICK=1 is set here: 3 settings, 2 stills each, 6 s races.)

var fails := 0
var checks := 0
var base := ""
var runner: BenchRunner
var settings_before := ""
var _wait := 0
var _case := ""


func _initialize() -> void:
	base = OS.get_environment("BENCH_DIR")
	if base == "":
		base = "/tmp/bench_t"
	OS.set_environment("BENCH_DIR", base)
	OS.set_environment("BENCH_QUICK", "1")
	OS.set_environment("BENCH_NO_QUIT", "1")
	if OS.get_environment("BENCH_SIZE") == "":
		OS.set_environment("BENCH_SIZE", "480x270")
	_case = OS.get_environment("CASE")
	match _case:
		"unit":
			_unit()
			_end.call_deferred()
		"launch":
			# One launch of Bench.bat's loop (BENCH_LOOP=1: a step, then the game closes).
			OS.set_environment("BENCH_LOOP", "1")
			runner = BenchRunner.new()
			root.add_child(runner)
		"empty":
			# A start with nothing to run: only to see which folder it picks.
			OS.set_environment("BENCH_ONLY", "none")
			runner = BenchRunner.new()
			root.add_child(runner)
		"check_run":
			_after_run()
			_end.call_deferred()
		"crash":
			_simulate_crash()
			_end.call_deferred()
		"check_resumed":
			_after_resume()
			_end.call_deferred()
		"check_two_folders":
			_check(_dirs().size() == 2, "after a finished run the next start is a new folder (%d folders)" % _dirs().size())
			_end.call_deferred()
		_:
			_check(false, "unknown CASE '%s'" % _case)
			_end.call_deferred()


func _process(_d: float) -> bool:
	if runner == null:
		return false
	_wait += 1
	if runner.finished or runner.stopped:
		print("LAUNCH %s" % ("finished" if runner.finished else "stopped after one step"))
		_end()
		return true
	if _wait > 60 * 60 * 20:
		_check(false, "the launch finished in time")
		_end()
		return true
	return false


func _unit() -> void:
	var plan := BenchRunner.make_plan(false)
	var ids := plan.map(func(s): return s.id)
	_check(plan.size() == 26, "the full plan has 26 steps (%d)" % plan.size())
	_check(ids.size() == Dictionary(ids.reduce(func(a, i): a[i] = 1; return a, {})).size(), "step ids are unique")
	_check(ids.slice(0, 3) == ["low", "medium", "high"], "Low, Medium, High come first")
	_check("ultra_all" in ids and "high_ssr" in ids and "high_fxaa" in ids and "high_msaa8" in ids, "the AA choices and the upgrades are in the plan")
	var tracks := {}
	for s in plan:
		tracks[s.track] = true
	_check(tracks.has("dudleytown") and tracks.has("backyard_canyon") and tracks.has("berlin_turnpike"), "Dudleytown plus two safety-check tracks")
	_check(BenchRunner.make_plan(true).size() == 3, "the quick plan has 3 steps")
	# (Effects Job 1, Rauel Q32) Spray and sparks, each on and off.
	var fx_on := plan.filter(func(s): return str(s.get("fx", "")) == "on").map(func(s): return s.id)
	var fx_off := plan.filter(func(s): return str(s.get("fx", "")) == "off").map(func(s): return s.id)
	_check(fx_on == ["fx_dirt_on", "fx_rail_on"] and fx_off == ["fx_dirt_off", "fx_rail_off"], "effect steps: Dirt Stadium and Backyard Canyon, each on and off (%s / %s)" % [fx_on, fx_off])
	# (Ground and walls Job 1, Rauel Q15/Q28) The four looks, each on and off,
	# on scenes the Bench already races on.
	var look_ids := plan.filter(func(s): return str(s.get("look", "")) != "").map(func(s): return s.id)
	_check(look_ids == ["look_ground_on", "look_ground_off", "look_walls_on", "look_walls_off", "look_tufts_on", "look_tufts_off", "look_mud_on", "look_mud_off"], "look steps: ground, walls, tufts, mud roads, each on and off (%s)" % [look_ids])
	var old_tracks := ["dudleytown", "backyard_canyon", "berlin_turnpike", "dirt_stadium"]
	var look_ok := true
	for s in plan:
		if str(s.get("look", "")) != "" and not (s.track in old_tracks):
			look_ok = false
	_check(look_ok, "the look steps use scenes the Bench already used")
	_check(BenchRunner.look_off("ground:off") == {"ground": true} and BenchRunner.look_off("mud_roads:off") == {"mud_roads": true}, "an 'off' look turns just its own key off")
	_check(BenchRunner.look_off("walls:on").is_empty() and BenchRunner.look_off("").is_empty() and BenchRunner.look_off("bogus:off").is_empty(), "'on', empty and unknown looks turn nothing off")
	GroundLook.bench_off = BenchRunner.look_off("tufts:off")
	_check(not GroundLook.on("tufts") and GroundLook.on("ground") and GroundLook.on("walls") and GroundLook.on("mud_roads"), "the step's switch is off and the other three stay on")
	GroundLook.bench_off = {}
	_check(GroundLook.on("tufts"), "and it is back on after the step")
	SurfaceFx.bench_off = true
	_check(not SurfaceFx.enabled(), "an 'effects off' step turns the Group 1 effects off")
	SurfaceFx.bench_off = false
	_check(SurfaceFx.enabled(), "and they are back on after it")
	# the numbers
	var ms := PackedFloat32Array()
	for i in 99:
		ms.append(10.0)
	ms.append(100.0)
	var st := BenchRunner.stats(ms)
	_check(is_equal_approx(float(st.worst_ms), 100.0) and int(st.over_50) == 1 and int(st.over_33) == 1 and int(st.over_17) == 1, "stats count the slow frame")
	_check(absf(float(st.avg_ms) - 10.9) < 0.01 and absf(float(st.fps) - 91.7) < 0.1, "stats average (%.2f ms, %.1f fps)" % [st.avg_ms, st.fps])
	_check(absf(float(st.low1_fps) - 10.0) < 0.01, "1%% low is the slowest 1%% of frames (%.1f fps)" % st.low1_fps)
	_check(int(BenchRunner.stats(PackedFloat32Array()).size) == 0, "stats of nothing don't fail")
	_check(not BenchRunner.allowed(), "the bench does not start without --bench")
	var spark := BenchRunner._spark(PackedFloat32Array([5.0, 40.0, 6.0]), PackedFloat32Array([0.0, 0.05, 0.12]))
	_check(spark.size() == 2 and float(spark[0]) == 40.0, "the little graph keeps the slowest frame of each 0.1 s")


func _after_run() -> void:
	var dirs := _dirs()
	_check(dirs.size() == 1, "one run folder (%d)" % dirs.size())
	if dirs.is_empty():
		return
	var d: String = base.path_join(dirs[0])
	for f in ["index.html", "results.json", "results.csv", "bench_log.txt", "progress.json"]:
		_check(FileAccess.file_exists(d.path_join(f)), "%s is there" % f)
	var res: Variant = JSON.parse_string(_read(d.path_join("results.json")))
	_check(res is Dictionary and res.has("results"), "results.json reads back")
	if not (res is Dictionary):
		return
	var prog: Variant = JSON.parse_string(_read(d.path_join("progress.json")))
	_check(prog is Dictionary and bool(prog.finished) and not bool(prog.get("aborted", false)), "progress.json says finished")
	var html := _read(d.path_join("index.html"))
	_check(html.contains("<img") and html.contains("Steady") and html.contains("High (as shipped)"), "the page shows the stills and the steady numbers")
	for id in ["high", "high_ssil", "ultra_no_ssr"]:
		var r: Dictionary = res.results.get(id, {})
		_check(r.get("status", "") == "done", "%s finished (%s: %s)" % [id, r.get("status", "none"), r.get("note", "")])
		var stills: Array = r.get("stills", [])
		_check(stills.size() == 2, "%s: 2 stills" % id)
		for s in stills:
			var p := d.path_join(str(s.file))
			_check(FileAccess.file_exists(p) and FileAccess.get_file_as_bytes(p).size() > 2000, "%s: %s saved" % [id, s.file])
			var img := Image.load_from_file(p)
			_check(img != null and img.get_width() == 480, "%s: picture is the window size (%s)" % [id, str(img.get_size()) if img else "unreadable"])
		var race: Dictionary = r.get("race", {})
		_check(not race.is_empty() and not race.has("error"), "%s: race measured (%s)" % [id, str(race.get("error", ""))])
		if race.has("all"):
			_check(int(race.frames) >= 2 and float(race.all.avg_ms) > 0.0, "%s: %d frames, %.1f ms" % [id, race.frames, race.all.avg_ms])
			_check(int(race.racers) == 8, "%s: 8 racers on the grid (%d)" % [id, race.racers])
			_check(int(race.first.size) > 0, "%s: the first 5 s have frames" % id)
			_check(race.spark.size() >= 1, "%s: the graph has points" % id)
	# stronger looks only in the steps that ask
	var ssil: Dictionary = res.results.get("high_ssil", {})
	_check(ssil.get("up", []) == ["ssil"], "high_ssil switches on the bounced light only")
	_check(not FileAccess.file_exists(base.path_join("continue.flag")), "the continue flag is gone when the run is over")


func _simulate_crash() -> void:
	var dirs := _dirs()
	if dirs.is_empty():
		return
	var d: String = base.path_join(dirs[0])
	var prog: Dictionary = JSON.parse_string(_read(d.path_join("progress.json")))
	prog.finished = false
	prog.steps["high_ssil"] = "running"
	prog.phase = "race"
	var res: Dictionary = JSON.parse_string(_read(d.path_join("results.json")))
	res.results.erase("high_ssil")
	_write(d.path_join("progress.json"), JSON.stringify(prog))
	_write(d.path_join("results.json"), JSON.stringify(res))
	_write(base.path_join("continue.flag"), "more steps to run\n")


func _after_resume() -> void:
	var dirs := _dirs()
	_check(dirs.size() == 1, "the unfinished run was picked up, not a new folder (%d folders)" % dirs.size())
	if dirs.is_empty():
		return
	var d: String = base.path_join(dirs[0])
	var res: Dictionary = JSON.parse_string(_read(d.path_join("results.json")))
	var r: Dictionary = res.results.get("high_ssil", {})
	_check(r.get("status", "") == "crashed", "the step the game died in is marked crashed (%s)" % r.get("status", "none"))
	_check(str(r.get("note", "")).contains("closed"), "the note says the game closed")
	_check(res.results.get("high", {}).get("status", "") == "done", "the finished steps are kept")
	_check(res.results.get("ultra_no_ssr", {}).get("status", "") == "done", "steps after it are kept too")
	var html := _read(d.path_join("index.html"))
	_check(html.contains("crashed") and html.contains("The game closed during"), "the page says what happened")
	var prog: Dictionary = JSON.parse_string(_read(d.path_join("progress.json")))
	_check(bool(prog.finished), "the resumed run finishes")
	var log_text := _read(d.path_join("bench_log.txt"))
	_check(log_text.contains("RESUMED after the game closed"), "the log says RESUMED")


func _end() -> bool:
	print("BENCH_TEST %d checks, %d failed" % [checks, fails])
	quit(1 if fails > 0 else 0)
	return true


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		fails += 1
	print("%s  %s" % ["PASS" if ok else "FAIL", what])


func _dirs() -> Array:
	var out: Array = []
	var d := DirAccess.open(base)
	if d:
		for n in d.get_directories():
			out.append(n)
	out.sort()
	return out


func _read(path: String) -> String:
	return FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""


func _write(path: String, text: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	f.close()


func _rm(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	var d := DirAccess.open(path)
	for n in d.get_directories():
		_rm(path.path_join(n))
	for n in d.get_files():
		DirAccess.remove_absolute(path.path_join(n))
	DirAccess.remove_absolute(path)
