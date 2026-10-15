extends "res://tools/arena_kit.gd"
## Basher Park level 4: Meriden Skatepark (Rauel's design doc, level 4;
## concept art direction B4: a proper concrete town skatepark at midday,
## pale concrete, deep-blue bowls, orange coping, green lawn, graffiti).
## North is -z. The park (x -116..116, z -94..90, the doc's 85 x 65 m about
## 2.7 times over) is fenced all round:
##   - the start: the parking roll-in (south-west, on a platform at 6 m)
##     dropping east toward the small bowl,
##   - the bowl complex in the middle (sculpted concrete, x -46..32): the
##     small bowl (south, shallow, a notch in its south wall), the medium
##     bowl (a concrete island, its south channel - the raised "love-seat"
##     channel - to the small bowl), the spine between the medium bowl and
##     the large kidney bowl (north, 7.4 m deep and near vertical at its
##     deep end, an island in it, pool tiles and orange coping),
##   - the street plaza (east): the five-step set off the terrace with its
##     handrail and hubba ledges, the two-sided funbox (its kinked rail is
##     the signature), the A-frame (its rail, hollow underneath), the raised
##     (manual) pad, a pyramid with hubbas, a flat rail, low ledges, picnic
##     tables,
##   - the half pipe along the north edge (sunk 4.9 m, decks at 1.5, steel
##     coping both sides): a steep roll-in from a platform at its east end,
##     a launch kicker on its south deck toward the office roof,
##   - the snake run down the west boundary (banked turns, rollers, marked
##     drainage edges) into the full pipe (magnetic, so you can loop it;
##     a lit chamber with columns in the middle; a low-speed bypass lane
##     beside it), out into the office yard,
##   - the office and parking: the park office shed (dumpster approach from
##     the parking lane, a lockable parapet, the chute down its back), the
##     parking lane back to the start.
## Main loop: roll in -> small bowl -> (channel) medium bowl -> plaza ->
## (bank, roll-in) half pipe -> office yard -> parking lane -> roll in.
## Elevated: large bowl coping -> half-pipe deck -> deck kicker -> office
## roof -> chute. Speed loop: parking -> snake run -> full pipe -> yard.
## Built in world metres (no group scale).
## Run: godot --headless --path . --script res://tools/build_basher_meriden_skatepark.gd

# ---------------------------------------------------------------- layout
const PX0 := -116.0       # the fence
const PX1 := 116.0
const PZ0 := -94.0
const PZ1 := 90.0
# The bowl complex (one sculpted surface).
const BZX0 := -46.0
const BZX1 := 32.0
const BZZ0 := -50.0
const BZZ1 := 72.0
const S_C := Vector2(-14, 47)        # small bowl (rounded rectangle)
const S_H := Vector2(17, 11)
const M_C := Vector2(-4, 15)         # medium bowl
const M_H := Vector2(24, 11)
const L_C := Vector2(-9, -20.4)      # the large kidney bowl: an ellipse...
const L_R := Vector2(28, 25.5)
const L_BITE := Vector2(-9, -54)     # ... with a bite out of its north side
const L_BITE_R := 13.0
const SPINE_Z := 4.0                 # the spine between the medium and large bowls
const CH_X := -2.0                   # the channel between the small and medium bowls
const CH_ZM := 31.0                  # (its hump, on the deck between them)
const BOWL_BOX := [Rect2(-32, 35, 36, 24), Rect2(-29, 3, 50, 24), Rect2(-38, -47, 58, 52)]
const BOWL_NAMES := ["SMALL BOWL", "MEDIUM BOWL", "KIDNEY BOWL"]
const BOWL_IDS := ["small", "medium", "kidney"]
## Concrete islands: [centre, top radius, foot radius, height, bowl].
const ISLANDS := [[Vector2(-9, -21), 2.2, 6.0, 2.8, 2]]
# The half pipe (x -40..58, z -94..-53).
const HZC := -75.0        # its centre line
const HF := 4.0           # half the flat
## (Wide transitions: the car's up only follows slopes to 55 degrees and
## lags a tight curve, so at 30 m/s it hits a small radius instead of
## riding it; the airport's quarter pipe that works is 12.6 m.)
const HRT := 12.0         # transition radius
const HDECK := 1.5        # the decks
const HBOT := -7.5        # the flat (9 m below the decks: walls to 75 degrees)
# The snake run (x -116..-80, z -10..90) and the full pipe.
const SX0 := -97.0
const SZ_S := 80.0        # its south end (the start of the run)
const SZ_N := -10.0       # its north end (the full pipe's mouth)
const SF := 4.2           # half the flat bottom
const FP_X := -97.0
const FP_R := 5.5
const FP_W := 0.6
const CH_Z0 := -31.0      # the chamber in the middle of the full pipe
const CH_Z1 := -43.0
const FP_END := -60.0     # the full pipe's north mouth (into the office yard)
const CH_M := (CH_Z0 + CH_Z1) * 0.5
# The office shed.
const OX0 := -72.0
const OX1 := -48.0
const OZ0 := -72.0
const OZ1 := -54.0
const OY := 5.0
# The street plaza's rail line (the stair rail, the funbox rail, the A-frame rail).
const RX := 74.9

# ---------------------------------------------------------------- materials
var m_deck: ShaderMaterial
var m_plaza: ShaderMaterial
var m_tile: ShaderMaterial
var m_lawn: ShaderMaterial
var m_brick: ShaderMaterial
var m_stone: ShaderMaterial
var m_conc: StandardMaterial3D
var m_conc_dark: StandardMaterial3D
var m_conc_warm: StandardMaterial3D
var m_blue_s: StandardMaterial3D
var m_blue_m: StandardMaterial3D
var m_blue_l: StandardMaterial3D
var m_hp_wall: StandardMaterial3D
var m_hp_deck: StandardMaterial3D
var m_asphalt: StandardMaterial3D
var m_pipe: StandardMaterial3D
var m_wood: StandardMaterial3D
var m_steel: StandardMaterial3D
var m_dark: StandardMaterial3D
var m_office: StandardMaterial3D
var m_green: StandardMaterial3D
var m_yellow: StandardMaterial3D
var m_funbox: StandardMaterial3D
var m_aframe: StandardMaterial3D
var m_pyramid: StandardMaterial3D
var m_panel: ShaderMaterial

## Batched details: key -> [mesh, material, transforms, shadows].
var _sc := {}
var _tree_xf: Array = []
var _tree_far: Array = []
var _gf_xf: Array = []
var _gf_col: Array = []
const GF_COLS := [Color(1.0, 0.3, 0.55), Color(0.2, 0.85, 0.95), Color(1.0, 0.82, 0.15), Color(0.45, 0.92, 0.3), Color(1.0, 0.5, 0.12), Color(0.66, 0.36, 0.96), Color(0.18, 0.5, 1.0)]
## Each bowl's rim: [[point, outward normal], ...] about 0.6 m apart.
var _rims: Array = []


func _configure() -> void:
	EDGE_RAILS = true
	OUT = "res://scenes/basher/meriden_skatepark.tscn"
	TRACK_ID = "basher_meriden_skatepark"
	TRACK_NAME = "Meriden Skatepark"
	ARENA = true
	USE_TERRAIN = false
	# Midday summer sun, high in the south-south-west: crisp shadows in the bowls.
	SUN = {"color": Color(1.0, 0.96, 0.88), "energy": 1.3, "rot": Vector3(-58, 330, 0)}
	SKY = {"top": Color(0.3, 0.52, 0.88), "horizon": Color(0.74, 0.84, 0.95), "ground": Color(0.3, 0.36, 0.24)}
	LOOK = {"sky": "table_mountain_2_puresky", "sky_energy": 1.15, "warmth": 0.35, "sun_el": 56.0, "min_sun": 50.0,
		"sun_energy": 2.0, "haze": 0.0004, "saturation": 1.25, "ambient": 0.7}


func _features() -> void:
	_mats()
	var g := _group("Skatepark")
	_ground(g)
	_bowls(g)
	_half_pipe(g)
	_snake(g)
	_full_pipe(g)
	_plaza(g)
	_office(g)
	_parking(g)
	_start_area(g)
	_fence(g)
	_props(g)
	_outside(g)
	_collectibles(g)
	_career(g)
	_flush(g)
	var start := Marker3D.new()
	start.name = "Start"
	start.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-62, 6.0 + 0.6, 50))
	_own(start, _root)
	_manager("StuntManager", "res://scripts/stunt/stunt_manager.gd", {
		"level_id": "meriden_skatepark", "bounds_polygon": PackedVector2Array([Vector2(PX0, PZ0), Vector2(PX1, PZ0), Vector2(PX1, PZ1), Vector2(PX0, PZ1)]), "level_name": "Meriden Skatepark", "target_score": 25000,
		"music_track": "park", "start_path": NodePath("../Start"), "kill_height": -25.0,
		"has_signature": true, "signature_name": "FUNBOX RAIL"})


# ---------------------------------------------------------------- helpers
func _shader(path: String, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	return m


func _mats() -> void:
	m_deck = _shader("res://shaders/stone_blocks.gdshader", {"stone_a": Color(0.84, 0.83, 0.79), "stone_b": Color(0.77, 0.76, 0.72), "joint": Color(0.55, 0.54, 0.51), "block": Vector2(3.0, 3.0), "joint_w": 0.05})
	m_plaza = _shader("res://shaders/stone_blocks.gdshader", {"stone_a": Color(0.8, 0.78, 0.73), "stone_b": Color(0.71, 0.69, 0.65), "joint": Color(0.48, 0.46, 0.43), "block": Vector2(2.5, 2.5), "joint_w": 0.05})
	m_panel = _shader("res://shaders/stone_blocks.gdshader", {"stone_a": Color(0.74, 0.73, 0.7), "stone_b": Color(0.66, 0.65, 0.62), "joint": Color(0.42, 0.41, 0.4), "block": Vector2(4.0, 2.0), "joint_w": 0.06})
	m_tile = _shader("res://shaders/stone_blocks.gdshader", {"stone_a": Color(0.2, 0.5, 0.86), "stone_b": Color(0.32, 0.62, 0.92), "joint": Color(0.92, 0.94, 0.96), "block": Vector2(0.55, 0.55), "joint_w": 0.05})
	m_lawn = _shader("res://shaders/lawn.gdshader", {"grass_a": Color(0.36, 0.6, 0.22), "grass_b": Color(0.26, 0.48, 0.15), "stripe": 14.0})
	m_brick = _shader("res://shaders/stone_blocks.gdshader", {"stone_a": Color(0.66, 0.3, 0.22), "stone_b": Color(0.55, 0.24, 0.18), "joint": Color(0.8, 0.76, 0.7), "block": Vector2(1.4, 0.5), "joint_w": 0.07})
	m_stone = _shader("res://shaders/stone_blocks.gdshader", {"stone_a": Color(0.6, 0.55, 0.48), "stone_b": Color(0.5, 0.46, 0.4), "joint": Color(0.36, 0.33, 0.3), "block": Vector2(2.2, 1.1), "joint_w": 0.1})
	m_conc = _tex_mat(Color(0.82, 0.81, 0.78), "asphalt", 0.1, 0.75)
	m_conc_dark = _tex_mat(Color(0.66, 0.65, 0.63), "asphalt", 0.1, 0.8)
	m_conc_warm = _tex_mat(Color(0.86, 0.8, 0.7), "asphalt", 0.1, 0.8)
	m_blue_s = _tex_mat(Color(0.42, 0.7, 0.92), "asphalt", 0.12, 0.55)
	m_blue_m = _tex_mat(Color(0.22, 0.48, 0.86), "asphalt", 0.12, 0.55)
	m_blue_l = _tex_mat(Color(0.1, 0.26, 0.7), "asphalt", 0.12, 0.5)
	m_hp_wall = _tex_mat(Color(0.36, 0.56, 0.6), "asphalt", 0.1, 0.55)
	m_hp_deck = _tex_mat(Color(0.66, 0.4, 0.32), "asphalt", 0.1, 0.75)
	m_funbox = _tex_mat(Color(0.24, 0.62, 0.56), "asphalt", 0.12, 0.6)
	m_aframe = _tex_mat(Color(0.86, 0.32, 0.22), "asphalt", 0.12, 0.6)
	m_pyramid = _tex_mat(Color(0.92, 0.7, 0.24), "asphalt", 0.12, 0.65)
	m_asphalt = _tex_mat(Color(0.3, 0.3, 0.32), "asphalt", 0.08, 0.9)
	m_pipe = _tex_mat(Color(0.76, 0.75, 0.72), "asphalt", 0.1, 0.8)
	m_pipe.cull_mode = BaseMaterial3D.CULL_DISABLED
	m_wood = _tex_mat(Color(0.78, 0.56, 0.34), "planks", 0.3, 0.75)
	m_steel = _mat(Color(0.74, 0.76, 0.8), 0.3, 0.85)
	m_dark = _mat(Color(0.12, 0.12, 0.13), 0.8)
	m_office = _tex_mat(Color(0.9, 0.86, 0.74), "asphalt", 0.15, 0.85)
	m_green = _mat(Color(0.15, 0.42, 0.25), 0.55, 0.3)
	m_yellow = _mat(Color(1.0, 0.8, 0.12), 0.55)
	var unit := _box(Vector3.ONE)
	var rod := _cyl(1.0, 1.0, -1.0, 10)
	_reg("Coping", rod, _mat(Color(1.0, 0.48, 0.1), 0.35, 0.45))
	_reg("CopingW", rod, _mat(Color(0.96, 0.95, 0.92), 0.4, 0.3))
	_reg("SteelRod", rod, m_steel)
	_reg("Post", _cyl(1.0, 1.0, -1.0, 8), _mat(Color(0.36, 0.38, 0.41), 0.5, 0.7))
	_reg("Steel", unit, m_steel)
	_reg("Dark", unit, m_dark)
	_reg("Grate", unit, _mat(Color(0.16, 0.17, 0.18), 0.5, 0.7), false)
	_reg("Yellow", unit, m_yellow, false)
	_reg("White", unit, _mat(Color(0.95, 0.95, 0.93), 0.6), false)
	_reg("Glass", unit, _mat(Color(0.22, 0.32, 0.42), 0.1, 0.5))
	_reg("Trim", unit, _mat(Color(0.95, 0.93, 0.88), 0.6))
	_reg("Lamp", unit, _mat(Color(1.0, 0.95, 0.82), 0.3, 0.0, 2.0), false)
	_reg("Wheel", _cyl(1.0, 1.0, -1.0, 14), _mat(Color(0.08, 0.08, 0.08), 0.85))
	_reg("Wood", unit, m_wood)
	_reg("Red", unit, _mat(Color(0.85, 0.16, 0.14), 0.5, 0.2))
	_reg("Blue", unit, _mat(Color(0.18, 0.4, 0.85), 0.5, 0.2))
	_reg("Green", unit, m_green)
	_reg("Orange", unit, _mat(Color(1.0, 0.5, 0.12), 0.55))
	_reg("Hedge", unit, _mat(Color(0.2, 0.42, 0.16), 0.95))
	_reg("Concrete", unit, m_conc)
	_reg("Stone", unit, m_stone)
	_reg("Brick", unit, m_brick)
	_reg("Bin", _cyl(1.0, 1.0, -1.0, 12), _mat(Color(0.2, 0.36, 0.24), 0.6, 0.3))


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
	if not _tree_xf.is_empty():
		_kit_scatter("Trees", KIT_ROUND, _tree_xf, [], g, 1.0, true)
	if not _tree_far.is_empty():
		_kit_scatter("FarTrees", KIT_ROUND, _tree_far, [], g, 1.0, true, false)


func _bxf(c: Vector3, s: Vector3, b := Basis.IDENTITY) -> Transform3D:
	return Transform3D(b * Basis.from_scale(s), c)


func _bx(nm: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, mat: Material, parent: Node, surface := "concrete") -> StaticBody3D:
	return _solid_box(nm, Vector3(x1 - x0, y1 - y0, z1 - z0), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)), mat, parent, surface)


