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
	# Sunny afternoon over the Sound (Oct 8, Rauel's concept): the sun out
	# over the water, warm light on the clapboard.
	SUN = {"color": Color(1.0, 0.92, 0.78), "energy": 1.2, "rot": Vector3(-30, 30, 0)}
	LOOK = {"sky": "table_mountain_2_puresky", "sky_energy": 1.3, "warmth": 0.8, "sun_el": 24.0, "haze": 0.0006, "nature": true, "kerbs": true,
		"roadside": true, "saturation": 1.3, "sun_energy": 2.0, "dress_far": 240.0, "asphalt": Color(0.45, 0.56, 0.95)}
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
	_concept()
	# Fewer draws: houses, awnings, cafés and the rest are many small alike meshes.
	for gname in ["Town", "Historic", "Harbor", "Beach", "Shoreline", "Outlets", "Concept/Awnings", "Concept/Flags", "Concept/Boats", "Concept/BeachUmbrellas", "Concept/LighthousePoint", "Concept/Islands"]:
		var gn := _root.get_node_or_null(gname)
		if gn:
			_batch(gn, 14.0)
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
	_own(_mi("Belfry", _box(Vector3(5.0, 4.0, 5.0)), white, Transform3D(Basis.IDENTITY, ch + Vector3(0, 22, -10))), g)
	_own(_mi("Steeple", _cyl(3.0, 12.0, 0.15, 8), white, Transform3D(Basis.IDENTITY, ch + Vector3(0, 30, -10))), g)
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
			_own(_mi("Bench", _box(Vector3(2.4, 0.5, 0.7)), _mat(Color(0.4, 0.3, 0.2), 0.8), Transform3D(Basis.looking_at(f[1], Vector3.UP), p + Vector3(0, 0.45, 0))), g)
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


# ================================================================ the concept look
# Rauel's level concept (Oct 8, design/concepts/clintons_crossing.jpg): a
# sunny New England harbour town. Clapboard houses with slate roofs,
# dormers, shutters and window boxes; striped awnings and café umbrellas;
# black lantern street lamps; flags; a granite seawall and big rounded
# boulders; docks on pilings with sailboats and motorboats; a lighthouse
# with its keeper's house; rocky islands offshore; beach umbrellas.

const SHUTTERS := [Color(0.12, 0.2, 0.36), Color(0.1, 0.1, 0.11), Color(0.16, 0.3, 0.22), Color(0.45, 0.12, 0.12)]
const PETALS := [Color(1.0, 0.3, 0.3), Color(1.0, 0.75, 0.2), Color(0.95, 0.45, 0.75), Color(1.0, 1.0, 0.95), Color(0.7, 0.4, 0.95)]
var _flowers: Array = []      # flower heads, drawn as one MultiMesh at the end
var _flower_c: Array = []


