extends "res://tools/arena_kit.gd"
## Basher Park level 7: Cheshire Skatepark (Rauel's design doc, level 7;
## concept art direction B7: the serious park on the edge of town, late
## autumn afternoon, a raw underpass beneath the highway bridge, a steel
## vert ramp, a mega ramp along the quarry cliff, fall colours, the
## Sleeping Giant ridge on the horizon).
## North is -z, east is +x. Ground at y 0. Fenced all round, the traprock
## quarry cliff along the north (x -120..60 at z -100, x 60..120 at -70.5):
##   - the parking terrace (west, x -120..-88, raised 7 m): the start, parked
##     toy-scale cars (roof rails, the open-window car with laptop 3), speed
##     bumps, carts, the dumpster; the drop-in down east into the main bowl;
##     the service road ramp down to the south; the mega ramp's tower ramp,
##   - the bowl pair (x -64..-24): the deep main bowl (7 m at its north end,
##     68 degree walls: vert air) and the shallower spine bowl south of it,
##     sharing the red-and-white coping of the spine with the narrow
##     love-seat channel through it; a low notch in the spine bowl's east
##     wall to the street course,
##   - the highway bridge overhead (two carriageways, x -24..2 and 12..38,
##     underside 24 m, a sunlight band between them): the pillar plaza under
##     it (x -22..52, z -76..0) with its thick columns, flared bases you ride
##     up, band rails round three of them (C), the high pillar's laptop
##     platform (16, -25) and the steel I-beam to it,
##   - the street course (x -22..56, z 0..56): the funbox (E in the opening
##     under it, out onto the plaza), the A-frame, the upper plaza and its
##     five-step set with the long handrail, ledges, picnic tables, planters,
##     the gap decks (east),
##   - the vert ramp (east, x 54..108): two 12 m steel transitions, decks at
##     9.5, open to the plaza at its west end, the roll-in up to the platform
##     at its east end; on the south deck the marked kicker (K) under the
##     I-beam (the highest precision rail) with the sloped recovery deck
##     down to the plaza; the access ramp down to the east lane,
##   - the mega ramp along the cliff (z -100..-78): the tower (22 m), the
##     roll-in, the kicker, a 24 m gap to the landing deck under the bridge,
##     the giant quarter pipe running into the cliff,
##   - the snake run (south-west): banked turns, rollers, the broken-concrete
##     gap and the drainage groove (O) down into the drainage ditch,
##   - the graffiti wall (z 64, x 6..84) beside the ditch: its top rail is
##     the signature (T on it), kickers at both ends,
##   - the ditch (z 70..88.6): a puddle in its bottom, the culvert at its
##     east end (laptop 1 in the lit alcove, the low tunnel up to the turn
##     pad), the service road (z 90..106) back west and up to the parking.
## Main loop: parking drop-in -> main bowl -> spine bowl -> street course ->
## pillar plaza -> vert ramp -> (exit ramp, access ramp) -> graffiti wall ->
## ditch and service road -> parking.
## Elevated: vert-ramp deck kicker -> bridge I-beam -> pillar-top landing.
## Scale: the doc's 95 x 70 m about 2.5 times (240 x 208 m inside the fence).
## Built in world metres (no group scale).
## Run: godot --headless --path . --script res://tools/build_basher_cheshire_skatepark.gd

# ---------------------------------------------------------------- layout
const X0 := -120.0        # the fence / boundary
const X1 := 120.0
const Z0 := -100.0        # the quarry cliff (x < 60)
const Z1 := 108.0
const CLIFF_E := -70.5    # the cliff east of x 60
const CLIFF_X := 60.0
const CLIFF_H := 28.0
# The parking terrace.
const TY := 7.0
const TX := -88.0
const TZ0 := -78.0
const TZ1 := 44.0
# The highway bridge.
const GB := 21.0          # the girders' underside
const BY := 24.0          # the deck slab
const DECKS := [Vector2(-24, 2), Vector2(12, 38)]
const PIER_X := [-17.0, -5.0, 19.0, 31.0]
const PIER_Z := [-70.0, -36.0, -10.0]
const PIER_R := 2.6
const CAP_Y := 18.5
const FLARED := [Vector2(-5, -36), Vector2(19, -70), Vector2(-17, -10)]
const FLARE_RT := 4.2
const BAND_Y := 4.6
const HP_C := Vector3(16, 0, -23)    # the high pillar
const HP_TOP := 13.0
const BEAM_Y := 16.3
const BEAM_Z := -26.0
# The bowls (one sculpted surface, x -88..-24, z -78..24).
const SPINE_Z := -12.0
const M_C := Vector2(-44, -28)       # the main bowl (clipped to z < SPINE)
const M_H := Vector2(19, 22)
const S_C := Vector2(-44, 0)         # the spine bowl (clipped to z > SPINE)
const S_H := Vector2(17, 20)
const BOWL_BOX := [Rect2(-64, -51, 40, 40), Rect2(-62, -13, 36, 34)]
const BOWL_IDS := ["main", "spine"]
const BOWL_NAMES := ["MAIN BOWL", "SPINE BOWL"]
const CH_X := -36.0                  # the love-seat channel through the spine
# The snake run and the ditch.
const SN_X := -48.0
const SN_T0 := 26.0
const SN_T1 := 79.3
const SF := 4.5
const DZC := 79.3
const DX0 := -88.0
const DX1 := 112.0
const DDEP := 4.2
const DHALF := 2.0
const DSLOPE := 0.5774
# The vert ramp.
const HZC := -46.0
const HPX0 := 54.0
const HPX1 := 108.0
const HR := 12.0
const HDEG := 78.0
# The graffiti wall.
const WZ := 64.0
const WX0 := 6.0
const WX1 := 84.0
const WH := 3.6
# The mega ramp.
const MZ := -89.0
const MW := 22.0

# ---------------------------------------------------------------- materials
var m_deck: ShaderMaterial
var m_band: ShaderMaterial
var m_bridge: ShaderMaterial
var m_lawn: ShaderMaterial
var m_rock: ShaderMaterial
var m_water: ShaderMaterial
var m_brick: ShaderMaterial
var m_conc: StandardMaterial3D
var m_conc_dark: StandardMaterial3D
var m_conc_warm: StandardMaterial3D
var m_bowl_m: StandardMaterial3D
var m_bowl_s: StandardMaterial3D
var m_ditch: StandardMaterial3D
var m_broken: StandardMaterial3D
var m_vert: StandardMaterial3D
var m_wood: StandardMaterial3D
var m_asphalt: StandardMaterial3D
var m_steel: StandardMaterial3D
var m_rust: StandardMaterial3D
var m_dark: StandardMaterial3D
var m_yellow: StandardMaterial3D
var m_leafpile: StandardMaterial3D
var m_hay: StandardMaterial3D
var m_funbox: StandardMaterial3D
var m_aframe: StandardMaterial3D

## Batched details: key -> [mesh, material, transforms, shadows].
var _sc := {}
var _gf_xf: Array = []
var _gf_col: Array = []
var _crown_xf: Array = []
var _crown_col: Array = []
var _trunk_xf: Array = []
var _leaf_xf: Array = []
var _leaf_col: Array = []
const GF_COLS := [Color(1.0, 0.3, 0.55), Color(0.2, 0.85, 0.95), Color(1.0, 0.82, 0.15), Color(0.45, 0.92, 0.3), Color(1.0, 0.5, 0.12), Color(0.66, 0.36, 0.96), Color(0.18, 0.5, 1.0), Color(0.95, 0.2, 0.2)]
const FALL := [Color(0.86, 0.42, 0.1), Color(0.78, 0.22, 0.1), Color(0.62, 0.12, 0.12), Color(0.92, 0.66, 0.16), Color(0.72, 0.5, 0.14), Color(0.55, 0.3, 0.12), Color(0.45, 0.48, 0.16)]
## Each bowl's rim: [[point, outward normal], ...] about 0.6 m apart.
var _rims: Array = []


func _configure() -> void:
	EDGE_RAILS = true
	OUT = "res://scenes/basher/cheshire_skatepark.tscn"
	TRACK_ID = "basher_cheshire_skatepark"
	TRACK_NAME = "Cheshire Circuit"
	ARENA = true
	USE_TERRAIN = false
	# Late autumn afternoon: the sun low in the south-south-west, so the
	# bridge throws its two broad shadows across the plaza with a sunlight
	# band between them; the vert ramp and the bowls stay in the sun.
	SUN = {"color": Color(1.0, 0.78, 0.52), "energy": 1.2, "rot": Vector3(-26, 335, 0)}
	SKY = {"top": Color(0.32, 0.46, 0.72), "horizon": Color(0.98, 0.78, 0.58), "ground": Color(0.3, 0.26, 0.2)}
	LOOK = {"sky": "table_mountain_2_puresky", "sky_energy": 1.2, "warmth": 0.6, "sun_el": 26.0, "min_sun": 26.0,
		"sun_energy": 2.0, "haze": 0.0005, "saturation": 1.22, "ambient": 0.95}


func _features() -> void:
	_mats()
	var g := _group("Skatepark")
	_ground(g)
	_bowls(g)
	_snake_ditch(g)
	_culvert(g)
	_terrace(g)
	_mega(g)
	_bridge(g)
	_plaza(g)
	_vert_ramp(g)
	_street(g)
	_east_lane(g)
	_wall(g)
	_road(g)
	_boundary(g)
	_outside(g)
	_collectibles(g)
	_career(g)
	_flush(g)
	_rgs_cars_flush(g)
	var start := Marker3D.new()
	start.name = "Start"
	start.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-104, TY + 0.6, -31))
	_own(start, _root)
	_manager("StuntManager", "res://scripts/stunt/stunt_manager.gd", {
		"level_id": "cheshire_skatepark", "bounds_polygon": PackedVector2Array([Vector2(-120, -100), Vector2(60, -100), Vector2(60, -70.5), Vector2(120, -70.5), Vector2(120, 122), Vector2(88, 122), Vector2(88, 108), Vector2(-120, 108)]), "level_name": "Cheshire Circuit", "target_score": 40000,
		"music_track": "cheshire", "start_path": NodePath("../Start"), "kill_height": -25.0,
		"has_signature": true, "signature_name": "GRAFFITI WALL"})


# ================================================================ helpers
func _shader(path: String, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	return m


func _mats() -> void:
	m_deck = _shader("res://shaders/stone_blocks.gdshader", {"stone_a": Color(0.56, 0.58, 0.61), "stone_b": Color(0.5, 0.52, 0.55), "joint": Color(0.34, 0.35, 0.37), "block": Vector2(4.0, 4.0), "joint_w": 0.04})
	m_band = _shader("res://shaders/stone_blocks.gdshader", {"stone_a": Color(0.2, 0.22, 0.25), "stone_b": Color(0.26, 0.28, 0.31), "joint": Color(0.86, 0.86, 0.84), "block": Vector2(0.6, 0.6), "joint_w": 0.05})
	m_bridge = _shader("res://shaders/stone_blocks.gdshader", {"stone_a": Color(0.66, 0.65, 0.62), "stone_b": Color(0.58, 0.57, 0.54), "joint": Color(0.44, 0.43, 0.41), "block": Vector2(6.0, 3.0), "joint_w": 0.05})
	m_brick = _shader("res://shaders/stone_blocks.gdshader", {"stone_a": Color(0.6, 0.28, 0.2), "stone_b": Color(0.5, 0.22, 0.16), "joint": Color(0.74, 0.7, 0.64), "block": Vector2(1.3, 0.5), "joint_w": 0.07})
	m_lawn = _shader("res://shaders/lawn.gdshader", {"grass_a": Color(0.5, 0.5, 0.2), "grass_b": Color(0.4, 0.38, 0.15), "stripe": 16.0})
	m_rock = _shader("res://shaders/granite.gdshader", {"light_col": Color(0.4, 0.39, 0.38), "dark_col": Color(0.2, 0.2, 0.21), "moss": Color(0.5, 0.32, 0.18), "moss_amount": 0.55, "moss_lo": 0.6, "moss_hi": 0.86, "wet_y": -50.0})
	m_water = _shader("res://shaders/water.gdshader", {"shallow": Color(0.36, 0.5, 0.5), "deep": Color(0.18, 0.3, 0.34)})
	m_conc = _tex_mat(Color(0.7, 0.7, 0.7), "asphalt", 0.1, 0.8)
	m_conc_dark = _tex_mat(Color(0.56, 0.56, 0.57), "asphalt", 0.1, 0.85)
	m_conc_warm = _tex_mat(Color(0.74, 0.7, 0.64), "asphalt", 0.1, 0.8)
	m_bowl_m = _tex_mat(Color(0.5, 0.56, 0.62), "asphalt", 0.12, 0.6)
	m_bowl_s = _tex_mat(Color(0.64, 0.64, 0.6), "asphalt", 0.12, 0.65)
	m_ditch = _tex_mat(Color(0.66, 0.66, 0.63), "asphalt", 0.1, 0.75)
	m_broken = _tex_mat(Color(0.4, 0.39, 0.37), "stone", 0.2, 0.9)
	m_vert = _tex_mat(Color(0.4, 0.5, 0.6), "asphalt", 0.14, 0.4, 0.45)
	m_wood = _tex_mat(Color(0.88, 0.68, 0.44), "planks", 0.25, 0.75)
	# (Oct 23, Rauel: "graphical issues with the wood in some parts": on the
	# steep faces the planks, projected from above and from the side at
	# once, blended into a criss-cross grid. Now one or the other.)
	m_wood.uv1_triplanar_sharpness = 14.0
	m_asphalt = _tex_mat(Color(0.4, 0.4, 0.42), "asphalt", 0.08, 0.9)
	m_steel = _mat(Color(0.66, 0.69, 0.72), 0.35, 0.8)
	m_rust = _mat(Color(0.52, 0.28, 0.16), 0.6, 0.55)
	m_dark = _mat(Color(0.1, 0.1, 0.11), 0.8)
	m_yellow = _mat(Color(1.0, 0.78, 0.12), 0.55)
	m_leafpile = _tex_mat(Color(0.86, 0.44, 0.14), "stone", 0.35, 0.95)
	m_hay = _tex_mat(Color(0.9, 0.76, 0.4), "planks", 0.6, 0.95)
	m_funbox = _tex_mat(Color(0.3, 0.52, 0.62), "asphalt", 0.12, 0.6)
	m_aframe = _tex_mat(Color(0.82, 0.3, 0.18), "asphalt", 0.12, 0.6)
	var unit := _box(Vector3.ONE)
	var rod := _cyl(1.0, 1.0, -1.0, 10)
	_reg("CopingR", rod, _mat(Color(0.86, 0.12, 0.1), 0.4, 0.4))
	_reg("CopingW", rod, _mat(Color(0.95, 0.95, 0.93), 0.4, 0.3))
	_reg("SteelRod", rod, m_steel)
	_reg("RustRod", rod, m_rust)
	_reg("Post", _cyl(1.0, 1.0, -1.0, 8), _mat(Color(0.36, 0.38, 0.41), 0.5, 0.7))
	_reg("Steel", unit, m_steel)
	_reg("Rust", unit, m_rust)
	_reg("Dark", unit, m_dark)
	_reg("Grate", unit, _mat(Color(0.16, 0.17, 0.18), 0.5, 0.7), false)
	_reg("Yellow", unit, m_yellow, false)
	_reg("White", unit, _mat(Color(0.95, 0.95, 0.93), 0.6), false)
	_reg("Red", unit, _mat(Color(0.82, 0.14, 0.12), 0.5, 0.2), false)
	_reg("Stripe", unit, _mat(Color(0.08, 0.08, 0.08), 0.6), false)
	_reg("Glass", unit, _mat(Color(0.2, 0.28, 0.36), 0.1, 0.5))
	_reg("Lamp", unit, _mat(Color(1.0, 0.92, 0.72), 0.3, 0.0, 2.4), false)
	_reg("CoolLamp", unit, _mat(Color(0.85, 0.92, 1.0), 0.3, 0.0, 2.2), false)
	_reg("Wheel", _cyl(1.0, 1.0, -1.0, 14), _mat(Color(0.08, 0.08, 0.08), 0.85))
	_reg("Wood", unit, m_wood)
	_reg("Concrete", unit, m_conc)
	_reg("ConcDark", unit, m_conc_dark)
	_reg("Bridge", unit, m_bridge)
	_reg("Hay", unit, m_hay)
	_reg("Pumpkin", _sphere(1.0, 14), _mat(Color(0.96, 0.5, 0.08), 0.55))
	_reg("Stem", _cyl(1.0, 1.0, 0.6, 6), _mat(Color(0.3, 0.42, 0.16), 0.8))
	_reg("Rock", _sphere(1.0, 7), m_rock)
	_reg("RockBox", unit, m_rock)
	_reg("Green", unit, _mat(Color(0.15, 0.38, 0.22), 0.55, 0.3))
	_reg("Orange", unit, _mat(Color(1.0, 0.5, 0.12), 0.55), false)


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
	if not _gf_xf.is_empty():
		_scatter("Graffiti", _cyl(1.0, 1.0, -1.0, 18), _vertex_color_mat(0.6), _gf_xf, _gf_col, g, false)
	if not _trunk_xf.is_empty():
		_scatter("Trunks", _cyl(1.0, 1.0, 0.65, 8), _mat(Color(0.3, 0.21, 0.14), 0.9), _trunk_xf, [], g)
	if not _crown_xf.is_empty():
		_scatter("Crowns", _sphere(1.0, 12), _vertex_color_mat(0.85), _crown_xf, _crown_col, g)
	if not _leaf_xf.is_empty():
		_scatter("Leaves", _leaf_mesh(), _vertex_color_mat(0.8), _leaf_xf, _leaf_col, g, false)


## A fallen leaf: a flat pointed oval with a midrib notch (giant, toy scale).
func _leaf_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 12
	var outline: Array = []
	for i in n:
		var a := TAU * float(i) / n
		var r := 0.5 * (1.0 - 0.35 * absf(sin(a)))
		outline.append(Vector3(cos(a) * r * 0.6, 0.0, sin(a) * 0.5 + sin(a) * absf(sin(a)) * 0.15))
	for i in n:
		var a: Vector3 = outline[i]
		var b: Vector3 = outline[(i + 1) % n]
		for v: Vector3 in [Vector3(0, 0.02, 0), b, a]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	return st.commit()


func _bxf(c: Vector3, s: Vector3, b := Basis.IDENTITY) -> Transform3D:
	return Transform3D(b * Basis.from_scale(s), c)


func _bx(nm: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, mat: Material, parent: Node, surface := "concrete") -> StaticBody3D:
	return _solid_box(nm, Vector3(x1 - x0, y1 - y0, z1 - z0), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)), mat, parent, surface)


## A rod (batched) from a to b.
func _rod(key: String, a: Vector3, b: Vector3, r: float) -> void:
	var d := b - a
	var ln := d.length()
	if ln < 0.01:
		return
	var n := d / ln
	var q := Quaternion(Vector3.UP, n) if n.y > -0.999 else Quaternion(Vector3.RIGHT, PI)
	_put(key, Transform3D(Basis(q) * Basis.from_scale(Vector3(r, ln, r)), (a + b) * 0.5))


## Coping along points: red with a white block every few metres.
func _coping(pts: Array, r := 0.2) -> void:
	var acc := 0.0
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var ln := a.distance_to(b)
		if ln < 0.01:
			continue
		_rod("CopingW" if int((acc + ln * 0.5) / 1.2) % 2 == 1 else "CopingR", a, b, r)
		acc += ln


