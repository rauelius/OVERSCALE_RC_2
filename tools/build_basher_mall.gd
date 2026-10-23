extends "res://tools/basher_kit.gd"
## Basher Park level 3: Meriden Square Mall (Rauel's design doc, level 3;
## concept B3). The mall at closing time under its glass roof pyramids,
## built as one two-level ring round a long atrium:
##   - the cinema balcony (the start, raised, north-west) with its marquee
##     and the collapsed popcorn stand (the opening descent),
##   - the upper ring: north ring, the food court and play area (east),
##     the south ring (its balcony gap) and the west ring (up to the
##     cinema again),
##   - two stationary escalators off the north ring down into the atrium,
##   - the lower concourse: the long central planter (the signature rail),
##     the glass elevator with its ledge, mirrored columns,
##   - center court: the dry fountain (rim lip, bowl, entry notch) and a
##     quarter pipe,
##   - the north anchor store (racks, shelves, fitting rooms, the stockroom
##     pallet launch, an internal escalator back upstairs), the south
##     anchor store (furniture ramps, toy rails, garden planters),
##   - the service dock with the security office; the food court's rear
##     service corridor ramps down to it,
##   - the parking garage (two decks and a ramp): a loading corridor from
##     the dock and a covered walkway from the south ring.
## Main loop: cinema balcony -> upper ring -> escalators -> lower concourse
## -> south anchor -> service dock -> garage -> covered walkway -> upper
## ring. Floors at 0 and 14 (the mall columns' bands match), roof at 42.
## Scale: the doc's 100 x 85 m about 2.2 times (222 x 164 m of mall, the
## garage behind it). Built at full size (not scaled afterwards).
## Oct 11 (Rauel's concept art, tools/basher_kit.gd): golden hour through a
## glass barrel vault, polished granite floors with yellow and navy bands,
## palms and tropical planters, pink-neon balconies, triangle-wrapped
## columns, gold rails, a lit fountain; the floors meet flush; fewer, bigger
## lights (85 omni lights before: 20 now, the glow is in the materials).
## Fixes: the service ramp and corridor block sat in the east wall's inner
## face (a grainy z-fighting wedge between the shop fronts), and the
## marquee's gold trim was a slab coplanar with its top (the orange slab
## with the red flicker the car drove on).
## Run: godot --headless --path . --script res://tools/build_basher_mall.gd

const UP := 14.0          # the upper floor's top
const ROOF := 42.0        # the roof's underside
const BX0 := -110.0       # the mall's inside
const BX1 := 112.0
const BZ0 := -84.0
const BZ1 := 80.0
const VX0 := -94.0        # the atrium (open through both floors)
const VX1 := 74.0
const VZ := 28.0
const NF := -46.0         # the north shop fronts (both floors)
const SF := 44.0          # the south shop fronts
const BAL := 20.0         # the cinema balcony and lobby floor
const FC := Vector3(33, 0, -16)   # the fountain
const FR := 14.0
const ET := -8.0          # the down escalator: top (x, at 14) ...
const EF := 16.0          # ... and foot (x, at 0); the up one the other way
const EZ := -31.5         # the down escalator's lane (in an opening in the north ring)
const GX0 := -70.0        # the parking garage
const GX1 := 100.0
const GZ0 := 96.0
const GZ1 := 168.0
const GROOF := 28.0

var m_tile: ShaderMaterial
var m_marble: ShaderMaterial
var m_leaf: ShaderMaterial
var m_window: ShaderMaterial
var m_cream: StandardMaterial3D
var m_ceiling: StandardMaterial3D
var m_glass: StandardMaterial3D
var m_chrome: StandardMaterial3D
var m_mirror: StandardMaterial3D
var m_stone: StandardMaterial3D
var m_concrete: StandardMaterial3D
var m_cplain: StandardMaterial3D
var m_steel: StandardMaterial3D
var m_rubber: StandardMaterial3D
var m_gold: StandardMaterial3D
var m_dark: StandardMaterial3D
var m_panel: StandardMaterial3D
var m_soil: StandardMaterial3D
var m_wood: StandardMaterial3D
var m_wrap: StandardMaterial3D
var m_neon: StandardMaterial3D
var m_led: StandardMaterial3D
var _sign_i := 0
const SIGNS := ["BOUTIQUE", "SHOES", "JEWELRY", "HOME", "SPORTS", "GIFTS", "TOYS", "BOOKS", "MUSIC", "ARCADE", "CANDY", "OPTICAL", "HATS", "CARDS", "PETS", "PHONES", "VIDEO", "PERFUME"]


func _configure() -> void:
	EDGE_RAILS = true
	OUT = "res://scenes/basher/mall.tscn"
	TRACK_ID = "basher_mall"
	TRACK_NAME = "Meriden Square Mall"
	ARENA = true
	USE_TERRAIN = false
	# The last sun of the day from the west-south-west, low through the
	# glass: long beams down the atrium onto center court.
	SUN = {"color": Color(1.0, 0.85, 0.68), "energy": 1.0, "rot": Vector3(-38, 262, 0)}
	LOOK = {"sky": "table_mountain_2_puresky", "sky_energy": 1.2, "warmth": 0.7, "sun_el": 38.0, "min_sun": 30.0,
		"sun_energy": 2.2, "haze": 0.0002, "saturation": 1.15, "ambient": 0.9}


func _materials() -> void:
	# The concept's polished granite: big grey tiles, a few darker ones.
	m_tile = ShaderMaterial.new()
	m_tile.shader = load("res://shaders/mall_floor.gdshader")
	m_tile.set_shader_parameter("tile", 4.0)
	m_tile.set_shader_parameter("base", Color(0.74, 0.72, 0.72))
	m_tile.set_shader_parameter("c1", Color(0.5, 0.5, 0.54))
	m_tile.set_shader_parameter("c2", Color(0.62, 0.6, 0.62))
	m_tile.set_shader_parameter("c3", Color(0.82, 0.78, 0.74))
	m_tile.set_shader_parameter("c4", Color(0.42, 0.44, 0.5))
	m_tile.set_shader_parameter("grout", Color(0.55, 0.52, 0.5))
	m_tile.set_shader_parameter("coloured", 0.35)
	m_wrap = _bp_mat("bp_column_wrap", Color(1.05, 1.0, 1.05), 0.0, 0.35, 0.1)
	m_wrap.uv1_scale = Vector3(2.0, 4.0, 1.0)
	m_neon = _mat(Color(1.0, 0.25, 0.6), 0.3, 0.0, 4.0)
	m_led = _mat(Color(1.0, 0.82, 0.55), 0.3, 0.0, 3.0)
	m_marble = ShaderMaterial.new()
	m_marble.shader = load("res://shaders/mall_column.gdshader")
	m_leaf = ShaderMaterial.new()
	m_leaf.shader = load("res://shaders/topiary.gdshader")
	m_window = ShaderMaterial.new()
	m_window.shader = load("res://shaders/shop_window.gdshader")
	m_cream = _mat(Color(0.93, 0.88, 0.8), 0.7)
	m_ceiling = _mat(Color(0.92, 0.9, 0.86), 0.85)
	m_glass = _mat(Color(0.7, 0.88, 0.95, 0.26), 0.05, 0.2)
	m_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	m_chrome = _mat(Color(0.95, 0.82, 0.55), 0.18, 0.95)   # (the concept's brass rails)
	m_mirror = _mat(Color(0.9, 0.92, 0.95), 0.04, 1.0)
	m_stone = _tex_mat(Color(0.95, 0.9, 0.82), "stone", 0.18, 0.6)
	m_concrete = _tex_mat(Color(0.66, 0.66, 0.64), "asphalt", 0.08, 0.92)
	m_cplain = _mat(Color(0.74, 0.74, 0.72), 0.9)
	m_steel = _mat(Color(0.72, 0.74, 0.77), 0.35, 0.8)
	m_rubber = _mat(Color(0.08, 0.08, 0.09), 0.5)
	m_gold = _mat(Color(0.92, 0.74, 0.36), 0.3, 0.8)
	m_dark = _mat(Color(0.18, 0.18, 0.2), 0.7)
	m_panel = _mat(Color(1.0, 0.97, 0.9), 0.5, 0.0, 2.2)
	m_soil = _mat(Color(0.25, 0.17, 0.1), 1.0)
	m_wood = _tex_mat(Color(0.75, 0.55, 0.35), "planks", 0.25, 0.8)


func _features() -> void:
	_materials()
	var g := _group("Mall")
	BP_BATCH_ROOT = g
	_shell(g)
	_atrium(g)
	_cinema(g)
	_north_ring(g)
	_escalators(g)
	_concourse(g)
	_fountain(g)
	_center_court(g)
	_food_court(g)
	_north_store(g)
	_south_store(g)
	_dock(g)
	_service_corridor(g)
	_south_ring(g)
	_west_ring(g)
	_garage(g)
	_outside(g)
	_collectibles(g)
	_directories(g)
	_gaps(g)
	_flush_windows(g)
	_flush_parts(g)
	_bp_flush()
	_bp_sky("bp_sky_sunset", 0.25, 1.3)
	_bp_env({"glow": 0.7, "glow_bloom": 0.05, "glow_threshold": 1.0, "ambient_color": Color(1.0, 0.86, 0.76), "sky_contribution": 0.55,
		"contrast": 1.1, "exposure": 0.95})
	var start := Marker3D.new()
	start.name = "Start"
	start.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-104, BAL + 0.6, -41))
	_own(start, _root)
	_manager("StuntManager", "res://scripts/stunt/stunt_manager.gd", {
		"level_id": "mall", "bounds_polygon": PackedVector2Array([Vector2(-135, -115), Vector2(145, -115), Vector2(145, 185), Vector2(-135, 185)]), "level_name": "Meriden Square Mall", "target_score": 20000,
		"music_track": "mall", "start_path": NodePath("../Start"), "kill_height": -20.0,
		"has_signature": true, "signature_name": "CENTRAL PLANTER RIM"})


# ================================================================ helpers
## (Oct 11) A light budget for split screen (about 30 a park, 9 of them the
## pickups' glows; the mall had 85): the ceiling grids keep one light in
## seven, a few small ones go, the rest stay; the kept ones reach further.
## The glow is carried by the emissive panels, neon and lamps.
var _light_n := {}
func _light(node_name: String, pos: Vector3, color: Color, energy: float, rng_m: float, parent: Node) -> OmniLight3D:
	var k := int(_light_n.get(node_name, 0))
	_light_n[node_name] = k + 1
	var keep := true
	match node_name:
		"CeilLight":
			keep = k % 7 == 3
		"LobbyLight", "CorridorLight":
			keep = k == 1
		"GarageLight":
			keep = k == 2 or k == 9
		"RingLightN2", "ElevatorCab", "PendantLight", "LoadingLight", "DockLight2", "CartBeacon", "WalkLight", "RingLightW":
			keep = false
	if not keep:
		return null
	return super(node_name, pos, color, energy * 1.2, rng_m * 1.6, parent)



## A slab x0..x1, z0..z1 with its top at `top` (tiled), and a ceiling panel
## under it (the floor's tiles don't show from below).
func _deck(node_name: String, x0: float, z0: float, x1: float, z1: float, top: float, parent: Node, mat: Material = null, surface := "tile", ceiling := true) -> void:
	_solid_box(node_name, Vector3(x1 - x0, 1.0, z1 - z0), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, top - 0.5, (z0 + z1) * 0.5)), mat if mat else m_tile, parent, surface)
	if ceiling:
		_part(_box(Vector3(x1 - x0, 0.08, z1 - z0)), m_ceiling, Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, top - 1.05, (z0 + z1) * 0.5)))


## A wall along x (at z) or along z (at x), y0..y1, with openings: each gap
## Vector3(from, to, open height), from/to in world x (or z) along the wall.
func _wall(node_name: String, along_x: bool, at: float, from: float, to: float, y0: float, y1: float, gaps: Array, mat: Material, parent: Node, thick := 1.0, surface := "") -> void:
	var cuts: Array = []
	for gp: Vector3 in gaps:
		cuts.append(gp)
	cuts.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.x < b.x)
	var t := from
	var k := 0
	var pieces: Array = []   # [t0, t1, y0, y1]
	for gp: Vector3 in cuts:
		if gp.x > t:
			pieces.append([t, gp.x, y0, y1])
		if y0 + gp.z < y1 - 0.05:
			pieces.append([gp.x, gp.y, y0 + gp.z, y1])
		t = gp.y
	if t < to:
		pieces.append([t, to, y0, y1])
	for p: Array in pieces:
		var a: float = p[0]
		var b: float = p[1]
		var ya: float = p[2]
		var yb: float = p[3]
		if b - a < 0.05:
			continue
		var c := (a + b) * 0.5
		var size := Vector3(b - a, yb - ya, thick) if along_x else Vector3(thick, yb - ya, b - a)
		var pos := Vector3(c, (ya + yb) * 0.5, at) if along_x else Vector3(at, (ya + yb) * 0.5, c)
		_solid_box("%s%d" % [node_name, k], size, Transform3D(Basis.IDENTITY, pos), mat, parent, surface)
		k += 1


## Lit shop fronts along a wall face from a to b (floor level), facing
## `facing`, one every `step` metres, skipping the gaps (as in _wall).
func _shopfronts(a: Vector3, b: Vector3, facing: Vector3, gaps: Array, parent: Node, step := 15.0, width := 10.0, height := 6.0) -> void:
	var d := b - a
	var ln := d.length()
	var dir := d / ln
	var n := int(ln / step)
	if n < 1:
		return
	var pad := (ln - n * step) * 0.5
	for i in n:
		var t := pad + (i + 0.5) * step
		var p := a + dir * t
		var u := p.x if absf(dir.x) > 0.5 else p.z
		var blocked := false
		for gp: Vector3 in gaps:
			if u + width * 0.5 + 1.0 > gp.x and u - width * 0.5 - 1.0 < gp.y:
				blocked = true
		if blocked:
			continue
		_shopfront(p, facing, width, height, SIGNS[_sign_i % SIGNS.size()], parent)
		_sign_i += 1


func _shopfront(p: Vector3, facing: Vector3, width: float, height: float, text: String, parent: Node) -> void:
	var xf := Transform3D(Basis.looking_at(-facing, Vector3.UP), p + Vector3.UP * (height * 0.5 + 0.3) + facing * 0.06)
	_windows_add(xf, Vector2(width, height))
	var ci := absi(hash(text + str(p.round()))) % FUN.size()
	var col: Color = (FUN[ci] as Color).lerp(Color(0.95, 0.92, 0.85), 0.2)
	_part(_box(Vector3(width + 0.6, 1.3, 0.35)), _mat(col, 0.6), Transform3D(Basis.looking_at(-facing, Vector3.UP), p + Vector3.UP * (height + 1.1) + facing * 0.18))
	_label(text, p + Vector3.UP * (height + 1.1) + facing * 0.4, facing, 64, Color(1.0, 0.97, 0.88), parent)
	_part(_box(Vector3(width + 0.8, 0.1, 0.08)), m_neon, Transform3D(Basis.looking_at(-facing, Vector3.UP), p + Vector3.UP * (height + 1.9) + facing * 0.2))


## The tall upper walls over the shops: a gold band, a teal band, a row
## of lit clerestory windows near the roof and the odd hanging banner.
func _upper_dress(a: Vector3, b: Vector3, facing: Vector3) -> void:
	var d := b - a
	var ln := d.length()
	var dir := d / ln
	var bas := Basis.looking_at(-facing, Vector3.UP)
	var mid := (a + b) * 0.5
	for band: Array in [[UP + 9.0, m_gold, 0.35], [UP + 16.5, _mat(Color(0.2, 0.55, 0.58), 0.5), 0.7], [ROOF - 0.6, _mat(Color(0.96, 0.93, 0.86), 0.5), 1.2]]:
		_part(_box(Vector3(ln, float(band[2]), 0.25)), band[1], Transform3D(bas, Vector3(mid.x, float(band[0]), mid.z) + facing * 0.12))
	var n := int(ln / 8.0)
	var clere := _mat(Color(1.0, 0.95, 0.84), 0.4, 0.0, 0.9)
	for i in n:
		var p := a + dir * ((i + 0.5) * ln / n)
		_part(_box(Vector3(4.2, 6.0, 0.1)), clere, Transform3D(bas, Vector3(p.x, UP + 21.5, p.z) + facing * 0.08))
		_part(_box(Vector3(4.6, 0.3, 0.3)), m_gold, Transform3D(bas, Vector3(p.x, UP + 24.6, p.z) + facing * 0.14))
		_part(_box(Vector3(0.15, 6.0, 0.12)), m_gold, Transform3D(bas, Vector3(p.x, UP + 21.5, p.z) + facing * 0.12))
		_part(_box(Vector3(4.2, 0.15, 0.12)), m_gold, Transform3D(bas, Vector3(p.x, UP + 22.5, p.z) + facing * 0.12))
		if i % 3 == 1:
			var col: Color = FUN[(i + int(absf(p.x + p.z))) % FUN.size()]
			_part(_box(Vector3(2.6, 6.5, 0.08)), _mat(col, 0.7), Transform3D(bas, Vector3(p.x, UP + 12.6, p.z) + facing * 0.5))
			_rod(Vector3(p.x, UP + 15.9, p.z) + facing * 0.5 - dir * 1.5, Vector3(p.x, UP + 15.9, p.z) + facing * 0.5 + dir * 1.5, 0.06, m_gold)


var _windows := {}
func _windows_add(xf: Transform3D, size: Vector2) -> void:
	if not _windows.has(size):
		_windows[size] = []
	(_windows[size] as Array).append(xf)


func _flush_windows(g: Node) -> void:
	var i := 0
	for size: Vector2 in _windows:
		var q := QuadMesh.new()
		q.size = size
		_scatter("ShopWindows%d" % i, q, m_window, _windows[size], [], g, false)
		i += 1
	_windows.clear()


## Small parts collected by look and drawn as one MultiMesh each.
var _parts := {}
var _unit_box := BoxMesh.new()

func _part(mesh: Mesh, mat: Material, xf: Transform3D) -> void:
	if mesh is BoxMesh:
		var sz := (mesh as BoxMesh).size
		xf = Transform3D(Basis(xf.basis.x * sz.x, xf.basis.y * sz.y, xf.basis.z * sz.z), xf.origin)
		mesh = _unit_box
	var key := "%s|%s|%s|%d" % [mesh.get_class(), mesh.get_aabb().size.snappedf(0.001), _mesh_key(mesh), mat.get_instance_id()]
	if not _parts.has(key):
		_parts[key] = [mesh, mat, []]
	(_parts[key][2] as Array).append(xf)


func _flush_parts(g: Node) -> void:
	var i := 0
	for key: String in _parts:
		var e: Array = _parts[key]
		_scatter("Parts%d" % i, e[0], e[1], e[2], [], g)
		i += 1
	_parts.clear()


## A round bar from a to b (looks only, batched).
func _rod(a: Vector3, b: Vector3, r: float, mat: Material) -> void:
	var d := b - a
	if d.length() < 0.01:
		return
	var q := Quaternion(Vector3.UP, d.normalized())
	_part(_cyl(1.0, 1.0, -1.0, 8), mat, Transform3D(Basis(q) * Basis.from_scale(Vector3(r, d.length(), r)), (a + b) * 0.5))


## A glass balustrade a -> b (floor level, may slope), 1.1 tall, chrome cap.
func _balustrade(node_name: String, a: Vector3, b: Vector3, parent: Node, h := 1.1) -> void:
	var d := b - a
	var flat := Vector3(d.x, 0, d.z)
	if flat.length() < 0.2:
		return
	var f := flat.normalized()
	var s := Vector3(-f.z, 0, f.x) * 0.12
	var mid := (a + b) * 0.5
	var up := Vector3.UP * h
	var pts := PackedVector3Array([a - s - mid, a + s - mid, b - s - mid, b + s - mid, a - s + up - mid, a + s + up - mid, b - s + up - mid, b + s + up - mid])
	var body := _hull_body(node_name, pts, Transform3D(Basis.IDENTITY, mid), m_glass, parent, "glass")
	(body.get_node("Mesh") as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rod(a + up + Vector3.UP * 0.05, b + up + Vector3.UP * 0.05, 0.1, m_chrome)
	var posts := int(flat.length() / 3.0)
	for i in posts + 1:
		var p := a.lerp(b, float(i) / maxf(posts, 1))
		_rod(p, p + up, 0.05, m_chrome)


## A kicker dressed as a mall kiosk: its sloped roof is a striped awning.
func _kiosk(node_name: String, foot: Vector3, yaw: float, length: float, width: float, height: float, color: Color, parent: Node, text := "") -> void:
	_kicker(node_name, foot, yaw, length, width, height, _mat(color.lerp(Color.WHITE, 0.15), 0.6), parent, 0.0, "wood")
	var b := Basis(Vector3.UP, yaw)
	var ang := atan2(height, length)
	var white := _mat(Color(0.97, 0.95, 0.9), 0.6)
	var n := int(width / 0.9)
	for k in n:
		if k % 2 == 1:
			continue
		var x := -width * 0.5 + (k + 0.5) * width / n
		var c := foot + b * Vector3(x, height * 0.5 + 0.03, -length * 0.5)
		_part(_box(Vector3(width / n, 0.04, sqrt(length * length + height * height))), white, Transform3D(b * Basis(Vector3.RIGHT, ang), c))
	# Counter windows on the sides and a sign on the lip.
	for s: float in [-1.0, 1.0]:
		var c2 := foot + b * Vector3(s * (width * 0.5 + 0.03), height * 0.35, -length * 0.72)
		_part(_box(Vector3(0.04, height * 0.4, length * 0.4)), _mat(Color(1.0, 0.85, 0.55), 0.4, 0.0, 1.4), Transform3D(b, c2))
	if text != "":
		_label(text, foot + b * Vector3(0, height * 0.6, -length - 0.08), b * Vector3(0, 0, -1), 48, Color(1, 0.95, 0.8), parent)


## A planter box with clipped topiary on it.
var _cones: Array = []
var _balls: Array = []
func _planter(node_name: String, center: Vector3, size: Vector3, parent: Node, yaw := 0.0, plants := true) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), center + Vector3.UP * size.y * 0.5)
	_solid_box(node_name, size, xf, m_stone, parent, "concrete")
	_part(_box(Vector3(size.x - 0.4, 0.06, size.z - 0.4)), m_soil, Transform3D(xf.basis, center + Vector3.UP * (size.y + 0.02)))
	if not plants:
		return
	var long_x := size.x >= size.z
	var ln := maxf(size.x, size.z)
	var n := maxi(1, int(ln / 3.2))
	for k in n:
		var off := (k - (n - 1) * 0.5) * (ln / n)
		var at := center + xf.basis * (Vector3(off, 0, 0) if long_x else Vector3(0, 0, off)) + Vector3.UP * size.y
		if (k + int(center.x)) % 2 == 0:
			var h := 2.4 + float(k % 3) * 0.5
			_cones.append(Transform3D(Basis.from_scale(Vector3(0.9, h, 0.9)), at + Vector3.UP * h * 0.5))
		else:
			_balls.append(Transform3D(Basis.from_scale(Vector3.ONE * 1.0), at + Vector3.UP * 1.4))
			_part(_cyl(0.1, 0.8, -1.0, 6), m_wood, Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.4))


