extends SceneTree
## Rgsdev's Low Poly Vehicles (Raphael Gonçalves, CC0) as game-ready scenes
## (Oct 22): assets/models/rgsdev/<id>.scn, each a "Body" mesh plus
## "Wheel*" meshes (pivots at the wheel centres, so they can turn), turned
## to face -Z like the rest of the game's vehicles, ground at y = 0, real
## metres. Materials are rebuilt from the pack's named colours (lights glow
## a little, glass is glossy). Also <id>_static.res: the same vehicle as one
## mesh, wheels and all, one surface per colour (parked ones: about half the
## draw calls). Needs a clone of rauelius/mega_assets:
##   MEGA=/path/to/mega_assets godot --headless --path . -s res://tools/rgsdev/make_rgsdev.gd
const SRC := {
	"bus": "Bus/Bus.fbx",
	"semi": "Truck with trailer/Truck with trailer.fbx",
	"firetruck": "Firetruck/Firetruck.fbx",
	"ambulance": "Ambulance/Ambulance.fbx",
	"police": "Police Sedan/Police Sedan.fbx",
	"muscle": "Muscle/Muscle.fbx",
	"muscle2": "Muscle 2/Muscle 2.fbx",
	"sports": "Sports/Sports.fbx",
	"roadster": "Roadster/Roadster.fbx",
	"sedan": "Sedan/Sedan.fbx",
}
const FLIP := Basis(Vector3.UP, PI)
var _mats := {}


func _mat(src: Material) -> Material:
	var nm := src.resource_name if src else "body"
	if _mats.has(nm):
		return _mats[nm]
	var c := (src as BaseMaterial3D).albedo_color if src is BaseMaterial3D else Color.WHITE
	var m := StandardMaterial3D.new()
	m.resource_name = nm
	m.albedo_color = c
	m.roughness = 0.55
	if nm.contains("window"):
		m.albedo_color = c.darkened(0.45)
		m.roughness = 0.1
		m.metallic = 0.3
	elif nm.contains("tire"):
		m.roughness = 0.9
	elif nm.contains("wheel"):
		m.metallic = 0.5
		m.roughness = 0.35
	elif nm.contains("light") or nm.contains("flasher") or nm.contains("siren"):
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = 0.8
	else:
		m.metallic = 0.15
	_mats[nm] = m
	return m


## `mesh` with `xf` baked in, one surface per material.
func _bake(mesh: Mesh, xf: Transform3D) -> ArrayMesh:
	var out := ArrayMesh.new()
	for s in mesh.get_surface_count():
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.append_from(mesh, s, xf)
		st.set_material(_mat(mesh.surface_get_material(s)))
		st.commit(out)
	return out


func _walk(n: Node, xf: Transform3D, out: Array) -> void:
	if n is Node3D:
		xf = xf * (n as Node3D).transform
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		out.append([n.name, (n as MeshInstance3D).mesh, xf])
	for c in n.get_children():
		_walk(c, xf, out)


func _initialize() -> void:
	var mega := OS.get_environment("MEGA").path_join("3d/rgsdev-low-poly-vehicles")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/models/rgsdev"))
	for id: String in SRC:
		var doc := FBXDocument.new()
		var st := FBXState.new()
		if doc.append_from_file(mega.path_join(SRC[id]), st) != OK:
			print("RGSDEV %s missing" % id)
			continue
		var scene := doc.generate_scene(st)
		var parts: Array = []
		_walk(scene, Transform3D.IDENTITY, parts)
		var root := Node3D.new()
		root.name = id.capitalize().replace(" ", "")
		var nw := 0
		var box := AABB()
		for p in parts:
			var xf: Transform3D = Transform3D(FLIP, Vector3.ZERO) * (p[2] as Transform3D)
			var mi := MeshInstance3D.new()
			if str(p[0]).to_lower().contains("wheel"):
				# Pivot at the wheel's own centre (its node origin may not be).
				var c := xf * (p[1] as Mesh).get_aabb().get_center()
				mi.mesh = _bake(p[1], Transform3D(xf.basis, xf.origin - c))
				mi.position = c
				mi.name = "Wheel%d" % nw
				nw += 1
			else:
				mi.mesh = _bake(p[1], xf)
				mi.name = "Body" if root.get_child_count() == 0 else "Body%d" % root.get_child_count()
			root.add_child(mi)
			mi.owner = root
			var bb := Transform3D(Basis.IDENTITY, mi.position) * mi.mesh.get_aabb()
			box = bb if box.size == Vector3.ZERO else box.merge(bb)
		# Ground at y = 0, centred in x and z.
		var shift := Vector3(-box.get_center().x, -box.position.y, -box.get_center().z)
		for c: Node3D in root.get_children():
			c.position += shift
		# The parked version: everything in one mesh, a surface per material.
		var by_mat := {}
		for c: MeshInstance3D in root.get_children():
			for si in c.mesh.get_surface_count():
				var m := c.mesh.surface_get_material(si)
				if not by_mat.has(m):
					var t := SurfaceTool.new()
					t.begin(Mesh.PRIMITIVE_TRIANGLES)
					t.set_material(m)
					by_mat[m] = t
				(by_mat[m] as SurfaceTool).append_from(c.mesh, si, Transform3D(Basis.IDENTITY, c.position))
		var whole := ArrayMesh.new()
		for m in by_mat:
			(by_mat[m] as SurfaceTool).commit(whole)
		ResourceSaver.save(whole, "res://assets/models/rgsdev/%s_static.res" % id)
		var ps := PackedScene.new()
		ps.pack(root)
		var err := ResourceSaver.save(ps, "res://assets/models/rgsdev/%s.scn" % id)
		print("RGSDEV %s wheels=%d size=%s saved=%s" % [id, nw, str(box.size.snapped(Vector3.ONE * 0.01)), err == OK])
		root.free()
		scene.free()
	quit()
