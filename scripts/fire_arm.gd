class_name FireArm
extends Node3D
## A rotating fire mechanism: a stone-and-iron post in the road with arms
## that sweep round just above the floor, each one a pipe of flame. Steady
## speed, so the rhythm can be learned. Touch the fire and you spin out.
##
## Grand Hall version: short arms, open floor round the outside (cautious
## line) and a quicker line close to the post. Conservatory version: long
## arms that fill the passage, so you pick a side and time it.

@export var arms := 2
@export var length := 5.5          ## from the post's middle to the arm tip
@export var turns_per_sec := 0.22
@export var phase := 0.0           ## starting angle, 0..1 of a turn
@export var post_radius := 1.2
@export var height := 0.75         ## arm height above the floor
@export var clockwise := true

var _t := 0.0
var _rotor: Node3D
var _light: OmniLight3D
var _hit := {}


func _ready() -> void:
	add_to_group("timed_hazards")
	var stone := Weapons.lit(Color(0.42, 0.38, 0.34), 0.95)
	var iron := Weapons.lit(Color(0.2, 0.19, 0.19), 0.45)
	iron.metallic = 0.6
	# The post (solid: drive round it, not through it).
	var body := StaticBody3D.new()
	body.name = "Post"
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = post_radius
	cyl.height = 3.0
	cs.shape = cyl
	cs.position = Vector3(0, 1.5, 0)
	body.add_child(cs)
	var pm := MeshInstance3D.new()
	var pc := CylinderMesh.new()
	pc.top_radius = post_radius * 0.8
	pc.bottom_radius = post_radius
	pc.height = 3.0
	pm.mesh = pc
	pm.material_override = stone
	pm.position = Vector3(0, 1.5, 0)
	body.add_child(pm)
	add_child(body)
	_rotor = Node3D.new()
	_rotor.name = "Rotor"
	_rotor.position = Vector3(0, height, 0)
	add_child(_rotor)
	var hub := MeshInstance3D.new()
	var hc := CylinderMesh.new()
	hc.top_radius = post_radius + 0.25
	hc.bottom_radius = post_radius + 0.25
	hc.height = 0.5
	hub.mesh = hc
	hub.material_override = iron
	_rotor.add_child(hub)
	var flame := Weapons.flat_material(Color(1.0, 0.55, 0.12), 0.85, 3.0)
	flame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	for i in arms:
		var a := TAU * float(i) / arms
		var arm := Node3D.new()
		arm.rotation = Vector3(0, a, 0)
		_rotor.add_child(arm)
		var pipe := MeshInstance3D.new()
		var pp := CylinderMesh.new()
		pp.top_radius = 0.22
		pp.bottom_radius = 0.22
		pp.height = length - post_radius
		pp.radial_segments = 8
		pipe.mesh = pp
		pipe.material_override = iron
		pipe.rotation = Vector3(0, 0, PI * 0.5)
		pipe.position = Vector3(post_radius + (length - post_radius) * 0.5, 0, 0)
		arm.add_child(pipe)
		# Flames licking up along the pipe.
		var p := CPUParticles3D.new()
		p.amount = int(10 + length * 5)
		p.lifetime = 0.45
		var m := SphereMesh.new()
		m.radius = 0.35
		m.height = 0.7
		m.radial_segments = 6
		m.rings = 3
		m.material = flame
		p.mesh = m
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3((length - post_radius) * 0.5, 0.1, 0.15)
		p.position = pipe.position + Vector3(0, 0.25, 0)
		p.direction = Vector3(0, 1, 0)
		p.spread = 20.0
		p.gravity = Vector3(0, 3.0, 0)
		p.initial_velocity_min = 1.2
		p.initial_velocity_max = 2.4
		p.local_coords = false
		var grow := Curve.new()
		grow.add_point(Vector2(0, 1.0))
		grow.add_point(Vector2(1, 0.2))
		p.scale_amount_curve = grow
		var ramp := Gradient.new()
		ramp.set_color(0, Color(1.0, 0.85, 0.4, 1.0))
		ramp.set_color(1, Color(0.9, 0.2, 0.05, 0.0))
		p.color_ramp = ramp
		p.emitting = true
		arm.add_child(p)
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.55, 0.2)
	_light.omni_range = length * 2.6
	_light.light_energy = 2.2
	_light.position = Vector3(0, 2.0, 0)
	add_child(_light)
	var roar := AudioStreamPlayer3D.new()
	roar.stream = load("res://assets/sfx/fire_loop.wav")
	roar.bus = "SFX"
	roar.volume_db = -6.0
	roar.unit_size = 8.0
	roar.max_distance = 60.0
	roar.autoplay = true
	add_child(roar)


## How far from the post's middle a driver should pass (for the AI):
## just outside the post, or out past the arm tips.
func pass_offset(wide: bool) -> float:
	return length + 1.8 if wide else post_radius + 1.7


func rotor_angle(t: float) -> float:
	return (TAU * (phase + t * turns_per_sec)) * (-1.0 if clockwise else 1.0)


## Is the spot swept by fire (now + ahead seconds)? For the AI.
func danger_at(p: Vector3, ahead: float) -> bool:
	var l := to_local(p)
	var r := Vector2(l.x, l.z).length()
	if r > length + 1.6 or r < post_radius + 0.3:
		return false   # (the post itself is a steering problem, not fire)
	var ang := atan2(-l.z, l.x)
	for dt: float in [0.0, 0.3, 0.6]:
		var base := rotor_angle(_t + ahead + dt)
		for i in arms:
			var arm_a := base + TAU * float(i) / arms
			if absf(wrapf(ang - arm_a, -PI, PI)) * maxf(r, 1.0) < 2.4:
				return true
	return false


func _physics_process(delta: float) -> void:
	_t += delta
	var a := rotor_angle(_t)
	_rotor.rotation = Vector3(0, a, 0)
	_light.light_energy = 2.0 + 0.5 * sin(_t * 23.0) * sin(_t * 7.0)
	for car in _hit.keys():
		if not is_instance_valid(car) or _t > float(_hit[car]):
			_hit.erase(car)
	for c in Weapons.cars(get_tree()):
		var car := c as RCCar
		if _hit.has(car):
			continue   # just burned: a moment to get clear
		var l := to_local(car.global_position)
		var r := Vector2(l.x, l.z).length()
		if r > length + 0.8 or r < post_radius or absf(l.y - height) > 1.6:
			continue
		var ang := atan2(-l.z, l.x)
		for i in arms:
			var arm_a := a + TAU * float(i) / arms
			# The arm is a line; the car is about 1 unit across.
			if absf(wrapf(ang - arm_a, -PI, PI)) * r < 1.1:
				_hit[car] = _t + 3.5
				if car.take_hit():
					Weapons.play_at(self, car.global_position, "fire_burst", 0.0)
				# Knocked along with the arm, out of its path.
				var spin := -1.0 if clockwise else 1.0
				var tangent := global_basis * Vector3(-sin(ang) * spin, 0, -cos(ang) * spin)
				var outward := global_basis * Vector3(l.x, 0, l.z).normalized()
				car.velocity += (tangent.normalized() * 6.0 + outward * 4.0)
				break
