extends "res://tools/arena_kit.gd"
## Battlesville arena 4: Groton Trailer Park, "Fire Walk" (Rauel's
## Battlesville doc, arena 4; concept-art direction A4). A seaside trailer
## park on the river at dusk, a summer cookout gone wild: burning trailer
## shells, string lights, smoke. Nine districts:
##   the gravel loop (x = +-38, z = +-30, 14 m wide): the permanent circuit,
##     parked burned wrecks with drivable hoods, a burning tyre that rolls
##     along the north road
##   the fire pit common inside it: the communal bonfire (a stone ring,
##     heat round it), the two Fire Walk lanes either side of it (ash strips
##     of coal beds that flare one after another, west to east on the north
##     lane and east to west on the south one: the quick way across), the
##     picnic-table cover and the grills, tiki torches, the giant
##     marshmallow on a stick
##   the west trailers (four, the last a burned shell) and the east trailers
##     (three, the last burned): you drive through each one, front door to
##     back door (counters, a sofa, a weak ceiling panel that comes down on
##     you), lanes between them, decks with steps (ramps) under awnings,
##     back lanes along the fence (a brush fire creeps up the west one)
##   the clubhouse (north): its frontage and porch, an office you drive
##     through (front door, reception wall, the rear room with the health,
##     the back door, a broken window out to the east); a collapsed trailer
##     leans on it as the ramp up to its roof
##   the transfer gantry: from the clubhouse roof a steel catwalk crosses
##     the north-east yard and runs south along the east trailers' roofs to
##     the water-tower platform (south-east: special charge under the tank,
##     legs as firing windows, a service ramp down to the west)
##   the propane yard and service lane (south): three tanks in a fenced
##     yard open to the lane (they hiss and glow when you come close, then
##     blow), the lane along the seawall, its fence broken in one place over
##     the river (lethal, marked)
##   the drained pool (south-west): a tiled bowl you drop into and drive out
##     of at either end, the diving board as a launch, burst pipes that spit
##     hot water, the pump shed, the service pad (spawn, health)
##   the west and east gravel yards: the boat on its trailer, firewood
## Spawns: west gravel, east gravel, the pool service pad, the clubhouse
## rear. The doc's 85 x 70 m at about 1.9x: 164 x 146.
## Run: godot --headless --path . --script res://tools/build_battle_trailer_park.gd

const CP := preload("res://tools/concept_parts.gd")

const X0 := -82.0
const X1 := 82.0
const Z0 := -82.0
const Z1 := 68.0
const RX := 38.0            # the gravel loop's centre lines
const RZ := 30.0
const RH := 7.0             # its half width
const CLUB := Rect2(-24, -66, 48, 20)
const ROOF_Y := 7.0         # clubhouse roof, gantry, tower platform
const GX := 61.0            # the gantry's centre line (x)
const DECK := Rect2(52, 44, 24, 16)
const TANK := Vector2(64, 52)
const YARD := Rect2(-16, 43, 32, 12)
const POOL := Rect2(-70, 40, 34, 20)
const POOL_Y := -4.0
const GAP := Vector2(-30, -20)        # the broken seawall fence (x)
const WROW := [-44.0, -24.0, -4.0, 16.0]
const EROW := [-44.0, -24.0, -4.0]
const T_TOP := 6.3          # trailer roofs (the gantry sits on the east ones)
const SEA_Y := -6.0

var parts := CP.new()
var terrain: Node3D
var gravel: StandardMaterial3D
var dirt: ShaderMaterial
var lawn: ShaderMaterial
var ash: StandardMaterial3D
var concrete: StandardMaterial3D
var tile: ShaderMaterial
var wood: StandardMaterial3D
var plank: StandardMaterial3D
var floor_wood: StandardMaterial3D
var grate: StandardMaterial3D
var steel: StandardMaterial3D
var safety: StandardMaterial3D
var rust: StandardMaterial3D
var charred: StandardMaterial3D
var stone: ShaderMaterial
var roof_m: StandardMaterial3D
var trim: StandardMaterial3D
var chain: ShaderMaterial
var bulb_cols := [Color(1.0, 0.72, 0.32), Color(1.0, 0.72, 0.32), Color(1.0, 0.35, 0.3), Color(1.0, 0.72, 0.32), Color(0.4, 0.85, 0.5), Color(1.0, 0.72, 0.32), Color(0.45, 0.6, 1.0), Color(1.0, 0.5, 0.75)]
var _bulb_i := 0
var _ts := 1.0
var _tz := 0.0


func _configure() -> void:
	OUT = "res://scenes/battle/trailer_park.tscn"
	TRACK_ID = "battle_trailer_park"
	TRACK_NAME = "Groton Trailer Park"
	ARENA = true
	USE_TERRAIN = false
	# Late evening going on night: the last of the sunset low over the river
	# (south-west, behind the bridge), a deep blue sky, firelight.
	SUN = {"color": Color(1.0, 0.6, 0.4), "energy": 0.5, "rot": Vector3(-14, 315, 0)}
	SKY = {"top": Color(0.06, 0.08, 0.2), "horizon": Color(0.16, 0.15, 0.27), "ground": Color(0.05, 0.05, 0.07)}
	LOOK = {"sky": "qwantani_dusk_2_puresky", "sky_energy": 0.3, "sun_energy": 0.55, "ambient": 0.3, "warmth": 0.3,
		"haze": 0.0007, "saturation": 1.15, "ao": 1.8, "min_sun": 14.0}


func _features() -> void:
	var g := _group("TrailerPark")
	terrain = _group("Terrain", g)
	gravel = _tex_mat(Color(0.62, 0.58, 0.52), "sand", 0.2, 0.95)
	dirt = ShaderMaterial.new()
	dirt.shader = load("res://shaders/dirt_floor.gdshader")
	dirt.set_shader_parameter("base_color", Color(0.4, 0.31, 0.22))
	dirt.set_shader_parameter("dark_color", Color(0.26, 0.19, 0.13))
	lawn = ShaderMaterial.new()
	lawn.shader = load("res://shaders/lawn.gdshader")
	lawn.set_shader_parameter("grass_a", Color(0.31, 0.38, 0.17))
	lawn.set_shader_parameter("grass_b", Color(0.23, 0.29, 0.12))
	lawn.set_shader_parameter("stripe", 9.0)
	ash = _tex_mat(Color(0.2, 0.18, 0.17), "sand", 0.25, 1.0)
	concrete = _tex_mat(Color(0.72, 0.7, 0.66), "sand", 0.14, 0.9)
	tile = CP.blocks(Color(0.5, 0.74, 0.95), Color(0.44, 0.67, 0.9), Color(0.9, 0.93, 0.96), Vector2(1.1, 1.1), 0.06)
	wood = _tex_mat(Color(0.58, 0.42, 0.28), "planks", 0.3, 0.85)
	plank = _tex_mat(Color(0.62, 0.48, 0.34), "planks", 0.35, 0.85)
	floor_wood = _tex_mat(Color(0.55, 0.4, 0.27), "planks", 0.45, 0.8)
	grate = _tex_mat(Color(0.46, 0.48, 0.5), "asphalt", 0.5, 0.55, 0.6)
	steel = _mat(Color(0.36, 0.38, 0.4), 0.5, 0.7)
	safety = _mat(Color(0.95, 0.72, 0.12), 0.6, 0.2)
	rust = _mat(Color(0.5, 0.27, 0.14), 0.9, 0.35)
	charred = _mat(Color(0.11, 0.09, 0.08), 0.95)
	stone = CP.blocks(Color(0.55, 0.53, 0.5), Color(0.45, 0.44, 0.42), Color(0.25, 0.24, 0.23), Vector2(1.6, 0.8), 0.07)
	roof_m = _tex_mat(Color(0.7, 0.71, 0.72), "asphalt", 0.3, 0.6, 0.4)
	trim = _mat(Color(0.95, 0.94, 0.9), 0.7)
	chain = ShaderMaterial.new()
	chain.shader = load("res://shaders/net.gdshader")
	chain.set_shader_parameter("color", Color(0.4, 0.43, 0.46))
	chain.set_shader_parameter("cell", 0.7)
	chain.set_shader_parameter("cord", 0.09)
	_ground(g)
	_boundary(g)
	_outside(g)
	_loop(g)
	_common(g)
	_west_row(g)
	_east_row(g)
	_clubhouse(g)
	_collapsed(g)
	_gantry(g)
	_tower(g)
	_propane(g)
	_pool(g)
	_yards(g)
	_lights(g)
	_spawns(g)
	_pickups(g)
	_navs(g)
	parts.flush(_group("Parts", g), _root)
	_manager("BattleManager", "res://scripts/battle/battle_manager.gd", {
		"arena_id": "trailer_park", "arena_name": "Groton Trailer Park", "arena_title": "Fire Walk",
		"music_track": "beach", "kill_height": -9.0})


# ---------------------------------------------------------------- helpers
## A collision box with no mesh (its look is built from parts).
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


## A 45-degree deflector in an inside corner (a block against the fence):
## a short wall from `a` to `b` (on the two faces), so a car slides out of
## the corner instead of nosing into it.
func _corner(a: Vector3, b: Vector3, mat: Material, parent: Node, h := 1.6) -> void:
	var d := Vector3(b.x - a.x, 0, b.z - a.z)
	var xf := Transform3D(Basis.looking_at(d.normalized(), Vector3.UP), (a + b) * 0.5 + Vector3.UP * h * 0.5)
	_solid_box("CornerFill", Vector3(0.8, h, d.length() + 0.4), xf, mat, parent, "concrete")


## A batched box (looks only).
func _bx(size: Vector3, mat: Material, xf: Transform3D) -> void:
	parts.part(_box(size), mat, xf)


func _at(p: Vector3, yaw := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw), p)


## A batched cylinder (looks only), standing at `p` (its middle).
func _cy(r: float, h: float, mat: Material, xf: Transform3D, top := -1.0, segs := 12) -> void:
	parts.part(_cyl(r, h, top, segs), mat, xf)


func _beam(a: Vector3, b: Vector3, r: float, mat: Material, segs := 6) -> void:
	if a.distance_to(b) > 0.02:
		parts.beam(a, b, r, mat, segs)


## A painted sign / lettering (one-sided: it doesn't read mirrored from
## behind).
func _sign(text: String, pos: Vector3, facing: Vector3, size := 120, color := Color.WHITE, parent: Node = null) -> Label3D:
	var l := _label(text, pos, facing, size, color, parent)
	l.double_sided = false
	return l


## A glowing material (lamps, windows, flames).
func _glow(c: Color, e := 2.0) -> StandardMaterial3D:
	return _mat(c, 0.6, 0.0, e)


## A chain-link fence a -> b (flat): posts, rails, the see-through mesh; its
## collision `ch` tall (under the Terrain node: the camera pulls in).
func _chain_fence(a: Vector3, b: Vector3, h: float, ch: float) -> void:
	var d := Vector3(b.x - a.x, 0, b.z - a.z)
	var length := d.length()
	if length < 0.2:
		return
	var bs := Basis.looking_at(d.normalized(), Vector3.UP)
	var mid := (a + b) * 0.5
	_col_box("Fence", Vector3(0.25, ch, length), Transform3D(bs, mid + Vector3.UP * ch * 0.5), terrain, "metal")
	_bx(Vector3(0.05, h, length), chain, Transform3D(bs, mid + Vector3.UP * h * 0.5))
	for y: float in [0.15, h - 0.05]:
		_beam(a + Vector3.UP * y, b + Vector3.UP * y, 0.07, steel)
	var n := maxi(int(length / 3.5), 1)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		_cy(0.1, h + 0.2, steel, _at(p + Vector3.UP * (h + 0.2) * 0.5), -1.0, 6)


## A railing a -> b (decks, the gantry, the roof): a solid bar you can see,
## posts and two rails; collision `h` tall under Terrain.
func _railing(a: Vector3, b: Vector3, h := 1.1, mat: Material = null) -> void:
	var m := mat if mat else safety
	var d := b - a
	var flat := Vector3(d.x, 0, d.z)
	if flat.length() < 0.2:
		return
	var bs := Basis.looking_at(flat.normalized(), Vector3.UP)
	var slope := atan2(d.y, flat.length())
	var bx := bs * Basis(Vector3.RIGHT, slope)
	var mid := (a + b) * 0.5
	_col_box("Railing", Vector3(0.2, h, d.length()), Transform3D(bx, mid + Vector3.UP * h * 0.5), terrain, "metal")
	for y: float in [h * 0.5, h]:
		_beam(a + Vector3.UP * y, b + Vector3.UP * y, 0.06, m)
	var n := maxi(int(d.length() / 2.5), 1)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		_beam(p, p + Vector3.UP * h, 0.05, m, 5)


## A string of party lights a -> b sagging `sag` in the middle.
func _string(a: Vector3, b: Vector3, sag: float, spacing := 1.5) -> void:
	var n := maxi(int(a.distance_to(b) / spacing), 2)
	var prev := a
	var wire := _mat(Color(0.05, 0.05, 0.05), 0.6)
	for i in range(1, n + 1):
		var t := float(i) / n
		var p := a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
		_beam(prev, p, 0.025, wire, 4)
		if i < n:
			var c: Color = bulb_cols[_bulb_i % bulb_cols.size()]
			_bulb_i += 1
			parts.part(_sphere(0.13, 6), _glow(c, 1.7), _at(p + Vector3.DOWN * 0.18))
		prev = p


## A fire (scripts/battle/trailer_park_fire.gd) at `xf`.
func _fire(node_name: String, xf: Transform3D, settings: Dictionary, parent: Node) -> Node3D:
	var f := Node3D.new()
	f.name = node_name
	f.set_script(load("res://scripts/battle/trailer_park_fire.gd"))
	for k in settings:
		f.set(k, settings[k])
	f.transform = xf
	_own(f, parent)
	return f


## A propane tank that goes up (Washington Park's fuel-car set piece: a
## leak hiss and a flickering glow, then the blast).
func _blast(node_name: String, at: Vector3, parent: Node) -> void:
	var bl := Node3D.new()
	bl.name = node_name
	bl.set_script(load("res://scripts/battle/battle_blast.gd"))
	bl.set("kind", "car")
	bl.set("trigger", 10.0)
	bl.set("radius", 11.0)
	bl.set("damage", 24.0)
	bl.set("knock", 12.0)
	bl.set("warn", 1.8)
	bl.set("rearm", 30.0)
	bl.position = at
	_own(bl, parent)


## A weak ceiling panel over a trailer's hall: it sags, rattles with dust
## when you're under it, then comes down (Washington Park's loose-tile set
## piece). `at` is on the floor.
func _panel(node_name: String, at: Vector3, col: Color, parent: Node) -> void:
	var bl := Node3D.new()
	bl.name = node_name
	bl.set_script(load("res://scripts/battle/battle_blast.gd"))
	bl.set("kind", "drop")
	bl.set("trigger", 3.4)
	bl.set("radius", 3.6)
	bl.set("damage", 15.0)
	bl.set("knock", 6.0)
	bl.set("warn", 1.3)
	bl.set("rearm", 16.0)
	bl.set("drop_height", 5.3)
	bl.position = at
	var piece := Node3D.new()
	piece.name = "Piece"
	piece.position = Vector3.UP * 5.3
	piece.add_child(_mi("Panel", _box(Vector3(5.0, 0.3, 4.4)), _mat(col.darkened(0.25), 0.9), Transform3D(Basis(Vector3.RIGHT, 0.06), Vector3.ZERO)))
	piece.add_child(_mi("Crack", _box(Vector3(4.6, 0.05, 0.12)), _mat(Color(0.15, 0.12, 0.1), 0.9), Transform3D(Basis(Vector3.UP, 0.5), Vector3(0, -0.17, 0))))
	bl.add_child(piece)
	_own(bl, parent)
	_sfx_loop(node_name + "Creak", "res://assets/sfx/creak_loop.wav", at + Vector3.UP * 4.0, -16.0, 4.0, parent)


## A cooler you can send flying (scripts/breakable_prop.gd), with its lid.
func _cooler(at: Vector3, yaw: float, col: Color, parent: Node) -> void:
	var p := RigidBody3D.new()
	p.name = "Cooler"
	p.set_script(load("res://scripts/breakable_prop.gd"))
	p.set("size", Vector3(1.5, 1.0, 0.95))
	p.set("color", col)
	p.set("shape_kind", "box")
	p.transform = _at(at, yaw)
	p.add_child(_mi("Lid", _box(Vector3(1.56, 0.22, 1.0)), _mat(Color(0.95, 0.95, 0.93), 0.6), _at(Vector3(0, 1.08, 0))))
	p.add_child(_mi("Handle", _box(Vector3(0.9, 0.08, 0.12)), _mat(Color(0.2, 0.2, 0.2), 0.6), _at(Vector3(0, 1.25, 0))))
	_own(p, parent)


