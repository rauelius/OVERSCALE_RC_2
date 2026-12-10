class_name BenchRunner
extends Node
## (Dec 8, Rauel: "maximize the visuals for this sequel", Q7) The graphics bench.
## Double-click Bench.bat (Windows) or bench.sh (Linux) next to the game: it
## plays a fixed script on Dudleytown (and a safety check on two more tracks)
## at 1920x1080 with vsync off, for every setting in the plan, and writes one
## folder per run next to the game: Bench/<machine>_<date>/ with
##   index.html      the whole run: stills side by side, numbers under each
##   results.json    the same numbers for reading by a program
##   bench_log.txt   a line per step and per second (still there after a crash)
##   progress.json   what finished; a step the game died in is marked and
##                   skipped the next time Bench is started (the run resumes)
##   stills/         the 5 fixed-camera pictures of every setting
## Each setting gets 5 stills and an 8-car race (a bot drives your car) timed
## for 20 s from the green light; the first 5 s are reported apart from the
## steady rest, since that is where shaders compile and hitches live.
## Windows and Linux Early Access only. Nothing here touches the player's saves.

const CAMS := [
	["Boardwalk", Vector3(221, 2.4, 90), Vector3(222, 1.0, 114)],
	["Manor corner", Vector3(330, 3.0, 160), Vector3(345, 1.5, 160)],
	["Forest road wall", Vector3(-112, 3.4, 0), Vector3(-98, 1.5, 8)],
	["Cellar", Vector3(415, -1.0, 134), Vector3(420, -3.6, 118)],
	["Boardwalk fascia", Vector3(300, 2.5, 120), Vector3(290, 1.0, 128)],
]
const RACE_SECS := 20.0
const FIRST_SECS := 5.0
const WARMUP_FRAMES := 25
const MEASURE_FRAMES := 20
const GOAL_FPS := 60.0
const STEP_TIMEOUT := 300.0   # seconds a race gets to reach its green light before the step is given up on

var _quick := false
var _size := Vector2i(1920, 1080)
var _race_secs := RACE_SECS
var _warm := WARMUP_FRAMES
var _measure := MEASURE_FRAMES
var _min_frames := 20
var _cams: Array = CAMS
var _base := ""
var _dir := ""
var _run_name := ""
var _plan: Array = []
var _results: Dictionary = {}     # id -> result dictionary
var _progress := {"steps": {}, "finished": false, "phase": ""}
var _info := {}
var _label: Label
var _layer: CanvasLayer
var _abort := false
var _compat := false
var _rid: RID
var _resumed := false
var _log_file: FileAccess
var finished := false             # for tests: the whole run is done
var stopped := false              # for tests: loop mode did its one step and handed over
var _loop := false                # one step a launch (Bench.bat starts the game again for the next)
var _marked: Array = []           # steps this launch found the game had died in
var summary := ""


## Whether `-- --bench` may start the bench here: PC Early Access only.
static func allowed() -> bool:
	var a := OS.get_cmdline_user_args()
	return ("--bench" in a or "--bench-loop" in a) and not OS.has_feature("mobile") and not Edition.is_demo()


## The plan: [{id, label, track, quality, aa, up, stills}]. Dudleytown first
## on every quality, then the safety check on two other tracks, then the
## anti-aliasing choices and the upgrades one at a time and together.
static func make_plan(quick: bool = false) -> Array:
	var p: Array = []
	p.append(_step("low", "Low", "low"))
	p.append(_step("medium", "Medium", "medium"))
	p.append(_step("high", "High (as shipped)", "high"))
	p.append(_step("backyard_high", "Backyard Canyon, High", "high", "backyard_canyon", "default", [], false))
	p.append(_step("berlin_high", "Berlin Turnpike, High", "high", "berlin_turnpike", "default", [], false))
	p.append(_step("high_aa_off", "High, no anti-aliasing", "high", "dudleytown", "off"))
	p.append(_step("high_fxaa", "High, FXAA only", "high", "dudleytown", "fxaa"))
	p.append(_step("high_msaa8", "High, MSAA 8x", "high", "dudleytown", "msaa8"))
	p.append(_step("high_ssil", "High + bounced light / stronger AO", "high", "dudleytown", "default", ["ssil"]))
	p.append(_step("high_vol", "High + volumetric fog / sun shafts", "high", "dudleytown", "default", ["vol"]))
	p.append(_step("high_dof", "High + far-distance blur", "high", "dudleytown", "default", ["dof"]))
	p.append(_step("high_ssr", "High + reflections (SSR)", "high", "dudleytown", "default", ["ssr"]))
	p.append(_step("ultra_no_ssr", "Ultra preview (all but SSR)", "high", "dudleytown", "default", ["ssil", "vol", "dof"]))
	p.append(_step("ultra_all", "Ultra preview (all four)", "high", "dudleytown", "default", ["ssil", "vol", "dof", "ssr"]))
	# (Dec 8, Rauel Q32, effects Job 1) The ground and spark effects, each with
	# the effects on and off, so the difference is the cost: spray, muddy cars
	# and splats on Dirt Stadium's dirt; sparks and confetti poked at the car
	# every 4 s on Backyard Canyon (the bench's races don't finish or grind).
	p.append(_step("fx_dirt_on", "Dirt Stadium, High, ground effects on", "high", "dirt_stadium", "default", [], false, "on"))
	p.append(_step("fx_dirt_off", "Dirt Stadium, High, ground effects off", "high", "dirt_stadium", "default", [], false, "off"))
	p.append(_step("fx_rail_on", "Backyard Canyon, High, sparks and confetti on", "high", "backyard_canyon", "default", [], false, "on"))
	p.append(_step("fx_rail_off", "Backyard Canyon, High, sparks and confetti off", "high", "backyard_canyon", "default", [], false, "off"))
	# (Dec 10, Rauel Q15, ground and walls Job 1) The four new looks, each on and
	# off, on scenes the Bench already races on (Q28): the grass, the castle
	# stone and the toy tufts on Dudleytown, the mud and dirt roads on Dirt Stadium.
	# The "look" field is "<tuning.cfg key>:on|off"; "off" is the same as turning
	# that key off in tuning.cfg, for this step only.
	p.append(_step("look_ground_on", "Dudleytown, High, ground texture on", "high", "dudleytown", "default", [], false, "", "ground:on"))
	p.append(_step("look_ground_off", "Dudleytown, High, ground texture off", "high", "dudleytown", "default", [], false, "", "ground:off"))
	p.append(_step("look_walls_on", "Dudleytown, High, wall stone on", "high", "dudleytown", "default", [], false, "", "walls:on"))
	p.append(_step("look_walls_off", "Dudleytown, High, wall stone off", "high", "dudleytown", "default", [], false, "", "walls:off"))
	p.append(_step("look_tufts_on", "Dudleytown, High, toy grass tufts on", "high", "dudleytown", "default", [], false, "", "tufts:on"))
	p.append(_step("look_tufts_off", "Dudleytown, High, toy grass tufts off", "high", "dudleytown", "default", [], false, "", "tufts:off"))
	p.append(_step("look_mud_on", "Dirt Stadium, High, mud and dirt roads on", "high", "dirt_stadium", "default", [], false, "", "mud_roads:on"))
	p.append(_step("look_mud_off", "Dirt Stadium, High, mud and dirt roads off", "high", "dirt_stadium", "default", [], false, "", "mud_roads:off"))
	if quick:
		return [p[2], p[8], p[12]]
	return p


