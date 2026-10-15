extends "res://tools/basher_kit.gd"
## Basher Park level 2: Meriden Spartans High School (Rauel's design doc,
## level 2; concept art direction B2: early evening, warm sun behind the
## stadium stands, crimson and gold Spartans colours, red brick).
## The courtyard is the hub (x -50..50, z -25..58): the start on the
## entrance roof south of it, the gym to the north, the cafeteria to the
## east (through the locker corridor that runs behind the north wing), the
## parking lot and the bus loop off the cafeteria, and the athletic field
## south of the school, its track running back to the courtyard up the two
## walkways beside the entrance.
## Main loop: entrance roof -> courtyard -> gym -> locker hall -> cafeteria
## -> parking -> bus loop -> athletic field -> courtyard.
## Elevated lines: bleacher launch -> side hoop rim; table pyramid ->
## serving counter; dumpster launch -> bus roofs -> parking barrier.
## Scale: the doc's 110 x 90 m, about 2.5 times over (the interiors are
## sized for the features), built straight in world metres (no group scale).
## North is -z.
## Oct 11 (Rauel's concept art, tools/basher_kit.gd): golden hour under the
## concept's sunset sky, Spartan banners and helmet crests, autumn trees,
## red bleachers and lockers, terrazzo halls, kit ramps and coping; the
## floors meet flush (lawn, paving, track and turf used to sit a few cm
## apart: a lip at every change of surface).
## Run: godot --headless --path . --script res://tools/build_basher_high_school.gd

const FC := Vector3(0, 0, -2)          # the dry fountain's centre
const RIM_R := 9.6                      # the fountain lip's radius
const RIM_Y := 2.05
## The cafeteria's five lunch tables (12 x 5, tops at 3): the career's five
## objects (Oct 15: "skid-slide across 5 lunch tables").
const LUNCH_TABLES := [Vector3(72, 0, -46), Vector3(72, 0, -36), Vector3(80, 0, -77), Vector3(96, 0, -77), Vector3(108, 0, -44)]

var m_brick: ShaderMaterial
var m_brick_dark: ShaderMaterial
var m_paving: ShaderMaterial
var m_lawn: ShaderMaterial
var m_turf: ShaderMaterial
var m_tile: ShaderMaterial
var m_cafe_floor: ShaderMaterial
var m_basin: ShaderMaterial
var m_granite: ShaderMaterial
var m_roofdeck: ShaderMaterial
var m_concrete: StandardMaterial3D
var m_asphalt: StandardMaterial3D
var m_wood_floor: StandardMaterial3D
var m_track: StandardMaterial3D
var m_trim: StandardMaterial3D
var m_crimson: StandardMaterial3D
var m_gold: StandardMaterial3D
var m_alu: StandardMaterial3D
var m_steel: StandardMaterial3D
var m_dark: StandardMaterial3D
var m_white: StandardMaterial3D
var m_bus: StandardMaterial3D
var m_bronze: StandardMaterial3D
var m_mat_blue: StandardMaterial3D
var m_laminate: StandardMaterial3D
var m_bench_wood: StandardMaterial3D

## Batched details: key -> [mesh, material, transforms, shadows].
var _sc := {}
## Trees (kit models) and the solid trunks under them.
var _tree_xf: Array = []
var _tree_far: Array = []


func _configure() -> void:
	EDGE_RAILS = true
	OUT = "res://scenes/basher/high_school.tscn"
	TRACK_ID = "basher_high_school"
	TRACK_NAME = "Meriden Spartans High School"
	ARENA = true
	USE_TERRAIN = false
	# Early evening: the sun low in the south-west, behind the stadium stands.
	SUN = {"color": Color(1.0, 0.78, 0.5), "energy": 1.2, "rot": Vector3(-15, 330, 0)}
	SKY = {"top": Color(0.32, 0.45, 0.72), "horizon": Color(1.0, 0.7, 0.45), "ground": Color(0.25, 0.3, 0.2)}
	LOOK = {"sky": "table_mountain_2_puresky", "sky_energy": 1.2, "warmth": 0.9, "sun_el": 15.0, "min_sun": 15.0, "haze": 0.0004, "saturation": 1.2,
		"sun_energy": 2.2, "ambient": 0.75}


func _features() -> void:
	_mats()
	var g := _group("HighSchool")
	_ground(g)
	_buildings(g)
	_entrance_roof(g)
	_courtyard(g)
	_fountain(g)
	_statue(g)
	_gym(g)
	_locker_hall(g)
	_cafeteria(g)
	_parking(g)
	_bus_loop(g)
	_field(g)
	_plaza(g)
	_fence(g)
	_outside(g)
	_collectibles(g)
	_lunch_tables(g)
	_gaps(g)
	_flush(g)
	_bp_flush()
	_bp_sky("bp_sky_sunset", 0.25, 1.2)
	_bp_env({"glow": 0.55, "glow_bloom": 0.03, "glow_threshold": 1.2, "fog_color": Color(0.95, 0.66, 0.45), "fog_sun_scatter": 0.2,
		"ambient_color": Color(1.0, 0.72, 0.52), "sky_contribution": 0.55, "contrast": 1.1, "exposure": 0.95})
	var start := Marker3D.new()
	start.name = "Start"
	start.transform = Transform3D(Basis(Vector3.UP, 0.0), Vector3(0, 9.0 + 0.6, 74))
	_own(start, _root)
	_manager("StuntManager", "res://scripts/stunt/stunt_manager.gd", {
		"level_id": "high_school", "bounds_polygon": PackedVector2Array([Vector2(-115, -155), Vector2(215, -155), Vector2(215, 240), Vector2(-115, 240)]), "level_name": "Meriden Spartans High School", "target_score": 15000,
		"music_track": "stadium", "start_path": NodePath("../Start"), "kill_height": -20.0})


# ---------------------------------------------------------------- helpers
## (Oct 11) A light budget for split screen (about 30 a park with the 9
## pickups' glows and the 4 stadium spots; it had 38): every other street
## lamp and hall light, three of the gym's and the cafeteria's five, the
## small trophy / bus-seat ones go (their glow is emissive); the kept ones
## reach a little further.
var _light_n := {}
func _light(node_name: String, pos: Vector3, color: Color, energy: float, rng_m: float, parent: Node) -> OmniLight3D:
	var k := int(_light_n.get(node_name, 0))
	_light_n[node_name] = k + 1
	var keep := true
	match node_name:
		"LampLight", "HallLight":
			keep = k % 2 == 0
		"GymLight":
			keep = k == 0 or k == 3 or k == 4
		"CafeLight":
			keep = k == 0 or k == 3 or k == 4
		"LotLight":
			keep = k != 1
		"TrophyLight":
			keep = false
	if node_name.ends_with("SeatLight"):
		keep = false
	if not keep:
		return null
	return super(node_name, pos, color, energy * 1.15, rng_m * 1.3, parent)

func _shader(path: String, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	return m


func _mats() -> void:
	m_brick = _shader("res://shaders/stone_blocks.gdshader", {"stone_a": Color(0.66, 0.27, 0.19), "stone_b": Color(0.5, 0.19, 0.14), "joint": Color(0.78, 0.74, 0.68), "block": Vector2(1.5, 0.55), "joint_w": 0.08})
	m_brick_dark = _shader("res://shaders/stone_blocks.gdshader", {"stone_a": Color(0.5, 0.2, 0.15), "stone_b": Color(0.4, 0.15, 0.12), "joint": Color(0.7, 0.66, 0.6), "block": Vector2(1.5, 0.55), "joint_w": 0.08})
	m_paving = _shader("res://shaders/stone_blocks.gdshader", {"stone_a": Color(0.78, 0.74, 0.68), "stone_b": Color(0.68, 0.64, 0.58), "joint": Color(0.5, 0.47, 0.44), "block": Vector2(3.2, 3.2), "joint_w": 0.1})
	m_granite = _shader("res://shaders/stone_blocks.gdshader", {"stone_a": Color(0.74, 0.72, 0.7), "stone_b": Color(0.62, 0.6, 0.58), "joint": Color(0.42, 0.4, 0.38), "block": Vector2(2.4, 1.0), "joint_w": 0.06})
	m_lawn = _shader("res://shaders/lawn.gdshader", {"grass_a": Color(0.36, 0.56, 0.2), "grass_b": Color(0.25, 0.43, 0.13), "stripe": 16.0})
	m_turf = _shader("res://shaders/lawn.gdshader", {"grass_a": Color(0.25, 0.62, 0.22), "grass_b": Color(0.18, 0.5, 0.16), "stripe": 8.0})
	# (the locker hall: the concept's terrazzo, crimson and gold chips)
	m_tile = _shader("res://shaders/mall_floor.gdshader", {"tile": 2.4, "base": Color(0.86, 0.82, 0.76), "c1": Color(0.62, 0.1, 0.13), "c2": Color(0.95, 0.72, 0.22), "c3": Color(0.82, 0.78, 0.72), "c4": Color(0.75, 0.7, 0.64), "grout": Color(0.62, 0.58, 0.54), "coloured": 0.25})
	m_basin = _shader("res://shaders/grid.gdshader", {"base_color": Color(0.45, 0.66, 0.78), "line_color": Color(0.92, 0.94, 0.95), "cell_size": 1.0, "line_width": 0.06})
	m_cafe_floor = _shader("res://shaders/mall_floor.gdshader", {"tile": 2.4, "base": Color(0.84, 0.86, 0.88), "c1": Color(0.6, 0.12, 0.16), "c2": Color(0.95, 0.74, 0.25), "c3": Color(0.7, 0.75, 0.8), "c4": Color(0.62, 0.66, 0.72), "grout": Color(0.6, 0.62, 0.64), "coloured": 0.22})
	m_concrete = _mat(Color(0.74, 0.73, 0.7), 0.88)
	m_roofdeck = _shader("res://shaders/stone_blocks.gdshader", {"stone_a": Color(0.72, 0.71, 0.68), "stone_b": Color(0.64, 0.63, 0.6), "joint": Color(0.42, 0.41, 0.4), "block": Vector2(2.4, 2.4), "joint_w": 0.07})
	m_asphalt = _bp_surface("asphalt", 4.0, 0.55, true, Color(0.9, 0.9, 0.92))
	m_wood_floor = _tex_mat(Color(0.98, 0.72, 0.42), "planks", 0.3, 0.22)
	m_track = _tex_mat(Color(0.72, 0.22, 0.15), "sand", 0.25, 0.95)
	m_trim = _mat(Color(0.92, 0.88, 0.78), 0.7)
	m_crimson = _mat(Color(0.6, 0.06, 0.11), 0.6)
	m_gold = _mat(Color(0.96, 0.72, 0.18), 0.35, 0.55)
	m_alu = _mat(Color(0.8, 0.82, 0.85), 0.35, 0.8)
	m_steel = _mat(Color(0.36, 0.38, 0.41), 0.5, 0.7)
	m_dark = _mat(Color(0.1, 0.1, 0.11), 0.8)
	m_white = _mat(Color(0.95, 0.95, 0.93), 0.6)
	m_bus = _mat(Color(1.0, 0.7, 0.05), 0.45, 0.15)
	m_bronze = _mat(Color(0.55, 0.36, 0.2), 0.4, 0.75)
	m_mat_blue = _mat(Color(0.16, 0.34, 0.78), 0.75)
	m_laminate = _mat(Color(0.72, 0.12, 0.14), 0.35, 0.1)
	m_bench_wood = _tex_mat(Color(0.8, 0.55, 0.32), "planks", 0.4, 0.7)
	# The batched kinds.
	var unit := _box(Vector3.ONE)
	_reg("WinFrame", unit, m_trim)
	_reg("WinLit", unit, _mat(Color(1.0, 0.74, 0.4), 0.3, 0.0, 1.5), false)
	_reg("WinDark", unit, _mat(Color(0.22, 0.3, 0.4), 0.12, 0.4), false)
	_reg("WinBar", unit, m_trim, false)
	_reg("Trim", unit, m_trim)
	_reg("Crimson", unit, m_crimson)
	_reg("Gold", unit, m_gold)
	_reg("Dark", unit, m_dark)
	_reg("White", unit, m_white, false)
	_reg("Steel", unit, m_steel)
	_reg("Alu", unit, m_alu)
	_reg("GymPaint", unit, _mat(Color(0.93, 0.9, 0.82), 0.85), false)
	_reg("HallPaint", unit, _mat(Color(0.88, 0.9, 0.86), 0.85), false)
	_reg("CafePaint", unit, _mat(Color(0.8, 0.88, 0.92), 0.85), false)
	_reg("Line", unit, _mat(Color(0.96, 0.96, 0.94), 0.6), false)
	_reg("YellowLine", unit, _mat(Color(1.0, 0.8, 0.15), 0.6), false)
	_reg("CrimsonPaint", unit, _mat(Color(0.62, 0.08, 0.12), 0.5), false)
	_reg("GoldPaint", unit, _mat(Color(0.95, 0.7, 0.2), 0.5), false)
	_reg("LockerRed", unit, _mat(Color(0.62, 0.1, 0.13), 0.45, 0.45))
	_reg("LockerGold", unit, _mat(Color(0.88, 0.66, 0.2), 0.45, 0.45))
	_reg("Vent", unit, _mat(Color(0.12, 0.08, 0.08), 0.8), false)
	_reg("LampPanel", unit, _mat(Color(1.0, 0.92, 0.78), 0.3, 0.0, 2.2), false)
	_reg("CoolPanel", unit, _mat(Color(0.88, 0.95, 1.0), 0.3, 0.0, 2.2), false)
	_reg("Plank", unit, _bp_surface("paint_red", 2.0, 0.45, true, Color(0.95, 0.85, 0.85)))
	_reg("SeatRed", unit, _bp_surface("paint_red", 2.0, 0.45, true, Color(0.95, 0.85, 0.85)))
	_reg("Concrete", unit, m_concrete)
	_reg("Post", _cyl(1.0, 1.0, -1.0, 8), m_steel)
	_reg("AluPost", _cyl(1.0, 1.0, -1.0, 8), m_alu)
	_reg("Cone", _cyl(0.06, 1.0, 0.5, 10), _mat(Color(1.0, 0.42, 0.08), 0.6, 0.0, 0.25))
	_reg("ConeBase", unit, _mat(Color(1.0, 0.42, 0.08), 0.6))
	_reg("Wheel", _cyl(1.0, 1.0, -1.0, 14), _mat(Color(0.08, 0.08, 0.08), 0.85))
	_reg("Flower", _sphere(1.0, 6), _mat(Color(0.95, 0.85, 0.3), 0.8), false)
	_reg("FlowerR", _sphere(1.0, 6), _mat(Color(0.85, 0.2, 0.25), 0.8), false)
	_reg("Hedge", unit, _mat(Color(0.2, 0.4, 0.16), 0.95))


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
	# Autumn trees (the concept: orange, red, gold, a few still green).
	for xf: Transform3D in _tree_xf:
		_autumn_tree(xf, g, true)
	for xf: Transform3D in _tree_far:
		_autumn_tree(xf, g, false)


var _leaf_mats: Array = []
## An autumn tree (looks only: the solid trunk is _tree's): a trunk and a
## few leafy blobs in fall colours, batched. `xf`: the old kit tree's
## transform (its scale = the height).
func _autumn_tree(xf: Transform3D, g: Node, near: bool) -> void:
	if _leaf_mats.is_empty():
		for c: Color in [Color(0.95, 0.42, 0.08), Color(0.85, 0.18, 0.08), Color(0.98, 0.7, 0.12), Color(0.55, 0.62, 0.15), Color(0.9, 0.55, 0.1)]:
			var m := _mat(c, 0.85)
			m.albedo_texture = _bp_tex("bp_grass")
			m.uv1_triplanar = true
			m.uv1_world_triplanar = true
			m.uv1_scale = Vector3.ONE * 0.5
			_leaf_mats.append(m)
		_bp_mat_cache["bark"] = _mat(Color(0.3, 0.2, 0.13), 0.9)
	var h := xf.basis.get_scale().y
	var p := xf.origin
	var r2 := RandomNumberGenerator.new()
	r2.seed = int(absf(p.x * 13.0 + p.z * 7.0))
	_bp_put(_bp_unit_mesh("cyl8"), _bp_mat_cache["bark"], g, Transform3D(Basis.from_scale(Vector3(0.09 * h, 0.55 * h, 0.09 * h)), p + Vector3.UP * 0.27 * h))
	var pick: Material = _leaf_mats[r2.randi() % _leaf_mats.size()]
	var blobs := 4 if near else 2
	for k in blobs:
		var a := r2.randf() * TAU
		var off := Vector3(cos(a), 0, sin(a)) * h * r2.randf_range(0.0, 0.16)
		var sz := h * r2.randf_range(0.32, 0.42)
		var m2: Material = pick if r2.randf() < 0.7 else _leaf_mats[r2.randi() % _leaf_mats.size()]
		_bp_put(_bp_unit_mesh("sphere"), m2, g, Transform3D(Basis.from_scale(Vector3(sz, sz * 0.85, sz)), p + off + Vector3.UP * h * r2.randf_range(0.62, 0.8)), Color.WHITE, near)


## A unit-box transform: centre, size, turned by `b`.
func _bxf(c: Vector3, s: Vector3, b := Basis.IDENTITY) -> Transform3D:
	return Transform3D(b * Basis.from_scale(s), c)


## A solid box from its bounds.
func _bx(nm: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, mat: Material, parent: Node, surface := "concrete") -> StaticBody3D:
	return _solid_box(nm, Vector3(x1 - x0, y1 - y0, z1 - z0), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)), mat, parent, surface)


