class_name DogWatch
extends Node3D
## The black dog of Dudleytown. It never moves toward the road, never
## chases anyone. It just turns its head to follow you as you pass.

@export var range := 90.0
var _head: Node3D
var _car: Node3D


func _ready() -> void:
	_head = get_node_or_null("Head") as Node3D


func _process(delta: float) -> void:
	if _head == null:
		return
	if _car == null or not is_instance_valid(_car):
		for c in Weapons.cars(get_tree()):
			if not (c as RCCar).bot:
				_car = c
	if _car == null:
		return
	var to := to_local(_car.global_position)
	to.y = 0.0
	if to.length() > range or to.length() < 0.5:
		return
	# Local -Z is where the dog's body faces; the head turns up to 70° off.
	var want := clampf(atan2(-to.x, -to.z), -1.2, 1.2)
	_head.rotation.y = lerp_angle(_head.rotation.y, want, minf(delta * 2.0, 1.0))
