extends "res://tools/concept_kit.gd"
## Track: Greenwich Pantheon (Greenwich, CT), from the Connecticut track
## bible part 3. Old money and architectural excess: Greenwich Avenue →
## the narrow, hedge-lined backcountry → the polo grounds → the country
## club → the glass financial district (and its garage) → the marina →
## the private road to the Pantheon: up the rotunda wall, round the oculus
## high above the floor, then the fast marble spiral down the inside, out,
## and back along the avenue.
## Concept pass (M7c, Oct 9; design/concepts/greenwich_pantheon.jpg): a
## golden afternoon; the avenue's shops in stone and brick with windows,
## cornices, slate roofs and chimneys, planters and café umbrellas; stone
## balustrades with ball-topped piers along the open roads; cypresses,
## topiary and white-flowering bushes; the Pantheon ringed by a marble
## colonnade under a blue dome with gold ribs (pilasters and gold bands
## inside); granite on the shore, sailboats on the Sound.
## Run: godot --headless --path . --script res://tools/build_greenwich_pantheon.gd

const Y := 0.4
const GY := 0.2
const C := Vector2(40, 320)          # the rotunda's centre (x, z)
const WALL_R := 62.0
const R_OUT := 50.0
const R_OCU := 22.0
const R_IN := 32.0
const TOP := 28.0                    # where the climb ends
const OCU_Y := 32.0
# (Oct 11, Rauel: "the big spiral should be a little wider". Both spirals:
# up the wall 14.5 wide (was 12), the marble spiral down the inside 15.)
const ASC_W := 14.5
const DESC_W := 15.0
const SEA_Y := -0.6
var _facades: Array = []   # [x, w, h, side, z] of each avenue shop (concept pass)


func _configure() -> void:
	OUT = "res://scenes/tracks/greenwich_pantheon.tscn"
	TRACK_ID = "greenwich_pantheon"
	TRACK_NAME = "Greenwich Pantheon"
	MUSIC = "pantheon"
	KILL_HEIGHT = -10.0
	GRID_X0 = -340.0
	GRID_Z0 = -240.0
	GRID_X1 = 360.0
	GRID_Z1 = 440.0
	TERRAIN_SURFACE = "grass"
	TERRAIN_PARAMS = {"volcano": Vector2(9999, 9999), "lake": Vector3(9999, 9999, 1), "sea_level": SEA_Y - 0.9,   # (Oct 9: lawns, sand only at the waterline)
		"gravel_zone": Vector4(150, -30, 250, 130), "gravel": Color(0.6, 0.6, 0.6)}
	SKY = {"top": Color(0.3, 0.5, 0.85), "horizon": Color(0.82, 0.86, 0.92), "ground": Color(0.3, 0.34, 0.26), "saturation": 1.0}
	SUN = {"color": Color(1.0, 0.95, 0.85), "energy": 1.15, "rot": Vector3(-40, 170, 0)}
	LOOK = {"sky": "table_mountain_2_puresky", "warmth": 0.7, "min_sun": 30.0, "haze": 0.0009, "saturation": 1.2, "nature": true, "roadside": true, "kerbs": true}
	AMBIENT = 0.85
	FOG = {"color": Color(0.8, 0.85, 0.9), "density": 0.0009}
	CHECKPOINTS = ["start", "backcountry", "polo", "club", "finance", "marina", "approach", "ascent", "oculus", "descent", "return"]
	PADS = [["avenue", 0.0, 0.0], ["polo", 0.0, 0.0], ["return", 0.0, 0.0], ["return2", 0.0, 0.0]]
	ITEM_ROWS = [[0, 1, 0.3], [2, 3, 0.5], [5, 6, 0.5], [9, 10, 0.5]]
	AMBIENCE_SPOTS = [["Town", Vector3(-160, 0, 20)]]
	WIND_DB = -22.0
	ROAD_SIDE_COLOR = Color(0.7, 0.68, 0.62)


# ---------------------------------------------------------------- route
func _ring(r0: float, r1: float, a0: float, a1: float, y0: float, y1: float, step: float, style: int, w: float, names := {}, skip_first := true) -> void:
	var n := maxi(1, ceili(absf(a1 - a0) / step))
	for i in range(1 if skip_first else 0, n + 1):
		var t := float(i) / n
		var a := deg_to_rad(lerpf(a0, a1, t))
		var r := lerpf(r0, r1, t)
		var nm: String = names.get(i, "")
		_pt(C.x + r * cos(a), lerpf(y0, y1, t), C.y + r * sin(a), w, style, nm, 0, 0, 3)


func _route() -> void:
	# Sector 1: Greenwich Avenue.
	_pt(-240, Y, 0, 18, 0, "grid")
	_pt(-205, Y, 0, 18, 0, "start")
	_pt(-150, Y, 0, 18, 0, "avenue")
	_pt(-110, Y, -4, 16, 0, "")
	# Sector 2: the backcountry: narrow, hedged, rolling.
	_pt(-82, 1.0, -22, 10, 6, "")
	_pt(-62, 2.5, -56, 9, 6, "")
	_pt(-34, 3.5, -72, 9, 6, "")
	_pt(-40, 4.5, -104, 9, 6, "backcountry")
	_pt(-14, 3.0, -128, 9, 6, "")
	_pt(14, 2.0, -118, 9, 6, "")
	_pt(32, 1.2, -146, 10, 6, "")
	# Sector 3: the polo grounds: wide open, a gravel event road.
	_pt(64, Y, -170, 16, 4, "polo")
	_pt(130, Y, -176, 16, 4, "")
	_pt(176, Y, -150, 15, 4, "")
	# Sector 4: the country club.
	_pt(196, Y, -110, 12, 13, "club")
	_pt(184, Y, -70, 12, 13, "")
	_pt(206, Y, -40, 12, 13, "")
	# Sector 5: the financial district, through the garage.
	_pt(214, Y, 0, 14, 10, "finance")
	_pt(190, Y, 30, 13, 10, "")
	_pt(182, Y, 62, 12, 13, "garage")
	_pt(192, Y, 94, 12, 13, "")
	_pt(220, Y, 116, 13, 10, "")
	# Sector 6: the marina: the boardwalk out over the water.
	_pt(250, Y, 150, 12, 1, "marina", 0, 0, 3)
	_pt(262, Y, 190, 11, 1, "", 0, 0, 3)
	_pt(236, Y, 214, 12, 1, "", 0, 0, 3)
	_pt(190, Y, 214, 13, 0, "")
	# Sector 7: the private road to the Pantheon.
	_pt(140, Y, 210, 13, 0, "approach")
	_pt(104, Y, 226, 13, 13, "")
	_pt(C.x + R_OUT, Y, 262, 12, 11, "portico")
	_pt(C.x + R_OUT, Y, 290, 12, 11, "")
	# The rotunda: up the wall (one and a quarter turns), in toward the
	# oculus, half a turn round it, out a little, then the marble spiral
	# down the inside and out.
	_ring(R_OUT, R_OUT, 0.0, 450.0, Y, TOP, 15.0, 13, ASC_W, {0: "ascent"}, false)
	_ring(R_OUT, R_OUT, 450.0, 520.0, TOP, TOP + 1.5, 15.0, 11, ASC_W)
	_ring(R_OUT, R_OCU, 520.0, 585.0, TOP + 1.5, OCU_Y, 13.0, 11, 12)
	_ring(R_OCU, R_OCU, 585.0, 765.0, OCU_Y, OCU_Y, 15.0, 11, 11, {6: "oculus"})
	_ring(R_OCU, R_IN, 765.0, 810.0, OCU_Y, OCU_Y - 2.0, 15.0, 11, 13)
	_ring(R_IN, R_IN, 810.0, 1260.0, OCU_Y - 2.0, Y, 15.0, 11, DESC_W, {2: "descent"})
	# Out across the floor and through the wall.
	var a := deg_to_rad(205.0)
	for r in [40.0, 50.0, 60.0, 72.0]:
		_pt(C.x + r * cos(a), Y, C.y + r * sin(a), 12, 11 if r < 62.0 else 0, "exit" if r == 72.0 else "", 0, 1, 3)
	# Sector 8: back to the avenue.
	_pt(-60, Y, 340, 15, 0, "")
	_pt(-110, Y, 300, 16, 0, "return")
	_pt(-160, Y, 230, 16, 0, "")
	_pt(-200, Y, 150, 16, 0, "return2")
	_pt(-240, Y, 80, 16, 0, "")
	_pt(-272, Y, 40, 16, 0, "")
	_pt(-280, Y, 14, 16, 0, "")
	_close()


