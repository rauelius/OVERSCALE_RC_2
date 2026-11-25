class_name WaterBalloon
extends Node3D
## A water balloon: lobbed forward in an arc. Soaks a car it lands on (spin
## out), otherwise bursts into a slippery puddle. Made by Weapons.use().

@export var throw_speed := 30.0
@export var throw_up := 9.0
@export var gravity := 30.0
@export var hit_radius := 2.2

var _owner_car: RCCar
var _vel := Vector3.ZERO
var _age := 0.0


## `backward`: just drop it right behind you (hold down when using it).
func launch(from: RCCar, backward := false) -> void:
	_owner_car = from
	var up := from.global_basis.y
	var fwd := -from.global_basis.z
	if backward:
		_vel = up * 2.0 + from.velocity * 0.2
		global_position = from.global_position + up * 0.9 - fwd * 2.6
	else:
		_vel = fwd * throw_speed + up * throw_up + from.velocity * 0.85
		global_position = from.global_position + up * 1.2 + fwd * 1.5
	var mesh := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.45
	s.height = 0.8
	mesh.mesh = s
	mesh.material_override = Weapons.flat_material(Weapons.COLORS.balloon, 0.85, 0.3)
	add_child(mesh)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > 6.0:
		queue_free()
		return
	_vel += Vector3.DOWN * gravity * delta
	var step := _vel * delta
	var exclude: Array[RID] = []
	for c in Weapons.cars(get_tree()):
		exclude.append((c as CollisionObject3D).get_rid())
	var q := PhysicsRayQueryParameters3D.create(global_position, global_position + step)
	q.exclude = exclude
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if _age > 0.15 and (GumDrop.block(get_tree(), global_position + step * 0.5, 0.7, _owner_car)
			or OrbitItems.block(get_tree(), global_position + step * 0.5, 0.7, _owner_car)):
		_burst(global_position, Vector3.UP, false)
		return
	for c in Weapons.cars(get_tree()):
		var car := c as RCCar
		if car == _owner_car and _age < 0.5:
			continue
		var center := car.global_position + car.global_basis.y * 0.5
		if center.distance_to(global_position + step * 0.5) < hit_radius:
			if car.take_hit(-1.0, true, false, _owner_car if is_instance_valid(_owner_car) else null) and is_instance_valid(_owner_car):
				_owner_car.scored_hit.emit()
			_burst(car.global_position, car.global_basis.y, false)
			return
	if not hit.is_empty():
		var n: Vector3 = hit.normal
		_burst(hit.position, n, n.dot(Vector3.UP) > 0.5)
		return
	global_position += step
	rotate_y(delta * 3.0)


func _burst(pos: Vector3, normal: Vector3, leave_puddle: bool) -> void:
	Weapons.play_at(get_parent(), pos, "splash", 0.0)
	if leave_puddle:
		var puddle := Puddle.new()
		get_parent().add_child(puddle)
		puddle.place(pos, normal)
		if is_instance_valid(_owner_car):
			puddle.spare(_owner_car, 1.5)   # the thrower gets away clean
	queue_free()