## The New England house (replaces the kit's box house on this track): walls
## with white corner boards and trim, a slate roof with an overhang, two
## dormers, a brick chimney, framed windows with shutters and flower boxes,
## a door with a little portico. Parts go straight into `parent` (so the
## builder can batch them), only the collision box is its own node.
func _house(pos: Vector3, yaw: float, size: Vector3, wall: Color, roof: Color, parent: Node, i: int) -> void:
	var b := Basis(Vector3.UP, yaw)
	var xf := Transform3D(b, pos)
	var body := StaticBody3D.new()
	body.name = "House%d" % i
	body.transform = xf
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	cs.position.y = size.y * 0.5
	body.add_child(cs)
	_own(body, parent)
	var add := func(nm: String, mesh: Mesh, mat: Material, local: Transform3D) -> void:
		_own(_mi(nm, mesh, mat, xf * local), parent)
	var trim := _mat(Color(0.97, 0.96, 0.93), 0.6)
	var slate := _mat(Color(0.26, 0.28, 0.32).lerp(roof, 0.4), 0.75)
	var shutter := _mat(SHUTTERS[i % SHUTTERS.size()], 0.6)
	var glass := _mat(Color(0.95, 0.8, 0.55), 0.2, 0.0, 0.5)
	glass.albedo_color = Color(0.25, 0.3, 0.38)
	add.call("Walls", _box(size), _mat(wall, 0.8), Transform3D(Basis.IDENTITY, Vector3(0, size.y * 0.5, 0)))
	for cx in [-1.0, 1.0]:
		for cz in [-1.0, 1.0]:
			add.call("Corner", _box(Vector3(0.45, size.y, 0.45)), trim, Transform3D(Basis.IDENTITY, Vector3(cx * size.x * 0.5, size.y * 0.5, cz * size.z * 0.5)))
	add.call("Fascia", _box(Vector3(size.x + 0.3, 0.4, size.z + 0.3)), trim, Transform3D(Basis.IDENTITY, Vector3(0, size.y - 0.2, 0)))
	var rh := size.y * 0.62
	var pr := PrismMesh.new()
	pr.size = Vector3(size.z + 1.8, rh, size.x + 1.6)
	# (Turned so the ridge runs along x: gable ends to the sides, slopes front and back.)
	add.call("Roof", pr, slate, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, size.y + rh * 0.5, 0)))
	# Dormers on the front slope.
	var dn := 2 if size.x > 10.0 else 1
	for k in dn:
		var dx := (k - (dn - 1) * 0.5) * size.x * 0.42
		var dp := Vector3(dx, size.y + rh * 0.45, size.z * 0.3)
		add.call("Dormer", _box(Vector3(2.0, 1.8, 2.4)), _mat(wall, 0.8), Transform3D(Basis.IDENTITY, dp))
		var dr := PrismMesh.new()
		dr.size = Vector3(2.6, 1.0, 2.8)
		add.call("DormerRoof", dr, slate, Transform3D(Basis.IDENTITY, dp + Vector3(0, 1.4, 0)))
		add.call("DormerWin", _box(Vector3(1.1, 1.0, 0.12)), glass, Transform3D(Basis.IDENTITY, dp + Vector3(0, 0.05, 1.22)))
	add.call("Chimney", _box(Vector3(1.3, rh + 1.6, 1.3)), _mat(Color(0.58, 0.26, 0.2), 0.85), Transform3D(Basis.IDENTITY, Vector3(-size.x * 0.32, size.y + rh * 0.5 + 0.6, -size.z * 0.1)))
	add.call("ChimneyCap", _box(Vector3(1.6, 0.25, 1.6)), _mat(Color(0.3, 0.3, 0.3), 0.8), Transform3D(Basis.IDENTITY, Vector3(-size.x * 0.32, size.y + rh + 1.45, -size.z * 0.1)))
	# Windows: two floors, frames, shutters, flower boxes on the ground floor.
	var cols := 3 if size.x > 10.0 else 2
	for fl in 2:
		var wy := size.y * (0.3 if fl == 0 else 0.7)
		for c in cols:
			var wx := (c - (cols - 1) * 0.5) * size.x * 0.3
			if fl == 0 and c == cols / 2 and cols == 3:
				continue   # the door's here
			var z := size.z * 0.5 + 0.06
			add.call("Frame", _box(Vector3(1.6, 1.9, 0.12)), trim, Transform3D(Basis.IDENTITY, Vector3(wx, wy, z)))
			add.call("Window", _box(Vector3(1.25, 1.55, 0.14)), glass, Transform3D(Basis.IDENTITY, Vector3(wx, wy, z + 0.02)))
			for sx in [-1.0, 1.0]:
				add.call("Shutter", _box(Vector3(0.6, 1.8, 0.1)), shutter, Transform3D(Basis.IDENTITY, Vector3(wx + sx * 1.15, wy, z)))
			if fl == 0:
				add.call("FlowerBox", _box(Vector3(1.7, 0.4, 0.5)), _mat(Color(0.45, 0.3, 0.18), 0.85), Transform3D(Basis.IDENTITY, Vector3(wx, wy - 1.15, z + 0.25)))
				var pc: Color = PETALS[(i + c) % PETALS.size()]
				for f in 5:
					_flowers.append(xf * Transform3D(Basis.from_scale(Vector3.ONE * 0.24), Vector3(wx - 0.65 + f * 0.32, wy - 0.85, z + 0.3)))
					_flower_c.append(pc)
	# The door and its portico.
	var door_x := 0.0 if cols == 3 else size.x * 0.3
	add.call("Door", _box(Vector3(1.3, 2.4, 0.15)), _mat(SHUTTERS[(i + 1) % SHUTTERS.size()].lightened(0.1), 0.6), Transform3D(Basis.IDENTITY, Vector3(door_x, 1.2, size.z * 0.5 + 0.07)))
	add.call("Portico", _box(Vector3(2.4, 0.25, 1.2)), trim, Transform3D(Basis.IDENTITY, Vector3(door_x, 2.8, size.z * 0.5 + 0.6)))
	for sx in [-1.0, 1.0]:
		add.call("Column", _cyl(0.1, 2.7, -1.0, 6), trim, Transform3D(Basis.IDENTITY, Vector3(door_x + sx * 1.0, 1.35, size.z * 0.5 + 1.05)))


