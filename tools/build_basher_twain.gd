extends "res://tools/arena_kit.gd"
## Basher Park level 9 (the finale): The Mark Twain House and Museum
## (Rauel's design doc, level 9; concept art direction B9: magic hour, warm
## gaslight in the tall windows, red-orange patterned brick with black and
## vermilion bands, dark wood, deep green and gold rooms).
## North is -z, east is +x. Ground at y 0; the house and the conservatory
## stand on a 3 m brick terrace (their ground floors at 3).
##   - the front lawn (west, x -150..-64): the start at the gates, brick
##     paths, the dry fountain (P on its rim), the Twain statue (E in the
##     recess through its pedestal), angled planters, benches, hedges with
##     rigid edging,
##   - the wraparound porch (x -64..-50, wrapping round to x -24 on both
##     sides): broad steps and dual handrails up the front, columns and
##     rocking chairs, the long front railing (the signature rail, north end
##     to south end, rising in a steamboat arch over the steps), the upper
##     veranda on its roof (its own railing), its chute down to the north,
##   - the house (x -50..10, z -40..40; ground floor 3, upper floor 14,
##     ceilings 25.4): the grand hall (the staircase, the bridge to the east
##     landing, the gallery balconies, the reinforced ceiling rail by the
##     chandeliers), the library (north: bookshelf ledges, the hearth ramp
##     and the mantel, the gallery stair down from the upper galleries, the
##     cat), the servants' wing (south: the kitchen counter circuit up its
##     narrow stair, laptop 2 under the island; rear and side doors out),
##     the museum galleries upstairs (north: display cases, O in the open
##     exhibit), the billiard room and study (upstairs south: the billiard
##     table funbox, the riverboat model), the steep slate roof (two ridges,
##     wall-ride slopes) and the turret (south-east) with its spiral up to
##     the launch onto the roof,
##   - the conservatory (east of the house, x 10..50): glass walls and roof,
##     the tiled circuit round its dry fountain, angled plant pots; its
##     ridge rail carries T; the garden slope south of it,
##   - the carriage house (x 72..120, z -84..-24): the barn (the ramp insert
##     through the arched doorway up to the hay loft and its K railing, the
##     loft launch out of the hay door) and the coach shed (the antique
##     carriage with laptop 1, the tack room's saddle racks; its roof
##     parapet rail launches the transfer to the conservatory ridge; the
##     return chute down its east side),
##   - museum parking (north): tour buses with roof rails (laptop 3 on one),
##     speed bumps, the dumpster ascent, the Museum Center behind,
##   - the back gardens (south): the servants' yard, the hedge maze, the
##     greenhouse (its ridge an optional high lock), garden walks back to
##     the lawn.
## Main loop: front lawn -> porch -> grand hall -> galleries -> (gallery
## stair) -> conservatory -> carriage house -> parking -> front lawn.
## Elevated: grand staircase -> gallery balcony -> ceiling rail; hay loft
## -> roof parapet -> conservatory ridge (-> into the galleries, or off onto
## the garden slope); turret spiral -> roof slope -> ridge.
## Scale: the doc's 110 x 85 m about 2.6 times (290 x 237 m inside the
## fence). Built in world metres (no group scale).
## Run: godot --headless --path . --script res://tools/build_basher_twain.gd

# ---------------------------------------------------------------- layout
const X0 := -150.0        # the fence
const X1 := 140.0
const Z0 := -125.0
const Z1 := 112.0
# The house.
const HX0 := -50.0
const HX1 := 10.0
const HZ := 40.0
const WT := 1.2           # outer walls (inside the footprint)
const GF := 3.0           # ground floor
const UF := 14.0          # upper floor
const CEIL := 25.4        # the ceilings (roof slab's underside)
const RF := 26.0          # the roof slab's top (the eaves)
const RIDGE := 44.0
# The porch.
const PX := -64.0         # its outer edge (the front)
const PZ := 54.0          # its outer edge (the wraps)
const PR := 14.0          # corner radius (round the house's corners)
const PE := -24.0         # the wraps' east ends
const RIN := 0.4          # the railing's line inside the edge
const ARCH := 14.0        # the steps' arch: z -ARCH..ARCH
# The lawn.
const FC := Vector3(-104, 0, -34)    # the dry fountain
const SC := Vector3(-104, 0, 36)     # the statue
const RIM_R := 9.6
const RIM_Y := 2.05
# The conservatory.
const CX0 := 10.0
const CX1 := 50.0
const CZ0 := -44.5
const CZ1 := -4.5
const CRZ := -24.5        # its ridge line (in line with the parapet rail)
const CWALL := 9.5        # glass walls' top
const CTOP := 13.5        # the ridge
# The carriage house.
const KX0 := 72.0
const KX1 := 120.0
const KZ0 := -84.0
const KZM := -48.0        # barn | coach shed
const KZ1 := -24.0
const LOFT := 12.5        # the hay loft (= the coach shed's roof)
const BARN_EAVE := 21.4
const BARN_RIDGE := 31.4
# The turret.
const TC := Vector3(8, 0, 56)
const T_R := 6.0          # tower radius
const T_IN := 6.4         # the spiral's inner and outer edges
const T_OUT := 13.4
const T_TOP := 18.0       # where the spiral ends

var m_brick: ShaderMaterial
var m_brick_dark: ShaderMaterial
var m_stone: ShaderMaterial
var m_slate: ShaderMaterial
var m_slate_red: ShaderMaterial
var m_paving: ShaderMaterial
var m_lawn: ShaderMaterial
var m_lawn2: ShaderMaterial
var m_hedge: ShaderMaterial
var m_ctile: ShaderMaterial
var m_ktile: ShaderMaterial
var m_carpet: ShaderMaterial
var m_carpet_g: ShaderMaterial
var m_win: ShaderMaterial
var m_win_g: ShaderMaterial
var m_win_in: ShaderMaterial
var m_basin: ShaderMaterial
var m_parquet: StandardMaterial3D
var m_porch: StandardMaterial3D
var m_wood: StandardMaterial3D
var m_wood_lt: StandardMaterial3D
var m_hay: StandardMaterial3D
var m_asphalt: StandardMaterial3D
var m_gravel: StandardMaterial3D
var m_cream: StandardMaterial3D
var m_black: StandardMaterial3D
var m_verm: StandardMaterial3D
var m_green: StandardMaterial3D
var m_red: StandardMaterial3D
var m_ochre: StandardMaterial3D
var m_gold: StandardMaterial3D
var m_iron: StandardMaterial3D
var m_glass: StandardMaterial3D
var m_wiron: StandardMaterial3D
var m_felt: StandardMaterial3D
var m_bronze: StandardMaterial3D
var m_haint: StandardMaterial3D
var m_lamp: StandardMaterial3D
var m_fire: StandardMaterial3D
var m_dark: StandardMaterial3D
var m_terracotta: StandardMaterial3D
var m_plaster: StandardMaterial3D
var m_books: Array = []

var _unit_box := BoxMesh.new()
var _parts := {}
var _tree_xf: Array = []
var _far_tree_xf: Array = []
var _bush_xf: Array = []


func _configure() -> void:
	EDGE_RAILS = true
	OUT = "res://scenes/basher/twain.tscn"
	TRACK_ID = "basher_twain"
	TRACK_NAME = "Sam L. Clemens Estate"
	ARENA = true
	USE_TERRAIN = false
	# Magic hour: the sun low in the west-south-west, on the front of the
	# house; a deep dusk sky over the gardens behind it.
	SUN = {"color": Color(1.0, 0.72, 0.48), "energy": 1.1, "rot": Vector3(-14, 288, 0)}
	SKY = {"top": Color(0.09, 0.15, 0.4), "horizon": Color(0.98, 0.62, 0.42), "ground": Color(0.16, 0.16, 0.2)}
	LOOK = {"warmth": 0.9, "sun_el": 13.0, "min_sun": 13.0,
		"haze": 0.00035, "saturation": 1.25, "ao": 2.3, "sun_energy": 2.2, "ambient": 0.8}


func _features() -> void:
	_mats()
	var g := _group("TwainHouse")
	_ground(g)
	_boundary(g)
	_lawn(g)
	_fountain(g)
	_statue(g)
	_porch(g)
	_house_shell(g)
	_hall(g)
	_library(g)
	_kitchen(g)
	_galleries(g)
	_south_rooms(g)
	_roof(g)
	_turret(g)
	_conservatory(g)
	_yard(g)
	_carriage_house(g)
	_parking(g)
	_gardens(g)
	_maze(g)
	_greenhouse(g)
	_collectibles(g)
	_career(g)
	_flush(g)
	var start := Marker3D.new()
	start.name = "Start"
	start.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-138, 0.6, 0))
	_own(start, _root)
	_manager("StuntManager", "res://scripts/stunt/stunt_manager.gd", {
		"level_id": "twain", "bounds_polygon": PackedVector2Array([Vector2(-150, -125), Vector2(140, -125), Vector2(140, 112), Vector2(-150, 112)]), "level_name": "Sam L. Clemens Estate", "target_score": 50000,
		"music_track": "wadsworth", "start_path": NodePath("../Start"), "kill_height": -15.0,
		"has_signature": true, "signature_name": "FRONT PORCH RAILING"})


# ================================================================ helpers
func _shader(path: String, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	return m


func _blocks(a: Color, b: Color, j: Color, block: Vector2, jw: float) -> ShaderMaterial:
	return _shader("res://shaders/stone_blocks.gdshader", {"stone_a": a, "stone_b": b, "joint": j, "block": block, "joint_w": jw})


func _mats() -> void:
	m_brick = _blocks(Color(0.76, 0.34, 0.2), Color(0.62, 0.26, 0.15), Color(0.84, 0.75, 0.62), Vector2(0.95, 0.36), 0.05)
	m_brick_dark = _blocks(Color(0.55, 0.22, 0.14), Color(0.45, 0.17, 0.11), Color(0.62, 0.55, 0.48), Vector2(0.95, 0.36), 0.05)
	m_stone = _blocks(Color(0.72, 0.68, 0.6), Color(0.6, 0.57, 0.5), Color(0.42, 0.4, 0.36), Vector2(2.2, 0.9), 0.06)
	m_slate = _blocks(Color(0.26, 0.25, 0.3), Color(0.2, 0.19, 0.24), Color(0.12, 0.12, 0.14), Vector2(1.0, 0.55), 0.05)
	m_slate_red = _blocks(Color(0.62, 0.22, 0.14), Color(0.5, 0.17, 0.11), Color(0.2, 0.1, 0.08), Vector2(1.0, 0.55), 0.05)
	m_paving = _blocks(Color(0.66, 0.32, 0.22), Color(0.56, 0.26, 0.17), Color(0.62, 0.57, 0.5), Vector2(0.7, 0.35), 0.06)
	m_lawn = _shader("res://shaders/lawn.gdshader", {"grass_a": Color(0.33, 0.52, 0.2), "grass_b": Color(0.24, 0.41, 0.14), "stripe": 14.0})
	m_lawn2 = _shader("res://shaders/lawn.gdshader", {"grass_a": Color(0.28, 0.46, 0.18), "grass_b": Color(0.22, 0.38, 0.13), "stripe": 30.0})
	m_hedge = _shader("res://shaders/topiary.gdshader", {"leaf": Color(0.13, 0.32, 0.12), "tip": Color(0.32, 0.52, 0.18)})
	m_ctile = _shader("res://shaders/mall_floor.gdshader", {"tile": 2.2, "base": Color(0.86, 0.8, 0.68), "c1": Color(0.66, 0.3, 0.2), "c2": Color(0.2, 0.42, 0.3),
		"c3": Color(0.78, 0.6, 0.36), "c4": Color(0.62, 0.36, 0.24), "grout": Color(0.55, 0.5, 0.44), "coloured": 0.45})
	m_ktile = _shader("res://shaders/mall_floor.gdshader", {"tile": 2.0, "base": Color(0.9, 0.87, 0.8), "c1": Color(0.16, 0.16, 0.17), "c2": Color(0.2, 0.2, 0.22),
		"c3": Color(0.24, 0.22, 0.2), "c4": Color(0.18, 0.18, 0.2), "grout": Color(0.6, 0.58, 0.55), "coloured": 0.5})
	m_carpet = _shader("res://shaders/casino_carpet.gdshader", {"base": Color(0.42, 0.06, 0.09), "gold": Color(0.82, 0.6, 0.2)})
	m_carpet_g = _shader("res://shaders/casino_carpet.gdshader", {"base": Color(0.07, 0.24, 0.16), "gold": Color(0.78, 0.6, 0.24)})
	m_basin = _shader("res://shaders/grid.gdshader", {"base_color": Color(0.5, 0.62, 0.62), "line_color": Color(0.88, 0.86, 0.8), "cell_size": 1.0, "line_width": 0.06})
	m_win = _shader("res://shaders/window_arch.gdshader", {"aspect": 2.0, "trim": Color(0.92, 0.84, 0.68), "iron": Color(0.08, 0.07, 0.06), "warm": Color(1.0, 0.66, 0.3), "glow": 1.25, "lit": 1.0})
	m_win_g = _shader("res://shaders/window_arch.gdshader", {"aspect": 1.5, "trim": Color(0.92, 0.84, 0.68), "iron": Color(0.08, 0.07, 0.06), "warm": Color(1.0, 0.66, 0.3), "glow": 1.1, "lit": 1.0})
	m_win_in = _shader("res://shaders/window_arch.gdshader", {"aspect": 2.0, "trim": Color(0.3, 0.18, 0.1), "iron": Color(0.06, 0.05, 0.04), "warm": Color(0.35, 0.42, 0.7), "glow": 0.7, "lit": 0.6})
	m_parquet = _tex_mat(Color(0.74, 0.47, 0.27), "planks", 0.55, 0.45)
	m_porch = _tex_mat(Color(0.7, 0.54, 0.36), "planks", 0.55, 0.7)
	m_wood = _tex_mat(Color(0.42, 0.24, 0.14), "planks", 0.5, 0.55)
	m_wood_lt = _tex_mat(Color(0.8, 0.6, 0.38), "planks", 0.5, 0.7)
	m_hay = _tex_mat(Color(0.95, 0.8, 0.42), "sand", 0.35, 0.95)
	m_asphalt = _tex_mat(Color(0.28, 0.28, 0.3), "asphalt", 0.08, 0.9)
	m_gravel = _tex_mat(Color(0.8, 0.73, 0.6), "sand", 0.2, 0.95)
	m_cream = _mat(Color(0.94, 0.87, 0.7), 0.7)
	m_black = _mat(Color(0.07, 0.065, 0.06), 0.6)
	m_verm = _mat(Color(0.86, 0.24, 0.1), 0.6)
	m_green = _mat(Color(0.1, 0.3, 0.21), 0.85)
	m_red = _mat(Color(0.46, 0.09, 0.1), 0.85)
	m_ochre = _mat(Color(0.82, 0.62, 0.32), 0.85)
	m_gold = _mat(Color(0.9, 0.68, 0.28), 0.35, 0.7)
	m_iron = _mat(Color(0.09, 0.09, 0.1), 0.45, 0.6)
	m_glass = _mat(Color(0.74, 0.88, 0.9, 0.2), 0.05, 0.2)
	m_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	m_wiron = _mat(Color(0.93, 0.93, 0.9), 0.5, 0.3)
	m_felt = _mat(Color(0.07, 0.44, 0.22), 0.95)
	m_bronze = _mat(Color(0.42, 0.3, 0.18), 0.4, 0.75)
	m_haint = _mat(Color(0.56, 0.76, 0.8), 0.8)
	m_lamp = _mat(Color(1.0, 0.78, 0.45), 0.3, 0.0, 3.0)
	m_fire = _mat(Color(1.0, 0.45, 0.12), 0.5, 0.0, 4.0)
	m_dark = _mat(Color(0.12, 0.1, 0.09), 0.85)
	m_terracotta = _mat(Color(0.72, 0.36, 0.22), 0.85)
	m_plaster = _mat(Color(0.86, 0.8, 0.68), 0.85)
	for c: Color in [Color(0.5, 0.1, 0.1), Color(0.12, 0.26, 0.18), Color(0.16, 0.18, 0.36), Color(0.45, 0.28, 0.12), Color(0.62, 0.48, 0.2), Color(0.3, 0.12, 0.2)]:
		m_books.append(_mat(c, 0.7))


## Small parts gathered by look and drawn as one MultiMesh each.
func _part(mesh: Mesh, mat: Material, xf: Transform3D) -> void:
	if mesh is BoxMesh:
		var sz := (mesh as BoxMesh).size
		xf = Transform3D(Basis(xf.basis.x * sz.x, xf.basis.y * sz.y, xf.basis.z * sz.z), xf.origin)
		mesh = _unit_box
	var key := "%s|%s|%s|%d" % [mesh.get_class(), mesh.get_aabb().size.snappedf(0.001), _mesh_key(mesh), mat.get_instance_id()]
	if not _parts.has(key):
		_parts[key] = [mesh, mat, []]
	(_parts[key][2] as Array).append(xf)


## A box part: centre, size, turned by b.
func _pb(c: Vector3, s: Vector3, mat: Material, b := Basis.IDENTITY) -> void:
	if _seg_on:
		_seg_parts.append([Transform3D(b * Basis.from_scale(s), c), mat])
		return
	_part(_unit_box, mat, Transform3D(b * Basis.from_scale(s), c))


## (Oct 23, Rauel: inside the house the camera "can't see through" a wall.
## The camera fades whatever single mesh is in its way, but the wallpaper,
## wainscot and rails were drawn in the level-wide batches, which it can't
## fade one wall at a time.) Each wall piece's dressing becomes one mesh of
## its own, under the wall, so the two fade together.
var _seg_on := false
var _seg_parts: Array = []

func _seg_mesh(wall: Node3D) -> void:
	_seg_on = false
	if _seg_parts.is_empty():
		return
	var inv := wall.global_transform.affine_inverse() if wall.is_inside_tree() else wall.transform.affine_inverse()
	var by_mat := {}
	for e: Array in _seg_parts:
		var m: Material = e[1]
		if not by_mat.has(m):
			by_mat[m] = []
		(by_mat[m] as Array).append(inv * (e[0] as Transform3D))
	var mesh := ArrayMesh.new()
	for m: Material in by_mat:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for xf: Transform3D in by_mat[m]:
			st.append_from(_unit_box, 0, xf)
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, m)
	_seg_parts.clear()
	var mi := MeshInstance3D.new()
	mi.name = "Dressing"
	mi.mesh = mesh
	wall.add_child(mi)
	mi.owner = _root


func _flush(parent: Node) -> void:
	var g := _group("Details", parent)
	var i := 0
	for key: String in _parts:
		var e: Array = _parts[key]
		_scatter("Parts%d" % i, e[0], e[1], e[2], [], g)
		i += 1
	_parts.clear()
	if not _tree_xf.is_empty():
		_kit_scatter("Trees", KIT_ROUND, _tree_xf, [], g, 1.0, true)
	if not _far_tree_xf.is_empty():
		_kit_scatter("FarTrees", KIT_ROUND, _far_tree_xf, [], g, 1.0, true, false)
	if not _bush_xf.is_empty():
		_kit_scatter("Bushes", KIT_BUSHES, _bush_xf, [], g, 1.0, true)


## A solid box from its bounds.
func _bx(nm: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, mat: Material, parent: Node, surface := "concrete") -> StaticBody3D:
	return _solid_box(nm, Vector3(x1 - x0, y1 - y0, z1 - z0), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)), mat, parent, surface)


## A solid box with no mesh (round a figure made of meshes).
func _collider(nm: String, c: Vector3, size: Vector3, parent: Node, b := Basis.IDENTITY) -> void:
	var sb := StaticBody3D.new()
	sb.name = nm
	sb.transform = Transform3D(b, c)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	sb.add_child(cs)
	_own(sb, parent)


func _yaw_to(d: Vector3) -> float:
	return atan2(-d.x, -d.z)


## A wall along x (at z = `at`) or along z (at x = `at`), `thick` thick,
## from..to along it, y0..y1, with openings: Vector4(from, to, bottom, top).
## `paint_lo` / `paint_hi`: the facing (-z or -x / +z or +x) gets a lining
## (wallpaper, null = none) with a dark wood dado and a gold picture rail
## at each floor.
func _wall(nm: String, along_x: bool, at: float, from: float, to: float, y0: float, y1: float, thick: float, gaps: Array, mat: Material, parent: Node, paint_lo: Material = null, paint_hi: Material = null) -> void:
	var cuts: Array = [from, to]
	for gp: Vector4 in gaps:
		cuts.append(clampf(gp.x, from, to))
		cuts.append(clampf(gp.y, from, to))
	cuts.sort()
	var k := 0
	for i in cuts.size() - 1:
		var a: float = cuts[i]
		var b: float = cuts[i + 1]
		if b - a < 0.05:
			continue
		var mid := (a + b) * 0.5
		var opens: Array = []
		for gp: Vector4 in gaps:
			if gp.x <= mid and mid <= gp.y:
				opens.append(Vector2(gp.z, gp.w))
		opens.sort_custom(func(p: Vector2, q: Vector2) -> bool: return p.x < q.x)
		var y := y0
		var spans: Array = []
		for o: Vector2 in opens:
			if o.x > y + 0.05:
				spans.append(Vector2(y, o.x))
			y = maxf(y, o.y)
		if y1 > y + 0.05:
			spans.append(Vector2(y, y1))
		for s: Vector2 in spans:
			var c := Vector3(mid, (s.x + s.y) * 0.5, at) if along_x else Vector3(at, (s.x + s.y) * 0.5, mid)
			var size := Vector3(b - a, s.y - s.x, thick) if along_x else Vector3(thick, s.y - s.x, b - a)
			var wall := _solid_box("%s%d" % [nm, k], size, Transform3D(Basis.IDENTITY, c), mat, parent, "concrete")
			k += 1
			_seg_on = true
			for side: float in [-1.0, 1.0]:
				var pm: Material = paint_lo if side < 0.0 else paint_hi
				if pm == null:
					continue
				var n := Vector3(0, 0, side) if along_x else Vector3(side, 0, 0)
				var face := c + n * (thick * 0.5 + 0.02)
				var fs := Vector3(b - a, s.y - s.x, 0.04) if along_x else Vector3(0.04, s.y - s.x, b - a)
				_pb(face, fs, pm)
				for lv: float in [GF, UF]:
					var d0 := maxf(s.x, lv)
					var d1 := minf(s.y, lv + 2.2)
					if d1 > d0 + 0.1:
						var ds := Vector3(b - a, d1 - d0, 0.12) if along_x else Vector3(0.12, d1 - d0, b - a)
						_pb(Vector3(face.x, (d0 + d1) * 0.5, face.z) + n * 0.05, ds, m_wood)
					if s.x <= lv + 2.3 and s.y >= lv + 2.5:
						var rs := Vector3(b - a, 0.18, 0.16) if along_x else Vector3(0.16, 0.18, b - a)
						_pb(Vector3(face.x, lv + 2.4, face.z) + n * 0.06, rs, m_gold)
					if s.x <= lv + 7.8 and s.y >= lv + 8.1:
						var ps := Vector3(b - a, 0.14, 0.1) if along_x else Vector3(0.1, 0.14, b - a)
						_pb(Vector3(face.x, lv + 8.0, face.z) + n * 0.04, ps, m_gold)
			_seg_mesh(wall)


## A lit arched window on a wall face at p (its centre), facing n.
func _win(p: Vector3, n: Vector3, w := 3.2, h := 6.4, mat: Material = null) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	var b := Basis.looking_at(-n, Vector3.UP)
	_part(q, mat if mat else m_win, Transform3D(b, p + n * 0.05))
	_pb(p + n * 0.18 + Vector3.UP * (-h * 0.5 - 0.2), Vector3(w + 0.8, 0.3, 0.4) if absf(n.z) > 0.5 else Vector3(0.4, 0.3, w + 0.8), m_stone)
	_pb(p + n * 0.12 + Vector3.UP * (h * 0.5 + 0.35), Vector3(w + 0.6, 0.5, 0.25) if absf(n.z) > 0.5 else Vector3(0.25, 0.5, w + 0.6), m_black)


