extends "res://tools/arena_kit.gd"
## Battlesville arena 8 (the finale): the Ward Heitmann House Museum, "Hong
## Kong Krunch" (Rauel's Battlesville doc, arena 8; concept-art direction
## A8). A fictional ruined colonial house museum at dusk turning to night:
## smoke-darkened white clapboard and black shutters, a burned-out roof,
## and the museum's China-trade exhibit and lantern festival spilling out
## into the walled garden (tea crates, blue-and-white porcelain, red paper
## lanterns, fireworks overhead). x east, z south (the front is south):
##   the grand foyer (x -16..16, z -24..32): the three-storey atrium hub,
##     cracked marble, the fallen chandelier, the tea-crate exhibit (crates
##     that crunch apart), a sweeping double stair up both side walls to
##     the balcony (the upper hallway and two side strips), four exits
##   the east parlors and library (x 16..49): the library (shelving, the
##     rolling ladder on its rail, the desk recess, the tall-ship model,
##     the bookcase door to the secret passage), the parlor (the piano, the
##     fireplace recess, a live wire, the east door and the bay window)
##   the dining room, kitchen and pantry (x -49..-16): the long table with
##     the fallen freezer door and a table leaf as low ramps, chairs, the
##     china cabinet; the kitchen's range, the pantry, the servants' stair
##     well down to the cellar and the west door to the yard
##   the cellar (y -8, under the kitchen): bottle racks, the boiler (it
##     hisses and glows, then bursts), two flooded pockets (weapons jam),
##     the dry shelf, the coal chute up to the west yard
##   the upper floor (y 9): the permanent hallway spine over the whole
##     house, both side strips, the burned bedrooms (tubs, beds, armoires,
##     smouldering spots), the master-bedroom perch over the foyer, weak
##     floor patches (they creak, sag and shed dust, then drop you into the
##     room below), the door to the conservatory descent
##   the conservatory (x -16..16, z -54..-24): glass house, the descent
##     ramp from the upper hallway, the dry fountain, breakable glass panels
##     to the gardens, glass that rattles loose overhead; the secret
##     passage (x 17..24) from the library comes in on its east side
##   the rear gardens (z -72..-24): the service court behind the
##     conservatory, the west garden (the giant porcelain bowl ramp, the
##     stone gazebo, the koi pond), the inner east garden (the giant
##     teacup, a cracked fountain, tea crates) behind the moon-gate wall,
##     the outer east garden (the firework launch rack shelling the lawn)
##   the carriage house (x 64..86, z -20..22): the drive-through bay, the
##     arched entry and its ramp up to the hay loft (special charge, the
##     antique carriage), the rear service ramp from the garden up to the
##     roof deck (a hole down into the loft)
##   the driveway and boundary: the circular drive round the broken
##     statue, the rusted gate, the porch, the giant porcelain vase and the
##     dragon-boat model on the lawns, the west yard; iron fencing all
##     round, two broken stretches over the ravine (lethal, marked)
## Primary loop: driveway -> foyer -> kitchen -> west yard / cellar ->
## gardens -> carriage house -> driveway; the library, the secret passage
## and the conservatory make a second loop through the foyer. Spawns: the
## driveway gate bay, the garden service court, the east parlor's fireplace
## recess, the west pantry. The doc's 90 x 75 m at about 1.9x: 172 x 144.
## Run: godot --headless --path . --script res://tools/build_battle_heitmann.gd

const CP := preload("res://tools/concept_parts.gd")

const X0 := -86.0
const X1 := 86.0
const Z0 := -72.0
const Z1 := 72.0
const HX := 49.0           # the house: x -49..49 (inside faces)
const HN := -24.0          # z -24 (north) ..
const HS := 32.0           # .. 32 (south, the front)
const FX := 16.0           # the foyer: x -16..16
const WZ := 8.0            # the wings split here (kitchen / dining, library / parlor)
const UP := 9.0            # the upper floor
const UT := 0.8            # its slab
const TOP2 := 17.0         # the upper walls' top
const ATR := 25.0          # the atrium's top
const BASE := -8.0         # the cellar floor
const RF := 23.0           # the foyer stairs: foot at z 23 ..
const RT := 1.0            # .. top at z 1
const SX := 9.0            # the stairs and side strips: |x| 9..16
const WELL := Rect2(-46, -24, 20, 8)       # the servants' stair (x -46..-26)
const CHUTE := Rect2(-73, -23, 24, 10)     # the coal chute (x -73..-49)
const PANTRY := Rect2(-26, 0, 10, 8)
const CONS := Rect2(-16, -54, 32, 29)      # the conservatory (z -54..-25)
const DESC := -47.0                        # its descent ramp's foot (z)
const PASS := Rect2(17, -54, 7, 30)        # the secret passage
const PASS_DOOR := Vector2(-47, -40)       # its way into the conservatory (z)
const CH := Rect2(64, -20, 22, 42)         # the carriage house
const LOFT := 7.0
const CHR := 12.0
const MOON_X := 48.6
const MOON_Z := -54.0
const MOON_R := 6.0
const MOON_C := 3.5
const BOWL := Vector3(-34, 0, -44)
const BOWL_R := 9.8
const BOWL_H := 3.2
const GAZ := Vector3(-66, 0, -50)
const KOI := Vector3(-46, 0, -64)
const ISLAND := Vector3(0, 0, 53)
const GAP_W := Vector2(12, 22)             # the broken west fence (z)
const GAP_N := Vector2(-66, -56)           # the broken north fence (x)
const WEAK := [Vector3(-38, UP, 2), Vector3(-28, UP, 22), Vector3(34, UP, -2), Vector3(40, UP, 24)]
const WEAK_S := 7.0
const LANTERN_COLS := [Color(1.0, 0.16, 0.08), Color(1.0, 0.2, 0.1), Color(1.0, 0.55, 0.12), Color(1.0, 0.14, 0.1), Color(1.0, 0.78, 0.25)]

var parts := CP.new()
var terrain: Node3D
var _glow_cache := {}
var _lant_i := 0
var _paint_i := 0

var clap: Material
var clap_soot: Material
var trim: StandardMaterial3D
var trim_dark: StandardMaterial3D
var shutter: StandardMaterial3D
var paper_sage: Material
var paper_red: Material
var paper_blue: Material
var paper_cream: Material
var wainscot: StandardMaterial3D
var marble: Material
var boards: StandardMaterial3D
var charred: StandardMaterial3D
var tiles: Material
var subway: Material
var brick: Material
var cellar_m: Material
var stone: Material
var paving: Material
var gravel: StandardMaterial3D
var lawn: ShaderMaterial
var dirt: ShaderMaterial
var iron: StandardMaterial3D
var rust: StandardMaterial3D
var gold: StandardMaterial3D
var lacquer: StandardMaterial3D
var porcelain: StandardMaterial3D
var cobalt: StandardMaterial3D
var wood: StandardMaterial3D
var glass: StandardMaterial3D
var water_m: StandardMaterial3D
var barn: Material
var hay: StandardMaterial3D
var slate: StandardMaterial3D
var plaster: StandardMaterial3D
var black: StandardMaterial3D
var white: StandardMaterial3D
var red: StandardMaterial3D
var carpet: StandardMaterial3D
var enamel: StandardMaterial3D
var copper: StandardMaterial3D
var soot: StandardMaterial3D
var leaf_dead: StandardMaterial3D
var hedge: StandardMaterial3D
var rock: Material


func _configure() -> void:
	OUT = "res://scenes/battle/heitmann.tscn"
	TRACK_ID = "battle_heitmann"
	TRACK_NAME = "Ward Heitmann House Museum"
	ARENA = true
	USE_TERRAIN = false
	# Dusk turning to night: the last of the sunset low in the south-west.
	SUN = {"color": Color(1.0, 0.6, 0.42), "energy": 0.7, "rot": Vector3(-14, 305, 0)}
	SKY = {"top": Color(0.14, 0.12, 0.3), "horizon": Color(0.5, 0.34, 0.42), "ground": Color(0.07, 0.06, 0.08)}
	LOOK = {"sky": "belfast_sunset_puresky", "sky_energy": 0.42, "sun_energy": 0.8, "ambient": 0.4, "warmth": 0.45,
		"haze": 0.0008, "saturation": 1.15, "ao": 2.0, "min_sun": 14.0, "sun_el": 14.0}


func _features() -> void:
	_dusk()
	var g := _group("Heitmann")
	terrain = _group("Terrain", g)
	_materials()
	_grounds(g)
	_house_shell(g)
	_foyer(g)
	_kitchen(g)
	_dining(g)
	_cellar(g)
	_chute(g)
	_library(g)
	_parlor(g)
	_upstairs(g)
	_roof(g)
	_conservatory(g)
	_passage(g)
	_service_court(g)
	_west_garden(g)
	_east_garden(g)
	_fireworks(g)
	_carriage(g)
	_driveway(g)
	_west_yard(g)
	_boundary(g)
	_outside(g)
	_lights(g)
	_spawns(g)
	_pickups(g)
	_navs(g)
	parts.flush(_group("Parts", g), _root)
	_manager("BattleManager", "res://scripts/battle/battle_manager.gd", {
		"arena_id": "heitmann", "arena_name": "Ward Heitmann House Museum", "arena_title": "Hong Kong Krunch",
		"music_track": "casino", "kill_height": -14.0})


## Dusk: a violet fill in the shadows, a dusky rose haze, a little more glow
## for the lanterns.
func _dusk() -> void:
	var we := _root.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we:
		var env := we.environment
		env.ambient_light_color = Color(0.6, 0.52, 0.85)
		env.ambient_light_sky_contribution = 0.6
		env.fog_light_color = Color(0.34, 0.24, 0.36)
		env.fog_aerial_perspective = 0.5
		env.glow_intensity = 0.85
		env.glow_bloom = 0.08


func _materials() -> void:
	clap = CP.blocks(Color(0.88, 0.87, 0.82), Color(0.8, 0.79, 0.74), Color(0.5, 0.5, 0.48), Vector2(80, 0.45), 0.04)
	clap_soot = CP.blocks(Color(0.46, 0.44, 0.42), Color(0.32, 0.3, 0.29), Color(0.16, 0.15, 0.15), Vector2(80, 0.45), 0.04)
	trim = _mat(Color(0.93, 0.92, 0.88), 0.6)
	trim_dark = _mat(Color(0.24, 0.15, 0.09), 0.55)
	shutter = _mat(Color(0.06, 0.07, 0.08), 0.6)
	paper_sage = CP.blocks(Color(0.38, 0.42, 0.33), Color(0.33, 0.37, 0.29), Color(0.55, 0.5, 0.34), Vector2(0.9, 60), 0.05)
	paper_red = CP.blocks(Color(0.44, 0.13, 0.12), Color(0.37, 0.1, 0.1), Color(0.6, 0.45, 0.25), Vector2(0.9, 60), 0.05)
	paper_blue = CP.blocks(Color(0.24, 0.31, 0.48), Color(0.2, 0.27, 0.42), Color(0.75, 0.75, 0.72), Vector2(0.9, 60), 0.05)
	paper_cream = CP.blocks(Color(0.74, 0.68, 0.56), Color(0.66, 0.6, 0.49), Color(0.5, 0.42, 0.3), Vector2(1.2, 60), 0.05)
	wainscot = _tex_mat(Color(0.32, 0.2, 0.12), "planks", 0.45, 0.65)
	marble = CP.blocks(Color(0.86, 0.84, 0.8), Color(0.7, 0.68, 0.65), Color(0.22, 0.21, 0.21), Vector2(3.0, 3.0), 0.05)
	boards = _tex_mat(Color(0.52, 0.36, 0.22), "planks", 0.3, 0.75)
	charred = _tex_mat(Color(0.17, 0.13, 0.1), "planks", 0.3, 0.95)
	subway = CP.blocks(Color(0.86, 0.85, 0.8), Color(0.8, 0.79, 0.74), Color(0.5, 0.5, 0.48), Vector2(0.7, 0.35), 0.035)
	tiles = CP.blocks(Color(0.84, 0.82, 0.76), Color(0.74, 0.72, 0.66), Color(0.28, 0.28, 0.28), Vector2(1.4, 1.4), 0.05)
	brick = CP.blocks(Color(0.5, 0.26, 0.19), Color(0.41, 0.2, 0.15), Color(0.52, 0.48, 0.42), Vector2(1.0, 0.42), 0.06)
	cellar_m = CP.blocks(Color(0.38, 0.36, 0.33), Color(0.31, 0.3, 0.28), Color(0.17, 0.16, 0.15), Vector2(2.2, 2.2), 0.08)
	stone = CP.blocks(Color(0.62, 0.6, 0.56), Color(0.52, 0.5, 0.47), Color(0.3, 0.29, 0.27), Vector2(1.6, 0.7), 0.06)
	paving = CP.blocks(Color(0.56, 0.53, 0.5), Color(0.48, 0.45, 0.43), Color(0.26, 0.25, 0.24), Vector2(2.4, 2.4), 0.07)
	rock = CP.blocks(Color(0.36, 0.34, 0.32), Color(0.28, 0.27, 0.26), Color(0.16, 0.15, 0.15), Vector2(4.0, 2.2), 0.2)
	gravel = _tex_mat(Color(0.72, 0.68, 0.6), "sand", 0.35, 0.95)
	lawn = ShaderMaterial.new()
	lawn.shader = load("res://shaders/lawn.gdshader")
	lawn.set_shader_parameter("grass_a", Color(0.25, 0.32, 0.15))
	lawn.set_shader_parameter("grass_b", Color(0.2, 0.26, 0.12))
	lawn.set_shader_parameter("stripe", 12.0)
	dirt = ShaderMaterial.new()
	dirt.shader = load("res://shaders/dirt_floor.gdshader")
	dirt.set_shader_parameter("base_color", Color(0.36, 0.28, 0.2))
	dirt.set_shader_parameter("dark_color", Color(0.24, 0.18, 0.13))
	iron = _mat(Color(0.07, 0.07, 0.08), 0.5, 0.6)
	rust = _mat(Color(0.45, 0.24, 0.12), 0.9, 0.35)
	gold = _mat(Color(0.86, 0.64, 0.24), 0.32, 0.85)
	lacquer = _mat(Color(0.72, 0.07, 0.05), 0.35)
	porcelain = _mat(Color(0.95, 0.95, 0.97), 0.22)
	cobalt = _mat(Color(0.08, 0.17, 0.6), 0.3)
	wood = _tex_mat(Color(0.3, 0.18, 0.1), "planks", 0.5, 0.6)
	glass = _mat(Color(0.62, 0.74, 0.8, 0.22), 0.05, 0.3)
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	water_m = _mat(Color(0.06, 0.13, 0.15, 0.82), 0.05, 0.3)
	barn = CP.blocks(Color(0.55, 0.15, 0.11), Color(0.47, 0.12, 0.09), Color(0.28, 0.07, 0.05), Vector2(0.5, 60), 0.04)
	hay = _tex_mat(Color(0.82, 0.68, 0.36), "sand", 0.4, 0.95)
	slate = _tex_mat(Color(0.2, 0.21, 0.24), "stone", 0.25, 0.7)
	plaster = _mat(Color(0.7, 0.66, 0.58), 0.9)
	black = _mat(Color(0.05, 0.05, 0.06), 0.7)
	white = _mat(Color(0.94, 0.93, 0.9), 0.6)
	red = _mat(Color(0.78, 0.1, 0.08), 0.6)
	carpet = _mat(Color(0.42, 0.05, 0.06), 0.95)
	enamel = _mat(Color(0.86, 0.87, 0.84), 0.35, 0.2)
	copper = _mat(Color(0.72, 0.4, 0.22), 0.35, 0.8)
	soot = _mat(Color(0.03, 0.025, 0.02, 0.22), 1.0)
	leaf_dead = _mat(Color(0.32, 0.26, 0.14), 0.95)
	hedge = _tex_mat(Color(0.16, 0.22, 0.1), "sand", 0.6, 0.95)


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


func _col_cyl(node_name: String, r: float, h: float, pos: Vector3, parent: Node, surface := "") -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = node_name
	sb.position = pos
	if surface != "":
		sb.set_meta("surface", surface)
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


## A collision-only box from its bounds (its looks are parts).
func _cblk(node_name: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, parent: Node, surface := "") -> StaticBody3D:
	return _col_box(node_name, Vector3(x1 - x0, y1 - y0, z1 - z0), _at(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)), parent, surface)


## A look-only box from its bounds (batched).
func _vis(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, mat: Material) -> void:
	_bx(Vector3(absf(x1 - x0), absf(y1 - y0), absf(z1 - z0)), mat, _at(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)))


## A look-only box from its bounds that the chase camera can fade
## (ceilings, roofs).
func _vbox(node_name: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, mat: Material, parent: Node) -> MeshInstance3D:
	var mi := _mi(node_name, _box(Vector3(x1 - x0, y1 - y0, z1 - z0)), mat, _at(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)))
	_own(mi, parent)
	return mi


## A block over x0..x1, z0..z1 from `yb` up to a sloped top (corner heights
## t00 at x0 z0, t10 at x1 z0, t01 at x0 z1, t11 at x1 z1; on one plane).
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


## A glowing material (lanterns, windows, embers); one per colour and level.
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


## A straight wall `t` thick centred on its line: along x at z = c (from a
## to b) or along z at x = c. Holes are [from, to, bottom, top] along it.
## `m_pos` is the +z (+x) face, `m_neg` the other; `dado_pos` / `dado_neg`
## put wainscot (and a rail) on that side up to that height.
func _wall(node_name: String, along_x: bool, c: float, a: float, b: float, y0: float, y1: float, t: float, holes: Array, m_pos: Material, m_neg: Material, parent: Node, dado_pos := 0.0, dado_neg := 0.0, surface := "wood") -> void:
	var pieces: Array = []
	var cuts: Array = holes.duplicate()
	cuts.sort_custom(func(p: Array, q: Array) -> bool: return float(p[0]) < float(q[0]))
	var s := a
	for h: Array in cuts:
		var h0: float = h[0]
		var h1: float = h[1]
		var hb: float = h[2]
		var ht: float = h[3]
		if h0 > s + 0.01:
			pieces.append([s, h0, y0, y1])
		if hb > y0 + 0.01:
			pieces.append([h0, h1, y0, hb])
		if ht < y1 - 0.01:
			pieces.append([h0, h1, ht, y1])
		s = h1
	if b > s + 0.01:
		pieces.append([s, b, y0, y1])
	var n := Vector3(0, 0, 1) if along_x else Vector3(1, 0, 0)
	for p: Array in pieces:
		var s0: float = p[0]
		var s1: float = p[1]
		var p0: float = p[2]
		var p1: float = p[3]
		var ln := s1 - s0
		var hh := p1 - p0
		var size := Vector3(ln, hh, t) if along_x else Vector3(t, hh, ln)
		var pos := Vector3((s0 + s1) * 0.5, (p0 + p1) * 0.5, c) if along_x else Vector3(c, (p0 + p1) * 0.5, (s0 + s1) * 0.5)
		var sb := StaticBody3D.new()
		sb.name = node_name
		sb.position = pos
		sb.set_meta("surface", surface)
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		sb.add_child(cs)
		if m_pos == m_neg:
			sb.add_child(_mi("Mesh", _box(size), m_pos))
		else:
			var half := Vector3(ln, hh, t * 0.5) if along_x else Vector3(t * 0.5, hh, ln)
			sb.add_child(_mi("Pos", _box(half), m_pos, Transform3D(Basis.IDENTITY, n * t * 0.25)))
			sb.add_child(_mi("Neg", _box(half), m_neg, Transform3D(Basis.IDENTITY, -n * t * 0.25)))
		_own(sb, parent)
		for side: float in [1.0, -1.0]:
			var dh := dado_pos if side > 0.0 else dado_neg
			if dh <= 0.0 or p0 > y0 + 0.01:
				continue
			var top := minf(dh, hh)
			var dsz := Vector3(ln, top, 0.1) if along_x else Vector3(0.1, top, ln)
			var dp := pos + n * side * (t * 0.5 + 0.05)
			dp.y = p0 + top * 0.5
			_bx(dsz, wainscot, _at(dp))
			var rsz := Vector3(ln, 0.16, 0.2) if along_x else Vector3(0.2, 0.16, ln)
			_bx(rsz, trim_dark, _at(dp + Vector3.UP * top * 0.5))


## The rectangles left of `outer` once the `holes` are taken out.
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
	return merged


## Floor slabs over `outer` leaving out the `holes`, top at y.
func _floor_minus(node_name: String, outer: Rect2, holes: Array, y: float, mat: Material, parent: Node, surface := "concrete", thick := 2.0) -> void:
	var i := 0
	for r: Rect2 in _rects_minus(outer, holes):
		_floor("%s%d" % [node_name, i], r, y, mat, parent, surface, thick)
		i += 1


## A floor finish (looks only) over `outer` without the `holes`.
func _finish(outer: Rect2, holes: Array, y: float, mat: Material, thick := 0.06) -> void:
	for r: Rect2 in _rects_minus(outer, holes):
		_vis(r.position.x, r.end.x, y, y + thick, r.position.y, r.end.y, mat)


func _tri(st: SurfaceTool, faces: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, hint: Vector3) -> void:
	var nrm := (c - a).cross(b - a)
	if nrm.length() < 0.000001:
		return
	var p1 := b
	var p2 := c
	if nrm.dot(hint) < 0.0:
		p1 = c
		p2 = b
		nrm = -nrm
	nrm = nrm.normalized()
	for v: Vector3 in [a, p1, p2]:
		st.set_normal(nrm)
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
## edge) to y_out (outer edge), with its outer side down to y_bot (bowl
## bands, chamfered rims and curbs).
func _ring(node_name: String, c: Vector3, r_in: float, r_out: float, y_in: float, y_out: float, y_bot: float, mat: Material, parent: Node, surface := "concrete", segs := 40, collide := true) -> Node3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var o := Vector3(c.x, c.y, c.z)
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		var it0 := o + d0 * r_in + Vector3.UP * y_in
		var it1 := o + d1 * r_in + Vector3.UP * y_in
		var ot0 := o + d0 * r_out + Vector3.UP * y_out
		var ot1 := o + d1 * r_out + Vector3.UP * y_out
		_quad(st, faces, it0, ot0, ot1, it1, Vector3.UP)
		if y_out > y_bot + 0.01:
			_quad(st, faces, ot0, ot1, Vector3(ot1.x, o.y + y_bot, ot1.z), Vector3(ot0.x, o.y + y_bot, ot0.z), d0 + d1)
	return _mesh_body(node_name, st, faces, mat, parent, surface, collide)


## A flat round slab, top at `top` (collision cylinder).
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
	sb.add_child(_mi("Mesh", _cyl(r, thick, -1.0, 40), mat))
	_own(sb, parent)


## A railing a -> b (floor points): solid under Terrain, a handrail on posts.
func _rail(a: Vector3, b: Vector3, h := 1.1, post: Material = null, top: Material = null, spacing := 0.7) -> void:
	var d := b - a
	var flat := Vector3(d.x, 0, d.z)
	if flat.length() < 0.3:
		return
	var bs := Basis.looking_at(flat.normalized(), Vector3.UP)
	var bx := bs * Basis(Vector3.RIGHT, atan2(d.y, flat.length()))
	_col_box("Railing", Vector3(0.3, h, d.length()), Transform3D(bx, (a + b) * 0.5 + Vector3.UP * h * 0.5), terrain, "wood")
	var pm := post if post else iron
	_beam(a + Vector3.UP * h, b + Vector3.UP * h, 0.1, top if top else pm, 6)
	_beam(a + Vector3.UP * 0.12, b + Vector3.UP * 0.12, 0.06, top if top else pm, 5)
	var n := maxi(int(d.length() / spacing), 1)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		_beam(p, p + Vector3.UP * h, 0.045 if i % 6 != 0 else 0.1, pm, 5)


## Red paper lanterns on a line a -> b, sagging `sag` in the middle.
func _lanterns(a: Vector3, b: Vector3, sag: float, spacing := 2.6, big := 1.0) -> void:
	var n := maxi(int(a.distance_to(b) / spacing), 2)
	var prev := a
	for i in range(1, n + 1):
		var t := float(i) / n
		var p := a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
		_beam(prev, p, 0.03, black, 4)
		if i < n:
			_lantern_at(p, big)
		prev = p


## One paper lantern hanging from `p`.
func _lantern_at(p: Vector3, big := 1.0) -> void:
	var c: Color = LANTERN_COLS[_lant_i % LANTERN_COLS.size()]
	_lant_i += 1
	var s := 0.55 * big
	_beam(p, p + Vector3.DOWN * 0.25 * big, 0.02, black, 4)
	_ball(s, _glow(c, 2.6), Transform3D(Basis.from_scale(Vector3(1, 1.15, 1)), p + Vector3.DOWN * (0.25 * big + s * 1.1)), 10)
	_cy(s * 0.55, 0.12 * big, gold, _at(p + Vector3.DOWN * (0.25 * big + 0.04)))
	_cy(s * 0.5, 0.12 * big, gold, _at(p + Vector3.DOWN * (0.25 * big + s * 2.25)))
	_beam(p + Vector3.DOWN * (0.3 * big + s * 2.25), p + Vector3.DOWN * (0.3 * big + s * 2.25 + 0.5 * big), 0.05 * big, _glow(Color(1.0, 0.25, 0.1), 1.2), 4)


