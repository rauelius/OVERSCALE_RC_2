extends "res://tools/track_kit.gd"
## Track: Clinton's Crossing (Clinton, CT), from the Connecticut track bible
## part 3. The relaxed momentum course: through the town centre past the
## green → the shoreline road's long flowing curves along the seawall →
## the outlet parking loop (the nearest it gets to technical) → the narrow,
## tree-canopied historic streets → round the working harbour → along the
## packed-sand beach → back into town. Few hazards: it's all about carrying
## speed through the bends.
## Run: godot --headless --path . --script res://tools/build_clintons_crossing.gd

const Y := 0.4
const GY := 0.2
const SEA_Y := -0.3
const COAST_Z := 156.0
const BASIN := Rect2(-262, -40, 76, 200)     # the harbour basin (x -262..-186)


func _configure() -> void:
	OUT = "res://scenes/tracks/clintons_crossing.tscn"
	TRACK_ID = "clintons_crossing"
	TRACK_NAME = "Clinton's Crossing"
	MUSIC = "clinton"
	KILL_HEIGHT = -10.0
	GRID_X0 = -320.0
	GRID_Z0 = -260.0
	GRID_X1 = 480.0
	GRID_Z1 = 300.0
	TERRAIN_SURFACE = "grass"
	TERRAIN_PARAMS = {"volcano": Vector2(9999, 9999), "lake": Vector3(9999, 9999, 1), "sea_level": SEA_Y,
		"sand": Color(0.82, 0.74, 0.55), "gravel_zone": Vector4(370, -170, 460, 50), "gravel": Color(0.32, 0.32, 0.33)}
	SKY = {"top": Color(0.28, 0.52, 0.9), "horizon": Color(0.82, 0.88, 0.95), "ground": Color(0.3, 0.36, 0.3), "saturation": 1.05}
	SUN = {"color": Color(1.0, 0.95, 0.82), "energy": 1.2, "rot": Vector3(-45, 190, 0)}
	LOOK = {"sky": "belfast_sunset_puresky", "warmth": 0.8, "haze": 0.0009, "nature": true, "kerbs": true}
	AMBIENT = 0.9
	FOG = {"color": Color(0.82, 0.87, 0.93), "density": 0.0008}
	CHECKPOINTS = ["start", "town", "shore", "shore2", "outlet", "outlet2", "historic", "historic2", "harbor", "beach"]
	PADS = [["town", 20.0, 0.0], ["shore", 30.0, 0.0], ["historic", 20.0, 0.0], ["beach", 0.0, 0.0]]
	ITEM_ROWS = [[1, 2, 0.5], [3, 4, 0.4], [6, 7, 0.5], [8, 9, 0.5]]
	AMBIENCE_SPOTS = [["Town", Vector3(20, 0, 80)]]
	WIND_DB = -20.0
	ROAD_SIDE_COLOR = Color(0.62, 0.6, 0.56)