## A lip you can grind round (Y): a ring. No outward direction.
func _ring_lip(nm: String, lip_id: String, display: String, c: Vector3, r: float, n: int, parent: Node) -> Path3D:
	var path := Path3D.new()
	path.name = nm
	path.set_script(load("res://scripts/stunt/stunt_rail.gd"))
	var cv := Curve3D.new()
	for i in n + 1:
		var a := TAU * float(i) / float(n)
		cv.add_point(c + Vector3(cos(a) * r, 0, sin(a) * r))
	cv.bake_interval = 0.25
	path.curve = cv
	path.set("rail_id", lip_id)
	path.set("display", display)
	path.set("kind", "lip")
	path.set("outward", Vector3.ZERO)
	_own(path, parent)
	return path


func _circle_pts(c: Vector3, r: float, n: int) -> Array:
	var out: Array = []
	for i in n + 1:
		var a := TAU * float(i) / float(n)
		out.append(c + Vector3(cos(a) * r, 0, sin(a) * r))
	return out


## A pie / ring slice between radii r0..r1 and angles a0..a1, y0..y1.
## `col_top` (if not NAN): its collision's top there instead of y1 (a path
## that looks proud of the lawn but drives flush with it).
func _sector(nm: String, c: Vector3, r0: float, r1: float, a0: float, a1: float, y0: float, y1: float, mat: Material, parent: Node, surface := "concrete", col_top := NAN) -> void:
	var pts := PackedVector3Array()
	for a: float in [a0, a1]:
		var d := Vector3(cos(a), 0, sin(a))
		for y: float in [y0, y1]:
			pts.append(d * r1 + Vector3.UP * y)
			if r0 > 0.01:
				pts.append(d * r0 + Vector3.UP * y)
	if r0 <= 0.01:
		pts.append(Vector3.UP * y0)
		pts.append(Vector3.UP * y1)
	var sb := _hull_body(nm, pts, Transform3D(Basis.IDENTITY, c), mat, parent, surface)
	if not is_nan(col_top):
		var cp := PackedVector3Array()
		for q in pts:
			cp.append(Vector3(q.x, minf(q.y, col_top), q.z))
		((sb.get_child(0) as CollisionShape3D).shape as ConvexPolygonShape3D).points = cp


## A low solid balustrade along a..b (both at its foot), h tall: turned
## balusters and a cap, one convex body (so it may slope).
func _balustrade(nm: String, a: Vector3, b: Vector3, h: float, parent: Node, mat: Material = null, solid := true) -> void:
	var d := b - a
	var flat := Vector3(d.x, 0, d.z)
	if flat.length() < 0.3:
		return
	var f := flat.normalized()
	var s := Vector3(-f.z, 0, f.x) * 0.16
	if solid:
		var mid := (a + b) * 0.5
		var up := Vector3.UP * h
		var pts := PackedVector3Array([a - s - mid, a + s - mid, b - s - mid, b + s - mid, a - s + up - mid, a + s + up - mid, b - s + up - mid, b + s + up - mid])
		var sb := StaticBody3D.new()
		sb.name = nm
		sb.position = mid
		var cs := CollisionShape3D.new()
		var shape := ConvexPolygonShape3D.new()
		shape.points = pts
		cs.shape = shape
		sb.add_child(cs)
		_own(sb, parent)
	var m := mat if mat else m_cream
	var n := maxi(1, int(d.length() / 0.9))
	for i in n + 1:
		var p := a.lerp(b, float(i) / float(n))
		_part(_cyl(0.11, h - 0.15, 0.08, 6), m, Transform3D(Basis.IDENTITY, p + Vector3.UP * (h - 0.15) * 0.5))
	var ln := d.length()
	var bb := Basis(Quaternion(Vector3.FORWARD, d.normalized()))
	_pb((a + b) * 0.5 + Vector3.UP * (h - 0.06), Vector3(0.42, 0.14, ln), m, bb)
	_pb((a + b) * 0.5 + Vector3.UP * 0.1, Vector3(0.3, 0.12, ln), m, bb)


## A turned column (porch posts, hall columns): solid.
func _column(nm: String, p: Vector3, h: float, r: float, mat: Material, parent: Node) -> void:
	_solid_cyl(nm, r, h, p + Vector3.UP * h * 0.5, mat, parent)
	_part(_cyl(r * 1.5, 0.5, r * 1.3, 12), mat, Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.25))
	_part(_cyl(r * 1.25, 0.6, r * 1.7, 12), mat, Transform3D(Basis.IDENTITY, p + Vector3.UP * (h - 0.3)))
	_part(_cyl(r * 1.15, 0.25, -1.0, 12), m_gold, Transform3D(Basis.IDENTITY, p + Vector3.UP * (h * 0.33)))


func _tree(p: Vector3, h: float, parent: Node = null) -> void:
	_tree_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * h), p))
	if parent:
		_solid_cyl("Trunk", 0.05 * h + 0.3, 5.0, p + Vector3(0, 2.5, 0), _mat(Color(0.32, 0.22, 0.14)), parent)


func _lamp_post(p: Vector3, parent: Node, lit := false) -> void:
	_solid_cyl("LampPost", 0.22, 7.0, p + Vector3(0, 3.5, 0), m_iron, parent)
	_part(_cyl(0.5, 0.6, 0.35, 8), m_iron, Transform3D(Basis.IDENTITY, p + Vector3(0, 0.3, 0)))
	_part(_cyl(0.55, 1.4, 0.4, 6), m_lamp, Transform3D(Basis.IDENTITY, p + Vector3(0, 7.6, 0)))
	_part(_cyl(0.15, 0.5, 0.75, 6), m_iron, Transform3D(Basis.IDENTITY, p + Vector3(0, 8.5, 0)))
	if lit:
		_light("LampLight", p + Vector3(0, 7.2, 0), Color(1.0, 0.76, 0.46), 1.6, 26.0, parent)


## A hedge (soft-looking but solid) a..b, its rigid edging rail along one
## side (`edge_side` +1 / -1 to the left of a->b, 0 = none).
func _hedge(nm: String, a: Vector3, b: Vector3, h: float, w: float, parent: Node, edge_side := 0.0, rail_id := "") -> void:
	var d := b - a
	var f := d.normalized()
	var bs := Basis.looking_at(f, Vector3.UP)
	_solid_box(nm, Vector3(w, h, d.length()), Transform3D(bs, (a + b) * 0.5 + Vector3.UP * h * 0.5), m_hedge, parent, "grass")
	if edge_side != 0.0:
		var side := Vector3(-f.z, 0, f.x) * edge_side
		var o := side * (w * 0.5 + 0.35)
		_solid_box(nm + "Curb", Vector3(0.6, 0.45, d.length()), Transform3D(bs, (a + b) * 0.5 + o + Vector3.UP * 0.225), m_stone, parent)
		var ra := a + o + Vector3.UP * 0.62
		var rb := b + o + Vector3.UP * 0.62
		_stunt_rail(nm + "Edging", rail_id, "HEDGE EDGING", [ra + f * 0.3, rb - f * 0.3], parent, INF, false, m_iron, 0.1)


## A bench (solid seat and back), its back rail a grind rail.
func _bench(nm: String, c: Vector3, yaw: float, parent: Node, rail_id := "") -> void:
	var b := Basis(Vector3.UP, yaw)
	# Solid (seat to the ground, the back), drawn as a park bench: green
	# slats on black iron ends, a dark shadow box under the seat.
	var sb := _solid_box(nm, Vector3(8.0, 1.0, 1.8), Transform3D(b, c + Vector3(0, 0.5, 0)), m_dark, parent, "wood")
	(sb.get_node("Mesh") as MeshInstance3D).transform = Transform3D(Basis.from_scale(Vector3(0.96, 0.7, 0.8)), Vector3(0, -0.12, 0))
	var sb2 := _solid_box(nm + "Back", Vector3(8.0, 1.2, 0.3), Transform3D(b, c + b * Vector3(0, 1.6, 0.8)), m_dark, parent, "wood")
	(sb2.get_node("Mesh") as MeshInstance3D).visible = false
	var slat := _mat(Color(0.16, 0.36, 0.22), 0.6)
	for k in 4:
		_pb(c + b * Vector3(0, 0.95, -0.66 + float(k) * 0.44), Vector3(8.0, 0.1, 0.34), slat, b)
	for k in 3:
		_pb(c + b * Vector3(0, 1.3 + float(k) * 0.42, 0.82), Vector3(8.0, 0.3, 0.1), slat, b)
	for k: float in [-3.6, 0.0, 3.6]:
		_pb(c + b * Vector3(k, 0.5, 0.0), Vector3(0.3, 1.0, 1.8), m_iron, b)
		_pb(c + b * Vector3(k, 1.6, 0.85), Vector3(0.25, 1.4, 0.2), m_iron, b)
	if rail_id != "":
		_stunt_rail(nm + "Rail", rail_id, "BENCH RAIL", [c + b * Vector3(-3.8, 2.3, 0.8), c + b * Vector3(3.8, 2.3, 0.8)], parent, INF, false, m_iron, 0.1)


## A row of books standing on a shelf from a to b (top of the shelf),
## facing n, up to h tall.
func _books(a: Vector3, b: Vector3, n: Vector3, h: float, deep := 1.0) -> void:
	var d := b - a
	var ln := d.length()
	var f := d / ln
	var bs := Basis(f, Vector3.UP, f.cross(Vector3.UP))
	if bs.z.dot(n) < 0.0:
		bs = Basis(-f, Vector3.UP, -f.cross(Vector3.UP))
	var t := 0.0
	while t < ln - 0.3:
		var w := rng.randf_range(0.28, 0.6)
		var hh := h * rng.randf_range(0.7, 1.0)
		var p := a + f * (t + w * 0.5) + Vector3.UP * hh * 0.5 + n * (deep * 0.5)
		_pb(p, Vector3(w * 0.92, hh, deep), m_books[rng.randi() % m_books.size()], bs)
		if rng.randf() < 0.3:
			_pb(p + n * (deep * 0.5 + 0.01) + Vector3.UP * hh * 0.25, Vector3(w * 0.8, 0.08, 0.02), m_gold, bs)
		t += w
		if rng.randf() < 0.05:
			t += 0.8


## A bookcase against a wall: its face line a..b at the floor (y of a),
## facing n, shelves every 1.6 m up to `top`.
func _bookcase(a: Vector3, b: Vector3, n: Vector3, top: float, deep := 1.2) -> void:
	var d := b - a
	var ln := d.length()
	var f := d / ln
	var bs := Basis(f, Vector3.UP, f.cross(Vector3.UP))
	var mid := (a + b) * 0.5
	var y := a.y
	_pb(mid + Vector3.UP * (top - y) * 0.5 - n * (deep * 0.5), Vector3(ln, top - y, deep) if absf(f.x) > 0.5 else Vector3(deep, top - y, ln), m_wood)
	var sy := y + 0.3
	while sy < top - 1.2:
		_pb(mid + Vector3(0, sy, 0) - Vector3(0, mid.y, 0) + n * 0.02, Vector3(ln, 0.12, 0.3) if absf(f.x) > 0.5 else Vector3(0.3, 0.12, ln), m_wood_lt)
		_books(a + Vector3(0, sy - a.y + 0.06, 0) - n * 0.05, b + Vector3(0, sy - a.y + 0.06, 0) - n * 0.05, n, 1.4, 0.4)
		sy += 1.6
	var k := 0.0
	while k <= ln:
		_pb(a + f * k + Vector3.UP * (top - y) * 0.5 + n * 0.05, Vector3(0.25, top - y, 0.25), m_wood, bs)
		k += 4.0


# ================================================================ ground
func _ground(g0: Node) -> void:
	var g := _group("Ground", g0)
	# Oct 11 notes ("the car flipping going from grass to the road / brick
	# path"): every path, drive and lot used to stand 2-4 cm proud of the
	# lawn, solid, and that little lip tipped a drifting car and threw it
	# 4-6 m/s into the air. Now the ground is flush everywhere for the car:
	# the lawn's collision has the paths cut out of it and the paths' own
	# collision tops are at 0; only their looks stand proud as before (so
	# nothing z-fights).
	var paths: Array = [
		["FrontWalk", Rect2(X0, -5, -76.0 - X0, 10), 0.03, m_paving, "concrete"],
		["CrossWalkN", Rect2(FC.x - 4.0, -88, 8, 88 - 54.0), 0.025, m_paving, "concrete"],
		["CrossWalkM", Rect2(FC.x - 4.0, -14.0, 8, 28), 0.02, m_paving, "concrete"],
		["CrossWalkS", Rect2(FC.x - 4.0, 56, 8, 104 - 56.0), 0.025, m_paving, "concrete"],
		["ServiceDrive", Rect2(-40, -68, 112, 12), 0.03, m_gravel, "gravel"],
		["CarriageYard", Rect2(50, -86, 22, 92), 0.035, m_gravel, "gravel"],
		["Parking", Rect2(-44, -123, 184, 37), 0.03, m_asphalt, "asphalt"],
		["ParkingLink", Rect2(-64, -100, 20, 14), 0.025, m_asphalt, "asphalt"],
		["GardenWalk", Rect2(-6, 18, 146, 7), 0.03, m_gravel, "gravel"],
		["GardenWalkN", Rect2(40, 25, 7, 75), 0.025, m_gravel, "gravel"],
		["SouthWalk", Rect2(-150, 100, 290, 7), 0.035, m_gravel, "gravel"],
		["ServantsYard", Rect2(-40, 40, 26, 30), 0.03, m_gravel, "gravel"],
		["EastYard", Rect2(10, 20, 14, 18), 0.04, m_gravel, "gravel"]]
	# The grounds: one lawn to look at, its collision in strips round the
	# paths; the lawn beyond the fence (looks only: a car that gets over
	# the fence falls out and is put back).
	_own(_mi("GroundsMesh", _box(Vector3(X1 - X0, 2.0, Z1 - Z0)), m_lawn, Transform3D(Basis.IDENTITY, Vector3((X0 + X1) * 0.5, -1.0, (Z0 + Z1) * 0.5))), g)
	var holes: Array = []
	for e: Array in paths:
		holes.append(e[1])
	var k := 0
	for r: Rect2 in _rects_minus(Rect2(X0, Z0, X1 - X0, Z1 - Z0), holes):
		var sb := StaticBody3D.new()
		sb.name = "Grounds%d" % k
		sb.position = Vector3(r.get_center().x, -1.0, r.get_center().y)
		sb.set_meta("surface", "grass")
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(r.size.x, 2.0, r.size.y)
		cs.shape = bs
		sb.add_child(cs)
		_own(sb, g)
		k += 1
	var outer := _mi("OuterLawn", _box(Vector3(5000, 0.1, 5000)), m_lawn2, Transform3D(Basis.IDENTITY, Vector3(0, -0.12, 0)))
	_own(outer, g)
	# Brick paths across the front lawn (the drive from the gates to the
	# porch steps, the cross walk), rings round the fountain and the
	# statue; the service drive along the north of the house to the
	# carriage yard, the carriage yard, the parking lot; garden walks
	# (gravel) along the south of the conservatory and the carriage house,
	# round the turret, along the south fence.
	for e: Array in paths:
		var sb2 := _floor(str(e[0]), e[1], 0.0, e[3], g, str(e[4]), 0.5)
		(sb2.get_node("Mesh") as Node3D).position.y += float(e[2])
	for c: Vector3 in [FC, SC]:
		for i in 32:
			var a0 := TAU * float(i) / 32.0
			var a1 := TAU * float(i + 1) / 32.0
			_sector("RingWalk", c, 16.0, 21.0, a0, a1, -0.4, 0.035 + 0.005 * float(i % 2), m_paving, g, "concrete", 0.0)


## The rectangles left of `outer` once the `holes` are taken out (cut on
## every hole edge, the kept cells merged into strips along x).
func _rects_minus(outer: Rect2, holes: Array) -> Array:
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
	var out: Array = []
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
				out.append(Rect2(xs[start], zs[j], xs[i] - xs[start], zs[j + 1] - zs[j]))
				start = -1
	return out


# ================================================================ the fence
func _boundary(g0: Node) -> void:
	var g := _group("Terrain", g0)
	# A black iron fence on brick piers all round; a belt of tall trees
	# behind it (and a wall you can't fly over, as tall as the trees).
	var runs := [[Vector3(X0, 0, Z0), Vector3(X1, 0, Z0)], [Vector3(X1, 0, Z0), Vector3(X1, 0, Z1)],
		[Vector3(X1, 0, Z1), Vector3(X0, 0, Z1)], [Vector3(X0, 0, Z1), Vector3(X0, 0, Z0)]]
	var i := 0
	for r: Array in runs:
		var a: Vector3 = r[0]
		var b: Vector3 = r[1]
		var d := b - a
		var ln := d.length()
		var f := d / ln
		var bs := Basis.looking_at(f, Vector3.UP)
		var sb := _solid_box("Fence%d" % i, Vector3(0.3, 4.0, ln), Transform3D(bs, (a + b) * 0.5 + Vector3.UP * 2.0), m_iron, g)
		(sb.get_node("Mesh") as MeshInstance3D).visible = false
		_collider("FenceHigh%d" % i, (a + b) * 0.5 + Vector3.UP * 24.0 - Vector3.UP.cross(f) * 1.5, Vector3(3.0, 40.0, ln + 6.0), g, bs)
		var k := 0.0
		while k <= ln:
			var p := a + f * k
			_pb(p + Vector3.UP * 2.3, Vector3(1.3, 4.6, 1.3), m_brick_dark if int(k) % 2 == 0 else m_brick_dark)
			_pb(p + Vector3.UP * 4.7, Vector3(1.6, 0.3, 1.6), m_stone)
			var j := 0.3
			while j < 12.0 - 0.3 and k + j < ln:
				var q := p + f * j
				_pb(q + Vector3.UP * 1.9, Vector3(0.09, 3.8, 0.09), m_iron)
				_part(_cyl(0.02, 0.35, 0.12, 4), m_gold, Transform3D(Basis.IDENTITY, q + Vector3.UP * 3.95))
				j += 0.45
			_pb(p + f * 6.0 + Vector3.UP * 3.3, Vector3(0.1, 0.14, 12.0) if absf(f.z) > 0.5 else Vector3(12.0, 0.14, 0.1), m_iron)
			_pb(p + f * 6.0 + Vector3.UP * 0.5, Vector3(0.1, 0.14, 12.0) if absf(f.z) > 0.5 else Vector3(12.0, 0.14, 0.1), m_iron)
			k += 12.0
		i += 1
	# The gates at the head of the front walk (closed: you start inside).
	for s: float in [-1.0, 1.0]:
		_bx("GatePier", X0 - 1.0, X0 + 2.0, 0, 7.0, s * 7.5 - 1.5, s * 7.5 + 1.5, m_brick_dark, g)
		_pb(Vector3(X0 + 0.5, 7.3, s * 7.5), Vector3(3.6, 0.6, 3.6), m_stone)
		_part(_sphere(1.0, 10), m_stone, Transform3D(Basis.IDENTITY, Vector3(X0 + 0.5, 8.4, s * 7.5)))
	# Tree belt outside the fence, far trees, the neighbours' houses.
	for k in 150:
		var side := k % 4
		var t := rng.randf()
		var off := rng.randf_range(6.0, 26.0)
		var p := Vector3.ZERO
		match side:
			0: p = Vector3(lerpf(X0, X1, t), 0, Z0 - off)
			1: p = Vector3(X1 + off, 0, lerpf(Z0, Z1, t))
			2: p = Vector3(lerpf(X0, X1, t), 0, Z1 + off)
			_: p = Vector3(X0 - off, 0, lerpf(Z0, Z1, t))
		if side == 0 and p.x > -80.0 and p.x < 70.0 and off < 22.0:
			continue    # (the Museum Center stands there)
		_far_tree_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(18.0, 30.0)), p))
	for k in 160:
		var a := rng.randf() * TAU
		var r := rng.randf_range(230.0, 700.0)
		_far_tree_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(16.0, 28.0)), Vector3(cos(a) * r, 0, sin(a) * r)))
	# Nook Farm's other houses: Victorian neighbours behind the trees.
	var cols := [Color(0.72, 0.62, 0.48), Color(0.62, 0.32, 0.22), Color(0.82, 0.78, 0.66), Color(0.5, 0.42, 0.36)]
	var spots := [Vector3(-230, 0, 120), Vector3(-200, 0, -200), Vector3(60, 0, 200), Vector3(210, 0, 60), Vector3(220, 0, -150), Vector3(-90, 0, 210)]
	for j in spots.size():
		var p: Vector3 = spots[j]
		var col: Color = cols[j % cols.size()]
		var hb := Basis(Vector3.UP, 0.3 * float(j))
		var hxf := Transform3D(hb, p)
		_part(_unit_box, _mat(col, 0.8), Transform3D(hb * Basis.from_scale(Vector3(40, 22, 28)), p + Vector3.UP * 11.0))
		var roof := PackedVector3Array([Vector3(-21, 22, -15), Vector3(21, 22, -15), Vector3(-21, 22, 15), Vector3(21, 22, 15), Vector3(-21, 36, 0), Vector3(21, 36, 0)])
		_own(_mi("NeighbourRoof", _hull_mesh(roof), m_slate, hxf), g)
		_part(_unit_box, m_cream, Transform3D(hb * Basis.from_scale(Vector3(40.6, 0.8, 28.6)), p + Vector3.UP * 22.2))
		for k in 5:
			for row: float in [6.0, 15.0]:
				var wp := p + hb * Vector3(-16.0 + float(k) * 8.0, row, 14.05)
				_part(_unit_box, m_lamp if (k + j) % 3 != 0 else m_dark, Transform3D(hb * Basis.from_scale(Vector3(2.4, 4.0, 0.1)), wp))
				_part(_unit_box, m_lamp if (k + j) % 2 != 0 else m_dark, Transform3D(hb * Basis.from_scale(Vector3(2.4, 4.0, 0.1)), p + hb * Vector3(-16.0 + float(k) * 8.0, row, -14.05)))
	# The first stars, high in the darker eastern sky.
	var star := _mat(Color(1.0, 0.97, 0.9), 1.0, 0.0, 3.0)
	star.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	star.disable_fog = true
	for k in 90:
		var az := deg_to_rad(rng.randf_range(-20.0, 200.0))
		var el := deg_to_rad(rng.randf_range(28.0, 82.0))
		var d := Vector3(sin(az) * cos(el), sin(el), -cos(az) * cos(el))
		_part(_sphere(rng.randf_range(1.2, 2.6), 4), star, Transform3D(Basis.IDENTITY, d * 950.0))
	_museum_center(g)


## The Museum Center behind the parking: a long low modern building (its
## south front is the boundary there), lit lobby, a sign.
func _museum_center(g: Node) -> void:
	var z0 := Z0 - 34.0
	var z1 := Z0 - 3.0
	_bx("MuseumCenter", -80, 66, 0, 14, z0, z1, m_brick, g)
	_bx("MuseumRoof", -82, 68, 14, 15.2, z0 - 1.0, z1 + 1.6, m_stone, g)
	# The glass lobby (lit) in the middle, a canopy over its doors.
	_pb(Vector3(-7, 6.0, z1 + 0.06), Vector3(40, 11.0, 0.1), _mat(Color(1.0, 0.82, 0.55), 0.2, 0.0, 1.6))
	var x := -26.0
	while x <= 12.0:
		_pb(Vector3(x, 6.0, z1 + 0.14), Vector3(0.3, 11.0, 0.12), m_iron)
		x += 4.0
	_pb(Vector3(-7, 11.6, z1 + 0.16), Vector3(40.4, 0.4, 0.12), m_iron)
	for k in 8:
		_win(Vector3(-70.0 + float(k) * 6.0 + (48.0 if k >= 4 else 0.0) + (12.0 if k >= 4 else 0.0) - 2.0, 7.0, z1), Vector3(0, 0, 1), 3.0, 6.0)
	_label("MUSEUM CENTER", Vector3(-7, 13.0, z1 + 0.3), Vector3(0, 0, 1), 220, Color(0.98, 0.9, 0.7), g)


