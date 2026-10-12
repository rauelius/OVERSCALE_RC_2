extends "res://tools/arena_kit.gd"
## Track: Meriden City Hall (Meriden, CT), from the Connecticut track bible.
## Compact and dense. The brick plaza → the slick marble lobby → up the
## ramp round the inside of the hollow tower (or take the narrow catwalk
## straight across the void) → out onto the roof → the glass connector
## down into the library (carpet, bookshelves) → the back alley → through
## the donut shop → the old cemetery's carriage roads → back to the plaza.
## Run: godot --headless --path . --script res://tools/build_city_hall.gd

const TOWER := Vector2(45, -75)
const TOWER_R := 22.0
const RAMP_R := 16.5
const TOP_Y := 30.0
var catwalk: Dictionary


func _configure() -> void:
	OUT = "res://scenes/tracks/meriden_city_hall.tscn"
	TRACK_ID = "meriden_city_hall"
	TRACK_NAME = "Meriden City Hall"
	MUSIC = "city_hall"
	KILL_HEIGHT = -6.0
	GRID_X0 = -160.0
	GRID_Z0 = -220.0
	GRID_X1 = 360.0
	GRID_Z1 = 300.0
	TERRAIN_PARAMS = {"volcano": Vector2(9999, 9999), "lake": Vector3(9999, 9999, 1), "gravel_zone": Vector4(0, 0, 0, 0)}
	SKY = {"top": Color(0.35, 0.52, 0.8), "horizon": Color(0.82, 0.84, 0.88), "ground": Color(0.3, 0.32, 0.28)}
	SUN = {"color": Color(1.0, 0.94, 0.84), "energy": 1.15, "rot": Vector3(-40, 140, 0)}
	# (Oct 8 restyle, from the level concept: a golden late-afternoon sun.)
	SUN = {"color": Color(1.0, 0.88, 0.68), "energy": 1.3, "rot": Vector3(-30, 205, 0)}
	LOOK = {"sky": "table_mountain_2_puresky", "warmth": 0.8, "nature": true, "kerbs": true, "roadside": true, "min_sun": 30.0, "haze": 0.0011, "saturation": 1.2}
	CHECKPOINTS = ["start", "lobby", "tower_mid", "tower_top", "roof", "library", "alley", "donut", "cemetery"]
	PADS = [["start", 20.0, 0.0], ["roof", 0.0, 0.0], ["alley", 0.0, 0.0], ["home", 0.0, 0.0]]
	ITEM_ROWS = [[0, 1, 0.35], [4, 5, 0.3], [8, 0, 0.55]]
	AMBIENCE_SPOTS = [["Plaza", Vector3(0, 0, 40)]]
	WIND_DB = -22.0
	ROAD_SIDE_COLOR = Color(0.6, 0.58, 0.55)


# ---------------------------------------------------------------- route
func _route() -> void:
	# The civic plaza: brick, wide, City Hall straight ahead.
	_pt(0, 0, 110, 24, 8)
	_pt(0, 0, 60, 26, 8, "start")
	_pt(0, 0, 10, 24, 8, "plaza")
	_pt(0, 0, -18, 14, 11, "doors")
	# The lobby: polished marble (slippery), the tower door at the far end.
	_pt(0, 0, -40, 16, 11, "lobby")
	_pt(12, 0, -56, 12, 11)
	_pt(29, 0, -58.5, 8, 11, "tower_door")
	# The tower: a narrow ramp round the inside wall, two turns up. The inner
	# edge is open to the void (fall and you're back at the bottom).
	var n := 96
	for i in range(1, n + 1):
		var k := float(i) / n
		var a := deg_to_rad(lerpf(90.0, 90.0 - 720.0, k))
		var deg := lerpf(90.0, 90.0 - 720.0, k)
		var nm := ""
		if is_equal_approx(deg, -180.0):
			nm = "cat_from"
		elif is_equal_approx(deg, -360.0):
			nm = "cat_to"
		elif is_equal_approx(deg, -450.0):
			nm = "tower_mid"
		elif i == n:
			nm = "tower_top"
		# A low curb on the void side, open where the catwalk leaves/joins.
		var open := absf(deg + 180.0) < 20.0 or absf(deg + 360.0) < 20.0
		_pt(TOWER.x + RAMP_R * cos(a), _ramp_y(deg), TOWER.y + RAMP_R * sin(a), 8.0, 8, nm, 0, 0, 2 if open else 3)
	# Out of the tower onto the roof of the east wing (short, open sky).
	_pt(62, TOP_Y, -58.5, 9, 8, "tower_exit", 0, 0)
	_pt(80, TOP_Y, -60, 12, 0, "roof", 0, 0, 1)
	_pt(108, TOP_Y, -56, 12, 0, "", 0, 0, 1)
	# The glass connector, sloping down across the street into the library.
	_pt(126, TOP_Y - 1.0, -52, 9, 13, "connector_a", 0, 0)
	_pt(165, 20, -48, 9, 13, "", 0, 0)
	_pt(200, 10.5, -45, 9, 13, "connector_b", 0, 0)
	# The library: carpet, between the bookshelves.
	_pt(214, 10, -45, 10, 12, "library", 0, 0)
	_pt(230, 10, -58, 9, 12, "", 0, 0)
	_pt(246, 10, -74, 9, 12, "", 0, 0)
	_pt(258, 10, -60, 9, 12, "", 0, 0)
	_pt(252, 10, -36, 9, 12, "", 0, 0)
	_pt(232, 10, -20, 9, 12, "", 0, 0)
	_pt(214, 10, -16, 9, 12, "stacks_end", 0, 0)
	_pt(200, 5, -8, 9, 13, "", 0, 0)
	_pt(188, 0, 4, 9, 6, "library_out")
	# The back alley.
	_pt(188, 0, 30, 9, 6, "alley")
	_pt(191, 0, 58, 9, 6)
	# Through the donut shop.
	_pt(184, 0, 78, 8, 10, "shop_in")
	_pt(166, 0, 83, 8, 10, "donut")
	_pt(148, 0, 84, 8, 10, "shop_out")
	# The old cemetery: narrow carriage roads between the graves.
	_pt(136, 0, 104, 9, 7)
	_pt(122, 0, 132, 9, 7)
	_pt(100, 0, 150, 9, 7, "cemetery")
	_pt(78, 0, 168, 9, 7)
	_pt(60, 0.6, 156, 8, 1, "bridge")
	_pt(46, 0.6, 162, 8, 7)
	_pt(36, 0, 184, 9, 7)
	_pt(14, 0, 198, 10, 7)
	_pt(-4, 0, 176, 12, 7, "gate")
	# Back across the plaza.
	_pt(-2, 0, 146, 20, 8, "home")
	_close()


## Ramp height at a spiral angle: a steady climb with level landings where
## the catwalk leaves and joins (so its ends meet flat floor, not a slope).
const LANDING := 12.0
func _ramp_y(deg: float) -> float:
	var t := 90.0 - deg
	var flat := 0.0
	for c: float in [270.0, 450.0]:
		flat += clampf(t - (c - LANDING), 0.0, 2.0 * LANDING)
	return TOP_Y * (t - flat) / (720.0 - 4.0 * LANDING)


func _side_roads() -> void:
	# The catwalk straight across the hollow middle of the tower: shorter,
	# narrow, no railings.
	var c: Array = []
	var a0 := deg_to_rad(-180.0)
	var a1 := deg_to_rad(-360.0)
	var y0 := _ramp_y(-180.0)
	var y1 := _ramp_y(-360.0)
	# Start just inside the ramp's inner edge, on the level landing.
	var r0 := RAMP_R - 3.7
	var p0 := Vector3(TOWER.x + r0 * cos(a0), y0, TOWER.y + r0 * sin(a0))
	var p1 := Vector3(TOWER.x + r0 * cos(a1), y1, TOWER.y + r0 * sin(a1))
	# Level with the ramp across its width at both ends, sloping between.
	var dir := (p1 - p0)
	dir.y = 0.0
	var span := dir.length()
	dir = dir.normalized()
	var ins := 1.5
	var pts := [p0, p0 + dir * ins, p0 + dir * (ins + 2.0)]
	for i in range(1, 5):
		var k := float(i) / 5.0
		var q := p0.lerp(p1, k)
		q.y = lerpf(p0.y, p1.y, (span * k - ins) / (span - 2.0 * ins))
		pts.append(q)
	pts.append(p1 - dir * (ins + 2.0))
	pts.append(p1 - dir * ins)
	pts.append(p1)
	pts[2].y = p0.y
	pts[pts.size() - 3].y = p1.y
	pts[1].y = p0.y
	pts[pts.size() - 2].y = p1.y
	for i in pts.size():
		var q: Vector3 = pts[i]
		var end := i == 0 or i == pts.size() - 1
		_sp(c, q.x, q.y + (0.02 if end else 0.0), q.z, 3.6, 17, "cw%d" % i, 0, 0, 0)
	catwalk = _side_road("Catwalk", c)


# ---------------------------------------------------------------- ground
func _base_height(_x: float, _z: float) -> float:
	return 0.0

func _ground_post(x: float, z: float, h: float, _dmin: float, nearest: Dictionary) -> float:
	if nearest.is_empty():
		return h
	if nearest.fill == 0 and (nearest.p as Vector3).y > 2.0:
		return minf(h, 0.0)
	# The creek under the cemetery bridge.
	var cd := Vector2(x - 53.0, z - 159.0).length()
	if cd < 20.0 and absf((x - 53.0) * 0.8 - (z - 159.0) * 0.6) < 4.0:
		h = minf(h, -1.5)
	return h


# ---------------------------------------------------------------- features
func _features() -> void:
	_plaza()
	_city_hall()
	_tower()
	_roof_and_connector()
	_library()
	_alley_and_shop()
	_cemetery()
	_concept()
	# The intro's drone flight: along the cemetery's tree-lined carriage
	# road and in past the plaza's trees (it picked the open roof before).
	_root.set_meta("intro_from", _nd("cemetery", -50.0))
	_root.set_meta("intro_height", 13.0)


var _brick_m: ShaderMaterial
var _stone_m: ShaderMaterial

## Red brick in courses (world-space: works on any box).
func _brick() -> Material:
	if _brick_m == null:
		_brick_m = _blocks(Color(0.66, 0.33, 0.24), Color(0.5, 0.24, 0.18), Color(0.78, 0.74, 0.68), Vector2(0.9, 0.36), 0.05)
	return _brick_m

## Cream limestone ashlar (the concept's City Hall).
func _stone() -> Material:
	if _stone_m == null:
		_stone_m = _blocks(Color(0.88, 0.82, 0.72), Color(0.76, 0.7, 0.6), Color(0.6, 0.55, 0.48), Vector2(2.2, 0.9), 0.05)
	return _stone_m