## Vert air out of a steep wall: a single-point lip with an outward
## direction (the stunt rig shoots you straight up from inside its band).
func _vert_point(nm: String, id: String, display: String, p: Vector3, outward: Vector3, parent: Node) -> void:
	var path := Path3D.new()
	path.name = nm
	path.set_script(load("res://scripts/stunt/stunt_rail.gd"))
	var c := Curve3D.new()
	c.add_point(p)
	path.curve = c
	path.set("rail_id", id)
	path.set("display", display)
	path.set("kind", "lip")
	path.set("outward", Vector3(outward.x, 0, outward.z).normalized())
	_own(path, parent)


## A grindable path (StuntRail): `kind` rail / lip / edge.
func _lock_path(nm: String, id: String, display: String, kind: String, pts: Array, parent: Node, outward := Vector3.ZERO) -> Path3D:
	var path := Path3D.new()
	path.name = nm
	path.set_script(load("res://scripts/stunt/stunt_rail.gd"))
	var c := Curve3D.new()
	for p: Vector3 in pts:
		c.add_point(p)
	c.bake_interval = 0.25
	path.curve = c
	path.set("rail_id", id)
	path.set("display", display)
	path.set("kind", kind)
	path.set("outward", outward)
	_own(path, parent)
	return path


## Posts under a rail down to the floor (y = floor_y) every `every` metres.
func _rail_posts(pts: Array, every: float, floor_y: Callable) -> void:
	var c := Curve3D.new()
	for p: Vector3 in pts:
		c.add_point(p)
	var ln := c.get_baked_length()
	var n := maxi(2, int(ln / every) + 1)
	for k in n:
		var p := c.sample_baked(ln * float(k) / float(n - 1))
		var fy: float = floor_y.call(p)
		var h := p.y - fy - 0.1
		if h > 0.2:
			_put("Post", Transform3D(Basis.from_scale(Vector3(0.1, h, 0.1)), Vector3(p.x, fy + h * 0.5, p.z)))


func _rail(nm: String, id: String, display: String, pts: Array, parent: Node, floor_y: Callable, signature := false) -> Path3D:
	var path := _stunt_rail(nm, id, display, pts, parent, INF, signature)
	_rail_posts(pts, 5.0, floor_y)
	return path


func _zero_y(_p: Vector3) -> float:
	return 0.0


## An autumn lollipop tree (trunk, two or three crowns in fall colours);
## solid trunk if `parent` is given.
func _atree(p: Vector3, h: float, parent: Node = null) -> void:
	var col: Color = FALL[rng.randi() % FALL.size()]
	_trunk_xf.append(Transform3D(Basis.from_scale(Vector3(0.05 * h + 0.2, h * 0.55, 0.05 * h + 0.2)), p + Vector3(0, h * 0.275, 0)))
	for k in 3:
		var off := Vector3(0, h * 0.72, 0) if k == 0 else Vector3(rng.randf_range(-0.22, 0.22) * h, (0.62 + k * 0.14) * h, rng.randf_range(-0.22, 0.22) * h)
		var r := h * (0.34 - k * 0.07)
		_crown_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(r, r * 1.05, r)), p + off))
		_crown_col.append(col.lightened(0.05 * k) if rng.randf() < 0.7 else (FALL[rng.randi() % FALL.size()] as Color))
	if parent:
		_solid_cyl("Trunk", 0.05 * h + 0.25, 4.0, p + Vector3(0, 2.0, 0), _mat(Color(0.3, 0.21, 0.14)), parent)


## Giant fallen leaves scattered over a rect at height y.
func _leaves(rect: Rect2, y: float, n: int, ok := Callable()) -> void:
	for i in n:
		var p := Vector3(rng.randf_range(rect.position.x, rect.end.x), y + 0.012 + rng.randf() * 0.01, rng.randf_range(rect.position.y, rect.end.y))
		if ok.is_valid() and not bool(ok.call(p)):
			continue
		var s := rng.randf_range(0.9, 1.8)
		_leaf_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.06, 0.06)) * Basis.from_scale(Vector3(s, 1.0, s)), p))
		_leaf_col.append(FALL[rng.randi() % FALL.size()])


## Abstract graffiti (fictional, unreadable): bubbly blobs with dark
## outlines and white highlights on a wall at c facing n.
func _graffiti(c: Vector3, n: Vector3, w: float, h: float) -> void:
	var nn := Vector3(n.x, 0, n.z).normalized()
	var along := Vector3.UP.cross(nn).normalized()
	var bs := Basis(Quaternion(Vector3.UP, nn))
	var ca: Color = GF_COLS[rng.randi() % GF_COLS.size()]
	var cb: Color = GF_COLS[rng.randi() % GF_COLS.size()]
	var dark := Color(0.08, 0.06, 0.12)
	var n_blobs := int(clampf(w / (h * 0.7), 2.0, 9.0))
	for i in n_blobs:
		var u := lerpf(-w * 0.42, w * 0.42, (float(i) + 0.5) / float(n_blobs)) + rng.randf_range(-0.15, 0.15) * h
		var v := rng.randf_range(-0.12, 0.12) * h
		var r := rng.randf_range(0.34, 0.46) * h
		var k := rng.randf_range(0.75, 1.15)
		var p := c + along * u + Vector3.UP * v
		_gf(p + nn * 0.03, bs, r * 1.2, r * 1.2 * k, dark)
		_gf(p + nn * 0.05, bs, r, r * k, ca if i % 2 == 0 else cb)
		_gf(p + nn * 0.07 + Vector3.UP * r * 0.35 - along * r * 0.25, bs, r * 0.24, r * 0.16, Color(1, 1, 1))
	for i in 6:
		var u := lerpf(-w * 0.5, w * 0.5, float(i) / 5.0)
		_gf(c + along * u + Vector3.UP * (-h * 0.55 + sin(float(i)) * 0.1 * h) + nn * 0.04, bs, h * 0.16, h * 0.16, cb)
	for i in 3:
		_gf(c + along * rng.randf_range(-w * 0.5, w * 0.5) + Vector3.UP * h * 0.6 + nn * 0.04, bs, h * 0.08, h * 0.08, Color(1, 1, 1))


func _gf(p: Vector3, bs: Basis, rx: float, rz: float, col: Color) -> void:
	_gf_xf.append(Transform3D(bs * Basis.from_scale(Vector3(rx, 0.02, rz)), p))
	_gf_col.append(col)


## Graffiti pieces along a wall face from a to b (y = the pieces' middle).
func _graffiti_wall(a: Vector3, b: Vector3, n: Vector3, h: float, gap := 6.0) -> void:
	var ln := a.distance_to(b)
	var k := 0.0
	while k < ln - 2.0:
		var w := minf(rng.randf_range(4.0, 9.0) * h / 1.6, ln - k)
		if w > 2.0 and rng.randf() < 0.85:
			_graffiti(a.lerp(b, (k + w * 0.5) / ln), n, w, h * rng.randf_range(0.8, 1.1))
		k += w + gap * rng.randf_range(0.5, 1.2)


## A painted arrow on a wall (graffiti style: an exit marker), pointing `dir`
## along the wall face at c facing n.
func _arrow(c: Vector3, n: Vector3, dir: Vector3, s: float, col: Color) -> void:
	var nn := Vector3(n.x, 0, n.z).normalized()
	var bs := Basis(Quaternion(Vector3.UP, nn))
	var d := dir.normalized()
	for k in 5:
		var p := c - d * s * (1.2 - k * 0.3)
		_gf(p + nn * 0.05, bs, s * 0.2, s * 0.2, col)
	for sgn: float in [-1.0, 1.0]:
		var side := nn.cross(d).normalized() * sgn
		for k in 3:
			_gf(c + nn * 0.05 - d * s * 0.25 * k + side * s * 0.25 * k, bs, s * 0.18, s * 0.18, col)
	_gf(c + nn * 0.04, bs, s * 0.32, s * 0.32, Color(0.08, 0.06, 0.12))


## Chevrons on the floor before a launch (pointing along d).
func _chevrons(at: Vector3, d: Vector3, n: int) -> void:
	var f := Vector3(d.x, 0, d.z).normalized()
	var side := Vector3.UP.cross(f)
	for i in n:
		var p := at - f * (float(i) * 2.6)
		for s: float in [-1.0, 1.0]:
			var dir := (f + side * s * 0.9).normalized()
			_put("Yellow", _bxf(p + side * s * 0.9 + Vector3.UP * 0.03, Vector3(0.45, 0.02, 2.2), Basis.looking_at(dir, Vector3.UP)))


## A quad with corner normals; the winding follows the normals.
func _quad_n(st: SurfaceTool, faces: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3, na: Vector3, nb: Vector3, nc: Vector3, nd: Vector3) -> void:
	var avg := na + nb + nc + nd
	var tris := [[a, b, c, na, nb, nc], [a, c, d, na, nc, nd]]
	for t: Array in tris:
		var v0: Vector3 = t[0]
		var v1: Vector3 = t[1]
		var v2: Vector3 = t[2]
		var order := [0, 1, 2] if (v2 - v0).cross(v1 - v0).dot(avg) > 0.0 else [0, 2, 1]
		for k: int in order:
			st.set_normal(t[3 + k])
			st.add_vertex(t[k])
		faces.append_array(PackedVector3Array([v0, v1, v2]))


## A ramp from a profile (Vector2(u along `dir`, y)), `width` wide, solid
## down to y 0: its top, both sides, and the end faces where they stand up
## (`close_start` / `close_end`). Smooth normals along the profile. With
## EDGE_RAILS both top edges grind ("RAMP EDGE").
## (Oct 11: an end of the profile that sits on a floor - a roll-in's toe 1
## cm up, so it doesn't z-fight - has its collision just under that floor
## instead: the 1 cm lip there threw a car 4-6 m/s up and off the floor
## driving onto the ramp. `start_floor`, if not NAN: the height of the
## floor the profile's start sits on, for a ramp that starts 1 cm above
## a raised one.)
func _profile_ramp(nm: String, origin: Vector3, dir: Vector3, prof: Array, width: float, mat: Material, parent: Node, surface := "concrete", close_start := true, close_end := true, edges := true, start_floor := NAN) -> StaticBody3D:
	var f := Vector3(dir.x, 0, dir.z).normalized()
	var side := Vector3.UP.cross(f).normalized()
	var w := width * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var n := prof.size()
	var pts: Array = []
	for p: Vector2 in prof:
		pts.append(origin + f * p.x + Vector3.UP * p.y)
	var seg_n: Array = []
	for i in n - 1:
		var t := ((pts[i + 1] as Vector3) - (pts[i] as Vector3)).normalized()
		seg_n.append(t.cross(side).normalized())
	var vn: Array = []
	for i in n:
		var acc := Vector3.ZERO
		if i > 0:
			acc += seg_n[i - 1]
		if i < n - 1:
			acc += seg_n[i]
		vn.append(acc.normalized())
	for i in n - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var na: Vector3 = vn[i]
		var nb: Vector3 = vn[i + 1]
		# (Sharp corners keep their own normals.)
		if na.dot(seg_n[i]) < 0.9:
			na = seg_n[i]
		if nb.dot(seg_n[i]) < 0.9:
			nb = seg_n[i]
		_quad_n(st, faces, a - side * w, a + side * w, b + side * w, b - side * w, na, na, nb, nb)
		for s: float in [-1.0, 1.0]:
			var ga := Vector3(a.x, origin.y, a.z) + side * s * w
			var gb := Vector3(b.x, origin.y, b.z) + side * s * w
			if a.y - origin.y > 0.005 or b.y - origin.y > 0.005:
				_quad_n(st, faces, a + side * s * w, b + side * s * w, gb, ga, side * s, side * s, side * s, side * s)
	for e: Array in [[0, close_start, -1.0], [n - 1, close_end, 1.0]]:
		var p: Vector3 = pts[int(e[0])]
		if bool(e[1]) and p.y - origin.y > 0.01:
			var g0 := Vector3(p.x, origin.y, p.z)
			var nf := f * float(e[2])
			_quad_n(st, faces, p - side * w, p + side * w, g0 + side * w, g0 - side * w, nf, nf, nf, nf)
	# The ends on a floor: collision 1 cm under it (the looks stay put).
	var ends: Array = []
	var p_last: Vector2 = prof[n - 1]
	if p_last.y < 0.05:
		ends.append([p_last.x, origin.y])
	var p_first: Vector2 = prof[0]
	if p_first.y < 0.05:
		ends.append([p_first.x, origin.y])
	elif not is_nan(start_floor):
		ends.append([p_first.x, start_floor])
	for i in faces.size():
		var v := faces[i]
		for e: Array in ends:
			if absf((v - origin).dot(f) - float(e[0])) < 0.001 and v.y < float(e[1]) + 0.05:
				faces[i] = Vector3(v.x, minf(v.y, float(e[1]) - 0.01), v.z)
	var sb := StaticBody3D.new()
	sb.name = nm
	sb.set_meta("surface", surface)
	var cs := CollisionShape3D.new()
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	sh.set_faces(faces)
	cs.shape = sh
	sb.add_child(cs)
	sb.add_child(_mi("Mesh", st.commit(), mat))
	_own(sb, parent)
	if edges:
		for s: float in [-1.0, 1.0]:
			var ep: Array = []
			for p: Vector3 in pts:
				ep.append(p + side * s * (w - 0.05) + Vector3.UP * 0.03)
			_edge_path(ep, Transform3D.IDENTITY, "RAMP EDGE", parent)
	return sb


## A roll-in profile: `top` of flat at height h, a convex round (rc) into a
## `deg` slope, the slope, a concave round (rr) back to flat at y 0.01.
func _rollin_prof(h: float, deg: float, rc: float, rr: float, top := 0.0) -> Array:
	var a := deg_to_rad(deg)
	var pts: Array = [Vector2(0, h)]
	if top > 0.0:
		pts.append(Vector2(top, h))
	for k in range(1, 9):
		var t := a * float(k) / 8.0
		pts.append(Vector2(top + rc * sin(t), h - rc * (1.0 - cos(t))))
	var cu := top + rc * sin(a)
	var cy := h - rc * (1.0 - cos(a))
	var drop := cy - rr * (1.0 - cos(a)) - 0.01
	var su := cu + drop / tan(a)
	var ccu := su + rr * sin(a)
	for k in 11:
		var t := a * (1.0 - float(k) / 10.0)
		pts.append(Vector2(ccu - rr * sin(t), 0.01 + rr * (1.0 - cos(t))))
	return pts


## A column's flared base you ride up (physical wall travel): a concave
## ring from the floor (radius r_col + rt) curving up to `deg` at the
## column face. Solid (one trimesh).
func _flare(nm: String, c: Vector3, r_col: float, rt: float, deg: float, mat: Material, parent: Node) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var segs := 40
	var prof: Array = []
	for k in 13:
		var a := deg_to_rad(deg) * float(k) / 12.0
		prof.append([r_col + rt - rt * sin(a), rt - rt * cos(a), Vector2(-sin(a), cos(a))])
	for i in segs:
		var a0 := TAU * float(i) / segs
		var a1 := TAU * float(i + 1) / segs
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		for k in prof.size() - 1:
			var p0: Array = prof[k]
			var p1: Array = prof[k + 1]
			var n0: Vector2 = p0[2]
			var n1: Vector2 = p1[2]
			_quad_n(st, faces, c + d0 * float(p0[0]) + Vector3.UP * float(p0[1]), c + d1 * float(p0[0]) + Vector3.UP * float(p0[1]),
				c + d1 * float(p1[0]) + Vector3.UP * float(p1[1]), c + d0 * float(p1[0]) + Vector3.UP * float(p1[1]),
				_fn(d0, n0), _fn(d1, n0), _fn(d1, n1), _fn(d0, n1))
	var sb := StaticBody3D.new()
	sb.name = nm
	sb.set_meta("surface", "concrete")
	var cs := CollisionShape3D.new()
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	sh.set_faces(faces)
	cs.shape = sh
	sb.add_child(cs)
	sb.add_child(_mi("Mesh", st.commit(), mat))
	_own(sb, parent)


## The flare's surface normal at direction d (outward), profile normal n
## (x: outward part, y: up part).
func _fn(d: Vector3, n: Vector2) -> Vector3:
	return (d * -n.x + Vector3.UP * n.y).normalized()
# ---------------------------------------------------------------- sculpted concrete
## One sculpted concrete surface: a Delaunay mesh over `pts` (x, z) with
## heights from `hfn` (Callable(x, z) -> float). `cls` (Callable(centroid)
## -> int) picks each triangle's material in `mats` (-1 drops it). Smooth
## normals, but sharp across creases (the coping), one trimesh collider.
func _sculpt(nm: String, rect: Rect2, pts: PackedVector2Array, hfn: Callable, cls: Callable, mats: Array, parent: Node, surface := "concrete") -> StaticBody3D:
	var seen := {}
	var uniq := PackedVector2Array()
	var inside := rect.grow(0.001)
	for p in pts:
		if not inside.has_point(p):
			continue
		var key := Vector2i(roundi(p.x / 0.12), roundi(p.y / 0.12))
		if seen.has(key):
			continue
		seen[key] = true
		uniq.append(p)
	var verts := PackedVector3Array()
	verts.resize(uniq.size())
	for i in uniq.size():
		var hy: float = hfn.call(uniq[i].x, uniq[i].y)
		verts[i] = Vector3(uniq[i].x, hy, uniq[i].y)
	var tri := _delaunay(uniq)
	# Faces: kept ones, their material, unit normal and weighted normal.
	var f_idx := PackedInt32Array()
	var f_mat := PackedInt32Array()
	var f_n := PackedVector3Array()
	var f_w := PackedVector3Array()
	var v_faces: Array = []
	v_faces.resize(uniq.size())
	for i in uniq.size():
		v_faces[i] = []
	for t in range(0, tri.size(), 3):
		var ia := tri[t]
		var ib := tri[t + 1]
		var ic := tri[t + 2]
		var a := verts[ia]
		var b := verts[ib]
		var c := verts[ic]
		var cr := (b - a).cross(c - a)
		if cr.length() < 0.00002:
			continue
		if cr.y < 0.0:
			var sw := ib
			ib = ic
			ic = sw
			cr = -cr
		var k: int = cls.call((verts[ia] + verts[ib] + verts[ic]) / 3.0)
		if k < 0:
			continue
		var fi := f_mat.size()
		f_idx.append_array(PackedInt32Array([ia, ib, ic]))
		f_mat.append(k)
		f_n.append(cr.normalized())
		f_w.append(cr)
		for v in [ia, ib, ic]:
			(v_faces[v] as Array).append(fi)
	var sts: Array = []
	for m in mats:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		sts.append(st)
	var used := {}
	var faces := PackedVector3Array()
	var cos_crease := cos(deg_to_rad(38.0))
	for fi in f_mat.size():
		var st: SurfaceTool = sts[f_mat[fi]]
		used[f_mat[fi]] = true
		var fn := f_n[fi]
		# (Clockwise seen from the front, as Godot wants.)
		for j: int in [0, 2, 1]:
			var vi := f_idx[fi * 3 + j]
			var acc := Vector3.ZERO
			for of: int in (v_faces[vi] as Array):
				if f_n[of].dot(fn) > cos_crease:
					acc += f_w[of]
			st.set_normal(acc.normalized() if acc.length() > 0.0 else fn)
			st.add_vertex(verts[vi])
		faces.append_array(PackedVector3Array([verts[f_idx[fi * 3]], verts[f_idx[fi * 3 + 1]], verts[f_idx[fi * 3 + 2]]]))
	var sb := StaticBody3D.new()
	sb.name = nm
	sb.set_meta("surface", surface)
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	cs.shape = shape
	sb.add_child(cs)
	for i in mats.size():
		if used.has(i):
			sb.add_child(_mi("Mesh%d" % i, (sts[i] as SurfaceTool).commit(), mats[i]))
	_own(sb, parent)
	print("  %s: %d points, %d triangles" % [nm, uniq.size(), f_mat.size()])
	return sb


