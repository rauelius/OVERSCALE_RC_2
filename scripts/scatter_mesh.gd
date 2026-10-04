@tool
class_name ScatterMesh
extends MultiMeshInstance3D
## Many copies of one mesh (trees, flowers, rocks, a crowd). The instance
## data is kept in `data` and the MultiMesh is built when the node loads:
## the track generators run headless, where a MultiMesh can't hold its
## instances, so they would otherwise be lost when the scene is saved.

@export var mesh_res: Mesh
@export var with_colors := false
## Per instance: 12 floats of transform (rows of the 3x4 matrix), then
## 4 of colour when with_colors is on.
@export var data := PackedFloat32Array()


func _ready() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = with_colors
	mm.mesh = mesh_res
	var stride := 16 if with_colors else 12
	mm.instance_count = data.size() / stride
	if mm.instance_count > 0:
		mm.buffer = data
	multimesh = mm


## Build one (for the track generators).
static func make(node_name: String, mesh: Mesh, xforms: Array, colors: Array = []) -> MultiMeshInstance3D:
	var n := MultiMeshInstance3D.new()
	n.set_script(load("res://scripts/scatter_mesh.gd"))
	n.name = node_name
	var buf := PackedFloat32Array()
	var col := colors.size() == xforms.size() and not colors.is_empty()
	for i in xforms.size():
		var t: Transform3D = xforms[i]
		buf.append_array([t.basis.x.x, t.basis.y.x, t.basis.z.x, t.origin.x,
			t.basis.x.y, t.basis.y.y, t.basis.z.y, t.origin.y,
			t.basis.x.z, t.basis.y.z, t.basis.z.z, t.origin.z])
		if col:
			var c: Color = colors[i]
			buf.append_array([c.r, c.g, c.b, c.a])
	n.set("mesh_res", mesh)
	n.set("with_colors", col)
	n.set("data", buf)
	return n
