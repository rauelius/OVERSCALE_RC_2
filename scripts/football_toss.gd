class_name FootballToss
extends Node3D
## The football team practising beside the road: now and then a ball sails
## over onto the track and bounces across it. Rare and harmless-ish: a ball
## that hits you knocks a little speed off.

@export var from := Vector3.ZERO   # on the field
@export var to := Vector3.ZERO     # across the road
@export var every_min := 9.0
@export var every_max := 18.0

var _wait := 6.0
var _ball: MeshInstance3D
var _t := -1.0
var _hit := {}
const FLIGHT := 2.2


func _ready() -> void:
	_ball = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.35
	s.height = 0.7
	_ball.mesh = s
	_ball.scale = Vector3(1.0, 1.0, 1.7)   # a football shape
	_ball.material_override = Weapons.lit(Color(0.5, 0.25, 0.1))
	_ball.visible = false
	add_child(_ball)
	_wait = randf_range(2.0, every_max)


func _physics_process(delta: float) -> void:
	if _t < 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_t = 0.0
			_hit.clear()
			_ball.visible = true
		return
	_t += delta
	var k := _t / FLIGHT
	if k >= 1.0:
		_t = -1.0
		_wait = randf_range(every_min, every_max)
		_ball.visible = false
		return
	var p := from.lerp(to, k)
	# One big throw, then smaller bounces across the road.
	var h := 0.0
	if k < 0.55:
		var a := k / 0.55
		h = 4.0 * 9.0 * a * (1.0 - a)
	else:
		var b := (k - 0.55) / 0.45
		h = absf(sin(b * PI * 3.0)) * 1.6 * (1.0 - b)
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 5.0, p + Vector3.DOWN * 10.0)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var ground := p.y
	if not hit.is_empty() and not (hit.collider is RCCar):
		ground = (hit.position as Vector3).y
	_ball.global_position = Vector3(p.x, ground + 0.4 + h, p.z)
	_ball.rotate_x(delta * 12.0)
	for c in Weapons.cars(get_tree()):
		var car := c as RCCar
		if not _hit.has(car) and car.global_position.distance_to(_ball.global_position) < 1.6:
			_hit[car] = true
			car.speed *= 0.85
			Weapons.play_at(self, car.global_position, "land", -8.0)