func _blocks(a: Color, b: Color, j: Color, block: Vector2, jw: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/stone_blocks.gdshader")
	m.set_shader_parameter("stone_a", a)
	m.set_shader_parameter("stone_b", b)
	m.set_shader_parameter("joint", j)
	m.set_shader_parameter("block", block)
	m.set_shader_parameter("joint_w", jw)
	return m


func _plaza() -> void:
	var g := _group("Plaza")
	# Fountain, flagpole, planters, benches beside the plaza road.
	var f := _beside("plaza", 10.0, -22.0)
	_solid_cyl("Fountain", 5.0, 1.2, f + Vector3(0, 0.6, 0), _stone(), g)
	_own(_mi("FountainWater", _cyl(4.4, 0.1, -1.0, 24), _mat(Color(0.4, 0.6, 0.75, 0.8), 0.05), Transform3D(Basis.IDENTITY, f + Vector3(0, 1.15, 0))), g)
	_own(_mi("FountainJet", _cyl(0.4, 3.0, 0.15), _mat(Color(0.8, 0.9, 1.0, 0.6), 0.05), Transform3D(Basis.IDENTITY, f + Vector3(0, 2.6, 0))), g)
	var fp := _beside("plaza", 10.0, 22.0)
	_own(_mi("Flagpole", _cyl(0.25, 18.0), _mat(Color(0.85, 0.85, 0.88), 0.3, 0.6), Transform3D(Basis.IDENTITY, fp + Vector3(0, 9, 0))), g)
	_own(_mi("Flag", _box(Vector3(4.5, 2.6, 0.1)), _mat(Color(0.2, 0.3, 0.7)), Transform3D(Basis.IDENTITY, fp + Vector3(2.4, 16.5, 0))), g)
	for k in 6:
		var s := -1.0 if k % 2 == 0 else 1.0
		var pp := _beside("start", -20.0 + k * 12.0, s * 17.0)
		_solid_box("Planter%d" % k, Vector3(3, 1, 3), Transform3D(Basis.IDENTITY, pp + Vector3(0, 0.5, 0)), _brick(), g)
		_own(_mi("Shrub%d" % k, _sphere(1.4, 8), _mat(Color(0.25, 0.45, 0.2)), Transform3D(Basis.IDENTITY, pp + Vector3(0, 1.8, 0))), g)
		_prop("box", _beside("start", -14.0 + k * 12.0, s * 14.5), Vector3(2.6, 0.8, 0.8), Color(0.35, 0.25, 0.18), g)
	var n := 0
	var d := _nd("start", -20.0)
	while d < _nd("plaza", 10.0):
		for s: float in [-1.0, 1.0]:
			var pp := _xform_on(d, s * (_width_at(d) * 0.5 + 3.0), 0.0).origin
			_person(_on_ground(pp.x, pp.z), g, n)
			n += 1
		d += 5.0
	# Start banner.
	var sf := _frame(_nd("start"))
	_own(_mi("StartBanner", _box(Vector3(30, 2.0, 0.3)), _mat(Color(0.15, 0.15, 0.2)), Transform3D(Basis.looking_at(sf[1], Vector3.UP), (sf[0] as Vector3) + Vector3(0, 8, 0))), g)
	_label("MERIDEN CITY HALL", (sf[0] as Vector3) + Vector3(0, 8, 0) - (sf[1] as Vector3) * 0.2, -(sf[1] as Vector3), 110, Color(1, 0.85, 0.3), g)
	for s: float in [-1.0, 1.0]:
		_own(_mi("BannerPole", _cyl(0.35, 9.0), _mat(Color(0.3, 0.3, 0.32)), Transform3D(Basis.IDENTITY, (sf[0] as Vector3) + (sf[2] as Vector3) * s * 15.0 + Vector3(0, 4.5, 0))), g)


func _city_hall() -> void:
	var g := _group("CityHall")
	var stone := _stone()
	# The façade: wings either side of the doors, columns, a pediment.
	_solid_box("WingWest", Vector3(42, 22, 74), Transform3D(Basis.IDENTITY, Vector3(-29, 11, -52)), stone, g)
	_solid_box("WingEast", Vector3(10, 22, 28), Transform3D(Basis.IDENTITY, Vector3(13, 11, -28)), stone, g)
	_solid_box("AboveDoors", Vector3(16, 8, 4), Transform3D(Basis.IDENTITY, Vector3(0, 18, -17)), stone, g)
	for k in 6:
		var x := -10.0 + k * 4.0
		if absf(x) < 7.0:
			continue
		_solid_cyl("Column%d" % k, 0.8, 14.0, Vector3(x, 7, -14), _mat(Color(0.93, 0.92, 0.88)), g)
	var pr := PrismMesh.new()
	pr.size = Vector3(30, 6, 4)
	_own(_mi("Pediment", pr, stone, Transform3D(Basis.IDENTITY, Vector3(0, 25, -16))), g)
	_label("CITY HALL", Vector3(0, 21, -14.8), Vector3(0, 0, 1), 160, Color(0.25, 0.22, 0.2), g)
	# Inside the lobby: walls, a coffered ceiling, columns, a security desk.
	var d0 := _nd("doors", -2.0)
	var d1 := _nd("tower_door", 2.0)
	_edge_walls("LobbyL", d0, _nd("tower_door", -4.0), -1.0, 12.0, stone, g, 2.5, 1.2, 1.0)
	_edge_walls("LobbyR", d0, _nd("tower_door", -4.0), 1.0, 12.0, stone, g, 2.5, 1.2, 1.0)
	# (The ceiling stops short of the tower: its last piece, wider than the
	# road, used to poke into the tower and cut through the ramp. Oct 8.)
	_ceiling("LobbyCeiling", d0, _nd("tower_door", -7.0), 12.0, _mat(Color(0.85, 0.8, 0.7)), g, 4.0)
	var d := d0 + 6.0
	var k2 := 0
	while d < d1 - 4.0:
		for s: float in [-1.0, 1.0]:
			_solid_cyl("LobbyColumn%d" % k2, 0.6, 12.0, _xform_on(d, s * (_width_at(d) * 0.5 + 1.2), 6.0).origin, _mat(Color(0.9, 0.88, 0.84)), g)
			k2 += 1
		_light("LobbyLight%d" % k2, _xform_on(d, 0.0, 10.0).origin, Color(1.0, 0.93, 0.8), 1.4, 16.0, g)
		d += 10.0
	_solid_box("SecurityDesk", Vector3(4, 1.3, 2), _xform_on(_nd("lobby"), _width_at(_nd("lobby")) * 0.5 + 1.8, 0.65), _mat(Color(0.4, 0.28, 0.18)), g)
	_audio_zone("Lobby", Vector3(8, 6, -42), Vector3(40, 14, 60), ["echo"], g)


func _tower() -> void:
	var g := _group("Tower")
	var stone := _stone()
	var h := TOP_Y + 14.0
	var segs := 36
	var door_a := atan2(-58.5 - TOWER.y, 29.0 - TOWER.x)
	var exit_a := atan2(-58.5 - TOWER.y, 61.0 - TOWER.x)
	for i in segs:
		var a := TAU * (float(i) + 0.5) / segs
		var piece_w := TAU * TOWER_R / segs + 0.4
		var basis := Basis(Vector3.UP, -a + PI * 0.5)
		var pos := Vector3(TOWER.x + cos(a) * TOWER_R, 0, TOWER.y + sin(a) * TOWER_R)
		var near_door := absf(wrapf(a - door_a, -PI, PI)) < 0.3
		var near_exit := absf(wrapf(a - exit_a, -PI, PI)) < 0.42
		if near_door:
			_solid_box("Wall%d" % i, Vector3(piece_w, h - 7.0, 2.0), Transform3D(basis, pos + Vector3(0, 7.0 + (h - 7.0) * 0.5, 0)), stone, g)
		elif near_exit:
			_solid_box("Wall%d" % i, Vector3(piece_w, TOP_Y - 1.0, 2.0), Transform3D(basis, pos + Vector3(0, (TOP_Y - 1.0) * 0.5, 0)), stone, g)
			_solid_box("WallTop%d" % i, Vector3(piece_w, h - TOP_Y - 7.0, 2.0), Transform3D(basis, pos + Vector3(0, TOP_Y + 7.0 + (h - TOP_Y - 7.0) * 0.5, 0)), stone, g)
		else:
			_solid_box("Wall%d" % i, Vector3(piece_w, h, 2.0), Transform3D(basis, pos + Vector3(0, h * 0.5, 0)), stone, g)
	# (The dome, drum and clocks are in _concept().)
	# The floor of the void, lit from above; lights round the ramp.
	for k in 8:
		var a := TAU * k / 8.0
		_light("TowerLight%d" % k, Vector3(TOWER.x + cos(a) * (TOWER_R - 2.0), 4.0 + k * 3.5, TOWER.y + sin(a) * (TOWER_R - 2.0)), Color(1.0, 0.85, 0.6), 1.3, 14.0, g)
	# The catwalk: thin steel, lit underneath so you see it coming.
	var cw: Curve3D = catwalk.path.curve
	_light("CatwalkLight", _frame_on(cw, catwalk.len * 0.5)[0] + Vector3(0, -3.0, 0), Color(0.7, 0.85, 1.0), 2.0, 16.0, g)
	_label("← CATWALK", _frame(_nd("cat_from", -10.0))[0] + Vector3(0, 3.5, 0), -(_frame(_nd("cat_from", -10.0))[1] as Vector3), 50, Color(1, 0.8, 0.2), g)
	_audio_zone("Tower", Vector3(TOWER.x, TOP_Y * 0.5, TOWER.y), Vector3(TOWER_R * 2.0, TOP_Y + 6.0, TOWER_R * 2.0), ["echo", "hush"], g)
	# (Oct 11) Fall off the ramp and you're out of bounds, back to your last
	# checkpoint: you used to land on the turn below (or the catwalk) and
	# carry on from there, and nothing sent you back.
	# (Out to past the wall: a car sliding down its inside face counts too.)
	_fall_catch("TowerFall", Vector3(TOWER.x, (TOP_Y + 4.0) * 0.5, TOWER.y), Vector3(TOWER_R * 2.0 + 4.0, TOP_Y + 8.0, TOWER_R * 2.0 + 4.0), TOWER_R + 1.5, g)


## A spiral's fall-off zone (scripts/rc_fall_catch.gd): a car more than 3 m
## below the road it was last on, inside `radius` of the centre, goes back.
func _fall_catch(node_name: String, center: Vector3, size: Vector3, radius: float, parent: Node) -> void:
	var a := Area3D.new()
	a.name = node_name
	a.set_script(load("res://scripts/rc_fall_catch.gd"))
	a.set("size", size)
	a.set("radius", radius)
	a.position = center
	_own(a, parent)


func _roof_and_connector() -> void:
	var g := _group("RoofAndConnector")
	# The east wing the roof run crosses.
	_solid_box("EastWing", Vector3(56, TOP_Y - 0.6, 46), Transform3D(Basis.IDENTITY, Vector3(92, (TOP_Y - 0.6) * 0.5, -62)), _brick(), g)
	for k in 4:
		_solid_box("Vent%d" % k, Vector3(3, 2, 3), Transform3D(Basis.IDENTITY, Vector3(75.0 + k * 11.0, TOP_Y + 0.5, -75.0)), _mat(Color(0.7, 0.7, 0.72), 0.4, 0.6), g)
	_edge_catch("RoofEdge", _nd("roof", -14.0), _nd("connector_a"), 1.0, g, 14.0, 3.0, 20.0)
	# The glass connector.
	var glass := _mat(Color(0.7, 0.85, 0.95, 0.3), 0.05, 0.2)
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var c0 := _nd("connector_a", -2.0)
	var c1 := _nd("connector_b", 2.0)
	_edge_walls("GlassL", c0, c1, -1.0, 4.5, glass, g, 0.2, 0.3, 0.2)
	_edge_walls("GlassR", c0, c1, 1.0, 4.5, glass, g, 0.2, 0.3, 0.2)
	_ceiling("GlassRoof", c0, c1, 4.7, glass, g, 0.6, 0.3)
	for k in 3:
		var p: Vector3 = _frame(lerpf(c0, c1, (k + 0.5) / 3.0))[0]
		_own(_mi("Pier%d" % k, _box(Vector3(2, p.y, 2)), _stone(), Transform3D(Basis.IDENTITY, Vector3(p.x, p.y * 0.5 - 0.6, p.z))), g)
	# The street below, with parked cars.
	for k in 5:
		_solid_box("StreetCar%d" % k, Vector3(2.4, 1.6, 5.0), Transform3D(Basis.IDENTITY, Vector3(140.0 + k * 12.0, 0.8, -70.0 + (k % 2) * 40.0)), _mat(FUN[k % FUN.size()], 0.4, 0.3), g)


var _shelves: Array = []   # [shelf foot, road direction, road centre]

func _library() -> void:
	var g := _group("Library")
	var wood := _mat(Color(0.45, 0.3, 0.18), 0.8)
	# The building: shell walls, the second-floor reading room floor.
	# (Cut back at the south-west corner, where the road leaves the stacks
	# and drops out of the building: it used to hang over the road there and
	# hide the turn.)
	var floor_mat := _mat(Color(0.4, 0.2, 0.18))
	_solid_box("LibraryFloor", Vector3(70, 0.6, 66), Transform3D(Basis.IDENTITY, Vector3(236, 9.6, -60)), floor_mat, g)
	_solid_box("LibraryFloorS", Vector3(50, 0.6, 30), Transform3D(Basis.IDENTITY, Vector3(246, 9.6, -12)), floor_mat, g)
	for spec in [[Vector3(236, 12, -95), Vector3(72, 24, 2)], [Vector3(272, 12, -45), Vector3(2, 24, 100)], [Vector3(236, 12, 4), Vector3(72, 24, 2)]]:
		_solid_box("Shell", spec[1], Transform3D(Basis.IDENTITY, spec[0]), _brick(), g)
	_solid_box("ShellWestA", Vector3(2, 24, 30), Transform3D(Basis.IDENTITY, Vector3(201, 12, -80)), _brick(), g)
	_own(_mi("LibraryRoof", _box(Vector3(72, 1, 100)), _mat(Color(0.3, 0.32, 0.35)), Transform3D(Basis.IDENTITY, Vector3(236, 24.5, -45))), g)
	_label("PUBLIC LIBRARY", Vector3(236, 20, 5.2), Vector3(0, 0, 1), 140, Color(1, 0.95, 0.85), g)
	# Bookshelves define the aisles (both sides of the road, solid).
	var d0 := _nd("library", 2.0)
	var d1 := _nd("stacks_end", 0.0)
	var d := d0
	var k := 0
	while d < d1:
		var f := _frame(d)
		var fwd := Vector3(f[1].x, 0, f[1].z).normalized()
		for s: float in [-1.0, 1.0]:
			var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * s * (_width_at(d) * 0.5 + 0.9)
			_solid_box("Shelf%d" % k, Vector3(1.4, 5.0, 3.4), Transform3D(Basis.looking_at(fwd, Vector3.UP), p + Vector3(0, 2.5, 0)), wood, g)
			_shelves.append([p, fwd, f[0]])
			k += 1
		d += 3.5
	for t in 6:
		var tp := Vector3(220.0 + (t % 3) * 15.0, 10.0, -85.0 + (t / 3) * 6.0)
		if _road_clear(tp.x, tp.z) > 3.0:
			_solid_box("ReadingTable%d" % t, Vector3(4, 1.1, 2), Transform3D(Basis.IDENTITY, tp + Vector3(0, 0.55, 0)), wood, g)
			_own(_mi("Lamp%d" % t, _sphere(0.3, 6), _mat(Color(0.3, 0.9, 0.4), 0.3, 0.0, 2.0), Transform3D(Basis.IDENTITY, tp + Vector3(0, 1.5, 0))), g)
	for l in 6:
		_light("LibLight%d" % l, Vector3(215.0 + (l % 3) * 22.0, 20.0, -75.0 + (l / 3) * 45.0), Color(1.0, 0.9, 0.75), 1.3, 26.0, g)
	_audio_zone("Library", Vector3(236, 16, -45), Vector3(70, 14, 96), ["echo", "hush"], g)


func _alley_and_shop() -> void:
	var g := _group("AlleyAndShop")
	var brick := _brick()
	var d0 := _nd("library_out", -2.0)
	var d1 := _nd("shop_in", -2.0)
	_edge_walls("AlleyL", d0, d1, -1.0, 14.0, brick, g, 0.4, 1.4, 1.0)
	_edge_walls("AlleyR", d0, d1, 1.0, 14.0, _mat(Color(0.5, 0.42, 0.36)), g, 0.4, 1.4, 1.0)
	# (Oct 8: the dumpster stood a metre into the road and AI cars kept
	# wedging on it and resetting; now it's tucked into a recess in the wall.)
	_own(_mi("Dumpster", _box(Vector3(2.2, 2.0, 4.0)), _mat(Color(0.15, 0.4, 0.2), 0.6, 0.3), _xform_on(_nd("alley", 8.0), _width_at(_nd("alley")) * 0.5 + 1.5, 1.0)), g)
	for k in 4:
		var fe := _xform_on(_nd("alley", -10.0 + k * 12.0), (-1.0 if k % 2 == 0 else 1.0) * (_width_at(_nd("alley")) * 0.5 + 0.6), 6.0 + (k % 2) * 3.0)
		_own(_mi("FireEscape%d" % k, _box(Vector3(1.8, 0.2, 5.0)), _mat(Color(0.2, 0.2, 0.22), 0.5, 0.6), fe), g)
	for k in 5:
		_own(_mi("Cable%d" % k, _box(Vector3(12.0, 0.08, 0.08)), _mat(Color(0.05, 0.05, 0.05)), _xform_on(_nd("alley", -6.0 + k * 9.0), 0.0, 9.0 + (k % 2) * 1.5)), g)
	_prop("box", _xform_on(_nd("alley", 22.0), -2.0, 0.0).origin, Vector3(1.2, 1.0, 1.2), Color(0.6, 0.45, 0.25), g)
	# The donut and coffee shop: counter one side, booths the other.
	var s0 := _nd("shop_in", -3.0)
	var s1 := _nd("shop_out", 3.0)
	_edge_walls("ShopL", s0, s1, -1.0, 5.5, _mat(Color(0.95, 0.85, 0.7)), g, 3.0, 1.0, 1.0)
	_edge_walls("ShopR", s0, s1, 1.0, 5.5, _mat(Color(0.95, 0.85, 0.7)), g, 3.0, 1.0, 1.0)
	_ceiling("ShopCeiling", s0, s1, 5.5, _mat(Color(0.75, 0.55, 0.4)), g, 4.0)
	var d := s0 + 3.0
	var k2 := 0
	while d < s1 - 2.0:
		var counter := _xform_on(d, -(_width_at(d) * 0.5 + 1.6), 0.6)
		_solid_box("Counter%d" % k2, Vector3(2.2, 1.2, 3.6), counter, _mat(Color(0.85, 0.4, 0.5)), g)
		_own(_mi("Display%d" % k2, _box(Vector3(2.0, 0.9, 3.4)), _mat(Color(0.95, 0.75, 0.5, 0.7), 0.1), Transform3D(counter.basis, counter.origin + Vector3(0, 1.0, 0))), g)
		var booth := _xform_on(d, _width_at(d) * 0.5 + 1.6, 0.6)
		_solid_box("Booth%d" % k2, Vector3(2.2, 1.2, 3.0), booth, _mat(Color(0.7, 0.15, 0.15)), g)
		_prop("can", _xform_on(d + 1.5, -(_width_at(d) * 0.5 - 0.4), 0.0).origin, Vector3(0.6, 1.0, 0.6), Color(0.85, 0.85, 0.85), g)   # stools
		_light("ShopLight%d" % k2, _xform_on(d, 0.0, 4.5).origin, Color(1.0, 0.8, 0.55), 1.4, 10.0, g)
		d += 4.0
		k2 += 1
	_label("DONUTS · COFFEE", _xform_on(_nd("shop_in", -6.0), 0.0, 7.0).origin, -(_frame(_nd("shop_in", -6.0))[1] as Vector3), 90, Color(1, 0.6, 0.75), g)
	_audio_zone("Shop", _frame(_nd("donut"))[0] + Vector3(0, 3, 0), Vector3(44, 8, 20), ["hush"], g)


var _stone_tops: Array = []   # headstones: [foot, size, tilt] (rounded tops in _concept)
var _mausoleums: Array = []
var _town: Array = []         # [xform, size, brick?]

func _cemetery() -> void:
	var g := _group("Cemetery")
	var granite := _mat(Color(0.55, 0.55, 0.56), 0.9)
	var marble := _mat(Color(0.82, 0.8, 0.76), 0.7)
	# Headstones in rows (solid ones near the road, the rest scattered).
	var xs: Array = []
	var near := 0
	for row in 22:
		for col in 30:
			var x := -30.0 + col * 6.0 + (row % 2) * 2.0 + rng.randf_range(-0.6, 0.6)
			var z := 95.0 + row * 6.0 + rng.randf_range(-0.6, 0.6)
			var clear := _road_clear(x, z)
			if clear < 2.0 or Vector2(x, z).distance_to(Vector2(0, 140)) < 40.0:
				continue
			var tilt := rng.randf_range(-0.12, 0.12)
			var size := Vector3(rng.randf_range(1.0, 1.6), rng.randf_range(1.2, 2.4), 0.35)
			if clear < 5.0 and near < 80:
				_solid_box("Stone%d" % near, size, Transform3D(Basis(Vector3.FORWARD, tilt), Vector3(x, size.y * 0.5, z)), granite if near % 3 else marble, g)
				near += 1
			else:
				xs.append(Transform3D(Basis(Vector3.FORWARD, tilt) * Basis.from_scale(size), Vector3(x, size.y * 0.5, z)))
			_stone_tops.append([Vector3(x, 0, z), size, tilt])
	_scatter("Headstones", _box(Vector3.ONE), granite, xs, [], g)
	# Mausoleums, a stone wall, iron fencing along the carriage road.
	for p in [Vector3(130, 0, 160), Vector3(80, 0, 200), Vector3(30, 0, 120), Vector3(150, 0, 125)]:
		if _road_clear(p.x, p.z) > 6.0:
			var yaw := rng.randf() * 0.4
			_solid_box("Mausoleum", Vector3(7, 6, 9), Transform3D(Basis(Vector3.UP, yaw), p + Vector3(0, 3, 0)), _stone(), g)
			_mausoleums.append(Transform3D(Basis(Vector3.UP, yaw), p))
	# (The iron fence along the carriage road is in _concept(): railings,
	# finials and stone piers, batched.)
	_solid_box("CemeteryWall", Vector3(4, 1.4, 160), Transform3D(Basis.IDENTITY, Vector3(165, 0.7, 170)), _mat(Color(0.5, 0.48, 0.44), 0.95), g)
	# Gate posts where the carriage road leaves for the plaza.
	for s: float in [-1.0, 1.0]:
		_solid_box("GatePost", Vector3(1.5, 4, 1.5), _xform_on(_nd("gate"), s * (_width_at(_nd("gate")) * 0.5 + 1.0), 2.0), granite, g)
	# The creek and the little bridge.
	var water := _mat(Color(0.25, 0.35, 0.4, 0.85), 0.05)
	_own(_mi("Creek", _box(Vector3(6, 0.2, 44)), water, Transform3D(Basis(Vector3.UP, -0.64), Vector3(53, -1.0, 159))), g)
	_tree_cover(g)


func _tree_cover(g: Node) -> void:
	var cem := func(x: float, z: float, _gy: float) -> bool:
		return z > 92.0 and x > -40.0 and x < 165.0
	_trees(90, -40.0, 92.0, 165.0, 230.0, cem, g, Color(0.15, 0.3, 0.12), Color(0.25, 0.42, 0.16), 4.0, Vector2(10.0, 16.0), true)
	_trees(30, -40.0, 92.0, 165.0, 230.0, cem, g, Color(0.2, 0.4, 0.14), Color(0.3, 0.5, 0.18), 5.0, Vector2(8.0, 12.0))
	var town := func(x: float, z: float, _gy: float) -> bool:
		if x > -60.0 and x < 280.0 and z > -110.0 and z < 90.0:
			return false
		return z > 92.0 or x < -60.0 or z < -110.0 or x > 280.0
	_trees(260, -160.0, -220.0, 360.0, 300.0, town, g, Color(0.2, 0.4, 0.13), Color(0.35, 0.55, 0.18), 8.0)
	# Town blocks round the edge so the streets feel like a city.
	for k in 18:
		var a := TAU * k / 18.0
		var p := Vector3(110 + cos(a) * 230.0, 0, 20 + sin(a) * 210.0)
		var h := rng.randf_range(12, 30)
		var bxf := Transform3D(Basis(Vector3.UP, a), p + Vector3(0, h * 0.5, 0))
		var brick := k % 3 != 0
		if not _box_clear(bxf, Vector3(40, h, 30), 3.0):
			continue   # (one used to stand across the last turn)
		_solid_box("Block%d" % k, Vector3(40, h, 30), bxf, _brick() if brick else _stone(), g)
		_town.append([bxf, Vector3(40, h, 30), brick])


# ================================================================ the concept
# Oct 8 restyle, from Rauel's level concept (design/concepts/meriden_city_hall
# .jpg): a cream limestone Beaux-Arts city hall with green copper roofs, a
# domed clock tower, rows of arched windows glowing warm, columns and a
# pediment over the grand arch; balustrades, urns, stairs and flower beds
# round a paved plaza with a bronze statue; black lanterns; the donut shop
# with the giant pink donut on its roof and pink umbrellas; a cemetery of
# rounded headstones, cypresses, a stone chapel and iron railings; red-brick
# and stone town houses with pitched roofs; the river with its arched stone
# bridge, a church steeple and green hills beyond.

var _parts := {}
var _unit_box := BoxMesh.new()
var _copper: StandardMaterial3D
var _lit: Array = []          # window glass, warm (several brightnesses)
var _dark_glass: StandardMaterial3D
var _trim: StandardMaterial3D
var _iron: StandardMaterial3D
var _bronze: StandardMaterial3D
var _wood: StandardMaterial3D
var _slate: StandardMaterial3D

func _part(mesh: Mesh, mat: Material, xf: Transform3D) -> void:
	if mesh is BoxMesh:
		var sz := (mesh as BoxMesh).size
		xf = Transform3D(Basis(xf.basis.x * sz.x, xf.basis.y * sz.y, xf.basis.z * sz.z), xf.origin)
		mesh = _unit_box
	var mk := "%s|%s|%s" % [mesh.get_class(), mesh.get_aabb().size.snappedf(0.001), _mesh_key(mesh)]
	var m := mat as StandardMaterial3D
	var key := mk + ("|%s|%.3f|%.3f|%s|%.2f|%s" % [m.albedo_color, m.roughness, m.metallic, m.emission_enabled, m.emission_energy_multiplier, m.transparency] if m else "|%d" % mat.get_instance_id())
	if not _parts.has(key):
		_parts[key] = [mesh, mat, []]
	(_parts[key][2] as Array).append(xf)


func _flush_parts(g: Node) -> void:
	var i := 0
	for key in _parts:
		var e: Array = _parts[key]
		_scatter("Parts%d" % i, e[0], e[1], e[2], [], g)
		i += 1
	_parts.clear()


func _concept() -> void:
	var g := _group("Concept")
	_copper = _mat(Color(0.36, 0.62, 0.54), 0.55, 0.35)
	for e in [0.7, 1.1, 1.6]:
		var m := _mat(Color(1.0, 0.78, 0.45), 0.25, 0.0, e)
		_lit.append(m)
	_dark_glass = _mat(Color(0.2, 0.27, 0.33), 0.15, 0.4)
	_trim = _mat(Color(0.93, 0.89, 0.8), 0.7)
	_iron = _mat(Color(0.06, 0.06, 0.07), 0.45, 0.5)
	_bronze = _mat(Color(0.28, 0.4, 0.33), 0.45, 0.6)
	_wood = _mat(Color(0.42, 0.26, 0.15), 0.75)
	_slate = _mat(Color(0.3, 0.32, 0.36), 0.75)
	_hall_dress(g)
	_tower_dress(g)
	_lobby_dress(g)
	_library_dress(g)
	_plaza_dress(g)
	_lamps(g)
	_donut_shop(g)
	_cemetery_dress(g)
	_town_dress(g)
	_far_view(g)
	_flush_parts(g)


## A copper hip roof over a w x d footprint (ridge along the longer side).
func _hip_roof(node_name: String, center: Vector3, w: float, d: float, h: float, parent: Node, yaw := 0.0) -> void:
	var hw := w * 0.5
	var hd := d * 0.5
	var pts: PackedVector3Array
	if d >= w:
		pts = PackedVector3Array([Vector3(-hw, 0, -hd), Vector3(hw, 0, -hd), Vector3(-hw, 0, hd), Vector3(hw, 0, hd), Vector3(0, h, -hd + hw * 0.9), Vector3(0, h, hd - hw * 0.9)])
	else:
		pts = PackedVector3Array([Vector3(-hw, 0, -hd), Vector3(hw, 0, -hd), Vector3(-hw, 0, hd), Vector3(hw, 0, hd), Vector3(-hw + hd * 0.9, h, 0), Vector3(hw - hd * 0.9, h, 0)])
	_own(_mi(node_name, _hull_mesh(pts), _copper, Transform3D(Basis(Vector3.UP, yaw), center)), parent)
	# The ridge and the hip edges in a lighter copper.
	_part(_box(Vector3(0.3, 0.3, maxf(d - w * 1.8, 0.3) if d >= w else 0.3)), _trim, Transform3D(Basis(Vector3.UP, yaw), center + Basis(Vector3.UP, yaw) * Vector3(0, h + 0.1, 0)))


## An arched window on a wall: `at` = centre of its rectangle on the wall
## face, `n` = outward, `w` x `h` (h includes the round head).
func _window(at: Vector3, n: Vector3, w: float, h: float, lit := true, frame := true) -> void:
	var nn := Vector3(n.x, 0, n.z).normalized()
	var b := Basis.looking_at(-nn, Vector3.UP)   # local +z = outward
	var rect_h := h - w * 0.5
	var glass: Material = _lit[rng.randi() % _lit.size()] if lit else _dark_glass
	var base := at - Vector3.UP * (h * 0.5)
	if frame:
		_part(_box(Vector3(w + 0.7, rect_h + 0.35, 0.2)), _trim, Transform3D(b, base + Vector3.UP * (rect_h * 0.5) + nn * 0.08))
		_part(_cyl((w + 0.7) * 0.5, 0.2, -1.0, 14), _trim, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), base + Vector3.UP * rect_h + nn * 0.08))
		_part(_box(Vector3(w + 1.0, 0.25, 0.45)), _trim, Transform3D(b, base + nn * 0.2))           # sill
		_part(_box(Vector3(0.5, 0.6, 0.3)), _trim, Transform3D(b, base + Vector3.UP * (h + 0.1) + nn * 0.14))   # keystone
	_part(_box(Vector3(w, rect_h, 0.12)), glass, Transform3D(b, base + Vector3.UP * (rect_h * 0.5) + nn * 0.2))
	_part(_cyl(w * 0.5, 0.12, -1.0, 14), glass, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), base + Vector3.UP * rect_h + nn * 0.19))
	# Mullions.
	_part(_box(Vector3(0.1, rect_h, 0.06)), _trim, Transform3D(b, base + Vector3.UP * (rect_h * 0.5) + nn * 0.28))
	_part(_box(Vector3(w, 0.1, 0.06)), _trim, Transform3D(b, base + Vector3.UP * (rect_h * 0.55) + nn * 0.28))