## A pink lawn flamingo (a thin solid post where its legs are).
func _flamingo(at: Vector3, yaw: float, parent: Node) -> void:
	var pink := _mat(Color(1.0, 0.42, 0.62), 0.5)
	var b := Basis(Vector3.UP, yaw)
	_col_cyl("Flamingo", 0.35, 2.2, at + Vector3.UP * 1.1, parent)
	for s: float in [-0.12, 0.12]:
		_beam(at + b * Vector3(s, 0, 0), at + b * Vector3(s * 0.5, 1.15, 0), 0.03, _mat(Color(0.15, 0.15, 0.15), 0.5), 4)
	parts.part(_sphere(0.5, 8), pink, Transform3D(b * Basis.from_scale(Vector3(0.75, 0.62, 1.15)), at + b * Vector3(0, 1.45, 0.1)))
	_beam(at + b * Vector3(0, 1.6, -0.35), at + b * Vector3(0, 2.25, -0.55), 0.09, pink, 5)
	parts.part(_sphere(0.19, 6), pink, _at(at + b * Vector3(0, 2.32, -0.62)))
	_beam(at + b * Vector3(0, 2.3, -0.75), at + b * Vector3(0, 2.12, -0.98), 0.05, _mat(Color(0.12, 0.1, 0.1), 0.5), 4)
	parts.part(_sphere(0.3, 6), pink, Transform3D(b * Basis.from_scale(Vector3(0.6, 0.4, 1.0)), at + b * Vector3(0, 1.55, 0.6)))


## A plastic lawn chair, half melted (solid, low).
func _chair(at: Vector3, yaw: float, col: Color, parent: Node, melted := true) -> void:
	var b := Basis(Vector3.UP, yaw)
	var m := _mat(col, 0.45)
	_col_box("Chair", Vector3(1.4, 1.0, 1.4), Transform3D(b, at + Vector3.UP * 0.5), parent)
	var droop := 0.35 if melted else 0.0
	_bx(Vector3(1.3, 0.12, 1.3), m, Transform3D(b * Basis(Vector3.RIGHT, droop * 0.4), at + Vector3.UP * (0.75 - droop * 0.3)))
	_bx(Vector3(1.3, 1.2, 0.12), m, Transform3D(b * Basis(Vector3.RIGHT, -0.25 - droop), at + b * Vector3(0, 1.25 - droop, 0.65)))
	for sx: float in [-0.55, 0.55]:
		for sz: float in [-0.55, 0.55]:
			_beam(at + b * Vector3(sx, 0, sz), at + b * Vector3(sx, 0.72 - droop * (0.6 if sz > 0.0 else 0.1), sz), 0.05, m, 4)


## A picnic table and its benches (solid cover).
func _picnic(at: Vector3, yaw: float, parent: Node) -> void:
	var b := Basis(Vector3.UP, yaw)
	_col_box("PicnicTable", Vector3(4.6, 1.9, 4.0), Transform3D(b, at + Vector3.UP * 0.95), parent, "wood")
	_bx(Vector3(4.6, 0.18, 1.8), wood, Transform3D(b, at + Vector3.UP * 1.85))
	for s: float in [-1.0, 1.0]:
		_bx(Vector3(4.6, 0.16, 0.7), wood, Transform3D(b, at + b * Vector3(0, 1.05, s * 1.6)))
		for e: float in [-1.6, 1.6]:
			_beam(at + b * Vector3(e, 0, s * 1.7), at + b * Vector3(e, 1.8, s * 0.2), 0.09, wood, 4)
	# (scorched)
	_bx(Vector3(2.0, 0.02, 1.2), charred, Transform3D(b, at + b * Vector3(0.8, 1.95, -0.1)))


## A kettle grill, coals glowing.
func _grill(at: Vector3, parent: Node) -> void:
	_col_cyl("Grill", 1.15, 2.6, at + Vector3.UP * 1.3, parent)
	var black := _mat(Color(0.08, 0.08, 0.09), 0.35, 0.6)
	parts.part(_sphere(1.15, 12), black, Transform3D(Basis.from_scale(Vector3(1, 0.62, 1)), at + Vector3.UP * 1.9))
	_cy(1.05, 0.08, _glow(Color(1.0, 0.35, 0.08), 3.0), _at(at + Vector3.UP * 2.25))
	parts.part(_sphere(1.12, 12), black, Transform3D(Basis(Vector3.RIGHT, -0.9) * Basis.from_scale(Vector3(1, 0.5, 1)), at + Vector3(0, 2.6, 0.9)))
	for k in 3:
		var a := TAU * k / 3.0
		_beam(at + Vector3(cos(a) * 0.95, 0, sin(a) * 0.95), at + Vector3(cos(a) * 0.6, 1.6, sin(a) * 0.6), 0.06, black, 4)


## A tiki torch: a solid bamboo pole, its flame (glowing).
func _tiki(at: Vector3, parent: Node) -> void:
	_col_cyl("Tiki", 0.2, 3.2, at + Vector3.UP * 1.6, parent)
	_cy(0.12, 3.0, _mat(Color(0.62, 0.48, 0.26), 0.8), _at(at + Vector3.UP * 1.5), -1.0, 6)
	_cy(0.28, 0.6, _mat(Color(0.45, 0.33, 0.16), 0.9), _at(at + Vector3.UP * 3.2), 0.2, 8)
	parts.part(_cyl(0.0, 0.9, 0.26, 8), _glow(Color(1.0, 0.55, 0.15), 4.0), _at(at + Vector3.UP * 3.9))
	parts.part(_cyl(0.0, 0.5, 0.15, 6), _glow(Color(1.0, 0.85, 0.4), 5.0), _at(at + Vector3.UP * 3.75))


## A burned-out car: a sloped hood you can drive up, a roof too high to.
func _wreck(node_name: String, at: Vector3, yaw: float, col: Color, parent: Node) -> void:
	var body := _mat(col, 0.9, 0.3)
	var g := _group(node_name, parent)
	var b := Basis(Vector3.UP, yaw)
	var hw := 2.6
	var pts := PackedVector3Array([
		Vector3(-hw, 0.4, -5.8), Vector3(hw, 0.4, -5.8), Vector3(-hw, 0.4, 5.8), Vector3(hw, 0.4, 5.8),
		Vector3(-hw, 0.55, -5.8), Vector3(hw, 0.55, -5.8),
		Vector3(-hw, 2.7, -1.6), Vector3(hw, 2.7, -1.6),
		Vector3(-hw, 2.7, 5.8), Vector3(hw, 2.7, 5.8)])
	_hull_body("Body", pts, Transform3D(b, at), body, g, "metal")
	var cab := PackedVector3Array([
		Vector3(-hw + 0.2, 2.7, -1.6), Vector3(hw - 0.2, 2.7, -1.6), Vector3(-hw + 0.2, 2.7, 4.2), Vector3(hw - 0.2, 2.7, 4.2),
		Vector3(-hw + 0.4, 4.9, 0.0), Vector3(hw - 0.4, 4.9, 0.0), Vector3(-hw + 0.4, 4.9, 3.4), Vector3(hw - 0.4, 4.9, 3.4)])
	_hull_body("Cabin", cab, Transform3D(b, at), charred, g, "metal")
	for s: float in [-1.0, 1.0]:
		for z: float in [-3.8, 3.6]:
			parts.part(_cyl(1.1, 0.7, -1.0, 12), _mat(Color(0.06, 0.06, 0.06), 0.9), Transform3D(b * Basis(Vector3.FORWARD, PI * 0.5), at + b * Vector3(s * (hw - 0.1), 0.85, z)))
	for k in 6:
		var s2 := 1.0 if rng.randf() < 0.5 else -1.0
		_bx(Vector3(rng.randf_range(0.8, 2.2), rng.randf_range(0.4, 1.1), 0.04), rust, Transform3D(b, at + b * Vector3(s2 * (hw + 0.02), rng.randf_range(1.0, 2.2), rng.randf_range(-4.5, 4.5))))
	_bx(Vector3(hw * 2.0 - 0.6, 0.04, 3.4), charred, Transform3D(b, at + b * Vector3(0, 2.72, 2.0)))


# ---------------------------------------------------------------- the ground
func _ground(g0: Node) -> void:
	var g := _group("Ground", g0)
	# Dirt everywhere (with the pool cut out), then gravel, lawn and ash
	# laid on it (a few centimetres up: no shared faces).
	var p := POOL
	_floor("Dirt", Rect2(X0, Z0, X1 - X0, p.position.y - Z0), -0.06, dirt, g, "sand")
	_floor("DirtPW", Rect2(X0, p.position.y, p.position.x - X0, p.size.y), -0.06, dirt, g, "sand")
	_floor("DirtPE", Rect2(p.end.x, p.position.y, X1 - p.end.x, p.size.y), -0.06, dirt, g, "sand")
	_floor("DirtS", Rect2(X0, p.end.y, X1 - X0, Z1 - p.end.y), -0.06, dirt, g, "sand")
	# The gravel loop and the other gravel: the frontage, the clubhouse's
	# back yard, the yards south, the service lane.
	var gr := [Rect2(-RX - RH, -RZ - RH, (RX + RH) * 2.0, RH * 2.0), Rect2(-RX - RH, RZ - RH, (RX + RH) * 2.0, RH * 2.0),
		Rect2(-RX - RH, -RZ + RH, RH * 2.0, (RZ - RH) * 2.0), Rect2(RX - RH, -RZ + RH, RH * 2.0, (RZ - RH) * 2.0),
		Rect2(-24, -46, 48, 9), Rect2(-24, Z0, 48, -66.0 - Z0), Rect2(-32, 37, 16, 21), Rect2(16, 37, 36, 21),
		Rect2(-32, 58, 114, 10), Rect2(X0, 20, X0 * -1.0 - 45.0, 17)]
	var i := 0
	for r: Rect2 in gr:
		_floor("Gravel%d" % i, r, 0.0, gravel, g, "sand", 0.3)
		i += 1
	# Lawn: the common, the trailer lanes, odd patches.
	_floor("Common", Rect2(-RX + RH, -RZ + RH, (RX - RH) * 2.0, (RZ - RH) * 2.0), -0.03, lawn, g, "grass", 0.3)
	var lw := [Rect2(-71, -38, 20, 8), Rect2(-71, -18, 20, 8), Rect2(-71, 2, 20, 8), Rect2(51, -38, 20, 8), Rect2(51, -18, 20, 8),
		Rect2(-70, -74, 14, 9), Rect2(30, -76, 18, 8), Rect2(46, 2, 9, 30), Rect2(-46, -54.5, 12, 5)]
	i = 0
	for r: Rect2 in lw:
		_floor("Lawn%d" % i, r, -0.03, lawn, g, "grass", 0.3)
		i += 1
	# Potholes and oil on the gravel (flat, looks only).
	var mud := _mat(Color(0.14, 0.11, 0.09, 0.85), 0.25, 0.1)
	for k in 26:
		var side := rng.randi() % 4
		var q: Vector3
		match side:
			0:
				q = Vector3(rng.randf_range(-40, 40), 0.012, -RZ + rng.randf_range(-5, 5))
			1:
				q = Vector3(rng.randf_range(-40, 40), 0.012, RZ + rng.randf_range(-5, 5))
			2:
				q = Vector3(-RX + rng.randf_range(-5, 5), 0.012, rng.randf_range(-25, 25))
			_:
				q = Vector3(RX + rng.randf_range(-5, 5), 0.012, rng.randf_range(-25, 25))
		var r := rng.randf_range(0.8, 2.2)
		parts.part(_cyl(1.0, 0.01, -1.0, 12), mud, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(r, 1.0, r * rng.randf_range(0.6, 1.0))), q))
	# Pebbles along the loop's edges.
	var peb := _mat(Color(0.6, 0.57, 0.52), 0.9)
	for k in 260:
		var q2 := Vector3(rng.randf_range(-46, 46), 0.04, rng.randf_range(-38, 38))
		if absf(q2.x) < RX - RH - 0.5 and absf(q2.z) < RZ - RH - 0.5:
			continue
		var s := rng.randf_range(0.1, 0.28)
		parts.part(_sphere(1.0, 5), peb, Transform3D(Basis.from_scale(Vector3(s, s * 0.5, s * 1.2)).rotated(Vector3.UP, rng.randf() * TAU), q2))


# ---------------------------------------------------------------- the edge
func _boundary(g0: Node) -> void:
	var g := _group("Boundary", g0)
	var h := 5.0
	var ch := 6.0
	# North, west, east: tall chain-link (the camera pulls in at it).
	_chain_fence(Vector3(X0, 0, Z0 - 0.2), Vector3(X1, 0, Z0 - 0.2), h, ch)
	_chain_fence(Vector3(X0 - 0.2, 0, Z0), Vector3(X0 - 0.2, 0, Z1), h, ch)
	_chain_fence(Vector3(X1 + 0.2, 0, Z0), Vector3(X1 + 0.2, 0, Z1), h, ch)
	# The seawall along the river (south), a curb and a fence on it, broken
	# in one place: the drop to the river is lethal there.
	var wall_top := 0.6
	var wall_d := 9.0 + wall_top
	for r: Vector2 in [Vector2(-700, GAP.x), Vector2(GAP.y, 700)]:
		var w := r.y - r.x
		_solid_box("Seawall", Vector3(w, wall_d, 1.4), Transform3D(Basis.IDENTITY, Vector3((r.x + r.y) * 0.5, wall_top - wall_d * 0.5, Z1 + 0.7)), stone, terrain, "concrete")
	_solid_box("SeawallBroken", Vector3(GAP.y - GAP.x, 7.5, 1.4), Transform3D(Basis.IDENTITY, Vector3((GAP.x + GAP.y) * 0.5, -1.6 - 3.75, Z1 + 0.7)), stone, g, "concrete")
	_bx(Vector3(GAP.x - X0, 0.14, 1.6), concrete, _at(Vector3((X0 + GAP.x) * 0.5, wall_top + 0.07, Z1 + 0.7)))
	_bx(Vector3(X1 - GAP.y, 0.14, 1.6), concrete, _at(Vector3((X1 + GAP.y) * 0.5, wall_top + 0.07, Z1 + 0.7)))
	# (on the wall's inner edge: no ledge on top of it to get wedged on)
	_chain_fence(Vector3(X0, wall_top, Z1 + 0.12), Vector3(GAP.x - 0.6, wall_top, Z1 + 0.12), 3.6, 4.6)
	_chain_fence(Vector3(GAP.y + 0.6, wall_top, Z1 + 0.12), Vector3(X1, wall_top, Z1 + 0.12), 3.6, 4.6)
	# The gap: red and white stripes, bent fence hanging out over the
	# water, rubble, warning signs, the lethal volume.
	var red := _mat(Color(0.92, 0.16, 0.12), 0.6)
	var white := _mat(Color(0.95, 0.95, 0.92), 0.6)
	var k := 0
	var x := GAP.x
	while x < GAP.y - 0.01:
		_bx(Vector3(1.0, 0.04, 1.2), red if k % 2 == 0 else white, _at(Vector3(x + 0.5, 0.02, Z1 - 0.8)))
		x += 1.0
		k += 1
	for e: float in [GAP.x, GAP.y]:
		var sgn := 1.0 if e == GAP.x else -1.0
		for j in 4:
			var p := Vector3(e + sgn * (0.4 + j * 0.7), wall_top, Z1 + 0.7)
			_beam(p, p + Vector3(sgn * 0.3, 2.2 - j * 0.3, 1.4 + j * 0.5), 0.05, steel, 4)
		_bx(Vector3(2.0, 1.8, 0.05), chain, Transform3D(Basis(Vector3.RIGHT, -0.9) * Basis(Vector3.UP, sgn * 0.3), Vector3(e + sgn * 1.4, 1.2, Z1 + 1.6)))
		var sp := Vector3(e - sgn * 1.4, wall_top, Z1 + 0.5)
		_beam(sp, sp + Vector3.UP * 3.0, 0.06, steel, 5)
		_bx(Vector3(1.6, 1.6, 0.06), _mat(Color(1.0, 0.8, 0.1), 0.6), Transform3D(Basis(Vector3.BACK, PI * 0.25), sp + Vector3(0, 3.2, -0.08)))
		_bx(Vector3(0.18, 0.7, 0.07), _mat(Color(0.1, 0.1, 0.1), 0.6), _at(sp + Vector3(0, 3.25, -0.13)))
	for j in 7:
		var q := Vector3(rng.randf_range(GAP.x, GAP.y), SEA_Y + rng.randf_range(-0.5, 0.6), Z1 + rng.randf_range(2.0, 6.0))
		parts.part(CP.chunk_mesh(4100 + j), stone, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * rng.randf_range(1.2, 2.4)), q))
	_hazard("RiverDrop", "lethal", Vector3((GAP.x + GAP.y) * 0.5, -4.5, Z1 + 6.7), Vector3((GAP.y - GAP.x) * 0.5 + 1.0, 4.0, 5.9), g)
	_sign("DANGER - DROP", Vector3((GAP.x + GAP.y) * 0.5, 4.0, Z1 + 0.4), Vector3(0, 0, -1), 55, Color(1.0, 0.85, 0.3), g)