## (Oct 11, the concept's tropical planters) The planters' plants: the
## mall props sheet's foliage as crossed cut-outs where the clipped topiary
## stood (cones and balls give the spots and sizes).
func _flush_topiary(g: Node) -> void:
	var tex := ["bp_foliage_a", "bp_foliage_b", "bp_foliage_c"]
	var k := 0
	for xf: Transform3D in _cones:
		var h := xf.basis.get_scale().y
		_bp_cross(tex[k % 3], xf.origin - Vector3.UP * (h * 0.5 + 0.25), clampf(h * 0.95, 2.2, 3.4), g, float(k) * 0.7)
		k += 1
	for xf: Transform3D in _balls:
		_bp_cross(tex[(k + 1) % 3], xf.origin - Vector3.UP * 1.65, 2.6, g, float(k) * 0.9)
		k += 1
	_cones.clear()
	_balls.clear()


## A long shelf unit against a wall (from a to b, its front facing
## `facing`), stocked with goods in rows.
var _goods: Array = []
var _goods_col: Array = []
func _wall_shelf(node_name: String, a: Vector3, b: Vector3, facing: Vector3, h: float, parent: Node, deep := 1.4, palette: Array = []) -> void:
	var d := b - a
	var ln := d.length()
	var dir := d / ln
	var bas := Basis.looking_at(-facing, Vector3.UP)
	var mid := (a + b) * 0.5 + facing * deep * 0.5
	_solid_box(node_name, Vector3(ln, h, deep), Transform3D(bas, mid + Vector3.UP * h * 0.5), _mat(Color(0.94, 0.92, 0.88), 0.6), parent, "wood")
	var cols: Array = palette if not palette.is_empty() else FUN
	var rows := int(h / 1.3)
	for r in rows:
		_part(_box(Vector3(ln, 0.08, 0.3)), _mat(Color(0.8, 0.78, 0.74), 0.5), Transform3D(bas, mid + facing * (deep * 0.5 + 0.1) + Vector3.UP * (0.25 + r * 1.3)))
		var t := 0.5
		while t < ln - 0.5:
			var sz := Vector3(rng.randf_range(0.5, 1.0), rng.randf_range(0.5, 0.95), 0.35)
			var p := a + dir * t + facing * (deep + 0.05) + Vector3.UP * (0.3 + r * 1.3 + sz.y * 0.5)
			_goods.append(Transform3D(bas * Basis.from_scale(sz), p))
			_goods_col.append(cols[rng.randi() % cols.size()])
			t += sz.x + 0.15


func _flush_goods(g: Node) -> void:
	if _goods.is_empty():
		return
	_scatter("WallGoods", _box(Vector3.ONE), _vertex_color_mat(0.6), _goods, _goods_col, g)
	_goods.clear()
	_goods_col.clear()


## A department sign hanging from the ceiling.
func _hanging_sign(text: String, p: Vector3, facing: Vector3, col: Color, parent: Node) -> void:
	var bas := Basis.looking_at(-facing, Vector3.UP)
	_part(_box(Vector3(7.0, 1.8, 0.2)), _mat(col, 0.6), Transform3D(bas, p))
	_rod(p + bas.x * 3.0 + Vector3.UP * 0.9, p + bas.x * 3.0 + Vector3.UP * (UP - 1.0 - p.y), 0.04, m_steel)
	_rod(p - bas.x * 3.0 + Vector3.UP * 0.9, p - bas.x * 3.0 + Vector3.UP * (UP - 1.0 - p.y), 0.04, m_steel)
	_label(text, p + facing * 0.12, facing, 70, Color(1, 1, 1), parent)
	_label(text, p - facing * 0.12, -facing, 70, Color(1, 1, 1), parent)


## A bench (a low solid seat).
func _bench(pos: Vector3, yaw: float, parent: Node) -> void:
	_solid_box("Bench", Vector3(4.0, 0.9, 1.4), Transform3D(Basis(Vector3.UP, yaw), pos + Vector3.UP * 0.45), m_wood, parent, "wood")
	var b := Basis(Vector3.UP, yaw)
	for s: float in [-1.0, 1.0]:
		_part(_box(Vector3(0.2, 0.9, 1.5)), m_steel, Transform3D(b, pos + b * Vector3(s * 1.8, 0.45, 0)))


## A light panel in a ceiling (glowing) and, every so often, a real light.
func _ceiling_lights(x0: float, z0: float, x1: float, z1: float, y: float, parent: Node, step := 14.0, light_every := 2, energy := 1.4, rng_m := 26.0, avoid := Rect2()) -> void:
	var k := 0
	var x := x0 + step * 0.5
	while x < x1:
		var z := z0 + step * 0.5
		while z < z1:
			if avoid.has_area() and avoid.grow(2.0).has_point(Vector2(x, z)):
				z += step
				continue
			_part(_box(Vector3(3.2, 0.06, 1.4)), m_panel, Transform3D(Basis.IDENTITY, Vector3(x, y, z)))
			if k % light_every == 0:
				_light("CeilLight", Vector3(x, y - 1.5, z), Color(1.0, 0.92, 0.8), energy, rng_m, parent)
			k += 1
			z += step
		x += step


## The yaw that faces flat direction f (the kit's convention: -z forward).
func _yaw_to(f: Vector3) -> float:
	return atan2(-f.x, -f.z)


## A marble column with a gold capital (upper level) or a mirrored one.
func _column(pos: Vector3, y0: float, y1: float, r: float, parent: Node, mirrored := false) -> void:
	_solid_cyl("Column", r, y1 - y0, Vector3(pos.x, (y0 + y1) * 0.5, pos.z), m_mirror if mirrored else m_wrap, parent)
	_part(_cyl(r * 1.3, 0.6, r * 1.55, 16), m_gold, Transform3D(Basis.IDENTITY, Vector3(pos.x, y1 - 0.3, pos.z)))
	_part(_cyl(r * 1.25, 0.6, -1.0, 16), _mat(Color(0.82, 0.78, 0.72), 0.3), Transform3D(Basis.IDENTITY, Vector3(pos.x, y0 + 0.3, pos.z)))


# ================================================================ the shell
func _shell(g0: Node) -> void:
	var g := _group("Shell", g0)
	# The ground floor: one flush plane - the tiled mall, the dock, the
	# service corridor's foot, the loading corridor and the garage's lower
	# deck (Oct 11: those four sat 2 cm proud of the tiles, a lip at each).
	_bp_ground([
		["FloorGround", Rect2(BX0, BZ0, BX1 - BX0 + 14.0, BZ1 - BZ0), m_tile, "tile"],
		["DockFloor", Rect2(60, SF, 66, BZ1 - SF), m_concrete, "concrete"],
		["CorridorFoot", Rect2(112, 36, 14, 8), m_concrete, "concrete"],
		["LoadingCorridorFloor", Rect2(80, BZ1, 16, GZ0 - BZ1 + 1.0), m_concrete, "concrete"],
		["GarageFloor", Rect2(GX0, GZ0 - 1.0, GX1 - GX0, GZ1 - GZ0 + 1.0), m_concrete, "concrete"],
	], g)
	# The upper floor round the atrium (holes: the north store's escalator
	# well, the south ring's balcony gap).
	_deck("DeckN1", BX0, BZ0, ET, -VZ, UP, g)
	_deck("DeckN2", EF, BZ0, BX1, -VZ, UP, g)
	_deck("DeckN3", ET, BZ0, EF, -71, UP, g)
	_deck("DeckN3b", ET, -71, -5, -61, UP, g)
	_deck("DeckN4", ET, -61, EF, -35, UP, g)
	_deck("DeckLanding", EF, -VZ, EF + 6.0, -21, UP, g)
	_deck("DeckS1", BX0, VZ, 0, BZ1, UP, g)
	_deck("DeckS2", 12, VZ, BX1, BZ1, UP, g)
	_deck("DeckS3", 0, 38, 12, BZ1, UP, g)
	_deck("DeckW", BX0, -VZ, VX0, VZ, UP, g)
	_deck("DeckE", VX1, -VZ, BX1, VZ, UP, g)
	# The roof: solid all over (glass over the atrium and the food court).
	var roof := StaticBody3D.new()
	roof.name = "Roof"
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(BX1 - BX0 + 20.0, 1.0, BZ1 - BZ0 + 6.0)
	cs.shape = bs
	roof.add_child(cs)
	roof.position = Vector3((BX0 + BX1) * 0.5 + 6.0, ROOF + 0.5, (BZ0 + BZ1) * 0.5)
	_own(roof, g)
	var opaque := _mat(Color(0.86, 0.84, 0.8), 0.8)
	# Opaque round the two glass openings: the atrium and the food court's
	# skylight (x 80..106, z -62..18).
	for r: Rect2 in [Rect2(-112, -86, 240, 24), Rect2(-112, -62, 192, 34), Rect2(106, -62, 22, 34),
			Rect2(-112, -28, 18, 46), Rect2(74, -28, 6, 46), Rect2(106, -28, 22, 46), Rect2(-112, 18, 18, 10), Rect2(74, 18, 54, 10), Rect2(-112, 28, 240, 54)]:
		_part(_box(Vector3(r.size.x, 1.0, r.size.y)), opaque, Transform3D(Basis.IDENTITY, Vector3(r.get_center().x, ROOF + 0.5, r.get_center().y)))
	# (the glass: the barrel vaults over the openings, _glass_roof)
	# Outer walls, floor to roof (2 thick), with the openings: the service
	# corridor door (east, upper), the dock's east end (ground), the loading
	# corridor and the covered walkway (south).
	var outer := _mat(Color(0.94, 0.9, 0.83), 0.75)
	_wall("WallN", true, BZ0 - 1.0, BX0 - 2.0, BX1 + 2.0, 0.0, ROOF + 1.0, [], outer, g, 2.0)
	_wall("WallW", false, BX0 - 1.0, BZ0, BZ1, 0.0, ROOF + 1.0, [], outer, g, 2.0)
	_wall("WallS", true, BZ1 + 1.0, BX0 - 2.0, 128.0, 0.0, ROOF + 1.0, [Vector3(80, 96, 10.0), Vector3(-40, -24, 99.0)], outer, g, 2.0)
	# (The walkway's gap is filled below and above its bridge: _south_ring.)
	_wall("WallE", false, BX1 + 1.0, BZ0, 44.0, 0.0, ROOF + 1.0, [Vector3(-36, -24, 99.0)], outer, g, 2.0)
	_solid_box("WallEDoorSill", Vector3(2.0, UP, 12.0), Transform3D(Basis.IDENTITY, Vector3(BX1 + 1.0, UP * 0.5, -30)), outer, g)
	_solid_box("WallEDoorHead", Vector3(2.0, ROOF + 1.0 - 22.0, 12.0), Transform3D(Basis.IDENTITY, Vector3(BX1 + 1.0, (22.0 + ROOF + 1.0) * 0.5, -30)), outer, g)
	_solid_box("WallEDock", Vector3(2.0, ROOF + 1.0 - 13.0, BZ1 - 44.0), Transform3D(Basis.IDENTITY, Vector3(BX1 + 1.0, (13.0 + ROOF + 1.0) * 0.5, (44.0 + BZ1) * 0.5)), outer, g)
	# Lights under the upper floor (the lower hall and the stores).
	_ceiling_lights(BX0, NF, BX1, -VZ, UP - 1.12, g, 15.0, 2, 1.3, 26.0)
	_ceiling_lights(BX0, VZ, BX1, SF, UP - 1.12, g, 15.0, 2, 1.3, 26.0)
	_ceiling_lights(VX1, -VZ, BX1, VZ, UP - 1.12, g, 14.0, 2, 1.3, 26.0)
	_ceiling_lights(BX0, -VZ, VX0, VZ, UP - 1.12, g, 14.0, 3, 1.3, 26.0)
	_ceiling_lights(-60, BZ0, 40, NF, UP - 1.12, g, 15.0, 3, 1.3, 26.0, Rect2(-5, -71, 21, 10))
	_ceiling_lights(-40, SF, BX1, BZ1, UP - 1.12, g, 15.0, 3, 1.3, 26.0)
	_audio_zone("MallEcho", Vector3(0, ROOF * 0.5, 0), Vector3(BX1 - BX0, ROOF, BZ1 - BZ0), ["echo"], g)


# ================================================================ the atrium
func _atrium(g0: Node) -> void:
	var g := _group("Atrium", g0)
	# Mirrored columns under the balcony edges, marble ones above.
	var x := -86.0
	while x < 70.0:
		for s: float in [-1.0, 1.0]:
			var p := Vector3(x, 0, s * (VZ + 1.6))
			if s < 0.0 and ((x > ET - 1.5 and x < 56.0) or absf(x + 29.0) < 1.0):
				continue   # (the down escalator, the fountain, the atrium line; the store's middle doorway)
			if s > 0.0 and x > -2.0 and x < 14.0:
				p = Vector3(x, 0, VZ + 11.6)   # (behind the balcony gap)
			_column(p, 0.0, UP - 1.0, 1.3, g, true)
		x += 19.0
	_column(Vector3(EF + 5.0, 0, -22), 0.0, UP - 1.0, 0.8, g, true)
	# Upper columns: at the atrium's corners and along its sides, set back
	# from the balustrade.
	for p: Vector3 in [Vector3(-92, 0, 31), Vector3(72, 0, -31), Vector3(72, 0, 31),
			Vector3(-50, 0, 31), Vector3(32, 0, 31), Vector3(32, 0, -43)]:
		_column(p, UP, ROOF, 1.2, g)
	# Balustrades round the void (the rails: _north_ring / _south_ring /
	# _west_ring add theirs over them).
	_balustrade("BalN", Vector3(ET - 2.0, UP, -VZ - 0.3), Vector3(-40, UP, -VZ - 0.3), g)
	_balustrade("BalNE", Vector3(EF + 6.0, UP, -VZ - 0.3), Vector3(VX1, UP, -VZ - 0.3), g)
	# Round the down escalator's opening and the up escalator's landing.
	_balustrade("BalHoleN", Vector3(ET, UP, -35.3), Vector3(EF, UP, -35.3), g)
	_balustrade("BalHoleE", Vector3(EF + 0.3, UP, -35.3), Vector3(EF + 0.3, UP, -VZ), g)
	_balustrade("BalLandE", Vector3(EF + 6.3, UP, -VZ), Vector3(EF + 6.3, UP, -21.0), g)
	_balustrade("BalLandS", Vector3(EF, UP, -20.7), Vector3(EF + 6.3, UP, -20.7), g)
	_balustrade("BalS1", Vector3(VX0, UP, VZ + 0.3), Vector3(0, UP, VZ + 0.3), g)
	_balustrade("BalS2", Vector3(12, UP, VZ + 0.3), Vector3(VX1, UP, VZ + 0.3), g)
	_balustrade("BalE", Vector3(VX1 + 0.3, UP, -VZ), Vector3(VX1 + 0.3, UP, VZ), g)
	_balustrade("BalW", Vector3(VX0 - 0.3, UP, VZ), Vector3(VX0 - 0.3, UP, -8), g)
	_balustrade("BalWRamp", Vector3(VX0 - 0.3, UP, -8), Vector3(VX0 - 0.3, BAL, -VZ), g)
	# The balcony's fascia: a cream band down the void edge with a gold line.
	for r: Array in [[Vector3((VX0 + VX1) * 0.5, UP - 1.6, -VZ + 0.3), Vector3(VX1 - VX0, 2.2, 0.5)], [Vector3((VX0 + VX1) * 0.5, UP - 1.6, VZ - 0.3), Vector3(VX1 - VX0, 2.2, 0.5)],
			[Vector3(VX0 + 0.3, UP - 1.6, 0), Vector3(0.5, 2.2, VZ * 2.0)], [Vector3(VX1 - 0.3, UP - 1.6, 0), Vector3(0.5, 2.2, VZ * 2.0)]]:
		_part(_box(r[1]), _mat(Color(0.96, 0.93, 0.86), 0.5), Transform3D(Basis.IDENTITY, r[0]))
		_part(_box((r[1] as Vector3) + Vector3(0.05, -2.05, 0.05)), m_gold, Transform3D(Basis.IDENTITY, (r[0] as Vector3) + Vector3(0, -0.8, 0)))
		# The concept's balconies: a pink neon line under the fascia, a warm
		# LED line along its top.
		_part(_box((r[1] as Vector3) + Vector3(0.12, -2.08, 0.12)), m_neon, Transform3D(Basis.IDENTITY, (r[0] as Vector3) + Vector3(0, -1.08, 0)))
		_part(_box((r[1] as Vector3) + Vector3(0.1, -2.1, 0.1)), m_led, Transform3D(Basis.IDENTITY, (r[0] as Vector3) + Vector3(0, 1.05, 0)))
	# The cinema balcony's front (the void edge, 6 m up).
	_part(_box(Vector3(34.0, BAL - UP, 0.5)), _mat(Color(0.5, 0.12, 0.14), 0.6), Transform3D(Basis.IDENTITY, Vector3(-77, (UP + BAL) * 0.5, -VZ + 0.3)))
	_glass_roof(g)
	_sunbeams(g)
	_hanging_balls(g)


## (Oct 11, the concept's atrium) Glass barrel vaults over the atrium and
## the food court, on white steel ribs (looks only: the roof's collision is
## the flat box at ROOF). The ribs throw striped shadows down the atrium.
func _glass_roof(g: Node) -> void:
	var steel := _mat(Color(0.96, 0.95, 0.92), 0.35, 0.3)
	var glass := _mat(Color(0.82, 0.9, 1.0, 0.08), 0.04, 0.1)
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	_vault(VX0, VX1, 0.0, VZ, 13.0, true, glass, steel, g)
	_vault(-62.0, 18.0, 93.0, 13.0, 7.0, false, glass, steel, g)


## A point on a barrel vault: `t` along it, `ang` round its arc.
func _vault_pt(t: float, ang: float, mid: float, R: float, cy: float, along_x: bool) -> Vector3:
	var across := mid + sin(ang) * R
	var y := cy + cos(ang) * R
	return Vector3(t, y, across) if along_x else Vector3(across, y, t)


## A barrel vault from a0 to a1 along x (or z), centred on `mid` across, half
## `hw` wide, rising `rise` over the roof line.
func _vault(a0: float, a1: float, mid: float, hw: float, rise: float, along_x: bool, glass: Material, steel: Material, g: Node) -> void:
	var R := (hw * hw + rise * rise) / (2.0 * rise)
	var cy := ROOF + rise - R
	var amax := asin(hw / R)
	var n := 18
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var ang0 := lerpf(-amax, amax, float(i) / n)
		var ang1 := lerpf(-amax, amax, float(i + 1) / n)
		var q00 := _vault_pt(a0, ang0, mid, R, cy, along_x)
		var q01 := _vault_pt(a0, ang1, mid, R, cy, along_x)
		var q10 := _vault_pt(a1, ang0, mid, R, cy, along_x)
		var q11 := _vault_pt(a1, ang1, mid, R, cy, along_x)
		for v: Vector3 in [q00, q10, q11, q00, q11, q01]:
			st.set_normal(Vector3.DOWN)
			st.add_vertex(v)
	var pane := _mi("RoofVault", st.commit(), glass)
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(pane, g)
	var t := a0
	while t <= a1 + 0.01:
		for i in n:
			_rod(_vault_pt(t, lerpf(-amax, amax, float(i) / n), mid, R, cy, along_x), _vault_pt(t, lerpf(-amax, amax, float(i + 1) / n), mid, R, cy, along_x), 0.35, steel)
		t += 8.0
	for k in 7:
		var ang := lerpf(-amax, amax, float(k) / 6.0)
		_rod(_vault_pt(a0, ang, mid, R, cy, along_x), _vault_pt(a1, ang, mid, R, cy, along_x), 0.2, steel)


func _pyramid(base: Vector3, size: float, glass: Material, steel: Material, g: Node) -> void:
	var h := size * 0.34
	var r := size * 0.5 * sqrt(2.0)
	var shell := _mi("Pyramid", _cyl(r, h, 0.0, 4), glass, Transform3D(Basis(Vector3.UP, PI * 0.25), base + Vector3(0, h * 0.5 + 0.3, 0)))
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(shell, g)
	var apex := base + Vector3(0, h + 0.3, 0)
	var half := size * 0.5
	var corners := [Vector3(-half, 0, -half), Vector3(half, 0, -half), Vector3(half, 0, half), Vector3(-half, 0, half)]
	for i in 4:
		var a: Vector3 = base + (corners[i] as Vector3) + Vector3(0, 0.3, 0)
		var b: Vector3 = base + (corners[(i + 1) % 4] as Vector3) + Vector3(0, 0.3, 0)
		_rod(a, apex, 0.3, steel)
		_rod(a, b, 0.3, steel)
		for k in [1, 2]:
			var t: float = k / 3.0
			_rod(a.lerp(apex, t), b.lerp(apex, t), 0.18, steel)
		for k in [1, 2, 3]:
			_rod(a.lerp(b, k / 4.0), apex, 0.12, steel)
	_part(_sphere(0.8, 10), m_gold, Transform3D(Basis.IDENTITY, apex + Vector3(0, 0.5, 0)))