## A row of windows along a straight wall face from `a` to `b` (at the
## windows' centre height), every `step`.
func _window_row(a: Vector3, b: Vector3, n: Vector3, step: float, w: float, h: float, lit_frac := 0.65) -> void:
	var len := a.distance_to(b)
	var count := int(len / step)
	for i in count:
		var p := a.lerp(b, (i + 0.5) / float(count))
		_window(p, n, w, h, rng.randf() < lit_frac)


## A cornice band and a balustrade (balusters, rail, pedestals with urns)
## along a straight edge at height y.
func _balustrade(a: Vector3, b: Vector3, urns := true, h := 1.1) -> void:
	var d := b - a
	var len := Vector2(d.x, d.z).length()
	if len < 0.5:
		return
	var dir := Vector3(d.x, 0, d.z).normalized()
	var bs := Basis.looking_at(dir, Vector3.UP)
	var mid := (a + b) * 0.5
	_part(_box(Vector3(0.6, 0.18, len)), _trim, Transform3D(bs, mid + Vector3.UP * 0.09))
	_part(_box(Vector3(0.55, 0.16, len)), _trim, Transform3D(bs, mid + Vector3.UP * (h - 0.08)))
	var n := int(len / 0.55)
	for i in n:
		var p := a.lerp(b, (i + 0.5) / float(n))
		_part(_cyl(0.12, h - 0.3, 0.09, 6), _trim, Transform3D(Basis.IDENTITY, p + Vector3.UP * (h * 0.5)))
	var piers := int(len / 7.0) + 1
	for i in piers + 1:
		var p := a.lerp(b, float(i) / float(piers))
		_part(_box(Vector3(0.75, h + 0.25, 0.75)), _trim, Transform3D(bs, p + Vector3.UP * ((h + 0.25) * 0.5)))
		if urns and (i == 0 or i == piers or i % 2 == 0):
			_part(_sphere(0.36, 8), _trim, Transform3D(Basis.IDENTITY, p + Vector3.UP * (h + 0.6)))
			_part(_cyl(0.14, 0.3, 0.26, 6), _trim, Transform3D(Basis.IDENTITY, p + Vector3.UP * (h + 0.3)))