func _base_height(x: float, z: float) -> float:
	var hills := _noise(x * 0.8, z * 0.8) * 6.0 * smoothstep(-20.0, -90.0, z)
	var sea := smoothstep(232.0, 250.0, x) * smoothstep(118.0, 135.0, z)
	return lerpf(GY + maxf(hills, 0.0) + 0.2, SEA_Y - 3.0, sea)


func _ground_post(x: float, z: float, h: float, _dmin: float, _nearest: Dictionary) -> float:
	# The rotunda's floor is flat marble under all that spiral.
	if Vector2(x - C.x, z - C.y).length() < WALL_R + 4.0:
		return GY
	return h


func _edge_y(_x: float, _z: float) -> float:
	return GY


# ---------------------------------------------------------------- features
func _features() -> void:
	_avenue()
	_backcountry()
	_polo()
	_club()
	_finance()
	_marina()
	_pantheon()
	_concept()
	_trees(220, GRID_X0, GRID_Z0, GRID_X1, GRID_Z1, func(x, z, _gy): return _road_clear(x, z) > 8.0 and Vector2(x - C.x, z - C.y).length() > WALL_R + 12.0 and not (x > 150.0 and x < 250.0 and z > -30.0 and z < 130.0) and not (x > 228.0 and z > 120.0), _root, Color(0.18, 0.4, 0.16), Color(0.28, 0.48, 0.2), 8.0)


# ---- Sector 1: the avenue
func _avenue() -> void:
	var g := _group("Avenue")
	var stones := [Color(0.85, 0.8, 0.7), Color(0.78, 0.72, 0.62), Color(0.7, 0.66, 0.6), Color(0.6, 0.35, 0.28)]
	var shops := ["BOUTIQUE", "JEWELERS", "GALLERY", "BESPOKE TAILOR", "FINE WINES", "PATISSERIE", "ANTIQUES", "FLORIST", "BANK", "BOOKSHOP"]
	var k := 0
	for side: float in [-1.0, 1.0]:
		var x := -260.0
		while x < -105.0:
			var w := rng.randf_range(14.0, 22.0)
			var z := side * 26.0
			var h := rng.randf_range(8.0, 13.0)
			_facades.append([x, w, h, side, z])
			_solid_box("Facade%d" % k, Vector3(w, h, 14.0), Transform3D(Basis.IDENTITY, Vector3(x + w * 0.5, GY + h * 0.5, z + side * 7.0)), _mat(stones[k % stones.size()], 0.8), g)
			_own(_mi("Awning", _box(Vector3(w - 2.0, 0.3, 2.0)), _mat(Color(0.12, 0.2, 0.15), 0.6), Transform3D(Basis.IDENTITY, Vector3(x + w * 0.5, GY + 3.6, z - side * 1.0))), g)
			_label(shops[k % shops.size()], Vector3(x + w * 0.5, GY + 5.2, z - side * 0.05), Vector3(0, 0, -side), 50, Color(0.95, 0.85, 0.55), g)
			k += 1
			x += w + 1.0
		for i in 9:
			var p := Vector3(-250.0 + i * 17.0, GY, side * 13.5)
			_own(_mi("Lamp", _cyl(0.12, 5.0, 0.1, 8), _mat(Color(0.12, 0.12, 0.12), 0.4, 0.6), Transform3D(Basis.IDENTITY, p + Vector3(0, 2.5, 0))), g)
			_own(_mi("Globe", _sphere(0.4, 8), _mat(Color(1.0, 0.95, 0.8), 0.3, 0.0, 1.5), Transform3D(Basis.IDENTITY, p + Vector3(0, 5.2, 0))), g)
			var tree := Vector3(-242.0 + i * 17.0, GY, side * 16.0)
			_own(_mi("StreetTree", _sphere(1.8, 8), _mat(Color(0.2, 0.42, 0.18), 0.9), Transform3D(Basis.IDENTITY, tree + Vector3(0, 3.6, 0))), g)
			_own(_mi("Trunk", _cyl(0.15, 2.4, -1.0, 6), _mat(Color(0.35, 0.25, 0.15), 0.9), Transform3D(Basis.IDENTITY, tree + Vector3(0, 1.2, 0))), g)
	# Polished cars parked along the kerb.
	for i in 8:
		var p := Vector3(-245.0 + i * 18.0, GY, (11.5 if i % 2 == 0 else -11.5))
		if _road_clear(p.x, p.z) < 0.5:
			continue
		var b := Basis(Vector3.UP, PI * 0.5)
		_own(_mi("Sedan", _box(Vector3(2.2, 1.0, 4.8)), _mat([Color(0.05, 0.05, 0.06), Color(0.85, 0.85, 0.88), Color(0.15, 0.2, 0.35)][i % 3], 0.15, 0.6), Transform3D(b, p + Vector3(0, 0.7, 0))), g)
	_label("GREENWICH AVENUE", Vector3(-150, 9.0, 19.0), Vector3(0, 0, -1), 120, Color(0.9, 0.88, 0.8), g)


