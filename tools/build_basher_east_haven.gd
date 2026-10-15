extends "res://tools/arena_kit.gd"
## Basher Park level 5: East Haven (Rauel's design doc, level 5; concept art
## direction B5: a shoreline town at golden hour, red-and-cream trolleys,
## a weathered boardwalk, a town beach with a lifeguard stand, dunes and a
## giant sand bucket, a lighthouse across the water).
## North is -z, east is +x. Ground at y 0.
##   - Main Street (z -14..14) runs east from the start (the bus shelter at
##     Main and High Street, x -122..-100) to the boardwalk (x 108);
##     trolley tracks and the overhead trolley wire down it, two parked
##     vintage trolleys, a tow truck's tilted bed, speed bumps, awnings.
##   - The Town Green north of it (x -122..12): the dry fountain (its rim
##     a round rail), the gazebo, the memorial steps, the bandstand with its
##     band-shell quarter pipe, paved paths over slower grass.
##   - The bus terminal (x 12..108, north): two lines of parked buses under
##     the island shelter's rails, the outer aisle (ticket booths, luggage
##     carts, benches, the laptop alcove) from the green to the riverfront.
##   - The riverfront (x 108..130): the boardwalk, its railing from the
##     north dock to the south dock (the signature rail), the docks with
##     their pier gaps, T-heads and moored boats, the town beach south of
##     the south dock (dune quarter pipe, lifeguard launch tower, the sand
##     bucket and spade). The water resets you at the nearest dockhead.
##   - South of Main Street, west to east: the construction site (scaffold
##     tiers, the fixed tower crane, the cement mixer, pipes, I-beams), the
##     hardware block (its roof vent rail), the parking garage (ramps up
##     three levels, the roof rail, the elevator, the outside stairs), and
##     the alleys (brick blocks, dumpsters, fire escapes, rooftops).
## Main loop: bus shelter -> Main Street -> Town Green -> terminal ->
## riverfront -> alleys -> garage -> construction -> Main Street.
## Upper circuit: scaffold rail -> crane jib -> hardware roof vent rail ->
## garage roof -> skybridge -> alley roofs -> fire escapes.
## Scale: the doc's 130 x 100 m about 2.2 times (282 x 232 m of town plus
## the docks and the beach). Built in world metres (no group scale).
## Run: godot --headless --path . --script res://tools/build_basher_east_haven.gd

const SHORE := 130.0          # the boardwalk's water edge (x)
const WATER_Y := -1.6
const FC := Vector3(-58, 0, -70)      # the fountain
const GZ := Vector3(-100, 0, -98)     # the gazebo
const GX0 := -24.0            # the parking garage
const GX1 := 36.0
const GZ0 := 30.0
const GZ1 := 112.0
const L1 := 7.0               # garage level 1 (top)
const RF := 14.0              # garage roof (top)
const ROOF := 14.0            # the alley blocks' roofs
const HW_ROOF := 16.0         # the hardware block's roof
const RAIL_Y := 1.1           # the boardwalk railing

var m_asphalt: StandardMaterial3D
var m_alley: StandardMaterial3D
var m_concrete: StandardMaterial3D
var m_slab: StandardMaterial3D
var m_paving: ShaderMaterial
var m_pavers: ShaderMaterial
var m_lawn: ShaderMaterial
var m_brick: ShaderMaterial
var m_brick2: ShaderMaterial
var m_brick3: ShaderMaterial
var m_granite: ShaderMaterial
var m_basin: ShaderMaterial
var m_dirt: ShaderMaterial
var m_sand: ShaderMaterial
var m_sea: ShaderMaterial
var m_net: ShaderMaterial
var m_shopwin: ShaderMaterial
var m_planks: StandardMaterial3D
var m_dock: StandardMaterial3D
var m_wood: StandardMaterial3D
var m_white_wood: StandardMaterial3D
var m_roof: StandardMaterial3D
var m_steel: StandardMaterial3D
var m_iron: StandardMaterial3D
var m_yellow: StandardMaterial3D
var m_orange: StandardMaterial3D
var m_red: StandardMaterial3D
var m_cream: StandardMaterial3D
var m_white: StandardMaterial3D
var m_dark: StandardMaterial3D
var m_glass: StandardMaterial3D
var m_chrome: StandardMaterial3D
var m_teal: StandardMaterial3D
var m_navy: StandardMaterial3D
var m_bronze: StandardMaterial3D
var m_plywood: StandardMaterial3D
var m_rubber: StandardMaterial3D

## Batched details: key -> [mesh, material, transforms, shadows].
var _sc := {}
var _tree_xf: Array = []
var _shop_xf: Array = []


func _configure() -> void:
	EDGE_RAILS = true
	OUT = "res://scenes/basher/east_haven.tscn"
	TRACK_ID = "basher_east_haven"
	TRACK_NAME = "East Haven"
	ARENA = true
	USE_TERRAIN = false
	# Late afternoon: the sun low in the west-south-west, behind you at the
	# start (looking east down Main Street), long shadows down the alleys.
	SUN = {"color": Color(1.0, 0.8, 0.56), "energy": 1.2, "rot": Vector3(-19, 296, 0)}
	SKY = {"top": Color(0.32, 0.48, 0.74), "horizon": Color(0.98, 0.8, 0.6), "ground": Color(0.25, 0.3, 0.22)}
	LOOK = {"sky": "table_mountain_2_puresky", "sky_energy": 1.25, "warmth": 0.9, "sun_el": 19.0, "min_sun": 19.0,
		"sun_energy": 2.1, "haze": 0.00045, "saturation": 1.22, "ambient": 0.8}


func _features() -> void:
	_mats()
	var g := _group("EastHaven")
	_ground(g)
	_main_street(g)
	_start_corner(g)
	_green(g)
	_terminal(g)
	_riverfront(g)
	_beach(g)
	_construction(g)
	_hardware(g)
	_garage(g)
	_alleys(g)
	_boundary(g)
	_far(g)
	_water(g)
	_collectibles(g)
	_career(g)
	_flush(g)
	var start := Marker3D.new()
	start.name = "Start"
	start.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-117, 5.2 + 0.6, -20))
	_own(start, _root)
	_manager("StuntManager", "res://scripts/stunt/stunt_manager.gd", {
		"level_id": "east_haven", "bounds_polygon": PackedVector2Array([Vector2(-150, -117), Vector2(130, -117), Vector2(130, -86), Vector2(190, -86), Vector2(190, -42), Vector2(130, -42), Vector2(130, 22), Vector2(196, 22), Vector2(196, 117), Vector2(-150, 117)]), "level_name": "East Haven", "target_score": 30000,
		"music_track": "beach", "start_path": NodePath("../Start"), "kill_height": -20.0,
		"has_signature": true, "signature_name": "BOARDWALK RAILING"})


# ================================================================ helpers
func _shader(path: String, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	return m


func _bricks(a: Color, b: Color, joint: Color) -> ShaderMaterial:
	return _shader("res://shaders/stone_blocks.gdshader", {"stone_a": a, "stone_b": b, "joint": joint, "block": Vector2(1.3, 0.5), "joint_w": 0.07})


func _mats() -> void:
	m_asphalt = _tex_mat(Color(0.34, 0.34, 0.36), "asphalt", 0.08, 0.9)
	m_alley = _tex_mat(Color(0.25, 0.26, 0.29), "asphalt", 0.1, 0.8)
	m_concrete = _tex_mat(Color(0.72, 0.71, 0.68), "asphalt", 0.06, 0.92)
	m_slab = _mat(Color(0.66, 0.66, 0.64), 0.9)
	m_paving = _shader("res://shaders/stone_blocks.gdshader", {"stone_a": Color(0.76, 0.72, 0.66), "stone_b": Color(0.68, 0.64, 0.58), "joint": Color(0.5, 0.47, 0.43), "block": Vector2(2.6, 2.6), "joint_w": 0.08})
	m_pavers = _shader("res://shaders/stone_blocks.gdshader", {"stone_a": Color(0.72, 0.36, 0.26), "stone_b": Color(0.62, 0.3, 0.22), "joint": Color(0.78, 0.72, 0.62), "block": Vector2(1.2, 0.6), "joint_w": 0.07})
	m_lawn = _shader("res://shaders/lawn.gdshader", {"grass_a": Color(0.4, 0.58, 0.22), "grass_b": Color(0.29, 0.46, 0.15), "stripe": 14.0})
	m_brick = _bricks(Color(0.68, 0.3, 0.2), Color(0.55, 0.22, 0.15), Color(0.8, 0.75, 0.68))
	m_brick2 = _bricks(Color(0.52, 0.34, 0.24), Color(0.44, 0.27, 0.19), Color(0.72, 0.68, 0.6))
	m_brick3 = _bricks(Color(0.88, 0.8, 0.66), Color(0.8, 0.72, 0.58), Color(0.66, 0.6, 0.52))
	m_granite = _shader("res://shaders/stone_blocks.gdshader", {"stone_a": Color(0.76, 0.74, 0.71), "stone_b": Color(0.64, 0.62, 0.6), "joint": Color(0.44, 0.42, 0.4), "block": Vector2(2.2, 0.9), "joint_w": 0.05})
	m_basin = _shader("res://shaders/grid.gdshader", {"base_color": Color(0.5, 0.7, 0.78), "line_color": Color(0.9, 0.93, 0.94), "cell_size": 1.2, "line_width": 0.06})
	m_dirt = _shader("res://shaders/dirt_floor.gdshader", {"base_color": Color(0.56, 0.42, 0.28), "dark_color": Color(0.4, 0.29, 0.18)})
	m_sand = _shader("res://shaders/sand.gdshader", {"sand": Color(0.9, 0.8, 0.6), "dark_sand": Color(0.78, 0.66, 0.46)})
	m_sea = _shader("res://shaders/sea.gdshader", {"shallow": Color(0.16, 0.4, 0.46), "deep": Color(0.05, 0.2, 0.34), "shore_point": Vector2(150, 0), "rough": 0.18, "spec": 0.5})
	m_net = _shader("res://shaders/net.gdshader", {"color": Color(0.12, 0.42, 0.3), "cell": 0.35, "cord": 0.16})
	m_shopwin = _shader("res://shaders/shop_window.gdshader", {"frame_col": Color(0.2, 0.32, 0.3), "warm": Color(1.0, 0.82, 0.55), "glow": 1.1})
	m_planks = _tex_mat(Color(0.86, 0.82, 0.76), "planks", 0.22, 0.85)
	m_dock = _tex_mat(Color(0.8, 0.7, 0.58), "planks", 0.22, 0.85)
	m_wood = _tex_mat(Color(0.72, 0.52, 0.32), "planks", 0.4, 0.7)
	m_white_wood = _mat(Color(0.95, 0.94, 0.9), 0.7)
	m_roof = _tex_mat(Color(0.3, 0.3, 0.32), "asphalt", 0.12, 0.95)
	m_steel = _mat(Color(0.5, 0.52, 0.55), 0.45, 0.75)
	m_iron = _mat(Color(0.16, 0.17, 0.19), 0.6, 0.6)
	m_yellow = _mat(Color(0.98, 0.76, 0.1), 0.55, 0.2)
	m_orange = _mat(Color(0.95, 0.45, 0.12), 0.6, 0.1)
	m_red = _mat(Color(0.72, 0.1, 0.1), 0.45, 0.15)
	m_cream = _mat(Color(0.96, 0.9, 0.74), 0.55)
	m_white = _mat(Color(0.95, 0.95, 0.93), 0.6)
	m_dark = _mat(Color(0.1, 0.1, 0.11), 0.8)
	m_glass = _mat(Color(0.7, 0.86, 0.95, 0.3), 0.05, 0.2)
	m_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	m_chrome = _mat(Color(0.86, 0.87, 0.9), 0.2, 0.9)
	m_teal = _mat(Color(0.12, 0.5, 0.56), 0.5, 0.15)
	m_navy = _mat(Color(0.12, 0.2, 0.4), 0.55, 0.1)
	m_bronze = _mat(Color(0.5, 0.36, 0.2), 0.4, 0.75)
	m_plywood = _tex_mat(Color(0.86, 0.72, 0.5), "planks", 0.3, 0.85)
	m_rubber = _mat(Color(0.07, 0.07, 0.08), 0.85)
	var unit := _box(Vector3.ONE)
	var rod := _cyl(1.0, 1.0, -1.0, 8)
	_reg("Trim", unit, _mat(Color(0.94, 0.9, 0.8), 0.7))
	_reg("WinLit", unit, _mat(Color(1.0, 0.76, 0.42), 0.3, 0.0, 1.6), false)
	_reg("WinDark", unit, _mat(Color(0.2, 0.27, 0.34), 0.12, 0.4), false)
	_reg("WinFrame", unit, _mat(Color(0.93, 0.9, 0.84), 0.7), false)
	_reg("Dark", unit, m_dark)
	_reg("Iron", unit, m_iron)
	_reg("Steel", unit, m_steel)
	_reg("Yellow", unit, m_yellow)
	_reg("Orange", unit, m_orange)
	_reg("Red", unit, m_red)
	_reg("Cream", unit, m_cream)
	_reg("White", unit, m_white, false)
	_reg("Teal", unit, m_teal)
	_reg("Navy", unit, m_navy)
	_reg("Line", unit, _mat(Color(0.95, 0.95, 0.92), 0.6), false)
	_reg("YellowLine", unit, _mat(Color(1.0, 0.8, 0.15), 0.6), false)
	_reg("Plank", unit, m_wood)
	_reg("WhiteWood", unit, m_white_wood)
	_reg("Concrete", unit, m_slab)
	_reg("Granite", unit, m_granite)
	_reg("Brick", unit, m_brick)
	_reg("Lamp", unit, _mat(Color(1.0, 0.86, 0.6), 0.3, 0.0, 2.6), false)
	_reg("CoolLamp", unit, _mat(Color(0.85, 0.93, 1.0), 0.3, 0.0, 2.2), false)
	_reg("Glass", unit, m_glass, false)
	_reg("Rubber", unit, m_rubber)
	_reg("Net", unit, m_net, false)
	_reg("Plywood", unit, m_plywood)
	_reg("Rail", unit, _mat(Color(0.55, 0.55, 0.57), 0.3, 0.9))
	_reg("RodSteel", rod, m_steel)
	_reg("RodIron", rod, m_iron)
	_reg("RodYellow", rod, m_yellow)
	_reg("RodWhite", rod, m_white_wood)
	_reg("RodWood", rod, _mat(Color(0.4, 0.3, 0.2), 0.9))
	_reg("RodCopper", rod, _mat(Color(0.45, 0.3, 0.18), 0.4, 0.8))
	_reg("Wheel", _cyl(1.0, 1.0, -1.0, 14), m_rubber)
	_reg("Globe", _sphere(1.0, 10), _mat(Color(1.0, 0.88, 0.62), 0.3, 0.0, 2.4), false)
	_reg("Leaf", _sphere(1.0, 8), _mat(Color(0.24, 0.44, 0.16), 0.95))
	_reg("FlowerY", _sphere(1.0, 6), _mat(Color(1.0, 0.82, 0.2), 0.8), false)
	_reg("FlowerR", _sphere(1.0, 6), _mat(Color(0.9, 0.22, 0.28), 0.8), false)
	_reg("FlowerW", _sphere(1.0, 6), _mat(Color(0.96, 0.95, 0.9), 0.8), false)
	_reg("Grass", _cyl(0.0, 1.0, 1.0, 5), _mat(Color(0.62, 0.62, 0.32), 0.9), false)
	_reg("Gull", _box(Vector3.ONE), _mat(Color(0.97, 0.97, 0.97), 0.7), false)
	_reg("Rock", _sphere(1.0, 7), _mat(Color(0.5, 0.48, 0.45), 0.95))
	_reg("DarkDisc", _cyl(1.0, 1.0, -1.0, 20), _mat(Color(0.2, 0.2, 0.21), 0.9), false)


func _reg(key: String, mesh: Mesh, mat: Material, shadows := true) -> void:
	if not _sc.has(key):
		_sc[key] = [mesh, mat, [], shadows]


func _put(key: String, xf: Transform3D) -> void:
	(_sc[key][2] as Array).append(xf)


func _flush(parent: Node) -> void:
	var g := _group("Details", parent)
	for k: String in _sc:
		var e: Array = _sc[k]
		if not (e[2] as Array).is_empty():
			_scatter(k, e[0], e[1], e[2], [], g, bool(e[3]))
	if not _tree_xf.is_empty():
		_kit_scatter("Trees", KIT_ROUND, _tree_xf, [], g, 1.0, true)
	if not _shop_xf.is_empty():
		var q := QuadMesh.new()
		q.size = Vector2(1, 1)
		_scatter("ShopWindows", q, m_shopwin, _shop_xf, [], g, false)


## A unit-box transform: centre, size, turned by `b`.
func _bxf(c: Vector3, s: Vector3, b := Basis.IDENTITY) -> Transform3D:
	return Transform3D(b * Basis.from_scale(s), c)


## A batched box from its bounds.
func _vb(key: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> void:
	_put(key, _bxf(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, y1 - y0, z1 - z0)))


## A solid box from its bounds.
func _bx(nm: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, mat: Material, parent: Node, surface := "concrete") -> StaticBody3D:
	return _solid_box(nm, Vector3(x1 - x0, y1 - y0, z1 - z0), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)), mat, parent, surface)


## A batched round bar from a to b.
func _rod(key: String, a: Vector3, b: Vector3, r: float) -> void:
	var d := b - a
	if d.length() < 0.01:
		return
	var n := d.normalized()
	if n.y < -0.999:
		n = -n
	var q := Quaternion(Vector3.UP, n) if n.y < 0.999 else Quaternion.IDENTITY
	_put(key, Transform3D(Basis(q) * Basis.from_scale(Vector3(r, d.length(), r)), (a + b) * 0.5))


func _yaw_of(f: Vector3) -> float:
	return atan2(-f.x, -f.z)


## A slab sloping from `a` (the low end's top centre) to `b` (the high end's),
## `width` wide, `thick` deep: stairs and ramps you can drive under.
func _slope_slab(nm: String, a: Vector3, b: Vector3, width: float, thick: float, mat: Material, parent: Node, surface := "concrete", edges := true) -> StaticBody3D:
	var f := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	var s := Vector3.UP.cross(f).normalized() * width * 0.5
	var down := Vector3.DOWN * thick
	var pts := PackedVector3Array([Vector3.ZERO + s, Vector3.ZERO - s, b - a + s, b - a - s, s + down, -s + down, b - a + s + down, b - a - s + down])
	var sb := _hull_body(nm, pts, Transform3D(Basis.IDENTITY, a), mat, parent, surface)
	if edges:
		for k: float in [-1.0, 1.0]:
			_edge(s * k, b - a + s * k, Transform3D(Basis.IDENTITY, a), "RAMP EDGE", parent)
	return sb


## Seams (Oct 11 notes: drifting from grass onto a path slipped, hopped or
## flipped the car): a floor piece lying on another floor gets a collision
## that meets that floor flush - just under it at the piece's edges,
## rising over `FLUSH_CH` to FLUSH_TOP above it inside - so there's no lip
## anywhere for a drifting car's capsule to catch (a 2-8 cm lip threw it
## 4-11 m/s up). The looks stay a little proud (nothing z-fights).
const FLUSH_TOP := 0.005
const FLUSH_EDGE := -0.01
const FLUSH_CH := 0.4


## That collision for a box `size` (its own axes) lying on a floor at
## local height `base_local`: a convex slab chamfered down to its edges.
func _flush_box_shape(size: Vector3, base_local: float) -> ConvexPolygonShape3D:
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var c := minf(FLUSH_CH, minf(hx, hz) * 0.5)
	var pts := PackedVector3Array()
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			pts.append(Vector3(sx * hx, base_local - 0.3, sz * hz))
			pts.append(Vector3(sx * hx, base_local + FLUSH_EDGE, sz * hz))
			pts.append(Vector3(sx * (hx - c), base_local + FLUSH_TOP, sz * (hz - c)))
	var shape := ConvexPolygonShape3D.new()
	shape.points = pts
	return shape


## Gives a _solid_box / _bx body that collision (`floor_y`: the world
## height of the floor it lies on; the body is not tilted).
func _flush_box(sb: StaticBody3D, size: Vector3, floor_y: float) -> void:
	(sb.get_child(0) as CollisionShape3D).shape = _flush_box_shape(size, floor_y - sb.position.y)


