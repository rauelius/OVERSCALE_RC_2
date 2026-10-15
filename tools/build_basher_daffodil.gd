extends "res://tools/arena_kit.gd"
## Basher Park level 6: Daffodil Festival (Rauel's design doc, level 6;
## concept art direction B6: Meriden's spring festival in Hubbard Park on a
## bright spring morning, oceans of daffodils, white-and-yellow striped
## tents, carnival kit, Mirror Lake, Castle Craig on the hilltop).
## North is -z, east is +x. The level runs downhill from north to south:
##   - Castle Craig (z -298..-226, the summit plateau at y 36): the stone
##     tower, the observation deck round it (y 41.5; the start, facing
##     south over the drop; laptop 3 behind the tower base), the metal stair
##     rail down its east side, the stone guardrails along the crest.
##   - Three descents (z -226..-94, down to y 12): the road down the west
##     side (guardrail rail, kerbs), Daffodil Hill in the middle (rolling
##     field jumps, packed paths, hay kickers and the hay pyramid with K,
##     flower planters, split-rail fence rails, fenced daffodil beds,
##     recovery shelves) and the dirt trail down the east side (log and rock
##     kickers, a fallen-log rail, woods). They meet at the convergence
##     plaza (z -94..-64).
##   - The Vendor Midway (z -64..40, the downhill lane x -12..12): five food
##     trucks down its east side with the connected striped awnings (their
##     reinforced front edge is the signature rail, top to bottom), the
##     hay ramp onto the first truck's roof, P on the third; west of the
##     lane the hay maze, the ramp tent, the lost-and-found tent (laptop 1),
##     the bunting line, picnic tables; behind the trucks the generator
##     and bin row (precision gaps), carts, balloons, the giant cone.
##   - The Carnival Grounds (z 40..138, flat at y 5): the Ferris wheel (its
##     rim a launch rail from the loading platform, gondola lips), the
##     carousel (its brass edge a round rail), the Tilt-A-Whirl (O in one
##     of its tubs), the game booths (their counters launch toward the
##     lake), the funhouse (mirror maze, laptop 2, downhill exit chute).
##   - Mirror Lake and the lower park (z 140..240, y 0.6): the boardwalk
##     along the lake's east shore (its railing a rail), the dock with its
##     gap and T-head, the moored tour boat (canopy rail), the stone arch
##     bridge to the duck island, the dry fountain (C on its rim), the
##     bandstand, the festival stage (front quarter pipe and lip, roof rail,
##     speaker stacks, the crawl-through underneath with E).
##   - The lower parking and the shuttle loop (z 238..276): the parked
##     shuttle buses (roof racks, T), the loop lane and the shuttle stop at
##     its west end: a three-second ride back up to the Castle Craig deck
##     (scripts/stunt/daffodil_shuttle.gd), the clock still running.
## Water resets you on the nearest dockhead (DropReset).
## Scale: the doc's 260 x 65 m, about 2.2 x 2.6 times (574 x 172 m inside
## the fences). Built in world metres on a height-field hill.
## Run: godot --headless --path . --script res://tools/build_basher_daffodil.gd

const PLAT_Y := 36.0          # the Castle Craig summit
const DECK_Y := 41.5          # the observation deck
const TOWER := Vector3(0, 36, -264)
const TOWER_R := 12.0
const DECK_R := 24.0
const CARN_Y := 5.0           # the carnival grounds
const LOW_Y := 0.6            # the lower park
const WATER_Y := -0.4
const STAGE_Y := 4.6
const LAKE_X1 := -18.0        # the lake's east shore (the boardwalk's edge)
const LAKE_Z0 := 158.0
const LAKE_Z1 := 236.0
const ISLAND := Vector3(-50, 0.9, 210)
const FOUNT := Vector3(18, 0.6, 188)
const BAND := Vector3(58, 0.6, 186)
const RAIL_X := 10.6          # the awning rail (signature)
const AWN_H := 5.6            # its height over the lane
const TRUCK_X := 16.25
const TRUCK_Z := [-56.0, -36.5, -17.0, 2.5, 22.0]
const SIG_Z0 := -64.5
const SIG_Z1 := 30.0
const FERRIS := Vector3(-54, 44, 96)
const FERRIS_R := 28.0
const CAROUSEL := Vector3(14, 5, 96)
const TILT := Vector3(56, 5, 70)
## Rolling field jumps across Daffodil Hill: [z, height, width].
const RIDGES := [[-186.0, 2.2, 5.5], [-156.0, 2.0, 5.0], [-100.0, 1.6, 5.0]]
const BX := 86.0              # the side fences (x = +-BX)
const NZ := -298.0            # the north wall
const SZ := 276.0             # the south fence

## Flattened shelves on the hill: [x, z, radius, blend, y].
var _terr: Array = []
var _start_xf := Transform3D.IDENTITY

var m_asphalt: StandardMaterial3D
var m_lane: StandardMaterial3D
var m_pavers: ShaderMaterial
var m_flag: ShaderMaterial
var m_castle: ShaderMaterial
var m_granite: ShaderMaterial
var m_path: ShaderMaterial
var m_dirt: ShaderMaterial
var m_sawdust: ShaderMaterial
var m_gravel: ShaderMaterial
var m_hay: ShaderMaterial
var m_tile: ShaderMaterial
var m_water: ShaderMaterial
var m_planks: StandardMaterial3D
var m_dock: StandardMaterial3D
var m_wood: StandardMaterial3D
var m_white_wood: StandardMaterial3D
var m_steel: StandardMaterial3D
var m_iron: StandardMaterial3D
var m_chrome: StandardMaterial3D
var m_mirror: StandardMaterial3D
var m_yellow: StandardMaterial3D
var m_red: StandardMaterial3D
var m_white: StandardMaterial3D
var m_cream: StandardMaterial3D
var m_dark: StandardMaterial3D
var m_glass: StandardMaterial3D
var m_canvas: StandardMaterial3D
var m_vcol: StandardMaterial3D
var m_bark: StandardMaterial3D
var m_rubber: StandardMaterial3D
var m_plastic: StandardMaterial3D

## Batched details: key -> [mesh, material, transforms, shadows, colors].
var _sc := {}
var _tree_xf: Array = []
var _pine_xf: Array = []
var _bush_xf: Array = []
## Striped canvas (tents, awnings, canopies): one vertex-coloured mesh.
var _cv_v := PackedVector3Array()
var _cv_n := PackedVector3Array()
var _cv_c := PackedColorArray()
## Daffodils: per part, transforms and colours.
var _fl := {"stem": [[], []], "leaf": [[], []], "petal": [[], []], "cup": [[], []]}

const C_YEL := Color(1.0, 0.82, 0.14)
const C_WHT := Color(0.97, 0.96, 0.9)
const C_RED := Color(0.88, 0.2, 0.18)
const C_SKY := Color(0.4, 0.68, 0.92)
const C_MINT := Color(0.5, 0.86, 0.7)
const C_PINK := Color(0.98, 0.6, 0.72)
const C_ORG := Color(1.0, 0.56, 0.16)
const C_LIL := Color(0.72, 0.6, 0.92)


func _configure() -> void:
	EDGE_RAILS = true
	OUT = "res://scenes/basher/daffodil.tscn"
	TRACK_ID = "basher_daffodil"
	TRACK_NAME = "Daffodil Festival"
	ARENA = true
	USE_TERRAIN = true
	GRID_X0 = -170.0
	GRID_X1 = 170.0
	GRID_Z0 = -380.0
	GRID_Z1 = 360.0
	CELL = 2.5
	TERRAIN_SURFACE = "grass"
	TERRAIN_PARAMS = {"grass_a": Color(0.5, 0.68, 0.22), "grass_b": Color(0.34, 0.54, 0.15),
		"rock_a": Color(0.6, 0.57, 0.52), "rock_b": Color(0.45, 0.43, 0.4), "sand": Color(0.78, 0.7, 0.5), "volcano": Vector2(90000, 90000)}
	HORIZON = true
	# A bright spring morning: the sun up in the east-south-east, on your
	# left looking down the hill from the deck.
	SUN = {"color": Color(1.0, 0.95, 0.86), "energy": 1.2, "rot": Vector3(-34, 68, 0)}
	SKY = {"top": Color(0.32, 0.54, 0.86), "horizon": Color(0.8, 0.87, 0.95), "ground": Color(0.3, 0.38, 0.22)}
	LOOK = {"sky": "kloppenheim_07_puresky", "sky_energy": 1.75, "sun_energy": 1.8, "warmth": 0.28, "sun_el": 34.0, "min_sun": 30.0,
		"haze": 0.0006, "saturation": 1.24, "ao": 2.0, "ambient": 0.78}
	_terr.clear()
	for t: Array in [[-18.0, -126.0, 16.0, 8.0], [-28.0, -205.0, 6.0, 5.0], [28.0, -138.0, 6.0, 5.0]]:
		var tx: float = t[0]
		var tz: float = t[1]
		_terr.append([tx, tz, t[2], t[3], _prof(tz) + _ridges(tx, tz)])


func _base_height(x: float, z: float) -> float:
	return _H(x, z)


func _features() -> void:
	_mats()
	_reg_all()
	var g := _group("Daffodil")
	_ground(g)
	_castle(g)
	_road(g)
	_hill(g)
	_trail(g)
	_plaza(g)
	_midway(g)
	_back_lot(g)
	_carnival(g)
	_ferris(g)
	_carousel(g)
	_tilt(g)
	_booths(g)
	_funhouse(g)
	_lake(g)
	_lower_park(g)
	_stage(g)
	_parking(g)
	_boundary(g)
	_far(g)
	_flowers_outside()
	_collectibles(g)
	_career(g)
	_sounds(g)
	_flush(g)
	var start := Marker3D.new()
	start.name = "Start"
	_start_xf = Transform3D(Basis(Vector3.UP, PI), Vector3(0, DECK_Y + 0.6, -240))
	start.transform = _start_xf
	_own(start, _root)
	_shuttle_stop(g)
	_manager("StuntManager", "res://scripts/stunt/stunt_manager.gd", {
		"level_id": "daffodil", "bounds_polygon": PackedVector2Array([Vector2(-BX, NZ), Vector2(BX, NZ), Vector2(BX, SZ), Vector2(-BX, SZ)]), "level_name": "Daffodil Festival", "target_score": 35000,
		"music_track": "park", "start_path": NodePath("../Start"), "kill_height": -12.0,
		"has_signature": true, "signature_name": "CONNECTED AWNINGS"})


# ================================================================ the ground
## The hill's long profile (north to south).
func _prof(z: float) -> float:
	if z <= -226.0:
		return PLAT_Y
	if z <= -82.0:
		var t := (z + 226.0) / 144.0
		return 12.0 + 24.0 * (1.0 - t * t * (3.0 - 2.0 * t))
	if z <= 40.0:
		return 12.0 - 7.0 * (z + 82.0) / 122.0
	if z <= 138.0:
		return CARN_Y
	if z <= 166.0:
		var t := (z - 138.0) / 28.0
		return CARN_Y - (CARN_Y - LOW_Y) * t * t * (3.0 - 2.0 * t)
	return LOW_Y


func _ridges(x: float, z: float) -> float:
	if z < -222.0 or z > -86.0:
		return 0.0
	var fade := 1.0 - smoothstep(30.0, 37.0, absf(x))
	if fade <= 0.0:
		return 0.0
	var h := 0.0
	for r: Array in RIDGES:
		var dz := (z - float(r[0])) / float(r[2])
		h += float(r[1]) * exp(-dz * dz)
	return h * fade


## Signed distance to Mirror Lake's shore (negative = in the water). The
## lake runs on west past the fence, out of the park.
func _lake_sd(x: float, z: float) -> float:
	var c := Vector2(-259.0, (LAKE_Z0 + LAKE_Z1) * 0.5)
	var b := Vector2(241.0, (LAKE_Z1 - LAKE_Z0) * 0.5)
	var rr := 3.0
	var q := Vector2(absf(x - c.x), absf(z - c.y)) - b + Vector2(rr, rr)
	return Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length() + minf(maxf(q.x, q.y), 0.0) - rr


## The ground height anywhere (the terrain is built from this).
func _H(x: float, z: float) -> float:
	var h := _prof(z) + _ridges(x, z)
	var ax := absf(x)
	if ax > 92.0:
		h += (sin(x * 0.05 + z * 0.02) * 2.0 + sin(z * 0.043 - x * 0.03) * 1.6 + 1.2) * smoothstep(92.0, 125.0, ax)
	if z < NZ - 6.0:
		h += sin(x * 0.04) * 1.5 * smoothstep(NZ - 6.0, NZ - 40.0, z)
	for t: Array in _terr:
		var d := Vector2(x - float(t[0]), z - float(t[1])).length()
		var r: float = t[2]
		var bl: float = t[3]
		if d < r + bl:
			h = lerpf(float(t[4]), h, smoothstep(r, r + bl, d))
	var sd := _lake_sd(x, z)
	if sd < 0.0:
		var deep := lerpf(h, -3.2, smoothstep(0.0, 4.5, -sd))
		var di := Vector2(x - ISLAND.x, z - ISLAND.z).length()
		h = lerpf(ISLAND.y, deep, smoothstep(9.0, 13.0, di))
	return h


func _normal(x: float, z: float) -> Vector3:
	var e := 0.6
	return Vector3(_H(x - e, z) - _H(x + e, z), 2.0 * e, _H(x, z - e) - _H(x, z + e)).normalized()


func _on(x: float, z: float, lift := 0.0) -> Vector3:
	return Vector3(x, _H(x, z) + lift, z)


# ---------------------------------------------------------------- seams
# Oct 11 notes (drifting from grass onto a road or path slipped, hopped or
# flipped the car): every path, road, plaza and floor lying on the ground
# stood 2-14 cm proud of the terrain's collision somewhere along its edge
# (the terrain's 2.5 m cells cut across the hill's curves, so even an edge
# "on the ground" sat above it), and that lip threw a drifting car 4-9 m/s
# up. Now their collision meets the ground flush: just under it all along
# their edges (FLUSH_EDGE), at their looks' height (or FLUSH_TOP above a
# flat floor) inside; their looks are as before (nothing z-fights).
const FLUSH_TOP := 0.005
const FLUSH_EDGE := -0.01
const FLUSH_CH := 0.4


## The terrain's collision height at (x, z): the lower of the two ways a
## cell can be cut into triangles, so it's never above the real one.
func _th(x: float, z: float) -> float:
	var fx := clampf((x - GRID_X0) / CELL, 0.0, nx - 1.001)
	var fz := clampf((z - GRID_Z0) / CELL, 0.0, nz - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx - ix
	var tz := fz - iz
	var h00 := heights[iz * nx + ix]
	var h10 := heights[iz * nx + ix + 1]
	var h01 := heights[(iz + 1) * nx + ix]
	var h11 := heights[(iz + 1) * nx + ix + 1]
	var a := h00 + (h10 - h00) * tx + (h01 - h00) * tz if tx + tz <= 1.0 else h11 + (h01 - h11) * (1.0 - tx) + (h10 - h11) * (1.0 - tz)
	var b := h00 + (h10 - h00) * tx + (h11 - h10) * tz if tx >= tz else h00 + (h01 - h00) * tz + (h11 - h01) * tx
	return minf(a, b)


## The lowest the terrain gets along a..b (x, z), every 0.25 m.
func _th_min(a: Vector2, b: Vector2) -> float:
	var n := maxi(1, int(ceil(a.distance_to(b) / 0.25)))
	var m := INF
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		m = minf(m, _th(p.x, p.y))
	return m


## The collision height for a point `v` on the edge of a piece lying on
## the ground (its looks there at v.y), its edge running on to the points
## `nbs`: just under the terrain all along those edges, so the straight
## edge between them never stands above it (the terrain's cells cut
## across the hill's ridges: up to ~30 cm under the looks there); never
## more than 50 cm under its looks.
func _seam_y(v: Vector3, nbs: Array) -> float:
	var m := _th(v.x, v.z)
	for q: Vector3 in nbs:
		m = minf(m, _th_min(Vector2(v.x, v.z), Vector2(q.x, q.z)))
	return clampf(m + FLUSH_EDGE, v.y - 0.5, v.y)


## A box floor (_floor, _bx: not turned) lying on a floor at `floor_y`:
## its collision a convex slab FLUSH_TOP above that floor inside, coming
## down to FLUSH_EDGE under it at its edges over FLUSH_CH.
func _flush_box(sb: StaticBody3D, floor_y: float) -> void:
	var cs := sb.get_child(0) as CollisionShape3D
	var size := (cs.shape as BoxShape3D).size
	var base := floor_y - sb.position.y
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var c := minf(FLUSH_CH, minf(hx, hz) * 0.5)
	var pts := PackedVector3Array()
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			pts.append(Vector3(sx * hx, base - 0.3, sz * hz))
			pts.append(Vector3(sx * hx, base + FLUSH_EDGE, sz * hz))
			pts.append(Vector3(sx * (hx - c), base + FLUSH_TOP, sz * (hz - c)))
	var shape := ConvexPolygonShape3D.new()
	shape.points = pts
	cs.shape = shape


## A basis lying on the ground at (x, z), turned `yaw` (its -Z forward).
func _slope_basis(x: float, z: float, yaw: float) -> Basis:
	var n := _normal(x, z)
	var fx := Basis(Vector3.UP, yaw).x
	var bx := (fx - n * fx.dot(n)).normalized()
	var bz := bx.cross(n).normalized()
	return Basis(bx, n, bz)


# ================================================================ helpers
func _shader(path: String, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	return m


func _blocks(a: Color, b: Color, joint: Color, block: Vector2, jw := 0.06) -> ShaderMaterial:
	return _shader("res://shaders/stone_blocks.gdshader", {"stone_a": a, "stone_b": b, "joint": joint, "block": block, "joint_w": jw})


func _mats() -> void:
	m_asphalt = _tex_mat(Color(0.33, 0.33, 0.35), "asphalt", 0.08, 0.9)
	m_lane = _tex_mat(Color(0.42, 0.41, 0.41), "asphalt", 0.07, 0.9)
	m_pavers = _blocks(Color(0.86, 0.8, 0.7), Color(0.76, 0.7, 0.6), Color(0.58, 0.54, 0.48), Vector2(2.4, 1.2), 0.08)
	m_flag = _blocks(Color(0.74, 0.7, 0.64), Color(0.64, 0.61, 0.56), Color(0.46, 0.44, 0.4), Vector2(2.8, 2.0), 0.08)
	m_castle = _blocks(Color(0.62, 0.57, 0.5), Color(0.5, 0.47, 0.43), Color(0.34, 0.32, 0.3), Vector2(1.8, 0.9), 0.06)
	m_granite = _blocks(Color(0.7, 0.67, 0.62), Color(0.58, 0.56, 0.52), Color(0.4, 0.38, 0.36), Vector2(2.2, 0.9), 0.05)
	m_path = _shader("res://shaders/dirt_floor.gdshader", {"base_color": Color(0.7, 0.6, 0.44), "dark_color": Color(0.56, 0.46, 0.32)})
	m_dirt = _shader("res://shaders/dirt_floor.gdshader", {"base_color": Color(0.55, 0.42, 0.28), "dark_color": Color(0.4, 0.3, 0.19)})
	m_sawdust = _shader("res://shaders/dirt_floor.gdshader", {"base_color": Color(0.82, 0.68, 0.46), "dark_color": Color(0.68, 0.54, 0.34)})
	m_gravel = _shader("res://shaders/dirt_floor.gdshader", {"base_color": Color(0.66, 0.63, 0.58), "dark_color": Color(0.52, 0.5, 0.46)})
	m_hay = _blocks(Color(0.93, 0.78, 0.4), Color(0.84, 0.68, 0.32), Color(0.62, 0.48, 0.2), Vector2(2.6, 1.1), 0.09)
	m_tile = _shader("res://shaders/grid.gdshader", {"base_color": Color(0.62, 0.8, 0.86), "line_color": Color(0.93, 0.95, 0.95), "cell_size": 1.0, "line_width": 0.06})
	m_water = _shader("res://shaders/sea.gdshader", {"shallow": Color(0.3, 0.55, 0.62), "deep": Color(0.12, 0.32, 0.45), "shore_point": Vector2(-18, 197), "rough": 0.06, "spec": 0.7})
	m_planks = _tex_mat(Color(0.84, 0.72, 0.56), "planks", 0.22, 0.85)
	m_dock = _tex_mat(Color(0.74, 0.62, 0.48), "planks", 0.22, 0.85)
	m_wood = _tex_mat(Color(0.74, 0.54, 0.34), "planks", 0.4, 0.7)
	m_white_wood = _mat(Color(0.96, 0.95, 0.91), 0.7)
	m_steel = _mat(Color(0.6, 0.62, 0.65), 0.4, 0.75)
	m_iron = _mat(Color(0.16, 0.2, 0.18), 0.6, 0.6)
	m_chrome = _mat(Color(0.88, 0.89, 0.92), 0.18, 0.95)
	m_mirror = _mat(Color(0.78, 0.86, 0.96), 0.08, 0.55, 0.12)
	m_yellow = _mat(C_YEL, 0.55, 0.1)
	m_red = _mat(C_RED, 0.5, 0.1)
	m_white = _mat(Color(0.95, 0.95, 0.93), 0.6)
	m_cream = _mat(Color(0.97, 0.92, 0.78), 0.6)
	m_dark = _mat(Color(0.1, 0.1, 0.11), 0.8)
	m_glass = _mat(Color(0.7, 0.86, 0.95, 0.35), 0.05, 0.2)
	m_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	m_canvas = StandardMaterial3D.new()
	m_canvas.vertex_color_use_as_albedo = true
	m_canvas.roughness = 0.75
	m_vcol = StandardMaterial3D.new()
	m_vcol.vertex_color_use_as_albedo = true
	m_vcol.roughness = 0.6
	m_bark = _mat(Color(0.38, 0.27, 0.17), 0.95)
	m_rubber = _mat(Color(0.07, 0.07, 0.08), 0.85)
	m_plastic = _mat(Color(0.2, 0.55, 0.32), 0.5)


func _reg_all() -> void:
	var unit := _box(Vector3.ONE)
	var rod := _cyl(1.0, 1.0, -1.0, 8)
	_reg("Dark", unit, m_dark)
	_reg("Iron", unit, m_iron)
	_reg("Steel", unit, m_steel)
	_reg("Yellow", unit, m_yellow)
	_reg("Red", unit, m_red)
	_reg("White", unit, m_white)
	_reg("Cream", unit, m_cream)
	_reg("Plank", unit, m_wood)
	_reg("WhiteWood", unit, m_white_wood)
	_reg("Hay", unit, m_hay)
	_reg("Castle", unit, m_castle)
	_reg("Granite", unit, m_granite)
	_reg("Line", unit, _mat(Color(0.95, 0.95, 0.92), 0.6), false)
	_reg("YellowLine", unit, _mat(Color(1.0, 0.8, 0.15), 0.6), false)
	_reg("KerbR", unit, _mat(Color(0.86, 0.16, 0.14), 0.6), false)
	_reg("KerbW", unit, _mat(Color(0.95, 0.95, 0.93), 0.6), false)
	_reg("WinLit", unit, _mat(Color(1.0, 0.8, 0.48), 0.3, 0.0, 1.6), false)
	_reg("WinDark", unit, _mat(Color(0.2, 0.27, 0.34), 0.12, 0.4), false)
	_reg("Glass", unit, m_glass, false)
	_reg("Lamp", unit, _mat(Color(1.0, 0.86, 0.6), 0.3, 0.0, 2.6), false)
	_reg("Rubber", unit, m_rubber)
	_reg("Chrome", unit, m_chrome)
	_reg("Mirror", unit, m_mirror)
	_reg("Col", unit, m_vcol)
	_reg("RodSteel", rod, m_steel)
	_reg("RodIron", rod, m_iron)
	_reg("RodWhite", rod, m_white_wood)
	_reg("RodWood", rod, _mat(Color(0.45, 0.33, 0.22), 0.9))
	_reg("RodBark", rod, m_bark)
	_reg("RodYellow", rod, m_yellow)
	_reg("RodRed", rod, m_red)
	_reg("RodCol", rod, m_vcol)
	_reg("String", _cyl(1.0, 1.0, -1.0, 4), _mat(Color(0.9, 0.9, 0.88), 0.8), false)
	_reg("Wheel", _cyl(1.0, 1.0, -1.0, 14), m_rubber)
	_reg("Disc", _cyl(1.0, 1.0, -1.0, 24), m_vcol)
	_reg("Bulb", _sphere(1.0, 6), _mat(Color(1.0, 0.86, 0.55), 0.3, 0.0, 3.2), false)
	_reg("BulbCol", _sphere(1.0, 6), _vcol_emit(), false)
	_reg("Ball", _sphere(1.0, 10), m_vcol)
	_reg("Balloon", _sphere(1.0, 10), _balloon_mat())
	_reg("Leaf", _sphere(1.0, 8), _mat(Color(0.3, 0.52, 0.18), 0.95))
	_reg("Rock", _sphere(1.0, 7), _mat(Color(0.56, 0.54, 0.5), 0.95))
	var pen := PrismMesh.new()
	pen.size = Vector3(1, 1, 0.04)
	_reg("Pennant", pen, m_vcol, false)
	var cone := _cyl(0.0, 1.0, 1.0, 14)
	_reg("ConeCol", cone, m_vcol)


func _vcol_emit() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.emission_enabled = true
	m.emission = Color(1.0, 0.9, 0.7)
	m.emission_energy_multiplier = 1.4
	m.roughness = 0.3
	return m


func _balloon_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.2
	m.metallic_specular = 0.8
	return m


func _reg(key: String, mesh: Mesh, mat: Material, shadows := true) -> void:
	if not _sc.has(key):
		_sc[key] = [mesh, mat, [], shadows, []]


func _put(key: String, xf: Transform3D, col := Color(1, 1, 1)) -> void:
	(_sc[key][2] as Array).append(xf)
	(_sc[key][4] as Array).append(col)


func _flush(parent: Node) -> void:
	var g := _group("Details", parent)
	for k: String in _sc:
		var e: Array = _sc[k]
		if (e[2] as Array).is_empty():
			continue
		var cols: Array = []
		if (e[1] as Material) is StandardMaterial3D and ((e[1] as StandardMaterial3D).vertex_color_use_as_albedo):
			cols = e[4]
		_scatter(k, e[0], e[1], e[2], cols, g, bool(e[3]))
	if not _tree_xf.is_empty():
		_kit_scatter("Trees", KIT_ROUND, _tree_xf, [], g, 1.0, true)
	if not _pine_xf.is_empty():
		_kit_scatter("Pines", KIT_PINES, _pine_xf, [], g, 1.0, true)
	if not _bush_xf.is_empty():
		_kit_scatter("Bushes", KIT_BUSHES, _bush_xf, [], g, 1.0, true)
	# The flowers.
	var parts := {"stem": [_cyl(1.0, 1.0, -1.0, 5), _mat(Color(0.3, 0.55, 0.18), 0.8)],
		"leaf": [_box(Vector3.ONE), _mat(Color(0.32, 0.58, 0.2), 0.8)],
		"petal": [_cyl(1.0, 1.0, -1.0, 6), m_vcol],
		"cup": [_cyl(0.55, 1.0, 1.0, 10), _mat(Color(1.0, 0.64, 0.1), 0.6)]}
	for k: String in parts:
		var e: Array = _fl[k]
		if (e[0] as Array).is_empty():
			continue
		_scatter("Daffodil" + k.capitalize(), parts[k][0], parts[k][1], e[0], e[1] if k == "petal" else [], g, false)
	# The canvas.
	if not _cv_v.is_empty():
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = _cv_v
		arr[Mesh.ARRAY_NORMAL] = _cv_n
		arr[Mesh.ARRAY_COLOR] = _cv_c
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		_own(_mi("Canvas", am, m_canvas), g)


## A unit-box transform: centre, size, turned by `b`.
func _bxf(c: Vector3, s: Vector3, b := Basis.IDENTITY) -> Transform3D:
	return Transform3D(b * Basis.from_scale(s), c)


func _vb(key: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, col := Color(1, 1, 1)) -> void:
	_put(key, _bxf(Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5), Vector3(x1 - x0, y1 - y0, z1 - z0)), col)


func _bx(nm: String, x0: float, x1: float, y0: float, y1: float, z0: float, z1: float, mat: Material, parent: Node, surface := "concrete") -> StaticBody3D:
	return _solid_box(nm, Vector3(x1 - x0, y1 - y0, z1 - z0), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, (y0 + y1) * 0.5, (z0 + z1) * 0.5)), mat, parent, surface)