# ---------------------------------------------------------------- route
func _route() -> void:
	# Sector 1: the town centre, past the green.
	_pt(-55, Y, 100, 16, 0, "grid")
	_pt(-20, Y, 100, 16, 0, "start")
	_pt(40, Y, 100, 16, 0, "town")
	_pt(90, Y, 108, 15, 0, "")
	# Sector 2: the shoreline road: long, flowing, the seawall on the right.
	_pt(140, 0.8, 132, 15, 0, "shore")
	_pt(200, 1.6, 140, 15, 0, "")
	_pt(262, 1.0, 124, 15, 0, "")
	_pt(320, 1.8, 142, 15, 0, "shore2")
	_pt(372, 1.2, 124, 15, 0, "")
	# Sector 3: the outlet lot: wide hairpin-ish bends round the islands.
	_pt(404, Y, 84, 15, 6, "")
	_pt(420, Y, 26, 16, 6, "outlet")
	_pt(394, Y, -8, 16, 6, "")
	_pt(424, Y, -44, 16, 6, "")
	_pt(396, Y, -80, 16, 6, "outlet2")
	_pt(428, Y, -114, 15, 6, "")
	_pt(404, Y, -152, 14, 0, "")
	# Sector 4: the historic district: narrower, rolling, under the trees.
	_pt(350, 1.5, -172, 11, 0, "historic")
	_pt(282, 3.0, -160, 11, 0, "")
	_pt(212, 4.2, -180, 11, 0, "")
	_pt(142, 3.2, -164, 11, 0, "")
	_pt(72, 2.0, -180, 11, 0, "historic2")
	_pt(2, 1.4, -164, 11, 0, "")
	_pt(-60, 1.0, -172, 12, 0, "")
	# Sector 5: down round the working harbour.
	_pt(-114, Y, -144, 13, 0, "")
	_pt(-150, Y, -90, 14, 0, "")
	_pt(-162, Y, -30, 14, 0, "harbor_in")
	_pt(-170, Y, 22, 14, 0, "harbor")
	_pt(-172, Y, 72, 14, 0, "")
	_pt(-166, Y, 118, 15, 19, "")
	# Sector 6: the beach: packed sand, wide and fast.
	_pt(-132, Y, 146, 16, 19, "beach")
	_pt(-96, Y, 140, 16, 19, "")
	# Sector 7: back into town.
	_pt(-74, Y, 118, 16, 0, "")
	_close()


func _base_height(x: float, z: float) -> float:
	var land := GY + maxf(_noise(x * 0.7, z * 0.7), 0.0) * 4.0 * smoothstep(-120.0, -170.0, z)
	var sea := smoothstep(COAST_Z - 4.0, COAST_Z + 10.0, z)
	var dx := maxf(BASIN.position.x - x, x - BASIN.end.x)
	var dz := maxf(BASIN.position.y - z, z - BASIN.end.y)
	var basin := smoothstep(4.0, -6.0, maxf(dx, dz))
	return lerpf(land, SEA_Y - 3.0, maxf(sea, basin))


func _edge_y(x: float, z: float) -> float:
	return SEA_Y - 3.0 if z > COAST_Z or x < -280.0 else GY


func _rect_dist(x: float, z: float, r: Rect2) -> float:
	var dx := maxf(r.position.x - x, x - r.end.x)
	var dz := maxf(r.position.y - z, z - r.end.y)
	if dx <= 0.0 and dz <= 0.0:
		return maxf(dx, dz)
	return Vector2(maxf(dx, 0.0), maxf(dz, 0.0)).length()


# ---------------------------------------------------------------- features
func _features() -> void:
	_sea()
	_town()
	_shoreline()
	_outlets()
	_historic()
	_harbor()
	_beach()
	_trees(200, GRID_X0, GRID_Z0, GRID_X1, GRID_Z1, func(x, z, gy): return gy > 0.1 and _road_clear(x, z) > 9.0 and z < 120.0 and not (x > 370.0 and x < 460.0 and z > -170.0 and z < 50.0), _root, Color(0.2, 0.44, 0.17), Color(0.3, 0.52, 0.2), 9.0)
	_sfx_loop("Waves", "res://assets/sfx/waves_loop.wav", Vector3(200, 0, 160), -8.0, 90.0, _root)
	_sfx_loop("Gulls", "res://assets/sfx/gulls_loop.wav", Vector3(-120, 4, 140), -8.0, 80.0, _root)


