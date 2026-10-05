class_name Conveyor
extends Area3D
## A running conveyor belt (the silver factory): whatever sits on it is
## carried along `direction` (world, flattened) at `belt_speed`. Forward
## belts speed you up, cross belts carry you sideways, a reversed belt
## drags. Always the same speed and direction - no surprises.

@export var size := Vector3(6, 2, 30)
@export var direction := Vector3(0, 0, -1)
@export var belt_speed := 8.0

var _cars: Array = []


func _ready() -> void:
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	cs.position.y = size.y * 0.5 - 0.5
	add_child(cs)
	body_entered.connect(func(b: Node) -> void:
		if b is RCCar and not _cars.has(b):
			_cars.append(b))
	body_exited.connect(func(b: Node) -> void:
		_cars.erase(b))


func _physics_process(delta: float) -> void:
	var dir := Vector3(direction.x, 0, direction.z).normalized()
	for c in _cars:
		var car := c as RCCar
		if not is_instance_valid(car) or not car.is_on_floor():
			continue
		car.global_position += dir * belt_speed * delta
