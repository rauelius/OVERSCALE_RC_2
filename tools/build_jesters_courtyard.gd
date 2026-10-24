extends "res://tools/concept_kit.gd"
## Track: Jester's Courtyard 2001 (Meriden, CT), from the Connecticut track
## bible part 2. An ordinary fast-food parking lot → the abandoned arcade
## attached to it (black neon carpet, weaving between the cabinets, the
## jester statue) → the glass crossing over the giant ball pit → the
## service lot and the parked semi-trailer → up onto the enormous outdoor
## pinball machine (tilted playfield, flippers that fling you up the table
## if you time it, pop bumpers, rolling steel balls, the orbit) → the
## launch ramp → past the animatronic stage → back through the other half
## of the arcade → out the front for a short sprint to the line.
## Concept pass (M7c, Oct 9; design/concepts/jesters_courtyard.jpg): night,
## purple and warm. A red road with red-and-white barriers strung with
## bulbs, flame lamps, toy blocks with stars, star balls, a rocket ride and
## a giant claw machine out front, a castle round the animatronic stage,
## printed playfield art, netting round the ball pit, and inside the
## arcade hanging stars, pendant lamps, a disco ball, neon-trimmed
## cabinets and tall windows onto the night trees.
## Run: godot --headless --path . --script res://tools/build_jesters_courtyard.gd

const SLOPE := 0.08          # the playfield's tilt (rises toward -x)
const T_FRONT := -70.0       # table front edge (x)
const T_BACK := -258.0       # table back edge
const T_SOUTH := -162.0
const T_NORTH := -302.0
const T_BASE := 7.0          # playfield height at the front edge
const ARCADE := Rect2(-50, -112, 180, 98)    # x -50..130, z -112..-14
const ROOM := Rect2(22, -196, 86, 84)        # the ball pit room
const PIT := Rect2(28, -190, 74, 70)
const RESTAURANT := Rect2(-110, -62, 60, 48)
const DEV := Rect2(-150, -330, 320, 410)     # paved, built-up ground
var loops: Array = []   # [name, entry, heading, side] for each loop-de-loop
var _screens: Array = []
var _cab_n := 0
var _cabs: Array = []   # [kind, p, basis, size] for the concept pass's neon


func _ty(x: float) -> float:
	return T_BASE + (T_FRONT - x) * SLOPE


func _configure() -> void:
	OUT = "res://scenes/tracks/jesters_courtyard.tscn"
	TRACK_ID = "jesters_courtyard"
	TRACK_NAME = "Jester's Courtyard 2001"
	MUSIC = "jester"
	KILL_HEIGHT = -7.0
	GRID_X0 = -330.0
	GRID_Z0 = -380.0
	GRID_X1 = 240.0
	GRID_Z1 = 160.0
	TERRAIN_SURFACE = "asphalt"
	TERRAIN_PARAMS = {"volcano": Vector2(9999, 9999), "lake": Vector3(9999, 9999, 1),
		"gravel_zone": Vector4(DEV.position.x, DEV.position.y, DEV.end.x, DEV.end.y),
		"gravel": Color(0.2, 0.2, 0.21)}
	SKY = {"top": Color(0.4, 0.55, 0.78), "horizon": Color(0.85, 0.8, 0.75), "ground": Color(0.3, 0.3, 0.28)}
	SUN = {"color": Color(1.0, 0.9, 0.78), "energy": 1.1, "rot": Vector3(-35, 210, 0)}
	LOOK = {"sky": "qwantani_moonrise_puresky", "sky_energy": 0.16, "sun_energy": 0.7, "ambient": 0.9, "warmth": 0.0,
		"haze": 0.0012, "nature": true, "saturation": 1.2, "asphalt": Color(1.0, 0.3, 0.24), "asphalt_gain": 90.0,
		"barrier_b": Color(0.85, 0.1, 0.12)}
	FOG = {"color": Color(0.16, 0.1, 0.3), "density": 0.0012}
	CHECKPOINTS = ["start", "arcade", "jester", "backlot", "table_in", "orbit", "channel", "stage", "return"]
	PADS = [["trailer", 20.0, 0.0], ["orbit_out", 14.0, 0.0], ["land", 2.0, 0.0], ["return", 6.0, 0.0]]
	ITEM_ROWS = [[0, 1, 0.5], [3, 4, 0.2], [5, 6, 0.55], [8, 0, 0.5]]
	AMBIENCE_SPOTS = [["Lot", Vector3(40, 0, 30)], ["BackLot", Vector3(0, 0, -235)]]
	WIND_DB = -24.0
	ROAD_SIDE_COLOR = Color(0.55, 0.55, 0.58)


# ---------------------------------------------------------------- route
func _route() -> void:
	# Sector 1: the restaurant parking lot. Broad, cracked, ordinary.
	_pt(0, 0, 12, 18, 0, "lot_in", 0, 1, 0)
	_pt(22, 0, 24, 22, 0, "", 0, 1, 0)
	_pt(45, 0, 28, 24, 0, "start", 0, 1, 0)
	_pt(75, 0, 28, 24, 0, "", 0, 1, 0)
	_pt(98, 0, 20, 20, 0, "turn", 0, 1, 3)
	_pt(108, 0, 0, 14, 0, "approach", 0, 1, 3)
	# Sector 2: the arcade's side entrance, then weaving between cabinets.
	# (Oct 11, Rauel: the arcade and the ball pit crossing were "a bit
	# tight": both arcade passes and the glass are about 3 m wider.)
	_pt(106, 0, -18, 14, 23, "arcade_door", 0, 1, 3)
	_pt(100, 0, -38, 14.5, 23, "arcade", 0, 1, 3)
	_pt(82, 0, -52, 14.5, 23, "", 0, 1, 3)
	_pt(100, 0, -68, 14.5, 23, "dance", 0, 1, 3)
	_pt(85, 0, -86, 14, 23, "", 0, 1, 3)
	_pt(68, 0, -98, 13, 23, "jester", 0, 1, 3)
	# Sector 3: the glass crossing over the ball pit (glass built separately).
	_pt(65, 0, -114, 11, 13, "glass_a", 1, 0, 0)
	_pt(55, 0, -135, 10.5, 13, "", 1, 0, 0)
	_pt(70, 0, -158, 10.5, 13, "ballpit", 1, 0, 0)
	_pt(58, 0, -180, 10.5, 13, "", 1, 0, 0)
	_pt(65, 0, -200, 11.5, 0, "glass_b", 0, 1, 3)
	# Sector 4: the back lot, the parked semi-trailer splitting the line.
	_pt(60, 0, -222, 16, 0, "backlot", 0, 1, 3)
	_pt(35, 0, -237, 24, 0, "", 0, 1, 3)
	_pt(5, 0, -241, 30, 0, "trailer", 0, 1, 3)
	_pt(-25, 0, -240, 24, 0, "", 0, 1, 3)
	_pt(-48, 3.2, -236, 20, 0, "table_ramp", 0, 1, 3)
	# Sector 5: the giant pinball machine. Up the table past the flippers
	# and the bumpers, round the orbit at the top, back down across the
	# ball channels to the launch ramp.
	_pt(-74, _ty(-74), -232, 20, 22, "table_in", 0, 0, 3)
	_pt(-96, _ty(-96), -232, 20, 22, "flippers", 0, 0, 3)
	_pt(-122, _ty(-122), -248, 16, 22, "", 0, 0, 3)
	_pt(-150, _ty(-150), -262, 22, 22, "bumpers", 0, 0, 3)
	_pt(-182, _ty(-182), -272, 16, 22, "bumpers_out", 0, 0, 3)
	_pt(-214, _ty(-214), -276, 14, 22, "", 0, 0, 3)
	_pt(-238, _ty(-238), -260, 14, 22, "orbit", 0, 0, 3)
	_pt(-245, _ty(-245), -230, 14, 22, "", 0, 0, 3)
	_pt(-233, _ty(-233), -201, 14, 22, "orbit_out", 0, 0, 3)
	_pt(-205, _ty(-205), -188, 14, 22, "", 0, 0, 3)
	_pt(-172, _ty(-172), -184, 16, 22, "channel", 0, 0, 3)
	_pt(-140, _ty(-140), -186, 14, 22, "", 0, 0, 3)
	_pt(-118, _ty(-118), -182, 13, 22, "ramp_foot", 0, 0, 3)
	# Loop 1: up, round and over the top of the table.
	_pt(-112, _ty(-112), -182, 11, 22, "loop1_in", 0, 0, 3)
	var e1 := Vector3(-106, _ty(-106), -182)
	var x1 := _loop_points(e1, Vector3(1, 0, 0), Vector3(0, 0, 1), 8.0, 12.0, 9.0, 22, "loop1")
	loops.append(["Loop1", e1, Vector3(1, 0, 0), Vector3(0, 0, 1), (_ty(-106) - _ty(-112)) / 6.0, (_ty(-96) - _ty(-106)) / 10.0])
	_pt(x1.x, x1.y, x1.z, 11, 22, "", 0, 0, 3)
	_pt(-96, _ty(-96), -170, 12, 22, "", 0, 0, 3)
	_pt(-84, _ty(-84), -171, 12, 22, "", 0, 0, 3)
	_pt(-70, _ty(-70), -172, 13, 22, "table_edge", 0, 0, 3)
	# Down the ramp off the front of the table and round into loop 2.
	# (Oct 11, Rauel: this turn after the first loop was "a bit too tight".
	# It was an ~8 m radius; now a 13 m quarter circle, 14 wide, down the
	# same drop.)
	_pt(-64.5, 4.6, -169.3, 14, 0, "", 0, 0, 3)
	_pt(-59.7, 2.0, -164.5, 14, 0, "", 0, 1, 3)
	_pt(-58, 0.4, -158, 13, 0, "land", 0, 1, 3)
	_pt(-58, 0.4, -154, 11, 0, "loop2_in", 0, 1, 3)
	var e2 := Vector3(-58, 0.4, -148)
	var x2 := _loop_points(e2, Vector3(0, 0, 1), Vector3(-1, 0, 0), 8.0, 12.0, 9.0, 0, "loop2")
	loops.append(["Loop2", e2, Vector3(0, 0, 1), Vector3(-1, 0, 0), 0.0, 0.0])
	_pt(x2.x, x2.y, x2.z, 11, 0, "", 0, 1, 3)
	# Across the table board (a strip of lit playfield) past the
	# animatronic stage, right into loop 3.
	_pt(-70, 0.4, -139, 12, 0, "", 0, 1, 3)
	_pt(-62, 0.4, -131, 12, 22, "board", 0, 1, 3)
	_pt(-46, 0.4, -130, 12, 22, "", 0, 1, 3)
	_pt(-34, 0.4, -130, 12, 22, "stage", 0, 1, 3)
	_pt(-22, 0.4, -130, 12, 22, "", 0, 1, 3)
	_pt(-16, 0.4, -130, 11, 22, "loop3_in", 0, 1, 3)
	var e3 := Vector3(-10, 0.4, -130)
	var x3 := _loop_points(e3, Vector3(1, 0, 0), Vector3(0, 0, 1), 8.0, 12.0, 9.0, 22, "loop3")
	loops.append(["Loop3", e3, Vector3(1, 0, 0), Vector3(0, 0, 1), 0.0, -0.2 / Vector2(3.0, 2.0).length()])
	_pt(x3.x, x3.y, x3.z, 11, 0, "", 0, 1, 3)
	_pt(1, 0.2, -116, 12, 0, "", 0, 1, 3)
	_pt(10, 0, -110, 13.5, 23, "svc_door", 0, 1, 3)
	# Sector 7: back through the other half of the arcade, faster.
	_pt(3, 0, -88, 14.5, 23, "return", 0, 1, 3)
	_pt(11, 0, -62, 14.5, 23, "", 0, 1, 3)
	_pt(-3, 0, -38, 14.5, 23, "", 0, 1, 3)
	_pt(-5, 0, -16, 15, 0, "front_exit", 0, 1, 3)
	_close()


# ---------------------------------------------------------------- ground
func _rect_dist(x: float, z: float, r: Rect2) -> float:
	var dx := maxf(maxf(r.position.x - x, x - r.end.x), 0.0)
	var dz := maxf(maxf(r.position.y - z, z - r.end.y), 0.0)
	return Vector2(dx, dz).length()

func _base_height(x: float, z: float) -> float:
	return 0.6 + _noise(x, z) * 1.5

func _ground_post(x: float, z: float, h: float, _dmin: float, _nearest: Dictionary) -> float:
	# Everything built-up is flat paving, flush with the open-edged roads.
	var dev := _rect_dist(x, z, DEV)
	h = lerpf(-0.15, h, smoothstep(0.0, 30.0, dev))
	if PIT.has_point(Vector2(x, z)):
		h = -8.0
	return h

func _edge_y(_x: float, _z: float) -> float:
	return 0.5


# ---------------------------------------------------------------- features
func _features() -> void:
	_root.set_meta("headlights", true)
	_lot()
	_restaurant()
	_arcade_shell()
	_arcade_cabinets()
	_arcade_landmarks()
	_ball_pit()
	_back_lot()
	_table()
	_table_hazards()
	_stage()
	_surroundings()
	_concept()
	_rgs_cars_flush(_group("ParkedModels"))   # (Oct 24: Rgsdev parked cars)


func _paint() -> StandardMaterial3D:
	return _mat(Color(0.9, 0.9, 0.85), 0.8)


