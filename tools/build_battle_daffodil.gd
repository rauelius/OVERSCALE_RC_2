extends "res://tools/arena_kit.gd"
## Battlesville arena 7: the Meriden Daffodil Festival, "Field of Screams"
## (Rauel's Battlesville doc, arena 7; concept-art direction A7). Hubbard
## Park's spring festival after dark, a spooky-fun night carnival: glowing
## daffodils, silent rides, torn red-and-white tents, Castle Craig lit up on
## its hill. x east, z south; nine districts:
##   Castle Craig and the summit (north-west, +10 m): the stone tower, the
##     summit lawn (the exposed observation deck: the access road comes up
##     at its west end, the daffodil hill at its east end), the lookout
##     bastion (+14.5) up stone stairs from the west and a steel-edged ramp
##     from the east (a second special up there), the summit road turnout
##     (spawn, turbo), the broken cliff fence (lethal, marked)
##   the access road (west edge): the permanent two-way return between the
##     summit and the west vendors, fenced on both sides
##   the daffodil hill, "the Field of Screams" (north): the muddy descent
##     from the summit down to the east field (the faster way down): tall
##     daffodils that hide a car (soft cover), mud lanes (low grip), rocks,
##     a rusted tractor, scarecrows; the mud lane lets go now and then (the
##     mudslide: a rumble and dust first)
##   the east field and the hill runout (north-east): more flowers, giant
##     jack-o'-lanterns, hay, the turbo at the foot of the hill
##   the west vendors and the storage lane (under the summit wall): food
##     trucks, striped tents, picnic tables, a steam vent, a live cable, a
##     smoking truck; two storage recesses in the summit wall behind breakable
##     crates (health), the west storage spawn
##   the carnival grounds (middle): the fixed Ferris wheel and its loading
##     platform (special charge, ramps up from both flanks, a loose gondola),
##     the collapsed carousel (its fallen canopy is a big round ramp), the
##     teacup ride (cover until it spins up: bulbs flash and a bell rings
##     first), the hay pyramid, the fun house (a lane through, two ends)
##   the east vendors: the candy-apple stand, more trucks and tents, a loose
##     light pole, the east vendor turnout (spawn)
##   Mirror Lake and the boardwalk (south): the promenade with the frozen
##     fountain (thin ice in the middle: lethal; the paved rim is safe), the
##     boardwalk along the shore, the narrow shore ledge outside its railing
##     (right beside the water), three docks out to moored swan boats (a hop
##     across open water), the dockhead pier and boathouse (east) up to the
##     east vendors; the lake is lethal
##   the stage and parking (south-west): the festival stage (collapsed roof
##     truss as a ramp, speaker stacks, front and side ramps), two shuttle
##     buses with ramps up to their roofs (perches), parked cars, dumpsters,
##     speed bumps, the stage rear lane (spawn, health)
## Primary loop: access road -> west vendors -> parking -> boardwalk ->
## dockhead -> east vendors -> carnival -> west vendors. The doc's 170 x 100
## at about 1.8x: 300 x 180.
## Run: godot --headless --path . --script res://tools/build_battle_daffodil.gd

const CP := preload("res://tools/concept_parts.gd")

const X0 := -150.0
const X1 := 150.0
const Z0 := -90.0
const Z1 := 90.0
const HY := 10.0                 # the summit
const LOOK_Y := 14.5             # the lookout bastion
const SX0 := -20.0               # the daffodil hill: x -20 (top) .. 56 (foot)
const SX1 := 56.0
const SZ1 := -34.0               # its south edge
const WALL_Z := -56.0            # the summit's south wall (over the storage lane)
const RX1 := -134.0              # the access road: x -150 .. -134
const ROAD_TOP := -70.0          # its ramp: z -70 (+10) .. -8 (0)
const ROAD_FOOT := -8.0
const TOWER := Vector3(-122, HY, -82)
const TOWER_R := 8.0
const BAST := Rect2(-84, -90, 20, 12)
const GAP := Vector2(-40, -30)   # the broken cliff fence (x)
const FOUNT := Vector2(24, 15)
const ICE_R := 6.5
const FSQ := Rect2(13, 4, 22, 22)
const BW := Rect2(-24, 26, 136, 12)    # the boardwalk
const SHORE_Z := 43.0
const PIER := Rect2(112, 10, 38, 46)
const HOUSE := Rect2(130, 38, 20, 18)  # the boathouse
const STAGE := Rect2(-126, 54, 40, 20)
const STAGE_Y := 2.5
const FUNH := Rect2(-46, 11, 30, 12)    # the fun house
const FERRIS := Vector3(3, 0, -28)
const DECK_Y := 4.0
const CAROUSEL := Vector2(-31, -10)
const TEACUPS := Vector2(38, -6)
const HAY := Vector2(0, -4)
const WATER_Y := -1.4
const DOCKS := [9.0, 49.0, 85.0]

var parts := CP.new()
var terrain: Node3D
var lawn: ShaderMaterial
var lawn_hill: ShaderMaterial
var dirt: ShaderMaterial
var mud: ShaderMaterial
var asphalt: StandardMaterial3D
var paving: ShaderMaterial
var stone: ShaderMaterial
var castle: ShaderMaterial
var planks: StandardMaterial3D
var wood: StandardMaterial3D
var steel: StandardMaterial3D
var iron: StandardMaterial3D
var rust: StandardMaterial3D
var white: StandardMaterial3D
var red: StandardMaterial3D
var black: StandardMaterial3D
var yellow: StandardMaterial3D
var straw: StandardMaterial3D
var water_m: ShaderMaterial
var chunks: Array = []
var bulb_cols := [Color(1.0, 0.78, 0.35), Color(1.0, 0.35, 0.55), Color(0.65, 0.45, 1.0), Color(1.0, 0.78, 0.35), Color(0.45, 0.95, 0.7), Color(1.0, 0.55, 0.2)]
var _bulb_i := 0
var _glow_cache := {}


func _configure() -> void:
	OUT = "res://scenes/battle/daffodil.tscn"
	TRACK_ID = "battle_daffodil"
	TRACK_NAME = "Meriden Daffodil Festival"
	ARENA = true
	USE_TERRAIN = false
	# Night: a moon low in the south-east, a purple sky, carnival lights.
	SUN = {"color": Color(0.7, 0.72, 1.0), "energy": 0.5, "rot": Vector3(-30, 140, 0)}
	SKY = {"top": Color(0.12, 0.08, 0.26), "horizon": Color(0.3, 0.2, 0.42), "ground": Color(0.06, 0.05, 0.08)}
	LOOK = {"sky": "qwantani_dusk_2_puresky", "sky_energy": 0.22, "sun_energy": 0.5, "ambient": 0.36, "warmth": 0.0,
		"haze": 0.0005, "saturation": 1.2, "ao": 1.8, "min_sun": 26.0, "sun_el": 30.0}


func _features() -> void:
	_night()
	var g := _group("Festival")
	terrain = _group("Terrain", g)
	lawn = ShaderMaterial.new()
	lawn.shader = load("res://shaders/lawn.gdshader")
	lawn.set_shader_parameter("grass_a", Color(0.24, 0.4, 0.15))
	lawn.set_shader_parameter("grass_b", Color(0.17, 0.3, 0.11))
	lawn.set_shader_parameter("stripe", 10.0)
	lawn_hill = ShaderMaterial.new()
	lawn_hill.shader = load("res://shaders/lawn.gdshader")
	lawn_hill.set_shader_parameter("grass_a", Color(0.27, 0.42, 0.14))
	lawn_hill.set_shader_parameter("grass_b", Color(0.2, 0.33, 0.1))
	lawn_hill.set_shader_parameter("stripe", 30.0)
	dirt = ShaderMaterial.new()
	dirt.shader = load("res://shaders/dirt_floor.gdshader")
	dirt.set_shader_parameter("base_color", Color(0.46, 0.35, 0.24))
	dirt.set_shader_parameter("dark_color", Color(0.32, 0.24, 0.16))
	mud = ShaderMaterial.new()
	mud.shader = load("res://shaders/dirt_floor.gdshader")
	mud.set_shader_parameter("base_color", Color(0.3, 0.21, 0.13))
	mud.set_shader_parameter("dark_color", Color(0.17, 0.11, 0.07))
	asphalt = _tex_mat(Color(0.27, 0.27, 0.3), "asphalt", 0.1, 0.55)
	paving = CP.blocks(Color(0.62, 0.55, 0.52), Color(0.54, 0.47, 0.45), Color(0.3, 0.26, 0.26), Vector2(2.2, 2.2), 0.06)
	stone = CP.blocks(Color(0.56, 0.53, 0.5), Color(0.46, 0.44, 0.42), Color(0.26, 0.25, 0.24), Vector2(1.8, 0.8), 0.07)
	castle = CP.blocks(Color(0.6, 0.55, 0.5), Color(0.5, 0.46, 0.43), Color(0.32, 0.29, 0.27), Vector2(1.6, 0.8), 0.05)
	planks = _tex_mat(Color(0.56, 0.41, 0.28), "planks", 0.3, 0.85)
	wood = _tex_mat(Color(0.5, 0.36, 0.24), "planks", 0.35, 0.85)
	steel = _mat(Color(0.38, 0.4, 0.44), 0.45, 0.75)
	iron = _mat(Color(0.08, 0.08, 0.1), 0.5, 0.6)
	rust = _mat(Color(0.5, 0.27, 0.14), 0.9, 0.35)
	white = _mat(Color(0.94, 0.93, 0.9), 0.6)
	red = _mat(Color(0.86, 0.12, 0.12), 0.6)
	black = _mat(Color(0.06, 0.06, 0.07), 0.7)
	yellow = _mat(Color(1.0, 0.8, 0.12), 0.6)
	straw = _tex_mat(Color(0.86, 0.7, 0.36), "sand", 0.4, 0.95)
	water_m = ShaderMaterial.new()
	water_m.shader = load("res://shaders/water.gdshader")
	water_m.set_shader_parameter("shallow", Color(0.14, 0.18, 0.34))
	water_m.set_shader_parameter("deep", Color(0.03, 0.04, 0.12))
	chunks = [CP.chunk_mesh(7101), CP.boulder_mesh(7102), CP.boulder_mesh(7103), CP.chunk_mesh(7104)]
	_ground(g)
	_summit(g)
	_tower(g)
	_road(g)
	_hill(g)
	_field(g)
	_storage(g)
	_west_vendors(g)
	_carnival(g)
	_ferris(g)
	_carousel(g)
	_teacups(g)
	_hay(g)
	_funhouse(g)
	_east_vendors(g)
	_promenade(g)
	_lake(g)
	_docks(g)
	_pier(g)
	_parking(g)
	_stage(g)
	_boundary(g)
	_outside(g)
	_lights(g)
	_spawns(g)
	_pickups(g)
	_navs(g)
	parts.flush(_group("Parts", g), _root)
	_manager("BattleManager", "res://scripts/battle/battle_manager.gd", {
		"arena_id": "daffodil", "arena_name": "Meriden Daffodil Festival", "arena_title": "Field of Screams",
		"music_track": "park", "kill_height": -8.0})


## The moon instead of a sun, a cold purple fill, a violet haze.
func _night() -> void:
	var sun := _root.get_node_or_null("Sun") as DirectionalLight3D
	if sun:
		sun.light_color = Color(0.66, 0.68, 1.0)
		sun.light_energy = 0.5
	var we := _root.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we:
		var env := we.environment
		env.ambient_light_color = Color(0.62, 0.5, 0.9)
		env.ambient_light_sky_contribution = 0.55
		env.fog_light_color = Color(0.22, 0.16, 0.36)
		env.fog_aerial_perspective = 0.4
		env.glow_intensity = 0.8
		env.glow_bloom = 0.08


# ================================================================ helpers
func _col_box(node_name: String, size: Vector3, xf: Transform3D, parent: Node, surface := "") -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = node_name
	sb.transform = xf
	if surface != "":
		sb.set_meta("surface", surface)
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	sb.add_child(cs)
	_own(sb, parent)
	return sb


func _col_cyl(node_name: String, r: float, h: float, pos: Vector3, parent: Node) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = node_name
	sb.position = pos
	var cs := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = h
	cs.shape = c
	sb.add_child(cs)
	_own(sb, parent)
	return sb


## A solid box from its bounds.
func _blk(node_name: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, mat: Material, parent: Node, surface := "concrete") -> StaticBody3D:
	return _solid_box(node_name, Vector3(x1 - x0, y1 - y0, z1 - z0), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)), mat, parent, surface)


## A block over x0..x1, z0..z1 from `yb` up to a flat-or-sloped top (the
## top's corners: t00 at x0 z0, t10 at x1 z0, t01 at x0 z1, t11 at x1 z1;
## keep them on one plane).
func _pblock(node_name: String, x0: float, x1: float, z0: float, z1: float, yb: float, t00: float, t10: float, t01: float, t11: float, mat: Material, parent: Node, surface := "concrete") -> StaticBody3D:
	var pts := PackedVector3Array([
		Vector3(x0, yb, z0), Vector3(x1, yb, z0), Vector3(x0, yb, z1), Vector3(x1, yb, z1),
		Vector3(x0, t00, z0), Vector3(x1, t10, z0), Vector3(x0, t01, z1), Vector3(x1, t11, z1)])
	return _hull_body(node_name, pts, Transform3D.IDENTITY, mat, parent, surface)


func _at(p: Vector3, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), p)


func _bx(size: Vector3, mat: Material, xf: Transform3D) -> void:
	parts.part(_box(size), mat, xf)


func _cy(r: float, h: float, mat: Material, xf: Transform3D, top := -1.0, segs := 12) -> void:
	parts.part(_cyl(r, h, top, segs), mat, xf)


func _ball(r: float, mat: Material, xf: Transform3D, segs := 10) -> void:
	parts.part(_sphere(r, segs), mat, xf)


func _beam(a: Vector3, b: Vector3, r: float, mat: Material, segs := 6) -> void:
	if a.distance_to(b) > 0.02:
		parts.beam(a, b, r, mat, segs)


## A glowing material (bulbs, lanterns, windows); one per colour and level.
func _glow(c: Color, e := 2.0) -> StandardMaterial3D:
	var key := "%s|%.2f" % [c, e]
	if not _glow_cache.has(key):
		_glow_cache[key] = _mat(c, 0.5, 0.0, e)
	return _glow_cache[key]


## Painted lettering (one-sided).
func _sign(text: String, pos: Vector3, facing: Vector3, size := 120, color := Color.WHITE, parent: Node = null) -> Label3D:
	var l := _label(text, pos, facing, size, color, parent)
	l.double_sided = false
	return l


## The daffodil hill's height at x.
func _sy(x: float) -> float:
	return HY * clampf((SX1 - x) / (SX1 - SX0), 0.0, 1.0)


## The floor height at (x, z) where the arena's floors are (for props).
func _gy(x: float, z: float) -> float:
	if x >= SX0 and x <= SX1 and z <= SZ1:
		return _sy(x)
	if z <= WALL_Z and x < SX0 and x >= RX1:
		return HY
	if x < RX1 and z <= ROAD_TOP:
		return HY
	if x < RX1 and z < ROAD_FOOT:
		return HY * (ROAD_FOOT - z) / (ROAD_FOOT - ROAD_TOP)
	return 0.0


func _tri(st: SurfaceTool, faces: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, hint: Vector3) -> void:
	var n := (c - a).cross(b - a)
	if n.length() < 0.000001:
		return
	var p1 := b
	var p2 := c
	if n.dot(hint) < 0.0:
		p1 = c
		p2 = b
		n = -n
	n = n.normalized()
	for v: Vector3 in [a, p1, p2]:
		st.set_normal(n)
		st.set_uv(Vector2(v.x + v.z, v.y) * 0.25)
		st.add_vertex(v)
	faces.append(a)
	faces.append(p1)
	faces.append(p2)


func _quad(st: SurfaceTool, faces: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3, hint: Vector3) -> void:
	_tri(st, faces, a, b, c, hint)
	_tri(st, faces, a, c, d, hint)


func _mesh_body(node_name: String, st: SurfaceTool, faces: PackedVector3Array, mat: Material, parent: Node, surface := "concrete", collide := true) -> Node3D:
	var mesh := st.commit()
	if not collide:
		var mi := _mi(node_name, mesh, mat)
		_own(mi, parent)
		return mi
	var sb := StaticBody3D.new()
	sb.name = node_name
	if surface != "":
		sb.set_meta("surface", surface)
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	cs.shape = shape
	sb.add_child(cs)
	sb.add_child(_mi("Mesh", mesh, mat))
	_own(sb, parent)
	return sb


## A ring round `c` from r_in to r_out, its top sloping from y_in (inner
## edge) to y_out (outer edge), solid down to y_bot: a platform's chamfer,
## a basin lip.
func _ring(node_name: String, c: Vector2, r_in: float, r_out: float, y_in: float, y_out: float, y_bot: float, mat: Material, parent: Node, surface := "concrete", segs := 48, collide := true) -> Node3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var o := Vector3(c.x, 0, c.y)
		var it0 := o + d0 * r_in + Vector3.UP * y_in
		var it1 := o + d1 * r_in + Vector3.UP * y_in
		var ot0 := o + d0 * r_out + Vector3.UP * y_out
		var ot1 := o + d1 * r_out + Vector3.UP * y_out
		_quad(st, faces, it0, ot0, ot1, it1, Vector3.UP)
		if y_out > y_bot + 0.01:
			_quad(st, faces, ot0, ot1, Vector3(ot1.x, y_bot, ot1.z), Vector3(ot0.x, y_bot, ot0.z), d0 + d1)
		if r_in > 0.01 and y_in > y_bot + 0.01:
			_quad(st, faces, it0, it1, Vector3(it1.x, y_bot, it1.z), Vector3(it0.x, y_bot, it0.z), -(d0 + d1))
	return _mesh_body(node_name, st, faces, mat, parent, surface, collide)


## A flat round slab (top at `top`).
func _disc(node_name: String, c: Vector3, r: float, top: float, mat: Material, parent: Node, surface := "concrete", thick := 0.6) -> void:
	var sb := StaticBody3D.new()
	sb.name = node_name
	sb.position = Vector3(c.x, top - thick * 0.5, c.z)
	sb.set_meta("surface", surface)
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = r
	sh.height = thick
	cs.shape = sh
	sb.add_child(cs)
	sb.add_child(_mi("Mesh", _cyl(r, thick, -1.0, 48), mat))
	_own(sb, parent)


func _ray_rect(c: Vector2, d: Vector2, rect: Rect2) -> Vector2:
	var t := INF
	if d.x > 0.000001:
		t = minf(t, (rect.end.x - c.x) / d.x)
	elif d.x < -0.000001:
		t = minf(t, (rect.position.x - c.x) / d.x)
	if d.y > 0.000001:
		t = minf(t, (rect.end.y - c.y) / d.y)
	elif d.y < -0.000001:
		t = minf(t, (rect.position.y - c.y) / d.y)
	return c + d * t