# ---------------------------------------------------------------- outside
func _outside(g0: Node) -> void:
	var g := _group("Outside", g0)
	var grass := ShaderMaterial.new()
	grass.shader = load("res://shaders/lawn.gdshader")
	grass.set_shader_parameter("grass_a", Color(0.24, 0.32, 0.16))
	grass.set_shader_parameter("grass_b", Color(0.17, 0.24, 0.11))
	# (round the park, not under it: the pool is a hole)
	for r: Rect2 in [Rect2(-3500, -3500, 7000, 3500 + Z0 - 0.3), Rect2(-3500, Z0 - 0.3, 3500 + X0 - 0.3, Z1 - Z0 + 0.3), Rect2(X1 + 0.3, Z0 - 0.3, 3500 - X1, Z1 - Z0 + 0.3)]:
		_own(_mi("Land", _box(Vector3(r.size.x, 1.0, r.size.y)), grass, _at(Vector3(r.get_center().x, -0.62, r.get_center().y))), g)
	# The river (south) and its far shore: the submarine base's lights.
	var sea := ShaderMaterial.new()
	sea.shader = load("res://shaders/sea.gdshader")
	sea.set_shader_parameter("shallow", Color(0.12, 0.2, 0.3))
	sea.set_shader_parameter("deep", Color(0.04, 0.08, 0.16))
	sea.set_shader_parameter("shore_point", Vector2(0, -400))
	_own(_mi("River", _box(Vector3(7000, 0.2, 1400)), sea, _at(Vector3(0, SEA_Y - 0.1, Z1 + 700.0))), g)
	var far := _mat(Color(0.12, 0.13, 0.12), 0.95)
	_own(_mi("FarShore", _box(Vector3(7000, 10, 3000)), far, _at(Vector3(0, -3.0, 1800.0))), g)
	# Low hills on the horizon all round (dark, hazed).
	var hill := _mat(Color(0.1, 0.12, 0.11), 0.95)
	for k in 26:
		var a := TAU * k / 26.0 + rng.randf_range(-0.1, 0.1)
		var r := rng.randf_range(700, 1000)
		var hs := rng.randf_range(160, 320)
		parts.part(_sphere(1.0, 10), hill, Transform3D(Basis.from_scale(Vector3(hs, hs * rng.randf_range(0.18, 0.3), hs * 0.8)), Vector3(cos(a) * r, -hs * 0.05, sin(a) * r)))
	var shed := _mat(Color(0.2, 0.21, 0.23), 0.8, 0.3)
	var lamp := _glow(Color(1.0, 0.85, 0.55), 4.0)
	var red := _glow(Color(1.0, 0.15, 0.1), 5.0)
	for k in 9:
		var cx := -260.0 + k * 70.0 + rng.randf_range(-10, 10)
		var hh := rng.randf_range(14, 30)
		var w := rng.randf_range(40, 60)
		_bx(Vector3(w, hh, 24), shed, _at(Vector3(cx, 2.0 + hh * 0.5, 318)))
		_bx(Vector3(w * 0.9, 1.2, 0.3), lamp, _at(Vector3(cx, 2.0 + hh * 0.55, 305.8)))
		for j in 5:
			parts.part(_sphere(0.9, 6), lamp, _at(Vector3(cx - w * 0.4 + j * w * 0.2, 2.0 + hh + 0.8, 305.5)))
	# Piers with the submarines moored at them.
	var hull := _mat(Color(0.05, 0.05, 0.06), 0.4, 0.4)
	for k in 4:
		var px := -170.0 + k * 110.0
		_bx(Vector3(10, 2.0, 70), _mat(Color(0.3, 0.3, 0.3), 0.9), _at(Vector3(px, -4.0, 270)))
		for j in 8:
			parts.part(_sphere(0.6, 6), lamp, _at(Vector3(px + 4.5, -1.4, 240.0 + j * 9.0)))
		var sx := px + 14.0
		parts.part(_sphere(1.0, 12), hull, Transform3D(Basis.from_scale(Vector3(4.2, 3.0, 36.0)), Vector3(sx, SEA_Y + 0.6, 268)))
		_bx(Vector3(2.4, 6.0, 7.0), hull, _at(Vector3(sx, SEA_Y + 5.0, 262)))
		parts.part(_sphere(0.5, 6), red, _at(Vector3(sx, SEA_Y + 8.4, 262)))
	# Cranes and radio masts with red lights.
	for k in 3:
		var bx := -120.0 + k * 150.0
		_beam(Vector3(bx, 2, 300), Vector3(bx, 60, 300), 1.2, steel)
		_beam(Vector3(bx - 10, 58, 300), Vector3(bx + 40, 58, 290), 0.9, steel)
		parts.part(_sphere(1.2, 6), red, _at(Vector3(bx, 61.5, 300)))
	# The bridge (south-west, against the sunset): piers, the arch, its lamps.
	var bdeck := _mat(Color(0.28, 0.29, 0.3), 0.8, 0.4)
	var bz0 := -40.0
	var bz1 := 330.0
	var bxp := -240.0
	_bx(Vector3(16, 2.0, bz1 - bz0), bdeck, _at(Vector3(bxp, 28.0, (bz0 + bz1) * 0.5)))
	for z: float in [20.0, 80.0, 140.0, 200.0, 260.0, 310.0]:
		_bx(Vector3(10, 34.0 + 6.0, 6), _mat(Color(0.4, 0.4, 0.38), 0.9), _at(Vector3(bxp, 27.0 - 20.0, z)))
	var steel2 := _mat(Color(0.45, 0.32, 0.25), 0.7, 0.5)
	for s: float in [-7.5, 7.5]:
		var prev := Vector3(bxp + s, 29.0, 80.0)
		for j in range(1, 21):
			var t := float(j) / 20.0
			var p := Vector3(bxp + s, 29.0 + sin(t * PI) * 42.0, lerpf(80.0, 260.0, t))
			_beam(prev, p, 0.8, steel2)
			_beam(p, Vector3(p.x, 29.0, p.z), 0.25, steel2, 4)
			prev = p
		for j in 24:
			parts.part(_sphere(0.5, 6), lamp, _at(Vector3(bxp + s, 30.5, bz0 + 15.0 * j)))
	# The neighbours: more trailers beyond the fence (a few windows lit),
	# poles, and trees.
	var cols := [Color(0.6, 0.72, 0.66), Color(0.78, 0.55, 0.5), Color(0.8, 0.76, 0.64), Color(0.55, 0.62, 0.72)]
	var spots: Array = []
	for z in range(-70, 60, 13):
		spots.append([Vector3(-104, 0, z), 0.0])
		spots.append([Vector3(104, 0, z), 0.0])
	for x in range(-70, 75, 13):
		spots.append([Vector3(x, 0, -100), PI * 0.5])
	for sp in spots:
		var at: Vector3 = sp[0]
		var yaw: float = sp[1]
		var c: Color = cols[rng.randi() % cols.size()]
		_bx(Vector3(22, 5.6, 7.6), _tex_mat(c.darkened(0.25), "planks", 0.3, 0.9), Transform3D(Basis(Vector3.UP, yaw), at + Vector3.UP * 3.1))
		_bx(Vector3(22.2, 0.3, 7.8), _mat(Color(0.5, 0.5, 0.52), 0.7), Transform3D(Basis(Vector3.UP, yaw), at + Vector3.UP * 6.0))
		if rng.randf() < 0.55:
			for j in 2:
				var off := Vector3(rng.randf_range(-8, 8), 3.2, 3.85 * (1.0 if rng.randf() < 0.5 else -1.0))
				_bx(Vector3(2.2, 1.4, 0.1), _glow(Color(1.0, 0.75, 0.42), 1.4), Transform3D(Basis(Vector3.UP, yaw), at + Basis(Vector3.UP, yaw) * off))
	var trees: Array = []
	var tc: Array = []
	for k in 120:
		var a := rng.randf() * TAU
		var p := Vector3(cos(a) * rng.randf_range(125, 230), 0, sin(a) * rng.randf_range(125, 200) - 40.0)
		if p.z > Z1 - 4.0:
			continue
		var s := rng.randf_range(14, 24)
		trees.append(Transform3D(Basis.from_scale(Vector3.ONE * s).rotated(Vector3.UP, rng.randf() * TAU), p))
		var v := rng.randf_range(0.55, 0.8)
		tc.append(Color(v, v, v * 0.95))
	for k in 50:
		var p := Vector3(rng.randf_range(-115, 115), 0, rng.randf_range(-128, -112))
		var s := rng.randf_range(12, 20)
		trees.append(Transform3D(Basis.from_scale(Vector3.ONE * s).rotated(Vector3.UP, rng.randf() * TAU), p))
		tc.append(Color(0.65, 0.65, 0.62))
	for k in 40:
		var p := Vector3((1.0 if k % 2 == 0 else -1.0) * rng.randf_range(115, 125), 0, rng.randf_range(-110, 55))
		var s := rng.randf_range(12, 20)
		trees.append(Transform3D(Basis.from_scale(Vector3.ONE * s).rotated(Vector3.UP, rng.randf() * TAU), p))
		tc.append(Color(0.65, 0.65, 0.62))
	_kit_scatter("Trees", [KIT_ROUND[0], KIT_ROUND[1], KIT_ROUND[2], KIT_PINES[0], KIT_PINES[3]], trees, tc, g, 1.0, true)
	# Utility poles round the outside, with sagging wires.
	var pole := _mat(Color(0.32, 0.24, 0.17), 0.9)
	var pts: Array = []
	for z in range(-70, 66, 22):
		pts.append(Vector3(-90, 0, z))
	for p: Vector3 in pts:
		_beam(p, p + Vector3.UP * 13.0, 0.25, pole)
		_bx(Vector3(3.0, 0.2, 0.2), pole, _at(p + Vector3(0, 12.2, 0)))
	for i in pts.size() - 1:
		for s: float in [-1.2, 1.2]:
			var a2: Vector3 = pts[i] + Vector3(s, 12.3, 0)
			var b2: Vector3 = pts[i + 1] + Vector3(s, 12.3, 0)
			var prev := a2
			for j in range(1, 7):
				var t := j / 6.0
				var q := a2.lerp(b2, t) + Vector3.DOWN * 1.2 * 4.0 * t * (1.0 - t)
				_beam(prev, q, 0.03, _mat(Color(0.05, 0.05, 0.05), 0.6), 4)
				prev = q


# ---------------------------------------------------------------- the loop
func _loop(g0: Node) -> void:
	var g := _group("Loop", g0)
	# Parked burned wrecks on the loop's inner shoulder (hoods you can drive).
	_wreck("WreckSW", Vector3(-22, 0, 20.5), -PI * 0.5, Color(0.36, 0.2, 0.14), g)
	_wreck("WreckYard", Vector3(60, 0, Z0 + 2.8), PI * 0.5, Color(0.42, 0.36, 0.22), g)
	# The burning tyre that rolls along the north road (scripts/mover.gd
	# moves it; a fire rides on it).
	var mv := Node3D.new()
	mv.name = "RollingTyre"
	mv.set_script(load("res://scripts/mover.gd"))
	mv.set("from", Vector3(-24, 0, -RZ - 1.0))
	mv.set("to", Vector3(24, 0, -RZ - 1.0))
	mv.set("speed", 5.0)
	mv.set("pause", 1.8)
	mv.set("radius", 1.2)
	var tyre := Node3D.new()
	tyre.name = "Tyre"
	var tm := TorusMesh.new()
	tm.inner_radius = 0.55
	tm.outer_radius = 1.35
	tyre.add_child(_mi("Rubber", tm, _mat(Color(0.05, 0.05, 0.05), 0.85), Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.UP * 1.35)))
	tyre.add_child(_mi("Embers", _cyl(0.6, 0.5, -1.0, 10), _glow(Color(1.0, 0.4, 0.1), 3.0), Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3.UP * 1.35)))
	mv.add_child(tyre)
	mv.position = Vector3(-24, 0, -RZ - 1.0)
	_own(mv, g)
	_fire("TyreFire", _at(Vector3.UP * 0.6), {"kind": "pit", "radius": 1.9, "dps": 18.0, "flame_size": 0.7, "glow": 1.6}, tyre)
	# Track ruts and the odd tyre stack on the outer shoulder.
	var black := _mat(Color(0.06, 0.06, 0.06), 0.9)
	# (tyre stacks on the trailer roofs: junk, out of the way)
	for p: Vector3 in [Vector3(-55, T_TOP, WROW[2] + 1.5), Vector3(69, T_TOP, EROW[0] - 2.0)]:
		for j in 4:
			parts.part(TorusMesh.new(), black, Transform3D(Basis.from_scale(Vector3(1.25, 1.4, 1.25)), p + Vector3.UP * (0.3 + j * 0.7)))


# ---------------------------------------------------------------- the common
func _common(g0: Node) -> void:
	var g := _group("FirePit", g0)
	# The Fire Walk: two ash lanes across the common either side of the pit.
	var lane_z := [-12.0, 12.0]
	for lz: float in lane_z:
		_floor("FireWalk", Rect2(-RX + RH, lz - 3.0, (RX - RH) * 2.0, 6.0), 0.0, ash, g, "sand", 0.3)
		# Heat bands: glowing orange dashes along both edges.
		var x := -RX + RH + 0.5
		while x < RX - RH - 1.0:
			for s: float in [-1.0, 1.0]:
				_bx(Vector3(1.4, 0.03, 0.35), _glow(Color(1.0, 0.45, 0.1), 1.8), _at(Vector3(x + 0.7, 0.015, lz + s * 3.25)))
			x += 2.6
		# Charcoal and stones along the beds.
		for k in 40:
			var q := Vector3(rng.randf_range(-30, 30), 0.03, lz + rng.randf_range(-2.8, 2.8))
			var s2 := rng.randf_range(0.15, 0.4)
			parts.part(_sphere(1.0, 5), charred, Transform3D(Basis.from_scale(Vector3(s2, s2 * 0.4, s2)), q))
	# (north lane flares west to east, south lane east to west, half a
	# period apart)
	_fire("FireWalkN", Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-RX + RH, 0, -12)), {"kind": "lane", "length": (RX - RH) * 2.0, "width": 6.0, "cells": 9, "dps": 18.0, "period": 9.0, "step": 0.42, "warn": 1.1, "burn": 1.7, "glow": 3.5}, g)
	_fire("FireWalkS", Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(RX - RH, 0, 12)), {"kind": "lane", "length": (RX - RH) * 2.0, "width": 6.0, "cells": 9, "dps": 18.0, "period": 9.0, "step": 0.42, "warn": 1.1, "burn": 1.7, "phase": 0.5, "glow": 3.5}, g)
	for lz: float in lane_z:
		for x2: float in [-27.0, -19.0, 19.0, 27.0]:
			_tiki(Vector3(x2, 0, lz - signf(lz) * 3.4), g)
	# The plaza and the bonfire (a stone ring you can't drive into; its
	# heat reaches out to the glowing ring painted round it).
	var plaza := StaticBody3D.new()
	plaza.name = "Plaza"
	plaza.position = Vector3(0, -0.15, 0)
	plaza.set_meta("surface", "sand")
	var pcs := CollisionShape3D.new()
	var pc := CylinderShape3D.new()
	pc.radius = 8.8
	pc.height = 0.3
	pcs.shape = pc
	plaza.add_child(pcs)
	plaza.add_child(_mi("Mesh", _cyl(8.8, 0.3, -1.0, 48), ash))
	_own(plaza, g)
	_col_cyl("FireRing", 4.2, 1.1, Vector3(0, 0.55, 0), g)
	var ring_n := 22
	for k in ring_n:
		var a := TAU * k / ring_n
		parts.part(CP.chunk_mesh(4200 + k % 4), stone, Transform3D(Basis(Vector3.UP, -a) * Basis.from_scale(Vector3(1.6, 1.3, 1.25)), Vector3(cos(a) * 3.7, 0.0, sin(a) * 3.7)))
	_cy(3.4, 0.4, _glow(Color(1.0, 0.32, 0.05), 3.0), _at(Vector3(0, 0.25, 0)))
	var log_m := _mat(Color(0.2, 0.13, 0.08), 0.95)
	for k in 9:
		var a := TAU * k / 9.0
		_beam(Vector3(cos(a) * 2.6, 0.3, sin(a) * 2.6), Vector3(cos(a) * 0.3, 4.8, sin(a) * 0.3), 0.32, log_m, 6)
	for k in 26:
		var a := TAU * k / 26.0
		_bx(Vector3(1.0, 0.03, 0.3), _glow(Color(1.0, 0.45, 0.1), 1.6), Transform3D(Basis(Vector3.UP, -a + PI * 0.5), Vector3(cos(a) * 8.4, 0.02, sin(a) * 8.4)))
	_fire("Bonfire", _at(Vector3(0, 0.8, 0)), {"kind": "pit", "radius": 8.4, "dps": 16.0, "flame_size": 2.4, "glow": 7.0}, g)
	_sfx_loop("BonfireCrackle", "res://assets/sfx/fire_loop.wav", Vector3(0, 2, 0), -2.0, 10.0, g)
	# The giant marshmallow on a stick, leaning over the fire.
	var base := Vector3(9, 0, 21.5)
	var tip := Vector3(1.2, 10.5, 1.5)
	_beam(base, tip, 0.22, _mat(Color(0.55, 0.4, 0.22), 0.8), 6)
	var dir := (tip - base).normalized()
	var mb := Basis(Quaternion(Vector3.UP, dir))
	_cy(1.7, 3.4, _mat(Color(0.98, 0.96, 0.9), 0.85), Transform3D(mb, tip + dir * 0.6))
	_cy(1.74, 1.2, _mat(Color(0.62, 0.36, 0.15), 0.8), Transform3D(mb, tip + dir * 1.9))
	_cy(1.2, 0.3, _mat(Color(0.25, 0.14, 0.06), 0.9), Transform3D(mb, tip + dir * 2.45))
	_col_box("MarshmallowStick", Vector3(0.5, base.distance_to(tip) * 0.45, 0.5), Transform3D(mb, base.lerp(tip, 0.22)), g, "wood")
	# The picnic-table cover north of the pit, grills south, coolers.
	_picnic(Vector3(-20, 0, -19), 0.0, g)
	_picnic(Vector3(-11, 0, -19.5), 0.15, g)
	_picnic(Vector3(11.5, 0, -19), -0.1, g)
	_picnic(Vector3(21, 0, -19.5), 0.08, g)
	_grill(Vector3(-9, 0, 18.5), g)
	_grill(Vector3(20, 0, 18.0), g)
	_cooler(Vector3(-15.5, 0, -22.0), 0.3, Color(0.85, 0.15, 0.12), g)
	_cooler(Vector3(15.5, 0, 18.5), -0.4, Color(0.2, 0.5, 0.85), g)
	_chair(Vector3(26, 0, 18.5), -2.6, Color(0.95, 0.55, 0.2), g)
	# (two flamingo gardens, packed tight)
	for c: Vector3 in [Vector3(25.5, 0, 4.5), Vector3(-25.5, 0, 4.5)]:
		for k in 5:
			var a := TAU * k / 5.0
			_flamingo(c + Vector3(cos(a), 0, sin(a)) * 0.95, a + PI * 0.5, g)