func _sea() -> void:
	var g := _group("Sea")
	var sea := ShaderMaterial.new()
	sea.shader = load("res://shaders/sea.gdshader")
	var q := PlaneMesh.new()
	q.size = Vector2(2400, 1000)
	_own(_mi("Sound", q, sea, Transform3D(Basis.IDENTITY, Vector3(80, SEA_Y, COAST_Z + 500.0))), g)
	var q2 := PlaneMesh.new()
	q2.size = BASIN.size + Vector2(10, 0)
	_own(_mi("Basin", q2, sea, Transform3D(Basis.IDENTITY, Vector3(BASIN.get_center().x, SEA_Y, BASIN.get_center().y))), g)
	_catch("SoundCatch", Vector3(80, SEA_Y - 2.4, COAST_Z + 220.0), Vector3(1000, 2.0, 420), 0.0, g)
	_catch("BasinCatch", Vector3(BASIN.get_center().x, SEA_Y - 2.4, BASIN.get_center().y), Vector3(BASIN.size.x, 2.0, BASIN.size.y), 0.0, g)
	for i in 8:
		var p := Vector3(rng.randf_range(-200, 450), SEA_Y, rng.randf_range(COAST_Z + 60.0, COAST_Z + 400.0))
		_own(_mi("Hull", _box(Vector3(2.4, 1.2, 8)), _mat(Color(0.95, 0.95, 0.93), 0.5), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p + Vector3(0, 0.3, 0))), g)
		_own(_mi("Sail", _box(Vector3(0.1, 7, 3.5)), _mat(Color(0.98, 0.97, 0.94), 0.8), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p + Vector3(0, 4.2, 0))), g)
	# A lighthouse out on the point.
	var lh := Vector3(470, 0.0, 240)
	_own(_mi("Lighthouse", _cyl(2.4, 22.0, 1.8, 14), _mat(Color(0.97, 0.97, 0.95), 0.6), Transform3D(Basis.IDENTITY, lh + Vector3(0, 11, 0))), g)
	_own(_mi("Lantern", _cyl(2.0, 3.0, 2.0, 12), _mat(Color(1.0, 0.95, 0.7), 0.3, 0.0, 3.0), Transform3D(Basis.IDENTITY, lh + Vector3(0, 23.5, 0))), g)
	_own(_mi("Rock", _sphere(8.0, 10), _mat(Color(0.45, 0.43, 0.4), 0.95), Transform3D(Basis.from_scale(Vector3(1.4, 0.4, 1.0)), lh)), g)