# ================================================================ the front lawn
func _lawn(g0: Node) -> void:
	var g := _group("Lawn", g0)
	# Angled planters: brick-sided launches toward the fountain rim.
	for th: float in [20.0, 160.0, 250.0, 300.0]:
		var a := deg_to_rad(th)
		var d := -Vector3(cos(a), 0, sin(a))         # toward the fountain
		var lip := FC - d * 23.0
		var L := 8.0
		var T := 4.0
		var at := lip - d * (L + T)
		var yaw := _yaw_to(d)
		_kicker("Planter%d" % int(th), at, yaw, L, 8.0, 2.0, m_brick, g, T, "concrete")
		var side := Vector3.UP.cross(d).normalized()
		for s: float in [-1.0, 1.0]:
			var bc := at + d * (L + T) * 0.5 + side * s * 4.8
			_solid_box("PlanterBed", Vector3(1.4, 0.8, L + T - 1.0), Transform3D(Basis(Vector3.UP, yaw), bc + Vector3(0, 0.4, 0)), m_brick_dark, g)
			for k in 6:
				var fp := bc + d * ((float(k) / 5.0 - 0.5) * (L + T - 2.0)) + Vector3(0, 0.95, 0)
				_part(_sphere(1.0, 6), _mat(Color(0.9, 0.3, 0.35) if k % 2 == 0 else Color(0.98, 0.85, 0.4), 0.8), Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.35, 0.5)), fp))
				_pb(fp + Vector3(0, -0.25, 0), Vector3(1.2, 0.3, 1.5), m_hedge, Basis(Vector3.UP, yaw))
	# Benches round the fountain ring (their back rails grind) and along
	# the front walk.
	for th: float in [70.0, 110.0, 200.0, 340.0]:
		var a := deg_to_rad(th)
		var p := FC + Vector3(cos(a), 0, sin(a)) * 23.5
		_bench("RingBench%d" % int(th), p, a + PI * 0.5 + PI, g, "ring_bench_%d" % int(th))
	for x: float in [-136.0, -96.0]:
		for s: float in [-1.0, 1.0]:
			_bench("WalkBench", Vector3(x, 0, s * 9.0), 0.0 if s < 0.0 else PI, g)
	# Hedges along the front walk with rigid edging on the walk side
	# (gaps for the cross walk and the gates).
	for s: float in [-1.0, 1.0]:
		_hedge("WalkHedgeW", Vector3(-146, 0, s * 12.5), Vector3(-120, 0, s * 12.5), 1.6, 1.8, g, -s, "walk_hedge_w%d" % int(s))
		_hedge("WalkHedgeE", Vector3(-88, 0, s * 12.5), Vector3(-78, 0, s * 12.5), 1.6, 1.8, g)
	# The lawn's edge hedges (north and south), clipped balls along them.
	for z: float in [-84.0, 84.0]:
		_hedge("BorderHedge", Vector3(-146, 0, z), Vector3(-124, 0, z), 2.0, 2.4, g)
		_hedge("BorderHedge2", Vector3(-84, 0, z), Vector3(-68, 0, z), 2.0, 2.4, g)
	# Lamp posts (lit) along the walk; big old trees round the lawn.
	for p: Vector3 in [Vector3(-128, 0, 8), Vector3(-84, 0, -8), Vector3(-128, 0, -8), Vector3(-84, 0, 8)]:
		_lamp_post(p, g, p.x < -100.0 and p.z > 0.0 or p.x > -100.0 and p.z < 0.0)
	for p: Vector3 in [Vector3(-140, 0, -60), Vector3(-138, 0, 50), Vector3(-72, 0, -76), Vector3(-74, 0, 74), Vector3(-140, 0, -104),
			Vector3(-130, 0, 96), Vector3(-82, 0, -110), Vector3(-72, 0, 98), Vector3(-140, 0, 22), Vector3(-140, 0, -24)]:
		_tree(p, rng.randf_range(16.0, 22.0), g)
	for i in 30:
		var p := Vector3(rng.randf_range(-146, -68), 0, rng.randf_range(-118, 108))
		if absf(p.z) < 16.0 or p.distance_to(FC) < 30.0 or p.distance_to(SC) < 30.0 or absf(p.x - FC.x) < 8.0:
			continue
		_bush_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(2.5, 4.0)), p))
	# Flower beds along the porch's skirt, clipped cones by the steps, urns
	# along the walk, the estate's sign.
	for s: float in [-1.0, 1.0]:
		_bx("PorchBed", PX - 1.8, PX - 0.2, 0, 0.6, minf(s * 10.0, s * 38.0), maxf(s * 10.0, s * 38.0), m_brick_dark, g)
		for k in 16:
			var fz := s * (11.0 + float(k) * 1.7)
			_part(_sphere(1.0, 6), _mat([Color(0.95, 0.3, 0.4), Color(0.98, 0.85, 0.4), Color(0.85, 0.5, 0.95)][k % 3], 0.8), Transform3D(Basis.from_scale(Vector3.ONE * 0.5), Vector3(PX - 1.0, 0.95, fz)))
			_pb(Vector3(PX - 1.0, 0.75, fz), Vector3(1.4, 0.35, 1.6), m_hedge)
		_solid_cyl("Topiary", 1.6, 1.2, Vector3(PX - 15.0, 0.6, s * 10.5), m_terracotta, g)
		_part(_cyl(1.5, 4.6, 0.1, 12), m_hedge, Transform3D(Basis.IDENTITY, Vector3(PX - 15.0, 3.5, s * 10.5)))
		for x: float in [-140.0, -112.0]:
			_solid_cyl("Urn", 0.9, 1.6, Vector3(x, 0.8, s * 6.6), m_stone, g, 1.3)
			_part(_sphere(1.2, 8), m_hedge, Transform3D(Basis.IDENTITY, Vector3(x, 2.1, s * 6.6)))
	# The estate's sign (Oct 31, Rauel: the park's logo instead of plain
	# text): a taller board on longer posts, the logo picture on its face.
	var sp := Vector3(-127, 0, -16.5)
	for k: float in [-4.5, 4.5]:
		_solid_cyl("SignPost", 0.3, 7.0, sp + Vector3(k, 3.5, 0), m_wood, g)
	_pb(sp + Vector3(0, 4.4, 0), Vector3(10.6, 5.6, 0.4), m_black)
	_pb(sp + Vector3(0, 4.4, 0.1), Vector3(10.0, 5.2, 0.4), _mat(Color(0.12, 0.28, 0.2), 0.6))
	var logo := Sprite3D.new()
	logo.name = "EstateLogo"
	logo.texture = load("res://assets/ui/basher/logos/twain.png")
	logo.pixel_size = 9.0 / 900.0
	logo.shaded = false
	logo.double_sided = false
	logo.alpha_cut = SpriteBase3D.ALPHA_CUT_DISABLED
	logo.position = sp + Vector3(0, 4.4, 0.33)
	_own(logo, g)
	_recovery("RecoverLawn", Vector3(-124, 0, 0), -PI * 0.5, g)


# ---------------------------------------------------------------- the dry fountain
func _fountain(g0: Node) -> void:
	var g := _group("Fountain", g0)
	var n := 32
	var up := Vector3.UP
	for i in n:
		var a0 := TAU * float(i) / float(n)
		var a1 := TAU * float(i + 1) / float(n)
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		_hull_body("Rim%d" % i, PackedVector3Array([d0 * 13.5, d1 * 13.5, d0 * 10.0 + up * 2.0, d1 * 10.0 + up * 2.0, d0 * 9.2 + up * 2.0, d1 * 9.2 + up * 2.0, d0 * 9.2, d1 * 9.2]), Transform3D(Basis.IDENTITY, FC), m_stone, g, "concrete")
		_hull_body("Bowl%d" % i, PackedVector3Array([d0 * 9.2 + up * 2.0, d1 * 9.2 + up * 2.0, d0 * 9.2, d1 * 9.2, d0 * 5.5, d1 * 5.5]), Transform3D(Basis.IDENTITY, FC), m_basin, g, "tile")
	_own(_mi("BasinFloor", _cyl(5.6, 0.04, -1.0, 32), m_basin, Transform3D(Basis.IDENTITY, FC + Vector3(0, 0.02, 0))), g)
	_ring_lip("FountainLip", "fountain", "FOUNTAIN RIM", FC + Vector3(0, RIM_Y, 0), RIM_R, 40, g)
	_tube("RimCoping", _circle_pts(FC + Vector3(0, RIM_Y, 0), RIM_R, 40), 0.12, m_bronze, g)
	# The dry centre: a column, two dishes, a bronze crane.
	_solid_cyl("Column", 1.3, 4.0, FC + Vector3(0, 2.0, 0), m_stone, g)
	_solid_cyl("Dish", 3.0, 0.6, FC + Vector3(0, 4.2, 0), m_stone, g, 3.3)
	_solid_cyl("Column2", 0.7, 2.4, FC + Vector3(0, 5.6, 0), m_stone, g)
	_solid_cyl("Dish2", 1.6, 0.4, FC + Vector3(0, 6.9, 0), m_stone, g, 1.8)
	_part(_sphere(0.9, 12), m_bronze, Transform3D(Basis.from_scale(Vector3(0.8, 1.2, 0.8)), FC + Vector3(0, 8.0, 0)))
	_part(_cyl(0.18, 2.0, 0.1, 8), m_bronze, Transform3D(Basis(Vector3.BACK, 0.4), FC + Vector3(0.4, 9.4, 0)))
	for i in 20:
		var a := rng.randf() * TAU
		var r := rng.randf_range(1.8, 5.2)
		_pb(FC + Vector3(cos(a) * r, 0.05, sin(a) * r), Vector3(0.5, 0.02, 0.35), m_ochre if i % 3 else m_verm, Basis(Vector3.UP, rng.randf() * TAU))


# ---------------------------------------------------------------- the statue
## Twain on a granite pedestal: a recess runs right through the pedestal
## (E inside it); a narrow ramp up the back onto it.
func _statue(g0: Node) -> void:
	var g := _group("Statue", g0)
	var c := SC
	var ph := 6.0
	# The pedestal (x -6..6, z -6..6 round SC), the recess through it along
	# x (z -3..3, 0..3.6).
	_bx("PedestalN", c.x - 6, c.x + 6, 0, ph, c.z - 6, c.z - 3, m_stone, g)
	_bx("PedestalS", c.x - 6, c.x + 6, 0, ph, c.z + 3, c.z + 6, m_stone, g)
	_bx("PedestalTop", c.x - 6, c.x + 6, 3.6, ph, c.z - 3, c.z + 3, m_stone, g)
	_pb(c + Vector3(0, ph + 0.15, 0), Vector3(12.8, 0.3, 12.8), m_stone)
	for s: float in [-1.0, 1.0]:
		_pb(c + Vector3(s * 6.05, 3.7, 0), Vector3(0.12, 0.3, 6.4), m_bronze)
		_label("SAM L. CLEMENS", c + Vector3(0, 4.6, s * 6.06), Vector3(0, 0, s), 90, Color(0.86, 0.7, 0.4), g)
	_own(_mi("RecessLight", _box(Vector3(0.3, 0.3, 5.0)), m_lamp, Transform3D(Basis.IDENTITY, c + Vector3(0, 3.4, 0))), g)
	# The narrow ramp up the back (east side) onto the pedestal.
	_kicker("PedestalRamp", c + Vector3(0, 0, -20), PI, 14.0, 3.6, ph, m_stone, g, 0.0, "concrete")
	# The figure, painted like a storybook statue, facing west down the
	# walk: the famous white suit, the shock of white hair and the bushy
	# moustache, a black string tie, a pipe in his right hand and a book
	# under his left arm.
	var suit := _mat(Color(0.93, 0.91, 0.84), 0.6)
	var suit_d := _mat(Color(0.82, 0.8, 0.72), 0.6)
	var skin := _mat(Color(0.93, 0.74, 0.6), 0.7)
	var hair := _mat(Color(0.97, 0.97, 0.95), 0.9)
	var y0 := ph + 0.3
	var fx := c.x
	_collider("StatueBody", c + Vector3(0, y0 + 6.0, 0), Vector3(3.6, 12.0, 5.0), g)
	_part(_cyl(2.2, 0.5, -1.0, 20), m_stone, Transform3D(Basis.IDENTITY, c + Vector3(0, ph + 0.25, 0)))
	for k: float in [-1.0, 1.0]:
		# Trouser legs, shoes.
		_part(_cyl(0.62, 4.8, 0.7, 12), suit, Transform3D(Basis.IDENTITY, Vector3(fx, y0 + 2.4, c.z + k * 0.95)))
		_part(_box(Vector3(2.0, 0.55, 1.0)), m_black, Transform3D(Basis.IDENTITY, Vector3(fx - 0.45, y0 + 0.28, c.z + k * 0.95)))
	# The coat: flared skirts, the body, lapels, waistcoat, shoulders.
	_part(_cyl(1.65, 2.6, 2.05, 18), suit, Transform3D(Basis.from_scale(Vector3(0.85, 1.0, 1.0)), Vector3(fx, y0 + 5.6, c.z)))
	_part(_cyl(1.95, 3.6, 1.6, 18), suit, Transform3D(Basis.from_scale(Vector3(0.8, 1.0, 1.0)), Vector3(fx, y0 + 8.6, c.z)))
	_part(_box(Vector3(0.2, 3.0, 1.3)), suit_d, Transform3D(Basis.IDENTITY, Vector3(fx - 1.32, y0 + 8.4, c.z)))
	for k: float in [-1.0, 1.0]:
		_part(_box(Vector3(0.2, 2.6, 0.5)), suit_d, Transform3D(Basis(Vector3.RIGHT, k * 0.3), Vector3(fx - 1.36, y0 + 8.9, c.z + k * 0.45)))
		_part(_sphere(0.95, 12), suit, Transform3D(Basis.IDENTITY, Vector3(fx, y0 + 10.2, c.z + k * 1.75)))
	for k in 3:
		_part(_sphere(0.1, 6), m_gold, Transform3D(Basis.IDENTITY, Vector3(fx - 1.45, y0 + 7.4 + float(k) * 0.7, c.z)))
	# Collar, string tie, neck, head, the white hair and moustache.
	_part(_cyl(0.75, 0.5, 0.65, 12), m_cream, Transform3D(Basis.IDENTITY, Vector3(fx, y0 + 10.75, c.z)))
	_part(_box(Vector3(0.12, 1.0, 0.12)), m_black, Transform3D(Basis.IDENTITY, Vector3(fx - 0.72, y0 + 10.2, c.z)))
	_part(_sphere(1.05, 16), skin, Transform3D(Basis.from_scale(Vector3(0.95, 1.08, 0.92)), Vector3(fx, y0 + 11.9, c.z)))
	_part(_sphere(1.0, 14), hair, Transform3D(Basis.from_scale(Vector3(0.95, 0.6, 1.2)), Vector3(fx + 0.3, y0 + 12.5, c.z)))
	for k: float in [-1.0, 1.0]:
		_part(_sphere(0.5, 10), hair, Transform3D(Basis.from_scale(Vector3(0.9, 1.0, 0.7)), Vector3(fx + 0.4, y0 + 11.9, c.z + k * 0.98)))
		_part(_sphere(0.36, 10), hair, Transform3D(Basis.from_scale(Vector3(0.7, 0.55, 1.4)), Vector3(fx - 0.92, y0 + 11.45, c.z + k * 0.32)))
		_part(_sphere(0.17, 8), m_black, Transform3D(Basis.IDENTITY, Vector3(fx - 0.92, y0 + 12.1, c.z + k * 0.36)))
		_part(_box(Vector3(0.1, 0.12, 0.55)), hair, Transform3D(Basis(Vector3.RIGHT, k * 0.2), Vector3(fx - 0.95, y0 + 12.4, c.z + k * 0.4)))
	_part(_sphere(0.28, 8), skin, Transform3D(Basis.IDENTITY, Vector3(fx - 1.02, y0 + 11.8, c.z)))
	# Arms: the right (north) holds the pipe out in front, the left (south)
	# hangs with the book under it.
	var limbs := [[Vector3(fx, y0 + 9.9, c.z - 1.85), Vector3(fx - 0.5, y0 + 8.1, c.z - 2.1)], [Vector3(fx - 0.5, y0 + 8.1, c.z - 2.1), Vector3(fx - 2.0, y0 + 8.6, c.z - 1.6)],
		[Vector3(fx, y0 + 9.9, c.z + 1.85), Vector3(fx + 0.1, y0 + 7.8, c.z + 2.15)], [Vector3(fx + 0.1, y0 + 7.8, c.z + 2.15), Vector3(fx - 0.4, y0 + 6.2, c.z + 2.0)]]
	for lb: Array in limbs:
		var a: Vector3 = lb[0]
		var e: Vector3 = lb[1]
		var d := e - a
		_part(_cyl(0.48, d.length(), 0.42, 10), suit, Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), (a + e) * 0.5))
	_part(_sphere(0.38, 8), skin, Transform3D(Basis.IDENTITY, Vector3(fx - 2.2, y0 + 8.65, c.z - 1.55)))
	_part(_sphere(0.38, 8), skin, Transform3D(Basis.IDENTITY, Vector3(fx - 0.5, y0 + 6.0, c.z + 2.0)))
	_part(_cyl(0.1, 1.6, -1.0, 6), m_dark, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(fx - 3.0, y0 + 8.7, c.z - 1.55)))
	_part(_cyl(0.32, 0.7, 0.26, 8), _mat(Color(0.36, 0.2, 0.1), 0.6), Transform3D(Basis.IDENTITY, Vector3(fx - 3.75, y0 + 8.95, c.z - 1.55)))
	_part(_box(Vector3(1.3, 1.7, 0.45)), m_red, Transform3D(Basis(Vector3.UP, 0.25), Vector3(fx - 0.2, y0 + 7.4, c.z + 2.4)))
	# Flowers round the pedestal's foot (not across the recess).
	for i in 24:
		var a := TAU * float(i) / 24.0
		var r := 8.4
		var fp := c + Vector3(cos(a) * r, 0.5, sin(a) * r)
		if absf(fp.z - c.z) < 4.0:
			continue
		_part(_sphere(1.0, 6), _mat(Color(0.95, 0.85, 0.4) if i % 2 else Color(0.85, 0.25, 0.3), 0.8), Transform3D(Basis.from_scale(Vector3.ONE * 0.6), fp))


# ================================================================ the porch
## The railing's line, north end to south end; with `arch` it rises over
## the front steps (a steamboat's arch).
func _porch_line(y: float, arch: bool) -> Array:
	var pts: Array = []
	var r := PR - RIN
	var xr := HX0 - r
	var zr := HZ + r
	pts.append(Vector3(-36.0, y, -zr))
	pts.append(Vector3(HX0, y, -zr))
	for i in range(1, 12):
		var a := -PI * 0.5 - PI * 0.5 * float(i) / 12.0
		pts.append(Vector3(HX0 + cos(a) * r, y, -HZ + sin(a) * r))
	pts.append(Vector3(xr, y, -HZ))
	if arch:
		pts.append(Vector3(xr, y, -ARCH - 2.0))
		for i in 25:
			var t := float(i) / 24.0
			pts.append(Vector3(xr, y + 6.0 * (0.5 - 0.5 * cos(TAU * t)), -ARCH + 2.0 * ARCH * t))
		pts.append(Vector3(xr, y, ARCH + 2.0))
	pts.append(Vector3(xr, y, HZ))
	for i in range(1, 12):
		var a := PI - PI * 0.5 * float(i) / 12.0
		pts.append(Vector3(HX0 + cos(a) * r, y, HZ + sin(a) * r))
	pts.append(Vector3(HX0, y, zr))
	pts.append(Vector3(-36.0, y, zr))
	return pts


## A deck the porch's shape (front, rounded corners, wraps to PE), y0..y1.
func _porch_deck(nm: String, y0: float, y1: float, mat: Material, parent: Node, surface := "wood") -> void:
	_bx(nm + "Front", PX, HX0, y0, y1, -HZ, HZ, mat, parent, surface)
	_bx(nm + "WrapN", HX0, PE, y0, y1, -PZ, -HZ, mat, parent, surface)
	_bx(nm + "WrapS", HX0, PE, y0, y1, HZ, PZ, mat, parent, surface)
	for s: float in [-1.0, 1.0]:
		var c := Vector3(HX0, 0, s * HZ)
		for i in 6:
			var a0 := PI - (PI * 0.5 / 6.0) * float(i) * s
			var a1 := PI - (PI * 0.5 / 6.0) * float(i + 1) * s
			_sector(nm + "Corner", c, 0.0, PR, minf(a0, a1), maxf(a0, a1), y0, y1, mat, parent, surface)


