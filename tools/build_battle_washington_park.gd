extends "res://tools/arena_kit.gd"
## Battlesville arena 3: Washington Park, "Monumental Disaster" (Rauel's
## Battlesville doc, arena 3; concept-art direction A3). A city park on a
## hill, its monuments coming down, after the rain. Nine districts:
##   the monument plaza in the middle: the toppled obelisk lies from the
##     raised pedestal (the high platform, 5 m) south to the ring path as a
##     long ramp, a fallen facing slab leans down north towards the courts;
##     the pedestal is an old memorial arch, so the plaza's east and west
##     halves still cross underneath it (loose blocks over both mouths)
##   the paved ring path round the plaza (the permanent loop)
##   the tennis courts north: two courts end to end (the longest lanes),
##     chain-link round them, bent open at the SW and NE corners and in the
##     middle of the south side, sagging nets you cross slowly, puddles
##   the white stone pavilion north-east: columns over picnic tables, a
##     rubble ramp up to the flat roof from the east playground (special
##     charge up there) and a fallen roof section down the back into the
##     courts; loose ceiling tiles come down inside
##   the west and east playgrounds: play towers (a ramp up, a slide down,
##     a launch lip on the east deck), crawl tubes with two exits, swings,
##     a collapsed climbing dome, spring riders, a sandbox, a torn net
##     lying in the grass and wet rubber (slow, slippery)
##   the north lawn: the soldiers' memorial inside a clipped-hedge garden,
##     a giant lost frisbee, a broken boundary fence over the drop
##   the parking lot (the entrance, south-west): rusted cars, three of
##     them leaking fuel (they go up when you get close: smoke, a hiss,
##     then a burst), the health bay inside concrete barriers, bumps,
##     dumpsters, a maintenance cart
##   the south paths: the dry fountain roundabout (turbo at the junction),
##     the obelisk's broken top and its pyramid lying on the lawn
##   the dry reflecting pool south-east: a 2 m-deep basin you drive along
##     (in and out by ramps at both ends), puddles in it
## The park sits on a hill: a stone retaining wall with iron railings all
## round, broken in two places (lethal, marked) above the street below.
## Spawns: parking, north lawn, the far tennis corner, the south pool path.
## The doc's 90 x 75 m at about 1.9x: 172 x 144.
## Run: godot --headless --path . --script res://tools/build_battle_washington_park.gd

const CP := preload("res://tools/concept_parts.gd")

const X0 := -86.0
const X1 := 86.0
const Z0 := -72.0
const Z1 := 72.0
const PED := 10.0          # the pedestal: half size
const PED_H := 5.0         # its top (the high platform)
const ARCH := 4.5          # the arch passage: half width (along z)
const ARCH_H := 3.8        # its crown
const ROOF_Y := 5.5        # the pavilion roof
const PAV := Rect2(56, -62, 20, 16)
const DECK_Y := 3.0        # play tower decks
const POOL := Rect2(12, 44, 60, 14)
const POOL_Y := -2.0
const OUT_Y := -12.0       # the street below the park
const GAP_W := Vector2(-52, -42)   # the broken boundary: west (z range)
const GAP_E := Vector2(36, 46)     # and east (z range)

var lawn: ShaderMaterial
var asphalt: StandardMaterial3D
var paving: ShaderMaterial
var granite: ShaderMaterial
var obelisk_m: ShaderMaterial
var wall_m: ShaderMaterial
var white_stone: StandardMaterial3D
var concrete: StandardMaterial3D
var bronze: StandardMaterial3D
var iron: StandardMaterial3D
var hedge_m: ShaderMaterial
var wood: StandardMaterial3D
var water_m: ShaderMaterial
var rubble_m: StandardMaterial3D
var chunks: Array = []
## Lamp posts, benches and trees are collected and batched at the end.
var lamp_pos: Array = []
var bench_xf: Array = []
var tree_pos: Array = []


func _configure() -> void:
	OUT = "res://scenes/battle/washington_park.tscn"
	TRACK_ID = "battle_washington_park"
	TRACK_NAME = "Washington Park"
	ARENA = true
	USE_TERRAIN = false
	SUN = {"color": Color(1.0, 0.96, 0.9), "energy": 1.2, "rot": Vector3(-50, 150, 0)}
	SKY = {"top": Color(0.42, 0.56, 0.74), "horizon": Color(0.76, 0.8, 0.84), "ground": Color(0.3, 0.33, 0.28)}
	LOOK = {"sky": "kloppenheim_07_puresky", "sky_energy": 1.9, "sun_energy": 1.5, "warmth": 0.12, "haze": 0.0009, "saturation": 1.18, "ao": 2.2, "min_sun": 44.0}


func _features() -> void:
	var g := _group("Park")
	lawn = ShaderMaterial.new()
	lawn.shader = load("res://shaders/lawn.gdshader")
	lawn.set_shader_parameter("grass_a", Color(0.4, 0.62, 0.22))
	lawn.set_shader_parameter("grass_b", Color(0.24, 0.44, 0.14))
	lawn.set_shader_parameter("stripe", 12.0)
	asphalt = _tex_mat(Color(0.3, 0.3, 0.31), "asphalt", 0.1, 0.55)
	paving = CP.blocks(Color(0.7, 0.68, 0.64), Color(0.6, 0.58, 0.55), Color(0.36, 0.35, 0.34), Vector2(2.6, 2.6), 0.07)
	granite = CP.blocks(Color(0.68, 0.67, 0.65), Color(0.57, 0.57, 0.56), Color(0.32, 0.32, 0.33), Vector2(3.2, 1.25), 0.06)
	obelisk_m = CP.blocks(Color(0.8, 0.78, 0.74), Color(0.7, 0.68, 0.65), Color(0.42, 0.41, 0.4), Vector2(3.5, 1.75), 0.05)
	wall_m = CP.blocks(Color(0.56, 0.54, 0.5), Color(0.46, 0.45, 0.42), Color(0.27, 0.26, 0.25), Vector2(1.8, 0.8), 0.07)
	white_stone = _tex_mat(Color(0.93, 0.92, 0.88), "stone", 0.14, 0.85)
	concrete = _tex_mat(Color(0.66, 0.65, 0.62), "sand", 0.15, 0.9)
	bronze = _mat(Color(0.3, 0.46, 0.36), 0.42, 0.75)
	iron = _mat(Color(0.09, 0.1, 0.09), 0.5, 0.6)
	hedge_m = ShaderMaterial.new()
	hedge_m.shader = load("res://shaders/topiary.gdshader")
	wood = _tex_mat(Color(0.62, 0.42, 0.25), "planks", 0.3, 0.8)
	water_m = ShaderMaterial.new()
	water_m.shader = load("res://shaders/water.gdshader")
	water_m.set_shader_parameter("shallow", Color(0.3, 0.7, 0.78))
	water_m.set_shader_parameter("deep", Color(0.1, 0.36, 0.5))
	rubble_m = _tex_mat(Color(0.6, 0.59, 0.56), "stone", 0.25)
	chunks = [CP.chunk_mesh(3101), CP.chunk_mesh(3102), CP.chunk_mesh(3103), CP.boulder_mesh(3104)]
	_ground(g)
	_boundary(g)
	_outside(g)
	_paths(g)
	_plaza(g)
	_monument(g)
	_courts(g)
	_pavilion(g)
	_west_play(g)
	_east_play(g)
	_north_lawn(g)
	_parking(g)
	_south_paths(g)
	_pool(g)
	_dressing(g)
	_spawns(g)
	_pickups(g)
	_navs(g)
	_manager("BattleManager", "res://scripts/battle/battle_manager.gd", {
		"arena_id": "washington_park", "arena_name": "Washington Park", "arena_title": "Monumental Disaster",
		"music_track": "park", "kill_height": -7.0})


# ---------------------------------------------------------------- helpers
## A collision box with no mesh (its look is built separately).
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


## A big round slab you drive on (the plaza, the fountain roundabout).
func _disc(node_name: String, c: Vector3, r: float, top: float, mat: Material, parent: Node, surface := "concrete") -> void:
	var sb := StaticBody3D.new()
	sb.name = node_name
	sb.position = Vector3(c.x, top - 0.2, c.z)
	sb.set_meta("surface", surface)
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = r
	sh.height = 0.4
	cs.shape = sh
	sb.add_child(cs)
	sb.add_child(_mi("Mesh", _cyl(r, 0.4, -1.0, 72), mat))
	_own(sb, parent)


## A slab ramp: the collision is a wedge (like _kicker: its low edge at
## `foot`, rising to `height` over `length`, driven up facing `yaw`); the
## look is a tilted slab `thick` deep whose top is the ramp, with a rubble
## fill under its high end (so the solid wedge is never invisible).
func _slab_ramp(node_name: String, foot: Vector3, yaw: float, length: float, width: float, height: float, slab: Material, fill: Material, parent: Node, surface := "concrete", thick := 1.4) -> void:
	var w := width * 0.5
	var pts := PackedVector3Array([
		Vector3(-w, 0, 0), Vector3(w, 0, 0), Vector3(-w, 0, -length), Vector3(w, 0, -length),
		Vector3(-w, height, -length), Vector3(w, height, -length)])
	var b := Basis(Vector3.UP, yaw)
	var sb := StaticBody3D.new()
	sb.name = node_name
	sb.transform = Transform3D(b, foot)
	sb.set_meta("surface", surface)
	var cs := CollisionShape3D.new()
	var shape := ConvexPolygonShape3D.new()
	shape.points = pts
	cs.shape = shape
	sb.add_child(cs)
	var a := atan2(height, length)
	var n := Vector3(0, cos(a), sin(a))
	var bx := Basis(Vector3.RIGHT, n, Vector3(0, -sin(a), cos(a)))
	var top_mid := Vector3(0, height * 0.5, -length * 0.5)
	var slab_len := sqrt(length * length + height * height)
	sb.add_child(_mi("Slab", _box(Vector3(width, thick, slab_len)), slab, Transform3D(bx, top_mid - n * thick * 0.5)))
	if fill:
		var fi := PackedVector3Array([
			Vector3(-w + 0.25, -0.1, -0.2), Vector3(w - 0.25, -0.1, -0.2), Vector3(-w + 0.25, -0.1, -length), Vector3(w - 0.25, -0.1, -length),
			Vector3(-w + 0.25, height - 0.35, -length), Vector3(w - 0.25, height - 0.35, -length)])
		sb.add_child(_mi("Fill", _hull_mesh(fi), fill))
	_own(sb, parent)


## Granite rubble: chunks with box colliders (cover), `size` across.
func _rubble(node_name: String, at: Vector3, size: float, parent: Node, n := 3, mat: Material = null) -> void:
	var m := mat if mat else granite
	for i in n:
		var s := size * rng.randf_range(0.55, 1.0)
		var off := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) * size * 0.5 if i > 0 else Vector3.ZERO
		var p := at + off
		var yaw := rng.randf() * TAU
		var hgt := s * rng.randf_range(0.5, 0.75)
		var xf := Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(s, hgt / 0.75, s * 0.9)), p + Vector3.DOWN * 0.1)
		_own(_mi(node_name + "Chunk", chunks[i % chunks.size()], m, xf), parent)
		if s > 1.0:
			_col_box(node_name + "Col", Vector3(s * 0.8, hgt * 0.95, s * 0.75), Transform3D(Basis(Vector3.UP, yaw), p + Vector3.UP * hgt * 0.45), parent, "concrete")


## Flat bits of broken stone lying on a floor (looks only, too thin to
## matter): `n` within `r` of `at`.
func _shards(node_name: String, at: Vector3, r: float, n: int, parent: Node, mat: Material = null) -> void:
	var xf: Array = []
	for i in n:
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * r
		var s := rng.randf_range(0.3, 0.9)
		xf.append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.2, 0.2), rng.randf() * TAU, rng.randf_range(-0.2, 0.2))) * Basis.from_scale(Vector3(s, 0.12, s * 0.7)), at + Vector3(cos(a) * d, 0.04, sin(a) * d)))
	_scatter(node_name, _box(Vector3.ONE), mat if mat else rubble_m, xf, [], parent)


## A park bench (solid: cover), facing `yaw` (the way you'd sit).
func _bench(at: Vector3, yaw: float, parent: Node) -> void:
	var b := Basis(Vector3.UP, yaw)
	bench_xf.append(Transform3D(b, at))
	_col_box("Bench", Vector3(4.2, 1.5, 1.4), Transform3D(b, at + Vector3.UP * 0.75), parent, "wood")


func _flush_benches(parent: Node) -> void:
	var slats: Array = []
	var legs: Array = []
	for t: Transform3D in bench_xf:
		for k in 3:
			slats.append(t * Transform3D(Basis.from_scale(Vector3(4.0, 0.1, 0.32)), Vector3(0, 0.95, -0.35 + k * 0.38)))
		for k in 2:
			slats.append(t * Transform3D(Basis(Vector3.RIGHT, -0.25) * Basis.from_scale(Vector3(4.0, 0.3, 0.08)), Vector3(0, 1.35 + k * 0.32, 0.62)))
		for s: float in [-1.7, 1.7]:
			legs.append(t * Transform3D(Basis.from_scale(Vector3(0.14, 1.0, 1.2)), Vector3(s, 0.5, 0.1)))
			legs.append(t * Transform3D(Basis.from_scale(Vector3(0.14, 0.9, 0.1)), Vector3(s, 1.4, 0.66)))
	_scatter("BenchSlats", _box(Vector3.ONE), wood, slats, [], parent)
	_scatter("BenchLegs", _box(Vector3.ONE), iron, legs, [], parent)


## A lamp post (solid pole) at `at`.
func _lamp(at: Vector3, parent: Node) -> void:
	lamp_pos.append(at)
	_col_cyl("LampPost", 0.22, 8.0, at + Vector3.UP * 4.0, parent)


func _flush_lamps(parent: Node) -> void:
	var poles: Array = []
	var bases: Array = []
	var glass: Array = []
	var caps: Array = []
	for p: Vector3 in lamp_pos:
		poles.append(Transform3D(Basis.from_scale(Vector3(0.18, 8.0, 0.18)), p + Vector3.UP * 4.0))
		bases.append(Transform3D(Basis.from_scale(Vector3(0.45, 1.4, 0.45)), p + Vector3.UP * 0.7))
		glass.append(Transform3D(Basis.from_scale(Vector3(0.75, 1.1, 0.75)), p + Vector3.UP * 8.55))
		caps.append(Transform3D(Basis.from_scale(Vector3(1.0, 0.5, 1.0)), p + Vector3.UP * 9.3))
	var green := _mat(Color(0.12, 0.2, 0.16), 0.45, 0.6)
	_scatter("LampPoles", _cyl(1.0, 1.0, -1.0, 8), green, poles, [], parent)
	_scatter("LampBases", _cyl(1.0, 1.0, 0.7, 8), green, bases, [], parent)
	_scatter("LampGlass", _box(Vector3.ONE), _mat(Color(1.0, 0.9, 0.62), 0.3, 0.0, 1.6), glass, [], parent, false)
	_scatter("LampCaps", _cyl(0.2, 1.0, 1.0, 8), green, caps, [], parent)


## A park tree: a trunk you can hit, the crown high above the cars.
func _tree(at: Vector3, h: float) -> void:
	tree_pos.append([at, h])


func _flush_trees(parent: Node) -> void:
	var xf: Array = []
	var cols: Array = []
	for t: Array in tree_pos:
		var p: Vector3 = t[0]
		var h: float = t[1]
		var w := rng.randf_range(0.9, 1.1) * 0.8
		xf.append(Transform3D(Basis.from_scale(Vector3(w, 1.0, w) * h).rotated(Vector3.UP, rng.randf() * TAU), p))
		var v := rng.randf_range(0.85, 1.08)
		cols.append(Color(v, v, v * 0.95))
		if p.y > -1.0:
			# (the kit's trunks are about 0.155 of the height across, at
			# the root)
			_col_cyl("Trunk", 0.155 * h * w, 8.0, p + Vector3.UP * 4.0, parent)
	_kit_scatter("ParkTrees", [KIT_ROUND[1], KIT_ROUND[2]], xf, cols, parent, 1.0, true)


