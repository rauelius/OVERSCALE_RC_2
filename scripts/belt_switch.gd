class_name BeltSwitch
extends Node
## The silver factory's conveyor floor: two belts side by side, one running
## with you (green, fast), one against you (red, slow). Every so often,
## without much warning, they swap - direction, speed and colour - so you
## have to read the colour, not remember the side. A klaxon and a blink
## give you a second's notice.

const GREEN := Color(0.25, 0.95, 0.35)
const RED := Color(0.95, 0.2, 0.15)

## [Conveyor, belt mesh] for each belt; the first starts as the fast one.
@export var belts: Array[NodePath] = []
@export var meshes: Array[NodePath] = []
## The way the road runs (the fast belt goes this way).
@export var forward := Vector3(0, 0, -1)
@export var fast := 9.0
@export var slow := 5.0
@export var every := Vector2(8.0, 16.0)     ## seconds between swaps
@export var warning := 1.4

var _fast_index := 0
var _wait := 10.0
var _warn_left := 0.0
var _klaxon: AudioStreamPlayer3D


func _ready() -> void:
	_wait = randf_range(every.x, every.y)
	_klaxon = AudioStreamPlayer3D.new()
	_klaxon.bus = "SFX"
	_klaxon.unit_size = 30.0
	_klaxon.volume_db = -4.0
	if ResourceLoader.exists("res://assets/sfx/alarm_loop.wav"):
		_klaxon.stream = load("res://assets/sfx/alarm_loop.wav")
	add_child(_klaxon)
	_apply()


func _process(delta: float) -> void:
	var rm := get_tree().get_first_node_in_group("race_manager")
	if rm and int(rm.get("state")) in [0, 3]:
		return   # not during the countdown (or the intro)
	if _warn_left > 0.0:
		_warn_left -= delta
		var on := fposmod(_warn_left * 6.0, 1.0) < 0.5
		for i in meshes.size():
			var m := _mesh(i)
			if m:
				m.visible = on
		if _warn_left <= 0.0:
			_klaxon.stop()
			_fast_index = 1 - _fast_index
			_apply()
		return
	_wait -= delta
	if _wait <= 0.0:
		_wait = randf_range(every.x, every.y)
		_warn_left = warning
		if _klaxon.stream:
			var b := get_node_or_null(belts[0]) as Node3D
			if b:
				_klaxon.global_position = b.global_position + Vector3.UP * 6.0
			_klaxon.play()


func _mesh(i: int) -> MeshInstance3D:
	return get_node_or_null(meshes[i]) as MeshInstance3D if i < meshes.size() else null


func _apply() -> void:
	var fwd := Vector3(forward.x, 0, forward.z).normalized()
	for i in belts.size():
		var is_fast := i == _fast_index
		var dir := fwd if is_fast else -fwd
		var spd := fast if is_fast else slow
		var cv := get_node_or_null(belts[i])
		if cv:
			cv.set("direction", dir)
			cv.set("belt_speed", spd)
		var m := _mesh(i)
		if m:
			m.visible = true
			var mat := m.material_override as ShaderMaterial
			if mat:
				mat.set_shader_parameter("dir", dir)
				mat.set_shader_parameter("speed", spd)
				mat.set_shader_parameter("tint", GREEN if is_fast else RED)
