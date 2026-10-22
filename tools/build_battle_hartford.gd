extends "res://tools/arena_kit.gd"
## Battlesville arena 5: Hartford, "The Big Leap" (Rauel's Battlesville doc,
## arena 5; concept-art direction A5). The city at golden hour, split by
## the river (lethal), x east, z south:
##   west downtown streets (x -136..-74, z -92..6): one tall block with a
##     ring of streets round it, Main Street along the bridge approach,
##     buses, wrecks, dumpsters, roadwork, shops under the viaduct
##   Bushnell Park (x -136..-74, z 6..92): lawns and paths, the memorial
##     arch (a lane through it), the carousel (cover), the pond (slow), the
##     civic steps up to the capitol terrace (the gold dome beyond)
##   the bridge and the Big Leap: the old stone-arch bridge, its approach
##     ramp rising from the downtown avenue to the deck (+8), out over the
##     terraces and the river, broken off mid-river; the last slab buckled
##     up into the launch ramp. The commitment line, the speed-band lights
##     and the target on the garage roof across the gap. A one-way turbo
##     jump; short = the river
##   the west and east riverfront terraces: the riverside drive / east
##     street up top, a middle band of long ramps going down and up again,
##     the stone quay docks at the bottom (railings, broken in places)
##   the river and the lower crossing (z 30): gangways and two fixed
##     service platforms on piles, railed both sides, for every car; the
##     barge jump further south (hop off the open, striped west quay edge
##     onto a moored barge, its gangplank down to the east dock)
##   the parking garage (east bank, x 22..96, z -92..-10): the ground
##     level (columns, wrecks, two flooded pockets that jam weapons, a live
##     cable; the east dock ramps up into it), the ramp up its east side to
##     the roof; the roof is the landing (the target, water towers, a tower
##     crane, a billboard, the stair house, a broken parapet: lethal)
##   the skybridge (exposed, window-washer cradles riding up and down
##     beside it) to the convention centre roof (rooftop gardens, steam
##     vents, the special charge), its return ramp down the south side to
##     the east terraces
##   the convention centre's service court (loading docks) and lobby, its
##     glass front breakable from the east street (a flank, not the way in)
## Spawns: west park, the west terrace bay (dock south end), the garage
## ground bay, the convention service court. Every start has a health on
## its own bank and reaches the lower crossing. The AI never takes the leap
## or the barge jump: the crossing is its only way over.
## The doc's 150 x 105 m at about 1.75x: 260 x 184.
## Oct 11 (Rauel: "the level should have been at night, with rain and
## randomly thunder and lightning"): a moonlit stormy night, the street
## lamps lit (real lights), more windows lit, wet streets, and the storm
## (rain, lightning, thunder: scripts/battle/bv_storm.gd, added below).
## Run: godot --headless --path . --script res://tools/build_battle_hartford.gd

const CP := preload("res://tools/concept_parts.gd")

const X0 := -136.0
const X1 := 124.0
const Z0 := -92.0
const Z1 := 92.0
const RX := 22.0           # the river: x -22..22
const DOCK := -5.0
const WATER := -7.0
const BED := -12.0
const DECK := 8.0          # the bridge deck
const ROOF := 9.0          # garage and convention roofs
const BZ0 := -44.0         # the bridge: z -44..-20
const BZ1 := -20.0
const BZC := -32.0
const EMB0 := -122.0       # the approach ramp's foot
const EMB1 := -74.0        # its top (the viaduct from here)
const KICK0 := -16.0       # the launch ramp
const LIPX := -6.0
const KICK_H := 3.0
const KW := 12.0           # its width
const GAR := Rect2(22, -92, 74, 82)      # x 22..96, z -92..-10
const SLOT := Rect2(84, -70, 12, 48)     # the garage ramp: x 84..96, z -70..-22
const CONV := Rect2(72, 18, 52, 62)      # x 72..124, z 18..80
const COURT := Rect2(100, 18, 24, 26)
const LOBBY := Rect2(72, 26, 28, 14)
const SKYB := Rect2(74, -10, 12, 28)      # the skybridge
const CROSS_Z := 30.0
const BARGE := Rect2(-14, 62, 20, 16)
const BARGE_Y := -5.6
## The middle terrace bands: [z0, z1, y0, y1] along z (y0 at z0).
const WM_SEGS := [[-92, -76, -5, -5], [-76, -58, -5, 0], [-58, -4, 0, 0], [-4, 14, 0, -5], [14, 46, -5, -5], [46, 62, -5, 0], [62, 70, 0, 0], [70, 86, 0, -5], [86, 92, -5, -5]]
const ED_SEGS := [[-10, 8, 0, -5], [8, 92, -5, -5]]
const EM_SEGS := [[-10, 8, 0, 0], [8, 24, 0, -5], [24, 40, -5, -5], [40, 58, -5, 0], [58, 70, 0, 0], [70, 88, 0, -5], [88, 92, -5, -5]]

var asphalt: Material
var walk: Material
var quay: Material
var brown: Material
var lime: Material
var gconc: Material
var gdeck: Material
var planks: Material
var steel: Material
var iron: Material
var rust: Material
var glass: Material
var dark_glass: Material
var lit_glass: Material
var yellow: Material
var black: Material
var white: Material
var red: Material
var amber: Material
var lamp_m: Material
var lawn: Material
var water_m: Material
var copper: Material
var gold: Material
var hedge_m: Material
var terrain: Node3D
## Batched bits, flushed at the end.
var rail_bars: Array = []
var rail_posts: Array = []
var lamps: Array = []
var trees: Array = []
var win_dark: Array = []
var win_lit: Array = []
var stripes_y: Array = []
var stripes_k: Array = []


func _configure() -> void:
	OUT = "res://scenes/battle/hartford.tscn"
	TRACK_ID = "battle_hartford"
	TRACK_NAME = "Hartford"
	ARENA = true
	USE_TERRAIN = false
	FACADE_NIGHT = true   # (the city kit's windows lit)
	# (the "sun" is the moon)
	SUN = {"color": Color(0.62, 0.72, 1.0), "energy": 0.3, "rot": Vector3(-32, 300, 0)}
	SKY = {"top": Color(0.05, 0.07, 0.12), "horizon": Color(0.1, 0.12, 0.18), "ground": Color(0.04, 0.05, 0.07)}
	LOOK = {"sky": "qwantani_moonrise_puresky", "sky_energy": 0.12, "warmth": 0.0, "sun_el": 32.0, "min_sun": 20.0,
		"haze": 0.0024, "saturation": 1.0, "ao": 2.0, "sun_energy": 0.3, "ambient": 0.26}


func _features() -> void:
	var g := _group("Hartford")
	terrain = _group("Terrain", g)
	_night()
	# (wet: darker and glossy, the lamps shine in the streets)
	asphalt = _tex_mat(Color(0.25, 0.25, 0.27), "asphalt", 0.1, 0.22)
	walk = _tex_mat(Color(0.6, 0.58, 0.55), "sand", 0.15, 0.5)
	quay = CP.blocks(Color(0.64, 0.62, 0.58), Color(0.54, 0.52, 0.49), Color(0.3, 0.29, 0.28), Vector2(2.6, 1.25), 0.06)
	brown = CP.blocks(Color(0.56, 0.37, 0.28), Color(0.47, 0.3, 0.23), Color(0.26, 0.18, 0.14), Vector2(3.0, 1.4), 0.07)
	lime = CP.blocks(Color(0.88, 0.84, 0.74), Color(0.8, 0.76, 0.67), Color(0.55, 0.52, 0.46), Vector2(4.0, 2.0), 0.05)
	gconc = _tex_mat(Color(0.72, 0.71, 0.68), "sand", 0.1, 0.92)
	gdeck = _tex_mat(Color(0.44, 0.44, 0.45), "asphalt", 0.08, 0.4)
	planks = _tex_mat(Color(0.56, 0.41, 0.27), "planks", 0.3, 0.85)
	steel = _mat(Color(0.36, 0.39, 0.43), 0.5, 0.7)
	iron = _mat(Color(0.1, 0.11, 0.12), 0.5, 0.6)
	rust = _mat(Color(0.5, 0.25, 0.12), 0.9, 0.35)
	glass = _mat(Color(0.32, 0.5, 0.62), 0.06, 0.7)
	dark_glass = _mat(Color(0.12, 0.2, 0.27), 0.08, 0.6)
	lit_glass = _mat(Color(1.0, 0.72, 0.38), 0.4, 0.0, 2.2)
	yellow = _mat(Color(0.98, 0.76, 0.1), 0.6, 0.0, 0.5)
	black = _mat(Color(0.07, 0.07, 0.07), 0.7)
	white = _mat(Color(0.93, 0.93, 0.9), 0.6)
	red = _mat(Color(0.8, 0.14, 0.1), 0.6)
	amber = _mat(Color(1.0, 0.55, 0.12), 0.4, 0.0, 3.0)
	lamp_m = _mat(Color(1.0, 0.86, 0.6), 0.4, 0.0, 2.5)
	copper = _mat(Color(0.36, 0.6, 0.52), 0.6, 0.4)
	gold = _mat(Color(1.0, 0.76, 0.3), 0.25, 0.95, 0.35)
	var lw := ShaderMaterial.new()
	lw.shader = load("res://shaders/lawn.gdshader")
	lw.set_shader_parameter("grass_a", Color(0.42, 0.56, 0.2))
	lw.set_shader_parameter("grass_b", Color(0.28, 0.42, 0.14))
	lw.set_shader_parameter("stripe", 10.0)
	lawn = lw
	var wm := ShaderMaterial.new()
	wm.shader = load("res://shaders/water.gdshader")
	wm.set_shader_parameter("shallow", Color(0.2, 0.36, 0.4))
	wm.set_shader_parameter("deep", Color(0.04, 0.12, 0.16))
	water_m = wm
	var hm := ShaderMaterial.new()
	hm.shader = load("res://shaders/topiary.gdshader")
	hedge_m = hm
	_river(g)
	_terraces(g)
	_crossing(g)
	_barge(g)
	_bridge(g)
	_downtown(g)
	_park(g)
	_garage(g)
	_garage_roof(g)
	_skybridge(g)
	_convention(g)
	_east_streets(g)
	_boundary(g)
	_backdrop(g)
	_flush(g)
	_spawns(g)
	_pickups(g)
	_navs(g)
	_manager("BattleManager", "res://scripts/battle/battle_manager.gd", {
		"arena_id": "hartford", "arena_name": "Hartford", "arena_title": "The Big Leap",
		"music_track": "i84", "kill_height": -12.0})
	var storm := Node3D.new()
	storm.name = "Storm"
	storm.set_script(load("res://scripts/battle/bv_storm.gd"))
	storm.set("area", Rect2(X0 - 4.0, Z0 - 4.0, X1 - X0 + 8.0, Z1 - Z0 + 8.0))
	_own(storm, _root)


## Night (Oct 11): the moon's cold light, a blue fill so the cars and the
## pickups still read in the dark, black-blue rain haze, more glow.
func _night() -> void:
	var we := _root.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we:
		var env := we.environment
		env.ambient_light_color = Color(0.42, 0.5, 0.78)
		env.ambient_light_sky_contribution = 0.3
		env.fog_light_color = Color(0.07, 0.09, 0.14)
		env.fog_aerial_perspective = 0.3
		env.fog_sky_affect = 0.05
		env.glow_intensity = 0.9
		env.glow_bloom = 0.1
		env.adjustment_color_correction = null
	var sun := _root.get_node_or_null("Sun") as DirectionalLight3D
	if sun:
		sun.light_color = SUN.color


# ================================================================ helpers
## A solid box from its bounds.
func _blk(node_name: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, mat: Material, parent: Node, surface := "concrete") -> StaticBody3D:
	return _solid_box(node_name, Vector3(x1 - x0, y1 - y0, z1 - z0), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)), mat, parent, surface)


## Looks only, from its bounds.
func _vis(node_name: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, mat: Material, parent: Node) -> MeshInstance3D:
	return _own(_mi(node_name, _box(Vector3(x1 - x0, y1 - y0, z1 - z0)), mat, Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5))), parent) as MeshInstance3D


## A collision box with no mesh.
func _col(node_name: String, size: Vector3, xf: Transform3D, parent: Node, surface := "") -> StaticBody3D:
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


## A block whose top slopes along z: y0 at z0, y1 at z1, solid down to `bottom`.
func _slope_z(node_name: String, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, bottom: float, mat: Material, parent: Node, surface := "concrete") -> void:
	if absf(y0 - y1) < 0.01:
		_blk(node_name, x0, x1, bottom, y0, z0, z1, mat, parent, surface)
		return
	var pts := PackedVector3Array([
		Vector3(x0, bottom, z0), Vector3(x1, bottom, z0), Vector3(x0, bottom, z1), Vector3(x1, bottom, z1),
		Vector3(x0, y0, z0), Vector3(x1, y0, z0), Vector3(x0, y1, z1), Vector3(x1, y1, z1)])
	_hull_body(node_name, pts, Transform3D.IDENTITY, mat, parent, surface)


## The same sloping along x.
func _slope_x(node_name: String, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, bottom: float, mat: Material, parent: Node, surface := "concrete") -> void:
	var pts := PackedVector3Array([
		Vector3(x0, bottom, z0), Vector3(x1, bottom, z0), Vector3(x0, bottom, z1), Vector3(x1, bottom, z1),
		Vector3(x0, y0, z0), Vector3(x1, y1, z0), Vector3(x0, y0, z1), Vector3(x1, y1, z1)])
	_hull_body(node_name, pts, Transform3D.IDENTITY, mat, parent, surface)


## The height of a segmented band at z.
func _seg_y(segs: Array, z: float) -> float:
	for s: Array in segs:
		var z0: float = s[0]
		var z1: float = s[1]
		if z >= z0 - 0.001 and z <= z1 + 0.001:
			return lerpf(float(s[2]), float(s[3]), (z - z0) / maxf(z1 - z0, 0.001))
	return 0.0


## An iron railing from a to b (h tall): solid (under Terrain), the bars
## and posts batched.
func _rail(a: Vector3, b: Vector3, h := 1.2) -> void:
	var d := b - a
	var l := d.length()
	if l < 0.3:
		return
	var fwd := d / l
	var side := fwd.cross(Vector3.UP).normalized()
	var up := side.cross(fwd)
	var bs := Basis(side, up, -fwd)
	var mid := (a + b) * 0.5
	_col("Railing", Vector3(0.2, h, l), Transform3D(bs, mid + up * h * 0.5), terrain, "metal")
	for y: float in [h, h * 0.5]:
		rail_bars.append(Transform3D(Basis(side * 0.09, up * 0.09, -fwd * l), mid + Vector3.UP * y))
	var n := maxi(1, int(l / 2.2))
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		rail_posts.append(Transform3D(Basis.from_scale(Vector3(0.07, h, 0.07)), p + Vector3.UP * h * 0.5))


## A run of railing along points.
func _rails(pts: Array, h := 1.2) -> void:
	for i in pts.size() - 1:
		_rail(pts[i], pts[i + 1], h)


## A red-and-white jersey barrier from a to b (flat): solid.
func _jersey(a: Vector3, b: Vector3, parent: Node) -> void:
	var d := Vector3(b.x - a.x, 0, b.z - a.z)
	var l := d.length()
	var fwd := d / l
	var bs := Basis.looking_at(fwd, Vector3.UP)
	_col("Barrier", Vector3(0.9, 1.1, l), Transform3D(bs, (a + b) * 0.5 + Vector3.UP * 0.55), parent, "concrete")
	var n := maxi(1, int(round(l / 3.0)))
	var seg := l / n
	for i in n:
		var p := a + fwd * (seg * (i + 0.5))
		var xf := Transform3D(bs * Basis.from_scale(Vector3(1, 1, seg - 0.08)), p)
		if i % 2 == 0:
			stripes_y.append(xf)
		else:
			stripes_k.append(xf)


## A street lamp (solid pole) at `at`.
func _lamp(at: Vector3, parent: Node, h := 9.0) -> void:
	lamps.append([at, h])
	_col("LampPost", Vector3(0.4, h, 0.4), Transform3D(Basis.IDENTITY, at + Vector3.UP * h * 0.5), parent, "metal")


## A park tree (trunk solid, the crown high above the cars).
func _tree(at: Vector3, h: float) -> void:
	trees.append([at, h])


## Window panes on the four sides of a block (looks only): rows from y0 to
## y1, `col` apart along the faces, `lit` of them glowing.
func _windows(r: Rect2, y0: float, y1: float, row := 4.0, col := 3.4, pane := Vector2(2.4, 2.6), lit := 0.25, skip := []) -> void:
	var faces := [[Vector2(r.position.x, r.position.y), Vector2(r.end.x, r.position.y), Vector2(0, -1)],
		[Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.end.y), Vector2(0, 1)],
		[Vector2(r.position.x, r.position.y), Vector2(r.position.x, r.end.y), Vector2(-1, 0)],
		[Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.end.y), Vector2(1, 0)]]
	var fi := 0
	for f in faces:
		if fi in skip:
			fi += 1
			continue
		fi += 1
		var a: Vector2 = f[0]
		var b: Vector2 = f[1]
		var out: Vector2 = f[2]
		var l := a.distance_to(b)
		var n := int((l - 1.0) / col)
		if n < 1:
			continue
		var along_x := absf(out.y) > 0.5
		var y := y0
		while y + pane.y <= y1 + 0.01:
			for i in n:
				var t := (float(i) + 0.5) / n
				var p := a.lerp(b, t) + out * 0.05
				var size := Vector3(pane.x, pane.y, 0.1) if along_x else Vector3(0.1, pane.y, pane.x)
				var xf := Transform3D(Basis.from_scale(size), Vector3(p.x, y + pane.y * 0.5, p.y))
				if rng.randf() < lit * 1.8:   # (night: more of them on)
					win_lit.append(xf)
				else:
					win_dark.append(xf)
			y += row


## A warning sign with an icon (no words): a yellow triangle, a black mark.
func _sign(node_name: String, pos: Vector3, facing: Vector3, parent: Node, icon := "!") -> void:
	var f := Vector3(facing.x, 0, facing.z).normalized()
	var b := Basis(Vector3.UP, atan2(f.x, f.z))
	_solid_cyl(node_name + "Post", 0.1, 2.6, pos + Vector3.UP * 1.3, steel, parent)
	var tri := _cyl(1.2, 0.12, -1.0, 3)
	_own(_mi(node_name + "Plate", tri, yellow, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, PI * 0.5), pos + Vector3.UP * 3.1 + f * 0.12)), parent)
	if icon == "!":
		_own(_mi(node_name + "Mark", _box(Vector3(0.18, 0.62, 0.04)), black, Transform3D(b, pos + Vector3.UP * 3.15 + f * 0.2)), parent)
		_own(_mi(node_name + "Dot", _box(Vector3(0.18, 0.16, 0.04)), black, Transform3D(b, pos + Vector3.UP * 2.68 + f * 0.2)), parent)
	else:
		# (a falling car: a little box tipping over an edge)
		_own(_mi(node_name + "Car", _box(Vector3(0.5, 0.22, 0.04)), black, Transform3D(b * Basis(Vector3.BACK, -0.6), pos + Vector3.UP * 3.15 + f * 0.2)), parent)
		_own(_mi(node_name + "Edge", _box(Vector3(0.7, 0.08, 0.04)), black, Transform3D(b, pos + Vector3.UP * 2.75 + f * 0.2 - b.x * 0.3)), parent)


## An abandoned car: a sloped hood you can drive up, a cabin too steep to.
func _wreck(node_name: String, at: Vector3, yaw: float, col: Color, parent: Node) -> void:
	var body := _mat(col, 0.6, 0.4)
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
	_hull_body("Cabin", cab, Transform3D(b, at), body, g, "metal")
	var gl := _mat(Color(0.08, 0.1, 0.12), 0.3, 0.3)
	_own(_mi("Windscreen", _box(Vector3(hw * 2.0 - 1.0, 0.06, 2.3)), gl, Transform3D(b * Basis(Vector3.RIGHT, -0.93), at + b * Vector3(0, 3.82, -0.82))), g)
	for s: float in [-1.0, 1.0]:
		_own(_mi("SideGlass", _box(Vector3(0.06, 1.5, 3.6)), gl, Transform3D(b, at + b * Vector3(s * (hw - 0.27), 3.75, 1.6))), g)
	var wheels: Array = []
	for s: float in [-1.0, 1.0]:
		for z: float in [-3.8, 3.6]:
			wheels.append(Transform3D(b * Basis(Vector3.FORWARD, PI * 0.5) * Basis.from_scale(Vector3(1.1, 0.7, 1.1)), at + b * Vector3(s * (hw - 0.1), 0.85, z)))
	_scatter("Wheels", _cyl(1.0, 1.0, -1.0, 14), black, wheels, [], g)
	var hl: Array = []
	for s: float in [-1.0, 1.0]:
		hl.append(Transform3D(b * Basis.from_scale(Vector3(0.9, 0.35, 0.1)), at + b * Vector3(s * 1.6, 1.1, -5.85)))
	_scatter("Lights", _box(Vector3.ONE), _mat(Color(0.95, 0.92, 0.8), 0.3, 0.0, 0.6), hl, [], g, false)