## A slab filling `rect` with a round hole (radius r at c), top at y.
func _rect_hole(node_name: String, rect: Rect2, c: Vector2, r: float, y: float, thick: float, mat: Material, parent: Node, surface := "concrete", segs := 48) -> Node3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var corners: Array[Vector2] = [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var d0 := Vector2(cos(a0), sin(a0))
		var d1 := Vector2(cos(a1), sin(a1))
		var p0 := c + d0 * r
		var p1 := c + d1 * r
		var poly: Array[Vector2] = [p0, _ray_rect(c, d0, rect)]
		for k in corners:
			var ak := fposmod(atan2(k.y - c.y, k.x - c.x), TAU)
			if ak > a0 and ak < a1:
				poly.append(k)
		poly.append(_ray_rect(c, d1, rect))
		poly.append(p1)
		for j in range(1, poly.size() - 1):
			_tri(st, faces, Vector3(poly[0].x, y, poly[0].y), Vector3(poly[j].x, y, poly[j].y), Vector3(poly[j + 1].x, y, poly[j + 1].y), Vector3.UP)
		_quad(st, faces, Vector3(p0.x, y - thick, p0.y), Vector3(p1.x, y - thick, p1.y), Vector3(p1.x, y, p1.y), Vector3(p0.x, y, p0.y), -Vector3(d0.x + d1.x, 0, d0.y + d1.y))
	return _mesh_body(node_name, st, faces, mat, parent, surface)


## Floor slabs over `outer` leaving out the `holes`.
func _floor_minus(node_name: String, outer: Rect2, holes: Array, y: float, mat: Material, parent: Node, surface := "concrete", thick := 2.0) -> void:
	var xs: Array[float] = [outer.position.x, outer.end.x]
	var zs: Array[float] = [outer.position.y, outer.end.y]
	for h: Rect2 in holes:
		for v: float in [h.position.x, h.end.x]:
			if v > outer.position.x and v < outer.end.x and not xs.has(v):
				xs.append(v)
		for v: float in [h.position.y, h.end.y]:
			if v > outer.position.y and v < outer.end.y and not zs.has(v):
				zs.append(v)
	xs.sort()
	zs.sort()
	var rows: Array = []
	for j in zs.size() - 1:
		var start := -1
		for i in xs.size():
			var keep := false
			if i < xs.size() - 1:
				keep = true
				var cp := Vector2((xs[i] + xs[i + 1]) * 0.5, (zs[j] + zs[j + 1]) * 0.5)
				for h: Rect2 in holes:
					if h.has_point(cp):
						keep = false
						break
			if keep and start < 0:
				start = i
			elif not keep and start >= 0:
				rows.append(Rect2(xs[start], zs[j], xs[i] - xs[start], zs[j + 1] - zs[j]))
				start = -1
	var merged: Array = []
	for r: Rect2 in rows:
		var joined := false
		for k in merged.size():
			var m: Rect2 = merged[k]
			if is_equal_approx(m.position.x, r.position.x) and is_equal_approx(m.end.x, r.end.x) and is_equal_approx(m.end.y, r.position.y):
				merged[k] = Rect2(m.position, Vector2(m.size.x, m.size.y + r.size.y))
				joined = true
				break
		if not joined:
			merged.append(r)
	var i2 := 0
	for r: Rect2 in merged:
		_floor("%s%d" % [node_name, i2], r, y, mat, parent, surface, thick)
		i2 += 1


## A railing a -> b (floor points): solid under Terrain, posts and two rails.
func _rail(a: Vector3, b: Vector3, h := 1.2, mat: Material = null) -> void:
	var m := mat if mat else iron
	var d := b - a
	var flat := Vector3(d.x, 0, d.z)
	if flat.length() < 0.3:
		return
	var bs := Basis.looking_at(flat.normalized(), Vector3.UP)
	var bx := bs * Basis(Vector3.RIGHT, atan2(d.y, flat.length()))
	_col_box("Railing", Vector3(0.25, h, d.length()), Transform3D(bx, (a + b) * 0.5 + Vector3.UP * h * 0.5), terrain, "metal")
	for y: float in [h * 0.5, h]:
		_beam(a + Vector3.UP * y, b + Vector3.UP * y, 0.07, m)
	var n := maxi(int(d.length() / 2.4), 1)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		_beam(p, p + Vector3.UP * (h + 0.1), 0.07, m, 5)


## A wooden rail fence a -> b (the field's edge): split rails on posts.
func _rail_fence(a: Vector3, b: Vector3, h := 1.5) -> void:
	var d := b - a
	var flat := Vector3(d.x, 0, d.z)
	if flat.length() < 0.3:
		return
	var bs := Basis.looking_at(flat.normalized(), Vector3.UP)
	var bx := bs * Basis(Vector3.RIGHT, atan2(d.y, flat.length()))
	_col_box("Fence", Vector3(0.3, h, d.length()), Transform3D(bx, (a + b) * 0.5 + Vector3.UP * h * 0.5), terrain, "wood")
	for y: float in [h * 0.35, h * 0.75]:
		_beam(a + Vector3.UP * y, b + Vector3.UP * y, 0.11, wood, 5)
	var n := maxi(int(d.length() / 3.0), 1)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		_bx(Vector3(0.28, h + 0.25, 0.28), wood, _at(p + Vector3.UP * (h + 0.25) * 0.5, atan2(d.x, d.z)))


## A string of party bulbs a -> b sagging `sag` in the middle.
func _string(a: Vector3, b: Vector3, sag: float, spacing := 1.6) -> void:
	var n := maxi(int(a.distance_to(b) / spacing), 2)
	var prev := a
	for i in range(1, n + 1):
		var t := float(i) / n
		var p := a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
		_beam(prev, p, 0.025, black, 4)
		if i < n:
			var c: Color = bulb_cols[_bulb_i % bulb_cols.size()]
			_bulb_i += 1
			_ball(0.16, _glow(c, 2.2), _at(p + Vector3.DOWN * 0.2), 6)
		prev = p


## A festival lantern post (solid pole), its paper lantern glowing.
func _lantern(at: Vector3, parent: Node, col := Color(1.0, 0.62, 0.25), h := 5.5) -> Vector3:
	_col_cyl("LanternPost", 0.2, h, at + Vector3.UP * h * 0.5, parent)
	_cy(0.15, h, wood, _at(at + Vector3.UP * h * 0.5), -1.0, 6)
	_bx(Vector3(1.4, 0.15, 0.15), wood, _at(at + Vector3(0.5, h - 0.2, 0)))
	_ball(0.55, _glow(col, 2.6), Transform3D(Basis.from_scale(Vector3(1, 1.25, 1)), at + Vector3(1.0, h - 0.95, 0)), 10)
	_cy(0.3, 0.12, black, _at(at + Vector3(1.0, h - 0.3, 0)))
	return at + Vector3(0, h, 0)


## A striped canvas tent with walls (solid cover): `size` = footprint x
## wall height x depth, the counter on its front (-z of its yaw).
func _booth(node_name: String, at: Vector3, yaw: float, size: Vector3, col: Color, parent: Node, label := "") -> void:
	var b := Basis(Vector3.UP, yaw)
	_col_box(node_name, Vector3(size.x, size.y + 1.2, size.z), Transform3D(b, at + Vector3.UP * (size.y + 1.2) * 0.5), parent, "wood")
	var stripe_a := _mat(col, 0.85)
	var stripe_b := white
	# The walls, in vertical stripes.
	var n := int(size.x / 1.2)
	for i in n:
		var x := -size.x * 0.5 + (i + 0.5) * size.x / n
		var m := stripe_a if i % 2 == 0 else stripe_b
		for s: float in [-1.0, 1.0]:
			_bx(Vector3(size.x / n, size.y, 0.12), m, Transform3D(b, at + b * Vector3(x, size.y * 0.5, s * size.z * 0.5)))
	var nz := int(size.z / 1.2)
	for i in nz:
		var z := -size.z * 0.5 + (i + 0.5) * size.z / nz
		var m := stripe_a if i % 2 == 0 else stripe_b
		for s: float in [-1.0, 1.0]:
			_bx(Vector3(0.12, size.y, size.z / nz), m, Transform3D(b, at + b * Vector3(s * size.x * 0.5, size.y * 0.5, z)))
	# The roof: a striped pyramid (four triangles, alternating).
	var hx := size.x * 0.5 + 0.4
	var hz := size.z * 0.5 + 0.4
	var top := Vector3(0, size.y + 2.6, 0)
	var corners := [Vector3(-hx, size.y, -hz), Vector3(hx, size.y, -hz), Vector3(hx, size.y, hz), Vector3(-hx, size.y, hz)]
	for i in 4:
		var c0: Vector3 = corners[i]
		var c1: Vector3 = corners[(i + 1) % 4]
		for k in 4:
			var u0 := float(k) / 4.0
			var u1 := float(k + 1) / 4.0
			var pts := PackedVector3Array([c0.lerp(c1, u0), c0.lerp(c1, u1), top, c0.lerp(c1, u0) + Vector3.DOWN * 0.05, c0.lerp(c1, u1) + Vector3.DOWN * 0.05])
			parts.part(_hull_mesh(pts), stripe_a if (k + i) % 2 == 0 else stripe_b, Transform3D(b, at))
	# The counter and its awning, a pennant on top.
	_bx(Vector3(size.x * 0.7, 0.3, 1.2), wood, Transform3D(b, at + b * Vector3(0, 1.6, -size.z * 0.5 - 0.6)))
	_bx(Vector3(size.x * 0.75, 1.3, 0.1), _mat(col.darkened(0.35), 0.85), Transform3D(b, at + b * Vector3(0, 0.8, -size.z * 0.5 - 0.15)))
	_bx(Vector3(size.x * 0.66, 2.0, 0.06), black, Transform3D(b, at + b * Vector3(0, 2.8, -size.z * 0.5 - 0.08)))
	_beam(at + b * top, at + b * (top + Vector3.UP * 2.0), 0.06, iron, 5)
	parts.part(_tri_flag(), _mat(col.lightened(0.2), 0.7), Transform3D(b, at + b * (top + Vector3(0.6, 1.6, 0))))
	if label != "":
		_sign(label, at + b * Vector3(0, size.y - 0.3, -size.z * 0.5 - 0.2), b * Vector3(0, 0, -1), 90, Color(1.0, 0.9, 0.55), parent)


func _tri_flag() -> PrismMesh:
	var pr := PrismMesh.new()
	pr.size = Vector3(1.2, 0.8, 0.05)
	pr.left_to_right = 0.0
	return pr


## An open canopy tent: four solid poles, the canopy high above (drive
## under it), torn strips of canvas hanging off one side.
func _canopy(node_name: String, at: Vector3, yaw: float, w: float, col: Color, parent: Node) -> void:
	var b := Basis(Vector3.UP, yaw)
	var h := 5.2
	var hw := w * 0.5
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p := at + b * Vector3(sx * (hw - 0.3), 0, sz * (hw - 0.3))
			_col_cyl(node_name + "Pole", 0.22, h, p + Vector3.UP * h * 0.5, parent)
			_cy(0.12, h, steel, _at(p + Vector3.UP * h * 0.5), -1.0, 6)
	var ca := _mat(col, 0.85)
	ca.cull_mode = BaseMaterial3D.CULL_DISABLED
	var top := Vector3(0, h + 2.2, 0)
	var corners := [Vector3(-hw, h, -hw), Vector3(hw, h, -hw), Vector3(hw, h, hw), Vector3(-hw, h, hw)]
	for i in 4:
		var c0: Vector3 = corners[i]
		var c1: Vector3 = corners[(i + 1) % 4]
		for k in 3:
			var u0 := float(k) / 3.0
			var u1 := float(k + 1) / 3.0
			var pts := PackedVector3Array([c0.lerp(c1, u0), c0.lerp(c1, u1), top, c0.lerp(c1, u0) + Vector3.DOWN * 0.06, c0.lerp(c1, u1) + Vector3.DOWN * 0.06])
			parts.part(_hull_mesh(pts), ca if (k + i) % 2 == 0 else white, Transform3D(b, at))
		# A scalloped valance (a strip of flaps).
		for k in 6:
			var p := c0.lerp(c1, (k + 0.5) / 6.0)
			_bx(Vector3(w / 6.0 - 0.1, 0.7, 0.06) if i % 2 == 0 else Vector3(0.06, 0.7, w / 6.0 - 0.1), white if k % 2 == 0 else ca, Transform3D(b, at + b * (p + Vector3.DOWN * 0.35)))
	# Torn canvas hanging off the back edge.
	for k in 3:
		var p := Vector3(-hw + 1.5 + k * 2.2, h - 1.2, hw + 0.05)
		_bx(Vector3(1.1, 2.2 - k * 0.4, 0.05), ca, Transform3D(b * Basis(Vector3.FORWARD, rng.randf_range(-0.2, 0.2)), at + b * p))


## A food truck (solid; the rigid service awning up on its side).
func _truck(node_name: String, at: Vector3, yaw: float, col: Color, label: String, parent: Node, smoke := false) -> void:
	var b := Basis(Vector3.UP, yaw)
	var g := _group(node_name, parent)
	_col_box(node_name + "Body", Vector3(14, 6.2, 6.4), Transform3D(b, at + Vector3.UP * 3.4), g, "metal")
	var body := _mat(col, 0.5, 0.3)
	_bx(Vector3(14, 5.0, 6.4), body, Transform3D(b, at + b * Vector3(0, 3.6, 0)))
	_bx(Vector3(14.1, 0.6, 6.5), white, Transform3D(b, at + b * Vector3(0, 1.4, 0)))
	_bx(Vector3(4.2, 4.2, 6.2), body, Transform3D(b, at + b * Vector3(-8.6, 2.9, 0)))
	_bx(Vector3(0.1, 1.8, 5.4), _mat(Color(0.12, 0.16, 0.22), 0.1, 0.4), Transform3D(b, at + b * Vector3(-10.72, 4.0, 0)))
	_bx(Vector3(2.6, 1.6, 0.08), _mat(Color(0.12, 0.16, 0.22), 0.1, 0.4), Transform3D(b, at + b * Vector3(-8.5, 4.1, -3.13)))
	# The service hatch: lit inside, its awning propped open.
	_bx(Vector3(7.0, 2.4, 0.1), _glow(Color(1.0, 0.75, 0.42), 1.4), Transform3D(b, at + b * Vector3(0.5, 4.0, -3.22)))
	_bx(Vector3(7.6, 0.2, 2.6), _mat(col.lightened(0.3), 0.6), Transform3D(b * Basis(Vector3.RIGHT, -0.35), at + b * Vector3(0.5, 5.6, -4.4)))
	_bx(Vector3(7.6, 0.3, 1.0), wood, Transform3D(b, at + b * Vector3(0.5, 2.8, -3.6)))
	_sign(label, at + b * Vector3(0.5, 6.4, -3.25), b * Vector3(0, 0, -1), 110, Color(1.0, 0.92, 0.6), g)
	# A roof sign board and the wheels.
	_bx(Vector3(6.0, 1.4, 0.2), _mat(col.darkened(0.3), 0.6), Transform3D(b, at + b * Vector3(1.0, 6.9, 0)))
	for s: float in [-1.0, 1.0]:
		for x: float in [-8.0, 4.0]:
			_cy(1.1, 0.8, black, Transform3D(b * Basis(Vector3.FORWARD, PI * 0.5), at + b * Vector3(x, 1.1, s * 3.0)), -1.0, 14)
	if smoke:
		_blast(node_name + "Fuse", at + b * Vector3(4.0, 0, 3.6), g)
		_cy(0.6, 1.6, _mat(Color(0.85, 0.85, 0.82), 0.4, 0.5), _at(at + b * Vector3(4.0, 0.8, 3.7)))


## A food truck on its side (solid; a sloped roof edge you can't climb).
func _toppled(node_name: String, at: Vector3, yaw: float, col: Color, parent: Node, smoke := false) -> void:
	var b := Basis(Vector3.UP, yaw)
	var g := _group(node_name, parent)
	_col_box(node_name + "Body", Vector3(14, 6.4, 6.2), Transform3D(b, at + Vector3.UP * 3.2), g, "metal")
	var body := _mat(col, 0.6, 0.3)
	_bx(Vector3(14, 6.4, 5.0), body, Transform3D(b, at + b * Vector3(0, 3.2, -0.6)))
	_bx(Vector3(14.1, 6.5, 0.6), white, Transform3D(b, at + b * Vector3(0, 3.2, 1.6)))
	for x: float in [-8.0, 4.0]:
		for y: float in [0.6, 5.8]:
			_cy(1.1, 0.8, black, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), at + b * Vector3(x, y, 2.5)), -1.0, 14)
	_bx(Vector3(7.0, 0.1, 2.4), _mat(Color(0.12, 0.1, 0.1), 0.8), Transform3D(b, at + b * Vector3(0.5, 6.42, 0)))
	# Spilled stuff: cups, napkins, a sauce puddle.
	for k in 8:
		_cy(0.22, 0.5, _glow(Color(1.0, 0.85, 0.3), 0.3) if k % 3 == 0 else white, Transform3D(Basis(Vector3.FORWARD, PI * 0.5).rotated(Vector3.UP, rng.randf() * TAU), at + b * Vector3(rng.randf_range(-6, 6), 0.22, -4.0 - rng.randf() * 2.5)), -1.0, 6)
	if smoke:
		_blast(node_name + "Fuse", at + b * Vector3(-2.0, 0, -4.5), g)


## A truck's propane cylinder leaking (Washington Park's fuel-car set
## piece: smoke, a hiss and a flicker for `warn`, then the burst).
func _blast(node_name: String, at: Vector3, parent: Node) -> void:
	var bl := Node3D.new()
	bl.name = node_name
	bl.set_script(load("res://scripts/battle/battle_blast.gd"))
	bl.set("kind", "car")
	bl.set("trigger", 9.0)
	bl.set("radius", 10.0)
	bl.set("damage", 24.0)
	bl.set("knock", 12.0)
	bl.set("warn", 1.8)
	bl.set("rearm", 30.0)
	bl.position = at
	_own(bl, parent)


## Something loose overhead that rattles with dust, then drops (the
## battle_blast "drop" set piece). `piece` hangs `drop` above `at`.
func _loose(node_name: String, at: Vector3, drop: float, piece: Node3D, parent: Node, reach := 3.6, dmg := 18.0) -> void:
	var bl := Node3D.new()
	bl.name = node_name
	bl.set_script(load("res://scripts/battle/battle_blast.gd"))
	bl.set("kind", "drop")
	bl.set("trigger", reach)
	bl.set("radius", reach)
	bl.set("damage", dmg)
	bl.set("knock", 6.0)
	bl.set("warn", 1.4)
	bl.set("rearm", 18.0)
	bl.set("drop_height", drop)
	bl.position = at
	piece.position = Vector3.UP * drop
	bl.add_child(piece)
	_own(bl, parent)
	_sfx_loop(node_name + "Creak", "res://assets/sfx/creak_loop.wav", at + Vector3.UP * drop, -14.0, 5.0, parent)


## A picnic table and benches (solid cover).
func _picnic(at: Vector3, yaw: float, parent: Node) -> void:
	var b := Basis(Vector3.UP, yaw)
	_col_box("PicnicTable", Vector3(4.6, 1.9, 4.0), Transform3D(b, at + Vector3.UP * 0.95), parent, "wood")
	_bx(Vector3(4.6, 0.18, 1.8), wood, Transform3D(b, at + Vector3.UP * 1.85))
	for s: float in [-1.0, 1.0]:
		_bx(Vector3(4.6, 0.16, 0.7), wood, Transform3D(b, at + b * Vector3(0, 1.05, s * 1.6)))
		for e: float in [-1.6, 1.6]:
			_beam(at + b * Vector3(e, 0, s * 1.7), at + b * Vector3(e, 1.8, s * 0.2), 0.09, wood, 4)
	_bx(Vector3(0.9, 0.5, 0.6), _mat(Color(0.95, 0.3, 0.2), 0.6), Transform3D(b, at + b * Vector3(0.6, 2.2, 0.2)))


## A stack of crates you can smash through (scripts/breakable_prop.gd).
func _crates(at: Vector3, yaw: float, n: int, parent: Node) -> void:
	var b := Basis(Vector3.UP, yaw)
	for i in n:
		var p := RigidBody3D.new()
		p.name = "Crate"
		p.set_script(load("res://scripts/breakable_prop.gd"))
		p.set("size", Vector3(1.6, 1.4, 1.6))
		p.set("color", Color(0.62, 0.46, 0.28))
		p.set("shape_kind", "box")
		var row := i % 3
		var lvl := i / 3
		p.transform = Transform3D(b * Basis(Vector3.UP, rng.randf_range(-0.15, 0.15)), at + b * Vector3((row - 1) * 1.75, 0.72 + lvl * 1.45, 0))
		_own(p, parent)


## A giant jack-o'-lantern (solid), its carved face glowing.
func _pumpkin(at: Vector3, yaw: float, s: float, parent: Node) -> void:
	var b := Basis(Vector3.UP, yaw)
	_col_cyl("Pumpkin", 1.45 * s, 2.2 * s, at + Vector3.UP * 1.1 * s, parent)
	var orange := _mat(Color(0.95, 0.45, 0.08), 0.55)
	for k in 6:
		var a := TAU * k / 6.0
		_ball(1.0 * s, orange, Transform3D(b * Basis(Vector3.UP, a) * Basis.from_scale(Vector3(0.75, 1.0, 1.1)), at + b * Vector3(cos(a) * 0.55 * s, 1.0 * s, sin(a) * 0.55 * s)), 12)
	_cy(0.16 * s, 0.7 * s, _mat(Color(0.3, 0.38, 0.12), 0.8), Transform3D(b * Basis(Vector3.FORWARD, 0.25), at + b * Vector3(0, 2.05 * s, 0)), 0.1 * s, 6)
	var lit := _glow(Color(1.0, 0.62, 0.12), 3.2)
	var face := at + b * Vector3(0, 0, -1.48 * s)
	for e: float in [-0.45, 0.45]:
		parts.part(_eye(), lit, Transform3D(b * Basis.from_scale(Vector3.ONE * s), face + b * Vector3(e * s, 1.3 * s, -0.02)))
	_bx(Vector3(1.1 * s, 0.32 * s, 0.1), lit, Transform3D(b, face + b * Vector3(0, 0.62 * s, 0.02)))
	for k in 3:
		_bx(Vector3(0.2 * s, 0.22 * s, 0.11), lit, Transform3D(b * Basis(Vector3.BACK, PI * 0.25), face + b * Vector3((k - 1) * 0.36 * s, 0.84 * s, 0.01)))


func _eye() -> PrismMesh:
	var pr := PrismMesh.new()
	pr.size = Vector3(0.42, 0.36, 0.1)
	return pr


## A scarecrow on its post (the post is solid), a pumpkin head.
func _scarecrow(at: Vector3, yaw: float, parent: Node) -> void:
	var b := Basis(Vector3.UP, yaw)
	_col_cyl("Scarecrow", 0.4, 5.0, at + Vector3.UP * 2.5, parent)
	_cy(0.16, 5.4, wood, _at(at + Vector3.UP * 2.7), -1.0, 6)
	_bx(Vector3(4.2, 0.2, 0.2), wood, Transform3D(b, at + Vector3.UP * 4.0))
	var shirt_c: Color = [Color(0.55, 0.22, 0.6), Color(0.85, 0.35, 0.15), Color(0.25, 0.45, 0.7)][rng.randi() % 3]
	var shirt := _mat(shirt_c, 0.95)
	_bx(Vector3(1.5, 1.8, 0.8), shirt, Transform3D(b, at + Vector3.UP * 3.6))
	for s: float in [-1.0, 1.0]:
		_bx(Vector3(1.6, 0.55, 0.55), shirt, Transform3D(b * Basis(Vector3.BACK, s * 0.12), at + b * Vector3(s * 1.4, 4.0, 0)))
		_cy(0.2, 0.7, straw, Transform3D(b * Basis(Vector3.BACK, s * PI * 0.5), at + b * Vector3(s * 2.4, 4.0, 0)), 0.32, 6)
		_bx(Vector3(0.5, 1.4, 0.5), _mat(Color(0.3, 0.27, 0.4), 0.95), Transform3D(b * Basis(Vector3.BACK, s * 0.1), at + b * Vector3(s * 0.35, 2.2, 0)))
	_ball(0.62, _mat(Color(0.95, 0.5, 0.1), 0.55), Transform3D(Basis.from_scale(Vector3(1.1, 0.95, 1.1)), at + Vector3.UP * 4.95), 10)
	var lit := _glow(Color(1.0, 0.65, 0.15), 3.0)
	for e: float in [-0.22, 0.22]:
		_bx(Vector3(0.16, 0.16, 0.06), lit, Transform3D(b, at + b * Vector3(e, 5.05, -0.62)))
	_bx(Vector3(0.45, 0.1, 0.06), lit, Transform3D(b, at + b * Vector3(0, 4.75, -0.6)))
	var hat := _mat(Color(0.12, 0.1, 0.1), 0.9)
	_cy(1.0, 0.08, hat, _at(at + Vector3.UP * 5.45), -1.0, 12)
	_cy(0.42, 0.8, hat, _at(at + Vector3.UP * 5.85), 0.3, 10)


## Tall daffodils round `c` (soft cover: you see a car's roof at best).
func _tall_daffs(c: Vector3, r: float, n: int) -> void:
	var stem := _mat(Color(0.22, 0.48, 0.16), 0.8)
	var petal := _mat(Color(1.0, 0.86, 0.18), 0.55, 0.0, 0.35)
	var petal_w := _mat(Color(0.98, 0.96, 0.85), 0.55, 0.0, 0.25)
	var trumpet := _mat(Color(1.0, 0.6, 0.08), 0.5, 0.0, 0.5)
	for i in n:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * r
		var x := c.x + cos(a) * d
		var z := c.z + sin(a) * d
		var y := _gy(x, z)
		var h := rng.randf_range(1.5, 2.6)
		var lean := Vector3(rng.randf_range(-0.2, 0.2), 0, rng.randf_range(-0.2, 0.2))
		var base := Vector3(x, y, z)
		var tip := base + (Vector3.UP + lean).normalized() * h
		_beam(base, tip, 0.05, stem, 4)
		# A leaf or two, the flower nodding sideways.
		var la := rng.randf() * TAU
		_bx(Vector3(0.12, h * 0.6, 0.03), stem, Transform3D(Basis(Vector3.UP, la) * Basis(Vector3.BACK, 0.25), base + Vector3.UP * h * 0.3))
		var face := Vector3(cos(la + 1.4), -0.25, sin(la + 1.4)).normalized()
		var fb := Basis(Quaternion(Vector3.UP, face))
		parts.part(_cyl(0.42, 0.06, -1.0, 6), petal if rng.randf() < 0.82 else petal_w, Transform3D(fb, tip))
		parts.part(_cyl(0.13, 0.32, 0.18, 6), trumpet, Transform3D(fb, tip + face * 0.17))


