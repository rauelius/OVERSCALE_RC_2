extends "res://tools/arena_kit.gd"
## Basher Park's shared look (Oct 11, from Rauel's kit sheets: "Shared
## Basher Park kit" 1-4). A park builder extends this instead of
## arena_kit.gd and gets, on top of everything arena_kit does:
##
##   Materials   _bp_surface(name) - the kit's surfaces cut from the sheets
##               (assets/textures/basher/, made by make_textures.py there):
##               plywood, plywood_red, steel_side, steel, diamond, concrete,
##               concrete_worn, asphalt, grass, dirt, paint_red,
##               paint_yellow, hazard, checker, corrugated, container_blue /
##               _red / _green / _yellow. _bp_mat(texture, ...) for others.
##   Ground      _bp_ground(layers, parent) - floors that meet flush (one
##               plane, no lips between grass and road: Oct 11, the car
##               slipped drifting from grass onto the road).
##   Furniture   _bp_kicker / _bp_quarter_pipe / _bp_funbox / _bp_ledge /
##               _bp_container: arena_kit's pieces (same collision, same
##               grind edges) with plywood decks, blue-grey steel sides and
##               steel coping; _bp_dress(body) restyles any kit body.
##               Every grindable edge (arena_kit's _edge) gets a steel
##               coping strip so the lines read (BP_COPING), and every
##               _stunt_rail stands on red square posts with base plates.
##   Markers     _recovery draws the kit's green recovery pad; _pickup gives
##               the letters and laptops the kit-3 toy look (a child with
##               scripts/stunt/ba_pickup_look.gd); _bp_start_arch (the
##               checkered start arch), _bp_signature_gate (the chevron
##               gate at a signature rail's ends).
##   Dressing    _bp_cutout (an upright sprite: signs, props), _bp_cross
##               (crossed sprites: plants), _bp_barrier_line, _bp_tyres,
##               _bp_cones, _bp_lamps, _bp_far_hills; _bp_sky (a sky
##               panorama made from the concept art), _bp_env (grade).
## (No reflection probes: each viewport would hold a probe atlas, a few
## hundred MB in split screen. The glossy floors reflect the sky.)
## Batched pieces are collected as you build and drawn as one MultiMesh per
## look and parent: call _bp_flush() once at the end of _features().
## All names are prefixed _bp_ / BP_ so the parks' own helpers don't clash.

const BP_DIR := "res://assets/textures/basher/%s.png"
## A steel strip along every grindable edge (kickers' sides and lips,
## ledges, container tops...): the lines you can grind, readable.
var BP_COPING := true
## The coping strip: width and height (metres, in the parent's units).
var BP_COPING_SIZE := Vector2(0.16, 0.12)

## Batched pieces all go under this node when it's set (fewer draws: one
## MultiMesh per look for the whole park). Only for a park whose groups are
## plain (untransformed) Node3Ds under it - set it to the park's top group.
var BP_BATCH_ROOT: Node = null

var _bp_tex_cache := {}
var _bp_mat_cache := {}
var _bp_batches := {}     # key -> [mesh, material, parent, transforms, colors, shadows]

## The kit's surfaces: texture, metres per repeat, roughness, metallic, tint.
const BP_SURFACES := {
	"plywood": ["bp_plywood", 4.0, 0.5, 0.0, Color(1.0, 0.9, 0.8)],
	"plywood_red": ["bp_plywood_red", 3.0, 0.55, 0.0, Color.WHITE],
	"steel_side": ["bp_steel_side", 3.0, 0.42, 0.45, Color(1.1, 1.15, 1.25)],
	"steel": ["bp_steel", 2.0, 0.26, 0.85, Color(1.05, 1.05, 1.05)],
	"diamond": ["bp_diamond", 2.0, 0.34, 0.75, Color.WHITE],
	"concrete": ["bp_concrete", 6.0, 0.55, 0.0, Color.WHITE],
	"concrete_worn": ["bp_concrete_worn", 8.0, 0.65, 0.0, Color.WHITE],
	"asphalt": ["bp_asphalt", 5.0, 0.7, 0.0, Color(1.15, 1.15, 1.15)],
	"grass": ["bp_grass", 4.0, 0.95, 0.0, Color(0.95, 1.0, 0.9)],
	"dirt": ["bp_dirt", 6.0, 0.95, 0.0, Color.WHITE],
	"paint_red": ["bp_paint_red", 2.0, 0.45, 0.1, Color.WHITE],
	"paint_yellow": ["bp_paint_yellow", 2.0, 0.45, 0.1, Color(1.1, 1.1, 1.1)],
	"hazard": ["bp_hazard", 2.0, 0.5, 0.05, Color.WHITE],
	"checker": ["bp_checker", 4.0, 0.6, 0.0, Color.WHITE],
	"corrugated": ["bp_corrugated", 4.0, 0.38, 0.55, Color.WHITE],
	"container_blue": ["bp_container_blue", 4.0, 0.55, 0.3, Color.WHITE],
	"container_red": ["bp_container_red", 4.0, 0.55, 0.3, Color.WHITE],
	"container_green": ["bp_container_green", 4.0, 0.55, 0.3, Color.WHITE],
	"container_yellow": ["bp_container_yellow", 4.0, 0.55, 0.3, Color.WHITE],
}


# ================================================================ materials
func _bp_tex(name: String) -> Texture2D:
	if not _bp_tex_cache.has(name):
		var p := BP_DIR % name
		_bp_tex_cache[name] = load(p) if ResourceLoader.exists(p) else null
	return _bp_tex_cache[name] as Texture2D