## A Delaunay triangulation of pts (Bowyer-Watson in double precision,
## walking to each point; Godot's own works in single precision and
## overlaps triangles on dense point sets like these). CCW index triples.
func _delaunay(pts: PackedVector2Array) -> PackedInt32Array:
	var n := pts.size()
	var px := PackedFloat64Array()
	var pz := PackedFloat64Array()
	px.resize(n + 3)
	pz.resize(n + 3)
	var lo := Vector2(INF, INF)
	var hi := -lo
	for i in n:
		px[i] = pts[i].x
		pz[i] = pts[i].y
		lo = lo.min(pts[i])
		hi = hi.max(pts[i])
	var cx := (lo.x + hi.x) * 0.5
	var cz := (lo.y + hi.y) * 0.5
	var big := maxf(hi.x - lo.x, hi.y - lo.y) * 40.0 + 100.0
	px[n] = cx - big
	pz[n] = cz - big
	px[n + 1] = cx + big
	pz[n + 1] = cz - big
	px[n + 2] = cx
	pz[n + 2] = cz + big
	var tv := PackedInt32Array([n, n + 1, n + 2])
	var tn := PackedInt32Array([-1, -1, -1])
	var alive := PackedByteArray([1])
	var stamp := PackedInt32Array([-1])
	# Insert along rows (alternating), so each walk is short.
	var keys := PackedInt64Array()
	keys.resize(n)
	for i in n:
		var row := int(floor((pz[i] - lo.y) / 3.0))
		var col := int(floor((px[i] - lo.x) * 100.0))
		if row % 2 == 1:
			col = 10000000 - col
		keys[i] = ((row * 20000000 + col) << 20) | i
	keys.sort()
	var last := 0
	for kk in n:
		var i := int(keys[kk] & 0xFFFFF)
		var x := px[i]
		var z := pz[i]
		var t := last
		var steps := 0
		while steps < 200000:
			var moved := false
			for j in 3:
				var a := tv[t * 3 + (j + 1) % 3]
				var b := tv[t * 3 + (j + 2) % 3]
				if (px[b] - px[a]) * (z - pz[a]) - (pz[b] - pz[a]) * (x - px[a]) < 0.0:
					var nb := tn[t * 3 + j]
					if nb >= 0:
						t = nb
						moved = true
						break
			if not moved:
				break
			steps += 1
		# The cavity: every triangle round t whose circumcircle holds the point.
		stamp[t] = kk
		var cav := PackedInt32Array([t])
		var stack := PackedInt32Array([t])
		while not stack.is_empty():
			var c := stack[stack.size() - 1]
			stack.remove_at(stack.size() - 1)
			for j in 3:
				var nb := tn[c * 3 + j]
				if nb >= 0 and stamp[nb] != kk:
					var ia := tv[nb * 3]
					var ib := tv[nb * 3 + 1]
					var ic := tv[nb * 3 + 2]
					var adx := px[ia] - x
					var ady := pz[ia] - z
					var bdx := px[ib] - x
					var bdy := pz[ib] - z
					var cdx := px[ic] - x
					var cdy := pz[ic] - z
					var det := (adx * adx + ady * ady) * (bdx * cdy - cdx * bdy) + (bdx * bdx + bdy * bdy) * (cdx * ady - adx * cdy) + (cdx * cdx + cdy * cdy) * (adx * bdy - bdx * ady)
					if det > 0.0:
						stamp[nb] = kk
						cav.append(nb)
						stack.append(nb)
		# Fill it: a fan from the point to the cavity's edge.
		var by_a := {}
		var by_b := {}
		var made := PackedInt32Array()
		for c in cav:
			for j in 3:
				var nb := tn[c * 3 + j]
				if nb >= 0 and stamp[nb] == kk:
					continue
				var a := tv[c * 3 + (j + 1) % 3]
				var b := tv[c * 3 + (j + 2) % 3]
				var ti := alive.size()
				tv.append_array(PackedInt32Array([a, b, i]))
				tn.append_array(PackedInt32Array([-1, -1, nb]))
				alive.append(1)
				stamp.append(-1)
				if nb >= 0:
					for jj in 3:
						if tn[nb * 3 + jj] == c:
							tn[nb * 3 + jj] = ti
				by_a[a] = ti
				by_b[b] = ti
				made.append(ti)
		for ti in made:
			tn[ti * 3] = int(by_a.get(tv[ti * 3 + 1], -1))
			tn[ti * 3 + 1] = int(by_b.get(tv[ti * 3], -1))
		for c in cav:
			alive[c] = 0
		last = made[made.size() - 1]
	var out := PackedInt32Array()
	for t in alive.size():
		if alive[t] == 0:
			continue
		if tv[t * 3] >= n or tv[t * 3 + 1] >= n or tv[t * 3 + 2] >= n:
			continue
		out.append_array(PackedInt32Array([tv[t * 3], tv[t * 3 + 1], tv[t * 3 + 2]]))
	return out


## Grid points over a rect where the surface is flat or a plain slope
## (second differences ~0); the curved parts get their own points.
func _flat_grid(pts: PackedVector2Array, rect: Rect2, step: float, hfn: Callable, edges_always := true) -> void:
	var nx := maxi(1, int(round(rect.size.x / step)))
	var nz := maxi(1, int(round(rect.size.y / step)))
	var e := step * 0.5
	for i in nx + 1:
		for j in nz + 1:
			var x := rect.position.x + rect.size.x * float(i) / nx
			var z := rect.position.y + rect.size.y * float(j) / nz
			var edge := i == 0 or j == 0 or i == nx or j == nz
			if edge and edges_always:
				pts.append(Vector2(x, z))
				continue
			var h0: float = hfn.call(x, z)
			var hx := absf(float(hfn.call(x + e, z)) + float(hfn.call(x - e, z)) - 2.0 * h0)
			var hz := absf(float(hfn.call(x, z + e)) + float(hfn.call(x, z - e)) - 2.0 * h0)
			if hx < 0.02 and hz < 0.02:
				pts.append(Vector2(x, z))




# ================================================================ ground
func _ground(g0: Node) -> void:
	var g := _group("Ground", g0)
	# Outside the fence: autumn lawn (four pieces, round the park).
	_floor("LawnS", Rect2(-700, Z1, 1400, 700), -0.05, m_lawn, g, "grass")
	_floor("LawnW", Rect2(-700, -700, 700 + X0, 700 + Z1), -0.05, m_lawn, g, "grass")
	_floor("LawnE", Rect2(X1, CLIFF_E, 700 - X1, Z1 - CLIFF_E), -0.05, m_lawn, g, "grass")
	# Inside: the flat concrete (the bowls, the snake run and the ditch are
	# sculpted; the terrace and the road have their own).
	_floor("Plaza", Rect2(-24, -78, X1 + 24, 78 + 66), 0.0, m_deck, g, "concrete")
	_floor("MegaStrip", Rect2(-100, Z0, CLIFF_X + 100, -78 - Z0), 0.0, m_deck, g, "concrete")
	_floor("WestLane", Rect2(-98, TZ1, 10, 90 - TZ1), 0.0, m_asphalt, g, "asphalt")
	# Expansion joints and oil stains on the plaza (under the bridge).
	var x := -22.0
	while x < X1:
		_put("ConcDark", _bxf(Vector3(x, 0.012, -6), Vector3(0.14, 0.02, 144)))
		x += 12.0
	for i in 40:
		var p := Vector3(rng.randf_range(-20, 50), 0.014, rng.randf_range(-74, 0))
		var r := rng.randf_range(0.8, 2.4)
		_put("Dark", _bxf(p, Vector3(r, 0.01, r * rng.randf_range(0.5, 1.0)), Basis(Vector3.UP, rng.randf() * TAU)))


# ================================================================ the bowls
func _sd_rrect(p: Vector2, c: Vector2, half: Vector2, r: float) -> float:
	var q := (p - c).abs() - (half - Vector2(r, r))
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - r


func _sd_bowl(i: int, p: Vector2) -> float:
	if i == 0:
		return maxf(_sd_rrect(p, M_C, M_H, 9.0), p.y - SPINE_Z)
	return maxf(_sd_rrect(p, S_C, S_H, 8.0), SPINE_Z - p.y)


func _sd_grad(i: int, p: Vector2) -> Vector2:
	var e := 0.04
	var gx := _sd_bowl(i, p + Vector2(e, 0)) - _sd_bowl(i, p - Vector2(e, 0))
	var gz := _sd_bowl(i, p + Vector2(0, e)) - _sd_bowl(i, p - Vector2(0, e))
	var gv := Vector2(gx, gz)
	return gv.normalized() if gv.length() > 0.000001 else Vector2(0, 1)


## A bowl's depth at p: the main bowl 5 at the spine, 7 at its deep end.
func _bowl_depth(i: int, p: Vector2) -> float:
	if i == 0:
		return lerpf(5.0, 7.0, smoothstep(2.0, 22.0, SPINE_Z - p.y))
	return 3.6


## The angle (degrees) its wall reaches at the top, at rim point b: the main
## bowl 68 (vert air: steeper than about 57 and the rig sends you straight
## up and back in), 55 at the spine (you transfer over it); the spine bowl
## 48 (you fly out), 28 at the notch in its east wall (the recovery exit).
func _bowl_alpha(i: int, b: Vector2) -> float:
	if i == 0:
		return lerpf(68.0, 55.0, smoothstep(-16.0, -12.5, b.y))
	if b.y < SPINE_Z + 1.5:
		return 48.0
	var dn := absf(angle_difference((b - S_C).angle(), 0.0))
	return lerpf(28.0, 48.0, smoothstep(0.2, 0.42, dn))


func _bowl_h(i: int, p: Vector2) -> float:
	var sd := _sd_bowl(i, p)
	if sd >= 0.0:
		return 0.0
	var s := -sd
	var dep := _bowl_depth(i, p)
	if s > 15.0:
		return -dep
	var b := p + _sd_grad(i, p) * s
	var a := deg_to_rad(_bowl_alpha(i, b))
	var rt := dep / (1.0 - cos(a))
	var w := rt * sin(a)
	if s >= w:
		return -dep
	var r := (w - s) / rt
	return -dep + rt * (1.0 - sqrt(maxf(1.0 - r * r, 0.0)))


## The love-seat channel: a narrow groove through the spine, its floor 1.5
## below the coping, rounded sides.
func _channel_h(p: Vector2) -> float:
	if absf(p.y - SPINE_Z) > 4.0:
		return 0.0
	var cb := -1.5
	var r := absf(p.x - CH_X) - 2.2
	if r <= 0.0:
		return cb
	var rt := 3.2
	var a := acos(clampf(1.0 - 1.5 / rt, -1.0, 1.0))
	var w := rt * sin(a)
	if r >= w:
		return 0.0
	var q := r / rt
	return cb + rt * (1.0 - sqrt(maxf(1.0 - q * q, 0.0)))