func _concept() -> void:
	var g := _group("Concept")
	_awnings_and_cafes(g)
	_lamps(g)
	_flags(g)
	_boats_and_docks(g)
	_boulders(g)
	_lighthouse(g)
	_islands(g)
	_beach_umbrellas(g)
	# All the flower heads (window boxes, planters) as one MultiMesh.
	var fm := _vertex_color_mat(0.6)
	var low := SphereMesh.new()
	low.radius = 1.0
	low.height = 2.0
	low.radial_segments = 6
	low.rings = 3
	_scatter("Flowers", low, fm, _flowers, _flower_c, g, false)


# ---- striped awnings over the main-street shopfronts, café tables under umbrellas
func _awnings_and_cafes(g0: Node) -> void:
	var g := _group("Awnings", g0)
	var specs := [[Color(0.15, 0.3, 0.7), Color(0.97, 0.97, 0.95)], [Color(1.0, 0.78, 0.15), Color(0.97, 0.97, 0.95)], [Color(0.75, 0.15, 0.15), Color(0.97, 0.97, 0.95)], [Color(0.2, 0.5, 0.35), Color(0.97, 0.97, 0.95)]]
	var k := 0
	for x in range(-50, 100, 18):
		for side: float in [-1.0, 1.0]:
			var p := Vector3(float(x), GY, 100.0 + side * 24.0)
			if (side < 0.0 and absf(p.x - 10.0) < 40.0) or (side > 0.0 and absf(p.x + 10.0) < 14.0) or _road_clear(p.x, p.z) < 6.0:
				continue
			k += 1
			if k % 2 == 1:
				continue    # every other one is a shop
			var face := -side     # toward the road
			var front := p + Vector3(0, 0, face * 4.5)
			var sp: Array = specs[k % specs.size()]
			# The awning: alternating stripes, sloping down to the street.
			for s in 8:
				var sx := -4.2 + s * 1.2
				_own(_mi("Stripe", _box(Vector3(1.2, 0.12, 2.6)), _mat(sp[s % 2], 0.7), Transform3D(Basis(Vector3.RIGHT, -0.4 * face), front + Vector3(sx, 3.6, face * 1.2))), g)
			_own(_mi("Valance", _box(Vector3(9.6, 0.5, 0.1)), _mat(sp[0], 0.7), Transform3D(Basis.IDENTITY, front + Vector3(0, 3.0, face * 2.45))), g)
			# Two café tables with umbrellas on the pavement.
			for t in 2:
				var tp := front + Vector3(-2.8 + t * 5.6, 0, face * 4.6)
				if _road_clear(tp.x, tp.z) < 1.8:
					continue
				_own(_mi("CafeTable", _cyl(0.55, 0.08, -1.0, 12), _mat(Color(0.95, 0.95, 0.95), 0.5), Transform3D(Basis.IDENTITY, tp + Vector3(0, 0.75, 0))), g)
				_own(_mi("CafeLeg", _cyl(0.06, 0.75, -1.0, 6), _mat(Color(0.15, 0.15, 0.15), 0.5), Transform3D(Basis.IDENTITY, tp + Vector3(0, 0.38, 0))), g)
				_own(_mi("UmbrellaPole", _cyl(0.04, 2.4, -1.0, 6), _mat(Color(0.95, 0.95, 0.95), 0.5), Transform3D(Basis.IDENTITY, tp + Vector3(0, 1.2, 0))), g)
				_own(_mi("Umbrella", _cyl(0.05, 0.55, 1.5, 12), _mat(sp[0] if t == 0 else Color(0.9, 0.2, 0.25), 0.7), Transform3D(Basis.IDENTITY, tp + Vector3(0, 2.45, 0))), g)
				for c in 2:
					_own(_mi("Chair", _box(Vector3(0.45, 0.9, 0.45)), _mat(Color(0.15, 0.15, 0.15), 0.5), Transform3D(Basis.IDENTITY, tp + Vector3(-0.8 + c * 1.6, 0.45, 0))), g)
			# A planter of flowers by the door.
			var pl := front + Vector3(4.2, 0, face * 1.0)
			_own(_mi("Planter", _box(Vector3(1.4, 0.6, 0.8)), _mat(Color(0.45, 0.3, 0.18), 0.85), Transform3D(Basis.IDENTITY, pl + Vector3(0, 0.3, 0))), g)
			for f in 8:
				_flowers.append(Transform3D(Basis.from_scale(Vector3.ONE * 0.28), pl + Vector3(rng.randf_range(-0.55, 0.55), 0.75, rng.randf_range(-0.3, 0.3))))
				_flower_c.append(PETALS[(k + f) % PETALS.size()])