## A flat ring (r0 = 0: a disc) with its top at `y`, solid. `flush_y` (if
## not NAN): its collision meets the floor at that height flush instead
## (see FLUSH_TOP), its looks still at `y`.
func _disc(nm: String, c: Vector3, r0: float, r1: float, y: float, mat: Material, parent: Node, surface := "concrete", segs := 48, thick := 0.5, flush_y := NAN) -> StaticBody3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var flush := not is_nan(flush_y)
	for i in segs:
		var a0 := TAU * float(i) / segs
		var a1 := TAU * float(i + 1) / segs
		var o0 := Vector3(sin(a0) * r1, y, cos(a0) * r1)
		var o1 := Vector3(sin(a1) * r1, y, cos(a1) * r1)
		var i0 := Vector3(sin(a0) * r0, y, cos(a0) * r0)
		var i1 := Vector3(sin(a1) * r0, y, cos(a1) * r0)
		var tris: Array = [[i0, o1, o0], [i0, i1, o1]] if r0 > 0.01 else [[i0, o1, o0]]
		# The outer rim face (down to y - thick).
		var d0 := o0 + Vector3.DOWN * thick
		var d1 := o1 + Vector3.DOWN * thick
		for t: Array in tris:
			for v: Vector3 in t:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(v.x, v.z))
				st.add_vertex(v)
			if not flush:
				faces.append_array(PackedVector3Array(t))
		var nrm := Vector3(sin((a0 + a1) * 0.5), 0, cos((a0 + a1) * 0.5))
		for t: Array in [[o0, o1, d1], [o0, d1, d0]]:
			for v: Vector3 in t:
				st.set_normal(nrm)
				st.set_uv(Vector2(v.x + v.z, v.y))
				st.add_vertex(v)
			if not flush:
				faces.append_array(PackedVector3Array(t))
		if flush:
			# Radii and heights across the ring: just under the floor at
			# its edges, FLUSH_TOP above it FLUSH_CH in from them.
			var ch := minf(FLUSH_CH, (r1 - r0) * 0.4)
			var rs: Array = [r0, r0 + ch, r1 - ch, r1] if r0 > 0.01 else [0.0, r1 - ch, r1]
			var hs: Array = [FLUSH_EDGE, FLUSH_TOP, FLUSH_TOP, FLUSH_EDGE] if r0 > 0.01 else [FLUSH_TOP, FLUSH_TOP, FLUSH_EDGE]
			var by := flush_y - c.y
			for k in rs.size() - 1:
				var ra: float = rs[k]
				var rb: float = rs[k + 1]
				var p00 := Vector3(sin(a0) * ra, by + float(hs[k]), cos(a0) * ra)
				var p01 := Vector3(sin(a1) * ra, by + float(hs[k]), cos(a1) * ra)
				var p10 := Vector3(sin(a0) * rb, by + float(hs[k + 1]), cos(a0) * rb)
				var p11 := Vector3(sin(a1) * rb, by + float(hs[k + 1]), cos(a1) * rb)
				faces.append_array(PackedVector3Array([p00, p11, p10]))
				if ra > 0.01:
					faces.append_array(PackedVector3Array([p00, p01, p11]))
	var sb := StaticBody3D.new()
	sb.name = nm
	sb.position = c
	sb.set_meta("surface", surface)
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	cs.shape = shape
	sb.add_child(cs)
	sb.add_child(_mi("Mesh", st.commit(), mat))
	_own(sb, parent)
	return sb


## A straight paved path on the lawn from a to b (y = top).
## (Its collision meets the lawn flush, see FLUSH_TOP; its looks `y` up.)
func _path(nm: String, a: Vector3, b: Vector3, w: float, y: float, parent: Node) -> void:
	var d := Vector3(b.x - a.x, 0, b.z - a.z)
	var c := (a + b) * 0.5
	var size := Vector3(w, 0.5, d.length())
	_flush_box(_solid_box(nm, size, Transform3D(Basis(Vector3.UP, _yaw_of(d)), Vector3(c.x, y - 0.25, c.z)), m_pavers, parent), size, a.y)


func _tree(p: Vector3, h: float, parent: Node) -> void:
	_tree_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * h), p))
	if parent:
		_solid_cyl("Trunk", 0.45 * h / 12.0 + 0.25, 4.0, p + Vector3(0, 2.0, 0), _mat(Color(0.36, 0.25, 0.16)), parent)


## A street lamp (solid pole, glowing globe).
func _lamp(p: Vector3, parent: Node, h := 7.5) -> void:
	_solid_cyl("LampPost", 0.22, h, p + Vector3(0, h * 0.5, 0), m_iron, parent)
	_put("Dark", _bxf(p + Vector3(0, 0.3, 0), Vector3(0.8, 0.6, 0.8)))
	_put("Globe", _bxf(p + Vector3(0, h + 0.5, 0), Vector3.ONE * 0.7))
	_put("Iron", _bxf(p + Vector3(0, h + 0.05, 0), Vector3(0.7, 0.15, 0.7)))


## A park bench (giant, toy scale): seat 1.6 up, you can roll under it.
func _bench(p: Vector3, yaw: float, parent: Node, length := 6.0) -> void:
	var b := Basis(Vector3.UP, yaw)
	var sb := StaticBody3D.new()
	sb.name = "Bench"
	sb.transform = Transform3D(b, p)
	sb.set_meta("surface", "wood")
	_own(sb, parent)
	for part: Array in [[Vector3(0, 1.75, 0), Vector3(length, 0.3, 1.8)], [Vector3(0, 2.7, 0.8), Vector3(length, 1.6, 0.25)],
			[Vector3(-length * 0.5 + 0.3, 0.8, 0), Vector3(0.35, 1.6, 1.6)], [Vector3(length * 0.5 - 0.3, 0.8, 0), Vector3(0.35, 1.6, 1.6)]]:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = part[1]
		cs.shape = bs
		cs.position = part[0]
		sb.add_child(cs)
		cs.owner = _root
	_put("Plank", _bxf(p + b * Vector3(0, 1.75, 0), Vector3(length, 0.3, 1.8), b))
	_put("Plank", _bxf(p + b * Vector3(0, 2.7, 0.8), Vector3(length, 1.6, 0.25), b))
	for s: float in [-1.0, 1.0]:
		_put("Iron", _bxf(p + b * Vector3(s * (length * 0.5 - 0.3), 0.8, 0), Vector3(0.35, 1.6, 1.6), b))
	_edge(Vector3(-length * 0.5, 1.9, -0.9), Vector3(length * 0.5, 1.9, -0.9), Transform3D(b, p), "BENCH EDGE", parent)


## A bush you bump into (solid ball).
func _bush(p: Vector3, r: float, parent: Node) -> void:
	var sb := StaticBody3D.new()
	sb.name = "Bush"
	sb.position = p + Vector3.UP * r * 0.7
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = r
	cs.shape = sh
	sb.add_child(cs)
	_own(sb, parent)
	_put("Leaf", _bxf(p + Vector3.UP * r * 0.7, Vector3(r, r * 0.85, r)))


## Windows on a facade from `a` to `b` (its ground line), facing `out`.
func _windows(a: Vector3, b: Vector3, out: Vector3, y0: float, y1: float, step := 5.0, w := 2.4, h := 3.2, lit := 0.35, floor_h := 5.0) -> void:
	var d := Vector3(b.x - a.x, 0, b.z - a.z)
	var n := int(d.length() / step)
	if n < 1:
		return
	var bas := Basis.looking_at(-out, Vector3.UP)
	var y := y0
	while y + h <= y1:
		for i in n:
			var p := a + d * ((float(i) + 0.5) / n)
			var c := Vector3(p.x, y + h * 0.5, p.z)
			_put("WinFrame", _bxf(c + out * 0.06, Vector3(w + 0.5, h + 0.5, 0.1), bas))
			_put("WinLit" if rng.randf() < lit else "WinDark", _bxf(c + out * 0.13, Vector3(w, h, 0.06), bas))
			_put("Trim", _bxf(Vector3(c.x, y - 0.35, c.z) + out * 0.2, Vector3(w + 0.9, 0.25, 0.4), bas))
		y += floor_h


## A brick building block, x0..x1 / z0..z1, `h` tall: solid, tar roof on
## top, a cream cornice band, windows on the faces listed in `faces`
## ("n", "s", "e", "w"), ground-floor windows from `win_from`.
func _block(nm: String, x0: float, x1: float, z0: float, z1: float, h: float, mat: Material, parent: Node, faces := "nsew", win_from := 5.5) -> void:
	_bx(nm, x0, x1, 0.0, h - 0.4, z0, z1, mat, parent)
	_bx(nm + "Roof", x0, x1, h - 0.4, h, z0, z1, m_roof, parent, "concrete")
	_vb("Trim", x0 - 0.3, x1 + 0.3, h - 1.2, h - 0.5, z0 - 0.3, z1 + 0.3)
	var top := h - 2.0
	if "n" in faces:
		_windows(Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(0, 0, -1), win_from, top)
	if "s" in faces:
		_windows(Vector3(x1, 0, z1), Vector3(x0, 0, z1), Vector3(0, 0, 1), win_from, top)
	if "e" in faces:
		_windows(Vector3(x1, 0, z0), Vector3(x1, 0, z1), Vector3(1, 0, 0), win_from, top)
	if "w" in faces:
		_windows(Vector3(x0, 0, z1), Vector3(x0, 0, z0), Vector3(-1, 0, 0), win_from, top)


## Shop fronts along a facade (a -> b at ground), facing `out`: big lit
## windows, a door, a sign, and an awning you can land on (its front edge
## grinds).
func _shops(a: Vector3, b: Vector3, out: Vector3, signs: Array, colors: Array, parent: Node, awning := true) -> void:
	var d := Vector3(b.x - a.x, 0, b.z - a.z)
	var n := signs.size()
	var bas := Basis.looking_at(-out, Vector3.UP)
	var along := d.normalized()
	for i in n:
		var w := d.length() / n
		var c := a + along * (w * (i + 0.5))
		# Windows either side of the door.
		for s: float in [-1.0, 1.0]:
			var wc := c + along * s * w * 0.25 + Vector3.UP * 2.4
			_shop_xf.append(Transform3D(bas * Basis.from_scale(Vector3(w * 0.38, 3.6, 1.0)), wc + out * 0.08))
			_put("WinFrame", _bxf(wc + out * 0.04, Vector3(w * 0.38 + 0.4, 4.0, 0.06), bas))
		_put("Dark", _bxf(c + Vector3.UP * 1.9 + out * 0.06, Vector3(2.2, 3.8, 0.08), bas))
		var col: Color = colors[i % colors.size()]
		_put("Trim", _bxf(c + Vector3.UP * 5.0 + out * 0.15, Vector3(w - 0.6, 1.4, 0.3), bas))
		_label(str(signs[i]), c + Vector3.UP * 5.0 + out * 0.32, out, 110, col.darkened(0.35), parent)
		if awning:
			# A striped awning, 4 m out, dropping from 4.6 to 3.6 (solid).
			var am := _mat(col, 0.7)
			var ang := atan2(1.0, 4.0)
			var ab := bas * Basis(Vector3.RIGHT, -ang)
			var ac := c + Vector3.UP * 4.1 + out * 2.0
			_solid_box("Awning", Vector3(w - 1.0, 0.25, 4.15), Transform3D(ab, ac), am, parent, "metal")
			var k := 0
			var x := -(w - 1.0) * 0.5 + 0.6
			while x < (w - 1.0) * 0.5 - 0.3:
				if k % 2 == 0:
					_put("White", _bxf(ac + ab * Vector3(x, 0.135, 0), Vector3(0.6, 0.02, 4.1), ab))
				x += 0.6
				k += 1
			var e0 := c + Vector3.UP * 3.6 + out * 4.0 - along * (w - 1.0) * 0.5
			var e1 := c + Vector3.UP * 3.6 + out * 4.0 + along * (w - 1.0) * 0.5
			_edge(e0 + Vector3.UP * 0.12, e1 + Vector3.UP * 0.12, Transform3D.IDENTITY, "AWNING EDGE", parent)
			_put("Iron", _bxf((e0 + e1) * 0.5 - out * 0.05, Vector3(w - 1.0, 0.18, 0.18), bas))


## A parked car (toy scale: 10 x 4.4, cabin roof 3.8), solid.
func _parked_car(nm: String, c: Vector3, yaw: float, col: Color, parent: Node) -> void:
	var b := Basis(Vector3.UP, yaw)
	var body := _mat(col, 0.35, 0.3)
	var sb := StaticBody3D.new()
	sb.name = nm
	sb.transform = Transform3D(b, c)
	sb.set_meta("surface", "metal")
	_own(sb, parent)
	# (the body's own collision goes on down to the ground: under its 0.5 m
	# of clearance a car's nose got pinned against the floor, Oct 11)
	for part: Array in [[Vector3(0, 1.45, 0), Vector3(4.4, 1.9, 10.0)], [Vector3(0, 3.1, 0.6), Vector3(3.9, 1.4, 5.6)], [Vector3(0, 0.25, 0), Vector3(4.4, 0.5, 10.0)]]:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = part[1]
		cs.shape = bs
		cs.position = part[0]
		sb.add_child(cs)
		cs.owner = _root
		if (part[0] as Vector3).y < 0.5:
			continue
		var mi := _mi("Body", _box(part[1]), body, Transform3D(Basis.IDENTITY, part[0]))
		sb.add_child(mi)
		mi.owner = _root
	for s: float in [-1.0, 1.0]:
		_put("Glass", _bxf(c + b * Vector3(s * 1.97, 3.1, 0.6), Vector3(0.05, 1.0, 4.8), b))
		for zz: float in [-3.2, 3.2]:
			_put("Wheel", Transform3D(b * Basis(Vector3.FORWARD, PI * 0.5) * Basis.from_scale(Vector3(0.95, 0.6, 0.95)), c + b * Vector3(s * 2.0, 0.95, zz)))
	_put("Glass", _bxf(c + b * Vector3(0, 3.1, -2.21), Vector3(3.6, 1.0, 0.05), b))
	_put("Steel", _bxf(c + b * Vector3(0, 0.9, -5.05), Vector3(4.2, 0.4, 0.2), b))
	_put("Lamp", _bxf(c + b * Vector3(1.5, 1.6, -5.02), Vector3(0.8, 0.4, 0.06), b))
	_put("Lamp", _bxf(c + b * Vector3(-1.5, 1.6, -5.02), Vector3(0.8, 0.4, 0.06), b))
	var xf := Transform3D(b, c)
	for s: float in [-1.0, 1.0]:
		_edge(Vector3(s * 1.95, 3.8, -2.2), Vector3(s * 1.95, 3.8, 3.4), xf, "CAR ROOF", parent)


# ================================================================ ground
func _ground(g0: Node) -> void:
	var g := _group("Ground", g0)
	_floor("MainSt", Rect2(-150, -14, 258, 28), 0.0, m_asphalt, g, "asphalt")
	_floor("HighStN", Rect2(-150, -117, 28, 103), 0.0, m_asphalt, g, "asphalt")
	_floor("HighStS", Rect2(-150, 14, 28, 103), 0.0, m_asphalt, g, "asphalt")
	_floor("WalkN", Rect2(-122, -24, 230, 10), 0.0, m_paving, g)
	_floor("WalkS", Rect2(-122, 14, 230, 10), 0.0, m_paving, g)
	_floor("Green", Rect2(-122, -117, 134, 93), 0.0, m_lawn, g, "grass")
	_floor("Aisle", Rect2(12, -106, 96, 18), 0.0, m_paving, g)
	_floor("Bays", Rect2(12, -88, 96, 64), 0.0, m_asphalt, g, "asphalt")
	_floor("Site", Rect2(-122, 24, 72, 93), 0.0, m_dirt, g, "sand")
	_floor("Yard", Rect2(-50, 24, 26, 93), 0.0, m_concrete, g)
	_floor("GarageLot", Rect2(-24, 24, 62, 93), 0.0, m_concrete, g)
	_floor("Alleys", Rect2(38, 24, 70, 93), 0.0, m_alley, g, "asphalt")
	_floor("Boardwalk", Rect2(108, -117, 22, 234), 0.0, m_planks, g, "wood")
	# Curbs: low rolled granite strips along Main Street and High Street
	# (their tops grind with Y).
	for z: float in [-14.4, 14.4]:
		_curb("Curb", Vector3(-7, 0, z), 0.0, Vector3(230, 0.24, 1.3), m_granite, g, 0.55)
		_edge(Vector3(-121, 0.24, z), Vector3(107, 0.24, z), Transform3D.IDENTITY, "CURB", g)
	for zr: Vector2 in [Vector2(-117, -24), Vector2(24, 117)]:
		_curb("CurbHigh", Vector3(-121.6, 0, (zr.x + zr.y) * 0.5), 0.0, Vector3(1.3, 0.24, zr.y - zr.x), m_granite, g, 0.55)
	# Lane paint: double yellow, dashed whites, parking bays, crosswalks.
	var x := -118.0
	while x < 106.0:
		_put("YellowLine", _bxf(Vector3(x + 2.0, 0.015, -0.35), Vector3(4.0, 0.02, 0.22)))
		_put("YellowLine", _bxf(Vector3(x + 2.0, 0.015, 0.35), Vector3(4.0, 0.02, 0.22)))
		if int(x) % 8 == 2:
			for z: float in [-10.0, 10.0]:
				_put("Line", _bxf(Vector3(x + 2.0, 0.015, z), Vector3(3.0, 0.02, 0.2)))
		x += 4.0
	x = -116.0
	while x < 104.0:
		for z: float in [-12.0, 12.0]:
			_put("Line", _bxf(Vector3(x, 0.015, z), Vector3(0.2, 0.02, 3.6)))
		x += 12.0
	for cx: float in [-128.0, 2.0, 100.0]:
		for k in 7:
			_put("Line", _bxf(Vector3(cx, 0.015, -11.0 + k * 3.65), Vector3(5.0, 0.02, 1.6)))
	for k in 7:
		_put("Line", _bxf(Vector3(-145.0 + k * 3.5, 0.015, -16.5), Vector3(1.6, 0.02, 5.0)))
		_put("Line", _bxf(Vector3(-145.0 + k * 3.5, 0.015, 16.5), Vector3(1.6, 0.02, 5.0)))


# ================================================================ Main Street
func _main_street(g0: Node) -> void:
	var g := _group("MainStreet", g0)
	# The trolley line down the eastbound lane (z 5): two steel rails set in
	# a concrete band; the north rail is a low grind rail along the middle
	# of the street (the "two heights" of the concept: the track and the
	# overhead wire).
	var band := _mat(Color(0.6, 0.59, 0.56), 0.85)
	# (Its collision flush with the street, its looks 2 cm proud: Oct 11.)
	_flush_box(_solid_box("TrackBand", Vector3(254, 0.04, 5.6), Transform3D(Basis.IDENTITY, Vector3(-21, 0.0, 5.0)), band, g), Vector3(254, 0.04, 5.6), 0.0)
	for z: float in [3.2, 6.8]:
		_put("Rail", _bxf(Vector3(-21, 0.05, z), Vector3(254, 0.07, 0.28)))
	_stunt_rail("TrolleyTrack", "trolley_track", "TROLLEY TRACKS", [Vector3(-46, 0.12, 3.2), Vector3(4, 0.12, 3.2)], g, INF, false, _mat(Color(0.62, 0.62, 0.64), 0.25, 0.9), 0.1)
	# The overhead wire: poles along the south sidewalk with arms out over
	# the track; the wire itself a long high rail.
	_stunt_rail("TrolleyWire", "trolley_wire", "TROLLEY WIRE", [Vector3(-100, 10.5, 5.0), Vector3(104, 10.5, 5.0)], g, INF, false, _mat(Color(0.45, 0.3, 0.18), 0.4, 0.8), 0.09)
	var px := -98.0
	while px < 107.0:
		_solid_cyl("WirePole", 0.35, 12.5, Vector3(px, 6.25, 17.6), m_iron, g)
		_rod("RodIron", Vector3(px, 11.2, 17.6), Vector3(px, 11.2, 6.4), 0.12)
		_rod("RodIron", Vector3(px, 12.2, 17.6), Vector3(px, 11.2, 9.0), 0.06)
		_put("Dark", _bxf(Vector3(px, 11.0, 6.3), Vector3(0.3, 0.5, 0.3)))
		_put("Globe", _bxf(Vector3(px, 9.4, 15.8), Vector3.ONE * 0.6))
		_rod("RodIron", Vector3(px, 10.2, 17.6), Vector3(px, 10.0, 15.8), 0.08)
		px += 34.0
	# North side lamps.
	px = -86.0
	while px < 106.0:
		_lamp(Vector3(px, 0, -15.8), g)
		px += 30.0
	# Two parked vintage trolleys on the track, red and cream, and the tow
	# truck behind them: its tilted bed is the launch onto the roofs.
	_trolley("TrolleyA", 44.0, g)
	_trolley("TrolleyB", 82.0, g)
	_tow_truck(Vector3(4, 0, 5), g)
	# Parked cars in the parking lanes.
	var cars: Array = [[Vector3(-30, 0, -11.6), Color(0.2, 0.52, 0.6)], [Vector3(-2, 0, -11.6), Color(0.95, 0.75, 0.3)],
		[Vector3(58, 0, -11.6), Color(0.85, 0.85, 0.8)], [Vector3(-66, 0, 11.6), Color(0.55, 0.75, 0.9)],
		[Vector3(-40, 0, 11.6), Color(0.75, 0.2, 0.2)], [Vector3(98, 0, 11.6), Color(0.3, 0.55, 0.35)]]
	var i := 0
	for e: Array in cars:
		_parked_car("ParkedCar%d" % i, e[0], -PI * 0.5 if i % 2 == 0 else PI * 0.5, e[1], g)
		i += 1
	# Speed bumps (marked): a little pop each.
	for e: Array in [[-92.0, -10.0, 10.0], [-16.0, -10.0, 0.0], [100.0, -14.0, 14.0]]:
		var bx: float = e[0]
		var z0: float = e[1]
		var z1: float = e[2]
		_curb("SpeedBump", Vector3(bx, 0, (z0 + z1) * 0.5), 0.0, Vector3(3.2, 0.55, z1 - z0), m_yellow, g, 1.3)
		var z := z0 + 0.8
		while z < z1 - 0.5:
			_put("Dark", _bxf(Vector3(bx, 0.56, z), Vector3(0.7, 0.02, 0.7)))
			z += 1.6
	# Street trees in pits along the south sidewalk (by the hoarding and
	# the hardware block), clear of the wire poles.
	for tx: float in [-116.0, -70.0, -56.0]:
		_tree(Vector3(tx, 0, 21.0), rng.randf_range(10.0, 12.0), g)
		_put("Dark", _bxf(Vector3(tx, 0.02, 21.0), Vector3(3.0, 0.03, 3.0)))
	# Sidewalk furniture along the north side (clear of the lanes).
	for p: Vector3 in [Vector3(-34, 0, -22.6), Vector3(22, 0, -22.6), Vector3(66, 0, -22.6)]:
		_bench(p, PI, g)
	for p: Vector3 in [Vector3(-10, 0, -22.8), Vector3(44, 0, -22.8), Vector3(86, 0, -22.8)]:
		_solid_cyl("TrashCan", 0.8, 2.2, p + Vector3(0, 1.1, 0), m_navy, g)
		_put("Dark", _bxf(p + Vector3(0, 2.25, 0), Vector3(1.5, 0.1, 1.5)))
	_sfx_loop("StreetAmb", "res://assets/sfx/highway_loop.wav", Vector3(-20, 4, -60), -22.0, 50.0, g)