static func _step(id: String, label: String, quality: String, track: String = "dudleytown", aa: String = "default", up: Array = [], stills: bool = true, fx: String = "", look: String = "") -> Dictionary:
	return {"id": id, "label": label, "quality": quality, "track": track, "aa": aa, "up": up, "stills": stills, "fx": fx, "look": look}


## "ground:off" -> the tuning.cfg key turned off for this step; anything else -> {}.
static func look_off(look: String) -> Dictionary:
	var d := {}
	var parts := look.split(":")
	if parts.size() == 2 and parts[1] == "off" and parts[0] in GroundLook.KEYS:
		d[parts[0]] = true
	return d


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_quick = OS.get_environment("BENCH_QUICK") == "1"
	_loop = "--bench-loop" in OS.get_cmdline_user_args() or OS.get_environment("BENCH_LOOP") == "1"
	if OS.get_environment("BENCH_SIZE") != "":
		var wh := OS.get_environment("BENCH_SIZE").split("x")
		_size = Vector2i(int(wh[0]), int(wh[1]))
	if OS.get_environment("BENCH_RACE_SECS") != "":
		_race_secs = float(OS.get_environment("BENCH_RACE_SECS"))
	elif _quick:
		_race_secs = 6.0
	if _quick:
		# (Only the test sets BENCH_QUICK: software drawing runs at a frame a second.)
		_cams = CAMS.slice(0, 2)
		_warm = 3
		_measure = 3
		_min_frames = 2
	_plan = make_plan(_quick)
	# BENCH_ONLY=id1,id2 keeps just those steps (for looking into one of them).
	if OS.get_environment("BENCH_ONLY") != "":
		var only := OS.get_environment("BENCH_ONLY").split(",")
		_plan = make_plan(false).filter(func(st): return st.id in only)
	_layer = CanvasLayer.new()
	_layer.layer = 120
	add_child(_layer)
	_label = Label.new()
	_label.position = Vector2(16, 12)
	_label.add_theme_font_size_override("font_size", 22)
	_label.add_theme_color_override("font_color", Color.WHITE)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 6)
	_layer.add_child(_label)
	_run.call_deferred()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_abort = true


# ---------------------------------------------------------------- the run

func _run() -> void:
	await get_tree().process_frame
	_compat = RenderingServer.get_current_rendering_method() == "gl_compatibility"
	_setup_folder()
	_setup_window()
	await get_tree().process_frame
	_rid = get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_rid, true)
	AudioServer.set_bus_mute(0, true)   # (a long bench in silence)
	_info = _hardware()
	_log("=== Overscale RC 2 bench %s  %s ===" % [Edition.version(), Edition.tag()])
	_log("machine %s   GPU %s   %s / %s   window %dx%d   rendering scale for 1080p %.0f%%" % [
		_info.machine, _info.gpu, _info.method, _info.driver, _info.window.x, _info.window.y, float(_info.render_scale)])
	if _launches_too_many():
		_log("Too many restarts for one run: stopping it here.")
		_progress.aborted = true
		_abort = true
	if not _marked.is_empty():
		_log("RESUMED after the game closed: %s marked crashed and skipped." % ", ".join(_marked))
	elif _resumed:
		_log("Carrying on with the run in %s." % _run_name)
	if _loop:
		_write_flag()
	for i in _plan.size():
		var step: Dictionary = _plan[i]
		var id: String = step.id
		var st := str(_progress.steps.get(id, ""))
		if st == "done" or st == "crashed" or st == "skipped" or st == "failed":
			continue
		if _abort:
			break
		_progress.steps[id] = "running"
		_progress.phase = "starting"
		_save_progress()
		_set_label("Bench %d of %d: %s\nEsc stops the run" % [i + 1, _plan.size(), step.label])
		var res: Dictionary = await _do_step(step, i)
		_results[id] = res
		_progress.steps[id] = res.status
		_progress.phase = ""
		_save_progress()
		_save_results()
		_write_html()
		_log("--- %s: %s" % [id, res.status])
		if _loop and not _abort and _pending() > 0:
			# One step a launch: the game starts again for the next (a clean start
			# each time, and a step that kills the game costs only that step).
			_log_file = null
			stopped = true
			if OS.get_environment("BENCH_NO_QUIT") != "1":
				get_tree().quit()
			return
	for step in _plan:
		if not _results.has(step.id) and str(_progress.steps.get(step.id, "")) == "":
			_results[step.id] = _blank(step, "not run", "The run was stopped before this step.")
	_progress.finished = true
	_progress.aborted = _abort
	_save_progress()
	_save_results()
	_write_html()
	_clear_flag()
	# (the switches the steps used go back to what tuning.cfg says)
	SurfaceFx.bench_off = false
	GroundLook.bench_off = {}
	summary = _summary_text()
	_log("=== done. %s ===" % ProjectSettings.globalize_path(_dir))
	_log_file = null
	_set_label("Bench finished.\nResults: %s\nopen index.html in that folder." % ProjectSettings.globalize_path(_dir))
	finished = true
	if OS.get_environment("BENCH_NO_QUIT") != "1":
		await get_tree().create_timer(10.0).timeout
		get_tree().quit()