## Shafts of the low sun slanting in through the glass.
func _sunbeams(g0: Node) -> void:
	var g := _group("Sunbeams", g0)
	var el := float(LOOK.sun_el)
	var to_sun := -(Basis.from_euler(Vector3(deg_to_rad(-el), deg_to_rad(float(SUN.rot.y)), 0.0)) * Vector3(0, 0, -1))
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/light_shaft.gdshader")
	mat.set_shader_parameter("strength", 0.06)
	var r2 := RandomNumberGenerator.new()
	r2.seed = 77
	for c: Vector3 in [Vector3(-62, 0, 0), Vector3(-12, 0, 0), Vector3(38, 0, -4)]:
		for i in 4:
			var top := c + Vector3(r2.randf_range(-16, 16), ROOF + 2.0, r2.randf_range(-16, 16))
			var ln := (ROOF + 2.0) / maxf(to_sun.y, 0.2)
			var foot := top - to_sun * ln
			var y := to_sun
			var xa := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
			var za := xa.cross(y)
			var w := r2.randf_range(1.8, 3.6)
			var beam := _mi("Beam", _cyl(1.0, 1.0, -1.0, 12), mat, Transform3D(Basis(xa * w, y * ln, za * w), (top + foot) * 0.5))
			beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_own(beam, g)


## Big coloured balls and gold pendant lamps hanging in the atrium (solid:
## a flying car bounces off them).
func _hanging_balls(g0: Node) -> void:
	var g := _group("Hanging", g0)
	var cable := _mat(Color(0.2, 0.2, 0.2), 0.5, 0.6)
	var r2 := RandomNumberGenerator.new()
	r2.seed = 9
	var cols := [Color(0.95, 0.3, 0.25), Color(1.0, 0.75, 0.2), Color(0.3, 0.55, 0.95), Color(0.98, 0.55, 0.2), Color(0.85, 0.75, 0.95), Color(0.3, 0.75, 0.6)]
	var k := 0
	for c: Vector3 in [Vector3(-62, 0, 0), Vector3(-12, 0, 0), Vector3(38, 0, -4)]:
		for i in 5:
			var p := c + Vector3(r2.randf_range(-14, 14), r2.randf_range(30.0, 36.0), r2.randf_range(-14, 14))
			var rr := r2.randf_range(1.4, 2.4)
			var col: Color = cols[k % cols.size()]
			k += 1
			var sb := StaticBody3D.new()
			sb.name = "Ball%d" % k
			sb.position = p
			var cs := CollisionShape3D.new()
			var sh := SphereShape3D.new()
			sh.radius = rr
			cs.shape = sh
			sb.add_child(cs)
			_own(sb, g)
			_part(_sphere(rr, 16), _mat(col, 0.25, 0.1, 0.15), Transform3D(Basis.IDENTITY, p))
			_part(_cyl(rr * 1.005, rr * 0.35, -1.0, 16), _mat(Color(0.98, 0.96, 0.92), 0.3), Transform3D(Basis.IDENTITY, p))
			_rod(p + Vector3(0, rr, 0), Vector3(p.x, ROOF, p.z), 0.05, cable)
		for i in 2:
			var a := TAU * i / 2.0 + 0.6
			var p := c + Vector3(cos(a) * 15.0, 27.0, sin(a) * 15.0)
			var dome := SphereMesh.new()
			dome.radius = 2.4
			dome.height = 1.6
			dome.is_hemisphere = true
			_part(dome, _mat(Color(0.95, 0.72, 0.3), 0.3, 0.7), Transform3D(Basis.IDENTITY, p))
			_part(_cyl(2.2, 0.1, -1.0, 16), _mat(Color(1.0, 0.9, 0.7), 0.5, 0.0, 3.0), Transform3D(Basis.IDENTITY, p + Vector3(0, -0.02, 0)))
			_rod(p + Vector3(0, 0.8, 0), Vector3(p.x, ROOF, p.z), 0.06, cable)
			_light("PendantLight", p + Vector3(0, -1.5, 0), Color(1.0, 0.85, 0.6), 1.6, 30.0, g)


# ================================================================ the cinema
## The start: the raised cinema balcony (x -110..-60, at 20) overlooking the
## atrium, its marquee on the front edge (T on top; the red-carpet ramp up
## onto it), the collapsed popcorn stand down to the north ring, the lobby
## behind (concession counter rails, queue lines, the curved ticket booth).
func _cinema(g0: Node) -> void:
	var g := _group("Cinema", g0)
	var red := _mat(Color(0.55, 0.1, 0.12), 0.6)
	var carpet := _mat(Color(0.5, 0.12, 0.2), 0.95)
	var plum := _mat(Color(0.28, 0.12, 0.22), 0.8)
	# The balcony and the lobby: solid blocks 14..20.
	_solid_box("Balcony", Vector3(50, BAL - UP, -VZ - NF), Transform3D(Basis.IDENTITY, Vector3(-85, (UP + BAL) * 0.5, (NF - VZ) * 0.5)), m_tile, g, "tile")
	_solid_box("LobbyFloor", Vector3(50, BAL - UP, NF - BZ0), Transform3D(Basis.IDENTITY, Vector3(-85, (UP + BAL) * 0.5, (BZ0 + NF) * 0.5)), carpet, g, "carpet")
	# The cinema front (z -46): three wide doors into the lobby, neon above.
	_wall("CinemaFront", true, NF - 0.5, BX0, -60.0, BAL, ROOF, [Vector3(-106, -95, 8.0), Vector3(-90, -79, 8.0), Vector3(-74, -63, 8.0)], plum, g)
	_wall("CinemaEast", false, -60.5, BZ0, NF, UP, ROOF, [], plum, g)
	_solid_box("LobbyCeiling", Vector3(50, 1.0, NF - BZ0), Transform3D(Basis.IDENTITY, Vector3(-85, 32.5, (BZ0 + NF) * 0.5)), _mat(Color(0.2, 0.08, 0.15), 0.8), g)
	_label("CINEMA", Vector3(-85, 35.5, NF + 0.1), Vector3(0, 0, 1), 400, Color(1.0, 0.35, 0.55), g)
	for k in 3:
		_part(_box(Vector3(36.0 - k * 4.0, 0.25, 0.2)), _mat([Color(1.0, 0.3, 0.6), Color(0.3, 0.9, 1.0), Color(1.0, 0.8, 0.3)][k], 0.4, 0.0, 4.0), Transform3D(Basis.IDENTITY, Vector3(-85, 30.0 - k * 0.8, NF + 0.15)))
	_light("CinemaNeon", Vector3(-85, 30, NF + 3.0), Color(1.0, 0.45, 0.65), 2.0, 26.0, g)
	# Posters between the doors.
	for x: float in [-108.0, -92.5, -76.5, -61.5]:
		_part(_box(Vector3(2.4, 3.6, 0.15)), m_gold, Transform3D(Basis.IDENTITY, Vector3(x, BAL + 3.5, NF + 0.1)))
		_part(_box(Vector3(2.0, 3.2, 0.1)), _mat(FUN[int(absf(x)) % FUN.size()], 0.5, 0.0, 1.2), Transform3D(Basis.IDENTITY, Vector3(x, BAL + 3.5, NF + 0.2)))
	# The marquee: a big lit box on the balcony's front edge, its top a
	# deck to ride (T), its front edge a rail lined up with the balcony rail.
	var mq := _solid_box("Marquee", Vector3(18, 4.5, 8), Transform3D(Basis.IDENTITY, Vector3(-75, BAL + 2.25, -32)), red, g, "metal")
	mq.set_meta("surface", "metal")
	# The gold trim round its top edge (Oct 11: it was an 18.2 x 8.2 slab whose
	# top lay in the marquee's top - they z-fought under the car, the orange
	# slab with the red flicker), and a steel deck on top.
	for s2: float in [-1.0, 1.0]:
		_part(_box(Vector3(18.24, 0.3, 0.12)), m_gold, Transform3D(Basis.IDENTITY, Vector3(-75, BAL + 4.3, -32 + s2 * 4.06)))
		_part(_box(Vector3(0.12, 0.3, 8.0)), m_gold, Transform3D(Basis.IDENTITY, Vector3(-75 + s2 * 9.06, BAL + 4.3, -32)))
	_part(_box(Vector3(17.6, 0.02, 7.6)), _bp_surface("diamond", 2.0, 0.35, true, Color(0.85, 0.8, 0.8)), Transform3D(Basis.IDENTITY, Vector3(-75, BAL + 4.512, -32)))
	_part(_box(Vector3(16, 2.2, 0.1)), _mat(Color(1.0, 0.97, 0.88), 0.4, 0.0, 1.6), Transform3D(Basis.IDENTITY, Vector3(-75, BAL + 2.2, -27.94)))
	_label("NOW SHOWING", Vector3(-75, BAL + 2.8, -27.85), Vector3(0, 0, 1), 140, Color(0.1, 0.05, 0.05), g)
	_label("DOUBLE FEATURE  7 : 30", Vector3(-75, BAL + 1.6, -27.85), Vector3(0, 0, 1), 90, Color(0.6, 0.05, 0.1), g)
	var bulbs: Array = []
	for i in 36:
		var t := float(i) / 35.0
		bulbs.append(Transform3D(Basis.IDENTITY, Vector3(-84 + t * 18, BAL + 3.75, -27.9)))
		bulbs.append(Transform3D(Basis.IDENTITY, Vector3(-84 + t * 18, BAL + 0.55, -27.9)))
	_scatter("MarqueeBulbs", _sphere(0.16, 8), _mat(Color(1.0, 0.85, 0.5), 0.3, 0.0, 4.0), bulbs, [], g, false)
	_light("MarqueeGlow", Vector3(-75, BAL + 2.0, -24), Color(1.0, 0.8, 0.5), 1.8, 18.0, g)
	_kicker("MarqueeRamp", Vector3(-96, BAL, -32), -PI * 0.5, 12.0, 8.0, 4.5, carpet, g, 0.0, "carpet")
	_stunt_rail("MarqueeRail", "marquee", "CINEMA MARQUEE", [Vector3(-83.6, BAL + 4.62, -28.4), Vector3(-66.4, BAL + 4.62, -28.4)], g, INF, false, m_gold)
	# The balcony rail: along the balcony's front, down the popcorn ramp's
	# edge and on along the north balcony to the escalator landing.
	_balustrade("BalCinemaW", Vector3(VX0, BAL, -VZ - 0.3), Vector3(-84, BAL, -VZ - 0.3), g)
	_stunt_rail("CinemaRail", "cinema_rail", "CINEMA BALCONY RAIL", [Vector3(VX0 + 0.5, BAL + 1.22, -VZ - 0.3), Vector3(-84.5, BAL + 1.22, -VZ - 0.3)], g, INF, false, m_chrome, 0.11)
	_balustrade("BalCinemaE", Vector3(-66, BAL, -VZ - 0.3), Vector3(-60, BAL, -VZ - 0.3), g)
	_balustrade("BalPopcorn", Vector3(-60, BAL, -VZ - 0.3), Vector3(-40, UP, -VZ - 0.3), g)
	_stunt_rail("BalconyRail", "balcony", "BALCONY RAIL", [Vector3(-66, BAL + 1.22, -VZ - 0.3), Vector3(-60.6, BAL + 1.22, -VZ - 0.3), Vector3(-59.4, BAL + 1.1, -VZ - 0.3),
		Vector3(-40.6, UP + 1.34, -VZ - 0.3), Vector3(-39.4, UP + 1.22, -VZ - 0.3), Vector3(ET - 2.5, UP + 1.22, -VZ - 0.3)], g, INF, false, m_chrome, 0.11)
	# The collapsed popcorn stand: the opening descent (x -60..-40).
	var stripes := _mat(Color(0.92, 0.15, 0.15), 0.6)
	_kicker("PopcornRamp", Vector3(-40, UP, (NF - VZ) * 0.5), PI * 0.5, 20.0, -VZ - NF, BAL - UP, stripes, g, 0.0, "wood")
	var ang := atan2(BAL - UP, 20.0)
	for k in 9:
		if k % 2 == 1:
			continue
		var z := NF + (k + 0.5) * 2.0
		_part(_box(Vector3(sqrt(400.0 + 36.0), 0.04, 2.0)), _mat(Color(0.98, 0.95, 0.9), 0.6), Transform3D(Basis(Vector3.FORWARD, ang), Vector3(-50, (UP + BAL) * 0.5 + 0.03, z)))
	# The toppled popcorn box at its top, popcorn spilt along the shop fronts.
	_solid_box("PopcornBox", Vector3(5, 3.2, 3.2), Transform3D(Basis(Vector3(0.2, 0.1, 1).normalized(), 0.35), Vector3(-63, BAL + 1.4, NF + 1.7)), stripes, g, "wood")
	var corn: Array = []
	for i in 50:
		var p := Vector3(rng.randf_range(-68, -42), 0, NF + rng.randf_range(0.3, 0.9))
		var y := BAL - (BAL - UP) * clampf((p.x + 60.0) / 20.0, 0.0, 1.0) if p.x > -60.0 else BAL
		corn.append(Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.35, 0.6)).rotated(Vector3.UP, rng.randf() * TAU), Vector3(p.x, y + 0.2, p.z)))
	_scatter("Popcorn", _sphere(1.0, 6), _mat(Color(1.0, 0.92, 0.6), 0.9), corn, [], g)
	# The other launches off the balcony: a bench and a planter.
	_kicker("BenchLaunch", Vector3(-88, BAL, -44.2), -PI * 0.5, 5.0, 3.0, 1.2, m_wood, g, 2.0, "wood")
	_planter("BalconyPlanter", Vector3(-76, BAL, -44.9), Vector3(6, 1.0, 2.0), g)
	# The lobby: concession counter (rail), queue lines, the ticket booth.
	_solid_box("Concession", Vector3(30, 1.3, 3.0), Transform3D(Basis.IDENTITY, Vector3(-86, BAL + 0.65, -76)), _mat(Color(0.75, 0.15, 0.2), 0.5, 0.2), g, "wood")
	_stunt_rail("ConcessionRail", "concession", "CONCESSION COUNTER", [Vector3(-100.5, BAL + 1.42, -74.6), Vector3(-71.5, BAL + 1.42, -74.6)], g, INF, false, m_chrome, 0.1)
	_part(_box(Vector3(30, 2.2, 0.3)), _mat(Color(1.0, 0.85, 0.5), 0.5, 0.0, 1.6), Transform3D(Basis.IDENTITY, Vector3(-86, BAL + 6.0, BZ0 + 0.3)))
	_label("POPCORN  SODA  CANDY", Vector3(-86, BAL + 6.0, BZ0 + 0.5), Vector3(0, 0, 1), 110, Color(0.5, 0.05, 0.1), g)
	for z: float in [-58.0, -64.0]:
		for i in 6:
			_solid_cyl("Stanchion", 0.2, 1.2, Vector3(-104 + i * 4.0, BAL + 0.6, z), m_chrome, g)
		_solid_box("QueueBelt", Vector3(20, 0.25, 0.12), Transform3D(Basis.IDENTITY, Vector3(-94, BAL + 1.0, z)), _mat(Color(0.7, 0.1, 0.15), 0.6), g)
	_stunt_rail("QueueRail", "queue", "QUEUE LINE", [Vector3(-103.6, BAL + 1.32, -58), Vector3(-84.4, BAL + 1.32, -58)], g, INF, false, m_chrome, 0.08)
	# The curved ticket booth (a half-round counter with a rail round it).
	var tb := Vector3(-70, BAL, -64)
	_solid_cyl("TicketBooth", 3.0, 3.4, tb + Vector3(0, 1.7, 0), _mat(Color(0.85, 0.65, 0.3), 0.4, 0.5), g)
	_part(_cyl(3.2, 0.3, -1.0, 24), m_gold, Transform3D(Basis.IDENTITY, tb + Vector3(0, 3.55, 0)))
	_part(_cyl(1.0, 2.0, 0.2, 12), _mat(Color(0.9, 0.2, 0.3), 0.5), Transform3D(Basis.IDENTITY, tb + Vector3(0, 4.7, 0)))
	var arc: Array = []
	for i in 13:
		var a := PI * float(i) / 12.0
		arc.append(tb + Vector3(cos(a) * 3.45, 1.55, sin(a) * 3.45))
	_stunt_rail("BoothRail", "booth", "TICKET BOOTH", arc, g, INF, false, m_chrome, 0.1)
	_label("TICKETS", tb + Vector3(0, 2.6, 3.1), Vector3(0, 0, 1), 70, Color(1, 0.95, 0.75), g)
	for x: float in [-100.0, -86.0, -72.0]:
		_light("LobbyLight", Vector3(x, 30.5, -66), Color(1.0, 0.7, 0.5), 1.6, 22.0, g)
	# A starry ceiling, poster frames round the walls, a patterned carpet.
	var stars: Array = []
	for i in 160:
		stars.append(Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.08, 0.2)), Vector3(rng.randf_range(-109, -61), 31.95, rng.randf_range(-83, -47))))
	_scatter("LobbyStars", _sphere(1.0, 6), _mat(Color(1.0, 0.95, 0.8), 0.4, 0.0, 5.0), stars, [], g, false)
	for i in 5:
		var z := -80.0 + i * 7.0
		for side: Array in [[BX0 + 0.1, Vector3(1, 0, 0)], [-60.9, Vector3(-1, 0, 0)]]:
			var px: float = side[0]
			var fc: Vector3 = side[1]
			_part(_box(Vector3(0.15, 4.4, 3.2)), m_gold, Transform3D(Basis.IDENTITY, Vector3(px, BAL + 4.0, z)))
			_part(_box(Vector3(0.1, 4.0, 2.8)), _mat(FUN[(i + int(absf(px))) % FUN.size()], 0.5, 0.0, 1.0), Transform3D(Basis.IDENTITY, Vector3(px + fc.x * 0.06, BAL + 4.0, z)))
	for i in 12:
		_part(_box(Vector3(48, 0.02, 0.5)), _mat(Color(0.85, 0.65, 0.2), 0.9), Transform3D(Basis.IDENTITY, Vector3(-85, BAL + 0.015, -82.0 + i * 3.0)))
	# Auditorium doors along the back and side.
	for x: float in [-104.0, -96.0, -62.0]:
		_part(_box(Vector3(4, 6, 0.2)), _mat(Color(0.35, 0.1, 0.12), 0.7), Transform3D(Basis.IDENTITY, Vector3(x, BAL + 3.0, BZ0 + 0.2)))
	_recovery("RecoverCinema", Vector3(-100, BAL, -40), -PI * 0.5, g)


# ================================================================ north ring
func _north_ring(g0: Node) -> void:
	var g := _group("NorthRing", g0)
	# Shop fronts (upper): x -60..-10 and 46..74 on z -46, the store's open
	# upper floor between.
	_wall("FrontNU1", true, NF - 0.5, -60.0, -10.0, UP, ROOF, [], m_cream, g)
	_shopfronts(Vector3(-60, UP, NF), Vector3(-10, UP, NF), Vector3(0, 0, 1), [], g, 16.0)
	_upper_dress(Vector3(-40, UP, NF), Vector3(-10, UP, NF), Vector3(0, 0, 1))
	_wall("FrontNU2", true, NF - 0.5, 46.0, VX1, UP, ROOF, [], m_cream, g)
	_shopfronts(Vector3(46, UP, NF), Vector3(VX1, UP, NF), Vector3(0, 0, 1), [], g, 14.0)
	_upper_dress(Vector3(46, UP, NF), Vector3(VX1, UP, NF), Vector3(0, 0, 1))
	_wall("StoreUpW", false, -10.5, BZ0, NF, UP, ROOF, [], m_cream, g)
	_wall("StoreUpE", false, 46.5, BZ0, NF, UP, ROOF, [], m_cream, g)
	_label("DEPARTMENT STORE", Vector3(18, 27, NF + 0.1), Vector3(0, 0, 1), 260, Color(0.95, 0.85, 0.6), g)
	_solid_box("StoreUpHeader", Vector3(56, ROOF - 24.0, 1.0), Transform3D(Basis.IDENTITY, Vector3(18, (24.0 + ROOF) * 0.5, NF - 0.5)), m_cream, g)
	# The kiosk in the down escalator's lane (the atrium line starts here:
	# off its roof, spin, onto the escalator's handrail).
	_kiosk("KioskLaunch", Vector3(-24, UP, EZ + 1.3), -PI * 0.5, 10.0, 3.4, 5.0, Color(0.25, 0.6, 0.62), g, "PRETZELS")
	# The balcony rail on east of the escalators (to the food court).
	_stunt_rail("BalconyRailE", "balcony_e", "BALCONY RAIL", [Vector3(EF + 6.6, UP + 1.22, -VZ - 0.3), Vector3(VX1 - 1.0, UP + 1.22, -VZ - 0.3)], g, INF, false, m_chrome, 0.11)
	# More kiosks and planters along the ring (kickers toward the food court).
	_kiosk("KioskN1", Vector3(20, UP, -38), -PI * 0.5, 9.0, 5.0, 2.4, Color(0.95, 0.45, 0.35), g, "SUNGLASSES")
	_kiosk("KioskN2", Vector3(-38, UP, -40.5), -PI * 0.5, 8.0, 4.6, 2.0, Color(1.0, 0.75, 0.25), g, "CELL CASES")
	for x: float in [-20.0, 58.0, 66.0]:
		_planter("RingPlanter", Vector3(x, UP, NF + 2.2), Vector3(6, 1.0, 2.2), g)
	_bench(Vector3(40, UP, NF + 2.0), 0.0, g)
	_bench(Vector3(-12, UP, NF + 2.0), 0.0, g)
	_recovery("RecoverNorthRing", Vector3(-32, UP, -34), -PI * 0.5, g)
	_light("RingLightN1", Vector3(-30, UP + 8, -38), Color(1.0, 0.9, 0.75), 1.2, 30.0, g)
	_light("RingLightN2", Vector3(30, UP + 8, -38), Color(1.0, 0.9, 0.75), 1.2, 30.0, g)
	_light("RingLightN3", Vector3(64, UP + 8, -38), Color(1.0, 0.9, 0.75), 1.2, 30.0, g)