## A rusted abandoned car: a sloped hood you can drive up, a roof too
## high to (Meriden Square's wrecks, in park colours).
func _old_car(node_name: String, at: Vector3, yaw: float, col: Color, parent: Node) -> void:
	var body := _mat(col, 0.75, 0.35)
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
	var glass := _mat(Color(0.1, 0.13, 0.15), 0.2, 0.3)
	_own(_mi("Windscreen", _box(Vector3(hw * 2.0 - 1.0, 0.06, 2.3)), glass, Transform3D(b * Basis(Vector3.RIGHT, -0.93), at + b * Vector3(0, 3.82, -0.82))), g)
	for s: float in [-1.0, 1.0]:
		_own(_mi("SideGlass", _box(Vector3(0.06, 1.5, 3.6)), glass, Transform3D(b, at + b * Vector3(s * (hw - 0.27), 3.75, 1.6))), g)
		_own(_mi("Lamp", _box(Vector3(1.0, 0.5, 0.1)), _mat(Color(0.95, 0.9, 0.7), 0.3), Transform3D(b, at + b * Vector3(s * 1.7, 0.95, -5.82))), g)
	var tyre := _mat(Color(0.07, 0.07, 0.07), 0.9)
	var wheels: Array = []
	for s: float in [-1.0, 1.0]:
		for z: float in [-3.8, 3.6]:
			wheels.append(Transform3D(b * Basis(Vector3.FORWARD, PI * 0.5) * Basis.from_scale(Vector3(1.1, 0.7, 1.1)), at + b * Vector3(s * (hw - 0.1), 0.85, z)))
	_scatter("Wheels", _cyl(1.0, 1.0, -1.0, 14), tyre, wheels, [], g)
	var rp: Array = []
	for k in 6:
		rp.append(Transform3D(b * Basis.from_scale(Vector3(rng.randf_range(0.8, 2.0), rng.randf_range(0.4, 1.0), 0.04)), at + b * Vector3((1 if rng.randf() < 0.5 else -1) * (hw + 0.02), rng.randf_range(1.0, 2.2), rng.randf_range(-4, 4))))
	_scatter("Rust", _box(Vector3.ONE), _mat(Color(0.45, 0.22, 0.1), 0.95, 0.2), rp, [], g, false)


## One of the three that blow: an old car, a fuel puddle under it, a
## hazard light, and the set piece (scripts/battle/washington_park_blast.gd).
func _fuel_car(node_name: String, at: Vector3, yaw: float, col: Color, parent: Node) -> void:
	_old_car(node_name, at, yaw, col, parent)
	var puddle := _mat(Color(0.12, 0.1, 0.14, 0.75), 0.05, 0.4)
	_own(_mi("FuelPuddle", _cyl(3.2, 0.02, -1.0, 20), puddle, Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 1.5)).rotated(Vector3.UP, yaw), at + Vector3(0, 0.015, 0))), parent)
	var jerry := _mat(Color(0.85, 0.12, 0.08), 0.5, 0.2)
	var b := Basis(Vector3.UP, yaw)
	_own(_mi("FuelCan", _box(Vector3(1.0, 1.4, 0.5)), jerry, Transform3D(b, at + b * Vector3(3.4, 0.7, 2.0))), parent)
	var bl := Node3D.new()
	bl.name = node_name + "Fuse"
	bl.set_script(load("res://scripts/battle/washington_park_blast.gd"))
	bl.set("kind", "car")
	bl.set("trigger", 8.0)
	bl.set("radius", 10.0)
	bl.set("damage", 26.0)
	bl.set("knock", 13.0)
	bl.set("warn", 1.7)
	bl.set("rearm", 28.0)
	bl.position = at
	_own(bl, parent)


## Loose tiles / a loose block over a spot (`piece` hangs `drop` above the
## floor at `at`), set off by a car underneath.
func _loose(node_name: String, at: Vector3, drop: float, piece: Mesh, mat: Material, parent: Node, dmg := 18.0, reach := 4.0) -> void:
	var bl := Node3D.new()
	bl.name = node_name
	bl.set_script(load("res://scripts/battle/washington_park_blast.gd"))
	bl.set("kind", "drop")
	bl.set("trigger", reach)
	bl.set("radius", reach)
	bl.set("damage", dmg)
	bl.set("knock", 6.0)
	bl.set("warn", 1.3)
	bl.set("rearm", 16.0)
	bl.set("drop_height", drop)
	bl.position = at
	bl.add_child(_mi("Piece", piece, mat, Transform3D(Basis.IDENTITY, Vector3.UP * drop)))
	_own(bl, parent)


## A clipped hedge from a to b (along x or z), `h` tall.
func _hedge(node_name: String, a: Vector2, b: Vector2, parent: Node, h := 2.2, t := 1.6) -> Transform3D:
	var along_x := absf(b.x - a.x) > absf(b.y - a.y)
	var length := a.distance_to(b)
	var c := (a + b) * 0.5
	var size := Vector3(length, h, t) if along_x else Vector3(t, h, length)
	var xf := Transform3D(Basis.IDENTITY, Vector3(c.x, h * 0.5, c.y))
	_col_box(node_name, size, xf, parent, "grass")
	return Transform3D(Basis.from_scale(size), xf.origin)


## A crawl tube (two open ends) along x or z: the floor is the ground.
func _tunnel(node_name: String, c: Vector3, along_x: bool, length: float, col: Color, parent: Node) -> void:
	var g := _group(node_name, parent)
	var r := 3.2
	var cy := 1.8
	var b := Basis(Vector3.BACK, PI * 0.5) if along_x else Basis(Vector3.RIGHT, PI * 0.5)
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = length
	m.radial_segments = 28
	m.cap_top = false
	m.cap_bottom = false
	var mat := _mat(col, 0.55, 0.2)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_own(_mi("Tube", m, mat, Transform3D(b, c + Vector3.UP * cy)), g)
	# Corrugation rings and the rims.
	var rings: Array = []
	var n := int(length / 1.2)
	for i in n + 1:
		var k := -length * 0.5 + length * float(i) / n
		var off := Vector3(k, 0, 0) if along_x else Vector3(0, 0, k)
		rings.append(Transform3D(b * Basis.from_scale(Vector3(1.0, 0.12 if i == 0 or i == n else 0.05, 1.0)), c + Vector3.UP * cy + off))
	var tor := TorusMesh.new()
	tor.inner_radius = r - 0.05
	tor.outer_radius = r + 0.22
	tor.rings = 28
	tor.ring_segments = 6
	_scatter(node_name + "Rings", tor, _mat(col.darkened(0.25), 0.5, 0.3), rings, [], g)
	# Collision: the walls and the roof (inside: 5.3 m across at the floor).
	var side := Vector3(length, 3.6, 0.5) if along_x else Vector3(0.5, 3.6, length)
	for s: float in [-1.0, 1.0]:
		var o := Vector3(0, 1.8, s * 2.95) if along_x else Vector3(s * 2.95, 1.8, 0)
		_col_box(node_name + "Wall", side, Transform3D(Basis.IDENTITY, c + o), g, "metal")
	_col_box(node_name + "Roof", Vector3(length, 0.6, 5.0) if along_x else Vector3(5.0, 0.6, length), Transform3D(Basis.IDENTITY, c + Vector3.UP * 4.7), g, "metal")
	_light(node_name + "Glow", c + Vector3.UP * 2.6, Color(1.0, 0.85, 0.6), 1.2, 9.0, g)


## A play tower: a deck on posts, a canopy, a ramp up one side and a
## slide down the other (both along z: ramp from +z, slide to -z unless
## `flip`).
func _play_tower(node_name: String, c: Vector3, flip: bool, deck_col: Color, roof_col: Color, slide_col: Color, parent: Node, panels: Array = [-1.0, 1.0]) -> void:
	var g := _group(node_name, parent)
	var plank := _tex_mat(deck_col, "planks", 0.35, 0.8)
	_floor(node_name + "Deck", Rect2(c.x - 6, c.z - 6, 12, 12), DECK_Y, plank, g, "wood", 0.5)
	var post_m := _mat(roof_col.darkened(0.15), 0.5, 0.3)
	var posts: Array = []
	for sx: float in [-5.6, 5.6]:
		for sz: float in [-5.6, 5.6]:
			_col_cyl(node_name + "Post", 0.4, DECK_Y + 5.0, c + Vector3(sx, (DECK_Y + 5.0) * 0.5, sz), g)
			posts.append(Transform3D(Basis.from_scale(Vector3(0.4, DECK_Y + 5.0, 0.4)), c + Vector3(sx, (DECK_Y + 5.0) * 0.5, sz)))
	_scatter(node_name + "Posts", _cyl(1.0, 1.0, -1.0, 10), post_m, posts, [], g)
	# The canopy: a peaked roof high over the deck.
	var roof := _mat(roof_col, 0.6, 0.1)
	var rp := PackedVector3Array([
		Vector3(-6.6, 0, -6.6), Vector3(6.6, 0, -6.6), Vector3(-6.6, 0, 6.6), Vector3(6.6, 0, 6.6), Vector3(0, 3.0, 0)])
	_own(_mi("Canopy", _hull_mesh(rp), roof, Transform3D(Basis.IDENTITY, c + Vector3.UP * (DECK_Y + 5.0))), g)
	_own(_mi("Flag", _box(Vector3(0.08, 1.2, 1.8)), _mat(Color(1.0, 0.85, 0.15), 0.6), Transform3D(Basis.IDENTITY, c + Vector3(0, DECK_Y + 9.0, 0.9))), g)
	# Railing panels along the deck sides (looks; low).
	var panel := _mat(slide_col.lightened(0.15), 0.55, 0.1)
	for s: float in panels:
		_solid_box("SidePanel", Vector3(0.15, 1.0, 7.0), Transform3D(Basis.IDENTITY, c + Vector3(s * 5.95, DECK_Y + 0.5, 0)), panel, g, "wood")
	var sgn := -1.0 if flip else 1.0
	# The ramp up (planks) and the slide down (plastic: slippery).
	_kicker(node_name + "Ramp", c + Vector3(0, 0, sgn * 18.0), 0.0 if not flip else PI, 12.0, 7.0, DECK_Y, plank, g, 0.0, "wood")
	_kicker(node_name + "Slide", c + Vector3(0, 0, -sgn * 18.0), PI if not flip else 0.0, 12.0, 6.0, DECK_Y, _mat(slide_col, 0.3, 0.1), g, 0.0, "metal")
	var rail := _mat(slide_col.darkened(0.2), 0.3, 0.2)
	for s: float in [-1.0, 1.0]:
		var a := c + Vector3(s * 3.1, DECK_Y + 0.7, -sgn * 6.0)
		var b := c + Vector3(s * 3.1, 0.7, -sgn * 18.0)
		_tube(node_name + "SlideRail", [a, b], 0.16, rail, g)
		var ra := c + Vector3(s * 3.6, DECK_Y + 1.0, sgn * 6.0)
		var rb := c + Vector3(s * 3.6, 1.0, sgn * 18.0)
		_tube(node_name + "RampRail", [ra, rb], 0.1, iron, g)
		for k in 4:
			var p := ra.lerp(rb, float(k) / 3.0)
			_tube(node_name + "RampPost", [p, Vector3(p.x, p.y - 1.0, p.z)], 0.08, iron, g)


## A spring rider (solid).
func _spring_rider(at: Vector3, col: Color, parent: Node) -> void:
	_col_cyl("SpringRider", 0.8, 2.4, at + Vector3.UP * 1.2, parent)
	_own(_mi("Spring", _cyl(0.35, 1.0, -1.0, 8), iron, Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.5)), parent)
	_own(_mi("RiderBody", _sphere(0.9, 10), _mat(col, 0.45, 0.1), Transform3D(Basis.from_scale(Vector3(0.8, 0.7, 1.3)), at + Vector3.UP * 1.6)), parent)
	_own(_mi("RiderHead", _sphere(0.5, 8), _mat(col, 0.45, 0.1), Transform3D(Basis.IDENTITY, at + Vector3(0, 2.3, -0.9))), parent)
	_own(_mi("Handles", _box(Vector3(1.2, 0.12, 0.12)), iron, Transform3D(Basis.IDENTITY, at + Vector3(0, 2.4, -0.5))), parent)


## A collapsed climbing dome: a low solid hump with twisted bars over it.
func _dome(at: Vector3, r: float, parent: Node) -> void:
	var pts := PackedVector3Array()
	for i in 12:
		var a := TAU * i / 12.0
		pts.append(Vector3(cos(a) * r, 0, sin(a) * r))
		pts.append(Vector3(cos(a) * r * 0.6, r * 0.55, sin(a) * r * 0.6))
	pts.append(Vector3(0, r * 0.7, 0))
	var sb := StaticBody3D.new()
	sb.name = "Dome"
	sb.position = at
	sb.set_meta("surface", "metal")
	var cs := CollisionShape3D.new()
	var sh := ConvexPolygonShape3D.new()
	sh.points = pts
	cs.shape = sh
	sb.add_child(cs)
	sb.add_child(_mi("Mound", _hull_mesh(pts), _mat(Color(0.35, 0.3, 0.26), 0.95)))
	_own(sb, parent)
	var cols := [Color(0.9, 0.2, 0.15), Color(1.0, 0.75, 0.1), Color(0.2, 0.5, 0.9)]
	for k in 7:
		var a := TAU * k / 7.0 + rng.randf() * 0.3
		var arc: Array = []
		for j in 7:
			var t := float(j) / 6.0
			var ang := lerpf(0.0, PI, t)
			var rr := r * 1.02
			var dir := Vector3(cos(a), 0, sin(a))
			var p := at + dir * cos(ang) * rr + Vector3.UP * (sin(ang) * r * 0.72 + 0.1) + Vector3(sin(a), 0, -cos(a)) * sin(ang * 2.0) * 0.6
			arc.append(p)
		_tube("DomeBar", arc, 0.13, _mat(cols[k % 3], 0.4, 0.3), parent)


# ---------------------------------------------------------------- ground
func _ground(g0: Node) -> void:
	var g := _group("Ground", g0)
	_floor("Lawn", Rect2(X0, Z0, X1 - X0, POOL.position.y - Z0), -0.04, lawn, g, "grass")
	_floor("LawnS", Rect2(X0, POOL.end.y, X1 - X0, Z1 - POOL.end.y), -0.04, lawn, g, "grass")
	_floor("LawnW", Rect2(X0, POOL.position.y, POOL.position.x - X0, POOL.size.y), -0.04, lawn, g, "grass")
	_floor("LawnE", Rect2(POOL.end.x, POOL.position.y, X1 - POOL.end.x, POOL.size.y), -0.04, lawn, g, "grass")