# ================================================================ the ground
func _ground(g0: Node) -> void:
	var g := _group("Ground", g0)
	# The east field (grass), the storage lane and the midway (dirt), the
	# carnival lawn, the promenade (paving), the parking (asphalt).
	_floor("Field", Rect2(SX1, Z0, X1 - SX1, SZ1 - Z0), 0.0, lawn, g, "grass")
	_floor("StorageLane", Rect2(RX1, WALL_Z, SX0 - RX1, SZ1 - WALL_Z), 0.0, dirt, g, "sand")
	_floor("WestVendors", Rect2(RX1, SZ1, -50.0 - RX1, 10.0 - SZ1), 0.0, dirt, g, "sand")
	_floor("RoadFoot", Rect2(X0, ROAD_FOOT, RX1 - X0, 10.0 - ROAD_FOOT), 0.0, asphalt, g, "asphalt")
	_floor_minus("Carnival", Rect2(-50, SZ1, 106, 10.0 - SZ1), [FSQ], 0.0, lawn, g, "grass")
	_floor("EastVendors", Rect2(SX1, SZ1, X1 - SX1, 10.0 - SZ1), 0.0, dirt, g, "sand")
	_floor_minus("Promenade", Rect2(-24, 10, 136, BW.position.y - 10), [FSQ, Rect2(-24, FUNH.position.y, FUNH.end.x + 24, FUNH.size.y)], 0.0, paving, g, "concrete")
	_floor_minus("Parking", Rect2(X0, 10, -24.0 - X0, Z1 - 10), [Rect2(FUNH.position.x, FUNH.position.y, -24.0 - FUNH.position.x, FUNH.size.y), STAGE], 0.0, asphalt, g, "asphalt")
	_floor("Boardwalk", BW, 0.0, planks, g, "wood", 0.6)
	_floor("ShoreLedge", Rect2(BW.position.x, BW.end.y, BW.size.x, SHORE_Z - BW.end.y), 0.0, stone, g, "concrete", 1.0)
	_floor("Pier", PIER, 0.0, planks, g, "wood", 0.6)
	# Parking paint, cracks, mud puddles on the midway.
	var white_p := _mat(Color(0.86, 0.86, 0.82, 0.8), 0.7)
	var bays: Array = []
	for row: float in [16.0, 40.0]:
		var x := -146.0
		while x < -50.0:
			if not (row > 30.0 and x > -128.0 and x < -84.0):

				bays.append(Transform3D(Basis.from_scale(Vector3(0.22, 0.02, 8.0)), Vector3(x, 0.012, row)))
			x += 6.0
	_scatter("BayLines", _box(Vector3.ONE), white_p, bays, [], g, false)
	var wet := _mat(Color(0.12, 0.09, 0.07, 0.75), 0.08, 0.2)
	var pud: Array = []
	for i in 34:
		var p := Vector3(rng.randf_range(-130, 145), 0.012, rng.randf_range(-32, 8))
		if p.x > -52.0 and p.x < 58.0:
			continue
		var r := rng.randf_range(0.8, 2.6)
		pud.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(r, 0.01, r * rng.randf_range(0.5, 1.0))), p))
	_scatter("MudPuddles", _cyl(1.0, 1.0, -1.0, 14), wet, pud, [], g, false)
	# Trampled petals and festival litter everywhere on the midway.
	var pet: Array = []
	var pcol: Array = []
	for i in 900:
		var p := Vector3(rng.randf_range(-132, 148), 0.03, rng.randf_range(-54, 24))
		if p.x > SX0 and p.x < SX1 and p.z < SZ1:
			continue
		if Vector2(p.x, p.z).distance_to(FOUNT) < ICE_R + 1.5:
			continue
		pet.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(0.35, 0.03, 0.22)), p))
		pcol.append(Color(1.0, 0.85, 0.2) if rng.randf() < 0.7 else Color(0.95, 0.95, 0.85))
	_scatter("Petals", _box(Vector3.ONE), _vertex_color_mat(0.7), pet, pcol, g, false)


# ================================================================ the summit
func _summit(g0: Node) -> void:
	var g := _group("Summit", g0)
	# The hill under the summit lawn: solid stone (its faces are the walls
	# round the storage lane), the lawn on top. Two storage recesses go into
	# its south face.
	var top_t := 0.3
	var y_top := HY - top_t
	_col_box("SummitA", Vector3(SX0 - X0, HY, ROAD_TOP - Z0), _at(Vector3((X0 + SX0) * 0.5, HY * 0.5, (Z0 + ROAD_TOP) * 0.5)), terrain, "grass")
	# (B: x -134..-20, z -70..-56, with the recesses' openings below 5 m)
	var rec := [Vector2(-100, -90), Vector2(-62, -52)]
	_col_box("SummitBTop", Vector3(SX0 - RX1, HY - 5.0, WALL_Z - ROAD_TOP), _at(Vector3((RX1 + SX0) * 0.5, 5.0 + (HY - 5.0) * 0.5, (ROAD_TOP + WALL_Z) * 0.5)), terrain, "grass")
	# (the mouths flare out 3 m each side: slanted jambs, no corner to snag on)
	var fl := 3.0
	var xs := [RX1, rec[0].x - fl, rec[0].y + fl, rec[1].x - fl, rec[1].y + fl, SX0]
	for i in 3:
		var a: float = xs[i * 2]
		var b: float = xs[i * 2 + 1]
		_col_box("SummitBLow", Vector3(b - a, 5.0, WALL_Z - ROAD_TOP), _at(Vector3((a + b) * 0.5, 2.5, (ROAD_TOP + WALL_Z) * 0.5)), terrain, "concrete")
	for r: Vector2 in rec:
		_col_box("RecessBack", Vector3(r.y - r.x + fl * 2.0, 5.0, 8.0), _at(Vector3((r.x + r.y) * 0.5, 2.5, ROAD_TOP + 4.0)), terrain, "concrete")
		for e: Array in [[r.x, -1.0], [r.y, 1.0]]:
			var ex: float = e[0]
			var sx: float = e[1]
			var jamb := PackedVector3Array()
			for y: float in [0.0, 5.0]:
				jamb.append_array([Vector3(ex + sx * fl, y, WALL_Z), Vector3(ex + sx * fl, y, ROAD_TOP + 8.0), Vector3(ex, y, ROAD_TOP + 8.0)])
			_hull_body("RecessJamb", jamb, Transform3D.IDENTITY, castle, terrain, "concrete")
		_floor("RecessFloor", Rect2(r.x - fl, ROAD_TOP + 8.0, r.y - r.x + fl * 2.0, WALL_Z - ROAD_TOP - 8.0), 0.0, dirt, g, "sand")
	# The look: stone faces, the lawn on top, the recess insides.
	_bx(Vector3(SX0 - X0, y_top, ROAD_TOP - Z0), castle, _at(Vector3((X0 + SX0) * 0.5, y_top * 0.5, (Z0 + ROAD_TOP) * 0.5)))
	_bx(Vector3(SX0 - RX1, y_top - 5.0, WALL_Z - ROAD_TOP), castle, _at(Vector3((RX1 + SX0) * 0.5, 5.0 + (y_top - 5.0) * 0.5, (ROAD_TOP + WALL_Z) * 0.5)))
	for i in 3:
		var a: float = xs[i * 2]
		var b: float = xs[i * 2 + 1]
		_bx(Vector3(b - a, 5.0, WALL_Z - ROAD_TOP), castle, _at(Vector3((a + b) * 0.5, 2.5, (ROAD_TOP + WALL_Z) * 0.5)))
	for r: Vector2 in rec:
		_bx(Vector3(r.y - r.x, 5.0, 8.0), castle, _at(Vector3((r.x + r.y) * 0.5, 2.5, ROAD_TOP + 4.0)))
		# Inside: plank walls, a lantern, old doors smashed open.
		_bx(Vector3(r.y - r.x - 0.2, 4.8, 0.1), wood, _at(Vector3((r.x + r.y) * 0.5, 2.4, ROAD_TOP + 8.06)))
		_bx(Vector3(r.y - r.x + fl * 2.0, 0.6, 0.8), wood, _at(Vector3((r.x + r.y) * 0.5, 4.7, WALL_Z - 0.3)))
		_ball(0.4, _glow(Color(1.0, 0.7, 0.35), 3.0), _at(Vector3((r.x + r.y) * 0.5, 3.8, ROAD_TOP + 7.6)))
		for s: float in [-1.0, 1.0]:
			_bx(Vector3(4.0, 0.2, 2.2), wood, Transform3D(Basis(Vector3.UP, s * 0.4), Vector3((r.x + r.y) * 0.5 + s * 2.4, 0.1, WALL_Z - 3.5)))
		_sign("STORAGE", Vector3((r.x + r.y) * 0.5, 5.6, WALL_Z + 0.05), Vector3(0, 0, 1), 90, Color(0.95, 0.88, 0.7), g)
	# The summit lawn (A and B) and the paved terrace round the tower.
	_bx(Vector3(SX0 - X0, top_t, ROAD_TOP - Z0), lawn_hill, _at(Vector3((X0 + SX0) * 0.5, y_top + top_t * 0.5, (Z0 + ROAD_TOP) * 0.5)))
	_bx(Vector3(SX0 - RX1, top_t, WALL_Z - ROAD_TOP), lawn_hill, _at(Vector3((RX1 + SX0) * 0.5, y_top + top_t * 0.5, (ROAD_TOP + WALL_Z) * 0.5)))
	_own(_mi("TowerTerrace", _cyl(TOWER_R + 6.0, 0.06, -1.0, 40), paving, _at(TOWER + Vector3.UP * 0.03)), g)
	# The parapet over the storage lane (crenellated) and down the west edge
	# of summit B over the road.
	_blk("SummitParapet", RX1, SX0, HY - 0.2, HY + 1.2, WALL_Z - 1.2, WALL_Z, castle, terrain, "concrete")
	_blk("SummitParapetW", RX1, RX1 + 1.2, HY - 0.2, HY + 1.2, ROAD_TOP, WALL_Z - 1.2, castle, terrain, "concrete")
	var x := RX1 + 1.0
	while x < SX0 - 1.0:
		_bx(Vector3(1.2, 0.8, 1.3), castle, _at(Vector3(x, HY + 1.6, WALL_Z - 0.6)))
		x += 2.6
	# The lookout bastion: stone stairs up from the west (a stone parapet on
	# them), a steel-edged ramp up from the east.
	_blk("Bastion", BAST.position.x, BAST.end.x, HY - 0.2, LOOK_Y, BAST.position.y, BAST.end.y, castle, terrain, "concrete")
	_bx(Vector3(BAST.size.x, 0.1, BAST.size.y), paving, _at(Vector3(BAST.get_center().x, LOOK_Y + 0.05, BAST.get_center().y)))
	_blk("BastionParapet", BAST.position.x, BAST.end.x, LOOK_Y, LOOK_Y + 1.2, BAST.end.y - 1.0, BAST.end.y, castle, terrain, "concrete")
	x = BAST.position.x + 1.0
	while x < BAST.end.x:
		_bx(Vector3(1.1, 0.8, 1.1), castle, _at(Vector3(x, LOOK_Y + 1.6, BAST.end.y - 0.5)))
		x += 2.4
	var rise := LOOK_Y - HY
	_kicker("LookoutStairs", Vector3(-102, HY, -86), -PI * 0.5, 18.0, 8.0, rise, castle, g, 0.0, "concrete")
	_kicker("LookoutSteel", Vector3(-46, HY, -86), PI * 0.5, 18.0, 8.0, rise, _tex_mat(Color(0.42, 0.44, 0.47), "asphalt", 0.5, 0.5, 0.6), g, 0.0, "metal")
	# Steps drawn on the stairs; the stone parapet beside them.
	for k in 12:
		var t := (k + 0.5) / 12.0
		_bx(Vector3(0.12, 0.06, 8.0), _mat(Color(0.3, 0.28, 0.26), 0.9), Transform3D(Basis(Vector3.BACK, atan2(rise, 18.0)), Vector3(-102 + 18.0 * t, HY + rise * t + 0.04, -86)))
	_pblock("StairParapet", -102, -84, -82, -81, HY - 0.5, HY + 1.2, LOOK_Y + 1.2, HY + 1.2, LOOK_Y + 1.2, castle, terrain)
	_rail(Vector3(-64, LOOK_Y, -81.6), Vector3(-46, HY, -81.6), 1.2, yellow)
	_bx(Vector3(18.4, 0.12, 0.4), _mat(Color(1.0, 0.75, 0.1), 0.5, 0.6), Transform3D(Basis(Vector3.BACK, -atan2(rise, 18.0)), Vector3(-55, (HY + LOOK_Y) * 0.5 + 0.06, -82.0)))
	# A telescope and a bench up top; banners on the lookout.
	_cy(0.15, 1.4, iron, _at(Vector3(-66, LOOK_Y + 0.7, -88.6)))
	_cy(0.25, 1.4, steel, Transform3D(Basis(Vector3.RIGHT, PI * 0.4), Vector3(-66, LOOK_Y + 1.5, -89.0)))
	for bx: float in [-80.0, -68.0]:
		_bx(Vector3(0.1, 4.0, 2.2), _mat(Color(0.95, 0.8, 0.15), 0.8), _at(Vector3(bx, LOOK_Y + 3.0, -89.9)))
		_beam(Vector3(bx, LOOK_Y, -89.8), Vector3(bx, LOOK_Y + 5.2, -89.8), 0.08, iron)
	# The road turnout: painted bay, a lamp; the summit's lanterns.
	_bx(Vector3(14, 0.02, 18), _mat(Color(0.2, 0.2, 0.22), 0.8), _at(Vector3(-142, HY + 0.012, -80)))
	for p: Vector3 in [Vector3(-104, HY, -60), Vector3(-60, HY, -60), Vector3(-30, HY, -62), Vector3(-134, HY, -88)]:
		_lantern(p, g)
	# Picnic benches and festival flags on the summit lawn.
	_picnic(Vector3(-96, HY, -59.2), 0.0, g)
	_string(Vector3(-104, HY + 5.5, -60), Vector3(-60, HY + 5.5, -60), 1.4)
	_string(Vector3(-60, HY + 5.5, -60), Vector3(-30, HY + 5.5, -62), 1.0)
	# Spooky dressing: a scarecrow, pumpkins by the tower.
	_scarecrow(Vector3(-52, HY, -73), 0.4, g)
	_carpet(Rect2(-130, -80, 108, 22), 1800, g)
	_tall_daffs(Vector3(-62, 0, -68), 5.0, 70)
	_tall_daffs(Vector3(-100, 0, -72), 4.0, 50)
	_pumpkin(Vector3(-118, HY, -70), 0.3, 0.8, g)
	_pumpkin(Vector3(-148.8, HY, -72), -0.4, 0.7, g)


# ================================================================ Castle Craig
func _tower(g0: Node) -> void:
	var g := _group("CastleCraig", g0)
	var h := 30.0
	_col_cyl("TowerBody", TOWER_R, h, TOWER + Vector3.UP * h * 0.5, terrain)
	var segs := 28
	for i in segs:
		var a := TAU * (i + 0.5) / segs
		var bs := Basis(Vector3.UP, -a + PI * 0.5)
		var p := TOWER + Vector3(cos(a), 0, sin(a)) * (TOWER_R - 0.6)
		_bx(Vector3(TAU * TOWER_R / segs + 0.3, h, 1.4), castle, Transform3D(bs, p + Vector3.UP * h * 0.5))
		# The corbel ring and the battlements.
		var q := TOWER + Vector3(cos(a), 0, sin(a)) * (TOWER_R + 0.4)
		_bx(Vector3(TAU * (TOWER_R + 0.4) / segs + 0.3, 1.4, 1.2), castle, Transform3D(bs, q + Vector3.UP * (h - 0.4)))
		if i % 2 == 0:
			_bx(Vector3(1.4, 1.8, 1.3), castle, Transform3D(bs, q + Vector3.UP * (h + 1.2)))
			_bx(Vector3(0.6, 0.8, 0.7), castle, Transform3D(bs, q + Vector3.UP * (h - 1.5)))
	# Arched windows (lit), the door, the flag.
	var lit := _glow(Color(1.0, 0.72, 0.38), 2.2)
	var dark := _mat(Color(0.05, 0.04, 0.05), 0.9)
	for row in 3:
		for k in 6:
			var a := PI * 0.15 + PI * 0.7 * (k + 0.5 * (row % 2)) / 6.0
			var bs := Basis(Vector3.UP, -a + PI * 0.5)
			var p := TOWER + Vector3(cos(a), 0, sin(a)) * (TOWER_R + 0.06)
			var y := 8.0 + row * 7.0
			var m := lit if (row + k) % 3 != 0 else dark
			_bx(Vector3(1.5, 2.4, 0.1), m, Transform3D(bs, p + Vector3.UP * y))
			parts.part(_cyl(0.75, 0.1, -1.0, 10), m, Transform3D(bs * Basis(Vector3.RIGHT, PI * 0.5), p + Vector3.UP * (y + 1.2)))
	var door := TOWER + Vector3(0, 0, TOWER_R + 0.08)
	_bx(Vector3(3.4, 5.0, 0.12), _mat(Color(0.25, 0.15, 0.1), 0.8), _at(door + Vector3.UP * 2.5))
	parts.part(_cyl(1.7, 0.12, -1.0, 12), _mat(Color(0.25, 0.15, 0.1), 0.8), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), door + Vector3.UP * 5.0))
	_cy(0.2, 9.0, steel, _at(TOWER + Vector3.UP * (h + 5.5)), -1.0, 6)
	var pen := PrismMesh.new()
	pen.size = Vector3(2.4, 5.0, 0.08)
	pen.left_to_right = 0.5
	parts.part(pen, _mat(Color(0.85, 0.15, 0.2), 0.8), Transform3D(Basis(Vector3.BACK, -PI * 0.5), TOWER + Vector3(2.6, h + 8.6, 0)))
	_sign("CASTLE CRAIG", TOWER + Vector3(0, 6.6, TOWER_R + 0.2), Vector3(0, 0, 1), 150, Color(1.0, 0.9, 0.7), g)
	# A lantern glow in the battlements, a string of bulbs down to the lawn.
	for k in 8:
		var a := TAU * k / 8.0
		_ball(0.35, _glow(Color(1.0, 0.6, 0.25), 3.0), _at(TOWER + Vector3(cos(a) * (TOWER_R + 0.6), h + 0.6, sin(a) * (TOWER_R + 0.6))))
	_string(TOWER + Vector3(TOWER_R * 0.7, h - 1.0, TOWER_R * 0.7), Vector3(-104, HY + 5.5, -60), 2.0, 1.8)
	_string(TOWER + Vector3(-TOWER_R * 0.5, h - 1.0, TOWER_R * 0.85), Vector3(-134, HY + 5.5, -88), 2.0, 1.8)


# ================================================================ access road
func _road(g0: Node) -> void:
	var g := _group("AccessRoad", g0)
	var rl := ROAD_FOOT - ROAD_TOP
	_pblock("RoadRamp", X0, RX1, ROAD_TOP, ROAD_FOOT, -0.5, HY, HY, 0.0, 0.0, asphalt, g, "asphalt")
	# The road's east side: a stone wall up from the vendors with a railing
	# on it (the fence that keeps the return road open).
	var ze := ROAD_FOOT - 4.0
	var yb := HY * (ROAD_FOOT - WALL_Z) / rl
	_pblock("RoadWall", RX1, RX1 + 1.2, WALL_Z, ze, -0.5, yb + 0.1, yb + 0.1, HY * 4.0 / rl + 0.1, HY * 4.0 / rl + 0.1, castle, terrain)
	var a := Vector3(RX1 + 0.6, yb, WALL_Z)
	var b := Vector3(RX1 + 0.6, HY * 4.0 / rl, ze)
	_rail(a, b, 1.2, iron)
	# Centre dashes, edge lines, reflector posts.
	var dash: Array = []
	var edge: Array = []
	var z := ROAD_TOP + 2.0
	var slope := atan2(HY, rl)
	while z < ROAD_FOOT + 16.0:
		var y := _gy(-142.0, z) + 0.025
		var bs := Basis(Vector3.RIGHT, slope if z < ROAD_FOOT else 0.0)
		dash.append(Transform3D(bs * Basis.from_scale(Vector3(0.3, 0.02, 3.0)), Vector3(-142, y, z)))
		z += 6.0
	for s: float in [-148.6, -135.4]:
		edge.append(Transform3D(Basis(Vector3.RIGHT, slope) * Basis.from_scale(Vector3(0.25, 0.02, sqrt(rl * rl + HY * HY))), Vector3(s, HY * 0.5 + 0.025, (ROAD_TOP + ROAD_FOOT) * 0.5)))
	_scatter("RoadDashes", _box(Vector3.ONE), _glow(Color(1.0, 0.8, 0.2), 0.4), dash, [], g, false)
	_scatter("RoadEdges", _box(Vector3.ONE), _mat(Color(0.9, 0.9, 0.86), 0.7), edge, [], g, false)
	_sign("CASTLE CRAIG  >", Vector3(-149.8, 5.0, -20), Vector3(1, 0, 0), 110, Color(0.95, 0.9, 0.7), g)


# ================================================================ the hill
func _hill(g0: Node) -> void:
	var g := _group("DaffodilHill", g0)
	# The slope: strips of grass and mud (low grip) down the hill, one solid
	# wedge each (their tops are one plane).
	var strips := [[Z0, -76.0, false], [-76.0, -70.0, true], [-70.0, -64.0, false], [-64.0, -54.0, true], [-54.0, -44.0, false], [-44.0, -40.0, true], [-40.0, SZ1, false]]
	for s: Array in strips:
		var za: float = s[0]
		var zb: float = s[1]
		var wet: bool = s[2]
		_pblock("Hill", SX0, SX1, za, zb, -0.5, HY, 0.0, HY, 0.0, mud if wet else lawn_hill, terrain, "mud" if wet else "grass")
	# The retaining walls: down the hill's west end over the storage lane and
	# along its south edge over the carnival (a parapet on top).
	_pblock("HillWallW", SX0 - 1.2, SX0, WALL_Z, SZ1 + 1.2, -0.5, HY + 1.2, HY + 1.2, HY + 1.2, HY + 1.2, castle, terrain)
	_pblock("HillWallS", SX0 - 1.2, SX1, SZ1, SZ1 + 1.2, -0.5, _sy(SX0 - 1.2) + 1.2, 1.2, _sy(SX0 - 1.2) + 1.2, 1.2, castle, terrain)
	var x := SX0
	while x < SX1 - 4.0:
		_bx(Vector3(1.2, 0.8, 1.3), castle, Transform3D(Basis(Vector3.BACK, 0.0), Vector3(x, _sy(x) + 1.6, SZ1 + 0.6)))
		x += 3.0
	# Muddy sheen on the mud lanes, wheel ruts.
	var sheen := _mat(Color(0.2, 0.15, 0.12, 0.55), 0.05, 0.3)
	var ruts: Array = []
	var slope := atan2(HY, SX1 - SX0)
	for zc: float in [-73.0, -59.0, -42.0]:
		for k in 10:
			var px := rng.randf_range(SX0 + 3, SX1 - 3)
			var pz := zc + rng.randf_range(-2.5, 2.5)
			var r := rng.randf_range(1.2, 3.0)
			ruts.append(Transform3D(Basis(Vector3.FORWARD, -slope) * Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(r, 0.01, r * 0.6)), Vector3(px, _sy(px) + 0.03, pz)))
	_scatter("MudSheen", _cyl(1.0, 1.0, -1.0, 14), sheen, ruts, [], g, false)
	# The mudslide down the big mud lane (z -64..-54), top to the field.
	var down := Vector3(SX1 - SX0, -HY, 0).normalized()
	var up := Vector3(HY, SX1 - SX0, 0).normalized()
	var ms := Node3D.new()
	ms.name = "Mudslide"
	ms.set_script(load("res://scripts/battle/daffodil_mudslide.gd"))
	ms.set("length", Vector3(SX1 - SX0, HY, 0).length() + 6.0)
	ms.set("width", 10.0)
	ms.transform = Transform3D(Basis.looking_at(down, up), Vector3(SX0 + 1.0, _sy(SX0 + 1.0), -59))
	var wave := Node3D.new()
	wave.name = "Wave"
	var mm := _mat(Color(0.26, 0.17, 0.1), 0.25, 0.1)
	for k in 9:
		var t := (k - 4) / 4.0
		wave.add_child(_mi("Mud%d" % k, _sphere(1.0, 10), mm, Transform3D(Basis.from_scale(Vector3(1.8, 1.1 + 0.5 * (1.0 - absf(t)), 2.6)), Vector3(t * 4.4, 0.3, rng.randf_range(-0.5, 0.5)))))
	for k in 6:
		wave.add_child(_mi("Clod%d" % k, chunks[k % chunks.size()], _mat(Color(0.35, 0.3, 0.26), 0.9), Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, rng.randf())) * Basis.from_scale(Vector3.ONE * rng.randf_range(0.6, 1.1)), Vector3(rng.randf_range(-4.5, 4.5), 1.2, rng.randf_range(-1.5, 1.5)))))
	for k in 10:
		wave.add_child(_mi("Flower%d" % k, _cyl(0.4, 0.06, -1.0, 6), _mat(Color(1.0, 0.85, 0.2), 0.6, 0.0, 0.4), Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf())), Vector3(rng.randf_range(-4.8, 4.8), rng.randf_range(1.0, 2.2), rng.randf_range(-2, 2)))))
	ms.add_child(wave)
	_own(ms, g)
	# Warning at the top of the slide lane.
	_sign("! MUDSLIDE !", Vector3(SX0 + 2.0, HY + 3.4, -65.2), Vector3(1, 0, 0), 90, Color(1.0, 0.75, 0.2), g)
	_cy(0.12, 3.0, wood, _at(Vector3(SX0 + 2.0, HY + 1.5, -65.6)), -1.0, 6)
	# Rocks and broken equipment with clear silhouettes along the lanes.
	var rocks := [Vector3(-6, 0, -76), Vector3(10, 0, -72), Vector3(30, 0, -50), Vector3(12, 0, -80), Vector3(48, 0, -50)]
	var rmat := _tex_mat(Color(0.5, 0.48, 0.46), "stone", 0.3)
	for p: Vector3 in rocks:
		var s := rng.randf_range(2.6, 3.6)
		var q := Vector3(p.x, _sy(p.x), p.z)
		_own(_mi("Rock", chunks[rng.randi() % 2 + 1], rmat, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(s, s * 0.7, s)), q + Vector3.DOWN * 0.3)), g)
		_col_cyl("RockCol", s * 0.42, s * 1.2, q + Vector3.UP * s * 0.3, g)
	_tractor(Vector3(31, _sy(31.0), -75), 0.5, g)
	_wagon(Vector3(-8, _sy(-8.0), -46), -0.3, g)
	_scarecrow(Vector3(12, _sy(12.0), -54), 0.6, g)
	_scarecrow(Vector3(46, _sy(46.0), -76), -0.4, g)
	_scarecrow(Vector3(-10, _sy(-10.0), -72), 1.2, g)
	# The tall daffodils (soft cover) on the grass strips; short ones
	# everywhere as a carpet.
	for c: Vector3 in [Vector3(-8, 0, -80), Vector3(14, 0, -84), Vector3(32, 0, -68), Vector3(6, 0, -50), Vector3(30, 0, -38), Vector3(48, 0, -50), Vector3(-12, 0, -40)]:
		_tall_daffs(c, rng.randf_range(5.0, 7.0), 120)
	_carpet(Rect2(SX0 + 1.0, Z0 + 1.0, SX1 - SX0 - 1.0, SZ1 - Z0 - 2.0), 3200, g)
	# Lanterns on the hill (string from post to post), a sign at the top.
	_lantern(Vector3(-14, _sy(-14.0), -88.6), g)
	_lantern(Vector3(22, _sy(22.0), -88.6), g)
	_lantern(Vector3(50, _sy(50.0), -88.6), g)
	_string(Vector3(-14, _sy(-14.0) + 5.5, -88.6), Vector3(22, _sy(22.0) + 5.5, -88.6), 1.2)
	_string(Vector3(22, _sy(22.0) + 5.5, -88.6), Vector3(50, _sy(50.0) + 5.5, -88.6), 1.2)
	_sign("FIELD OF SCREAMS", Vector3(SX0 + 0.8, HY + 4.6, -86), Vector3(1, 0, 0), 150, Color(1.0, 0.85, 0.2), g)


