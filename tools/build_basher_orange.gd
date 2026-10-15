extends "res://tools/arena_kit.gd"
## Basher Park level 8: Streets of Orange (Rauel's design doc, level 8;
## concept art direction B8: a Connecticut town centre and its commercial
## strip at dusk, a pink-orange sky, sodium street lights and mint and pink
## neon coming on, a white gazebo on the green, a church steeple, the town
## fair's Ferris wheel far off).
## North is -z, east is +x. The church hill fills the west (a height field);
## everything east of West Street is flat at y 0.
##   - Church hill (x -195..-62): the white church on its plateau (y 16), the
##     start on the church porch facing east, the steps and their handrails
##     (C), the old burying ground, the parsonage. Orange Center Road runs
##     straight down the hill east to the green (the steepest grade): stone
##     walls with driveway gaps, the bus shelter, marked speed bumps, houses.
##   - The banked residential loop: from the back lane (south) and the rear
##     street (north) two residential streets climb round the hill's
##     corners in banked turns to the plateau, never up the steep road:
##     houses, driveways, bins, parked cars, picket fence rails.
##   - Orange Green (x -46..28, z -48..30): paved paths over slower grass,
##     the white gazebo (its eave a round rail, P on it), the planter launch
##     toward it, the dry fountain (its rim a lip), the war memorial, the
##     bench circuit round the gazebo path.
##   - Town Hall and the library (north, z -126..-60): the columned portico
##     up the dual stair rails (E in the crawl space under its platform),
##     the ramped column bases at the corners, the library's book-drop
##     wedge, bike racks, planters and flagpole base; the rear street
##     behind them back to the residential loop.
##   - Route 1 (x 40..68) down the east side of the green: continuous
##     curbs, the storefront row (awnings, roof), parked buses and cars, the
##     sign gantry across the road (a high rail), traffic lights.
##   - The train station (north-east): the platform along the track trench
##     (the trench is the crash boundary: a fall resets you at the platform
##     stairs), the ticket machine (O in its collection hatch) and its ramp,
##     the platform railing, the stairs up to the high canopy (T on it, its
##     front edge the signature rail), the commuter bus, the commuter lot,
##     the platform bench (laptop 2 under it).
##   - The gas station (east): the pump canopy, the pump islands (precision
##     gaps, wide bypass lanes), the service bays (the lift ramp, laptop 1
##     in the alcove).
##   - The diner (south-east): the retro stainless diner (open counter
##     route through it, K on its roof rail), the patio table launches, the
##     drive-through canopy, the cart corral; the service alleys behind it
##     with the dumpster launches, the brick blocks, the fire escape
##     (laptop 3 on its high landing), the loading dock; the back lane west
##     to the residential loop.
## Main loop: church hill -> Orange Green -> Route 1 -> station -> Route 1
## -> diner -> service alleys -> back lane -> residential loop -> church.
## Elevated: dumpster -> diner roof -> fire escape -> block roof -> service
## roof -> pump canopy; parking deck -> bridge -> storefront roof -> sign
## gantry -> diner roof; ticket ramp -> platform rail -> canopy -> bus roof.
## Scale: the doc's 145 x 100 m about 2.6 times (400 x 256 m inside the
## fences). Built in world metres (no group scale).
## Run: godot --headless --path . --script res://tools/build_basher_orange.gd

const PLAT_Y := 16.0          # the church plateau
const PX0 := -230.0           # the plateau (it runs on west past the fence)
const PX1 := -118.0
const PZ0 := -52.0
const PZ1 := 28.0
const HILL_R := 56.0          # the hill's flanks: plateau height to 0 over this
const AXIS_Z := -12.0         # Orange Center Road's centre line
const BX0 := -195.0           # the fences
const BX1 := 222.0
const BZ0 := -128.0
const BZ1 := 128.0
const WX0 := -62.0            # West Street (the foot of the hill)
const WX1 := -46.0
const GX1 := 28.0             # the green: x WX1..GX1, z GZ0..GZ1
const GZ0 := -48.0
const GZ1 := 30.0
const GAZ := Vector3(-9, 0, -10)      # the gazebo
const GAZ_TOP := 1.2                  # its floor
const EAVE_Y := 8.0                   # its eave ring (a rail)
const EAVE_R := 10.4
const FOUNT := Vector3(13, 0, -31)    # the dry fountain
const MEM := Vector3(14, 0, 13)       # the war memorial
const RX0 := 40.0             # Route 1
const RX1 := 68.0
const PORCH_Y := 19.0         # the church porch (the start)
const HALL_Y := 4.0           # the Town Hall portico platform (top)
const TR_Y := -7.0            # the trench floor
const PLAT_TOP := 1.6         # the station platform
const CAN_Y := 9.0            # the station canopy's roof (top)
const CAN_X0 := 104.0         # the canopy (and the signature rail) x range
const CAN_X1 := 158.0
const SIG_Z := -100.75
const DINER_Y := 6.0          # the diner's roof deck
const E1_Y := 15.5            # the brick block behind the diner (roof)
const E2_Y := 12.0            # the second block (roof)
const GAS_Y := 12.0           # the service bays' roof
const PUMP_Y := 8.6           # the pump canopy (top)
const ROW_Y := 10.0           # the storefront row's roof = the parking deck
const GANT_Y := 12.3          # the sign gantry's rail
const GANT_Z := 66.0

## The hill's roads: [{pts: Array of Vector2, y, slope (per metre along
## the left normal: banking), n (left normals), hw, box}].
var _hroads: Array = []
var _start_xf := Transform3D.IDENTITY

var m_asphalt: StandardMaterial3D
var m_street: StandardMaterial3D
var m_lot: StandardMaterial3D
var m_alley: StandardMaterial3D
var m_concrete: StandardMaterial3D
var m_slab: StandardMaterial3D
var m_sidewalk: ShaderMaterial
var m_pavers: ShaderMaterial
var m_flag: ShaderMaterial
var m_lawn: ShaderMaterial
var m_brick: ShaderMaterial
var m_brick2: ShaderMaterial
var m_brick3: ShaderMaterial
var m_granite: ShaderMaterial
var m_field: ShaderMaterial
var m_basin: ShaderMaterial
var m_ballast: ShaderMaterial
var m_water: ShaderMaterial
var m_shopwin: ShaderMaterial
var m_clap: ShaderMaterial
var m_wood: StandardMaterial3D
var m_white: StandardMaterial3D
var m_cream: StandardMaterial3D
var m_roof: StandardMaterial3D
var m_shingle: StandardMaterial3D
var m_steel: StandardMaterial3D
var m_iron: StandardMaterial3D
var m_chrome: StandardMaterial3D
var m_yellow: StandardMaterial3D
var m_red: StandardMaterial3D
var m_teal: StandardMaterial3D
var m_navy: StandardMaterial3D
var m_mint: StandardMaterial3D
var m_pink: StandardMaterial3D
var m_dark: StandardMaterial3D
var m_glass: StandardMaterial3D
var m_bronze: StandardMaterial3D
var m_copper: StandardMaterial3D
var m_rubber: StandardMaterial3D

## Batched details: key -> [mesh, material, transforms, shadows].
var _sc := {}
var _tree_xf: Array = []
var _bush_xf: Array = []
var _shop_xf: Array = []
var _tg: Node3D


func _configure() -> void:
	EDGE_RAILS = true
	OUT = "res://scenes/basher/orange.tscn"
	TRACK_ID = "basher_orange"
	TRACK_NAME = "Orange Oval"
	ARENA = true
	USE_TERRAIN = true
	GRID_X0 = -280.0
	GRID_X1 = -40.0
	GRID_Z0 = -180.0
	GRID_Z1 = 180.0
	CELL = 2.0
	TERRAIN_SURFACE = "grass"
	TERRAIN_PARAMS = {"grass_a": Color(0.42, 0.56, 0.22), "grass_b": Color(0.3, 0.45, 0.15),
		"rock_a": Color(0.56, 0.53, 0.5), "rock_b": Color(0.42, 0.4, 0.38), "sand": Color(0.7, 0.62, 0.48), "volcano": Vector2(90000, 90000)}
	HORIZON = false
	# Early evening: the sun low in the west behind the church (behind you
	# at the start, looking east down the hill), long shadows across the
	# green, a pink-orange sky.
	SUN = {"color": Color(1.0, 0.72, 0.5), "energy": 1.1, "rot": Vector3(-14, 284, 0)}
	SKY = {"top": Color(0.34, 0.4, 0.62), "horizon": Color(0.98, 0.7, 0.58), "ground": Color(0.25, 0.22, 0.22)}
	LOOK = {"sky": "belfast_sunset_puresky", "sky_energy": 0.62, "warmth": 1.0, "sun_el": 13.0, "min_sun": 13.0,
		"sun_energy": 2.1, "haze": 0.00022, "saturation": 1.32, "ao": 2.2, "ambient": 0.56}
	_make_roads()


func _base_height(x: float, z: float) -> float:
	return _H(x, z)


## (No fade at the grid's edge: the hill runs on under the fences.)
func _edge_y(x: float, z: float) -> float:
	return _H(x, z)


# ================================================================ the hill
## The hill without its roads: the plateau and its flanks, rising a little
## past the west fence.
func _hill(x: float, z: float) -> float:
	var dx := maxf(maxf(PX0 - x, x - PX1), 0.0)
	var dz := maxf(maxf(PZ0 - z, z - PZ1), 0.0)
	var d := Vector2(dx, dz).length()
	var h := PLAT_Y * (1.0 - smoothstep(0.0, HILL_R, d))
	# A wooded ridge just past the west fence (back down to the plain by the
	# edge of the height field).
	var rd := (x + 226.0) / 20.0
	h += (8.0 + sin(z * 0.04) * 2.0) * exp(-rd * rd) * (1.0 - smoothstep(150.0, 178.0, absf(z)))
	return h


func _make_roads() -> void:
	_hroads.clear()
	# Orange Center Road: straight down the hill (its own profile = the hill's).
	var cr: Array = []
	var x := -118.0
	while x <= -62.0 + 0.01:
		cr.append(Vector2(x, AXIS_Z))
		x += 2.0
	var cy: Array = []
	for p: Vector2 in cr:
		cy.append(PLAT_Y * (1.0 - smoothstep(PX1, PX1 + HILL_R, p.x)))
	_add_road(cr, cy, 10.0, 0.0)
	# The residential loop's two legs: flat from West Street, a banked
	# quarter turn round the hill's corner, then up to the plateau.
	for s: float in [1.0, -1.0]:
		var pts: Array = []
		var zf := 112.0 if s > 0.0 else -118.0
		var cz := 74.0 if s > 0.0 else -80.0
		var r := 38.0
		x = -62.0
		while x > -100.0:
			pts.append(Vector2(x, zf))
			x -= 2.0
		var n := int(r * PI * 0.5 / 2.0)
		for i in n:
			var a := PI * 0.5 * float(i) / n
			pts.append(Vector2(-100.0 - sin(a) * r, cz + s * cos(a) * r))
		var z := cz
		var z_end := 8.0 if s > 0.0 else -32.0
		var z_top := PZ1 if s > 0.0 else PZ0
		while (z > z_end) if s > 0.0 else (z < z_end):
			pts.append(Vector2(-138.0, z))
			z -= 2.0 * s
		pts.append(Vector2(-138.0, z_end))
		# Heights: 0 at West Street, the plateau at its edge, flat after.
		var total := 0.0
		var climb := 0.0
		var dist: Array = [0.0]
		for i in range(1, pts.size()):
			total += (pts[i] as Vector2).distance_to(pts[i - 1])
			dist.append(total)
			if climb == 0.0 and (((pts[i] as Vector2).y <= z_top) if s > 0.0 else ((pts[i] as Vector2).y >= z_top)) and (pts[i] as Vector2).x < -130.0:
				climb = total
		var ys: Array = []
		for dd: float in dist:
			ys.append(PLAT_Y * smoothstep(0.0, climb, dd))
		_add_road(pts, ys, 7.0, 10.0)


## A road's samples: heights, left normals, banking (the outside of a turn
## higher, `bank_deg` at a 38 m radius) smoothed along it.
func _add_road(pts: Array, ys: Array, hw: float, bank_deg: float) -> void:
	var n := pts.size()
	var tn: Array = []
	var nrm: Array = []
	for i in n:
		var a: Vector2 = pts[maxi(i - 1, 0)]
		var b: Vector2 = pts[mini(i + 1, n - 1)]
		var t := (b - a).normalized()
		tn.append(t)
		nrm.append(Vector2(t.y, -t.x))
	var raw: Array = []
	for i in n:
		var t0: Vector2 = tn[maxi(i - 1, 0)]
		var t1: Vector2 = tn[mini(i + 1, n - 1)]
		var ds := maxf((pts[mini(i + 1, n - 1)] as Vector2).distance_to(pts[maxi(i - 1, 0)]), 0.01)
		var k := (t1 - t0).length() / ds          # curvature
		var inside := signf((t1 - t0).dot(nrm[i]))
		var ang := clampf(k * 38.0, 0.0, 1.0) * deg_to_rad(bank_deg)
		raw.append(-inside * tan(ang))
	var slope: Array = []
	for i in n:
		var acc := 0.0
		var cnt := 0
		for j in range(i - 5, i + 6):
			if j >= 0 and j < n:
				acc += float(raw[j])
				cnt += 1
		slope.append(acc / cnt)
	var box := Rect2(pts[0], Vector2.ZERO)
	for p: Vector2 in pts:
		box = box.expand(p)
	_hroads.append({"pts": pts, "y": ys, "slope": slope, "n": nrm, "hw": hw, "box": box.grow(hw + 40.0)})


## The nearest road to (x, z): [found, lateral offset (signed, + = left),
## distance along, centre height, bank slope, half width, road index,
## sample index, segment fraction].
func _road_at(x: float, z: float) -> Array:
	var p := Vector2(x, z)
	var best := INF
	var out: Array = [false]
	for ri in _hroads.size():
		var rd: Dictionary = _hroads[ri]
		if not (rd.box as Rect2).has_point(p):
			continue
		var pts: Array = rd.pts
		for i in pts.size() - 1:
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var ab := b - a
			var l2 := ab.length_squared()
			var t := clampf((p - a).dot(ab) / maxf(l2, 0.0001), 0.0, 1.0)
			var q := a + ab * t
			var d2 := p.distance_squared_to(q)
			if d2 < best:
				best = d2
				out = [true, ri, i, t, q]
	if not bool(out[0]):
		return [false]
	var rd2: Dictionary = _hroads[int(out[1])]
	var i0: int = out[2]
	var f: float = out[3]
	var q2: Vector2 = out[4]
	var nn: Vector2 = ((rd2.n[i0] as Vector2).lerp(rd2.n[i0 + 1], f)).normalized()
	var lat := (p - q2).dot(nn)
	var cy := lerpf(float(rd2.y[i0]), float(rd2.y[i0 + 1]), f)
	var sl := lerpf(float(rd2.slope[i0]), float(rd2.slope[i0 + 1]), f)
	return [true, lat, sqrt(best), cy, sl, float(rd2.hw), int(out[1]), i0, f]


## The ground height anywhere (the terrain is built from this): the hill,
## the roads cut in or built up on it (banked), and under West Street's
## floors to the east, a little below 0.
func _H(x: float, z: float) -> float:
	var h := _hill(x, z)
	var r := _road_at(x, z)
	if bool(r[0]):
		var hw: float = r[5]
		var lat: float = r[1]
		var e: float = float(r[2]) - hw
		var ry: float = float(r[3]) + clampf(lat, -hw - 1.5, hw + 1.5) * float(r[4])
		if e <= 1.5:
			h = ry
		else:
			var e2 := e - 1.5
			h = clampf(h, ry - 0.5 * e2, ry + 0.8 * e2)
	if x > WX0 + 2.0:
		h = lerpf(h, -0.35, smoothstep(WX0 + 2.0, WX0 + 6.0, x))
	return h


## The ground under far scenery: the hill inside the height field, else the
## plain (y 0).
func _far_y(x: float, z: float) -> float:
	if x < WX0 and x > GRID_X0 + 3.0 and absf(z) < GRID_Z1 - 3.0:
		return _H(x, z)
	return 0.0


func _normal(x: float, z: float) -> Vector3:
	var e := 0.6
	return Vector3(_H(x - e, z) - _H(x + e, z), 2.0 * e, _H(x, z - e) - _H(x, z + e)).normalized()


func _on(x: float, z: float, lift := 0.0) -> Vector3:
	return Vector3(x, _H(x, z) + lift, z)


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


func _blocks(a: Color, b: Color, joint: Color, block: Vector2, jw := 0.07) -> ShaderMaterial:
	return _shader("res://shaders/stone_blocks.gdshader", {"stone_a": a, "stone_b": b, "joint": joint, "block": block, "joint_w": jw})


## White-painted clapboard (long boards, thin shadow lines), tinted.
func _clapboard(c: Color) -> ShaderMaterial:
	return _blocks(c, c.darkened(0.035), c.darkened(0.2), Vector2(14.0, 0.5), 0.035)


func _mats() -> void:
	m_asphalt = _tex_mat(Color(0.3, 0.3, 0.33), "asphalt", 0.08, 0.9)
	m_street = _tex_mat(Color(0.35, 0.34, 0.36), "asphalt", 0.08, 0.9)
	m_lot = _tex_mat(Color(0.38, 0.37, 0.38), "asphalt", 0.07, 0.9)
	m_alley = _tex_mat(Color(0.27, 0.27, 0.3), "asphalt", 0.1, 0.8)
	m_concrete = _tex_mat(Color(0.7, 0.69, 0.66), "asphalt", 0.06, 0.92)
	m_slab = _mat(Color(0.64, 0.63, 0.61), 0.9)
	m_sidewalk = _blocks(Color(0.7, 0.68, 0.64), Color(0.64, 0.62, 0.58), Color(0.5, 0.48, 0.45), Vector2(2.4, 2.4), 0.06)
	m_pavers = _blocks(Color(0.68, 0.34, 0.25), Color(0.58, 0.28, 0.21), Color(0.74, 0.68, 0.6), Vector2(1.2, 0.6), 0.07)
	m_flag = _blocks(Color(0.74, 0.71, 0.66), Color(0.64, 0.62, 0.58), Color(0.46, 0.44, 0.4), Vector2(2.8, 2.0), 0.08)
	m_lawn = _shader("res://shaders/lawn.gdshader", {"grass_a": Color(0.4, 0.56, 0.21), "grass_b": Color(0.3, 0.45, 0.15), "stripe": 12.0})
	m_brick = _blocks(Color(0.66, 0.3, 0.21), Color(0.54, 0.23, 0.16), Color(0.78, 0.72, 0.64), Vector2(1.3, 0.5))
	m_brick2 = _blocks(Color(0.5, 0.33, 0.25), Color(0.42, 0.27, 0.2), Color(0.7, 0.66, 0.58), Vector2(1.3, 0.5))
	m_brick3 = _blocks(Color(0.86, 0.79, 0.66), Color(0.78, 0.71, 0.58), Color(0.62, 0.57, 0.5), Vector2(1.3, 0.5))
	m_granite = _blocks(Color(0.76, 0.74, 0.71), Color(0.64, 0.62, 0.6), Color(0.44, 0.42, 0.4), Vector2(2.2, 0.9), 0.05)
	m_field = _blocks(Color(0.58, 0.54, 0.48), Color(0.44, 0.41, 0.37), Color(0.3, 0.28, 0.25), Vector2(0.9, 0.45), 0.09)
	m_basin = _shader("res://shaders/grid.gdshader", {"base_color": Color(0.46, 0.66, 0.74), "line_color": Color(0.88, 0.92, 0.93), "cell_size": 1.2, "line_width": 0.06})
	m_ballast = _shader("res://shaders/dirt_floor.gdshader", {"base_color": Color(0.46, 0.43, 0.4), "dark_color": Color(0.32, 0.3, 0.28)})
	m_water = _shader("res://shaders/sea.gdshader", {"shallow": Color(0.2, 0.3, 0.32), "deep": Color(0.1, 0.16, 0.2), "shore_point": Vector2(140, -114), "rough": 0.08, "spec": 0.6})
	m_shopwin = _shader("res://shaders/shop_window.gdshader", {"frame_col": Color(0.22, 0.24, 0.26), "warm": Color(1.0, 0.8, 0.52), "glow": 1.35})
	m_clap = _clapboard(Color(0.97, 0.96, 0.93))
	m_wood = _tex_mat(Color(0.72, 0.52, 0.32), "planks", 0.4, 0.7)
	m_white = _mat(Color(0.95, 0.95, 0.93), 0.6)
	m_cream = _mat(Color(0.96, 0.9, 0.76), 0.55)
	m_roof = _tex_mat(Color(0.28, 0.28, 0.3), "asphalt", 0.12, 0.95)
	m_shingle = _tex_mat(Color(0.3, 0.3, 0.34), "stone", 0.25, 0.9)
	m_steel = _mat(Color(0.52, 0.54, 0.57), 0.45, 0.75)
	m_iron = _mat(Color(0.14, 0.15, 0.17), 0.6, 0.6)
	m_chrome = _mat(Color(0.86, 0.87, 0.9), 0.18, 0.95)
	m_yellow = _mat(Color(0.98, 0.76, 0.1), 0.55, 0.2)
	m_red = _mat(Color(0.74, 0.12, 0.12), 0.45, 0.15)
	m_teal = _mat(Color(0.12, 0.48, 0.52), 0.5, 0.15)
	m_navy = _mat(Color(0.13, 0.2, 0.4), 0.55, 0.1)
	m_mint = _mat(Color(0.45, 1.0, 0.8), 0.3, 0.0, 2.6)
	m_pink = _mat(Color(1.0, 0.42, 0.7), 0.3, 0.0, 2.6)
	m_dark = _mat(Color(0.1, 0.1, 0.11), 0.8)
	m_glass = _mat(Color(0.62, 0.78, 0.9, 0.32), 0.05, 0.2)
	m_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	m_bronze = _mat(Color(0.48, 0.36, 0.22), 0.4, 0.75)
	m_copper = _mat(Color(0.38, 0.62, 0.52), 0.6, 0.3)
	m_rubber = _mat(Color(0.07, 0.07, 0.08), 0.85)
	var unit := _box(Vector3.ONE)
	var rod := _cyl(1.0, 1.0, -1.0, 8)
	_reg("Trim", unit, _mat(Color(0.94, 0.9, 0.8), 0.7))
	_reg("WinLit", unit, _mat(Color(1.0, 0.74, 0.4), 0.3, 0.0, 1.8), false)
	_reg("WinDark", unit, _mat(Color(0.18, 0.22, 0.3), 0.12, 0.4), false)
	_reg("WinFrame", unit, _mat(Color(0.93, 0.9, 0.84), 0.7), false)
	_reg("Shutter", unit, _mat(Color(0.16, 0.24, 0.2), 0.7), false)
	_reg("Dark", unit, m_dark)
	_reg("Iron", unit, m_iron)
	_reg("Steel", unit, m_steel)
	_reg("Chrome", unit, m_chrome)
	_reg("Yellow", unit, m_yellow)
	_reg("Red", unit, m_red)
	_reg("Cream", unit, m_cream)
	_reg("White", unit, m_white)
	_reg("Clap", unit, m_clap)
	_reg("Teal", unit, m_teal)
	_reg("Navy", unit, m_navy)
	_reg("Mint", unit, m_mint, false)
	_reg("Pink", unit, m_pink, false)
	_reg("Line", unit, _mat(Color(0.95, 0.95, 0.92), 0.6), false)
	_reg("YellowLine", unit, _mat(Color(1.0, 0.8, 0.15), 0.6), false)
	_reg("Plank", unit, m_wood)
	_reg("Concrete", unit, m_slab)
	_reg("Granite", unit, m_granite)
	_reg("Field", unit, m_field)
	_reg("Brick", unit, m_brick)
	_reg("Shingle", unit, m_shingle)
	_reg("Sodium", unit, _mat(Color(1.0, 0.62, 0.25), 0.3, 0.0, 3.2), false)
	_reg("Lamp", unit, _mat(Color(1.0, 0.86, 0.6), 0.3, 0.0, 2.6), false)
	_reg("CoolLamp", unit, _mat(Color(0.85, 0.93, 1.0), 0.3, 0.0, 2.4), false)
	_reg("RedLamp", unit, _mat(Color(1.0, 0.15, 0.1), 0.3, 0.0, 2.6), false)
	_reg("GreenLamp", unit, _mat(Color(0.2, 1.0, 0.45), 0.3, 0.0, 2.6), false)
	_reg("AmberLamp", unit, _mat(Color(1.0, 0.65, 0.1), 0.3, 0.0, 1.4), false)
	_reg("Glass", unit, m_glass, false)
	_reg("Rubber", unit, m_rubber)
	_reg("Bronze", unit, m_bronze)
	_reg("Copper", unit, m_copper)
	_reg("RodSteel", rod, m_steel)
	_reg("RodIron", rod, m_iron)
	_reg("RodChrome", rod, m_chrome)
	_reg("RodWhite", rod, m_white)
	_reg("RodYellow", rod, m_yellow)
	_reg("RodRed", rod, m_red)
	_reg("RodWood", rod, _mat(Color(0.4, 0.3, 0.2), 0.9))
	_reg("RodMint", rod, m_mint, false)
	_reg("RodPink", rod, m_pink, false)
	_reg("Wheel", _cyl(1.0, 1.0, -1.0, 14), m_rubber)
	_reg("Globe", _sphere(1.0, 10), _mat(Color(1.0, 0.7, 0.36), 0.3, 0.0, 3.0), false)
	_reg("Leaf", _sphere(1.0, 8), _mat(Color(0.25, 0.42, 0.16), 0.95))
	_reg("Hedge", unit, _mat(Color(0.22, 0.38, 0.15), 0.95))
	_reg("FlowerY", _sphere(1.0, 6), _mat(Color(1.0, 0.8, 0.2), 0.8), false)
	_reg("FlowerR", _sphere(1.0, 6), _mat(Color(0.9, 0.22, 0.3), 0.8), false)
	_reg("FlowerW", _sphere(1.0, 6), _mat(Color(0.96, 0.95, 0.9), 0.8), false)
	_reg("Stone", unit, _mat(Color(0.58, 0.57, 0.55), 0.9))
	_reg("DarkDisc", _cyl(1.0, 1.0, -1.0, 20), _mat(Color(0.2, 0.2, 0.21), 0.9), false)
	_reg("Bin", _cyl(1.0, 1.0, -1.0, 12), _mat(Color(0.2, 0.42, 0.25), 0.6))
	var pen := PrismMesh.new()
	pen.size = Vector3(1, 1, 1)
	_reg("Gable", pen, m_clap)
	_reg("GableRoof", pen, m_shingle)
	_reg("GableBrick", pen, m_brick)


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
	if not _bush_xf.is_empty():
		_kit_scatter("Bushes", KIT_BUSHES, _bush_xf, [], g, 1.0, true)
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


## The level's walls and railings' collision lives under "Terrain" (the
## chase camera pulls in for it).
func _terrain_group(g0: Node) -> Node3D:
	if _tg == null:
		_tg = _group("Terrain", g0)
	return _tg


## A slab sloping from `a` (the low end's top centre) to `b` (the high
## end's), `width` wide, `thick` deep (stairs and ramps you can drive under).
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


## A solid ramp from the ground (y `base`) at `a` up to `b` (its top
## centre), `width` wide: a wedge, solid underneath (no pocket).
func _wedge(nm: String, a: Vector3, b: Vector3, width: float, mat: Material, parent: Node, surface := "concrete", base := 0.0, edges := true) -> StaticBody3D:
	var f := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
	var s := Vector3.UP.cross(f).normalized() * width * 0.5
	var pts := PackedVector3Array([a + s, a - s, b + s, b - s, Vector3(a.x, base, a.z) + s, Vector3(a.x, base, a.z) - s, Vector3(b.x, base, b.z) + s, Vector3(b.x, base, b.z) - s])
	var sb := _hull_body(nm, pts, Transform3D.IDENTITY, mat, parent, surface)
	if edges:
		for k: float in [-1.0, 1.0]:
			_edge(a + s * k + f * 0.3, b + s * k, Transform3D.IDENTITY, "RAMP EDGE", parent)
	return sb