## A material with one of the kit's textures, tinted. tile > 0: triplanar,
## one repeat every `tile` metres (`world`: in world space, so floors line
## up; else in the object's own space, so a turned box keeps its pattern).
## tile == 0: the mesh's own UVs. Cached: the same arguments share one.
func _bp_mat(tex: String, tint := Color.WHITE, tile := 4.0, rough := 0.8, metal := 0.0, world := true, emit := 0.0) -> StandardMaterial3D:
	var key := "%s|%s|%.3f|%.3f|%.3f|%s|%.2f" % [tex, tint, tile, rough, metal, world, emit]
	if _bp_mat_cache.has(key):
		return _bp_mat_cache[key] as StandardMaterial3D
	# (a tint over 1 brightens the texture: the swatches are a little dark)
	var m := _mat(tint, rough, metal)
	var t := _bp_tex(tex)
	if t:
		m.albedo_texture = t
		if tile > 0.0:
			m.uv1_triplanar = true
			m.uv1_world_triplanar = world
			m.uv1_scale = Vector3.ONE / tile
			m.uv1_triplanar_sharpness = 4.0
	if emit > 0.0:
		m.emission_enabled = true
		m.emission_texture = t
		m.emission = Color(1, 1, 1)
		m.emission_energy_multiplier = emit
	_bp_mat_cache[key] = m
	return m


## One of the kit's named surfaces (BP_SURFACES). `tile` < 0: its own
## scale; 0: the mesh's UVs (_bp_dress makes them in metres / tile).
## `gloss` >= 0 overrides the roughness (wet apron, polished floors).
func _bp_surface(name: String, tile := -1.0, gloss := -1.0, world := true, tint := Color(-1, 0, 0)) -> StandardMaterial3D:
	var s: Array = BP_SURFACES.get(name, BP_SURFACES["concrete"])
	var tl: float = float(s[1]) if tile < 0.0 else tile
	var rough: float = float(s[2]) if gloss < 0.0 else gloss
	var col: Color = s[4] if tint.r < 0.0 else tint
	return _bp_mat(String(s[0]), col, tl, rough, float(s[3]), world)


## An unshaded cut-out material (sprites, signs, decals): alpha scissor,
## both sides.
func _bp_sprite_mat(tex: String, shaded := true, emit := 0.0) -> StandardMaterial3D:
	var key := "sprite|%s|%s|%.2f" % [tex, shaded, emit]
	if _bp_mat_cache.has(key):
		return _bp_mat_cache[key] as StandardMaterial3D
	var m := StandardMaterial3D.new()
	m.albedo_texture = _bp_tex(tex)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.7
	if not shaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if emit > 0.0:
		m.emission_enabled = true
		m.emission_texture = m.albedo_texture
		m.emission = Color(1, 1, 1)
		m.emission_energy_multiplier = emit
	_bp_mat_cache[key] = m
	return m


## The size of a kit texture (pixels), for aspect ratios.
func _bp_tex_size(tex: String) -> Vector2:
	var t := _bp_tex(tex)
	return Vector2(t.get_width(), t.get_height()) if t else Vector2(1, 1)


# ================================================================ batching
## Adds one transform to a batched look (drawn as one MultiMesh per mesh,
## material and parent at _bp_flush).
func _bp_put(mesh: Mesh, mat: Material, parent: Node, xf: Transform3D, color := Color.WHITE, shadows := true) -> void:
	if BP_BATCH_ROOT != null:
		parent = BP_BATCH_ROOT
	var key := "%d|%d|%d|%s" % [mesh.get_instance_id(), mat.get_instance_id(), parent.get_instance_id(), shadows]
	if not _bp_batches.has(key):
		_bp_batches[key] = [mesh, mat, parent, [], [], shadows]
	var e: Array = _bp_batches[key]
	(e[3] as Array).append(xf)
	(e[4] as Array).append(color)


var _bp_unit := {}
## Shared unit meshes ("box", "cyl8", "cyl16", "quad", "sphere") for _bp_put.
func _bp_unit_mesh(kind: String) -> Mesh:
	if not _bp_unit.has(kind):
		var m: Mesh
		match kind:
			"box":
				m = _box(Vector3.ONE)
			"cyl8":
				m = _cyl(0.5, 1.0, -1.0, 8)
			"cyl16":
				m = _cyl(0.5, 1.0, -1.0, 16)
			"sphere":
				m = _sphere(0.5, 10)
			"torus":
				var t := TorusMesh.new()
				t.inner_radius = 0.28
				t.outer_radius = 0.5
				t.rings = 14
				t.ring_segments = 8
				m = t
			_:
				var q := QuadMesh.new()
				q.size = Vector2.ONE
				q.center_offset = Vector3(0, 0.5, 0)   # (stands on its base)
				m = q
		_bp_unit[kind] = m
	return _bp_unit[kind] as Mesh


## A box from its centre and size (turned by b), batched.
func _bp_box(mat: Material, parent: Node, c: Vector3, size: Vector3, b := Basis.IDENTITY, shadows := true) -> void:
	_bp_put(_bp_unit_mesh("box"), mat, parent, Transform3D(b * Basis.from_scale(size), c), Color.WHITE, shadows)


## A bar from a to b (`w` x `h` section), batched (coping, frames, trusses).
func _bp_bar(mat: Material, parent: Node, a: Vector3, b: Vector3, w: float, h: float, up := Vector3.UP, shadows := true) -> void:
	var d := b - a
	var ln := d.length()
	if ln < 0.01:
		return
	var z := d / ln
	var x := up.cross(z)
	if x.length() < 0.01:
		x = Vector3.RIGHT.cross(z)
	x = x.normalized()
	var y := z.cross(x).normalized()
	_bp_put(_bp_unit_mesh("box"), mat, parent, Transform3D(Basis(x * w, y * h, z * ln), (a + b) * 0.5), Color.WHITE, shadows)


## Draws everything batched so far. Call once, at the end of _features().
func _bp_flush() -> void:
	var i := 0
	for key: String in _bp_batches:
		var e: Array = _bp_batches[key]
		var cols: Array = e[4]
		var plain := true
		for c: Color in cols:
			if c != Color.WHITE:
				plain = false
				break
		_scatter("BP%d" % i, e[0], e[1], e[3], [] if plain else cols, e[2], bool(e[5]))
		i += 1
	_bp_batches.clear()


