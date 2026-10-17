class_name CinematicRig
extends Node3D
## Owns a Camera3D. Add as a world node, assign target, call play_preset().
## No input bindings, autoloads, editor plugin or player-controller dependencies.

signal shot_started(shot: CinematicShot)
signal shot_finished(shot: CinematicShot)
signal sequence_finished
signal shot_looped

@export var target: Node3D
@export var camera: Camera3D
@export var autoplay: CinematicShot
@export var aim_target: Node3D
@export var focus_target: Node3D
@export var framing_targets: Array[Node3D] = []
@export_range(0.0, 8.0) var playback_speed: float = 1.0
@export var loop_shot: bool = false
## 0 uses the full viewport; e.g. 2.39 adds a scope mask.
@export_range(0.0, 4.0) var frame_aspect: float = 0.0
@export var show_thirds: bool = false
@export var show_safe_frame: bool = false
@export_range(0.0, 30.0) var follow_response: float = 10.0
@export var collision_enabled: bool = false
@export_flags_3d_physics var collision_mask: int = 1
@export_range(0.01, 1.0) var collision_radius: float = 0.2
## Target collision objects and their descendants are excluded automatically.
var collision_exclusions: Array[RID] = []

var _shot: CinematicShot
var _time: float = 0.0
var _clock: float = 0.0
var _anchor: Vector3
var _frame: Basis = Basis.IDENTITY
var _start_aim: Vector3
var _initial_position: Vector3
var _finished: bool = false
var _paused: bool = false
var _blend_time: float = 0.0
var _blend_duration: float = 0.0
var _blend_from: Transform3D
var _blend_fov: float
var _previous_camera: Camera3D
var _queue: Array[CinematicShot] = []
var _sequence_active: bool = false
var _sequence_blend: float = 0.5
var _trauma: float = 0.0
var _noise := FastNoiseLite.new()
var _sphere := SphereShape3D.new()
var _attributes := CameraAttributesPractical.new()
var _overlay: CinematicOverlay
var _overlay_layer: CanvasLayer
var _blend_focus: float = 5.0
var _last_focus: float = 5.0

func _ready() -> void:
	# Inherited transforms (including player scale/rotation) must not distort the camera.
	top_level = true
	if camera == null:
		camera = Camera3D.new()
		camera.name = "Camera3D"
		add_child(camera)
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.keep_aspect = Camera3D.KEEP_HEIGHT
	_noise.seed = 8037
	_noise.frequency = 1.0
	camera.attributes = _attributes
	_overlay_layer = CanvasLayer.new()
	_overlay_layer.layer = 90
	add_child(_overlay_layer)
	_overlay = CinematicOverlay.new()
	_overlay_layer.add_child(_overlay)
	_overlay_layer.hide()
	if autoplay != null: play(autoplay)

func play_preset(preset: String, blend_seconds: float = 0.5) -> bool:
	return play(CinematicPresets.make(preset), blend_seconds)

func play(shot: CinematicShot, blend_seconds: float = 0.5) -> bool:
	if not is_node_ready() or not is_instance_valid(target) or not _valid_shot(shot): return false
	_queue.clear()
	_sequence_active = false
	return _begin(shot, blend_seconds)

## Plays each shot once, then holds the final shot. Returns false for invalid input.
func play_sequence(shots: Array[CinematicShot], blend_seconds: float = 0.5) -> bool:
	if not is_node_ready() or shots.is_empty() or not is_instance_valid(target): return false
	for s in shots:
		if not _valid_shot(s): return false
	_queue = shots.duplicate()
	loop_shot = false
	_sequence_blend = maxf(blend_seconds, 0)
	_sequence_active = true
	return _begin(_queue.pop_front(), _sequence_blend)

func pause(value: bool = true) -> void:
	_paused = value

func get_playback_position() -> float:
	return _time

## Silent seek: samples the current shot and disables its entrance blend.
func seek(seconds: float) -> void:
	if _shot == null: return
	_time = clampf(seconds, 0, maxf(_shot.duration, 0.01))
	_finished = _time >= maxf(_shot.duration, 0.01)
	_blend_duration = 0.0
	_render(_time / maxf(_shot.duration, 0.01))

## Releases the camera and restores the camera active before this rig took over.
func stop(restore_camera: bool = true) -> void:
	_shot = null
	_queue.clear()
	_sequence_active = false
	if is_instance_valid(_overlay_layer): _overlay_layer.hide()
	if restore_camera:
		if is_instance_valid(_previous_camera): _previous_camera.make_current()
		elif is_instance_valid(camera): camera.clear_current(false)
	_previous_camera = null