# ---- Sector 1: the parking lot
func _lot() -> void:
	var g := _group("Lot")
	var paint := _paint()
	# Faded parking stalls in rows where the road isn't.
	var stripes: Array = []
	var cars := 0
	for row in 5:
		var z := 48.0 - row * 13.0
		for k in 30:
			var x := -125.0 + k * 4.2
			if _road_clear(x, z) < 3.0 or RESTAURANT.grow(3.0).has_point(Vector2(x, z)) or z < -12.0:
				continue
			stripes.append(Transform3D(Basis.from_scale(Vector3(0.15, 0.02, 5.0)), Vector3(x, -0.13, z)))
			if rng.randf() < 0.35 and _road_clear(x + 2.1, z) > 3.5:
				_parked_car(Vector3(x + 2.1, 0, z), PI * 0.5 * (1.0 if row % 2 else -1.0) + PI * 0.5, g, cars)
				cars += 1
	_scatter("Stalls", _box(Vector3.ONE), paint, stripes, [], g, false)
	# Lamp posts, landscaped islands, trash cans.
	var lamp_mat := _mat(Color(0.3, 0.3, 0.32), 0.5, 0.5)
	var n := 0
	for spot in [Vector2(-30, 40), Vector2(10, 52), Vector2(70, 52), Vector2(125, 40), Vector2(130, 0), Vector2(-40, 0), Vector2(60, 5), Vector2(-120, 10)]:
		if _road_clear(spot.x, spot.y) < 4.0:
			continue
		var p := Vector3(spot.x, 0, spot.y)
		_solid_cyl("LampPost%d" % n, 0.35, 12.0, p + Vector3(0, 6, 0), lamp_mat, g)
		_own(_mi("LampHead%d" % n, _box(Vector3(2.4, 0.4, 1.0)), _mat(Color(1.0, 0.95, 0.8), 0.3, 0.0, 1.5), Transform3D(Basis.IDENTITY, p + Vector3(0, 12, 0))), g)
		n += 1
	for spot in [Vector2(40, 52), Vector2(-60, 40), Vector2(95, 50), Vector2(55, 2)]:
		if _road_clear(spot.x, spot.y) < 6.0:
			continue
		var p := Vector3(spot.x, 0, spot.y)
		_solid_box("Island%d" % n, Vector3(14, 0.4, 5), Transform3D(Basis.IDENTITY, p + Vector3(0, 0.05, 0)), _mat(Color(0.7, 0.68, 0.62)), g)
		_own(_mi("IslandGrass%d" % n, _box(Vector3(13, 0.2, 4)), _mat(Color(0.3, 0.45, 0.2)), Transform3D(Basis.IDENTITY, p + Vector3(0, 0.3, 0))), g)
		for s in 3:
			_own(_mi("Shrub%d_%d" % [n, s], _sphere(1.2, 8), _mat(Color(0.2, 0.38, 0.16)), Transform3D(Basis.IDENTITY, p + Vector3(-4.5 + s * 4.5, 1.2, 0))), g)
		n += 1
	for k in 6:
		var d := _nd("start", -30.0 + k * 22.0)
		var s := -1.0 if k % 2 == 0 else 1.0
		_prop("can", _xform_on(d, s * (_width_at(d) * 0.5 + 2.5), 0.0).origin, Vector3(0.9, 1.4, 0.9), Color(0.25, 0.3, 0.25), g)
	# Landscaped planters fill the corners between the railed approach and
	# the arcade's facade, so nobody can get pinned in them.
	var d_door := _nd("approach")
	while (_frame(d_door)[0] as Vector3).z > ARCADE.end.y - 0.4:
		d_door += 0.5
	d_door += 3.0   # the edge pieces come every 3 units: run on into the wall
	var planter := _mat(Color(0.62, 0.6, 0.55))
	for side: float in [-1.0, 1.0]:
		_edge_walls("Planter%s" % ("L" if side < 0 else "R"), _nd("turn", -6.0), d_door, side, 0.9, planter, g, 0.5, 9.0, 0.5)
	# Delivery markings and arrows on the paving.
	var yellow := _mat(Color(0.95, 0.8, 0.2), 0.8)
	for k in 5:
		_own(_mi("Hatch%d" % k, _box(Vector3(0.4, 0.02, 8.0)), yellow, Transform3D(Basis(Vector3.UP, 0.7), Vector3(118.0 + k * 2.5, -0.12, 30))), g)
	# The start banner.
	var sf := _frame(_nd("start"))
	_own(_mi("StartBanner", _box(Vector3(28, 2.0, 0.3)), _mat(Color(0.15, 0.08, 0.2)), Transform3D(Basis.looking_at(sf[1], Vector3.UP), (sf[0] as Vector3) + Vector3(0, 8, 0))), g)
	_label("JESTER'S COURTYARD", (sf[0] as Vector3) + Vector3(0, 8, 0) - (sf[1] as Vector3) * 0.2, -(sf[1] as Vector3), 100, Color(1, 0.75, 0.2), g)
	for s: float in [-1.0, 1.0]:
		_own(_mi("BannerPole", _cyl(0.35, 9.0), lamp_mat, Transform3D(Basis.IDENTITY, (sf[0] as Vector3) + (sf[2] as Vector3) * s * 14.0 + Vector3(0, 4.5, 0))), g)


func _parked_car(p: Vector3, yaw: float, parent: Node, i: int) -> void:
	var col: Color = [Color(0.7, 0.1, 0.1), Color(0.2, 0.3, 0.6), Color(0.85, 0.85, 0.82), Color(0.15, 0.15, 0.16), Color(0.55, 0.55, 0.58), Color(0.3, 0.45, 0.3)][i % 6]
	# (Oct 24: Rgsdev's models over the old solid boxes.)
	_solid_box("ParkedCar%d" % i, Vector3(2.2, 1.3, 4.6), Transform3D(Basis(Vector3.UP, yaw), p + Vector3(0, 0.75, 0)), null, parent).get_node("Mesh").free()
	_rgs_car("ParkedCar%d" % i, p, yaw, i, Vector3(2.2, 1.65, 4.6), col, parent)


# ---- the restaurant
func _restaurant() -> void:
	var g := _group("Restaurant")
	var r := RESTAURANT
	var c := Vector3(r.get_center().x, 0, r.get_center().y)
	_solid_box("Building", Vector3(r.size.x, 9, r.size.y), Transform3D(Basis.IDENTITY, c + Vector3(0, 4.5, 0)), _mat(Color(0.85, 0.78, 0.62)), g)
	_own(_mi("RoofBand", _box(Vector3(r.size.x + 1.0, 2.0, r.size.y + 1.0)), _mat(Color(0.75, 0.15, 0.12)), Transform3D(Basis.IDENTITY, c + Vector3(0, 9.5, 0))), g)
	for k in 6:
		_own(_mi("Window%d" % k, _box(Vector3(7.0, 4.0, 0.2)), _mat(Color(1.0, 0.85, 0.6), 0.1, 0.3, 1.6), Transform3D(Basis.IDENTITY, Vector3(r.position.x + 6.0 + k * 9.0, 3.2, r.end.y + 0.1))), g)
	_label("BURGERS · FRIES · SHAKES", Vector3(c.x, 7.5, r.end.y + 0.6), Vector3(0, 0, 1), 110, Color(1, 0.9, 0.6), g)
	# The drive-thru lane on the west side: menu board, speaker post, window.
	_own(_mi("DriveThruWindow", _box(Vector3(0.2, 2.5, 4)), _mat(Color(0.7, 0.8, 0.85), 0.1, 0.3, 0.5), Transform3D(Basis.IDENTITY, Vector3(r.position.x - 0.1, 2.5, c.z))), g)
	_solid_box("MenuBoard", Vector3(0.6, 4, 6), Transform3D(Basis.IDENTITY, Vector3(r.position.x - 12, 2.5, r.position.y - 4)), _mat(Color(0.15, 0.12, 0.1)), g)
	_own(_mi("MenuGlow", _box(Vector3(0.1, 3.0, 5.4)), _mat(Color(1.0, 0.85, 0.5), 0.5, 0.0, 1.2), Transform3D(Basis.IDENTITY, Vector3(r.position.x - 11.6, 2.8, r.position.y - 4))), g)
	_solid_cyl("Speaker", 0.4, 1.6, Vector3(r.position.x - 12, 0.8, r.position.y + 6), _mat(Color(0.3, 0.3, 0.3)), g)
	var yellow := _mat(Color(0.95, 0.8, 0.2))
	for k in 8:
		_own(_mi("LaneArrow%d" % k, _box(Vector3(0.3, 0.02, 3.0)), yellow, Transform3D(Basis.IDENTITY, Vector3(r.position.x - 6, -0.12, r.position.y - 6 + k * 8))), g)
	# The tall pole sign out front: the primary landmark from the lot.
	var sp := Vector3(-55, 0, 22)
	_solid_cyl("SignPole", 0.8, 22.0, sp + Vector3(0, 11, 0), _mat(Color(0.5, 0.5, 0.52), 0.4, 0.5), g)
	_own(_mi("SignBox", _box(Vector3(14, 6, 1.4)), _mat(Color(0.75, 0.15, 0.12)), Transform3D(Basis.IDENTITY, sp + Vector3(0, 22, 0))), g)
	_label("JESTER'S", sp + Vector3(0, 22.6, 0.8), Vector3(0, 0, 1), 220, Color(1, 0.85, 0.3), g)
	_label("BURGERS", sp + Vector3(0, 20.6, 0.8), Vector3(0, 0, 1), 110, Color(1, 1, 0.9), g)
	_jester_hat(sp + Vector3(0, 26.5, 0), 2.2, g)


## A three-pointed jester's hat with bells (the brand's logo).
func _jester_hat(p: Vector3, s: float, parent: Node) -> void:
	var cols := [Color(0.7, 0.1, 0.5), Color(0.95, 0.75, 0.15), Color(0.2, 0.6, 0.8)]
	for k in 3:
		var a := -0.7 + k * 0.7
		var cone := _mi("HatPoint%d" % k, _cyl(0.9 * s, 3.0 * s, 0.0, 8), _mat(cols[k]), Transform3D(Basis(Vector3.FORWARD, a), p + Vector3(sin(a) * 1.6 * s, cos(a) * 1.2 * s, 0)))
		_own(cone, parent)
		_own(_mi("Bell%d" % k, _sphere(0.4 * s, 8), _mat(Color(1.0, 0.85, 0.3), 0.3, 0.6), Transform3D(Basis.IDENTITY, p + Vector3(sin(a) * 3.0 * s, cos(a) * 2.6 * s, 0))), parent)
	_own(_mi("HatBand", _cyl(1.1 * s, 0.6 * s), _mat(cols[0]), Transform3D(Basis.IDENTITY, p)), parent)


# ---- Sector 2: the arcade
func _arcade_shell() -> void:
	var g := _group("ArcadeShell")
	var a := ARCADE
	var h := 10.0
	var old := _mat(Color(0.42, 0.3, 0.45), 0.95)    # faded purple paint
	var brick := _mat(Color(0.45, 0.32, 0.28), 0.95)
	# South facade, with the side entrance (east) and the front doors.
	_wall_x("Facade", a.end.y, a.position.x, a.end.x, [_door_gap("front_exit", "lot_in", a.end.y), _door_gap("approach", "arcade_door", a.end.y)], h, old, g)
	# North wall: the service door (west half) and the ball-pit doorway.
	_wall_x("NorthWall", a.position.y, a.position.x, a.end.x, [_door_gap("stage", "svc_door", a.position.y), _door_gap("jester", "glass_a", a.position.y)], h, brick, g)
	_solid_box("EastWall", Vector3(1.2, h, a.size.y), Transform3D(Basis.IDENTITY, Vector3(a.end.x, h * 0.5, a.get_center().y)), brick, g)
	_solid_box("WestWall", Vector3(1.2, h, a.size.y), Transform3D(Basis.IDENTITY, Vector3(a.position.x, h * 0.5, a.get_center().y)), brick, g)
	_own(_mi("Roof", _box(Vector3(a.size.x + 2, 0.8, a.size.y + 2)), _mat(Color(0.18, 0.17, 0.19)), Transform3D(Basis.IDENTITY, Vector3(a.get_center().x, h + 0.4, a.get_center().y))), g)
	# Over the doors: lintels, faded signs, a flickering "ARCADE" arrow.
	for spec in [[-5.0, 16.0], [106.0, 16.0]]:
		_own(_mi("Lintel", _box(Vector3(spec[1], h - 6.5, 1.2)), old, Transform3D(Basis.IDENTITY, Vector3(spec[0], 6.5 + (h - 6.5) * 0.5, a.end.y))), g)
	_label("JESTER'S COURTYARD", Vector3(45, 8.4, a.end.y + 0.8), Vector3(0, 0, 1), 170, Color(0.85, 0.55, 0.75), g)
	_label("FAMILY FUN CENTER · EST. 2001", Vector3(45, 6.2, a.end.y + 0.8), Vector3(0, 0, 1), 70, Color(0.75, 0.7, 0.6), g)
	var arrow := _label("ARCADE ▸", Vector3(106, 7.6, a.end.y + 0.9), Vector3(0, 0, 1), 110, Color(0.3, 1.0, 0.95), g)
	_flicker(arrow, 1, 0.35, 3)
	_jester_hat(Vector3(45, h + 3.0, a.end.y), 1.6, g)
	# Boarded-up windows on the facade.
	var board := _mat(Color(0.5, 0.4, 0.28), 0.95)
	for x in [-35.0, -22.0, 20.0, 34.0, 62.0, 76.0, 124.0]:
		_own(_mi("Boards", _box(Vector3(7, 3.5, 0.3)), board, Transform3D(Basis(Vector3.FORWARD, rng.randf_range(-0.06, 0.06)), Vector3(x, 3.5, a.end.y + 0.7))), g)
	# Inside: dark carpet floor, exposed ducts, a few dead tubes.
	_own(_mi("Floor", _box(Vector3(a.size.x - 1, 0.1, a.size.y - 1)), _mat(Color(0.05, 0.04, 0.06), 1.0), Transform3D(Basis.IDENTITY, Vector3(a.get_center().x, -0.13, a.get_center().y))), g)
	var duct := _mat(Color(0.5, 0.5, 0.52), 0.4, 0.6)
	for z in [-30.0, -60.0, -90.0]:
		_own(_mi("Duct", _cyl(1.2, a.size.x - 4.0, -1.0, 10), duct, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(a.get_center().x, h - 1.5, z))), g)
	# The partition between the two halves: a long prize counter with glass
	# cases, low enough to see the other half across it.
	var counter := _mat(Color(0.55, 0.15, 0.4), 0.6)
	for k in 7:
		var z := -26.0 - k * 11.5
		var x := 36.0 + sin(k * 1.3) * 2.0
		if _road_clear(x, z) < 3.0:
			continue
		_solid_box("PrizeCounter%d" % k, Vector3(3.0, 2.4, 10.0), Transform3D(Basis.IDENTITY, Vector3(x, 1.2, z)), counter, g)
		_own(_mi("PrizeCase%d" % k, _box(Vector3(2.8, 1.2, 9.6)), _mat(Color(0.8, 0.9, 1.0, 0.3), 0.05), Transform3D(Basis.IDENTITY, Vector3(x, 3.0, z))), g)
		for p in 5:
			_own(_mi("Prize%d_%d" % [k, p], _sphere(0.5, 6), _mat(FUN[(k + p) % FUN.size()]), Transform3D(Basis.IDENTITY, Vector3(x, 2.9, z - 3.6 + p * 1.8))), g)
	_label("PRIZES", Vector3(36, 5.5, -60), Vector3(1, 0, 0), 80, Color(1, 0.8, 0.3), g)
	_label("PRIZES", Vector3(36, 5.5, -60), Vector3(-1, 0, 0), 80, Color(1, 0.8, 0.3), g)
	# Neon lights along both passes; it's dark in here.
	var neon := [Color(1.0, 0.25, 0.75), Color(0.2, 0.9, 1.0), Color(0.6, 0.3, 1.0), Color(1.0, 0.8, 0.2)]
	var k2 := 0
	for span in [["arcade_door", "glass_a"], ["svc_door", "front_exit"]]:
		var d := _nd(span[0], 4.0)
		while d < _nd(span[1]) - 2.0:
			_light("Neon%d" % k2, _xform_on(d, 0.0, 7.0).origin, neon[k2 % neon.size()], 1.7, 17.0, g)
			d += 13.0
			k2 += 1
	var zone := Area3D.new()
	zone.name = "ArcadeDark"
	zone.set_script(load("res://scripts/dark_zone.gd"))
	zone.set("size", Vector3(a.size.x - 2, 10, a.size.y - 2))
	zone.set("ambient", 0.14)
	zone.set("sun", 0.04)
	zone.position = Vector3(a.get_center().x, 4.5, a.get_center().y)
	_own(zone, g)
	_audio_zone("Arcade", Vector3(a.get_center().x, 4, a.get_center().y), Vector3(a.size.x, 10, a.size.y), ["hush"], g)
	for spot in [Vector3(95, 3, -50), Vector3(80, 3, -90), Vector3(5, 3, -75), Vector3(0, 3, -35)]:
		_loop_at("ArcadeBleeps", "res://assets/sfx/arcade_loop.wav", spot, -8.0, 9.0, g)
	_loop_at("TubeBuzz", "res://assets/sfx/buzz_loop.wav", Vector3(60, 8, -60), -12.0, 8.0, g)