func _yaw_to(d: Vector3) -> float:
	return atan2(-d.x, -d.z)


## A rod (batched) from a to b.
func _rod(key: String, a: Vector3, b: Vector3, r: float) -> void:
	var d := b - a
	var ln := d.length()
	if ln < 0.01:
		return
	_put(key, Transform3D(Basis(Quaternion(Vector3.UP, d / ln)) * Basis.from_scale(Vector3(r, ln, r)), (a + b) * 0.5))


## Coping along points: orange with a white block every few metres.
func _coping(pts: Array, r := 0.2) -> void:
	var acc := 0.0
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var ln := a.distance_to(b)
		if ln < 0.01:
			continue
		var key := "CopingW" if int((acc + ln * 0.5) / 1.5) % 4 == 3 else "Coping"
		_rod(key, a, b, r)
		acc += ln


## Vert air out of a steep wall (the airport quarter pipe's lip launch: up
## the wall moving out, you're turned nose-up a little inside the wall and
## shot straight up, back down into it). The stunt rig checks a lip's band
## as an endless strip along it (out -2.5..1 m, height +-3 m), so these are
## single points (nothing grinds them), set 5 m below the rim so ground
## level is out of reach, and only where the strip crosses no other sunken
## area (checked by hand: see the report).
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


## Posts under a rail down to y = floor_y(point) every `every` metres.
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


## A rail in the plaza: the StuntRail, its tube and posts down to the floor.
func _rail(nm: String, id: String, display: String, pts: Array, parent: Node, floor_y: Callable, signature := false) -> Path3D:
	var path := _stunt_rail(nm, id, display, pts, parent, INF, signature)
	_rail_posts(pts, 5.0, floor_y)
	return path


func _tree(p: Vector3, h: float, parent: Node = null) -> void:
	_tree_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * h), p))
	if parent:
		_solid_cyl("Trunk", 0.45 * h / 12.0 + 0.25, 4.0, p + Vector3(0, 2.0, 0), _mat(Color(0.36, 0.25, 0.16)), parent)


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
	# A swoosh under it and a few stars.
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
		if w > 2.0 and rng.randf() < 0.8:
			_graffiti(a.lerp(b, (k + w * 0.5) / ln), n, w, h * rng.randf_range(0.8, 1.1))
		k += w + gap * rng.randf_range(0.5, 1.2)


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
	# Outside the fence: lawn (four pieces round the park, nothing under the bowls).
	_floor("LawnN", Rect2(-600, -700, 1200, 700 + PZ0), -0.05, m_lawn, g, "grass")
	_floor("LawnS", Rect2(-600, PZ1, 1200, 600), -0.05, m_lawn, g, "grass")
	_floor("LawnW", Rect2(-600, PZ0, 600 + PX0, PZ1 - PZ0), -0.05, m_lawn, g, "grass")
	_floor("LawnE", Rect2(PX1, PZ0, 600, PZ1 - PZ0), -0.05, m_lawn, g, "grass")
	# Inside: the flat parts (the bowls, half pipe and snake run are sculpted).
	_floor("Plaza", Rect2(32, -50, PX1 - 32, PZ1 + 50), 0.0, m_plaza, g, "concrete")
	_floor("PlazaEdge", Rect2(58, -53, PX1 - 58, 3), 0.0, m_plaza, g, "concrete")
	_floor("PlazaNorth", Rect2(58, PZ0, PX1 - 58, -53 - PZ0), 0.0, m_plaza, g, "concrete")
	_floor("OfficeYard", Rect2(PX0, PZ0, -40 - PX0, -53 - PZ0), 0.0, m_asphalt, g, "asphalt")
	_floor("YardEdge", Rect2(-46, -53, 6, 3), 0.0, m_asphalt, g, "asphalt")
	_floor("ParkingLane", Rect2(-80, -53, 34, PZ1 + 53), 0.0, m_asphalt, g, "asphalt")
	_floor("PipeYard", Rect2(PX0, -53, -80 - PX0, 43), 0.0, m_deck, g, "concrete")
	_floor("SouthLawn", Rect2(BZX0, BZZ1, BZX1 - BZX0, PZ1 - BZZ1), 0.0, m_lawn, g, "grass")
	# Parking paint: bays along the lane's west side, arrows down the middle.
	for z0: float in [-34.0, -4.0, 11.0, 64.0]:
		for k in 5:
			_put("White", _bxf(Vector3(-77, 0.02, z0 + k * 3.4), Vector3(6.0, 0.02, 0.2)))
	var z := -46.0
	while z < 86.0:
		if z < 22.0 or z > 60.0:
			_put("Yellow", _bxf(Vector3(-63, 0.02, z), Vector3(0.3, 0.02, 3.0)))
		z += 7.0


# ================================================================ the bowls
func _sd_rrect(p: Vector2, c: Vector2, half: Vector2, r: float) -> float:
	var q := (p - c).abs() - (half - Vector2(r, r))
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - r


## (An ellipse's distance, approximately: fine near its edge.)
func _sd_ellipse(p: Vector2, c: Vector2, r: Vector2) -> float:
	var q := p - c
	var k0 := (q / r).length()
	var k1 := (q / (r * r)).length()
	if k1 < 0.00001:
		return -minf(r.x, r.y)
	return k0 * (k0 - 1.0) / k1


func _sd_bowl(i: int, p: Vector2) -> float:
	if i == 0:
		return _sd_rrect(p, S_C, S_H, 9.0)
	if i == 1:
		return maxf(_sd_rrect(p, M_C, M_H, 9.0), SPINE_Z - p.y)
	return maxf(maxf(_sd_ellipse(p, L_C, L_R), L_BITE_R - p.distance_to(L_BITE)), p.y - SPINE_Z)


func _sd_grad(i: int, p: Vector2) -> Vector2:
	var e := 0.04
	var gx := _sd_bowl(i, p + Vector2(e, 0)) - _sd_bowl(i, p - Vector2(e, 0))
	var gz := _sd_bowl(i, p + Vector2(0, e)) - _sd_bowl(i, p - Vector2(0, e))
	var gv := Vector2(gx, gz)
	return gv.normalized() if gv.length() > 0.000001 else Vector2(0, 1)


## A bowl's depth at p (the kidney gets deeper toward its north end).
func _bowl_depth(i: int, p: Vector2) -> float:
	if i == 0:
		return 2.4
	if i == 1:
		return 4.5
	return lerpf(4.5, 7.4, smoothstep(2.0, 22.0, SPINE_Z - p.y))


## The angle (degrees) its wall reaches at the top, at rim point b: the
## small bowl 40 with its 30 degree notch in the south wall; the medium
## bowl 54 (you fly out of it); the kidney 67 (a 12 m transition you can
## ride at full speed: steeper than about 57 and the rig sends you
## straight up out of it, vert air), 54 at the spine.
func _bowl_alpha(i: int, b: Vector2) -> float:
	if i == 0:
		var dn := absf(angle_difference((b - S_C).angle(), PI * 0.5))
		return lerpf(30.0, 40.0, smoothstep(0.22, 0.5, dn))
	if i == 1:
		return 54.0
	return lerpf(67.0, 54.0, smoothstep(-8.0, 0.0, b.y))


func _bowl_h(i: int, p: Vector2) -> float:
	var sd := _sd_bowl(i, p)
	if sd >= 0.0:
		return 0.0
	var s := -sd
	var dep := _bowl_depth(i, p)
	if s > 11.8:
		return -dep
	var b := p + _sd_grad(i, p) * s
	var a := deg_to_rad(_bowl_alpha(i, b))
	var rt := dep / (1.0 - cos(a))
	var w := rt * sin(a)
	if s >= w:
		return -dep
	var r := (w - s) / rt
	return -dep + rt * (1.0 - sqrt(maxf(1.0 - r * r, 0.0)))


## The raised channel from the medium bowl's south wall over the deck into
## the small bowl: a groove whose floor humps up to 0.9 below the deck.
func _channel_h(p: Vector2) -> float:
	var dz := p.y - CH_ZM
	var cb := -0.9 - 0.45 * maxf(absf(dz) - 1.5, 0.0)
	cb = maxf(cb, -2.38 if dz > 0.0 else -4.48)
	var r := absf(p.x - CH_X) - 2.5
	if r <= 0.0:
		return cb
	var dd := -cb
	var rt := maxf(3.0, dd * 1.02)
	var a := acos(clampf(1.0 - dd / rt, -1.0, 1.0))
	var w := rt * sin(a)
	if r >= w:
		return 0.0
	var q := r / rt
	return cb + rt * (1.0 - sqrt(maxf(1.0 - q * q, 0.0)))