# ---- Sector 2: the backcountry
func _backcountry() -> void:
	var g := _group("Backcountry")
	var hedge := _mat(Color(0.16, 0.34, 0.14), 0.95)
	var d0 := _nd("avenue", 50.0)
	var d1 := _nd("polo", -14.0)
	_corridor("Hedges", d0, d1, 3.6, hedge, g, 0.9)
	# Stone walls outside the hedges, iron gates at the driveways, the
	# reflective markers that tell you which way the blind corners go.
	var stone := _mat(Color(0.55, 0.52, 0.48), 0.95)
	var iron := _mat(Color(0.08, 0.08, 0.08), 0.4, 0.7)
	var d := d0 + 10.0
	var k := 0
	while d < d1:
		var f := _frame(d)
		var side := -1.0 if k % 2 == 0 else 1.0
		var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * side * (_width_at(d) * 0.5 + 4.5)
		if _road_clear(p.x, p.z) > 3.0:
			if k % 3 == 0:
				for s: float in [-1.0, 1.0]:
					_own(_mi("GatePier", _box(Vector3(1.2, 3.2, 1.2)), stone, Transform3D(Basis.looking_at(f[1], Vector3.UP), p + (f[1] as Vector3) * s * 3.0 + Vector3(0, 1.6 - 0.5, 0))), g)
				_own(_mi("Gate", _box(Vector3(0.1, 2.4, 5.0)), iron, Transform3D(Basis.looking_at(f[1], Vector3.UP), p + Vector3(0, 0.9, 0))), g)
			else:
				_own(_mi("StoneWall", _box(Vector3(0.9, 1.3, 9.0)), stone, Transform3D(Basis.looking_at(f[1], Vector3.UP), p + Vector3(0, 0.15, 0))), g)
		# Chevron markers on the outside of each bend.
		var fa := _frame(d + 6.0)
		var turn := (f[1] as Vector3).cross(fa[1] as Vector3).y
		if absf(turn) > 0.05:
			var outer := -signf(turn)
			var m: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * outer * (_width_at(d) * 0.5 + 1.3)
			_own(_mi("Marker", _box(Vector3(0.6, 0.6, 0.08)), _mat(Color(1.0, 0.85, 0.2), 0.3, 0.0, 1.2), Transform3D(Basis.looking_at(-(f[1] as Vector3), Vector3.UP), m + Vector3(0, 1.0, 0))), g)
		d += 9.0
		k += 1
	# Estates glimpsed over the hedges.
	for i in 6:
		var p := Vector3(rng.randf_range(-120, 60), 0, rng.randf_range(-200, -30))
		if _road_clear(p.x, p.z) < 25.0:
			continue
		p.y = _ground_at(p.x, p.z)
		_house(p, rng.randf() * TAU, Vector3(18, 9, 12), Color(0.92, 0.9, 0.85), Color(0.25, 0.25, 0.28), g, i)


# ---- Sector 3: the polo grounds
func _polo() -> void:
	var g := _group("Polo")
	var white := _mat(Color(0.95, 0.95, 0.93), 0.7)
	_own(_mi("Field", _box(Vector3(160, 0.05, 60)), _mat(Color(0.32, 0.58, 0.24), 0.9), Transform3D(Basis.IDENTITY, Vector3(120, GY + 0.04, -215))), g)
	for s: float in [-1.0, 1.0]:
		for k in 2:
			_own(_mi("GoalPost", _cyl(0.2, 4.0, -1.0, 6), white, Transform3D(Basis.IDENTITY, Vector3(120 + s * 76.0, GY + 2.0, -215 + (k - 0.5) * 8.0))), g)
	for i in 30:
		var x := 40.0 + i * 5.4
		_own(_mi("Rail", _box(Vector3(5.4, 0.2, 0.2)), white, Transform3D(Basis.IDENTITY, Vector3(x, GY + 1.1, -186))), g)
		_own(_mi("Post", _box(Vector3(0.2, 1.2, 0.2)), white, Transform3D(Basis.IDENTITY, Vector3(x - 2.7, GY + 0.6, -186))), g)
	# Viewing stand with spectators, the stables, horses grazing far off.
	_solid_box("Stand", Vector3(40, 3, 8), Transform3D(Basis.IDENTITY, Vector3(120, GY + 1.5, -140)), white, g)
	_own(_mi("StandRoof", _box(Vector3(42, 0.4, 10)), _mat(Color(0.15, 0.3, 0.2), 0.6), Transform3D(Basis.IDENTITY, Vector3(120, GY + 7.0, -140))), g)
	for i in 24:
		_person(Vector3(102.0 + i * 1.5, GY + 3.0, -140.0 + (i % 2) * 1.6), g, i)
	_solid_box("Stables", Vector3(30, 6, 10), Transform3D(Basis.IDENTITY, Vector3(30, GY + 3.0, -215)), _mat(Color(0.55, 0.2, 0.15), 0.8), g)
	for i in 5:
		var p := Vector3(80.0 + i * 18.0, GY, -232.0)
		var b := Basis(Vector3.UP, rng.randf() * TAU)
		var horse := _mat([Color(0.4, 0.25, 0.15), Color(0.2, 0.15, 0.1), Color(0.85, 0.82, 0.78)][i % 3], 0.8)
		_own(_mi("Horse", _box(Vector3(1.0, 1.2, 2.6)), horse, Transform3D(b, p + Vector3(0, 1.8, 0))), g)
		_own(_mi("Neck", _box(Vector3(0.6, 1.4, 0.6)), horse, Transform3D(b * Basis(Vector3.RIGHT, 0.5), p + Vector3(0, 2.6, 0) + b * Vector3(0, 0, -1.4))), g)
		for k in 4:
			_own(_mi("Leg", _box(Vector3(0.2, 1.2, 0.2)), horse, Transform3D(b, p + Vector3(0, 0.6, 0) + b * Vector3((k % 2 - 0.5) * 0.7, 0, (k / 2 - 0.5) * 2.0))), g)