## A flat ring (r0 = 0: a disc) with its top at `y`, solid.
func _disc(nm: String, c: Vector3, r0: float, r1: float, y: float, mat: Material, parent: Node, surface := "concrete", segs := 48, thick := 0.5) -> StaticBody3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	for i in segs:
		var a0 := TAU * float(i) / segs
		var a1 := TAU * float(i + 1) / segs
		var o0 := Vector3(sin(a0) * r1, y, cos(a0) * r1)
		var o1 := Vector3(sin(a1) * r1, y, cos(a1) * r1)
		var i0 := Vector3(sin(a0) * r0, y, cos(a0) * r0)
		var i1 := Vector3(sin(a1) * r0, y, cos(a1) * r0)
		var tris: Array = [[i0, o1, o0], [i0, i1, o1]] if r0 > 0.01 else [[i0, o1, o0]]
		var d0 := o0 + Vector3.DOWN * thick
		var d1 := o1 + Vector3.DOWN * thick
		for t: Array in tris:
			for v: Vector3 in t:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(v.x, v.z))
				st.add_vertex(v)
			faces.append_array(PackedVector3Array(t))
		var nrm := Vector3(sin((a0 + a1) * 0.5), 0, cos((a0 + a1) * 0.5))
		for t: Array in [[o0, o1, d1], [o0, d1, d0]]:
			for v: Vector3 in t:
				st.set_normal(nrm)
				st.set_uv(Vector2(v.x + v.z, v.y))
				st.add_vertex(v)
			faces.append_array(PackedVector3Array(t))
	return _mesh_body(nm, st.commit(), faces, mat, parent, surface, Transform3D(Basis.IDENTITY, c))


func _mesh_body(nm: String, mesh: Mesh, faces: PackedVector3Array, mat: Material, parent: Node, surface: String, xf := Transform3D.IDENTITY) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = nm
	sb.transform = xf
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


## A sheet following the ground over a rectangle (paving, a lawn), `lift`
## above it, solid.
func _drape(nm: String, x0: float, x1: float, z0: float, z1: float, mat: Material, parent: Node, lift := 0.07, surface := "concrete", step := 2.0) -> StaticBody3D:
	var cx := maxi(1, int(ceil((x1 - x0) / step)))
	var cz := maxi(1, int(ceil((z1 - z0) / step)))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var grid: Array = []
	var grid_c: Array = []
	for iz in cz + 1:
		var row: Array = []
		var row_c: Array = []
		for ix in cx + 1:
			var x := lerpf(x0, x1, float(ix) / cx)
			var z := lerpf(z0, z1, float(iz) / cz)
			var edge := ix == 0 or iz == 0 or ix == cx or iz == cz
			row.append(_on(x, z, lift * 0.4 if edge else lift))
			# (its collision meets the ground flush at the edges: the lip
			# there tipped and launched drifting cars, Oct 11)
			row_c.append(_on(x, z, -0.02 if edge else lift))
		grid.append(row)
		grid_c.append(row_c)
	for iz in cz:
		for ix in cx:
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
	return _mesh_body(nm, st.commit(), faces, mat, parent, surface)


## A road on the hill: road `ri` from sample i0 to i1 as a solid strip
## following its (banked) surface, kerb stones down both sides.
func _road_strip(nm: String, ri: int, i0: int, i1: int, mat: Material, parent: Node, lift := 0.08) -> void:
	var rd: Dictionary = _hroads[ri]
	var pts: Array = rd.pts
	var hw: float = rd.hw
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var rows: Array = []
	var rows_c: Array = []
	var last := mini(i1, pts.size() - 1)
	for i in range(i0, last + 1):
		var p: Vector2 = pts[i]
		var nn: Vector2 = rd.n[i]
		var row: Array = []
		var row_c: Array = []
		var end := i == i0 or i == last
		for k in 5:
			var lat := lerpf(-hw, hw, float(k) / 4.0)
			var q := p + nn * lat
			var side := k == 0 or k == 4
			row.append(_on(q.x, q.y, lift * 0.5 if side else (lift * 0.25 if end else lift)))
			# (Oct 11: the collision meets the grass flush along the sides
			# (just under it) and the flat streets at the ends: the 4-8 cm
			# lips there tipped drifting cars and launched them)
			row_c.append(_on(q.x, q.y, -0.02 if side else (0.0 if end else lift)))
		rows.append(row)
		rows_c.append(row_c)
	for i in rows.size() - 1:
		for k in 4:
			var a: Vector3 = rows[i][k]
			var b: Vector3 = rows[i][k + 1]
			var c: Vector3 = rows[i + 1][k]
			var d: Vector3 = rows[i + 1][k + 1]
			# (Wound clockwise seen from above, Godot's front face: wound
			# the other way the road was culled and only the grass under it
			# showed, its paint floating on the grass - Oct 11 notes.)
			for tri: Array in [[a, b, c], [b, d, c]]:
				var nrm := ((tri[1] as Vector3) - (tri[0] as Vector3)).cross((tri[2] as Vector3) - (tri[0] as Vector3)).normalized()
				if nrm.y < 0.0:
					nrm = -nrm
				for v: Vector3 in tri:
					st.set_normal(nrm)
					st.set_uv(Vector2(v.x, v.z) * 0.1)
					st.add_vertex(v)
			faces.append_array(PackedVector3Array([rows_c[i][k], rows_c[i][k + 1], rows_c[i + 1][k], rows_c[i][k + 1], rows_c[i + 1][k + 1], rows_c[i + 1][k]]))
		# Skirts down the sides (no gap shows under the edge), facing out.
		for k: int in [0, 4]:
			var p0: Vector3 = rows[i][k]
			var p1: Vector3 = rows[i + 1][k]
			var q0 := p0 + Vector3.DOWN * 0.6
			var q1 := p1 + Vector3.DOWN * 0.6
			var sn := (p1 - p0).cross(Vector3.DOWN).normalized() * (1.0 if k == 4 else -1.0)
			for v: Vector3 in ([p0, p1, q1, p0, q1, q0] if k == 0 else [p0, q1, p1, p0, q0, q1]):
				st.set_normal(sn)
				st.set_uv(Vector2(v.x + v.z, v.y) * 0.1)
				st.add_vertex(v)
	_mesh_body(nm, st.commit(), faces, mat, parent, "asphalt")
	# Granite kerbs and the centre line.
	for i in range(i0, last):
		var p0: Vector2 = pts[i]
		var p1: Vector2 = pts[i + 1]
		for s: float in [-1.0, 1.0]:
			# (flat edging now, 3 cm proud: the 27 cm kerbs had no collision,
			# cars drove through them, Oct 11)
			var a := _on(p0.x + (rd.n[i] as Vector2).x * s * (hw + 0.5), p0.y + (rd.n[i] as Vector2).y * s * (hw + 0.5), 0.0)
			var b := _on(p1.x + (rd.n[i + 1] as Vector2).x * s * (hw + 0.5), p1.y + (rd.n[i + 1] as Vector2).y * s * (hw + 0.5), 0.0)
			var d := b - a
			if d.length() > 0.1:
				_put("Granite", _bxf((a + b) * 0.5, Vector3(1.0, 0.06, d.length() + 0.05), Basis.looking_at(d.normalized(), Vector3.UP)))
		if i % 3 == 0:
			var a2 := _on(p0.x, p0.y, lift + 0.03)
			var b2 := _on(p1.x, p1.y, lift + 0.03)
			var d2 := b2 - a2
			for s2: float in [-0.25, 0.25]:
				var off := Vector3((rd.n[i] as Vector2).x, 0, (rd.n[i] as Vector2).y) * s2
				_put("YellowLine", _bxf((a2 + b2) * 0.5 + off, Vector3(0.18, 0.03, d2.length() * 0.9), Basis.looking_at(d2.normalized(), Vector3.UP)))


## A lip you hold along a ring (no outward: a round rim).
func _ring_lip(nm: String, lip_id: String, display: String, c: Vector3, r: float, n: int, parent: Node, a0 := 0.0, a1 := TAU) -> Path3D:
	var path := Path3D.new()
	path.name = nm
	path.set_script(load("res://scripts/stunt/stunt_rail.gd"))
	var cv := Curve3D.new()
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / float(n))
		cv.add_point(c + Vector3(sin(a) * r, 0, cos(a) * r))
	cv.bake_interval = 0.25
	path.curve = cv
	path.set("rail_id", lip_id)
	path.set("display", display)
	path.set("kind", "lip")
	path.set("outward", Vector3.ZERO)
	_own(path, parent)
	return path


## Points round a circle (a rail), from angle a0 to a1 (sin, cos).
func _arc_pts(c: Vector3, r: float, a0: float, a1: float, n: int) -> Array:
	var out: Array = []
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / float(n))
		out.append(c + Vector3(sin(a) * r, 0, cos(a) * r))
	return out


func _tree(p: Vector3, h: float, parent: Node) -> void:
	_tree_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * h), p + Vector3.DOWN * 0.2))
	if parent:
		_solid_cyl("Trunk", 0.45 * h / 12.0 + 0.25, 4.0, p + Vector3(0, 2.0, 0), _mat(Color(0.36, 0.25, 0.16)), parent)


## A street lamp: an iron post and a sodium-orange globe (glowing).
func _lamp(p: Vector3, parent: Node, h := 8.0) -> void:
	_solid_cyl("LampPost", 0.22, h, p + Vector3(0, h * 0.5, 0), m_iron, parent)
	_put("Dark", _bxf(p + Vector3(0, 0.3, 0), Vector3(0.8, 0.6, 0.8)))
	_put("Globe", _bxf(p + Vector3(0, h + 0.55, 0), Vector3.ONE * 0.75))
	_put("Iron", _bxf(p + Vector3(0, h + 0.05, 0), Vector3(0.7, 0.15, 0.7)))
	_put("Iron", _bxf(p + Vector3(0, h + 1.1, 0), Vector3(0.55, 0.14, 0.55)))


## A cobra-head street light over a road (Route 1): pole, arm, lamp.
func _cobra(p: Vector3, out: Vector3, parent: Node, h := 11.0) -> void:
	_solid_cyl("LightPole", 0.28, h, p + Vector3(0, h * 0.5, 0), m_steel, parent)
	var tip := p + out * 5.5 + Vector3.UP * (h + 0.6)
	_rod("RodSteel", p + Vector3.UP * (h - 0.2), tip, 0.13)
	_put("Steel", _bxf(tip + Vector3.DOWN * 0.15, Vector3(1.6, 0.4, 0.9), Basis(Vector3.UP, _yaw_of(out))))
	_put("Sodium", _bxf(tip + Vector3.DOWN * 0.38, Vector3(1.2, 0.08, 0.7), Basis(Vector3.UP, _yaw_of(out))))


## A park bench (giant, toy scale): seat 1.6 up, you can roll under it;
## its front edge a rail when `rail_id` is set.
func _bench(p: Vector3, yaw: float, parent: Node, length := 6.0, rail_id := "", display := "BENCH") -> void:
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
	if rail_id != "":
		var a := p + b * Vector3(-length * 0.5 + 0.2, 1.95, -0.85)
		var e := p + b * Vector3(length * 0.5 - 0.2, 1.95, -0.85)
		_stunt_rail("BenchRail_" + rail_id, rail_id, display, [a, e], parent, INF, false, m_iron, 0.08)
	else:
		_edge(Vector3(-length * 0.5, 1.9, -0.9), Vector3(length * 0.5, 1.9, -0.9), Transform3D(b, p), "BENCH EDGE", parent)


## Windows on a facade from `a` to `b` (its ground line), facing `out`.
func _windows(a: Vector3, b: Vector3, out: Vector3, y0: float, y1: float, step := 5.0, w := 2.4, h := 3.2, lit := 0.45, floor_h := 5.0, shutters := false) -> void:
	var d := Vector3(b.x - a.x, 0, b.z - a.z)
	var n := int(d.length() / step)
	if n < 1:
		return
	var bas := Basis.looking_at(-out, Vector3.UP)
	var along := d.normalized()
	var y := y0
	while y + h <= y1 + 0.01:
		for i in n:
			var p := a + d * ((float(i) + 0.5) / n)
			var c := Vector3(p.x, a.y + y + h * 0.5, p.z)
			_put("WinFrame", _bxf(c + out * 0.06, Vector3(w + 0.5, h + 0.5, 0.1), bas))
			_put("WinLit" if rng.randf() < lit else "WinDark", _bxf(c + out * 0.13, Vector3(w, h, 0.06), bas))
			_put("Trim", _bxf(Vector3(c.x, a.y + y - 0.35, c.z) + out * 0.2, Vector3(w + 0.9, 0.25, 0.4), bas))
			if shutters:
				for s: float in [-1.0, 1.0]:
					_put("Shutter", _bxf(c + out * 0.12 + along * s * (w * 0.5 + 0.55), Vector3(0.9, h + 0.2, 0.08), bas))
		y += floor_h


## A brick building block, x0..x1 / z0..z1, `h` tall: solid, tar roof on
## top, a cornice band, windows on the faces listed in `faces`.
func _block(nm: String, x0: float, x1: float, z0: float, z1: float, h: float, mat: Material, parent: Node, faces := "nsew", win_from := 5.5, y0 := 0.0) -> void:
	_bx(nm, x0, x1, y0, h - 0.4, z0, z1, mat, _terrain_group(parent))
	_bx(nm + "Roof", x0, x1, h - 0.4, h, z0, z1, m_roof, _terrain_group(parent), "concrete")
	_vb("Trim", x0 - 0.3, x1 + 0.3, h - 1.2, h - 0.5, z0 - 0.3, z1 + 0.3)
	var top := h - 2.0
	var ry := y0
	if "n" in faces:
		_windows(Vector3(x0, ry, z0), Vector3(x1, ry, z0), Vector3(0, 0, -1), win_from, top - y0)
	if "s" in faces:
		_windows(Vector3(x1, ry, z1), Vector3(x0, ry, z1), Vector3(0, 0, 1), win_from, top - y0)
	if "e" in faces:
		_windows(Vector3(x1, ry, z0), Vector3(x1, ry, z1), Vector3(1, 0, 0), win_from, top - y0)
	if "w" in faces:
		_windows(Vector3(x0, ry, z1), Vector3(x0, ry, z0), Vector3(-1, 0, 0), win_from, top - y0)


## Shop fronts along a facade (a -> b at ground), facing `out`: big lit
## windows, a door, a sign band, and a striped awning you can land on
## (its front edge grinds).
func _shops(a: Vector3, b: Vector3, out: Vector3, signs: Array, colors: Array, parent: Node, awning := true) -> void:
	var d := Vector3(b.x - a.x, 0, b.z - a.z)
	var n := signs.size()
	var bas := Basis.looking_at(-out, Vector3.UP)
	var along := d.normalized()
	for i in n:
		var w := d.length() / n
		var c := a + along * (w * (i + 0.5))
		for s: float in [-1.0, 1.0]:
			var wc := c + along * s * w * 0.25 + Vector3.UP * 2.4
			_shop_xf.append(Transform3D(bas * Basis.from_scale(Vector3(w * 0.36, 3.6, 1.0)), wc + out * 0.08))
			_put("WinFrame", _bxf(wc + out * 0.04, Vector3(w * 0.36 + 0.4, 4.0, 0.06), bas))
		_put("Dark", _bxf(c + Vector3.UP * 1.9 + out * 0.06, Vector3(2.2, 3.8, 0.08), bas))
		var col: Color = colors[i % colors.size()]
		_put("Trim", _bxf(c + Vector3.UP * 5.6 + out * 0.15, Vector3(w - 0.6, 1.4, 0.3), bas))
		if str(signs[i]) != "":
			_label(str(signs[i]), c + Vector3.UP * 5.6 + out * 0.32, out, 110, col.darkened(0.3), parent)
		# A neon tube along the sign band (mint or pink).
		_put("Mint" if i % 2 == 0 else "Pink", _bxf(c + Vector3.UP * 4.75 + out * 0.32, Vector3(w - 1.2, 0.12, 0.12), bas))
		if awning:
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


## A parked car (toy scale: 10 x 4.4, cabin roof 3.8), solid; its roof
## edges grind, or a roof rail when `rail_id` is set.
func _parked_car(nm: String, c: Vector3, yaw: float, col: Color, parent: Node, rail_id := "") -> void:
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
	_put("Glass", _bxf(c + b * Vector3(0, 3.1, -2.21), Vector3(3.6, 1.0, 0.05), b))
	_put("Steel", _bxf(c + b * Vector3(0, 0.9, -5.05), Vector3(4.2, 0.4, 0.2), b))
	_put("Lamp", _bxf(c + b * Vector3(1.5, 1.6, -5.02), Vector3(0.8, 0.4, 0.06), b))
	_put("Lamp", _bxf(c + b * Vector3(-1.5, 1.6, -5.02), Vector3(0.8, 0.4, 0.06), b))
	_put("RedLamp", _bxf(c + b * Vector3(1.5, 1.7, 5.02), Vector3(0.8, 0.3, 0.06), b))
	_put("RedLamp", _bxf(c + b * Vector3(-1.5, 1.7, 5.02), Vector3(0.8, 0.3, 0.06), b))
	var xf := Transform3D(b, c)
	if rail_id != "":
		_stunt_rail(nm + "Rail", rail_id, "CAR ROOF", [xf * Vector3(0, 3.95, -2.0), xf * Vector3(0, 3.95, 3.2)], parent, INF, false, m_chrome, 0.09)
	for s: float in [-1.0, 1.0]:
		_edge(Vector3(s * 1.95, 3.8, -2.2), Vector3(s * 1.95, 3.8, 3.4), xf, "CAR ROOF", parent)


## A parked bus along `along` (30 x 8, roof 6.8): its roof rack a rail.
func _bus(nm: String, c: Vector3, along_x: bool, rail_id: String, display: String, livery: String, rack_off: float, g: Node) -> void:
	var hl := 15.0
	var hw := 4.0
	var y1 := 6.8
	var sx := hl if along_x else hw
	var sz := hw if along_x else hl
	_bx(nm, c.x - sx, c.x + sx, 0.5, y1, c.z - sz, c.z + sz, m_white, g, "metal")
	_vb(livery, c.x - sx - 0.05, c.x + sx + 0.05, 0.7, 2.4, c.z - sz - 0.05, c.z + sz + 0.05)
	_vb("Navy", c.x - sx - 0.06, c.x + sx + 0.06, 2.4, 2.7, c.z - sz - 0.06, c.z + sz + 0.06)
	for s: float in [-1.0, 1.0]:
		if along_x:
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
		else:
			_vb("WinDark", c.x + s * hw - 0.08, c.x + s * hw + 0.08, 3.3, 5.6, c.z - hl + 1.5, c.z + hl - 1.5)
			var wz := c.z - hl + 3.0
			while wz < c.z + hl - 2.0:
				_vb("WinFrame", c.x + s * hw - 0.1, c.x + s * hw + 0.1, 3.3, 5.6, wz - 0.12, wz + 0.12)
				wz += 3.4
			for wz2: float in [c.z - hl + 4.5, c.z + hl - 5.5]:
				_put("Wheel", Transform3D(Basis(Vector3.FORWARD, PI * 0.5) * Basis.from_scale(Vector3(1.25, 0.8, 1.25)), Vector3(c.x + s * (hw - 0.3), 1.25, wz2)))
			_vb("WinDark", c.x - hw + 0.6, c.x + hw - 0.6, 3.0, 5.8, c.z + s * hl - 0.08, c.z + s * hl + 0.08)
			_vb("Lamp", c.x - hw + 0.4, c.x - hw + 1.6, 1.2, 1.7, c.z + s * hl - 0.1, c.z + s * hl + 0.1)
			_vb("Lamp", c.x + hw - 1.6, c.x + hw - 0.4, 1.2, 1.7, c.z + s * hl - 0.1, c.z + s * hl + 0.1)
	var a: Vector3
	var e: Vector3
	if along_x:
		a = Vector3(c.x - hl + 1.5, y1 + 0.55, c.z + rack_off)
		e = Vector3(c.x + hl - 1.5, y1 + 0.55, c.z + rack_off)
		_curb(nm + "Vent", Vector3(c.x - 1.5, y1, c.z - rack_off * 0.6), 0.0, Vector3(9.0, 0.5, 3.0), m_steel, g, 0.6)
	else:
		a = Vector3(c.x + rack_off, y1 + 0.55, c.z - hl + 1.5)
		e = Vector3(c.x + rack_off, y1 + 0.55, c.z + hl - 1.5)
		_curb(nm + "Vent", Vector3(c.x - rack_off * 0.6, y1, c.z - 1.5), 0.0, Vector3(3.0, 0.5, 9.0), m_steel, g, 0.6)
	_stunt_rail(nm + "Rack", rail_id, display, [a, e], g, y1, false, m_chrome, 0.11)
	for s: float in [-1.0, 1.0]:
		if along_x:
			_edge(Vector3(c.x - hl, y1, c.z + s * hw), Vector3(c.x + hl, y1, c.z + s * hw), Transform3D.IDENTITY, "BUS ROOF EDGE", g)
		else:
			_edge(Vector3(c.x + s * hw, y1, c.z - hl), Vector3(c.x + s * hw, y1, c.z + hl), Transform3D.IDENTITY, "BUS ROOF EDGE", g)


## A collider's mesh isn't needed (an invisible wall, a fence's panel).
## A band round the outside of a box (x0..x1, z0..z1), y0..y1, `out` thick.
func _band(key: String, x0: float, x1: float, z0: float, z1: float, y0: float, y1: float, out := 0.1) -> void:
	_vb(key, x0 - out, x1 + out, y0, y1, z0 - out, z0 + 0.02)
	_vb(key, x0 - out, x1 + out, y0, y1, z1 - 0.02, z1 + out)
	_vb(key, x0 - out, x0 + 0.02, y0, y1, z0, z1)
	_vb(key, x1 - 0.02, x1 + out, y0, y1, z0, z1)


func _no_mesh(sb: Node) -> void:
	var m := sb.get_node_or_null("Mesh")
	if m:
		sb.remove_child(m)
		m.free()


## A solid iron railing fence (3.2 tall) a -> b on the ground (follows the
## hill), bars and finials. Its collision under "Terrain".
func _iron_fence(a: Vector3, b: Vector3, g: Node, h := 3.2) -> void:
	var d := b - a
	# (On the flat one long wall; over the hill short pieces that follow it.)
	var flat := minf(a.x, b.x) >= WX0 + 2.0
	var n := 1 if flat else maxi(1, int(Vector2(d.x, d.z).length() / 6.0))
	for i in n:
		var p0 := a.lerp(b, float(i) / n)
		var p1 := a.lerp(b, float(i + 1) / n)
		p0.y = _H(p0.x, p0.z) if p0.x < WX0 + 2.0 else a.y
		p1.y = _H(p1.x, p1.z) if p1.x < WX0 + 2.0 else b.y
		var dd := p1 - p0
		var bas := Basis.looking_at(Vector3(dd.x, 0, dd.z).normalized(), Vector3.UP)
		var sb := _solid_box("Fence", Vector3(0.25, h + 1.0, Vector2(dd.x, dd.z).length() + 0.1), Transform3D(bas, (p0 + p1) * 0.5 + Vector3.UP * (h * 0.5 - 0.5)), m_iron, g, "metal")
		_no_mesh(sb)
		for yy: float in [0.4, h - 0.4]:
			_rod("RodIron", p0 + Vector3.UP * yy, p1 + Vector3.UP * yy, 0.07)
		var m := int(Vector2(dd.x, dd.z).length() / 0.8)
		for j in m:
			var p := p0.lerp(p1, float(j) / maxf(m, 1))
			_rod("RodIron", p + Vector3.DOWN * 0.3, p + Vector3.UP * h, 0.045)
			if j % 8 == 0:
				_put("Iron", _bxf(p + Vector3.UP * h * 0.5, Vector3(0.3, h + 0.6, 0.3)))


func _features() -> void:
	_mats()
	var g := _group("Orange")
	_ground(g)
	_church(g)
	_center_road(g)
	_residential(g)
	_green(g)
	_civic(g)
	_route1(g)
	_station(g)
	_gas(g)
	_diner(g)
	_alleys(g)
	_west_row(g)
	_boundary(g)
	_far(g)
	_collectibles(g)
	_career(g)
	_sounds(g)
	_flush(g)
	var start := Marker3D.new()
	start.name = "Start"
	_start_xf = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-146.2, PORCH_Y + 0.6, AXIS_Z))
	start.transform = _start_xf
	_own(start, _root)
	_manager("StuntManager", "res://scripts/stunt/stunt_manager.gd", {
		"level_id": "orange", "bounds_polygon": PackedVector2Array([Vector2(-195, -128), Vector2(222, -128), Vector2(222, 128), Vector2(-195, 128)]), "level_name": "Orange Oval", "target_score": 45000,
		"music_track": "elm_city", "start_path": NodePath("../Start"), "kill_height": -25.0,
		"has_signature": true, "signature_name": "STATION CANOPY"})


# ================================================================ ground
func _ground(g0: Node) -> void:
	var g := _group("Ground", g0)
	# The hill's roads (on the terrain).
	_road_strip("CenterRoad", 0, 0, 1000, m_street, g)
	_road_strip("SouthLeg", 1, 0, 1000, m_street, g)
	_road_strip("NorthLeg", 2, 0, 1000, m_street, g)
	# The church forecourt (granite flags) and the paths round the church.
	_drape("Forecourt", -146.0, -118.0, -32.0, 8.0, m_flag, g, 0.07, "concrete", 2.0)
	# The flat town: streets, sidewalks, lots (all at 0, none overlapping).
	_floor("WestSt", Rect2(WX0, BZ0, WX1 - WX0, BZ1 - BZ0), 0.0, m_street, g, "asphalt")
	_floor("RearSt", Rect2(WX1, -126, RX0 - WX1, 14), 0.0, m_street, g, "asphalt")
	_floor("RearWalk", Rect2(WX1, BZ0, RX0 - WX1, 2), 0.0, m_sidewalk, g)
	_floor("Civic", Rect2(WX1, -112, RX0 - WX1, 52), 0.0, m_flag, g)
	_floor("NorthSt", Rect2(WX1, -60, RX0 - WX1, 12), 0.0, m_street, g, "asphalt")
	_floor("Green", Rect2(WX1, GZ0, GX1 - WX1, GZ1 - GZ0), 0.0, m_lawn, g, "grass")
	_floor("GreenWalk", Rect2(GX1, GZ0, RX0 - GX1, GZ1 - GZ0), 0.0, m_sidewalk, g)
	_floor("SouthSt", Rect2(WX1, GZ1, RX0 - WX1, 12), 0.0, m_street, g, "asphalt")
	_floor("WestLot", Rect2(WX1, 42, 32 - WX1, 62), 0.0, m_lot, g, "asphalt")
	_floor("RowWalk", Rect2(32, 42, RX0 - 32, 62), 0.0, m_sidewalk, g)
	_floor("LaneW", Rect2(WX1, 104, RX0 - WX1, 16), 0.0, m_street, g, "asphalt")
	_floor("LaneWalkW", Rect2(WX1, 120, RX0 - WX1, 8), 0.0, m_sidewalk, g)
	_floor("Route1", Rect2(RX0, BZ0, RX1 - RX0, BZ1 - BZ0), 0.0, m_asphalt, g, "asphalt")
	_floor("EastWalk", Rect2(RX1, BZ0, 8, BZ1 - BZ0), 0.0, m_sidewalk, g)
	_floor("StationEnds", Rect2(76, -112, 6, 12), 0.0, m_lot, g, "asphalt")
	_floor("StationEndE", Rect2(196, -112, BX1 - 196, 12), 0.0, m_lot, g, "asphalt")
	_floor("CommuterLot", Rect2(76, -100, BX1 - 76, 60), 0.0, m_lot, g, "asphalt")
	_floor("GasApron", Rect2(76, -40, 76, 70), 0.0, m_concrete, g)
	_floor("GasYard", Rect2(152, -40, BX1 - 152, 70), 0.0, m_concrete, g)
	_floor("DinerLot", Rect2(76, 30, 28, 74), 0.0, m_lot, g, "asphalt")
	_floor("Alleys", Rect2(104, 30, BX1 - 104, 74), 0.0, m_alley, g, "asphalt")
	_floor("LaneE", Rect2(76, 104, BX1 - 76, 16), 0.0, m_street, g, "asphalt")
	_floor("LaneWalkE", Rect2(76, 120, BX1 - 76, 8), 0.0, m_sidewalk, g)
	# Route 1's curbs: rolled granite, continuous, their tops grind.
	for x: float in [RX0 - 0.2, RX1 + 0.2]:
		for zr: Vector2 in [Vector2(-125.0, -64.0), Vector2(-44.0, 26.0), Vector2(46.0, 100.0)]:
			_curb("Curb", Vector3(x, 0, (zr.x + zr.y) * 0.5), 0.0, Vector3(1.3, 0.24, zr.y - zr.x), m_granite, g, 0.55)
			_edge(Vector3(x, 0.24, zr.x), Vector3(x, 0.24, zr.y), Transform3D.IDENTITY, "ROUTE 1 CURB", g)
	# Lane paint: double yellow, dashed lane lines, crosswalks, stop bars.
	var z := -124.0
	while z < 124.0:
		for dx: float in [-0.35, 0.35]:
			_put("YellowLine", _bxf(Vector3(54.0 + dx, 0.015, z + 2.0), Vector3(0.22, 0.02, 4.0)))
		if int(z) % 8 == 0:
			for lx: float in [47.0, 61.0]:
				_put("Line", _bxf(Vector3(lx, 0.015, z + 2.0), Vector3(0.2, 0.02, 3.0)))
		z += 4.0
	for cz: float in [-54.0, -12.0, 36.0, 112.0]:
		for k in 8:
			_put("Line", _bxf(Vector3(41.8 + k * 3.5, 0.016, cz), Vector3(1.6, 0.02, 5.0)))
	# Side-street centre lines.
	var x2 := WX1 + 2.0
	while x2 < RX0 - 2.0:
		for zc: float in [-119.0, -54.0, 36.0, 112.0]:
			_put("YellowLine", _bxf(Vector3(x2 + 1.5, 0.015, zc), Vector3(3.0, 0.02, 0.22)))
		x2 += 6.0
	x2 = RX1 + 10.0
	while x2 < BX1 - 4.0:
		_put("YellowLine", _bxf(Vector3(x2 + 1.5, 0.015, 112.0), Vector3(3.0, 0.02, 0.22)))
		x2 += 6.0
	var z2 := BZ0 + 3.0
	while z2 < BZ1 - 3.0:
		if absf(z2 - AXIS_Z) > 12.0:
			_put("YellowLine", _bxf(Vector3((WX0 + WX1) * 0.5, 0.015, z2 + 1.5), Vector3(0.22, 0.02, 3.0)))
		z2 += 6.0
	for k in 6:
		_put("Line", _bxf(Vector3(WX1 + 2.0, 0.016, AXIS_Z - 8.0 + k * 3.2), Vector3(4.0, 0.02, 1.5)))