func _hall_dress(g0: Node) -> void:
	var g := _group("HallDress", g0)
	var granite := _mat(Color(0.5, 0.49, 0.47), 0.85)
	# Copper roofs: the west wing, the centre (doors + east wing), the
	# library; cornices round their tops.
	_part(_box(Vector3(43.2, 1.0, 75.2)), _trim, Transform3D(Basis.IDENTITY, Vector3(-29, 22.2, -52)))
	_hip_roof("RoofWest", Vector3(-29, 22.7, -52), 41.0, 73.0, 8.0, g)
	_part(_box(Vector3(16, 8.4, 23)), _stone(), Transform3D(Basis.IDENTITY, Vector3(0, 17.6, -30.5)))   # (over the lobby ceiling)
	_part(_box(Vector3(27.2, 1.0, 29.2)), _trim, Transform3D(Basis.IDENTITY, Vector3(5, 22.2, -28.5)))
	_hip_roof("RoofCentre", Vector3(5, 22.7, -28.5), 25.5, 27.5, 7.0, g)
	# Balustrades and urns along the front edges.
	_balustrade(Vector3(-50.3, 22.7, -14.8), Vector3(-8.2, 22.7, -14.8))
	_balustrade(Vector3(-50.3, 22.7, -89.2), Vector3(-50.3, 22.7, -14.8))
	_balustrade(Vector3(8.2, 22.7, -13.8), Vector3(18.3, 22.7, -13.8))
	# A granite plinth course along the fronts.
	_part(_box(Vector3(42.4, 1.6, 0.5)), granite, Transform3D(Basis.IDENTITY, Vector3(-29, 0.8, -14.8)))
	_part(_box(Vector3(0.5, 1.6, 74.4)), granite, Transform3D(Basis.IDENTITY, Vector3(-50.2, 0.8, -52)))
	_part(_box(Vector3(10.4, 1.6, 0.5)), granite, Transform3D(Basis.IDENTITY, Vector3(13, 0.8, -13.8)))
	# A string course between the floors.
	_part(_box(Vector3(42.6, 0.45, 0.6)), _trim, Transform3D(Basis.IDENTITY, Vector3(-29, 9.6, -14.8)))
	_part(_box(Vector3(0.6, 0.45, 74.6)), _trim, Transform3D(Basis.IDENTITY, Vector3(-50.2, 9.6, -52)))
	# Windows: two floors of arched windows, pilasters between.
	_window_row(Vector3(-49, 5.3, -15), Vector3(-9, 5.3, -15), Vector3(0, 0, 1), 4.4, 2.2, 5.4)
	_window_row(Vector3(-49, 15.6, -15), Vector3(-9, 15.6, -15), Vector3(0, 0, 1), 4.4, 2.2, 6.0)
	_window_row(Vector3(-50, 5.3, -88), Vector3(-50, 5.3, -16), Vector3(-1, 0, 0), 5.0, 2.2, 5.4)
	_window_row(Vector3(-50, 15.6, -88), Vector3(-50, 15.6, -16), Vector3(-1, 0, 0), 5.0, 2.2, 6.0)
	_window_row(Vector3(8.5, 5.3, -14), Vector3(17.5, 5.3, -14), Vector3(0, 0, 1), 4.5, 2.0, 5.2)
	_window_row(Vector3(8.5, 15.6, -14), Vector3(17.5, 15.6, -14), Vector3(0, 0, 1), 4.5, 2.0, 5.8)
	_window_row(Vector3(18, 5.3, -41), Vector3(18, 5.3, -15), Vector3(1, 0, 0), 5.0, 2.0, 5.2)
	_window_row(Vector3(18, 15.6, -41), Vector3(18, 15.6, -15), Vector3(1, 0, 0), 5.0, 2.0, 5.8)
	for i in 10:
		var x := -49.0 + i * 4.4
		_part(_box(Vector3(0.7, 21.0, 0.35)), _trim, Transform3D(Basis.IDENTITY, Vector3(x, 10.5, -14.85)))
	# The grand arch over the doors: voussoirs, a glowing fan window, the
	# keystone, and a deep frame round the opening.
	var c := Vector3(0, 14.0, -14.7)
	var fan := PackedVector3Array()
	for k in 17:
		var a := PI * float(k) / 16.0
		fan.append(Vector3(cos(a) * 6.6, sin(a) * 6.6, 0.0))
		fan.append(Vector3(cos(a) * 6.6, sin(a) * 6.6, 0.15))
	_own(_mi("FanWindow", _hull_mesh(fan), _lit[2], Transform3D(Basis.IDENTITY, c + Vector3(0, 0.02, 0.0))), g)
	for r in 5:
		_part(_box(Vector3(0.14, 6.4, 0.1)), _trim, Transform3D(Basis(Vector3.BACK, (r - 2) * 0.5), c + Basis(Vector3.BACK, (r - 2) * 0.5) * Vector3(0, 3.2, 0.2)))
	for k in 13:
		var a := PI * float(k) / 12.0
		var p := c + Vector3(cos(a) * 7.3, sin(a) * 7.3, 0.25)
		_part(_box(Vector3(1.6, 1.1, 0.7)), _trim, Transform3D(Basis(Vector3.BACK, a - PI * 0.5), p))
	for s: float in [-1.0, 1.0]:
		_part(_box(Vector3(1.1, 14.0, 0.8)), _trim, Transform3D(Basis.IDENTITY, Vector3(s * 7.9, 7.0, -14.6)))
	# Columns: bases, capitals, and a second pair outside the first.
	for x: float in [-12.6, 12.6]:
		_solid_cyl("Column2", 0.8, 14.0, Vector3(x, 7, -13.0), _trim, g)
	for x: float in [-12.6, -10.0, 10.0, 12.6]:
		var z := -14.0 if absf(x) < 11.0 else -13.0
		_part(_box(Vector3(2.0, 0.8, 2.0)), _trim, Transform3D(Basis.IDENTITY, Vector3(x, 0.4, z)))
		_part(_box(Vector3(2.1, 0.7, 2.1)), _trim, Transform3D(Basis.IDENTITY, Vector3(x, 14.2, z)))
		_part(_cyl(1.0, 0.5, 0.8, 12), _trim, Transform3D(Basis.IDENTITY, Vector3(x, 13.65, z)))
	# The entablature on the columns and the pediment's cornice and emblem.
	_part(_box(Vector3(30.0, 1.6, 2.6)), _trim, Transform3D(Basis.IDENTITY, Vector3(0, 15.0, -13.6)))
	_part(_box(Vector3(31.0, 0.6, 4.6)), _trim, Transform3D(Basis.IDENTITY, Vector3(0, 22.3, -16)))
	for s: float in [-1.0, 1.0]:
		_part(_box(Vector3(17.0, 0.5, 4.4)), _trim, Transform3D(Basis(Vector3.BACK, s * -0.38), Vector3(s * 7.6, 25.1, -16.0)))
	_part(_cyl(1.6, 0.3, -1.0, 16), _copper, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 24.4, -13.9)))
	for p: Vector3 in [Vector3(0, 28.6, -16), Vector3(-15, 23.3, -16), Vector3(15, 23.3, -16)]:
		_part(_sphere(0.6, 8), _trim, Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.7))
		_part(_cyl(0.35, 0.6, 0.6, 8), _trim, Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.1))
	# The front steps either side of the drive (not where the cars go).
	for s: float in [-1.0, 1.0]:
		for k in 4:
			var depth := 2.0 * (4 - k)
			var size := Vector3(10.0, 0.32 * (k + 1), depth)
			var xf := Transform3D(Basis.IDENTITY, Vector3(s * 19.0, size.y * 0.5, -13.0 + depth * 0.5))
			if _box_clear(xf, size, 0.6):
				_part(_box(size), _trim, xf)
		_part(_box(Vector3(0.9, 2.0, 8.6)), _trim, Transform3D(Basis.IDENTITY, Vector3(s * 13.6, 1.0, -9.0)))   # cheek walls
		_part(_sphere(0.5, 8), _trim, Transform3D(Basis.IDENTITY, Vector3(s * 13.6, 2.5, -5.0)))
	# The east wing the roof run crosses: limestone, cornice, windows, a
	# balustrade round its roof.
	_part(_box(Vector3(56.8, 1.0, 46.8)), _trim, Transform3D(Basis.IDENTITY, Vector3(92, TOP_Y - 1.0, -62)))
	for y in [5.0, 14.0, 23.0]:
		_window_row(Vector3(66, y, -39), Vector3(119, y, -39), Vector3(0, 0, 1), 5.2, 2.2, 5.4)
		_window_row(Vector3(120, y, -84), Vector3(120, y, -40), Vector3(1, 0, 0), 5.2, 2.2, 5.4)
		_window_row(Vector3(66, y, -85), Vector3(119, y, -85), Vector3(0, 0, -1), 5.2, 2.2, 5.4, 0.4)
	_balustrade(Vector3(64.2, TOP_Y - 0.5, -38.6), Vector3(119.8, TOP_Y - 0.5, -38.6), true, 0.9)
	_balustrade(Vector3(64.2, TOP_Y - 0.5, -85.4), Vector3(119.8, TOP_Y - 0.5, -85.4), true, 0.9)