# ================================================================ escalators
func _escalators(g0: Node) -> void:
	var g := _group("Escalators", g0)
	# Down: in an opening in the north ring, in line with it (drive straight
	# on); its south handrail carries on from the balcony rail. Up: beside it
	# in the atrium, the other way, to a landing off the ring.
	_escalator("DownEscalator", Vector3(ET, UP, EZ), Vector3(1, 0, 0), EF - ET, UP, 7.0, "esc_down", "DOWN ESCALATOR HANDRAIL", g)
	_escalator("UpEscalator", Vector3(EF, UP, -24.5), Vector3(-1, 0, 0), EF - ET, UP, 7.0, "esc_up", "UP ESCALATOR HANDRAIL", g)
	_label("DOWN", Vector3(ET - 1.0, UP + 3.0, EZ - 3.6), Vector3(-1, 0, 0), 50, Color(1, 0.9, 0.5), g)
	_label("UP", Vector3(ET - 2.2, 3.0, -24.5), Vector3(-1, 0, 0), 50, Color(1, 0.9, 0.5), g)
	# Broad landing pads at the feet (rubber matting).
	_part(_box(Vector3(10, 0.04, 9)), _mat(Color(0.2, 0.22, 0.24), 0.9), Transform3D(Basis.IDENTITY, Vector3(EF + 5.0, 0.02, EZ)))
	_part(_box(Vector3(10, 0.04, 9)), _mat(Color(0.2, 0.22, 0.24), 0.9), Transform3D(Basis.IDENTITY, Vector3(ET - 5.0, 0.02, -24.5)))
	_recovery("RecoverEscalators", Vector3(EF + 8.0, 0, EZ), -PI * 0.5, g)
	_recovery("RecoverUpEscalator", Vector3(ET - 12.0, 0, -24.5), -PI * 0.5, g)


