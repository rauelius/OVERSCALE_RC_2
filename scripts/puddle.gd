class_name Puddle
extends Node3D
## A slippery puddle left by a water balloon. Cars that drive through it lose
## grip and wobble for a moment. Dries up after a while.

@export var radius := 3.2
@export var life := 12.0

var _age := 0.0
var _recent := {}   # car -> seconds until it can slip here again
var _mesh: MeshInstance3D


## Don't make `car` slip for the next `seconds` (whoever dropped it).
func spare(car: RCCar, seconds: float) -> void:
	_recent[car] = seconds


func place(pos: Vector3, normal: Vector3) -> void:
	var up := normal.normalized()
	var side := up.cross(Vector3.FORWARD)
	if side.length() < 0.1:
		side = up.cross(Vector3.RIGHT)
	side = side.normalized()
	global_transform = Transform3D(Basis(side, up, side.cross(up)).orthonormalized(), pos + up * 0.06)
	_mesh = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius
	disc.height = 0.03
	disc.radial_segments = 24
	_mesh.mesh = disc
	var mat := Weapons.flat_material(Weapons.COLORS.balloon, 0.55, 0.15)
	mat.roughness = 0.05
	mat.metallic = 0.3
	_mesh.material_override = mat
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > life:
		queue_free()
		return
	if _age > life - 2.0:
		var k := (life - _age) / 2.0
		_mesh.scale = Vector3(k, 1.0, k)
	for car in _recent.keys():
		_recent[car] -= delta
		if _recent[car] <= 0.0:
			_recent.erase(car)
	var r := radius * _mesh.scale.x
	for c in Weapons.cars(get_tree()):
		var car := c as RCCar
		if _recent.has(car):
			continue
		var rel := car.global_position - global_position
		var up := global_basis.y
		if absf(rel.dot(up)) < 1.5 and (rel - up * rel.dot(up)).length() < r:
			car.slip()
			_recent[car] = 1.5