func _tower_dress(g0: Node) -> void:
	var g := _group("TowerDress", g0)
	var c := Vector3(TOWER.x, 0, TOWER.y)
	var h := TOP_Y + 14.0
	var door_a := atan2(-58.5 - TOWER.y, 29.0 - TOWER.x)
	var exit_a := atan2(-58.5 - TOWER.y, 61.0 - TOWER.x)
	var out_r := TOWER_R + 1.0
	# Cornice rings and pilasters on the outside.
	for y in [7.4, 21.0, h - 0.4]:
		var t := TorusMesh.new()
		t.inner_radius = out_r - 0.2
		t.outer_radius = out_r + (0.9 if y > 40.0 else 0.6)
		t.rings = 48
		t.ring_segments = 6
		_own(_mi("Cornice", t, _trim, Transform3D(Basis.from_scale(Vector3(1.0, 0.7, 1.0)), c + Vector3(0, y, 0))), g)
	for i in 16:
		var a := TAU * (i + 0.5) / 16.0
		var n := Vector3(cos(a), 0, sin(a))
		if absf(wrapf(a - door_a, -PI, PI)) < 0.3:
			continue
		var bot := 0.0
		var top := h
		if absf(wrapf(a - exit_a, -PI, PI)) < 0.45:
			_part(_box(Vector3(0.9, TOP_Y - 1.0, 0.4)), _trim, Transform3D(Basis.looking_at(-n, Vector3.UP), c + n * (out_r + 0.15) + Vector3.UP * ((TOP_Y - 1.0) * 0.5)))
			continue
		_part(_box(Vector3(0.9, top - bot, 0.4)), _trim, Transform3D(Basis.looking_at(-n, Vector3.UP), c + n * (out_r + 0.15) + Vector3.UP * ((top + bot) * 0.5)))
	# Windows round the tower: two rows, clear of the doors and the clocks.
	for i in 16:
		var a := TAU * float(i) / 16.0
		if absf(wrapf(a - door_a, -PI, PI)) < 0.4 or absf(wrapf(a - exit_a, -PI, PI)) < 0.55:
			continue
		var n := Vector3(cos(a), 0, sin(a))
		_window(c + n * out_r + Vector3.UP * 13.5, n, 2.0, 5.6, rng.randf() < 0.7)
		var near_clock := false
		for ca in [0.0, PI * 0.5, PI, PI * 1.5]:
			if absf(wrapf(a - ca, -PI, PI)) < 0.25:
				near_clock = true
		if not near_clock:
			_window(c + n * out_r + Vector3.UP * 28.0, n, 1.8, 5.0, rng.randf() < 0.7)
	# Inside: warm arched windows on the inner wall and hanging lanterns.
	for i in 12:
		var a := TAU * (i + 0.25) / 12.0
		if absf(wrapf(a - door_a, -PI, PI)) < 0.4 or absf(wrapf(a - exit_a, -PI, PI)) < 0.55:
			continue
		var n := Vector3(cos(a), 0, sin(a))
		_window(c + n * (TOWER_R - 1.0) + Vector3.UP * (h - 6.0), -n, 2.2, 6.0, true, false)
	# Four clock faces: white dial, dark ring, hour marks, gilt hands.
	var gilt := _mat(Color(0.85, 0.65, 0.25), 0.35, 0.8)
	for ca in [0.0, PI * 0.5, PI, PI * 1.5]:
		var n := Vector3(cos(ca), 0, sin(ca))
		var b := Basis.looking_at(-n, Vector3.UP)
		var p := c + n * (out_r + 0.3) + Vector3.UP * 35.5
		_part(_cyl(4.4, 0.3, -1.0, 28), _mat(Color(0.18, 0.2, 0.22), 0.5, 0.4), Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), p))
		_part(_cyl(3.9, 0.3, -1.0, 28), _mat(Color(0.97, 0.95, 0.88), 0.4), Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), p + n * 0.08))
		for m in 12:
			var ma := TAU * m / 12.0
			_part(_box(Vector3(0.25, 0.7, 0.08)), _mat(Color(0.1, 0.1, 0.1), 0.6), Transform3D(b * Basis(Vector3.BACK, ma), p + n * 0.25 + b * Vector3(sin(ma) * 3.3, cos(ma) * 3.3, 0)))
		_part(_box(Vector3(0.28, 2.6, 0.08)), gilt, Transform3D(b * Basis(Vector3.BACK, -0.9), p + n * 0.33 + b * (Vector3(sin(0.9), cos(0.9), 0) * 1.2)))
		_part(_box(Vector3(0.22, 3.3, 0.08)), gilt, Transform3D(b * Basis(Vector3.BACK, 2.6), p + n * 0.35 + b * (Vector3(sin(-2.6), cos(-2.6), 0) * 1.55)))
		# A little pediment over each clock.
		var pr := PrismMesh.new()
		pr.size = Vector3(10.0, 2.4, 1.0)
		_own(_mi("ClockPediment", pr, _trim, Transform3D(b, p + Vector3.UP * 5.6 + n * 0.2)), g)
	# The drum, its colonnade, the copper dome, the lantern and the finial.
	var drum := _cyl(TOWER_R - 1.5, 5.0, -1.0, 40)
	_own(_mi("Drum", drum, _stone(), Transform3D(Basis.IDENTITY, c + Vector3.UP * (h + 2.5))), g)
	for i in 20:
		var a := TAU * i / 20.0
		_part(_cyl(0.42, 5.0, 0.36, 8), _trim, Transform3D(Basis.IDENTITY, c + Vector3(cos(a), 0, sin(a)) * (TOWER_R - 1.0) + Vector3.UP * (h + 2.5)))
	var ring := _cyl(TOWER_R + 0.2, 0.9, -1.0, 40)
	_own(_mi("DrumCornice", ring, _trim, Transform3D(Basis.IDENTITY, c + Vector3.UP * (h + 5.4))), g)
	var dome := SphereMesh.new()
	dome.radius = TOWER_R - 2.5
	dome.height = (TOWER_R - 2.5)
	dome.is_hemisphere = true
	dome.radial_segments = 40
	dome.rings = 14
	_own(_mi("Dome", dome, _copper, Transform3D(Basis.from_scale(Vector3(1.0, 1.25, 1.0)), c + Vector3.UP * (h + 5.8))), g)
	# Bands round the dome.
	for k in 3:
		var t := 0.35 + k * 0.33
		var bt := TorusMesh.new()
		bt.inner_radius = (TOWER_R - 2.5) * cos(t * PI * 0.5) - 0.1
		bt.outer_radius = bt.inner_radius + 0.5
		bt.rings = 40
		bt.ring_segments = 4
		_own(_mi("DomeBand", bt, _mat(Color(0.5, 0.76, 0.66), 0.5, 0.4), Transform3D(Basis.IDENTITY, c + Vector3.UP * (h + 5.8 + (TOWER_R - 2.5) * sin(t * PI * 0.5) * 1.25))), g)
	var top := h + 5.8 + (TOWER_R - 2.5) * 1.25
	_own(_mi("Lantern", _cyl(3.0, 4.5, -1.0, 16), _stone(), Transform3D(Basis.IDENTITY, c + Vector3.UP * (top + 1.8))), g)
	for i in 8:
		var a := TAU * i / 8.0
		_part(_box(Vector3(0.6, 3.0, 0.2)), _lit[1], Transform3D(Basis(Vector3.UP, -a + PI * 0.5), c + Vector3(cos(a) * 3.02, top + 1.9, sin(a) * 3.02)))
	var ld := SphereMesh.new()
	ld.radius = 3.4
	ld.height = 3.4
	ld.is_hemisphere = true
	_own(_mi("LanternDome", ld, _copper, Transform3D(Basis.IDENTITY, c + Vector3.UP * (top + 4.0))), g)
	_own(_mi("Finial", _cyl(0.05, 5.0, 0.35, 8), gilt, Transform3D(Basis.IDENTITY, c + Vector3.UP * (top + 9.2))), g)
	_own(_mi("FinialBall", _sphere(0.6, 8), gilt, Transform3D(Basis.IDENTITY, c + Vector3.UP * (top + 7.2))), g)
	# More warm light inside now the dome closes the top.
	for k in 4:
		var a := TAU * (k + 0.5) / 4.0
		_light("TowerWarm%d" % k, c + Vector3(cos(a) * 8.0, TOP_Y + 8.0, sin(a) * 8.0), Color(1.0, 0.8, 0.55), 1.6, 26.0, g)
	# Hanging lanterns on chains round the ramp.
	for k in 10:
		var a := TAU * k / 10.0
		var p := c + Vector3(cos(a) * (RAMP_R - 7.0), 0, sin(a) * (RAMP_R - 7.0))
		var y := 10.0 + float(k % 5) * 6.0
		_part(_cyl(0.03, h - y - 2.0, -1.0, 4), _iron, Transform3D(Basis.IDENTITY, p + Vector3.UP * (y + (h - y - 2.0) * 0.5 + 0.6)))
		_part(_cyl(0.45, 1.1, 0.3, 6), _lit[2], Transform3D(Basis.IDENTITY, p + Vector3.UP * y))
		_part(_cyl(0.55, 0.3, 0.1, 6), _iron, Transform3D(Basis.IDENTITY, p + Vector3.UP * (y + 0.65)))