## A stationary escalator: the top of its steps at `top` (centre of its
## width, on the upper floor), running `run` along `down` to the floor
## `rise` below. A steep solid ramp, glass sides, black handrails (rails).
func _escalator(node_name: String, top: Vector3, down: Vector3, run: float, rise: float, width: float, prefix: String, display: String, parent: Node) -> void:
	var g := _group(node_name, parent)
	var side := Vector3(-down.z, 0, down.x)
	var w := width * 0.5
	var foot := top + down * run - Vector3.UP * rise
	var mid := (top + foot) * 0.5
	var pts := PackedVector3Array([top - side * w - mid, top + side * w - mid, foot - side * w - mid, foot + side * w - mid,
		top - side * w - Vector3.UP * rise - mid, top + side * w - Vector3.UP * rise - mid])
	_hull_body(node_name + "Body", pts, Transform3D(Basis.IDENTITY, mid), m_steel, g, "metal")
	# Steps: dark treads with yellow nosing (looks only).
	var slope := (foot - top).normalized()
	var ln := top.distance_to(foot)
	var n := int(ln / 0.9)
	var bas := Basis(side, (-slope).cross(side).normalized(), -slope)
	var tread := _mat(Color(0.3, 0.31, 0.33), 0.5, 0.7)
	var nose := _mat(Color(0.95, 0.75, 0.15), 0.5)
	for k in n:
		var p := top.lerp(foot, (k + 0.5) / float(n))
		_part(_box(Vector3(width - 1.0, 0.05, 0.62)), tread, Transform3D(bas, p + bas.y * 0.03))
		_part(_box(Vector3(width - 1.0, 0.06, 0.14)), nose, Transform3D(bas, p + bas.y * 0.035 + slope * 0.36))
	# Glass sides and handrails.
	for s: float in [-1.0, 1.0]:
		var o := side * s * (w - 0.15)
		var a := top + o
		var b := foot + o
		var h := 1.1
		var pmid := (a + b) * 0.5
		var th := side * 0.1
		var gp := PackedVector3Array([a - th - pmid, a + th - pmid, b - th - pmid, b + th - pmid,
			a - th + Vector3.UP * h - pmid, a + th + Vector3.UP * h - pmid, b - th + Vector3.UP * h - pmid, b + th + Vector3.UP * h - pmid])
		var body := _hull_body(node_name + "Glass", gp, Transform3D(Basis.IDENTITY, pmid), m_glass, g, "glass")
		(body.get_node("Mesh") as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Short glass ends on the landing and the floor.
		_solid_box(node_name + "GlassTop", Vector3(1.6, h, 0.2) if absf(down.x) > 0.5 else Vector3(0.2, h, 1.6), Transform3D(Basis.IDENTITY, a - down * 0.8 + Vector3.UP * h * 0.5), m_glass, g, "glass")
		_solid_box(node_name + "GlassFoot", Vector3(1.6, h, 0.2) if absf(down.x) > 0.5 else Vector3(0.2, h, 1.6), Transform3D(Basis.IDENTITY, b + down * 0.8 + Vector3.UP * h * 0.5), m_glass, g, "glass")
		var up := Vector3.UP * (h + 0.12)
		var rail := [a - down * 2.0 + up, a - down * 0.6 + up, a + slope * 0.7 + up, b - slope * 0.7 + up, b + down * 0.6 + up, b + down * 2.0 + up]
		_stunt_rail(node_name + ("RailL" if s < 0.0 else "RailR"), prefix + ("_l" if s < 0.0 else "_r"), display, rail, g, INF, false, m_rubber, 0.14)
		_part(_box(Vector3(0.3, 0.2, 0.3)), m_steel, Transform3D(Basis.IDENTITY, a - down * 2.0 + Vector3.UP * 0.6))
	# Comb plates at both ends.
	_part(_box(Vector3(2.0, 0.05, width) if absf(down.x) > 0.5 else Vector3(width, 0.05, 2.0)), m_steel, Transform3D(Basis.IDENTITY, top - down * 1.0 + Vector3.UP * 0.02))
	_part(_box(Vector3(2.0, 0.05, width) if absf(down.x) > 0.5 else Vector3(width, 0.05, 2.0)), m_steel, Transform3D(Basis.IDENTITY, foot + down * 1.0 + Vector3.UP * 0.02))


# ================================================================ concourse
## The lower concourse: the long central planter (its rim is the signature
## rail, x -88..10), the glass elevator with its ledge (and the planter
## launch toward it), carts, benches.
func _concourse(g0: Node) -> void:
	var g := _group("Concourse", g0)
	# The central planter: 98 m of stone with topiary along it.
	var x0 := -88.0
	var x1 := 10.0
	_solid_box("CentralPlanter", Vector3(x1 - x0, 1.3, 6.0), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, 0.65, 17)), m_stone, g, "concrete")
	_part(_box(Vector3(x1 - x0 - 0.6, 0.06, 5.0)), m_soil, Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, 1.32, 17.3)))
	_part(_box(Vector3(x1 - x0 + 0.1, 0.12, 0.5)), _mat(Color(0.85, 0.82, 0.76), 0.3), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, 1.33, 14.25)))
	var x := x0 + 3.5
	var k := 0
	while x < x1 - 2.0:
		if k % 2 == 0:
			_cones.append(Transform3D(Basis.from_scale(Vector3(1.0, 3.4, 1.0)), Vector3(x, 1.3 + 1.7, 18.0)))
		else:
			_balls.append(Transform3D(Basis.from_scale(Vector3.ONE * 1.15), Vector3(x, 1.3 + 1.5, 18.0)))
			_part(_cyl(0.12, 1.0, -1.0, 6), m_wood, Transform3D(Basis.IDENTITY, Vector3(x, 1.8, 18.0)))
		k += 1
		x += 4.5
	_stunt_rail("PlanterRim", "planter_rim", "CENTRAL PLANTER RIM", [Vector3(x0 + 0.4, 1.4, 14.3), Vector3(x1 - 0.4, 1.4, 14.3)], g, INF, true)
	# Palms along it (the concept's atrium), and in the big planters.
	for px: float in [-78.0, -54.0, -30.0, -6.0]:
		_bp_palm(Vector3(px, 1.3, 18.2), 13.0, g)
	for pp: Vector3 in [Vector3(-40, 1.2, -34), Vector3(-80, 1.2, 34)]:
		_bp_palm(pp, 11.0, g)
	# Checkpoint plaques down its face, START and FINISH at the ends.
	for i in 6:
		var px := lerpf(x0 + 1.0, x1 - 1.0, float(i) / 5.0)
		_part(_box(Vector3(1.2, 0.8, 0.08)), _mat(Color(1.0, 0.75, 0.1), 0.3, 0.0, 1.5), Transform3D(Basis.IDENTITY, Vector3(px, 0.75, 13.97)))
	_label("START", Vector3(x0 + 2.0, 2.6, 14.0), Vector3(0, 0, -1), 90, Color(1.0, 0.8, 0.2), g)
	_label("FINISH", Vector3(x1 - 2.0, 2.6, 14.0), Vector3(0, 0, -1), 90, Color(1.0, 0.8, 0.2), g)
	_label("START", Vector3(x0 - 0.1, 0.9, 17.0), Vector3(-1, 0, 0), 60, Color(1.0, 0.8, 0.2), g)
	_label("FINISH", Vector3(x1 + 0.1, 0.9, 17.0), Vector3(1, 0, 0), 60, Color(1.0, 0.8, 0.2), g)
	# The glass elevator: an enclosed shaft (sealed), a fixed ledge round it.
	var ec := Vector3(-82, 0, -12)
	var shaft := _solid_cyl("ElevatorShaft", 4.5, ROOF, ec + Vector3(0, ROOF * 0.5, 0), _mat(Color(0.6, 0.85, 0.95, 0.3), 0.05, 0.3), g)
	(shaft.get_node("Mesh") as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for y: float in [0.5, 7.0, 14.0, 21.0, 28.0, 35.0, 41.5]:
		_part(_cyl(4.6, 0.4, -1.0, 24), m_gold, Transform3D(Basis.IDENTITY, ec + Vector3(0, y, 0)))
	for i in 6:
		var a := TAU * i / 6.0
		_rod(ec + Vector3(cos(a) * 4.55, 0, sin(a) * 4.55), ec + Vector3(cos(a) * 4.55, ROOF, sin(a) * 4.55), 0.12, m_gold)
	_part(_box(Vector3(5, 4, 5)), _mat(Color(0.95, 0.85, 0.6), 0.4, 0.4, 0.6), Transform3D(Basis.IDENTITY, ec + Vector3(0, 23.0, 0)))
	_light("ElevatorCab", ec + Vector3(0, 23.0, 0), Color(1.0, 0.85, 0.6), 1.2, 12.0, g)
	var ly := 8.0
	var ring: Array = []
	for i in 24:
		var a0 := TAU * i / 24.0
		var a1 := TAU * (i + 1) / 24.0
		var am := (a0 + a1) * 0.5
		var p := ec + Vector3(cos(am) * 5.6, ly - 0.25, sin(am) * 5.6)
		_solid_box("Ledge%d" % i, Vector3(2.2, 0.5, 2.0 * 5.6 * sin(PI / 24.0) + 0.3), Transform3D(Basis(Vector3.UP, -am), p), m_stone, g, "concrete")
	for i in 31:
		var a := deg_to_rad(5.0 + 350.0 * float(i) / 30.0)
		ring.append(ec + Vector3(cos(a) * 6.4, ly + 0.1, sin(a) * 6.4))
	_stunt_rail("ElevatorLedge", "elevator", "ELEVATOR LEDGE", ring, g, INF, false, m_chrome, 0.1)
	# The planter launch (toward the elevator's ledge).
	_kicker("PlanterLaunch", Vector3(-48, 0, -12), PI * 0.5, 9.0, 6.0, 2.6, m_stone, g, 0.0, "concrete")
	_planter("LaunchPlanterL", Vector3(-52.5, 0, -16.2), Vector3(5, 1.0, 1.6), g)
	_planter("LaunchPlanterR", Vector3(-52.5, 0, -7.8), Vector3(5, 1.0, 1.6), g)
	# Carts (launch wedges), benches, planters along the concourse.
	_cart_kicker("CartW", Vector3(-30, 0, 2), -PI * 0.5, Color(0.3, 0.55, 0.9), g, "SOCKS")
	_cart_kicker("CartE", Vector3(-70, 0, 4), PI * 0.5, Color(0.95, 0.55, 0.2), g, "CANDLES")
	for p: Vector3 in [Vector3(-60, 0, 24), Vector3(-20, 0, 24), Vector3(-40, 0, -24), Vector3(-66, 0, -22)]:
		_bench(p, 0.0, g)
	_planter("ConcoursePlanter1", Vector3(-40, 0, -34), Vector3(8, 1.2, 3), g)
	_planter("ConcoursePlanter2", Vector3(-80, 0, 34), Vector3(8, 1.2, 3), g)
	_flush_topiary(g)
	# Lower shop fronts: north (west of the store, east of it), south (west
	# of the south store), the west and east end walls.
	_wall("FrontNL1", true, NF - 0.5, BX0, -60.0, 0.0, UP - 1.0, [], m_cream, g)
	_shopfronts(Vector3(BX0, 0, NF), Vector3(-60, 0, NF), Vector3(0, 0, 1), [], g, 16.0)
	_wall("FrontNL2", true, NF - 0.5, 40.0, BX1, 0.0, UP - 1.0, [], m_cream, g)
	_shopfronts(Vector3(40, 0, NF), Vector3(BX1, 0, NF), Vector3(0, 0, 1), [], g, 16.0)
	_wall("FrontSL1", true, SF + 0.5, BX0, -40.0, 0.0, UP - 1.0, [], m_cream, g)
	_shopfronts(Vector3(BX0, 0, SF), Vector3(-40, 0, SF), Vector3(0, 0, -1), [], g, 16.0)
	_shopfronts(Vector3(BX0, 0, NF), Vector3(BX0, 0, SF), Vector3(1, 0, 0), [], g, 18.0)
	_shopfronts(Vector3(BX1, 0, SF), Vector3(BX1, 0, NF), Vector3(-1, 0, 0), [], g, 18.0)
	_recovery("RecoverConcourse", Vector3(-60, 0, 6), -PI * 0.5, g)


## A vendor cart as a launch wedge (a kicker with a cart's skirt and canopy
## posts).
func _cart_kicker(node_name: String, foot: Vector3, yaw: float, color: Color, parent: Node, text: String) -> void:
	_kicker(node_name, foot, yaw, 7.0, 4.0, 1.8, _mat(color, 0.5, 0.2), parent, 1.5, "wood")
	var b := Basis(Vector3.UP, yaw)
	for s: float in [-1.0, 1.0]:
		_part(_cyl(0.45, 0.3, -1.0, 12), m_rubber, Transform3D(Basis(b.x, PI * 0.5) * b, foot + b * Vector3(s * 2.05, 0.45, -5.5)))
	_label(text, foot + b * Vector3(0, 1.0, -8.55), b * Vector3(0, 0, -1), 50, Color(1, 1, 1), parent)


# ================================================================ fountain
## Center court's dry fountain: a raised stone rim (a lip to grab), a
## sloping bowl inside (a transition), a notch to the south-west to drive
## in and out at any speed, and a tiered sculpture in the middle.
func _fountain(g0: Node) -> void:
	var g := _group("Fountain", g0)
	var c := FC
	var R := FR
	var rim_h := 2.5
	var rim_w := 1.6
	var run := 5.6
	var n := 56
	var notch_a := deg_to_rad(150.0)
	var notch_half := 3.8 / R
	var faces := PackedVector3Array()
	var st_stone := SurfaceTool.new()
	st_stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_bowl := SurfaceTool.new()
	st_bowl.begin(Mesh.PRIMITIVE_TRIANGLES)
	var prof: Array = []
	var ps := 9
	for i in ps + 1:
		var t := float(i) / ps
		prof.append(Vector2(R - rim_w - run * t, rim_h * (1.0 - t) * (1.0 - t)))
	var skip := func(k: int) -> bool:
		var am := TAU * (k + 0.5) / n
		return absf(angle_difference(am, notch_a)) < notch_half
	for k in n:
		if skip.call(k):
			continue
		var a0 := TAU * k / n
		var a1 := TAU * (k + 1) / n
		var d0 := Vector3(cos(a0), 0, sin(a0))
		var d1 := Vector3(cos(a1), 0, sin(a1))
		# Outer wall and the rim's top.
		_quad(st_stone, faces, d0 * R, d1 * R, d1 * R + Vector3.UP * rim_h, d0 * R + Vector3.UP * rim_h, (d0 + d1).normalized())
		_quad(st_stone, faces, d0 * R + Vector3.UP * rim_h, d1 * R + Vector3.UP * rim_h, d1 * (R - rim_w) + Vector3.UP * rim_h, d0 * (R - rim_w) + Vector3.UP * rim_h, Vector3.UP)
		# The bowl.
		for i in ps:
			var p0: Vector2 = prof[i]
			var p1: Vector2 = prof[i + 1]
			var q00 := d0 * p0.x + Vector3.UP * p0.y
			var q10 := d1 * p0.x + Vector3.UP * p0.y
			var q01 := d0 * p1.x + Vector3.UP * p1.y
			var q11 := d1 * p1.x + Vector3.UP * p1.y
			var tn := Vector3(p0.x - p1.x, 0, 0).length()
			var nrm := (-(d0 + d1).normalized() * (p0.y - p1.y) + Vector3.UP * tn).normalized()
			_quad(st_bowl, faces, q00, q10, q11, q01, nrm)
		# End caps where the notch cuts the ring.
		for e: int in [-1, 1]:
			if not skip.call(k + e):
				continue
			var de := d0 if e < 0 else d1
			var poly: Array = [Vector2(R, 0), Vector2(R, rim_h)]
			for i in ps + 1:
				poly.append(prof[i])
			for i in range(1, poly.size() - 1):
				var pa: Vector2 = poly[0]
				var pb: Vector2 = poly[i]
				var pc: Vector2 = poly[i + 1]
				var va := de * pa.x + Vector3.UP * pa.y
				var vb := de * pb.x + Vector3.UP * pb.y
				var vc := de * pc.x + Vector3.UP * pc.y
				var tn2 := Vector3(-de.z, 0, de.x) * float(e)
				for v: Vector3 in [va, vb, vc]:
					st_stone.set_normal(tn2)
					st_stone.set_uv(Vector2(v.x + v.z, v.y) * 0.3)
					st_stone.add_vertex(v)
				faces.append_array(PackedVector3Array([va, vb, vc]))
	var sb := StaticBody3D.new()
	sb.name = "FountainBody"
	sb.position = c
	sb.set_meta("surface", "concrete")
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	cs.shape = shape
	sb.add_child(cs)
	var stone := m_stone.duplicate() as StandardMaterial3D
	stone.cull_mode = BaseMaterial3D.CULL_DISABLED
	sb.add_child(_mi("Stone", st_stone.commit(), stone))
	var pool := _mat(Color(0.3, 0.62, 0.68), 0.25, 0.1)
	pool.cull_mode = BaseMaterial3D.CULL_DISABLED
	sb.add_child(_mi("Bowl", st_bowl.commit(), pool))
	_own(sb, g)
	# The bottom (the floor, tinted pool blue), coins, the sculpture.
	_part(_cyl(R - rim_w - run + 0.2, 0.03, -1.0, 40), _mat(Color(0.32, 0.6, 0.66), 0.3), Transform3D(Basis.IDENTITY, c + Vector3(0, 0.015, 0)))
	var coins: Array = []
	for i in 50:
		var a := rng.randf() * TAU
		var r := rng.randf_range(2.6, R - rim_w - run)
		coins.append(Transform3D(Basis.from_scale(Vector3(0.22, 0.02, 0.22)), c + Vector3(cos(a) * r, 0.04, sin(a) * r)))
	_scatter("Coins", _cyl(1.0, 1.0, -1.0, 10), m_gold, coins, [], g, false)
	_solid_cyl("FountainPedestal", 2.2, 3.0, c + Vector3(0, 1.5, 0), m_stone, g)
	_part(_cyl(3.6, 0.5, 2.6, 24), m_stone, Transform3D(Basis.IDENTITY, c + Vector3(0, 3.25, 0)))
	_part(_cyl(0.6, 2.4, -1.0, 12), m_stone, Transform3D(Basis.IDENTITY, c + Vector3(0, 4.7, 0)))
	_part(_cyl(1.8, 0.4, 1.2, 20), m_stone, Transform3D(Basis.IDENTITY, c + Vector3(0, 6.0, 0)))
	_part(_sphere(0.8, 12), m_gold, Transform3D(Basis.IDENTITY, c + Vector3(0, 7.0, 0)))
	# Water (the concept's lit fountain): a tall jet out of the top dish and
	# a ring of arcs falling back into it, looks only.
	var water := _mat(Color(0.75, 0.92, 1.0, 0.45), 0.05, 0.0, 0.6)
	water.cull_mode = BaseMaterial3D.CULL_DISABLED
	var jet := _mi("Jet", _cyl(0.5, 7.0, 0.12, 12), water, Transform3D(Basis.IDENTITY, c + Vector3(0, 9.8, 0)))
	jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(jet, g)
	for i in 8:
		var a := TAU * i / 8.0
		var d := Vector3(cos(a), 0, sin(a))
		var arc := _mi("JetArc", _cyl(0.12, 2.6, 0.05, 8), water, Transform3D(Basis(Quaternion(Vector3.UP, (d * 0.8 + Vector3.UP).normalized())), c + Vector3(0, 7.4, 0) + d * 1.0))
		arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_own(arc, g)
	_light("FountainGlow", c + Vector3(0, 3.0, 0), Color(0.6, 0.85, 1.0), 1.2, 16.0, g)
	# The rim lip: round the rim, and at both ends (short of the notch) it
	# curves in and runs down the bowl (a gold trim line), so a jump or the
	# pop at its end drops you into the basin, clear of the sculpture.
	var arc_a := notch_a + notch_half + deg_to_rad(35.0)
	var arc_b := notch_a - notch_half - deg_to_rad(35.0) + TAU
	var lip_pts: Array = []
	var head := _drop_in(c, arc_a, -1.0, R, rim_w, rim_h, run)
	head.reverse()
	lip_pts.append_array(head)
	for i in 49:
		var a := lerpf(arc_a, arc_b, float(i) / 48.0)
		lip_pts.append(c + Vector3(cos(a) * (R - 0.8), rim_h + 0.05, sin(a) * (R - 0.8)))
	var tail := _drop_in(c, arc_b, 1.0, R, rim_w, rim_h, run)
	lip_pts.append_array(tail)
	for side: Array in [head, tail]:
		_tube("RimTrim", side, 0.1, m_gold, g)
	var lip := Path3D.new()
	lip.name = "FountainRim"
	lip.set_script(load("res://scripts/stunt/stunt_rail.gd"))
	var cv := Curve3D.new()
	for p: Vector3 in lip_pts:
		cv.add_point(p)
	cv.bake_interval = 0.25
	lip.curve = cv
	lip.set("rail_id", "fountain_rim")
	lip.set("display", "FOUNTAIN RIM")
	lip.set("kind", "lip")
	_own(lip, g)
	# A bench and planters round it (off the landing slopes).
	for a: float in [deg_to_rad(60.0), deg_to_rad(100.0), deg_to_rad(330.0)]:
		var p := c + Vector3(cos(a), 0, sin(a)) * (R + 6.0)
		_planter("CourtPlanter", p, Vector3(3.0, 1.0, 3.0), g, -a)
		_bp_palm(p + Vector3.UP * 1.0, 10.0, g)
	_recovery("RecoverFountain", c + Vector3(cos(notch_a), 0, sin(notch_a)) * (R + 6.0), _yaw_to(-Vector3(cos(notch_a), 0, sin(notch_a))), g)
	_flush_topiary(g)


## The rim lip's end at angle a0 going round the way `sense` (+1: angle
## growing): it bends in off the rim (a curve leaning 35 degrees ahead of
## straight in) and runs down the bowl just above it, so its end points
## across the basin past the sculpture. Returns the points after the start.
func _drop_in(c: Vector3, a0: float, sense: float, R: float, rim_w: float, rim_h: float, run: float) -> Array:
	var p0 := Vector2(cos(a0), sin(a0)) * (R - 0.8)
	var t := Vector2(-sin(a0), cos(a0)) * sense
	var inward := -p0.normalized()
	var lean := deg_to_rad(35.0)
	var d := inward * cos(lean) + t * sin(lean)
	var ctrl := p0 + t * 3.0
	var p2 := p0 + d * 6.0
	var out: Array = []
	for i in range(1, 13):
		var u := float(i) / 12.0
		var q := p0 * (1.0 - u) * (1.0 - u) + ctrl * 2.0 * (1.0 - u) * u + p2 * u * u
		var r := q.length()
		var y := rim_h + 0.05
		if r < R - rim_w:
			var k := clampf((R - rim_w - r) / run, 0.0, 1.0)
			y = rim_h * (1.0 - k) * (1.0 - k) + 0.22
		out.append(c + Vector3(q.x, y, q.y))
	return out


func _quad(st: SurfaceTool, faces: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3, nrm: Vector3) -> void:
	for v: Vector3 in [a, b, c, a, c, d]:
		st.set_normal(nrm)
		st.set_uv(Vector2(v.x + v.z, v.y) * 0.3)
		st.add_vertex(v)
	faces.append_array(PackedVector3Array([a, b, c, a, c, d]))


# ================================================================ center court
func _center_court(g0: Node) -> void:
	var g := _group("CenterCourt", g0)
	# A curved marble quarter pipe at the atrium's east end (vert air up the
	# atrium), facing back west.
	var qp := _quarter_pipe("CourtPipe", Vector3(62, 0, 4), -PI * 0.5, 7.0, 40.0, _mat(Color(0.86, 0.82, 0.76), 0.35, 0.1), g, 85.0, 3.0, "concrete")
	_lip("CourtPipeLip", "court_pipe", "COURT PIPE LIP", qp[1], qp[2], qp[3], g)
	# Kiosks in center court (roofs as kickers), benches, planters.
	_kiosk("KioskCourtS", Vector3(20, 0, 22), -PI * 0.5, 9.0, 4.6, 2.2, Color(0.9, 0.35, 0.5), g, "EARRINGS")
	_kiosk("KioskCourtN", Vector3(68, 0, -38), PI * 0.5, 9.0, 4.6, 2.2, Color(0.35, 0.75, 0.45), g, "COOKIES")
	_bench(Vector3(46, 0, 14), 0.0, g)
	_bench(Vector3(36, 0, 18), 0.0, g)
	_cart_kicker("CartCourt", Vector3(10, 0, 32), -PI * 0.5, Color(0.85, 0.75, 0.3), g, "KITES")
	# The concept's floor: sweeping navy and yellow bands round center court
	# and down the concourse (paint: looks only).
	var navy := _mat(Color(0.14, 0.18, 0.4), 0.22, 0.1)
	var yel := _mat(Color(1.0, 0.74, 0.1), 0.28, 0.0, 0.15)
	for band: Array in [[FR + 3.6, 1.8, navy], [FR + 5.2, 0.7, yel], [FR + 6.4, 0.35, yel]]:
		var arc: Array = []
		for i in 41:
			var a := lerpf(-0.9, 4.0, float(i) / 40.0)
			arc.append(FC + Vector3(cos(a), 0, sin(a)) * float(band[0]))
		_band(arc, float(band[1]), band[2])
	for off: Array in [[0.0, 1.8, navy], [2.2, 0.7, yel]]:
		var curve: Array = []
		var x := -90.0
		while x <= 14.0:
			curve.append(Vector3(x, 0, 2.0 + 6.5 * sin(x / 22.0) + float(off[0])))
			x += 2.5
		_band(curve, float(off[1]), off[2])
	_flush_topiary(g)


## A painted band along points on the ground floor (looks only).
func _band(pts: Array, w: float, mat: Material) -> void:
	for i in pts.size() - 1:
		var p0: Vector3 = pts[i]
		var p1: Vector3 = pts[i + 1]
		var d := p1 - p0
		_part(_box(Vector3(w, 0.02, d.length() + 0.08)), mat, Transform3D(Basis.looking_at(d.normalized(), Vector3.UP), (p0 + p1) * 0.5 + Vector3.UP * 0.012))


# ================================================================ food court
## The upper east end (x 74..112): restaurant counters with rails along
## their fronts, tables under umbrellas, carts as wedges, the carousel (its
## roof's eaves a rail, K on top) reached off the table pyramid, the play
## area's ball pit (O on its shelf), the rear service door.
func _food_court(g0: Node) -> void:
	var g := _group("FoodCourt", g0)
	var y := UP
	# Back wall restaurant fronts (x 112) and the north part's west wall.
	var names := ["PIZZA", "NOODLES", "TACOS", "BURGERS", "SUBS", "SALADS", "WAFFLES", "SMOOTHIES"]
	var k := 0
	for z: float in [-74.0, -60.0, -48.0, -10.0, 4.0, 18.0, 32.0]:
		_shopfront(Vector3(BX1, y, z), Vector3(-1, 0, 0), 10.0, 5.5, names[k % names.size()], g)
		k += 1
	_wall("FoodNW", false, VX1 - 0.5, BZ0, NF, UP, ROOF, [], m_cream, g)
	_shopfronts(Vector3(VX1, y, BZ0), Vector3(VX1, y, NF), Vector3(1, 0, 0), [], g, 13.0)
	_upper_dress(Vector3(VX1, y, BZ0), Vector3(VX1, y, NF), Vector3(1, 0, 0))
	_upper_dress(Vector3(BX1, y, SF), Vector3(BX1, y, BZ0), Vector3(-1, 0, 0))
	_wall("FoodS", true, SF + 0.5, VX1, BX1, UP, ROOF, [], m_cream, g)
	_shopfronts(Vector3(BX1, y, SF), Vector3(VX1, y, SF), Vector3(0, 0, -1), [], g, 13.0)
	_upper_dress(Vector3(BX1, y, SF), Vector3(VX1, y, SF), Vector3(0, 0, -1))
	# Counters with rails (a gap for the service door at z -36..-24).
	var counter := _mat(Color(0.95, 0.9, 0.82), 0.4, 0.1)
	for r: Vector2 in [Vector2(-80, -40), Vector2(-20, 40)]:
		var cz := (r.x + r.y) * 0.5
		_solid_box("Counter", Vector3(3.5, 1.3, r.y - r.x), Transform3D(Basis.IDENTITY, Vector3(BX1 - 5.25, y + 0.65, cz)), counter, g, "wood")
		_part(_box(Vector3(3.6, 0.15, r.y - r.x)), _mat(Color(0.85, 0.3, 0.25), 0.4), Transform3D(Basis.IDENTITY, Vector3(BX1 - 5.25, y + 1.33, cz)))
		_stunt_rail("CounterRail", "counter_%d" % int(r.x), "FOOD COUNTER RAIL", [Vector3(BX1 - 7.15, y + 1.42, r.x + 0.5), Vector3(BX1 - 7.15, y + 1.42, r.y - 0.5)], g, INF, false, m_chrome, 0.1)
	_label("SERVICE", Vector3(BX1 - 0.1, y + 9.0, -30), Vector3(-1, 0, 0), 90, Color(1, 0.85, 0.3), g)
	# Tables under umbrellas (the seating area), chairs, booths.
	var cols := [Color(0.95, 0.45, 0.38), Color(1.0, 0.78, 0.3), Color(0.3, 0.68, 0.66), Color(0.98, 0.6, 0.3)]
	var pole := _mat(Color(0.9, 0.9, 0.88), 0.4, 0.5)
	k = 0
	for tx: float in [82.0, 92.0]:
		for tz: float in [12.0, 22.0, 32.0]:
			var p := Vector3(tx, y, tz)
			_solid_cyl("Table", 1.6, 0.16, p + Vector3(0, 1.36, 0), _mat(Color(0.96, 0.95, 0.92), 0.4), g)
			_solid_cyl("TableLeg", 0.18, 1.3, p + Vector3(0, 0.65, 0), m_chrome, g)
			_part(_cyl(0.8, 0.08, -1.0, 12), m_chrome, Transform3D(Basis.IDENTITY, p + Vector3(0, 0.04, 0)))
			_rod(p + Vector3(0, 1.4, 0), p + Vector3(0, 4.6, 0), 0.09, pole)
			var col: Color = cols[k % cols.size()]
			_part(_cyl(2.9, 0.9, 0.08, 10), _mat(col, 0.7), Transform3D(Basis.IDENTITY, p + Vector3(0, 4.9, 0)))
			_part(_cyl(2.92, 0.25, -1.0, 10), _mat(col.darkened(0.15), 0.7), Transform3D(Basis.IDENTITY, p + Vector3(0, 4.4, 0)))
			for i in 3:
				var a := TAU * i / 3.0 + 0.4
				var cb := Basis(Vector3.UP, -a)
				var cp := p + Vector3(cos(a) * 2.4, 0, sin(a) * 2.4)
				var cm := _mat(cols[(k + i + 1) % cols.size()], 0.6)
				_solid_box("Chair", Vector3(1.1, 0.15, 1.1), Transform3D(cb, cp + Vector3(0, 0.85, 0)), cm, g)
				_solid_box("ChairBack", Vector3(0.15, 1.1, 1.1), Transform3D(cb, cp + cb * Vector3(0.5, 1.45, 0)), cm, g)
				_solid_cyl("ChairLeg", 0.07, 0.8, cp + Vector3(0, 0.4, 0), m_chrome, g)
			k += 1
	# The table pyramid (stacked tables) up onto the carousel's roof, run
	# at from the play area to the north.
	var cc := Vector3(97, y, -4)
	_kicker("TablePyramid", Vector3(cc.x, y, -28), PI, 10.0, 6.0, 5.5, _mat(Color(0.96, 0.95, 0.92), 0.4), g, 0.0, "wood")
	for i in 4:
		_part(_box(Vector3(6.1, 0.12, 0.1)), _mat(Color(0.85, 0.3, 0.25), 0.5), Transform3D(Basis.IDENTITY, Vector3(cc.x, y + 5.5 * (i + 1) * 2.4 / 10.0 - 0.3, -28.0 + (i + 1) * 2.4)))
	# The children's carousel (static): platform, poles and horses, a
	# striped cone roof; its eaves are a rail and K sits on top.
	var r_eave := 6.8
	var eave_y := y + 6.6
	var top_y := y + 9.0
	_solid_cyl("CarouselBase", 6.5, 1.0, cc + Vector3(0, 0.5, 0), _mat(Color(0.95, 0.85, 0.6), 0.5, 0.3), g)
	_solid_cyl("CarouselCore", 1.4, eave_y - y, cc + Vector3(0, (eave_y - y) * 0.5, 0), _mat(Color(0.9, 0.3, 0.35), 0.5, 0.3), g)
	for i in 8:
		var a := TAU * i / 8.0
		var p := cc + Vector3(cos(a) * 4.6, 0, sin(a) * 4.6)
		_solid_cyl("CarouselPole", 0.18, eave_y - y - 1.0, p + Vector3(0, 1.0 + (eave_y - y - 1.0) * 0.5, 0), m_gold, g)
		_bp_cutout("bp_carousel_horse", p + Vector3(0, 1.5 + 0.5 * float(i % 2), 0), Vector3(cos(a), 0, sin(a)), 2.6, g)
	var rp := PackedVector3Array()
	var er := eave_y - y
	var tr := top_y - y
	for i in 16:
		var a := TAU * i / 16.0
		rp.append(Vector3(cos(a) * r_eave, er - 0.4, sin(a) * r_eave))
		rp.append(Vector3(cos(a) * r_eave, er, sin(a) * r_eave))
		rp.append(Vector3(cos(a) * 1.4, tr, sin(a) * 1.4))
	_hull_body("CarouselRoof", rp, Transform3D(Basis.IDENTITY, cc), _mat(Color(0.95, 0.3, 0.3), 0.5), g, "wood")
	for i in 16:
		if i % 2 == 0:
			continue
		var a := TAU * (i + 0.5) / 16.0
		var mid := Vector3(cos(a) * (r_eave + 1.4) * 0.5, (er + tr) * 0.5 + 0.06, sin(a) * (r_eave + 1.4) * 0.5)
		var dir := Vector3(cos(a) * (1.4 - r_eave), top_y - eave_y, sin(a) * (1.4 - r_eave))
		_part(_box(Vector3(2.2, 0.06, dir.length())), _mat(Color(0.98, 0.95, 0.88), 0.5), Transform3D(Basis.looking_at(dir.normalized(), Vector3.UP), cc + mid))
	_part(_cyl(0.3, 2.0, 0.05, 8), m_gold, Transform3D(Basis.IDENTITY, cc + Vector3(0, top_y - y + 1.0, 0)))
	var eave: Array = []
	for i in 33:
		var a := deg_to_rad(4.0 + 352.0 * float(i) / 32.0)
		eave.append(cc + Vector3(cos(a) * (r_eave + 0.1), eave_y - y + 0.1, sin(a) * (r_eave + 0.1)))
	_stunt_rail("CarouselRail", "carousel", "CAROUSEL ROOF", eave, g, INF, false, m_gold, 0.12)
	var bulbs: Array = []
	for i in 32:
		var a := TAU * i / 32.0
		bulbs.append(Transform3D(Basis.IDENTITY, cc + Vector3(cos(a) * (r_eave + 0.05), eave_y - y - 0.5, sin(a) * (r_eave + 0.05))))
	_scatter("CarouselBulbs", _sphere(0.15, 6), _mat(Color(1.0, 0.85, 0.5), 0.3, 0.0, 4.0), bulbs, [], g, false)
	_light("CarouselLight", cc + Vector3(0, 4.0, 0), Color(1.0, 0.8, 0.55), 1.6, 18.0, g)
	# Food carts as wedges.
	_cart_kicker("FoodCart1", Vector3(80, y, -40), -PI * 0.5, Color(0.95, 0.4, 0.3), g, "HOT DOGS")
	_cart_kicker("FoodCart2", Vector3(100, y, 6), PI, Color(0.3, 0.6, 0.9), g, "LEMONADE")
	# The play area: a padded ball pit (a solid shelf of balls, a ramp in
	# and a ramp out), O in the middle.
	var pc := Vector3(90, y, -70)
	var pad := _mat(Color(0.3, 0.6, 0.95), 0.9)
	var pad2 := _mat(Color(1.0, 0.75, 0.2), 0.9)
	_solid_box("PitShelf", Vector3(16, 0.8, 12), Transform3D(Basis.IDENTITY, pc + Vector3(0, 0.4, 0)), _mat(Color(0.95, 0.3, 0.35), 0.9), g, "carpet")
	for s: float in [-1.0, 1.0]:
		_solid_box("PitWallZ", Vector3(16.6, 1.6, 0.6), Transform3D(Basis.IDENTITY, pc + Vector3(0, 0.8, s * 6.3)), pad if s < 0.0 else pad2, g, "carpet")
		_wall("PitWallX", false, pc.x + s * 8.3, pc.z - 6.0, pc.z + 6.0, y, y + 1.6, [Vector3(pc.z - 2.5, pc.z + 2.5, 1.6)], pad2 if s < 0.0 else pad, g, 0.6, "carpet")
		_kicker("PitRamp", pc + Vector3(s * 12.6, 0, 0), PI * 0.5 if s > 0.0 else -PI * 0.5, 4.0, 5.0, 0.8, pad, g, 0.0, "carpet")
	var balls: Array = []
	var bcol: Array = []
	var bc := [Color(0.95, 0.25, 0.25), Color(1.0, 0.85, 0.2), Color(0.25, 0.55, 0.95), Color(0.3, 0.8, 0.4), Color(0.9, 0.45, 0.85)]
	for i in 420:
		var p := pc + Vector3(rng.randf_range(-7.6, 7.6), 0.72, rng.randf_range(-5.6, 5.6))
		balls.append(Transform3D(Basis.from_scale(Vector3.ONE * 0.38), p))
		bcol.append(bc[i % bc.size()])
	_scatter("PitBalls", _sphere(1.0, 8), _vertex_color_mat(0.4), balls, bcol, g)
	_label("PLAY ZONE", pc + Vector3(0, 6.0, 6.7), Vector3(0, 0, 1), 160, Color(1.0, 0.85, 0.3), g)
	_recovery("RecoverPlayArea", pc + Vector3(0, 0, 10), -PI * 0.5, g)
	# The giant soft-serve sign: a landmark over the seating.
	var sc := Vector3(100, y, 40)
	_solid_cyl("SoftServePole", 0.5, 14.0, sc + Vector3(0, 7.0, 0), m_steel, g)
	_part(_cyl(2.6, 6.0, 0.3, 16), _mat(Color(0.85, 0.6, 0.3), 0.7), Transform3D(Basis(Vector3.RIGHT, PI), sc + Vector3(0, 17.0, 0)))
	for i in 4:
		_part(_sphere(2.6 - i * 0.55, 14), _mat(Color(1.0, 0.95, 0.88), 0.5, 0.0, 0.3), Transform3D(Basis.from_scale(Vector3(1, 0.6, 1)), sc + Vector3(0, 20.2 + i * 1.5, 0)))
	_light("FoodLight1", Vector3(86, y + 10, -30), Color(1.0, 0.9, 0.75), 1.4, 34.0, g)
	_light("FoodLight2", Vector3(86, y + 10, 20), Color(1.0, 0.9, 0.75), 1.4, 34.0, g)
	_light("FoodLight3", Vector3(96, y + 10, -66), Color(1.0, 0.9, 0.75), 1.4, 30.0, g)
	_recovery("RecoverFoodCourt", Vector3(84, y, -16), -PI * 0.5, g)
	_flush_topiary(g)


# ================================================================ north store
## The north anchor store (ground, x -60..40, z -84..-46): clothing racks
## (rails), tall display shelves (laptop 2 on one: straight in through the
## middle doorway and up the stockroom pallets onto it), fitting-room
## rods, mannequin gaps, and an internal escalator back up to the store's
## upper floor (and so the north ring).
func _north_store(g0: Node) -> void:
	var g := _group("NorthStore", g0)
	var gaps := [Vector3(-56, -44, 7.0), Vector3(-38, -22, 7.0), Vector3(-2, 14, 7.0), Vector3(22, 34, 7.0)]
	var front := _mat(Color(0.95, 0.92, 0.88), 0.6)
	_wall("StoreFrontN", true, NF - 0.5, -60.0, 40.0, 0.0, UP - 1.0, gaps, front, g)
	_shopfronts(Vector3(-60, 0, NF), Vector3(40, 0, NF), Vector3(0, 0, 1), gaps, g, 9.0, 6.0, 5.0)
	_label("DEPARTMENT STORE", Vector3(-10, 9.6, NF + 0.1), Vector3(0, 0, 1), 200, Color(0.95, 0.8, 0.5), g)
	_wall("StoreWallW", false, -60.5, BZ0, NF, 0.0, UP - 1.0, [], m_cream, g)
	_wall("StoreWallE", false, 40.5, BZ0, NF, 0.0, UP - 1.0, [], m_cream, g)
	var carpet := _mat(Color(0.62, 0.55, 0.6), 0.95)
	_part(_box(Vector3(100, 0.03, 38)), carpet, Transform3D(Basis.IDENTITY, Vector3(-10, 0.015, -65)))
	# The internal escalator: up east from x -4 to 16 at z -66.
	_escalator("StoreEscalator", Vector3(16, UP, -66), Vector3(-1, 0, 0), 20.0, UP, 8.0, "store_esc", "STORE ESCALATOR HANDRAIL", g)
	for z: float in [-71.0, -61.0]:
		_balustrade("BalWell", Vector3(-5, UP, z), Vector3(16, UP, z), g)
	_balustrade("BalWellW", Vector3(-5, UP, -71), Vector3(-5, UP, -61), g)
	_label("UP", Vector3(-6.5, 3.5, -66), Vector3(-1, 0, 0), 90, Color(1, 0.9, 0.5), g)
	# Clothing racks: rails on frames over hanging clothes.
	var cloth := [Color(0.85, 0.3, 0.35), Color(0.3, 0.45, 0.8), Color(0.95, 0.8, 0.35), Color(0.35, 0.7, 0.5), Color(0.9, 0.6, 0.8)]
	var k := 0
	for r: Array in [[Vector3(-12, 0, -52), 10.0], [Vector3(-12, 0, -56.5), 10.0], [Vector3(26, 0, -54), 12.0], [Vector3(26, 0, -74), 12.0]]:
		var c: Vector3 = r[0]
		var ln: float = r[1]
		_solid_box("Rack", Vector3(ln, 1.5, 0.9), Transform3D(Basis.IDENTITY, c + Vector3(0, 0.95, 0)), _mat(cloth[k % cloth.size()], 0.9), g, "carpet")
		for s: float in [-1.0, 1.0]:
			_rod(c + Vector3(s * ln * 0.5, 0, 0), c + Vector3(s * ln * 0.5, 1.85, 0), 0.06, m_chrome)
		_stunt_rail("RackRail", "rack%d" % k, "CLOTHING RACK", [c + Vector3(-ln * 0.5, 1.88, 0), c + Vector3(ln * 0.5, 1.88, 0)], g, INF, false, m_chrome, 0.07)
		k += 1
	for p: Vector3 in [Vector3(4, 0, -52), Vector3(-42, 0, -54), Vector3(34, 0, -64)]:
		_solid_cyl("RoundRack", 1.6, 1.5, p + Vector3(0, 0.75, 0), _mat(cloth[k % cloth.size()], 0.9), g)
		_part(_cyl(1.7, 0.1, -1.0, 16), m_chrome, Transform3D(Basis.IDENTITY, p + Vector3(0, 1.6, 0)))
		k += 1
	# Tall display shelves, end on to the middle doorway (the one at x -30
	# carries laptop 2 on top).
	var shelf := _mat(Color(0.92, 0.9, 0.86), 0.6)
	var goods: Array = []
	var gcol: Array = []
	for sx: float in [-30.0, -52.0]:
		var c := Vector3(sx, 0, -72)
		var ln := 20.0
		_solid_box("DisplayShelf", Vector3(3.0, 6.0, ln), Transform3D(Basis.IDENTITY, c + Vector3(0, 3.0, 0)), shelf, g, "wood")
		var xf := Transform3D(Basis.IDENTITY, c + Vector3(0, 3.0, 0))
		for s: float in [-1.0, 1.0]:
			_edge(Vector3(s * 1.5, 3.0, -ln * 0.5), Vector3(s * 1.5, 3.0, ln * 0.5), xf, "SHELF EDGE", g)
			for row in 4:
				var z := -ln * 0.5 + 0.8
				while z < ln * 0.5 - 0.8:
					goods.append(Transform3D(Basis.from_scale(Vector3(0.4, rng.randf_range(0.5, 1.0), rng.randf_range(0.6, 1.2))), c + Vector3(s * 1.62, 0.6 + row * 1.45, z)))
					gcol.append(FUN[rng.randi() % FUN.size()])
					z += 1.4
	_scatter("Goods", _box(Vector3.ONE), _vertex_color_mat(0.6), goods, gcol, g)
	_label("ELECTRONICS", Vector3(-30, 6.8, -61.9), Vector3(0, 0, 1), 70, Color(0.3, 0.5, 0.9), g)
	# The stockroom pallets: stacked into a launch up onto that shelf.
	var wood := _tex_mat(Color(0.7, 0.55, 0.35), "planks", 0.3, 0.9)
	_kicker("PalletLaunch", Vector3(-30, 0, -47.5), 0.0, 12.0, 6.0, 5.5, wood, g, 0.0, "wood")
	for i in 3:
		_solid_box("Pallets", Vector3(3.0, 1.0 + i * 0.5, 3.0), Transform3D(Basis(Vector3.UP, 0.1 * i), Vector3(-37.5, 0.5 + i * 0.25, -50.0 - i * 3.4)), wood, g, "wood")
	_solid_box("StockroomWall", Vector3(14, UP - 1.0, 0.5), Transform3D(Basis.IDENTITY, Vector3(-53, (UP - 1.0) * 0.5, -60.5)), m_cream, g)
	_label("STOCKROOM", Vector3(-53, 8.0, -60.2), Vector3(0, 0, 1), 90, Color(0.4, 0.3, 0.2), g)
	# Fitting rooms: booths with their curtain rods as a rail.
	for i in 5:
		var x := 10.0 + i * 4.0
		_solid_box("Booth", Vector3(0.3, 3.0, 4.0), Transform3D(Basis.IDENTITY, Vector3(x, 1.5, -82)), m_cream, g)
	_solid_box("BoothBack", Vector3(16.3, 3.0, 0.3), Transform3D(Basis.IDENTITY, Vector3(18, 1.5, -83.8)), m_cream, g)
	_stunt_rail("FittingRod", "fitting", "FITTING ROOM ROD", [Vector3(10, 3.1, -80.1), Vector3(26, 3.1, -80.1)], g, INF, false, m_chrome, 0.07)
	for i in 4:
		_part(_box(Vector3(3.6, 2.4, 0.08)), _mat(FUN[i % FUN.size()], 0.9), Transform3D(Basis.IDENTITY, Vector3(12 + i * 4.0, 1.7, -80.0)))
	# Mannequins in a row with gaps to thread.
	for i in 7:
		if i == 2 or i == 4:
			continue
		var p := Vector3(-4.0 + i * 3.0, 0, -77)
		_solid_cyl("Mannequin", 0.4, 3.0, p + Vector3(0, 1.5, 0), _mat(Color(0.95, 0.92, 0.88), 0.4), g)
		_part(_sphere(0.45, 10), _mat(Color(0.95, 0.92, 0.88), 0.4), Transform3D(Basis.IDENTITY, p + Vector3(0, 3.4, 0)))
		_part(_box(Vector3(1.4, 1.2, 0.6)), _mat(cloth[i % cloth.size()], 0.8), Transform3D(Basis.IDENTITY, p + Vector3(0, 2.4, 0)))
	# The upper floor of the store: racks round the escalator's top.
	_solid_box("UpRack", Vector3(12, 1.5, 0.9), Transform3D(Basis.IDENTITY, Vector3(32, UP + 0.95, -76)), _mat(cloth[1], 0.9), g, "carpet")
	_stunt_rail("UpRackRail", "uprack", "CLOTHING RACK", [Vector3(26, UP + 1.88, -76), Vector3(38, UP + 1.88, -76)], g, INF, false, m_chrome, 0.07)
	_solid_box("UpRack2", Vector3(0.9, 1.5, 10), Transform3D(Basis.IDENTITY, Vector3(0, UP + 0.95, -54)), _mat(cloth[3], 0.9), g, "carpet")
	_solid_box("StoreUpCeiling", Vector3(56, 1.0, 38), Transform3D(Basis.IDENTITY, Vector3(18, 30.5, -65)), m_ceiling, g)
	_ceiling_lights(-10, BZ0, 46, NF, 29.9, g, 14.0, 3, 1.3, 26.0)
	# Wall displays, department signs, carpet zones.
	var clothes := [Color(0.85, 0.3, 0.35), Color(0.3, 0.45, 0.8), Color(0.95, 0.8, 0.35), Color(0.35, 0.7, 0.5), Color(0.9, 0.6, 0.8), Color(0.95, 0.95, 0.92), Color(0.2, 0.2, 0.25)]
	_wall_shelf("BackShelf", Vector3(-44, 0, BZ0), Vector3(8, 0, BZ0), Vector3(0, 0, 1), 4.0, g, 1.4, clothes)
	_wall_shelf("EastShelf", Vector3(40, 0, -82), Vector3(40, 0, -48), Vector3(-1, 0, 0), 4.0, g, 1.4, clothes)
	_wall_shelf("WestShelf", Vector3(-60, 0, -48), Vector3(-60, 0, -59), Vector3(1, 0, 0), 4.0, g)
	_wall_shelf("FrontShelf", Vector3(-20, 0, NF - 1.0), Vector3(-4, 0, NF - 1.0), Vector3(0, 0, -1), 3.0, g, 1.0, clothes)
	_hanging_sign("WOMEN", Vector3(-12, 9.0, -60), Vector3(0, 0, 1), Color(0.85, 0.3, 0.45), g)
	_hanging_sign("MEN", Vector3(26, 9.0, -62), Vector3(0, 0, 1), Color(0.25, 0.4, 0.7), g)
	_hanging_sign("KIDS", Vector3(0, 9.0, -78), Vector3(0, 0, 1), Color(0.95, 0.65, 0.2), g)
	_hanging_sign("ELECTRONICS", Vector3(-41, 9.0, -64), Vector3(1, 0, 0), Color(0.2, 0.55, 0.6), g)
	for r: Array in [[Vector3(-12, 0.02, -55), Vector3(16, 1, 10), Color(0.8, 0.55, 0.6)], [Vector3(26, 0.02, -64), Vector3(16, 1, 26), Color(0.5, 0.58, 0.72)], [Vector3(4, 0.02, -78), Vector3(26, 1, 8), Color(0.85, 0.75, 0.5)]]:
		_part(_box(Vector3((r[1] as Vector3).x, 0.02, (r[1] as Vector3).z)), _mat(r[2], 0.95), Transform3D(Basis.IDENTITY, r[0]))
	for p: Vector3 in [Vector3(14, 0, -60), Vector3(34, 0, -54), Vector3(20, 0, -66)]:
		_solid_cyl("RoundRack", 1.6, 1.5, p + Vector3(0, 0.75, 0), _mat(clothes[int(absf(p.x)) % clothes.size()], 0.9), g)
		_part(_cyl(1.7, 0.1, -1.0, 16), m_chrome, Transform3D(Basis.IDENTITY, p + Vector3(0, 1.6, 0)))
	_flush_goods(g)
	_recovery("RecoverNorthStore", Vector3(-12, 0, -64), -PI * 0.5, g)


# ================================================================ south store
## The south anchor store (ground, x -40..60, z 44..80): furniture ramps,
## toy-display rails, the garden centre's planters; service doors east to
## the dock.
func _south_store(g0: Node) -> void:
	var g := _group("SouthStore", g0)
	var gaps := [Vector3(-34, -18, 7.0), Vector3(2, 18, 7.0), Vector3(34, 50, 7.0)]
	_wall("StoreFrontS", true, SF + 0.5, -40.0, 60.0, 0.0, UP - 1.0, gaps, _mat(Color(0.95, 0.92, 0.88), 0.6), g)
	_shopfronts(Vector3(60, 0, SF), Vector3(-40, 0, SF), Vector3(0, 0, -1), gaps, g, 9.0, 6.0, 5.0)
	_label("HOME & GARDEN", Vector3(10, 9.6, SF - 0.1), Vector3(0, 0, -1), 200, Color(0.95, 0.8, 0.5), g)
	_wall("SStoreW", false, -40.5, SF, BZ1, 0.0, UP - 1.0, [], m_cream, g)
	_wall("SStoreE", false, 60.5, SF, BZ1, 0.0, UP - 1.0, [Vector3(56, 68, 7.0)], m_cream, g)
	_label("STAFF ONLY", Vector3(60.0 - 0.1, 8.2, 62), Vector3(-1, 0, 0), 70, Color(1, 0.85, 0.3), g)
	_part(_box(Vector3(100, 0.03, 36)), _mat(Color(0.75, 0.68, 0.55), 0.9), Transform3D(Basis.IDENTITY, Vector3(10, 0.015, 62)))
	# Furniture: sofas as kickers, a bed as a table, dressers.
	var sofa := _mat(Color(0.35, 0.55, 0.62), 0.9)
	_kicker("SofaRamp1", Vector3(-30, 0, 52), PI, 6.0, 7.0, 2.0, sofa, g, 2.5, "carpet")
	_kicker("SofaRamp2", Vector3(-14, 0, 74), 0.0, 6.0, 7.0, 2.0, _mat(Color(0.75, 0.35, 0.3), 0.9), g, 2.5, "carpet")
	_kicker("BedRamp", Vector3(4, 0, 50), PI, 5.0, 8.0, 2.2, _mat(Color(0.95, 0.92, 0.85), 0.8), g, 9.0, "carpet")
	_solid_box("Headboard", Vector3(8.4, 4.0, 0.6), Transform3D(Basis.IDENTITY, Vector3(4, 2.0, 64.3)), m_wood, g, "wood")
	for s2: float in [-1.0, 1.0]:
		_part(_box(Vector3(2.6, 0.6, 1.6)), _mat(Color(0.98, 0.98, 0.95), 0.8), Transform3D(Basis.IDENTITY, Vector3(4 + s2 * 2.0, 2.5, 62.8)))
	_part(_box(Vector3(8.1, 0.12, 6.0)), _mat(Color(0.5, 0.6, 0.8), 0.9), Transform3D(Basis.IDENTITY, Vector3(4, 2.26, 58.5)))
	var home := [Color(0.85, 0.75, 0.6), Color(0.45, 0.6, 0.65), Color(0.9, 0.5, 0.4), Color(0.95, 0.92, 0.85), Color(0.6, 0.45, 0.35), Color(0.4, 0.55, 0.4)]
	_wall_shelf("HomeShelf", Vector3(-38, 0, BZ1), Vector3(20, 0, BZ1), Vector3(0, 0, -1), 4.0, g, 1.4, home)
	_wall_shelf("HomeShelfW", Vector3(-40, 0, 76), Vector3(-40, 0, 48), Vector3(1, 0, 0), 4.0, g, 1.4, home)
	# Rugs, armchairs and floor lamps round the sofas.
	for r: Array in [[Vector3(-30, 0.03, 56), Vector3(11, 1, 9), Color(0.75, 0.45, 0.4)], [Vector3(-14, 0.03, 70), Vector3(11, 1, 9), Color(0.4, 0.55, 0.7)], [Vector3(4, 0.03, 57), Vector3(12, 1, 16), Color(0.85, 0.8, 0.65)]]:
		_part(_box(Vector3((r[1] as Vector3).x, 0.02, (r[1] as Vector3).z)), _mat(r[2], 0.95), Transform3D(Basis.IDENTITY, r[0]))
	for p: Vector3 in [Vector3(-36, 0, 56), Vector3(-24, 0, 56), Vector3(-20, 0, 72), Vector3(-8, 0, 72)]:
		_solid_box("Armchair", Vector3(2.4, 1.2, 2.4), Transform3D(Basis.IDENTITY, p + Vector3(0, 0.6, 0)), sofa, g, "carpet")
		_solid_box("ArmchairBack", Vector3(2.4, 1.4, 0.5), Transform3D(Basis.IDENTITY, p + Vector3(0, 1.3, 1.0 if p.z < 64.0 else -1.0)), sofa, g, "carpet")
	for p: Vector3 in [Vector3(-38, 0, 64), Vector3(-2, 0, 74), Vector3(12, 0, 48)]:
		_solid_cyl("FloorLamp", 0.12, 4.0, p + Vector3(0, 2.0, 0), m_gold, g)
		_part(_cyl(0.5, 0.9, 0.8, 12), _mat(Color(1.0, 0.92, 0.75), 0.5, 0.0, 1.4), Transform3D(Basis.IDENTITY, p + Vector3(0, 4.3, 0)))
	_hanging_sign("LIVING", Vector3(-24, 9.0, 62), Vector3(0, 0, -1), Color(0.45, 0.6, 0.65), g)
	_hanging_sign("BEDS", Vector3(4, 9.0, 56), Vector3(0, 0, -1), Color(0.6, 0.45, 0.35), g)
	_hanging_sign("TOYS", Vector3(-14, 9.0, 58), Vector3(0, 0, -1), Color(0.95, 0.65, 0.2), g)
	_hanging_sign("GARDEN", Vector3(40, 9.0, 52), Vector3(0, 0, -1), Color(0.35, 0.6, 0.35), g)
	# Potted plants along the garden centre's back wall.
	var pots: Array = []
	var leaves: Array = []
	for i in 16:
		var p := Vector3(23.0 + i * 2.2, 0, 78.5)
		pots.append(Transform3D(Basis.IDENTITY, p + Vector3(0, 1.5, 0)))
		leaves.append(Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.8, 1.2)), p + Vector3(0, 2.7, 0)))
	_scatter("Pots", _cyl(0.7, 1.0, 0.9, 12), _mat(Color(0.75, 0.42, 0.3), 0.8), pots, [], g)
	_scatter("PotPlants", _sphere(1.0, 10), m_leaf, leaves, [], g)
	_solid_box("PotShelf", Vector3(36, 1.0, 2.0), Transform3D(Basis.IDENTITY, Vector3(40, 0.5, 79.0)), m_wood, g, "wood")
	_flush_goods(g)
	# The toy display: a long shelf with its top edge a rail, toys on its
	# faces.
	_solid_box("ToyShelf", Vector3(24, 2.0, 2.0), Transform3D(Basis.IDENTITY, Vector3(-14, 1.0, 62)), _mat(Color(0.95, 0.85, 0.3), 0.5), g, "wood")
	_stunt_rail("ToyRail", "toys", "TOY DISPLAY RAIL", [Vector3(-25.6, 2.15, 62), Vector3(-2.4, 2.15, 62)], g, INF, false, m_chrome, 0.09)
	var toys: Array = []
	var tcol: Array = []
	for i in 22:
		for s: float in [-1.0, 1.0]:
			toys.append(Transform3D(Basis.from_scale(Vector3(0.6, rng.randf_range(0.4, 0.8), 0.3)), Vector3(-24.5 + i, 1.2, 62.0 + s * 1.12)))
			tcol.append(FUN[(i + int(s)) % FUN.size()])
	_scatter("Toys", _box(Vector3.ONE), _vertex_color_mat(0.5), toys, tcol, g)
	# The garden centre: raised planters with rims to grind.
	for r: Array in [[Vector3(34, 0, 58), 16.0], [Vector3(34, 0, 72), 16.0]]:
		var c: Vector3 = r[0]
		var ln: float = r[1]
		_planter("GardenBed", c, Vector3(ln, 1.2, 4.0), g)
		_stunt_rail("GardenRim", "garden%d" % int(c.z), "GARDEN PLANTER RIM", [c + Vector3(-ln * 0.5 + 0.3, 1.3, -1.8), c + Vector3(ln * 0.5 - 0.3, 1.3, -1.8)], g, INF, false, _mat(Color(0.85, 0.82, 0.76), 0.3), 0.1)
	_kicker("GardenKicker", Vector3(52, 0, 66), PI * 0.5, 6.0, 5.0, 1.6, _mat(Color(0.4, 0.6, 0.3), 0.9), g, 0.0, "wood")
	_label("GARDEN CENTRE", Vector3(34, 6, BZ1 - 0.1), Vector3(0, 0, -1), 120, Color(0.3, 0.6, 0.3), g)
	_recovery("RecoverSouthStore", Vector3(26, 0, 50), -PI * 0.5, g)
	_flush_topiary(g)