## A lantern post (solid pole) with a lantern on its arm; returns the top.
func _lantern_post(at: Vector3, parent: Node, h := 6.0, yaw := 0.0) -> Vector3:
	_col_cyl("LanternPost", 0.25, h, at + Vector3.UP * h * 0.5, parent)
	_cy(0.16, h, lacquer, _at(at + Vector3.UP * h * 0.5), -1.0, 8)
	_cy(0.3, 0.4, black, _at(at + Vector3.UP * 0.2), -1.0, 8)
	var arm := Basis(Vector3.UP, yaw) * Vector3(1.4, 0, 0)
	_beam(at + Vector3.UP * (h - 0.3), at + Vector3.UP * (h - 0.3) + arm, 0.07, lacquer, 5)
	_ball(0.16, gold, _at(at + Vector3.UP * (h + 0.1)), 6)
	_lantern_at(at + Vector3.UP * (h - 0.3) + arm * 0.9, 1.1)
	return at + Vector3.UP * h


## A stack of tea crates you can smash through (scripts/breakable_prop.gd):
## `n` crates, rows of three, rope bands round each.
func _crates(at: Vector3, yaw: float, n: int, parent: Node, per_row := 3) -> void:
	var b := Basis(Vector3.UP, yaw)
	var cols := [Color(0.62, 0.46, 0.28), Color(0.55, 0.4, 0.24), Color(0.68, 0.52, 0.32)]
	for i in n:
		var p := RigidBody3D.new()
		p.name = "TeaCrate"
		p.set_script(load("res://scripts/breakable_prop.gd"))
		var sz := Vector3(1.8, 1.6, 1.8)
		p.set("size", sz)
		p.set("color", cols[i % cols.size()])
		p.set("shape_kind", "box")
		var row := i % per_row
		var lvl := i / per_row
		p.transform = Transform3D(b * Basis(Vector3.UP, rng.randf_range(-0.12, 0.12)), at + b * Vector3((row - (per_row - 1) * 0.5) * 1.95, lvl * 1.62, 0))
		# Rope bands and a stencilled panel (they ride along with the crate).
		for k: float in [-0.5, 0.5]:
			p.add_child(_mi("Band", _box(Vector3(sz.x + 0.04, 0.12, sz.z + 0.04)), trim_dark, _at(Vector3(0, sz.y * 0.5 + k * 0.9, 0))))
		p.add_child(_mi("Stencil", _box(Vector3(0.9, 0.5, 0.02)), _mat(Color(0.2, 0.12, 0.07), 0.9), _at(Vector3(0, sz.y * 0.5, sz.z * 0.5 + 0.02))))
		_own(p, parent)


## A dining chair cars can knock flying (scripts/breakable_prop.gd): the
## seat block, a high back on its +z side, a red cushion.
func _chair(at: Vector3, yaw: float, parent: Node) -> void:
	var p := RigidBody3D.new()
	p.name = "Chair"
	p.set_script(load("res://scripts/breakable_prop.gd"))
	p.set("size", Vector3(1.3, 1.1, 1.2))
	p.set("color", Color(0.3, 0.18, 0.1))
	p.set("shape_kind", "box")
	p.transform = Transform3D(Basis(Vector3.UP, yaw), at)
	p.add_child(_mi("Back", _box(Vector3(1.3, 1.9, 0.16)), wood, _at(Vector3(0, 2.0, 0.52))))
	p.add_child(_mi("Rail", _box(Vector3(1.45, 0.16, 0.24)), wood, _at(Vector3(0, 2.95, 0.52))))
	p.add_child(_mi("Cushion", _box(Vector3(1.2, 0.14, 1.1)), _mat(Color(0.55, 0.08, 0.08), 0.9), _at(Vector3(0, 1.17, 0))))
	_own(p, parent)


## A blue-and-white porcelain vase (looks only; `s` = scale, 1 = 2 m tall).
func _vase(at: Vector3, s: float) -> void:
	_cy(0.35 * s, 0.2 * s, cobalt, _at(at + Vector3.UP * 0.1 * s), 0.3 * s, 16)
	_ball(0.6 * s, porcelain, Transform3D(Basis.from_scale(Vector3(1, 1.1, 1)), at + Vector3.UP * 0.85 * s), 14)
	_cy(0.62 * s, 0.14 * s, cobalt, _at(at + Vector3.UP * 0.85 * s), -1.0, 16)
	_cy(0.42 * s, 0.1 * s, cobalt, _at(at + Vector3.UP * 0.45 * s), -1.0, 16)
	_cy(0.26 * s, 0.55 * s, porcelain, _at(at + Vector3.UP * 1.6 * s), 0.3 * s, 14)
	_cy(0.36 * s, 0.1 * s, cobalt, _at(at + Vector3.UP * 1.9 * s), 0.38 * s, 16)


## A framed painting on a wall (looks only), facing `f`.
func _painting(at: Vector3, f: Vector3, size: Vector2) -> void:
	var b := Basis.looking_at(-f, Vector3.UP)
	_bx(Vector3(size.x + 0.4, size.y + 0.4, 0.12), gold, Transform3D(b, at))
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/painting.gdshader")
	m.set_shader_parameter("seed", float(_paint_i) * 1.37 + 0.5)
	m.set_shader_parameter("sky_a", Color(0.35, 0.3, 0.25))
	m.set_shader_parameter("sky_b", Color(0.62, 0.48, 0.3))
	_paint_i += 1
	var q := QuadMesh.new()
	q.size = size
	parts.part(q, m, Transform3D(b, at + f * 0.07))


## A window on a wall face (looks only), centred at `at`, `f` the way the
## face looks; outside: white trim and black shutters, lit amber or dark.
func _window(at: Vector3, f: Vector3, w: float, h: float, outside: bool, lit := 0.0) -> void:
	var b := Basis.looking_at(-f, Vector3.UP)
	var pane: Material = _glow(Color(1.0, 0.62, 0.3), lit) if lit > 0.0 else _mat(Color(0.06, 0.08, 0.12), 0.15, 0.3)
	if not outside:
		pane = _glow(Color(0.3, 0.32, 0.55), 0.6)
	_bx(Vector3(w, h, 0.08), pane, Transform3D(b, at + f * 0.04))
	var fr: Material = trim if outside else trim_dark
	_bx(Vector3(w + 0.5, 0.3, 0.2), fr, Transform3D(b, at + f * 0.1 + b * Vector3(0, h * 0.5 + 0.15, 0)))
	_bx(Vector3(w + 0.7, 0.25, 0.35), fr, Transform3D(b, at + f * 0.15 + b * Vector3(0, -h * 0.5 - 0.12, 0)))
	for sx: float in [-1.0, 1.0]:
		_bx(Vector3(0.22, h, 0.16), fr, Transform3D(b, at + f * 0.08 + b * Vector3(sx * (w * 0.5 + 0.11), 0, 0)))
		if outside:
			_bx(Vector3(w * 0.5, h + 0.2, 0.1), shutter, Transform3D(b, at + f * 0.06 + b * Vector3(sx * (w * 0.75 + 0.3), 0, 0)))
	# Muntins: the sash grid.
	_bx(Vector3(w, 0.1, 0.1), fr, Transform3D(b, at + f * 0.09))
	for k in 2:
		_bx(Vector3(0.08, h, 0.1), fr, Transform3D(b, at + f * 0.09 + b * Vector3((k - 0.5) * w * 0.33, 0, 0)))


## Something loose overhead that rattles with dust, then drops (the
## battle_blast "drop" set piece): `piece` hangs `drop` above `at`.
func _loose(node_name: String, at: Vector3, drop: float, piece: Node3D, parent: Node, reach := 4.0, dmg := 16.0) -> void:
	var bl := Node3D.new()
	bl.name = node_name
	bl.set_script(load("res://scripts/battle/battle_blast.gd"))
	bl.set("kind", "drop")
	bl.set("trigger", reach)
	bl.set("radius", reach)
	bl.set("damage", dmg)
	bl.set("knock", 6.0)
	bl.set("warn", 1.5)
	bl.set("rearm", 20.0)
	bl.set("drop_height", drop)
	bl.position = at
	piece.position = Vector3.UP * drop
	bl.add_child(piece)
	_own(bl, parent)


## A smouldering spot (trailer_park_fire "pit": heat damage, a glow).
func _smoulder(node_name: String, at: Vector3, parent: Node, r := 3.0, glow := 1.4) -> void:
	var f := Node3D.new()
	f.name = node_name
	f.set_script(load("res://scripts/battle/trailer_park_fire.gd"))
	f.set("kind", "pit")
	f.set("radius", r)
	f.set("dps", 9.0)
	f.set("flame_size", 0.55)
	f.set("glow", glow)
	f.position = at
	_own(f, parent)
	# The charred heap it burns on (embers glowing through).
	var ash := _mat(Color(0.08, 0.07, 0.06), 1.0)
	for k in 7:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.3, r * 0.6)
		_bx(Vector3(rng.randf_range(1.2, 2.4), 0.25, 0.4), charred, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.2, 0.2)), at + Vector3(cos(a) * d, 0.15, sin(a) * d)))
	_cy(r * 0.7, 0.06, ash, _at(at + Vector3.UP * 0.03), -1.0, 16)
	_cy(r * 0.35, 0.08, _glow(Color(1.0, 0.35, 0.08), 1.6), _at(at + Vector3.UP * 0.05), -1.0, 10)


## A soot stain on a wall (looks only), facing `f`: overlapping smudges,
## darkest in the middle and up top (smoke rises).
func _scorch(at: Vector3, f: Vector3, w: float, h: float) -> void:
	var b := Basis.looking_at(-f, Vector3.UP)
	for k in 4:
		var sw := w * (1.0 - k * 0.22) * rng.randf_range(0.85, 1.1)
		var sh := h * (1.0 - k * 0.18)
		var off := b * Vector3(rng.randf_range(-0.12, 0.12) * w, k * h * 0.08, 0)
		_bx(Vector3(sw, sh, 0.02), soot, Transform3D(b, at + off + f * (0.02 + k * 0.01)))


# ================================================================ the ground
func _grounds(g0: Node) -> void:
	var g := _group("Grounds", g0)
	# The lawn everywhere but over the cellar (the kitchen's own floor) and
	# the coal chute's open run.
	_floor_minus("Ground", Rect2(X0, Z0, X1 - X0, Z1 - Z0), [Rect2(-50, -25, 34.4, 33.4), Rect2(CHUTE.position.x, CHUTE.position.y, 23, CHUTE.size.y)], 0.0, lawn, g, "sand", 2.0)
	# Gravel paths through the gardens and round the house (looks only).
	# (the west path stops at the coal chute's top end, x -74: it ran on
	# over the open chute, a gravel slab floating over the cars in it, Oct
	# 11 notes)
	var paths := [Rect2(-86, -22, 11.9, 6), Rect2(-60, -72, 6, 48), Rect2(-16, -60, 40, 6), Rect2(24, -66, 24, 5), Rect2(49, -30, 37, 6),
		Rect2(50, -20, 14, 52), Rect2(-86, 30, 37, 6), Rect2(-6, 32, 12, 4), Rect2(-6, 64, 12, 8)]
	for r: Rect2 in paths:
		_vis(r.position.x, r.end.x, 0.0, 0.04, r.position.y, r.end.y, gravel)
	# Dead leaves blown about the lawns and paths.
	var leaves: Array = []
	for i in 900:
		var p := Vector3(rng.randf_range(X0 + 1, X1 - 1), 0.05, rng.randf_range(Z0 + 1, Z1 - 1))
		if p.x > -50 and p.x < 50 and p.z > -55 and p.z < 33:
			continue
		leaves.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(rng.randf_range(0.25, 0.5), 0.02, rng.randf_range(0.15, 0.3))), p))
	_scatter("Leaves", _box(Vector3.ONE), leaf_dead, leaves, [], g, false)
	# Clumps of overgrown grass along the fences and buildings.
	var tufts: Array = []
	for i in 260:
		var side := i % 4
		var p := Vector3.ZERO
		match side:
			0: p = Vector3(rng.randf_range(X0 + 0.5, X0 + 2.5), 0, rng.randf_range(Z0, Z1))
			1: p = Vector3(rng.randf_range(X1 - 2.5, X1 - 0.5), 0, rng.randf_range(Z0, Z1))
			2: p = Vector3(rng.randf_range(X0, X1), 0, rng.randf_range(Z0 + 0.5, Z0 + 2.5))
			_: p = Vector3(rng.randf_range(X0, X1), 0, rng.randf_range(Z1 - 2.5, Z1 - 0.5))
		if (side == 0 and p.z > GAP_W.x - 1 and p.z < GAP_W.y + 1) or (side == 2 and p.x > GAP_N.x - 1 and p.x < GAP_N.y + 1):
			continue
		var s := rng.randf_range(0.6, 1.3)
		tufts.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(s, s * rng.randf_range(0.8, 1.5), s)), p))
	_kit_scatter("Tufts", KIT_GRASS, tufts, [], g, 1.0, true, false)


# ================================================================ the house
func _house_shell(g0: Node) -> void:
	var g := _group("HouseShell", g0)
	var t := 1.0
	var zs := HS + t * 0.5
	var zn := HN - t * 0.5
	var xw := -HX - t * 0.5
	var xe := HX + t * 0.5
	# The ground storey (outside: clapboard; inside: each room's paper).
	# South (the front): the front door, the dining and parlor bay windows.
	_wall("SouthW", true, zs, -HX - t, -FX, 0.0, UP, t, [[-40.0, -28.0, 0.0, 6.6]], clap, paper_red, g, 0.0, 2.4)
	_wall("SouthF", true, zs, -FX, FX, 0.0, UP, t, [[-7.0, 7.0, 0.0, 7.4]], clap, paper_cream, g, 0.0, 2.4)
	_wall("SouthE", true, zs, FX, HX + t, 0.0, UP, t, [[22.0, 34.0, 0.0, 6.6]], clap, paper_blue, g, 0.0, 2.4)
	# North: the foyer's way into the conservatory, the bookcase door.
	_wall("NorthW", true, zn, -HX - t, -FX, 0.0, UP, t, [], subway, clap, g, 1.6, 0.0)
	_wall("NorthF", true, zn, -FX, FX, 0.0, UP, t, [[-8.0, 8.0, 0.0, 7.4]], paper_cream, clap, g, 0.0, 0.0)
	_wall("NorthE", true, zn, FX, HX + t, 0.0, UP, t, [[PASS.position.x, PASS.end.x, 0.0, 6.0]], paper_sage, clap, g, 2.4, 0.0)
	# West: the kitchen's yard door; east: the parlor's door to the lane.
	_wall("WestK", false, xw, HN - t, WZ, 0.0, UP, t, [[-6.0, 6.0, 0.0, 6.6]], subway, clap, g, 1.6, 0.0)
	_wall("WestD", false, xw, WZ, HS + t, 0.0, UP, t, [], paper_red, clap, g, 2.4, 0.0)
	_wall("EastL", false, xe, HN - t, WZ, 0.0, UP, t, [], clap, paper_sage, g, 0.0, 2.4)
	_wall("EastP", false, xe, WZ, HS + t, 0.0, UP, t, [[20.0, 30.0, 0.0, 6.6]], clap, paper_blue, g, 0.0, 2.4)
	# The upper storey (smoke-blackened higher up), the atrium above it.
	_wall("USouthW", true, zs, -HX - t, -FX, UP, TOP2, t, [], clap, paper_sage, g)
	_wall("USouthF", true, zs, -FX, FX, UP, ATR, t, [], clap, paper_cream, g)
	_wall("USouthE", true, zs, FX, HX + t, UP, TOP2, t, [], clap, paper_sage, g)
	_wall("UNorthW", true, zn, -HX - t, -FX, UP, TOP2, t, [], paper_sage, clap, g)
	_wall("UNorthF", true, zn, -FX, FX, UP, ATR, t, [[-FX, -SX, UP, UP + 6.5]], paper_cream, clap, g)
	_wall("UNorthE", true, zn, FX, HX + t, UP, TOP2, t, [], paper_sage, clap, g)
	_wall("UWest", false, xw, HN - t, HS + t, UP, TOP2, t, [], paper_sage, clap, g)
	_wall("UEast", false, xe, HN - t, HS + t, UP, TOP2, t, [], clap, paper_sage, g)
	# Corner boards, the water table and the cornice (white trim).
	for x: float in [-HX - t, HX + t]:
		for z: float in [HN - t, HS + t]:
			_vis(x - 0.35, x + 0.35, 0.0, TOP2, z - 0.35, z + 0.35, trim)
	for z: float in [HN - t - 0.05, HS + t + 0.05]:
		_vis(-HX - 1.2, HX + 1.2, 0.0, 0.6, z - 0.15, z + 0.15, stone)
		_vis(-HX - 1.4, HX + 1.4, TOP2 - 0.6, TOP2 + 0.2, z - 0.4, z + 0.4, trim)
		_vis(-HX - 1.0, HX + 1.0, UP - 0.25, UP + 0.15, z - 0.12, z + 0.12, trim)
	for x: float in [-HX - t - 0.05, HX + t + 0.05]:
		_vis(x - 0.15, x + 0.15, 0.0, 0.6, HN - 1.2, HS + 1.2, stone)
		_vis(x - 0.4, x + 0.4, TOP2 - 0.6, TOP2 + 0.2, HN - 1.4, HS + 1.4, trim)
		_vis(x - 0.12, x + 0.12, UP - 0.25, UP + 0.15, HN - 1.0, HS + 1.0, trim)
	# Soot above the burned-out upper windows and along the eaves.
	for k in 26:
		var side := k % 4
		var h := rng.randf_range(2.5, 6.0)
		var y := rng.randf_range(UP + 2.0, TOP2 - h * 0.5)
		match side:
			0: _scorch(Vector3(rng.randf_range(-46, 46), y, HS + t + 0.01), Vector3(0, 0, 1), rng.randf_range(3, 7), h)
			1: _scorch(Vector3(rng.randf_range(-46, 46), y, HN - t - 0.01), Vector3(0, 0, -1), rng.randf_range(3, 7), h)
			2: _scorch(Vector3(-HX - t - 0.01, y, rng.randf_range(-20, 28)), Vector3(-1, 0, 0), rng.randf_range(3, 7), h)
			_: _scorch(Vector3(HX + t + 0.01, y, rng.randf_range(-20, 28)), Vector3(1, 0, 0), rng.randf_range(3, 7), h)
	# The windows: sash windows with black shutters outside (some lit by
	# the exhibit lamps inside, some dark and broken), dusk-blue glass inside.
	var ws := [[-45.5, 4.2], [-21.5, 4.2], [11.5, 4.2], [-11.5, 4.2], [40.0, 4.2], [45.5, 4.2]]
	for w: Array in ws:
		var x: float = w[0]
		_window(Vector3(x, w[1], HS + t + 0.01), Vector3(0, 0, 1), 2.4, 3.6, true, 1.6 if absf(x) < 30 else 1.1)
	for x: float in [-44.0, -36.0, -28.0, -21.0, 21.0, 28.0, 36.0, 44.0]:
		_window(Vector3(x, 13.0, HS + t + 0.01), Vector3(0, 0, 1), 2.4, 3.8, true, 1.3 if int(absf(x)) % 3 == 0 else 0.0)
		_window(Vector3(x, 13.0, HN - t - 0.01), Vector3(0, 0, -1), 2.4, 3.8, true, 0.0 if int(absf(x)) % 2 == 0 else 1.0)
		_window(Vector3(x, 13.0, HS - 0.01), Vector3(0, 0, -1), 2.4, 3.8, false)
		_window(Vector3(x, 13.0, HN + 0.01), Vector3(0, 0, 1), 2.4, 3.8, false)
	for x: float in [-40.0, -30.0, 30.0, 40.0]:
		_window(Vector3(x, 4.2, HN - t - 0.01), Vector3(0, 0, -1), 2.4, 3.6, true, 1.2)
		if x < 0.0:
			_window(Vector3(x, 4.2, HN + 0.01), Vector3(0, 0, 1), 2.4, 3.6, false)
	for x: float in [-45.5, -21.5, -11.5, 11.5]:
		_window(Vector3(x, 4.2, HS - 0.01), Vector3(0, 0, -1), 2.4, 3.6, false)
	for z: float in [-18.0, -6.0, 6.0, 18.0, 26.0]:
		_window(Vector3(-HX - t - 0.01, 13.0, z), Vector3(-1, 0, 0), 2.4, 3.8, true, 1.2 if z > 0 else 0.0)
		_window(Vector3(HX + t + 0.01, 13.0, z), Vector3(1, 0, 0), 2.4, 3.8, true, 0.0 if z > 0 else 1.2)
		_window(Vector3(-HX + 0.01, 13.0, z), Vector3(1, 0, 0), 2.4, 3.8, false)
		_window(Vector3(HX - 0.01, 13.0, z), Vector3(-1, 0, 0), 2.4, 3.8, false)
	for z: float in [-16.0, 14.0, 25.0]:
		_window(Vector3(-HX - t - 0.01, 4.2, z), Vector3(-1, 0, 0), 2.4, 3.6, true, 1.4)
	for z: float in [-16.0, -4.0]:
		_window(Vector3(HX + t + 0.01, 4.2, z), Vector3(1, 0, 0), 2.4, 3.6, true, 1.4)
	# The Palladian window over the front door (arched, lit) and the
	# atrium's upper windows.
	var pal := ShaderMaterial.new()
	pal.shader = load("res://shaders/window_arch.gdshader")
	pal.set_shader_parameter("aspect", 1.4)
	pal.set_shader_parameter("trim", Color(0.92, 0.9, 0.86))
	pal.set_shader_parameter("glow", 1.4)
	var qm := QuadMesh.new()
	qm.size = Vector2(7.0, 9.8)
	parts.part(qm, pal, _at(Vector3(0, 15.0, HS + t + 0.03)))
	for x: float in [-11.0, 11.0]:
		_window(Vector3(x, 20.5, HS + t + 0.01), Vector3(0, 0, 1), 2.2, 3.2, true, 1.0)
		_window(Vector3(x, 20.5, HN - t - 0.01), Vector3(0, 0, -1), 2.2, 3.2, true, 0.8)
	# The east chimney breast (the parlor fireplace) up the outside wall.
	_blk("ChimneyE", HX + t, HX + t + 2.2, 0.0, TOP2 + 9.0, 11.0, 17.0, brick, g)
	_blk("ChimneyW", -HX - t - 2.2, -HX - t, TOP2 - 2.0, TOP2 + 9.0, 22.0, 28.0, brick, g)
	_vis(-HX - t - 1.6, -HX - t, 0.0, TOP2 - 2.0, 23.0, 27.0, brick)


