class_name RhythmBallCoverage
extends RhythmCoverage
## WheelBall songs' footage (Oct 17, 2026): a recorded match (Rauel playing,
## or the AI; tools/rhythm/record_wheelball.tscn) played back in Trinity
## Stadium behind the highway, filmed like a match on TV:
## - kickoff: high over the centre while the teams line up;
## - ball cam: behind a car, looking at the ball (the game's own view);
## - broadcast: from high on the side, sliding along with the ball;
## - chase and low shots of the car nearest the ball, and two-shots of a
##   car with the ball;
## - goal cam: from inside the net a goal is about to go into (the goal
##   times are in the recording, so it's always there in time).
## Everything else (song clock, cuts on bar lines, framing beside the
## highway, looping) is RhythmCoverage's.
##
## The recording's last entry is the ball ("ball": true; record_wheelball
## writes it last), so the cars keep their indices.

const F_HIDDEN := 32
## Where the side camera stands: high over the side wall (z is +-, by shot).
const SIDE_Z := 37.0
const SIDE_Y := 15.0
## Inside the goal mouth, looking out (x is +-, by which goal).
const GOAL_CAM := Vector3(55.5, 4.0, 0.0)
const BALL_CAM_BACK := 8.0
const BALL_CAM_UP := 3.2
const ORDER := ["ballcam", "broadcast", "chase", "ballcam", "low", "broadcast", "rival"]

var ball: SocBall
var _ball_i := -1
var _goals: Array[float] = []
var _kickoffs: Array[float] = []
var _side_sign := 1.0
var _goal_done := -99.0
var _bc_away := Vector3.ZERO


func setup(world: Node3D, f: RhythmFootage, c: RhythmChart) -> void:
	# (The ball isn't a car: the base spawns cars only.)
	var ball_data := PackedFloat32Array()
	var only_cars := RhythmFootage.new()
	only_cars.rate = f.rate
	only_cars.frames = f.frames
	only_cars.meta = f.meta
	only_cars.track = f.track
	for i in f.cars.size():
		if bool(f.cars[i].get("ball", false)):
			ball_data = f.data[i]
		else:
			only_cars.cars.append(f.cars[i])
			only_cars.data.append(f.data[i])
	super.setup(world, only_cars, c)
	_ball_i = cars.size()
	_data.append(ball_data)
	for car in cars:
		car.remove_from_group("human_cars")
	ball = SocBall.new()
	ball.name = "FootageBall"
	world.add_child(ball)
	ball.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	ball.freeze = true
	ball.collision_layer = 0
	ball.collision_mask = 0
	ball.set_physics_process(false)
	ball.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_rig.collision_exclusions.append(ball.get_rid())
	for g in f.meta.get("goals", []):
		_goals.append(float(g[0]))
	for k in f.meta.get("kickoffs", []):
		_kickoffs.append(float(k))


func _apply(t: float, dt: float) -> void:
	super._apply(t, dt)
	for i in cars.size():
		cars[i].visible = int(_sample(i, t)[4]) & F_HIDDEN == 0
	if ball and _data[_ball_i].size() >= STRIDE:
		var s := _sample(_ball_i, t)
		ball.global_transform = Transform3D(Basis(s[1] as Quaternion), s[0] as Vector3)
		ball.visible = int(s[4]) & F_HIDDEN == 0
		var sh := ball.get_node_or_null("Shadow") as Node3D
		if sh:
			sh.global_position = Vector3((s[0] as Vector3).x, 0.03, (s[0] as Vector3).z)
			sh.visible = ball.visible


func _ball_at(t: float) -> Vector3:
	return _sample(_ball_i, t)[0]


## Seconds to the next goal (INF if none coming).
func _to_goal() -> float:
	for g in _goals:
		if g >= _t:
			return g - _t
	return INF


func _kicked_off_since(t0: float) -> bool:
	for k in _kickoffs:
		if k > t0 and k <= _t:
			return true
	return false


# --- The director ------------------------------------------------------------

func _next_shot(opening := false) -> void:
	_pick_focus(opening)
	_rig.aim_target = null
	_rig.framing_targets.clear()
	_rig.target = cars[_focus]
	var s: CinematicShot
	var kind := ""
	var to_goal := _to_goal()
	if opening or _kicked_off_since(_t - 1.0):
		# The teams lining up: high over the middle.
		kind = "kickoff"
		_side_sign = -_side_sign
		s = _fixed(Vector3(0.0, 12.0, 27.0 * _side_sign), 4.5, 56.0, 46.0)
	elif to_goal > 0.8 and to_goal < 3.6 and _t - _goal_done > 4.0:
		# A goal coming: wait in the net it goes into.
		kind = "goalcam"
		_goal_done = _t + to_goal
		var end := signf(_ball_at(_t + to_goal).x)
		s = _fixed(Vector3(GOAL_CAM.x * end, GOAL_CAM.y, GOAL_CAM.z), to_goal + 1.6, 64.0, 50.0)
	else:
		kind = ORDER[_cycle % ORDER.size()]
		_cycle += 1
		if kind == "low":
			var side := _low_side()
			if side == 0.0:
				kind = "ballcam"
			else:
				_side = side
		match kind:
			"ballcam":
				_bc_away = Vector3.ZERO
				s = _fixed(_ball_cam_spot(), 5.0, 66.0, 66.0)
				s.follow_target = true
			"broadcast":
				_side_sign = -_side_sign
				var b := _ball_at(_t)
				s = _fixed(Vector3(clampf(b.x * 0.6, -30.0, 30.0), SIDE_Y, SIDE_Z * _side_sign), 6.0, 46.0, 40.0)
			"chase":
				s = _shot_base("Chase", 5.0)
				s.follow_target = true
				s.start_offset = Vector3(0, 2.4, 6.5)
				s.start_fov = 62.0
			"low":
				s = _shot_base("Low beside", 3.5)
				s.follow_target = true
				s.start_offset = Vector3(3.0 * _side, 0.35, 2.0)
				s.end_offset = Vector3(2.4 * _side, 0.45, -1.0)
				s.motion = CinematicShot.Motion.TRANSLATE
				s.start_fov = 60.0
			"rival":
				s = _shot_base("Two shot", 4.0)
				s.follow_target = true
				s.frame_group = true
				s.group_subject_radius = 1.8
				s.frame_fill = 0.7
				s.start_offset = Vector3(3.0 * _side, 3.5, 9.0)
				s.start_fov = 58.0
				_rig.framing_targets = [ball]
	_shot = kind
	_shot_t = 0.0
	_lost_t = 0.0
	_shot_len = s.duration
	shots_used.append("%s@%.1f" % [kind, _t])
	_rig.playback_speed = 1.0
	_rig.play(s, 0.0)
	_compose()
	_fit_to_music()