# ================================================================ dock
## The service dock (ground, x 60..126, z 44..80): a raised loading bay,
## crates, the security office (laptop 1); the loading corridor south to
## the garage, the service corridor ramp down from the food court.
func _dock(g0: Node) -> void:
	var g := _group("Dock", g0)
	var conc := m_concrete
	_wall("DockWallN", true, SF + 0.5, 60.0, BX1, 0.0, UP - 1.0, [], m_cream, g)
	_shopfronts(Vector3(BX1, 0, SF), Vector3(60, 0, SF), Vector3(0, 0, -1), [], g, 16.0)
	_solid_box("DockCeilingE", Vector3(16, 1.0, BZ1 - SF + 2.0), Transform3D(Basis.IDENTITY, Vector3(119, UP - 0.5, (SF + BZ1) * 0.5)), m_ceiling, g)
	_wall("DockWallE", false, 127.0, SF - 8.0, BZ1 + 2.0, 0.0, UP, [], m_cplain, g, 2.0)
	# Boxes on pallets, a forklift, hazard paint.
	var boxes: Array = []
	var bcol: Array = []
	for i in 7:
		var bp: Vector3 = Vector3(64.0 + i * 5.5, 0, 46.5) if i < 4 else [Vector3(66, 1.6, 76), Vector3(73, 1.6, 76), Vector3(98, 0, 72)][i - 4]
		_solid_box("Pallet", Vector3(3.2, 0.5, 3.2), Transform3D(Basis.IDENTITY, bp + Vector3(0, 0.25, 0)), m_wood, g, "wood")
		for k in 3 + i % 2:
			boxes.append(Transform3D(Basis.from_scale(Vector3(1.4, 1.1, 1.4)), bp + Vector3((k % 2) * 1.5 - 0.75, 1.05 + float(k / 2) * 1.1, (k % 3) * 0.9 - 0.9)))
			bcol.append(Color(0.75, 0.6, 0.4) * rng.randf_range(0.85, 1.05))
	_scatter("Boxes", _box(Vector3.ONE), _vertex_color_mat(0.9), boxes, bcol, g)
	var fl := Vector3(108, 0, 52)
	_solid_box("ForkliftBody", Vector3(3.0, 2.4, 4.6), Transform3D(Basis.IDENTITY, fl + Vector3(0, 1.4, 0)), _mat(Color(1.0, 0.7, 0.1), 0.5, 0.3), g, "metal")
	_solid_box("ForkliftMast", Vector3(2.4, 5.0, 0.4), Transform3D(Basis.IDENTITY, fl + Vector3(0, 2.5, -2.6)), m_dark, g, "metal")
	_part(_box(Vector3(2.0, 0.15, 2.6)), m_dark, Transform3D(Basis.IDENTITY, fl + Vector3(0, 0.3, -4.0)))
	_part(_box(Vector3(2.8, 0.2, 2.8)), m_dark, Transform3D(Basis.IDENTITY, fl + Vector3(0, 4.3, 0.4)))
	for z: float in [58.0, 64.0]:
		_part(_box(Vector3(30, 0.03, 0.5)), _mat(Color(1.0, 0.8, 0.1), 0.6), Transform3D(Basis.IDENTITY, Vector3(92, 0.04, z)))
	# The loading bay: a raised dock along the south wall, roll-up doors.
	_solid_box("LoadingBay", Vector3(16, 1.6, 10), Transform3D(Basis.IDENTITY, Vector3(70, 0.8, 75)), conc, g, "concrete")
	_kicker("BayRamp", Vector3(70, 0, 62), PI, 8.0, 8.0, 1.6, _mat(Color(0.55, 0.55, 0.52), 0.6, 0.5), g, 0.0, "metal")
	for x: float in [65.0, 75.0]:
		_part(_box(Vector3(7, 7, 0.2)), _mat(Color(0.7, 0.72, 0.75), 0.5, 0.6), Transform3D(Basis.IDENTITY, Vector3(x, 5.1, BZ1 - 0.15)))
	var bxf := Transform3D(Basis.IDENTITY, Vector3(70, 0.8, 75))
	_edge(Vector3(-8, 0.8, -5), Vector3(8, 0.8, -5), bxf, "LEDGE", g)
	var stripes := _mat(Color(1.0, 0.8, 0.1), 0.6)
	_part(_box(Vector3(16, 0.05, 0.4)), stripes, Transform3D(Basis.IDENTITY, Vector3(70, 1.62, 70.3)))
	# Crates and pallets.
	_container("CrateA", Vector3(96, 2.0, 52), 0.0, Vector3(8, 4, 5), Color(0.75, 0.55, 0.3), g)
	_container("CrateB", Vector3(96, 6.0, 52), 0.0, Vector3(8, 4, 5), Color(0.3, 0.5, 0.75), g)
	_kicker("CrateRamp", Vector3(80, 0, 52), -PI * 0.5, 12.0, 5.0, 4.0, _mat(Color(0.6, 0.6, 0.58), 0.6, 0.4), g, 0.0, "metal")
	# The security office (x 104..124, z 64..78; door on its north side).
	var off := _mat(Color(0.75, 0.78, 0.82), 0.7)
	_wall("OfficeN", true, 64.0, 102.0, 126.0, 0.0, 6.0, [Vector3(106, 114, 4.5)], off, g, 0.5)
	_wall("OfficeW", false, 102.0, 64.0, 80.0, 0.0, 6.0, [], off, g, 0.5)
	_solid_box("OfficeRoof", Vector3(24.5, 0.5, 16.5), Transform3D(Basis.IDENTITY, Vector3(114, 6.25, 72)), off, g)
	_solid_box("Desk", Vector3(6, 1.2, 2.2), Transform3D(Basis.IDENTITY, Vector3(110, 0.6, 74.5)), _mat(Color(0.45, 0.3, 0.18), 0.8), g, "wood")
	_solid_box("DeskChair", Vector3(1.4, 1.0, 1.4), Transform3D(Basis.IDENTITY, Vector3(110, 0.5, 77.2)), m_dark, g)
	for i in 3:
		_part(_box(Vector3(1.6, 1.1, 0.15)), _mat(Color(0.3, 0.8, 0.6), 0.3, 0.0, 2.0), Transform3D(Basis.IDENTITY, Vector3(120 + (i - 1) * 1.8, 3.5, 78.6)))
	_part(_box(Vector3(6, 3.0, 0.2)), m_dark, Transform3D(Basis.IDENTITY, Vector3(120, 3.5, 78.8)))
	_label("SECURITY", Vector3(110, 5.0, 63.7), Vector3(0, 0, -1), 90, Color(0.2, 0.3, 0.6), g)
	_light("OfficeLamp", Vector3(114, 5.0, 72), Color(1.0, 0.85, 0.6), 1.4, 12.0, g)
	# The loading corridor south to the garage (x 80..96, z 80..96).
	for x: float in [79.5, 96.5]:
		_solid_box("LoadingWall", Vector3(1.0, 11.0, GZ0 - BZ1 + 2.0), Transform3D(Basis.IDENTITY, Vector3(x, 5.5, (BZ1 + GZ0) * 0.5)), m_cplain, g)
	_solid_box("LoadingCeiling", Vector3(18, 1.0, GZ0 - BZ1 + 2.0), Transform3D(Basis.IDENTITY, Vector3(88, 10.5, (BZ1 + GZ0) * 0.5)), m_cplain, g)
	_light("LoadingLight", Vector3(88, 8.5, 88), Color(0.9, 0.95, 1.0), 1.4, 16.0, g)
	_label("PARKING", Vector3(88, 7.5, BZ1 - 0.2), Vector3(0, 0, -1), 120, Color(1, 0.85, 0.3), g)
	_light("DockLight1", Vector3(76, 10, 60), Color(0.9, 0.95, 1.0), 1.4, 26.0, g)
	# (Oct 11, the concept's dock) Hazard paint on the bay's edge, chevron
	# boards and red-and-white barriers along the east wall, yellow bollards
	# by the roll-up doors.
	_part(_box(Vector3(16.04, 0.5, 0.06)), _bp_surface("hazard", 1.2), Transform3D(Basis.IDENTITY, Vector3(70, 1.3, 69.97)))
	for z: float in [52.0, 70.0]:
		_bp_cutout("bp_chevron_sign", Vector3(125.9, 1.5, z), Vector3(-1, 0, 0), 2.4, g, false, 0.5)
	_bp_barrier_line("DockBarriers", Vector3(124.8, 0, 56), Vector3(124.8, 0, 66), g)
	for x: float in [61.0, 79.0]:
		_solid_cyl("Bollard", 0.35, 1.6, Vector3(x, 0.8, 79.0), _bp_surface("paint_yellow", 1.0, -1.0, false), g)
	_light("DockLight2", Vector3(104, 10, 52), Color(0.9, 0.95, 1.0), 1.4, 26.0, g)
	_recovery("RecoverDock", Vector3(86, 0, 66), PI, g)