## A city bus (cover): too tall to climb.
func _bus(node_name: String, at: Vector3, yaw: float, col: Color, parent: Node, smoke := false) -> void:
	var g := _group(node_name, parent)
	var b := Basis(Vector3.UP, yaw)
	var size := Vector3(6.2, 7.2, 26.0)
	_solid_box("Body", size, Transform3D(b, at + Vector3.UP * (size.y * 0.5 + 0.6)), _mat(col, 0.55, 0.3), g, "metal")
	var win: Array = []
	for s: float in [-1.0, 1.0]:
		win.append(Transform3D(b * Basis.from_scale(Vector3(0.08, 2.2, 22.0)), at + b * Vector3(s * 3.12, 5.0, -0.5)))
	win.append(Transform3D(b * Basis.from_scale(Vector3(5.4, 2.8, 0.08)), at + b * Vector3(0, 5.0, -13.03)))
	_scatter("Windows", _box(Vector3.ONE), dark_glass, win, [], g, false)
	_own(_mi("Stripe", _box(Vector3(6.3, 0.5, 26.1)), white, Transform3D(b, at + Vector3.UP * 2.6)), g)
	_own(_mi("Sign", _box(Vector3(4.0, 0.8, 0.1)), amber, Transform3D(b, at + b * Vector3(0, 7.0, -13.06))), g)
	var wheels: Array = []
	for s: float in [-1.0, 1.0]:
		for z: float in [-8.0, 8.5]:
			wheels.append(Transform3D(b * Basis(Vector3.FORWARD, PI * 0.5) * Basis.from_scale(Vector3(1.5, 0.9, 1.5)), at + b * Vector3(s * 3.0, 1.2, z)))
	_scatter("Wheels", _cyl(1.0, 1.0, -1.0, 14), black, wheels, [], g)
	if smoke:
		var p := Weapons.puffs(Color(0.25, 0.24, 0.24, 0.55), 26, 3.0, 1.4)
		p.direction = Vector3.UP
		p.gravity = Vector3(0.6, 2.2, 0)
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = Vector3(2.5, 0.3, 8.0)
		p.position = at + Vector3.UP * 8.2
		p.name = "BusSmoke"
		_own(p, g)
		p.emitting = true


## One of the set pieces from Washington Park (scripts/battle/
## washington_park_blast.gd): "car" = a burning wreck that bursts when a
## car comes close (smoke, hiss, glow first), "drop" = a loose piece that
## falls on whoever's under it (rattle and dust first).
func _blast(node_name: String, kind: String, at: Vector3, parent: Node, settings := {}, piece: Node3D = null) -> void:
	var bl := Node3D.new()
	bl.name = node_name
	bl.set_script(load("res://scripts/battle/battle_blast.gd"))
	bl.set("kind", kind)
	for k in settings:
		bl.set(k, settings[k])
	bl.position = at
	if piece:
		bl.add_child(piece)
	_own(bl, parent)


## A sink puddle: slow water on the floor (a thin solid you drive on).
func _puddle(node_name: String, c: Vector3, size: Vector2, parent: Node, jam := true) -> void:
	var sb := _col(node_name, Vector3(size.x, 0.06, size.y), Transform3D(Basis.IDENTITY, c + Vector3.UP * 0.03), parent, "water")
	sb.add_child(_mi("Water", _cyl(0.5, 0.04, -1.0, 28), water_m, Transform3D(Basis.from_scale(Vector3(size.x, 1.0, size.y)), Vector3.UP * 0.04)))
	_own_rec(sb)
	if jam:
		_hazard(node_name + "Jam", "jam", c + Vector3.UP * 1.2, Vector3(size.x * 0.45, 1.4, size.y * 0.45), parent)


# ================================================================ the river
func _river(g0: Node) -> void:
	var g := _group("River", g0)
	_own(_mi("Water", _box(Vector3(RX * 2.0 + 0.4, 0.4, 1400)), water_m, Transform3D(Basis.IDENTITY, Vector3(0, WATER - 0.2, 0))), g)
	_own(_mi("Bed", _box(Vector3(RX * 2.0, 0.5, 1400)), _mat(Color(0.12, 0.13, 0.1), 1.0), Transform3D(Basis.IDENTITY, Vector3(0, BED + 0.6, 0))), g)
	# Lethal water: boxes over the whole river except under the crossing,
	# the barge and its plank, the kicker pier and the dockhead pads (the
	# top is just above the water: moored boats are inside it).
	var keep: Array[Rect2] = [Rect2(-RX, CROSS_Z - 9.0, RX * 2.0, 18.0),
		Rect2(BARGE.position.x - 1.0, BARGE.position.y - 1.0, RX + 1.0 - BARGE.position.x, BARGE.size.y + 2.0),
		Rect2(-RX, -87, 9, 14), Rect2(RX - 9, 79, 9, 12)]
	var xs: Array[float] = [-RX, RX]
	var zs: Array[float] = [Z0 - 30.0, Z1 + 30.0]
	for k: Rect2 in keep:
		for x: float in [k.position.x, k.end.x]:
			if x > -RX and x < RX and not x in xs:
				xs.append(x)
		for z: float in [k.position.y, k.end.y]:
			if not z in zs:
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
				var c := Vector2((xs[i] + xs[i + 1]) * 0.5, (za + zb) * 0.5)
				lethal = true
				for k: Rect2 in keep:
					if k.has_point(c):
						lethal = false
			if lethal and run_start == INF:
				run_start = xs[i]
			elif not lethal and run_start != INF:
				var xa := run_start
				var xb := xs[i]
				_hazard("RiverLethal%d" % n, "lethal", Vector3((xa + xb) * 0.5, -9.0, (za + zb) * 0.5), Vector3((xb - xa) * 0.5, 2.5, (zb - za) * 0.5), g)
				n += 1
				run_start = INF
	# The gap under the leap: the river from the broken end to the garage,
	# up to the deck (the collapsed spans in it are only looks).
	_hazard("LeapGap", "lethal", Vector3((LIPX + RX) * 0.5, -4.5, BZC), Vector3((RX - LIPX) * 0.5, 6.5, 14.0), g)
	# Moored boats along the quays (in the water: lethal to land on).
	var hull := _mat(Color(0.86, 0.86, 0.82), 0.5, 0.2)
	var trim := _mat(Color(0.16, 0.3, 0.5), 0.5, 0.2)
	for b: Array in [[Vector3(-17.5, 0, -6), 0.0], [Vector3(-17.5, 0, 50), 0.0], [Vector3(17.5, 0, 6), PI], [Vector3(17.5, 0, 48), PI], [Vector3(-17.5, 0, -62), 0.0]]:
		var p: Vector3 = b[0]
		var yaw: float = b[1]
		var bs := Basis(Vector3.UP, yaw)
		var bp := PackedVector3Array([Vector3(-2.6, 0, -7), Vector3(2.6, 0, -7), Vector3(-2.6, 0, 6), Vector3(2.6, 0, 6),
			Vector3(-1.4, -1.6, -6), Vector3(1.4, -1.6, -6), Vector3(-1.2, -1.6, 5.5), Vector3(1.2, -1.6, 5.5), Vector3(0, 0.3, -10)])
		_own(_mi("Boat", _hull_mesh(bp), hull, Transform3D(bs, Vector3(p.x, WATER + 0.8, p.z))), g)
		_own(_mi("BoatTrim", _box(Vector3(5.3, 0.3, 12.8)), trim, Transform3D(bs, Vector3(p.x, WATER + 0.85, p.z - 0.5))), g)
		_own(_mi("Cabin", _box(Vector3(3.6, 2.2, 4.5)), white, Transform3D(bs, Vector3(p.x, WATER + 1.9, p.z) + bs * Vector3(0, 0, 1.0))), g)
		_own(_mi("CabinGlass", _box(Vector3(3.7, 0.8, 4.6)), dark_glass, Transform3D(bs, Vector3(p.x, WATER + 2.4, p.z) + bs * Vector3(0, 0, 1.0))), g)
	# The collapsed spans of the bridge, sticking out of the water.
	for s: Array in [[Vector3(4, WATER + 1.5, -36), Vector3(0.4, 0.3, -0.5)], [Vector3(12, WATER + 0.5, -27), Vector3(-0.3, 1.1, 0.35)], [Vector3(-2, WATER + 0.2, -24), Vector3(0.15, 2.0, 0.2)]]:
		var p: Vector3 = s[0]
		var e: Vector3 = s[1]
		_own(_mi("FallenSpan", _box(Vector3(14, 1.6, 10)), brown, Transform3D(Basis.from_euler(e), p)), g)
	var rb: Array = []
	for k in 24:
		var p := Vector3(rng.randf_range(-3, 16), WATER + rng.randf_range(0.5, 3.0), rng.randf_range(-40, -22))
		var dir := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.2, 1.0), rng.randf_range(-1, 1)).normalized()
		rb.append(Transform3D(Basis(Quaternion(Vector3.UP, dir)) * Basis.from_scale(Vector3(0.08, rng.randf_range(1.5, 3.0), 0.08)), p))
	_scatter("SpanRebar", _cyl(1.0, 1.0, -1.0, 5), rust, rb, [], g)


# ================================================================ the terraces
func _terraces(g0: Node) -> void:
	var g := _group("Terraces", g0)
	# West: the docks (x -33..-22), the ramp band (x -44..-33).
	_blk("WestDock", -33, -RX, BED, DOCK, Z0, Z1, quay, g)
	var i := 0
	for s: Array in WM_SEGS:
		_slope_z("WestRamps%d" % i, -44, -33, float(s[0]), float(s[1]), float(s[2]), float(s[3]), BED, quay, g)
		i += 1
	# East: the docks (x 22..33), the ramp band (x 33..44), all south of the
	# garage.
	# (its north end ramps up into the garage's ground level)
	_blk("EastDock", RX, 33, BED, DOCK, 8.0, Z1, quay, g)
	_slope_z("EastDockRamp", RX, 33, GAR.end.y, 8.0, 0.0, DOCK, BED, quay, g)
	i = 0
	for s: Array in EM_SEGS:
		_slope_z("EastRamps%d" % i, 33, 44, float(s[0]), float(s[1]), float(s[2]), float(s[3]), BED, quay, g)
		i += 1
	# The street-level promenades above (x -74..-44 west, 44..72 east) are
	# the riverside drive and the east street (see their districts); their
	# solid goes down to the bed so no faces are open.
	_blk("WestBank", -74, -44, BED, -0.3, Z0, Z1, quay, g)
	_blk("EastBank", 44, 72, BED, -0.3, GAR.end.y, Z1, quay, g)
	# Railings where a drop is 3 m or more: the top of each band's edge.
	_edge_rails(-44.0, func(_z: float) -> float: return 0.0, func(z: float) -> float: return _seg_y(WM_SEGS, z), Z0, Z1, -0.12, [[BZ0 - 0.5, BZ1 + 0.5]])
	_edge_rails(-33.0, func(z: float) -> float: return _seg_y(WM_SEGS, z), func(_z: float) -> float: return DOCK, Z0, Z1, -0.12, [[BZ0 - 0.5, BZ1 + 0.5]])
	_edge_rails(44.0, func(_z: float) -> float: return 0.0, func(z: float) -> float: return _seg_y(EM_SEGS, z), GAR.end.y, Z1, 0.12, [])
	_edge_rails(33.0, func(z: float) -> float: return _seg_y(EM_SEGS, z), func(z: float) -> float: return _seg_y(ED_SEGS, z), GAR.end.y, Z1, 0.12, [])
	# The quay edges over the river: railings, gaps for the crossing, the
	# kicker pier, the plank and the dockheads, two broken places.
	var wgaps := [[CROSS_Z - 4.5, CROSS_Z + 4.5], [66.0, 74.0], [-86.0, -74.0], [-14.0, -6.0], [BZ0, BZ1]]
	var egaps := [[CROSS_Z - 4.5, CROSS_Z + 4.5], [65.0, 75.0], [80.0, 90.0], [56.0, 63.0]]
	_quay_rail(-RX + 0.15, wgaps, Z0, Z1)
	_quay_rail(RX - 0.15, egaps, 8.0, Z1)
	_rail(Vector3(RX - 0.15, 0.0, GAR.end.y + 0.2), Vector3(RX - 0.15, DOCK, 8.0))
	# Under the bridge on the west quay: the pier sits on the edge.
	# The broken places: the railing torn away (a stub of the quay wall
	# still holds a car that's driving, not one that's blown over it), red
	# curb, bent bars, a warning sign.
	for b: Array in [[Vector2(-RX, -10.0), 1.0, 8.0], [Vector2(RX, 59.5), -1.0, 7.0]]:
		var c: Vector2 = b[0]
		var out: float = b[1]
		var w: float = b[2]
		_blk("QuayStub", minf(c.x - out * 0.7, c.x), maxf(c.x - out * 0.7, c.x), DOCK, DOCK + 0.75, c.y - w * 0.5, c.y + w * 0.5, quay, terrain)
		var k := 0
		var z := c.y - w * 0.5
		while z < c.y + w * 0.5:
			_own(_mi("Stripe", _box(Vector3(0.72, 0.05, 1.0)), red if k % 2 == 0 else white, Transform3D(Basis.IDENTITY, Vector3(c.x - out * 0.35, DOCK + 0.77, z + 0.5))), g)
			z += 1.0
			k += 1
		for e: float in [-1.0, 1.0]:
			var p := Vector3(c.x, DOCK, c.y + e * w * 0.5)
			for j in 3:
				var dir := (Vector3.UP + Vector3(out, 0, 0) * (0.9 + j * 0.4) - Vector3(0, 0, e) * 0.3).normalized()
				var q := p - Vector3(0, 0, e) * (0.4 + j * 0.7)
				_tube("BentBar", [q, q + dir * 1.8], 0.05, iron, g)
		_sign("RiverSign", Vector3(c.x - out * 1.4, DOCK, c.y + w * 0.5 + 1.6), Vector3(-out, 0, 0), g, "fall")
	# Lamps along the quays and the drive.
	for z: float in [-80.0, -56.0, -18.0, 14.0, 46.0, 56.0]:
		_lamp(Vector3(-22.3, DOCK, z), g, 7.0)
	for z: float in [10.0, 18.0, 46.0, 62.0, 84.0]:
		_lamp(Vector3(22.3, DOCK, z), g, 7.0)
	# The dockhead retreat pads: timber on piles, railed.
	_dockhead("WestDockhead", -86.0, -74.0, -1.0, g)
	_dockhead("EastDockhead", 80.0, 90.0, 1.0, g)
	# The barge jump (west quay, z 66..74): the railing's open, striped edge,
	# chevrons and a hop sign; hop (or very fast) to clear the gap.
	var k := 0
	var zz := 66.0
	while zz < 74.0:
		_vis("JumpEdge", -RX - 0.9, -RX, DOCK, DOCK + 0.03, zz, zz + 1.0, yellow if k % 2 == 0 else black, g)
		zz += 1.0
		k += 1
	for j in 3:
		var x := -30.0 + j * 2.2
		for sd: float in [-1.0, 1.0]:
			_own(_mi("Chevron", _box(Vector3(1.6, 0.03, 0.45)), yellow, Transform3D(Basis(Vector3.UP, sd * 0.7), Vector3(x, DOCK + 0.02, 70 + sd * 0.7))), g)
	for e: float in [65.2, 74.8]:
		_solid_cyl("JumpPost", 0.25, 2.4, Vector3(-RX - 0.3, DOCK + 1.2, e), _mat(Color(0.95, 0.75, 0.1), 0.6), g)
		_own(_mi("JumpLamp", _sphere(0.3, 8), amber, Transform3D(Basis.IDENTITY, Vector3(-RX - 0.3, DOCK + 2.6, e))), g)


## Railings along x = `x` (the higher band's edge) wherever its top is 3 m
## or more above its neighbour's; `hi` and `lo` give the two heights at z.
func _edge_rails(x: float, hi: Callable, lo: Callable, z0: float, z1: float, inset: float, skip: Array) -> void:
	var run: Array = []
	var z := z0 + 0.5
	while z <= z1 - 0.5 + 0.001:
		var skipped := false
		for s: Array in skip:
			if z > float(s[0]) and z < float(s[1]):
				skipped = true
		var a: float = hi.call(z)
		var b: float = lo.call(z)
		var top := maxf(a, b)
		var on := absf(a - b) >= 3.0 and not skipped
		# (the rail stands on whichever side is higher)
		var xx := x + (inset if a >= b else -inset)
		if on:
			run.append(Vector3(xx, top, z))
		if (not on or z + 1.0 > z1 - 0.5) and run.size() >= 2:
			# Straight pieces where flat, short ones where sloping.
			var pts: Array = [run[0]]
			for k in range(1, run.size() - 1):
				var p0: Vector3 = run[k - 1]
				var p1: Vector3 = run[k]
				var p2: Vector3 = run[k + 1]
				if absf((p1.y - p0.y) - (p2.y - p1.y)) > 0.01 or absf(p1.x - p0.x) > 0.01:
					pts.append(p1)
			pts.append(run[run.size() - 1])
			_rails(pts)
		if not on:
			run.clear()
		z += 1.0


## The quay-edge railing at x along z0..z1, with gaps.
func _quay_rail(x: float, gaps: Array, z0: float, z1: float) -> void:
	var cuts: Array = [z0]
	var sorted := gaps.duplicate()
	sorted.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for gp: Array in sorted:
		cuts.append(float(gp[0]))
		cuts.append(float(gp[1]))
	cuts.append(z1)
	for k in range(0, cuts.size(), 2):
		var a: float = cuts[k]
		var b: float = cuts[k + 1]
		if b - a > 0.5:
			_rail(Vector3(x, DOCK, a + 0.2), Vector3(x, DOCK, b - 0.2))


func _piles(r: Rect2, parent: Node) -> void:
	var piles: Array = []
	var x := r.position.x + 1.0
	while x < r.end.x:
		var z := r.position.y + 1.0
		while z < r.end.y:
			piles.append(Transform3D(Basis.from_scale(Vector3(0.45, DOCK - BED, 0.45)), Vector3(x, (DOCK + BED) * 0.5 - 0.3, z)))
			z += 3.5
		x += 3.5
	_scatter("Piles", _cyl(1.0, 1.0, -1.0, 8), _mat(Color(0.3, 0.22, 0.15), 0.9), piles, [], parent)


## A timber pad on piles out into the river from a quay (side -1 = the
## west bank, 1 = the east), railed round.
func _dockhead(node_name: String, z0: float, z1: float, side: float, parent: Node) -> void:
	var x0 := side * RX
	var x1 := x0 - side * 8.0
	var xa := minf(x0, x1)
	var xb := maxf(x0, x1)
	_blk(node_name, xa, xb, DOCK - 0.6, DOCK, z0, z1, planks, parent, "wood")
	_piles(Rect2(xa, z0, 8, z1 - z0), parent)
	_rails([Vector3(x0, DOCK, z0 + 0.1), Vector3(x1 + side * 0.1, DOCK, z0 + 0.1), Vector3(x1 + side * 0.1, DOCK, z1 - 0.1), Vector3(x0, DOCK, z1 - 0.1)])
	_own(_mi("LifeRing", _cyl(0.7, 0.2, -1.0, 16), _mat(Color(0.95, 0.4, 0.1), 0.5), Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(x1 + side * 0.3, DOCK + 1.6, (z0 + z1) * 0.5))), parent)
	_lamp(Vector3(x1 + side * 0.5, DOCK, z1 - 0.6), parent, 6.0)


# ================================================================ the crossing
func _crossing(g0: Node) -> void:
	var g := _group("Crossing", g0)
	# West dock -> gangway -> platform A -> gangway -> platform B -> gangway
	# -> east dock, all at dock level, railed both sides.
	var gw := 4.5
	var plat := 8.0
	var parts := [[-RX, -14.0, gw], [-14.0, -4.0, plat], [-4.0, 4.0, gw], [4.0, 14.0, plat], [14.0, RX, gw]]
	var k := 0
	for p: Array in parts:
		var xa: float = p[0]
		var xb: float = p[1]
		var hw: float = p[2]
		var mat: Material = planks if hw < 5.0 else gdeck
		_blk("Span%d" % k, xa, xb, DOCK - 0.7, DOCK, CROSS_Z - hw, CROSS_Z + hw, mat, g, "wood" if hw < 5.0 else "metal")
		if hw < 5.0:
			# Steel girders under the gangways.
			for s: float in [-1.0, 1.0]:
				_vis("Girder", xa, xb, DOCK - 1.6, DOCK - 0.7, CROSS_Z + s * (hw - 0.4) - 0.3, CROSS_Z + s * (hw - 0.4) + 0.3, steel, g)
		else:
			_piles(Rect2(xa, CROSS_Z - hw, xb - xa, hw * 2.0), g)
			# A yellow edge strip on the platforms.
			_vis("PlatEdge", xa, xb, DOCK, DOCK + 0.02, CROSS_Z - hw, CROSS_Z - hw + 0.4, yellow, g)
			_vis("PlatEdge", xa, xb, DOCK, DOCK + 0.02, CROSS_Z + hw - 0.4, CROSS_Z + hw, yellow, g)
		k += 1
	# Railings: along the gangways, round the platforms (open where the
	# gangways meet them).
	for s: float in [-1.0, 1.0]:
		var zg := CROSS_Z + s * (gw - 0.1)
		var zp := CROSS_Z + s * (plat - 0.1)
		_rail(Vector3(-RX + 0.2, DOCK, zg), Vector3(-14.0, DOCK, zg))
		_rail(Vector3(-4.0, DOCK, zg), Vector3(4.0, DOCK, zg))
		_rail(Vector3(14.0, DOCK, zg), Vector3(RX - 0.2, DOCK, zg))
		for pa: Array in [[-14.0, -4.0], [4.0, 14.0]]:
			var xa: float = pa[0]
			var xb: float = pa[1]
			_rail(Vector3(xa + 0.1, DOCK, zp), Vector3(xb - 0.1, DOCK, zp))
			_rail(Vector3(xa + 0.1, DOCK, CROSS_Z + s * gw), Vector3(xa + 0.1, DOCK, zp))
			_rail(Vector3(xb - 0.1, DOCK, CROSS_Z + s * gw), Vector3(xb - 0.1, DOCK, zp))
	# Cover on the platforms: a service hut on A's north side, crates on B's
	# south side (plenty of room round them).
	# (both fill their side of the platform rail to rail: no slots)
	_blk("ServiceHut", -13.8, -4.2, DOCK, DOCK + 3.2, CROSS_Z - 7.8, CROSS_Z - 4.7, _mat(Color(0.3, 0.45, 0.6), 0.7, 0.2), g, "metal")
	_vis("HutRoof", -14.0, -4.0, DOCK + 3.2, DOCK + 3.5, CROSS_Z - 8.0, CROSS_Z - 4.4, _mat(Color(0.8, 0.8, 0.78), 0.6, 0.4), g)
	_vis("HutDoor", -10.0, -8.4, DOCK, DOCK + 2.4, CROSS_Z - 4.66, CROSS_Z - 4.6, iron, g)
	_vis("HutWin", -7.4, -5.0, DOCK + 1.2, DOCK + 2.4, CROSS_Z - 4.66, CROSS_Z - 4.6, lit_glass, g)
	_blk("Crates", 4.2, 13.8, DOCK, DOCK + 2.4, CROSS_Z + 4.7, CROSS_Z + 7.8, planks, g, "wood")
	_vis("CratesTop", 6.0, 10.0, DOCK + 2.4, DOCK + 4.2, CROSS_Z + 5.0, CROSS_Z + 7.4, planks, g)
	_col("CratesTopCol", Vector3(4.0, 1.8, 2.4), Transform3D(Basis.IDENTITY, Vector3(8.0, DOCK + 3.3, CROSS_Z + 6.2)), g, "wood")
	# Lamps at the platforms' corners, lifebuoys.
	for x: float in [-13.0, -5.0, 5.0, 13.0]:
		_lamp(Vector3(x, DOCK, CROSS_Z + (7.4 if x < 0 else -7.4)), g, 6.0)
	_own(_mi("SafeSign", _box(Vector3(0.1, 1.4, 3.0)), _mat(Color(0.2, 0.7, 0.35), 0.5, 0.0, 0.6), Transform3D(Basis.IDENTITY, Vector3(-RX - 0.4, DOCK + 2.6, CROSS_Z - 6.0))), g)
	_own(_mi("SafeSign", _box(Vector3(0.1, 1.4, 3.0)), _mat(Color(0.2, 0.7, 0.35), 0.5, 0.0, 0.6), Transform3D(Basis.IDENTITY, Vector3(RX + 0.4, DOCK + 2.6, CROSS_Z + 6.0))), g)