## A batched round bar from a to b.
func _rod(key: String, a: Vector3, b: Vector3, r: float, col := Color(1, 1, 1)) -> void:
	var d := b - a
	if d.length() < 0.01:
		return
	var n := d.normalized()
	if n.y < -0.999:
		n = -n
	var q := Quaternion(Vector3.UP, n) if n.y < 0.999 else Quaternion.IDENTITY
	_put(key, Transform3D(Basis(q) * Basis.from_scale(Vector3(r, d.length(), r)), (a + b) * 0.5), col)


func _yaw_of(f: Vector3) -> float:
	return atan2(-f.x, -f.z)


## A solid box standing on the slope at (x, z): its bottom on the ground
## (sunk `sink`), its sides square to the ground there, turned `yaw`.
func _obox(nm: String, x: float, z: float, size: Vector3, yaw: float, mat: Material, parent: Node, surface := "concrete", lift := 0.0, sink := 0.12) -> StaticBody3D:
	var b := _slope_basis(x, z, yaw)
	var c := _on(x, z) + b.y * (size.y * 0.5 + lift - sink)
	return _solid_box(nm, size, Transform3D(b, c), mat, parent, surface)


## The same, batched (looks only), `y0` above the ground.
func _oput(key: String, x: float, z: float, size: Vector3, yaw: float, y0 := 0.0, col := Color(1, 1, 1)) -> void:
	var b := _slope_basis(x, z, yaw)
	_put(key, _bxf(_on(x, z) + b.y * (y0 + size.y * 0.5), size, b), col)


## A solid cylinder standing on the ground.
func _ocyl(nm: String, x: float, z: float, r: float, h: float, mat: Material, parent: Node, y0 := -0.1) -> StaticBody3D:
	return _solid_cyl(nm, r, h, _on(x, z, y0 + h * 0.5), mat, parent)


## A ramp (a kicker on any ground): its foot at `foot` (y = the ground
## there, or the given base when `on_ground` is off), driving up it faces
## `yaw`; it rises to the absolute height `top_y` over `length`, then a
## flat table `table` long. Solid to below the ground; grindable sides and
## lip (unless `edges` is off).
func _ramp(nm: String, foot: Vector3, yaw: float, length: float, width: float, top_y: float, mat: Material, parent: Node, table := 0.0, surface := "wood", on_ground := true, edges := true) -> StaticBody3D:
	var b := Basis(Vector3.UP, yaw)
	var f := b * Vector3(0, 0, -1)
	var s := b * Vector3(1, 0, 0) * width * 0.5
	var lip := foot + f * length
	var end := foot + f * (length + table)
	var pts := PackedVector3Array()
	var gf: Array = []
	for p: Vector3 in [foot - s, foot + s]:
		var gy := _H(p.x, p.z) + 0.02 if on_ground else foot.y
		pts.append(Vector3(p.x, gy, p.z))
		pts.append(Vector3(p.x, gy - 0.9, p.z))
		gf.append(Vector3(p.x, gy, p.z))
	for p: Vector3 in [lip - s, lip + s, end - s, end + s]:
		var gy := _H(p.x, p.z) if on_ground else foot.y
		pts.append(Vector3(p.x, top_y, p.z))
		pts.append(Vector3(p.x, minf(gy, top_y) - 0.9, p.z))
	var sb := _hull_body(nm, pts, Transform3D.IDENTITY, mat, parent, surface)
	if edges:
		var id := Transform3D.IDENTITY
		_edge(gf[0] + f * 0.3 + Vector3.UP * 0.05, Vector3(lip.x - s.x, top_y, lip.z - s.z), id, "RAMP EDGE", parent)
		_edge(gf[1] + f * 0.3 + Vector3.UP * 0.05, Vector3(lip.x + s.x, top_y, lip.z + s.z), id, "RAMP EDGE", parent)
		if table > 0.0:
			for k: float in [-1.0, 1.0]:
				_edge(Vector3(lip.x + s.x * k, top_y, lip.z + s.z * k), Vector3(end.x + s.x * k, top_y, end.z + s.z * k), id, "TABLE EDGE", parent)
		_edge(Vector3(end.x - s.x, top_y, end.z - s.z), Vector3(end.x + s.x, top_y, end.z + s.z), id, "LIP", parent)
	return sb


## A sheet following the ground over a rectangle (paving, a lane), `lift`
## above it, solid.
func _drape(nm: String, x0: float, x1: float, z0: float, z1: float, mat: Material, parent: Node, lift := 0.07, surface := "concrete", step := 2.0) -> StaticBody3D:
	var nx := maxi(1, int(ceil((x1 - x0) / step)))
	var nz := maxi(1, int(ceil((z1 - z0) / step)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var grid: Array = []
	for iz in nz + 1:
		var row: Array = []
		for ix in nx + 1:
			var x := lerpf(x0, x1, float(ix) / nx)
			var z := lerpf(z0, z1, float(iz) / nz)
			var edge := ix == 0 or iz == 0 or ix == nx or iz == nz
			row.append(_on(x, z, lift * 0.35 if edge else lift))
		grid.append(row)
	# Its collision: flush with the ground along its edges (see FLUSH_EDGE).
	var grid_c: Array = []
	for iz in nz + 1:
		var row_c: Array = []
		for ix in nx + 1:
			var v: Vector3 = grid[iz][ix]
			var nbs: Array = []
			if iz == 0 or iz == nz:
				for j: int in [ix - 1, ix + 1]:
					if j >= 0 and j <= nx:
						nbs.append(grid[iz][j])
			if ix == 0 or ix == nx:
				for j: int in [iz - 1, iz + 1]:
					if j >= 0 and j <= nz:
						nbs.append(grid[j][ix])
			row_c.append(Vector3(v.x, _seam_y(v, nbs), v.z) if not nbs.is_empty() else v)
		grid_c.append(row_c)
	for iz in nz:
		for ix in nx:
			var a: Vector3 = grid[iz][ix]
			var b: Vector3 = grid[iz][ix + 1]
			var c: Vector3 = grid[iz + 1][ix]
			var d: Vector3 = grid[iz + 1][ix + 1]
			for t: Array in [[a, b, c], [b, d, c]]:
				for v: Vector3 in t:
					st.set_normal(_normal(v.x, v.z))
					st.set_uv(Vector2(v.x, v.z) * 0.1)
					st.add_vertex(v)
			faces.append_array(PackedVector3Array([grid_c[iz][ix], grid_c[iz][ix + 1], grid_c[iz + 1][ix], grid_c[iz][ix + 1], grid_c[iz + 1][ix + 1], grid_c[iz + 1][ix]]))
	# A skirt round the edge (no gap shows under it).
	for side in 4:
		var n := nx if side < 2 else nz
		for i in n:
			var p0: Vector3
			var p1: Vector3
			match side:
				0: p0 = grid[0][i]; p1 = grid[0][i + 1]
				1: p0 = grid[nz][i + 1]; p1 = grid[nz][i]
				2: p0 = grid[i + 1][0]; p1 = grid[i][0]
				_: p0 = grid[i][nx]; p1 = grid[i + 1][nx]
			var q0 := p0 + Vector3.DOWN * 0.5
			var q1 := p1 + Vector3.DOWN * 0.5
			var nrm := (p1 - p0).cross(Vector3.DOWN).normalized()
			for v: Vector3 in [p0, p1, q1, p0, q1, q0]:
				st.set_normal(nrm)
				st.set_uv(Vector2(v.x + v.z, v.y) * 0.1)
				st.add_vertex(v)
	return _mesh_body(nm, st.commit(), faces, mat, parent, surface)


func _mesh_body(nm: String, mesh: Mesh, faces: PackedVector3Array, mat: Material, parent: Node, surface: String) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = nm
	sb.set_meta("surface", surface)
	if not faces.is_empty():
		var cs := CollisionShape3D.new()
		var shape := ConcavePolygonShape3D.new()
		shape.backface_collision = true
		shape.set_faces(faces)
		cs.shape = shape
		sb.add_child(cs)
	sb.add_child(_mi("Mesh", mesh, mat))
	_own(sb, parent)
	return sb


## Catmull-Rom through 2D control points (x, z), a point every ~`step`.
func _spline(ctrl: Array, step := 2.0) -> Array:
	var out: Array = []
	var n := ctrl.size()
	for i in n - 1:
		var p0: Vector2 = ctrl[maxi(i - 1, 0)]
		var p1: Vector2 = ctrl[i]
		var p2: Vector2 = ctrl[i + 1]
		var p3: Vector2 = ctrl[mini(i + 2, n - 1)]
		var k := maxi(1, int(ceil(p1.distance_to(p2) / step)))
		for j in k:
			var t := float(j) / k
			var t2 := t * t
			var t3 := t2 * t
			out.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	out.append(ctrl[n - 1])
	return out


## A strip following the ground along a spline (a road, a path), solid.
## Returns the centre samples (Vector2) for kerbs and rails.
## `drop_side`: 0 or 2, a side that is an edge over a drop (the lake, its
## balustrade and the docks along it), its collision left at its looks;
## -1: none.
func _ribbon(nm: String, ctrl: Array, width: float, mat: Material, parent: Node, lift := 0.07, surface := "asphalt", step := 2.0, drop_side := -1) -> Array:
	var c := _spline(ctrl, step)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var rows: Array = []
	for i in c.size():
		var a: Vector2 = c[maxi(i - 1, 0)]
		var b: Vector2 = c[mini(i + 1, c.size() - 1)]
		var t := (b - a).normalized()
		var nrm := Vector2(-t.y, t.x)
		var p: Vector2 = c[i]
		var row: Array = []
		for k: float in [-0.5, 0.0, 0.5]:
			var q := p + nrm * width * k
			row.append(_on(q.x, q.y, lift if k == 0.0 else lift * 0.35))
		rows.append(row)
	# Its collision: flush with the ground along both sides and across both
	# ends (see FLUSH_EDGE), the middle at its looks' height.
	var rows_c: Array = []
	var last := rows.size() - 1
	for i in rows.size():
		var row_c: Array = []
		for k in 3:
			var v: Vector3 = rows[i][k]
			var nbs: Array = []
			if k == drop_side:
				row_c.append(v)
				continue
			if k != 1:
				for j: int in [i - 1, i + 1]:
					if j >= 0 and j <= last:
						nbs.append(rows[j][k])
			if i == 0 or i == last:
				for j: int in [k - 1, k + 1]:
					if j >= 0 and j <= 2:
						nbs.append(rows[i][j])
			row_c.append(Vector3(v.x, _seam_y(v, nbs), v.z) if not nbs.is_empty() else v)
		rows_c.append(row_c)
	for i in rows.size() - 1:
		for k in 2:
			var a: Vector3 = rows[i][k]
			var b: Vector3 = rows[i][k + 1]
			var cc: Vector3 = rows[i + 1][k]
			var d: Vector3 = rows[i + 1][k + 1]
			for tri: Array in [[a, cc, b], [b, cc, d]]:
				for v: Vector3 in tri:
					st.set_normal(_normal(v.x, v.z))
					st.set_uv(Vector2(v.x, v.z) * 0.1)
					st.add_vertex(v)
			faces.append_array(PackedVector3Array([rows_c[i][k], rows_c[i + 1][k], rows_c[i][k + 1], rows_c[i][k + 1], rows_c[i + 1][k], rows_c[i + 1][k + 1]]))
		for k: int in [0, 2]:
			var p0: Vector3 = rows[i][k]
			var p1: Vector3 = rows[i + 1][k]
			var q0 := p0 + Vector3.DOWN * 0.45
			var q1 := p1 + Vector3.DOWN * 0.45
			var sn := (p1 - p0).cross(Vector3.DOWN).normalized() * (1.0 if k == 2 else -1.0)
			for v: Vector3 in [p0, p1, q1, p0, q1, q0]:
				st.set_normal(sn)
				st.set_uv(Vector2(v.x + v.z, v.y) * 0.1)
				st.add_vertex(v)
	_mesh_body(nm, st.commit(), faces, mat, parent, surface)
	return c


## Points along a sampled centre line, offset `lat` to its left (+) or
## right (-), `up` above the ground.
func _offset_line(c: Array, lat: float, up: float, from := 0, to := -1) -> Array:
	var out: Array = []
	var last := c.size() - 1 if to < 0 else mini(to, c.size() - 1)
	for i in range(from, last + 1):
		var a: Vector2 = c[maxi(i - 1, 0)]
		var b: Vector2 = c[mini(i + 1, c.size() - 1)]
		var t := (b - a).normalized()
		var q: Vector2 = (c[i] as Vector2) + Vector2(-t.y, t.x) * lat
		out.append(_on(q.x, q.y, up))
	return out


## Red and white kerb blocks along an edge (looks only).
func _kerbs(pts: Array) -> void:
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var d := b - a
		if d.length() < 0.1:
			continue
		var bas := Basis.looking_at(d.normalized(), Vector3.UP)
		_put("KerbR" if i % 2 == 0 else "KerbW", _bxf((a + b) * 0.5 + Vector3.UP * 0.04, Vector3(0.9, 0.18, d.length() + 0.05), bas))


# ---------------------------------------------------------------- canvas
func _cv_tri(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	var n := (b - a).cross(c - a)
	if n.length() < 0.000001:
		return
	n = n.normalized()
	# Both sides, each with its own normal (lit right from either side;
	# Godot's front faces wind clockwise).
	for v: Vector3 in [a, c, b]:
		_cv_v.append(v)
		_cv_n.append(n)
		_cv_c.append(col)
	for v: Vector3 in [a, b, c]:
		_cv_v.append(v)
		_cv_n.append(-n)
		_cv_c.append(col)


func _cv_quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	_cv_tri(a, b, c, col)
	_cv_tri(a, c, d, col)


## Stripes across a quad: a, b along the bottom, d, c along the top;
## `n` stripes from a-d to b-c.
func _stripes(a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: int, ca: Color, cb: Color) -> void:
	for i in n:
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		_cv_quad(a.lerp(b, t0), a.lerp(b, t1), d.lerp(c, t1), d.lerp(c, t0), ca if i % 2 == 0 else cb)


## A striped cone or pyramid: triangles from the ring to the apex, each
## ring edge cut into `per` stripes.
func _fan(apex: Vector3, ring: Array, per: int, ca: Color, cb: Color) -> void:
	var k := 0
	for i in ring.size():
		var p0: Vector3 = ring[i]
		var p1: Vector3 = ring[(i + 1) % ring.size()]
		for j in per:
			_cv_tri(p0.lerp(p1, float(j) / per), p0.lerp(p1, float(j + 1) / per), apex, ca if k % 2 == 0 else cb)
			k += 1


## Scalloped valance (looks only) hanging under an edge a -> b.
func _valance(a: Vector3, b: Vector3, drop: float, ca: Color, cb: Color) -> void:
	var d := b - a
	var n := maxi(2, int(d.length() / 1.2))
	for i in n:
		var p0 := a.lerp(b, float(i) / n)
		var p1 := a.lerp(b, float(i + 1) / n)
		var m := (p0 + p1) * 0.5 + Vector3.DOWN * drop
		_cv_quad(p0, p1, p1 + Vector3.DOWN * drop * 0.6, p0 + Vector3.DOWN * drop * 0.6, ca if i % 2 == 0 else cb)
		_cv_tri(p0 + Vector3.DOWN * drop * 0.6, p1 + Vector3.DOWN * drop * 0.6, m, ca if i % 2 == 0 else cb)


## A strung line of pennants (bunting) from a to b, sagging (looks only).
func _bunting(a: Vector3, b: Vector3, sag: float, cols: Array) -> void:
	var d := b - a
	var n := maxi(2, int(d.length() / 1.3))
	var flat := Vector3(d.x, 0, d.z)
	if flat.length() < 0.01:
		return
	var bas := Basis.looking_at(flat.normalized(), Vector3.UP) * Basis(Vector3.UP, PI * 0.5)
	var prev := a
	for i in n + 1:
		var t := float(i) / n
		var p := a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
		if i > 0:
			_rod("String", prev, p, 0.03)
		if i < n:
			_put("Pennant", Transform3D(bas * Basis(Vector3.FORWARD, PI) * Basis.from_scale(Vector3(0.8, 1.0, 1.0)), p + Vector3.DOWN * 0.55), cols[i % cols.size()])
		prev = p


## A string of light bulbs a -> b, sagging (looks only).
func _bulbs(a: Vector3, b: Vector3, sag: float, coloured := true) -> void:
	var d := b - a
	var n := maxi(2, int(d.length() / 1.6))
	var prev := a
	var cols := [C_YEL, C_RED, C_SKY, C_MINT, C_PINK, C_WHT]
	for i in n + 1:
		var t := float(i) / n
		var p := a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
		if i > 0:
			_rod("String", prev, p, 0.025)
		if coloured:
			_put("BulbCol", _bxf(p + Vector3.DOWN * 0.18, Vector3.ONE * 0.2), cols[i % cols.size()])
		else:
			_put("Bulb", _bxf(p + Vector3.DOWN * 0.18, Vector3.ONE * 0.2))
		prev = p


# ---------------------------------------------------------------- props
func _tree(x: float, z: float, h: float, solid := true, pine := false) -> void:
	var p := _on(x, z, -0.2)
	if pine:
		_pine_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * h), p))
	else:
		_tree_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * h), p))
	if solid:
		var sb := StaticBody3D.new()
		sb.name = "Trunk"
		sb.position = p + Vector3(0, 2.5, 0)
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = 0.35 * h / 12.0 + 0.3
		sh.height = 5.0
		cs.shape = sh
		sb.add_child(cs)
		_own(sb, _trunks)


var _trunks: Node3D


## One giant daffodil (toy scale: about 3.5 m tall at s = 1).
func _daffodil(p: Vector3, s: float, white := false) -> void:
	var h := 3.0 * s
	var lean := Vector3(rng.randf_range(-0.12, 0.12), 1.0, rng.randf_range(-0.12, 0.12)).normalized()
	var top := p + lean * h
	_rod_fl("stem", p, top, 0.07 * s)
	for k in 2:
		var la := rng.randf() * TAU
		var lb := Basis(Vector3.UP, la) * Basis(Vector3.RIGHT, rng.randf_range(0.15, 0.4))
		(_fl["leaf"][0] as Array).append(Transform3D(lb * Basis.from_scale(Vector3(0.28 * s, 2.0 * s, 0.05 * s)), p + lb.y * 1.0 * s))
		(_fl["leaf"][1] as Array).append(Color.WHITE)
	var a := rng.randf() * TAU
	var tilt := rng.randf_range(0.55, 1.05)
	var d := Vector3(sin(a) * sin(tilt), cos(tilt), cos(a) * sin(tilt))
	var hb := Basis(Quaternion(Vector3.UP, d))
	var col := C_WHT if white else (C_YEL if rng.randf() < 0.75 else Color(1.0, 0.9, 0.35))
	(_fl["petal"][0] as Array).append(Transform3D(hb * Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(0.62 * s, 0.06 * s, 0.62 * s)), top + d * 0.04 * s))
	(_fl["petal"][1] as Array).append(col)
	(_fl["cup"][0] as Array).append(Transform3D(hb * Basis.from_scale(Vector3(0.26 * s, 0.42 * s, 0.26 * s)), top + d * 0.22 * s))
	(_fl["cup"][1] as Array).append(Color.WHITE)


func _rod_fl(part: String, a: Vector3, b: Vector3, r: float) -> void:
	var dd := b - a
	var q := Quaternion(Vector3.UP, dd.normalized())
	(_fl[part][0] as Array).append(Transform3D(Basis(q) * Basis.from_scale(Vector3(r, dd.length(), r)), (a + b) * 0.5))
	(_fl[part][1] as Array).append(Color.WHITE)


## A round fenced bed of daffodils on the hill (solid to the flower tops:
## a hedge of flowers), a timber edging round it.
func _bed(nm: String, x: float, z: float, r: float, parent: Node) -> void:
	var c := _on(x, z)
	var sb := StaticBody3D.new()
	sb.name = nm
	sb.position = c + Vector3.UP * 1.3
	sb.set_meta("surface", "grass")
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = r
	sh.height = 3.4
	cs.shape = sh
	sb.add_child(cs)
	_own(sb, parent)
	var n := int(TAU * r / 1.4)
	for i in n:
		var a0 := TAU * float(i) / n
		var a1 := TAU * float(i + 1) / n
		var p0 := Vector3(x + cos(a0) * r, 0, z + sin(a0) * r)
		var p1 := Vector3(x + cos(a1) * r, 0, z + sin(a1) * r)
		p0.y = _H(p0.x, p0.z)
		p1.y = _H(p1.x, p1.z)
		var dd := p1 - p0
		_put("Plank", _bxf((p0 + p1) * 0.5 + Vector3.UP * 0.35, Vector3(0.35, 0.8, dd.length() + 0.1), Basis.looking_at(dd.normalized(), Vector3.UP)))
	var count := int(r * r * 1.6)
	for i in count:
		var rr := sqrt(rng.randf()) * (r - 0.6)
		var aa := rng.randf() * TAU
		var q := _on(x + cos(aa) * rr, z + sin(aa) * rr, -0.1)
		_daffodil(q, rng.randf_range(0.75, 0.95), rng.randf() < 0.12)


## A split-rail fence along points on the ground (solid, knee-to-chest
## high), its top rail grindable. Returns the rail.
func _split_fence(nm: String, rail_id: String, pts2: Array, parent: Node, rail := true) -> void:
	var pts: Array = []
	for p: Vector2 in pts2:
		pts.append(_on(p.x, p.y))
	var top: Array = []
	for i in pts.size():
		top.append((pts[i] as Vector3) + Vector3.UP * 1.65)
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var d := b - a
		var bas := Basis.looking_at(d.normalized(), Vector3.UP)
		var sb := _solid_box(nm, Vector3(0.3, 1.7, d.length()), Transform3D(bas, (a + b) * 0.5 + Vector3.UP * 0.85), m_wood, parent, "wood")
		(sb.get_node("Mesh") as MeshInstance3D).visible = false
		for yy: float in [0.7, 1.45]:
			_rod("RodWood", a + Vector3.UP * yy, b + Vector3.UP * yy, 0.11)
	for p: Vector3 in pts:
		_put("Plank", _bxf(p + Vector3.UP * 0.85, Vector3(0.32, 1.9, 0.32)))
	if rail:
		_stunt_rail(nm + "Rail", rail_id, "FENCE RAIL", top, parent, INF, false, _mat(Color(0.56, 0.42, 0.28), 0.8), 0.1)


## Points every `step` m along a straight line on the ground (2D).
func _line2(a: Vector2, b: Vector2, step := 4.0) -> Array:
	var n := maxi(1, int(ceil(a.distance_to(b) / step)))
	var out: Array = []
	for i in n + 1:
		out.append(a.lerp(b, float(i) / n))
	return out


## A picnic table (toy scale) on the ground: benches either side, top at
## 2.3, solid as one block underneath (no slot to wedge in).
func _picnic(x: float, z: float, yaw: float, parent: Node) -> void:
	var b := _slope_basis(x, z, yaw)
	var c := _on(x, z)
	var sb := StaticBody3D.new()
	sb.name = "Picnic"
	sb.transform = Transform3D(b, c)
	sb.set_meta("surface", "wood")
	_own(sb, parent)
	for part: Array in [[Vector3(0, 2.15, 0), Vector3(7.0, 0.3, 2.6)], [Vector3(0, 1.1, 0), Vector3(6.4, 2.0, 1.2)],
			[Vector3(0, 1.15, 2.1), Vector3(7.0, 0.3, 1.0)], [Vector3(0, 1.15, -2.1), Vector3(7.0, 0.3, 1.0)],
			[Vector3(0, 0.55, 2.1), Vector3(6.0, 1.0, 0.6)], [Vector3(0, 0.55, -2.1), Vector3(6.0, 1.0, 0.6)]]:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = part[1]
		cs.shape = bs
		cs.position = part[0]
		sb.add_child(cs)
		cs.owner = _root
	_put("Plank", _bxf(c + b * Vector3(0, 2.15, 0), Vector3(7.0, 0.3, 2.6), b))
	for s: float in [-1.0, 1.0]:
		_put("Plank", _bxf(c + b * Vector3(0, 1.15, s * 2.1), Vector3(7.0, 0.3, 1.0), b))
		for e: float in [-2.6, 2.6]:
			_put("Plank", _bxf(c + b * Vector3(e, 1.0, s * 1.1), Vector3(0.35, 2.1, 0.35), b * Basis(Vector3.RIGHT, -s * 0.45)))
	_put("Dark", _bxf(c + b * Vector3(0, 1.0, 0), Vector3(6.2, 1.8, 1.0), b))