func _porch(g0: Node) -> void:
	var g := _group("Porch", g0)
	var deck := GF
	# The deck (solid to the ground, a lattice skirt round it) and the
	# upper veranda on its roof.
	_porch_deck("PorchDeck", 0.0, deck, m_porch, g)
	_porch_deck("Veranda", UF - 0.55, UF, m_porch, g)
	# Haint-blue ceiling under the veranda, lattice on the skirt.
	_pb(Vector3((PX + HX0) * 0.5, UF - 0.58, 0), Vector3(HX0 - PX - 0.1, 0.04, HZ * 2.0), m_haint)
	for s: float in [-1.0, 1.0]:
		_pb(Vector3((HX0 + PE) * 0.5, UF - 0.58, s * (HZ + PR * 0.5)), Vector3(PE - HX0, 0.04, PR - 0.1), m_haint)
	var line := _porch_line(0.0, false)
	for i in line.size() - 1:
		var a: Vector3 = line[i]
		var b: Vector3 = line[i + 1]
		var d := b - a
		var o := Vector3(-d.z, 0, d.x).normalized() * (RIN + 0.06)
		# (o points outward on this winding: the skirt sits on the edge.)
		var mid := (a + b) * 0.5 + o
		if absf(mid.x - PX) < 1.0 and absf(mid.z) < 7.6:
			continue
		var bs := Basis.looking_at(d.normalized(), Vector3.UP)
		_pb(mid + Vector3.UP * 1.35, Vector3(0.12, 2.5, d.length() + 0.05), m_wood_lt, bs)
		_pb(mid + Vector3.UP * 2.75, Vector3(0.3, 0.35, d.length() + 0.05), m_cream, bs)
		_pb(mid + Vector3.UP * (UF - 0.3), Vector3(0.35, 0.7, d.length() + 0.05), m_cream, bs)
		_pb(mid + Vector3.UP * (UF - 0.85), Vector3(0.2, 0.35, d.length() + 0.05), m_verm, bs)
	# The front steps: broad, with dual handrails, under the arch.
	var sx := PX - 12.0
	_kicker("PorchSteps", Vector3(sx, 0, 0), -PI * 0.5, 12.0, 14.0, deck, m_porch, g, 0.0, "wood")
	for k in 6:
		var x := sx + 1.0 + float(k) * 2.0
		_pb(Vector3(x + 1.0, (x + 1.0 - sx) / 12.0 * deck + 0.04, 0), Vector3(0.3, 0.06, 14.0), m_cream, Basis(Vector3.BACK, atan2(deck, 12.0)))
	for s: float in [-1.0, 1.0]:
		var a := Vector3(sx - 0.6, 1.25, s * 5.8)
		var b := Vector3(PX + 0.2, deck + 1.25, s * 5.8)
		_stunt_rail("StepRail%s" % ("N" if s < 0.0 else "S"), "step_rail_%s" % ("n" if s < 0.0 else "s"), "PORCH STEP RAIL", [a, b], g, INF, false, m_wood, 0.13)
		_solid_box("Newel", Vector3(0.8, 2.0, 0.8), Transform3D(Basis.IDENTITY, Vector3(sx - 1.6, 1.0, s * 7.4)), m_wood, g, "wood")
		_part(_sphere(0.5, 8), m_lamp, Transform3D(Basis.IDENTITY, Vector3(sx - 1.6, 2.4, s * 7.4)))
		_rail_posts_simple([a, b], 0.0, true)
	# The railing round the edge: a low solid balustrade (not across the
	# steps), and on it the long rail - the signature, north end to south
	# end, over the steamboat arch.
	var r_line := _porch_line(deck, false)
	for i in r_line.size() - 1:
		var a: Vector3 = r_line[i]
		var b: Vector3 = r_line[i + 1]
		if absf(a.x - (HX0 - PR + RIN)) < 0.1 and absf(b.x - (HX0 - PR + RIN)) < 0.1 and a.z < -7.6 and b.z > 7.6:
			_balustrade("PorchRail", a, Vector3(a.x, deck, -7.6), 1.05, g, m_cream)
			_balustrade("PorchRail", Vector3(a.x, deck, 7.6), b, 1.05, g, m_cream)
			continue
		_balustrade("PorchRail", a, b, 1.05, g, m_cream)
	_stunt_rail("PorchRailing", "porch_railing", "FRONT PORCH RAILING", _porch_line(deck + 1.3, true), g, INF, true, _mat(Color(0.96, 0.8, 0.3), 0.35, 0.5), 0.14)
	# The arch: carved spandrels between the low railing and the arch rail,
	# the name board under it.
	var xr := HX0 - PR + RIN
	for i in 12:
		var t := (float(i) + 0.5) / 12.0
		var z := -ARCH + 2.0 * ARCH * t
		if absf(z) < 7.6:
			continue
		var top := deck + 1.3 + 6.0 * (0.5 - 0.5 * cos(TAU * t))
		_pb(Vector3(xr, (deck + 1.1 + top) * 0.5, z), Vector3(0.14, top - deck - 1.1, 0.16), m_cream)
	for s: float in [-1.0, 1.0]:
		_solid_cyl("ArchPost", 0.3, UF - deck, Vector3(xr, (deck + UF) * 0.5, s * 7.6), m_cream, g)
	_pb(Vector3(xr - 0.05, 8.4, 0), Vector3(0.25, 1.5, 9.0), m_black)
	_label("SAM L. CLEMENS", Vector3(xr - 0.25, 8.4, 0), Vector3(-1, 0, 0), 120, Color(0.98, 0.82, 0.4), g)
	for s: float in [-1.0, 1.0]:
		for k in 3:
			_part(_cyl(0.03, 1.4, -1.0, 4), m_iron, Transform3D(Basis.IDENTITY, Vector3(xr - 0.05, 9.6, s * (1.5 + float(k) * 1.4))))
	# The upper veranda's own railing (another rail, flat all round).
	var u_line := _porch_line(UF, false)
	for i in u_line.size() - 1:
		_balustrade("VerandaRail", u_line[i], u_line[i + 1], 1.05, g, m_cream)
	_stunt_rail("VerandaRailing", "veranda_railing", "UPPER VERANDA RAILING", _porch_line(UF + 1.3, false), g, INF, false, m_cream, 0.12)
	# The wraps' east ends: railings across them, steps down outward.
	for s: float in [-1.0, 1.0]:
		_balustrade("PorchEnd", Vector3(PE, deck, s * HZ), Vector3(PE, deck, s * (PZ - 0.2)), 1.05, g, m_cream)
		if s > 0.0:
			_balustrade("VerandaEnd", Vector3(PE, UF, s * HZ), Vector3(PE, UF, s * (PZ - 0.2)), 1.05, g, m_cream)
		_kicker("WrapSteps%s" % ("N" if s < 0.0 else "S"), Vector3(-30, 0, s * (PZ + 12.0)), 0.0 if s > 0.0 else PI, 12.0, 12.0, deck, m_porch, g, 0.0, "wood")
	# The veranda's north end: the return chute down east along the house.
	_kicker("VerandaChute", Vector3(20, 0, -50), PI * 0.5, 44.0, 8.0, UF, m_porch, g, 0.0, "wood")
	# Columns (6 m in from the railing: the outer bypass), rocking chairs
	# between them and the house (the tight gaps).
	var cols: Array = []
	for z: float in [-37.0, -28.0, -19.0, -10.0, 10.0, 19.0, 28.0, 37.0]:
		cols.append(Vector3(HX0 - 7.6, deck, z))
	for s: float in [-1.0, 1.0]:
		cols.append(Vector3(HX0 - 5.4, deck, s * (HZ + 5.4)))
		for x: float in [-42.0, -32.0]:
			cols.append(Vector3(x, deck, s * (HZ + 7.6)))
	for p: Vector3 in cols:
		_column("PorchColumn", p, UF - 0.55 - deck, 0.5, m_cream, g)
		# Gingerbread brackets under the veranda.
		for d: Vector3 in [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, 0, -1)]:
			_pb(p + Vector3.UP * (UF - 0.55 - deck - 1.0) + d * 0.9, Vector3(0.16, 1.4, 1.6) if absf(d.z) > 0.5 else Vector3(1.6, 1.4, 0.16), m_cream, Basis(d.cross(Vector3.UP).normalized() if d.cross(Vector3.UP).length() > 0.1 else Vector3.RIGHT, 0.0))
	var chairs: Array = []
	for z: float in [-32.5, -23.5, -14.5, 14.5, 23.5, 32.5]:
		chairs.append(Vector3(HX0 - 2.6, deck, z))
	for s: float in [-1.0, 1.0]:
		for x: float in [-37.0, -28.0]:
			chairs.append(Vector3(x, deck, s * (HZ + 2.6)))
	var ci := 0
	for p: Vector3 in chairs:
		var face := Vector3(-1, 0, 0) if p.x < HX0 else Vector3(0, 0, signf(p.z))
		_rocker("Rocker%d" % ci, p, face, g)
		ci += 1
	# Porch lanterns and two warm lights.
	for z: float in [-24.0, 24.0]:
		_part(_cyl(0.6, 1.2, 0.45, 6), m_lamp, Transform3D(Basis.IDENTITY, Vector3(HX0 - 0.8, 10.5, z)))
		_light("PorchLight", Vector3(HX0 - 4.0, 10.0, z), Color(1.0, 0.74, 0.44), 1.5, 26.0, g)
	_recovery("RecoverPorch", Vector3(HX0 - 4.0, deck, -5.0), PI, g)


## A rocking chair (solid), facing `face`.
func _rocker(nm: String, p: Vector3, face: Vector3, parent: Node) -> void:
	var b := Basis.looking_at(-face, Vector3.UP)
	# Solid to the seat (no gap to wedge under), drawn as a rocker: curved
	# runners, a cushioned seat, a spindle back, arms.
	var sb := _solid_box(nm, Vector3(2.2, 1.5, 2.2), Transform3D(b, p + Vector3(0, 0.75, 0)), m_wood_lt, parent, "wood")
	(sb.get_node("Mesh") as MeshInstance3D).visible = false
	var wood := _mat(Color(0.86, 0.82, 0.72), 0.6)
	for sd: float in [-1.0, 1.0]:
		for k in 5:
			var t := (float(k) - 2.0) / 2.0
			_pb(p + b * Vector3(sd * 0.95, 0.12 + t * t * 0.25, t * 1.3), Vector3(0.16, 0.16, 0.7), wood, b * Basis(Vector3.RIGHT, -t * 0.4))
		_pb(p + b * Vector3(sd * 0.95, 0.75, 0.2), Vector3(0.14, 1.1, 0.14), wood, b)
		_pb(p + b * Vector3(sd * 0.95, 0.75, -0.8), Vector3(0.14, 1.1, 0.14), wood, b)
		_pb(p + b * Vector3(sd * 1.0, 1.95, -0.1), Vector3(0.18, 0.12, 1.9), wood, b)
	_pb(p + b * Vector3(0, 1.35, -0.1), Vector3(2.0, 0.18, 1.9), wood, b)
	_pb(p + b * Vector3(0, 1.52, 0.0), Vector3(1.8, 0.16, 1.6), m_red, b)
	for k in 6:
		_pb(p + b * Vector3(-0.8 + float(k) * 0.32, 2.5, -1.05), Vector3(0.1, 2.2, 0.1), wood, b * Basis(Vector3.RIGHT, -0.12))
	_pb(p + b * Vector3(0, 3.6, -1.18), Vector3(2.0, 0.3, 0.16), wood, b * Basis(Vector3.RIGHT, -0.12))


# ================================================================ the house
func _house_shell(g0: Node) -> void:
	var g := _group("HouseShell", g0)
	# The brick terrace under the ground floor, the floor itself (parquet;
	# the rooms lay their own finishes on it).
	_bx("Plinth", HX0, HX1, 0, GF - 0.6, -HZ, HZ, m_stone, g)
	_bx("GroundFloor", HX0, HX1, GF - 0.6, GF, -HZ, HZ, m_parquet, g, "wood")
	# Outer walls (brick), ground to the eaves, with the doors.
	var w0 := HX0 + WT * 0.5
	var w1 := HX1 - WT * 0.5
	_wall("WallW", false, w0, -HZ, HZ, GF, RF, WT, [Vector4(-8, 8, GF, 12.0), Vector4(-34, -24, UF, 21.0), Vector4(22, 32, UF, 21.0)], m_brick, g, null, m_green)
	_wall("WallE", false, w1, -HZ, HZ, GF, RF, WT, [Vector4(-38.6, -30.4, GF, 11.0), Vector4(-12, -5, GF, 11.0), Vector4(22, 32, GF, 11.0), Vector4(-28, -21, UF, 20.0)], m_brick, g, m_green, null)
	_wall("WallN", true, -HZ + WT * 0.5, HX0, HX1, GF, RF, WT, [], m_brick, g, null, m_green)
	_wall("WallS", true, HZ - WT * 0.5, HX0, HX1, GF, RF, WT, [Vector4(-21, -10, GF, 11.0)], m_brick, g, m_ochre, null)
	# The partitions either side of the hall (both levels), with doors.
	var pa := HX0 + WT
	var pb := HX1 - WT
	_wall("PartN", true, -14.0, pa, pb, GF, CEIL, 1.0, [Vector4(-42, -34, GF, 11.0), Vector4(-2, 6, GF, 11.0), Vector4(-30, -22, UF, 21.0), Vector4(-6, 2, UF, 21.0)], m_brick, g, m_green, m_green)
	_wall("PartS", true, 14.0, pa, pb, GF, CEIL, 1.0, [Vector4(-30, -20, GF, 11.0), Vector4(-30, -22, UF, 21.0), Vector4(-6, 2, UF, 21.0)], m_brick, g, m_green, m_ochre)
	# The upper floor (galleries north with the gallery stair's well, the
	# billiard room and study south), the ceiling slab, the gables.
	_bx("UpperN1", pa, -24, UF - 0.8, UF, -HZ + WT, -14.5, m_parquet, g, "wood")
	_bx("UpperN2", -24, pb, UF - 0.8, UF, -30, -14.5, m_parquet, g, "wood")
	_bx("UpperS", pa, pb, UF - 0.8, UF, 14.5, HZ - WT, m_parquet, g, "wood")
	_bx("RoofSlab", HX0 - 0.3, HX1 + 0.3, CEIL, RF, -HZ - 0.3, HZ + 0.3, m_stone, g)
	# The ground floor's coffered ceilings and the upper ones.
	for r: Rect2 in [Rect2(pa, -HZ + WT, -24 - pa, HZ - WT - 14.5), Rect2(-24, -30, pb + 24, 15.5), Rect2(pa, 14.5, pb - pa, HZ - WT - 14.5)]:
		_coffers(r, UF - 0.82)
	_coffers(Rect2(pa, -HZ + WT, pb - pa, HZ * 2.0 - WT * 2.0), CEIL - 0.02)
	# Outside: the stone course at the floor, black and vermilion bands,
	# lit windows, patterned brick diamonds, a cornice.
	for f: Array in [[Vector3(HX0, 0, 0), Vector3(-1, 0, 0), HZ * 2.0], [Vector3(HX1, 0, 0), Vector3(1, 0, 0), HZ * 2.0], [Vector3((HX0 + HX1) * 0.5, 0, -HZ), Vector3(0, 0, -1), HX1 - HX0], [Vector3((HX0 + HX1) * 0.5, 0, HZ), Vector3(0, 0, 1), HX1 - HX0]]:
		var c: Vector3 = f[0]
		var n: Vector3 = f[1]
		var ln: float = f[2]
		var sz := func(h: float, d: float) -> Vector3: return Vector3(d, h, ln + 0.6) if absf(n.x) > 0.5 else Vector3(ln + 0.6, h, d)
		_pb(c + n * 0.15 + Vector3.UP * (GF - 0.3), sz.call(0.6, 0.3), m_stone)
		_pb(c + n * 0.1 + Vector3.UP * (UF - 0.4), sz.call(0.8, 0.2), m_black)
		_pb(c + n * 0.12 + Vector3.UP * (UF + 0.2), sz.call(0.35, 0.22), m_verm)
		_pb(c + n * 0.1 + Vector3.UP * (RF - 0.7), sz.call(1.0, 0.2), m_black)
		_pb(c + n * 0.25 + Vector3.UP * (RF + 0.1), sz.call(0.5, 0.6), m_cream)
		_pb(c + n * 0.12 + Vector3.UP * (RF - 1.5), sz.call(0.35, 0.22), m_verm)
	# Windows: (face point, normal) at both floors, kept off the doors and
	# where the conservatory and the porch roof meet the walls.
	for z: float in [-35.0, -17.0, 17.0, 35.0]:
		_win(Vector3(HX0, GF + 4.6, z), Vector3(-1, 0, 0))
	for z: float in [-15.0, -6.0, 6.0, 15.0, 37.0]:
		_win(Vector3(HX0, UF + 4.4, z), Vector3(-1, 0, 0), 2.8, 5.6)
	for x: float in [-44.0, -34.0, -24.0, -14.0, -4.0, 4.0]:
		_win(Vector3(x, GF + 4.6, -HZ), Vector3(0, 0, -1))
		_win(Vector3(x, UF + 4.4, -HZ), Vector3(0, 0, -1), 2.8, 5.6)
		_win(Vector3(x, UF + 4.4, HZ), Vector3(0, 0, 1), 2.8, 5.6)
		if x < -24.0 or x > -6.0:
			_win(Vector3(x, GF + 4.6, HZ), Vector3(0, 0, 1))
	for z: float in [4.0, 14.0, 36.0]:
		_win(Vector3(HX1, GF + 4.6, z), Vector3(1, 0, 0))
	for z: float in [6.0, 18.0, 30.0]:
		_win(Vector3(HX1, UF + 4.4, z), Vector3(1, 0, 0), 2.8, 5.6)
	# Patterned brick: black diamonds in a band between the floors.
	for x: float in range(-48, 10, 4):
		for zz: float in [-HZ - 0.08, HZ + 0.08]:
			_pb(Vector3(float(x) + 2.0, UF - 2.2, zz), Vector3(1.0, 1.0, 0.1), m_black, Basis(Vector3.BACK, PI * 0.25))
	for z: float in range(-38, 40, 4):
		_pb(Vector3(HX1 + 0.08, UF - 2.2, float(z) + 2.0), Vector3(0.1, 1.0, 1.0), m_black, Basis(Vector3.RIGHT, PI * 0.25))
	_audio_zone("HouseEcho", Vector3((HX0 + HX1) * 0.5, 14, 0), Vector3(HX1 - HX0, 22, HZ * 2.0), ["echo"], g)


## A coffered ceiling under y over the rect: a plaster panel and a grid of
## dark wood beams.
func _coffers(r: Rect2, y: float) -> void:
	_pb(Vector3(r.get_center().x, y, r.get_center().y), Vector3(r.size.x, 0.04, r.size.y), m_plaster)
	var x := r.position.x + 4.0
	while x < r.end.x - 1.0:
		_pb(Vector3(x, y - 0.25, r.get_center().y), Vector3(0.45, 0.5, r.size.y), m_wood)
		x += 4.0
	var z := r.position.y + 4.0
	while z < r.end.y - 1.0:
		_pb(Vector3(r.get_center().x, y - 0.25, z), Vector3(r.size.x, 0.5, 0.45), m_wood)
		z += 4.0


# ---------------------------------------------------------------- the grand hall
## x -48.8..8.8, z -13.5..13.5. The staircase rises east up the middle
## (x -46..-18), the bridge carries on to the east landing (x 4..8.8, the
## upper floor), the gallery balconies run along both sides (z 9..13.5)
## with 3 m gaps beside the bridge. The reinforced ceiling rail over the
## south banister line, chandeliers by it.
func _hall(g0: Node) -> void:
	var g := _group("Hall", g0)
	var pa := HX0 + WT
	var pb := HX1 - WT
	# A long rug down the middle, a border.
	_pb(Vector3(-20, GF + 0.03, 0), Vector3(56, 0.03, 26.0), m_carpet)
	# The staircase (a solid flight with a red runner and gold rods).
	_kicker("GrandStair", Vector3(-46, GF, 0), -PI * 0.5, 28.0, 12.0, UF - GF, m_wood, g, 0.0, "wood")
	var ang := atan2(UF - GF, 28.0)
	var sb := Basis(Vector3.BACK, ang)
	_pb(Vector3(-32, (GF + UF) * 0.5 + 0.03, 0), Vector3(29.8, 0.03, 7.0), m_carpet, sb)
	for k in 27:
		var x := -45.0 + float(k) * 1.04
		var y := GF + (x + 46.0) / 28.0 * (UF - GF)
		_pb(Vector3(x, y + 0.06, 0), Vector3(0.14, 0.1, 7.4), m_gold, sb)
		_pb(Vector3(x, y + 0.05, 0), Vector3(0.22, 0.08, 12.0), m_wood_lt, sb)
	# The bridge (on four columns) and the east landing, the balconies.
	_bx("Bridge", -18, 4, UF - 0.8, UF, -6, 6, m_parquet, g, "wood")
	_pb(Vector3(-7, UF + 0.02, 0), Vector3(22, 0.03, 7.0), m_carpet)
	for x: float in [-14.0, 0.0]:
		for s: float in [-1.0, 1.0]:
			_column("HallColumn", Vector3(x, GF, s * 4.8), UF - 0.8 - GF, 0.55, m_wood, g)
	_bx("EastLanding", 4, pb, UF - 0.8, UF, -13.5, 13.5, m_parquet, g, "wood")
	for s: float in [-1.0, 1.0]:
		_bx("Balcony", -36, 4, UF - 0.8, UF, 8.6 if s > 0.0 else -13.5, 13.5 if s > 0.0 else -8.6, m_parquet, g, "wood")
		_pb(Vector3(-16, UF - 1.0, s * 8.6), Vector3(40, 1.0, 0.3), m_wood)
		for x: float in [-30.0, -18.0, -6.0]:
			_pb(Vector3(x, UF - 1.8, s * 9.0), Vector3(0.6, 1.6, 0.9), m_wood)
	# Balustrades (solid, low) with the banisters and balcony rails on top.
	for s: float in [-1.0, 1.0]:
		var zb := s * 5.8
		_balustrade("StairBalustrade", Vector3(-46, GF, zb), Vector3(-18, UF, zb), 1.0, g, m_wood)
		_balustrade("BridgeBalustrade", Vector3(-18, UF, zb), Vector3(4, UF, zb), 1.0, g, m_wood)
		var zr := s * 8.8
		_balustrade("BalconyBalustrade", Vector3(-36, UF, zr), Vector3(4, UF, zr), 1.0, g, m_wood)
		_balustrade("BalconyEnd", Vector3(-35.8, UF, zr), Vector3(-35.8, UF, s * 13.3), 1.0, g, m_wood)
		_solid_box("NewelPost", Vector3(1.0, 2.4, 1.0), Transform3D(Basis.IDENTITY, Vector3(-46.0, GF + 1.2, s * 7.0)), m_wood, g, "wood")
		_part(_sphere(0.6, 10), m_lamp, Transform3D(Basis.IDENTITY, Vector3(-46.0, GF + 2.9, s * 7.0)))
	var gold := _mat(Color(0.92, 0.72, 0.3), 0.3, 0.75)
	_stunt_rail("BanisterS", "banister_s", "GRAND STAIRCASE BANISTER", [Vector3(-46.6, GF + 1.3, 5.8), Vector3(-17.6, UF + 1.3, 5.8)], g, INF, false, gold, 0.13)
	_stunt_rail("BanisterN", "banister_n", "STAIRCASE BANISTER", [Vector3(-46.6, GF + 1.3, -5.8), Vector3(-17.6, UF + 1.3, -5.8)], g, INF, false, gold, 0.13)
	for s: float in [-1.0, 1.0]:
		_tube("BridgeHandrail", [Vector3(-17.6, UF + 1.12, s * 5.8), Vector3(3.6, UF + 1.12, s * 5.8)], 0.1, m_wood, g)
	_stunt_rail("BalconyRailS", "balcony_s", "GALLERY BALCONY RAIL", [Vector3(-35.4, UF + 1.3, 8.8), Vector3(3.6, UF + 1.3, 8.8)], g, INF, false, gold, 0.12)
	_stunt_rail("BalconyRailN", "balcony_n", "GALLERY BALCONY RAIL", [Vector3(-35.4, UF + 1.3, -8.8), Vector3(3.6, UF + 1.3, -8.8)], g, INF, false, gold, 0.12)
	# The reinforced ceiling support: an iron girder wall to wall over the
	# gap between the bridge and the north balcony, its top the high rail.
	var gy := 19.6
	var gz := -7.2
	_pb(Vector3(-20, gy - 0.55, gz), Vector3(57.6, 0.9, 0.35), m_iron)
	_pb(Vector3(-20, gy - 0.12, gz), Vector3(57.6, 0.16, 0.9), m_iron)
	_pb(Vector3(-20, gy - 1.02, gz), Vector3(57.6, 0.16, 0.9), m_iron)
	for x: float in range(-46, 8, 3):
		_pb(Vector3(float(x) + 1.5, gy - 0.55, gz), Vector3(0.12, 0.8, 0.5), m_gold)
	for x: float in [pa + 0.6, pb - 0.6]:
		_pb(Vector3(x, gy - 2.0, gz), Vector3(1.2, 3.0, 1.2), m_iron)
	_stunt_rail("CeilingRail", "ceiling_rail", "REINFORCED CEILING RAIL", [Vector3(-44, gy, gz), Vector3(4, gy, gz)], g, INF, false, m_gold, 0.1)
	# Chandeliers (solid), by the girder: gaslight, gold, crystal drops.
	for p: Vector3 in [Vector3(-38, 19.2, 0.0), Vector3(-20, 19.8, 0.0), Vector3(-2, 19.8, 0.0)]:
		_chandelier(p, g)
	# Portraits, a grandfather clock, benches along the lanes.
	for x: float in [-40.0, -26.0, -12.0, 2.0]:
		for s: float in [-1.0, 1.0]:
			var zf := s * (13.5 - 0.06)
			if absf(x + 26.0) < 1.0 or absf(x - 2.0) < 1.0:
				continue
			_painting(Vector3(x, 8.2, zf), Vector3(0, 0, -s), 4.0, 5.0, g)
	_bx("Clock", 4.0, 7.0, GF, GF + 7.5, -13.4, -11.6, m_wood, g, "wood")
	_part(_cyl(1.1, 0.12, -1.0, 20), m_cream, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(5.5, GF + 6.0, -11.5)))
	for x: float in [-40.0, -10.0]:
		for s: float in [-1.0, 1.0]:
			_bx("HallBench", x - 3.0, x + 3.0, GF, GF + 1.1, s * 13.4 - 0.9 * s - 0.9, s * 13.4 - 0.9 * s + 0.9, m_red, g, "wood")
	for p: Vector3 in [Vector3(-38, 17.6, 0.0), Vector3(-20, 18.2, 0.0), Vector3(-2, 18.2, 0.0)]:
		_light("Chandelier", p, Color(1.0, 0.78, 0.5), 1.8, 30.0, g)
	_recovery("RecoverHall", Vector3(-4, GF, 10.5), PI * 0.5, g)