func shake(strength: float = 0.5) -> void:
	_trauma = clampf(_trauma + strength, 0, 1)

func _valid_shot(s: CinematicShot) -> bool:
	if s == null: return false
	if s.motion == CinematicShot.Motion.PATH:
		var rail := get_node_or_null(s.path) as Path3D
		if rail == null or rail.curve == null or rail.curve.get_baked_length() <= 0:
			push_warning("Rail shot requires a Path3D with a nonempty Curve3D.")
			return false
	return true

func _begin(s: CinematicShot, blend_seconds: float) -> bool:
	if not is_node_ready() or not is_instance_valid(target) or not _valid_shot(s): return false
	var active := get_viewport().get_camera_3d()
	if active != camera:
		_previous_camera = active
	_blend_from = active.global_transform if is_instance_valid(active) else camera.global_transform
	_blend_fov = active.fov if is_instance_valid(active) else camera.fov
	_blend_focus = _last_focus
	_blend_duration = maxf(blend_seconds, 0) if is_instance_valid(active) else 0.0
	_blend_time = 0.0
	_shot = s.duplicate() as CinematicShot
	_time = 0.0
	_finished = false
	_paused = false
	_anchor = target.global_position
	_frame = _target_frame()
	_start_aim = _anchor + _frame * _shot.aim_offset
	_initial_position = _anchor + _frame * _shot.start_offset
	if _shot.motion == CinematicShot.Motion.PATH: _initial_position = _path_position(0.0)
	camera.make_current()
	_overlay_layer.show()
	_render(0.0)
	shot_started.emit(_shot)
	return true

func _target_frame() -> Basis:
	if not _shot.relative_to_target: return Basis.IDENTITY
	var forward := -target.global_basis.z
	forward.y = 0
	if forward.length_squared() < 0.00001: return Basis.IDENTITY
	return Basis.looking_at(forward.normalized(), Vector3.UP)

func _process(delta: float) -> void:
	if _shot == null or _paused: return
	if not is_instance_valid(target): stop(); return
	delta *= maxf(playback_speed, 0)
	_clock += delta
	var duration := maxf(_shot.duration, 0.01)
	_time = _time + delta
	if loop_shot and _time >= duration:
		_time = fmod(_time, duration)
		var looping := _shot
		shot_looped.emit()
		if _shot != looping: return
	else: _time = minf(_time, duration)
	_blend_time += delta
	if _shot.follow_target:
		var weight := 1.0 if follow_response <= 0 else 1.0 - exp(-follow_response * delta)
		_anchor = _anchor.lerp(target.global_position, weight)
		_frame = _frame.slerp(_target_frame(), weight).orthonormalized()
	_render(_time / maxf(_shot.duration, 0.01))
	_trauma = maxf(0, _trauma - delta * 1.5)
	if not loop_shot and _time >= duration and not _finished:
		_finished = true
		var completed := _shot
		shot_finished.emit(completed)
		# A signal handler may start or stop a shot. Never overwrite that decision.
		if _shot != completed: return
		if not _queue.is_empty():
			_begin(_queue.pop_front(), _sequence_blend)
		elif _sequence_active:
			_sequence_active = false
			sequence_finished.emit()

func _ease(t: float) -> float:
	t = clampf(t, 0, 1)
	match _shot.easing:
		CinematicShot.Easing.SMOOTH: return t * t * (3.0 - 2.0 * t)
		CinematicShot.Easing.SINE: return (1.0 - cos(PI * t)) * 0.5
	return t

func _channel(curve: Curve, progress: float) -> float:
	return clampf(curve.sample(clampf(progress, 0, 1)), 0, 1) if curve != null else _ease(progress)

func _frame_fraction() -> Vector2:
	var size := get_viewport().get_visible_rect().size
	var aspect := size.x / maxf(size.y, 1)
	if frame_aspect <= 0: return Vector2.ONE
	return Vector2(frame_aspect / aspect, 1) if aspect > frame_aspect else Vector2(1, aspect / frame_aspect)

func _group_bounds() -> AABB:
	var points: Array[Node3D] = [target]
	points.append_array(framing_targets)
	var radius := Vector3.ONE * maxf(_shot.group_subject_radius, 0.01)
	var bounds := AABB(target.global_position - radius, radius * 2)
	for point in points:
		if is_instance_valid(point): bounds = bounds.merge(AABB(point.global_position - radius, radius * 2))
	return bounds

