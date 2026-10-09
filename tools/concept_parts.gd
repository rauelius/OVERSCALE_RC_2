extends RefCounted
## The concept-restyle helpers (tools/concept_kit.gd) for the older track
## builders that don't extend track_kit (Hubbard Park's build_park.gd):
## small parts batched into MultiMeshes, beams, stone-block materials and
## granite rock meshes.
##   var cp := preload("res://tools/concept_parts.gd").new()
##   cp.part(mesh, mat, xf) ... cp.flush(parent, owner)

var _parts := {}
var _unit_box := BoxMesh.new()


func part(mesh: Mesh, mat: Material, xf: Transform3D) -> void:
	if mesh is BoxMesh:
		var sz := (mesh as BoxMesh).size
		xf = Transform3D(Basis(xf.basis.x * sz.x, xf.basis.y * sz.y, xf.basis.z * sz.z), xf.origin)
		mesh = _unit_box
	var mk := "%s|%s|%s" % [mesh.get_class(), mesh.get_aabb().size.snappedf(0.001), _mesh_key(mesh)]
	if not (mesh is PrimitiveMesh) or mesh is PrismMesh:
		mk = "%d" % mesh.get_instance_id()
	var m := mat as StandardMaterial3D
	var key := mk + ("|%s|%.3f|%.3f|%s|%.2f|%s|%d" % [m.albedo_color, m.roughness, m.metallic, m.emission_enabled, m.emission_energy_multiplier, m.transparency, m.albedo_texture.get_instance_id() if m.albedo_texture else 0] if m else "|%d" % mat.get_instance_id())
	if not _parts.has(key):
		_parts[key] = [mesh, mat, []]
	(_parts[key][2] as Array).append(xf)


func flush(parent: Node, owner: Node) -> void:
	var i := 0
	for key in _parts:
		var e: Array = _parts[key]
		var mm: MultiMeshInstance3D = load("res://scripts/scatter_mesh.gd").make("Parts%d" % i, e[0], e[2], [])
		mm.material_override = e[1]
		parent.add_child(mm)
		mm.owner = owner
		i += 1
	_parts.clear()


func _mesh_key(m: Mesh) -> String:
	if m is CylinderMesh:
		return "%.3f/%.3f/%.3f/%d" % [m.top_radius, m.bottom_radius, m.height, m.radial_segments]
	if m is SphereMesh:
		return "%.3f/%.3f/%d/%s" % [m.radius, m.height, m.radial_segments, m.is_hemisphere]
	return ""


static func cyl(radius: float, height: float, top := -1.0, segs := 16) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = radius
	c.top_radius = radius if top < 0.0 else top
	c.height = height
	c.radial_segments = segs
	c.rings = 1
	return c


static func box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b


## A cylinder from a to b.
func beam(a: Vector3, b: Vector3, r: float, mat: Material, segs := 6) -> void:
	var d := b - a
	var l := d.length()
	if l < 0.01:
		return
	var y := d / l
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	part(cyl(r, l, -1.0, segs), mat, Transform3D(Basis(x, y, z), (a + b) * 0.5))


static func blocks(a: Color, b: Color, j: Color, block: Vector2, jw: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/stone_blocks.gdshader")
	m.set_shader_parameter("stone_a", a)
	m.set_shader_parameter("stone_b", b)
	m.set_shader_parameter("joint", j)
	m.set_shader_parameter("block", block)
	m.set_shader_parameter("joint_w", jw)
	return m


## A rounded granite boulder: 1 m wide, bottom at y = 0, flat faces.
static func boulder_mesh(seed_n: int) -> ArrayMesh:
	var r2 := RandomNumberGenerator.new()
	r2.seed = seed_n
	var pts := PackedVector3Array()
	for i in 22:
		var v := Vector3(r2.randfn(), r2.randfn(), r2.randfn()).normalized() * r2.randf_range(0.85, 1.05)
		v.y = maxf(v.y * 0.72, -0.25)
		pts.append(v)
	return _fit_unit(pts)


## A blocky granite chunk: chamfered, a bit skewed.
static func chunk_mesh(seed_n: int) -> ArrayMesh:
	var r2 := RandomNumberGenerator.new()
	r2.seed = seed_n
	var sz := Vector3(1.0, r2.randf_range(0.55, 0.9), r2.randf_range(0.6, 0.95))
	var pts := PackedVector3Array()
	for cx: float in [-0.5, 0.5]:
		for cy: float in [-0.5, 0.5]:
			for cz: float in [-0.5, 0.5]:
				var c := Vector3(cx, cy, cz) * sz + Vector3(r2.randf_range(-0.07, 0.07), r2.randf_range(-0.07, 0.07), r2.randf_range(-0.07, 0.07))
				var ch := r2.randf_range(0.08, 0.2)
				pts.append(c - Vector3(signf(cx) * ch, 0, 0))
				pts.append(c - Vector3(0, signf(cy) * ch * 0.7, 0))
				pts.append(c - Vector3(0, 0, signf(cz) * ch))
	return _fit_unit(pts)


static func _fit_unit(pts: PackedVector3Array) -> ArrayMesh:
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for p in pts:
		lo = lo.min(p)
		hi = hi.max(p)
	var k := 1.0 / maxf(hi.x - lo.x, hi.z - lo.z)
	var c := Vector3((lo.x + hi.x) * 0.5, lo.y, (lo.z + hi.z) * 0.5)
	for i in pts.size():
		pts[i] = (pts[i] - c) * k
	return hull_mesh(pts)


static func hull_mesh(pts: PackedVector3Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := pts.size()
	var c := Vector3.ZERO
	for p in pts:
		c += p
	c /= float(n)
	for i in n:
		for j in range(i + 1, n):
			for k in range(j + 1, n):
				var a := pts[i]
				var b := pts[j]
				var d := pts[k]
				var nrm := (b - a).cross(d - a)
				if nrm.length() < 0.0001:
					continue
				nrm = nrm.normalized()
				if nrm.dot(a - c) < 0.0:
					nrm = -nrm
				var outside := false
				for m in n:
					if (pts[m] - a).dot(nrm) > 0.001:
						outside = true
						break
				if outside:
					continue
				st.set_normal(nrm)
				var tri := [a, b, d] if (d - a).cross(b - a).dot(nrm) > 0.0 else [a, d, b]
				for v: Vector3 in tri:
					st.set_uv(Vector2(v.x + v.z, v.y))
					st.add_vertex(v)
	return st.commit()
