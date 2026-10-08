extends SceneTree
## Split-screen test: PLAYERS=2..4 (env, read by the Players autoload) fakes
## that many local players; the test drives every player's car through its
## own p<n>_ actions (so the per-player input path is what's tested), takes
## screenshots and prints laps, places and frame times.
## Env: TRACK, SECONDS (default 60), SHOTS (path prefix for screenshots),
## GP=<cup> for a Grand Prix race, MODE=versus for no AI.
var main: Node
var rm: Node
var route: Path3D
var f := 0
var max_frames := 60 * 60
var shots := ""
var _t0 := 0
var _frame_ms: Array[float] = []
var _last_us := 0


func _initialize() -> void:
	if OS.has_environment("SECONDS"):
		max_frames = int(OS.get_environment("SECONDS")) * 60
	shots = OS.get_environment("SHOTS")
	RaceSetup.mode = "time_trial" if OS.get_environment("MODE") == "versus" else "race"
	var track := OS.get_environment("TRACK") if OS.get_environment("TRACK") != "" else "berlin_turnpike"
	var pl := root.get_node("Players")
	pl.call("_ready")   # (its own _ready comes after this; the GP field needs the players now)
	if OS.get_environment("GP") != "":
		GrandPrix.start(int(OS.get_environment("GP")))
		GrandPrix.race = int(OS.get_environment("GP_RACE")) if OS.get_environment("GP_RACE") != "" else 0
		RaceSetup.mode = "grand_prix"
		if OS.get_environment("TRACK") == "":
			track = GrandPrix.track_id()
	print("players %d multi %s slots %s" % [pl.count(), pl.multi(), pl.slots])
	main = load("res://scenes/tracks/%s.tscn" % track).instantiate()
	root.add_child(main)
	rm = main.get_node("RaceManager")
	route = main.get_node("Roads/MainRoad")


func _drive(c: RCCar, ip: String) -> void:
	var cv := route.curve
	var off := cv.get_closest_offset(route.to_local(c.global_position))
	var target := route.to_global(cv.sample_baked(fposmod(off + 16.0, cv.get_baked_length())))
	var fwd := -c.global_basis.z
	var to := target - c.global_position
	var up := c.global_basis.y
	to -= up * to.dot(up)
	var s := clampf(fwd.signed_angle_to(to.normalized(), up) * 2.5, -1.0, 1.0)
	Input.action_release(ip + "steer_left")
	Input.action_release(ip + "steer_right")
	if s > 0.05:
		Input.action_press(ip + "steer_left", s)
	elif s < -0.05:
		Input.action_press(ip + "steer_right", -s)
	Input.action_press(ip + "accelerate", 0.9)


func _process(_d: float) -> bool:
	var now := Time.get_ticks_usec()
	if _last_us > 0 and f > 120:
		_frame_ms.append((now - _last_us) / 1000.0)
	_last_us = now
	return false


func _physics_process(_d: float) -> bool:
	f += 1
	var humans: Array = rm.get("humans")
	for h in humans:
		var c := h.car as RCCar
		if c.is_inside_tree() and not str(int(h.i) + 1) in OS.get_environment("IDLE").split(","):
			_drive(c, c.input_prefix)
	if f == 200:
		var v := root.find_child("View1", true, false)
		print("split built: %s views=%d" % [v != null, root.find_children("View*", "SubViewport", true, false).size()])
		for vp in root.find_children("View*", "SubViewport", true, false):
			var cam := (vp as Viewport).get_camera_3d()
			print("  %s size %s override %s cam %s -> %s" % [vp.name, (vp as SubViewport).size, (vp as SubViewport).size_2d_override, cam.name if cam else "none", cam.get("target").name if cam and cam.get("target") else "-"])
	if shots != "" and str(f) in OS.get_environment("SHOT_AT").split(",") if OS.has_environment("SHOT_AT") else shots != "" and (f == 400 or f == 1500):
		_shot("%s_%d.png" % [shots, f])
	if f % 300 == 0:
		var line := "t=%.0f state=%d |" % [float(rm.get("race_time")), int(rm.get("state"))]
		for h in humans:
			line += " P%d lap %d place %d%s |" % [int(h.i) + 1, int(h.lap), int(h.place), " DONE" if h.done else ""]
		if _frame_ms.size() > 0:
			var sum := 0.0
			var worst := 0.0
			for m in _frame_ms:
				sum += m
				worst = maxf(worst, m)
			line += " frame avg %.1f ms worst %.1f" % [sum / _frame_ms.size(), worst]
			_frame_ms.clear()
		print(line)
	if f >= max_frames or (int(rm.get("state")) == 2 and f > 60 and _t0 == 0):
		if int(rm.get("state")) == 2 and _t0 == 0:
			_t0 = f
			print("RACE OVER at t=%.1f" % float(rm.get("race_time")))
			for l in rm.call("_standings_lines"):
				print("  ", l)
			if GrandPrix.active:
				print("GP points: ", GrandPrix.last_results.map(func(r): return "%s +%d" % [r.id, r.points]))
				print("GP standings: ", GrandPrix.standings().map(func(r): return "%s %s %d" % [r.id, r.name, r.points]))
			if shots != "":
				_shot.call_deferred("%s_end.png" % shots)
		if f >= max_frames or f > _t0 + 120:
			quit()
	return false


func _shot(path: String) -> void:
	await process_frame
	await process_frame
	var img := root.get_texture().get_image()
	img.save_png(path)
	print("shot ", path)
