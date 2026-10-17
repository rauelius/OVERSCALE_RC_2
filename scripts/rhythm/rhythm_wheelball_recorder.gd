extends Node
## Music Mode: records a WheelBall match you play, for the footage behind
## the highway on WheelBall songs (Oct 17, 2026; a dev tool: take its menu
## button out before release).
##
## Music Mode menu > "Record a WheelBall match" (in the editor and, for now,
## the Early Access build, not the Demo; scenes/rhythm/record_wheelball.tscn).
## It starts a normal WheelBall match in Trinity Stadium with your selected
## driver and car, and records every car and the ball as
## motion (not video) while you play. Nothing in WheelBall itself changes.
##
## Saved to user://rhythm_recordings/wheelball_<date>_<time>.footage:
##   every 30 s while you play, at full time, and when you leave the match
##   (pause > quit, Rematch, closing the window). F8 opens the folder.
## Then attach the file in the Claude chat (it goes in
## assets/rhythm/footage/ as wheelball_<name>.footage).
##
## Same layout as tools/rhythm/record_laps.gd (RaceReplay.STRIDE, 15 a
## second, quantized, zstd), with WheelBall extras in the header: "mode":
## "wheelball", each car's team, the ball as one more entry ("ball": true),
## goal and kickoff times, and a hidden flag (F_HIDDEN) while a car is
## demolished or the ball is in the net.
##
## Inspector: team_size (default 3), ai_skill (default 0.75).
## env (all optional): TEAM_SIZE, SKILL (override those), SECONDS (stop
## after this many seconds of play; default: the whole match),
## SOC_AUTOPLAY=1 (the AI drives your car too: for tests).

const RATE := 15.0
const FORMAT := 2
const STRIDE := 14
const F_HIDDEN := 32
const OUT_DIR := "user://rhythm_recordings/"
const AUTOSAVE := 30.0
const ARENA := "res://scenes/soccar/trinity.tscn"

## Players a side (1-3) and the AI's skill (0-1): set them in the Inspector
## (the env vars below override them).
@export_range(1, 3) var team_size := 3
@export_range(0.0, 1.0) var ai_skill := 0.75

var manager: SocManager
var path := ""
var cars: Array[Node3D] = []      # the match's cars, then the ball
var info: Array[Dictionary] = []
var samples: Array[PackedFloat32Array] = []
var respawns: Array = []
var goals: Array = []             # [seconds, team, points]
var kickoffs: Array = []          # seconds
var frames := 0
var limit := 0.0
var _acc := 0.0
var _since_save := 0.0
var _last_state := ""
var _last_pos: Array[Vector3] = []
var _saved_frames := -1
var _label: Label
var _done := false


func _ready() -> void:
	SocManager.team_size = clampi(int(OS.get_environment("TEAM_SIZE")) if OS.get_environment("TEAM_SIZE") != "" else team_size, 1, 3)
	SocManager.practice = false
	SocManager.skill = float(OS.get_environment("SKILL")) if OS.get_environment("SKILL") != "" else ai_skill
	limit = float(OS.get_environment("SECONDS")) if OS.get_environment("SECONDS") != "" else 0.0
	var stamp := Time.get_datetime_string_from_system().replace(":", "").replace("-", "").replace("T", "_")
	path = OUT_DIR + "wheelball_%s.footage" % stamp
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	add_child((load(ARENA) as PackedScene).instantiate())
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	_label = Label.new()
	_label.position = Vector2(16, 12)
	_label.add_theme_font_size_override("font_size", 18)
	_label.add_theme_color_override("font_color", Color(1, 0.35, 0.3))
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 6)
	layer.add_child(_label)
	print("record_wheelball: recording to ", ProjectSettings.globalize_path(path))


func _physics_process(delta: float) -> void:
	if _done:
		return
	if manager == null:
		manager = get_tree().get_first_node_in_group("soc_manager") as SocManager
		if manager == null or manager.ball == null or manager.cars.is_empty():
			manager = null
			return
		_start()
	# Events (by the manager's state).
	var st := manager.state
	var now := frames / RATE
	if st != _last_state:
		if st == "countdown" and frames > 0:
			kickoffs.append(now)
		elif st == "goal" and _last_state == "play":
			var team := 0 if manager.score[0] > _score_before[0] else 1
			goals.append([now, team, manager.last_goal_points])
		_score_before = manager.score.duplicate()
		_last_state = st
	# Samples: from the first kickoff's countdown on.
	_acc += delta
	while _acc >= 1.0 / RATE:
		_acc -= 1.0 / RATE
		_sample()
	_since_save += delta
	if _since_save >= AUTOSAVE:
		_since_save = 0.0
		_save()
	_label.text = "● REC %d:%02d   (Music Mode footage; F8: open the folder)" % [int(now) / 60, int(now) % 60]
	if st == "over" or (limit > 0.0 and now >= limit):
		_finish()