func _h_bowls(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var h := 0.0
	for i in 3:
		if (BOWL_BOX[i] as Rect2).has_point(p):
			h = minf(h, _bowl_h(i, p))
	if z > CH_ZM - 12.5 and z < CH_ZM + 11.5 and absf(x - CH_X) < 9.0:
		h = minf(h, _channel_h(p))
	for isl: Array in ISLANDS:
		var c: Vector2 = isl[0]
		var rb: float = isl[2]
		var r := p.distance_to(c)
		if r < rb:
			var rtop: float = isl[1]
			var t := clampf((r - rtop) / (rb - rtop), 0.0, 1.0)
			h = maxf(h, -_bowl_depth(int(isl[4]), p) + float(isl[3]) * (1.0 - t * t * (3.0 - 2.0 * t)))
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
	if absf(c.x - CH_X) < 7.0 and c.z > CH_ZM - 5.5 and c.z < CH_ZM + 5.5:
		return 1
	for isl: Array in ISLANDS:
		if p.distance_to(isl[0]) < float(isl[2]) - 0.3:
			return 1
	var best := 0
	var bd := INF
	for i in 3:
		var d := _sd_bowl(i, p)
		if d < bd:
			bd = d
			best = i
	if best >= 1 and c.y > -0.85 and bd > -2.0:
		return 2
	return 3 + best


func _bowls(g0: Node) -> void:
	var g := _group("Bowls", g0)
	var hfn := Callable(self, "_h_bowls")
	var centers := [S_C, M_C, Vector2(-9, -16)]
	_rims.clear()
	for i in 3:
		_rims.append(_rim(i, centers[i]))
	var pts := PackedVector2Array()
	# The walls: rings down from each rim point, dense near the top.
	for i in 3:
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
	# The channel's groove.
	var z := CH_ZM - 12.5
	while z <= CH_ZM + 11.5:
		var dz := z - CH_ZM
		var cb := maxf(-0.9 - 0.45 * maxf(absf(dz) - 1.5, 0.0), -2.38 if dz > 0.0 else -4.48)
		var dd := -cb
		var rt := maxf(3.0, dd * 1.02)
		var a := acos(clampf(1.0 - dd / rt, -1.0, 1.0))
		for s: float in [-1.0, 1.0]:
			for u: float in [0.0, 1.25, 2.5]:
				pts.append(Vector2(CH_X + s * u, z))
			for k in range(1, 11):
				pts.append(Vector2(CH_X + s * (2.5 + rt * sin(a * float(k) / 10.0)), z))
			pts.append(Vector2(CH_X + s * (2.5 + rt * sin(a) + 0.4), z))
		z += 0.5
	# The islands.
	for isl: Array in ISLANDS:
		var c: Vector2 = isl[0]
		var rtop: float = isl[1]
		var rb: float = isl[2]
		for k in 56:
			var d := Vector2(cos(TAU * k / 56.0), sin(TAU * k / 56.0))
			pts.append(c + d * (rtop - 0.5))
			for j in 11:
				pts.append(c + d * lerpf(rtop, rb, float(j) / 10.0))
			pts.append(c + d * (rb + 0.5))
		pts.append(c)
	# Dense points where the spine meets the deck (the shapes' corners).
	for cx: float in [-17.0, -1.0]:
		for i in 25:
			for j in 25:
				pts.append(Vector2(cx - 6.0 + i * 0.5, SPINE_Z - 6.0 + j * 0.5))
	# The spine's crest.
	var x := -18.0
	while x <= 0.0:
		pts.append(Vector2(x, SPINE_Z))
		x += 0.3
	# The decks and the bowls' bottoms.
	_flat_grid(pts, Rect2(BZX0, BZZ0, BZX1 - BZX0, BZZ1 - BZZ0), 1.6, hfn)
	var cls := Callable(self, "_bowl_cls")
	_sculpt("BowlComplex", Rect2(BZX0, BZZ0, BZX1 - BZX0, BZZ1 - BZZ0), pts, hfn, cls, [m_deck, m_conc, m_tile, m_blue_s, m_blue_m, m_blue_l], g)
	_bowl_coping(g)
	_bowl_extras(g)


## Coping round every rim that has deck behind it; the coping lips (Y);
## the vert lips (straight up out of the steep walls, back into the bowl).
func _bowl_coping(g: Node) -> void:
	for i in 3:
		var rim: Array = _rims[i]
		var n := rim.size()
		var ok: Array[bool] = []
		for e: Array in rim:
			var b: Vector2 = e[0]
			var nn: Vector2 = e[1]
			ok.append(_h_bowls(b.x, b.y) > -0.05 and _h_bowls(b.x + nn.x * 0.6, b.y + nn.y * 0.6) > -0.05)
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
			_lock_path("Coping%s%d" % [BOWL_IDS[i], ri], BOWL_IDS[i] + "_coping", BOWL_NAMES[i] + " COPING", "lip", lp, g)
			# (No "outward" on these lips: the stunt rig's lip launch has no
			# end to its reach along a lip, so short lips round a curved rim
			# would throw cars straight up all over the park. Vert air out
			# of the steep walls comes from the rig's own steep-ramp check.)
	# The kidney's deep walls, west and north: vert air (their strips run
	# down x -38..-34.5 and across z -44.5..-41, clear of the other bowls,
	# the half pipe and the snake run; an east one would cross the half pipe).
	var west := INF
	var north := INF
	for e: Array in _rims[2]:
		var b: Vector2 = e[0]
		var nn: Vector2 = e[1]
		if nn.dot(Vector2(-1, 0)) > 0.95 and b.y < -12.0:
			west = minf(west, b.x)
		if nn.dot(Vector2(0, -1)) > 0.9:
			north = minf(north, b.y)
	if west < INF:
		_vert_point("KidneyVertW", "kidney_vert", "KIDNEY BOWL LIP", Vector3(west + 0.3, -4.5, -20.4), Vector3(-1, 0, 0), g)
	if north < INF:
		# (Three bands, so the lobes' north walls further south are covered too.)
		for dz: float in [0.8, 4.0, 7.2]:
			_vert_point("KidneyVertN", "kidney_vert", "KIDNEY BOWL LIP", Vector3(-9, -4.5, north + dz), Vector3(0, 0, -1), g)
	# The spine's coping (shared by both bowls) and its lock.
	var sp: Array = []
	var x := -16.0
	while x <= -1.6:
		if _h_bowls(x, SPINE_Z) > -0.08:
			sp.append(Vector3(x, 0.06, SPINE_Z))
		x += 0.5
	if sp.size() > 2:
		_coping(sp, 0.22)
		var lp: Array = []
		for p: Vector3 in sp:
			lp.append(p + Vector3(0, 0.08, 0))
		_lock_path("SpineCoping", "spine", "SPINE", "lip", lp, g)
	# The islands' coping rings.
	var ii := 0
	for isl: Array in ISLANDS:
		ii += 1
		var c: Vector2 = isl[0]
		var rtop: float = isl[1]
		var top := _h_bowls(c.x, c.y)
		var ring: Array = []
		for k in 33:
			var a := TAU * float(k) / 32.0
			ring.append(Vector3(c.x + cos(a) * (rtop - 0.05), top + 0.06, c.y + sin(a) * (rtop - 0.05)))
		_coping(ring, 0.16)
		_lock_path("IslandCoping%d" % ii, "island%d" % ii, "ISLAND COPING", "lip", ring, g)
	# The channel's lips (the love-seat channel: narrow locks).
	for s: float in [-1.0, 1.0]:
		var lp: Array = []
		var z := CH_ZM - 3.9
		while z <= CH_ZM + 3.9:
			var u := 2.5
			while u < 9.0 and _channel_h(Vector2(CH_X + s * (u + 0.05), z)) < -0.01:
				u += 0.05
			lp.append(Vector3(CH_X + s * (u + 0.1), 0.08, z))
			z += 0.4
		_coping(lp, 0.16)
		_lock_path("ChannelLip%d" % int(s + 1.0), "channel", "LOVE-SEAT CHANNEL", "lip", lp, g)


## Round the bowls: benches, planters with trees, drains, the pool-tile
## band's trim, a recovery pad at the small bowl's notch.
func _bowl_extras(g: Node) -> void:
	# Drains in the bowls' bottoms.
	for c: Vector2 in [S_C + Vector2(4, 0), M_C + Vector2(6, 0), Vector2(6, -22)]:
		var y := _h_bowls(c.x, c.y)
		_put("Grate", _bxf(Vector3(c.x, y + 0.02, c.y), Vector3(1.2, 0.03, 1.2)))
	# Planter islands with trees on the deck (west of the kidney, south-east).
	for p: Vector3 in [Vector3(-42, 0, -18), Vector3(-42, 0, 30), Vector3(26, 0, -8), Vector3(26, 0, 46), Vector3(22, 0, 66)]:
		_bx("Planter", p.x - 2.0, p.x + 2.0, 0.0, 0.7, p.z - 2.0, p.z + 2.0, m_conc_dark, g)
		_put("Hedge", _bxf(p + Vector3(0, 0.72, 0), Vector3(3.6, 0.1, 3.6)))
		_tree(p + Vector3(0, 0.7, 0), rng.randf_range(9.0, 12.0), g)
	# Benches along the deck's edges (their seats grind).
	for b: Array in [[Vector3(-42, 0, 6), PI * 0.5], [Vector3(-42, 0, 36), PI * 0.5], [Vector3(28, 0, 20), PI * 0.5], [Vector3(10, 0, -48), 0.0], [Vector3(-30, 0, -48), 0.0]]:
		_bench(b[0], float(b[1]), g)
	_recovery("RecoverNotch", Vector3(S_C.x, 0, S_C.y + S_H.y + 4.0), 0.0, g)
	# A concrete island on the deck east of the medium bowl: a low launch
	# mound, its top edge coped (a narrow lock).
	var ic := Vector3(22, 0, 40)
	var ipts := PackedVector3Array()
	var ring: Array = []
	for k in 8:
		var a := TAU * (float(k) + 0.5) / 8.0
		ipts.append(ic + Vector3(cos(a) * 5.4, 0, sin(a) * 5.4))
		ipts.append(ic + Vector3(cos(a) * 2.4, 1.6, sin(a) * 2.4))
		ring.append(ic + Vector3(cos(a) * 2.35, 1.66, sin(a) * 2.35))
	ring.append(ring[0])
	_hull_body("DeckIsland", ipts, Transform3D.IDENTITY, m_conc, g)
	_coping(ring, 0.15)
	_lock_path("DeckIslandCoping", "deck_island", "ISLAND COPING", "lip", ring, g)


## A park bench: concrete feet, a wooden seat (its front edge grinds).
func _bench(p: Vector3, yaw: float, g: Node) -> void:
	var b := Basis(Vector3.UP, yaw)
	_solid_box("Bench", Vector3(6.0, 0.9, 1.6), Transform3D(b, p + Vector3(0, 0.45, 0)), m_wood, g, "wood")
	for s: float in [-1.0, 1.0]:
		_put("Concrete", _bxf(p + b * Vector3(s * 2.4, 0.3, 0), Vector3(0.6, 0.62, 1.7), b))
	_edge(Vector3(-3.0, 0.9, 0.8), Vector3(3.0, 0.9, 0.8), Transform3D(b, p), "BENCH", g)
	_edge(Vector3(-3.0, 0.9, -0.8), Vector3(3.0, 0.9, -0.8), Transform3D(b, p), "BENCH", g)


# ================================================================ the half pipe
func _hp_bottom(x: float) -> float:
	if x < -36.0 or x > 56.0:
		return 0.0
	if x < -10.0:
		return HBOT * smoothstep(-36.0, -10.0, x)
	if x > 32.0:
		return HBOT * (1.0 - smoothstep(32.0, 56.0, x))
	return HBOT


func _hp_deck(x: float) -> float:
	if x < -40.0 or x > 58.0:
		return 0.0
	if x < -34.0:
		return HDECK * (x + 40.0) / 6.0
	if x > 54.0:
		return HDECK * (58.0 - x) / 4.0
	return HDECK


func _hp_alpha(x: float) -> float:
	var hh := _hp_deck(x) - _hp_bottom(x)
	return acos(clampf(1.0 - hh / HRT, -1.0, 1.0)) if hh > 0.001 else 0.0


func _h_halfpipe(x: float, z: float) -> float:
	var dk := _hp_deck(x)
	var bt := _hp_bottom(x)
	var h := dk
	var hh := dk - bt
	var r := absf(z - HZC) - HF
	if hh > 0.001:
		if r <= 0.0:
			h = bt
		else:
			var a := acos(clampf(1.0 - hh / HRT, -1.0, 1.0))
			if r < HRT * sin(a):
				var q := r / HRT
				h = bt + HRT * (1.0 - sqrt(maxf(1.0 - q * q, 0.0)))
	if z > -53.0:
		h = minf(h, dk * clampf(1.0 - (z + 53.0) / 3.0, 0.0, 1.0))
	return h


func _hp_cls(c: Vector3) -> int:
	var u := absf(c.z - HZC)
	if u < HF + HRT * sin(_hp_alpha(c.x)) + 0.03 and _hp_deck(c.x) - _hp_bottom(c.x) > 0.02:
		return 1
	return 0


func _half_pipe(g0: Node) -> void:
	var g := _group("HalfPipe", g0)
	var hfn := Callable(self, "_h_halfpipe")
	var pts := PackedVector2Array()
	var x := -40.0
	while x <= 58.001:
		var a := _hp_alpha(x)
		for s: float in [-1.0, 1.0]:
			for u: float in [0.0, 1.7, 3.4, HF]:
				pts.append(Vector2(x, HZC + s * u))
			for k in range(1, 17):
				pts.append(Vector2(x, HZC + s * (HF + HRT * sin(a * float(k) / 16.0))))
			var u := HF + HRT * sin(a) + 0.45
			var umax := 19.0 if s < 0.0 else 22.0
			while u < umax:
				pts.append(Vector2(x, HZC + s * u))
				u += 2.0
			pts.append(Vector2(x, HZC + s * umax))
		for zz: float in [-52.0, -51.0, -50.0]:
			pts.append(Vector2(x, zz))
		x += 0.7
	# (Exactly on the deck's ends and the bottom's kinks.)
	for xx: float in [-40.0, -36.0, -34.0, -10.0, 32.0, 54.0, 56.0, 58.0]:
		var a := _hp_alpha(xx)
		for s: float in [-1.0, 1.0]:
			pts.append(Vector2(xx, HZC + s * (HF + HRT * sin(a))))
	_sculpt("HalfPipeBody", Rect2(-40, PZ0, 98, -50 - PZ0), pts, hfn, Callable(self, "_hp_cls"), [m_hp_deck, m_hp_wall, m_deck], g)
	# Steel coping all along both edges, and the lips (vert air, Y grinds).
	var full := HF + HRT * sin(_hp_alpha(10.0))
	for s: float in [-1.0, 1.0]:
		var cp: Array = []
		x = -35.0
		while x <= 55.0:
			var u := HF + HRT * sin(_hp_alpha(x))
			cp.append(Vector3(x, _hp_deck(x) + 0.06, HZC + s * (u - 0.08)))
			x += 1.0
		for i in cp.size() - 1:
			_rod("SteelRod", cp[i], cp[i + 1], 0.2)
		# (A lip with no "outward": vert air comes from the steep wall itself;
		# an outward lip's launch reaches along its whole line, park-wide.)
		var lp: Array = []
		for c: Vector3 in cp:
			if _hp_deck(c.x) - _hp_bottom(c.x) > 2.0:
				lp.append(Vector3(c.x, HDECK + 0.12, HZC + s * (HF + HRT * sin(_hp_alpha(c.x)))))
		_lock_path("HalfPipeLip%s" % ("N" if s < 0.0 else "S"), "halfpipe_" + ("n" if s < 0.0 else "s"), "HALF-PIPE COPING", "lip", lp, g)
	# Vert air both sides (strips along x at the copings: z -62..-58 and
	# -92..-88, nothing else sunken there).
	for s: float in [-1.0, 1.0]:
		_vert_point("HalfPipeVert%s" % ("N" if s < 0.0 else "S"), "halfpipe_vert", "HALF-PIPE LIP", Vector3(11, HDECK - 5.0, HZC + s * full), Vector3(0, 0, s), g)
	# The back wall under the fence, north (the deck's edge).
	_bx("HalfPipeBackWall", -40, 58, -1.0, HDECK, PZ0 - 0.6, PZ0, m_conc_dark, g)
	# Deck dressing: the K deck's paint stripe, the flat's markings.
	for s: float in [-1.0, 1.0]:
		_put("Yellow", _bxf(Vector3(9, HDECK + 0.02, HZC + s * (full + 0.7)), Vector3(90, 0.02, 0.25)))
	_put("White", _bxf(Vector3(13, HBOT + 0.02, HZC), Vector3(46, 0.02, 0.3)))
	# The launch on the south deck's west end, toward the office roof.
	_kicker("RoofKicker", Vector3(-22, HDECK, -56.5), PI * 0.5, 8.0, 5.0, 2.2, m_conc_warm, g)
	_chevrons(Vector3(-14, HDECK, -56.5), Vector3(-1, 0, 0), 3)
	# The roll-in: a platform at the east end, a steep ramp down into the
	# flat (with the end ramp, 9.4 m down), a bank up to it from the plaza.
	_bx("RollInDeck", 66, 80, 0.0, 4.5, -84, -64, m_conc, g)
	_kicker("RollIn", Vector3(56, 0, HZC), -PI * 0.5, 10.0, 12.0, 4.5, m_hp_deck, g)
	_kicker("RollInBank", Vector3(98, 0, HZC), PI * 0.5, 18.0, 14.0, 4.5, m_conc_warm, g)
	for e: Array in [[Vector3(66, 4.5, -64), Vector3(80, 4.5, -64)], [Vector3(66, 4.5, -84), Vector3(80, 4.5, -84)]]:
		_edge(e[0], e[1], Transform3D.IDENTITY, "DECK EDGE", g)
	_rod("SteelRod", Vector3(66, 4.56, -82), Vector3(66, 4.56, -70), 0.2)
	_graffiti_wall(Vector3(67, 2.2, -63.95), Vector3(79, 2.2, -63.95), Vector3(0, 0, 1), 2.2)
	_graffiti_wall(Vector3(79, 2.2, -84.05), Vector3(67, 2.2, -84.05), Vector3(0, 0, -1), 2.2)
	_recovery("RecoverHalfPipe", Vector3(14, HBOT, HZC), PI * 0.5, g)


## Chevrons on the floor before a launch (pointing along d).
func _chevrons(at: Vector3, d: Vector3, n: int) -> void:
	var f := Vector3(d.x, 0, d.z).normalized()
	var side := Vector3.UP.cross(f)
	for i in n:
		var p := at - f * (float(i) * 2.6)
		for s: float in [-1.0, 1.0]:
			var dir := (f + side * s * 0.9).normalized()
			_put("Yellow", _bxf(p + side * s * 0.9 + Vector3.UP * 0.03, Vector3(0.45, 0.02, 2.2), Basis.looking_at(dir, Vector3.UP)))


# ================================================================ the snake run
func _sn_x(t: float) -> float:
	var amp := 3.2 * smoothstep(-6.0, 8.0, t) * (1.0 - smoothstep(66.0, 80.0, t))
	return SX0 + amp * sin(TAU * (78.0 - t) / 43.0)


## The snake's centre line nearest (x, z): [t (its z), d (across, + east),
## x'(t), x''(t)].
func _sn_proj(x: float, z: float) -> Array:
	var t := clampf(z, SZ_N, SZ_S)
	var e := 0.25
	for it in 4:
		var f0 := _sn_x(t)
		var fp := _sn_x(t + e)
		var fm := _sn_x(t - e)
		var f1 := (fp - fm) / (2.0 * e)
		var f2 := (fp - 2.0 * f0 + fm) / (e * e)
		var gr := -(x - f0) * f1 - (z - t)
		var gg := f1 * f1 - (x - f0) * f2 + 1.0
		t = clampf(t - gr / maxf(gg, 0.2), SZ_N, SZ_S)
	var fx := _sn_x(t)
	var p1 := _sn_x(t + e)
	var m1 := _sn_x(t - e)
	var d1 := (p1 - m1) / (2.0 * e)
	var d2 := (p1 - 2.0 * fx + m1) / (e * e)
	var nl := sqrt(1.0 + d1 * d1)
	return [t, ((x - fx) - (z - t) * d1) / nl, d1, d2]


func _sn_bottom(t: float) -> float:
	var b := lerpf(-1.8, -3.4, smoothstep(76.0, 28.0, t)) * smoothstep(-8.0, 10.0, t)
	for zr: float in [60.0, 46.0, 32.0]:
		if absf(t - zr) < 4.0:
			b += 0.9 * 0.5 * (1.0 + cos(TAU * (t - zr) / 8.0))
	return b


## The wall's angle at the top: steeper round the outside of a bend (the
## banked turns), gentler inside (you can roll out there), 42 at the
## rounded south end.
func _sn_alpha(d: float, f2: float, cap: bool) -> float:
	if cap:
		return 42.0
	var w := clampf(absf(f2) / 0.06, 0.0, 1.0)
	return 52.0 + 3.0 * w if d * f2 < 0.0 else 52.0 - 10.0 * w


func _h_snake(x: float, z: float) -> float:
	var pr := _sn_proj(x, z)
	var t: float = pr[0]
	var d: float = pr[1]
	var cap := false
	if t >= SZ_S - 0.001 and z > SZ_S:
		cap = true
		d = Vector2(x - _sn_x(SZ_S), z - SZ_S).length()
	var b := _sn_bottom(t)
	var dep := -b
	if dep < 0.02:
		return 0.0
	var r := absf(d) - SF
	if r <= 0.0:
		return b
	var a := deg_to_rad(_sn_alpha(d, float(pr[3]), cap))
	var rt := dep / (1.0 - cos(a))
	if r >= rt * sin(a):
		return 0.0
	var q := r / rt
	return b + rt * (1.0 - sqrt(maxf(1.0 - q * q, 0.0)))


func _sn_cls(c: Vector3) -> int:
	if c.y > -0.04:
		return 0
	var pr := _sn_proj(c.x, c.z)
	var d := absf(float(pr[1]))
	if float(pr[0]) >= SZ_S - 0.001 and c.z > SZ_S:
		d = Vector2(c.x - _sn_x(SZ_S), c.z - SZ_S).length()
	return 1 if d < SF + 0.05 else 2


## The half-width to the rim at t on side s (+1 east).
func _sn_rim(t: float, s: float, cap := false) -> float:
	var pr := _sn_proj(_sn_x(t), t)
	var dep := -_sn_bottom(t)
	var a := deg_to_rad(_sn_alpha(s, float(pr[3]), cap))
	var rt := dep / (1.0 - cos(a))
	return SF + rt * sin(a)


func _snake(g0: Node) -> void:
	var g := _group("SnakeRun", g0)
	var hfn := Callable(self, "_h_snake")
	var pts := PackedVector2Array()
	var t := SZ_S
	while t >= SZ_N - 0.001:
		var pr := _sn_proj(_sn_x(t), t)
		var c := Vector2(_sn_x(t), t)
		var d1: float = pr[2]
		var nl := sqrt(1.0 + d1 * d1)
		var nrm := Vector2(1.0, -d1) / nl
		var dep := -_sn_bottom(t)
		for s: float in [-1.0, 1.0]:
			for u: float in [0.0, SF * 0.5, SF]:
				pts.append(c + nrm * s * u)
			if dep > 0.02:
				var a := deg_to_rad(_sn_alpha(s, float(pr[3]), false))
				var rt := dep / (1.0 - cos(a))
				for k in range(1, 15):
					pts.append(c + nrm * s * (SF + rt * sin(a * float(k) / 14.0)))
				pts.append(c + nrm * s * (SF + rt * sin(a) + 0.5))
				pts.append(c + nrm * s * (SF + rt * sin(a) + 2.2))
		t -= 0.7
	# The rounded south end.
	var c0 := Vector2(_sn_x(SZ_S), SZ_S)
	var dep0 := -_sn_bottom(SZ_S)
	var a0 := deg_to_rad(42.0)
	var rt0 := dep0 / (1.0 - cos(a0))
	for k in 37:
		var th := PI * float(k) / 36.0
		var d := Vector2(cos(th), sin(th))
		for u: float in [SF * 0.5, SF]:
			pts.append(c0 + d * u)
		for j in range(1, 15):
			pts.append(c0 + d * (SF + rt0 * sin(a0 * float(j) / 14.0)))
		pts.append(c0 + d * (SF + rt0 * sin(a0) + 0.5))
	_flat_grid(pts, Rect2(PX0, SZ_N, -80.0 - PX0, PZ1 - SZ_N), 2.0, hfn)
	_sculpt("SnakeRunBody", Rect2(PX0, SZ_N, -80.0 - PX0, PZ1 - SZ_N), pts, hfn, Callable(self, "_sn_cls"), [m_deck, m_conc_dark, m_conc], g)
	# Coping round the rims (one lip all round, U-shaped) where it's deep enough.
	var t_end := SZ_N
	while -_sn_bottom(t_end) < 0.8:
		t_end += 0.5
	var lp: Array = []
	t = t_end
	while t <= SZ_S:
		lp.append(_sn_rim_pt(t, 1.0))
		t += 1.0
	for k in range(1, 24):
		var th := PI * float(k) / 24.0
		var r := SF + rt0 * sin(a0)
		lp.append(Vector3(c0.x + cos(th) * r, 0.1, c0.y + sin(th) * r))
	t = SZ_S
	while t >= t_end:
		lp.append(_sn_rim_pt(t, -1.0))
		t -= 1.0
	var cp: Array = []
	for p: Vector3 in lp:
		cp.append(p + Vector3(0, -0.04, 0))
	_coping(cp, 0.2)
	_lock_path("SnakeCoping", "snake_coping", "SNAKE RUN COPING", "lip", lp, g)
	# Marked drainage edges along the bottom (Y grinds them).
	_drain("DrainA", "drain_a", 1.0, 66.0, 36.0, g)
	_drain("DrainB", "drain_b", -1.0, 26.0, 4.0, g)
	_recovery("RecoverSnake", Vector3(SX0, _sn_bottom(74.0), 74.0), 0.0, g)


func _sn_rim_pt(t: float, s: float) -> Vector3:
	var pr := _sn_proj(_sn_x(t), t)
	var d1: float = pr[2]
	var nl := sqrt(1.0 + d1 * d1)
	var nrm := Vector2(1.0, -d1) / nl
	var c := Vector2(_sn_x(t), t) + nrm * s * (_sn_rim(t, s) - 0.08)
	return Vector3(c.x, 0.1, c.y)


func _drain(nm: String, id: String, s: float, t0: float, t1: float, g: Node) -> void:
	var pts: Array = []
	var t := t0
	while t >= t1:
		var pr := _sn_proj(_sn_x(t), t)
		var d1: float = pr[2]
		var nl := sqrt(1.0 + d1 * d1)
		var nrm := Vector2(1.0, -d1) / nl
		var c := Vector2(_sn_x(t), t) + nrm * s * (SF - 0.55)
		pts.append(Vector3(c.x, _h_snake(c.x, c.y) + 0.08, c.y))
		t -= 1.0
	_lock_path(nm, id, "DRAINAGE EDGE", "edge", pts, g)
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var mid := (a + b) * 0.5 + Vector3(0, -0.06, 0)
		var bs := Basis.looking_at((b - a).normalized(), Vector3.UP)
		_put("Grate", _bxf(mid, Vector3(0.7, 0.03, a.distance_to(b) + 0.02), bs))
		if i % 2 == 0:
			_put("Yellow", _bxf(mid + bs.x * (-s) * 0.6, Vector3(0.22, 0.03, a.distance_to(b) * 0.8), bs))


# ================================================================ the full pipe
func _full_pipe(g0: Node) -> void:
	var g := _group("FullPipe", g0)
	var cy := FP_R
	var n := 48
	var o := Vector3(FP_X, cy, 0)
	# [name, inside z0..z1, outside z0..z1, mouth z, mouth normal]
	var secs := [["FullPipeS", SZ_N, CH_Z0, SZ_N, CH_Z0 + 0.8, SZ_N, Vector3(0, 0, 1)],
		["FullPipeN", CH_Z1, FP_END, CH_Z1 - 0.8, FP_END, FP_END, Vector3(0, 0, -1)]]
	for sec: Array in secs:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var faces_in := PackedVector3Array()
		var faces_out := PackedVector3Array()
		var zi0: float = sec[1]
		var zi1: float = sec[2]
		var zo0: float = sec[3]
		var zo1: float = sec[4]
		var zm: float = sec[5]
		var nz: Vector3 = sec[6]
		for i in n:
			var a0 := TAU * float(i) / n
			var a1 := TAU * float(i + 1) / n
			var r0 := Vector3(sin(a0), -cos(a0), 0)
			var r1 := Vector3(sin(a1), -cos(a1), 0)
			_quad_n(st, faces_in, o + r0 * FP_R + Vector3(0, 0, zi0), o + r1 * FP_R + Vector3(0, 0, zi0), o + r1 * FP_R + Vector3(0, 0, zi1), o + r0 * FP_R + Vector3(0, 0, zi1), -r0, -r1, -r1, -r0)
			var ro := FP_R + FP_W
			_quad_n(st, faces_out, o + r0 * ro + Vector3(0, 0, zo0), o + r1 * ro + Vector3(0, 0, zo0), o + r1 * ro + Vector3(0, 0, zo1), o + r0 * ro + Vector3(0, 0, zo1), r0, r1, r1, r0)
			var m0 := o + r0 * FP_R + Vector3(0, 0, zm)
			var m1 := o + r1 * FP_R + Vector3(0, 0, zm)
			_quad_n(st, faces_out, m0, m1, m1 + r1 * FP_W, m0 + r0 * FP_W, nz, nz, nz, nz)
		# Inside it's magnetic: drive round the wall and loop it.
		var body := StaticBody3D.new()
		body.name = str(sec[0])
		body.set_meta("surface", "concrete")
		var cs := CollisionShape3D.new()
		var sh := ConcavePolygonShape3D.new()
		sh.backface_collision = true
		sh.set_faces(faces_in)
		cs.shape = sh
		body.add_child(cs)
		body.add_child(_mi("Mesh", st.commit(), m_pipe))
		_own(body, g)
		body.add_to_group("magnetic", true)
		var outer := StaticBody3D.new()
		outer.name = str(sec[0]) + "Shell"
		outer.set_meta("surface", "concrete")
		var cs2 := CollisionShape3D.new()
		var sh2 := ConcavePolygonShape3D.new()
		sh2.backface_collision = true
		sh2.set_faces(faces_out)
		cs2.shape = sh2
		outer.add_child(cs2)
		_own(outer, g)
		# The cradle it sits in (graffiti on it), lamps along its crown.
		var za := minf(zo0, zo1)
		var zb := maxf(zo0, zo1)
		_bx("PipeCradleW", FP_X - 6.6, FP_X - 5.4, 0.0, 3.0, za, zb, m_conc_dark, g)
		_bx("PipeCradleE", FP_X + 5.4, FP_X + 6.6, 0.0, 3.0, za, zb, m_conc_dark, g)
		for s: float in [-1.0, 1.0]:
			_graffiti_wall(Vector3(FP_X + s * 6.65, 1.5, za + 0.5), Vector3(FP_X + s * 6.65, 1.5, zb - 0.5), Vector3(s, 0, 0), 1.6, 3.0)
		var zz := minf(zi0, zi1) + 2.0
		while zz < maxf(zi0, zi1) - 1.0:
			_put("Lamp", _bxf(Vector3(FP_X, cy + FP_R - 0.06, zz), Vector3(0.6, 0.08, 1.4)))
			zz += 3.0
		_light("PipeLight", Vector3(FP_X, cy + 2.5, (zi0 + zi1) * 0.5), Color(1.0, 0.92, 0.78), 1.2, 16.0, g)
	_chamber(g)
	# The low-speed bypass beside it (east): a lane with SLOW paint.
	for z: float in [-14.0, CH_M, -55.0]:
		_chevrons(Vector3(-84, 0, z), Vector3(0, 0, -1), 2)
	var slow := _label("SLOW", Vector3(-84, 0.05, -22), Vector3(0, 0, 1), 300, Color(1, 0.85, 0.2), g)
	slow.transform = Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3(-84, 0.05, -22))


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