# ---- Sector 4: the country club
func _club() -> void:
	var g := _group("CountryClub")
	_solid_box("Clubhouse", Vector3(40, 10, 20), Transform3D(Basis.IDENTITY, Vector3(250, GY + 5, -90)), _mat(Color(0.95, 0.94, 0.9), 0.7), g)
	_own(_mi("ClubRoof", _box(Vector3(42, 1.0, 22)), _mat(Color(0.3, 0.32, 0.35), 0.6), Transform3D(Basis.IDENTITY, Vector3(250, GY + 10.5, -90))), g)
	for i in 6:
		_own(_mi("Column", _cyl(0.5, 8.0, -1.0, 10), _mat(Color(0.97, 0.97, 0.95), 0.5), Transform3D(Basis.IDENTITY, Vector3(232.0, GY + 4.0, -100.0 + i * 4.0))), g)
	_label("ROUND HILL CLUB", Vector3(229.4, GY + 9.0, -90), Vector3(-1, 0, 0), 90, Color(0.15, 0.3, 0.2), g)
	for i in 2:
		var c := Vector3(150.0, GY, -80.0 + i * 26.0)
		_own(_mi("Court", _box(Vector3(24, 0.05, 11)), _mat(Color(0.25, 0.5, 0.35), 0.8), Transform3D(Basis.IDENTITY, c + Vector3(0, 0.05, 0))), g)
		_own(_mi("Net", _box(Vector3(0.05, 1.0, 11)), _mat(Color(0.95, 0.95, 0.95, 0.6), 0.8), Transform3D(Basis.IDENTITY, c + Vector3(0, 0.55, 0))), g)
	for i in 12:
		var p := Vector3(rng.randf_range(200, 280), GY, rng.randf_range(-150, -20))
		if _road_clear(p.x, p.z) < 3.0 or (absf(p.x - 250.0) < 23.0 and absf(p.z + 90.0) < 13.0):
			continue
		_own(_mi("FlowerBed", _box(Vector3(4, 0.5, 2)), _mat(Color.from_hsv(rng.randf(), 0.6, 0.9), 0.8), Transform3D(Basis.IDENTITY, p + Vector3(0, 0.25, 0))), g)


# ---- Sector 5: the financial district
func _finance() -> void:
	var g := _group("Finance")
	var glass := _mat(Color(0.35, 0.5, 0.6), 0.08, 0.7)
	var steel := _mat(Color(0.75, 0.76, 0.78), 0.3, 0.8)
	for spec in [[Vector3(240, 0, 30), Vector3(22, 46, 22)], [Vector3(150, 0, 10), Vector3(26, 36, 20)], [Vector3(150, 0, 100), Vector3(20, 52, 20)], [Vector3(232, 0, 82), Vector3(18, 30, 26)]]:
		var c: Vector3 = spec[0]
		var s: Vector3 = spec[1]
		_solid_box("Tower", s, Transform3D(Basis.IDENTITY, c + Vector3(0, GY + s.y * 0.5, 0)), glass, g)
		for k in int(s.y / 4.0):
			_own(_mi("Band", _box(Vector3(s.x + 0.1, 0.3, s.z + 0.1)), steel, Transform3D(Basis.IDENTITY, c + Vector3(0, GY + 2.0 + k * 4.0, 0))), g)
	# The plaza fountain and a big steel sculpture.
	var fp := Vector3(214, GY, 44)
	if _road_clear(fp.x, fp.z) > 6.0:
		_solid_cyl("Fountain", 5.0, 0.8, fp + Vector3(0, 0.4, 0), steel, g)
		_own(_mi("Pool", _cyl(4.6, 0.1, -1.0, 24), _mat(Color(0.3, 0.55, 0.7, 0.8), 0.05, 0.3), Transform3D(Basis.IDENTITY, fp + Vector3(0, 0.82, 0))), g)
		var spray := CPUParticles3D.new()
		spray.amount = 40
		spray.lifetime = 1.4
		spray.direction = Vector3.UP
		spray.spread = 12.0
		spray.initial_velocity_min = 7.0
		spray.initial_velocity_max = 9.0
		spray.gravity = Vector3(0, -12, 0)
		var sm := SphereMesh.new()
		sm.radius = 0.15
		sm.height = 0.3
		sm.material = _mat(Color(0.85, 0.92, 1.0, 0.7), 0.3)
		spray.mesh = sm
		_emitter("Spray", spray, fp + Vector3(0, 1.0, 0), g)
	_own(_mi("Sculpture", _box(Vector3(2.0, 12.0, 2.0)), _mat(Color(0.85, 0.2, 0.15), 0.3, 0.6), Transform3D(Basis(Vector3.FORWARD, 0.4) * Basis(Vector3.UP, 0.6), Vector3(176, GY + 6.0, -6))), g)
	# The garage: a short concrete tunnel under a tower.
	var d0 := _nd("garage", -16.0)
	var d1 := _nd("garage", 16.0)
	var concrete := _mat(Color(0.55, 0.55, 0.53), 0.9)
	_corridor("GarageWalls", d0, d1, 5.0, concrete, g, 0.4)
	_ceiling("GarageRoof", d0, d1, 5.4, concrete, g, 2.0, 1.5)
	for i in 4:
		_light("GarageLight%d" % i, _frame(lerpf(d0, d1, (i + 0.5) / 4.0))[0] + Vector3(0, 4.6, 0), Color(0.95, 0.97, 1.0), 1.2, 10.0, g)
	_audio_zone("GarageEcho", _frame(_nd("garage"))[0] + Vector3(0, 2.5, 0), Vector3(20, 6, 36), ["echo"], g)