# ================================================================ ground
## The park's ground as one flush plane (Oct 11, Rauel: drifting from grass
## onto the road made the car slip - the floors were boxes a few cm apart
## in height, a little lip at every change). `layers`: [name, area,
## material, surface] lowest first; area is a Rect2, a PackedVector2Array
## (an x/z outline, any shape) or an Array of those (pieces of one layer
## that don't overlap each other). A later layer cuts its area out of the
## ones below, so
## nothing overlaps: one StaticBody per layer (convex prisms `thick` deep,
## their tops at `y`) and one mesh of its top. Returns name -> body.
func _bp_ground(layers: Array, parent: Node, y := 0.0, thick := 2.0) -> Dictionary:
	var polys: Array = []   # per layer: its outlines
	for L: Array in layers:
		var areas: Array = L[1] if L[1] is Array else [L[1]]
		var ps: Array = []
		for a: Variant in areas:
			ps.append(_bp_poly(a))
		polys.append(ps)
	var out := {}
	for i in layers.size():
		var pieces: Array = (polys[i] as Array).duplicate()
		for j in range(i + 1, layers.size()):
			for cut: PackedVector2Array in polys[j]:
				var next: Array = []
				for p: PackedVector2Array in pieces:
					next.append_array(_bp_clip(p, cut))
				pieces = next
		if pieces.is_empty():
			continue
		var L: Array = layers[i]
		out[L[0]] = _bp_slab(String(L[0]), pieces, y, thick, L[2], parent, String(L[3]))
	return out


## A rect or outline as a counter-clockwise outline.
func _bp_poly(area: Variant) -> PackedVector2Array:
	var p := PackedVector2Array()
	if area is Rect2:
		var r: Rect2 = area
		p = PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	else:
		p = area as PackedVector2Array
	if Geometry2D.is_polygon_clockwise(p):
		p.reverse()
	return p


## a minus b, as outlines without holes (a hole is avoided by cutting a in
## two through b first).
func _bp_clip(a: PackedVector2Array, b: PackedVector2Array) -> Array:
	if Geometry2D.intersect_polygons(a, b).is_empty():
		return [a]
	var res: Array = Geometry2D.clip_polygons(a, b)
	var holes := false
	for r: PackedVector2Array in res:
		if Geometry2D.is_polygon_clockwise(r):
			holes = true
	if not holes:
		return res
	var cx := 0.0
	for v in b:
		cx += v.x
	cx /= float(b.size())
	var lo := INF
	var hi := -INF
	for v in a:
		lo = minf(lo, v.y)
		hi = maxf(hi, v.y)
	var big := 1e5
	var halves: Array = []
	for half: PackedVector2Array in [PackedVector2Array([Vector2(-big, lo - 1), Vector2(cx, lo - 1), Vector2(cx, hi + 1), Vector2(-big, hi + 1)]),
			PackedVector2Array([Vector2(cx, lo - 1), Vector2(big, lo - 1), Vector2(big, hi + 1), Vector2(cx, hi + 1)])]:
		for part: PackedVector2Array in Geometry2D.intersect_polygons(a, half):
			halves.append(part)
	var out: Array = []
	for h: PackedVector2Array in halves:
		for r: PackedVector2Array in Geometry2D.clip_polygons(h, b):
			if not Geometry2D.is_polygon_clockwise(r):
				out.append(r)
	return out


## One body of flat outlines: a convex prism per convex piece, one mesh of
## the tops (UVs = x, z in metres).
func _bp_slab(node_name: String, outlines: Array, y: float, thick: float, mat: Material, parent: Node, surface: String) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = node_name
	if surface != "":
		sb.set_meta("surface", surface)
	_own(sb, parent)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris := 0
	for o: PackedVector2Array in outlines:
		for cv: PackedVector2Array in Geometry2D.decompose_polygon_in_convex(o):
			if cv.size() < 3:
				continue
			var pts := PackedVector3Array()
			for v in cv:
				pts.append(Vector3(v.x, y, v.y))
				pts.append(Vector3(v.x, y - thick, v.y))
			var cs := CollisionShape3D.new()
			var shape := ConvexPolygonShape3D.new()
			shape.points = pts
			cs.shape = shape
			sb.add_child(cs)
			cs.owner = _root
		var idx := Geometry2D.triangulate_polygon(o)
		for k in range(0, idx.size(), 3):
			var a := Vector3(o[idx[k]].x, y, o[idx[k]].y)
			var b := Vector3(o[idx[k + 1]].x, y, o[idx[k + 1]].y)
			var c := Vector3(o[idx[k + 2]].x, y, o[idx[k + 2]].y)
			var tri := [a, b, c] if (c - a).cross(b - a).dot(Vector3.UP) > 0.0 else [a, c, b]
			for v: Vector3 in tri:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(v.x, v.z))
				st.add_vertex(v)
			tris += 1
	if tris > 0:
		st.generate_tangents()
		var mi := _mi("Mesh", st.commit(), mat)
		sb.add_child(mi)
		mi.owner = _root
	return sb