func _chandelier(p: Vector3, g: Node) -> void:
	_part(_cyl(0.06, CEIL - p.y - 1.0, -1.0, 4), m_gold, Transform3D(Basis.IDENTITY, Vector3(p.x, (CEIL + p.y + 1.0) * 0.5, p.z)))
	_part(_cyl(1.8, 0.3, 1.5, 16), m_gold, Transform3D(Basis.IDENTITY, p))
	_part(_cyl(1.2, 1.6, 0.4, 12), m_gold, Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.9))
	for i in 8:
		var a := TAU * float(i) / 8.0
		var q := p + Vector3(cos(a) * 1.6, 0.45, sin(a) * 1.6)
		_part(_cyl(0.22, 0.6, 0.12, 6), m_lamp, Transform3D(Basis.IDENTITY, q))
		_part(_sphere(0.16, 6), _mat(Color(0.9, 0.95, 1.0, 0.7), 0.05, 0.3, 0.6), Transform3D(Basis.IDENTITY, q - Vector3(0, 0.9, 0)))
	_part(_sphere(0.5, 8), m_gold, Transform3D(Basis.IDENTITY, p - Vector3(0, 0.6, 0)))
	_solid_cyl("Chandelier", 1.8, 2.0, p + Vector3.UP * 0.5, m_gold, g)
	(g.get_child(g.get_child_count() - 1).get_node("Mesh") as MeshInstance3D).visible = false


## A framed painting on a wall at p facing n.
var _paint_i := 0
func _painting(p: Vector3, n: Vector3, w: float, h: float, _g: Node) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(w, h)
	var m := _shader("res://shaders/painting.gdshader", {"seed": float(_paint_i) * 3.7})
	_paint_i += 1
	var b := Basis.looking_at(-n, Vector3.UP)
	_part(q, m, Transform3D(b, p + n * 0.08))
	_pb(p + n * 0.03, Vector3(w + 0.7, h + 0.7, 0.1) if absf(n.z) > 0.5 else Vector3(0.1, h + 0.7, w + 0.7), m_gold)


# ---------------------------------------------------------------- the library
## North wing, ground floor: x -48.8..8.8, z -38.8..-14.5. The gallery
## stair comes down along the north wall from the upper galleries (x -24
## at 14) to the east door (x 6 at 3); bookshelf ledges (4 m up) along
## the west and north walls with a giant-book ramp; the fireplace on the
## hall wall with its hearth launch and mantel rail; the cat.
func _library(g0: Node) -> void:
	var g := _group("Library", g0)
	var pa := HX0 + WT
	var nz := -HZ + WT
	_pb(Vector3(-20, GF + 0.03, -22.0), Vector3(40, 0.03, 13.0), m_carpet_g)
	# The gallery stair (a solid flight) and its railing.
	_kicker("GalleryStair", Vector3(6, GF, -34.4), PI * 0.5, 30.0, 8.8, UF - GF, m_wood, g, 0.0, "wood")
	var ang := atan2(UF - GF, 30.0)
	_pb(Vector3(-9, (GF + UF) * 0.5 + 0.03, -34.4), Vector3(31.9, 0.03, 5.0), m_carpet, Basis(Vector3.BACK, -ang))
	_balustrade("GalleryStairBalustrade", Vector3(6, GF, -30.25), Vector3(-24, UF, -30.25), 1.0, g, m_wood)
	_stunt_rail("GalleryStairRail", "gallery_stair", "GALLERY STAIR RAIL", [Vector3(6.4, GF + 1.3, -30.25), Vector3(-24, UF + 1.3, -30.25)], g, INF, false, m_gold, 0.12)
	# Bookshelf ledges: the lower cabinets (solid, their tops a ledge 4 m up)
	# along the west wall and the west half of the north wall, the
	# bookcases behind them to the ceiling.
	var ly := GF + 4.0
	_bx("LedgeW", pa, pa + 4.0, GF, ly, nz, -26.0, m_wood, g, "wood")
	_bx("LedgeN", pa + 4.0, -28.0, GF, ly, nz, nz + 4.0, m_wood, g, "wood")
	_kicker("BookRamp", Vector3(pa + 2.0, GF, -15.0), 0.0, 11.0, 4.0, 4.0, m_books[0], g, 0.0, "wood")
	for k in 7:
		var z := -16.0 - float(k) * 1.5
		_pb(Vector3(pa + 2.0, GF + (-15.0 - z) / 11.0 * 4.0 - 0.3, z), Vector3(4.4, 0.7, 1.4), m_books[k % m_books.size()], Basis(Vector3.RIGHT, -atan2(4.0, 11.0) + 0.0))
	_edge(Vector3(pa + 4.0, ly, -26.0), Vector3(pa + 4.0, ly, nz + 4.0), Transform3D.IDENTITY, "BOOKSHELF LEDGE", g)
	_edge(Vector3(pa + 4.0, ly, nz + 4.0), Vector3(-28.0, ly, nz + 4.0), Transform3D.IDENTITY, "BOOKSHELF LEDGE", g)
	_bookcase(Vector3(pa + 0.6, ly, -14.6), Vector3(pa + 0.6, ly, nz + 0.6), Vector3(1, 0, 0), UF - 1.0)
	_bookcase(Vector3(pa + 0.6, ly, nz + 0.6), Vector3(-24.4, ly, nz + 0.6), Vector3(0, 0, 1), UF - 1.0)
	for k in 9:
		_pb(Vector3(pa + 4.05, GF + 2.0, -27.0 - float(k) * 1.3), Vector3(0.1, 3.2, 1.0), m_wood_lt)
	# The fireplace on the hall wall: chimney breast, firebox, mantel rail;
	# the hearth launch along it.
	_bx("ChimneyBreast", -20, -8, GF, UF - 0.8, -16.6, -14.5, m_brick_dark, g)
	_pb(Vector3(-14, GF + 2.0, -16.65), Vector3(5.0, 3.6, 0.1), m_dark)
	_own(_mi("Fire", _box(Vector3(3.6, 1.6, 0.5)), m_fire, Transform3D(Basis.IDENTITY, Vector3(-14, GF + 0.8, -16.4))), g)
	_light("Fire", Vector3(-14, GF + 2.0, -18.5), Color(1.0, 0.55, 0.25), 1.8, 20.0, g)
	_bx("Mantel", -21, -7, GF + 4.6, GF + 5.0, -17.8, -16.6, m_wood, g, "wood")
	_stunt_rail("MantelRail", "mantel", "MANTEL", [Vector3(-20.6, GF + 5.15, -17.4), Vector3(-7.4, GF + 5.15, -17.4)], g, INF, false, m_wood, 0.08)
	_pb(Vector3(-14, GF + 0.05, -19.5), Vector3(9.0, 0.1, 5.0), m_stone)
	_kicker("HearthRamp", Vector3(-31, GF, -18.6), -PI * 0.5, 6.0, 4.0, 1.5, m_stone, g, 0.0, "concrete")
	for x: float in [-18.0, -10.0]:
		_part(_cyl(0.35, 1.2, 0.3, 8), m_gold, Transform3D(Basis.IDENTITY, Vector3(x, GF + 5.6, -17.3)))
	_part(_cyl(0.8, 1.6, 0.5, 10), m_gold, Transform3D(Basis.IDENTITY, Vector3(-14, GF + 5.8, -17.2)))
	_painting(Vector3(-14, GF + 8.5, -16.7), Vector3(0, 0, -1), 6.0, 3.6, g)
	# The cat: a huge ginger cat curled up asleep on a rug (solid).
	var cc := Vector3(-36, GF, -24)
	_part(_cyl(6.0, 0.04, -1.0, 24), m_carpet, Transform3D(Basis.IDENTITY, cc + Vector3(0, 0.04, 0)))
	var fur := _mat(Color(0.86, 0.5, 0.2), 0.95)
	var fur2 := _mat(Color(0.95, 0.85, 0.7), 0.95)
	_part(_sphere(1.0, 16), fur, Transform3D(Basis.from_scale(Vector3(4.0, 2.2, 3.0)), cc + Vector3(0, 2.0, 0)))
	_part(_sphere(1.0, 14), fur, Transform3D(Basis.from_scale(Vector3(1.8, 1.6, 1.7)), cc + Vector3(-3.4, 2.4, 1.6)))
	_part(_sphere(1.0, 10), fur2, Transform3D(Basis.from_scale(Vector3(0.9, 0.7, 0.9)), cc + Vector3(-4.6, 2.0, 1.9)))
	for s: float in [-1.0, 1.0]:
		_part(_cyl(0.6, 1.1, 0.02, 4), fur, Transform3D(Basis(Vector3.RIGHT, s * 0.2), cc + Vector3(-3.4, 4.1, 1.6 + s * 0.9)))
	var tail := [cc + Vector3(3.6, 0.8, -1.5), cc + Vector3(2.0, 0.6, -3.0), cc + Vector3(-1.0, 0.6, -3.2), cc + Vector3(-3.6, 0.7, -1.8)]
	_tube("CatTail", tail, 0.6, fur, g)
	_collider("CatBody", cc + Vector3(-0.5, 1.8, 0), Vector3(9.0, 3.6, 6.4), g)
	# Leather armchairs and a globe, a reading lamp.
	for p: Vector3 in [Vector3(-4, GF, -24), Vector3(2, GF, -19)]:
		_bx("Armchair", p.x - 1.6, p.x + 1.6, GF, GF + 1.6, p.z - 1.6, p.z + 1.6, m_red, g, "wood")
		_pb(p + Vector3(0, 2.6, 1.4), Vector3(3.2, 2.2, 0.6), m_red)
	_solid_cyl("GlobeStand", 0.4, 2.0, Vector3(-24, GF + 1.0, -27.5), m_wood, g)
	_part(_sphere(1.4, 16), _mat(Color(0.3, 0.5, 0.55), 0.6), Transform3D(Basis.IDENTITY, Vector3(-24, GF + 3.3, -27.5)))
	_light("LibraryLamp", Vector3(-30, GF + 8.0, -24), Color(1.0, 0.76, 0.48), 1.5, 28.0, g)


# ---------------------------------------------------------------- the servants' wing
## South wing, ground floor: x -48.8..8.8, z 14.5..38.8. The counter
## circuit (6 m deep, 3 m up) along the west and south walls, the narrow
## stair up to it from the east (its handrail a rail), the island with
## laptop 2 under it, the range, the dresser. Rear doors (south) and the
## side door (east) out.
func _kitchen(g0: Node) -> void:
	var g := _group("Kitchen", g0)
	var pa := HX0 + WT
	var sz := HZ - WT
	_pb(Vector3(-20, GF + 0.02, 26.6), Vector3(57.6, 0.02, 24.2), m_ktile)
	var top := GF + 3.0
	var butcher := _tex_mat(Color(0.86, 0.66, 0.42), "planks", 0.4, 0.6)
	_bx("CounterW", pa, pa + 6.0, GF, top, 18.0, sz, m_cream, g, "wood")
	_bx("CounterS", pa + 6.0, -32.0, GF, top, sz - 6.0, sz, m_cream, g, "wood")
	_pb(Vector3(pa + 3.0, top + 0.02, (18.0 + sz) * 0.5), Vector3(6.1, 0.06, sz - 18.0), butcher)
	_pb(Vector3((pa + 6.0 - 32.0) * 0.5, top + 0.02, sz - 3.0), Vector3(-32.0 - pa - 6.0, 0.06, 6.05), butcher)
	for z: float in range(20, 38, 3):
		_pb(Vector3(pa + 6.04, GF + 1.5, float(z)), Vector3(0.05, 2.4, 2.4), m_wood_lt)
	_edge(Vector3(pa + 6.0, top, 18.0), Vector3(pa + 6.0, top, sz - 6.0), Transform3D.IDENTITY, "COUNTER EDGE", g)
	_edge(Vector3(pa + 6.0, top, sz - 6.0), Vector3(-32.0, top, sz - 6.0), Transform3D.IDENTITY, "COUNTER EDGE", g)
	# The narrow stair up to the counter (from the east) and its rail.
	_kicker("NarrowStair", Vector3(-22, GF, sz - 1.9), PI * 0.5, 10.0, 3.8, 3.0, m_wood_lt, g, 0.0, "wood")
	_stunt_rail("NarrowStairRail", "kitchen_stair", "NARROW STAIR RAIL", [Vector3(-21.6, GF + 1.2, sz - 4.0), Vector3(-32.0, top + 1.2, sz - 4.0), Vector3(pa + 7.0, top + 1.2, sz - 4.0)], g, INF, false, m_iron, 0.1)
	_rail_posts_simple([Vector3(-21.6, GF + 1.2, sz - 4.0), Vector3(-32.0, top + 1.2, sz - 4.0)], GF + 0.0, true)
	# The island: a butcher-block top on four thick legs, open under it.
	_bx("IslandTop", -32, -14, top - 0.6, top, 20, 27, butcher, g, "wood")
	for x: float in [-31.2, -14.8]:
		for z: float in [20.8, 26.2]:
			_bx("IslandLeg", x - 0.6, x + 0.6, GF, top - 0.6, z - 0.6, z + 0.6, m_cream, g, "wood")
	_pb(Vector3(-23, top - 0.75, 23.5), Vector3(17.0, 0.3, 6.0), m_cream)
	# The range on the east wall, its hood; pots, a giant kettle.
	_bx("Range", HX1 - WT - 4.5, HX1 - WT, GF, GF + 3.4, 15.5, 21.0, m_black, g, "metal")
	_pb(Vector3(HX1 - WT - 2.2, GF + 9.0, 18.25), Vector3(4.4, 2.0, 5.5), m_black)
	_solid_cyl("Kettle", 1.4, 2.4, Vector3(HX1 - WT - 2.4, GF + 4.6, 17.0), _mat(Color(0.7, 0.42, 0.25), 0.3, 0.8), g, 1.0)
	for i in 6:
		var p := Vector3(-30.0 + float(i) * 3.2, GF + 9.6, 23.5)
		_part(_cyl(0.05, 2.0, -1.0, 4), m_iron, Transform3D(Basis.IDENTITY, p + Vector3.UP * 1.8))
		_part(_cyl(0.9, 1.0, 0.8, 12), _mat(Color(0.75, 0.45, 0.25), 0.3, 0.8), Transform3D(Basis.IDENTITY, p))
	# The dresser along the hall wall: plates on shelves.
	_bx("Dresser", -14.0, 4.0, GF, GF + 2.6, 14.5, 17.5, m_wood_lt, g, "wood")
	_pb(Vector3(-5, GF + 6.0, 14.9), Vector3(18.0, 6.4, 0.6), m_wood_lt)
	for k in 10:
		_part(_cyl(0.7, 0.1, -1.0, 14), _mat(Color(0.86, 0.9, 0.96), 0.3), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-13.0 + float(k) * 1.9, GF + 4.6 + float(k % 2) * 2.0, 15.25)))
	# Out of the back door and the side door: ramps down to the yards.
	_kicker("RearDoorRamp", Vector3(-15.5, 0, HZ + 12.0), 0.0, 12.0, 11.0, GF, m_stone, g, 0.0, "concrete")
	_kicker("SideDoorRamp", Vector3(HX1 + 12.0, 0, 27.0), PI * 0.5, 12.0, 10.0, GF, m_stone, g, 0.0, "concrete")
	_light("KitchenLight", Vector3(-24, GF + 9.0, 28.0), Color(1.0, 0.8, 0.55), 1.6, 30.0, g)


## Posts under a rail from each point down to y (straight runs).
func _rail_posts_simple(pts: Array, floor_y: float, follow: bool) -> void:
	var c := Curve3D.new()
	for p: Vector3 in pts:
		c.add_point(p)
	var ln := c.get_baked_length()
	var n := maxi(2, int(ln / 2.0) + 1)
	var a: Vector3 = pts[0]
	var b: Vector3 = pts[pts.size() - 1]
	for k in n:
		var p := c.sample_baked(ln * float(k) / float(n - 1))
		var fy := floor_y
		if follow:
			fy = lerpf(a.y - 1.2, b.y - 1.2, clampf((p - a).length() / maxf((b - a).length(), 0.01), 0.0, 1.0))
		var h := p.y - fy
		if h > 0.2:
			_pb(Vector3(p.x, fy + h * 0.5, p.z), Vector3(0.1, h, 0.1), m_iron)


# ---------------------------------------------------------------- the galleries
## North wing, upper floor: x -48.8..8.8 (z -38.8..-14.5 west of x -24,
## z -30..-14.5 east of it, beside the gallery stair's well). Display
## cases in rows (3 m gaps), O in the open exhibit (north-west corner),
## lecterns with manuscripts, paintings; doors to the balcony, the upper
## veranda (west) and the conservatory roof (east).
func _galleries(g0: Node) -> void:
	var g := _group("Galleries", g0)
	var pa := HX0 + WT
	var nz := -HZ + WT
	var rug := _mat(Color(0.42, 0.07, 0.09), 0.9)
	_pb(Vector3(-36.4, UF + 0.02, -26.6), Vector3(24.8, 0.02, 24.2), m_gold)
	_pb(Vector3(-36.4, UF + 0.03, -26.6), Vector3(23.6, 0.02, 23.0), rug)
	_pb(Vector3(-7.6, UF + 0.02, -22.2), Vector3(32.8, 0.02, 15.4), m_gold)
	_pb(Vector3(-7.6, UF + 0.03, -22.2), Vector3(31.6, 0.02, 14.2), rug)
	# The well's edge: a solid balustrade (look down the gallery stair).
	_balustrade("WellBalustrade", Vector3(-23.6, UF, -29.75), Vector3(8.6, UF, -29.75), 1.0, g, m_wood)
	# Display cases: a dark wood plinth, a glass box, books and manuscripts.
	var cases := [Vector3(-38, 0, -26.4), Vector3(-29, 0, -26.4), Vector3(-38, 0, -19.4), Vector3(-29, 0, -19.4), Vector3(-45.3, 0, -19.4)]
	var ci := 0
	for c: Vector3 in cases:
		_case("Case%d" % ci, Vector3(c.x, UF, c.z), Vector3(6.0, 2.8, 2.4), g)
		ci += 1
	# The open exhibit (O): a canopied alcove in the corner, open to the
	# east and the south, a reading desk and a giant manuscript.
	var ox0 := pa
	var oz0 := nz
	_bx("ExhibitPost", -42.6, -42.0, UF, UF + 5.0, -33.6, -33.0, m_wood, g, "wood")
	_bx("ExhibitCanopy", ox0, -42.0, UF + 5.0, UF + 5.4, oz0, -33.0, m_wood, g, "wood")
	_pb(Vector3((ox0 - 42.0) * 0.5, UF + 5.0, -33.0), Vector3(-42.0 - ox0, 0.6, 0.2), m_gold)
	_pb(Vector3(ox0 + 0.8, UF + 1.4, (oz0 - 33.0) * 0.5), Vector3(1.2, 2.8, -33.0 - oz0), m_wood)
	_pb(Vector3(ox0 + 1.5, UF + 2.9, (oz0 - 33.0) * 0.5), Vector3(0.1, 1.6, -33.0 - oz0 - 1.0), _mat(Color(0.95, 0.9, 0.78), 0.8), Basis(Vector3.BACK, 0.5))
	_label("THE ADVENTURES", Vector3(ox0 + 2.6, UF + 6.3, -36.0), Vector3(1, 0, 0), 46, Color(0.98, 0.85, 0.5), g)
	_own(_mi("ExhibitLamp", _box(Vector3(3.0, 0.15, 3.0)), m_lamp, Transform3D(Basis.IDENTITY, Vector3(-45.3, UF + 4.85, -36.0))), g)
	# Lecterns with manuscripts in the east part (low wedges: precision
	# gaps), a long case with the riverboat pilot's wheel.
	for x: float in [-16.0, -6.0, 4.0]:
		_kicker("Lectern", Vector3(x, UF, -16.0), 0.0, 3.0, 3.0, 1.4, m_wood, g, 0.0, "wood")
		_pb(Vector3(x, UF + 0.9, -17.5), Vector3(2.6, 0.04, 2.8), _mat(Color(0.95, 0.9, 0.78), 0.8), Basis(Vector3.RIGHT, atan2(1.4, 3.0)))
	_case("WheelCase", Vector3(-8, UF, -27.0), Vector3(10.0, 2.4, 2.6), g)
	_part(_cyl(1.0, 0.25, -1.0, 16), m_wood_lt, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-8, UF + 2.0, -27.0)))
	for x: float in [-44.0, -33.5, -24.0]:
		_painting(Vector3(x, UF + 6.5, nz + 0.06), Vector3(0, 0, 1), 5.0, 4.0, g)
	for z: float in [-18.0, -28.0]:
		if z < -20.0:
			_painting(Vector3(pa + 0.06, UF + 6.5, z), Vector3(1, 0, 0), 5.0, 4.0, g)
	# A great map of the river over the stair well, the room's name.
	var map := QuadMesh.new()
	map.size = Vector2(26.0, 7.0)
	_part(map, _shader("res://shaders/painting.gdshader", {"seed": 41.0, "sky_a": Color(0.45, 0.6, 0.75), "sky_b": Color(0.95, 0.82, 0.6)}), Transform3D(Basis.IDENTITY, Vector3(-7.0, UF + 6.8, nz + 0.1)))
	_pb(Vector3(-7.0, UF + 6.8, nz + 0.05), Vector3(27.0, 8.0, 0.1), m_gold)
	_label("THE RIVER: CAIRO TO NEW ORLEANS", Vector3(-7.0, UF + 11.3, nz + 0.12), Vector3(0, 0, 1), 60, Color(0.98, 0.86, 0.55), g)
	_label("SAMUEL L. CLEMENS - MANUSCRIPTS", Vector3(-30, UF + 9.5, -14.62), Vector3(0, 0, -1), 64, Color(0.98, 0.86, 0.55), g)
	# Busts on pedestals by the walls (solid), velvet ropes (looks only).
	for p: Vector3 in [Vector3(-18.0, UF, -16.2), Vector3(6.6, UF, -17.2)]:
		_solid_cyl("BustPedestal", 0.8, 2.6, p + Vector3(0, 1.3, 0), m_cream, g)
		_part(_sphere(0.8, 12), m_bronze, Transform3D(Basis.from_scale(Vector3(0.85, 1.0, 0.9)), p + Vector3(0, 3.6, 0)))
		_part(_cyl(0.9, 0.9, 0.5, 12), m_bronze, Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.7)), p + Vector3(0, 2.95, 0)))
	var rope := _mat(Color(0.62, 0.06, 0.1), 0.7)
	for rr: Array in [[Vector3(-41.0, UF, -38.0), Vector3(-27.0, UF, -38.0)], [Vector3(-23.0, UF, -15.8), Vector3(-10.0, UF, -15.8)]]:
		var a2: Vector3 = rr[0]
		var b2: Vector3 = rr[1]
		var n2 := int(a2.distance_to(b2) / 2.6)
		for k in n2 + 1:
			var q := a2.lerp(b2, float(k) / float(n2))
			_part(_cyl(0.08, 1.6, -1.0, 6), m_gold, Transform3D(Basis.IDENTITY, q + Vector3.UP * 0.8))
			_part(_sphere(0.15, 6), m_gold, Transform3D(Basis.IDENTITY, q + Vector3.UP * 1.65))
		_tube("Rope", [a2 + Vector3.UP * 1.45, b2 + Vector3.UP * 1.45], 0.07, rope, g)
	# Gallery lights: warm panels down the room, picture lights over the
	# paintings, two lights.
	for x: float in [-44.0, -36.0, -28.0, -20.0, -12.0, -4.0, 4.0]:
		_pb(Vector3(x, CEIL - 0.3, -22.0), Vector3(3.0, 0.1, 1.2), m_lamp)
		_part(_cyl(0.06, 1.4, -1.0, 4), m_gold, Transform3D(Basis.IDENTITY, Vector3(x, CEIL - 1.0, -22.0)))
	for x: float in [-44.0, -33.5, -24.0]:
		_pb(Vector3(x, UF + 9.0, nz + 0.4), Vector3(3.0, 0.2, 0.3), m_lamp)
	_light("GalleryLight", Vector3(-34, UF + 8.0, -26), Color(1.0, 0.82, 0.58), 2.2, 32.0, g)
	_light("GalleryLight", Vector3(-6, UF + 8.0, -22), Color(1.0, 0.82, 0.58), 2.0, 30.0, g)
	_recovery("RecoverGallery", Vector3(-20, UF, -21.0), -PI * 0.5, g)