# ---------------------------------------------------------------- trailers
## A point in the trailer being built: `u` metres from its front door,
## `v` across, `y` up.
func _tl(u: float, v: float, y := 0.0) -> Vector3:
	return Vector3(_ts * (50.0 + u), y, _tz + v)


## One mobile home: `side` -1 = the west row (door end at x = -50 facing
## the loop, back door at -72), +1 = the east row (50 .. 72). You drive
## through it front to back. `zc` = its middle (it's 8 m wide).
func _trailer(id: String, zc: float, side: float, col: Color, burned: bool, deck: bool, lit: bool, g0: Node) -> void:
	var g := _group(id, g0)
	var length := 22.0
	var hw := 4.0
	var wt := 0.3
	var top := T_TOP - 0.4
	var cx := side * 61.0
	var siding := _tex_mat(col if not burned else col.darkened(0.6), "planks", 0.3, 0.85)
	var inside := _mat(col.lerp(Color(0.9, 0.86, 0.78), 0.6).darkened(0.1 if not burned else 0.7), 0.85)
	# u = metres from the front door, v = across (-z .. +z).
	_ts = side
	_tz = zc
	_floor(id + "Floor", Rect2(cx - length * 0.5, zc - hw + wt, length, (hw - wt) * 2.0), 0.04, floor_wood if not burned else charred, g, "wood", 0.3)
	# The long walls (a burned shell: only pieces of them).
	var segs: Array = [[0.0, length]] if not burned else [[0.0, 4.5], [8.5, 13.0], [17.0, length]]
	for s: float in [-1.0, 1.0]:
		for sg in segs:
			var u0: float = sg[0]
			var u1: float = sg[1]
			var hh := top if not (burned and side < 0.0) else top * rng.randf_range(0.45, 0.8)
			_solid_box(id + "Wall", Vector3(u1 - u0, hh, wt), Transform3D(Basis.IDENTITY, _tl((u0 + u1) * 0.5, s * (hw - wt * 0.5), hh * 0.5)), siding, g, "wood")
			# Skirting along the bottom, a white band along the top.
			_bx(Vector3(u1 - u0, 0.9, 0.06), _mat(Color(0.9, 0.88, 0.82), 0.8), _at(_tl((u0 + u1) * 0.5, s * (hw + 0.02), 0.45)))
			if not burned:
				_bx(Vector3(u1 - u0, 0.35, 0.06), trim, _at(_tl((u0 + u1) * 0.5, s * (hw + 0.02), top - 0.1)))
			else:
				# (scorch marks)
				_bx(Vector3((u1 - u0) * 0.8, hh * 0.5, 0.05), charred, _at(_tl((u0 + u1) * 0.5, s * (hw + 0.03), hh * 0.7)))
	# The end walls with the doorways.
	for u: float in [wt * 0.5, length - wt * 0.5]:
		for s: float in [-1.0, 1.0]:
			_solid_box(id + "End", Vector3(wt, top, hw - 2.7), Transform3D(Basis.IDENTITY, _tl(u, s * (2.7 + (hw - 2.7) * 0.5), top * 0.5)), siding, g, "wood")
		_solid_box(id + "Lintel", Vector3(wt, top - 4.3, 5.4), Transform3D(Basis.IDENTITY, _tl(u, 0.0, (top + 4.3) * 0.5)), siding, g, "wood")
		var out := -1.0 if u < 1.0 else 1.0
		for s: float in [-1.0, 1.0]:
			_bx(Vector3(0.08, 4.3, 0.2), trim, _at(_tl(u + out * 0.17, s * 2.75, 2.15)))
		_bx(Vector3(0.08, 0.2, 5.7), trim, _at(_tl(u + out * 0.17, 0.0, 4.35)))
	# The roof (the burned west shell: half of it gone, charred joists).
	if burned and side < 0.0:
		for r: Vector2 in [Vector2(0.0, 6.0), Vector2(15.5, length)]:
			_solid_box(id + "Roof", Vector3(r.y - r.x, 0.4, hw * 2.0 + 0.2), Transform3D(Basis.IDENTITY, _tl((r.x + r.y) * 0.5, 0.0, T_TOP - 0.2)), charred, g, "metal")
		for u: float in [7.5, 10.5, 13.5]:
			_bx(Vector3(0.3, 0.3, hw * 2.0), charred, Transform3D(Basis(Vector3.RIGHT, rng.randf_range(-0.15, 0.15)), _tl(u, 0.0, top - 0.3)))
	else:
		_solid_box(id + "Roof", Vector3(length + 0.3, 0.4, hw * 2.0 + 0.3), Transform3D(Basis.IDENTITY, Vector3(cx, T_TOP - 0.2, zc)), roof_m if not burned else charred, g, "metal")
	# Windows (lit from inside, or dark and broken).
	for s: float in [-1.0, 1.0]:
		for u: float in [3.0, 7.5, 15.0, 19.5]:
			if burned and ((u > 4.5 and u < 8.5) or (u > 13.0 and u < 17.0)):
				continue
			_bx(Vector3(2.5, 1.8, wt + 0.05), trim, _at(_tl(u, s * (hw - wt * 0.5), 3.1)))
			_bx(Vector3(2.2, 1.5, wt + 0.09), _glow(Color(1.0, 0.76, 0.42), 1.3) if lit and not burned else _mat(Color(0.05, 0.06, 0.07), 0.2, 0.3), _at(_tl(u, s * (hw - wt * 0.5), 3.1)))
	# Inside: counters, a fridge, a sofa, a bed, half-walls (small rooms),
	# all against the walls: the hall down the middle stays 4.8 m wide.
	if not burned:
		var furn := [[0.3, 10.6, -3.7, -2.5, 1.0, Color(0.62, 0.5, 0.38)], [11.0, 20.4, -3.7, -2.5, 1.8, Color(0.75, 0.62, 0.45)], [20.4, 21.7, -3.7, -2.75, 3.4, Color(0.92, 0.92, 0.9)],
			[0.3, 5.8, 2.3, 3.7, 1.3, Color(0.4, 0.5, 0.62)], [5.8, 10.6, 2.4, 3.7, 0.9, Color(0.35, 0.25, 0.18)], [11.0, 17.0, 2.4, 3.7, 1.1, Color(0.78, 0.72, 0.85)],
			[17.0, 21.7, 2.4, 3.7, 1.4, Color(0.55, 0.4, 0.3)], [10.6, 11.0, -3.7, -2.5, top, col], [10.6, 11.0, 2.4, 3.7, top, col]]
		for f in furn:
			var u0: float = f[0]
			var u1: float = f[1]
			var v0: float = f[2]
			var v1: float = f[3]
			var fh: float = f[4]
			var c: Color = f[5]
			var size := Vector3(u1 - u0, fh, v1 - v0)
			_col_box(id + "Furniture", size, _at(_tl((u0 + u1) * 0.5, (v0 + v1) * 0.5, fh * 0.5)), g, "wood")
			_bx(size, _mat(c, 0.8), _at(_tl((u0 + u1) * 0.5, (v0 + v1) * 0.5, fh * 0.5)))
		_bx(Vector3(9.4, 0.12, 1.4), _mat(Color(0.85, 0.85, 0.82), 0.4), _at(_tl(15.7, -3.05, 1.86)))
		_bx(Vector3(5.5, 0.9, 0.35), _mat(Color(0.34, 0.42, 0.55), 0.85), _at(_tl(3.05, 3.55, 1.75)))
		_bx(Vector3(2.4, 1.4, 0.15), _mat(Color(0.06, 0.06, 0.08), 0.3), _at(_tl(8.2, 3.2, 1.65)))
		for u: float in [6.0, 16.0]:
			_cy(0.8, 0.1, _glow(Color(1.0, 0.9, 0.7), 2.5), _at(_tl(u, 0.0, top - 0.06)))
		if lit:
			_light(id + "Lamp", _tl(11.0, 0.0, 4.6), Color(1.0, 0.8, 0.55), 1.1, 13.0, g)
	else:
		# Charred lumps along the walls, a fallen joist, ash.
		for f: Vector4 in [Vector4(2.5, 6.0, -3.7, -2.6), Vector4(15.5, 20.0, 2.6, 3.7)]:
			var size := Vector3(f.y - f.x, 1.0, f.w - f.z)
			_col_box(id + "Debris", size, _at(_tl((f.x + f.y) * 0.5, (f.z + f.w) * 0.5, 0.5)), g, "wood")
			for j in 4:
				var q: Vector3 = _tl(rng.randf_range(f.x + 0.3, f.y - 0.3), rng.randf_range(f.z + 0.2, f.w - 0.2), 0.3)
				parts.part(CP.chunk_mesh(4300 + j), charred, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * rng.randf_range(0.8, 1.4)), q))
		_bx(Vector3(length * 0.9, 0.02, 6.6), ash, _at(_tl(length * 0.5, 0.0, 0.065)))
		_fire(id + "Fire", _at(_tl(4.2, -3.0, 0.2)), {"kind": "pit", "radius": 1.7, "dps": 12.0, "flame_size": 1.0, "glow": 2.4}, g)
		_hazard(id + "Smoke", "jam", _tl(11.0, 0.0, 2.5), Vector3(10.5, 2.5, 3.6), g, {"fx": "smoke"})
	# A deck with steps up from the loop side (a ramp) under an awning.
	if deck:
		var kz := zc + hw + 2.0
		_kicker(id + "Deck", Vector3(side * 44.0, 0, kz), PI * 0.5 if side < 0.0 else -PI * 0.5, 5.5, 4.0, 1.3, plank, g, 8.5, "wood")
		# (and steps down at the far end: no drop face to get pinned against)
		_kicker(id + "DeckSteps", Vector3(side * 62.5, 0, kz), -PI * 0.5 if side < 0.0 else PI * 0.5, 4.5, 4.0, 1.3, plank, g, 0.0, "wood")
		for k in 3:
			_bx(Vector3(0.12, 0.05, 4.0), _mat(Color(0.4, 0.3, 0.2), 0.8), _at(Vector3(side * (61.5 - k * 1.25), 0.32 + k * 0.29, kz)))
		for k in 4:
			_bx(Vector3(0.12, 0.05, 4.0), _mat(Color(0.4, 0.3, 0.2), 0.8), _at(Vector3(side * (44.8 + k * 1.25), 0.2 + k * 0.29, kz)))
		var stripes := [Color(0.95, 0.35, 0.3), Color(0.97, 0.95, 0.9)] if side < 0.0 else [Color(0.25, 0.6, 0.62), Color(0.97, 0.95, 0.9)]
		for k in 9:
			var u := 0.6 + k * 1.0
			_bx(Vector3(1.0, 0.1, 4.8), _mat(stripes[k % 2], 0.8), Transform3D(Basis(Vector3.RIGHT, -0.18), _tl(u + 0.5, hw + 2.3, 4.55)))
		for u: float in [0.6, 8.4]:
			_col_cyl(id + "AwningPost", 0.14, 3.3, _tl(u, hw + 3.75, 1.3 + 1.65), g)
			_cy(0.1, 3.3, steel, _at(_tl(u, hw + 3.75, 1.3 + 1.65)), -1.0, 6)
		_cooler(_tl(6.2, hw + 1.0, 1.3), rng.randf_range(-0.4, 0.4), Color(0.2, 0.55, 0.85) if side < 0.0 else Color(0.85, 0.2, 0.15), g)
		_chair(_tl(3.0, hw + 0.95, 1.3), PI if side < 0.0 else 0.0, Color(0.95, 0.85, 0.3), g, false)
		_string(_tl(0.6, hw + 3.75, 4.6), _tl(8.4, hw + 3.75, 4.6), 0.35, 1.2)


func _west_row(g0: Node) -> void:
	var g := _group("WestTrailers", g0)
	var cols := [Color(0.62, 0.86, 0.74), Color(0.97, 0.66, 0.58), Color(0.96, 0.9, 0.74), Color(0.62, 0.78, 0.9)]
	for i in WROW.size():
		var zc: float = WROW[i]
		_trailer("TrailerW%d" % (i + 1), zc, -1.0, cols[i], i == 3, i < 3, i != 1, g)
	# The weak ceiling in the second one.
	_panel("WeakCeilingW", Vector3(-59, 0.04, WROW[1]), cols[1], g)
	# A satellite dish on the first one's roof.
	var dish := _mat(Color(0.82, 0.82, 0.8), 0.5, 0.3)
	var dp := Vector3(-66, T_TOP, WROW[0] - 1.5)
	_beam(dp, dp + Vector3.UP * 1.6, 0.1, steel)
	_cy(1.5, 0.3, dish, Transform3D(Basis(Vector3.RIGHT, 0.7) * Basis(Vector3.FORWARD, 0.4), dp + Vector3(0, 2.0, 0)), 0.3, 18)
	_beam(dp + Vector3(0, 2.0, 0), dp + Vector3(0.4, 2.9, -0.9), 0.04, steel, 4)
	# The brush fire creeping up the back lane (an ash strip by the fence;
	# the inner lane stays clear).
	_floor("BrushStrip", Rect2(X0, -56, 3.6, 66), 0.0, ash, g, "soft_sand", 0.3)
	_fire("BrushFire", _at(Vector3(X0 + 1.8, 0, 10)), {"kind": "front", "length": 66.0, "width": 3.6, "depth": 3.0, "speed": 3.0, "dps": 14.0, "flame_size": 0.9, "glow": 2.6}, g)
	var dry := _mat(Color(0.6, 0.52, 0.3), 0.9)
	for k in 70:
		var q := Vector3(rng.randf_range(X0 + 0.3, X0 + 3.3), 0.0, rng.randf_range(-55, 9))
		var s := rng.randf_range(0.3, 0.7)
		parts.part(_cyl(0.0, 1.0, 0.5, 5), dry, Transform3D(Basis.from_scale(Vector3(s, s * 1.4, s)), q + Vector3.UP * s * 0.7))
	# Flamingos and junk in the front yards (by the walls).
	for zc: float in WROW:
		_flamingo(Vector3(-48.2, 0, zc - 3.4), rng.randf() * TAU, g)