func _h_bowls(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var h := 0.0
	for i in 2:
		if (BOWL_BOX[i] as Rect2).has_point(p):
			h = minf(h, _bowl_h(i, p))
	if absf(x - CH_X) < 8.0:
		h = minf(h, _channel_h(p))
	return h


## The rim of bowl i, ~0.6 m apart: [[point, outward normal], ...].
func _rim(i: int, c: Vector2, step := 0.6) -> Array:
	var raw: Array = []
	for k in 900:
		var a := TAU * float(k) / 900.0
		var d := Vector2(cos(a), sin(a))
		var r0 := 0.0
		var r1 := 0.5
		while _sd_bowl(i, c + d * r1) < 0.0 and r1 < 90.0:
			r0 = r1
			r1 += 0.5
		for it in 24:
			var m := (r0 + r1) * 0.5
			if _sd_bowl(i, c + d * m) < 0.0:
				r0 = m
			else:
				r1 = m
		raw.append(c + d * ((r0 + r1) * 0.5))
	var n := raw.size()
	var total := 0.0
	for k in n:
		total += (raw[k] as Vector2).distance_to(raw[(k + 1) % n])
	var count := int(total / step)
	var out: Array = []
	var seg := 0
	var seg_start := 0.0
	for j in count:
		var target := total * float(j) / float(count)
		var a: Vector2 = raw[seg]
		var b: Vector2 = raw[(seg + 1) % n]
		while seg_start + a.distance_to(b) < target and seg < n - 1:
			seg_start += a.distance_to(b)
			seg += 1
			a = raw[seg]
			b = raw[(seg + 1) % n]
		var t := clampf((target - seg_start) / maxf(a.distance_to(b), 0.0001), 0.0, 1.0)
		var p := a.lerp(b, t)
		out.append([p, _sd_grad(i, p)])
	return out


func _bowl_cls(c: Vector3) -> int:
	if c.y > -0.04:
		return 0
	var p := Vector2(c.x, c.z)
	if absf(c.x - CH_X) < 6.5 and absf(c.z - SPINE_Z) < 4.0 and c.y > -1.6:
		return 1
	var best := 0
	var bd := INF
	for i in 2:
		var d := _sd_bowl(i, p)
		if d < bd:
			bd = d
			best = i
	if c.y > -0.85 and bd > -2.0:
		return 2
	return 3 + best


func _bowls(g0: Node) -> void:
	var g := _group("Bowls", g0)
	var hfn := Callable(self, "_h_bowls")
	var centers := [Vector2(-44, -30), Vector2(-44, 4)]
	_rims.clear()
	for i in 2:
		_rims.append(_rim(i, centers[i]))
	var pts := PackedVector2Array()
	# The walls: rings down from each rim point, dense near the top.
	for i in 2:
		for e: Array in _rims[i]:
			var b: Vector2 = e[0]
			var n: Vector2 = e[1]
			var dep := _bowl_depth(i, b)
			var a := deg_to_rad(_bowl_alpha(i, b))
			var rt := dep / (1.0 - cos(a))
			var w := rt * sin(a)
			for k in 16:
				var phi := a * (1.0 - float(k) / 15.0)
				pts.append(b - n * (w - rt * sin(phi)))
			pts.append(b - n * (w + 0.9))
			pts.append(b + n * 0.4)
	# The love-seat channel.
	var z := SPINE_Z - 4.0
	while z <= SPINE_Z + 4.0:
		var rt := 3.2
		var a := acos(clampf(1.0 - 1.5 / rt, -1.0, 1.0))
		for s: float in [-1.0, 1.0]:
			for u: float in [0.0, 1.1, 2.2]:
				pts.append(Vector2(CH_X + s * u, z))
			for k in range(1, 9):
				pts.append(Vector2(CH_X + s * (2.2 + rt * sin(a) * float(k) / 8.0), z))
			pts.append(Vector2(CH_X + s * (2.2 + rt * sin(a) + 0.4), z))
		z += 0.4
	# Dense points where the spine meets the decks, and its crest.
	for cx: float in [-58.0, -27.0]:
		for i in 25:
			for j in 25:
				pts.append(Vector2(cx - 6.0 + i * 0.5, SPINE_Z - 6.0 + j * 0.5))
	var x := -62.0
	while x <= -24.0:
		pts.append(Vector2(x, SPINE_Z))
		x += 0.3
	_flat_grid(pts, BR(), 1.6, hfn)
	_sculpt("BowlPair", BR(), pts, hfn, Callable(self, "_bowl_cls"), [m_deck, m_conc_dark, m_band, m_bowl_m, m_bowl_s], g)
	_bowl_coping(g)
	_bowl_extras(g)


func BR() -> Rect2:
	return Rect2(-88, -78, 64, 102)


## Coping round every rim that has deck behind it (lips, Y), the spine's
## shared coping and the love-seat channel's lips.
func _bowl_coping(g: Node) -> void:
	for i in 2:
		var rim: Array = _rims[i]
		var n := rim.size()
		var ok: Array[bool] = []
		for e: Array in rim:
			var b: Vector2 = e[0]
			var nn: Vector2 = e[1]
			ok.append(_h_bowls(b.x, b.y) > -0.05 and _h_bowls(b.x + nn.x * 0.6, b.y + nn.y * 0.6) > -0.05 and absf(b.y - SPINE_Z) > 0.5)
		var start := -1
		for k in n:
			if not ok[k]:
				start = k
				break
		var runs: Array = []
		if start < 0:
			var all: Array = []
			for k in n + 1:
				all.append(k % n)
			runs.append(all)
		else:
			var cur: Array = []
			for j in range(1, n + 1):
				var k := (start + j) % n
				if ok[k]:
					cur.append(k)
				elif cur.size() > 0:
					runs.append(cur)
					cur = []
			if cur.size() > 0:
				runs.append(cur)
		var ri := 0
		for run: Array in runs:
			if run.size() < 6:
				continue
			var cp: Array = []
			var lp: Array = []
			for k: int in run:
				var b: Vector2 = rim[k][0]
				var nn: Vector2 = rim[k][1]
				cp.append(Vector3(b.x - nn.x * 0.1, 0.06, b.y - nn.y * 0.1))
				lp.append(Vector3(b.x, 0.12, b.y))
			_coping(cp, 0.2)
			ri += 1
			# (No "outward": vert air comes from the steep walls themselves.)
			_lock_path("Coping%s%d" % [BOWL_IDS[i], ri], BOWL_IDS[i] + "_coping", BOWL_NAMES[i] + " COPING", "lip", lp, g)
	# The spine's coping, shared by both bowls (broken by the channel).
	var runs2: Array = [[], []]
	var x := -62.0
	while x <= -24.0:
		if _h_bowls(x, SPINE_Z) > -0.08 and _h_bowls(x, SPINE_Z - 1.0) < -0.3 and _h_bowls(x, SPINE_Z + 1.0) < -0.3:
			(runs2[0 if x < CH_X else 1] as Array).append(Vector3(x, 0.06, SPINE_Z))
		x += 0.5
	for sp: Array in runs2:
		if sp.size() > 2:
			_coping(sp, 0.22)
			var lp: Array = []
			for p: Vector3 in sp:
				lp.append(p + Vector3(0, 0.08, 0))
			_lock_path("SpineCoping", "spine", "SPINE", "lip", lp, g)
	# The love-seat channel's lips.
	for s: float in [-1.0, 1.0]:
		var lp: Array = []
		var z := SPINE_Z - 3.2
		while z <= SPINE_Z + 3.2:
			var u := 2.2
			while u < 8.0 and _h_bowls(CH_X + s * (u + 0.05), z) < -0.01:
				u += 0.05
			lp.append(Vector3(CH_X + s * (u + 0.1), 0.08, z))
			z += 0.4
		_coping(lp, 0.16)
		_lock_path("ChannelLip%d" % int(s + 1.0), "loveseat", "LOVE-SEAT CHANNEL", "lip", lp, g)


## Round the bowls: drains, planters with trees, benches, a pump-track of
## giant leaves, the notch's recovery pad, the street ledge (the bowl line).
func _bowl_extras(g: Node) -> void:
	for c: Vector2 in [Vector2(-44, -36), Vector2(-44, 6)]:
		var y := _h_bowls(c.x, c.y)
		_put("Grate", _bxf(Vector3(c.x, y + 0.02, c.y), Vector3(1.4, 0.03, 1.4)))
	for p: Vector3 in [Vector3(-80, 0, -60), Vector3(-80, 0, 6), Vector3(-30, 0, -66), Vector3(-78, 0, 18)]:
		_bx("Planter", p.x - 2.2, p.x + 2.2, 0.0, 0.8, p.z - 2.2, p.z + 2.2, m_conc_dark, g)
		_put("Dark", _bxf(p + Vector3(0, 0.81, 0), Vector3(3.8, 0.04, 3.8)))
		_atree(p + Vector3(0, 0.8, 0), rng.randf_range(9.0, 12.0), g)
		_leaves(Rect2(p.x - 8, p.z - 8, 16, 16), 0.0, 14, Callable(self, "_on_deck"))
	_bench(Vector3(-78, 0, -36), PI * 0.5, g)
	_bench(Vector3(-78, 0, -4), PI * 0.5, g)
	_bench(Vector3(-46, 0, -60), 0.0, g)
	_recovery("RecoverNotch", Vector3(-20.5, 0, 7.0), -PI * 0.5, g)
	# The street ledge east of the notch (bowl line: off the spine bowl's
	# coping onto it, then down onto the street course).
	_bx("StreetLedge", -20, -8, 0, 0.7, -0.7, 0.7, m_conc_dark, g)
	for s: float in [-1.0, 1.0]:
		_lock_path("StreetLedgeEdge", "street_ledge", "STREET LEDGE", "edge", [Vector3(-19.7, 0.75, s * 0.7), Vector3(-8.3, 0.75, s * 0.7)], g)
		_put("Steel", _bxf(Vector3(-14, 0.7, s * 0.68), Vector3(12, 0.06, 0.08)))
	_leaves(Rect2(-88, -78, 64, 102), 0.0, 140, Callable(self, "_on_deck"))


func _on_deck(p: Vector3) -> bool:
	return _h_bowls(p.x, p.z) > -0.02 and _h_snake(p.x, p.z) > -0.02 and _ditch_h(p.x, p.z) > -0.02


## A park bench: concrete feet, a wooden seat (its edges grind).
func _bench(p: Vector3, yaw: float, g: Node) -> void:
	var b := Basis(Vector3.UP, yaw)
	_solid_box("Bench", Vector3(6.0, 0.9, 1.6), Transform3D(b, p + Vector3(0, 0.45, 0)), m_wood, g, "wood")
	for s: float in [-1.0, 1.0]:
		_put("Concrete", _bxf(p + b * Vector3(s * 2.4, 0.3, 0), Vector3(0.6, 0.62, 1.7), b))
	_edge(Vector3(-3.0, 0.9, 0.8), Vector3(3.0, 0.9, 0.8), Transform3D(b, p), "BENCH", g)
	_edge(Vector3(-3.0, 0.9, -0.8), Vector3(3.0, 0.9, -0.8), Transform3D(b, p), "BENCH", g)


# ================================================================ snake run and ditch
func _sn_x(t: float) -> float:
	var amp := 5.0 * smoothstep(SN_T0, SN_T0 + 12.0, t) * (1.0 - smoothstep(64.0, 76.0, t))
	return SN_X + amp * sin(TAU * (t - SN_T0) / 56.0)


## The snake's centre line nearest (x, z): [t (its z), d (across, + east),
## x'(t), x''(t)].
func _sn_proj(x: float, z: float) -> Array:
	var t := clampf(z, SN_T0, SN_T1)
	var e := 0.25
	for it in 4:
		var f0 := _sn_x(t)
		var fp := _sn_x(t + e)
		var fm := _sn_x(t - e)
		var f1 := (fp - fm) / (2.0 * e)
		var f2 := (fp - 2.0 * f0 + fm) / (e * e)
		var gr := -(x - f0) * f1 - (z - t)
		var gg := f1 * f1 - (x - f0) * f2 + 1.0
		t = clampf(t - gr / maxf(gg, 0.2), SN_T0, SN_T1)
	var fx := _sn_x(t)
	var p1 := _sn_x(t + e)
	var m1 := _sn_x(t - e)
	var d1 := (p1 - m1) / (2.0 * e)
	var d2 := (p1 - 2.0 * fx + m1) / (e * e)
	var nl := sqrt(1.0 + d1 * d1)
	return [t, ((x - fx) - (z - t) * d1) / nl, d1, d2]


## Its floor: flush with the deck at the top, 3.6 down by the gap, down to
## the ditch's bottom at its end; two rollers.
func _sn_bottom(t: float) -> float:
	var b := -3.6 * smoothstep(SN_T0, 58.0, t)
	b = lerpf(b, -DDEP, smoothstep(62.0, 76.0, t))
	for zr: float in [40.0, 49.0]:
		if absf(t - zr) < 4.0:
			b += 0.7 * 0.5 * (1.0 + cos(TAU * (t - zr) / 8.0))
	return minf(b, 0.0)


## The broken-concrete gap: a sharp 1.2 m drop at t 56, a slope back up.
func _sn_gap(t: float) -> float:
	if t < 55.85 or t > 59.6:
		return 0.0
	if t < 56.15:
		return 1.2 * (t - 55.85) / 0.3
	if t < 57.4:
		return 1.2
	return 1.2 * (1.0 - (t - 57.4) / 2.2)


## The wall's angle at the top: steeper round the outside of a bend.
func _sn_alpha(d: float, f2: float) -> float:
	var w := clampf(absf(f2) / 0.05, 0.0, 1.0)
	return 50.0 + 6.0 * w if d * f2 < 0.0 else 50.0 - 8.0 * w


func _h_snake(x: float, z: float) -> float:
	if z < SN_T0 - 0.5 or z > SN_T1 or x < -80.0 or x > -20.0:
		return 0.0
	var pr := _sn_proj(x, z)
	var t: float = pr[0]
	var d: float = pr[1]
	var b := _sn_bottom(t)
	var dep := -b
	var h := 0.0
	var r := absf(d) - SF
	if dep > 0.02:
		if r <= 0.0:
			h = b
		else:
			var a := deg_to_rad(_sn_alpha(d, float(pr[3])))
			var rt := dep / (1.0 - cos(a))
			if r < rt * sin(a):
				var q := r / rt
				h = b + rt * (1.0 - sqrt(maxf(1.0 - q * q, 0.0)))
	if h < -0.3:
		h -= _sn_gap(t) * (1.0 - smoothstep(SF + 0.5, SF + 3.0, absf(d)))
		h -= 0.45 * clampf(1.0 - absf(d) / 1.6, 0.0, 1.0) * smoothstep(42.0, 46.0, t)
	return h


func _ditch_h(x: float, z: float) -> float:
	if x < DX0 or x > DX1 + 0.01:
		return 0.0
	var dep := DDEP * smoothstep(DX0, DX0 + 18.0, x)
	var d := absf(z - DZC) - DHALF
	if d <= 0.0:
		return -dep
	return minf(-dep + d * DSLOPE, 0.0)


func _h_south(x: float, z: float) -> float:
	return minf(_h_snake(x, z), _ditch_h(x, z))


func _south_cls(c: Vector3) -> int:
	if c.y > -0.04:
		return 0
	if _ditch_h(c.x, c.z) <= _h_snake(c.x, c.z) + 0.01:
		return 2
	var pr := _sn_proj(c.x, c.z)
	var d := absf(float(pr[1]))
	var t: float = pr[0]
	if t > 55.8 and t < 59.6 and d < SF + 2.0:
		return 5
	if d < 1.5 and t > 43.0:
		return 4
	return 1 if d < SF + 0.05 else 3


func _snake_ditch(g0: Node) -> void:
	var g := _group("SnakeAndDitch", g0)
	var hfn := Callable(self, "_h_south")
	# --- west part: the snake run and the ditch's west end (x -88..-24)
	var pts := PackedVector2Array()
	var t := SN_T0
	while t <= SN_T1 + 0.001:
		var pr := _sn_proj(_sn_x(t), t)
		var c := Vector2(_sn_x(t), t)
		var d1: float = pr[2]
		var nl := sqrt(1.0 + d1 * d1)
		var nrm := Vector2(1.0, -d1) / nl
		var dep := -_sn_bottom(t)
		for s: float in [-1.0, 1.0]:
			for u: float in [0.0, 0.8, 1.6, SF * 0.5, SF, SF + 1.0]:
				pts.append(c + nrm * s * u)
			if dep > 0.02:
				var a := deg_to_rad(_sn_alpha(s, float(pr[3])))
				var rt := dep / (1.0 - cos(a))
				for k in range(1, 15):
					pts.append(c + nrm * s * (SF + rt * sin(a * float(k) / 14.0)))
				pts.append(c + nrm * s * (SF + rt * sin(a) + 0.5))
				pts.append(c + nrm * s * (SF + rt * sin(a) + 2.2))
		t += 0.1 if (t > 55.6 and t < 56.4) else 0.6
	for tt: float in [55.85, 56.15, 57.4, 59.6]:
		var c := Vector2(_sn_x(tt), tt)
		for k in 25:
			pts.append(c + Vector2(-8.0 + k * (16.0 / 24.0), 0))
	_ditch_points(pts, DX0, -24.0, 1.0)
	var ra := Rect2(-88, 24, 64, 66)
	_flat_grid(pts, ra, 2.0, hfn)
	var mats := [m_deck, m_conc_dark, m_ditch, m_conc, _mat(Color(0.2, 0.21, 0.22), 0.6, 0.5), m_broken]
	_sculpt("SnakeRun", ra, pts, hfn, Callable(self, "_south_cls"), mats, g)
	# --- east part: the ditch (x -24..112)
	var pb := PackedVector2Array()
	_ditch_points(pb, -24.0, DX1, 3.0)
	var rb := Rect2(-24, 66, DX1 + 24, 24)
	_flat_grid(pb, rb, 3.0, hfn)
	_sculpt("Ditch", rb, pb, hfn, Callable(self, "_south_cls"), mats, g)
	# The snake run's coping (the deck behind it all round).
	var t_end := SN_T0
	while -_sn_bottom(t_end) < 0.6:
		t_end += 0.5
	for s: float in [-1.0, 1.0]:
		var lp: Array = []
		t = t_end
		while t <= 66.0:
			var p := _sn_rim_pt(t, s)
			if _ditch_h(p.x, p.z) > -0.05:
				lp.append(p)
			t += 1.0
		var cp: Array = []
		for p: Vector3 in lp:
			cp.append(p + Vector3(0, -0.04, 0))
		_coping(cp, 0.18)
		_lock_path("SnakeCoping%d" % int(s + 1.0), "snake_coping", "SNAKE RUN COPING", "lip", lp, g)
	# The drainage groove: grates down the middle, its lock edge (Y).
	var gp: Array = []
	t = 44.0
	while t <= 76.0:
		var c := Vector2(_sn_x(t), t)
		var pr := _sn_proj(c.x, c.y)
		var d1: float = pr[2]
		var nrm := Vector2(1.0, -d1) / sqrt(1.0 + d1 * d1)
		var e := c + nrm * 1.65
		gp.append(Vector3(e.x, _h_south(e.x, e.y) + 0.08, e.y))
		t += 1.0
	_lock_path("DrainGroove", "drain_groove", "DRAINAGE GROOVE", "edge", gp, g)
	for i in gp.size() - 1:
		var a: Vector3 = gp[i]
		var b: Vector3 = gp[i + 1]
		var mid := (a + b) * 0.5 + Vector3(0, -0.04, 0)
		var bs := Basis.looking_at((b - a).normalized(), Vector3.UP)
		if i % 2 == 0:
			_put("Yellow", _bxf(mid + bs.x * 0.15, Vector3(0.2, 0.03, a.distance_to(b) * 0.8), bs))
	# Broken slabs tipped up along the gap's sides, rubble.
	for k in 8:
		var tt := rng.randf_range(55.0, 60.0)
		var s := -1.0 if k % 2 == 0 else 1.0
		var c := Vector2(_sn_x(tt), tt)
		var p := Vector3(c.x + s * rng.randf_range(SF + 4.0, SF + 7.0), 0, c.y)
		if _h_south(p.x, p.z) > -0.05:
			_put("ConcDark", _bxf(p + Vector3(0, 0.2, 0), Vector3(rng.randf_range(1.2, 2.4), 0.35, rng.randf_range(1.0, 2.0)), Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.25, 0.25))))
	# The puddle in the ditch's bottom (wet: less grip, slower, no crash).
	var pud := _bx("Puddle", 28, 46, -DDEP - 0.4, -DDEP + 0.025, DZC - 1.6, DZC + 1.6, m_water, g, "water")
	(pud.get_node("Mesh") as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_leaves(Rect2(-80, 76, 190, 6), -DDEP, 90)
	_recovery("RecoverSnake", Vector3(-62, 0, 34), PI, g)
	_recovery("RecoverDitch", Vector3(64, -DDEP, DZC), PI * 0.5, g)


## Points across the ditch every `step` in x (x0..x1).
func _ditch_points(pts: PackedVector2Array, x0: float, x1: float, step: float) -> void:
	var x := x0
	while x <= x1 + 0.001:
		var bank := DDEP / DSLOPE
		for s: float in [-1.0, 1.0]:
			for u: float in [0.0, 1.0, DHALF]:
				pts.append(Vector2(x, DZC + s * u))
			for k in range(1, 9):
				pts.append(Vector2(x, DZC + s * (DHALF + bank * float(k) / 8.0)))
			pts.append(Vector2(x, DZC + s * (DHALF + bank + 0.6)))
		x += step
	# The west end (shallower toward x -88: banks closer in).
	x = DX0
	while x < DX0 + 19.0:
		var dep := DDEP * smoothstep(DX0, DX0 + 18.0, x)
		for s: float in [-1.0, 1.0]:
			for k in 6:
				pts.append(Vector2(x, DZC + s * (DHALF + dep / DSLOPE * float(k) / 5.0)))
		x += 1.0


func _sn_rim_pt(t: float, s: float) -> Vector3:
	var pr := _sn_proj(_sn_x(t), t)
	var d1: float = pr[2]
	var nl := sqrt(1.0 + d1 * d1)
	var nrm := Vector2(1.0, -d1) / nl
	var dep := -_sn_bottom(t)
	var a := deg_to_rad(_sn_alpha(s, float(pr[3])))
	var rt := dep / (1.0 - cos(a))
	var c := Vector2(_sn_x(t), t) + nrm * s * (SF + rt * sin(a) - 0.08)
	return Vector3(c.x, 0.1, c.y)


## The culvert at the ditch's east end: a concrete headwall with a lit
## alcove at the bottom (laptop 1) and a low tunnel south, up to the turn
## pad at the end of the service road.
func _culvert(g0: Node) -> void:
	var g := _group("Culvert", g0)
	var wall := m_conc_dark
	var az0 := 76.8
	var az1 := 81.8
	var ax0 := 113.0
	var ax1 := 118.0
	var tz1 := 94.0
	_bx("HeadwallN", DX1, X1, -5.0, 0.0, 66.0, az0, wall, g)
	_bx("HeadwallLintel", DX1, ax0, -0.4, 0.0, az0, az1, wall, g)
	_bx("TunnelWallW", DX1, ax0, -5.0, 0.0, az1, tz1, wall, g)
	_bx("TunnelWallE", ax1, X1, -5.0, 0.0, az0, 106.0, wall, g)
	_bx("TunnelRoof", ax0, ax1, -0.4, 0.0, az0, tz1, m_asphalt, g, "asphalt")
	_bx("AlcoveFloor", ax0 - 1.0, ax1, -DDEP - 1.0, -DDEP, az0, az1, m_ditch, g)
	# The tunnel's floor: up from the alcove to the turn pad (z 108).
	_hull_body("TunnelFloor", PackedVector3Array([Vector3(ax0, -DDEP, az1), Vector3(ax1, -DDEP, az1), Vector3(ax0, 0.0, 108.0), Vector3(ax1, 0.0, 108.0),
		Vector3(ax0, -DDEP - 1.0, az1), Vector3(ax1, -DDEP - 1.0, az1), Vector3(ax0, -DDEP - 1.0, 108.0), Vector3(ax1, -DDEP - 1.0, 108.0)]), Transform3D.IDENTITY, m_ditch, g)
	# The open trench (z 94..108): walls with kerbs above the road.
	_bx("TrenchWallW", DX1, ax0, -5.0, 0.5, tz1, 108.0, wall, g)
	_bx("TrenchKerbE", ax1, ax1 + 0.6, 0.0, 0.5, tz1, 108.0, wall, g)
	for zz in range(int(tz1), 108, 2):
		for xk: float in [ax0 - 0.3, ax1 + 0.3]:
			_put("Yellow" if int(zz / 2.0) % 2 == 0 else "Stripe", _bxf(Vector3(xk, 0.52, float(zz) + 1.0), Vector3(0.62, 0.04, 2.0)))
	# A kerb along the headwall's top edge (it drops 4 m into the ditch).
	_bx("HeadwallKerb", DX1, DX1 + 0.6, 0.0, 0.5, 70.0, 88.6, wall, g)
	# The culvert mouth: a big pipe ring round the alcove, a grille.
	for k in 24:
		var a := PI * float(k) / 23.0
		var p := Vector3(DX1 - 0.15, -DDEP + 0.2 + sin(a) * 3.7, (az0 + az1) * 0.5 + cos(a) * 3.0)
		_put("ConcDark", _bxf(p, Vector3(0.4, 0.55, 0.55), Basis(Vector3.RIGHT, -a)))
	_light("CulvertLight", Vector3((ax0 + ax1) * 0.5, -1.6, (az0 + az1) * 0.5), Color(1.0, 0.78, 0.5), 2.2, 11.0, g)
	_put("Lamp", _bxf(Vector3((ax0 + ax1) * 0.5, -0.45, (az0 + az1) * 0.5), Vector3(2.0, 0.08, 0.5)))
	_put("Lamp", _bxf(Vector3((ax0 + ax1) * 0.5, -0.45, 88.0), Vector3(2.0, 0.08, 0.5)))
	_graffiti_wall(Vector3(ax1 - 0.05, -2.3, az0 + 0.4), Vector3(ax1 - 0.05, -2.0, tz1 - 0.5), Vector3(-1, 0, 0), 1.4, 1.5)
	_graffiti_wall(Vector3(DX1 - 0.05, -2.0, 67.0), Vector3(DX1 - 0.05, -2.0, az0 - 0.4), Vector3(-1, 0, 0), 1.6, 1.0)
	_label("DRAIN 7", Vector3(DX1 - 0.08, -0.25, (az0 + az1) * 0.5), Vector3(-1, 0, 0), 120, Color(0.95, 0.85, 0.5), g)
	_sfx_loop("CulvertDrips", "res://assets/sfx/drips_loop.wav", Vector3(115, -2, 80), -18.0, 12.0, g)


# ================================================================ parking terrace
func _terrace(g0: Node) -> void:
	var g := _group("Terrace", g0)
	_bx("TerraceBody", X0, TX, 0.0, TY, TZ0, TZ1, m_asphalt, g, "asphalt")
	# The retaining wall's concrete face (graffiti on it), a kerb along the top.
	_put("ConcDark", _bxf(Vector3(TX + 0.04, TY * 0.5, (TZ0 + TZ1) * 0.5), Vector3(0.08, TY, TZ1 - TZ0)))
	_graffiti_wall(Vector3(TX + 0.1, 3.4, TZ0 + 2.0), Vector3(TX + 0.1, 3.4, -40.0), Vector3(1, 0, 0), 3.0, 3.0)
	_graffiti_wall(Vector3(TX + 0.1, 3.4, -22.0), Vector3(TX + 0.1, 3.4, TZ1 - 2.0), Vector3(1, 0, 0), 3.0, 3.0)
	_put("Steel", _bxf(Vector3(TX - 0.1, TY + 0.03, (TZ0 + TZ1) * 0.5), Vector3(0.25, 0.08, TZ1 - TZ0)))
	for e: Array in [[Vector3(TX, TY, TZ0 + 0.5), Vector3(TX, TY, -38.5)], [Vector3(TX, TY, -23.5), Vector3(TX, TY, TZ1 - 0.5)]]:
		_lock_path("TerraceEdge", "terrace_edge", "TERRACE EDGE", "edge", [(e[0] as Vector3) + Vector3(-0.2, 0.05, 0), (e[1] as Vector3) + Vector3(-0.2, 0.05, 0)], g)
	# Bay lines and the lane's arrows.
	# (Oct 23, Rauel: "Parking Lot line issues": the last two hung in the
	# air past the terrace's end, over the ramp down.)
	for k in 15:
		var z := -74.75 + k * 9.5
		if (z > -41.0 and z < -20.0) or z > TZ1 - 1.0:
			continue
		_put("White", _bxf(Vector3(-104.5, TY + 0.025, z), Vector3(11.0, 0.03, 0.25)))
	var z2 := -74.0
	while z2 < 40.0:
		_put("Yellow", _bxf(Vector3(-93.5, TY + 0.02, z2), Vector3(0.3, 0.02, 3.0)))
		z2 += 7.0
	# The drop-in: off the terrace's edge, down east toward the main bowl.
	_profile_ramp("DropIn", Vector3(TX, 0, -31), Vector3(1, 0, 0), _rollin_prof(TY, 34.0, 5.0, 12.0), 14.0, m_conc_warm, g, "concrete", false, true)
	_chevrons(Vector3(-92, TY, -31), Vector3(1, 0, 0), 3)
	_rod("SteelRod", Vector3(TX, TY + 0.06, -37.8), Vector3(TX, TY + 0.06, -24.2), 0.2)
	_label("DROP IN", Vector3(TX + 0.12, TY - 1.2, -31), Vector3(1, 0, 0), 200, Color(1.0, 0.85, 0.25), g)
	# The service road's ramp down from the terrace's south end.
	_profile_ramp("ServiceRamp", Vector3(-109, 0, TZ1), Vector3(0, 0, 1), [Vector2(0, TY), Vector2(46.0, 0.01)], 22.0, m_asphalt, g, "asphalt", false, true)
	for s: float in [-1.0, 1.0]:
		_put("White", _bxf(Vector3(-109 + s * 10.4, TY * 0.5 + 0.03, TZ1 + 23.0), Vector3(0.25, 0.02, 46.4), Basis(Vector3.RIGHT, atan2(TY, 46.0))))
	# Parked toy-scale cars, nose to the tower ramp (west), 4.5 m apart: their
	# roofs are a hopping line (the roof kicker from the south); the north one
	# has its window open (laptop 3).
	var cols := [Color(0.82, 0.2, 0.16), Color(0.2, 0.42, 0.8), Color(0.95, 0.86, 0.32), Color(0.92, 0.92, 0.9), Color(0.25, 0.6, 0.42), Color(0.55, 0.3, 0.6), Color(0.15, 0.17, 0.2)]
	var ci := 0
	for z: float in [-70.0, -60.5, -51.0, -13.0, -3.5, 6.0, 15.5, 25.0]:
		_parked_car("ParkedCar%d" % ci, Vector3(-104.5, TY, z), PI * 0.5, cols[ci % cols.size()], g, z == -70.0)
		ci += 1
	_kicker("RoofKicker", Vector3(-104.5, TY, 42.0), 0.0, 13.0, 5.0, 3.8, m_wood, g, 0.0, "wood")
	# Speed bumps across the lane, a dumpster (its lid a kicker), carts.
	for z: float in [-56.0, 32.0]:
		_curb("SpeedBump", Vector3(-93.5, TY, z), 0.0, Vector3(10.6, 0.35, 2.6), m_yellow, g, 0.9)
		for k in 5:
			_put("Stripe", _bxf(Vector3(-97.5 + k * 2.0, TY + 0.36, z), Vector3(0.8, 0.02, 1.0)))
	_bx("Dumpster", -94.0, -89.0, TY, TY + 2.8, -16.0, -8.0, _mat(Color(0.15, 0.36, 0.22), 0.55, 0.3), g, "metal")
	_hull_body("DumpsterLid", PackedVector3Array([Vector3(-94, TY + 2.8, -8), Vector3(-89, TY + 2.8, -8), Vector3(-94, TY + 2.8, -16), Vector3(-89, TY + 2.8, -16), Vector3(-94, TY + 4.2, -16), Vector3(-89, TY + 4.2, -16)]), Transform3D.IDENTITY, _mat(Color(0.1, 0.26, 0.16), 0.5, 0.3), g, "metal")
	_kicker("DumpsterRamp", Vector3(-91.5, TY, 2.0), 0.0, 10.0, 5.0, 2.8, m_wood, g, 0.0, "wood")
	for k in 3:
		_cart(Vector3(-91.5, TY, 14.0 + k * 5.2), 0.0, g)
	# Lamps along the lane's east edge, pumpkins on hay bales by the start.
	for z: float in [-66.0, -44.0, 6.0, 38.0]:
		_lamp(Vector3(-89.2, TY, z), g)
	_hay_pumpkins(Vector3(-105, TY, -47.0), g)
	_hay_pumpkins(Vector3(-105, TY, -17.1), g)
	_recovery("RecoverParking", Vector3(-96, TY, -46), -PI * 0.5, g)
	_leaves(Rect2(-110, TZ0, 22, TZ1 - TZ0), TY, 120)


## A toy-scale parked car (5 x 11 m), length along its local z; its roof's
## long edges grind. With `open_window`, a niche in its +x side (the open
## window) holds laptop 3.
var _car_i := 0
func _parked_car(nm: String, p: Vector3, yaw: float, col: Color, parent: Node, open_window := false) -> void:
	var b := Basis(Vector3.UP, yaw)
	var paint := _mat(col, 0.3, 0.35)
	var glass := _mat(Color(0.15, 0.2, 0.26), 0.1, 0.5)
	var ln := 11.0
	var body_h := 2.0
	var cab_h := 1.8
	var cab_l := 6.6
	var cy := 0.35 + body_h + cab_h * 0.5
	var top := 0.35 + body_h + cab_h
	if open_window:
		_solid_box(nm, Vector3(5.0, body_h, ln), Transform3D(b, p + Vector3.UP * (body_h * 0.5 + 0.35)), paint, parent, "metal")
		_solid_box(nm + "CabL", Vector3(3.2, cab_h, cab_l), Transform3D(b, p + b * Vector3(-0.6, cy, 0.4)), glass, parent, "metal")
		_solid_box(nm + "CabF", Vector3(1.2, cab_h, (cab_l - 3.0) * 0.5), Transform3D(b, p + b * Vector3(1.6, cy, 0.4 - 1.5 - (cab_l - 3.0) * 0.25)), glass, parent, "metal")
		_solid_box(nm + "CabR", Vector3(1.2, cab_h, (cab_l - 3.0) * 0.5), Transform3D(b, p + b * Vector3(1.6, cy, 0.4 + 1.5 + (cab_l - 3.0) * 0.25)), glass, parent, "metal")
		_solid_box(nm + "CabTop", Vector3(1.2, 0.3, 3.0), Transform3D(b, p + b * Vector3(1.6, top - 0.15, 0.4)), paint, parent, "metal")
		_put("Dark", _bxf(p + b * Vector3(0.95, 0.35 + body_h + 0.25, 0.4), Vector3(0.1, 0.5, 2.8), b))
		_pickup("laptop", "3", p + b * Vector3(1.6, 0.35 + body_h + 0.02, 0.4), parent)
	else:
		# (Oct 23, Rauel: the lot "still uses the old car models".) The same
		# solid boxes under Rgsdev's sedan in the car's colour; its roof
		# rack's bars grind (the roof edges did before). The car with the
		# open window stays as it was.
		_solid_box(nm, Vector3(5.0, body_h, ln), Transform3D(b, p + Vector3.UP * (body_h * 0.5 + 0.35)), null, parent, "metal").get_node("Mesh").free()
		_solid_box(nm + "Cab", Vector3(4.4, cab_h, cab_l), Transform3D(b, p + b * Vector3(0, cy, 0.4)), null, parent, "metal").get_node("Mesh").free()
		_rgs_car(nm, p, yaw, _car_i, Vector3(5.0, top, ln), col, parent, true, "lot_" + nm.to_snake_case())
		_car_i += 1
		var hx := Transform3D(b, p)
		for s: float in [-1.0, 1.0]:
			_edge(Vector3(s * 2.5, 0.35 + body_h, -ln * 0.5 + 0.3), Vector3(s * 2.5, 0.35 + body_h, -cab_l * 0.5 + 0.1), hx, "CAR HOOD", parent)
		return
	_put("Glass", _bxf(p + b * Vector3(0, top + 0.06, 0.4), Vector3(4.5, 0.12, cab_l + 0.1), b))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_put("Wheel", Transform3D(b * Basis(Vector3.FORWARD, PI * 0.5) * Basis.from_scale(Vector3(1.0, 0.7, 1.0)), p + b * Vector3(sx * 2.35, 1.0, sz * (ln * 0.5 - 2.3))))
		_put("Lamp", _bxf(p + b * Vector3(sx * 1.7, body_h - 0.3, -ln * 0.5 - 0.03), Vector3(0.9, 0.5, 0.06), b))
		_put("Red", _bxf(p + b * Vector3(sx * 1.8, body_h - 0.2, ln * 0.5 + 0.03), Vector3(0.8, 0.4, 0.06), b))
	var xf := Transform3D(b, p)
	for s: float in [-1.0, 1.0]:
		_edge(Vector3(s * 2.2, top + 0.12, 0.4 - cab_l * 0.5 + 0.3), Vector3(s * 2.2, top + 0.12, 0.4 + cab_l * 0.5 - 0.3), xf, "CAR ROOF", parent)
		_edge(Vector3(s * 2.5, 0.35 + body_h, -ln * 0.5 + 0.3), Vector3(s * 2.5, 0.35 + body_h, -cab_l * 0.5 + 0.1), xf, "CAR HOOD", parent)


func _cart(p: Vector3, yaw: float, g: Node) -> void:
	var b := Basis(Vector3.UP, yaw)
	_solid_box("Cart", Vector3(3.0, 2.4, 4.6), Transform3D(b, p + Vector3(0, 1.9, 0)), _mat(Color(0.75, 0.77, 0.8, 0.85), 0.3, 0.8), g, "metal")
	_put("Red", _bxf(p + b * Vector3(0, 3.15, 2.5), Vector3(3.0, 0.2, 0.3), b))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.8, 1.8]:
			_put("Wheel", Transform3D(b * Basis(Vector3.FORWARD, PI * 0.5) * Basis.from_scale(Vector3(0.35, 0.25, 0.35)), p + b * Vector3(sx * 1.3, 0.35, sz)))
		_put("Steel", _bxf(p + b * Vector3(sx * 1.3, 0.55, 0), Vector3(0.12, 0.5, 4.0), b))