# ================================================================ the foyer
func _foyer(g0: Node) -> void:
	var g := _group("Foyer", g0)
	# Cracked marble, a worn runner from the door, soot on the walls.
	_finish(Rect2(-FX, HN, FX * 2.0, HS - HN), [], 0.0, marble)
	_vis(-3.0, 3.0, 0.06, 0.09, RF, HS, carpet)
	var cracks: Array = []
	for k in 30:
		cracks.append(Transform3D(Basis(Vector3.UP, rng.randf() * PI) * Basis.from_scale(Vector3(rng.randf_range(1.5, 4.5), 0.01, 0.07)), Vector3(rng.randf_range(-14, 14), 0.075, rng.randf_range(-22, 30))))
	_scatter("MarbleCracks", _box(Vector3.ONE), _mat(Color(0.12, 0.11, 0.1), 0.9), cracks, [], g, false)
	# The side walls (both storeys, the atrium above), with the doors into
	# the wings, the hallway and the strips, and the master-bedroom perch.
	_wall("FoyerW", false, -FX, HN, WZ, 0.0, UP, 0.8, [[-14.0, 0.0, 0.0, 7.4]], paper_cream, subway, g, 2.4, 1.6)
	_wall("FoyerWD", false, -FX, WZ, HS, 0.0, UP, 0.8, [], paper_cream, paper_red, g, 0.0, 2.4)
	_wall("FoyerWU", false, -FX, HN, HS, UP, TOP2, 0.8, [[HN, -14.0, UP, UP + 6.5], [-12.0, 1.0, UP, UP + 6.0]], paper_cream, paper_sage, g)
	_wall("FoyerWA", false, -FX, HN, HS, TOP2, ATR, 0.8, [], paper_cream, clap, g)
	_wall("FoyerE", false, FX, HN, WZ, 0.0, UP, 0.8, [[-14.0, 0.0, 0.0, 7.4]], paper_sage, paper_cream, g, 2.4, 2.4)
	_wall("FoyerED", false, FX, WZ, HS, 0.0, UP, 0.8, [], paper_blue, paper_cream, g, 2.4, 0.0)
	_wall("FoyerEU", false, FX, HN, HS, UP, TOP2, 0.8, [[HN, -14.0, UP, UP + 6.5], [-12.0, 1.0, UP, UP + 6.0], [4.0, 22.0, UP + 1.1, UP + 6.5]], paper_sage, paper_cream, g)
	_wall("FoyerEA", false, FX, HN, HS, TOP2, ATR, 0.8, [], clap, paper_cream, g)
	_vis(FX - 0.6, FX + 0.6, UP + 1.0, UP + 1.25, 4.0, 22.0, trim_dark)
	# The upper floor of the foyer: the hallway (the balcony's north side)
	# and the two side strips, the double stair up the side walls.
	_floor("Hallway", Rect2(-HX, HN, HX * 2.0, -14.0 - HN), UP, boards, g, "wood", UT)
	for s: float in [-1.0, 1.0]:
		var x0 := -FX if s < 0.0 else SX
		var x1 := -SX if s < 0.0 else FX
		_floor("Strip", Rect2(x0, -14.0, x1 - x0, RT + 14.0), UP, boards, g, "wood", UT)
		_pblock("Stair", x0, x1, RT, RF, 0.0, UP, UP, 0.0, 0.0, wood, g, "wood")
		# Treads, the red runner, the banister along the open side.
		var slope := atan2(UP, RF - RT)
		var ln := sqrt(UP * UP + (RF - RT) * (RF - RT))
		var n := int(ln / 0.9)
		for k in n:
			var u := (k + 0.5) / float(n)
			var p := Vector3((x0 + x1) * 0.5, UP * (1.0 - u) + 0.02, RT + (RF - RT) * u)
			_bx(Vector3(x1 - x0, 0.08, 0.16), trim, Transform3D(Basis(Vector3.RIGHT, slope), p + Vector3(0, 0.03, 0.38)))
		_bx(Vector3(3.2, 0.05, ln), carpet, Transform3D(Basis(Vector3.RIGHT, slope), Vector3((x0 + x1) * 0.5, UP * 0.5 + 0.04, (RT + RF) * 0.5)))
		var ex := -SX if s < 0.0 else SX
		_rail(Vector3(ex, 0.0, RF), Vector3(ex, UP, RT), 1.15, white, wood, 0.5)
		_rail(Vector3(ex, UP, RT), Vector3(ex, UP, -14.0), 1.15, white, wood, 0.5)
		# Newel posts at the foot.
		_cy(0.35, 1.8, wood, _at(Vector3(ex, 0.9, RF + 0.2)), -1.0, 8)
		_ball(0.4, wood, _at(Vector3(ex, 1.9, RF + 0.2)), 8)
		# The stair's open side under the strip and the ramp (panelled).
		_vis(ex - 0.06 * s, ex - 0.02 * s, 0.0, 0.5, RT, RF, trim_dark)
	_rail(Vector3(-SX, UP, -14.0), Vector3(SX, UP, -14.0), 1.15, white, wood, 0.5)
	# Plaster under the hallway and the strips, a cornice round the atrium.
	_vbox("FoyerCeilN", -FX, FX, UP - UT - 0.08, UP - UT, HN, -14.0, plaster, g)
	for s: float in [-1.0, 1.0]:
		var x0 := -FX if s < 0.0 else SX
		_vbox("FoyerCeilS", x0, x0 + FX - SX, UP - UT - 0.08, UP - UT, -14.0, RT, plaster, g)
	_vis(-SX, SX, UP - UT - 0.4, UP + 0.05, -14.3, -13.9, gold)
	for z: float in [HN + 0.5, HS - 0.5]:
		_vis(-FX, FX, ATR - 1.0, ATR - 0.6, z - 0.4, z + 0.4, trim)
	for x: float in [-FX + 0.5, FX - 0.5]:
		_vis(x - 0.4, x + 0.4, ATR - 1.0, ATR - 0.6, HN, HS, trim)
	# The skylight over the atrium: an iron grid, half its panes gone.
	for k in 9:
		var x := -FX + k * 4.0
		_vis(x - 0.15, x + 0.15, ATR - 0.2, ATR + 0.2, HN, HS, iron)
	for k in 15:
		var z := HN + k * 4.0
		_vis(-FX, FX, ATR - 0.2, ATR + 0.2, z - 0.15, z + 0.15, iron)
	for i in 8:
		for j in 14:
			if rng.randf() < 0.45:
				continue
			_vis(-FX + i * 4.0 + 0.15, -FX + i * 4.0 + 3.85, ATR - 0.05, ATR + 0.03, HN + j * 4.0 + 0.15, HN + j * 4.0 + 3.85, glass)
	# The fallen chandelier (cover on the floor), its broken chain overhead.
	var ch := Vector3(0, 0, -2)
	_col_cyl("Chandelier", 3.0, 1.4, ch + Vector3.UP * 0.7, g, "metal")
	var tm := TorusMesh.new()
	tm.inner_radius = 2.4
	tm.outer_radius = 3.0
	parts.part(tm, gold, Transform3D(Basis.from_euler(Vector3(0.12, 0, 0.08)), ch + Vector3.UP * 0.6))
	var tm2 := TorusMesh.new()
	tm2.inner_radius = 1.3
	tm2.outer_radius = 1.7
	parts.part(tm2, gold, Transform3D(Basis.from_euler(Vector3(-0.2, 0, 0.15)), ch + Vector3.UP * 1.2))
	_cy(0.5, 2.0, gold, Transform3D(Basis.from_euler(Vector3(0.5, 0, 0.3)), ch + Vector3.UP * 1.1), 0.2, 10)
	var crys := _mat(Color(0.85, 0.92, 1.0, 0.75), 0.05, 0.2, 0.5)
	for k in 26:
		var a := TAU * k / 26.0
		var r := 2.7 if k % 2 == 0 else 1.5
		_ball(0.22, crys, _at(ch + Vector3(cos(a) * r, 0.3 + rng.randf() * 0.7, sin(a) * r)), 6)
	for k in 14:
		_ball(0.18, crys, _at(ch + Vector3(rng.randf_range(-5, 5), 0.12, rng.randf_range(-5, 5)) + Vector3(3.5 if rng.randf() < 0.5 else -3.5, 0, 0)), 5)
	for k in 6:
		var y := ATR - 0.5 - k * 0.9
		_cy(0.12, 0.8, gold, Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * (k % 2)), Vector3(0, y, 9)), -1.0, 6)
	# The exhibit: tea crates stacked in the south corners (ram them open;
	# a crate's worth behind each), plinths with porcelain in the north
	# corners, a lantern string across the atrium.
	_crates(Vector3(-12.5, 0, 29.5), 0.0, 5, g, 3)
	_crates(Vector3(12.5, 0, 29.5), 0.0, 5, g, 3)
	_crates(Vector3(-4.5, 0, 17.0), 0.5, 4, g, 2)
	_crates(Vector3(5.0, 0, 20.0), -0.4, 3, g, 3)
	for s: float in [-1.0, 1.0]:
		_blk("Plinth", s * FX - s * 6.0 if s > 0.0 else -FX, FX if s > 0.0 else -FX + 6.0, 0.0, 1.2, HN, HN + 6.0, marble, g, "concrete")
		_vase(Vector3(s * 13.0, 1.2, HN + 3.0), 1.4)
		_vase(Vector3(s * 11.0, 1.2, HN + 1.6), 0.9)
		_painting(Vector3(s * (FX - 0.45), 4.6, 12.0), Vector3(-s, 0, 0), Vector2(3.2, 4.0))
	_painting(Vector3(0, 13.5, HN + 0.45), Vector3(0, 0, 1), Vector2(5.0, 6.0))
	_lanterns(Vector3(-SX, UP + 5.5, -13.0), Vector3(SX, UP + 5.5, 26.0), 2.0, 2.8)
	_lanterns(Vector3(SX, UP + 5.5, -13.0), Vector3(-SX, UP + 5.5, 26.0), 2.0, 2.8)
	_lanterns(Vector3(-FX + 0.5, UP + 7.0, 14.0), Vector3(FX - 0.5, UP + 7.0, 14.0), 1.2, 2.6)
	# A festival banner on the balcony front (red silk, gold edging).
	_vis(-7.0, 7.0, UP - 2.6, UP - 0.6, -13.75, -13.65, lacquer)
	_vis(-7.2, 7.2, UP - 0.75, UP - 0.55, -13.8, -13.6, gold)
	_vis(-7.2, 7.2, UP - 2.75, UP - 2.55, -13.8, -13.6, gold)
	# The front doors: one off its hinges, one hanging open. (Oct 11 notes:
	# they stood and lay in the doorway with no collision, cars and the
	# camera went through them; now the open one is swung right back
	# against the wall and the loose one leans against the wall on the
	# other side, both solid, the doorway clear.)
	var dxf := Transform3D(Basis(Vector3.UP, 0.05), Vector3(-8.7, 3.6, HS - 0.4))
	_bx(Vector3(3.2, 7.0, 0.3), wood, dxf)
	_col_box("FrontDoor", Vector3(3.2, 7.0, 0.3), dxf, g, "wood")
	var lxf := Transform3D(Basis(Vector3.UP, -0.04) * Basis(Vector3.RIGHT, 0.12), Vector3(8.7, 3.45, HS - 0.82))
	_bx(Vector3(3.2, 7.0, 0.3), wood, lxf)
	_col_box("FrontDoor", Vector3(3.2, 7.0, 0.3), lxf, g, "wood")
	_vis(-8.0, 8.0, 7.3, 7.8, HS - 0.2, HS + 1.3, trim)


# ================================================================ the west wing
func _kitchen(g0: Node) -> void:
	var g := _group("Kitchen", g0)
	# Its floor is the cellar's ceiling (tiles; the servants' stair well cut
	# out of it).
	_floor_minus("KitchenFloor", Rect2(-50, -25, 34.4, 33.4), [WELL], 0.0, tiles, g, "concrete", 1.0)
	_vbox("KitchenCeil", -HX, -FX, UP - UT - 0.08, UP - UT, HN, WZ, plaster, g)
	# The split wall to the dining room (a wide way through).
	_wall("WingSplitW", true, WZ, -HX, -FX, 0.0, UP - UT, 0.8, [[-46.0, -30.0, 0.0, 6.8]], paper_red, subway, g, 2.4, 1.6)
	# The well's railings (the drop to the stair) and the dresser filling
	# the corner past its foot.
	_rail(Vector3(WELL.position.x, 0, -16.0), Vector3(WELL.end.x, 0, -16.0), 1.1, iron, wood)
	_rail(Vector3(WELL.position.x, 0, -16.0), Vector3(WELL.position.x, 0, HN), 1.1, iron, wood)
	_blk("Dresser", -HX, WELL.position.x, 0.0, 5.0, HN, -16.0, wood, g, "wood")
	for k in 4:
		_vis(-HX + 0.3, WELL.position.x - 0.3, 1.2 + k * 1.0, 1.28 + k * 1.0, -16.05, -16.0, trim_dark)
		for j in 4:
			_vase(Vector3(-48.0 + j * 0.0, 1.3 + k * 1.0, -22.5 + j * 1.8), 0.22)
	# The range (cast iron, against the west wall), copper pans over it.
	_blk("Range", -HX, -46.0, 0.0, 2.2, -15.0, -8.0, iron, g, "metal")
	_vis(-HX, -47.0, 2.2, 5.5, -13.0, -10.0, iron)
	_vis(-46.0, -45.9, 1.2, 1.8, -14.5, -8.5, _glow(Color(1.0, 0.35, 0.1), 0.6))
	for k in 5:
		_cy(0.5, 0.15, copper, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-48.6, 6.0, -14.0 + k * 1.3)), -1.0, 12)
	# A counter and sink between the dining door and the pantry, a pot rack.
	_blk("Counter", -30.0, PANTRY.position.x - 0.3, 0.0, 1.6, 5.4, WZ - 0.4, wood, g, "wood")
	_vis(-30.1, PANTRY.position.x - 0.2, 1.6, 1.75, 5.3, WZ - 0.4, _mat(Color(0.75, 0.74, 0.7), 0.4))
	_vis(-29.0, -27.4, 1.6, 1.78, 5.8, 7.0, _mat(Color(0.2, 0.22, 0.24), 0.3, 0.6))
	_beam(Vector3(-28.2, 1.7, 7.4), Vector3(-28.2, 2.6, 7.4), 0.06, copper)
	_vis(-41.0, -35.0, 6.9, 7.05, -12.0, -11.0, iron)
	for k in 6:
		_beam(Vector3(-40.5 + k * 1.1, 6.9, -11.5), Vector3(-40.5 + k * 1.1, 6.0, -11.5), 0.02, iron, 4)
		_cy(0.42, 0.12, copper, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-40.5 + k * 1.1, 5.6, -11.5)), -1.0, 12)
	# The kitchen table (low cover); the freezer door lies in the dining room.
	_blk("KitchenTable", -42.0, -37.0, 0.0, 1.3, -10.0, -6.5, wood, g, "wood")
	for k in 5:
		_cy(0.35, 0.3, copper if k % 2 == 0 else porcelain, _at(Vector3(-41.2 + k * 0.9, 1.45, -8.2)), 0.3, 10)
	# The pantry: shelves of jars and tea tins (its side wall, the shelves).
	_wall("PantryWall", false, PANTRY.position.x, PANTRY.position.y, PANTRY.end.y, 0.0, 6.0, 0.6, [], paper_cream, subway, g)
	for k in 4:
		var y := 1.4 + k * 1.1
		_vis(PANTRY.position.x + 0.3, PANTRY.end.x - 0.4, y, y + 0.08, PANTRY.end.y - 1.0, PANTRY.end.y - 0.4, wood)
		for j in 7:
			var x := PANTRY.position.x + 1.0 + j * 1.2
			_cy(0.25, 0.55, [cobalt, lacquer, copper, porcelain][(j + k) % 4], _at(Vector3(x, y + 0.36, PANTRY.end.y - 0.7)), -1.0, 8)
	_sign("PANTRY", Vector3(PANTRY.get_center().x, 6.6, PANTRY.position.y - 0.05), Vector3(0, 0, -1), 70, Color(0.95, 0.85, 0.6), g)
	# Lanterns strung across, soot over the range, broken plates.
	_lanterns(Vector3(-HX + 1, 7.4, -2.0), Vector3(-FX - 1, 7.4, -6.0), 1.0, 2.6)
	_scorch(Vector3(-HX + 0.06, 6.0, -11.5), Vector3(1, 0, 0), 6.0, 4.0)
	for k in 10:
		_cy(rng.randf_range(0.2, 0.5), 0.05, porcelain if k % 3 else cobalt, _at(Vector3(rng.randf_range(-44, -20), 0.04, rng.randf_range(-14, 6)), rng.randf() * TAU), -1.0, 8)


func _dining(g0: Node) -> void:
	var g := _group("Dining", g0)
	_finish(Rect2(-HX, WZ, HX - FX, HS - WZ), [], 0.0, boards)
	_vbox("DiningCeil", -HX, -FX, UP - UT - 0.08, UP - UT, WZ, HS, plaster, g)
	# The long table, the fallen freezer door at its west end and a table
	# leaf at its east end: low ramps up onto it.
	_blk("Table", -37.0, -27.0, 0.0, 1.5, 17.0, 23.0, wood, g, "wood")
	_vis(-37.2, -26.8, 1.5, 1.56, 16.8, 23.2, _mat(Color(0.85, 0.82, 0.74), 0.9))
	_kicker("FreezerDoor", Vector3(-41.0, 0, 20.0), -PI * 0.5, 4.0, 6.0, 1.5, enamel, g, 0.0, "metal")
	_kicker("TableLeaf", Vector3(-23.0, 0, 20.0), PI * 0.5, 4.0, 6.0, 1.5, wood, g, 0.0, "wood")
	for k in 5:
		var x := -36.0 + k * 2.2
		_cy(0.45, 0.04, porcelain, _at(Vector3(x, 1.6, 18.2)), -1.0, 12)
		_cy(0.45, 0.04, porcelain, _at(Vector3(x, 1.6, 21.8)), -1.0, 12)
		_cy(0.28, 0.05, cobalt, _at(Vector3(x, 1.63, 18.2)), -1.0, 12)
		_cy(0.28, 0.05, cobalt, _at(Vector3(x, 1.63, 21.8)), -1.0, 12)
	# Chairs round it (they go flying).
	for k in 5:
		var x := -36.0 + k * 2.2
		for s: float in [-1.0, 1.0]:
			_chair(Vector3(x, 0, 20.0 + s * 3.7), (0.0 if s > 0.0 else PI) + rng.randf_range(-0.2, 0.2), g)
	# The icebox in the corner (its door is the ramp), the china cabinet.
	_blk("Icebox", -26.0, -16.4, 0.0, 5.0, WZ + 0.4, 11.5, enamel, g, "metal")
	_vis(-25.8, -16.6, 4.6, 4.7, 11.5, 11.6, trim)
	_blk("ChinaCabinet", -HX, -48.0, 0.0, 6.5, 12.0, 28.0, wood, g, "wood")
	for k in 3:
		var y := 2.0 + k * 1.5
		_vis(-48.1, -47.95, y - 0.05, y, 12.3, 27.7, trim_dark)
		for j in 7:
			var z := 13.2 + j * 2.1
			_cy(0.55, 0.05, porcelain, Transform3D(Basis(Vector3.FORWARD, PI * 0.5) * Basis(Vector3.RIGHT, 0.15), Vector3(-48.1, y + 0.55, z)), -1.0, 14)
			_cy(0.35, 0.06, cobalt, Transform3D(Basis(Vector3.FORWARD, PI * 0.5) * Basis(Vector3.RIGHT, 0.15), Vector3(-48.05, y + 0.55, z)), -1.0, 12)
	_vis(-48.02, -47.95, 0.2, 6.3, 12.0, 28.0, _mat(Color(0.6, 0.7, 0.75, 0.25), 0.05, 0.2))
	# Candelabra on the table, a portrait, the bay window's broken sash.
	for x: float in [-34.0, -30.0]:
		_cy(0.25, 0.1, gold, _at(Vector3(x, 1.56, 20.0)), -1.0, 8)
		_beam(Vector3(x, 1.6, 20.0), Vector3(x, 2.5, 20.0), 0.06, gold, 5)
		for k in 3:
			var p := Vector3(x + (k - 1) * 0.45, 2.5, 20.0)
			_beam(p, p + Vector3.UP * 0.35, 0.05, white, 5)
			_ball(0.08, _glow(Color(1.0, 0.75, 0.35), 4.0), _at(p + Vector3.UP * 0.45), 5)
	_painting(Vector3(-32.0, 4.6, HS - 0.45), Vector3(0, 0, -1), Vector2(4.2, 3.0))
	_painting(Vector3(-FX - 0.45, 4.6, 20.0), Vector3(-1, 0, 0), Vector2(3.0, 3.8))
	_lanterns(Vector3(-HX + 1, 7.4, 14.0), Vector3(-FX - 1, 7.4, 26.0), 1.0, 2.6)
	_scorch(Vector3(-40.0, 6.8, HS - 0.06), Vector3(0, 0, -1), 8.0, 3.0)
	for k in 6:
		_bx(Vector3(rng.randf_range(0.4, 1.1), 0.04, rng.randf_range(0.3, 0.8)), glass, _at(Vector3(rng.randf_range(-41, -27), 0.05, rng.randf_range(28, 31)), rng.randf() * TAU))
	# Where the weak floor overhead drops you: debris on the tabletop.
	for k in 5:
		_bx(Vector3(rng.randf_range(1.0, 2.2), 0.14, 0.35), charred, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(-28.0 + rng.randf_range(-2.5, 2.5), 1.58, 22.0 + rng.randf_range(-1.0, 0.8))))


# ================================================================ the cellar
func _cellar(g0: Node) -> void:
	var g := _group("Cellar", g0)
	_floor("CellarFloor", Rect2(-50, -25, 34.4, 33.4), BASE, cellar_m, g, "concrete", 1.0)
	# Brick walls up to the kitchen floor (the coal chute's way out west).
	var top := -1.0
	_wall("CellarW", false, -HX - 0.5, HN - 1.0, WZ + 0.4, BASE, top, 1.0, [[CHUTE.position.y, CHUTE.end.y, BASE, top]], brick, brick, g)
	_wall("CellarN", true, HN - 0.5, -HX - 1.0, -FX + 0.4, BASE, top, 1.0, [], brick, brick, g)
	_wall("CellarE", false, -FX, HN - 1.0, WZ + 0.4, BASE, top, 0.8, [], brick, brick, g)
	_wall("CellarS", true, WZ, -HX - 1.0, -FX + 0.4, BASE, top, 0.8, [], brick, brick, g)
	# The ceiling: boards and joists (the stair well open).
	_finish(Rect2(-HX, HN, HX - FX, WZ - HN), [WELL], top - 0.12, boards, 0.1)
	for k in 9:
		var x := -46.0 + k * 3.6
		_vis(x - 0.25, x + 0.25, top - 0.7, top - 0.12, -16.0, WZ, wood)
	# The servants' stair down (stone treads).
	_pblock("ServantsStair", WELL.position.x, WELL.end.x, WELL.position.y, WELL.end.y, BASE, BASE, 0.0, BASE, 0.0, stone, g, "concrete")
	var n := 22
	for k in n:
		var u := (k + 0.5) / float(n)
		var x := WELL.position.x + WELL.size.x * u
		_vis(x - 0.08, x + 0.08, BASE + 8.0 * u - 0.05, BASE + 8.0 * u + 0.06, WELL.position.y + 0.2, WELL.end.y - 0.2, trim_dark)
	# The boiler (pinned in the corner past the stair's top): it hisses,
	# smokes and glows when a car comes near, then bursts.
	_cblk("Boiler", WELL.end.x, -FX - 0.4, BASE, BASE + 6.0, HN, -16.6, g, "metal")
	_cy(3.2, 5.6, rust, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(-21.0, BASE + 3.2, -20.3)), -1.0, 20)
	for s: float in [-1.0, 1.0]:
		_cy(3.35, 0.3, iron, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(-21.0 + s * 2.6, BASE + 3.2, -20.3)), -1.0, 20)
	_vis(-23.0, -19.0, BASE + 0.8, BASE + 2.6, -16.9, -16.7, _glow(Color(1.0, 0.4, 0.1), 1.8))
	_vis(-23.2, -18.8, BASE + 0.6, BASE + 2.8, -16.75, -16.6, iron)
	_cy(0.6, 0.1, porcelain, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-19.5, BASE + 4.4, -16.85)), -1.0, 12)
	_beam(Vector3(-21.0, BASE + 6.4, -20.3), Vector3(-21.0, -1.2, -20.3), 0.5, rust)
	_beam(Vector3(-24.0, BASE + 4.0, -17.0), Vector3(-30.0, -1.6, -17.0), 0.25, copper)
	var bl := Node3D.new()
	bl.name = "BoilerBlast"
	bl.set_script(load("res://scripts/battle/battle_blast.gd"))
	bl.set("kind", "car")
	bl.set("trigger", 6.5)
	bl.set("radius", 8.0)
	bl.set("damage", 22.0)
	bl.set("knock", 11.0)
	bl.set("warn", 2.0)
	bl.set("rearm", 28.0)
	bl.position = Vector3(-21.0, BASE, -15.0)
	_own(bl, g)
	# The flooded pockets (shallow; weapons jam in them).
	for r: Rect2 in [Rect2(-46, -14, 10, 7), Rect2(-27, -10, 10, 7)]:
		_vis(r.position.x, r.end.x, BASE, BASE + 0.08, r.position.y, r.end.y, water_m)
		_hazard("Flood", "jam", Vector3(r.get_center().x, BASE + 1.0, r.get_center().y), Vector3(r.size.x * 0.5, 1.2, r.size.y * 0.5), g)
		for k in 4:
			_bx(Vector3(0.5, 0.06, 0.5), _mat(Color(0.25, 0.3, 0.28, 0.6), 0.3), _at(Vector3(r.position.x + rng.randf() * r.size.x, BASE + 0.09, r.position.y + rng.randf() * r.size.y), rng.randf() * TAU))
	# Bottle racks (free-standing, room all round) and the dry shelf.
	for rk: Rect2 in [Rect2(-38, -4, 10, 1.2), Rect2(-24.5, 3, 8.1, 1.2)]:
		_blk("BottleRack", rk.position.x, rk.end.x, BASE, BASE + 3.4, rk.position.y, rk.end.y, wood, g, "wood")
		var bt: Array = []
		var bc: Array = []
		for row in 5:
			for k in int(rk.size.x / 0.45):
				for s: float in [-1.0, 1.0]:
					bt.append(Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(0.16, 0.5, 0.16)), Vector3(rk.position.x + 0.25 + k * 0.45, BASE + 0.45 + row * 0.62, rk.get_center().y + s * 0.62)))
					bc.append(Color(0.1, 0.25, 0.12) if rng.randf() < 0.6 else Color(0.3, 0.1, 0.12))
		_scatter("Bottles", _cyl(1.0, 1.0, -1.0, 6), _vertex_color_mat(0.25), bt, bc, g)
	var shelf := PackedVector3Array([
		Vector3(-HX, BASE, 2.0), Vector3(-41.0, BASE, 2.0), Vector3(-HX, BASE, WZ - 0.4), Vector3(-41.0, BASE, WZ - 0.4),
		Vector3(-HX, BASE + 0.6, 3.2), Vector3(-42.2, BASE + 0.6, 3.2), Vector3(-HX, BASE + 0.6, WZ - 0.4), Vector3(-42.2, BASE + 0.6, WZ - 0.4)])
	_hull_body("DryShelf", shelf, Transform3D.IDENTITY, stone, g, "concrete")
	_pblock("DryShelfE", -42.2, -41.0, 3.2, WZ - 0.4, BASE, BASE + 0.6, BASE, BASE + 0.6, BASE, stone, g)
	for k in 6:
		_vis(-HX + 0.2, -HX + 1.0, BASE + 0.6, BASE + 1.6, 3.6 + k * 0.7, 4.1 + k * 0.7, wood)
	# A brick pier holding up the floor, a lantern, the drips.
	_blk("Pier", -32.0, -30.4, BASE, top, -12.0, -10.4, brick, g)
	for p: Vector3 in [Vector3(-40, -1.4, -6), Vector3(-24, -1.4, 0), Vector3(-44, -1.4, 4)]:
		_beam(p, p + Vector3.DOWN * 0.6, 0.02, black, 4)
		_ball(0.25, _glow(Color(1.0, 0.72, 0.4), 4.0), _at(p + Vector3.DOWN * 0.8), 6)
	_sfx_loop("Drips", "res://assets/sfx/drips_loop.wav", Vector3(-32, -4, -6), -10.0, 6.0, g)
	_sfx_loop("BoilerHum", "res://assets/sfx/hum_loop.wav", Vector3(-21, -5, -18), -16.0, 4.0, g)