# ---------------------------------------------------------------- the edge
## The retaining wall round the hilltop (its face goes all the way down to
## the street) with iron railings on top; two broken places over the drop.
func _boundary(g0: Node) -> void:
	var g := _group("Boundary", g0)
	# (its solid parts sit under a node named "Terrain": the chase camera
	# pulls in in front of anything there instead of looking through the
	# railings from outside)
	var solid := _group("Terrain", g)
	var t := 1.2
	var top := 1.2
	var h := top - OUT_Y
	# [a, b] along the inner edge; outward normal.
	var runs := [
		[Vector2(X0 - t, Z0), Vector2(X1 + t, Z0), Vector2(0, -1)],
		[Vector2(X0 - t, Z1), Vector2(X1 + t, Z1), Vector2(0, 1)],
		[Vector2(X0, Z0), Vector2(X0, GAP_W.x), Vector2(-1, 0)],
		[Vector2(X0, GAP_W.y), Vector2(X0, Z1), Vector2(-1, 0)],
		[Vector2(X1, Z0), Vector2(X1, GAP_E.x), Vector2(1, 0)],
		[Vector2(X1, GAP_E.y), Vector2(X1, Z1), Vector2(1, 0)],
	]
	var bars: Array = []
	var rails: Array = []
	var piers: Array = []
	var caps: Array = []
	for r in runs:
		var a: Vector2 = r[0]
		var b: Vector2 = r[1]
		var out: Vector2 = r[2]
		var along_x := absf(b.x - a.x) > absf(b.y - a.y)
		var length := a.distance_to(b)
		var c := (a + b) * 0.5 + out * t * 0.5
		var size := Vector3(length, h, t) if along_x else Vector3(t, h, length)
		_solid_box("Wall", size, Transform3D(Basis.IDENTITY, Vector3(c.x, OUT_Y + h * 0.5, c.y)), wall_m, solid, "concrete")
		caps.append(Transform3D(Basis.from_scale(size * Vector3(1, 0, 1) + Vector3(0.3, 0.18, 0.3)), Vector3(c.x, top + 0.09, c.y)))
		# The railing (solid: you see it, you can't drive through it).
		var rs := Vector3(length, 2.3, 0.12) if along_x else Vector3(0.12, 2.3, length)
		_col_box("Railing", rs, Transform3D(Basis.IDENTITY, Vector3(c.x, top + 1.15, c.y)), solid, "metal")
		var n := int(length / 0.55)
		for i in n + 1:
			var q := a.lerp(b, float(i) / n) + out * t * 0.5
			bars.append(Transform3D(Basis.from_scale(Vector3(0.05, 2.3, 0.05)), Vector3(q.x, top + 1.15, q.y)))
		for y: float in [top + 0.25, top + 2.15]:
			rails.append(Transform3D(Basis.from_scale(Vector3(length, 0.1, 0.1) if along_x else Vector3(0.1, 0.1, length)), Vector3(c.x, y, c.y)))
		var np := int(length / 14.0)
		for i in np + 1:
			var q := a.lerp(b, float(i) / maxf(np, 1)) + out * t * 0.5
			piers.append(Vector3(q.x, 0, q.y))
	_scatter("RailBars", _cyl(1.0, 1.0, -1.0, 5), iron, bars, [], g)
	_scatter("Rails", _box(Vector3.ONE), iron, rails, [], g)
	_scatter("WallCap", _box(Vector3.ONE), _mat(Color(0.62, 0.6, 0.56), 0.85), caps, [], g)
	var pier_xf: Array = []
	var finial: Array = []
	var points: Array = []
	# (pyramid caps: a car thrown up there slides off instead of perching)
	var pyr := PackedVector3Array([Vector3(-0.95, 0, -0.95), Vector3(0.95, 0, -0.95), Vector3(-0.95, 0, 0.95), Vector3(0.95, 0, 0.95), Vector3(0, 0.9, 0)])
	for p: Vector3 in piers:
		pier_xf.append(Transform3D(Basis.from_scale(Vector3(1.6, 3.6, 1.6)), p + Vector3.UP * 1.8))
		finial.append(Transform3D(Basis.from_scale(Vector3(1.9, 0.3, 1.9)), p + Vector3.UP * 3.75))
		points.append(Transform3D(Basis.IDENTITY, p + Vector3.UP * 3.9))
		_col_box("Pier", Vector3(1.6, 3.6, 1.6), Transform3D(Basis.IDENTITY, p + Vector3.UP * 1.8), solid, "concrete")
		var cap := StaticBody3D.new()
		cap.name = "PierTop"
		cap.position = p + Vector3.UP * 3.6
		var ccs := CollisionShape3D.new()
		var csh := ConvexPolygonShape3D.new()
		csh.points = PackedVector3Array([Vector3(-0.95, 0, -0.95), Vector3(0.95, 0, -0.95), Vector3(-0.95, 0, 0.95), Vector3(0.95, 0, 0.95), Vector3(0, 1.2, 0)])
		ccs.shape = csh
		cap.add_child(ccs)
		_own(cap, solid)
	_scatter("Piers", _box(Vector3.ONE), wall_m, pier_xf, [], g)
	_scatter("PierCaps", _box(Vector3.ONE), _mat(Color(0.62, 0.6, 0.56), 0.85), finial, [], g)
	_scatter("PierPoints", _hull_mesh(pyr), _mat(Color(0.62, 0.6, 0.56), 0.85), points, [], g)
	# The broken places: the wall's top fallen away to below the lawn, the
	# railing bent out, a red curb at the edge, rubble, a lethal drop.
	var stripe := _mat(Color(0.92, 0.18, 0.12), 0.6)
	var white := _mat(Color(0.95, 0.95, 0.92), 0.6)
	var gaps := [[Vector2(X0, (GAP_W.x + GAP_W.y) * 0.5), Vector2(-1, 0), absf(GAP_W.y - GAP_W.x)],
		[Vector2(X1, (GAP_E.x + GAP_E.y) * 0.5), Vector2(1, 0), absf(GAP_E.y - GAP_E.x)]]
	for gp in gaps:
		var c: Vector2 = gp[0]
		var out: Vector2 = gp[1]
		var w: float = gp[2]
		var along_x := absf(out.y) > 0.5
		var low := Vector3(w, -1.0 - OUT_Y, t) if along_x else Vector3(t, -1.0 - OUT_Y, w)
		var lc := c + out * t * 0.5
		_solid_box("BrokenWall", low, Transform3D(Basis.IDENTITY, Vector3(lc.x, OUT_Y + low.y * 0.5, lc.y)), wall_m, g, "concrete")
		# Red and white curb stripes along the edge (inside).
		var k := 0
		var s := -w * 0.5
		var tang := Vector2(1, 0) if along_x else Vector2(0, 1)
		while s < w * 0.5:
			var q := c + tang * (s + 0.5) - out * 0.5
			var size := Vector3(1.0, 0.05, 0.9) if along_x else Vector3(0.9, 0.05, 1.0)
			_own(_mi("Stripe", _box(size), stripe if k % 2 == 0 else white, Transform3D(Basis.IDENTITY, Vector3(q.x, 0.02, q.y))), g)
			s += 1.0
			k += 1
		_hazard("Drop", "lethal", Vector3(c.x + out.x * 6.5, OUT_Y * 0.5 - 0.6, c.y + out.y * 6.5), Vector3(w * 0.5 + 1.0, -OUT_Y * 0.5 - 0.2, 5.5) if along_x else Vector3(5.5, -OUT_Y * 0.5 - 0.2, w * 0.5 + 1.0), g)
		# Bent railing hanging over the drop, crumbled ends, rubble below.
		for e: float in [-1.0, 1.0]:
			var end := c + tang * e * w * 0.5
			for j in 4:
				var p := end - tang * e * (0.4 + j * 0.6)
				var dir := (Vector3.UP + Vector3(out.x, 0, out.y) * (0.9 + j * 0.4) + Vector3(tang.x, 0, tang.y) * e * 0.3).normalized()
				_tube("BentBar", [Vector3(p.x, top, p.y), Vector3(p.x, top, p.y) + dir * 2.0], 0.05, iron, g)
			# (rubble on the broken stub below the lip, not on the lawn: nothing
			# to get pinned against next to the drop)
			for j in 3:
				var q := end + out * rng.randf_range(0.3, 1.0) - tang * e * rng.randf_range(0.2, 1.4)
				_own(_mi("GapRubble", chunks[j % chunks.size()], wall_m, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * rng.randf_range(0.7, 1.2)), Vector3(q.x, -1.3, q.y))), g)
		for j in 6:
			var p := c + tang * rng.randf_range(-w * 0.5, w * 0.5) + out * rng.randf_range(2.0, 8.0)
			_own(_mi("FallenBlock", chunks[j % chunks.size()], wall_m, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * rng.randf_range(1.0, 2.2)), Vector3(p.x, OUT_Y, p.y))), g)
		# A warning sign either side, on the railing.
		for e: float in [-1.0, 1.0]:
			var p := c + tang * e * (w * 0.5 + 1.2) - out * 0.2
			var face := Basis.looking_at(Vector3(-out.x, 0, -out.y), Vector3.UP)
			_own(_mi("Sign", _box(Vector3(1.4, 1.4, 0.06)), _mat(Color(1.0, 0.8, 0.1), 0.6), Transform3D(face * Basis(Vector3.BACK, PI * 0.25), Vector3(p.x, 2.6, p.y))), g)
			_own(_mi("SignMark", _box(Vector3(0.18, 0.6, 0.07)), _mat(Color(0.1, 0.1, 0.1), 0.6), Transform3D(face, Vector3(p.x, 2.65, p.y) - Vector3(out.x, 0, out.y) * 0.01)), g)


# ---------------------------------------------------------------- below
func _outside(g0: Node) -> void:
	var g := _group("Below", g0)
	var grass := ShaderMaterial.new()
	grass.shader = load("res://shaders/lawn.gdshader")
	grass.set_shader_parameter("grass_a", Color(0.34, 0.52, 0.2))
	grass.set_shader_parameter("grass_b", Color(0.22, 0.38, 0.13))
	_own(_mi("LowGround", _box(Vector3(2600, 0.5, 2600)), grass, Transform3D(Basis.IDENTITY, Vector3(0, OUT_Y - 0.25, 0))), g)
	var road := _tex_mat(Color(0.27, 0.27, 0.28), "asphalt", 0.06, 0.6)
	var walk := _mat(Color(0.62, 0.61, 0.58), 0.9)
	var y := OUT_Y + 0.02
	# Streets round the hill, sidewalks.
	var streets := [Rect2(-200, -112, 400, 16), Rect2(-200, 98, 400, 16), Rect2(-122, -200, 16, 400), Rect2(108, -200, 16, 400)]
	for r: Rect2 in streets:
		_own(_mi("Street", _box(Vector3(r.size.x, 0.04, r.size.y)), road, Transform3D(Basis.IDENTITY, Vector3(r.get_center().x, y, r.get_center().y))), g)
		var grown := r.grow(3.0)
		_own(_mi("Walk", _box(Vector3(grown.size.x, 0.03, grown.size.y)), walk, Transform3D(Basis.IDENTITY, Vector3(grown.get_center().x, y - 0.01, grown.get_center().y))), g)
	# Dashes down the streets.
	var dash: Array = []
	var k := -190.0
	while k < 190.0:
		dash.append(Transform3D(Basis.from_scale(Vector3(4, 0.02, 0.4)), Vector3(k, y + 0.03, -104)))
		dash.append(Transform3D(Basis.from_scale(Vector3(4, 0.02, 0.4)), Vector3(k, y + 0.03, 106)))
		dash.append(Transform3D(Basis.from_scale(Vector3(0.4, 0.02, 4)), Vector3(-114, y + 0.03, k)))
		dash.append(Transform3D(Basis.from_scale(Vector3(0.4, 0.02, 4)), Vector3(116, y + 0.03, k)))
		k += 10.0
	_scatter("Dashes", _box(Vector3.ONE), _mat(Color(0.9, 0.8, 0.3), 0.7), dash, [], g, false)
	# Parked cars along the curbs.
	var cars: Array = []
	var ccols: Array = []
	for i in 46:
		var side := i % 4
		var along := rng.randf_range(-170, 170)
		var p := Vector3.ZERO
		var b := Basis.IDENTITY
		match side:
			0: p = Vector3(along, OUT_Y + 1.1, -98.5)
			1: p = Vector3(along, OUT_Y + 1.1, 99.5)
			2: p = Vector3(-107.5, OUT_Y + 1.1, along)
			_: p = Vector3(109.5, OUT_Y + 1.1, along)
		if side >= 2:
			b = Basis(Vector3.UP, PI * 0.5)
		cars.append(Transform3D(b * Basis.from_scale(Vector3(10.5, 2.2, 4.6)), p))
		ccols.append(Color.from_hsv(rng.randf(), rng.randf_range(0.2, 0.7), rng.randf_range(0.4, 0.85)))
	_scatter("StreetCars", _box(Vector3.ONE), _vertex_color_mat(0.4), cars, ccols, g)
	# New England houses: clapboard boxes and gable roofs, in rows behind
	# the sidewalks, a white church with a steeple.
	var hx: Array = []
	var hc: Array = []
	var roofs: Array = []
	var rc: Array = []
	var walls := [Color(0.95, 0.94, 0.9), Color(0.92, 0.84, 0.55), Color(0.62, 0.22, 0.18), Color(0.5, 0.62, 0.72), Color(0.72, 0.78, 0.66), Color(0.86, 0.86, 0.84)]
	for side in 4:
		var along := -180.0
		while along < 180.0:
			var depth := rng.randf_range(132.0, 146.0)
			var w := rng.randf_range(16, 24)
			var d := rng.randf_range(16, 22)
			var hh := rng.randf_range(11, 16)
			var p := Vector3.ZERO
			var yaw := 0.0
			match side:
				0: p = Vector3(along, OUT_Y, -depth)
				1: p = Vector3(along, OUT_Y, depth)
				2:
					p = Vector3(-depth, OUT_Y, along)
					yaw = PI * 0.5
				_:
					p = Vector3(depth, OUT_Y, along)
					yaw = PI * 0.5
			var b := Basis(Vector3.UP, yaw)
			hx.append(Transform3D(b * Basis.from_scale(Vector3(w, hh, d)), p + Vector3.UP * hh * 0.5))
			hc.append(walls[rng.randi() % walls.size()])
			roofs.append(Transform3D(b * Basis.from_scale(Vector3(w + 1.2, hh * 0.55, d + 1.0)), p + Vector3.UP * (hh + hh * 0.275)))
			rc.append(Color.from_hsv(rng.randf_range(0.0, 0.1), rng.randf_range(0.1, 0.4), rng.randf_range(0.18, 0.35)))
			along += w + rng.randf_range(8, 16)
	_scatter("Houses", _box(Vector3.ONE), _vertex_color_mat(0.85), hx, hc, g)
	var prism := PrismMesh.new()
	prism.size = Vector3.ONE
	_scatter("HouseRoofs", prism, _vertex_color_mat(0.8), roofs, rc, g)
	var church := Vector3(-30, OUT_Y, -150)
	_own(_mi("Church", _box(Vector3(22, 18, 40)), _mat(Color(0.96, 0.95, 0.92), 0.8), Transform3D(Basis.IDENTITY, church + Vector3(0, 9, -10))), g)
	_own(_mi("ChurchRoof", prism, _mat(Color(0.25, 0.25, 0.28), 0.8), Transform3D(Basis.from_scale(Vector3(24, 10, 42)), church + Vector3(0, 23, -10))), g)
	_own(_mi("Tower", _box(Vector3(9, 30, 9)), _mat(Color(0.96, 0.95, 0.92), 0.8), Transform3D(Basis.IDENTITY, church + Vector3(0, 15, 14))), g)
	_own(_mi("Belfry", _box(Vector3(7, 7, 7)), _mat(Color(0.94, 0.93, 0.9), 0.8), Transform3D(Basis.IDENTITY, church + Vector3(0, 33.5, 14))), g)
	_own(_mi("Spire", _cyl(4.6, 22, 0.05, 8), _mat(Color(0.95, 0.95, 0.93), 0.7), Transform3D(Basis.IDENTITY, church + Vector3(0, 48, 14))), g)
	# A downtown skyline far off to the north-east.
	var sky: Array = []
	var sc: Array = []
	for i in 22:
		var a := rng.randf_range(-1.1, -0.3)
		var r := rng.randf_range(480, 620)
		var hh := rng.randf_range(40, 115)
		sky.append(Transform3D(Basis(Vector3.UP, rng.randf() * PI) * Basis.from_scale(Vector3(rng.randf_range(25, 50), hh, rng.randf_range(25, 50))), Vector3(sin(a) * r, OUT_Y + hh * 0.5, -cos(a) * r)))
		sc.append(Color.from_hsv(0.58, rng.randf_range(0.05, 0.2), rng.randf_range(0.5, 0.72)))
	_scatter("Skyline", _box(Vector3.ONE), _vertex_color_mat(0.5), sky, sc, g, false)
	var gold := _mat(Color(0.95, 0.75, 0.3), 0.3, 0.9)
	_own(_mi("Dome", _sphere(14, 16), gold, Transform3D(Basis.from_scale(Vector3(1, 1.2, 1)), Vector3(300, OUT_Y + 72, -470))), g)
	_own(_mi("DomeBase", _cyl(15, 50, -1.0, 16), _mat(Color(0.82, 0.78, 0.7), 0.8), Transform3D(Basis.IDENTITY, Vector3(300, OUT_Y + 40, -470))), g)
	# Trees down there (big round crowns), between the street and houses
	# and on the slope below the wall.
	for i in 120:
		var a := rng.randf() * TAU
		var r := rng.randf_range(96.0, 175.0) if i < 90 else rng.randf_range(92.0, 98.0)
		var p := Vector3(cos(a) * r, OUT_Y, sin(a) * r * 0.85)
		if absf(p.x) < 92.0 and absf(p.z) < 80.0:
			continue
		var on_road := false
		for st: Rect2 in streets:
			if st.grow(4.0).has_point(Vector2(p.x, p.z)):
				on_road = true
		if on_road:
			continue
		_tree(p, rng.randf_range(16, 24))