var _score_before: Array[int] = [0, 0]


func _start() -> void:
	for c in manager.cars:
		cars.append(c)
		var gid := -1
		for k in Garage.CARS.size():
			if c.model and str(Garage.CARS[k].model) == c.model.resource_path:
				gid = k
		info.append({"garage": str(Garage.CARS[gid].id) if gid >= 0 else "", "paint": c.paint_color.to_html(false),
			"driver": c.driver_id, "team": int(manager.teams[c]), "human": c == manager.human})
	cars.append(manager.ball)
	info.append({"ball": true, "garage": "", "paint": "ffffff", "driver": "", "team": -1})
	for i in cars.size():
		samples.append(PackedFloat32Array())
		respawns.append([])
		_last_pos.append(cars[i].global_position)
	_last_state = manager.state


func _sample() -> void:
	for i in cars.size():
		var n := cars[i]
		var p := n.global_position
		var q := n.global_basis.get_rotation_quaternion()
		var bq := Quaternion.IDENTITY
		var speed := 0.0
		var flags := 0
		var steer := 0.0
		if n is RCCar:
			var c := n as RCCar
			var body := c.get_node_or_null("Body") as Node3D
			bq = body.quaternion if body else Quaternion.IDENTITY
			speed = c.speed
			steer = c.net_steer()
			if c.is_turbo(): flags |= RaceReplay.F_TURBO
			if c.is_drifting: flags |= RaceReplay.F_DRIFT
			if not c.is_on_floor(): flags |= RaceReplay.F_AIR
			if c.is_spinning(): flags |= RaceReplay.F_SPIN
		elif n is RigidBody3D:
			speed = (n as RigidBody3D).linear_velocity.length()
		var hidden := not n.visible or p.y < -50.0
		if hidden:
			flags |= F_HIDDEN
			p = _last_pos[i]      # (demolished cars wait 200 m down: keep the last spot)
		elif p.distance_to(_last_pos[i]) > 12.0:
			respawns[i].append(frames)
		if not hidden:
			_last_pos[i] = p
		samples[i].append_array([p.x, p.y, p.z, q.x, q.y, q.z, q.w, bq.x, bq.y, bq.z, bq.w, speed, flags, steer])
	frames += 1


func _finish() -> void:
	_done = true
	_save()
	_label.text = "● SAVED %d:%02d to %s   (F8: open the folder)" % [int(frames / RATE) / 60, int(frames / RATE) % 60, ProjectSettings.globalize_path(path)]
	if limit > 0.0 and DisplayServer.get_name() == "headless":
		get_tree().quit(0)


func _exit_tree() -> void:
	_save()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F8:
		OS.shell_open(ProjectSettings.globalize_path(OUT_DIR))


func _save() -> void:
	if frames < 2 or frames == _saved_frames:
		return
	_saved_frames = frames
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	for s in samples:
		for f in frames:
			var p := Vector3(s[f * STRIDE], s[f * STRIDE + 1], s[f * STRIDE + 2])
			lo = lo.min(p)
			hi = hi.max(p)
	var span := (hi - lo).max(Vector3(0.01, 0.01, 0.01))
	var meta := {"format": FORMAT, "mode": "wheelball", "track": "trinity", "arena": manager.arena_name if manager else "",
		"rate": RATE, "frames": frames, "lo": [lo.x, lo.y, lo.z], "span": [span.x, span.y, span.z],
		"goals": goals, "kickoffs": kickoffs, "score": manager.score if manager else [0, 0], "cars": []}
	var body := StreamPeerBuffer.new()
	for i in cars.size():
		var e: Dictionary = info[i].duplicate()
		e["respawns"] = respawns[i]
		meta.cars.append(e)
		var s := samples[i]
		for f in frames:
			var o := f * STRIDE
			for a in 3:
				body.put_u16(int(roundf(clampf((s[o + a] - lo[a]) / span[a], 0.0, 1.0) * 65535.0)))
			for a in 8:
				body.put_16(int(roundf(clampf(s[o + 3 + a], -1.0, 1.0) * 32767.0)))
			body.put_16(int(roundf(clampf(s[o + 11] * 100.0, -32767.0, 32767.0))))
			body.put_u8(int(s[o + 12]))
			body.put_8(int(roundf(clampf(s[o + 13], -1.0, 1.0) * 127.0)))
	var f := FileAccess.open_compressed(path, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	if f == null:
		push_error("record_wheelball: can't write " + path)
		return
	f.store_pascal_string(JSON.stringify(meta))
	f.store_32(body.data_array.size())
	f.store_buffer(body.data_array)
	f.close()
	print("record_wheelball: saved %.0f s (%d goals) to %s" % [frames / RATE, goals.size(), ProjectSettings.globalize_path(path)])
