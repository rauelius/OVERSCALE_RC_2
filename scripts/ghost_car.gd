class_name GhostCar
extends Node3D
## A see-through car that replays your best lap so you can race yourself.
## The RaceManager records your laps and hands the best one to this node.

## Samples per second in recorded laps (must match RaceManager).
const RATE := 30.0
## Each sample is position (3 numbers) + rotation (4 numbers).
const STRIDE := 7

var _frames := PackedFloat32Array()
var _playing := false


## Builds the ghost's look by copying the car's visible body.
func setup_from(car: Node3D) -> void:
	for child in get_children():
		child.queue_free()
	var body := car.get_node("Body").duplicate() as Node3D
	body.transform = Transform3D.IDENTITY
	add_child(body)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.45, 0.8, 1.0, 0.35)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for mi in body.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_override = mat
		# (RC 2, Q30) A copy of a muddy car must not carry its mud or glow layer.
		(mi as MeshInstance3D).material_overlay = null
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false


## Start replaying a recorded lap from the beginning.
func start(frames: PackedFloat32Array) -> void:
	_frames = frames
	_playing = frames.size() >= STRIDE * 2
	visible = _playing


func stop() -> void:
	_playing = false
	visible = false


## Move the ghost to where it was this many seconds into its lap.
func set_time(seconds: float) -> void:
	if not _playing:
		return
	var count := _frames.size() / STRIDE
	var f := seconds * RATE
	var i := int(f)
	if i + 1 >= count:
		visible = false
		return
	visible = true
	var t := f - i
	var a := _sample(i)
	var b := _sample(i + 1)
	var pa: Vector3 = a[0]
	var pb: Vector3 = b[0]
	var qa: Quaternion = a[1]
	var qb: Quaternion = b[1]
	global_transform = Transform3D(Basis(qa.slerp(qb, t)), pa.lerp(pb, t))


func _sample(i: int) -> Array:
	var k := i * STRIDE
	var pos := Vector3(_frames[k], _frames[k + 1], _frames[k + 2])
	var rot := Quaternion(_frames[k + 3], _frames[k + 4], _frames[k + 5], _frames[k + 6]).normalized()
	return [pos, rot]
