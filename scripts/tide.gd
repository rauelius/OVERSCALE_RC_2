class_name Tide
extends Node3D
## The tide coming in over the race (Captain Kidd's): this node (the sea)
## rises to `levels[lap - 1]` (offsets from where it was built), easing
## over `ease_time` seconds whenever the leader starts a new lap.

@export var levels := PackedFloat32Array([0.0, 0.25, 0.45])
@export var ease_time := 12.0

var _base := 0.0


func _ready() -> void:
	_base = position.y


func _process(delta: float) -> void:
	var lap := clampi(Weapons.race_lap(get_tree()), 1, levels.size())
	var want := _base + levels[lap - 1]
	position.y = move_toward(position.y, want, delta * maxf(absf(levels[levels.size() - 1]), 0.1) / ease_time * 2.0)
