class_name RhythmCoverage
extends RaceReplay
## Music Mode's racing footage (Oct 16, 2026): a recorded AI race on the
## song's track (RhythmFootage, made by tools/rhythm/record_laps.gd) played
## behind the highway, filmed by the race replay's own TV director
## (RaceReplay, with Rauel's Cinematic Camera Kit): grid crane, chase,
## trackside, low beside the wheels, leading, two-shots, cameras waiting at
## jumps.
##
## Differences from a replay:
## - time comes from the song clock (update()), not the replay's own, and
##   there are no replay controls (A, B, RT, the right stick are the
##   player's lanes and boost here);
## - every cut lands on a bar line of the song (sooner in busy passages);
## - the camera moves between cars, staying off any car about to respawn;
## - the car is framed off to one side (alternating left and right), not in
##   the middle of the screen where the highway covers it;
## - the footage loops: after its end it jumps back to LOOP_FROM (cars
##   already strung out) with a cut, so the jump is never seen;
## - the cars make no sound (game sounds are off; the song plays).

const LOOP_FROM := 20.0
const SHOTS_PER_CAR := 2
## Where the car sits on screen (x alternates left / right of the highway).
const FRAME_X := [0.2, 0.8]
const FRAME_Y := 0.42

var footage: RhythmFootage
var chart: RhythmChart
var song_t := -INF
var _last_ft := -1.0
var _on_car := 0
var _focus_order: Array[int] = []
var _frame_side := 0
## Which sides the car may be framed on (the stage on the left: [0.8] only).
var frame_sides: Array = FRAME_X
## Mute the game's sounds (SFX, Ambience) while the footage runs: on in the
## play screen; the song menu turns it off (its buttons use SFX).
var mute_game := true


## Spawns the recorded cars into `world` (the track) and sets up the camera.
## This node should already be in the tree.
func setup(world: Node3D, f: RhythmFootage, c: RhythmChart) -> void:
	footage = f
	chart = c
	# Sounds the place makes later (hazards' swings and rattles go through
	# Weapons.play_at, a new player each time) start on the muted bus too
	# (Oct 18, Rauel heard a squeak now and then behind the main menu).
	_quiet_world = world
	if not get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.connect(_on_node_added)
	var scene: PackedScene = load("res://scenes/car.tscn")
	for i in f.cars.size():
		var info: Dictionary = f.cars[i]
		var car := scene.instantiate() as RCCar
		var gi := Garage.index_of(str(info.garage))
		if gi >= 0:
			Garage.apply(car, gi)
		car.paint_color = info.paint
		car.driver_id = str(info.driver)
		car.use_garage = false
		car.bot = true
		car.controls_enabled = false
		car.name = "FootageCar%d" % i
		# (Moved every frame by the song clock, like the camera, so no physics
		# interpolation: it would blend each frame's pose with a stale one.)
		car.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		world.add_child(car)
		car.set_physics_process(false)
		for ch in car.get_children():
			if ch.has_method("_physics_process") and not (ch is Camera3D):
				ch.set_physics_process(false)
		RaceReplay.set_car_bus(car, RaceReplay.BUS_HIDDEN)
		cars.append(car)
		_data.append(f.data[i])
		_focus_order.append(i)
	_len = f.length()
	_finish_t = -1.0
	_mark = Marker3D.new()
	_mark.name = "CoverageCameraMark"
	world.add_child(_mark)
	_rig = CinematicRig.new()
	_rig.name = "CoverageCamera"
	_rig.process_priority = 10
	_rig.follow_response = 7.0
	# (No wall-avoidance pull-in: in Rauel's Oct 16 video it made the camera
	# shake behind the highway. Shots that lose sight of the car cut away
	# instead, as the replay's director already does.)
	_rig.collision_enabled = false
	world.add_child(_rig)
	_rig.camera.far = 3000.0
	_rig.camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	for car in cars:
		_rig.collision_exclusions.append(car.get_rid())
	if mute_game:
		_mute_game(true)


## Call every frame with the song time (seconds; negative in the count-in).
## Shots are timed by the song, not by frames, so they stay on the music
## even through a slow frame. (`_delta` is unused, kept for the caller.)
## Frames left to keep the footage cars on the muted bus: CarAudio builds
## its engine sounds a frame after the car is added (call_deferred), on the
## SFX bus, so setup()'s muting missed them and the main menu and song menu
## heard engines (Oct 18, Rauel).
var _mute_frames := 30


func update(t: float, _delta: float) -> void:
	if _mute_frames > 0:
		_mute_frames -= 1
		for c in cars:
			if is_instance_valid(c):
				RaceReplay.set_car_bus(c, RaceReplay.BUS_HIDDEN)
	if cars.is_empty():
		return
	var dt := clampf(t - song_t, 0.0, 2.0) if _shot != "" else 0.0
	if t < song_t - 0.5:
		dt = 0.0   # (the song restarted or jumped back)
	song_t = t
	var ft := footage_time(t)
	var jumped := _last_ft >= 0.0 and ft < _last_ft - 0.5
	_t = ft
	_apply(_t, 0.0 if jumped else dt)
	if _shot == "":
		_next_shot(true)
	elif jumped:
		_next_shot()
	else:
		_direct(dt, dt)
	_last_ft = ft


