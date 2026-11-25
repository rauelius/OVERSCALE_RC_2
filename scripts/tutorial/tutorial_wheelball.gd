extends TutorialMode
## (Nov 25) Wheel-Ball's tutorial at Trinity Stadium: Practice (just you and
## the ball, no clock, Q17) with the boost meter working normally (so the
## catch steps mean something), a goalie only in the last step: a dummy that
## slides slowly across its goal (Q19). Goals: Practice's short one (Q18).
## Done (Q20/Q25): bump the ball; ball cam on (it starts off for that step);
## boost into it; touch it in the air (the game pops it up); a dodge into
## it; 1 s of powerslide; one air trick; the orange meter full; the ball on
## your nose; let go with the powerslide; a goal; a goal past the goalie.

var sm: SocManager
var _flag := false
var _acc := 0.0
var _goals := 0
var _was_goal := false
var _had_ball := false
var _goalie: RCCar
var _t2 := 0.0


## (Under the scoreboard and the arena name, top centre.)
func box_top() -> float:
	return 140.0


func car() -> RCCar:
	return sm.human if sm else null


func _rig() -> SocRig:
	return sm.rigs.get(car()) as SocRig if sm and car() else null


func setup() -> void:
	sm = manager as SocManager
	_hook.call_deferred()


func _hook() -> void:
	while car() == null or sm.ball == null:
		await get_tree().process_frame
	_rig().infinite_boost = false   # (Practice's endless boost off: the meter matters here)
	sm.ball.touched.connect(_on_touch)
	car().air_trick_done.connect(func(_n, _c, _b):
		if runner.step_id() == "trick":
			_flag = true)


func hold(on: bool) -> void:
	if car() == null:
		return
	if on:
		car().controls_enabled = false
	elif sm.state == "play":
		car().controls_enabled = true


func _on_touch(c: RCCar) -> void:
	if c != car():
		return
	match runner.step_id():
		"touch":
			_flag = true
		"boost":
			if c.is_boosting or sm.boosted_recently(c):
				_flag = true
		"jumphit":
			if not c.is_on_floor():
				_flag = true
		"dodge":
			if _rig()._dodge_left > 0.0 or _rig()._dodge_t > 0.0:
				_flag = true


func begin_step(id: String, resumed: bool) -> void:
	_flag = false
	_acc = 0.0
	_had_ball = false
	match id:
		"cam":
			if _rig().ball_cam:
				_rig().ball_cam = false
				_rig().ball_cam_toggled.emit(false)
		"boost":
			car()._set_boost(100.0)
		"catch", "release":
			if resumed:
				# (Restart this step, Q34) What the step before left you: a full
				# orange meter; for the release, the ball on your nose too.
				_charge.call_deferred(id == "release")
		"jumphit":
			_pop_ball()
		"goalie":
			_add_goalie()


func _charge(with_ball: bool) -> void:
	# (After the kickoff countdown: the car's free and the ball's in play.)
	while sm.state != "play":
		await get_tree().physics_frame
	_rig().static_charge = 1.0
	_rig().static_left = SocRig.STATIC_TIME
	if with_ball:
		sm.ball.reset_to(car().global_transform * SocBall.CARRY)


## (The jump step) The ball up in the air in front of you.
func _pop_ball() -> void:
	var f := -car().global_basis.z
	f.y = 0.0
	f = f.normalized() if f.length() > 0.01 else Vector3.RIGHT
	sm.ball.reset_to(car().global_position + f * 9.0 + Vector3.UP * 6.0, Vector3.UP * 4.0 - f * 2.0)


func _add_goalie() -> void:
	var others: Array = Roster.DRIVERS.filter(func(d): return str(d.id) != car().driver_id)
	_goalie = sm._make_car(false, others.pick_random(), 1, sm.cars.size())
	var ai := _goalie.get_node_or_null("SocAI")
	if ai:
		ai.process_mode = Node.PROCESS_MODE_DISABLED
		sm.ais.erase(ai)
	sm.cars.append(_goalie)
	sm.ball.cars = sm.cars
	_place_goalie(0.0)


func _place_goalie(t: float) -> void:
	var x := SocField.L * 0.5 - 3.0
	var z := sin(t * 0.55) * SocField.GOAL_W * 0.32
	var p := Vector3(x, 0.6, z)
	_goalie.global_transform = Transform3D(Basis.looking_at(Vector3.LEFT, Vector3.UP), p)
	_goalie.velocity = Vector3.ZERO
	_goalie.speed = 0.0
	_goalie.controls_enabled = false


func _physics_process(delta: float) -> void:
	if _goalie and is_instance_valid(_goalie):
		_t2 += delta
		_place_goalie(_t2)
	if sm == null:
		return
	# A goal for you (the ball in the far goal, +x): counted once.
	var g := sm.state == "goal"
	if g and not _was_goal and sm.ball.global_position.x > 0.0:
		_goals += 1
	_was_goal = g


func check(id: String, delta: float) -> bool:
	var c := car()
	if c == null or _rig() == null:
		return false
	match id:
		"touch", "boost", "jumphit", "dodge", "trick":
			return _flag
		"cam":
			return _rig().ball_cam
		"slide":
			if c.is_drifting:
				_acc += delta
			return _acc >= 1.0
		"fill":
			return _rig().meter() >= 0.999 or _rig().is_charged()
		"catch":
			return sm.ball.carrier == c
		"release":
			if sm.ball.carrier == c:
				_had_ball = true
			elif _had_ball and sm.ball.carrier == null:
				return true
			elif not _had_ball and sm.ball.carrier == null and not _rig().is_charged():
				# (Lost it before letting go: charged up again for the step.)
				_rig().static_charge = 1.0
				_rig().static_left = SocRig.STATIC_TIME
			return false
		"goal":
			return _goals > 0
		"goalie":
			return _goals > 0
	return false


func end_step(id: String) -> void:
	super.end_step(id)
	_goals = 0
	if id == "" and _goalie and is_instance_valid(_goalie):
		sm.cars.erase(_goalie)
		_goalie.queue_free()