# ================================================================ service corridor
## The food court's rear service corridor: out the door at x 112 and down a
## long ramp (z -24 -> 36) to the dock.
func _service_corridor(g0: Node) -> void:
	var g := _group("ServiceCorridor", g0)
	var conc := m_concrete
	# (Oct 11: both are 13 wide from x 113, inside the east wall (112..114):
	# at 14 wide from 112 their west faces lay in the wall's inner face and
	# z-fought with it - Rauel's grainy wedge between the shop fronts.)
	_solid_box("CorridorTop", Vector3(13, UP, 16), Transform3D(Basis.IDENTITY, Vector3(119.5, UP * 0.5, -32)), conc, g, "concrete")
	_kicker("CorridorRamp", Vector3(119.5, 0, 36), 0.0, 60.0, 13.0, UP, conc, g, 0.0, "concrete")
	_wall("CorridorE", false, 127.0, -42.0, SF, 0.0, 25.0, [], m_cplain, g, 2.0)
	_solid_box("CorridorN", Vector3(16, 25.0, 2.0), Transform3D(Basis.IDENTITY, Vector3(119, 12.5, -41)), m_cplain, g)
	_solid_box("CorridorCeiling", Vector3(16, 1.0, SF + 42.0), Transform3D(Basis.IDENTITY, Vector3(119, 24.5, (SF - 42.0) * 0.5)), m_cplain, g)
	_solid_box("CorridorHead", Vector3(16, 11.0, 1.0), Transform3D(Basis.IDENTITY, Vector3(119, 18.5, SF + 0.5)), m_cplain, g)
	for z: float in [-30.0, -10.0, 10.0, 30.0]:
		_part(_box(Vector3(0.2, 3.0, 6.0)), _mat(Color(0.25, 0.45, 0.7), 0.6), Transform3D(Basis.IDENTITY, Vector3(125.9, UP * (36.0 - clampf(z, -24.0, 36.0)) / 60.0 + 4.0, z)))
	var stripes := _mat(Color(1.0, 0.8, 0.1), 0.6)
	for z: float in [-20.0, 0.0, 20.0]:
		_light("CorridorLight", Vector3(119, 22, z), Color(0.9, 0.95, 1.0), 1.3, 20.0, g)
	_part(_box(Vector3(0.3, 0.05, 60)), stripes, Transform3D(Basis(Vector3.RIGHT, atan2(UP, 60.0)), Vector3(113.6, UP * 0.5 + 0.05, 6)))
	_part(_box(Vector3(0.3, 0.05, 60)), stripes, Transform3D(Basis(Vector3.RIGHT, atan2(UP, 60.0)), Vector3(125, UP * 0.5 + 0.05, 6)))
	_label("DOCK", Vector3(126, 18, -26), Vector3(-1, 0, 0), 100, Color(1, 0.85, 0.3), g)


# ================================================================ south ring
## The south ring: the balcony gap (x 0..12, z 28..38: jump it off the kicker,
## or take the narrow strip along the shops), the covered walkway to the
## garage (x -40..-24).
func _south_ring(g0: Node) -> void:
	var g := _group("SouthRing", g0)
	_wall("FrontSU1", true, SF + 0.5, BX0, -40.0, UP, ROOF, [], m_cream, g)
	_shopfronts(Vector3(BX0, UP, SF), Vector3(-40, UP, SF), Vector3(0, 0, -1), [], g, 15.0)
	_upper_dress(Vector3(BX0, UP, SF), Vector3(-40, UP, SF), Vector3(0, 0, -1))
	_wall("FrontSU2", true, SF + 0.5, -24.0, VX1, UP, ROOF, [], m_cream, g)
	_shopfronts(Vector3(-24, UP, SF), Vector3(VX1, UP, SF), Vector3(0, 0, -1), [], g, 15.0)
	_upper_dress(Vector3(-24, UP, SF), Vector3(VX1, UP, SF), Vector3(0, 0, -1))
	# The gap: a kicker before it, glass along its back edge.
	_balustrade("BalGapS", Vector3(0, UP, 38.3), Vector3(12, UP, 38.3), g)
	_kicker("GapKicker", Vector3(-12, UP, 33), -PI * 0.5, 9.0, 8.0, 2.0, _mat(Color(0.95, 0.55, 0.2), 0.6), g, 0.0, "wood")
	_stunt_rail("BalconyRailS", "balcony_s", "BALCONY RAIL", [Vector3(VX0 + 1.0, UP + 1.22, VZ + 0.3), Vector3(-0.6, UP + 1.22, VZ + 0.3)], g, INF, false, m_chrome, 0.11)
	_stunt_rail("BalconyRailS2", "balcony_s2", "BALCONY RAIL", [Vector3(12.6, UP + 1.22, VZ + 0.3), Vector3(VX1 - 1.0, UP + 1.22, VZ + 0.3)], g, INF, false, m_chrome, 0.11)
	for p: Vector3 in [Vector3(-70, UP, 40), Vector3(30, UP, 40), Vector3(56, UP, 40)]:
		_planter("RingPlanterS", p, Vector3(6, 1.0, 2.2), g)
	_kiosk("KioskS1", Vector3(-60, UP, 34), PI * 0.5, 8.0, 4.6, 2.0, Color(0.55, 0.4, 0.85), g, "BALLOONS")
	_light("RingLightS1", Vector3(-50, UP + 8, 36), Color(1.0, 0.9, 0.75), 1.2, 30.0, g)
	_light("RingLightS2", Vector3(30, UP + 8, 36), Color(1.0, 0.9, 0.75), 1.2, 30.0, g)
	# The covered walkway: a corridor through the shops and a glass bridge
	# over the service road to the garage's upper deck.
	_wall("WalkW", false, -40.5, SF, BZ1, UP, ROOF, [], m_cream, g)
	_wall("WalkE", false, -23.5, SF, BZ1, UP, ROOF, [], m_cream, g)
	_solid_box("WalkCeiling", Vector3(16, 1.0, BZ1 - SF), Transform3D(Basis.IDENTITY, Vector3(-32, 24.5, (SF + BZ1) * 0.5)), m_ceiling, g)
	_solid_box("WalkHeader", Vector3(16, ROOF - 24.0, 1.0), Transform3D(Basis.IDENTITY, Vector3(-32, (24.0 + ROOF) * 0.5, SF + 0.5)), m_cream, g)
	_solid_box("WalkWallSBelow", Vector3(16, UP, 2.0), Transform3D(Basis.IDENTITY, Vector3(-32, UP * 0.5, BZ1 + 1.0)), m_cream, g)
	_solid_box("WalkWallSAbove", Vector3(16, ROOF + 1.0 - 24.0, 2.0), Transform3D(Basis.IDENTITY, Vector3(-32, (24.0 + ROOF + 1.0) * 0.5, BZ1 + 1.0)), m_cream, g)
	_label("PARKING", Vector3(-32, 21.5, SF + 1.1), Vector3(0, 0, -1), 150, Color(1, 0.85, 0.3), g)
	_shopfronts(Vector3(-40, UP, SF + 2.0), Vector3(-40, UP, BZ1 - 2.0), Vector3(1, 0, 0), [], g, 12.0, 8.0, 5.0)
	_shopfronts(Vector3(-24, UP, BZ1 - 2.0), Vector3(-24, UP, SF + 2.0), Vector3(-1, 0, 0), [], g, 12.0, 8.0, 5.0)
	_light("WalkLight", Vector3(-32, 22, 62), Color(1.0, 0.92, 0.8), 1.3, 22.0, g)
	# The bridge.
	_solid_box("BridgeFloor", Vector3(16, 1.0, GZ0 - BZ1 + 4.0), Transform3D(Basis.IDENTITY, Vector3(-32, UP - 0.5, (BZ1 + GZ0) * 0.5)), m_tile, g, "tile")
	for x: float in [-40.3, -23.7]:
		_solid_box("BridgeGlass", Vector3(0.3, 10.0, GZ0 - BZ1 + 2.0), Transform3D(Basis.IDENTITY, Vector3(x, UP + 5.0, (BZ1 + GZ0) * 0.5)), m_glass, g, "glass")
		_part(_box(Vector3(0.5, 0.5, GZ0 - BZ1 + 2.0)), m_steel, Transform3D(Basis.IDENTITY, Vector3(x, UP + 10.0, (BZ1 + GZ0) * 0.5)))
	_solid_box("BridgeRoof", Vector3(17, 0.6, GZ0 - BZ1 + 2.0), Transform3D(Basis.IDENTITY, Vector3(-32, UP + 10.3, (BZ1 + GZ0) * 0.5)), _mat(Color(0.75, 0.88, 0.95, 0.35), 0.05, 0.2), g)
	_recovery("RecoverSouthRing", Vector3(-50, UP, 36), PI * 0.5, g)


# ================================================================ west ring
func _west_ring(g0: Node) -> void:
	var g := _group("WestRing", g0)
	_shopfronts(Vector3(BX0, UP, SF - 2.0), Vector3(BX0, UP, -8), Vector3(1, 0, 0), [], g, 14.0)
	_upper_dress(Vector3(BX0, UP, SF), Vector3(BX0, UP, -VZ), Vector3(1, 0, 0))
	_kicker("WestRamp", Vector3((BX0 + VX0) * 0.5, UP, -8), 0.0, 20.0, VX0 - BX0, BAL - UP, m_tile, g, 0.0, "tile")
	_stunt_rail("BalconyRailW", "balcony_w", "BALCONY RAIL", [Vector3(VX0 - 0.3, UP + 1.22, VZ - 1.0), Vector3(VX0 - 0.3, UP + 1.22, -7.4), Vector3(VX0 - 0.3, UP + (BAL - UP) * 19.0 / 20.0 + 1.22, -VZ + 1.0)], g, INF, false, m_chrome, 0.11)
	_planter("WestPlanter", Vector3(-106, UP, 12), Vector3(2.2, 1.0, 8), g)
	_light("RingLightW", Vector3(-102, UP + 8, 16), Color(1.0, 0.9, 0.75), 1.2, 30.0, g)
	_flush_topiary(g)


# ================================================================ garage
## The parking garage: two decks (0 and 14, roof at 28) and a ramp between.
## The garage line (lower deck, heading west along z 112): speed bump ->
## roll -> the SUV's roof rails -> jump -> the cart corral rail -> concrete.
## The maintenance cart (E in its open hatch) and the car with its window
## open (laptop 3).
func _garage(g0: Node) -> void:
	var g := _group("Garage", g0)
	var conc := m_cplain
	var y1 := UP
	# The upper deck (a hole for the ramp: x 8..62, z 148..166).
	for r: Rect2 in [Rect2(GX0, GZ0, GX1 - GX0, 148 - GZ0), Rect2(GX0, 148, 8 - GX0, GZ1 - 148), Rect2(62, 148, GX1 - 62, GZ1 - 148), Rect2(8, 166, 54, GZ1 - 166)]:
		_deck("GarageDeck", r.position.x, r.position.y, r.end.x, r.end.y, y1, g, conc, "concrete", false)
		_part(_box(Vector3(r.size.x, 0.02, r.size.y)), m_concrete, Transform3D(Basis.IDENTITY, Vector3(r.get_center().x, y1 + 0.01, r.get_center().y)))
	_solid_box("GarageRoof", Vector3(GX1 - GX0 + 2.0, 1.0, GZ1 - GZ0 + 2.0), Transform3D(Basis.IDENTITY, Vector3((GX0 + GX1) * 0.5, GROOF + 0.5, (GZ0 + GZ1) * 0.5)), conc, g)
	_kicker("GarageRamp", Vector3(60, 0, 157), PI * 0.5, 52.0, 14.0, y1, m_concrete, g, 0.0, "concrete")
	for z: float in [148.3, 165.7]:
		_balustrade("RampParapet", Vector3(8, y1, z), Vector3(62, y1, z), g, 1.2)
	_balustrade("RampParapetE", Vector3(62.3, y1, 148), Vector3(62.3, y1, 166), g, 1.2)
	# The walls: a solid parapet with a mesh screen over it to the next slab
	# on every side (light and the sky come through, cars don't).
	var mesh := _mat(Color(0.5, 0.55, 0.58, 0.3), 0.5, 0.6)
	mesh.cull_mode = BaseMaterial3D.CULL_DISABLED
	for lvl: Array in [[0.0, y1 - 1.0], [y1, GROOF]]:
		var a: float = lvl[0]
		var b: float = lvl[1]
		var sides := [[true, GZ1 + 0.5, GX0, GX1], [false, GX0 - 0.5, GZ0, GZ1], [false, GX1 + 0.5, GZ0, GZ1], [true, GZ0 - 0.5, GX0, GX1]]
		for sd: Array in sides:
			var gaps: Array = []
			if bool(sd[0]) and float(sd[1]) < GZ0:
				gaps = [Vector3(80, 96, 10.0)] if a < 1.0 else [Vector3(-40, -24, 10.0)]
			_wall("Parapet", bool(sd[0]), float(sd[1]), float(sd[2]), float(sd[3]), a, a + 1.2, gaps, conc, g, 1.0, "concrete")
			var mgaps: Array = []
			for gp: Vector3 in gaps:
				mgaps.append(Vector3(gp.x, gp.y, 99.0))
			_wall("Screen", bool(sd[0]), float(sd[1]), float(sd[2]), float(sd[3]), a + 1.2, b, mgaps, mesh, g, 0.2)
			if not mgaps.is_empty():
				var gp0: Vector3 = gaps[0]
				_solid_box("ScreenHead", Vector3(gp0.y - gp0.x, b - a - 10.0, 1.0), Transform3D(Basis.IDENTITY, Vector3((gp0.x + gp0.y) * 0.5, a + 10.0 + (b - a - 10.0) * 0.5, float(sd[1]))), conc, g)
	var yellow := _mat(Color(1.0, 0.82, 0.15), 0.6)
	# Pillars (and on the edges), lights.
	for px: float in [-50.0, -10.0, 30.0, 70.0]:
		for pz: float in [128.0, 144.0]:
			if px == 30.0 and pz == 144.0:
				continue
			_solid_box("Pillar", Vector3(1.6, y1 - 1.0, 1.6), Transform3D(Basis.IDENTITY, Vector3(px, (y1 - 1.0) * 0.5, pz)), conc, g, "concrete")
			_solid_box("PillarUp", Vector3(1.6, GROOF - y1, 1.6), Transform3D(Basis.IDENTITY, Vector3(px, y1 + (GROOF - y1) * 0.5, pz)), conc, g, "concrete")
			for lv: float in [0.0, y1]:
				for k in 3:
					_part(_box(Vector3(1.66, 0.4, 1.66)), yellow if k % 2 == 0 else m_dark, Transform3D(Basis.IDENTITY, Vector3(px, lv + 0.2 + k * 0.4, pz)))
	var strip := _mat(Color(0.95, 1.0, 1.0), 0.3, 0.0, 3.0)
	for lvl: float in [y1 - 1.1, GROOF - 0.1]:
		for lx: float in [-50.0, -10.0, 30.0, 70.0]:
			for lz: float in [108.0, 136.0, 160.0]:
				# (Oct 23: not under the ramp's opening, x 8..62 z 148..166:
				# that one hung in mid-air, with no deck above it.)
				if lvl < y1 and lz > 148.0 and lx + 10.0 > 8.0 and lx + 10.0 < 62.0:
					continue
				_part(_box(Vector3(5.0, 0.12, 0.4)), strip, Transform3D(Basis.IDENTITY, Vector3(lx + 10.0, lvl, lz)))
		for lx: float in [-40.0, 20.0, 80.0]:
			for lz: float in [112.0, 152.0]:
				_light("GarageLight", Vector3(lx, lvl - 1.5, lz), Color(0.88, 0.95, 1.0), 1.3, 30.0, g)
	# Bay lines and parked cars, both decks.
	var paint := _mat(Color(0.95, 0.95, 0.9), 0.6)
	for lvl: float in [0.0, y1]:
		var x := GX0 + 6.0
		while x < GX1 - 4.0:
			# (Oct 23: none over the ramp's opening, x 8..62: they floated
			# over the hole on the upper deck and sat inside the ramp below.)
			if x < 8.0 or x > 62.0:
				_part(_box(Vector3(0.25, 0.03, 12.0)), paint, Transform3D(Basis.IDENTITY, Vector3(x, lvl + 0.04, GZ1 - 6.5)))
			if lvl > 1.0 or (x < 8.0 or x > 62.0):
				_part(_box(Vector3(0.25, 0.03, 12.0)), paint, Transform3D(Basis.IDENTITY, Vector3(x, lvl + 0.04, GZ0 + 6.5)))
			x += 7.5
		_part(_box(Vector3(GX1 - GX0 - 8.0, 0.03, 0.4)), yellow, Transform3D(Basis.IDENTITY, Vector3((GX0 + GX1) * 0.5, lvl + 0.04, 120.0)))
	var ci := 0
	for p: Vector3 in [Vector3(-62.25, 0, 160), Vector3(-47.25, 0, 160), Vector3(-17.25, 0, 160), Vector3(-2.25, 0, 160),
			Vector3(-62.25, y1, 160), Vector3(-39.75, y1, 160), Vector3(-9.75, y1, 160), Vector3(72.75, y1, 160), Vector3(87.75, y1, 160),
			Vector3(-9.75, y1, 104), Vector3(12.75, y1, 104), Vector3(57.75, y1, 104), Vector3(72.75, y1, 104)]:
		_parked_model("ParkedCar", p, 0.0, ci, g)
		ci += 1
	_parked_models_flush(g)
	# The garage line, lower deck heading west along z 112.
	_curb("SpeedBump", Vector3(76, 0, 112), 0.0, Vector3(3.4, 0.85, 14.0), yellow, g, 1.4)
	for bx: float in [-40.0, 50.0]:
		_curb("SpeedBump", Vector3(bx, 0, 112), 0.0, Vector3(1.6, 0.6, 14.0), yellow, g, 0.6)
		_curb("SpeedBumpUp", Vector3(bx + 10.0, y1, 122), 0.0, Vector3(1.6, 0.6, 12.0), yellow, g, 0.6)
	_parked_car("SUV", Vector3(31.5, 0, 112), PI * 0.5, Color(0.15, 0.4, 0.35), g, "suv", false, 13.0)
	_cart_corral("CartCorral", Vector3(8, 0, 112), 16.0, "corral", g)
	_cart_corral("CartCorralUp", Vector3(30, y1, 136), 16.0, "corral_up", g)
	# The upper deck: a stairwell (stairs up to the tower's landing, two
	# handrails), sealed elevator doors.
	_solid_box("StairTower", Vector3(14, GROOF - y1, 8), Transform3D(Basis.IDENTITY, Vector3(-63, y1 + (GROOF - y1) * 0.5, 101)), _tex_mat(Color(0.75, 0.72, 0.68), "stone", 0.15), g, "concrete")
	_solid_box("StairLanding", Vector3(8, 4.0, 6), Transform3D(Basis.IDENTITY, Vector3(-52, y1 + 2.0, 102)), conc, g, "concrete")
	_kicker("Stairs", Vector3(-40, y1, 102), PI * 0.5, 8.0, 5.0, 4.0, conc, g, 0.0, "concrete")
	for i in 10:
		_part(_box(Vector3(0.8, 0.06, 5.0)), yellow, Transform3D(Basis(Vector3.FORWARD, atan2(4.0, 8.0)), Vector3(-40.0 - (i + 0.5) * 0.8, y1 + (i + 0.5) * 0.4 + 0.05, 102)))
	for s: float in [-1.0, 1.0]:
		var zz := 102.0 + s * 2.75
		_stunt_rail("StairRail", "stair%d" % int(s), "STAIRWELL HANDRAIL", [Vector3(-38, y1 + 1.1, zz), Vector3(-40, y1 + 1.1, zz), Vector3(-48, y1 + 5.1, zz), Vector3(-51, y1 + 5.1, zz)], g, y1, false, yellow, 0.1)
	for x: float in [-60.0, -66.0]:
		_part(_box(Vector3(3.6, 6.0, 0.2)), m_steel, Transform3D(Basis.IDENTITY, Vector3(x, y1 + 3.0, 105.1)))
		_part(_box(Vector3(0.1, 6.0, 0.25)), m_dark, Transform3D(Basis.IDENTITY, Vector3(x, y1 + 3.0, 105.15)))
	_label("ELEVATOR OUT OF ORDER", Vector3(-63, y1 + 7.0, 105.2), Vector3(0, 0, 1), 60, Color(1, 0.3, 0.2), g)
	_label("STAIRS", Vector3(-52, y1 + 6.0, 105.1), Vector3(0, 0, 1), 80, Color(1, 0.85, 0.3), g)
	# The maintenance cart (lower deck): E in its open hatch, a ramp in at
	# the back.
	_maintenance_cart(Vector3(-30, 0, 140), g)
	# The car with its window open (upper deck): laptop 3.
	_parked_car("OpenWindowCar", Vector3(35.25, y1, 104), 0.0, Color(0.95, 0.55, 0.2), g, "", true)
	_label("LEVEL 1", Vector3(GX0 + 0.6, 8.0, 120), Vector3(1, 0, 0), 160, Color(1, 0.85, 0.3), g)
	_label("LEVEL 2", Vector3(GX0 + 0.6, y1 + 8.0, 120), Vector3(1, 0, 0), 160, Color(1, 0.85, 0.3), g)
	_recovery("RecoverGarage", Vector3(84, 0, 104), PI * 0.5, g)
	_recovery("RecoverGarageUp", Vector3(-32, y1, 110), PI, g)