## The chamber in the middle of the full pipe: wider than the pipe, two
## columns standing in it (O behind one), a drainage groove (laptop 1),
## a door out to the bypass lane, lamps.
func _chamber(g: Node) -> void:
	var x0 := FP_X - 10.0
	var x1 := FP_X + 10.0
	var top := 12.5
	var wall := m_panel
	_bx("ChamberW", x0 - 0.8, x0, 0, top, CH_Z1 - 0.8, CH_Z0 + 0.8, wall, g)
	_bx("ChamberE1", x1, x1 + 0.8, 0, top, CH_Z1 - 0.8, CH_M - 4.0, wall, g)
	_bx("ChamberE2", x1, x1 + 0.8, 0, top, CH_M + 4.0, CH_Z0 + 0.8, wall, g)
	_bx("ChamberDoorTop", x1, x1 + 0.8, 5.0, top, CH_M - 4.0, CH_M + 4.0, wall, g)
	_bx("ChamberRoof", x0 - 0.8, x1 + 0.8, top, top + 0.8, CH_Z1 - 0.8, CH_Z0 + 0.8, wall, g)
	# The end walls, with the pipe's round hole.
	for zf: float in [CH_Z0, CH_Z1 - 0.8]:
		_holed_wall("ChamberEnd", x0, x1, 0.0, top, zf, zf + 0.8, Vector2(FP_X, FP_R), FP_R, wall, g)
	for z: float in [CH_M + 3.0, CH_M - 3.0]:
		_solid_cyl("ChamberColumn", 0.9, top, Vector3(FP_X - 5.0, top * 0.5, z), m_conc, g)
	# The drainage groove (between two low kerbs) on the east side.
	for xk: float in [x1 - 6.6, x1 - 2.4]:
		_curb("GrooveKerb", Vector3(xk, 0, (CH_Z0 + CH_Z1) * 0.5), 0.0, Vector3(1.2, 0.32, 10.0), m_conc_dark, g, 0.3)
	_put("Grate", _bxf(Vector3(x1 - 4.5, 0.02, (CH_Z0 + CH_Z1) * 0.5), Vector3(2.2, 0.03, 10.0)))
	for z: float in [CH_M + 3.0, CH_M, CH_M - 3.0]:
		_put("Lamp", _bxf(Vector3(FP_X, top - 0.06, z), Vector3(3.0, 0.1, 0.8)))
	_light("ChamberLight", Vector3(FP_X, top - 2.0, CH_M), Color(1.0, 0.9, 0.72), 1.6, 22.0, g)
	_graffiti_wall(Vector3(x0 + 0.05, 3.0, CH_Z0 - 1.0), Vector3(x0 + 0.05, 3.0, CH_Z1 + 1.0), Vector3(1, 0, 0), 2.4, 2.0)
	_graffiti_wall(Vector3(x1 + 0.85, 7.5, CH_Z0 + 0.5), Vector3(x1 + 0.85, 7.5, CH_Z1 - 0.5), Vector3(1, 0, 0), 2.4, 2.0)
	_graffiti_wall(Vector3(x0 - 0.85, 4.0, CH_Z1 - 0.5), Vector3(x0 - 0.85, 4.0, CH_Z0 + 0.5), Vector3(-1, 0, 0), 2.8, 3.0)


