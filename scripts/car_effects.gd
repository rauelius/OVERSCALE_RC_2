class_name CarEffects
extends Node3D
## Visual effects for a car: sparks from the rear wheels while drifting
## (orange, turning blue once your boost meter is full) and a flame from the
## exhaust while boosting. During a Battery Surge the flame turns electric
## blue, sparks crackle off the wheels and the car glows. RCCar adds this
## node to itself.

var _car: RCCar
var _sparks: Array[CPUParticles3D] = []
var _flame: CPUParticles3D
var _flame_core: CPUParticles3D
var _spark_mat: StandardMaterial3D
var _flame_ramps: Array[Gradient] = []   # [normal, surge]
var _core_ramps: Array[Gradient] = []
var _glow: OmniLight3D
var _surging := false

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
	_flame_ramps = [_flame.color_ramp, _ramp(Color(0.3, 0.6, 1.0, 0.85), Color(0.2, 0.2, 1.0, 0.0))]
	_core_ramps = [_flame_core.color_ramp, _ramp(Color(0.85, 0.95, 1.0, 0.95), Color(0.4, 0.7, 1.0, 0.0))]
	_glow = OmniLight3D.new()
	_glow.light_color = Color(0.45, 0.7, 1.0)
	_glow.light_energy = 0.0
	_glow.omni_range = 4.0
	_glow.position = Vector3(0, 0.6, 0)
	_glow.shadow_enabled = false
	add_child(_glow)


func _ramp(a: Color, b: Color) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, a)
	g.set_color(1, b)
	return g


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
	var surge := _car.is_surging()
	var drifting := _car.is_drifting and _car.is_on_floor() and _car.speed > 8.0
	var full := _car.boost >= 99.9 or surge
	for s in _sparks:
		s.emitting = drifting or (surge and _car.is_on_floor())
		s.color = SPARK_BLUE if full else SPARK_ORANGE
	if surge != _surging:
		_surging = surge
		_flame.color_ramp = _flame_ramps[1 if surge else 0]
		_flame_core.color_ramp = _core_ramps[1 if surge else 0]
	_glow.light_energy = (1.6 + 0.8 * sin(Time.get_ticks_msec() * 0.05)) if surge else 0.0
	var turbo := _car.is_turbo()
	_flame.emitting = turbo
	_flame_core.emitting = turbo