## A vintage trolley parked on the track, its middle at x `cx`: red body
## with a cream belt and windows, a raised clerestory along the roof (a
## rail on top), the pole hooked down.
func _trolley(nm: String, cx: float, g: Node) -> void:
	var z := 5.0
	var hl := 13.0
	var hw := 3.5
	_bx(nm, cx - hl, cx + hl, 0.25, 6.6, z - hw, z + hw, m_red, g, "metal")
	_skirt(nm + "Skirt", Vector3(cx, 0.125, z), Vector3(hl * 2.0, 0.25, hw * 2.0), g)
	_curb(nm + "Clerestory", Vector3(cx, 6.6, z), 0.0, Vector3(hl * 2.0 - 6.0, 0.7, 3.4), m_cream, g, 1.2)
	_vb("Cream", cx - hl - 0.05, cx + hl + 0.05, 3.0, 5.7, z - hw - 0.05, z + hw + 0.05)
	_vb("Red", cx - hl - 0.1, cx + hl + 0.1, 6.3, 6.75, z - hw - 0.1, z + hw + 0.1)
	_vb("Dark", cx - hl + 1.5, cx + hl - 1.5, 0.0, 0.7, z - hw + 0.4, z + hw - 0.4)
	for s: float in [-1.0, 1.0]:
		var wx := cx - hl + 2.4
		while wx < cx + hl - 2.0:
			_put("WinDark", _bxf(Vector3(wx, 4.4, z + s * (hw + 0.1)), Vector3(1.9, 2.2, 0.06)))
			_put("WinLit", _bxf(Vector3(wx, 4.4, z + s * (hw + 0.11)), Vector3(1.9, 0.3, 0.05)))
			wx += 2.6
		_put("WinDark", _bxf(Vector3(cx + s * (hl + 0.08), 4.4, z), Vector3(0.06, 2.2, 4.6)))
		_put("Lamp", _bxf(Vector3(cx + s * (hl + 0.1), 2.0, z), Vector3(0.06, 0.8, 0.8)))
		_put("Dark", _bxf(Vector3(cx + s * (hl + 0.4), 1.1, z), Vector3(0.6, 0.5, 6.6)))
		for wx2: float in [cx - hl + 4.0, cx + hl - 4.0]:
			for sz: float in [-1.0, 1.0]:
				_put("Wheel", Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(0.75, 0.3, 0.75)), Vector3(wx2 + sz * 1.3, 0.75, z + s * 2.9)))
	_label("MAIN ST", Vector3(cx + hl + 0.14, 6.0, z), Vector3(1, 0, 0), 50, Color(1.0, 0.92, 0.7), g)
	_label("MAIN ST", Vector3(cx - hl - 0.14, 6.0, z), Vector3(-1, 0, 0), 50, Color(1.0, 0.92, 0.7), g)
	# The pole, down and hooked along the roof's side.
	_rod("RodIron", Vector3(cx + 4.0, 6.8, z + 2.4), Vector3(cx - hl - 1.0, 7.3, z + 2.4), 0.09)
	_stunt_rail(nm + "Roof", nm.to_lower() + "_roof", "TROLLEY ROOF", [Vector3(cx - hl + 3.6, 7.45, z), Vector3(cx + hl - 3.6, 7.45, z)], g, INF, false, _mat(Color(0.82, 0.8, 0.74), 0.3, 0.7), 0.1)
	for s: float in [-1.0, 1.0]:
		_edge(Vector3(cx - hl, 6.6, z + s * hw), Vector3(cx + hl, 6.6, z + s * hw), Transform3D.IDENTITY, "TROLLEY ROOF", g)


## Collision only from the ground up to a vehicle body's underside (its
## clearance), so cars meet a plain wall instead of the body's lower edge
## pressing them into the floor (Oct 11).
func _skirt(nm: String, center: Vector3, size: Vector3, g: Node) -> void:
	var sb := StaticBody3D.new()
	sb.name = nm
	sb.position = center
	sb.set_meta("surface", "metal")
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	sb.add_child(cs)
	_own(sb, g)


## The tow truck, its bed tilted up toward the trolleys (a 16 m launch from
## the street to 5 m, over the cab).
func _tow_truck(foot: Vector3, g: Node) -> void:
	var bed := _mat(Color(0.95, 0.75, 0.15), 0.5, 0.3)
	_kicker("TowBed", foot, -PI * 0.5, 16.0, 6.0, 6.0, bed, g, 0.0, "metal")
	var x1 := foot.x + 16.0
	# Its cab, just under the lip, and the bed's ram.
	_bx("TowCab", x1 + 0.6, x1 + 6.4, 0.3, 5.0, foot.z - 2.8, foot.z + 2.8, _mat(Color(0.18, 0.3, 0.62), 0.45, 0.3), g, "metal")
	_skirt("TowCabSkirt", Vector3(x1 + 3.5, 0.15, foot.z), Vector3(5.8, 0.3, 5.6), g)
	_vb("WinDark", x1 + 0.9, x1 + 6.1, 3.0, 4.5, foot.z - 2.85, foot.z + 2.85)
	_vb("Lamp", x1 + 2.0, x1 + 4.0, 5.0, 5.3, foot.z - 1.2, foot.z + 1.2)
	_rod("RodSteel", Vector3(x1 - 6.0, 0.6, foot.z), Vector3(x1 - 2.0, 3.6, foot.z), 0.35)
	for wx: float in [foot.x + 4.0, x1 + 3.4]:
		for s: float in [-1.0, 1.0]:
			_put("Wheel", Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1.0, 0.7, 1.0)), Vector3(wx, 1.0, foot.z + s * 2.9)))
	# Chevrons on the street before it.
	for k in 3:
		_put("YellowLine", _bxf(Vector3(foot.x - 3.0 - k * 2.6, 0.02, foot.z), Vector3(0.5, 0.02, 3.4)))


# ================================================================ the start
## The bus shelter at Main and High Street (the start, on its roof), the
## ramp down past the newspaper boxes, hydrant, bench and planter, and the
## planter launch.
func _start_corner(g0: Node) -> void:
	var g := _group("StartCorner", g0)
	var x0 := -122.0
	var x1 := -100.0
	var z0 := -24.0
	var z1 := -16.0
	var roof := _mat(Color(0.12, 0.42, 0.48), 0.45, 0.35)
	_bx("ShelterRoof", x0, x1, 4.7, 5.2, z0, z1, roof, g, "metal")
	_vb("Cream", x0 - 0.1, x1 + 0.1, 4.4, 4.7, z0 - 0.1, z1 + 0.1)
	for px: float in [x0 + 0.6, (x0 + x1) * 0.5, x1 - 0.6]:
		for pz: float in [z0 + 0.6, z1 - 0.6]:
			_solid_cyl("ShelterPost", 0.3, 4.6, Vector3(px, 2.3, pz), m_iron, g)
	_solid_box("ShelterBack", Vector3(x1 - x0 - 1.2, 3.6, 0.15), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, 2.3, z0 + 0.6)), m_glass, g, "glass")
	_bx("ShelterBench", x0 + 4.0, x1 - 4.0, 0.0, 1.5, z0 + 0.8, z0 + 2.6, m_wood, g, "wood")
	_label("MAIN ST & HIGH ST", Vector3((x0 + x1) * 0.5 + 2.0, 4.55, z1 + 0.13), Vector3(0, 0, 1), 50, Color(0.12, 0.3, 0.34), g)
	# Roof ribs (looks), the bus-stop sign on its pole at the corner.
	var rx2 := x0 + 1.0
	while rx2 < x1 - 0.5:
		_put("Teal", _bxf(Vector3(rx2, 5.21, (z0 + z1) * 0.5), Vector3(0.25, 0.03, z1 - z0 - 0.4)))
		rx2 += 2.0
	_solid_cyl("StopPole", 0.14, 7.0, Vector3(-123.0, 3.5, -14.8), m_iron, g)
	_put("Navy", _bxf(Vector3(-123.0, 6.4, -14.8), Vector3(0.12, 1.4, 1.4)))
	_label("BUS", Vector3(-122.92, 6.4, -14.8), Vector3(1, 0, 0), 60, Color(1.0, 0.9, 0.5), g)
	for k in 3:
		_edge(Vector3(x0, 5.2, z0 if k == 0 else z1), Vector3(x1, 5.2, z0 if k == 0 else z1), Transform3D.IDENTITY, "SHELTER EDGE", g)
	# The ramp down to the sidewalk (east).
	_kicker("ShelterRamp", Vector3(-76, 0, (z0 + z1) * 0.5), PI * 0.5, 24.0, z1 - z0, 5.2, _mat(Color(0.86, 0.84, 0.8), 0.7), g, 0.0, "metal")
	var hx := -100.0
	while hx < -77.0:
		_put("YellowLine", _bxf(Vector3(hx, 5.2 * (-76.0 - hx) / 24.0 + 0.03, z1 - 0.3), Vector3(1.0, 0.02, 0.25), Basis(Vector3.FORWARD, atan2(5.2, 24.0))))
		hx += 2.0
	# Past the newspaper boxes, the hydrant and a bench; then the planter
	# launch (a brick planter with a sloped front) at x -52.
	var cols := [Color(0.2, 0.4, 0.8), Color(0.85, 0.2, 0.15), Color(0.95, 0.75, 0.15)]
	for k in 3:
		_bx("NewsBox", -70.0 + k * 2.6, -68.0 + k * 2.6, 0.0, 2.4, -23.8, -22.0, _mat(cols[k], 0.5, 0.2), g, "metal")
		_put("Glass", _bxf(Vector3(-69.0 + k * 2.6, 1.7, -21.97), Vector3(1.6, 0.8, 0.05)))
	var hp := Vector3(-64, 0, -15.6)
	_solid_cyl("Hydrant", 0.75, 2.4, hp + Vector3(0, 1.2, 0), m_red, g)
	_put("Red", _bxf(hp + Vector3(0, 1.6, 0), Vector3(2.2, 0.45, 0.45)))
	_put("Yellow", _bxf(hp + Vector3(0, 2.5, 0), Vector3(0.9, 0.3, 0.9)))
	_bench(Vector3(-58, 0, -22.6), PI, g, 5.0)
	_kicker("PlanterLaunch", Vector3(-52, 0, -19.2), -PI * 0.5, 8.0, 6.4, 2.4, m_brick, g, 3.0, "concrete")
	_bx("PlanterBox", -41.0, -36.0, 0.0, 2.4, -22.4, -16.0, m_brick, g)
	for k in 10:
		_put("FlowerY" if k % 2 == 0 else "FlowerR", _bxf(Vector3(-40.2 + float(k % 5) * 0.8, 2.6, -21.0 + float(k / 5.0 >= 1.0) * 3.6), Vector3.ONE * 0.4))
	_recovery("RecoverMain", Vector3(-48, 0, -6), -PI * 0.5, g)


# ================================================================ Town Green
func _green(g0: Node) -> void:
	var g := _group("TownGreen", g0)
	# Paths (warm brick pavers) across the slower grass. (Oct 11: they
	# drive flush with the grass now - they stood 4-8.5 cm proud, solid,
	# and that lip threw a drifting car 8-11 m/s up; their looks stand
	# half as proud as before, each a little above the last so crossings
	# don't z-fight.)
	_disc("RingPath", FC, 15.0, 21.0, 0.02, m_pavers, g, "concrete", 40, 0.5, 0.0)
	_path("PathSW", Vector3(-118, 0, -28), FC + Vector3(-13, 0, 15), 7.0, 0.025, g)
	_path("PathW", Vector3(-121, 0, -70), FC + Vector3(-19, 0, 0), 7.0, 0.03, g)
	_path("PathMem", Vector3(-24, 0, -70), FC + Vector3(19, 0, 0), 7.0, 0.0325, g)
	_path("PathGaz", FC + Vector3(-12, 0, -16), GZ + Vector3(5, 0, 16), 7.0, 0.035, g)
	_path("PathBand", FC + Vector3(13, 0, -15), Vector3(-8, 0, -80), 7.0, 0.0375, g)
	_path("PathAisle", Vector3(-8, 0, -82), Vector3(12, 0, -95), 7.0, 0.04, g)
	_path("PathSE", Vector3(8, 0, -26), Vector3(2, 0, -80), 7.0, 0.0425, g)
	_fountain(g)
	_gazebo(g)
	_memorial(g)
	_bandstand(g)
	# Trees on the grass (clear of the paths and features), benches, lamps.
	for p: Vector3 in [Vector3(-112, 0, -48), Vector3(-92, 0, -36), Vector3(-96, 0, -56), Vector3(-110, 0, -110), Vector3(-76, 0, -108),
			Vector3(-60, 0, -106), Vector3(-34, 0, -104), Vector3(-44, 0, -40), Vector3(-46, 0, -50), Vector3(-80, 0, -100),
			Vector3(-118, 0, -84), Vector3(-30, 0, -112), Vector3(4, 0, -110), Vector3(-4, 0, -30), Vector3(-114, 0, -96)]:
		_tree(p, rng.randf_range(11.0, 15.0), g)
	_bench(FC + Vector3(-25.5, 0, 8), PI * 0.5 + 0.35, g)
	for p: Vector3 in [FC + Vector3(16.3, 0, 16.3), FC + Vector3(0, 0, -23), FC + Vector3(-21.6, 0, 7.9), FC + Vector3(-21.6, 0, -7.9), Vector3(-96, 0, -30), Vector3(-8, 0, -27), Vector3(-88, 0, -76)]:
		_lamp(p, g, 6.5)
	_recovery("RecoverGreen", FC + Vector3(0, 0.05, 18), PI, g)
	_sfx_loop("GreenWind", "res://assets/sfx/wind_loop.wav", Vector3(-58, 6, -80), -26.0, 40.0, g)


## The dry fountain: a blue-tiled bowl, a rolled granite rim (its top a
## round rail, P on it) with a notch to drive in, a tiered centre.
func _fountain(g: Node) -> void:
	_disc("FountainBowl", FC, 0.0, 10.4, 0.03, m_basin, g, "tile", 40, 0.5, 0.0)
	var segs := 36
	var r_in0 := 9.8
	var r_in1 := 11.4
	var r_out1 := 12.6
	var r_out0 := 14.8
	var h := 1.0
	for i in segs:
		var a0 := TAU * float(i) / segs
		var a1 := TAU * float(i + 1) / segs
		var mid := (a0 + a1) * 0.5
		# The notch: the south side (toward Main Street) is open.
		if absf(wrapf(mid, -PI, PI)) < 0.3:
			continue
		var pts := PackedVector3Array()
		for a: float in [a0, a1]:
			var dv := Vector3(sin(a), 0, cos(a))
			pts.append(dv * r_in0)
			pts.append(dv * r_in1 + Vector3.UP * h)
			pts.append(dv * r_out1 + Vector3.UP * h)
			pts.append(dv * r_out0)
		_hull_body("Rim%d" % i, pts, Transform3D(Basis.IDENTITY, FC + Vector3.UP * 0.02), m_granite, g)
	var rim: Array = []
	for k in 31:
		var a := lerpf(0.36, TAU - 0.36, float(k) / 30.0)
		rim.append(FC + Vector3(sin(a) * 12.0, h + 0.08, cos(a) * 12.0))
	_stunt_rail("FountainRim", "fountain_rim", "FOUNTAIN RIM", rim, g, INF, false, _mat(Color(0.82, 0.8, 0.76), 0.4, 0.3), 0.14)
	# The centre: column, a dry upper bowl, the finial.
	_solid_cyl("FountainColumn", 2.4, 3.2, FC + Vector3(0, 1.6, 0), m_granite, g)
	_solid_cyl("FountainUpper", 4.6, 0.8, FC + Vector3(0, 3.6, 0), m_granite, g, 4.6)
	_solid_cyl("FountainFinial", 0.9, 2.6, FC + Vector3(0, 5.3, 0), m_bronze, g, 0.6)
	_put("Granite", _bxf(FC + Vector3(0, 6.9, 0), Vector3(1.4, 0.6, 1.4)))
	_own(_mi("FinialBall", _sphere(0.9, 12), m_bronze, Transform3D(Basis.IDENTITY, FC + Vector3(0, 7.8, 0))), g)
	for k in 8:
		var a := TAU * k / 8.0
		_put("Granite", _bxf(FC + Vector3(sin(a) * 4.4, 3.95, cos(a) * 4.4), Vector3(1.2, 0.3, 1.2), Basis(Vector3.UP, a)))


## The gazebo: a white octagonal platform (ramps south and east), eight
## posts (precision gaps), a balustrade on three sides, a cone roof, a
## lantern; O hangs up inside the roof.
func _gazebo(g: Node) -> void:
	var top := 1.2
	var oct := PackedVector3Array()
	for k in 8:
		var a := deg_to_rad(22.5 + 45.0 * k)
		oct.append(Vector3(sin(a) * 9.6, 0, cos(a) * 9.6))
		oct.append(Vector3(sin(a) * 9.6, top, cos(a) * 9.6))
	_hull_body("GazeboFloor", oct, Transform3D(Basis.IDENTITY, GZ), m_white_wood, g, "wood")
	var deck := PackedVector3Array()
	for k in 8:
		var a := deg_to_rad(22.5 + 45.0 * k)
		deck.append(Vector3(sin(a) * 8.9, 0, cos(a) * 8.9))
		deck.append(Vector3(sin(a) * 8.9, 0.03, cos(a) * 8.9))
	_own(_mi("GazeboDeck", _hull_mesh(deck), m_wood, Transform3D(Basis.IDENTITY, GZ + Vector3(0, top, 0))), g)
	_kicker("GazeboRampS", GZ + Vector3(0, 0, 8.85 + 6.0), 0.0, 6.0, 6.0, top, m_wood, g, 0.0, "wood")
	_kicker("GazeboRampE", GZ + Vector3(8.85 + 6.0, 0, 0), PI * 0.5, 6.0, 6.0, top, m_wood, g, 0.0, "wood")
	var r := 8.6
	for k in 8:
		var a := deg_to_rad(22.5 + 45.0 * k)
		_solid_cyl("GazeboPost", 0.35, 6.2, GZ + Vector3(sin(a) * r, top + 3.1, cos(a) * r), m_white_wood, g)
	# Balustrades on the north-east, north and west sides.
	for side: float in [135.0, 180.0, 270.0]:
		var a0 := deg_to_rad(side - 22.5)
		var a1 := deg_to_rad(side + 22.5)
		var p0 := GZ + Vector3(sin(a0) * r, top, cos(a0) * r)
		var p1 := GZ + Vector3(sin(a1) * r, top, cos(a1) * r)
		var d := p1 - p0
		_solid_box("Balustrade", Vector3(0.3, 1.0, d.length() - 0.6), Transform3D(Basis(Vector3.UP, _yaw_of(d)), (p0 + p1) * 0.5 + Vector3.UP * 0.5), m_white_wood, g, "wood")
		_rod("RodWhite", p0 + Vector3.UP * 1.05, p1 + Vector3.UP * 1.05, 0.14)
	# The ring beam and the cone roof (solid: you can land on it).
	for k in 8:
		var a0 := deg_to_rad(22.5 + 45.0 * k)
		var a1 := deg_to_rad(22.5 + 45.0 * (k + 1))
		_rod("RodWhite", GZ + Vector3(sin(a0) * r, top + 6.3, cos(a0) * r), GZ + Vector3(sin(a1) * r, top + 6.3, cos(a1) * r), 0.3)
	var cone := PackedVector3Array()
	for k in 8:
		var a := deg_to_rad(22.5 + 45.0 * k)
		cone.append(Vector3(sin(a) * 10.4, 0, cos(a) * 10.4))
	cone.append(Vector3(0, 4.6, 0))
	_hull_body("GazeboRoof", cone, Transform3D(Basis.IDENTITY, GZ + Vector3(0, top + 6.5, 0)), _mat(Color(0.3, 0.5, 0.42), 0.6), g, "metal")
	_own(_mi("GazeboSpire", _cyl(0.1, 2.2, 0.0, 6), m_bronze, Transform3D(Basis.IDENTITY, GZ + Vector3(0, top + 12.2, 0))), g)
	_rod("RodIron", GZ + Vector3(0, top + 6.5, 0), GZ + Vector3(0, top + 5.6, 0), 0.05)
	_put("Lamp", _bxf(GZ + Vector3(0, top + 5.2, 0), Vector3(0.7, 0.9, 0.7)))
	_light("GazeboLamp", GZ + Vector3(0, top + 4.6, 0), Color(1.0, 0.8, 0.52), 1.4, 12.0, g)