# ================================================================ church hill
## The white meeting-house church on the plateau, facing east down Orange
## Center Road: the steeple (the town's landmark), the porch (the start),
## the steps and their two handrails (C), the burying ground, the parsonage.
func _church(g0: Node) -> void:
	var g := _group("ChurchHill", g0)
	var y := PLAT_Y
	var cz := AXIS_Z
	# The nave: x -188..-164, 20 wide, clapboard walls, a slate gable roof.
	_bx("Nave", -188.0, -164.0, y - 1.0, y + 14.0, cz - 10.0, cz + 10.0, m_clap, _terrain_group(g), "wood")
	_put("GableRoof", _bxf(Vector3(-176, y + 14.0 + 4.5, cz), Vector3(21.6, 9.0, 25.4), Basis(Vector3.UP, PI * 0.5)))
	_put("Gable", _bxf(Vector3(-176, y + 14.0 + 4.1, cz), Vector3(19.6, 8.2, 25.6), Basis(Vector3.UP, PI * 0.5)))
	_vb("Trim", -188.3, -163.7, y + 13.6, y + 14.2, cz - 10.3, cz + 10.3)
	for s: float in [-1.0, 1.0]:
		var kx := -185.0
		while kx < -165.0:
			var wc := Vector3(kx, y + 6.5, cz + s * 10.05)
			_put("WinFrame", _bxf(wc, Vector3(2.6, 7.4, 0.12)))
			_put("WinLit", _bxf(wc + Vector3(0, 0, s * 0.05), Vector3(2.0, 6.6, 0.06)))
			_put("Shutter", _bxf(wc + Vector3(-1.9, 0, s * 0.06), Vector3(0.9, 7.0, 0.08)))
			_put("Shutter", _bxf(wc + Vector3(1.9, 0, s * 0.06), Vector3(0.9, 7.0, 0.08)))
			kx += 6.0
	# The tower and steeple (x -164..-154): clock faces, the open belfry,
	# a tall white spire, the gilded weathervane.
	_bx("Tower", -164.0, -154.0, y - 1.0, y + 30.0, cz - 5.0, cz + 5.0, m_clap, _terrain_group(g), "wood")
	_vb("Trim", -164.3, -153.7, y + 29.4, y + 30.4, cz - 5.3, cz + 5.3)
	_vb("Trim", -164.3, -153.7, y + 14.0, y + 14.6, cz - 5.3, cz + 5.3)
	_bx("Belfry", -163.0, -155.0, y + 30.0, y + 38.0, cz - 4.0, cz + 4.0, m_clap, g, "wood")
	for s: float in [-1.0, 1.0]:
		_put("Dark", _bxf(Vector3(-159, y + 34.0, cz + s * 4.02), Vector3(4.0, 5.0, 0.06)))
		_put("Dark", _bxf(Vector3(-159 + s * 4.02, y + 34.0, cz), Vector3(0.06, 5.0, 4.0)))
	_vb("Trim", -163.4, -154.6, y + 37.6, y + 38.4, cz - 4.4, cz + 4.4)
	_bx("Lantern", -162.0, -156.0, y + 38.0, y + 42.0, cz - 3.0, cz + 3.0, m_clap, g, "wood")
	_own(_mi("Spire", _cyl(0.15, 22.0, 3.6, 8), m_white, Transform3D(Basis(Vector3.UP, PI / 8.0), Vector3(-159, y + 53.0, cz))), g)
	_rod("RodYellow", Vector3(-159, y + 63.5, cz), Vector3(-159, y + 67.0, cz), 0.08)
	_own(_mi("VaneBall", _sphere(0.5, 10), m_bronze, Transform3D(Basis.IDENTITY, Vector3(-159, y + 64.2, cz))), g)
	_put("Bronze", _bxf(Vector3(-159, y + 66.2, cz), Vector3(2.4, 0.5, 0.12)))
	for f: Vector3 in [Vector3(1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		var cc := Vector3(-159, y + 25.0, cz) + f * 5.06
		var bas := Basis.looking_at(-f, Vector3.UP)
		_own(_mi("Clock", _cyl(2.0, 0.1, -1.0, 24), _mat(Color(0.98, 0.95, 0.85), 0.5, 0.0, 0.6), Transform3D(bas * Basis(Vector3.RIGHT, PI * 0.5), cc)), g)
		_put("Iron", _bxf(cc + f * 0.1 + Vector3(0, 0.6, 0), Vector3(0.18, 1.4, 0.05), bas))
		_put("Iron", _bxf(cc + f * 0.1 + bas * Vector3(0.45, 0, 0), Vector3(1.0, 0.16, 0.05), bas))
		_put("Bronze", _bxf(cc - f * 0.03, Vector3(4.5, 4.5, 0.06), bas))
	# The door and the fanlight; the porch lamp.
	_put("Dark", _bxf(Vector3(-153.95, PORCH_Y + 3.2, cz), Vector3(0.1, 6.4, 4.0)))
	_put("WinLit", _bxf(Vector3(-153.9, PORCH_Y + 7.2, cz), Vector3(0.08, 1.4, 3.6)))
	_put("Trim", _bxf(Vector3(-153.85, PORCH_Y + 6.6, cz), Vector3(0.2, 0.4, 5.0)))
	_light("PorchLamp", Vector3(-150, PORCH_Y + 6.0, cz), Color(1.0, 0.78, 0.5), 1.4, 16.0, g)
	# The porch (granite, 3 m up) and the steps down to the forecourt with
	# their two brass handrails. The car starts on the porch facing east.
	_bx("Porch", -154.0, -144.0, y - 1.0, PORCH_Y, cz - 10.0, cz + 10.0, m_granite, g)
	_vb("Granite", -154.2, -143.8, PORCH_Y - 0.25, PORCH_Y + 0.02, cz - 10.2, cz + 10.2)
	var sw := 16.0
	_wedge("ChurchSteps", Vector3(-132.0, y, cz), Vector3(-144.0, PORCH_Y, cz), sw, m_granite, g, "concrete", y - 1.0, false)
	for k in 10:
		var t := (float(k) + 0.5) / 10.0
		_put("Dark" if k % 2 == 0 else "Granite", _bxf(Vector3(-144.0 + 12.0 * t, PORCH_Y - 3.0 * t + 0.02, cz), Vector3(0.45, 0.03, sw - 0.3), Basis(Vector3.FORWARD, atan2(3.0, 12.0))))
	for s: float in [-1.0, 1.0]:
		var hz := cz + s * (sw * 0.5 - 1.2)
		var pts := [Vector3(-151.0, PORCH_Y + 1.1, hz), Vector3(-144.0, PORCH_Y + 1.1, hz), Vector3(-132.0, y + 1.1, hz), Vector3(-130.0, y + 1.1, hz)]
		_stunt_rail("StepRail%d" % int(s + 1.0), "church_rail_%d" % int(s + 1.0), "CHURCH HANDRAIL", pts, g, INF, false, m_bronze, 0.1)
		for p: Vector3 in [Vector3(-150.5, 0, hz), Vector3(-144.0, 0, hz), Vector3(-138.0, 0, hz), Vector3(-131.0, 0, hz)]:
			var top := PORCH_Y + 1.1 if p.x <= -144.0 else lerpf(PORCH_Y, y, (p.x + 144.0) / 12.0) + 1.1
			var bot := PORCH_Y if p.x <= -144.0 else lerpf(PORCH_Y, y, clampf((p.x + 144.0) / 12.0, 0.0, 1.0))
			_rod("RodIron", Vector3(p.x, bot, hz), Vector3(p.x, top, hz), 0.07)
	# Porch edge: low granite curbs along the porch sides (the drop).
	for s: float in [-1.0, 1.0]:
		_edge(Vector3(-154.0, PORCH_Y, cz + s * 10.0), Vector3(-144.0, PORCH_Y, cz + s * 10.0), Transform3D.IDENTITY, "PORCH EDGE", g)
	# Four white columns and a pediment over the porch front? (Kept open:
	# the porch roof would cap the opening jump.) Urns either side.
	for s: float in [-1.0, 1.0]:
		_solid_cyl("Urn", 1.0, 1.4, Vector3(-145.0, PORCH_Y + 0.7, cz + s * 8.8), m_granite, g)
		_put("Leaf", _bxf(Vector3(-145.0, PORCH_Y + 1.9, cz + s * 8.8), Vector3(1.3, 0.9, 1.3)))
	# The old burying ground north of the church: a fieldstone wall, slate
	# headstones in rows, an old maple.
	var bg := Rect2(-188, -50, 36, 22)
	for e: Array in [[Vector2(bg.position.x, bg.position.y), Vector2(bg.end.x, bg.position.y)], [Vector2(bg.end.x, bg.position.y), Vector2(bg.end.x, bg.end.y - 7.0)],
			[Vector2(bg.position.x, bg.end.y), Vector2(bg.end.x - 7.0, bg.end.y)]]:
		_stone_wall("BuryingWall", e[0], e[1], g, 1.1, "burying_wall")
	var stones := StaticBody3D.new()
	stones.name = "Headstones"
	_own(stones, g)
	var hx := bg.position.x + 4.0
	while hx < bg.end.x - 3.0:
		var hz2 := bg.position.y + 4.0
		while hz2 < bg.end.y - 3.0:
			var tilt := Basis(Vector3.UP, rng.randf_range(-0.12, 0.12)) * Basis(Vector3.RIGHT, rng.randf_range(-0.1, 0.1))
			var hp := _on(hx, hz2)
			_put("Stone", _bxf(hp + Vector3(0, 0.7, 0), Vector3(1.6, 2.4, 0.3), tilt))
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(1.6, 2.4, 0.3)
			cs.shape = bs
			cs.transform = Transform3D(tilt, hp + Vector3(0, 0.7, 0))
			stones.add_child(cs)
			cs.owner = _root
			hz2 += 4.5
		hx += 6.0
	_tree(_on(-158, -36), 15.0, g)
	# The parsonage south of the church (a white colonial).
	_colonial(Vector3(-176, 0, 16), -PI * 0.5, Vector2(20, 12), Color(0.97, 0.96, 0.92), g, 7, true)
	_drape("ParsonageDrive", -170.0, -146.0, 13.0, 19.0, m_flag, g, 0.075)
	# Lamps and trees round the plateau; the hitching posts by the road.
	for p: Vector2 in [Vector2(-130, -30), Vector2(-130, 6), Vector2(-146, -30), Vector2(-146, 6)]:
		_lamp(_on(p.x, p.y), g, 7.0)
	for p: Vector2 in [Vector2(-186, -18), Vector2(-120, 20), Vector2(-121, -46), Vector2(-150, 24)]:
		_tree(_on(p.x, p.y), rng.randf_range(12.0, 15.0), g)
	_recovery("RecoverChurch", _on(-124, -24, 0.08), -PI * 0.5, g)
	_sfx_loop("HillWind", "res://assets/sfx/wind_loop.wav", Vector3(-160, PLAT_Y + 8.0, AXIS_Z), -26.0, 40.0, g)


## A low fieldstone wall from a to b (2D) on the ground, its top a rail
## when `rail_id` is set (one rail per call).
func _stone_wall(nm: String, a: Vector2, b: Vector2, g: Node, h := 1.0, rail_id := "", display := "STONE WALL") -> void:
	var d := b - a
	var n := maxi(1, int(d.length() / 3.0))
	var top: Array = []
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		top.append(_on(p.x, p.y, h + 0.12))
	for i in n:
		var p0: Vector3 = top[i]
		var p1: Vector3 = top[i + 1]
		var dd := p1 - p0
		var c := (p0 + p1) * 0.5 + Vector3.DOWN * (h * 0.5 + 0.12)
		var bas := Basis.looking_at(dd.normalized(), Vector3.UP)
		var sb := _solid_box(nm, Vector3(0.9, h + 0.6, dd.length() + 0.05), Transform3D(bas, c + Vector3.DOWN * 0.3), m_field, g)
		sb.set_meta("surface", "concrete")
	if rail_id != "":
		_stunt_rail(nm + "Top", rail_id + "_%d" % _wall_n, display, top, g, INF, false, _mat(Color(0.5, 0.47, 0.42), 0.9), 0.06)
		_wall_n += 1


var _wall_n := 0


## A clapboard colonial house: walls, a gable roof, a chimney, shuttered
## windows, a door and a porch light. `c` on the ground (its y from the
## hill), facing `yaw` (front -Z); size = width x depth.
func _colonial(c: Vector3, yaw: float, size: Vector2, col: Color, g: Node, i: int, big := false) -> void:
	var b := Basis(Vector3.UP, yaw)
	var hw := size.x * 0.5
	var hd := size.y * 0.5
	# The lowest corner sets the floor (the uphill side sinks in).
	var lo := INF
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var p := c + b * Vector3(sx * hw, 0, sz * hd)
			lo = minf(lo, _H(p.x, p.z) if p.x < WX0 + 2.0 else 0.0)
	var wall_h := 11.0 if big else 9.0
	var y0 := lo
	var mat := _clapboard(col)
	var sb := _solid_box("House%d" % i, Vector3(size.x, wall_h + 4.0, size.y), Transform3D(b, Vector3(c.x, y0 + wall_h * 0.5 - 2.0, c.z)), mat, g, "wood")
	sb.set_meta("surface", "wood")
	var top := y0 + wall_h
	var roof_h := size.y * 0.42
	_put("GableRoof", _bxf(Vector3(c.x, top + roof_h * 0.5, c.z), Vector3(size.x + 1.2, roof_h, size.y + 1.4), b))
	_put("Gable", _bxf(Vector3(c.x, top + roof_h * 0.5 - 0.12, c.z), Vector3(size.x - 0.4, roof_h - 0.25, size.y + 1.5), b))
	var ch := Vector3(c.x, 0, c.z) + b * Vector3(hw * 0.6, 0, 0)
	_put("Brick", _bxf(Vector3(ch.x, top + roof_h * 0.6, ch.z), Vector3(1.6, roof_h * 1.4 + 2.0, 1.6), b))
	var front := Vector3(c.x, y0, c.z) + b * Vector3(0, 0, -hd)
	var out := b * Vector3(0, 0, -1)
	var along := b * Vector3(1, 0, 0)
	_windows(front - along * hw, front + along * hw, out, 1.8, wall_h - 1.0, 4.5, 1.8, 2.6, 0.55, 4.4, true)
	_put("Dark", _bxf(front + out * 0.08 + Vector3.UP * 1.8, Vector3(2.0, 3.6, 0.08), b))
	_put("Lamp", _bxf(front + out * 0.3 + Vector3.UP * 3.9 + along * 1.6, Vector3(0.35, 0.5, 0.35)))
	var back := Vector3(c.x, y0, c.z) + b * Vector3(0, 0, hd)
	_windows(back + along * hw, back - along * hw, -out, 1.8, wall_h - 1.0, 4.5, 1.8, 2.6, 0.4, 4.4, true)


## A wheelie bin (solid) at p.
func _bin(p: Vector3, g: Node, col := Color(0.2, 0.42, 0.25)) -> void:
	_solid_cyl("Bin", 0.75, 1.9, p + Vector3(0, 0.95, 0), _mat(col, 0.6), g)
	_put("Dark", _bxf(p + Vector3(0, 1.95, 0), Vector3(1.6, 0.12, 1.6)))


## A white picket fence a -> b on the ground; its top rail grinds.
func _picket(nm: String, a: Vector2, b: Vector2, g: Node, rail_id: String) -> void:
	var d := b - a
	var n := maxi(1, int(d.length() / 2.0))
	var top: Array = []
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		top.append(_on(p.x, p.y, 1.5))
	for i in n:
		var p0: Vector3 = top[i]
		var p1: Vector3 = top[i + 1]
		var dd := p1 - p0
		var bas := Basis.looking_at(dd.normalized(), Vector3.UP)
		var sb := _solid_box(nm, Vector3(0.2, 2.2, dd.length() + 0.05), Transform3D(bas, (p0 + p1) * 0.5 + Vector3.DOWN * 1.0), m_white, _terrain_group(g), "wood")
		_no_mesh(sb)
		var k := 0.0
		while k < dd.length():
			var pp := p0 + dd.normalized() * k
			_put("White", _bxf(pp + Vector3.DOWN * 0.75, Vector3(0.22, 1.6, 0.12), bas))
			k += 0.5
		_put("White", _bxf((p0 + p1) * 0.5 + Vector3.DOWN * 0.45, Vector3(0.12, 0.18, dd.length()), bas))
	_stunt_rail(nm + "Rail", rail_id, "PICKET FENCE", top, g, INF, false, m_white, 0.07)


# ================================================================ Center Road
## Orange Center Road down the hill: fieldstone walls both sides (their
## tops grind) with driveway gaps, the bus shelter, three marked speed
## bumps, houses on the flanks.
func _center_road(g0: Node) -> void:
	var g := _group("CenterRoad", g0)
	var zn := AXIS_Z - 11.2
	var zs := AXIS_Z + 11.2
	# Walls: north side gaps at the driveways (x -104 and -82).
	_stone_wall("RoadWallN", Vector2(-116, zn), Vector2(-108, zn), g, 1.0, "road_wall_n")
	_stone_wall("RoadWallN", Vector2(-100, zn), Vector2(-86, zn), g, 1.0, "road_wall_n")
	_stone_wall("RoadWallN", Vector2(-78, zn), Vector2(-66, zn), g, 1.0, "road_wall_n")
	_stone_wall("RoadWallS", Vector2(-116, zs), Vector2(-108, zs), g, 1.0, "road_wall_s")
	_stone_wall("RoadWallS", Vector2(-100, zs), Vector2(-90, zs), g, 1.0, "road_wall_s")
	# Houses either side, their driveways down to the road.
	_colonial(Vector3(-104, 0, AXIS_Z - 31), PI, Vector2(16, 12), Color(0.95, 0.92, 0.82), g, 1)
	_colonial(Vector3(-82, 0, AXIS_Z - 31), PI, Vector2(15, 11), Color(0.62, 0.72, 0.8), g, 2)
	_colonial(Vector3(-104, 0, AXIS_Z + 31), 0.0, Vector2(16, 12), Color(0.82, 0.55, 0.48), g, 3)
	_drape("Drive1", -107.0, -101.0, AXIS_Z - 25.0, AXIS_Z - 11.0, m_concrete, g, 0.1)
	_drape("Drive2", -85.0, -79.0, AXIS_Z - 25.5, AXIS_Z - 11.0, m_concrete, g, 0.1)
	_drape("Drive3", -107.0, -101.0, AXIS_Z + 11.0, AXIS_Z + 25.0, m_concrete, g, 0.1)
	for p: Vector2 in [Vector2(-98, AXIS_Z - 13.6), Vector2(-96.6, AXIS_Z - 13.6), Vector2(-87, AXIS_Z + 13.6)]:
		_bin(_on(p.x, p.y), g, Color(0.2, 0.36, 0.62) if p.x < -97.0 else Color(0.2, 0.42, 0.25))
	# The bus shelter at the foot of the hill, on the green's west edge
	# facing West Street; its roof edge a rail.
	var sx0 := WX1 + 0.6
	var sx1 := WX1 + 5.8
	var sz0 := 6.0
	var sz1 := 20.0
	_bx("ShelterBase", sx0, sx1, -0.5, 0.2, sz0, sz1, m_slab, g)
	var roof_y := 5.2
	_bx("ShelterRoof", sx0 - 0.6, sx1 + 0.2, roof_y - 0.4, roof_y, sz0 - 0.4, sz1 + 0.4, _mat(Color(0.14, 0.4, 0.42), 0.45, 0.35), g, "metal")
	for px: float in [sx0 + 0.4, sx1 - 0.4]:
		for pz: float in [sz0 + 0.5, (sz0 + sz1) * 0.5, sz1 - 0.5]:
			_solid_cyl("ShelterPost", 0.22, roof_y - 0.2, Vector3(px, roof_y * 0.5 + 0.1, pz), m_iron, g)
	_solid_box("ShelterBack", Vector3(0.15, 3.6, sz1 - sz0 - 1.0), Transform3D(Basis.IDENTITY, Vector3(sx1 - 0.4, 2.2, (sz0 + sz1) * 0.5)), m_glass, g, "glass")
	_bx("ShelterBench", sx1 - 2.2, sx1 - 0.6, 0.2, 1.5, sz0 + 3.0, sz1 - 3.0, m_wood, g, "wood")
	_stunt_rail("ShelterRail", "bus_shelter", "BUS SHELTER", [Vector3(sx0 - 0.5, roof_y + 0.1, sz0 - 0.2), Vector3(sx0 - 0.5, roof_y + 0.1, sz1 + 0.2)], g, INF, false, m_steel, 0.09)
	_solid_cyl("StopPole", 0.14, 7.0, Vector3(WX1 + 0.4, 3.5, sz0 - 2.0), m_iron, g)
	_put("Navy", _bxf(Vector3(WX1 + 0.4, 6.4, sz0 - 2.0), Vector3(0.12, 1.4, 1.4)))
	_label("BUS", Vector3(WX1 + 0.32, 6.4, sz0 - 2.0), Vector3(-1, 0, 0), 60, Color(1.0, 0.9, 0.5), g)
	# Three marked speed bumps down the grade (yellow, black chevrons).
	for bx: float in [-108.0, -94.0, -78.0]:
		var bas := _slope_basis(bx, AXIS_Z, PI * 0.5)
		var c := _on(bx, AXIS_Z, -0.05)
		# (its ends ramp down to the road edge: a 0.6 m square end there, by
		# the stone walls, made a pocket a car sliding along the edge got
		# wedged in, Oct 11)
		var w := 9.9
		var wt := 8.6
		var pts := PackedVector3Array([Vector3(-w, 0, -1.7), Vector3(w, 0, -1.7), Vector3(-w, 0, 1.7), Vector3(w, 0, 1.7),
			Vector3(-wt, 0.62, -0.5), Vector3(wt, 0.62, -0.5), Vector3(-wt, 0.62, 0.5), Vector3(wt, 0.62, 0.5),
			Vector3(-w, -0.5, -1.7), Vector3(w, -0.5, -1.7), Vector3(-w, -0.5, 1.7), Vector3(w, -0.5, 1.7)])
		_hull_body("SpeedBump", pts, Transform3D(bas, c), m_yellow, g, "asphalt")
		var k := -wt + 0.6
		while k < wt - 0.4:
			_put("Dark", _bxf(c + bas * Vector3(k, 0.63, 0), Vector3(0.7, 0.02, 0.7), bas))
			k += 1.6
		for side: float in [-1.0, 1.0]:
			for j in 2:
				_put("YellowLine", _bxf(_on(bx + side * (4.5 + j * 2.4), AXIS_Z - 4.5, 0.11), Vector3(0.5, 0.03, 2.6), bas * Basis(Vector3.UP, 0.6)))
				_put("YellowLine", _bxf(_on(bx + side * (4.5 + j * 2.4), AXIS_Z + 4.5, 0.11), Vector3(0.5, 0.03, 2.6), bas * Basis(Vector3.UP, -0.6)))
	# Street lamps down the road, trees in the yards.
	for p: Vector2 in [Vector2(-112, AXIS_Z - 12.6), Vector2(-90, AXIS_Z + 12.6), Vector2(-70, AXIS_Z - 12.6)]:
		_lamp(_on(p.x, p.y), g, 7.5)
	for p: Vector2 in [Vector2(-92, AXIS_Z - 42), Vector2(-116, AXIS_Z - 44), Vector2(-70, AXIS_Z - 40), Vector2(-92, AXIS_Z + 42),
			Vector2(-76, AXIS_Z + 30), Vector2(-116, AXIS_Z + 46), Vector2(-68, AXIS_Z + 46), Vector2(-70, AXIS_Z - 56)]:
		_tree(_on(p.x, p.y), rng.randf_range(11.0, 15.0), g)
	for p: Vector2 in [Vector2(-96, AXIS_Z - 22), Vector2(-112, AXIS_Z - 22), Vector2(-96, AXIS_Z + 22), Vector2(-112, AXIS_Z + 22)]:
		_bush_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * 3.0), _on(p.x, p.y, -0.2)))


