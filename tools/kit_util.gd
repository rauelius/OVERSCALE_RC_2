
extends RefCounted
## The nature-kit loaders from track_kit.gd, as static helpers for the
## older track builders that don't extend it (Backyard Canyon). Models from
## assets/nature (KayKit Forest Nature, Kenney Nature Kit, CC0) are merged
## into one mesh each, sat on y = 0, centred, height (or width) 1.

const ROUND := ["kaykit/Tree_1_A_Color1.gltf", "kaykit/Tree_1_B_Color1.gltf", "kaykit/Tree_1_C_Color1.gltf"]
const PINES := ["kenney/tree_pineTallA_detailed.glb", "kenney/tree_pineTallB_detailed.glb", "kenney/tree_pineTallC_detailed.glb", "kenney/tree_pineRoundA.glb", "kenney/tree_pineRoundC.glb"]
const BUSHES := ["kaykit/Bush_1_A_Color1.gltf", "kaykit/Bush_1_C_Color1.gltf", "kaykit/Bush_3_A_Color1.gltf", "kaykit/Bush_3_B_Color1.gltf"]
const ROCKS := ["kaykit/Rock_1_A_Color1.gltf", "kaykit/Rock_1_E_Color1.gltf", "kaykit/Rock_3_A_Color1.gltf", "kaykit/Rock_3_E_Color1.gltf"]
const GRASS := ["kaykit/Grass_1_A_Color1.gltf", "kaykit/Grass_2_A_Color1.gltf"]
const PINE_LEAF := Color(0.16, 0.34, 0.15)
const PINE_BARK := Color(0.36, 0.24, 0.16)

static var _cache := {}


static func mesh(rel: String, by_height := true) -> ArrayMesh:
	var key := rel + str(by_height)
	if _cache.has(key):
		return _cache[key]
	var scene := (load("res://assets/nature/" + rel) as PackedScene).instantiate()
	var parts: Array = []
	var stack: Array = [[scene, Transform3D.IDENTITY]]
	var box := AABB()
	var first := true
	while not stack.is_empty():
		var it: Array = stack.pop_back()
		var n: Node = it[0]
		var xf: Transform3D = it[1]
		if n is Node3D and n != scene:
			xf = xf * (n as Node3D).transform
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			var m := (n as MeshInstance3D).mesh
			for si in m.get_surface_count():
				parts.append([m, si, xf, (n as MeshInstance3D).get_surface_override_material(si)])
			var b := xf * m.get_aabb()
			box = b if first else box.merge(b)
			first = false
		for c in n.get_children():
			stack.append([c, xf])
	var k := 1.0 / maxf(box.size.y if by_height else maxf(box.size.x, box.size.z), 0.001)
	var fit := Transform3D(Basis.from_scale(Vector3.ONE * k), Vector3(-box.get_center().x * k, -box.position.y * k, -box.get_center().z * k))
	var out := ArrayMesh.new()
	for part in parts:
		var m: Mesh = part[0]
		var si: int = part[1]
		var xf: Transform3D = fit * (part[2] as Transform3D)
		var arrays := m.surface_get_arrays(si)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for i in verts.size():
			verts[i] = xf * verts[i]
		arrays[Mesh.ARRAY_VERTEX] = verts
		if arrays[Mesh.ARRAY_NORMAL] != null:
			var nb := xf.basis.inverse().transposed()
			var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
			for i in norms.size():
				norms[i] = (nb * norms[i]).normalized()
			arrays[Mesh.ARRAY_NORMAL] = norms
		arrays[Mesh.ARRAY_TANGENT] = null
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mat: Material = part[3] if part[3] else m.surface_get_material(si)
		out.surface_set_material(out.get_surface_count() - 1, material(mat))
	scene.free()
	_cache[key] = out
	return out


static func material(src: Material) -> StandardMaterial3D:
	var m: StandardMaterial3D = (src.duplicate() as StandardMaterial3D) if src is StandardMaterial3D else StandardMaterial3D.new()
	m.metallic = 0.0
	m.roughness = 0.9
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	var nm := String(src.resource_name if src else "").to_lower()
	if nm.begins_with("leaf"):
		m.albedo_color = PINE_LEAF
	elif nm.begins_with("wood"):
		m.albedo_color = PINE_BARK
	return m


## Several model variants scattered: instances split between them at random.
## Returns the MultiMeshInstances made (the caller owns them into the scene).
static func scatter(node_name: String, models: Array, xforms: Array, colors: Array, rng: RandomNumberGenerator, by_height := false, shadows := true) -> Array:
	var buckets: Array = []
	for i in models.size():
		buckets.append([[], []])
	for i in xforms.size():
		var b: Array = buckets[rng.randi() % models.size()]
		(b[0] as Array).append(xforms[i])
		(b[1] as Array).append(colors[i] if i < colors.size() else Color(1, 1, 1))
	var out: Array = []
	for i in models.size():
		var b: Array = buckets[i]
		if (b[0] as Array).is_empty():
			continue
		var mm: MultiMeshInstance3D = load("res://scripts/scatter_mesh.gd").make("%s%d" % [node_name, i], mesh(models[i], by_height), b[0], b[1])
		if not shadows:
			mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		out.append(mm)
	return out