## The memorial: a granite deck 3 m up, a stair set down to the sidewalk
## (two handrails), a ramp off the back, ledges on its sides, the obelisk.
func _memorial(g: Node) -> void:
	var c := Vector3(-24, 0, -46)
	var h := 3.0
	_bx("MemorialDeck", c.x - 12, c.x + 12, 0.0, h, c.z - 10, c.z + 10, m_granite, g)
	# The stairs: a ramp with painted treads (south, down to the sidewalk).
	var sw := 10.0
	_kicker("MemorialStairs", Vector3(c.x, 0, c.z + 10 + 12), 0.0, 12.0, sw, h, m_granite, g, 0.0, "concrete")
	for k in 12:
		var t := (float(k) + 0.5) / 12.0
		_put("Dark" if k % 2 == 0 else "Trim", _bxf(Vector3(c.x, h * (1.0 - t) + 0.02, c.z + 10 + 12.0 * t), Vector3(sw - 0.2, 0.02, 0.5), Basis(Vector3.RIGHT, -atan2(h, 12.0))))
	for s: float in [-1.0, 1.0]:
		var hx := c.x + s * (sw * 0.5 - 0.6)
		_stunt_rail("MemorialRail%d" % int(s + 1.0), "memorial_rail_%d" % int(s + 1.0), "MEMORIAL HANDRAIL", [Vector3(hx, h + 1.0, c.z + 10.0), Vector3(hx, 1.0, c.z + 22.0)], g, 0.0, false, m_bronze)
	_kicker("MemorialRamp", Vector3(c.x, 0, c.z - 10 - 14), PI, 14.0, 12.0, h, m_granite, g, 0.0, "concrete")
	for s: float in [-1.0, 1.0]:
		_edge(Vector3(c.x + s * 12.0, h, c.z - 10), Vector3(c.x + s * 12.0, h, c.z + 10), Transform3D.IDENTITY, "MEMORIAL LEDGE", g)
	_vb("Trim", c.x - 12.2, c.x + 12.2, h - 0.25, h + 0.02, c.z - 10.2, c.z + 10.2)
	# The obelisk on its plinth (square).
	_bx("Plinth", c.x - 3.0, c.x + 3.0, h, h + 1.6, c.z - 3.0, c.z + 3.0, m_granite, g)
	var ob := StaticBody3D.new()
	ob.name = "Obelisk"
	ob.position = Vector3(c.x, h + 1.6 + 8.0, c.z)
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.6, 16.0, 2.6)
	cs.shape = bs
	ob.add_child(cs)
	ob.add_child(_mi("Mesh", _cyl(1.85, 16.0, 1.2, 4), _mat(Color(0.86, 0.84, 0.8), 0.6), Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3.ZERO)))
	ob.add_child(_mi("Tip", _cyl(0.0, 1.8, 1.2, 4), _mat(Color(0.86, 0.84, 0.8), 0.6), Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(0, 8.0 + 0.9, 0))))
	_own(ob, g)
	_label("1785", Vector3(c.x, h + 0.9, c.z + 3.05), Vector3(0, 0, 1), 80, Color(0.95, 0.85, 0.55), g)
	for s: float in [-1.0, 1.0]:
		_put("Leaf", _bxf(Vector3(c.x + s * 2.0, h + 1.8, c.z + 3.3), Vector3(0.8, 0.8, 0.4)))
		_solid_cyl("FlagPole", 0.15, 12.0, Vector3(c.x + s * 10.5, h + 6.0, c.z - 8.5), m_chrome, g)
		_put("Red" if s < 0.0 else "Navy", _bxf(Vector3(c.x + s * 10.5 + 2.2, h + 10.6, c.z - 8.5), Vector3(4.2, 2.6, 0.06)))
		_put("White", _bxf(Vector3(c.x + s * 10.5 + 2.2, h + 10.6, c.z - 8.48), Vector3(4.2, 0.5, 0.06)))


## The bandstand: a stage 2 m up with wide front steps and the band shell
## behind it (a quarter pipe you can ride, its lip held with Y).
func _bandstand(g: Node) -> void:
	var c := Vector3(-8, 0, -97)
	var h := 2.0
	_bx("Stage", c.x - 12, c.x + 12, 0.0, h, c.z - 8, c.z + 8, m_white_wood, g, "wood")
	var deck := _bx("StageDeck", c.x - 11.8, c.x + 11.8, h, h + 0.02, c.z - 7.8, c.z + 7.8, m_wood, g, "wood")
	_flush_box(deck, Vector3(23.6, 0.02, 15.6), h)
	_kicker("StageSteps", Vector3(c.x, 0, c.z + 8 + 8), 0.0, 8.0, 16.0, h, m_white_wood, g, 0.0, "wood")
	var qp := _quarter_pipe("BandShell", Vector3(c.x, h, c.z), 0.0, 6.5, 22.0, _mat(Color(0.95, 0.92, 0.86), 0.55), g, 84.0, 1.5, "wood")
	_lip("BandShellLip", "band_shell", "BAND SHELL LIP", qp[1], qp[2], qp[3], g)
	# Its ribs, a little crown, bunting.
	# The crown along the back of the shell's deck (a wall), its stripes.
	var top := h + 6.5 * (1.0 - cos(deg_to_rad(84.0)))
	_bx("ShellCrown", c.x - 11.0, c.x + 11.0, top, top + 3.0, c.z - 8.0, c.z - 7.7, _mat(Color(0.95, 0.92, 0.86), 0.55), g, "wood")
	for k in 5:
		var x := c.x - 8.8 + k * 4.4
		_put("Red" if k % 2 == 0 else "Navy", _bxf(Vector3(x, top + 1.5, c.z - 7.66), Vector3(3.8, 2.4, 0.05)))
	_label("EAST HAVEN BAND", Vector3(c.x, top + 3.6, c.z - 7.7), Vector3(0, 0, 1), 110, Color(0.98, 0.86, 0.45), g)


# ================================================================ bus terminal
func _terminal(g0: Node) -> void:
	var g := _group("Terminal", g0)
	# The hall along the north (cream brick), with a notch in its south wall
	# behind the bench: the laptop alcove.
	var hz0 := -117.0
	var hz1 := -103.0
	_bx("HallW", 12.0, 54.0, 0.0, 15.6, hz0, hz1, m_brick3, g)
	_bx("HallE", 60.0, 108.0, 0.0, 15.6, hz0, hz1, m_brick3, g)
	_bx("HallMid", 54.0, 60.0, 0.0, 15.6, hz0, hz1 - 3.0, m_brick3, g)
	_bx("HallRoof", 12.0, 108.0, 15.6, 16.0, hz0, hz1, m_roof, g)
	_bx("AlcoveCap", 54.0, 60.0, 2.6, 15.6, hz1 - 3.0, hz1, m_brick3, g)
	_vb("Trim", 11.7, 108.3, 14.6, 15.4, hz0 - 0.3, hz1 + 0.3)
	_windows(Vector3(12, 0, hz1), Vector3(42, 0, hz1), Vector3(0, 0, 1), 10.6, 14.0, 6.0, 3.2, 2.6, 0.5)
	_windows(Vector3(78, 0, hz1), Vector3(108, 0, hz1), Vector3(0, 0, 1), 10.6, 14.0, 6.0, 3.2, 2.6, 0.5)
	_label("EAST HAVEN BUS TERMINAL", Vector3(60, 12.6, hz1 + 0.16), Vector3(0, 0, 1), 220, Color(0.12, 0.32, 0.4), g)
	_put("Lamp", _bxf(Vector3(57, 2.4, hz1 - 2.9), Vector3(4.0, 0.1, 0.6)))
	_light("AlcoveLight", Vector3(57, 2.0, hz1 - 1.5), Color(1.0, 0.8, 0.5), 1.0, 7.0, g)
	# The aisle's canopy on its column line (the outer aisle: green to
	# riverfront under cover).
	var az1 := -88.0
	_bx("AisleCanopy", 12.0, 108.0, 9.4, 10.0, hz1, az1, _mat(Color(0.18, 0.36, 0.4), 0.5, 0.3), g, "metal")
	_vb("Cream", 11.8, 108.2, 9.0, 9.4, az1 - 0.6, az1 + 0.2)
	var x := 18.0
	while x < 106.0:
		_solid_cyl("AisleColumn", 0.55, 9.4, Vector3(x, 4.7, az1 + 0.2), m_cream, g)
		_put("CoolLamp", _bxf(Vector3(x + 6.0, 9.36, (hz1 + az1) * 0.5), Vector3(4.0, 0.06, 1.2)))
		x += 12.0
	_light("AisleLightW", Vector3(36, 8.0, -95), Color(1.0, 0.86, 0.66), 1.6, 26.0, g)
	_light("AisleLightE", Vector3(84, 8.0, -95), Color(1.0, 0.86, 0.66), 1.6, 26.0, g)
	# Ticket booths (ride up their fronts, off the top) and luggage carts.
	for bx: float in [30.0, 70.0]:
		_kicker("BoothFront%d" % int(bx), Vector3(bx - 7.0, 0, hz1 + 2.5), -PI * 0.5, 5.0, 5.0, 3.0, _mat(Color(0.75, 0.88, 0.95, 0.85), 0.1, 0.2), g, 0.0, "glass")
		_bx("Booth%d" % int(bx), bx - 2.0, bx + 4.0, 0.0, 3.0, hz1, hz1 + 5.0, m_teal, g, "metal")
		_vb("Cream", bx - 2.1, bx + 4.1, 3.0, 3.3, hz1, hz1 + 5.1)
		_label("TICKETS", Vector3(bx + 1.0, 2.2, hz1 + 5.06), Vector3(0, 0, 1), 70, Color(1.0, 0.95, 0.8), g)
	for cx: float in [44.0, 94.0]:
		_kicker("CartRamp%d" % int(cx), Vector3(cx - 4.0, 0, hz1 + 2.2), -PI * 0.5, 4.0, 3.6, 1.4, m_steel, g, 0.0, "metal")
		_bx("LuggageCart%d" % int(cx), cx, cx + 6.0, 0.4, 1.4, hz1 + 0.4, hz1 + 4.0, _mat(Color(0.2, 0.42, 0.78), 0.5, 0.4), g, "metal")
		_rod("RodSteel", Vector3(cx + 6.0, 1.4, hz1 + 0.6), Vector3(cx + 6.0, 3.0, hz1 + 0.6), 0.08)
		_rod("RodSteel", Vector3(cx + 6.0, 1.4, hz1 + 3.8), Vector3(cx + 6.0, 3.0, hz1 + 3.8), 0.08)
		_rod("RodSteel", Vector3(cx + 6.0, 3.0, hz1 + 0.6), Vector3(cx + 6.0, 3.0, hz1 + 3.8), 0.08)
		for wx: float in [cx + 0.8, cx + 5.2]:
			_put("Wheel", Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(0.4, 0.3, 0.4)), Vector3(wx, 0.4, hz1 + 3.6)))
	# The benches (lower locks): seats 2 m up, cantilevered from the wall;
	# the laptop sits under the middle one, in the alcove behind it.
	for bx: float in [52.0, 78.0]:
		_bx("TermBench%d" % int(bx), bx, bx + 10.0, 2.0, 2.4, hz1, hz1 + 3.0, m_wood, g, "wood")
		_bx("TermBenchBack%d" % int(bx), bx, bx + 10.0, 2.4, 4.4, hz1 + 0.05, hz1 + 0.45, m_wood, g, "wood")
		for lx: float in [bx + 0.6, bx + 9.4]:
			_bx("BenchLeg", lx - 0.2, lx + 0.2, 0.0, 2.0, hz1, hz1 + 0.5, m_iron, g, "metal")
		_stunt_rail("TermBenchRail%d" % int(bx), "term_bench_%d" % int(bx), "TERMINAL BENCH", [Vector3(bx + 0.3, 2.5, hz1 + 2.9), Vector3(bx + 9.7, 2.5, hz1 + 2.9)], g, INF, false, m_steel, 0.1)
	_recovery("RecoverTerminal", Vector3(62, 0, -93.5), -PI * 0.5, g)
	# Bus bays: two lines of parked buses either side of the island shelter.
	for e: Array in [[49.0, -74.0, "bus_a1", 1.0], [85.0, -74.0, "bus_a2", 1.0], [49.0, -48.0, "bus_b1", -1.0], [85.0, -48.0, "bus_b2", -1.0]]:
		_bus("Bus_" + str(e[2]), Vector3(float(e[0]), 0, float(e[1])), str(e[2]), float(e[3]), g)
	# The island: a rolled curb, posts down its middle, the shelter canopy
	# over it with a rail along each edge (the terminal shelter rails).
	_curb("Island", Vector3(60, 0, -61), 0.0, Vector3(80.0, 0.3, 7.0), m_paving, g, 0.9)
	_bx("ShelterCanopy", 22.0, 102.0, 9.6, 10.2, -70.5, -51.5, _mat(Color(0.14, 0.38, 0.44), 0.5, 0.35), g, "metal")
	_vb("Cream", 21.8, 102.2, 9.3, 9.6, -70.7, -51.3)
	x = 26.0
	while x < 100.0:
		_solid_cyl("ShelterPost", 0.4, 9.4, Vector3(x, 4.9, -61), m_cream, g)
		_put("CoolLamp", _bxf(Vector3(x + 6.0, 9.26, -61), Vector3(4.0, 0.06, 1.6)))
		x += 12.0
	# The shelter rails: along both edges, a metre out over the bus roofs'
	# racks (the roof corridor beneath them), on brackets.
	for zz: float in [-71.5, -50.5]:
		_stunt_rail("ShelterRail%d" % int(-zz), "shelter_%d" % int(-zz), "TERMINAL SHELTER RAIL", [Vector3(23, 10.45, zz), Vector3(101, 10.45, zz)], g, INF, false, m_chrome, 0.13)
		var edge_z := -70.5 if zz < -61.0 else -51.5
		var bx3 := 26.0
		while bx3 < 100.0:
			_rod("RodSteel", Vector3(bx3, 10.0, edge_z), Vector3(bx3, 10.32, zz), 0.07)
			bx3 += 6.0
	_light("CanopyLight", Vector3(60, 8.5, -61), Color(0.88, 0.94, 1.0), 1.4, 32.0, g)
	# The planter launch onto the B line (the street line's first kick).
	_kicker("TermPlanter", Vector3(12, 0, -48), -PI * 0.5, 12.0, 7.0, 5.5, m_brick, g, 0.0, "concrete")
	for s: float in [-1.0, 1.0]:
		_bx("PlanterBed", 10.0, 24.0, 0.0, 1.0, -48.0 + s * 3.5 + (0.0 if s > 0.0 else -1.6), -48.0 + s * 3.5 + (1.6 if s > 0.0 else 0.0), m_brick, g)
		for k in 9:
			_put("FlowerY" if k % 2 == 0 else ("FlowerR" if k % 3 == 0 else "FlowerW"), _bxf(Vector3(11.0 + k * 1.5, 1.2, -48.0 + s * 4.3), Vector3.ONE * 0.5))
	# Bay paint, the gate numbers.
	for zz: float in [-79.0, -69.0, -53.0, -43.0]:
		var bx2 := 26.0
		while bx2 < 98.0:
			_put("YellowLine", _bxf(Vector3(bx2 + 1.5, 0.015, zz), Vector3(3.0, 0.02, 0.25)))
			bx2 += 5.0
	_sfx_loop("BusVents", "res://assets/sfx/hum_loop.wav", Vector3(60, 4, -61), -16.0, 18.0, g)


## A parked bus along x (30 long, 8 wide, roof 6.8): white and sea blue,
## a roof rack rail along the top.
func _bus(nm: String, c: Vector3, rail_id: String, rack_side: float, g: Node) -> void:
	var hl := 15.0
	var hw := 4.0
	var y0 := 0.5
	var y1 := 6.8
	_bx(nm, c.x - hl, c.x + hl, y0, y1, c.z - hw, c.z + hw, m_white, g, "metal")
	_skirt(nm + "Skirt", Vector3(c.x, y0 * 0.5, c.z), Vector3(hl * 2.0, y0, hw * 2.0), g)
	_vb("Teal", c.x - hl - 0.05, c.x + hl + 0.05, y0 + 0.2, 2.4, c.z - hw - 0.05, c.z + hw + 0.05)
	_vb("Navy", c.x - hl - 0.06, c.x + hl + 0.06, 2.4, 2.7, c.z - hw - 0.06, c.z + hw + 0.06)
	for s: float in [-1.0, 1.0]:
		_vb("WinDark", c.x - hl + 1.5, c.x + hl - 1.5, 3.3, 5.6, c.z + s * hw - 0.08, c.z + s * hw + 0.08)
		var wx := c.x - hl + 3.0
		while wx < c.x + hl - 2.0:
			_vb("WinFrame", wx - 0.12, wx + 0.12, 3.3, 5.6, c.z + s * hw - 0.1, c.z + s * hw + 0.1)
			wx += 3.4
		for wx2: float in [c.x - hl + 4.5, c.x + hl - 5.5]:
			_put("Wheel", Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1.25, 0.8, 1.25)), Vector3(wx2, 1.25, c.z + s * (hw - 0.3))))
		_vb("WinDark", c.x + s * hl - 0.08, c.x + s * hl + 0.08, 3.0, 5.8, c.z - hw + 0.6, c.z + hw - 0.6)
		_vb("Lamp", c.x + s * hl - 0.1, c.x + s * hl + 0.1, 1.2, 1.7, c.z - hw + 0.4, c.z - hw + 1.6)
		_vb("Lamp", c.x + s * hl - 0.1, c.x + s * hl + 0.1, 1.2, 1.7, c.z + hw - 1.6, c.z + hw - 0.4)
		_label("EAST HAVEN", Vector3(c.x + s * (hl + 0.12), 6.2, c.z), Vector3(s, 0, 0), 70, Color(1.0, 0.75, 0.25), g)
	_curb(nm + "Vent", Vector3(c.x - 1.5, y1, c.z - rack_side * 1.0), 0.0, Vector3(9.0, 0.5, 3.6), m_steel, g, 0.6)
	_stunt_rail(nm + "Rack", rail_id, "BUS ROOF RACK", [Vector3(c.x - hl + 1.5, y1 + 0.55, c.z + rack_side * 2.5), Vector3(c.x + hl - 1.5, y1 + 0.55, c.z + rack_side * 2.5)], g, y1, false, m_chrome, 0.11)
	for s: float in [-1.0, 1.0]:
		_edge(Vector3(c.x - hl, y1, c.z + s * hw), Vector3(c.x + hl, y1, c.z + s * hw), Transform3D.IDENTITY, "BUS ROOF EDGE", g)


