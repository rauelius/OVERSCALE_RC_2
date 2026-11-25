class_name FoamDart
extends Node3D
## A foam dart: flies straight ahead hugging the road and spins out the first
## car it touches. Walls bounce it (it can come back at you); after
## `bounces` bounces, or `life` seconds, it's gone. Made by Weapons.use().

@export var speed := 85.0
@export var life := 7.0
@export var hit_radius := 1.8
@export var bounces := 7
var _bounced := 0
## (Nov 18) Subclasses: stopped by gum drops / guarding rings? A car to home
## in on (flat, along the road)?
var blockable := true
var homing: RCCar = null
var turn_rate := 3.5

var _owner_car: RCCar
var _dir := Vector3.FORWARD
var _up := Vector3.UP
var _age := 0.0


## `backward`: fire it out the back instead (hold down when using it).
func launch(from: RCCar, backward := false) -> void:
	_owner_car = from
	_up = from.global_basis.y
	var aim := from.global_basis.z if backward else -from.global_basis.z
	_dir = (aim - _up * aim.dot(_up)).normalized()
	if not backward:
		speed = maxf(speed, from.speed + 45.0)
	global_position = from.global_position + _up * 0.7 + _dir * 1.8
	_build()
	_face()


func _build() -> void:
	var body := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.13
	cyl.bottom_radius = 0.13
	cyl.height = 0.9
	body.mesh = cyl
	body.material_override = Weapons.flat_material(Weapons.COLORS.dart, 1.0, 0.6)
	body.rotation_degrees.x = 90.0
	add_child(body)
	var tip := MeshInstance3D.new()
	var cup := SphereMesh.new()
	cup.radius = 0.17
	cup.height = 0.2
	tip.mesh = cup
	tip.material_override = Weapons.flat_material(Color(0.95, 0.15, 0.15))
	tip.position = Vector3(0, 0, -0.5)
	add_child(tip)


func _face() -> void:
	look_at(global_position + _dir, _up)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > life:
		_pop()
		return
	var space := get_world_3d().direct_space_state
	if homing and is_instance_valid(homing):
		var to := homing.global_position + homing.global_basis.y * 0.5 - global_position
		to = (to - _up * to.dot(_up))
		if to.length() > 0.5:
			_dir = _dir.slerp(to.normalized(), clampf(turn_rate * delta, 0.0, 1.0)).normalized()
	var step := _dir * speed * delta
	var exclude: Array[RID] = []
	for c in Weapons.cars(get_tree()):
		exclude.append((c as CollisionObject3D).get_rid())
	# Walls and props end the flight.
	var q := PhysicsRayQueryParameters3D.create(global_position, global_position + step)
	q.exclude = exclude
	var wall := space.intersect_ray(q)
	if not wall.is_empty() and absf((wall.normal as Vector3).dot(_up)) < 0.6:
		# Bounce off it, flat along the road.
		_bounced += 1
		if _bounced > bounces:
			_pop()
			return
		var n: Vector3 = wall.normal
		n = (n - _up * n.dot(_up)).normalized()
		_dir = _dir.bounce(n)
		_dir = (_dir - _up * _dir.dot(_up)).normalized()
		global_position = (wall.position as Vector3) + n * 0.4
		Weapons.play_at(get_parent(), global_position, "bumper", -14.0)
		_face()
		return
	global_position += step
	# Hug the road: follow its height and tilt over hills.
	var down := PhysicsRayQueryParameters3D.create(global_position + _up * 2.0, global_position - _up * 4.0)
	down.exclude = exclude
	var floor_hit := space.intersect_ray(down)
	if not floor_hit.is_empty():
		var n: Vector3 = (floor_hit.normal as Vector3).normalized()
		# Only real floors (a rock's flank isn't one); lerp, not slerp, so a
		# near-perpendicular normal can't upset the rotation.
		if n.dot(_up) > 0.5:
			_up = _up.lerp(n, 0.3).normalized()
		_dir = (_dir - _up * _dir.dot(_up)).normalized()
		global_position = (floor_hit.position as Vector3) + _up * 0.7
	_face()
	# A gum drop in the way stops it.
	if blockable and (GumDrop.block(get_tree(), global_position, 0.6, _owner_car)
			or OrbitItems.block(get_tree(), global_position, 0.6, _owner_car)):   # (Nov 18: a guarding ring)
		_pop()
		return
	# Hit a car?
	for c in Weapons.cars(get_tree()):
		var car := c as RCCar
		if car == _owner_car and _age < 0.4:
			continue
		if (car.global_position + car.global_basis.y * 0.5).distance_to(global_position) < hit_radius:
			if _strike(car) and is_instance_valid(_owner_car):
				_owner_car.scored_hit.emit()
			_pop()
			return


## What a hit does (subclasses: freeze, coffee). True if it landed.
func _strike(car: RCCar) -> bool:
	return car.take_hit(-1.0, true, false, _owner_car if is_instance_valid(_owner_car) else null)


func _pop() -> void:
	queue_free()