## Short daffodils (a yellow carpet, no collision) over `r`.
func _carpet(r: Rect2, n: int, g: Node) -> void:
	var xf: Array = []
	var cols: Array = []
	var tries := 0
	while xf.size() < n and tries < n * 4:
		tries += 1
		var x := rng.randf_range(r.position.x, r.end.x)
		var z := rng.randf_range(r.position.y, r.end.y)
		if sin(x * 0.11 + z * 0.07) < -0.45 and rng.randf() < 0.85:
			continue
		var s := rng.randf_range(0.35, 0.65)
		xf.append(Transform3D(Basis.from_scale(Vector3(s, s * 0.55, s)), Vector3(x, _gy(x, z) + 0.2, z)))
		cols.append(Color(1.0, 0.82, 0.12) if rng.randf() < 0.8 else Color(0.98, 0.97, 0.88))
	var m := _vertex_color_mat(0.6)
	m.emission_enabled = true
	m.emission = Color(0.35, 0.28, 0.02)
	m.emission_energy_multiplier = 0.6
	_scatter("Daffodils", _sphere(0.35, 6), m, xf, cols, g, false)


## A rusted old tractor (solid), on the slope.
func _tractor(at: Vector3, yaw: float, parent: Node) -> void:
	var slope := atan2(HY, SX1 - SX0)
	var b := Basis(Vector3.FORWARD, -slope) * Basis(Vector3.UP, yaw)
	_col_box("Tractor", Vector3(5.0, 4.0, 8.0), Transform3D(b, at + b * Vector3(0, 2.0, 0)), parent, "metal")
	var red2 := _mat(Color(0.55, 0.12, 0.08), 0.85, 0.3)
	_bx(Vector3(3.0, 2.2, 5.0), red2, Transform3D(b, at + b * Vector3(0, 2.4, -1.2)))
	_bx(Vector3(3.2, 2.6, 2.6), red2, Transform3D(b, at + b * Vector3(0, 3.5, 2.2)))
	_bx(Vector3(3.0, 0.15, 2.8), rust, Transform3D(b, at + b * Vector3(0, 4.9, 2.2)))
	_cy(0.3, 2.0, black, Transform3D(b, at + b * Vector3(0.8, 4.4, -2.6)), 0.25, 8)
	for s: float in [-1.0, 1.0]:
		_cy(2.0, 1.2, black, Transform3D(b * Basis(Vector3.FORWARD, PI * 0.5), at + b * Vector3(s * 2.2, 2.0, 2.4)), -1.0, 16)
		_cy(1.1, 0.8, black, Transform3D(b * Basis(Vector3.FORWARD, PI * 0.5), at + b * Vector3(s * 1.9, 1.1, -3.0)), -1.0, 12)
	_bx(Vector3(1.2, 0.8, 0.1), _glow(Color(1.0, 0.85, 0.5), 0.8), Transform3D(b, at + b * Vector3(0, 2.6, -3.75)))


## A tipped-over hay wagon (solid), bales spilled.
func _wagon(at: Vector3, yaw: float, parent: Node) -> void:
	var slope := atan2(HY, SX1 - SX0)
	var b := Basis(Vector3.FORWARD, -slope) * Basis(Vector3.UP, yaw)
	_col_box("Wagon", Vector3(5.0, 3.2, 10.0), Transform3D(b, at + b * Vector3(0, 1.6, 0)), parent, "wood")
	_bx(Vector3(5.0, 0.4, 10.0), wood, Transform3D(b, at + b * Vector3(0, 1.4, 0)))
	for s: float in [-1.0, 1.0]:
		_bx(Vector3(0.2, 1.4, 10.0), wood, Transform3D(b, at + b * Vector3(s * 2.4, 2.3, 0)))
		for z: float in [-3.5, 3.5]:
			_cy(1.0, 0.4, wood, Transform3D(b * Basis(Vector3.FORWARD, PI * 0.5), at + b * Vector3(s * 2.6, 1.0, z)), -1.0, 12)
	for k in 4:
		_bx(Vector3(2.2, 1.2, 1.4), straw, Transform3D(b * Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)), at + b * Vector3(rng.randf_range(-1.2, 1.2), 2.2, -3.6 + k * 2.4)))


# ================================================================ the east field
func _field(g0: Node) -> void:
	var g := _group("EastField", g0)
	_tall_daffs(Vector3(78, 0, -80), 8.0, 160)
	_tall_daffs(Vector3(104, 0, -66), 9.0, 180)
	_tall_daffs(Vector3(132, 0, -82), 7.0, 120)
	_tall_daffs(Vector3(122, 0, -48), 6.0, 90)
	_tall_daffs(Vector3(84, 0, -44), 5.0, 70)
	_carpet(Rect2(SX1 + 1.0, Z0 + 1.0, X1 - SX1 - 2.0, SZ1 - Z0 - 3.0), 4200, g)
	# Mud on the runout at the foot of the slide lane.
	_own(_mi("RunoutMud", _cyl(9.0, 0.03, -1.0, 24), _mat(Color(0.2, 0.14, 0.09), 0.2, 0.2), Transform3D(Basis.from_scale(Vector3(1.4, 1, 0.8)), Vector3(SX1 + 8, 0.015, -59))), g)
	# Giant jack-o'-lanterns, hay bales, scarecrows, a rusted plough.
	for p: Array in [[Vector3(96, 0, -84), 0.3, 1.2], [Vector3(148.6, 0, -66), -1.4, 1.0], [Vector3(118, 0, -67), 0.9, 1.3], [Vector3(76, 0, -48), -0.2, 0.9], [Vector3(147.6, 0, -40), 2.6, 1.1]]:
		_pumpkin(p[0], p[1], p[2], g)
	_scarecrow(Vector3(90, 0, -66), 0.3, g)
	_scarecrow(Vector3(132, 0, -68), -0.6, g)
	for p: Array in [[Vector3(110, 0, -88.8), 0.0], [Vector3(148.8, 0, -52), PI * 0.5], [Vector3(76, 0, -88.8), 0.0]]:
		var at: Vector3 = p[0]
		var b := Basis(Vector3.UP, p[1])
		_col_box("HayRow", Vector3(9.0, 2.6, 2.4), Transform3D(b, at + Vector3.UP * 1.3), g, "wood")
		for k in 4:
			_bx(Vector3(2.1, 1.25, 2.3), straw, Transform3D(b, at + b * Vector3(-3.3 + k * 2.2, 0.62, 0)))
		for k in 3:
			_bx(Vector3(2.1, 1.25, 2.3), straw, Transform3D(b, at + b * Vector3(-2.2 + k * 2.2, 1.9, 0)))
	var rmat := _tex_mat(Color(0.5, 0.48, 0.46), "stone", 0.3)
	for p: Vector3 in [Vector3(104, 0, -76), Vector3(84, 0, -66), Vector3(126, 0, -70)]:
		var s := rng.randf_range(2.4, 3.2)
		_own(_mi("Rock", chunks[rng.randi() % 2 + 1], rmat, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(s, s * 0.7, s)), p + Vector3.DOWN * 0.3)), g)
		_col_cyl("RockCol", s * 0.42, s * 1.2, p + Vector3.UP * s * 0.3, g)
	for p: Vector3 in [Vector3(64, 0, -86), Vector3(108, 0, -50), Vector3(144, 0, -86)]:
		_lantern(p, g, Color(1.0, 0.55, 0.15))
	_string(Vector3(64, 5.5, -86), Vector3(108, 5.5, -50), 1.5)
	_string(Vector3(108, 5.5, -50), Vector3(144, 5.5, -86), 1.5)
	# Balloons tied to the scarecrows, drifting.
	_balloons(Vector3(90, 5.0, -66), g)
	_balloons(Vector3(-52, HY + 5.0, -73), g)


## A bunch of balloons on strings (high up: looks only).
func _balloons(at: Vector3, _g: Node) -> void:
	var cols := [Color(0.95, 0.2, 0.3), Color(0.6, 0.3, 0.95), Color(1.0, 0.8, 0.15), Color(0.3, 0.85, 0.6), Color(1.0, 0.5, 0.1)]
	for k in 6:
		var p := at + Vector3(rng.randf_range(-1.6, 1.6), rng.randf_range(3.0, 5.5), rng.randf_range(-1.6, 1.6))
		_beam(at, p, 0.02, white, 3)
		_ball(0.75, _mat(cols[k % cols.size()], 0.25, 0.0, 0.25), Transform3D(Basis.from_scale(Vector3(1, 1.2, 1)), p + Vector3.UP * 0.8), 10)


# ================================================================ storage lane
func _storage(g0: Node) -> void:
	var g := _group("StorageLane", g0)
	# Supply stacks (solid, tight to the wall), cable drums, a generator.
	var spots := [[Vector3(-112, 0, -53.6), 0.0], [Vector3(-76, 0, -53.6), 0.0], [Vector3(-36, 0, -53.6), 0.0]]
	for s: Array in spots:
		var p: Vector3 = s[0]
		_col_box("Supplies", Vector3(8.0, 3.2, 4.8), _at(p + Vector3.UP * 1.6), g, "wood")
		for k in 3:
			_bx(Vector3(2.5, 1.5, 2.3), wood, _at(p + Vector3(-2.6 + k * 2.6, 0.75, -1.1)))
			_bx(Vector3(2.5, 1.5, 2.3), _mat(Color(0.35, 0.42, 0.55), 0.7), _at(p + Vector3(-2.6 + k * 2.6, 0.75, 1.2)))
		_bx(Vector3(2.5, 1.5, 2.3), wood, _at(p + Vector3(-1.3, 2.25, -1.0)))
		_bx(Vector3(4.8, 1.5, 2.3), _mat(Color(0.75, 0.2, 0.2), 0.7), _at(p + Vector3(1.4, 2.25, 0.9)))
	for p: Vector3 in [Vector3(-119.6, 0, -36.6), Vector3(-116.2, 0, -36.6)]:

		_col_cyl("CableDrum", 1.6, 2.4, p + Vector3.UP * 1.2, g)
		_cy(1.6, 2.4, wood, Transform3D(Basis.IDENTITY, p + Vector3.UP * 1.2), -1.0, 16)
		_cy(1.0, 2.5, black, _at(p + Vector3.UP * 1.2), -1.0, 12)
	# Breakable crates in front of each recess (ram through for the health).
	_crates(Vector3(-95, 0, -57.2), 0.0, 5, g)
	_crates(Vector3(-57, 0, -57.2), 0.0, 4, g)
	# The live cable: a generator with a cut cable sparking on the mud.
	var gen := Vector3(-48, 0, -40)
	_col_box("Generator", Vector3(3.6, 2.6, 2.4), _at(gen + Vector3.UP * 1.3), g, "metal")
	_bx(Vector3(3.6, 2.4, 2.4), _mat(Color(0.9, 0.65, 0.1), 0.5, 0.4), _at(gen + Vector3.UP * 1.25))
	_bx(Vector3(3.0, 0.2, 2.0), black, _at(gen + Vector3.UP * 2.55))
	_beam(gen + Vector3(1.8, 0.8, 0), gen + Vector3(4.0, 0.08, 1.5), 0.1, black, 5)
	_beam(gen + Vector3(4.0, 0.08, 1.5), gen + Vector3(7.0, 0.08, 4.0), 0.1, black, 5)
	_hazard("LiveCable", "damage", gen + Vector3(6.5, 0.8, 3.5), Vector3(1.6, 0.9, 1.6), g, {"dps": 18.0, "pulse_on": 0.8, "pulse_off": 1.8, "fx": "sparks"})
	_sfx_loop("CableBuzz", "res://assets/sfx/buzz_loop.wav", gen + Vector3(6.5, 0.5, 3.5), -10.0, 5.0, g)
	_own(_mi("CableScorch", _cyl(1.6, 0.02, -1.0, 12), _mat(Color(0.05, 0.05, 0.05, 0.7), 0.9), _at(gen + Vector3(6.6, 0.015, 3.6))), g)
	# Lanterns hung along the wall.
	for x: float in [-118.0, -80.0, -42.0]:
		_bx(Vector3(0.15, 0.15, 1.2), iron, _at(Vector3(x, 6.0, WALL_Z + 0.6)))
		_ball(0.45, _glow(Color(1.0, 0.62, 0.28), 2.6), _at(Vector3(x, 5.4, WALL_Z + 1.2)))
	_string(Vector3(-118, 6.0, WALL_Z + 1.2), Vector3(-80, 6.0, WALL_Z + 1.2), 1.0)
	_string(Vector3(-80, 6.0, WALL_Z + 1.2), Vector3(-42, 6.0, WALL_Z + 1.2), 1.0)


# ================================================================ west vendors
func _west_vendors(g0: Node) -> void:
	var g := _group("WestVendors", g0)
	_truck("CornDogs", Vector3(-118, 0, -26), PI, Color(0.95, 0.75, 0.15), "CORN DOGS", g)
	_booth("BoothW1", Vector3(-96, 0, -27), PI, Vector3(10, 4.0, 9), Color(0.85, 0.12, 0.15), g, "CRAFTS")
	_toppled("ToppledW", Vector3(-76, 0, -27), 0.0, Color(0.35, 0.55, 0.85), g, true)
	_canopy("CanopyW", Vector3(-58, 0, -26), 0.0, 10.0, Color(0.6, 0.25, 0.75), g)
	_picnic(Vector3(-122, 0, 4), 0.1, g)
	_picnic(Vector3(-110, 0, 6), -0.2, g)
	_booth("BoothW2", Vector3(-92, 0, 4), 0.0, Vector3(9, 4.0, 8), Color(0.95, 0.5, 0.1), g, "DAFFODIL BULBS")
	_truck("FriedDough", Vector3(-68, 0, 4), 0.0, Color(0.85, 0.3, 0.55), "FRIED DOUGH", g)
	# The fryer's steam vent (it hisses before it bursts).
	_hazard("FryerSteam", "damage", Vector3(-67.5, 1.2, -0.6), Vector3(3.6, 1.2, 1.3), g, {"dps": 14.0, "pulse_on": 1.4, "pulse_off": 3.4, "fx": "steam"})
	_beam(Vector3(-71, 0.3, -0.4), Vector3(-64, 0.3, -0.4), 0.3, rust, 8)
	# String lights across the lane, lanterns.
	for p: Vector3 in [Vector3(-130, 0, -18), Vector3(-104, 0, -18), Vector3(-82, 0, -17.5), Vector3(-56, 0, -18), Vector3(-130, 0, -2), Vector3(-102, 0, -2), Vector3(-80, 0, -1.5), Vector3(-54, 0, -2)]:
		_lantern(p, g)
	for k in 3:
		var xa: float = [-130.0, -104.0, -82.0, -56.0][k]
		var xb: float = [-130.0, -104.0, -82.0, -56.0][k + 1]
		_string(Vector3(xa, 5.5, -18), Vector3(xb, 5.5, -18), 1.2)
		_string(Vector3(xa, 5.5, -2), Vector3(xb, 5.5, -2), 1.2)
		_string(Vector3(xa, 5.5, -18), Vector3(xb, 5.5, -2), 1.8)
	_sign("DAFFODIL FESTIVAL", Vector3(-104, 8.6, -18), Vector3(0, 0, 1), 130, Color(1.0, 0.85, 0.25), g)
	_pumpkin(Vector3(-132, 0, -32), 0.4, 0.9, g)
	_balloons(Vector3(-96, 6.6, -31.6), g)
	# Trash cans (solid), a ticket booth.
	for p: Vector3 in [Vector3(-86, 0, 8.8), Vector3(-133, 0, 8)]:
		_col_cyl("TrashCan", 0.9, 2.0, p + Vector3.UP * 1.0, g)
		_cy(0.9, 2.0, _mat(Color(0.18, 0.35, 0.22), 0.6, 0.3), _at(p + Vector3.UP * 1.0), 0.95, 12)


# ================================================================ the carnival
func _carnival(g0: Node) -> void:
	var g := _group("Carnival", g0)
	# The midway's arch and bulbs at the carnival edges.
	for x: float in [-50.0, 56.0]:
		for s: float in [-1.0, 1.0]:
			var p := Vector3(x, 0, -8 + s * 12.0)
			_col_cyl("ArchPost", 0.5, 9.0, p + Vector3.UP * 4.5, g)
			_cy(0.45, 9.0, _mat(Color(0.85, 0.15, 0.2), 0.5, 0.2), _at(p + Vector3.UP * 4.5), -1.0, 10)
			for k in 8:
				_ball(0.2, _glow(bulb_cols[k % bulb_cols.size()], 2.6), _at(p + Vector3(0, 1.0 + k * 1.0, 0) + Vector3(0.5 if x > 0.0 else -0.5, 0, 0)))
		_bx(Vector3(1.2, 2.4, 25.0), _mat(Color(0.4, 0.15, 0.55), 0.6), _at(Vector3(x, 10.0, -8)))
		_sign("CARNIVAL", Vector3(x + (0.65 if x > 0.0 else -0.65), 10.0, -8), Vector3(1 if x > 0.0 else -1, 0, 0), 160, Color(1.0, 0.85, 0.3), g)
		for k in 12:
			_ball(0.22, _glow(bulb_cols[k % bulb_cols.size()], 2.8), _at(Vector3(x + (0.7 if x > 0.0 else -0.7), 11.4, -19.5 + k * 2.1)))
	# The giant candy apple is at the east vendors; here: carnival litter,
	# a popcorn cart, a ticket kiosk.
	_col_box("Kiosk", Vector3(3.2, 4.0, 3.2), _at(Vector3(-46, 2.0, -31)), g, "wood")
	_bx(Vector3(3.2, 3.4, 3.2), _mat(Color(0.9, 0.85, 0.75), 0.7), _at(Vector3(-46, 1.7, -31)))
	_bx(Vector3(3.8, 0.6, 3.8), red, _at(Vector3(-46, 3.7, -31)))
	_bx(Vector3(1.8, 1.0, 0.08), _glow(Color(1.0, 0.75, 0.4), 1.2), _at(Vector3(-46, 2.3, -29.36)))
	_sign("TICKETS", Vector3(-46, 4.4, -29.3), Vector3(0, 0, 1), 70, Color(1, 0.95, 0.75), g)
	_lantern(Vector3(-24, 0, -20), g, Color(1.0, 0.45, 0.7))
	_lantern(Vector3(26, 0, -21), g, Color(0.7, 0.5, 1.0))
	_string(Vector3(-24, 5.5, -20), Vector3(-50, 9.0, -20), 1.4)
	_string(Vector3(26, 5.5, -21), Vector3(56, 9.0, -20), 1.4)