# ================================================================ the barge
func _barge(g0: Node) -> void:
	var g := _group("Barge", g0)
	var b := BARGE
	# The hull (sides down into the water), a flat steel deck you land on.
	_blk("BargeDeck", b.position.x, b.end.x, BARGE_Y - 0.5, BARGE_Y, b.position.y, b.end.y, _tex_mat(Color(0.4, 0.27, 0.18), "asphalt", 0.12, 0.8), g, "metal")
	_vis("BargeHull", b.position.x + 0.1, b.end.x - 0.1, WATER - 0.8, BARGE_Y - 0.5, b.position.y + 0.1, b.end.y - 0.1, _mat(Color(0.2, 0.25, 0.3), 0.7, 0.3), g)
	_vis("BargeStripe", b.position.x, b.end.x, BARGE_Y - 0.9, BARGE_Y - 0.5, b.position.y - 0.05, b.end.y + 0.05, red, g)
	# A low bulwark all round but the plank (a car that makes the jump
	# clears it; one that's on board doesn't roll off).
	var bw := _mat(Color(0.2, 0.25, 0.3), 0.7, 0.3)
	for z: float in [b.position.y + 0.3, b.end.y - 0.3]:
		_blk("Bulwark", b.position.x, b.end.x, BARGE_Y, BARGE_Y + 0.7, z - 0.3, z + 0.3, bw, terrain, "metal")
	_blk("BulwarkW", b.position.x, b.position.x + 0.6, BARGE_Y, BARGE_Y + 0.4, b.position.y + 0.6, b.end.y - 0.6, bw, terrain, "metal")
	for zz: Array in [[b.position.y + 0.6, 65.0], [75.0, b.end.y - 0.6]]:
		_blk("BulwarkE", b.end.x - 0.6, b.end.x, BARGE_Y, BARGE_Y + 0.7, float(zz[0]), float(zz[1]), bw, terrain, "metal")
	# The wheelhouse on the north side, a cargo stack on the south side.
	_blk("Wheelhouse", b.end.x - 6.6, b.end.x - 0.6, BARGE_Y, BARGE_Y + 4.0, b.position.y + 0.6, b.position.y + 4.6, white, g, "metal")
	_vis("WheelGlass", b.end.x - 6.65, b.end.x - 0.55, BARGE_Y + 2.6, BARGE_Y + 3.6, b.position.y + 0.55, b.position.y + 4.65, dark_glass, g)
	_container("Cargo", Vector3(b.position.x + 11.0, BARGE_Y + 1.4, b.end.y - 2.4), 0.0, Vector3(8.0, 2.8, 3.2), Color(0.85, 0.45, 0.15), g)
	# Landing stripes at the west end.
	for k in 4:
		_vis("LandStripe", b.position.x + 0.5 + k * 1.6, b.position.x + 1.3 + k * 1.6, BARGE_Y, BARGE_Y + 0.02, b.position.y + 5.0, b.end.y - 5.0, yellow if k % 2 == 0 else black, g)
	# The gangplank to the east dock.
	_slope_x("Gangplank", b.end.x - 0.5, RX, 65.0, 75.0, BARGE_Y, DOCK, BARGE_Y - 0.4, planks, g, "wood")
	_rail(Vector3(b.end.x, BARGE_Y, 65.1), Vector3(RX, DOCK, 65.1), 1.0)
	_rail(Vector3(b.end.x, BARGE_Y, 74.9), Vector3(RX, DOCK, 74.9), 1.0)
	# Mooring lines to the east quay.
	for z: float in [63.0, 77.0]:
		_tube("Mooring", [Vector3(b.end.x - 0.5, BARGE_Y + 0.6, z), Vector3((b.end.x + RX) * 0.5, BARGE_Y + 0.1, z), Vector3(RX - 1.0, DOCK + 0.8, z)], 0.07, _mat(Color(0.75, 0.68, 0.5), 0.9), g)


# ================================================================ the bridge
func _bridge(g0: Node) -> void:
	var g := _group("Bridge", g0)
	var deck_m := _tex_mat(Color(0.36, 0.36, 0.37), "asphalt", 0.09, 0.6)
	# The approach ramp (an embankment between stone walls) up from the
	# avenue, then the viaduct deck out over the drive, the terraces and the
	# river.
	_slope_x("Approach", EMB0, EMB1, BZ0, BZ1, 0.0, DECK, -0.5, deck_m, g, "asphalt")
	# (its walls: brownstone faces just outside the ramp's sides)
	for s: float in [-1.0, 1.0]:
		var z := BZ0 - 0.4 if s < 0.0 else BZ1 + 0.4
		var wp := PackedVector3Array([Vector3(EMB0, -0.3, z - 0.4), Vector3(EMB1, -0.3, z - 0.4), Vector3(EMB0, -0.3, z + 0.4), Vector3(EMB1, -0.3, z + 0.4),
			Vector3(EMB0, 0.3, z - 0.4), Vector3(EMB1, DECK + 0.3, z - 0.4), Vector3(EMB0, 0.3, z + 0.4), Vector3(EMB1, DECK + 0.3, z + 0.4)])
		_hull_body("ApproachWall", wp, Transform3D.IDENTITY, brown, g)
	_blk("Abutment", EMB1 - 0.5, EMB1 + 1.0, -0.5, DECK - 1.5, BZ0 - 0.8, BZ1 + 0.8, brown, g)
	_blk("Viaduct", EMB1, KICK0 - 2.0, DECK - 1.5, DECK, BZ0, BZ1, deck_m, g, "asphalt")
	# The last span: only its middle is left (the launch slab), the sides
	# broken off.
	_blk("LastSpan", KICK0 - 2.0, LIPX, DECK - 1.5, DECK, BZC - KW * 0.5, BZC + KW * 0.5, deck_m, g, "asphalt")
	_kicker("LaunchRamp", Vector3(KICK0, DECK, BZC), -PI * 0.5, LIPX - KICK0, KW, KICK_H, _tex_mat(Color(0.55, 0.54, 0.5), "stone", 0.18), g, 0.0, "concrete")
	# Rebar and a broken lip at the ends.
	var rb: Array = []
	for k in 30:
		var z := rng.randf_range(BZ0, BZ1)
		var x := LIPX if absf(z - BZC) < KW * 0.5 else KICK0 - 2.0
		var dir := Vector3(rng.randf_range(0.6, 1.0), rng.randf_range(-0.6, 0.2), rng.randf_range(-0.3, 0.3)).normalized()
		var l := rng.randf_range(0.8, 2.2)
		rb.append(Transform3D(Basis(Quaternion(Vector3.UP, dir)) * Basis.from_scale(Vector3(0.06, l, 0.06)), Vector3(x, DECK - rng.randf_range(0.3, 1.2), z) + dir * l * 0.5))
	_scatter("BridgeRebar", _cyl(1.0, 1.0, -1.0, 5), rust, rb, [], g)
	# Piers and arches: walls across the bridge on the band lines, round
	# columns over the drive, the quay pier, one in the water.
	for px: Array in [[-44.0, 0.0], [-33.0, DOCK], [-RX - 1.0, DOCK]]:
		var x: float = px[0]
		var foot: float = px[1]
		_blk("Pier", x - 0.8, x + 0.8, foot, DECK - 1.5, BZ0 + 0.3, BZ1 - 0.3, brown, g)
	_blk("RiverPier", -13.5, -10.5, BED, DECK - 1.5, BZ0 + 0.3, BZ1 - 0.3, brown, g)
	_vis("PierCut", -14.0, -10.0, WATER - 0.3, WATER + 1.0, BZ0, BZ1, _mat(Color(0.3, 0.26, 0.22), 0.9), g)
	for z: float in [-40.0, -32.0, -24.0]:
		_solid_cyl("Column", 1.2, DECK - 1.5, Vector3(-59.0, (DECK - 1.5) * 0.5, z), brown, g)
	# Arches under the deck between the piers (looks: the vault in strips).
	var vault: Array = []
	var spandrel: Array = []
	for sp: Array in [[-33.0, -RX - 1.0, 1.0], [-RX - 1.0, -13.5, 2.0], [-10.5, -3.0, 2.0]]:
		var xa: float = sp[0]
		var xb: float = sp[1]
		var rise: float = sp[2]
		var spring := DECK - 1.5 - maxf(rise, 0.5) - 0.2
		var n := int((xb - xa) / 0.5)
		for k in n:
			var t := (k + 0.5) / n
			var x := lerpf(xa, xb, t)
			var y := spring + maxf(rise, 0.5) * sin(t * PI)
			var top := DECK - 1.5
			if xb > -3.5 and t > 0.55:
				continue   # (the broken half arch)
			vault.append(Transform3D(Basis.from_scale(Vector3(0.52, 0.5, BZ1 - BZ0 - 0.6)), Vector3(x, y - 0.25, BZC)))
			for zf: float in [BZ0 + 0.05, BZ1 - 0.05]:
				spandrel.append(Transform3D(Basis.from_scale(Vector3(0.52, top - y + 0.01, 0.5)), Vector3(x, (top + y) * 0.5, zf)))
	_scatter("Vault", _box(Vector3.ONE), _mat(Color(0.42, 0.28, 0.22), 0.9), vault, [], g)
	_scatter("Spandrel", _box(Vector3.ONE), brown, spandrel, [], g)
	# The fascia band and the balustrade along both sides, to the kicker.
	for s: float in [-1.0, 1.0]:
		var z := BZ0 - 0.25 if s < 0.0 else BZ1 + 0.25
		_vis("Fascia", EMB1, KICK0 - 2.0, DECK - 1.6, DECK + 0.1, z - 0.3, z + 0.3, _mat(Color(0.62, 0.45, 0.35), 0.85), g)
		_rails([Vector3(EMB0 + 8.0, 8.0 / 48.0 * 8.0 + 0.3, z), Vector3(EMB1, DECK + 0.3, z), Vector3(EMB1 + 0.6, DECK, z), Vector3(KICK0 - 2.2, DECK, z)], 1.2)
		# Stone posts every 8 m.
		var x := EMB1
		while x < KICK0 - 3.0:
			_blk("BalPost", x - 0.5, x + 0.5, DECK, DECK + 1.6, z - 0.5, z + 0.5, brown, terrain)
			_own(_mi("PostLamp", _sphere(0.4, 10), lamp_m, Transform3D(Basis.IDENTITY, Vector3(x, DECK + 2.0, z))), g)
			x += 12.0
	# The broken deck either side of the launch slab: jersey barriers.
	_jersey(Vector3(KICK0 - 2.6, DECK, BZ0 + 0.4), Vector3(KICK0 - 2.6, DECK, BZC - KW * 0.5 - 0.2), g)
	_jersey(Vector3(KICK0 - 2.6, DECK, BZC + KW * 0.5 + 0.2), Vector3(KICK0 - 2.6, DECK, BZ1 - 0.4), g)
	# Low barriers along the launch slab's sides (it's narrow there).
	for s: float in [-1.0, 1.0]:
		var z := BZC + s * (KW * 0.5 - 0.15)
		_rail(Vector3(KICK0 - 2.0, DECK, z), Vector3(KICK0, DECK, z), 0.9)
		_rail(Vector3(KICK0, DECK, z), Vector3(LIPX - 0.3, DECK + KICK_H * 0.95, z), 0.9)
	# The commitment line, the speed-band lights and the arrows.
	_commit(g)
	# The cracked deck over the quay: crack paint, dust, a sagging lamp
	# gantry that drops its lamp head on whoever's under it.
	var crack := _mat(Color(0.08, 0.08, 0.08), 0.9)
	for k in 9:
		var p := Vector3(rng.randf_range(-36, -20), DECK + 0.015, rng.randf_range(BZ1 - 6.0, BZ1 - 0.8))
		_own(_mi("Crack", _box(Vector3(rng.randf_range(2.0, 4.5), 0.02, 0.12)), crack, Transform3D(Basis(Vector3.UP, rng.randf() * PI), p)), g)
	for k in 6:
		var p := Vector3(rng.randf_range(-36, -20), DECK + 0.016, rng.randf_range(BZ1 - 6.0, BZ1 - 0.8))
		_own(_mi("CrackPaint", _box(Vector3(2.4, 0.02, 0.3)), _mat(Color(1.0, 0.45, 0.1), 0.7), Transform3D(Basis(Vector3.UP, rng.randf() * PI), p)), g)
	var dust := Weapons.puffs(Color(0.7, 0.66, 0.6, 0.35), 14, 3.0, 1.0)
	dust.direction = Vector3.DOWN
	dust.gravity = Vector3(0, -2, 0)
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(6, 0.3, 2)
	dust.position = Vector3(-28, DECK - 1.8, BZ1 - 3.0)
	dust.name = "UnderDust"
	_own(dust, g)
	dust.emitting = true
	_solid_cyl("GantryPole", 0.3, 9.0, Vector3(-26, DECK + 4.5, BZ1 - 0.5), steel, g)
	_own(_mi("GantryArm", _box(Vector3(0.4, 0.4, 6.5)), steel, Transform3D(Basis(Vector3.RIGHT, 0.18), Vector3(-26, DECK + 8.4, BZ1 - 3.6))), g)
	var head := Node3D.new()
	head.name = "LampHead"
	head.add_child(_mi("Head", _box(Vector3(1.6, 0.8, 2.6)), steel))
	head.add_child(_mi("Glow", _box(Vector3(1.3, 0.1, 2.2)), lamp_m, Transform3D(Basis.IDENTITY, Vector3(0, -0.42, 0))))
	head.position = Vector3(0, 7.6, 0)
	_blast("FallingLamp", "drop", Vector3(-26, DECK, BZ1 - 6.2), g, {"trigger": 4.5, "radius": 4.5, "damage": 22.0, "knock": 6.0, "warn": 1.2, "rearm": 18.0, "drop_height": 7.2}, head)
	# A bus slewed across the north side (cover), a burning car on the
	# south side (it bursts when you get close), a buckled slab.
	_bus("BridgeBus", Vector3(-50, DECK, BZ0 + 3.6), PI * 0.5 + 0.05, Color(0.85, 0.62, 0.1), g)
	_wreck("BurningCar", Vector3(-64, DECK, BZ1 - 3.4), PI * 0.5, Color(0.3, 0.3, 0.32), g)
	_blast("BurningCarBlast", "car", Vector3(-64, DECK, BZ1 - 3.4), g, {"trigger": 7.0, "radius": 9.0, "damage": 24.0, "knock": 10.0, "rearm": 26.0})
	_curb("BuckledSlab", Vector3(-69, DECK, BZ0 + 3.2), 0.08, Vector3(8, 0.5, 4), _tex_mat(Color(0.5, 0.5, 0.48), "stone", 0.2), g, 0.4)
	# The cover island (a planter median with a lamp, weapons by it).
	_blk("CoverIsland", -37.0, -29.0, DECK, DECK + 1.2, BZ0 + 0.6, BZ0 + 4.6, brown, g)
	_vis("IslandSoil", -36.6, -29.4, DECK + 1.2, DECK + 1.3, BZ0 + 1.0, BZ0 + 4.2, _mat(Color(0.25, 0.18, 0.1), 1.0), g)
	_kit_scatter("IslandShrubs", KIT_BUSHES, [Transform3D(Basis.from_scale(Vector3.ONE * 2.4), Vector3(-35, DECK + 1.3, BZ0 + 2.6)), Transform3D(Basis.from_scale(Vector3.ONE * 2.0), Vector3(-31, DECK + 1.3, BZ0 + 2.6))], [], g, 1.0, true)
	# Barriers dividing the deck (with gaps, nothing to get stuck in).
	_jersey(Vector3(-52, DECK, BZ1 - 1.6), Vector3(-45, DECK, BZ1 - 4.4), g)
	# A giant pigeon on the balustrade.
	_pigeon(Vector3(-86, 8.0 * (-86.0 - EMB0) / 48.0 + 1.5, BZ0 - 0.25), 0.5, g)
	# Shops in the viaduct's arches (both sides, x -92..-76).
	for s: float in [-1.0, 1.0]:
		var zf := BZ0 - 0.85 if s < 0.0 else BZ1 + 0.85
		var x := -92.0
		var k := 0
		while x < -77.0:
			var col: Color = [Color(0.72, 0.16, 0.14), Color(0.18, 0.42, 0.3), Color(0.2, 0.3, 0.6)][k % 3]
			_vis("ShopFront", x + 0.6, x + 5.4, 0.0, 4.2, zf - 0.08, zf + 0.08, dark_glass if k % 2 == 0 else lit_glass, g)
			var aw := Basis(Vector3.RIGHT, s * 0.35)
			_own(_mi("Awning", _box(Vector3(5.2, 0.12, 2.2)), _mat(col, 0.7), Transform3D(aw, Vector3(x + 3.0, 4.9, zf + s * 1.0))), g)
			x += 6.0
			k += 1


## The run-up: chevrons down the launch lane that light the way, the
## commitment line, a gantry with the speed band (red / amber / green
## lamps and a turbo flame icon), and the high-contrast target across the
## gap on the garage roof (in _garage_roof).
func _commit(g: Node) -> void:
	var chev: Array = []
	var x := EMB1 + 2.0
	while x < KICK0 - 3.0:
		for s: float in [-1.0, 1.0]:
			chev.append(Transform3D(Basis(Vector3.UP, s * 0.75) * Basis.from_scale(Vector3(3.2, 0.03, 0.55)), Vector3(x, DECK + 0.02, BZC + s * 1.3)))
		x += 6.0
	_scatter("LaneChevrons", _box(Vector3.ONE), amber, chev, [], g, false)
	# The commitment line across the lane: red and white blocks.
	var k := 0
	var z := BZC - KW * 0.5
	while z < BZC + KW * 0.5:
		_vis("CommitLine", -42.0, -40.0, DECK, DECK + 0.03, z, z + 1.0, red if k % 2 == 0 else white, g)
		z += 1.0
		k += 1
	# The speed band painted up the lane: red, then amber, then green.
	for band: Array in [[-74.0, -62.0, Color(0.85, 0.15, 0.1)], [-62.0, -50.0, Color(1.0, 0.6, 0.1)], [-50.0, -42.0, Color(0.2, 0.85, 0.3)]]:
		_vis("SpeedBand", float(band[0]), float(band[1]), DECK, DECK + 0.025, BZC - KW * 0.5, BZC - KW * 0.5 + 0.6, _mat(band[2], 0.6, 0.0, 0.8), g)
		_vis("SpeedBand", float(band[0]), float(band[1]), DECK, DECK + 0.025, BZC + KW * 0.5 - 0.6, BZC + KW * 0.5, _mat(band[2], 0.6, 0.0, 0.8), g)
	# The gantry over the deck at the line.
	for zz: float in [BZ0 + 0.9, BZ1 - 0.9]:
		_solid_cyl("GantryLeg", 0.35, 8.0, Vector3(-41, DECK + 4.0, zz), steel, terrain)
	_vis("GantryBeam", -41.6, -40.4, DECK + 7.6, DECK + 8.6, BZ0 + 0.6, BZ1 - 0.6, steel, g)
	_vis("GantryBoard", -41.3, -40.9, DECK + 5.2, DECK + 7.6, BZC - 5.0, BZC + 5.0, _mat(Color(0.08, 0.1, 0.14), 0.6), g)
	var cols := [Color(1.0, 0.15, 0.1), Color(1.0, 0.65, 0.1), Color(0.2, 1.0, 0.35)]
	for i in 3:
		_own(_mi("BandLamp", _sphere(0.7, 12), _mat(cols[i], 0.3, 0.0, 3.0), Transform3D(Basis.IDENTITY, Vector3(-41.4, DECK + 6.4, BZC - 3.4 + i * 1.7))), g)
	# The turbo icon: a flame (two orange cones) and an arrow.
	_own(_mi("Flame", _cyl(0.9, 1.8, 0.0, 10), _mat(Color(1.0, 0.45, 0.05), 0.4, 0.0, 2.5), Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(-41.45, DECK + 6.4, BZC + 2.6))), g)
	_own(_mi("FlameCore", _cyl(0.5, 1.2, 0.0, 10), _mat(Color(1.0, 0.85, 0.3), 0.4, 0.0, 3.0), Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(-41.5, DECK + 6.4, BZC + 2.8))), g)
	_light("GantryLight", Vector3(-43, DECK + 6.0, BZC), Color(1.0, 0.7, 0.4), 1.6, 18.0, g)