func _east_row(g0: Node) -> void:
	var g := _group("EastTrailers", g0)
	var cols := [Color(0.98, 0.78, 0.6), Color(0.68, 0.88, 0.8), Color(0.9, 0.7, 0.78)]
	for i in EROW.size():
		var zc: float = EROW[i]
		_trailer("TrailerE%d" % (i + 1), zc, 1.0, cols[i], i == 2, i < 2, i == 1, g)
	_panel("WeakCeilingE", Vector3(59, 0.04, EROW[1]), cols[1], g)
	# A fallen power pole in the first lane, its line sparking.
	var pole := _mat(Color(0.32, 0.24, 0.17), 0.9)
	var a := Vector3(70.5, 0.45, -38.6)
	var b := Vector3(58.5, 0.45, -37.6)
	_beam(a, b, 0.42, pole)
	_col_box("FallenPole", Vector3(12.1, 0.9, 0.9), Transform3D(Basis(Vector3.UP, atan2(-(b.z - a.z), b.x - a.x)), (a + b) * 0.5), g, "wood")
	_beam(b, Vector3(57.0, 0.1, -36.6), 0.05, _mat(Color(0.05, 0.05, 0.05), 0.6), 4)
	_hazard("LiveWire", "damage", Vector3(57.0, 0.8, -37.0), Vector3(1.8, 0.9, 1.3), g, {"dps": 16.0, "pulse_on": 0.8, "pulse_off": 1.5, "fx": "sparks"})
	for zc: float in EROW:
		_flamingo(Vector3(48.2, 0, zc - 3.4), rng.randf() * TAU, g)


# ---------------------------------------------------------------- clubhouse
func _clubhouse(g0: Node) -> void:
	var g := _group("Clubhouse", g0)
	var c := CLUB
	var wall := _tex_mat(Color(0.93, 0.86, 0.7), "planks", 0.3, 0.85)
	var brown := _mat(Color(0.45, 0.3, 0.2), 0.8)
	var t := 0.5
	var h := ROOF_Y - 0.7
	var x0 := c.position.x
	var x1 := c.end.x
	var z0 := c.position.y
	var z1 := c.end.y
	# Front (south) and back (north) walls with their doors.
	_solid_box("FrontW", Vector3(18, h, t), _at(Vector3(-15, h * 0.5, z1 - t * 0.5)), wall, g, "wood")
	_solid_box("FrontE", Vector3(18, h, t), _at(Vector3(15, h * 0.5, z1 - t * 0.5)), wall, g, "wood")
	_solid_box("FrontLintel", Vector3(12, h - 4.6, t), _at(Vector3(0, (h + 4.6) * 0.5, z1 - t * 0.5)), wall, g, "wood")
	# (three doors: the middle one and one at each end of the rear room, so
	# its ends aren't dead ends)
	for r: Vector2 in [Vector2(x0, -22.0), Vector2(-16.0, -5.0), Vector2(5.0, 16.0), Vector2(22.0, x1)]:
		_solid_box("Back", Vector3(r.y - r.x, h, t), _at(Vector3((r.x + r.y) * 0.5, h * 0.5, z0 + t * 0.5)), wall, g, "wood")
	for r: Vector2 in [Vector2(-22.0, -16.0), Vector2(-5.0, 5.0), Vector2(16.0, 22.0)]:
		_solid_box("BackLintel", Vector3(r.y - r.x, h - 4.4, t), _at(Vector3((r.x + r.y) * 0.5, (h + 4.4) * 0.5, z0 + t * 0.5)), wall, g, "wood")
	_solid_box("West", Vector3(t, h, c.size.y), _at(Vector3(x0 + t * 0.5, h * 0.5, c.get_center().y)), wall, g, "wood")
	# East: the broken window (knocked out to the floor), z -56 .. -48.
	_solid_box("EastN", Vector3(t, h, 10), _at(Vector3(x1 - t * 0.5, h * 0.5, z0 + 5.0)), wall, g, "wood")
	_solid_box("EastS", Vector3(t, h, 2), _at(Vector3(x1 - t * 0.5, h * 0.5, z1 - 1.0)), wall, g, "wood")
	_solid_box("EastLintel", Vector3(t, h - 4.2, 8), _at(Vector3(x1 - t * 0.5, (h + 4.2) * 0.5, -52)), wall, g, "wood")
	var glass := _mat(Color(0.75, 0.85, 0.9, 0.6), 0.1, 0.2)
	for k in 7:
		var zz := -55.6 + k * 1.2
		var hh := rng.randf_range(0.4, 1.6)
		_bx(Vector3(0.06, hh, 0.5), glass, Transform3D(Basis(Vector3.RIGHT, rng.randf_range(-0.4, 0.4)), Vector3(x1 - 0.1, 4.2 - hh * 0.5, zz)))
		parts.part(_box(Vector3(0.5, 0.03, 0.4)), glass, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(x1 + rng.randf_range(0.5, 4.0), 0.02, zz + rng.randf_range(-0.6, 0.6))))
	# The partition: the hall (front) and the rear room, two doorways and
	# the reception wall between them.
	for r: Vector2 in [Vector2(x0, -14.0), Vector2(-6.0, 6.0), Vector2(14.0, x1)]:
		_solid_box("Partition", Vector3(r.y - r.x, h, 0.4), _at(Vector3((r.x + r.y) * 0.5, h * 0.5, -58)), _mat(Color(0.82, 0.78, 0.68), 0.85), g, "wood")
	_bx(Vector3(10, 0.9, 0.2), _mat(Color(0.35, 0.28, 0.2), 0.8), _at(Vector3(0, 3.0, -57.75)))
	_sign("OFFICE", Vector3(0, 3.0, -57.6), Vector3(0, 0, 1), 70, Color(0.98, 0.92, 0.75), g)
	# Roof and floor.
	_floor("ClubRoof", Rect2(x0 - 0.2, z0 - 0.2, c.size.x + 0.4, c.size.y + 0.4), ROOF_Y, _tex_mat(Color(0.26, 0.25, 0.26), "asphalt", 0.15, 0.8), g, "asphalt", 0.7)
	var lino := CP.blocks(Color(0.75, 0.72, 0.62), Color(0.55, 0.5, 0.42), Color(0.4, 0.38, 0.34), Vector2(1.5, 1.5), 0.03)
	_floor("ClubFloor", Rect2(x0 + t, z0 + t, c.size.x - t * 2.0, c.size.y - t * 2.0), 0.04, lino, g, "concrete", 0.3)
	# Desks, cabinets and a sofa (solid, clear of the ways through).
	# (packed into the corners and against the cabinets: no nooks)
	for d: Vector3 in [Vector3(-21.5, 0, -47.6), Vector3(-20.3, 0, -56.7), Vector3(21.5, 0, -47.6)]:
		_col_box("Desk", Vector3(4.0, 1.6, 2.2), _at(d + Vector3.UP * 0.8), g, "wood")
		_bx(Vector3(4.2, 0.15, 2.3), _mat(Color(0.5, 0.35, 0.22), 0.7), _at(d + Vector3.UP * 1.55))
		_bx(Vector3(1.2, 1.5, 2.1), steel, _at(d + Vector3(1.3, 0.75, 0)))
		_bx(Vector3(1.4, 1.0, 0.15), _mat(Color(0.1, 0.1, 0.12), 0.3), _at(d + Vector3(-0.6, 2.15, 0)))
	for z: float in [-56.4, -53.8]:
		_col_box("Cabinet", Vector3(1.2, 3.2, 2.4), _at(Vector3(x0 + 1.1, 1.6, z)), g, "metal")
		_bx(Vector3(1.2, 3.2, 2.4), _mat(Color(0.5, 0.55, 0.5), 0.6, 0.4), _at(Vector3(x0 + 1.1, 1.6, z)))
	# (shelves and lockers along the partition's back, packed to the walls)
	_col_box("Shelves", Vector3(9.5, 3.6, 1.2), _at(Vector3(-18.75, 1.8, -58.8)), g, "wood")
	_bx(Vector3(9.5, 3.6, 1.2), brown, _at(Vector3(-18.75, 1.8, -58.8)))
	_col_box("Lockers", Vector3(9.5, 4.0, 1.2), _at(Vector3(18.75, 2.0, -58.8)), g, "metal")
	_bx(Vector3(9.5, 4.0, 1.2), _mat(Color(0.35, 0.5, 0.6), 0.5, 0.5), _at(Vector3(18.75, 2.0, -58.8)))
	for p: Vector3 in [Vector3(-12, ROOF_Y - 0.76, -52), Vector3(12, ROOF_Y - 0.76, -52), Vector3(-12, ROOF_Y - 0.76, -62), Vector3(12, ROOF_Y - 0.76, -62)]:
		_bx(Vector3(4.0, 0.08, 1.0), _glow(Color(0.95, 0.95, 0.85), 2.4), _at(p))
	_light("ClubLampW", Vector3(-10, 5.2, -54), Color(1.0, 0.86, 0.66), 1.4, 17.0, g)
	_light("ClubLampE", Vector3(10, 5.2, -60), Color(1.0, 0.86, 0.66), 1.2, 17.0, g)
	# Windows (front and west), lit.
	for x: float in [-19.0, -11.0, 11.0, 19.0]:
		_bx(Vector3(4.2, 2.2, t + 0.08), _glow(Color(1.0, 0.78, 0.45), 1.2), _at(Vector3(x, 3.4, z1 - t * 0.5)))
		_bx(Vector3(4.6, 2.6, t + 0.04), brown, _at(Vector3(x, 3.4, z1 - t * 0.5)))
	for z: float in [-62.0, -54.0]:
		_bx(Vector3(t + 0.08, 2.2, 4.2), _glow(Color(1.0, 0.78, 0.45), 1.2), _at(Vector3(x0 + t * 0.5, 3.4, z)))
		_bx(Vector3(t + 0.04, 2.6, 4.6), brown, _at(Vector3(x0 + t * 0.5, 3.4, z)))
	for s: float in [-1.0, 1.0]:
		_bx(Vector3(0.25, 4.6, 0.3), brown, _at(Vector3(s * 6.1, 2.3, z1 + 0.05)))
		for dx: float in [5.1, 16.1, 21.9]:
			_bx(Vector3(0.25, 4.4, 0.3), brown, _at(Vector3(s * dx, 2.2, z0 - 0.05)))
	# The porch: a low deck you roll up onto, posts, a roof, string lights.
	_curb("Porch", Vector3(0, 0, z1 + 1.75), 0.0, Vector3(44, 0.35, 3.5), plank, g, 0.8)
	for x: float in [-13.0, 13.0]:
		_col_cyl("PorchPost", 0.2, 4.0, Vector3(x, 2.3, z1 + 3.2), g)
		_cy(0.2, 4.0, trim, _at(Vector3(x, 2.3, z1 + 3.2)), -1.0, 8)
	_solid_box("PorchRoof", Vector3(44, 0.3, 3.9), _at(Vector3(0, 4.45, z1 + 1.95)), _mat(Color(0.55, 0.32, 0.22), 0.8), g, "wood")
	_string(Vector3(-22, 4.2, z1 + 3.9), Vector3(22, 4.2, z1 + 3.9), 0.4, 1.4)
	_sign("CLUBHOUSE", Vector3(0, 5.75, z1 + 0.06), Vector3(0, 0, 1), 150, Color(0.98, 0.9, 0.65), g)
	# On the roof: HVAC boxes, the dish, the porch rail round the edge
	# (open where the collapsed trailer and the gantry come in).
	for u: Array in [[Vector3(-8, ROOF_Y, -50), Vector3(4.5, 2.4, 3.2)], [Vector3(8, ROOF_Y, -63.6), Vector3(4.0, 2.2, 3.0)]]:
		var p: Vector3 = u[0]
		var sz: Vector3 = u[1]
		_solid_box("RoofUnit", sz, _at(p + Vector3.UP * sz.y * 0.5), _mat(Color(0.72, 0.74, 0.75), 0.4, 0.6), g, "metal")
		_cy(minf(sz.x, sz.z) * 0.32, 0.1, _mat(Color(0.15, 0.15, 0.16), 0.6), _at(p + Vector3.UP * (sz.y + 0.05)))
	var dp := Vector3(-13, ROOF_Y, -64)
	_beam(dp, dp + Vector3.UP * 1.4, 0.12, steel)
	_cy(1.8, 0.35, _mat(Color(0.82, 0.82, 0.8), 0.5, 0.3), Transform3D(Basis(Vector3.RIGHT, -0.7), dp + Vector3(0, 1.9, 0)), 0.3, 18)
	var ry := ROOF_Y
	_railing(Vector3(x0, ry, z1), Vector3(x1, ry, z1))
	_railing(Vector3(x0, ry, z0), Vector3(x1, ry, z0))
	_railing(Vector3(x0, ry, z0), Vector3(x0, ry, -64))
	_railing(Vector3(x0, ry, -56), Vector3(x0, ry, z1))
	_railing(Vector3(x1, ry, z0), Vector3(x1, ry, -62))
	_railing(Vector3(x1, ry, -54), Vector3(x1, ry, z1))
	# The back yard: bins, a dumpster packed against the fence.
	_col_box("Dumpster", Vector3(7, 3.4, 3.4), _at(Vector3(-17, 1.7, Z0 + 1.9)), g, "metal")
	_bx(Vector3(7, 3.4, 3.4), _mat(Color(0.18, 0.4, 0.28), 0.6, 0.4), _at(Vector3(-17, 1.7, Z0 + 1.9)))
	_bx(Vector3(7.2, 0.25, 3.6), _mat(Color(0.12, 0.25, 0.18), 0.6, 0.4), Transform3D(Basis(Vector3.RIGHT, -0.15), Vector3(-17, 3.5, Z0 + 1.8)))


## The collapsed trailer leaning on the clubhouse: the ramp to its roof.
func _collapsed(g0: Node) -> void:
	var g := _group("CollapsedTrailer", g0)
	var col := Color(0.97, 0.66, 0.58)
	var foot := Vector3(-52, 0, -60)
	var length := absf(CLUB.position.x - foot.x)
	var slope := atan2(ROOF_Y, length)
	_kicker("CollapsedTrailer", foot, -PI * 0.5, length, 8.0, ROOF_Y, _tex_mat(col, "planks", 0.3, 0.85), g, 0.0, "metal")
	# Its roof (the side you drive up), the white band, windows along the
	# tilted sides, the chassis and wheels at the foot.
	var tilt := Basis(Vector3.BACK, slope)
	var mid := foot + Vector3(length * 0.5, ROOF_Y * 0.5, 0)
	var n := tilt * Vector3.UP
	var slab_len := sqrt(length * length + ROOF_Y * ROOF_Y)
	_bx(Vector3(slab_len, 0.06, 7.6), roof_m, Transform3D(tilt, mid + n * 0.04))
	for s: float in [-1.0, 1.0]:
		_bx(Vector3(slab_len, 0.4, 0.06), trim, Transform3D(tilt, mid + Vector3(0, -0.25, s * 4.03)))
		for k in 3:
			var f := 0.45 + k * 0.18
			var p := foot + Vector3(length * f, ROOF_Y * f - 2.4, s * 4.03)
			if p.y < 0.8:
				continue
			_bx(Vector3(2.4, 1.4, 0.06), _mat(Color(0.05, 0.06, 0.07), 0.2, 0.3), Transform3D(tilt, p))
	var black := _mat(Color(0.06, 0.06, 0.06), 0.9)
	for s: float in [-1.0, 1.0]:
		parts.part(_cyl(0.9, 0.6, -1.0, 12), black, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), foot + Vector3(9.0, 0.9, s * 4.2)))
	# Side curbs (the trailer's roof edges) keep you on it.
	for s: float in [-1.0, 1.0]:
		var c := mid + Vector3(0, 0, s * 3.8) + n * 0.25
		_col_box("CollapsedLip", Vector3(slab_len, 0.5, 0.4), Transform3D(tilt, c), terrain, "metal")
		_bx(Vector3(slab_len, 0.5, 0.4), _tex_mat(col, "planks", 0.3, 0.85), Transform3D(tilt, c))
		_bx(Vector3(slab_len, 0.1, 0.46), trim, Transform3D(tilt, c + n * 0.27))
	# Corrugated roof ribs across it, a vent, the awning torn off and lying
	# by the foot, the door end crumpled into the ground.
	var k := 1.0
	while k < slab_len - 0.5:
		_bx(Vector3(0.12, 0.05, 7.4), _mat(Color(0.6, 0.61, 0.62), 0.5, 0.5), Transform3D(tilt, foot + tilt * Vector3(k, 0.07, 0)))
		k += 1.3
	_bx(Vector3(1.2, 0.4, 1.2), steel, Transform3D(tilt, foot + tilt * Vector3(slab_len * 0.62, 0.25, 1.8)))
	for j in 7:
		_bx(Vector3(1.0, 0.08, 4.0), _mat([Color(0.95, 0.35, 0.3), Color(0.97, 0.95, 0.9)][j % 2], 0.8), Transform3D(Basis(Vector3.UP, 0.25) * Basis(Vector3.BACK, 0.08), Vector3(-57.5 + j * 1.0, 0.12, -66.8 + j * 0.25)))
	_bx(Vector3(0.3, 2.0, 8.0), _tex_mat(col.darkened(0.2), "planks", 0.3, 0.85), Transform3D(Basis(Vector3.BACK, 1.25), foot + Vector3(-0.2, 0.1, 0)))
	for j in 5:
		var q := Vector3(CLUB.position.x - rng.randf_range(0.5, 2.5), 0.0, foot.z + rng.randf_range(-6.5, 6.5))
		if absf(q.z - foot.z) < 4.5:
			continue
		parts.part(CP.chunk_mesh(4400 + j), _mat(Color(0.7, 0.66, 0.6), 0.9), Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * rng.randf_range(0.8, 1.5)), q))


