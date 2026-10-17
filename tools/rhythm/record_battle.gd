extends SceneTree
## Music Mode footage recorder for Battlesville (Oct 17, 2026; dev tool,
## not in the game).
##
## Runs an all-AI free-for-all in one Battlesville arena (the player's car
## too: BattleManager.autopilot) with every car on 99 lives, so the fight
## goes on, and records it as motion, not video, for the footage behind the
## arena's songs. RhythmBattleCoverage plays it back.
##
## Per car (same layout as tools/rhythm/record_laps.gd): position,
## rotation, body lean, speed, flags (RaceReplay's, plus F_HIDDEN and
## F_WRECKED for the smoking husk) and steering, 15 times a second. In the
## header: every shot (machine-gun rounds, missiles, homing rockets...) with
## its kind and path, and every explosion (time, place, size, colour).
## Saved to assets/rhythm/footage/battle_<arena id>.footage.
##
##   ARENA=rooftop godot --headless --path . --fixed-fps 60 \
##       --script res://tools/rhythm/record_battle.gd
##   (tools/rhythm/record_all_battles.sh does every arena.)
## env: SECONDS (default 180), LIVES (default 99).

const RATE := 15.0
const FORMAT := 2
const STRIDE := 14
const F_HIDDEN := 32
const F_WRECKED := 64
const OUT_DIR := "res://assets/rhythm/footage/"

var arena := ""
var main: Node
var mgr: BattleManager
var cars: Array[RCCar] = []
var samples: Array[PackedFloat32Array] = []
var respawns: Array = []
var last_pos: Array[Vector3] = []
var shots := {}          # BattleShot -> {"k": kind, "f0": frame, "p": [x, y, z, ...] (cm)}
var done_shots: Array = []
var pending_lights: Array[OmniLight3D] = []
var booms: Array = []    # [frame, x, y, z, size, "rrggbb"]
var frames := 0
var tick := 0
var seconds := 180.0
var lives := 99
var started_at := 0


func _initialize() -> void:
	arena = OS.get_environment("ARENA")
	if arena == "" or not ResourceLoader.exists("res://scenes/battle/%s.tscn" % arena):
		push_error("ARENA=<scene name in scenes/battle/> please")
		quit(1)
		return
	seconds = float(OS.get_environment("SECONDS")) if OS.get_environment("SECONDS") != "" else 180.0
	lives = int(OS.get_environment("LIVES")) if OS.get_environment("LIVES") != "" else 99
	BattleManager.autopilot = true
	BattleManager.match_mode = "ffa"
	seed(absi(arena.hash()))
	main = (load("res://scenes/battle/%s.tscn" % arena) as PackedScene).instantiate()
	root.add_child(main)
	main.child_entered_tree.connect(_on_child)
	started_at = Time.get_ticks_msec()
	print("record_battle: %s, %.0f s" % [arena, seconds])


func _on_child(n: Node) -> void:
	if cars.is_empty():
		return
	if n is BattleShot:
		shots[n] = {"k": (n as BattleShot).kind, "f0": frames, "p": []}
	elif n is OmniLight3D and (n as OmniLight3D).light_energy >= 5.5:
		pending_lights.append(n)   # (BattleFX.boom's flash: placed just after it's added)


func _physics_process(_delta: float) -> bool:
	if mgr == null:
		mgr = main.get_node_or_null("BattleManager") as BattleManager
		return false
	if cars.is_empty():
		if mgr.cars.is_empty() or not mgr.running:
			return false
		_start()
	tick += 1
	if tick % int(60.0 / RATE) == 0:
		_sample()
		if frames >= int(seconds * RATE):
			_save()
			quit(0)
	return false


func _start() -> void:
	for c in mgr.cars:
		var r := c.battle as BattleRig
		r.lives = lives
		r.max_lives = lives
		cars.append(c)
		samples.append(PackedFloat32Array())
		respawns.append([])
		last_pos.append(c.global_position)


