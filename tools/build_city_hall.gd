extends "res://tools/track_kit.gd"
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
	LOOK = {"sky": "rural_evening_road", "warmth": 0.5, "nature": true, "kerbs": true}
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


func _brick() -> StandardMaterial3D:
	return _mat(Color(0.58, 0.3, 0.22), 0.9)

func _stone() -> StandardMaterial3D:
	return _mat(Color(0.78, 0.75, 0.7), 0.85)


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
	var stone := _mat(Color(0.72, 0.68, 0.62), 0.9)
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
	# A cupola and a clock on top, so it reads from the plaza.
	_own(_mi("Cupola", _cyl(TOWER_R * 0.6, 8.0, 2.0, 16), _mat(Color(0.35, 0.55, 0.45), 0.5, 0.4), Transform3D(Basis.IDENTITY, Vector3(TOWER.x, h + 4.0, TOWER.y))), g)
	_own(_mi("Clock", _cyl(4.0, 0.3, -1.0, 24), _mat(Color(0.95, 0.95, 0.9)), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(TOWER.x, h - 6.0, TOWER.y + TOWER_R + 1.2))), g)
	# The floor of the void, lit from above; lights round the ramp.
	for k in 8:
		var a := TAU * k / 8.0
		_light("TowerLight%d" % k, Vector3(TOWER.x + cos(a) * (TOWER_R - 2.0), 4.0 + k * 3.5, TOWER.y + sin(a) * (TOWER_R - 2.0)), Color(1.0, 0.85, 0.6), 1.3, 14.0, g)
	# The catwalk: thin steel, lit underneath so you see it coming.
	var cw: Curve3D = catwalk.path.curve
	_light("CatwalkLight", _frame_on(cw, catwalk.len * 0.5)[0] + Vector3(0, -3.0, 0), Color(0.7, 0.85, 1.0), 2.0, 16.0, g)
	_label("← CATWALK", _frame(_nd("cat_from", -10.0))[0] + Vector3(0, 3.5, 0), -(_frame(_nd("cat_from", -10.0))[1] as Vector3), 50, Color(1, 0.8, 0.2), g)
	_audio_zone("Tower", Vector3(TOWER.x, TOP_Y * 0.5, TOWER.y), Vector3(TOWER_R * 2.0, TOP_Y + 6.0, TOWER_R * 2.0), ["echo", "hush"], g)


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
			for b in 4:
				_own(_mi("Books%d" % k, _box(Vector3(1.5, 0.9, 3.2)), _mat(FUN[(k + b) % FUN.size()].darkened(0.3)), Transform3D(Basis.looking_at(fwd, Vector3.UP), p + Vector3(0, 0.8 + b * 1.15, 0))), g)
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
	_solid_box("Dumpster", Vector3(2.2, 2.0, 4.0), _xform_on(_nd("alley", 8.0), _width_at(_nd("alley")) * 0.5 - 1.0, 1.0), _mat(Color(0.15, 0.4, 0.2), 0.6, 0.3), g)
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
				xs.append(Transform3D(Basis(Vector3.FORWARD, tilt).scaled(size), Vector3(x, size.y * 0.5, z)))
	_scatter("Headstones", _box(Vector3.ONE), granite, xs, [], g)
	# Mausoleums, a stone wall, iron fencing along the carriage road.
	for p in [Vector3(130, 0, 160), Vector3(80, 0, 200), Vector3(30, 0, 120), Vector3(150, 0, 125)]:
		if _road_clear(p.x, p.z) > 6.0:
			_solid_box("Mausoleum", Vector3(7, 6, 9), Transform3D(Basis(Vector3.UP, rng.randf() * 0.4), p + Vector3(0, 3, 0)), marble, g)
			var pr := PrismMesh.new()
			pr.size = Vector3(8, 2.5, 10)
			_own(_mi("MausoleumRoof", pr, granite, Transform3D(Basis.IDENTITY, p + Vector3(0, 7.2, 0))), g)
	var iron := _mat(Color(0.08, 0.08, 0.09), 0.5, 0.6)
	var d := _nd("shop_out", 6.0)
	var k := 0
	while d < _nd("gate", -6.0):
		for s: float in [-1.0, 1.0]:
			var p := _xform_on(d, s * (_width_at(d) * 0.5 + 0.8), 0.6).origin
			_own(_mi("Fence%d" % k, _box(Vector3(0.12, 1.4, 0.12)), iron, Transform3D(Basis.IDENTITY, p)), g)
			k += 1
		d += 2.5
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
	_trees(70, -40.0, 92.0, 165.0, 230.0, cem, g, Color(0.15, 0.3, 0.12), Color(0.25, 0.42, 0.16), 4.0, Vector2(10.0, 16.0))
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
		var bmat := _mat(Color(0.6, 0.55, 0.5).lerp(Color(0.5, 0.35, 0.3), rng.randf()))
		if not _box_clear(bxf, Vector3(40, h, 30), 3.0):
			continue   # (one used to stand across the last turn)
		_solid_box("Block%d" % k, Vector3(40, h, 30), bxf, bmat, g)