## A food or craft cart with a striped umbrella (solid body).
func _cart(nm: String, x: float, z: float, yaw: float, col: Color, label: String, parent: Node) -> void:
	var b := _slope_basis(x, z, yaw)
	var c := _on(x, z)
	_solid_box(nm, Vector3(4.6, 2.6, 2.6), Transform3D(b, c + b.y * 1.6), _mat(col, 0.5, 0.1), parent, "metal")
	for s: float in [-1.0, 1.0]:
		_put("Wheel", Transform3D(b * Basis(Vector3.FORWARD, PI * 0.5) * Basis.from_scale(Vector3(0.75, 0.3, 0.75)), c + b * Vector3(s * 1.6, 0.75, 1.35)))
	_put("Cream", _bxf(c + b * Vector3(0, 3.0, 0), Vector3(4.9, 0.25, 2.9), b))
	_rod("RodSteel", c + b * Vector3(0, 3.0, 0), c + b * Vector3(0, 5.6, 0), 0.08)
	var top := c + b * Vector3(0, 6.3, 0)
	var ring: Array = []
	for i in 8:
		var a := TAU * float(i) / 8.0
		ring.append(c + b * Vector3(cos(a) * 3.0, 5.4, sin(a) * 3.0))
	_fan(top, ring, 1, col.lightened(0.15), C_WHT)
	if label != "":
		_label(label, c + b * Vector3(0, 2.0, 1.35), b * Vector3(0, 0, 1), 60, Color(1, 0.97, 0.88), parent)


## A cluster of balloons tied at `p` (solid: you bump them).
func _balloons(p: Vector3, parent: Node, n := 7) -> void:
	var top := p + Vector3.UP * 5.5
	var sb := StaticBody3D.new()
	sb.name = "Balloons"
	sb.position = top + Vector3.UP * 0.8
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 1.7
	cs.shape = sh
	sb.add_child(cs)
	_own(sb, parent)
	var cols := [C_RED, C_YEL, C_SKY, C_PINK, C_MINT, C_ORG, C_LIL]
	for i in n:
		var o := Vector3(rng.randf_range(-1.1, 1.1), rng.randf_range(0.0, 1.8), rng.randf_range(-1.1, 1.1))
		_rod("String", p, top + o, 0.02)
		_put("Balloon", _bxf(top + o + Vector3.UP * 0.6, Vector3(0.62, 0.75, 0.62)), cols[i % cols.size()])


## A festival lamp post (solid pole, a glowing globe).
func _lamp(x: float, z: float, parent: Node, h := 7.0) -> void:
	_ocyl("LampPost", x, z, 0.2, h, m_iron, parent)
	var p := _on(x, z)
	_put("Iron", _bxf(p + Vector3(0, 0.3, 0), Vector3(0.7, 0.6, 0.7)))
	_put("Bulb", _bxf(p + Vector3(0, h + 0.45, 0), Vector3.ONE * 0.65))
	_put("Iron", _bxf(p + Vector3(0, h + 0.05, 0), Vector3(0.6, 0.15, 0.6)))
	_put("Iron", _bxf(p + Vector3(0, h + 0.95, 0), Vector3(0.5, 0.12, 0.5)))


## A park bench (giant): seat 1.6 up, you can roll under it.
func _bench(x: float, z: float, yaw: float, parent: Node, length := 6.0) -> void:
	var b := _slope_basis(x, z, yaw)
	var p := _on(x, z)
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


## A flat ring (r0 = 0: a disc) with its top at `y`, solid. `flush_y` (if
## not NAN): its collision meets the floor at that height flush instead
## (FLUSH_TOP above it inside, FLUSH_EDGE under it at its rims), its looks
## still at `y`.
func _disc(nm: String, c: Vector3, r0: float, r1: float, y: float, mat: Material, parent: Node, surface := "concrete", segs := 48, thick := 0.5, flush_y := NAN) -> StaticBody3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var flush := not is_nan(flush_y)
	var flush_faces := PackedVector3Array()
	for i in segs:
		var a0 := TAU * float(i) / segs
		var a1 := TAU * float(i + 1) / segs
		var o0 := Vector3(sin(a0) * r1, y, cos(a0) * r1)
		var o1 := Vector3(sin(a1) * r1, y, cos(a1) * r1)
		var i0 := Vector3(sin(a0) * r0, y, cos(a0) * r0)
		var i1 := Vector3(sin(a1) * r0, y, cos(a1) * r0)
		var tris: Array = [[i0, o1, o0], [i0, i1, o1]] if r0 > 0.01 else [[i0, o1, o0]]
		for t: Array in tris:
			for v: Vector3 in t:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(v.x, v.z))
				st.add_vertex(v)
			faces.append_array(PackedVector3Array(t))
		var d0 := o0 + Vector3.DOWN * thick
		var d1 := o1 + Vector3.DOWN * thick
		var nrm := Vector3(sin((a0 + a1) * 0.5), 0, cos((a0 + a1) * 0.5))
		for t: Array in [[o0, o1, d1], [o0, d1, d0]]:
			for v: Vector3 in t:
				st.set_normal(nrm)
				st.set_uv(Vector2(v.x + v.z, v.y))
				st.add_vertex(v)
			faces.append_array(PackedVector3Array(t))
		if r0 > 0.01:
			var e0 := i0 + Vector3.DOWN * thick
			var e1 := i1 + Vector3.DOWN * thick
			for t: Array in [[i0, e1, i1], [i0, e0, e1]]:
				for v: Vector3 in t:
					st.set_normal(-nrm)
					st.set_uv(Vector2(v.x + v.z, v.y))
					st.add_vertex(v)
				faces.append_array(PackedVector3Array(t))
		if flush:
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
				flush_faces.append_array(PackedVector3Array([p00, p11, p10]))
				if ra > 0.01:
					flush_faces.append_array(PackedVector3Array([p00, p01, p11]))
	var sb := _mesh_body(nm, st.commit(), flush_faces if flush else faces, mat, parent, surface)
	sb.position = c
	return sb


## A ring of sloped segments round a round platform (r0 at y1 down to r1 at
## y0): you drive up onto it from any side. Solid.
func _skirt(nm: String, c: Vector3, r0: float, r1: float, y0: float, y1: float, mat: Material, parent: Node, segs := 32) -> void:
	for i in segs:
		var a0 := TAU * float(i) / segs
		var a1 := TAU * float(i + 1) / segs
		var pts := PackedVector3Array()
		for a: float in [a0, a1]:
			var dd := Vector3(cos(a), 0, sin(a))
			pts.append(c + dd * r0 + Vector3(0, y1, 0))
			pts.append(c + dd * r1 + Vector3(0, y0, 0))
			pts.append(c + dd * r0 + Vector3(0, y0 - 0.5, 0))
			pts.append(c + dd * r1 + Vector3(0, y0 - 0.5, 0))
		_hull_body(nm, pts, Transform3D.IDENTITY, mat, parent, "wood")


## A grind ring (a closed round rail) of radius r at height y.
func _ring_pts(c: Vector3, r: float, y: float, n := 40) -> Array:
	var pts: Array = []
	for i in n + 1:
		var a := TAU * float(i) / n
		pts.append(Vector3(c.x + cos(a) * r, y, c.z + sin(a) * r))
	return pts


## A short lip (Y to hold it) with no vert launch (outward zero).
func _flat_lip(nm: String, lip_id: String, display: String, a: Vector3, b: Vector3, parent: Node) -> void:
	var path := Path3D.new()
	path.name = nm
	path.set_script(load("res://scripts/stunt/stunt_rail.gd"))
	var c := Curve3D.new()
	c.add_point(a)
	c.add_point(b)
	path.curve = c
	path.set("rail_id", lip_id)
	path.set("display", display)
	path.set("kind", "lip")
	_own(path, parent)


# ================================================================ ground
func _ground(g0: Node) -> void:
	var g := _group("Ground", g0)
	_trunks = _group("Trunks", g0)
	# The summit paving round Castle Craig.
	_flush_box(_floor("SummitPaving", Rect2(-50, -296, 100, 68), PLAT_Y + 0.04, m_flag, g, "concrete"), PLAT_Y)
	# The convergence plaza at the top of the midway.
	_drape("Plaza", -48.0, 48.0, -96.0, -64.0, m_pavers, g, 0.08, "concrete", 2.0)
	# The midway lane (downhill), its centre line and edge lines.
	_drape("MidwayLane", -12.0, 12.0, -64.0, 40.0, m_lane, g, 0.08, "asphalt", 2.0)
	var z := -62.0
	while z < 38.0:
		_oput("Line", 0.0, z, Vector3(0.35, 0.03, 3.0), 0.0, 0.08)
		z += 7.0
	z = -63.0
	while z < 39.5:
		for x: float in [-11.4, 11.4]:
			_oput("YellowLine", x, z, Vector3(0.3, 0.03, 2.05), 0.0, 0.08)
		z += 2.0
	# Gravel behind the trucks.
	_drape("BackLot", 22.0, BX, -64.0, 38.0, m_gravel, g, 0.06, "sand", 3.0)
	# The carnival's sawdust promenades.
	_ribbon("Promenade", [Vector2(0, 38), Vector2(-4, 62), Vector2(-8, 90), Vector2(-10, 116), Vector2(-14, 139)], 15.0, m_sawdust, g, 0.06, "sand")
	_ribbon("PromenadeEast", [Vector2(-4, 62), Vector2(20, 60), Vector2(34, 84), Vector2(44, 96), Vector2(48, 101)], 10.0, m_sawdust, g, 0.065, "sand")
	_ribbon("PromenadeWest", [Vector2(-8, 90), Vector2(-14, 96), Vector2(-18, 98)], 10.0, m_sawdust, g, 0.065, "sand")
	_ribbon("PromenadeBooths", [Vector2(-40, 128), Vector2(-14, 126), Vector2(10, 124), Vector2(36, 128)], 9.0, m_sawdust, g, 0.065, "sand")
	# The lower park's paths.
	_ribbon("LawnPath", [Vector2(-6, 196), Vector2(4, 196)], 8.0, m_pavers, g, 0.07, "concrete")
	_ribbon("StagePath", [Vector2(32, 194), Vector2(40, 199)], 9.0, m_pavers, g, 0.07, "concrete")
	_ribbon("BandPath", [Vector2(33, 188), Vector2(48, 187)], 7.0, m_pavers, g, 0.07, "concrete")
	_ribbon("ChuteFoot", [Vector2(70, 167.5), Vector2(66, 177)], 8.0, m_pavers, g, 0.07, "concrete")


# ================================================================ Castle Craig
func _castle(g0: Node) -> void:
	var g := _group("CastleCraig", g0)
	var t := TOWER
	# The tower: a stone drum 30 m tall, crenellated, with arched windows.
	var h := 30.0
	var sb := StaticBody3D.new()
	sb.name = "Tower"
	sb.position = t + Vector3(0, h * 0.5, 0)
	sb.set_meta("surface", "concrete")
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = TOWER_R + 0.2
	sh.height = h
	cs.shape = sh
	sb.add_child(cs)
	sb.add_child(_mi("Mesh", _cyl(TOWER_R, h, TOWER_R - 0.4, 40), m_castle))
	_own(sb, g)
	_own(_mi("Corbel", _cyl(TOWER_R + 1.0, 1.6, TOWER_R + 1.0, 40), m_castle, Transform3D(Basis.IDENTITY, t + Vector3(0, h - 0.6, 0))), g)
	for i in 20:
		var a := TAU * float(i) / 20.0
		var bas := Basis(Vector3.UP, -a + PI * 0.5)
		var p := t + Vector3(cos(a), 0, sin(a)) * (TOWER_R + 0.6)
		_put("Castle", _bxf(p + Vector3(0, h + 1.2, 0), Vector3(2.2, 2.0, 1.4), bas))
		_put("Castle", _bxf(t + Vector3(cos(a + PI / 20.0), 0, sin(a + PI / 20.0)) * (TOWER_R + 0.9) + Vector3(0, h - 1.9, 0), Vector3(0.8, 1.0, 0.8), Basis(Vector3.UP, -a - PI / 20.0 + PI * 0.5)))
	for row in 3:
		for i in 9:
			var a := TAU * (float(i) + 0.3 * row) / 9.0
			if absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.4:
				continue
			var bas := Basis(Vector3.UP, -a + PI * 0.5)
			var p := t + Vector3(cos(a), 0, sin(a)) * (TOWER_R - 0.05)
			var y := 12.0 + row * 6.5
			_put("Dark", _bxf(p + Vector3(0, y, 0), Vector3(1.6, 2.6, 0.3), bas))
			_put("Castle", _bxf(p + Vector3(0, y - 1.5, 0) + Vector3(cos(a), 0, sin(a)) * 0.2, Vector3(2.2, 0.35, 0.6), bas))
	# The doorway onto the deck (south), dark, with a stone arch.
	var dp := t + Vector3(0, 0, TOWER_R - 0.05)
	_put("Dark", _bxf(dp + Vector3(0, DECK_Y - PLAT_Y + 2.4, 0), Vector3(3.2, 4.8, 0.3)))
	_put("Castle", _bxf(dp + Vector3(0, DECK_Y - PLAT_Y + 5.2, 0.2), Vector3(4.4, 0.8, 0.6)))
	# Flagpole and pennant.
	_rod("RodSteel", t + Vector3(0, h, 0), t + Vector3(0, h + 12.0, 0), 0.22)
	var pen := PrismMesh.new()
	pen.size = Vector3(3.0, 7.0, 0.08)
	_own(_mi("Pennant", pen, _mat(Color(0.98, 0.8, 0.12), 0.8), Transform3D(Basis(Vector3.BACK, -PI * 0.5), t + Vector3(3.6, h + 10.6, 0))), g)
	_label("CASTLE CRAIG", t + Vector3(0, h - 4.5, TOWER_R + 0.5), Vector3(0, 0, 1), 260, Color(1, 0.96, 0.84), g)
	# The observation deck: a stone terrace round the tower base and out to
	# the crest (the start), 5.5 above the summit.
	_disc("DeckRing", Vector3(t.x, 0, t.z), TOWER_R - 0.5, DECK_R, DECK_Y, m_flag, g, "concrete", 56, DECK_Y - PLAT_Y + 0.6)
	_bx("DeckFront", -DECK_R, DECK_R, PLAT_Y - 0.6, DECK_Y, -252.0, -226.0, m_flag, g)
	# The deck's parapets: round the back (behind the tower), the sides
	# (gaps for the stairs) and the front either side of the launch.
	var arc: Array = []
	var n := 36
	for i in n + 1:
		var a := lerpf(deg_to_rad(150.0), deg_to_rad(390.0), float(i) / n)
		var p := t + Vector3(cos(a), 0, sin(a)) * (DECK_R - 0.5)
		arc.append(Vector3(p.x, DECK_Y, p.z))
	for i in arc.size() - 1:
		var a: Vector3 = arc[i]
		var b: Vector3 = arc[i + 1]
		var d := b - a
		_solid_box("Parapet", Vector3(0.9, 1.1, d.length() + 0.3), Transform3D(Basis.looking_at(d.normalized(), Vector3.UP), (a + b) * 0.5 + Vector3.UP * 0.55), m_castle, g)
	var arc_top: Array = []
	for p: Vector3 in arc:
		arc_top.append(p + Vector3.UP * 1.2)
	_stunt_rail("DeckParapetRail", "deck_parapet", "DECK PARAPET", arc_top, g, INF, false, m_castle, 0.12)
	for s: float in [-1.0, 1.0]:
		var x := s * (DECK_R - 0.45)
		_bx("ParapetSideN", x - 0.45, x + 0.45, DECK_Y, DECK_Y + 1.1, -252.0, -243.0, m_castle, g)
		_bx("ParapetSideS", x - 0.45, x + 0.45, DECK_Y, DECK_Y + 1.1, -233.0, -226.0, m_castle, g)
		var x0 := s * 7.0
		var x1 := s * DECK_R
		_bx("ParapetFront", minf(x0, x1), maxf(x0, x1), DECK_Y, DECK_Y + 1.1, -227.0, -226.0, m_castle, g)
		_stunt_rail("GuardRail%s" % ("E" if s > 0 else "W"), "guardrail_" + ("e" if s > 0 else "w"), "STONE GUARDRAIL",
			[Vector3(x0 + s * 0.4, DECK_Y + 1.2, -226.5), Vector3(x1 - s * 0.4, DECK_Y + 1.2, -226.5)], g, INF, false, m_castle, 0.12)
	# The launch off the front of the deck (the opening line).
	_ramp("DeckLaunch", Vector3(0, DECK_Y, -232.5), PI, 6.5, 13.0, DECK_Y + 1.4, m_granite, g, 0.0, "concrete", false)
	for k in 6:
		_vb("KerbR" if k % 2 == 0 else "KerbW", -6.5 + k * 2.1667, -6.5 + (k + 1) * 2.1667, DECK_Y + 1.4, DECK_Y + 1.5, -226.2, -226.0)
	# Flower barrels in the deck's front corners and lamps on the parapet.
	for s: float in [-1.0, 1.0]:
		for e: Vector2 in [Vector2(s * 20.5, -229.5), Vector2(s * 20.5, -248.5)]:
			_solid_cyl("Barrel", 1.6, 1.6, Vector3(e.x, DECK_Y + 0.8, e.y), m_wood, g)
			for k in 7:
				var a := TAU * float(k) / 7.0
				_daffodil(Vector3(e.x + cos(a) * 0.9, DECK_Y + 1.5, e.y + sin(a) * 0.9), rng.randf_range(0.45, 0.55))
			_put("Leaf", _bxf(Vector3(e.x, DECK_Y + 1.7, e.y), Vector3(1.5, 0.5, 1.5)))
		_solid_cyl("DeckLamp", 0.18, 5.5, Vector3(s * 23.6, DECK_Y + 2.75, -247.0), m_iron, g)
		_put("Bulb", _bxf(Vector3(s * 23.6, DECK_Y + 5.9, -247.0), Vector3.ONE * 0.7))
	_bunting(Vector3(-23.6, DECK_Y + 5.4, -247.0), Vector3(0, DECK_Y + 7.0, -252.5), 0.8, [C_YEL, C_WHT, C_MINT])
	_bunting(Vector3(23.6, DECK_Y + 5.4, -247.0), Vector3(0, DECK_Y + 7.0, -252.5), 0.8, [C_YEL, C_WHT, C_PINK])
	_label("CASTLE CRAIG OVERLOOK", Vector3(0, DECK_Y + 3.2, -226.4), Vector3(0, 0, -1), 110, Color(1, 0.95, 0.75), g)
	# The metal stair down the east side (its handrail a rail) and the stone
	# ramp down the west side.
	var stair := _ramp("EastStair", Vector3(46, PLAT_Y + 0.04, -238), PI * 0.5, 22.0, 9.0, DECK_Y, m_steel, g, 0.0, "metal", false, false)
	stair.name = "EastStair"
	for k in 22:
		var x := 46.0 - k * 1.0
		var y := PLAT_Y + (DECK_Y - PLAT_Y) * (46.0 - x) / 22.0
		_vb("Iron", x - 0.12, x + 0.12, y - 0.04, y + 0.05, -242.4, -233.6)
	_stunt_rail("StairRail", "stair_rail", "METAL STAIR RAIL", [Vector3(24.6, DECK_Y + 1.1, -233.0), Vector3(46.5, PLAT_Y + 1.1, -233.0)], g, PLAT_Y)
	_rod("RodSteel", Vector3(24.6, DECK_Y + 1.1, -243.0), Vector3(46.5, PLAT_Y + 1.1, -243.0), 0.08)
	_ramp("WestRamp", Vector3(-46, PLAT_Y + 0.04, -238), -PI * 0.5, 22.0, 9.0, DECK_Y, m_granite, g, 0.0, "concrete", false)
	# The crest walls either side of the deck, over the drop (rails on top).
	for s: float in [-1.0, 1.0]:
		var x0 := s * 24.0
		var x1 := s * 55.0
		_bx("CrestWall", minf(x0, x1), maxf(x0, x1), PLAT_Y - 1.0, PLAT_Y + 1.2, -227.0, -225.8, m_castle, g)
		_stunt_rail("CrestRail%s" % ("E" if s > 0 else "W"), "crest_" + ("e" if s > 0 else "w"), "CREST WALL",
			[Vector3(x0 + s * 0.6, PLAT_Y + 1.32, -226.4), Vector3(x1 - s * 0.6, PLAT_Y + 1.32, -226.4)], g, INF, false, m_castle, 0.1)
		# Coin telescopes and benches looking out.
		_solid_cyl("Telescope", 0.25, 2.6, Vector3(s * 32.0, PLAT_Y + 1.3, -229.0), m_chrome, g)
		_put("Chrome", _bxf(Vector3(s * 32.0, PLAT_Y + 2.8, -229.0), Vector3(0.6, 0.6, 1.5)))
		_bench(s * 42.0, -230.5, 0.0, g)
	# Pines and rocks round the summit (outside the drivable middle).
	for i in 34:
		var x := rng.randf_range(-84.0, 84.0)
		var z := rng.randf_range(-296.0, -232.0)
		if absf(x) < 58.0 and z > -294.0:
			continue
		if absf(x) > 50.0 and absf(x) < 74.0 and z > -244.0:
			continue
		_tree(x, z, rng.randf_range(11.0, 17.0), true, true)
	for p: Vector2 in [Vector2(-70, -282), Vector2(64, -288), Vector2(-56, -294), Vector2(76, -262)]:
		_put("Rock", _bxf(_on(p.x, p.y, 0.4), Vector3(2.6, 1.6, 2.2)))
	_recovery("RecoverOverlook", Vector3(-36, PLAT_Y + 0.04, -252), PI, g)
	# The north wall behind it all.
	_bx("NorthWall", -BX - 1.0, BX + 1.0, PLAT_Y - 2.0, PLAT_Y + 3.4, NZ - 1.0, NZ, m_castle, _terrain_group(g0))


var _tg: Node3D
func _terrain_group(g0: Node) -> Node3D:
	if _tg == null:
		_tg = _group("Terrain", g0)
	return _tg


# ================================================================ the road
func _road(g0: Node) -> void:
	var g := _group("Road", g0)
	var ctrl := [Vector2(-62, -238), Vector2(-61, -212), Vector2(-68, -186), Vector2(-60, -158), Vector2(-67, -130), Vector2(-58, -110), Vector2(-48, -99), Vector2(-40, -94)]
	var c := _ribbon("CastleRoad", ctrl, 13.0, m_asphalt, g, 0.07, "asphalt")
	# Centre dashes, kerbs.
	for i in c.size() - 1:
		if i % 3 == 0:
			var a: Vector3 = _on((c[i] as Vector2).x, (c[i] as Vector2).y, 0.1)
			var b: Vector3 = _on((c[i + 1] as Vector2).x, (c[i + 1] as Vector2).y, 0.1)
			_put("Line", _bxf((a + b) * 0.5, Vector3(0.3, 0.03, a.distance_to(b)), Basis.looking_at((b - a).normalized(), Vector3.UP)))
	_kerbs(_offset_line(c, 6.7, 0.07))
	_kerbs(_offset_line(c, -6.7, 0.07))
	# The guardrail along the outside (west) edge: solid, its top a rail.
	var gr := _offset_line(c, 7.6, 0.0, 2, c.size() - 6)
	for i in gr.size() - 1:
		var a: Vector3 = gr[i]
		var b: Vector3 = gr[i + 1]
		var d := b - a
		_solid_box("Guardrail", Vector3(0.3, 1.0, d.length() + 0.05), Transform3D(Basis.looking_at(d.normalized(), Vector3.UP), (a + b) * 0.5 + Vector3.UP * 0.5), m_steel, g, "metal")
		if i % 2 == 0:
			_put("Iron", _bxf(a + Vector3.UP * 0.5, Vector3(0.25, 1.1, 0.25)))
	var top: Array = []
	for p: Vector3 in gr:
		top.append(p + Vector3.UP * 1.05)
	_stunt_rail("RoadGuardrail", "road_guardrail", "ROAD GUARDRAIL", top, g, INF, false, m_steel, 0.13)
	# Signs and lamps on the inside edge.
	var inner := _offset_line(c, -8.5, 0.0)
	for i in range(4, inner.size() - 4, 14):
		var p: Vector3 = inner[i]
		_lamp(p.x, p.z, g, 7.5)
	var s0: Vector3 = inner[3]
	_ocyl("SignPost", s0.x, s0.z, 0.15, 4.5, m_steel, g)
	_put("Col", _bxf(s0 + Vector3(0, 4.0, 0), Vector3(0.2, 1.6, 4.0)), Color(0.15, 0.4, 0.25))
	_label("FESTIVAL", s0 + Vector3(-0.15, 4.2, 0), Vector3(-1, 0, 0), 70, Color(1, 1, 1), g)
	_label("PARKING", s0 + Vector3(-0.15, 3.6, 0), Vector3(-1, 0, 0), 60, Color(1, 0.95, 0.6), g)
	# Woods beyond the guardrail and between the road and the hill.
	for i in 40:
		var z := rng.randf_range(-224.0, -100.0)
		var x := rng.randf_range(-84.0, -77.0)
		_tree(x, z, rng.randf_range(10.0, 16.0), true, rng.randf() < 0.5)
	var zt := -218.0
	while zt < -98.0:
		if zt < -170.0 or zt > -156.0:
			_tree(-45.0 + rng.randf_range(-1.5, 1.5), zt, rng.randf_range(10.0, 15.0), true, rng.randf() < 0.3)
		zt += rng.randf_range(10.0, 14.0)
	_recovery("RecoverRoad", _on(-64, -170, 0.09), PI, g)


