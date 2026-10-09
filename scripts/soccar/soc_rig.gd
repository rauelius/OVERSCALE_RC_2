class_name SocRig
extends Node
## Soc-Car's controls on top of the racing car (Rauel's Soc-Car design doc,
## Oct 9; "very much the same as Basher Park"). The car drives exactly as
## in a race; this rig adds the doc's moves and resources, for this mode
## only:
##   RT gas, LT brake / reverse, left stick steer (in the air: pitch & yaw)
##   A jump (hold for a little more height); A again within 1.25 s: a
##     second jump, or with the stick pushed a DODGE (a flip that way with
##     a burst of speed: the hard shot)
##   B boost along the nose, on the ground and in the air (100 lasts ~3 s)
##   X powerslide on the ground; held in the air, the stick rolls the car
##   LB / RB roll the car in the air too
##   Y ball camera on / off; right stick looks round
## No boost from drifting, flips or drafting here: only from the pads and
## the 33 you start each kickoff with. The arena's walls hold the car (you
## can drive up them) until you slow right down or jump off.

signal ball_cam_toggled(on: bool)

const DODGE_WINDOW := 1.25
const DODGE_PUSH := 15.0
const DODGE_TIME := 0.6
const HOLD_JUMP_TIME := 0.2
const AIR_BOOST := 1.55          # x gravity, along the nose
const ROLL_SPEED := 5.5
const WALL_MIN_SPEED := 14.0      # slower than this on a wall: you drop off
const CEILING_MIN_SPEED := 27.0   # ...on the ceiling (near top speed only)
const WALL_GRAVITY := 2.6         # gravity along the surface, x car gravity

var car: RCCar
var team := 0
var ball_cam := true
var enabled := true
var infinite_boost := false

var _since_jump := 9.0
var _first_jump := false
var _second_used := false
var _dodge_axis := Vector3.RIGHT
var _dodge_left := 0.0
var _air_steer := 0.0
var _upside_t := 0.0
var _off_t := 0.0
var _boost_sound: AudioStreamPlayer3D


func _ready() -> void:
	car = get_parent() as RCCar
	car.stunt = self
	car.action_map = {"boost": "use_item", "drift": "boost"}
	car.gravity = 26.0
	car.jump_velocity = 10.5
	car.max_jumps = 1                # (the second jump/dodge is the rig's)
	car.air_steer_speed = 4.2
	car.air_turn_response = 10.0
	car.air_carve = 0.0
	car.air_pitch_speed = 5.2
	car.air_flip_guard = 1.0
	car.air_glide_range = 0.0
	car.air_level_speed = 0.0        # (in the air the car stays the way you point it)
	car.boost_drain_rate = 33.3
	car.drift_charge_rate = 0.0
	car.drift_kick = 0.0
	car.flip_boost = 0.0
	car.draft_boost_rate = 0.0
	car.draft_bonus = 0.0
	car.hover_min_boost = 9999.0
	car.wall_slam = false
	_air_steer = car.air_steer_speed
	car.jumped.connect(_on_jumped)


func camera_steady() -> bool:
	return false


func dodging() -> bool:
	return _dodge_left > DODGE_TIME - 0.3


## The car asks each tick, before its own jump: the second press in the
## air is ours (a jump or a dodge), never the racing hover.
func take_over(_delta: float) -> bool:
	if not enabled:
		return false
	if car._just_pressed("jump") and not car.is_on_floor() and not car.on_magnetic:
		if _first_jump and not _second_used and _since_jump < DODGE_WINDOW:
			var stick := Vector2(car._axis("steer_left", "steer_right"), car._strength("pitch_down") - car._strength("pitch_up"))
			if stick.length() > 0.45:
				_dodge(stick)
			else:
				car.velocity += car.global_basis.y * car.jump_velocity * 0.85
				Weapons.play_at(car.get_parent(), car.global_position, "jump", -8.0)
			_second_used = true
		car._jumps_left = 0
	return false


func _on_jumped() -> void:
	if car.is_on_floor() or car.on_magnetic or _since_jump > 0.3:
		_first_jump = true
		_second_used = false
		_since_jump = 0.0


func _dodge(stick: Vector2) -> void:
	var fwd := -car.global_basis.z
	fwd = Vector3(fwd.x, 0, fwd.z).normalized() if Vector3(fwd.x, 0, fwd.z).length() > 0.2 else Vector3(car.velocity.x, 0, car.velocity.z).normalized()
	var right := fwd.cross(Vector3.UP)
	var dir := (fwd * stick.y + right * stick.x).normalized()
	car.velocity = Vector3(car.velocity.x, maxf(car.velocity.y, 0.0) * 0.4, car.velocity.z) + dir * DODGE_PUSH
	car.speed = Vector2(car.velocity.x, car.velocity.z).length()
	_dodge_axis = -dir.cross(Vector3.UP).normalized()
	_dodge_left = DODGE_TIME
	Weapons.play_at(car.get_parent(), car.global_position, "jump", -6.0)


