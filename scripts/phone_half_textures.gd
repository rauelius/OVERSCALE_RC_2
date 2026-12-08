class_name PhoneHalfTextures
extends Node
## (Dec 8, Rauel's Dudleytown pass, Q6) On phones, the photo textures the
## track uses (assets/textures/stk) are swapped for their half-size copies
## ("name_half.ext" next to the file), the stone's derived bump is switched
## off and the wood loses its normal map. PC does nothing.

## Shader params (on any shader material in the track) whose textures are swapped.
@export var params: PackedStringArray = ["photo"]
## Shader params set to 0 on phones (the stone bump).
@export var zero_on_phone: PackedStringArray = ["photo_bump"]
const FOLDER := "res://assets/textures/stk/"


func _ready() -> void:
	if OS.has_feature("mobile") or OS.has_environment("FORCE_PHONE_TEXTURES"):
		apply(get_parent())


## Walks everything under `root` (the track, its merged dressing included).
func apply(root: Node) -> int:
	var seen := {}
	var n := 0
	for node in root.find_children("*", "GeometryInstance3D", true, false):
		var mats: Array = []
		var gi := node as GeometryInstance3D
		mats.append(gi.material_override)
		if node is MeshInstance3D:
			var mesh := (node as MeshInstance3D).mesh
			if mesh != null:
				for s in mesh.get_surface_count():
					mats.append(mesh.surface_get_material(s))
					mats.append((node as MeshInstance3D).get_surface_override_material(s))
		elif node is MultiMeshInstance3D:
			var mm := (node as MultiMeshInstance3D).multimesh
			if mm != null and mm.mesh != null:
				for s in mm.mesh.get_surface_count():
					mats.append(mm.mesh.surface_get_material(s))
		for m in mats:
			if m == null or seen.has(m):
				continue
			seen[m] = true
			n += _swap(m)
	return n


func _swap(m: Material) -> int:
	var changed := 0
	if m is ShaderMaterial:
		var sm := m as ShaderMaterial
		for p in params:
			var t = sm.get_shader_parameter(p)
			if t is Texture2D and (t as Texture2D).resource_path.begins_with(FOLDER):
				var h := half_path((t as Texture2D).resource_path)
				if h != "":
					sm.set_shader_parameter(p, load(h))
					changed += 1
		if changed > 0:
			for z in zero_on_phone:
				sm.set_shader_parameter(z, 0.0)
	elif m is StandardMaterial3D:
		var st := m as StandardMaterial3D
		if st.albedo_texture != null and st.albedo_texture.resource_path.begins_with(FOLDER):
			var h := half_path(st.albedo_texture.resource_path)
			if h != "":
				st.albedo_texture = load(h)
				changed += 1
			st.normal_enabled = false
			st.normal_texture = null
	return changed


## "res://a/b.jpg" -> "res://a/b_half.jpg" when that file exists, else "".
static func half_path(path: String) -> String:
	if path == "" or path.get_basename().ends_with("_half"):
		return ""
	var h := path.get_basename() + "_half." + path.get_extension()
	return h if ResourceLoader.exists(h) else ""