# ================================================================ riverfront
## The boardwalk railing (the signature rail) from the north dock's T-head
## to the south dock's, along the docks and the shore; the docks, their
## pier gaps and T-heads, bollards, boats; the seawall.
func _riverfront(g0: Node) -> void:
	var g := _group("Riverfront", g0)
	var north_z := -56.4    # the north dock's south edge rail line
	var south_z := 40.4     # the south dock's north edge rail line
	var rx := SHORE - 0.4
	var rc := 8.0      # corner radius
	# The seawall face under the boardwalk's edge.
	_bx("Seawall", SHORE - 1.5, SHORE, -7.0, -0.05, -117.0, 40.0, m_granite, g)
	# The docks: stems x 130..162 (16 wide) with a 7 m pier gap, T-heads
	# x 162..186, corner fill decks where the railing turns.
	for e: Array in [["N", -72.0, -56.0, -84.0, -44.0], ["S", 40.0, 56.0, 24.0, 56.0]]:
		var tag: String = e[0]
		var z0: float = e[1]
		var z1: float = e[2]
		var tz0: float = e[3]
		var tz1: float = e[4]
		_bx("Dock%sStemA" % tag, SHORE, 146.0, -0.6, 0.0, z0, z1, m_dock, g, "wood")
		_bx("Dock%sStemB" % tag, 153.0, 162.0, -0.6, 0.0, z0, z1, m_dock, g, "wood")
		_bx("Dock%sHead" % tag, 162.0, 186.0, -0.6, 0.0, tz0, tz1, m_dock, g, "wood")
		var fz0 := z1 if tag == "N" else z0 - rc
		_bx("Dock%sCorner" % tag, SHORE, SHORE + rc, -0.6, 0.0, fz0, fz0 + rc, m_dock, g, "wood")
		# Pilings (down into the water) and bollards on the open edges.
		var px := SHORE + 3.0
		while px < 186.0:
			if px < 145.0 or px > 154.0:
				for pz: float in [z0 + 0.4, z1 - 0.4] if px < 162.0 else [tz0 + 0.4, tz1 - 0.4]:
					_rod("RodWood", Vector3(px, -6.0, pz), Vector3(px, -0.55, pz), 0.4)
			px += 6.0
		var open_z := z0 if tag == "N" else z1
		for bx: float in [134.0, 142.0, 157.0]:
			_solid_cyl("Bollard", 0.55, 1.2, Vector3(bx, 0.6, open_z + (1.2 if tag == "N" else -1.2)), m_iron, g)
		for bz: float in [tz0 + 4.0, (tz0 + tz1) * 0.5 + 8.0, tz1 - 4.0]:
			_solid_cyl("Bollard", 0.55, 1.2, Vector3(184.2, 0.6, bz), m_iron, g)
		# The pier gap's warning paint.
		for gx: float in [145.4, 153.6]:
			_vb("YellowLine", gx - 0.4, gx + 0.4, 0.0, 0.03, z0, z1)
		# The signature start ramp on the T-head, in line with the rail end
		# (drive west up it, Y over its lip), and its painted lane.
		var rz := north_z if tag == "N" else south_z
		# (Y grabs it from the deck too: drive west along the line, Y by the
		# gold marker.)
		_vb("YellowLine", 170.6, 178.0, 0.0, 0.03, rz - 2.2, rz - 1.9)
		_vb("YellowLine", 170.6, 178.0, 0.0, 0.03, rz + 1.9, rz + 2.2)
		for k in 4:
			for sd: float in [-1.0, 1.0]:
				_put("YellowLine", _bxf(Vector3(181.0 - k * 2.4 + 0.5, 0.02, rz + sd * 0.8), Vector3(1.8, 0.02, 0.4), Basis(Vector3.UP, sd * 0.6)))
		_label("SIGNATURE RAIL", Vector3(171.0, 2.6, rz), Vector3(1, 0, 0), 90, Color(1.0, 0.82, 0.25), g)
		_solid_cyl("SigPost", 0.2, 2.2, Vector3(170.9, 1.1, rz + 3.4), m_yellow, g)
		_recovery("RecoverDock%s" % tag, Vector3(138.0, 0, (z0 + z1) * 0.5 + (-3.0 if tag == "N" else 3.0)), PI * 0.5, g)
	# The railing's path: north T-head -> along the north dock -> round the
	# corner -> down the shore -> round -> along the south dock -> T-head.
	var pts: Array = [Vector3(170, RAIL_Y, north_z)]
	for k in 7:
		var a := lerpf(0.0, PI * 0.5, float(k) / 6.0)
		pts.append(Vector3(rx + rc - sin(a) * rc, RAIL_Y, north_z + rc - cos(a) * rc))
	for k in 7:
		var a := lerpf(0.0, PI * 0.5, float(k) / 6.0)
		pts.append(Vector3(rx + rc - cos(a) * rc, RAIL_Y, south_z - rc + sin(a) * rc))
	pts.append(Vector3(170, RAIL_Y, south_z))
	_stunt_rail("BoardwalkRailing", "boardwalk_railing", "BOARDWALK RAILING", pts, g, INF, true, null, 0.14)
	# Its balustrade (solid, weathered white), with posts, on deck only (it
	# leaves the pier gaps open; the rail spans them).
	var post_xf: Array = []
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var segs: Array = [[a, b]]
		if absf(a.z - b.z) < 0.01 and (a.x > 150.0 or b.x > 150.0):
			# The dock runs, split round the pier gap.
			segs = [[Vector3(maxf(a.x, b.x), 0, a.z), Vector3(153.6, 0, a.z)], [Vector3(145.4, 0, a.z), Vector3(minf(a.x, b.x), 0, a.z)]]
		for sg: Array in segs:
			var p0 := Vector3((sg[0] as Vector3).x, 0, (sg[0] as Vector3).z)
			var p1 := Vector3((sg[1] as Vector3).x, 0, (sg[1] as Vector3).z)
			var d := p1 - p0
			if d.length() < 0.3:
				continue
			_solid_box("Balustrade", Vector3(0.32, 0.95, d.length() + 0.25), Transform3D(Basis(Vector3.UP, _yaw_of(d)), (p0 + p1) * 0.5 + Vector3.UP * 0.475), m_white_wood, g, "wood")
			var n := maxi(1, int(d.length() / 3.0))
			for k in n + 1:
				post_xf.append(p0 + d * (float(k) / n))
	for p: Vector3 in post_xf:
		_put("WhiteWood", _bxf(p + Vector3.UP * 0.55, Vector3(0.5, 1.1, 0.5)))
	# The plain railing north of the north dock (the boardwalk's edge).
	_bx("BalustradeNorth", rx - 0.16, rx + 0.16, 0.0, 0.95, -117.0, -72.0, m_white_wood, g, "wood")
	_stunt_rail("NorthRailing", "north_railing", "BOARDWALK RAIL", [Vector3(rx, RAIL_Y, -115.5), Vector3(rx, RAIL_Y, -72.5)], g, INF, false, m_white_wood, 0.13)
	var pz2 := -116.0
	while pz2 < -72.0:
		_put("WhiteWood", _bxf(Vector3(rx, 0.55, pz2), Vector3(0.5, 1.1, 0.5)))
		pz2 += 3.0
	# Moored boats: one along the north dock's open side, one off the south
	# T-head (deck and cabin-roof transfers).
	_boat("BoatN", Vector3(146, 0, -77.5), 0.0, Color(0.15, 0.3, 0.55), g)
	_boat("BoatS", Vector3(190.5, 0, 43), PI * 0.5, Color(0.7, 0.15, 0.12), g)
	# The boardwalk itself: benches facing the water, lamps, a bait kiosk,
	# a coin telescope.
	for z: float in [-100.0, -30.0, 0.0, 30.0, 90.0]:
		_bench(Vector3(110.5, 0, z), -PI * 0.5, g)
	var lz := -110.0
	while lz < 115.0:
		_lamp(Vector3(113.0, 0, lz), g, 6.5)
		lz += 25.0
	_bx("BaitShack", 110.0, 118.0, 0.0, 4.0, -116.0, -109.0, m_teal, g)
	_bx("BaitShackRoof", 109.5, 118.5, 4.0, 4.5, -116.5, -108.5, m_white_wood, g)
	_label("BAIT & TACKLE", Vector3(114, 3.2, -108.95), Vector3(0, 0, 1), 70, Color(1.0, 0.95, 0.85), g)
	_solid_cyl("Telescope", 0.25, 2.6, Vector3(127.6, 1.3, -14), m_chrome, g)
	_put("Steel", _bxf(Vector3(127.6, 2.8, -14), Vector3(0.6, 0.6, 1.4)))
	_light("BoardwalkLightN", Vector3(118, 5.0, -64), Color(1.0, 0.82, 0.55), 1.2, 22.0, g)
	_light("BoardwalkLightS", Vector3(118, 5.0, 48), Color(1.0, 0.82, 0.55), 1.2, 22.0, g)
	_sfx_loop("Waves", "res://assets/sfx/waves_loop.wav", Vector3(140, 0, -10), -14.0, 40.0, g)
	_sfx_loop("Gulls", "res://assets/sfx/gulls_loop.wav", Vector3(160, 10, 60), -20.0, 40.0, g)


## A moored motor boat: hull (deck just under the dock), cabin (its roof a
## transfer), a little mast, solid; `yaw` 0 = along x.
func _boat(nm: String, c: Vector3, yaw: float, col: Color, g: Node) -> void:
	var b := Basis(Vector3.UP, yaw)
	var xf := Transform3D(b, c)
	var hull := PackedVector3Array([Vector3(-11, -2.4, -2.6), Vector3(-11, -2.4, 2.6), Vector3(7, -2.4, -2.4), Vector3(7, -2.4, 2.4),
		Vector3(-11.5, -0.3, -3.6), Vector3(-11.5, -0.3, 3.6), Vector3(8, -0.3, -3.4), Vector3(8, -0.3, 3.4), Vector3(13, -0.3, 0), Vector3(11, -2.0, 0)])
	_hull_body(nm, hull, xf, m_white, g, "wood")
	_put("Plank", _bxf(c + b * Vector3(-1.5, -0.28, 0), Vector3(18.5, 0.04, 6.4), b))
	_put("Navy" if col.b > 0.4 else "Red", _bxf(c + b * Vector3(-1.2, -0.9, 0), Vector3(19.0, 0.4, 7.25), b))
	var cab := _mat(Color(0.95, 0.95, 0.92), 0.5)
	var sb := _solid_box(nm + "Cabin", Vector3(7.0, 3.0, 5.0), Transform3D(b, c + b * Vector3(1.0, 1.2, 0)), cab, g, "wood")
	sb.set_meta("surface", "wood")
	_solid_box(nm + "CabinRoof", Vector3(7.6, 0.3, 5.6), Transform3D(b, c + b * Vector3(1.0, 2.85, 0)), _mat(col, 0.5), g, "wood")
	for s: float in [-1.0, 1.0]:
		_put("WinDark", _bxf(c + b * Vector3(1.0, 1.8, s * 2.52), Vector3(5.2, 1.0, 0.05), b))
	_rod("RodWhite", c + b * Vector3(-3.0, 3.0, 0), c + b * Vector3(-3.0, 10.0, 0), 0.14)
	_put("Red", _bxf(c + b * Vector3(-2.4, 9.4, 0), Vector3(1.2, 0.7, 0.04), b))
	for s: float in [-1.0, 1.0]:
		_edge(Vector3(-2.5, 3.0, s * 2.8), Vector3(4.5, 3.0, s * 2.8), xf, "CABIN ROOF", g)


# ================================================================ the beach
## The town beach south of the south dock: dry sand, a slope into the water,
## the dune (a sandy quarter pipe), the lifeguard stand (a launch tower),
## the giant sand bucket and spade, umbrellas, towels, gulls.
func _beach(g0: Node) -> void:
	var g := _group("Beach", g0)
	_floor("Sand", Rect2(SHORE, 56, 32, 61), 0.0, m_sand, g, "sand")
	var pts := PackedVector3Array([Vector3(0, 0, 0), Vector3(0, 0, 61), Vector3(32, -3.4, 0), Vector3(32, -3.4, 61),
		Vector3(0, -4.0, 0), Vector3(0, -4.0, 61), Vector3(32, -4.0, 0), Vector3(32, -4.0, 61)])
	_hull_body("SandSlope", pts, Transform3D(Basis.IDENTITY, Vector3(162, 0, 56)), m_sand, g, "wet_sand")
	# The dune: along the south fence, facing south (ride up it heading south).
	var qp := _quarter_pipe("Dune", Vector3(147, 0, 100), PI, 7.0, 30.0, m_sand, g, 80.0, 4.0, "sand")
	_lip("DuneLip", "dune", "DUNE LIP", qp[1], qp[2], qp[3], g)
	for k in 40:
		var p := Vector3(rng.randf_range(133, 161), 5.85, rng.randf_range(110.0, 110.7))
		_put("Grass", _bxf(p + Vector3(0, 0.6, 0), Vector3(0.5, 1.4, 0.5), Basis(Vector3.FORWARD, rng.randf_range(-0.2, 0.2))))
	# The lifeguard stand: a ramp up (heading south) to the platform, off its
	# front toward the dune.
	var lc := Vector3(150, 0, 80)
	_kicker("LifeguardRamp", Vector3(lc.x, 0, lc.z - 18.0), PI, 16.0, 6.0, 6.0, m_white_wood, g, 0.0, "wood")
	_bx("LifeguardDeck", lc.x - 6.0, lc.x + 3.0, 5.6, 6.0, lc.z - 2.0, lc.z + 3.0, m_white_wood, g, "wood")
	for sx: float in [lc.x - 5.7, lc.x + 2.7]:
		for sz: float in [lc.z - 1.7, lc.z + 2.7]:
			_solid_cyl("LifeguardLeg", 0.3, 5.6, Vector3(sx, 2.8, sz), m_white_wood, g)
	_bx("LifeguardHut", lc.x - 6.0, lc.x - 3.2, 6.0, 8.8, lc.z - 1.8, lc.z + 2.8, m_white_wood, g, "wood")
	_bx("LifeguardHutRoof", lc.x - 6.4, lc.x - 2.8, 8.8, 9.2, lc.z - 2.2, lc.z + 3.2, m_red, g)
	_label("LIFEGUARD", Vector3(lc.x - 4.6, 7.6, lc.z + 2.86), Vector3(0, 0, 1), 60, Color(0.85, 0.15, 0.12), g)
	_rod("RodWhite", Vector3(lc.x - 4.6, 9.2, lc.z), Vector3(lc.x - 4.6, 12.0, lc.z), 0.08)
	_put("Red", _bxf(Vector3(lc.x - 3.9, 11.5, lc.z), Vector3(1.4, 0.8, 0.04)))
	# The giant sand bucket (its rim a round rail) and the spade leaning on
	# it (a steep ramp up to the rim).
	var bc := Vector3(137, 0, 84)
	var bk := PackedVector3Array()
	for k in 16:
		var a := TAU * float(k) / 16.0
		bk.append(Vector3(sin(a) * 3.6, 0, cos(a) * 3.6))
		bk.append(Vector3(sin(a) * 4.3, 4.75, cos(a) * 4.3))
	_hull_body("Bucket", bk, Transform3D(Basis.IDENTITY, bc), _mat(Color(0.92, 0.2, 0.18), 0.4), g, "metal")
	_disc("BucketSand", bc, 0.0, 4.0, 4.77, m_sand, g, "sand", 24, 0.05, 4.75)
	var rim: Array = []
	for k in 25:
		var a := TAU * float(k) / 24.0
		rim.append(bc + Vector3(sin(a) * 4.1, 4.95, cos(a) * 4.1))
	_stunt_rail("BucketRim", "bucket_rim", "BUCKET RIM", rim, g, INF, false, _mat(Color(0.95, 0.3, 0.25), 0.4), 0.18)
	_rod("RodYellow", bc + Vector3(-4.2, 4.6, 0), bc + Vector3(0, 7.8, 0), 0.12)
	_rod("RodYellow", bc + Vector3(0, 7.8, 0), bc + Vector3(4.2, 4.6, 0), 0.12)
	_kicker("Spade", Vector3(bc.x, 0, bc.z - 4.0 - 7.5), PI, 7.5, 3.6, 4.9, _mat(Color(0.2, 0.45, 0.9), 0.4), g, 0.0, "metal")
	# Umbrellas (solid poles and canopies), towels, a sand castle.
	var ucol := [Color(0.95, 0.3, 0.3), Color(0.2, 0.6, 0.85), Color(1.0, 0.8, 0.2), Color(0.3, 0.75, 0.5)]
	var k2 := 0
	for p: Vector3 in [Vector3(140, 0, 64), Vector3(158, 0, 64), Vector3(134, 0, 92), Vector3(158, 0, 90)]:
		_solid_cyl("UmbrellaPole", 0.18, 4.8, p + Vector3(0, 2.4, 0), m_white, g)
		var cone := PackedVector3Array()
		for j in 10:
			var a := TAU * float(j) / 10.0
			cone.append(Vector3(sin(a) * 3.6, 0, cos(a) * 3.6))
		cone.append(Vector3(0, 1.3, 0))
		_hull_body("Umbrella", cone, Transform3D(Basis.IDENTITY, p + Vector3(0, 4.6, 0)), _mat(ucol[k2 % 4], 0.6), g, "wood")
		_put("Navy" if k2 % 2 == 0 else "Teal", _bxf(p + Vector3(2.2, 0.02, 1.0), Vector3(2.4, 0.03, 4.4), Basis(Vector3.UP, 0.3 * k2)))
		k2 += 1
	for p: Vector3 in [Vector3(142, 0, 66), Vector3(145, 0, 92)]:
		_bx("SandCastle", p.x - 1.2, p.x + 1.2, 0.0, 1.4, p.z - 1.2, p.z + 1.2, m_sand, g, "sand")
		_put("Red", _bxf(p + Vector3(0, 1.9, 0), Vector3(0.05, 1.0, 0.05)))
	# Gulls on the pilings and over the water.
	for i in 18:
		var p := Vector3(rng.randf_range(135, 260), rng.randf_range(9, 24), rng.randf_range(-110, 110))
		var yaw := rng.randf() * TAU
		_put("Gull", _bxf(p, Vector3(0.5, 0.35, 0.9), Basis(Vector3.UP, yaw)))
		for s: float in [-1.0, 1.0]:
			_put("Gull", _bxf(p + Basis(Vector3.UP, yaw) * Vector3(s * 1.0, 0.2, 0), Vector3(1.6, 0.08, 0.5), Basis(Vector3.UP, yaw) * Basis(Vector3.FORWARD, s * 0.35)))
	# The groin of rocks at the south end (solid).
	_bx("Groin", 162.0, 200.0, -4.0, 0.6, 115.8, 118.6, _mat(Color(0.5, 0.48, 0.45), 0.95), g)
	for i in 22:
		var p := Vector3(lerpf(162.0, 200.0, float(i) / 21.0), 0.4, 117.2 + rng.randf_range(-1.0, 1.0))
		_put("Rock", _bxf(p, Vector3(rng.randf_range(1.8, 2.8), rng.randf_range(1.4, 2.2), rng.randf_range(1.8, 2.8))))


# ================================================================ construction
func _construction(g0: Node) -> void:
	var g := _group("Construction", g0)
	# The hoarding: Main Street side with the gate, High Street side with a
	# second gate, east side with a gate to the yard, south boundary.
	_hoarding("HoardN1", Vector3(-122, 0, 24.6), Vector3(-100, 0, 24.6), g)
	_hoarding("HoardN2", Vector3(-78, 0, 24.6), Vector3(-50.4, 0, 24.6), g)
	_hoarding("HoardW1", Vector3(-121.6, 0, 24.6), Vector3(-121.6, 0, 40), g)
	_hoarding("HoardW2", Vector3(-121.6, 0, 56), Vector3(-121.6, 0, 116.6), g)
	_hoarding("HoardE1", Vector3(-50.4, 0, 24.6), Vector3(-50.4, 0, 94), g)
	_hoarding("HoardE2", Vector3(-50.4, 0, 112), Vector3(-50.4, 0, 116.6), g)
	_label("EAST HAVEN WORKS - SITE ENTRANCE", Vector3(-89, 6.0, 24.2), Vector3(0, 0, -1), 90, Color(1.0, 0.85, 0.2), g)
	_solid_cyl("GatePost", 0.4, 6.0, Vector3(-100, 3.0, 24.6), m_yellow, g)
	_solid_cyl("GatePost", 0.4, 6.0, Vector3(-78, 3.0, 24.6), m_yellow, g)
	_vb("Yellow", -100.4, -77.6, 5.6, 6.2, 24.3, 24.9)
	_recovery("RecoverSite", Vector3(-89, 0, 34), PI, g)
	_scaffold(g)
	_crane(g)
	_mixer(g)
	# Stacked concrete pipes with a plank ramp up the side.
	# (Oct 11 notes, "my car lost control and started jumping around": a
	# car landing on the stack off the plank ramp dropped into the crevice
	# between the top pipe and a bottom one and stuck there, wedged and
	# sliding sideways, then fell off; the round undersides at the ground
	# pinned cars against the floor too. The pipes are looks now; one
	# convex collider round the whole stack, so there's no pocket to fall
	# into.)
	var pipe := _mat(Color(0.72, 0.71, 0.68), 0.9)
	var hull := PackedVector3Array()
	for e: Vector3 in [Vector3(-84.0, 2.6, 70.0), Vector3(-78.8, 2.6, 70.0), Vector3(-81.4, 7.1, 70.0)]:
		_own(_mi("Pipe", _cyl(2.6, 12.0), pipe, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), e)), g)
		for s: float in [-1.0, 1.0]:
			_put("DarkDisc", Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1.9, 0.05, 1.9)), e + Vector3(0, 0, s * 6.02)))
			for k in 30:
				var a := TAU * k / 30.0
				var q := e + Vector3(cos(a) * 2.6, sin(a) * 2.6, s * 6.0)
				if q.y >= 0.0:
					hull.append(q)
	for x: float in [-86.6, -76.2]:
		for s: float in [-1.0, 1.0]:
			hull.append(Vector3(x, 0.0, 70.0 + s * 6.0))
	var stack := StaticBody3D.new()
	stack.name = "PipeStack"
	stack.set_meta("surface", "concrete")
	var cs := CollisionShape3D.new()
	var shp := ConvexPolygonShape3D.new()
	shp.points = hull
	cs.shape = shp
	stack.add_child(cs)
	_own(stack, g)
	_kicker("PipeRamp", Vector3(-66, 0, 70), PI * 0.5, 9.0, 5.0, 4.6, m_plywood, g, 0.0, "wood")
	# I-beams on trestles (rails).
	for bx: float in [-110.0, -104.0]:
		_bx("IBeam", bx - 0.35, bx + 0.35, 2.4, 3.0, 30.0, 54.0, _mat(Color(0.75, 0.3, 0.12), 0.6, 0.5), g, "metal")
		_vb("Orange", bx - 0.6, bx + 0.6, 2.95, 3.05, 30.0, 54.0)
		_vb("Orange", bx - 0.6, bx + 0.6, 2.35, 2.45, 30.0, 54.0)
		for tz: float in [33.0, 51.0]:
			_bx("Trestle", bx - 1.2, bx + 1.2, 0.0, 2.35, tz - 0.4, tz + 0.4, m_yellow, g, "metal")
		_stunt_rail("IBeamRail%d" % int(-bx), "ibeam_%d" % int(-bx), "I-BEAM", [Vector3(bx, 3.08, 30.5), Vector3(bx, 3.08, 53.5)], g, INF, false, _mat(Color(0.75, 0.3, 0.12), 0.6, 0.5), 0.05)
	# The dumpster with a plank up its side (a launch off its top).
	_kicker("DumpsterPlank", Vector3(-54, 0, 33), PI * 0.5, 8.0, 4.6, 4.4, m_plywood, g, 0.0, "wood")
	_bx("SiteDumpster", -74.0, -62.0, 0.0, 4.4, 30.5, 35.5, _mat(Color(0.2, 0.45, 0.25), 0.6, 0.4), g, "metal")
	_edge(Vector3(-74, 4.4, 30.5), Vector3(-62, 4.4, 30.5), Transform3D.IDENTITY, "DUMPSTER EDGE", g)
	_edge(Vector3(-74, 4.4, 35.5), Vector3(-62, 4.4, 35.5), Transform3D.IDENTITY, "DUMPSTER EDGE", g)
	# Heaps, pallets, a porta-loo, cones, barriers, floodlights.
	var heap := PackedVector3Array([Vector3(-6, 0, -5), Vector3(6, 0, -5), Vector3(-6, 0, 5), Vector3(6, 0, 5), Vector3(-1.5, 3.0, -1.0), Vector3(1.5, 3.0, 1.0)])
	_hull_body("GravelHeap", heap, Transform3D(Basis(Vector3.UP, 0.4), Vector3(-66, 0, 82)), _mat(Color(0.58, 0.55, 0.5), 0.95), g, "sand")
	for p: Vector3 in [Vector3(-58, 0, 60)]:
		for k in 2:
			_bx("Pallet", p.x - 1.6, p.x + 1.6, k * 0.9, k * 0.9 + 0.85, p.z - 1.6, p.z + 1.6, m_wood, g, "wood")
		_bx("Bricks", p.x - 1.3, p.x + 1.3, 1.75, 3.0, p.z - 1.3, p.z + 1.3, m_brick, g)
	_bx("PortaLoo", -121.4, -118.4, 0.0, 5.0, 24.8, 27.8, _mat(Color(0.2, 0.42, 0.85), 0.5), g)
	# The site office (a cabin on blocks, a ramp up its side to the roof),
	# rebar bundles, a plywood stack, barriers.
	_bx("SiteOffice", -64.0, -50.6, 0.0, 4.6, 110.0, 116.6, _mat(Color(0.95, 0.85, 0.3), 0.55, 0.2), g, "metal")
	_bx("SiteOfficeRoof", -64.3, -50.6, 4.6, 5.0, 109.7, 116.6, m_white, g, "metal")
	_vb("WinLit", -62.0, -58.0, 2.0, 3.6, 109.95, 110.0)
	_vb("Dark", -55.0, -53.0, 0.0, 3.6, 109.95, 110.0)
	_label("SITE OFFICE", Vector3(-57.3, 4.1, 109.9), Vector3(0, 0, -1), 60, Color(0.12, 0.12, 0.14), g)
	for k in 3:
		_rod("RodIron", Vector3(-100.0, 0.65 + k * 0.3, 36.0 + k * 0.25), Vector3(-92.0, 0.65 + k * 0.3, 36.0 + k * 0.25), 0.15)
		_rod("RodIron", Vector3(-100.0, 0.65 + k * 0.3, 36.6 + k * 0.25), Vector3(-92.0, 0.65 + k * 0.3, 36.6 + k * 0.25), 0.15)
	_bx("RebarStack", -100.0, -92.0, 0.0, 1.5, 35.6, 37.6, m_iron, g, "metal")
	_bx("PlywoodStack", -98.0, -91.0, 0.0, 1.6, 84.0, 89.0, m_plywood, g, "wood")
	_bx("PlywoodStack2", -97.6, -91.4, 1.6, 2.2, 84.3, 88.7, m_plywood, g, "wood")
	for p: Vector3 in [Vector3(-108, 0, 59), Vector3(-80, 0, 40)]:
		_bx("Barrier", p.x - 3.0, p.x + 3.0, 0.0, 1.4, p.z - 0.4, p.z + 0.4, m_orange, g)
		_vb("White", p.x - 3.02, p.x + 3.02, 0.6, 0.9, p.z - 0.42, p.z + 0.42)
	for p: Vector3 in [Vector3(-92, 0, 40), Vector3(-86, 0, 40), Vector3(-74, 0, 58)]:
		_prop("can", p + Vector3(0, 0.9, 0), Vector3(1.1, 1.8, 1.1), Color(1.0, 0.42, 0.08), g)
	for p: Vector3 in [Vector3(-56, 0, 86), Vector3(-118, 0, 34)]:
		_solid_cyl("FloodMast", 0.35, 15.0, p + Vector3(0, 7.5, 0), m_yellow, g)
		_put("Lamp", _bxf(p + Vector3(0, 15.4, 0), Vector3(3.2, 1.2, 0.8)))
		_put("Iron", _bxf(p + Vector3(0, 15.4, 0.5), Vector3(3.4, 1.4, 0.3)))
	var sp := SpotLight3D.new()
	sp.name = "FloodA"
	sp.light_color = Color(1.0, 0.86, 0.6)
	sp.light_energy = 3.0
	sp.spot_range = 70.0
	sp.spot_angle = 40.0
	sp.transform = Transform3D(Basis.looking_at(Vector3(-100, 8, 86) - Vector3(-56, 15, 86), Vector3.UP), Vector3(-56, 15, 86))
	_own(sp, g)
	var sp2 := SpotLight3D.new()
	sp2.name = "FloodB"
	sp2.light_color = Color(1.0, 0.86, 0.6)
	sp2.light_energy = 2.6
	sp2.spot_range = 70.0
	sp2.spot_angle = 40.0
	sp2.transform = Transform3D(Basis.looking_at(Vector3(-100, 6, 70) - Vector3(-118, 15, 34), Vector3.UP), Vector3(-118, 15, 34))
	_own(sp2, g)
	_sfx_loop("SiteDrill", "res://assets/sfx/drill_loop.wav", Vector3(-100, 12, 90), -24.0, 20.0, g)