# ---------------------------------------------------------------- Ferris wheel
func _ferris(g0: Node) -> void:
	var g := _group("FerrisWheel", g0)
	var c := FERRIS
	var px0 := c.x - 8.0
	var px1 := c.x + 8.0
	var pz0 := SZ1
	var pz1 := SZ1 + 12.0
	var deck := _tex_mat(Color(0.5, 0.52, 0.56), "asphalt", 0.5, 0.5, 0.6)
	# The loading platform (special charge) and its ramps from both flanks.
	_blk("FerrisDeck", px0, px1, -0.5, DECK_Y, pz0, pz1, deck, g, "metal")
	_kicker("FerrisRampW", Vector3(px0 - 18.0, 0, (pz0 + pz1) * 0.5), -PI * 0.5, 18.0, pz1 - pz0, DECK_Y, deck, g, 0.0, "metal")
	_kicker("FerrisRampE", Vector3(px1 + 18.0, 0, (pz0 + pz1) * 0.5), PI * 0.5, 18.0, pz1 - pz0, DECK_Y, deck, g, 0.0, "metal")
	# Hazard paint along the platform's front edge, its fence posts.
	for k in 16:
		_bx(Vector3(1.0, 0.04, 0.4), yellow if k % 2 == 0 else black, _at(Vector3(px0 + 0.5 + k, DECK_Y + 0.02, pz1 - 0.3)))
	_sign("FERRIS WHEEL", Vector3(c.x, DECK_Y + 2.6, pz1 + 0.05), Vector3(0, 0, 1), 100, Color(1, 0.85, 0.4), g)
	# The wheel (fixed): two rims, spokes, the hub, the A-frames.
	var axle := Vector3(c.x, 24.0, -29.0)
	var r := 14.0
	var frame := _mat(Color(0.88, 0.88, 0.9), 0.4, 0.6)
	var n := 36
	for s: float in [-1.2, 1.2]:
		var prev := Vector3.ZERO
		for i in n + 1:
			var a := TAU * i / n
			var p := axle + Vector3(cos(a) * r, sin(a) * r, s)
			if i > 0:
				_beam(prev, p, 0.18, frame, 6)
			prev = p
		for i in 12:
			var a := TAU * i / 12.0
			_beam(axle + Vector3(0, 0, s), axle + Vector3(cos(a) * r, sin(a) * r, s), 0.12, frame, 5)
	_cy(1.2, 3.4, steel, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), axle), -1.0, 16)
	for s: float in [-1.0, 1.0]:
		for e: float in [-4.5, 4.5]:
			var foot := Vector3(c.x + e, DECK_Y, axle.z + s * 4.4)
			var top := axle + Vector3(0, 0, s * 1.6)
			_beam(foot, top, 0.35, frame, 8)
			var d := top - foot
			var bs := Basis(Quaternion(Vector3.UP, d.normalized()))
			_col_box("FerrisLeg", Vector3(0.8, d.length(), 0.8), Transform3D(bs, (foot + top) * 0.5), g, "metal")
		_beam(Vector3(c.x - 4.5, DECK_Y + 6.0, axle.z + s * 3.2), Vector3(c.x + 4.5, DECK_Y + 6.0, axle.z + s * 3.2), 0.18, frame, 6)
	# Bulbs along the rims and spokes (magenta and gold).
	for i in 72:
		var a := TAU * i / 72.0
		for s: float in [-1.4, 1.4]:
			_ball(0.22, _glow(Color(1.0, 0.35, 0.7) if i % 2 == 0 else Color(1.0, 0.8, 0.3), 3.0), _at(axle + Vector3(cos(a) * r, sin(a) * r, s)), 6)
	for i in 12:
		var a := TAU * i / 12.0
		for k in 5:
			_ball(0.15, _glow(Color(0.7, 0.5, 1.0), 2.6), _at(axle + Vector3(cos(a), sin(a), 0) * (r * (k + 1) / 6.0) + Vector3(0, 0, 1.4)), 6)
	# Gondolas hanging from the rim (the lowest one's loose: it rattles,
	# then drops onto the platform).
	var gcols := [Color(0.85, 0.15, 0.2), Color(0.25, 0.55, 0.9), Color(1.0, 0.75, 0.15), Color(0.5, 0.25, 0.75), Color(0.25, 0.75, 0.5), Color(1.0, 0.5, 0.15)]
	for i in 12:
		var a := TAU * i / 12.0 - PI * 0.5
		var pivot := axle + Vector3(cos(a) * r, sin(a) * r, 0)
		var col: Color = gcols[i % gcols.size()]
		if i == 0:
			var piece := Node3D.new()
			piece.name = "Piece"
			piece.add_child(_mi("Cab", _cyl(1.6, 2.4, 1.3, 12), _mat(col, 0.5, 0.2), Transform3D.IDENTITY))
			piece.add_child(_mi("Roof", _cyl(0.2, 0.8, 1.8, 12), white, _at(Vector3.UP * 1.6)))
			piece.add_child(_mi("Hanger", _cyl(0.08, 1.6, -1.0, 4), iron, _at(Vector3.UP * 2.6)))
			var drop := pivot.y - 2.6 - (DECK_Y + 1.2)
			_loose("LooseGondola", Vector3(pivot.x, DECK_Y + 1.2, pivot.z), drop, piece, g, 3.8, 18.0)
			continue
		_beam(pivot, pivot + Vector3.DOWN * 1.4, 0.08, iron, 4)
		_cy(1.6, 2.4, _mat(col, 0.5, 0.2), _at(pivot + Vector3.DOWN * 2.6), 1.3, 12)
		_cy(0.2, 0.8, white, _at(pivot + Vector3.DOWN * 1.0), 1.8, 12)
		_bx(Vector3(2.2, 0.8, 0.06), _glow(Color(1.0, 0.8, 0.5), 0.9), _at(pivot + Vector3(0, -2.4, 1.38)))


# ---------------------------------------------------------------- carousel
func _carousel(g0: Node) -> void:
	var g := _group("Carousel", g0)
	var c := CAROUSEL
	var top := 0.5
	# The round platform, a chamfered edge you drive up.
	_disc("CarouselFloor", Vector3(c.x, 0, c.y), 10.0, top, planks, g, "wood")
	_ring("CarouselEdge", c, 10.0, 12.0, top, 0.0, -0.5, _mat(Color(0.75, 0.62, 0.3), 0.6, 0.3), g, "wood")
	# The fallen canopy: a big round slab tilted west-to-east from the
	# platform up to 5.5 m, solid under it (it rests on the smashed rides).
	var hi := 5.5
	var pts := PackedVector3Array()
	for i in 12:
		var a := TAU * i / 12.0
		var x := c.x + cos(a) * 9.6
		var z := c.y + sin(a) * 9.6
		var y := lerpf(top + 0.15, hi, (x - (c.x - 9.6)) / 19.2)
		pts.append(Vector3(x, y, z))
		pts.append(Vector3(x, top - 0.1, z))
	var sb := _hull_body("CanopyRamp", pts, Transform3D.IDENTITY, _mat(Color(0.2, 0.12, 0.2), 0.9), g, "wood")
	# Its look: striped canopy segments on top, the scalloped valance with
	# mirrors and bulbs round the rim, horses poking out of the high side.
	var slope := atan2(hi - top, 19.2)
	var tb := Basis(Vector3.BACK, slope)
	for i in 16:
		var a0 := TAU * i / 16.0
		var a1 := TAU * (i + 1) / 16.0
		var tri := PackedVector3Array([Vector3.ZERO, Vector3(cos(a0), 0, sin(a0)) * 9.9, Vector3(cos(a1), 0, sin(a1)) * 9.9,
			Vector3(0, -0.1, 0), Vector3(cos(a0), 0, sin(a0)) * 9.9 + Vector3.DOWN * 0.1, Vector3(cos(a1), 0, sin(a1)) * 9.9 + Vector3.DOWN * 0.1])
		parts.part(_hull_mesh(tri), red if i % 2 == 0 else white, Transform3D(tb, Vector3(c.x, (top + hi) * 0.5 + 0.2, c.y)))
	for i in 24:
		var a := TAU * (i + 0.5) / 24.0
		var p := tb * (Vector3(cos(a), 0, sin(a)) * 9.9) + Vector3(c.x, (top + hi) * 0.5 + 0.2, c.y)
		var bs := Basis(Vector3.UP, -a + PI * 0.5)
		_bx(Vector3(2.5, 1.0, 0.1), _mat(Color(0.95, 0.75, 0.25), 0.4, 0.6) if i % 2 == 0 else _mat(Color(0.65, 0.75, 0.85), 0.05, 0.9), Transform3D(bs, p + Vector3.DOWN * 0.55))
		_ball(0.18, _glow(bulb_cols[i % bulb_cols.size()], 2.8), _at(p + Vector3.DOWN * 0.05), 6)
	_ball(1.0, _mat(Color(0.95, 0.75, 0.25), 0.3, 0.8), _at(Vector3(c.x, (top + hi) * 0.5 + 0.9, c.y)), 12)
	# The high side's face: dark gaps between broken panels and horses.
	var face_x := c.x + 9.6
	for k in 5:
		var z := c.y - 6.0 + k * 3.0
		var hz := lerpf(hi, top, absf(z - c.y) / 9.6)
		_bx(Vector3(0.1, maxf(hz - top - 0.4, 0.4), 2.6), _mat(Color(0.55, 0.65, 0.75), 0.05, 0.9) if k % 2 == 0 else _mat(Color(0.12, 0.08, 0.12), 0.9), _at(Vector3(face_x - 1.2 + absf(z - c.y) * 0.25 + 0.05, top + maxf(hz - top - 0.4, 0.4) * 0.5, z)))
	_col_box("HorsePile", Vector3(1.8, 1.3, 12.0), _at(Vector3(face_x + 0.6, 0.65, c.y)), g, "wood")
	for k in 4:
		var z := c.y - 4.5 + k * 3.0
		_horse(Vector3(face_x + 0.7, 0.0, z), rng.randf_range(-0.3, 0.3) + PI * 0.5, Color.from_hsv(rng.randf(), 0.35, 0.95), g, k % 2 == 0)
	# A loose crown panel over the east side (it creaks, then lets go).
	var piece := Node3D.new()
	piece.name = "Piece"
	piece.add_child(_mi("Panel", _box(Vector3(1.0, 1.6, 5.0)), _mat(Color(0.95, 0.75, 0.25), 0.4, 0.6), Transform3D(Basis(Vector3.BACK, 0.2), Vector3.ZERO)))
	piece.add_child(_mi("Mirror", _box(Vector3(1.05, 1.0, 3.0)), _mat(Color(0.65, 0.75, 0.85), 0.05, 0.9), Transform3D(Basis(Vector3.BACK, 0.2), Vector3.ZERO)))
	_loose("LooseCrown", Vector3(face_x + 4.0, 0.8, c.y), 4.8, piece, g, 3.6, 16.0)
	_beam(Vector3(face_x - 0.5, hi, c.y), Vector3(face_x + 4.0, 5.9, c.y), 0.08, iron, 4)
	_sign("CAROUSEL", Vector3(c.x - 12.3, 2.6, c.y), Vector3(-1, 0, 0), 90, Color(1, 0.85, 0.4), g)
	sb.set_meta("surface", "wood")


## A carousel horse in the heap at the canopy's edge (looks only: the heap
## is one solid box).
func _horse(at: Vector3, yaw: float, col: Color, _parent: Node, lying: bool) -> void:
	var b := Basis(Vector3.UP, yaw) * (Basis(Vector3.FORWARD, PI * 0.5) if lying else Basis.IDENTITY)
	var m := _mat(col, 0.4, 0.1)
	var o := at + Vector3.UP * (0.7 if lying else 1.6)
	_bx(Vector3(0.9, 1.0, 2.2), m, Transform3D(b, o))
	_bx(Vector3(0.6, 1.2, 0.7), m, Transform3D(b * Basis(Vector3.RIGHT, 0.5), o + b * Vector3(0, 0.8, -1.1)))
	_bx(Vector3(0.5, 0.5, 1.0), m, Transform3D(b, o + b * Vector3(0, 1.3, -1.6)))
	_bx(Vector3(0.92, 0.3, 1.0), _mat(Color(0.9, 0.2, 0.25), 0.5), Transform3D(b, o + b * Vector3(0, 0.55, 0)))
	_beam(o + b * Vector3(0, -1.2, 0), o + b * Vector3(0, 2.4, 0), 0.08, _mat(Color(0.95, 0.75, 0.25), 0.3, 0.8), 6)


# ---------------------------------------------------------------- teacups
func _teacups(g0: Node) -> void:
	var g := _group("Teacups", g0)
	var c := TEACUPS
	var top := 0.4
	_disc("TeacupFloor", Vector3(c.x, 0, c.y), 11.0, top, _mat(Color(0.5, 0.35, 0.6), 0.6, 0.1), g, "wood")
	_ring("TeacupEdge", c, 11.0, 12.5, top, 0.0, -0.5, _mat(Color(0.85, 0.75, 0.45), 0.5, 0.4), g, "wood")
	# Painted swirl on the turntable.
	for k in 8:
		var a := TAU * k / 8.0
		_bx(Vector3(9.6, 0.02, 0.6), _mat(Color(0.95, 0.85, 0.95, 0.5), 0.6), Transform3D(Basis(Vector3.UP, a), Vector3(c.x, top + 0.012, c.y) + Vector3(cos(a), 0, -sin(a)) * 0.0))
	# The teapot hub (solid).
	_col_cyl("Teapot", 2.6, 4.0, Vector3(c.x, top + 2.0, c.y), g)
	var pot := _mat(Color(0.95, 0.92, 0.85), 0.3, 0.1)
	_ball(2.6, pot, Transform3D(Basis.from_scale(Vector3(1, 0.85, 1)), Vector3(c.x, top + 2.1, c.y)), 16)
	_cy(0.9, 0.5, pot, _at(Vector3(c.x, top + 4.3, c.y)), 0.4, 12)
	_ball(0.45, _mat(Color(0.75, 0.2, 0.55), 0.4), _at(Vector3(c.x, top + 4.75, c.y)), 8)
	_beam(Vector3(c.x + 2.0, top + 2.0, c.y), Vector3(c.x + 3.6, top + 3.6, c.y), 0.35, pot, 8)
	var tor := TorusMesh.new()
	tor.inner_radius = 0.9
	tor.outer_radius = 1.3
	parts.part(tor, pot, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(c.x - 2.7, top + 2.2, c.y)))
	# The ride: the turntable and four big cups (AnimatableBody3D each).
	var ride := Node3D.new()
	ride.name = "TeacupRide"
	ride.set_script(load("res://scripts/battle/daffodil_teacups.gd"))
	ride.position = Vector3(c.x, top, c.y)
	var bulbs := _mat(Color(1.0, 0.7, 0.85), 0.5, 0.0, 1.21)
	ride.set("bulbs", bulbs)
	var table := Node3D.new()
	table.name = "Turntable"
	ride.add_child(table)
	var cols := [Color(0.75, 0.45, 0.95), Color(1.0, 0.55, 0.15), Color(0.45, 0.9, 0.75), Color(1.0, 0.45, 0.65)]
	for i in 4:
		var a := TAU * i / 4.0 + PI * 0.25
		var body := AnimatableBody3D.new()
		body.name = "Cup%d" % i
		body.position = Vector3(cos(a) * 7.0, 0, sin(a) * 7.0)
		body.set_meta("surface", "metal")
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = 2.5
		sh.height = 2.8
		cs.shape = sh
		cs.position = Vector3.UP * 1.4
		body.add_child(cs)
		var look := Node3D.new()
		look.name = "Look"
		var cm := _mat(cols[i], 0.3, 0.1)
		look.add_child(_mi("Bowl", _cyl(2.5, 2.4, 1.7, 20), cm, _at(Vector3.UP * 1.45)))
		look.add_child(_mi("Inside", _cyl(2.2, 0.1, -1.0, 20), _mat(cols[i].darkened(0.5), 0.6), _at(Vector3.UP * 2.3)))
		var rim := TorusMesh.new()
		rim.inner_radius = 2.35
		rim.outer_radius = 2.62
		rim.rings = 24
		look.add_child(_mi("Rim", rim, _mat(Color(1.0, 0.85, 0.35), 0.3, 0.8), _at(Vector3.UP * 2.65)))
		var hd := TorusMesh.new()
		hd.inner_radius = 0.55
		hd.outer_radius = 0.9
		look.add_child(_mi("Handle", hd, cm, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(2.6, 1.6, 0))))
		look.add_child(_mi("Saucer", _cyl(2.9, 0.25, -1.0, 24), _mat(Color(0.95, 0.93, 0.88), 0.4), _at(Vector3.UP * 0.15)))
		for k in 6:
			var da := TAU * k / 6.0
			look.add_child(_mi("Dot%d" % k, _sphere(0.28, 6), white, _at(Vector3(cos(da) * 2.2, 1.6, sin(da) * 2.2))))
		body.add_child(look)
		table.add_child(body)
	var glow := OmniLight3D.new()
	glow.name = "Glow"
	glow.light_color = Color(1.0, 0.5, 0.8)
	glow.light_energy = 2.0
	glow.omni_range = 18.0
	glow.position = Vector3(0, 6.0, 0)
	ride.add_child(glow)
	_own(ride, g)
	# The bulb ring (flashed by the ride) and the fence posts round it.
	for k in 40:
		var a := TAU * k / 40.0
		parts.part(_sphere(0.2, 6), bulbs, _at(Vector3(c.x + cos(a) * 11.6, 0.55, c.y + sin(a) * 11.6)))
	_sign("TEA CUPS", Vector3(c.x, top + 6.4, c.y), Vector3(0, 0, 1), 120, Color(1.0, 0.7, 0.9), g)
	_sign("TEA CUPS", Vector3(c.x, top + 6.4, c.y), Vector3(0, 0, -1), 120, Color(1.0, 0.7, 0.9), g)
	_beam(Vector3(c.x, top + 4.8, c.y), Vector3(c.x, top + 5.6, c.y), 0.08, iron, 4)


# ---------------------------------------------------------------- hay pyramid
func _hay(g0: Node) -> void:
	var g := _group("HayPyramid", g0)
	var c := HAY
	var b0 := 10.0
	var t0 := 3.0
	var h := 3.5
	var pts := PackedVector3Array([
		Vector3(c.x - b0, 0, c.y - b0), Vector3(c.x + b0, 0, c.y - b0), Vector3(c.x - b0, 0, c.y + b0), Vector3(c.x + b0, 0, c.y + b0),
		Vector3(c.x - t0, h, c.y - t0), Vector3(c.x + t0, h, c.y - t0), Vector3(c.x - t0, h, c.y + t0), Vector3(c.x + t0, h, c.y + t0)])
	_hull_body("HayPyramid", pts, Transform3D.IDENTITY, straw, g, "sand")
	# Bale lines on the faces, a scarecrow and
	# pumpkins on top.
	var line := _mat(Color(0.45, 0.33, 0.15), 0.95)
	for k in 4:
		var t := (k + 0.5) / 4.0
		var r := lerpf(b0, t0, t)
		var y := h * t
		for s: float in [-1.0, 1.0]:
			_bx(Vector3(r * 2.0, 0.08, 0.12), line, _at(Vector3(c.x, y + 0.03, c.y + s * r)))
			_bx(Vector3(0.12, 0.08, r * 2.0), line, _at(Vector3(c.x + s * r, y + 0.03, c.y)))
	_scarecrow(Vector3(c.x - 1.6, h, c.y - 1.6), 0.8, g)
	_pumpkin(Vector3(c.x + 1.6, h, c.y + 1.4), 2.6, 0.55, g)
	_sign("HAY MOUNTAIN", Vector3(c.x, 1.6, c.y + 7.4), Vector3(0, 0.45, 1).normalized(), 80, Color(1.0, 0.9, 0.6), g)


# ---------------------------------------------------------------- fun house
func _funhouse(g0: Node) -> void:
	var g := _group("FunHouse", g0)
	var r := FUNH
	var lane0 := r.position.y + 2.5
	var lane1 := r.end.y - 2.5
	var hgt := 6.5
	# The floor (a checkerboard), the walls and the roof.
	_floor("FunFloor", r, 0.0, CP.blocks(Color(0.12, 0.1, 0.14), Color(0.92, 0.88, 0.8), Color(0.1, 0.08, 0.1), Vector2(1.6, 1.6), 0.02), g, "tile", 1.0)
	var wall := CP.blocks(Color(0.55, 0.22, 0.6), Color(0.45, 0.18, 0.5), Color(0.98, 0.8, 0.2), Vector2(2.4, 2.4), 0.12)
	_blk("FunWallN", r.position.x, r.end.x, -0.5, hgt, r.position.y, lane0, wall, terrain, "wood")
	_blk("FunWallS", r.position.x, r.end.x, -0.5, hgt, lane1, r.end.y, wall, terrain, "wood")
	_blk("FunRoof", r.position.x - 0.5, r.end.x + 0.5, hgt, hgt + 0.8, r.position.y - 0.5, r.end.y + 0.5, _mat(Color(0.25, 0.12, 0.3), 0.8), terrain, "wood")
	# Broken mirrors inside (shiny, cracked), coloured lights.
	var mirror := _mat(Color(0.75, 0.82, 0.92), 0.04, 0.95)
	var crack := _mat(Color(0.1, 0.1, 0.12), 0.6)
	var x := r.position.x + 2.0
	var k := 0
	while x < r.end.x - 1.5:
		for s: float in [-1.0, 1.0]:
			var z := lane0 + 0.06 if s < 0.0 else lane1 - 0.06
			_bx(Vector3(2.2, 3.6, 0.08), mirror if (k + int(s)) % 3 != 0 else _mat(Color(0.2, 0.22, 0.26), 0.2, 0.7), _at(Vector3(x, 2.4, z)))
			_bx(Vector3(2.5, 0.25, 0.12), _mat(Color(0.95, 0.75, 0.25), 0.4, 0.6), _at(Vector3(x, 4.35, z)))
			if k % 2 == 0:
				_bx(Vector3(1.6, 0.04, 0.1), crack, Transform3D(Basis(Vector3.BACK, rng.randf_range(-1.0, 1.0)), Vector3(x, 2.4, z + (0.05 if s < 0.0 else -0.05))))
		x += 2.6
		k += 1
	for i in 10:
		_ball(0.22, _glow(bulb_cols[i % bulb_cols.size()], 3.0), _at(Vector3(r.position.x + 1.5 + i * 3.0, hgt - 0.4, (lane0 + lane1) * 0.5)), 6)
	# Glass shards on the floor.
	var sh: Array = []
	for i in 30:
		sh.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(rng.randf_range(0.2, 0.6), 0.03, rng.randf_range(0.15, 0.4))), Vector3(rng.randf_range(r.position.x + 1, r.end.x - 1), 0.02, rng.randf_range(lane0 + 0.3, lane1 - 0.3))))
	_scatter("Shards", _box(Vector3.ONE), mirror, sh, [], g, false)
	# The facade: a clown face over the west entrance (its mouth is the
	# door), a striped arch and EXIT over the east end.
	var w := Vector3(r.position.x - 0.1, 0, (lane0 + lane1) * 0.5)
	_bx(Vector3(0.3, hgt + 0.8, r.size.y), _mat(Color(0.98, 0.95, 0.9), 0.6), _at(w + Vector3(-0.15, (hgt + 0.8) * 0.5 + 0.0, 0)))
	_ball(4.0, _mat(Color(0.98, 0.94, 0.88), 0.5), Transform3D(Basis.from_scale(Vector3(0.35, 1.0, 1.15)), w + Vector3(-0.8, hgt + 3.2, 0)), 16)
	_ball(0.9, red, _at(w + Vector3(-2.2, hgt + 2.6, 0)), 10)
	for s: float in [-1.0, 1.0]:
		_ball(0.7, black, Transform3D(Basis.from_scale(Vector3(0.3, 1.2, 1.0)), w + Vector3(-2.0, hgt + 4.0, s * 1.4)), 8)
		_ball(1.4, _mat(Color(1.0, 0.5, 0.1), 0.8), _at(w + Vector3(-0.8, hgt + 4.8, s * 3.6)), 8)
	_bx(Vector3(0.3, 0.9, 7.4), red, _at(w + Vector3(-0.35, hgt - 0.1, 0)))
	for s: float in [-1.0, 1.0]:
		_bx(Vector3(0.3, hgt, 0.7), red, _at(w + Vector3(-0.35, hgt * 0.5, s * 3.6)))
	_sign("FUNH HOUSE", w + Vector3(-0.4, hgt + 8.0, 0), Vector3(-1, 0, 0), 150, Color(1.0, 0.85, 0.25), g)
	var e := Vector3(r.end.x + 0.1, 0, (lane0 + lane1) * 0.5)
	for i in 8:
		var a0 := PI * i / 8.0
		var a1 := PI * (i + 1) / 8.0
		_beam(e + Vector3(0.2, hgt - 0.6 + sin(a0) * 2.0, cos(a0) * 3.8), e + Vector3(0.2, hgt - 0.6 + sin(a1) * 2.0, cos(a1) * 3.8), 0.3, red if i % 2 == 0 else white, 6)
	_sign("EXIT", e + Vector3(0.5, hgt + 1.0, 0), Vector3(1, 0, 0), 120, Color(1, 0.3, 0.3), g)
	# The outside walls in stripes.
	for i in int(r.size.x / 2.0):
		for s: float in [-1.0, 1.0]:
			var z := r.position.y - 0.05 if s < 0.0 else r.end.y + 0.05
			_bx(Vector3(1.0, hgt, 0.06), _mat(Color(1.0, 0.82, 0.2), 0.7), _at(Vector3(r.position.x + 1.0 + i * 2.0, hgt * 0.5, z)))