# ================================================================ residential
## The residential loop's two legs round the hill: houses on the inside
## of the turns, driveways and bins, parked cars, picket fences along the
## outside (their top rails grind), lamps.
func _residential(g0: Node) -> void:
	var g := _group("Residential", g0)
	var cols := [Color(0.95, 0.94, 0.88), Color(0.86, 0.78, 0.6), Color(0.6, 0.7, 0.78), Color(0.78, 0.5, 0.44), Color(0.72, 0.78, 0.62), Color(0.92, 0.86, 0.66)]
	var k := 10
	for s: float in [1.0, -1.0]:
		var zf := 112.0 if s > 0.0 else -118.0
		var cz := 74.0 if s > 0.0 else -80.0
		# Inside the turn (toward the hill): two houses facing the road.
		var spots: Array = [Vector2(-80, 90), Vector2(-112, 87), Vector2(-160, 66), Vector2(-162, 44)] if s > 0.0 else \
			[Vector2(-80, -96), Vector2(-112, -93), Vector2(-161, -70)]
		for p: Vector2 in spots:
			# Face the nearest point of the road.
			var r := _road_at(p.x, p.y)
			var ri: int = r[6]
			var si: int = r[7]
			var q: Vector2 = (_hroads[ri].pts as Array)[si]
			var f := Vector3(q.x - p.x, 0, q.y - p.y).normalized()
			_colonial(Vector3(p.x, 0, p.y), _yaw_of(f), Vector2(15, 11), cols[k % cols.size()], g, k)
			# A driveway from the house to the road.
			var dfront := p + Vector2(f.x, f.z) * 6.0
			var dend := q - Vector2(f.x, f.z) * 6.0
			var mid := (dfront + dend) * 0.5
			var ln := dfront.distance_to(dend)
			if ln > 2.0:
				_drive_strip("Driveway%d" % k, dfront, dend, 5.0, g)
			_bin(_on(mid.x + f.z * 4.0, mid.y - f.x * 4.0), g, Color(0.2, 0.36, 0.62) if k % 2 == 0 else Color(0.2, 0.42, 0.25))
			k += 1
		# Picket fence along the outside of the turn (a long rail).
		var rd: Dictionary = _hroads[1 if s > 0.0 else 2]
		var pts: Array = rd.pts
		var outward := signf(float(rd.slope[34]))
		var fence: Array = []
		for i in range(12, 49, 2):
			var p0: Vector2 = pts[i]
			var nn: Vector2 = rd.n[i]
			fence.append(p0 + nn * outward * (float(rd.hw) + 2.4))
		for j in range(0, fence.size() - 1, 12):
			var j1 := mini(j + 12, fence.size() - 1)
			var seg: Array = fence.slice(j, j1 + 1)
			_picket_path("Picket%d_%d" % [int(s), j], seg, g, "picket_%d_%d" % [int(s + 1.0), j])
		# Street lamps on the inside edge.
		for i in range(6, pts.size() - 6, 16):
			var p1: Vector2 = pts[i]
			var nn1: Vector2 = rd.n[i]
			var lp := p1 - nn1 * outward * (float(rd.hw) + 2.2)
			_lamp(_on(lp.x, lp.y), g, 7.5)
	# Trees in the yards of the hill.
	for p: Vector2 in [Vector2(-88, 92), Vector2(-120, 92), Vector2(-150, 52), Vector2(-176, 64), Vector2(-178, 92), Vector2(-122, 52),
			Vector2(-88, -98), Vector2(-120, -98), Vector2(-150, -62), Vector2(-176, -72), Vector2(-178, -100), Vector2(-124, -62),
			Vector2(-66, 66), Vector2(-66, 86), Vector2(-66, -76), Vector2(-66, -94)]:
		var r2 := _road_at(p.x, p.y)
		if bool(r2[0]) and float(r2[2]) < float(r2[5]) + 4.0:
			continue
		_tree(_on(p.x, p.y), rng.randf_range(11.0, 16.0), g)
	_recovery("RecoverLoopS", _on(-132.0, 96.0, 0.1), PI * 0.75, g)
	# Cars parked at the kerb on the flat ends of the residential streets.
	for e: Array in [[Vector3(-74.0, 0, 116.6), Color(0.85, 0.82, 0.75), "res_car_a"], [Vector3(-90.0, 0, 116.6), Color(0.3, 0.45, 0.65), ""],
			[Vector3(-80.0, 0, -122.6), Color(0.75, 0.3, 0.25), "res_car_b"]]:
		var cp: Vector3 = e[0]
		_parked_car("StreetCar", Vector3(cp.x, _H(cp.x, cp.z), cp.z), PI * 0.5, e[1], g, str(e[2]))


## A driveway: a concrete strip on the ground from a to b.
func _drive_strip(nm: String, a: Vector2, b: Vector2, w: float, g: Node) -> void:
	var d := (b - a)
	var n := maxi(1, int(d.length() / 2.0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var side := Vector2(-d.y, d.x).normalized() * w * 0.5
	for i in n:
		var p0 := a.lerp(b, float(i) / n)
		var p1 := a.lerp(b, float(i + 1) / n)
		var q := [_on(p0.x - side.x, p0.y - side.y, 0.04), _on(p0.x + side.x, p0.y + side.y, 0.04), _on(p1.x - side.x, p1.y - side.y, 0.04), _on(p1.x + side.x, p1.y + side.y, 0.04)]
		for t: Array in [[q[0], q[2], q[1]], [q[1], q[2], q[3]]]:
			var nrm := ((t[1] as Vector3) - (t[0] as Vector3)).cross((t[2] as Vector3) - (t[0] as Vector3)).normalized()
			if nrm.y < 0.0:
				nrm = -nrm
			for v: Vector3 in t:
				st.set_normal(nrm)
				st.set_uv(Vector2(v.x, v.z) * 0.1)
				st.add_vertex(v)
				# (4 cm up, its collision flush with the ground: it was 10 cm
				# up, a lip all round, Oct 11)
				faces.append(Vector3(v.x, v.y - 0.04, v.z))
	_mesh_body(nm, st.commit(), faces, m_concrete, g, "concrete")


## A picket fence along a path of 2D points (one rail).
func _picket_path(nm: String, pts2: Array, g: Node, rail_id: String) -> void:
	var top: Array = []
	for p: Vector2 in pts2:
		top.append(_on(p.x, p.y, 1.5))
	for i in top.size() - 1:
		var p0: Vector3 = top[i]
		var p1: Vector3 = top[i + 1]
		var dd := p1 - p0
		if dd.length() < 0.2:
			continue
		var bas := Basis.looking_at(dd.normalized(), Vector3.UP)
		var sb := _solid_box(nm, Vector3(0.2, 2.4, dd.length() + 0.08), Transform3D(bas, (p0 + p1) * 0.5 + Vector3.DOWN * 1.0), m_white, _terrain_group(g), "wood")
		_no_mesh(sb)
		var kk := 0.0
		while kk < dd.length():
			_put("White", _bxf(p0 + dd.normalized() * kk + Vector3.DOWN * 0.75, Vector3(0.22, 1.6, 0.12), bas))
			kk += 0.55
		_put("White", _bxf((p0 + p1) * 0.5 + Vector3.DOWN * 0.45, Vector3(0.12, 0.18, dd.length()), bas))
		_put("White", _bxf((p0 + p1) * 0.5 + Vector3.DOWN * 1.15, Vector3(0.12, 0.18, dd.length()), bas))
	_stunt_rail(nm + "Rail", rail_id, "PICKET FENCE", top, g, INF, false, m_white, 0.07)


# ================================================================ Orange Green
## The green: paved paths over slower grass, the gazebo (P on its eave
## rail), the planter launch toward it, the dry fountain (its rim a lip),
## the war memorial, a circuit of bench rails round the gazebo path.
func _green(g0: Node) -> void:
	var g := _group("OrangeGreen", g0)
	# The ring path round the gazebo and the paths out to the streets.
	_disc("GazeboRing", GAZ, 12.5, 18.5, 0.05, m_pavers, g, "concrete", 48, 0.4)
	var cxs := GX1
	var e: Array = [["PathW", Vector3(WX1, 0, AXIS_Z), GAZ + Vector3(-15.5, 0, -1.0), 0.06], ["PathE", GAZ + Vector3(15.5, 0, -1.0), Vector3(cxs, 0, AXIS_Z), 0.065],
		["PathN", GAZ + Vector3(0, 0, -15.5), Vector3(GAZ.x, 0, GZ0), 0.07], ["PathS", GAZ + Vector3(0, 0, 15.5), Vector3(GAZ.x, 0, GZ1), 0.075],
		["PathSW", Vector3(WX1 + 1.0, 0, GZ1 - 1.0), GAZ + Vector3(-11.5, 0, 11.5), 0.08], ["PathNE", GAZ + Vector3(11.5, 0, -11.5), Vector3(cxs - 1.0, 0, GZ0 + 1.0), 0.085],
		["PathNW", GAZ + Vector3(-11.5, 0, -11.5), Vector3(WX1 + 1.0, 0, GZ0 + 1.0), 0.09], ["PathSE", GAZ + Vector3(11.5, 0, 11.5), Vector3(cxs - 1.0, 0, GZ1 - 1.0), 0.095]]
	for p: Array in e:
		_path(str(p[0]), p[1], p[2], 7.0, float(p[3]), g)
	_gazebo(g)
	_fountain(g)
	_memorial(g)
	# The planter launch: a brick planter on the south-west path, its
	# sloped front and flat top aimed at the gazebo (the green line).
	var d := (GAZ - Vector3(WX1 + 1.0, 0, GZ1 - 1.0)).normalized()
	var lip := GAZ - d * 32.0
	var foot := lip - d * 10.2
	_kicker("PlanterLaunch", foot, _yaw_of(d), 9.0, 6.4, 3.6, m_brick, g, 1.2, "concrete")
	# Its flower beds: low brick boxes either side of the slope.
	for side: float in [-1.0, 1.0]:
		var bc := foot + d * 5.0 + Vector3(-d.z, 0, d.x) * side * 4.4
		_solid_box("PlanterBed", Vector3(2.4, 1.0, 10.0), Transform3D(Basis(Vector3.UP, _yaw_of(d)), bc + Vector3.UP * 0.5), m_brick, g)
		for k in 6:
			var pp := bc + d * (-4.0 + k * 1.6)
			_put("FlowerY" if k % 3 == 0 else ("FlowerR" if k % 3 == 1 else "FlowerW"), _bxf(pp + Vector3.UP * 1.2, Vector3.ONE * 0.55))
			_put("Leaf", _bxf(pp + Vector3.UP * 1.0, Vector3(0.7, 0.4, 0.7)))
	# Benches round the ring path (facing in), their front edges a circuit
	# of low rails between the paths.
	for k in 8:
		var a := deg_to_rad(22.5 + 45.0 * k)
		var p := GAZ + Vector3(sin(a), 0, cos(a)) * 21.0
		_bench(p, _yaw_of(GAZ - p), g, 6.0, "green_bench_%d" % k, "GREEN BENCH")
	# Trees round the edges (clear of the paths), lamps by the paths.
	for p: Vector3 in [Vector3(2.5, 0, 17.7), Vector3(-20.5, 0, -37.7), Vector3(-36.7, 0, -21.5), Vector3(-36.7, 0, 1.5), Vector3(-20.5, 0, 17.7),
			Vector3(-42, 0, -30), Vector3(24, 0, -2), Vector3(-2, 0, -44), Vector3(-24, 0, 26)]:
		_tree(p, rng.randf_range(12.0, 16.0), g)
	for p: Vector3 in [Vector3(-43, 0, -17), Vector3(25, 0, -17), Vector3(-14, 0, -45), Vector3(-4, 0, 27)]:
		_lamp(p, g, 7.0)
	_recovery("RecoverGreenW", Vector3(-38, 0.07, AXIS_Z), -PI * 0.5, g)
	_recovery("RecoverGreenE", Vector3(21, 0.07, AXIS_Z - 0.6), -PI * 0.5, g)


## A straight paved path on the lawn from a to b (y = its top).
func _path(nm: String, a: Vector3, b: Vector3, w: float, y: float, parent: Node) -> void:
	var d := Vector3(b.x - a.x, 0, b.z - a.z)
	var c := (a + b) * 0.5
	_solid_box(nm, Vector3(w, 0.5, d.length()), Transform3D(Basis(Vector3.UP, _yaw_of(d)), Vector3(c.x, y - 0.25, c.z)), m_pavers, parent)


## The white gazebo: an octagonal platform (ramps north, south, east and
## west), eight posts, balustrades on the diagonals, a cone roof whose eave
## ring is a rail (P on it), a lantern.
func _gazebo(g: Node) -> void:
	var top := GAZ_TOP
	var oct := PackedVector3Array()
	for k in 8:
		var a := deg_to_rad(22.5 + 45.0 * k)
		oct.append(Vector3(sin(a) * 9.6, 0, cos(a) * 9.6))
		oct.append(Vector3(sin(a) * 9.6, top, cos(a) * 9.6))
	_hull_body("GazeboFloor", oct, Transform3D(Basis.IDENTITY, GAZ), m_white, g, "wood")
	var deck := PackedVector3Array()
	for k in 8:
		var a := deg_to_rad(22.5 + 45.0 * k)
		deck.append(Vector3(sin(a) * 8.9, 0, cos(a) * 8.9))
		deck.append(Vector3(sin(a) * 8.9, 0.03, cos(a) * 8.9))
	_own(_mi("GazeboDeck", _hull_mesh(deck), m_wood, Transform3D(Basis.IDENTITY, GAZ + Vector3(0, top, 0))), g)
	for k in 4:
		var a := PI * 0.5 * k
		var f := Vector3(sin(a), 0, cos(a))
		_kicker("GazeboRamp%d" % k, GAZ + f * (8.85 + 6.0), _yaw_of(-f), 6.0, 6.5, top, m_wood, g, 0.0, "wood")
	var r := 8.6
	for k in 8:
		var a := deg_to_rad(22.5 + 45.0 * k)
		_solid_cyl("GazeboPost", 0.35, EAVE_Y - 0.3 - top, GAZ + Vector3(sin(a) * r, (top + EAVE_Y - 0.3) * 0.5, cos(a) * r), m_white, g)
	# Balustrades on the four diagonal sides.
	for k in 4:
		var a0 := deg_to_rad(22.5 + 90.0 * k)
		var a1 := deg_to_rad(67.5 + 90.0 * k)
		var p0 := GAZ + Vector3(sin(a0) * r, top, cos(a0) * r)
		var p1 := GAZ + Vector3(sin(a1) * r, top, cos(a1) * r)
		var dd := p1 - p0
		_solid_box("Balustrade", Vector3(0.3, 1.0, dd.length() - 0.6), Transform3D(Basis(Vector3.UP, _yaw_of(dd)), (p0 + p1) * 0.5 + Vector3.UP * 0.5), m_white, g, "wood")
		_rod("RodWhite", p0 + Vector3.UP * 1.05, p1 + Vector3.UP * 1.05, 0.14)
		var n := 7
		for j in n:
			var pp := p0.lerp(p1, (float(j) + 0.5) / n)
			_rod("RodWhite", pp + Vector3.UP * 0.1, pp + Vector3.UP * 1.0, 0.08)
	# The ring beam, the brackets, the cone roof (solid) and its eave rail.
	for k in 8:
		var a0 := deg_to_rad(22.5 + 45.0 * k)
		var a1 := deg_to_rad(22.5 + 45.0 * (k + 1))
		_rod("RodWhite", GAZ + Vector3(sin(a0) * r, EAVE_Y - 0.4, cos(a0) * r), GAZ + Vector3(sin(a1) * r, EAVE_Y - 0.4, cos(a1) * r), 0.3)
		var am := (a0 + a1) * 0.5
		_put("White", _bxf(GAZ + Vector3(sin(a0) * r, EAVE_Y - 1.2, cos(a0) * r), Vector3(0.25, 1.2, 1.4), Basis(Vector3.UP, a0)))
		_put("Trim", _bxf(GAZ + Vector3(sin(am) * (r + 1.3), EAVE_Y - 0.25, cos(am) * (r + 1.3)), Vector3(6.4, 0.3, 0.4), Basis(Vector3.UP, am)))
	var cone := PackedVector3Array()
	for k in 8:
		var a := deg_to_rad(22.5 + 45.0 * k)
		cone.append(Vector3(sin(a) * (EAVE_R + 0.4), 0, cos(a) * (EAVE_R + 0.4)))
	cone.append(Vector3(0, 4.6, 0))
	_hull_body("GazeboRoof", cone, Transform3D(Basis.IDENTITY, GAZ + Vector3(0, EAVE_Y - 0.2, 0)), _mat(Color(0.94, 0.94, 0.92), 0.6), g, "metal")
	# Copper standing seams down the roof.
	for k in 8:
		var a := deg_to_rad(22.5 + 45.0 * k)
		_rod("RodWhite", GAZ + Vector3(sin(a) * (EAVE_R + 0.4), EAVE_Y - 0.15, cos(a) * (EAVE_R + 0.4)), GAZ + Vector3(0, EAVE_Y + 4.45, 0), 0.12)
	_solid_cyl("Cupola", 1.4, 2.2, GAZ + Vector3(0, EAVE_Y + 5.0, 0), m_white, g)
	_own(_mi("CupolaCap", _cyl(0.1, 2.0, 1.8, 8), m_copper, Transform3D(Basis.IDENTITY, GAZ + Vector3(0, EAVE_Y + 7.1, 0))), g)
	_rod("RodYellow", GAZ + Vector3(0, EAVE_Y + 8.0, 0), GAZ + Vector3(0, EAVE_Y + 9.6, 0), 0.06)
	# (Its ends meet on the fountain side: from the planter you can grind
	# either way round to where you jump for the fountain.)
	var fa := atan2(FOUNT.x - GAZ.x, FOUNT.z - GAZ.z)
	var ring := _arc_pts(GAZ + Vector3(0, EAVE_Y, 0), EAVE_R, fa, fa + TAU, 48)
	_stunt_rail("GazeboEave", "gazebo_eave", "GAZEBO ROOF", ring, g, INF, false, _mat(Color(0.97, 0.97, 0.95), 0.4), 0.16)
	_put("Lamp", _bxf(GAZ + Vector3(0, EAVE_Y - 1.6, 0), Vector3(0.8, 1.0, 0.8)))
	_rod("RodIron", GAZ + Vector3(0, EAVE_Y - 0.2, 0), GAZ + Vector3(0, EAVE_Y - 1.1, 0), 0.05)
	_light("GazeboLamp", GAZ + Vector3(0, EAVE_Y - 2.4, 0), Color(1.0, 0.78, 0.5), 1.6, 14.0, g)
	# Bunting from the eave (string lights for the evening).
	for k in 8:
		var a0 := deg_to_rad(22.5 + 45.0 * k)
		var a1 := deg_to_rad(22.5 + 45.0 * (k + 1))
		for j in 5:
			var t := (float(j) + 0.5) / 5.0
			var pp := (GAZ + Vector3(sin(a0) * (EAVE_R - 0.6), EAVE_Y - 0.5, cos(a0) * (EAVE_R - 0.6))).lerp(GAZ + Vector3(sin(a1) * (EAVE_R - 0.6), EAVE_Y - 0.5, cos(a1) * (EAVE_R - 0.6)), t)
			_put("Globe", _bxf(pp + Vector3.DOWN * (0.5 * sin(t * PI)), Vector3.ONE * 0.22))


## The dry fountain: a tiled bowl, a granite rim (its top a lip you hold)
## with a gap toward the north-east path, a tiered centre.
func _fountain(g: Node) -> void:
	_disc("FountainBowl", FOUNT, 0.0, 8.0, 0.03, m_basin, g, "tile", 40, 0.3)
	var segs := 40
	var gap_a := atan2(GX1 - 1.0 - FOUNT.x, GZ0 + 1.0 - FOUNT.z)
	for i in segs:
		var a0 := TAU * float(i) / segs
		var a1 := TAU * float(i + 1) / segs
		var mid := (a0 + a1) * 0.5
		if absf(wrapf(mid - gap_a, -PI, PI)) < 0.24:
			continue
		var pts := PackedVector3Array()
		for a: float in [a0, a1]:
			var dv := Vector3(sin(a), 0, cos(a))
			pts.append(dv * 7.6)
			pts.append(dv * 9.4 + Vector3.UP * 1.0)
			pts.append(dv * 10.4 + Vector3.UP * 1.0)
			pts.append(dv * 12.6)
		_hull_body("Rim%d" % i, pts, Transform3D(Basis.IDENTITY, FOUNT + Vector3.UP * 0.02), m_granite, g)
	_ring_lip("FountainLip", "fountain_lip", "FOUNTAIN LIP", FOUNT + Vector3(0, 1.1, 0), 9.9, 44, g, gap_a + 0.3, gap_a + TAU - 0.3)
	_solid_cyl("FountainColumn", 2.2, 3.0, FOUNT + Vector3(0, 1.5, 0), m_granite, g)
	_solid_cyl("FountainUpper", 4.2, 0.7, FOUNT + Vector3(0, 3.35, 0), m_granite, g, 4.2)
	_solid_cyl("FountainFinial", 0.8, 2.4, FOUNT + Vector3(0, 4.9, 0), m_bronze, g, 0.5)
	_own(_mi("FinialBall", _sphere(0.8, 12), m_bronze, Transform3D(Basis.IDENTITY, FOUNT + Vector3(0, 6.4, 0))), g)
	for k in 8:
		var a := TAU * k / 8.0
		_put("Granite", _bxf(FOUNT + Vector3(sin(a) * 4.0, 3.7, cos(a) * 4.0), Vector3(1.1, 0.3, 1.1), Basis(Vector3.UP, a)))
	# Dry leaves in the bowl.
	for k in 18:
		var a := rng.randf() * TAU
		var rr := rng.randf_range(3.0, 7.0)
		_put("FlowerY", _bxf(FOUNT + Vector3(sin(a) * rr, 0.06, cos(a) * rr), Vector3(0.5, 0.04, 0.35), Basis(Vector3.UP, rng.randf() * TAU)))


## The war memorial: a granite base with ramps north and south (its edges
## ledges), the plinth and a tall column with a bronze figure on top.
func _memorial(g: Node) -> void:
	var c := MEM
	var h := 1.4
	_bx("MemorialBase", c.x - 7.0, c.x + 7.0, 0.0, h, c.z - 7.0, c.z + 7.0, m_granite, g)
	for s: float in [-1.0, 1.0]:
		_kicker("MemorialRamp%d" % int(s + 1.0), Vector3(c.x, 0, c.z + s * (7.0 + 6.0)), 0.0 if s > 0.0 else PI, 6.0, 8.0, h, m_granite, g, 0.0, "concrete")
	for s: float in [-1.0, 1.0]:
		_edge(Vector3(c.x + s * 7.0, h, c.z - 7.0), Vector3(c.x + s * 7.0, h, c.z + 7.0), Transform3D.IDENTITY, "MEMORIAL LEDGE", g)
	_vb("Granite", c.x - 7.2, c.x + 7.2, h - 0.2, h + 0.02, c.z - 7.2, c.z + 7.2)
	_bx("MemorialPlinth", c.x - 2.6, c.x + 2.6, h, h + 4.0, c.z - 2.6, c.z + 2.6, m_granite, g)
	_vb("Granite", c.x - 3.0, c.x + 3.0, h + 3.6, h + 4.3, c.z - 3.0, c.z + 3.0)
	_solid_cyl("MemorialColumn", 1.1, 10.0, c + Vector3(0, h + 9.3, 0), m_granite, g, 0.95)
	_own(_mi("Capital", _box(Vector3(2.8, 0.8, 2.8)), m_granite, Transform3D(Basis.IDENTITY, c + Vector3(0, h + 14.7, 0))), g)
	# The bronze figure: a soldier at rest (toy-simple).
	var fp := c + Vector3(0, h + 15.1, 0)
	_own(_mi("FigBody", _cyl(0.55, 2.6, 0.45, 10), m_bronze, Transform3D(Basis.IDENTITY, fp + Vector3(0, 1.3, 0))), g)
	_own(_mi("FigHead", _sphere(0.45, 10), m_bronze, Transform3D(Basis.IDENTITY, fp + Vector3(0, 2.95, 0))), g)
	_own(_mi("FigCap", _cyl(0.5, 0.25, 0.42, 10), m_bronze, Transform3D(Basis.IDENTITY, fp + Vector3(0, 3.35, 0))), g)
	_rod("Bronze", fp + Vector3(0.6, 0.2, 0.1), fp + Vector3(0.6, 3.6, 0.1), 0.09)
	for s: float in [-1.0, 1.0]:
		_put("Bronze", _bxf(fp + Vector3(s * 0.25, -0.1, 0), Vector3(0.35, 0.5, 0.8)))
	_label("1861 - 1865", c + Vector3(0, h + 2.4, 2.65), Vector3(0, 0, 1), 70, Color(0.9, 0.8, 0.55), g)
	for s: float in [-1.0, 1.0]:
		_put("FlowerR", _bxf(c + Vector3(s * 1.6, h + 0.3, 3.0), Vector3(0.9, 0.5, 0.5)))


# ================================================================ civic centre
## Town Hall (the columned portico up the dual stair rails, E in the crawl
## space under its platform, the ramped column bases at its front corners,
## a cupola) and the library (the book-drop wedge, the bike racks, the
## planters, the flagpole base).
func _civic(g0: Node) -> void:
	var g := _group("Civic", g0)
	# Town Hall: red brick, white trim, x -44..-4, z -112..-88.
	var x0 := -44.0
	var x1 := -4.0
	var z0 := -112.0
	var z1 := -88.0
	var h := 18.0
	_bx("TownHall", x0, x1, 0.0, h, z0, z1, m_brick, _terrain_group(g))
	_bx("TownHallRoof", x0 - 0.4, x1 + 0.4, h, h + 0.6, z0 - 0.4, z1 + 0.4, m_white, g)
	_vb("Trim", x0 - 0.3, x1 + 0.3, h - 1.6, h - 0.6, z0 - 0.3, z1 + 0.3)
	_vb("Trim", x0 - 0.15, x1 + 0.15, 0.0, 1.0, z0 - 0.15, z1 + 0.15)
	_windows(Vector3(x0, 0, z1), Vector3(-36.5, 0, z1), Vector3(0, 0, 1), 5.0, h - 2.0, 7.0, 2.4, 3.6, 0.6, 6.0, true)
	_windows(Vector3(-11.5, 0, z1), Vector3(x1, 0, z1), Vector3(0, 0, 1), 5.0, h - 2.0, 7.0, 2.4, 3.6, 0.6, 6.0, true)
	_windows(Vector3(-36, 0, z1), Vector3(-12, 0, z1), Vector3(0, 0, 1), 6.5, h - 2.0, 6.0, 2.4, 4.0, 0.7, 6.0)
	_windows(Vector3(x0, 0, z0), Vector3(x0, 0, z1), Vector3(-1, 0, 0), 5.0, h - 2.0, 6.0, 2.4, 3.6, 0.5, 6.0, true)
	_windows(Vector3(x1, 0, z1), Vector3(x1, 0, z0), Vector3(1, 0, 0), 5.0, h - 2.0, 6.0, 2.4, 3.6, 0.5, 6.0, true)
	_windows(Vector3(x1, 0, z0), Vector3(x0, 0, z0), Vector3(0, 0, -1), 5.0, h - 2.0, 6.0, 2.4, 3.6, 0.4, 6.0, true)
	# The cupola with its clock and a gilded dome.
	var cc := Vector3((x0 + x1) * 0.5, h + 0.6, (z0 + z1) * 0.5)
	_bx("CupolaBase", cc.x - 4.0, cc.x + 4.0, cc.y, cc.y + 4.0, cc.z - 4.0, cc.z + 4.0, m_white, g, "wood")
	_own(_mi("CupolaDrum", _cyl(2.8, 4.0, 2.8, 8), m_white, Transform3D(Basis.IDENTITY, cc + Vector3(0, 6.0, 0))), g)
	_own(_mi("CupolaDome", _sphere(2.9, 12), _mat(Color(0.86, 0.68, 0.3), 0.3, 0.8), Transform3D(Basis.from_scale(Vector3(1, 0.8, 1)), cc + Vector3(0, 8.2, 0))), g)
	_rod("RodYellow", cc + Vector3(0, 10.4, 0), cc + Vector3(0, 13.0, 0), 0.08)
	_own(_mi("HallClock", _cyl(1.6, 0.1, -1.0, 24), _mat(Color(0.98, 0.95, 0.85), 0.5, 0.0, 0.6), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), cc + Vector3(0, 2.0, 4.06))), g)
	for k in 8:
		var a := TAU * k / 8.0 + PI / 8.0
		_put("Dark", _bxf(cc + Vector3(sin(a) * 2.75, 6.0, cos(a) * 2.75), Vector3(1.0, 2.6, 0.1), Basis(Vector3.UP, a)))
	# The portico: a platform 4 m up on corner piers (the crawl space under
	# it is open east and west: E is in there), four columns, the
	# entablature and the pediment.
	var px0 := -36.0
	var px1 := -12.0
	var pz0 := z1
	var pz1 := -78.0
	_bx("PorticoDeck", px0, px1, HALL_Y - 0.6, HALL_Y, pz0, pz1, m_granite, g)
	_vb("Trim", px0 - 0.15, px1 + 0.15, HALL_Y - 0.7, HALL_Y - 0.5, pz0, pz1 + 0.15)
	for px: float in [px0 + 0.7, px1 - 0.7]:
		for pz: float in [pz0 + 0.7, pz1 - 0.7]:
			_bx("Pier", px - 0.7, px + 0.7, 0.0, HALL_Y - 0.6, pz - 0.7, pz + 0.7, m_granite, g)
	_put("Dark", _bxf(Vector3((px0 + px1) * 0.5, 1.7, pz0 + 0.1), Vector3(px1 - px0 - 3.0, 3.4, 0.1)))
	_light("CrawlLight", Vector3((px0 + px1) * 0.5, 2.6, (pz0 + pz1) * 0.5), Color(1.0, 0.75, 0.45), 1.2, 12.0, g)
	for px: float in [-35.0, -29.0, -19.0, -13.0]:
		_solid_cyl("Column", 0.8, 11.5, Vector3(px, HALL_Y + 5.75, pz1 - 1.4), m_white, g, 0.7)
		_vb("White", px - 1.0, px + 1.0, HALL_Y, HALL_Y + 0.5, pz1 - 2.4, pz1 - 0.4)
		_vb("White", px - 1.0, px + 1.0, HALL_Y + 11.0, HALL_Y + 11.5, pz1 - 2.4, pz1 - 0.4)
	_bx("Entablature", px0 - 1.0, px1 + 1.0, HALL_Y + 11.5, HALL_Y + 13.0, pz0, pz1 - 0.2, m_white, g)
	_put("Gable", _bxf(Vector3((px0 + px1) * 0.5, HALL_Y + 15.0, (pz0 + pz1) * 0.5), Vector3(px1 - px0 + 2.0, 4.0, pz1 - pz0 - 0.2)))
	_put("Gable", _bxf(Vector3((px0 + px1) * 0.5, HALL_Y + 15.05, (pz0 + pz1) * 0.5 + 0.1), Vector3(px1 - px0 + 1.0, 3.6, pz1 - pz0)))
	_label("TOWN HALL", Vector3((px0 + px1) * 0.5, HALL_Y + 12.25, pz1 - 0.15), Vector3(0, 0, 1), 150, Color(0.25, 0.2, 0.18), g)
	_put("Dark", _bxf(Vector3((px0 + px1) * 0.5, HALL_Y + 3.0, pz0 + 0.06), Vector3(4.0, 6.0, 0.08)))
	_put("WinLit", _bxf(Vector3((px0 + px1) * 0.5, HALL_Y + 7.0, pz0 + 0.07), Vector3(3.6, 1.6, 0.06)))
	_light("PorticoLamp", Vector3((px0 + px1) * 0.5, HALL_Y + 9.0, pz1 - 3.0), Color(1.0, 0.82, 0.55), 1.6, 18.0, g)
	# The stairs (a solid ramp with painted treads) and the dual stair rails.
	var sw := 20.0
	_wedge("HallStairs", Vector3((px0 + px1) * 0.5, 0.0, -64.0), Vector3((px0 + px1) * 0.5, HALL_Y, pz1), sw, m_granite, g, "concrete", 0.0, false)
	for k in 12:
		var t := (float(k) + 0.5) / 12.0
		_put("Dark" if k % 2 == 0 else "Granite", _bxf(Vector3((px0 + px1) * 0.5, HALL_Y * t + 0.02, -64.0 - 14.0 * t), Vector3(sw - 0.3, 0.03, 0.5), Basis(Vector3.RIGHT, atan2(HALL_Y, 14.0))))
	for s: float in [-1.0, 1.0]:
		var hx := (px0 + px1) * 0.5 + s * (sw * 0.5 - 1.4)
		var pts := [Vector3(hx, 1.1, -63.0), Vector3(hx, 1.1, -64.0), Vector3(hx, HALL_Y + 1.1, pz1), Vector3(hx, HALL_Y + 1.1, pz1 - 2.5)]
		_stunt_rail("HallRail%d" % int(s + 1.0), "hall_rail_%d" % int(s + 1.0), "TOWN HALL STAIR RAIL", pts, g, INF, false, m_bronze, 0.1)
		for zz: float in [-63.4, -68.0, -73.0, -77.6]:
			var t2 := clampf((-64.0 - zz) / 14.0, 0.0, 1.0)
			_rod("RodIron", Vector3(hx, HALL_Y * t2, zz), Vector3(hx, HALL_Y * t2 + 1.1, zz), 0.07)
	# The ramped column bases at the facade's outer bays: short curved
	# transitions up the brick (wall travel).
	for e: Array in [[-40.0, "HallBaseW"], [-8.0, "HallBaseE"]]:
		var bx: float = e[0]
		_quarter_pipe(str(e[1]), Vector3(bx, 0, z1 + 4.4), 0.0, 4.0, 6.5, m_granite, g, 82.0, 0.4, "concrete")
		_vb("White", bx - 1.6, bx + 1.6, 4.0, h - 1.6, z1 + 0.0, z1 + 0.5)
	# The library: cream brick, a pedimented door, x 6..36, z -112..-86.
	var lx0 := 6.0
	var lx1 := 36.0
	var lz0 := -112.0
	var lz1 := -86.0
	var lh := 14.0
	_bx("Library", lx0, lx1, 0.0, lh, lz0, lz1, m_brick3, _terrain_group(g))
	_bx("LibraryRoof", lx0 - 0.4, lx1 + 0.4, lh, lh + 0.5, lz0 - 0.4, lz1 + 0.4, m_roof, g)
	_vb("Trim", lx0 - 0.3, lx1 + 0.3, lh - 1.4, lh - 0.5, lz0 - 0.3, lz1 + 0.3)
	_windows(Vector3(lx0, 0, lz1), Vector3(17.5, 0, lz1), Vector3(0, 0, 1), 3.0, lh - 2.0, 5.5, 2.6, 7.0, 0.8, 8.0)
	_windows(Vector3(24.5, 0, lz1), Vector3(lx1, 0, lz1), Vector3(0, 0, 1), 3.0, lh - 2.0, 5.5, 2.6, 7.0, 0.8, 8.0)
	_windows(Vector3(lx1, 0, lz1), Vector3(lx1, 0, lz0), Vector3(1, 0, 0), 3.0, lh - 2.0, 6.0, 2.6, 7.0, 0.6, 8.0)
	_windows(Vector3(lx0, 0, lz0), Vector3(lx0, 0, lz1), Vector3(-1, 0, 0), 3.0, lh - 2.0, 6.0, 2.6, 7.0, 0.6, 8.0)
	_put("Dark", _bxf(Vector3(21, 2.6, lz1 + 0.06), Vector3(3.6, 5.2, 0.08)))
	_put("Gable", _bxf(Vector3(21, 7.6, lz1 + 0.4), Vector3(7.0, 2.2, 0.8)))
	_vb("White", 18.6, 19.4, 0.0, 6.4, lz1, lz1 + 0.6)
	_vb("White", 22.6, 23.4, 0.0, 6.4, lz1, lz1 + 0.6)
	_label("PUBLIC LIBRARY", Vector3(21, lh - 3.0, lz1 + 0.12), Vector3(0, 0, 1), 130, Color(0.3, 0.24, 0.18), g)
	# The book drop (a blue box with a sloped lid: the wedge) launching east
	# along the front over the bike racks (a long low rail).
	var bd := Vector3(0.0, 0, -76.0)
	_kicker("BookDrop", bd, -PI * 0.5, 6.0, 4.2, 2.4, _mat(Color(0.18, 0.32, 0.62), 0.5, 0.3), g, 1.4, "metal")
	_label("BOOK RETURN", bd + Vector3(4.0, 1.4, 2.15), Vector3(0, 0, 1), 50, Color(1, 1, 1), g)
	var rack := [Vector3(12.0, 1.05, -76.0), Vector3(28.0, 1.05, -76.0)]
	_stunt_rail("BikeRack", "bike_rack", "BIKE RACK", rack, g, 0.0, false, m_steel, 0.1)
	var rx := 12.5
	while rx < 28.0:
		_rod("RodSteel", Vector3(rx, 0, -76.6), Vector3(rx, 1.0, -76.6), 0.07)
		_rod("RodSteel", Vector3(rx, 0, -75.4), Vector3(rx, 1.0, -75.4), 0.07)
		_rod("RodSteel", Vector3(rx, 1.0, -76.6), Vector3(rx, 1.0, -75.4), 0.07)
		rx += 2.0
	# Planters (concrete, their top edges ledges) and the flagpole base.
	for e: Array in [[Vector3(33.0, 0, -68.0), Vector3(6.0, 1.2, 3.0)], [Vector3(16.0, 0, -66.0), Vector3(3.0, 1.2, 6.0)]]:
		var pc: Vector3 = e[0]
		var ps: Vector3 = e[1]
		_bx("Planter", pc.x - ps.x * 0.5, pc.x + ps.x * 0.5, 0.0, ps.y, pc.z - ps.z * 0.5, pc.z + ps.z * 0.5, m_slab, g)
		_edge(Vector3(pc.x - ps.x * 0.5, ps.y, pc.z - ps.z * 0.5), Vector3(pc.x + ps.x * 0.5, ps.y, pc.z - ps.z * 0.5), Transform3D.IDENTITY, "PLANTER LEDGE", g)
		_edge(Vector3(pc.x - ps.x * 0.5, ps.y, pc.z + ps.z * 0.5), Vector3(pc.x + ps.x * 0.5, ps.y, pc.z + ps.z * 0.5), Transform3D.IDENTITY, "PLANTER LEDGE", g)
		_edge(Vector3(pc.x - ps.x * 0.5, ps.y, pc.z - ps.z * 0.5), Vector3(pc.x - ps.x * 0.5, ps.y, pc.z + ps.z * 0.5), Transform3D.IDENTITY, "PLANTER LEDGE", g)
		_edge(Vector3(pc.x + ps.x * 0.5, ps.y, pc.z - ps.z * 0.5), Vector3(pc.x + ps.x * 0.5, ps.y, pc.z + ps.z * 0.5), Transform3D.IDENTITY, "PLANTER LEDGE", g)
		_bush_xf.append(Transform3D(Basis.from_scale(Vector3.ONE * 2.2), pc + Vector3(0, ps.y - 0.1, 0)))
	var fp := Vector3(2.0, 0, -65.0)
	_disc("FlagBase", fp, 0.0, 4.2, 1.0, m_granite, g, "concrete", 32, 1.0)
	_ring_lip("FlagBaseLip", "flag_base", "FLAGPOLE BASE", fp + Vector3(0, 1.08, 0), 4.0, 32, g)
	_kicker("FlagBaseRamp", fp + Vector3(4.2 + 4.0, 0, 0), PI * 0.5, 4.0, 3.6, 1.0, m_granite, g, 0.0, "concrete")
	_solid_cyl("FlagPole", 0.3, 26.0, fp + Vector3(0, 14.0, 0), m_chrome, g, 0.16)
	_own(_mi("PoleBall", _sphere(0.5, 10), m_bronze, Transform3D(Basis.IDENTITY, fp + Vector3(0, 27.2, 0))), g)
	for k in 7:
		_put("Red" if k % 2 == 0 else "White", _bxf(fp + Vector3(4.2, 25.3 - k * 0.55, 0), Vector3(7.6, 0.55, 0.06)))
	_put("Navy", _bxf(fp + Vector3(2.0, 24.5, 0.02), Vector3(3.2, 2.2, 0.08)))
	_recovery("RecoverCivic", Vector3(-24, 0.03, -56.0), PI, g)
	for p: Vector3 in [Vector3(-45.0, 0, -64), Vector3(38.5, 0, -74), Vector3(-1.0, 0, -100)]:
		_lamp(p, g, 7.0)
	_tree(Vector3(-1.0, 0, -108), 12.0, g)