func _lobby_dress(g0: Node) -> void:
	var g := _group("LobbyDress", g0)
	# Warm wood: beams across the ceiling, panelling along the walls, brass
	# lanterns hanging between the columns.
	var d0 := _nd("doors", 2.0)
	var d1 := _nd("tower_door", -6.0)
	var d := d0
	while d < d1:
		var w := _width_at(d)
		var xf := _xform_on(d, 0.0, 11.55)
		_part(_box(Vector3(w + 5.0, 0.7, 0.7)), _wood, xf)
		d += 4.0
	for side: float in [-1.0, 1.0]:
		_edge_walls("Panel%s" % ("L" if side < 0 else "R"), d0, d1, side, 2.2, _wood, g, 2.2, 0.3, 0.0)
	d = d0 + 3.0
	while d < d1 - 2.0:
		var p := _xform_on(d, 0.0, 9.0).origin
		_part(_cyl(0.04, 2.5, -1.0, 4), _iron, Transform3D(Basis.IDENTITY, p + Vector3.UP * 1.6))
		_part(_cyl(0.55, 1.2, 0.35, 6), _lit[2], Transform3D(Basis.IDENTITY, p))
		_part(_cyl(0.7, 0.35, 0.15, 6), _mat(Color(0.7, 0.55, 0.25), 0.35, 0.8), Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.75))
		d += 10.0


func _library_dress(g0: Node) -> void:
	var g := _group("LibraryDress", g0)
	# Books on every shelf, spines facing the aisle (one MultiMesh).
	var spines: Array = []
	var cols: Array = []
	var palette := [Color(0.55, 0.12, 0.1), Color(0.12, 0.25, 0.45), Color(0.15, 0.38, 0.22), Color(0.6, 0.45, 0.2), Color(0.35, 0.2, 0.32), Color(0.72, 0.62, 0.45), Color(0.2, 0.2, 0.22), Color(0.62, 0.28, 0.12)]
	for sh in _shelves:
		var p: Vector3 = sh[0]
		var fwd: Vector3 = sh[1]
		var ctr: Vector3 = sh[2]
		var to_road := Vector3(ctr.x - p.x, 0, ctr.z - p.z).normalized()
		var b := Basis.looking_at(fwd, Vector3.UP)
		for row in 4:
			var y := p.y + 0.45 + row * 1.15
			var t := -1.55
			while t < 1.5:
				var bw := rng.randf_range(0.14, 0.3)
				var bh := rng.randf_range(0.6, 0.95)
				var q := p + fwd * (t + bw * 0.5) + to_road * 0.62 + Vector3.UP * (y - p.y + bh * 0.5)
				spines.append(Transform3D(b * Basis.from_scale(Vector3(0.2, bh, bw)), q))
				cols.append(palette[rng.randi() % palette.size()].lightened(rng.randf_range(-0.1, 0.15)))
				t += bw + 0.02
		# Shelf boards between the rows, facing the aisle.
		for row in 5:
			_part(_box(Vector3(0.3, 0.1, 3.4)), _wood, Transform3D(b, p + to_road * 0.62 + Vector3.UP * (0.4 + row * 1.15)))
	_scatter("Books", _box(Vector3.ONE), _vertex_color_mat(0.7), spines, cols, g)
	# Outside: windows on the brick, a copper roof, a cornice.
	_part(_box(Vector3(73.0, 1.0, 101.0)), _trim, Transform3D(Basis.IDENTITY, Vector3(236, 24.3, -45)))
	_hip_roof("LibraryRoofCopper", Vector3(236, 24.8, -45), 71.0, 99.0, 9.0, g)
	for y in [6.0, 17.0]:
		_window_row(Vector3(204, y, 5), Vector3(270, y, 5), Vector3(0, 0, 1), 5.5, 2.4, 6.0, 0.8)
		_window_row(Vector3(273, y, -93), Vector3(273, y, 3), Vector3(1, 0, 0), 5.5, 2.4, 6.0, 0.8)
		_window_row(Vector3(204, y, -96), Vector3(270, y, -96), Vector3(0, 0, -1), 5.5, 2.4, 6.0, 0.6)
	# Green reading lamps and warm pools of light in the stacks.
	for l in 8:
		var p := Vector3(214.0 + (l % 4) * 16.0, 16.0, -80.0 + (l / 4) * 50.0)
		_light("LibWarm%d" % l, p, Color(1.0, 0.78, 0.5), 1.2, 22.0, g)


func _plaza_dress(g0: Node) -> void:
	var g := _group("PlazaDress", g0)
	# Pavers over the plaza wherever it's off the road.
	var paver_a := _mat(Color(0.82, 0.76, 0.66), 0.85)
	var paver_b := _mat(Color(0.74, 0.68, 0.6), 0.85)
	var x := -46.0
	while x <= 46.0:
		var z := -12.0
		while z <= 118.0:
			if _road_clear(x, z) > 2.2 and Vector2(x, z).distance_to(Vector2(_beside("plaza", 10.0, -22.0).x, _beside("plaza", 10.0, -22.0).z)) > 6.5:
				_part(_box(Vector3(3.85, 0.06, 3.85)), paver_a if (int(x / 4.0) + int(z / 4.0)) % 2 == 0 else paver_b, Transform3D(Basis.IDENTITY, Vector3(x, 0.03, z)))
			z += 4.0
		x += 4.0
	# Balustrades along both sides of the drive up to the hall (with breaks
	# for the paths), urns on the piers.
	for side: float in [-1.0, 1.0]:
		var d := _nd("start", -36.0)
		while d < _nd("doors", -10.0):
			var a := _xform_on(d, side * (_width_at(d) * 0.5 + 4.5), 0.0).origin
			var b := _xform_on(d + 12.0, side * (_width_at(d + 12.0) * 0.5 + 4.5), 0.0).origin
			if _road_clear(a.x, a.z) > 2.0 and _road_clear(b.x, b.z) > 2.0:
				_balustrade(Vector3(a.x, 0.0, a.z), Vector3(b.x, 0.0, b.z), true, 1.0)
			d += 16.0
	# Flower beds: low stone curbs, flowers, a bush or two.
	var flowers: Array = []
	var fcols: Array = []
	var fpal := [Color(1.0, 0.55, 0.12), Color(1.0, 0.8, 0.2), Color(0.95, 0.35, 0.3), Color(0.98, 0.6, 0.75), Color(1.0, 1.0, 0.9)]
	var bushes: Array = []
	var beds := 0
	var d2 := _nd("start", -40.0)
	while d2 < _nd("doors", -6.0):
		for side: float in [-1.0, 1.0]:
			var ctr := _xform_on(d2, side * (_width_at(d2) * 0.5 + 10.5), 0.0)
			var size := Vector3(5.0, 0.45, 9.0)
			var bxf := Transform3D(ctr.basis, Vector3(ctr.origin.x, 0.22, ctr.origin.z))
			if not _box_clear(bxf, size, 0.6) or _road_clear(ctr.origin.x, ctr.origin.z) < 6.0:
				continue
			_curb("FlowerBed%d" % beds, Vector3(ctr.origin.x, 0, ctr.origin.z), atan2(-ctr.basis.z.x, -ctr.basis.z.z) + PI, size, _trim, g, 0.2)
			for k in 70:
				var lp := ctr * Vector3(rng.randf_range(-2.1, 2.1), 0.55, rng.randf_range(-4.1, 4.1))
				flowers.append(Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.7, 1.2)), lp))
				fcols.append(fpal[(beds + (k % 3)) % fpal.size()])
			for k in 2:
				var bp := ctr * Vector3(0, 0.45, (k - 0.5) * 4.0)
				bushes.append(Transform3D(Basis.from_scale(Vector3.ONE * 1.6).rotated(Vector3.UP, rng.randf() * TAU), bp))
			beds += 1
		d2 += 14.0
	_scatter("Flowers", _sphere(0.15, 6), _vertex_color_mat(0.8), flowers, fcols, g, false)
	_kit_scatter("PlazaBushes", KIT_BUSHES, bushes, [], g, 1.0)
	# The statue: a bronze figure in a long coat on a granite plinth, in a
	# round bed of orange flowers.
	var sp := _beside("start", -28.0, 27.0)
	if _road_clear(sp.x, sp.z) < 9.0:
		sp = _beside("start", -28.0, -27.0)
	var granite := _mat(Color(0.48, 0.47, 0.46), 0.8)
	_solid_cyl("StatueBed", 6.0, 0.5, sp + Vector3.UP * 0.25, _trim, g)
	for k in 120:
		var a := rng.randf() * TAU
		var r := rng.randf_range(3.2, 5.6)
		flowers.append(Transform3D.IDENTITY)
		_part(_sphere(0.15, 6), _mat(Color(1.0, 0.55, 0.12), 0.8) if k % 3 else _mat(Color(1.0, 0.8, 0.2), 0.8), Transform3D(Basis.IDENTITY, sp + Vector3(cos(a) * r, 0.6, sin(a) * r)))
	_solid_box("StatuePlinth", Vector3(2.6, 3.4, 2.6), Transform3D(Basis.IDENTITY, sp + Vector3.UP * 2.2), granite, g)
	_part(_box(Vector3(3.2, 0.4, 3.2)), granite, Transform3D(Basis.IDENTITY, sp + Vector3.UP * 0.7))
	_part(_box(Vector3(3.0, 0.35, 3.0)), granite, Transform3D(Basis.IDENTITY, sp + Vector3.UP * 4.05))
	var face := (_beside("start", -28.0, 0.0) - sp)
	var fb := Basis.looking_at(Vector3(face.x, 0, face.z).normalized(), Vector3.UP)
	var base := sp + Vector3.UP * 4.2
	var parts := [[_cyl(0.32, 1.8, 0.3, 8), Vector3(-0.35, 0.9, 0)], [_cyl(0.32, 1.8, 0.3, 8), Vector3(0.35, 0.9, 0)],
		[_cyl(0.75, 2.4, 0.55, 10), Vector3(0, 2.6, 0)], [_sphere(0.42, 10), Vector3(0, 4.2, 0)],
		[_cyl(0.2, 1.7, 0.18, 6), Vector3(-0.95, 2.9, -0.2)], [_cyl(0.48, 0.25, 0.48, 10), Vector3(0, 4.6, 0)]]
	for pt in parts:
		_own(_mi("Statue", pt[0], _bronze, Transform3D(fb, base + fb * pt[1])), g)
	_own(_mi("StatueArm", _cyl(0.2, 1.8, 0.16, 6), _bronze, Transform3D(fb * Basis(Vector3.RIGHT, -1.1), base + fb * Vector3(0.95, 3.5, -0.6))), g)
	_own(_mi("StatueHat", _cyl(0.32, 0.6, 0.36, 10), _bronze, Transform3D(fb, base + fb * Vector3(0, 5.0, 0))), g)
	# Trees round the plaza (the concept's round, full ones).
	var trunks: Array = []
	var d3 := _nd("start", -40.0)
	while d3 < _nd("doors", -14.0):
		for side: float in [-1.0, 1.0]:
			var p := _xform_on(d3, side * (_width_at(d3) * 0.5 + 18.0 + rng.randf_range(0, 6)), 0.0).origin
			if _road_clear(p.x, p.z) > 9.0 and _box_clear(Transform3D(Basis.IDENTITY, p + Vector3.UP * 4.0), Vector3(3, 8, 3), 1.0):
				var hh := rng.randf_range(9.0, 13.0)
				trunks.append(Transform3D(Basis.from_scale(Vector3(0.6 * hh * 0.1, 0.6 * hh, 0.6 * hh * 0.1)), p + Vector3.UP * hh * 0.3))
		d3 += 11.0
	_kit_trees(trunks, [], false, g)


