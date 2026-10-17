extends SceneTree
## Music Mode footage recorder (Oct 16, 2026; dev tool, not in the game).
##
## Runs a real race on one racing track with every car on AI (the player's
## car too, given its own AIDriver; the lap count is raised so the race
## never ends) and records each car's motion, not video, for the racing
## footage behind the Music Mode highway. RhythmFootage plays it back.
##
## Per car, RATE times a second, in the race replay's own layout
## (RaceReplay.STRIDE): position, rotation, the body's lean, speed, flags
## (RaceReplay.F_TURBO, F_DRIFT, F_AIR, F_RAIL, F_SPIN) and steering, so
## Music Mode can hand it straight to the replay's cameras. Respawns are noted
## so the camera director can stay off a car around them. Saved compressed
## (zstd) to assets/rhythm/footage/<track id>.footage, about 0.3 MB a track.
##
##   TRACK=backyard_canyon godot --headless --path . --fixed-fps 60 \
##       --script res://tools/rhythm/record_laps.gd
##   (tools/rhythm/record_all_laps.sh does every track.)
## env: SECONDS (default 150), CARS (all cars incl. the "player", default 8),
##      SEED (bot shuffle, default from the track name).

const RATE := 15.0   # stored; RhythmFootage resamples to RaceReplay.RATE
const OUT_DIR := "res://assets/rhythm/footage/"
const FORMAT := 2
const STRIDE := 14

var main: Node
var rm: Node
var cars: Array[RCCar] = []
var data: Array[StreamPeerBuffer] = []
var respawns: Array = []
var lows: Array = []           # min/max position, for quantizing
var highs: Array = []
var samples: Array = []        # per car: PackedFloat32Array of raw values (quantized at the end)
var frame := 0
var rec_frames := 0
var seconds := 150.0
var track := ""
var started_at := 0


func _initialize() -> void:
	track = OS.get_environment("TRACK")
	if track == "":
		push_error("TRACK=<scene name in scenes/tracks/> please")
		quit(1)
		return
	seconds = float(OS.get_environment("SECONDS")) if OS.get_environment("SECONDS") != "" else 150.0
	var n_cars := int(OS.get_environment("CARS")) if OS.get_environment("CARS") != "" else 8
	OS.set_environment("INTRO", "0")
	OS.set_environment("NO_REPLAY", "1")
	OS.set_environment("BOT_SEED", OS.get_environment("SEED") if OS.get_environment("SEED") != "" else str(absi(track.hash()) % 100000))
	RaceSetup.mode = "race"
	RaceSetup.opponents = n_cars - 1
	# The "player" car: a different driver's own car on each track.
	var d: Dictionary = Roster.DRIVERS[absi(track.hash()) % Roster.DRIVERS.size()]
	Roster.selected = Roster.index_of(d.id)
	Garage.selected = Garage.index_of(str(d.cars[0]))
	main = (load("res://scenes/tracks/%s.tscn" % track) as PackedScene).instantiate()
	rm = main.get_node("RaceManager")
	rm.set("laps", 99)
	root.add_child(main)
	started_at = Time.get_ticks_msec()
	print("record_laps: %s, %d cars, %.0f s" % [track, n_cars, seconds])


func _physics_process(_delta: float) -> bool:
	frame += 1
	if frame == 3:
		_autopilot_player()
	if rm == null or int(rm.get("state")) != 1:   # State.RACING
		if frame > 60 * 60:
			push_error("race never started")
			quit(1)
		return false
	if cars.is_empty():
		_start_recording()
	if frame % int(60.0 / RATE) == 0:
		_sample()
		rec_frames += 1
		if rec_frames >= int(seconds * RATE):
			_save()
			quit(0)
	return false