# ================================================================ Daffodil Hill
func _hill(g0: Node) -> void:
	var g := _group("DaffodilHill", g0)
	# Packed paths down the slope (faster than the grass).
	_ribbon("HillPath", [Vector2(0, -225), Vector2(5, -200), Vector2(-3, -172), Vector2(4, -146), Vector2(-2, -118), Vector2(3, -100), Vector2(0, -95)], 11.0, m_path, g, 0.07, "sand")
	_ribbon("PyramidPath", [Vector2(-3, -176), Vector2(-12, -162), Vector2(-18, -148)], 7.0, m_path, g, 0.075, "sand")
	# The hay kicker on the path after the first rolling jump.
	_ramp("HayKicker", _on(-2.5, -177.5), PI, 7.0, 8.0, _H(-2.5, -170.5) + 2.3, m_hay, g, 1.5, "sand")
	# Flower planters: wooden boxes with sloped fronts (small takeoffs).
	for e: Array in [[20.0, -176.0], [11.0, -126.0]]:
		var fx: float = e[0]
		var fz: float = e[1]
		var lipz := fz + 6.0
		var top := _H(fx, lipz) + 1.8
		_ramp("Planter", _on(fx, fz), PI, 6.0, 6.0, top, m_wood, g, 2.5, "wood")
		# Flower troughs along both sides (solid to the flower tops).
		for s: float in [-1.0, 1.0]:
			var tx := fx + s * 3.6
			var ty := _H(tx, fz + 4.25)
			_bx("Trough", tx - 0.6, tx + 0.6, ty - 0.4, top + 0.4, fz, fz + 8.5, m_wood, g, "wood")
			var sb := _bx("TroughFlowers", tx - 0.6, tx + 0.6, top + 0.4, top + 1.6, fz, fz + 8.5, m_wood, g, "grass")
			(sb.get_node("Mesh") as MeshInstance3D).visible = false
			for k in 8:
				_daffodil(Vector3(tx + rng.randf_range(-0.3, 0.3), top + 0.35, fz + 0.5 + k * 1.05), rng.randf_range(0.36, 0.42))
	# The hay bale pyramid (K on top), its hay ramp up from the path.
	var pt: Array = _terr[0]
	var py: float = pt[4]
	var pc := Vector3(-18, py, -126)
	for tier: Array in [[16.0, 0.0], [11.0, 1.6], [6.0, 3.2]]:
		var w: float = tier[0]
		var y0: float = tier[1]
		_bx("HayTier", pc.x - w * 0.5, pc.x + w * 0.5, py + y0 - 0.4, py + y0 + 1.6, pc.z - w * 0.5, pc.z + w * 0.5, m_hay, g, "sand")
		# (North edges only: the south side is the drop to the fence rail.)
		_edge(Vector3(pc.x - w * 0.5, py + y0 + 1.6, pc.z - w * 0.5), Vector3(pc.x + w * 0.5, py + y0 + 1.6, pc.z - w * 0.5), Transform3D.IDENTITY, "HAY EDGE", g)
	_ramp("PyramidRamp", _on(-18, -141.0), PI, 12.0, 6.0, py + 4.8, m_hay, g, 0.0, "sand", true, false)
	# Twine bands round the bales.
	for tier: Array in [[16.0, 0.0], [11.0, 1.6], [6.0, 3.2]]:
		var w: float = tier[0]
		var y0: float = tier[1]
		var x := pc.x - w * 0.5 + 1.3
		while x < pc.x + w * 0.5:
			_put("Dark", _bxf(Vector3(x, py + y0 + 0.62, pc.z), Vector3(0.08, 2.0, w + 0.04)))
			x += 2.6
	# The split-rail fences: the long ones down the sides of the hill (gaps
	# at z -168..-160 to cross to the road and the trail), the one running
	# down from the pyramid, and one between the rolling jumps.
	for s: float in [-1.0, 1.0]:
		var x := s * 38.0
		var tag := "E" if s > 0 else "W"
		_split_fence("SideFence%sN" % tag, "side_fence_%sn" % tag.to_lower(), _line2(Vector2(x, -222), Vector2(x, -168), 4.5), g)
		_split_fence("SideFence%sS" % tag, "side_fence_%ss" % tag.to_lower(), _line2(Vector2(x, -160), Vector2(x, -96), 4.5), g)
	_split_fence("PyramidFence", "pyramid_fence", _line2(Vector2(-18, -114.0), Vector2(-18, -92), 3.5), g)
	_split_fence("MeadowFence", "meadow_fence", _line2(Vector2(16, -150), Vector2(16, -131), 3.5), g)
	# Fenced daffodil beds (flowers kept off the paths and landing zones).
	var beds := [[24.0, -207.0, 6.0], [-24.0, -170.0, 5.5], [25.0, -116.0, 6.0], [-29.0, -100.0, 4.5], [28.0, -98.0, 4.5], [-30.0, -146.0, 4.0], [-30.0, -220.0, 4.0], [29.0, -160.0, 4.5]]
	for b: Array in beds:
		_bed("FlowerBed", b[0], b[1], b[2], g)
	# Recovery shelves on the hill.
	_recovery("RecoverShelfW", _on(-28, -205), PI, g)
	_recovery("RecoverShelfE", _on(28, -138), PI, g)
	# Picnic blankets and baskets on the grass (looks only).
	for e: Array in [[10.0, -192.0, 0.3, C_RED], [-12.0, -108.0, -0.4, C_SKY], [18.0, -103.0, 0.8, C_YEL]]:
		var bx: float = e[0]
		var bz: float = e[1]
		var bb := _slope_basis(bx, bz, e[2])
		var col: Color = e[3]
		for k in 4:
			for j in 4:
				var cc := col if (k + j) % 2 == 0 else C_WHT
				_put("Col", _bxf(_on(bx, bz) + bb * Vector3(-2.25 + k * 1.5, 0.06, -2.25 + j * 1.5), Vector3(1.5, 0.04, 1.5), bb), cc)
		_put("Plank", _bxf(_on(bx, bz) + bb * Vector3(1.0, 0.5, 0.6), Vector3(1.4, 1.0, 1.0), bb))
	# Scattered daffodils along the outer strips of the hill.
	for i in 900:
		var x := rng.randf_range(-36.0, 36.0)
		var z := rng.randf_range(-222.0, -96.0)
		if absf(x) < 20.0:
			continue
		if Vector2(x, z).distance_to(Vector2(-18, -126)) < 21.0 or Vector2(x, z).distance_to(Vector2(-28, -205)) < 7.0 or Vector2(x, z).distance_to(Vector2(28, -138)) < 7.0:
			continue
		if absf(x - 16.0) < 1.5 and z > -152.0 and z < -129.0:
			continue
		if absf(x + 18.0) < 1.5 and z > -118.0:
			continue
		if absf(absf(x) - 38.0) < 1.2:
			continue
		var near_bed := false
		for b: Array in beds:
			if Vector2(x, z).distance_to(Vector2(b[0], b[1])) < float(b[2]) + 1.5:
				near_bed = true
		if near_bed or absf(x - 20.0) < 4.0 and z > -178.0 and z < -165.0:
			continue
		# (These are small: knee-high to the car's antenna, you drive over
		# them like long grass.)
		_daffodil(_on(x, z, -0.05), rng.randf_range(0.18, 0.26), rng.randf() < 0.1)


# ================================================================ the trail
func _trail(g0: Node) -> void:
	var g := _group("Trail", g0)
	var ctrl := [Vector2(62, -238), Vector2(66, -212), Vector2(56, -190), Vector2(68, -166), Vector2(57, -140), Vector2(68, -116), Vector2(58, -102), Vector2(46, -95)]
	var c := _ribbon("DirtTrail", ctrl, 10.0, m_dirt, g, 0.07, "sand")
	# A log kicker, a rock kicker, the fallen log along the trail.
	var i0 := int(c.size() * 0.3)
	var p0: Vector2 = c[i0]
	var p1: Vector2 = c[i0 + 3]
	var f := Vector3(p1.x - p0.x, 0, p1.y - p0.y).normalized()
	_ramp("LogKicker", _on(p0.x, p0.y), _yaw_of(f), 6.0, 7.0, _H(p0.x + f.x * 6.0, p0.y + f.z * 6.0) + 1.9, m_wood, g, 0.0, "wood")
	var b := Basis(Vector3.UP, _yaw_of(f))
	for k in 4:
		var lp := _on(p0.x, p0.y) + f * (1.5 + k * 1.4)
		lp.y = lerpf(_H(lp.x, lp.z), _H(p0.x + f.x * 6.0, p0.y + f.z * 6.0) + 1.9, (1.5 + k * 1.4) / 6.0) - 0.35
		_put("RodBark", Transform3D(b * Basis(Vector3.FORWARD, PI * 0.5) * Basis.from_scale(Vector3(0.45, 7.2, 0.45)), lp))
	var i1 := int(c.size() * 0.72)
	var q0: Vector2 = c[i1]
	var q1: Vector2 = c[i1 + 3]
	var f2 := Vector3(q1.x - q0.x, 0, q1.y - q0.y).normalized()
	_ramp("RockKicker", _on(q0.x, q0.y), _yaw_of(f2), 7.0, 8.0, _H(q0.x + f2.x * 7.0, q0.y + f2.z * 7.0) + 2.2, m_granite, g, 2.0, "concrete")
	var lg := _offset_line(c, -6.0, 0.0, int(c.size() * 0.5), int(c.size() * 0.5) + 7)
	var lg_top: Array = []
	for i in lg.size() - 1:
		var a: Vector3 = lg[i]
		var bb: Vector3 = lg[i + 1]
		var d := bb - a
		_solid_box("FallenLog", Vector3(1.0, 1.0, d.length() + 0.4), Transform3D(Basis.looking_at(d.normalized(), Vector3.UP), (a + bb) * 0.5 + Vector3.UP * 0.45), m_bark, g, "wood")
	for p: Vector3 in lg:
		lg_top.append(p + Vector3.UP * 1.05)
	_stunt_rail("FallenLogRail", "fallen_log", "FALLEN LOG", lg_top, g, INF, false, m_bark, 0.5)
	# Woods both sides, rocks.
	for i in 44:
		var z := rng.randf_range(-224.0, -102.0)
		_tree(rng.randf_range(77.0, 84.0), z, rng.randf_range(10.0, 17.0), true, rng.randf() < 0.6)
	var zt := -214.0
	while zt < -100.0:
		if zt < -170.0 or zt > -156.0:
			_tree(45.0 + rng.randf_range(-1.5, 1.5), zt, rng.randf_range(9.0, 14.0), true, rng.randf() < 0.5)
		zt += rng.randf_range(10.0, 14.0)
	for i in 10:
		var k := rng.randi_range(2, c.size() - 3)
		var side := 1.0 if rng.randf() < 0.5 else -1.0
		var rp: Array = _offset_line(c, side * rng.randf_range(6.5, 8.0), 0.0, k, k)
		var rpp: Vector3 = rp[0]
		var r := rng.randf_range(0.8, 1.6)
		_solid_cyl("Rock", r, r * 1.2, rpp + Vector3.UP * r * 0.4, m_granite, g)
		_put("Rock", _bxf(rpp + Vector3.UP * r * 0.5, Vector3(r * 1.2, r * 0.9, r * 1.1)))
	_recovery("RecoverTrail", _on(63.5, -150, 0.09), PI, g)


# ================================================================ the plaza
## Where the three descents meet, at the top of the midway: the festival
## arch over the hill path, flags, the info board, the two ramps up to the
## awnings and the first truck's roof.
func _plaza(g0: Node) -> void:
	var g := _group("Plaza", g0)
	# The festival arch over the foot of the hill path.
	for s: float in [-1.0, 1.0]:
		_ocyl("ArchPost", s * 10.0, -92.0, 0.6, 11.0, m_white_wood, g)
		_balloons(_on(s * 10.0, -92.0, 1.0) + Vector3(s * 0.8, 0, 0), g, 5)
	var ay := _H(0, -92) + 10.5
	_bx("ArchBeam", -10.6, 10.6, ay, ay + 2.0, -92.6, -91.4, m_white_wood, g, "wood")
	_vb("Yellow", -10.6, 10.6, ay + 0.3, ay + 1.7, -92.75, -92.6)
	_vb("Yellow", -10.6, 10.6, ay + 0.3, ay + 1.7, -91.4, -91.25)
	_label("DAFFODIL FESTIVAL", Vector3(0, ay + 1.0, -92.8), Vector3(0, 0, -1), 150, Color(0.3, 0.45, 0.12), g)
	_label("DAFFODIL FESTIVAL", Vector3(0, ay + 1.0, -91.2), Vector3(0, 0, 1), 150, Color(0.3, 0.45, 0.12), g)
	# The hay ramp up onto the first food truck's roof (the midway line).
	var roof := _truck_roof_y(0)
	_ramp("TruckHayRamp", _on(TRUCK_X, -86.0), PI, 18.0, 6.5, roof + 0.45, m_hay, g, 2.6, "sand", true, false)
	# The signature start: a hay table in line with the awning rail's top end
	# (drive down it, Y by the gold post).
	var ry := _H(RAIL_X, SIG_Z0) + AWN_H
	_ramp("SignatureStart", _on(9.3, -86.0), PI, 15.0, 7.4, ry - 0.55, m_hay, g, 6.6, "sand", true, false)
	for k in 6:
		var zz := -84.0 + k * 3.0
		_oput("YellowLine", 4.9, zz, Vector3(0.3, 0.03, 2.0), 0.0, 0.09)
	_ocyl("SigPost", 4.6, -66.0, 0.2, 7.5, m_yellow, g)
	_label("SIGNATURE RAIL", Vector3(9.3, ry + 1.8, -66.0), Vector3(0, 0, -1), 80, Color(1.0, 0.82, 0.25), g)
	# Flags with bunting, the info board, benches, lamps.
	for x: float in [-44.0, -28.0, 28.0, 44.0]:
		_ocyl("FlagPole", x, -70.0, 0.18, 12.0, m_white_wood, g)
		var fp := _on(x, -70.0, 10.5)
		_put("Col", _bxf(fp + Vector3(1.5, 0, 0), Vector3(3.0, 1.8, 0.06)), C_YEL if x < 0.0 else C_MINT)
	_bunting(_on(-44, -70, 11.5), _on(-28, -70, 11.5), 0.8, [C_YEL, C_WHT, C_MINT])
	_bunting(_on(28, -70, 11.5), _on(44, -70, 11.5), 0.8, [C_YEL, C_WHT, C_PINK])
	_obox("InfoBoard", -30.0, -84.0, Vector3(6.0, 4.2, 0.5), 0.0, m_wood, g, "wood")
	_oput("Col", -30.0, -83.7, Vector3(5.2, 3.0, 0.1), 0.0, 0.8, Color(0.98, 0.92, 0.6))
	_label("FESTIVAL MAP", _on(-30, -83.6, 3.6), Vector3(0, 0, 1), 70, Color(0.3, 0.42, 0.1), g)
	for x: float in [-38.0, 36.0]:
		_bench(x, -78.0, 0.0, g)
	for x: float in [-22.0, 22.0]:
		_lamp(x, -88.0, g)
	_recovery("RecoverConvergence", _on(-20, -82, 0.1), PI, g)


# ================================================================ the midway
## A food truck's roof height at its north (uphill) end.
func _truck_roof_y(i: int) -> float:
	var z: float = TRUCK_Z[i] - 7.5
	return _H(TRUCK_X, z) + 7.0


func _midway(g0: Node) -> void:
	var g := _group("Midway", g0)
	var cols := [C_MINT, C_PINK, C_SKY, Color(1.0, 0.92, 0.7), C_ORG]
	var menus := ["TACOS", "FRIED DOUGH", "LEMONADE", "ICE CREAM", "KETTLE CORN"]
	for i in TRUCK_Z.size():
		_truck(i, cols[i], menus[i], g)
	_awnings(g)
	# String lights across the lane on tall poles.
	var z := -58.0
	var k := 0
	while z < 36.0:
		_ocyl("LightPole", -13.2, z, 0.2, 12.0, m_white_wood, g)
		_ocyl("LightPole", 12.6, z + 6.0, 0.2, 12.0, m_white_wood, g)
		_bulbs(_on(-13.2, z, 11.6), _on(12.6, z + 6.0, 11.6), 1.2)
		if k > 0:
			_bulbs(_on(12.6, z - 14.0, 11.6), _on(-13.2, z, 11.6), 1.2)
		z += 20.0
		k += 1
	_west_side(g)


## One food truck (toy scale: 15 long, 7 tall, 6.5 wide), parked down the
## east side of the lane, its serving hatch facing the lane, pitched with the
## slope. Its roof edges grind; a roof rack rail on some.
func _truck(i: int, col: Color, menu: String, g: Node) -> void:
	var z: float = TRUCK_Z[i]
	var b := _slope_basis(TRUCK_X, z, 0.0)
	var c := _on(TRUCK_X, z, -0.1)
	var xf := Transform3D(b, c)
	var w := 6.5
	var body := _mat(col, 0.45, 0.15)
	_solid_box("Truck%d" % i, Vector3(w, 7.0, 11.0), Transform3D(b, c + b * Vector3(0, 3.5, -2.0)), body, g, "metal")
	_solid_box("Truck%dCab" % i, Vector3(w - 0.3, 4.8, 4.0), Transform3D(b, c + b * Vector3(0, 2.4, 5.5)), body, g, "metal")
	# Stripes, chrome trim, the windscreen and side windows of the cab.
	_put("White", _bxf(c + b * Vector3(0, 1.2, -2.0), Vector3(w + 0.06, 0.6, 11.02), b))
	_put("Chrome", _bxf(c + b * Vector3(0, 0.45, 7.55), Vector3(w - 0.2, 0.7, 0.2), b))
	_put("Glass", _bxf(c + b * Vector3(0, 3.6, 7.52), Vector3(w - 1.0, 1.8, 0.05), b))
	for s: float in [-1.0, 1.0]:
		_put("Glass", _bxf(c + b * Vector3(s * (w * 0.5 - 0.13), 3.6, 5.8), Vector3(0.05, 1.6, 2.2), b))
		_put("Lamp", _bxf(c + b * Vector3(s * 2.3, 1.4, 7.53), Vector3(0.9, 0.5, 0.05), b))
		for zz: float in [-5.5, -1.5, 5.6]:
			_put("Wheel", Transform3D(b * Basis(Vector3.FORWARD, PI * 0.5) * Basis.from_scale(Vector3(1.05, 0.7, 1.05)), c + b * Vector3(s * (w * 0.5 - 0.2), 1.05, zz)))
	# The serving hatch (lit), its counter and the menu board.
	_put("WinLit", _bxf(c + b * Vector3(-w * 0.5 - 0.02, 3.9, -2.6), Vector3(0.05, 2.0, 6.2), b))
	_put("Cream", _bxf(c + b * Vector3(-w * 0.5 - 0.4, 2.85, -2.6), Vector3(0.8, 0.18, 6.4), b))
	_put("Dark", _bxf(c + b * Vector3(-w * 0.5 - 0.03, 6.1, -2.4), Vector3(0.05, 1.3, 7.6), b))
	_label(menu, c + b * Vector3(-w * 0.5 - 0.1, 6.1, -2.4), b * Vector3(-1, 0, 0), 120, Color(1.0, 0.95, 0.6), g)
	_label(menu, c + b * Vector3(w * 0.5 + 0.06, 4.4, -2.0), b * Vector3(1, 0, 0), 150, col.darkened(0.55), g)
	# The roof: grindable edges, a vent, a rack rail on some.
	var top := 7.0
	# (The back edge only: on the serving side the awning rail is the line.)
	_edge(Vector3(w * 0.5, top, -7.4), Vector3(w * 0.5, top, 3.4), xf, "TRUCK ROOF", g)
	_edge(Vector3(-w * 0.5, top, -7.5), Vector3(w * 0.5, top, -7.5), xf, "TRUCK ROOF", g)
	_put("Steel", _bxf(c + b * Vector3(1.6, top + 0.5, 1.0), Vector3(2.0, 1.0, 2.2), b))
	if i in [0, 1, 4]:
		var a := xf * Vector3(0, top + 0.75, -6.8)
		var e := xf * Vector3(0, top + 0.75, 2.6)
		_stunt_rail("TruckRack%d" % i, "truck_rack_%d" % i, "TRUCK ROOF RAIL", [a, e], g, INF, false, m_chrome, 0.11)
		for t: float in [0.1, 0.5, 0.9]:
			var p := a.lerp(e, t)
			_rod("RodSteel", p, p - b.y * 0.75, 0.07)
	if i == 3:
		# The giant ice-cream cone on the ice-cream truck (solid).
		var cp := xf * Vector3(-0.8, top, -2.6)
		_solid_cyl("ConeStand", 0.5, 1.6, cp + Vector3.UP * 0.8, m_chrome, g)
		_solid_cyl("Cone", 2.4, 8.0, cp + Vector3.UP * 5.6, _mat(Color(0.86, 0.62, 0.32), 0.7), g)
		var cone := (g.get_node("Cone") as Node3D)
		(cone.get_node("Mesh") as MeshInstance3D).visible = false
		_own(_mi("Waffle", _cyl(2.3, 6.0, 0.35, 16), _blocks(Color(0.88, 0.64, 0.34), Color(0.8, 0.56, 0.28), Color(0.62, 0.4, 0.18), Vector2(0.9, 0.9), 0.12), Transform3D(Basis(Vector3.RIGHT, PI), cp + Vector3.UP * 4.6)), g)
		_put("Ball", _bxf(cp + Vector3.UP * 8.0, Vector3(2.6, 2.3, 2.6)), Color(0.98, 0.7, 0.78))
		_put("Ball", _bxf(cp + Vector3.UP * 9.8, Vector3(2.1, 1.9, 2.1)), Color(0.98, 0.95, 0.86))
		_put("Ball", _bxf(cp + Vector3.UP * 11.2, Vector3(0.6, 0.6, 0.6)), Color(0.85, 0.1, 0.15))
	_bunting(xf * Vector3(-w * 0.5, top + 0.1, -7.4), xf * Vector3(-w * 0.5, top + 0.1, 7.4), 0.4, [C_YEL, C_WHT, col])


## The connected striped awnings down the trucks' serving sides: one long
## canopy on reinforced frames, its gold front edge the signature rail.
func _awnings(g: Node) -> void:
	var step := 3.0
	var z := SIG_Z0
	var rail: Array = []
	var k := 0
	while z < SIG_Z1 + 0.01:
		var z1 := minf(z + step, SIG_Z1)
		var f0 := _on(RAIL_X, z, AWN_H - 0.14)
		var f1 := _on(RAIL_X, z1, AWN_H - 0.14)
		var b0 := _on(13.1, z, AWN_H + 0.26)
		var b1 := _on(13.1, z1, AWN_H + 0.26)
		_stripes(f0, f1, b1, b0, 3, C_YEL if k % 2 == 0 else C_WHT, C_WHT if k % 2 == 0 else C_YEL)
		var mid := (f0 + f1 + b0 + b1) * 0.25
		var d := f1 - f0
		var bas := Basis.looking_at(d.normalized(), Vector3.UP) * Basis(Vector3.FORWARD, atan2(0.4, 2.5))
		if z1 - z > 0.2:
			_solid_box("Awning", Vector3(2.55, 0.12, z1 - z + 0.02), Transform3D(bas, mid + Vector3.DOWN * 0.08), m_canvas, g, "metal")
			(g.get_child(g.get_child_count() - 1).get_node("Mesh") as MeshInstance3D).visible = false
			_valance(f0 + Vector3.DOWN * 0.05, f1 + Vector3.DOWN * 0.05, 0.9, C_YEL, C_WHT)
		rail.append(Vector3(RAIL_X, f0.y + 0.14, z))
		z += step
		k += 1
	if (rail[rail.size() - 1] as Vector3).z < SIG_Z1 - 0.01:
		rail.append(_on(RAIL_X, SIG_Z1, AWN_H))
	_stunt_rail("AwningRail", "awning_rail", "CONNECTED AWNINGS", rail, g, INF, true, null, 0.15)
	# The reinforced frame: posts down to the lane every ~9.5 m.
	var pz := SIG_Z0 + 0.5
	while pz < SIG_Z1:
		_ocyl("AwningPost", RAIL_X, pz, 0.17, AWN_H - 0.15, m_chrome, g, 0.0)
		_rod("RodSteel", _on(RAIL_X, pz, AWN_H - 0.2), _on(13.1, pz, AWN_H + 0.2), 0.08)
		pz += 9.45