# ================================================================ Route 1
## Route 1 down the east side of the green: cobra-head street lights, the
## traffic lights, the sign gantry (its top a high rail from the storefront
## roof to the diner), parked buses and cars at the curbs, the road closed
## at both ends of the arena (traffic keeps going out there).
func _route1(g0: Node) -> void:
	var g := _group("Route1", g0)
	for z: float in [-100.0, -72.0, -36.0, -2.0, 20.0, 52.0, 96.0]:
		_cobra(Vector3(RX0 - 1.2, 0, z), Vector3(1, 0, 0), g)
	for z: float in [-72.0, -38.0, -4.0, 30.0, 92.0]:
		_cobra(Vector3(RX1 + 1.2, 0, z), Vector3(-1, 0, 0), g)
	_light("RouteLightN", Vector3(54, 9.0, -80), Color(1.0, 0.62, 0.3), 1.4, 34.0, g)
	_light("RouteLightM", Vector3(54, 9.0, -12), Color(1.0, 0.62, 0.3), 1.4, 34.0, g)
	_light("RouteLightS", Vector3(54, 9.0, 60), Color(1.0, 0.62, 0.3), 1.4, 34.0, g)
	# Traffic lights: mast arms over the road at the two cross streets.
	for e: Array in [[Vector3(RX0 - 1.5, 0, -61.5), 1.0], [Vector3(RX1 + 1.5, 0, -46.5), -1.0], [Vector3(RX0 - 1.5, 0, 28.5), 1.0], [Vector3(RX1 + 1.5, 0, 43.5), -1.0]]:
		var p: Vector3 = e[0]
		var s: float = e[1]
		_solid_cyl("SignalPole", 0.35, 9.0, p + Vector3(0, 4.5, 0), m_iron, g)
		_rod("RodIron", p + Vector3(0, 8.6, 0), p + Vector3(s * 18.0, 8.6, 0), 0.16)
		for k in 2:
			var hp := p + Vector3(s * (8.0 + k * 7.0), 7.3, 0)
			_put("Yellow", _bxf(hp + Vector3(0, 0.3, 0), Vector3(0.8, 2.1, 0.8)))
			for zs: float in [-1.0, 1.0]:
				_put("RedLamp" if (k + int(s)) % 2 == 0 else "Dark", _bxf(hp + Vector3(0, 0.95, zs * 0.42), Vector3(0.5, 0.5, 0.05)))
				_put("Dark", _bxf(hp + Vector3(0, 0.3, zs * 0.42), Vector3(0.5, 0.5, 0.05)))
				_put("GreenLamp" if (k + int(s)) % 2 != 0 else "Dark", _bxf(hp + Vector3(0, -0.35, zs * 0.42), Vector3(0.5, 0.5, 0.05)))
	# The sign gantry over Route 1 at the storefront row: two posts, a box
	# truss, wordless green guide signs, its top rail from above the shop
	# roof across to the diner patio.
	for px: float in [RX0 - 1.8, RX1 + 3.0]:
		_solid_cyl("GantryPost", 0.55, GANT_Y - 0.8, Vector3(px, (GANT_Y - 0.8) * 0.5, GANT_Z), m_steel, g)
		_put("Concrete", _bxf(Vector3(px, 0.3, GANT_Z), Vector3(2.0, 0.6, 2.0)))
	_vb("Steel", 28.0, 78.0, GANT_Y - 1.6, GANT_Y - 1.4, GANT_Z - 0.7, GANT_Z + 0.7)
	_vb("Steel", 28.0, 78.0, GANT_Y - 0.35, GANT_Y - 0.15, GANT_Z - 0.7, GANT_Z + 0.7)
	var gx := 28.0
	while gx < 77.0:
		_rod("RodSteel", Vector3(gx, GANT_Y - 1.5, GANT_Z - 0.7), Vector3(gx + 1.5, GANT_Y - 0.25, GANT_Z - 0.7), 0.06)
		_rod("RodSteel", Vector3(gx, GANT_Y - 1.5, GANT_Z + 0.7), Vector3(gx + 1.5, GANT_Y - 0.25, GANT_Z + 0.7), 0.06)
		gx += 3.0
	_stunt_rail("GantryRail", "sign_gantry", "SIGN GANTRY", [Vector3(28.0, GANT_Y, GANT_Z), Vector3(78.0, GANT_Y, GANT_Z)], g, INF, false, m_chrome, 0.14)
	for e: Array in [[47.0, "ROUTE 1 NORTH", Color(0.08, 0.42, 0.22)], [61.0, "TOWN CENTER", Color(0.08, 0.42, 0.22)]]:
		var sx: float = e[0]
		_solid_box("GuideSign", Vector3(12.0, 4.0, 0.25), Transform3D(Basis.IDENTITY, Vector3(sx, GANT_Y - 3.6, GANT_Z - 0.9)), _mat(e[2], 0.6, 0.1), g, "metal")
		_label(str(e[1]), Vector3(sx, GANT_Y - 3.6, GANT_Z - 1.06), Vector3(0, 0, -1), 120, Color(1, 1, 1), g)
		_put("Line", _bxf(Vector3(sx, GANT_Y - 3.6, GANT_Z - 1.04), Vector3(11.4, 3.4, 0.02)))
	# Parked buses at the west curb (in front of the shops) and cars.
	# (In front of the diner: its roof is a way up onto the diner's.)
	_bus("ShopBus", Vector3(63.0, 0, 64.0), false, "shop_bus", "BUS ROOF RACK", "Teal", 1.8, g)
	for e: Array in [[Vector3(63.5, 0, -30), Color(0.85, 0.82, 0.75), "car_r1_a"], [Vector3(63.5, 0, 94), Color(0.75, 0.2, 0.2), "car_r1_b"],
			[Vector3(44.5, 0, -30), Color(0.25, 0.45, 0.7), "car_r1_c"], [Vector3(44.5, 0, 6), Color(0.95, 0.8, 0.35), ""]]:
		_parked_car("RouteCar", e[0], PI if (e[0] as Vector3).x > 54.0 else 0.0, e[1], g, str(e[2]))
	# The road closed at both ends: jersey barriers and sawhorses; Route 1
	# carries on over the railway bridge (north) and on south.
	for zb: float in [BZ0 + 2.0, BZ1 - 2.0]:
		var k := 0
		var bx := RX0 + 1.0
		while bx < RX1 - 1.0:
			_bx("Barrier", bx, bx + 3.6, 0.0, 1.6, zb - 0.6, zb + 0.6, m_slab, _terrain_group(g0))
			_put("Concrete", _bxf(Vector3(bx + 1.8, 0.25, zb), Vector3(3.6, 0.5, 1.6)))
			if k % 2 == 0:
				_put("Red", _bxf(Vector3(bx + 1.8, 1.25, zb - 0.62 * signf(zb)), Vector3(3.0, 0.3, 0.04)))
			bx += 3.6
			k += 1
		_label("ROAD CLOSED", Vector3(54.0, 3.2, zb - signf(zb) * 0.8), Vector3(0, 0, -signf(zb)), 130, Color(1.0, 0.55, 0.15), g)
		_put("White", _bxf(Vector3(54.0, 3.2, zb - signf(zb) * 0.7), Vector3(9.0, 1.6, 0.08)))
		_rod("RodWhite", Vector3(50.0, 0, zb - signf(zb) * 0.7), Vector3(50.0, 2.4, zb - signf(zb) * 0.7), 0.1)
		_rod("RodWhite", Vector3(58.0, 0, zb - signf(zb) * 0.7), Vector3(58.0, 2.4, zb - signf(zb) * 0.7), 0.1)
	# Benches and trash cans along the green's sidewalk.
	for p: Vector3 in [Vector3(34.0, 0, -36.0), Vector3(34.0, 0, 16.0)]:
		_bench(p, -PI * 0.5, g, 5.0)
	for p: Vector3 in [Vector3(36.0, 0, -22.0), Vector3(36.0, 0, 4.0)]:
		_solid_cyl("TrashCan", 0.8, 2.2, p + Vector3(0, 1.1, 0), m_navy, g)
		_put("Dark", _bxf(p + Vector3(0, 2.25, 0), Vector3(1.5, 0.1, 1.5)))
	_sfx_loop("Traffic", "res://assets/sfx/highway_loop.wav", Vector3(54, 3, BZ1 + 30.0), -18.0, 40.0, g)
	_sfx_loop("TrafficN", "res://assets/sfx/highway_loop.wav", Vector3(54, 3, BZ0 - 30.0), -18.0, 40.0, g)