func _lamp(p: Vector3, g: Node, h := 8.0) -> void:
	_solid_cyl("LampPost", 0.16, h, p + Vector3(0, h * 0.5, 0), _mat(Color(0.3, 0.32, 0.34), 0.5, 0.7), g)
	_put("Dark", _bxf(p + Vector3(0, h + 0.1, 0), Vector3(1.6, 0.3, 0.8)))
	_put("Lamp", _bxf(p + Vector3(0, h - 0.07, 0), Vector3(1.3, 0.05, 0.6)))


## Two hay bales with pumpkins on top (a fall display).
func _hay_pumpkins(p: Vector3, g: Node) -> void:
	_bx("HayBale", p.x - 3.0, p.x + 3.0, p.y, p.y + 2.2, p.z - 1.6, p.z + 1.6, m_hay, g, "wood")
	_bx("HayBale", p.x - 1.6, p.x + 1.6, p.y + 2.2, p.y + 4.0, p.z - 1.4, p.z + 1.4, m_hay, g, "wood")
	for q: Vector3 in [Vector3(-2.0, 2.2, 0.4), Vector3(0.2, 4.0, 0.0), Vector3(2.1, 2.2, -0.3), Vector3(3.6, 0.0, 1.8)]:
		var r := rng.randf_range(0.8, 1.2)
		var c := p + q + Vector3(0, r * 0.72, 0)
		_put("Pumpkin", Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(r * 1.15, r * 0.8, r * 1.15)), c))
		_put("Stem", _bxf(c + Vector3(0, r * 0.82, 0), Vector3(0.14, 0.4, 0.14)))


## A heap of giant fallen leaves: a soft rounded mound you can land in
## ("leaf": a little less grip), leaves strewn round it.
func _leaf_pile(nm: String, c: Vector3, size: Vector2, g: Node) -> void:
	var w := size.x * 0.5
	var d := size.y * 0.5
	var pts := PackedVector3Array()
	for k in 12:
		var a := TAU * float(k) / 12.0
		pts.append(c + Vector3(cos(a) * w, 0, sin(a) * d))
		pts.append(c + Vector3(cos(a) * w * 0.55, 0.9, sin(a) * d * 0.55))
	pts.append(c + Vector3(0, 1.35, 0))
	_hull_body(nm, pts, Transform3D.IDENTITY, m_leafpile, g, "leaf")
	for i in 40:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf())
		var q := Vector3(cos(a) * w * r * 1.25, 0, sin(a) * d * r * 1.25)
		var y := 0.0
		if r < 0.78:
			y = lerpf(1.32, 0.0, r / 0.8)
		var s := rng.randf_range(1.0, 1.9)
		_leaf_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.35, 0.35)) * Basis.from_scale(Vector3(s, 1.0, s)), c + q + Vector3(0, y + 0.05, 0)))
		_leaf_col.append(FALL[rng.randi() % FALL.size()])


# ================================================================ the mega ramp
func _mega(g0: Node) -> void:
	var g := _group("MegaRamp", g0)
	var top := 22.0
	# The tower on the terrace's north end, its ramp up from the parking.
	_bx("MegaTower", X0, -100.0, 0.0, top, Z0, TZ0, m_conc, g)
	_bx("TowerParapetN", X0, -100.0, top, top + 1.2, Z0, Z0 + 0.6, m_conc_dark, g)
	_bx("TowerParapetW", X0, X0 + 0.6, top, top + 1.2, Z0, TZ0, m_conc_dark, g)
	_profile_ramp("TowerRamp", Vector3(-115, 0, 20), Vector3(0, 0, -1), [Vector2(0, TY + 0.01), Vector2(98.0, top)], 10.0, m_wood, g, "wood", false, false, true, TY)
	_profile_ramp("TowerRampParapet", Vector3(-119.7, 0, 20), Vector3(0, 0, -1), [Vector2(0, TY + 1.2), Vector2(98.0, top + 1.2)], 0.6, m_conc_dark, g, "concrete", true, false, false)
	for k in 13:
		var z := 20.0 - k * 7.6
		var y := TY + (top - TY) * (20.0 - z) / 98.0
		_put("Steel", _bxf(Vector3(-110.1, (TY + y) * 0.5, z), Vector3(0.2, y - TY, 0.3)))
	_graffiti_wall(Vector3(-109.95, 10.0, 0.0), Vector3(-109.95, 15.0, -70.0), Vector3(1, 0, 0), 2.4, 4.0)
	_graffiti_wall(Vector3(-109.5, 11.0, TZ0 + 0.05), Vector3(-100.5, 11.0, TZ0 + 0.05), Vector3(0, 0, 1), 3.0, 1.0)
	_graffiti_wall(Vector3(-86.0, 2.2, TZ0 + 0.05), Vector3(-64.0, 1.2, TZ0 + 0.05), Vector3(0, 0, 1), 1.8, 2.0)
	_label("CHESHIRE", Vector3(-105.0, 17.5, TZ0 + 0.08), Vector3(0, 0, 1), 300, Color(1.0, 0.62, 0.15), g)
	# The roll-in: 22 m down a 38 degree face onto the flat (wood).
	_profile_ramp("MegaRollIn", Vector3(-100, 0, MZ), Vector3(1, 0, 0), _rollin_prof(top, 38.0, 8.0, 22.0), MW, m_wood, g, "wood", false, true)
	_chevrons(Vector3(-104, top, MZ), Vector3(1, 0, 0), 3)
	# The kicker, the 24 m gap, the landing deck (under the bridge).
	_kicker("MegaKicker", Vector3(-50, 0, MZ), -PI * 0.5, 10.0, MW, 5.0, m_wood, g, 0.0, "wood")
	_profile_ramp("MegaLanding", Vector3(-16, 0, MZ), Vector3(1, 0, 0), [Vector2(0, 5.0), Vector2(3.5, 5.0), Vector2(5.0, 4.82), Vector2(7.0, 4.3), Vector2(24.0, 0.01)], MW, m_wood, g, "wood", true, true)
	for x: float in [-40.0, -16.0]:
		_put("Yellow", _bxf(Vector3(x, 5.02, MZ), Vector3(0.6, 0.05, MW)))
	# Paint: stripes down the roll-in, the gap's distance marks.
	for s: float in [-1.0, 1.0]:
		_put("Red", _bxf(Vector3(-30, 0.02, MZ + s * 9.0), Vector3(22.0, 0.02, 0.5)))
	for k in 5:
		_put("White", _bxf(Vector3(-38.0 + k * 5.0, 0.02, MZ), Vector3(0.3, 0.02, 6.0)))
	# The giant quarter pipe at the end, its back against the quarry cliff.
	var qp := _quarter_pipe("MegaQP", Vector3(42, 0, MZ), -PI * 0.5, 14.0, MW, m_wood, g, 80.0, 4.2, "wood")
	_lock_path("MegaQPLip", "mega_qp", "MEGA QUARTER PIPE", "lip", [(qp[1] as Vector3) + Vector3.UP * 0.12, (qp[2] as Vector3) + Vector3.UP * 0.12], g)
	# Vert air out of it (a single-point lip 1.5 m over its coping: its band,
	# x 53.3..56.8 at y 10.1..16.1, clears the vert ramp's decks and the
	# recovery deck by riding over them: their cars ride at 10).
	_vert_point("MegaVert", "mega_qp", "MEGA QUARTER PIPE", Vector3((qp[1] as Vector3).x, 11.57 + 1.5, MZ), Vector3(1, 0, 0), g)
	_recovery("RecoverMega", Vector3(22, 0, MZ), -PI * 0.5, g)
	_leaf_pile("LeafPileMega", Vector3(-28, 0, -70), Vector2(12, 7), g)