# ---- Sector 6: the marina
func _marina() -> void:
	var g := _group("Marina")
	var sea := ShaderMaterial.new()
	sea.shader = load("res://shaders/sea.gdshader")
	var q := PlaneMesh.new()
	q.size = Vector2(600, 700)
	_own(_mi("Water", q, sea, Transform3D(Basis.IDENTITY, Vector3(540, SEA_Y, 430))), g)
	_catch("Harbour", Vector3(400, SEA_Y - 2.4, 360), Vector3(400, 2.0, 600), 0.0, g)
	var wood := _mat(Color(0.55, 0.42, 0.28), 0.85)
	# Piers and yachts.
	var white := _mat(Color(0.97, 0.97, 0.96), 0.3)
	for i in 5:
		var px := 280.0 + i * 14.0
		_own(_mi("Pier", _box(Vector3(3.0, 0.4, 60)), wood, Transform3D(Basis.IDENTITY, Vector3(px, GY + 0.2, 200))), g)
		for k in 2:
			var yp := Vector3(px + 6.0, SEA_Y, 180.0 + k * 34.0)
			var len := rng.randf_range(16, 28)
			_own(_mi("Yacht", _box(Vector3(5.0, 3.0, len)), white, Transform3D(Basis.IDENTITY, yp + Vector3(0, 1.2, 0))), g)
			var bow := PrismMesh.new()
			bow.size = Vector3(5.0, 6.0, 3.0)
			_own(_mi("Bow", bow, white, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), yp + Vector3(0, 1.2, -len * 0.5 - 2.9))), g)
			_own(_mi("Stripe", _box(Vector3(5.06, 0.35, len)), _mat(Color(0.1, 0.18, 0.38), 0.4), Transform3D(Basis.IDENTITY, yp + Vector3(0, 2.2, 0))), g)
			_own(_mi("Windows", _box(Vector3(4.06, 0.6, len * 0.4)), _mat(Color(0.12, 0.16, 0.22), 0.1, 0.5), Transform3D(Basis.IDENTITY, yp + Vector3(0, 4.0, -len * 0.1))), g)
			_own(_mi("Cabin", _box(Vector3(4.0, 2.4, len * 0.45)), _mat(Color(0.2, 0.25, 0.3), 0.1, 0.4), Transform3D(Basis.IDENTITY, yp + Vector3(0, 3.8, -len * 0.1))), g)
			if k == 0:
				_own(_mi("Mast", _cyl(0.15, 16.0, 0.1, 6), white, Transform3D(Basis.IDENTITY, yp + Vector3(0, 10.0, 0))), g)
	_solid_box("YachtClub", Vector3(24, 7, 14), Transform3D(Basis.IDENTITY, Vector3(214, GY + 3.5, 170)), _mat(Color(0.9, 0.9, 0.86), 0.7), g)
	_label("YACHT CLUB", Vector3(214, GY + 5.5, 177.1), Vector3(0, 0, 1), 70, Color(0.1, 0.2, 0.45), g)
	_sfx_loop("Harbour", "res://assets/sfx/waves_loop.wav", Vector3(270, 0, 190), -8.0, 40.0, g)


# ---- Sector 7: the Pantheon
func _pantheon() -> void:
	var g := _group("Pantheon")
	var marble := _mat(Color(0.93, 0.91, 0.86), 0.35)
	# (Concept pass: the drum in warm dressed stone so the colonnade reads.)
	var drum_stone := _blocks(Color(0.84, 0.77, 0.65), Color(0.78, 0.71, 0.6), Color(0.6, 0.54, 0.46), Vector2(2.4, 1.2), 0.04)
	var height := 46.0
	# The drum: a ring of wall panels with doorways where the road passes.
	var segs := 48
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var p0 := Vector2(C.x + WALL_R * cos(a0), C.y + WALL_R * sin(a0))
		var p1 := Vector2(C.x + WALL_R * cos(a1), C.y + WALL_R * sin(a1))
		var mid := (p0 + p1) * 0.5
		var dir := (p1 - p0).normalized()
		var lo := GY
		var spans := [[lo, height]]
		for y in [Y + 1.0]:
			var blocked := false
			for k in 3:
				var q := p0.lerp(p1, k * 0.5)
				if _clear3(Vector3(q.x, y, q.y)) < 1.0:
					blocked = true
			if blocked:
				spans = [[Y + 9.0, height]]
		for sp in spans:
			var a := float(sp[0])
			var b := float(sp[1])
			_solid_box("Drum", Vector3(p0.distance_to(p1) + 0.4, b - a, 2.0), Transform3D(Basis.looking_at(Vector3(-dir.y, 0, dir.x), Vector3.UP), Vector3(mid.x, (a + b) * 0.5, mid.y)), drum_stone, g)
	# The dome, with the oculus open to the sky.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 10
	var sectors := 48
	var lat_max := deg_to_rad(78.0)
	for j in rings:
		var l0 := lat_max * j / rings
		var l1 := lat_max * (j + 1) / rings
		for i in sectors:
			var a0 := TAU * i / sectors
			var a1 := TAU * (i + 1) / sectors
			var v := [
				Vector3(cos(a0) * cos(l0), sin(l0) * 0.6, sin(a0) * cos(l0)),
				Vector3(cos(a1) * cos(l0), sin(l0) * 0.6, sin(a1) * cos(l0)),
				Vector3(cos(a0) * cos(l1), sin(l1) * 0.6, sin(a0) * cos(l1)),
				Vector3(cos(a1) * cos(l1), sin(l1) * 0.6, sin(a1) * cos(l1)),
			]
			for idx in [0, 2, 1, 1, 2, 3]:
				st.add_vertex((v[idx] as Vector3) * WALL_R + Vector3(C.x, height, C.y))
	st.generate_normals()
	var dome_mat := _mat(Color(0.2, 0.27, 0.45), 0.45, 0.35)   # (concept: a blue dome)
	dome_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_own(_mi("Dome", st.commit(), dome_mat), g)
	# Coffers inside the dome (rings of darker panels), the oculus light.
	for j in 3:
		var l := deg_to_rad(20.0 + j * 18.0)
		var rr := WALL_R * cos(l) - 0.8
		var hy := height + sin(l) * WALL_R * 0.6 - 0.5
		var tor := _cyl(rr, 0.8, rr, 48)
		tor.cap_top = false
		tor.cap_bottom = false
		var cm := _mat(Color(0.7, 0.68, 0.62), 0.7)
		cm.cull_mode = BaseMaterial3D.CULL_DISABLED
		_own(_mi("Coffers", tor, cm, Transform3D(Basis.IDENTITY, Vector3(C.x, hy, C.y))), g)
	var shaft := SpotLight3D.new()
	shaft.name = "OculusLight"
	shaft.light_color = Color(1.0, 0.97, 0.88)
	shaft.light_energy = 8.0
	shaft.spot_range = 90.0
	shaft.spot_angle = 14.0
	shaft.shadow_enabled = true
	shaft.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(C.x, height + 40.0, C.y))
	_own(shaft, g)
	for i in 8:
		var a := TAU * i / 8.0
		_light("RotundaLight%d" % i, Vector3(C.x + cos(a) * 40.0, 14.0 + (i % 2) * 16.0, C.y + sin(a) * 40.0), Color(1.0, 0.92, 0.8), 1.6, 40.0, g)
	# The floor: inlaid marble, a statue under the oculus.
	_own(_mi("Floor", _cyl(WALL_R, 0.1, -1.0, 64), _mat(Color(0.82, 0.78, 0.7), 0.25, 0.1), Transform3D(Basis.IDENTITY, Vector3(C.x, GY + 0.05, C.y))), g)
	for k in 3:
		_own(_mi("Inlay", _cyl(10.0 + k * 9.0, 0.11, -1.0, 64), _mat([Color(0.6, 0.2, 0.2), Color(0.95, 0.94, 0.9), Color(0.25, 0.3, 0.45)][k], 0.25), Transform3D(Basis.IDENTITY, Vector3(C.x, GY + 0.06 + k * 0.002, C.y))), g)
	_solid_cyl("Plinth", 3.0, 3.0, Vector3(C.x, GY + 1.5, C.y), marble, g)
	_own(_mi("Statue", _cyl(1.0, 7.0, 0.6, 10), _mat(Color(0.75, 0.6, 0.3), 0.3, 0.8), Transform3D(Basis.IDENTITY, Vector3(C.x, GY + 6.5, C.y))), g)
	_own(_mi("StatueHead", _sphere(1.0, 10), _mat(Color(0.75, 0.6, 0.3), 0.3, 0.8), Transform3D(Basis.IDENTITY, Vector3(C.x, GY + 10.6, C.y))), g)
	# Paintings round the drum that pass and pass again on the way up.
	for i in 16:
		var a := TAU * (i + 0.5) / 16.0
		var p := Vector3(C.x + (WALL_R - 1.1) * cos(a), 0, C.y + (WALL_R - 1.1) * sin(a))
		for row in 2:
			p.y = 6.0 + row * 18.0
			if _clear3(p) < 3.0:
				continue
			var face := Vector3(-cos(a), 0, -sin(a))
			_own(_mi("Frame", _box(Vector3(9.0, 6.0, 0.3)), _mat(Color(0.8, 0.62, 0.25), 0.3, 0.8), Transform3D(Basis.looking_at(-face, Vector3.UP), p)), g)
			_own(_mi("Canvas", _box(Vector3(8.0, 5.0, 0.32)), _mat(Color.from_hsv(fposmod(i * 0.21 + row * 0.4, 1.0), 0.45, 0.55), 0.8), Transform3D(Basis.looking_at(-face, Vector3.UP), p + face * 0.05)), g)
	# The portico on the approach.
	var pf := _frame(_nd("portico"))
	for s: float in [-1.0, 1.0]:
		for k in 3:
			var p: Vector3 = (pf[0] as Vector3) + (pf[2] as Vector3) * s * (_width_at(_nd("portico")) * 0.5 + 2.0 + k * 3.0)
			_solid_cyl("PorticoColumn", 1.0, 16.0, p + Vector3(0, 8.0, 0), marble, g)
	_own(_mi("Pediment", _box(Vector3(_width_at(_nd("portico")) + 22.0, 3.0, 6.0)), marble, Transform3D(Basis.looking_at(pf[1], Vector3.UP), (pf[0] as Vector3) + Vector3(0, 17.5, 0))), g)
	_label("PANTHEON", (pf[0] as Vector3) + Vector3(0, 17.5, 0) - (pf[1] as Vector3) * 3.1, -(pf[1] as Vector3), 200, Color(0.3, 0.28, 0.22), g)
	_audio_zone("RotundaEcho", Vector3(C.x, 20, C.y), Vector3(WALL_R * 2.0, 44, WALL_R * 2.0), ["echo"], g)


