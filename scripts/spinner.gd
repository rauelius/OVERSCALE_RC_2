extends Node3D
## Spins this node around one of its own axes. Used for the patio fan and
## other moving landmarks.

@export var axis := Vector3.FORWARD
## Turns per second.
@export var speed := 0.5


func _process(delta: float) -> void:
	rotate_object_local(axis.normalized(), TAU * speed * delta)