# ================================================================ dressing kit bodies
## Restyles a body built by _kicker / _quarter_pipe / _hull_body: its "Mesh"
## is split into the riding surface (`deck`) and the frame (`frame`: the
## sides, the back and underneath), with UVs in units of `tile` metres
## (u across, v up the ride). The materials want tile 0 (_bp_surface(name,
## 0.0)). Collision and grind edges are untouched.
func _bp_dress(body: StaticBody3D, deck: Material, frame: Material, tile := 4.0, both_sides := false) -> void:
	var mi := body.get_node_or_null("Mesh") as MeshInstance3D
	if mi == null or mi.mesh == null:
		return
	var arrays := mi.mesh.surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX] if arrays[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
	var nrms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL] if arrays[Mesh.ARRAY_NORMAL] != null else PackedVector3Array()
	var n_tri := (idx.size() if not idx.is_empty() else verts.size()) / 3
	var sd := SurfaceTool.new()
	sd.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sf := SurfaceTool.new()
	sf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nd := 0
	var nf := 0
	for t in n_tri:
		var ids := [t * 3, t * 3 + 1, t * 3 + 2]
		if not idx.is_empty():
			ids = [idx[t * 3], idx[t * 3 + 1], idx[t * 3 + 2]]
		var a: Vector3 = verts[ids[0]]
		var b: Vector3 = verts[ids[1]]
		var c: Vector3 = verts[ids[2]]
		var fn := (c - a).cross(b - a)
		if fn.length() < 1e-6:
			continue
		fn = fn.normalized()
		if not nrms.is_empty():
			var sn: Vector3 = nrms[ids[0]] + nrms[ids[1]] + nrms[ids[2]]
			if sn.length() > 0.01:
				fn = sn.normalized()
		var is_frame := absf(fn.x) > 0.7 or fn.z < -0.7 or fn.y < -0.7
		var st := sf if is_frame else sd
		for k in 3:
			var v: Vector3 = verts[ids[k]]
			var n: Vector3 = nrms[ids[k]] if not nrms.is_empty() else fn
			var uv: Vector2
			if not is_frame:
				uv = Vector2(v.x, v.y - v.z) / tile
			elif absf(fn.x) > 0.7:
				uv = Vector2(-v.z * signf(fn.x), v.y) / tile
			elif fn.y < -0.7:
				uv = Vector2(v.x, v.z) / tile
			else:
				uv = Vector2(v.x, v.y) / tile
			st.set_normal(n)
			st.set_uv(uv)
			st.add_vertex(v)
		if is_frame:
			nf += 1
		else:
			nd += 1
	var mesh := ArrayMesh.new()
	for pair: Array in [[sd, nd, deck], [sf, nf, frame]]:
		if int(pair[1]) == 0:
			continue
		var s: SurfaceTool = pair[0]
		s.generate_tangents()
		s.commit(mesh)
		var m: Material = pair[2]
		if both_sides and m is BaseMaterial3D:
			var key := "both|%d" % m.get_instance_id()
			if not _bp_mat_cache.has(key):
				var m2 := (m as BaseMaterial3D).duplicate() as BaseMaterial3D
				m2.cull_mode = BaseMaterial3D.CULL_DISABLED
				_bp_mat_cache[key] = m2
			m = _bp_mat_cache[key]
		mesh.surface_set_material(mesh.get_surface_count() - 1, m)
	mi.mesh = mesh
	mi.material_override = null


## A kicker in the kit's look (arena_kit's _kicker, same arguments after
## `parent`): a plywood (or `deck`) ride, steel sides, a diamond-plate
## transition plate at its foot.
func _bp_kicker(node_name: String, at: Vector3, yaw: float, length: float, width: float, height: float, parent: Node, top := 0.0, surface := "wood", deck := "plywood", frame := "steel_side") -> StaticBody3D:
	var sb := _kicker(node_name, at, yaw, length, width, height, _bp_surface(deck, 0.0), parent, top, surface)
	_bp_dress(sb, _bp_surface(deck, 0.0), _bp_surface(frame, 0.0), maxf(2.0, minf(4.0, width)))
	var b := Basis(Vector3.UP, yaw)
	var plate := minf(0.8, length * 0.1)
	var ang := atan2(height, length)
	_bp_box(_bp_surface("diamond", 1.5), parent, at + b * Vector3(0, plate * 0.5 * tan(ang) + 0.012, -plate * 0.5), Vector3(width + 0.02, 0.03, plate / cos(ang)), b * Basis(Vector3.RIGHT, ang))
	return sb


## A quarter pipe in the kit's look (arena_kit's _quarter_pipe; returns the
## same [body, lip a, lip b, outward]): plywood ride, steel sides, the
## coping in steel.
func _bp_quarter_pipe(node_name: String, at: Vector3, yaw: float, radius: float, length: float, parent: Node, end_deg := 78.0, deck_depth := 4.0, surface := "wood", deck := "plywood", frame := "steel_side") -> Array:
	var before := parent.get_child_count()
	var res := _quarter_pipe(node_name, at, yaw, radius, length, _bp_surface(deck, 0.0), parent, end_deg, deck_depth, surface)
	_bp_dress(res[0] as StaticBody3D, _bp_surface(deck, 0.0), _bp_surface(frame, 0.0), 4.0, true)
	for i in range(before, parent.get_child_count()):
		var c := parent.get_child(i)
		if c is MultiMeshInstance3D and String(c.name).begins_with("Coping"):
			(c as MultiMeshInstance3D).material_override = _bp_surface("steel")
	return res


## A funbox: a kicker up, a flat table, a kicker down (`size` = width,
## height, table length), centred at `c` along `yaw`.
func _bp_funbox(node_name: String, c: Vector3, yaw: float, size: Vector3, ramp_len: float, parent: Node, surface := "wood") -> void:
	var b := Basis(Vector3.UP, yaw)
	var half := size.z * 0.5 + ramp_len
	_bp_kicker(node_name + "Up", c + b * Vector3(0, 0, half), yaw, ramp_len, size.x, size.y, parent, size.z, surface)
	_bp_kicker(node_name + "Down", c + b * Vector3(0, 0, -half), yaw + PI, ramp_len, size.x, size.y, parent, 0.0, surface)


