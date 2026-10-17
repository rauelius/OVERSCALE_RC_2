class_name CinematicCue
extends Resource
## One editable shot-list entry. NodePaths resolve relative to CinematicDirector.

@export var shot: CinematicShot
@export var target_path: NodePath
@export var aim_path: NodePath
@export var focus_path: NodePath
@export_range(0.0, 10.0) var blend_seconds: float = 0.5
@export var hold_until_advance: bool = false
@export var tag: StringName