# ---- Sector 1: the town centre
func _town() -> void:
	var g := _group("Town")
	var white := _mat(Color(0.97, 0.96, 0.92), 0.7)
	# The green: grass, a gazebo, benches, the market stalls.
	var green := Vector3(10, GY, 62)
	_own(_mi("Green", _box(Vector3(70, 0.06, 40)), _mat(Color(0.3, 0.55, 0.22), 0.9), Transform3D(Basis.IDENTITY, green + Vector3(0, 0.04, 0))), g)
	for i in 8:
		var a := TAU * i / 8.0
		_own(_mi("GazeboPost", _cyl(0.15, 3.0, -1.0, 6), white, Transform3D(Basis.IDENTITY, green + Vector3(cos(a) * 4.0, 1.5, sin(a) * 4.0))), g)
	_solid_cyl("GazeboFloor", 4.6, 0.6, green + Vector3(0, 0.3, 0), white, g)
	_own(_mi("GazeboRoof", _cyl(0.2, 2.2, 5.2, 8), _mat(Color(0.35, 0.38, 0.42), 0.6), Transform3D(Basis.IDENTITY, green + Vector3(0, 4.1, 0))), g)
	var cols := [Color(0.85, 0.3, 0.25), Color(0.25, 0.45, 0.8), Color(0.95, 0.8, 0.25), Color(0.3, 0.6, 0.35)]
	for i in 6:
		var p := green + Vector3(-28.0 + i * 11.0, 0, 14.0)
		_own(_mi("Stall", _box(Vector3(4.0, 2.4, 3.0)), _mat(Color(0.6, 0.45, 0.3), 0.8), Transform3D(Basis.IDENTITY, p + Vector3(0, 1.2, 0))), g)
		_own(_mi("Canopy", _box(Vector3(4.6, 0.2, 3.6)), _mat(cols[i % cols.size()], 0.7), Transform3D(Basis(Vector3.RIGHT, 0.15), p + Vector3(0, 2.8, 0))), g)
		_person(p + Vector3(0, 0, 2.6), g, i)
	for i in 6:
		_own(_mi("Bench", _box(Vector3(3.0, 0.5, 0.8)), _mat(Color(0.4, 0.3, 0.2), 0.8), Transform3D(Basis.IDENTITY, green + Vector3(-25.0 + i * 10.0, 0.4, -16.0))), g)
	# The white church with its steeple across the road.
	var ch := Vector3(-10, GY, 140)
	_solid_box("Church", Vector3(16, 10, 26), Transform3D(Basis.IDENTITY, ch + Vector3(0, 5, 0)), white, g)
	_own(_mi("Tower", _box(Vector3(6, 10, 6)), white, Transform3D(Basis.IDENTITY, ch + Vector3(0, 15, -10))), g)
	_own(_mi("Steeple", _cyl(0.2, 12.0, 3.4, 8), white, Transform3D(Basis.IDENTITY, ch + Vector3(0, 26, -10))), g)
	for s: float in [-1.0, 1.0]:
		_own(_mi("ChurchRoof", _box(Vector3(10.0, 0.5, 27)), _mat(Color(0.3, 0.32, 0.36), 0.6), Transform3D(Basis(Vector3.FORWARD, s * 0.6), ch + Vector3(s * 4.0, 12.0, 0))), g)
	# Colonial shops and houses along the main street.
	var house_cols := [Color(0.95, 0.94, 0.9), Color(0.7, 0.25, 0.2), Color(0.85, 0.82, 0.68), Color(0.55, 0.62, 0.7), Color(0.9, 0.85, 0.6)]
	var k := 0
	for x in range(-50, 100, 18):
		for side: float in [-1.0, 1.0]:
			var p := Vector3(float(x), GY, 100.0 + side * 24.0)
			if (side < 0.0 and absf(p.x - 10.0) < 40.0) or (side > 0.0 and absf(p.x + 10.0) < 14.0):
				continue
			if _road_clear(p.x, p.z) < 6.0:
				continue
			_house(p, 0.0 if side > 0.0 else PI, Vector3(12, 7, 9), house_cols[k % house_cols.size()], Color(0.3, 0.3, 0.33), g, k)
			k += 1
	_label("CLINTON", Vector3(10, 4.0, 44.5), Vector3(0, 0, 1), 140, Color(0.95, 0.95, 0.9), g)
	_sfx_loop("Market", "res://assets/sfx/crowd_murmur_loop.wav", green + Vector3(0, 2, 10), -12.0, 25.0, g)


# ---- Sector 2: the shoreline road and the seawall
func _shoreline() -> void:
	var g := _group("Shoreline")
	var stone := _mat(Color(0.62, 0.6, 0.55), 0.9)
	var d := _nd("shore", -20.0)
	var d1 := _nd("shore2", 50.0)
	while d < d1:
		var f := _frame(d)
		var dn := d + 6.0
		var fn := _frame(dn)
		var a: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * (_width_at(d) * 0.5 + 2.5)
		var b: Vector3 = (fn[0] as Vector3) + (fn[2] as Vector3) * (_width_at(dn) * 0.5 + 2.5)
		var mid := (a + b) * 0.5
		var dir := (b - a)
		dir.y = 0.0
		if dir.length() > 0.5:
			_solid_box("Seawall", Vector3(1.6, 3.0, dir.length() + 0.3), Transform3D(Basis.looking_at(dir.normalized(), Vector3.UP), Vector3(mid.x, mid.y, mid.z)), stone, g)
		d = dn
	# Benches and lamps along the promenade on the land side.
	var d2 := _nd("shore", 10.0)
	while d2 < _nd("shore2"):
		var f := _frame(d2)
		var p: Vector3 = (f[0] as Vector3) - (f[2] as Vector3) * (_width_at(d2) * 0.5 + 4.0)
		if _road_clear(p.x, p.z) > 2.5:
			_own(_mi("Lamp", _cyl(0.12, 5.0, 0.1, 6), _mat(Color(0.15, 0.2, 0.3), 0.4, 0.5), Transform3D(Basis.IDENTITY, p + Vector3(0, 2.5, 0))), g)
			_own(_mi("Globe", _sphere(0.35, 8), _mat(Color(1.0, 0.96, 0.85), 0.3, 0.0, 1.4), Transform3D(Basis.IDENTITY, p + Vector3(0, 5.2, 0))), g)
		d2 += 24.0