# ================================================================ the station
## The train station: the track trench (a fall resets you at the platform
## stairs), the platform and its railing, the ticket machine (O in its
## collection hatch) and ramp, the stairs up to the high canopy (T on it,
## its front edge the signature rail), the commuter bus, the platform
## bench (laptop 2 under it), the commuter lot.
func _station(g0: Node) -> void:
	var g := _group("Station", g0)
	var tg := _terrain_group(g0)
	# The trench: ballast and two tracks, a drainage ditch with standing
	# water along the platform side, retaining walls, the tunnel portal
	# under Route 1 at its west end. It runs on east past the fence.
	var tz0 := -126.0
	var tz1 := -112.0
	_bx("Ballast", 76.0, 420.0, TR_Y - 1.0, TR_Y + 0.2, tz0, -115.0, m_ballast, g, "sand")
	_bx("Ditch", 76.0, 420.0, TR_Y - 1.6, TR_Y - 0.6, -115.0, tz1, m_ballast, g, "sand")
	var wm := MeshInstance3D.new()
	var wp := PlaneMesh.new()
	wp.size = Vector2(344.0, 3.0)
	wm.mesh = wp
	wm.material_override = m_water
	wm.position = Vector3(248.0, TR_Y - 0.75, -113.5)
	wm.name = "DitchWater"
	wm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(wm, g)
	for tzc: float in [-122.5, -117.8]:
		for s: float in [-1.0, 1.0]:
			_put("Steel", _bxf(Vector3(248.0, TR_Y + 0.38, tzc + s * 1.25), Vector3(344.0, 0.35, 0.25)))
		var sx := 77.0
		while sx < 420.0:
			_put("Plank", _bxf(Vector3(sx, TR_Y + 0.25, tzc), Vector3(0.9, 0.2, 3.8)))
			sx += 2.2
	_bx("TrenchFarWall", 76.0, 420.0, TR_Y - 1.6, 3.0, BZ0, tz0, m_granite, tg)
	_vb("Concrete", 76.0, 420.0, 3.0, 3.3, BZ0 - 0.2, tz0 + 0.2)
	_bx("TrenchWallW", 72.0, 76.0, TR_Y - 1.6, 0.0, tz0, tz1, m_granite, tg)
	_bx("TrenchLipW", 76.0, 82.0, TR_Y - 1.6, 0.0, tz1, tz1 + 0.6, m_granite, tg)
	_bx("TrenchLipE", 196.0, 420.0, TR_Y - 1.6, 0.0, tz1, tz1 + 0.6, m_granite, tg)
	_put("Dark", _bxf(Vector3(76.06, TR_Y + 3.0, -119.0), Vector3(0.1, 6.2, 11.0)))
	for k in 9:
		var a := PI * float(k) / 8.0
		_put("Granite", _bxf(Vector3(76.15, TR_Y + 6.0 + sin(a) * 1.2, -119.0 - cos(a) * 6.2), Vector3(0.3, 1.2, 1.6), Basis(Vector3.RIGHT, a)))
	# Fences along the open trench edges (west of the platform, east of it).
	for e: Array in [[Vector3(76.0, 0, tz1 + 0.3), Vector3(82.0, 0, tz1 + 0.3)], [Vector3(196.0, 0, tz1 + 0.3), Vector3(BX1, 0, tz1 + 0.3)]]:
		_iron_fence(e[0], e[1], tg, 2.4)
	# The drop: anything that falls in splashes down and is put back at the
	# foot of the platform stairs.
	var dr := Area3D.new()
	dr.name = "TrenchReset"
	dr.set_script(load("res://scripts/drop_reset.gd"))
	dr.set("size", Vector3(344.0, 2.6, tz1 - tz0))
	dr.set("kind", "fountain")
	dr.set("reset_to", Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(106.0, 0.6, -86.0)))
	dr.position = Vector3(248.0, TR_Y + 0.4, (tz0 + tz1) * 0.5)
	_own(dr, g)
	# The platform: 1.6 up, yellow edge strip, its track edge grinds.
	var px0 := 82.0
	var px1 := 196.0
	var pz0 := tz1
	var pz1 := -100.0
	_bx("Platform", px0, px1, TR_Y - 1.6, PLAT_TOP, pz0, pz1, m_concrete, g)
	_vb("Granite", px0, px1, PLAT_TOP - 0.3, PLAT_TOP + 0.02, pz1 - 0.6, pz1 + 0.05)
	_vb("Yellow", px0, px1, PLAT_TOP, PLAT_TOP + 0.02, pz0 + 0.3, pz0 + 1.3)
	_edge(Vector3(px0, PLAT_TOP, pz0), Vector3(px1, PLAT_TOP, pz0), Transform3D.IDENTITY, "PLATFORM EDGE", g)
	var tx := px0 + 0.5
	while tx < px1:
		_put("Dark", _bxf(Vector3(tx, PLAT_TOP + 0.025, pz0 + 0.8), Vector3(0.6, 0.02, 0.6)))
		tx += 1.2
	# Ramps: west end (from the sidewalk), the lot ramp, the east end.
	_wedge("PlatformRampW", Vector3(74.0, 0.0, -106.0), Vector3(px0, PLAT_TOP, -106.0), 12.0, m_concrete, g, "concrete", 0.0, false)
	_wedge("PlatformStairs", Vector3(106.0, 0.0, -92.0), Vector3(106.0, PLAT_TOP, pz1), 12.0, m_granite, g, "concrete", 0.0, false)
	for k in 6:
		var t := (float(k) + 0.5) / 6.0
		_put("Dark" if k % 2 == 0 else "Granite", _bxf(Vector3(106.0, PLAT_TOP * t + 0.02, -92.0 - 8.0 * t), Vector3(11.7, 0.03, 0.5), Basis(Vector3.RIGHT, atan2(PLAT_TOP, 8.0))))
	_wedge("PlatformRampE", Vector3(204.0, 0.0, -106.0), Vector3(px1, PLAT_TOP, -106.0), 12.0, m_concrete, g, "concrete", 0.0, false)
	# The lot-side railing (solid, its top a rail) in three runs.
	for e: Array in [[83.0, 96.0, "platform_rail_w"], [113.0, 176.0, "platform_rail_m"], [178.0, 195.5, "platform_rail_e"]]:
		var a: float = e[0]
		var b: float = e[1]
		var sb := _bx("PlatformFence", a, b, PLAT_TOP, PLAT_TOP + 1.1, pz1 + 0.15, pz1 + 0.45, m_steel, tg, "metal")
		_no_mesh(sb)
		_stunt_rail("PlatformRail_" + str(e[2]), str(e[2]), "PLATFORM RAIL", [Vector3(a, PLAT_TOP + 1.15, pz1 + 0.3), Vector3(b, PLAT_TOP + 1.15, pz1 + 0.3)], g, PLAT_TOP, false, m_steel, 0.1)
		var fx := a
		while fx < b:
			_rod("RodSteel", Vector3(fx, PLAT_TOP + 0.5, pz1 + 0.3), Vector3(minf(fx + 2.0, b), PLAT_TOP + 0.5, pz1 + 0.3), 0.04)
			fx += 2.0
	# The stairs up to the canopy (north half of the platform, rising west
	# from the platform's east end to the canopy's east end).
	var st_w := 6.0
	var sx0 := CAN_X1 + 24.0
	_wedge("CanopyStairs", Vector3(sx0, PLAT_TOP, -108.0), Vector3(CAN_X1, CAN_Y, -108.0), st_w, m_steel, g, "metal", PLAT_TOP - 0.1, false)
	for k in 24:
		var t := (float(k) + 0.5) / 24.0
		_put("Iron", _bxf(Vector3(sx0 + (CAN_X1 - sx0) * t, PLAT_TOP + (CAN_Y - PLAT_TOP) * t + 0.03, -108.0), Vector3(0.18, 0.05, st_w - 0.2), Basis(Vector3.BACK, -atan2(CAN_Y - PLAT_TOP, sx0 - CAN_X1))))
	for s: float in [-1.0, 1.0]:
		var hz := -108.0 + s * (st_w * 0.5 - 0.15)
		_rod("RodSteel", Vector3(sx0, PLAT_TOP + 1.1, hz), Vector3(CAN_X1, CAN_Y + 1.1, hz), 0.07)
		for k in 6:
			var t2 := float(k) / 5.0
			var hp := Vector3(sx0 + (CAN_X1 - sx0) * t2, PLAT_TOP + (CAN_Y - PLAT_TOP) * t2, hz)
			_rod("RodSteel", hp, hp + Vector3.UP * 1.1, 0.05)
	# The high canopy: a roof on posts down the platform; its front edge is
	# the signature rail, end to end; T sits on top.
	var cz0 := -111.0
	var cz1 := -101.0
	_bx("Canopy", CAN_X0, CAN_X1, CAN_Y - 0.6, CAN_Y, cz0, cz1, _mat(Color(0.16, 0.38, 0.4), 0.5, 0.35), g, "metal")
	_vb("Cream", CAN_X0 - 0.05, CAN_X1 + 0.05, CAN_Y - 1.5, CAN_Y - 0.6, cz1 - 0.3, cz1 + 0.05)
	_vb("Teal", CAN_X0, CAN_X1, CAN_Y - 0.02, CAN_Y + 0.02, cz0 + 0.5, cz1 - 0.5)
	_vb("Mint", CAN_X0, CAN_X1, CAN_Y - 0.95, CAN_Y - 0.8, cz1 + 0.06, cz1 + 0.12)
	_vb("Cream", CAN_X0 - 0.05, CAN_X1 + 0.05, CAN_Y - 1.1, CAN_Y - 0.6, cz0 - 0.05, cz0 + 0.3)
	var cpx := CAN_X0 + 6.0
	while cpx < CAN_X1:
		_solid_cyl("CanopyPost", 0.42, CAN_Y - 0.6 - PLAT_TOP, Vector3(cpx, (CAN_Y - 0.6 + PLAT_TOP) * 0.5, -106.0), m_cream, g)
		_rod("RodSteel", Vector3(cpx, CAN_Y - 2.2, -106.0), Vector3(cpx, CAN_Y - 0.65, cz1 + 0.4), 0.08)
		_rod("RodSteel", Vector3(cpx, CAN_Y - 2.2, -106.0), Vector3(cpx, CAN_Y - 0.65, cz0 - 0.4), 0.08)
		_put("CoolLamp", _bxf(Vector3(cpx + 6.0, CAN_Y - 0.64, -106.0), Vector3(3.0, 0.06, 1.0)))
		cpx += 12.0
	_stunt_rail("CanopyRail", "station_canopy", "STATION CANOPY", [Vector3(CAN_X0 + 0.5, CAN_Y + 0.25, SIG_Z), Vector3(CAN_X1 - 0.5, CAN_Y + 0.25, SIG_Z)], g, INF, true, null, 0.14)
	_edge(Vector3(CAN_X0, CAN_Y, cz0), Vector3(CAN_X1, CAN_Y, cz0), Transform3D.IDENTITY, "CANOPY EDGE", g)
	_light("CanopyLightW", Vector3(118, CAN_Y - 2.2, -104), Color(0.85, 0.93, 1.0), 1.3, 22.0, g)
	_light("CanopyLightE", Vector3(150, CAN_Y - 2.2, -104), Color(0.85, 0.93, 1.0), 1.3, 22.0, g)
	# Station signs hanging under the canopy, a clock.
	for sx2: float in [116.0, 152.0]:
		_put("Navy", _bxf(Vector3(sx2, CAN_Y - 2.4, -106.0), Vector3(6.0, 1.2, 0.12)))
		_label("ORANGE", Vector3(sx2, CAN_Y - 2.4, -105.92), Vector3(0, 0, 1), 90, Color(1, 1, 1), g)
		_rod("RodSteel", Vector3(sx2 - 2.5, CAN_Y - 1.8, -106.0), Vector3(sx2 - 2.5, CAN_Y - 0.6, -106.0), 0.04)
		_rod("RodSteel", Vector3(sx2 + 2.5, CAN_Y - 1.8, -106.0), Vector3(sx2 + 2.5, CAN_Y - 0.6, -106.0), 0.04)
	_own(_mi("StationClock", _cyl(1.0, 0.3, -1.0, 20), _mat(Color(0.98, 0.95, 0.85), 0.5, 0.0, 0.8), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(134.0, CAN_Y - 2.4, -106.0))), g)
	# The platform bench (laptop 2 under it) and a glass waiting shelter.
	_bench(Vector3(130.0, PLAT_TOP, -103.6), PI, g, 6.0, "platform_bench", "PLATFORM BENCH")
	_bench(Vector3(146.0, PLAT_TOP, -103.6), PI, g, 6.0)
	_bx("WaitShelterRoof", 86.0, 100.0, PLAT_TOP + 4.6, PLAT_TOP + 5.0, -111.0, -105.0, _mat(Color(0.16, 0.38, 0.4), 0.5, 0.35), g, "metal")
	for e: Array in [[86.0, 100.0, -111.0, -110.8], [86.0, 86.2, -111.0, -105.5], [99.8, 100.0, -111.0, -105.5]]:
		_bx("WaitGlass", e[0], e[1], PLAT_TOP, PLAT_TOP + 4.6, e[2], e[3], m_glass, g, "glass")
	_bx("WaitBench", 88.0, 98.0, PLAT_TOP, PLAT_TOP + 1.3, -110.6, -109.2, m_wood, g, "wood")
	_put("CoolLamp", _bxf(Vector3(93.0, PLAT_TOP + 4.55, -108.0), Vector3(8.0, 0.06, 0.8)))
	# The ticket machine (a giant, blue and white) with its access ramp
	# (the ticket ramp, along the platform rail) and its collection hatch
	# (a tunnel right through it: O is inside).
	var mx0 := 72.0
	var mx1 := 82.0
	var mz0 := -93.5
	var mz1 := -85.5
	var hz0 := -91.5
	var hz1 := -87.5
	var hh := 3.2
	var mh := 7.5
	var blue := _mat(Color(0.16, 0.34, 0.66), 0.45, 0.3)
	_bx("TicketMachineN", mx0, mx1, 0.0, mh, mz0, hz0, blue, _terrain_group(g), "metal")
	_bx("TicketMachineS", mx0, mx1, 0.0, mh, hz1, mz1, blue, _terrain_group(g), "metal")
	_bx("TicketMachineTop", mx0, mx1, hh, mh, hz0, hz1, blue, _terrain_group(g), "metal")
	_vb("White", mx0 - 0.05, mx1 + 0.05, mh - 0.5, mh, mz0 - 0.05, mz1 + 0.05)
	_vb("Dark", mx0 + 0.3, mx1 - 0.3, 0.02, 0.04, hz0, hz1)
	_put("CoolLamp", _bxf(Vector3((mx0 + mx1) * 0.5, hh - 0.04, (hz0 + hz1) * 0.5), Vector3(6.0, 0.06, 1.2)))
	_light("HatchLight", Vector3((mx0 + mx1) * 0.5, hh - 0.6, (hz0 + hz1) * 0.5), Color(0.7, 0.9, 1.0), 1.0, 7.0, g)
	# Its face (toward Route 1): a screen, keys, the ticket slot; the hatch
	# flap hinged up over each end of the tunnel.
	var fx2 := mx0 - 0.06
	_put("Teal", _bxf(Vector3(fx2, 5.4, -89.5), Vector3(0.08, 1.8, 3.4)))
	_own(_mi("Screen", _box(Vector3(0.06, 1.5, 3.0)), _mat(Color(0.4, 0.95, 0.85), 0.2, 0.0, 1.6), Transform3D(Basis.IDENTITY, Vector3(fx2 - 0.03, 5.4, -89.5))), g)
	for k in 9:
		_put("White", _bxf(Vector3(fx2 - 0.04, 3.8 + float(k / 3) * 0.32, -90.2 + float(k % 3) * 0.5), Vector3(0.06, 0.24, 0.36)))
	_put("Dark", _bxf(Vector3(fx2 - 0.04, 4.0, -87.9), Vector3(0.06, 0.3, 1.4)))
	_label("TICKETS", Vector3(fx2 - 0.1, 6.8, -89.5), Vector3(-1, 0, 0), 70, Color(1, 1, 1), g)
	for xe: float in [mx0, mx1]:
		var sgn := -1.0 if xe == mx0 else 1.0
		_put("Yellow", _bxf(Vector3(xe + sgn * 0.6, hh + 0.5, -89.5), Vector3(1.2, 0.12, 4.2), Basis(Vector3.FORWARD, sgn * 0.5)))
		_put("Dark", _bxf(Vector3(xe + sgn * 0.02, hh * 0.5, hz0 - 0.1), Vector3(0.05, hh, 0.2)))
		_put("Dark", _bxf(Vector3(xe + sgn * 0.02, hh * 0.5, hz1 + 0.1), Vector3(0.05, hh, 0.2)))
	# Its other faces: a route map, a timetable, stickers, vents, a light bar.
	_put("White", _bxf(Vector3(77.0, 5.0, mz1 + 0.05), Vector3(7.0, 3.4, 0.06)))
	_put("Teal", _bxf(Vector3(77.0, 5.0, mz1 + 0.08), Vector3(6.4, 2.8, 0.04)))
	for k in 5:
		_put("Yellow" if k % 2 == 0 else "Red", _bxf(Vector3(74.4 + k * 1.3, 5.0 + sin(k * 1.7) * 0.8, mz1 + 0.11), Vector3(0.9, 0.18, 0.03)))
	_label("ROUTES", Vector3(77.0, 6.9, mz1 + 0.12), Vector3(0, 0, 1), 60, Color(1, 1, 1), g)
	for k in 6:
		_put("Dark", _bxf(Vector3(74.0 + k * 1.2, 2.2, mz1 + 0.05), Vector3(0.7, 0.12, 0.04)))
	_put("White", _bxf(Vector3(77.0, 5.2, mz0 - 0.05), Vector3(6.0, 3.0, 0.06)))
	for k in 7:
		_put("Dark", _bxf(Vector3(77.0, 6.3 - k * 0.35, mz0 - 0.09), Vector3(5.0, 0.08, 0.03)))
	_put("CoolLamp", _bxf(Vector3(77.0, mh + 0.15, (mz0 + mz1) * 0.5), Vector3(9.4, 0.3, 0.6)))
	_put("Yellow", _bxf(Vector3(mx0 - 0.05, 1.0, -89.5), Vector3(0.05, 0.3, 4.6)))
	_kicker("TicketRamp", Vector3(72.0, 0, -97.0), -PI * 0.5, 10.0, 5.0, 2.4, blue, g, 0.0, "metal")
	for k in 4:
		_put("White", _bxf(Vector3(74.0 + k * 2.2, 0.24 * (2.0 + 2.2 * k) + 0.03, -97.0), Vector3(0.3, 0.02, 4.6), Basis(Vector3.BACK, atan2(2.4, 10.0))))
	# The commuter bus, alongside the canopy's far end (the line's last lock).
	_bus("CommuterBus", Vector3(159.0, 0, -95.0), true, "commuter_bus", "COMMUTER BUS ROOF", "Teal", -3.5, g)
	# The commuter lot: bays, parked cars, lot lights.
	_station_house(g)
	var cars: Array = [[92.0, -76.0], [106.0, -76.0], [120.0, -76.0], [134.0, -76.0], [114.0, -54.0], [128.0, -54.0], [162.0, -54.0], [176.0, -54.0], [190.0, -76.0]]
	var i := 0
	for c: Array in cars:
		_parked_car("LotCar%d" % i, Vector3(float(c[0]), 0, float(c[1])), 0.0 if i % 2 == 0 else PI, FUN[(i * 2 + 1) % FUN.size()], g, "lot_car_%d" % i if i % 3 == 0 else "")
		i += 1
	for rowz: float in [-76.0, -54.0]:
		var bx := 85.0
		while bx < 200.0:
			_put("Line", _bxf(Vector3(bx, 0.015, rowz), Vector3(0.2, 0.02, 10.0)))
			bx += 7.0
	for p: Vector3 in [Vector3(127, 0, -65), Vector3(171, 0, -65)]:
		_solid_cyl("LotPole", 0.3, 12.0, p + Vector3(0, 6.0, 0), m_steel, g)
		for s: float in [-1.0, 1.0]:
			_put("Steel", _bxf(p + Vector3(s * 1.6, 12.1, 0), Vector3(2.4, 0.4, 1.0)))
			_put("Sodium", _bxf(p + Vector3(s * 1.6, 11.88, 0), Vector3(2.0, 0.06, 0.8)))
	_light("LotLight", Vector3(149, 10.0, -65), Color(1.0, 0.64, 0.32), 1.3, 38.0, g)
	_recovery("RecoverCommuter", Vector3(150.0, 0.03, -66.0), -PI * 0.5, g)
	_recovery("RecoverStairs", Vector3(106.0, 0.03, -84.0), -PI * 0.5, g)


## The station house at the lot's west end: brick, a slate hip roof, a
## clock gable and the town's name over its door, lit windows.
func _station_house(g: Node) -> void:
	var x0 := 78.0
	var x1 := 100.0
	var z0 := -66.0
	var z1 := -46.0
	var h := 10.0
	_bx("StationHouse", x0, x1, 0.0, h, z0, z1, m_brick2, _terrain_group(g))
	_vb("Granite", x0 - 0.2, x1 + 0.2, 0.0, 1.2, z0 - 0.2, z1 + 0.2)
	_vb("Cream", x0 - 0.3, x1 + 0.3, h - 0.8, h, z0 - 0.3, z1 + 0.3)
	var roof := PackedVector3Array([Vector3(x0 - 1.2, h, z0 - 1.2), Vector3(x1 + 1.2, h, z0 - 1.2), Vector3(x0 - 1.2, h, z1 + 1.2), Vector3(x1 + 1.2, h, z1 + 1.2),
		Vector3(x0 + 6.0, h + 6.0, (z0 + z1) * 0.5), Vector3(x1 - 6.0, h + 6.0, (z0 + z1) * 0.5)])
	_own(_mi("StationRoof", _hull_mesh(roof), m_shingle), g)
	_windows(Vector3(x1, 0, z1), Vector3(x0, 0, z1), Vector3(0, 0, 1), 2.6, h - 1.0, 4.4, 2.2, 4.4, 0.85, 8.0)
	_windows(Vector3(x0, 0, z0), Vector3(x1, 0, z0), Vector3(0, 0, -1), 2.6, h - 1.0, 4.4, 2.2, 4.4, 0.85, 8.0)
	_windows(Vector3(x0, 0, z1), Vector3(x0, 0, z0), Vector3(-1, 0, 0), 2.6, h - 1.0, 5.0, 2.2, 4.4, 0.8, 8.0)
	_put("GableBrick", _bxf(Vector3(89.0, h + 2.2, z1 + 0.6), Vector3(9.0, 4.4, 1.2)))
	_own(_mi("HouseClock", _cyl(1.4, 0.12, -1.0, 24), _mat(Color(0.98, 0.95, 0.85), 0.5, 0.0, 0.8), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(89.0, h + 2.0, z1 + 1.25))), g)
	_put("Navy", _bxf(Vector3(89.0, h - 2.2, z1 + 0.12), Vector3(10.0, 1.4, 0.1)))
	_label("ORANGE", Vector3(89.0, h - 2.2, z1 + 0.2), Vector3(0, 0, 1), 120, Color(1, 0.92, 0.7), g)
	_bx("StationCanopy", x0 - 0.5, x1 + 0.5, 4.6, 5.0, z1, z1 + 4.0, _mat(Color(0.16, 0.38, 0.4), 0.5, 0.35), g, "metal")
	for px: float in [x0 + 0.5, (x0 + x1) * 0.5, x1 - 0.5]:
		_solid_cyl("StationPost", 0.2, 4.6, Vector3(px, 2.3, z1 + 3.6), m_iron, g)
	_put("Lamp", _bxf(Vector3(89.0, 4.55, z1 + 2.0), Vector3(16.0, 0.06, 0.6)))


# ================================================================ gas station
## The gas station: the pump canopy (its edges grind), the pump islands
## (pumps and utility boxes: precision gaps across, wide lanes between),
## the price pylon, the service bays (a drive-through bay with the lift
## ramp; the other with the laptop alcove at the back).
func _gas(g0: Node) -> void:
	var g := _group("GasStation", g0)
	var cx0 := 90.0
	var cx1 := 134.0
	var cz0 := -24.0
	var cz1 := 16.0
	_bx("PumpCanopy", cx0, cx1, PUMP_Y - 0.8, PUMP_Y, cz0, cz1, m_white, g, "metal")
	for e: Array in [[cx0 - 0.1, cx1 + 0.1, cz0 - 0.1, cz0 + 0.2], [cx0 - 0.1, cx1 + 0.1, cz1 - 0.2, cz1 + 0.1], [cx0 - 0.1, cx0 + 0.2, cz0, cz1], [cx1 - 0.2, cx1 + 0.1, cz0, cz1]]:
		_vb("Red", e[0], e[1], PUMP_Y - 1.2, PUMP_Y - 0.4, e[2], e[3])
	_vb("Mint", cx0 - 0.15, cx1 + 0.15, PUMP_Y - 1.32, PUMP_Y - 1.2, cz1 + 0.05, cz1 + 0.15)
	_vb("Mint", cx0 - 0.15, cx1 + 0.15, PUMP_Y - 1.32, PUMP_Y - 1.2, cz0 - 0.15, cz0 - 0.05)
	for e: Array in [[Vector3(cx0, PUMP_Y, cz0), Vector3(cx1, PUMP_Y, cz0)], [Vector3(cx0, PUMP_Y, cz1), Vector3(cx1, PUMP_Y, cz1)],
			[Vector3(cx0, PUMP_Y, cz0), Vector3(cx0, PUMP_Y, cz1)], [Vector3(cx1, PUMP_Y, cz0), Vector3(cx1, PUMP_Y, cz1)]]:
		_edge(e[0], e[1], Transform3D.IDENTITY, "CANOPY EDGE", g)
	var lx := cx0 + 4.0
	while lx < cx1 - 2.0:
		var lz := cz0 + 4.0
		while lz < cz1 - 2.0:
			_put("CoolLamp", _bxf(Vector3(lx, PUMP_Y - 0.83, lz), Vector3(1.6, 0.05, 1.6)))
			lz += 8.0
		lx += 8.0
	_light("CanopyLightN", Vector3(112, PUMP_Y - 1.6, -12), Color(0.9, 0.95, 1.0), 1.5, 22.0, g)
	_light("CanopyLightS", Vector3(112, PUMP_Y - 1.6, 6), Color(0.9, 0.95, 1.0), 1.5, 22.0, g)
	# The islands: a low rolled curb each, columns at the ends, two pumps
	# and two utility boxes (precision gaps between them).
	for ix: float in [101.0, 112.0, 123.0]:
		_curb("PumpIsland", Vector3(ix, 0, -4.0), 0.0, Vector3(2.6, 0.35, 20.0), m_slab, g, 0.3)
		for zc: float in [-13.5, 5.5]:
			_solid_cyl("CanopyColumn", 0.5, PUMP_Y - 0.8, Vector3(ix, (PUMP_Y - 0.8) * 0.5, zc), m_white, g)
			_vb("Red", ix - 0.55, ix + 0.55, 0.35, 1.4, zc - 0.55, zc + 0.55)
		for zc: float in [-6.0, -2.0]:
			_bx("Pump", ix - 1.0, ix + 1.0, 0.35, 4.6, zc - 0.7, zc + 0.7, m_white, g, "metal")
			_vb("Red", ix - 1.05, ix + 1.05, 3.6, 4.6, zc - 0.75, zc + 0.75)
			for s: float in [-1.0, 1.0]:
				_own(_mi("PumpScreen", _box(Vector3(0.05, 0.9, 0.9)), _mat(Color(0.5, 1.0, 0.85), 0.2, 0.0, 1.4), Transform3D(Basis.IDENTITY, Vector3(ix + s * 1.03, 2.9, zc))), g)
				_rod("RodIron", Vector3(ix + s * 1.05, 2.2, zc + 0.4), Vector3(ix + s * 1.3, 0.8, zc + 0.5), 0.07)
				_put("Dark", _bxf(Vector3(ix + s * 1.1, 1.9, zc - 0.3), Vector3(0.25, 0.7, 0.3)))
		for zc: float in [-10.5, 2.5]:
			_bx("UtilityBox", ix - 0.7, ix + 0.7, 0.35, 2.6, zc - 0.7, zc + 0.7, m_slab, g, "metal")
			_put("Yellow", _bxf(Vector3(ix, 1.6, zc - 0.72), Vector3(0.8, 0.5, 0.04)))
	# The price pylon by the sidewalk (a fixed sign: its cross bar locks).
	var pp := Vector3(73.0, 0, 22.0)
	_solid_cyl("PricePole", 0.45, 14.0, pp + Vector3(0, 7.0, 0), m_steel, g)
	_bx("PriceBoard", pp.x - 0.4, pp.x + 0.4, 9.0, 14.0, pp.z - 3.5, pp.z + 3.5, m_red, g, "metal")
	_vb("White", pp.x - 0.45, pp.x + 0.45, 9.3, 13.7, pp.z - 3.2, pp.z + 3.2)
	_label("GAS", pp + Vector3(-0.5, 12.8, 0), Vector3(-1, 0, 0), 150, Color(0.8, 0.12, 0.12), g)
	_label("3.49", pp + Vector3(-0.5, 10.6, 0), Vector3(-1, 0, 0), 180, Color(0.1, 0.1, 0.12), g)
	_rod("RodSteel", pp + Vector3(0, 8.2, -5.0), pp + Vector3(0, 8.2, 5.0), 0.12)
	_stunt_rail("PylonBar", "price_pylon", "PRICE SIGN", [pp + Vector3(0, 8.35, -5.0), pp + Vector3(0, 8.35, 5.0)], g, INF, false, m_steel, 0.12)
	# The service bays: x 152..192, z -30..18, roof 12.
	var bx0 := 152.0
	var bx1 := 192.0
	var bz0 := -30.0
	var bz1 := 18.0
	var wall := _mat(Color(0.93, 0.92, 0.88), 0.7)
	var door_h := 7.5
	# West face: two bay doors (A z -26..-12, B z -6..8).
	_bx("BayWallW1", bx0, bx0 + 0.6, 0.0, GAS_Y, bz0, -32.0 + 6.0, wall, _terrain_group(g))
	_bx("BayWallW2", bx0, bx0 + 0.6, 0.0, GAS_Y, -18.0 + 6.0, -12.0 + 6.0, wall, _terrain_group(g))
	_bx("BayWallW3", bx0, bx0 + 0.6, 0.0, GAS_Y, 2.0 + 6.0, bz1, wall, _terrain_group(g))
	_bx("BayLintel", bx0, bx0 + 0.6, door_h, GAS_Y, -32.0 + 6.0, 2.0 + 6.0, wall, _terrain_group(g))
	# East face: bay A open through (to the yard), bay B closed with the alcove.
	_bx("BayWallE1", bx1 - 0.6, bx1, 0.0, GAS_Y, bz0, -32.0 + 6.0, wall, _terrain_group(g))
	_bx("BayWallE2", bx1 - 0.6, bx1, 0.0, GAS_Y, -18.0 + 6.0, -7.0 + 6.0, wall, _terrain_group(g))
	_bx("BayWallE3", bx1 - 0.6, bx1, 0.0, GAS_Y, -3.0 + 6.0, bz1, wall, _terrain_group(g))
	_bx("BayLintelE", bx1 - 0.6, bx1, door_h, GAS_Y, -32.0 + 6.0, -18.0 + 6.0, wall, _terrain_group(g))
	_bx("AlcoveTop", bx1 - 0.6, bx1, 3.2, GAS_Y, -7.0 + 6.0, -3.0 + 6.0, wall, _terrain_group(g))
	_bx("Alcove", bx1, bx1 + 4.0, 0.0, 3.6, -7.6 + 6.0, -7.0 + 6.0, wall, g)
	_bx("Alcove2", bx1, bx1 + 4.0, 0.0, 3.6, -3.0 + 6.0, -2.4 + 6.0, wall, g)
	_bx("Alcove3", bx1 + 3.4, bx1 + 4.0, 0.0, 3.6, -7.0 + 6.0, -3.0 + 6.0, wall, g)
	_bx("AlcoveRoof", bx1, bx1 + 4.0, 3.2, 3.6, -7.6 + 6.0, -2.4 + 6.0, wall, g)
	_bx("AlcoveBench", bx1 + 1.6, bx1 + 3.4, 0.0, 0.3, -6.8 + 6.0, -3.2 + 6.0, m_wood, g, "wood")
	_put("Lamp", _bxf(Vector3(bx1 + 2.0, 3.15, -5.0 + 6.0), Vector3(1.2, 0.06, 1.2)))
	_light("AlcoveLight", Vector3(bx1 + 1.6, 2.4, -5.0 + 6.0), Color(1.0, 0.8, 0.5), 0.9, 6.0, g)
	_bx("BayWallN", bx0, bx1, 0.0, GAS_Y, bz0, bz0 + 0.6, wall, _terrain_group(g))
	_bx("BayWallS", bx0, bx1, 0.0, GAS_Y, bz1 - 0.6, bz1, wall, _terrain_group(g))
	_bx("BayDivider", bx0 + 0.6, bx1 - 0.6, 0.0, GAS_Y, -15.3 + 6.0, -14.7 + 6.0, wall, _terrain_group(g))
	_bx("BayRoof", bx0 - 0.3, bx1 + 0.3, GAS_Y - 0.6, GAS_Y, bz0 - 0.3, bz1 + 0.3, m_roof, _terrain_group(g))
	_band("Red", bx0, bx1, bz0, bz1, GAS_Y - 1.6, GAS_Y - 0.8, 0.1)
	_label("SERVICE", Vector3(bx0 - 0.15, GAS_Y - 1.2, -15.0 + 6.0), Vector3(-1, 0, 0), 160, Color(1, 1, 1), g)
	_label("1", Vector3(bx0 - 0.15, door_h + 1.4, -25.0 + 6.0), Vector3(-1, 0, 0), 120, Color(0.75, 0.12, 0.12), g)
	_label("2", Vector3(bx0 - 0.15, door_h + 1.4, -5.0 + 6.0), Vector3(-1, 0, 0), 120, Color(0.75, 0.12, 0.12), g)
	for e: Array in [[-25.0], [-5.0]]:
		var zc: float = e[0]
		_put("CoolLamp", _bxf(Vector3((bx0 + bx1) * 0.5, GAS_Y - 0.64, zc + 6.0), Vector3(14.0, 0.06, 1.2)))
		_put("Steel", _bxf(Vector3(bx0 + 0.65, door_h + 0.4, zc + 6.0), Vector3(0.2, 0.8, 14.0)))
		for k in 5:
			_put("Steel", _bxf(Vector3(bx0 + 1.2, door_h - 0.2 - k * 0.12, zc + 6.0), Vector3(0.6, 0.08, 13.6)))
	_light("BayLightA", Vector3(172, GAS_Y - 2.0, -25.0 + 6.0), Color(0.88, 0.94, 1.0), 1.4, 18.0, g)
	_light("BayLightB", Vector3(172, GAS_Y - 2.0, -5.0 + 6.0), Color(0.88, 0.94, 1.0), 1.4, 18.0, g)
	# Bay A: the lift ramp (a yellow-armed lift, its runways a launch).
	_kicker("LiftRamp", Vector3(160.0, 0, -25.0 + 6.0), -PI * 0.5, 8.0, 6.0, 2.6, _mat(Color(0.3, 0.32, 0.36), 0.5, 0.6), g, 6.0, "metal")
	for lx2: float in [169.0, 173.0]:
		for s: float in [-1.0, 1.0]:
			_solid_cyl("LiftPost", 0.35, 6.4, Vector3(lx2, 3.2, -25.0 + s * 4.6 + 6.0), m_yellow, g)
			_put("Yellow", _bxf(Vector3(lx2, 2.2, -25.0 + s * 3.6 + 6.0), Vector3(0.4, 0.3, 2.0)))
	# Bay B: a parked car up on stands, tool chests, tyres.
	_bx("ToolChest", 186.0, 191.4, 0.0, 3.0, 0.0 + 6.0, 1.4 + 6.0, m_red, g, "metal")
	_bx("ToolChest2", 186.0, 191.4, 0.0, 3.0, -14.6 + 6.0, -13.2 + 6.0, m_red, g, "metal")
	_parked_car("BayCar", Vector3(168.0, 0, -5.0 + 6.0), PI * 0.5, Color(0.3, 0.5, 0.75), g)
	for k in 4:
		_solid_cyl("Tyres", 1.2, 0.6 * (k + 1), Vector3(156.0 + k * 0.0, 0.3 * (k + 1), 6.5 - k * 2.6 + 6.0), m_rubber, g)
	# Air pump and ice box outside.
	_bx("AirPump", 145.0, 146.4, 0.0, 2.6, 8.0, 9.4, m_red, g, "metal")
	_bx("IceBox", 146.0, 150.0, 0.0, 2.6, -36.0, -34.0, m_white, g, "metal")
	_label("ICE", Vector3(148.0, 1.6, -33.95), Vector3(0, 0, 1), 80, Color(0.2, 0.5, 0.9), g)
	_recovery("RecoverGas", Vector3(143.0, 0.03, -18.0), PI * 0.5, g)
	_sfx_loop("GasHum", "res://assets/sfx/hum_loop.wav", Vector3(112, 6, -4), -20.0, 16.0, g)


