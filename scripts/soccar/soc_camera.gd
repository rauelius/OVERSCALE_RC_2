class_name SocCamera
extends Camera3D
## Soc-Car's camera (the doc: "a chase camera and a ball-tracking camera"):
## behind the car, low; with the ball camera on (Y) it swings round so the
## ball is ahead, the car low in the frame. The right stick looks round
## (springs back). Kept inside the arena so it never ends up in a wall.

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


func _ready() -> void:
	fov = 76.0
	far = 3000.0


func snap() -> void:
	_ready_once = false


func _physics_process(delta: float) -> void:
	if car == null or not is_instance_valid(car):
		return
	var cp := car.global_position
	var grounded := car.is_on_floor() or car.on_magnetic
	# "Up" for the camera: the car's up on the ground (walls too), else the sky.
	var want_up := car.global_basis.y if grounded and car.global_basis.y.y > -0.2 else Vector3.UP
	var nu := _up.lerp(want_up.normalized(), 1.0 - exp(-4.0 * delta))
	_up = nu.normalized() if nu.length() > 0.1 else Vector3.UP
	var back := car.global_basis.z
	back = (back - _up * back.dot(_up))
	if back.length() < 0.2:
		back = Vector3(car.velocity.x, 0, car.velocity.z) * -1.0
	back = back.normalized() if back.length() > 0.01 else Vector3.BACK
	var look := cp + _up * 1.0 - back * 4.0
	if rig and rig.ball_cam and ball and is_instance_valid(ball):
		var to_ball := ball.global_position - cp
		var flat := to_ball - _up * to_ball.dot(_up)
		if flat.length() > 1.0:
			back = -flat.normalized()
		# (Tilted up no more than keeps the car in the bottom of the frame.)
		var tb := to_ball.limit_length(24.0) * 0.8
		tb -= _up * maxf(tb.dot(_up) - 4.5, 0.0)
		look = cp + tb + _up * 0.6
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
	var want := cp + back * (distance + speed_f * 1.2) + _up * height
	want = _inside(want)
	if not _ready_once:
		_pos = want
		_look = look
		_ready_once = true
	_pos = _pos.lerp(want, 1.0 - exp(-12.0 * delta))
	_look = _look.lerp(look, 1.0 - exp(-10.0 * delta))
	fov = lerpf(fov, 74.0 + speed_f * 10.0, 1.0 - exp(-3.0 * delta))
	if _pos.distance_to(_look) > 0.2:
		look_at_from_position(_pos, _look, _up if absf(_up.dot((_look - _pos).normalized())) < 0.95 else Vector3.UP)


## Keep the camera inside the walls and under the ceiling.
func _inside(p: Vector3) -> Vector3:
	var hx := F.L * 0.5 - 1.0
	var hz := F.W * 0.5 - 1.0
	if absf(p.z) < F.GOAL_W * 0.5 - 1.0 and p.y < F.GOAL_H - 1.0:
		hx = F.L * 0.5 + F.GOAL_D - 1.0
	p.x = clampf(p.x, -hx, hx)
	p.z = clampf(p.z, -hz, hz)
	p.y = clampf(p.y, 0.8, F.H - 1.0)
	return p