# ---------------------------------------------------------------- paths
func _paths(g0: Node) -> void:
	var g := _group("Paths", g0)
	# The paved ring round the plaza (the loop that's always open).
	_floor("RingN", Rect2(-41, -41, 82, 10), 0.0, asphalt, g, "asphalt", 0.3)
	_floor("RingS", Rect2(-41, 31, 82, 10), 0.0, asphalt, g, "asphalt", 0.3)
	_floor("RingW", Rect2(-41, -31, 10, 62), 0.0, asphalt, g, "asphalt", 0.3)
	_floor("RingE", Rect2(31, -31, 10, 62), 0.0, asphalt, g, "asphalt", 0.3)
	# The perimeter walks (east and west) and the south pool path.
	var walk := _tex_mat(Color(0.56, 0.54, 0.5), "sand", 0.12, 0.8)
	_floor("WalkW", Rect2(-83, -64, 8, 105), -0.012, walk, g, "concrete", 0.3)
	_floor("WalkE", Rect2(77, -40, 8, 98.7), -0.012, walk, g, "concrete", 0.3)
	_floor("WalkS", Rect2(2, 58.7, 84, 10.3), -0.012, walk, g, "concrete", 0.3)
	_floor("WalkPoolN", Rect2(8, 41, 69, 3), -0.012, walk, g, "concrete", 0.3)
	_floor("WalkPoolW", Rect2(8, 44, 4, 14.7), -0.012, walk, g, "concrete", 0.3)
	_floor("WalkPoolE", Rect2(72, 44, 5, 14.7), -0.012, walk, g, "concrete", 0.3)
	_floor("SpokeParking", Rect2(-41, 53, 13, 8), -0.012, walk, g, "concrete", 0.3)
	_floor("SpokeWest", Rect2(-75, -2, 34, 7), -0.012, walk, g, "concrete", 0.3)
	_floor("SpokeEast", Rect2(41, -4, 36, 7), -0.012, walk, g, "concrete", 0.3)
	# Wet patches on the asphalt (the rain's just stopped).
	var wet := _mat(Color(0.14, 0.15, 0.17, 0.55), 0.04, 0.3)
	var pud: Array = []
	for i in 26:
		var side := i % 4
		var along := rng.randf_range(-38, 38)
		var across := rng.randf_range(-3.5, 3.5)
		var p := Vector3.ZERO
		match side:
			0: p = Vector3(along, 0.012, -36 + across)
			1: p = Vector3(along, 0.012, 36 + across)
			2: p = Vector3(-36 + across, 0.012, along)
			_: p = Vector3(36 + across, 0.012, along)
		var r := rng.randf_range(0.8, 2.4)
		pud.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(r, 0.01, r * rng.randf_range(0.5, 1.0))), p))
	_scatter("Puddles", _cyl(1.0, 1.0, -1.0, 16), wet, pud, [], g, false)
	# Cracks and the painted edge lines.
	var crack := _mat(Color(0.08, 0.08, 0.08, 0.7), 0.6)
	var cr: Array = []
	for i in 60:
		var side := i % 4
		var along := rng.randf_range(-38, 38)
		var p := Vector3.ZERO
		var yaw := rng.randf_range(-0.6, 0.6)
		match side:
			0: p = Vector3(along, 0.014, -36 + rng.randf_range(-4, 4))
			1: p = Vector3(along, 0.014, 36 + rng.randf_range(-4, 4))
			2:
				p = Vector3(-36 + rng.randf_range(-4, 4), 0.014, along)
				yaw += PI * 0.5
			_:
				p = Vector3(36 + rng.randf_range(-4, 4), 0.014, along)
				yaw += PI * 0.5
		cr.append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(rng.randf_range(1.0, 3.5), 0.01, 0.07)), p))
	_scatter("Cracks", _box(Vector3.ONE), crack, cr, [], g, false)
	var edge := _mat(Color(0.85, 0.85, 0.8, 0.7), 0.7)
	var el: Array = []
	for s: float in [-1.0, 1.0]:
		el.append(Transform3D(Basis.from_scale(Vector3(81, 0.01, 0.25)), Vector3(0, 0.013, s * 40.5)))
		el.append(Transform3D(Basis.from_scale(Vector3(0.25, 0.01, 81)), Vector3(s * 40.5, 0.013, 0)))
	_scatter("EdgeLines", _box(Vector3.ONE), edge, el, [], g, false)


# ---------------------------------------------------------------- the plaza
func _plaza(g0: Node) -> void:
	var g := _group("Plaza", g0)
	_disc("PlazaFloor", Vector3.ZERO, 30.0, 0.0, paving, g)
	# A dark granite ring inlaid round the edge, cracks across the paving
	# where the obelisk came down.
	var ring := TorusMesh.new()
	ring.inner_radius = 28.6
	ring.outer_radius = 29.4
	ring.rings = 64
	ring.ring_segments = 4
	_own(_mi("Inlay", ring, _mat(Color(0.3, 0.3, 0.32), 0.6), Transform3D(Basis.from_scale(Vector3(1, 0.012, 1)), Vector3(0, 0.0, 0))), g)
	var crack := _mat(Color(0.12, 0.12, 0.12, 0.8), 0.6)
	var cr: Array = []
	for i in 70:
		var a := rng.randf() * TAU
		var d := rng.randf_range(10.5, 29.0)
		var near_fall := i < 26
		if near_fall:
			a = PI * 0.5 + rng.randf_range(-0.5, 0.5)
			d = rng.randf_range(20, 30)
		cr.append(Transform3D(Basis(Vector3.UP, a + rng.randf_range(-0.8, 0.8)) * Basis.from_scale(Vector3(rng.randf_range(1.5, 4.5), 0.01, 0.08)), Vector3(cos(a) * d, 0.012, sin(a) * d)))
	_scatter("Cracks", _box(Vector3.ONE), crack, cr, [], g, false)
	# Benches and lamps round the edge (between the ways in).
	for k in 8:
		var a := PI * 0.125 + k * PI * 0.25
		var p := Vector3(cos(a) * 26.8, 0, sin(a) * 26.8)
		_bench(p, -a + PI * 0.5 + PI, g)
		_lamp(Vector3(cos(a) * 29.3, 0, sin(a) * 29.3), g)
	# Granite rubble (cover) in the quarters.
	_rubble("RubbleW", Vector3(-25.5, 0, -4.5), 2.8, g)
	_rubble("RubbleE", Vector3(25.5, 0, 4.5), 2.8, g)
	_rubble("RubbleS", Vector3(-8.5, 0, 22), 3.0, g)
	_rubble("RubbleN", Vector3(8.5, 0, -22), 3.0, g)
	_shards("PlazaShards", Vector3(0, 0, 20), 9.0, 30, g, obelisk_m)
	_shards("PlazaShards2", Vector3(0, 0, -20), 8.0, 18, g, granite)
	# Pigeons (they don't care).
	var pig: Array = []
	var pc: Array = []
	var heads: Array = []
	for i in 34:
		var a := rng.randf() * TAU
		var d := rng.randf_range(13, 27)
		var yaw := rng.randf() * TAU
		var p := Vector3(cos(a) * d, 0.26, sin(a) * d)
		pig.append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(0.2, 0.2, 0.34)), p))
		heads.append(Transform3D(Basis.from_scale(Vector3.ONE * 0.12), p + Basis(Vector3.UP, yaw) * Vector3(0, 0.2, -0.3)))
		pc.append(Color(0.48, 0.5, 0.56) if rng.randf() < 0.7 else Color(0.82, 0.8, 0.78))
	_scatter("Pigeons", _sphere(1.0, 8), _vertex_color_mat(0.7), pig, pc, g)
	_scatter("PigeonHeads", _sphere(1.0, 6), _mat(Color(0.3, 0.42, 0.4), 0.5, 0.2), heads, [], g)
	# Trash cans (knock them flying).
	for p: Vector3 in [Vector3(-21, 0.75, -19), Vector3(21, 0.75, 19), Vector3(-21, 0.75, 19), Vector3(21, 0.75, -19)]:
		_prop("can", p, Vector3(1.1, 1.5, 1.1), Color(0.15, 0.3, 0.2), g)
	# Lawn corners between the plaza and the ring: trees and flower beds.
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_tree(Vector3(sx * 28.5, 0, sz * 22.0), rng.randf_range(13, 16))
			_tree(Vector3(sx * 22.0, 0, sz * 28.5), rng.randf_range(13, 16))
	var flowers: Array = []
	var fc: Array = []
	for i in 160:
		var sx := 1.0 if i % 2 == 0 else -1.0
		var sz := 1.0 if (i >> 1) % 2 == 0 else -1.0
		var p := Vector3(sx * rng.randf_range(24.5, 30.5), 0.2, sz * rng.randf_range(24.5, 30.5))
		if p.length() < 31.0:
			continue
		flowers.append(Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.25, 0.45)), p))
		fc.append([Color(0.95, 0.3, 0.35), Color(1.0, 0.85, 0.2), Color(0.95, 0.95, 0.95), Color(0.7, 0.4, 0.9)][rng.randi() % 4])
	_scatter("Flowers", _sphere(1.0, 6), _vertex_color_mat(0.8), flowers, fc, g, false)


# ---------------------------------------------------------------- the monument
## The memorial arch pedestal (the high platform), the obelisk's stump on
## it, the obelisk itself lying south down to the ring as a ramp, a facing
## slab leaning north. Loose blocks over the arch mouths.
func _monument(g0: Node) -> void:
	var g := _group("Monument", g0)
	var side_d := PED - ARCH
	for s: float in [-1.0, 1.0]:
		_solid_box("Pedestal", Vector3(PED * 2.0, PED_H, side_d), Transform3D(Basis.IDENTITY, Vector3(0, PED_H * 0.5, s * (ARCH + side_d * 0.5))), granite, g, "concrete")
	_solid_box("ArchRoof", Vector3(PED * 2.0, PED_H - ARCH_H, ARCH * 2.0), Transform3D(Basis.IDENTITY, Vector3(0, (PED_H + ARCH_H) * 0.5, 0)), granite, g, "concrete")
	# The vault through it: a half-round barrel (solid, double-sided), and
	# carved arch rings on both faces.
	var vault := CylinderMesh.new()
	vault.top_radius = ARCH
	vault.bottom_radius = ARCH
	vault.height = PED * 2.0 - 0.02
	vault.radial_segments = 32
	vault.cap_top = false
	vault.cap_bottom = false
	var vm := _tex_mat(Color(0.6, 0.59, 0.57), "stone", 0.25)
	vm.cull_mode = BaseMaterial3D.CULL_DISABLED
	var vxf := Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, ARCH_H - ARCH, 0))
	var vb := StaticBody3D.new()
	vb.name = "Vault"
	vb.set_meta("surface", "concrete")
	var vcs := CollisionShape3D.new()
	var vsh := ConcavePolygonShape3D.new()
	vsh.backface_collision = true
	vsh.set_faces(vxf * vault.get_faces())
	vcs.shape = vsh
	vb.add_child(vcs)
	vb.add_child(_mi("Mesh", vault, vm, vxf))
	_own(vb, g)
	var tor := TorusMesh.new()
	tor.inner_radius = ARCH
	tor.outer_radius = ARCH + 1.0
	tor.rings = 40
	tor.ring_segments = 8
	var dark_granite := CP.blocks(Color(0.52, 0.51, 0.5), Color(0.45, 0.45, 0.44), Color(0.28, 0.28, 0.28), Vector2(1.2, 1.2), 0.08)
	for s: float in [-1.0, 1.0]:
		_own(_mi("ArchRing", tor, dark_granite, Transform3D(Basis(Vector3.BACK, PI * 0.5) * Basis.from_scale(Vector3(1, 0.7, 1)), Vector3(s * (PED + 0.05), ARCH_H - ARCH, 0))), g)
		# Keystone.
		_own(_mi("Keystone", _box(Vector3(0.9, 1.3, 1.4)), dark_granite, Transform3D(Basis.IDENTITY, Vector3(s * (PED + 0.25), ARCH_H + 0.45, 0))), g)
	_light("VaultLamp", Vector3(0, ARCH_H - 0.8, 0), Color(1.0, 0.82, 0.55), 1.6, 12.0, g)
	# The cornice round the top (below the deck: no step on the platform).
	for s: float in [-1.0, 1.0]:
		_own(_mi("CorniceX", _box(Vector3(PED * 2.0 + 0.8, 0.45, 0.4)), dark_granite, Transform3D(Basis.IDENTITY, Vector3(0, PED_H - 0.45, s * (PED + 0.2)))), g)
		_own(_mi("CorniceZ", _box(Vector3(0.4, 0.45, PED * 2.0 + 0.8)), dark_granite, Transform3D(Basis.IDENTITY, Vector3(s * (PED + 0.2), PED_H - 0.45, 0))), g)
		_own(_mi("Plinth", _box(Vector3(PED * 2.0 + 1.0, 0.7, 0.5)), dark_granite, Transform3D(Basis.IDENTITY, Vector3(0, 0.35, s * (PED + 0.25)))), g)
	# The monument steps on the arch faces (cover; too steep to drive).
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			for k in 3:
				var hgt := 3.0 - k * 1.0
				var x := sx * (PED + 0.5 + k)
				_solid_box("Step", Vector3(1.0, hgt, side_d - 1.1), Transform3D(Basis.IDENTITY, Vector3(x, hgt * 0.5, sz * (ARCH + 1.1 + (side_d - 1.1) * 0.5))), granite, g, "concrete")
	# Bronze plaques and wreaths on the north and south faces.
	for sz: float in [-1.0, 1.0]:
		for sx: float in [-1.0, 1.0]:
			_own(_mi("Plaque", _box(Vector3(3.2, 1.8, 0.12)), bronze, Transform3D(Basis.IDENTITY, Vector3(sx * 6.6, 2.6, sz * (PED + 0.06)))), g)
			var wr := TorusMesh.new()
			wr.inner_radius = 0.55
			wr.outer_radius = 0.85
			_own(_mi("Wreath", wr, bronze, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(sx * 6.6, 4.0, sz * (PED + 0.12)))), g)
	# The obelisk's stump on the platform (cover up there), its broken top.
	_solid_box("Stump", Vector3(4.6, 8.0, 4.6), Transform3D(Basis.IDENTITY, Vector3(0, PED_H + 4.0, 0)), obelisk_m, g, "concrete")
	_own(_mi("StumpBase", _box(Vector3(6.2, 0.8, 6.2)), dark_granite, Transform3D(Basis.IDENTITY, Vector3(0, PED_H + 0.4, 0))), g)
	for k in 5:
		var p := Vector3(rng.randf_range(-1.5, 1.5), PED_H + 8.0 + rng.randf_range(0.0, 1.2), rng.randf_range(-1.5, 1.5))
		_own(_mi("StumpJag", chunks[k % chunks.size()], obelisk_m, Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.4, 0.4), rng.randf() * TAU, rng.randf_range(-0.4, 0.4))) * Basis.from_scale(Vector3.ONE * rng.randf_range(1.4, 2.4)), p + Vector3.DOWN * 0.6)), g)
	# Glass from the shattered memorial lantern and bent rebar by the stump
	# (east face): contact damage, the debris glints.
	var glint := _mat(Color(0.75, 0.95, 1.0, 0.85), 0.05, 0.3, 0.8)
	var gl: Array = []
	for i in 26:
		gl.append(Transform3D(Basis.from_euler(Vector3(rng.randf_range(-0.6, 0.6), rng.randf() * TAU, rng.randf_range(-0.6, 0.6))) * Basis.from_scale(Vector3(rng.randf_range(0.2, 0.6), 0.05, rng.randf_range(0.2, 0.5))), Vector3(rng.randf_range(2.8, 4.4), PED_H + 0.08, rng.randf_range(-2.4, 2.4))))
	_scatter("Glass", _box(Vector3.ONE), glint, gl, [], g, false)
	var rebar: Array = []
	for i in 9:
		var p := Vector3(rng.randf_range(2.7, 4.2), PED_H, rng.randf_range(-2.3, 2.3))
		var dir := Vector3(rng.randf_range(0.2, 1.0), rng.randf_range(0.6, 1.0), rng.randf_range(-0.5, 0.5)).normalized()
		var l := rng.randf_range(0.8, 1.6)
		rebar.append(Transform3D(Basis(Quaternion(Vector3.UP, dir)) * Basis.from_scale(Vector3(0.05, l, 0.05)), p + dir * l * 0.5))
	_scatter("Rebar", _cyl(1.0, 1.0, -1.0, 5), _mat(Color(0.5, 0.24, 0.12), 0.9, 0.4), rebar, [], g)
	_hazard("Glass", "damage", Vector3(3.6, PED_H + 0.6, 0), Vector3(0.9, 0.7, 2.4), g, {"dps": 14.0})
	# The obelisk: lying from the platform's south edge down to the ring
	# (the long ramp; its foot cracked into the paving).
	_slab_ramp("Obelisk", Vector3(0, 0, 32), 0.0, 22.0, 7.0, PED_H, obelisk_m, null, g, "concrete", 7.0)
	_shards("ImpactShards", Vector3(0, 0, 33), 5.0, 24, g, obelisk_m)
	for s: float in [-1.0, 1.0]:
		_rubble("ImpactRubble", Vector3(s * 5.6, 0, 30.0), 1.8, g, 2, obelisk_m)
	# The facing slab leaning north (down to the ring by the courts).
	_slab_ramp("FacingSlab", Vector3(0, 0, -32), PI, 22.0, 7.0, PED_H, granite, rubble_m, g, "concrete", 1.3)
	for s: float in [-1.0, 1.0]:
		_rubble("SlabRubble", Vector3(s * 8.0, 0, -27.0), 1.6, g, 3, rubble_m)
	# Loose blocks wedged in both arch mouths: they shake loose when a car
	# comes through.
	for s: float in [-1.0, 1.0]:
		_loose("LooseBlock", Vector3(s * (PED + 1.1), 0.6, 0), 3.4, _box(Vector3(0.9, 1.2, 1.8)), dark_granite, g, 20.0, 4.0)