## Steps that have not been tried yet.
func _pending() -> int:
	var n := 0
	for s in _plan:
		var st := str(_progress.steps.get(s.id, ""))
		if not (st == "done" or st == "crashed" or st == "skipped" or st == "failed"):
			n += 1
	return n


## A start that crashes before it can mark anything would loop for ever:
## a run gets this many launches (a step each, plus a few for crashes).
func _launches_too_many() -> bool:
	return int(_progress.get("launches", 1)) > _plan.size() * 2 + 4


## continue.flag next to the Bench folders tells Bench.bat / bench.sh to start
## the game again; it goes when the run is over.
func _flag_path() -> String:
	return _base.path_join("continue.flag")


func _write_flag() -> void:
	var f := FileAccess.open(_flag_path(), FileAccess.WRITE)
	if f:
		f.store_string("more steps to run\n")
		f.close()


func _clear_flag() -> void:
	if FileAccess.file_exists(_flag_path()):
		DirAccess.remove_absolute(_flag_path())


func _do_step(step: Dictionary, index: int) -> Dictionary:
	var up: Array = step.up
	if _compat and (up.size() > 0 or step.quality == "ultra"):
		return _blank(step, "skipped", "Compatibility mode has no bounced light, volumetric fog or reflections.")
	var res := _blank(step, "done", "")
	_apply_settings(step)
	await get_tree().process_frame
	await get_tree().process_frame
	if step.stills:
		_progress.phase = "stills"
		_save_progress()
		res.stills = await _stills(step)
	_progress.phase = "race"
	_save_progress()
	var race: Dictionary = await _race(step)
	res.race = race
	if race.has("error"):
		res.status = "failed"
		res.note = str(race.error)
	return res


func _blank(step: Dictionary, status: String, note: String) -> Dictionary:
	return {"id": step.id, "label": step.label, "track": step.track, "quality": step.quality, "aa": step.aa, "up": step.up,
		"fx": str(step.get("fx", "")), "look": str(step.get("look", "")), "status": status, "note": note, "stills": [], "race": {}}


func _apply_settings(step: Dictionary) -> void:
	# Nothing here is saved: save_settings() is never called.
	var S := _settings()
	S.set("quality", step.quality)
	S.set("render_scale", float(_info.get("render_scale", 100.0)))
	S.set("vsync", false)
	S.set("frame_cap", 60)       # ("Normal" on PC: as fast as the screen allows; vsync is off anyway)
	S.set("window_mode", "windowed")
	S.call("apply_frame_rate")
	Engine.max_fps = 0
	S.call("apply_graphics")
	BenchFx.apply_aa(get_viewport(), step.aa)
	RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_HIGH, false, 0.5, 3, 50.0, 300.0)
	RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_MEDIUM, false, 0.5, 4, 50.0, 300.0)


## The scene with this step's extras on.
func _load_track(step: Dictionary, mode: String) -> Node:
	RaceSetup.mode = mode
	RaceSetup.opponents = 7
	# (Effects Job 1) "off" steps: every Group 1 effect off, as tuning.cfg would.
	SurfaceFx.bench_off = str(step.get("fx", "")) == "off"
	# (Ground and walls Job 1) The same for the four looks: only the one this step names.
	GroundLook.bench_off = look_off(str(step.get("look", "")))
	OS.set_environment("INTRO", "0")
	OS.set_environment("NO_REPLAY", "1")
	var main := (load("res://scenes/tracks/%s.tscn" % step.track) as PackedScene).instantiate()
	get_tree().root.add_child(main)
	# (Settings gates the environment as the track is added; the extras go on after.)
	await get_tree().process_frame
	await get_tree().process_frame
	var we := _first(main, "WorldEnvironment") as WorldEnvironment
	var sun := _first(main, "DirectionalLight3D") as DirectionalLight3D
	BenchFx.reset(we, sun)
	_settings().call("apply_graphics")
	BenchFx.apply_aa(get_viewport(), step.aa)
	if step.up.size() > 0:
		BenchFx.apply(we, sun, step.up)
	return main


## (A class script can't name the autoload directly: tests load it before the autoloads exist.)
func _settings() -> Node:
	return get_node("/root/Settings")


