class_name CinematicDirector
extends Node
## Shot-list sequencing with per-cue subjects, cuts, blends, holds and tags.

signal cue_started(index: int, tag: StringName)
signal waiting_for_advance(index: int, tag: StringName)
signal finished

@export var rig: CinematicRig
@export var cues: Array[CinematicCue] = []
@export var loop: bool = false
@export var restore_on_finish: bool = true
var current_index: int = -1
var running: bool = false
var _original_target: Node3D
var _original_aim: Node3D
var _original_focus: Node3D

func play() -> bool:
	if not is_instance_valid(rig) or cues.is_empty(): return false
	# Validate the complete shot list before changing any camera state.
	for cue in cues:
		if cue == null or not rig._valid_shot(cue.shot): return false
		if not cue.target_path.is_empty() and not get_node_or_null(cue.target_path) is Node3D: return false
		if cue.target_path.is_empty() and not is_instance_valid(rig.target): return false
		for path in [cue.aim_path, cue.focus_path]:
			if not path.is_empty() and not get_node_or_null(path) is Node3D: return false
	if not running:
		_original_target = rig.target
		_original_aim = rig.aim_target
		_original_focus = rig.focus_target
	if not rig.shot_finished.is_connected(_on_shot_finished): rig.shot_finished.connect(_on_shot_finished)
	rig.loop_shot = false
	running = true
	return _start_cue(0)

## Advance can also skip a currently playing shot. Held cues wait indefinitely.
func advance() -> void:
	if not running: return
	var next := current_index + 1
	if next >= cues.size():
		if loop: next = 0
		else:
			stop(restore_on_finish)
			finished.emit()
			return
	_start_cue(next)

func stop(restore_camera: bool = true) -> void:
	if not running: return
	running = false
	if is_instance_valid(rig):
		if rig.shot_finished.is_connected(_on_shot_finished): rig.shot_finished.disconnect(_on_shot_finished)
		rig.stop(restore_camera)
		rig.target = _original_target
		rig.aim_target = _original_aim
		rig.focus_target = _original_focus
	current_index = -1

func _start_cue(index: int) -> bool:
	current_index = index
	var cue := cues[index]
	rig.target = _original_target if cue.target_path.is_empty() else get_node_or_null(cue.target_path) as Node3D
	rig.aim_target = _original_aim if cue.aim_path.is_empty() else get_node_or_null(cue.aim_path) as Node3D
	rig.focus_target = _original_focus if cue.focus_path.is_empty() else get_node_or_null(cue.focus_path) as Node3D
	if not rig.play(cue.shot, cue.blend_seconds):
		stop()
		return false
	cue_started.emit(index, cue.tag)
	return true

func _on_shot_finished(_shot: CinematicShot) -> void:
	if not running: return
	var cue := cues[current_index]
	if cue.hold_until_advance: waiting_for_advance.emit(current_index, cue.tag)
	else: advance()
