class_name WindZone
extends Area3D
## Directional wind (rotor wash, crosswinds at altitude). Every car inside
## is pushed: on the ground it slides sideways (grip settles it at about
## strength / grip), in the air it drifts further - so you can lean on it
## to stretch a jump. Readable, not random: the push is steady, with an
## optional gust that swells on a fixed beat. White streaks show which way
## it blows.
##   radial: pushes away from the zone's centre (a rotor overhead)
##   otherwise: pushes along `direction` (world space)

@export var size := Vector3(30, 12, 30)
@export var direction := Vector3(1, 0, 0)
@export var radial := false
@export var strength := 30.0
@export var air_factor := 0.6        ## push in the air, relative to the ground
@export var gust := 0.0              ## 0..1: how much it swells on the beat
@export var gust_period := 4.0
@export var streaks := true

var _cars := {}
var _t := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	add_child(cs)
	body_entered.connect(func(b): if b is RCCar: _cars[b] = true)
	body_exited.connect(func(b): _cars.erase(b))
	if streaks:
		_make_streaks()


func _make_streaks() -> void:
	var p := CPUParticles3D.new()
	p.amount = int(clampf(size.x * size.z / 40.0, 16.0, 90.0))
	p.lifetime = 1.2
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(size.x * 0.5, minf(size.y * 0.3, 3.0), size.z * 0.5)
	var m := BoxMesh.new()
	m.size = Vector3(0.08, 0.08, 2.2)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 1, 1, 0.35)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material = mat
	p.mesh = m
	p.particle_flag_align_y = false
	p.gravity = Vector3.ZERO
	p.position.y = -size.y * 0.3
	if radial:
		p.direction = Vector3(1, 0, 0)
		p.spread = 180.0
		p.flatness = 1.0
		p.initial_velocity_min = 10.0
		p.initial_velocity_max = 16.0
	else:
		var d := to_local(global_position + direction.normalized()) if is_inside_tree() else direction.normalized()
		p.direction = d
		p.spread = 4.0
		p.initial_velocity_min = 14.0
		p.initial_velocity_max = 20.0
	p.local_coords = true
	add_child(p)


func strength_now() -> float:
	var swell := 0.5 + 0.5 * sin(_t * TAU / gust_period)
	return strength * (1.0 + gust * (swell * swell * 2.0 - 0.5))


func _physics_process(delta: float) -> void:
	_t += delta
	var s := strength_now()
	for c in _cars.keys():
		var car := c as RCCar
		if not is_instance_valid(car):
			_cars.erase(c)
			continue
		if car.in_cannon_flight() or car.is_grinding:
			continue
		var dir := direction
		if radial:
			dir = car.global_position - global_position
		dir.y = 0.0
		if dir.length() < 0.01:
			continue
		dir = dir.normalized()
		if car.is_on_floor():
			var up := car.global_basis.y
			car.velocity += (dir - up * dir.dot(up)) * s * delta
		else:
			car.velocity += dir * s * air_factor * delta