func _path_position(t: float) -> Vector3:
	var rail := get_node_or_null(_shot.path) as Path3D
	if rail == null or rail.curve == null: return camera.global_position
	var fraction := lerpf(_shot.path_start, _shot.path_end, t)
	return rail.to_global(rail.curve.sample_baked(fraction * rail.curve.get_baked_length(), true))

## Deterministic unshaken shot pose, useful for scrubbing, tools and tests.
func sample_pose(progress: float) -> Dictionary:
	if _shot == null: return {}
	var t := _channel(_shot.motion_curve, progress)
	var lens_t := _channel(_shot.lens_curve, progress)
	var aim := _anchor + _frame * _shot.aim_offset
	if is_instance_valid(aim_target): aim = aim_target.global_position
	var group := AABB()
	if _shot.frame_group:
		group = _group_bounds()
		aim = group.get_center()
	var offset := _shot.start_offset
	match _shot.motion:
		CinematicShot.Motion.TRANSLATE: offset = offset.lerp(_shot.end_offset, t)
		CinematicShot.Motion.ORBIT:
			offset = _shot.aim_offset + (offset - _shot.aim_offset).rotated(Vector3.UP, deg_to_rad(_shot.arc_degrees) * t)
	var pos := _anchor + _frame * offset
	if _shot.motion == CinematicShot.Motion.PATH: pos = _path_position(t)
	var fov := lerpf(_shot.start_fov, _shot.end_fov, lens_t)
	if _shot.use_focal_length:
		var focal := maxf(lerpf(_shot.start_focal_length_mm, _shot.end_focal_length_mm, lens_t), 1)
		fov = rad_to_deg(2.0 * atan(maxf(_shot.sensor_height_mm, 1) / (2.0 * focal)))
	fov = clampf(fov, 1, 150)
	var size := get_viewport().get_visible_rect().size
	var aspect := size.x / maxf(size.y, 1)
	var fraction := _frame_fraction()
	var tangent_y := tan(deg_to_rad(fov) * 0.5)
	var tangent_x := tangent_y * aspect
	if _shot.frame_subject or _shot.frame_group:
		var screen := _shot.screen_position.clamp(Vector2(0.05, 0.05), Vector2(0.95, 0.95))
		var available := Vector2(minf(screen.x, 1.0 - screen.x), minf(screen.y, 1.0 - screen.y)) * 2
		var ty := maxf(tangent_y * fraction.y * available.y, 0.001)
		var tx := maxf(tangent_x * fraction.x * available.x, 0.001)
		var fill := clampf(_shot.frame_fill, 0.05, 0.95)
		var distance := maxf(_shot.subject_height / (2 * ty), _shot.subject_width / (2 * tx)) / fill
		if _shot.frame_group:
			distance = (group.size.length() * 0.5) / sin(atan(minf(tx, ty))) / fill
		var away := pos - aim
		if away.length_squared() < 0.000001: away = _frame * Vector3.BACK
		pos = aim + away.normalized() * distance
	var direction := aim - pos if _shot.lock_subject else _start_aim - _initial_position
	if direction.length_squared() < 0.000001: direction = Vector3.FORWARD
	var up := Vector3.UP
	if absf(direction.normalized().dot(up)) > 0.999: up = _frame * Vector3.FORWARD
	var orientation := Basis.looking_at(direction.normalized(), up)
	if _shot.manual_rotation:
		var start := Basis.from_euler(_shot.start_rotation_degrees * PI / 180)
		var end := Basis.from_euler(_shot.end_rotation_degrees * PI / 180)
		orientation = _frame * start.slerp(end, t)
	else:
		orientation = Basis(Vector3.UP, deg_to_rad(_shot.pan_degrees) * _channel(_shot.pan_curve, progress)) * orientation
		orientation = orientation * Basis(Vector3.RIGHT, deg_to_rad(_shot.tilt_degrees) * _channel(_shot.tilt_curve, progress))
	orientation = orientation * Basis(Vector3.BACK, deg_to_rad(lerpf(_shot.start_roll_degrees, _shot.end_roll_degrees, _channel(_shot.roll_curve, progress))))
	if _shot.dolly_zoom:
		var initial_distance := maxf(_initial_position.distance_to(_start_aim), 0.01)
		fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(_shot.start_fov) * 0.5) * initial_distance / maxf(pos.distance_to(aim), 0.01)))
		fov = clampf(fov, 1, 150)
	# Rotate the desired screen ray onto the original optical axis. This preserves
	# exact normalized composition for both portrait and landscape viewports.
	var ndc := Vector2((_shot.screen_position.x - 0.5) * 2, (0.5 - _shot.screen_position.y) * 2) * fraction
	var ray := Vector3(ndc.x * tan(deg_to_rad(fov) * 0.5) * aspect, ndc.y * tan(deg_to_rad(fov) * 0.5), -1).normalized()
	orientation = orientation * Basis(Quaternion(ray, Vector3.FORWARD))
	var transform := Transform3D(orientation, pos)
	var focus := _focus_distance(transform, aim, progress)
	return {"transform": transform, "fov": fov, "aim": aim, "focus_distance": focus}