# ---- Sector 3: the outlets
func _outlets() -> void:
	var g := _group("Outlets")
	var names := ["OUTLETS", "SHOES", "KITCHEN", "DENIM", "SPORT", "TOYS", "HOME", "LUGGAGE"]
	var cols := [Color(0.85, 0.8, 0.7), Color(0.75, 0.68, 0.58), Color(0.9, 0.88, 0.82)]
	for i in 8:
		var z := -150.0 + i * 24.0
		var p := Vector3(472, GY, z)
		_solid_box("Store%d" % i, Vector3(20, 8, 22), Transform3D(Basis.IDENTITY, p + Vector3(0, 4, 0)), _mat(cols[i % 3], 0.8), g)
		_own(_mi("Gable", _box(Vector3(1.0, 3.0, 16)), _mat(Color(0.25, 0.35, 0.3), 0.7), Transform3D(Basis.IDENTITY, p + Vector3(-10.4, 6.5, 0))), g)
		_label(names[i], p + Vector3(-11.0, 6.5, 0), Vector3(-1, 0, 0), 60, Color(1, 1, 1), g)
	# Painted islands with trees, light poles and cart corrals in the lot.
	var island := _mat(Color(0.3, 0.52, 0.24), 0.9)
	var curb := _mat(Color(0.8, 0.8, 0.77), 0.8)
	var pole := _mat(Color(0.55, 0.56, 0.58), 0.4, 0.7)
	for i in 14:
		var p := Vector3(rng.randf_range(374, 450), GY, rng.randf_range(-160, 50))
		if _road_clear(p.x, p.z) < 4.0:
			continue
		if i % 2 == 0:
			_solid_box("IslandCurb", Vector3(4.0, 0.4, 10.0), Transform3D(Basis.IDENTITY, p + Vector3(0, 0.2, 0)), curb, g)
			_own(_mi("Island", _box(Vector3(3.6, 0.45, 9.6)), island, Transform3D(Basis.IDENTITY, p + Vector3(0, 0.23, 0))), g)
			_own(_mi("LotPole", _cyl(0.18, 10.0, 0.14, 8), pole, Transform3D(Basis.IDENTITY, p + Vector3(0, 5.0, 0))), g)
		else:
			_own(_mi("Corral", _box(Vector3(2.4, 1.1, 6.0)), _mat(Color(0.2, 0.35, 0.6), 0.5, 0.4), Transform3D(Basis.IDENTITY, p + Vector3(0, 0.55, 0))), g)
	for i in 30:
		var p := Vector3(rng.randf_range(374, 455), GY, rng.randf_range(-160, 50))
		if _road_clear(p.x, p.z) < 3.0:
			continue
		var c: Color = FUN[i % FUN.size()].darkened(0.25)
		_own(_mi("ParkedCar", _box(Vector3(2.2, 1.2, 4.6)), _mat(c, 0.35, 0.4), Transform3D(Basis(Vector3.UP, PI * 0.5 * (i % 2)), p + Vector3(0, 0.75, 0))), g)