func _physics_process(delta: float) -> void:
	if car == null or not enabled:
		return
	_since_jump += delta
	var on := car.is_on_floor()
	# The arena holds the car only while its wheels are on it: once it's
	# been off for a moment (a jump, off the top of a bounce) it flies.
	_off_t = 0.0 if on else _off_t + delta
	if _off_t > 0.12 or (not on and _since_jump < 0.5):
		car._magnet_release_left = maxf(car._magnet_release_left, 0.05)
		car.on_magnetic = false
		on = false
	if on and _since_jump > 0.15:
		_first_jump = false
		_dodge_left = 0.0
	# Ball camera.
	if car._just_pressed("stunt_lock") and not car.bot:
		ball_cam = not ball_cam
		ball_cam_toggled.emit(ball_cam)
	# Holding the first jump: a little higher.
	if _first_jump and not _second_used and _since_jump < HOLD_JUMP_TIME and car._pressed("jump"):
		car.velocity += car.global_basis.y * car.gravity * 0.7 * delta
	# The dodge's flip.
	if _dodge_left > 0.0 and not on:
		var step := TAU * minf(delta, _dodge_left) / DODGE_TIME
		car.global_basis = (Basis(_dodge_axis, step) * car.global_basis).orthonormalized()
		_dodge_left -= delta
	# Air roll: X held turns the stick's left/right into roll; LB/RB roll too.
	var airborne := not on and not car.on_magnetic
	var roll := 0.0
	if airborne and _dodge_left <= 0.0:
		roll = car._strength("stunt_spin_right") - car._strength("stunt_spin_left")
		if car._pressed("drift"):
			roll += car._axis("steer_left", "steer_right")
			car.air_steer_speed = 0.0
		else:
			car.air_steer_speed = _air_steer
		# No racing auto-level: the car keeps the attitude you give it. Just
		# before touching down with the stick let go, it eases its wheels
		# toward the floor (so a casual landing lands).
		car._trick_pitch = 0.0
		var stick := absf(car._axis("steer_left", "steer_right")) + car._strength("pitch_up") + car._strength("pitch_down")
		if stick < 0.2 and car.velocity.y < 0.0 and _near_floor(3.0):
			var want := Basis.looking_at(Vector3(-car.global_basis.z.x, 0, -car.global_basis.z.z).normalized() if Vector3(car.global_basis.z.x, 0, car.global_basis.z.z).length() > 0.2 else Vector3.FORWARD, Vector3.UP)
			car.global_basis = car.global_basis.orthonormalized().slerp(want, 1.0 - exp(-5.0 * delta)).orthonormalized()
		roll = clampf(roll, -1.0, 1.0)
		if absf(roll) > 0.15:
			car.global_basis = (Basis(-car.global_basis.z, -roll * ROLL_SPEED * delta) * car.global_basis).orthonormalized()
	else:
		car.air_steer_speed = _air_steer
	# Boost: the racing boost on the ground; in the air, along the nose.
	if infinite_boost:
		car._set_boost(100.0)
	if airborne and car._pressed("boost") and car.boost > 0.0:
		var nose := -car.global_basis.z
		var v := car.velocity + nose * car.gravity * AIR_BOOST * delta
		if v.length() > car.boost_speed:
			v = v.normalized() * maxf(car.velocity.length(), car.boost_speed)
		car.velocity = v
		car.speed = v.length()
		car._set_boost(maxf(car.boost - car.boost_drain_rate * delta, 0.0))
		car.is_boosting = true
	# Walls and the ceiling (Rauel, Oct 9): momentum carries you up, gravity
	# pulls you back along the surface (climbing slows you, more than the
	# engine can make up; only boost keeps you climbing), and too slow on a
	# wall, or anything short of near top speed on the ceiling, you drop off.
	if on:
		var up := car.global_basis.y
		if up.y < 0.95:
			var fwd := -car.global_basis.z
			car.speed += (Vector3.DOWN * car.gravity).dot(fwd) * WALL_GRAVITY * delta
		var need := CEILING_MIN_SPEED if up.y < -0.3 else (WALL_MIN_SPEED if up.y < 0.5 else 0.0)
		if need > 0.0 and absf(car.speed) < need:
			# Off it: let go and come away from the surface, so the wheels
			# don't keep driving you up it.
			car._magnet_release_left = 0.6
			car.on_magnetic = false
			car.velocity += up * 4.0
			_off_t = 0.2
	# Stuck on the roof (or a side): after a moment, back on the wheels.
	if car.global_basis.y.y < 0.3 and car.velocity.length() < 3.0 and _near_floor(1.6):
		_upside_t += delta
		if _upside_t > 1.2:
			_upside_t = 0.0
			var f := Vector3(-car.global_basis.z.x, 0, -car.global_basis.z.z)
			if f.length() < 0.1:
				f = Vector3.FORWARD
			car.global_position += Vector3.UP * 1.2
			car.global_basis = Basis.looking_at(f.normalized(), Vector3.UP)
			car.velocity = Vector3.UP * 4.0
	else:
		_upside_t = 0.0


func _near_floor(reach: float) -> bool:
	var q := PhysicsRayQueryParameters3D.create(car.global_position + Vector3.UP * 0.3, car.global_position + Vector3.DOWN * reach, 1)
	q.exclude = [car.get_rid()]
	return not car.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## Supersonic: fast enough to demolish whoever you hit.
func supersonic() -> bool:
	return car.velocity.length() >= car.boost_speed * 0.9