## A brick wall piece, painted (`paint` batch key) on the face toward `inner`.
func _wall(nm: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, inner: Vector3, paint: String, parent: Node) -> void:
	_bx(nm, x0, x1, y0, y1, z0, z1, m_brick, parent)
	if paint == "":
		return
	var c := Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)
	var s := Vector3(x1 - x0, y1 - y0, z1 - z0)
	if absf(inner.x) > 0.5:
		c.x = (x1 if inner.x > 0.0 else x0) + inner.x * 0.03
		s.x = 0.05
	else:
		c.z = (z1 if inner.z > 0.0 else z0) + inner.z * 0.03
		s.z = 0.05
	_put(paint, _bxf(c, s))


## A row of windows on a wall face: the face's line a..b (any y), centres
## at height y, facing n (out of the wall).
func _windows(a: Vector3, b: Vector3, n: Vector3, y: float, count: int, w: float, h: float, lit := 0.65) -> void:
	var along := Vector3.UP.cross(n).normalized()
	var bs := Basis(along, Vector3.UP, n)
	for i in count:
		var p := a.lerp(b, (float(i) + 0.5) / float(count))
		p.y = y
		_put("WinFrame", _bxf(p + n * 0.06, Vector3(w + 0.5, h + 0.5, 0.12), bs))
		_put("WinLit" if rng.randf() < lit else "WinDark", _bxf(p + n * 0.1, Vector3(w, h, 0.12), bs))
		_put("WinBar", _bxf(p + n * 0.17, Vector3(0.14, h, 0.08), bs))
		_put("WinBar", _bxf(p + n * 0.17 + Vector3.UP * (h * 0.18), Vector3(w, 0.14, 0.08), bs))
		_put("Trim", _bxf(p + n * 0.22 + Vector3.UP * (-h * 0.5 - 0.35), Vector3(w + 0.9, 0.25, 0.44), bs))


## A cylinder from a to b (statue limbs).
func _limb(a: Vector3, b: Vector3, r: float, mat: Material, parent: Node) -> void:
	var d := b - a
	_own(_mi("Limb", _cyl(r, d.length(), r * 0.9, 12), mat, Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())), (a + b) * 0.5)), parent)


## A solid box with no mesh of its own (round a figure made of meshes).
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


## A flat-topped roof slab with a little overhang and a cream coping.
func _roof(nm: String, x0: float, x1: float, z0: float, z1: float, y: float, parent: Node) -> void:
	_bx(nm, x0 - 0.4, x1 + 0.4, y - 0.6, y, z0 - 0.4, z1 + 0.4, m_concrete, parent)
	for s: float in [0.0, 1.0]:
		_put("Trim", _bxf(Vector3((x0 + x1) * 0.5, y + 0.35, lerpf(z0, z1, s) + (-0.2 if s == 0.0 else 0.2)), Vector3(x1 - x0 + 0.8, 0.7, 0.4)))
		_put("Trim", _bxf(Vector3(lerpf(x0, x1, s) + (-0.2 if s == 0.0 else 0.2), y + 0.35, (z0 + z1) * 0.5), Vector3(0.4, 0.7, z1 - z0 + 0.8)))


## A lip you can grind round (Y): a ring (fountain rim, hoop rims). No
## outward direction, so it never throws you into vert air.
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


## Posts from each point of a rail down to y(x, z) (slopes): `floor_y` is
## a Callable(Vector3) -> float.
func _rail_posts(pts: Array, every: float, floor_y: Callable, key := "Post", r := 0.09) -> void:
	var c := Curve3D.new()
	for p: Vector3 in pts:
		c.add_point(p)
	var ln := c.get_baked_length()
	var n := maxi(2, int(ln / every) + 1)
	for k in n:
		var p := c.sample_baked(ln * float(k) / float(n - 1))
		var fy: float = floor_y.call(p)
		var h := p.y - fy
		if h > 0.2:
			_put(key, Transform3D(Basis.from_scale(Vector3(r, h, r)), Vector3(p.x, fy + h * 0.5, p.z)))


func _tree(p: Vector3, h: float, solid := true, parent: Node = null) -> void:
	_tree_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * h), p))
	if solid and parent:
		_solid_cyl("Trunk", 0.45 * h / 12.0 + 0.2, 4.0, p + Vector3(0, 2.0, 0), _mat(Color(0.36, 0.25, 0.16)), parent)


## A traffic cone you knock flying (a light prop).
var _cone_parent: Node = null
func _cone(p: Vector3) -> void:
	if _cone_parent == null:
		_cone_parent = _group("Cones", _root)
	_prop("can", p, Vector3(1.1, 1.9, 1.1), Color(1.0, 0.42, 0.08), _cone_parent)


## Chevrons on the floor before a marked takeoff (pointing along `d`).
func _chevrons(at: Vector3, d: Vector3, n: int, key := "GoldPaint") -> void:
	var f := Vector3(d.x, 0, d.z).normalized()
	for i in n:
		var p := at - f * (float(i) * 2.6)
		for s: float in [-1.0, 1.0]:
			var dir := (f + Vector3.UP.cross(f) * s * 0.9).normalized()
			var off := Vector3.UP.cross(f) * s * 0.9
			_put(key, _bxf(p + off + Vector3.UP * 0.03, Vector3(0.45, 0.02, 2.2), Basis.looking_at(dir, Vector3.UP)))


# ---------------------------------------------------------------- ground
## (Oct 11) One flush plane (it used to be boxes: the outer lawn 5 cm under
## everything, the track 4 cm and the turf 6 cm over the field: a lip at
## every change of surface, and the car slipped crossing them mid-drift).
## The track and the turf are laid in here too (see _field).
func _ground(g0: Node) -> void:
	var g := _group("Ground", g0)
	var a := Vector2(86, 62)
	var b := Vector2(62, 112)
	var d := (b - a).normalized()
	var n := Vector2(-d.y, d.x) * 5.0
	var path := PackedVector2Array([a + n, b + n, b - n, a - n])
	var track: Array = [Rect2(-55, 118, 90, 12), Rect2(-55, 174, 90, 12)]
	for side: float in [-1.0, 1.0]:
		var c := Vector2(35, 152) if side > 0.0 else Vector2(-55, 152)
		var ring := PackedVector2Array()
		for i in 21:
			var ang := -PI * 0.5 + PI * float(i) / 20.0
			ring.append(c + Vector2(cos(ang) * side, sin(ang)) * 34.0)
		for i in 21:
			var ang := PI * 0.5 - PI * float(i) / 20.0
			ring.append(c + Vector2(cos(ang) * side, sin(ang)) * 22.0)
		track.append(ring)
	_bp_ground([
		["OuterLawn", Rect2(-320, -320, 760, 760), m_lawn, "grass"],
		["FieldBase", Rect2(-100, 112, 200, 116), m_lawn, "grass"],
		["Courtyard", Rect2(-50, -25, 100, 83), m_paving, "concrete"],
		["WalkW", Rect2(-50, 58, 20, 54), m_paving, "concrete"],
		["WalkE", Rect2(30, 58, 20, 54), m_paving, "concrete"],
		["PlazaPath", Rect2(-30, 93, 60, 7), m_paving, "concrete"],
		["PlazaPath2", Rect2(-4, 100, 8, 12), m_paving, "concrete"],
		["GymFloor", Rect2(-70, -120, 75, 95), m_wood_floor, "wood"],
		["HallFloor", Rect2(5, -70, 55, 16), m_tile, "tile"],
		["CafeFloor", Rect2(60, -85, 60, 70), m_cafe_floor, "tile"],
		["Parking", Rect2(120, -125, 80, 110), m_asphalt, "asphalt"],
		["BusLoop", Rect2(60, -15, 140, 77), m_asphalt, "asphalt"],
		["BusPath", path, m_paving, "concrete"],
		["Track", track, m_track, "asphalt"],
		["Turf", Rect2(-50, 136, 80, 32), m_turf, "carpet"],
		["StandsApron", Rect2(-50, 186.5, 80, 3.5), m_concrete, "concrete"],
	], g)