## A giant city pigeon (looks only).
func _pigeon(at: Vector3, yaw: float, g: Node, sc := 1.0) -> void:
	var b := Basis(Vector3.UP, yaw).scaled(Vector3.ONE * sc)
	var grey := _mat(Color(0.5, 0.52, 0.58), 0.8)
	var neck := _mat(Color(0.35, 0.5, 0.48), 0.5, 0.3)
	_own(_mi("PigeonBody", _sphere(1.0, 14), grey, Transform3D(b * Basis.from_scale(Vector3(1.1, 1.0, 1.6)), at + Vector3.UP * 1.2)), g)
	_own(_mi("PigeonNeck", _sphere(0.7, 12), neck, Transform3D(b, at + b * Vector3(0, 2.0, -1.0))), g)
	_own(_mi("PigeonHead", _sphere(0.55, 12), grey, Transform3D(b, at + b * Vector3(0, 2.6, -1.4))), g)
	_own(_mi("PigeonBeak", _cyl(0.14, 0.5, 0.0, 6), _mat(Color(0.9, 0.75, 0.4), 0.6), Transform3D(b * Basis(Vector3.RIGHT, -PI * 0.5), at + b * Vector3(0, 2.55, -2.05))), g)
	_own(_mi("PigeonTail", _box(Vector3(1.2, 0.2, 1.4)), _mat(Color(0.3, 0.3, 0.34), 0.8), Transform3D(b * Basis(Vector3.RIGHT, 0.4), at + b * Vector3(0, 1.0, 1.9))), g)
	for s: float in [-1.0, 1.0]:
		_own(_mi("PigeonEye", _sphere(0.12, 8), _mat(Color(0.95, 0.5, 0.1), 0.4), Transform3D(b, at + b * Vector3(s * 0.42, 2.72, -1.6))), g)
		_own(_mi("PigeonLeg", _cyl(0.06, 0.6, -1.0, 6), _mat(Color(0.85, 0.4, 0.35), 0.6), Transform3D(b, at + b * Vector3(s * 0.4, 0.2, -0.1))), g)


# ================================================================ downtown
func _downtown(g0: Node) -> void:
	var g := _group("Downtown", g0)
	# The streets (x -136..-44 down to the park, the drive along the river).
	_floor("Streets", Rect2(X0, Z0, -44.0 - X0, 6.0 - Z0), 0.0, asphalt, g, "asphalt", 0.6)
	_floor("Drive", Rect2(-74, 6, 30, Z1 - 6), 0.0, asphalt, g, "asphalt", 0.6)
	# Sidewalk strips (paint level) along the drive's river side and round
	# the block.
	var sw := _mat(Color(0.62, 0.6, 0.56), 0.9)
	_vis("RiverWalk", -48.0, -44.0, 0.0, 0.02, Z0, Z1, sw, g)
	_vis("BlockWalk", -120.0, -88.0, 0.0, 0.02, -82.0, -54.0, sw, g)
	# Lane lines.
	var dash: Array = []
	var z := Z0 + 4.0
	while z < Z1 - 4.0:
		if z < BZ0 - 2.0 or z > BZ1 + 2.0:
			dash.append(Transform3D(Basis.from_scale(Vector3(0.35, 0.02, 3.5)), Vector3(-59.0 if z > BZ1 else -62.0, 0.015, z)))
		z += 8.0
	var x := X0 + 4.0
	while x < -76.0:
		dash.append(Transform3D(Basis.from_scale(Vector3(3.5, 0.02, 0.35)), Vector3(x, 0.015, -7.0)))
		dash.append(Transform3D(Basis.from_scale(Vector3(3.5, 0.02, 0.35)), Vector3(x, 0.015, -86.0)))
		x += 8.0
	_scatter("Dashes", _box(Vector3.ONE), _mat(Color(0.92, 0.8, 0.3), 0.7), dash, [], g, false)
	# Crosswalk stripes at the avenue / Main Street corner.
	var zebra: Array = []
	for k in 7:
		zebra.append(Transform3D(Basis.from_scale(Vector3(1.0, 0.02, 7.0)), Vector3(-118.0 + k * 2.0, 0.016, 2.0)))
		zebra.append(Transform3D(Basis.from_scale(Vector3(7.0, 0.02, 1.0)), Vector3(-80.0, 0.016, -60.0 + k * 2.0)))
	_scatter("Zebra", _box(Vector3.ONE), _mat(Color(0.9, 0.9, 0.86), 0.7), zebra, [], g, false)
	# The block (a glass and limestone office tower), shops round its foot.
	var blk := Rect2(-116, -78, 24, 20)
	_blk("Tower", blk.position.x, blk.end.x, 0.0, 64.0, blk.position.y, blk.end.y, lime, terrain)
	_windows(blk, 7.0, 62.0, 4.0, 3.2)
	_vis("TowerCrown", blk.position.x - 0.6, blk.end.x + 0.6, 64.0, 65.4, blk.position.y - 0.6, blk.end.y + 0.6, _mat(Color(0.75, 0.72, 0.64), 0.7), g)
	_vis("TowerBase", blk.position.x - 0.3, blk.end.x + 0.3, 0.0, 5.8, blk.position.y - 0.3, blk.end.y + 0.3, _mat(Color(0.3, 0.26, 0.24), 0.6), g)
	for f: Array in [[Vector2(blk.position.x, blk.end.y), Vector2(blk.end.x, blk.end.y), Vector2(0, 1)], [Vector2(blk.end.x, blk.position.y), Vector2(blk.end.x, blk.end.y), Vector2(1, 0)], [Vector2(blk.position.x, blk.position.y), Vector2(blk.end.x, blk.position.y), Vector2(0, -1)]]:
		_storefronts(f[0], f[1], f[2], 0.3, g)
	# Shops along the north boundary and the west avenue's buildings are
	# in _boundary. Street furniture:
	_bus("DowntownBus", Vector3(-104, 0, -50.5), PI * 0.5, Color(0.2, 0.45, 0.75), g)
	_bus("MainStreetBus", Vector3(-90, 0, -12.5), -PI * 0.5 + 0.12, Color(0.85, 0.62, 0.1), g, true)
	_blast("BusBlast", "car", Vector3(-90, 0, -12.5), g, {"trigger": 8.0, "radius": 10.0, "damage": 24.0, "knock": 11.0, "rearm": 28.0})
	_wreck("TaxiN", Vector3(-126, 0, -68), 0.1, Color(0.95, 0.75, 0.1), g)
	_wreck("CarN2", Vector3(-84, 0, -84), PI * 0.5 + 0.3, Color(0.6, 0.1, 0.12), g)
	_wreck("CarMain", Vector3(-118, 0, -12), -PI * 0.5 - 0.2, Color(0.25, 0.3, 0.38), g)
	_wreck("CarDrive", Vector3(-52, 0, 4), 0.15, Color(0.85, 0.85, 0.82), g)
	_wreck("CarDriveS", Vector3(-66, 0, 70), -0.2, Color(0.15, 0.35, 0.25), g)
	# Dumpsters (pushed against walls), cones and roadwork on Main Street.
	for d: Array in [[Vector3(-110.0, 0, -79.5), 0.0], [Vector3(-95.0, 0, -56.5), 0.0]]:
		_dumpster(d[0], d[1], g)
	# Roadwork: a dug-up patch behind barriers, a steel plate, a digger arm.
	_jersey(Vector3(-110, 0, -1.5), Vector3(-98, 0, -1.5), g)
	_vis("Dug", -109.0, -99.0, 0.0, 0.03, 0.0, 5.0, _mat(Color(0.32, 0.24, 0.16), 1.0), g)
	_curb("SteelPlate", Vector3(-104, 0, -6.0), 0.0, Vector3(6, 0.12, 4), _mat(Color(0.4, 0.4, 0.42), 0.4, 0.8), g, 0.08)
	var cones: Array = []
	for c: Vector3 in [Vector3(-112, 0, -4), Vector3(-96, 0, -4), Vector3(-74, 0, -50), Vector3(-130, 0, -40), Vector3(-130, 0, -24), Vector3(-70, 0, -14)]:
		cones.append(Transform3D(Basis.from_scale(Vector3(0.5, 1.1, 0.5)), c + Vector3.UP * 0.55))
	_scatter("Cones", _cyl(1.0, 1.0, 0.15, 10), _mat(Color(1.0, 0.45, 0.1), 0.6), cones, [], g)
	# Emergency lamps (flashing orange on the barriers).
	for p: Vector3 in [Vector3(-110, 1.3, -1.5), Vector3(-98, 1.3, -1.5), Vector3(-52, DECK + 1.3, BZ1 - 1.6), Vector3(-45, DECK + 1.3, BZ1 - 4.4)]:
		_own(_mi("Beacon", _sphere(0.28, 8), amber, Transform3D(Basis.IDENTITY, p)), g)
	# Street lamps and traffic lights.
	for p: Vector3 in [Vector3(-133, 0, -88), Vector3(-133, 0, -60), Vector3(-133, 0, -12), Vector3(-100, 0, -89), Vector3(-77, 0, -89), Vector3(-77, 0, -56), Vector3(-120, 0, 3), Vector3(-90, 0, 3), Vector3(-44.5, 0, -80), Vector3(-44.5, 0, -56), Vector3(-44.5, 0, -8), Vector3(-44.5, 0, 20), Vector3(-44.5, 0, 50), Vector3(-44.5, 0, 86)]:
		_lamp(p, g)
	for p: Vector3 in [Vector3(-120.5, 0, -55), Vector3(-87.5, 0, -81)]:
		_solid_cyl("SignalPole", 0.25, 7.0, p + Vector3.UP * 3.5, iron, g)
		_own(_mi("SignalHead", _box(Vector3(0.8, 2.2, 0.8)), iron, Transform3D(Basis.IDENTITY, p + Vector3(0, 6.2, 0))), g)
		for k in 3:
			var c: Color = [Color(1, 0.15, 0.1), Color(1, 0.7, 0.1), Color(0.2, 1, 0.3)][k]
			_own(_mi("SignalLamp", _sphere(0.22, 8), _mat(c, 0.4, 0.0, 2.0 if k == 0 else 0.2), Transform3D(Basis.IDENTITY, p + Vector3(0, 6.9 - k * 0.65, 0.42))), g)
	# Fire hydrants.
	for p: Vector3 in [Vector3(-90, 0, -57), Vector3(-121, 0, -20), Vector3(-47, 0, 34)]:
		_solid_cyl("Hydrant", 0.4, 1.1, p + Vector3.UP * 0.55, red, g)


## Shop windows and awnings along a block's face from a to b (looks only).
func _storefronts(a: Vector2, b: Vector2, out: Vector2, off: float, g: Node) -> void:
	var l := a.distance_to(b)
	var n := int(l / 6.0)
	var along_x := absf(out.y) > 0.5
	for i in n:
		var p := a.lerp(b, (i + 0.5) / n) + out * (off + 0.05)
		var w := l / n - 1.2
		var col: Color = [Color(0.72, 0.16, 0.14), Color(0.18, 0.42, 0.3), Color(0.2, 0.3, 0.6), Color(0.85, 0.6, 0.15)][(i + int(a.x)) % 4]
		var size := Vector3(w, 3.6, 0.1) if along_x else Vector3(0.1, 3.6, w)
		_own(_mi("Shop", _box(size), lit_glass if (i + int(a.y)) % 3 == 0 else dark_glass, Transform3D(Basis.IDENTITY, Vector3(p.x, 2.2, p.y))), g)
		var bs := Basis(Vector3.UP, atan2(out.x, out.y)) * Basis(Vector3.RIGHT, 0.35)
		_own(_mi("Awning", _box(Vector3(w, 0.12, 2.2)), _mat(col, 0.7), Transform3D(bs, Vector3(p.x, 4.8, p.y) + Vector3(out.x, 0, out.y) * 1.0)), g)


func _dumpster(at: Vector3, yaw: float, g: Node) -> void:
	var b := Basis(Vector3.UP, yaw)
	_solid_box("Dumpster", Vector3(5.0, 2.6, 2.6), Transform3D(b, at + Vector3.UP * 1.3), _mat(Color(0.15, 0.4, 0.25), 0.7, 0.3), g, "metal")
	_own(_mi("Lid", _box(Vector3(5.1, 0.2, 2.8)), _mat(Color(0.1, 0.1, 0.1), 0.6), Transform3D(b * Basis(Vector3.RIGHT, -0.15), at + Vector3.UP * 2.75)), g)


# ================================================================ the park
func _park(g0: Node) -> void:
	var g := _group("Park", g0)
	_floor("Lawn", Rect2(X0, 6, -74.0 - X0, Z1 - 6), -0.04, lawn, g, "grass", 0.6)
	var path_m := CP.blocks(Color(0.8, 0.74, 0.64), Color(0.72, 0.66, 0.57), Color(0.5, 0.45, 0.4), Vector2(1.6, 0.8), 0.05)
	# Paths: the walk from the memorial arch south past the pond and the
	# carousel, the cross walk to the civic steps, the south walk.
	for r: Rect2 in [Rect2(-109, 6, 10, 80), Rect2(-114, 44, 40, 8), Rect2(-134, 80, 60, 8), Rect2(-134, 6, 60, 6)]:
		_floor("Path", r, 0.0, path_m, g, "concrete", 0.3)
	# The memorial arch (a lane through it) over the walk at the north edge.
	_memorial_arch(Vector3(-104, 0, 12), g)
	# The carousel (cover; ride up onto its deck).
	_carousel(Vector3(-90, 0, 64), g)
	# The pond (slow water), north-west.
	_puddle("Pond", Vector3(-122, -0.01, 15), Vector2(14, 8), g, false)
	_own(_mi("PondRim", _cyl(0.5, 0.12, -1.0, 32), _mat(Color(0.6, 0.58, 0.52), 0.9), Transform3D(Basis.from_scale(Vector3(15.2, 1.0, 9.2)), Vector3(-122, -0.02, 15))), g)
	# The civic steps up to the capitol terrace (west edge, z 30..70).
	_civic_steps(g)
	# Trees (clear of the paths and the carousel), benches, lamps.
	var spots := [Vector3(-84, 0, 32), Vector3(-78, 0, 42), Vector3(-120, 0, 14), Vector3(-90, 0, 18), Vector3(-76, 0, 70), Vector3(-128, 0, 74)]
	for p: Vector3 in spots:
		_tree(p, rng.randf_range(15, 20))
	for p: Vector3 in [Vector3(-111, 0, 40), Vector3(-97, 0, 22), Vector3(-111, 0, 66), Vector3(-82, 0, 56), Vector3(-130, 0, 4)]:
		_lamp(p, g, 8.0)
	var benches: Array = []
	for b: Array in [[Vector3(-110.5, 0, 30), PI * 0.5], [Vector3(-96.5, 0, 52), -PI * 0.5], [Vector3(-86, 0, 78.5), 0.0], [Vector3(-114, 0, 78.5), 0.0]]:
		var bs := Basis(Vector3.UP, float(b[1]))
		_col("Bench", Vector3(4.2, 1.5, 1.4), Transform3D(bs, (b[0] as Vector3) + Vector3.UP * 0.75), g, "wood")
		for k in 3:
			benches.append(Transform3D(bs * Basis.from_scale(Vector3(4.0, 0.12, 0.34)), (b[0] as Vector3) + bs * Vector3(0, 0.95, -0.35 + k * 0.38)))
		benches.append(Transform3D(bs * Basis.from_scale(Vector3(4.0, 0.6, 0.1)), (b[0] as Vector3) + bs * Vector3(0, 1.5, 0.6)))
	_scatter("BenchSlats", _box(Vector3.ONE), planks, benches, [], g)
	# Hedges along the Main Street edge (with the arch and the corners open).
	for h: Array in [[X0, -130.0], [-122.0, -112.0], [-96.0, -84.0]]:
		_hedge_line(Vector3(float(h[0]), 0, 7.4), Vector3(float(h[1]), 0, 7.4), g)
	# Flower beds (looks only, flat).
	for p: Vector3 in [Vector3(-84, 0.02, 36), Vector3(-126, 0.02, 60)]:
		_own(_mi("FlowerBed", _cyl(3.5, 0.06, -1.0, 20), _mat(Color(0.85, 0.3, 0.45), 0.8), Transform3D(Basis.IDENTITY, p)), g)


func _hedge_line(a: Vector3, b: Vector3, g: Node) -> void:
	var mid := (a + b) * 0.5
	var l := a.distance_to(b)
	var along_x := absf(b.x - a.x) > absf(b.z - a.z)
	var size := Vector3(l, 2.0, 1.6) if along_x else Vector3(1.6, 2.0, l)
	_solid_box("Hedge", size, Transform3D(Basis.IDENTITY, mid + Vector3.UP * 1.0), hedge_m, g, "grass")


func _memorial_arch(c: Vector3, g: Node) -> void:
	# Two round brownstone towers either side of a 9 m lane, the arch over
	# it, a frieze, conical caps.
	for s: float in [-1.0, 1.0]:
		var p := c + Vector3(s * 8.0, 0, 0)
		_solid_cyl("ArchTower", 3.5, 20.0, p + Vector3.UP * 10.0, brown, g)
		_own(_mi("TowerCap", _cyl(3.9, 6.0, 0.3, 16), _mat(Color(0.3, 0.32, 0.34), 0.6, 0.5), Transform3D(Basis.IDENTITY, p + Vector3.UP * 23.0)), g)
		_own(_mi("TowerBand", _cyl(3.7, 0.6, -1.0, 16), _mat(Color(0.7, 0.55, 0.42), 0.8), Transform3D(Basis.IDENTITY, p + Vector3.UP * 12.0)), g)
		var wins: Array = []
		for k in 4:
			var a := k * PI * 0.5 + 0.4
			wins.append(Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(0.9, 2.4, 0.2)), p + Vector3(sin(a) * 3.45, 15.0, cos(a) * 3.45)))
		_scatter("TowerWins", _box(Vector3.ONE), dark_glass, wins, [], g, false)
	_vis("ArchSpan", c.x - 5.0, c.x + 5.0, 10.5, 16.0, c.z - 3.0, c.z + 3.0, brown, g)
	_col("ArchSpanCol", Vector3(10, 5.5, 6), Transform3D(Basis.IDENTITY, c + Vector3.UP * 13.25), g)
	var vault: Array = []
	for k in 20:
		var t := (k + 0.5) / 20.0
		var y := 8.0 + 2.6 * sin(t * PI)
		vault.append(Transform3D(Basis.from_scale(Vector3(0.52, 10.5 - y + 0.2, 6.0)), Vector3(c.x - 5.0 + t * 10.0, (y + 10.5) * 0.5, c.z)))
	_scatter("ArchVault", _box(Vector3.ONE), brown, vault, [], g)
	_vis("Frieze", c.x - 11.0, c.x + 11.0, 16.0, 17.6, c.z - 3.2, c.z + 3.2, _mat(Color(0.72, 0.6, 0.48), 0.8), g)


func _carousel(c: Vector3, g: Node) -> void:
	# A low round deck (chamfered: drive on), poles with horses, the
	# striped canopy high above, the centre drum (cover).
	var r := 10.0
	var pts := PackedVector3Array()
	for k in 24:
		var a := TAU * k / 24.0
		pts.append(Vector3(cos(a) * (r + 1.6), 0.0, sin(a) * (r + 1.6)))
		pts.append(Vector3(cos(a) * r, 0.5, sin(a) * r))
	_hull_body("CarouselDeck", pts, Transform3D(Basis.IDENTITY, c), _mat(Color(0.75, 0.62, 0.42), 0.7), g, "wood")
	_solid_cyl("CarouselDrum", 2.6, 7.6, c + Vector3.UP * 4.3, _mat(Color(0.85, 0.2, 0.25), 0.6), g)
	_own(_mi("DrumMirrors", _cyl(2.65, 2.0, -1.0, 16), _mat(Color(1.0, 0.85, 0.5), 0.2, 0.8, 0.6), Transform3D(Basis.IDENTITY, c + Vector3.UP * 5.0)), g)
	var poles: Array = []
	var horses: Array = []
	var hcol: Array = []
	for k in 8:
		var a := TAU * k / 8.0 + 0.2
		var p := c + Vector3(cos(a) * 7.0, 0, sin(a) * 7.0)
		_col("CarouselPole", Vector3(0.36, 8.0, 0.36), Transform3D(Basis.IDENTITY, p + Vector3.UP * 4.5), g, "metal")
		poles.append(Transform3D(Basis.from_scale(Vector3(0.14, 8.0, 0.14)), p + Vector3.UP * 4.5))
		horses.append(Transform3D(Basis(Vector3.UP, -a) * Basis.from_scale(Vector3(0.8, 1.2, 2.6)), p + Vector3.UP * (2.4 + 0.5 * sin(k * 1.7))))
		hcol.append([Color(0.95, 0.95, 0.92), Color(0.3, 0.2, 0.15), Color(0.9, 0.75, 0.3)][k % 3])
	_scatter("Poles", _cyl(1.0, 1.0, -1.0, 8), gold, poles, [], g)
	_scatter("Horses", _box(Vector3.ONE), _vertex_color_mat(0.5), horses, hcol, g)
	var cano := _mat(Color(0.92, 0.3, 0.3), 0.6)
	_own(_mi("Canopy", _cyl(r + 1.0, 3.0, 1.0, 16), cano, Transform3D(Basis.IDENTITY, c + Vector3.UP * 10.0)), g)
	_own(_mi("CanopyRim", _cyl(r + 1.1, 1.0, -1.0, 16), _mat(Color(0.98, 0.95, 0.85), 0.6, 0.0, 0.3), Transform3D(Basis.IDENTITY, c + Vector3.UP * 8.4)), g)
	_own(_mi("CanopyTop", _sphere(1.0, 10), gold, Transform3D(Basis.IDENTITY, c + Vector3.UP * 12.0)), g)
	var bulbs: Array = []
	for k in 32:
		var a := TAU * k / 32.0
		bulbs.append(Transform3D(Basis.from_scale(Vector3.ONE * 0.22), c + Vector3(cos(a) * (r + 1.15), 8.4, sin(a) * (r + 1.15))))
	_scatter("Bulbs", _sphere(1.0, 6), lamp_m, bulbs, [], g, false)