# ---------------------------------------------------------------- concept
var _marble_m: StandardMaterial3D
var _stone_m: ShaderMaterial
var _gold_m: StandardMaterial3D


func _concept() -> void:
	var g := _group("Concept")
	_marble_m = _mat(Color(0.95, 0.93, 0.88), 0.35)
	_stone_m = _blocks(Color(0.86, 0.8, 0.7), Color(0.8, 0.74, 0.64), Color(0.62, 0.56, 0.48), Vector2(1.2, 0.6), 0.04)
	_gold_m = _mat(Color(0.92, 0.72, 0.32), 0.3, 0.85)
	_avenue_dress()
	_balustrades()
	_gardens()
	_pantheon_dress()
	_shore()
	_flush_parts(g)


## The avenue's shops: two rows of lit windows in white frames, a cornice,
## a slate hip roof with chimneys; planters with topiary and café tables.
func _avenue_dress() -> void:
	var glass := _mat(Color(1.0, 0.85, 0.6), 0.2, 0.0, 0.8)
	var frame := _mat(Color(0.96, 0.95, 0.92), 0.6)
	var slate := _mat(Color(0.3, 0.32, 0.37), 0.7)
	var brick := _mat(Color(0.55, 0.28, 0.22), 0.85)
	var topiary := _mat(Color(0.16, 0.36, 0.15), 0.9)
	var pot := _mat(Color(0.8, 0.74, 0.64), 0.7)
	var cream := _mat(Color(0.96, 0.93, 0.85), 0.8)
	for f in _facades:
		var x: float = f[0]
		var w: float = f[1]
		var h: float = f[2]
		var side: float = f[3]
		var z: float = f[4]
		var front := z - side * 0.06      # the road-facing face
		var fb := Basis.looking_at(Vector3(0, 0, side), Vector3.UP)   # +Z toward the road
		var n := maxi(2, int(w / 4.0))
		for i in n:
			var wx := x + w * (i + 0.5) / n
			for row in 2:
				var wy := GY + (5.2 if row == 0 else 8.2)
				if wy + 1.2 > GY + h - 0.8:
					continue
				_part(_box(Vector3(1.8, 2.0, 0.08)), glass, Transform3D(fb, Vector3(wx, wy, front)))
				_part(_box(Vector3(2.2, 0.2, 0.2)), frame, Transform3D(fb, Vector3(wx, wy - 1.1, front - side * 0.08)))
				_part(_box(Vector3(2.2, 0.25, 0.2)), frame, Transform3D(fb, Vector3(wx, wy + 1.1, front - side * 0.08)))
				_part(_box(Vector3(0.12, 2.0, 0.12)), frame, Transform3D(fb, Vector3(wx, wy, front - side * 0.08)))
		# Shop window on the ground floor.
		_part(_box(Vector3(w - 4.0, 2.4, 0.08)), glass, Transform3D(fb, Vector3(x + w * 0.5, GY + 1.6, front)))
		# Cornice and roof.
		_part(_box(Vector3(w + 0.6, 0.6, 1.0)), frame, Transform3D(Basis.IDENTITY, Vector3(x + w * 0.5, GY + h + 0.1, z + side * 0.4)))
		var roof := PrismMesh.new()
		roof.size = Vector3(14.6, 4.0, w + 0.2)
		_part(roof, slate, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x + w * 0.5, GY + h + 2.4, z + side * 7.0)))
		for c in 2:
			_part(_box(Vector3(1.4, 3.4, 1.4)), brick, Transform3D(Basis.IDENTITY, Vector3(x + w * (0.25 + 0.5 * c), GY + h + 3.4, z + side * (4.0 + c * 6.0))))
			_part(_box(Vector3(1.6, 0.3, 1.6)), frame, Transform3D(Basis.IDENTITY, Vector3(x + w * (0.25 + 0.5 * c), GY + h + 5.2, z + side * (4.0 + c * 6.0))))
		# Planters with clipped cones on the pavement.
		for c in 2:
			var pp := Vector3(x + w * (0.2 + 0.6 * c), GY, z - side * 2.6)
			if _road_clear(pp.x, pp.z) > 1.0:
				_part(_box(Vector3(1.4, 0.9, 1.4)), pot, Transform3D(Basis.IDENTITY, pp + Vector3(0, 0.45, 0)))
				_part(_cyl(0.7, 2.6, 0.0, 10), topiary, Transform3D(Basis.IDENTITY, pp + Vector3(0, 2.2, 0)))
	# Café tables under cream umbrellas outside a few shops.
	for k in range(0, _facades.size(), 3):
		var f: Array = _facades[k]
		var side: float = f[3]
		var cp := Vector3(float(f[0]) + float(f[1]) * 0.5, GY, float(f[4]) - side * 5.0)
		if _road_clear(cp.x, cp.z) < 2.0:
			continue
		for t in 2:
			var tp := cp + Vector3(-3.0 + t * 6.0, 0, 0)
			_part(_cyl(0.06, 2.6, -1.0, 6), frame, Transform3D(Basis.IDENTITY, tp + Vector3(0, 1.3, 0)))
			_part(_cyl(1.6, 0.6, 0.05, 10), cream, Transform3D(Basis.IDENTITY, tp + Vector3(0, 2.7, 0)))
			_part(_cyl(0.5, 0.06, -1.0, 10), frame, Transform3D(Basis.IDENTITY, tp + Vector3(0, 0.75, 0)))