func _sample() -> void:
	for i in cars.size():
		var c := cars[i]
		var r := c.battle as BattleRig
		var p := c.global_position
		var q := c.global_basis.get_rotation_quaternion()
		var body := c.get_node_or_null("Body") as Node3D
		var bq := body.quaternion if body else Quaternion.IDENTITY
		var flags := 0
		if c.is_turbo(): flags |= RaceReplay.F_TURBO
		if c.is_drifting: flags |= RaceReplay.F_DRIFT
		if not c.is_on_floor(): flags |= RaceReplay.F_AIR
		if c.is_spinning(): flags |= RaceReplay.F_SPIN
		if not c.visible: flags |= F_HIDDEN
		if r.wrecked: flags |= F_WRECKED
		if p.distance_to(last_pos[i]) > 12.0:
			respawns[i].append(frames)
		last_pos[i] = p
		samples[i].append_array([p.x, p.y, p.z, q.x, q.y, q.z, q.w, bq.x, bq.y, bq.z, bq.w, c.speed, flags, c.net_steer()])
	# Shots: their paths (in cm), closed when they're gone.
	for s in shots.keys():
		var e: Dictionary = shots[s]
		if not is_instance_valid(s) or not (s as Node).is_inside_tree():
			shots.erase(s)
			if (e.p as Array).size() >= 6:
				e["f1"] = frames
				done_shots.append(e)
			continue
		var sp := (s as Node3D).global_position
		(e.p as Array).append_array([roundi(sp.x * 100.0), roundi(sp.y * 100.0), roundi(sp.z * 100.0)])
	# Explosions.
	for l in pending_lights:
		if is_instance_valid(l):
			var at := l.global_position - Vector3.UP
			booms.append([frames, snappedf(at.x, 0.01), snappedf(at.y, 0.01), snappedf(at.z, 0.01),
				snappedf(l.omni_range * 0.5, 0.1), l.light_color.to_html(false)])
	pending_lights.clear()
	frames += 1


func _save() -> void:
	var lo := Vector3(INF, INF, INF)
	var hi := Vector3(-INF, -INF, -INF)
	for s in samples:
		for f in frames:
			var p := Vector3(s[f * STRIDE], s[f * STRIDE + 1], s[f * STRIDE + 2])
			lo = lo.min(p)
			hi = hi.max(p)
	var span := (hi - lo).max(Vector3(0.01, 0.01, 0.01))
	# Machine-gun rounds fly straight: their ends are enough.
	for e in done_shots:
		var p: Array = e.p
		if e.k == "gun" and p.size() > 6:
			e.p = p.slice(0, 3) + p.slice(p.size() - 3)
	var meta := {"format": FORMAT, "mode": "battle", "track": arena, "arena": mgr.arena_name, "rate": RATE, "frames": frames,
		"lo": [lo.x, lo.y, lo.z], "span": [span.x, span.y, span.z], "shots": done_shots, "booms": booms, "cars": []}
	var body := StreamPeerBuffer.new()
	for i in cars.size():
		var c := cars[i]
		var gid := -1
		for k in Garage.CARS.size():
			if c.model and str(Garage.CARS[k].model) == c.model.resource_path:
				gid = k
		meta.cars.append({"garage": str(Garage.CARS[gid].id) if gid >= 0 else "", "paint": c.paint_color.to_html(false),
			"driver": c.driver_id, "respawns": respawns[i]})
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
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	var path := OUT_DIR + "battle_" + arena + ".footage"
	var f := FileAccess.open_compressed(path, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	f.store_pascal_string(JSON.stringify(meta))
	f.store_32(body.data_array.size())
	f.store_buffer(body.data_array)
	f.close()
	var wrecks := 0
	for r in respawns:
		wrecks += (r as Array).size()
	print("record_battle: %s saved, %d cars x %d frames, %d shots, %d explosions, %d respawns, %.1f KB, took %.0f s" % [path, cars.size(), frames,
		done_shots.size(), booms.size(), wrecks, FileAccess.get_file_as_bytes(path).size() / 1024.0, (Time.get_ticks_msec() - started_at) / 1000.0])