# ================================================================ east vendors
func _east_vendors(g0: Node) -> void:
	var g := _group("EastVendors", g0)
	# The candy-apple stand and its giant apple.
	var ca := Vector3(72, 0, -26)
	_booth("CandyApples", ca, PI, Vector3(10, 4.0, 8), Color(0.85, 0.1, 0.2), g, "CANDY APPLES")
	_ball(3.4, _mat(Color(0.75, 0.03, 0.06), 0.12, 0.3, 0.25), Transform3D(Basis.from_scale(Vector3(1.0, 0.92, 1.0)), ca + Vector3(0, 10.4, 0)), 18)
	_cy(0.35, 4.0, wood, _at(ca + Vector3(0, 14.2, 0)), 0.3, 8)
	_ring("Caramel", Vector2(ca.x, ca.z), 2.8, 3.8, 8.4, 7.8, 7.6, _mat(Color(0.75, 0.42, 0.12), 0.3, 0.3), g, "wood", 24, false)
	_booth("BoothE1", Vector3(92, 0, -27), PI, Vector3(9, 4.0, 8), Color(0.2, 0.45, 0.85), g, "PRIZES")
	_toppled("ToppledE", Vector3(114, 0, -27), PI, Color(0.95, 0.85, 0.75), g, true)
	_canopy("CanopyE", Vector3(136, 0, -26), 0.0, 10.0, Color(0.95, 0.5, 0.1), g)
	_truck("Lemonade", Vector3(74, 0, 4), 0.0, Color(1.0, 0.9, 0.25), "LEMONADE", g)
	_hazard("LemonadeSteam", "damage", Vector3(74.5, 1.2, -0.6), Vector3(3.6, 1.2, 1.3), g, {"dps": 12.0, "pulse_on": 1.2, "pulse_off": 4.0, "fx": "steam"})
	_picnic(Vector3(96, 0, 5), 0.25, g)
	_booth("BoothE2", Vector3(116, 0, 4), 0.0, Vector3(9, 4.0, 8), Color(0.55, 0.2, 0.7), g, "FORTUNES")
	# The loose light pole in the main lane: it sways and sparks, then the
	# lamp head comes down.
	var lp := Vector3(96, 0, -16)
	_col_cyl("LightPole", 0.3, 9.0, lp + Vector3.UP * 4.5, g)
	_cy(0.22, 9.0, steel, Transform3D(Basis(Vector3.BACK, 0.06), lp + Vector3.UP * 4.5), -1.0, 8)
	var head := Node3D.new()
	head.name = "Piece"
	head.add_child(_mi("Lamp", _box(Vector3(1.4, 0.6, 3.0)), steel, Transform3D.IDENTITY))
	head.add_child(_mi("Glass", _box(Vector3(1.0, 0.1, 2.4)), _glow(Color(1.0, 0.9, 0.7), 2.0), _at(Vector3.DOWN * 0.32)))
	_loose("LoosePoleLamp", lp + Vector3(0, 0.3, 2.2), 8.3, head, g, 3.4, 14.0)
	_beam(lp + Vector3(0.27, 9.0, 0), lp + Vector3(0, 8.9, 2.2), 0.1, steel, 5)
	_hazard("PoleSparks", "damage", lp + Vector3(0, 0.6, 0), Vector3(0.8, 0.6, 0.8), g, {"dps": 10.0, "pulse_on": 0.4, "pulse_off": 2.5, "fx": "sparks"})
	# Lanterns and lights across the lanes.
	for p: Vector3 in [Vector3(66, 0, -18), Vector3(86, 0, -17.5), Vector3(110, 0, -18), Vector3(126, 0, -18), Vector3(66, 0, -2), Vector3(86, 0, -1.5), Vector3(124, 0, -2)]:
		_lantern(p, g)
	_string(Vector3(66, 5.5, -18), Vector3(86, 5.5, -18), 1.2)
	_string(Vector3(86, 5.5, -18), Vector3(110, 5.5, -18), 1.2)
	_string(Vector3(110, 5.5, -18), Vector3(126, 5.5, -18), 1.2)
	_string(Vector3(66, 5.5, -2), Vector3(86, 5.5, -2), 1.2)
	_string(Vector3(86, 5.5, -2), Vector3(124, 5.5, -2), 1.6)
	_pumpkin(Vector3(148.7, 0, 8), 0.4, 0.9, g)
	_pumpkin(Vector3(58, 0, -32), -0.7, 0.8, g)
	_balloons(Vector3(92, 6.6, -31.4), g)
	for p: Vector3 in [Vector3(88, 0, 8.6), Vector3(132, 0, 9.0)]:
		_col_cyl("TrashCan", 0.9, 2.0, p + Vector3.UP * 1.0, g)
		_cy(0.9, 2.0, _mat(Color(0.18, 0.35, 0.22), 0.6, 0.3), _at(p + Vector3.UP * 1.0), 0.95, 12)


# ================================================================ promenade
func _promenade(g0: Node) -> void:
	var g := _group("Promenade", g0)
	var c := FOUNT
	# The frozen fountain: the paved square round it, a stone lip, thin ice
	# (cracked, glowing a little) over the water: lethal.
	_rect_hole("FountainPlaza", FSQ, c, ICE_R, 0.0, 1.0, paving, g)
	_ring("FountainLip", c, ICE_R, ICE_R + 1.1, 0.6, 0.6, -0.8, stone, terrain)
	for k in 32:
		var a := TAU * (k + 0.5) / 32.0
		var bs := Basis(Vector3.UP, -a + PI * 0.5)
		_bx(Vector3(TAU * (ICE_R + 0.55) / 32.0 + 0.05, 0.06, 1.1), red if k % 2 == 0 else white, Transform3D(bs, Vector3(c.x + cos(a) * (ICE_R + 0.55), 0.63, c.y + sin(a) * (ICE_R + 0.55))))
	var ice := ShaderMaterial.new()
	ice.shader = load("res://shaders/ice.gdshader")
	ice.set_shader_parameter("deep", Color(0.18, 0.3, 0.55))
	ice.set_shader_parameter("light", Color(0.65, 0.82, 1.0))
	ice.set_shader_parameter("glow", 0.35)
	_own(_mi("Ice", _cyl(ICE_R, 0.08, -1.0, 40), ice, _at(Vector3(c.x, -0.25, c.y))), g)
	var fract := _mat(Color(0.95, 0.98, 1.0, 0.8), 0.2, 0.0, 0.6)
	for k in 14:
		var a := rng.randf() * TAU
		var l := rng.randf_range(2.0, ICE_R - 0.5)
		_bx(Vector3(l, 0.02, 0.06), fract, Transform3D(Basis(Vector3.UP, -a), Vector3(c.x, -0.2, c.y) + Vector3(cos(a), 0, sin(a)) * l * 0.5))
	for k in 3:
		var rr := 1.6 + k * 1.5
		for j in 10:
			var a := TAU * j / 10.0 + k * 0.3
			_bx(Vector3(rr * 0.7, 0.02, 0.05), fract, Transform3D(Basis(Vector3.UP, -a - PI * 0.5), Vector3(c.x + cos(a) * rr, -0.2, c.y + sin(a) * rr)))
	_own(_mi("FountainWater", _cyl(ICE_R, 0.1, -1.0, 32), water_m, _at(Vector3(c.x, -1.6, c.y))), g)
	_disc("FountainBed", Vector3(c.x, 0, c.y), ICE_R, -3.2, _mat(Color(0.05, 0.05, 0.08), 0.9), g)
	_ring("FountainWell", c, ICE_R - 0.01, ICE_R + 0.3, -0.3, -0.3, -3.2, stone, g, "concrete", 40, false)
	_hazard("ThinIce", "lethal", Vector3(c.x, -2.5, c.y), Vector3(ICE_R - 0.2, 1.0, ICE_R - 0.2), g)
	# The frozen tiers in the middle (icicles), solid.
	_col_cyl("FountainColumn", 1.0, 6.0, Vector3(c.x, 0.0, c.y), g)
	_cy(0.8, 4.0, stone, _at(Vector3(c.x, 1.0, c.y)), 0.6, 12)
	_cy(3.0, 0.5, stone, _at(Vector3(c.x, 1.2, c.y)), 2.6, 20)
	_cy(1.6, 0.4, stone, _at(Vector3(c.x, 3.2, c.y)), 1.3, 16)
	_ball(0.6, _glow(Color(0.6, 0.85, 1.0), 1.4), _at(Vector3(c.x, 4.0, c.y)), 10)
	var icem := _mat(Color(0.75, 0.9, 1.0, 0.85), 0.1, 0.0, 0.5)
	for k in 18:
		var a := TAU * k / 18.0
		var rr := 2.8 if k % 2 == 0 else 1.4
		var y := 0.95 if k % 2 == 0 else 3.0
		_cy(0.12, rng.randf_range(0.6, 1.4), icem, _at(Vector3(c.x + cos(a) * rr, y - 0.6, c.y + sin(a) * rr)), 0.0, 5)
	for a: float in [0.6, 2.2, 3.8, 5.4]:
		var p := Vector3(c.x + cos(a) * (ICE_R + 2.6), 0, c.y + sin(a) * (ICE_R + 2.6))
		_cy(0.08, 2.4, iron, _at(p + Vector3.UP * 1.2), -1.0, 5)
		_bx(Vector3(1.8, 0.8, 0.06), _mat(Color(1.0, 0.85, 0.1), 0.6), Transform3D(Basis(Vector3.UP, -a + PI * 0.5), p + Vector3.UP * 2.3))
		_sign("THIN ICE", p + Vector3.UP * 2.3 + Vector3(cos(a), 0, sin(a)) * 0.05, Vector3(cos(a), 0, sin(a)), 48, Color(0.1, 0.1, 0.1), g)
	# Game booths along the promenade's east half (cover), benches.
	_booth("RingToss", Vector3(70, 0, 18.5), 0.0, Vector3(9, 4.0, 5), Color(0.2, 0.7, 0.45), g, "RING TOSS")
	_booth("Darts", Vector3(96, 0, 18.5), 0.0, Vector3(9, 4.0, 5), Color(0.9, 0.2, 0.5), g, "BALLOON DARTS")
	for p: Vector3 in [Vector3(-8, 0, 25.8), Vector3(48, 0, 25.8), Vector3(83, 0, 25.8), Vector3(110, 0, 25.8)]:
		_lantern(p, g, Color(1.0, 0.6, 0.3))
	_string(Vector3(-8, 5.5, 25.8), Vector3(48, 5.5, 25.8), 1.8)
	_string(Vector3(48, 5.5, 25.8), Vector3(83, 5.5, 25.8), 1.4)
	_string(Vector3(83, 5.5, 25.8), Vector3(110, 5.5, 25.8), 1.2)


# ================================================================ the lake
func _lake(g0: Node) -> void:
	var g := _group("MirrorLake", g0)
	_own(_mi("Water", _box(Vector3(900, 0.3, 500)), water_m, _at(Vector3(0, WATER_Y - 0.15, SHORE_Z + 250.0 + 0.1))), g)
	_own(_mi("LakeBed", _box(Vector3(900, 0.4, 500)), _mat(Color(0.05, 0.05, 0.06), 1.0), _at(Vector3(0, -5.5, SHORE_Z + 250.0))), g)
	# The stone shore under the ledge, and along the parking's east edge.
	_blk("ShoreFace", BW.position.x - 1.0, PIER.position.x, -6.0, -0.02, SHORE_Z, SHORE_Z + 0.6, stone, g)
	_blk("ShoreWest", -24.0, -22.8, -6.0, 0.4, SHORE_Z, Z1 + 2.0, stone, terrain)
	_rail(Vector3(-23.4, 0.4, SHORE_Z), Vector3(-23.4, 0.4, Z1 + 1.0), 1.2)
	# Lethal water: boxes over the lake except the docks, the boats and the
	# pier (the AI keeps out of these).
	var keep: Array[Rect2] = [Rect2(PIER.position.x - 0.6, PIER.position.y, 60.0, PIER.end.y + 0.6 - PIER.position.y)]
	for dx: float in DOCKS:
		keep.append(Rect2(dx - 3.6, SHORE_Z - 1.0, 7.2, 16.6))
		keep.append(Rect2(dx - 3.7, 61.8, 7.4, 14.4))
	var xs: Array[float] = [-22.2, 200.0]
	var zs: Array[float] = [SHORE_Z + 0.6, 220.0]
	for k: Rect2 in keep:
		for x: float in [k.position.x, k.end.x]:
			if x > xs[0] and x < 200.0 and not x in xs:
				xs.append(x)
		for z: float in [k.position.y, k.end.y]:
			if z > zs[0] and z < 220.0 and not z in zs:
				zs.append(z)
	xs.sort()
	zs.sort()
	var n := 0
	for j in zs.size() - 1:
		var za := zs[j]
		var zb := zs[j + 1]
		var run_start := INF
		for i in xs.size():
			var lethal := false
			if i < xs.size() - 1:
				var cpt := Vector2((xs[i] + xs[i + 1]) * 0.5, (za + zb) * 0.5)
				lethal = true
				for k: Rect2 in keep:
					if k.has_point(cpt):
						lethal = false
			if lethal and run_start == INF:
				run_start = xs[i]
			elif not lethal and run_start != INF:
				var xa := run_start
				var xb := xs[i]
				_hazard("LakeLethal%d" % n, "lethal", Vector3((xa + xb) * 0.5, -3.6, (za + zb) * 0.5), Vector3((xb - xa) * 0.5, 2.6, (zb - za) * 0.5), g)
				n += 1
				run_start = INF
	# Lily pads and reeds on the water near the shore; reflections of lamps.
	var lily: Array = []
	for i in 40:
		lily.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(1, 0.02, 1) * rng.randf_range(0.6, 1.2)), Vector3(rng.randf_range(-20, 108), WATER_Y + 0.02, rng.randf_range(46, 88))))
	_scatter("LilyPads", _cyl(1.0, 1.0, -1.0, 10), _mat(Color(0.18, 0.32, 0.14), 0.7), lily, [], g, false)
	var reeds: Array = []
	for i in 160:
		var p := Vector3(rng.randf_range(-22, -18) if i < 60 else rng.randf_range(-20, 110), WATER_Y, rng.randf_range(46, 90) if i < 60 else rng.randf_range(84, 92))
		reeds.append(Transform3D(Basis(Vector3.FORWARD, rng.randf_range(-0.2, 0.2)) * Basis.from_scale(Vector3(0.06, rng.randf_range(1.5, 3.0), 0.06)), p + Vector3.UP * 1.0))
	_scatter("Reeds", _cyl(1.0, 1.0, -1.0, 4), _mat(Color(0.3, 0.36, 0.16), 0.9), reeds, [], g, false)


# ================================================================ boardwalk & docks
func _docks(g0: Node) -> void:
	var g := _group("Boardwalk", g0)
	# The boardwalk railing between it and the shore ledge (gaps at the docks).
	var rz := BW.end.y - 0.15
	var gaps: Array = []
	for dx: float in DOCKS:
		gaps.append(Vector2(dx - 4.0, dx + 4.0))
	var x := BW.position.x + 6.0
	var runs: Array = []
	var start := x
	for gp: Vector2 in gaps:
		runs.append(Vector2(start, gp.x))
		start = gp.y
	runs.append(Vector2(start, BW.end.x - 6.0))
	var wrail := _mat(Color(0.92, 0.9, 0.85), 0.6)
	for rn: Vector2 in runs:
		_rail(Vector3(rn.x, 0, rz), Vector3(rn.y, 0, rz), 1.1, wrail)
	# Plank lines on the boardwalk, lamp posts on the railing.
	var pl: Array = []
	x = BW.position.x + 0.6
	while x < BW.end.x:
		pl.append(Transform3D(Basis.from_scale(Vector3(0.06, 0.02, BW.size.y)), Vector3(x, 0.012, BW.get_center().y)))
		x += 1.2
	_scatter("PlankLines", _box(Vector3.ONE), _mat(Color(0.25, 0.17, 0.1), 0.9), pl, [], g, false)
	for lx: float in [-6.0, 29.0, 66.0, 102.0]:
		var p := Vector3(lx, 0, rz)
		_cy(0.14, 6.0, iron, _at(p + Vector3.UP * 3.0), -1.0, 6)
		_bx(Vector3(0.12, 0.12, 1.4), iron, _at(p + Vector3(0, 5.9, -0.6)))
		_ball(0.42, _glow(Color(0.85, 0.85, 1.0), 2.6), _at(p + Vector3(0, 5.5, -1.2)), 8)
	# The docks: planks on piles, railed both sides, open at the end.
	for dx: float in DOCKS:
		_floor("Dock", Rect2(dx - 3.0, SHORE_Z, 6.0, 15.0), 0.0, planks, g, "wood", 0.5)
		for s: float in [-1.0, 1.0]:
			_rail(Vector3(dx + s * 2.9, 0, SHORE_Z + 0.4), Vector3(dx + s * 2.9, 0, SHORE_Z + 14.6), 0.9, wrail)
			for k in 4:
				_cy(0.3, 6.0, wood, _at(Vector3(dx + s * 2.8, -3.0, SHORE_Z + 1.0 + k * 4.4)), -1.0, 8)
		# A striped bollard and a life ring at the end.
		for s: float in [-1.0, 1.0]:
			_cy(0.35, 1.0, yellow, _at(Vector3(dx + s * 2.4, 0.5, SHORE_Z + 14.6)), -1.0, 8)
		var lr := TorusMesh.new()
		lr.inner_radius = 0.45
		lr.outer_radius = 0.75
		parts.part(lr, _mat(Color(1.0, 0.4, 0.15), 0.6), Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(dx + 2.95, 1.0, SHORE_Z + 8.0)))
		# The moored swan boat beyond the gap (a hop across open water).
		_swan(Vector3(dx, 0, 69.0), g)
	_sign("MIRROR LAKE", Vector3(49, 3.6, SHORE_Z + 15.2), Vector3(0, 0, -1), 140, Color(0.8, 0.85, 1.0), g)
	_sign("NO SWIMMING", Vector3(9, 1.8, SHORE_Z + 15.1), Vector3(0, 0, -1), 60, Color(1, 0.85, 0.2), g)


## A swan pedal boat moored in the lake: a deck you can land on (just above
## the water), the swan's neck (solid) at the front.
func _swan(at: Vector3, parent: Node) -> void:
	var deck_y := -0.25
	_col_box("SwanDeck", Vector3(6.4, 0.6, 13.0), _at(Vector3(at.x, deck_y - 0.3, at.z)), parent, "wood")
	var hull := _mat(Color(0.95, 0.95, 0.92), 0.4, 0.1)
	var bp := PackedVector3Array([Vector3(-3.3, 0, -6.6), Vector3(3.3, 0, -6.6), Vector3(-3.3, 0, 6.6), Vector3(3.3, 0, 6.6),
		Vector3(-2.2, -1.8, -5.6), Vector3(2.2, -1.8, -5.6), Vector3(-2.0, -1.8, 6.0), Vector3(2.0, -1.8, 6.0)])
	_own(_mi("SwanHull", _hull_mesh(bp), hull, _at(Vector3(at.x, deck_y, at.z))), parent)
	_bx(Vector3(6.0, 0.06, 12.4), _tex_mat(Color(0.55, 0.42, 0.3), "planks", 0.4), _at(Vector3(at.x, deck_y + 0.03, at.z)))
	_col_cyl("SwanNeck", 0.9, 6.0, Vector3(at.x, deck_y + 3.0, at.z + 5.6), parent)
	_beam(Vector3(at.x, deck_y, at.z + 5.6), Vector3(at.x, deck_y + 4.0, at.z + 6.6), 0.7, hull, 10)
	_beam(Vector3(at.x, deck_y + 4.0, at.z + 6.6), Vector3(at.x, deck_y + 5.6, at.z + 5.4), 0.6, hull, 10)
	_ball(0.9, hull, _at(Vector3(at.x, deck_y + 5.8, at.z + 5.2)), 10)
	_cy(0.3, 1.1, _mat(Color(1.0, 0.5, 0.1), 0.5), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(at.x, deck_y + 5.7, at.z + 4.2)), 0.05, 8)
	for s: float in [-1.0, 1.0]:
		_ball(0.15, _glow(Color(1.0, 0.2, 0.2), 3.0), _at(Vector3(at.x + s * 0.55, deck_y + 6.0, at.z + 4.7)), 6)
		_bx(Vector3(0.2, 1.8, 7.0), hull, Transform3D(Basis(Vector3.FORWARD, s * 0.35), Vector3(at.x + s * 3.0, deck_y + 0.8, at.z + 0.5)))


# ================================================================ dockhead pier
func _pier(g0: Node) -> void:
	var g := _group("Dockhead", g0)
	var h := HOUSE
	var hgt := 9.0
	# The boathouse (solid): clapboard walls, a gable roof, lit windows.
	var clap := _tex_mat(Color(0.55, 0.22, 0.2), "planks", 0.4, 0.8)
	_blk("Boathouse", h.position.x, h.end.x + 2.0, -0.5, hgt, h.position.y, h.end.y + 2.0, clap, terrain, "wood")
	var roof := PrismMesh.new()
	roof.size = Vector3(h.size.x + 3.0, 4.0, h.size.y + 3.0)
	_own(_mi("BoathouseRoof", roof, _mat(Color(0.18, 0.18, 0.22), 0.8), _at(Vector3(h.get_center().x + 1.0, hgt + 2.0, h.get_center().y + 1.0))), g)
	for k in 3:
		_bx(Vector3(2.4, 2.0, 0.1), _glow(Color(1.0, 0.75, 0.42), 1.6), _at(Vector3(h.position.x + 4.0 + k * 6.0, 5.5, h.position.y - 0.06)))
		_bx(Vector3(2.8, 2.4, 0.06), white, _at(Vector3(h.position.x + 4.0 + k * 6.0, 5.5, h.position.y - 0.03)))
	_bx(Vector3(0.1, 2.0, 2.4), _glow(Color(1.0, 0.75, 0.42), 1.6), _at(Vector3(h.position.x - 0.06, 5.5, h.position.y + 9.0)))
	_bx(Vector3(6.0, 6.0, 0.12), _mat(Color(0.35, 0.3, 0.26), 0.8), _at(Vector3(h.position.x + 10.0, 3.0, h.position.y - 0.08)))
	_sign("BOATS", Vector3(h.get_center().x, 8.0, h.position.y - 0.1), Vector3(0, 0, -1), 140, Color(1, 0.95, 0.8), g)
	# The pier railings over the water (west side and south end).
	var wrail := _mat(Color(0.92, 0.9, 0.85), 0.6)
	_rail(Vector3(PIER.position.x + 0.3, 0, SHORE_Z + 0.5), Vector3(PIER.position.x + 0.3, 0, PIER.end.y - 0.3), 1.1, wrail)
	_rail(Vector3(PIER.position.x + 0.3, 0, PIER.end.y - 0.3), Vector3(h.position.x, 0, PIER.end.y - 0.3), 1.1, wrail)
	for k in 6:
		_cy(0.35, 7.0, wood, _at(Vector3(PIER.position.x + 0.5 + k * 3.4, -3.5, PIER.end.y - 0.6)), -1.0, 8)
	# Bait shack crates (tight to the boathouse), rope coils, a crane arm.
	_col_box("BaitCrates", Vector3(4.0, 2.6, 6.0), _at(Vector3(h.position.x - 2.0, 1.3, PIER.end.y - 4.0)), g, "wood")
	for k in 4:
		_bx(Vector3(1.9, 1.25, 2.9), wood, _at(Vector3(h.position.x - 3.0 + (k % 2) * 2.0, 0.63 + (k / 2) * 1.3, PIER.end.y - 4.0 + (0.0 if k < 2 else 0.6))))
	var tor := TorusMesh.new()
	tor.inner_radius = 0.3
	tor.outer_radius = 0.9
	for p: Vector3 in [Vector3(114, 0.2, 30), Vector3(114, 0.2, 40)]:
		parts.part(tor, _mat(Color(0.75, 0.68, 0.5), 0.9), _at(p))
	_col_cyl("CraneBase", 0.8, 3.0, Vector3(146, 1.5, 14), g)
	_cy(0.7, 3.0, yellow, _at(Vector3(146, 1.5, 14)), -1.0, 10)
	_beam(Vector3(146, 3.0, 14), Vector3(146, 10.0, 14), 0.3, yellow, 8)
	_beam(Vector3(146, 10.0, 14), Vector3(134, 12.0, 14), 0.25, yellow, 6)
	_beam(Vector3(134, 12.0, 14), Vector3(134, 6.0, 14), 0.03, black, 3)
	_lantern(Vector3(114, 0, 24), g, Color(0.75, 0.8, 1.0))
	_lantern(Vector3(126, 0, 34), g, Color(1.0, 0.6, 0.3))
	_string(Vector3(114, 5.5, 24), Vector3(126, 5.5, 34), 1.0)
	_string(Vector3(126, 5.5, 34), Vector3(h.position.x, 8.0, h.position.y), 0.8)