# ---- Sector 4: the historic district
func _historic() -> void:
	var g := _group("Historic")
	var cols := [Color(0.95, 0.94, 0.9), Color(0.75, 0.3, 0.22), Color(0.88, 0.84, 0.7), Color(0.4, 0.45, 0.4), Color(0.92, 0.88, 0.75)]
	var d := _nd("historic", -10.0)
	var d1 := _nd("harbor_in", -40.0)
	var k := 0
	var trunk := _mat(Color(0.35, 0.25, 0.16), 0.9)
	var crown := _mat(Color(0.2, 0.42, 0.16), 0.9)
	var stone := _mat(Color(0.55, 0.52, 0.48), 0.95)
	while d < d1:
		var f := _frame(d)
		for side: float in [-1.0, 1.0]:
			var edge: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * side * (_width_at(d) * 0.5)
			# The canopy: big old trees right at the kerb, crowns meeting overhead.
			var tp := edge + (f[2] as Vector3) * side * 2.5
			if _road_clear(tp.x, tp.z) > 1.5:
				var gy := _ground_at(tp.x, tp.z)
				_solid_cyl("Elm", 0.5, 8.0, Vector3(tp.x, gy + 4.0, tp.z), trunk, g)
				_own(_mi("Crown", _sphere(5.5, 9), crown, Transform3D(Basis.from_scale(Vector3(1.0, 0.6, 1.0)), Vector3(tp.x, gy + 9.0, tp.z) - (f[2] as Vector3) * side * 2.5)), g)
			if k % 2 == 0:
				var hp := edge + (f[2] as Vector3) * side * 14.0
				if _road_clear(hp.x, hp.z) > 8.0:
					hp.y = _ground_at(hp.x, hp.z)
					var yaw := atan2((f[2] as Vector3).x * side, (f[2] as Vector3).z * side)
					_house(hp, yaw, Vector3(12, 7, 9), cols[k % cols.size()], Color(0.28, 0.28, 0.3), g, k)
			else:
				var wp := edge + (f[2] as Vector3) * side * 5.0
				if _road_clear(wp.x, wp.z) > 3.0:
					wp.y = _ground_at(wp.x, wp.z)
					_own(_mi("StoneWall", _box(Vector3(0.8, 1.1, 12.0)), stone, Transform3D(Basis.looking_at(f[1], Vector3.UP), wp + Vector3(0, 0.4, 0))), g)
		d += 16.0
		k += 1


# ---- Sector 5: the harbour
func _harbor() -> void:
	var g := _group("Harbor")
	var wood := _mat(Color(0.5, 0.4, 0.28), 0.85)
	for i in 5:
		var z := -20.0 + i * 30.0
		_own(_mi("Dock", _box(Vector3(40, 0.5, 3.0)), wood, Transform3D(Basis.IDENTITY, Vector3(BASIN.end.x - 20.0, GY + 0.2, z))), g)
		for k in 2:
			var bp := Vector3(BASIN.end.x - 12.0 - k * 18.0, SEA_Y, z + 6.0)
			var hull: Color = [Color(0.85, 0.2, 0.15), Color(0.2, 0.35, 0.6), Color(0.95, 0.95, 0.92)][(i + k) % 3]
			_own(_mi("Boat", _box(Vector3(10, 2.4, 4)), _mat(hull, 0.6), Transform3D(Basis.IDENTITY, bp + Vector3(0, 0.8, 0))), g)
			_own(_mi("Wheelhouse", _box(Vector3(3, 2.6, 3)), _mat(Color(0.95, 0.95, 0.93), 0.6), Transform3D(Basis.IDENTITY, bp + Vector3(1.5, 3.2, 0))), g)
			_own(_mi("Boom", _cyl(0.12, 8.0, -1.0, 6), wood, Transform3D(Basis(Vector3.FORWARD, 0.9), bp + Vector3(-2.0, 5.0, 0))), g)
	# The seafood market, sheds, lobster traps stacked by the road.
	var side := Vector3(-140, GY, 40)
	_solid_box("SeafoodMarket", Vector3(16, 6, 22), Transform3D(Basis.IDENTITY, side + Vector3(0, 3, 0)), _mat(Color(0.55, 0.62, 0.68), 0.8), g)
	_label("FRESH LOBSTER", side + Vector3(-8.1, 4.5, 0), Vector3(-1, 0, 0), 70, Color(0.85, 0.2, 0.15), g)
	_solid_box("Shed", Vector3(10, 5, 12), Transform3D(Basis.IDENTITY, Vector3(-138, GY + 2.5, -50)), _mat(Color(0.6, 0.3, 0.22), 0.8), g)
	var trap := _mat(Color(0.75, 0.6, 0.35), 0.9)
	for i in 14:
		var p := Vector3(rng.randf_range(-155, -140), GY, rng.randf_range(-80, 110))
		if _road_clear(p.x, p.z) < 2.5:
			continue
		for k in rng.randi_range(1, 3):
			_own(_mi("Trap", _box(Vector3(1.2, 0.8, 0.9)), trap, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)), p + Vector3(0, 0.4 + k * 0.82, 0))), g)
	_sfx_loop("Boats", "res://assets/sfx/creak_loop.wav", Vector3(BASIN.end.x - 20.0, 1, 40), -12.0, 30.0, g)


