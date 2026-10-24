extends "res://tools/track_kit.gd"
## Shared parts for the arena modes (Basher Park stunt levels, Battlesville
## battle arenas): flat floors, kickers and quarter pipes you can drive,
## stunt rails and lips, pickups, recovery pads, containers, fences.
## A level script extends this, sets ARENA = true in _configure() and
## builds everything in _features().

var _wedge_cache := {}
## Basher Park: grindable edges (Y) along kickers' sides and lips and the
## top edges of containers.
var EDGE_RAILS := false
var _edge_n := 0


## An invisible grindable edge (Basher Park): local points a, b under xf.
func _edge(a: Vector3, b: Vector3, xf: Transform3D, display: String, parent: Node) -> void:
	_edge_path([a, b], xf, display, parent)


## The same along several points (curved edges: a quarter pipe's sides).
func _edge_path(pts: Array, xf: Transform3D, display: String, parent: Node) -> void:
	if not EDGE_RAILS or pts.size() < 2:
		return
	var total := 0.0
	for i in pts.size() - 1:
		total += (pts[i] as Vector3).distance_to(pts[i + 1])
	if total < 1.5:
		return
	var path := Path3D.new()
	_edge_n += 1
	path.name = "Edge%d" % _edge_n
	path.set_script(load("res://scripts/stunt/stunt_rail.gd"))
	var c := Curve3D.new()
	for p: Vector3 in pts:
		c.add_point(xf * p)
	c.bake_interval = 0.25
	path.curve = c
	path.set("rail_id", "edge%d" % _edge_n)
	path.set("display", display)
	path.set("kind", "edge")
	_own(path, parent)


## A solid floor slab, top at `y`.
func _floor(node_name: String, rect: Rect2, y: float, mat: Material, parent: Node, surface := "concrete", thick := 2.0) -> StaticBody3D:
	return _solid_box(node_name, Vector3(rect.size.x, thick, rect.size.y), Transform3D(Basis.IDENTITY, Vector3(rect.get_center().x, y - thick * 0.5, rect.get_center().y)), mat, parent, surface)


## A kicker: a wedge `length` long rising to `height` at its far end, its
## low edge at `at` (on the floor), facing `yaw` (the way you drive up it).
## `top` adds a flat deck of that length after the lip (a table).
func _kicker(node_name: String, at: Vector3, yaw: float, length: float, width: float, height: float, mat: Material, parent: Node, top := 0.0, surface := "concrete") -> StaticBody3D:
	var w := width * 0.5
	var pts := PackedVector3Array([
		Vector3(-w, 0, 0), Vector3(w, 0, 0),
		Vector3(-w, 0, -length - top), Vector3(w, 0, -length - top),
		Vector3(-w, height, -length), Vector3(w, height, -length),
		Vector3(-w, height, -length - top), Vector3(w, height, -length - top)])
	var sb := StaticBody3D.new()
	sb.name = node_name
	sb.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	sb.set_meta("surface", surface)
	var cs := CollisionShape3D.new()
	var shape := ConvexPolygonShape3D.new()
	shape.points = pts
	cs.shape = shape
	sb.add_child(cs)
	sb.add_child(_mi("Mesh", _hull_mesh(pts), mat))
	_own(sb, parent)
	var kx := sb.transform
	for s: float in [-1.0, 1.0]:
		_edge(Vector3(s * w, 0.05, -0.3), Vector3(s * w, height, -length), kx, "RAMP EDGE", parent)
		if top > 0.0:
			_edge(Vector3(s * w, height, -length), Vector3(s * w, height, -length - top), kx, "TABLE EDGE", parent)
	_edge(Vector3(-w, height, -length - top), Vector3(w, height, -length - top), kx, "LIP", parent)
	return sb