## Where the main road crosses the line z between two route points: a door
## gap [x0, x1] just inside the road's edges, so the wall ends meet the
## barriers (no wedge between a rail and a door post).
func _door_gap(a_name: String, b_name: String, z: float, extra := 0.0) -> Array:
	var d0 := _nd(a_name)
	var d1 := _nd(b_name)
	if d1 < d0:
		d1 = road_len
	var best := d0
	var bz := INF
	var d := d0
	while d <= d1:
		var dz := absf((_frame(d)[0] as Vector3).z - z)
		if dz < bz:
			bz = dz
			best = d
		d += 0.25
	var f := _frame(best)
	var p: Vector3 = f[0]
	var r: Vector3 = f[2]
	var half := _width_at(best) * 0.5 / maxf(absf(r.x), 0.3)
	return [p.x - half + 0.25 - extra, p.x + half - 0.25 + extra]


## A wall along x at a fixed z, with door gaps [[x0, x1], ...].
func _wall_x(node_name: String, z: float, x0: float, x1: float, gaps: Array, h: float, mat: Material, parent: Node) -> void:
	var cuts: Array = [x0]
	for gp in gaps:
		cuts.append(gp[0])
		cuts.append(gp[1])
	cuts.append(x1)
	for i in range(0, cuts.size(), 2):
		var a: float = cuts[i]
		var b: float = cuts[i + 1]
		if b - a < 0.5:
			continue
		_solid_box("%s%d" % [node_name, i / 2], Vector3(b - a, h, 1.2), Transform3D(Basis.IDENTITY, Vector3((a + b) * 0.5, h * 0.5, z)), mat, parent)


func _flicker(n: Node3D, from_lap: int, amount: float, seed_i: int) -> void:
	var holder := Node3D.new()
	holder.name = "Flicker%d" % seed_i
	holder.set_script(load("res://scripts/lap_glow.gd"))
	holder.set("from_lap", from_lap)
	holder.set("flicker", amount)
	holder.set("seed_val", seed_i)
	var parent := n.get_parent()
	parent.remove_child(n)
	n.owner = null
	holder.add_child(n)
	_own(holder, parent)


func _loop_at(node_name: String, file: String, pos: Vector3, db: float, unit: float, parent: Node, script := "") -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.name = node_name
	p.stream = load(file)
	p.bus = "Ambience"
	p.volume_db = db
	p.unit_size = unit
	p.max_distance = unit * 6.0
	p.autoplay = true
	p.position = pos
	if script != "":
		p.set_script(load(script))
	_own(p, parent)
	return p


## Cabinets line both edges of both arcade passes, facing the road.
func _arcade_cabinets() -> void:
	var g := _group("Cabinets")
	var mats := [Color(0.1, 0.9, 1.0), Color(1.0, 0.3, 0.8), Color(0.4, 1.0, 0.3), Color(1.0, 0.8, 0.2), Color(0.6, 0.4, 1.0), Color(1.0, 0.4, 0.2)]
	for c in mats:
		_screens.append(_mat(c, 0.4, 0.0, 2.2))
	var kinds := ["upright", "upright", "racer", "upright", "pinball", "upright", "ticket", "upright", "claw"]
	for span in [["arcade_door", "glass_a", 5.0, 3.0], ["svc_door", "front_exit", 4.0, 4.0]]:
		var d0 := _nd(span[0], float(span[2]))
		var d1 := _nd(span[1], -float(span[3]))
		for side: float in [-1.0, 1.0]:
			var d := d0
			while d < d1:
				var kind: String = kinds[_cab_n % kinds.size()]
				var size := _cab_size(kind)
				var f := _frame(d)
				var edge := _width_at(d) * 0.5
				var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * side * (edge + 0.35 + size.z * 0.5)
				p.y = 0.0
				var face := -(f[2] as Vector3) * side
				face.y = 0.0
				var basis := Basis.looking_at(face.normalized(), Vector3.UP)
				if _cab_ok(p, basis, size):
					_cabinet(kind, p, basis, g)
				d += size.x + 0.5
				_cab_n += 1


func _cab_size(kind: String) -> Vector3:
	match kind:
		"racer":
			return Vector3(2.8, 2.6, 3.2)
		"pinball":
			return Vector3(1.6, 2.9, 3.2)
		"ticket":
			return Vector3(1.4, 3.0, 1.2)
		"claw":
			return Vector3(2.8, 3.9, 2.8)
	return Vector3(2.1, 3.4, 1.9)


## Inside the arcade, clear of every road (all four corners), clear of the
## prize counter.
func _cab_ok(p: Vector3, basis: Basis, size: Vector3) -> bool:
	if not ARCADE.grow(-1.5).has_point(Vector2(p.x, p.z)):
		return false
	if absf(p.x - 36.0) < 4.0:
		return false
	for cx: float in [-0.5, 0.5]:
		for cz: float in [-0.5, 0.5]:
			var c := p + basis * Vector3(cx * size.x, 0, cz * size.z)
			if _road_clear(c.x, c.z) < 0.15:
				return false
	return true


func _cabinet(kind: String, p: Vector3, basis: Basis, parent: Node) -> void:
	var size := _cab_size(kind)
	_cabs.append([kind, p, basis, size])
	var i := _cab_n
	var body_col: Color = [Color(0.1, 0.1, 0.12), Color(0.35, 0.08, 0.1), Color(0.08, 0.12, 0.3), Color(0.25, 0.25, 0.27)][i % 4]
	var body_mat := _mat(body_col, 0.6)
	var sb: StaticBody3D
	if kind == "claw":
		sb = _solid_box("Claw%d" % i, Vector3(size.x, 1.6, size.z), Transform3D(basis, p + Vector3(0, 0.8, 0)), body_mat, parent)
		var glass := _mat(Color(0.8, 0.9, 1.0, 0.25), 0.05)
		_own(_mi("ClawGlass%d" % i, _box(Vector3(size.x - 0.2, 2.1, size.z - 0.2)), glass, Transform3D(basis, p + Vector3(0, 2.65, 0))), parent)
		_own(_mi("ClawTop%d" % i, _box(Vector3(size.x, 0.3, size.z)), _mat(Color(1.0, 0.85, 0.2), 0.5, 0.0, 1.0), Transform3D(basis, p + Vector3(0, 3.8, 0))), parent)
		for k in 6:
			_own(_mi("Plush%d_%d" % [i, k], _sphere(0.45, 6), _mat(FUN[(i + k) % FUN.size()]), Transform3D(basis, p + basis * Vector3(-0.8 + (k % 3) * 0.8, 1.9 + (k / 3) * 0.5, -0.4 + (k / 3) * 0.6))), parent)
		_own(_mi("Claw%d" % i, _cyl(0.15, 0.8, 0.4, 6), _mat(Color(0.8, 0.8, 0.85), 0.3, 0.8), Transform3D(basis, p + Vector3(0, 3.2, 0))), parent)
		return
	if kind == "pinball":
		sb = _solid_box("Pinball%d" % i, Vector3(size.x, 1.3, size.z), Transform3D(basis, p + Vector3(0, 0.65, 0)), body_mat, parent)
		_own(_mi("Backbox%d" % i, _box(Vector3(size.x, 1.6, 0.4)), body_mat, Transform3D(basis, p + basis * Vector3(0, 2.1, size.z * 0.5 - 0.2))), parent)
		_screen(p + basis * Vector3(0, 1.32, 0), Basis(basis.x, basis.z, -basis.y), Vector2(size.x - 0.3, size.z - 0.4), i, parent)
		_screen(p + basis * Vector3(0, 2.1, size.z * 0.5 - 0.42), basis, Vector2(size.x - 0.3, 1.3), i + 1, parent)
		return
	sb = _solid_box("Cab%d" % i, size, Transform3D(basis, p + Vector3(0, size.y * 0.5, 0)), body_mat, parent)
	# Marquee on top, screen on the front.
	_own(_mi("Marquee%d" % i, _box(Vector3(size.x, 0.6, 0.3)), _screens[(i + 2) % _screens.size()] if i % 3 else _mat(Color(0.2, 0.2, 0.22)), Transform3D(basis, p + basis * Vector3(0, size.y - 0.3, -size.z * 0.5 - 0.05))), parent)
	var sh := 1.2 if kind == "racer" else 1.4
	_screen(p + basis * Vector3(0, size.y - 1.5, -size.z * 0.5 - 0.06), basis, Vector2(size.x - 0.4, sh), i, parent)
	if kind == "racer":
		_own(_mi("Seat%d" % i, _box(Vector3(1.4, 1.2, 1.0)), _mat(Color(0.6, 0.1, 0.1)), Transform3D(basis, p + basis * Vector3(0, 0.6, -size.z * 0.5 + 0.6))), parent)
		_own(_mi("Wheel%d" % i, _cyl(0.4, 0.15, -1.0, 10), _mat(Color(0.1, 0.1, 0.1)), Transform3D(basis * Basis(Vector3.RIGHT, PI * 0.4), p + basis * Vector3(0, 1.6, -size.z * 0.5 - 0.1))), parent)


## A cabinet screen: a dead dark panel, with a lit one over it that comes
## on from lap 1, 2 or 3 (or never), some flickering.
func _screen(pos: Vector3, basis: Basis, size: Vector2, i: int, parent: Node) -> void:
	_own(_mi("Dead%d" % i, _box(Vector3(size.x, size.y, 0.05)), _mat(Color(0.03, 0.04, 0.05), 0.15, 0.3), Transform3D(basis, pos)), parent)
	var roll := (i * 37) % 10
	var from := 1 if roll < 4 else (2 if roll < 7 else (3 if roll < 9 else 0))
	if from == 0:
		return
	var holder := Node3D.new()
	holder.name = "Screen%d" % i
	holder.set_script(load("res://scripts/lap_glow.gd"))
	holder.set("from_lap", from)
	holder.set("flicker", 0.5 if i % 5 == 0 else (0.15 if from == 3 else 0.0))
	holder.set("seed_val", i)
	holder.transform = Transform3D(basis, pos + basis * Vector3(0, 0, -0.04))
	holder.add_child(_mi("Lit", _box(Vector3(size.x, size.y, 0.03)), _screens[i % _screens.size()]))
	_own(holder, parent)


func _arcade_landmarks() -> void:
	var g := _group("ArcadeLandmarks")
	# The dance machine: a lit platform of arrow panels beside the weave.
	var dd := _nd("dance")
	var df := _frame(dd)
	var dp: Vector3 = (df[0] as Vector3) + (df[2] as Vector3) * (_width_at(dd) * 0.5 + 5.0)
	dp.y = 0.0
	if ARCADE.has_point(Vector2(dp.x, dp.z)):
		var face := -(df[2] as Vector3)
		var b := Basis.looking_at(Vector3(face.x, 0, face.z).normalized(), Vector3.UP)
		_solid_box("DanceStage", Vector3(6, 0.5, 4), Transform3D(b, dp + Vector3(0, 0.25, 0)), _mat(Color(0.15, 0.15, 0.18), 0.4, 0.5), g)
		for k in 4:
			var holder := Node3D.new()
			holder.name = "DanceArrow%d" % k
			holder.set_script(load("res://scripts/lap_glow.gd"))
			holder.set("flicker", 0.55)
			holder.set("seed_val", 40 + k)
			holder.transform = Transform3D(b, dp + b * Vector3(-2.2 + k * 1.45, 0.55, 0))
			holder.add_child(_mi("Panel", _box(Vector3(1.2, 0.05, 1.2)), _screens[k]))
			_own(holder, g)
		_solid_box("DanceScreen", Vector3(6, 4.5, 0.8), Transform3D(b, dp + b * Vector3(0, 2.25, 2.4)), _mat(Color(0.1, 0.1, 0.12)), g)
		_screen(dp + b * Vector3(0, 3.0, 1.95), b, Vector2(5.0, 2.6), 3, g)
		_label("DANCE!", dp + b * Vector3(0, 5.2, 1.9) + Vector3(0, 0, 0), -(b.z), 70, Color(1.0, 0.3, 0.8), g)
	# The jester: a stationary statue near the rear. It just watches.
	var jd := _nd("jester")
	var jf := _frame(jd)
	var jp: Vector3 = (jf[0] as Vector3) - (jf[2] as Vector3) * (_width_at(jd) * 0.5 + 4.0)
	jp.y = 0.0
	var to_road := (jf[0] as Vector3) - jp
	_jester_figure("JesterStatue", jp, Basis.looking_at(Vector3(to_road.x, 0, to_road.z).normalized(), Vector3.UP), 1.25, g, true)
	_light("JesterLight", jp + Vector3(0, 9, 0), Color(0.9, 0.6, 1.0), 1.4, 10.0, g)
	# The birthday party room off the return pass: glass wall, a faded
	# banner, party hats on the tables.
	var bp := Vector3(-30, 0, -80)
	_own(_mi("PartyGlass", _box(Vector3(0.3, 5, 24)), _mat(Color(0.8, 0.9, 1.0, 0.25), 0.05), Transform3D(Basis.IDENTITY, bp + Vector3(12, 2.5, 0))), g)
	_label("HAPPY BIRTHDAY!", bp + Vector3(0, 6.5, -9), Vector3(1, 0, 0).rotated(Vector3.UP, -0.2), 70, Color(0.85, 0.65, 0.75), g)
	for k in 3:
		var tp := bp + Vector3(-3, 0, -8 + k * 8)
		_solid_box("PartyTable%d" % k, Vector3(4, 1.1, 2.4), Transform3D(Basis.IDENTITY, tp + Vector3(0, 0.55, 0)), _mat(Color(0.9, 0.9, 0.85)), g)
		for h in 3:
			_own(_mi("PartyHat%d_%d" % [k, h], _cyl(0.35, 0.8, 0.0, 6), _mat(FUN[(k + h) % FUN.size()]), Transform3D(Basis.IDENTITY, tp + Vector3(-1.2 + h * 1.2, 1.5, 0))), g)
	# Neon wall art: squiggles and lightning bolts on the walls.
	var k2 := 0
	for spec in [[Vector3(129.3, 6, -40), Vector3(-1, 0, 0)], [Vector3(129.3, 6, -80), Vector3(-1, 0, 0)], [Vector3(-49.3, 6, -30), Vector3(1, 0, 0)], [Vector3(80, 6, -111.3), Vector3(0, 0, 1)], [Vector3(-20, 6, -111.3), Vector3(0, 0, 1)]]:
		var c: Color = [Color(1, 0.3, 0.8), Color(0.2, 0.9, 1.0), Color(1.0, 0.85, 0.2)][k2 % 3]
		var lbl := _label(["~ ⚡ ~", "★ HIGH SCORE ★", "~~~~", "GAME OVER?", "PLAY!"][k2], spec[0], spec[1], 80, c, g)
		_flicker(lbl, 1, 0.2 if k2 % 2 else 0.0, 60 + k2)
		k2 += 1


