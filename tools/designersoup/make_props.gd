extends SceneTree
## Designersoup's Low Poly Car Pack extras (CC0, itch page) as game props
## (Oct 22): assets/models/designersoup/<id>_<n>.res, one single-surface mesh
## per colour, so the Basher batcher (_bp_put) can draw each colour of a prop
## kind as one MultiMesh. Ground at y = 0, centred, real metres.
## Needs a clone of rauelius/mega_assets:
##   MEGA=/path/to/mega_assets godot --headless --path . -s res://tools/designersoup/make_props.gd
const SRC := {
	"cone": "cone.fbx",
	"oildrum": "oildrum.fbx",
	"tire_rack": "tireRack.fbx",
	"spare_wheel": "offroadSpareWheel.fbx",
}
var _mats := {}


func _mat(src: Material) -> Material:
	var nm := src.resource_name if src else "plain"
	if not _mats.has(nm):
		var m := StandardMaterial3D.new()
		m.resource_name = nm
		m.albedo_color = (src as BaseMaterial3D).albedo_color if src is BaseMaterial3D else Color.WHITE
		m.roughness = 0.6
		if src is BaseMaterial3D and (src as BaseMaterial3D).albedo_texture:
			# (the pack's colour atlas: saved once, shared by every prop)
			var img := ((src as BaseMaterial3D).albedo_texture as Texture2D).get_image()
			print("PROPS texture %s %dx%d" % [nm, img.get_width(), img.get_height()])
			img.generate_mipmaps()
			m.albedo_texture = ImageTexture.create_from_image(img)
			var path := "res://assets/models/designersoup/%s.material" % nm.validate_filename()
			ResourceSaver.save(m, path)
			m = load(path)
		_mats[nm] = m
	return _mats[nm]


func _walk(n: Node, xf: Transform3D, out: Array) -> void:
	if n is Node3D:
		xf = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		out.append([(n as MeshInstance3D).mesh, xf])
	for c in n.get_children():
		_walk(c, xf, out)


func _initialize() -> void:
	var dir := OS.get_environment("MEGA").path_join("3d/designersoup-low-poly-car-pack-v1/extras")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/models/designersoup"))
	for id: String in SRC:
		var doc := FBXDocument.new()
		var st := FBXState.new()
		if doc.append_from_file(dir.path_join(SRC[id]), st) != OK:
			print("PROPS %s missing" % id)
			continue
		var scene := doc.generate_scene(st)
		var parts: Array = []
		_walk(scene, Transform3D.IDENTITY, parts)
		var by_mat := {}
		var box := AABB()
		for p in parts:
			var m: Mesh = p[0]
			for s in m.get_surface_count():
				var mt := _mat(m.surface_get_material(s))
				if not by_mat.has(mt):
					var t := SurfaceTool.new()
					t.begin(Mesh.PRIMITIVE_TRIANGLES)
					by_mat[mt] = t
				(by_mat[mt] as SurfaceTool).append_from(m, s, p[1])
			var bb := (p[1] as Transform3D) * m.get_aabb()
			box = bb if box.size == Vector3.ZERO else box.merge(bb)
		var shift := Vector3(-box.get_center().x, -box.position.y, -box.get_center().z)
		var n := 0
		for mt: Material in by_mat:
			var t := by_mat[mt] as SurfaceTool
			var arr := t.commit_to_arrays()
			var verts := arr[Mesh.ARRAY_VERTEX] as PackedVector3Array
			for i in verts.size():
				verts[i] += shift
			arr[Mesh.ARRAY_VERTEX] = verts
			var mesh := ArrayMesh.new()
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			mesh.surface_set_material(0, mt)
			ResourceSaver.save(mesh, "res://assets/models/designersoup/%s_%d.res" % [id, n])
			n += 1
		print("PROPS %s parts=%d size=%s" % [id, n, str(box.size.snapped(Vector3.ONE * 0.01))])
		scene.free()
	quit()