## A display case: wood plinth (solid), glass top (solid), books inside.
func _case(nm: String, base: Vector3, s: Vector3, g: Node) -> void:
	var ph := 1.2
	_bx(nm, base.x - s.x * 0.5, base.x + s.x * 0.5, base.y, base.y + ph, base.z - s.z * 0.5, base.z + s.z * 0.5, m_wood, g, "wood")
	var gl := _bx(nm + "Glass", base.x - s.x * 0.5 + 0.1, base.x + s.x * 0.5 - 0.1, base.y + ph, base.y + s.y, base.z - s.z * 0.5 + 0.1, base.z + s.z * 0.5 - 0.1, m_glass, g, "glass")
	(gl.get_node("Mesh") as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_pb(base + Vector3(0, s.y + 0.04, 0), Vector3(s.x, 0.08, s.z), m_gold)
	_books(base + Vector3(-s.x * 0.5 + 0.4, ph, 0), base + Vector3(s.x * 0.5 - 0.4, ph, 0), Vector3(0, 0, 1), 1.0, 0.6)


# ---------------------------------------------------------------- upstairs south
## The billiard room and Twain's study: the billiard table funbox (ramps
## at both ends, the cue a rail), the riverboat model, the writing desk.
func _south_rooms(g0: Node) -> void:
	var g := _group("BilliardRoom", g0)
	var pb := HX1 - WT
	_pb(Vector3(-20, UF + 0.02, 26.6), Vector3(57.6, 0.02, 24.2), m_gold)
	_pb(Vector3(-20, UF + 0.03, 26.6), Vector3(56.4, 0.02, 23.0), _mat(Color(0.08, 0.24, 0.17), 0.9))
	var th := 2.6
	_kicker("BilliardRampW", Vector3(-47, UF, 25), -PI * 0.5, 7.0, 10.0, th, m_wood, g, 0.0, "wood")
	_bx("BilliardTable", -40, -24, UF, UF + th, 20, 30, m_wood, g, "wood")
	_kicker("BilliardRampE", Vector3(-17, UF, 25), PI * 0.5, 7.0, 10.0, th, m_wood, g, 0.0, "wood")
	_pb(Vector3(-32, UF + th + 0.02, 25), Vector3(15.0, 0.04, 9.0), m_felt)
	for s: float in [-1.0, 1.0]:
		_pb(Vector3(-32, UF + th + 0.15, 25 + s * 4.75), Vector3(16.0, 0.3, 0.5), m_felt)
		_edge(Vector3(-40, UF + th, 25 + s * 5.0), Vector3(-24, UF + th, 25 + s * 5.0), Transform3D.IDENTITY, "CUSHION RAIL", g)
		for x: float in [-39.6, -32.0, -24.4]:
			_part(_cyl(0.5, 0.05, -1.0, 12), m_black, Transform3D(Basis.IDENTITY, Vector3(x, UF + th + 0.05, 25 + s * 4.4)))
	for x: float in [-39.0, -25.0]:
		for z: float in [21.0, 29.0]:
			_part(_cyl(0.7, th, 0.55, 10), m_wood, Transform3D(Basis.IDENTITY, Vector3(x, UF + th * 0.5, z)))
	# The balls: racked at the far end (solid), the cue ball, the cue (rail).
	var bi := 0
	for row in 3:
		for k in row + 1:
			var p := Vector3(-27.6 + float(row) * 1.5, UF + th + 0.8, 25.0 + (float(k) - float(row) * 0.5) * 1.7)
			var col: Color = [Color(0.9, 0.75, 0.1), Color(0.15, 0.25, 0.7), Color(0.8, 0.1, 0.1), Color(0.4, 0.1, 0.5), Color(0.9, 0.4, 0.1), Color(0.1, 0.45, 0.2)][bi % 6]
			_part(_sphere(0.8, 12), _mat(col, 0.2), Transform3D(Basis.IDENTITY, p))
			bi += 1
	_collider("BallRack", Vector3(-26.1, UF + th + 0.8, 25.0), Vector3(4.6, 1.6, 5.6), g)
	_part(_sphere(0.8, 12), _mat(Color(0.96, 0.95, 0.9), 0.2), Transform3D(Basis.IDENTITY, Vector3(-37.0, UF + th + 0.8, 23.0)))
	_stunt_rail("BilliardCue", "cue", "BILLIARD CUE", [Vector3(-39.0, UF + th + 0.35, 28.6), Vector3(-29.5, UF + th + 0.35, 21.6)], g, INF, false, m_wood_lt, 0.16)
	_label("BILLIARDS", Vector3(-32, UF + 9.5, HZ - WT - 0.1), Vector3(0, 0, -1), 80, Color(0.98, 0.85, 0.5), g)
	# The study (east end): the writing desk with the typewriter and the
	# fountain pen, the pipe rack, the riverboat model, bookcases.
	_bx("WritingDesk", -6, 6, UF, UF + 2.2, 31.0, 36.0, m_wood, g, "wood")
	_pb(Vector3(-2, UF + 2.9, 33.4), Vector3(3.4, 1.4, 2.8), m_black)
	_pb(Vector3(-2, UF + 3.7, 32.5), Vector3(3.0, 0.8, 0.2), _mat(Color(0.95, 0.92, 0.85), 0.8), Basis(Vector3.RIGHT, -0.3))
	_part(_cyl(0.18, 4.0, 0.12, 8), m_black, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(3.0, UF + 2.4, 33.0)))
	_part(_cyl(0.19, 0.6, -1.0, 8), m_gold, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(1.2, UF + 2.4, 33.0)))
	# The pipe, giant, on the desk's end.
	_part(_cyl(0.7, 1.6, 0.6, 12), m_wood, Transform3D(Basis.IDENTITY, Vector3(4.8, UF + 3.0, 35.0)))
	_part(_cyl(0.18, 3.0, 0.12, 8), m_black, Transform3D(Basis(Vector3.BACK, 1.2), Vector3(3.6, UF + 2.6, 35.0)))
	# The riverboat model on its stand: a white hull, two tall stacks, the
	# paddle wheel at the back, the pilot house.
	var rb := Vector3(-6, UF, 20)
	_bx("ModelStand", rb.x - 6, rb.x + 6, UF, UF + 1.6, rb.z - 2.0, rb.z + 2.0, m_wood, g, "wood")
	_pb(rb + Vector3(0, 2.2, 0), Vector3(11.0, 1.2, 3.4), m_cream)
	_pb(rb + Vector3(-0.5, 3.2, 0), Vector3(9.0, 0.8, 3.0), m_cream)
	_pb(rb + Vector3(-1.0, 4.0, 0), Vector3(6.0, 0.8, 2.6), m_cream)
	_pb(rb + Vector3(-1.4, 4.8, 0), Vector3(2.0, 0.8, 1.6), m_cream)
	for s: float in [-1.0, 1.0]:
		_part(_cyl(0.32, 4.4, -1.0, 10), m_black, Transform3D(Basis.IDENTITY, rb + Vector3(1.6, 6.2, s * 0.8)))
		_part(_cyl(0.5, 0.3, 0.3, 10), m_gold, Transform3D(Basis.IDENTITY, rb + Vector3(1.6, 8.5, s * 0.8)))
	_part(_cyl(1.6, 2.6, -1.0, 14), m_verm, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), rb + Vector3(6.2, 2.6, 0)))
	_label("SAM L. CLEMENS", rb + Vector3(0, 3.2, 1.55), Vector3(0, 0, 1), 36, Color(0.15, 0.12, 0.1), g)
	_bookcase(Vector3(pb - 0.6, UF, 16.0), Vector3(pb - 0.6, UF, 37.6), Vector3(-1, 0, 0), CEIL - 2.0)
	_light("BilliardLamp", Vector3(-32, UF + 7.0, 25.0), Color(1.0, 0.82, 0.55), 1.6, 26.0, g)
	_pb(Vector3(-32, UF + 6.5, 25.0), Vector3(10.0, 0.5, 2.2), m_lamp)


# ---------------------------------------------------------------- the roof
## Two steep slate gables side by side, ridges east-west (z -20 and 20,
## at 44): 42 degree slopes you wall-ride, ridge rails, the valley between
## them, tall chimneys, bargeboards and finials, a slate band pattern.
func _roof(g0: Node) -> void:
	var g := _group("Roof", g0)
	var ox := 1.6
	for zr: float in [-20.0, 20.0]:
		var za := zr - 20.0
		var zb := zr + 20.0
		var pts := PackedVector3Array([Vector3(HX0 - ox, RF, za), Vector3(HX1 + ox, RF, za), Vector3(HX0 - ox, RF, zb), Vector3(HX1 + ox, RF, zb), Vector3(HX0 - ox, RIDGE, zr), Vector3(HX1 + ox, RIDGE, zr)])
		_hull_body("Gable", pts, Transform3D.IDENTITY, m_slate, g, "concrete")
		# The gable walls (brick, inset under the roof's overhang).
		for x: float in [HX0 + 0.6, HX1 - 0.6]:
			var tri := PackedVector3Array([Vector3(x - 0.6, RF, za), Vector3(x + 0.6, RF, za), Vector3(x - 0.6, RF, zb), Vector3(x + 0.6, RF, zb), Vector3(x - 0.6, RIDGE - 0.6, zr), Vector3(x + 0.6, RIDGE - 0.6, zr)])
			_own(_mi("GableWall", _hull_mesh(tri), m_brick), g)
		# Bargeboards (cream with a vermilion edge) along the gable ends,
		# stick work and a big window in each.
		var slope := atan2(RIDGE - RF, 20.0)
		for x: float in [HX0 - ox - 0.1, HX1 + ox + 0.1]:
			for s: float in [-1.0, 1.0]:
				var mid := Vector3(x, (RF + RIDGE) * 0.5 - 0.4, zr + s * 10.0)
				var bb := Basis(Vector3.RIGHT, s * slope)
				_pb(mid, Vector3(0.3, 1.0, 27.4), m_cream, bb)
				_pb(mid + Vector3(signf(x) * 0.1, -0.55, 0), Vector3(0.2, 0.3, 27.4), m_verm, bb)
			var gw := Vector3(x + (0.5 if x > 0.0 else -0.5) * 0.0, RF + 6.5, zr)
			var nrm := Vector3(signf(x - (HX0 + HX1) * 0.5), 0, 0)
			_win(Vector3(HX0 if nrm.x < 0.0 else HX1, RF + 6.5, zr), nrm, 4.0, 6.0, m_win_g)
			for s: float in [-1.0, 1.0]:
				_pb(Vector3(HX0 - 0.15 if nrm.x < 0.0 else HX1 + 0.15, RF + 4.0, zr + s * 6.0), Vector3(0.2, 7.0, 0.5), m_wood, Basis(Vector3.RIGHT, s * 0.6))
			_pb(Vector3(HX0 - 0.15 if nrm.x < 0.0 else HX1 + 0.15, RF + 1.2, zr), Vector3(0.2, 0.5, 30.0), m_wood)
			var _gw := gw
		# Slate bands (vermilion slates) on both slopes, cresting on the ridge.
		var nrm_s := [Vector3(0, cos(slope), -sin(slope)), Vector3(0, cos(slope), sin(slope))]
		for k in 2:
			var nv: Vector3 = nrm_s[k]
			var dz := -1.0 if k == 0 else 1.0
			for t: float in [0.3, 0.62]:
				var y := lerpf(RF, RIDGE, t)
				var z := zr + dz * 20.0 * (1.0 - t)
				_pb(Vector3((HX0 + HX1) * 0.5, y, z) + nv * 0.06, Vector3(HX1 - HX0 + ox * 2.0, 0.05, 1.6), m_slate_red, Basis(Vector3.RIGHT, -dz * slope))
		var x2 := HX0 - ox
		while x2 <= HX1 + ox:
			_part(_cyl(0.06, 1.2, -1.0, 4), m_iron, Transform3D(Basis.IDENTITY, Vector3(x2, RIDGE + 0.9, zr)))
			_part(_sphere(0.16, 6), m_gold, Transform3D(Basis.IDENTITY, Vector3(x2, RIDGE + 1.5, zr)))
			x2 += 2.0
		_pb(Vector3((HX0 + HX1) * 0.5, RIDGE + 0.05, zr), Vector3(HX1 - HX0 + ox * 2.0, 0.3, 0.7), m_iron)
		_stunt_rail("Ridge%s" % ("N" if zr < 0.0 else "S"), "ridge_%s" % ("n" if zr < 0.0 else "s"), "ROOF RIDGE", [Vector3(HX0 - ox + 0.5, RIDGE + 0.32, zr), Vector3(HX1 + ox - 0.5, RIDGE + 0.32, zr)], g, INF, false, m_iron, 0.1)
		for x3: float in [HX0 - ox, HX1 + ox]:
			_part(_cyl(0.12, 4.0, 0.05, 8), m_iron, Transform3D(Basis.IDENTITY, Vector3(x3, RIDGE + 2.2, zr)))
	# The valley between the gables: a lead gutter you can run along.
	_pb(Vector3((HX0 + HX1) * 0.5, RF + 0.05, 0), Vector3(HX1 - HX0 + ox * 2.0, 0.1, 1.4), _mat(Color(0.4, 0.42, 0.44), 0.5, 0.6))
	# Chimneys (solid): tall, banded, with pots.
	for p: Vector3 in [Vector3(-44, 0, -31), Vector3(-44, 0, 31), Vector3(3, 0, -31), Vector3(3, 0, 31)]:
		_bx("Chimney", p.x - 2.0, p.x + 2.0, RF, 50.0, p.z - 1.6, p.z + 1.6, m_brick, g)
		_pb(Vector3(p.x, 47.0, p.z), Vector3(4.4, 0.5, 3.6), m_black)
		_pb(Vector3(p.x, 50.2, p.z), Vector3(4.6, 0.4, 3.8), m_stone)
		for s: float in [-1.0, 1.0]:
			_part(_cyl(0.5, 1.6, 0.4, 8), m_terracotta, Transform3D(Basis.IDENTITY, Vector3(p.x + s * 1.0, 51.2, p.z)))


# ---------------------------------------------------------------- the turret
## South-east of the house: a round brick tower with a slate cone, a
## spiral ramp round it (1.5 turns from the ground to 18), then a straight
## launch north at the roof's south slope.
func _turret(g0: Node) -> void:
	var g := _group("Turret", g0)
	_solid_cyl("Tower", T_R, 32.0, TC + Vector3(0, 16.0, 0), m_brick, g)
	_part(_cyl(T_R + 0.4, 12.0, 0.3, 24), m_slate, Transform3D(Basis.IDENTITY, TC + Vector3(0, 38.0, 0)))
	_part(_cyl(T_R + 0.8, 0.8, T_R + 0.8, 24), m_cream, Transform3D(Basis.IDENTITY, TC + Vector3(0, 32.2, 0)))
	_part(_cyl(0.15, 5.0, 0.04, 8), m_iron, Transform3D(Basis.IDENTITY, TC + Vector3(0, 46.0, 0)))
	for y: float in [8.0, 20.0, 30.0]:
		_part(_cyl(T_R + 0.08, 0.6, -1.0, 24), m_black if y < 25.0 else m_verm, Transform3D(Basis.IDENTITY, TC + Vector3(0, y, 0)))
	for i in 6:
		var a := TAU * float(i) / 6.0 + 0.3
		var n := Vector3(cos(a), 0, sin(a))
		_win(TC + n * T_R + Vector3.UP * 26.0, n, 2.0, 3.6)
	# The spiral: from angle 0 (east side, heading south) round 1.5 turns.
	var turns := 1.5
	var seg := 54
	var rc := (T_IN + T_OUT) * 0.5
	var w := T_OUT - T_IN
	var wall_pts: Array = []
	for i in seg:
		var a0 := TAU * turns * float(i) / float(seg)
		var a1 := TAU * turns * float(i + 1) / float(seg)
		var y0 := T_TOP * float(i) / float(seg)
		var y1 := T_TOP * float(i + 1) / float(seg)
		var p0 := TC + Vector3(cos(a0) * rc, y0, sin(a0) * rc)
		var p1 := TC + Vector3(cos(a1) * rc, y1, sin(a1) * rc)
		var d := p1 - p0
		var flat := Vector3(d.x, 0, d.z)
		var b := Basis.looking_at(flat.normalized(), Vector3.UP)
		b = b * Basis(Vector3.RIGHT, atan2(d.y, flat.length()))
		var under := 0.6 if y1 > 2.5 else maxf(y1, 0.3) + 0.1
		_solid_box("Spiral%d" % i, Vector3(w, under, d.length() + 0.45), Transform3D(b, (p0 + p1) * 0.5 - b.y * (under * 0.5)), m_stone, g, "concrete")
		# The outer parapet (solid, 1.2 tall).
		var o0 := TC + Vector3(cos(a0) * (T_OUT - 0.2), y0, sin(a0) * (T_OUT - 0.2))
		var o1 := TC + Vector3(cos(a1) * (T_OUT - 0.2), y1, sin(a1) * (T_OUT - 0.2))
		var od := o1 - o0
		var ob := Basis.looking_at(Vector3(od.x, 0, od.z).normalized(), Vector3.UP) * Basis(Vector3.RIGHT, atan2(od.y, Vector2(od.x, od.z).length()))
		_solid_box("SpiralWall%d" % i, Vector3(0.4, 1.2, od.length() + 0.3), Transform3D(ob, (o0 + o1) * 0.5 + Vector3.UP * 0.6), m_brick, g)
		_pb((o0 + o1) * 0.5 + Vector3.UP * 1.25, Vector3(0.6, 0.12, od.length() + 0.3), m_cream, ob)
		wall_pts.append(o0 + Vector3.UP * 1.45)
		if i == seg - 1:
			wall_pts.append(o1 + Vector3.UP * 1.45)
	_stunt_rail("TurretRail", "turret", "TURRET SPIRAL RAIL", wall_pts, g, INF, false, m_iron, 0.1)
	# The launch: straight on north off the top of the spiral, at the roof.
	var top := TC + Vector3(-rc, T_TOP, 0)
	_kicker("TurretLaunch", top + Vector3(0, 0, 0.3), 0.0, 6.0, w, 2.0, m_stone, g, 0.0, "concrete")
	for s: float in [-1.0, 1.0]:
		_solid_cyl("LaunchPost", 0.5, T_TOP, top + Vector3(s * (w * 0.5 - 0.6), -T_TOP * 0.5, -4.5), m_brick, g)
	_chevron_arrows(top + Vector3(0, 0.05, 6.0), Vector3(0, 0, -1), 3)
	_label("TO THE ROOF", TC + Vector3(T_OUT + 0.2, 2.2, -2.0), Vector3(1, 0, 0), 60, Color(0.98, 0.85, 0.5), g)


## Painted arrows on a ramp pointing along d.
func _chevron_arrows(at: Vector3, d: Vector3, n: int) -> void:
	var f := Vector3(d.x, 0, d.z).normalized()
	for i in n:
		var p := at - f * (float(i) * 2.4)
		for s: float in [-1.0, 1.0]:
			var dir := (f + Vector3.UP.cross(f) * s * 0.9).normalized()
			_pb(p + Vector3.UP.cross(f) * s * 0.8, Vector3(0.4, 0.03, 2.0), m_gold, Basis.looking_at(dir, Vector3.UP))