## West of the lane: the hay maze, the ramp tent, the lost-and-found tent,
## the bunting line between them, craft stalls, picnic tables, carts.
func _west_side(g0: Node) -> void:
	var g := _group("WestSide", g0)
	# The hay maze: bale walls across the slope (level) with alternating
	# gaps, a serpentine with no dead ends, the east wall down the slope.
	var walls := [[-62.0, "e"], [-50.0, "w"], [-38.0, "e"], [-26.0, "w"], [-14.0, "e"]]
	for wl: Array in walls:
		var wz: float = wl[0]
		var gap: String = wl[1]
		var x0 := -86.0 if gap == "e" else -76.0
		var x1 := -56.0 if gap == "e" else -46.0
		var y := _H(-60, wz)
		_bx("MazeWall", x0, x1, y - 0.4, y + 1.8, wz - 1.0, wz + 1.0, m_hay, g, "sand")
	var mz := -63.0
	while mz < -13.0:
		var mz1 := minf(mz + 10.0, -13.0)
		var a := _on(-46.0, mz)
		var b := _on(-46.0, mz1)
		var d := b - a
		_solid_box("MazeEast", Vector3(2.0, 2.2, d.length() + 0.1), Transform3D(Basis.looking_at(d.normalized(), Vector3.UP), (a + b) * 0.5 + Vector3.UP * 0.7), m_hay, g, "sand")
		mz = mz1
	_label("HAY MAZE", _on(-51, -63.2, 3.2), Vector3(0, 0, -1), 90, Color(0.55, 0.3, 0.1), g)
	# The ramp tent: a white-and-yellow marquee, its roof a ramp (hay up to
	# the eave, the canvas up to the ridge: launch off it to the south).
	var tx0 := -34.0
	var tx1 := -18.0
	var tzn := -48.0
	var tzr := -40.0
	var tzs := -32.0
	var yn := _H(-26, tzn) + 3.0
	var yr := _H(-26, tzr) + 7.6
	var ys := _H(-26, tzs) + 3.0
	var slope := (yr - yn) / (tzr - tzn) * -1.0
	var foot_z := tzn - 3.0 / absf(slope) * 1.0
	_ramp("TentHay", _on(-26, foot_z), PI, tzn - foot_z, tx1 - tx0, yn, m_hay, g, 0.0, "sand", true, false)
	var gy := _H(-26, tzr) - 0.6
	_hull_body("TentRoofN", PackedVector3Array([Vector3(tx0, yn, tzn), Vector3(tx1, yn, tzn), Vector3(tx0, yr, tzr), Vector3(tx1, yr, tzr),
		Vector3(tx0, gy, tzn), Vector3(tx1, gy, tzn), Vector3(tx0, gy, tzr), Vector3(tx1, gy, tzr)]), Transform3D.IDENTITY, m_canvas, g, "wood")
	_hull_body("TentRoofS", PackedVector3Array([Vector3(tx0, ys, tzs), Vector3(tx1, ys, tzs), Vector3(tx0, yr, tzr), Vector3(tx1, yr, tzr),
		Vector3(tx0, gy - 0.5, tzs), Vector3(tx1, gy - 0.5, tzs), Vector3(tx0, gy, tzr), Vector3(tx1, gy, tzr)]), Transform3D.IDENTITY, m_canvas, g, "wood")
	for nd in ["TentRoofN", "TentRoofS"]:
		(g.get_node(nd).get_node("Mesh") as MeshInstance3D).visible = false
	_stripes(Vector3(tx0, yn, tzn), Vector3(tx1, yn, tzn), Vector3(tx1, yr, tzr), Vector3(tx0, yr, tzr), 10, C_WHT, C_YEL)
	_stripes(Vector3(tx0, ys, tzs), Vector3(tx1, ys, tzs), Vector3(tx1, yr, tzr), Vector3(tx0, yr, tzr), 10, C_WHT, C_YEL)
	_valance(Vector3(tx0, yn, tzn - 0.02), Vector3(tx1, yn, tzn - 0.02), 0.8, C_YEL, C_WHT)
	_valance(Vector3(tx1, ys, tzs + 0.02), Vector3(tx0, ys, tzs + 0.02), 0.8, C_YEL, C_WHT)
	for x: float in [tx0, tx1]:
		_cv_tri(Vector3(x, yn, tzn), Vector3(x, yr, tzr), Vector3(x, ys, tzs), C_WHT)
		_cv_quad(Vector3(x, _H(x, tzn) - 0.2, tzn), Vector3(x, _H(x, tzs) - 0.2, tzs), Vector3(x, ys, tzs), Vector3(x, yn, tzn), C_WHT)
	_cv_quad(Vector3(tx0, _H(tx0, tzs) - 0.2, tzs + 0.01), Vector3(tx1, _H(tx1, tzs) - 0.2, tzs + 0.01), Vector3(tx1, ys, tzs + 0.01), Vector3(tx0, ys, tzs + 0.01), C_WHT)
	_edge(Vector3(tx0 + 0.3, yr, tzr), Vector3(tx1 - 0.3, yr, tzr), Transform3D.IDENTITY, "TENT RIDGE", g)
	for x: float in [tx0 - 0.4, tx1 + 0.4]:
		_ocyl("TentPole", x, tzr, 0.16, yr - _H(x, tzr) + 1.6, m_white_wood, g)
		_put("Pennant", Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.BACK, -PI * 0.5) * Basis.from_scale(Vector3(1.2, 2.0, 1.0)), Vector3(x, yr + 1.2, tzr + 1.0)), C_YEL)
	# The lost-and-found tent: open at both ends (a lane straight through),
	# laptop 1 on its table, lit inside.
	_lost_and_found(g)
	# The bunting line from above the ramp tent's ridge down to the
	# lost-and-found tent and along its ridge (a rail on rigid masts).
	var lf_ridge := _H(-26, 4) + 8.5
	var lf_ridge_s := _H(-26, 20) + 8.5
	var bpts := [Vector3(-26, yr + 2.2, tzr), Vector3(-26, lf_ridge + 0.7, 4.0), Vector3(-26, lf_ridge_s + 0.7, 20.0)]
	_stunt_rail("BuntingLine", "bunting_line", "BUNTING LINE", bpts, g, INF, false, _mat(Color(0.95, 0.94, 0.88), 0.7), 0.1)
	for x: float in [tx0 - 0.4, tx1 + 0.4]:
		_rod("RodSteel", Vector3(x, yr + 1.6, tzr), Vector3(x, yr + 2.5, tzr), 0.12)
	_rod("String", Vector3(tx0 - 0.4, yr + 2.4, tzr), Vector3(tx1 + 0.4, yr + 2.4, tzr), 0.05)
	for i in 2:
		var a: Vector3 = bpts[i]
		var b: Vector3 = bpts[i + 1]
		var n := int(a.distance_to(b) / 1.3)
		for k in n:
			var p := a.lerp(b, (float(k) + 0.5) / n)
			_put("Pennant", Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.FORWARD, PI) * Basis.from_scale(Vector3(0.8, 1.0, 1.0)), p + Vector3.DOWN * 0.6), [C_YEL, C_WHT, C_MINT, C_PINK][k % 4])
	# Craft stalls (open canopies), picnic tables, carts, balloons.
	for e: Array in [[-17.5, -60.0, C_SKY], [-40.0, -4.0, C_PINK], [-17.5, 30.0, C_MINT], [-56.0, 26.0, C_LIL]]:
		_stall(e[0], e[1], e[2], g)
	for p: Vector2 in [Vector2(-74, -4), Vector2(-60, 8), Vector2(-74, 20), Vector2(-48, 14), Vector2(-62, -6)]:
		_picnic(p.x, p.y, 0.0, g)
	_cart("PopcornCart", -16.0, -10.0, PI * 0.5, C_RED, "POPCORN", g)
	_cart("CandyCart", -16.0, 14.0, PI * 0.5, C_PINK, "COTTON CANDY", g)
	_balloons(_on(-14.2, 16.5), g)
	_balloons(_on(-44.5, -1.5), g)
	for z: float in [-30.0, 2.0, 34.0]:
		_lamp(-44.0, z, g)


func _stall(x: float, z: float, col: Color, g: Node) -> void:
	var h := 6.5
	var r := 3.8
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			_ocyl("StallPost", x + sx * r, z + sz * r, 0.15, h, m_white_wood, g)
	var c := _on(x, z)
	var ring: Array = []
	for p: Vector2 in [Vector2(-r - 0.4, -r - 0.4), Vector2(r + 0.4, -r - 0.4), Vector2(r + 0.4, r + 0.4), Vector2(-r - 0.4, r + 0.4)]:
		ring.append(Vector3(c.x + p.x, _H(c.x + p.x, c.z + p.y) + h, c.z + p.y))
	var apex := c + Vector3.UP * (h + 3.0)
	var sb := _hull_body("StallRoof", PackedVector3Array(ring + [apex]), Transform3D.IDENTITY, m_canvas, g, "wood")
	(sb.get_node("Mesh") as MeshInstance3D).visible = false
	_fan(apex, ring, 3, col, C_WHT)
	for i in 4:
		_valance(ring[i], ring[(i + 1) % 4], 0.7, col, C_WHT)
	_obox("StallTable", x, z, Vector3(3.6, 1.6, 1.8), 0.0, m_wood, g, "wood")
	for k in 5:
		_oput("Col", x - 1.4 + k * 0.7, z, Vector3(0.5, 0.6, 0.6), rng.randf() * 0.5, 1.6, [C_RED, C_YEL, C_SKY, C_MINT, C_LIL][k])


func _lost_and_found(g: Node) -> void:
	var x0 := -32.0
	var x1 := -20.0
	var z0 := 4.0
	var z1 := 20.0
	var eave := 3.5
	var ridge := 8.5
	var dw := 4.0          # half the door's width
	var dh := 3.2
	var mid := (x0 + x1) * 0.5
	# Long walls (solid canvas on posts).
	for x: float in [x0, x1]:
		var a := _on(x, z0)
		var b := _on(x, z1)
		var d := b - a
		var sb := _solid_box("LFWall", Vector3(0.3, eave + 0.4, d.length()), Transform3D(Basis.looking_at(d.normalized(), Vector3.UP), (a + b) * 0.5 + Vector3.UP * (eave * 0.5 - 0.1)), m_canvas, g, "wood")
		(sb.get_node("Mesh") as MeshInstance3D).visible = false
		_stripes(Vector3(x, a.y - 0.2, z0), Vector3(x, b.y - 0.2, z1), Vector3(x, b.y + eave, z1), Vector3(x, a.y + eave, z0), 12, C_WHT, C_YEL)
	# The ends: wall pieces either side of the door and the gable over it.
	for z: float in [z0, z1]:
		var y := _H(mid, z)
		for s: float in [-1.0, 1.0]:
			var xa := mid + s * dw
			var xb := mid + s * 6.0
			_bx("LFEnd", minf(xa, xb), maxf(xa, xb), y - 0.3, y + eave, z - 0.15, z + 0.15, m_canvas, g, "wood")
			(g.get_child(g.get_child_count() - 1).get_node("Mesh") as MeshInstance3D).visible = false
			_cv_quad(Vector3(xa, y - 0.2, z), Vector3(xb, y - 0.2, z), Vector3(xb, y + eave, z), Vector3(xa, y + eave, z), C_WHT)
		_bx("LFHeader", mid - dw, mid + dw, y + dh, y + eave, z - 0.15, z + 0.15, m_canvas, g, "wood")
		(g.get_child(g.get_child_count() - 1).get_node("Mesh") as MeshInstance3D).visible = false
		_cv_quad(Vector3(mid - dw, y + dh, z), Vector3(mid + dw, y + dh, z), Vector3(mid + dw, y + eave, z), Vector3(mid - dw, y + eave, z), C_YEL)
		var gpts := PackedVector3Array([Vector3(x0, y + eave, z - 0.15), Vector3(x1, y + eave, z - 0.15), Vector3(mid, y + ridge, z - 0.15),
			Vector3(x0, y + eave, z + 0.15), Vector3(x1, y + eave, z + 0.15), Vector3(mid, y + ridge, z + 0.15)])
		var gb := _hull_body("LFGable", gpts, Transform3D.IDENTITY, m_canvas, g, "wood")
		(gb.get_node("Mesh") as MeshInstance3D).visible = false
		_cv_tri(Vector3(x0, y + eave, z), Vector3(x1, y + eave, z), Vector3(mid, y + ridge, z), C_WHT)
	# The roof (two solid slopes), striped.
	for s: float in [-1.0, 1.0]:
		var xe := x0 if s < 0.0 else x1
		var yn := _H(mid, z0)
		var ysx := _H(mid, z1)
		var pts := PackedVector3Array([Vector3(xe + s * 0.5, yn + eave - 0.2, z0 - 0.6), Vector3(xe + s * 0.5, ysx + eave - 0.2, z1 + 0.6),
			Vector3(mid, yn + ridge, z0 - 0.6), Vector3(mid, ysx + ridge, z1 + 0.6),
			Vector3(xe + s * 0.5, yn + eave - 0.5, z0 - 0.6), Vector3(xe + s * 0.5, ysx + eave - 0.5, z1 + 0.6),
			Vector3(mid, yn + ridge - 0.3, z0 - 0.6), Vector3(mid, ysx + ridge - 0.3, z1 + 0.6)])
		var rb := _hull_body("LFRoof", pts, Transform3D.IDENTITY, m_canvas, g, "wood")
		(rb.get_node("Mesh") as MeshInstance3D).visible = false
		_stripes(pts[0], pts[1], pts[3], pts[2], 12, C_YEL, C_WHT)
		_valance(pts[0], pts[1], 0.8, C_YEL, C_WHT)
	_label("LOST & FOUND", Vector3(mid, _H(mid, z0) + 5.2, z0 - 0.25), Vector3(0, 0, -1), 90, Color(0.75, 0.45, 0.05), g)
	_label("LOST & FOUND", Vector3(mid, _H(mid, z1) + 5.2, z1 + 0.25), Vector3(0, 0, 1), 90, Color(0.75, 0.45, 0.05), g)
	# Inside: the table with the laptop, shelves of lost things, a lamp.
	_obox("LFTable", x0 + 1.4, 12.0, Vector3(2.0, 1.1, 4.0), 0.0, m_wood, g, "wood")
	_obox("LFShelf", x1 - 0.8, 12.0, Vector3(1.0, 2.6, 9.0), 0.0, m_wood, g, "wood")
	var things := [C_RED, C_SKY, C_YEL, C_PINK, C_MINT, Color(0.3, 0.3, 0.32), C_LIL]
	for k in 7:
		_oput("Col", x1 - 0.8, 8.2 + k * 1.25, Vector3(0.7, 0.55, 0.9), 0.0, 2.6, things[k])
		_oput("Col", x1 - 0.8, 8.5 + k * 1.2, Vector3(0.6, 0.45, 0.6), 0.3, 1.2, things[(k + 3) % 7])
	_light("LFLamp", _on(mid, 12.0, 5.2), Color(1.0, 0.82, 0.55), 1.6, 12.0, g)
	_put("Lamp", _bxf(_on(mid, 12.0, 6.6), Vector3(0.8, 0.5, 0.8)))


# ================================================================ behind the trucks
func _back_lot(g0: Node) -> void:
	var g := _group("BackLot", g0)
	# The generator and bin row: precision gaps (about two car widths)
	# between the truck-backs lane and the picnic lot.
	var z := -60.0
	var k := 0
	while z < 30.0:
		if k % 2 == 0:
			_obox("Generator", 36.0, z + 1.5, Vector3(2.6, 2.3, 3.0), 0.0, m_yellow, g, "metal")
			_oput("Dark", 36.0, z + 1.5, Vector3(2.7, 0.5, 2.0), 0.0, 1.0)
			_rod("RodIron", _on(36.6, z + 2.4, 2.3), _on(36.6, z + 2.4, 3.6), 0.12)
			_oput("Dark", 36.0, z + 1.5, Vector3(1.2, 0.08, 1.4), 0.0, 2.3)
		else:
			_obox("Bin", 36.0, z + 1.0, Vector3(2.2, 2.4, 2.0), 0.0, m_plastic if k % 4 == 1 else _mat(C_SKY.darkened(0.2), 0.5), g, "metal")
		z += (3.0 if k % 2 == 0 else 2.0) + 3.3
		k += 1
	# Cables from the generators to the trucks (looks only, flat on the
	# ground), cable ramps over them.
	for zz: float in [-58.5, -34.0, -10.0, 13.0]:
		_oput("Dark", 27.5, zz, Vector3(15.0, 0.08, 0.25), 0.0, 0.06)
	# Picnic lot, a kettle corn canopy, port-a-loos packed along the fence,
	# a balloon seller, a hay kicker.
	for p: Vector2 in [Vector2(56, -46), Vector2(70, -34), Vector2(56, -20), Vector2(72, -8), Vector2(56, 6), Vector2(70, 20)]:
		_picnic(p.x, p.y, 0.0, g)
	_stall(64.0, -58.0, C_ORG, g)
	var pz := -4.0
	for i in 6:
		_obox("PortaLoo", 83.6, pz, Vector3(3.4, 5.6, 3.4), 0.0, _mat(C_SKY.darkened(0.25), 0.5), g, "metal")
		_oput("White", 81.85, pz, Vector3(0.1, 0.6, 1.4), 0.0, 4.2)
		pz += 3.4
	_balloons(_on(46, 28), g, 9)
	_cart("LemonCart", 46.0, 22.0, 0.0, C_YEL, "LEMONADE", g)
	_ramp("LotKicker", _on(48, -40), PI, 7.0, 7.0, _H(48, -33) + 2.4, m_hay, g, 1.5, "sand")
	_sfx_loop("GeneratorHum", "res://assets/sfx/buzz_loop.wav", _on(36, -10, 1.5), -22.0, 10.0, g)


# ================================================================ the carnival
func _carnival(g0: Node) -> void:
	var g := _group("Carnival", g0)
	var y := CARN_Y
	# The entrance arch at the foot of the midway.
	for s: float in [-1.0, 1.0]:
		_ocyl("GatePost", s * 13.8, 40.0, 0.8, 13.0, m_white, g)
		for k in 6:
			_put("Red", _bxf(Vector3(s * 13.8, y + 1.0 + k * 2.0, 40.0), Vector3(1.75, 1.0, 1.75)))
		_put("Ball", _bxf(Vector3(s * 13.8, y + 13.6, 40.0), Vector3(1.4, 1.4, 1.4)), C_YEL)
	_bx("GateBeam", -14.6, 14.6, y + 11.0, y + 13.4, 39.3, 40.7, m_red, g, "wood")
	_label("CARNIVAL", Vector3(0, y + 12.2, 39.2), Vector3(0, 0, -1), 200, Color(1.0, 0.9, 0.35), g)
	_label("CARNIVAL", Vector3(0, y + 12.2, 40.8), Vector3(0, 0, 1), 200, Color(1.0, 0.9, 0.35), g)
	for k in 15:
		var x := -13.0 + k * 1.857
		for zz: float in [39.2, 40.8]:
			_put("BulbCol", _bxf(Vector3(x, y + 13.2, zz), Vector3.ONE * 0.32), [C_YEL, C_RED, C_WHT][k % 3])
			_put("BulbCol", _bxf(Vector3(x, y + 11.2, zz), Vector3.ONE * 0.32), [C_WHT, C_YEL, C_RED][k % 3])
	# The ticket booth, a lemonade stand, benches, bins, lamps.
	_bx("TicketBooth", -26.0, -21.0, y - 0.3, y + 4.2, 44.0, 49.0, m_red, g, "wood")
	_put("WinLit", _bxf(Vector3(-23.5, y + 2.6, 43.97), Vector3(3.2, 1.6, 0.05)))
	var ring: Array = []
	for p: Vector2 in [Vector2(-26.6, 43.4), Vector2(-20.4, 43.4), Vector2(-20.4, 49.6), Vector2(-26.6, 49.6)]:
		ring.append(Vector3(p.x, y + 4.2, p.y))
	var tb := _hull_body("TicketRoof", PackedVector3Array(ring + [Vector3(-23.5, y + 6.6, 46.5)]), Transform3D.IDENTITY, m_canvas, g, "wood")
	(tb.get_node("Mesh") as MeshInstance3D).visible = false
	_fan(Vector3(-23.5, y + 6.6, 46.5), ring, 2, C_RED, C_WHT)
	_label("TICKETS", Vector3(-23.5, y + 3.9, 43.9), Vector3(0, 0, -1), 70, Color(1, 0.95, 0.7), g)
	_cart("CornCart", 26.0, 48.0, 0.0, C_ORG, "CORN DOGS", g)
	_balloons(Vector3(-28.5, y, 51.0), g)
	for p: Vector2 in [Vector2(-36, 60), Vector2(36, 112), Vector2(-74, 124)]:
		_bench(p.x, p.y, rng.randf() * TAU, g)
	# Light poles with bulb strings over the grounds.
	var poles := [Vector3(-26, y, 58), Vector3(26, y, 56), Vector3(-6, y, 80), Vector3(-30, y, 118), Vector3(34, y, 118), Vector3(-76, y, 60), Vector3(80, y, 104)]
	for p: Vector3 in poles:
		_ocyl("LightPole", p.x, p.z, 0.2, 12.0, m_white_wood, g)
	for pr: Array in [[0, 1], [0, 2], [1, 2], [2, 3], [0, 5], [3, 5]]:
		_bulbs((poles[pr[0]] as Vector3) + Vector3.UP * 11.6, (poles[pr[1]] as Vector3) + Vector3.UP * 11.6, 1.4)
	_recovery("RecoverCarnival", Vector3(-38, y + 0.08, 128), PI, g)


## The Ferris wheel (static): its rim from the loading platform up the east
## side is a launch rail, its gondolas' roofs hold lips; spokes and rims.
func _ferris(g0: Node) -> void:
	var g := _group("FerrisWheel", g0)
	var a := FERRIS
	var r := FERRIS_R
	var zf := a.z - 3.5
	var zb := a.z + 3.5
	var red := _mat(Color(0.86, 0.18, 0.16), 0.45, 0.3)
	# Rims (looks, with collision except along the rail's span), spokes.
	var rim_body := StaticBody3D.new()
	rim_body.name = "FerrisRims"
	rim_body.set_meta("surface", "metal")
	_own(rim_body, g)
	var n := 48
	for zr: float in [zf, zb]:
		for i in n:
			var t0 := TAU * float(i) / n
			var t1 := TAU * float(i + 1) / n
			var p0 := a + Vector3(sin(t0) * r, -cos(t0) * r, zr - a.z)
			var p1 := a + Vector3(sin(t1) * r, -cos(t1) * r, zr - a.z)
			_rod("RodRed", p0, p1, 0.42)
			var q0 := a + Vector3(sin(t0) * (r - 2.4), -cos(t0) * (r - 2.4), zr - a.z)
			var q1 := a + Vector3(sin(t1) * (r - 2.4), -cos(t1) * (r - 2.4), zr - a.z)
			_rod("RodWhite", q0, q1, 0.2)
			if i % 2 == 0:
				_rod("RodWhite", p0, q1, 0.12)
				_put("BulbCol", _bxf(p0 + Vector3(0, 0, -0.5 if zr < a.z else 0.5), Vector3.ONE * 0.35), [C_YEL, C_RED, C_SKY, C_WHT][(i / 2) % 4])
			var mid_deg := rad_to_deg((t0 + t1) * 0.5)
			var on_rail := zr < a.z and (mid_deg < 80.0 or mid_deg > 344.0)
			if not on_rail:
				var cs := CollisionShape3D.new()
				var bs := BoxShape3D.new()
				bs.size = Vector3(0.9, 0.9, p0.distance_to(p1) + 0.1)
				cs.shape = bs
				cs.transform = Transform3D(Basis.looking_at((p1 - p0).normalized(), Vector3.FORWARD), (p0 + p1) * 0.5)
				rim_body.add_child(cs)
				cs.owner = _root
		for i in 12:
			var t := TAU * float(i) / 12.0 + PI / 12.0
			_rod("RodWhite", a + Vector3(0, 0, zr - a.z), a + Vector3(sin(t) * (r - 0.3), -cos(t) * (r - 0.3), zr - a.z), 0.16)
	# The hub (solid) and the axle.
	var hub := _solid_cyl("Hub", 2.2, 9.0, a, m_white, g)
	hub.rotation = Vector3(PI * 0.5, 0, 0)
	_put("Red", _bxf(a, Vector3(5.4, 5.4, 9.4), Basis(Vector3.FORWARD, PI * 0.25)))
	# The A-frame legs (solid).
	for zl: float in [zf - 1.6, zb + 1.6]:
		for s: float in [-1.0, 1.0]:
			var foot := Vector3(a.x + s * 17.0, CARN_Y, zl)
			var head := Vector3(a.x, a.y, zl)
			var d := head - foot
			_solid_box("FerrisLeg", Vector3(1.0, 1.0, d.length()), Transform3D(Basis.looking_at(d.normalized(), Vector3.FORWARD), (foot + head) * 0.5), m_white, g, "metal")
			_put("Steel", _bxf(foot + Vector3(0, 0.4, 0), Vector3(2.6, 0.8, 2.6)))
		_rod("RodWhite", Vector3(a.x - 8.5, CARN_Y + 19.5, zl), Vector3(a.x + 8.5, CARN_Y + 19.5, zl), 0.3)
	_rod("RodSteel", Vector3(a.x, a.y, zf - 1.8), Vector3(a.x, a.y, zb + 1.8), 0.6)
	# The gondolas (static), striped hoods; lips on three roofs.
	var gcol := [C_RED, C_YEL, C_SKY, C_MINT, C_PINK, C_ORG]
	for k in 12:
		var t := deg_to_rad(30.0 * k)
		var pv := a + Vector3(sin(t) * r, -cos(t) * r, 0)
		var cc := pv + Vector3(0, -2.2, 0)
		var col: Color = gcol[k % gcol.size()]
		_solid_box("Gondola", Vector3(4.0, 3.0, 4.4), Transform3D(Basis.IDENTITY, cc), _mat(col, 0.45, 0.2), g, "metal")
		_put("Glass", _bxf(cc + Vector3(0, 0.5, -2.22), Vector3(3.2, 1.2, 0.05)))
		_put("Glass", _bxf(cc + Vector3(0, 0.5, 2.22), Vector3(3.2, 1.2, 0.05)))
		var hood: Array = []
		for p: Vector2 in [Vector2(-2.3, -2.5), Vector2(2.3, -2.5), Vector2(2.3, 2.5), Vector2(-2.3, 2.5)]:
			hood.append(cc + Vector3(p.x, 1.5, p.y))
		_fan(cc + Vector3(0, 2.4, 0), hood, 2, col, C_WHT)
		_rod("RodSteel", pv + Vector3(0, 0, -3.5), pv + Vector3(0, 0, 3.5), 0.15)
		_rod("RodSteel", pv, cc + Vector3(0, 1.5, 0), 0.12)
		if k in [1, 2, 11]:
			_flat_lip("GondolaLip%d" % k, "gondola_%d" % k, "GONDOLA LIP", cc + Vector3(-1.8, 1.55, -2.25), cc + Vector3(1.8, 1.55, -2.25), g)
	# The loading platform under the wheel and its ramp from the east.
	_bx("FerrisPlatform", a.x - 12.0, a.x + 12.0, CARN_Y - 0.5, 12.0, a.z - 8.0, a.z + 8.0, m_wood, g, "wood")
	for k in 12:
		_put("Yellow" if k % 2 == 0 else "White", _bxf(Vector3(a.x + 11.8, 12.02, a.z - 8.0 + k * 1.333 + 0.667), Vector3(0.4, 0.04, 1.333)))
	_ramp("FerrisRamp", Vector3(a.x + 38.0, CARN_Y, a.z), PI * 0.5, 26.0, 8.0, 12.0, m_wood, g, 0.0, "wood")
	# The rim rail: from just west of the bottom up the east side to 36
	# degrees (it launches you east, over the grounds).
	var rp: Array = []
	var deg := -8.0
	while deg <= 36.01:
		var t := deg_to_rad(deg)
		rp.append(a + Vector3(sin(t) * (r - 0.55), -cos(t) * (r - 0.55), zf - a.z))
		deg += 2.0
	_stunt_rail("FerrisRim", "ferris_rim", "FERRIS WHEEL RIM", rp, g, INF, false, red, 0.45)
	_label("FERRIS WHEEL", Vector3(a.x, 13.8, a.z - 8.2), Vector3(0, 0, -1), 90, Color(1, 0.9, 0.4), g)