func _lamps(g0: Node) -> void:
	var g := _group("Lanterns", g0)
	var posts: Array = []
	var bases: Array = []
	var heads: Array = []
	var caps: Array = []
	for pair in [["start", "doors", 14.0, -40.0], ["library_out", "alley", 18.0, 0.0], ["shop_out", "home", 20.0, 6.0]]:
		var d := _nd(pair[0], pair[3])
		var d1 := _nd(pair[1])
		var k := 0
		while d < d1:
			var side := 1.0 if k % 2 == 0 else -1.0
			if pair[0] == "start":
				side = 0.0
			for s: float in ([-1.0, 1.0] if side == 0.0 else [side]):
				var p := _xform_on(d, s * (_width_at(d) * 0.5 + 2.6), 0.0).origin
				if _road_clear(p.x, p.z) < 1.6:
					continue
				p.y = _ground_at(p.x, p.z)
				posts.append(Transform3D(Basis.IDENTITY, p + Vector3(0, 2.2, 0)))
				bases.append(Transform3D(Basis.IDENTITY, p + Vector3(0, 0.35, 0)))
				heads.append(Transform3D(Basis.IDENTITY, p + Vector3(0, 4.7, 0)))
				caps.append(Transform3D(Basis.IDENTITY, p + Vector3(0, 5.25, 0)))
			d += float(pair[2])
			k += 1
	_scatter("LampPosts", _cyl(0.1, 4.4, 0.08, 8), _iron, posts, [], g)
	_scatter("LampBases", _cyl(0.3, 0.7, 0.18, 8), _iron, bases, [], g)
	_scatter("LampHeads", _cyl(0.2, 0.75, 0.26, 6), _lit[2], heads, [], g, false)
	_scatter("LampCaps", _cyl(0.06, 0.4, 0.36, 6), _iron, caps, [], g)


func _donut_shop(g0: Node) -> void:
	var g := _group("DonutShop", g0)
	var s0 := _nd("shop_in", -3.0)
	var s1 := _nd("shop_out", 3.0)
	var mid := (s0 + s1) * 0.5
	var f := _frame(mid)
	var ctr: Vector3 = f[0]
	var fwd := Vector3(f[1].x, 0, f[1].z).normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	var len := s1 - s0 + 2.0
	var b := Basis.looking_at(fwd, Vector3.UP)
	var cream := _mat(Color(0.98, 0.9, 0.78), 0.8)
	var pink := _mat(Color(0.96, 0.5, 0.66), 0.6)
	# The shop's outside: walls, a parapet, a flat roof, fascia bands over
	# the doorways.
	for side: float in [-1.0, 1.0]:
		_part(_box(Vector3(0.6, 7.4, len)), cream, Transform3D(b, ctr + right * side * 8.4 + Vector3.UP * 3.5))
		_part(_box(Vector3(0.9, 0.6, len + 0.4)), pink, Transform3D(b, ctr + right * side * 8.5 + Vector3.UP * 7.3))
	_part(_box(Vector3(17.4, 0.5, len)), cream, Transform3D(b, ctr + Vector3.UP * 7.0))
	for end: float in [-1.0, 1.0]:
		var e := ctr + fwd * end * len * 0.5
		_part(_box(Vector3(17.4, 1.6, 0.6)), pink, Transform3D(b, e + Vector3.UP * 6.3))
		# Striped awning over each doorway.
		for k in 8:
			var col := pink if k % 2 == 0 else _mat(Color(1, 1, 1), 0.7)
			_part(_box(Vector3(1.6, 0.12, 2.4)), col, Transform3D(b * Basis(Vector3.RIGHT, end * 0.35), e + fwd * end * 1.0 + right * ((k - 3.5) * 1.6) + Vector3.UP * 5.3))
	# Shop windows along both sides (lit), with stripes of awning over them.
	for side: float in [-1.0, 1.0]:
		for k in int(len / 5.0):
			var t := -len * 0.5 + 2.5 + k * 5.0
			var p := ctr + right * side * 8.75 + fwd * t + Vector3.UP * 2.6
			_part(_box(Vector3(0.12, 2.6, 3.4)), _lit[1], Transform3D(b, p))
			for j in 4:
				var col := pink if j % 2 == 0 else _mat(Color(1, 1, 1), 0.7)
				_part(_box(Vector3(1.6, 0.1, 0.85)), col, Transform3D(b * Basis(Vector3.FORWARD, side * -0.4), ctr + right * side * 9.5 + fwd * (t - 1.3 + j * 0.85) + Vector3.UP * 4.5))
	# The giant donut on the roof, upright, facing the cars coming in.
	var dp := ctr + fwd * (-len * 0.25) + Vector3.UP * 13.6
	# (Faces up the alley the cars come down, iced on both sides.)
	var face := Vector3(0.5, 0, -0.86).normalized()
	var db := Basis.looking_at(face, Vector3.UP)   # local -z = face
	var torus := TorusMesh.new()
	torus.inner_radius = 2.2
	torus.outer_radius = 6.2
	torus.rings = 36
	torus.ring_segments = 16
	var dough := _mat(Color(0.86, 0.6, 0.32), 0.7)
	_own(_mi("Donut", torus, dough, Transform3D(db * Basis(Vector3.RIGHT, PI * 0.5), dp)), g)
	var icing := TorusMesh.new()
	icing.inner_radius = 2.35
	icing.outer_radius = 6.05
	icing.rings = 36
	icing.ring_segments = 16
	var spr := [Color(1, 1, 1), Color(0.3, 0.6, 1.0), Color(1.0, 0.9, 0.2), Color(0.4, 0.9, 0.4), Color(1.0, 0.3, 0.3)]
	for fs: float in [-1.0, 1.0]:
		_own(_mi("Icing", icing, _mat(Color(0.98, 0.45, 0.68), 0.35), Transform3D(db * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1.0, 0.75, 1.0)), dp + face * fs * 0.75)), g)
		for k in 70:
			var u := rng.randf() * TAU
			var rr := rng.randf_range(2.9, 5.5)
			var p := dp + db * Vector3(cos(u) * rr, sin(u) * rr, 0) + face * fs * 2.05
			_part(_box(Vector3(0.14, 0.5, 0.14)), _mat(spr[k % spr.size()], 0.5), Transform3D(db * Basis(Vector3.BACK, rng.randf() * TAU), p))
	for s: float in [-1.0, 1.0]:
		_part(_box(Vector3(0.5, 6.4, 0.5)), pink, Transform3D(b, ctr + fwd * (-len * 0.25) + right * s * 3.2 + Vector3.UP * 10.4))
	# Café tables with pink umbrellas outside, where there's room.
	var tables := 0
	for side: float in [-1.0, 1.0]:
		for k in 6:
			var p := ctr + right * side * 13.5 + fwd * (-len * 0.5 + 4.0 + k * 6.5)
			p.y = _ground_at(p.x, p.z)
			if _road_clear(p.x, p.z) < 4.0 or not _box_clear(Transform3D(Basis.IDENTITY, p + Vector3.UP * 1.5), Vector3(3, 3, 3), 0.5):
				continue
			_part(_cyl(0.9, 0.08, -1.0, 12), _mat(Color(1, 1, 1), 0.6), Transform3D(Basis.IDENTITY, p + Vector3.UP * 1.0))
			_part(_cyl(0.07, 1.0, -1.0, 6), _iron, Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.5))
			_part(_cyl(0.04, 2.6, -1.0, 4), _mat(Color(0.9, 0.9, 0.9), 0.5), Transform3D(Basis.IDENTITY, p + Vector3.UP * 1.9))
			_part(_cyl(0.05, 0.9, 2.2, 10), pink, Transform3D(Basis.IDENTITY, p + Vector3.UP * 3.1))
			for c in 2:
				_part(_box(Vector3(0.6, 0.9, 0.6)), _iron, Transform3D(Basis.IDENTITY, p + Vector3((c - 0.5) * 2.2, 0.45, 0)))
			tables += 1
	print("  donut shop: %d café tables" % tables)
	# Inside: candy-stripe wallpaper on both walls, a checker floor beside
	# the road, a menu board.
	for side: float in [-1.0, 1.0]:
		var n := int(len / 0.8)
		for k in n:
			var t := -len * 0.5 + (k + 0.5) * len / n
			_part(_box(Vector3(0.06, 4.6, len / n)), pink if k % 2 == 0 else cream, Transform3D(b, ctr + right * side * 6.45 + fwd * t + Vector3.UP * 2.9))
	var ta := _mat(Color(0.97, 0.95, 0.92), 0.4)
	var tb := _mat(Color(0.95, 0.6, 0.72), 0.4)
	for i in int(len / 1.2):
		for j in 11:
			var lat := -6.0 + j * 1.2
			var p := ctr + fwd * (-len * 0.5 + 0.6 + i * 1.2) + right * lat
			if _road_clear(p.x, p.z) < 0.3:
				continue
			_part(_box(Vector3(1.18, 0.04, 1.18)), ta if (i + j) % 2 == 0 else tb, Transform3D(b, Vector3(p.x, ctr.y + 0.025, p.z)))