func _civic_steps(g: Node) -> void:
	# Broad steps (the collision is a smooth ramp) up to the capitol
	# terrace, a statue on it, flagpoles, a balustrade at the back.
	var x_lo := -114.0
	var x_hi := -126.0
	var h := 3.0
	# (one solid: sloping east, north and south, so no corners to stick in)
	var mound := PackedVector3Array([Vector3(X0, -0.3, 20), Vector3(x_lo, -0.3, 20), Vector3(X0, -0.3, 80), Vector3(x_lo, -0.3, 80),
		Vector3(X0, 0.0, 20), Vector3(x_lo, 0.0, 30), Vector3(X0, 0.0, 80), Vector3(x_lo, 0.0, 70),
		Vector3(X0, h, 30), Vector3(x_hi, h, 30), Vector3(X0, h, 70), Vector3(x_hi, h, 70)])
	_hull_body("CivicMound", mound, Transform3D.IDENTITY, lime, g)
	# Step nosings (looks).
	var steps: Array = []
	for k in 8:
		var x := x_lo - (k + 0.5) * 1.5
		var y := h * (k + 1) / 8.0
		steps.append(Transform3D(Basis.from_scale(Vector3(0.25, 0.08, 40.0)), Vector3(x + 0.6, y - 0.12, 50)))
	_scatter("StepEdges", _box(Vector3.ONE), _mat(Color(0.7, 0.67, 0.6), 0.8), steps, [], g, false)
	# The statue (cover): a pedestal and a bronze rider.
	_blk("Pedestal", -131.0, -127.0, h, h + 3.2, 47.0, 53.0, _mat(Color(0.55, 0.53, 0.5), 0.8), g)
	var bronze := _mat(Color(0.3, 0.42, 0.34), 0.45, 0.7)
	_own(_mi("Horse", _box(Vector3(1.8, 2.2, 4.6)), bronze, Transform3D(Basis.IDENTITY, Vector3(-129.0, h + 4.6, 50))), g)
	_own(_mi("Rider", _cyl(0.7, 2.6, 0.5, 8), bronze, Transform3D(Basis.IDENTITY, Vector3(-129.0, h + 6.8, 50.4))), g)
	_own(_mi("RiderHead", _sphere(0.55, 8), bronze, Transform3D(Basis.IDENTITY, Vector3(-129.0, h + 8.4, 50.4))), g)
	for z: float in [34.0, 66.0]:
		_solid_cyl("Flagpole", 0.2, 16.0, Vector3(-131, h + 8.0, z), white, g)
		_own(_mi("Flag", _box(Vector3(0.05, 2.6, 4.0)), _mat(Color(0.2, 0.3, 0.65), 0.7), Transform3D(Basis.IDENTITY, Vector3(-131, h + 14.6, z + 2.1))), g)
	# Urns at the top of the steps.
	for z: float in [31.5, 68.5]:
		_solid_cyl("Urn", 1.0, 1.8, Vector3(-127.5, h + 0.9, z), _mat(Color(0.7, 0.67, 0.6), 0.8), g)


# ================================================================ the garage
func _garage(g0: Node) -> void:
	var g := _group("Garage", g0)
	var gx0 := GAR.position.x
	var gx1 := GAR.end.x
	var gz0 := GAR.position.y
	var gz1 := GAR.end.y
	# Foundation (down to the river bed: the quay face on the river side).
	_blk("GarageBase", gx0, gx1, BED, 0.0, gz0, gz1, gconc, g)
	_vis("GroundFloor", gx0 + 0.6, SLOT.position.x, 0.0, 0.03, gz0 + 0.6, gz1, _tex_mat(Color(0.52, 0.52, 0.52), "asphalt", 0.08, 0.85), g)
	# The roof slab (looks thick from outside), leaving the ramp slot open.
	var slab := 0.8
	for r: Rect2 in [Rect2(gx0, gz0, SLOT.position.x - gx0, gz1 - gz0), Rect2(SLOT.position.x, gz0, SLOT.size.x, SLOT.position.y - gz0), Rect2(SLOT.position.x, SLOT.end.y, SLOT.size.x, gz1 - SLOT.end.y)]:
		_floor("RoofSlab", r, ROOF, gdeck, g, "asphalt", slab)
	# The ramp up the east side (inside the walls).
	_slope_z("GarageRamp", SLOT.position.x, SLOT.end.x, SLOT.end.y, SLOT.position.y, 0.0, ROOF, -0.2, gconc, g, "concrete")
	# Painted arrows up the ramp.
	var arrows: Array = []
	for k in 5:
		var z := SLOT.end.y - 6.0 - k * 9.0
		var y := ROOF * (SLOT.end.y - z) / SLOT.size.y + 0.03
		var ang := atan2(ROOF, SLOT.size.y)
		for s: float in [-1.0, 1.0]:
			arrows.append(Transform3D(Basis(Vector3.RIGHT, ang) * Basis(Vector3.UP, s * 0.7) * Basis.from_scale(Vector3(2.6, 0.03, 0.5)), Vector3(90.0 + s * 0.85, y, z + 0.6)))
	_scatter("RampArrows", _box(Vector3.ONE), white, arrows, [], g, false)
	# Outer walls: the river face (a high parapet, open above), the north
	# face (closed), the east face; the south face open over the street.
	# (the river face is closed: a short leap hits it and drops in the river)
	_blk("RiverWall", gx0, gx0 + 0.6, 0.0, ROOF - slab, gz0, gz1, gconc, terrain)
	var bands: Array = []
	for z in range(-90, -10, 10):
		bands.append(Transform3D(Basis.from_scale(Vector3(0.1, 3.4, 8.4)), Vector3(gx0 - 0.04, 4.6, float(z) + 5.0)))
	_scatter("RiverGlazing", _box(Vector3.ONE), dark_glass, bands, [], g, false)
	_blk("NorthWall", gx0, gx1, 0.0, ROOF - slab, gz0, gz0 + 0.6, gconc, terrain)
	_blk("EastWall", gx1 - 0.6, gx1, 0.0, ROOF + 1.2, gz0, gz1, gconc, terrain)
	# (where the dock is below the garage floor, railings on the edge)
		# The columns (hard cover), the ramp's inner wall.
	for x: float in [38.0, 54.0, 70.0]:
		for z: float in [-74.0, -54.0, -34.0]:
			_blk("Column", x - 0.7, x + 0.7, 0.0, ROOF - slab, z - 0.7, z + 0.7, gconc, g)
			_vis("ColStripe", x - 0.72, x + 0.72, 0.4, 1.4, z - 0.72, z + 0.72, yellow, g)
	# The river face: columns along it and the slab edges (open-sided).
	for z: float in [-84.0, -64.0, -44.0, -24.0]:
		_blk("FaceCol", gx0, gx0 + 1.2, 0.0, ROOF - slab, z - 0.6, z + 0.6, gconc, g)
	for x: float in [32.0, 44.0]:
		_blk("FaceColS", x - 0.6, x + 0.6, 0.0, ROOF - slab, gz1 - 1.2, gz1, gconc, g)
	for x: float in [60.0, 76.0]:
		_blk("FaceColS", x - 0.6, x + 0.6, 0.0, ROOF - slab, gz1 - 1.2, gz1, gconc, g)
	_vis("SlabEdgeW", gx0 - 0.1, gx0 + 0.6, ROOF - slab - 0.6, ROOF, gz0, gz1, gconc, g)
	_vis("SlabEdgeS", gx0, gx1, ROOF - slab - 0.6, ROOF - slab, gz1 - 0.6, gz1, gconc, g)
	# Inside: ceiling strip lights, a few real lights, wrecks, the ground bay.
	var strips: Array = []
	for x: float in [30.0, 46.0, 62.0, 77.0]:
		for z in range(-88, -12, 10):
			strips.append(Transform3D(Basis.from_scale(Vector3(0.6, 0.12, 4.0)), Vector3(x, ROOF - slab - 0.07, float(z))))
	_scatter("CeilingLights", _box(Vector3.ONE), _mat(Color(0.92, 0.96, 1.0), 0.3, 0.0, 2.5), strips, [], g, false)
	for p: Vector3 in [Vector3(40, 7.0, -80), Vector3(66, 7.0, -64), Vector3(40, 7.0, -40), Vector3(66, 7.0, -24)]:
		_light("GarageLight", p, Color(0.9, 0.95, 1.0), 1.4, 26.0, g)
	_wreck("GarageCar1", Vector3(46, 0, -54), 0.0, Color(0.7, 0.12, 0.12), g)
	_wreck("GarageCar2", Vector3(62, 0, -74), PI, Color(0.85, 0.85, 0.82), g)
	_wreck("GarageCar3", Vector3(30, 0, -34), 0.05, Color(0.2, 0.32, 0.55), g)
	# Bay lines on the floor.
	var bays: Array = []
	for x: float in [38.0, 54.0, 70.0]:
		for z in range(-90, -14, 5):
			bays.append(Transform3D(Basis.from_scale(Vector3(5.0, 0.02, 0.18)), Vector3(x, 0.05, float(z) + 2.5)))
	_scatter("BayLines", _box(Vector3.ONE), _mat(Color(0.9, 0.9, 0.85, 0.8), 0.7), bays, [], g, false)
	# The flooded pockets (weapons jam in them) and a live cable down into
	# the bigger one.
	_puddle("Flood1", Vector3(62, 0.0, -60), Vector2(16, 10), g)
	_puddle("Flood2", Vector3(36, 0.0, -48), Vector2(10, 9), g)
	_tube("LiveCable", [Vector3(66.5, ROOF - slab - 0.1, -58), Vector3(67.2, 4.0, -58.6), Vector3(67.5, 0.4, -59.5), Vector3(65.5, 0.05, -61)], 0.1, black, g)
	_hazard("LiveWire", "damage", Vector3(66.5, 0.9, -60), Vector3(2.0, 0.9, 2.0), g, {"dps": 16.0, "pulse_on": 0.8, "pulse_off": 1.8, "fx": "sparks"})
	_sign("WireSign", Vector3(71.2, 0, -62), Vector3(-1, 0, 0), g)
	# Water dripping through the slab over the flood.
	var drip := Weapons.puffs(Color(0.6, 0.7, 0.8, 0.5), 18, 1.0, 0.08)
	drip.direction = Vector3.DOWN
	drip.gravity = Vector3(0, -14, 0)
	drip.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	drip.emission_box_extents = Vector3(6, 0.1, 4)
	drip.position = Vector3(62, ROOF - slab - 0.2, -60)
	drip.name = "Drips"
	_own(drip, g)
	drip.emitting = true
	# The ground bay (north-west corner): painted, a pay booth.
	_vis("BayPaintG", 24.0, 52.0, 0.03, 0.06, -91.0, -80.0, _mat(Color(0.2, 0.55, 0.85, 0.35), 0.6), g)
	_blk("PayBooth", 58.0, 62.0, 0.0, 3.2, -91.4, -88.4, _mat(Color(0.85, 0.82, 0.75), 0.7), g)
	_vis("BoothGlass", 57.95, 62.05, 1.4, 2.8, -88.45, -88.35, dark_glass, g)
	# Signs: big level numbers on the columns.
	for p: Vector3 in [Vector3(38, 4.5, -33.25), Vector3(54, 4.5, -33.25), Vector3(70, 4.5, -33.25)]:
		_own(_mi("LevelSign", _box(Vector3(1.4, 1.4, 0.06)), _mat(Color(0.15, 0.4, 0.8), 0.6), Transform3D(Basis.IDENTITY, p)), g)
	# The outside: limestone and glass on the street and river faces of the
	# roof storey, a sign band.
	_vis("SignBand", 30.0, 70.0, ROOF - slab - 0.6, ROOF + 1.1, gz1 + 0.01, gz1 + 0.2, _mat(Color(0.15, 0.35, 0.7), 0.5), g)
	_label("P", Vector3(50, 8.85, gz1 + 0.25), Vector3(0, 0, 1), 110, Color(1, 1, 1), g)
	# The river face below the floor: the quay wall, weed line.
	_vis("WeedLine", gx0 - 0.05, gx0, WATER - 0.2, WATER + 0.6, gz0, gz1, _mat(Color(0.18, 0.24, 0.14), 1.0), g)


func _garage_roof(g0: Node) -> void:
	var g := _group("GarageRoof", g0)
	var gx0 := GAR.position.x
	var gx1 := GAR.end.x
	var gz0 := GAR.position.y
	var gz1 := GAR.end.y
	# The landing edge (the river side): a low barrier with amber lamps.
	_blk("LandingBarrier", gx0, gx0 + 0.8, ROOF, ROOF + 0.8, gz0, gz1, _mat(Color(0.95, 0.95, 0.92), 0.6), terrain)
	var lamps_e: Array = []
	var z := gz0 + 2.0
	while z < gz1:
		lamps_e.append(Transform3D(Basis.from_scale(Vector3(0.5, 0.3, 1.4)), Vector3(gx0 + 0.4, ROOF + 0.95, z)))
		z += 4.0
	_scatter("EdgeLamps", _box(Vector3.ONE), amber, lamps_e, [], g, false)
	# Stripes on the barrier's river face.
	var k := 0
	z = gz0
	while z < gz1:
		_vis("BarrierStripe", gx0 - 0.03, gx0, ROOF, ROOF + 0.8, z, z + 1.5, red if k % 2 == 0 else white, g)
		z += 1.5
		k += 1
	# The target: concentric rings, yellow and black, glowing a little.
	var tc := Vector3(52, ROOF, BZC)
	var rings := [[11.0, yellow], [9.0, black], [7.0, yellow], [5.0, black], [3.0, _mat(Color(1.0, 0.2, 0.1), 0.6, 0.0, 1.2)]]
	var dy := 0.04
	for r: Array in rings:
		var mat: Material = r[1]
		if mat == yellow:
			mat = _mat(Color(1.0, 0.8, 0.1), 0.6, 0.0, 0.9)
		_own(_mi("Target", _cyl(float(r[0]), 0.02, -1.0, 40), mat, Transform3D(Basis.IDENTITY, tc + Vector3.UP * dy)), g)
		dy += 0.03
	# Big arrows from the edge to the target.
	for s: float in [-1.0, 1.0]:
		_own(_mi("TargetArrow", _box(Vector3(6.0, 0.03, 0.8)), white, Transform3D(Basis(Vector3.UP, s * 0.6), Vector3(32, ROOF + 0.02, BZC + s * 1.6))), g)
	# Parapets: north (a broken gap over the street outside: lethal), south
	# over the street (open at the skybridge), round the ramp slot.
	var par := gconc
	_blk("ParapetN1", gx0, 56.0, ROOF, ROOF + 1.2, gz0, gz0 + 0.6, par, terrain)
	_blk("ParapetN2", 66.0, gx1, ROOF, ROOF + 1.2, gz0, gz0 + 0.6, par, terrain)
	_blk("ParapetS1", gx0, SKYB.position.x, ROOF, ROOF + 1.2, gz1 - 0.6, gz1, par, terrain)
	_blk("ParapetS2", SKYB.end.x, gx1, ROOF, ROOF + 1.2, gz1 - 0.6, gz1, par, terrain)
	_rails([Vector3(SLOT.position.x + 0.1, ROOF, SLOT.position.y + 3.0), Vector3(SLOT.position.x + 0.1, ROOF, SLOT.end.y - 0.1), Vector3(gx1 - 0.6, ROOF, SLOT.end.y - 0.1)])
	# The broken parapet: red curb, bent bars, rubble, a sign, the drop.
	k = 0
	var x := 56.0
	while x < 66.0:
		_vis("DropStripe", x, x + 1.0, ROOF, ROOF + 0.05, gz0 + 0.1, gz0 + 1.0, red if k % 2 == 0 else white, g)
		x += 1.0
		k += 1
	for e: float in [56.0, 66.0]:
		for j in 3:
			var p := Vector3(e + (0.5 + j * 0.6) * (1.0 if e < 60.0 else -1.0), ROOF + 1.2, gz0 + 0.3)
			_tube("BentBar", [p, p + Vector3(0, 1.4, -1.2)], 0.05, iron, g)
	_hazard("RoofDrop", "lethal", Vector3(61, 3.0, gz0 - 6.0), Vector3(6.0, 6.0, 5.0), g)
	_sign("DropSign", Vector3(53.5, ROOF, gz0 + 1.8), Vector3(0, 0, 1), g, "fall")
	_sign("DropSign", Vector3(68.5, ROOF, gz0 + 1.8), Vector3(0, 0, 1), g, "fall")
	# Water towers (drive between the legs), the stair house, a tower crane
	# whose jib reaches out over the gap towards the bridge.
	_water_tower(Vector3(42, ROOF, -87.4), g)
	_water_tower(Vector3(76, ROOF, -87.4), g)
	_blk("StairHouse", 58.0, 68.0, ROOF, ROOF + 5.0, -70.0, -62.0, _tex_mat(Color(0.62, 0.48, 0.4), "stone", 0.2), g)
	_vis("StairRoof", 57.6, 68.4, ROOF + 5.0, ROOF + 5.4, -70.4, -61.6, iron, g)
	_vis("StairDoor", 61.0, 64.0, ROOF, ROOF + 3.6, -61.98, -61.9, _mat(Color(0.2, 0.3, 0.32), 0.6, 0.4), g)
	_crane(Vector3(30, ROOF, -90.2), g)
	_billboard(Vector3(60, ROOF, -91.0), g)
	# HVAC boxes and a parked van (cover), light poles.
	_blk("HVAC1", 64.0, 68.0, ROOF, ROOF + 2.6, -24.0, -20.0, _mat(Color(0.78, 0.79, 0.8), 0.4, 0.6), g, "metal")
	_blk("HVAC2", 36.0, 41.0, ROOF, ROOF + 2.2, -14.0, -10.6, _mat(Color(0.78, 0.79, 0.8), 0.4, 0.6), g, "metal")
	_wreck("RoofCar", Vector3(40, ROOF, -77), PI * 0.5, Color(0.12, 0.45, 0.4), g)
	for p: Vector3 in [Vector3(26, ROOF, -60), Vector3(26, ROOF, -14), Vector3(92, ROOF, -14), Vector3(50, ROOF, -88), Vector3(80, ROOF, -60)]:
		_lamp(p, g, 8.0)
	# Bay lines on the roof deck (away from the target).
	var bays: Array = []
	for zz in range(-90, -66, 5):
		for xx: float in [48.0, 70.0]:
			bays.append(Transform3D(Basis.from_scale(Vector3(5.0, 0.02, 0.18)), Vector3(xx, ROOF + 0.015, float(zz) + 2.5)))
	_scatter("RoofBays", _box(Vector3.ONE), _mat(Color(0.9, 0.9, 0.85, 0.8), 0.7), bays, [], g, false)


## A big billboard on the garage roof's north edge (facing the arena).
func _billboard(at: Vector3, g: Node) -> void:
	for x: float in [-8.0, 8.0]:
		_solid_cyl("BillboardPost", 0.45, 16.0, at + Vector3(x, 8.0, 0), steel, g)
	_vis("BillboardBack", at.x - 11.0, at.x + 11.0, at.y + 9.0, at.y + 18.0, at.z - 0.5, at.z, steel, g)
	_vis("BillboardFace", at.x - 10.6, at.x + 10.6, at.y + 9.3, at.y + 17.7, at.z, at.z + 0.1, _mat(Color(0.98, 0.62, 0.15), 0.7, 0.0, 0.25), g)
	_vis("BillboardBand", at.x - 10.6, at.x + 10.6, at.y + 9.3, at.y + 11.0, at.z + 0.1, at.z + 0.15, _mat(Color(0.15, 0.3, 0.7), 0.6), g)
	# (a toy car painted on it: body, cabin, wheels)
	_vis("AdCar", at.x - 6.0, at.x + 4.0, at.y + 12.0, at.y + 14.4, at.z + 0.1, at.z + 0.2, _mat(Color(0.85, 0.12, 0.1), 0.6), g)
	_vis("AdCab", at.x - 3.5, at.x + 1.5, at.y + 14.4, at.y + 16.0, at.z + 0.1, at.z + 0.2, _mat(Color(0.85, 0.12, 0.1), 0.6), g)
	for x: float in [-4.0, 2.0]:
		_own(_mi("AdWheel", _cyl(1.1, 0.12, -1.0, 16), black, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(at.x + x, at.y + 12.0, at.z + 0.22))), g)
	for k in 3:
		_vis("AdStreak", at.x + 5.0, at.x + 9.5, at.y + 12.6 + k * 1.1, at.y + 13.0 + k * 1.1, at.z + 0.1, at.z + 0.2, white, g)
	var bulbs: Array = []
	for k in 12:
		bulbs.append(Transform3D(Basis.from_scale(Vector3.ONE * 0.3), Vector3(at.x - 9.9 + k * 1.8, at.y + 18.3, at.z + 0.6)))
	_scatter("BillboardLamps", _sphere(1.0, 6), lamp_m, bulbs, [], g, false)
	_vis("Catwalk", at.x - 10.6, at.x + 10.6, at.y + 8.8, at.y + 9.0, at.z, at.z + 1.4, steel, g)