## The carousel: a round deck (ramped all round), the brass edge rail, the
## canopy on poles, horses on poles inside.
func _carousel(g0: Node) -> void:
	var g := _group("Carousel", g0)
	var c := CAROUSEL
	var c0 := Vector3(c.x, 0, c.z)
	var brass := _mat(Color(0.92, 0.74, 0.32), 0.3, 0.85)
	var deck_y := CARN_Y + 1.0
	_disc("CarouselDeck", c0, 0.0, 14.0, deck_y, m_wood, g, "wood", 48, 1.6)
	_skirt("CarouselSkirt", c0, 14.0, 18.0, CARN_Y + 0.02, deck_y, _mat(Color(0.95, 0.9, 0.82), 0.6), g, 36)
	_stunt_rail("CarouselEdge", "carousel_edge", "CAROUSEL EDGE", _ring_pts(c0, 14.25, deck_y + 0.22, 48), g, INF, false, brass, 0.13)
	# The centre drum (mirrors and paint), the canopy and its poles.
	var ch := 7.0
	_solid_cyl("CarouselDrum", 3.0, ch, c0 + Vector3(0, deck_y + ch * 0.5, 0), _mat(Color(0.95, 0.88, 0.7), 0.5), g)
	for i in 12:
		var t := TAU * float(i) / 12.0
		_put("Mirror", _bxf(c0 + Vector3(cos(t) * 3.02, deck_y + 3.5, sin(t) * 3.02), Vector3(1.2, 2.6, 0.05), Basis(Vector3.UP, -t + PI * 0.5)))
	var eave := deck_y + ch
	var cring: Array = []
	for i in 16:
		var t := TAU * float(i) / 16.0
		cring.append(c0 + Vector3(cos(t) * 15.6, eave, sin(t) * 15.6))
	var apex := c0 + Vector3(0, eave + 4.6, 0)
	var under: Array = []
	for p: Vector3 in cring:
		under.append(p + Vector3.DOWN * 0.4)
	var cb := _hull_body("CarouselCanopy", PackedVector3Array(cring + under + [apex]), Transform3D.IDENTITY, m_canvas, g, "wood")
	(cb.get_node("Mesh") as MeshInstance3D).visible = false
	_fan(apex, cring, 2, C_RED, C_WHT)
	for i in 16:
		_valance(cring[i], cring[(i + 1) % 16], 1.0, C_YEL, C_RED)
	for k in 16:
		_put("BulbCol", _bxf((cring[k] as Vector3) + Vector3.DOWN * 0.15, Vector3.ONE * 0.4), C_YEL)
	_put("Ball", _bxf(apex + Vector3.UP * 0.6, Vector3.ONE * 1.2), C_YEL)
	_rod("RodYellow", apex, apex + Vector3.UP * 3.0, 0.1)
	_put("Pennant", Transform3D(Basis(Vector3.BACK, -PI * 0.5) * Basis.from_scale(Vector3(1.2, 2.2, 1.0)), apex + Vector3(1.1, 2.4, 0)), C_RED)
	for i in 12:
		var t := TAU * (float(i) + 0.5) / 12.0
		var pp := c0 + Vector3(cos(t) * 12.3, 0, sin(t) * 12.3)
		_solid_cyl("CarouselPole", 0.2, ch, pp + Vector3(0, deck_y + ch * 0.5, 0), brass, g)
	# The horses (solid bodies on brass poles), each a colour.
	var hcol := [C_WHT, Color(0.55, 0.36, 0.22), C_WHT, Color(0.2, 0.2, 0.22), C_WHT, Color(0.8, 0.6, 0.4)]
	for i in 8:
		var t := TAU * float(i) / 8.0
		var hp := c0 + Vector3(cos(t) * 9.0, deck_y, sin(t) * 9.0)
		var hb := Basis(Vector3.UP, -t)
		var hy := 1.8 + (0.5 if i % 2 == 0 else -0.1)
		_solid_cyl("HorsePole", 0.14, ch, hp + Vector3(0, ch * 0.5, 0), brass, g)
		_solid_box("Horse", Vector3(0.9, 1.3, 3.0), Transform3D(hb, hp + Vector3(0, hy, 0)), _mat(hcol[i % hcol.size()], 0.5), g, "wood")
		_put("Col", _bxf(hp + hb * Vector3(0, hy + 1.0, -1.6), Vector3(0.6, 1.4, 0.9), hb * Basis(Vector3.RIGHT, 0.5)), hcol[i % hcol.size()])
		_put("Col", _bxf(hp + hb * Vector3(0, hy + 0.75, 0.1), Vector3(1.0, 0.25, 1.2), hb), [C_RED, C_SKY, C_YEL, C_MINT][i % 4])
		for lz: float in [-1.1, 1.1]:
			_put("Col", _bxf(hp + hb * Vector3(0, hy - 0.9, lz), Vector3(0.25, 1.2, 0.25), hb * Basis(Vector3.RIGHT, lz * 0.3)), hcol[i % hcol.size()])
	_label("CAROUSEL", c0 + Vector3(0, eave - 0.6, -15.75), Vector3(0, 0, -1), 110, Color(1.0, 0.95, 0.7), g)


## The spinning-tub ride (static): a ramped round deck, the hub, six open
## tubs (little quarter pipes with sides, open at the front). O in one.
func _tilt(g0: Node) -> void:
	var g := _group("TiltRide", g0)
	var c0 := Vector3(TILT.x, 0, TILT.z)
	var deck_y := CARN_Y + 1.2
	_disc("TiltDeck", c0, 0.0, 16.0, deck_y, _blocks(Color(0.32, 0.4, 0.75), Color(0.28, 0.36, 0.68), Color(0.85, 0.85, 0.9), Vector2(3.0, 3.0), 0.04), g, "metal", 48, 1.8)
	_skirt("TiltSkirt", c0, 16.0, 20.0, CARN_Y + 0.02, deck_y, _mat(Color(0.95, 0.82, 0.25), 0.55), g, 36)
	_solid_cyl("TiltHub", 3.0, 5.0, c0 + Vector3(0, deck_y + 2.5, 0), _mat(C_YEL, 0.5), g)
	var hring: Array = []
	for i in 12:
		var t := TAU * float(i) / 12.0
		hring.append(c0 + Vector3(cos(t) * 3.4, deck_y + 5.0, sin(t) * 3.4))
	_fan(c0 + Vector3(0, deck_y + 7.4, 0), hring, 1, C_RED, C_YEL)
	var cols := [C_RED, C_YEL, C_SKY, C_MINT, C_PINK, C_ORG]
	for k in 6:
		var t := TAU * float(k) / 6.0 + deg_to_rad(15.0)
		var outv := Vector3(cos(t), 0, sin(t))
		var foot := c0 + outv * 12.6 + Vector3(0, deck_y, 0)
		var yaw := _yaw_of(-outv)
		var mat := _mat(cols[k], 0.35, 0.25)
		_quarter_pipe("Tub%d" % k, foot, yaw, 2.9, 5.6, mat, g, 82.0, 0.5, "metal")
		var b := Basis(Vector3.UP, yaw)
		for s: float in [-1.0, 1.0]:
			_solid_box("TubSide", Vector3(0.35, 2.6, 3.6), Transform3D(b, foot + b * Vector3(s * 2.95, 1.3, -1.7)), mat, g, "metal")
		_put("Chrome", _bxf(foot + b * Vector3(0, 0.08, 0.15), Vector3(6.2, 0.16, 0.3), b))
		if k == 0:
			_tub_o = foot + b * Vector3(0, 0.5, -0.9)
	_label("TILT 'N' SPIN", c0 + Vector3(0, deck_y + 6.2, -3.45), Vector3(0, 0, -1), 80, Color(0.9, 0.15, 0.1), g)


var _tub_o := Vector3.ZERO


## The game booths along the carnival's south edge: open-sided canopies, a
## counter in each you launch off (south, toward the lake), prize shelves
## either side.
func _booths(g0: Node) -> void:
	var g := _group("Booths", g0)
	var y := CARN_Y
	for e: Array in [[-17.0, C_RED, "RING TOSS"], [3.0, C_SKY, "DUCK POND"], [23.0, C_LIL, "BALLOON DARTS"]]:
		var x: float = e[0]
		var col: Color = e[1]
		var z0 := 126.5
		var z1 := 136.5
		var zc := 132.5
		_ramp("Counter", Vector3(x, y, z0 + 4.0), PI, 5.0, 7.0, y + 1.8, _mat(col.lightened(0.2), 0.6), g, 1.0, "wood", false)
		_put("White", _bxf(Vector3(x, y + 1.85, z0 + 9.5), Vector3(7.0, 0.1, 1.0)))
		for s: float in [-1.0, 1.0]:
			var sx := x + s * 4.2
			_bx("PrizeShelf", sx - 0.7, sx + 0.7, y - 0.2, y + 5.0, z0 + 0.5, z1 - 0.5, m_wood, g, "wood")
			for k in 3:
				_vb("Plank", sx - 0.8, sx + 0.8, y + 1.4 + k * 1.3, y + 1.55 + k * 1.3, z0 + 0.4, z1 - 0.4)
				for j in 5:
					_put("Ball", _bxf(Vector3(sx - s * 0.75, y + 2.0 + k * 1.3, z0 + 1.6 + j * 1.7), Vector3(0.5, 0.55, 0.5)), [C_PINK, C_YEL, C_SKY, C_MINT, C_ORG][(j + k) % 5])
			_edge(Vector3(sx - s * 0.7, y + 5.0, z0 + 0.6), Vector3(sx - s * 0.7, y + 5.0, z1 - 0.6), Transform3D.IDENTITY, "PRIZE SHELF", g)
		for sx: float in [-1.0, 1.0]:
			for sz: float in [z0, z1]:
				_solid_cyl("BoothPost", 0.15, 9.0, Vector3(x + sx * 4.95, y + 4.5, minf(sz, zc)), m_white_wood, g)
		var ring: Array = []
		for p: Vector2 in [Vector2(-5.4, z0 - 0.4), Vector2(5.4, z0 - 0.4), Vector2(5.4, zc + 0.4), Vector2(-5.4, zc + 0.4)]:
			ring.append(Vector3(x + p.x, y + 9.0, p.y))
		var apex := Vector3(x, y + 11.0, (z0 + zc) * 0.5)
		var rb := _hull_body("BoothRoof", PackedVector3Array(ring + [apex]), Transform3D.IDENTITY, m_canvas, g, "wood")
		(rb.get_node("Mesh") as MeshInstance3D).visible = false
		_fan(apex, ring, 3, col, C_WHT)
		for i in 4:
			_valance(ring[i], ring[(i + 1) % 4], 0.8, col, C_WHT)
		_label(str(e[2]), Vector3(x, y + 8.2, z0 - 0.5), Vector3(0, 0, -1), 80, col.darkened(0.3), g)
		_label(str(e[2]), Vector3(x, y + 8.2, zc + 0.5), Vector3(0, 0, 1), 80, col.darkened(0.3), g)
	_sfx_loop("Games", "res://assets/sfx/arcade_loop.wav", Vector3(3, y + 3, 131), -20.0, 14.0, g)


## The funhouse: a mirror maze (three lanes, a readable serpentine, mirror
## pillars), laptop 2 in its alcove, out down the chute to the lake level.
func _funhouse(g0: Node) -> void:
	var g := _group("Funhouse", g0)
	var y := CARN_Y
	var x0 := 40.0
	var x1 := 76.0
	var z0 := 102.0
	var z1 := 136.0
	var h := 8.0
	var wall := _mat(Color(0.62, 0.28, 0.62), 0.6)
	# The floor (a checkerboard) and the roof.
	_flush_box(_bx("FunFloor", x0, x1, y - 0.5, y + 0.05, z0, z1, _shader("res://shaders/grid.gdshader", {"base_color": Color(0.12, 0.12, 0.14), "line_color": Color(0.95, 0.95, 0.92), "cell_size": 2.0, "line_width": 0.5}), g, "tile"), y)
	_bx("FunRoof", x0 - 0.5, x1 + 0.5, y + h, y + h + 0.7, z0 - 0.5, z1 + 0.5, _mat(Color(0.95, 0.85, 0.3), 0.6), g)
	# Outer walls with the entrance (north, west end), the exit (south,
	# east end) and the alcove (south, west end).
	_bx("FunWallW", x0 - 0.6, x0, y - 0.3, y + h, z0, z1, wall, g)
	_bx("FunWallE", x1, x1 + 0.6, y - 0.3, y + h, z0, z1, wall, g)
	_bx("FunWallN1", x0, 44.0, y - 0.3, y + h, z0 - 0.6, z0, wall, g)
	_bx("FunWallN2", 52.0, x1, y - 0.3, y + h, z0 - 0.6, z0, wall, g)
	_bx("FunDoorHead", 44.0, 52.0, y + 5.5, y + h, z0 - 0.6, z0, wall, g)
	_bx("FunWallS1", 49.0, 66.0, y - 0.3, y + h, z1, z1 + 0.6, wall, g)
	_bx("FunWallS2", 74.0, x1, y - 0.3, y + h, z1, z1 + 0.6, wall, g)
	_bx("FunExitHead", 66.0, 74.0, y + 5.5, y + h, z1, z1 + 0.6, wall, g)
	_bx("FunAlcoveHead", x0, 49.0, y + 5.0, y + h, z1, z1 + 0.6, wall, g)
	# The alcove (laptop 2): 9 wide, 5 deep, out the back.
	_flush_box(_bx("AlcoveFloor", x0, 49.0, y - 0.5, y + 0.05, z1, z1 + 5.6, m_planks, g, "wood"), y)
	_bx("AlcoveBack", x0 - 0.6, 49.6, y - 0.3, y + 5.6, z1 + 5.6, z1 + 6.2, wall, g)
	_bx("AlcoveW", x0 - 0.6, x0, y - 0.3, y + 5.6, z1, z1 + 5.6, wall, g)
	_bx("AlcoveE", 49.0, 49.6, y - 0.3, y + 5.6, z1, z1 + 5.6, wall, g)
	_bx("AlcoveRoof", x0 - 0.6, 49.6, y + 5.0, y + 5.6, z1, z1 + 6.2, _mat(Color(0.95, 0.85, 0.3), 0.6), g)
	_put("Lamp", _bxf(Vector3(44.5, y + 4.9, z1 + 3.0), Vector3(1.5, 0.15, 0.8)))
	# The inner mirror walls (lanes 9.4 wide) and the mirror pillars.
	_bx("FunInner1", x0, 66.0, y - 0.3, y + h, 111.7, 112.3, m_mirror, g)
	_bx("FunInner2", 50.0, x1, y - 0.3, y + h, 121.7, 122.3, m_mirror, g)
	for p: Vector2 in [Vector2(57, 107), Vector2(62, 117), Vector2(58, 129)]:
		_solid_cyl("MirrorPillar", 0.9, h, Vector3(p.x, y + h * 0.5, p.y), m_mirror, g)
	# Mirror panels on the outer walls inside (wavy: some leaning).
	for k in 9:
		var zz := z0 + 2.0 + k * 3.8
		_put("Mirror", _bxf(Vector3(x0 + 0.04, y + 3.4, zz), Vector3(0.04, 5.0, 3.2), Basis(Vector3.FORWARD, 0.06 * (k % 3 - 1))))
		_put("Mirror", _bxf(Vector3(x1 - 0.04, y + 3.4, zz), Vector3(0.04, 5.0, 3.2), Basis(Vector3.FORWARD, 0.06 * (k % 3 - 1))))
	for k in 6:
		_put("Lamp", _bxf(Vector3(x0 + 4.0 + k * 6.0, y + h - 0.08, 107.0), Vector3(2.2, 0.12, 0.6)))
		_put("Lamp", _bxf(Vector3(x0 + 4.0 + k * 6.0, y + h - 0.08, 117.0), Vector3(2.2, 0.12, 0.6)))
		_put("Lamp", _bxf(Vector3(x0 + 4.0 + k * 6.0, y + h - 0.08, 129.0), Vector3(2.2, 0.12, 0.6)))
	_light("FunLight1", Vector3(56, y + 6.2, 110), Color(1.0, 0.7, 0.95), 1.4, 20.0, g)
	_light("FunLight2", Vector3(60, y + 6.2, 128), Color(0.75, 0.9, 1.0), 1.4, 20.0, g)
	# The facade: a big painted face over the door, a striped crown.
	var fz := z0 - 0.65
	for s: float in [-1.0, 1.0]:
		_put("Disc", Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(2.4, 0.1, 2.4)), Vector3(58 + s * 6.0, y + 6.4, fz)), C_WHT)
		_put("Disc", Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1.0, 0.12, 1.0)), Vector3(58 + s * 6.0, y + 6.4, fz - 0.03)), Color(0.15, 0.3, 0.7))
	for k in 9:
		var t := lerpf(-1.0, 1.0, float(k) / 8.0)
		_put("Red", _bxf(Vector3(58 + t * 8.0, y + 3.3 - (1.0 - t * t) * 1.6, fz - 0.02), Vector3(2.1, 0.7, 0.1), Basis(Vector3.FORWARD, -t * 0.5)))
	for k in 12:
		_put("Yellow" if k % 2 == 0 else "Red", _bxf(Vector3(x0 + 1.5 + k * 3.0, y + h + 1.6, fz + 0.1), Vector3(3.0, 1.8, 0.4)))
	_label("FUN HOUSE", Vector3(58, y + h + 3.4, fz), Vector3(0, 0, -1), 200, Color(0.98, 0.3, 0.75), g)
	_label("ENTER", Vector3(48, y + 6.2, fz), Vector3(0, 0, -1), 70, Color(1, 1, 1), g)
	_label("EXIT", Vector3(70, y + 6.2, z1 + 0.65), Vector3(0, 0, 1), 70, Color(1, 1, 1), g)
	# The downhill exit chute to the lake level, its east side rail.
	var cc := _ribbon("FunChute", [Vector2(70, z1 + 0.3), Vector2(70, 152), Vector2(70, 167)], 8.0, m_planks, g, 0.1, "wood")
	var rail := _offset_line(cc, -4.3, 1.1)
	_stunt_rail("ChuteRail", "chute_rail", "CHUTE RAIL", rail, g, INF, false, m_steel, 0.1)
	for i in range(0, rail.size(), 3):
		var p: Vector3 = rail[i]
		_rod("RodSteel", p, p + Vector3.DOWN * 1.1, 0.07)
	var rail2 := _offset_line(cc, 4.3, 1.1)
	for i in rail2.size() - 1:
		_rod("RodSteel", rail2[i], rail2[i + 1], 0.09)
	for i in range(0, rail2.size(), 3):
		var p: Vector3 = rail2[i]
		_rod("RodSteel", p, p + Vector3.DOWN * 1.1, 0.07)


# ================================================================ Mirror Lake
func _lake(g0: Node) -> void:
	var g := _group("MirrorLake", g0)
	var dy := LOW_Y + 0.02
	# The water (on west past the fence, out of the park).
	var wp := PlaneMesh.new()
	wp.size = Vector2(500.0, LAKE_Z1 - LAKE_Z0 + 30.0)
	wp.subdivide_width = 8
	wp.subdivide_depth = 4
	var wmi := _mi("Water", wp, m_water, Transform3D(Basis.IDENTITY, Vector3(LAKE_X1 - 250.0 + 0.5, WATER_Y, (LAKE_Z0 + LAKE_Z1) * 0.5)))
	wmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(wmi, g)
	# The boardwalk along the east shore (down the slope at its north end).
	var bc := _ribbon("Boardwalk", [Vector2(-12, 147), Vector2(-12, 170), Vector2(-12, 238)], 12.0, m_planks, g, 0.08, "wood", 2.0, 2)
	# Its water edge: a timber fascia, pilings.
	var z := 156.0
	while z < 237.0:
		var y := _H(-18.0, z) + 0.08
		_vb("Plank", -18.35, -17.95, WATER_Y - 0.6, y, z, z + 2.0)
		if int(z) % 4 == 0:
			_rod("RodWood", Vector3(-18.9, -3.0, z), Vector3(-18.9, y - 0.2, z), 0.32)
		z += 2.0
	# The balustrade on the water side, in three runs (gaps for the dock and
	# the bridge), its top rail: the boardwalk rail.
	var runs := [[150.0, 175.4, "n"], [194.6, 205.4, "m"], [214.6, 236.0, "s"]]
	for rn: Array in runs:
		var za: float = rn[0]
		var zb: float = rn[1]
		var pts: Array = []
		var top: Array = []
		var zz := za
		while zz < zb + 0.01:
			pts.append(_on(-17.4, zz, 0.08))
			zz += 2.0
		if (pts[pts.size() - 1] as Vector3).z < zb - 0.01:
			pts.append(_on(-17.4, zb, 0.08))
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			var d := b - a
			_solid_box("Balustrade", Vector3(0.35, 1.0, d.length() + 0.02), Transform3D(Basis.looking_at(d.normalized(), Vector3.UP), (a + b) * 0.5 + Vector3.UP * 0.5), m_white_wood, g, "wood")
		for i in pts.size():
			var p: Vector3 = pts[i]
			top.append(p + Vector3.UP * 1.12)
			if i % 2 == 0:
				_put("WhiteWood", _bxf(p + Vector3.UP * 0.55, Vector3(0.55, 1.1, 0.55)))
		_stunt_rail("BoardwalkRail_" + str(rn[2]), "boardwalk_rail_" + str(rn[2]), "BOARDWALK RAIL", top, g, INF, false, m_white_wood, 0.13)
	for zl: float in [160.0, 186.0, 212.0, 232.0]:
		_lamp(-6.8, zl, g, 6.5)
	for zb2: float in [196.0, 222.0]:
		_bench(-7.6, zb2, PI * 0.5, g)
	_recovery("RecoverBoardwalk", _on(-11, 170, 0.1), PI, g)
	# The dock: two stems with a 7 m gap, the T-head; rails both sides
	# straight across the gap.
	_bx("DockA", -33.0, -18.0, -1.2, dy, 176.0, 194.0, m_dock, g, "wood")
	_bx("DockB", -56.0, -40.0, -1.2, dy, 176.0, 194.0, m_dock, g, "wood")
	_bx("DockHead", -66.0, -56.0, -1.2, dy, 170.0, 200.0, m_dock, g, "wood")
	for zr: float in [176.45, 193.55]:
		var rp := [Vector3(-19.0, dy + 1.0, zr), Vector3(-62.0, dy + 1.0, zr)]
		_stunt_rail("DockRail%d" % int(zr), "dock_rail_%d" % int(zr), "DOCK RAIL", rp, g, INF, false, m_white_wood, 0.11)
		for x: float in [-19.0, -23.0, -27.0, -31.0, -32.6, -40.4, -44.0, -48.0, -52.0, -55.6, -59.0, -62.0]:
			_rod("RodWhite", Vector3(x, dy, zr), Vector3(x, dy + 1.0, zr), 0.1)
	for x: float in [-20.0, -26.0, -32.0, -41.0, -47.0, -53.0, -57.0, -61.0, -65.0]:
		for zp: float in [176.3, 193.7]:
			_rod("RodWood", Vector3(x, -3.0, zp), Vector3(x, -0.6, zp), 0.3)
	for gx: float in [-33.4, -39.6]:
		_vb("YellowLine", gx - 0.3, gx + 0.3, dy, dy + 0.03, 176.0, 194.0)
	for e: Array in [[-65.4, 172.0], [-65.4, 198.0], [-58.0, 170.6]]:
		_solid_cyl("Bollard", 0.5, 1.1, Vector3(e[0], dy + 0.55, e[1]), m_iron, g)
	_recovery("RecoverDockhead", Vector3(-60.0, dy, 183.0), -PI * 0.5, g)
	# The tour boat moored north of the dock (its canopy's edge a rail),
	# swan pedal boats at the dock, rowboats on the shore.
	_tour_boat(Vector3(-23.6, 0, 165.0), g)
	for e: Array in [[-46.0, 198.5, 0.2], [-50.0, 171.0, -0.3], [-70.5, 185.0, 1.5]]:
		_swan(Vector3(e[0], WATER_Y, e[1]), e[2], g)
	# The stone arch bridge to the duck island (its hump launches you).
	_bridge(g)
	# The island: a big tree, the duck house, flowers, a pad.
	_tree(-52.0, 214.0, 15.0, true)
	_ocyl("DuckHousePost", -47.0, 204.5, 0.25, 3.0, m_wood, g)
	_bx("DuckHouse", -48.6, -45.4, ISLAND.y + 3.0, ISLAND.y + 5.0, 203.0, 206.0, m_white_wood, g, "wood")
	var dhr := [Vector3(-49.0, ISLAND.y + 5.0, 202.6), Vector3(-45.0, ISLAND.y + 5.0, 202.6), Vector3(-45.0, ISLAND.y + 5.0, 206.4), Vector3(-49.0, ISLAND.y + 5.0, 206.4)]
	_fan(Vector3(-47.0, ISLAND.y + 6.6, 204.5), dhr, 1, C_RED, C_RED.darkened(0.15))
	_put("Dark", _bxf(Vector3(-47.0, ISLAND.y + 3.9, 202.98), Vector3(0.9, 0.9, 0.05)))
	for i in 30:
		var a := rng.randf() * TAU
		var rr := rng.randf_range(6.5, 8.6)
		var fp := Vector3(ISLAND.x + cos(a) * rr, 0, ISLAND.z + sin(a) * rr)
		if fp.x > -41.0 and absf(fp.z - 210.0) < 5.0:
			continue
		_daffodil(_on(fp.x, fp.z, -0.05), rng.randf_range(0.18, 0.25))
	_recovery("RecoverIsland", Vector3(-46.0, ISLAND.y, 214.5), -PI * 0.5, g)
	# Ducks (out of the main lines) and lily pads.
	for i in 16:
		var p := Vector3(rng.randf_range(-84.0, -30.0), WATER_Y, rng.randf_range(196.0, 232.0))
		if Vector2(p.x, p.z).distance_to(Vector2(ISLAND.x, ISLAND.z)) < 13.0 or absf(p.z - 210.0) < 6.0 and p.x > -42.0:
			continue
		var yaw := rng.randf() * TAU
		var db := Basis(Vector3.UP, yaw)
		var white := rng.randf() < 0.4
		_put("Col", _bxf(p + Vector3(0, 0.2, 0), Vector3(0.9, 0.5, 1.4), db), C_WHT if white else Color(0.5, 0.4, 0.28))
		_put("Col", _bxf(p + db * Vector3(0, 0.75, -0.6), Vector3(0.45, 0.5, 0.45), db), C_WHT if white else Color(0.1, 0.42, 0.22))
		_put("Col", _bxf(p + db * Vector3(0, 0.7, -0.95), Vector3(0.25, 0.12, 0.35), db), C_ORG)
	for i in 40:
		var p := Vector3(rng.randf_range(-86.0, -22.0), WATER_Y + 0.03, rng.randf_range(160.0, 234.0))
		if p.x > -68.0 and p.z > 166.0 and p.z < 202.0:
			continue
		if absf(p.z - 210.0) < 6.0 and p.x > -40.0:
			continue
		var s := rng.randf_range(0.6, 1.3)
		_put("Disc", Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(s, 0.02, s)), p), Color(0.32, 0.55, 0.22))
	# Reeds and stones along the north shore.
	for i in 60:
		var p := _on(rng.randf_range(-86.0, -20.0), rng.randf_range(155.0, 160.0))
		if p.y < WATER_Y - 0.6:
			continue
		_rod("RodCol", p + Vector3.DOWN * 0.3, p + Vector3(rng.randf_range(-0.3, 0.3), rng.randf_range(1.6, 2.8), rng.randf_range(-0.3, 0.3)), 0.06, Color(0.42, 0.55, 0.2))
	# Falling in: back on the nearest dockhead (a splash).
	var top := WATER_Y + 0.25
	for e: Array in [["SplashNorth", 140.0, 197.0, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-60.0, dy + 0.6, 183.0))],
			["SplashSouth", 197.0, 250.0, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-46.0, ISLAND.y + 0.6, 214.5))]]:
		var a := Area3D.new()
		a.name = str(e[0])
		a.set_script(load("res://scripts/drop_reset.gd"))
		var z0: float = e[1]
		var z1: float = e[2]
		a.set("size", Vector3(482.0, 8.0, z1 - z0))
		a.set("kind", "fountain")
		a.set("reset_to", e[3])
		a.position = Vector3(LAKE_X1 - 241.0 - 0.6, top - 4.0, (z0 + z1) * 0.5)
		_own(a, g)