# ---- black lantern street lamps along the town street, the promenade and the old streets
func _lamps(g0: Node) -> void:
	var g := _group("Lamps", g0)
	var posts: Array = []
	var bases: Array = []
	var lanterns: Array = []
	var caps: Array = []
	for pair in [["start", "shore", 18.0], ["shore", "shore2", 26.0], ["historic", "harbor_in", 30.0], ["beach", "", 22.0]]:
		var d := _nd(pair[0])
		var d1 := _nd(pair[1]) if pair[1] != "" else d + 80.0
		while d < d1:
			var f := _frame(d)
			for side: float in [-1.0, 1.0]:
				var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * side * (_width_at(d) * 0.5 + 2.4)
				if _road_clear(p.x, p.z) < 1.6:
					continue
				p.y = _ground_at(p.x, p.z)
				posts.append(Transform3D(Basis.IDENTITY, p + Vector3(0, 2.0, 0)))
				bases.append(Transform3D(Basis.IDENTITY, p + Vector3(0, 0.3, 0)))
				lanterns.append(Transform3D(Basis.IDENTITY, p + Vector3(0, 4.3, 0)))
				caps.append(Transform3D(Basis.IDENTITY, p + Vector3(0, 4.8, 0)))
			d += float(pair[2])
	var black := _mat(Color(0.06, 0.06, 0.07), 0.45, 0.4)
	_scatter("LampPosts", _cyl(0.09, 4.0, 0.07, 8), black, posts, [], g)
	_scatter("LampBases", _cyl(0.28, 0.6, 0.16, 8), black, bases, [], g)
	_scatter("Lanterns", _cyl(0.17, 0.6, 0.22, 6), _mat(Color(1.0, 0.8, 0.5), 0.3, 0.0, 1.6), lanterns, [], g, false)
	_scatter("LampCaps", _cyl(0.3, 0.35, 0.05, 6), black, caps, [], g)


# ---- flags on poles: the green, the church, the harbour
func _flags(g0: Node) -> void:
	var g := _group("Flags", g0)
	for p: Vector3 in [Vector3(40, GY, 62), Vector3(-26, GY, 132), Vector3(-150, GY, 10), Vector3(-130, GY, 112)]:
		if _road_clear(p.x, p.z) < 3.0:
			continue
		_own(_mi("FlagPole", _cyl(0.1, 12.0, 0.07, 8), _mat(Color(0.92, 0.92, 0.92), 0.4, 0.5), Transform3D(Basis.IDENTITY, p + Vector3(0, 6.0, 0))), g)
		_own(_mi("Finial", _sphere(0.2, 8), _mat(Color(0.95, 0.8, 0.3), 0.3, 0.8), Transform3D(Basis.IDENTITY, p + Vector3(0, 12.1, 0))), g)
		var top := p + Vector3(0.1, 11.4, 0)
		for s in 7:
			_own(_mi("Stripe", _box(Vector3(3.6, 0.2, 0.05)), _mat(Color(0.75, 0.1, 0.15) if s % 2 == 0 else Color(0.97, 0.97, 0.97), 0.7), Transform3D(Basis.IDENTITY, top + Vector3(1.8, -s * 0.2, 0))), g)
		_own(_mi("Canton", _box(Vector3(1.5, 0.8, 0.06)), _mat(Color(0.12, 0.18, 0.45), 0.7), Transform3D(Basis.IDENTITY, top + Vector3(0.75, -0.3, 0))), g)