static func _machine() -> String:
	for v in ["COMPUTERNAME", "HOSTNAME", "HOST", "NAME"]:
		if OS.get_environment(v) != "":
			return OS.get_environment(v)
	return "pc"


func _first(root: Node, cls: String) -> Node:
	var found := root.find_children("*", cls, true, false)
	return found[0] if found.size() > 0 else null


func _free_track(main: Node) -> void:
	if is_instance_valid(main):
		main.queue_free()
	for i in 6:
		await get_tree().process_frame


# ---------------------------------------------------------------- the stills

func _stills(step: Dictionary) -> Array:
	var out: Array = []
	var t_load := Time.get_ticks_usec()
	var main: Node = await _load_track(step, "time_trial")
	var load_ms := (Time.get_ticks_usec() - t_load) / 1000.0
	_log("%s: stills, track loaded in %.0f ms" % [step.id, load_ms])
	var cam := Camera3D.new()
	cam.far = 4000.0
	main.add_child(cam)
	_label.visible = false
	var n := 0
	for c in _cams:
		_progress.phase = "stills %d" % (n + 1)
		_save_progress()
		cam.look_at_from_position(c[1], c[2])
		cam.current = true
		var ms := PackedFloat32Array()
		var gpu := 0.0
		var cpu := 0.0
		var last := Time.get_ticks_usec()
		for f in _warm + _measure:
			_hide_layers(main)
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			if f >= _warm:
				ms.append((now - last) / 1000.0)
				gpu += RenderingServer.viewport_get_measured_render_time_gpu(_rid)
				cpu += RenderingServer.viewport_get_measured_render_time_cpu(_rid)
			last = now
		var file := "stills/%s_%d.png" % [step.id, n]
		get_viewport().get_texture().get_image().save_png(_dir.path_join(file))
		var st := stats(ms)
		out.append({"name": c[0], "file": file, "avg_ms": st.avg_ms, "gpu_ms": gpu / _measure, "cpu_ms": cpu / _measure,
			"draws": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			"prims": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)})
		_log("%s: still %d %s  %.1f ms  gpu %.1f ms" % [step.id, n, c[0], st.avg_ms, gpu / _measure])
		n += 1
	cam.queue_free()
	_label.visible = true
	await _free_track(main)
	return out


func _hide_layers(main: Node) -> void:
	for l in main.find_children("*", "CanvasLayer", true, false):
		(l as CanvasLayer).visible = false


# ---------------------------------------------------------------- the race

func _race(step: Dictionary) -> Dictionary:
	var t_load := Time.get_ticks_usec()
	var main: Node = await _load_track(step, "race")
	var load_ms := (Time.get_ticks_usec() - t_load) / 1000.0
	var car := main.get_node_or_null("Car") as RCCar
	var rm := main.get_node_or_null("RaceManager")
	var route := main.get_node_or_null("Roads/MainRoad") as Path3D
	if car == null or rm == null or route == null:
		await _free_track(main)
		return {"error": "The track has no car, race manager or main road to drive."}
	var racers_n: int = rm.racers.size()
	_log("%s: race, track loaded in %.0f ms, %d racers" % [step.id, load_ms, racers_n])
	var racing := 1 # RaceManager.State.RACING
	var frames := PackedFloat32Array()    # frame ms inside the window
	var times := PackedFloat32Array()     # seconds since GO for each frame
	var gpus := PackedFloat32Array()
	var cpus := PackedFloat32Array()
	var draws := 0.0
	var prims := 0.0
	var pipelines_go := 0
	var pipelines_5 := -1
	var pipelines_end := 0
	var vram := 0.0
	var go_time := -1.0
	var begun := Time.get_ticks_usec()
	var last := begun
	var next_log := 1.0
	var error := ""
	var item_f := 0
	var next_poke := 1.0  # seconds after the go: the "effects on" steps poke the effects every 4 s
	while true:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var dt := (now - last) / 1000.0
		last = now
		if _abort:
			error = "Stopped with Esc."
			break
		if (now - begun) / 1000000.0 > STEP_TIMEOUT:
			error = "The race did not start in time."
			break
		_drive(car, route, item_f)
		item_f += 1
		if str(step.get("fx", "")) == "on" and go_time >= 0.0 and now / 1000000.0 - go_time >= next_poke:
			next_poke += 4.0
			_fx_poke(main, car)
		var state := int(rm.get("state"))
		if go_time < 0.0:
			if state == racing:
				go_time = now / 1000000.0
				pipelines_go = _pipelines()
				_set_label("Bench: %s\nrace running" % step.label)
			continue
		var t := now / 1000000.0 - go_time
		frames.append(dt)
		times.append(t)
		gpus.append(RenderingServer.viewport_get_measured_render_time_gpu(_rid))
		cpus.append(RenderingServer.viewport_get_measured_render_time_cpu(_rid))
		draws += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		prims += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		vram = maxf(vram, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)
		if pipelines_5 < 0 and t >= FIRST_SECS:
			pipelines_5 = _pipelines()
		if t >= next_log:
			_log("%s: t=%2.0f s  %.0f fps  gpu %.1f ms" % [step.id, t, 1000.0 / maxf(dt, 0.001), gpus[gpus.size() - 1]])
			next_log += 1.0
		if t >= _race_secs:
			break
	pipelines_end = _pipelines()
	await _free_track(main)
	if error != "" or frames.size() < _min_frames:
		return {"error": error if error != "" else "No frames were measured."}
	var n := frames.size()
	var first := PackedFloat32Array()
	var steady := PackedFloat32Array()
	var g_first := 0.0
	var g_steady := 0.0
	for i in n:
		if times[i] < FIRST_SECS:
			first.append(frames[i])
			g_first += gpus[i]
		else:
			steady.append(frames[i])
			g_steady += gpus[i]
	var all := stats(frames)
	var race := {
		"secs": _race_secs, "frames": n, "load_ms": load_ms, "racers": racers_n,
		"all": all, "first": stats(first), "steady": stats(steady),
		"gpu_first": g_first / maxf(first.size(), 1), "gpu_steady": g_steady / maxf(steady.size(), 1),
		"gpu_avg": _avg(gpus), "cpu_avg": _avg(cpus), "draws": draws / n, "prims": prims / n, "vram_mb": vram,
		"pipelines_first5": maxi(pipelines_5 - pipelines_go, 0) if pipelines_5 >= 0 else 0,
		"pipelines_rest": maxi(pipelines_end - maxi(pipelines_5, pipelines_go), 0),
		"spark": _spark(frames, times),
	}
	var s: Dictionary = race.steady
	race.holds_60 = s.size() > 0 and float(s.fps) >= GOAL_FPS and float(s.low1_fps) >= 45.0 and int(s.over_33) == 0
	_log("%s: race done. all %.0f fps (1%% low %.0f, worst %.0f ms); first 5 s %.0f fps worst %.0f ms; steady %.0f fps; gpu %.1f ms" % [
		step.id, all.fps, all.low1_fps, all.worst_ms, race.first.fps, race.first.worst_ms, race.steady.fps, race.gpu_avg])
	return race