func _cemetery_dress(g0: Node) -> void:
	var g := _group("CemeteryDress", g0)
	var granite := _mat(Color(0.6, 0.6, 0.6), 0.9)
	# Rounded tops on the headstones.
	for st in _stone_tops:
		var p: Vector3 = st[0]
		var size: Vector3 = st[1]
		var tilt: float = st[2]
		var b := Basis(Vector3.FORWARD, tilt)
		_part(_cyl(size.x * 0.5, size.z, -1.0, 12), granite, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), p + b * Vector3(0, size.y, 0)))
	# Mausoleums become little stone chapels: slate gables, an arched door,
	# a cross; the first one gets a belfry.
	var i := 0
	for xf in _mausoleums:
		var t: Transform3D = xf
		var pr := PrismMesh.new()
		pr.size = Vector3(8.6, 3.6, 10.4)
		_own(_mi("ChapelRoof", pr, _slate, Transform3D(t.basis, t.origin + Vector3.UP * 7.8)), g)
		_part(_box(Vector3(2.0, 3.2, 0.2)), _wood, Transform3D(t.basis, t * Vector3(0, 1.6, 4.55)))
		_part(_cyl(1.0, 0.2, -1.0, 12), _wood, Transform3D(t.basis * Basis(Vector3.RIGHT, PI * 0.5), t * Vector3(0, 3.2, 4.55)))
		_part(_box(Vector3(2.9, 0.4, 0.5)), _trim, Transform3D(t.basis, t * Vector3(0, 0.2, 4.9)))
		if i == 0:
			_part(_box(Vector3(2.4, 3.0, 2.4)), _stone(), Transform3D(t.basis, t * Vector3(0, 11.0, 2.5)))
			var bp := PrismMesh.new()
			bp.size = Vector3(3.0, 2.4, 3.0)
			_own(_mi("BelfryRoof", bp, _slate, Transform3D(t.basis, t * Vector3(0, 13.7, 2.5))), g)
		_part(_box(Vector3(0.25, 1.6, 0.25)), _trim, Transform3D(t.basis, t * Vector3(0, 10.4 if i > 0 else 15.6, 4.2 if i > 0 else 2.5)))
		_part(_box(Vector3(1.0, 0.25, 0.25)), _trim, Transform3D(t.basis, t * Vector3(0, 10.7 if i > 0 else 15.9, 4.2 if i > 0 else 2.5)))
		i += 1
	# The iron railings along the carriage road: bars with spear tips, two
	# rails, stone piers every few metres.
	var d := _nd("shop_out", 6.0)
	var k := 0
	var last := Vector3.INF
	while d < _nd("gate", -6.0):
		for s: float in [-1.0, 1.0]:
			var p := _xform_on(d, s * (_width_at(d) * 0.5 + 1.2), 0.0).origin
			if _road_clear(p.x, p.z) < 0.8:
				continue
			p.y = _ground_at(p.x, p.z)
			_part(_box(Vector3(0.07, 1.6, 0.07)), _iron, Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.8))
			_part(_cyl(0.0, 0.25, 0.08, 4), _iron, Transform3D(Basis.IDENTITY, p + Vector3.UP * 1.72))
			if k % 12 == 0:
				_part(_box(Vector3(0.7, 2.0, 0.7)), _stone(), Transform3D(Basis.IDENTITY, p + Vector3.UP * 1.0))
				_part(_box(Vector3(0.9, 0.2, 0.9)), _trim, Transform3D(Basis.IDENTITY, p + Vector3.UP * 2.1))
		var q0 := _xform_on(d, 0.0, 0.0)
		for s: float in [-1.0, 1.0]:
			for hgt in [0.35, 1.4]:
				var xfr := _xform_on(d + 0.25, s * (_width_at(d) * 0.5 + 1.2), 0.0)
				var p2 := xfr.origin
				if _road_clear(p2.x, p2.z) < 0.8:
					continue
				p2.y = _ground_at(p2.x, p2.z) + hgt
				_part(_box(Vector3(0.05, 0.06, 0.58)), _iron, Transform3D(Basis.looking_at(Vector3(q0.basis.z.x, 0, q0.basis.z.z).normalized() * -1.0, Vector3.UP), p2))
		d += 0.55
		k += 1
	# Wildflowers in the grass between the graves.
	var fx: Array = []
	var fc: Array = []
	var tries := 0
	while fx.size() < 500 and tries < 6000:
		tries += 1
		var x := rng.randf_range(-35, 160)
		var z := rng.randf_range(95, 225)
		if _road_clear(x, z) < 2.0:
			continue
		fx.append(Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(0.6, 1.0)), Vector3(x, 0.2, z)))
		fc.append([Color(1.0, 0.6, 0.15), Color(1.0, 0.9, 0.3), Color(0.9, 0.9, 1.0), Color(0.75, 0.5, 0.9)][rng.randi() % 4])
	_scatter("Wildflowers", _sphere(0.2, 5), _vertex_color_mat(0.8), fx, fc, g, false)


func _town_dress(g0: Node) -> void:
	var g := _group("TownDress", g0)
	var roof_cols := [Color(0.3, 0.32, 0.36), Color(0.45, 0.25, 0.2), Color(0.36, 0.62, 0.54)]
	var i := 0
	for e in _town:
		var xf: Transform3D = e[0]
		var size: Vector3 = e[1]
		var top := xf.origin + Vector3.UP * (size.y * 0.5)
		var pr := PrismMesh.new()
		pr.size = Vector3(size.x + 1.2, size.y * 0.35, size.z + 1.2)
		var rm := _copper if i % 4 == 0 else _mat(roof_cols[i % 2], 0.8)
		_own(_mi("TownRoof%d" % i, pr, rm, Transform3D(xf.basis, top + Vector3.UP * (size.y * 0.175))), g)
		_part(_box(Vector3(size.x + 0.8, 0.6, size.z + 0.8)), _trim, Transform3D(xf.basis, top))
		# Windows on all four faces, lit here and there.
		var rows := int((size.y - 3.0) / 4.5)
		for face in 4:
			var n: Vector3 = xf.basis * [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)][face]
			var half: float = size.z * 0.5 if face < 2 else size.x * 0.5
			var span: float = size.x if face < 2 else size.z
			var along: Vector3 = xf.basis * (Vector3(1, 0, 0) if face < 2 else Vector3(0, 0, 1))
			for r in rows:
				var y := xf.origin.y - size.y * 0.5 + 3.5 + r * 4.5
				var a: Vector3 = Vector3(xf.origin.x, y, xf.origin.z) + n * half - along * (span * 0.5 - 1.5)
				var b2: Vector3 = Vector3(xf.origin.x, y, xf.origin.z) + n * half + along * (span * 0.5 - 1.5)
				_window_row(a, b2, n, 4.0, 1.6, 2.8, 0.35)
		# Chimneys.
		for c in 2:
			_part(_box(Vector3(1.4, 4.0, 1.4)), _brick(), Transform3D(xf.basis, top + xf.basis * Vector3((c - 0.5) * size.x * 0.6, 2.4, 0)))
		i += 1


func _far_view(g0: Node) -> void:
	var g := _group("FarView", g0)
	# The river behind the hall, its arched stone bridge, a church on the far
	# bank, houses and trees, and green hills all round.
	var water := _mat(Color(0.32, 0.5, 0.62), 0.08, 0.2)
	_own(_mi("River", _box(Vector3(1600, 0.1, 46)), water, Transform3D(Basis(Vector3.UP, 0.08), Vector3(80, -0.2, -275))), g)
	var bridge := _mat(Color(0.7, 0.66, 0.58), 0.9)
	var bc := Vector3(-90, 0, -282)
	_part(_box(Vector3(9, 1.2, 64)), bridge, Transform3D(Basis(Vector3.UP, 0.08), bc + Vector3.UP * 7.5))
	for k in 5:
		var z := -24.0 + k * 12.0
		var p := bc + Basis(Vector3.UP, 0.08) * Vector3(0, 0, z)
		_part(_box(Vector3(9, 7.0, 2.4)), bridge, Transform3D(Basis(Vector3.UP, 0.08), p + Vector3.UP * 3.5))
		_part(_cyl(5.0, 9.0, -1.0, 16), bridge, Transform3D(Basis(Vector3.UP, 0.08) * Basis(Vector3.FORWARD, PI * 0.5), p + Basis(Vector3.UP, 0.08) * Vector3(0, 7.0, 6.0) + Vector3.DOWN * 0.0))
	_balustrade(bc + Basis(Vector3.UP, 0.08) * Vector3(4.2, 8.1, -32), bc + Basis(Vector3.UP, 0.08) * Vector3(4.2, 8.1, 32), false, 0.9)
	_balustrade(bc + Basis(Vector3.UP, 0.08) * Vector3(-4.2, 8.1, -32), bc + Basis(Vector3.UP, 0.08) * Vector3(-4.2, 8.1, 32), false, 0.9)
	# The church with its steeple, on the far bank.
	var ch := Vector3(-210, 0, -360)
	_part(_box(Vector3(16, 14, 30)), _stone(), Transform3D(Basis.IDENTITY, ch + Vector3.UP * 7))
	var cr := PrismMesh.new()
	cr.size = Vector3(17, 7, 31)
	_own(_mi("ChurchRoof", cr, _slate, Transform3D(Basis.IDENTITY, ch + Vector3.UP * 17.5)), g)
	_part(_box(Vector3(7, 30, 7)), _stone(), Transform3D(Basis.IDENTITY, ch + Vector3(0, 15, 18)))
	_own(_mi("Steeple", _cyl(0.2, 22.0, 5.0, 4), _slate, Transform3D(Basis(Vector3.UP, PI * 0.25), ch + Vector3(0, 41, 18))), g)
	# Houses and trees across the river.
	var trunks: Array = []
	for k in 50:
		var p := Vector3(rng.randf_range(-450, 650), 0, rng.randf_range(-340, -440))
		if k % 2 == 0:
			var size := Vector3(rng.randf_range(10, 18), rng.randf_range(7, 12), rng.randf_range(8, 12))
			var yaw := rng.randf_range(-0.3, 0.3)
			var hb := Basis(Vector3.UP, yaw)
			_part(_box(size), _brick() if k % 4 == 0 else _mat(Color(0.95, 0.92, 0.85), 0.8), Transform3D(hb, p + Vector3.UP * size.y * 0.5))
			var hr := PrismMesh.new()
			hr.size = Vector3(size.x + 1.0, size.y * 0.5, size.z + 1.0)
			_part(hr, _mat([Color(0.45, 0.25, 0.2), Color(0.3, 0.32, 0.36)][k % 2], 0.8), Transform3D(hb, p + Vector3.UP * (size.y * 1.25)))
		else:
			var hh := rng.randf_range(10.0, 16.0)
			trunks.append(Transform3D(Basis.from_scale(Vector3(0.06 * hh, 0.6 * hh, 0.06 * hh)), p + Vector3.UP * hh * 0.3))
	_kit_trees(trunks, [], false, g)
	# Hills.
	var hills: Array = []
	var hc: Array = []
	for k in 26:
		var a := TAU * k / 26.0 + rng.randf_range(-0.08, 0.08)
		var r := rng.randf_range(900, 1200)
		var s := rng.randf_range(260, 420)
		hills.append(Transform3D(Basis.from_scale(Vector3(s, s * rng.randf_range(0.16, 0.26), s)), Vector3(100 + cos(a) * r, -s * 0.06, 40 + sin(a) * r)))
		hc.append(Color(0.33, 0.48, 0.24).lerp(Color(0.25, 0.4, 0.22), rng.randf()))
	_scatter("Hills", _sphere(1.0, 16), _vertex_color_mat(0.95), hills, hc, g)