# ---------------------------------------------------------------- tennis
func _courts(g0: Node) -> void:
	var g := _group("Courts", g0)
	var surround := _mat(Color(0.2, 0.38, 0.3), 0.45)
	var court := _mat(Color(0.2, 0.37, 0.55), 0.4)
	var line := _mat(Color(0.95, 0.95, 0.92), 0.5)
	_floor("CourtFloor", Rect2(-42, Z0, 84, 28), 0.0, surround, g, "asphalt", 0.3)
	var lines: Array = []
	for cx: float in [-22.0, 22.0]:
		var c := Vector3(cx, 0, -57.5)
		_own(_mi("Court", _box(Vector3(36, 0.02, 16.6)), court, Transform3D(Basis.IDENTITY, c + Vector3.UP * 0.008)), g)
		for s: float in [-1.0, 1.0]:
			lines.append(Transform3D(Basis.from_scale(Vector3(36, 0.01, 0.2)), c + Vector3(0, 0.02, s * 8.2)))      # doubles sidelines
			lines.append(Transform3D(Basis.from_scale(Vector3(36, 0.01, 0.16)), c + Vector3(0, 0.02, s * 6.2)))     # singles
			lines.append(Transform3D(Basis.from_scale(Vector3(0.24, 0.01, 16.6)), c + Vector3(s * 17.9, 0.02, 0)))  # baselines
			lines.append(Transform3D(Basis.from_scale(Vector3(0.16, 0.01, 12.4)), c + Vector3(s * 9.7, 0.02, 0)))   # service lines
		lines.append(Transform3D(Basis.from_scale(Vector3(19.4, 0.01, 0.16)), c + Vector3(0, 0.02, 0)))            # centre service
	_scatter("Lines", _box(Vector3.ONE), line, lines, [], g, false)
	# The chain-link fence (solid, see-through): bent open at the SW corner,
	# the middle of the south side, and the NE corner (where the fallen
	# roof slab comes in too).
	var mesh := ShaderMaterial.new()
	mesh.shader = load("res://shaders/net.gdshader")
	mesh.set_shader_parameter("color", Color(0.12, 0.16, 0.14))
	mesh.set_shader_parameter("cell", 0.45)
	mesh.set_shader_parameter("cord", 0.09)
	var fh := 3.8
	var runs := [[Vector2(-32, -44), Vector2(-6, -44)], [Vector2(6, -44), Vector2(42, -44)],
		[Vector2(-42, -72), Vector2(-42, -52)], [Vector2(42, -53), Vector2(42, -44)]]
	var posts: Array = []
	var rails: Array = []
	for r in runs:
		var a: Vector2 = r[0]
		var b: Vector2 = r[1]
		var along_x := absf(b.x - a.x) > absf(b.y - a.y)
		var length := a.distance_to(b)
		var c := (a + b) * 0.5
		var size := Vector3(length, fh, 0.08) if along_x else Vector3(0.08, fh, length)
		_solid_box("Fence", size, Transform3D(Basis.IDENTITY, Vector3(c.x, fh * 0.5, c.y)), mesh, g, "metal")
		var n := int(length / 3.5)
		for i in n + 1:
			var q := a.lerp(b, float(i) / maxf(n, 1))
			posts.append(Transform3D(Basis.from_scale(Vector3(0.12, fh + 0.1, 0.12)), Vector3(q.x, (fh + 0.1) * 0.5, q.y)))
		rails.append(Transform3D(Basis.from_scale(Vector3(length, 0.1, 0.1) if along_x else Vector3(0.1, 0.1, length)), Vector3(c.x, fh, c.y)))
	_scatter("FencePosts", _cyl(1.0, 1.0, -1.0, 6), _mat(Color(0.5, 0.52, 0.5), 0.4, 0.7), posts, [], g)
	_scatter("FenceRails", _box(Vector3.ONE), _mat(Color(0.5, 0.52, 0.5), 0.4, 0.7), rails, [], g)
	# The fence on the north boundary railing too (the courts' back fence).
	_own(_mi("BackFence", _box(Vector3(84, 2.2, 0.06)), mesh, Transform3D(Basis.IDENTITY, Vector3(0, 3.4 + 1.1, Z0 - 0.5))), g)
	# The bent-open bits: torn panels peeled back on the ground (looks).
	var peel := [[Vector3(-37, 0.05, -44.6), 0.3], [Vector3(-42.6, 0.05, -48), 1.6], [Vector3(0, 0.05, -43.3), -0.2], [Vector3(44, 0.05, -66), 1.2]]
	for pl in peel:
		var p: Vector3 = pl[0]
		var yaw: float = pl[1]
		_own(_mi("TornPanel", _box(Vector3(4.5, 0.05, 2.8)), mesh, Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, 0.12), p + Vector3.UP * 0.12)), g)
	# Bent posts at the openings.
	for p: Vector3 in [Vector3(-32, 0, -44), Vector3(-42, 0, -52), Vector3(-6, 0, -44), Vector3(6, 0, -44), Vector3(42, 0, -53)]:
		_tube("BentPost", [p, p + Vector3(rng.randf_range(-1.2, 1.2), 2.6, rng.randf_range(-1.2, 1.2))], 0.09, _mat(Color(0.5, 0.52, 0.5), 0.4, 0.7), g)
	# The nets: posts at the sidelines, the ends still up, the middle
	# sagging to the ground (you cross it slowly).
	var net := ShaderMaterial.new()
	net.shader = load("res://shaders/net.gdshader")
	net.set_shader_parameter("color", Color(0.06, 0.06, 0.06))
	net.set_shader_parameter("cell", 0.3)
	net.set_shader_parameter("cord", 0.14)
	var tape := _mat(Color(0.95, 0.95, 0.92), 0.5)
	for cx: float in [-22.0, 22.0]:
		for sz: float in [-1.0, 1.0]:
			var post := Vector3(cx, 0, -57.5 + sz * 9.2)
			_solid_cyl("NetPost", 0.22, 2.2, post + Vector3.UP * 1.1, _mat(Color(0.15, 0.3, 0.2), 0.4, 0.6), g)
			var z0 := -57.5 + sz * 9.2
			var z1 := -57.5 + sz * 5.0
			_solid_box("NetEnd", Vector3(0.08, 1.6, absf(z1 - z0)), Transform3D(Basis.IDENTITY, Vector3(cx, 0.8, (z0 + z1) * 0.5)), net, g, "metal")
			_own(_mi("NetTape", _box(Vector3(0.12, 0.14, absf(z1 - z0))), tape, Transform3D(Basis.IDENTITY, Vector3(cx, 1.6, (z0 + z1) * 0.5))), g)
			# The sag: from the end of the standing part down to the ground.
			var sa := Vector3(cx, 1.6, z1)
			var sb := Vector3(cx, 0.15, -57.5 + sz * 1.5)
			var mid := (sa + sb) * 0.5
			var l := sa.distance_to(sb)
			var tilt := atan2(sa.y - sb.y, absf(sa.z - sb.z))
			_own(_mi("NetSag", _box(Vector3(0.06, 1.0, l)), net, Transform3D(Basis(Vector3.RIGHT, -tilt * sz), mid + Vector3.DOWN * 0.4)), g)
			_tube("SagTape", [sa, sb], 0.07, tape, g)
		# On the ground, the tangle: slow going.
		_floor("NetTangle", Rect2(cx - 2.5, -62.5, 5, 10), 0.03, _mat(Color(0.09, 0.1, 0.09), 0.9), g, "mud", 0.1)
		var knots: Array = []
		for k in 40:
			knots.append(Transform3D(Basis(Vector3.UP, rng.randf() * PI) * Basis.from_scale(Vector3(rng.randf_range(1.0, 3.0), 0.06, 0.06)), Vector3(cx + rng.randf_range(-2.3, 2.3), 0.07, rng.randf_range(-62.3, -52.7))))
		_scatter("NetCords", _box(Vector3.ONE), tape, knots, [], g, false)
	# Puddles on the courts (slippery: wider braking).
	for p: Vector3 in [Vector3(-30, 0, -60), Vector3(12, 0, -53), Vector3(32, 0, -63), Vector3(-10, 0, -66.5)]:
		var sb2 := _floor("CourtPuddle", Rect2(p.x - 3.5, p.z - 2.2, 7, 4.4), 0.025, water_m, g, "water", 0.06)
		sb2.rotation.y = rng.randf_range(-0.3, 0.3)
	# The court roller parked between the fallen roof slab and the far
	# corner's bay (fills that corner).
	_col_box("CourtRoller", Vector3(4.0, 1.6, 1.9), Transform3D(Basis.IDENTITY, Vector3(40, 0.8, -53.05)), g, "metal")
	_own(_mi("Roller", _cyl(0.8, 3.4, -1.0, 16), _mat(Color(0.25, 0.3, 0.28), 0.5, 0.6), Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(40.2, 0.8, -53.05))), g)
	_own(_mi("RollerFrame", _box(Vector3(4.0, 0.25, 1.9)), _mat(Color(0.75, 0.2, 0.15), 0.5, 0.4), Transform3D(Basis.IDENTITY, Vector3(40, 1.5, -53.05))), g)
	_tube("RollerHandle", [Vector3(38.2, 1.5, -53.05), Vector3(36.6, 0.9, -53.05)], 0.07, iron, g)
	# The bench by the far court (health) and drinking fountains.
	_bench(Vector3(30, 0, -71.0), PI, g)
	_bench(Vector3(-12, 0, -71.0), PI, g)
	for p: Vector3 in [Vector3(-40.6, 0, -70.6), Vector3(40.6, 0, -70.6)]:
		_solid_cyl("DrinkFountain", 0.5, 2.0, p + Vector3.UP * 1.0, _mat(Color(0.35, 0.4, 0.42), 0.4, 0.7), g)
		_own(_mi("Bowl", _cyl(0.75, 0.3, 0.6, 12), _mat(Color(0.6, 0.62, 0.64), 0.3, 0.8), Transform3D(Basis.IDENTITY, p + Vector3.UP * 2.1)), g)
	# Tennis balls left lying about, an upturned ball hopper.
	var balls: Array = []
	for i in 30:
		balls.append(Transform3D(Basis.from_scale(Vector3.ONE * 0.28), Vector3(rng.randf_range(-40, 40), 0.28, rng.randf_range(-71, -45))))
	_scatter("Balls", _sphere(1.0, 8), _mat(Color(0.85, 0.95, 0.2), 0.7), balls, [], g)