## The "effects on" steps: a confetti burst and a spark burst at the car.
func _fx_poke(main: Node, car: RCCar) -> void:
	WinConfetti.burst(main, car.global_position)
	var fx := car.get_node_or_null("Effects") as CarEffects
	if fx and fx.surface_fx:
		fx.surface_fx.bench_poke()


func _pipelines() -> int:
	return int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH) \
		+ Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE) + Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION))


## The bot: the race test's autopilot (gas down, steer along the main road, an
## item now and then).
func _drive(car: RCCar, route: Path3D, f: int) -> void:
	Input.action_press("accelerate")
	if car.item != "" and f % 120 == 0:
		Input.action_press("use_item")
	elif f % 120 == 2:
		Input.action_release("use_item")
	var c := route.curve
	var look := maxf(16.0, car.velocity.length() * 0.45)
	var off := c.get_closest_offset(route.to_local(car.global_position))
	var target := route.to_global(c.sample_baked(fposmod(off + look, c.get_baked_length())))
	var fwd := -car.global_basis.z
	var to := target - car.global_position
	var up := car.global_basis.y
	to -= up * to.dot(up)
	var ang := fwd.signed_angle_to(to.normalized(), up)
	var s := clampf(ang * 2.5, -1.0, 1.0)
	Input.action_release("steer_left")
	Input.action_release("steer_right")
	if s > 0.05:
		Input.action_press("steer_left", s)
	elif s < -0.05:
		Input.action_press("steer_right", -s)


# ---------------------------------------------------------------- numbers

static func _avg(a: PackedFloat32Array) -> float:
	if a.is_empty():
		return 0.0
	var t := 0.0
	for v in a:
		t += v
	return t / a.size()


## Frame times in ms -> the numbers the page shows.
static func stats(ms: PackedFloat32Array) -> Dictionary:
	var n := ms.size()
	if n == 0:
		return {"size": 0, "avg_ms": 0.0, "fps": 0.0, "p95_ms": 0.0, "p99_ms": 0.0, "low1_fps": 0.0, "worst_ms": 0.0,
			"over_17": 0, "over_33": 0, "over_50": 0, "over_100": 0, "pct_60": 0.0}
	var sorted := ms.duplicate()
	sorted.sort()
	var avg := _avg(ms)
	var k := maxi(int(ceil(n * 0.01)), 1)
	var worst_sum := 0.0
	for i in k:
		worst_sum += sorted[n - 1 - i]
	var o17 := 0
	var o33 := 0
	var o50 := 0
	var o100 := 0
	for v in ms:
		if v > 16.7: o17 += 1
		if v > 33.4: o33 += 1
		if v > 50.0: o50 += 1
		if v > 100.0: o100 += 1
	return {"size": n, "avg_ms": avg, "fps": 1000.0 / maxf(avg, 0.001),
		"p95_ms": sorted[mini(int(n * 0.95), n - 1)], "p99_ms": sorted[mini(int(n * 0.99), n - 1)],
		"low1_fps": 1000.0 / maxf(worst_sum / k, 0.001), "worst_ms": sorted[n - 1],
		"over_17": o17, "over_33": o33, "over_50": o50, "over_100": o100,
		"pct_60": 100.0 * float(n - o17) / n}


## One point per 100 ms: the slowest frame in it (for the little graph).
static func _spark(frames: PackedFloat32Array, times: PackedFloat32Array) -> Array:
	var out: Array = []
	var bucket := 0
	var worst := 0.0
	for i in frames.size():
		var b := int(times[i] * 10.0)
		if b != bucket:
			out.append(snappedf(worst, 0.1))
			worst = 0.0
			bucket = b
		worst = maxf(worst, frames[i])
	out.append(snappedf(worst, 0.1))
	return out


# ---------------------------------------------------------------- files