# ---------------------------------------------------------------- buildings
func _buildings(g0: Node) -> void:
	var g := _group("Buildings", g0)
	# The entrance block: the start is on its roof (y 9).
	_bx("Entrance", -30, 30, 0, 8.6, 58, 86, m_brick, g)
	_bx("EntranceRoof", -30.4, 30.4, 8.6, 9.0, 57.6, 86.4, m_roofdeck, g)
	_put("Trim", _bxf(Vector3(0, 8.45, 57.5), Vector3(60.8, 0.5, 0.3)))
	_put("Trim", _bxf(Vector3(0, 8.45, 86.5), Vector3(60.8, 0.5, 0.3)))
	for s: float in [-1.0, 1.0]:
		_windows(Vector3(s * 14, 0, 57.98), Vector3(s * 29, 0, 57.98), Vector3(0, 0, -1), 2.6, 4, 2.2, 2.6)
		_windows(Vector3(s * 14, 0, 57.98), Vector3(s * 29, 0, 57.98), Vector3(0, 0, -1), 6.4, 4, 2.2, 2.2)
		_windows(Vector3(s * 8.5, 0, 86.02), Vector3(s * 29, 0, 86.02), Vector3(0, 0, 1), 2.6, 5, 2.2, 2.6)
		_windows(Vector3(s * 8.5, 0, 86.02), Vector3(s * 29, 0, 86.02), Vector3(0, 0, 1), 6.4, 5, 2.2, 2.2)
		_windows(Vector3(s * 30.02, 0, 60), Vector3(s * 30.02, 0, 84), Vector3(s, 0, 0), 4.4, 5, 2.2, 4.4)
	# The clock tower over the front door (south face, toward the field).
	_bx("ClockTower", -7, 7, 0, 30, 86, 93, m_brick, g)
	_put("Trim", _bxf(Vector3(0, 30.3, 89.5), Vector3(15.0, 0.6, 7.8)))
	_put("Trim", _bxf(Vector3(0, 20.0, 89.5), Vector3(14.6, 0.5, 7.4)))
	var cap := _cyl(10.4, 7.0, 0.3, 4)
	_own(_mi("TowerRoof", cap, _mat(Color(0.32, 0.5, 0.42), 0.6, 0.4), Transform3D(Basis(Vector3.UP, PI * 0.25).scaled(Vector3(0.7, 1.0, 0.5)), Vector3(0, 34.1, 89.5))), g)
	for f: Vector3 in [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
		var depth := 3.5 if f.z != 0.0 else 7.0
		var pc := Vector3(0, 25.0, 89.5) + f * (depth + 0.05)
		var bs := Basis.looking_at(-f, Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5)
		_own(_mi("ClockFace", _cyl(3.0, 0.2, -1.0, 32), _mat(Color(0.98, 0.96, 0.88), 0.4, 0.0, 0.5), Transform3D(bs, pc)), g)
		_own(_mi("ClockRim", _cyl(3.3, 0.15, -1.0, 32), m_gold, Transform3D(bs, pc - f * 0.05)), g)
		var hb := Basis.looking_at(-f, Vector3.UP)
		_put("Dark", _bxf(pc + f * 0.15 + hb * Vector3(0, 0.9, 0), Vector3(0.22, 1.8, 0.06), hb))
		_put("Dark", _bxf(pc + f * 0.15 + hb * Vector3(0.75, -0.3, 0), Vector3(1.6, 0.16, 0.06), hb * Basis(Vector3.BACK, 0.5)))
	_windows(Vector3(-4, 0, 93.02), Vector3(4, 0, 93.02), Vector3(0, 0, 1), 14.0, 2, 2.0, 5.0, 1.0)
	# The front doors and the canopy over them.
	_put("WinLit", _bxf(Vector3(0, 2.8, 93.08), Vector3(7.0, 5.6, 0.12)))
	_put("Trim", _bxf(Vector3(0, 2.8, 93.12), Vector3(0.25, 5.6, 0.12)))
	_bx("Canopy", -6, 6, 6.2, 6.8, 93, 98, m_trim, g)
	_label("MERIDEN SPARTANS", Vector3(0, 18.0, 93.12), Vector3(0, 0, 1), 150, Color(0.96, 0.75, 0.25), g)
	_label("HIGH SCHOOL", Vector3(0, 7.6, 98.1), Vector3(0, 0, 1), 70, Color(0.6, 0.06, 0.11), g)
	# The wings round the courtyard (classrooms).
	_bx("WestWing", -71.5, -50, 0, 15, -25, 58, m_brick, g)
	_roof("WestWingRoof", -71.5, -50, -25, 58, 15.6, g)
	_bx("NorthWing", 6.5, 60, 0, 15, -54, -25, m_brick, g)
	_roof("NorthWingRoof", 6.5, 60, -54, -25, 15.6, g)
	_bx("EastWing", 50, 60, 0, 15, -25, 58, m_brick, g)
	_roof("EastWingRoof", 50, 60, -25, 58, 15.6, g)
	for y: float in [3.2, 7.6, 12.0]:
		_windows(Vector3(-49.98, 0, -22), Vector3(-49.98, 0, 56), Vector3(1, 0, 0), y, 14, 2.4, 2.8)
		_windows(Vector3(49.98, 0, -22), Vector3(49.98, 0, 56), Vector3(-1, 0, 0), y, 14, 2.4, 2.8)
		_windows(Vector3(8, 0, -24.98), Vector3(49, 0, -24.98), Vector3(0, 0, 1), y, 8, 2.4, 2.8)
		_windows(Vector3(60.02, 0, -12), Vector3(60.02, 0, 56), Vector3(1, 0, 0), y, 12, 2.4, 2.8)
		_windows(Vector3(-70, 0, 58.02), Vector3(-52, 0, 58.02), Vector3(0, 0, 1), y, 3, 2.4, 2.8)
		_windows(Vector3(51, 0, 58.02), Vector3(59, 0, 58.02), Vector3(0, 0, 1), y, 1, 2.4, 2.8)
	# Roof clutter: air handlers.
	for p: Vector3 in [Vector3(-61, 15.6, 0), Vector3(-60, 15.6, 30), Vector3(30, 15.6, -40), Vector3(55, 15.6, 20), Vector3(-30, 25, -70), Vector3(-5, 25, -100), Vector3(90, 14.4, -50)]:
		_bx("AirHandler", p.x - 2.5, p.x + 2.5, p.y, p.y + 2.4, p.z - 3.5, p.z + 3.5, m_alu, g, "metal")
		_put("Dark", _bxf(p + Vector3(0, 2.45, 0), Vector3(3.6, 0.1, 3.6)))
	# Spartan banners on the courtyard walls (the concept's crimson pennants
	# with the gold helmet), on a gold rod.
	for z: float in [-10.0, 14.0, 38.0]:
		for s: float in [-1.0, 1.0]:
			var x := s * 49.9
			_bp_cutout("bp_spartan_banner", Vector3(x - s * 0.12, 6.4, z), Vector3(-s, 0, 0), 7.6, g)
			_put("Gold", _bxf(Vector3(x - s * 0.2, 14.05, z), Vector3(0.2, 0.2, 4.4)))
	# Banners on the outside walls too: the entrance block and the wings.
	for x: float in [-22.0, 22.0]:
		_bp_cutout("bp_spartan_banner", Vector3(x, 1.6, 86.18), Vector3(0, 0, 1), 6.4, g)
	for z: float in [0.0, 30.0]:
		_bp_cutout("bp_spartan_banner", Vector3(60.18, 5.0, z), Vector3(1, 0, 0), 8.0, g)


# ---------------------------------------------------------------- entrance roof (start)
func _entrance_roof(g0: Node) -> void:
	var g := _group("EntranceRoof", g0)
	var y := 9.0
	# Parapets: the south edge and the back of the sides.
	for s: float in [-1.0, 1.0]:
		_bx("Parapet", s * 7.0 if s > 0.0 else -30.4, 30.4 if s > 0.0 else -7.0, y, y + 1.2, 85.7, 86.4, m_brick, g)
		_bx("ParapetSide", -30.4 if s < 0.0 else 29.7, -29.7 if s < 0.0 else 30.4, y, y + 1.2, 72, 86.4, m_brick, g)
	_put("Trim", _bxf(Vector3(-18.7, y + 1.3, 86.05), Vector3(23.4, 0.2, 0.9)))
	_put("Trim", _bxf(Vector3(18.7, y + 1.3, 86.05), Vector3(23.4, 0.2, 0.9)))
	# The flagpole base (P on it), left of the start.
	var fb := Vector3(-14, y, 70)
	_curb("FlagBase", fb, 0.0, Vector3(6.0, 0.8, 6.0), m_granite, g, 1.4)
	var pole := fb + Vector3(-1.4, 0, 1.4)
	_solid_cyl("FlagPole", 0.3, 26.0, pole + Vector3(0, 13.8, 0), m_alu, g)
	_own(_mi("FlagBall", _sphere(0.6, 10), m_gold, Transform3D(Basis.IDENTITY, pole + Vector3(0, 27.4, 0))), g)
	_put("Crimson", _bxf(pole + Vector3(4.6, 23.6, 0), Vector3(8.6, 5.2, 0.1)))
	for fs: float in [-1.0, 1.0]:
		_bp_cutout("bp_spartan_logo", pole + Vector3(4.6, 21.8, fs * 0.07), Vector3(0, 0, fs), 3.6, g)
	# Bike racks on the right: two long rails toward the access ramp (the
	# learning line: lock one, jump off its end, flip, land on the ramp).
	var rail_mat := _mat(Color(0.2, 0.42, 0.8), 0.35, 0.6)
	for x: float in [5.0, 9.0]:
		var a := Vector3(x, y + 1.3, 77.0)
		var b := Vector3(x, y + 1.3, 59.0)
		_stunt_rail("BikeRack%d" % int(x), "bike_rack_%d" % int(x), "BIKE RACK", [a, b], g, INF, false, rail_mat, 0.12)
		var z := 76.0
		while z > 59.5:
			_put("Steel", _bxf(Vector3(x, y + 0.65, z), Vector3(0.12, 1.3, 0.12)))
			z -= 2.2
	# A couple of parked bikes (scenery against the parapet).
	_put("Dark", _bxf(Vector3(24, y + 0.8, 84.8), Vector3(4.0, 0.12, 0.12)))
	# The broad access ramp down into the courtyard, with handrails.
	_kicker("AccessRamp", Vector3(0, 0, 20), PI, 38.0, 24.0, y, m_paving, g, 0.0, "concrete")
	for s: float in [-1.0, 1.0]:
		var top := Vector3(s * 12.6, y + 1.1, 57.6)
		var bot := Vector3(s * 12.6, 1.1, 20.4)
		_stunt_rail("RampRail%s" % ("E" if s > 0.0 else "W"), "ramp_rail_%s" % ("e" if s > 0.0 else "w"), "RAMP HANDRAIL", [top, bot], g, 0.0, false, m_gold, 0.1)
	# Crimson and gold stripes down the ramp.
	for s: float in [-1.0, 1.0]:
		var c := Vector3(s * 9.5, 4.5 + 0.03, 39.0)
		_put("CrimsonPaint", _bxf(c, Vector3(1.0, 0.04, 39.0), Basis(Vector3.RIGHT, -atan2(9.0, 38.0))))
		_put("GoldPaint", _bxf(c + Vector3(s * 1.2, 0, 0), Vector3(0.5, 0.04, 39.0), Basis(Vector3.RIGHT, -atan2(9.0, 38.0))))
	_label("WELCOME SPARTANS", Vector3(0, 7.2, 57.95), Vector3(0, 0, -1), 90, Color(0.96, 0.75, 0.25), g)


# ---------------------------------------------------------------- courtyard
func _courtyard(g0: Node) -> void:
	var g := _group("Courtyard", g0)
	# Four raised planters, each a launch angled at the fountain (a brick
	# slope onto a deck, the lip toward the fountain rim).
	for th: float in [200.0, 132.0, 48.0, -20.0]:
		var a := deg_to_rad(th)
		var d := -Vector3(cos(a), 0, sin(a))         # toward the fountain
		var lip := FC - d * 22.0
		var L := 8.0
		var T := 6.0
		var at := lip - d * (L + T)
		var yaw := _yaw_to(d)
		_bp_dress(_kicker("Planter%d" % int(th), at, yaw, L, 9.0, 2.2, m_brick, g, T, "concrete"), m_paving, m_brick, 3.0)
		# Flower beds along its sides (solid beds, flowers on top).
		var side := Vector3.UP.cross(d).normalized()
		for s: float in [-1.0, 1.0]:
			var bc := at + d * (L + T) * 0.5 + side * s * 5.4
			_solid_box("FlowerBed", Vector3(1.6, 0.9, L + T - 1.0), Transform3D(Basis(Vector3.UP, yaw), bc + Vector3(0, 0.45, 0)), m_brick_dark, g)
			for k in 7:
				var fp := bc + d * ((float(k) / 6.0 - 0.5) * (L + T - 2.0)) + Vector3(0, 1.05, 0) + side * rng.randf_range(-0.4, 0.4)
				_put("Flower" if k % 2 == 0 else "FlowerR", Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.35, 0.55)), fp))
				_put("Hedge", _bxf(fp + Vector3(0, -0.2, 0), Vector3(1.3, 0.35, 1.6), Basis(Vector3.UP, yaw)))
		_chevrons(at - d * 2.0, d, 2)
	# The concept's painted bands round the fountain: crimson and gold arcs.
	for ring: Array in [[15.4, "CrimsonPaint", 0.7], [16.5, "GoldPaint", 0.35], [19.5, "CrimsonPaint", 0.35]]:
		var rr: float = ring[0]
		var segs := 48
		for i in segs:
			var a0 := TAU * float(i) / float(segs)
			var a1 := TAU * float(i + 1) / float(segs)
			var p0 := FC + Vector3(cos(a0), 0, sin(a0)) * rr
			var p1 := FC + Vector3(cos(a1), 0, sin(a1)) * rr
			_put(String(ring[1]), _bxf((p0 + p1) * 0.5 + Vector3.UP * 0.012, Vector3(float(ring[2]), 0.02, p0.distance_to(p1) + 0.05), Basis.looking_at((p1 - p0).normalized(), Vector3.UP)))
	# Benches round the fountain, pinwheeled: each on the line you leave the
	# rim along (grind the lip, jump: onto a bench rail).
	for psi: float in [8.0, 172.0]:
		var phi := deg_to_rad(psi - 62.8)
		var rp := FC + Vector3(cos(phi), 0, sin(phi)) * RIM_R
		var t := Vector3(-sin(phi), 0, cos(phi))
		var bcen := rp + t * 18.7
		var outv := Vector3.UP.cross(t).normalized()
		if outv.dot(bcen - FC) < 0.0:
			outv = -outv
		var bs := Basis.looking_at(t, Vector3.UP)
		_solid_box("BenchSeat", Vector3(1.6, 1.0, 10.0), Transform3D(bs, bcen + Vector3(0, 0.5, 0)), m_bench_wood, g, "wood")
		_solid_box("BenchBack", Vector3(0.35, 1.0, 10.0), Transform3D(bs, bcen + outv * 0.7 + Vector3(0, 1.5, 0)), m_bench_wood, g, "wood")
		for k: float in [-4.2, 0.0, 4.2]:
			_put("Dark", _bxf(bcen + t * k + Vector3(0, 0.5, 0), Vector3(1.9, 1.0, 0.25), bs))
		_stunt_rail("BenchRail%d" % int(psi), "bench_%d" % int(psi), "BENCH RAIL", [bcen + outv * 0.7 - t * 4.9 + Vector3(0, 2.06, 0), bcen + outv * 0.7 + t * 4.9 + Vector3(0, 2.06, 0)], g, INF, false, m_steel, 0.1)
	# Plain benches along the wing walls, trash cans, a big backpack.
	for z: float in [4.0, 26.0, 48.0]:
		for s: float in [-1.0, 1.0]:
			_bx("WallBench", s * 46.5 - 0.8, s * 46.5 + 0.8, 0, 1.0, z - 4, z + 4, m_bench_wood, g, "wood")
			_solid_cyl("Bin", 0.9, 2.2, Vector3(s * 47.5, 1.1, z + 6.5), m_steel, g)
	# Trees in grates, lamp posts.
	for p: Vector3 in [Vector3(-44, 0, 53), Vector3(44, 0, 53), Vector3(-44, 0, -19), Vector3(22, 0, -20)]:
		_tree(p, rng.randf_range(12, 15), true, g)
		_put("Dark", _bxf(p + Vector3(0, 0.02, 0), Vector3(4.0, 0.04, 4.0)))
	for p: Vector3 in [Vector3(-46, 0, 18), Vector3(46, 0, 15), Vector3(-30, 0, 54), Vector3(30, 0, 54)]:
		_solid_cyl("LampPost", 0.25, 9.0, p + Vector3(0, 4.5, 0), m_dark, g)
		_own(_mi("Lamp", _sphere(0.9, 10), _mat(Color(1.0, 0.86, 0.6), 0.3, 0.0, 2.5), Transform3D(Basis.IDENTITY, p + Vector3(0, 9.4, 0))), g)
		_light("LampLight", p + Vector3(0, 8.6, 0), Color(1.0, 0.82, 0.55), 1.4, 22.0, g)
	# The gym's front: SPARTAN GYM and a helmet crest over the doors.
	_label("SPARTAN GYM", Vector3(-5, 12.0, -24.85), Vector3(0, 0, 1), 130, Color(0.96, 0.75, 0.25), g)
	_helmet(Vector3(-5, 18.5, -24.6), 3.0, Vector3(0, 0, 1), g)
	for s: float in [-1.0, 1.0]:
		var hinge := Vector3(-12.0 if s < 0.0 else 2.0, 4.5, -24.85)
		_put("Crimson", _bxf(hinge + Vector3(s * 3.5, 0, 0), Vector3(6.8, 8.8, 0.18)))
		_put("WinLit", _bxf(hinge + Vector3(s * 3.5, 1.5, 0.1), Vector3(2.4, 3.0, 0.08)))
	_put("Trim", _bxf(Vector3(-5, 9.2, -24.9), Vector3(14.8, 0.5, 0.3)))
	_recovery("RecoverCourtyard", Vector3(-30, 0, -1), -PI * 0.5, g)


## A Spartan helmet crest (fictional): a gold dome, cheek guards, a crimson
## crest along the top. Facing f.
func _helmet(c: Vector3, s: float, f: Vector3, g: Node) -> void:
	var b := Basis.looking_at(-f, Vector3.UP)
	_own(_mi("HelmetDome", _sphere(s, 18), m_gold, Transform3D(b.scaled(Vector3(1.0, 1.08, 0.9)), c)), g)
	for k: float in [-1.0, 1.0]:
		_own(_mi("HelmetCheek", _box(Vector3(s * 0.38, s * 1.15, s * 0.5)), m_gold, Transform3D(b * Basis(Vector3.FORWARD, k * 0.12), c + b * Vector3(k * s * 0.6, -s * 0.78, s * 0.42))), g)
	_collider("HelmetBody", c + b * Vector3(0, -s * 0.2, s * 0.45), Vector3(s * 2.2, s * 2.6, s * 0.9), g, b)
	_put("Dark", _bxf(c + b * Vector3(0, -s * 0.22, s * 0.86), Vector3(s * 1.1, s * 0.22, s * 0.1), b))
	_put("Dark", _bxf(c + b * Vector3(0, -s * 0.62, s * 0.8), Vector3(s * 0.26, s * 0.8, s * 0.1), b))
	_own(_mi("HelmetCrest", _cyl(s * 1.3, s * 0.32, -1.0, 24), m_crimson, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5).scaled(Vector3(1.0, 1.0, 0.7)), c + Vector3.UP * s * 0.75)), g)
	_own(_mi("HelmetCrestBase", _box(Vector3(s * 1.8, s * 0.2, s * 0.4)), m_gold, Transform3D(b, c + Vector3.UP * s * 1.0)), g)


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
		# The outer slope up to the rim (a mound you can roll over) and the
		# rim's flat top, then the bowl down to the basin floor.
		_hull_body("Rim%d" % i, PackedVector3Array([d0 * 13.5, d1 * 13.5, d0 * 10.0 + up * 2.0, d1 * 10.0 + up * 2.0, d0 * 9.2 + up * 2.0, d1 * 9.2 + up * 2.0, d0 * 9.2, d1 * 9.2]), Transform3D(Basis.IDENTITY, FC), m_granite, g, "concrete")
		_hull_body("Bowl%d" % i, PackedVector3Array([d0 * 9.2 + up * 2.0, d1 * 9.2 + up * 2.0, d0 * 9.2, d1 * 9.2, d0 * 5.5, d1 * 5.5]), Transform3D(Basis.IDENTITY, FC), m_basin, g, "tile")
	_own(_mi("BasinFloor", _cyl(5.6, 0.04, -1.0, 32), m_basin, Transform3D(Basis.IDENTITY, FC + Vector3(0, 0.02, 0))), g)
	# The lip (Y): round the rim.
	_ring_lip("FountainLip", "fountain", "FOUNTAIN LIP", FC + Vector3(0, RIM_Y, 0), RIM_R, 40, g)
	_tube("RimCoping", _circle_pts(FC + Vector3(0, RIM_Y, 0), RIM_R, 40), 0.12, m_gold, g)
	# The (dry) centre: a column, a dish, a gold finial.
	_solid_cyl("Column", 1.4, 3.2, FC + Vector3(0, 1.6, 0), m_granite, g)
	_solid_cyl("Dish", 2.5, 0.6, FC + Vector3(0, 3.5, 0), m_granite, g, 2.8)
	_own(_mi("Finial", _sphere(0.8, 12), m_gold, Transform3D(Basis.IDENTITY, FC + Vector3(0, 4.5, 0))), g)
	# Leaves and a paper or two in the dry basin.
	for i in 18:
		var a := rng.randf() * TAU
		var r := rng.randf_range(1.8, 5.2)
		_put("GoldPaint" if i % 3 else "CrimsonPaint", _bxf(FC + Vector3(cos(a) * r, 0.05, sin(a) * r), Vector3(0.5, 0.02, 0.35), Basis(Vector3.UP, rng.randf() * TAU)))


func _circle_pts(c: Vector3, r: float, n: int) -> Array:
	var out: Array = []
	for i in n + 1:
		var a := TAU * float(i) / float(n)
		out.append(c + Vector3(cos(a) * r, 0, sin(a) * r))
	return out