## A wall slab (x0..x1, y0..y1, z0..z1) with a round hole (centre c = x, y).
func _holed_wall(nm: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, c: Vector2, r: float, mat: Material, g: Node) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var angs: Array = []
	var n := 48
	for i in n:
		angs.append(TAU * float(i) / n)
	# (The rectangle's corners as directions from the centre, so the
	# outline goes through them.)
	for corner: Vector2 in [Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)]:
		var d := corner - c
		angs.append(fposmod(atan2(d.x, -d.y), TAU))
	angs.sort()
	var ring: Array = []
	var rect: Array = []
	for a: float in angs:
		var d := Vector2(sin(a), -cos(a))
		ring.append(c + d * r)
		var tx := ((x1 if d.x > 0.0 else x0) - c.x) / d.x if absf(d.x) > 0.00001 else INF
		var ty := ((y1 if d.y > 0.0 else y0) - c.y) / d.y if absf(d.y) > 0.00001 else INF
		rect.append(c + d * minf(tx, ty))
	for zf: float in [z0, z1]:
		var nz := Vector3(0, 0, -1) if zf == z0 else Vector3(0, 0, 1)
		for i in angs.size():
			var j := (i + 1) % angs.size()
			var a: Vector2 = ring[i]
			var b: Vector2 = ring[j]
			var cc: Vector2 = rect[j]
			var dd: Vector2 = rect[i]
			_quad_n(st, faces, Vector3(a.x, a.y, zf), Vector3(b.x, b.y, zf), Vector3(cc.x, cc.y, zf), Vector3(dd.x, dd.y, zf), nz, nz, nz, nz)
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
	_own(sb, g)


# ================================================================ the plaza
func _stair_y(p: Vector3) -> float:
	if p.z >= 66.0:
		return 2.4
	if p.z < 59.6:
		return 0.0
	return 0.48 * (floorf((p.z - 59.6) / 1.6) + 1.0)


func _zero_y(_p: Vector3) -> float:
	return 0.0


