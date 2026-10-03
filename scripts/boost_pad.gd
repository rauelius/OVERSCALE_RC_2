@tool
class_name BoostPad
extends Area3D
## A glowing strip on the road. Drive over it for a burst of boost speed
## (no meter needed). Rotate it so its arrows (-Z) point the way to go.

@export var size := Vector2(6.0, 8.0):
	set(v):
		size = v
		_rebuild()

const SHADER := preload("res://shaders/boost_pad.gdshader")


func _ready() -> void:
	_rebuild()
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for child in get_children():
		if child.has_meta("generated"):
			remove_child(child)
			child.queue_free()
	var shape := BoxShape3D.new()
	shape.size = Vector3(size.x, 2.5, size.y)
	var cs := CollisionShape3D.new()
	cs.set_meta("generated", true)
	cs.shape = shape
	cs.position = Vector3(0, 1.0, 0)
	add_child(cs)
	var quad := QuadMesh.new()
	quad.size = size
	quad.orientation = PlaneMesh.FACE_Y
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	var mi := MeshInstance3D.new()
	mi.set_meta("generated", true)
	mi.mesh = quad
	mi.material_override = mat
	mi.position = Vector3(0, 0.08, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)


func _on_body_entered(body: Node3D) -> void:
	if body is RCCar:
		body.apply_boost_pad()