# ================================================================ the conservatory
## x 10..50, z -44.5..-4.5, on the terrace (floor 3). Glass walls to 9.5,
## a glass gable roof to 13.5 along z -24.5 (the ridge rail, T): ride it
## west and you pop into the galleries' east door. Inside: the tiled
## circuit round a dry fountain, tipped plant pots (launches), palms,
## benches. Doors: the library and the hall (west), the yard (east), the
## garden terrace (south).
func _conservatory(g0: Node) -> void:
	var g := _group("Conservatory", g0)
	_bx("ConsTerrace", CX0, CX1, 0, GF - 0.4, CZ0, CZ1 + 4.0, m_stone, g)
	_bx("ConsFloor", CX0, CX1, GF - 0.4, GF, CZ0, CZ1, m_ctile, g, "tile")
	_bx("ConsApron", CX0, CX1, GF - 0.4, GF, CZ1, CZ1 + 4.0, m_stone, g)
	# The garden slope south of it (missed roof transfers land here).
	_kicker("GardenSlope", Vector3((CX0 + CX1) * 0.5, 0, CZ1 + 20.5), 0.0, 16.5, CX1 - CX0, GF, m_lawn, g, 0.0, "grass")
	# The east door's ramp down to the carriage yard.
	_kicker("ConsEastRamp", Vector3(CX1 + 12.0, 0, -13.0), PI * 0.5, 12.0, 10.0, GF, m_stone, g, 0.0, "concrete")
	# Glass walls: white iron frames, panes (solid), the door openings.
	var gaps_e := [Vector4(-18, -8, GF, 8.5)]
	var gaps_s := [Vector4(24, 34, GF, 8.5)]
	_glass_wall("ConsN", true, CZ0 + 0.1, CX0, CX1, [], g)
	_glass_wall("ConsS", true, CZ1 - 0.1, CX0, CX1, gaps_s, g)
	_glass_wall("ConsE", false, CX1 - 0.1, CZ0, CZ1, gaps_e, g)
	# The gable end (east): a glass triangle.
	var tri := PackedVector3Array([Vector3(CX1 - 0.25, CWALL, CZ0), Vector3(CX1 + 0.05, CWALL, CZ0), Vector3(CX1 - 0.25, CWALL, CZ1), Vector3(CX1 + 0.05, CWALL, CZ1), Vector3(CX1 - 0.25, CTOP, CRZ), Vector3(CX1 + 0.05, CTOP, CRZ)])
	var gb := _hull_body("ConsGable", tri, Transform3D.IDENTITY, m_glass, g, "glass")
	(gb.get_node("Mesh") as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The roof: two glass slopes (solid), ribs, the ridge cap and cresting.
	var half := (CZ1 - CZ0) * 0.5
	var pitch := atan2(CTOP - CWALL, half)
	var sl := half / cos(pitch)
	for s: float in [-1.0, 1.0]:
		var c := Vector3((CX0 + CX1) * 0.5, (CWALL + CTOP) * 0.5, CRZ + s * half * 0.5)
		var b := Basis(Vector3.RIGHT, s * pitch)
		var pane := _solid_box("ConsRoof", Vector3(CX1 - CX0 + 1.0, 0.2, sl + 0.4), Transform3D(b, c), m_glass, g, "glass")
		(pane.get_node("Mesh") as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var x := CX0 + 2.0
		while x < CX1:
			_pb(c + Vector3(x - c.x, 0.14, 0), Vector3(0.18, 0.12, sl + 0.4), m_wiron, b)
			x += 4.0
		_pb(c + b.y * 0.12 + Vector3(0, 0, 0), Vector3(CX1 - CX0 + 1.0, 0.1, 0.16), m_wiron, b)
		_pb(Vector3((CX0 + CX1) * 0.5, CWALL + 0.1, CRZ + s * half), Vector3(CX1 - CX0 + 1.2, 0.4, 0.5), m_wiron)
	_pb(Vector3((CX0 + CX1) * 0.5, CTOP + 0.05, CRZ), Vector3(CX1 - CX0 + 1.0, 0.3, 0.6), m_wiron)
	var xc := CX0 + 1.0
	while xc <= CX1 + 1.0:
		_part(_cyl(0.05, 0.9, -1.0, 4), m_wiron, Transform3D(Basis.IDENTITY, Vector3(xc, CTOP + 0.6, CRZ)))
		_part(_sphere(0.14, 6), m_wiron, Transform3D(Basis.IDENTITY, Vector3(xc, CTOP + 1.05, CRZ)))
		xc += 1.5
	_part(_cyl(0.1, 2.4, 0.02, 8), m_wiron, Transform3D(Basis.IDENTITY, Vector3(CX1 + 0.6, CTOP + 1.2, CRZ)))
	_stunt_rail("ConsRidge", "cons_ridge", "CONSERVATORY RIDGE", [Vector3(CX1 + 1.8, CTOP + 0.4, CRZ), Vector3(CX0 + 2.5, CTOP + 0.4, CRZ)], g, INF, false, m_wiron, 0.1)
	# Inside: the dry fountain (a rim you can grind), tipped plant pots,
	# palms and ferns in beds, iron benches.
	var fc := Vector3(32, GF, -24.5)
	for i in 24:
		var a0 := TAU * float(i) / 24.0
		var a1 := TAU * float(i + 1) / 24.0
		_sector("ConsRim", fc, 4.2, 5.2, a0, a1, 0.0, 1.0, m_stone, g)
	_part(_cyl(4.2, 0.05, -1.0, 24), m_basin, Transform3D(Basis.IDENTITY, fc + Vector3(0, 0.03, 0)))
	_ring_lip("ConsFountainLip", "cons_fountain", "CONSERVATORY FOUNTAIN", fc + Vector3(0, 1.05, 0), 4.7, 32, g)
	_solid_cyl("ConsFountainCol", 0.6, 2.6, fc + Vector3(0, 1.3, 0), m_stone, g)
	_part(_cyl(1.6, 0.4, 1.8, 16), m_stone, Transform3D(Basis.IDENTITY, fc + Vector3(0, 2.8, 0)))
	for p: Array in [[Vector3(18, GF, -36), PI * 0.5 * 0.0 + 0.6], [Vector3(44, GF, -34), -2.3], [Vector3(20, GF, -12), 2.4], [Vector3(44, GF, -14), -0.8]]:
		var at: Vector3 = p[0]
		var yaw: float = p[1]
		_kicker("PotLaunch", at, yaw, 4.0, 4.0, 1.4, m_terracotta, g, 0.0, "concrete")
		var bq := Basis(Vector3.UP, yaw)
		_part(_cyl(1.8, 3.4, 1.4, 14), m_terracotta, Transform3D(bq * Basis(Vector3.RIGHT, PI * 0.5 - 0.35), at + bq * Vector3(0, 1.3, -5.6)))
		_collider("PotBody", at + bq * Vector3(0, 1.3, -5.6), Vector3(3.6, 2.6, 3.4), g, bq)
	for p: Vector3 in [Vector3(14, GF, -42), Vector3(46, GF, -42), Vector3(14, GF, -7), Vector3(46, GF, -7.5), Vector3(30, GF, -41), Vector3(30, GF, -8)]:
		_solid_cyl("PalmTub", 1.6, 1.6, p + Vector3(0, 0.8, 0), m_terracotta, g)
		_tree(p + Vector3(0, 1.6, 0), rng.randf_range(5.5, 6.5))
	for p: Vector3 in [Vector3(22, GF, -24.5), Vector3(42, GF, -24.5)]:
		_bench("ConsBench", p, PI * 0.5, g)
	_light("ConsLight", Vector3(22, 8.5, -24.5), Color(1.0, 0.82, 0.58), 1.4, 26.0, g)
	_light("ConsLight", Vector3(42, 8.5, -24.5), Color(1.0, 0.82, 0.58), 1.4, 26.0, g)
	for p: Vector3 in [Vector3(16, 8.5, -24.5), Vector3(28, 8.5, -24.5), Vector3(38, 8.5, -24.5), Vector3(48, 8.5, -24.5)]:
		_part(_sphere(0.5, 8), m_lamp, Transform3D(Basis.IDENTITY, p))
	_recovery("RecoverConservatory", Vector3(40, GF, -38), PI * 0.5, g)


## A glass wall along x (at z) or z (at x) from GF to the eaves: panes
## (solid, see-through), white iron frames, openings like _wall's.
func _glass_wall(nm: String, along_x: bool, at: float, from: float, to: float, gaps: Array, g: Node) -> void:
	var cuts: Array = [from, to]
	for gp: Vector4 in gaps:
		cuts.append(gp.x)
		cuts.append(gp.y)
	cuts.sort()
	var k := 0
	for i in cuts.size() - 1:
		var a: float = cuts[i]
		var b: float = cuts[i + 1]
		if b - a < 0.05:
			continue
		var mid := (a + b) * 0.5
		var y0 := GF
		for gp: Vector4 in gaps:
			if gp.x <= mid and mid <= gp.y:
				y0 = gp.w
		var c := Vector3(mid, (y0 + CWALL) * 0.5, at) if along_x else Vector3(at, (y0 + CWALL) * 0.5, mid)
		var size := Vector3(b - a, CWALL - y0, 0.2) if along_x else Vector3(0.2, CWALL - y0, b - a)
		var pane := _solid_box("%s%d" % [nm, k], size, Transform3D(Basis.IDENTITY, c), m_glass, g, "glass")
		(pane.get_node("Mesh") as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		k += 1
	# Frames: mullions every 2.5 m, transoms, a base course.
	var t := from
	while t <= to + 0.01:
		var p := Vector3(t, (GF + CWALL) * 0.5, at) if along_x else Vector3(at, (GF + CWALL) * 0.5, t)
		_pb(p, Vector3(0.18, CWALL - GF, 0.3) if along_x else Vector3(0.3, CWALL - GF, 0.18), m_wiron)
		t += 2.5
	for y: float in [GF + 0.5, GF + 4.0, CWALL - 0.1]:
		var p := Vector3((from + to) * 0.5, y, at) if along_x else Vector3(at, y, (from + to) * 0.5)
		var ln := to - from
		var sz := Vector3(ln, 0.2 if y > GF + 1.0 else 1.0, 0.32) if along_x else Vector3(0.32, 0.2 if y > GF + 1.0 else 1.0, ln)
		if y < GF + 1.0:
			# (no base course across the doors)
			var cut_from := from
			for gp: Vector4 in gaps:
				var p0 := Vector3((cut_from + gp.x) * 0.5, y, at) if along_x else Vector3(at, y, (cut_from + gp.x) * 0.5)
				_pb(p0, Vector3(gp.x - cut_from, 1.0, 0.32) if along_x else Vector3(0.32, 1.0, gp.x - cut_from), m_wiron)
				cut_from = gp.y
			var p1 := Vector3((cut_from + to) * 0.5, y, at) if along_x else Vector3(at, y, (cut_from + to) * 0.5)
			_pb(p1, Vector3(to - cut_from, 1.0, 0.32) if along_x else Vector3(0.32, 1.0, to - cut_from), m_wiron)
			continue
		_pb(p, sz, m_wiron)


# ================================================================ the yard
func _yard(g0: Node) -> void:
	var g := _group("Yard", g0)
	# A horse trough (its edge a low rail), the pump, hay bales.
	_bx("Trough", 54, 66, 0, 1.4, -62, -59, m_wood, g, "wood")
	_pb(Vector3(60, 1.2, -60.5), Vector3(11.4, 0.05, 2.4), _mat(Color(0.3, 0.45, 0.5), 0.1, 0.2))
	_stunt_rail("TroughRail", "trough", "HORSE TROUGH", [Vector3(54.4, 1.55, -59.2), Vector3(65.6, 1.55, -59.2)], g, INF, false, m_wood, 0.1)
	_solid_cyl("Pump", 0.4, 3.2, Vector3(67.5, 1.6, -60.5), m_iron, g)
	for p: Vector3 in [Vector3(56, 0, -76), Vector3(60, 0, -78), Vector3(56, 2.2, -77)]:
		_bx("HayBale", p.x - 2.0, p.x + 2.0, p.y, p.y + 2.2, p.z - 1.4, p.z + 1.4, m_hay, g, "grass")
	_kicker("BaleRamp", Vector3(62, 0, -66), 0.0, 6.0, 4.0, 2.0, m_hay, g, 0.0, "grass")
	_lamp_post(Vector3(68, 0, -20), g, false)
	_recovery("RecoverYard", Vector3(61, 0, -46), PI, g)


# ================================================================ the carriage house
## The barn (x 72..120, z -84..-48: the arched doorway west, the ramp
## insert up to the hay loft, the loft launch out of the hay door, the
## rear door to the parking) and the coach shed (z -48..-24: the antique
## carriage, the tack room; its roof parapet rail and the return chute).
func _carriage_house(g0: Node) -> void:
	var g := _group("CarriageHouse", g0)
	var wt := 1.0
	var plank := _tex_mat(Color(0.5, 0.3, 0.2), "planks", 0.2, 0.8)
	_bx("BarnFloor", KX0, KX1, -0.4, 0.04, KZ0, KZ1, plank, g, "wood")
	# The barn's walls (eaves 21.4) with the arched doorway, the rear door,
	# the door to the coach shed and the hay door over its roof.
	_wall("BarnW", false, KX0 + wt * 0.5, KZ0, KZM, 0, BARN_EAVE, wt, [Vector4(-82, -64, 0, 11.0)], m_brick, g, null, m_wood_lt)
	_wall("BarnN", true, KZ0 + wt * 0.5, KX0, KX1, 0, BARN_EAVE, wt, [Vector4(107, 119, 0, 9.0)], m_brick, g, null, m_wood_lt)
	_wall("BarnE", false, KX1 - wt * 0.5, KZ0, KZM, 0, BARN_EAVE, wt, [], m_brick, g, m_wood_lt, null)
	_wall("BarnS", true, KZM, KX0, KX1, 0, BARN_EAVE, wt, [Vector4(80, 92, 0, 8.0), Vector4(100, 116, LOFT, 23.0)], m_brick, g, m_wood_lt, m_wood_lt)
	# The barn roof: a gable along z (ridge at x 96), gable walls N and S.
	var rx := (KX0 + KX1) * 0.5
	var pts := PackedVector3Array([Vector3(KX0 - 1.2, BARN_EAVE, KZ0 - 1.2), Vector3(KX0 - 1.2, BARN_EAVE, KZM + 1.2), Vector3(KX1 + 1.2, BARN_EAVE, KZ0 - 1.2), Vector3(KX1 + 1.2, BARN_EAVE, KZM + 1.2), Vector3(rx, BARN_RIDGE, KZ0 - 1.2), Vector3(rx, BARN_RIDGE, KZM + 1.2)])
	_hull_body("BarnRoof", pts, Transform3D.IDENTITY, m_slate, g)
	for z: float in [KZ0 + 0.5, KZM]:
		var tri := PackedVector3Array([Vector3(KX0, BARN_EAVE, z - 0.5), Vector3(KX1, BARN_EAVE, z - 0.5), Vector3(KX0, BARN_EAVE, z + 0.5), Vector3(KX1, BARN_EAVE, z + 0.5), Vector3(rx, BARN_RIDGE - 0.4, z - 0.5), Vector3(rx, BARN_RIDGE - 0.4, z + 0.5)])
		_hull_body("BarnGable", tri, Transform3D.IDENTITY, m_brick, g)
	# (Below the gable's lowest edge at the hay door: the gable meets the
	# wall top at the eaves; the hay door opening runs to 23 inside it.)
	_bx("HayDoorHead", 99.0, 117.0, 23.0, 24.0, KZM - 0.6, KZM + 0.6, m_wood, g, "wood")
	_pb(Vector3(rx, BARN_RIDGE + 2.0, (KZ0 + KZM) * 0.5), Vector3(5.0, 4.0, 5.0), m_cream)
	_part(_cyl(3.4, 2.6, 0.2, 4), m_slate, Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(rx, BARN_RIDGE + 5.3, (KZ0 + KZM) * 0.5)))
	_part(_cyl(0.08, 2.4, -1.0, 4), m_iron, Transform3D(Basis.IDENTITY, Vector3(rx, BARN_RIDGE + 7.4, (KZ0 + KZM) * 0.5)))
	_pb(Vector3(rx + 0.8, BARN_RIDGE + 8.0, (KZ0 + KZM) * 0.5), Vector3(1.8, 0.8, 0.08), m_iron)
	# The ceiling inside under the barn roof (the roof's underside shows).
	# The hay loft (12.5) over the east part, the notch where the ramp
	# arrives; the ramp insert from the arched doorway up to it.
	_bx("Loft1", 106, KX1 - wt, LOFT - 0.6, LOFT, KZ0 + wt, -72, plank, g, "wood")
	_bx("Loft2", 100, KX1 - wt, LOFT - 0.6, LOFT, -72, KZM - 0.5, plank, g, "wood")
	_kicker("RampInsert", Vector3(KX0 + 2.0, 0, -77.5), -PI * 0.5, 32.0, 10.0, LOFT, plank, g, 0.0, "wood")
	for k in 16:
		var x := KX0 + 3.0 + float(k) * 2.0
		_pb(Vector3(x, (x - KX0 - 2.0) / 32.0 * LOFT + 0.05, -77.5), Vector3(0.3, 0.06, 10.0), m_wood, Basis(Vector3.BACK, atan2(LOFT, 32.0)))
	for x: float in [104.0, 116.0]:
		for z: float in [-66.0, -56.0]:
			_solid_cyl("LoftPost", 0.5, LOFT - 0.6, Vector3(x, (LOFT - 0.6) * 0.5, z), m_wood, g)
	_solid_cyl("LoftPost", 0.5, LOFT - 0.6, Vector3(100.6, (LOFT - 0.6) * 0.5, -60.0), m_wood, g)
	# The K railing along the loft's open west edge (solid low, a rail on top).
	_balustrade("LoftRailing", Vector3(100.3, LOFT, -71.6), Vector3(100.3, LOFT, KZM - 1.0), 1.1, g, m_wood_lt)
	_stunt_rail("LoftRail", "loft_rail", "HAY LOFT RAILING", [Vector3(100.3, LOFT + 1.3, -71.4), Vector3(100.3, LOFT + 1.3, KZM - 1.2)], g, INF, false, m_wood, 0.12)
	# The loft launch: a wedge pointing south out of the hay door.
	_kicker("LoftLaunch", Vector3(110, LOFT, -58.0), PI, 6.0, 10.0, 1.5, m_hay, g, 0.0, "grass")
	_chevron_arrows(Vector3(110, LOFT + 0.05, -60.0), Vector3(0, 0, 1), 2)
	# Hay bales on the loft (out of the line), hay on the floor below.
	for p: Vector3 in [Vector3(116, LOFT, -80), Vector3(112, LOFT, -80), Vector3(116, LOFT + 2.2, -80), Vector3(117, LOFT, -70)]:
		_bx("LoftBale", p.x - 2.0, p.x + 2.0, p.y, p.y + 2.2, p.z - 1.4, p.z + 1.4, m_hay, g, "grass")
	for i in 14:
		_pb(Vector3(rng.randf_range(102, 118), LOFT + 0.03, rng.randf_range(-82, -50)), Vector3(rng.randf_range(1.0, 3.0), 0.04, rng.randf_range(1.0, 3.0)), m_hay, Basis(Vector3.UP, rng.randf() * TAU))
	# Lanterns, a light; tools on the walls; a cart wheel.
	_light("BarnLight", Vector3(88, 10.0, -64), Color(1.0, 0.78, 0.5), 2.6, 40.0, g)
	_light("LoftLight", Vector3(110, LOFT + 5.0, -66), Color(1.0, 0.76, 0.46), 1.8, 28.0, g)
	for p: Vector3 in [Vector3(KX0 + 1.1, 7.0, -58), Vector3(KX1 - 1.1, 7.0, -66), Vector3(100, 7.0, KZ0 + 1.1)]:
		_part(_cyl(0.4, 1.0, 0.3, 6), m_lamp, Transform3D(Basis.IDENTITY, p))
	_part(_cyl(2.4, 0.4, -1.0, 16), m_wood, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(KX1 - 1.3, 2.6, -76)))
	_label("CARRIAGE HOUSE", Vector3(KX0 - 0.6, 15.5, -73), Vector3(-1, 0, 0), 110, Color(0.98, 0.88, 0.6), g)
	# The arched doorway: cream voussoirs round the opening, a keystone.
	for i in 15:
		var a := PI * float(i) / 14.0
		var vp := Vector3(KX0 - 0.15, 2.0 + sin(a) * 9.6, -73.0 + cos(a) * 9.6)
		_pb(vp, Vector3(0.5, 1.2, 1.9), m_cream if i % 2 == 0 else m_stone, Basis(Vector3.RIGHT, -a + PI * 0.5))
	_pb(Vector3(KX0 - 0.3, 11.9, -73.0), Vector3(0.6, 1.8, 1.4), m_stone)
	for s: float in [-1.0, 1.0]:
		_pb(Vector3(KX0 - 0.15, 1.0, -73.0 + s * 9.6), Vector3(0.5, 2.0, 1.9), m_stone)
	# Inside: stalls along the west wall, hanging lanterns, tools, a wagon.
	for z: float in [-62.0, -56.0, -50.0]:
		_bx("StallWall", KX0 + 1.0, KX0 + 6.0, 0, 2.6, z - 0.2, z + 0.2, m_wood_lt, g, "wood")
		_pb(Vector3(KX0 + 3.5, 2.75, z), Vector3(5.0, 0.3, 0.6), m_wood)
	for p: Vector3 in [Vector3(84, 0, -74), Vector3(94, 0, -66), Vector3(84, 0, -54), Vector3(110, LOFT, -64), Vector3(110, LOFT, -76)]:
		var top := BARN_EAVE if p.y < 1.0 else BARN_EAVE + 2.0
		var ly := 9.5 if p.y < 1.0 else LOFT + 6.0
		_part(_cyl(0.04, top - ly, -1.0, 4), m_iron, Transform3D(Basis.IDENTITY, Vector3(p.x, (top + ly) * 0.5, p.z)))
		_part(_cyl(0.45, 1.1, 0.35, 6), m_lamp, Transform3D(Basis.IDENTITY, Vector3(p.x, ly - 0.5, p.z)))
		_part(_cyl(0.5, 0.15, 0.2, 6), m_iron, Transform3D(Basis.IDENTITY, Vector3(p.x, ly + 0.1, p.z)))
	for k in 5:
		_pb(Vector3(KX1 - 1.15, 3.0, -82.0 + float(k) * 1.4), Vector3(0.12, 4.0, 0.12), m_wood_lt, Basis(Vector3.RIGHT, 0.15))
	_bx("HayWagon", 94.0, 102.0, 0.9, 2.6, -54.6, -49.4, m_wood_lt, g, "wood")
	_pb(Vector3(98.0, 3.6, -52.0), Vector3(7.4, 2.0, 4.8), m_hay)
	for x: float in [95.0, 101.0]:
		for z: float in [-55.0, -49.0]:
			_part(_cyl(1.1, 0.3, -1.0, 14), m_verm, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 1.1, z)))
	for p: Vector3 in [Vector3(KX0, 15.0, -56), Vector3(KX0, 15.0, -52)]:
		_win(p, Vector3(-1, 0, 0), 2.4, 4.0)
	for x: float in [78.0, 88.0, 98.0]:
		_win(Vector3(x, 15.0, KZ0), Vector3(0, 0, -1), 2.4, 4.0)
	_coach_shed(g, plank)
	_recovery("RecoverBarn", Vector3(86, 0, -60), PI, g)


func _coach_shed(g: Node, plank: Material) -> void:
	var wt := 1.0
	var top := 12.5
	_wall("ShedW", false, KX0 + wt * 0.5, KZM, KZ1, 0, top, wt, [Vector4(-44, -28, 0, 9.0)], m_brick, g, null, m_wood_lt)
	_wall("ShedE", false, KX1 - wt * 0.5, KZM, KZ1, 0, top, wt, [], m_brick, g, m_wood_lt, null)
	_wall("ShedS", true, KZ1 - wt * 0.5, KX0, KX1, 0, top, wt, [Vector4(100, 112, 0, 8.0)], m_brick, g, m_wood_lt, null)
	_bx("ShedRoof", KX0, KX1, top - 0.6, top, KZM + 0.5, KZ1, m_stone, g)
	# Parapets round the roof (1.4), the south one the transfer rail.
	_bx("ParapetW", KX0, KX0 + 1.0, top, top + 1.4, KZM + 0.5, KZ1, m_brick, g)
	_bx("ParapetE", KX1 - 1.0, KX1, top, top + 1.4, KZM + 0.5, -34.0, m_brick, g)
	_bx("ParapetS", KX0, KX1, top, top + 1.4, KZ1 - 1.0, KZ1, m_brick, g)
	for p: Array in [[Vector3((KX0 + KX1) * 0.5, top + 1.5, KZ1 - 0.5), Vector3(KX1 - KX0 + 0.2, 0.2, 1.3)], [Vector3(KX0 + 0.5, top + 1.5, (KZM + KZ1) * 0.5), Vector3(1.3, 0.2, KZ1 - KZM)], [Vector3(KX1 - 0.5, top + 1.5, (KZM + 0.5 - 34.0) * 0.5), Vector3(1.3, 0.2, -34.0 - KZM - 0.5)]]:
		_pb(p[0], p[1], m_stone)
	_stunt_rail("ParapetRail", "parapet", "ROOF PARAPET", [Vector3(KX1 - 0.6, top + 1.62, KZ1 - 0.5), Vector3(KX0 + 0.5, top + 1.62, KZ1 - 0.5)], g, INF, false, m_stone, 0.1)
	_pb(Vector3((KX0 + KX1) * 0.5, top - 3.0, KZ1 + 0.06), Vector3(KX1 - KX0, 0.5, 0.12), m_verm)
	_pb(Vector3((KX0 + KX1) * 0.5, top - 3.6, KZ1 + 0.06), Vector3(KX1 - KX0, 0.4, 0.12), m_black)
	# The return chute: down the east side from the roof to the ground
	# (drivable both ways).
	_kicker("ReturnChute", Vector3(KX1 + 4.0, 0, -68.0), PI, 32.0, 8.0, top, m_stone, g, 0.0, "concrete")
	_bx("ChuteLanding", KX1, KX1 + 8.0, top - 0.6, top, -36.0, KZ1, m_stone, g)
	_balustrade("ChuteLandingRail", Vector3(KX1 + 7.8, top, -36.0), Vector3(KX1 + 7.8, top, KZ1), 1.1, g, m_stone)
	_balustrade("ChuteLandingRailS", Vector3(KX1, top, KZ1 - 0.2), Vector3(KX1 + 8.0, top, KZ1 - 0.2), 1.1, g, m_stone)
	# (The east parapet has a gap where the chute lands on the roof.)
	# The antique carriage: up its entry ramp, through the cabin (laptop 1 on
	# the shelf), down the rear ramp.
	var cz := -36.0
	var fl := 2.4
	_kicker("CarriageEntry", Vector3(74.0, 0, cz), -PI * 0.5, 6.0, 5.0, fl, plank, g, 0.0, "wood")
	_kicker("CarriageExit", Vector3(100.0, 0, cz), PI * 0.5, 6.0, 5.0, fl, plank, g, 0.0, "wood")
	var body := _mat(Color(0.1, 0.3, 0.2), 0.35, 0.3)
	_bx("CarriageFloor", 80, 94, fl - 0.4, fl, cz - 4.0, cz + 4.0, m_wood, g, "wood")
	_bx("CarriageRoof", 80, 94, 6.2, 6.8, cz - 4.0, cz + 4.0, body, g, "wood")
	_pb(Vector3(87, 6.85, cz), Vector3(14.4, 0.2, 8.4), m_gold)
	_pb(Vector3(87, 7.2, cz), Vector3(10.0, 0.5, 6.0), m_black)
	_pb(Vector3(87, fl - 0.55, cz), Vector3(14.2, 0.3, 8.2), _mat(Color(0.9, 0.7, 0.2), 0.5, 0.3))
	for x: float in [80.4, 93.6]:
		for k: float in [-1.0, 1.0]:
			_part(_cyl(0.35, 0.9, 0.3, 6), m_lamp, Transform3D(Basis.IDENTITY, Vector3(x, 5.6, cz + k * 4.3)))
	for s: float in [-1.0, 1.0]:
		_bx("CarriageSide", 80, 94, fl, 6.2, cz + s * 3.6 - 0.4, cz + s * 3.6 + 0.4, body, g, "wood")
		_pb(Vector3(87, 4.6, cz + s * 4.05), Vector3(7.0, 2.4, 0.1), _mat(Color(0.95, 0.75, 0.4), 0.2, 0.0, 0.8))
		_pb(Vector3(87, 3.2, cz + s * 4.08), Vector3(13.6, 0.2, 0.1), m_gold)
		for x: float in [82.0, 92.0]:
			_part(_cyl(2.0 if x > 85.0 else 1.6, 0.3, -1.0, 20), m_verm, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 2.0 if x > 85.0 else 1.6, cz + s * 4.5)))
			_part(_cyl(0.4, 0.5, -1.0, 8), m_gold, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 2.0 if x > 85.0 else 1.6, cz + s * 4.6)))
	for x: float in [80.0, 94.0]:
		for s: float in [-1.0, 1.0]:
			_bx("CarriageEnd", x - 0.4, x + 0.4, fl, 6.2, cz + s * 2.6 - 0.6, cz + s * 2.6 + 0.6, body, g, "wood")
		_bx("CarriageLintel", x - 0.4, x + 0.4, 5.6, 6.2, cz - 2.0, cz + 2.0, body, g, "wood")
	_bx("LaptopShelf", 84, 90, fl, fl + 0.6, cz - 3.2, cz - 2.2, m_wood_lt, g, "wood")
	_pb(Vector3(87, fl + 1.0, cz + 2.8), Vector3(10.0, 1.4, 1.0), m_red)
	_own(_mi("CarriageLamp", _box(Vector3(1.0, 0.2, 1.0)), m_lamp, Transform3D(Basis.IDENTITY, Vector3(87, 6.1, cz))), g)
	# The tack room (east): saddle racks (low rails), harness on hooks.
	for k in 3:
		var z := -44.0 + float(k) * 6.0
		var a := Vector3(104, 1.8, z)
		var b := Vector3(114, 1.8, z)
		_stunt_rail("SaddleRack%d" % k, "saddle_%d" % k, "SADDLE RACK", [a, b], g, 0.0, false, m_wood, 0.18)
		for x: float in [105.0, 109.0, 113.0]:
			_part(_sphere(1.0, 10), _mat(Color(0.45, 0.22, 0.1), 0.5), Transform3D(Basis.from_scale(Vector3(0.9, 0.5, 1.2)), Vector3(x, 2.2, z)))
	for z: float in [-46.0, -40.0, -34.0, -28.0]:
		_part(_cyl(1.2, 0.2, -1.0, 16), _mat(Color(0.25, 0.14, 0.08), 0.6), Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(KX1 - 1.2, 5.0, z)))
	_label("TACK ROOM", Vector3(KX1 - 1.1, 8.0, -36), Vector3(-1, 0, 0), 60, Color(0.98, 0.88, 0.6), g)
	_light("ShedLight", Vector3(96, 9.0, -36), Color(1.0, 0.78, 0.5), 2.2, 34.0, g)
	_coffers(Rect2(KX0 + 1.0, KZM + 0.5, KX1 - KX0 - 2.0, KZ1 - KZM - 1.5), top - 0.62)
	for x: float in [80.0, 90.0, 110.0]:
		_win(Vector3(x, 7.0, KZ1), Vector3(0, 0, 1), 2.4, 4.0)
	_recovery("RecoverShedRoof", Vector3(96, top, -36), PI * 0.5, g)