## A grind ledge from a to b (on the floor): `kind` "concrete" (steel
## coping), "red" or "yellow" (painted, kit 2). Its two top edges grind.
func _bp_ledge(node_name: String, a: Vector3, b: Vector3, height: float, width: float, parent: Node, kind := "concrete") -> StaticBody3D:
	var d := b - a
	var flat := Vector3(d.x, 0, d.z)
	var bs := Basis.looking_at(flat.normalized(), Vector3.UP)
	var ln := flat.length()
	var mat: Material = _bp_surface("concrete_worn", 2.0, -1.0, false)
	if kind == "red":
		mat = _bp_surface("paint_red", 2.0, -1.0, false)
	elif kind == "yellow":
		mat = _bp_surface("paint_yellow", 2.0, -1.0, false)
	var sb := _solid_box(node_name, Vector3(width, height, ln), Transform3D(bs, (a + b) * 0.5 + Vector3.UP * height * 0.5), mat, parent, "concrete")
	var xf := Transform3D(bs, (a + b) * 0.5)
	for s: float in [-1.0, 1.0]:
		_edge(Vector3(s * width * 0.5, height, ln * 0.5), Vector3(s * width * 0.5, height, -ln * 0.5), xf, "LEDGE", parent)
	return sb


## A container (arena_kit's _container: same collision and top edges) in
## the kit's corrugated look: `tex` one of the container_* surfaces, dark
## corner posts and rails.
func _bp_container(node_name: String, center: Vector3, yaw: float, size: Vector3, tex: String, parent: Node) -> StaticBody3D:
	var b := Basis(Vector3.UP, yaw)
	var sb := _solid_box(node_name, size, Transform3D(b, center), _bp_surface(tex, 3.0, -1.0, false), parent, "metal")
	var hx := size.x * 0.5
	var hy := size.y * 0.5
	var hz := size.z * 0.5
	var frame := _mat(Color(0.18, 0.18, 0.2), 0.5, 0.6)
	if not _bp_mat_cache.has("frame"):
		_bp_mat_cache["frame"] = frame
	frame = _bp_mat_cache["frame"]
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_bp_box(frame, parent, center + b * Vector3(sx * (hx - 0.12), 0, sz * (hz - 0.12)), Vector3(0.3, size.y + 0.02, 0.3), b)
		for sy: float in [-1.0, 1.0]:
			_bp_box(frame, parent, center + b * Vector3(sx * (hx - 0.1), sy * (hy - 0.12), 0), Vector3(0.24, 0.26, size.z + 0.02), b)
	var cx := Transform3D(b, center)
	for s: float in [-1.0, 1.0]:
		_edge(Vector3(-hx, hy, s * hz), Vector3(hx, hy, s * hz), cx, "LEDGE", parent)
		_edge(Vector3(s * hx, hy, -hz), Vector3(s * hx, hy, hz), cx, "LEDGE", parent)
	return sb


# ================================================================ coping, rails
var _bp_no_coping := 0

## (arena_kit) Every grindable edge also gets the kit's steel coping strip.
func _edge_path(pts: Array, xf: Transform3D, display: String, parent: Node) -> void:
	super(pts, xf, display, parent)
	if not EDGE_RAILS or not BP_COPING or _bp_no_coping > 0 or pts.size() < 2:
		return
	var steel := _bp_surface("steel")
	for i in pts.size() - 1:
		var a: Vector3 = xf * (pts[i] as Vector3)
		var b: Vector3 = xf * (pts[i + 1] as Vector3)
		var d := b - a
		if d.length() < 0.05:
			continue
		var ext := d.normalized() * BP_COPING_SIZE.x * 0.5
		_bp_bar(steel, parent, a - ext - Vector3.UP * BP_COPING_SIZE.y * 0.3, b + ext - Vector3.UP * BP_COPING_SIZE.y * 0.3, BP_COPING_SIZE.x, BP_COPING_SIZE.y)


## (arena_kit, Basher look) A stunt rail: the tube in scratched steel (or
## `mat`), on red square posts with steel base plates down to `ground`
## (none: INF); a signature rail gets the chevron gates at its ends.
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
	var m: Material = mat if mat else (_bp_mat("bp_paint_yellow", Color(1.1, 1.05, 0.9), 1.5, 0.35, 0.3) if signature else _bp_surface("steel", 1.5))
	_tube(node_name + "Tube", pts, r, m, parent)
	if ground != INF:
		var f := ground
		_bp_rail_posts(pts, func(_p: Vector3) -> float: return f, parent, 5.0, r)
	if signature:
		var ln := c.get_baked_length()
		for e: Array in [[0.0, 1.0], [ln, -1.0]]:
			var p0 := c.sample_baked(float(e[0]))
			var p1 := c.sample_baked(clampf(float(e[0]) + float(e[1]) * 1.0, 0.0, ln))
			_bp_signature_gate(p0, (p1 - p0) * float(e[1]), (ground if ground != INF else p0.y - 1.3), parent)
	return path


## Red square posts with base plates under a rail's points, every `every`
## metres, down to floor_y(point) (a Callable(Vector3) -> float).
func _bp_rail_posts(pts: Array, floor_y: Callable, parent: Node, every := 5.0, r := 0.12) -> void:
	var c := Curve3D.new()
	for p: Vector3 in pts:
		c.add_point(p)
	var ln := c.get_baked_length()
	var n := maxi(2, int(ln / every) + 1)
	var red := _bp_surface("paint_red", 1.0)
	var plate := _mat(Color(0.3, 0.3, 0.32), 0.45, 0.7)
	if not _bp_mat_cache.has("plate"):
		_bp_mat_cache["plate"] = plate
	plate = _bp_mat_cache["plate"]
	var w := maxf(r * 1.4, 0.14)
	for k in n:
		var p := c.sample_baked(ln * float(k) / float(n - 1))
		var fy: float = floor_y.call(p)
		var h := p.y - fy - r * 0.5
		if h > 0.25:
			_bp_box(red, parent, Vector3(p.x, fy + h * 0.5, p.z), Vector3(w, h, w))
			_bp_box(plate, parent, Vector3(p.x, fy + 0.03, p.z), Vector3(w * 3.2, 0.06, w * 3.2))