func _hardware() -> Dictionary:
	var win := DisplayServer.window_get_size()
	var mem := OS.get_memory_info()
	var machine := _machine()
	return {
		"machine": machine, "when": Time.get_datetime_string_from_system(false, true),
		"version": Edition.version(), "tag": Edition.tag(),
		"gpu": RenderingServer.get_video_adapter_name(), "vendor": RenderingServer.get_video_adapter_vendor(),
		"api": RenderingServer.get_video_adapter_api_version(), "driver_info": " ".join(OS.get_video_adapter_driver_info()),
		"method": RenderingServer.get_current_rendering_method(), "driver": RenderingServer.get_current_rendering_driver_name(),
		"cpu": OS.get_processor_name(), "threads": OS.get_processor_count(),
		"ram_gb": snappedf(float(mem.get("physical", 0)) / 1073741824.0, 0.1),
		"os": "%s %s" % [OS.get_name(), OS.get_version()], "window": win,
		"render_scale": 100.0 * float(_size.x) / maxf(float(win.x), 1.0) if win.x < _size.x else 100.0,
		"screen": DisplayServer.screen_get_size(), "refresh": DisplayServer.screen_get_refresh_rate(),
	}


func _setup_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_size(_size)
	DisplayServer.window_set_position(Vector2i(0, 0))
	_settings().set("render_scale", 100.0)


func _setup_folder() -> void:
	_base = OS.get_environment("BENCH_DIR")
	if _base == "":
		_base = OS.get_executable_path().get_base_dir().path_join("Bench")
		if OS.has_feature("editor") or not _writable(_base):
			_base = ProjectSettings.globalize_path("user://Bench")
	DirAccess.make_dir_recursive_absolute(_base)
	# Pick up an unfinished run (the game closed in the middle of it) if there is one.
	var best := ""
	var d := DirAccess.open(_base)
	if d:
		var names := Array(d.get_directories())
		names.sort()
		names.reverse()
		for nm in names:
			var pf := _base.path_join(nm).path_join("progress.json")
			if FileAccess.file_exists(pf):
				var p: Variant = JSON.parse_string(FileAccess.get_file_as_string(pf))
				if p is Dictionary and not bool(p.get("finished", true)) and p.get("plan_size", 0) == _plan.size():
					best = nm
				break   # only the newest run counts
	if best != "":
		_run_name = best
		_dir = _base.path_join(best)
		_progress = JSON.parse_string(FileAccess.get_file_as_string(_dir.path_join("progress.json")))
		var rf := _dir.path_join("results.json")
		if FileAccess.file_exists(rf):
			var r: Variant = JSON.parse_string(FileAccess.get_file_as_string(rf))
			if r is Dictionary and r.get("results") is Dictionary:
				_results = r.results
		_resumed = true
		_progress.launches = int(_progress.get("launches", 1)) + 1
		for id in _progress.steps:
			if str(_progress.steps[id]) == "running":
				_progress.steps[id] = "crashed"
				_marked.append(str(id))
				var step: Dictionary = {}
				for s in _plan:
					if s.id == id:
						step = s
				if not step.is_empty():
					_results[id] = _blank(step, "crashed", "The game closed while this step was running (%s). It is skipped; start Bench again to carry on." % str(_progress.get("phase", "")))
		_progress.phase = ""
	else:
		var machine := _machine()
		var clean := ""
		for ch in machine:
			clean += ch if (ch.unicode_at(0) < 128 and (ch.to_lower() != ch.to_upper() or ch.is_valid_int() or ch in "-_")) else "-"
		_run_name = "%s_%s" % [clean, Time.get_datetime_string_from_system(false, true).replace(":", "-").replace(" ", "_").replace("T", "_")]
		_dir = _base.path_join(_run_name)
		_progress = {"steps": {}, "finished": false, "phase": "", "launches": 1, "started": Time.get_datetime_string_from_system(false, true)}
	DirAccess.make_dir_recursive_absolute(_dir.path_join("stills"))
	_progress.plan_size = _plan.size()
	_progress.order = _plan.map(func(s): return s.id)
	_save_progress()
	_log_file = FileAccess.open(_dir.path_join("bench_log.txt"), FileAccess.READ_WRITE if FileAccess.file_exists(_dir.path_join("bench_log.txt")) else FileAccess.WRITE)
	if _log_file:
		_log_file.seek_end()


static func _writable(dir: String) -> bool:
	DirAccess.make_dir_recursive_absolute(dir)
	var p := dir.path_join(".write_test")
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f == null:
		return false
	f.close()
	DirAccess.remove_absolute(p)
	return true


func _log(line: String) -> void:
	print("BENCH ", line)
	if _log_file:
		_log_file.store_line("[%s] %s" % [Time.get_time_string_from_system(), line])
		_log_file.flush()


func _set_label(t: String) -> void:
	if _label:
		_label.text = t


func _save_progress() -> void:
	var f := FileAccess.open(_dir.path_join("progress.json"), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(_progress, "\t"))
		f.close()


func _save_results() -> void:
	var f := FileAccess.open(_dir.path_join("results.json"), FileAccess.WRITE)
	if f:
		var d := {"info": _info, "plan": _plan, "results": _results}
		f.store_string(JSON.stringify(d, "\t"))
		f.close()
	var c := FileAccess.open(_dir.path_join("results.csv"), FileAccess.WRITE)
	if c:
		c.store_line("step,label,status,steady_fps,steady_1pct_low_fps,steady_worst_ms,first5_fps,first5_worst_ms,hitches_over_33ms,gpu_ms,cpu_ms,draw_calls,primitives,vram_mb")
		for s in _plan:
			var r: Dictionary = _results.get(s.id, {})
			var race: Dictionary = r.get("race", {})
			if race.is_empty() or race.has("error"):
				c.store_line("%s,%s,%s,,,,,,,,,,," % [s.id, str(s.label).replace(",", ";"), r.get("status", "")])
			else:
				c.store_line("%s,%s,%s,%.1f,%.1f,%.1f,%.1f,%.1f,%d,%.2f,%.2f,%.0f,%.0f,%.0f" % [s.id, str(s.label).replace(",", ";"), r.status,
					race.steady.fps, race.steady.low1_fps, race.steady.worst_ms, race.first.fps, race.first.worst_ms, race.all.over_33,
					race.gpu_avg, race.cpu_avg, race.draws, race.prims, race.vram_mb])
		c.close()