# ================================================================ parking
func _parking(g0: Node) -> void:
	var g := _group("Parking", g0)
	_bus("Shuttle1", Vector3(-112, 0, 28), 0.0, Color(0.95, 0.75, 0.15), g, -1.0)
	_bus("Shuttle2", Vector3(-62, 0, 34), 0.0, Color(0.3, 0.55, 0.85), g, 1.0)
	# Parked cars (drivable hoods), a dumpster, speed bumps.
	_car("CarP1", Vector3(-142, 0, 58), 0.0, Color(0.45, 0.2, 0.5), g)
	_car("CarP2", Vector3(-60, 0, 50), PI * 0.5, Color(0.25, 0.4, 0.3), g)
	_car("CarP4", Vector3(-50, 0, 70), 0.2, Color(0.3, 0.32, 0.38), g)
	for d: Array in [[Vector3(-80, 0, 88.5), 0.0]]:
		var p: Vector3 = d[0]
		var b := Basis(Vector3.UP, d[1])
		_col_box("Dumpster", Vector3(5.0, 3.0, 3.0), Transform3D(b, p + Vector3.UP * 1.5), g, "metal")
		_bx(Vector3(5.0, 2.8, 3.0), _mat(Color(0.15, 0.32, 0.22), 0.6, 0.4), Transform3D(b, p + Vector3.UP * 1.4))
		_bx(Vector3(5.2, 0.2, 3.2), _mat(Color(0.1, 0.2, 0.15), 0.6, 0.4), Transform3D(b * Basis(Vector3.RIGHT, -0.3), p + b * Vector3(0, 3.0, 0.4)))
	var bump := _mat(Color(0.95, 0.75, 0.12), 0.7)
	for c: Array in [[Vector3(-87, 0, 46), 0.0], [Vector3(-36, 0, 46), 0.0], [Vector3(-132, 0, 34), PI * 0.5], [Vector3(-60, 0, 66), PI * 0.5]]:
		_curb("SpeedBump", c[0], c[1], Vector3(9, 0.22, 1.4), bump, g, 0.6)
	# Parking lamps.
	for p: Vector3 in [Vector3(-146, 0, 40), Vector3(-80, 0, 54), Vector3(-40, 0, 52), Vector3(-110, 0, 88.4)]:
		_col_cyl("ParkLamp", 0.25, 9.0, p + Vector3.UP * 4.5, g)
		_cy(0.2, 9.0, steel, _at(p + Vector3.UP * 4.5), -1.0, 8)
		_bx(Vector3(2.4, 0.3, 0.5), steel, _at(p + Vector3(0.9, 9.0, 0)))
		_bx(Vector3(1.0, 0.25, 0.45), _glow(Color(0.9, 0.85, 1.0), 2.6), _at(p + Vector3(1.6, 8.8, 0)))
	_pumpkin(Vector3(-146, 0, 30), 0.6, 0.8, g)


## A shuttle bus (solid, a flat roof you can drive on) and a loading
## ramp up to its roof from one end (`ramp_side` -1 = west end, 1 = east).
func _bus(node_name: String, at: Vector3, yaw: float, col: Color, parent: Node, ramp_side: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	var g := _group(node_name, parent)
	var l := 22.0
	var h := 6.2
	var w := 6.4
	_blk(node_name + "Body", at.x - l * 0.5, at.x + l * 0.5, -0.2, h, at.z - w * 0.5, at.z + w * 0.5, _mat(col, 0.45, 0.3), g, "metal")
	_bx(Vector3(l + 0.04, 1.8, w + 0.04), _mat(Color(0.12, 0.15, 0.2), 0.1, 0.4), Transform3D(b, at + Vector3.UP * 4.2))
	_bx(Vector3(l + 0.06, 0.4, w + 0.06), white, Transform3D(b, at + Vector3.UP * 2.6))
	for k in 6:
		_bx(Vector3(0.2, 1.8, w + 0.08), _mat(col, 0.45, 0.3), Transform3D(b, at + Vector3(-l * 0.5 + 2.0 + k * 3.6, 4.2, 0)))
	for s: float in [-1.0, 1.0]:
		for x: float in [-7.0, 7.0]:
			_cy(1.2, 0.8, black, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), at + Vector3(x, 1.0, s * (w * 0.5 + 0.05))), -1.0, 14)
	_bx(Vector3(l - 0.4, 0.05, w - 0.4), _mat(Color(0.5, 0.52, 0.55), 0.6, 0.4), Transform3D(b, at + Vector3.UP * (h + 0.025)))
	_sign("FESTIVAL SHUTTLE", at + Vector3(0, 2.0, -w * 0.5 - 0.06), Vector3(0, 0, -1), 80, Color(0.1, 0.1, 0.12), g)
	_sign("FESTIVAL SHUTTLE", at + Vector3(0, 2.0, w * 0.5 + 0.06), Vector3(0, 0, 1), 80, Color(0.1, 0.1, 0.12), g)
	# The ramp: a fallen sign board on trestles (wood), 18 m.
	var foot := at + Vector3(ramp_side * (l * 0.5 + 18.0), 0, 0)
	_kicker(node_name + "Ramp", foot, PI * 0.5 if ramp_side > 0.0 else -PI * 0.5, 18.0, 6.0, h, _tex_mat(Color(0.6, 0.45, 0.3), "planks", 0.3), g, 0.0, "wood")


## A parked car: a sloped hood you can drive up, a roof too high to.
func _car(node_name: String, at: Vector3, yaw: float, col: Color, parent: Node) -> void:
	var g := _group(node_name, parent)
	var b := Basis(Vector3.UP, yaw)
	var hw := 2.6
	var pts := PackedVector3Array([
		Vector3(-hw, 0.4, -5.8), Vector3(hw, 0.4, -5.8), Vector3(-hw, 0.4, 5.8), Vector3(hw, 0.4, 5.8),
		Vector3(-hw, 0.55, -5.8), Vector3(hw, 0.55, -5.8),
		Vector3(-hw, 2.7, -1.6), Vector3(hw, 2.7, -1.6),
		Vector3(-hw, 2.7, 5.8), Vector3(hw, 2.7, 5.8)])
	var body := _mat(col, 0.45, 0.4)
	_hull_body("Body", pts, Transform3D(b, at), body, g, "metal")
	var cab := PackedVector3Array([
		Vector3(-hw + 0.2, 2.7, -1.6), Vector3(hw - 0.2, 2.7, -1.6), Vector3(-hw + 0.2, 2.7, 4.2), Vector3(hw - 0.2, 2.7, 4.2),
		Vector3(-hw + 0.4, 4.9, 0.0), Vector3(hw - 0.4, 4.9, 0.0), Vector3(-hw + 0.4, 4.9, 3.4), Vector3(hw - 0.4, 4.9, 3.4)])
	_hull_body("Cabin", cab, Transform3D(b, at), body, g, "metal")
	var glass := _mat(Color(0.1, 0.12, 0.16), 0.1, 0.4)
	_bx(Vector3(hw * 2.0 - 1.0, 0.06, 2.3), glass, Transform3D(b * Basis(Vector3.RIGHT, -0.93), at + b * Vector3(0, 3.82, -0.82)))
	for s: float in [-1.0, 1.0]:
		_bx(Vector3(0.06, 1.5, 3.6), glass, Transform3D(b, at + b * Vector3(s * (hw - 0.27), 3.75, 1.6)))
		_bx(Vector3(1.0, 0.5, 0.1), _glow(Color(1.0, 0.95, 0.75), 0.8), Transform3D(b, at + b * Vector3(s * 1.7, 0.95, -5.82)))
		for z: float in [-3.8, 3.6]:
			_cy(1.1, 0.7, black, Transform3D(b * Basis(Vector3.FORWARD, PI * 0.5), at + b * Vector3(s * (hw - 0.1), 0.85, z)), -1.0, 14)


# ================================================================ the stage
func _stage(g0: Node) -> void:
	var g := _group("Stage", g0)
	var r := STAGE
	_blk("StageBlock", r.position.x, r.end.x, -0.5, STAGE_Y, r.position.y, r.end.y, _mat(Color(0.12, 0.1, 0.12), 0.8), terrain, "wood")
	_bx(Vector3(r.size.x, 0.06, r.size.y), _tex_mat(Color(0.3, 0.24, 0.2), "planks", 0.4, 0.6), _at(Vector3(r.get_center().x, STAGE_Y + 0.03, r.get_center().y)))
	# The front skirt (purple, a gold trim), the ramps up (two front, one
	# side).
	_bx(Vector3(r.size.x + 0.1, STAGE_Y, 0.1), _mat(Color(0.35, 0.12, 0.45), 0.8), _at(Vector3(r.get_center().x, STAGE_Y * 0.5, r.position.y - 0.06)))
	_bx(Vector3(r.size.x + 0.2, 0.2, 0.2), _mat(Color(0.95, 0.75, 0.25), 0.3, 0.8), _at(Vector3(r.get_center().x, STAGE_Y, r.position.y - 0.1)))
	var ramp := _tex_mat(Color(0.4, 0.4, 0.42), "asphalt", 0.5, 0.5, 0.5)
	_kicker("StageRampW", Vector3(-120, 0, r.position.y - 14.0), PI, 14.0, 8.0, STAGE_Y, ramp, g, 0.0, "metal")
	_kicker("StageRampE", Vector3(-92, 0, r.position.y - 14.0), PI, 14.0, 8.0, STAGE_Y, ramp, g, 0.0, "metal")
	_kicker("StageRampSide", Vector3(r.end.x + 14.0, 0, 64), PI * 0.5, 14.0, 8.0, STAGE_Y, ramp, g, 0.0, "metal")
	# The collapsed roof: the truss came down across the deck, one end on the
	# west speaker tower: a ramp from the deck up to 6.5 m.
	_kicker("FallenTruss", Vector3(-114, STAGE_Y, 67), -PI * 0.5, 14.0, 9.0, 4.0, _tex_mat(Color(0.35, 0.36, 0.4), "asphalt", 0.6, 0.5, 0.7), g, 0.0, "metal")
	var tm := _mat(Color(0.75, 0.76, 0.8), 0.35, 0.8)
	for s: float in [-1.0, 1.0]:
		var zz := 67.0 + s * 4.3
		_beam(Vector3(-114, STAGE_Y + 0.2, zz), Vector3(-100, STAGE_Y + 4.2, zz), 0.15, tm, 6)
		_beam(Vector3(-114, STAGE_Y + 1.0, zz), Vector3(-100, STAGE_Y + 5.0, zz), 0.15, tm, 6)
		for k in 7:
			var t0 := k / 7.0
			var t1 := (k + 1) / 7.0
			_beam(Vector3(-114, STAGE_Y + 0.2, zz).lerp(Vector3(-100, STAGE_Y + 4.2, zz), t0), Vector3(-114, STAGE_Y + 1.0, zz).lerp(Vector3(-100, STAGE_Y + 5.0, zz), t1), 0.08, tm, 4)
	# The truss towers at the corners (the back two still standing, the
	# front-west one bent), the fallen lighting bar.
	for p: Vector3 in [Vector3(r.position.x + 1.0, 0, r.end.y - 1.0), Vector3(r.end.x - 1.0, 0, r.end.y - 1.0), Vector3(r.end.x - 1.0, 0, r.position.y + 1.0)]:
		_col_box("TrussTower", Vector3(1.4, 14.0, 1.4), _at(Vector3(p.x, STAGE_Y + 7.0, p.z)), g, "metal")
		for cx: float in [-0.6, 0.6]:
			for cz: float in [-0.6, 0.6]:
				_beam(Vector3(p.x + cx, STAGE_Y, p.z + cz), Vector3(p.x + cx, STAGE_Y + 14.0, p.z + cz), 0.07, tm, 4)
		for k in 7:
			_beam(Vector3(p.x - 0.6, STAGE_Y + k * 2.0, p.z - 0.6), Vector3(p.x + 0.6, STAGE_Y + k * 2.0 + 2.0, p.z + 0.6), 0.05, tm, 4)
	_beam(Vector3(r.position.x + 1.0, STAGE_Y + 14.0, r.end.y - 1.0), Vector3(r.end.x - 1.0, STAGE_Y + 14.0, r.end.y - 1.0), 0.25, tm, 6)
	_beam(Vector3(r.end.x - 1.0, STAGE_Y + 14.0, r.end.y - 1.0), Vector3(r.end.x - 1.0, STAGE_Y + 14.0, r.position.y + 1.0), 0.25, tm, 6)
	for k in 6:
		_cy(0.35, 0.8, black, Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(r.position.x + 6.0 + k * 5.0, STAGE_Y + 13.3, r.end.y - 1.4)), 0.45, 8)
		_cy(0.3, 0.05, _glow([Color(0.8, 0.3, 1.0), Color(0.3, 0.8, 1.0), Color(1.0, 0.3, 0.6)][k % 3], 3.0), Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(r.position.x + 6.0 + k * 5.0, STAGE_Y + 12.95, r.end.y - 1.65)), -1.0, 8)
	# The backdrop: a big torn banner.
	_bx(Vector3(r.size.x - 4.0, 9.0, 0.1), _mat(Color(0.95, 0.8, 0.15), 0.8), _at(Vector3(r.get_center().x, STAGE_Y + 5.5, r.end.y - 0.4)))
	_bx(Vector3(6.0, 4.0, 0.12), _mat(Color(0.12, 0.08, 0.14), 0.8), Transform3D(Basis(Vector3.BACK, 0.4), Vector3(r.get_center().x + 9.0, STAGE_Y + 3.0, r.end.y - 0.45)))
	_sign("DAFFODIL FESTIVAL", Vector3(r.get_center().x - 2.0, STAGE_Y + 7.4, r.end.y - 0.5), Vector3(0, 0, -1), 200, Color(0.35, 0.15, 0.45), g)
	_sign("LIVE TONIGHT", Vector3(r.get_center().x - 2.0, STAGE_Y + 4.8, r.end.y - 0.5), Vector3(0, 0, -1), 120, Color(0.75, 0.1, 0.2), g)
	# Speaker stacks (cover on the deck).
	for p: Vector3 in [Vector3(-121, STAGE_Y, 64.5), Vector3(-91, STAGE_Y, 71)]:
		_col_box("Speakers", Vector3(4.0, 5.0, 3.0), _at(p + Vector3.UP * 2.5), g, "wood")
		_bx(Vector3(4.0, 5.0, 3.0), _mat(Color(0.08, 0.08, 0.09), 0.7), _at(p + Vector3.UP * 2.5))
		for k in 4:
			_cy(0.75, 0.1, _mat(Color(0.2, 0.2, 0.22), 0.4, 0.5), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), p + Vector3((k % 2 - 0.5) * 1.8, 1.2 + (k / 2) * 2.4, -1.52)), -1.0, 12)
	# Mic stands and a drum kit (looks only, small).
	_cy(1.0, 1.0, red, _at(Vector3(-102, STAGE_Y + 0.5, 62)), -1.0, 14)
	_cy(0.6, 0.7, white, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-104, STAGE_Y + 1.0, 62)), -1.0, 12)
	_beam(Vector3(-108, STAGE_Y, 57), Vector3(-108, STAGE_Y + 2.4, 57), 0.05, iron, 4)
	# The stage rear lane: a health bay inside barriers.
	_bay_walls(Vector3(-60, 0, 86), Vector3(0, 0, -1), g, stone)


# ================================================================ boundary
func _boundary(g0: Node) -> void:
	var g := _group("Boundary", g0)
	var t := 1.2
	# West: along the summit turnout and the road (its top follows the road),
	# then along the vendors and the parking.
	_blk("WallW1", X0 - t, X0, -0.5, HY + 1.4, Z0, ROAD_TOP, stone, terrain)
	_pblock("WallW2", X0 - t, X0, ROAD_TOP, ROAD_FOOT, -0.5, HY + 1.4, HY + 1.4, 1.4, 1.4, stone, terrain)
	_blk("WallW3", X0 - t, X0, -0.5, 1.4, ROAD_FOOT, Z1 + t, stone, terrain)
	_rail(Vector3(X0 - 0.6, HY + 1.4, Z0), Vector3(X0 - 0.6, HY + 1.4, ROAD_TOP), 1.2)
	_rail(Vector3(X0 - 0.6, HY + 1.4, ROAD_TOP), Vector3(X0 - 0.6, 1.4, ROAD_FOOT), 1.2)
	_rail(Vector3(X0 - 0.6, 1.4, ROAD_FOOT), Vector3(X0 - 0.6, 1.4, Z1), 1.2)
	# North: the summit (high along the lookout), the broken cliff fence,
	# the hill, the field.
	_blk("WallN1", X0 - t, -104.0, -0.5, HY + 1.4, Z0 - t, Z0, castle, terrain)
	_blk("WallN2", -104.0, -44.0, -0.5, LOOK_Y + 1.4, Z0 - t, Z0, castle, terrain)
	_blk("WallN3", -44.0, GAP.x, -0.5, HY + 1.4, Z0 - t, Z0, castle, terrain)
	_blk("WallN4", GAP.y, SX0, -0.5, HY + 1.4, Z0 - t, Z0, castle, terrain)
	_pblock("WallN5", SX0, SX1, Z0 - t, Z0, -0.5, HY + 1.4, 1.4, HY + 1.4, 1.4, castle, terrain)
	var x := X0
	while x < SX1:
		var top := HY + 1.4 if x < -104.0 or x >= -44.0 else LOOK_Y + 1.4
		if x > SX0:
			top = _sy(x) + 1.4
		if x < GAP.x - 0.5 or x > GAP.y + 0.5:
			_bx(Vector3(1.3, 0.9, t + 0.1), castle, _at(Vector3(x, top + 0.45, Z0 - t * 0.5)))
		x += 2.8
	_rail_fence(Vector3(SX1, 0, Z0 - 0.3), Vector3(X1, 0, Z0 - 0.3), 1.6)
	_blk("WallNField", SX1, X1, -0.5, 0.5, Z0 - t, Z0, stone, g)
	# The broken cliff fence: the wall's fallen away, a red curb at the edge,
	# signs, rubble; beyond it the cliff (lethal).
	_blk("GapStub", GAP.x, GAP.y, -0.5, HY - 3.0, Z0 - t, Z0, castle, g)
	for k in int(GAP.y - GAP.x):
		_bx(Vector3(1.0, 0.06, 0.8), red if k % 2 == 0 else white, _at(Vector3(GAP.x + k + 0.5, HY + 0.03, Z0 + 0.5)))
	for e: float in [GAP.x, GAP.y]:
		for j in 3:
			_own(_mi("GapRubble", chunks[j % chunks.size()], castle, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * rng.randf_range(0.8, 1.3)), Vector3(e + (j - 1) * 0.8, HY - 3.0, Z0 - 0.8))), g)
		var s := Vector3(e + (-1.6 if e < -35.0 else 1.6), HY, Z0 + 0.3)
		_bx(Vector3(1.4, 1.4, 0.08), _mat(Color(1.0, 0.82, 0.1), 0.6), Transform3D(Basis(Vector3.BACK, PI * 0.25), s + Vector3.UP * 2.6))
		_sign("!", s + Vector3(0, 2.5, 0.06), Vector3(0, 0, 1), 90, Color(0.1, 0.1, 0.1), g)
		_cy(0.08, 2.4, iron, _at(s + Vector3.UP * 1.2), -1.0, 5)
	for k in 5:
		_beam(Vector3(GAP.x + 1.5 + k * 1.8, HY + 0.2, Z0 - 0.4), Vector3(GAP.x + 1.5 + k * 1.8 + rng.randf_range(-0.6, 0.6), HY - 1.0, Z0 - 3.0), 0.05, iron, 4)
	_hazard("CliffEdge", "lethal", Vector3((GAP.x + GAP.y) * 0.5, HY - 7.0, Z0 - 6.5), Vector3((GAP.y - GAP.x) * 0.5 + 1.0, 6.6, 6.0), g)
	# East: the field and the vendors (a fence), then the pier.
	_rail_fence(Vector3(X1 + 0.3, 0, Z0), Vector3(X1 + 0.3, 0, PIER.position.y + 16.0), 1.6)
	_blk("WallEFoot", X1, X1 + t, -0.5, 0.5, Z0, PIER.position.y + 16.0, stone, g)
	_rail(Vector3(X1 - 0.3, 0, PIER.position.y + 16.0), Vector3(X1 - 0.3, 0, HOUSE.position.y), 1.2)
	# South (the stage rear lane).
	_blk("WallS", X0 - t, -24.0, -0.5, 1.4, Z1, Z1 + t, stone, terrain)
	_rail(Vector3(X0, 1.4, Z1 + 0.6), Vector3(-24.0, 1.4, Z1 + 0.6), 1.2)