## A jester figure: diamond-patterned body, ruff collar, a big smile and
## a three-pointed hat. As a statue it slowly turns its head to watch you
## (and on lap 3 the whole statue faces a little differently).
func _jester_figure(node_name: String, p: Vector3, basis: Basis, s: float, parent: Node, statue: bool) -> Node3D:
	var fig := Node3D.new()
	fig.name = node_name
	fig.transform = Transform3D(basis, p)
	fig.set_script(load("res://scripts/animatronic.gd"))
	if statue:
		fig.set("watch", true)
		fig.set("turn_lap", 3)
		fig.set("turn_deg", 28.0)
	var purple := _mat(Color(0.45, 0.12, 0.5), 0.7)
	var gold := _mat(Color(0.95, 0.75, 0.2), 0.5)
	fig.add_child(_mi("Plinth", _cyl(1.6 * s, 0.8 * s), _mat(Color(0.3, 0.28, 0.32)), Transform3D(Basis.IDENTITY, Vector3(0, 0.4 * s, 0))))
	fig.add_child(_mi("Legs", _cyl(0.7 * s, 2.4 * s, 0.9 * s, 8), gold, Transform3D(Basis.IDENTITY, Vector3(0, 2.0 * s, 0))))
	fig.add_child(_mi("Body", _cyl(1.2 * s, 2.6 * s, 0.9 * s, 8), purple, Transform3D(Basis.IDENTITY, Vector3(0, 4.4 * s, 0))))
	for k in 4:
		fig.add_child(_mi("Diamond%d" % k, _box(Vector3(0.6, 0.6, 0.1) * s), gold, Transform3D(Basis(Vector3.FORWARD, PI * 0.25), Vector3((-0.5 + (k % 2)) * 0.9 * s, (3.8 + (k / 2) * 1.0) * s, -1.15 * s))))
	fig.add_child(_mi("Ruff", _cyl(1.5 * s, 0.4 * s, -1.0, 12), _mat(Color(0.95, 0.95, 0.92)), Transform3D(Basis.IDENTITY, Vector3(0, 5.9 * s, 0))))
	for side: float in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.name = "ArmL" if side < 0 else "ArmR"
		arm.position = Vector3(side * 1.2 * s, 5.4 * s, 0)
		arm.add_child(_mi("Arm", _cyl(0.3 * s, 2.4 * s, -1.0, 6), purple, Transform3D(Basis(Vector3.FORWARD, side * 0.3), Vector3(side * 0.4 * s, -1.1 * s, 0))))
		arm.add_child(_mi("Hand", _sphere(0.4 * s, 6), _mat(Color(0.95, 0.9, 0.85)), Transform3D(Basis.IDENTITY, Vector3(side * 0.75 * s, -2.3 * s, 0))))
		fig.add_child(arm)
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 6.9 * s, 0)
	head.add_child(_mi("Face", _sphere(0.95 * s, 12), _mat(Color(0.96, 0.94, 0.9), 0.4)))
	head.add_child(_mi("Smile", _box(Vector3(1.0, 0.18, 0.2) * s), _mat(Color(0.75, 0.05, 0.1)), Transform3D(Basis.IDENTITY, Vector3(0, -0.3 * s, -0.88 * s))))
	for side: float in [-1.0, 1.0]:
		head.add_child(_mi("Eye", _sphere(0.14 * s, 6), _mat(Color(0.05, 0.05, 0.05)), Transform3D(Basis.IDENTITY, Vector3(side * 0.35 * s, 0.2 * s, -0.85 * s))))
		head.add_child(_mi("Cheek", _sphere(0.18 * s, 6), _mat(Color(0.95, 0.4, 0.5)), Transform3D(Basis.IDENTITY, Vector3(side * 0.6 * s, -0.15 * s, -0.7 * s))))
	var cols := [Color(0.7, 0.1, 0.5), Color(0.95, 0.75, 0.15), Color(0.2, 0.6, 0.8)]
	for k in 3:
		var a := -0.8 + k * 0.8
		head.add_child(_mi("HatPoint%d" % k, _cyl(0.45 * s, 1.8 * s, 0.0, 8), _mat(cols[k]), Transform3D(Basis(Vector3.FORWARD, a), Vector3(sin(a) * 0.9 * s, (0.9 + cos(a) * 0.7) * s, 0))))
		head.add_child(_mi("Bell%d" % k, _sphere(0.22 * s, 6), gold, Transform3D(Basis.IDENTITY, Vector3(sin(a) * 1.7 * s, (0.9 + cos(a) * 1.5) * s, 0))))
	fig.add_child(head)
	_own(fig, parent)
	return fig


# ---- Sector 3: the ball pit
func _ball_pit() -> void:
	var g := _group("BallPit")
	var room := ROOM
	var h := 13.0
	var wall := _mat(Color(0.95, 0.85, 0.3), 0.8)   # bright yellow play-room walls
	_solid_box("RoomWest", Vector3(1.2, h, room.size.y), Transform3D(Basis.IDENTITY, Vector3(room.position.x, h * 0.5, room.get_center().y)), wall, g)
	_solid_box("RoomEast", Vector3(1.2, h, room.size.y), Transform3D(Basis.IDENTITY, Vector3(room.end.x, h * 0.5, room.get_center().y)), wall, g)
	_wall_x("RoomNorth", room.position.y, room.position.x, room.end.x, [_door_gap("ballpit", "glass_b", room.position.y)], h, wall, g)
	_own(_mi("RoomRoof", _box(Vector3(room.size.x + 2, 0.8, room.size.y + 2)), _mat(Color(0.25, 0.25, 0.3)), Transform3D(Basis.IDENTITY, Vector3(room.get_center().x, h + 0.4, room.get_center().y))), g)
	# The pit's walls (padded, striped) and the ball sea.
	var pad := _mat(Color(0.2, 0.45, 0.9), 0.9)
	var pc := Vector3(PIT.get_center().x, 0, PIT.get_center().y)
	for spec in [[Vector3(pc.x, -4, PIT.position.y), Vector3(PIT.size.x, 8.2, 0.8)], [Vector3(pc.x, -4, PIT.end.y), Vector3(PIT.size.x, 8.2, 0.8)], [Vector3(PIT.position.x, -4, pc.z), Vector3(0.8, 8.2, PIT.size.y)], [Vector3(PIT.end.x, -4, pc.z), Vector3(0.8, 8.2, PIT.size.y)]]:
		_own(_mi("PitWall", _box(spec[1]), pad, Transform3D(Basis.IDENTITY, spec[0])), g)
	for k in 4:
		_own(_mi("PitRim%d" % k, _box(Vector3(PIT.size.x + 2, 0.5, 1.4) if k < 2 else Vector3(1.4, 0.5, PIT.size.y + 2)), _mat(FUN[k], 0.6), Transform3D(Basis.IDENTITY, Vector3(pc.x if k < 2 else (PIT.position.x if k == 2 else PIT.end.x), -0.25, (PIT.position.y if k == 0 else PIT.end.y) if k < 2 else pc.z))), g)
	var balls: Array = []
	var cols: Array = []
	var ball_cols := [Color(0.95, 0.15, 0.15), Color(0.15, 0.45, 0.95), Color(1.0, 0.85, 0.1), Color(0.2, 0.8, 0.3), Color(0.95, 0.4, 0.8), Color(1.0, 0.55, 0.1)]
	for i in 5200:
		var x := rng.randf_range(PIT.position.x + 0.8, PIT.end.x - 0.8)
		var z := rng.randf_range(PIT.position.y + 0.8, PIT.end.y - 0.8)
		var y := rng.randf_range(-7.4, -2.2)
		balls.append(Transform3D(Basis.IDENTITY, Vector3(x, y, z)))
		cols.append(ball_cols[i % ball_cols.size()])
	var sh := Shader.new()
	sh.code = """shader_type spatial;
void vertex() {
	float ph = float(INSTANCE_ID) * 1.618;
	VERTEX.y += sin(TIME * 1.1 + ph) * 0.3;
	VERTEX.x += sin(TIME * 0.7 + ph * 1.7) * 0.18;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.3;
	SPECULAR = 0.7;
}
"""
	var bm := ShaderMaterial.new()
	bm.shader = sh
	_scatter("Balls", _sphere(0.6, 8), bm, balls, cols, g, false)
	# The glass crossing: thick panels on steel seams, low glass rails.
	var glass := _mat(Color(0.75, 0.9, 1.0, 0.22), 0.03, 0.1)
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var steel := _mat(Color(0.6, 0.62, 0.66), 0.3, 0.8)
	var d0 := _nd("glass_a")
	var d1 := _nd("glass_b")
	var d := d0
	var k := 0
	while d < d1:
		var dn := minf(d + 2.5, d1)
		var f := _frame((d + dn) * 0.5)
		var w := _width_at((d + dn) * 0.5)
		var fwd := (f[1] as Vector3)
		var basis := Basis.looking_at(Vector3(fwd.x, 0, fwd.z).normalized(), Vector3.UP)
		var p: Vector3 = f[0]
		p.y = -0.15
		var pane := _solid_box("Glass%d" % k, Vector3(w, 0.3, dn - d + 0.15), Transform3D(basis, p), glass, g, "glass")
		pane.set_meta("surface", "glass")
		if k % 3 == 0:
			_own(_mi("Seam%d" % k, _box(Vector3(w, 0.32, 0.25)), steel, Transform3D(basis, p + basis * Vector3(0, 0.01, (dn - d) * 0.5))), g)
		for side: float in [-1.0, 1.0]:
			_solid_box("Rail%d_%d" % [k, int(side)], Vector3(0.25, 1.3, dn - d + 0.2), Transform3D(basis, p + basis * Vector3(side * (w * 0.5 + 0.12), 0.8, 0)), glass, g)
			if k % 2 == 0:
				_own(_mi("RailTop%d_%d" % [k, int(side)], _box(Vector3(0.3, 0.12, dn - d + 0.2)), steel, Transform3D(basis, p + basis * Vector3(side * (w * 0.5 + 0.12), 1.5, 0))), g)
		# Cracks: a few now, more each lap (they never give way).
		if k % 4 == 1:
			_crack(p, basis, w, 2, k, g)
		if k % 3 == 2:
			_crack(p, basis, w, 3, k, g)
		d = dn
		k += 1
	_catch("PitCatch", Vector3(pc.x, -5.5, pc.z), Vector3(PIT.size.x, 5.0, PIT.size.y), 0.0, g)
	# Bright, colourful light after the dark arcade.
	for i in 6:
		_light("PitLight%d" % i, Vector3(PIT.position.x + 12.0 + (i % 3) * 25.0, 10.0, PIT.position.y + 18.0 + (i / 3) * 34.0), [Color(1.0, 0.95, 0.85), Color(1.0, 0.8, 0.9), Color(0.85, 0.95, 1.0)][i % 3], 2.2, 30.0, g)
	# Murals and tube slides around the walls.
	var k2 := 0
	for spec in [[Vector3(22.7, 7, -140), Vector3(1, 0, 0)], [Vector3(22.7, 7, -175), Vector3(1, 0, 0)], [Vector3(107.3, 7, -150), Vector3(-1, 0, 0)]]:
		_label(["★ BALL PIT ★", "NO SHOES!", "FUN ZONE"][k2], spec[0], spec[1], 130, FUN[k2], g)
		k2 += 1
	for i in 3:
		var sp := Vector3(PIT.end.x - 4.0, 9.0 - i * 2.5, PIT.position.y + 10.0 + i * 8.0)
		_own(_mi("Slide%d" % i, _cyl(1.4, 10.0, -1.0, 10), _mat(FUN[i + 1], 0.4), Transform3D(Basis(Vector3.RIGHT, 1.1) * Basis(Vector3.FORWARD, 0.3), sp)), g)
	_loop_at("BallPitRustle", "res://assets/sfx/ballpit_loop.wav", Vector3(pc.x, -3, pc.z), -4.0, 18.0, g)
	_audio_zone("BallPit", Vector3(room.get_center().x, 5, room.get_center().y), Vector3(room.size.x, 12, room.size.y), ["hush"], g)


func _crack(p: Vector3, basis: Basis, w: float, lap: int, i: int, parent: Node) -> void:
	var holder := Node3D.new()
	holder.name = "Crack%d_%d" % [i, lap]
	holder.set_script(load("res://scripts/lap_glow.gd"))
	holder.set("from_lap", lap)
	holder.transform = Transform3D(basis, p + Vector3(0, 0.16, 0))
	var white := _mat(Color(0.95, 0.97, 1.0, 0.7), 0.2)
	for k in 5:
		var a := rng.randf_range(0.0, TAU)
		var l := rng.randf_range(0.8, 2.2)
		holder.add_child(_mi("Line%d" % k, _box(Vector3(0.05, 0.01, l)), white, Transform3D(Basis(Vector3.UP, a), Vector3(rng.randf_range(-w * 0.3, w * 0.3), 0, rng.randf_range(-0.8, 0.8)))))
	_own(holder, parent)


# ---- Sector 4: the back lot
func _back_lot() -> void:
	var g := _group("BackLot")
	# The parked semi-trailer splitting the line (the AI picks a side).
	var td := _nd("trailer")
	var tx := _xform_on(td, 0.0, 0.0)
	var trailer := _solid_box("Trailer", Vector3(3.6, 4.0, 16.0), Transform3D(tx.basis, tx.origin + Vector3(0, 2.6, 0)), _mat(Color(0.88, 0.88, 0.86), 0.6), g)
	trailer.add_child(_mi("Stripe", _box(Vector3(3.65, 0.6, 15.8)), _mat(Color(0.75, 0.15, 0.12))))
	for z in [-6.5, -5.0, 5.5]:
		for s: float in [-1.0, 1.0]:
			trailer.add_child(_mi("Tyre", _cyl(0.55, 0.5, -1.0, 10), _mat(Color(0.08, 0.08, 0.08)), Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(s * 1.5, -2.0, z))))
	_own_rec(trailer)
	_label("JESTER'S · FRESH DAILY", tx.origin + Vector3(0, 3.0, 0) + tx.basis.x * 1.9, tx.basis.x, 60, Color(0.75, 0.15, 0.12), g)
	_label("JESTER'S · FRESH DAILY", tx.origin + Vector3(0, 3.0, 0) - tx.basis.x * 1.9, -tx.basis.x, 60, Color(0.75, 0.15, 0.12), g)
	for k in 2:
		var post := Node3D.new()
		post.name = "TrailerPost%d" % k
		post.set_script(load("res://scripts/road_post.gd"))
		post.set("half_width", 1.8)
		post.position = _xform_on(td + (-6.0 if k == 0 else 6.0), 0.0, 0.0).origin
		_own(post, g)
	# Dumpsters, grease bins, pallets, utility boxes, delivery doors.
	var dumpster := _mat(Color(0.15, 0.35, 0.2), 0.6, 0.3)
	var n := 0
	for spot in [Vector3(-80, 0, -70), Vector3(-70, 0, -70), Vector3(-95, 0, -72), Vector3(15, 0, -205), Vector3(-10, 0, -205), Vector3(110, 0, -205)]:
		if _road_clear(spot.x, spot.z) < 3.0:
			continue
		_solid_box("Dumpster%d" % n, Vector3(5, 2.6, 3), Transform3D(Basis.IDENTITY, spot + Vector3(0, 1.3, 0)), dumpster if n % 3 else _mat(Color(0.25, 0.25, 0.6), 0.6, 0.3), g)
		n += 1
	for k in 8:
		var p := Vector3(-30.0 + k * 3.0, 0, -262.0 + (k % 2) * 2.0)
		if _road_clear(p.x, p.z) > 2.0:
			_prop("box", p + Vector3(0, 0.3, 0), Vector3(2.2, 0.6, 2.2), Color(0.6, 0.45, 0.28), g)
	_solid_box("GreaseBin", Vector3(2.5, 2.0, 2.0), Transform3D(Basis.IDENTITY, Vector3(-100, 1.0, -68)), _mat(Color(0.4, 0.35, 0.3), 0.5, 0.5), g)
	for k in 3:
		_own(_mi("DeliveryDoor%d" % k, _box(Vector3(5, 5, 0.2)), _mat(Color(0.55, 0.55, 0.58), 0.4, 0.5), Transform3D(Basis.IDENTITY, Vector3(-100.0 + k * 9.0, 2.5, RESTAURANT.position.y - 0.1))), g)
	for k in 4:
		var p := Vector3(80.0 + k * 9.0, 0, -260.0)
		if _road_clear(p.x, p.z) > 3.0:
			_parked_car(p, 0.0, g, 40 + k)
	# Utility poles and sagging overhead wires along the back of the lot.
	var pole := _mat(Color(0.35, 0.25, 0.18), 0.9)
	var prev := Vector3.ZERO
	for k in 7:
		var p := Vector3(130.0 - k * 32.0, 0, -275.0)
		if p.x < T_FRONT + 5.0:
			p = Vector3(T_FRONT + 10.0, 0, -275.0 + (T_FRONT + 10.0 - p.x))
		_solid_cyl("Pole%d" % k, 0.45, 14.0, p + Vector3(0, 7, 0), pole, g)
		_own(_mi("CrossArm%d" % k, _box(Vector3(0.3, 0.3, 4.0)), pole, Transform3D(Basis.IDENTITY, p + Vector3(0, 13, 0))), g)
		if k > 0:
			var a := prev + Vector3(0, 12.6, 0)
			var b := p + Vector3(0, 12.6, 0)
			var mid := (a + b) * 0.5 + Vector3(0, -1.2, 0)
			for seg in [[a, mid], [mid, b]]:
				var s0: Vector3 = seg[0]
				var s1: Vector3 = seg[1]
				_own(_mi("Wire", _box(Vector3(0.06, 0.06, s0.distance_to(s1))), _mat(Color(0.05, 0.05, 0.05)), Transform3D(Basis.looking_at((s1 - s0).normalized(), Vector3.UP), (s0 + s1) * 0.5)), g)
		prev = p
	# Yellow loading-bay stripes.
	var yellow := _mat(Color(0.95, 0.8, 0.2))
	for k in 6:
		var p := Vector3(-5.0 + k * 6.0, -0.12, -268.0)
		if _road_clear(p.x, p.z) > 1.0:
			_own(_mi("BayLine%d" % k, _box(Vector3(0.3, 0.02, 10)), yellow, Transform3D(Basis.IDENTITY, p)), g)