func _plaza(g0: Node) -> void:
	var g := _group("Plaza", g0)
	# The terrace (south-east) and its five-step set down to the plaza.
	_bx("Terrace", 50, PX1, 0, 2.4, 66, PZ1, m_plaza, g)
	for k in range(1, 5):
		var z1 := 66.0 - 1.6 * float(k - 1)
		_bx("Step%d" % k, 64, 84, 0, 2.4 - 0.48 * k, z1 - 1.6, z1, m_conc_dark, g)
		_put("Steel", _bxf(Vector3(74, 2.4 - 0.48 * k + 0.02, z1 - 1.55), Vector3(20, 0.05, 0.12)))
	_put("Steel", _bxf(Vector3(74, 2.42, 65.95), Vector3(20, 0.05, 0.12)))
	# The handrail down the middle (C sits on it).
	var hr := [Vector3(74, 3.4, 69.5), Vector3(74, 1.0, 59.6), Vector3(74, 1.0, 55.5)]
	_rail("StairRail", "stair_rail", "STAIR HANDRAIL", hr, g, Callable(self, "_stair_y"))
	# Hubba ledges down both sides of the stairs.
	for side: Array in [[62.6, 64.0, 64.0], [84.0, 85.4, 84.0]]:
		var xa: float = side[0]
		var xb: float = side[1]
		var xe: float = side[2]
		_hull_body("Hubba", PackedVector3Array([Vector3(xa, 0, 59.6), Vector3(xb, 0, 59.6), Vector3(xa, 0, 66), Vector3(xb, 0, 66),
			Vector3(xa, 0.5, 59.6), Vector3(xb, 0.5, 59.6), Vector3(xa, 2.9, 66), Vector3(xb, 2.9, 66)]), Transform3D.IDENTITY, m_conc, g)
		_lock_path("HubbaLedge", "hubba", "HUBBA LEDGE", "edge", [Vector3(xe, 0.55, 59.6), Vector3(xe, 2.95, 66)], g)
		_rod("SteelRod", Vector3(xe, 0.52, 59.6), Vector3(xe, 2.92, 66), 0.07)
	# Ramps up onto the terrace (west end and from the north).
	_kicker("TerraceRampW", Vector3(34, 0, 78), -PI * 0.5, 16.0, 20.0, 2.4, m_conc, g)
	_kicker("TerraceRampE", Vector3(102, 0, 50), PI, 16.0, 20.0, 2.4, m_conc, g)
	for seg: Array in [[50.0, 62.6], [85.4, 92.0], [112.0, PX1]]:
		var xa: float = seg[0]
		var xb: float = seg[1]
		_put("Brick", _bxf(Vector3((xa + xb) * 0.5, 1.2, 65.95), Vector3(xb - xa, 2.4, 0.08)))
	_put("Brick", _bxf(Vector3(49.95, 1.2, 67.0), Vector3(0.08, 2.4, 2.0)))
	_put("Trim", _bxf(Vector3(83, 2.45, 66.0), Vector3(PX1 - 50, 0.1, 0.3)))
	_graffiti_wall(Vector3(50.5, 1.2, 65.9), Vector3(62.3, 1.2, 65.9), Vector3(0, 0, -1), 1.6, 1.0)
	_graffiti_wall(Vector3(85.8, 1.2, 65.9), Vector3(91.5, 1.2, 65.9), Vector3(0, 0, -1), 1.6, 1.0)
	_graffiti_wall(Vector3(112.5, 1.2, 65.9), Vector3(115.5, 1.2, 65.9), Vector3(0, 0, -1), 1.6, 1.0)
	# The two-sided funbox: ramps north and south, a deck at 2.8 with room
	# under it (laptop 2), its kinked rail along the west side (the signature).
	var fy := 2.8
	_hull_body("FunboxRampS", PackedVector3Array([Vector3(76, 0, 41), Vector3(92, 0, 41), Vector3(76, 0, 30), Vector3(92, 0, 30), Vector3(76, fy, 30), Vector3(92, fy, 30)]), Transform3D.IDENTITY, m_funbox, g)
	_hull_body("FunboxRampN", PackedVector3Array([Vector3(76, 0, 3), Vector3(92, 0, 3), Vector3(76, 0, 14), Vector3(92, 0, 14), Vector3(76, fy, 14), Vector3(92, fy, 14)]), Transform3D.IDENTITY, m_funbox, g)
	_bx("FunboxDeck", 76, 92, fy - 0.5, fy, 14, 30, m_funbox, g)
	for xx: float in [76.6, 91.4]:
		_solid_cyl("FunboxLeg", 0.45, fy - 0.5, Vector3(xx, (fy - 0.5) * 0.5, 22), m_conc_dark, g)
	_put("Steel", _bxf(Vector3(84, fy + 0.02, 30), Vector3(16, 0.04, 0.25)))
	_put("Steel", _bxf(Vector3(84, fy + 0.02, 14), Vector3(16, 0.04, 0.25)))
	_lock_path("FunboxLedge", "funbox_ledge", "FUNBOX LEDGE", "edge", [Vector3(92, fy + 0.05, 29.5), Vector3(92, fy + 0.05, 14.5)], g)
	var fr := [Vector3(RX, 0.55, 42.0), Vector3(RX, fy + 0.45, 30.0), Vector3(RX, fy + 0.45, 14.0), Vector3(RX, 0.55, 2.0)]
	_rail("FunboxRail", "funbox_rail", "FUNBOX RAIL", fr, g, Callable(self, "_zero_y"), true)
	for f: Array in [[Vector3(76.0, 1.0, 33.5), Vector3(-1, 0, 0)], [Vector3(92.0, 1.0, 33.5), Vector3(1, 0, 0)], [Vector3(76.0, 1.0, 10.5), Vector3(-1, 0, 0)], [Vector3(92.0, 1.0, 10.5), Vector3(1, 0, 0)]]:
		var fp: Vector3 = f[0]
		_graffiti(fp + (f[1] as Vector3) * 0.02, f[1], 4.0, 1.2)
	_put("Lamp", _bxf(Vector3(84, fy - 0.53, 22), Vector3(4.0, 0.06, 0.5)))
	# The A-frame: two thin ramps meeting at a ridge, hollow under it (E).
	var ay := 3.4
	for s: float in [-1.0, 1.0]:
		var zf := -17.0 - s * 14.5
		var zb := -17.0 - s * (14.5 - 1.92)
		_hull_body("AFrame", PackedVector3Array([Vector3(76, 0, zf), Vector3(96, 0, zf), Vector3(76, ay, -17), Vector3(96, ay, -17),
			Vector3(76, 0, zb), Vector3(96, 0, zb), Vector3(76, ay - 0.45, -17), Vector3(96, ay - 0.45, -17)]), Transform3D.IDENTITY, m_aframe, g)
	_put("Steel", _bxf(Vector3(86, ay + 0.02, -17), Vector3(20, 0.06, 0.5)))
	_lock_path("AFrameRidge", "aframe_ridge", "A-FRAME RIDGE", "edge", [Vector3(76.5, ay + 0.05, -17), Vector3(95.5, ay + 0.05, -17)], g)
	var ar := [Vector3(RX, 0.55, -2.0), Vector3(RX, ay + 0.45, -17.0), Vector3(RX, 0.55, -32.0)]
	_rail("AFrameRail", "aframe_rail", "A-FRAME RAIL", ar, g, Callable(self, "_zero_y"))
	_put("Lamp", _bxf(Vector3(86, ay - 0.5, -17), Vector3(6.0, 0.06, 0.4)))
	# The raised (manual) pad: a landing after the A-frame.
	# (22 m long: at full speed you're on it long enough for the combo to bank.)
	_curb("RaisedPad", Vector3(77, 0, -45), 0.0, Vector3(26, 0.6, 22), m_conc, g, 0.8)
	_recovery("RecoverPad", Vector3(77, 0.6, -40), 0.0, g)
	# The pyramid with hubbas (its four hips are ledges).
	var pc := Vector3(48, 0, 30)
	var pyr := PackedVector3Array()
	for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var sv: Vector2 = s
		pyr.append(pc + Vector3(sv.x * 10.0, 0, sv.y * 10.0))
		pyr.append(pc + Vector3(sv.x * 3.0, 2.0, sv.y * 3.0))
	_hull_body("Pyramid", pyr, Transform3D.IDENTITY, m_pyramid, g)
	for s in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var sv: Vector2 = s
		var a := pc + Vector3(sv.x * 9.8, 0.08, sv.y * 9.8)
		var b := pc + Vector3(sv.x * 3.0, 2.04, sv.y * 3.0)
		_rod("SteelRod", a, b, 0.09)
		_lock_path("PyramidHubba", "pyramid_hubba", "PYRAMID HUBBA", "edge", [a + Vector3(0, 0.04, 0), b + Vector3(0, 0.04, 0)], g)
	# A flat rail, low ledges, picnic tables.
	_rail("FlatRail", "flat_rail", "FLAT RAIL", [Vector3(44, 0.95, 47), Vector3(44, 0.95, 61)], g, Callable(self, "_zero_y"))
	for lz: Array in [[Vector3(106, 0, -12), 12.0], [Vector3(106, 0, -24), 12.0], [Vector3(46, 0, -8), 16.0]]:
		var lc: Vector3 = lz[0]
		var ll: float = lz[1]
		_bx("Ledge", lc.x - ll * 0.5, lc.x + ll * 0.5, 0, 0.6, lc.z - 0.7, lc.z + 0.7, m_conc_dark, g)
		for s: float in [-1.0, 1.0]:
			_lock_path("LowLedge", "low_ledge", "LOW LEDGE", "edge", [Vector3(lc.x - ll * 0.5 + 0.3, 0.65, lc.z + s * 0.7), Vector3(lc.x + ll * 0.5 - 0.3, 0.65, lc.z + s * 0.7)], g)
			_put("Steel", _bxf(Vector3(lc.x, 0.6, lc.z + s * 0.68), Vector3(ll, 0.06, 0.08)))
	for tz: float in [20.0, 32.0, 44.0]:
		_picnic(Vector3(106, 0, tz), g)
	_picnic(Vector3(44, 0, 6), g)
	# Painted floor: run-up stripes to the funbox and the A-frame, a blue
	# box round the flat rail, the pyramid's skirt.
	for k in 6:
		_put("Orange", _bxf(Vector3(RX - 1.6, 0.015, 48.0 + k * 1.2), Vector3(2.2, 0.02, 0.5)))
	_put("Blue", _bxf(Vector3(44, 0.012, 54), Vector3(3.2, 0.02, 16.0)))
	_put("White", _bxf(Vector3(44, 0.016, 54), Vector3(2.6, 0.02, 15.4)))
	_put("Blue", _bxf(Vector3(44, 0.02, 54), Vector3(2.4, 0.02, 15.2)))
	for s2: float in [-1.0, 1.0]:
		_put("Red", _bxf(Vector3(86 + s2 * 12.0, 0.015, -17), Vector3(1.0, 0.02, 30.0)))
		_put("Yellow", _bxf(Vector3(48 + s2 * 11.0, 0.015, 30), Vector3(0.6, 0.02, 22.0)))
		_put("Yellow", _bxf(Vector3(48, 0.015, 30 + s2 * 11.0), Vector3(22.0, 0.02, 0.6)))
	# Trees and planters round the plaza's edge.
	for p: Vector3 in [Vector3(110, 0, 4), Vector3(110, 0, -40), Vector3(38, 0, -40), Vector3(58, 0, 52), Vector3(36, 0, 10)]:
		_bx("Planter", p.x - 2.0, p.x + 2.0, 0.0, 0.7, p.z - 2.0, p.z + 2.0, m_conc_dark, g)
		_put("Hedge", _bxf(p + Vector3(0, 0.72, 0), Vector3(3.6, 0.1, 3.6)))
		_tree(p + Vector3(0, 0.7, 0), rng.randf_range(9.0, 13.0), g)
	for p: Vector3 in [Vector3(70, 2.4, 84), Vector3(90, 2.4, 86), Vector3(108, 2.4, 82), Vector3(56, 2.4, 86)]:
		_tree(p, rng.randf_range(10.0, 14.0), g)
	_bench(Vector3(98, 2.4, 76), 0.0, g)
	_bench(Vector3(62, 2.4, 76), 0.0, g)


func _picnic(p: Vector3, g: Node) -> void:
	_solid_box("PicnicTable", Vector3(4.6, 0.25, 2.2), Transform3D(Basis.IDENTITY, p + Vector3(0, 1.45, 0)), m_wood, g, "wood")
	for s: float in [-1.0, 1.0]:
		_solid_box("PicnicBench", Vector3(4.6, 0.2, 0.8), Transform3D(Basis.IDENTITY, p + Vector3(0, 0.85, s * 1.75)), m_wood, g, "wood")
		_put("Steel", _bxf(p + Vector3(s * 1.8, 0.7, 0), Vector3(0.12, 1.4, 3.6)))
	_put("Dark", _bxf(p + Vector3(0, 0.7, 0), Vector3(3.8, 0.12, 0.12)))
	_edge(Vector3(-2.3, 1.58, 1.1), Vector3(2.3, 1.58, 1.1), Transform3D(Basis.IDENTITY, p), "PICNIC TABLE", g)
	_edge(Vector3(-2.3, 1.58, -1.1), Vector3(2.3, 1.58, -1.1), Transform3D(Basis.IDENTITY, p), "PICNIC TABLE", g)