func _tour_boat(c: Vector3, g: Node) -> void:
	var hull := PackedVector3Array([Vector3(-2.6, -1.8, -7.0), Vector3(2.6, -1.8, -7.0), Vector3(-2.4, -1.8, 6.0), Vector3(2.4, -1.8, 6.0),
		Vector3(-3.1, 0.55, -7.5), Vector3(3.1, 0.55, -7.5), Vector3(-3.0, 0.55, 6.5), Vector3(3.0, 0.55, 6.5), Vector3(0, 0.55, 9.5), Vector3(0, -1.2, 8.5)])
	_hull_body("TourBoat", hull, Transform3D(Basis.IDENTITY, c), m_white, g, "wood")
	_put("Plank", _bxf(c + Vector3(0, 0.57, -0.5), Vector3(5.8, 0.04, 13.6)))
	_put("Col", _bxf(c + Vector3(0, -0.1, -0.5), Vector3(6.3, 0.5, 14.4)), Color(0.12, 0.42, 0.62))
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-6.6, -0.5, 5.6]:
			_solid_cyl("CanopyPost", 0.12, 3.4, c + Vector3(sx * 2.7, 2.25, sz), m_white, g)
	_solid_box("Canopy", Vector3(6.2, 0.25, 14.2), Transform3D(Basis.IDENTITY, c + Vector3(0, 4.05, -0.5)), m_canvas, g, "wood")
	(g.get_child(g.get_child_count() - 1).get_node("Mesh") as MeshInstance3D).visible = false
	var tl := c + Vector3(-3.1, 4.2, -7.6)
	_stripes(tl, tl + Vector3(0, 0, 14.2), tl + Vector3(6.2, 0, 14.2), tl + Vector3(6.2, 0, 0), 8, C_YEL, C_WHT)
	_valance(c + Vector3(3.1, 4.15, -7.6), c + Vector3(3.1, 4.15, 6.6), 0.6, C_YEL, C_WHT)
	_stunt_rail("BoatCanopyRail", "boat_canopy", "BOAT CANOPY", [c + Vector3(3.05, 4.3, -7.2), c + Vector3(3.05, 4.3, 6.2)], g, INF, false, m_chrome, 0.1)
	for i in 6:
		_put("Col", _bxf(c + Vector3(-1.0 + (i % 2) * 2.0, 1.1, -5.0 + (i / 2) * 3.5), Vector3(1.6, 1.0, 1.0)), C_RED)
	for i in 3:
		_rod("RodWood", c + Vector3(3.2, 0.4, -5.0 + i * 5.0), Vector3(-18.0, 0.7, c.z - 5.0 + i * 5.0), 0.05)


func _swan(p: Vector3, yaw: float, g: Node) -> void:
	var b := Basis(Vector3.UP, yaw)
	var pts := PackedVector3Array([Vector3(-1.6, -0.6, -2.4), Vector3(1.6, -0.6, -2.4), Vector3(-1.6, -0.6, 2.2), Vector3(1.6, -0.6, 2.2),
		Vector3(-1.9, 1.2, -2.6), Vector3(1.9, 1.2, -2.6), Vector3(-1.9, 1.2, 2.6), Vector3(1.9, 1.2, 2.6), Vector3(0, 2.4, 2.8)])
	_hull_body("SwanBoat", pts, Transform3D(b, p), m_white, g, "wood")
	_put("White", _bxf(p + b * Vector3(0, 2.6, -2.2), Vector3(0.7, 3.0, 0.7), b * Basis(Vector3.RIGHT, -0.25)))
	_put("White", _bxf(p + b * Vector3(0, 4.0, -2.8), Vector3(0.8, 0.8, 1.4), b))
	_put("Col", _bxf(p + b * Vector3(0, 3.9, -3.6), Vector3(0.35, 0.3, 0.6), b), C_ORG)
	_put("Col", _bxf(p + b * Vector3(0, 1.25, 0.4), Vector3(2.6, 0.3, 2.2), b), C_PINK)


func _bridge(g: Node) -> void:
	var x0 := LAKE_X1
	var x1 := -40.5
	var zc := 210.0
	var w := 8.0
	var rise := 2.6
	var n := 20
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var deck: Array = []
	for i in n + 1:
		var t := float(i) / n
		var x := lerpf(x0 + 1.0, x1 - 1.0, t)
		var ground := maxf(_H(x, zc), LOW_Y)
		var y := lerpf(_H(x0 + 1.0, zc), maxf(_H(x1 - 1.0, zc), ISLAND.y), t) + 0.08 + rise * sin(PI * t)
		y = maxf(y, ground + 0.08)
		deck.append(Vector3(x, y, zc))
	for i in n:
		var a: Vector3 = deck[i]
		var b: Vector3 = deck[i + 1]
		var quad := [a + Vector3(0, 0, -w * 0.5), b + Vector3(0, 0, -w * 0.5), b + Vector3(0, 0, w * 0.5), a + Vector3(0, 0, w * 0.5)]
		var nrm: Vector3 = ((quad[1] as Vector3) - (quad[0] as Vector3)).cross((quad[3] as Vector3) - (quad[0] as Vector3)).normalized()
		if nrm.y < 0.0:
			nrm = -nrm
		for tri: Array in [[quad[0], quad[3], quad[1]], [quad[1], quad[3], quad[2]]]:
			for v: Vector3 in tri:
				st.set_normal(nrm)
				st.set_uv(Vector2(v.x, v.z) * 0.3)
				st.add_vertex(v)
				# (Its collision's two ends just under the ground they
				# meet: they stood 8 cm proud, a lip, Oct 11.)
				var cv := v
				if (i == 0 and v.x == a.x) or (i == n - 1 and v.x == b.x):
					cv.y = minf(v.y, _seam_y(Vector3(v.x, v.y, zc - w * 0.5), [Vector3(v.x, v.y, zc + w * 0.5)]))
				faces.append(cv)
		# The arch's faces (down to the water, an arch cut under the middle).
		var ta := float(i) / n
		var tb := float(i + 1) / n
		var ua := WATER_Y + 2.2 * sin(PI * ta) - 0.6
		var ub := WATER_Y + 2.2 * sin(PI * tb) - 0.6
		for zf: float in [zc - w * 0.5, zc + w * 0.5]:
			var p0 := Vector3(a.x, a.y, zf)
			var p1 := Vector3(b.x, b.y, zf)
			var q0 := Vector3(a.x, minf(ua, a.y - 0.6), zf)
			var q1 := Vector3(b.x, minf(ub, b.y - 0.6), zf)
			var fn := Vector3(0, 0, -1) if zf < zc else Vector3(0, 0, 1)
			for v: Vector3 in [p0, p1, q1, p0, q1, q0]:
				st.set_normal(fn)
				st.set_uv(Vector2(v.x, v.y) * 0.3)
				st.add_vertex(v)
		var bot := [Vector3(a.x, minf(ua, a.y - 0.6), zc - w * 0.5), Vector3(b.x, minf(ub, b.y - 0.6), zc - w * 0.5), Vector3(b.x, minf(ub, b.y - 0.6), zc + w * 0.5), Vector3(a.x, minf(ua, a.y - 0.6), zc + w * 0.5)]
		for v: Vector3 in [bot[0], bot[2], bot[1], bot[0], bot[3], bot[2]]:
			st.set_normal(Vector3.DOWN)
			st.set_uv(Vector2(v.x, v.z) * 0.3)
			st.add_vertex(v)
	_mesh_body("StoneBridge", st.commit(), faces, m_castle, g, "concrete")
	# Parapets (solid), their tops rails.
	for s: float in [-1.0, 1.0]:
		var zp := zc + s * (w * 0.5 - 0.35)
		var top: Array = []
		for i in n:
			var a: Vector3 = deck[i]
			var b: Vector3 = deck[i + 1]
			var d := b - a
			_solid_box("BridgeParapet", Vector3(0.7, 0.95, d.length() + 0.05), Transform3D(Basis.looking_at(d.normalized(), Vector3.UP), (a + b) * 0.5 + Vector3(0, 0.45, zp - zc)), m_castle, g)
		for i in n + 1:
			var a: Vector3 = deck[i]
			top.append(Vector3(a.x, a.y + 1.05, zp))
		_stunt_rail("BridgeParapet%s" % ("S" if s > 0 else "N"), "bridge_parapet_" + ("s" if s > 0 else "n"), "BRIDGE PARAPET", top, g, INF, false, m_castle, 0.1)


# ================================================================ the lower park
func _lower_park(g0: Node) -> void:
	var g := _group("LowerPark", g0)
	var f := FOUNT
	var f0 := Vector3(f.x, 0, f.z)
	# The dry fountain: a paved plaza, the basin (tiled, dry), its rim (a
	# round rail, C on it), the tiered centre.
	_disc("FountainPlaza", f0, 0.0, 15.0, LOW_Y + 0.05, m_pavers, g, "concrete", 48, 0.6, LOW_Y)
	_disc("Basin", f0, 0.0, 9.6, LOW_Y + 0.2, m_tile, g, "tile", 40, 0.4)
	var n := 32
	for i in n:
		var a0 := TAU * float(i) / n
		var a1 := TAU * float(i + 1) / n
		var p0 := f0 + Vector3(cos(a0), 0, sin(a0)) * 10.0
		var p1 := f0 + Vector3(cos(a1), 0, sin(a1)) * 10.0
		var d := p1 - p0
		_solid_box("FountainRim", Vector3(1.0, 1.2, d.length() + 0.2), Transform3D(Basis.looking_at(d.normalized(), Vector3.UP), (p0 + p1) * 0.5 + Vector3.UP * (LOW_Y + 0.45)), m_granite, g)
	_stunt_rail("FountainRim", "fountain_rim", "FOUNTAIN RIM", _ring_pts(Vector3(f.x, 0, f.z), 10.0, LOW_Y + 1.18, 40), g, INF, false, m_granite, 0.12)
	_solid_cyl("FountainBase", 2.4, 1.6, f0 + Vector3(0, LOW_Y + 0.9, 0), m_granite, g)
	_solid_cyl("FountainColumn", 0.7, 3.0, f0 + Vector3(0, LOW_Y + 3.0, 0), m_granite, g)
	_own(_mi("Bowl", _cyl(1.2, 0.8, 3.0, 20), m_granite, Transform3D(Basis.IDENTITY, f0 + Vector3(0, LOW_Y + 4.6, 0))), g)
	_own(_mi("Bowl2", _cyl(0.6, 0.6, 1.6, 16), m_granite, Transform3D(Basis.IDENTITY, f0 + Vector3(0, LOW_Y + 6.4, 0))), g)
	_put("Ball", _bxf(f0 + Vector3(0, LOW_Y + 7.3, 0), Vector3.ONE * 0.9), Color(0.72, 0.7, 0.66))
	_put("Ball", _bxf(f0 + Vector3(0, LOW_Y + 5.8, 0), Vector3.ONE * 1.1), Color(0.72, 0.7, 0.66))
	_solid_cyl("FountainUpper", 1.2, 3.0, f0 + Vector3(0, LOW_Y + 5.6, 0), m_granite, g)
	(g.get_child(g.get_child_count() - 1).get_node("Mesh") as MeshInstance3D).visible = false
	for i in 14:
		var a := rng.randf() * TAU
		var rr := rng.randf_range(3.5, 8.5)
		_put("Col", _bxf(f0 + Vector3(cos(a) * rr, LOW_Y + 0.22, sin(a) * rr), Vector3(0.5, 0.03, 0.35), Basis(Vector3.UP, rng.randf() * TAU)), Color(0.75, 0.6, 0.3))
	# The bandstand.
	_bandstand(g)
	# Picnic blankets, balloons, lamps, trees round the lawn.
	for e: Array in [[48.0, 166.0, 0.4, C_RED], [10.0, 170.0, -0.3, C_SKY], [74.0, 200.0, 0.9, C_YEL], [2.0, 206.0, 0.2, C_MINT]]:
		var bx: float = e[0]
		var bz: float = e[1]
		var bb := Basis(Vector3.UP, float(e[2]))
		var col: Color = e[3]
		for k in 4:
			for j in 4:
				_put("Col", _bxf(_on(bx, bz) + bb * Vector3(-2.25 + k * 1.5, 0.05, -2.25 + j * 1.5), Vector3(1.5, 0.04, 1.5), bb), col if (k + j) % 2 == 0 else C_WHT)
		_put("Plank", _bxf(_on(bx, bz) + bb * Vector3(1.0, 0.5, 0.6), Vector3(1.4, 1.0, 1.0), bb))
	_balloons(_on(34, 176), g, 8)
	_balloons(_on(80, 172), g, 6)
	for p: Vector2 in [Vector2(2, 172), Vector2(36, 166), Vector2(80, 196), Vector2(2, 200)]:
		_lamp(p.x, p.y, g)
	for i in 14:
		var p := Vector2(rng.randf_range(80.0, 84.0), rng.randf_range(150.0, 230.0))
		if absf(p.y - 186.0) < 12.0:
			continue
		_tree(p.x, p.y, rng.randf_range(10.0, 15.0), true)
	_recovery("RecoverStage", _on(40, 190, 0.05), PI, g)


func _bandstand(g: Node) -> void:
	var c := BAND
	var top := LOW_Y + 1.6
	var r := 9.0
	var ring_top: Array = []
	var ring_bot: Array = []
	for i in 8:
		var a := TAU * (float(i) + 0.5) / 8.0
		ring_top.append(Vector3(c.x + cos(a) * r, top, c.z + sin(a) * r))
		ring_bot.append(Vector3(c.x + cos(a) * r, LOW_Y - 0.4, c.z + sin(a) * r))
	_hull_body("BandDeck", PackedVector3Array(ring_top + ring_bot), Transform3D.IDENTITY, m_white_wood, g, "wood")
	_disc("BandFloor", Vector3(c.x, 0, c.z), 0.0, r * 0.9, top + 0.02, m_wood, g, "wood", 8, 0.1, top)
	var ap := r * cos(PI / 8.0)
	_ramp("BandRampN", Vector3(c.x, LOW_Y, c.z - ap - 6.0), PI, 6.0, 7.0, top, m_white_wood, g, 0.0, "wood")
	_ramp("BandRampS", Vector3(c.x, LOW_Y, c.z + ap + 6.0), 0.0, 6.0, 7.0, top, m_white_wood, g, 0.0, "wood")
	# Posts, the low railing on the six sides without ramps, the roof.
	var eave := top + 5.8
	for i in 8:
		var p: Vector3 = ring_top[i]
		var q := Vector3(c.x, 0, c.z) + (Vector3(p.x, 0, p.z) - Vector3(c.x, 0, c.z)) * 0.94
		_solid_cyl("BandPost", 0.3, eave - top, Vector3(q.x, (top + eave) * 0.5, q.z), m_white_wood, g)
		var p1: Vector3 = ring_top[(i + 1) % 8]
		var mid := (p + p1) * 0.5
		var facing_ns := absf(mid.x - c.x) < 2.0
		if not facing_ns:
			var d := p1 - p
			_solid_box("BandRail", Vector3(0.25, 1.0, d.length() * 0.92), Transform3D(Basis.looking_at(d.normalized(), Vector3.UP), (p + p1) * 0.5 * 0.94 + Vector3(c.x, 0, c.z) * 0.06 + Vector3.UP * 0.5), m_white_wood, g, "wood")
	var roof: Array = []
	for i in 8:
		var a := TAU * (float(i) + 0.5) / 8.0
		roof.append(Vector3(c.x + cos(a) * (r + 1.2), eave, c.z + sin(a) * (r + 1.2)))
	var apex := Vector3(c.x, eave + 4.4, c.z)
	var under: Array = []
	for p: Vector3 in roof:
		under.append(p + Vector3.DOWN * 0.4)
	var rb := _hull_body("BandRoof", PackedVector3Array(roof + under + [apex]), Transform3D.IDENTITY, m_canvas, g, "wood")
	(rb.get_node("Mesh") as MeshInstance3D).visible = false
	_fan(apex, roof, 2, Color(0.2, 0.5, 0.3), C_WHT)
	for i in 8:
		_valance(roof[i], roof[(i + 1) % 8], 0.6, C_WHT, C_YEL)
		_edge(roof[i] + Vector3.UP * 0.05, roof[(i + 1) % 8] + Vector3.UP * 0.05, Transform3D.IDENTITY, "BANDSTAND ROOF", g)
	_put("Col", _bxf(apex + Vector3.UP * 0.8, Vector3(1.6, 1.6, 1.6)), C_WHT)
	_put("Ball", _bxf(apex + Vector3.UP * 2.0, Vector3.ONE * 0.8), C_YEL)
	for i in 8:
		_bunting(roof[i] + Vector3.DOWN * 0.5, roof[(i + 3) % 8] + Vector3.DOWN * 0.5, 0.8, [C_YEL, C_WHT, C_MINT]) if i % 4 == 0 else null


# ================================================================ the stage
func _stage(g0: Node) -> void:
	var g := _group("Stage", g0)
	var x0 := 16.0
	var x1 := 64.0
	var z0 := 208.0
	var z1 := 234.0
	var y := STAGE_Y
	var floor_y := LOW_Y
	_bx("StageDeck", x0, x1, y - 0.6, y, z0, z1, m_wood, g, "wood")
	# The skirts round the crawl space (openings: two at the front, one at
	# the back) and its pillars.
	var skirt := _mat(Color(0.2, 0.22, 0.3), 0.7)
	for e: Array in [[x0, 18.0], [26.0, 32.0], [48.0, 54.0], [62.0, x1]]:
		_bx("SkirtFront", e[0], e[1], floor_y - 0.3, y - 0.6, z0, z0 + 0.5, skirt, g)
	for e: Array in [[x0, 36.0], [44.0, x1]]:
		_bx("SkirtBack", e[0], e[1], floor_y - 0.3, y - 0.6, z1 - 0.5, z1, skirt, g)
	_bx("SkirtW", x0, x0 + 0.5, floor_y - 0.3, y - 0.6, z0, z1, skirt, g)
	_bx("SkirtE", x1 - 0.5, x1, floor_y - 0.3, y - 0.6, z0, z1, skirt, g)
	for p: Vector2 in [Vector2(24, 216), Vector2(24, 226), Vector2(32, 221), Vector2(48, 221), Vector2(56, 216), Vector2(56, 226)]:
		_solid_cyl("StagePillar", 0.45, y - 0.6 - floor_y + 0.3, Vector3(p.x, (floor_y - 0.3 + y - 0.6) * 0.5, p.y), m_steel, g)
	for k in 5:
		_put("Lamp", _bxf(Vector3(22.0 + k * 9.0, y - 0.66, 221.0), Vector3(2.0, 0.1, 0.5)))
	_light("UnderStage", Vector3(40, 2.8, 221), Color(1.0, 0.82, 0.6), 1.3, 18.0, g)
	for e: Array in [[22.0, z0 - 0.02], [58.0, z0 - 0.02]]:
		_label("CRAWL", Vector3(e[0], y - 1.0, e[1]), Vector3(0, 0, -1), 60, Color(1.0, 0.9, 0.4), g)
	_flush_box(_floor("CrawlFloor", Rect2(x0 + 0.5, z0 + 0.5, x1 - x0 - 1.0, z1 - z0 - 1.0), floor_y + 0.04, _blocks(Color(0.42, 0.4, 0.38), Color(0.36, 0.35, 0.33), Color(0.26, 0.25, 0.24), Vector2(3.0, 3.0), 0.04), g, "concrete", 0.4), floor_y)
	# The front quarter pipe up onto the stage, its lip.
	var qpr := (y - floor_y) / (1.0 - cos(deg_to_rad(62.0)))
	var qp := _quarter_pipe("StageQP", Vector3(40, floor_y, z0 - 0.6 - qpr * sin(deg_to_rad(62.0))), PI, qpr, 16.0, _mat(Color(0.95, 0.82, 0.25), 0.5), g, 62.0, 0.6, "wood")
	_lip("StageLip", "stage_lip", "STAGE LIP", qp[1], qp[2], qp[3], g)
	# Steps (a ramp) up the west end.
	_ramp("StageRampW", Vector3(1.0, floor_y, 222.0), -PI * 0.5, 15.0, 16.0, y, m_wood, g, 0.0, "wood")
	# The speaker stacks at the front corners (stepped, their top edges grind).
	for sx: float in [10.0, 64.0]:
		var tiers := [[6.0, 0.0], [5.0, 3.0], [4.0, 6.0]]
		for tr: Array in tiers:
			var w: float = tr[0]
			var y0: float = floor_y + float(tr[1])
			var cx := sx + 3.0
			var sb := _bx("Speaker", cx - w * 0.5, cx + w * 0.5, y0 - 0.3, y0 + 3.0, 211.0 - w * 0.5, 211.0 + w * 0.5, m_dark, g, "metal")
			sb.name = "Speaker"
			for s: float in [-1.0, 1.0]:
				_edge(Vector3(cx - w * 0.5, y0 + 3.0, 211.0 + s * w * 0.5), Vector3(cx + w * 0.5, y0 + 3.0, 211.0 + s * w * 0.5), Transform3D.IDENTITY, "SPEAKER STACK", g)
			for j in 2:
				_put("Disc", Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(w * 0.22, 0.05, w * 0.22)), Vector3(cx - w * 0.22 + j * w * 0.44, y0 + 1.5, 211.0 - w * 0.5 - 0.03)), Color(0.25, 0.25, 0.27))
	_ramp("SpeakerKicker", Vector3(3.0, floor_y, 211.0), -PI * 0.5, 7.0, 6.0, floor_y + 3.0, m_hay, g, 0.0, "sand")
	# The roof on its posts: front rail and back rail; the truss, lights,
	# the banner; the backdrop.
	var ry := 15.0
	for p: Vector2 in [Vector2(15.4, 210.4), Vector2(64.6, 210.4), Vector2(15.4, 235.6), Vector2(64.6, 235.6), Vector2(40.0, 235.6)]:
		_solid_cyl("RoofPost", 0.45, ry - floor_y + 0.3, Vector3(p.x, (floor_y - 0.3 + ry) * 0.5, p.y), m_steel, g)
	_bx("StageRoof", 14.8, 65.2, ry, ry + 0.8, 210.0, 236.2, _mat(Color(0.25, 0.27, 0.32), 0.6, 0.3), g, "metal")
	_vb("Yellow", 14.8, 65.2, ry + 0.8, ry + 0.84, 210.0, 236.2)
	_stunt_rail("StageRoofRail", "stage_roof", "STAGE ROOF RAIL", [Vector3(15.4, ry + 1.0, 210.4), Vector3(64.6, ry + 1.0, 210.4)], g, INF, false, m_chrome, 0.13)
	_stunt_rail("StageRoofBack", "stage_roof_back", "STAGE ROOF RAIL", [Vector3(15.4, ry + 1.0, 235.8), Vector3(64.6, ry + 1.0, 235.8)], g, INF, false, m_chrome, 0.13)
	for x: float in [15.4, 25.0, 35.0, 45.0, 55.0, 64.6]:
		_rod("RodSteel", Vector3(x, ry + 0.8, 210.4), Vector3(x, ry + 1.0, 210.4), 0.06)
		_rod("RodSteel", Vector3(x, ry + 0.8, 235.8), Vector3(x, ry + 1.0, 235.8), 0.06)
	_vb("Iron", 15.0, 65.0, ry - 1.4, ry, 210.2, 211.0)
	for k in 10:
		_put("Lamp", _bxf(Vector3(19.0 + k * 4.6, ry - 1.7, 210.8), Vector3(0.7, 0.6, 0.7)))
	_label("DAFFODIL FESTIVAL", Vector3(40, ry - 0.7, 210.15), Vector3(0, 0, -1), 160, Color(1.0, 0.86, 0.2), g)
	for sx: float in [18.0, 62.0]:
		_bx("LineArray", sx - 1.0, sx + 1.0, ry - 6.0, ry - 1.4, 211.0, 213.0, m_dark, g, "metal")
	var bd := _bx("Backdrop", x0 + 0.5, x1 - 0.5, y, ry, 232.6, 233.4, m_canvas, g, "wood")
	(bd.get_node("Mesh") as MeshInstance3D).visible = false
	_stripes(Vector3(x0 + 0.5, y, 232.55), Vector3(x1 - 0.5, y, 232.55), Vector3(x1 - 0.5, ry, 232.55), Vector3(x0 + 0.5, ry, 232.55), 16, C_YEL, C_WHT)
	_stripes(Vector3(x0 + 0.5, y, 233.45), Vector3(x1 - 0.5, y, 233.45), Vector3(x1 - 0.5, ry, 233.45), Vector3(x0 + 0.5, ry, 233.45), 16, C_WHT, C_YEL)
	_label("BACKSTAGE", Vector3(40, y + 6.0, 233.5), Vector3(0, 0, 1), 140, Color(0.2, 0.32, 0.12), g)
	for k in 5:
		_put("Col", _bxf(Vector3(24.0 + k * 8.0, y + 1.0, 230.0), Vector3(1.6, 2.0, 1.6)), [C_RED, C_SKY, C_YEL, C_MINT, C_PINK][k])
	# The lighting-truss ramp from the parking up to the roof's east end.
	_ramp("TrussRamp", Vector3(78.0, floor_y, 252.0), 0.0, 36.0, 7.0, ry + 0.8, m_steel, g, 0.0, "metal", true, false)
	_bx("TrussDeck", 65.0, 81.5, ry, ry + 0.8, 210.0, 216.0, m_steel, g, "metal")
	# Side rails along the ramp's outer (east) side and the deck's east and
	# north edges (the fence is close by on that side).
	_bx("TrussGuardE", 81.5, 82.0, ry + 0.8, ry + 1.9, 210.0, 216.0, m_steel, g, "metal")
	_bx("TrussGuardN", 66.0, 82.0, ry + 0.8, ry + 1.9, 209.6, 210.0, m_steel, g, "metal")
	var zz0 := 252.0
	while zz0 > 216.01:
		var zz1 := maxf(zz0 - 6.0, 216.0)
		var a0 := Vector3(81.75, floor_y + (ry + 0.8 - floor_y) * (252.0 - zz0) / 36.0, zz0)
		var a1 := Vector3(81.75, floor_y + (ry + 0.8 - floor_y) * (252.0 - zz1) / 36.0, zz1)
		var dd := a1 - a0
		_solid_box("TrussGuard", Vector3(0.5, 1.1, dd.length() + 0.05), Transform3D(Basis.looking_at(dd.normalized(), Vector3.UP), (a0 + a1) * 0.5 + Vector3.UP * 0.55), m_steel, g, "metal")
		zz0 = zz1
	_stunt_rail("TrussRail", "truss_rail", "TRUSS RAIL", [Vector3(74.3, floor_y + 1.1, 251.0), Vector3(74.3, ry + 1.9, 217.0)], g, INF, false, m_steel, 0.1)
	for t: float in [0.0, 0.25, 0.5, 0.75, 1.0]:
		var p := Vector3(74.3, floor_y + 1.1, 251.0).lerp(Vector3(74.3, ry + 1.9, 217.0), t)
		_rod("RodSteel", p, p + Vector3.DOWN * 1.1, 0.07)
	for k in 9:
		var zz := 250.0 - k * 4.0
		var yy := floor_y + (ry + 0.8 - floor_y) * (252.0 - zz) / 36.0
		_vb("Yellow", 74.6, 81.4, yy, yy + 0.05, zz - 0.15, zz + 0.15)
	_sfx_loop("StageMusic", "res://assets/sfx/stage_tune_loop.wav", Vector3(40, y + 4.0, 222), -12.0, 24.0, g)