# ---- Sector 5: the giant pinball machine
func _table() -> void:
	var g := _group("PinballMachine")
	var ang := -atan(SLOPE)
	var tilt := Basis(Vector3(0, 0, 1), ang)
	var len := (T_FRONT - T_BACK) / cos(atan(SLOPE))
	var cx := (T_FRONT + T_BACK) * 0.5
	var cz := (T_SOUTH + T_NORTH) * 0.5
	var width := T_SOUTH - T_NORTH
	# The playfield deck, a little below the lanes.
	var deck_mat := ShaderMaterial.new()
	deck_mat.shader = load("res://shaders/pinball_art.gdshader")
	var deck := _solid_box("Playfield", Vector3(len + 2.0, 1.0, width), Transform3D(tilt, Vector3(cx, _ty(cx) - 0.6 - 0.5, cz)), deck_mat, g, "playfield")
	deck.set_meta("surface", "playfield")
	# The cabinet body under it, the wooden side rails with chrome tops.
	var wood := _mat(Color(0.22, 0.08, 0.28), 0.6)
	var chrome := _mat(Color(0.85, 0.86, 0.9), 0.1, 1.0)
	_own(_mi("CabinetBody", _box(Vector3(len, 5.0, width + 2.0)), wood, Transform3D(tilt, Vector3(cx, _ty(cx) - 0.6 - 3.5, cz))), g)
	for z in [T_SOUTH + 0.5, T_NORTH - 0.5]:
		_solid_box("SideRail", Vector3(len + 2.0, 5.0, 2.0), Transform3D(tilt, Vector3(cx, _ty(cx) + 0.4, z)), wood, g)
		_own(_mi("SideChrome", _box(Vector3(len + 2.0, 0.4, 2.2)), chrome, Transform3D(tilt, Vector3(cx, _ty(cx) + 3.1, z))), g)
	_solid_box("BackRail", Vector3(2.0, 5.0, width + 2.0), Transform3D(Basis.IDENTITY, Vector3(T_BACK - 1.0, _ty(T_BACK) + 0.4, cz)), wood, g)
	# The front apron, open where the ramp comes up onto the table.
	var fy := _ty(T_FRONT)
	for spec in [[T_NORTH - 1.0, -245.0], [-219.0, -181.0], [-163.0, T_SOUTH + 1.0]]:
		var z0: float = spec[0]
		var z1: float = spec[1]
		_solid_box("Apron", Vector3(3.0, 4.0, z1 - z0), Transform3D(Basis.IDENTITY, Vector3(T_FRONT + 0.5, fy + 0.0, (z0 + z1) * 0.5)), wood, g)
	_own(_mi("CoinDoor", _box(Vector3(0.3, 3.0, 4.0)), chrome, Transform3D(Basis.IDENTITY, Vector3(T_FRONT + 2.1, fy - 3.0, -280))), g)
	_label("INSERT COIN", Vector3(T_FRONT + 2.4, fy - 1.0, -280), Vector3(1, 0, 0), 60, Color(1, 0.4, 0.3), g)
	# Legs.
	for lx in [T_FRONT - 4.0, T_BACK + 4.0]:
		for lz in [T_SOUTH - 4.0, T_NORTH + 4.0]:
			var top := _ty(lx) - 6.0
			_solid_cyl("Leg", 1.4, top, Vector3(lx, top * 0.5, lz), chrome, g)
			_own(_mi("LegFoot", _cyl(2.2, 0.6), chrome, Transform3D(Basis.IDENTITY, Vector3(lx, 0.3, lz))), g)
	# The backbox towering over everything, with the backglass and score.
	var by := _ty(T_BACK)
	var bb := Vector3(T_BACK - 8.0, by + 24.0, cz)
	_solid_box("Backbox", Vector3(12.0, 50.0, 118.0), Transform3D(Basis.IDENTITY, bb), wood, g)
	_own(_mi("BackglassFrame", _box(Vector3(0.6, 38.0, 106.0)), chrome, Transform3D(Basis.IDENTITY, bb + Vector3(6.2, 2.0, 0))), g)
	_own(_mi("Backglass", _box(Vector3(0.4, 35.0, 102.0)), _mat(Color(0.25, 0.05, 0.35), 0.3, 0.0, 0.6), Transform3D(Basis.IDENTITY, bb + Vector3(6.5, 2.0, 0))), g)
	var face := Vector3(1, 0, 0)
	_label("JESTER'S", bb + Vector3(6.9, 12.0, 0), face, 650, Color(1.0, 0.8, 0.2), g)
	_label("WILD COURT", bb + Vector3(6.9, 2.0, 0), face, 350, Color(1.0, 0.35, 0.75), g)
	_jester_hat(bb + Vector3(0, 29.0, 0), 4.0, g)
	_solid_box("BackboxBase", Vector3(10.0, by, 100.0), Transform3D(Basis.IDENTITY, Vector3(bb.x, by * 0.5, cz)), wood, g)
	for k in 10:
		var holder := Node3D.new()
		holder.name = "BackglassBulb%d" % k
		holder.set_script(load("res://scripts/lap_glow.gd"))
		holder.set("flicker", 0.45)
		holder.set("seed_val", 100 + k)
		holder.position = bb + Vector3(6.9, -16.5 + (k % 2) * 35.0, -45.0 + (k / 2) * 22.5)
		holder.add_child(_mi("Bulb", _sphere(1.6, 8), _screens[k % _screens.size()]))
		_own(holder, g)
	var score := Label3D.new()
	score.name = "Score"
	score.set_script(load("res://scripts/score_board.gd"))
	score.text = "001250040"
	score.font_size = 450
	score.outline_size = 30
	score.pixel_size = 0.02
	score.modulate = Color(1.0, 0.45, 0.1)
	score.transform = Transform3D(Basis.looking_at(-face, Vector3.UP), bb + Vector3(6.9, -9.0, 0))
	_own(score, g)
	_light("BackglassGlow", bb + Vector3(20, 0, 0), Color(1.0, 0.6, 0.9), 3.0, 60.0, g)
	# Playfield art: lit inserts, rollover lanes, plastic posts, a spinner.
	var k2 := 0
	for i in 70:
		var x := rng.randf_range(T_BACK + 6.0, T_FRONT - 6.0)
		var z := rng.randf_range(T_NORTH + 6.0, T_SOUTH - 6.0)
		if _road_clear(x, z) < 1.5:
			continue
		var c: Color = [Color(1.0, 0.3, 0.2), Color(0.2, 0.8, 1.0), Color(1.0, 0.85, 0.2), Color(0.5, 1.0, 0.4)][i % 4]
		var holder := Node3D.new()
		holder.name = "Insert%d" % k2
		holder.set_script(load("res://scripts/lap_glow.gd"))
		holder.set("flicker", 0.35 + (i % 3) * 0.15)
		holder.set("seed_val", 200 + i)
		holder.transform = Transform3D(tilt, Vector3(x, _ty(x) - 0.58, z))
		holder.add_child(_mi("Lamp", _cyl(1.0 if i % 3 else 1.8, 0.06, -1.0, 12), _mat(c, 0.3, 0.0, 2.5)))
		_own(holder, g)
		k2 += 1
	for i in 24:
		var x := rng.randf_range(T_BACK + 10.0, T_FRONT - 10.0)
		var z := rng.randf_range(T_NORTH + 8.0, T_SOUTH - 8.0)
		if _road_clear(x, z) < 3.0:
			continue
		_own(_mi("PlasticPost%d" % i, _cyl(0.5, 2.0, -1.0, 8), _mat(Color(1.0, 0.95, 0.9, 0.7), 0.1), Transform3D(Basis.IDENTITY, Vector3(x, _ty(x) + 0.4, z))), g)
	# Wireform ramps arching over the middle of the table (decor).
	for r in 2:
		var pts: Array = []
		for i in 13:
			var k := float(i) / 12.0
			var x := lerpf(-215.0 + r * 40.0, -110.0 + r * 10.0, k)
			var z := -232.0 + sin(k * PI * 1.2 + r) * 14.0
			pts.append(Vector3(x, _ty(x) + 6.0 + sin(k * PI) * 8.0, z))
		for i in pts.size() - 1:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[i + 1]
			for s: float in [-0.9, 0.9]:
				_own(_mi("Wire%d_%d" % [r, i], _box(Vector3(0.15, 0.15, a.distance_to(b) + 0.1)), chrome, Transform3D(Basis.looking_at((b - a).normalized(), Vector3.UP), (a + b) * 0.5 + Vector3(0, 0, s))), g)
	# Slingshots beside the flippers (outside the lanes).
	for s: float in [-1.0, 1.0]:
		var sp := _xform_on(_nd("flippers", 6.0), s * (_width_at(_nd("flippers")) * 0.5 + 5.0), 0.0).origin
		if T_SOUTH - sp.z > 3.0 and sp.z - T_NORTH > 3.0:
			var pr := PrismMesh.new()
			pr.size = Vector3(6.0, 2.0, 2.0)
			_own(_mi("Slingshot", pr, _mat(Color(1.0, 0.95, 0.9), 0.2, 0.0, 0.3), Transform3D(Basis(Vector3.UP, s * 0.4), sp + Vector3(0, 0.4, 0))), g)
	# The tilt that pulls you toward the flippers while you're on the table.
	var tz := Area3D.new()
	tz.name = "Tilt"
	tz.set_script(load("res://scripts/tilt_zone.gd"))
	tz.set("size", Vector3(T_FRONT - T_BACK, 30.0, width))
	tz.set("downhill", Vector3(1, 0, 0))
	tz.set("strength", 32.0)
	tz.position = Vector3(cx, _ty(cx) + 6.0, cz)
	_own(tz, g)
	_audio_zone("Machine", Vector3(cx, _ty(cx) + 8.0, cz), Vector3(T_FRONT - T_BACK, 24.0, width), ["echo"], g)
	_label("▲ TABLE ▲", _frame(_nd("table_ramp", -18.0))[0] + Vector3(0, 5.5, 0), -(_frame(_nd("table_ramp", -18.0))[1] as Vector3), 80, Color(1.0, 0.85, 0.3), g)


func _table_hazards() -> void:
	var g := _group("TableHazards")
	# Flippers: one each side of the lane, firing on a beat. Ride one as it
	# fires and it flings you up past the bumpers.
	var fd := _nd("flippers")
	var ff := _frame(fd)
	var fw := _width_at(fd)
	var fwd: Vector3 = ff[1]
	var basis := Basis.looking_at(Vector3(fwd.x, 0, fwd.z).normalized(), Vector3.UP)
	var target: Vector3 = _frame(_nd("bumpers_out", 4.0))[0] + Vector3.UP * 0.6
	for s: float in [-1.0, 1.0]:
		var fl := Node3D.new()
		fl.name = "Flipper%s" % ("L" if s < 0 else "R")
		fl.set_script(load("res://scripts/flipper.gd"))
		fl.set("side", -s)
		fl.set("length", fw * 0.5 - 2.2)
		fl.set("target", target)
		fl.set("phase", 0.0 if s < 0 else 0.5)
		fl.transform = Transform3D(basis, (ff[0] as Vector3) + (ff[2] as Vector3) * s * (fw * 0.5 - 0.6) + Vector3(0, 0.02, 0))
		_own(fl, g)
	_label("FLIPPERS · TIME IT!", (ff[0] as Vector3) + Vector3(0, 10.0, 0) - fwd * 14.0, -fwd, 40, Color(1, 0.85, 0.3), g)
	# Pop bumpers across the lane that rise and drop on a cycle: all down,
	# one side up, both sides up (just a small gap in the middle), the other
	# side up. Two rows, a beat apart.
	var bd := _nd("bumpers")
	var bw := _width_at(bd) * 0.5
	for row in 2:
		for spec in [[-1.0, 4.6], [-1.0, bw - 2.4], [1.0, 4.6], [1.0, bw - 2.4]]:
			var side := float(spec[0])
			var bp := _xform_on(bd - 6.0 + row * 12.0, side * float(spec[1]), 0.0).origin
			var b := StaticBody3D.new()
			b.name = "Bumper"
			b.set_script(load("res://scripts/bumper.gd"))
			b.set("color", Color(1.0, 0.3, 0.2) if side < 0.0 else Color(0.2, 0.7, 1.0))
			b.set("side", int(side))
			b.set("phase_offset", float(row) * 1.1)
			b.position = bp
			_own(b, g)
	# Rolling steel balls: lanes across the climb and across the return.
	var climb := [
		[Vector3(-152, 0, -218), Vector3(-132, 0, -252), Vector3(-114, 0, -292)],
		[Vector3(-162, 0, -220), Vector3(-138, 0, -256), Vector3(-124, 0, -292)],
		[Vector3(-142, 0, -216), Vector3(-120, 0, -250), Vector3(-104, 0, -290)],
	]
	_pinballs("ClimbBalls", Vector3(-128, _ty(-128), -252), climb, 0.0, g)
	var channel := [
		[Vector3(-195, 0, -222), Vector3(-181, 0, -200), Vector3(-160, 0, -168)],
		[Vector3(-170, 0, -226), Vector3(-168, 0, -200), Vector3(-150, 0, -168)],
		[Vector3(-215, 0, -216), Vector3(-196, 0, -196), Vector3(-182, 0, -168)],
	]
	_pinballs("ChannelBalls", Vector3(-172, _ty(-172), -184), channel, 0.45, g)
	# The loops (the route goes round them; these are the loops themselves).
	for spec in loops:
		_vertical_loop(String(spec[0]), spec[1], spec[2], spec[3], 8.0, 12.0, 9.0, g, null, 96, spec[4], spec[5])
		var f := _frame(_nd(String(spec[0]).to_lower() + "_in", -10.0))
		_label("LOOP!", (f[0] as Vector3) + Vector3(0, 5.0, 0), -(f[1] as Vector3), 70, Color(1.0, 0.4, 0.8), g)
	# The board: lit inserts on the playfield strip past the stage.
	var d := _nd("board")
	var k := 0
	while d < _nd("loop3_in", -2.0):
		for sgn: float in [-1.0, 1.0]:
			var c: Color = [Color(1.0, 0.3, 0.2), Color(0.2, 0.8, 1.0), Color(1.0, 0.85, 0.2), Color(0.5, 1.0, 0.4)][k % 4]
			var holder := Node3D.new()
			holder.name = "BoardInsert%d" % k
			holder.set_script(load("res://scripts/lap_glow.gd"))
			holder.set("flicker", 0.3)
			holder.set("seed_val", 400 + k)
			holder.transform = _xform_on(d, sgn * 3.0, 0.03)
			holder.add_child(_mi("Lamp", _cyl(0.9, 0.04, -1.0, 12), _mat(c, 0.3, 0.0, 2.5)))
			_own(holder, g)
			k += 1
		d += 4.0
	# A down ramp off the front of the table: the ramp's solid under it.
	var r0 := _nd("table_edge")
	var dd := r0
	while dd < _nd("land"):
		var f := _frame(dd)
		var p: Vector3 = f[0]
		if p.y > 0.8:
			_solid_box("RampWedge", Vector3(_width_at(dd), p.y, 2.2), Transform3D(Basis.looking_at(Vector3(f[1].x, 0, f[1].z).normalized(), Vector3.UP), Vector3(p.x, p.y * 0.5 - 0.5, p.z)), _mat(Color(0.85, 0.86, 0.9), 0.1, 1.0), g)
		dd += 2.0