## The kit's chevron gate (kit 3: the signature marker) at a signature
## rail's end `at`, the rail heading `along`: two posts either side and the
## glowing chevron board over the rail. The posts are solid.
func _bp_signature_gate(at: Vector3, along: Vector3, ground_y: float, parent: Node) -> void:
	var f := Vector3(along.x, 0, along.z).normalized()
	var side := Vector3.UP.cross(f).normalized()
	var w := 5.2
	# (the sprite's posts stand at 18% and 85% of its width; it's square)
	var wq := w / 0.67
	var mi := _mi("SignatureGate", _bp_unit_mesh("quad"), _bp_sprite_mat("bp_chevron_marker", true, 0.6),
		Transform3D(Basis.looking_at(-f, Vector3.UP) * Basis.from_scale(Vector3(wq, wq, 1.0)), Vector3(at.x, ground_y, at.z) - side * w * 0.02))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(mi, parent)
	for s: float in [-1.0, 1.0]:
		var sb := StaticBody3D.new()
		sb.name = "GatePost"
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 0.25
		cyl.height = wq * 0.75
		cs.shape = cyl
		sb.add_child(cs)
		sb.position = Vector3(at.x, ground_y + wq * 0.375, at.z) + side * s * w * 0.5
		_own(sb, parent)


# ================================================================ markers
## (arena_kit, Basher look) A recovery spot: the kit's green pad.
func _recovery(node_name: String, pos: Vector3, yaw: float, parent: Node) -> void:
	var m := Marker3D.new()
	m.name = node_name
	m.transform = Transform3D(Basis(Vector3.UP, yaw), pos + Vector3.UP * 0.6)
	m.add_to_group("stunt_recovery", true)
	_own(m, parent)
	var q := PlaneMesh.new()
	q.size = Vector2(4.6, 4.6)
	var pad := _mi("Pad", q, _bp_sprite_mat("bp_recovery_pad", true, 0.35), Transform3D(Basis(Vector3.UP, yaw), pos + Vector3.UP * 0.035))
	pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(pad, parent)


## (arena_kit, Basher look) A letter or laptop: the kit-3 toy look, drawn by
## a child (scripts/stunt/ba_pickup_look.gd) over the pickup's own model.
func _pickup(kind: String, value: String, pos: Vector3, parent: Node) -> void:
	super(kind, value, pos, parent)
	var a := parent.get_child(parent.get_child_count() - 1)
	var look := Node3D.new()
	look.name = "Look"
	look.set_script(load("res://scripts/stunt/ba_pickup_look.gd"))
	a.add_child(look)
	look.owner = _root


## The kit's checkered start arch over the start: `xf` the start (its -z the
## way you set off), `width` between the posts, the banner `clear` above the
## floor. Posts solid.
func _bp_start_arch(xf: Transform3D, width: float, parent: Node, clear := 3.6) -> void:
	var b := Basis(Vector3.UP, xf.basis.get_euler().y)
	var base := xf.origin
	var post := _mat(Color(0.16, 0.17, 0.19), 0.45, 0.6)
	var orange := _mat(Color(1.0, 0.55, 0.1), 0.5, 0.2)
	var lamp := _mat(Color(1.0, 0.85, 0.35), 0.3, 0.0, 4.0)
	var h := clear + 1.4
	for s: float in [-1.0, 1.0]:
		var p := base + b * Vector3(s * width * 0.5, 0, 0)
		_solid_cyl("ArchPost", 0.22, h, p + Vector3.UP * h * 0.5, post, parent)
		_own(_mi("ArchFoot", _cyl(0.55, 0.5, 0.35, 12), orange, Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.25)), parent)
		for k in 2:
			_own(_mi("ArchBand", _cyl(0.27, 0.2, -1.0, 12), orange, Transform3D(Basis.IDENTITY, p + Vector3.UP * (clear - 0.2 + k * 1.3))), parent)
		_own(_mi("ArchLamp", _sphere(0.42, 12), lamp, Transform3D(Basis.IDENTITY, p + Vector3.UP * (h + 0.3))), parent)
	var q := QuadMesh.new()
	q.size = Vector2(width - 0.5, 1.2)
	var flag := _mi("ArchBanner", q, _bp_mat("bp_checker_flag", Color.WHITE, 0.0, 0.7), Transform3D(b, base + Vector3.UP * (clear + 0.6)))
	(flag.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	_own(flag, parent)


# ================================================================ dressing
## An upright cut-out (a sign, a prop drawn on a sheet) `height` tall with
## its base at `pos`, facing `facing`. `solid`: a thin backing board you
## can't drive through (and that covers its back).
func _bp_cutout(tex: String, pos: Vector3, facing: Vector3, height: float, parent: Node, solid := false, emit := 0.0) -> void:
	var sz := _bp_tex_size(tex)
	var w := height * sz.x / sz.y
	var f := Vector3(facing.x, 0, facing.z).normalized()
	var b := Basis.looking_at(-f, Vector3.UP)
	_bp_put(_bp_unit_mesh("quad"), _bp_sprite_mat(tex, true, emit), parent, Transform3D(b * Basis.from_scale(Vector3(w, height, 1)), pos), Color.WHITE, true)
	if solid:
		var back := _mat(Color(0.22, 0.22, 0.24), 0.6, 0.4)
		if not _bp_mat_cache.has("back"):
			_bp_mat_cache["back"] = back
		_solid_box("SignBack", Vector3(w * 0.9, height * 0.8, 0.12), Transform3D(b, pos + Vector3.UP * height * 0.42 - f * 0.08), _bp_mat_cache["back"], parent)


## A plant (or any bush-like sprite): two crossed upright cut-outs.
func _bp_cross(tex: String, pos: Vector3, height: float, parent: Node, yaw := 0.0) -> void:
	var sz := _bp_tex_size(tex)
	var w := height * sz.x / sz.y
	for k in 2:
		var b := Basis(Vector3.UP, yaw + k * PI * 0.5)
		_bp_put(_bp_unit_mesh("quad"), _bp_sprite_mat(tex), parent, Transform3D(b * Basis.from_scale(Vector3(w, height, 1)), pos), Color.WHITE, false)


var _bp_barrier_mesh: ArrayMesh = null
## A row of red and white water-filled barriers (the airport art's course
## edges) from a to b: one solid body, the barriers batched.
func _bp_barrier_line(node_name: String, a: Vector3, b: Vector3, parent: Node, h := 1.0) -> void:
	var d := b - a
	var ln := Vector2(d.x, d.z).length()
	if ln < 1.0:
		return
	var bs := Basis.looking_at(Vector3(d.x, 0, d.z).normalized(), Vector3.UP)
	var sb := StaticBody3D.new()
	sb.name = node_name
	sb.set_meta("surface", "plastic")
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.9, h, ln)
	cs.shape = box
	sb.add_child(cs)
	sb.transform = Transform3D(bs, (a + b) * 0.5 + Vector3.UP * h * 0.5)
	_own(sb, parent)
	if _bp_barrier_mesh == null:
		var pts := PackedVector3Array([Vector3(-0.45, 0, -0.5), Vector3(0.45, 0, -0.5), Vector3(-0.45, 0, 0.5), Vector3(0.45, 0, 0.5),
			Vector3(-0.2, 1, -0.5), Vector3(0.2, 1, -0.5), Vector3(-0.2, 1, 0.5), Vector3(0.2, 1, 0.5)])
		_bp_barrier_mesh = _hull_mesh(pts)
	var mat := _vertex_color_mat(0.45)
	if not _bp_mat_cache.has("vcol"):
		_bp_mat_cache["vcol"] = mat
	var n := int(ln / 2.0)
	for i in n:
		var p := a.lerp(b, (i + 0.5) / float(n))
		var col := Color(0.86, 0.12, 0.12) if i % 2 == 0 else Color(0.95, 0.95, 0.93)
		_bp_put(_bp_barrier_mesh, _bp_mat_cache["vcol"], parent, Transform3D(bs * Basis.from_scale(Vector3(1.0, h, ln / n - 0.08)), Vector3(p.x, a.y, p.z)), col)