## A flat-shaded mesh of a small convex point set (kickers, tables).
func _hull_mesh(pts: PackedVector3Array) -> ArrayMesh:
	var shape := ConvexPolygonShape3D.new()
	shape.points = pts
	var dbg := shape.get_debug_mesh()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# The debug mesh is only lines; build faces ourselves from the hull:
	# every triangle of points whose plane has all the others behind it.
	var n := pts.size()
	var c := Vector3.ZERO
	for p in pts:
		c += p
	c /= float(n)
	var done := {}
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
				var key := "%.3f,%.3f,%.3f,%.3f" % [nrm.x, nrm.y, nrm.z, nrm.dot(a)]
				# (Faces of four points come out as several triangles: all fine.)
				st.set_normal(nrm)
				var tri := [a, b, d] if (d - a).cross(b - a).dot(nrm) > 0.0 else [a, d, b]
				for v: Vector3 in tri:
					st.set_uv(Vector2(v.x + v.z, v.y))
					st.add_vertex(v)
				done[key] = true
	dbg = null
	return st.commit()


## A quarter pipe: a curved transition `radius` tall-ish, rising to
## `end_deg` (90 = vertical at the top), `length` along its edge, then a
## flat deck `deck` deep. Its foot is at `at`; you ride up it facing
## `yaw`. Returns [body, the lip's two ends (world), outward direction].
func _quarter_pipe(node_name: String, at: Vector3, yaw: float, radius: float, length: float, mat: Material, parent: Node, end_deg := 78.0, deck := 4.0, surface := "concrete") -> Array:
	var b := Basis(Vector3.UP, yaw)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var segs := 14
	var w := length * 0.5
	var prof: Array = []   # [z, y, normal] going up the curve (local, -z = forward)
	for i in segs + 1:
		var a := deg_to_rad(end_deg) * float(i) / segs
		var z := -radius * sin(a)
		var y := radius * (1.0 - cos(a))
		prof.append([z, y, Vector3(0, cos(a), sin(a))])
	var top_y: float = prof[segs][1]
	var top_z: float = prof[segs][0]
	prof.append([top_z - 0.01, top_y, Vector3.UP])
	prof.append([top_z - deck, top_y, Vector3.UP])
	for i in prof.size() - 1:
		var p0: Array = prof[i]
		var p1: Array = prof[i + 1]
		var a0 := Vector3(-w, p0[1], p0[0])
		var a1 := Vector3(w, p0[1], p0[0])
		var b0 := Vector3(-w, p1[1], p1[0])
		var b1 := Vector3(w, p1[1], p1[0])
		for tri in [[a0, b0, b1, p0[2], p1[2], p1[2]], [a0, b1, a1, p0[2], p1[2], p0[2]]]:
			for k in 3:
				st.set_normal(tri[3 + k])
				st.set_uv(Vector2((tri[k] as Vector3).x * 0.25, (tri[k] as Vector3).y * 0.25 - (tri[k] as Vector3).z * 0.25))
				st.add_vertex(tri[k])
			faces.append_array([tri[0], tri[1], tri[2]])
	# The back and the two sides (solid, so nothing shows through).
	var back_z := top_z - deck
	var side_mesh: Array = []
	for s: float in [-1.0, 1.0]:
		for i in prof.size() - 1:
			var p0: Array = prof[i]
			var p1: Array = prof[i + 1]
			var q0 := Vector3(s * w, p0[1], p0[0])
			var q1 := Vector3(s * w, p1[1], p1[0])
			var g0 := Vector3(s * w, 0, p0[0])
			var g1 := Vector3(s * w, 0, p1[0])
			side_mesh.append([q0, q1, g1, g0, Vector3(s, 0, 0)])
	for q in side_mesh:
		for tri in [[q[0], q[1], q[2]], [q[0], q[2], q[3]]]:
			var nrm: Vector3 = q[4]
			var t2: Array = tri if ((tri[2] as Vector3) - (tri[0] as Vector3)).cross((tri[1] as Vector3) - (tri[0] as Vector3)).dot(nrm) > 0.0 else [tri[0], tri[2], tri[1]]
			for v: Vector3 in t2:
				st.set_normal(nrm)
				st.set_uv(Vector2(v.z * 0.25, v.y * 0.25))
				st.add_vertex(v)
			faces.append_array(PackedVector3Array(t2))
	var bk := [Vector3(-w, 0, back_z), Vector3(w, 0, back_z), Vector3(w, top_y, back_z), Vector3(-w, top_y, back_z)]
	for tri in [[bk[0], bk[2], bk[1]], [bk[0], bk[3], bk[2]]]:
		for v: Vector3 in tri:
			st.set_normal(Vector3(0, 0, -1))
			st.set_uv(Vector2(v.x * 0.25, v.y * 0.25))
			st.add_vertex(v)
		faces.append_array(PackedVector3Array(tri))
	var sb := StaticBody3D.new()
	sb.name = node_name
	sb.transform = Transform3D(b, at)
	sb.set_meta("surface", surface)
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	cs.shape = shape
	sb.add_child(cs)
	var m := mat
	if m is BaseMaterial3D:
		m = (m as BaseMaterial3D).duplicate()
		(m as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	sb.add_child(_mi("Mesh", st.commit(), m))
	_own(sb, parent)
	# Basher Park: both curved side edges grind (up to about 70 degrees,
	# where the rail would stand on end), and the deck's sides.
	for s: float in [-1.0, 1.0]:
		var ep: Array = []
		for i in segs + 1:
			if rad_to_deg(deg_to_rad(end_deg) * float(i) / segs) > 70.0:
				break
			ep.append(Vector3(s * w, float(prof[i][1]) + 0.02, float(prof[i][0])))
		_edge_path(ep, sb.transform, "PIPE EDGE", parent)
		_edge(Vector3(s * w, top_y, top_z), Vector3(s * w, top_y, top_z - deck), sb.transform, "DECK EDGE", parent)
	# The lip (coping) along the top edge.
	var lip_a: Vector3 = at + b * Vector3(-w + 0.5, top_y, top_z)
	var lip_b: Vector3 = at + b * Vector3(w - 0.5, top_y, top_z)
	var out: Vector3 = b * Vector3(0, 0, -1)
	_tube("Coping", [lip_a + Vector3.UP * 0.05, lip_b + Vector3.UP * 0.05], 0.14, _mat(Color(0.75, 0.77, 0.8), 0.3, 0.8), parent)
	return [sb, lip_a, lip_b, out]


## A tube along points (rails, coping, handrails): looks only.
func _tube(node_name: String, pts: Array, r: float, mat: Material, parent: Node) -> void:
	var xf: Array = []
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var bb: Vector3 = pts[i + 1]
		var d := bb - a
		if d.length() < 0.01:
			continue
		var q := Quaternion(Vector3.UP, d.normalized())
		xf.append(Transform3D(Basis(q) * Basis.from_scale(Vector3(r, d.length(), r)), (a + bb) * 0.5))
	_scatter(node_name, _cyl(1.0, 1.0, -1.0, 8), mat, xf, [], parent)


## A stunt rail through `pts` (world), with posts down to `ground` (or
## none: ground = INF). Returns the StuntRail.
func _stunt_rail(node_name: String, rail_id: String, display: String, pts: Array, parent: Node, ground := 0.0, signature := false, mat: Material = null, r := 0.12) -> Path3D:
	var path := Path3D.new()
	path.name = node_name
	path.set_script(load("res://scripts/stunt/stunt_rail.gd"))
	var c := Curve3D.new()
	for p: Vector3 in pts:
		c.add_point(p)
	c.bake_interval = 0.25
	path.curve = c
	path.set("rail_id", rail_id)
	path.set("display", display)
	path.set("kind", "rail")
	path.set("signature", signature)
	_own(path, parent)
	var m := mat if mat else _mat(Color(0.95, 0.75, 0.15) if signature else Color(0.78, 0.8, 0.84), 0.3, 0.8)
	_tube(node_name + "Tube", pts, r, m, parent)
	if ground != INF:
		var posts: Array = []
		var total := 0.0
		for i in pts.size() - 1:
			total += (pts[i] as Vector3).distance_to(pts[i + 1])
		var n := maxi(2, int(total / 6.0) + 1)
		for k in n:
			var p := c.sample_baked(c.get_baked_length() * float(k) / (n - 1))
			var h := p.y - ground
			if h > 0.3:
				posts.append(Transform3D(Basis.from_scale(Vector3(0.09, h, 0.09)), Vector3(p.x, ground + h * 0.5, p.z)))
		if not posts.is_empty():
			_scatter(node_name + "Posts", _cyl(1.0, 1.0, -1.0, 6), _mat(Color(0.3, 0.3, 0.32), 0.5, 0.6), posts, [], parent)
	if signature:
		for e: Vector3 in [pts[0], pts[pts.size() - 1]]:
			_own(_mi("SigMark", _cyl(0.5, 0.15, -1.0, 12), _mat(Color(1.0, 0.75, 0.1), 0.3, 0.0, 2.5), Transform3D(Basis.IDENTITY, e + Vector3.UP * 0.25)), parent)
	return path


## A lip you can hold (Y) between two points, `outward` = out of the ramp.
func _lip(node_name: String, lip_id: String, display: String, a: Vector3, b: Vector3, outward: Vector3, parent: Node) -> Path3D:
	var path := Path3D.new()
	path.name = node_name
	path.set_script(load("res://scripts/stunt/stunt_rail.gd"))
	var c := Curve3D.new()
	c.add_point(a)
	c.add_point(b)
	path.curve = c
	path.set("rail_id", lip_id)
	path.set("display", display)
	path.set("kind", "lip")
	path.set("outward", Vector3(outward.x, 0, outward.z).normalized())
	_own(path, parent)
	return path


func _pickup(kind: String, value: String, pos: Vector3, parent: Node) -> void:
	var a := Area3D.new()
	a.name = ("Letter" if kind == "letter" else "Laptop") + value
	a.set_script(load("res://scripts/stunt/stunt_pickup.gd"))
	a.set("kind", kind)
	a.set("value", value)
	a.position = pos
	_own(a, parent)


## Where a crashed car is put back (facing `yaw`).
func _recovery(node_name: String, pos: Vector3, yaw: float, parent: Node) -> void:
	var m := Marker3D.new()
	m.name = node_name
	m.transform = Transform3D(Basis(Vector3.UP, yaw), pos + Vector3.UP * 0.6)
	m.add_to_group("stunt_recovery", true)
	_own(m, parent)
	_own(_mi("Pad", _cyl(2.2, 0.05, -1.0, 24), _mat(Color(0.2, 0.75, 0.4, 0.5), 0.6, 0.0, 0.6), Transform3D(Basis.IDENTITY, pos + Vector3.UP * 0.03)), parent)


## A shipping / luggage container: corrugated sides (ribs), solid.
func _container(node_name: String, center: Vector3, yaw: float, size: Vector3, color: Color, parent: Node) -> StaticBody3D:
	var b := Basis(Vector3.UP, yaw)
	var sb := _solid_box(node_name, size, Transform3D(b, center), _mat(color, 0.7, 0.2), parent, "metal")
	var ribs: Array = []
	var n := int(size.x / 0.9)
	for i in n:
		var x := -size.x * 0.5 + (i + 0.5) * size.x / n
		for s: float in [-1.0, 1.0]:
			ribs.append(Transform3D(b * Basis.from_scale(Vector3(0.18, size.y * 0.92, 0.1)), center + b * Vector3(x, 0, s * (size.z * 0.5 + 0.04))))
	_scatter(node_name + "Ribs", _box(Vector3.ONE), _mat(color.darkened(0.2), 0.7, 0.2), ribs, [], parent)
	var cx := Transform3D(b, center)
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	for s: float in [-1.0, 1.0]:
		_edge(Vector3(-hx, hy, s * hz), Vector3(hx, hy, s * hz), cx, "LEDGE", parent)
		_edge(Vector3(s * hx, hy, -hz), Vector3(s * hx, hy, hz), cx, "LEDGE", parent)
	return sb


## A low fence (the arena's edge): posts and a solid see-through panel.
func _fence_line(node_name: String, a: Vector3, b: Vector3, height: float, parent: Node) -> void:
	var d := b - a
	var len := Vector2(d.x, d.z).length()
	var mid := (a + b) * 0.5
	var basis := Basis.looking_at(Vector3(d.x, 0, d.z).normalized(), Vector3.UP)
	var mesh_mat := _mat(Color(0.55, 0.6, 0.62, 0.35), 0.5, 0.6)
	mesh_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_solid_box(node_name, Vector3(0.1, height, len), Transform3D(basis, mid + Vector3.UP * height * 0.5), mesh_mat, parent)
	var posts: Array = []
	var n := int(len / 4.0)
	for i in n + 1:
		var p := a.lerp(b, float(i) / maxf(n, 1))
		posts.append(Transform3D(Basis.from_scale(Vector3(0.12, height, 0.12)), p + Vector3.UP * height * 0.5))
	_scatter(node_name + "Posts", _cyl(1.0, 1.0, -1.0, 6), _mat(Color(0.4, 0.42, 0.45), 0.5, 0.7), posts, [], parent)


## The mode manager node (StuntManager / BattleManager) with its settings.
func _manager(node_name: String, script_path: String, settings: Dictionary) -> Node:
	var m := Node3D.new()
	m.name = node_name
	m.set_script(load(script_path))
	for k in settings:
		m.set(k, settings[k])
	_own(m, _root)
	return m


# ---------------------------------------------------------------- textured
## A material with one of the road detail maps, projected in world space
## (asphalt, stone, planks, sand, snow), tinted `color`.
func _tex_mat(color: Color, family: String, uv_scale := 0.12, rough := 0.9, metal := 0.0) -> StandardMaterial3D:
	var m := _mat(color, rough, metal)
	var files := {"asphalt": "asphalt_02", "stone": "stone_wall_04", "planks": "planks_brown_10", "sand": "sand_01", "snow": "snow_01"}
	var base := "res://assets/textures/%s" % files.get(family, "asphalt_02")
	if ResourceLoader.exists(base + "_detail.png"):
		m.albedo_texture = load(base + "_detail.png")
		m.normal_enabled = true
		m.normal_texture = load(base + "_nrm.png")
		m.normal_scale = 0.7
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * uv_scale
	return m


## Rgsdev's sedan (Oct 23; CC0, assets/models/rgsdev/sedan_static.res) fitted
## over the drivable-hood car hulls the arenas use (5.2 wide, 11.6 long, the
## roof at 4.9, front at -Z): `at` is the car's ground transform. `paint`
## recolours the body (alpha 0 keeps its grey); `burned` darkens it all.
func _sedan_model(at: Transform3D, paint: Color, parent: Node, burned := false) -> MeshInstance3D:
	var m := load("res://assets/models/rgsdev/sedan_static.res") as Mesh
	var ab := m.get_aabb()
	var k := Vector3(5.2 / ab.size.x, 4.9 / ab.size.y, 11.6 / ab.size.z)
	var mi := MeshInstance3D.new()
	mi.name = "Model"
	mi.mesh = m
	mi.transform = at * Transform3D(Basis.from_scale(k), -Vector3(ab.get_center().x * k.x, ab.position.y * k.y, ab.get_center().z * k.z))
	for i in m.get_surface_count():
		var sm := m.surface_get_material(i) as StandardMaterial3D
		var d: StandardMaterial3D = null
		if sm.resource_name == "body grey" and paint.a > 0.0:
			d = sm.duplicate()
			d.albedo_color = paint
		if burned:
			if d == null:
				d = sm.duplicate()
			d.albedo_color = d.albedo_color.darkened(0.35)
			d.roughness = 0.95
			d.metallic = 0.0
			d.emission_enabled = false
		if d:
			mi.set_surface_override_material(i, d)
	_own(mi, parent)
	return mi


## Parked cars as the Rgsdev models (Oct 23, Rauel: the Basher Park lots
## "still are using old models ... could we have roof-racks on them and
## just put rails along the car"). The level keeps its own solid boxes, so
## driving over and round them is as before; the model is fitted over them
## (`size`: width, roof height, length; sitting on `p`, length along the
## car's local z), half of them parked facing the other way. Batched, one
## MultiMesh per model and paint: _rgs_cars_flush() draws them. The sedan
## takes the level's `paint`; the others keep their own colours.
## `rack`: a roof rack on a sedan, its two side bars grind rails (`rail_id`
## on the left one, "<id>_r" on the right; "car_rack_<n>" if empty).
const RGS_PARKED := ["sedan", "muscle", "sedan", "sports", "sedan", "muscle2", "roadster"]
## Each model's roof, as fractions of its length from the middle (front -).
const RGS_ROOF := {"sedan": Vector2(-0.1, 0.24), "muscle": Vector2(-0.09, 0.07), "muscle2": Vector2(-0.09, 0.07)}
const RGS_PAINTABLE := "res://assets/models/rgsdev/sedan_paintable.res"
var _rgs_q := {}
var _rgs_paint := {}
var _rgs_bars: Array = []
var _rgs_n := 0

func _rgs_car(node_name: String, p: Vector3, yaw: float, i: int, size: Vector3, paint: Color, parent: Node, rack := false, rail_id := "", display := "CAR ROOF RACK") -> void:
	var id: String = "sedan" if rack else RGS_PARKED[i % RGS_PARKED.size()]
	var m := load("res://assets/models/rgsdev/%s_static.res" % id) as Mesh
	var ab := m.get_aabb()
	var k := Vector3(size.x / ab.size.x, size.y / ab.size.y, size.z / ab.size.z)
	var b := Basis(Vector3.UP, yaw)
	var flip := -1.0 if i % 2 == 1 and not rack else 1.0   # (a rack's car matches its solid roof)
	var face := Basis(Vector3.UP, PI) if flip < 0.0 else Basis.IDENTITY
	var key := id
	if id == "sedan" and paint.a > 0.0:
		key = "sedan_paint"
		if not _rgs_paint.has(key):
			_rgs_paint[key] = []
		(_rgs_paint[key] as Array).append(paint)
	if not _rgs_q.has(key):
		_rgs_q[key] = []
	(_rgs_q[key] as Array).append(Transform3D(b * face * Basis.from_scale(k), p - b * face * Vector3(ab.get_center().x * k.x, ab.position.y * k.y, ab.get_center().z * k.z)))
	if not rack:
		return
	_rgs_n += 1
	# The rack: two bars along the roof on short feet, two cross bars.
	var roof: Vector2 = RGS_ROOF.get(id, Vector2(-0.1, 0.2))
	var z0 := minf(roof.x * flip, roof.y * flip) * size.z - 0.25
	var z1 := maxf(roof.x * flip, roof.y * flip) * size.z + 0.25
	var top := size.y
	var hx := size.x * 0.33
	var bar_y := top + 0.32
	var chrome := _mat(Color(0.82, 0.84, 0.88), 0.25, 0.85)
	for s: float in [-1.0, 1.0]:
		var rid := (rail_id if rail_id != "" else "car_rack_%d" % _rgs_n) + ("" if s < 0.0 else "_r")
		_stunt_rail(node_name + ("RackL" if s < 0.0 else "RackR"), rid, display, [p + b * Vector3(s * hx, bar_y, z0), p + b * Vector3(s * hx, bar_y, z1)], parent, top - 0.1, false, chrome, 0.09)
	for z: float in [z0 + 0.35, z1 - 0.35]:
		_rgs_bars.append(Transform3D(b * Basis.from_scale(Vector3(hx * 2.0 + 0.3, 0.1, 0.22)), p + b * Vector3(0, bar_y - 0.04, z)))


func _rgs_cars_flush(parent: Node) -> void:
	for key: String in _rgs_q:
		if key == "sedan_paint":
			# (One sedan for every colour: its grey body takes each car's own
			# colour from the MultiMesh; tools/rgsdev/make_paintable.gd.)
			_scatter("ParkedCars_sedan", load(RGS_PAINTABLE) as Mesh, null, _rgs_q[key], _rgs_paint[key], parent)
			continue
		_scatter("ParkedCars_" + key, load("res://assets/models/rgsdev/%s_static.res" % key) as Mesh, null, _rgs_q[key], [], parent)
	if not _rgs_bars.is_empty():
		_scatter("RackBars", _box(Vector3.ONE), _mat(Color(0.12, 0.12, 0.13), 0.5, 0.5), _rgs_bars, [], parent)
	_rgs_q.clear()
	_rgs_paint.clear()
	_rgs_bars.clear()


## A solid convex shape from its corner points (local), placed at `xf`.
func _hull_body(node_name: String, pts: PackedVector3Array, xf: Transform3D, mat: Material, parent: Node, surface := "concrete") -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = node_name
	sb.transform = xf
	sb.set_meta("surface", surface)
	var cs := CollisionShape3D.new()
	var shape := ConvexPolygonShape3D.new()
	shape.points = pts
	cs.shape = shape
	sb.add_child(cs)
	sb.add_child(_mi("Mesh", _hull_mesh(pts), mat))
	_own(sb, parent)
	return sb


## A low slab with chamfered edges you can roll over (parking islands,
## speed bumps): `size` = footprint x height x depth.
func _curb(node_name: String, center: Vector3, yaw: float, size: Vector3, mat: Material, parent: Node, chamfer := 0.8) -> StaticBody3D:
	var w := size.x * 0.5
	var d := size.z * 0.5
	var c := minf(chamfer, minf(w, d) * 0.9)
	var pts := PackedVector3Array([
		Vector3(-w, 0, -d), Vector3(w, 0, -d), Vector3(-w, 0, d), Vector3(w, 0, d),
		Vector3(-w + c, size.y, -d + c), Vector3(w - c, size.y, -d + c), Vector3(-w + c, size.y, d - c), Vector3(w - c, size.y, d - c)])
	return _hull_body(node_name, pts, Transform3D(Basis(Vector3.UP, yaw), center), mat, parent)


# ---------------------------------------------------------------- battle bits
## A Battlesville pickup ("health" / "turbo" / "weapon" / "special").
func _battle_pickup(kind: String, pos: Vector3, parent: Node, weapon := "") -> void:
	var a := Area3D.new()
	a.name = "Pickup_" + kind.capitalize()
	a.set_script(load("res://scripts/battle/battle_pickup.gd"))
	a.set("kind", kind)
	a.set("weapon", weapon)
	a.position = pos
	_own(a, parent)


## A protected corner spawn facing `facing` (flat).
func _battle_spawn(node_name: String, pos: Vector3, facing: Vector3, parent: Node) -> void:
	var f := Vector3(facing.x, 0, facing.z).normalized()
	var m := Marker3D.new()
	m.name = node_name
	m.transform = Transform3D(Basis(Vector3.UP, atan2(-f.x, -f.z)), pos + Vector3.UP * 0.6)
	m.add_to_group("battle_spawn", true)
	_own(m, parent)


## A hazard volume (see scripts/battle/battle_hazard.gd).
func _hazard(node_name: String, kind: String, center: Vector3, extent: Vector3, parent: Node, settings := {}) -> void:
	var a := Area3D.new()
	a.name = node_name
	a.set_script(load("res://scripts/battle/battle_hazard.gd"))
	a.set("kind", kind)
	a.set("extent", extent)
	for k in settings:
		a.set(k, settings[k])
	a.position = center
	_own(a, parent)


## A point on the AI's route graph, linked to the named others.
func _nav(id: String, pos: Vector3, links: Array, parent: Node) -> void:
	var m := Marker3D.new()
	m.name = "Nav_" + id
	m.position = pos
	m.set_meta("id", id)
	m.set_meta("links", PackedStringArray(links))
	m.add_to_group("battle_nav", true)
	_own(m, parent)


# ================================================================ city kit
## Quaternius' Downtown City Megakit buildings (CC0, Oct 22; assets/models/
## city_kit/, made ready by tools/city_kit/make_city_kit.gd), standing in
## front of a level's plain building boxes. The box stays (collision, cover,
## gaps, and what's seen from afar); up close the kit building is drawn just
## in front of the box's street face. The kit's front (+Z, doors and
## shopfronts) faces the street; it casts no shadow of its own (the box's
## does). Each costs about a dozen draws, and only within FACADE_NEAR.
const FACADE_KITS := ["Building_Large_2", "Building_Medium_2_001", "Building_Small_1"]
const FACADE_NEAR := 170.0
var _facade_cache := {}
var _facade_n := 0
## Night levels: the kit with its windows glowing (<name>_night.res).
var FACADE_NIGHT := false


func _facade_mesh(nm: String) -> Mesh:
	var key := nm + ("_night" if FACADE_NIGHT else "")
	if not _facade_cache.has(key):
		_facade_cache[key] = load("res://assets/models/city_kit/%s.res" % key)
	return _facade_cache[key]


## Kit buildings along a box's street face from a to b (ground level), its
## front facing `out`, the box `height` tall: as many as fit, side by side
## and centred, none much taller than the box (so nothing pops at the
## switch). Returns how many went in (0: the face was too narrow or low).
func _facade_row(a: Vector3, b: Vector3, out: Vector3, height: float, parent: Node, proud := 0.15) -> int:
	var along := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var length := along.length()
	if length < 1.0:
		return 0
	along /= length
	var z := Vector3(out.x, 0.0, out.z).normalized()
	var kb := Basis(Vector3.UP.cross(z).normalized(), Vector3.UP, z)
	var picks: Array = []
	var used := 0.0
	var k := _facade_n
	while true:
		var fit: Array = []
		for nm: String in FACADE_KITS:
			var ab := _facade_mesh(nm).get_aabb()
			if ab.size.x <= length - used - 0.2 and ab.end.y <= height + 4.0:
				fit.append(nm)
		if fit.is_empty():
			break
		var nm: String = fit[k % fit.size()]
		picks.append(nm)
		used += _facade_mesh(nm).get_aabb().size.x + 0.3
		k += 1
	if picks.is_empty():
		return 0
	var pos := (length - used + 0.3) * 0.5
	for nm: String in picks:
		var m := _facade_mesh(nm)
		var ab := m.get_aabb()
		var c := a + along * (pos + ab.size.x * 0.5) + z * proud
		c.y = a.y
		# (The kit's walls sit at about z = 0 with the windows set in to
		# -0.2; steps, door frames and lamps stick out to +2.3. So z = -0.3
		# goes on the box's face, not the outermost bit.)
		var o := c - kb.z * -0.3 - kb.x * (ab.position.x + ab.size.x * 0.5)
		var mi := MeshInstance3D.new()
		mi.name = "City%d" % _facade_n
		mi.mesh = m
		mi.transform = Transform3D(kb, o)
		mi.visibility_range_end = FACADE_NEAR
		mi.visibility_range_end_margin = 10.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_own(mi, parent)
		_facade_n += 1
		pos += ab.size.x + 0.3
	return picks.size()