## A construction hoarding a -> b: solid plywood 3.6 tall, a printed band.
func _hoarding(nm: String, a: Vector3, b: Vector3, g: Node) -> void:
	var d := b - a
	var bas := Basis(Vector3.UP, _yaw_of(d))
	_solid_box(nm, Vector3(0.3, 3.6, d.length()), Transform3D(bas, (a + b) * 0.5 + Vector3.UP * 1.8), m_plywood, g, "wood")
	for s: float in [-1.0, 1.0]:
		_put("Teal", _bxf((a + b) * 0.5 + Vector3.UP * 2.6 + bas.x * s * 0.17, Vector3(0.04, 0.8, d.length()), bas))
		_put("White", _bxf((a + b) * 0.5 + Vector3.UP * 3.1 + bas.x * s * 0.17, Vector3(0.04, 0.2, d.length()), bas))
	var n := int(d.length() / 4.0)
	for k in n + 1:
		_put("Iron", _bxf(a + d * (float(k) / maxf(n, 1)) + Vector3.UP * 1.9, Vector3(0.35, 3.8, 0.35)))


## The scaffold tiers: up from the yard (heading west) to tier 1 (5 m), on
## to tier 2 (10 m, the corner; C), north up to tier 3 (15 m). Netting on
## the outer faces, plank decks, guard rails (solid) on the outside; the
## top tier's north guard rail is the scaffold rail.
func _scaffold(g: Node) -> void:
	var plank := _tex_mat(Color(0.82, 0.66, 0.42), "planks", 0.3, 0.85)
	var fill := _mat(Color(0.6, 0.6, 0.58), 0.9)
	# Ramp 1 and tier 1.
	_kicker("ScaffRamp1", Vector3(-56, 0, 100), PI * 0.5, 16.0, 12.0, 5.0, plank, g, 0.0, "wood")
	_bx("Tier1", -88.0, -72.0, 0.0, 5.0, 94.0, 106.0, fill, g, "wood")
	# Ramp 2 (on its block) and tier 2.
	_bx("Ramp2Base", -104.0, -88.0, 0.0, 5.0, 94.0, 106.0, fill, g)
	_kicker("ScaffRamp2", Vector3(-88, 5, 100), PI * 0.5, 16.0, 12.0, 5.0, plank, g, 0.0, "wood")
	_bx("Tier2", -120.0, -104.0, 0.0, 10.0, 92.0, 108.0, fill, g, "wood")
	# Ramp 3 (north) and tier 3.
	_bx("Ramp3Base", -120.0, -108.0, 0.0, 10.0, 78.0, 92.0, fill, g)
	_kicker("ScaffRamp3", Vector3(-114, 10, 92), 0.0, 14.0, 12.0, 5.0, plank, g, 0.0, "wood")
	_bx("Tier3", -120.0, -98.0, 0.0, 15.0, 64.0, 78.0, fill, g, "wood")
	# Plank decks on top (looks), netting and tubes on the outer faces.
	for t: Array in [[-88.0, -72.0, 5.0, 94.0, 106.0], [-120.0, -104.0, 10.0, 92.0, 108.0], [-120.0, -98.0, 15.0, 64.0, 78.0]]:
		var x0: float = t[0]
		var x1: float = t[1]
		var y: float = t[2]
		var z0: float = t[3]
		var z1: float = t[4]
		_vb("Plank", x0 + 0.1, x1 - 0.1, y, y + 0.03, z0 + 0.1, z1 - 0.1)
		_scaff_face(Vector3(x0, 0, z0 - 0.05), Vector3(x1, 0, z0 - 0.05), y)
		_scaff_face(Vector3(x1 + 0.05, 0, z0), Vector3(x1 + 0.05, 0, z1), y)
		_scaff_face(Vector3(x0, 0, z1 + 0.05), Vector3(x1, 0, z1 + 0.05), y)
	_scaff_face(Vector3(-104.0, 0, 93.95), Vector3(-88.0, 0, 93.95), 5.0)
	_scaff_face(Vector3(-120.0, 0, 77.95), Vector3(-108.0, 0, 77.95), 10.0)
	_scaff_face(Vector3(-107.95, 0, 78.0), Vector3(-107.95, 0, 92.0), 10.0)
	# Guard rails (solid, toe boards and tubes) on the outside edges.
	_bx("GuardT1S", -88.0, -72.0, 5.0, 6.1, 105.6, 106.0, m_yellow, g, "metal")
	_bx("GuardT2S", -120.0, -104.0, 10.0, 11.1, 107.6, 108.0, m_yellow, g, "metal")
	_bx("GuardT2W", -120.0, -119.6, 10.0, 11.1, 92.0, 108.0, m_yellow, g, "metal")
	_bx("GuardT3W", -120.0, -119.6, 15.0, 16.0, 64.0, 78.0, m_yellow, g, "metal")
	_bx("GuardT3N", -120.0, -98.0, 15.0, 16.0, 64.0, 64.6, m_yellow, g, "metal")
	_bx("GuardR2S", -104.0, -88.0, 5.0, 6.1, 105.6, 106.0, m_yellow, g, "metal")
	_stunt_rail("ScaffoldRail", "scaffold", "SCAFFOLD RAIL", [Vector3(-119, 16.1, 64.3), Vector3(-98.5, 16.1, 64.3)], g, INF, false, m_yellow, 0.12)
	_stunt_rail("ScaffoldRail2", "scaffold2", "SCAFFOLD RAIL", [Vector3(-119.8, 11.2, 93), Vector3(-119.8, 11.2, 107.5)], g, INF, false, m_yellow, 0.12)
	# The concrete core behind tier 2 (rebar on top).
	_bx("Core", -121.6, -112.0, 0.0, 26.0, 108.0, 116.4, m_slab, g)
	for k in 6:
		_rod("RodIron", Vector3(-121.0 + k * 1.7, 26.0, 109.0), Vector3(-121.0 + k * 1.7, 28.5, 109.0), 0.06)
		_rod("RodIron", Vector3(-121.0 + k * 1.7, 26.0, 115.5), Vector3(-121.0 + k * 1.7, 28.5, 115.5), 0.06)


## Scaffold tubes and debris netting on a tier's outer face (a -> b), up to y.
func _scaff_face(a: Vector3, b: Vector3, y: float) -> void:
	var d := b - a
	_put("Net", _bxf((a + b) * 0.5 + Vector3.UP * (y * 0.5), Vector3(d.length(), y, 0.04), Basis(Vector3.UP, _yaw_of(d)) * Basis(Vector3.UP, PI * 0.5)))
	var n := int(d.length() / 3.0)
	for k in n + 1:
		var p := a + d * (float(k) / maxf(n, 1))
		_rod("RodSteel", p, p + Vector3.UP * y, 0.09)
	var yy := 2.5
	while yy < y - 0.3:
		_rod("RodSteel", a + Vector3.UP * yy, b + Vector3.UP * yy, 0.08)
		yy += 2.5


## The tower crane: a lattice mast by tier 3, the jib (solid, its top a
## rail) out east over the yard to above the hardware block's roof.
func _crane(g: Node) -> void:
	var mx := -117.0
	var mz := 62.0
	var top := 19.0
	_bx("CraneMast", mx - 1.2, mx + 1.2, 0.0, 24.0, mz - 1.2, mz + 1.2, _mat(Color(0.98, 0.78, 0.1, 0.0), 0.5), g, "metal")
	var mast_mi := (g.get_node("CraneMast") as Node).get_node("Mesh") as MeshInstance3D
	mast_mi.visible = false
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_rod("RodYellow", Vector3(mx + sx * 1.1, 0, mz + sz * 1.1), Vector3(mx + sx * 1.1, 24.0, mz + sz * 1.1), 0.14)
	var y := 0.0
	while y < 23.5:
		for k in 4:
			var a := Vector3(mx + (1.1 if k < 2 else -1.1), y, mz + (1.1 if k % 2 == 0 else -1.1))
			var b := Vector3(mx + (1.1 if k < 2 else -1.1) * (1.0 if k % 2 == 0 else 1.0), y + 2.4, mz + (-1.1 if k % 2 == 0 else 1.1))
			_rod("RodYellow", a, b, 0.07)
		y += 2.4
	_bx("CraneCab", mx + 1.2, mx + 4.2, top - 3.4, top - 0.6, mz - 1.4, mz + 1.4, m_yellow, g, "metal")
	_vb("WinDark", mx + 4.2, mx + 4.3, top - 2.8, top - 1.2, mz - 1.1, mz + 1.1)
	# The jib (solid box; its top grinds) and the counter-jib with weights.
	_bx("CraneJib", mx - 1.0, -52.0, top - 1.4, top, mz - 1.0, mz + 1.0, m_yellow, g, "metal")
	var jx := mx
	while jx < -53.0:
		_rod("RodYellow", Vector3(jx, top - 1.4, mz - 1.0), Vector3(jx + 2.0, top - 2.6, mz), 0.07)
		_rod("RodYellow", Vector3(jx, top - 1.4, mz + 1.0), Vector3(jx + 2.0, top - 2.6, mz), 0.07)
		jx += 4.0
	_bx("CounterJib", -132.0, mx - 1.0, top - 1.2, top, mz - 1.0, mz + 1.0, m_yellow, g, "metal")
	_bx("CounterWeight", -132.0, -127.0, top - 4.5, top - 1.2, mz - 1.4, mz + 1.4, m_slab, g)
	_rod("RodYellow", Vector3(mx, 24.0, mz), Vector3(mx, 28.5, mz), 0.25)
	_rod("RodIron", Vector3(mx, 28.5, mz), Vector3(-60.0, top, mz), 0.06)
	_rod("RodIron", Vector3(mx, 28.5, mz), Vector3(-128.0, top, mz), 0.06)
	_stunt_rail("CraneJibRail", "crane_jib", "CRANE JIB", [Vector3(-97.0, top + 0.15, mz), Vector3(-53.0, top + 0.15, mz)], g, INF, false, m_iron, 0.1)
	_label("EAST HAVEN WORKS", Vector3(-80, top - 0.7, mz + 1.05), Vector3(0, 0, 1), 70, Color(0.1, 0.1, 0.12), g)
	# The hook, parked high near the mast.
	_rod("RodIron", Vector3(-104, top - 1.4, mz), Vector3(-104, top - 6.0, mz), 0.05)
	_put("Iron", _bxf(Vector3(-104, top - 6.6, mz), Vector3(1.0, 1.2, 0.6)))


## The stationary cement mixer: its drum a hollow tube you drive into up
## the chute (laptop 1 inside), out through a hole in its floor near the
## front onto the chassis and off its side (under the drum).
func _mixer(g: Node) -> void:
	var cz := 50.0
	var ay := 8.8          # the drum's axis height
	var r := 4.3
	var dx0 := -78.0
	var dx1 := -60.0
	# Chassis deck, cab, wheels.
	_bx("MixerChassis", -84.0, -58.0, 0.8, 2.0, cz - 4.0, cz + 4.0, m_iron, g, "metal")
	_bx("MixerCab", -90.0, -84.0, 0.8, 6.6, cz - 3.8, cz + 3.8, _mat(Color(0.95, 0.95, 0.92), 0.4, 0.2), g, "metal")
	_vb("WinDark", -90.1, -89.95, 3.8, 5.8, cz - 3.2, cz + 3.2)
	for s: float in [-1.0, 1.0]:
		_vb("WinDark", -89.0, -85.5, 3.8, 5.6, cz + s * 3.8 - 0.05, cz + s * 3.8 + 0.05)
		for wx: float in [-87.0, -76.0, -70.0, -62.0]:
			_put("Wheel", Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1.3, 0.9, 1.3)), Vector3(wx, 1.3, cz + s * 3.6)))
	_label("MIX", Vector3(-87, 5.0, cz + 3.86), Vector3(0, 0, 1), 90, Color(0.9, 0.4, 0.1), g)
	# Pedestals under the drum's ends.
	_bx("DrumStandF", -80.0, -78.0, 2.0, ay - r + 0.4, cz - 1.5, cz + 1.5, m_iron, g, "metal")
	_bx("DrumStandR", -60.0, -58.0, 2.0, ay - r + 0.4, cz - 2.5, cz + 2.5, m_iron, g, "metal")
	# The drum: a tube of quads (both faces collide), a hole in its floor
	# at x -78..-73.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var na := 28
	var nl := 8
	for i in nl:
		var x0 := lerpf(dx0, dx1, float(i) / nl)
		var x1 := lerpf(dx0, dx1, float(i + 1) / nl)
		for j in na:
			var a0 := TAU * float(j) / na
			var a1 := TAU * float(j + 1) / na
			var am := (a0 + a1) * 0.5
			# (Angle 0 = straight down.)
			if x1 <= -73.0 and absf(wrapf(am, -PI, PI)) < 0.62:
				continue
			var p00 := Vector3(x0, ay - cos(a0) * r, cz + sin(a0) * r)
			var p01 := Vector3(x0, ay - cos(a1) * r, cz + sin(a1) * r)
			var p10 := Vector3(x1, ay - cos(a0) * r, cz + sin(a0) * r)
			var p11 := Vector3(x1, ay - cos(a1) * r, cz + sin(a1) * r)
			for t: Array in [[p00, p10, p11], [p00, p11, p01]]:
				for v: Vector3 in t:
					st.set_normal(Vector3(0, v.y - ay, v.z - cz).normalized())
					st.set_uv(Vector2(v.x * 0.2, atan2(v.z - cz, v.y - ay) * 0.7))
					st.add_vertex(v)
				faces.append_array(PackedVector3Array(t))
	var drum := StaticBody3D.new()
	drum.name = "MixerDrum"
	drum.set_meta("surface", "metal")
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	cs.shape = shape
	drum.add_child(cs)
	var dm := _mat(Color(0.95, 0.55, 0.15), 0.5, 0.2)
	dm.cull_mode = BaseMaterial3D.CULL_DISABLED
	drum.add_child(_mi("Mesh", st.commit(), dm))
	_own(drum, g)
	# White spiral bands on the outside, a hatch ring at the back.
	for k in 14:
		var t := float(k) / 13.0
		var a := t * TAU * 1.5
		var p := Vector3(lerpf(dx0 + 1.0, dx1 - 1.0, t), ay - cos(a) * (r + 0.06), cz + sin(a) * (r + 0.06))
		_put("White", _bxf(p, Vector3(1.6, 0.12, 2.2), Basis(Vector3.RIGHT, -a)))
	for j in 16:
		var a := TAU * float(j) / 16.0
		_put("Iron", _bxf(Vector3(dx1 + 0.1, ay - cos(a) * (r + 0.1), cz + sin(a) * (r + 0.1)), Vector3(0.4, 0.3, 1.75), Basis(Vector3.RIGHT, -a)))
	_put("Lamp", _bxf(Vector3(-69, ay + r - 0.3, cz), Vector3(3.0, 0.1, 0.6)))
	_light("DrumLight", Vector3(-69, ay + 1.0, cz), Color(1.0, 0.82, 0.55), 1.2, 9.0, g)
	# The chute: a ramp up into the drum's back.
	_kicker("MixerChute", Vector3(-41.0, 0, cz), PI * 0.5, 18.5, 5.0, ay - r + 0.15, _mat(Color(0.55, 0.57, 0.6), 0.5, 0.6), g, 0.0, "metal")
	_vb("Orange", -59.5, -41.0, 0.0, 0.25, cz - 2.6, cz + 2.6)
	_label("HATCH", Vector3(-59.0, ay + r + 0.4, cz), Vector3(1, 0, 0), 80, Color(1.0, 0.86, 0.3), g)


# ================================================================ hardware block
## The hardware block between the site and the garage: a long brick building
## (roof 16, its vent duct rail where the crane jib ends), the service gap
## east of it (6 m) to the yard behind.
func _hardware(g0: Node) -> void:
	var g := _group("HardwareBlock", g0)
	_block("Hardware", -50.0, -30.0, 24.0, 90.0, HW_ROOF, m_brick2, g, "nse", 6.0)
	_shops(Vector3(-50, 0, 24), Vector3(-30, 0, 24), Vector3(0, 0, -1), ["HARDWARE"], [Color(0.9, 0.3, 0.2)], g)
	# The vent duct along the roof (the skyline line's last rail) and AC
	# units, a skylight.
	var y := HW_ROOF
	_bx("VentDuct", -48.5, -31.5, y, y + 1.1, 61.4, 62.6, m_steel, g, "metal")
	_stunt_rail("RoofVentRail", "roof_vent", "ROOFTOP VENT RAIL", [Vector3(-48.3, y + 1.25, 62.0), Vector3(-31.7, y + 1.25, 62.0)], g, INF, false, m_chrome, 0.11)
	for k in 4:
		_vb("Dark", -46.0 + k * 4.2, -44.8 + k * 4.2, y + 1.1, y + 1.12, 61.5, 62.5)
	for p: Vector3 in [Vector3(-44, y, 40), Vector3(-36, y, 78)]:
		_ac_unit(p, g)
	_bx("Skylight", -44.0, -36.0, y, y + 0.8, 46.0, 54.0, m_glass, g, "glass")
	# The yard behind (gate into the site).
	for p: Vector3 in [Vector3(-40, 0, 104)]:
		_bx("Crates", p.x - 2.0, p.x + 2.0, 0.0, 2.6, p.z - 2.0, p.z + 2.0, m_wood, g, "wood")