# ---------------------------------------------------------------- gantry
## The steel catwalk: from the clubhouse roof across the north-east yard,
## then south along the east trailers' roofs to the water-tower platform.
func _gantry(g0: Node) -> void:
	var g := _group("Gantry", g0)
	var y := ROOF_Y
	_floor("Bridge", Rect2(CLUB.end.x, -62, GX - 4.0 - CLUB.end.x, 8), y, grate, g, "metal", 0.7)
	_floor("Gantry", Rect2(GX - 4.0, -62, 8, DECK.position.y + 62.0), y, grate, g, "metal", 0.7)
	_railing(Vector3(CLUB.end.x, y, -62), Vector3(GX + 4.0, y, -62))
	_railing(Vector3(CLUB.end.x, y, -54), Vector3(GX - 4.0, y, -54))
	_railing(Vector3(GX - 4.0, y, -54), Vector3(GX - 4.0, y, DECK.position.y))
	_railing(Vector3(GX + 4.0, y, -62), Vector3(GX + 4.0, y, DECK.position.y))
	# Posts where there's no trailer under it.
	var posts := [Vector3(36, 0, -61.4), Vector3(36, 0, -54.6), Vector3(48, 0, -61.4), Vector3(48, 0, -54.6),
		Vector3(GX - 3.6, 0, -61.6), Vector3(GX + 3.6, 0, -61.6)]
	for z: float in [6.0, 19.0, 32.0]:
		posts.append(Vector3(GX - 3.6, 0, z))
		posts.append(Vector3(GX + 3.6, 0, z))
	for p: Vector3 in posts:
		_col_box("GantryPost", Vector3(0.5, y - 0.7, 0.5), _at(p + Vector3.UP * (y - 0.7) * 0.5), g, "metal")
		_bx(Vector3(0.5, y - 0.7, 0.5), steel, _at(p + Vector3.UP * (y - 0.7) * 0.5))
		_bx(Vector3(0.9, 0.2, 0.9), steel, _at(p + Vector3.UP * 0.1))
	# Cross beams and stringers under it, amber lamps along the rails.
	var z := -61.0
	while z < DECK.position.y:
		_bx(Vector3(8.0, 0.3, 0.25), steel, _at(Vector3(GX, y - 0.85, z)))
		z += 4.0
	var x := CLUB.end.x + 1.0
	while x < GX - 4.0:
		_bx(Vector3(0.25, 0.3, 8.0), steel, _at(Vector3(x, y - 0.85, -58)))
		x += 4.0
	for s: float in [-1.0, 1.0]:
		_bx(Vector3(0.3, 0.45, DECK.position.y + 62.0), steel, _at(Vector3(GX + s * 3.85, y - 0.92, (DECK.position.y - 62.0) * 0.5)))
	var amber := _glow(Color(1.0, 0.7, 0.3), 3.0)
	z = -58.0
	while z < DECK.position.y:
		for s: float in [-1.0, 1.0]:
			_bx(Vector3(0.2, 0.25, 0.5), amber, _at(Vector3(GX + s * 4.0, y + 1.25, z)))
		z += 10.0
	_string(Vector3(CLUB.end.x, y + 1.1, -62), Vector3(GX + 4.0, y + 1.1, -62), 0.5, 1.6)


# ---------------------------------------------------------------- the tower
func _tower(g0: Node) -> void:
	var g := _group("WaterTower", g0)
	var y := ROOF_Y
	var d := DECK
	_floor("TowerDeck", d, y, plank, g, "wood", 0.7)
	var legs := [Vector3(TANK.x - 6.5, 0, TANK.y - 5.0), Vector3(TANK.x + 6.5, 0, TANK.y - 5.0), Vector3(TANK.x - 6.5, 0, TANK.y + 5.0), Vector3(TANK.x + 6.5, 0, TANK.y + 5.0)]
	var top := 12.0
	var leg_m := _mat(Color(0.45, 0.26, 0.16), 0.85, 0.4)
	for p: Vector3 in legs:
		_col_cyl("TowerLeg", 0.6, top, p + Vector3.UP * top * 0.5, g)
		_cy(0.6, top, leg_m, _at(p + Vector3.UP * top * 0.5), -1.0, 10)
	for p: Vector3 in [Vector3(d.position.x + 0.6, 0, d.position.y + 0.6), Vector3(d.end.x - 0.6, 0, d.position.y + 0.6), Vector3(d.position.x + 0.6, 0, d.end.y - 0.6), Vector3(d.end.x - 0.6, 0, d.end.y - 0.6)]:
		_col_cyl("DeckPost", 0.4, y - 0.7, p + Vector3.UP * (y - 0.7) * 0.5, g)
		_cy(0.4, y - 0.7, steel, _at(p + Vector3.UP * (y - 0.7) * 0.5), -1.0, 8)
	# Braces between the legs above the deck (high: firing windows below).
	for i in 4:
		var a: Vector3 = legs[[0, 1, 3, 2][i]]
		var b: Vector3 = legs[[1, 3, 2, 0][i]]
		_beam(a + Vector3.UP * 9.6, b + Vector3.UP * 11.8, 0.14, leg_m)
		_beam(b + Vector3.UP * 9.6, a + Vector3.UP * 11.8, 0.14, leg_m)
		_beam(a + Vector3.UP * 2.5, b + Vector3.UP * 2.5, 0.12, leg_m)
	# The tank: rusted, a cream band, the roof cone, a catwalk, the beacon.
	var tc := Vector3(TANK.x, 0, TANK.y)
	_cy(7.0, 8.0, _mat(Color(0.56, 0.36, 0.24), 0.85, 0.45), _at(tc + Vector3.UP * (top + 4.0)), -1.0, 32)
	_cy(7.05, 2.2, _mat(Color(0.9, 0.86, 0.72), 0.7, 0.2), _at(tc + Vector3.UP * (top + 5.2)), -1.0, 32)
	_cy(7.1, 0.6, _mat(Color(0.95, 0.4, 0.55), 0.6), _at(tc + Vector3.UP * (top + 3.8)), -1.0, 32)
	_cy(7.3, 3.2, _mat(Color(0.48, 0.3, 0.2), 0.85, 0.4), _at(tc + Vector3.UP * (top + 9.6)), 0.6, 32)
	_cy(7.0, 1.0, _mat(Color(0.42, 0.26, 0.17), 0.85, 0.4), _at(tc + Vector3.UP * (top - 0.4)), 5.0, 32)
	for k in 24:
		var a := TAU * k / 24.0
		_beam(tc + Vector3(cos(a) * 7.8, top + 0.1, sin(a) * 7.8), tc + Vector3(cos(a) * 7.8, top + 1.2, sin(a) * 7.8), 0.04, steel, 4)
		_beam(tc + Vector3(cos(a) * 7.8, top + 1.2, sin(a) * 7.8), tc + Vector3(cos(a + TAU / 24.0) * 7.8, top + 1.2, sin(a + TAU / 24.0) * 7.8), 0.04, steel, 4)
	_cy(7.9, 0.12, grate, _at(tc + Vector3.UP * top), 7.9, 32)
	parts.part(_sphere(0.6, 8), _glow(Color(1.0, 0.12, 0.08), 6.0), _at(tc + Vector3.UP * (top + 11.4)))
	var lp: Vector3 = legs[3]
	_beam(lp + Vector3(0.7, 0, 0.7), lp + Vector3(0.7, top, 0.7), 0.05, steel, 4)
	_beam(lp + Vector3(1.2, 0, 0.2), lp + Vector3(1.2, top, 0.2), 0.05, steel, 4)
	for k in 24:
		_beam(lp + Vector3(0.7, 0.5 + k * 0.5, 0.7), lp + Vector3(1.2, 0.5 + k * 0.5, 0.2), 0.03, steel, 4)
	# The deck's railings (open to the gantry, north, and the ramp, west).
	_railing(Vector3(d.position.x, y, d.position.y), Vector3(GX - 4.0, y, d.position.y))
	_railing(Vector3(GX + 4.0, y, d.position.y), Vector3(d.end.x, y, d.position.y))
	_railing(Vector3(d.position.x, y, d.end.y), Vector3(d.end.x, y, d.end.y))
	_railing(Vector3(d.end.x, y, d.position.y), Vector3(d.end.x, y, d.end.y))
	_railing(Vector3(d.position.x, y, d.position.y), Vector3(d.position.x, y, 50))
	_railing(Vector3(d.position.x, y, 58), Vector3(d.position.x, y, d.end.y))
	# The service ramp down to the west (the second way up, the way down).
	var foot := Vector3(24, 0, 54)
	var length := d.position.x - foot.x
	_kicker("TowerRamp", foot, -PI * 0.5, length, 8.0, y, grate, g, 0.0, "metal")
	var slope := atan2(y, length)
	var tilt := Basis(Vector3.BACK, slope)
	var mid := foot + Vector3(length * 0.5, y * 0.5, 0)
	for s: float in [-1.0, 1.0]:
		_railing(foot + Vector3(1.0, 0.25, s * 3.9), Vector3(d.position.x, y, foot.z + s * 3.9))
		_bx(Vector3(sqrt(length * length + y * y), 0.5, 0.15), safety, Transform3D(tilt, mid + Vector3(0, -0.2, s * 4.0)))
	# Strings of lights from the tank's catwalk down to the deck corners.
	for p: Vector3 in [Vector3(d.position.x, y + 1.1, d.position.y), Vector3(d.end.x, y + 1.1, d.position.y), Vector3(d.position.x, y + 1.1, d.end.y), Vector3(d.end.x, y + 1.1, d.end.y)]:
		var q := tc + (Vector3(p.x, 0, p.z) - tc).normalized() * 7.8 + Vector3.UP * (top + 1.2)
		_string(q, p, 0.8, 1.4)
	# The firewood pile, packed into the north-east corner.
	_col_box("Firewood", Vector3(6.0, 2.4, 5.0), _at(Vector3(79, 1.2, Z0 + 4.0)), g, "wood")
	var logw := _mat(Color(0.5, 0.35, 0.2), 0.9)
	for row in 4:
		for k in 6:
			parts.part(_cyl(0.42, 4.9, -1.0, 8), logw, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(76.5 + k * 0.95 + (row % 2) * 0.45, 0.42 + row * 0.66, Z0 + 4.0)))


# ---------------------------------------------------------------- propane
func _propane(g0: Node) -> void:
	var g := _group("PropaneYard", g0)
	var y := YARD
	_floor("PropanePad", y, 0.02, concrete, g, "concrete", 0.3)
	# The fence (west and east): open north and south, so the gaps between
	# the tanks are lanes through the yard, not bays.
	var fh := 3.6
	_chain_fence(Vector3(y.position.x, 0, y.position.y), Vector3(y.position.x, 0, y.end.y), fh, fh + 0.4)
	_chain_fence(Vector3(y.end.x, 0, y.position.y), Vector3(y.end.x, 0, y.end.y), fh, fh + 0.4)
	# Hazard stripes along the fences' foot and painted on the pad's ends.
	var yel := _mat(Color(0.95, 0.78, 0.1), 0.6)
	var blk := _mat(Color(0.08, 0.08, 0.08), 0.6)
	for fx: float in [y.position.x, y.end.x]:
		var z := y.position.y
		var k := 0
		while z < y.end.y - 0.01:
			_bx(Vector3(0.12, 0.6, 1.0), yel if k % 2 == 0 else blk, _at(Vector3(fx - signf(fx) * 0.15, 0.3, z + 0.5)))
			z += 1.0
			k += 1
	for pz: float in [y.position.y + 0.4, y.end.y - 0.4]:
		var x := y.position.x
		var k := 0
		while x < y.end.x - 0.01:
			_bx(Vector3(0.7, 0.03, 0.5), yel if k % 2 == 0 else blk, Transform3D(Basis(Vector3.UP, 0.6), Vector3(x + 0.5, 0.035, pz)))
			x += 1.0
			k += 1
	# Three tanks (explosive cover): they hiss and glow, then blow.
	var white := _mat(Color(0.94, 0.94, 0.9), 0.4, 0.3)
	for tx: float in [-9.0, 0.0, 9.0]:
		var c := Vector3(tx, 0, 48.0)
		_col_box("Tank", Vector3(2.7, 3.3, 8.4), _at(c + Vector3.UP * 1.65), g, "metal")
		_cy(1.3, 6.0, white, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), c + Vector3.UP * 1.9), -1.0, 18)
		for s: float in [-1.0, 1.0]:
			parts.part(_sphere(1.3, 14), white, Transform3D(Basis.from_scale(Vector3(1, 1, 0.75)), c + Vector3(0, 1.9, s * 3.0)))
			_bx(Vector3(2.0, 0.7, 0.5), _mat(Color(0.5, 0.5, 0.5), 0.8), _at(c + Vector3(0, 0.35, s * 2.2)))
		_cy(0.3, 0.6, steel, _at(c + Vector3(0, 3.4, 0.5)))
		_cy(0.42, 0.12, _mat(Color(0.85, 0.15, 0.1), 0.5), _at(c + Vector3(0, 3.75, 0.5)))
		_bx(Vector3(0.05, 0.8, 3.6), _mat(Color(0.85, 0.15, 0.1), 0.5), _at(c + Vector3(-1.32, 1.9, 0)))
		_bx(Vector3(0.05, 0.8, 3.6), _mat(Color(0.85, 0.15, 0.1), 0.5), _at(c + Vector3(1.32, 1.9, 0)))
		_blast("Propane%d" % int(tx + 10.0), c, g)
	for e: Array in [[Vector3(y.position.x - 0.3, 2.6, y.get_center().y), Vector3(-1, 0, 0)], [Vector3(y.end.x + 0.3, 2.6, y.get_center().y), Vector3(1, 0, 0)],
			[Vector3(y.position.x + 0.3, 2.6, y.get_center().y), Vector3(1, 0, 0)], [Vector3(y.end.x - 0.3, 2.6, y.get_center().y), Vector3(-1, 0, 0)]]:
		_sign("DANGER - PROPANE", e[0], e[1], 64, Color(1.0, 0.3, 0.15), g)
	for tx: float in [-9.0, 0.0, 9.0]:
		for s2: float in [-1.0, 1.0]:
			_sign("PROPANE", Vector3(tx, 2.2, 48.0 + s2 * 3.98), Vector3(0, 0, s2), 60, Color(0.85, 0.15, 0.1), g)