# ================================================================ the parking
func _parking(g0: Node) -> void:
	var g := _group("Parking", g0)
	var y := LOW_Y + 0.03
	_flush_box(_floor("ParkingLot", Rect2(-86, 238, 172, SZ - 238 + 2.0), y, m_asphalt, g, "asphalt"), LOW_Y)
	# The lakeside wall (its top a rail) between the lake and the lot.
	_bx("LakesideWall", -86.0, LAKE_X1 - 0.2, LOW_Y - 0.5, LOW_Y + 1.1, 236.4, 237.4, m_granite, g)
	_stunt_rail("LakesideWallRail", "lakeside_wall", "LAKESIDE WALL", [Vector3(-84.0, LOW_Y + 1.2, 236.9), Vector3(LAKE_X1 - 1.0, LOW_Y + 1.2, 236.9)], g, INF, false, m_granite, 0.1)
	# The shuttle loop lane (painted) round the parked buses.
	var loop := [Vector2(-60, 245), Vector2(84, 245), Vector2(84, 266), Vector2(-60, 266)]
	for i in 3:
		var a: Vector2 = loop[i]
		var b: Vector2 = loop[i + 1]
		var d := b - a
		var k := int(d.length() / 4.0)
		for j in k:
			var p := a.lerp(b, (float(j) + 0.5) / k)
			if j % 2 == 0:
				_put("YellowLine", _bxf(Vector3(p.x, y + 0.02, p.y), Vector3(0.4, 0.03, 2.2), Basis(Vector3.UP, _yaw_of(Vector3(d.x, 0, d.y)))))
	for e: Array in [[Vector2(-20, 266), -PI * 0.5], [Vector2(30, 266), -PI * 0.5], [Vector2(84, 255), 0.0], [Vector2(40, 245), PI * 0.5]]:
		var p: Vector2 = e[0]
		var bb := Basis(Vector3.UP, float(e[1]) + PI * 0.5)
		_put("Line", _bxf(Vector3(p.x, y + 0.02, p.y) + bb * Vector3(0, 0, 0.8), Vector3(0.5, 0.03, 2.6), bb))
		_put("Line", _bxf(Vector3(p.x, y + 0.02, p.y) + bb * Vector3(0.6, 0, -0.6), Vector3(0.45, 0.03, 1.6), bb * Basis(Vector3.UP, 0.7)))
		_put("Line", _bxf(Vector3(p.x, y + 0.02, p.y) + bb * Vector3(-0.6, 0, -0.6), Vector3(0.45, 0.03, 1.6), bb * Basis(Vector3.UP, -0.7)))
	_label("SHUTTLE LOOP", Vector3(10, y + 0.05, 268.5), Vector3(0, 1, 0), 140, Color(1.0, 0.85, 0.2), g)
	# The parked shuttle buses (roof racks, T on the middle one) and the
	# ramp up onto the first.
	for i in 3:
		_shuttle_bus(i, Vector3(2.0 + i * 28.0, LOW_Y, 255.0), g)
	_ramp("BusRamp", Vector3(-28.0, LOW_Y, 255.0), -PI * 0.5, 18.0, 6.0, LOW_Y + 7.3, m_steel, g, 0.0, "metal")
	# Parked cars in the bays along the south edge.
	var cols := [C_RED, C_SKY, C_WHT, C_MINT, Color(0.3, 0.3, 0.34), C_YEL]
	for i in 6:
		var x := -30.0 + i * 16.0
		_parked_car("ParkedCar", Vector3(x, LOW_Y, 272.0), 0.0, cols[i], g)
		for s: float in [-1.0, 1.0]:
			_vb("Line", x + s * 4.0 - 0.15, x + s * 4.0 + 0.15, y, y + 0.03, 268.5, 275.5)
	_recovery("RecoverParking", Vector3(-44.0, y + 0.03, 250.0), PI * 0.5, g)


func _shuttle_bus(i: int, c: Vector3, g: Node) -> void:
	var l := 22.0
	var w := 6.0
	var h := 7.0
	var body := _mat(Color(0.97, 0.96, 0.92), 0.4, 0.15)
	_solid_box("ShuttleBus%d" % i, Vector3(l, h, w), Transform3D(Basis.IDENTITY, c + Vector3(0, h * 0.5 - 0.1, 0)), body, g, "metal")
	for s: float in [-1.0, 1.0]:
		_put("Yellow", _bxf(c + Vector3(0, 2.0, s * (w * 0.5 + 0.02)), Vector3(l + 0.02, 0.7, 0.05)))
		_put("Col", _bxf(c + Vector3(-0.5, 4.4, s * (w * 0.5 + 0.03)), Vector3(l - 4.0, 1.8, 0.05)), Color(0.18, 0.26, 0.34))
		for x: float in [-7.0, 7.0]:
			_put("Wheel", Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1.15, 0.6, 1.15)), c + Vector3(x, 1.1, s * (w * 0.5 - 0.1))))
	_put("Glass", _bxf(c + Vector3(l * 0.5 + 0.02, 4.2, 0), Vector3(0.05, 2.6, w - 0.8)))
	_put("WinLit", _bxf(c + Vector3(l * 0.5 + 0.03, 6.3, 0), Vector3(0.05, 0.7, w - 1.6)))
	_label("SHUTTLE", c + Vector3(l * 0.5 + 0.08, 6.3, 0), Vector3(1, 0, 0), 60, Color(1.0, 0.75, 0.2), g)
	_label("FESTIVAL SHUTTLE", c + Vector3(0, 2.0, -w * 0.5 - 0.06), Vector3(0, 0, -1), 90, Color(0.15, 0.4, 0.2), g)
	var xf := Transform3D(Basis.IDENTITY, c)
	for s: float in [-1.0, 1.0]:
		_edge(Vector3(-l * 0.5 + 0.3, h, s * w * 0.5), Vector3(l * 0.5 - 0.3, h, s * w * 0.5), xf, "BUS ROOF", g)
	var a := c + Vector3(-l * 0.5 + 1.5, h + 0.75, 0)
	var e := c + Vector3(l * 0.5 - 1.5, h + 0.75, 0)
	_stunt_rail("BusRack%d" % i, "bus_rack_%d" % i, "SHUTTLE ROOF RACK", [a, e], g, INF, false, m_chrome, 0.11)
	for t: float in [0.0, 0.33, 0.66, 1.0]:
		var p := a.lerp(e, t)
		_rod("RodSteel", p, p + Vector3.DOWN * 0.75, 0.07)


## A parked car (toy scale: 10 x 4.4, cabin roof 3.8), solid.
func _parked_car(nm: String, c: Vector3, yaw: float, col: Color, parent: Node) -> void:
	var b := Basis(Vector3.UP, yaw)
	var body := _mat(col, 0.35, 0.3)
	var sb := StaticBody3D.new()
	sb.name = nm
	sb.transform = Transform3D(b, c)
	sb.set_meta("surface", "metal")
	_own(sb, parent)
	for part: Array in [[Vector3(0, 1.45, 0), Vector3(4.4, 1.9, 10.0)], [Vector3(0, 3.1, 0.6), Vector3(3.9, 1.4, 5.6)]]:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = part[1]
		cs.shape = bs
		cs.position = part[0]
		sb.add_child(cs)
		cs.owner = _root
		var mi := _mi("Body", _box(part[1]), body, Transform3D(Basis.IDENTITY, part[0]))
		sb.add_child(mi)
		mi.owner = _root
	for s: float in [-1.0, 1.0]:
		_put("Glass", _bxf(c + b * Vector3(s * 1.97, 3.1, 0.6), Vector3(0.05, 1.0, 4.8), b))
		for zz: float in [-3.2, 3.2]:
			_put("Wheel", Transform3D(b * Basis(Vector3.FORWARD, PI * 0.5) * Basis.from_scale(Vector3(0.95, 0.6, 0.95)), c + b * Vector3(s * 2.0, 0.95, zz)))


## The shuttle stop at the end of the loop: drive in, ride back up to the
## Castle Craig deck (three seconds, the clock running).
func _shuttle_stop(g0: Node) -> void:
	var g := _group("ShuttleStop", g0)
	var y := LOW_Y + 0.03
	var x0 := -85.0
	var x1 := -66.0
	var z0 := 248.0
	var z1 := 264.0
	_bx("StopBack", x0, x0 + 0.6, y - 0.3, y + 6.5, z0, z1, m_white_wood, g, "wood")
	for zz: float in [z0, z1]:
		_bx("StopSide", x0, x0 + 8.0, y - 0.3, y + 6.5, zz - 0.3, zz + 0.3, m_glass, g, "glass")
	for zz: float in [z0, z1]:
		_solid_cyl("StopPost", 0.25, 7.0, Vector3(x1, y + 3.5, zz), m_iron, g)
	_bx("StopRoof", x0 - 0.5, x1 + 0.8, y + 7.0, y + 7.6, z0 - 0.8, z1 + 0.8, _mat(Color(0.15, 0.42, 0.24), 0.5), g)
	_vb("Yellow", x0 - 0.5, x1 + 0.8, y + 7.6, y + 8.0, z0 - 0.8, z1 + 0.8)
	_bx("StopSign", x1 - 0.2, x1 + 0.2, y + 8.0, y + 11.0, z0 + 1.0, z1 - 1.0, _mat(Color(0.15, 0.42, 0.24), 0.5), g)
	_label("SHUTTLE TO", Vector3(x1 + 0.25, y + 10.2, (z0 + z1) * 0.5), Vector3(1, 0, 0), 110, Color(1, 1, 1), g)
	_label("CASTLE CRAIG", Vector3(x1 + 0.25, y + 8.9, (z0 + z1) * 0.5), Vector3(1, 0, 0), 150, Color(1.0, 0.85, 0.2), g)
	_put("Lamp", _bxf(Vector3(x1 + 0.22, y + 11.15, (z0 + z1) * 0.5), Vector3(0.1, 0.25, z1 - z0 - 2.0)))
	for k in 6:
		_vb("YellowLine", x0 + 1.0 + k * 3.0, x0 + 2.2 + k * 3.0, y, y + 0.03, z0 + 1.0, z1 - 1.0)
	# The bus at the stop (looks), the trigger in front of the back wall.
	var a := Area3D.new()
	a.name = "ShuttleReturn"
	a.set_script(load("res://scripts/stunt/daffodil_shuttle.gd"))
	a.set("size", Vector3(9.0, 6.0, z1 - z0 - 1.2))
	a.set("ride_seconds", 3.0)
	a.set("exit", _start_xf)
	a.position = Vector3(x0 + 5.6, y, (z0 + z1) * 0.5)
	_own(a, g)
	_label("RETURN SHUTTLE", Vector3(x1 + 6.0, y + 0.06, (z0 + z1) * 0.5), Vector3(0, 1, 0), 110, Color(1.0, 0.85, 0.2), g)


# ================================================================ boundary
func _boundary(g0: Node) -> void:
	var g := _terrain_group(g0)
	for seg: Array in [[Vector2(-BX, NZ), Vector2(-BX, 162.0)], [Vector2(-BX, 232.0), Vector2(-BX, SZ)], [Vector2(-BX, SZ), Vector2(BX, SZ)], [Vector2(BX, SZ), Vector2(BX, NZ)]]:
		_park_fence(seg[0], seg[1], g)


## The festival's perimeter fence along the ground: white posts and rails,
## yellow banner cloth, solid (3.2 tall).
func _park_fence(a: Vector2, b: Vector2, g: Node) -> void:
	var pts := _line2(a, b, 6.0)
	var body := StaticBody3D.new()
	body.name = "Fence"
	body.set_meta("surface", "wood")
	_own(body, g)
	for i in pts.size() - 1:
		var p0: Vector2 = pts[i]
		var p1: Vector2 = pts[i + 1]
		var q0 := _on(p0.x, p0.y)
		var q1 := _on(p1.x, p1.y)
		var lo := minf(q0.y, q1.y)
		if lo < WATER_Y - 1.0:
			q0.y = maxf(q0.y, WATER_Y - 1.0)
			q1.y = maxf(q1.y, WATER_Y - 1.0)
		var d := q1 - q0
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(0.3, 3.4, d.length() + 0.05)
		cs.shape = bs
		cs.transform = Transform3D(Basis.looking_at(d.normalized(), Vector3.UP), (q0 + q1) * 0.5 + Vector3.UP * 1.5)
		body.add_child(cs)
		cs.owner = _root
		_rod("RodWhite", q0 + Vector3.DOWN * 0.3, q0 + Vector3.UP * 3.2, 0.16)
		for yy: float in [0.6, 1.8, 3.0]:
			_rod("RodWhite", q0 + Vector3.UP * yy, q1 + Vector3.UP * yy, 0.08)
		if i % 2 == 0:
			var bas := Basis.looking_at(d.normalized(), Vector3.UP)
			_put("Col", _bxf((q0 + q1) * 0.5 + Vector3.UP * 1.2, Vector3(0.05, 1.1, d.length() - 0.6), bas), C_YEL if i % 4 == 0 else C_MINT)


# ================================================================ far away
func _far(g0: Node) -> void:
	var g := _group("Far", g0)
	# Woods round the park (looks only).
	for i in 420:
		var x := rng.randf_range(-168.0, 168.0)
		var z := rng.randf_range(-370.0, 350.0)
		if absf(x) < 94.0 and z > NZ - 8.0 and z < SZ + 8.0:
			continue
		if x < -86.0 and z > 140.0 and z < 245.0:
			continue
		if absf(x) < 140.0 and absf(x) > 94.0 and z > -235.0 and z < 40.0 and rng.randf() < 0.65:
			continue
		var h := rng.randf_range(12.0, 22.0)
		if rng.randf() < 0.45:
			_pine_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * h), _on(x, z, -0.3)))
		else:
			_tree_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * h), _on(x, z, -0.3)))
	# The lake's far shore.
	for i in 40:
		var p := Vector3(rng.randf_range(-260.0, -175.0), 0.0, rng.randf_range(130.0, 270.0))
		_tree_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(14.0, 22.0)), p))
	# The Hanging Hills on the horizon (West Peak behind Castle Craig).
	var hill := _mat(Color(0.26, 0.4, 0.24), 0.95)
	for e: Array in [[Vector3(-520, -40, -620), Vector3(420, 150, 260)], [Vector3(80, -50, -760), Vector3(520, 130, 240)], [Vector3(-820, -40, -160), Vector3(260, 120, 520)],
			[Vector3(620, -40, -420), Vector3(380, 100, 260)], [Vector3(760, -30, 260), Vector3(300, 70, 420)], [Vector3(-700, -30, 520), Vector3(420, 80, 260)]]:
		var mi := _mi("Hill", _sphere(1.0, 20), hill, Transform3D(Basis.from_scale(e[1]), e[0]))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_own(mi, g)
	# Hot-air balloons drifting high over the park (well out of reach).
	for e: Array in [[Vector3(70, 92, -160), C_YEL, C_RED], [Vector3(-120, 80, 120), C_SKY, C_WHT], [Vector3(130, 105, 60), C_MINT, C_PINK]]:
		var hp: Vector3 = e[0]
		_put("Ball", _bxf(hp, Vector3(9.0, 11.0, 9.0)), e[1])
		for k in 3:
			_put("Ball", _bxf(hp + Vector3(0, -2.0 + k * 3.0, 0), Vector3(9.15, 1.0, 9.15)), e[2])
		_put("ConeCol", Transform3D(Basis(Vector3.RIGHT, PI) * Basis.from_scale(Vector3(5.5, 6.0, 5.5)), hp + Vector3(0, -11.5, 0)), e[1])
		_put("Plank", _bxf(hp + Vector3(0, -16.5, 0), Vector3(2.4, 1.8, 2.4)))
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				_rod("String", hp + Vector3(sx * 1.1, -15.6, sz * 1.1), hp + Vector3(sx * 2.2, -13.6, sz * 2.2), 0.04)
	# Meriden beyond the parking (houses, a steeple).
	for i in 30:
		var p := Vector3(rng.randf_range(-220.0, 260.0), -0.3, rng.randf_range(380.0, 560.0))
		var w := rng.randf_range(12.0, 22.0)
		var hh := rng.randf_range(8.0, 16.0)
		var hc: Color = [Color(0.95, 0.94, 0.9), Color(0.85, 0.8, 0.68), Color(0.62, 0.72, 0.8), Color(0.8, 0.58, 0.5)][rng.randi() % 4]
		_put("Col", _bxf(p + Vector3(0, hh * 0.5, 0), Vector3(w, hh, w * 0.8), Basis(Vector3.UP, rng.randf_range(-0.3, 0.3))), hc)
	_put("WhiteWood", _bxf(Vector3(40, 18, 470), Vector3(8, 36, 8)))
	_own(_mi("Steeple", _cyl(0.2, 20.0, 4.0, 8), m_white_wood, Transform3D(Basis.IDENTITY, Vector3(40, 46, 470))), g)


## Oceans of daffodils on the hillsides outside the fences and round the
## summit (the park's spring show).
func _flowers_outside() -> void:
	var placed := 0
	var tries := 0
	while placed < 4000 and tries < 40000:
		tries += 1
		var x := rng.randf_range(-150.0, 150.0)
		var z := rng.randf_range(-340.0, 150.0)
		var ax := absf(x)
		if ax < 89.0 and z > NZ - 3.0:
			continue
		if ax > 140.0 and rng.randf() < 0.7:
			continue
		if z > 40.0 and rng.randf() < 0.75:
			continue
		# Drifts: thinned in bands so it reads as waves of colour.
		if sin(x * 0.07 + z * 0.045) < -0.3 and rng.randf() < 0.85:
			continue
		_daffodil(_on(x, z, -0.1), rng.randf_range(0.8, 1.2), rng.randf() < 0.14)
		placed += 1


# ================================================================ collectibles
func _collectibles(g0: Node) -> void:
	var g := _group("Collectibles", g0)
	var b := _slope_basis(TRUCK_X, TRUCK_Z[2], 0.0)
	var tc := _on(TRUCK_X, TRUCK_Z[2], -0.1) + b * Vector3(0, 7.0, -2.6) + Vector3.UP * 0.3
	_pickup("letter", "P", tc, g)                                                   # food truck roof
	_pickup("letter", "O", _tub_o, g)                                               # in a spinning tub
	_pickup("letter", "C", Vector3(FOUNT.x, LOW_Y + 1.55, FOUNT.z - 10.0), g)       # fountain rim
	var py: float = _terr[0][4]
	_pickup("letter", "K", Vector3(-18, py + 4.8 + 0.35, -126), g)                  # top of the hay pyramid
	_pickup("letter", "E", Vector3(40, LOW_Y + 0.35, 221), g)                       # under the stage
	_pickup("letter", "T", Vector3(30.0, LOW_Y + 7.0 + 0.3, 253.6), g)              # shuttle bus roof
	_pickup("laptop", "1", Vector3(-30.0, _H(-30.0, 12.0) + 1.0, 12.0), g)          # lost-and-found table
	_pickup("laptop", "2", Vector3(44.5, CARN_Y + 0.1, 139.0), g)                   # funhouse alcove
	_pickup("laptop", "3", Vector3(0, DECK_Y + 0.05, -282.0), g)                    # deck, behind the tower


func _sounds(g0: Node) -> void:
	var g := _group("Sounds", g0)
	_sfx_loop("OverlookWind", "res://assets/sfx/wind_loop.wav", Vector3(0, DECK_Y + 3.0, -240), -16.0, 30.0, g)
	_sfx_loop("MidwayCrowd", "res://assets/sfx/crowd_murmur_loop.wav", _on(0, -20, 3.0), -18.0, 30.0, g)
	_sfx_loop("CarnivalCrowd", "res://assets/sfx/crowd_murmur_loop.wav", Vector3(0, CARN_Y + 3.0, 90), -18.0, 30.0, g)
	_sfx_loop("LakeWater", "res://assets/sfx/river_loop.wav", Vector3(-40, 0.0, 200), -22.0, 24.0, g)


# ================================================================ career (Oct 15)
## The career pieces (Rauel's Oct 15 decisions): laptops 4 and 5, the
## Hidden Hard Drive and the five valves (career runs only), and the named
## gaps (every run). Nothing else in the park moves. (Off the whole metre:
## a ray straight down an exact grid line can slip between the hill's
## triangles.)
func _career(g0: Node) -> void:
	var g := _group("Career", g0)
	# Laptop 4: on the fallen-log rail down the east dirt trail; laptop 5:
	# on the duck island in Mirror Lake (over the stone arch bridge).
	_pickup("laptop", "4", Vector3(69.3, 24.7 + 0.5, -152.6), g)
	_pickup("laptop", "5", Vector3(-53.7, ISLAND.y + 0.5, 206.3), g)
	# The Hidden Hard Drive: at the top of the Ferris wheel's rim rail, just
	# short of its end (up the ramp onto the loading platform, Y onto the
	# rim at the bottom, grind it all the way up).
	_pickup("hard_drive", "HD", Vector3(-38.65, 21.8, 92.5), g)
	g.get_child(g.get_child_count() - 1).name = "HardDrive"
	# The five valves (drive into one, or land on it: the wheel spins and it
	# vents steam).
	# 1: Mirror Lake: on the boardwalk by the lake (south of the bridge).
	_valve("Valve1", "valve_1", Vector3(-12.7, 0.67, 229.3), g)
	# 2: at the foot of the festival stage's quarter pipe (west side).
	_valve("Valve2", "valve_2", Vector3(28.7, LOW_Y, 204.3), g)
	# 3: the way down into the lower park, at the head of the boardwalk.
	_valve("Valve3", "valve_3", Vector3(-4.7, 4.57, 143.3), g)
	# 4: the top of the midway's descent, on the convergence plaza.
	_valve("Valve4", "valve_4", Vector3(-16.7, 11.18, -66.3), g)
	# 5: by the shuttle stop (the park's way out), beside its north wall.
	_valve("Valve5", "valve_5", Vector3(-73.7, LOW_Y, 244.3), g)
	# The gaps. Zones are world boxes (the gap nodes sit at the origin).
	# Off the top of the Ferris wheel's rim rail, east over the grounds.
	_gap("GapFerrisFling", "Ferris Fling", 2000, 4.5,
		AABB(Vector3(-42, 18, 89.5), Vector3(8, 9, 6)),
		AABB(Vector3(-26, 3.5, 60), Vector3(66, 10.5, 70)), true, g)
	# Off a game booth's counter, down off the carnival into the lower park.
	_gap("GapRingToss", "Ring Toss Drop", 1000, 3.0,
		AABB(Vector3(-21, 6.6, 135), Vector3(48, 6, 5)),
		AABB(Vector3(-18, -0.5, 146), Vector3(58, 4.6, 54)), true, g)
	# Over the dock's 7 m gap, out toward the T-head (or grind across).
	_gap("GapDock", "Mirror Lake Dock Gap", 750, 2.0,
		AABB(Vector3(-37, 0.9, 176), Vector3(4, 3.5, 18)),
		AABB(Vector3(-66, 0.4, 170), Vector3(26, 3.6, 30)), true, g)


## A valve (scripts/stunt/career_prop.gd, career runs only): a pipe stand
## with a red wheel.
func _valve(nm: String, id: String, at: Vector3, g: Node) -> void:
	var p := StaticBody3D.new()
	p.name = nm
	p.set_script(load("res://scripts/stunt/career_prop.gd"))
	p.set("object_id", id)
	p.set("look", "valve")
	p.set("size", Vector3(0.9, 1.3, 0.9))
	p.set("color", Color(0.85, 0.1, 0.08))
	p.position = at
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
