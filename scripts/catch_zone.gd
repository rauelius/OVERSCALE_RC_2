class_name CatchZone
extends Area3D
## An invisible box that sends any car falling into it back to its last
## checkpoint (under cliff edges, into ravines, off a roof...).

@export var size := Vector3(10, 8, 10)


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	add_child(cs)
	body_entered.connect(func(b):
		if b is RCCar:
			(b as RCCar).respawn())
