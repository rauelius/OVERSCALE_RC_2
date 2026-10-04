class_name CarEffects
extends Node3D
## Visual effects for a car: sparks from the rear wheels while drifting
## (orange, turning blue once your boost meter is full) and a flame from the
## exhaust while boosting. RCCar adds this node to itself.

var _car: RCCar
var _sparks: Array[CPUParticles3D] = []
var _flame: CPUParticles3D
var _flame_core: CPUParticles3D
var _spark_mat: StandardMaterial3D

const SPARK_HOT := Color(1.0, 0.85, 0.4)
const SPARK_ORANGE := Color(1.0, 0.45, 0.1)
const SPARK_BLUE := Color(0.35, 0.7, 1.0)


func setup(car: RCCar, rear_left: Vector3, rear_right: Vector3, exhaust: Vector3) -> void:
	_car = car
	for p in [rear_left, rear_right]:
		var s := _make_sparks()
		s.position = p
		add_child(s)
		_sparks.append(s)
	_flame = _make_flame(0.12, Color(0.85, 0.32, 0.05, 0.8), Color(0.6, 0.05, 0.0, 0.0), 0.14)
	_flame.position = exhaust
	add_child(_flame)
	_flame_core = _make_flame(0.07, Color(1.0, 0.85, 0.5, 0.9), Color(1.0, 0.4, 0.1, 0.0), 0.09)
	_flame_core.position = exhaust
	_flame_core.amount = 18
	add_child(_flame_core)


func _glow_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _make_sparks() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = 60
	p.lifetime = 0.3
	p.local_coords = false
	var quad := QuadMesh.new()
	quad.size = Vector2(0.05, 0.05)
	_spark_mat = _glow_material()
	quad.material = _spark_mat
	p.mesh = quad
	p.direction = Vector3(0, 0.6, 1)   # backward and up, in the car's frame
	p.spread = 35.0
	p.initial_velocity_min = 5.0
	p.initial_velocity_max = 11.0
	p.gravity = Vector3(0, -22, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	p.color = SPARK_ORANGE
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	return p


func _make_flame(size: float, hot: Color, edge: Color, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = 28
	p.lifetime = life
	p.local_coords = true   # the flame stays attached to the exhaust
	var sphere := SphereMesh.new()
	sphere.radius = size
	sphere.height = size * 2.0
	sphere.radial_segments = 8
	sphere.rings = 4
	sphere.material = _glow_material()
	p.mesh = sphere
	p.direction = Vector3(0, 0.05, 1)   # straight out the back
	p.spread = 8.0
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 6.5
	p.gravity = Vector3.ZERO
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 1.0))
	shrink.add_point(Vector2(1, 0.15))
	p.scale_amount_curve = shrink
	var ramp := Gradient.new()
	ramp.set_color(0, hot)
	ramp.set_color(1, edge)
	p.color_ramp = ramp
	return p


func _process(_delta: float) -> void:
	if _car == null:
		return
	var drifting := _car.is_drifting and _car.is_on_floor() and _car.speed > 8.0
	var full := _car.boost >= 99.9
	for s in _sparks:
		s.emitting = drifting
		s.color = SPARK_BLUE if full else SPARK_ORANGE
	var turbo := _car.is_turbo()
	_flame.emitting = turbo
	_flame_core.emitting = turbo