# ---------------------------------------------------------------- the pool
func _pool(g0: Node) -> void:
	var g := _group("Pool", g0)
	var p := POOL
	# The deck round it.
	for r: Rect2 in [Rect2(X0, 37, p.position.x - X0, Z1 - 37), Rect2(p.end.x, 37, 4, Z1 - 37), Rect2(p.position.x, 37, p.size.x, p.position.y - 37), Rect2(p.position.x, p.end.y, p.size.x, Z1 - p.end.y)]:
		_floor("PoolDeck", r, 0.0, concrete, g, "concrete", 0.3)
	# The bowl: tiled floor, ramps up at both ends (full width), walls.
	var flat0 := p.position.x + 13.0
	var flat1 := p.end.x - 13.0
	_floor("PoolFloor", Rect2(flat0, p.position.y, flat1 - flat0, p.size.y), POOL_Y, tile, g, "concrete", 1.0)
	_kicker("PoolRampW", Vector3(flat0, POOL_Y, p.get_center().y), PI * 0.5, 13.0, p.size.y - 0.04, -POOL_Y, tile, g, 0.0, "concrete")
	_kicker("PoolRampE", Vector3(flat1, POOL_Y, p.get_center().y), -PI * 0.5, 13.0, p.size.y - 0.04, -POOL_Y, tile, g, 0.0, "concrete")
	for s: float in [-1.0, 1.0]:
		var wz := p.position.y - 0.5 if s < 0.0 else p.end.y + 0.5
		_solid_box("PoolWall", Vector3(p.size.x, 4.6, 1.0), _at(Vector3(p.get_center().x, -0.3 - 2.3, wz)), tile, g, "concrete")
	# Coping, lane lines, the drain, leaves, a dirty puddle.
	var cope := _mat(Color(0.92, 0.9, 0.85), 0.7)
	for s: float in [-1.0, 1.0]:
		_bx(Vector3(p.size.x + 0.6, 0.06, 0.7), cope, _at(Vector3(p.get_center().x, 0.03, (p.position.y + 0.35) if s < 0.0 else (p.end.y - 0.35))))
	for s: float in [-1.0, 1.0]:
		_bx(Vector3(0.7, 0.06, p.size.y), cope, _at(Vector3((p.position.x + 0.35) if s < 0.0 else (p.end.x - 0.35), 0.03, p.get_center().y)))
	var dark := _mat(Color(0.12, 0.25, 0.42), 0.6)
	for k in 4:
		var lz := p.position.y + 3.0 + k * 4.66
		_bx(Vector3(flat1 - flat0, 0.02, 0.35), dark, _at(Vector3((flat0 + flat1) * 0.5, POOL_Y + 0.01, lz)))
	_cy(0.6, 0.02, _mat(Color(0.08, 0.08, 0.08), 0.5), _at(Vector3(p.get_center().x, POOL_Y + 0.012, p.get_center().y)))
	_cy(2.6, 0.02, _mat(Color(0.25, 0.3, 0.22, 0.85), 0.1, 0.2), _at(Vector3(p.get_center().x + 1.5, POOL_Y + 0.014, p.get_center().y + 4.0)))
	var leaf := _mat(Color(0.5, 0.35, 0.15), 0.9)
	for k in 60:
		var q := Vector3(rng.randf_range(flat0 - 4, flat1 + 4), POOL_Y + 0.02, rng.randf_range(p.position.y + 0.5, p.end.y - 0.5))
		if q.x < flat0 or q.x > flat1:
			continue
		_bx(Vector3(0.35, 0.02, 0.22), leaf, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), q))
	# Ladders (chrome) down the side walls, lights in the walls (dead).
	var chrome := _mat(Color(0.85, 0.87, 0.9), 0.2, 0.9)
	for lx: float in [p.position.x + 8.0, p.position.x + 25.0]:
		for s: float in [-0.5, 0.5]:
			_beam(Vector3(lx + s, 0.9, p.position.y - 0.2), Vector3(lx + s, 0.2, p.position.y + 0.35), 0.06, chrome, 6)
			_beam(Vector3(lx + s, 0.2, p.position.y + 0.35), Vector3(lx + s, POOL_Y + 0.2, p.position.y + 0.35), 0.06, chrome, 6)
	# The diving board (a launch out over the deep end).
	_kicker("DivingBoard", Vector3(-56, 0, 35.5), PI, 5.0, 3.6, 1.5, _mat(Color(0.25, 0.55, 0.85), 0.5), g, 0.0, "wood")
	for s: float in [-1.0, 1.0]:
		_beam(Vector3(-56 + s * 2.0, 0, 37.0), Vector3(-56 + s * 2.0, 2.4, 39.0), 0.06, chrome, 6)
	# Burst pipes along the floor at the walls: hot water on a cycle.
	var pipe := _mat(Color(0.55, 0.4, 0.28), 0.6, 0.6)
	for e: Array in [[Vector3(p.get_center().x + 1.0, POOL_Y, p.position.y + 0.6), 0.0], [Vector3(p.get_center().x - 1.0, POOL_Y, p.end.y - 0.6), 1.7]]:
		var c: Vector3 = e[0]
		_beam(c + Vector3(-4, 0.35, 0), c + Vector3(4, 0.35, 0), 0.3, pipe, 8)
		_hazard("HotWater", "damage", c + Vector3(0, 1.4, signf(p.get_center().y - c.z) * 1.0), Vector3(3.2, 1.4, 1.3), g, {"dps": 14.0, "pulse_on": 1.4, "pulse_off": 3.0 + float(e[1]), "fx": "steam"})
	# The pump shed, packed against the west fence (it screens the pad).
	# (6 m deep: the deck beside it stays a 6 m lane)
	_solid_box("PumpShed", Vector3(6, 4.6, 6), _at(Vector3(X0 + 3.0, 2.3, 46)), _tex_mat(Color(0.82, 0.88, 0.86), "planks", 0.3, 0.85), g, "wood")
	_bx(Vector3(6.6, 0.3, 6.8), _mat(Color(0.4, 0.45, 0.48), 0.6, 0.5), Transform3D(Basis(Vector3.BACK, 0.12), Vector3(X0 + 3.0, 4.85, 46)))
	_bx(Vector3(0.08, 3.0, 2.0), _mat(Color(0.3, 0.42, 0.5), 0.6), _at(Vector3(X0 + 6.05, 1.5, 46)))
	_beam(Vector3(X0 + 6.0, 0.25, 43.4), Vector3(p.position.x + 0.5, 0.25, 43.4), 0.16, pipe, 8)
	_sign("POOL CLOSED", Vector3(X0 + 6.1, 3.6, 46), Vector3(1, 0, 0), 60, Color(0.95, 0.2, 0.15), g)
	var lean := _tex_mat(Color(0.7, 0.76, 0.74), "planks", 0.3, 0.85)
	_corner(Vector3(X0, 0, 40.5), Vector3(X0 + 2.5, 0, 43.0), lean, g, 2.2)
	_corner(Vector3(X0, 0, 51.5), Vector3(X0 + 2.5, 0, 49.0), lean, g, 2.2)
	# Sun loungers (melted) and umbrellas along the south fence, packed.
	for k in 3:
		var q := Vector3(-57.5 + k * 5.0, 0, Z1 - 1.2)
		_col_box("Lounger", Vector3(5.0, 0.9, 2.0), _at(q + Vector3.UP * 0.45), g)
		_bx(Vector3(5.0, 0.18, 2.0), _mat([Color(0.95, 0.5, 0.3), Color(0.3, 0.75, 0.75)][k % 2], 0.5), Transform3D(Basis(Vector3.BACK, 0.12 if k % 2 == 0 else -0.25), q + Vector3.UP * 0.75))
	for q: Vector3 in [Vector3(-53.5, 0, Z1 - 1.0), Vector3(-46.5, 0, Z1 - 1.0)]:
		_beam(q, q + Vector3.UP * 5.0, 0.07, chrome)
		_cy(3.0, 0.8, _mat(Color(0.95, 0.4, 0.4), 0.7), Transform3D(Basis(Vector3.RIGHT, 0.25), q + Vector3.UP * 5.0), 0.15, 12)


# ---------------------------------------------------------------- yards
func _yards(g0: Node) -> void:
	var g := _group("Yards", g0)
	# The boat on its trailer (west gravel: it screens the west spawn).
	var bp := Vector3(-54, 0, 29.0)
	var hull := PackedVector3Array([
		Vector3(-6.0, 1.0, -1.2), Vector3(-6.0, 1.0, 1.2), Vector3(5.2, 1.0, -1.6), Vector3(5.2, 1.0, 1.6),
		Vector3(-6.6, 3.4, -1.9), Vector3(-6.6, 3.4, 1.9), Vector3(6.0, 3.6, -2.3), Vector3(6.0, 3.6, 2.3),
		Vector3(-7.4, 3.6, 0.0)])
	_hull_body("Boat", hull, _at(bp), _mat(Color(0.95, 0.95, 0.93), 0.45), g, "metal")
	_bx(Vector3(12.4, 0.4, 0.06), _mat(Color(0.15, 0.35, 0.75), 0.5), _at(bp + Vector3(-0.4, 3.0, 2.15)))
	_bx(Vector3(12.4, 0.4, 0.06), _mat(Color(0.15, 0.35, 0.75), 0.5), _at(bp + Vector3(-0.4, 3.0, -2.15)))
	_bx(Vector3(3.0, 1.2, 3.4), _mat(Color(0.25, 0.3, 0.35, 0.8), 0.2, 0.3), Transform3D(Basis(Vector3.BACK, -0.3), bp + Vector3(1.0, 4.2, 0)))
	_bx(Vector3(1.0, 2.2, 1.0), _mat(Color(0.12, 0.12, 0.14), 0.4, 0.5), _at(bp + Vector3(6.6, 2.6, 0)))
	_bx(Vector3(12.0, 0.3, 0.3), steel, _at(bp + Vector3(0, 0.75, -1.1)))
	_bx(Vector3(12.0, 0.3, 0.3), steel, _at(bp + Vector3(0, 0.75, 1.1)))
	for s: float in [-1.0, 1.0]:
		parts.part(_cyl(0.75, 0.5, -1.0, 12), _mat(Color(0.06, 0.06, 0.06), 0.9), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), bp + Vector3(1.0, 0.75, s * 1.6)))
	_beam(bp + Vector3(-6.2, 0.75, 0), bp + Vector3(-8.5, 0.6, 0), 0.12, steel)
	_sign("SEA DOG", bp + Vector3(-1.5, 2.2, 1.99), Vector3(0, 0, 1), 70, Color(0.15, 0.25, 0.55), g)
	# Picnic tables in the north-east yard (cover under the bridge).
	_picnic(Vector3(38, 0, -74.5), 0.0, g)
	_chair(Vector3(-27, 0, -74.5), -0.3, Color(0.9, 0.35, 0.4), g)
	for p: Vector3 in [Vector3(25.5, 0, Z0 + 1.4), Vector3(-36, 0, Z0 + 1.4), Vector3(53.5, 0, 42.8)]:
		_flamingo(p, rng.randf() * TAU, g)
	# A camper and a garden shed packed against the north fence.
	var cp := Vector3(-40.5, 0, Z0 + 2.75)
	_col_box("Camper", Vector3(11, 4.8, 4.8), _at(cp + Vector3.UP * 2.6), g, "metal")
	_bx(Vector3(11, 4.2, 4.8), _tex_mat(Color(0.93, 0.88, 0.76), "planks", 0.3, 0.8), _at(cp + Vector3.UP * 2.9))
	_bx(Vector3(11.1, 0.7, 4.9), _mat(Color(0.55, 0.32, 0.2), 0.7), _at(cp + Vector3.UP * 2.4))
	_bx(Vector3(2.2, 1.2, 4.9), _glow(Color(1.0, 0.75, 0.42), 1.2), _at(cp + Vector3(-2.5, 3.6, 0)))
	_bx(Vector3(1.4, 2.8, 0.1), _mat(Color(0.4, 0.3, 0.2), 0.8), _at(cp + Vector3(2.5, 2.2, 2.45)))
	for sx: float in [-3.0, 3.0]:
		parts.part(_cyl(0.75, 0.5, -1.0, 12), _mat(Color(0.06, 0.06, 0.06), 0.9), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), cp + Vector3(sx, 0.75, 2.45)))
	var sp := Vector3(X0 + 3.0, 0, Z0 + 3.0)
	_solid_box("Shed", Vector3(6, 4.0, 6), _at(sp + Vector3.UP * 2.0), _tex_mat(Color(0.62, 0.78, 0.7), "planks", 0.3, 0.85), g, "wood")
	_bx(Vector3(6.8, 0.3, 6.8), _mat(Color(0.35, 0.25, 0.2), 0.8), Transform3D(Basis(Vector3.RIGHT, 0.15), sp + Vector3.UP * 4.3))
	_bx(Vector3(2.4, 3.0, 0.08), _mat(Color(0.95, 0.94, 0.9), 0.7), _at(sp + Vector3(0, 1.5, 3.02)))
	_corner(Vector3(X0, 0, Z0 + 8.5), Vector3(X0 + 2.5, 0, Z0 + 6.0), _tex_mat(Color(0.55, 0.7, 0.62), "planks", 0.3, 0.85), g, 2.2)
	_corner(Vector3(X0 + 8.5, 0, Z0), Vector3(X0 + 6.0, 0, Z0 + 2.5), _tex_mat(Color(0.55, 0.7, 0.62), "planks", 0.3, 0.85), g, 2.2)
	# Litter and oil on the ground (flat): paper plates, cups, crushed cans.
	var lit_cols := [Color(0.95, 0.95, 0.92), Color(0.9, 0.2, 0.15), Color(0.2, 0.45, 0.85), Color(0.95, 0.8, 0.2)]
	var oil := _mat(Color(0.08, 0.07, 0.07, 0.7), 0.2, 0.2)
	var placed := 0
	var tries := 0
	while placed < 260 and tries < 4000:
		tries += 1
		var q := Vector3(rng.randf_range(X0 + 1, X1 - 1), 0.0, rng.randf_range(Z0 + 1, Z1 - 1))
		if _indoors(q):
			continue
		placed += 1
		if placed % 5 == 0:
			var r := rng.randf_range(0.8, 2.0)
			parts.part(_cyl(1.0, 0.01, -1.0, 12), oil, Transform3D(Basis.from_scale(Vector3(r, 1.0, r * 0.7)).rotated(Vector3.UP, rng.randf() * TAU), q + Vector3.UP * 0.015))
		else:
			var c: Color = lit_cols[rng.randi() % lit_cols.size()]
			if rng.randf() < 0.5:
				parts.part(_cyl(0.3, 0.03, -1.0, 10), _mat(c, 0.8), _at(q + Vector3.UP * 0.03))
			else:
				parts.part(_box(Vector3(0.32, 0.08, 0.14)), _mat(c, 0.4, 0.6), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), q + Vector3.UP * 0.05))
	# A junction box in the NE yard by the fence, sparking.
	_col_box("JunctionBox", Vector3(2.4, 3.0, 1.4), _at(Vector3(74.5, 1.5, Z0 + 0.9)), g, "metal")
	_bx(Vector3(2.4, 3.0, 1.4), _mat(Color(0.4, 0.45, 0.42), 0.6, 0.5), _at(Vector3(74.5, 1.5, Z0 + 0.9)))
	_hazard("Sparks", "damage", Vector3(74.5, 1.2, Z0 + 2.1), Vector3(1.3, 0.9, 0.5), g, {"dps": 10.0, "pulse_on": 0.7, "pulse_off": 1.8, "fx": "sparks"})


## Inside a building, a trailer, the pool or the propane yard (no litter).
func _indoors(q: Vector3) -> bool:
	for zc: float in WROW:
		if q.x > -72.5 and q.x < -49.5 and absf(q.z - zc) < 8.5:
			return true
	for zc: float in EROW:
		if q.x > 49.5 and q.x < 72.5 and absf(q.z - zc) < 8.5:
			return true
	for r: Rect2 in [CLUB.grow(1.0), POOL.grow(1.0), YARD.grow(1.0), Rect2(-RX + RH, -RZ + RH, (RX - RH) * 2.0, (RZ - RH) * 2.0), DECK.grow(1.0)]:
		if r.has_point(Vector2(q.x, q.z)):
			return true
	return false