# ---------------------------------------------------------------- the Spartan statue
## On the courtyard's east side, facing west. A narrow ramp from the south
## up onto its pedestal (the precision route); the spear, held low across
## the pedestal, is a rail down off it.
func _statue(g0: Node) -> void:
	var g := _group("Statue", g0)
	var ped_y := 5.0
	_bx("Pedestal", 35, 45, 0, ped_y, -3, 11, m_granite, g)
	_put("Trim", _bxf(Vector3(40, ped_y + 0.15, 4), Vector3(10.6, 0.3, 14.6)))
	_label("SPARTA", Vector3(34.95, 2.8, 4), Vector3(-1, 0, 0), 120, Color(0.96, 0.75, 0.25), g)
	_kicker("StatueRamp", Vector3(37, 0, 28), 0.0, 17.0, 3.6, ped_y, m_granite, g, 0.0, "concrete")
	_chevrons(Vector3(37, 0, 30), Vector3(0, 0, -1), 2)
	# The figure (bronze) on its plinth, x 40..45, facing west: greaves,
	# a pleated skirt, a breastplate, a crimson cape, a crested helmet, the
	# shield on the left arm (south), the spear in the right hand (north).
	var b := m_bronze
	var y0 := ped_y + 1.0
	_bx("Plinth", 40.3, 44.7, ped_y, y0, 1.0, 7.0, m_granite, g)
	_collider("StatueBody", Vector3(42.6, y0 + 6.4, 4.0), Vector3(2.8, 12.8, 4.6), g)
	for s: float in [-1.0, 1.0]:
		_limb(Vector3(42.7, y0, 4 + s * 0.95), Vector3(42.6, y0 + 5.2, 4 + s * 0.8), 0.55, b, g)
		_own(_mi("Greave", _cyl(0.68, 2.4, 0.6, 12), m_gold, Transform3D(Basis.IDENTITY, Vector3(42.65, y0 + 1.5, 4 + s * 0.93))), g)
		_own(_mi("Sandal", _box(Vector3(1.6, 0.4, 0.9)), b, Transform3D(Basis.IDENTITY, Vector3(42.3, y0 + 0.2, 4 + s * 0.95))), g)
	_own(_mi("Skirt", _cyl(1.65, 1.8, 1.3, 16), b, Transform3D(Basis.from_scale(Vector3(0.8, 1, 1)), Vector3(42.6, y0 + 5.6, 4))), g)
	for k in 10:
		var a := TAU * float(k) / 10.0
		_own(_mi("Pleat", _box(Vector3(0.3, 1.9, 0.5)), m_gold, Transform3D(Basis(Vector3.UP, -a), Vector3(42.6 + cos(a) * 1.3, y0 + 5.4, 4 + sin(a) * 1.62))), g)
	_own(_mi("Torso", _cyl(1.3, 4.0, 1.85, 16), b, Transform3D(Basis.from_scale(Vector3(0.72, 1, 1)), Vector3(42.6, y0 + 8.5, 4))), g)
	_own(_mi("Chest", _sphere(1.5, 14), b, Transform3D(Basis.from_scale(Vector3(0.65, 0.7, 1.0)), Vector3(42.35, y0 + 9.4, 4))), g)
	_own(_mi("Belt", _cyl(1.36, 0.45, -1.0, 16), m_gold, Transform3D(Basis.from_scale(Vector3(0.74, 1, 1)), Vector3(42.6, y0 + 6.6, 4))), g)
	_own(_mi("Cape", _box(Vector3(0.25, 7.6, 3.8)), m_crimson, Transform3D(Basis(Vector3.BACK, -0.12), Vector3(43.9, y0 + 6.8, 4))), g)
	for s: float in [-1.0, 1.0]:
		_own(_mi("Shoulder", _sphere(0.85, 12), b, Transform3D(Basis.IDENTITY, Vector3(42.6, y0 + 10.3, 4 + s * 1.95))), g)
	_own(_mi("Neck", _cyl(0.5, 0.8, -1.0, 10), b, Transform3D(Basis.IDENTITY, Vector3(42.6, y0 + 10.8, 4))), g)
	_own(_mi("Head", _sphere(0.95, 14), b, Transform3D(Basis.IDENTITY, Vector3(42.55, y0 + 11.7, 4))), g)
	_own(_mi("Helmet", _sphere(1.1, 16), b, Transform3D(Basis.from_scale(Vector3(1.05, 1.0, 0.98)), Vector3(42.6, y0 + 11.95, 4))), g)
	for s: float in [-1.0, 1.0]:
		_own(_mi("Cheek", _box(Vector3(1.0, 1.4, 0.25)), b, Transform3D(Basis(Vector3.BACK, 0.15), Vector3(41.9, y0 + 11.2, 4 + s * 0.78))), g)
	_own(_mi("Crest", _cyl(1.55, 0.4, -1.0, 20), m_crimson, Transform3D(Basis(Vector3.RIGHT, PI * 0.5).scaled(Vector3(1.0, 1.0, 0.8)), Vector3(42.75, y0 + 12.7, 4))), g)
	_own(_mi("CrestBase", _box(Vector3(2.4, 0.3, 0.5)), m_gold, Transform3D(Basis.IDENTITY, Vector3(42.7, y0 + 12.95, 4))), g)
	# The left arm and the shield (high above the pedestal lane).
	var ls := Vector3(42.6, y0 + 10.2, 5.9)
	var le := Vector3(41.9, y0 + 8.0, 6.5)
	var lh := Vector3(41.4, y0 + 7.8, 6.6)
	_limb(ls, le, 0.45, b, g)
	_limb(le, lh, 0.4, b, g)
	var shc := Vector3(41.15, y0 + 8.0, 6.9)
	var shb := Basis(Vector3.BACK, PI * 0.5)
	_own(_mi("Shield", _cyl(2.6, 0.4, -1.0, 28), b, Transform3D(shb, shc)), g)
	_own(_mi("ShieldRim", _cyl(2.85, 0.3, -1.0, 28), m_gold, Transform3D(shb, shc + Vector3(0.12, 0, 0))), g)
	for s: float in [-1.0, 1.0]:
		_own(_mi("Lambda", _box(Vector3(0.12, 3.2, 0.5)), m_gold, Transform3D(Basis(Vector3.RIGHT, -s * 0.42), shc + Vector3(-0.25, 0, s * 0.62))), g)
	var shield_body := StaticBody3D.new()
	shield_body.name = "ShieldBody"
	var shs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 2.7
	cyl.height = 0.5
	shs.shape = cyl
	shs.transform = Transform3D(shb, shc)
	shield_body.add_child(shs)
	_own(shield_body, g)
	# The right arm and the spear: held low (north side), slanting down over
	# the pedestal lane and out over the courtyard. Its shaft is the rail.
	var hand := Vector3(41.0, ped_y + 7.0, 1.2)
	var butt := Vector3(24.0, 5.0, -6.0)
	var dir := (butt - hand).normalized()
	var rs := Vector3(42.6, y0 + 10.2, 2.1)
	var re := Vector3(42.4, y0 + 7.6, 1.5)
	_limb(rs, re, 0.45, b, g)
	_limb(re, hand, 0.4, b, g)
	_own(_mi("Fist", _sphere(0.5, 10), b, Transform3D(Basis.IDENTITY, hand)), g)
	var r0 := hand + dir * 1.2
	_stunt_rail("SpearRail", "spear", "SPARTAN SPEAR", [r0, butt], g, INF, false, m_bronze, 0.16)
	_tube("SpearGrip", [hand, r0], 0.16, m_bronze, g)
	var tip := hand - dir * 7.0
	_tube("SpearBack", [hand, tip], 0.16, m_bronze, g)
	_own(_mi("SpearHead", _cyl(0.55, 2.2, 0.05, 8), m_gold, Transform3D(Basis(Quaternion(Vector3.UP, -dir)), tip - dir * 1.0)), g)


# ---------------------------------------------------------------- the gym
## Interior x -70..5, z -120..-26.5, 24 high. The stage on the north end,
## the court across the middle, the bleachers along the south wall either
## side of the double doors' west, the corridor door in the east wall.
func _gym(g0: Node) -> void:
	var g := _group("Gym", g0)
	var H := 24.0
	_wall("GymW", -71.5, -70, 0, H, -121.5, -25, Vector3(1, 0, 0), "GymPaint", g)
	_wall("GymN", -71.5, 6.5, 0, H, -121.5, -120, Vector3(0, 0, 1), "GymPaint", g)
	_wall("GymE1", 5, 6.5, 0, H, -121.5, -68, Vector3(-1, 0, 0), "GymPaint", g)
	_wall("GymE2", 5, 6.5, 0, H, -56, -25, Vector3(-1, 0, 0), "GymPaint", g)
	_wall("GymE3", 5, 6.5, 10, H, -68, -56, Vector3(-1, 0, 0), "GymPaint", g)
	_wall("GymS1", -71.5, -12, 0, H, -26.5, -25, Vector3(0, 0, -1), "GymPaint", g)
	_wall("GymS2", 2, 6.5, 0, H, -26.5, -25, Vector3(0, 0, -1), "GymPaint", g)
	_wall("GymS3", -12, 2, 9, H, -26.5, -25, Vector3(0, 0, -1), "GymPaint", g)
	_roof("GymRoof", -71.5, 6.5, -121.5, -25, H + 1.0, g)
	_put("GymPaint", _bxf(Vector3(-32.5, H + 0.37, -73.25), Vector3(75, 0.05, 93.5)))
	# A crimson band round the walls, clerestory windows above it.
	_put("CrimsonPaint", _bxf(Vector3(-69.9, 9.5, -73), Vector3(0.06, 1.4, 93)))
	_put("CrimsonPaint", _bxf(Vector3(-32.5, 9.5, -119.9), Vector3(75, 1.4, 0.06)))
	_put("CrimsonPaint", _bxf(Vector3(4.9, 9.5, -95), Vector3(0.06, 1.4, 50)))
	_put("CrimsonPaint", _bxf(Vector3(4.9, 11.0, -40), Vector3(0.06, 1.4, 27)))
	for y: float in [18.5]:
		_windows(Vector3(-69.95, 0, -118), Vector3(-69.95, 0, -30), Vector3(1, 0, 0), y, 9, 3.4, 4.0, 1.0)
		_windows(Vector3(-71.55, 0, -118), Vector3(-71.55, 0, -30), Vector3(-1, 0, 0), y, 9, 3.4, 4.0, 0.9)
		_windows(Vector3(4.95, 0, -118), Vector3(4.95, 0, -78), Vector3(-1, 0, 0), y, 4, 3.4, 4.0, 1.0)
		_windows(Vector3(-68, 0, -119.95), Vector3(3, 0, -119.95), Vector3(0, 0, 1), y, 7, 3.4, 4.0, 1.0)
		_windows(Vector3(6.55, 0, -118), Vector3(6.55, 0, -78), Vector3(1, 0, 0), y, 4, 3.4, 4.0, 0.9)
		_windows(Vector3(-68, 0, -121.55), Vector3(3, 0, -121.55), Vector3(0, 0, -1), y, 7, 3.4, 4.0, 0.9)
	# Warm lights: lamp panels under the roof and a grid of omni lights.
	for x: float in [-58.0, -40.0, -22.0, -4.0]:
		for z: float in [-108.0, -86.0, -64.0, -42.0]:
			_put("LampPanel", _bxf(Vector3(x, H - 1.2, z), Vector3(4.0, 0.3, 2.0)))
			_put("Steel", _bxf(Vector3(x, H - 0.6, z), Vector3(0.1, 1.0, 0.1)))
	for p: Vector3 in [Vector3(-52, 19, -96), Vector3(-12, 19, -96), Vector3(-52, 19, -52), Vector3(-12, 19, -52), Vector3(-32, 17, -74)]:
		_light("GymLight", p, Color(1.0, 0.84, 0.62), 2.6, 46.0, g)
	# Steel roof trusses.
	var x := -66.0
	while x < 4.0:
		_put("Steel", _bxf(Vector3(x, H - 1.0, -73), Vector3(0.6, 1.2, 94)))
		x += 12.0
	_court(g)
	_stage(g)
	_gym_bleachers(g)
	# The roll-out hoop (west end, C on its rim) and its marked takeoff.
	_bx("HoopTowerBase", -70, -63, 0, 2.0, -77.5, -70.5, m_mat_blue, g)
	_bx("HoopPost", -67.2, -65.8, 2.0, 15.0, -74.7, -73.3, m_steel, g, "metal")
	_bx("HoopArm", -66.5, -60.4, 13.8, 14.8, -74.6, -73.4, m_steel, g, "metal")
	_hoop("WestHoop", "hoop_west", "HOOP RIM", Vector3(-58.6, 10.8, -74), Vector3(1, 0, 0), g)
	_bp_kicker("HoopTakeoff", Vector3(-35, 0, -74), PI * 0.5, 9.0, 6.0, 2.5, g, 0.0, "wood")
	_chevrons(Vector3(-32, 0, -74), Vector3(-1, 0, 0), 3, "CrimsonPaint")
	# The east hoop, on a wall frame over the court's end.
	_bx("EastHoopFrame", -1.8, 5, 13.6, 14.6, -74.6, -73.4, m_steel, g, "metal")
	_hoop("EastHoop", "hoop_east", "HOOP RIM", Vector3(-3.6, 10.8, -74), Vector3(-1, 0, 0), g)
	# The volleyball net across the court: its reinforced top line is the
	# designated rail (the netting is scenery, you can drive under it).
	var nx := -24.0
	for z: float in [-95.0, -53.0]:
		_solid_cyl("NetPost", 0.35, 6.0, Vector3(nx, 3.0, z), m_steel, g)
	var net := _shader("res://shaders/net.gdshader", {"color": Color(0.95, 0.95, 0.92), "cell": 0.5, "cord": 0.1})
	_own(_mi("Net", _box(Vector3(0.05, 2.0, 41.0)), net, Transform3D(Basis.IDENTITY, Vector3(nx, 3.4, -74))), g)
	_put("White", _bxf(Vector3(nx, 4.42, -74), Vector3(0.12, 0.25, 41.4)))
	_put("White", _bxf(Vector3(nx, 2.45, -74), Vector3(0.1, 0.1, 41.4)))
	_stunt_rail("NetRail", "volley_net", "VOLLEYBALL NET", [Vector3(nx, 4.65, -94.4), Vector3(nx, 4.65, -53.6)], g, INF, false, m_gold, 0.1)
	# A gym-mat quarter pipe against the west wall (a folded blue mat).
	var qp := _quarter_pipe("MatPipe", Vector3(-63, 0, -91), PI * 0.5, 5.0, 18.0, m_mat_blue, g, 80.0, 1.5, "wood")
	_lip("MatLip", "mat_lip", "GYM MAT LIP", qp[1], qp[2], qp[3], g)
	for k in 5:
		_put("Dark", _bxf(Vector3(-63.6 - float(k) * 1.1, 0.25 + float(k) * float(k) * 0.18, -91), Vector3(0.08, 0.08, 18.05)))
	# Scoreboard and championship banners.
	# (Over the double doors, facing the court.)
	_bx("Scoreboard", -19, 9, 13.0, 19.0, -27.1, -26.5, m_dark, g)
	_label("HOME  48", Vector3(-11, 16.0, -27.15), Vector3(0, 0, -1), 130, Color(1.0, 0.35, 0.2), g)
	_label("GUEST 45", Vector3(2, 16.0, -27.15), Vector3(0, 0, -1), 130, Color(1.0, 0.8, 0.25), g)
	_label("SPARTANS", Vector3(-5, 14.0, -27.15), Vector3(0, 0, -1), 70, Color(0.95, 0.95, 0.9), g)
	for z: float in [-112.0, -100.0, -66.0, -56.0, -46.0, -36.0]:
		_bp_cutout("bp_spartan_banner", Vector3(-69.85, 9.6, z), Vector3(1, 0, 0), 7.4, g)
	for bxv: float in [-60.0, -46.0, -18.0, -4.0]:
		_bp_cutout("bp_spartan_banner", Vector3(bxv, 13.0, -119.85), Vector3(0, 0, 1), 7.0, g)
	# The centre circle's helmet, the stage backdrop's.
	var logo_q := QuadMesh.new()
	logo_q.size = Vector2(8.0, 8.0)
	var lg := _mi("CourtLogo", logo_q, _bp_sprite_mat("bp_spartan_logo"), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(-33, 0.035, -74)))
	lg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(lg, g)
	_bp_cutout("bp_spartan_logo", Vector3(-39, 7.0, -119.2), Vector3(0, 0, 1), 9.0, g, false, 0.25)
	_audio_zone("GymEcho", Vector3(-32, 10, -73), Vector3(74, 22, 94), ["echo"], g)
	_recovery("RecoverGym", Vector3(-12, 0, -64), PI * 0.5, g)


func _court(g: Node) -> void:
	# Lines: the boundary, the centre line and circle, the keys (crimson).
	var x0 := -64.0
	var x1 := -2.0
	var z0 := -92.0
	var z1 := -56.0
	var y := 0.02
	for z: float in [z0, z1]:
		_put("Line", _bxf(Vector3((x0 + x1) * 0.5, y, z), Vector3(x1 - x0, 0.02, 0.25)))
	for xx: float in [x0, x1, (x0 + x1) * 0.5]:
		_put("Line", _bxf(Vector3(xx, y, (z0 + z1) * 0.5), Vector3(0.25, 0.02, z1 - z0)))
	var cx := (x0 + x1) * 0.5
	for i in 24:
		var a := TAU * float(i) / 24.0
		_put("Line", _bxf(Vector3(cx + cos(a) * 5.5, y, -74 + sin(a) * 5.5), Vector3(0.25, 0.02, 1.5), Basis(Vector3.UP, -a)))
	_put("CrimsonPaint", _bxf(Vector3(cx, y - 0.005, -74), Vector3(9.0, 0.02, 9.0), Basis(Vector3.UP, PI * 0.25)))
	for s: float in [-1.0, 1.0]:
		var kx := x0 + 7.0 if s < 0.0 else x1 - 7.0
		_put("CrimsonPaint", _bxf(Vector3(kx, y - 0.005, -74), Vector3(14.0, 0.02, 9.0)))
		for i in 13:
			var a := PI * 0.5 + PI * float(i) / 12.0
			var px := (x0 if s < 0.0 else x1) - s * cos(a) * 17.0
			_put("Line", _bxf(Vector3(px, y, -74 + sin(a) * 15.0), Vector3(0.25, 0.02, 2.6), Basis(Vector3.UP, -a * s)))


func _stage(g: Node) -> void:
	var sy := 4.5
	_bx("Stage", -62, -16, 0, sy, -120, -104, m_wood_floor, g, "wood")
	_put("Dark", _bxf(Vector3(-39, sy * 0.5, -103.95), Vector3(46, sy, 0.08)))
	_put("Gold", _bxf(Vector3(-39, sy - 0.2, -103.9), Vector3(46.2, 0.3, 0.12)))
	# The ramped edge up from the court, and the side descent down the east
	# wing back to the court.
	_kicker("StageRamp", Vector3(-37, 0, -88), 0.0, 16.0, 14.0, sy, m_wood_floor, g, 0.0, "wood")
	_kicker("StageDescent", Vector3(-10, 0, -92), 0.0, 18.0, 12.0, sy, m_wood_floor, g, 10.0, "wood")
	# The proscenium: pillars at the ends, a header, crimson curtains drawn
	# open (bunched at the sides), a valance, and the high curtain rod rail.
	var curtain := _mat(Color(0.52, 0.04, 0.09), 0.9)
	for xx: float in [-63.5, -17.5]:
		_bx("Proscenium", xx - 1.5, xx + 1.5, 0, 22, -105.5, -103.5, m_trim, g)
	_bx("ProscHeader", -65, -16, 18.5, 22, -105.5, -103.5, m_trim, g)
	_put("Gold", _bxf(Vector3(-39, 18.3, -103.4), Vector3(52, 0.5, 0.2)))
	for xx: float in [-60.0, -18.0]:
		_bx("CurtainLeg", xx - 2.0, xx + 2.0, sy, 18.5, -111, -107, curtain, g)
	_bx("Valance", -62, -16, 15.0, 18.5, -108.5, -107.8, curtain, g)
	_bx("Backdrop", -62, -16, sy, 18, -120, -119.3, curtain, g)
	_stunt_rail("CurtainRod", "curtain_rod", "CURTAIN ROD", [Vector3(-57.5, 10.5, -111.5), Vector3(-20.5, 10.5, -111.5)], g, INF, false, m_gold, 0.12)
	for xx: float in [-50.0, -39.0, -28.0]:
		_put("Steel", _bxf(Vector3(xx, 13.0, -111.5), Vector3(0.1, 4.8, 0.1)))
	_light("StageLight", Vector3(-39, 14, -100), Color(1.0, 0.8, 0.55), 2.4, 30.0, g)
	# Footlights.
	for i in 12:
		_put("LampPanel", _bxf(Vector3(-60 + float(i) * 4.0, sy + 0.15, -104.6), Vector3(1.2, 0.3, 0.4)))


