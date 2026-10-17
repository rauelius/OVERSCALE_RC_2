class_name CinematicShot
extends Resource
## Save as .tres to reuse and tune a shot in the Inspector. Distances are metres.

enum Motion { STATIC, TRANSLATE, ORBIT, PATH }
enum Easing { LINEAR, SMOOTH, SINE }
enum Focus { OFF, MANUAL, AUTO, RACK }

@export var label: String = "Custom shot"
@export var motion: Motion = Motion.STATIC
@export_range(0.01, 120.0) var duration: float = 4.0
@export var easing: Easing = Easing.SMOOTH
@export var follow_target: bool = false
## Uses target's starting yaw as the coordinate frame; ignores target pitch/roll/scale.
@export var relative_to_target: bool = true
## Target-local aim point. Use a Marker3D target for precise composition.
@export var aim_offset: Vector3 = Vector3(0, 1, 0)
@export var start_offset: Vector3 = Vector3(0, 2, 8)
@export var end_offset: Vector3 = Vector3(0, 2, 4)
@export_range(1.0, 150.0) var start_fov: float = 55.0
@export_range(1.0, 150.0) var end_fov: float = 55.0
@export var lock_subject: bool = true
## Pan/tilt rotate from the initial aim when lock_subject is false.
@export var pan_degrees: float = 0.0
@export var tilt_degrees: float = 0.0
@export var start_roll_degrees: float = 0.0
@export var end_roll_degrees: float = 0.0
@export var arc_degrees: float = 90.0
## Camera path is a Path3D resolved relative to the rig; its transform is world-space.
@export var path: NodePath
@export_range(0.0, 1.0) var path_start: float = 0.0
@export_range(0.0, 1.0) var path_end: float = 1.0
## Preserves apparent size at the aim plane by coupling distance and perspective FOV.
@export var dolly_zoom: bool = false
@export_range(0.0, 0.5) var handheld_position: float = 0.0
@export_range(0.0, 5.0) var handheld_degrees: float = 0.0

@export_group("Composition")
## Viewport coordinates: (0,0) top-left, (1,1) bottom-right of the visible frame.
@export var screen_position: Vector2 = Vector2(0.5, 0.5)
## Replaces camera distance to fit these dimensions around the aim point.
@export var frame_subject: bool = false
@export_range(0.01, 1000.0) var subject_height: float = 1.8
@export_range(0.01, 1000.0) var subject_width: float = 0.8
@export_range(0.05, 0.95) var frame_fill: float = 0.75
## Frame the rig's framing_targets as a group, plus target.
@export var frame_group: bool = false
@export_range(0.01, 50.0) var group_subject_radius: float = 0.8
@export var manual_rotation: bool = false
@export var start_rotation_degrees: Vector3 = Vector3.ZERO
@export var end_rotation_degrees: Vector3 = Vector3.ZERO

@export_group("Lens and focus")
## When enabled, focal length sets vertical FOV from sensor_height_mm.
@export var use_focal_length: bool = false
@export_range(1.0, 400.0) var start_focal_length_mm: float = 35.0
@export_range(1.0, 400.0) var end_focal_length_mm: float = 35.0
@export_range(1.0, 100.0) var sensor_height_mm: float = 24.0
@export var focus_mode: Focus = Focus.OFF
@export_range(0.01, 1000.0) var focus_start_distance: float = 5.0
@export_range(0.01, 1000.0) var focus_end_distance: float = 10.0
## Optional rack-focus markers, resolved relative to the rig. Sampled live.
@export var focus_start_target: NodePath
@export var focus_end_target: NodePath
@export_range(0.0, 1.0) var focus_blur_amount: float = 0.15
## Width in metres of the sharp band centered on focus distance.
@export_range(0.0, 50.0) var focus_range: float = 1.5
@export_range(0.01, 100.0) var focus_transition: float = 2.0
@export_range(0.01, 16.0) var exposure_multiplier: float = 1.0
@export_range(0.001, 10.0) var near_clip: float = 0.05
@export_range(1.0, 10000.0) var far_clip: float = 2000.0

@export_group("Independent timing curves")
## Optional curves map normalized time to normalized channel progress.
## Values are clamped to 0..1. Unassigned channels use the shot easing.
@export var motion_curve: Curve
@export var lens_curve: Curve
@export var pan_curve: Curve
@export var tilt_curve: Curve
@export var roll_curve: Curve
@export var focus_curve: Curve