func _chute(g0: Node) -> void:
	var g := _group("CoalChute", g0)
	var c := CHUTE
	# The ramp up from the cellar (x -49, y -8) to the yard (x -73, y 0).
	_pblock("Chute", c.position.x, c.end.x, c.position.y, c.end.y, BASE, 0.0, BASE, 0.0, BASE, cellar_m, g, "concrete")
	var coal := _mat(Color(0.06, 0.06, 0.07), 0.7, 0.2)
	var lumps: Array = []
	for k in 60:
		var x := rng.randf_range(c.position.x + 1, c.end.x - 1)
		var y := BASE + 8.0 * (c.end.x - x) / c.size.x
		var z := c.position.y + 0.6 if k % 2 == 0 else c.end.y - 0.6
		lumps.append(Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf(), rng.randf())) * Basis.from_scale(Vector3.ONE * rng.randf_range(0.3, 0.7)), Vector3(x, y + 0.2, z + rng.randf_range(-0.4, 0.4))))
	_scatter("Coal", _box(Vector3.ONE), coal, lumps, [], g)
	# Its brick sides (a low parapet above the yard), the bunker over its
	# covered end against the house.
	for z: float in [c.position.y - 0.5, c.end.y + 0.5]:
		_wall("ChuteSide", true, z, c.position.x - 1.0, -50.0, BASE, 1.2, 1.0, [], brick, brick, g)
		_vis(c.position.x - 1.1, -54.9, 1.2, 1.45, z - 0.6, z + 0.6, stone)
	_blk("CoalBunker", -55.0, -50.0, -1.0, 2.5, c.position.y - 1.0, c.end.y + 1.0, brick, g)
	_vis(-55.2, -49.8, 2.5, 2.8, c.position.y - 1.2, c.end.y + 1.2, stone)
	# The iron hatch flung open at the top, a broken coal cart.
	_bx(Vector3(0.2, 4.0, c.size.y - 1.0), rust, Transform3D(Basis(Vector3.BACK, -0.5), Vector3(c.position.x - 1.6, 1.6, c.get_center().y)))
	_bx(Vector3(3.0, 1.6, 2.2), rust, Transform3D(Basis.from_euler(Vector3(0.1, 0.4, 0.5)), Vector3(-66.0, BASE + 8.0 * (c.end.x + 66.0) / c.size.x + 0.6, c.end.y - 1.8)))
	_sign("COAL", Vector3(-55.6, 1.8, c.get_center().y), Vector3(-1, 0, 0), 80, Color(0.9, 0.85, 0.75), g)


# ================================================================ the east wing
func _library(g0: Node) -> void:
	var g := _group("Library", g0)
	_finish(Rect2(FX, HN, HX - FX, WZ - HN), [], 0.0, boards)
	_vis(22.0, 44.0, 0.06, 0.09, -14.0, 2.0, _mat(Color(0.3, 0.12, 0.1), 0.95))
	_vbox("LibraryCeil", FX, HX, UP - UT - 0.08, UP - UT, HN, WZ, plaster, g)
	_wall("WingSplitE", true, WZ, FX, HX, 0.0, UP - UT, 0.8, [[20.0, 40.0, 0.0, 6.8]], paper_blue, paper_sage, g, 2.4, 2.4)
	# Tall shelving along the north and east walls (pinned to them), books.
	_blk("ShelvesN", PASS.end.x + 1.0, HX, 0.0, 7.6, HN, HN + 1.6, wood, g, "wood")
	_blk("ShelvesE", HX - 1.6, HX, 0.0, 7.6, HN + 1.6, WZ - 0.4, wood, g, "wood")
	var books: Array = []
	var bcol: Array = []
	for row in 6:
		var y := 0.6 + row * 1.15
		var x := PASS.end.x + 1.3
		while x < HX - 1.8:
			var w := rng.randf_range(0.18, 0.35)
			var h := rng.randf_range(0.7, 1.0)
			if rng.randf() > 0.08:
				books.append(Transform3D(Basis.from_scale(Vector3(w, h, 1.2)), Vector3(x, y + h * 0.5, HN + 0.95)))
				bcol.append(Color.from_hsv(rng.randf_range(0.0, 0.12) if rng.randf() < 0.7 else rng.randf_range(0.3, 0.65), rng.randf_range(0.35, 0.7), rng.randf_range(0.2, 0.55)))
			x += w + 0.02
		var z := HN + 1.9
		while z < WZ - 0.7:
			var w := rng.randf_range(0.18, 0.35)
			var h := rng.randf_range(0.7, 1.0)
			if rng.randf() > 0.08:
				books.append(Transform3D(Basis.from_scale(Vector3(1.2, h, w)), Vector3(HX - 0.95, y + h * 0.5, z)))
				bcol.append(Color.from_hsv(rng.randf_range(0.0, 0.12) if rng.randf() < 0.7 else rng.randf_range(0.3, 0.65), rng.randf_range(0.35, 0.7), rng.randf_range(0.2, 0.55)))
			z += w + 0.02
		_vis(PASS.end.x + 1.0, HX - 1.6, y - 0.08, y, HN + 1.55, HN + 1.7, wood)
		_vis(HX - 1.7, HX - 1.55, y - 0.08, y, HN + 1.6, WZ - 0.4, wood)
	_scatter("Books", _box(Vector3.ONE), _vertex_color_mat(0.8), books, bcol, g)
	# The brass rail the ladder rides on, and the rolling ladder itself
	# (an obstacle trundling along the east shelves between its stops).
	_beam(Vector3(HX - 1.9, 6.8, HN + 2.0), Vector3(HX - 1.9, 6.8, WZ - 0.8), 0.07, gold)
	for z: float in [HN + 1.6, WZ - 1.2]:
		_vis(HX - 2.3, HX - 1.6, 0.0, 1.0, z - 0.3, z + 0.3, gold)
	var mv := Node3D.new()
	mv.name = "RollingLadder"
	mv.set_script(load("res://scripts/mover.gd"))
	mv.set("from", Vector3(HX - 2.5, 0, HN + 2.4))
	mv.set("to", Vector3(HX - 2.5, 0, WZ - 1.2))
	mv.set("speed", 3.0)
	mv.set("pause", 2.0)
	mv.set("radius", 1.4)
	var lad := AnimatableBody3D.new()
	lad.name = "Ladder"
	lad.position = Vector3(HX - 2.5, 0, HN + 2.4)
	var lcs := CollisionShape3D.new()
	var lbx := BoxShape3D.new()
	lbx.size = Vector3(2.0, 6.5, 1.6)
	lcs.shape = lbx
	lcs.position.y = 3.25
	lad.add_child(lcs)
	for s: float in [-1.0, 1.0]:
		lad.add_child(_mi("Rail", _box(Vector3(0.18, 7.0, 0.18)), wood, _at(Vector3(s * 0.85, 3.5, 0))))
		lad.add_child(_mi("Wheel", _cyl(0.22, 0.12, -1.0, 10), gold, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(s * 0.85, 0.22, 0))))
	for k in 9:
		lad.add_child(_mi("Rung", _box(Vector3(1.7, 0.1, 0.22)), wood, _at(Vector3(0, 0.6 + k * 0.72, 0))))
	lad.add_child(_mi("Hook", _box(Vector3(1.9, 0.2, 0.2)), gold, _at(Vector3(0, 6.9, 0))))
	mv.add_child(lad)
	_own(mv, g)
	_sfx_loop("LadderRoll", "res://assets/sfx/wood_roll_loop.wav", Vector3.ZERO, -14.0, 4.0, lad)
	# The desk in its recess in the north shelving (the weapon crate in
	# front of it), its green lamp.
	_blk("Desk", 31.0, 37.0, 0.0, 1.7, HN + 1.6, HN + 4.4, wood, g, "wood")
	_vis(33.6, 34.4, 1.7, 2.3, HN + 2.6, HN + 3.2, gold)
	_cy(0.45, 0.35, _glow(Color(0.35, 0.9, 0.5), 1.4), _at(Vector3(34.0, 2.45, HN + 2.9)), 0.3, 10)
	for k in 5:
		_bx(Vector3(0.6, 0.03, 0.8), white, _at(Vector3(32.0 + k * 0.7, 1.72, HN + 3.0), rng.randf_range(-0.5, 0.5)))
	# The tall-ship model on its plinth (the China trade: three masts, sails).
	_blk("ShipPlinth", 29.0, 38.0, 0.0, 1.4, -8.5, -5.5, wood, g, "wood")
	var hull_pts := PackedVector3Array([Vector3(-4.0, 0, -0.5), Vector3(4.0, 0, -0.5), Vector3(-4.0, 0, 0.5), Vector3(4.0, 0, 0.5),
		Vector3(-4.6, 1.4, -1.1), Vector3(4.8, 1.6, -0.9), Vector3(-4.6, 1.4, 1.1), Vector3(4.8, 1.6, 0.9), Vector3(5.6, 1.7, 0)])
	parts.part(_hull_mesh(hull_pts), _mat(Color(0.22, 0.12, 0.07), 0.6), _at(Vector3(33.5, 1.5, -7.0)))
	_vis(29.0, 38.4, 2.9, 3.05, -8.0, -6.0, gold)
	for k in 3:
		var mx := 30.5 + k * 3.0
		_beam(Vector3(mx, 2.9, -7.0), Vector3(mx, 7.6 - absf(k - 1) * 0.6, -7.0), 0.07, trim_dark)
		for j in 3:
			var y := 3.8 + j * 1.15
			_bx(Vector3(0.06, 1.0, 2.6 - j * 0.5), _mat(Color(0.9, 0.86, 0.76), 0.9), Transform3D(Basis(Vector3.UP, 0.15), Vector3(mx, y, -7.0)))
	_beam(Vector3(37.6, 3.0, -7.0), Vector3(39.6, 4.2, -7.0), 0.05, trim_dark)
	# A globe, overturned reading chairs, a fallen lamp.
	_col_cyl("Globe", 1.0, 2.2, Vector3(24.0, 1.1, 2.0), g, "wood")
	_cy(0.9, 0.3, wood, _at(Vector3(24.0, 0.15, 2.0)), 0.5, 10)
	_ball(1.0, _mat(Color(0.55, 0.45, 0.28), 0.5), _at(Vector3(24.0, 1.9, 2.0)), 16)
	_cy(1.15, 0.08, gold, Transform3D(Basis(Vector3.BACK, 0.4) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(24.0, 1.9, 2.0)), -1.0, 18)
	for p: Vector3 in [Vector3(26, 0, -21), Vector3(42, 0, 6.5)]:
		_prop("box", p, Vector3(1.8, 1.8, 1.8), Color(0.4, 0.14, 0.1), g, rng.randf() * TAU)
	_painting(Vector3(FX + 0.45, 4.6, -18.0), Vector3(1, 0, 0), Vector2(2.6, 3.2))
	_lanterns(Vector3(FX + 1, 7.4, -18.0), Vector3(HX - 2, 7.4, 2.0), 1.0, 2.6)
	# Where the weak floor above drops you: a ring of fallen boards.
	for k in 6:
		var a := TAU * k / 6.0
		_bx(Vector3(2.0, 0.14, 0.35), charred, Transform3D(Basis(Vector3.UP, a + 0.5), Vector3(34.0 + cos(a) * 2.6, 0.1, -2.0 + sin(a) * 2.6)))


func _parlor(g0: Node) -> void:
	var g := _group("Parlor", g0)
	_finish(Rect2(FX, WZ, HX - FX, HS - WZ), [], 0.0, boards)
	_vis(20.0, 42.0, 0.06, 0.09, 12.0, 29.0, _mat(Color(0.14, 0.2, 0.36), 0.95))
	_vbox("ParlorCeil", FX, HX, UP - UT - 0.08, UP - UT, WZ, HS, plaster, g)
	# The fireplace recess on the east wall (the east parlor spawn): the
	# chimney breast, its cheeks, the mantel, embers in the grate.
	for zz: Vector2 in [Vector2(WZ + 0.4, 10.2), Vector2(17.8, 18.6)]:
		_blk("Inglenook", 43.5, HX, 0.0, 3.2, zz.x, zz.y, brick, g)
		_vis(43.3, HX, 3.2, 3.5, zz.x - 0.2, zz.y + 0.2, trim_dark)
	_vis(HX - 1.2, HX, 0.0, UP - UT, 10.6, 17.4, brick)
	_vis(HX - 1.8, HX - 1.2, 4.0, 4.4, 10.4, 17.6, trim_dark)
	_vis(HX - 1.3, HX - 1.2, 0.2, 2.6, 12.2, 15.8, _mat(Color(0.03, 0.03, 0.03), 1.0))
	_vis(HX - 1.6, HX - 1.25, 0.15, 0.6, 12.6, 15.4, _glow(Color(1.0, 0.35, 0.08), 2.0))
	for k in 5:
		_vase(Vector3(HX - 1.5, 4.4, 11.0 + k * 1.5), 0.32)
	_vis(HX - 1.25, HX - 1.15, 5.0, 7.6, 11.5, 16.5, _mat(Color(0.5, 0.55, 0.6, 0.6), 0.05, 0.6))
	# The grand piano (lid propped), sofas, armchairs that go flying.
	_blk("Piano", 22.0, 28.0, 0.0, 1.9, 17.0, 21.0, black, g, "wood")
	_bx(Vector3(5.6, 0.08, 3.6), black, Transform3D(Basis(Vector3.BACK, 0.5), Vector3(25.6, 3.2, 19.0)))
	_vis(21.6, 22.0, 1.0, 1.2, 17.4, 20.6, white)
	_blk("SofaA", 34.0, 38.0, 0.0, 1.3, 14.0, 18.0, _mat(Color(0.2, 0.28, 0.5), 0.9), g, "wood")
	_blk("SofaB", 18.0, 22.0, 0.0, 1.3, 26.0, 30.0, _mat(Color(0.2, 0.28, 0.5), 0.9), g, "wood")
	for p: Vector3 in [Vector3(21, 0, 12), Vector3(44, 0, 27.5)]:
		_prop("box", p, Vector3(1.8, 1.8, 1.8), Color(0.22, 0.3, 0.52), g, rng.randf() * TAU)
	# The porcelain cabinet on the south wall (the exhibit's blue-and-white).
	_blk("PorcelainCase", 36.0, 46.0, 0.0, 5.0, HS - 1.6, HS, wood, g, "wood")
	for k in 4:
		for j in 2:
			_vase(Vector3(37.2 + k * 2.5, 0.4 + j * 2.4, HS - 0.8), 0.7)
	_vis(36.0, 46.0, 0.2, 4.8, HS - 1.65, HS - 1.6, _mat(Color(0.6, 0.7, 0.75, 0.25), 0.05, 0.2))
	# The live wire: the chandelier cable down from the broken ceiling,
	# sparking.
	_tube("LiveWire", [Vector3(35.5, UP - UT, 23), Vector3(35.9, 5.0, 23.3), Vector3(35.1, 1.4, 22.8), Vector3(34.1, 0.1, 22.0), Vector3(32.9, 0.1, 21.6)], 0.08, black, g)
	_hazard("LiveWire", "damage", Vector3(34.5, 0.8, 22.2), Vector3(1.6, 0.9, 1.6), g, {"dps": 16.0, "pulse_on": 0.8, "pulse_off": 1.6, "fx": "sparks"})
	_vis(32.5, 36.5, UP - UT - 0.1, UP - UT - 0.05, 21.0, 25.0, black)
	_painting(Vector3(FX + 0.45, 4.6, 18.0), Vector3(1, 0, 0), Vector2(3.2, 4.0))
	_lanterns(Vector3(FX + 1, 7.4, 26.0), Vector3(HX - 2, 7.4, 12.0), 1.0, 2.6)
	_scorch(Vector3(30.0, 7.0, HS - 0.06), Vector3(0, 0, -1), 10.0, 2.2)
	# The weak floor above lands here: fallen boards by the case.
	for k in 5:
		_bx(Vector3(rng.randf_range(1.0, 2.2), 0.14, 0.35), charred, _at(Vector3(40.0 + rng.randf_range(-2.5, 2.5), 0.1, 24.0 + rng.randf_range(-2.5, 2.0)), rng.randf() * TAU))


# ================================================================ upstairs
func _upstairs(g0: Node) -> void:
	var g := _group("Upstairs", g0)
	# The bedrooms' floors over the wings (the weak patches cut out: their
	# boards are the heitmann_floor nodes below).
	var holes_w: Array = []
	var holes_e: Array = []
	for w: Vector3 in WEAK:
		var r := Rect2(w.x - WEAK_S * 0.5, w.z - WEAK_S * 0.5, WEAK_S, WEAK_S)
		if w.x < 0.0:
			holes_w.append(r)
		else:
			holes_e.append(r)
	_floor_minus("BedroomW", Rect2(-HX, -14.0, HX - FX, HS + 14.0), holes_w, UP, boards, g, "wood", UT)
	_floor_minus("BedroomE", Rect2(FX, -14.0, HX - FX, HS + 14.0), holes_e, UP, boards, g, "wood", UT)
	# The hallway walls (two wide doors into each bedroom).
	_wall("HallWallW", true, -14.0, -HX, -FX, UP, TOP2, 0.6, [[-44.0, -24.0, UP, UP + 6.5]], paper_sage, paper_sage, g, 0.0, 0.0)
	_wall("HallWallE", true, -14.0, FX, HX, UP, TOP2, 0.6, [[24.0, 44.0, UP, UP + 6.5]], paper_sage, paper_sage, g, 0.0, 0.0)
	_finish(Rect2(-HX, HN, HX * 2.0, 10.0), [Rect2(-FX, HN, FX * 2.0, 10.0)], UP, _mat(Color(0.38, 0.06, 0.07), 0.95), 0.04)
	_vis(-FX, FX, UP, UP + 0.04, HN + 2.0, -16.0, carpet)
	for x: float in [-40.0, -32.5, 32.5, 40.0]:
		_painting(Vector3(x, UP + 4.2, HN + 0.45), Vector3(0, 0, 1), Vector2(2.6, 3.0))
	# Charred patches, scorched walls, the weak patches.
	for k in 22:
		var x := rng.randf_range(-47, 47)
		if absf(x) < FX + 1.0:
			continue
		var z := rng.randf_range(-12, 30)
		if x < -34.0 and z > 19.0:
			continue
		_cy(rng.randf_range(1.0, 3.0), 0.03, charred, _at(Vector3(x, UP + 0.02, z)), -1.0, 10)
	for k in 10:
		var s := -1.0 if k % 2 == 0 else 1.0
		_scorch(Vector3(s * rng.randf_range(20, 46), UP + rng.randf_range(2.5, 6.0), HS - 0.06), Vector3(0, 0, -1), rng.randf_range(3, 6), rng.randf_range(2, 5))
	var i := 0
	for w: Vector3 in WEAK:
		_weak_floor("WeakFloor%d" % i, w, g)
		i += 1
	# The west bedroom: the tiled bathroom (two clawfoot tubs), the burned
	# bed, an armoire, a smouldering heap.
	_finish(Rect2(-HX, 21.0, 13.0, HS - 21.0), [], UP, tiles, 0.04)
	for x: float in [-46.0, -40.0]:
		_blk("Tub", x - 1.9, x + 1.9, UP, UP + 1.5, 28.5, 30.4, enamel, g, "metal")
		_vis(x - 1.6, x + 1.6, UP + 1.45, UP + 1.52, 28.8, 30.1, _mat(Color(0.2, 0.22, 0.2), 0.4))
		for s: float in [-1.0, 1.0]:
			_cy(0.2, 0.4, gold, _at(Vector3(x + s * 1.5, UP + 0.2, 29.45)), 0.12, 6)
	_blk("BedW", -HX, -43.0, UP, UP + 1.6, -13.7, -5.0, charred, g, "wood")
	_vis(-HX, -48.4, UP, UP + 4.2, -13.7, -5.0, charred)
	for z: float in [-13.4, -5.3]:
		_cy(0.18, 4.6, charred, _at(Vector3(-43.3, UP + 2.3, z)), -1.0, 6)
	_blk("ArmoireW", -26.0, -21.0, UP, UP + 6.2, HS - 2.0, HS, wood, g, "wood")
	_vis(-23.6, -23.4, UP + 0.4, UP + 5.8, HS - 2.05, HS - 1.95, gold)
	_smoulder("SmoulderW", Vector3(-38.0, UP, 10.0), g)
	# The master bedroom: the four-poster against the east wall, a dresser,
	# an armoire, a smouldering heap, the perch over the foyer.
	_blk("BedE", 43.0, HX, UP, UP + 1.6, 2.0, 10.0, _mat(Color(0.5, 0.12, 0.12), 0.9), g, "wood")
	for x: float in [43.2, 48.6]:
		for z: float in [2.2, 9.8]:
			_cy(0.2, 5.5, wood, _at(Vector3(x, UP + 2.75, z)), -1.0, 6)
	_bx(Vector3(6.0, 0.1, 8.0), _mat(Color(0.55, 0.12, 0.1), 0.9), Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(46.0, UP + 5.4, 6.0)))
	_blk("ArmoireE", HX - 2.0, HX, UP, UP + 6.2, -12.0, -8.0, wood, g, "wood")
	_blk("Dresser", 26.0, 32.0, UP, UP + 2.4, HS - 1.6, HS, wood, g, "wood")
	_vis(27.0, 31.0, UP + 2.4, UP + 5.6, HS - 0.4, HS - 0.2, _mat(Color(0.5, 0.55, 0.6, 0.6), 0.05, 0.6))
	_smoulder("SmoulderE", Vector3(24.0, UP, 27.0), g)
	_lanterns(Vector3(FX + 1, UP + 6.5, 4.0), Vector3(FX + 1, UP + 6.5, 22.0), 1.0, 2.4)
	_lanterns(Vector3(-HX + 1, UP + 6.5, -12.0), Vector3(-FX - 1, UP + 6.5, -12.0), 1.0, 2.8)
	_lanterns(Vector3(FX + 1, UP + 6.5, -12.0), Vector3(HX - 1, UP + 6.5, -12.0), 1.0, 2.8)


## A weak patch of upstairs floor (scripts/battle/heitmann_floor.gd):
## scorched boards with glowing cracks; it creaks, sags and drops you
## through to the room below.
func _weak_floor(node_name: String, at: Vector3, parent: Node) -> void:
	var wf := Node3D.new()
	wf.name = node_name
	wf.set_script(load("res://scripts/battle/heitmann_floor.gd"))
	wf.set("size", Vector2(WEAK_S, WEAK_S))
	wf.set("warn", 1.3)
	wf.set("rearm", 20.0)
	wf.set("damage", 8.0)
	wf.position = at
	var sb := StaticBody3D.new()
	sb.name = "Boards"
	sb.set_meta("surface", "wood")
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(WEAK_S, UT, WEAK_S)
	cs.shape = bs
	cs.position.y = -UT * 0.5
	sb.add_child(cs)
	sb.add_child(_mi("Boards", _box(Vector3(WEAK_S, UT, WEAK_S)), charred, _at(Vector3(0, -UT * 0.5, 0))))
	var ember := _glow(Color(1.0, 0.4, 0.1), 1.8)
	for k in 7:
		sb.add_child(_mi("Crack", _box(Vector3(rng.randf_range(1.5, 4.0), 0.03, 0.08)), ember, Transform3D(Basis(Vector3.UP, rng.randf() * PI), Vector3(rng.randf_range(-2.5, 2.5), 0.01, rng.randf_range(-2.5, 2.5)))))
	wf.add_child(sb)
	_own(wf, parent)
	# A scorched rim round it on the sound floor (the mark you learn).
	for s: float in [-1.0, 1.0]:
		_vis(at.x - WEAK_S * 0.5 - 0.3, at.x + WEAK_S * 0.5 + 0.3, UP, UP + 0.03, at.z + s * (WEAK_S * 0.5 + 0.15) - 0.15, at.z + s * (WEAK_S * 0.5 + 0.15) + 0.15, _mat(Color(0.08, 0.05, 0.03), 1.0))
		_vis(at.x + s * (WEAK_S * 0.5 + 0.15) - 0.15, at.x + s * (WEAK_S * 0.5 + 0.15) + 0.15, UP, UP + 0.03, at.z - WEAK_S * 0.5, at.z + WEAK_S * 0.5, _mat(Color(0.08, 0.05, 0.03), 1.0))
	_sfx_loop(node_name + "Creak", "res://assets/sfx/creak_loop.wav", at + Vector3.UP * 0.5, -18.0, 4.0, parent)