func _gym_bleachers(g: Node) -> void:
	# x -66..-18, front z -48 (floor) up to the top row at z -34 (y 9), a 2 m
	# top row, then a gap to the wall (laptop 2 under there).
	_bleachers("GymBleachers", -66, -18, -48, -34, 9.0, 18, 2.0, false, "wood", g)
	# Handrails down the aisles.
	for xx: float in [-60.0, -40.0, -24.0]:
		var top := Vector3(xx, 9.0 + 1.0, -34.3)
		var bot := Vector3(xx, 1.0 + 9.0 * 0.5 / 14.0, -47.5)
		_stunt_rail("BleacherRail%d" % int(-xx), "gym_rail_%d" % int(-xx), "BLEACHER HANDRAIL", [top, bot], g, INF, false, m_alu, 0.09)
		_rail_posts([top, bot], 2.2, func(p: Vector3) -> float: return 9.0 * (p.z + 48.0) / 14.0, "AluPost", 0.07)
		_put("CrimsonPaint", _bxf(Vector3(xx, 4.55, -41.0), Vector3(1.4, 0.03, 16.6), Basis(Vector3.RIGHT, -atan2(9.0, 14.0))))
	# The side hoop over the bleachers (on the south wall): the bleacher
	# launch flies up into its rim.
	_bx("SideHoopBracket", -51.0, -49.0, 13.3, 14.0, -27.6, -26.5, m_steel, g, "metal")
	_hoop("SideHoop", "hoop_side", "SIDE HOOP RIM", Vector3(-50, 12.3, -29.4), Vector3(0, 0, -1), g)
	# Solid frame posts under the top row (and the space below it is open).
	for xx: float in [-62.0, -50.0, -38.0, -26.0]:
		_bx("BleacherFrame", xx - 0.25, xx + 0.25, 0, 8.4, -32.6, -32.1, m_steel, g, "metal")


## Bleachers rising toward +z: the front edge at z0 (y 0) up to the top row
## at z1 (height h), x0..x1, then a flat top row `top` deep. Collision is a
## slab through the step nosings (you roll up them like stairs); the steps
## are drawn. `solid` fills under them down to the ground.
func _bleachers(nm: String, x0: float, x1: float, z0: float, z1: float, h: float, rows: int, top: float, solid: bool, surface: String, g: Node) -> void:
	var sb := StaticBody3D.new()
	sb.name = nm
	sb.set_meta("surface", surface)
	var pts := PackedVector3Array()
	var th := 0.6
	for xx: float in [x0, x1]:
		pts.append(Vector3(xx, 0, z0))
		pts.append(Vector3(xx, h, z1))
		if solid:
			pts.append(Vector3(xx, 0, z1))
		else:
			pts.append(Vector3(xx, h - th, z1))
			pts.append(Vector3(xx, 0, z0 + th * (z1 - z0) / h))
	var cs := CollisionShape3D.new()
	var shape := ConvexPolygonShape3D.new()
	shape.points = pts
	cs.shape = shape
	sb.add_child(cs)
	_own(sb, g)
	_bx(nm + "Top", x0, x1, h - (h if solid else 0.4), h, z1, z1 + top, m_steel if not solid else m_paving, g, surface)
	var rise := h / float(rows)
	var tread := (z1 - z0) / float(rows)
	var w := x1 - x0
	var cx := (x0 + x1) * 0.5
	for k in rows:
		var zk := z0 + tread * float(k + 1)
		var yk := rise * float(k + 1)
		if k == rows - 1:
			break
		if solid:
			_put("Concrete", _bxf(Vector3(cx, yk * 0.5 - 0.02, zk + tread * 0.5), Vector3(w, yk - 0.04, tread)))
			# The seat plank at the nosing (red: the concept's stands).
			_put("SeatRed", _bxf(Vector3(cx, yk - 0.08, zk + tread * 0.35), Vector3(w - 0.2, 0.16, tread * 0.6)))
		else:
			_put("Plank", _bxf(Vector3(cx, yk - 0.12, zk + tread * 0.5), Vector3(w, 0.24, tread)))
			_put("Steel", _bxf(Vector3(cx, yk - rise * 0.5, zk + 0.05), Vector3(w, rise, 0.08)))
	if not solid:
		# Legs under the slab (solid: you can drive under there).
		var lz := z0 + (z1 - z0) * 0.55
		var lh := h * (lz - z0) / (z1 - z0) - 0.6
		var xx := x0 + 0.4
		while xx < x1:
			_bx(nm + "Leg", xx - 0.12, xx + 0.12, 0, lh, lz - 0.12, lz + 0.12, m_steel, g, "metal")
			xx += 8.0
	# The grindable side edges of the slope.
	for xx: float in [x0, x1]:
		_edge(Vector3(xx, 0.05, z0 + 0.3), Vector3(xx, h, z1), Transform3D.IDENTITY, "BLEACHER EDGE", g)


## A basketball hoop: a backboard behind the rim (toward -facing), the rim
## (an orange ring you grind with Y) and a net.
func _hoop(nm: String, lip_id: String, display: String, rim: Vector3, facing: Vector3, g: Node) -> void:
	var f := Vector3(facing.x, 0, facing.z).normalized()
	var board_c := rim - f * 1.7 + Vector3(0, 1.6, 0)
	var bb := Basis.looking_at(f, Vector3.UP)
	_solid_box(nm + "Board", Vector3(6.0, 3.6, 0.25), Transform3D(bb, board_c), _mat(Color(0.96, 0.97, 0.98, 0.85), 0.1, 0.1), g, "metal")
	_put("Crimson", _bxf(board_c + f * 0.14 + Vector3(0, -0.7, 0), Vector3(2.2, 0.15, 0.04), bb))
	_put("Crimson", _bxf(board_c + f * 0.14 + Vector3(0, -0.05, 0), Vector3(2.2, 0.15, 0.04), bb))
	_put("Crimson", _bxf(board_c + f * 0.14 + Vector3(-1.05, -0.38, 0), Vector3(0.15, 0.8, 0.04), bb))
	_put("Crimson", _bxf(board_c + f * 0.14 + Vector3(1.05, -0.38, 0), Vector3(0.15, 0.8, 0.04), bb))
	_put("Crimson", _bxf(board_c - f * 0.14, Vector3(6.2, 3.8, 0.04), bb))
	_put("Steel", _bxf(rim - f * 0.85, Vector3(0.3, 0.2, 1.4), bb))
	var torus := TorusMesh.new()
	torus.inner_radius = 1.08
	torus.outer_radius = 1.3
	_own(_mi(nm + "Rim", torus, _mat(Color(1.0, 0.42, 0.08), 0.4, 0.5), Transform3D(Basis.IDENTITY, rim)), g)
	var net := _shader("res://shaders/net.gdshader", {"color": Color(0.98, 0.98, 0.96), "cell": 0.3, "cord": 0.14})
	_own(_mi(nm + "Net", _cyl(0.8, 1.6, 1.15, 16), net, Transform3D(Basis.IDENTITY, rim + Vector3(0, -0.8, 0))), g)
	_ring_lip(nm + "Lip", lip_id, display, rim + Vector3(0, 0.08, 0), 1.2, 16, g)


# ---------------------------------------------------------------- the locker corridor
## x 6.5..60, z -70..-54, 10 high (tile floor): locker banks along both
## walls, their tops one continuous rail each side; an open locker with
## laptop 1; the trophy case.
func _locker_hall(g0: Node) -> void:
	var g := _group("LockerHall", g0)
	_wall("HallN", 6.5, 60, 0, 11, -71.5, -70, Vector3(0, 0, 1), "HallPaint", g)
	_put("HallPaint", _bxf(Vector3(33.25, 5.0, -54.03), Vector3(53.5, 10, 0.05)))
	_put("HallPaint", _bxf(Vector3(33.25, 9.97, -62.75), Vector3(53.5, 0.05, 17.5)))
	_bx("HallCeiling", 6.5, 60, 10, 11.2, -71.9, -54, m_concrete, g)
	_put("CrimsonPaint", _bxf(Vector3(33.25, 7.4, -69.95), Vector3(53.5, 0.6, 0.06)))
	_put("CrimsonPaint", _bxf(Vector3(33.25, 7.4, -54.05), Vector3(53.5, 0.6, 0.06)))
	# Locker banks: 2.2 deep, 6.5 tall.
	var ly := 6.5
	var x0 := 8.0
	var x1 := 58.5
	# North bank, with the open locker at x 30..36 (a recess 3.6 high).
	_bx("LockersN1", x0, 30, 0, ly, -70, -67.8, m_steel, g, "metal")
	_bx("LockersN2", 36, x1, 0, ly, -70, -67.8, m_steel, g, "metal")
	_bx("LockersN3", 30, 36, 3.6, ly, -70, -67.8, m_steel, g, "metal")
	# (Only 1.4 deep: a car can't get wedged in it nose first.)
	_bx("LockerBack", 30, 36, 0, 3.6, -70, -69.2, m_steel, g, "metal")
	_put("Dark", _bxf(Vector3(33, 1.8, -69.17), Vector3(6, 3.6, 0.06)))
	# Its door, swung open flat against the next lockers.
	_put("LockerGold", _bxf(Vector3(37.0, 1.9, -67.62), Vector3(2.0, 3.4, 0.08)))
	_light("LockerGlow", Vector3(33, 2.6, -68.6), Color(1.0, 0.85, 0.55), 1.2, 5.0, g)
	# South bank, with the trophy case at x 20..28.
	_bx("LockersS1", x0, 20, 0, ly, -56.2, -54, m_steel, g, "metal")
	_bx("LockersS2", 28, x1, 0, ly, -56.2, -54, m_steel, g, "metal")
	_bx("TrophyBase", 20, 28, 0, 1.0, -56.2, -54, _mat(Color(0.36, 0.22, 0.12), 0.6), g, "wood")
	_bx("TrophyTop", 20, 28, 5.5, ly, -56.2, -54, _mat(Color(0.36, 0.22, 0.12), 0.6), g, "wood")
	_bx("TrophyBack", 20, 28, 1.0, 5.5, -54.6, -54, _mat(Color(0.5, 0.06, 0.1), 0.9), g)
	var tq := QuadMesh.new()
	tq.size = Vector2(8.0, 4.5)
	_own(_mi("TrophyArt", tq, _bp_mat("bp_trophy_case", Color.WHITE, 0.0, 0.4, 0.0, true, 0.3), Transform3D(Basis.looking_at(Vector3(0, 0, 1), Vector3.UP), Vector3(24, 3.25, -54.62))), g)
	_solid_box("TrophyGlass", Vector3(8.0, 4.5, 0.1), Transform3D(Basis.IDENTITY, Vector3(24, 3.25, -56.15)), _mat(Color(0.7, 0.85, 0.95, 0.25), 0.05, 0.3), g, "glass")
	for k in 3:
		_put("Trim", _bxf(Vector3(24, 1.05 + float(k) * 1.5, -55.4), Vector3(7.8, 0.08, 1.4)))
		for j in 4:
			var cp := Vector3(21.0 + float(j) * 2.0, 1.1 + float(k) * 1.5, -55.3)
			_own(_mi("Cup", _cyl(0.25, 0.9, 0.45, 10), m_gold, Transform3D(Basis.IDENTITY, cp + Vector3(0, 0.45, 0))), g)
	_light("TrophyLight", Vector3(24, 4.8, -55.3), Color(1.0, 0.9, 0.7), 1.4, 6.0, g)
	_label("CHAMPIONS", Vector3(24, 6.0, -56.25), Vector3(0, 0, -1), 50, Color(1.0, 0.85, 0.4), g)
	# The locker doors: the concept's red lockers (props sheet), 1.6 m a
	# door, on the banks' fronts; a gold helmet every few bays.
	for seg: Array in [[x0, 30.0, -67.8 + 0.03, 1.0], [36.0, x1, -67.8 + 0.03, 1.0], [x0, 20.0, -56.2 - 0.03, -1.0], [28.0, x1, -56.2 - 0.03, -1.0]]:
		var xa: float = seg[0]
		var xb: float = seg[1]
		var fz: float = seg[3]
		var q := QuadMesh.new()
		q.size = Vector2(xb - xa, ly - 0.2)
		var mat := _bp_mat("bp_lockers", Color(1.05, 1.0, 1.0), 0.0, 0.35, 0.35).duplicate() as StandardMaterial3D
		mat.uv1_scale = Vector3((xb - xa) / 6.4, 1.0, 1.0)
		_own(_mi("Lockers", q, mat, Transform3D(Basis.looking_at(Vector3(0, 0, -fz), Vector3.UP), Vector3((xa + xb) * 0.5, (ly - 0.2) * 0.5 + 0.05, float(seg[2])))), g)
		var lx := xa + 4.0
		while lx < xb - 3.0:
			_bp_cutout("bp_spartan_logo", Vector3(lx, 2.4, float(seg[2]) + fz * 0.02), Vector3(0, 0, fz), 2.6, g)
			lx += 9.6
	# The locker tops: one continuous rail each side.
	_stunt_rail("LockerRailN", "locker_n", "LOCKER TOP", [Vector3(x0 + 0.3, ly + 0.1, -67.95), Vector3(x1 - 0.3, ly + 0.1, -67.95)], g, INF, false, m_alu, 0.08)
	_stunt_rail("LockerRailS", "locker_s", "LOCKER TOP", [Vector3(x0 + 0.3, ly + 0.1, -56.05), Vector3(x1 - 0.3, ly + 0.1, -56.05)], g, INF, false, m_alu, 0.08)
	# Two small kickers angled at the locker tops.
	var fa := Vector3(cos(deg_to_rad(12.0)), 0, -sin(deg_to_rad(12.0)))
	var fb := Vector3(cos(deg_to_rad(12.0)), 0, sin(deg_to_rad(12.0)))
	_bp_kicker("LockerKickerN", Vector3(14, 0, -61), _yaw_to(fa), 8.0, 5.0, 2.0, g, 0.0, "wood")
	_bp_kicker("LockerKickerS", Vector3(38, 0, -63), _yaw_to(fb), 8.0, 5.0, 2.0, g, 0.0, "wood")
	# Ceiling lights, banners.
	var lx := 10.0
	while lx < 58.0:
		_put("CoolPanel", _bxf(Vector3(lx, 9.9, -62), Vector3(3.0, 0.15, 1.2)))
		lx += 6.0
	for p: Vector3 in [Vector3(16, 8.5, -62), Vector3(33, 8.5, -62), Vector3(50, 8.5, -62)]:
		_light("HallLight", p, Color(0.92, 0.96, 1.0), 1.8, 22.0, g)
	_label("GO SPARTANS", Vector3(46, 8.6, -69.9), Vector3(0, 0, 1), 80, Color(0.96, 0.75, 0.25), g)
	_label("CLASS OF 2026", Vector3(14, 8.6, -54.1), Vector3(0, 0, -1), 70, Color(0.6, 0.06, 0.11), g)
	_audio_zone("HallEcho", Vector3(33, 5, -62), Vector3(53, 10, 16), ["echo"], g)