func _ac_unit(p: Vector3, g: Node) -> void:
	_bx("ACUnit", p.x - 2.4, p.x + 2.4, p.y, p.y + 2.4, p.z - 2.0, p.z + 2.0, _mat(Color(0.78, 0.8, 0.8), 0.5, 0.4), g, "metal")
	_own(_mi("Fan", _cyl(1.5, 0.1, -1.0, 16), m_dark, Transform3D(Basis.IDENTITY, p + Vector3(0, 2.42, 0))), g)
	_edge(Vector3(p.x - 2.4, p.y + 2.4, p.z - 2.0), Vector3(p.x + 2.4, p.y + 2.4, p.z - 2.0), Transform3D.IDENTITY, "AC EDGE", g)
	_edge(Vector3(p.x - 2.4, p.y + 2.4, p.z + 2.0), Vector3(p.x + 2.4, p.y + 2.4, p.z + 2.0), Transform3D.IDENTITY, "AC EDGE", g)


# ================================================================ the garage
func _garage(g0: Node) -> void:
	var g := _group("Garage", g0)
	var conc := m_concrete
	# Level 1 slab (top 7) round ramp A's hole; roof slab (top 14) round
	# ramp B's hole and the light well by the elevator.
	for r: Array in [[GX0, 24.0, GZ0, GZ1], [24.0, GX1, GZ0, 44.0], [24.0, GX1, 84.0, GZ1], [34.0, GX1, 44.0, 84.0]]:
		_bx("L1Slab", float(r[0]), float(r[1]), L1 - 0.8, L1, float(r[2]), float(r[3]), conc, g)
	for r: Array in [[GX0, GX1, 84.0, GZ1], [GX0, 13.0, 38.0, 84.0], [23.0, GX1, 38.0, 84.0], [13.0, 23.0, 38.0, 44.0], [-6.0, GX1, GZ0, 38.0]]:
		_bx("RoofSlab", float(r[0]), float(r[1]), RF - 0.8, RF, float(r[2]), float(r[3]), conc, g)
	# Ramps: A from the ground (z 84) north up to level 1 (z 44); B on level
	# 1 from z 44 south up to the roof (z 84).
	var rm := _mat(Color(0.62, 0.62, 0.6), 0.85)
	_kicker("RampA", Vector3(29, 0, 84), 0.0, 40.0, 10.0, L1, rm, g, 0.0, "concrete")
	_kicker("RampB", Vector3(18, L1, 44), PI, 40.0, 10.0, RF - L1, rm, g, 0.0, "concrete")
	# Barriers on level 1 round ramp A's hole (ramp B beside it).
	_bx("HoleABarrierW", 23.0, 24.0, L1, L1 + 1.1, 44.0, 84.5, m_slab, g)
	_bx("HoleABarrierS", 24.0, 34.0, L1, L1 + 1.1, 84.0, 84.5, m_slab, g)
	for e: Array in [[29.0, 84.0, 44.0, 0.0, L1], [18.0, 44.0, 84.0, L1, RF]]:
		for k in 8:
			var t := (float(k) + 0.5) / 8.0
			var zz := lerpf(float(e[1]), float(e[2]), t)
			var yy := lerpf(float(e[3]), float(e[4]), t)
			_put("YellowLine", _bxf(Vector3(float(e[0]), yy + 0.03, zz), Vector3(0.4, 0.02, 2.0), Basis(Vector3.RIGHT, atan2(L1, 40.0) * (1.0 if e[1] > e[2] else -1.0))))
	# Pillars on both levels (precision gaps).
	for px: float in [-8.0, 6.0, 24.0]:
		for pz: float in [44.0, 58.0, 72.0, 86.0, 100.0]:
			if px == 24.0 and pz < 85.0:
				continue
			_bx("Pillar", px - 0.7, px + 0.7, 0.0, L1 - 0.8, pz - 0.7, pz + 0.7, m_slab, g)
			_bx("Pillar", px - 0.7, px + 0.7, L1, RF - 0.8, pz - 0.7, pz + 0.7, m_slab, g)
			for yy: float in [0.0, L1]:
				_vb("Yellow", px - 0.75, px + 0.75, yy + 0.2, yy + 1.2, pz - 0.75, pz + 0.75)
	# Perimeter: barrier walls on level 1 (gaps: the stair landing, a jump
	# off the east side) and parapets on the roof with the roof rails.
	_bx("L1WallN", -10.0, GX1, L1, L1 + 1.1, GZ0, GZ0 + 0.5, m_slab, g)
	_bx("L1WallS", GX0, GX1, L1, L1 + 1.1, GZ1 - 0.5, GZ1, m_slab, g)
	_bx("L1WallW", GX0, GX0 + 0.5, L1, L1 + 1.1, 38.0, GZ1, m_slab, g)
	_bx("L1WallE1", GX1 - 0.5, GX1, L1, L1 + 1.1, GZ0, 52.0, m_slab, g)
	_bx("L1WallE2", GX1 - 0.5, GX1, L1, L1 + 1.1, 66.0, GZ1, m_slab, g)
	_bx("L0WallS", GX0, GX1, 0.0, 1.1, GZ1 - 0.5, GZ1, m_slab, g)
	_bx("RoofWallN", -6.0, GX1, RF, RF + 1.0, GZ0, GZ0 + 0.6, m_slab, g)
	_bx("RoofWallE1", GX1 - 0.6, GX1, RF, RF + 1.0, GZ0, 39.0, m_slab, g)
	_bx("RoofWallE2", GX1 - 0.6, GX1, RF, RF + 1.0, 48.0, GZ1, m_slab, g)
	_bx("RoofWallS", GX0, GX1, RF, RF + 1.0, GZ1 - 0.6, GZ1, m_slab, g)
	_bx("RoofWallW", GX0, GX0 + 0.6, RF, RF + 1.0, 86.0, GZ1, m_slab, g)
	_stunt_rail("RoofRailN", "roof_rail_n", "ROOF RAIL", [Vector3(-5.5, RF + 1.15, GZ0 + 0.3), Vector3(GX1 - 3.3, RF + 1.15, GZ0 + 0.3), Vector3(GX1 - 0.3, RF + 1.15, GZ0 + 3.3), Vector3(GX1 - 0.3, RF + 1.15, 38.5)], g, INF, false, m_chrome, 0.12)
	_stunt_rail("RoofRailS", "roof_rail_s", "ROOF RAIL", [Vector3(GX1 - 0.3, RF + 1.15, 48.5), Vector3(GX1 - 0.3, RF + 1.15, GZ1 - 3.3), Vector3(GX1 - 3.3, RF + 1.15, GZ1 - 0.3), Vector3(GX0 + 0.5, RF + 1.15, GZ1 - 0.3)], g, INF, false, m_chrome, 0.12)
	# Facade bands (looks): the slab edges painted, the name sign.
	for yy: float in [L1, RF]:
		_vb("Cream", GX0 - 0.1, GX1 + 0.1, yy - 0.8, yy - 0.2, GZ0 - 0.1, GZ0 + 0.2)
	_label("PARK", Vector3(30, 11.0, GZ0 - 0.15), Vector3(0, 0, -1), 300, Color(0.15, 0.45, 0.8), g)
	_label("LEVEL 1", Vector3(15, L1 - 0.5, GZ0 - 0.16), Vector3(0, 0, -1), 70, Color(0.12, 0.3, 0.36), g)
	_label("ROOF", Vector3(15, RF - 0.5, GZ0 - 0.16), Vector3(0, 0, -1), 70, Color(0.12, 0.3, 0.36), g)
	for yy: float in [L1 - 0.2, RF - 0.2]:
		_vb("Teal", GX0 - 0.12, GX1 + 0.12, yy - 0.2, yy, GZ0 - 0.12, GZ1 + 0.12)
	for p: Vector3 in [Vector3(30, 3.6, GZ0 + 0.3), Vector3(-12, L1 + 3.6, GZ0 + 0.6)]:
		_put("Lamp", _bxf(p, Vector3(2.6, 0.9, 0.1)))
	# The elevator: an enclosed shaft (its top rim grinds) with doors on
	# each level; the light well beside it shows level 1 below.
	_bx("ElevatorShaft", GX0, -16.0, 0.0, 19.0, GZ0, 38.0, m_brick3, g)
	_bx("ElevatorCap", GX0 - 0.2, -15.8, 19.0, 19.4, GZ0 - 0.2, 38.2, m_roof, g)
	for yy: float in [0.0, L1, RF]:
		_vb("Steel", -22.0, -18.0, yy, yy + 4.2, 38.0, 38.12)
		_vb("Dark", -20.04, -19.96, yy, yy + 4.2, 38.0, 38.15)
	var exf := Transform3D(Basis.IDENTITY, Vector3((GX0 - 16.0) * 0.5, 19.4, (GZ0 + 38.0) * 0.5))
	for s: float in [-1.0, 1.0]:
		_edge(Vector3(-4.0, 0, s * 4.0), Vector3(4.0, 0, s * 4.0), exf, "ELEVATOR RIM", g)
		_edge(Vector3(s * 4.0, 0, -4.0), Vector3(s * 4.0, 0, 4.0), exf, "ELEVATOR RIM", g)
	_vb("YellowLine", -16.0, -6.0, RF - 0.05, RF + 0.02, 38.0, 38.4)
	_kicker("ElevatorKick", Vector3(-20, RF, 53.0), 0.0, 7.0, 5.0, 2.4, m_yellow, g, 0.0, "metal")
	# The outside stairs: flight 1 up the north face to the landing (7 m,
	# laptop 3), flight 2 up the service gap to the roof's west edge.
	_slope_slab("StairFlight1", Vector3(10, 0.02, 27.2), Vector3(-10, L1, 27.2), 5.0, 0.6, m_slab, g)
	_bx("StairLanding", -30.0, -10.0, L1 - 0.6, L1, 24.0, 30.0, m_slab, g)
	_slope_slab("StairFlight2", Vector3(-27.5, L1, 30.0), Vector3(-27.5, RF, 52.0), 5.0, 0.6, m_slab, g)
	_bx("StairTop", -30.0, -24.0, RF - 0.6, RF, 52.0, 58.0, m_slab, g)
	for k in 14:
		var t := (float(k) + 0.5) / 14.0
		_put("Dark" if k % 2 == 0 else "Trim", _bxf(Vector3(lerpf(10.0, -10.0, t), lerpf(0.02, L1, t) + 0.03, 27.2), Vector3(0.6, 0.02, 4.8), Basis(Vector3.FORWARD, atan2(L1, 20.0))))
		_put("Dark" if k % 2 == 0 else "Trim", _bxf(Vector3(-27.5, lerpf(L1, RF, t) + 0.03, lerpf(30.0, 52.0, t)), Vector3(4.8, 0.02, 0.6), Basis(Vector3.RIGHT, atan2(RF - L1, 22.0))))
	_stunt_rail("StairRail1", "stair_rail_1", "STAIR HANDRAIL", [Vector3(10.5, 1.1, 24.9), Vector3(-9.5, L1 + 1.1, 24.9)], g, INF, false, m_yellow, 0.1)
	_stunt_rail("StairRail2", "stair_rail_2", "STAIR HANDRAIL", [Vector3(-25.3, L1 + 1.1, 30.5), Vector3(-25.3, RF + 1.1, 51.5)], g, INF, false, m_yellow, 0.1)
	for k in 8:
		var t := float(k) / 7.0
		_rod("RodIron", Vector3(lerpf(10.5, -9.5, t), lerpf(0.0, L1, t), 24.9), Vector3(lerpf(10.5, -9.5, t), lerpf(0.0, L1, t) + 1.1, 24.9), 0.05)
		_rod("RodIron", Vector3(-25.3, lerpf(L1, RF, t), lerpf(30.5, 51.5, t)), Vector3(-25.3, lerpf(L1, RF, t) + 1.1, lerpf(30.5, 51.5, t)), 0.05)
	for p: Vector3 in [Vector3(-29.6, 0, 24.4), Vector3(-10.4, 0, 24.4)]:
		_bx("LandingPost", p.x - 0.4, p.x + 0.4, 0.0, L1 - 0.6, p.z - 0.4, p.z + 0.4, m_iron, g, "metal")
	_light("StairLight", Vector3(-23, L1 + 3.0, 26), Color(1.0, 0.82, 0.55), 1.0, 10.0, g)
	# Parked cars: the roof's transfer row (a kicker onto the first), cars
	# between the pillars below.
	var pal := [Color(0.2, 0.5, 0.62), Color(0.9, 0.72, 0.28), Color(0.78, 0.22, 0.2), Color(0.85, 0.85, 0.82), Color(0.3, 0.5, 0.32)]
	var i := 0
	for z: float in [52.0, 66.0, 80.0]:
		_parked_car("RoofCar%d" % i, Vector3(3, RF, z), 0.0, pal[i % 5], g)
		i += 1
	_kicker("RoofKick", Vector3(3, RF, 100), 0.0, 9.0, 5.0, 3.0, m_yellow, g, 0.0, "metal")
	for e: Array in [[Vector3(15, 0, 104), 0.0], [Vector3(-1, 0, 93), PI], [Vector3(-16, 0, 106), PI * 0.5], [Vector3(15, L1, 95), 0.0], [Vector3(-1, L1, 51), PI], [Vector3(29, L1, 95), 0.0]]:
		_parked_car("GarageCar%d" % i, e[0], float(e[1]), pal[i % 5], g)
		i += 1
	# Parking stall lines on each level (along the south wall and the
	# middle), arrows down the aisles.
	for yy: float in [0.0, L1, RF]:
		var sx := -20.0
		while sx < 34.0:
			_put("Line", _bxf(Vector3(sx, yy + 0.02, 108.0), Vector3(0.25, 0.02, 7.0)))
			sx += 5.0
		for lz: float in [48.0, 62.0, 76.0]:
			_put("Line", _bxf(Vector3(-15.0 if yy != L1 else -21.0, yy + 0.02, lz), Vector3(9.0, 0.02, 0.25)))
	# Lights under the slabs (dark interiors otherwise).
	for yy: float in [L1 - 0.82, RF - 0.82]:
		var lx := -18.0
		while lx < 34.0:
			var lz := 40.0
			while lz < 110.0:
				_put("CoolLamp", _bxf(Vector3(lx, yy, lz), Vector3(3.0, 0.05, 1.0)))
				lz += 14.0
			lx += 14.0
	for p: Vector3 in [Vector3(-8, 5.0, 50), Vector3(17, 5.0, 78), Vector3(0, 5.0, 104), Vector3(-6, L1 + 5.0, 64), Vector3(20, L1 + 5.0, 50), Vector3(12, L1 + 5.0, 100)]:
		_light("GarageLight", p, Color(0.9, 0.95, 1.0), 1.5, 22.0, g)
	_recovery("RecoverGarage", Vector3(29, 0, 96), 0.0, g)
	# The skybridge from the roof's east edge to the alley block's roof.
	_bx("Skybridge", GX1, 44.0, RF - 0.6, RF, 40.0, 47.0, m_steel, g, "metal")
	for zz: float in [40.0, 47.0]:
		_bx("SkyWall", GX1, 44.0, RF, RF + 1.0, zz - 0.25, zz + 0.25, m_steel, g, "metal")
		_stunt_rail("SkyRail%d" % int(zz), "skybridge_%d" % int(zz), "SKYBRIDGE RAIL", [Vector3(GX1 - 0.4, RF + 1.15, zz), Vector3(44.4, RF + 1.15, zz)], g, INF, false, m_chrome, 0.1)
	_vb("Iron", GX1, 44.0, RF - 1.4, RF - 0.6, 40.4, 46.6)