# ================================================================ the roof
func _roof(g0: Node) -> void:
	var g := _group("Roof", g0)
	# Burned out: the charred rafters and ridge beams over both wings, a few
	# slate sections left at the gable ends, the gable walls, chimneys.
	var ridge := 25.5
	var zc := (HN + HS) * 0.5
	var half := (HS - HN) * 0.5 + 1.4
	for s: float in [-1.0, 1.0]:
		var xa := -HX - 1.0 if s < 0.0 else FX + 0.4
		var xb := -FX - 0.4 if s < 0.0 else HX + 1.0
		_beam(Vector3(xa, ridge, zc), Vector3(xb, ridge, zc), 0.35, charred)
		var x := xa + 0.4
		while x < xb:
			var burnt := rng.randf() < 0.3
			for side: float in [-1.0, 1.0]:
				var e := Vector3(x, TOP2, zc + side * half)
				var r := Vector3(x, ridge, zc)
				if burnt:
					r = e.lerp(r, rng.randf_range(0.35, 0.7))
				_beam(e, r, 0.22, charred, 5)
			x += 2.6
		# The surviving slate at the outer gable end (jagged burned edge).
		var x0 := -HX - 1.4 if s < 0.0 else HX - 10.0
		var x1 := -HX + 10.0 if s < 0.0 else HX + 1.4
		var ang := atan2(ridge - TOP2, half)
		var sl := sqrt(half * half + (ridge - TOP2) * (ridge - TOP2))
		var edge := x1 if s < 0.0 else x0
		for side: float in [-1.0, 1.0]:
			var b := Basis(Vector3.RIGHT, side * ang)
			_own(_mi("Slate", _box(Vector3(x1 - x0, 0.3, sl)), slate, Transform3D(b, Vector3((x0 + x1) * 0.5, (TOP2 + ridge) * 0.5 + 0.2, zc + side * half * 0.5))), g)
			for k in 6:
				var t := rng.randf_range(0.08, 0.92)
				var p := Vector3(edge - s * rng.randf_range(0.4, 2.4), TOP2 + (ridge - TOP2) * (1.0 - t) + 0.2, zc + side * half * t)
				_bx(Vector3(rng.randf_range(1.0, 2.6), 0.3, rng.randf_range(1.5, 3.5)), slate, Transform3D(b, p))
		# The gable wall (a triangle of clapboard, a round attic window).
		var gx := -HX - 0.5 if s < 0.0 else HX + 0.5
		var tri := PackedVector3Array([Vector3(gx - 0.5, TOP2, HN - 1.0), Vector3(gx + 0.5, TOP2, HN - 1.0), Vector3(gx - 0.5, TOP2, HS + 1.0), Vector3(gx + 0.5, TOP2, HS + 1.0),
			Vector3(gx - 0.5, ridge, zc), Vector3(gx + 0.5, ridge, zc)])
		_own(_mi("Gable", _hull_mesh(tri), clap), g)
		var tm := TorusMesh.new()
		tm.inner_radius = 1.0
		tm.outer_radius = 1.4
		parts.part(tm, trim, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(gx + s * 0.55, TOP2 + 3.5, zc)))
		_cy(1.05, 0.1, _glow(Color(1.0, 0.6, 0.3), 1.2), Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(gx + s * 0.52, TOP2 + 3.5, zc)), -1.0, 16)
	# The burned edges of the floor below the roof line: soot on the
	# atrium walls above the wings.
	for s: float in [-1.0, 1.0]:
		_scorch(Vector3(s * (FX + 0.42), 21.0, 4.0), Vector3(s, 0, 0), 30.0, 6.0)
	# Wisps of smoke still rising from the burned rooms.
	for p: Vector3 in [Vector3(-32, UP + 1, 8), Vector3(30, UP + 1, 24)]:
		var sm := Weapons.puffs(Color(0.2, 0.19, 0.2, 0.4), 20, 5.0, 1.4)
		sm.direction = Vector3.UP
		sm.spread = 12.0
		sm.initial_velocity_min = 1.5
		sm.initial_velocity_max = 3.0
		sm.gravity = Vector3(0.6, 0.6, 0.2)
		sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		sm.position = p
		sm.name = "RoomSmoke"
		_own(sm, g)
		sm.emitting = true


# ================================================================ conservatory
func _conservatory(g0: Node) -> void:
	var g := _group("Conservatory", g0)
	var c := CONS
	var wh := 13.0
	# Terracotta and black tiles, a stone base course, iron-framed glass.
	_finish(Rect2(c.position.x, c.position.y, c.size.x, c.size.y), [], 0.0, CP.blocks(Color(0.62, 0.34, 0.24), Color(0.52, 0.28, 0.2), Color(0.18, 0.16, 0.15), Vector2(1.6, 1.6), 0.06))
	# The west wall (glass, its north end a breakable panel), the north wall
	# (the service door, two breakable panels), the east wall (brick: the
	# secret passage behind it, the way in from it).
	_cblk("ConsW", c.position.x - 0.5, c.position.x, 0.0, wh, -47.5, c.end.y, g, "glass")
	_wall("ConsE", false, c.end.x + 0.5, c.position.y - 1.0, c.end.y, 0.0, wh, 1.0, [[PASS_DOOR.x, PASS_DOOR.y, 0.0, 6.0]], brick, brick, g)
	_glass_panel("GlassW", Vector3(c.position.x - 0.25, 0, (c.position.y + -47.5) * 0.5), Vector3(0.3, 6.0, -47.5 - c.position.y), Vector3(-1, 0, 0), g)
	_glass_panel("GlassNW", Vector3((c.position.x - 5.0) * 0.5, 0, c.position.y - 0.25), Vector3(-5.0 - c.position.x, 6.0, 0.3), Vector3(0, 0, -1), g)
	_glass_panel("GlassNE", Vector3((c.end.x + 5.0) * 0.5, 0, c.position.y - 0.25), Vector3(c.end.x - 5.0, 6.0, 0.3), Vector3(0, 0, -1), g)
	# (above the breakable panels: fixed glass up to the eaves)
	_cblk("ConsWTop", c.position.x - 0.5, c.position.x, 6.0, wh, c.position.y, -47.5, g, "glass")
	_cblk("ConsNTop", c.position.x, c.end.x, 6.0, wh, c.position.y - 0.5, c.position.y, g, "glass")
	# The looks: base course, glass, the iron frame, the glass roof.
	_vis(c.position.x - 0.6, c.position.x + 0.1, 0.0, 0.9, c.position.y - 0.6, c.end.y, stone)
	_vis(c.position.x - 0.6, c.end.x, 0.0, 0.9, c.position.y - 0.6, c.position.y + 0.1, stone)
	_vis(c.position.x - 0.3, c.position.x - 0.2, 0.9, wh, -47.5, c.end.y, glass)
	_vis(-5.0, 5.0, 6.0, wh, c.position.y - 0.3, c.position.y - 0.2, glass)
	for k in 9:
		var z := c.position.y + k * (c.size.y / 8.0)
		_vis(c.position.x - 0.45, c.position.x - 0.05, 0.0, wh, z - 0.12, z + 0.12, iron)
	for k in 9:
		var x := c.position.x + k * (c.size.x / 8.0)
		_vis(x - 0.12, x + 0.12, 0.0, wh, c.position.y - 0.45, c.position.y - 0.05, iron)
	for y: float in [0.9, 6.0, wh]:
		_vis(c.position.x - 0.45, c.position.x - 0.05, y - 0.1, y + 0.1, c.position.y, c.end.y, iron)
		_vis(c.position.x, c.end.x, y - 0.1, y + 0.1, c.position.y - 0.45, c.position.y - 0.05, iron)
	var ridge := 19.0
	var hw := c.size.x * 0.5
	var ang := atan2(ridge - wh, hw)
	var sl := sqrt(hw * hw + (ridge - wh) * (ridge - wh))
	for s: float in [-1.0, 1.0]:
		var b := Basis(Vector3.BACK, s * ang)
		var cx := c.get_center().x - s * hw * 0.5
		var cy := (wh + ridge) * 0.5
		for k in 8:
			var z0 := c.position.y + k * c.size.y / 8.0
			if (k + int(s > 0.0)) % 3 == 0:
				continue
			parts.part(_box(Vector3(sl, 0.05, c.size.y / 8.0 - 0.2)), glass, Transform3D(b, Vector3(cx, cy, z0 + c.size.y / 16.0)))
		for k in 9:
			var z := c.position.y + k * c.size.y / 8.0
			parts.part(_box(Vector3(sl, 0.2, 0.2)), iron, Transform3D(b, Vector3(cx, cy + 0.05, z)))
	_vis(c.position.x, c.end.x, ridge - 0.2, ridge + 0.3, c.position.y, c.end.y, iron)
	_vis(c.position.x, c.end.x, wh - 0.1, wh + 0.2, c.position.y - 0.5, c.position.y + 0.3, iron)
	# The descent ramp from the upper hallway (wrought iron stair, a rail).
	_pblock("Descent", c.position.x, -SX, DESC, c.end.y, 0.0, 0.0, 0.0, UP, UP, iron, g, "metal")
	var slope := atan2(UP, c.end.y - DESC)
	var dl := sqrt(UP * UP + (c.end.y - DESC) * (c.end.y - DESC))
	for k in int(dl / 0.9):
		var u := (k + 0.5) / float(int(dl / 0.9))
		_bx(Vector3(FX - SX, 0.06, 0.12), gold, Transform3D(Basis(Vector3.RIGHT, -slope), Vector3((c.position.x - SX) * 0.5, UP * u + 0.03, DESC + (c.end.y - DESC) * u)))
	_rail(Vector3(-SX, 0, DESC), Vector3(-SX, UP, c.end.y), 1.15, iron, iron, 0.6)
	# The dry fountain (cover), dead palms in cracked pots in the corners,
	# dead vines on the brick.
	var fc := Vector3(3.0, 0, -37.0)
	_col_cyl("Fountain", 4.0, 1.0, fc + Vector3.UP * 0.5, g, "concrete")
	_ring("FountainRim", fc, 3.3, 4.0, 1.0, 1.0, 0.0, stone, g, "concrete", 32, false)
	_cy(3.4, 0.9, _mat(Color(0.3, 0.28, 0.25), 1.0), _at(fc + Vector3.UP * 0.45), -1.0, 32)
	_col_cyl("FountainStatue", 0.9, 4.2, fc + Vector3.UP * 2.1, g, "concrete")
	_cy(0.7, 2.2, stone, _at(fc + Vector3.UP * 1.1), 0.5, 10)
	_cy(1.6, 0.4, stone, _at(fc + Vector3.UP * 2.4), 0.8, 14)
	_ball(0.7, stone, _at(fc + Vector3.UP * 3.4), 10)
	for p: Vector3 in [Vector3(c.end.x - 1.6, 0, c.position.y + 1.6), Vector3(c.end.x - 1.6, 0, c.end.y - 1.6)]:
		_col_cyl("Pot", 1.5, 1.8, p + Vector3.UP * 0.9, g, "concrete")
		_cy(1.5, 1.8, _mat(Color(0.6, 0.3, 0.18), 0.9), _at(p + Vector3.UP * 0.9), 1.1, 14)
		_beam(p + Vector3.UP * 1.8, p + Vector3(0.6, 6.0, -0.3), 0.18, leaf_dead)
		for k in 6:
			var a := TAU * k / 6.0
			_bx(Vector3(3.0, 0.06, 0.6), leaf_dead, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, 0.6), p + Vector3(0.6, 6.0, -0.3) + Vector3(cos(a), -0.6, sin(a)) * 1.3))
	var vines: Array = []
	for k in 40:
		var z := rng.randf_range(c.position.y + 1, c.end.y - 1)
		if z > PASS_DOOR.x - 0.5 and z < PASS_DOOR.y + 0.5:
			continue
		vines.append(Transform3D(Basis(Vector3.RIGHT, rng.randf_range(-0.4, 0.4)) * Basis.from_scale(Vector3(0.06, rng.randf_range(2, 6), 0.06)), Vector3(c.end.x - 0.05, rng.randf_range(2, 7), z)))
	_scatter("Vines", _cyl(1.0, 1.0, -1.0, 4), leaf_dead, vines, [], g)
	# Glass rattling loose in the roof: a shard cluster hangs over two
	# spots (its lit edge and the dust are the tell), then drops.
	for spot: Vector3 in [Vector3(-3.0, 0, -29.0), Vector3(9.0, 0, -49.0)]:
		var piece := Node3D.new()
		piece.name = "GlassPane"
		for k in 3:
			piece.add_child(_mi("Shard", _box(Vector3(2.6 - k * 0.5, 0.06, 1.8)), glass, Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))), Vector3(rng.randf_range(-0.6, 0.6), k * 0.2, rng.randf_range(-0.6, 0.6)))))
		piece.add_child(_mi("Edge", _box(Vector3(3.0, 0.12, 0.12)), _glow(Color(1.0, 0.85, 0.6), 2.5), _at(Vector3(0, 0.1, 0.9))))
		piece.add_child(_mi("Frame", _box(Vector3(3.0, 0.15, 0.15)), iron, _at(Vector3(0, 0.1, -0.9))))
		_loose("LooseGlass", spot, 10.5, piece, g, 3.6, 14.0)
	_lanterns(Vector3(c.position.x + 1, 8.0, -30.0), Vector3(c.end.x - 1, 8.0, -30.0), 1.2, 2.6)
	_lanterns(Vector3(c.position.x + 1, 8.0, -48.0), Vector3(c.end.x - 1, 8.0, -48.0), 1.2, 2.6)


## A breakable glass panel (scripts/glass_wall.gd: three rams and it
## shatters, the car goes through; back in a few seconds). `center` is its
## foot's middle, `size` its box, `outward` the side it breaks out to.
func _glass_panel(node_name: String, center: Vector3, size: Vector3, outward: Vector3, parent: Node) -> void:
	var gw := StaticBody3D.new()
	gw.name = node_name
	gw.set_script(load("res://scripts/glass_wall.gd"))
	gw.set("outward", outward)
	gw.set("hits_to_break", 3)
	gw.set("reset_time", 7.0)
	var cs := CollisionShape3D.new()
	cs.name = "Panel0Col"
	var bx := BoxShape3D.new()
	bx.size = size
	cs.shape = bx
	cs.position = center + Vector3.UP * size.y * 0.5
	gw.add_child(cs)
	var vis_size := Vector3(maxf(size.x - 0.2, 0.1) if size.x > 1.0 else 0.12, size.y - 0.9, maxf(size.z - 0.2, 0.1) if size.z > 1.0 else 0.12)
	gw.add_child(_mi("Panel0", _box(vis_size), _mat(Color(0.62, 0.8, 0.88, 0.35), 0.05, 0.3), _at(center + Vector3.UP * (size.y * 0.5 + 0.45))))
	_own(gw, parent)
	# A white frame round it (so it reads as a panel you can break).
	var along_z := size.z > size.x
	var ln := size.z if along_z else size.x
	for k in 2:
		var off := (k - 0.5) * ln
		var p := center + (Vector3(0, 0, off) if along_z else Vector3(off, 0, 0))
		_vis(p.x - 0.18, p.x + 0.18, 0.9, size.y, p.z - 0.18, p.z + 0.18, white)
	var top := center + Vector3.UP * size.y
	_vis(top.x - (0.2 if along_z else ln * 0.5), top.x + (0.2 if along_z else ln * 0.5), size.y - 0.15, size.y + 0.1, top.z - (ln * 0.5 if along_z else 0.2), top.z + (ln * 0.5 if along_z else 0.2), white)


func _passage(g0: Node) -> void:
	var g := _group("SecretPassage", g0)
	var p := PASS
	_finish(p, [], 0.0, boards)
	# Brick walls (east, north end), a low ceiling the camera can see
	# through, candle sconces, cobwebs; the bookcase door swung open.
	_wall("PassE", false, p.end.x + 0.5, p.position.y - 1.0, HN - 0.5, 0.0, 6.0, 1.0, [], brick, brick, g)
	_wall("PassN", true, p.position.y - 0.5, p.position.x - 1.0, p.end.x + 1.0, 0.0, 6.0, 1.0, [], brick, brick, g)
	_vbox("PassCeil", p.position.x - 1.0, p.end.x + 1.0, 6.0, 6.4, p.position.y - 1.0, HN - 0.5, wood, g)
	for k in 4:
		var z := p.position.y + 5.0 + k * 7.0
		_vis(p.end.x - 0.3, p.end.x, 3.0, 3.3, z - 0.3, z + 0.3, gold)
		_cy(0.08, 0.5, white, _at(Vector3(p.end.x - 0.25, 3.55, z)), -1.0, 5)
		_ball(0.1, _glow(Color(1.0, 0.75, 0.35), 5.0), _at(Vector3(p.end.x - 0.25, 3.95, z)), 5)
	var web := _mat(Color(0.85, 0.85, 0.8, 0.25), 0.9)
	web.cull_mode = BaseMaterial3D.CULL_DISABLED
	for k in 6:
		var z := rng.randf_range(p.position.y + 2, HN - 2)
		_bx(Vector3(2.0, 1.4, 0.02), web, Transform3D(Basis(Vector3.UP, PI * 0.25) * Basis(Vector3.RIGHT, 0.6), Vector3(p.position.x + 0.9 if k % 2 == 0 else p.end.x - 0.9, 5.3, z)))
	_bx(Vector3(0.6, 6.0, 6.0), wood, Transform3D(Basis(Vector3.UP, 0.0), Vector3(p.end.x - 0.35, 3.0, HN - 3.6)))
	for row in 5:
		_vis(p.end.x - 0.7, p.end.x - 0.65, 0.8 + row * 1.1, 1.6 + row * 1.1, HN - 6.4, HN - 0.8, _mat(Color(0.35, 0.12, 0.1), 0.8))
	_sign("~", Vector3(p.get_center().x, 4.0, p.position.y + 0.05), Vector3(0, 0, 1), 60, Color(0.9, 0.7, 0.4), g)


# ================================================================ the gardens
func _service_court(g0: Node) -> void:
	var g := _group("ServiceCourt", g0)
	_vis(-16.0, 25.0, 0.0, 0.05, Z0, CONS.position.y - 0.5, paving)
	# Potting benches and a cold frame pinned to the conservatory's north
	# wall either side of its door, lantern posts.
	_blk("ColdFrameW", -16.0, -8.2, 0.0, 1.2, CONS.position.y - 2.5, CONS.position.y - 0.5, wood, g, "wood")
	_vis(-16.0, -8.2, 1.2, 1.3, CONS.position.y - 2.5, CONS.position.y - 0.5, glass)
	for x: float in [-8.0, 8.0]:
		_lantern_post(Vector3(x, 0, CONS.position.y - 0.8), g, 6.0, PI * 0.5)
	_lanterns(Vector3(-8.0, 5.8, CONS.position.y - 1.6), Vector3(-14.0, 4.5, Z0 + 0.5), 1.4, 2.4)
	_lanterns(Vector3(8.0, 5.8, CONS.position.y - 1.6), Vector3(14.0, 4.5, Z0 + 0.5), 1.4, 2.4)
	_lanterns(Vector3(-8.0, 5.8, CONS.position.y - 1.6), Vector3(8.0, 5.8, CONS.position.y - 1.6), 1.0, 2.4)
	_sign("SERVICE", Vector3(0, 7.2, CONS.position.y - 0.6), Vector3(0, 0, -1), 70, Color(0.95, 0.85, 0.6), g)


func _west_garden(g0: Node) -> void:
	var g := _group("WestGarden", g0)
	_bowl(g)
	_gazebo(g)
	_koi(g)
	# Dead topiary cones (solid) along the house, urns, tea crates.
	for p: Vector3 in [Vector3(-18.1, 0, -27.0), Vector3(-48.0, 0, -26.5), Vector3(-80.0, 0, -66.0)]:
		_col_cyl("Topiary", 1.6, 4.5, p + Vector3.UP * 2.25, g, "sand")
		_cy(1.8, 4.8, hedge, _at(p + Vector3.UP * 2.4), 0.2, 10)
		_cy(1.0, 0.8, stone, _at(p + Vector3.UP * 0.4), 1.2, 10)
	_crates(Vector3(-84.0, 0, -36.0), PI * 0.5, 6, g, 3)
	_crates(Vector3(-28.0, 0, -70.9), 0.0, 4, g, 2)
	# Lantern posts and strings over the lawns.
	var a := _lantern_post(Vector3(-50.0, 0, -32.0), g)
	var b := _lantern_post(Vector3(-20.0, 0, -58.0), g)
	var c := _lantern_post(Vector3(-56.0, 0, -69.5), g, 6.0, PI)
	var d := _lantern_post(Vector3(-82.0, 0, -40.0), g)
	_lanterns(a, b, 1.6)
	_lanterns(a, d, 1.6)
	_lanterns(c, b, 1.6)
	_lanterns(c, d, 1.6)
	_lanterns(a, Vector3(-HX - 1.0, 14.0, HN - 1.0), 1.0)
	_lanterns(b, Vector3(CONS.position.x - 0.5, 8.6, -40.0), 0.8)


## The giant blue-and-white porcelain bowl (the bowl ramp): drive up its
## ramps onto the rim and drop in, ride round its walls and out again.
func _bowl(g: Node) -> void:
	var c := BOWL
	_disc("BowlFloor", c, 2.2, 0.3, cobalt, g, "concrete", 0.3)
	_ring("BowlA", c, 2.2, 5.5, 0.3, 1.0, 0.0, porcelain, g, "concrete", 48)
	_ring("BowlB", c, 5.5, 8.2, 1.0, 2.5, 0.0, porcelain, g, "concrete", 48)
	_ring("BowlC", c, 8.2, 9.0, 2.5, BOWL_H, 0.0, porcelain, g, "concrete", 48)
	_ring("BowlRim", c, 9.0, BOWL_R - 0.4, BOWL_H, BOWL_H, 0.0, cobalt, g, "concrete", 48)
	_ring("BowlOut", c, BOWL_R - 0.4, BOWL_R, BOWL_H, 0.0, 0.0, porcelain, g, "concrete", 48)
	# The painted pattern: a lotus medallion, a cobalt band inside.
	for k in 8:
		var a := TAU * k / 8.0
		_bx(Vector3(1.6, 0.03, 0.5), porcelain, Transform3D(Basis(Vector3.UP, -a), c + Vector3(cos(a) * 1.3, 0.32, sin(a) * 1.3)))
	_ring("BowlBand", c + Vector3.UP * 0.02, 5.4, 5.9, 0.98, 1.24, 0.98, cobalt, g, "concrete", 48, false)
	_ring("BowlBandOut", c, BOWL_R + 0.01, BOWL_R + 0.06, 2.1, 1.2, 1.2, cobalt, g, "concrete", 48, false)
	# Its two ramps (west and north) up to the rim; tea crates at the foot.
	_kicker("BowlRampW", Vector3(c.x - BOWL_R - 10.0, 0, c.z), -PI * 0.5, 10.0, 6.0, BOWL_H, wood, g, 0.0, "wood")
	_kicker("BowlRampN", Vector3(c.x, 0, c.z - BOWL_R - 10.0), PI, 10.0, 6.0, BOWL_H, wood, g, 0.0, "wood")
	for s: float in [-1.0, 1.0]:
		_vis(c.x - BOWL_R - 10.0, c.x - BOWL_R + 0.2, 0.0, 0.25, c.z + s * 3.0 - 0.1, c.z + s * 3.0 + 0.1, lacquer)
	# The giant chopsticks resting across it.
	_beam(Vector3(c.x - 11.5, BOWL_H + 0.4, c.z - 1.5), Vector3(c.x + 11.0, BOWL_H + 0.3, c.z + 3.0), 0.35, lacquer, 8)
	_beam(Vector3(c.x - 11.0, BOWL_H + 0.9, c.z - 3.5), Vector3(c.x + 11.5, BOWL_H + 0.5, c.z + 0.5), 0.35, lacquer, 8)
	for e: Vector3 in [Vector3(c.x + 11.0, BOWL_H + 0.3, c.z + 3.0), Vector3(c.x + 11.5, BOWL_H + 0.5, c.z + 0.5)]:
		_ball(0.4, gold, _at(e), 8)


func _gazebo(g: Node) -> void:
	var c := GAZ
	_cy(7.8, 0.08, stone, _at(c + Vector3.UP * 0.04), -1.0, 36)
	for k in 6:
		var a := TAU * k / 6.0 + PI / 6.0
		var p := c + Vector3(cos(a), 0, sin(a)) * 7.0
		_col_cyl("GazeboColumn", 0.55, 5.6, p + Vector3.UP * 2.8, g, "concrete")
		_cy(0.5, 5.4, white, _at(p + Vector3.UP * 2.7), 0.42, 12)
		_cy(0.75, 0.4, stone, _at(p + Vector3.UP * 0.2), -1.0, 12)
		_cy(0.7, 0.35, stone, _at(p + Vector3.UP * 5.55), 0.5, 12)
	var tm := TorusMesh.new()
	tm.inner_radius = 6.6
	tm.outer_radius = 7.6
	parts.part(tm, stone, Transform3D(Basis.from_scale(Vector3(1, 0.6, 1)), c + Vector3.UP * 6.0))
	_ball(7.6, _mat(Color(0.32, 0.4, 0.36), 0.6, 0.4), Transform3D(Basis.from_scale(Vector3(1, 0.45, 1)), c + Vector3.UP * 6.0), 20)
	_ball(0.5, gold, _at(c + Vector3.UP * 9.7), 8)
	_cy(0.15, 1.6, gold, _at(c + Vector3.UP * 9.0), -1.0, 6)
	_lanterns(c + Vector3(-5.5, 6.0, 0), c + Vector3(5.5, 6.0, 0), 0.6, 2.2)
	_lanterns(c + Vector3(0, 6.0, -5.5), c + Vector3(0, 6.0, 5.5), 0.6, 2.2)