# ---------------------------------------------------------------- the cafeteria
## Interior x 61.5..120, z -85..-15, 13 high (cool light, terrazzo tile).
## In from the corridor (west wall, z -68..-56), out the back door to the
## parking (east wall, z -70..-52) or the side door to the bus loop (south
## wall, x 64..76). The table pyramid launches over the service aisle onto
## the serving counter's rail; E is behind the counter.
func _cafeteria(g0: Node) -> void:
	var g := _group("Cafeteria", g0)
	var H := 14.0
	_wall("CafeW1", 60, 61.5, 0, H, -86.5, -68, Vector3(1, 0, 0), "CafePaint", g)
	_wall("CafeW2", 60, 61.5, 0, H, -56, -13.5, Vector3(1, 0, 0), "CafePaint", g)
	_wall("CafeW3", 60, 61.5, 10, H, -68, -56, Vector3(1, 0, 0), "CafePaint", g)
	_wall("CafeN", 60, 121.5, 0, H, -86.5, -85, Vector3(0, 0, 1), "CafePaint", g)
	_wall("CafeE1", 120, 121.5, 0, H, -86.5, -70, Vector3(-1, 0, 0), "CafePaint", g)
	_wall("CafeE2", 120, 121.5, 0, H, -52, -13.5, Vector3(-1, 0, 0), "CafePaint", g)
	_wall("CafeE3", 120, 121.5, 9, H, -70, -52, Vector3(-1, 0, 0), "CafePaint", g)
	_wall("CafeS1", 60, 64, 0, H, -15, -13.5, Vector3(0, 0, -1), "CafePaint", g)
	_wall("CafeS2", 76, 121.5, 0, H, -15, -13.5, Vector3(0, 0, -1), "CafePaint", g)
	_wall("CafeS3", 64, 76, 9, H, -15, -13.5, Vector3(0, 0, -1), "CafePaint", g)
	_roof("CafeRoof", 60, 121.5, -86.5, -13.5, H + 0.4, g)
	_bx("CafeCeiling", 61.5, 120, 13.0, 13.8, -85, -15, m_trim, g)
	_windows(Vector3(78, 0, -13.48), Vector3(120, 0, -13.48), Vector3(0, 0, 1), 6.0, 6, 3.4, 5.0)
	_windows(Vector3(121.52, 0, -84), Vector3(121.52, 0, -72), Vector3(1, 0, 0), 6.0, 2, 3.4, 5.0)
	_windows(Vector3(121.52, 0, -50), Vector3(121.52, 0, -16), Vector3(1, 0, 0), 6.0, 4, 3.4, 5.0)
	_put("CrimsonPaint", _bxf(Vector3(90.75, 9.6, -84.95), Vector3(59, 0.8, 0.06)))
	_label("SPARTAN CAFE", Vector3(90, 10.8, -84.9), Vector3(0, 0, 1), 110, Color(0.6, 0.06, 0.11), g)
	_put("CrimsonPaint", _bxf(Vector3(61.55, 9.6, -46), Vector3(0.06, 0.8, 63)))
	_put("CrimsonPaint", _bxf(Vector3(119.95, 9.6, -78), Vector3(0.06, 0.8, 14)))
	_put("CrimsonPaint", _bxf(Vector3(119.95, 9.6, -33), Vector3(0.06, 0.8, 38)))
	_label("GO SPARTANS", Vector3(61.6, 7.0, -40), Vector3(1, 0, 0), 110, Color(0.96, 0.72, 0.2), g)
	# Posters and a big Spartan helmet on the walls.
	for i in 6:
		var pz := -82.0 + float(i) * 3.6
		_put(["CrimsonPaint", "GoldPaint", "White"][i % 3], _bxf(Vector3(61.56, 4.5, pz), Vector3(0.05, 2.6, 2.0)))
	_helmet(Vector3(90, 5.8, -84.4), 2.0, Vector3(0, 0, 1), g)
	for p: Vector3 in [Vector3(64, 0, -52), Vector3(64, 0, -30), Vector3(118, 0, -36), Vector3(84, 0, -60)]:
		_solid_cyl("CafeBin", 0.9, 2.2, p + Vector3(0, 1.1, 0), _mat(Color(0.2, 0.36, 0.7), 0.6), g)
	# Cool fluorescent panels and lights.
	var x := 66.0
	while x < 118.0:
		var z := -80.0
		while z < -18.0:
			_put("CoolPanel", _bxf(Vector3(x, 12.95, z), Vector3(3.6, 0.1, 1.2)))
			z += 8.0
		x += 8.0
	for p: Vector3 in [Vector3(72, 11, -72), Vector3(104, 11, -72), Vector3(72, 11, -36), Vector3(104, 11, -36), Vector3(90, 9, -22)]:
		_light("CafeLight", p, Color(0.82, 0.92, 1.0), 2.0, 34.0, g)
	# The serving counter: a long rail along its front, the under-counter
	# gap (x 94..102) through to the kitchen aisle behind it.
	var steel := _mat(Color(0.75, 0.77, 0.8), 0.25, 0.85)
	_bx("CounterW", 80, 94, 0, 2.8, -24, -20, _mat(Color(0.6, 0.08, 0.12), 0.5), g, "metal")
	_bx("CounterE", 102, 114, 0, 2.8, -24, -20, _mat(Color(0.6, 0.08, 0.12), 0.5), g, "metal")
	_bx("CounterTop", 80, 114, 2.8, 4.0, -24, -20, steel, g, "metal")
	_stunt_rail("CounterRail", "counter", "SERVING COUNTER", [Vector3(80.5, 4.08, -24.15), Vector3(113.5, 4.08, -24.15)], g, INF, false, steel, 0.12)
	_solid_box("SneezeGuard", Vector3(34.0, 1.6, 0.1), Transform3D(Basis.IDENTITY, Vector3(97, 5.6, -21.5)), _mat(Color(0.8, 0.9, 1.0, 0.25), 0.05, 0.2), g, "glass")
	for xx: float in [82.0, 97.0, 112.0]:
		_put("Steel", _bxf(Vector3(xx, 5.0, -21.5), Vector3(0.12, 2.0, 0.12)))
	for k in 6:
		_put("LampPanel", _bxf(Vector3(84 + float(k) * 5.5, 7.0, -21.8), Vector3(2.2, 0.3, 0.8)))
	_put("Gold", _bxf(Vector3(98, 0.4, -24.02), Vector3(8, 0.2, 0.06)))
	# The kitchen side: the menu board and steel shelves on the back wall.
	_bx("MenuBoard", 82, 112, 7.5, 11.0, -15.2, -15.0, m_dark, g)
	_label("TODAY: PIZZA  TACOS  TOTS", Vector3(97, 9.2, -15.25), Vector3(0, 0, -1), 80, Color(1.0, 0.85, 0.4), g)
	# The table pyramid: a ramp onto a table, a tipped table on top of it as
	# the launch, out over the service aisle to the counter.
	var table := m_laminate
	_kicker("TableRamp", Vector3(92, 0, -54), PI, 12.0, 12.0, 3.0, table, g, 0.0, "wood")
	_table("PyramidTable", Vector3(92, 0, -37), Vector3(12, 3.0, 10), g)
	_kicker("TableLaunch", Vector3(92, 3.0, -40), PI, 6.0, 10.0, 2.2, _mat(Color(0.75, 0.66, 0.52), 0.5), g, 0.0, "wood")
	_chevrons(Vector3(92, 0, -57), Vector3(0, 0, 1), 2)
	# Ordinary tables you can drive under (or land on). (Oct 15, the career:
	# these are the five lunch tables of the "5 LUNCH TABLE SLIDES" goal;
	# their long top edges grind, _lunch_tables.)
	for p: Vector3 in LUNCH_TABLES:
		_table("Table", p, Vector3(12, 3.0, 5), g)
	# Vending machines on the east wall north of the back door, crates
	# (little takeoffs) round them.
	for k in 4:
		var vz := -83.0 + float(k) * 3.0
		_bx("Vending", 116.4, 120, 0, 8.6, vz - 1.4, vz + 1.4, _mat([Color(0.7, 0.08, 0.1), Color(0.12, 0.12, 0.13), Color(0.7, 0.08, 0.1), Color(0.12, 0.12, 0.13)][k], 0.4, 0.3), g, "metal")
		var vq := QuadMesh.new()
		vq.size = Vector2(2.7, 8.4)
		_own(_mi("VendingFront", vq, _bp_mat("bp_vending", Color.WHITE, 0.0, 0.3, 0.2, true, 0.35), Transform3D(Basis.looking_at(Vector3(1, 0, 0), Vector3.UP), Vector3(116.37, 4.3, vz))), g)
	var crate := _mat(Color(0.95, 0.5, 0.1), 0.7)
	_bp_kicker("CrateKickN", Vector3(106, 0, -70), 0.0, 4.0, 4.0, 1.4, g, 0.0, "wood")
	_bp_kicker("CrateKickS", Vector3(100, 0, -84), PI, 4.0, 4.0, 1.4, g, 0.0, "wood")
	for p: Vector3 in [Vector3(112, 0, -82), Vector3(110.5, 0, -79), Vector3(112, 1.6, -80.5)]:
		_bx("Crate", p.x - 1.0, p.x + 1.0, p.y, p.y + 1.6, p.z - 1.0, p.z + 1.0, crate, g, "wood")
	_audio_zone("CafeEcho", Vector3(90, 6, -50), Vector3(58, 12, 70), ["echo"], g)
	_sfx_loop("VendingHum", "res://assets/sfx/hum_loop.wav", Vector3(116, 3, -78), -18.0, 8.0, g)
	_recovery("RecoverCafeteria", Vector3(108, 0, -28), PI * 0.5, g)


## A lunch table: a top slab at `size.y` on four legs (you can drive under).
func _table(nm: String, c: Vector3, size: Vector3, g: Node) -> void:
	_bx(nm + "Top", c.x - size.x * 0.5, c.x + size.x * 0.5, c.y + size.y - 0.4, c.y + size.y, c.z - size.z * 0.5, c.z + size.z * 0.5, m_laminate, g, "wood")
	_put("Crimson", _bxf(Vector3(c.x, c.y + size.y - 0.42, c.z), Vector3(size.x + 0.1, 0.1, size.z + 0.1)))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_solid_cyl(nm + "Leg", 0.22, size.y - 0.4, Vector3(c.x + sx * (size.x * 0.5 - 0.6), c.y + (size.y - 0.4) * 0.5, c.z + sz * (size.z * 0.5 - 0.6)), m_steel, g)


# ---------------------------------------------------------------- parking
## x 120..200, z -125..-15. The bus line runs south down x 160: the
## dumpster launch, bus A (K on its roof), bus B (laptop 3 in its open
## window, a lift platform alongside), then the parking barrier.
func _parking(g0: Node) -> void:
	var g := _group("Parking", g0)
	# Stall lines.
	for row_x: float in [124.0, 142.0, 172.0, 188.0]:
		var z := -100.0
		while z <= -20.0:
			_put("Line", _bxf(Vector3(row_x + 5.0, 0.03, z), Vector3(10.0, 0.02, 0.25)))
			z += 5.5
	var lz := -120.0
	while lz < -18.0:
		_put("YellowLine", _bxf(Vector3(166.5, 0.03, lz), Vector3(0.3, 0.02, 3.0)))
		lz += 6.0
	# Speed bumps (short launches).
	var bump := _mat(Color(1.0, 0.78, 0.12), 0.6)
	_curb("SpeedBump1", Vector3(146, 0, -114), 0.0, Vector3(3.0, 0.7, 18.0), bump, g, 1.0)
	_curb("SpeedBump2", Vector3(184, 0, -114), 0.0, Vector3(3.0, 0.7, 18.0), bump, g, 1.0)
	_curb("SpeedBump3", Vector3(180, 0, -60), 0.0, Vector3(14.0, 0.7, 3.0), bump, g, 1.0)
	# Parking barriers: concrete with a steel top rail (low locks).
	_barrier("BarrierN", Vector3(140, 0, -105), Vector3(140, 0, -91), "barrier_n", g)
	_barrier("BarrierM", Vector3(140, 0, -48), Vector3(140, 0, -34), "barrier_m", g)
	# The dumpster launch: a plank ramp over the dumpster's lid.
	var dump := _mat(Color(0.12, 0.4, 0.22), 0.6, 0.3)
	# (Under the ramp's top end: its lid below the planks, its front proud.)
	_bx("Dumpster", 155.5, 164.5, 0, 4.4, -85, -79.6, dump, g, "metal")
	_put("Dark", _bxf(Vector3(160, 3.2, -79.55), Vector3(8.6, 0.4, 0.08)))
	_label("TRASH", Vector3(160, 1.8, -79.5), Vector3(0, 0, 1), 90, Color(0.9, 0.9, 0.85), g)
	_kicker("DumpsterRamp", Vector3(160, 0, -96), PI, 16.0, 8.0, 7.0, _tex_mat(Color(0.75, 0.6, 0.4), "planks", 0.3, 0.8), g, 0.0, "wood")
	_chevrons(Vector3(160, 0, -99), Vector3(0, 0, 1), 3)
	# The buses.
	_bus("BusA", Vector3(160, 0, -56), true, false, "bus_a", g)
	_bus("BusB", Vector3(160, 0, -16), true, true, "bus_b", g)
	# The wheelchair lift platform beside bus B (past its open window).
	_bx("LiftDeck", 164, 167, 0, 3.2, -24, -8, m_steel, g, "metal")
	_bp_kicker("LiftRampN", Vector3(165.5, 0, -36), PI, 12.0, 3.0, 3.2, g, 0.0, "metal", "diamond")
	_bp_kicker("LiftRampS", Vector3(165.5, 0, 4), 0.0, 12.0, 3.0, 3.2, g, 0.0, "metal", "diamond")
	for z: float in [-23.5, -8.5]:
		_put("GoldPaint", _bxf(Vector3(165.5, 3.22, z), Vector3(3.0, 0.03, 0.5)))
	# Light poles.
	for p: Vector3 in [Vector3(150, 0, -110), Vector3(150, 0, -60), Vector3(150, 0, -20), Vector3(186, 0, -100), Vector3(186, 0, -40)]:
		_solid_cyl("LightPole", 0.35, 16.0, p + Vector3(0, 8, 0), m_steel, g)
		_put("Steel", _bxf(p + Vector3(0, 16.1, 0), Vector3(3.4, 0.4, 1.2)))
		_put("LampPanel", _bxf(p + Vector3(0, 15.85, 0), Vector3(3.0, 0.1, 0.9)))
	for p: Vector3 in [Vector3(150, 14, -85), Vector3(186, 14, -70), Vector3(150, 14, -35)]:
		_light("LotLight", p, Color(1.0, 0.85, 0.6), 1.6, 40.0, g)
	for p: Vector3 in [Vector3(130, 0, -100), Vector3(131, 0, -97), Vector3(176, 0, -88), Vector3(195, 0, -30), Vector3(197, 0, -33), Vector3(126, 0, -25)]:
		_cone(p)
	_recovery("RecoverParking", Vector3(128, 0, -112), -PI * 0.5, g)


## A concrete parking barrier from a to b with a steel rail on top.
func _barrier(nm: String, a: Vector3, b: Vector3, rail_id: String, g: Node) -> void:
	var d := b - a
	var ln := d.length()
	var bs := Basis.looking_at(d.normalized(), Vector3.UP)
	var pts := PackedVector3Array()
	for z: float in [0.0, -ln]:
		pts.append_array([Vector3(-0.8, 0, z), Vector3(0.8, 0, z), Vector3(-0.3, 1.0, z), Vector3(0.3, 1.0, z)])
	_hull_body(nm, pts, Transform3D(bs, a), _mat(Color(0.82, 0.8, 0.76), 0.85), g, "concrete")
	_stunt_rail(nm + "Rail", rail_id, "PARKING BARRIER", [a + Vector3(0, 1.12, 0) + d.normalized() * 0.3, b + Vector3(0, 1.12, 0) - d.normalized() * 0.3], g, INF, false, m_steel, 0.1)
	var k := 0.0
	while k < ln:
		_put("YellowLine", _bxf(a + d.normalized() * (k + 0.5) + Vector3(0, 0.5, 0), Vector3(1.2, 0.25, 0.6), bs))
		k += 3.0