func set_paused(on: bool) -> void:
	if _rig:
		_rig.pause(on)


## Song time -> footage time: the race starts as the song does, then loops
## from LOOP_FROM.
func footage_time(t: float) -> float:
	var ft := maxf(t, 0.0)
	if ft <= _len or _len <= LOOP_FROM + 5.0:
		return minf(ft, _len)
	return LOOP_FROM + fmod(ft - _len, _len - LOOP_FROM)


# --- The replay's director, run by the song ---------------------------------

func _process(_delta: float) -> void:
	pass   # (the game calls update() instead)


var _quiet_world: Node3D


func _on_node_added(n: Node) -> void:
	if not is_instance_valid(_quiet_world) or not _quiet_world.is_ancestor_of(n):
		return
	if n is AudioStreamPlayer3D:
		(n as AudioStreamPlayer3D).bus = RaceReplay.BUS_HIDDEN
	elif n is AudioStreamPlayer:
		(n as AudioStreamPlayer).bus = RaceReplay.BUS_HIDDEN


func _exit_tree() -> void:
	if get_tree() and get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)
	if mute_game:
		_mute_game(false)


func _next_shot(opening := false) -> void:
	_pick_focus(opening)
	super._next_shot(opening)
	_compose()
	_fit_to_music()


## Puts the car beside the highway, left or right in turn (a two-shot keeps
## the pair on that side too). The rig solves the camera's turn for it.
func _compose() -> void:
	if _rig == null or _rig._shot == null:
		return
	_frame_side = (_frame_side + 1) % frame_sides.size()
	_rig._shot.screen_position = Vector2(float(frame_sides[_frame_side]), FRAME_Y)
	# (The replay's chase looks 3 m ahead of the car; off to the side that
	# would leave the car out of frame, so these aim at the car itself.)
	if _shot == "chase" or _shot == "low" or _shot == "leading":
		_rig._shot.aim_offset = Vector3(0, 0.45, 0)


## The camera stays with one car for a couple of shots, then moves on to the
## next one that isn't about to respawn.
func _pick_focus(opening: bool) -> void:
	_on_car += 1
	if not opening and _on_car <= SHOTS_PER_CAR and not footage.near_respawn(_focus, _t, 4.0):
		return
	_on_car = 1
	var start := _focus_order.find(_focus)
	for k in range(1, _focus_order.size() + 1):
		var i := _focus_order[(start + k) % _focus_order.size()]
		if not footage.near_respawn(i, _t, 4.0):
			_focus = i
			return


## Ends the shot on a bar line of the song: the nearest one to its planned
## length (a beat line if bars are long), a quarter sooner when the notes
## are busy. Jump and grid shots keep their own timing (the action sets it).
func _fit_to_music() -> void:
	if chart == null or _shot == "jump" or _shot == "crane":
		return
	var beat := 60.0 / chart.bpm if chart.bpm > 0.0 else 0.5
	while beat < 0.33:
		beat *= 2.0
	while beat > 0.9:
		beat *= 0.5
	var bar := beat * 4.0
	var want := _shot_len
	if _busy(song_t, song_t + 4.0) > 2.6:
		want *= 0.75
	var step := bar if bar <= 3.2 else beat * 2.0
	var target := song_t + want
	var k := roundf((target - chart.first_beat) / step)
	var end := chart.first_beat + k * step
	while end < song_t + 1.5:
		end += step
	_shot_len = end - song_t


## Notes a second between two song times.
func _busy(t0: float, t1: float) -> float:
	var n := 0
	for note in chart.notes:
		var t := float(note.t)
		if t >= t1:
			break
		if t >= t0:
			n += 1
	return n / maxf(t1 - t0, 0.01)


## The replay's camera rules without its controls: trackside cameras that
## lose sight of the car cut away; a jump coming up cuts a chase short; and
## the camera leaves a car that's about to respawn.
func _direct(dt: float, _real_dt: float) -> void:
	_shot_t += dt
	_rig.playback_speed = 1.0
	if _shot == "trackside" or _shot == "jump" or _shot == "finish":
		var p := cars[_focus].global_position + Vector3.UP * 0.8
		var lost := not _clear(_mark.global_position, p) or _mark.global_position.distance_to(p) > 70.0
		_lost_t = _lost_t + dt if lost else 0.0
		if _shot_t > 0.8 and _lost_t > 0.5:
			_shot_t = _shot_len
	elif _shot == "chase" and _shot_t > 1.5 and not _jump_ahead(1.6).is_empty() and _t - _jump_done > 4.0:
		_shot_t = _shot_len
	if _shot_t > 0.5 and footage.near_respawn(_focus, _t, 1.0):
		_on_car = SHOTS_PER_CAR
		_shot_t = _shot_len
	if _shot_t >= _shot_len:
		_next_shot()