# ================================================================ office and parking
func _office(g0: Node) -> void:
	var g := _group("Office", g0)
	# The shed (closed), its roof at 5 with a parapet (lockable) round it,
	# gaps over the dumpster (south) and at the chute (west).
	_bx("OfficeShed", OX0, OX1, 0, OY, OZ0, OZ1, m_office, g)
	_put("Trim", _bxf(Vector3((OX0 + OX1) * 0.5, OY - 0.2, OZ1 + 0.05), Vector3(OX1 - OX0 + 0.2, 0.4, 0.12)))
	for wx: float in [-68.0, -52.0]:
		_put("Glass", _bxf(Vector3(wx, 2.6, OZ1 + 0.06), Vector3(5.0, 2.2, 0.1)))
		_put("Trim", _bxf(Vector3(wx, 1.4, OZ1 + 0.12), Vector3(5.6, 0.2, 0.25)))
	_put("Dark", _bxf(Vector3(-60, 1.8, OZ1 + 0.06), Vector3(2.6, 3.6, 0.1)))
	_put("Glass", _bxf(Vector3(OX1 + 0.06, 2.6, -63), Vector3(0.1, 2.2, 8.0)))
	_label("PARK OFFICE", Vector3(-60, 4.2, OZ1 + 0.15), Vector3(0, 0, 1), 220, Color(0.1, 0.35, 0.6), g)
	_graffiti_wall(Vector3(OX1 + 0.08, 2.0, -56), Vector3(OX1 + 0.08, 2.0, -70), Vector3(1, 0, 0), 1.6, 9.0)
	_graffiti_wall(Vector3(OX0 + 2, 2.0, OZ0 - 0.08), Vector3(OX1 - 2, 2.0, OZ0 - 0.08), Vector3(0, 0, -1), 2.0, 4.0)
	var pt := 0.5
	var ph := 0.6
	var pmat := m_conc_dark
	# North side, east side whole; south and west with gaps.
	_bx("Parapet", OX0, OX1, OY, OY + ph, OZ0, OZ0 + pt, pmat, g)
	_bx("Parapet", OX1 - pt, OX1, OY, OY + ph, OZ0, OZ1, pmat, g)
	_bx("Parapet", OX0, -64.0, OY, OY + ph, OZ1 - pt, OZ1, pmat, g)
	_bx("Parapet", -56.0, OX1, OY, OY + ph, OZ1 - pt, OZ1, pmat, g)
	_bx("Parapet", OX0, OX0 + pt, OY, OY + ph, OZ0, -69.0, pmat, g)
	_bx("Parapet", OX0, OX0 + pt, OY, OY + ph, -61.0, OZ1, pmat, g)
	var top := OY + ph + 0.05
	_lock_path("ParapetN", "parapet", "OFFICE PARAPET", "lip", [Vector3(OX0 + 0.3, top, OZ0 + 0.25), Vector3(OX1 - 0.3, top, OZ0 + 0.25)], g)
	_lock_path("ParapetE", "parapet", "OFFICE PARAPET", "lip", [Vector3(OX1 - 0.25, top, OZ0 + 0.3), Vector3(OX1 - 0.25, top, OZ1 - 0.3)], g)
	_lock_path("ParapetS", "parapet", "OFFICE PARAPET", "lip", [Vector3(-56.0 + 0.3, top, OZ1 - 0.25), Vector3(OX1 - 0.3, top, OZ1 - 0.25)], g)
	# The roof: an AC unit, a vent, a skylight.
	_bx("ACUnit", -58.0, -53.0, OY, OY + 1.6, -70.5, -67.5, _mat(Color(0.8, 0.82, 0.84), 0.4, 0.5), g, "metal")
	_put("Dark", _bxf(Vector3(-55.5, OY + 1.62, -69.0), Vector3(2.2, 0.05, 2.2)))
	_put("Glass", _bxf(Vector3(-52, OY + 0.15, -58), Vector3(3.0, 0.3, 3.0)))
	# The dumpster approach from the parking lane (south): up onto the
	# dumpster, its propped-open lid a kicker onto the roof.
	var dx0 := -64.0
	var dx1 := -56.0
	_bx("Dumpster", dx0, dx1, 0, 2.6, -51.5, -46.0, m_green, g, "metal")
	_hull_body("DumpsterLid", PackedVector3Array([Vector3(dx0, 2.6, -46.0), Vector3(dx1, 2.6, -46.0), Vector3(dx0, 2.6, -51.5), Vector3(dx1, 2.6, -51.5), Vector3(dx0, 4.6, -51.5), Vector3(dx1, 4.6, -51.5)]), Transform3D.IDENTITY, _mat(Color(0.1, 0.3, 0.18), 0.5, 0.3), g, "metal")
	_kicker("DumpsterRamp", Vector3(-60, 0, -38), 0.0, 8.0, 8.0, 2.6, _mat(Color(0.55, 0.42, 0.3), 0.8), g, 0.0, "wood")
	_put("Dark", _bxf(Vector3(-60, 1.3, -45.95), Vector3(7.6, 2.0, 0.05)))
	# The chute down its back (west), into the yard.
	_kicker("Chute", Vector3(-88, 0, -65), -PI * 0.5, 16.0, 8.0, OY, m_conc_warm, g)
	for s: float in [-1.0, 1.0]:
		_rod("SteelRod", Vector3(-88, 0.9, -65 + s * 3.9), Vector3(OX0, OY + 0.9, -65 + s * 3.9), 0.08)
		for k in 5:
			var t := float(k) / 4.0
			var p := Vector3(lerpf(-88.0, OX0, t), lerpf(0.0, OY, t), -65 + s * 3.9)
			_put("Post", Transform3D(Basis.from_scale(Vector3(0.07, 0.9, 0.07)), p + Vector3(0, 0.45, 0)))
	_recovery("RecoverParking", Vector3(-63, 0, -24), PI, g)


func _parking(g0: Node) -> void:
	var g := _group("Parking", g0)
	var cols := [Color(0.85, 0.2, 0.18), Color(0.2, 0.45, 0.85), Color(0.95, 0.85, 0.3), Color(0.92, 0.92, 0.9), Color(0.3, 0.7, 0.45)]
	var ci := 0
	for z0: float in [-34.0, -4.0]:
		for k in 3:
			_parked_car(Vector3(-77, 0, z0 + 1.7 + k * 3.4), PI * 0.5, cols[ci % cols.size()], g)
			ci += 1
	for k in 2:
		_parked_car(Vector3(-77, 0, 65.7 + k * 3.4), PI * 0.5, cols[ci % cols.size()], g)
		ci += 1
	for k in 3:
		_parked_car(Vector3(-77, 0, 12.7 + k * 3.4), PI * 0.5, cols[ci % cols.size()], g)
		ci += 1
	for zt: float in [-42.0, -14.0, 30.0, 52.0, 86.0]:
		_bx("LotPlanter", -79.5, -76.5, 0.0, 0.6, zt - 1.5, zt + 1.5, m_conc_dark, g)
		_put("Hedge", _bxf(Vector3(-78, 0.62, zt), Vector3(2.6, 0.1, 2.6)))
		_tree(Vector3(-78, 0.6, zt), rng.randf_range(10.0, 13.0), g)
	# Lamps (their heads glow), bins, a maintenance cart.
	for z: float in [-44.0, -16.0, 12.0, 62.0, 84.0]:
		_lamp(Vector3(-48.5, 0, z), g)
	for z: float in [-40.0, 4.0, 76.0]:
		_solid_cyl("Bin", 0.6, 1.3, Vector3(-48.5, 0.65, z + 3.0), _mat(Color(0.2, 0.36, 0.24), 0.6, 0.3), g)
	_cart(Vector3(-50, 0, 70), 0.2, g)
	# The yard: a cart, a pallet stack by the office.
	_cart(Vector3(-110, 0, -86), 1.2, g)
	_bx("Pallets", -46.5, -42.5, 0, 1.2, -90, -86, m_wood, g, "wood")
	_lamp(Vector3(-82, 0, -88), g)
	_lamp(Vector3(-110, 0, -60), g)


func _parked_car(p: Vector3, yaw: float, col: Color, g: Node) -> void:
	var b := Basis(Vector3.UP, yaw)
	_solid_box("ParkedCar", Vector3(3.0, 1.5, 6.0), Transform3D(b, p + Vector3(0, 1.05, 0)), _mat(col, 0.3, 0.35), g, "metal")
	_put("Glass", _bxf(p + b * Vector3(0, 2.25, 0.3), Vector3(2.6, 0.9, 3.0), b))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.9, 1.9]:
			_put("Wheel", Transform3D(b * Basis(Vector3.FORWARD, PI * 0.5) * Basis.from_scale(Vector3(0.62, 0.5, 0.62)), p + b * Vector3(sx * 1.3, 0.62, sz)))


func _lamp(p: Vector3, g: Node) -> void:
	_solid_cyl("LampPost", 0.16, 8.0, p + Vector3(0, 4.0, 0), _mat(Color(0.3, 0.32, 0.34), 0.5, 0.7), g)
	_put("Dark", _bxf(p + Vector3(0, 8.1, 0), Vector3(1.6, 0.3, 0.8)))
	_put("Lamp", _bxf(p + Vector3(0, 7.93, 0), Vector3(1.3, 0.05, 0.6)))


func _cart(p: Vector3, yaw: float, g: Node) -> void:
	var b := Basis(Vector3.UP, yaw)
	_solid_box("Cart", Vector3(2.4, 1.4, 4.0), Transform3D(b, p + Vector3(0, 1.1, 0)), _mat(Color(0.95, 0.95, 0.92), 0.5, 0.2), g, "metal")
	_put("Green", _bxf(p + b * Vector3(0, 2.9, -0.3), Vector3(2.5, 0.12, 3.0), b))
	for sx: float in [-1.0, 1.0]:
		_put("Steel", _bxf(p + b * Vector3(sx * 1.1, 2.35, -1.6), Vector3(0.08, 1.1, 0.08), b))
		_put("Steel", _bxf(p + b * Vector3(sx * 1.1, 2.35, 1.0), Vector3(0.08, 1.1, 0.08), b))
		for sz: float in [-1.3, 1.3]:
			_put("Wheel", Transform3D(b * Basis(Vector3.FORWARD, PI * 0.5) * Basis.from_scale(Vector3(0.42, 0.3, 0.42)), p + b * Vector3(sx * 1.15, 0.42, sz)))


# ================================================================ the start
func _start_area(g0: Node) -> void:
	var g := _group("StartRollIn", g0)
	# The roll-in platform at 6 in the parking lane, its ramp down east
	# toward the small bowl, a ramp up to it from the north.
	_bx("StartDeck", -68, -54, 0, 6.0, 44, 56, m_conc, g)
	_kicker("StartRollIn", Vector3(-40, 0, 50), PI * 0.5, 14.0, 12.0, 6.0, m_conc_warm, g)
	_kicker("StartRamp", Vector3(-61, 0, 26), PI, 18.0, 12.0, 6.0, m_conc, g)
	for e: Array in [[Vector3(-68, 6.0, 56), Vector3(-54, 6.0, 56)], [Vector3(-68, 6.0, 44), Vector3(-68, 6.0, 56)]]:
		_edge(e[0], e[1], Transform3D.IDENTITY, "DECK EDGE", g)
	_rod("SteelRod", Vector3(-54, 6.06, 44.3), Vector3(-54, 6.06, 55.7), 0.2)
	_put("Steel", _bxf(Vector3(-61, 6.9, 55.8), Vector3(13.6, 0.1, 0.1)))
	_put("Steel", _bxf(Vector3(-67.8, 6.9, 50), Vector3(0.1, 0.1, 11.6)))
	_graffiti_wall(Vector3(-67.5, 3.0, 56.05), Vector3(-54.5, 3.0, 56.05), Vector3(0, 0, 1), 2.6, 1.0)
	_graffiti_wall(Vector3(-68.05, 3.0, 55.5), Vector3(-68.05, 3.0, 44.5), Vector3(-1, 0, 0), 2.6, 1.0)
	_chevrons(Vector3(-56, 6.0, 50), Vector3(1, 0, 0), 2)
	# The slower way in: a kerb and a bench down to the notch.
	_curb("EntryKerb", Vector3(-38, 0, 66), 0.0, Vector3(10, 0.45, 8), m_conc_dark, g, 0.6)
	_bench(Vector3(-28, 0, 68), 0.0, g)
	_recovery("RecoverStart", Vector3(-60, 0, 66), -PI * 0.5, g)


# ================================================================ fence, props, outside
func _fence(g0: Node) -> void:
	var g := _group("Fence", g0)
	var chain := _shader("res://shaders/net.gdshader", {"color": Color(0.58, 0.6, 0.62), "cell": 0.7, "cord": 0.09})
	var pts := [Vector3(PX0, 0, PZ0), Vector3(PX1, 0, PZ0), Vector3(PX1, 0, PZ1), Vector3(PX0, 0, PZ1), Vector3(PX0, 0, PZ0)]
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var d := b - a
		var ln := d.length()
		var bs := Basis.looking_at(d.normalized(), Vector3.UP)
		var hgt := 9.0
		var out := Vector3.UP.cross(d.normalized()) * 0.08
		_solid_box("Fence%d" % i, Vector3(0.12, hgt, ln), Transform3D(bs, (a + b) * 0.5 + out + Vector3(0, hgt * 0.5, 0)), chain, g)
		var k := 0.0
		while k <= ln:
			var p := a + d.normalized() * k + out
			_put("Post", Transform3D(Basis.from_scale(Vector3(0.14, hgt, 0.14)), p + Vector3(0, hgt * 0.5, 0)))
			k += 5.0
		_put("Steel", _bxf((a + b) * 0.5 + out + Vector3(0, hgt, 0), Vector3(0.12, 0.12, ln), bs))
		_put("Steel", _bxf((a + b) * 0.5 + out + Vector3(0, 0.15, 0), Vector3(0.12, 0.12, ln), bs))
	# The entrance gate (south, by the lawn): closed, a sign over it.
	# The park's sign over the south fence, on a board between two posts.
	_put("Green", _bxf(Vector3(-7, 10.5, PZ1 + 0.1), Vector3(40.0, 3.6, 0.3)))
	_put("Trim", _bxf(Vector3(-7, 10.5, PZ1 + 0.2), Vector3(40.6, 4.2, 0.2)))
	for sx: float in [-1.0, 1.0]:
		_put("Post", Transform3D(Basis.from_scale(Vector3(0.35, 12.3, 0.35)), Vector3(-7 + sx * 18.0, 6.15, PZ1 + 0.25)))
	_label("MERIDEN SKATEPARK", Vector3(-7, 10.5, PZ1 - 0.12), Vector3(0, 0, -1), 380, Color(1.0, 0.62, 0.15), g)