## The ball cam's spot: behind the filmed car on the line from the ball, so
## the car is in front and the ball beyond it (never right at the lens).
## `dt` > 0 turns it round the car smoothly when the ball goes past.
func _ball_cam_spot(dt := 0.0) -> Vector3:
	var c := _car_at(_focus, _t)
	var away := c - _ball_at(_t)
	away.y = 0.0
	away = away.normalized() if away.length() > 0.5 else (Basis(_sample(_focus, _t)[1] as Quaternion).z * Vector3(1, 0, 1)).normalized()
	if dt > 0.0 and _bc_away.length() > 0.5:
		var turn := _bc_away.signed_angle_to(away, Vector3.UP)
		away = _bc_away.rotated(Vector3.UP, turn * (1.0 - exp(-2.5 * dt)))
	_bc_away = away
	var p := c + away * BALL_CAM_BACK + Vector3.UP * BALL_CAM_UP
	# (Inside the arena: walls at x +-50, z +-42, ceiling 24.)
	return Vector3(clampf(p.x, -47.0, 47.0), clampf(p.y, 1.5, 20.0), clampf(p.z, -39.0, 39.0))


## A camera standing at `spot`, turning to keep the ball in view.
func _fixed(spot: Vector3, seconds: float, fov_from: float, fov_to: float) -> CinematicShot:
	_mark.global_position = spot
	_rig.target = _mark
	_rig.aim_target = ball
	var s := _shot_base("Fixed", maxf(seconds, 1.0))
	s.relative_to_target = false
	s.start_offset = Vector3.ZERO
	s.aim_offset = Vector3.ZERO
	s.start_fov = fov_from
	s.end_fov = fov_to
	s.easing = CinematicShot.Easing.LINEAR
	return s


## Kickoffs and goals keep their own timing (the match sets it).
func _fit_to_music() -> void:
	if _shot == "kickoff" or _shot == "goalcam":
		return
	super._fit_to_music()


## The car to film: the one nearest the ball over the next two seconds
## (Rauel's own car when it's about as near), kept for a couple of shots
## while it stays in the play.
func _pick_focus(opening: bool) -> void:
	_on_car += 1
	var near := func(i: int) -> float:
		if int(_sample(i, _t)[4]) & F_HIDDEN != 0 or footage.near_respawn(i, _t, 1.5):
			return INF
		var d := 0.0
		for k in 3:
			var tt := minf(_t + k, _len)
			d += _car_at(i, tt).distance_to(_ball_at(tt))
		return d / 3.0
	if not opening and _on_car <= SHOTS_PER_CAR and near.call(_focus) < 20.0:
		return
	_on_car = 1
	var best := _focus
	var best_d := INF
	for i in cars.size():
		var d: float = near.call(i)
		if bool(footage.cars[i].get("human", false)):
			d *= 0.75
		if i != _focus and d < best_d:
			best_d = d
			best = i
	_focus = best


## Cuts: a kickoff (everyone just moved), a goal coming, the filmed car
## demolished, or a fixed camera that lost sight of the ball. The side
## camera slides along with the play.
func _direct(dt: float, _real_dt: float) -> void:
	_shot_t += dt
	_rig.playback_speed = 1.0
	var b := _ball_at(_t)
	if _shot == "ballcam":
		_mark.global_position = _ball_cam_spot(dt)
	if _shot == "broadcast":
		var want := Vector3(clampf(b.x * 0.6, -30.0, 30.0), SIDE_Y, _mark.global_position.z)
		_mark.global_position = _mark.global_position.lerp(want, 1.0 - exp(-1.5 * dt))
	var cut := false
	if _shot != "kickoff" and _kicked_off_since(_t - dt - 0.001):
		cut = true
	elif _shot != "goalcam" and _shot != "kickoff" and _shot_t > 0.8 and _to_goal() < 3.0 and _to_goal() > 0.9 and _t - _goal_done > 4.0:
		cut = true
	elif (_shot == "ballcam" or _shot == "chase" or _shot == "low" or _shot == "rival") and not cars[_focus].visible:
		cut = true
	elif _shot == "broadcast" or _shot == "goalcam" or _shot == "kickoff":
		var lost := ball.visible and not _clear(_mark.global_position, b)
		_lost_t = _lost_t + dt if lost else 0.0
		if _shot_t > 0.8 and _lost_t > 0.6 and _shot != "goalcam":
			cut = true
	if cut or _shot_t >= _shot_len:
		_next_shot()