## The koi pond: a chamfered stone rim you can drive over, shallow water
## (weapons jam in it), koi, lily pads, the dragon-boat lantern.
func _koi(g: Node) -> void:
	var c := KOI
	_ring("KoiRimIn", c, 3.8, 4.6, 0.0, 0.55, 0.0, stone, g, "concrete", 36)
	_ring("KoiRimOut", c, 4.6, 5.8, 0.55, 0.0, 0.0, stone, g, "concrete", 36)
	_cy(3.85, 0.1, water_m, _at(c + Vector3.UP * 0.12), -1.0, 36)
	var orange := _mat(Color(1.0, 0.45, 0.1), 0.4)
	for k in 9:
		var a := rng.randf() * TAU
		var d := rng.randf_range(0.5, 3.0)
		_ball(0.3, orange if k % 3 != 0 else white, Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(1.8, 0.5, 0.7)), c + Vector3(cos(a) * d, 0.08, sin(a) * d)), 6)
	for k in 7:
		var a := rng.randf() * TAU
		var d := rng.randf_range(1.0, 3.3)
		_cy(rng.randf_range(0.4, 0.7), 0.03, _mat(Color(0.2, 0.36, 0.14), 0.7), _at(c + Vector3(cos(a) * d, 0.2, sin(a) * d)), -1.0, 10)
	_hazard("KoiWater", "jam", c + Vector3.UP * 0.8, Vector3(3.6, 1.0, 3.6), g)
	# A floating dragon-boat lantern in the middle.
	_bx(Vector3(2.6, 0.4, 0.8), lacquer, _at(c + Vector3.UP * 0.35, 0.4))
	_ball(0.35, _glow(Color(1.0, 0.6, 0.2), 3.0), _at(c + Vector3.UP * 0.75), 8)
	_cy(0.12, 0.8, gold, Transform3D(Basis(Vector3.BACK, 0.6), c + Vector3(1.4, 0.8, 0.6)), 0.05, 6)


func _east_garden(g0: Node) -> void:
	var g := _group("EastGarden", g0)
	# The moon-gate wall (white plaster, grey tiled coping) splits the east
	# garden; the round moon gate is the lane through it.
	var wt := 1.2
	var x0 := MOON_X - wt * 0.5
	var x1 := MOON_X + wt * 0.5
	var gate0 := MOON_Z - 7.0
	var gate1 := MOON_Z + 7.0
	var wh := 6.0
	var white_wall := _mat(Color(0.9, 0.88, 0.82), 0.85)
	_blk("MoonWallN", x0, x1, 0.0, wh, Z0, gate0, white_wall, g)
	_blk("MoonWallS", x0, x1, 0.0, wh, gate1, -36.0, white_wall, g)
	# The gate pavilion: the wall rises round the circle; built in thin
	# horizontal slices so the opening is round.
	var top := MOON_C + MOON_R + 1.5
	var dy := 0.4
	var y := 0.0
	while y < top - 0.001:
		var ym := y + dy * 0.5
		var hw := 0.0
		var off := ym - MOON_C
		if absf(off) < MOON_R:
			hw = sqrt(MOON_R * MOON_R - off * off)
		if hw <= 0.01:
			_blk("MoonGate", x0, x1, y, y + dy, gate0, gate1, white_wall, g)
		else:
			_blk("MoonGateA", x0, x1, y, y + dy, gate0, MOON_Z - hw, white_wall, g)
			_blk("MoonGateB", x0, x1, y, y + dy, MOON_Z + hw, gate1, white_wall, g)
		y += dy
	var ring := TorusMesh.new()
	ring.inner_radius = MOON_R
	ring.outer_radius = MOON_R + 0.45
	ring.rings = 48
	for s: float in [-1.0, 1.0]:
		parts.part(ring, lacquer, Transform3D(Basis(Vector3.FORWARD, PI * 0.5) * Basis.from_scale(Vector3(1, 1.5, 1)), Vector3(MOON_X + s * (wt * 0.5 + 0.05), MOON_C, MOON_Z)))
	_vis(x0 - 0.5, x1 + 0.5, wh, wh + 0.35, Z0, gate0, slate)
	_vis(x0 - 0.5, x1 + 0.5, wh, wh + 0.35, gate1, -36.0, slate)
	_vis(x0 - 0.9, x1 + 0.9, top, top + 0.5, gate0 - 0.6, gate1 + 0.6, slate)
	var roof_pts := PackedVector3Array([Vector3(-2.4, 0, -8.2), Vector3(2.4, 0, -8.2), Vector3(-2.4, 0, 8.2), Vector3(2.4, 0, 8.2), Vector3(0, 1.6, -7.4), Vector3(0, 1.6, 7.4)])
	parts.part(_hull_mesh(roof_pts), slate, _at(Vector3(MOON_X, top + 0.5, MOON_Z)))
	for e: float in [-8.2, 8.2]:
		_cy(0.3, 0.9, gold, Transform3D(Basis(Vector3.RIGHT, -signf(e) * 0.7), Vector3(MOON_X, top + 0.8, MOON_Z + e)), 0.05, 6)
	for s: float in [-1.0, 1.0]:
		_lantern_at(Vector3(MOON_X + s * 1.0, top - 0.2, MOON_Z - 7.5), 1.2)
		_lantern_at(Vector3(MOON_X + s * 1.0, top - 0.2, MOON_Z + 7.5), 1.2)
	# The inner east garden: the giant teacup on its saucer, a cracked
	# fountain, tea crates, lantern posts.
	var tc := Vector3(36.0, 0, -36.0)
	_cy(4.4, 0.16, porcelain, _at(tc + Vector3.UP * 0.08), 4.6, 40)
	_cy(3.4, 0.08, cobalt, _at(tc + Vector3.UP * 0.18), -1.0, 40)
	_col_cyl("Teacup", 3.2, 3.4, tc + Vector3.UP * 1.7, g, "concrete")
	_cy(3.25, 3.4, porcelain, _at(tc + Vector3.UP * 1.7), 3.2, 40)
	_cy(3.27, 0.4, cobalt, _at(tc + Vector3.UP * 3.1), 3.27, 40)
	_cy(3.26, 0.25, cobalt, _at(tc + Vector3.UP * 0.6), 2.95, 40)
	_cy(3.0, 0.05, _mat(Color(0.45, 0.3, 0.12), 0.2), _at(tc + Vector3.UP * 2.9), -1.0, 32)
	var hm := TorusMesh.new()
	hm.inner_radius = 0.8
	hm.outer_radius = 1.25
	parts.part(hm, porcelain, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), tc + Vector3(3.6, 1.9, 0)))
	_crates(Vector3(27.0, 0, -70.0), 0.0, 6, g, 3)
	_crates(Vector3(47.0, 0, -44.0), PI * 0.5, 3, g, 3)
	var fc := Vector3(38.0, 0, -64.0)
	_col_cyl("CrackedFountain", 3.4, 1.0, fc + Vector3.UP * 0.5, g, "concrete")
	_cy(3.4, 1.0, stone, _at(fc + Vector3.UP * 0.5), -1.0, 28)
	_cy(3.0, 0.1, _mat(Color(0.25, 0.24, 0.22), 1.0), _at(fc + Vector3.UP * 1.0), -1.0, 28)
	_cy(0.5, 2.6, stone, _at(fc + Vector3.UP * 1.8), 0.35, 10)
	_cy(1.4, 0.35, stone, _at(fc + Vector3.UP * 3.1), 0.7, 14)
	_bx(Vector3(0.12, 1.0, 3.0), _mat(Color(0.1, 0.1, 0.1), 1.0), _at(fc + Vector3(1.2, 0.6, 1.6), 0.4))
	var a := _lantern_post(Vector3(PASS.end.x + 1.25, 0, -40.0), g, 6.0, 0.0)
	var b := _lantern_post(Vector3(44.0, 0, -70.0), g, 6.0, PI)
	_lanterns(a, b, 1.6)
	_lanterns(a, Vector3(MOON_X, top - 0.5, MOON_Z), 1.0)
	_lanterns(Vector3(PASS.end.x + 1.0, 6.0, -26.0), Vector3(MOON_X, 5.8, -36.5), 1.4)
	# The outer east garden: tea crates, lantern posts, a stone lantern.
	_crates(Vector3(84.6, 0, -30.0), PI * 0.5, 6, g, 3)
	_crates(Vector3(52.0, 0, -22.0), 0.0, 4, g, 2)
	var e := _lantern_post(Vector3(62.0, 0, -36.0), g, 6.0, PI)
	var f := _lantern_post(Vector3(84.0, 0, -52.0), g, 6.0, PI)
	_lanterns(e, f, 1.6)
	_lanterns(e, Vector3(MOON_X, top - 0.5, MOON_Z), 1.2)
	_lanterns(f, Vector3(70.0, CHR + 0.5, -20.5), 1.2)


## The firework launch rack against the north fence (scripts/battle/
## heitmann_rack.gd): hazard-striped, its lamps flash and its fuse fizzes
## and red rings glow where the shells will land, then the volley.
func _fireworks(g0: Node) -> void:
	var g := _group("Fireworks", g0)
	var at := Vector3(MOON_X + 0.6 + 6.0, 0, -69.0)
	var lamp := _mat(Color(1.0, 0.2, 0.1), 0.4, 0.0, 0.2)
	var rack := Node3D.new()
	rack.name = "FireworkRack"
	rack.set_script(load("res://scripts/battle/heitmann_rack.gd"))
	rack.set("period", 15.0)
	rack.set("warn", 2.4)
	rack.set("per_volley", 2)
	rack.set("radius", 6.5)
	rack.set("damage", 22.0)
	rack.set("lamps", lamp)
	rack.position = at
	var mz := Marker3D.new()
	mz.name = "Muzzle"
	mz.position = Vector3(0, 3.4, 0.4)
	rack.add_child(mz)
	for p: Vector3 in [Vector3(56, 0, -50), Vector3(80, 0, -62), Vector3(58, 0, -32), Vector3(80, 0, -40)]:
		var m := Marker3D.new()
		m.name = "Target"
		m.position = p - at
		rack.add_child(m)
	_own(rack, g)
	# The rack itself: a striped frame, tubes angled out over the lawn,
	# the warning lamps, sandbags.
	_cblk("Rack", at.x - 6.0, at.x + 6.0, 0.0, 2.2, Z0 - 0.3, at.z + 2.4, g, "metal")
	for k in 12:
		_vis(at.x - 6.0 + k * 1.0, at.x - 5.0 + k * 1.0, 0.0, 2.2, at.z - 1.6, at.z + 1.6, _mat(Color(1.0, 0.8, 0.1), 0.6) if k % 2 == 0 else black)
	for k in 8:
		for j in 2:
			var p := Vector3(at.x - 5.2 + k * 1.5, 2.2, at.z - 0.6 + j * 1.2)
			_cy(0.35, 2.4, lacquer if (k + j) % 2 == 0 else _mat(Color(0.15, 0.3, 0.7), 0.5), Transform3D(Basis(Vector3.RIGHT, 0.45), p + Vector3(0, 1.0, 0.45)), -1.0, 8)
	for x: float in [-6.4, 6.4]:
		_beam(Vector3(at.x + x, 0, at.z + 1.4), Vector3(at.x + x, 3.6, at.z + 1.4), 0.12, black, 5)
		_ball(0.4, lamp, _at(Vector3(at.x + x, 3.9, at.z + 1.4)), 8)
	for k in 8:
		_bx(Vector3(1.2, 0.5, 0.7), _mat(Color(0.5, 0.44, 0.3), 1.0), _at(Vector3(at.x - 5.0 + k * 1.4, 0.25, at.z + 2.0), rng.randf_range(-0.2, 0.2)))
	_sign("DANGER", Vector3(at.x, 1.3, at.z + 1.65), Vector3(0, 0, 1), 110, Color(0.05, 0.05, 0.05), g)
	# The show overhead (all match long).
	var sky := Node3D.new()
	sky.name = "FireworksShow"
	sky.set_script(load("res://scripts/battle/heitmann_sky.gd"))
	sky.set("center", Vector3(0, 0, -20))
	sky.set("radius", Vector2(110.0, 230.0))
	sky.set("height", Vector2(55.0, 105.0))
	sky.set("every", 1.1)
	_own(sky, g)


# ================================================================ carriage house
func _carriage(g0: Node) -> void:
	var g := _group("CarriageHouse", g0)
	var c := CH
	var t := 1.0
	_finish(Rect2(c.position.x + t, c.position.y + t, c.size.x - 2 * t, c.size.y - 2 * t), [], 0.0, boards)
	# Walls: barn red board-and-batten outside, planks inside; the arched
	# south entry (the full width), the north door, both storeys.
	var plank := _tex_mat(Color(0.42, 0.3, 0.2), "planks", 0.35, 0.85)
	_wall("CHWest", false, c.position.x + t * 0.5, c.position.y, c.end.y, 0.0, CHR, t, [], plank, barn, g)
	_wall("CHEast", false, c.end.x - t * 0.5, c.position.y, c.end.y, 0.0, CHR, t, [], barn, plank, g)
	_wall("CHNorth", true, c.position.y + t * 0.5, c.position.x, c.end.x, 0.0, CHR, t, [[75.0, c.end.x - t, 0.0, 6.0]], plank, barn, g)
	_wall("CHSouth", true, c.end.y - t * 0.5, c.position.x, c.end.x, 0.0, CHR, t, [[c.position.x + t, c.end.x - t, 0.0, 6.0]], barn, plank, g)
	# The arch over the south entry, the hay door over it, the hoist beam.
	for k in 12:
		var a := PI * (k + 0.5) / 12.0
		var p := Vector3((c.position.x + c.end.x) * 0.5 - cos(a) * 10.0, 5.2 + sin(a) * 1.0, c.end.y + 0.08)
		_bx(Vector3(2.7, 0.5, 0.3), trim, Transform3D(Basis(Vector3.BACK, -cos(a) * 0.3), p))
	_vis(71.0, 79.0, LOFT + 0.4, CHR - 1.0, c.end.y, c.end.y + 0.12, _mat(Color(0.3, 0.2, 0.14), 0.8))
	_beam(Vector3(75.0, CHR - 0.6, c.end.y), Vector3(75.0, CHR - 0.6, c.end.y + 2.2), 0.2, wood)
	_beam(Vector3(75.0, CHR - 0.6, c.end.y + 2.0), Vector3(75.0, LOFT + 1.0, c.end.y + 2.0), 0.03, black)
	for x: float in [c.position.x + 0.4, c.end.x - 0.4]:
		_vis(x - 0.35, x + 0.35, 0.0, CHR, c.position.y - 0.05, c.position.y + 0.3, trim)
		_vis(x - 0.35, x + 0.35, 0.0, CHR, c.end.y - 0.3, c.end.y + 0.05, trim)
	for z: float in [-8.0, 10.0]:
		_window(Vector3(c.position.x - 0.01, 9.5, z), Vector3(-1, 0, 0), 2.0, 2.4, true, 1.4)
		_window(Vector3(c.position.x - 0.01, 3.4, z), Vector3(-1, 0, 0), 2.0, 2.4, true, 1.0)
	# The ramp up from the arched entry to the hay loft, its rail.
	var rx0 := c.position.x + t
	var rx1 := 71.0
	_pblock("LoftRamp", rx0, rx1, -2.0, 18.0, 0.0, LOFT, LOFT, 0.0, 0.0, plank, g, "wood")
	_rail(Vector3(rx1, 0, 18.0), Vector3(rx1, LOFT, -2.0), 1.1, wood, wood, 0.9)
	# The loft floor (the ramp's well open) and its rail.
	_floor_minus("Loft", Rect2(rx0, c.position.y + t, c.end.x - t - rx0, c.size.y - 2 * t), [Rect2(rx0, -2.0, rx1 - rx0, c.end.y - t + 2.0)], LOFT, plank, g, "wood", 0.8)
	_rail(Vector3(rx1, LOFT, -2.0), Vector3(rx1, LOFT, c.end.y - t), 1.1, wood, wood, 0.9)
	_vbox("BayCeilJoists", rx1, c.end.x - t, LOFT - 0.95, LOFT - 0.8, -2.0, c.end.y - t, wood, g)
	# The tack room under the loft's north end (beside the ramp's top), the
	# bay: a hay wagon pinned to the east wall, barrels, tack, a lamp.
	_blk("TackRoom", rx0, rx1, 0.0, LOFT - 0.8, c.position.y + t, -2.0, plank, g, "wood")
	_vis(rx1 + 0.02, rx1 + 0.06, 0.6, 3.6, -16.0, -12.0, _mat(Color(0.2, 0.13, 0.08), 0.8))
	_blk("HayWagon", c.end.x - t - 4.0, c.end.x - t, 0.0, 2.4, -8.0, 4.0, wood, g, "wood")
	_vis(c.end.x - t - 3.9, c.end.x - t - 0.1, 2.4, 3.6, -7.8, 3.8, hay)
	for z: float in [-6.0, 2.0]:
		_cy(1.0, 0.25, wood, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(c.end.x - t - 4.1, 1.0, z)), -1.0, 14)
	for z: float in [-17.5, -15.5]:
		_col_cyl("Barrel", 0.9, 2.0, Vector3(c.end.x - t - 1.0, 1.0, z), g, "wood")
		_cy(0.9, 2.0, wood, _at(Vector3(c.end.x - t - 1.0, 1.0, z)), 0.8, 12)
	for k in 4:
		_vis(rx1 + 0.02, rx1 + 0.12, 2.5, 3.8, -10.0 + k * 1.5, -9.4 + k * 1.5, _mat(Color(0.25, 0.15, 0.08), 0.6))
	# The loft: hay bales stacked against the walls, the antique carriage.
	for p: Vector3 in [Vector3(82.6, LOFT, -16.6), Vector3(82.6, LOFT, -13.4), Vector3(79.2, LOFT, -16.6)]:
		_blk("HayBale", p.x - 1.6, p.x + 1.6, p.y, p.y + 1.6, p.z - 1.6, p.z + 1.6, hay, g, "sand")
	_blk("HayBaleTop", 81.0, c.end.x - t, LOFT + 1.6, LOFT + 3.2, -18.2, -11.8, hay, g, "sand")
	_carriage_model(Vector3(82.0, LOFT, 6.0), g)
	_lanterns(Vector3(rx1 + 1.0, CHR - 1.2, -16.0), Vector3(c.end.x - 2.0, CHR - 1.2, 18.0), 0.8, 2.4)
	# The roof deck (a widow's walk: balustrade, the cupola pinned in the
	# corner) with a broken hole down into the loft.
	var hole := Rect2(73.0, 6.0, 6.0, 8.0)
	_floor_minus("CHRoof", Rect2(c.position.x, c.position.y, c.size.x, c.size.y), [hole], CHR, _tex_mat(Color(0.3, 0.27, 0.25), "planks", 0.3, 0.9), g, "wood", 0.8)
	_rail(Vector3(c.position.x + 0.3, CHR, c.end.y - 0.3), Vector3(c.end.x - 6.0, CHR, c.end.y - 0.3), 1.0, white, white, 0.6)
	_rail(Vector3(c.position.x + 0.3, CHR, c.position.y + 0.3), Vector3(c.position.x + 0.3, CHR, c.end.y - 0.3), 1.0, white, white, 0.6)
	_rail(Vector3(c.end.x - 0.3, CHR, c.position.y + 0.3), Vector3(c.end.x - 0.3, CHR, c.end.y - 6.0), 1.0, white, white, 0.6)
	_rail(Vector3(74.0, CHR, c.position.y + 0.3), Vector3(c.end.x - 0.3, CHR, c.position.y + 0.3), 1.0, white, white, 0.6)
	_rail(Vector3(c.position.x + 0.3, CHR, c.position.y + 0.3), Vector3(66.0, CHR, c.position.y + 0.3), 1.0, white, white, 0.6)
	_blk("Cupola", c.end.x - 6.0, c.end.x, CHR, CHR + 4.0, c.end.y - 6.0, c.end.y, white, g, "wood")
	var cp := PackedVector3Array([Vector3(-3.4, 0, -3.4), Vector3(3.4, 0, -3.4), Vector3(-3.4, 0, 3.4), Vector3(3.4, 0, 3.4), Vector3(0, 2.6, 0)])
	parts.part(_hull_mesh(cp), slate, _at(Vector3(c.end.x - 3.0, CHR + 4.0, c.end.y - 3.0)))
	_beam(Vector3(c.end.x - 3.0, CHR + 6.6, c.end.y - 3.0), Vector3(c.end.x - 3.0, CHR + 8.4, c.end.y - 3.0), 0.06, iron)
	_bx(Vector3(1.4, 0.5, 0.06), iron, _at(Vector3(c.end.x - 3.0, CHR + 8.0, c.end.y - 3.0), 0.6))
	for s: float in [-1.0, 1.0]:
		_vis(c.end.x - 3.4 + s * 1.6, c.end.x - 2.6 + s * 1.6, CHR + 1.0, CHR + 3.2, c.end.y - 6.05, c.end.y - 5.95, _glow(Color(1.0, 0.65, 0.3), 1.2))
	for k in 8:
		_bx(Vector3(rng.randf_range(1.2, 2.4), 0.12, 0.4), charred, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.4, 0.4)), Vector3(hole.position.x + rng.randf() * hole.size.x, CHR - 0.3, hole.position.y + rng.randf() * hole.size.y)))
	# The rear service ramp: a timber ramp on trestles from the garden up to
	# the roof deck, railed both sides.
	var sr := Rect2(66.0, -54.0, 8.0, 34.0)
	_pblock("ServiceRamp", sr.position.x, sr.end.x, sr.position.y, sr.end.y, 0.0, 0.0, 0.0, CHR, CHR, plank, g, "wood")
	for s: float in [0.0, 1.0]:
		var x := sr.position.x + s * sr.size.x
		_rail(Vector3(x, 0, sr.position.y), Vector3(x, CHR, sr.end.y), 1.1, wood, wood, 1.2)
		for k in 7:
			var z := sr.position.y + 4.0 + k * 4.8
			var h := CHR * (z - sr.position.y) / sr.size.y
			_vis(x - 0.3 + s * 0.0, x + 0.3, 0.0, h, z - 0.3, z + 0.3, wood)
	for k in 30:
		var u := (k + 0.5) / 30.0
		var z := sr.position.y + sr.size.y * u
		_vis(sr.position.x + 0.1, sr.end.x - 0.1, CHR * u + 0.0, CHR * u + 0.06, z - 0.1, z + 0.1, trim_dark)
	_sign("CARRIAGE HOUSE", Vector3(75.0, LOFT - 0.2, c.end.y + 0.2), Vector3(0, 0, 1), 90, Color(0.95, 0.9, 0.75), g)


## The antique carriage in the loft (cover): its body, wheels, shafts.
func _carriage_model(at: Vector3, g: Node) -> void:
	_cblk("Carriage", at.x - 2.6, at.x + 2.6, at.y, at.y + 3.6, at.z - 4.0, at.z + 4.0, g, "wood")
	var body := _mat(Color(0.08, 0.1, 0.12), 0.35, 0.3)
	_bx(Vector3(4.0, 2.2, 5.0), body, _at(at + Vector3(0, 2.2, 0)))
	_bx(Vector3(4.2, 0.2, 5.4), gold, _at(at + Vector3(0, 3.35, 0)))
	_bx(Vector3(3.8, 0.9, 2.0), body, _at(at + Vector3(0, 1.6, -3.2)))
	for s: float in [-1.0, 1.0]:
		_bx(Vector3(0.06, 1.0, 1.6), _glow(Color(1.0, 0.7, 0.35), 0.8), _at(at + Vector3(s * 2.02, 2.5, 0.6)))
		for z: float in [-2.8, 2.6]:
			var tm := TorusMesh.new()
			tm.inner_radius = 1.1 if z > 0 else 0.8
			tm.outer_radius = 1.3 if z > 0 else 1.0
			parts.part(tm, _mat(Color(0.5, 0.12, 0.08), 0.6), Transform3D(Basis(Vector3.FORWARD, PI * 0.5), at + Vector3(s * 2.3, 1.3 if z > 0 else 1.0, z)))
		_beam(at + Vector3(s * 0.9, 1.0, -4.0), at + Vector3(s * 1.1, 0.4, -8.0), 0.1, wood)