## A school bus, 8 wide and 32 long, its roof at 8.5, along z (or x). Its
## roof's centre line is a rail (BUS ROOF). `window`: an open window on its
## +x side (a shelf inside: laptop 3).
func _bus(nm: String, c: Vector3, along_z: bool, window: bool, rail_id: String, g: Node) -> void:
	var hw := 4.0
	var hl := 16.0
	var y0 := 0.5
	var y1 := 8.5
	var b := Basis.IDENTITY if along_z else Basis(Vector3.UP, PI * 0.5)
	var xf := Transform3D(b, c)
	var sb := StaticBody3D.new()
	sb.name = nm
	sb.transform = xf
	sb.set_meta("surface", "metal")
	_own(sb, g)
	var parts: Array = []
	if window:
		# The open window at local z -3..3 on the +x side, y 3.4..6, 2.5 deep.
		parts = [[Vector3(-hw, y0, -hl), Vector3(hw, 3.4, hl)],
			[Vector3(-hw, 3.4, -hl), Vector3(hw - 2.5, y1, hl)],
			[Vector3(hw - 2.5, 3.4, -hl), Vector3(hw, y1, -3)],
			[Vector3(hw - 2.5, 3.4, 3), Vector3(hw, y1, hl)],
			[Vector3(hw - 2.5, 6.0, -3), Vector3(hw, y1, 3)]]
	else:
		parts = [[Vector3(-hw, y0, -hl), Vector3(hw, y1, hl)]]
	for p: Array in parts:
		var lo: Vector3 = p[0]
		var hi: Vector3 = p[1]
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = hi - lo
		cs.shape = shape
		cs.position = (lo + hi) * 0.5
		sb.add_child(cs)
		cs.owner = _root
		var mi := _mi("Body", _box(hi - lo), m_bus, Transform3D(Basis.IDENTITY, (lo + hi) * 0.5))
		sb.add_child(mi)
		mi.owner = _root
	# Black rub rails, windows, the roof's white top, lights, wheels.
	for s: float in [-1.0, 1.0]:
		_put("Dark", _bxf(xf * Vector3(s * (hw + 0.03), 2.6, 0), Vector3(0.06, 0.3, hl * 2.0), b))
		_put("Dark", _bxf(xf * Vector3(s * (hw + 0.03), 3.6, 0), Vector3(0.06, 0.3, hl * 2.0), b))
		var z := -hl + 2.6
		while z < hl - 2.0:
			if not (window and s > 0.0 and absf(z) < 3.6):
				_put("WinDark", _bxf(xf * Vector3(s * (hw + 0.04), 5.3, z), Vector3(0.06, 2.0, 2.4), b))
			z += 3.1
		for wz: float in [-hl + 4.0, hl - 5.0]:
			_put("Wheel", Transform3D((b * Basis(Vector3.FORWARD, PI * 0.5)).scaled(Vector3(0.8, 1.3, 1.3)) if along_z else (b * Basis(Vector3.FORWARD, PI * 0.5)).scaled(Vector3(1.3, 1.3, 0.8)), xf * Vector3(s * (hw - 0.25), 1.3, wz)))
	_put("White", _bxf(xf * Vector3(0, y1 + 0.05, 0), Vector3(hw * 2.0 - 0.6, 0.1, hl * 2.0 - 0.6), b))
	for e: float in [-1.0, 1.0]:
		_put("WinDark", _bxf(xf * Vector3(0, 5.6, e * (hl + 0.04)), Vector3(6.4, 2.6, 0.06), b))
		_put("Dark", _bxf(xf * Vector3(0, 1.4, e * (hl + 0.1)), Vector3(8.2, 0.8, 0.2), b))
		for s: float in [-1.0, 1.0]:
			_put("FlowerR", Transform3D(Basis.from_scale(Vector3.ONE * 0.35), xf * Vector3(s * 3.0, 7.9, e * (hl + 0.1))))
	var lab := _label("SCHOOL BUS", xf * Vector3(0, 7.5, hl + 0.08), b * Vector3(0, 0, 1), 70, Color(0.05, 0.05, 0.05), g)
	lab.outline_size = 0
	for s: float in [-1.0, 1.0]:
		_bp_cutout("bp_spartan_logo", xf * Vector3(s * (hw + 0.07), 2.4, -9.0), b * Vector3(s, 0, 0), 2.6, g)
		var l2 := _label("MERIDEN SPARTANS", xf * Vector3(s * (hw + 0.08), 4.3, 8.0 if window else 0.0), b * Vector3(s, 0, 0), 56, Color(0.05, 0.05, 0.05), g)
		l2.outline_size = 0
	# The stop arm.
	_put("Crimson", _bxf(xf * Vector3(-hw - 0.1, 5.0, hl - 6.0), Vector3(0.1, 1.4, 1.4), b * Basis(Vector3.RIGHT, PI * 0.25)))
	# The roof rail and the roof's edges.
	_stunt_rail(nm + "Roof", rail_id, "BUS ROOF", [xf * Vector3(0, y1 + 0.35, -hl + 1.0), xf * Vector3(0, y1 + 0.35, hl - 1.0)], g, INF, false, m_steel, 0.12)
	for s: float in [-1.0, 1.0]:
		_edge(Vector3(s * hw, y1, -hl), Vector3(s * hw, y1, hl), xf, "BUS ROOF EDGE", g)
	if window:
		_put("Dark", _bxf(xf * Vector3(hw - 1.3, 4.7, 0), Vector3(0.1, 2.6, 6.0), b))
		_put("Steel", _bxf(xf * Vector3(hw - 1.2, 3.45, 0), Vector3(2.4, 0.1, 5.8), b))
		_light(nm + "SeatLight", xf * Vector3(hw - 1.5, 5.5, 0), Color(1.0, 0.85, 0.6), 1.0, 5.0, g)


# ---------------------------------------------------------------- bus loop
func _bus_loop(g0: Node) -> void:
	var g := _group("BusLoop", g0)
	# The island: a rolled curb, grass top, a flagpole and a hydrant.
	_curb("Island", Vector3(107.5, 0, 27), 0.0, Vector3(55.0, 0.35, 26.0), m_lawn, g, 1.2)
	var fp := Vector3(110, 0.35, 27)
	_bx("FlagPlinth", fp.x - 2, fp.x + 2, 0.35, 1.5, fp.z - 2, fp.z + 2, m_granite, g)
	_solid_cyl("FlagPole2", 0.3, 26.0, fp + Vector3(0, 14.1, 0), m_alu, g)
	_own(_mi("FlagBall2", _sphere(0.6, 10), m_gold, Transform3D(Basis.IDENTITY, fp + Vector3(0, 27.2, 0))), g)
	_put("Crimson", _bxf(fp + Vector3(4.6, 23.4, 0), Vector3(8.6, 5.2, 0.1)))
	_put("Gold", _bxf(fp + Vector3(4.6, 23.4, 0.02), Vector3(8.6, 1.0, 0.1)))
	var hp := Vector3(95, 0.35, 21)
	_solid_cyl("Hydrant", 1.1, 3.8, hp + Vector3(0, 1.9, 0), _mat(Color(0.85, 0.12, 0.1), 0.5, 0.2), g)
	_own(_mi("HydrantCap", _sphere(1.15, 12), _mat(Color(1.0, 0.8, 0.15), 0.5, 0.2), Transform3D(Basis.from_scale(Vector3(1, 0.6, 1)), hp + Vector3(0, 3.8, 0))), g)
	_own(_mi("HydrantNozzles", _cyl(0.45, 2.9, -1.0, 10), _mat(Color(0.85, 0.12, 0.1), 0.5, 0.2), Transform3D(Basis(Vector3.FORWARD, PI * 0.5), hp + Vector3(0, 2.4, 0))), g)
	for p: Vector3 in [Vector3(86, 0.35, 27), Vector3(126, 0.35, 21), Vector3(131, 0.35, 30)]:
		_tree(p, rng.randf_range(11, 14), true, g)
	# A bus shelter on the island (its roof edges grind).
	var sh := Vector3(118, 0.35, 36.5)
	for dx: float in [-5.5, 5.5]:
		for dz: float in [-1.6, 1.6]:
			_solid_cyl("ShelterPost", 0.18, 5.2, sh + Vector3(dx, 2.6, dz), m_steel, g)
	_bx("ShelterRoof", sh.x - 6.5, sh.x + 6.5, sh.y + 5.2, sh.y + 5.7, sh.z - 2.4, sh.z + 2.4, m_crimson, g, "metal")
	_solid_box("ShelterBack", Vector3(12, 3.6, 0.1), Transform3D(Basis.IDENTITY, sh + Vector3(0, 2.6, 1.7)), _mat(Color(0.75, 0.88, 0.95, 0.3), 0.05, 0.2), g, "glass")
	_bx("ShelterBench", sh.x - 4, sh.x + 4, sh.y, sh.y + 1.0, sh.z + 0.4, sh.z + 1.5, m_bench_wood, g, "wood")
	for s2: float in [-1.0, 1.0]:
		_edge(Vector3(-6.5, 5.7, s2 * 2.4), Vector3(6.5, 5.7, s2 * 2.4), Transform3D(Basis.IDENTITY, sh), "SHELTER EDGE", g)
	_label("BUS STOP", sh + Vector3(0, 6.3, -2.45), Vector3(0, 0, -1), 60, Color(1.0, 0.85, 0.3), g)
	# Bus C, parked along the east side.
	_bus("BusC", Vector3(184, 0, 12), true, false, "bus_c", g)
	# The barrier at the end of the bus line (the doc's "parking barrier
	# lock" before the asphalt landing).
	_barrier("BarrierLine", Vector3(160, 0, 10), Vector3(160, 0, 42), "barrier_line", g)
	# Lane paint: the bus lane and crosswalk stripes to the path.
	var x := 66.0
	while x < 196.0:
		_put("YellowLine", _bxf(Vector3(x, 0.03, 4.0), Vector3(3.0, 0.02, 0.3)))
		_put("YellowLine", _bxf(Vector3(x, 0.03, 50.0), Vector3(3.0, 0.02, 0.3)))
		x += 6.0
	for k in 6:
		_put("Line", _bxf(Vector3(80 + float(k) * 2.0, 0.03, 58), Vector3(1.0, 0.02, 7.0)))
	for p: Vector3 in [Vector3(140, 0, -5), Vector3(141, 0, -2), Vector3(70, 0, 40), Vector3(196, 0, 55)]:
		_cone(p)
	_label("BUSES ONLY", Vector3(60.05, 3.0, 20), Vector3(1, 0, 0), 120, Color(1.0, 0.82, 0.2), g)
	_recovery("RecoverBusLoop", Vector3(76, 0, 46), PI * 0.85, g)


# ---------------------------------------------------------------- athletic field
## The rubber track round the football field (straights x -55..35, curve
## centres (-55, 152) and (35, 152), 12 wide), goalposts with kickers, two
## hurdle lines, the home stands on the south side, stadium lights.
func _field(g0: Node) -> void:
	var g := _group("Field", g0)
	var cw := Vector3(-55, 0, 152)
	var ce := Vector3(35, 0, 152)
	var r0 := 22.0
	var r1 := 34.0
	# (Oct 11: the track and the turf are in the flush ground now, _ground;
	# they stood 4 and 6 cm proud of the field.)
	var ty := 0.0
	var n := 20
	for side: float in [-1.0, 1.0]:
		var c := ce if side > 0.0 else cw
		for i in n:
			var a0 := -PI * 0.5 + PI * float(i) / float(n)
			var a1 := -PI * 0.5 + PI * float(i + 1) / float(n)
			var d0 := Vector3(cos(a0) * side, 0, sin(a0))
			var d1 := Vector3(cos(a1) * side, 0, sin(a1))
			# Lane lines on the curve.
			for k in 6:
				var r := r0 + 2.4 * float(k)
				var m0 := c + d0 * r
				var m1 := c + d1 * r
				var mid := (m0 + m1) * 0.5 + Vector3(0, ty + 0.02, 0)
				_put("Line", _bxf(mid, Vector3(0.14, 0.02, m0.distance_to(m1) + 0.05), Basis.looking_at((m1 - m0).normalized(), Vector3.UP)))
	for s: float in [-1.0, 1.0]:
		for k in 6:
			var z := 152.0 + s * (r0 + 2.4 * float(k))
			_put("Line", _bxf(Vector3((cw.x + ce.x) * 0.5, ty + 0.02, z), Vector3(ce.x - cw.x, 0.02, 0.14)))
	# The start / finish line and lane numbers' blocks.
	_put("Line", _bxf(Vector3(-10, ty + 0.025, 124), Vector3(0.6, 0.02, 12)))
	# The football field (turf, slower: in _ground), yard lines, end zones.
	var x := -42.0
	while x <= 22.01:
		_put("Line", _bxf(Vector3(x, 0.02, 152), Vector3(0.25, 0.02, 32)))
		x += 8.0
	for xx: float in [-50.0, 30.0]:
		_put("Line", _bxf(Vector3(xx, 0.02, 152), Vector3(0.25, 0.02, 32)))
	for zz: float in [136.0, 168.0]:
		_put("Line", _bxf(Vector3(-10, 0.02, zz), Vector3(80, 0.02, 0.25)))
	for xx: float in [-46.0, 26.0]:
		_put("CrimsonPaint", _bxf(Vector3(xx, 0.012, 152), Vector3(7.6, 0.02, 31.6)))
	_own(_mi("MidLogoRing", _cyl(5.6, 0.02, -1.0, 32), m_crimson, Transform3D(Basis.IDENTITY, Vector3(-10, 0.012, 152))), g)
	var mid_q := QuadMesh.new()
	mid_q.size = Vector2(8.8, 8.8)
	var ml := _mi("MidLogo", mid_q, _bp_sprite_mat("bp_spartan_logo"), Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(-10, 0.03, 152)))
	ml.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(ml, g)
	# Goalposts: the crossbar is a rail; kickers on the approaches.
	for s: float in [-1.0, 1.0]:
		var gx := -50.0 if s < 0.0 else 30.0
		var yellow := _mat(Color(1.0, 0.82, 0.1), 0.45, 0.3)
		_solid_cyl("GoalBase", 0.45, 7.6, Vector3(gx + s * 2.2, 3.8, 152), yellow, g)
		_bx("GoalArm", minf(gx, gx + s * 2.2), maxf(gx, gx + s * 2.2), 7.3, 7.9, 151.7, 152.3, yellow, g)
		_bx("GoalBar", gx - 0.25, gx + 0.25, 7.35, 7.85, 145.0, 159.0, yellow, g)
		for zz: float in [145.0, 159.0]:
			_solid_cyl("Upright", 0.22, 9.5, Vector3(gx, 7.6 + 4.75, zz), yellow, g)
		_stunt_rail("GoalRail%s" % ("W" if s < 0.0 else "E"), "goal_%s" % ("w" if s < 0.0 else "e"), "GOALPOST", [Vector3(gx, 8.0, 145.4), Vector3(gx, 8.0, 158.6)], g, INF, false, yellow, 0.05)
		var kd := Vector3(s, 0, 0)
		_bp_kicker("GoalKicker%s" % ("W" if s < 0.0 else "E"), Vector3(gx - s * 22.0, 0.0, 152), _yaw_to(kd), 9.0, 6.0, 2.6, g, 0.0, "wood")
		_chevrons(Vector3(gx - s * 24.0, 0.0, 152), kd, 2, "GoldPaint")
	# Hurdle lines on the inside lane of both straights: their bars line up
	# into one long rail each.
	for s: float in [-1.0, 1.0]:
		var hz := 152.0 + s * (r0 + 1.2)
		var hx := -40.0
		while hx < 20.0:
			for e: float in [0.2, 3.8]:
				_bx("HurdleLeg", hx + e - 0.08, hx + e + 0.08, 0.04, 1.65, hz - 0.08, hz + 0.08, m_white, g, "metal")
				_put("Dark", _bxf(Vector3(hx + e, 0.1, hz), Vector3(0.2, 0.12, 1.4)))
			_put("White", _bxf(Vector3(hx + 2.0, 1.72, hz), Vector3(4.0, 0.22, 0.12)))
			_put("Dark", _bxf(Vector3(hx + 1.0, 1.72, hz), Vector3(0.9, 0.24, 0.14)))
			_put("Dark", _bxf(Vector3(hx + 3.0, 1.72, hz), Vector3(0.9, 0.24, 0.14)))
			hx += 4.0
		_stunt_rail("HurdleLine%s" % ("S" if s > 0.0 else "N"), "hurdles_%s" % ("s" if s > 0.0 else "n"), "HURDLE LINE", [Vector3(-39.8, 1.86, hz), Vector3(19.8, 1.86, hz)], g, INF, false, m_white, 0.05)
	_stadium(g)
	# Stadium lights (just coming on).
	for p: Vector3 in [Vector3(-78, 0, 116), Vector3(58, 0, 116), Vector3(-90, 0, 192), Vector3(78, 0, 192)]:
		_solid_cyl("LightTower", 0.8, 34.0, p + Vector3(0, 17, 0), m_steel, g)
		var to_c := (Vector3(-10, 0, 152) - p)
		to_c.y = 0
		var lb := Basis.looking_at(to_c.normalized(), Vector3.UP)
		_put("Steel", _bxf(p + Vector3(0, 34.5, 0), Vector3(9.0, 4.6, 0.8), lb))
		for i in 3:
			for j in 6:
				_put("LampPanel", _bxf(p + Vector3(0, 33.0 + float(i) * 1.5, 0) + lb * Vector3(-3.75 + float(j) * 1.5, 0, -0.45), Vector3(1.2, 1.2, 0.1), lb))
		var sl := SpotLight3D.new()
		sl.name = "StadiumLight"
		sl.light_color = Color(1.0, 0.92, 0.8)
		sl.light_energy = 3.0
		sl.spot_range = 150.0
		sl.spot_angle = 32.0
		sl.transform = Transform3D(Basis.looking_at((Vector3(-10, 0, 152) - (p + Vector3(0, 34, 0))).normalized(), Vector3.UP), p + Vector3(0, 33.5, 0))
		_own(sl, g)
	# The scoreboard at the west end.
	var sp := Vector3(-94, 0, 152)
	for zz: float in [146.0, 158.0]:
		_solid_cyl("ScoreLeg", 0.6, 9.0, Vector3(sp.x, 4.5, zz), m_steel, g)
	_bx("FieldScoreboard", sp.x - 0.6, sp.x + 0.6, 9, 18, 141, 163, m_dark, g)
	_put("Crimson", _bxf(Vector3(sp.x + 0.62, 17.2, 152), Vector3(0.05, 1.4, 22)))
	_label("SPARTANS", Vector3(sp.x + 0.66, 17.2, 152), Vector3(1, 0, 0), 80, Color(1.0, 0.85, 0.4), g)
	_label("HOME 21   GUEST 14", Vector3(sp.x + 0.66, 13.5, 152), Vector3(1, 0, 0), 120, Color(1.0, 0.45, 0.2), g)
	_label("QTR 4", Vector3(sp.x + 0.66, 10.6, 152), Vector3(1, 0, 0), 80, Color(1.0, 0.85, 0.3), g)
	_recovery("RecoverTrack", Vector3(0, 0.0, 124), PI * 0.5, g)