# ---- the harbour: docks on pilings, sailboats and motorboats, buoys
func _boats_and_docks(g0: Node) -> void:
	var g := _group("Boats", g0)
	var wood := _mat(Color(0.55, 0.42, 0.3), 0.85)
	var piles: Array = []
	for i in 5:
		var z := -20.0 + i * 30.0
		for k in 9:
			for s: float in [-1.0, 1.0]:
				piles.append(Transform3D(Basis.IDENTITY, Vector3(BASIN.end.x - 38.0 + k * 4.5, SEA_Y + 0.6, z + s * 1.6)))
	_scatter("Pilings", _cyl(0.28, 3.6, -1.0, 8), wood, piles, [], g)
	var hulls := [Color(0.95, 0.95, 0.93), Color(0.15, 0.3, 0.6), Color(0.8, 0.15, 0.15), Color(0.95, 0.95, 0.93)]
	var n := 0
	for i in 5:
		var z := -20.0 + i * 30.0
		for k in 2:
			n += 1
			var bp := Vector3(BASIN.end.x - 12.0 - k * 18.0, SEA_Y, z + 7.0)
			_boat(bp, PI * 0.5, n % 2 == 0, hulls[n % hulls.size()], g)
	# Out on the Sound: more sails.
	for i in 10:
		var p := Vector3(rng.randf_range(-300, 500), SEA_Y, rng.randf_range(COAST_Z + 70.0, COAST_Z + 460.0))
		_boat(p, rng.randf() * TAU, true, Color(0.97, 0.97, 0.95), g)
	var buoy := _mat(Color(1.0, 0.75, 0.1), 0.5)
	for i in 8:
		_own(_mi("Buoy", _sphere(0.6, 10), buoy, Transform3D(Basis.IDENTITY, Vector3(BASIN.position.x + 10.0 + i * 8.0, SEA_Y + 0.3, BASIN.end.y - 8.0 - (i % 2) * 6.0))), g)


func _boat(p: Vector3, yaw: float, sail: bool, hull: Color, g: Node) -> void:
	var b := Basis(Vector3.UP, yaw)
	var xf := Transform3D(b, p)
	var white := _mat(Color(0.97, 0.97, 0.95), 0.5)
	_own(_mi("Hull", _box(Vector3(3.0, 1.4, 9.0)), _mat(hull, 0.45), xf * Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0))), g)
	var bow := PrismMesh.new()
	bow.size = Vector3(3.0, 2.4, 1.4)
	_own(_mi("Bow", bow, _mat(hull, 0.45), xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.FORWARD, PI), Vector3(0, 0.5, -5.1))), g)
	_own(_mi("Deck", _box(Vector3(2.8, 0.15, 9.0)), _mat(Color(0.75, 0.6, 0.42), 0.8), xf * Transform3D(Basis.IDENTITY, Vector3(0, 1.25, 0))), g)
	_own(_mi("Stripe", _box(Vector3(3.05, 0.25, 9.05)), _mat(Color(0.12, 0.25, 0.55) if hull.v > 0.8 else Color(0.97, 0.97, 0.95), 0.5), xf * Transform3D(Basis.IDENTITY, Vector3(0, 0.95, 0))), g)
	if sail:
		_own(_mi("Mast", _cyl(0.1, 12.0, 0.07, 6), _mat(Color(0.85, 0.85, 0.85), 0.4, 0.6), xf * Transform3D(Basis.IDENTITY, Vector3(0, 7.3, -1.0))), g)
		var s := PrismMesh.new()
		s.size = Vector3(4.6, 10.0, 0.08)
		s.left_to_right = 0.0
		_own(_mi("Sail", s, white, xf * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, 6.6, 1.3))), g)
		_own(_mi("Boom", _cyl(0.08, 4.6, -1.0, 6), _mat(Color(0.85, 0.85, 0.85), 0.4, 0.6), xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.9, 1.3))), g)
	else:
		_own(_mi("Cabin", _box(Vector3(2.4, 1.6, 3.2)), white, xf * Transform3D(Basis.IDENTITY, Vector3(0, 2.1, 0.8))), g)
		_own(_mi("Windshield", _box(Vector3(2.2, 0.6, 0.1)), _mat(Color(0.2, 0.3, 0.4), 0.1, 0.4), xf * Transform3D(Basis(Vector3.RIGHT, 0.4), Vector3(0, 2.6, -0.85))), g)