func _summary_text() -> String:
	var lines: Array = []
	for s in _plan:
		var r: Dictionary = _results.get(s.id, {})
		var race: Dictionary = r.get("race", {})
		if race.is_empty() or race.has("error"):
			lines.append("%s: %s" % [s.id, r.get("status", "?")])
		else:
			lines.append("%s: steady %.0f fps (1%% low %.0f), first 5 s worst %.0f ms, gpu %.1f ms" % [s.id, race.steady.fps, race.steady.low1_fps, race.first.worst_ms, race.gpu_avg])
	return "\n".join(lines)


# ---------------------------------------------------------------- the page

func _write_html() -> void:
	var h := "<!doctype html><html><head><meta charset=\"utf-8\"><title>Overscale RC 2 bench: %s</title>" % _run_name
	h += "<style>body{font-family:Segoe UI,Arial,sans-serif;background:#15171b;color:#e7e9ee;margin:24px;max-width:1500px}"
	h += "h1{font-size:26px;margin:0 0 6px}h2{font-size:19px;margin:30px 0 6px;border-top:1px solid #333;padding-top:14px}"
	h += "table{border-collapse:collapse;font-size:14px}td,th{border:1px solid #333;padding:4px 9px;text-align:right}th{background:#222}td:first-child,th:first-child{text-align:left}"
	h += ".ok{color:#7fe08b}.bad{color:#ff7b7b}.warn{color:#ffd166}.dim{color:#9aa0ac}.note{background:#2a2118;border:1px solid #6b4a1e;padding:8px 12px;margin:10px 0}"
	h += ".stills{display:flex;flex-wrap:wrap;gap:10px}.still{width:360px}.still img{width:360px;display:block;border:1px solid #333}.still div{font-size:12px;color:#b5bac5;padding-top:3px}"
	h += "svg{background:#101216;border:1px solid #333}code{color:#9cc9ff}</style></head><body>"
	h += "<h1>Overscale RC 2 bench</h1>"
	h += "<p class=\"dim\">%s &middot; game %s %s &middot; run folder <code>%s</code></p>" % [_progress.get("started", _info.get("when", "")), _info.get("version", ""), _info.get("tag", ""), _run_name]
	h += "<p><b>%s</b> (%s) &middot; %s %s &middot; %s %s</p>" % [_e(_info.get("gpu", "")), _e(_info.get("driver_info", "")), _e(_info.get("method", "")), _e(_info.get("driver", "")), _e(_info.get("api", "")), ""]
	h += "<p>%s (%d threads) &middot; %s GB RAM &middot; %s &middot; window %dx%d, screen %dx%d at %.0f Hz &middot; vsync off, 1920x1080 target</p>" % [
		_e(_info.get("cpu", "")), int(_info.get("threads", 0)), str(_info.get("ram_gb", "")), _e(_info.get("os", "")),
		_info.window.x, _info.window.y, _info.screen.x, _info.screen.y, float(_info.get("refresh", 0.0))]
	if _info.window.x < _size.x:
		h += "<div class=\"note\">The window is smaller than 1920x1080 on this screen, so the game drew at %.0f%% to keep the picture 1920 wide inside it.</div>" % _info.render_scale
	var crashed: Array = []
	for st in _plan:
		if str(_results.get(st.id, {}).get("status", "")) == "crashed":
			crashed.append(str(st.label))
	if crashed.size() > 0:
		h += "<div class=\"note\">The game closed during: <b>%s</b>. Those steps are marked <b>crashed</b> and were skipped; the run carried on after them.</div>" % _e(", ".join(crashed))
	h += "<p>The goal for Ultra: <b>60 fps steady in an 8-car race at 1080p</b> on an RX 480-class card. <b>Steady</b> means after the first 5 s of the race (the first 5 s are shown apart: that is where shaders compile). Every race is 8 cars on Dudleytown (unless the row says another track), 20 s from the green light, a bot driving your car. <span class=\"dim\">The first Windows/Linux bench build: numbers on a faster or slower machine than the target are marked TEST NEEDED until they are read against the target card.</span></p>"
	# summary table
	h += "<table><tr><th>Setting</th><th>Result</th><th>Steady fps</th><th>1% low</th><th>Worst frame</th><th>Frames over 33 ms</th><th>First 5 s fps</th><th>First 5 s worst</th><th>Pipelines built first 5 s</th><th>GPU ms</th><th>CPU ms</th><th>Draw calls</th></tr>"
	for s in _plan:
		var r: Dictionary = _results.get(s.id, {})
		var race: Dictionary = r.get("race", {})
		var status := str(r.get("status", "waiting"))
		if race.is_empty() or race.has("error"):
			var cls := "bad" if status in ["crashed", "failed"] else "dim"
			h += "<tr><td><a href=\"#%s\">%s</a></td><td class=\"%s\" colspan=\"11\" style=\"text-align:left\">%s%s</td></tr>" % [s.id, _e(s.label), cls, status, " &mdash; " + _e(str(r.get("note", ""))) if str(r.get("note", "")) != "" else ""]
			continue
		var st: Dictionary = race.steady
		var verdict := "<span class=\"ok\">holds 60</span>" if race.holds_60 else "<span class=\"warn\">under 60</span>"
		h += "<tr><td><a href=\"#%s\">%s</a></td><td>%s</td><td>%.0f</td><td>%.0f</td><td>%.0f ms</td><td>%d</td><td>%.0f</td><td>%.0f ms</td><td>%d</td><td>%.1f</td><td>%.1f</td><td>%.0f</td></tr>" % [
			s.id, _e(s.label), verdict, st.fps, st.low1_fps, st.worst_ms, st.over_33, race.first.fps, race.first.worst_ms, race.pipelines_first5, race.gpu_avg, race.cpu_avg, race.draws]
	h += "</table>"
	# per step
	for s in _plan:
		var r: Dictionary = _results.get(s.id, {})
		h += "<h2 id=\"%s\">%s</h2>" % [s.id, _e(s.label)]
		var bits: Array = ["track %s" % s.track, "quality %s" % s.quality, BenchFx.aa_text(s.aa)]
		for u in s.up:
			bits.append(BenchFx.NAMES[u])
		h += "<p class=\"dim\">%s</p>" % " &middot; ".join(bits)
		var status := str(r.get("status", "waiting"))
		if status != "done":
			h += "<p class=\"%s\"><b>%s</b> %s</p>" % ["bad" if status in ["crashed", "failed"] else "dim", status, _e(str(r.get("note", "")))]
		var race: Dictionary = r.get("race", {})
		if not race.is_empty() and not race.has("error"):
			h += "<table><tr><th></th><th>fps</th><th>avg ms</th><th>95% ms</th><th>99% ms</th><th>1% low fps</th><th>worst ms</th><th>&gt;17 ms</th><th>&gt;33 ms</th><th>&gt;50 ms</th><th>&gt;100 ms</th><th>frames</th></tr>"
			for k in [["First 5 s", "first"], ["Steady (after 5 s)", "steady"], ["Whole 20 s", "all"]]:
				var q: Dictionary = race[k[1]]
				h += "<tr><td>%s</td><td>%.0f</td><td>%.1f</td><td>%.1f</td><td>%.1f</td><td>%.0f</td><td>%.0f</td><td>%d</td><td>%d</td><td>%d</td><td>%d</td><td>%d</td></tr>" % [k[0], q.fps, q.avg_ms, q.p95_ms, q.p99_ms, q.low1_fps, q.worst_ms, q.over_17, q.over_33, q.over_50, q.over_100, q.size]
			h += "</table>"
			h += "<p class=\"dim\">%d racers &middot; track loaded in %.0f ms &middot; GPU %.1f ms (first 5 s %.1f, steady %.1f) &middot; CPU render %.1f ms &middot; %.0f draw calls &middot; %.0f thousand triangles &middot; video memory %.0f MB &middot; shader pipelines built after the first 5 s: %d</p>" % [
				race.racers, race.load_ms, race.gpu_avg, race.gpu_first, race.gpu_steady, race.cpu_avg, race.draws, race.prims / 1000.0, race.vram_mb, race.pipelines_rest]
			h += _svg(race.spark)
		var stills: Array = r.get("stills", [])
		if stills.size() > 0:
			h += "<div class=\"stills\">"
			for st in stills:
				h += "<div class=\"still\"><a href=\"%s\"><img loading=\"lazy\" src=\"%s\"></a><div><b>%s</b><br>%.1f ms a frame &middot; GPU %.1f ms &middot; %.0f draw calls &middot; %.0f thousand triangles</div></div>" % [
					st.file, st.file, _e(str(st.name)), st.avg_ms, st.gpu_ms, st.draws, float(st.prims) / 1000.0]
			h += "</div>"
	h += "<p class=\"dim\">GPU ms is the time the card itself spent on the frame (when the driver reports it); CPU ms is the time to prepare the drawing. A frame time over 16.7 ms is under 60 fps; over 33 ms is under 30 fps. Nothing was saved to your game settings.</p></body></html>"
	var f := FileAccess.open(_dir.path_join("index.html"), FileAccess.WRITE)
	if f:
		f.store_string(h)
		f.close()