## Give the player's car its own AIDriver, set up like the race's bots.
func _autopilot_player() -> void:
	var car := main.get_node("Car") as RCCar
	car.bot = true
	var kicks: Dictionary = rm.call("_kicker_spots")
	var ai := AIDriver.new()
	ai.name = "AIDriver"
	ai.car = car
	ai.plan = "main"
	ai.skill = 1.0
	ai.lane = 0.0
	ai.main_route = rm.get("main_route")
	ai.high_route = rm.get("high_route")
	ai.high_kick_d = kicks.high_d
	ai.high_kick_lateral = kicks.high_lat
	ai.rail_kick_d = kicks.rail_d
	ai.rail_kick_lateral = kicks.rail_lat
	car.add_child(ai)
	var all_cars: Array = (rm.get("racers") as Array).map(func(r): return r.car)
	for r in rm.get("racers"):
		var a := (r.car as Node).get_node_or_null("AIDriver")
		if a:
			a.set("others", all_cars)


func _start_recording() -> void:
	for r in rm.get("racers"):
		var c := r.car as RCCar
		if not is_instance_valid(c) or not c.is_inside_tree():
			continue
		var i := cars.size()
		cars.append(c)
		samples.append(PackedFloat32Array())
		respawns.append([])
		lows.append(Vector3(INF, INF, INF))
		highs.append(Vector3(-INF, -INF, -INF))
		c.respawned.connect(func(): respawns[i].append(rec_frames))


func _sample() -> void:
	for i in cars.size():
		var c := cars[i]
		var p := c.global_position
		var q := c.global_basis.get_rotation_quaternion()
		var body := c.get_node_or_null("Body") as Node3D
		var bq := body.quaternion if body else Quaternion.IDENTITY
		var flags := 0
		if c.is_turbo(): flags |= RaceReplay.F_TURBO
		if c.is_drifting: flags |= RaceReplay.F_DRIFT
		if not c.is_on_floor() and not c.is_grinding: flags |= RaceReplay.F_AIR
		if c.is_grinding: flags |= RaceReplay.F_RAIL
		if c.is_spinning(): flags |= RaceReplay.F_SPIN
		samples[i].append_array([p.x, p.y, p.z, q.x, q.y, q.z, q.w, bq.x, bq.y, bq.z, bq.w, c.speed, flags, c.net_steer()])
		lows[i] = (lows[i] as Vector3).min(p)
		highs[i] = (highs[i] as Vector3).max(p)


func _save() -> void:
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	for i in cars.size():
		lo = lo.min(lows[i])
		hi = hi.max(highs[i])
	var span := (hi - lo).max(Vector3(0.01, 0.01, 0.01))
	var meta := {"format": FORMAT, "track": track, "rate": RATE, "frames": rec_frames,
		"lo": [lo.x, lo.y, lo.z], "span": [span.x, span.y, span.z], "cars": []}
	var body := StreamPeerBuffer.new()
	for i in cars.size():
		var c := cars[i]
		var gid := -1
		for k in Garage.CARS.size():
			if c.model and str(Garage.CARS[k].model) == c.model.resource_path:
				gid = k
		meta.cars.append({"garage": str(Garage.CARS[gid].id) if gid >= 0 else "", "paint": c.paint_color.to_html(false),
			"driver": c.driver_id, "respawns": respawns[i]})
		var s: PackedFloat32Array = samples[i]
		for f in rec_frames:
			var o := f * STRIDE
			for a in 3:
				body.put_u16(int(roundf(clampf((s[o + a] - lo[a]) / span[a], 0.0, 1.0) * 65535.0)))
			for a in 8:
				body.put_16(int(roundf(clampf(s[o + 3 + a], -1.0, 1.0) * 32767.0)))
			body.put_16(int(roundf(clampf(s[o + 11] * 100.0, -32767.0, 32767.0))))
			body.put_u8(int(s[o + 12]))
			body.put_8(int(roundf(clampf(s[o + 13], -1.0, 1.0) * 127.0)))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var path := OUT_DIR + track + ".footage"
	var f := FileAccess.open_compressed(path, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	f.store_pascal_string(JSON.stringify(meta))
	f.store_32(body.data_array.size())
	f.store_buffer(body.data_array)
	f.close()
	var bad := 0
	for r in respawns:
		bad += (r as Array).size()
	print("record_laps: %s saved, %d cars x %d frames, %d respawns, %.1f KB, took %.0f s" % [path, cars.size(), rec_frames, bad,
		FileAccess.get_file_as_bytes(path).size() / 1024.0, (Time.get_ticks_msec() - started_at) / 1000.0])