# ================================================================ outside
func _outside(g0: Node) -> void:
	var g := _group("Outside", g0)
	var gm := ShaderMaterial.new()
	gm.shader = load("res://shaders/lawn.gdshader")
	gm.set_shader_parameter("grass_a", Color(0.14, 0.22, 0.1))
	gm.set_shader_parameter("grass_b", Color(0.1, 0.17, 0.08))
	# Ground round the park (behind the north cliff it's 12 m lower).
	_own(_mi("OutsideW", _box(Vector3(700, 0.5, 340)), gm, _at(Vector3(X0 - 350.0 - 1.2, -0.3, -80))), g)
	_own(_mi("OutsideE", _box(Vector3(700, 0.5, 340)), gm, _at(Vector3(X1 + 350.0 + 1.2, -0.3, -80))), g)
	_own(_mi("OutsideN", _box(Vector3(SX1 - X0 + 1.2, 0.5, 400)), gm, _at(Vector3((X0 - 1.2 + SX1) * 0.5, -12.3, Z0 - 200.0 - 1.2))), g)
	_own(_mi("OutsideNE", _box(Vector3(X1 - SX1 + 1.2, 0.5, 400)), gm, _at(Vector3((SX1 + X1 + 1.2) * 0.5, -0.3, Z0 - 200.0 - 1.2))), g)
	_own(_mi("FarShore", _box(Vector3(1400, 0.6, 500)), gm, _at(Vector3(0, -0.2, 410))), g)
	var cliff := _tex_mat(Color(0.38, 0.36, 0.34), "stone", 0.12)
	_own(_mi("CliffFace", _box(Vector3(SX0 - X0 + 2.4, 24.0, 1.0)), cliff, _at(Vector3((X0 + SX0) * 0.5, -0.5, Z0 - 1.7))), g)
	var cw := PackedVector3Array([Vector3(SX0, -12.5, Z0 - 2.2), Vector3(SX1, -12.5, Z0 - 2.2), Vector3(SX0, -12.5, Z0 - 1.2), Vector3(SX1, -12.5, Z0 - 1.2),
		Vector3(SX0, HY, Z0 - 2.2), Vector3(SX1, 0.0, Z0 - 2.2), Vector3(SX0, HY, Z0 - 1.2), Vector3(SX1, 0.0, Z0 - 1.2)])
	_own(_mi("CliffSlope", _hull_mesh(cw), cliff), g)
	for k in 30:
		var p := Vector3(rng.randf_range(X0, SX1), -12.0, Z0 - rng.randf_range(3.0, 9.0))
		_own(_mi("CliffRock", chunks[k % chunks.size()], cliff, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * rng.randf_range(3.0, 7.0)), p)), g)
	# Forest all round (pines and round trees), the far lake shore.
	var pines: Array = []
	var pcol: Array = []
	var round_t: Array = []
	var rcol: Array = []
	for i in 520:
		var p := Vector3.ZERO
		var side := i % 4
		match side:
			0: p = Vector3(rng.randf_range(-260, 260), -12.0, rng.randf_range(-260, -96))
			1: p = Vector3(rng.randf_range(-280, -156), 0.0, rng.randf_range(-200, 200))
			2: p = Vector3(rng.randf_range(156, 280), 0.0, rng.randf_range(-200, 70))
			_: p = Vector3(rng.randf_range(-300, 300), WATER_Y, rng.randf_range(170, 240))
		if side == 0 and (p.x < -152.0 or p.x > SX1):
			p.y = 0.0
		var h := rng.randf_range(18, 30)
		var xf := Transform3D(Basis.from_scale(Vector3.ONE * h).rotated(Vector3.UP, rng.randf() * TAU), p)
		var v := rng.randf_range(0.55, 0.8)
		if rng.randf() < 0.6:
			pines.append(xf)
			pcol.append(Color(v * 0.8, v * 0.85, v))
		else:
			round_t.append(xf)
			rcol.append(Color(v * 0.85, v * 0.8, v))
	_kit_scatter("Pines", KIT_PINES, pines, pcol, g, 1.0, true)
	_kit_scatter("Trees", KIT_ROUND, round_t, rcol, g, 1.0, true)
	# The Hanging Hills behind Castle Craig: dark ridges far off.
	var hm := _mat(Color(0.08, 0.1, 0.12), 0.95)
	for k in 7:
		var a := -0.9 + k * 0.3
		var r := rng.randf_range(560, 700)
		var hh := rng.randf_range(70, 140)
		_own(_mi("Ridge", _sphere(1.0, 10), hm, Transform3D(Basis.from_scale(Vector3(rng.randf_range(160, 260), hh, 120)), Vector3(sin(a) * r, -20.0, -cos(a) * r))), g)
	# Town lights across the lake (south), low.
	var town: Array = []
	var tcol: Array = []
	for i in 140:
		town.append(Transform3D(Basis.from_scale(Vector3(rng.randf_range(4, 9), rng.randf_range(3, 10), rng.randf_range(4, 9))), Vector3(rng.randf_range(-400, 400), 2.0, rng.randf_range(260, 330))))
		tcol.append(Color(1.0, 0.75, 0.4) if rng.randf() < 0.4 else Color(0.08, 0.08, 0.1))
	var tm := _vertex_color_mat(0.8)
	tm.emission_enabled = true
	tm.emission_energy_multiplier = 0.6
	_scatter("Town", _box(Vector3.ONE), tm, town, tcol, g, false)
	# The moon.
	_own(_mi("Moon", _sphere(28.0, 20), _mat(Color(0.95, 0.93, 1.0), 0.9, 0.0, 2.4), _at(Vector3(520, 300, 560))), g)


# ================================================================ lights
func _lights(g0: Node) -> void:
	var g := _group("Lights", g0)
	var warm := Color(1.0, 0.68, 0.38)
	# Castle Craig uplit (spots from its foot).
	for s: float in [-1.0, 1.0]:
		var sp := SpotLight3D.new()
		sp.name = "CastleUplight"
		sp.light_color = Color(0.85, 0.6, 1.0) if s < 0.0 else Color(1.0, 0.75, 0.5)
		sp.light_energy = 6.0
		sp.spot_range = 50.0
		sp.spot_angle = 30.0
		var from := TOWER + Vector3(s * 9.0, 0.6, 16.0)
		sp.transform = Transform3D(Basis.looking_at(TOWER + Vector3(0, 20, 0) - from, Vector3.UP), from)
		_own(sp, g)
	_light("SummitGlow", Vector3(-80, HY + 6.0, -66), warm, 2.0, 30.0, g)
	_light("RoadGlow", Vector3(-142, 7.0, -40), warm, 1.6, 28.0, g)
	_light("StorageGlow", Vector3(-76, 5.5, -45), warm, 2.2, 34.0, g)
	_light("WestVendorsA", Vector3(-118, 6.0, -10), warm, 2.6, 34.0, g)
	_light("WestVendorsB", Vector3(-72, 6.0, -10), warm, 2.6, 34.0, g)
	_light("FerrisGlowA", FERRIS + Vector3(0, 10.0, 6.0), Color(1.0, 0.4, 0.8), 3.0, 36.0, g)
	_light("FerrisGlowB", FERRIS + Vector3(0, 30.0, 4.0), Color(0.75, 0.5, 1.0), 3.0, 40.0, g)
	_light("CarouselGlow", Vector3(CAROUSEL.x, 8.0, CAROUSEL.y), Color(1.0, 0.75, 0.4), 2.6, 26.0, g)
	_light("FunHouseA", Vector3(FUNH.position.x + 8.0, 4.5, FUNH.get_center().y), Color(0.8, 0.3, 1.0), 2.4, 14.0, g)
	_light("FunHouseB", Vector3(FUNH.end.x - 8.0, 4.5, FUNH.get_center().y), Color(0.3, 0.9, 0.8), 2.4, 14.0, g)
	_light("FountainGlow", Vector3(FOUNT.x, 3.0, FOUNT.y), Color(0.55, 0.75, 1.0), 2.2, 22.0, g)
	_light("HayGlow", Vector3(HAY.x, 7.0, HAY.y), warm, 1.6, 22.0, g)
	_light("EastVendorsA", Vector3(76, 6.0, -10), warm, 2.6, 34.0, g)
	_light("EastVendorsB", Vector3(124, 6.0, -10), warm, 2.6, 34.0, g)
	_light("FieldGlowA", Vector3(90, 4.0, -70), Color(1.0, 0.55, 0.15), 2.2, 34.0, g)
	_light("FieldGlowB", Vector3(130, 4.0, -55), Color(1.0, 0.55, 0.15), 2.0, 30.0, g)
	_light("HillGlow", Vector3(18, _sy(18.0) + 6.0, -62), Color(1.0, 0.7, 0.3), 2.0, 34.0, g)
	_light("ParkingA", Vector3(-110, 7.0, 36), Color(0.8, 0.8, 1.0), 2.0, 36.0, g)
	_light("ParkingB", Vector3(-60, 7.0, 64), Color(0.8, 0.8, 1.0), 2.0, 34.0, g)
	_light("BoardwalkA", Vector3(10, 5.0, 33), Color(0.75, 0.75, 1.0), 2.0, 30.0, g)
	_light("BoardwalkB", Vector3(84, 5.0, 33), Color(0.75, 0.75, 1.0), 2.0, 30.0, g)
	_light("Dockhead", Vector3(124, 6.0, 30), warm, 2.2, 30.0, g)
	for s: float in [-1.0, 1.0]:
		var sp := SpotLight3D.new()
		sp.name = "StageSpot"
		sp.light_color = Color(0.75, 0.35, 1.0) if s < 0.0 else Color(0.35, 0.85, 1.0)
		sp.light_energy = 8.0
		sp.spot_range = 40.0
		sp.spot_angle = 28.0
		var from := Vector3(STAGE.get_center().x + s * 12.0, 16.0, STAGE.position.y - 10.0)
		sp.transform = Transform3D(Basis.looking_at(Vector3(STAGE.get_center().x, STAGE_Y, STAGE.get_center().y) - from, Vector3.UP), from)
		_own(sp, g)


# ================================================================ spawns etc
func _bay_walls(p: Vector3, facing: Vector3, g: Node, m: Material) -> void:
	var f := facing.normalized()
	var b := Basis(Vector3.UP, atan2(-f.x, -f.z))
	_solid_box("BayBack", Vector3(7, 1.6, 0.6), Transform3D(b, p + b * Vector3(0, 0.8, 3.6)), m, g, "concrete")
	for k: float in [-1.0, 1.0]:
		_solid_box("BaySide", Vector3(0.6, 1.6, 5.0), Transform3D(b, p + b * Vector3(k * 3.8, 0.8, 1.4)), m, g, "concrete")
	_own(_mi("BayPaint", _box(Vector3(5.6, 0.02, 6.0)), _mat(Color(0.95, 0.5, 0.1, 0.4), 0.6, 0.0, 0.3), Transform3D(b, p + b * Vector3(0, 0.02, 0.6))), g)


func _spawns(g0: Node) -> void:
	var g := _group("Spawns", g0)
	# Protected bays, each on stable ground with a pickup close by and cover
	# between it and the others: the summit road turnout, the west storage
	# lane, the east vendor turnout, the stage rear lane.
	var spots := [["Spawn1", Vector3(-145.8, HY, -85.8), Vector3(0, 0, 1)],
		["Spawn2", Vector3(-129.4, 0, -45), Vector3(1, 0, 0)],
		["Spawn3", Vector3(145.4, 0, -10), Vector3(-1, 0, 0)],
		["Spawn4", Vector3(-145.4, 0, 86.4), Vector3(1, 0, 0)]]
	for s in spots:
		_battle_spawn(s[0], s[1], s[2], g)
		_bay_walls(s[1], s[2], g, stone)


func _pickups(g0: Node) -> void:
	var g := _group("Pickups", g0)
	# The doc's plan: health in the west vendor storage recess and the stage
	# rear bay, turbo at the hill runout and the summit road turnout,
	# weapons on the carnival floor and in the parking bus bay, special
	# charge on the Ferris wheel's loading platform.
	_battle_pickup("health", Vector3(-95, 0, -59.5), g)
	_battle_pickup("health", Vector3(-60, 0, 86), g)
	_battle_pickup("turbo", Vector3(SX1 + 8.0, 0, -60), g)
	_battle_pickup("turbo", Vector3(-142, HY, -74), g)
	_battle_pickup("weapon", Vector3(-14, 0, -18), g)
	_battle_pickup("weapon", Vector3(-87, 0, 28), g)
	_battle_pickup("special", Vector3(FERRIS.x, DECK_Y, FERRIS.z + 1.0), g)
	# Extras on the other approaches (on nav points: open, drivable floor):
	# the second recess and the dockhead (health), the lookout (special),
	# a swan boat and the fun house (turbo), a bus roof (homing).
	_battle_pickup("health", Vector3(-57, 0, -59.5), g)
	_battle_pickup("health", Vector3(121, 0, 46), g)
	_battle_pickup("special", Vector3(-74, LOOK_Y, -84), g)
	_battle_pickup("turbo", Vector3(DOCKS[1], -0.25, 67.0), g)
	_battle_pickup("turbo", Vector3(-31, 0, 17), g)
	_battle_pickup("turbo", Vector3(140, 0, -86), g)
	_battle_pickup("weapon", Vector3(-112, 6.2, 28), g, "homing")
	_battle_pickup("weapon", Vector3(-104, STAGE_Y, 60), g)
	for p: Vector3 in [Vector3(-80, HY, -66), Vector3(22, _sy(22.0), -66), Vector3(100, 0, -78), Vector3(-106, 0, -10), Vector3(102, 0, -11),
			Vector3(56, 0, 23.8), Vector3(-6, 0, 32), Vector3(67, 0, 32), Vector3(132, 0, 22), Vector3(-133, 0, 60), Vector3(-34, 0, 64),
			Vector3(-112, 0, -42), Vector3(132, 0, -12), Vector3(-104, 0, 80)]:
		_battle_pickup("weapon", p, g)


func _navs(g0: Node) -> void:
	var g := _group("Nav", g0)
	var pts := {
		# the summit, the lookout
		"sT": [Vector3(-142, HY, -78), ["sW", "sR1"]],
		"sW": [Vector3(-112, HY, -64), ["sC", "sStW"]],
		"sStW": [Vector3(-106, HY, -86), ["lW"]],
		"lW": [Vector3(-80, LOOK_Y, -84), ["lE"]],
		"lE": [Vector3(-68, LOOK_Y, -84), ["sStE"]],
		"sStE": [Vector3(-42, HY, -86), ["sE", "hT1"]],
		"sC": [Vector3(-80, HY, -66), ["sE"]],
		"sE": [Vector3(-34, HY, -66), ["hT1", "hT2"]],
		# the access road
		"sR1": [Vector3(-142, _gy(-142, -66), -66), ["r1"]],
		"r1": [Vector3(-142, _gy(-142, -54), -54), ["r2"]],
		"r2": [Vector3(-142, _gy(-142, -39), -39), ["r3"]],
		"r3": [Vector3(-142, _gy(-142, -24), -24), ["r4"]],
		"r4": [Vector3(-142, 0, -4), ["wW", "kNW"]],
		# the daffodil hill (rows of points down the slope)
		"hT1": [Vector3(-14, _sy(-14.0), -84), ["h1N"]],
		"hT2": [Vector3(-14, _sy(-14.0), -66), ["h1M"]],
		"h1N": [Vector3(4, _sy(4.0), -84), ["h2N", "h1M"]],
		"h1M": [Vector3(4, _sy(4.0), -66), ["h2M", "h1S"]],
		"h1S": [Vector3(4, _sy(4.0), -42), ["h2S"]],
		"h2N": [Vector3(22, _sy(22.0), -84), ["h3N", "h2M"]],
		"h2M": [Vector3(22, _sy(22.0), -66), ["h3M", "h2S"]],
		"h2S": [Vector3(22, _sy(22.0), -42), ["h3S"]],
		"h3N": [Vector3(40, _sy(40.0), -86), ["fNW", "h3M"]],
		"h3M": [Vector3(40, _sy(40.0), -66), ["fW", "h3S"]],
		"h3S": [Vector3(40, _sy(40.0), -42), ["fSW"]],
		# the east field
		"fNW": [Vector3(64, 0, -80), ["fW", "fN"]],
		"fW": [Vector3(64, 0, -60), ["fSW", "fM"]],
		"fSW": [Vector3(66, 0, -38), ["eNW", "fS"]],
		"fN": [Vector3(100, 0, -78), ["fNE", "fM"]],
		"fM": [Vector3(100, 0, -58), ["fE", "fS"]],
		"fNE": [Vector3(140, 0, -78), ["fE"]],
		"fE": [Vector3(140, 0, -56), ["fSE"]],
		"fS": [Vector3(100, 0, -40), ["eN2", "fSE"]],
		"fSE": [Vector3(136, 0, -38), ["eNE"]],
		# the storage lane (and into the recesses)
		"kW": [Vector3(-124, 0, -45), ["kM1", "wBackW"]],
		"kM1": [Vector3(-95, 0, -45), ["kR1", "kM2", "wBack1"]],
		"kR1": [Vector3(-95, 0, -60), []],
		"kM2": [Vector3(-58, 0, -45), ["kR2", "kE", "wN3"]],
		"kR2": [Vector3(-57, 0, -60), []],
		"kE": [Vector3(-30, 0, -45), ["cNW"]],
		# the west vendors
		"wBackW": [Vector3(-129, 0, -26), ["wW"]],
		"wW": [Vector3(-128, 0, -10), ["wN1", "wS1"]],
		"wN1": [Vector3(-106, 0, -10), ["wN2", "wS2", "wBack1"]],
		"wBack1": [Vector3(-106, 0, -36), []],
		"wN2": [Vector3(-86, 0, -10), ["wN3", "wS3"]],
		"wN3": [Vector3(-58, 0, -12), ["cW"]],
		"wS1": [Vector3(-128, 0, 10.5), ["kNW", "wS2"]],
		"wS2": [Vector3(-100, 0, 13), ["wS3", "kN"]],
		"wS3": [Vector3(-80, 0, 12.5), ["kNE"]],
		# the carnival
		"cW": [Vector3(-46, 0, -12), ["cNW", "cSW"]],
		"cNW": [Vector3(-34, 0, -28), ["cFW", "cN"]],
		"cFW": [Vector3(-24, 0, -28), ["fpW"]],
		"fpW": [Vector3(-12, DECK_Y * 11.0 / 18.0, -28), ["fpC"]],
		"fpC": [Vector3(FERRIS.x, DECK_Y, -28), ["fpE"]],
		"fpE": [Vector3(18, DECK_Y * 11.0 / 18.0, -28), ["cFE"]],
		"cFE": [Vector3(32, 0, -28), ["cTE"]],
		"cN": [Vector3(-14, 0, -18), ["cNM", "cHW"]],
		"cNM": [Vector3(14, 0, -18), ["cTW", "cHE"]],
		"cHW": [Vector3(-14, 0, 6), ["cSW", "cS"]],
		"cHE": [Vector3(14, 0, -2), ["cTW", "cS2"]],
		"cSW": [Vector3(-44, 0, 6), ["kNE", "fuW"]],
		"cS": [Vector3(-8, 0, 12), ["fuE", "pW", "cS2"]],
		"cS2": [Vector3(12, 0, 10), ["pFW"]],
		"cTW": [Vector3(20, 0, -6), ["cTS"]],
		"cTS": [Vector3(34, 0, 11), ["pFE", "eSW"]],
		"cTE": [Vector3(52, 0, -24), ["eNW", "cE"]],
		"cE": [Vector3(51, 0, -6), ["eW", "eSW"]],
		# the fun house (a lane through it)
		"fuW": [Vector3(-50, 0, 17), ["fuM", "kNE"]],
		"fuM": [Vector3(-31, 0, 17), ["fuE"]],
		"fuE": [Vector3(-12, 0, 17), ["pW"]],
		# the east vendors
		"eNW": [Vector3(62, 0, -34), ["eN2", "eW"]],
		"eN2": [Vector3(102, 0, -36), ["eNE", "eMid"]],
		"eNE": [Vector3(138, 0, -36), ["eE"]],
		"eW": [Vector3(62, 0, -10), ["eM", "eSW"]],
		"eM": [Vector3(86, 0, -11), ["eMid", "eS"]],
		"eMid": [Vector3(102, 0, -11), ["eM2"]],
		"eM2": [Vector3(116, 0, -11), ["eE"]],
		"eE": [Vector3(138, 0, -12), ["eSE"]],
		"eSW": [Vector3(58, 0, 12), ["pE1", "eS"]],
		"eS": [Vector3(84, 0, 12), ["eS2"]],
		"eS2": [Vector3(106, 0, 11), ["dN"]],
		"eSE": [Vector3(138, 0, 10), ["dN", "dE"]],
		# the promenade, round the fountain's rim
		"pW": [Vector3(-4, 0, 22), ["pFW", "bW2"]],
		"pFW": [Vector3(11.5, 0, 15), ["pFN", "pFS"]],
		"pFN": [Vector3(FOUNT.x, 0, FOUNT.y - 12.5), ["pFE"]],
		"pFS": [Vector3(FOUNT.x, 0, FOUNT.y + 12.5), ["pFE", "b2"]],
		"pFE": [Vector3(FOUNT.x + 12.5, 0, FOUNT.y), ["pE1"]],
		"pE1": [Vector3(56, 0, 23.8), ["pE2", "b4"]],
		"pE2": [Vector3(83, 0, 23.8), ["pE3", "b5"]],
		"pE3": [Vector3(108, 0, 23.8), ["dW", "dN", "b6"]],
		# the boardwalk, the shore ledge, the docks
		"bW": [Vector3(-26, 0, 32), ["bW2", "lgW", "kE2"]],
		"bW2": [Vector3(-6, 0, 32), ["b1"]],
		"b1": [Vector3(DOCKS[0], 0, 32), ["b2", "lg1"]],
		"b2": [Vector3(28, 0, 32), ["b3"]],
		"b3": [Vector3(DOCKS[1], 0, 32), ["b4", "lg2"]],
		"b4": [Vector3(67, 0, 32), ["b5"]],
		"b5": [Vector3(DOCKS[2], 0, 32), ["b6", "lg3"]],
		"b6": [Vector3(100, 0, 32), ["dW"]],
		"lgW": [Vector3(-20, 0, 40.5), ["lg1"]],
		"lg1": [Vector3(DOCKS[0], 0, 40.5), ["dk1", "lg2"]],
		"dk1": [Vector3(DOCKS[0], 0, 54), []],
		"lg2": [Vector3(DOCKS[1], 0, 40.5), ["dk2", "lg3"]],
		"dk2": [Vector3(DOCKS[1], 0, 54), []],
		"lg3": [Vector3(DOCKS[2], 0, 40.5), ["dk3", "lgE"]],
		"dk3": [Vector3(DOCKS[2], 0, 54), []],
		"lgE": [Vector3(109, 0, 40.5), ["dW"]],
		# the dockhead pier
		"dW": [Vector3(118, 0, 32), ["dN", "dS", "dE"]],
		"dN": [Vector3(124, 0, 16), ["dE"]],
		"dE": [Vector3(140, 0, 26), []],
		"dS": [Vector3(121, 0, 46), []],
		# the parking, the buses, the stage
		"kNW": [Vector3(-134, 0, 19), ["kN", "kW1"]],
		"kN": [Vector3(-87, 0, 20), ["kNE", "kM", "kE1"]],
		"kNE": [Vector3(-48, 0, 8), ["fuW"]],
		"kW1": [Vector3(-146, 0, 28), ["kW2", "bus1R"]],
		"kW2": [Vector3(-134, 0, 38.5), ["stRW", "kSW"]],
		"stRW": [Vector3(-120, 0, 38.5), ["kM", "stW"]],
		"kM": [Vector3(-92, 0, 38.5), ["stE", "kE2", "kSE"]],
		"kE1": [Vector3(-29, 0, 28), ["bus2E", "bW"]],
		"bus2E": [Vector3(-29, 0, 34), ["kE2", "bus2R"]],
		"kE2": [Vector3(-29, 0, 44), ["kSE2", "bW"]],
		"kSW": [Vector3(-132, 0, 66), ["rW"]],
		"kSE": [Vector3(-62, 0, 60), ["stSide", "rE"]],
		"kSE2": [Vector3(-34, 0, 64), ["rE2"]],
		"stW": [Vector3(-120, STAGE_Y, 57), ["stC"]],
		"stE": [Vector3(-92, STAGE_Y, 57), ["stC", "stSE"]],
		"stC": [Vector3(-104, STAGE_Y, 60), []],
		"stSE": [Vector3(-90, STAGE_Y, 64), ["stSide"]],
		"stSide": [Vector3(-68, 0, 64), []],
		"rW": [Vector3(-138, 0, 80), ["rM"]],
		"rM": [Vector3(-104, 0, 80), ["rE"]],
		"rE": [Vector3(-70, 0, 80), ["rE2"]],
		"rE2": [Vector3(-36, 0, 80), []],
		"bus1R": [Vector3(-132, 3.1, 28), ["bus1T"]],
		"bus1T": [Vector3(-112, 6.2, 28), []],
		"bus2R": [Vector3(-42, 3.1, 34), ["bus2T"]],
		"bus2T": [Vector3(-62, 6.2, 34), []],
	}
	for id in pts:
		_nav(id, pts[id][0], pts[id][1], g)