# ================================================================ the front
func _driveway(g0: Node) -> void:
	var g := _group("Driveway", g0)
	var c := ISLAND
	# The gravel circle round the island, the straight bits to the gate
	# and the porch.
	_ring("DriveRing", c + Vector3.UP * 0.03, 8.0, 19.0, 0.0, 0.0, 0.0, gravel, g, "", 56, false)
	# The island: a chamfered curb you can drive over, a dead flowerbed,
	# the broken statue on its plinth.
	_ring("IslandCurb", c, 6.6, 8.0, 0.4, 0.0, 0.0, stone, g, "concrete", 44)
	_disc("IslandBed", c, 6.6, 0.4, dirt, g, "sand", 0.4)
	_col_cyl("Plinth", 2.2, 3.0, c + Vector3.UP * 1.9, g, "concrete")
	_cy(2.2, 3.0, stone, _at(c + Vector3.UP * 1.9), 2.0, 16)
	_cy(2.6, 0.4, stone, _at(c + Vector3.UP * 3.5), -1.0, 16)
	var marble_s := _mat(Color(0.78, 0.76, 0.72), 0.6)
	_cy(0.9, 3.6, marble_s, Transform3D(Basis(Vector3.BACK, 0.25), c + Vector3(0.3, 5.4, 0)), 0.6, 10)
	_bx(Vector3(2.2, 0.8, 0.9), marble_s, Transform3D(Basis(Vector3.BACK, 0.4), c + Vector3(0.8, 6.8, 0)))
	_ball(0.7, marble_s, _at(c + Vector3(-3.6, 0.95, 2.4)), 10)
	_bx(Vector3(2.6, 0.7, 0.7), marble_s, _at(c + Vector3(3.4, 0.75, -2.6), 0.7))
	_col_cyl("StatueArm", 0.6, 1.2, c + Vector3(3.4, 1.0, -2.6), g, "concrete")
	for k in 26:
		var a := rng.randf() * TAU
		var d := rng.randf_range(3.0, 6.0)
		_beam(c + Vector3(cos(a) * d, 0.4, sin(a) * d), c + Vector3(cos(a) * d + rng.randf_range(-0.3, 0.3), 1.2, sin(a) * d + rng.randf_range(-0.3, 0.3)), 0.05, leaf_dead, 4)
	# The porch: four columns, its roof and pediment, lanterns by the door.
	_vis(-14.0, 14.0, 0.0, 0.25, HS + 1.0, HS + 7.0, stone)
	for x: float in [-11.0, -4.5, 4.5, 11.0]:
		_col_cyl("PorchColumn", 0.6, 8.0, Vector3(x, 4.0, HS + 5.0), g, "wood")
		_cy(0.55, 7.6, white, _at(Vector3(x, 4.05, HS + 5.0)), 0.48, 14)
		_bx(Vector3(1.5, 0.4, 1.5), white, _at(Vector3(x, 0.45, HS + 5.0)))
		_bx(Vector3(1.4, 0.4, 1.4), white, _at(Vector3(x, 7.85, HS + 5.0)))
	_vis(-13.0, 13.0, 8.0, 8.8, HS + 1.0, HS + 6.2, trim)
	var ped := PackedVector3Array([Vector3(-13.0, 0, 0), Vector3(13.0, 0, 0), Vector3(-13.0, 0, 0.5), Vector3(13.0, 0, 0.5), Vector3(0, 3.6, 0), Vector3(0, 3.6, 0.5)])
	parts.part(_hull_mesh(ped), white, _at(Vector3(0, 8.8, HS + 5.6)))
	for x: float in [-8.0, 8.0]:
		_lantern_at(Vector3(x, 7.9, HS + 2.0), 1.1)
	# Lantern strings from the porch out to the gate posts, round the drive.
	var gp := [Vector3(-10.0, 4.6, Z1 - 1.0), Vector3(10.0, 4.6, Z1 - 1.0)]
	_lanterns(Vector3(-13.0, 8.6, HS + 6.0), gp[0], 2.0, 2.8)
	_lanterns(Vector3(13.0, 8.6, HS + 6.0), gp[1], 2.0, 2.8)
	var lp: Array = []
	for k in 6:
		var a := TAU * k / 6.0 + PI / 6.0
		var p := c + Vector3(cos(a), 0, sin(a)) * 21.5
		if p.z > HS + 8.0 and p.z < Z1 - 3.0:
			lp.append(_lantern_post(p, g, 6.0, a + PI))
	for k in lp.size() - 1:
		_lanterns(lp[k], lp[k + 1], 1.4)
	# The giant blue-and-white vase on the east lawn, a cracked fountain on
	# the west lawn, the dragon-boat model, dead trees, hedges.
	var v := Vector3(42.0, 0, 54.0)
	_col_cyl("GiantVase", 3.4, 8.0, v + Vector3.UP * 4.0, g, "concrete")
	_col_cyl("GiantVaseNeck", 1.8, 5.0, v + Vector3.UP * 10.5, g, "concrete")
	_vase(v, 6.5)
	_fountain(Vector3(-44.0, 0, 54.0), g)
	_dragon_boat(Vector3(70.0, 0, 52.0), g)
	for p: Vector3 in [Vector3(-70.0, 0, 64.0), Vector3(-30.0, 0, 64.0), Vector3(60.0, 0, 64.0), Vector3(-82.0, 0, -60.0), Vector3(80.0, 0, 64.0)]:
		_dead_tree(p, g)
	for r: Rect2 in [Rect2(-44, Z1 - 2.2, 22, 2.2), Rect2(22, Z1 - 2.2, 22, 2.2)]:
		_blk("Hedge", r.position.x, r.end.x, 0.0, 2.6, r.position.y, r.end.y, hedge, g, "sand")
	# The museum's iron arch over the gate, its name board.
	for x: float in [-9.2, 9.2]:
		_beam(Vector3(x, 4.6, Z1), Vector3(x, 8.8, Z1), 0.12, iron, 6)
	for k in 10:
		var a0 := PI * k / 10.0
		var a1 := PI * (k + 1) / 10.0
		_beam(Vector3(-cos(a0) * 9.2, 8.8 + sin(a0) * 1.6, Z1), Vector3(-cos(a1) * 9.2, 8.8 + sin(a1) * 1.6, Z1), 0.1, iron, 5)
	_vis(-7.6, 7.6, 6.7, 8.3, Z1 - 0.06, Z1 + 0.06, black)
	_vis(-7.8, 7.8, 8.3, 8.45, Z1 - 0.1, Z1 + 0.1, gold)
	_vis(-7.8, 7.8, 6.55, 6.7, Z1 - 0.1, Z1 + 0.1, gold)
	_sign("WARD HEITMANN HOUSE MUSEUM", Vector3(0, 7.5, Z1 - 0.1), Vector3(0, 0, -1), 92, Color(0.95, 0.82, 0.5), g)
	_sign("WARD HEITMANN HOUSE MUSEUM", Vector3(0, 7.5, Z1 + 0.1), Vector3(0, 0, 1), 92, Color(0.95, 0.82, 0.5), g)
	# Foundation planting along the front (dead shrubs, pinned to the wall),
	# mulch beds round the lawn pieces.
	for r: Vector2 in [Vector2(-46.0, -41.5), Vector2(-26.0, -15.0), Vector2(15.0, 21.0), Vector2(35.0, 46.0)]:
		_blk("FrontShrubs", r.x, r.y, 0.0, 1.5, HS + 1.0, HS + 3.0, hedge, g, "sand")
		var bx: Array = []
		var x := r.x + 0.8
		while x < r.y - 0.5:
			bx.append(Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(1.4, 2.0)).rotated(Vector3.UP, rng.randf() * TAU), Vector3(x, 1.0, HS + 2.0)))
			x += rng.randf_range(1.4, 2.0)
		_kit_scatter("FrontBushes", KIT_BUSHES, bx, [], g, 1.0, true)
	for cc: Vector3 in [Vector3(42.0, 0, 54.0), Vector3(-44.0, 0, 54.0), Vector3(70.0, 0, 52.0)]:
		_cy(7.5 if cc.x < 60.0 else 9.5, 0.04, _mat(Color(0.18, 0.12, 0.08), 1.0), Transform3D(Basis.from_scale(Vector3(1, 1, 0.7 if cc.x > 60.0 else 1.0)), cc + Vector3.UP * 0.02), -1.0, 28)
	_sign("LANTERN FESTIVAL", Vector3(0, 9.6, HS + 5.7), Vector3(0, 0, 1), 120, Color(1.0, 0.78, 0.3), g)


func _fountain(at: Vector3, g: Node) -> void:
	_col_cyl("Fountain", 4.2, 1.0, at + Vector3.UP * 0.5, g, "concrete")
	_cy(4.2, 1.0, stone, _at(at + Vector3.UP * 0.5), -1.0, 32)
	_cy(3.8, 0.1, _mat(Color(0.22, 0.21, 0.2), 1.0), _at(at + Vector3.UP * 1.0), -1.0, 32)
	_cy(0.6, 2.8, stone, _at(at + Vector3.UP * 2.0), 0.4, 10)
	_cy(1.8, 0.4, stone, _at(at + Vector3.UP * 3.4), 0.9, 16)
	_ball(0.5, stone, _at(at + Vector3.UP * 4.0), 8)
	_bx(Vector3(0.14, 1.1, 3.6), _mat(Color(0.08, 0.08, 0.08), 1.0), _at(at + Vector3(-2.0, 0.55, 1.4), 0.6))


func _dragon_boat(at: Vector3, g: Node) -> void:
	_cblk("DragonBoat", at.x - 7.0, at.x + 7.0, 0.0, 2.6, at.z - 1.6, at.z + 1.6, g, "wood")
	for x: float in [-5.0, 0.0, 5.0]:
		_vis(at.x + x - 0.3, at.x + x + 0.3, 0.0, 1.2, at.z - 1.4, at.z + 1.4, wood)
	var hull := PackedVector3Array([Vector3(-6.0, 0, -0.6), Vector3(6.0, 0, -0.6), Vector3(-6.0, 0, 0.6), Vector3(6.0, 0, 0.6),
		Vector3(-7.0, 1.4, -1.5), Vector3(7.0, 1.4, -1.5), Vector3(-7.0, 1.4, 1.5), Vector3(7.0, 1.4, 1.5)])
	parts.part(_hull_mesh(hull), lacquer, _at(at + Vector3.UP * 1.2))
	_vis(at.x - 7.0, at.x + 7.0, 2.55, 2.75, at.z - 1.6, at.z + 1.6, gold)
	# The dragon's head and tail, the drum, the paddles along the sides.
	_cy(0.6, 2.6, lacquer, Transform3D(Basis(Vector3.BACK, -0.9), at + Vector3(7.6, 3.4, 0)), 0.35, 8)
	_ball(0.85, _mat(Color(0.2, 0.55, 0.3), 0.4), _at(at + Vector3(8.6, 4.4, 0)), 10)
	_bx(Vector3(1.2, 0.3, 0.8), gold, _at(at + Vector3(9.3, 4.2, 0)))
	for s: float in [-1.0, 1.0]:
		_ball(0.15, _glow(Color(1.0, 0.8, 0.2), 3.0), _at(at + Vector3(8.9, 4.7, s * 0.45)), 6)
	_cy(0.3, 2.2, lacquer, Transform3D(Basis(Vector3.BACK, 0.9), at + Vector3(-7.6, 3.2, 0)), 0.05, 8)
	_cy(0.7, 0.8, _mat(Color(0.85, 0.75, 0.5), 0.6), _at(at + Vector3(4.5, 3.1, 0)), -1.0, 12)
	for k in 6:
		for s: float in [-1.0, 1.0]:
			_beam(at + Vector3(-4.5 + k * 1.6, 2.7, s * 1.4), at + Vector3(-4.8 + k * 1.6, 1.0, s * 2.3), 0.07, wood, 4)


func _dead_tree(at: Vector3, g: Node) -> void:
	var bark := _mat(Color(0.18, 0.15, 0.13), 0.95)
	_col_cyl("DeadTree", 0.8, 6.0, at + Vector3.UP * 3.0, g, "wood")
	_cy(0.8, 9.0, bark, _at(at + Vector3.UP * 4.5), 0.4, 8)
	for k in 6:
		var a := rng.randf() * TAU
		var y := rng.randf_range(4.5, 8.5)
		var p := at + Vector3.UP * y
		var tip := p + Vector3(cos(a) * rng.randf_range(3, 5), rng.randf_range(1.5, 3.5), sin(a) * rng.randf_range(3, 5))
		_beam(p, tip, 0.25, bark, 5)
		_beam(tip, tip + Vector3(cos(a + 0.8) * 1.6, 1.2, sin(a + 0.8) * 1.6), 0.1, bark, 4)


func _west_yard(g0: Node) -> void:
	var g := _group("WestYard", g0)
	# The potting shed (solid), firewood stacked against the house, a
	# wheelbarrow, lantern posts down the yard.
	_blk("Shed", -85.6, -77.6, 0.0, 5.0, 40.0, 46.0, barn, g, "wood")
	var roof := PackedVector3Array([Vector3(-4.6, 0, -3.6), Vector3(4.6, 0, -3.6), Vector3(-4.6, 0, 3.6), Vector3(4.6, 0, 3.6), Vector3(-4.6, 2.4, 0), Vector3(4.6, 2.4, 0)])
	parts.part(_hull_mesh(roof), slate, _at(Vector3(-81.6, 5.0, 43.0)))
	_vis(-77.65, -77.55, 0.0, 3.6, 42.0, 44.0, _mat(Color(0.25, 0.15, 0.1), 0.8))
	_blk("Firewood", -HX - 3.2, -HX - 1.0, 0.0, 2.4, 14.0, 24.0, wood, g, "wood")
	for k in 14:
		_cy(0.3, 2.0, _mat(Color(0.45, 0.32, 0.2), 0.9), Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(-HX - 2.1, 0.35 + (k % 4) * 0.6, 14.6 + (k / 4) * 2.6)), -1.0, 6)
	_prop("box", Vector3(-62.0, 0, 8.0), Vector3(2.0, 1.2, 1.4), Color(0.4, 0.3, 0.2), g, 0.5)
	var a := _lantern_post(Vector3(-56.0, 0, 58.0), g, 6.0, 0.0)
	var b := _lantern_post(Vector3(-64.0, 0, 8.0), g, 6.0, 0.0)
	var c := _lantern_post(Vector3(-82.0, 0, -24.0), g, 6.0, 0.0)
	_lanterns(a, b, 2.0)
	_lanterns(b, c, 1.6)
	_lanterns(b, Vector3(-HX - 1.0, 8.0, 0.0), 1.0)


# ================================================================ boundary
func _boundary(g0: Node) -> void:
	var g := _group("Boundary", g0)
	_iron_fence(Vector3(X0, 0, Z0), Vector3(X0, 0, GAP_W.x))
	_iron_fence(Vector3(X0, 0, GAP_W.y), Vector3(X0, 0, Z1))
	_iron_fence(Vector3(X0, 0, Z0), Vector3(GAP_N.x, 0, Z0))
	_iron_fence(Vector3(GAP_N.y, 0, Z0), Vector3(X1, 0, Z0))
	_iron_fence(Vector3(X1, 0, Z0), Vector3(X1, 0, Z1))
	_iron_fence(Vector3(X0, 0, Z1), Vector3(-10.0, 0, Z1))
	_iron_fence(Vector3(10.0, 0, Z1), Vector3(X1, 0, Z1))
	# The rusted gate (shut), its stone piers and lamps.
	_col_box("Gate", Vector3(20.0, 3.4, 0.6), _at(Vector3(0, 1.7, Z1)), terrain, "metal")
	for k in 40:
		var x := -9.6 + k * 0.5
		var h := 3.2 + 0.8 * sin(PI * absf(x) / 9.6)
		_beam(Vector3(x, 0.2, Z1), Vector3(x, h, Z1), 0.05, rust, 4)
	for y: float in [0.4, 1.6, 2.8]:
		_beam(Vector3(-9.6, y, Z1), Vector3(9.6, y, Z1), 0.07, rust, 4)
	for k in 6:
		var tm := TorusMesh.new()
		tm.inner_radius = 0.3
		tm.outer_radius = 0.42
		parts.part(tm, rust, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-7.5 + k * 3.0, 2.2, Z1)))
	for s: float in [-1.0, 1.0]:
		_blk("GatePier", s * 10.0 - 1.1, s * 10.0 + 1.1, 0.0, 4.6, Z1 - 1.1, Z1 + 1.1, stone, terrain, "concrete")
		_vis(s * 10.0 - 1.3, s * 10.0 + 1.3, 4.6, 5.0, Z1 - 1.3, Z1 + 1.3, stone)
		_ball(0.5, _glow(Color(1.0, 0.7, 0.35), 3.0), _at(Vector3(s * 10.0, 5.5, Z1)), 10)
		_cy(0.35, 0.3, iron, _at(Vector3(s * 10.0, 5.1, Z1)), -1.0, 8)
	# The two broken stretches over the ravine: bent bars, a red-and-white
	# curb at the edge, danger signs, the drop (lethal).
	var stripe := _mat(Color(0.95, 0.2, 0.15), 0.6)
	for k in int(GAP_W.y - GAP_W.x):
		_vis(X0 + 0.2, X0 + 1.0, 0.0, 0.08, GAP_W.x + k, GAP_W.x + k + 1.0, stripe if k % 2 == 0 else white)
	for k in int(GAP_N.y - GAP_N.x):
		_vis(GAP_N.x + k, GAP_N.x + k + 1.0, 0.0, 0.08, Z0 + 0.2, Z0 + 1.0, stripe if k % 2 == 0 else white)
	for e: Vector3 in [Vector3(X0, 0, GAP_W.x), Vector3(X0, 0, GAP_W.y), Vector3(GAP_N.x, 0, Z0), Vector3(GAP_N.y, 0, Z0)]:
		for k in 3:
			var off := Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(-0.6, 0.6))
			_beam(e + off + Vector3.UP * 0.7, e + off + Vector3(rng.randf_range(-1.5, 1.5), 2.0, rng.randf_range(-1.5, 1.5)), 0.05, rust, 4)
	_hazard("RavineW", "lethal", Vector3(X0 - 6.0, -7.0, (GAP_W.x + GAP_W.y) * 0.5), Vector3(5.5, 7.0, (GAP_W.y - GAP_W.x) * 0.5 + 1.0), g)
	_hazard("RavineN", "lethal", Vector3((GAP_N.x + GAP_N.y) * 0.5, -7.0, Z0 - 6.0), Vector3((GAP_N.y - GAP_N.x) * 0.5 + 1.0, 7.0, 5.5), g)
	for p: Array in [[Vector3(X0 + 1.2, 0, GAP_W.x - 1.6), Vector3(1, 0, 0)], [Vector3(X0 + 1.2, 0, GAP_W.y + 1.6), Vector3(1, 0, 0)],
			[Vector3(GAP_N.x - 1.6, 0, Z0 + 1.2), Vector3(0, 0, 1)], [Vector3(GAP_N.y + 1.6, 0, Z0 + 1.2), Vector3(0, 0, 1)]]:
		var at: Vector3 = p[0]
		var f: Vector3 = p[1]
		_cy(0.08, 2.6, iron, _at(at + Vector3.UP * 1.3), -1.0, 5)
		_bx(Vector3(1.5, 1.5, 0.08), _mat(Color(1.0, 0.82, 0.1), 0.6), Transform3D(Basis.looking_at(-f, Vector3.UP) * Basis(Vector3.BACK, PI * 0.25), at + Vector3.UP * 2.7))
		_sign("!", at + Vector3.UP * 2.6 + f * 0.06, f, 100, Color(0.08, 0.08, 0.08), g)


## Iron spear fencing a -> b on a stone base (solid, under Terrain).
func _iron_fence(a: Vector3, b: Vector3) -> void:
	var d := b - a
	var ln := d.length()
	if ln < 0.5:
		return
	var along_x := absf(d.x) > absf(d.z)
	var mid := (a + b) * 0.5
	_col_box("Fence", Vector3(ln, 3.4, 0.6) if along_x else Vector3(0.6, 3.4, ln), _at(mid + Vector3.UP * 1.7), terrain, "metal")
	_bx(Vector3(ln + 0.8, 0.7, 0.8) if along_x else Vector3(0.8, 0.7, ln + 0.8), stone, _at(mid + Vector3.UP * 0.35))
	_bx(Vector3(ln + 0.9, 0.12, 0.9) if along_x else Vector3(0.9, 0.12, ln + 0.9), stone, _at(mid + Vector3.UP * 0.74))
	var n := int(ln / 0.55)
	for i in n + 1:
		var p := a.lerp(b, float(i) / maxf(n, 1)) + Vector3.UP * 0.7
		_beam(p, p + Vector3.UP * 2.3, 0.04, iron, 4)
		_cy(0.09, 0.32, iron, _at(p + Vector3.UP * 2.45), 0.0, 4)
	for y: float in [1.0, 2.6]:
		_beam(a + Vector3.UP * y, b + Vector3.UP * y, 0.05, iron, 4)
	var posts := int(ln / 8.0)
	for i in posts + 1:
		var p := a.lerp(b, float(i) / maxf(posts, 1))
		_bx(Vector3(0.9, 1.6, 0.9), stone, _at(p + Vector3.UP * 0.8))
		_ball(0.3, stone, _at(p + Vector3.UP * 1.8), 6)


# ================================================================ outside
func _outside(g0: Node) -> void:
	var g := _group("Outside", g0)
	var gm := ShaderMaterial.new()
	gm.shader = load("res://shaders/lawn.gdshader")
	gm.set_shader_parameter("grass_a", Color(0.14, 0.18, 0.1))
	gm.set_shader_parameter("grass_b", Color(0.11, 0.15, 0.08))
	# The ravine to the west and north (its floor 16 m down, a creek), its
	# rock face right under the fence; the neighbours east and the street
	# south at the yard's level.
	_own(_mi("RavineW", _box(Vector3(260, 0.5, 600)), gm, _at(Vector3(X0 - 1.2 - 130.0, -16.25, 0))), g)
	_own(_mi("RavineN", _box(Vector3(600, 0.5, 260)), gm, _at(Vector3(40, -16.25, Z0 - 1.2 - 130.0))), g)
	_own(_mi("FaceW", _box(Vector3(1.0, 16.5, Z1 - Z0 + 4.0)), rock, _at(Vector3(X0 - 0.9, -8.0, (Z0 + Z1) * 0.5 - 1.0))), g)
	_own(_mi("FaceN", _box(Vector3(X1 - X0 + 4.0, 16.5, 1.0)), rock, _at(Vector3((X0 + X1) * 0.5, -8.0, Z0 - 0.9))), g)
	_own(_mi("Creek", _box(Vector3(500, 0.1, 6)), water_m, _at(Vector3(40, -15.9, Z0 - 30.0))), g)
	_own(_mi("CreekW", _box(Vector3(6, 0.1, 500)), water_m, _at(Vector3(X0 - 30.0, -15.9, 60))), g)
	for k in 40:
		var p := Vector3(X0 - rng.randf_range(1.5, 8.0), -16.0, rng.randf_range(Z0 - 10, Z1 + 10)) if k % 2 == 0 else Vector3(rng.randf_range(X0 - 10, X1 + 10), -16.0, Z0 - rng.randf_range(1.5, 8.0))
		var s := rng.randf_range(3.0, 7.0)
		_bx(Vector3(s * 1.4, s, s), rock, Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.3, 0.3), rng.randf() * TAU, rng.randf_range(-0.3, 0.3))), p + Vector3.UP * s * 0.4))
	_own(_mi("Neighbours", _box(Vector3(300, 0.5, 600)), gm, _at(Vector3(X1 + 1.2 + 150.0, -0.3, 0))), g)
	_own(_mi("SouthSide", _box(Vector3(X1 - X0 + 2.4, 0.5, 300)), gm, _at(Vector3(0, -0.3, Z1 + 1.2 + 150.0))), g)
	var road := _tex_mat(Color(0.2, 0.2, 0.22), "asphalt", 0.08, 0.6)
	_own(_mi("Street", _box(Vector3(700, 0.1, 14)), road, _at(Vector3(0, 0.0, Z1 + 12.0))), g)
	_own(_mi("Sidewalk", _box(Vector3(700, 0.2, 3.5)), _mat(Color(0.5, 0.49, 0.47), 0.9), _at(Vector3(0, 0.05, Z1 + 3.5))), g)
	var dash: Array = []
	var x := -340.0
	while x < 340.0:
		dash.append(Transform3D(Basis.from_scale(Vector3(3.0, 0.02, 0.25)), Vector3(x, 0.06, Z1 + 12.0)))
		x += 7.0
	_scatter("StreetDash", _box(Vector3.ONE), _mat(Color(0.85, 0.75, 0.3), 0.7), dash, [], g, false)
	# Street lamps (glowing heads), the houses across the street and next
	# door (colonials, a few windows lit).
	for k in 9:
		var lx := -160.0 + k * 40.0
		_cy(0.18, 7.0, iron, _at(Vector3(lx, 3.5, Z1 + 5.6)), -1.0, 6)
		_ball(0.5, _glow(Color(1.0, 0.75, 0.4), 4.0), _at(Vector3(lx, 7.2, Z1 + 5.6)), 8)
	var hi := 0
	for k in 7:
		var hx := -150.0 + k * 50.0 + rng.randf_range(-6, 6)
		_house(Vector3(hx, 0, Z1 + 38.0), PI, Vector3(rng.randf_range(18, 26), rng.randf_range(9, 13), 14), Color.from_hsv(rng.randf_range(0.05, 0.12), rng.randf_range(0.05, 0.2), rng.randf_range(0.55, 0.85)), Color(0.18, 0.18, 0.2), g, hi)
		hi += 1
	for k in 4:
		_house(Vector3(X1 + 40.0 + rng.randf_range(0, 20), 0, -60.0 + k * 40.0), -PI * 0.5, Vector3(rng.randf_range(16, 22), rng.randf_range(9, 12), 14), Color.from_hsv(0.1, 0.1, rng.randf_range(0.6, 0.85)), Color(0.18, 0.18, 0.2), g, hi)
		hi += 1
	var lit: Array = []
	var lcol: Array = []
	for k in 30:
		var fx := -150.0 + rng.randf_range(0, 320)
		lit.append(Transform3D(Basis.from_scale(Vector3(1.6, 1.6, 0.1)), Vector3(fx, rng.randf_range(3, 9), Z1 + 30.9)))
		lcol.append(Color(1.0, 0.72, 0.4) if rng.randf() < 0.5 else Color(0.1, 0.1, 0.12))
	var lm := _vertex_color_mat(0.8)
	lm.emission_enabled = true
	lm.emission_energy_multiplier = 1.4
	_scatter("HouseLights", _box(Vector3.ONE), lm, lit, lcol, g, false)
	# Trees: down in the ravine (their crowns rise past the fence) and
	# round the neighbours.
	var pines: Array = []
	var pcol: Array = []
	var round_t: Array = []
	var rcol: Array = []
	for i in 360:
		var p := Vector3.ZERO
		match i % 4:
			0: p = Vector3(rng.randf_range(X0 - 90, X0 - 6), -16.0, rng.randf_range(-150, 150))
			1: p = Vector3(rng.randf_range(-200, 200), -16.0, rng.randf_range(Z0 - 90, Z0 - 6))
			2: p = Vector3(rng.randf_range(X1 + 12, X1 + 140), 0.0, rng.randf_range(-150, 150))
			_: p = Vector3(rng.randf_range(-200, 200), 0.0, rng.randf_range(Z1 + 60, Z1 + 150))
		var h := rng.randf_range(16, 28)
		var xf := Transform3D(Basis.from_scale(Vector3.ONE * h).rotated(Vector3.UP, rng.randf() * TAU), p)
		var v := rng.randf_range(0.4, 0.65)
		if rng.randf() < 0.55:
			pines.append(xf)
			pcol.append(Color(v * 0.8, v * 0.85, v))
		else:
			round_t.append(xf)
			rcol.append(Color(v * 0.85, v * 0.75, v * 0.7))
	_kit_scatter("Pines", KIT_PINES, pines, pcol, g, 1.0, true)
	_kit_scatter("Trees", KIT_ROUND, round_t, rcol, g, 1.0, true)
	# Overgrowth just outside the fence (the yard edge).
	var bushes: Array = []
	for i in 120:
		var p := Vector3.ZERO
		match i % 3:
			0: p = Vector3(X1 + rng.randf_range(1.5, 4.0), 0, rng.randf_range(Z0, Z1))
			1: p = Vector3(rng.randf_range(X0, X1), 0, Z1 + rng.randf_range(1.5, 2.5))
			_: p = Vector3(rng.randf_range(X0, X1), -0.5, Z0 - rng.randf_range(1.6, 2.6))
		if absf(p.x) < 12.0 and p.z > Z1:
			continue
		bushes.append(Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(2.0, 3.5)).rotated(Vector3.UP, rng.randf() * TAU), p))
	_kit_scatter("Overgrowth", KIT_BUSHES, bushes, [], g, 1.0, true)