# ================================================================ parking
func _parking(g0: Node) -> void:
	var g := _group("Parking", g0)
	var white := _mat(Color(0.94, 0.94, 0.9), 0.6)
	# Stall lines along the north edge and down the middle.
	var x := -40.0
	while x < 136.0:
		_pb(Vector3(x, 0.06, -118.0), Vector3(0.3, 0.02, 9.0), white)
		x += 6.0
	_pb(Vector3(48, 0.06, -100.0), Vector3(176, 0.02, 0.3), _mat(Color(1.0, 0.8, 0.2), 0.6))
	# Parked cars (toy-scale) in the stalls (solid scenery).
	var cols := [Color(0.8, 0.15, 0.12), Color(0.15, 0.3, 0.7), Color(0.9, 0.85, 0.75), Color(0.2, 0.5, 0.3), Color(0.95, 0.75, 0.2), Color(0.35, 0.35, 0.38)]
	for i in 12:
		if i == 3 or i == 8:
			continue
		var cx := -34.0 + float(i) * 14.0
		_parked_car(Vector3(cx, 0, -118.5), cols[i % cols.size()], g, i)
	_rgs_cars_flush(g)
	# Two tour buses end to end, roof rails along their roofs (laptop 3 on
	# the second), and the dumpster ascent at the first one's west end.
	_bus("BusA", Vector3(18, 0, -107), "bus_a", g)
	_bus("BusB", Vector3(68, 0, -107), "bus_b", g)
	_bx("Dumpster", -10, -2, 0, 4.0, -110, -104, _mat(Color(0.12, 0.32, 0.2), 0.5, 0.4), g, "metal")
	_kicker("DumpsterLid", Vector3(-18, 0, -107), -PI * 0.5, 8.0, 6.0, 4.0, _mat(Color(0.14, 0.36, 0.22), 0.5, 0.4), g, 0.0, "metal")
	_label("RECYCLING", Vector3(-6, 2.2, -103.9), Vector3(0, 0, 1), 50, Color(0.9, 0.9, 0.85), g)
	# Speed bumps across the drive (marked), lamp posts.
	for bx: float in [-20.0, 40.0, 100.0]:
		_curb("SpeedBump", Vector3(bx, 0, -93.0), 0.0, Vector3(1.6, 0.45, 12.0), _mat(Color(0.95, 0.75, 0.15), 0.6), g, 0.6)
	for p: Vector3 in [Vector3(-30, 0, -100), Vector3(46, 0, -100), Vector3(120, 0, -100)]:
		_lamp_post(p, g, absf(p.x - 46.0) < 1.0)
	_label("MUSEUM PARKING", Vector3(-42, 3.0, -92), Vector3(1, 0, 0), 70, Color(0.98, 0.9, 0.7), g)
	_recovery("RecoverParking", Vector3(40, 0, -94), PI * 0.5, g)


## (Oct 23, Rauel: "could we just put rails on the nicer model cars and use
## them? ... most of the cars ... seem to be just decorative".) Rgsdev's
## sedan in the car's colour, solid to its roof now, with a roof rack whose
## bars grind (arena_kit _rgs_car).
func _parked_car(p: Vector3, col: Color, g: Node, i := 0) -> void:
	_bx("ParkedCar", p.x - 2.4, p.x + 2.4, 0.6, 2.8, p.z - 5.0, p.z + 5.0, null, g, "metal").get_node("Mesh").free()
	_solid_box("ParkedCarCab", Vector3(4.2, 1.6, 4.6), Transform3D(Basis.IDENTITY, p + Vector3(0, 3.6, 0.7)), null, g, "metal").get_node("Mesh").free()
	_rgs_car("ParkedCar%d" % i, p, 0.0, i, Vector3(4.8, 4.45, 10.0), col, g, true, "twain_car_%d" % i)


## A tour bus along x (solid), its roof at 8.4 with rails on both edges.
func _bus(nm: String, c: Vector3, rail_id: String, g: Node) -> void:
	var L := 34.0
	var W := 7.0
	var H := 8.4
	var paint := _mat(Color(0.86, 0.22, 0.14), 0.4, 0.2)
	_bx(nm, c.x - L * 0.5, c.x + L * 0.5, 1.2, H, c.z - W * 0.5, c.z + W * 0.5, paint, g, "metal")
	_pb(c + Vector3(0, 0.9, 0), Vector3(L - 4.0, 0.6, W - 1.0), m_black)
	for s: float in [-1.0, 1.0]:
		_pb(c + Vector3(0, 5.6, s * (W * 0.5 + 0.03)), Vector3(L - 3.0, 2.4, 0.06), _mat(Color(0.2, 0.26, 0.32), 0.1, 0.5))
		_pb(c + Vector3(0, 3.2, s * (W * 0.5 + 0.04)), Vector3(L, 0.5, 0.06), m_cream)
		for x: float in [-11.0, 10.0]:
			_part(_cyl(1.3, 1.0, -1.0, 14), m_black, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), c + Vector3(x, 1.3, s * (W * 0.5 - 0.3))))
		var a := c + Vector3(-L * 0.5 + 1.0, H + 0.8, s * (W * 0.5 - 0.5))
		var b := c + Vector3(L * 0.5 - 1.0, H + 0.8, s * (W * 0.5 - 0.5))
		_stunt_rail(nm + ("RailN" if s < 0.0 else "RailS"), rail_id + ("_n" if s < 0.0 else "_s"), "TOUR BUS ROOF RAIL", [a, b], g, H, false, m_iron, 0.1)
	_pb(c + Vector3(L * 0.5 + 0.03, 5.6, 0), Vector3(0.06, 3.0, W - 1.0), _mat(Color(0.2, 0.26, 0.32), 0.1, 0.5))
	_label("NOOK FARM TOURS", c + Vector3(0, 7.5, W * 0.5 + 0.08), Vector3(0, 0, 1), 90, Color(0.98, 0.92, 0.75), g)
	_label("NOOK FARM TOURS", c + Vector3(0, 7.5, -W * 0.5 - 0.08), Vector3(0, 0, -1), 90, Color(0.98, 0.92, 0.75), g)


# ================================================================ the gardens
func _gardens(g0: Node) -> void:
	var g := _group("Gardens", g0)
	# The servants' yard: a clothesline (a rail), wash tubs, a woodpile.
	_solid_cyl("LinePost", 0.25, 6.0, Vector3(-36, 3.0, 58), m_wood, g)
	_solid_cyl("LinePost", 0.25, 6.0, Vector3(-36, 3.0, 76), m_wood, g)
	_stunt_rail("Clothesline", "clothesline", "CLOTHESLINE", [Vector3(-36, 5.6, 58.6), Vector3(-36, 5.6, 75.4)], g, INF, false, _mat(Color(0.9, 0.9, 0.85), 0.8), 0.05)
	for k in 5:
		_pb(Vector3(-36, 4.4, 60.5 + float(k) * 3.2), Vector3(0.05, 2.0, 2.4), _mat([Color(0.95, 0.95, 0.9), Color(0.6, 0.75, 0.9), Color(0.9, 0.5, 0.45)][k % 3], 0.9))
	_solid_cyl("WashTub", 1.4, 1.2, Vector3(-30, 0.6, 66), _mat(Color(0.6, 0.62, 0.64), 0.4, 0.6), g)
	_kicker("Woodpile", Vector3(-24, 0, 78), 0.0, 6.0, 5.0, 2.0, m_wood_lt, g, 0.0, "wood")
	# Rose beds along the garden walk, benches, a lamp, urns.
	for x: float in [56.0, 76.0, 96.0, 116.0]:
		for s: float in [-1.0, 1.0]:
			var z := 21.5 + s * 6.0
			_bx("RoseBed", x - 6.0, x + 6.0, 0, 0.6, z - 1.2, z + 1.2, m_brick_dark, g)
			for k in 8:
				_part(_sphere(1.0, 6), _mat(Color(0.86, 0.15, 0.22) if k % 3 else Color(0.98, 0.8, 0.85), 0.8), Transform3D(Basis.from_scale(Vector3.ONE * 0.55), Vector3(x - 5.2 + float(k) * 1.5, 0.95, z)))
				_pb(Vector3(x - 5.2 + float(k) * 1.5, 0.7, z), Vector3(1.3, 0.4, 1.8), m_hedge)
	for p: Vector3 in [Vector3(30, 0, 30), Vector3(60, 0, 34), Vector3(126, 0, 40)]:
		_bench("GardenBench", p, 0.0, g, "garden_bench_%d" % int(p.x))
	_lamp_post(Vector3(44, 0, 16), g, true)
	for p: Vector3 in [Vector3(20, 0, 90), Vector3(60, 0, 80), Vector3(80, 0, 96), Vector3(120, 0, 84), Vector3(130, 0, 60), Vector3(-56, 0, 84),
			Vector3(126, 0, 0), Vector3(132, 0, -40), Vector3(54, 0, 60), Vector3(28, 0, 100)]:
		_tree(p, rng.randf_range(15.0, 21.0), g)
	for i in 40:
		var p := Vector3(rng.randf_range(-60, 136), 0, rng.randf_range(28, 98))
		if p.distance_to(TC) < 18.0 or (p.x > -46.0 and p.x < 22.0 and p.z > 70.0) or (p.x > 80.0 and p.x < 128.0 and p.z > 30.0 and p.z < 62.0) or absf(p.x - 43.5) < 5.0 or absf(p.z - 21.5) < 9.0:
			continue
		_bush_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(2.5, 4.5)), p))
	_recovery("RecoverGarden", Vector3(-16, 0, 62), PI * 0.5, g)
	_recovery("RecoverGardenE", Vector3(70, 0, 22), PI * 0.5, g)


## The hedge maze (x -46..22, z 74..98): clipped hedges with rigid edging
## on the long runs, wide corridors, openings on every side.
func _maze(g0: Node) -> void:
	var g := _group("Maze", g0)
	var h := 2.4
	var w := 1.6
	var x0 := -46.0
	var x1 := 22.0
	var z0 := 74.0
	var z1 := 98.0
	# Outer walls with gaps (N at x -30 and 6, S at x -12, W at z 86, E at z 80).
	_hedge("MazeN1", Vector3(x0, 0, z0), Vector3(-34, 0, z0), h, w, g, -1.0, "maze_n1")
	_hedge("MazeN2", Vector3(-26, 0, z0), Vector3(2, 0, z0), h, w, g, -1.0, "maze_n2")
	_hedge("MazeN3", Vector3(10, 0, z0), Vector3(x1, 0, z0), h, w, g)
	_hedge("MazeS1", Vector3(x0, 0, z1), Vector3(-16, 0, z1), h, w, g, 1.0, "maze_s1")
	_hedge("MazeS2", Vector3(-8, 0, z1), Vector3(x1, 0, z1), h, w, g)
	_hedge("MazeW1", Vector3(x0, 0, z0), Vector3(x0, 0, 82), h, w, g)
	_hedge("MazeW2", Vector3(x0, 0, 90), Vector3(x0, 0, z1), h, w, g)
	_hedge("MazeE2", Vector3(x1, 0, 84), Vector3(x1, 0, z1), h, w, g)
	# Inner walls (corridors 8 m).
	_hedge("MazeI1", Vector3(-38, 0, 82), Vector3(-14, 0, 82), h, w, g, 1.0, "maze_i1")
	_hedge("MazeI2", Vector3(-30, 0, 90), Vector3(14, 0, 90), h, w, g, -1.0, "maze_i2")
	_hedge("MazeI3", Vector3(-6, 0, 74), Vector3(-6, 0, 84), h, w, g)
	_hedge("MazeI4", Vector3(14, 0, 82), Vector3(14, 0, 90), h, w, g)
	# The centre: a small round pool with a sundial.
	_solid_cyl("Sundial", 0.8, 1.8, Vector3(2, 0.9, 86), m_stone, g)
	_part(_cyl(1.2, 0.2, -1.0, 16), m_bronze, Transform3D(Basis.IDENTITY, Vector3(2, 1.9, 86)))
	_label("MAZE", Vector3(-30, 3.4, z0 - 0.9), Vector3(0, 0, -1), 70, Color(0.98, 0.88, 0.6), g)


## The greenhouse (x 84..124, z 34..58): glass walls and roof (solid, not
## open), its ridge an optional high lock off the garden cart launch.
func _greenhouse(g0: Node) -> void:
	var g := _group("Greenhouse", g0)
	var gx0 := 84.0
	var gx1 := 124.0
	var gz0 := 34.0
	var gz1 := 58.0
	var wall := 4.0
	var ridge := 6.5
	_bx("GHBase", gx0, gx1, 0, 1.0, gz0, gz1, m_brick, g)
	var gl := _bx("GHGlass", gx0 + 0.2, gx1 - 0.2, 1.0, wall, gz0 + 0.2, gz1 - 0.2, m_glass, g, "glass")
	(gl.get_node("Mesh") as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var zc := (gz0 + gz1) * 0.5
	var pts := PackedVector3Array([Vector3(gx0, wall, gz0), Vector3(gx1, wall, gz0), Vector3(gx0, wall, gz1), Vector3(gx1, wall, gz1), Vector3(gx0, ridge, zc), Vector3(gx1, ridge, zc)])
	var rb := _hull_body("GHRoof", pts, Transform3D.IDENTITY, m_glass, g, "glass")
	(rb.get_node("Mesh") as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var x := gx0
	while x <= gx1 + 0.01:
		_pb(Vector3(x, (1.0 + wall) * 0.5, gz0 - 0.05), Vector3(0.2, wall - 1.0, 0.2), m_wiron)
		_pb(Vector3(x, (1.0 + wall) * 0.5, gz1 + 0.05), Vector3(0.2, wall - 1.0, 0.2), m_wiron)
		for s: float in [-1.0, 1.0]:
			var a := atan2(ridge - wall, (gz1 - gz0) * 0.5)
			_pb(Vector3(x, (wall + ridge) * 0.5 + 0.05, zc + s * (gz1 - gz0) * 0.25), Vector3(0.18, 0.15, (gz1 - gz0) * 0.5 / cos(a)), m_wiron, Basis(Vector3.RIGHT, s * a))
		x += 4.0
	# Plants inside (seen through the glass), warm light inside.
	for i in 24:
		var p := Vector3(rng.randf_range(gx0 + 2, gx1 - 2), 1.0, rng.randf_range(gz0 + 2, gz1 - 2))
		_part(_sphere(1.0, 8), _mat(Color(0.2, 0.5, 0.2).lerp(Color(0.5, 0.65, 0.2), rng.randf()), 0.9), Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(1.0, 1.8)), p + Vector3.UP * 0.9))
	_pb(Vector3((gx0 + gx1) * 0.5, 3.7, zc), Vector3(gx1 - gx0 - 2.0, 0.1, 1.0), m_lamp)
	_stunt_rail("GHRidge", "greenhouse", "GREENHOUSE ROOF", [Vector3(gx0 - 0.5, ridge + 0.3, zc), Vector3(gx1 + 0.5, ridge + 0.3, zc)], g, INF, false, m_wiron, 0.1)
	# The garden cart launch toward it from the west.
	_kicker("CartLaunch", Vector3(70, 0, zc), -PI * 0.5, 8.0, 5.0, 2.5, m_wood_lt, g, 0.0, "wood")
	for s: float in [-1.0, 1.0]:
		_part(_cyl(1.0, 0.3, -1.0, 12), m_iron, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(75, 1.0, zc + s * 2.6)))
	_chevron_arrows(Vector3(68, 0.05, zc), Vector3(1, 0, 0), 2)


# ================================================================ collectibles
func _collectibles(g0: Node) -> void:
	var g := _group("Collectibles", g0)
	# (Oct 24, Rauel: S-C-A-L-E, was P-O-C-K-E-T: P's spot dropped, O -> S, K -> A, T -> L.)
	_pickup("letter", "S", Vector3(-45.5, UF + 0.6, -36.0), g)                         # in the open exhibit
	_pickup("letter", "C", Vector3(-30.0, GF + (16.0 / 28.0) * (UF - GF) + 1.5, 5.8), g)   # on the staircase banister
	_pickup("letter", "A", Vector3(100.3, LOFT + 1.6, -60.0), g)                       # on the hay loft railing
	_pickup("letter", "E", SC + Vector3(0, 0.6, 0), g)                                 # under the statue's pedestal
	_pickup("letter", "L", Vector3(30.0, CTOP + 0.6, CRZ), g)                          # on the conservatory's glass roof
	_pickup("laptop", "1", Vector3(87.0, 2.5, -37.4), g)                               # in the antique carriage
	_pickup("laptop", "2", Vector3(-23.0, GF + 0.2, 23.5), g)                          # under the kitchen island
	_pickup("laptop", "3", Vector3(68.0, 8.6, -107.0), g)                              # on a tour bus roof


# ================================================================ career (Oct 15)
## Rauel's Basher Park career: laptops 4 and 5, the Hidden Hard Drive and
## the named GAPS (the park itself doesn't change). The final competition.
## The doc's two signature lines, mapped onto the real house: the Cresponia
## Skid Slide is the elevated line's big transfer (grind the coach shed's
## roof parapet west, fly the yard onto the conservatory's ridge rail); the
## MTMouse Rail is the hay loft railing in the carriage house, out through
## the hay door onto the coach shed's roof. Zones are world AABBs.
## Tests: tools/tests/twain_career_test.gd.
func _career(g0: Node) -> void:
	var g := _group("Career", g0)
	_pickup("laptop", "4", Vector3(6.0, 0.05, 86.0), g)                      # in the middle of the hedge maze, by the sundial
	_pickup("laptop", "5", Vector3(-35.0, UF + 2.65, 25.0), g)               # on the billiard table (upstairs, south)
	_pickup("hard_drive", "HD", Vector3(-2.0, RIDGE + 1.2, 20.0), g)         # on the south roof ridge, up from the turret launch
	g.get_child(g.get_child_count() - 1).name = "HardDrive"
	# The Cresponia Skid Slide: off the end of the roof parapet rail, over
	# the yard, onto the conservatory's ridge or anywhere on its glass roof.
	# (Oct 15: it's a long way: grinding at ~22 m/s with a jump off the end
	# you pass about 4.5 m from the ridge's start, right at the edge of Y's
	# reach, and the rail's random balance swings you a metre or two either
	# side. Boost (X) in the air carries you level to the ridge. So the
	# landing is the whole glass roof, both slopes down to the eaves, and
	# there's time to fly it.)
	_gap("GapCresponia", "Cresponia Skid Slide", 2500, 5.0,
		AABB(Vector3(KX0, LOFT + 0.8, KZ1 - 1.5), Vector3(KX1 - KX0, 4.5, 3.0)),
		AABB(Vector3(CX0, CWALL - 0.3, CZ0 - 0.5), Vector3(CX1 - CX0 + 2.5, CTOP - CWALL + 4.3, CZ1 - CZ0 + 1.0)), g)
	# The MTMouse Rail: the hay loft railing south, out of the hay door,
	# down onto the coach shed's roof (its parapet rail counts).
	_gap("GapMTMouse", "MTMouse Rail", 2000, 3.0,
		AABB(Vector3(99.2, LOFT + 0.5, -72.0), Vector3(2.4, 4.5, 23.0)),
		AABB(Vector3(KX0 + 1.0, LOFT - 0.4, KZM + 0.5), Vector3(KX1 - KX0 - 2.0, 4.0, KZ1 - KZM - 0.5)), g)
	# Off the turret's launch up onto the slate roof.
	_gap("GapTurretToRoof", "Turret to Rooftop", 1500, 2.5,
		AABB(Vector3(TC.x - 14.4, T_TOP + 0.5, TC.z - 9.0), Vector3(9.5, 8.0, 10.0)),
		AABB(Vector3(HX0 - 2.0, RF - 1.0, 0.5), Vector3(HX1 - HX0 + 4.0, RIDGE - RF + 3.0, HZ)), g)
	# Off the garden cart launch onto the greenhouse's glass roof (its ridge
	# rail counts).
	_gap("GapGreenhouse", "Greenhouse Grab", 1000, 2.5,
		AABB(Vector3(73.0, 1.5, 43.0), Vector3(7.0, 6.5, 6.0)),
		AABB(Vector3(83.5, 3.6, 34.0), Vector3(41.0, 5.0, 24.0)), g)


## A named gap (scripts/stunt/stunt_gap.gd): take-off and landing boxes in
## world space.
func _gap(nm: String, title: String, pts: int, secs: float, take: AABB, land: AABB, parent: Node, grind_lands := true) -> void:
	var gp := Node3D.new()
	gp.name = nm
	gp.set_script(load("res://scripts/stunt/stunt_gap.gd"))
	gp.set("gap_name", title)
	gp.set("points", pts)
	gp.set("max_seconds", secs)
	gp.set("takeoff", take)
	gp.set("landing", land)
	gp.set("grind_lands", grind_lands)
	_own(gp, parent)