func _pinballs(node_name: String, at: Vector3, lanes_xz: Array, phase: float, parent: Node) -> void:
	var lanes: Array = []
	for lane in lanes_xz:
		var pts := PackedVector3Array()
		for q: Vector3 in lane:
			pts.append(Vector3(q.x, _ty(q.x) + 2.0, q.z))
		lanes.append(pts)
	var run := Node3D.new()
	run.name = node_name
	run.set_script(load("res://scripts/pinball_run.gd"))
	run.set("lanes", lanes)
	run.set("phase", phase)
	run.position = at
	_own(run, parent)


# ---- Sector 6: the animatronic stage
func _stage() -> void:
	var g := _group("Stage")
	var c := Vector3(-25, 0, -162)
	var face := Vector3(0, 0, 1)
	var basis := Basis.looking_at(face, Vector3.UP)   # local -Z faces the road
	_solid_box("StageFloor", Vector3(40, 2.0, 16), Transform3D(Basis.IDENTITY, c + Vector3(0, 1.0, 0)), _mat(Color(0.35, 0.2, 0.12), 0.8), g)
	_solid_box("StageBack", Vector3(42, 14, 1.2), Transform3D(Basis.IDENTITY, c + Vector3(0, 7, -8.5)), _mat(Color(0.3, 0.1, 0.3)), g)
	# (The sagging canopy went: the concept pass builds a castle round it.)
	_label("SHOWTIME!", c + Vector3(0, 14.6, 8.9), face, 150, Color(1.0, 0.85, 0.3), g)
	# Three animatronics: a bear drummer, a rabbit with a guitar, the jester.
	_bear(c + Vector3(-12, 2.0, -1), basis, g)
	_rabbit(c + Vector3(0, 2.0, 0), basis, g)
	var j := _jester_figure("StageJester", c + Vector3(12, 2.0, -1), basis, 0.9, g, false)
	j.set("tempo", 1.3)
	j.set("offset", 0.7)
	# Stage lights: steady footlights, brighter spots from lap 3.
	for x in [-12.0, 0.0, 12.0]:
		_light("Foot%d" % int(x), c + Vector3(x, 3.0, 7.0), Color(1.0, 0.8, 0.55), 1.0, 10.0, g)
		var holder := Node3D.new()
		holder.name = "Spot%d" % int(x)
		holder.set_script(load("res://scripts/lap_glow.gd"))
		holder.set("from_lap", 3)
		holder.position = c + Vector3(x, 10.0, 4.0)
		var l := OmniLight3D.new()
		l.light_color = [Color(1.0, 0.3, 0.6), Color(0.3, 0.8, 1.0), Color(1.0, 0.85, 0.3)][int(x / 12.0) + 1]
		l.light_energy = 3.0
		l.omni_range = 14.0
		holder.add_child(l)
		_own(holder, g)
	_loop_at("StageSong", "res://assets/sfx/stage_tune_loop.wav", c + Vector3(0, 4, 4), -2.0, 14.0, g, "res://scripts/lap_pitch.gd")


func _bear(p: Vector3, basis: Basis, parent: Node) -> void:
	var fig := Node3D.new()
	fig.name = "BearDrummer"
	fig.transform = Transform3D(basis, p)
	fig.set_script(load("res://scripts/animatronic.gd"))
	fig.set("tempo", 1.0)
	var fur := _mat(Color(0.5, 0.32, 0.18), 0.95)
	fig.add_child(_mi("Body", _cyl(1.8, 4.0, 1.4, 10), fur, Transform3D(Basis.IDENTITY, Vector3(0, 2.0, 0))))
	fig.add_child(_mi("Belly", _sphere(1.3, 8), _mat(Color(0.8, 0.65, 0.45)), Transform3D(Basis.IDENTITY, Vector3(0, 2.0, -0.9))))
	fig.add_child(_mi("Drum", _cyl(1.6, 1.4, -1.0, 14), _mat(Color(0.8, 0.15, 0.15)), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.4, -2.0))))
	for side: float in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.name = "ArmL" if side < 0 else "ArmR"
		arm.position = Vector3(side * 1.6, 3.4, 0)
		arm.add_child(_mi("Arm", _cyl(0.45, 2.2, -1.0, 6), fur, Transform3D(Basis(Vector3.FORWARD, side * 0.3), Vector3(side * 0.3, -1.0, -0.4))))
		fig.add_child(arm)
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 4.9, 0)
	head.add_child(_mi("Head", _sphere(1.4, 10), fur))
	head.add_child(_mi("Snout", _sphere(0.6, 8), _mat(Color(0.8, 0.65, 0.45)), Transform3D(Basis.IDENTITY, Vector3(0, -0.3, -1.2))))
	for side: float in [-1.0, 1.0]:
		head.add_child(_mi("Ear", _sphere(0.5, 6), fur, Transform3D(Basis.IDENTITY, Vector3(side * 1.0, 1.1, 0))))
		head.add_child(_mi("Eye", _sphere(0.18, 6), _mat(Color(0.02, 0.02, 0.02)), Transform3D(Basis.IDENTITY, Vector3(side * 0.45, 0.35, -1.25))))
	head.add_child(_mi("Hat", _cyl(0.8, 0.9, 0.7, 10), _mat(Color(0.1, 0.1, 0.12)), Transform3D(Basis.IDENTITY, Vector3(0, 1.5, 0))))
	fig.add_child(head)
	_own(fig, parent)


func _rabbit(p: Vector3, basis: Basis, parent: Node) -> void:
	var fig := Node3D.new()
	fig.name = "RabbitGuitar"
	fig.transform = Transform3D(basis, p)
	fig.set_script(load("res://scripts/animatronic.gd"))
	fig.set("tempo", 0.9)
	fig.set("offset", 0.4)
	var fur := _mat(Color(0.75, 0.8, 0.9), 0.95)
	fig.add_child(_mi("Body", _cyl(1.3, 4.2, 1.0, 10), fur, Transform3D(Basis.IDENTITY, Vector3(0, 2.1, 0))))
	fig.add_child(_mi("Bowtie", _box(Vector3(1.2, 0.5, 0.3)), _mat(Color(0.9, 0.15, 0.2)), Transform3D(Basis.IDENTITY, Vector3(0, 4.0, -1.0))))
	fig.add_child(_mi("Guitar", _box(Vector3(2.6, 1.0, 0.3)), _mat(Color(0.9, 0.3, 0.1)), Transform3D(Basis(Vector3.FORWARD, 0.5), Vector3(0, 2.4, -1.3))))
	for side: float in [-1.0, 1.0]:
		var arm := Node3D.new()
		arm.name = "ArmL" if side < 0 else "ArmR"
		arm.position = Vector3(side * 1.2, 3.6, 0)
		arm.add_child(_mi("Arm", _cyl(0.35, 2.0, -1.0, 6), fur, Transform3D(Basis(Vector3.FORWARD, side * 0.3), Vector3(side * 0.3, -0.9, -0.4))))
		fig.add_child(arm)
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 5.2, 0)
	head.add_child(_mi("Head", _sphere(1.1, 10), fur))
	for side: float in [-1.0, 1.0]:
		var ear := _mi("Ear", _cyl(0.3, 2.6, 0.15, 6), fur, Transform3D(Basis(Vector3.FORWARD, side * (0.15 if side < 0 else 0.6)), Vector3(side * 0.5, 2.0, 0)))
		head.add_child(ear)
		head.add_child(_mi("Eye", _sphere(0.2, 6), _mat(Color(0.9, 0.1, 0.4)), Transform3D(Basis.IDENTITY, Vector3(side * 0.4, 0.3, -0.95))))
	head.add_child(_mi("Teeth", _box(Vector3(0.5, 0.35, 0.1)), _mat(Color(1, 1, 0.95)), Transform3D(Basis.IDENTITY, Vector3(0, -0.4, -1.05))))
	fig.add_child(head)
	_own(fig, parent)


# ---- the commercial strip around it
func _surroundings() -> void:
	var g := _group("Strip")
	# The main road out front and the strip-mall neighbours.
	_own(_mi("MainStreet", _box(Vector3(560, 0.1, 18)), _mat(Color(0.12, 0.12, 0.13), 0.9), Transform3D(Basis.IDENTITY, Vector3(-40, -0.12, 92))), g)
	for k in 40:
		_own(_mi("Dash%d" % k, _box(Vector3(5, 0.02, 0.3)), _paint(), Transform3D(Basis.IDENTITY, Vector3(-320.0 + k * 14.0, -0.06, 92))), g)
	var shops := [["TIRE & LUBE", Vector3(170, 0, 20)], ["DISCOUNT LIQUORS", Vector3(-160, 0, 30)], ["NAIL SALON", Vector3(-160, 0, -40)], ["VIDEO RENTAL", Vector3(175, 0, -60)], ["", Vector3(-160, 0, -110)], ["", Vector3(170, 0, -140)]]
	for i in shops.size():
		var p: Vector3 = shops[i][1]
		var h := rng.randf_range(7.0, 11.0)
		_solid_box("Shop%d" % i, Vector3(24, h, 40), Transform3D(Basis.IDENTITY, p + Vector3(0, h * 0.5, 0)), _mat(Color(0.75, 0.7, 0.62).lerp(Color(0.6, 0.55, 0.6), rng.randf())), g)
		if shops[i][0] != "":
			var facing := Vector3(-1, 0, 0) if p.x > 0 else Vector3(1, 0, 0)
			_label(shops[i][0], p + Vector3(-12.2 * signf(p.x), h - 1.5, 0), facing, 90, Color(1.0, 0.95, 0.85), g)
	# Trees and grass beyond the paving.
	var out := func(x: float, z: float, _gy: float) -> bool:
		return _rect_dist(x, z, DEV) > 8.0
	_trees(320, GRID_X0, GRID_Z0, GRID_X1, GRID_Z1, out, g, Color(0.2, 0.38, 0.13), Color(0.32, 0.5, 0.17), 8.0)
	_trees(40, -150.0, -330.0, 170.0, 80.0, func(x, z, _gy): return _road_clear(x, z) > 10.0 and not ARCADE.grow(4.0).has_point(Vector2(x, z)) and not ROOM.grow(4.0).has_point(Vector2(x, z)) and not RESTAURANT.grow(4.0).has_point(Vector2(x, z)) and not Rect2(T_BACK - 20.0, T_NORTH - 6.0, T_FRONT - T_BACK + 26.0, T_SOUTH - T_NORTH + 12.0).has_point(Vector2(x, z)) and not Rect2(-50, -175, 50, 30).has_point(Vector2(x, z)) and (z > 40.0 or z < -280.0 or x > 140.0 or x < -120.0), g, Color(0.22, 0.4, 0.14), Color(0.3, 0.48, 0.18), 6.0)


# ---------------------------------------------------------------- concept
var _bulb_m: StandardMaterial3D
var _star: ArrayMesh
var _star_mats := {}
var _block_mats: Array = []
var _lamp_lights := 0
const BLOCK_COLS := [Color(0.42, 0.18, 0.62), Color(0.12, 0.5, 0.55), Color(0.95, 0.72, 0.15), Color(0.8, 0.16, 0.16), Color(0.18, 0.3, 0.8), Color(0.2, 0.55, 0.25)]
const STAR_ON := [Color(1.0, 0.8, 0.15), Color(1.0, 0.8, 0.15), Color(0.85, 0.12, 0.15), Color(1.0, 0.8, 0.15), Color(1.0, 0.8, 0.15), Color(1.0, 0.85, 0.2)]


func _concept() -> void:
	var g := _group("Concept")
	_night()
	_bulb_m = _mat(Color(1.0, 0.78, 0.42), 0.4, 0.0, 4.5)
	_star = _star_mesh(1.0, 0.45, 0.14)
	for c: Color in BLOCK_COLS:
		_block_mats.append(_mat(c, 0.7))
	_bulb_strings()
	_flame_lamps(g)
	_toy_blocks()
	_star_balls()
	_rocket_ride(Vector3(66, 0, -3))
	_claw_machine(Vector3(24, 0, -5), Basis(Vector3.UP, PI), 2.2)
	_castle_stage(g)
	_arcade_dress(g)
	_pit_netting()
	_flush_parts(g)


## Night: moonlight, a purple fill, the bulbs blooming.
func _night() -> void:
	var we := _root.get_node_or_null("WorldEnvironment") as WorldEnvironment
	if we:
		var env := we.environment
		env.ambient_light_color = Color(0.55, 0.42, 0.95)
		env.ambient_light_sky_contribution = 0.3
		env.fog_light_color = Color(0.16, 0.1, 0.3)
		env.glow_intensity = 0.95
		env.glow_bloom = 0.1
		env.glow_hdr_threshold = 0.85
	var sun := _root.get_node_or_null("Sun") as DirectionalLight3D
	if sun:
		sun.light_color = Color(0.62, 0.6, 1.0)