# ================================================================ the diner
## The retro diner: stainless, mint and pink neon, an open counter route
## through it (doors at both ends), its roof rail (K), the patio tables
## (launches), the drive-through canopy (its sloped roof up onto the
## diner roof, with the lot kicker before it), the pylon sign (its arm
## locks), the cart corral.
func _diner(g0: Node) -> void:
	var g := _group("Diner", g0)
	var x0 := 88.0
	var x1 := 104.0
	var z0 := 44.0
	var z1 := 80.0
	var wh := DINER_Y - 0.6
	var steel := _mat(Color(0.8, 0.82, 0.86), 0.28, 0.85)
	# Walls: doors (7 wide, 4.4 high) at both ends lined up with the lane.
	_bx("DinerWallW", x0, x0 + 0.4, 0.0, wh, z0, z1, steel, _terrain_group(g), "metal")
	_bx("DinerWallE", x1 - 0.4, x1, 0.0, wh, z0, z1, steel, _terrain_group(g), "metal")
	for zz: Array in [[z0, z0 + 0.4], [z1 - 0.4, z1]]:
		_bx("DinerEndA", x0, 92.0, 0.0, wh, zz[0], zz[1], steel, _terrain_group(g), "metal")
		_bx("DinerEndB", 99.0, x1, 0.0, wh, zz[0], zz[1], steel, _terrain_group(g), "metal")
		_bx("DinerEndTop", 92.0, 99.0, 4.4, wh, zz[0], zz[1], steel, _terrain_group(g), "metal")
	_bx("DinerRoof", x0 - 0.3, x1 + 0.3, wh, DINER_Y, z0 - 0.3, z1 + 0.3, steel, g, "metal")
	for e: Array in [[Vector3(x0 - 0.3, DINER_Y, z0 - 0.3), Vector3(x1 + 0.3, DINER_Y, z0 - 0.3)], [Vector3(x0 - 0.3, DINER_Y, z1 + 0.3), Vector3(x1 + 0.3, DINER_Y, z1 + 0.3)],
			[Vector3(x0 - 0.3, DINER_Y, z0 - 0.3), Vector3(x0 - 0.3, DINER_Y, z1 + 0.3)], [Vector3(x1 + 0.3, DINER_Y, z0 - 0.3), Vector3(x1 + 0.3, DINER_Y, z1 + 0.3)]]:
		_edge(e[0], e[1], Transform3D.IDENTITY, "DINER ROOF EDGE", g)
	# The bands: red base, mint and pink neon, the windows down the front.
	_band("Red", x0, x1, z0, z1, 0.0, 1.2, 0.06)
	_vb("Mint", x0 - 0.12, x0 - 0.04, 1.3, 1.45, z0, z1)
	_vb("Pink", x0 - 0.12, x0 - 0.04, 4.75, 4.9, z0, z1)
	_vb("Mint", x1 + 0.04, x1 + 0.12, 1.3, 1.45, z0, z1)
	_vb("Pink", x1 + 0.04, x1 + 0.12, 4.75, 4.9, z0, z1)
	for zz2: float in [z0 - 0.12, z1 + 0.04]:
		_vb("Pink", x0, x1, 4.75, 4.9, zz2, zz2 + 0.08)
	# The window band down both long sides (warm inside), chrome mullions.
	for e: Array in [[x0 - 0.1, -1.0], [x1 + 0.1, 1.0]]:
		var wx: float = e[0]
		var sg: float = e[1]
		var wz := z0 + 1.6
		while wz < z1 - 2.0:
			_shop_xf.append(Transform3D(Basis(Vector3.UP, sg * PI * 0.5) * Basis.from_scale(Vector3(2.6, 2.3, 1.0)), Vector3(wx, 3.0, wz + 1.4)))
			_put("Chrome", _bxf(Vector3(wx - sg * 0.03, 3.0, wz), Vector3(0.08, 2.5, 0.22)))
			wz += 2.8
		_put("Chrome", _bxf(Vector3(wx - sg * 0.03, 1.75, (z0 + z1) * 0.5), Vector3(0.1, 0.12, z1 - z0)))
		_put("Chrome", _bxf(Vector3(wx - sg * 0.03, 4.25, (z0 + z1) * 0.5), Vector3(0.1, 0.12, z1 - z0)))
	# Fluted stainless below and above the windows, round corner posts, a
	# chrome band round the roof.
	for yy: float in [0.3, 0.55, 0.8, 1.05, 4.5, 4.75, 5.0, 5.25]:
		for e2: Array in [[x0 - 0.09, x0 - 0.09, z0, z1], [x1 + 0.09, x1 + 0.09, z0, z1], [x0, x1, z0 - 0.09, z0 - 0.09], [x0, x1, z1 + 0.09, z1 + 0.09]]:
			var ax: float = e2[0]
			var bx2: float = e2[1]
			var az: float = e2[2]
			var bz: float = e2[3]
			_put("Chrome", _bxf(Vector3((ax + bx2) * 0.5, yy, (az + bz) * 0.5), Vector3(maxf(bx2 - ax, 0.06), 0.07, maxf(bz - az, 0.06))))
	for cx: float in [x0, x1]:
		for cz2: float in [z0, z1]:
			_own(_mi("DinerCorner", _cyl(0.55, DINER_Y, -1.0, 12), steel, Transform3D(Basis.IDENTITY, Vector3(cx, DINER_Y * 0.5, cz2))), g)
	_vb("Chrome", x0 - 0.4, x1 + 0.4, DINER_Y - 0.15, DINER_Y + 0.25, z0 - 0.4, z0 - 0.25)
	_vb("Chrome", x0 - 0.4, x1 + 0.4, DINER_Y - 0.15, DINER_Y + 0.25, z1 + 0.25, z1 + 0.4)
	_vb("Chrome", x0 - 0.4, x0 - 0.25, DINER_Y - 0.15, DINER_Y + 0.25, z0 - 0.4, z1 + 0.4)
	_vb("Chrome", x1 + 0.25, x1 + 0.4, DINER_Y - 0.15, DINER_Y + 0.25, z0 - 0.4, z1 + 0.4)
	_label("DINER", Vector3(95.5, 7.4, z0 - 0.5), Vector3(0, 0, -1), 230, Color(1.0, 0.45, 0.72), g)
	_put("Dark", _bxf(Vector3(95.5, 7.4, z0 - 0.35), Vector3(10.0, 2.4, 0.15)))
	_label("DINER", Vector3(95.5, 7.4, z1 + 0.5), Vector3(0, 0, 1), 230, Color(1.0, 0.45, 0.72), g)
	_put("Dark", _bxf(Vector3(95.5, 7.4, z1 + 0.35), Vector3(10.0, 2.4, 0.15)))
	for zs: float in [z0 - 0.3, z1 + 0.3]:
		_rod("RodSteel", Vector3(91.0, DINER_Y, zs), Vector3(91.0, 8.6, zs), 0.08)
		_rod("RodSteel", Vector3(100.0, DINER_Y, zs), Vector3(100.0, 8.6, zs), 0.08)
	# Inside: the booths along the windows, the lane, the counter (its top
	# edge a rail), the kitchen behind; warm light.
	_bx("DinerFloor", x0 + 0.4, x1 - 0.4, 0.0, 0.04, z0 + 0.4, z1 - 0.4, _shader("res://shaders/grid.gdshader", {"base_color": Color(0.92, 0.9, 0.86), "line_color": Color(0.12, 0.12, 0.14), "cell_size": 1.0, "line_width": 0.5}), g, "tile")
	var bzk := z0 + 3.0
	while bzk < z1 - 4.0:
		_bx("Booth", x0 + 0.4, x0 + 3.2, 0.0, 1.4, bzk, bzk + 4.0, m_red, g, "wood")
		_vb("Chrome", x0 + 0.4, x0 + 2.6, 1.4, 1.6, bzk + 1.2, bzk + 2.8)
		bzk += 5.0
	_bx("Counter", 99.0, 101.6, 0.0, 1.8, z0 + 4.0, z1 - 4.0, _mat(Color(0.86, 0.3, 0.32), 0.5, 0.2), g, "wood")
	_vb("Chrome", 98.9, 101.7, 1.8, 1.95, z0 + 4.0, z1 - 4.0)
	_stunt_rail("CounterRail", "diner_counter", "DINER COUNTER", [Vector3(99.15, 2.0, z0 + 4.3), Vector3(99.15, 2.0, z1 - 4.3)], g, INF, false, m_chrome, 0.08)
	_bx("Kitchen", 101.6, x1 - 0.4, 0.0, 3.2, z0 + 0.4, z1 - 0.4, m_steel, g, "metal")
	_put("Lamp", _bxf(Vector3(95.5, wh - 0.05, (z0 + z1) * 0.5), Vector3(1.2, 0.06, z1 - z0 - 6.0)))
	_light("DinerInside", Vector3(95.5, wh - 1.2, (z0 + z1) * 0.5), Color(1.0, 0.82, 0.55), 1.6, 22.0, g)
	_sfx_loop("Jukebox", "res://assets/sfx/stage_tune_loop.wav", Vector3(95.5, 2.5, (z0 + z1) * 0.5), -16.0, 12.0, g)
	# The roof rail (K on it) down the middle.
	var rr := [Vector3(96.0, DINER_Y + 0.75, z0 + 3.0), Vector3(96.0, DINER_Y + 0.75, z1 - 3.0)]
	_stunt_rail("DinerRoofRail", "diner_roof", "DINER ROOF RAIL", rr, g, DINER_Y, false, m_chrome, 0.12)
	_curb("RoofVent", Vector3(100.5, DINER_Y, 50.0), 0.0, Vector3(3.0, 0.8, 4.0), m_steel, g, 0.5)
	_curb("RoofVent2", Vector3(91.0, DINER_Y, 74.0), 0.0, Vector3(3.0, 0.8, 4.0), m_steel, g, 0.5)
	# The patio: pavers, tables and umbrellas, two table launches.
	_curb("Patio", Vector3(82.0, 0, 62.0), 0.0, Vector3(12.0, 0.15, 36.0), m_pavers, g, 0.3)
	for e: Array in [[Vector3(82.0, 0.15, 76.0), 0.0], [Vector3(82.0, 0.15, 48.0), PI]]:
		var tp: Vector3 = e[0]
		_kicker("TableLaunch", tp, float(e[1]), 4.0, 3.6, 1.6, m_wood, g, 1.6, "wood")
	for tp2: Vector3 in [Vector3(82.0, 0.15, 62.0)]:
		_bx("PatioTable", tp2.x - 1.8, tp2.x + 1.8, 0.15, 2.4, tp2.z - 1.8, tp2.z + 1.8, m_wood, g, "wood")
		_rod("RodWhite", tp2 + Vector3.UP * 2.25, tp2 + Vector3.UP * 5.5, 0.08)
		_own(_mi("Umbrella", _cyl(0.2, 1.2, 3.0, 8), _mat(Color(1.0, 0.55, 0.72), 0.7), Transform3D(Basis(Vector3.RIGHT, PI), tp2 + Vector3.UP * 5.9)), g)
	# The drive-through: a lane under a canopy whose roof slopes up onto the
	# diner roof (a kicker you ride up), the order board, the lot kicker.
	var dz0 := z1
	var dz1 := 90.0
	var low := 3.8
	_slope_slab("DriveThruRoof", Vector3(96.0, low, dz1), Vector3(96.0, DINER_Y, dz0 + 0.3), x1 - x0 + 0.6, 0.35, _mat(Color(0.45, 0.88, 0.74), 0.5, 0.2), g, "metal")
	for px: float in [x0 + 0.4, x1 - 0.4]:
		_solid_cyl("DriveThruPost", 0.25, low - 0.35, Vector3(px, (low - 0.35) * 0.5, dz1 - 0.4), m_chrome, g)
	_vb("Pink", x0 - 0.3, x1 + 0.3, low - 0.5, low - 0.36, dz1 - 0.1, dz1 + 0.05)
	_bx("OrderBoard", 106.0, 106.6, 0.0, 3.6, 84.0, 88.0, m_dark, g, "metal")
	_own(_mi("Menu", _box(Vector3(0.06, 2.0, 3.4)), _mat(Color(1.0, 0.85, 0.5), 0.3, 0.0, 1.2), Transform3D(Basis.IDENTITY, Vector3(105.95, 2.4, 86.0))), g)
	_kicker("DriveThruKicker", Vector3(96.0, 0, 102.0), 0.0, 7.0, 6.0, 3.0, _mat(Color(0.95, 0.75, 0.2), 0.6, 0.2), g, 0.0, "metal")
	for k in 3:
		_put("YellowLine", _bxf(Vector3(96.0, 0.015, 103.5 - k * 0.0 + k * 0.8), Vector3(3.4, 0.02, 0.4)))
	# The pylon sign (its arm locks), lot paint, the cart corral, carts.
	var sp := Vector3(80.0, 0, 96.0)
	_solid_cyl("DinerPylon", 0.5, 14.0, sp + Vector3(0, 7.0, 0), m_chrome, g)
	_bx("DinerSign", sp.x - 0.5, sp.x + 0.5, 10.0, 14.0, sp.z - 5.0, sp.z + 5.0, _mat(Color(0.14, 0.18, 0.3), 0.5), g, "metal")
	_label("EAT", Vector3(sp.x - 0.55, 12.0, sp.z), Vector3(-1, 0, 0), 300, Color(0.45, 1.0, 0.8), g)
	_label("EAT", Vector3(sp.x + 0.55, 12.0, sp.z), Vector3(1, 0, 0), 300, Color(1.0, 0.45, 0.72), g)
	_vb("Pink", sp.x - 0.6, sp.x + 0.6, 9.8, 10.0, sp.z - 5.2, sp.z + 5.2)
	_vb("Mint", sp.x - 0.6, sp.x + 0.6, 14.0, 14.2, sp.z - 5.2, sp.z + 5.2)
	_rod("RodChrome", sp + Vector3(0, 8.6, -6.0), sp + Vector3(0, 8.6, 6.0), 0.14)
	_stunt_rail("PylonArm", "diner_pylon", "DINER SIGN", [sp + Vector3(0, 8.75, -6.0), sp + Vector3(0, 8.75, 6.0)], g, INF, false, m_chrome, 0.12)
	for zl: float in [92.0, 98.0]:
		_put("Line", _bxf(Vector3(90.0, 0.015, zl), Vector3(4.0, 0.02, 0.2)))
	# The cart corral (its rails) and giant carts.
	_cart_corral(Vector3(92.0, 0, 37.0), g)
	for e: Array in [[Vector3(80.0, 0, 40.0), 0.4], [Vector3(101.0, 0, 96.0), 2.2]]:
		_cart(e[0], float(e[1]), g)
	_recovery("RecoverDiner", Vector3(84.0, 0.03, 100.0), -PI * 0.5, g)


## A cart corral: two long rails on posts with a sign (the rails grind).
func _cart_corral(c: Vector3, g: Node) -> void:
	var ln := 14.0
	for s: float in [-1.0, 1.0]:
		var a := c + Vector3(-ln * 0.5, 1.4, s * 2.2)
		var b := c + Vector3(ln * 0.5, 1.4, s * 2.2)
		_stunt_rail("CorralRail%d" % int(s + 1.0), "cart_corral_%d" % int(s + 1.0), "CART CORRAL", [a, b], g, 0.0, false, m_chrome, 0.11)
		var sb := _bx("CorralSide", c.x - ln * 0.5, c.x + ln * 0.5, 0.0, 1.4, c.z + s * 2.2 - 0.1, c.z + s * 2.2 + 0.1, m_steel, _terrain_group(g), "metal")
		_no_mesh(sb)
		_rod("RodChrome", a + Vector3.DOWN * 0.7, b + Vector3.DOWN * 0.7, 0.06)
	_put("Navy", _bxf(c + Vector3(-ln * 0.5 - 0.3, 2.4, 0), Vector3(0.1, 1.4, 3.6)))
	_label("CARTS", c + Vector3(-ln * 0.5 - 0.4, 2.4, 0), Vector3(-1, 0, 0), 60, Color(1, 1, 1), g)
	for k in 3:
		_cart(c + Vector3(-3.6 + k * 2.6, 0, 0), PI * 0.5, g, k == 1)


## A giant shopping cart (wire basket on a frame, wheels): solid.
func _cart(p: Vector3, yaw: float, g: Node, solid := true) -> void:
	var b := Basis(Vector3.UP, yaw)
	var w := 1.7
	var l := 2.6
	var h0 := 1.0
	var h1 := 2.6
	if solid:
		var sb := _solid_box("Cart", Vector3(w * 2.0, h1 - 0.3, l * 2.0), Transform3D(b, p + Vector3.UP * (h1 * 0.5 + 0.15)), m_chrome, g, "metal")
		_no_mesh(sb)
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			_rod("RodChrome", p + b * Vector3(s * w, h0, t * l), p + b * Vector3(s * w * 1.1, h1, t * l * 1.1), 0.05)
			_put("Rubber", _bxf(p + b * Vector3(s * w * 0.9, 0.3, t * l * 0.9), Vector3(0.3, 0.6, 0.6), b))
	for k in 5:
		var yy := lerpf(h0, h1, float(k) / 4.0)
		var ww := w * lerpf(1.0, 1.1, float(k) / 4.0)
		var ll := l * lerpf(1.0, 1.1, float(k) / 4.0)
		for s: float in [-1.0, 1.0]:
			_rod("RodChrome", p + b * Vector3(-ww, yy, s * ll), p + b * Vector3(ww, yy, s * ll), 0.035)
			_rod("RodChrome", p + b * Vector3(s * ww, yy, -ll), p + b * Vector3(s * ww, yy, ll), 0.035)
	_rod("RodRed", p + b * Vector3(-w * 1.1, h1 + 0.4, l * 1.3), p + b * Vector3(w * 1.1, h1 + 0.4, l * 1.3), 0.09)
	_put("Steel", _bxf(p + b * Vector3(0, h0, 0), Vector3(w * 2.0, 0.08, l * 2.0), b))


# ================================================================ the alleys
## Behind the diner: the service alley and the brick blocks, the fire
## escape up E1's west wall (laptop 3 on its high landing), the dumpster
## launches (onto the fire escape, along the diner's roof edge), the block
## roofs (a kicker north to the service roof, a plank to E2), the loading
## dock and its ramp off the back lane.
func _alleys(g0: Node) -> void:
	var g := _group("Alleys", g0)
	# Block E1 (x 122..158, roof 15.5) and E2 (x 166..198, roof 12).
	_block("BlockE1", 122.0, 158.0, 38.0, 98.0, E1_Y, m_brick, g, "nsew", 6.0)
	_block("BlockE2", 166.0, 198.0, 38.0, 98.0, E2_Y, m_brick2, g, "nesw", 6.0)
	_shops(Vector3(122, 0, 38), Vector3(158, 0, 38), Vector3(0, 0, -1), ["BAKERY", "", "HARDWARE"], [Color(0.95, 0.55, 0.65), Color(0.3, 0.55, 0.8), Color(0.95, 0.65, 0.2)], g)
	_shops(Vector3(158, 0, 98), Vector3(122, 0, 98), Vector3(0, 0, 1), ["PIZZA", "BARBER"], [Color(0.85, 0.25, 0.2), Color(0.2, 0.45, 0.85)], g)
	_shops(Vector3(166, 0, 38), Vector3(198, 0, 38), Vector3(0, 0, -1), ["", "FLORIST"], [Color(0.4, 0.75, 0.45), Color(0.9, 0.5, 0.8)], g)
	# The fire escape on E1's west wall: the low landing (dumpster height),
	# a flight up to the high landing, a flight up to the roof.
	var fx0 := 118.0
	var fx1 := 122.0
	_bx("FireEscapeL1", fx0, fx1, 4.1, 4.5, 42.0, 54.0, m_iron, g, "metal")
	_slope_slab("FireEscapeF1", Vector3(120.0, 4.5, 54.0), Vector3(120.0, 10.0, 68.0), 4.0, 0.4, m_iron, g, "metal", false)
	_bx("FireEscapeL2", fx0, fx1, 9.6, 10.0, 68.0, 80.0, m_iron, g, "metal")
	_slope_slab("FireEscapeF2", Vector3(120.0, 10.0, 80.0), Vector3(120.0, E1_Y, 94.0), 4.0, 0.4, m_iron, g, "metal", false)
	_bx("FireEscapeTop", fx0, fx1, E1_Y - 0.4, E1_Y, 94.0, 98.0, m_iron, g, "metal")
	# (The rail turns east over the top landing onto the roof: you come off
	# it heading along the roof, not off the end of the building.)
	var fe := [Vector3(118.3, 5.6, 42.3), Vector3(118.3, 5.6, 54.0), Vector3(118.3, 11.1, 68.0), Vector3(118.3, 11.1, 80.0), Vector3(118.3, E1_Y + 1.1, 94.0),
		Vector3(119.3, E1_Y + 1.1, 95.4), Vector3(121.3, E1_Y + 1.1, 96.3), Vector3(124.5, E1_Y + 1.1, 96.5)]
	_stunt_rail("FireEscapeRail", "fire_escape", "FIRE ESCAPE RAIL", fe, g, INF, false, m_iron, 0.09)
	for i in fe.size() - 1:
		var a: Vector3 = fe[i]
		var b: Vector3 = fe[i + 1]
		var n := maxi(1, int(a.distance_to(b) / 2.0))
		for k in n + 1:
			var p := a.lerp(b, float(k) / n)
			_rod("RodIron", p + Vector3.DOWN * 1.1, p, 0.05)
		_rod("RodIron", a + Vector3.DOWN * 0.55, b + Vector3.DOWN * 0.55, 0.04)
	for zz: float in [43.0, 53.0, 69.0, 79.0]:
		_rod("RodIron", Vector3(118.3, 0.0 if zz < 60.0 else 4.5, zz), Vector3(118.3, 4.1 if zz < 60.0 else 9.6, zz), 0.07)
	_rod("RodIron", Vector3(119.2, 1.8, 47.0), Vector3(119.2, 4.1, 47.0), 0.05)
	_rod("RodIron", Vector3(120.8, 1.8, 47.0), Vector3(120.8, 4.1, 47.0), 0.05)
	for k in 6:
		_rod("RodIron", Vector3(119.2, 2.0 + k * 0.4, 47.0), Vector3(120.8, 2.0 + k * 0.4, 47.0), 0.035)
	# The dumpster launches: one onto the fire escape's low landing (from
	# the yard, heading south along the wall), one along the diner's roof
	# edge (from the back lane, heading north).
	var dgreen := _mat(Color(0.14, 0.36, 0.26), 0.55, 0.35)
	_kicker("DumpsterLaunch", Vector3(116.0, 0, 30.0), PI, 8.0, 4.0, 3.4, dgreen, g, 0.0, "metal")
	_kicker("DumpsterToDiner", Vector3(107.5, 0, 98.0), 0.0, 7.0, 4.4, 3.6, dgreen, g, 0.0, "metal")
	for e: Array in [[Vector3(116.0, 0, 38.0), PI], [Vector3(107.5, 0, 91.0), 0.0]]:
		var p: Vector3 = e[0]
		var bas := Basis(Vector3.UP, float(e[1]))
		_put("Iron", _bxf(p + bas * Vector3(0, 1.6, 0.4), Vector3(4.3, 3.2, 0.8), bas))
		for s: float in [-1.0, 1.0]:
			_put("Wheel", Transform3D(bas * Basis(Vector3.FORWARD, PI * 0.5) * Basis.from_scale(Vector3(0.4, 0.3, 0.4)), p + bas * Vector3(s * 1.8, 0.4, 0.6)))
	# Plain dumpsters and crates (along the walls: no slots).
	_bx("Dumpster", 158.5, 161.0, 0.0, 3.0, 56.0, 61.0, _mat(Color(0.2, 0.32, 0.6), 0.5, 0.4), g, "metal")
	_vb("Navy", 158.4, 161.1, 2.7, 3.1, 55.9, 61.1)
	_bx("Crates", 104.0, 107.0, 0.0, 2.6, 60.0, 66.0, m_wood, g, "wood")
	_bx("Crates2", 195.0, 198.0, 0.0, 2.4, 12.0, 16.0, m_wood, g, "wood")
	# Back doors with lamps, pipes, puddles.
	for p: Vector3 in [Vector3(121.95, 0, 60.0), Vector3(121.95, 0, 88.0), Vector3(158.05, 0, 80.0), Vector3(165.95, 0, 52.0)]:
		var out := Vector3(-1, 0, 0) if p.x < 140.0 or p.x > 165.0 else Vector3(1, 0, 0)
		_put("Dark", _bxf(p + Vector3.UP * 2.0 + out * 0.05, Vector3(0.08, 4.0, 2.4)))
		_put("Lamp", _bxf(p + Vector3.UP * 4.6 + out * 0.3, Vector3(0.5, 0.4, 0.5)))
	for p: Vector3 in [Vector3(112, 0, 62), Vector3(162, 0, 74), Vector3(150, 0, 22)]:
		_put("WinDark", _bxf(p + Vector3(0, 0.012, 0), Vector3(rng.randf_range(3, 5), 0.01, rng.randf_range(2, 3.5))))
	_rod("RodSteel", Vector3(121.7, 0.0, 84.0), Vector3(121.7, E1_Y, 84.0), 0.18)
	_rod("RodSteel", Vector3(166.3, 0.0, 44.0), Vector3(166.3, E2_Y, 44.0), 0.18)
	_light("AlleyLight", Vector3(112.0, 7.0, 66.0), Color(0.65, 0.78, 1.0), 1.3, 26.0, g)
	_light("AlleyLight2", Vector3(162.0, 6.0, 70.0), Color(1.0, 0.75, 0.5), 1.1, 22.0, g)
	# Roofs: the kicker on E1 north toward the service roof, AC units, a
	# plank down to E2, E2's billboard.
	var kd := Vector3(172.0 - 151.0, 0, -4.0 - 50.0).normalized()
	_kicker("RoofKickE1", Vector3(151.0, E1_Y, 50.0), _yaw_of(kd), 6.0, 6.0, 1.4, m_steel, g, 0.0, "metal")
	_kicker("RoofKickE2", Vector3(184.0, E2_Y, 52.0), 0.0, 6.0, 6.0, 1.4, m_steel, g, 0.0, "metal")
	for e: Array in [[Vector3(130, E1_Y, 70), Vector3(4, 2.4, 6)], [Vector3(150, E1_Y, 86), Vector3(5, 2.0, 4)], [Vector3(176, E2_Y, 60), Vector3(4, 2.4, 6)],
			[Vector3(188, E2_Y, 84), Vector3(5, 2.0, 4)], [Vector3(184, GAS_Y, -20), Vector3(5, 2.2, 5)], [Vector3(186, GAS_Y, 10), Vector3(4, 2.0, 4)], [Vector3(20, ROW_Y, 90), Vector3(4, 2.0, 5)], [Vector3(14, ROW_Y, 52), Vector3(4, 2.0, 4)]]:
		var c: Vector3 = e[0]
		var sz: Vector3 = e[1]
		_bx("ACUnit", c.x - sz.x * 0.5, c.x + sz.x * 0.5, c.y, c.y + sz.y, c.z - sz.z * 0.5, c.z + sz.z * 0.5, m_steel, g, "metal")
		_put("Dark", _bxf(c + Vector3(0, sz.y + 0.01, 0), Vector3(sz.x * 0.6, 0.02, sz.z * 0.6)))
		_edge(Vector3(c.x - sz.x * 0.5, c.y + sz.y, c.z - sz.z * 0.5), Vector3(c.x + sz.x * 0.5, c.y + sz.y, c.z - sz.z * 0.5), Transform3D.IDENTITY, "AC UNIT", g)
	_slope_slab("RoofPlank", Vector3(167.0, E2_Y, 70.0), Vector3(157.0, E1_Y, 70.0), 4.0, 0.3, m_wood, g, "wood")
	for e: Array in [[Vector3(122, E1_Y, 38), Vector3(158, E1_Y, 38)], [Vector3(122, E1_Y, 98), Vector3(158, E1_Y, 98)], [Vector3(158, E1_Y, 38), Vector3(158, E1_Y, 98)],
			[Vector3(166, E2_Y, 38), Vector3(198, E2_Y, 38)], [Vector3(166, E2_Y, 98), Vector3(198, E2_Y, 98)]]:
		_edge(e[0], e[1], Transform3D.IDENTITY, "ROOF EDGE", g)
	var bb := Vector3(182.0, E2_Y, 42.0)
	for s: float in [-1.0, 1.0]:
		_solid_cyl("BillboardLeg", 0.35, 6.0, bb + Vector3(s * 7.0, 3.0, 0), m_iron, g)
	_bx("Billboard", bb.x - 11.0, bb.x + 11.0, bb.y + 6.0, bb.y + 14.0, bb.z - 0.3, bb.z + 0.3, m_white, g, "metal")
	for k in 5:
		var col: String = ["Pink", "Mint", "Yellow", "Teal", "Red"][k]
		_put(col, _bxf(Vector3(bb.x - 8.0 + k * 4.0, bb.y + 10.0 + sin(k) * 1.5, bb.z - 0.35), Vector3(3.2, 3.2, 0.05), Basis(Vector3.BACK, k * 0.4)))
	_vb("Iron", bb.x - 11.0, bb.x + 11.0, bb.y + 5.6, bb.y + 6.0, bb.z - 1.6, bb.z + 0.3)
	for k in 4:
		_put("Lamp", _bxf(Vector3(bb.x - 8.0 + k * 5.3, bb.y + 5.9, bb.z - 1.4), Vector3(0.6, 0.3, 0.5)))
	# The loading dock behind E2 and its ramp up from the back lane.
	_bx("LoadingDock", 172.0, 192.0, 0.0, 3.0, 98.0, 104.0, m_concrete, g)
	_edge(Vector3(172, 3.0, 104), Vector3(192, 3.0, 104), Transform3D.IDENTITY, "DOCK EDGE", g)
	_wedge("DockRamp", Vector3(182.0, 0.0, 114.0), Vector3(182.0, 3.0, 104.0), 8.0, m_concrete, g, "concrete")
	for dx: float in [175.5, 182.0, 188.5]:
		_put("Steel", _bxf(Vector3(dx, 3.0 + 2.6, 97.95), Vector3(5.0, 5.2, 0.08)))
		for k in 10:
			_put("Iron", _bxf(Vector3(dx, 3.3 + k * 0.5, 97.9), Vector3(5.0, 0.05, 0.04)))
		_put("Rubber", _bxf(Vector3(dx - 2.8, 2.0, 104.05), Vector3(0.6, 1.0, 0.2)))
		_put("Rubber", _bxf(Vector3(dx + 2.8, 2.0, 104.05), Vector3(0.6, 1.0, 0.2)))
	for k in 4:
		_put("YellowLine", _bxf(Vector3(182.0, 0.015, 116.0 + k * 1.0), Vector3(7.0, 0.02, 0.4)))
	for e: Array in [[Vector3(140.0, 0, 117.2), Color(0.95, 0.8, 0.35)], [Vector3(206.0, 0, 117.2), Color(0.4, 0.75, 0.5)]]:
		_parked_car("LaneCar", e[0], -PI * 0.5, e[1], g, "")
	_sfx_loop("AlleyDrips", "res://assets/sfx/drips_loop.wav", Vector3(113, 2, 70), -22.0, 12.0, g)


