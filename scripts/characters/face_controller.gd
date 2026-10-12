extends Node
## Controls the same expression/blink weights on skin, brows, teeth and tongue.
var facial_meshes: Array[MeshInstance3D] = []
var expression: String = "Neutral"
const SHARED_CONTROLS: Array[String] = ["Blink_Left", "Blink_Right", "Smile", "Frown", "Surprised", "Angry", "Mouth_Open", "Viseme_AH", "Viseme_OH", "Viseme_EE"]

func _ready() -> void:
	refresh_meshes()

func refresh_meshes() -> void:
	facial_meshes.clear()
	for node in get_parent().find_children("*", "MeshInstance3D", true, false):
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh.get_blend_shape_count() > 0:
			facial_meshes.append(mesh_node)

func set_expression(emotion: String, strength: float = 1.0) -> void:
	if facial_meshes.is_empty(): refresh_meshes()
	expression = emotion
	for node in facial_meshes:
		for index in range(node.mesh.get_blend_shape_count()):
			var name := str(node.mesh.get_blend_shape_name(index))
			if name.begins_with("Emotion_") or name in SHARED_CONTROLS:
				node.set_blend_shape_value(index, clampf(strength, 0.0, 1.0) if name == "Emotion_" + emotion else 0.0)

func set_control(control: String, strength: float) -> void:
	if facial_meshes.is_empty(): refresh_meshes()
	if control not in SHARED_CONTROLS:
		push_error("Unknown shared face control: " + control)
		return
	for node in facial_meshes:
		for index in range(node.mesh.get_blend_shape_count()):
			if str(node.mesh.get_blend_shape_name(index)) == control:
				node.set_blend_shape_value(index, clampf(strength, 0.0, 1.0))

func set_unit(unit: String, strength: float) -> void:
	if facial_meshes.is_empty(): refresh_meshes()
	var key := "Unit_" + unit.replace("-", "_")
	for node in facial_meshes:
		for index in range(node.mesh.get_blend_shape_count()):
			if str(node.mesh.get_blend_shape_name(index)) == key:
				node.set_blend_shape_value(index, clampf(strength, 0.0, 1.0))

func clear_face() -> void:
	if facial_meshes.is_empty(): refresh_meshes()
	for node in facial_meshes:
		for index in range(node.mesh.get_blend_shape_count()):
			node.set_blend_shape_value(index, 0.0)
	expression = "Neutral"