## A flat five-pointed star in the XY plane, facing +Z, depth d.
func _star_mesh(r_out: float, r_in: float, d: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim: Array[Vector2] = []
	for i in 10:
		var a := PI * 0.5 + i * TAU / 10.0
		var r := r_out if i % 2 == 0 else r_in
		rim.append(Vector2(cos(a), sin(a)) * r)
	for z: float in [d * 0.5, -d * 0.5]:
		st.set_normal(Vector3(0, 0, signf(z)))
		for i in 10:
			var a := rim[i]
			var b := rim[(i + 1) % 10]
			if z > 0.0:
				st.add_vertex(Vector3(0, 0, z))
				st.add_vertex(Vector3(b.x, b.y, z))
				st.add_vertex(Vector3(a.x, a.y, z))
			else:
				st.add_vertex(Vector3(0, 0, z))
				st.add_vertex(Vector3(a.x, a.y, z))
				st.add_vertex(Vector3(b.x, b.y, z))
	for i in 10:
		var a := rim[i]
		var b := rim[(i + 1) % 10]
		var n := Vector3(b.y - a.y, a.x - b.x, 0).normalized()
		st.set_normal(n)
		for v: Vector3 in [Vector3(a.x, a.y, d * 0.5), Vector3(b.x, b.y, d * 0.5), Vector3(b.x, b.y, -d * 0.5), Vector3(a.x, a.y, d * 0.5), Vector3(b.x, b.y, -d * 0.5), Vector3(a.x, a.y, -d * 0.5)]:
			st.add_vertex(v)
	return st.commit()


func _star_mat(c: Color, emit := 0.0) -> StandardMaterial3D:
	var key := "%s|%.2f" % [c, emit]
	if not _star_mats.has(key):
		_star_mats[key] = _mat(c, 0.5, 0.0, emit)
	return _star_mats[key]


## A star of radius r at p, facing n (its flat side out along n).
func _star_at(p: Vector3, n: Vector3, r: float, mat: Material, spin := 0.0) -> void:
	var z := n.normalized()
	var up := Vector3.UP if absf(z.y) < 0.95 else Vector3.FORWARD
	var x := up.cross(z).normalized()
	var y := z.cross(x)
	var b := Basis(x, y, z) * Basis(Vector3.BACK, spin)
	_part(_star, mat, Transform3D(b.scaled(Vector3(r, r, r)), p))


## Strings of warm bulbs along the tops of the barriers, the whole lap.
func _bulb_strings() -> void:
	var bulb := _sphere(0.14, 6)
	var d := _nd("turn")
	var d_end := _nd("front_exit", 6.0)
	var ga := _nd("glass_a", -1.0)
	var gb := _nd("glass_b", 1.0)
	while d < d_end:
		if d > ga and d < gb:
			d = gb
			continue
		var f := _frame(d)
		var up: Vector3 = f[3]
		if up.y > 0.97:
			var w := _width_at(d) * 0.5
			for s: float in [-1.0, 1.0]:
				var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * s * (w + 0.2) + up * 1.52
				_part(bulb, _bulb_m, Transform3D(Basis.IDENTITY, p))
		d += 1.7


## Black iron lamp posts with a flame in a glass lantern, alternating
## sides outside the barriers (not in the arcade: the cabinets are there).
func _flame_lamps(g: Node) -> void:
	var iron := _mat(Color(0.08, 0.07, 0.09), 0.45, 0.6)
	var flame := _mat(Color(1.0, 0.55, 0.15), 0.5, 0.0, 7.0)
	var glass := _mat(Color(1.0, 0.82, 0.5, 0.35), 0.1, 0.0, 1.2)
	var d := _nd("turn", 8.0)
	var k := 0
	while d < _nd("front_exit"):
		var f := _frame(d)
		var s := 1.0 if k % 2 == 0 else -1.0
		var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * s * (_width_at(d) * 0.5 + 1.2)
		var inside := ARCADE.grow(1.0).has_point(Vector2(p.x, p.z)) or ROOM.has_point(Vector2(p.x, p.z))
		if (f[3] as Vector3).y > 0.97 and not inside and _road_clear(p.x, p.z) > 0.7:
			var base := Vector3(p.x, p.y - 0.4, p.z)
			_part(_cyl(0.13, 4.6, 0.09, 8), iron, Transform3D(Basis.IDENTITY, base + Vector3(0, 2.3, 0)))
			_part(_cyl(0.32, 0.25, 0.32, 8), iron, Transform3D(Basis.IDENTITY, base + Vector3(0, 0.12, 0)))
			_part(_box(Vector3(0.55, 0.75, 0.55)), glass, Transform3D(Basis.IDENTITY, base + Vector3(0, 4.95, 0)))
			_part(_cyl(0.45, 0.35, 0.04, 4), iron, Transform3D(Basis(Vector3.UP, PI * 0.25), base + Vector3(0, 5.5, 0)))
			_part(_cyl(0.13, 0.45, 0.0, 6), flame, Transform3D(Basis.IDENTITY, base + Vector3(0, 5.0, 0)))
			if _lamp_lights < 34:
				_light("FlameLamp%d" % _lamp_lights, base + Vector3(0, 4.9, 0), Color(1.0, 0.68, 0.38), 1.5, 12.0, g)
				_lamp_lights += 1
		d += 26.0
		k += 1


## Big wooden toy blocks, worn paint, a star (or two) on the sides,
## sometimes stacked, out of the way of every road.
func _toy_block(p: Vector3, s: float, yaw: float) -> void:
	var ci := rng.randi() % BLOCK_COLS.size()
	var b := Basis(Vector3.UP, yaw)
	_part(_box(Vector3(s, s, s)), _block_mats[ci], Transform3D(b, p + Vector3(0, s * 0.5, 0)))
	var sm := _star_mat(STAR_ON[ci], 0.25)
	for n: Vector3 in [b.z, -b.x, b.x, -b.z]:
		if rng.randf() < 0.55:
			_star_at(p + Vector3(0, s * 0.5, 0) + n * (s * 0.5 + 0.03), n, s * 0.3, sm, rng.randf() * 0.6)


func _toy_blocks() -> void:
	var table := Rect2(T_BACK - 22.0, T_NORTH - 8.0, T_FRONT - T_BACK + 28.0, T_SOUTH - T_NORTH + 16.0)
	var stage := Rect2(-52, -178, 54, 30)
	var stalls := Rect2(-130, -10, 132, 64)
	var n := 0
	for _tries in 6000:
		if n >= 150:
			break
		var x := rng.randf_range(DEV.position.x - 10.0, DEV.end.x + 10.0)
		var z := rng.randf_range(DEV.position.y - 10.0, DEV.end.y + 10.0)
		var c := _road_clear(x, z)
		if c < 3.5 or c > 28.0:
			continue
		var q := Vector2(x, z)
		if ARCADE.grow(2.0).has_point(q) or ROOM.grow(2.0).has_point(q) or RESTAURANT.grow(4.0).has_point(q) or table.has_point(q) or stage.has_point(q) or stalls.has_point(q):
			continue
		var s := rng.randf_range(2.2, 4.5)
		var gy := _ground_at(x, z)
		var yaw := rng.randf() * TAU
		_toy_block(Vector3(x, gy, z), s, yaw)
		if rng.randf() < 0.3:
			var s2 := s * rng.randf_range(0.5, 0.8)
			_toy_block(Vector3(x, gy + s, z) + Vector3(rng.randf_range(-0.3, 0.3), 0, rng.randf_range(-0.3, 0.3)) * s, s2, yaw + rng.randf_range(-0.6, 0.6))
		n += 1


## Giant toy balls: yellow, a blue band, red stars.
func _star_balls() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/star_ball.gdshader")
	var n := 0
	for _tries in 3000:
		if n >= 7:
			break
		var x := rng.randf_range(DEV.position.x, DEV.end.x)
		var z := rng.randf_range(DEV.position.y, DEV.end.y)
		var r := rng.randf_range(2.5, 4.5)
		var c := _road_clear(x, z)
		var q := Vector2(x, z)
		if c < r + 3.0 or c > r + 14.0:
			continue
		if ARCADE.grow(r + 1.0).has_point(q) or ROOM.grow(r + 1.0).has_point(q) or RESTAURANT.grow(r + 2.0).has_point(q) or Rect2(T_BACK - 22.0, T_NORTH - 8.0, T_FRONT - T_BACK + 28.0, T_SOUTH - T_NORTH + 16.0).has_point(q) or Rect2(-130, -10, 132, 64).has_point(q):
			continue
		var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.4, 0.4))
		_part(_sphere(1.0, 24), m, Transform3D(b.scaled(Vector3(r, r, r)), Vector3(x, _ground_at(x, z) + r * 0.96, z)))
		n += 1


## The kiddie rocket ride from the concept, out front by the arcade.
func _rocket_ride(p: Vector3) -> void:
	if _road_clear(p.x, p.z) < 6.0:
		return
	var white := _mat(Color(0.92, 0.9, 0.86), 0.5)
	var red := _mat(Color(0.82, 0.12, 0.14), 0.45)
	var gold := _mat(Color(0.95, 0.7, 0.2), 0.3, 0.8)
	var blue := _mat(Color(0.3, 0.6, 1.0), 0.1, 0.0, 2.0)
	_part(_cyl(3.4, 0.7, 3.6, 20), _mat(Color(0.4, 0.15, 0.6), 0.6), Transform3D(Basis.IDENTITY, p + Vector3(0, 0.35, 0)))
	for k in 16:
		var a := k * TAU / 16.0
		_part(_sphere(0.14, 6), _bulb_m, Transform3D(Basis.IDENTITY, p + Vector3(cos(a) * 3.45, 0.75, sin(a) * 3.45)))
	_part(_cyl(1.7, 7.5, 1.7, 18), white, Transform3D(Basis.IDENTITY, p + Vector3(0, 4.45, 0)))
	_part(_cyl(1.75, 1.2, 1.75, 18), red, Transform3D(Basis.IDENTITY, p + Vector3(0, 2.2, 0)))
	_part(_cyl(1.7, 3.6, 0.0, 18), red, Transform3D(Basis.IDENTITY, p + Vector3(0, 10.0, 0)))
	_part(_sphere(0.3, 8), gold, Transform3D(Basis.IDENTITY, p + Vector3(0, 11.9, 0)))
	for k in 3:
		var a := k * TAU / 3.0
		var o := Vector3(cos(a), 0, sin(a))
		var fin := PrismMesh.new()
		fin.size = Vector3(2.4, 3.2, 0.3)
		fin.left_to_right = 0.0
		_part(fin, red, Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.UP, PI), p + o * 2.3 + Vector3(0, 2.1, 0)))
	for k in 3:
		var a := PI * 0.5 + (k - 1) * 0.9
		var o := Vector3(cos(a), 0, sin(a))
		var yy := 5.0 + (k % 2) * 1.6
		_part(_cyl(0.75, 0.2, 0.75, 16), gold, Transform3D(Basis.looking_at(o, Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5), p + o * 1.68 + Vector3(0, yy, 0)))
		_part(_cyl(0.55, 0.22, 0.55, 16), blue, Transform3D(Basis.looking_at(o, Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5), p + o * 1.72 + Vector3(0, yy, 0)))
	_solid_cyl("RocketRide", 1.8, 9.0, p + Vector3(0, 4.5, 0), white, _group("RocketRideBody")).visible = false


## A claw machine full of teddy bears, pink neon round the glass.
func _claw_machine(p: Vector3, b: Basis, s: float) -> void:
	if _road_clear(p.x, p.z) < 2.5 * s:
		return
	var body := _mat(Color(0.75, 0.1, 0.2), 0.5)
	var neon := _mat(Color(1.0, 0.3, 0.85), 0.4, 0.0, 4.0)
	var glass := _mat(Color(0.85, 0.9, 1.0, 0.18), 0.05)
	var w := 2.6 * s
	_part(_box(Vector3(w, 1.6 * s, w)), body, Transform3D(b, p + Vector3(0, 0.8 * s, 0)))
	_part(_box(Vector3(w - 0.1, 2.2 * s, w - 0.1)), glass, Transform3D(b, p + Vector3(0, 2.7 * s, 0)))
	_part(_box(Vector3(w + 0.1, 0.7 * s, w + 0.1)), body, Transform3D(b, p + Vector3(0, 4.15 * s, 0)))
	_part(_box(Vector3(w * 0.8, 0.35 * s, 0.05)), _mat(Color(1.0, 0.85, 0.3), 0.4, 0.0, 2.5), Transform3D(b, p + b * Vector3(0, 4.15 * s, -w * 0.5 - 0.06)))
	for cx: float in [-0.5, 0.5]:
		for cz: float in [-0.5, 0.5]:
			_part(_box(Vector3(0.08 * s, 2.3 * s, 0.08 * s)), neon, Transform3D(b, p + b * Vector3(cx * w, 2.7 * s, cz * w)))
	for cz: float in [-0.5, 0.5]:
		_part(_box(Vector3(w, 0.08 * s, 0.08 * s)), neon, Transform3D(b, p + b * Vector3(0, 3.8 * s, cz * w)))
		_part(_box(Vector3(0.08 * s, 0.08 * s, w)), neon, Transform3D(b, p + b * Vector3(cz * w, 3.8 * s, 0)))
	for k in 7:
		var bp := p + b * Vector3(rng.randf_range(-0.8, 0.8) * s, 1.6 * s + 0.25 * s * (k % 2), rng.randf_range(-0.8, 0.8) * s)
		_teddy(bp, s * 0.32, [Color(0.85, 0.6, 0.35), Color(0.95, 0.5, 0.65), Color(0.95, 0.85, 0.7)][k % 3], b * Basis(Vector3.UP, rng.randf_range(-1.0, 1.0)))
	_beam(p + Vector3(0, 3.75 * s, 0), p + Vector3(0, 3.1 * s, 0), 0.05 * s, _mat(Color(0.8, 0.8, 0.85), 0.3, 0.9))
	_part(_cyl(0.25 * s, 0.3 * s, 0.1 * s, 8), _mat(Color(0.8, 0.8, 0.85), 0.3, 0.9), Transform3D(Basis.IDENTITY, p + Vector3(0, 3.0 * s, 0)))
	_solid_box("ClawMachine", Vector3(w, 4.5 * s, w), Transform3D(b, p + Vector3(0, 2.25 * s, 0)), body, _group("ClawMachineBody")).visible = false


func _teddy(p: Vector3, s: float, c: Color, b: Basis) -> void:
	var m := _star_mat(c)
	_part(_sphere(1.0, 8), m, Transform3D(Basis.from_scale(Vector3(0.9, 1.0, 0.8) * s), p))
	_part(_sphere(0.7, 8), m, Transform3D(Basis.from_scale(Vector3.ONE * s), p + Vector3(0, 1.4 * s, 0)))
	for sx: float in [-1.0, 1.0]:
		_part(_sphere(0.28, 6), m, Transform3D(Basis.from_scale(Vector3.ONE * s), p + b * Vector3(sx * 0.5 * s, 1.95 * s, 0)))
		_part(_sphere(0.35, 6), m, Transform3D(Basis.from_scale(Vector3.ONE * s), p + b * Vector3(sx * 0.9 * s, 0.2 * s, -0.2 * s)))
	_part(_sphere(0.28, 6), _star_mat(Color(0.95, 0.88, 0.78)), Transform3D(Basis.from_scale(Vector3.ONE * s), p + b * Vector3(0, 1.3 * s, -0.6 * s)))