# ---- big rounded granite boulders along the shore, a granite seawall
func _boulders(g0: Node) -> void:
	var g := _group("Boulders", g0)
	var rx: Array = []
	var d := _nd("shore", -20.0)
	while d < _nd("shore2", 60.0):
		var f := _frame(d)
		for k in 2:
			var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * (_width_at(d) * 0.5 + rng.randf_range(5.0, 12.0))
			var r := rng.randf_range(2.0, 4.8)
			rx.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(r, r * 0.75, r * 1.1)), Vector3(p.x, SEA_Y - r * 0.15, p.z)))
		d += rng.randf_range(7.0, 13.0)
	# Round the lighthouse point and the harbour mouth.
	for i in 40:
		var a := rng.randf() * TAU
		var rr := rng.randf_range(10.0, 24.0)
		var r := rng.randf_range(2.5, 6.0)
		rx.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(r, r * 0.7, r)), Vector3(470.0 + cos(a) * rr, SEA_Y - r * 0.1, 240.0 + sin(a) * rr)))
	_kit_scatter("Granite", KIT_ROCKS, rx, [], g, 1.0)
	# The seawall's blocks: granite, not plain grey.
	var granite := ShaderMaterial.new()
	granite.shader = load("res://shaders/stone_blocks.gdshader")
	granite.set_shader_parameter("stone_a", Color(0.72, 0.7, 0.66))
	granite.set_shader_parameter("stone_b", Color(0.55, 0.54, 0.52))
	granite.set_shader_parameter("joint", Color(0.3, 0.3, 0.3))
	granite.set_shader_parameter("block", Vector2(2.4, 1.0))
	granite.set_shader_parameter("joint_w", 0.06)
	for n in _root.get_node("Shoreline").get_children():
		if String(n.name).begins_with("Seawall"):
			for m in n.find_children("*", "MeshInstance3D", false, false):
				(m as MeshInstance3D).material_override = granite


# ---- the lighthouse and its keeper's house on the point
func _lighthouse(g0: Node) -> void:
	var g := _group("LighthousePoint", g0)
	var old := _root.get_node_or_null("Sea")
	if old:
		for nm in ["Lighthouse", "Lantern"]:
			var n := old.get_node_or_null(nm)
			if n:
				old.remove_child(n)
				n.free()
	var lh := Vector3(470, 0.0, 240)
	var white := _mat(Color(0.97, 0.97, 0.95), 0.55)
	var black := _mat(Color(0.08, 0.08, 0.09), 0.45, 0.4)
	_own(_mi("Tower", _cyl(2.6, 20.0, 1.9, 20), white, Transform3D(Basis.IDENTITY, lh + Vector3(0, 12.0, 0))), g)
	_own(_mi("Gallery", _cyl(2.8, 0.4, -1.0, 20), black, Transform3D(Basis.IDENTITY, lh + Vector3(0, 22.2, 0))), g)
	_own(_mi("Lantern", _cyl(1.6, 2.6, -1.0, 16), _mat(Color(1.0, 0.92, 0.65), 0.2, 0.0, 3.0), Transform3D(Basis.IDENTITY, lh + Vector3(0, 23.7, 0))), g)
	_own(_mi("LanternRoof", _cyl(0.2, 1.6, 2.0, 16), black, Transform3D(Basis.IDENTITY, lh + Vector3(0, 25.8, 0))), g)
	_own(_mi("Vent", _sphere(0.35, 8), black, Transform3D(Basis.IDENTITY, lh + Vector3(0, 26.8, 0))), g)
	var light := OmniLight3D.new()
	light.name = "Beacon"
	light.light_color = Color(1.0, 0.9, 0.6)
	light.light_energy = 2.0
	light.omni_range = 18.0
	light.position = lh + Vector3(0, 23.7, 0)
	_own(light, g)
	_house(lh + Vector3(-12, 2.0, 4), PI * 0.5, Vector3(9, 5, 7), Color(0.97, 0.96, 0.92), Color(0.65, 0.15, 0.12), g, 900)
	# (The keeper's house roof is red, like the concept's.)
	for n in g.get_children():
		if String(n.name).begins_with("Roof") and n is MeshInstance3D:
			(n as MeshInstance3D).material_override = _mat(Color(0.68, 0.16, 0.12), 0.7)
	_own(_mi("Point", _sphere(14.0, 14), _mat(Color(0.5, 0.48, 0.45), 0.95), Transform3D(Basis.from_scale(Vector3(1.4, 0.18, 1.0)), lh + Vector3(-4, 0.2, 2))), g)


