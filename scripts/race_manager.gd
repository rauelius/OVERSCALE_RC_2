class_name RaceManager
extends Node
## Runs a time-trial race: countdown, checkpoints in order, laps, timing,
## splits against your best lap, wrong-way warning, ghost recording, and
## saving records.
##
## Checkpoints are the Area3D children of Checkpoints Root, in order. The
## first one is the start/finish line. Each checkpoint's position and facing
## is also where you respawn after passing it (press reset or fall off).

@export var track_id := "backyard_canyon"
@export var track_name := "Backyard Canyon"
@export var laps := 3
@export var car: RCCar
@export var checkpoints_root: Node3D
## The main road, used to tell when you're driving the wrong way.
@export var main_route: Path3D
@export var hud: RaceHUD
@export var ghost: GhostCar
## Wind, crowd murmur and the lap roar (optional).
@export var ambience: TrackAmbience
## Respawn with some speed so you're not crawling after a mistake.
@export var respawn_speed := 18.0

enum State { COUNTDOWN, RACING, FINISHED }

var state := State.COUNTDOWN
var race_time := 0.0
var lap := 1
var lap_times: Array[float] = []

var _checkpoints: Array[Area3D] = []
var _next := 0
var _crossed_start := false
var _lap_start := 0.0
var _splits := PackedFloat32Array()
var _best_lap := INF
var _best_total := INF
var _best_splits := PackedFloat32Array()
var _best_ghost := PackedFloat32Array()
var _recording := PackedFloat32Array()
var _tick := 0
var _countdown := 0.0
var _wrong_way := 0.0
var _sfx: AudioStreamPlayer
var _sounds := {}


func _ready() -> void:
	for child in checkpoints_root.get_children():
		if child is Area3D:
			_checkpoints.append(child)
	for i in _checkpoints.size():
		_checkpoints[i].body_entered.connect(_on_checkpoint.bind(i))
	var rec := Records.load_track(track_id)
	_best_lap = rec.best_lap
	_best_total = rec.best_total
	_best_splits = rec.best_splits
	_best_ghost = Records.load_ghost(track_id)
	ghost.setup_from(car)
	car.respawn_speed = respawn_speed

	_sfx = AudioStreamPlayer.new()
	_sfx.bus = "SFX"
	_sfx.volume_db = -4.0
	add_child(_sfx)
	for n in ["countdown", "go", "checkpoint", "lap", "finish"]:
		var path := "res://assets/sfx/%s.wav" % n
		if ResourceLoader.exists(path):
			_sounds[n] = load(path)

	hud.retry_pressed.connect(restart)
	hud.menu_pressed.connect(go_to_menu)
	hud.set_track(track_name, laps, _best_lap)
	_start_countdown()


func _start_countdown() -> void:
	state = State.COUNTDOWN
	_countdown = 3.0
	car.controls_enabled = false
	car.freeze()
	hud.show_countdown(3)
	_play("countdown")


func _physics_process(delta: float) -> void:
	match state:
		State.COUNTDOWN:
			car.freeze()
			var before := ceili(_countdown)
			_countdown -= delta
			var after := ceili(_countdown)
			if _countdown <= 0.0:
				_go()
			elif after != before:
				hud.show_countdown(after)
				_play("countdown")
		State.RACING:
			race_time += delta
			_record_ghost()
			_check_wrong_way(delta)
			ghost.set_time(race_time - _lap_start)
			hud.update_times(lap, race_time - _lap_start, race_time)


func _go() -> void:
	state = State.RACING
	car.controls_enabled = true
	race_time = 0.0
	_lap_start = 0.0
	lap = 1
	_next = 0
	_crossed_start = false
	_splits.clear()
	_recording.clear()
	ghost.start(_best_ghost)
	hud.show_go()
	_play("go")


func _on_checkpoint(body: Node3D, index: int) -> void:
	if body != car or state != State.RACING or index != _next:
		return
	var cp := _checkpoints[index]
	car.set_respawn_point(cp.global_transform)
	if index == 0:
		if not _crossed_start:
			# Crossing the start line right after GO doesn't count as a lap.
			_crossed_start = true
			_next = 1 % _checkpoints.size()
			return
		_complete_lap()
		return
	var t := race_time - _lap_start
	_splits.append(t)
	var slot := index - 1
	if slot < _best_splits.size():
		hud.show_split(t - _best_splits[slot])
	_play("checkpoint")
	_next = (index + 1) % _checkpoints.size()


func _complete_lap() -> void:
	var t := race_time - _lap_start
	lap_times.append(t)
	var record := t < _best_lap
	if record:
		_best_lap = t
		_best_splits = _splits.duplicate()
		_best_ghost = _recording.duplicate()
		Records.save_ghost(track_id, _best_ghost)
		Records.save_track(track_id, _best_lap, _best_total, _best_splits)
	hud.show_lap(lap, t, record)
	if lap >= laps:
		_finish()
		return
	_play("lap")
	if ambience:
		ambience.cheer(false)
	lap += 1
	_lap_start = race_time
	_splits.clear()
	_recording.clear()
	_next = 1 % _checkpoints.size()
	ghost.start(_best_ghost)


func _finish() -> void:
	state = State.FINISHED
	car.controls_enabled = false
	ghost.stop()
	var total_record := race_time < _best_total
	if total_record:
		_best_total = race_time
	Records.save_track(track_id, _best_lap, _best_total, _best_splits)
	hud.set_wrong_way(false)
	hud.show_finish(race_time, lap_times, _best_lap, _best_total, total_record)
	_play("finish")
	if ambience:
		ambience.cheer(true)


func _record_ghost() -> void:
	_tick += 1
	if _tick % int(60.0 / GhostCar.RATE) != 0:
		return
	var p := car.global_position
	var q := car.global_basis.get_rotation_quaternion()
	_recording.append_array([p.x, p.y, p.z, q.x, q.y, q.z, q.w])


func _check_wrong_way(delta: float) -> void:
	if main_route == null or main_route.curve == null:
		return
	var curve := main_route.curve
	var offset := curve.get_closest_offset(main_route.to_local(car.global_position))
	var point := main_route.to_global(curve.sample_baked(offset))
	if point.distance_to(car.global_position) > 30.0:
		_wrong_way = 0.0
	else:
		var length := curve.get_baked_length()
		var a := main_route.to_global(curve.sample_baked(clampf(offset - 1.0, 0.0, length)))
		var b := main_route.to_global(curve.sample_baked(clampf(offset + 1.0, 0.0, length)))
		var along := car.velocity.dot((b - a).normalized())
		_wrong_way = _wrong_way + delta if along < -6.0 else 0.0
	hud.set_wrong_way(_wrong_way > 1.0)


func _play(sound: String) -> void:
	if _sounds.has(sound):
		_sfx.stream = _sounds[sound]
		_sfx.play()


func restart() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()


func go_to_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