# ================================================================ the bridge
func _bridge(g0: Node) -> void:
	var g := _group("Bridge", g0)
	var zlen := 1400.0
	for d: Vector2 in DECKS:
		var x0 := d.x
		var x1 := d.y
		var cx := (x0 + x1) * 0.5
		for cb: Array in [[Vector3(x1 - x0, 1.4, zlen), BY + 0.7], [Vector3(x1 - x0 - 6.0, BY - GB, zlen), (GB + BY) * 0.5]]:
			var col := _solid_box("DeckBody", cb[0], Transform3D(Basis.IDENTITY, Vector3(cx, float(cb[1]), 0)), m_bridge, g, "concrete")
			(col.get_node("Mesh") as MeshInstance3D).visible = false
		_own(_mi("DeckSlab", _box(Vector3(x1 - x0, 1.4, zlen)), m_bridge, Transform3D(Basis.IDENTITY, Vector3(cx, BY + 0.7, 0))), g)
		_own(_mi("BoxGirder", _box(Vector3(x1 - x0 - 6.0, BY - GB, zlen)), m_bridge, Transform3D(Basis.IDENTITY, Vector3(cx, (GB + BY) * 0.5, 0))), g)
		# The girder's sloped webs out to the slab's edges.
		for s: float in [-1.0, 1.0]:
			var web := PackedVector3Array([Vector3(0, 0, -zlen * 0.5), Vector3(0, 0, zlen * 0.5), Vector3(0, BY - GB, -zlen * 0.5), Vector3(0, BY - GB, zlen * 0.5),
				Vector3(s * 3.0, BY - GB, -zlen * 0.5), Vector3(s * 3.0, BY - GB, zlen * 0.5)])
			_own(_mi("GirderWeb", _hull_mesh(web), m_bridge, Transform3D(Basis.IDENTITY, Vector3(cx + s * ((x1 - x0) * 0.5 - 3.0), GB, 0))), g)
			# Jersey barriers along its edges, lamp posts.
			_own(_mi("Barrier", _box(Vector3(0.6, 1.1, zlen)), m_conc, Transform3D(Basis.IDENTITY, Vector3(cx + s * ((x1 - x0) * 0.5 - 0.3), BY + 1.95, 0))), g)
		var z := -560.0
		while z < 560.0:
			_put("Post", Transform3D(Basis.from_scale(Vector3(0.15, 9.0, 0.15)), Vector3(x1 - 0.5, BY + 1.4 + 4.5, z)))
			_put("Dark", _bxf(Vector3(x1 - 1.6, BY + 1.4 + 9.0, z), Vector3(2.4, 0.3, 0.6)))
			z += 40.0
		# Some traffic up there (looks only): trucks and cars.
		for i in 7:
			var tz := rng.randf_range(-400, 400)
			var lane := cx + rng.randf_range(-6.0, 6.0)
			var truck := rng.randf() < 0.5
			var sz := Vector3(5.0, 7.0, 28.0) if truck else Vector3(4.6, 3.6, 10.0)
			_put("Concrete" if truck else "Red", _bxf(Vector3(lane, BY + 1.4 + sz.y * 0.5 + 0.6, tz), sz))
		# The shadow side's stains.
		for s: float in [-1.0, 1.0]:
			_put("Dark", _bxf(Vector3(cx + s * ((x1 - x0) * 0.5 + 0.02), BY - 0.4, 0), Vector3(0.02, 1.6, zlen)))
	# Pier caps and columns: in the park (solid) and beyond (looks only).
	var rows: Array = []
	for pz: float in PIER_Z:
		rows.append([pz, 0.0, true])
	for pz: float in [140.0, 230.0, 320.0, 410.0]:
		rows.append([pz, 0.0, false])
	for row: Array in rows:
		var pz: float = row[0]
		var base: float = row[1]
		var solid: bool = row[2]
		for d: Vector2 in DECKS:
			if solid:
				_bx("PierCap", d.x + 1.0, d.y - 1.0, CAP_Y, GB, pz - 1.8, pz + 1.8, m_bridge, g)
			else:
				_put("Bridge", _bxf(Vector3((d.x + d.y) * 0.5, (CAP_Y + GB) * 0.5, pz), Vector3(d.y - d.x - 2.0, GB - CAP_Y, 3.6)))
		for px: float in PIER_X:
			if solid:
				_solid_cyl("Column", PIER_R, CAP_Y, Vector3(px, CAP_Y * 0.5, pz), m_bridge, g)
				# A steel band round each one (the flared ones' are rails).
				if not Vector2(px, pz) in FLARED:
					_own(_mi("Band", _cyl(PIER_R + 0.07, 0.5, -1.0, 24), m_steel, Transform3D(Basis.IDENTITY, Vector3(px, 5.0, pz))), g)
				_put("Dark", _bxf(Vector3(px, 0.4, pz), Vector3(PIER_R * 2.1, 0.8, PIER_R * 2.1)))
			else:
				_own(_mi("FarColumn", _cyl(PIER_R, CAP_Y - base, -1.0, 16), m_bridge, Transform3D(Basis.IDENTITY, Vector3(px, (CAP_Y + base) * 0.5, pz))), g)
	# Cool light bounced under the decks (the shadows stay readable).
	for z: float in [-58.0, -22.0, 18.0, 56.0]:
		for x: float in [-11.0, 25.0]:
			_light("UnderBridge", Vector3(x, 14.0, z), Color(0.78, 0.86, 1.0), 0.9, 34.0, g)
	for z: float in [-60.0, -30.0, 0.0, 30.0, 60.0, 90.0]:
		for x: float in [-11.0, 25.0]:
			_put("CoolLamp", _bxf(Vector3(x, GB - 0.05, z), Vector3(2.4, 0.08, 0.8)))
	_audio_zone("UnderBridge", Vector3(7, 10, 0), Vector3(64, 20, 200), ["echo"], g)
	_sfx_loop("TrafficN", "res://assets/sfx/highway_loop.wav", Vector3(7, 26, -40), -16.0, 45.0, g)
	_sfx_loop("TrafficS", "res://assets/sfx/highway_loop.wav", Vector3(7, 26, 50), -16.0, 45.0, g)


# ================================================================ the pillar plaza
func _plaza(g0: Node) -> void:
	var g := _group("PillarPlaza", g0)
	# Flared bases (ride up them, vert air up the column) and their band
	# rails just above (C is on the first one's).
	var bi := 0
	for c: Vector2 in FLARED:
		bi += 1
		_flare("ColumnFlare%d" % bi, Vector3(c.x, 0, c.y), PIER_R, FLARE_RT, 80.0, m_conc, g)
		var ring: Array = []
		var r := PIER_R + 0.5
		for k in 31:
			var a := deg_to_rad(-60.0 + 300.0 * float(k) / 30.0) + PI * 1.5
			ring.append(Vector3(c.x + cos(a) * r, BAND_Y + 0.4, c.y + sin(a) * r))
		_stunt_rail("PillarBand%d" % bi, "band%d" % bi, "PILLAR BAND", ring, g, INF, false, m_steel, 0.13)
		for k in 6:
			var a := TAU * float(k) / 6.0 + 0.3
			var d := Vector3(cos(a), 0, sin(a))
			_rod("SteelRod", Vector3(c.x, BAND_Y + 0.4, c.y) + d * PIER_R, Vector3(c.x, BAND_Y + 0.4, c.y) + d * r, 0.06)
		_put("Yellow", _bxf(Vector3(c.x, 0.015, c.y), Vector3(0.2, 0.02, 0.2)))
	# The high pillar (a pier left from an old ramp): its laptop platform
	# at 13 m, reached off the end of the I-beam.
	var hp := HP_C
	# (36 m long: off the beam at speed, with a jump, you fly about 28 m.)
	var px0 := -12.0
	var px1 := 24.0
	for hx: float in [hp.x, -4.0]:
		_solid_cyl("HighPillar", 2.4, HP_TOP - 0.6, Vector3(hx, (HP_TOP - 0.6) * 0.5, hp.z), m_bridge, g)
		_put("Bridge", _bxf(Vector3(hx, HP_TOP - 1.3, hp.z), Vector3(4.8, 1.4, 14.0)))
	_bx("PillarPlatform", px0, px1, HP_TOP - 0.6, HP_TOP, hp.z - 7.5, hp.z + 7.5, m_conc, g)
	for s: float in [-1.0, 1.0]:
		for k in 24:
			var u := px0 + 0.75 + k * 1.5
			_put("Yellow" if k % 2 == 0 else "Stripe", _bxf(Vector3(u, HP_TOP + 0.01, hp.z + s * 7.3), Vector3(1.5, 0.02, 0.4)))
		for k in 10:
			var u := -6.75 + k * 1.5
			_put("Yellow" if k % 2 == 1 else "Stripe", _bxf(Vector3((px0 + px1) * 0.5 + s * ((px1 - px0) * 0.5 - 0.2), HP_TOP + 0.01, hp.z + u), Vector3(0.4, 0.02, 1.5)))
	_put("Lamp", _bxf(Vector3(8.0, HP_TOP - 0.63, hp.z), Vector3(6.0, 0.06, 3.0)))
	_light("PlatformLamp", Vector3(4.0, HP_TOP + 2.2, hp.z + 5.0), Color(1.0, 0.85, 0.6), 1.4, 14.0, g)
	_solid_cyl("PlatformLampPost", 0.12, 2.4, Vector3(4.0, HP_TOP + 1.2, hp.z + 6.8), m_steel, g)
	_put("Lamp", _bxf(Vector3(4.0, HP_TOP + 2.45, hp.z + 6.8), Vector3(0.7, 0.2, 0.7)))
	_graffiti(Vector3(hp.x - 2.42, 6.0, hp.z), Vector3(-1, 0, 0), 3.0, 1.6)
	_graffiti(Vector3(-6.42, 6.0, hp.z), Vector3(-1, 0, 0), 3.0, 1.6)
	# The steel I-beam from over the vert ramp's deck kicker west to the
	# platform: the highest precision rail. Hung from the bridge's east
	# carriageway, and a post with a bracket at its east end.
	var bx0 := 22.0
	var bx1 := 60.0
	_bx("IBeam", bx0, bx1, BEAM_Y - 1.32, BEAM_Y, BEAM_Z - 0.35, BEAM_Z + 0.35, m_rust, g, "metal")
	for s: float in [-1.0, 1.0]:
		_put("Rust", _bxf(Vector3((bx0 + bx1) * 0.5, BEAM_Y - 0.06, BEAM_Z + s * 0.25), Vector3(bx1 - bx0, 0.12, 0.6)))
	_stunt_rail("IBeamRail", "ibeam", "BRIDGE I-BEAM", [Vector3(bx1 - 0.3, BEAM_Y + 0.08, BEAM_Z), Vector3(bx0 + 0.3, BEAM_Y + 0.08, BEAM_Z)], g, INF, false, m_rust, 0.08)
	for hx: float in [26.0, 36.0]:
		_rod("RustRod", Vector3(hx, BEAM_Y, BEAM_Z), Vector3(hx, GB, BEAM_Z), 0.12)
	_solid_cyl("BeamPost", 0.45, BEAM_Y - 1.32, Vector3(50, (BEAM_Y - 1.32) * 0.5, -34.0), m_rust, g)
	_bx("BeamBracket", 49.6, 50.4, BEAM_Y - 1.9, BEAM_Y - 1.32, -34.4, BEAM_Z, m_rust, g, "metal")
	# Graffiti on the columns, arrows to the exits.
	for px: float in PIER_X:
		for pz: float in PIER_Z:
			for k in 2:
				var a := rng.randf() * TAU
				var d := Vector3(cos(a), 0, sin(a))
				_graffiti(Vector3(px, rng.randf_range(2.2, 3.6), pz) + d * (PIER_R + 0.02), d, 2.6, 1.4)
	_arrow(Vector3(31.0 + PIER_R + 0.05, 3.0, -36.0), Vector3(1, 0, 0), Vector3(0, 0, -1), 1.4, Color(1.0, 0.85, 0.15))
	_arrow(Vector3(19.0 + PIER_R + 0.05, 3.0, -70.0), Vector3(1, 0, 0), Vector3(0, 0, 1), 1.4, Color(1.0, 0.85, 0.15))
	_arrow(Vector3(-5.0, 3.0, -10.0 + PIER_R + 0.05), Vector3(0, 0, 1), Vector3(1, 0, 0), 1.4, Color(0.3, 0.95, 1.0))
	_arrow(Vector3(-17.0, 3.0, -36.0 + PIER_R + 0.05), Vector3(0, 0, 1), Vector3(-1, 0, 0), 1.4, Color(0.3, 0.95, 1.0))
	_arrow(Vector3(31.0, 3.0, -10.0 + PIER_R + 0.05), Vector3(0, 0, 1), Vector3(1, 0, 0), 1.4, Color(1.0, 0.45, 0.6))
	# Sunlight band paint (the gap between the carriageways) and lane lines.
	_put("White", _bxf(Vector3(30, 0.02, HZC - 4.6), Vector3(48, 0.02, 0.3)))
	_put("White", _bxf(Vector3(30, 0.02, HZC + 4.6), Vector3(48, 0.02, 0.3)))
	_chevrons(Vector3(48, 0, HZC), Vector3(1, 0, 0), 3)
	_leaf_pile("LeafPilePlaza", Vector3(42, 0, -62), Vector2(10, 7), g)
	_leaves(Rect2(-22, -76, 74, 74), 0.0, 120, Callable(self, "_plaza_ok"))
	_recovery("RecoverPlaza", Vector3(6, 0, -54), -PI * 0.5, g)


func _plaza_ok(p: Vector3) -> bool:
	for px: float in PIER_X:
		for pz: float in PIER_Z:
			if Vector2(p.x, p.z).distance_to(Vector2(px, pz)) < 8.0:
				return false
	return true


# ================================================================ the vert ramp
func _vert_ramp(g0: Node) -> void:
	var g := _group("VertRamp", g0)
	var cx := (HPX0 + HPX1) * 0.5
	var ln := HPX1 - HPX0
	var top := HR * (1.0 - cos(deg_to_rad(HDEG)))
	var wq := HR * sin(deg_to_rad(HDEG))
	var deck_n := -CLIFF_E - (-HZC + 4.0) - wq        # (its back against the cliff)
	var qn := _quarter_pipe("VertN", Vector3(cx, 0, HZC - 4.0), 0.0, HR, ln, m_vert, g, HDEG, deck_n, "concrete")
	var qs := _quarter_pipe("VertS", Vector3(cx, 0, HZC + 4.0), PI, HR, ln, m_vert, g, HDEG, 16.0, "concrete")
	_lock_path("VertLipN", "vert_n", "VERT RAMP COPING", "lip", [(qn[1] as Vector3) + Vector3.UP * 0.12, (qn[2] as Vector3) + Vector3.UP * 0.12], g)
	_lock_path("VertLipS", "vert_s", "VERT RAMP COPING", "lip", [(qs[1] as Vector3) + Vector3.UP * 0.12, (qs[2] as Vector3) + Vector3.UP * 0.12], g)
	var south_back := HZC + 4.0 + wq + 16.0
	# Vert air out of both walls (straight up and back in, not onto the
	# decks): single-point lips a metre over the coping (the stunt rig reads
	# a lip's band as an endless strip along it: z -62.7..-59.2 and
	# -32.8..-29.3 at y 7.5..13.5, which crosses nothing else but the decks'
	# first metre and the recovery deck's north edge).
	_vert_point("VertAirN", "vert_n", "VERT RAMP COPING", Vector3(cx, top + 1.0, HZC - 4.0 - wq), Vector3(0, 0, -1), g)
	_vert_point("VertAirS", "vert_s", "VERT RAMP COPING", Vector3(cx, top + 1.0, HZC + 4.0 + wq), Vector3(0, 0, 1), g)
	# Steel panel seams on the transitions (looks), the flat's line.
	var x := HPX0 + 3.0
	while x < HPX1:
		for s: float in [-1.0, 1.0]:
			for k in 6:
				var a0 := deg_to_rad(HDEG) * float(k) / 6.0
				var a1 := deg_to_rad(HDEG) * float(k + 1) / 6.0
				var p0 := Vector3(x, HR * (1.0 - cos(a0)) + 0.02, HZC + s * (4.0 + HR * sin(a0)))
				var p1 := Vector3(x, HR * (1.0 - cos(a1)) + 0.02, HZC + s * (4.0 + HR * sin(a1)))
				_rod("Post", p0, p1, 0.03)
		x += 6.0
	_put("White", _bxf(Vector3(cx - 6.0, 0.02, HZC), Vector3(ln - 12.0, 0.02, 0.3)))
	# Scaffold bracing on the open west end's two sides and the south back.
	for s: float in [-1.0, 1.0]:
		var zf := HZC + s * 4.0
		for k in 5:
			var zz := zf + s * (wq * float(k) / 4.0)
			var hh := HR * (1.0 - cos(asin(clampf(absf(zz - zf) / HR, 0.0, 1.0))))
			_rod("SteelRod", Vector3(HPX0 - 0.15, 0.0, zz), Vector3(HPX0 - 0.15, maxf(hh, 0.3), zz), 0.1)
	var zb := south_back + 0.15
	x = HPX0 + 2.0
	while x < HPX1 - 1.0:
		_rod("SteelRod", Vector3(x, 0, zb), Vector3(x, top, zb), 0.12)
		_rod("SteelRod", Vector3(x, 0.2, zb), Vector3(x + 6.0, top - 0.2, zb), 0.08)
		x += 6.0
	_put("Steel", _bxf(Vector3(cx, top * 0.5, zb), Vector3(ln, 0.2, 0.2)))
	_graffiti_wall(Vector3(HPX0 + 3.0, 4.0, south_back + 0.06), Vector3(HPX1 - 3.0, 4.0, south_back + 0.06), Vector3(0, 0, 1), 3.4, 2.0)
	# The roll-in at the east end (also the way out, up onto the platform),
	# the platform, the access ramp down south to the east lane.
	_profile_ramp("RollIn", Vector3(HPX1, 0, HZC), Vector3(-1, 0, 0), _rollin_prof(top, 26.0, 6.0, 14.0), 8.0, m_vert, g, "concrete", false, true)
	_bx("RollInDeck", HPX1, X1, 0.0, top, CLIFF_E, south_back, m_conc, g)
	_rod("SteelRod", Vector3(HPX1, top + 0.06, HZC - 3.9), Vector3(HPX1, top + 0.06, HZC + 3.9), 0.2)
	_chevrons(Vector3(HPX1 + 6.0, top, HZC), Vector3(-1, 0, 0), 2)
	_profile_ramp("AccessRamp", Vector3((HPX1 + X1) * 0.5, 0, south_back), Vector3(0, 0, 1), [Vector2(0, top), Vector2(2.0, top), Vector2(40.0, 0.01)], X1 - HPX1, m_conc, g, "concrete", false, true)
	_graffiti_wall(Vector3(HPX1 - 0.05, 2.2, south_back + 6.0), Vector3(HPX1 - 0.05, 1.0, south_back + 26.0), Vector3(-1, 0, 0), 2.0, 2.0)
	for e: Array in [[Vector3(HPX1, top, CLIFF_E + 0.3), Vector3(HPX1, top, HZC - 4.2)], [Vector3(HPX1, top, HZC + 4.2), Vector3(HPX1, top, south_back - 0.3)]]:
		_lock_path("PlatformEdge", "platform_edge", "DECK EDGE", "edge", [e[0], e[1]], g)
	# The marked kicker on the south deck (K beside it), aimed west under
	# the I-beam: a hump, so you can drive over it either way.
	_kicker("BeamKicker", Vector3(70, top, BEAM_Z), PI * 0.5, 5.5, 6.0, 2.5, m_yellow, g)
	_kicker("BeamKickerBack", Vector3(57.0, top, BEAM_Z), -PI * 0.5, 7.5, 6.0, 2.5, m_vert, g)
	for k in 4:
		var fk := (float(k) + 0.5) / 4.0
		_put("Stripe", _bxf(Vector3(70.0 - 5.5 * fk, top + 2.5 * fk + 0.03, BEAM_Z), Vector3(0.5, 0.03, 6.02), Basis(Vector3.FORWARD, atan2(2.5, 5.5))))
	_chevrons(Vector3(80, top, BEAM_Z), Vector3(-1, 0, 0), 3)
	# The sloped recovery deck under the beam, down west to the plaza.
	_profile_ramp("RecoveryDeck", Vector3(HPX0, 0, -22.75), Vector3(-1, 0, 0), _rollin_prof(top, 19.0, 4.0, 16.0), 14.5, m_conc_warm, g, "concrete", false, true)
	_recovery("RecoverVert", Vector3(70, 0, HZC), PI * 0.5, g)
	_recovery("RecoverDeck", Vector3(114, top, -40), PI, g)
	for p: Vector3 in [Vector3(HPX0 + 2.0, top, -28.0), Vector3(HPX1 - 2.0, top, -16.0)]:
		_lamp(p, g, 6.0)