# ---- Sector 6: the beach
func _beach() -> void:
	var g := _group("Beach")
	var white := _mat(Color(0.97, 0.97, 0.95), 0.7)
	var lg := Vector3(-110, GY, 128)
	if _road_clear(lg.x, lg.z) > 3.0:
		for k in 4:
			_own(_mi("LegLG", _cyl(0.15, 4.0, -1.0, 6), white, Transform3D(Basis.IDENTITY, lg + Vector3((k % 2 - 0.5) * 2.0, 2.0, (k / 2 - 0.5) * 2.0))), g)
		_own(_mi("SeatLG", _box(Vector3(2.4, 0.3, 2.4)), white, Transform3D(Basis.IDENTITY, lg + Vector3(0, 4.1, 0))), g)
		_own(_mi("Umbrella", _cyl(0.05, 1.0, 2.0, 10), _mat(Color(0.9, 0.2, 0.2), 0.7), Transform3D(Basis.IDENTITY, lg + Vector3(0, 6.0, 0))), g)
	# Playground and picnic tables up by the grass.
	var pg := Vector3(-120, GY, 100)
	for s: float in [-1.0, 1.0]:
		_own(_mi("SwingFrame", _box(Vector3(0.2, 3.5, 0.2)), _mat(Color(0.2, 0.5, 0.85), 0.5), Transform3D(Basis(Vector3.FORWARD, s * 0.2), pg + Vector3(s * 3.0, 1.75, 0))), g)
	_own(_mi("SwingBar", _box(Vector3(6.6, 0.2, 0.2)), _mat(Color(0.2, 0.5, 0.85), 0.5), Transform3D(Basis.IDENTITY, pg + Vector3(0, 3.5, 0))), g)
	for i in 4:
		var p := Vector3(-150.0 + i * 9.0, GY, 92.0)
		if _road_clear(p.x, p.z) < 3.0:
			continue
		_own(_mi("Picnic", _box(Vector3(3.0, 0.8, 1.6)), _mat(Color(0.5, 0.36, 0.22), 0.8), Transform3D(Basis.IDENTITY, p + Vector3(0, 0.5, 0))), g)
	var fence := _mat(Color(0.6, 0.5, 0.38), 0.9)
	for i in 10:
		var p := Vector3(-200.0 + i * 13.0, GY, 118.0)
		if _road_clear(p.x, p.z) < 2.0:
			continue
		_own(_mi("BeachFence", _box(Vector3(12.0, 0.9, 0.1)), fence, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.1, 0.1)), p + Vector3(0, 0.5, 0))), g)
	var grass: Array = []
	for i in 160:
		var p := Vector3(rng.randf_range(-200, -60), GY, rng.randf_range(108, 126))
		if _road_clear(p.x, p.z) < 2.0:
			continue
		grass.append(Transform3D(Basis.from_scale(Vector3(0.5, 1.1, 0.5)), p + Vector3(0, 0.5, 0)))
	_scatter("DuneGrass", _cyl(0.4, 1.0, 0.05, 5), _mat(Color(0.55, 0.6, 0.3), 0.9), grass, [], g, false)