## The animatronic stage becomes the concept's castle: cream stone towers
## with purple spires and star banners, battlements, red curtains, and a
## marquee arch of bulbs round the stage.
func _castle_stage(g0: Node) -> void:
	var g := _group("Castle", g0)
	var c := Vector3(-25, 0, -162)
	var stone := _blocks(Color(0.88, 0.8, 0.66), Color(0.8, 0.72, 0.6), Color(0.55, 0.48, 0.4), Vector2(1.6, 0.8), 0.05)
	var spire := _mat(Color(0.42, 0.16, 0.6), 0.6)
	var banner := _mat(Color(0.4, 0.12, 0.55), 0.85)
	var curtain := _mat(Color(0.6, 0.05, 0.08), 0.85)
	var gold := _mat(Color(0.95, 0.72, 0.2), 0.35, 0.7)
	var star := _star_mat(Color(1.0, 0.82, 0.2), 0.6)
	# The wall behind the stage, with battlements.
	_part(_box(Vector3(44, 16, 2.4)), stone, Transform3D(Basis.IDENTITY, c + Vector3(0, 8, -9.4)))
	var x := -21.0
	while x <= 21.0:
		_part(_box(Vector3(1.8, 1.6, 2.4)), stone, Transform3D(Basis.IDENTITY, c + Vector3(x, 16.8, -9.4)))
		x += 3.5
	# Towers either side.
	for sx: float in [-1.0, 1.0]:
		var t := c + Vector3(sx * 22.0, 0, -2.0)
		# (Pulled in toward the stage until it's clear of the ramp and loops.)
		for _i in 6:
			var ok := true
			for cx: float in [-3.5, 3.5]:
				for cz: float in [-3.5, 3.5]:
					if _road_clear(t.x + cx, t.z + cz) < 1.5:
						ok = false
			if ok:
				break
			t.x -= sx
		_solid_box("Tower", Vector3(7, 22, 7), Transform3D(Basis.IDENTITY, t + Vector3(0, 11, 0)), stone, g)
		for k in 4:
			var a := k * PI * 0.5
			var o := Vector3(cos(a), 0, sin(a))
			for j in 2:
				var side := Vector3(-o.z, 0, o.x)
				_part(_box(Vector3(1.4, 1.6, 1.4)), stone, Transform3D(Basis.IDENTITY, t + o * 3.0 + side * (-1.8 + j * 3.6) + Vector3(0, 22.8, 0)))
		_part(_cyl(4.2, 9.0, 0.0, 12), spire, Transform3D(Basis.IDENTITY, t + Vector3(0, 27.0, 0)))
		_beam(t + Vector3(0, 31.0, 0), t + Vector3(0, 35.0, 0), 0.08, gold, 4)
		_part(_box(Vector3(0.05, 1.2, 2.0)), _mat(Color(0.95, 0.75, 0.2), 0.8), Transform3D(Basis.IDENTITY, t + Vector3(0, 34.3, 1.0)))
		# A long purple banner with a gold star on the road side.
		_part(_box(Vector3(3.6, 9.0, 0.15)), banner, Transform3D(Basis.IDENTITY, t + Vector3(0, 15.0, 3.6)))
		var tip := PrismMesh.new()
		tip.size = Vector3(3.6, 1.6, 0.15)
		_part(tip, banner, Transform3D(Basis(Vector3.FORWARD, PI), t + Vector3(0, 9.7, 3.6)))
		_star_at(t + Vector3(0, 16.0, 3.72), Vector3(0, 0, 1), 1.2, star)
		_part(_box(Vector3(4.2, 0.3, 0.3)), gold, Transform3D(Basis.IDENTITY, t + Vector3(0, 19.6, 3.65)))
		# Arrow slits.
		for y: float in [6.0, 12.0]:
			_part(_box(Vector3(0.5, 1.8, 0.1)), _mat(Color(1.0, 0.75, 0.4), 0.5, 0.0, 2.0), Transform3D(Basis.IDENTITY, t + Vector3(sx * -1.6, y, 3.52)))
		_light("TowerGlow%d" % int(sx), t + Vector3(0, 8.0, 6.0), Color(1.0, 0.55, 0.3), 1.6, 16.0, g)
	# Curtains: folds either side of the stage opening and a valance.
	for sx: float in [-1.0, 1.0]:
		for k in 5:
			var fx := sx * (15.5 + k * 0.85)
			_part(_cyl(0.5, 12.0, 0.45, 8), curtain, Transform3D(Basis.IDENTITY, c + Vector3(fx, 8.0, -6.8 + (k % 2) * 0.35)))
		_beam(c + Vector3(sx * 15.8, 6.0, -6.0), c + Vector3(sx * 19.0, 6.5, -6.2), 0.12, gold, 5)
	for k in 30:
		_part(_cyl(0.42, 2.2 + (k % 2) * 0.5, 0.42, 8), curtain, Transform3D(Basis.IDENTITY, c + Vector3(-18.0 + k * 1.24, 13.2 - (k % 2) * 0.25, -6.4)))
	# The marquee arch: a gold frame and a ring of bulbs.
	var arch: Array[Vector3] = []
	for i in 41:
		var t := float(i) / 40.0
		var a := PI * t
		arch.append(c + Vector3(-cos(a) * 19.0, 2.4 + sin(a) * 13.5, 8.4))
	for i in arch.size() - 1:
		_beam(arch[i], arch[i + 1], 0.35, gold, 6)
		_part(_sphere(0.22, 6), _bulb_m, Transform3D(Basis.IDENTITY, arch[i] + Vector3(0, 0, 0.32)))
	for sx: float in [-1.0, 1.0]:
		_part(_box(Vector3(1.0, 2.4, 1.0)), gold, Transform3D(Basis.IDENTITY, c + Vector3(sx * 19.0, 1.2, 8.4)))
	# Stars hanging over the stage, and a footlight strip.
	for k in 7:
		var sp := c + Vector3(-15.0 + k * 5.0, 10.5 + (k % 3) * 1.2, 2.0)
		_beam(sp, sp + Vector3(0, 14.0 - sp.y + c.y + 2.0, 0), 0.02, _mat(Color(0.1, 0.1, 0.1)), 3)
		_star_at(sp, Vector3(0, 0, 1), 0.9, _star_mat([Color(1.0, 0.8, 0.2), Color(0.75, 0.35, 1.0)][k % 2], 1.5), k * 0.3)
	for k in 26:
		_part(_sphere(0.16, 6), _bulb_m, Transform3D(Basis.IDENTITY, c + Vector3(-19.0 + k * 1.52, 2.15, 7.8)))


## Inside the arcade: hanging stars, pendant lamps over the road, a disco
## ball over the dance machine, neon trim on the cabinets, and tall
## windows onto the night trees.
func _arcade_dress(g: Node) -> void:
	var a := ARCADE
	var cord := _mat(Color(0.05, 0.05, 0.06), 0.8)
	var n := 0
	for _tries in 800:
		if n >= 46:
			break
		var x := rng.randf_range(a.position.x + 3.0, a.end.x - 3.0)
		var z := rng.randf_range(a.position.y + 3.0, a.end.y - 3.0)
		var y := rng.randf_range(6.2, 8.6)
		var col: Color = [Color(1.0, 0.8, 0.2), Color(0.7, 0.35, 1.0), Color(1.0, 0.35, 0.7)][n % 3]
		_beam(Vector3(x, y + 0.9, z), Vector3(x, 10.0, z), 0.02, cord, 3)
		_star_at(Vector3(x, y, z), Vector3(cos(n * 1.7), 0, sin(n * 1.7)), rng.randf_range(0.6, 1.1), _star_mat(col, 1.2), rng.randf() * 0.5)
		n += 1
	# Pendant lamps along both passes.
	var shade := _mat(Color(0.35, 0.12, 0.5), 0.35, 0.6)
	var bulb := _mat(Color(1.0, 0.8, 0.5), 0.3, 0.0, 6.0)
	for span in [["arcade_door", "glass_a"], ["svc_door", "front_exit"]]:
		var d := _nd(span[0], 8.0)
		var k := 0
		while d < _nd(span[1]) - 4.0:
			var f := _frame(d)
			var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * (_width_at(d) * 0.28 * (1.0 if k % 2 else -1.0))
			_beam(Vector3(p.x, 7.6, p.z), Vector3(p.x, 10.0, p.z), 0.03, cord, 3)
			_part(_cyl(0.2, 0.9, 1.1, 12), shade, Transform3D(Basis.IDENTITY, Vector3(p.x, 7.2, p.z)))
			_part(_sphere(0.3, 8), bulb, Transform3D(Basis.IDENTITY, Vector3(p.x, 6.75, p.z)))
			d += 11.0
			k += 1
	# The disco ball over the dance machine, throwing coloured specks.
	var dd := _nd("dance")
	var df := _frame(dd)
	var dp: Vector3 = (df[0] as Vector3) + (df[2] as Vector3) * (_width_at(dd) * 0.5 + 5.0)
	var ball := Vector3(dp.x, 7.4, dp.z)
	_beam(ball + Vector3(0, 1.2, 0), Vector3(ball.x, 10.0, ball.z), 0.04, cord, 3)
	_part(_sphere(1.3, 18), _mat(Color(0.85, 0.85, 0.9), 0.05, 1.0), Transform3D(Basis.IDENTITY, ball))
	for k in 70:
		var v := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
		_part(_box(Vector3(0.22, 0.22, 0.04)), _star_mat([Color(1.0, 1.0, 1.0), Color(0.6, 0.8, 1.0), Color(1.0, 0.6, 0.9)][k % 3], 3.0), Transform3D(Basis.looking_at(v, Vector3.UP if absf(v.y) < 0.95 else Vector3.FORWARD), ball + v * 1.31))
	_light("DiscoPink", ball + Vector3(0, -1.5, 0), Color(1.0, 0.35, 0.8), 1.6, 14.0, g)
	# Neon trim on the cabinets, claws with teddies.
	for cab in _cabs:
		var kind: String = cab[0]
		var p: Vector3 = cab[1]
		var b: Basis = cab[2]
		var sz: Vector3 = cab[3]
		var col: Color = [Color(1.0, 0.3, 0.85), Color(0.25, 0.9, 1.0), Color(0.7, 0.4, 1.0), Color(1.0, 0.75, 0.2)][int(absf(p.x + p.z)) % 4]
		var m := _star_mat(col, 3.5)
		if kind == "claw":
			for cx: float in [-0.5, 0.5]:
				for cz: float in [-0.5, 0.5]:
					_part(_box(Vector3(0.07, 2.1, 0.07)), m, Transform3D(b, p + b * Vector3(cx * sz.x, 2.65, cz * sz.z)))
			for k in 4:
				_teddy(p + b * Vector3(-0.7 + (k % 2) * 1.4, 1.75, -0.4 + (k / 2) * 0.8), 0.28, [Color(0.85, 0.6, 0.35), Color(0.95, 0.5, 0.65)][k % 2], b)
		elif kind != "pinball":
			for sx: float in [-0.5, 0.5]:
				_part(_box(Vector3(0.06, sz.y - 0.4, 0.06)), m, Transform3D(b, p + b * Vector3(sx * sz.x, sz.y * 0.5, -sz.z * 0.5 - 0.03)))
	# Tall windows on the side walls: night sky and dark trees outside.
	var view := ShaderMaterial.new()
	view.shader = load("res://shaders/window_view.gdshader")
	view.set_shader_parameter("sky_top", Color(0.04, 0.05, 0.16))
	view.set_shader_parameter("sky_low", Color(0.2, 0.18, 0.42))
	view.set_shader_parameter("leaf_lo", Color(0.01, 0.015, 0.03))
	view.set_shader_parameter("leaf_hi", Color(0.05, 0.08, 0.14))
	var frame := _mat(Color(0.12, 0.08, 0.16), 0.5, 0.3)
	for spec in [[a.end.x - 0.65, -1.0, [-26.0, -56.0, -68.0, -96.0]], [a.position.x + 0.65, 1.0, [-46.0, -58.0, -94.0]]]:
		var wx: float = spec[0]
		var inward: float = spec[1]
		for wz: float in spec[2]:
			var face := Basis.looking_at(Vector3(-inward, 0, 0), Vector3.UP)   # quad faces +Z: turn it inward
			var q := QuadMesh.new()
			q.size = Vector2(6.0, 6.5)
			_part(q, view, Transform3D(Basis(Vector3.UP, PI * 0.5 * inward), Vector3(wx, 4.6, wz)))
			for k in 3:
				_part(_box(Vector3(0.2, 6.9, 0.25)), frame, Transform3D(face, Vector3(wx + inward * 0.05, 4.6, wz - 3.0 + k * 3.0)))
			for y: float in [1.35, 4.6, 7.85]:
				_part(_box(Vector3(0.2, 0.25, 6.2)), frame, Transform3D(Basis.IDENTITY, Vector3(wx + inward * 0.05, y, wz)))


## Clearance from every road sample, the open stretches (the way into the
## ball pit) too: _road_clear leaves those out.
var _any_samples: Array = []
func _clear_any(x: float, z: float) -> float:
	if _any_samples.is_empty():
		_any_samples = _all_samples()
	var best := 9999.0
	for smp in _any_samples:
		var q: Vector3 = smp.p
		best = minf(best, Vector2(q.x - x, q.z - z).length() - float(smp.w) * 0.5)
	return best


## Netting round the ball pit, on striped posts (gaps where the road is).
func _pit_netting() -> void:
	var net := ShaderMaterial.new()
	net.shader = load("res://shaders/net.gdshader")
	var posts := [_mat(Color(0.95, 0.75, 0.15), 0.6), _mat(Color(0.45, 0.18, 0.62), 0.6)]
	var corners := [Vector3(PIT.position.x, 0, PIT.position.y), Vector3(PIT.end.x, 0, PIT.position.y), Vector3(PIT.end.x, 0, PIT.end.y), Vector3(PIT.position.x, 0, PIT.end.y)]
	var k := 0
	for i in 4:
		var a: Vector3 = corners[i]
		var b: Vector3 = corners[(i + 1) % 4]
		var l := a.distance_to(b)
		var nseg := int(ceil(l / 4.0))
		for j in nseg:
			var p0 := a.lerp(b, float(j) / nseg)
			var p1 := a.lerp(b, float(j + 1) / nseg)
			var mid := (p0 + p1) * 0.5
			# Clear of the road along the whole panel (Rauel, Oct 10: checking
			# only its middle and start let panels end out over the road).
			var near_road := false
			for t in 9:
				var sp := p0.lerp(p1, t / 8.0)
				if _clear_any(sp.x, sp.z) < 1.5:
					near_road = true
			if near_road:
				continue
			_part(_cyl(0.16, 3.4, 0.16, 8), posts[k % 2], Transform3D(Basis.IDENTITY, p0 + Vector3(0, 1.7, 0)))
			_part(_sphere(0.24, 8), posts[(k + 1) % 2], Transform3D(Basis.IDENTITY, p0 + Vector3(0, 3.45, 0)))
			var q := QuadMesh.new()
			q.size = Vector2(p0.distance_to(p1), 3.0)
			var dir := (p1 - p0).normalized()
			_part(q, net, Transform3D(Basis(dir, Vector3.UP, dir.cross(Vector3.UP)), mid + Vector3(0, 1.75, 0)))
			_beam(p0 + Vector3(0, 3.25, 0), p1 + Vector3(0, 3.25, 0), 0.06, posts[1], 4)
			k += 1