# ---------------------------------------------------------------- pavilion
func _pavilion(g0: Node) -> void:
	var g := _group("Pavilion", g0)
	_floor("Forecourt", Rect2(42, Z0, X1 - 42, 31), 0.0, paving, g, "concrete", 0.3)
	var r := PAV
	# The columns (stone, fluted look with a base and a capital).
	var cols: Array = [Vector2(57, -61), Vector2(66, -61), Vector2(75, -61), Vector2(57, -47), Vector2(66, -47), Vector2(75, -47), Vector2(57, -54), Vector2(75, -54)]
	var shafts: Array = []
	var caps: Array = []
	for c: Vector2 in cols:
		var p := Vector3(c.x, 0, c.y)
		var hh := ROOF_Y - 0.8
		_col_cyl("Column", 0.85, hh, p + Vector3.UP * hh * 0.5, g)
		shafts.append(Transform3D(Basis.from_scale(Vector3(0.78, hh, 0.78)), p + Vector3.UP * hh * 0.5))
		caps.append(Transform3D(Basis.from_scale(Vector3(2.0, 0.5, 2.0)), p + Vector3.UP * (hh - 0.25)))
		caps.append(Transform3D(Basis.from_scale(Vector3(1.9, 0.45, 1.9)), p + Vector3.UP * 0.22))
	_scatter("Shafts", _cyl(1.0, 1.0, 0.9, 16), white_stone, shafts, [], g)
	_scatter("Capitals", _box(Vector3.ONE), white_stone, caps, [], g)
	# The flat roof (drivable), the entablature round it.
	_floor("Roof", r, ROOF_Y, white_stone, g, "concrete", 0.8)
	var trim := _mat(Color(0.84, 0.83, 0.79), 0.8)
	for s: float in [-1.0, 1.0]:
		_own(_mi("FriezeX", _box(Vector3(r.size.x + 0.8, 0.5, 0.4)), trim, Transform3D(Basis.IDENTITY, Vector3(r.get_center().x, ROOF_Y - 0.55, r.get_center().y + s * (r.size.y * 0.5 + 0.2)))), g)
		_own(_mi("FriezeZ", _box(Vector3(0.4, 0.5, r.size.y + 0.8)), trim, Transform3D(Basis.IDENTITY, Vector3(r.get_center().x + s * (r.size.x * 0.5 + 0.2), ROOF_Y - 0.55, r.get_center().y))), g)
	# The balustrade on the roof, open where the two ways up arrive.
	var bal := [[Vector2(56, -62), Vector2(76, -62)], [Vector2(76, -62), Vector2(76, -46)],
		[Vector2(56, -46), Vector2(62, -46)], [Vector2(71, -46), Vector2(76, -46)], [Vector2(56, -54), Vector2(56, -46)]]
	var balusters: Array = []
	for bpair in bal:
		var a: Vector2 = bpair[0]
		var b: Vector2 = bpair[1]
		var along_x := absf(b.x - a.x) > absf(b.y - a.y)
		var length := a.distance_to(b)
		var c := (a + b) * 0.5
		var inward := Vector2(0, 0.25) if a.y == -62.0 and along_x else (Vector2(0, -0.25) if along_x else (Vector2(-0.25, 0) if a.x == 76.0 else Vector2(0.25, 0)))
		c += inward
		_solid_box("Balustrade", Vector3(length, 0.25, 0.5) if along_x else Vector3(0.5, 0.25, length), Transform3D(Basis.IDENTITY, Vector3(c.x, ROOF_Y + 1.0, c.y)), white_stone, g, "concrete")
		_col_box("BalustradeCol", Vector3(length, 1.0, 0.5) if along_x else Vector3(0.5, 1.0, length), Transform3D(Basis.IDENTITY, Vector3(c.x, ROOF_Y + 0.5, c.y)), g, "concrete")
		var n := int(length / 0.7)
		for i in n + 1:
			var q := a.lerp(b, float(i) / maxf(n, 1)) + inward
			balusters.append(Transform3D(Basis.from_scale(Vector3(0.22, 0.9, 0.22)), Vector3(q.x, ROOF_Y + 0.45, q.y)))
	_scatter("Balusters", _cyl(1.0, 1.0, 0.6, 8), white_stone, balusters, [], g)
	# A little lantern cupola on the roof (cover up there).
	_solid_box("Cupola", Vector3(3.2, 2.6, 3.2), Transform3D(Basis.IDENTITY, Vector3(72, ROOF_Y + 1.3, -58.5)), white_stone, g, "concrete")
	_own(_mi("CupolaRoof", _cyl(2.4, 1.8, 0.1, 8), _mat(Color(0.3, 0.45, 0.38), 0.5, 0.6), Transform3D(Basis.IDENTITY, Vector3(72, ROOF_Y + 3.5, -58.5))), g)
	# Picnic tables under the roof (cover).
	for p: Vector3 in [Vector3(66, 0, -58.5), Vector3(71.5, 0, -58.8)]:
		_col_box("PicnicTable", Vector3(4.2, 1.5, 2.4), Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.75), g, "wood")
		_own(_mi("TableTop", _box(Vector3(4.2, 0.15, 1.4)), wood, Transform3D(Basis.IDENTITY, p + Vector3.UP * 1.45)), g)
		for s: float in [-1.0, 1.0]:
			_own(_mi("TableSeat", _box(Vector3(4.2, 0.12, 0.45)), wood, Transform3D(Basis.IDENTITY, p + Vector3(0, 0.85, s * 1.0))), g)
			_own(_mi("TableLeg", _box(Vector3(0.15, 1.45, 2.3)), wood, Transform3D(Basis.IDENTITY, p + Vector3(s * 1.7, 0.72, 0))), g)
	# A warm light under the roof (it's not dark in there).
	_light("PavilionGlow", Vector3(66, 4.0, -54), Color(1.0, 0.9, 0.75), 1.4, 16.0, g)
	# Loose ceiling tiles: they come down on whoever's under them.
	var tile := _mat(Color(0.75, 0.42, 0.3), 0.8)
	_loose("LooseTiles", Vector3(61.5, 0.4, -51), 4.0, _box(Vector3(2.6, 0.25, 2.6)), tile, g, 16.0, 3.6)
	_loose("LooseTiles", Vector3(70.5, 0.4, -54.5), 4.0, _box(Vector3(2.6, 0.25, 2.6)), tile, g, 16.0, 3.6)
	var holes := _mat(Color(0.2, 0.18, 0.16), 0.9)
	for p: Vector3 in [Vector3(61.5, ROOF_Y - 0.82, -51), Vector3(70.5, ROOF_Y - 0.82, -54.5)]:
		_own(_mi("CeilingHole", _box(Vector3(2.8, 0.02, 2.8)), holes, Transform3D(Basis.IDENTITY, p)), g)
	# The rubble ramp up to the roof (from the east playground, south).
	_slab_ramp("RubbleRamp", Vector3(66.5, 0, -28), 0.0, 18.0, 9.0, ROOF_Y, concrete, rubble_m, g, "concrete", 1.0)
	for k in 6:
		var t := float(k) / 5.0
		for s: float in [-1.0, 1.0]:
			if (s < 0.0 and t < 0.2) or (s > 0.0 and t < 0.6):
				continue   # (clear of the ways round the ramp's foot)
			_rubble("RampRubble", Vector3(66.5 + s * 5.4, 0, -29.0 - t * 15.0), 1.4 + t * 0.6, g, 2, rubble_m)
	# The fallen roof section at the back, down into the east court.
	_slab_ramp("RearDrop", Vector3(38, 0, -58), -PI * 0.5, 18.0, 8.0, ROOF_Y, white_stone, rubble_m, g, "concrete", 0.8)
	_shards("RearShards", Vector3(36, 0, -58), 4.0, 16, g, white_stone)
	# Bike rack and a notice board by the entrance (looks / cover).
	_solid_box("NoticeBoard", Vector3(3.2, 2.6, 0.3), Transform3D(Basis.IDENTITY, Vector3(52, 1.3, -43.5)), wood, g, "wood")
	_own(_mi("Notices", _box(Vector3(2.8, 1.6, 0.05)), _mat(Color(0.9, 0.85, 0.7), 0.8), Transform3D(Basis.IDENTITY, Vector3(52, 1.6, -43.33))), g)


# ---------------------------------------------------------------- playgrounds
func _west_play(g0: Node) -> void:
	var g := _group("WestPlayground", g0)
	var rubber := _mat(Color(0.62, 0.26, 0.2), 0.75)
	var rubber_b := _mat(Color(0.2, 0.42, 0.62), 0.75)
	_floor("Rubber", Rect2(-74, -30, 18, 50), 0.0, rubber, g, "concrete", 0.3)
	_floor("RubberB", Rect2(-56, -30, 13, 50), 0.0, rubber_b, g, "concrete", 0.3)
	_play_tower("TowerA", Vector3(-66, 0, -8), false, Color(0.72, 0.5, 0.3), Color(0.95, 0.3, 0.2), Color(1.0, 0.78, 0.12), g)
	# The swings (frame over the lane; seats high enough to drive under,
	# chains creak).
	var frame := _mat(Color(0.2, 0.45, 0.85), 0.4, 0.5)
	for x: float in [-56.0, -44.0]:
		for s: float in [-1.0, 1.0]:
			_tube("SwingLeg", [Vector3(x, 0, -24 + s * 2.6), Vector3(x, 6.5, -24)], 0.16, frame, g)
			_col_box("SwingLegCol", Vector3(0.35, 6.6, 0.35), Transform3D(Basis(Vector3.RIGHT, -s * atan2(2.6, 6.5)), Vector3(x, 3.25, -24 + s * 1.3)), g, "metal")
	_tube("SwingBar", [Vector3(-56, 6.5, -24), Vector3(-44, 6.5, -24)], 0.18, frame, g)
	for i in 3:
		var x := -53.0 + i * 3.0
		var ang := [0.25, -0.15, 0.4][i] as float
		var seat := Vector3(x, 6.5, -24) + Basis(Vector3.RIGHT, ang) * Vector3(0, -4.4, 0)
		for s: float in [-0.6, 0.6]:
			_tube("Chain", [Vector3(x + s, 6.5, -24), seat + Vector3(s, 0, 0)], 0.03, iron, g)
		_own(_mi("Seat", _box(Vector3(1.5, 0.12, 0.7)), _mat(Color(0.1, 0.1, 0.1), 0.7), Transform3D(Basis(Vector3.RIGHT, ang), seat)), g)
	_sfx_loop("SwingCreak", "res://assets/sfx/creak_loop.wav", Vector3(-50, 4, -24), -12.0, 8.0, g)
	# Wet rubber under the swings (slippery).
	_floor("WetRubber", Rect2(-57, -28.5, 14, 9), 0.012, _mat(Color(0.12, 0.25, 0.4), 0.08, 0.2), g, "tile", 0.1)
	# A torn climbing net lying in the grass by the west walk (slow going).
	_floor("NetPatch", Rect2(-85, -29, 10, 9), 0.04, _mat(Color(0.25, 0.2, 0.15), 0.95), g, "mud", 0.1)
	var cords: Array = []
	for k in 11:
		cords.append(Transform3D(Basis(Vector3.UP, 0.08) * Basis.from_scale(Vector3(10, 0.08, 0.1)), Vector3(-80, 0.1, -28.5 + k * 0.85)))
		cords.append(Transform3D(Basis(Vector3.UP, -0.05) * Basis.from_scale(Vector3(0.1, 0.08, 9)), Vector3(-84.5 + k * 0.9, 0.1, -24.5)))
	_scatter("NetCords", _box(Vector3.ONE), _mat(Color(0.85, 0.7, 0.3), 0.8), cords, [], g, false)
	# The crawl tube (two ends), the collapsed climbing dome, spring riders.
	_tunnel("TubeA", Vector3(-58, 0, 23), true, 16.0, Color(0.95, 0.55, 0.12), g)
	_dome(Vector3(-55, 0, 13), 3.5, g)
	_spring_rider(Vector3(-50, 0, 2), Color(0.95, 0.3, 0.3), g)
	_spring_rider(Vector3(-54, 0, 6), Color(0.3, 0.75, 0.35), g)
	_spring_rider(Vector3(-77, 0, 6), Color(1.0, 0.8, 0.15), g)


func _east_play(g0: Node) -> void:
	var g := _group("EastPlayground", g0)
	var rubber := _mat(Color(0.2, 0.5, 0.36), 0.75)
	_floor("Rubber", Rect2(44, -30, 32, 26), 0.0, rubber, g, "concrete", 0.3)
	_floor("RubberS", Rect2(44, 3, 32, 27), 0.0, _mat(Color(0.86, 0.55, 0.2), 0.75), g, "concrete", 0.3)
	_play_tower("TowerB", Vector3(66, 0, 0), true, Color(0.65, 0.45, 0.28), Color(0.2, 0.55, 0.9), Color(0.95, 0.25, 0.3), g, [1.0])
	# The launch lip on the deck, pointing west over the ring at the plaza.
	_kicker("LaunchLip", Vector3(66, DECK_Y, 0), PI * 0.5, 4.0, 5.0, 0.7, _mat(Color(1.0, 0.8, 0.1), 0.35), g, 0.0, "metal")
	# Wet rubber at the slide's foot.
	_floor("WetRubber", Rect2(61, 18, 10, 8), 0.012, _mat(Color(0.5, 0.3, 0.14), 0.08, 0.2), g, "tile", 0.1)
	_tunnel("TubeB", Vector3(54, 0, -19), false, 14.0, Color(0.2, 0.7, 0.85), g)
	# The merry-go-round (roll over it) and the sandbox.
	var pts := PackedVector3Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(Vector3(cos(a) * 4.0, 0, sin(a) * 4.0))
		pts.append(Vector3(cos(a) * 3.4, 0.45, sin(a) * 3.4))
	_hull_body("MerryGoRound", pts, Transform3D(Basis.IDENTITY, Vector3(54, 0, 10)), _mat(Color(0.95, 0.3, 0.25), 0.45, 0.3), g, "metal")
	for k in 4:
		var a := k * PI * 0.5
		_own(_mi("MerryStripe", _box(Vector3(6.6, 0.02, 0.6)), _mat(Color(1.0, 0.85, 0.2), 0.5), Transform3D(Basis(Vector3.UP, a), Vector3(54, 0.46, 10))), g)
	_solid_cyl("MerryPole", 0.3, 2.2, Vector3(54, 1.1, 10), iron, g)
	# (flush with the rubber: no lip to get caught on)
	_floor("Sandbox", Rect2(49, 14.5, 10, 7), 0.02, _tex_mat(Color(0.86, 0.76, 0.55), "sand", 0.3), g, "soft_sand", 0.3)
	for s: float in [-1.0, 1.0]:
		_own(_mi("SandEdge", _box(Vector3(10.8, 0.05, 0.4)), wood, Transform3D(Basis.IDENTITY, Vector3(54, 0.03, 18 + s * 3.7))), g)
		_own(_mi("SandEdge", _box(Vector3(0.4, 0.05, 7.8)), wood, Transform3D(Basis.IDENTITY, Vector3(54 + s * 5.2, 0.03, 18))), g)
	_own(_mi("Spade", _box(Vector3(0.25, 0.1, 2.6)), _mat(Color(1.0, 0.3, 0.2), 0.5), Transform3D(Basis(Vector3.UP, 0.7), Vector3(56.5, 0.2, 19))), g)
	_dome(Vector3(73.5, 0, 12), 3.0, g)
	_spring_rider(Vector3(78, 0, -14), Color(0.6, 0.4, 0.9), g)
	_spring_rider(Vector3(52, 0, 28), Color(0.95, 0.55, 0.15), g)


# ---------------------------------------------------------------- north lawn
func _north_lawn(g0: Node) -> void:
	var g := _group("NorthLawn", g0)
	var cx := -62.0
	var cz := -56.0
	_floor("Gravel", Rect2(cx - 10, cz - 10, 20, 20), -0.012, _tex_mat(Color(0.7, 0.64, 0.52), "sand", 0.35), g, "dirt", 0.3)
	# The hedge garden round the memorial: four L corners, a way in on
	# each side (10 m).
	var hx: Array = []
	var segs := [[Vector2(cx - 10, cz - 10), Vector2(cx - 6, cz - 10)], [Vector2(cx + 6, cz - 10), Vector2(cx + 10, cz - 10)],
		[Vector2(cx - 10, cz + 10), Vector2(cx - 6, cz + 10)], [Vector2(cx + 6, cz + 10), Vector2(cx + 10, cz + 10)],
		[Vector2(cx - 10, cz - 10.8), Vector2(cx - 10, cz - 6)], [Vector2(cx - 10, cz + 6), Vector2(cx - 10, cz + 10.8)],
		[Vector2(cx + 10, cz - 10.8), Vector2(cx + 10, cz - 6)], [Vector2(cx + 10, cz + 6), Vector2(cx + 10, cz + 10.8)]]
	for s in segs:
		hx.append(_hedge("Hedge", s[0], s[1], g))
	# Low hedge lanes towards the courts and the playground.
	hx.append(_hedge("Hedge", Vector2(-76, -38.5), Vector2(-66, -38.5), g, 1.6, 1.2))
	_scatter("Hedges", _box(Vector3.ONE), hedge_m, hx, [], g)
	# The soldiers' memorial: a stepped base, a granite plinth, a bronze
	# soldier (generic), wreaths.
	var mc := Vector3(cx, 0, cz)
	_solid_box("MemorialBase", Vector3(7, 1.0, 7), Transform3D(Basis.IDENTITY, mc + Vector3.UP * 0.5), granite, g, "concrete")
	_solid_box("MemorialPlinth", Vector3(4.2, 4.2, 4.2), Transform3D(Basis.IDENTITY, mc + Vector3.UP * 3.1), granite, g, "concrete")
	_own(_mi("PlinthCap", _box(Vector3(4.8, 0.4, 4.8)), _mat(Color(0.5, 0.5, 0.5), 0.7), Transform3D(Basis.IDENTITY, mc + Vector3.UP * 5.4)), g)
	var st := mc + Vector3.UP * 5.6
	_own(_mi("Boots", _box(Vector3(1.6, 0.8, 1.0)), bronze, Transform3D(Basis.IDENTITY, st + Vector3.UP * 0.4)), g)
	_own(_mi("Legs", _cyl(0.6, 2.2, 0.5, 10), bronze, Transform3D(Basis.IDENTITY, st + Vector3.UP * 1.9)), g)
	_own(_mi("Coat", _cyl(0.85, 2.4, 0.65, 10), bronze, Transform3D(Basis.IDENTITY, st + Vector3.UP * 3.9)), g)
	_own(_mi("Head", _sphere(0.5, 10), bronze, Transform3D(Basis.IDENTITY, st + Vector3.UP * 5.6)), g)
	_own(_mi("Hat", _cyl(0.75, 0.3, 0.55, 12), bronze, Transform3D(Basis.IDENTITY, st + Vector3.UP * 6.1)), g)
	_own(_mi("Rifle", _cyl(0.1, 3.4, -1.0, 6), bronze, Transform3D(Basis(Vector3.BACK, 0.12), st + Vector3(0.95, 2.6, 0.2))), g)
	for s: float in [-1.0, 1.0]:
		_own(_mi("Arm", _cyl(0.25, 1.9, -1.0, 8), bronze, Transform3D(Basis(Vector3.BACK, s * 0.25), st + Vector3(s * 0.95, 3.9, 0))), g)
		var wr := TorusMesh.new()
		wr.inner_radius = 0.5
		wr.outer_radius = 0.85
		_own(_mi("Wreath", wr, _mat(Color(0.2, 0.42, 0.18), 0.8), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), mc + Vector3(0, 3.0, s * 2.15))), g)
	_light("MemorialLight", mc + Vector3(0, 9.5, 3.0), Color(1.0, 0.92, 0.8), 0.8, 14.0, g)
	# The giant lost frisbee (roll over it).
	var fp := PackedVector3Array()
	for i in 24:
		var a := TAU * i / 24.0
		fp.append(Vector3(cos(a) * 4.6, 0, sin(a) * 4.6))
		fp.append(Vector3(cos(a) * 3.8, 0.55, sin(a) * 3.8))
	_hull_body("Frisbee", fp, Transform3D(Basis(Vector3.UP, 0.4), Vector3(-79, 0, -50)), _mat(Color(1.0, 0.45, 0.1), 0.35, 0.1), g, "metal")
	var rim := TorusMesh.new()
	rim.inner_radius = 3.0
	rim.outer_radius = 3.4
	_own(_mi("FrisbeeRing", rim, _mat(Color(1.0, 0.85, 0.3), 0.4), Transform3D(Basis.from_scale(Vector3(1, 0.1, 1)), Vector3(-79, 0.56, -50))), g)
	# Roots (small bumps) in the west lane.
	var roots: Array = []
	for i in 10:
		var p := Vector3(rng.randf_range(-84, -74), 0.0, rng.randf_range(-64, -44))
		if Vector2(p.x + 79, p.z + 50).length() < 6.0:
			continue
		roots.append(Transform3D(Basis(Vector3.UP, rng.randf() * PI) * Basis(Vector3.BACK, PI * 0.5) * Basis.from_scale(Vector3(0.25, rng.randf_range(2, 4), 0.25)), p + Vector3.UP * 0.12))
	_scatter("Roots", _cyl(1.0, 1.0, 0.6, 6), _mat(Color(0.32, 0.22, 0.14), 0.9), roots, [], g)