func _water_tower(at: Vector3, g: Node) -> void:
	var wood := _tex_mat(Color(0.5, 0.33, 0.22), "planks", 0.35, 0.85)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_solid_cyl("TowerLeg", 0.35, 9.0, at + Vector3(sx * 3.6, 4.5, sz * 3.6), steel, g)
	_tube("Brace", [at + Vector3(-3.6, 1.0, -3.6), at + Vector3(3.6, 7.0, -3.6), at + Vector3(3.6, 1.0, 3.6), at + Vector3(-3.6, 7.0, 3.6), at + Vector3(-3.6, 1.0, -3.6)], 0.08, steel, g)
	_own(_mi("Tank", _cyl(5.0, 8.0, 4.8, 20), wood, Transform3D(Basis.IDENTITY, at + Vector3.UP * 13.0)), g)
	_own(_mi("TankRoof", _cyl(5.4, 3.0, 0.2, 20), _mat(Color(0.3, 0.32, 0.34), 0.6, 0.5), Transform3D(Basis.IDENTITY, at + Vector3.UP * 18.5)), g)
	_own(_mi("Platform", _cyl(5.8, 0.3, -1.0, 20), steel, Transform3D(Basis.IDENTITY, at + Vector3.UP * 9.0)), g)
	var hoops: Array = []
	for k in 4:
		hoops.append(Transform3D(Basis.from_scale(Vector3(5.1, 0.15, 5.1)), at + Vector3.UP * (10.0 + k * 2.0)))
	_scatter("Hoops", _cyl(1.0, 1.0, -1.0, 20), iron, hoops, [], g)


func _crane(at: Vector3, g: Node) -> void:
	var cyel := _mat(Color(0.98, 0.72, 0.1), 0.5, 0.3)
	var h := 40.0
	_solid_box("CraneMast", Vector3(2.4, h, 2.4), Transform3D(Basis.IDENTITY, at + Vector3.UP * h * 0.5), cyel, g, "metal")
	var lat: Array = []
	for k in int(h / 2.4):
		lat.append(Transform3D(Basis(Vector3.FORWARD, 0.78) * Basis.from_scale(Vector3(0.12, 3.3, 0.12)), at + Vector3(0, 1.2 + k * 2.4, 1.25)))
		lat.append(Transform3D(Basis(Vector3.RIGHT, 0.78) * Basis.from_scale(Vector3(0.12, 3.3, 0.12)), at + Vector3(1.25, 1.2 + k * 2.4, 0)))
	_scatter("MastLattice", _cyl(1.0, 1.0, -1.0, 4), iron, lat, [], g)
	var top := at + Vector3.UP * h
	# The jib out west over the river (to x -40), the counter-jib east.
	_own(_mi("Jib", _box(Vector3(70.0, 1.6, 1.6)), cyel, Transform3D(Basis.IDENTITY, top + Vector3(-35.0 + 1.2, 1.6, 0))), g)
	_own(_mi("CounterJib", _box(Vector3(18.0, 1.4, 2.2)), cyel, Transform3D(Basis.IDENTITY, top + Vector3(10.0, 1.4, 0))), g)
	_own(_mi("Counterweight", _box(Vector3(4.0, 3.0, 2.8)), _mat(Color(0.4, 0.4, 0.42), 0.8), Transform3D(Basis.IDENTITY, top + Vector3(17.0, 0.0, 0))), g)
	_own(_mi("Cab", _box(Vector3(2.8, 2.4, 2.8)), _mat(Color(0.95, 0.95, 0.92), 0.5), Transform3D(Basis.IDENTITY, top + Vector3(0, -1.6, 2.6))), g)
	_own(_mi("CabGlass", _box(Vector3(2.9, 1.0, 2.9)), dark_glass, Transform3D(Basis.IDENTITY, top + Vector3(0, -1.2, 2.6))), g)
	_own(_mi("Apex", _cyl(1.2, 6.0, 0.2, 4), cyel, Transform3D(Basis.IDENTITY, top + Vector3.UP * 5.4)), g)
	_tube("Stay", [top + Vector3(0, 8.4, 0), top + Vector3(-50, 2.4, 0)], 0.06, iron, g)
	_tube("Stay2", [top + Vector3(0, 8.4, 0), top + Vector3(17, 1.5, 0)], 0.06, iron, g)
	# The hook over the gap with a steel beam hanging from it.
	var hook := Vector3(at.x - 44.0, top.y, at.z)
	_tube("HookLine", [hook + Vector3(0, 0.8, 0), Vector3(hook.x, 24.0, hook.z)], 0.05, iron, g)
	_own(_mi("HangingBeam", _box(Vector3(10.0, 0.8, 0.8)), rust, Transform3D(Basis(Vector3.UP, 0.4), Vector3(hook.x, 23.2, hook.z))), g)
	_own(_mi("CraneLight", _sphere(0.5, 8), _mat(Color(1.0, 0.15, 0.1), 0.4, 0.0, 4.0), Transform3D(Basis.IDENTITY, top + Vector3(-68.0, 2.6, 0))), g)


# ================================================================ the skybridge
func _skybridge(g0: Node) -> void:
	var g := _group("Skybridge", g0)
	var x0 := SKYB.position.x
	var x1 := SKYB.end.x
	var z0 := SKYB.position.y
	var z1 := SKYB.end.y
	_floor("SkyDeck", Rect2(x0, z0, x1 - x0, z1 - z0), ROOF, gdeck, g, "metal", 1.0)
	_vis("SkyBelly", x0 + 0.4, x1 - 0.4, ROOF - 1.6, ROOF - 1.0, z0, z1, steel, g)
	# Low railings; the glass walls mostly smashed: frames and a few panes.
	for x: float in [x0 + 0.15, x1 - 0.15]:
		_rail(Vector3(x, ROOF, z0 + 0.4), Vector3(x, ROOF, z1 - 0.4), 1.1)
	var frames: Array = []
	var panes: Array = []
	var z := z0 + 1.0
	var k := 0
	while z < z1:
		for x: float in [x0 + 0.15, x1 - 0.15]:
			frames.append(Transform3D(Basis.from_scale(Vector3(0.25, 5.0, 0.25)), Vector3(x, ROOF + 2.5, z)))
			if k % 3 == 1 and x < x1 - 1.0:
				panes.append(Transform3D(Basis.from_scale(Vector3(0.06, 3.2, 3.6)), Vector3(x, ROOF + 3.3, z + 2.0)))
		frames.append(Transform3D(Basis.from_scale(Vector3(x1 - x0, 0.25, 0.25)), Vector3((x0 + x1) * 0.5, ROOF + 5.0, z)))
		z += 4.0
		k += 1
	_scatter("SkyFrames", _box(Vector3.ONE), steel, frames, [], g)
	var gl := _mat(Color(0.6, 0.78, 0.86, 0.35), 0.05, 0.4)
	_scatter("SkyPanes", _box(Vector3.ONE), gl, panes, [], g, false)
	# Broken glass on the deck (looks).
	var shards: Array = []
	for i in 30:
		shards.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(rng.randf_range(0.3, 0.8), 0.03, rng.randf_range(0.2, 0.5))), Vector3(rng.randf_range(x0 + 0.6, x1 - 0.6), ROOF + 0.02, rng.randf_range(z0, z1))))
	_scatter("Shards", _box(Vector3.ONE), _mat(Color(0.75, 0.9, 0.95, 0.7), 0.05, 0.3), shards, [], g, false)
	# The maintenance gantry over it and the two window-washer cradles riding
	# up and down beside it (moving cover across the terrace sightlines).
	for zz: float in [z0 + 2.0, z1 - 2.0]:
		for x: float in [x0 - 5.5, x1 + 5.5]:
			_solid_cyl("GantryLeg", 0.4, ROOF + 12.0, Vector3(x, (ROOF + 12.0) * 0.5, zz), steel, g)
		_vis("GantryBeam", x0 - 6.0, x1 + 6.0, ROOF + 11.6, ROOF + 12.4, zz - 0.4, zz + 0.4, steel, g)
	for x: float in [x0 - 5.5, x1 + 5.5]:
		_vis("GantryRail", x - 0.4, x + 0.4, ROOF + 11.6, ROOF + 12.4, z0 + 2.0, z1 - 2.0, steel, g)
	for side: float in [-1.0, 1.0]:
		var cx := (x0 - 5.5) if side < 0.0 else (x1 + 5.5)
		var mv := Node3D.new()
		mv.name = "Cradle"
		mv.set_script(load("res://scripts/mover.gd"))
		var lo := Vector3(cx, 4.2, (z0 + z1) * 0.5)
		var hi := Vector3(cx, ROOF + 2.6, (z0 + z1) * 0.5)
		mv.set("from", lo if side < 0.0 else hi)
		mv.set("to", hi if side < 0.0 else lo)
		mv.set("speed", 1.6)
		mv.set("pause", 2.5)
		mv.set("radius", 0.05)
		var body := AnimatableBody3D.new()
		body.name = "CradleBody"
		body.position = lo if side < 0.0 else hi
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(1.6, 2.2, 12.0)
		cs.shape = bx
		cs.position.y = 1.1
		body.add_child(cs)
		body.add_child(_mi("Basket", _box(Vector3(1.6, 1.2, 12.0)), _mat(Color(0.95, 0.75, 0.15), 0.5, 0.4), Transform3D(Basis.IDENTITY, Vector3(0, 0.6, 0))))
		body.add_child(_mi("Rail", _box(Vector3(1.7, 0.12, 12.1)), steel, Transform3D(Basis.IDENTITY, Vector3(0, 2.1, 0))))
		body.add_child(_mi("Buckets", _box(Vector3(0.8, 0.7, 1.0)), _mat(Color(0.2, 0.4, 0.8), 0.6), Transform3D(Basis.IDENTITY, Vector3(0, 1.5, 3.0))))
		mv.add_child(body)
		_own(mv, g)
		# The cables up to the gantry (a long thin line: looks).
		for zz: float in [(z0 + z1) * 0.5 - 5.5, (z0 + z1) * 0.5 + 5.5]:
			_own(_mi("Cable", _box(Vector3(0.06, ROOF + 7.8, 0.06)), iron, Transform3D(Basis.IDENTITY, Vector3(cx, (ROOF + 12.0 + 4.2) * 0.5, zz))), g)


# ================================================================ the convention centre
func _convention(g0: Node) -> void:
	var g := _group("Convention", g0)
	var c := CONV
	var glass_wall := _mat(Color(0.3, 0.48, 0.6), 0.08, 0.7)
	# Solid parts: the north strip (over the lobby's north), the strip south
	# of the lobby, the main hall; the lobby roof; the ramp's top landing.
	_blk("ConvN", c.position.x, COURT.position.x, 0.0, ROOF, c.position.y, LOBBY.position.y, lime, terrain)
	_blk("ConvM", c.position.x, COURT.position.x, 0.0, ROOF, LOBBY.end.y, COURT.end.y, lime, terrain)
	_blk("ConvHall", c.position.x, c.end.x, 0.0, ROOF, COURT.end.y, c.end.y, lime, terrain)
	_floor("LobbyRoof", LOBBY, ROOF, lime, g, "concrete", 0.8)
	_blk("RampTop", 112.0, c.end.x, 0.0, ROOF, c.end.y, Z1, lime, terrain)
	# The roof deck finish (looks), parapets.
	var deck := _tex_mat(Color(0.7, 0.69, 0.66), "asphalt", 0.06, 0.9)
	_vis("RoofDeckA", c.position.x, COURT.position.x, ROOF, ROOF + 0.05, c.position.y, COURT.end.y, deck, g)
	_vis("RoofDeckB", c.position.x, c.end.x, ROOF, ROOF + 0.05, COURT.end.y, c.end.y, deck, g)
	var par := _mat(Color(0.82, 0.78, 0.7), 0.8)
	_blk("ParN1", c.position.x, SKYB.position.x, ROOF, ROOF + 1.2, c.position.y, c.position.y + 0.6, par, terrain)
	_blk("ParN2", SKYB.end.x, COURT.position.x, ROOF, ROOF + 1.2, c.position.y, c.position.y + 0.6, par, terrain)
	_blk("ParW", c.position.x, c.position.x + 0.6, ROOF, ROOF + 1.2, c.position.y, c.end.y, par, terrain)
	_blk("ParCourtW", COURT.position.x - 0.6, COURT.position.x, ROOF, ROOF + 1.2, COURT.position.y, COURT.end.y, par, terrain)
	_blk("ParCourtS", COURT.position.x - 0.6, c.end.x, ROOF, ROOF + 1.2, COURT.end.y, COURT.end.y + 0.6, par, terrain)
	_blk("ParE", c.end.x - 0.6, c.end.x, ROOF, ROOF + 1.2, COURT.end.y, Z1, par, terrain)
	_blk("ParS", c.position.x, 112.0, ROOF, ROOF + 1.2, c.end.y - 0.6, c.end.y, par, terrain)
	# The facades: a glass curtain wall over a limestone base on the street
	# faces (north, west), windows elsewhere.
	_vis("GlassN", c.position.x + 0.2, COURT.position.x - 0.2, 1.8, ROOF - 0.4, c.position.y - 0.08, c.position.y, glass_wall, g)
	_vis("GlassW1", c.position.x - 0.08, c.position.x, 1.8, ROOF - 0.4, c.position.y + 0.2, LOBBY.position.y - 0.2, glass_wall, g)
	_vis("GlassW2", c.position.x - 0.08, c.position.x, 1.8, ROOF - 0.4, LOBBY.end.y + 0.2, c.end.y - 0.2, glass_wall, g)
	var mull: Array = []
	var x := c.position.x + 1.0
	while x < COURT.position.x:
		mull.append(Transform3D(Basis.from_scale(Vector3(0.18, ROOF - 2.0, 0.2)), Vector3(x, (ROOF + 1.6) * 0.5, c.position.y - 0.1)))
		x += 2.5
	var z := c.position.y + 1.0
	while z < c.end.y:
		if z < LOBBY.position.y or z > LOBBY.end.y:
			mull.append(Transform3D(Basis.from_scale(Vector3(0.2, ROOF - 2.0, 0.18)), Vector3(c.position.x - 0.1, (ROOF + 1.6) * 0.5, z)))
		z += 2.5
	for y: float in [4.6]:
		mull.append(Transform3D(Basis.from_scale(Vector3(COURT.position.x - c.position.x, 0.2, 0.22)), Vector3((c.position.x + COURT.position.x) * 0.5, y, c.position.y - 0.1)))
		mull.append(Transform3D(Basis.from_scale(Vector3(0.22, 0.2, c.size.y)), Vector3(c.position.x - 0.1, y, c.get_center().y)))
	_scatter("Mullions", _box(Vector3.ONE), _mat(Color(0.2, 0.22, 0.25), 0.4, 0.6), mull, [], g)
	_windows(Rect2(COURT.position.x, COURT.end.y, c.end.x - COURT.position.x, c.end.y - COURT.end.y), 2.0, ROOF - 1.0, 3.6, 3.4, Vector2(2.4, 2.4), 0.3, [1, 2])
	_vis("SignBandC", c.position.x + 4.0, c.position.x + 24.0, ROOF - 0.2, ROOF + 1.0, c.position.y - 0.25, c.position.y - 0.05, _mat(Color(0.85, 0.25, 0.15), 0.5, 0.0, 0.4), g)
	# The lobby: the breakable glass front onto the east street (ram it
	# five times), open at the back into the service court; lights inside.
	var gw := StaticBody3D.new()
	gw.name = "LobbyGlass"
	gw.set_script(load("res://scripts/glass_wall.gd"))
	gw.set("outward", Vector3(1, 0, 0))
	gw.set("hits_to_break", 3)
	gw.set("reset_time", 6.0)
	var n := 4
	var pw := LOBBY.size.y / n
	for i in n:
		var pz := LOBBY.position.y + (i + 0.5) * pw
		var cs := CollisionShape3D.new()
		cs.name = "Panel%dCol" % i
		var bx := BoxShape3D.new()
		bx.size = Vector3(0.3, ROOF - 0.8, pw)
		cs.shape = bx
		cs.position = Vector3(c.position.x + 0.3, (ROOF - 0.8) * 0.5, pz)
		gw.add_child(cs)
		var mi := _mi("Panel%d" % i, _box(Vector3(0.12, ROOF - 0.8, pw - 0.2)), _mat(Color(0.6, 0.8, 0.9, 0.4), 0.05, 0.3), Transform3D(Basis.IDENTITY, Vector3(c.position.x + 0.3, (ROOF - 0.8) * 0.5, pz)))
		gw.add_child(mi)
	_own(gw, g)
	for i in n + 1:
		_vis("LobbyFrame", c.position.x + 0.1, c.position.x + 0.5, 0.0, ROOF - 0.8, LOBBY.position.y + i * pw - 0.15, LOBBY.position.y + i * pw + 0.15, _mat(Color(0.2, 0.22, 0.25), 0.4, 0.6), g)
	_floor("LobbyFloor", Rect2(LOBBY.position.x + 0.3, LOBBY.position.y, LOBBY.size.x - 0.3, LOBBY.size.y), 0.0, _mat(Color(0.82, 0.8, 0.76), 0.25, 0.1), g, "concrete", 0.6)
	_vis("LobbyCeil", LOBBY.position.x, LOBBY.end.x, ROOF - 0.85, ROOF - 0.8, LOBBY.position.y, LOBBY.end.y, _mat(Color(0.95, 0.93, 0.88), 0.6, 0.0, 0.25), g)
	_light("LobbyLight", Vector3(80, 6.5, LOBBY.get_center().y), Color(1.0, 0.85, 0.65), 1.4, 18.0, g)
	_light("LobbyLight", Vector3(94, 6.5, LOBBY.get_center().y), Color(1.0, 0.85, 0.65), 1.2, 16.0, g)
	# A reception desk against the north wall, planters on the south wall.
	_blk("Desk", 84.0, 92.0, 0.0, 1.4, LOBBY.position.y, LOBBY.position.y + 2.0, _mat(Color(0.4, 0.28, 0.2), 0.5), g, "wood")
	_blk("Planter", 78.0, 82.0, 0.0, 1.0, LOBBY.end.y - 2.0, LOBBY.end.y, _mat(Color(0.3, 0.3, 0.32), 0.6), g)
	_kit_scatter("LobbyPlants", KIT_BUSHES, [Transform3D(Basis.from_scale(Vector3.ONE * 1.6), Vector3(80, 1.0, LOBBY.end.y - 1.0))], [], g, 1.0, true)
	# The service court: loading docks on the east (closed roll-up doors),
	# pallets flush with the wall, the court lights.
	_floor("Court", COURT, 0.0, _tex_mat(Color(0.5, 0.5, 0.5), "asphalt", 0.1, 0.8), g, "asphalt", 0.6)
	for zz: float in [24.0, 34.0]:
		_vis("RollUp", c.end.x - 0.3, c.end.x - 0.2, 0.0, 6.0, zz - 3.5, zz + 3.5, _mat(Color(0.6, 0.62, 0.62), 0.5, 0.5), g)
		_vis("DockBumper", c.end.x - 0.8, c.end.x - 0.3, 0.6, 1.4, zz - 3.0, zz + 3.0, black, g)
	_blk("Pallets", 116.0, 123.4, 0.0, 1.6, 40.0, 43.4, planks, g, "wood")
	_lamp(Vector3(101.5, 0, 42.5), g, 8.0)
	# The roof: rooftop gardens (planters as cover), steam vents, skylights,
	# solar panels, window-washer davits.
	var soil := _mat(Color(0.25, 0.18, 0.1), 1.0)
	for b: Rect2 in [Rect2(84, 36, 4, 10), Rect2(104, 60, 3, 10), Rect2(74, 62, 8, 3), Rect2(108, 44.6, 10, 3)]:
		_blk("Planter", b.position.x, b.end.x, ROOF, ROOF + 1.1, b.position.y, b.end.y, _mat(Color(0.55, 0.42, 0.32), 0.8), g)
		_vis("Soil", b.position.x + 0.3, b.end.x - 0.3, ROOF + 1.1, ROOF + 1.2, b.position.y + 0.3, b.end.y - 0.3, soil, g)
		var bush: Array = []
		var q := 0.0
		var l := maxf(b.size.x, b.size.y)
		while q < l - 1.0:
			var p := Vector3(b.position.x + 1.5 + q, ROOF + 1.2, b.get_center().y) if b.size.x > b.size.y else Vector3(b.get_center().x, ROOF + 1.2, b.position.y + 1.5 + q)
			bush.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(1.4, 2.0)), p))
			q += 3.0
		_kit_scatter("RoofBushes", KIT_BUSHES, bush, [], g, 1.0, true)
	for p: Vector3 in [Vector3(104, ROOF, 77.6), Vector3(86, ROOF, 77.6)]:
		_tree(p, 9.0)
		_blk("TreeBox", p.x - 1.8, p.x + 1.8, ROOF, ROOF + 1.0, p.z - 1.8, p.z + 1.8, _mat(Color(0.55, 0.42, 0.32), 0.8), g)
	for v: Vector3 in [Vector3(84, ROOF, 74), Vector3(121.5, ROOF, 62)]:
		_blk("Vent", v.x - 1.5, v.x + 1.5, ROOF, ROOF + 1.4, v.z - 1.5, v.z + 1.5, steel, g, "metal")
		_own(_mi("VentGrille", _cyl(1.1, 0.1, -1.0, 16), black, Transform3D(Basis.IDENTITY, v + Vector3.UP * 1.45)), g)
		_hazard("VentSteam", "damage", v + Vector3(0, 2.6, 0), Vector3(2.6, 1.6, 2.6), g, {"dps": 14.0, "pulse_on": 1.5, "pulse_off": 3.0, "fx": "steam"})
	var sky_m := _mat(Color(0.5, 0.7, 0.8, 0.6), 0.05, 0.3)
	for p: Vector3 in [Vector3(88, ROOF, 28), Vector3(110, ROOF, 50), Vector3(96, ROOF, 66)]:
		_own(_mi("Skylight", _box(Vector3(6, 0.08, 4)), sky_m, Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.06)), g)
	# A flock of pigeons on the roof (looks).
	# A green roof (looks: flat lawn) round the gardens.
	for r: Rect2 in [Rect2(100, 64, 20, 12), Rect2(76, 46, 10, 12)]:
		_vis("GreenRoof", r.position.x, r.end.x, ROOF, ROOF + 0.1, r.position.y, r.end.y, lawn, g)
	_lamp(Vector3(74.5, ROOF, 36), g, 7.0)
	_lamp(Vector3(122, ROOF, 46), g, 7.0)
	# The return ramp (south side, down west to the east street).
	_slope_x("ReturnRamp", 58.0, 112.0, c.end.y, Z1, 0.0, ROOF, -0.2, _tex_mat(Color(0.62, 0.61, 0.58), "sand", 0.1, 0.9), g, "concrete")
	_rails([Vector3(64.0, ROOF * 6.0 / 54.0, c.end.y + 0.15), Vector3(72.0, ROOF * 14.0 / 54.0, c.end.y + 0.15)])
	var arrows: Array = []
	var ang := atan2(ROOF, 54.0)
	for k in 5:
		var xx := 66.0 + k * 10.0
		var y := ROOF * (xx - 58.0) / 54.0 + 0.04
		for s: float in [-1.0, 1.0]:
			arrows.append(Transform3D(Basis(Vector3.BACK, ang) * Basis(Vector3.UP, s * 0.7) * Basis.from_scale(Vector3(0.5, 0.03, 2.6)), Vector3(xx, y, 86.0 + s * 0.85)))
	_scatter("RampArrowsR", _box(Vector3.ONE), white, arrows, [], g, false)


