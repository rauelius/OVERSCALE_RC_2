class_name RoadPost
extends Node3D
## Marks something fixed in the middle of the road (a parked trailer, a
## pillar) so the AI picks a side and goes round it. Nothing visible: the
## obstacle itself is built separately.

@export var half_width := 2.0
@export var margin := 2.6
## Which side of the road (relative to the post, + = the road's right) the
## AI must pass on; 0 lets each driver pick by its lane.
@export var side := 0.0


func _ready() -> void:
	add_to_group("timed_hazards")


func danger_at(_p: Vector3, _ahead: float) -> bool:
	return false


func pass_offset(wide: bool) -> float:
	return half_width + margin + (1.2 if wide else 0.0)


func pass_side() -> float:
	return side