## Stone balustrades with ball-topped piers along the open roads (the
## approach to the Pantheon and the road back to the avenue).
func _balustrades() -> void:
	for span in [["approach", "portico"], ["exit", "return2"]]:
		var d0 := _nd(span[0], 6.0)
		var d1 := _nd(span[1], -6.0)
		for sd: float in [-1.0, 1.0]:
			var d := d0
			var k := 0
			while d < d1:
				var f := _frame(d)
				var nf := _frame(d + 3.0)
				var off := _width_at(d) * 0.5 + 2.6
				var a: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * sd * off
				var b: Vector3 = (nf[0] as Vector3) + (nf[2] as Vector3) * sd * (_width_at(d + 3.0) * 0.5 + 2.6)
				if _road_clear(a.x, a.z) > 1.2 and Vector2(a.x - C.x, a.z - C.y).length() > WALL_R + 3.0:
					var gy := _ground_at(a.x, a.z)
					_beam(Vector3(a.x, gy + 1.1, a.z), Vector3(b.x, _ground_at(b.x, b.z) + 1.1, b.z), 0.16, _marble_m, 4)
					_beam(Vector3(a.x, gy + 0.2, a.z), Vector3(b.x, _ground_at(b.x, b.z) + 0.2, b.z), 0.18, _marble_m, 4)
					for j in 4:
						var q := a.lerp(b, j / 4.0)
						_part(_cyl(0.11, 0.8, 0.15, 6), _marble_m, Transform3D(Basis.IDENTITY, Vector3(q.x, _ground_at(q.x, q.z) + 0.65, q.z)))
					if k % 4 == 0:
						_part(_box(Vector3(0.8, 1.5, 0.8)), _stone_m, Transform3D(Basis.IDENTITY, Vector3(a.x, gy + 0.75, a.z)))
						_part(_box(Vector3(0.95, 0.15, 0.95)), _marble_m, Transform3D(Basis.IDENTITY, Vector3(a.x, gy + 1.55, a.z)))
						_part(_sphere(0.36, 10), _marble_m, Transform3D(Basis.IDENTITY, Vector3(a.x, gy + 1.95, a.z)))
				d += 3.0
				k += 1


## Cypresses, topiary balls and white-flowering bushes by the roads.
func _gardens() -> void:
	var cyp := [_mat(Color(0.12, 0.3, 0.14), 0.9), _mat(Color(0.15, 0.34, 0.15), 0.9)]
	var bush := _mat(Color(0.2, 0.42, 0.18), 0.9)
	var bloom := _mat(Color(0.98, 0.97, 0.94), 0.7)
	var n := 0
	var m := 0
	for _tries in 9000:
		if n >= 280 and m >= 220:
			break
		var x := rng.randf_range(GRID_X0 + 20.0, GRID_X1 - 20.0)
		var z := rng.randf_range(GRID_Z0 + 20.0, GRID_Z1 - 20.0)
		var c := _road_clear(x, z)
		if c < 3.5 or c > 30.0:
			continue
		if Vector2(x - C.x, z - C.y).length() < WALL_R + 8.0 or (x > 150.0 and x < 250.0 and z > -30.0 and z < 130.0) or (x > 228.0 and z > 120.0):
			continue
		if x < -100.0 and absf(z) < 40.0:
			continue   # (the avenue: the shops are there)
		var gy := _ground_at(x, z)
		if n < 280 and rng.randf() < 0.55:
			var h := rng.randf_range(6.0, 12.0)
			_part(_sphere(1.0, 10), cyp[n % 2], Transform3D(Basis.from_scale(Vector3(h * 0.13, h * 0.5, h * 0.13)), Vector3(x, gy + h * 0.48, z)))
			n += 1
		elif m < 220:
			var r := rng.randf_range(0.9, 1.8)
			_part(_sphere(1.0, 10), bush, Transform3D(Basis.from_scale(Vector3(r, r * 0.8, r)), Vector3(x, gy + r * 0.55, z)))
			if m % 2 == 0:
				for _j in 7:
					var v := Vector3(rng.randfn(), absf(rng.randfn()) + 0.3, rng.randfn()).normalized()
					_part(_sphere(0.22, 6), bloom, Transform3D(Basis.IDENTITY, Vector3(x, gy + r * 0.55, z) + Vector3(v.x * r, v.y * r * 0.8, v.z * r)))
			m += 1