# ================================================================ west row
## The storefront row on Route 1's west side (awnings, a roof level with
## the parking deck behind it), the service alley, the parking deck (its
## ramp, columns, parapet rails) and the bridge across to the shop roof.
func _west_row(g0: Node) -> void:
	var g := _group("WestRow", g0)
	_block("ShopRow", 6.0, 32.0, 46.0, 100.0, ROW_Y, m_brick, g, "nsw", 5.5)
	_shops(Vector3(32, 0, 46), Vector3(32, 0, 100), Vector3(1, 0, 0), ["HARDWARE", "PIZZA", "", "CLEANERS", "BOOKS"],
		[Color(0.95, 0.6, 0.2), Color(0.85, 0.25, 0.2), Color(0.3, 0.6, 0.85), Color(0.45, 0.8, 0.7), Color(0.9, 0.5, 0.8)], g)
	_windows(Vector3(32, 0, 46), Vector3(32, 0, 100), Vector3(1, 0, 0), 6.6, ROW_Y - 0.8, 5.4, 2.2, 2.2, 0.5)
	for e: Array in [[Vector3(6, ROW_Y, 46), Vector3(32, ROW_Y, 46)], [Vector3(6, ROW_Y, 100), Vector3(32, ROW_Y, 100)], [Vector3(32, ROW_Y, 46), Vector3(32, ROW_Y, 100)]]:
		_edge(e[0], e[1], Transform3D.IDENTITY, "ROOF EDGE", g)
	# The parking deck: a slab at roof height on columns, the ramp up from
	# the back lane, low parapets (their tops grind), the bridge east.
	var dy := ROW_Y
	_bx("DeckA", -40.0, -8.0, dy - 0.6, dy, 48.0, 70.0, m_concrete, g)
	_bx("DeckB", -32.0, -8.0, dy - 0.6, dy, 70.0, 96.0, m_concrete, g)
	_wedge("DeckRamp", Vector3(-36.0, 0.0, 100.0), Vector3(-36.0, dy, 70.0), 8.0, m_concrete, g, "concrete")
	for k in 4:
		_put("YellowLine", _bxf(Vector3(-36.0, 0.015, 101.5 + k * 0.8), Vector3(7.0, 0.02, 0.4)))
	_bx("DeckBridge", -8.0, 6.0, dy - 0.5, dy, 60.0, 68.0, m_concrete, g)
	for e: Array in [[Vector3(-8, dy, 60), Vector3(6, dy, 60)], [Vector3(-8, dy, 68), Vector3(6, dy, 68)]]:
		_edge(e[0], e[1], Transform3D.IDENTITY, "BRIDGE EDGE", g)
	var tg := _terrain_group(g0)
	for e: Array in [[-40.0, -8.0, 48.0, 48.4, "deck_north"], [-40.0, -39.6, 48.0, 70.0, ""], [-8.4, -8.0, 48.0, 60.0, ""], [-8.4, -8.0, 68.0, 96.0, "deck_east"],
			[-32.0, -8.0, 95.6, 96.0, "deck_south"], [-32.4, -32.0, 70.0, 96.0, ""]]:
		_bx("Parapet", e[0], e[1], dy, dy + 1.0, e[2], e[3], m_slab, tg)
		if str(e[4]) != "":
			var along_x := float(e[1]) - float(e[0]) > float(e[3]) - float(e[2])
			var a := Vector3(float(e[0]), dy + 1.05, (float(e[2]) + float(e[3])) * 0.5) if along_x else Vector3((float(e[0]) + float(e[1])) * 0.5, dy + 1.05, float(e[2]))
			var b := Vector3(float(e[1]), dy + 1.05, (float(e[2]) + float(e[3])) * 0.5) if along_x else Vector3((float(e[0]) + float(e[1])) * 0.5, dy + 1.05, float(e[3]))
			_stunt_rail("DeckRail_" + str(e[4]), str(e[4]), "DECK PARAPET", [a, b], g, INF, false, m_slab, 0.1)
	for p: Vector2 in [Vector2(-37, 51), Vector2(-24, 51), Vector2(-11, 51), Vector2(-37, 62), Vector2(-24, 62), Vector2(-11, 62),
			Vector2(-24, 74), Vector2(-11, 74), Vector2(-24, 85), Vector2(-11, 85), Vector2(-24, 94), Vector2(-11, 94)]:
		_solid_cyl("DeckColumn", 0.6, dy - 0.6, Vector3(p.x, (dy - 0.6) * 0.5, p.y), m_slab, g)
		_put("CoolLamp", _bxf(Vector3(p.x + 6.0, dy - 0.62, p.y), Vector3(2.4, 0.05, 0.8)))
	_light("DeckUnder", Vector3(-20.0, dy - 2.0, 72.0), Color(0.85, 0.92, 1.0), 1.2, 26.0, g)
	var lx := -38.0
	while lx < -9.0:
		_put("Line", _bxf(Vector3(lx, dy + 0.015, 52.0), Vector3(0.2, 0.02, 7.0)))
		lx += 5.0
	_parked_car("DeckCar", Vector3(-19.0, dy, 54.0), 0.0, Color(0.95, 0.8, 0.35), g, "deck_car")
	_parked_car("UnderCar", Vector3(-17.5, 0, 80.0), PI, Color(0.6, 0.65, 0.7), g)
	_label("PARKING", Vector3(-36.0, 3.2, 100.2), Vector3(0, 0, 1), 110, Color(1.0, 0.85, 0.3), g)
	# Yellow and black striped deck edges, the P sign on its pole, lamps.
	for e: Array in [[-40.0, -8.0, 47.7, 48.0], [-8.3, -8.0, 48.0, 96.0], [-32.0, -8.0, 96.0, 96.3]]:
		var ax: float = e[0]
		var bx: float = e[1]
		var az: float = e[2]
		var bz: float = e[3]
		var n := int(maxf(bx - ax, bz - az) / 1.6)
		for k in n:
			if k % 2 == 0:
				var t0 := float(k) / n
				var t1 := float(k + 1) / n
				_vb("Yellow", lerpf(ax, bx, t0) if bx - ax > 1.0 else ax, lerpf(ax, bx, t1) if bx - ax > 1.0 else bx, dy - 0.6, dy - 0.05, lerpf(az, bz, t0) if bz - az > 1.0 else az, lerpf(az, bz, t1) if bz - az > 1.0 else bz)
	_solid_cyl("PSignPole", 0.25, 16.0, Vector3(-44.0, 8.0, 99.0), m_steel, g)
	_bx("PSign", -45.6, -42.4, 13.0, 16.2, 98.8, 99.2, m_navy, g, "metal")
	_label("P", Vector3(-44.0, 14.6, 99.25), Vector3(0, 0, 1), 260, Color(1, 1, 1), g)
	for p: Vector3 in [Vector3(-38.5, dy, 49.5), Vector3(-9.5, dy, 94.5)]:
		_lamp(p, g, 6.0)
	_recovery("RecoverDeck", Vector3(-1.0, 0.03, 82.0), PI, g)


# ================================================================ boundary
func _boundary(g0: Node) -> void:
	var g := _terrain_group(g0)
	# Iron fences: north (west of the trench), west (over the hill), south.
	_iron_fence(Vector3(BX0, 0, BZ0), Vector3(WX0 + 2.0, 0, BZ0), g)
	_iron_fence(Vector3(WX0 + 2.0, 0, BZ0), Vector3(76.0, 0, BZ0), g)
	_iron_fence(Vector3(BX0, 0, BZ1), Vector3(BX0, 0, BZ0), g)
	_iron_fence(Vector3(BX1, 0, BZ1), Vector3(WX0 + 2.0, 0, BZ1), g)
	_iron_fence(Vector3(WX0 + 2.0, 0, BZ1), Vector3(BX0, 0, BZ1), g)
	# East: a brick wall along the alleys, the yard and the lot.
	_bx("EastWall", BX1, BX1 + 1.2, 0.0, 4.0, -112.0, BZ1, m_brick2, g)
	_vb("Concrete", BX1 - 0.1, BX1 + 1.3, 4.0, 4.3, -112.0, BZ1)
	# The church plateau's west edge: a fieldstone wall under the fence.
	_stone_wall("WestWall", Vector2(BX0 + 1.0, PZ0 - 10.0), Vector2(BX0 + 1.0, PZ1 + 10.0), g0, 1.2)


# ================================================================ far away
func _far(g0: Node) -> void:
	var g := _group("Far", g0)
	var land := ShaderMaterial.new()
	land.shader = load(TERRAIN_SHADER)
	for k: String in TERRAIN_PARAMS:
		land.set_shader_parameter(k, TERRAIN_PARAMS[k])
	land.set_shader_parameter("grass_a", Color(0.33, 0.45, 0.18))
	land.set_shader_parameter("grass_b", Color(0.24, 0.35, 0.13))
	for e: Array in [[Rect2(-600, BZ1, 1660, 1000)], [Rect2(-600, BZ0 - 1000, 1660, 1000)], [Rect2(BX1, -112, 900, 240)], [Rect2(-600, BZ0, 560, BZ1 - BZ0)]]:
		var r: Rect2 = e[0]
		var pm := PlaneMesh.new()
		pm.size = r.size
		var mi := _mi("Land", pm, land, Transform3D(Basis.IDENTITY, Vector3(r.get_center().x, -0.06, r.get_center().y)))
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_own(mi, g)
	# Route 1 carries on out of the arena both ways, with traffic.
	for zs: float in [1.0, -1.0]:
		var pm2 := PlaneMesh.new()
		pm2.size = Vector2(RX1 - RX0, 700.0)
		_own(_mi("Route1Far", pm2, m_asphalt, Transform3D(Basis.IDENTITY, Vector3(54.0, -0.02, zs * (BZ1 + 350.0)))), g)
		for k in 2:
			var mv := Node3D.new()
			mv.name = "Traffic"
			mv.set_script(load("res://scripts/mover.gd"))
			var lane := 47.0 if (k == 0) == (zs > 0.0) else 61.0
			mv.set("from", Vector3(lane, 0.0, zs * (BZ1 + 20.0 + k * 40.0)))
			mv.set("to", Vector3(lane, 0.0, zs * (BZ1 + 600.0)))
			mv.set("speed", 16.0 + k * 3.0)
			mv.set("pause", 3.0 + k * 2.0)
			mv.set("radius", 0.0)
			_own(mv, g)
			var car := Node3D.new()
			car.name = "TrafficCar"
			var col := _mat(FUN[(k * 3 + int(zs + 1.0)) % FUN.size()], 0.35, 0.3)
			car.add_child(_mi("Body", _box(Vector3(4.4, 1.9, 10.0)), col, Transform3D(Basis.IDENTITY, Vector3(0, 1.45, 0))))
			car.add_child(_mi("Cabin", _box(Vector3(3.9, 1.4, 5.6)), col, Transform3D(Basis.IDENTITY, Vector3(0, 3.1, 0.6))))
			car.add_child(_mi("Lights", _box(Vector3(3.8, 0.4, 0.1)), _mat(Color(1.0, 0.9, 0.7), 0.3, 0.0, 3.0), Transform3D(Basis.IDENTITY, Vector3(0, 1.6, -5.05))))
			car.add_child(_mi("Tail", _box(Vector3(3.8, 0.3, 0.1)), _mat(Color(1.0, 0.1, 0.1), 0.3, 0.0, 3.0), Transform3D(Basis.IDENTITY, Vector3(0, 1.7, 5.05))))
			_own(car, mv)
	# The commuter train (double-ended: both cabs alike) through the trench:
	# it waits at the platform, runs off east, comes back.
	var tm := Node3D.new()
	tm.name = "Train"
	tm.set_script(load("res://scripts/mover.gd"))
	tm.set("from", Vector3(124.0, TR_Y + 0.4, -122.5))
	tm.set("to", Vector3(1100.0, TR_Y + 0.4, -122.5))
	tm.set("speed", 26.0)
	tm.set("pause", 14.0)
	tm.set("radius", 0.0)
	_own(tm, g)
	var train := Node3D.new()
	train.name = "TrainCars"
	var silver := _mat(Color(0.78, 0.8, 0.84), 0.3, 0.8)
	var stripe := _mat(Color(0.12, 0.36, 0.7), 0.4, 0.2)
	var winm := _mat(Color(1.0, 0.82, 0.55), 0.3, 0.0, 1.4)
	for c in 3:
		var cz := (float(c) - 1.0) * 31.0
		train.add_child(_mi("Car%d" % c, _box(Vector3(5.4, 5.6, 30.0)), silver, Transform3D(Basis.IDENTITY, Vector3(0, 3.4, cz))))
		train.add_child(_mi("Stripe%d" % c, _box(Vector3(5.5, 0.6, 30.0)), stripe, Transform3D(Basis.IDENTITY, Vector3(0, 2.0, cz))))
		train.add_child(_mi("Windows%d" % c, _box(Vector3(5.5, 1.4, 26.0)), winm, Transform3D(Basis.IDENTITY, Vector3(0, 4.0, cz))))
		train.add_child(_mi("Bogies%d" % c, _box(Vector3(4.0, 0.8, 26.0)), m_dark, Transform3D(Basis.IDENTITY, Vector3(0, 0.4, cz))))
	for s: float in [-1.0, 1.0]:
		train.add_child(_mi("Cab", _box(Vector3(5.0, 3.2, 1.2)), stripe, Transform3D(Basis.IDENTITY, Vector3(0, 3.2, s * 46.6))))
		train.add_child(_mi("Headlight", _box(Vector3(3.0, 0.4, 0.1)), _mat(Color(1.0, 0.95, 0.8), 0.3, 0.0, 4.0), Transform3D(Basis.IDENTITY, Vector3(0, 2.0, s * 47.25))))
	_own(train, tm)
	# Houses and trees round the town, the hills to the west.
	for i in 34:
		var p := Vector3(rng.randf_range(-190, 200), 0, rng.randf_range(142, 240))
		if absf(p.x - 54.0) < 26.0:
			continue
		_house_far(p, g)
	for i in 26:
		var p := Vector3(rng.randf_range(-190, 40), 0, rng.randf_range(-250, -144))
		if absf(p.x - 54.0) < 26.0:
			continue
		_house_far(p, g)
	for i in 14:
		var p := Vector3(rng.randf_range(BX1 + 18.0, BX1 + 110.0), 0, rng.randf_range(-90, 230))
		_house_far(p, g)
	for i in 160:
		var p := Vector3(rng.randf_range(-280, 420), 0, rng.randf_range(-340, 340))
		if p.x > BX0 - 6.0 and p.x < BX1 + 10.0 and absf(p.z) < BZ1 + 8.0:
			continue
		if absf(p.x - 54.0) < 22.0 or (p.z < -118.0 and p.z > -134.0 and p.x > 60.0):
			continue
		p.y = _far_y(p.x, p.z)
		_tree_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(12, 20)), p + Vector3.DOWN * 0.3))
	# Woods all round beyond the houses (the horizon).
	for i in 420:
		var ang := rng.randf() * TAU
		var rr := rng.randf_range(300.0, 560.0)
		var p := Vector3(10.0 + cos(ang) * rr * 1.2, 0, sin(ang) * rr)
		if p.distance_to(Vector3(560.0, 0, 210.0)) < 70.0 or (absf(p.x - 54.0) < 20.0):
			continue
		p.y = _far_y(p.x, p.z)
		_tree_xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(16, 28)), p + Vector3.DOWN * 0.4))
	# The town fair's Ferris wheel far off to the south-east (lit).
	var fw := Vector3(560.0, 0, 210.0)
	var fr := 34.0
	var fy := fr + 6.0
	var hub := fw + Vector3(0, fy, 0)
	var frame := _mat(Color(0.95, 0.95, 0.96), 0.4, 0.4)
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			_rod("RodWhite", fw + Vector3(t * 18.0, 0, s * 5.0), hub + Vector3(0, 0, s * 3.0), 0.6)
	for k in 24:
		var a0 := TAU * float(k) / 24.0
		var a1 := TAU * float(k + 1) / 24.0
		var p0 := hub + Vector3(cos(a0) * fr, sin(a0) * fr, 0)
		var p1 := hub + Vector3(cos(a1) * fr, sin(a1) * fr, 0)
		for s: float in [-1.0, 1.0]:
			_rod("RodWhite", p0 + Vector3(0, 0, s * 2.0), p1 + Vector3(0, 0, s * 2.0), 0.35)
		_rod("RodWhite", hub, p0, 0.2)
		_put("Globe", _bxf(p0 + Vector3(0, 0, 2.4), Vector3.ONE * 1.1))
		_put("Pink" if k % 2 == 0 else "Mint", _bxf(p0 + Vector3(0, -2.6, 0), Vector3(3.0, 3.2, 3.4)))
	_own(_mi("Hub", _cyl(2.2, 6.0, -1.0, 16), frame, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), hub)), g)
	for k in 6:
		var tp := fw + Vector3(-40.0 + k * 16.0, 0, 30.0 + (k % 2) * 10.0)
		_own(_mi("FairTent", _cyl(0.2, 9.0, 7.0, 12), _mat([Color(0.95, 0.3, 0.3), Color(1.0, 0.9, 0.4), Color(0.4, 0.6, 0.95)][k % 3], 0.7), Transform3D(Basis.IDENTITY, tp + Vector3(0, 9.5, 0))), g)
		_own(_mi("FairTentBase", _cyl(7.0, 5.0, -1.0, 12), _mat(Color(0.97, 0.95, 0.9), 0.7), Transform3D(Basis.IDENTITY, tp + Vector3(0, 2.5, 0))), g)


func _house_far(p: Vector3, g: Node) -> void:
	var w := rng.randf_range(12, 20)
	var d := rng.randf_range(10, 16)
	var h := rng.randf_range(8, 13)
	var cols := [Color(0.95, 0.94, 0.9), Color(0.85, 0.8, 0.68), Color(0.62, 0.72, 0.8), Color(0.8, 0.58, 0.5), Color(0.9, 0.85, 0.6)]
	var yaw := rng.randf_range(-0.2, 0.2)
	var y := _far_y(p.x, p.z) - 1.0
	_own(_mi("House", _box(Vector3(w, h + 1.0, d)), _mat(cols[rng.randi() % cols.size()], 0.8), Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, y + (h + 1.0) * 0.5, p.z))), g)
	var roof := PackedVector3Array([Vector3(-w * 0.5 - 0.6, 0, -d * 0.5 - 0.6), Vector3(w * 0.5 + 0.6, 0, -d * 0.5 - 0.6), Vector3(-w * 0.5 - 0.6, 0, d * 0.5 + 0.6), Vector3(w * 0.5 + 0.6, 0, d * 0.5 + 0.6), Vector3(-w * 0.5 - 0.6, d * 0.4, 0), Vector3(w * 0.5 + 0.6, d * 0.4, 0)])
	_own(_mi("HouseRoof", _hull_mesh(roof), _mat(Color(0.3, 0.28, 0.3), 0.8), Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, y + h + 1.0, p.z))), g)
	for k in 3:
		var wx := -w * 0.3 + k * w * 0.3
		_put("WinLit" if rng.randf() < 0.6 else "WinDark", _bxf(Vector3(p.x, y + h * 0.55, p.z) + Basis(Vector3.UP, yaw) * Vector3(wx, 0, -d * 0.5 - 0.05), Vector3(1.8, 2.2, 0.06), Basis(Vector3.UP, yaw)))


# ================================================================ collectibles
func _collectibles(g0: Node) -> void:
	var g := _group("Collectibles", g0)
	var pa := atan2(WX1 + 1.0 - GAZ.x, GZ1 - 1.0 - GAZ.z)
	_pickup("letter", "P", GAZ + Vector3(sin(pa) * EAVE_R, EAVE_Y + 0.5, cos(pa) * EAVE_R), g)   # on the gazebo roof (its eave rail)
	_pickup("letter", "O", Vector3(77.0, 0.7, -89.5), g)                 # inside the ticket machine's hatch
	_pickup("letter", "C", Vector3(-138.0, PORCH_Y - 1.5 + 1.4, AXIS_Z + 6.8), g)   # on the church steps' handrail
	_pickup("letter", "K", Vector3(96.0, DINER_Y + 1.3, 62.0), g)        # on the diner's roof rail
	_pickup("letter", "E", Vector3(-24.0, 0.7, -83.0), g)                # under the Town Hall portico
	_pickup("letter", "T", Vector3(134.0, CAN_Y + 0.6, -106.0), g)       # on the station canopy
	_pickup("laptop", "1", Vector3(193.8, 0.8, 1.0), g)                 # the service bay's alcove
	_pickup("laptop", "2", Vector3(130.0, PLAT_TOP + 0.5, -103.6), g)    # under the platform bench
	_pickup("laptop", "3", Vector3(118.9, 10.8, 74.0), g)                # the fire escape's high landing


func _sounds(g0: Node) -> void:
	var g := _group("Sounds", g0)
	_sfx_loop("GreenWind", "res://assets/sfx/wind_loop.wav", Vector3(-9, 8, -10), -28.0, 40.0, g)
	_sfx_loop("TownHum", "res://assets/sfx/road_loop.wav", Vector3(54, 4, 0), -26.0, 50.0, g)


# ================================================================ career (Oct 15)
## Rauel's Basher Park career: laptops 4 and 5, the Hidden Hard Drive, the
## five cop cars (wreck them: drive into one fast or land on it) and the
## park's named GAPS. The park itself doesn't change. The doc's cop cars,
## mapped onto Orange: Cool Street -> Route 1 by the storefronts; the Oval's
## fountain -> the green's dry fountain; the fountain plaza -> the civic
## plaza in front of Town Hall; the third roof -> the second brick block's
## roof (E2); the third alley -> the alley between the brick blocks.
## Tests: tools/tests/orange_career_test.gd.
func _career(g0: Node) -> void:
	var g := _group("Career", g0)
	_pickup("laptop", "4", Vector3(-26.0, ROW_Y + 0.05, 88.0), g)            # on the parking deck's south half
	_pickup("laptop", "5", _on(-155.3, -44.0, 0.05), g)                      # in the old burying ground behind the church
	_pickup("hard_drive", "HD", Vector3(54.0, GANT_Y + 0.9, GANT_Z), g)      # on the sign gantry, over the middle of Route 1
	g.get_child(g.get_child_count() - 1).name = "HardDrive"
	# The five cop cars (police-style stand-ins, no department names).
	var cops := [Vector3(45.5, 0.0, 52.0), Vector3(31.0, 0.0, -28.0), Vector3(-40.5, 0.0, -71.0), Vector3(192.0, E2_Y, 66.0), Vector3(162.0, 0.0, 78.0)]
	for i in cops.size():
		var p := StaticBody3D.new()
		p.name = "CopCar%d" % (i + 1)
		p.set_script(load("res://scripts/stunt/career_prop.gd"))
		p.set("object_id", "cop_car_%d" % (i + 1))
		p.set("look", "cop_car")
		p.set("size", Vector3(2.4, 1.5, 4.6))
		p.set("effect", "keep")
		p.set("color", Color(0.12, 0.12, 0.14))
		p.position = cops[i]
		_own(p, g)
	# Gaps. Off the church porch clear over the steps to the forecourt.
	_gap("GapChurchSteps", "Church Steps", 750, 2.5,
		AABB(Vector3(-154.0, PORCH_Y - 0.4, AXIS_Z - 10.0), Vector3(10.5, 6.0, 20.0)),
		AABB(Vector3(-131.5, PLAT_Y - 0.5, AXIS_Z - 14.0), Vector3(14.0, 4.0, 28.0)), g, false)
	# The planter launch onto the gazebo's roof (its eave rail counts).
	var d := (GAZ - Vector3(WX1 + 1.0, 0, GZ1 - 1.0)).normalized()
	var lip := GAZ - d * 32.0
	var tc := lip - d * 1.5 + Vector3(0, 7.0, 0)
	_gap("GapPlanterToGazebo", "Planter to Gazebo", 1250, 3.0,
		AABB(tc - Vector3(4.0, 4.0, 3.5), Vector3(8.0, 8.0, 7.0)),
		AABB(Vector3(GAZ.x - 12.0, EAVE_Y - 1.5, GAZ.z - 12.0), Vector3(24.0, 8.0, 24.0)), g, true, _yaw_of(d))
	# Roof to roof: off the brick blocks' north ends (the kickers) over the
	# alley and the yard onto the service bays' roof.
	_gap("GapRoofToRoof", "Roof to Roof", 2000, 3.5,
		AABB(Vector3(120.0, E2_Y - 0.4, 36.5), Vector3(79.0, 14.0, 19.5)),
		AABB(Vector3(151.5, GAS_Y - 0.4, -30.5), Vector3(41.0, 5.0, 49.0)), g)


## A named gap (scripts/stunt/stunt_gap.gd): take-off and landing boxes in
## world space (the take-off turned `take_yaw` about its centre).
func _gap(nm: String, title: String, pts: int, secs: float, take: AABB, land: AABB, parent: Node, grind_lands := true, take_yaw := 0.0) -> void:
	var gp := Node3D.new()
	gp.name = nm
	gp.set_script(load("res://scripts/stunt/stunt_gap.gd"))
	gp.set("gap_name", title)
	gp.set("points", pts)
	gp.set("max_seconds", secs)
	gp.set("takeoff", take)
	gp.set("takeoff_yaw", take_yaw)
	gp.set("landing", land)
	gp.set("grind_lands", grind_lands)
	_own(gp, parent)