## A stack of tyres (solid), `n` high.
func _bp_tyres(pos: Vector3, n: int, parent: Node, r := 0.6) -> void:
	if not _bp_mat_cache.has("tyre"):
		_bp_mat_cache["tyre"] = _mat(Color(0.08, 0.08, 0.09), 0.85)
	var sb := _solid_cyl("Tyres", r, n * r * 0.6, pos + Vector3.UP * n * r * 0.3, _bp_mat_cache["tyre"], parent)
	var plain := sb.get_node("Mesh")
	sb.remove_child(plain)
	plain.free()
	for k in n:
		_bp_put(_bp_unit_mesh("torus"), _bp_mat_cache["tyre"], parent, Transform3D(Basis(Vector3.UP, k * 0.7).scaled(Vector3(r * 2.0, r * 1.4, r * 2.0)), pos + Vector3.UP * (k * r * 0.6 + r * 0.3)))
	_bp_put(_bp_unit_mesh("cyl16"), _bp_mat_cache["tyre"], parent, Transform3D(Basis.from_scale(Vector3(r * 1.25, n * r * 0.6, r * 1.25)), pos + Vector3.UP * n * r * 0.3))


## Traffic cones (looks only: little, you knock through them) at points.
func _bp_cones(pts: Array, parent: Node, h := 0.9) -> void:
	if not _bp_mat_cache.has("cone"):
		_bp_mat_cache["cone"] = _mat(Color(1.0, 0.42, 0.08), 0.55, 0.0, 0.25)
		_bp_mat_cache["cone_band"] = _mat(Color(0.96, 0.96, 0.94), 0.5)
		_bp_unit["cone"] = _cyl(0.06, 1.0, 0.5, 10)
	for p: Vector3 in pts:
		_bp_put(_bp_unit["cone"], _bp_mat_cache["cone"], parent, Transform3D(Basis.from_scale(Vector3(h * 0.5, h, h * 0.5)), p + Vector3.UP * h * 0.5))
		_bp_put(_bp_unit_mesh("box"), _bp_mat_cache["cone"], parent, Transform3D(Basis.from_scale(Vector3(h * 0.6, h * 0.06, h * 0.6)), p + Vector3.UP * h * 0.03))
		_bp_put(_bp_unit_mesh("cyl16"), _bp_mat_cache["cone_band"], parent, Transform3D(Basis.from_scale(Vector3(h * 0.33, h * 0.12, h * 0.33)), p + Vector3.UP * h * 0.55))


## A palm (the mall's): a leaning ringed trunk `height` tall and a crown of
## fronds (looks only; give it a solid trunk yourself if cars can reach it).
func _bp_palm(pos: Vector3, height: float, parent: Node, seed_n := 0) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_n + int(absf(pos.x * 31.0 + pos.z * 17.0))
	if not _bp_mat_cache.has("palm_bark"):
		_bp_mat_cache["palm_bark"] = _mat(Color(0.5, 0.4, 0.3), 0.9)
		_bp_mat_cache["palm_ring"] = _mat(Color(0.36, 0.28, 0.2), 0.9)
	var lean := Vector3(r.randf_range(-1, 1), 0, r.randf_range(-1, 1)).normalized() * r.randf_range(0.04, 0.12)
	var segs := 7
	var p := pos
	var k := height / 12.0
	for i in segs:
		var t := float(i) / segs
		var up := (Vector3.UP + lean * (1.0 + t * 2.0)).normalized()
		var ln := height / segs
		var q := p + up * ln
		var rad := lerpf(0.42, 0.26, t) * k
		_bp_bar(_bp_mat_cache["palm_bark"], parent, p, q, rad * 2.0, rad * 2.0, Vector3.RIGHT)
		_bp_put(_bp_unit_mesh("cyl8"), _bp_mat_cache["palm_ring"], parent, Transform3D(Basis(Quaternion(Vector3.UP, up)) * Basis.from_scale(Vector3(rad * 2.3, 0.12 * k, rad * 2.3)), q))
		p = q
	var fm := _bp_sprite_mat("bp_palm_frond")
	var n := 10
	for i in n + 5:
		var crown := i >= n
		var yaw := TAU * float(i) / float(n if not crown else 5) + r.randf_range(-0.2, 0.2)
		var pitch := deg_to_rad(r.randf_range(15.0, 35.0)) if not crown else deg_to_rad(-35.0)
		var L := height * (0.42 if not crown else 0.26) * r.randf_range(0.85, 1.1)
		var W := L * 0.32
		var out := Vector3(cos(yaw) * cos(pitch), -sin(pitch), sin(yaw) * cos(pitch))
		var side := Vector3(-sin(yaw), 0, cos(yaw))
		var nrm := out.cross(side).normalized()
		_bp_put(_bp_unit_mesh("quad"), fm, parent, Transform3D(Basis(out * L, side * W, nrm), p + out * L * 0.5 - side * W * 0.5), Color.WHITE, true)