# ---------------------------------------------------------------- parking
func _parking(g0: Node) -> void:
	var g := _group("Parking", g0)
	_floor("Lot", Rect2(X0, 41, -41 - X0, Z1 - 41), 0.0, asphalt, g, "asphalt", 0.3)
	var white := _mat(Color(0.85, 0.85, 0.8, 0.75), 0.7)
	var bays: Array = []
	for i in 6:
		var x := -72.0 + i * 6.0
		bays.append(Transform3D(Basis.from_scale(Vector3(0.22, 0.01, 10.5)), Vector3(x, 0.013, 47.2)))
	_scatter("BayLines", _box(Vector3.ONE), white, bays, [], g, false)
	var stains: Array = []
	for i in 30:
		var p := Vector3(rng.randf_range(-84, -43), 0.012, rng.randf_range(43, 70))
		var r := rng.randf_range(0.8, 2.6)
		stains.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(r, 0.01, r * rng.randf_range(0.5, 1.0))), p))
	_scatter("Stains", _cyl(1.0, 1.0, -1.0, 14), _mat(Color(0.1, 0.1, 0.12, 0.5), 0.1, 0.3), stains, [], g, false)
	# The north row: cars nose to the aisle (drive up the hoods), bay to
	# bay so there's no slot to get wedged in; two of them leak fuel.
	_old_car("RustedCar0", Vector3(-69, 0, 46.8), PI, Color(0.38, 0.46, 0.55), g)
	_fuel_car("FuelCar0", Vector3(-57, 0, 46.8), PI, Color(0.6, 0.18, 0.14), g)
	_fuel_car("FuelCar2", Vector3(-45, 0, 46.8), PI, Color(0.3, 0.42, 0.32), g)
	var dump := _mat(Color(0.15, 0.4, 0.22), 0.7, 0.4)
	# (dumpsters fill the empty bays wall to wall: no slot between cars)
	for x: float in [-63.0, -51.0]:
		_solid_box("Dumpster", Vector3(6.4, 3.2, 3.4), Transform3D(Basis.IDENTITY, Vector3(x, 1.6, 50.9)), dump, g, "metal")
		_own(_mi("Lid", _box(Vector3(6.6, 0.2, 3.6)), _mat(Color(0.1, 0.1, 0.1), 0.6), Transform3D(Basis(Vector3.RIGHT, -0.1), Vector3(x, 3.3, 50.9))), g)
	# The south lot: a car abandoned across the bays (leaking), and the
	# health bay - concrete barriers either side of it, out in the open, a
	# way in at both ends (a closed bay just traps cars).
	_fuel_car("FuelCar1", Vector3(-64, 0, 69.0), PI * 0.5, Color(0.85, 0.7, 0.35), g)
	for b in [[Vector3(-53.5, 0, 63.6), 0.0, 7.2], [Vector3(-46.5, 0, 63.6), 0.0, 7.2]]:
		var hl: float = b[2] * 0.5
		var bar := PackedVector3Array([Vector3(-0.8, 0, -hl), Vector3(0.8, 0, -hl), Vector3(-0.8, 0, hl), Vector3(0.8, 0, hl),
			Vector3(-0.3, 1.4, -hl), Vector3(0.3, 1.4, -hl), Vector3(-0.3, 1.4, hl), Vector3(0.3, 1.4, hl)])
		_hull_body("Barrier", bar, Transform3D(Basis(Vector3.UP, b[1]), b[0]), concrete, g, "concrete")
		var bb: Vector3 = b[0]
		var yaw: float = b[1]
		for k in 3:
			_own(_mi("BarrierStripe", _box(Vector3(1.0, 0.3, 1.0)), _mat(Color(0.95, 0.5, 0.1), 0.6), Transform3D(Basis(Vector3.UP, yaw), bb + Basis(Vector3.UP, yaw) * Vector3(0, 0.85, -hl * 0.6 + k * hl * 0.6))), g)
	_own(_mi("BayPaint", _box(Vector3(5.4, 0.01, 6.0)), _mat(Color(0.3, 0.85, 0.4, 0.3), 0.6), Transform3D(Basis.IDENTITY, Vector3(-50, 0.014, 63.6))), g)
	# Speed bumps, the maintenance cart.
	var bump := _mat(Color(0.9, 0.72, 0.12), 0.7)
	_curb("SpeedBump", Vector3(-81, 0, 48), 0.0, Vector3(9, 0.22, 1.4), bump, g, 0.6)
	_curb("SpeedBump", Vector3(-45, 0, 57), PI * 0.5, Vector3(6, 0.22, 1.4), bump, g, 0.6)
	var cart := Vector3(-30, 0, 62)
	_solid_box("Cart", Vector3(2.8, 2.0, 4.4), Transform3D(Basis(Vector3.UP, 0.5), cart + Vector3.UP * 1.0), _mat(Color(0.95, 0.95, 0.9), 0.5, 0.2), g, "metal")
	_own(_mi("CartRoof", _box(Vector3(3.0, 0.15, 3.4)), _mat(Color(0.2, 0.55, 0.3), 0.5), Transform3D(Basis(Vector3.UP, 0.5), cart + Vector3.UP * 3.6)), g)
	for sx: float in [-1.2, 1.2]:
		_tube("CartPosts", [cart + Basis(Vector3.UP, 0.5) * Vector3(sx, 2.0, -1.4), cart + Basis(Vector3.UP, 0.5) * Vector3(sx, 3.6, -1.4)], 0.06, iron, g)
	# The entrance gate on the south wall, the park's name over it.
	for x: float in [-38.0, -30.0]:
		_solid_box("GatePier", Vector3(1.8, 6.0, 1.8), Transform3D(Basis.IDENTITY, Vector3(x, 3.0, Z1 - 0.3)), wall_m, g, "concrete")
		_own(_mi("GateLamp", _sphere(0.6, 10), _mat(Color(1.0, 0.92, 0.7), 0.3, 0.0, 1.5), Transform3D(Basis.IDENTITY, Vector3(x, 6.7, Z1 - 0.3))), g)
	_own(_mi("GateArch", _box(Vector3(9.8, 1.2, 0.6)), iron, Transform3D(Basis.IDENTITY, Vector3(-34, 5.4, Z1 - 0.2))), g)
	_label("WASHINGTON PARK", Vector3(-34, 5.4, Z1 - 0.6), Vector3(0, 0, -1), 110, Color(0.95, 0.85, 0.5), g)


# ---------------------------------------------------------------- south paths
func _south_paths(g0: Node) -> void:
	var g := _group("SouthPaths", g0)
	var fc := Vector3(-14, 0, 57)
	_disc("Roundabout", fc, 15.5, 0.0, paving, g)
	# The dry fountain: a stone basin (cover), two tiers, a bronze figure.
	var basin := StaticBody3D.new()
	basin.name = "FountainBasin"
	basin.position = fc + Vector3.UP * 0.5
	basin.set_meta("surface", "concrete")
	var bcs := CollisionShape3D.new()
	var bsh := CylinderShape3D.new()
	bsh.radius = 7.0
	bsh.height = 1.0
	bcs.shape = bsh
	basin.add_child(bcs)
	basin.add_child(_mi("Rim", _cyl(7.0, 1.0, -1.0, 48), white_stone))
	_own(basin, g)
	_own(_mi("BasinFloor", _cyl(6.3, 0.02, -1.0, 40), _mat(Color(0.42, 0.44, 0.42), 0.9), Transform3D(Basis.IDENTITY, fc + Vector3.UP * 1.0)), g)
	_own(_mi("Puddle", _cyl(3.5, 0.02, -1.0, 24), water_m, Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.6)), fc + Vector3(1.5, 1.02, -1.0))), g)
	_solid_cyl("FountainColumn", 1.0, 4.0, fc + Vector3.UP * 3.0, white_stone, g, 0.8)
	_own(_mi("Bowl", _cyl(1.0, 0.8, 3.0, 24), white_stone, Transform3D(Basis.IDENTITY, fc + Vector3.UP * 5.3)), g)
	_own(_mi("Figure", _cyl(0.5, 2.0, 0.3, 10), bronze, Transform3D(Basis.IDENTITY, fc + Vector3.UP * 6.7)), g)
	_own(_mi("FigureHead", _sphere(0.45, 10), bronze, Transform3D(Basis.IDENTITY, fc + Vector3.UP * 8.0)), g)
	_own(_mi("Urn", _sphere(0.6, 10), bronze, Transform3D(Basis.from_scale(Vector3(1, 0.8, 1)), fc + Vector3(0.4, 8.6, 0.3))), g)
	# A crack through the rim, a chunk of it fallen.
	_rubble("FountainChunk", fc + Vector3(-3.6, 1.0, -3.0), 1.4, g, 2, white_stone)
	for k: int in [2, 3]:
		var a := PI * 0.25 + k * PI * 0.5
		_bench(fc + Vector3(cos(a) * 14.0, 0, sin(a) * 14.0), -a - PI * 0.5, g)
	for k in 4:
		var a := k * PI * 0.5 + PI * 0.25
		_lamp(fc + Vector3(cos(a) * 12.0, 0, sin(a) * 12.0), g)
	# The obelisk's broken top: the upper shaft lying on the lawn, and its
	# pyramid further on (cover; sunk into the turf).
	var up := Transform3D(Basis(Vector3.UP, 0.25), Vector3(2.0, 1.9, 47.5))
	_solid_box("ObeliskTop", Vector3(5.0, 4.4, 9.0), up, obelisk_m, g, "concrete")
	_shards("TopShards", Vector3(2, 0, 53), 3.0, 12, g, obelisk_m)
	var pyr := PackedVector3Array([Vector3(-2.6, 0, -2.6), Vector3(2.6, 0, -2.6), Vector3(-2.6, 5.2, -2.6), Vector3(2.6, 5.2, -2.6),
		Vector3(0, 2.6, 3.6)])
	_hull_body("Pyramidion", pyr, Transform3D(Basis(Vector3.UP, 0.4) * Basis(Vector3.RIGHT, 0.0), Vector3(-1, -0.4, 64.5)), obelisk_m, g, "concrete")
	var gold := _mat(Color(0.95, 0.76, 0.3), 0.3, 0.9)
	_own(_mi("TipGold", _sphere(0.5, 8), gold, Transform3D(Basis.IDENTITY, Basis(Vector3.UP, 0.4) * Vector3(0, 2.2, 3.5) + Vector3(-1, -0.4, 64.5))), g)
	# Trees and lamps along the south lawn.
	for p: Vector3 in [Vector3(-26, 0, 44), Vector3(-3, 0, 44.5)]:
		_tree(p, rng.randf_range(13, 17))


# ---------------------------------------------------------------- the pool
func _pool(g0: Node) -> void:
	var g := _group("ReflectingPool", g0)
	var r := POOL
	var basin := _tex_mat(Color(0.6, 0.67, 0.7), "sand", 0.14, 0.7)
	_floor("PoolFloor", r, POOL_Y, basin, g, "concrete", 1.0)
	# The long walls and their coping (roll over it, drop 2 m in).
	var cope := _tex_mat(Color(0.74, 0.72, 0.68), "stone", 0.2)
	for s: float in [-1.0, 1.0]:
		var z := r.position.y + 0.3 if s < 0.0 else r.end.y - 0.3
		_solid_box("PoolWall", Vector3(r.size.x, -POOL_Y + 0.02, 0.6), Transform3D(Basis.IDENTITY, Vector3(r.get_center().x, POOL_Y * 0.5 - 0.01, z)), granite, g, "concrete")
		_curb("Coping", Vector3(r.get_center().x, 0, r.position.y if s < 0.0 else r.end.y), 0.0, Vector3(r.size.x + 1.0, 0.25, 1.4), cope, g, 0.45)
	# The ramps at both ends (in and out).
	_kicker("PoolRampW", Vector3(r.position.x + 10.0, POOL_Y, r.get_center().y), PI * 0.5, 10.0, r.size.y, -POOL_Y, basin, g, 0.0, "concrete")
	_kicker("PoolRampE", Vector3(r.end.x - 10.0, POOL_Y, r.get_center().y), -PI * 0.5, 10.0, r.size.y, -POOL_Y, basin, g, 0.0, "concrete")
	# Rainwater lying in it (slippery), leaves, a toppled urn, cracks.
	_floor("PoolPuddle", Rect2(28, 46.5, 24, 9), POOL_Y + 0.03, water_m, g, "water", 0.1)
	_floor("PoolPuddle2", Rect2(55, 48, 6, 6), POOL_Y + 0.03, water_m, g, "water", 0.1)
	var leaves: Array = []
	var lc: Array = []
	for i in 70:
		leaves.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(0.5, 0.02, 0.32)), Vector3(rng.randf_range(r.position.x + 9, r.end.x - 9), POOL_Y + 0.05, rng.randf_range(r.position.y + 0.8, r.end.y - 0.8))))
		lc.append([Color(0.8, 0.45, 0.12), Color(0.7, 0.25, 0.1), Color(0.85, 0.7, 0.2)][i % 3])
	_scatter("Leaves", _box(Vector3.ONE), _vertex_color_mat(0.9), leaves, lc, g, false)
	var cr: Array = []
	for i in 24:
		cr.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.7, 0.7)) * Basis.from_scale(Vector3(rng.randf_range(1.5, 4.0), 0.01, 0.08)), Vector3(rng.randf_range(23, 61), POOL_Y + 0.012, rng.randf_range(45, 57))))
	_scatter("Cracks", _box(Vector3.ONE), _mat(Color(0.2, 0.22, 0.22, 0.8), 0.7), cr, [], g, false)
	_solid_cyl("Urn", 1.4, 2.4, Vector3(38, POOL_Y + 1.2, 46.4), bronze, g, 1.0)
	_own(_mi("UrnLip", _cyl(1.7, 0.4, -1.0, 16), bronze, Transform3D(Basis.IDENTITY, Vector3(38, POOL_Y + 2.5, 46.4))), g)
	# Stone urns on the coping corners (looks; outside the drive line).
	for p: Vector3 in [Vector3(11.4, 0, 42.6), Vector3(72.6, 0, 42.6)]:
		_solid_box("CornerPost", Vector3(1.2, 1.4, 1.2), Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.7), granite, g, "concrete")
		_own(_mi("CornerUrn", _sphere(0.7, 10), white_stone, Transform3D(Basis.IDENTITY, p + Vector3.UP * 1.9)), g)
	# Trees along the pool's lawns.
	for p: Vector3 in [Vector3(60, 0, 70.6), Vector3(36, 0, 70.6)]:
		_tree(p, rng.randf_range(13, 17))