# ================================================================ the street course
func _stair_y(p: Vector3) -> float:
	if p.z >= 38.0:
		return 2.5
	if p.z < 31.6:
		return 0.0
	return 0.5 * (floorf((p.z - 31.6) / 1.6) + 1.0)


func _ridge_y(_p: Vector3) -> float:
	return 3.2


func _street(g0: Node) -> void:
	var g := _group("StreetCourse", g0)
	# The funbox: ramps west and east, a deck at 3.1 with an opening under it
	# (E inside) running north-south, out onto the pillar plaza.
	var fy := 3.1
	_bx("FunboxDeck", 1, 13, fy - 0.5, fy, 4, 20, m_funbox, g)
	_bx("FunboxSideW", 1, 4, 0, fy - 0.5, 4, 20, m_conc_dark, g)
	_bx("FunboxSideE", 10, 13, 0, fy - 0.5, 4, 20, m_conc_dark, g)
	_hull_body("FunboxRampW", PackedVector3Array([Vector3(-9, 0, 4), Vector3(-9, 0, 20), Vector3(1, 0, 4), Vector3(1, 0, 20), Vector3(1, fy, 4), Vector3(1, fy, 20)]), Transform3D.IDENTITY, m_funbox, g)
	_hull_body("FunboxRampE", PackedVector3Array([Vector3(23, 0, 4), Vector3(23, 0, 20), Vector3(13, 0, 4), Vector3(13, 0, 20), Vector3(13, fy, 4), Vector3(13, fy, 20)]), Transform3D.IDENTITY, m_funbox, g)
	for zz: float in [4.0, 20.0]:
		_lock_path("FunboxLedge", "funbox_ledge", "FUNBOX LEDGE", "edge", [Vector3(-8.7, 0.15, zz), Vector3(1, fy + 0.05, zz), Vector3(13, fy + 0.05, zz), Vector3(22.7, 0.15, zz)], g)
		_put("Steel", _bxf(Vector3(7, fy + 0.02, zz), Vector3(12, 0.05, 0.2)))
	_put("Lamp", _bxf(Vector3(7, fy - 0.53, 12), Vector3(4.0, 0.06, 0.5)))
	_light("FunboxLight", Vector3(7, 1.8, 12), Color(1.0, 0.82, 0.55), 1.0, 9.0, g)
	_graffiti(Vector3(4.02, 1.2, 12), Vector3(1, 0, 0), 10.0, 1.4)
	_graffiti(Vector3(9.98, 1.2, 12), Vector3(-1, 0, 0), 10.0, 1.4)
	_arrow(Vector3(4.02, 1.6, 6.0), Vector3(1, 0, 0), Vector3(0, 0, -1), 0.9, Color(1.0, 0.85, 0.15))
	# The A-frame: two ramps meeting at a ridge (its rail along the top).
	var ay := 3.2
	_hull_body("AFrame", PackedVector3Array([Vector3(30, 0, 6), Vector3(30, 0, 20), Vector3(46, 0, 6), Vector3(46, 0, 20), Vector3(38, ay, 6), Vector3(38, ay, 20)]), Transform3D.IDENTITY, m_aframe, g)
	_rail("AFrameRail", "aframe_rail", "A-FRAME RAIL", [Vector3(38, ay + 0.5, 6.4), Vector3(38, ay + 0.5, 19.6)], g, Callable(self, "_ridge_y"))
	_lock_path("AFrameRidge", "aframe_ridge", "A-FRAME RIDGE", "edge", [Vector3(38.3, ay + 0.05, 6.3), Vector3(38.3, ay + 0.05, 19.7)], g)
	# The upper plaza along the south and its five-step set down north, the
	# long handrail down the middle, hubba ledges both sides.
	var uy := 2.5
	_bx("UpperPlaza", 2, 44, 0, uy, 38, 52, m_deck, g)
	for k in range(1, 5):
		var z1 := 38.0 - 1.6 * float(k - 1)
		_bx("Step%d" % k, 14, 30, 0, uy - 0.5 * k, z1 - 1.6, z1, m_conc_dark, g)
		_put("Steel", _bxf(Vector3(22, uy - 0.5 * k + 0.02, z1 - 1.55), Vector3(16, 0.05, 0.12)))
	_put("Steel", _bxf(Vector3(22, uy + 0.02, 37.95), Vector3(16, 0.05, 0.12)))
	_rail("StairRail", "stair_rail", "STAIR HANDRAIL", [Vector3(22, uy + 1.0, 42.0), Vector3(22, uy + 1.0, 38.0), Vector3(22, 1.0, 31.6), Vector3(22, 1.0, 26.5)], g, Callable(self, "_stair_y"))
	for side: Array in [[12.6, 14.0, 13.3], [30.0, 31.4, 30.7]]:
		var xa: float = side[0]
		var xb: float = side[1]
		var xe: float = side[2]
		_hull_body("Hubba", PackedVector3Array([Vector3(xa, 0, 31.6), Vector3(xb, 0, 31.6), Vector3(xa, 0, 38), Vector3(xb, 0, 38),
			Vector3(xa, 0.5, 31.6), Vector3(xb, 0.5, 31.6), Vector3(xa, 3.0, 38), Vector3(xb, 3.0, 38)]), Transform3D.IDENTITY, m_conc, g)
		_lock_path("HubbaLedge", "hubba", "HUBBA LEDGE", "edge", [Vector3(xe, 0.55, 31.6), Vector3(xe, 3.05, 38)], g)
		_rod("SteelRod", Vector3(xe, 0.52, 31.6), Vector3(xe, 3.02, 38), 0.07)
	_kicker("UpperRampW", Vector3(-10, 0, 45), -PI * 0.5, 12.0, 10.0, uy, m_conc, g)
	_kicker("UpperRampE", Vector3(56, 0, 45), PI * 0.5, 12.0, 10.0, uy, m_conc, g)
	for seg: Array in [[2.0, 12.6], [31.4, 44.0]]:
		_put("ConcDark", _bxf(Vector3((float(seg[0]) + float(seg[1])) * 0.5, uy * 0.5, 37.97), Vector3(float(seg[1]) - float(seg[0]), uy, 0.06)))
	_graffiti_wall(Vector3(2.5, 1.25, 37.9), Vector3(12.2, 1.25, 37.9), Vector3(0, 0, -1), 1.5, 1.0)
	_graffiti_wall(Vector3(31.8, 1.25, 37.9), Vector3(43.5, 1.25, 37.9), Vector3(0, 0, -1), 1.5, 1.0)
	_graffiti_wall(Vector3(2.5, 1.25, 52.05), Vector3(43.5, 1.25, 52.05), Vector3(0, 0, 1), 1.6, 2.0)
	_lock_path("UpperEdge", "upper_edge", "PLAZA LEDGE", "edge", [Vector3(2.3, uy + 0.05, 51.8), Vector3(43.7, uy + 0.05, 51.8)], g)
	_put("Steel", _bxf(Vector3(23, uy + 0.03, 51.9), Vector3(42, 0.06, 0.2)))
	_hay_pumpkins(Vector3(38, uy, 48.5), g)
	_hay_pumpkins(Vector3(7, uy, 48.5), g)
	_bench(Vector3(22, uy, 47.0), 0.0, g)
	# Ledges, curbs (low fallback locks), picnic tables, planters.
	for lz: Array in [[Vector3(37, 0, 27.7), 14.0], [Vector3(-14, 0, 30.7), 12.0]]:
		var lc: Vector3 = lz[0]
		var ll: float = lz[1]
		_bx("Ledge", lc.x - ll * 0.5, lc.x + ll * 0.5, 0, 0.6, lc.z - 0.7, lc.z + 0.7, m_conc_dark, g)
		for s: float in [-1.0, 1.0]:
			_lock_path("LowLedge", "low_ledge", "LOW LEDGE", "edge", [Vector3(lc.x - ll * 0.5 + 0.3, 0.65, lc.z + s * 0.7), Vector3(lc.x + ll * 0.5 - 0.3, 0.65, lc.z + s * 0.7)], g)
			_put("Steel", _bxf(Vector3(lc.x, 0.6, lc.z + s * 0.68), Vector3(ll, 0.06, 0.08)))
	for c: Vector3 in [Vector3(-14, 0, 40), Vector3(26, 0, 0)]:
		_bx("Planter", c.x - 2.2, c.x + 2.2, 0.0, 0.8, c.z - 2.2, c.z + 2.2, m_conc_dark, g)
		_put("Dark", _bxf(c + Vector3(0, 0.81, 0), Vector3(3.8, 0.04, 3.8)))
		_atree(c + Vector3(0, 0.8, 0), rng.randf_range(8.0, 10.0), g)
		for s: float in [-1.0, 1.0]:
			_lock_path("PlanterEdge", "planter", "PLANTER", "edge", [Vector3(c.x - 2.0, 0.85, c.z + s * 2.2), Vector3(c.x + 2.0, 0.85, c.z + s * 2.2)], g)
	for c: Vector3 in [Vector3(-14, 0, 20), Vector3(-15, 0, 52)]:
		_picnic(c, g)
	_curb("Curb", Vector3(-4, 0, 30.7), PI * 0.5, Vector3(0.6, 0.3, 10.0), m_conc, g, 0.15)
	_lock_path("CurbEdge", "curb", "CURB", "edge", [Vector3(-8.7, 0.35, 30.7), Vector3(0.7, 0.35, 30.7)], g)
	_leaf_pile("LeafPileStreet", Vector3(-16, 0, 59), Vector2(10, 6), g)
	_leaves(Rect2(-22, 0, 78, 64), 0.0, 90)
	_recovery("RecoverStreet", Vector3(8, 0, 28), PI, g)


func _picnic(p: Vector3, g: Node) -> void:
	_solid_box("PicnicTable", Vector3(4.6, 0.25, 2.2), Transform3D(Basis.IDENTITY, p + Vector3(0, 1.45, 0)), m_wood, g, "wood")
	for s: float in [-1.0, 1.0]:
		_solid_box("PicnicBench", Vector3(4.6, 0.2, 0.8), Transform3D(Basis.IDENTITY, p + Vector3(0, 0.85, s * 1.75)), m_wood, g, "wood")
		_put("Steel", _bxf(p + Vector3(s * 1.8, 0.7, 0), Vector3(0.12, 1.4, 3.6)))
	_put("Dark", _bxf(p + Vector3(0, 0.7, 0), Vector3(3.8, 0.12, 0.12)))
	_edge(Vector3(-2.3, 1.58, 1.1), Vector3(2.3, 1.58, 1.1), Transform3D(Basis.IDENTITY, p), "PICNIC TABLE", g)
	_edge(Vector3(-2.3, 1.58, -1.1), Vector3(2.3, 1.58, -1.1), Transform3D(Basis.IDENTITY, p), "PICNIC TABLE", g)


# ================================================================ the east lane
func _east_lane(g0: Node) -> void:
	var g := _group("EastLane", g0)
	# The gap decks: up onto a deck at 3, a 10 m gap, the second deck, down.
	var gy := 3.0
	_kicker("GapRampUp", Vector3(48, 0, 28), -PI * 0.5, 10.0, 12.0, gy, m_conc, g)
	_bx("GapDeckA", 58, 70, 0, gy, 22, 34, m_deck, g)
	_bx("GapDeckB", 80, 92, 0, gy, 22, 34, m_deck, g)
	_kicker("GapRampDown", Vector3(102, 0, 28), PI * 0.5, 10.0, 12.0, gy, m_conc, g)
	for xe: float in [70.0, 80.0]:
		_rod("CopingR", Vector3(xe, gy + 0.05, 22.2), Vector3(xe, gy + 0.05, 33.8), 0.18)
		_lock_path("GapEdge", "gap_edge", "GAP DECK EDGE", "edge", [Vector3(xe, gy + 0.08, 22.3), Vector3(xe, gy + 0.08, 33.7)], g)
	for d: Array in [[58.0, 70.0], [80.0, 92.0]]:
		for s: float in [-1.0, 1.0]:
			_lock_path("GapSide", "gap_side", "DECK EDGE", "edge", [Vector3(float(d[0]) + 0.3, gy + 0.05, 28.0 + s * 6.0), Vector3(float(d[1]) - 0.3, gy + 0.05, 28.0 + s * 6.0)], g)
		_graffiti_wall(Vector3(float(d[0]) + 0.5, 1.5, 21.95), Vector3(float(d[1]) - 0.5, 1.5, 21.95), Vector3(0, 0, -1), 1.8, 1.0)
		_graffiti_wall(Vector3(float(d[0]) + 0.5, 1.5, 34.05), Vector3(float(d[1]) - 0.5, 1.5, 34.05), Vector3(0, 0, 1), 1.8, 1.0)
	for k in 5:
		_put("White", _bxf(Vector3(71.0 + k * 2.0, 0.02, 28.0), Vector3(0.25, 0.02, 10.0)))
	_chevrons(Vector3(45, 0, 28), Vector3(1, 0, 0), 2)
	# Leaf piles to land in, a fall display along the fence, lamps.
	_leaf_pile("LeafPileEast", Vector3(64, 0, 48), Vector2(12, 8), g)
	_leaf_pile("LeafPileEast2", Vector3(88, 0, 4), Vector2(10, 8), g)
	for z: float in [40.0, 52.0]:
		_hay_pumpkins(Vector3(115.5, 0, z), g)
	for p: Vector3 in [Vector3(58, 0, -6), Vector3(104, 0, 44), Vector3(58, 0, 58), Vector3(36, 0, -4)]:
		_lamp(p, g)
	for c: Vector3 in [Vector3(100, 0, 10)]:
		_bx("Planter", c.x - 2.2, c.x + 2.2, 0.0, 0.8, c.z - 2.2, c.z + 2.2, m_conc_dark, g)
		_put("Dark", _bxf(c + Vector3(0, 0.81, 0), Vector3(3.8, 0.04, 3.8)))
		_atree(c + Vector3(0, 0.8, 0), 10.0, g)
	_leaves(Rect2(54, -14, 66, 76), 0.0, 110)
	_recovery("RecoverEast", Vector3(84, 0, 46), PI * 0.5, g)


# ================================================================ the graffiti wall
func _wall(g0: Node) -> void:
	var g := _group("GraffitiWall", g0)
	_bx("MuralWall", WX0, WX1, 0.0, WH, WZ - 0.5, WZ + 0.5, m_conc, g)
	_put("Steel", _bxf(Vector3((WX0 + WX1) * 0.5, WH + 0.06, WZ), Vector3(WX1 - WX0, 0.12, 1.1)))
	for s: float in [-1.0, 1.0]:
		_put("Steel", _bxf(Vector3((WX0 + WX1) * 0.5, WH - 0.15, WZ + s * 0.53), Vector3(WX1 - WX0, 0.3, 0.06)))
	# Its continuous top rail: the signature (end to end in one lock).
	_stunt_rail("WallRail", "graffiti_wall", "GRAFFITI WALL", [Vector3(WX0 + 0.3, WH + 0.26, WZ), Vector3(WX1 - 0.3, WH + 0.26, WZ)], g, INF, true, null, 0.14)
	var x := WX0 + 2.0
	while x < WX1:
		_put("Post", Transform3D(Basis.from_scale(Vector3(0.08, 0.16, 0.08)), Vector3(x, WH + 0.16, WZ)))
		x += 3.0
	# The mural, both faces (the north face is a wallride wall too).
	_graffiti_wall(Vector3(WX0 + 1.0, 1.9, WZ - 0.55), Vector3(WX1 - 1.0, 1.9, WZ - 0.55), Vector3(0, 0, -1), 2.6, 0.6)
	_graffiti_wall(Vector3(WX0 + 1.0, 1.9, WZ + 0.55), Vector3(WX1 - 1.0, 1.9, WZ + 0.55), Vector3(0, 0, 1), 2.6, 0.6)
	# Launch kickers at both ends, aimed along the wall onto the rail.
	_kicker("WallKickW", Vector3(WX0 - 10.8, 0, WZ), -PI * 0.5, 9.0, 5.0, 3.0, m_yellow, g)
	_kicker("WallKickE", Vector3(WX1 + 10.8, 0, WZ), PI * 0.5, 9.0, 5.0, 3.0, m_yellow, g)
	_chevrons(Vector3(WX0 - 14.0, 0, WZ), Vector3(1, 0, 0), 3)
	_chevrons(Vector3(WX1 + 14.0, 0, WZ), Vector3(-1, 0, 0), 3)
	for p: Vector3 in [Vector3(WX0 - 18.0, 0, WZ + 4.0), Vector3(WX1 + 20.0, 0, WZ + 4.0)]:
		_lamp(p, g)


# ================================================================ the service road
func _road(g0: Node) -> void:
	var g := _group("ServiceRoad", g0)
	_floor("Road", Rect2(X0, 90, DX1 - X0, 16), 0.0, m_asphalt, g, "asphalt")
	# The grass verge between the road and the south fence (Oct 11 notes:
	# "a section with no ground, I fell through the floor": the 2 m strip
	# z 106..108 had no floor at all, the outside lawn's edge showing in it).
	_floor("Verge", Rect2(X0, 106, 88 - X0, 2.2), 0.0, m_lawn, g, "grass")
	_floor("TurnPad", Rect2(88, 106, DX1 - 88, 16), 0.0, m_asphalt, g, "asphalt")
	_floor("TurnPadE", Rect2(DX1, 108, X1 - DX1, 14), 0.0, m_asphalt, g, "asphalt")
	_floor("TurnPadEE", Rect2(118.6, 106, X1 - 118.6, 2), 0.0, m_asphalt, g, "asphalt")
	var x := X0 + 4.0
	while x < DX1 - 4.0:
		_put("Yellow", _bxf(Vector3(x, 0.02, 98), Vector3(3.0, 0.02, 0.3)))
		x += 7.0
	for z: float in [90.6, 105.4]:
		_put("White", _bxf(Vector3((X0 + DX1) * 0.5, 0.02, z), Vector3(DX1 - X0, 0.02, 0.25)))
	for sx: float in [-40.0, 10.0, 60.0]:
		_curb("SpeedBump", Vector3(sx, 0, 98), PI * 0.5, Vector3(16.0, 0.35, 2.6), m_yellow, g, 0.9)
		for k in 6:
			_put("Stripe", _bxf(Vector3(sx, 0.36, 91.5 + k * 2.6), Vector3(1.0, 0.02, 0.8)))
	for p: Vector3 in [Vector3(-80, 0, 89.2), Vector3(-30, 0, 89.2), Vector3(20, 0, 89.2), Vector3(70, 0, 89.2), Vector3(104, 0, 121)]:
		_lamp(p, g)
	_recovery("RecoverRoadW", Vector3(-108, 0, 98), 0.0, g)
	_recovery("RecoverTurnPad", Vector3(100, 0, 114), PI * 0.5, g)
	_leaves(Rect2(X0, 90, 232, 16), 0.0, 60)