# ================================================================ the alleys
func _alleys(g0: Node) -> void:
	var g := _group("Alleys", g0)
	# Brick blocks, roofs at 14 (a 10 m gap transfer between each).
	_block("BlockA1", 44.0, 64.0, 28.0, 56.0, ROOF, m_brick, g, "nesw")
	_block("BlockA2", 76.0, 104.0, 28.0, 50.0, ROOF, m_brick2, g, "nesw")
	_block("BlockA3", 44.0, 64.0, 66.0, 104.0, ROOF, m_brick2, g, "sw")
	_block("BlockA4", 76.0, 104.0, 60.0, 86.0, ROOF, m_brick, g, "nsw")
	_block("BlockA5", 76.0, 104.0, 96.0, 106.0, 10.0, m_brick3, g, "nesw", 5.0)
	_shops(Vector3(44, 0, 28), Vector3(64, 0, 28), Vector3(0, 0, -1), ["DINER"], [Color(0.2, 0.62, 0.62)], g)
	_shops(Vector3(76, 0, 28), Vector3(104, 0, 28), Vector3(0, 0, -1), ["BAKERY", "SEAFOOD"], [Color(0.95, 0.55, 0.65), Color(0.25, 0.45, 0.85)], g)
	# Rooftops: AC units, vent rails, a water tower, kickers at the jump
	# edges (housings), low parapets on the outer edges.
	for p: Vector3 in [Vector3(50, ROOF, 34), Vector3(96, ROOF, 80), Vector3(52, ROOF, 96)]:
		_ac_unit(p, g)
	for e: Array in [[48.0, 60.0, 50.0, "vent_a1"], [80.0, 100.0, 34.0, "vent_a2"], [48.0, 60.0, 84.0, "vent_a3"]]:
		var x0: float = e[0]
		var x1: float = e[1]
		var z: float = e[2]
		_bx("Vent", x0, x1, ROOF, ROOF + 1.0, z - 0.6, z + 0.6, m_steel, g, "metal")
		_stunt_rail("Vent_" + str(e[3]), str(e[3]), "VENT RAIL", [Vector3(x0 + 0.2, ROOF + 1.15, z), Vector3(x1 - 0.2, ROOF + 1.15, z)], g, INF, false, m_chrome, 0.1)
	_kicker("RoofKickA1", Vector3(55, ROOF, 43.5), -PI * 0.5, 7.0, 6.0, 1.4, m_steel, g, 0.0, "metal")
	_kicker("RoofKickA2", Vector3(90, ROOF, 41), PI, 7.0, 6.0, 1.4, m_steel, g, 0.0, "metal")
	_kicker("RoofKickA4", Vector3(87, ROOF, 74), PI * 0.5, 7.0, 6.0, 1.4, m_steel, g, 0.0, "metal")
	# Chimneys, antennas, a skylight.
	for p: Vector3 in [Vector3(46.5, ROOF, 31.0), Vector3(78.5, ROOF, 47.5), Vector3(46.5, ROOF, 68.5), Vector3(78.5, ROOF, 84.0)]:
		_bx("Chimney", p.x - 0.9, p.x + 0.9, p.y, p.y + 3.2, p.z - 0.9, p.z + 0.9, m_brick2, g)
		_vb("Dark", p.x - 1.05, p.x + 1.05, p.y + 3.2, p.y + 3.45, p.z - 1.05, p.z + 1.05)
	for p: Vector3 in [Vector3(62.0, ROOF, 30.5), Vector3(102.0, ROOF, 84.0)]:
		_rod("RodIron", p, p + Vector3.UP * 6.0, 0.06)
		_rod("RodIron", p + Vector3(-1.2, 5.0, 0), p + Vector3(1.2, 5.0, 0), 0.04)
		_rod("RodIron", p + Vector3(-0.8, 5.6, 0), p + Vector3(0.8, 5.6, 0), 0.04)
	_bx("AlleySkylight", 54.0, 58.0, ROOF, ROOF + 0.6, 72.0, 76.0, m_glass, g, "glass")
	# The water tower on A2 (drive under it between its legs).
	var wt := Vector3(97, ROOF, 44)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_solid_cyl("TowerLeg", 0.3, 6.0, wt + Vector3(sx * 3.2, 3.0, sz * 3.2), m_iron, g)
	_solid_cyl("WaterTank", 4.2, 6.0, wt + Vector3(0, 9.0, 0), m_wood, g)
	_own(_mi("TankRoof", _cyl(0.4, 2.2, 4.6, 16), _mat(Color(0.3, 0.3, 0.32), 0.6), Transform3D(Basis.IDENTITY, wt + Vector3(0, 13.1, 0))), g)
	for k in 3:
		_put("Iron", _bxf(wt + Vector3(0, 7.0 + k * 2.0, 0), Vector3(8.6, 0.2, 8.6)))
	for e: Array in [[44.0, 64.0, 28.0, 28.6], [76.0, 104.0, 28.0, 28.6], [103.4, 104.0, 28.0, 50.0], [44.0, 64.0, 103.4, 104.0], [103.4, 104.0, 66.0, 86.0]]:
		_bx("Parapet", float(e[0]), float(e[1]), ROOF, ROOF + 0.8, float(e[2]), float(e[3]), m_slab, g)
	# Dumpsters: the launch in the north-south alley (onto the fire
	# escape's first landing) and two plain ones.
	var dmat := _mat(Color(0.15, 0.35, 0.6), 0.5, 0.4)
	_kicker("DumpsterLid", Vector3(66, 0, 42), PI, 10.0, 4.0, 4.0, _mat(Color(0.2, 0.2, 0.22), 0.6, 0.3), g, 0.0, "metal")
	_bx("AlleyDumpster", 64.0, 68.4, 0.0, 3.6, 52.0, 54.5, dmat, g, "metal")
	_vb("Navy", 63.9, 68.5, 3.2, 3.6, 51.9, 54.6)
	_bx("Dumpster2", 98.0, 104.0, 0.0, 3.4, 50.0, 53.0, _mat(Color(0.3, 0.5, 0.3), 0.6, 0.4), g, "metal")
	_bx("Dumpster3", 80.0, 86.0, 0.0, 3.0, 106.0, 109.0, _mat(Color(0.6, 0.3, 0.15), 0.6, 0.4), g, "metal")
	# Fire escape 1 on A3's east wall: landing (5 m) -> up south to the roof.
	_bx("FE1Landing", 64.0, 68.0, 4.1, 4.5, 64.0, 76.0, m_iron, g, "metal")
	_slope_slab("FE1Flight", Vector3(66, 4.5, 76.0), Vector3(66, ROOF, 100.0), 4.0, 0.4, m_iron, g, "metal")
	_bx("FE1Top", 64.0, 68.0, ROOF - 0.4, ROOF, 100.0, 104.0, m_iron, g, "metal")
	_stunt_rail("FE1Rail", "fire_escape_1", "FIRE ESCAPE RAIL", [Vector3(67.7, 5.6, 64.5), Vector3(67.7, 5.6, 76.0), Vector3(67.7, ROOF + 1.1, 100.0), Vector3(67.7, ROOF + 1.1, 103.5)], g, INF, false, m_iron, 0.09)
	# Fire escape 2 on A4's east face: down from the roof to a low landing
	# by the boardwalk (dock landing).
	_bx("FE2Top", 104.0, 108.0, ROOF - 0.4, ROOF, 60.0, 64.0, m_iron, g, "metal")
	_slope_slab("FE2Flight", Vector3(106, 4.0, 84.0), Vector3(106, ROOF, 64.0), 4.0, 0.4, m_iron, g, "metal")
	_bx("FE2Low", 104.0, 108.0, 3.6, 4.0, 84.0, 88.0, m_iron, g, "metal")
	_stunt_rail("FE2Rail", "fire_escape_2", "FIRE ESCAPE RAIL", [Vector3(107.7, ROOF + 1.1, 60.5), Vector3(107.7, ROOF + 1.1, 64.0), Vector3(107.7, 5.1, 84.0), Vector3(107.7, 5.1, 87.5)], g, INF, false, m_iron, 0.09)
	for fe: Array in [[64.0, 68.0, 76.0, 100.0, 4.5], [104.0, 108.0, 64.0, 84.0, 4.0]]:
		var k := 0
		var z := float(fe[2])
		while z <= float(fe[3]):
			var t := (z - float(fe[2])) / (float(fe[3]) - float(fe[2]))
			var yy := lerpf(float(fe[4]), ROOF, t) if fe[0] == 64.0 else lerpf(ROOF, float(fe[4]), t)
			_put("Iron", _bxf(Vector3(float(fe[0]) + 2.0, yy - 0.7, z), Vector3(4.0, 0.15, 0.15)))
			if k % 2 == 0:
				_rod("RodIron", Vector3(float(fe[1]) - 0.3, yy, z), Vector3(float(fe[1]) - 0.3, yy + 1.1, z), 0.05)
			z += 3.0
			k += 1
	# Back doors with lamps, pipes, crates, bags, murals, puddles.
	for p: Vector3 in [Vector3(64.05, 0, 86), Vector3(75.95, 0, 70), Vector3(64.05, 0, 40), Vector3(75.95, 0, 98)]:
		var out := Vector3(1, 0, 0) if p.x < 70.0 else Vector3(-1, 0, 0)
		_put("Dark", _bxf(p + Vector3.UP * 2.0 + out * 0.05, Vector3(0.08, 4.0, 2.4)))
		_put("Lamp", _bxf(p + Vector3.UP * 4.6 + out * 0.3, Vector3(0.5, 0.4, 0.5)))
	_light("AlleyLightA", Vector3(70, 6.0, 60), Color(0.62, 0.75, 1.0), 1.4, 26.0, g)
	_light("AlleyLightB", Vector3(70, 6.0, 92), Color(0.62, 0.75, 1.0), 1.2, 24.0, g)
	_light("AlleyLightC", Vector3(92, 5.0, 91), Color(1.0, 0.8, 0.55), 1.0, 18.0, g)
	_bx("AlleyCrate", 73.0, 76.0, 0.0, 2.4, 80.5, 83.5, m_wood, g, "wood")
	var mural := [Color(0.95, 0.5, 0.2), Color(0.2, 0.6, 0.8), Color(0.95, 0.85, 0.3), Color(0.85, 0.3, 0.5)]
	for k in 4:
		_put("Teal" if k % 2 == 0 else "Orange", _bxf(Vector3(75.94, 3.0 + k * 1.6, 70.0 + k * 0.5), Vector3(0.05, 1.4, 14.0 - k * 2.0)))
		_put("Red" if k % 2 == 0 else "Yellow", _bxf(Vector3(75.93, 3.7 + k * 1.6, 66.0 + k * 1.5), Vector3(0.05, 0.5, 3.0)))
	var _m := mural
	for p: Vector3 in [Vector3(70, 0, 76), Vector3(55, 0, 61), Vector3(90, 0, 55)]:
		_put("WinDark", _bxf(p + Vector3(0, 0.012, 0), Vector3(rng.randf_range(3, 5), 0.01, rng.randf_range(2, 3.5))))
	_sfx_loop("AlleyDrips", "res://assets/sfx/drips_loop.wav", Vector3(70, 2, 76), -20.0, 12.0, g)


# ================================================================ boundary
func _boundary(g0: Node) -> void:
	var g := _group("Terrain", g0)
	# West: the far side of High Street, a row of shop buildings.
	var z := -117.0
	var k := 0
	var mats: Array = [m_brick, m_brick2, m_brick3]
	var hts := [16.0, 12.0, 20.0, 14.0, 18.0, 12.0, 15.0]
	var names := ["PHARMACY", "BOOKS", "TOYS", "CAFE", "BANK", "PIZZA", "BARBER", "FLORIST"]
	while z < 117.0:
		var z1 := minf(z + 26.0, 117.0)
		var h: float = hts[k % hts.size()]
		_block("WestRow%d" % k, -166.0, -150.0, z, z1, h, mats[k % 3], g, "e")
		_shops(Vector3(-150, 0, z1), Vector3(-150, 0, z), Vector3(1, 0, 0), [names[k % names.size()]], [FUN[k % FUN.size()]], g, false)
		z = z1
		k += 1
	# North: an iron fence along the green and the hall; south: fence.
	for e: Array in [[Vector3(-150, 0, -117.2), Vector3(12, 0, -117.2)], [Vector3(108, 0, -117.2), Vector3(130, 0, -117.2)], [Vector3(-150, 0, 117.2), Vector3(-122, 0, 117.2)],
			[Vector3(-50, 0, 117.2), Vector3(162, 0, 117.2)]]:
		_iron_fence(e[0], e[1], g)
	_iron_fence(Vector3(-122, 0, 117.2), Vector3(-50, 0, 117.2), g)


## A solid iron railing fence (3.2 tall) a -> b, bars and finials.
func _iron_fence(a: Vector3, b: Vector3, g: Node) -> void:
	var d := b - a
	var bas := Basis(Vector3.UP, _yaw_of(d))
	var fm := _mat(Color(0.12, 0.13, 0.14, 0.0), 0.6)
	var sb := _solid_box("Fence", Vector3(0.25, 3.2, d.length()), Transform3D(bas, (a + b) * 0.5 + Vector3.UP * 1.6), fm, g, "metal")
	(sb.get_node("Mesh") as MeshInstance3D).visible = false
	for yy: float in [0.4, 2.8]:
		_rod("RodIron", a + Vector3.UP * yy, b + Vector3.UP * yy, 0.07)
	var n := int(d.length() / 0.7)
	for i in n + 1:
		var p := a + d * (float(i) / maxf(n, 1))
		_rod("RodIron", p, p + Vector3.UP * 3.2, 0.04)
		if i % 6 == 0:
			_put("Iron", _bxf(p + Vector3.UP * 1.6, Vector3(0.3, 3.4, 0.3)))


# ================================================================ far away
func _far(g0: Node) -> void:
	var g := _group("Far", g0)
	# The land round the town (looks only, under the level's own floors).
	var land := PlaneMesh.new()
	land.size = Vector2(1400, 1600)
	var lmi := _mi("Land", land, _mat(Color(0.33, 0.45, 0.24), 0.95), Transform3D(Basis.IDENTITY, Vector3(130.0 - 700.0, -0.06, 0)))
	_own(lmi, g)
	# The white church beyond the north end of the green (steeple landmark).
	var c := Vector3(-60, 0, -150)
	_own(_mi("Church", _box(Vector3(22, 14, 36)), m_white_wood, Transform3D(Basis.IDENTITY, c + Vector3(0, 7, 0))), g)
	var roof := PackedVector3Array([Vector3(-12, 0, -18.5), Vector3(12, 0, -18.5), Vector3(-12, 0, 18.5), Vector3(12, 0, 18.5), Vector3(0, 8, -18.5), Vector3(0, 8, 18.5)])
	_own(_mi("ChurchRoof", _hull_mesh(roof), _mat(Color(0.25, 0.27, 0.3), 0.7), Transform3D(Basis.IDENTITY, c + Vector3(0, 14, 0))), g)
	_own(_mi("Tower", _box(Vector3(8, 26, 8)), m_white_wood, Transform3D(Basis.IDENTITY, c + Vector3(0, 13, 22))), g)
	_own(_mi("Belfry", _box(Vector3(6, 6, 6)), m_white_wood, Transform3D(Basis.IDENTITY, c + Vector3(0, 29, 22))), g)
	_own(_mi("Steeple", _cyl(0.2, 18, 3.6, 8), m_white_wood, Transform3D(Basis.IDENTITY, c + Vector3(0, 41, 22))), g)
	for s: float in [-1.0, 1.0]:
		_put("WinDark", _bxf(c + Vector3(s * 11.05, 7, 0), Vector3(0.1, 7, 3), Basis.IDENTITY))
	_put("Dark", _bxf(c + Vector3(0, 29, 25.05), Vector3(3, 4, 0.1)))
	# Houses and trees round the town.
	for i in 26:
		var p := Vector3(rng.randf_range(-230, 110), 0, rng.randf_range(-230, -128))
		if p.distance_to(c) < 34.0:
			continue
		_house_far(p, g)
	for i in 18:
		var p := Vector3(rng.randf_range(-230, 110), 0, rng.randf_range(128, 220))
		_house_far(p, g)
	for i in 16:
		var p := Vector3(rng.randf_range(-260, -176), 0, rng.randf_range(-200, 200))
		_house_far(p, g)
	for i in 110:
		var p := Vector3(rng.randf_range(-320, 130), 0, rng.randf_range(-320, 320))
		if p.x > -168.0 and absf(p.z) < 122.0:
			continue
		if p.distance_to(c) < 30.0:
			continue
		_tree_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(12, 20)), p))
	# The lighthouse across the water on its rocks, the far shore.
	var lh := Vector3(560, -1.6, -140)
	_own(_mi("LightRock", _cyl(30, 6, 22, 14), _mat(Color(0.45, 0.43, 0.4), 0.95), Transform3D(Basis.IDENTITY, lh + Vector3(0, 1.5, 0))), g)
	for k in 6:
		var mat := m_white if k % 2 == 0 else m_red
		_own(_mi("LightBand", _cyl(5.6 - k * 0.35, 6.0, 5.6 - (k + 1) * 0.35, 16), mat, Transform3D(Basis.IDENTITY, lh + Vector3(0, 7.5 + k * 6.0, 0))), g)
	_own(_mi("Lantern", _cyl(2.8, 4.0, 2.8, 12), _mat(Color(1.0, 0.92, 0.6), 0.2, 0.0, 4.0), Transform3D(Basis.IDENTITY, lh + Vector3(0, 42.5, 0))), g)
	_own(_mi("LanternCap", _cyl(0.3, 3.0, 3.6, 12), m_iron, Transform3D(Basis.IDENTITY, lh + Vector3(0, 46.0, 0))), g)
	_own(_mi("Keeper", _box(Vector3(10, 6, 8)), m_white, Transform3D(Basis.IDENTITY, lh + Vector3(12, 7.5, 6))), g)
	_own(_mi("FarShore", _box(Vector3(260, 14, 2600)), _mat(Color(0.32, 0.42, 0.28), 0.95), Transform3D(Basis.IDENTITY, Vector3(1500, 3, 0))), g)
	for i in 40:
		var p := Vector3(rng.randf_range(1380, 1420), 8, rng.randf_range(-1100, 1100))
		_tree_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(30, 50)), p))
	# Sailboats out on the Sound.
	for i in 7:
		var p := Vector3(rng.randf_range(260, 900), WATER_Y, rng.randf_range(-500, 400))
		_own(_mi("SailHull", _box(Vector3(12, 2, 4)), m_white, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p + Vector3(0, 0.6, 0))), g)
		_own(_mi("Sail", _cyl(0.0, 12, 4.0, 3), m_white, Transform3D(Basis.from_scale(Vector3(1, 1, 0.1)), p + Vector3(0, 7.5, 0))), g)


func _house_far(p: Vector3, g: Node) -> void:
	var w := rng.randf_range(12, 20)
	var d := rng.randf_range(10, 16)
	var h := rng.randf_range(8, 13)
	var cols := [Color(0.95, 0.94, 0.9), Color(0.85, 0.8, 0.68), Color(0.62, 0.72, 0.8), Color(0.8, 0.58, 0.5), Color(0.9, 0.85, 0.6)]
	var yaw := rng.randf_range(-0.2, 0.2)
	_own(_mi("House", _box(Vector3(w, h, d)), _mat(cols[rng.randi() % cols.size()], 0.8), Transform3D(Basis(Vector3.UP, yaw), p + Vector3(0, h * 0.5, 0))), g)
	var roof := PackedVector3Array([Vector3(-w * 0.5 - 0.6, 0, -d * 0.5 - 0.6), Vector3(w * 0.5 + 0.6, 0, -d * 0.5 - 0.6), Vector3(-w * 0.5 - 0.6, 0, d * 0.5 + 0.6), Vector3(w * 0.5 + 0.6, 0, d * 0.5 + 0.6), Vector3(-w * 0.5 - 0.6, d * 0.4, 0), Vector3(w * 0.5 + 0.6, d * 0.4, 0)])
	_own(_mi("HouseRoof", _hull_mesh(roof), _mat(Color(0.3, 0.28, 0.3), 0.8), Transform3D(Basis(Vector3.UP, yaw), p + Vector3(0, h, 0))), g)


# ================================================================ water
## The Sound: one big sea plane; falling in resets you at the nearest
## dockhead (a splash; DropReset), north or south of the middle.
func _water(g0: Node) -> void:
	var g := _group("Water", g0)
	var sea := PlaneMesh.new()
	sea.size = Vector2(4000, 4000)
	sea.subdivide_width = 8
	sea.subdivide_depth = 8
	var smi := _mi("Sea", sea, m_sea, Transform3D(Basis.IDENTITY, Vector3(SHORE + 2000.0 - 1.0, WATER_Y, 0)))
	smi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(smi, g)
	var top := WATER_Y + 0.2
	for e: Array in [["SplashNorth", -2000.0, -6.0, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(138, 0.6, -67))],
			["SplashSouth", -6.0, 2000.0, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(138, 0.6, 51))]]:
		var a := Area3D.new()
		a.name = str(e[0])
		a.set_script(load("res://scripts/drop_reset.gd"))
		var z0: float = e[1]
		var z1: float = e[2]
		a.set("size", Vector3(3000.0, 9.0, z1 - z0))
		a.set("kind", "fountain")
		a.set("reset_to", e[3])
		a.position = Vector3(SHORE + 1500.0, top - 4.5, (z0 + z1) * 0.5)
		_own(a, g)


# ================================================================ collectibles
func _collectibles(g0: Node) -> void:
	var g := _group("Collectibles", g0)
	_pickup("letter", "P", FC + Vector3(12.0, 1.7, 0), g)            # on the fountain rim
	_pickup("letter", "O", GZ + Vector3(0, 4.2, 0), g)               # up inside the gazebo roof
	_pickup("letter", "C", Vector3(-108, 10.9, 102), g)              # on the scaffolding (tier 2)
	_pickup("letter", "K", Vector3(85, 7.7, -71.5), g)                 # on a bus roof in the terminal
	_pickup("letter", "E", Vector3(-19, RF + 0.9, 41.5), g)          # garage roof by the elevator
	_pickup("letter", "T", Vector3(158, RAIL_Y + 0.6, 40.4), g)      # on the south dock's railing
	_pickup("laptop", "1", Vector3(-69, 4.9, 50), g)                 # inside the cement mixer
	_pickup("laptop", "2", Vector3(57, 0.6, -104.5), g)              # under the terminal bench (alcove)
	_pickup("laptop", "3", Vector3(-27, L1 + 0.6, 26.5), g)          # the garage stairwell landing


# ================================================================ career (Oct 15)
## The career pieces (Rauel's Oct 15 decisions): laptops 4 and 5, the
## Hidden Hard Drive and the five NO RC DRIVING signs (career runs only),
## and the rooftop gaps (every run). Nothing else in the town moves.
func _career(g0: Node) -> void:
	var g := _group("Career", g0)
	# Laptop 4: on alley block A2's roof, under the water tower (between its
	# legs); laptop 5: in the giant sand bucket on the beach (up the spade).
	_pickup("laptop", "4", Vector3(97.0, ROOF + 0.6, 44.0), g)
	_pickup("laptop", "5", Vector3(137.0, 4.77 + 0.5, 84.0), g)
	# The Hidden Hard Drive: out at the end of the crane jib (scaffold tiers
	# -> tier 3 -> Y onto the jib rail -> grind it out east).
	_pickup("hard_drive", "HD", Vector3(-57.0, 19.0 + 0.6, 62.0), g)
	g.get_child(g.get_child_count() - 1).name = "HardDrive"
	# The five NO RC DRIVING signs (drive into one fast, or land on it).
	# 1: at the foot of the bus shelter ramp, by the newspaper boxes.
	_sign("Sign1", "sign_1", Vector3(-73.0, 0, -26.0), 0.0, g)
	# 2: Main Street's second corner, by the bus terminal.
	_sign("Sign2", "sign_2", Vector3(14.0, 0, -19.0), 0.0, g)
	# 3: on the Town Green beside the memorial path, by the fountain.
	_sign("Sign3", "sign_3", Vector3(-37.0, 0, -63.0), PI * 0.5, g)
	# 4: in the alley behind the bakery, against the green dumpster.
	_sign("Sign4", "sign_4", Vector3(95.6, 0, 52.4), PI * 0.5, g)
	# 5: at the construction site, by the stacked concrete pipes.
	_sign("Sign5", "sign_5", Vector3(-81.4, 0, 78.6), 0.0, g)
	# The rooftop gaps (the alley blocks' roof kickers). Zones are world
	# boxes (the gap nodes sit at the origin).
	# A1 (the diner) east over the north-south alley onto A2.
	_gap("GapDinerHop", "Diner Hop", 1000, 3.0,
		AABB(Vector3(61, 15.6, 39.5), Vector3(5, 6, 8)),
		AABB(Vector3(76, 13.8, 28), Vector3(28, 5, 22)), true, g)
	# A2 south over the east-west alley onto A4.
	_gap("GapSeafoodAlley", "Seafood Alley Gap", 1500, 3.0,
		AABB(Vector3(86, 15.6, 47), Vector3(8, 6, 4)),
		AABB(Vector3(76, 13.8, 60), Vector3(28, 5, 26)), true, g)
	# A4 west over the north-south alley onto A3: the doc's East Haven Gap.
	_gap("GapEastHaven", "East Haven Gap", 2500, 3.0,
		AABB(Vector3(75, 15.6, 70), Vector3(6, 6, 8)),
		AABB(Vector3(44, 13.8, 66), Vector3(20, 5, 38)), true, g)


## A NO RC DRIVING sign (scripts/stunt/career_prop.gd, career runs only).
func _sign(nm: String, id: String, at: Vector3, yaw: float, g: Node) -> void:
	var p := StaticBody3D.new()
	p.name = nm
	p.set_script(load("res://scripts/stunt/career_prop.gd"))
	p.set("object_id", id)
	p.set("look", "sign")
	p.set("size", Vector3(1.2, 2.2, 0.3))
	p.set("color", Color(0.85, 0.12, 0.1))
	p.position = at
	p.rotation.y = yaw
	_own(p, g)


## A named gap (scripts/stunt/stunt_gap.gd): take-off and landing boxes in
## world space (the node at the origin).
func _gap(nm: String, label: String, points: int, secs: float, take: AABB, land: AABB, grind_lands: bool, g: Node) -> void:
	var n := Node3D.new()
	n.name = nm
	n.set_script(load("res://scripts/stunt/stunt_gap.gd"))
	n.set("gap_name", label)
	n.set("points", points)
	n.set("max_seconds", secs)
	n.set("takeoff", take)
	n.set("landing", land)
	n.set("grind_lands", grind_lands)
	_own(n, g)