# ---------------------------------------------------------------- dressing
func _dressing(g0: Node) -> void:
	var g := _group("Dressing", g0)
	# Lamps along the ring path's outer edge, the walks.
	for x: float in [-32.0, -16.0, 16.0, 32.0]:
		_lamp(Vector3(x, 0, -42.2), g)
	for x: float in [-32.0, 14.0, 26.0, 38.0]:
		_lamp(Vector3(x, 0, 42.2), g)
	for z: float in [-32.0, -16.0, 16.0, 32.0]:
		_lamp(Vector3(-42.2, 0, z), g)
	for z: float in [-24.0, -12.0, 12.0, 22.0]:
		_lamp(Vector3(42.2, 0, z), g)
	for z: float in [-28.0, 20.0, 34.0]:
		_lamp(Vector3(-85.6, 0, z), g)
	for z: float in [-26.0, 20.0, 52.0]:
		_lamp(Vector3(85.6, 0, z), g)
	# Benches along the walks.
	_bench(Vector3(-84.9, 0, 14), PI * 0.5, g)
	_bench(Vector3(85.3, 0, -6), -PI * 0.5, g)
	# More trees: the corners and the edges where there's room.
	for p: Vector3 in [Vector3(-62, 0, 33.5), Vector3(70, 0, 35), Vector3(46, 0, 33.5), Vector3(-30, 0, 46.5)]:
		_tree(p, rng.randf_range(13, 17))
	_flush_trees(g)
	_flush_lamps(g)
	_flush_benches(g)
	# Fallen branches (small bumps) on the lawns.
	var br: Array = []
	for p: Vector3 in [Vector3(-30, 0, 46), Vector3(78, 0, 32), Vector3(-84, 0, -2), Vector3(50, 0, -38.5), Vector3(20, 0, 70)]:
		br.append(Transform3D(Basis(Vector3.UP, rng.randf() * PI) * Basis(Vector3.BACK, PI * 0.5) * Basis.from_scale(Vector3(0.22, rng.randf_range(3, 5), 0.22)), p + Vector3.UP * 0.2))
	_scatter("Branches", _cyl(1.0, 1.0, 0.5, 6), _mat(Color(0.35, 0.25, 0.16), 0.9), br, [], g)
	# Grass tufts in the lawns (not on paving).
	var tufts: Array = []
	var tc: Array = []
	var tries := 0
	while tufts.size() < 420 and tries < 6000:
		tries += 1
		var x := rng.randf_range(X0 + 1, X1 - 1)
		var z := rng.randf_range(Z0 + 1, Z1 - 1)
		if _paved(x, z):
			continue
		var s := rng.randf_range(0.4, 0.8)
		tufts.append(Transform3D(Basis.from_scale(Vector3.ONE * s).rotated(Vector3.UP, rng.randf() * TAU), Vector3(x, -0.04, z)))
		var v := rng.randf_range(0.8, 1.1)
		tc.append(Color(v, v, v))
	_kit_scatter("Tufts", KIT_GRASS, tufts, tc, g, 1.0, true, false)


## Is (x, z) on paving or a play surface (no grass tufts there)?
func _paved(x: float, z: float) -> bool:
	var p := Vector2(x, z)
	if p.length() < 31.5:
		return true
	if Vector2(x + 14, z - 57).length() < 16.0:
		return true
	var rects := [Rect2(-42, -42, 84, 84), Rect2(-43, Z0, 86, 29), Rect2(42, Z0, 44, 31), Rect2(X0, 40, 46, 33),
		Rect2(-84, -65, 10, 107), Rect2(76, -41, 10, 101), Rect2(1, 40, 86, 32), Rect2(-75, -31, 33, 52), Rect2(43, -31, 34, 62),
		Rect2(-73, -67, 22, 22), Rect2(-41, 52, 14, 10), Rect2(-76, -3, 36, 9), Rect2(40, -5, 38, 9), Rect2(-86, -30, 12, 11)]
	for r: Rect2 in rects:
		if r.has_point(p):
			return true
	return false


# ---------------------------------------------------------------- spawns etc
func _spawns(g0: Node) -> void:
	var g := _group("Spawns", g0)
	# Protected bays (a low wall behind and both sides), each facing open,
	# stable floor; cover between each and the plaza.
	var spots := [["Spawn1", Vector3(-81.6, 0, 67.8), Vector3(0, 0, -1), concrete],     # parking
		["Spawn2", Vector3(-46.4, 0, -67.5), Vector3(0, 0, 1), granite],                   # north lawn
		["Spawn3", Vector3(37.5, 0, -48.0), Vector3(-1, 0, 0), white_stone],             # far tennis corner
		["Spawn4", Vector3(22, 0, 67.5), Vector3(1, 0, 0), granite]]                     # south pool path
	for s in spots:
		var p: Vector3 = s[1]
		var f: Vector3 = (s[2] as Vector3).normalized()
		var m: Material = s[3]
		_battle_spawn(s[0], p, f, g)
		var b := Basis(Vector3.UP, atan2(-f.x, -f.z))
		_solid_box("BayBack", Vector3(7, 1.6, 0.6), Transform3D(b, p + b * Vector3(0, 0.8, 3.6)), m, g, "concrete")
		for k: float in [-1.0, 1.0]:
			_solid_box("BaySide", Vector3(0.6, 1.6, 5.0), Transform3D(b, p + b * Vector3(k * 3.8, 0.8, 1.4)), m, g, "concrete")
		_own(_mi("BayPaint", _box(Vector3(5.6, 0.02, 6.0)), _mat(Color(0.95, 0.5, 0.1, 0.35), 0.6), Transform3D(b, p + b * Vector3(0, 0.02, 0.6))), g)


func _pickups(g0: Node) -> void:
	var g := _group("Pickups", g0)
	# The doc's plan: health in the parking barrier bay and by the far
	# court bench, turbo at the south path junction, weapons on the
	# monument steps and at the playground exit, special charge on the
	# pavilion roof.
	_battle_pickup("health", Vector3(-50, 0, 63.5), g)
	_battle_pickup("health", Vector3(30, 0, -68.6), g)
	_battle_pickup("turbo", Vector3(-14, 0, 45), g)
	_battle_pickup("weapon", Vector3(-14.5, 0, 7.8), g)
	_battle_pickup("weapon", Vector3(-44, 0, 4), g)
	_battle_pickup("special", Vector3(66, ROOF_Y, -54), g)
	# Extras on the other approaches (on nav points: open, drivable floor).
	_battle_pickup("weapon", Vector3(7, PED_H, 7), g, "homing")
	_battle_pickup("weapon", Vector3(14.5, 0, -7.8), g)
	for p: Vector3 in [Vector3(-79, 0, -56), Vector3(0, 0, -57.5), Vector3(81, 0, -36), Vector3(44, 0, 60.5), Vector3(-60, 0, 56.5),
			Vector3(46, 0, 0), Vector3(-80, 0, -8), Vector3(-25, 0, 57), Vector3(68, DECK_Y, -1), Vector3(-66, DECK_Y, -8)]:
		_battle_pickup("weapon", p, g)
	_battle_pickup("health", Vector3(81, 0, 0), g)
	_battle_pickup("health", Vector3(-62, 0, -62), g)
	_battle_pickup("turbo", Vector3(0, 0, -68.6), g)
	_battle_pickup("turbo", Vector3(60, POOL_Y, 51), g)
	_battle_pickup("turbo", Vector3(-81, 0, 38), g)
	_battle_pickup("special", Vector3(36, POOL_Y, 51), g)


func _navs(g0: Node) -> void:
	var g := _group("Nav", g0)
	var T := PED_H
	var R := ROOF_Y
	var D := DECK_Y
	var P := POOL_Y
	var pts := {
		# the ring
		"rNW": [Vector3(-36, 0, -36), ["rN", "rW", "pNW", "cSW", "lE2", "wNE"]],
		"rN": [Vector3(0, 0, -36), ["rNE", "tN", "cS"]],
		"rNE": [Vector3(36, 0, -36), ["rE", "pNE", "e1", "oS"]],
		"rE": [Vector3(36, 0, 0), ["rSE", "pE", "eW"]],
		"rSE": [Vector3(36, 0, 36), ["rS", "pSE", "eSW", "qN2"]],
		"rS": [Vector3(0, 0, 36), ["rSW", "tS", "fN", "qN1"]],
		"rSW": [Vector3(-36, 0, 36), ["rW", "pSW", "kE", "fN", "kNW"]],
		"rW": [Vector3(-36, 0, 0), ["pW", "wE"]],
		# the plaza (east and west halves, joined under the arch)
		"pNW": [Vector3(-17, 0, -17), ["pW"]],
		"pNE": [Vector3(17, 0, -17), ["pE"]],
		"pSE": [Vector3(17, 0, 17), ["pE"]],
		"pSW": [Vector3(-17, 0, 17), ["pW"]],
		"pW": [Vector3(-19, 0, 0), ["pE"]],
		"pE": [Vector3(19, 0, 0), []],
		# the platform
		"tNW": [Vector3(-7, T, -7), ["tN", "tSW"]],
		"tNE": [Vector3(7, T, -7), ["tN", "tSE"]],
		"tSE": [Vector3(7, T, 7), ["tS"]],
		"tSW": [Vector3(-7, T, 7), ["tS"]],
		"tN": [Vector3(0, T, -8.5), []],
		"tS": [Vector3(0, T, 8.5), []],
		# the courts
		"cNW": [Vector3(-37, 0, -68.6), ["cN", "cMW"]],
		"cN": [Vector3(0, 0, -68.6), ["cNE", "cM"]],
		"cNE": [Vector3(36, 0, -68.6), ["cME", "oN"]],
		"cMW": [Vector3(-36, 0, -57.5), ["cM", "cSW"]],
		"cM": [Vector3(0, 0, -57.5), ["cME", "cS"]],
		"cME": [Vector3(31, 0, -58), ["cSE", "vW"]],
		"cSW": [Vector3(-37, 0, -46.6), ["cS", "lE2"]],
		"cS": [Vector3(0, 0, -46.6), ["cSE"]],
		"cSE": [Vector3(26, 0, -46.6), []],
		# round the pavilion and under it
		"oN": [Vector3(48, 0, -67), ["vN"]],
		"oS": [Vector3(48, 0, -48), ["vU3", "e1"]],
		"vN": [Vector3(61.5, 0, -67), ["vNE", "vU1"]],
		"vNE": [Vector3(81, 0, -67), ["vE"]],
		"vE": [Vector3(81, 0, -51), ["e3", "vU2"]],
		"vU1": [Vector3(61.5, 0, -57), ["vU2", "vU3"]],
		"vU2": [Vector3(70.5, 0, -51), ["vU3"]],
		"vU3": [Vector3(61.5, 0, -50.5), []],
		# the roof
		"vW": [Vector3(59.5, R, -58), ["vC", "vS"]],
		"vC": [Vector3(66, R, -54), ["vS", "vE5"]],
		"vS": [Vector3(66.5, R, -48.5), ["vE5", "eRp"]],
		"vE5": [Vector3(72, R, -51), []],
		# the east playground
		"e1": [Vector3(47, 0, -36), ["eRp", "tB1", "eW"]],
		"e3": [Vector3(81, 0, -36), ["eRp", "eE"]],
		"eRp": [Vector3(66.5, 0, -22), ["eD"]],
		"eD": [Vector3(68, D, -1), ["eSl"]],
		"eW": [Vector3(46, 0, 0), ["eE", "eSW", "tB2"]],
		"eE": [Vector3(81, 0, 0), ["eSE"]],
		"eSl": [Vector3(66, 0, 23), ["eSW", "eSE"]],
		"eSW": [Vector3(46, 0, 26), ["qN2"]],
		"eSE": [Vector3(81, 0, 28), ["qNE"]],
		"tB1": [Vector3(54, 0, -32), ["tB2"]],
		"tB2": [Vector3(54, 0, -10), []],
		# the pool and the south pool path
		"qN1": [Vector3(8, 0, 40), ["qN2", "qW"]],
		"qN2": [Vector3(56, 0, 38), ["qNE"]],
		"qNE": [Vector3(80, 0, 38), ["qE"]],
		"qW": [Vector3(9, 0, 55), ["qW2", "qS1", "fE"]],
		"qW2": [Vector3(24, P, 54), ["qE2"]],
		"qE2": [Vector3(60, P, 51), ["qE"]],
		"qE": [Vector3(77, 0, 51), ["qS3"]],
		"qS1": [Vector3(10, 0, 60.5), ["qS2", "fE"]],
		"qS2": [Vector3(44, 0, 60.5), ["qS3"]],
		"qS3": [Vector3(80, 0, 60.5), []],
		# the fountain roundabout
		"fN": [Vector3(-14, 0, 46), ["fE", "fW"]],
		"fE": [Vector3(-3, 0, 57), ["fS"]],
		"fS": [Vector3(-14, 0, 68), ["fW"]],
		"fW": [Vector3(-25, 0, 57), ["kE"]],
		# the parking lot
		"kE": [Vector3(-38, 0, 55), ["kN", "kS"]],
		"kS": [Vector3(-44, 0, 68.5), ["fS"]],
		"kN": [Vector3(-60, 0, 56.5), ["kW"]],
		"kW": [Vector3(-81, 0, 56.5), ["kNW"]],
		"kNW": [Vector3(-81, 0, 38), ["wSW"]],
		# the west playground
		"wNW": [Vector3(-80, 0, -36), ["wNE", "wW", "wSl", "lSW"]],
		"wNE": [Vector3(-48, 0, -36), ["wSl", "wE", "lS"]],
		"wW": [Vector3(-80, 0, -8), ["wE", "wSW"]],
		"wE": [Vector3(-46, 0, -8), ["wSE", "wRp"]],
		"wSW": [Vector3(-80, 0, 30), ["wSE", "tA1", "wRp"]],
		"wSE": [Vector3(-46, 0, 30), ["tA2"]],
		"wSl": [Vector3(-66, 0, -31), ["wDk"]],
		"wDk": [Vector3(-66, D, -8), ["wRp"]],
		"wRp": [Vector3(-66, 0, 15), ["tA1"]],
		"tA1": [Vector3(-70, 0, 23), ["tA2"]],
		"tA2": [Vector3(-46, 0, 23), []],
		# the north lawn
		"lNW": [Vector3(-79, 0, -68.5), ["lW", "lN"]],
		"lW": [Vector3(-79, 0, -56), ["lSW", "gNW"]],
		"lSW": [Vector3(-79, 0, -44), ["lS"]],
		"lN": [Vector3(-62, 0, -69.5), ["gNW"]],
		"gNW": [Vector3(-68, 0, -62), ["gNE", "gSW"]],
		"gNE": [Vector3(-56, 0, -62), ["gSE", "lE"]],
		"gSE": [Vector3(-56, 0, -50), ["gSW", "lE"]],
		"gSW": [Vector3(-68, 0, -50), ["lS"]],
		"lS": [Vector3(-61, 0, -41.5), ["lE2"]],
		"lE": [Vector3(-47, 0, -56), ["lE2"]],
		"lE2": [Vector3(-46.5, 0, -44.5), []],
	}
	for id in pts:
		_nav(id, pts[id][0], pts[id][1], g)
