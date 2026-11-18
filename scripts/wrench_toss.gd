class_name WrenchToss
extends Node3D
## (Nov 18, Rauel's Phase 5 batch 2) WRENCHING IT: for 2 s from the first
## throw, each tap of fire throws a wrench (up to about 8 a second) in an arc
## ahead, about 25 m, with a small random spray. A hit works like a Foam Dart
## hit (a spin-out, 3 honeycombs dropped); shields, gum drops and guarding
## rings don't stop them. RCCar.throw_wrench makes these.

const RANGE := 25.0
const FLIGHT := 0.75
const HIT := 1.5

var owner_car: RCCar
var _vel := Vector3.ZERO
var _age := 0.0
var _model: Node3D
var _spin := Vector3.ZERO


func launch(from: RCCar) -> void:
	owner_car = from
	var b := from.global_basis
	global_position = from.global_position + b.y * 1.0 - b.z * 1.2
	var dir := (-b.z).rotated(b.y, randf_range(-0.09, 0.09))
	var horiz := dir * (RANGE / FLIGHT) + from.velocity.project(dir).limit_length(40.0)
	_vel = horiz + b.y * (9.8 * FLIGHT * 0.5 + randf_range(-0.6, 0.6))
	_spin = Vector3(randf_range(14.0, 20.0), randf_range(-4.0, 4.0), 0.0)
	_model = wrench_model(0.75)
	add_child(_model)


## A chrome open-end wrench made in code (also the stand-in icon).
static func wrench_model(length: float) -> Node3D:
	var root := Node3D.new()
	var metal := StandardMaterial3D.new()
	metal.albedo_color = Color(0.78, 0.8, 0.84)
	metal.metallic = 0.9
	metal.roughness = 0.25
	metal.emission_enabled = true
	metal.emission = Color(0.25, 0.27, 0.3)
	var shaft := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(length * 0.13, length * 0.05, length * 0.7)
	shaft.mesh = bm
	shaft.material_override = metal
	root.add_child(shaft)
	for e in [-1.0, 1.0]:
		var head := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = length * 0.07
		tm.outer_radius = length * 0.15
		head.mesh = tm
		head.material_override = metal
		head.scale = Vector3(1.0, 0.6, 1.0)
		head.position = Vector3(0, 0, e * length * 0.4)
		root.add_child(head)
	return root


func _physics_process(delta: float) -> void:
	_age += delta
	_vel += Vector3.DOWN * 9.8 * delta
	var step := _vel * delta
	_model.rotation += _spin * delta
	# Hit a racer?
	for c in Weapons.cars(get_tree()):
		var car := c as RCCar
		if car == owner_car:
			continue
		if (car.global_position + car.global_basis.y * 0.5).distance_to(global_position) < HIT:
			if car.take_hit(-1.0, true, true) and is_instance_valid(owner_car):
				owner_car.scored_hit.emit()
			Weapons.play_at(get_parent(), global_position, "wall_hit", -2.0)
			queue_free()
			return
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(global_position, global_position + step)
	var ex: Array[RID] = []
	for c in Weapons.cars(get_tree()):
		ex.append((c as CollisionObject3D).get_rid())
	q.exclude = ex
	if not space.intersect_ray(q).is_empty() or _age > 3.0:
		Weapons.play_at(get_parent(), global_position, "wall_hit", -10.0)
		queue_free()
		return
	global_position += step
