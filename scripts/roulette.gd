class_name RouletteWheel
extends Node3D
## A giant decorative roulette wheel set into the casino floor. The wheel
## turns, and two padded "fret" arms sweep round over it at a steady speed
## from the centre turret - learn the rhythm and drive through the gap.
## Clip an arm and you're shoved off your line and lose speed. The turret
## in the middle is solid.

@export var radius := 9.0
@export var arms := 2
@export var turns_per_sec := 0.16
@export var phase := 0.0
@export var post_radius := 1.8

var _t := 0.0
var _wheel: Node3D
var _rotor: Node3D
var _ball: Node3D
var _hit := {}


func _ready() -> void:
	add_to_group("timed_hazards")
	_t = phase / turns_per_sec
	var gold := Weapons.lit(Color(0.95, 0.75, 0.25), 0.25)
	gold.metallic = 0.8
	var wood := Weapons.lit(Color(0.35, 0.15, 0.08), 0.4)
	# The wheel: red/black pockets round the rim (flush with the floor).
	_wheel = Node3D.new()
	add_child(_wheel)
	var base := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = radius
	bm.bottom_radius = radius
	bm.height = 0.06
	bm.radial_segments = 36
	base.mesh = bm
	base.material_override = Weapons.lit(Color(0.1, 0.35, 0.15), 0.3)
	base.position.y = 0.03
	_wheel.add_child(base)
	for i in 36:
		var a := TAU * i / 36.0
		var pocket := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(TAU * radius / 36.0 * 0.9, 0.04, 1.6)
		pocket.mesh = pm
		pocket.material_override = Weapons.lit(Color(0.8, 0.08, 0.08) if i % 2 == 0 else Color(0.06, 0.06, 0.06), 0.3)
		pocket.transform = Transform3D(Basis(Vector3.UP, -a + PI * 0.5), Vector3(cos(a) * (radius - 0.9), 0.08, sin(a) * (radius - 0.9)))
		_wheel.add_child(pocket)
	# The centre turret (solid).
	var body := StaticBody3D.new()
	body.name = "Turret"
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = post_radius
	cyl.height = 2.6
	cs.shape = cyl
	cs.position.y = 1.3
	body.add_child(cs)
	var tm := MeshInstance3D.new()
	var tcm := CylinderMesh.new()
	tcm.top_radius = post_radius * 0.5
	tcm.bottom_radius = post_radius
	tcm.height = 2.6
	tm.mesh = tcm
	tm.material_override = gold
	tm.position.y = 1.3
	body.add_child(tm)
	add_child(body)
	# The sweeping fret arms.
	_rotor = Node3D.new()
	_rotor.position.y = 0.55
	add_child(_rotor)
	for i in arms:
		var a := TAU * i / arms
		var arm := MeshInstance3D.new()
		var am := BoxMesh.new()
		am.size = Vector3(radius - post_radius, 0.9, 0.8)
		arm.mesh = am
		arm.material_override = wood
		arm.transform = Transform3D(Basis(Vector3.UP, a), Vector3(cos(a), 0, -sin(a)) * (post_radius + (radius - post_radius) * 0.5))
		_rotor.add_child(arm)
		var cap := MeshInstance3D.new()
		var cm := SphereMesh.new()
		cm.radius = 0.6
		cm.height = 1.2
		cap.mesh = cm
		cap.material_override = gold
		cap.position = Vector3(cos(a), 0.2, -sin(a)) * radius
		_rotor.add_child(cap)
	# The ball, skittering round the rim the other way (just for show).
	_ball = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.7
	sm.height = 1.4
	(_ball as MeshInstance3D).mesh = sm
	(_ball as MeshInstance3D).material_override = Weapons.lit(Color(0.95, 0.95, 0.95), 0.1)
	add_child(_ball)


func rotor_angle(t: float) -> float:
	return TAU * (phase + t * turns_per_sec)


func pass_offset(wide: bool) -> float:
	return post_radius + (3.0 if wide else 2.0)


func danger_at(p: Vector3, ahead: float) -> bool:
	var l := to_local(p)
	var r := Vector2(l.x, l.z).length()
	if r > radius + 1.2 or r < post_radius + 0.3:
		return false
	var ang := atan2(-l.z, l.x)
	for dt: float in [0.0, 0.3, 0.6]:
		var base := rotor_angle(_t + ahead + dt)
		for i in arms:
			if absf(wrapf(ang - (base + TAU * float(i) / arms), -PI, PI)) * maxf(r, 1.0) < 2.6:
				return true
	return false


func _physics_process(delta: float) -> void:
	_t += delta
	var a := rotor_angle(_t)
	_rotor.rotation.y = a
	_wheel.rotation.y = -a * 0.4
	var ba := -_t * 2.2
	_ball.position = Vector3(cos(ba) * (radius - 0.6), 0.75, sin(ba) * (radius - 0.6))
	for c in Weapons.cars(get_tree()):
		var car := c as RCCar
		var l := to_local(car.global_position)
		if l.y < -0.5 or l.y > 2.0:
			continue
		var r := Vector2(l.x, l.z).length()
		if r < post_radius or r > radius + 0.6:
			continue
		var ang := atan2(-l.z, l.x)
		for i in arms:
			var arm_a := a + TAU * float(i) / arms
			if absf(wrapf(ang - arm_a, -PI, PI)) * r < 1.2:
				if _hit.has(car) and float(_hit[car]) > 0.0:
					continue
				_hit[car] = 0.8
				var sweep := Vector3(-sin(arm_a), 0, -cos(arm_a))   # the arm's direction of travel
				car.speed *= 0.6
				car.velocity += global_basis * sweep * 9.0
				Weapons.play_at(self, car.global_position, "bumper", -4.0)
	for k in _hit.keys():
		_hit[k] = float(_hit[k]) - delta