# ================================================================ east streets
func _east_streets(g0: Node) -> void:
	var g := _group("EastStreets", g0)
	# The convention street (south of the garage) and the east street along
	# the terraces.
	_floor("ConvStreet", Rect2(44, GAR.end.y, X1 - 44, CONV.position.y - GAR.end.y), 0.0, asphalt, g, "asphalt", 0.6)
	_floor("EastStreet", Rect2(44, CONV.position.y, CONV.position.x - 44, Z1 - CONV.position.y), 0.0, asphalt, g, "asphalt", 0.6)
	var sw := _mat(Color(0.62, 0.6, 0.56), 0.9)
	_vis("EastWalk", 44.0, 48.0, 0.0, 0.02, GAR.end.y, Z1, sw, g)
	var dash: Array = []
	var x := 50.0
	while x < X1 - 4.0:
		dash.append(Transform3D(Basis.from_scale(Vector3(3.5, 0.02, 0.35)), Vector3(x, 0.015, 4.0)))
		x += 8.0
	var z := 22.0
	while z < Z1 - 4.0:
		dash.append(Transform3D(Basis.from_scale(Vector3(0.35, 0.02, 3.5)), Vector3(60.0, 0.015, z)))
		z += 8.0
	_scatter("EDashes", _box(Vector3.ONE), _mat(Color(0.92, 0.8, 0.3), 0.7), dash, [], g, false)
	# Wrecks, a burning one by the court, construction barriers, beacons.
	_wreck("CarE1", Vector3(64.5, 0, 40), 0.1, Color(0.8, 0.2, 0.15), g)
	_wreck("CarE2", Vector3(108, 0, 11), PI * 0.5 + 0.25, Color(0.3, 0.3, 0.32), g)
	_blast("CarE2Blast", "car", Vector3(108, 0, 11), g, {"trigger": 7.0, "radius": 9.0, "damage": 22.0, "knock": 10.0, "rearm": 26.0})
	_bus("EastBus", Vector3(68.8, 0, 62), 0.0, Color(0.25, 0.5, 0.75), g)
	_jersey(Vector3(64, 0, 9), Vector3(64, 0, 17), g)
	for p: Vector3 in [Vector3(64, 1.3, 9), Vector3(64, 1.3, 17)]:
		_own(_mi("Beacon", _sphere(0.28, 8), amber, Transform3D(Basis.IDENTITY, p)), g)
	for p: Vector3 in [Vector3(44.5, 0, -6), Vector3(44.5, 0, 20), Vector3(44.5, 0, 50), Vector3(44.5, 0, 80), Vector3(70, 0, 16), Vector3(100, 0, 15.5), Vector3(122, 0, -6)]:
		_lamp(p, g)
	for p: Vector3 in [Vector3(69.5, 0, 26), Vector3(97, 0, -7.5)]:
		_solid_cyl("Hydrant", 0.4, 1.1, p + Vector3.UP * 0.55, red, g)
	# A steaming manhole on the convention street.
	_own(_mi("Manhole", _cyl(1.0, 0.05, -1.0, 16), iron, Transform3D(Basis.IDENTITY, Vector3(100, 0.02, -2))), g)
	_hazard("ManholeSteam", "damage", Vector3(100, 1.5, -2), Vector3(1.6, 1.5, 1.6), g, {"dps": 12.0, "pulse_on": 1.2, "pulse_off": 3.5, "fx": "steam"})


# ================================================================ the edge
func _boundary(g0: Node) -> void:
	var g := _group("Boundary", g0)
	# West: building fronts along the avenue (downtown), the park's iron
	# fence (the capitol terrace beyond it).
	var fronts := [Color(0.78, 0.66, 0.52), Color(0.62, 0.36, 0.28), Color(0.86, 0.84, 0.78), Color(0.55, 0.5, 0.46)]
	var z := Z0
	var i := 0
	while z < 6.0:
		var w := minf(rng.randf_range(16, 24), 6.0 - z)
		var h := rng.randf_range(18, 34)
		var r := Rect2(X0 - 22.0, z, 22.0, w)
		_blk("WestFront", r.position.x, r.end.x, 0.0, h, r.position.y, r.end.y, _mat(fronts[i % 4], 0.85), terrain)
		_windows(r, 6.0, h - 2.0, 4.0, 3.2, Vector2(2.2, 2.6), 0.3, [0, 1, 2])
		# (Oct 22: city kit buildings in front, where they fit; else shopfronts.)
		if _facade_row(Vector3(r.end.x, 0, r.position.y), Vector3(r.end.x, 0, r.end.y), Vector3(1, 0, 0), h, g) == 0:
			_storefronts(Vector2(r.end.x, r.position.y), Vector2(r.end.x, r.end.y), Vector2(1, 0), 0.0, g)
		_vis("Cornice", r.end.x - 0.2, r.end.x + 0.6, h - 0.6, h, r.position.y, r.end.y, _mat(Color(0.9, 0.88, 0.82), 0.8), g)
		z += w
		i += 1
	# North: fronts along the north street, closed shops.
	var x := X0
	while x < -74.0:
		var w := minf(rng.randf_range(16, 26), -74.0 - x)
		var h := rng.randf_range(20, 40)
		var r := Rect2(x, Z0 - 22.0, w, 22.0)
		_blk("NorthFront", r.position.x, r.end.x, 0.0, h, r.position.y, r.end.y, _mat(fronts[(i + 1) % 4], 0.85), terrain)
		_windows(r, 6.0, h - 2.0, 4.0, 3.2, Vector2(2.2, 2.6), 0.3, [0, 2, 3])
		if _facade_row(Vector3(r.position.x, 0, r.end.y), Vector3(r.end.x, 0, r.end.y), Vector3(0, 0, 1), h, g) == 0:
			_storefronts(Vector2(r.position.x, r.end.y), Vector2(r.end.x, r.end.y), Vector2(0, 1), 0.0, g)
		_vis("Cornice", r.position.x, r.end.x, h - 0.6, h, r.end.y - 0.2, r.end.y + 0.6, _mat(Color(0.9, 0.88, 0.82), 0.8), g)
		x += w
		i += 1
	# North across the drive and the terraces: a closed street: barriers and
	# a chain-link fence on a wall.
	_blk("NorthWallW", -74.0, -RX, DOCK, 3.0, Z0 - 1.0, Z0, quay, terrain)
	_fence_line("NorthFenceW", Vector3(-74, 3.0, Z0 - 0.5), Vector3(-RX, 3.0, Z0 - 0.5), 3.0, terrain)
	# South: the park's fence, a wall across the terraces and the east
	# street, the return ramp's side.
	_blk("SouthWallW", -74.0, -RX, DOCK, 3.0, Z1, Z1 + 1.0, quay, terrain)
	_fence_line("SouthFenceW", Vector3(-74, 3.0, Z1 + 0.5), Vector3(-RX, 3.0, Z1 + 0.5), 3.0, terrain)
	_blk("SouthWallE", RX, X1, DOCK, ROOF + 1.4, Z1, Z1 + 1.0, quay, terrain)
	_blk("SouthWallPark", X0, -74.0, -0.5, 1.2, Z1, Z1 + 1.0, brown, terrain)
	_fence_line("ParkFenceS", Vector3(X0, 1.2, Z1 + 0.5), Vector3(-74, 1.2, Z1 + 0.5), 2.4, terrain)
	_blk("WestWallPark", X0 - 1.0, X0, -0.5, 1.2, 6.0, 20.0, brown, terrain)
	_blk("WestWallPark2", X0 - 1.0, X0, -0.5, 1.2, 80.0, Z1, brown, terrain)
	_fence_line("ParkFenceW", Vector3(X0 - 0.5, 1.2, 6.0), Vector3(X0 - 0.5, 1.2, 20.0), 2.4, terrain)
	_fence_line("ParkFenceW2", Vector3(X0 - 0.5, 1.2, 80.0), Vector3(X0 - 0.5, 1.2, Z1), 2.4, terrain)
	_blk("TerraceBack", X0 - 1.0, X0, -0.5, 4.5, 20.0, 80.0, lime, terrain)
	# North-east of the convention street (beside the garage): a warehouse.
	_blk("Warehouse", GAR.end.x, X1 + 20.0, 0.0, 16.0, Z0, GAR.end.y, _mat(Color(0.62, 0.36, 0.28), 0.85), terrain)
	_windows(Rect2(GAR.end.x, Z0, X1 + 20.0 - GAR.end.x, GAR.end.y - Z0), 6.0, 14.0, 4.0, 3.2, Vector2(2.2, 2.6), 0.3, [0, 2, 3])
	_storefronts(Vector2(GAR.end.x, GAR.end.y), Vector2(X1, GAR.end.y), Vector2(0, 1), 0.0, g)
	_vis("WarehouseCornice", GAR.end.x, X1 + 20.0, 15.4, 16.0, GAR.end.y - 0.2, GAR.end.y + 0.6, _mat(Color(0.9, 0.88, 0.82), 0.8), g)
	# East: the garage's own walls, then East Hartford's fronts (x 124).
	z = GAR.end.y
	while z < Z1:
		var w := minf(rng.randf_range(14, 22), Z1 - z)
		var h := rng.randf_range(14, 26)
		if z >= COURT.position.y and z < CONV.end.y + 12.0:
			# (the convention's own east wall is there)
			_blk("EastFrontBack", X1, X1 + 20.0, 0.0, h, z, z + w, _mat(fronts[(i + 2) % 4], 0.85), terrain)
		else:
			var r := Rect2(X1, z, 20.0, w)
			_blk("EastFront", r.position.x, r.end.x, 0.0, h, r.position.y, r.end.y, _mat(fronts[(i + 2) % 4], 0.85), terrain)
			_windows(r, 6.0, h - 2.0, 4.0, 3.2, Vector2(2.2, 2.6), 0.3, [0, 1, 3])
			_storefronts(Vector2(r.position.x, r.position.y), Vector2(r.position.x, r.end.y), Vector2(-1, 0), 0.0, g)
		z += w
		i += 1
	_blk("ConvEastWall", X1 - 0.6, X1, 0.0, ROOF, COURT.position.y, COURT.end.y, lime, terrain)


# ================================================================ far away
func _backdrop(g0: Node) -> void:
	var g := _group("Backdrop", g0)
	var ground := _tex_mat(Color(0.34, 0.33, 0.32), "asphalt", 0.03, 0.9)
	var grass := _mat(Color(0.3, 0.38, 0.2), 0.95)
	# The ground round the arena (on both banks), the river's quay walls.
	for r: Rect2 in [Rect2(-1400, -1400, 1400 - RX, 1400 + Z0 - 1.0), Rect2(-1400, Z1 + 1.0, 1400 - RX, 1400), Rect2(-1400, Z0 - 1.0, 1400 + X0 - 1.0, Z1 - Z0 + 2.0),
			Rect2(RX, -1400, 1400, 1400 + Z0), Rect2(RX, Z1 + 1.0, 1400, 1400), Rect2(X1, Z0, 1400, Z1 - Z0 + 1.0)]:
		_own(_mi("Ground", _box(Vector3(r.size.x, 12.0, r.size.y)), ground, Transform3D(Basis.IDENTITY, Vector3(r.get_center().x, -6.05, r.get_center().y))), g)
	# The capitol on its hill west of the park: limestone, the gold dome.
	var cap := Vector3(-235, 0, 50)
	_own(_mi("CapitolLawn", _box(Vector3(115, 0.4, 160)), grass, Transform3D(Basis.IDENTITY, Vector3(-197.5, -0.1, cap.z))), g)
	var marble := _mat(Color(0.9, 0.86, 0.76), 0.8)
	_own(_mi("Capitol", _box(Vector3(40, 26, 110)), marble, Transform3D(Basis.IDENTITY, cap + Vector3(0, 13, 0))), g)
	_own(_mi("CapitolWings", _box(Vector3(30, 20, 150)), marble, Transform3D(Basis.IDENTITY, cap + Vector3(-6, 10, 0))), g)
	_own(_mi("CapitolRoof", _box(Vector3(42, 2, 112)), _mat(Color(0.5, 0.48, 0.45), 0.7), Transform3D(Basis.IDENTITY, cap + Vector3(0, 27, 0))), g)
	for zz: float in [-40.0, 40.0]:
		_own(_mi("Pavilion", _cyl(6.0, 14.0, -1.0, 12), marble, Transform3D(Basis.IDENTITY, cap + Vector3(18, 33, zz))), g)
		_own(_mi("PavilionCap", _cyl(6.6, 6.0, 0.5, 12), _mat(Color(0.5, 0.3, 0.25), 0.7), Transform3D(Basis.IDENTITY, cap + Vector3(18, 43, zz))), g)
	_own(_mi("Drum", _cyl(16.0, 22.0, -1.0, 24), marble, Transform3D(Basis.IDENTITY, cap + Vector3(0, 39, 0))), g)
	var cols: Array = []
	for k in 24:
		var a := TAU * k / 24.0
		cols.append(Transform3D(Basis.from_scale(Vector3(0.9, 16.0, 0.9)), cap + Vector3(cos(a) * 16.6, 38, sin(a) * 16.6)))
	_scatter("DrumColumns", _cyl(1.0, 1.0, -1.0, 8), _mat(Color(0.95, 0.92, 0.84), 0.7), cols, [], g)
	var dome := _sphere(15.0, 24)
	_own(_mi("GoldDome", dome, gold, Transform3D(Basis.from_scale(Vector3(1, 1.25, 1)), cap + Vector3(0, 50, 0))), g)
	_own(_mi("Lantern", _cyl(3.0, 8.0, -1.0, 12), gold, Transform3D(Basis.IDENTITY, cap + Vector3(0, 72, 0))), g)
	_own(_mi("Finial", _cyl(1.0, 6.0, 0.1, 8), gold, Transform3D(Basis.IDENTITY, cap + Vector3(0, 79, 0))), g)
	var cwin: Array = []
	for zz in range(-50, 52, 6):
		for y: float in [7.0, 14.0, 21.0]:
			cwin.append(Transform3D(Basis.from_scale(Vector3(0.2, 3.6, 2.2)), cap + Vector3(20.1, y, float(zz))))
	_scatter("CapitolWins", _box(Vector3.ONE), lit_glass, cwin, [], g, false)
	# The granite tower with the pyramid top (downtown, north-west).
	var tw := Vector3(-185, 0, -55)
	var granite := CP.blocks(Color(0.62, 0.6, 0.58), Color(0.55, 0.53, 0.52), Color(0.36, 0.35, 0.35), Vector2(4.0, 3.0), 0.05)
	_own(_mi("GraniteTower", _box(Vector3(26, 100, 26)), granite, Transform3D(Basis.IDENTITY, tw + Vector3(0, 50, 0))), g)
	_own(_mi("TowerSetback", _box(Vector3(20, 24, 20)), granite, Transform3D(Basis.IDENTITY, tw + Vector3(0, 112, 0))), g)
	_own(_mi("Pyramid", _cyl(14.0, 26.0, 0.0, 4), _mat(Color(0.56, 0.54, 0.52), 0.7), Transform3D(Basis(Vector3.UP, PI * 0.25), tw + Vector3(0, 137, 0))), g)
	_own(_mi("Beacon", _sphere(1.6, 10), _mat(Color(1.0, 0.8, 0.4), 0.3, 0.0, 4.0), Transform3D(Basis.IDENTITY, tw + Vector3(0, 151, 0))), g)
	_windows(Rect2(tw.x - 13.0, tw.z - 13.0, 26.0, 26.0), 8.0, 98.0, 5.0, 3.4, Vector2(1.6, 3.4), 0.35)
	# Downtown towers west and north-west: glass and stone, lit windows.
	var bx: Array = []
	var bc: Array = []
	for k in 34:
		var a := rng.randf_range(-PI * 0.95, -PI * 0.35)
		var rr := rng.randf_range(210, 420)
		var p := Vector3(cos(a) * rr - 40.0, 0, sin(a) * rr * 0.9)
		if (p.x > -150.0 and p.z > -120.0) or absf(p.x) < RX + 30.0:
			continue
		var hh := rng.randf_range(40, 120)
		var w := rng.randf_range(22, 40)
		var d := rng.randf_range(22, 40)
		bx.append(Transform3D(Basis.from_scale(Vector3(w, hh, d)), p + Vector3.UP * hh * 0.5))
		bc.append(Color.from_hsv(0.56, rng.randf_range(0.15, 0.35), rng.randf_range(0.35, 0.6)) if k % 2 == 0 else Color.from_hsv(0.08, rng.randf_range(0.1, 0.25), rng.randf_range(0.5, 0.75)))
		_windows(Rect2(p.x - w * 0.5, p.z - d * 0.5, w, d), 6.0, hh - 4.0, 6.0, 5.0, Vector2(3.0, 3.0), 0.3)
	_scatter("Towers", _box(Vector3.ONE), _vertex_color_mat(0.3), bx, bc, g)
	_city_ring(g)
	# South-west downtown (behind the park, south of the capitol).
	var lo: Array = []
	var lc: Array = []
	for k in 40:
		var p := Vector3(rng.randf_range(-420, -160), 0, rng.randf_range(140, 420))
		var hh := rng.randf_range(14, 40)
		lo.append(Transform3D(Basis.from_scale(Vector3(rng.randf_range(20, 36), hh, rng.randf_range(20, 36))), p + Vector3.UP * hh * 0.5))
		lc.append(Color.from_hsv(rng.randf_range(0.03, 0.1), rng.randf_range(0.15, 0.4), rng.randf_range(0.45, 0.75)))
	# East Hartford: low buildings, trees, the river banks green north and
	# south.
	for k in 70:
		var p := Vector3(rng.randf_range(150, 520), 0, rng.randf_range(-450, 450))
		var hh := rng.randf_range(10, 30)
		lo.append(Transform3D(Basis.from_scale(Vector3(rng.randf_range(20, 44), hh, rng.randf_range(20, 40))), p + Vector3.UP * hh * 0.5))
		lc.append(Color.from_hsv(rng.randf_range(0.02, 0.12), rng.randf_range(0.1, 0.35), rng.randf_range(0.45, 0.8)))
	_scatter("LowCity", _box(Vector3.ONE), _vertex_color_mat(0.8), lo, lc, g)
	var crowns: Array = []
	for k in 120:
		var side := -1.0 if k % 2 == 0 else 1.0
		var p := Vector3(side * rng.randf_range(RX + 8.0, RX + 60.0), 0, rng.randf_range(110, 600) * (1.0 if k % 4 < 2 else -1.0))
		var s := rng.randf_range(7, 13)
		crowns.append(Transform3D(Basis.from_scale(Vector3(s, s * 1.2, s)), p + Vector3.UP * s))
	for k in 60:
		var p := Vector3(rng.randf_range(140, 400), 0, rng.randf_range(-300, 300))
		var s := rng.randf_range(7, 12)
		crowns.append(Transform3D(Basis.from_scale(Vector3(s, s * 1.2, s)), p + Vector3.UP * s))
	_scatter("FarTrees", _sphere(1.0, 8), _mat(Color(0.26, 0.36, 0.18), 0.95), crowns, [], g)
	# The next bridge downstream (stone arches) and a highway bridge
	# upstream, across the river far off.
	var arch_far := _mat(Color(0.6, 0.5, 0.42), 0.85)
	_own(_mi("FarBridge", _box(Vector3(RX * 2.0 + 60.0, 3.0, 20.0)), arch_far, Transform3D(Basis.IDENTITY, Vector3(0, 9.5, 420))), g)
	for x in range(-RX - 10, int(RX) + 20, 14):
		_own(_mi("FarPier", _box(Vector3(4.0, 20.0, 18.0)), arch_far, Transform3D(Basis.IDENTITY, Vector3(float(x), -2.0, 420))), g)
	_own(_mi("Highway", _box(Vector3(900.0, 3.0, 26.0)), _mat(Color(0.55, 0.55, 0.53), 0.8), Transform3D(Basis.IDENTITY, Vector3(0, 18.0, -460))), g)
	for x in range(-400, 401, 40):
		_own(_mi("HwyPier", _box(Vector3(4.0, 30.0, 6.0)), _mat(Color(0.55, 0.55, 0.53), 0.8), Transform3D(Basis.IDENTITY, Vector3(float(x), 2.0, -460))), g)