## The slowest frame in each 100 ms, as a small line graph (the dashed line is 16.7 ms = 60 fps).
func _svg(spark: Array) -> String:
	var w := 700.0
	var hgt := 70.0
	var top := 50.0
	var n := maxi(spark.size(), 1)
	var pts := ""
	for i in spark.size():
		var v := clampf(float(spark[i]), 0.0, top)
		pts += "%.1f,%.1f " % [w * i / maxf(n - 1, 1), hgt - hgt * v / top]
	var y60 := hgt - hgt * 16.7 / top
	var y30 := hgt - hgt * 33.4 / top
	return "<svg width=\"%d\" height=\"%d\" viewBox=\"0 0 %d %d\"><line x1=\"0\" x2=\"%d\" y1=\"%.1f\" y2=\"%.1f\" stroke=\"#4a8\" stroke-dasharray=\"4 3\"/><line x1=\"0\" x2=\"%d\" y1=\"%.1f\" y2=\"%.1f\" stroke=\"#a84\" stroke-dasharray=\"4 3\"/><polyline fill=\"none\" stroke=\"#9cc9ff\" points=\"%s\"/><text x=\"4\" y=\"12\" fill=\"#9aa0ac\" font-size=\"11\">slowest frame per 0.1 s (0 to 50 ms)</text></svg>" % [
		int(w), int(hgt), int(w), int(hgt), int(w), y60, y60, int(w), y30, y30, pts]


static func _e(s: String) -> String:
	return s.replace("&", "&amp;").replace("<", "&lt;").replace(">", "&gt;")