# ================================================================ lights
func _lights(g0: Node) -> void:
	var g := _group("Lights", g0)
	var warm := Color(1.0, 0.66, 0.38)
	var red_l := Color(1.0, 0.35, 0.2)
	var dusk := Color(0.6, 0.6, 1.0)
	_light("FoyerHigh", Vector3(0, 18.0, 10.0), warm, 3.0, 34.0, g)
	_light("FoyerLow", Vector3(0, 5.0, 22.0), warm, 2.2, 20.0, g)
	_light("Kitchen", Vector3(-33, 6.0, -8), warm, 2.2, 22.0, g)
	_light("Dining", Vector3(-33, 6.0, 20), warm, 2.2, 22.0, g)
	_light("Library", Vector3(36, 6.0, -14), warm, 2.8, 24.0, g)
	_light("Parlor", Vector3(33, 6.0, 20), warm, 2.2, 22.0, g)
	_light("CellarA", Vector3(-40, -2.4, -6), Color(1.0, 0.7, 0.42), 2.0, 18.0, g)
	_light("CellarB", Vector3(-24, -2.4, 2), Color(1.0, 0.7, 0.42), 1.6, 15.0, g)
	_light("HallW", Vector3(-30, UP + 5.0, -19), warm, 1.6, 22.0, g)
	_light("HallE", Vector3(30, UP + 5.0, -19), warm, 1.6, 22.0, g)
	_light("BedW", Vector3(-32, UP + 6.0, 12), dusk, 1.2, 28.0, g)
	_light("BedE", Vector3(32, UP + 6.0, 12), dusk, 1.2, 28.0, g)
	_light("Conservatory", Vector3(0, 7.0, -40), red_l, 2.2, 24.0, g)
	_light("Passage", Vector3(PASS.get_center().x, 4.0, -38), warm, 1.0, 14.0, g)
	_light("Bay", Vector3(78, 4.5, 2), warm, 2.0, 20.0, g)
	_light("Loft", Vector3(77, LOFT + 3.2, 0), warm, 2.6, 22.0, g)
	_light("ServiceCourt", Vector3(0, 6.0, -63), red_l, 2.4, 28.0, g)
	_light("WestGardenA", Vector3(-36, 6.0, -60), red_l, 2.4, 30.0, g)
	_light("Gazebo", GAZ + Vector3(0, 4.5, 0), red_l, 2.2, 22.0, g)
	_light("InnerEast", Vector3(36, 6.0, -48), red_l, 2.4, 30.0, g)
	_light("OuterEast", Vector3(68, 6.0, -60), red_l, 2.4, 30.0, g)
	_light("DriveW", Vector3(-22, 6.0, 52), warm, 2.6, 34.0, g)
	_light("DriveE", Vector3(22, 6.0, 52), warm, 2.6, 34.0, g)
	_light("WestYard", Vector3(-68, 6.0, 12), red_l, 2.2, 34.0, g)
	_light("EastLane", Vector3(57, 6.0, 4), red_l, 2.2, 30.0, g)


# ================================================================ spawns etc
func _bay_walls(p: Vector3, facing: Vector3, g: Node, m: Material) -> void:
	var f := facing.normalized()
	var b := Basis(Vector3.UP, atan2(-f.x, -f.z))
	_solid_box("BayBack", Vector3(7, 1.6, 0.6), Transform3D(b, p + b * Vector3(0, 0.8, 3.6)), m, g, "concrete")
	for k: float in [-1.0, 1.0]:
		_solid_box("BaySide", Vector3(0.6, 1.6, 5.0), Transform3D(b, p + b * Vector3(k * 3.8, 0.8, 1.4)), m, g, "concrete")
	_own(_mi("BayPaint", _box(Vector3(5.6, 0.02, 6.0)), _mat(Color(0.95, 0.5, 0.1, 0.4), 0.6, 0.0, 0.3), Transform3D(b, p + b * Vector3(0, 0.07, 0.6))), g)


func _spawns(g0: Node) -> void:
	var g := _group("Spawns", g0)
	# Protected starts on permanent floors, cover between them: the
	# driveway gate bay (the statue screens the house), the garden service
	# court (behind the conservatory), the east parlor's fireplace recess,
	# the west pantry.
	_battle_spawn("Spawn1", Vector3(0, 0, Z1 - 8.5), Vector3(0, 0, -1), g)
	_bay_walls(Vector3(0, 0, Z1 - 8.5), Vector3(0, 0, -1), g, stone)
	_battle_spawn("Spawn2", Vector3(0, 0, Z0 + 4.4), Vector3(0, 0, 1), g)
	_bay_walls(Vector3(0, 0, Z0 + 4.4), Vector3(0, 0, 1), g, stone)
	_battle_spawn("Spawn3", Vector3(45.8, 0, 14.0), Vector3(-1, 0, 0), g)
	_own(_mi("BayPaint", _box(Vector3(5.0, 0.02, 7.0)), _mat(Color(0.95, 0.5, 0.1, 0.4), 0.6, 0.0, 0.3), _at(Vector3(46.2, 0.08, 14.0))), g)
	_battle_spawn("Spawn4", Vector3(-21.0, 0, 4.4), Vector3(0, 0, -1), g)
	_own(_mi("BayPaint", _box(Vector3(7.0, 0.02, 5.6)), _mat(Color(0.95, 0.5, 0.1, 0.4), 0.6, 0.0, 0.3), _at(Vector3(-21.0, 0.08, 4.6))), g)


func _pickups(g0: Node) -> void:
	var g := _group("Pickups", g0)
	# The doc's plan: health at the driveway gate bay and the kitchen
	# pantry, turbo in the foyer side bay and at the garden junction,
	# weapons in the library desk recess and on the cellar's dry shelf,
	# special charge in the carriage-house hay loft.
	_battle_pickup("health", Vector3(12.0, 0, 66.0), g)
	_battle_pickup("health", Vector3(-31.0, 0, 3.5), g)
	_battle_pickup("turbo", Vector3(-12.5, 0, -7.0), g)
	_battle_pickup("turbo", Vector3(21.0, 0, -63.0), g)
	_battle_pickup("weapon", Vector3(34.0, 0, HN + 6.0), g)
	_battle_pickup("weapon", Vector3(-45.5, BASE + 0.6, 5.5), g)
	_battle_pickup("special", Vector3(76.0, LOFT, -10.0), g)
	# Behind the foyer's tea crates (ram them open): a homing pack and a
	# turbo.
	_battle_pickup("weapon", Vector3(-12.5, 0, HS - 1.4), g, "homing")
	_battle_pickup("turbo", Vector3(12.5, 0, HS - 1.4), g)
	# Extras on the other approaches (on nav points: open, drivable floor):
	# health in the west yard and the east lane (never upstairs or on the
	# roofs), a special on the master-bedroom perch, turbo on the roof deck
	# and the driveway.
	_battle_pickup("health", Vector3(-72.0, 0, 30.0), g)
	_battle_pickup("health", Vector3(57.0, 0, -6.0), g)
	_battle_pickup("special", Vector3(21.0, UP, 13.0), g)
	_battle_pickup("turbo", Vector3(70.0, CHR, 0.0), g)
	_battle_pickup("turbo", Vector3(-26.0, 0, 48.0), g)
	for p: Vector3 in [Vector3(0, 0, 14.0), Vector3(-34.0, 0, -12.0), Vector3(-36.0, 0, 13.0), Vector3(28.0, 0, 12.0), Vector3(0, UP, -19.0),
			Vector3(-30.0, UP, -6.0), Vector3(-34.0, BASE, -8.0), Vector3(0, 0, -50.0), Vector3(-56.0, 0, -44.0), Vector3(36.0, 0, -50.0),
			Vector3(70.0, 0, -62.0), Vector3(78.0, 0, 4.0), Vector3(26.0, 0, 50.0), Vector3(-76.0, 0, -4.0), Vector3(57.0, 0, 26.0),
			Vector3(PASS.get_center().x, 0, -36.0), Vector3(-36.0, 0, -29.0)]:
		_battle_pickup("weapon", p, g)


func _navs(g0: Node) -> void:
	var g := _group("Nav", g0)
	# (on the ramps the points are no more than ~2.5 m apart in height)
	var pts := {
		# the driveway and front lawns
		"dG": [Vector3(0, 0, 62), ["dSW", "dSE"]],
		"dSW": [Vector3(-15, 0, 61), ["dW"]],
		"dSE": [Vector3(15, 0, 61), ["dE"]],
		"dW": [Vector3(-26, 0, 50), ["dNW", "dLW", "dinB"]],
		"dE": [Vector3(26, 0, 50), ["dNE", "dLE", "parB"]],
		"dNW": [Vector3(-14, 0, 39), ["dDoor", "dinB"]],
		"dNE": [Vector3(14, 0, 39), ["dDoor", "parB"]],
		"dDoor": [Vector3(0, 0, 40), ["fS"]],
		"dLW": [Vector3(-44, 0, 44), ["dWest", "dinB"]],
		"dLE": [Vector3(44, 0, 44), ["dEast"]],
		"dWest": [Vector3(-64, 0, 52), ["yS"]],
		"dEast": [Vector3(58, 0, 40), ["eL3", "chS"]],
		"dinB": [Vector3(-34, 0, 38), ["dnS"]],
		"parB": [Vector3(28, 0, 38), ["pS"]],
		# the foyer and its stairs
		"fS": [Vector3(0, 0, 27), ["fM", "rWf", "rEf"]],
		"fM": [Vector3(0, 0, 13), ["fW", "fE"]],
		"fW": [Vector3(-12.5, 0, -7), ["fN", "kE"]],
		"fE": [Vector3(12.5, 0, -7), ["fN", "lW"]],
		"fN": [Vector3(0, 0, -18), ["cS"]],
		"rWf": [Vector3(-12.5, 0, 27.0), ["rW1"]],
		"rW1": [Vector3(-12.5, _y_stair(17.5), 17.5), ["rW2"]],
		"rW2": [Vector3(-12.5, _y_stair(12.0), 12.0), ["rW3"]],
		"rW3": [Vector3(-12.5, _y_stair(6.5), 6.5), ["rWt"]],
		"rWt": [Vector3(-12.5, UP, 1.0), ["uSW"]],
		"rEf": [Vector3(12.5, 0, 27.0), ["rE1"]],
		"rE1": [Vector3(12.5, _y_stair(17.5), 17.5), ["rE2"]],
		"rE2": [Vector3(12.5, _y_stair(12.0), 12.0), ["rE3"]],
		"rE3": [Vector3(12.5, _y_stair(6.5), 6.5), ["rEt"]],
		"rEt": [Vector3(12.5, UP, 1.0), ["uSE"]],
		# upstairs: the strips, the hallway, the bedrooms, the perch
		"uSW": [Vector3(-12.5, UP, -6), ["uHFW", "bW2"]],
		"uSE": [Vector3(12.5, UP, -6), ["uHFE", "bE2"]],
		"uHFW": [Vector3(-12.5, UP, -19), ["uHC", "uHW", "dT"]],
		"uHFE": [Vector3(12.5, UP, -19), ["uHC", "uHE"]],
		"uHC": [Vector3(0, UP, -19), []],
		"uHW": [Vector3(-34, UP, -19), ["uHW2", "bW1"]],
		"uHW2": [Vector3(-46, UP, -19), []],
		"uHE": [Vector3(34, UP, -19), ["uHE2", "bE1"]],
		"uHE2": [Vector3(46, UP, -19), []],
		"bW1": [Vector3(-32, UP, -9), ["bW2", "bW5"]],
		"bW2": [Vector3(-21, UP, -6), ["bW4"]],
		"bW5": [Vector3(-46, UP, -1), ["bW3"]],
		"bW3": [Vector3(-46, UP, 17), ["bW6"]],
		"bW6": [Vector3(-34, UP, 18), ["bW4"]],
		"bW4": [Vector3(-21, UP, 12), []],
		"bE1": [Vector3(30, UP, -9), ["bE2", "bE6"]],
		"bE2": [Vector3(21, UP, -6), ["bE3"]],
		"bE3": [Vector3(21, UP, 13), ["bE5", "bE7"]],
		"bE6": [Vector3(41, UP, -6), ["bE4"]],
		"bE4": [Vector3(40, UP, 13), ["bE7"]],
		"bE7": [Vector3(31, UP, 17), ["bE5"]],
		"bE5": [Vector3(30, UP, 27), []],
		# the conservatory descent
		"dT": [Vector3(-12.5, UP, -24.5), ["d1"]],
		"d1": [Vector3(-12.5, _y_desc(-30.0), -30.0), ["d2"]],
		"d2": [Vector3(-12.5, _y_desc(-35.5), -35.5), ["d3"]],
		"d3": [Vector3(-12.5, _y_desc(-41.0), -41.0), ["dF"]],
		"dF": [Vector3(-12.5, 0, -49.5), ["cN"]],
		# the conservatory and the secret passage
		"cS": [Vector3(0, 0, -29), ["cW", "cE"]],
		"cW": [Vector3(-5, 0, -40), ["cN"]],
		"cE": [Vector3(11.5, 0, -31), ["cPE"]],
		"cPE": [Vector3(11.5, 0, -44), ["cN", "pE"]],
		"cN": [Vector3(0, 0, -50), ["gSC"]],
		"lN": [Vector3(20.5, 0, -19), ["pM", "lW"]],
		"pM": [Vector3(20.5, 0, -34), ["pE"]],
		"pE": [Vector3(20.5, 0, -45), ["pEnd"]],
		"pEnd": [Vector3(20.5, 0, -51), []],
		# the library and the parlor
		"lW": [Vector3(21, 0, -7), ["lC", "lS"]],
		"lC": [Vector3(27, 0, -13), ["lD", "lE"]],
		"lD": [Vector3(34, 0, HN + 6.0), ["lE"]],
		"lE": [Vector3(42, 0, -13), ["lSE"]],
		"lSE": [Vector3(40, 0, 1), ["lS", "pN"]],
		"lS": [Vector3(27, 0, 3), ["pN"]],
		"pN": [Vector3(30, 0, 12), ["pS", "pE1"]],
		"pS": [Vector3(30, 0, 27), ["pE2"]],
		"pE1": [Vector3(41, 0, 11), ["pE2", "pRec"]],
		"pRec": [Vector3(44.5, 0, 14), []],
		"pE2": [Vector3(41, 0, 22), ["pDoor"]],
		"pDoor": [Vector3(46, 0, 25), ["eL3"]],
		# the kitchen, pantry, dining room
		"kE": [Vector3(-21, 0, -7), ["kC", "wT", "kP"]],
		"kP": [Vector3(-21, 0, -1), ["kS"]],
		"kC": [Vector3(-30, 0, -12), ["kS"]],
		"kS": [Vector3(-38, 0, 2), ["kW", "dnN"]],
		"kW": [Vector3(-44, 0, -1), ["yDoor"]],
		"dnN": [Vector3(-38, 0, 12), ["dnW", "dnE2"]],
		"dnE2": [Vector3(-20, 0, 13), ["dnE"]],
		"dnW": [Vector3(-45, 0, 20), ["dnS"]],
		"dnE": [Vector3(-19.5, 0, 20), ["dnS2"]],
		"dnS": [Vector3(-38, 0, 28), ["dnS2"]],
		"dnS2": [Vector3(-24, 0, 27.5), []],
		# the servants' stair, the cellar, the coal chute
		"wT": [Vector3(-23.5, 0, -20), ["w0"]],
		"w0": [Vector3(-26.5, 0, -20), ["w1"]],
		"w1": [Vector3(-31, _y_well(-31.0), -20), ["w2"]],
		"w2": [Vector3(-36, _y_well(-36.0), -20), ["w3"]],
		"w3": [Vector3(-41, _y_well(-41.0), -20), ["wB"]],
		"wB": [Vector3(-47.5, BASE, -19.5), ["bNW", "c1"]],
		"bNW": [Vector3(-47, BASE, -4), ["bC", "bSW"]],
		"bC": [Vector3(-34, BASE, -8), ["bE"]],
		"bE": [Vector3(-21, BASE, -12), ["bSE"]],
		"bSE": [Vector3(-21, BASE, 0), ["bS"]],
		"bS": [Vector3(-33, BASE, 3), ["bSW"]],
		"bSW": [Vector3(-44, BASE, 0), []],
		"c1": [Vector3(-54, _y_chute(-54.0), -18), ["c2"]],
		"c2": [Vector3(-60, _y_chute(-60.0), -18), ["c3"]],
		"c3": [Vector3(-66, _y_chute(-66.0), -18), ["cT"]],
		"cT": [Vector3(-73.5, 0, -18), ["cX"]],
		"cX": [Vector3(-80, 0, -18), ["yN", "yW1"]],
		# the west yard
		"yDoor": [Vector3(-56, 0, 0), ["yW1", "yW2"]],
		"yW1": [Vector3(-76, 0, -4), ["yW2"]],
		"yW2": [Vector3(-72, 0, 30), ["yS"]],
		"yS": [Vector3(-62, 0, 52), []],
		"yN": [Vector3(-76, 0, -30), ["gYW", "gWS2"]],
		# the west garden
		"gYW": [Vector3(-79, 0, -50), ["gNW"]],
		"gNW": [Vector3(-74, 0, -66), ["gWN"]],
		"gWS2": [Vector3(-56, 0, -30), ["gWW", "gWS"]],
		"gWW": [Vector3(-56, 0, -44), ["gWN2"]],
		"gWN2": [Vector3(-54, 0, -58), ["gWN"]],
		"gWN": [Vector3(-26, 0, -66), ["gSCW", "gWE"]],
		"gWS": [Vector3(-30, 0, -29), ["gWE"]],
		"gWE": [Vector3(-21, 0, -44), []],
		# the service court and the junction
		"gSCW": [Vector3(-10, 0, -63), ["gSC"]],
		"gSC": [Vector3(0, 0, -61), ["gSCE"]],
		"gSCE": [Vector3(13, 0, -62), ["gJ"]],
		"gJ": [Vector3(21, 0, -63), ["gIE3"]],
		# the inner east garden, the moon gate, the gap by the house
		"gIE3": [Vector3(28, 0, -58), ["gIE2", "mgW"]],
		"gIE2": [Vector3(30, 0, -46), ["gIE1", "mgW"]],
		"gIE1": [Vector3(30, 0, -28), ["gGapW"]],
		"gGapW": [Vector3(42, 0, -30), ["gGapE"]],
		"gGapE": [Vector3(56, 0, -30), ["oE1", "eL1"]],
		"mgW": [Vector3(42, 0, MOON_Z), ["mgE"]],
		"mgE": [Vector3(55, 0, MOON_Z), ["oE1", "oE2"]],
		# the outer east garden, the service ramp, the roof deck
		"oE1": [Vector3(58, 0, -42), []],
		"oE2": [Vector3(60, 0, -64), ["srF", "oE3"]],
		"oE3": [Vector3(80, 0, -64), ["oE4"]],
		"oE4": [Vector3(80, 0, -46), ["oE5"]],
		"oE5": [Vector3(80, 0, -26), ["chN"]],
		"srF": [Vector3(70, 0, -58), ["sr1"]],
		"sr1": [Vector3(70, _y_sramp(-48.0), -48.0), ["sr2"]],
		"sr2": [Vector3(70, _y_sramp(-41.5), -41.5), ["sr3"]],
		"sr3": [Vector3(70, _y_sramp(-35.0), -35.0), ["sr4"]],
		"sr4": [Vector3(70, _y_sramp(-28.0), -28.0), ["srT"]],
		"srT": [Vector3(70, CHR, -20.0), ["rf1"]],
		"rf1": [Vector3(70, CHR, -12.0), ["rf2", "rf4"]],
		"rf2": [Vector3(70, CHR, 12.0), ["rf3"]],
		"rf3": [Vector3(76, CHR, 18.0), []],
		"rf4": [Vector3(81, CHR, -8.0), ["rf5"]],
		"rf5": [Vector3(82, CHR, 8.0), []],
		# the east lane, the carriage bay, the loft
		"eL1": [Vector3(57, 0, -14), ["eL2"]],
		"eL2": [Vector3(57, 0, 6), ["eL3"]],
		"eL3": [Vector3(57, 0, 26), ["chS"]],
		"chN": [Vector3(80, 0, -16), ["chM"]],
		"chM": [Vector3(78, 0, 4), ["chS2"]],
		"chS2": [Vector3(78, 0, 18), ["chS"]],
		"chS": [Vector3(72, 0, 28), ["lr0"]],
		"lr0": [Vector3(68, 0, 21), ["lr1"]],
		"lr1": [Vector3(68, _y_loft(12.0), 12.0), ["lr2"]],
		"lr2": [Vector3(68, _y_loft(5.0), 5.0), ["lrT"]],
		"lrT": [Vector3(68, LOFT, -2.5), ["lf1"]],
		"lf1": [Vector3(72, LOFT, -12.0), ["lf2"]],
		"lf2": [Vector3(76, LOFT, -4.0), ["lf3"]],
		"lf3": [Vector3(76, LOFT, 14.0), []],
	}
	for id in pts:
		_nav(id, pts[id][0], pts[id][1], g)


func _y_stair(z: float) -> float:
	return UP * (RF - z) / (RF - RT)


func _y_desc(z: float) -> float:
	return UP * (z - DESC) / (CONS.end.y - DESC)


func _y_well(x: float) -> float:
	return BASE + 8.0 * (x - WELL.position.x) / WELL.size.x


func _y_chute(x: float) -> float:
	return BASE + 8.0 * (CHUTE.end.x - x) / CHUTE.size.x


func _y_loft(z: float) -> float:
	return LOFT * (18.0 - z) / 20.0


func _y_sramp(z: float) -> float:
	return CHR * (z + 54.0) / 34.0
