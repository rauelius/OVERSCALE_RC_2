class_name ArticulatedMotionController
extends Node
## Optional playback/events helper. It does not own character physics or damage.

signal motion_event(event_name: StringName, clip_name: StringName)
signal motion_finished(clip_name: StringName)

@export var skeleton: Skeleton3D
@export var profile: ArticulatedMotionBoneMap
@export var mechanical: bool = false
@export var in_place: bool = true
@export var mirrored: bool = false
## A subset is faster to bake for custom rigs. Empty builds all actions.
@export var selected_clips: PackedStringArray = PackedStringArray()
## Optional library already baked for this exact rest rig and node path.
@export var prebaked_library: AnimationLibrary
@export var autoplay: String = ""
var player: AnimationPlayer
var report: Dictionary = {}
var _clip: String = ""
var _previous_time: float = 0.0
var _root_pending := Vector3.ZERO
var _event_pending: bool = false
var _mechanical_active: bool = false
var _mirrored_active: bool = false
var _custom_speed: float = 1.0
var _generation: int = 0
var _suppress_events: bool = false

func _ready() -> void:
	if skeleton != null and initialize() and not autoplay.is_empty(): play(autoplay)

func initialize() -> bool:
	if not is_instance_valid(skeleton): return false
	_generation += 1
	if player != null: player.stop(true); player.queue_free(); player = null
	var root := get_parent()
	var result: Dictionary
	if prebaked_library != null:
		result = {"library":prebaked_library,"report":ArticulatedMotionRetargeter.resolve(skeleton,profile)}
	else:
		result = ArticulatedMotionRetargeter.build_library(skeleton, root.get_path_to(skeleton), profile, mechanical, in_place, mirrored, selected_clips)
	report = result.report
	if result.library == null:
		push_warning("Motion map is incomplete: " + str(report))
		return false
	player = AnimationPlayer.new()
	player.name = "ArticulatedMotionPlayer"
	root.add_child(player)
	player.add_animation_library("motion", result.library)
	player.animation_finished.connect(_finished)
	_mechanical_active = mechanical
	_mirrored_active = mirrored
	_clip = ""
	_root_pending = Vector3.ZERO
	return true

func play(clip_name: String, blend_seconds: float = 0.15, speed: float = 1.0) -> bool:
	if player == null or not player.has_animation("motion/" + clip_name): return false
	_generation += 1
	_clip = clip_name
	_previous_time = 0
	_event_pending = true
	_root_pending = Vector3.ZERO
	_custom_speed = maxf(speed,0)
	player.play("motion/"+clip_name, maxf(blend_seconds,0), _custom_speed)
	player.advance(0)
	return true

func pause() -> void:
	if player != null:
		_previous_time = player.current_animation_position
		player.pause()

func resume() -> void:
	if player != null and not _clip.is_empty(): player.play("motion/"+_clip,-1,_custom_speed)

func stop() -> void:
	_generation += 1
	if player != null: player.stop()
	_clip = ""
	_root_pending = Vector3.ZERO

func seek(seconds: float) -> void:
	if player == null or _clip.is_empty(): return
	_generation += 1
	var was_playing := player.is_playing()
	var animation := player.get_animation("motion/"+_clip)
	var position := clampf(seconds,0,animation.length)
	_suppress_events = true
	# Cancel entrance blending so a paused scrub displays the requested pose exactly.
	player.stop(true)
	player.play("motion/"+_clip,0,_custom_speed)
	player.seek(position,true)
	player.advance(0)
	if not was_playing: player.pause()
	_suppress_events = false
	_previous_time = position
	_event_pending = false
	_root_pending = Vector3.ZERO

func get_playback_position() -> float:
	return player.current_animation_position if player != null and player.is_playing() else _previous_time

## Extracted net horizontal travel, in skeleton-local metres. Read once per tick.
## Use with in_place=true; your movement controller decides collision and orientation.
func consume_root_motion() -> Vector3:
	var movement := _root_pending
	_root_pending = Vector3.ZERO
	return movement

func _process(_delta: float) -> void:
	if player == null or _clip.is_empty() or not player.is_playing(): return
	var generation := _generation
	var now := player.current_animation_position
	var c := ArticulatedMotionData.clip(_clip)
	var duration: float = c.duration
	if now < _previous_time:
		_accumulate(_previous_time,duration,c)
		if generation != _generation: return
		_accumulate(0,now,c,true)
	else: _accumulate(_previous_time,now,c,_event_pending)
	if generation != _generation: return
	_previous_time = now
	_event_pending = false

func _accumulate(from: float, to: float, c: Dictionary, include_start: bool = false) -> void:
	var generation := _generation
	var first := ArticulatedMotionData.vec(c.keys[0].root)
	var last := ArticulatedMotionData.vec(c.keys[-1].root)
	var movement := (last-first) * ((to-from)/maxf(float(c.duration),0.01))
	if _mirrored_active: movement.x = -movement.x
	movement.y = 0
	var yaw := profile.forward_yaw_degrees if profile != null else 0.0
	_root_pending += Basis(Vector3.UP,deg_to_rad(yaw)) * movement * float(report.get("scale",1))
	for marker in c.events:
		var time := float(marker.t) * float(c.duration)
		if (time > from or include_start and is_equal_approx(time,from)) and time <= to:
			var marker_name := str(marker.name)
			if _mirrored_active: marker_name = marker_name.replace("left","TEMP").replace("right","left").replace("TEMP","right")
			motion_event.emit(StringName(marker_name),StringName(_clip))
			if generation != _generation: return

func _finished(animation: StringName) -> void:
	if _suppress_events: return
	if _clip.is_empty() or str(animation) != "motion/"+_clip: return
	var generation := _generation
	var c := ArticulatedMotionData.clip(_clip)
	_accumulate(_previous_time,float(c.duration),c,_event_pending)
	if generation != _generation: return
	_previous_time = float(c.duration)
	motion_finished.emit(StringName(_clip))