## Glowing lamps (looks only: no light) at points: a small sphere each.
func _bp_lamps(pts: Array, color: Color, size: float, parent: Node, energy := 4.0) -> void:
	var key := "lamp|%s|%.1f" % [color, energy]
	if not _bp_mat_cache.has(key):
		_bp_mat_cache[key] = _mat(color, 0.3, 0.0, energy)
	for p: Vector3 in pts:
		_bp_put(_bp_unit_mesh("sphere"), _bp_mat_cache[key], parent, Transform3D(Basis.from_scale(Vector3.ONE * size), p), Color.WHITE, false)


## A ring of far hills / mountains round the park (looks only): `radius`
## away, peaks up to `height`, in `color` (the haze does the rest).
func _bp_far_hills(radius: float, height: float, color: Color, parent: Node, seed_n := 3, rings := 2) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_n
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ring in rings:
		var rad := radius * (1.0 + ring * 0.35)
		var hh := height * (1.0 + ring * 0.6)
		var n := 96
		var prof: Array = []
		var ph := r.randf() * TAU
		for i in n + 1:
			var a := TAU * float(i) / float(n)
			var y := hh * (0.35 + 0.35 * sin(a * 3.0 + ph) * sin(a * 7.0 + ph * 2.0) + 0.3 * r.randf())
			prof.append(maxf(y, hh * 0.12))
		prof[n] = prof[0]
		for i in n:
			var a0 := TAU * float(i) / float(n)
			var a1 := TAU * float(i + 1) / float(n)
			var p0 := Vector3(cos(a0) * rad, -2.0, sin(a0) * rad)
			var p1 := Vector3(cos(a1) * rad, -2.0, sin(a1) * rad)
			var q0 := Vector3(p0.x, float(prof[i]), p0.z)
			var q1 := Vector3(p1.x, float(prof[i + 1]), p1.z)
			var nrm := -Vector3(cos((a0 + a1) * 0.5), -0.3, sin((a0 + a1) * 0.5)).normalized()
			for v: Vector3 in [p0, q0, q1, p0, q1, p1]:
				st.set_normal(nrm)
				st.set_color(color.darkened(0.12 * ring))
				st.add_vertex(v)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_receive_shadows = true
	var mi := _mi("FarHills", st.commit(), m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(mi, parent)


## Changes to the environment arena_kit made (LOOK): any of glow, glow_bloom,
## fog_color, fog_density, ambient, ambient_color, exposure, contrast,
## saturation, sun_energy, sun_color, sun_angle (soft shadow edges).
func _bp_env(settings: Dictionary) -> void:
	var we := _root.get_node_or_null("WorldEnvironment") as WorldEnvironment
	var sun := _root.get_node_or_null("Sun") as DirectionalLight3D
	if we:
		var env := we.environment
		if settings.has("glow"):
			env.glow_intensity = float(settings.glow)
		if settings.has("glow_bloom"):
			env.glow_bloom = float(settings.glow_bloom)
		if settings.has("glow_threshold"):
			env.glow_hdr_threshold = float(settings.glow_threshold)
		if settings.has("fog_color"):
			env.fog_light_color = settings.fog_color
		if settings.has("fog_density"):
			env.fog_density = float(settings.fog_density)
		if settings.has("fog_sun_scatter"):
			env.fog_sun_scatter = float(settings.fog_sun_scatter)
		if settings.has("ambient"):
			env.ambient_light_energy = float(settings.ambient)
		if settings.has("ambient_color"):
			env.ambient_light_color = settings.ambient_color
			env.ambient_light_sky_contribution = float(settings.get("sky_contribution", 0.6))
		if settings.has("exposure"):
			env.tonemap_exposure = float(settings.exposure)
		if settings.has("contrast"):
			env.adjustment_contrast = float(settings.contrast)
		if settings.has("saturation"):
			env.adjustment_saturation = float(settings.saturation)
	if sun:
		if settings.has("sun_energy"):
			sun.light_energy = float(settings.sun_energy)
		if settings.has("sun_color"):
			sun.light_color = settings.sun_color
		if settings.has("sun_angle"):
			sun.light_angular_distance = float(settings.sun_angle)


## Swaps the LOOK sky's photo for one of the kit's panoramas (made from the
## concept paintings: bp_sky_sunset is the runway painting's sunset, its sun
## at u 0.25), turned so its sun sits where SUN's light comes from. Needs
## LOOK.sky (any: its shader is reused); `exposure` scales it.
func _bp_sky(tex: String, sun_u := 0.25, exposure := 1.0) -> void:
	var we := _root.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we == null or we.environment.sky == null:
		return
	var env := we.environment
	var sm := env.sky.sky_material as ShaderMaterial
	if sm == null:
		return
	sm.set_shader_parameter("source_panorama", _bp_tex(tex))
	sm.set_shader_parameter("exposure", exposure)
	sm.set_shader_parameter("clip_deg", -90.0)
	var az := 180.0 - float(SUN.rot.y)
	env.sky_rotation = Vector3(0, deg_to_rad(sun_u * 360.0 - az), 0)
