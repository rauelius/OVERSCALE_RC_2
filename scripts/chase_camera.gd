extends Camera3D
## Chase camera that follows the car from behind.
##
## It trails behind smoothly instead of being glued to the car, which makes
## turns and drifts feel much better. It also slowly rolls to match the
## car's "up", so when you drive up a wall or around a loop the world turns
## and your controls still feel normal. The field of view widens as you go
## faster, which sells the sense of speed.

## The car to follow. Set this in the Inspector.
@export var target: RCCar
## How far behind the car the camera sits.
@export var distance := 7.0
## How high above the car (along the car's up) the camera sits.
@export var height := 2.6
## How quickly the camera catches up. Higher = tighter.
@export var follow_speed := 7.0
## How quickly the camera rolls to match the car on walls and loops.
@export var roll_speed := 6.0
## Field of view when standing still.
@export var base_fov := 70.0
## Field of view at full boost speed.
@export var fast_fov := 88.0

var _cam_up := Vector3.UP
var _back := Vector3.BACK


func _ready() -> void:
	# Ignore the parent's movement; we position ourselves every frame.
	top_level = true
	if target:
		target.respawned.connect(snap_to_target)
		snap_to_target()


## Jump straight to the resting position behind the car (used after resets).
func snap_to_target() -> void:
	_cam_up = target.global_basis.y
	_back = target.global_basis.z
	global_position = _desired_position()
	_look()
	reset_physics_interpolation()


func _physics_process(delta: float) -> void:
	if not target:
		return
	_cam_up = _cam_up.slerp(target.global_basis.y, 1.0 - exp(-roll_speed * delta)).normalized()

	# "Behind the car", flattened so it's perpendicular to our up.
	var back := target.global_basis.z
	back -= _cam_up * back.dot(_cam_up)
	if back.length() > 0.1:
		_back = back.normalized()

	# Aim slightly ahead of where the car will be, so smoothing doesn't make
	# the camera fall further and further behind at high speed.
	var vel := target.velocity
	var lead := (vel - _cam_up * vel.dot(_cam_up)) / follow_speed
	global_position = global_position.lerp(_desired_position() + lead, 1.0 - exp(-follow_speed * delta))
	_look()

	var speed_fraction := clampf(vel.length() / target.boost_speed, 0.0, 1.0)
	fov = lerpf(fov, lerpf(base_fov, fast_fov, speed_fraction), 1.0 - exp(-4.0 * delta))


func _desired_position() -> Vector3:
	return target.global_position + _back * distance + _cam_up * height


func _look() -> void:
	var focus := target.global_position + _cam_up * 0.8
	var dir := focus - global_position
	if dir.length() > 0.01 and dir.normalized().cross(_cam_up).length() > 0.01:
		look_at(focus, _cam_up)