## The home stands south of the track: aluminium bleachers up to a deck at
## 11, handrails down the aisles, access ramps up from both ends, the press
## box and a crimson windscreen behind.
func _stadium(g: Node) -> void:
	var h := 11.0
	_bleachers("Stands", -50, 30, 190, 208, h, 22, 14.0, true, "concrete", g)
	# (the apron in front of them is in the flush ground, _ground)
	for xx: float in [-42.0, -26.0, -10.0, 6.0, 22.0]:
		var top := Vector3(xx, h + 1.0, 207.6)
		var bot := Vector3(xx, 1.0 + h * 0.5 / 18.0, 190.5)
		_stunt_rail("StandRail%d" % int(xx + 50.0), "stand_rail_%d" % int(xx + 50.0), "BLEACHER HANDRAIL", [top, bot], g, INF, false, m_alu, 0.1)
		_rail_posts([top, bot], 2.4, func(p: Vector3) -> float: return h * (p.z - 190.0) / 18.0, "AluPost", 0.08)
		_put("GoldPaint", _bxf(Vector3(xx, h * 0.5 + 0.03, 199.0), Vector3(1.8, 0.03, 21.0), Basis(Vector3.RIGHT, -atan2(h, 18.0))))
	# The access ramps up to the deck (z 210..218) from both ends.
	_kicker("StandRampW", Vector3(-82, 0, 214), -PI * 0.5, 32.0, 8.0, h, m_paving, g, 0.0, "concrete")
	_kicker("StandRampE", Vector3(62, 0, 214), PI * 0.5, 32.0, 8.0, h, m_paving, g, 0.0, "concrete")
	for s: float in [-1.0, 1.0]:
		var x0 := -82.0 if s < 0.0 else 62.0
		var x1 := -50.0 if s < 0.0 else 30.0
		_stunt_rail("StandRampRail%s" % ("W" if s < 0.0 else "E"), "stand_ramp_%s" % ("w" if s < 0.0 else "e"), "RAMP HANDRAIL", [Vector3(x0, 1.1, 218.5), Vector3(x1, h + 1.1, 218.5)], g, 0.0, false, m_alu, 0.09)
	# The press box and the windscreen at the back of the deck.
	_bx("PressBox", -24, 4, h, h + 6.5, 216, 222, m_brick, g)
	_roof("PressRoof", -24, 4, 216, 222, h + 7.1, g)
	_windows(Vector3(-23, 0, 215.98), Vector3(3, 0, 215.98), Vector3(0, 0, -1), h + 3.6, 6, 3.4, 2.6, 1.0)
	_bx("Windscreen", -50, 30, 0, h + 7.0, 222, 222.8, m_crimson, g)
	_bp_cutout("bp_spartan_logo", Vector3(-10, h + 0.8, 221.96), Vector3(0, 0, -1), 6.0, g)
	for bx: float in [-46.0, 26.0]:
		_bp_cutout("bp_spartan_banner", Vector3(bx, h + 0.4, 221.95), Vector3(0, 0, -1), 6.4, g)
	_label("SPARTANS", Vector3(-36, h + 3.6, 221.95), Vector3(0, 0, -1), 200, Color(1.0, 0.8, 0.3), g)
	_label("SPARTANS", Vector3(17, h + 3.6, 221.95), Vector3(0, 0, -1), 200, Color(1.0, 0.8, 0.3), g)
	_put("Gold", _bxf(Vector3(-10, h + 7.1, 222.4), Vector3(80.4, 0.4, 1.0)))
	_light("StandsLight", Vector3(-10, h + 9, 205), Color(1.0, 0.85, 0.6), 1.6, 50.0, g)
	# The stadium lights buzz as they warm up; wind over the open field.
	_sfx_loop("LightBuzz", "res://assets/sfx/buzz_loop.wav", Vector3(-10, 20, 160), -24.0, 30.0, g)
	_sfx_loop("FieldWind", "res://assets/sfx/wind_loop.wav", Vector3(-10, 6, 150), -22.0, 60.0, g)


# ---------------------------------------------------------------- plaza and lawns
func _plaza(g0: Node) -> void:
	var g := _group("Plaza", g0)
	for p: Vector3 in [Vector3(-25, 0, 108), Vector3(25, 0, 108), Vector3(12, 0, 105), Vector3(-85, 0, 70), Vector3(-82, 0, 96), Vector3(-62, 0, 100), Vector3(-90, 0, 84), Vector3(90, 0, 78), Vector3(74, 0, 98), Vector3(96, 0, 100), Vector3(70, 0, 70), Vector3(-90, 0, 205), Vector3(86, 0, 205), Vector3(92, 0, 130)]:
		_tree(p, rng.randf_range(11, 16), true, g)
	# A giant backpack left on the lawn (the end of the school year).
	var bp := Vector3(-14, 0, 106)
	var bb := Basis(Vector3.UP, 0.35)
	_solid_box("Backpack", Vector3(6.0, 7.0, 3.6), Transform3D(bb, bp + Vector3(0, 3.5, 0)), m_crimson, g, "carpet")
	_own(_mi("BackpackTop", _cyl(3.0, 3.6, -1.0, 16), m_crimson, Transform3D(bb * Basis(Vector3.RIGHT, PI * 0.5), bp + Vector3(0, 7.0, 0))), g)
	_put("Gold", _bxf(bp + bb * Vector3(0, 2.6, 1.85), Vector3(4.6, 2.8, 0.3), bb))
	_put("Dark", _bxf(bp + bb * Vector3(0, 5.6, 1.82), Vector3(5.0, 0.15, 0.1), bb))
	for s: float in [-1.0, 1.0]:
		_put("Dark", _bxf(bp + bb * Vector3(s * 1.8, 4.0, -1.9), Vector3(0.7, 6.0, 0.25), bb))
	# Cones and a few benches on the plaza path.
	for p: Vector3 in [Vector3(28, 0, 104), Vector3(-36, 0, 108), Vector3(-37, 0, 104.5), Vector3(44, 0, 70)]:
		_cone(p)
	for x: float in [-20.0, 20.0]:
		_bx("PlazaBench", x - 4, x + 4, 0, 1.0, 100.4, 101.8, m_bench_wood, g, "wood")
	# Hedges along the building's front.
	for s: float in [-1.0, 1.0]:
		_bx("FrontHedge", 9.0 if s > 0.0 else -28.0, 28.0 if s > 0.0 else -9.0, 0, 1.0, 86.5, 89.0, _mat(Color(0.2, 0.4, 0.16), 0.95), g, "grass")


# ---------------------------------------------------------------- the boundary
func _fence(g0: Node) -> void:
	var g := _group("Fence", g0)
	var pts := [Vector3(-71.5, 0, 58), Vector3(-100, 0, 95), Vector3(-100, 0, 228), Vector3(100, 0, 228), Vector3(100, 0, 118), Vector3(150, 0, 62), Vector3(200, 0, 62), Vector3(200, 0, -125), Vector3(121.5, 0, -125), Vector3(121.5, 0, -86.5)]
	var chain := _shader("res://shaders/net.gdshader", {"color": Color(0.55, 0.58, 0.6), "cell": 0.7, "cord": 0.09})
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var d := b - a
		var ln := d.length()
		var bs := Basis.looking_at(d.normalized(), Vector3.UP)
		var hgt := 8.0
		_solid_box("Fence%d" % i, Vector3(0.12, hgt, ln), Transform3D(bs, (a + b) * 0.5 + Vector3(0, hgt * 0.5, 0)), chain, g)
		var k := 0.0
		while k <= ln:
			var p := a + d.normalized() * k
			_put("Post", Transform3D(Basis.from_scale(Vector3(0.14, hgt, 0.14)), p + Vector3(0, hgt * 0.5, 0)))
			k += 5.0
		_put("Steel", _bxf((a + b) * 0.5 + Vector3(0, hgt, 0), Vector3(0.12, 0.12, ln), bs))
		_put("Steel", _bxf((a + b) * 0.5 + Vector3(0, 0.15, 0), Vector3(0.12, 0.12, ln), bs))
	# Outer parapets on the roofs that face outside the campus (so a flier
	# doesn't roll off them out of the level).
	_bx("WestWingParapet", -71.9, -71.1, 15.6, 18.0, -25, 58, m_brick, g)
	_bx("CafeParapetN", 60, 121.9, 14.4, 16.6, -86.9, -86.1, m_brick, g)
	_bx("HallParapetN", 6.5, 60, 11.2, 13.4, -71.9, -71.1, m_brick, g)


func _outside(g0: Node) -> void:
	var g := _group("Outside", g0)
	# Trees all round beyond the fence and buildings, a few houses.
	for i in 140:
		var p := Vector3(rng.randf_range(-260, 300), 0, rng.randf_range(-260, 330))
		var inside := p.x > -110 and p.x < 210 and p.z > -135 and p.z < 238
		if inside:
			continue
		_tree_far.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(12, 22)), p))
	# Behind the gym and the corridor (outside, north).
	for i in 30:
		var p := Vector3(rng.randf_range(-90, 120), 0, rng.randf_range(-170, -128))
		_tree_far.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(12, 20)), p))
	for i in 10:
		var p := Vector3(rng.randf_range(-90, 110), 0, rng.randf_range(-118, -90))
		if p.x < 125 and (p.x > -75 and p.x < 60):
			continue
		_tree_far.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(12, 18)), p))
	var house_cols := [Color(0.85, 0.82, 0.72), Color(0.7, 0.78, 0.85), Color(0.9, 0.86, 0.7), Color(0.75, 0.6, 0.5)]
	for i in 12:
		var a := float(i) / 12.0 * TAU
		var p := Vector3(-10 + cos(a) * 300, 0, 50 + sin(a) * 300)
		var hs := Vector3(rng.randf_range(16, 26), rng.randf_range(10, 14), rng.randf_range(14, 20))
		_own(_mi("House", _box(hs), _mat(house_cols[i % 4], 0.8), Transform3D(Basis(Vector3.UP, -a), p + Vector3(0, hs.y * 0.5, 0))), g)
		_own(_mi("HouseRoof", _cyl(0.2, hs.y * 0.6, hs.x * 0.75, 4), _mat(Color(0.35, 0.22, 0.18), 0.8), Transform3D(Basis(Vector3.UP, -a + PI * 0.25), p + Vector3(0, hs.y + hs.y * 0.3, 0))), g)


# ---------------------------------------------------------------- collectibles
func _collectibles(g0: Node) -> void:
	var g := _group("Collectibles", g0)
	_pickup("letter", "P", Vector3(-14, 10.8, 69.6), g)          # on the flagpole base by the start
	_pickup("letter", "O", Vector3(0, 1.0, FC.z + 3.8), g)      # inside the dry fountain
	_pickup("letter", "C", Vector3(-58.6, 11.4, -74), g)       # on the west hoop's rim
	_pickup("letter", "K", Vector3(160, 9.6, -50), g)          # on bus A's roof
	_pickup("letter", "E", Vector3(90, 1.0, -17.5), g)         # behind the serving counter
	_pickup("letter", "T", Vector3(-40, 5.6, -114), g)         # on the stage
	_pickup("laptop", "1", Vector3(33, 1.0, -68.6), g)         # in the open locker
	_pickup("laptop", "2", Vector3(-32, 1.0, -35), g)          # under the bleachers
	_pickup("laptop", "3", Vector3(163.9, 4.2, -16), g)        # in bus B's open window
	# (Oct 15, the career: laptops 4 and 5 out on the athletic field.)
	_pickup("laptop", "4", Vector3(30, 8.6, 152), g)           # over the east goalpost's crossbar
	_pickup("laptop", "5", Vector3(-10, 11.6, 212), g)         # top of the home stands, by the press box
	# The Hidden Hard Drive (career runs only): off the far end of bus B's
	# roof - the dumpster launch, bus A's roof, across to bus B, all the
	# way down it.
	_pickup("hard_drive", "HD", Vector3(160, 10.0, 1.0), g)
	g.get_child(g.get_child_count() - 1).name = "HardDrive"


# ---------------------------------------------------------------- the career (Oct 15)
## The five lunch tables: their long top edges grind (Y), and each has the
## career's invisible slide zone over its top (career_trigger.gd, "slide":
## grinding an edge or powersliding across the top counts). The zones only
## work in career runs; the edges are there in every run.
func _lunch_tables(g0: Node) -> void:
	var g := _group("LunchTables", g0)
	var k := 0
	for p: Vector3 in LUNCH_TABLES:
		k += 1
		for s: float in [-1.0, 1.0]:
			_edge(Vector3(-6.0, 3.0, s * 2.5), Vector3(6.0, 3.0, s * 2.5), Transform3D(Basis.IDENTITY, p), "LUNCH TABLE", g)
		var t := Area3D.new()
		t.name = "TableSlide%d" % k
		t.set_script(load("res://scripts/stunt/career_trigger.gd"))
		t.set("object_id", "table_%d" % k)
		t.set("mode", "slide")
		t.set("size", Vector3(12.6, 2.4, 5.6))
		t.set("marker_text", "LUNCH TABLE %d" % k)
		t.position = p + Vector3(0, 3.0, 0)
		_own(t, g)


## A named gap (scripts/stunt/stunt_gap.gd, scores in every run): leave
## `take` in the air (or grinding) and land, or grind, in `land` within
## `max_s` seconds. The boxes are in the gap node's space (at `at`, turned
## `yaw`).
func _gap(node_name: String, gap_name: String, points: int, take: AABB, land: AABB, parent: Node, at := Vector3.ZERO, yaw := 0.0, max_s := 3.0) -> void:
	var gp := Node3D.new()
	gp.name = node_name
	gp.set_script(load("res://scripts/stunt/stunt_gap.gd"))
	gp.set("gap_name", gap_name)
	gp.set("points", points)
	gp.set("max_seconds", max_s)
	gp.set("takeoff", take)
	gp.set("landing", land)
	gp.position = at
	gp.rotation.y = yaw
	_own(gp, parent)


## An AABB from its bounds.
func _ab(x0: float, x1: float, y0: float, y1: float, z0: float, z1: float) -> AABB:
	return AABB(Vector3(x0, y0, z0), Vector3(x1 - x0, y1 - y0, z1 - z0))


func _gaps(g0: Node) -> void:
	var g := _group("Gaps", g0)
	# The dumpster launch onto bus A's roof.
	_gap("GapDumpster", "Dumpster Dive", 1000, _ab(155.5, 164.5, 6.5, 11.5, -84.0, -77.0), _ab(155.5, 164.5, 8.3, 12.5, -72.0, -40.0), g)
	# Bus A's roof across to bus B's.
	_gap("GapBusRoofs", "Bus Roof Transfer", 1500, _ab(155.5, 164.5, 8.3, 12.5, -50.0, -36.5), _ab(155.5, 164.5, 8.3, 12.5, -32.0, 0.0), g)
	# Over the dry fountain: up the rim's outer slope and jump it, over the
	# basin, down past the rim on the far side. Four ways across (the line
	# from the start ramp is the south one; the west and east planters line
	# up with the west and east ones). Zones in the gap's space: at the
	# fountain's centre, -z across it; the four don't overlap where it
	# counts, so one jump scores it once. (Not landing in the basin;
	# grinding round the lip doesn't count.)
	for th: float in [90.0, 270.0, 0.0, 180.0]:
		var a := deg_to_rad(th)
		var d := -Vector3(cos(a), 0, sin(a))
		_gap("GapFountain%d" % int(th), "Fountain Gap", 1000, _ab(-6.5, 6.5, 1.0, 8.0, 8.6, 16.0), _ab(-8.5, 8.5, -0.5, 4.5, -23.5, -10.5), g, FC, _yaw_to(d))
	for gp in g.get_children():
		if str(gp.name).begins_with("GapFountain"):
			gp.set("grind_lands", false)
	# Through the uprights: over a crossbar from the field, landing in the
	# end zone behind it (or grind the bar and drop off the back).
	_gap("GapFieldGoalE", "Field Goal", 1500, _ab(28.8, 31.2, 7.9, 17.0, 145.4, 158.6), _ab(32.0, 66.0, -0.5, 4.0, 136.0, 168.0), g)
	_gap("GapFieldGoalW", "Field Goal", 1500, _ab(-51.2, -48.8, 7.9, 17.0, 145.4, 158.6), _ab(-86.0, -52.0, -0.5, 4.0, 136.0, 168.0), g)
