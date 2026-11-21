class_name SocCamera
extends Camera3D
## WheelBall's camera (the doc: "a chase camera and a ball-tracking camera"):
## behind the car, low; with the ball camera on (Select) it swings round so the
## ball is ahead, the car low in the frame. The right stick looks round
## (springs back). Kept inside the arena so it never ends up in a wall.
## During a victory roll (SocManager, celebrate) it's the car camera behind
## the scorer whatever the ball camera says (the ball's dead in the net).

const F := preload("res://scripts/soccar/soc_field.gd")

var car: RCCar
var rig: SocRig
var ball: Node3D
var distance := 7.0
var height := 2.6
var _pos := Vector3.ZERO
var _look := Vector3.ZERO
var _up := Vector3.UP
var _orbit := 0.0
var _ready_once := false
var _last_back := Vector3.BACK
var _last_car_pos := Vector3.ZERO
## The sonic boom's kick (1 at the boom, easing to 0): the view punches
## wider and the camera's knocked back a little.
## (Nov 21) Carrying the ball: the shake (metres, at full speed) and the
## extra field of view (degrees).
const CARRY_SHAKE := 0.035
const CARRY_FOV := 6.0
var _carry_k := 0.0
var _kick := 0.0
## The victory roll: follow the car, not the (dead) ball.
var celebrate := false


func _ready() -> void:
	fov = 76.0
	far = 3000.0
	if rig:
		rig.sonic_boom.connect(func(): _kick = 1.0)


func snap() -> void:
	_ready_once = false


func _physics_process(delta: float) -> void:
	if car == null or not is_instance_valid(car):
		return
	var cp := car.global_position
	if _ready_once and cp.distance_to(_last_car_pos) > 20.0:
		snap()
	_last_car_pos = cp
	# Keep the arena horizon upright while the car drives on walls or rolls.
	# Attitude belongs to the car; the camera supplies a stable aiming frame.
	_up = Vector3.UP
	var back := car.global_basis.z
	back = (back - _up * back.dot(_up))
	if back.length() < 0.2:
		back = Vector3(car.velocity.x, 0, car.velocity.z) * -1.0
	back = back.normalized() if back.length() > 0.01 else _last_back
	# Mid-dodge the car turns right over (its back points the other way
	# halfway round): hold the heading it had going in.
	if rig and rig.in_dodge() and rig.dodge_back() != Vector3.ZERO:
		back = rig.dodge_back()
	var look := cp + _up * 1.0 - back * 4.0
	if rig and rig.ball_cam and not celebrate and ball and is_instance_valid(ball):
		var to_ball := ball.global_position - cp
		var flat := to_ball - _up * to_ball.dot(_up)
		if flat.length() > 1.0:
			back = -flat.normalized()
		# Follow height too: the old 4.5-unit clamp lost high balls. A point
		# between ball and car keeps both readable during an aerial challenge.
		var tb := to_ball.limit_length(24.0) * 0.65
		look = cp + tb + _up * 0.6
	_last_back = back
	# The right stick swings it round the car.
	var ip := car.input_prefix
	var sx := Input.get_action_strength(ip + "cam_right") - Input.get_action_strength(ip + "cam_left")
	if absf(sx) > 0.15:
		_orbit = clampf(_orbit + sx * 3.0 * delta, -PI, PI)
		look = cp + _up * 1.0
	else:
		_orbit = move_toward(_orbit, 0.0, 4.0 * delta)
	back = back.rotated(_up, _orbit)
	var speed_f := clampf(car.velocity.length() / car.boost_speed, 0.0, 1.0)
	_kick = maxf(_kick - delta * 2.2, 0.0)
	var kick := _kick * _kick
	var want := cp + back * (distance + speed_f * 1.2 + kick * 1.6) + _up * (height + kick * 0.35 * sin(_kick * 40.0))
	want = _inside(want)
	if not _ready_once:
		_pos = want
		_look = look
		_ready_once = true
	_pos = _pos.lerp(want, 1.0 - exp(-12.0 * delta))
	_pos = _clip_camera(_pos, cp)
	_look = _look.lerp(look, 1.0 - exp(-10.0 * delta))
	var ss := 2.0 if rig and rig.is_supersonic() else 0.0
	# (Nov 21, Rauel) Carrying the ball in the static grip: a subtler shake
	# than the kickoff's, and the fish-eye comes in a little.
	var carrying: bool = ball != null and is_instance_valid(ball) and ball.get("carrier") == car and not celebrate
	_carry_k = move_toward(_carry_k, 1.0 if carrying else 0.0, delta * (2.5 if carrying else 1.5))
	ss += CARRY_FOV * _carry_k
	fov = lerpf(fov, 74.0 + speed_f * 10.0 + ss, 1.0 - exp(-3.0 * delta))
	if kick > 0.0:
		fov = maxf(fov, 74.0 + speed_f * 10.0 + ss + kick * 8.0)
	if _pos.distance_to(_look) > 0.2:
		var toward := _look - _pos
		if Vector2(toward.x, toward.z).length() < 0.05:
			_look -= _last_back * 0.1
		# (Nov 20) The kickoff launch: Racing's faint shake while charging
		# and the kick back at GO (LaunchFx).
		var at := _pos
		var lfx: LaunchFx = car.launch_fx if car.launch_fx and is_instance_valid(car.launch_fx) else null
		if lfx:
			at += global_basis.y * lfx.cam_shake + global_basis.z * lfx.cam_kick
		if _carry_k > 0.0:
			var t := Time.get_ticks_msec() / 1000.0
			var amp := CARRY_SHAKE * _carry_k * (0.4 + 0.6 * speed_f)
			at += (global_basis.x * (sin(t * 31.0) + 0.5 * sin(t * 53.0)) + global_basis.y * (sin(t * 37.0 + 1.3) + 0.5 * sin(t * 61.0))) * amp
		look_at_from_position(at, _look, _up)
		if lfx and lfx.cam_tilt != 0.0:
			rotate_object_local(Vector3.FORWARD, lfx.cam_tilt)   # (Nov 21: the rev-up tilt)


## A rectangular clamp is insufficient at rounded corners and the goal lip.
func _clip_camera(p: Vector3, cp: Vector3) -> Vector3:
	var anchor := cp + car.global_basis.y * 0.8
	var q := PhysicsRayQueryParameters3D.create(anchor, p, 1)
	q.exclude = [car.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		return (hit.position as Vector3) + (hit.normal as Vector3) * 0.3
	return p


## Keep the camera inside the walls and under the ceiling.
func _inside(p: Vector3) -> Vector3:
	var hx := F.L * 0.5 - 1.0
	var hz := F.W * 0.5 - 1.0
	if absf(p.z) < F.GOAL_W * 0.5 - 1.0 and p.y < F.GOAL_H - 1.0:
		hx = F.L * 0.5 + F.GOAL_D - 1.0
	p.x = clampf(p.x, -hx, hx)
	p.z = clampf(p.z, -hz, hz)
	p.y = clampf(p.y, 0.8, F.H - 1.0)
	var center := Vector2(F.L * 0.5 - F.CORNER, F.W * 0.5 - F.CORNER)
	var corner := Vector2(absf(p.x), absf(p.z)) - center
	var radius := F.CORNER - 1.0
	if corner.x > 0.0 and corner.y > 0.0 and corner.length() > radius:
		corner = corner.normalized() * radius
		p.x = signf(p.x) * (center.x + corner.x)
		p.z = signf(p.z) * (center.y + corner.y)
	return p
