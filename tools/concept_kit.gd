extends "res://tools/arena_kit.gd"
## Helpers for the concept-art restyles (M7c): small parts batched into
## MultiMeshes, ropes and beams, stone-block materials, granite rocks.
## (Captain Kidd, Flurry Ridge; City Hall and Meriden Square have their own
## copies of the batching.)

var _parts := {}
var _unit_box := BoxMesh.new()
var _rope: StandardMaterial3D    # (set by the track: _swag draws with it)


func _part(mesh: Mesh, mat: Material, xf: Transform3D) -> void:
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


func _flush_parts(g: Node) -> void:
	var i := 0
	for key in _parts:
		var e: Array = _parts[key]
		_scatter("Parts%d" % i, e[0], e[1], e[2], [], g)
		i += 1
	_parts.clear()


func _blocks(a: Color, b: Color, j: Color, block: Vector2, jw: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/stone_blocks.gdshader")
	m.set_shader_parameter("stone_a", a)
	m.set_shader_parameter("stone_b", b)
	m.set_shader_parameter("joint", j)
	m.set_shader_parameter("block", block)
	m.set_shader_parameter("joint_w", jw)
	return m


## A cylinder from a to b (ropes, rigging, braces).
func _beam(a: Vector3, b: Vector3, r: float, mat: Material, segs := 6) -> void:
	var d := b - a
	var l := d.length()
	if l < 0.01:
		return
	var y := d / l
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	_part(_cyl(r, l, -1.0, segs), mat, Transform3D(Basis(x, y, z), (a + b) * 0.5))


## A rope hanging between two points (a few straight bits, sagging).
func _swag(a: Vector3, b: Vector3, sag: float, r := 0.06) -> void:
	var n := 4
	var prev := a
	for i in range(1, n + 1):
		var t := float(i) / n
		var q := a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
		_beam(prev, q, r, _rope, 5)
		prev = q


## A rounded granite boulder: 1 m wide, bottom at y = 0, flat faces.
func _boulder_mesh(seed_n: int) -> ArrayMesh:
	var r2 := RandomNumberGenerator.new()
	r2.seed = seed_n
	var pts := PackedVector3Array()
	for i in 22:
		var v := Vector3(r2.randfn(), r2.randfn(), r2.randfn()).normalized() * r2.randf_range(0.85, 1.05)
		v.y = maxf(v.y * 0.72, -0.25)
		pts.append(v)
	return _fit_unit(pts)


## A blocky granite chunk (the concept's cliffs): chamfered, a bit skewed.
func _chunk_mesh(seed_n: int) -> ArrayMesh:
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


func _fit_unit(pts: PackedVector3Array) -> ArrayMesh:
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for p in pts:
		lo = lo.min(p)
		hi = hi.max(p)
	var k := 1.0 / maxf(hi.x - lo.x, hi.z - lo.z)
	var c := Vector3((lo.x + hi.x) * 0.5, lo.y, (lo.z + hi.z) * 0.5)
	for i in pts.size():
		pts[i] = (pts[i] - c) * k
	return _hull_mesh(pts)