func _props(g0: Node) -> void:
	var g := _group("GiantProps", g0)
	# A giant skateboard leaning on the east fence (grip tape out, wheels
	# against the fence).
	var sk := Basis(Vector3.FORWARD, deg_to_rad(18.0))
	var sc := Vector3(PX1 - 4.6, 12.0, 26.0)
	_solid_box("GiantDeck", Vector3(1.0, 26.0, 7.0), Transform3D(sk, sc), _mat(Color(0.12, 0.12, 0.14), 0.9), g, "wood")
	_put("Orange", _bxf(sc + sk * Vector3(-0.52, 0, 0), Vector3(0.05, 22.0, 6.0), sk))
	for s: float in [-1.0, 1.0]:
		var tp := sc + sk * Vector3(-0.9, s * 8.5, 0)
		_put("Steel", _bxf(tp, Vector3(0.8, 1.2, 5.0), sk))
		for w: float in [-2.6, 2.6]:
			_put("Wheel", Transform3D(sk * Basis(Vector3.RIGHT, PI * 0.5), tp + sk * Vector3(-0.8, 0, w)))
	_graffiti(sc + sk * Vector3(-0.56, 4.0, 0), sk * Vector3(-1, 0, 0), 5.0, 2.0)
	# A water bottle, sneakers and a backpack (north-east corner).
	var bottle := _mat(Color(0.45, 0.75, 0.95, 0.55), 0.08, 0.1)
	var wb := Vector3(98, 0, -58)
	_solid_cyl("WaterBottle", 2.2, 8.5, wb + Vector3(0, 4.25, 0), bottle, g)
	_own(_mi("BottleNeck", _cyl(2.2, 1.6, 1.1, 24), bottle, Transform3D(Basis.IDENTITY, wb + Vector3(0, 9.3, 0))), g)
	_own(_mi("BottleCap", _cyl(1.2, 1.2, -1.0, 24), _mat(Color(0.15, 0.45, 0.9), 0.4), Transform3D(Basis.IDENTITY, wb + Vector3(0, 10.7, 0))), g)
	_own(_mi("BottleLabel", _cyl(2.24, 2.4, -1.0, 24), _mat(Color(0.95, 0.95, 0.95), 0.6), Transform3D(Basis.IDENTITY, wb + Vector3(0, 4.0, 0))), g)
	for sn: Array in [[Vector3(107, 0, -89), 1.45, Color(0.9, 0.2, 0.2)], [Vector3(84, 0, -89), 1.7, Color(0.9, 0.2, 0.2)]]:
		_sneaker(sn[0], float(sn[1]), sn[2], g)
	var bp := Vector3(111, 0, -60)
	_solid_box("Backpack", Vector3(4.0, 7.0, 6.0), Transform3D(Basis(Vector3.UP, 0.2) * Basis(Vector3.FORWARD, 0.15), bp + Vector3(0, 3.5, 0)), _mat(Color(0.3, 0.45, 0.8), 0.8), g)
	_own(_mi("BackpackTop", _sphere(3.0, 16), _mat(Color(0.3, 0.45, 0.8), 0.8), Transform3D(Basis.from_scale(Vector3(0.66, 0.5, 1.0)), bp + Vector3(0.6, 7.0, 0))), g)
	_put("Orange", _bxf(bp + Vector3(-2.0, 3.0, 0), Vector3(0.6, 3.0, 4.6), Basis(Vector3.UP, 0.2)))


func _sneaker(p: Vector3, yaw: float, col: Color, g: Node) -> void:
	var b := Basis(Vector3.UP, yaw)
	var xf := Transform3D(b, p)
	var white := _mat(Color(0.96, 0.96, 0.94), 0.6)
	# The sole (rounded, white), the upper rising from the toe to the ankle.
	var sole := PackedVector3Array()
	for sz: float in [-5.6, -4.6, 4.6, 5.6]:
		var w := 1.6 if absf(sz) > 5.0 else 2.3
		for sx: float in [-1.0, 1.0]:
			sole.append(Vector3(sx * w, 0, sz))
			sole.append(Vector3(sx * w, 1.1, sz))
	_hull_body("SneakerSole", sole, xf, white, g)
	var up := PackedVector3Array([Vector3(-2.1, 1.05, -5.0), Vector3(2.1, 1.05, -5.0), Vector3(-2.2, 1.05, 5.0), Vector3(2.2, 1.05, 5.0),
		Vector3(-1.5, 2.2, -4.9), Vector3(1.5, 2.2, -4.9), Vector3(-1.9, 3.1, -1.2), Vector3(1.9, 3.1, -1.2),
		Vector3(-1.9, 4.6, 1.6), Vector3(1.9, 4.6, 1.6), Vector3(-1.9, 4.7, 4.8), Vector3(1.9, 4.7, 4.8)])
	_hull_body("SneakerUpper", up, xf, _mat(col, 0.7), g)
	# The collar, laces across the instep, a stripe down each side.
	_put("Dark", _bxf(p + b * Vector3(0, 4.68, 3.2), Vector3(2.6, 0.08, 2.6), b))
	for k in 5:
		var t := float(k) / 4.0
		var lz := lerpf(-3.6, 0.8, t)
		var ly := lerpf(2.45, 3.9, t) + 0.05
		_put("White", _bxf(p + b * Vector3(0, ly, lz), Vector3(2.4, 0.16, 0.3), b * Basis(Vector3.RIGHT, -0.35)))
	for sx: float in [-1.0, 1.0]:
		_put("White", _bxf(p + b * Vector3(sx * 2.06, 2.6, 0.8), Vector3(0.06, 0.7, 6.4), b * Basis(Vector3.RIGHT, 0.25)))


func _outside(g0: Node) -> void:
	var g := _group("Outside", g0)
	# Park trees all round beyond the fence; inside on the lawns.
	for i in 160:
		var a := rng.randf() * TAU
		var r := rng.randf_range(150.0, 330.0)
		var p := Vector3(cos(a) * r, 0, sin(a) * r * 0.85)
		if p.x > PX0 - 10.0 and p.x < PX1 + 10.0 and p.z > PZ0 - 10.0 and p.z < PZ1 + 10.0:
			continue
		_tree_far.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(12.0, 22.0)), p))
	for i in 26:
		var p := Vector3(rng.randf_range(PX0 - 30, PX1 + 30), 0, PZ1 + rng.randf_range(14, 40))
		_tree_far.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(12.0, 18.0)), p))
	for x: float in [-40.0, -26.0, 4.0, 18.0, 28.0]:
		_tree(Vector3(x, 0, 84 + rng.randf_range(-2, 2)), rng.randf_range(10.0, 13.0), g)
	# A shade pavilion on the lawn (striped canopy).
	var pv := Vector3(-8, 0, 81)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_solid_cyl("PavilionPost", 0.25, 6.0, pv + Vector3(sx * 7.0, 3.0, sz * 4.0), m_steel, g)
	for k in 8:
		_put("Orange" if k % 2 == 0 else "White", _bxf(pv + Vector3(-7.0 + 1.75 * (k + 0.5), 6.1 + 0.6 * sin(PI * (k + 0.5) / 8.0), 0), Vector3(1.75, 0.12, 9.6)))
	_picnic(pv, g)
	_tree(Vector3(-110, 0, -72), 12.0, g)
	_tree(Vector3(-46, 0, -80), 11.0, g)
	# Castle Craig on its wooded hill, far to the north.
	var hill := Vector3(150, -40, -560)
	_own(_mi("Hill", _sphere(1.0, 32), _mat(Color(0.25, 0.42, 0.2), 0.95), Transform3D(Basis.from_scale(Vector3(260, 130, 170)), hill)), g)
	_own(_mi("Hill2", _sphere(1.0, 32), _mat(Color(0.22, 0.38, 0.18), 0.95), Transform3D(Basis.from_scale(Vector3(220, 90, 150)), Vector3(-160, -30, -600))), g)
	for i in 60:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.2, 0.92)
		var p := hill + Vector3(cos(a) * 260 * r, 0, sin(a) * 170 * r)
		var y := hill.y + 130.0 * sqrt(maxf(1.0 - r * r, 0.0))
		_tree_far.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(16.0, 26.0)), Vector3(p.x, y - 2.0, p.z)))
	var top := hill + Vector3(0, 130, 0)
	_own(_mi("CraigTower", _cyl(9.0, 34.0, 8.0, 24), m_stone, Transform3D(Basis.IDENTITY, top + Vector3(0, 15, 0))), g)
	_own(_mi("CraigTop", _cyl(10.5, 4.0, -1.0, 24), m_stone, Transform3D(Basis.IDENTITY, top + Vector3(0, 33, 0))), g)
	for k in 12:
		var a := TAU * float(k) / 12.0
		_own(_mi("Crenel", _box(Vector3(3.0, 3.0, 2.2)), m_stone, Transform3D(Basis(Vector3.UP, -a), top + Vector3(cos(a) * 9.6, 36.5, sin(a) * 9.6))), g)
	# The town round the park: houses beyond the trees.
	var house_cols := [Color(0.88, 0.84, 0.74), Color(0.72, 0.8, 0.86), Color(0.92, 0.88, 0.72), Color(0.8, 0.66, 0.56)]
	for i in 14:
		var a := float(i) / 14.0 * TAU
		var p := Vector3(cos(a) * 360, 0, sin(a) * 300)
		var hs := Vector3(rng.randf_range(18, 28), rng.randf_range(10, 15), rng.randf_range(14, 20))
		_own(_mi("House", _box(hs), _mat(house_cols[i % 4], 0.8), Transform3D(Basis(Vector3.UP, -a), p + Vector3(0, hs.y * 0.5, 0))), g)
		_own(_mi("HouseRoof", _cyl(hs.x * 0.75, hs.y * 0.6, 0.2, 4), _mat(Color(0.36, 0.24, 0.2), 0.8), Transform3D(Basis(Vector3.UP, -a + PI * 0.25), p + Vector3(0, hs.y + hs.y * 0.3, 0))), g)


func _collectibles(g0: Node) -> void:
	var g := _group("Collectibles", g0)
	_pickup("letter", "P", Vector3(S_C.x + S_H.x, 0.8, S_C.y), g)          # on the small bowl's coping (east)
	_pickup("letter", "O", Vector3(FP_X - 8.0, 0.9, CH_M), g)              # in the full pipe's chamber, behind a column
	_pickup("letter", "C", Vector3(74, 2.75, 63.5), g)                      # on the stair handrail
	_pickup("letter", "K", Vector3(6, HDECK + 0.9, -56.5), g)                 # on the half pipe's south deck
	_pickup("letter", "E", Vector3(86, 0.9, -17), g)                        # under the A-frame
	_pickup("letter", "T", Vector3(-62, OY + 0.9, -62), g)                  # on the office roof
	_pickup("laptop", "1", Vector3(FP_X + 5.5, 0.3, CH_M - 0.5), g)              # in the full pipe's drainage groove
	_pickup("laptop", "2", Vector3(84, 0.4, 22), g)                         # under the funbox
	_pickup("laptop", "3", Vector3(-55.5, OY + 0.4, -65.5), g)              # on the office roof, by the AC unit


# ================================================================ career (Oct 15)
## The career pieces (Rauel's Oct 15 decisions): laptops 4 and 5, the
## Hidden Hard Drive (career runs only) and the named gaps (every run: the
## El Viento Gap is the competition's big one). Nothing else in the park moves.
func _career(g0: Node) -> void:
	var g := _group("Career", g0)
	# Laptop 4: on top of the island in the kidney bowl's deep end (drop in,
	# ride up the island's slope); laptop 5: on the middle roller of the
	# snake run (the speed loop down the west side).
	_pickup("laptop", "4", Vector3(-9.0, -4.6 + 0.4, -21.0), g)
	_pickup("laptop", "5", Vector3(_sn_x(46.0), _sn_bottom(46.0) + 0.4, 46.0), g)
	# The Hidden Hard Drive: on the half pipe's far (north) deck, midway
	# along, between the coping and the fence: ride the 3 m ledge in from
	# either end, or grind the north coping past it (it's in reach of the lip).
	_pickup("hard_drive", "HD", Vector3(11.0, HDECK + 0.6, -92.4), g)
	g.get_child(g.get_child_count() - 1).name = "HardDrive"
	# The gaps. Zones are world boxes (the gap nodes sit at the origin).
	# El Viento: the spine transfer, up the medium bowl's north wall, over
	# the spine's coping, down into the kidney.
	_gap("GapElViento", "El Viento Gap", 5000, 4.0,
		AABB(Vector3(-18, 3.0, 0), Vector3(18, 8, 10)),
		AABB(Vector3(-38, -8.5, -47), Vector3(58, 11, 47)), true, g)
	# Out of the small bowl's north wall, over the deck, into the medium bowl.
	_gap("GapLoveSeat", "Love Seat Leap", 1500, 3.5,
		AABB(Vector3(-30, 2.0, 33), Vector3(32, 8, 6)),
		AABB(Vector3(-28, -5, 4), Vector3(48, 7.5, 23)), true, g)
	# Off the roof kicker on the half pipe's deck, onto the park office roof.
	_gap("GapOfficeHours", "Office Hours", 2000, 3.0,
		AABB(Vector3(-33, 3.3, -60), Vector3(5, 6, 7)),
		AABB(Vector3(-72, 4.8, -72), Vector3(24, 5, 18)), true, g)
	# Off the terrace, over the five-stair set, down onto the plaza.
	_gap("GapFiveStair", "Meriden Five-Stair", 750, 2.5,
		AABB(Vector3(63, 2.6, 62.5), Vector3(22, 6, 4)),
		AABB(Vector3(62, -0.5, 40), Vector3(24, 3.5, 18.5)), false, g)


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