## City blocks on a street grid all round the arena (both banks), lower
## to the east, lit windows on the near ones.
func _city_ring(g: Node) -> void:
	var bx: Array = []
	var bc: Array = []
	var roofs: Array = []
	var pal := [Color(0.78, 0.66, 0.52), Color(0.62, 0.38, 0.3), Color(0.86, 0.84, 0.78), Color(0.55, 0.5, 0.46), Color(0.7, 0.58, 0.5), Color(0.46, 0.52, 0.6)]
	var areas := [Rect2(-330, 100, 640, 170), Rect2(-330, -280, 640, 170), Rect2(-420, -110, 250, 210), Rect2(150, -110, 220, 210)]
	for a: Rect2 in areas:
		var x := a.position.x
		while x < a.end.x:
			var z := a.position.y
			while z < a.end.y:
				var w := rng.randf_range(20, 30)
				var d := rng.randf_range(20, 30)
				var c := Vector3(x + w * 0.5, 0, z + d * 0.5)
				z += d + rng.randf_range(12, 16)
				if absf(c.x) < RX + w * 0.5 + 8.0:
					continue   # (the river)
				if c.x > -270.0 and c.x < -140.0 and c.z > -20.0 and c.z < 125.0:
					continue   # (the capitol grounds)
				if Vector2(c.x + 185.0, c.z + 55.0).length() < 30.0:
					continue   # (the granite tower)
				var west := c.x < 0.0
				var hh := rng.randf_range(18, 55) if west else rng.randf_range(10, 28)
				if absf(c.z) > 200.0 or absf(c.x) > 300.0:
					hh *= 0.8
				bx.append(Transform3D(Basis.from_scale(Vector3(w, hh, d)), c + Vector3.UP * hh * 0.5))
				bc.append(pal[rng.randi() % pal.size()])
				roofs.append(Transform3D(Basis.from_scale(Vector3(w * 0.3, 2.5, d * 0.3)), c + Vector3(rng.randf_range(-w, w) * 0.2, hh + 1.25, rng.randf_range(-d, d) * 0.2)))
				if c.length() < 260.0:
					_windows(Rect2(c.x - w * 0.5, c.z - d * 0.5, w, d), 5.0, hh - 3.0, 5.0, 4.2, Vector2(2.6, 2.8), 0.35)
			x += rng.randf_range(34, 44)
	_scatter("CityBlocks", _box(Vector3.ONE), _vertex_color_mat(0.85), bx, bc, g)
	_scatter("CityRoofs", _box(Vector3.ONE), _mat(Color(0.42, 0.42, 0.44), 0.8, 0.3), roofs, [], g)


# ================================================================ batched bits
func _flush(g0: Node) -> void:
	var g := _group("Batched", g0)
	_scatter("RailBars", _box(Vector3.ONE), iron, rail_bars, [], g)
	_scatter("RailPosts", _cyl(1.0, 1.0, -1.0, 6), iron, rail_posts, [], g)
	_scatter("BarrierRed", _hull_mesh(_jersey_pts()), _mat(Color(0.85, 0.16, 0.12), 0.7), stripes_y, [], g)
	_scatter("BarrierWhite", _hull_mesh(_jersey_pts()), _mat(Color(0.94, 0.94, 0.9), 0.7), stripes_k, [], g)
	var poles: Array = []
	var heads: Array = []
	var glow: Array = []
	for l: Array in lamps:
		var p: Vector3 = l[0]
		var h: float = l[1]
		poles.append(Transform3D(Basis.from_scale(Vector3(0.18, h, 0.18)), p + Vector3.UP * h * 0.5))
		heads.append(Transform3D(Basis.from_scale(Vector3(1.0, 0.4, 1.0)), p + Vector3.UP * (h + 0.2)))
		glow.append(Transform3D(Basis.from_scale(Vector3(0.7, 0.9, 0.7)), p + Vector3.UP * (h - 0.4)))
		# (night: each lamp lights the street round it)
		_light("StreetLight", p + Vector3.UP * (h - 1.0), Color(1.0, 0.76, 0.48), 3.2, 20.0, g)
	var green := _mat(Color(0.12, 0.18, 0.16), 0.45, 0.6)
	_scatter("LampPoles", _cyl(1.0, 1.0, -1.0, 8), green, poles, [], g)
	_scatter("LampHeads", _cyl(0.3, 1.0, 1.0, 8), green, heads, [], g)
	_scatter("LampGlow", _box(Vector3.ONE), lamp_m, glow, [], g, false)
	_scatter("WindowsDark", _box(Vector3.ONE), dark_glass, win_dark, [], g, false)
	_scatter("WindowsLit", _box(Vector3.ONE), lit_glass, win_lit, [], g, false)
	var xf: Array = []
	var cols: Array = []
	for t: Array in trees:
		var p: Vector3 = t[0]
		var h: float = t[1]
		var w := rng.randf_range(0.85, 1.05) * 0.8
		xf.append(Transform3D(Basis.from_scale(Vector3(w, 1.0, w) * h).rotated(Vector3.UP, rng.randf() * TAU), p))
		var v := rng.randf_range(0.9, 1.1)
		cols.append(Color(v * 1.05, v, v * 0.85))
		_col("Trunk", Vector3(0.155 * h * w * 1.6, 8.0, 0.155 * h * w * 1.6), Transform3D(Basis.IDENTITY, p + Vector3.UP * 4.0), g, "wood")
	_kit_scatter("Trees", [KIT_ROUND[1], KIT_ROUND[2]], xf, cols, g, 1.0, true)


func _jersey_pts() -> PackedVector3Array:
	return PackedVector3Array([Vector3(-0.45, 0, -0.5), Vector3(0.45, 0, -0.5), Vector3(-0.45, 0, 0.5), Vector3(0.45, 0, 0.5),
		Vector3(-0.2, 1.1, -0.5), Vector3(0.2, 1.1, -0.5), Vector3(-0.2, 1.1, 0.5), Vector3(0.2, 1.1, 0.5)])


# ================================================================ spawns etc
func _spawns(g0: Node) -> void:
	var g := _group("Spawns", g0)
	_bay("Spawn1", Vector3(-127, 0, 85), Vector3(1, 0, -0.6), g, hedge_m)
	# (the west terrace bay: the south end of the dock, the boundary wall
	# behind, open to the ramp band beside it)
	_battle_spawn("Spawn2", Vector3(-26, DOCK, 88.5), Vector3(0, 0, -1), g)
	_own(_mi("BayPaint", _box(Vector3(5.6, 0.02, 6.0)), _mat(Color(0.95, 0.5, 0.1, 0.35), 0.6), Transform3D(Basis.IDENTITY, Vector3(-26, DOCK + 0.03, 88.4))), g)
	_blk("BayCrates", -23.6, -22.2, DOCK, DOCK + 1.8, 83.0, 91.6, planks, g, "wood")
	_bay("Spawn3", Vector3(27, 0, -87.6), Vector3(0, 0, 1), g, gconc)
	_bay("Spawn4", Vector3(119, 0, 30), Vector3(-1, 0, 0), g, lime)


func _bay(node_name: String, p: Vector3, facing: Vector3, g: Node, mat: Material) -> void:
	var f := facing.normalized()
	_battle_spawn(node_name, p, f, g)
	var b := Basis(Vector3.UP, atan2(-f.x, -f.z))
	_solid_box("BayBack", Vector3(7, 1.6, 0.6), Transform3D(b, p + b * Vector3(0, 0.8, 3.6)), mat, g, "concrete")
	for k: float in [-1.0, 1.0]:
		_solid_box("BaySide", Vector3(0.6, 1.6, 5.0), Transform3D(b, p + b * Vector3(k * 3.8, 0.8, 1.4)), mat, g, "concrete")
	_own(_mi("BayPaint", _box(Vector3(5.6, 0.02, 6.0)), _mat(Color(0.95, 0.5, 0.1, 0.35), 0.6), Transform3D(b, p + b * Vector3(0, 0.03, 0.6))), g)


func _pickups(g0: Node) -> void:
	var g := _group("Pickups", g0)
	# The doc's plan: health on the west park path and in the garage ground
	# bay, turbo on the bridge approach and at the east terrace entrance,
	# weapons by the bridge cover island and on the lower dock route
	# (platform A), special charge on the convention roof.
	_battle_pickup("health", Vector3(-104, 0, 48), g)
	_battle_pickup("health", Vector3(46, 0, -84), g)
	_battle_pickup("turbo", Vector3(-98, 4.0, BZC), g)
	_battle_pickup("turbo", Vector3(58, 0, 30), g)
	_battle_pickup("weapon", Vector3(-34, DECK, BZ0 + 7.0), g)
	_battle_pickup("weapon", Vector3(-9, DOCK, CROSS_Z), g)
	_battle_pickup("special", Vector3(96, ROOF, 56), g)
	# Extras on the other approaches (all on route points), split between
	# the banks, ground-level alternatives for every upper one.
	_battle_pickup("health", Vector3(-83, 0, -68), g)
	_battle_pickup("health", Vector3(58, 0, 52), g)
	_battle_pickup("health", Vector3(-27.5, DOCK, -58), g)
	_battle_pickup("health", Vector3(27.5, DOCK, 52), g)
	_battle_pickup("turbo", Vector3(-62, 0, 86), g)
	_battle_pickup("turbo", Vector3(90, ROOF, -76), g)
	_battle_pickup("turbo", Vector3(-126, 0, -85), g)
	_battle_pickup("turbo", Vector3(118, ROOF, 86), g)
	for p: Vector3 in [Vector3(-104, 0, -85), Vector3(-104, 0, -8), Vector3(-80, 0, 14), Vector3(48, ROOF, -60), Vector3(62, 0, -20),
			Vector3(96, 0, 4), Vector3(27.5, DOCK, 12), Vector3(38.5, DOCK, 90), Vector3(-38.5, DOCK, -86), Vector3(-62, 0, 20), Vector3(64, 0, 76)]:
		_battle_pickup("weapon", p, g)
	_battle_pickup("weapon", Vector3(-131, 3, 42), g, "homing")
	_battle_pickup("weapon", Vector3(-2, BARGE_Y, 70), g, "homing")
	_battle_pickup("weapon", Vector3(9, DOCK, CROSS_Z), g, "mine")
	_battle_pickup("weapon", Vector3(80, ROOF, 4), g, "rear")
	_battle_pickup("special", Vector3(-94, 0, 36), g)
	_battle_pickup("special", Vector3(30, ROOF, -50), g)


func _navs(g0: Node) -> void:
	var g := _group("Nav", g0)
	var pts := {
		# Bushnell Park
		"psw": [Vector3(-124, 0, 82), ["ps", "pw", "pst2"]],
		"ps": [Vector3(-100, 0, 84), ["psw", "pse", "pw", "pcs"]],
		"pse": [Vector3(-80, 0, 84), ["ps", "rss", "pe", "pcs"]],
		"pcs": [Vector3(-94, 0, 78), ["ps", "pse"]],
		"pw": [Vector3(-108, 0, 50), ["psw", "ps", "pst", "pc", "pe", "pn"]],
		"pst": [Vector3(-120, 1.5, 50), ["pw", "pl"]],
		"pst2": [Vector3(-120, 1.5, 64), ["psw", "pl"]],
		"pl": [Vector3(-131, 3, 42), ["pst", "pst2"]],
		"pc": [Vector3(-94, 0, 36), ["pw", "pe", "pn", "pne"]],
		"pe": [Vector3(-80, 0, 52), ["pc", "pw", "pse", "rs"]],
		"pn": [Vector3(-104, 0, 22), ["pc", "pw", "parch", "pnw"]],
		"pnw": [Vector3(-128, 0, 14), ["pn", "mw"]],
		"parch": [Vector3(-104, 0, 7), ["pn", "mc"]],
		"pne": [Vector3(-80, 0, 14), ["pc", "me", "rm"]],
		# Main Street and downtown
		"mw": [Vector3(-129, 0, -4), ["pnw", "mc", "am"]],
		"mc": [Vector3(-104, 0, -8), ["mw", "me", "parch"]],
		"me": [Vector3(-76, 0, -6), ["mc", "pne", "rbs"]],
		"am": [Vector3(-129, 0, -32), ["mw", "dsw", "b0"]],
		"dsw": [Vector3(-126, 0, -51), ["am", "dw", "ds"]],
		"dw": [Vector3(-126, 0, -68), ["dsw", "dnw"]],
		"dnw": [Vector3(-126, 0, -85), ["dw", "dn"]],
		"dn": [Vector3(-104, 0, -85), ["dnw", "dne"]],
		"dne": [Vector3(-83, 0, -85), ["dn", "de", "rn"]],
		"de": [Vector3(-83, 0, -68), ["dne", "dse", "rn"]],
		"dse": [Vector3(-83, 0, -51), ["de", "ds", "rbn"]],
		"ds": [Vector3(-104, 0, -51), ["dse", "dsw"]],
		# The bridge (a spur: the leap is not a route)
		"b0": [Vector3(-116, 1.0, BZC), ["am", "b1"]],
		"b1": [Vector3(-98, 4.0, BZC), ["b0", "b2"]],
		"b2": [Vector3(-80, 7.0, BZC), ["b1", "b3"]],
		"b3": [Vector3(-64, DECK, BZC), ["b2", "b4"]],
		"b4": [Vector3(-46, DECK, BZC), ["b3", "b5"]],
		"b5": [Vector3(-28, DECK, BZC), ["b4"]],
		# The riverside drive
		"rn": [Vector3(-62, 0, -84), ["dne", "de", "rbn"]],
		"rbn": [Vector3(-62, 0, -52), ["rn", "dse", "rb", "wm3"]],
		"rb": [Vector3(-66, 0, BZC), ["rbn", "rbs"]],
		"rbs": [Vector3(-62, 0, -12), ["rb", "me", "rm", "wm5"]],
		"rm": [Vector3(-62, 0, 20), ["rbs", "pne", "rs"]],
		"rs": [Vector3(-62, 0, 56), ["rm", "pe", "rss", "wm10"]],
		"rss": [Vector3(-62, 0, 86), ["rs", "pse"]],
		# West ramp band and dock
		"wm1": [Vector3(-38.5, DOCK, -86), ["wm2", "wd1"]],
		"wm2": [Vector3(-38.5, -2.5, -67), ["wm1", "wm3"]],
		"wm3": [Vector3(-38.5, 0, -50), ["wm2", "wm4", "rbn"]],
		"wm4": [Vector3(-38.5, 0, BZC), ["wm3", "wm5"]],
		"wm5": [Vector3(-38.5, 0, -12), ["wm4", "wm6", "rbs"]],
		"wm6": [Vector3(-38.5, -2.5, 5), ["wm5", "wm7"]],
		"wm7": [Vector3(-38.5, DOCK, 22), ["wm6", "wm8", "wd5"]],
		"wm8": [Vector3(-38.5, DOCK, 38), ["wm7", "wm9", "wd5"]],
		"wm9": [Vector3(-38.5, -2.5, 54), ["wm8", "wm10"]],
		"wm10": [Vector3(-38.5, 0, 66), ["wm9", "wm11", "rs"]],
		"wm11": [Vector3(-38.5, -2.5, 78), ["wm10", "wm12"]],
		"wm12": [Vector3(-38.5, DOCK, 89.5), ["wm11", "wds"]],
		"wd1": [Vector3(-27.5, DOCK, -84), ["wm1", "wd2", "whd"]],
		"whd": [Vector3(-17, DOCK, -80), ["wd1"]],
		"wd2": [Vector3(-27.5, DOCK, -58), ["wd1", "wd3"]],
		"wd3": [Vector3(-27.5, DOCK, BZC), ["wd2", "wd4"]],
		"wd4": [Vector3(-27.5, DOCK, -6), ["wd3", "wd5"]],
		"wd5": [Vector3(-27.5, DOCK, CROSS_Z), ["wd4", "wm7", "wm8", "xw", "wd6"]],
		"wd6": [Vector3(-30, DOCK, 56), ["wd5", "wd7"]],
		"wd7": [Vector3(-29, DOCK, 82), ["wd6", "wds"]],
		"wds": [Vector3(-31, DOCK, 89.5), ["wd7", "wm12"]],
		# The crossing
		"xw": [Vector3(-18, DOCK, CROSS_Z), ["wd5", "pa"]],
		"pa": [Vector3(-9, DOCK, CROSS_Z), ["xw", "xm"]],
		"xm": [Vector3(0, DOCK, CROSS_Z), ["pa", "pb"]],
		"pb": [Vector3(9, DOCK, CROSS_Z), ["xm", "xe"]],
		"xe": [Vector3(18, DOCK, CROSS_Z), ["pb", "ed2"]],
		# East dock and ramp band
		"ed0": [Vector3(27.5, 0, -13), ["ed1", "g30_20"]],
		"ed1": [Vector3(27.5, -2.5, -1), ["ed0", "ed2"]],
		"ed2": [Vector3(27.5, DOCK, CROSS_Z), ["ed1", "xe", "ed3", "em3"]],
		"ed3": [Vector3(27.5, DOCK, 52), ["ed2", "ed4"]],
		"ed4": [Vector3(27.5, DOCK, 70), ["ed3", "ed5", "gpl"]],
		"gpl": [Vector3(14, -5.3, 70), ["ed4", "bg"]],
		"bg": [Vector3(-2, BARGE_Y, 70), ["gpl"]],
		"ed5": [Vector3(27.5, DOCK, 89), ["ed4", "em7", "ehd"]],
		"ehd": [Vector3(17, DOCK, 85), ["ed5"]],
		"em1": [Vector3(38.5, 0, -4), ["em2", "e1", "g30_20"]],
		"em2": [Vector3(38.5, -2.5, 16), ["em1", "em3"]],
		"em3": [Vector3(38.5, DOCK, 32), ["em2", "em4", "ed2"]],
		"em4": [Vector3(38.5, -2.5, 49), ["em3", "em5"]],
		"em5": [Vector3(38.5, 0, 64), ["em4", "em6", "e3", "e4"]],
		"em6": [Vector3(38.5, -2.5, 79), ["em5", "em7"]],
		"em7": [Vector3(38.5, DOCK, 90), ["em6", "ed5"]],
		# East street, convention street, the service court and lobby
		"e1": [Vector3(58, 0, 4), ["em1", "e2", "c1", "g46_20"]],
		"e2": [Vector3(58, 0, 30), ["e1", "e3"]],
		"e3": [Vector3(58, 0, 52), ["e2", "e4", "em5"]],
		"e4": [Vector3(58, 0, 66), ["e3", "e5", "em5"]],
		"e5": [Vector3(52, 0, 86), ["e4", "rr1"]],
		"c1": [Vector3(76, 0, 2), ["e1", "c2", "g62_20", "g77_20"]],
		"c2": [Vector3(96, 0, 2), ["c1", "c3", "ra1"]],
		"c3": [Vector3(116, 0, 4), ["c2", "ct1"]],
		"ct1": [Vector3(112, 0, 30), ["c3", "lb1"]],
		"lb1": [Vector3(92, 0, 33), ["ct1", "lb2"]],
		"lb2": [Vector3(80, 0, 33), ["lb1"]],
		# The return ramp and the convention roof
		"rr1": [Vector3(62, 0.67, 86), ["e5", "rr2"]],
		"rr2": [Vector3(80, 3.67, 86), ["rr1", "rr3"]],
		"rr3": [Vector3(98, 6.67, 86), ["rr2", "rr4"]],
		"rr4": [Vector3(118, ROOF, 86), ["rr3", "crse"]],
		"crse": [Vector3(118, ROOF, 70), ["rr4", "crs", "cre"]],
		"crs": [Vector3(96, ROOF, 72), ["crse", "crc", "crw"]],
		"cre": [Vector3(116, ROOF, 54), ["crse", "crc"]],
		"crc": [Vector3(96, ROOF, 56), ["crs", "cre", "crw", "crn"]],
		"crw": [Vector3(80, ROOF, 52), ["crc", "crs", "crnw"]],
		"crn": [Vector3(92, ROOF, 32), ["crc", "crnw"]],
		"crnw": [Vector3(80, ROOF, 24), ["crw", "crn", "sb1"]],
		# The skybridge and the garage roof
		"sb1": [Vector3(80, ROOF, 4), ["crnw", "sb0"]],
		"sb0": [Vector3(80, ROOF, -16), ["sb1", "grs", "gre"]],
		"grs": [Vector3(56, ROOF, -16), ["sb0", "grsw", "grc"]],
		"grsw": [Vector3(30, ROOF, -20), ["grs", "grw", "grc"]],
		"grw": [Vector3(30, ROOF, -50), ["grsw", "grm", "grnw"]],
		"grnw": [Vector3(34, ROOF, -68), ["grw", "grm"]],
		"grc": [Vector3(48, ROOF, BZC), ["grs", "grsw", "grm", "gre"]],
		"grm": [Vector3(48, ROOF, -60), ["grc", "grw", "grnw", "grn", "gre"]],
		"grn": [Vector3(58, ROOF, -76), ["grm", "grne"]],
		"grne": [Vector3(88, ROOF, -80), ["grn", "ra4"]],
		"gre": [Vector3(76, ROOF, -48), ["grm", "grc", "sb0"]],
		# The garage ramp
		"ra4": [Vector3(90, ROOF, -76), ["grne", "ra3"]],
		"ra3": [Vector3(90, 6.0, -54), ["ra4", "ra2"]],
		"ra2": [Vector3(90, 3.0, -38), ["ra3", "ra1"]],
		"ra1": [Vector3(90, 0, -16), ["ra2", "c2", "g77_20"]],
	}
	# The garage's ground level: a grid between the columns (the wrecks
	# block three of its links).
	var gx := [30, 46, 62, 77]
	var gz := [-84, -64, -44, -20]
	var blocked := ["46_-64|46_-44", "62_-84|62_-64", "30_-44|30_-20"]
	for xi in gx.size():
		for zi in gz.size():
			var id := "g%d_%d" % [gx[xi], absi(gz[zi])]
			var links: Array = []
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var xj: int = xi + d.x
				var zj: int = zi + d.y
				if xj < 0 or xj >= gx.size() or zj < 0 or zj >= gz.size():
					continue
				var k1 := "%d_%d|%d_%d" % [gx[xi], gz[zi], gx[xj], gz[zj]]
				var k2 := "%d_%d|%d_%d" % [gx[xj], gz[zj], gx[xi], gz[zi]]
				if k1 in blocked or k2 in blocked:
					continue
				links.append("g%d_%d" % [gx[xj], absi(gz[zj])])
			pts[id] = [Vector3(float(gx[xi]), 0, float(gz[zi])), links]
	for id in pts:
		_nav(id, pts[id][0], pts[id][1], g)
