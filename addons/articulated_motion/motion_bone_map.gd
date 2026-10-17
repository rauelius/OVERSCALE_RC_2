class_name ArticulatedMotionBoneMap
extends Resource
## Explicit canonical role -> target Skeleton3D bone name. Empty entries use aliases.

@export var bone_names: Dictionary = {}
## Correct a model whose anatomical forward differs from skeleton-local -Z.
@export var forward_yaw_degrees: float = 0.0
## 0 estimates scale from mapped head/feet; positive values override that estimate.
@export_range(0.0, 20.0) var translation_scale: float = 0.0
## Optional per-role global orientation corrections, in degrees.
@export var rotation_offsets_degrees: Dictionary = {}