# ---- rocky islands offshore with pines and a few houses
func _islands(g0: Node) -> void:
	var g := _group("Islands", g0)
	var specs := [[Vector3(260, 0, 520), 60.0], [Vector3(-120, 0, 640), 80.0], [Vector3(560, 0, 700), 50.0]]
	var pines: Array = []
	var rocks: Array = []
	var k := 0
	for sp in specs:
		var c: Vector3 = sp[0]
		var r: float = sp[1]
		_own(_mi("Island", _sphere(1.0, 20), _mat(Color(0.34, 0.45, 0.24), 0.95), Transform3D(Basis.from_scale(Vector3(r, r * 0.16, r * 0.7)), c + Vector3(0, SEA_Y, 0))), g)
		for i in 26:
			var a := rng.randf() * TAU
			var rr := sqrt(rng.randf()) * r * 0.75
			var p := c + Vector3(cos(a) * rr, 0, sin(a) * rr * 0.7)
			var top := sqrt(maxf(1.0 - pow(rr / r, 2.0), 0.0)) * r * 0.16 + SEA_Y
			var h := rng.randf_range(8.0, 16.0)
			pines.append(Transform3D(Basis.from_scale(Vector3(0.6, 1.0, 0.6) * h), Vector3(p.x, top - 0.5, p.z)))
		for i in 16:
			var a := rng.randf() * TAU
			var rs := rng.randf_range(3.0, 7.0)
			rocks.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rs), c + Vector3(cos(a) * r * 0.95, SEA_Y - 0.5, sin(a) * r * 0.66)))
		for i in 3:
			var hp := c + Vector3(-r * 0.3 + i * r * 0.3, 0, -r * 0.2)
			_house(Vector3(hp.x, SEA_Y + r * 0.12, hp.z), PI, Vector3(10, 6, 8), [Color(0.95, 0.94, 0.9), Color(0.55, 0.62, 0.7), Color(0.6, 0.25, 0.2)][(i + k) % 3], Color(0.3, 0.3, 0.33), g, 950 + k * 3 + i)
		k += 1
	_kit_scatter("IslandPines", KIT_PINES.slice(0, 3), pines, [], g, 1.0, true)
	_kit_scatter("IslandRocks", KIT_ROCKS, rocks, [], g, 1.0)


# ---- striped beach umbrellas and chairs on the sand
func _beach_umbrellas(g0: Node) -> void:
	var g := _group("BeachUmbrellas", g0)
	var cols := [Color(0.15, 0.35, 0.8), Color(1.0, 0.8, 0.15), Color(0.9, 0.2, 0.25), Color(0.2, 0.6, 0.4)]
	for i in 9:
		var p := Vector3(rng.randf_range(-210, -70), GY, rng.randf_range(150, 166))
		if _road_clear(p.x, p.z) < 4.0:
			continue
		p.y = _ground_at(p.x, p.z)
		var c: Color = cols[i % cols.size()]
		_own(_mi("Pole", _cyl(0.05, 2.6, -1.0, 6), _mat(Color(0.95, 0.95, 0.95), 0.5), Transform3D(Basis(Vector3.FORWARD, 0.12), p + Vector3(0, 1.3, 0))), g)
		_own(_mi("Canopy", _cyl(0.05, 0.6, 1.7, 12), _mat(c, 0.7), Transform3D(Basis(Vector3.FORWARD, 0.12), p + Vector3(0.2, 2.6, 0))), g)
		_own(_mi("Band", _cyl(1.25, 0.32, 1.42, 12), _mat(Color(0.97, 0.97, 0.95), 0.7), Transform3D(Basis(Vector3.FORWARD, 0.12), p + Vector3(0.22, 2.5, 0))), g)
		_own(_mi("Chair", _box(Vector3(0.8, 0.1, 1.8)), _mat(c.lightened(0.3), 0.7), Transform3D(Basis(Vector3.RIGHT, 0.35), p + Vector3(1.2, 0.35, 0.6))), g)
		_own(_mi("Towel", _box(Vector3(1.0, 0.03, 2.0)), _mat(cols[(i + 2) % cols.size()], 0.8), Transform3D(Basis(Vector3.UP, rng.randf()), p + Vector3(-1.4, 0.03, 0.8))), g)