# ================================================================ boundary
func _boundary(g0: Node) -> void:
	var g := _group("Terrain", g0)
	var chain := _shader("res://shaders/net.gdshader", {"color": Color(0.5, 0.52, 0.54), "cell": 0.7, "cord": 0.09})
	var runs := [[Vector3(X0, 0, 44.0), Vector3(X0, 0, Z1), 16.0], [Vector3(X0, 0, Z1), Vector3(88, 0, Z1), 9.0],
		[Vector3(88, 0, Z1), Vector3(88, 0, 122), 9.0], [Vector3(88, 0, 122), Vector3(X1, 0, 122), 9.0],
		[Vector3(X1, 0, 122), Vector3(X1, 0, CLIFF_E), 9.0], [Vector3(X0, TY, TZ0), Vector3(X0, TY, 44.0), 5.0]]
	var i := 0
	for r: Array in runs:
		var a: Vector3 = r[0]
		var b: Vector3 = r[1]
		var hgt: float = r[2]
		var d := b - a
		var ln := d.length()
		var bs := Basis.looking_at(d.normalized(), Vector3.UP)
		var out := Vector3.UP.cross(d.normalized()) * -0.08
		_solid_box("Fence%d" % i, Vector3(0.12, hgt, ln), Transform3D(bs, (a + b) * 0.5 + out + Vector3(0, hgt * 0.5, 0)), chain, g)
		var k := 0.0
		while k <= ln:
			var p := a + d.normalized() * k + out
			_put("Post", Transform3D(Basis.from_scale(Vector3(0.14, hgt, 0.14)), p + Vector3(0, hgt * 0.5, 0)))
			k += 5.0
		_put("Steel", _bxf((a + b) * 0.5 + out + Vector3(0, hgt, 0), Vector3(0.12, 0.12, ln), bs))
		i += 1
	# The quarry: a traprock face in three tiers (benches at 10 and 19), the
	# plateau at 28; the highway runs out through a cut at 19.
	var b1 := 10.0
	var b2 := 19.0
	var cut0 := -30.0
	var cut1 := 44.0
	_bx("CliffLow", X0 - 60.0, CLIFF_X, -1.0, b1, Z0 - 300.0, Z0, m_rock, g)
	_bx("CliffLowE", CLIFF_X, X1 + 60.0, -1.0, b1, Z0 - 300.0, CLIFF_E, m_rock, g)
	_bx("CliffMid", X0 - 60.0, CLIFF_X + 6.0, b1, b2, Z0 - 300.0, Z0 - 6.0, m_rock, g)
	_bx("CliffMidE", CLIFF_X + 6.0, X1 + 60.0, b1, b2, Z0 - 300.0, CLIFF_E - 6.0, m_rock, g)
	_bx("CliffTopW", X0 - 60.0, cut0, b2, CLIFF_H, Z0 - 300.0, Z0 - 12.0, m_rock, g)
	_bx("CliffTopC", cut1, CLIFF_X + 12.0, b2, CLIFF_H, Z0 - 300.0, Z0 - 12.0, m_rock, g)
	_bx("CliffTopE", CLIFF_X + 12.0, X1 + 60.0, b2, CLIFF_H, Z0 - 300.0, CLIFF_E - 12.0, m_rock, g)
	# Strata: darker bands along each tier's face.
	for t: Array in [[X0 - 60.0, CLIFF_X, Z0, 0.0], [X0 - 60.0, CLIFF_X + 6.0, Z0 - 6.0, b1], [X0 - 60.0, cut0, Z0 - 12.0, b2], [cut1, CLIFF_X + 12.0, Z0 - 12.0, b2]]:
		for k in 3:
			var y: float = float(t[3]) + 1.5 + k * 2.8 + rng.randf_range(-0.4, 0.4)
			_put("Dark", _bxf(Vector3((float(t[0]) + float(t[1])) * 0.5, y, float(t[2]) + 0.03), Vector3(float(t[1]) - float(t[0]), rng.randf_range(0.2, 0.5), 0.05)))
	# The highway cut is closed beyond the park (road works): barricades.
	for zc: float in [Z0 - 16.0, 126.0]:
		for d: Vector2 in DECKS:
			var bar := _solid_box("RoadClosed", Vector3(d.y - d.x, 2.0, 1.0), Transform3D(Basis.IDENTITY, Vector3((d.x + d.y) * 0.5, BY + 2.4, zc)), m_conc_dark, g)
			(bar.get_node("Mesh") as MeshInstance3D).visible = false
			var x := d.x + 1.0
			while x < d.y - 1.0:
				_put("Orange", _bxf(Vector3(x + 0.6, BY + 2.6, zc), Vector3(1.2, 1.6, 0.4)))
				_put("White", _bxf(Vector3(x + 1.8, BY + 2.6, zc), Vector3(1.2, 1.6, 0.4)))
				x += 2.4
			var w2 := _solid_box("RoadClosedHigh", Vector3(d.y - d.x, 40.0, 1.0), Transform3D(Basis.IDENTITY, Vector3((d.x + d.y) * 0.5, BY + 23.4, zc)), m_conc_dark, g)
			(w2.get_node("Mesh") as MeshInstance3D).visible = false
	# Behind the plateau's edge: a line of boulders and trees (and a wall
	# you can't fly over).
	var zt := Z0 - 18.0
	var zte := CLIFF_E - 18.0
	for e: Array in [[Vector3(X0 - 60.0, 0, zt), Vector3(CLIFF_X + 18.0, 0, zt)], [Vector3(CLIFF_X + 18.0, 0, zt), Vector3(CLIFF_X + 18.0, 0, zte)], [Vector3(CLIFF_X + 18.0, 0, zte), Vector3(X1 + 60.0, 0, zte)]]:
		var a: Vector3 = e[0]
		var b: Vector3 = e[1]
		var c := (a + b) * 0.5
		var wall := _solid_box("PlateauWall", Vector3(maxf(absf(b.x - a.x), 1.0), 60.0, maxf(absf(b.z - a.z), 1.0)), Transform3D(Basis.IDENTITY, Vector3(c.x, b2 + 30.0, c.z)), m_rock, g)
		(wall.get_node("Mesh") as MeshInstance3D).visible = false
		var n := int(a.distance_to(b) / 7.0)
		for k in n:
			var p := a.lerp(b, (float(k) + rng.randf()) / float(n))
			var py := b2 if (p.x > cut0 and p.x < cut1 and p.z < Z0 - 11.0) else CLIFF_H
			var s := rng.randf_range(2.0, 4.5)
			_put("Rock", Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(s * 1.3, s * 0.8, s)), Vector3(p.x, py + s * 0.3, p.z)))
			if rng.randf() < 0.75 and absf(p.x - 7.0) > 36.0:
				_atree(Vector3(p.x + rng.randf_range(-3, 3), py, p.z - rng.randf_range(2, 8)), rng.randf_range(10.0, 16.0))
	# The face: drill lines, broken rock on the benches.
	for k in 90:
		var x := rng.randf_range(X0 - 10.0, CLIFF_X - 1.0)
		var hh := rng.randf_range(3.0, 9.0)
		_put("Dark", _bxf(Vector3(x, hh * 0.5 + rng.randf_range(0, 0.6), Z0 + 0.02), Vector3(0.12, hh, 0.04)))
		if k % 2 == 0:
			var x2 := rng.randf_range(X0 - 10.0, CLIFF_X)
			_put("Dark", _bxf(Vector3(x2, b1 + hh * 0.5, Z0 - 6.0 + 0.02), Vector3(0.12, hh, 0.04)))
	for k in 30:
		var z := rng.randf_range(Z0 + 1.0, CLIFF_E - 1.0)
		var hh := rng.randf_range(3.0, 9.0)
		_put("Dark", _bxf(Vector3(CLIFF_X + 0.02, hh * 0.5, z), Vector3(0.04, hh, 0.12)))
	for k in 26:
		var x := rng.randf_range(CLIFF_X + 1.0, X1 + 10.0)
		var hh := rng.randf_range(3.0, 9.0)
		_put("Dark", _bxf(Vector3(x, hh * 0.5, CLIFF_E + 0.02), Vector3(0.12, hh, 0.04)))
	for k in 90:
		var tier := k % 3
		var p := Vector3.ZERO
		if tier == 0:
			p = Vector3(rng.randf_range(CLIFF_X + 1.0, X1 + 20.0), b1, rng.randf_range(CLIFF_E - 5.5, CLIFF_E - 1.0))
		elif tier == 1:
			p = Vector3(rng.randf_range(X0 - 20.0, CLIFF_X + 5.0), b1, rng.randf_range(Z0 - 5.5, Z0 - 1.5))
		else:
			p = Vector3(rng.randf_range(X0 - 20.0, CLIFF_X + 11.0), b2, rng.randf_range(Z0 - 11.5, Z0 - 7.5))
			if p.x > cut0 - 1.0 and p.x < cut1 + 1.0:
				continue
		var s := rng.randf_range(0.8, 2.4)
		_put("Rock", Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(s * 1.4, s * 0.7, s)), p + Vector3(0, s * 0.25, 0)))
	_floor("PlateauW", Rect2(X0 - 300.0, Z0 - 400.0, cut0 - X0 + 300.0, 388.0), CLIFF_H + 0.02, m_lawn, g, "grass", 0.1)
	_floor("PlateauE", Rect2(cut1, Z0 - 400.0, 400.0, 388.0), CLIFF_H + 0.02, m_lawn, g, "grass", 0.1)
	_floor("HighwayCut", Rect2(cut0, Z0 - 400.0, cut1 - cut0, 388.0), b2 + 0.02, m_lawn, g, "grass", 0.1)


# ================================================================ outside
func _outside(g0: Node) -> void:
	var g := _group("Outside", g0)
	# Autumn trees round the park, thick beyond the fences.
	for i in 300:
		var p := Vector3(rng.randf_range(-320, 320), 0, rng.randf_range(-90, 380))
		if p.x > X0 - 6.0 and p.x < X1 + 6.0 and p.z < 126.0:
			continue
		if absf(p.x - 7.0) < 40.0 and p.z > 120.0 and rng.randf() < 0.7:
			continue
		_atree(p, rng.randf_range(11.0, 20.0))
	for i in 140:
		var p := Vector3(rng.randf_range(-320, 320), CLIFF_H, rng.randf_range(-420, -122))
		if p.x > -34.0 and p.x < 48.0:
			continue
		_atree(p, rng.randf_range(12.0, 20.0))
	_leaves(Rect2(X0 - 60, 110, 300, 60), 0.0, 260)
	_leaves(Rect2(X1, -70, 60, 190), 0.0, 120)
	_leaves(Rect2(X0 - 60, -90, 60, 200), 0.0, 120)
	# The Sleeping Giant: a long wooded ridge on the southern horizon, its
	# head to the west.
	var gc := Vector3(120, -20, 980)
	var parts := [[Vector3(-520, 0, 0), Vector3(150, 150, 120)], [Vector3(-330, 0, 20), Vector3(260, 120, 150)], [Vector3(-60, 0, 0), Vector3(300, 165, 170)],
		[Vector3(260, 0, -20), Vector3(330, 135, 160)], [Vector3(560, 0, 10), Vector3(260, 105, 140)], [Vector3(-600, 0, -10), Vector3(80, 175, 80)]]
	for pt: Array in parts:
		_own(_mi("GiantRidge", _sphere(1.0, 24), _mat(Color(0.42, 0.3, 0.2), 0.95), Transform3D(Basis.from_scale(pt[1]), gc + (pt[0] as Vector3))), g)
	# Hills all round under the haze, warm autumn woods.
	for i in 30:
		var a := TAU * float(i) / 30.0 + rng.randf_range(-0.05, 0.05)
		var r := rng.randf_range(560, 720)
		var s := rng.randf_range(120, 220)
		var col: Color = (FALL[rng.randi() % FALL.size()] as Color).darkened(0.35)
		_own(_mi("Hill", _sphere(1.0, 20), _mat(col, 0.95), Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(s * 1.6, s * rng.randf_range(0.18, 0.3), s)), Vector3(cos(a) * r, -s * 0.05, sin(a) * r + 120.0))), g)
	# Town houses beyond the trees (white clapboard, dark roofs), a church.
	var house_cols := [Color(0.95, 0.94, 0.9), Color(0.86, 0.82, 0.72), Color(0.62, 0.7, 0.78), Color(0.78, 0.56, 0.48), Color(0.9, 0.86, 0.66)]
	for i in 26:
		var p := Vector3(rng.randf_range(-300, 300), 0, rng.randf_range(160, 330))
		if absf(p.x - 7.0) < 50.0:
			continue
		var w := rng.randf_range(16, 24)
		var d := rng.randf_range(12, 18)
		var h := rng.randf_range(9, 14)
		var yaw := rng.randf_range(-0.25, 0.25)
		_own(_mi("House", _box(Vector3(w, h, d)), _mat(house_cols[i % house_cols.size()], 0.8), Transform3D(Basis(Vector3.UP, yaw), p + Vector3(0, h * 0.5, 0))), g)
		var roof := PackedVector3Array([Vector3(-w * 0.5 - 0.6, 0, -d * 0.5 - 0.6), Vector3(w * 0.5 + 0.6, 0, -d * 0.5 - 0.6), Vector3(-w * 0.5 - 0.6, 0, d * 0.5 + 0.6), Vector3(w * 0.5 + 0.6, 0, d * 0.5 + 0.6), Vector3(-w * 0.5 - 0.6, d * 0.45, 0), Vector3(w * 0.5 + 0.6, d * 0.45, 0)])
		_own(_mi("HouseRoof", _hull_mesh(roof), _mat(Color(0.26, 0.24, 0.26), 0.8), Transform3D(Basis(Vector3.UP, yaw), p + Vector3(0, h, 0))), g)
	var ch := Vector3(-150, 0, 210)
	_own(_mi("Church", _box(Vector3(22, 14, 34)), _mat(Color(0.96, 0.95, 0.92), 0.7), Transform3D(Basis.IDENTITY, ch + Vector3(0, 7, 0))), g)
	_own(_mi("Steeple", _box(Vector3(8, 26, 8)), _mat(Color(0.96, 0.95, 0.92), 0.7), Transform3D(Basis.IDENTITY, ch + Vector3(0, 13, -20))), g)
	_own(_mi("Spire", _cyl(0.2, 20, 3.8, 8), _mat(Color(0.96, 0.95, 0.92), 0.7), Transform3D(Basis.IDENTITY, ch + Vector3(0, 36, -20))), g)


# ================================================================ collectibles
func _collectibles(g0: Node) -> void:
	var g := _group("Collectibles", g0)
	var ox := _sn_x(64.0)
	_pickup("letter", "P", Vector3(M_C.x, 0.7, M_C.y - M_H.y), g)                  # on the main bowl's coping (north)
	_pickup("letter", "O", Vector3(ox, _h_south(ox, 64.0) + 0.3, 64.0), g)           # in the snake run's drainage groove
	_pickup("letter", "C", Vector3(-5.0, BAND_Y + 0.4, -36.0 + PIER_R + 0.5), g)   # on a pillar's band rail
	_pickup("letter", "K", Vector3(66.0, HR * (1.0 - cos(deg_to_rad(HDEG))) + 0.9, -19.5), g)   # on the vert ramp's deck, by the kicker
	_pickup("letter", "E", Vector3(7, 0.9, 12), g)                                  # under the funbox
	_pickup("letter", "T", Vector3((WX0 + WX1) * 0.5, WH + 0.5, WZ), g)             # on the graffiti wall's top
	_pickup("laptop", "1", Vector3(115.5, -DDEP + 0.05, (76.8 + 81.8) * 0.5), g)    # in the culvert's alcove
	_pickup("laptop", "2", Vector3(4.0, HP_TOP + 0.05, HP_C.z), g)        # on the high pillar's platform
	# (laptop 3: in the open car window, placed with the car)


# ================================================================ career (Oct 15)
## Rauel's Basher Park career: laptops 4 and 5, the Hidden Hard Drive and
## the named GAPS (the park itself doesn't change). Competition 2: the doc's
## Bridge Skid Slide (the steel I-beam under the highway bridge, from the
## vert deck's kicker to the high pillar's platform) and Corner Bowl Launch
## Wall (the mega ramp's kicker over the 24 m gap to its landing), plus the
## park's natural gaps. Zones are world AABBs (the gap nodes sit at 0).
## Tests: tools/tests/cheshire_skatepark_career_test.gd.
func _career(g0: Node) -> void:
	var g := _group("Career", g0)
	_pickup("laptop", "4", Vector3(-106.0, 22.05, MZ), g)                  # on top of the mega ramp's tower, at the roll-in
	_pickup("laptop", "5", Vector3(86.0, 3.05, 28.0), g)                   # on the far gap deck (east lane): Mind the Gap
	_pickup("hard_drive", "HD", Vector3(40.0, BEAM_Y + 0.9, BEAM_Z), g)     # halfway along the bridge I-beam
	g.get_child(g.get_child_count() - 1).name = "HardDrive"
	var top := HR * (1.0 - cos(deg_to_rad(HDEG)))
	# The Bridge Skid Slide: off the vert deck's kicker onto the I-beam, ride
	# it west and drop onto the high pillar's platform.
	_gap("GapBridgeSkidSlide", "Bridge Skid Slide", 3000, 5.0,
		AABB(Vector3(48.0, top + 1.5, BEAM_Z - 3.0), Vector3(18.0, 9.0, 6.0)),
		AABB(Vector3(-12.0, HP_TOP - 0.4, HP_C.z - 7.5), Vector3(36.0, 2.8, 15.0)), g)
	# The Corner Bowl Launch Wall: the mega ramp's kicker (the launch wall in
	# the park's north-west corner) over the gap onto the landing.
	_gap("GapCornerBowlLaunchWall", "Corner Bowl Launch Wall", 3000, 4.0,
		AABB(Vector3(-45.0, 3.5, MZ - MW * 0.5), Vector3(9.0, 10.0, MW)),
		AABB(Vector3(-16.5, -0.5, MZ - MW * 0.5), Vector3(28.5, 9.5, MW)), g)
	# Over the spine between the bowls, either way: off the wall by the
	# spine, down anywhere in the other bowl (its landing box stops under
	# the decks' level, so the decks round it don't count).
	_gap("GapSpineTransfer", "Spine Transfer", 1500, 3.0,
		AABB(Vector3(-60.0, -3.0, SPINE_Z - 5.5), Vector3(32.0, 10.0, 5.5)),
		AABB(Vector3(-62.0, -4.2, SPINE_Z), Vector3(36.0, 3.8, 34.0)), g, false)
	_gap("GapSpineTransferBack", "Spine Transfer", 1500, 3.0,
		AABB(Vector3(-60.0, -3.0, SPINE_Z), Vector3(32.0, 10.0, 4.5)),
		AABB(Vector3(-64.0, -7.6, SPINE_Z - 39.0), Vector3(40.0, 7.2, 39.0)), g, false)
	# The east lane's gap decks: the 10 m gap.
	_gap("GapMindTheGap", "Mind the Gap", 1000, 3.0,
		AABB(Vector3(63.0, 2.6, 22.0), Vector3(8.0, 6.0, 12.0)),
		AABB(Vector3(79.5, 2.6, 22.0), Vector3(13.0, 4.0, 12.0)), g)
	# Off the upper plaza clear over the five-step set.
	_gap("GapFiveStair", "The Five-Stair", 750, 2.5,
		AABB(Vector3(14.5, 1.8, 35.8), Vector3(15.0, 6.0, 4.0)),
		AABB(Vector3(14.5, -0.5, 20.0), Vector3(15.0, 3.0, 11.4)), g, false)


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