## A parked car (Oct 23): one of Rgsdev's low cars (CC0; muscle cars, a
## sports car, a roadster) fitted to the old box car's size (12 x 5, roof at
## 3.8) and solid the same way (body and cabin boxes, so you can still land
## on it). The models are drawn as one MultiMesh per kind
## (_parked_models_flush).
const PARKED_MODELS := ["muscle", "sports", "muscle2", "roadster"]
var _parked_xf := {}
func _parked_model(node_name: String, p: Vector3, yaw: float, i: int, parent: Node, ln := 12.0) -> void:
	var b := Basis(Vector3.UP, yaw)
	var sb := _solid_box(node_name, Vector3(5.0, 2.0, ln), Transform3D(b, p + Vector3.UP * 1.0), null, parent, "metal")
	sb.get_node("Mesh").free()
	var cab := _solid_box(node_name + "Cab", Vector3(4.4, 1.8, 7.0), Transform3D(b, p + b * Vector3(0, 2.9, 0.5)), null, parent, "metal")
	cab.get_node("Mesh").free()
	var id: String = PARKED_MODELS[i % PARKED_MODELS.size()]
	var m := load("res://assets/models/rgsdev/%s_static.res" % id) as Mesh
	var ab := m.get_aabb()
	var k := Vector3(5.0 / ab.size.x, 3.8 / ab.size.y, ln / ab.size.z)
	# (half of them face the other way, as people park)
	var face := Basis(Vector3.UP, PI) if i % 2 == 1 else Basis.IDENTITY
	if not _parked_xf.has(id):
		_parked_xf[id] = []
	(_parked_xf[id] as Array).append(Transform3D(b * face * Basis.from_scale(k), p - b * face * Vector3(ab.get_center().x * k.x, ab.position.y * k.y, ab.get_center().z * k.z)))


func _parked_models_flush(parent: Node) -> void:
	for id: String in _parked_xf:
		_scatter("ParkedCars_" + id, load("res://assets/models/rgsdev/%s_static.res" % id) as Mesh, null, _parked_xf[id], [], parent)
	_parked_xf.clear()


## A parked car (12 x 5, roof at 3.8): solid. Roof rails (rail_id) on an SUV,
## or one window open (a niche on the right side) for a laptop.
func _parked_car(node_name: String, p: Vector3, yaw: float, color: Color, parent: Node, rail_id := "", open_window := false, ln := 12.0) -> void:
	var b := Basis(Vector3.UP, yaw)
	var paint := _mat(color, 0.35, 0.4)
	var glass := _mat(Color(0.15, 0.2, 0.25), 0.1, 0.5)
	var body_h := 1.6 if rail_id != "" else 2.0     # (the low wagon with roof racks)
	var cab_h := 1.3 if rail_id != "" else 1.8
	var cab_l := ln - 3.0 if rail_id != "" else 7.0
	_solid_box(node_name, Vector3(5.0, body_h, ln), Transform3D(b, p + Vector3.UP * body_h * 0.5), paint, parent, "metal")
	var cy := body_h + cab_h * 0.5
	if open_window:
		# The cabin in parts round a niche on its +x side (x 1.0..2.2,
		# length 3 in the middle): the window that's open.
		_solid_box(node_name + "CabL", Vector3(3.2, cab_h, cab_l), Transform3D(b, p + b * Vector3(-0.6, cy, 0.5)), glass, parent, "metal")
		_solid_box(node_name + "CabF", Vector3(1.2, cab_h, (cab_l - 3.0) * 0.5), Transform3D(b, p + b * Vector3(1.6, cy, 0.5 - 1.5 - (cab_l - 3.0) * 0.25)), glass, parent, "metal")
		_solid_box(node_name + "CabR", Vector3(1.2, cab_h, (cab_l - 3.0) * 0.5), Transform3D(b, p + b * Vector3(1.6, cy, 0.5 + 1.5 + (cab_l - 3.0) * 0.25)), glass, parent, "metal")
		_solid_box(node_name + "CabTop", Vector3(1.2, 0.3, 3.0), Transform3D(b, p + b * Vector3(1.6, body_h + cab_h - 0.15, 0.5)), paint, parent, "metal")
		_part(_box(Vector3(1.0, 0.6, 2.6)), _mat(Color(0.35, 0.25, 0.2), 0.8), Transform3D(b, p + b * Vector3(1.0, body_h + 0.3, 0.5)))
	else:
		_solid_box(node_name + "Cab", Vector3(4.4, cab_h, cab_l), Transform3D(b, p + b * Vector3(0, cy, 0.5)), glass, parent, "metal")
	_part(_box(Vector3(4.5, 0.15, cab_l + 0.1)), paint, Transform3D(b, p + b * Vector3(0, body_h + cab_h, 0.5)))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_part(_cyl(1.0, 0.7, -1.0, 14), m_rubber, Transform3D(b * Basis(Vector3.FORWARD, PI * 0.5), p + b * Vector3(sx * 2.4, 0.95, sz * (ln * 0.5 - 2.4))))
		_part(_box(Vector3(0.1, 0.5, 0.9)), _mat(Color(1.0, 0.95, 0.8), 0.3, 0.0, 1.5), Transform3D(b, p + b * Vector3(sx * 1.7, body_h - 0.6, -ln * 0.5 - 0.02)))
	if rail_id != "":
		for s: float in [-1.0, 1.0]:
			var a := p + b * Vector3(s * 1.7, body_h + cab_h + 0.35, -cab_l * 0.5 + 0.5 + 0.5)
			var c := p + b * Vector3(s * 1.7, body_h + cab_h + 0.35, cab_l * 0.5 - 0.5 + 0.5)
			_stunt_rail(node_name + "RoofRail", rail_id + ("_l" if s < 0.0 else "_r"), "CAR ROOF RAIL", [a, c], parent, body_h + cab_h, false, m_chrome, 0.1)


## A shopping-cart corral: two rails on posts with carts inside.
func _cart_corral(node_name: String, c: Vector3, ln: float, rail_id: String, parent: Node) -> void:
	for s: float in [-1.0, 1.0]:
		_stunt_rail(node_name + "Rail", rail_id + ("_l" if s < 0.0 else "_r"), "CART CORRAL RAIL", [c + Vector3(-ln * 0.5, 1.4, s * 1.4), c + Vector3(ln * 0.5, 1.4, s * 1.4)], parent, c.y, false, _mat(Color(0.2, 0.5, 0.8), 0.4, 0.5), 0.1)
		_solid_box(node_name + "Bar", Vector3(ln, 0.15, 0.15), Transform3D(Basis.IDENTITY, c + Vector3(0, 0.8, s * 1.4)), _mat(Color(0.2, 0.5, 0.8), 0.4, 0.5), parent, "metal")
	for i in 4:
		var p := c + Vector3(-ln * 0.5 + 2.5 + i * 3.4, 0, 0)
		_solid_box(node_name + "Cart", Vector3(2.4, 1.3, 1.8), Transform3D(Basis.IDENTITY, p + Vector3(0, 0.85, 0)), _mat(Color(0.75, 0.77, 0.8, 0.8), 0.3, 0.8), parent, "metal")


## The maintenance cart: cab in front, the cargo box behind with its hatch
## open (lid propped up) and a ramp up into it at the back; E inside.
func _maintenance_cart(c: Vector3, parent: Node) -> void:
	var white := _mat(Color(0.92, 0.92, 0.9), 0.5, 0.2)
	var orange := _mat(Color(1.0, 0.55, 0.15), 0.6)
	_solid_box("CartChassis", Vector3(14, 1.4, 5.0), Transform3D(Basis.IDENTITY, c + Vector3(0, 0.7, 0)), white, parent, "metal")
	_solid_box("CartCab", Vector3(4.0, 3.6, 5.0), Transform3D(Basis.IDENTITY, c + Vector3(-5.0, 3.2, 0)), white, parent, "metal")
	_part(_box(Vector3(0.1, 1.6, 4.0)), _mat(Color(0.15, 0.2, 0.25), 0.1, 0.5), Transform3D(Basis.IDENTITY, c + Vector3(-7.05, 3.6, 0)))
	for s: float in [-1.0, 1.0]:
		_solid_box("HatchSide", Vector3(9.4, 1.0, 0.3), Transform3D(Basis.IDENTITY, c + Vector3(2.3, 1.9, s * 2.35)), orange, parent, "metal")
		for x: float in [-4.0, 4.5]:
			_part(_cyl(1.0, 0.6, -1.0, 14), m_rubber, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), c + Vector3(x, 0.9, s * 2.5)))
	_part(_box(Vector3(9.4, 0.2, 4.6)), orange, Transform3D(Basis(Vector3.FORWARD, 1.1), c + Vector3(-2.6, 4.6, 0)))
	_kicker("HatchRamp", c + Vector3(12.0, 0, 0), PI * 0.5, 5.0, 4.0, 1.4, _mat(Color(0.55, 0.55, 0.52), 0.6, 0.5), parent, 0.0, "metal")
	_label("MAINTENANCE", c + Vector3(0, 2.0, 2.55), Vector3(0, 0, 1), 60, Color(0.2, 0.3, 0.6), parent)
	_light("CartBeacon", c + Vector3(-5, 5.5, 0), Color(1.0, 0.6, 0.2), 1.2, 10.0, parent)


# ================================================================ outside
## What shows through the garage screens and the bridge: the service road,
## grass, trees, the sky.
func _outside(g0: Node) -> void:
	var g := _group("Outside", g0)
	_floor("OutsideGround", Rect2(-260, -200, 520, 420), -0.3, _mat(Color(0.36, 0.5, 0.25), 0.95), g, "grass", 1.0)
	_part(_box(Vector3(260, 0.05, 14)), _tex_mat(Color(0.3, 0.3, 0.32), "asphalt", 0.1), Transform3D(Basis.IDENTITY, Vector3(20, -0.22, 88)))
	_part(_box(Vector3(30, 6, 7)), _mat(Color(0.92, 0.92, 0.9), 0.5), Transform3D(Basis.IDENTITY, Vector3(30, 2.7, 88)))
	var trunks: Array = []
	var tints: Array = []
	for i in 70:
		var p := Vector3(rng.randf_range(-200, 200), 0, rng.randf_range(176, 220))
		if i % 3 == 0:
			p = Vector3(rng.randf_range(-130, -82) if i % 2 == 0 else rng.randf_range(108, 150), 0, rng.randf_range(90, 200))
		var h := rng.randf_range(12.0, 22.0)
		trunks.append(Transform3D(Basis.from_scale(Vector3(h * 0.04, h * 0.6, h * 0.04)), p + Vector3(0, h * 0.3, 0)))
		tints.append(Color(1, 1, 1))
	_kit_trees(trunks, tints, false, g)


# ================================================================ collectibles
func _collectibles(g0: Node) -> void:
	var g := _group("Collectibles", g0)
	_pickup("letter", "P", FC + Vector3(cos(deg_to_rad(230.0)), 0, sin(deg_to_rad(230.0))) * (FR - 0.8) + Vector3(0, 2.6, 0), g)   # on the fountain's rim
	_pickup("letter", "O", Vector3(90, UP + 0.85, -70), g)                  # in the ball pit
	_pickup("letter", "C", Vector3(2, UP + 1.22 - UP / (EF - ET) * 10.0 + 0.2, EZ + 3.35), g)   # on the down escalator's handrail
	_pickup("letter", "K", Vector3(97, UP + 9.1, -4), g)                    # on top of the carousel
	_pickup("letter", "E", Vector3(-27.5, 1.5, 140), g)          # in the maintenance cart's hatch
	_pickup("letter", "T", Vector3(-75, BAL + 4.6, -32), g)                 # on top of the cinema marquee
	_pickup("laptop", "1", Vector3(110, 1.25, 74.0), g)                     # the security office desk
	_pickup("laptop", "2", Vector3(-30, 6.05, -74), g)                      # on the north store's display shelf
	_pickup("laptop", "3", Vector3(37.3, UP + 1.75, 104.5), g)              # in the open car window (on its sill)
	# (Oct 15, the career: laptops 4 and 5.)
	_pickup("laptop", "4", Vector3(4, 2.8, 60), g)                          # on the bed in the furniture department
	_pickup("laptop", "5", Vector3(-86, BAL + 2.0, -75.5), g)               # on the cinema lobby's concession counter
	# The Hidden Hard Drive (career runs only): on the glass elevator's
	# ledge, round the back of the shaft (the planter launch up onto the
	# ledge, or a drop off the west balcony).
	_pickup("hard_drive", "HD", Vector3(-87.6, 9.0, -12), g)
	g.get_child(g.get_child_count() - 1).name = "HardDrive"


# ================================================================ the career (Oct 15)
## The five mall directories (the career's five objects: career_prop.gd,
## career runs only): drive into one fast, or land on it, and it smashes.
## A big lit map or a smaller freestanding one (the stand-in look: a dark
## plinth, a glowing map, DIRECTORY on top).
func _directories(g0: Node) -> void:
	var g := _group("Directories", g0)
	_directory(1, Vector3(-92.5, BAL, -44.4), 0.0, true, g)        # the cinema balcony, by the start (between the first two doors)
	_directory(2, Vector3(79, UP, 0), PI * 0.5, false, g)          # the food court's atrium side
	_directory(3, Vector3(37, 0, 7), 0.0, true, g)                  # center court, just south of the fountain
	_directory(4, Vector3(-27, UP, -44.6), 0.0, false, g)          # the north ring, over the store's electronics
	_directory(5, Vector3(-36.5, 0, -43.4), 0.0, true, g)           # outside the store's middle doorway (its ELECTRONICS side), beside the pallet launch


func _directory(n: int, at: Vector3, yaw: float, big: bool, parent: Node) -> void:
	var p := StaticBody3D.new()
	p.name = "Directory%d" % n
	p.set_script(load("res://scripts/stunt/career_prop.gd"))
	p.set("object_id", "directory_%d" % n)
	p.set("look", "directory")
	p.set("size", Vector3(3.2, 4.6, 0.8) if big else Vector3(2.2, 3.4, 0.6))
	p.set("color", Color(0.55, 0.8, 1.0))
	p.position = at
	p.rotation.y = yaw
	_own(p, parent)


## A named gap (scripts/stunt/stunt_gap.gd, scores in every run): leave
## `take` in the air (or grinding) and land, or grind, in `land` within
## `max_s` seconds.
func _gap(node_name: String, gap_name: String, points: int, take: AABB, land: AABB, parent: Node, max_s := 3.0) -> void:
	var gp := Node3D.new()
	gp.name = node_name
	gp.set_script(load("res://scripts/stunt/stunt_gap.gd"))
	gp.set("gap_name", gap_name)
	gp.set("points", points)
	gp.set("max_seconds", max_s)
	gp.set("takeoff", take)
	gp.set("landing", land)
	_own(gp, parent)


## An AABB from its bounds.
func _ab(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> AABB:
	return AABB(Vector3(x0, y0, z0), Vector3(x1 - x0, y1 - y0, z1 - z0))


func _gaps(g0: Node) -> void:
	var g := _group("Gaps", g0)
	# The south ring's balcony gap (x 0..12) off its kicker.
	_gap("GapBalcony", "South Balcony Gap", 1000, _ab(-5.5, 1.0, UP, UP + 5.5, VZ + 0.5, VZ + 9.5), _ab(12.2, 28.0, UP - 0.5, UP + 4.0, VZ + 0.5, SF), g)
	# The planter launch onto the glass elevator's ledge (or its rail).
	_gap("GapElevator", "Glass Elevator Leap", 2000, _ab(-61.0, -55.0, 1.5, 8.0, -15.5, -8.5), _ab(-89.5, -74.5, 7.4, 11.5, -19.5, -4.5), g)
	# Off the pretzel kiosk's roof onto the down escalator (its handrail).
	_gap("GapPretzel", "Pretzel Stand Drop", 750, _ab(-17.5, -11.0, UP + 3.0, UP + 9.0, EZ - 1.0, EZ + 3.7), _ab(-9.5, EF + 1.5, -0.5, UP + 3.5, EZ - 4.5, EZ + 4.5), g)
	# The garage line: off the SUV's roof rails onto the cart corral.
	_gap("GapCorral", "SUV To Cart Corral", 1000, _ab(23.0, 39.0, 2.4, 7.0, 108.5, 115.5), _ab(-1.0, 17.5, -0.5, 4.0, 108.5, 115.5), g)