## The Pantheon: a colonnade round the drum (gaps where the roads pass), an
## entablature and balustrade on top, gold ribs on the blue dome and a
## gold ring round the oculus; inside, marble pilasters and gold bands.
func _pantheon_dress() -> void:
	var height := 46.0
	var cr := WALL_R + 5.0
	var col_h := 30.0
	var n := 40
	for i in n:
		var a := TAU * (i + 0.5) / n
		var p := Vector3(C.x + cos(a) * cr, GY, C.y + sin(a) * cr)
		var ok := true
		for y: float in [1.0, 5.0, 10.0]:
			if _clear3(Vector3(p.x, y, p.z)) < 3.0:
				ok = false
		if ok:
			_part(_cyl(1.3, col_h, 1.15, 16), _marble_m, Transform3D(Basis.IDENTITY, p + Vector3(0, col_h * 0.5, 0)))
			_part(_box(Vector3(3.0, 0.8, 3.0)), _marble_m, Transform3D(Basis.IDENTITY, p + Vector3(0, 0.4, 0)))
			_part(_box(Vector3(3.0, 1.0, 3.0)), _marble_m, Transform3D(Basis.IDENTITY, p + Vector3(0, col_h + 0.3, 0)))
		# The entablature runs all the way round (high over the roads).
		var b := Basis(Vector3.UP, -a + PI * 0.5)
		var seg := TAU * cr / n + 0.3
		_part(_box(Vector3(seg, 2.4, 4.0)), _stone_m, Transform3D(b, Vector3(p.x, GY + col_h + 2.0, p.z) - Vector3(cos(a), 0, sin(a)) * 1.5))
		_part(_box(Vector3(seg, 0.5, 4.6)), _marble_m, Transform3D(b, Vector3(p.x, GY + col_h + 3.4, p.z) - Vector3(cos(a), 0, sin(a)) * 1.5))
		# Balustrade on top.
		_part(_box(Vector3(seg, 0.25, 0.4)), _marble_m, Transform3D(b, Vector3(p.x, GY + col_h + 4.9, p.z)))
		for j in 3:
			var q := p.lerp(Vector3(C.x + cos(a + TAU / n) * cr, GY, C.y + sin(a + TAU / n) * cr), j / 3.0)
			_part(_cyl(0.13, 1.2, 0.18, 6), _marble_m, Transform3D(Basis.IDENTITY, Vector3(q.x, GY + col_h + 4.2, q.z)))
		if i % 5 == 0:
			_part(_sphere(0.5, 10), _marble_m, Transform3D(Basis.IDENTITY, Vector3(p.x, GY + col_h + 5.6, p.z)))
	# Gold ribs up the dome and a ring round the oculus.
	var lat_max := deg_to_rad(78.0)
	for i in 16:
		var a := TAU * i / 16.0
		var prev := Vector3.ZERO
		for j in 11:
			var l := lat_max * j / 10.0
			var q := Vector3(cos(a) * cos(l), sin(l) * 0.6, sin(a) * cos(l)) * (WALL_R + 0.35) + Vector3(C.x, height, C.y)
			if j > 0:
				_beam(prev, q, 0.35, _gold_m, 6)
			prev = q
	var top_r := WALL_R * cos(lat_max) + 0.4
	_part(_cyl(top_r + 1.0, 1.2, top_r + 1.0, 32), _gold_m, Transform3D(Basis.IDENTITY, Vector3(C.x, height + sin(lat_max) * WALL_R * 0.6 + 0.3, C.y)))
	# Inside: marble pilasters and gold bands round the drum.
	for i in 32:
		var a := TAU * (i + 0.25) / 32.0
		var p := Vector3(C.x + cos(a) * (WALL_R - 1.4), 0, C.y + sin(a) * (WALL_R - 1.4))
		var b := Basis(Vector3.UP, -a + PI * 0.5)
		var ok := true
		for y: float in [2.0, 8.0, 16.0, 26.0, 34.0]:
			if _clear3(Vector3(p.x, y, p.z)) < 1.5:
				ok = false
		if ok:
			_part(_box(Vector3(1.6, height - 1.0, 0.6)), _marble_m, Transform3D(b, p + Vector3(0, (height - 1.0) * 0.5, 0)))
			_part(_box(Vector3(2.0, 1.0, 0.8)), _gold_m, Transform3D(b, p + Vector3(0, height - 1.5, 0)))
	for y: float in [16.0, 45.0]:
		for i in 48:
			var a := TAU * (i + 0.5) / 48.0
			var p := Vector3(C.x + cos(a) * (WALL_R - 1.05), y, C.y + sin(a) * (WALL_R - 1.05))
			if _clear3(p) < 1.5:
				continue
			_part(_box(Vector3(TAU * WALL_R / 48.0 + 0.2, 0.5, 0.2)), _gold_m, Transform3D(Basis(Vector3.UP, -a + PI * 0.5), p))


## Granite on the shore and sailboats out on the Sound.
func _shore() -> void:
	var granite := ShaderMaterial.new()
	granite.shader = load("res://shaders/granite.gdshader")
	var rocks := [_boulder_mesh(8101), _boulder_mesh(8102), _chunk_mesh(8103)]
	var k := 0
	for _tries in 2000:
		if k >= 70:
			break
		var x := rng.randf_range(200.0, 340.0)
		var z := rng.randf_range(100.0, 440.0)
		var gy := _ground_at(x, z)
		if gy > 0.6 or gy < SEA_Y - 2.4 or _road_clear(x, z) < 4.0:
			continue
		if x > 270.0 and x < 345.0 and z > 160.0 and z < 240.0:
			continue   # (the piers)
		var s := rng.randf_range(2.0, 5.0)
		_part(rocks[k % rocks.size()], granite, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * 0.7, s)), Vector3(x, SEA_Y - s * 0.25, z)))
		k += 1
	var white := _mat(Color(0.97, 0.97, 0.95), 0.4)
	var navy := _mat(Color(0.1, 0.18, 0.38), 0.4)
	var sail := _mat(Color(0.98, 0.97, 0.94), 0.8)
	sail.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 12:
		var p := Vector3(rng.randf_range(330.0, 700.0), SEA_Y, rng.randf_range(160.0, 700.0))
		var b := Basis(Vector3.UP, rng.randf() * TAU)
		var l := rng.randf_range(7.0, 11.0)
		_part(_box(Vector3(2.4, 1.2, l)), white, Transform3D(b, p + Vector3(0, 0.4, 0)))
		_part(_box(Vector3(2.45, 0.25, l + 0.05)), navy, Transform3D(b, p + Vector3(0, 0.7, 0)))
		_part(_cyl(0.1, 11.0, 0.08, 6), white, Transform3D(Basis.IDENTITY, p + Vector3(0, 6.0, 0)))
		var tri := PrismMesh.new()
		tri.size = Vector3(0.05, 9.5, l * 0.55)
		tri.left_to_right = 0.0
		_part(tri, sail, Transform3D(b, p + Vector3(0, 6.2, 0) + b * Vector3(0, 0, l * 0.28)))