# ---------------------------------------------------------------- lights
func _lights(g0: Node) -> void:
	var g := _group("Lights", g0)
	var warm := Color(1.0, 0.72, 0.45)
	# Area fills (string-lit yards).
	for e: Array in [[Vector3(0, 9, -40), 30.0, 1.1], [Vector3(-55, 9, -63), 26.0, 0.9], [Vector3(44, 9, -66), 26.0, 0.9],
			[Vector3(-60, 8, 46), 30.0, 1.0], [Vector3(10, 8, 62), 30.0, 1.0], [Vector3(64, 5.2, 52), 18.0, 0.9],
			[Vector3(64, 8, 20), 26.0, 0.9], [Vector3(77, 7, -24), 24.0, 0.8]]:
		_light("Fill", e[0], warm, e[2], e[1], g)
	# Strings: over the common from four poles, across the trailer lanes,
	# round the pool, along the seawall fence.
	var pole := _mat(Color(0.32, 0.24, 0.17), 0.9)
	var corners := [Vector3(-30.5, 0, -22.5), Vector3(30.5, 0, -22.5), Vector3(30.5, 0, 22.5), Vector3(-30.5, 0, 22.5)]
	for c: Vector3 in corners:
		_col_cyl("LightPole", 0.22, 9.0, c + Vector3.UP * 4.5, g)
		_cy(0.2, 9.0, pole, _at(c + Vector3.UP * 4.5), -1.0, 8)
	for i in 4:
		var a: Vector3 = corners[i] + Vector3.UP * 8.6
		var b: Vector3 = corners[(i + 1) % 4] + Vector3.UP * 8.6
		_string(a, b, 2.2, 1.8)
		_string(a, Vector3(0, 11.5, 0), 1.5, 1.6)
	for zc: float in WROW.slice(0, 3):
		_string(Vector3(-50.3, 5.9, zc + 4.1), Vector3(-50.3, 5.9, zc + 15.9), 1.1, 1.3)
		_string(Vector3(-71.7, 5.9, zc + 4.1), Vector3(-71.7, 5.9, zc + 15.9), 1.1, 1.3)
	for zc: float in EROW.slice(0, 2):
		_string(Vector3(50.3, 5.9, zc + 4.1), Vector3(50.3, 5.9, zc + 15.9), 1.1, 1.3)
		_string(Vector3(71.7, 5.9, zc + 4.1), Vector3(71.7, 5.9, zc + 15.9), 1.1, 1.3)
	var pp := [Vector3(-80.0, 0, 31.0), Vector3(-37.5, 0, 38.6), Vector3(-37.5, 0, 61.4), Vector3(-76.6, 0, 67.0)]
	for c: Vector3 in pp:
		_col_cyl("LightPole", 0.18, 6.5, c + Vector3.UP * 3.25, g)
		_cy(0.16, 6.5, pole, _at(c + Vector3.UP * 3.25), -1.0, 8)
	for i in 4:
		_string(pp[i] + Vector3.UP * 6.2, pp[(i + 1) % 4] + Vector3.UP * 6.2, 1.2, 1.5)
	_string(pp[0] + Vector3.UP * 6.2, pp[2] + Vector3.UP * 6.2, 1.8, 1.5)
	var x := -36.0
	while x < X1 - 4.0:
		_string(Vector3(x, 4.1, Z1 + 0.12), Vector3(x + 14.0, 4.1, Z1 + 0.12), 0.7, 1.4)
		x += 14.0
	_string(Vector3(-22, 6.8, -66.2), Vector3(-50, 5.0, Z0 + 0.2), 1.0, 1.5)
	_string(Vector3(22, 6.8, -66.2), Vector3(44, 5.0, Z0 + 0.2), 1.0, 1.5)


# ---------------------------------------------------------------- spawns etc
func _spawns(g0: Node) -> void:
	var g := _group("Spawns", g0)
	# Protected bays (a low wall behind and both sides), each facing open
	# floor, screened from the others (the boat, the firewood, the pump
	# shed, the clubhouse).
	# (7.5 m or more from the fence: the chase camera starts inside; the
	# bay's back is a block right back to the fence, no gap behind it)
	var spots := [["Spawn1", Vector3(-74.4, 0, 28.5), Vector3(1, 0, 0), 3.7],      # west gravel
		["Spawn2", Vector3(74.4, 0, 22.0), Vector3(-1, 0, 0), 3.7],                 # east gravel
		["Spawn3", Vector3(-79.5, 0, 57.5), Vector3(0, 0, -1), 6.6],                # pool service pad
		["Spawn4", Vector3(0.0, 0, -73.8), Vector3(0, 0, 1), 4.3]]                  # clubhouse rear
	var bay := _tex_mat(Color(0.7, 0.68, 0.64), "stone", 0.25)
	for s in spots:
		var p: Vector3 = s[1]
		var f: Vector3 = (s[2] as Vector3).normalized()
		var back: float = s[3]
		_battle_spawn(s[0], p, f, g)
		var b := Basis(Vector3.UP, atan2(-f.x, -f.z))
		_solid_box("BayBack", Vector3(7, 1.6, 0.6 + back), Transform3D(b, p + b * Vector3(0, 0.8, 3.6 + back * 0.5)), bay, g, "concrete")
		# (the pool pad's has no side walls: with the shed, the fence and the
		# pool round it they'd make a pocket)
		if str(s[0]) != "Spawn3":
			for k: float in [-1.0, 1.0]:
				_solid_box("BaySide", Vector3(0.6, 1.6, 5.0), Transform3D(b, p + b * Vector3(k * 3.8, 0.8, 1.4)), bay, g, "concrete")
		_own(_mi("BayPaint", _box(Vector3(5.6, 0.02, 6.0)), _mat(Color(0.95, 0.5, 0.1, 0.35), 0.6), Transform3D(b, p + b * Vector3(0, 0.025, 0.6))), g)
	# The inside corners the bays' back blocks make with the fence.
	for c: Array in [[Vector3(X0, 0, 22.5), Vector3(X0 + 2.5, 0, 25.0)], [Vector3(X0, 0, 34.5), Vector3(X0 + 2.5, 0, 32.0)],
			[Vector3(X1, 0, 16.0), Vector3(X1 - 2.5, 0, 18.5)], [Vector3(X1, 0, 28.0), Vector3(X1 - 2.5, 0, 25.5)],
			[Vector3(X0, 0, 58.3), Vector3(X0 + 2.5, 0, 60.8)], [Vector3(-76.0, 0, 65.5), Vector3(-73.5, 0, Z1)],
			[Vector3(-6.0, 0, Z0), Vector3(-3.5, 0, Z0 + 2.5)], [Vector3(6.0, 0, Z0), Vector3(3.5, 0, Z0 + 2.5)]]:
		_corner(c[0], c[1], bay, g)


func _pickups(g0: Node) -> void:
	var g := _group("Pickups", g0)
	# The doc's plan: health on the pool service pad and in the clubhouse's
	# rear room, turbo in the west gravel and at the east loop turn,
	# weapons at the trailers' back doors and the propane service entrance,
	# special charge up on the water tower.
	_battle_pickup("health", Vector3(-73, 0, 51.5), g)
	_battle_pickup("health", Vector3(-18, 0.04, -62), g)
	_battle_pickup("turbo", Vector3(-50, 0, 24), g)
	_battle_pickup("turbo", Vector3(RX, 0, RZ + 2.0), g)
	_battle_pickup("weapon", Vector3(-77, 0, WROW[1]), g)
	_battle_pickup("weapon", Vector3(77, 0, EROW[1]), g)
	_battle_pickup("weapon", Vector3(0, 0, 61), g)
	_battle_pickup("special", Vector3(TANK.x, ROOF_Y, TANK.y), g)
	# Extras on the nav points (open, drivable floor), ground copies of the
	# high ones.
	for p: Vector3 in [Vector3(0, 0, -40), Vector3(-RX, 0, -4), Vector3(RX, 0, -14), Vector3(-77, 0, 6), Vector3(77, 0, -44),
			Vector3(GX, ROOF_Y, -34), Vector3(0, ROOF_Y, -56), Vector3(-53, POOL_Y, 50), Vector3(20, 0, 46), Vector3(-26, 0, 48),
			Vector3(50, 0, 12.5), Vector3(50, 0, -66), Vector3(-50, 0, -71), Vector3(-RX, 0, 26), Vector3(RX, 0, -34), Vector3(-56, 0, 62.8)]:
		_battle_pickup("weapon", p, g)
	_battle_pickup("weapon", Vector3(-27, 0, -12), g, "homing")
	_battle_pickup("weapon", Vector3(27, 0, 12), g, "homing")
	_battle_pickup("health", Vector3(70, 0, 38), g)
	_battle_pickup("health", Vector3(-RX, 0, -44), g)
	_battle_pickup("turbo", Vector3(-77, 0, -52), g)
	_battle_pickup("turbo", Vector3(GX, ROOF_Y, 16), g)
	_battle_pickup("special", Vector3(14, 0, 0), g)


func _navs(g0: Node) -> void:
	var g := _group("Nav", g0)
	var R := ROOF_Y
	var P := POOL_Y
	var pts := {}
	# The loop: west and east chains (one point level with each trailer and
	# lane), the north and south roads.
	var zs := [-44, -34, -24, -14, -4, 6, 16, 26, 36]
	for i in zs.size():
		var z: int = zs[i]
		var wl: Array = []
		var el: Array = []
		if i + 1 < zs.size():
			wl.append("w%d" % zs[i + 1])
			el.append("e%d" % zs[i + 1])
		pts["w%d" % z] = [Vector3(-RX, 0, z), wl]
		pts["e%d" % z] = [Vector3(RX, 0, z), el]
	(pts["w-34"][1] as Array).append("n-19")
	(pts["e-34"][1] as Array).append("n19")
	(pts["w36"][1] as Array).append_array(["s-19", "cw"])
	(pts["w26"][1] as Array).append_array(["s-19", "wgB"])
	(pts["e36"][1] as Array).append_array(["s19", "se2"])
	(pts["e26"][1] as Array).append("s19")
	(pts["e6"][1] as Array).append("se1")
	(pts["e16"][1] as Array).append("se1")
	(pts["w-44"][1] as Array).append_array(["frW", "nwS"])
	(pts["e-44"][1] as Array).append_array(["frE", "neS", "cWin"])
	# (through each trailer and down each lane to the back lanes)
	for z: float in WROW:
		(pts["w%d" % int(z)][1] as Array).append("bw%d" % int(z))
	for z: float in EROW:
		(pts["e%d" % int(z)][1] as Array).append("be%d" % int(z))
	for z: int in [-34, -14, 6]:
		(pts["w%d" % z][1] as Array).append("bw%d" % z)
	for z: int in [-34, -14]:
		(pts["e%d" % z][1] as Array).append("be%d" % z)
	var more := {
		"n-19": [Vector3(-19, 0, -RZ), ["n0", "frW"]],
		"n0": [Vector3(0, 0, -RZ), ["n19", "fr", "pW", "pE"]],
		"n19": [Vector3(19, 0, -RZ), ["frE"]],
		"s-19": [Vector3(-19, 0, RZ), ["s0", "cw"]],
		"s0": [Vector3(0, 0, RZ), ["s19", "pW", "pE"]],
		"s19": [Vector3(19, 0, RZ), ["ce"]],
		# the common: the Fire Walk lanes and round the bonfire
		"fNw": [Vector3(-27, 0, -12), ["fNe", "w-14", "w-4", "pW"]],
		"fNe": [Vector3(27, 0, -12), ["e-14", "e-4", "pE"]],
		"fSw": [Vector3(-27, 0, 12), ["fSe", "w16", "w6", "pW"]],
		"fSe": [Vector3(27, 0, 12), ["e16", "e6", "pE"]],
		"pW": [Vector3(-14, 0, 0), ["w-4"]],
		"pE": [Vector3(14, 0, 0), ["e-4"]],
		# the frontage and through the clubhouse
		"fr": [Vector3(0, 0, -40), ["frW", "frE", "cH"]],
		"frW": [Vector3(-16, 0, -40), ["nwS"]],
		"frE": [Vector3(16, 0, -40), ["neS"]],
		"cH": [Vector3(0, 0.04, -51), ["cHW", "cHE"]],
		"cHW": [Vector3(-11, 0.04, -53), ["cRW"]],
		"cHE": [Vector3(11, 0.04, -53), ["cRE", "cWin"]],
		"cRW": [Vector3(-11, 0.04, -62), ["cR", "cRWW"]],
		"cRE": [Vector3(11, 0.04, -62), ["cR", "cREE"]],
		"cRWW": [Vector3(-19, 0.04, -62.5), ["crW"]],
		"cREE": [Vector3(19, 0.04, -62.5), ["crE"]],
		"crW": [Vector3(-19, 0, -70), ["ryW", "cRear"]],
		"crE": [Vector3(19, 0, -70), ["ryE", "cRear"]],
		"cR": [Vector3(0, 0.04, -62), ["cRear"]],
		"cRear": [Vector3(0, 0, -70.5), ["ryW", "ryE"]],
		"ryW": [Vector3(-30, 0, -71), ["nwN"]],
		"ryE": [Vector3(30, 0, -71), ["neC", "cWin"]],
		"cWin": [Vector3(31, 0, -52), ["neS"]],
		# the north-west yard and the collapsed trailer up to the roof
		"nwS": [Vector3(-42, 0, -51), ["nwW"]],
		"nwW": [Vector3(-72, 0, -62), ["rw0", "nwN", "bw-52"]],
		"nwN": [Vector3(-50, 0, -71), []],
		"rw0": [Vector3(-54, 0, -60), ["rwM"]],
		"rwM": [Vector3(-38, 3.5, -60), ["rwT"]],
		"rwT": [Vector3(-27, 6.25, -60), ["roofW"]],
		"roofW": [Vector3(-17, R, -60), ["roofC"]],
		"roofC": [Vector3(0, R, -56), ["roofE"]],
		"roofE": [Vector3(17, R, -58), ["b30"]],
		# the gantry
		"b30": [Vector3(30, R, -58), ["b44"]],
		"b44": [Vector3(44, R, -58), ["gC"]],
		"gC": [Vector3(GX, R, -58), ["g-44"]],
		"g-44": [Vector3(GX, R, -44), ["g-24"]],
		"g-24": [Vector3(GX, R, -24), ["g-4"]],
		"g-4": [Vector3(GX, R, -4), ["g16"]],
		"g16": [Vector3(GX, R, 16), ["g38"]],
		"g38": [Vector3(GX, R, 38), ["dN"]],
		# the water tower: the platform, the service ramp, under it
		"dN": [Vector3(GX, R, 45.6), ["dC"]],
		"dC": [Vector3(TANK.x, R, TANK.y), ["dW"]],
		"dW": [Vector3(DECK.position.x + 3.0, R, 54), ["trT"]],
		"trT": [Vector3(49, 6.25, 54), ["trM"]],
		"trM": [Vector3(38, 3.5, 54), ["trB"]],
		"trB": [Vector3(21, 0, 54), ["ce", "sl20"]],
		"ce": [Vector3(20, 0, 46), []],
		"tb": [Vector3(TANK.x, 0, TANK.y), ["seS", "sl64"]],
		# the north-east yard
		"neS": [Vector3(52, 0, -51), ["be-52"]],
		"neC": [Vector3(50, 0, -66), ["neE"]],
		"neE": [Vector3(76, 0, -66), ["be-52"]],
		# the east yard (under the gantry), the firewood, the east spawn
		"se1": [Vector3(50, 0, 12.5), ["se3", "se2"]],
		"se3": [Vector3(70, 0, 12.5), ["se4", "be6"]],
		"se2": [Vector3(50, 0, 38), ["se4", "seS"]],
		"se4": [Vector3(70, 0, 38), ["seS"]],
		"seS": [Vector3(GX, 0, 40), []],
		# the service lane along the seawall
		"sl-34": [Vector3(-34, 0, 63), ["sl-16", "poS"]],
		"sl-16": [Vector3(-16, 0, 63), ["sl0", "cw"]],
		"sl0": [Vector3(0, 0, 63), ["sl20"]],
		"sl20": [Vector3(20, 0, 63), ["sl40"]],
		"sl40": [Vector3(40, 0, 63), ["sl64"]],
		"sl64": [Vector3(64, 0, 63), ["sl79"]],
		"sl79": [Vector3(79, 0, 63), ["seE"]],
		"seE": [Vector3(79.5, 0, 40), ["se4"]],
		"cw": [Vector3(-26, 0, 48), ["poE"]],
		# the pool
		"poE": [Vector3(-31, 0, 48), ["poEm"]],
		"poEm": [Vector3(-42.5, P * 0.5, 50), ["poF"]],
		"poF": [Vector3(-53, P, 50), ["poWm"]],
		"poWm": [Vector3(-63.5, P * 0.5, 50), ["poW", "wd"]],
		"poW": [Vector3(-73, 0, 52), ["poSW", "wd"]],
		"poSW": [Vector3(-73, 0, 62), ["poS"]],
		"poS": [Vector3(-56, 0, 62.8), []],
		"wd": [Vector3(-73, 0, 39), ["wgN"]],
		"wgN": [Vector3(-66, 0, 33.5), ["wgA", "w36"]],
		# the west gravel yard (round the boat)
		"wgA": [Vector3(-71, 0, 24), ["wgB", "bw16"]],
		"wgB": [Vector3(-50, 0, 24), ["w16"]],
	}
	for k in more:
		pts[k] = more[k]
	# The back lanes (west and east), one point level with each trailer
	# and lane.
	var bz := [-52, -44, -34, -24, -14, -4, 6, 16]
	for i in bz.size():
		var z: int = bz[i]
		pts["bw%d" % z] = [Vector3(-77, 0, z), ["bw%d" % bz[i + 1]] if i + 1 < bz.size() else []]
		if z <= 6:
			pts["be%d" % z] = [Vector3(77, 0, z), ["be%d" % bz[i + 1]] if i + 1 < bz.size() - 1 else []]
	for id in pts:
		_nav(id, pts[id][0], pts[id][1], g)