func _focus_distance(transform: Transform3D, aim: Vector3, progress: float) -> float:
	var distance := _shot.focus_start_distance
	if _shot.focus_mode == CinematicShot.Focus.AUTO:
		var point := focus_target.global_position if is_instance_valid(focus_target) else aim
		distance = -(transform.affine_inverse() * point).z
	elif _shot.focus_mode == CinematicShot.Focus.RACK:
		var first := get_node_or_null(_shot.focus_start_target) as Node3D if not _shot.focus_start_target.is_empty() else null
		var last := get_node_or_null(_shot.focus_end_target) as Node3D if not _shot.focus_end_target.is_empty() else null
		var from := -(transform.affine_inverse() * first.global_position).z if is_instance_valid(first) else _shot.focus_start_distance
		var to := -(transform.affine_inverse() * last.global_position).z if is_instance_valid(last) else _shot.focus_end_distance
		distance = lerpf(from, to, _channel(_shot.focus_curve, progress))
	return maxf(distance, 0.01)

func _render(progress: float) -> void:
	var pose := sample_pose(progress)
	var xform: Transform3D = pose.transform
	var fov: float = pose.fov
	var focus: float = pose.focus_distance
	if _blend_duration > 0 and _blend_time < _blend_duration:
		var b := clampf(_blend_time / _blend_duration, 0, 1)
		b = b * b * (3.0 - 2.0 * b)
		xform = _blend_from.interpolate_with(xform, b)
		fov = lerpf(_blend_fov, fov, b)
		focus = lerpf(_blend_focus, focus, b)
	var amount := _trauma * _trauma
	var positional := _shot.handheld_position + amount * 0.15
	var angular := deg_to_rad(_shot.handheld_degrees + amount * 2.0)
	var noise := Vector3(_noise.get_noise_1d(_clock * 9), _noise.get_noise_1d(_clock * 9 + 50), _noise.get_noise_1d(_clock * 9 + 100))
	xform.origin += xform.basis * noise * positional
	xform.basis = xform.basis * Basis.from_euler(noise * angular)
	if collision_enabled: xform.origin = _avoid_obstacles(pose.aim, xform.origin)
	camera.global_transform = xform
	camera.fov = fov
	camera.near = maxf(_shot.near_clip, 0.001)
	camera.far = maxf(_shot.far_clip, camera.near + 0.01)
	_last_focus = focus
	_attributes.exposure_multiplier = maxf(_shot.exposure_multiplier, 0.01)
	var dof := _shot.focus_mode != CinematicShot.Focus.OFF and RenderingServer.get_current_rendering_method() != "gl_compatibility"
	_attributes.dof_blur_near_enabled = dof
	_attributes.dof_blur_far_enabled = dof
	_attributes.dof_blur_near_distance = maxf(focus - _shot.focus_range * 0.5, 0.01)
	_attributes.dof_blur_far_distance = focus + _shot.focus_range * 0.5
	_attributes.dof_blur_near_transition = maxf(_shot.focus_transition, 0.01)
	_attributes.dof_blur_far_transition = maxf(_shot.focus_transition, 0.01)
	_attributes.dof_blur_amount = clampf(_shot.focus_blur_amount, 0, 1)
	_overlay.aspect_ratio = frame_aspect
	_overlay.show_thirds = show_thirds
	_overlay.show_safe_frame = show_safe_frame

func _avoid_obstacles(aim: Vector3, desired: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	_sphere.radius = collision_radius
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _sphere
	query.transform = Transform3D(Basis.IDENTITY, aim)
	query.motion = desired - aim
	query.collision_mask = collision_mask
	query.exclude = collision_exclusions.duplicate()
	_exclude_target(target, query.exclude)
	var fractions := space.cast_motion(query)
	return aim.lerp(desired, fractions[0]) if fractions.size() > 0 else desired

func _exclude_target(node: Node, excluded: Array[RID]) -> void:
	if node is CollisionObject3D: excluded.append((node as CollisionObject3D).get_rid())
	for child in node.get_children(): _exclude_target(child, excluded)
