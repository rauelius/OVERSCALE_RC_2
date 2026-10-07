extends "res://tools/track_kit.gd"
## Track: Meriden Square (Meriden, CT), from the Connecticut track bible.
## A fading shopping mall. The patched parking lot → in through a
## department store (slick tile) → the main concourse (an electronics-store
## shortcut) → center court: round the dry fountain, or up the ramp over it
## → the food court (tables, chairs, a runaway cart) → up the dead
## escalators (two flights, a drop between) → the dark upper level → down
## the tight service spiral round the elevator core → the loading dock →
## the utility tunnel under the building → out into the daylight.
## Run: godot --headless --path . --script res://tools/build_meriden_square.gd

const UP_Y := 14.0
const CORE := Vector2(-115, -122)
const CORE_R := 10.0
var upper_route: Dictionary
var right_flight: Dictionary
var shortcut: Dictionary


func _configure() -> void:
	OUT = "res://scenes/tracks/meriden_square.tscn"
	TRACK_ID = "meriden_square"
	TRACK_NAME = "Meriden Square"
	MUSIC = "mall"
	KILL_HEIGHT = -14.0
	USE_TERRAIN = false
	SKY = {"top": Color(0.42, 0.45, 0.55), "horizon": Color(0.82, 0.74, 0.66), "ground": Color(0.25, 0.24, 0.24), "saturation": 0.95}
	SUN = {"color": Color(1.0, 0.85, 0.7), "energy": 0.9, "rot": Vector3(-22, 230, 0)}
	LOOK = {"sky": "rural_asphalt_road", "warmth": 0.3, "haze": 0.0005}
	AMBIENT = 0.7
	FOG = {"color": Color(0.7, 0.68, 0.66), "density": 0.0005}
	CHECKPOINTS = ["start", "store", "concourse", "court", "food", "esc_top", "upper", "upper_end", "dock", "tunnel"]
	PADS = [["lot", 0.0, 0.0], ["store", 10.0, 0.0], ["upper", -40.0, 0.0], ["tunnel_out", 20.0, 0.0], ["start", -40.0, 0.0]]
	ITEM_ROWS = [[0, 1, 0.45], [2, 3, 0.55], [4, 5, 0.15], [6, 7, 0.4], [9, 0, 0.6]]
	AMBIENCE_SPOTS = []
	WIND_DB = -26.0
	ROAD_SIDE_COLOR = Color(0.55, 0.53, 0.5)


# ---------------------------------------------------------------- route
func _ring(c: Vector2, r: float, a0: float, a1: float, step: float, y0: float, y1: float, w: float, style: int, mid_name: String, end_name: String, fill := 0, bar := 3) -> void:
	var n := int(absf(a1 - a0) / step)
	for i in range(1, n + 1):
		var k := float(i) / n
		var a := deg_to_rad(lerpf(a0, a1, k))
		var nm := end_name if i == n else (mid_name if i == n / 2 else "")
		_pt(c.x + r * cos(a), lerpf(y0, y1, k), c.y + r * sin(a), w, style, nm, 0, fill, bar)

func _route() -> void:
	# The parking lot: wide, patched, the fastest part of the lap.
	_pt(90, 0, 175, 26, 6)
	_pt(40, 0, 190, 26, 6, "start")
	_pt(-40, 0, 195, 26, 6)
	_pt(-110, 0, 180, 26, 6, "lot")
	_pt(-150, 0, 140, 22, 6)
	_pt(-152, 0, 95, 18, 6, "store_door")
	# The department store: big, dim, slick tile.
	_pt(-152, 0, 62, 18, 10, "store")
	_pt(-150, 0, 0, 18, 10)
	_pt(-152, 0, -36, 17, 10)
	# The main concourse, bending north round a big planter.
	_pt(-140, 0, -62, 16, 10)
	_pt(-112, 0, -70, 16, 10, "concourse")
	_pt(-76, 0, -71, 16, 10, "sc_from", 0, 1, 1)
	_pt(-40, 0, -86, 16, 10)
	_pt(-8, 0, -84, 16, 10, "", 0, 1, 1)
	_pt(22, 0, -71, 16, 10, "sc_to", 0, 1, 1)
	_pt(58, 0, -70, 18, 10, "court_in", 0, 1, 2)
	# Center court: the lower route round the south side of the fountain.
	_pt(82, 0, -54, 15, 10, "", 0, 1, 2)
	_pt(102, 0, -49, 15, 10, "court")
	_pt(122, 0, -54, 15, 10, "", 0, 1, 2)
	_pt(142, 0, -70, 18, 10, "court_out", 0, 1, 2)
	# The food court: weave between the tables.
	_pt(168, 0, -74, 20, 10, "food")
	_pt(196, 0, -60, 18, 10)
	_pt(216, 0, -82, 18, 10)
	_pt(204, 0, -106, 16, 10, "", 0, 1, 1)
	_pt(190, 0, -120, 10, 10, "esc_in", 0, 1, 1)
	# The dead escalator (left flight).
	_pt(190, 0.2, -128, 6, 17, "esc", 0, 0)
	_pt(190, UP_Y - 0.2, -166, 6, 17, "", 0, 0, 1)
	_pt(192, UP_Y, -176, 12, 10, "esc_top", 0, 0, 1)
	# The upper level: darker, flowing.
	_pt(178, UP_Y, -186, 14, 10, "", 0, 0, 1)
	_pt(150, UP_Y, -170, 14, 10, "", 0, 0)
	_pt(90, UP_Y, -150, 14, 10, "upper", 0, 0)
	_pt(30, UP_Y, -158, 14, 10, "", 0, 0)
	_pt(-30, UP_Y, -145, 14, 10, "", 0, 0)
	_pt(-80, UP_Y, -112, 12, 10, "", 0, 0)
	_pt(-100, UP_Y, -112, 9, 13, "upper_end", 0, 0, 2)
	# The service spiral round the elevator core: two tight turns down.
	_ring(CORE, CORE_R, 90.0, 810.0, 15.0, UP_Y, 0.0, 8.0, 13, "spiral", "spiral_out", 0, 2)
	R[R.size() - 1].bar = 1   # the service area's right side is glass (see _glass_corners)
	# The loading dock and the utility tunnel under the building.
	_pt(-134, 0, -113, 9, 13, "", 0, 0)
	_pt(-145, 0, -130, 10, 13, "", 0, 0)
	_pt(-140, 0, -155, 14, 13, "dock", 0, 0)
	_pt(-100, 0, -166, 14, 13, "", 0, 0)
	_pt(-62, -1, -166, 11, 13, "", 0, 0)
	_pt(-30, -6, -165, 10, 13, "tunnel", 0, 0)
	_pt(0, -6, -140, 10, 13, "", 0, 0)
	_pt(20, -6, -60, 10, 13, "", 0, 0)
	_pt(30, -6, 20, 10, 13, "", 0, 0)
	_pt(42, -5, 70, 10, 13, "", 0, 0)
	_pt(58, -1, 108, 14, 6, "tunnel_out", 0, 0)
	_pt(78, 0, 145, 22, 6)
	_close()
	# Everything sits on floors (the tunnel runs under them), so no road
	# is filled down to the ground.
	for c in R:
		c.fill = 0


func _side_roads() -> void:
	# Up the ramp over the fountain (longer, cleaner, faster).
	var u: Array = []
	# Flush with the floor where it leaves and rejoins the main road (no
	# curb to catch on), solid underneath in between.
	_sp(u, 58, 0.04, -70, 14, 10, "", 0, 0, 0)
	_sp(u, 66, 0.04, -77, 12, 10, "", 0, 0, 2)
	_sp(u, 78, 2.5, -90, 11, 10, "", 0, 1, 3)
	_sp(u, 90, 6, -97, 11, 10, "mezz_a", 0, 1)
	_sp(u, 114, 6, -97, 11, 10, "mezz_b", 0, 1)
	_sp(u, 126, 2.5, -90, 11, 10, "", 0, 1, 1)
	_sp(u, 136, 0.04, -77, 12, 10, "", 0, 0, 0)
	_sp(u, 142, 0.04, -70, 14, 10, "", 0, 0, 0)
	upper_route = _side_road("FountainRamp", u)
	# The right-hand escalator flight.
	var e: Array = []
	_sp(e, 200, 0.05, -112, 8, 10, "", 0, 0, 0)
	_sp(e, 200, 0.2, -128, 6, 17, "", 0, 0)
	_sp(e, 200, UP_Y - 0.2, -166, 6, 17, "", 0, 0, 2)
	_sp(e, 194, UP_Y + 0.04, -178, 8, 10, "", 0, 0, 0)
	right_flight = _side_road("RightEscalator", e)
	# Through the old electronics store (straight, narrow, shelves).
	var s: Array = []
	_sp(s, -76, 0.04, -71, 8, 10, "", 0, 0, 0)
	_sp(s, -60, 0, -58, 6, 10, "shop_a", 0, 0, 0)
	_sp(s, -26, 0, -58, 6, 10, "shop_b", 0, 0, 0)
	_sp(s, -8, 0, -60, 6, 10, "", 0, 0, 0)
	_sp(s, 22, 0.04, -71, 8, 10, "", 0, 0, 0)
	shortcut = _side_road("ElectronicsShortcut", s)


# ---------------------------------------------------------------- features
func _features() -> void:
	_floors()
	_lot()
	_department_store()
	_concourse()
	_center_court()
	_food_court()
	_escalators()
	_upper_level()
	_service_spiral()
	_back_of_house()
	_glass_corners()


## Glass safety walls where the road used to just end in a drop: each knock
## cracks it, the fifth breaks it and you go through - at the top of the
## escalators into the fountain below (back to the foot of the escalator),
## and after the service spiral into the building site's tar (stuck, then
## back to the last checkpoint). The glass is put back a few seconds later.
func _glass_corners() -> void:
	var g := _group("GlassWalls")
	var esc_base := _xform_on(_nd("esc_in", -6.0), 0.0, 0.6)
	# 1. The corner after the escalator, out over the floor below.
	var w1 := _glass_wall("UpperGlass", _nd("esc_top", -2.0), _nd("esc_top", 20.0), 1.0, g)
	var o1: Vector3 = w1[1]
	var m1: Vector3 = w1[0]
	var land := Vector3(m1.x, 0.0, m1.z) + o1 * 13.0
	_solid_cyl("FountainBasin", 7.5, 0.9, land + Vector3(0, 0.45, 0), _mat(Color(0.82, 0.8, 0.76), 0.6), g)
	_own(_mi("FountainWater", _cyl(7.0, 0.1, -1.0, 32), _mat(Color(0.35, 0.6, 0.85, 0.75), 0.05, 0.2), Transform3D(Basis.IDENTITY, land + Vector3(0, 0.95, 0))), g)
	var jet := CPUParticles3D.new()
	jet.amount = 60
	jet.lifetime = 1.4
	jet.direction = Vector3.UP
	jet.spread = 8.0
	jet.initial_velocity_min = 9.0
	jet.initial_velocity_max = 11.0
	jet.gravity = Vector3(0, -12, 0)
	var dm := SphereMesh.new()
	dm.radius = 0.15
	dm.height = 0.3
	dm.material = _mat(Color(0.75, 0.88, 1.0, 0.6), 0.1)
	jet.mesh = dm
	_emitter("FountainJet", jet, land + Vector3(0, 1.0, 0), g)
	var dz := Area3D.new()
	dz.name = "IntoTheFountain"
	dz.set_script(load("res://scripts/drop_reset.gd"))
	dz.set("size", Vector3(40.0, UP_Y - 1.5, 40.0))
	dz.set("kind", "fountain")
	dz.set("reset_to", esc_base)
	dz.position = Vector3(m1.x, (UP_Y - 1.5) * 0.5 - 0.5, m1.z) + o1 * 18.0
	_own(dz, g)
	# 2. The open side of the service area after the spiral: the building
	# site, and its tar.
	var w2 := _glass_wall("ServiceGlass", _nd("spiral_out", 1.0), _nd("spiral_out", 17.0), 1.0, g)
	var o2: Vector3 = w2[1]
	var m2: Vector3 = w2[0]
	var pit := Vector3(m2.x, 0.0, m2.z) + o2 * 11.0
	var tar := _mat(Color(0.02, 0.02, 0.025), 0.45)
	tar.metallic_specular = 0.2   # glossy, but black (a mirror finish just reflects the grey ceiling)
	_own(_mi("TarPit", _box(Vector3(16.0, 0.12, 14.0)), tar, Transform3D(Basis.looking_at(o2, Vector3.UP), pit + Vector3(0, 0.2, 0))), g)
	for k in 8:
		var a := TAU * k / 8.0
		var cp := pit + Vector3(cos(a) * 9.5, 0, sin(a) * 8.5)
		_own(_mi("Cone", _cyl(0.05, 0.9, 0.35, 10), _mat(Color(1.0, 0.45, 0.05), 0.5), Transform3D(Basis.IDENTITY, cp + Vector3(0, 0.45, 0))), g)
	_own(_mi("Barrel", _cyl(0.6, 1.6, -1.0, 12), _mat(Color(0.95, 0.5, 0.1), 0.6), Transform3D(Basis.IDENTITY, pit + o2 * 9.0 + Vector3(2.0, 0.8, 0))), g)
	_label("WET TAR · KEEP OUT", pit + Vector3(0, 3.0, 0) - o2 * 7.5, -o2, 60, Color(1.0, 0.8, 0.2), g)
	var tz := Area3D.new()
	tz.name = "IntoTheTar"
	tz.set_script(load("res://scripts/drop_reset.gd"))
	tz.set("size", Vector3(17.0, 3.0, 15.0))
	tz.set("kind", "tar")
	tz.transform = Transform3D(Basis.looking_at(o2, Vector3.UP), pit + Vector3(0, 1.0, 0))
	_own(tz, g)


## A glass wall along a main-road edge from d0 to d1 (side +1 right / -1
## left). Returns [middle point, outward direction].
func _glass_wall(node_name: String, d0: float, d1: float, side: float, parent: Node) -> Array:
	var body := StaticBody3D.new()
	body.name = node_name
	body.set_script(load("res://scripts/glass_wall.gd"))
	var glass := _mat(Color(0.7, 0.88, 0.95, 0.32), 0.05, 0.3)
	var frame := _mat(Color(0.75, 0.77, 0.8), 0.3, 0.7)
	var pts := _edge_points(d0, d1, side, 0.35)
	var mid: Vector3 = pts[pts.size() / 2]
	var f := _frame((d0 + d1) * 0.5)
	var outward: Vector3 = (f[2] as Vector3) * side
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var flat := Vector3(b.x - a.x, 0.0, b.z - a.z)
		if flat.length() < 0.3:
			continue
		var xf := Transform3D(Basis.looking_at(flat.normalized(), Vector3.UP), Vector3((a.x + b.x) * 0.5, minf(a.y, b.y) + 1.4, (a.z + b.z) * 0.5))
		var size := Vector3(0.25, 3.2, flat.length() + 0.12)
		var cs := CollisionShape3D.new()
		cs.name = "Panel%dCol" % i
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		cs.transform = xf
		body.add_child(cs)
		var mi := MeshInstance3D.new()
		mi.name = "Panel%d" % i
		mi.mesh = _box(size)
		mi.material_override = glass
		mi.transform = xf
		body.add_child(mi)
		# A steel post at each join (not part of the glass).
		_own(_mi("GlassPost", _box(Vector3(0.3, 3.4, 0.3)), frame, Transform3D(Basis.IDENTITY, Vector3(a.x, a.y + 1.5, a.z))), parent)
	body.set("outward", outward)
	_own(body, parent)
	_own_rec(body)
	return [mid, outward]


## The mall's ground floor (so nothing between the roads is a hole), with
## openings where the tunnel dives under and under the escalators.
func _floors() -> void:
	var g := _group("Floors")
	# The building: outer walls and a roof over the whole interior.
	var outer := _mat(Color(0.66, 0.62, 0.56), 0.9)
	_solid_box("WallNorth", Vector3(470, 32, 2), Transform3D(Basis.IDENTITY, Vector3(22, 15, -205)), outer, g)
	_solid_box("WallWest", Vector3(2, 32, 250), Transform3D(Basis.IDENTITY, Vector3(-208, 15, -80)), outer, g)
	_solid_box("WallEast", Vector3(2, 32, 250), Transform3D(Basis.IDENTITY, Vector3(252, 15, -80)), outer, g)
	_solid_box("WallSouthEast", Vector3(10, 32, 2), Transform3D(Basis.IDENTITY, Vector3(247, 15, 45)), outer, g)
	_own(_mi("Roof", _box(Vector3(462, 1.0, 252)), _mat(Color(0.4, 0.4, 0.42)), Transform3D(Basis.IDENTITY, Vector3(22, 31.5, -80))), g)
	var tile := _mat(Color(0.62, 0.58, 0.5), 0.4)
	for ix in range(-10, 13):
		for iz in range(-10, 3):
			var c := Vector3(ix * 20.0, -0.25, iz * 20.0 + 10.0 - 10.0)
			if c.x > -80.0 and c.x < -20.0 and c.z > -185.0 and c.z < -145.0:
				continue   # the tunnel ramp
			if c.x > 175.0 and c.x < 215.0 and c.z > -175.0 and c.z < -120.0:
				continue   # under the escalators
			if c.z > 44.0:
				continue
			_solid_box("Floor", Vector3(20, 0.4, 20), Transform3D(Basis.IDENTITY, c), tile, g, "tile")


func _store_mat(i: int) -> StandardMaterial3D:
	var cols := [Color(0.75, 0.68, 0.55), Color(0.55, 0.6, 0.62), Color(0.7, 0.5, 0.45), Color(0.6, 0.62, 0.5), Color(0.68, 0.66, 0.7)]
	return _mat(cols[i % cols.size()], 0.8)

func _fluorescent(prefix: String, d0: float, d1: float, height: float, parent: Node, every := 9.0, light_every := 3, energy := 1.3, color := Color(0.92, 0.96, 1.0)) -> void:
	var d := d0
	var k := 0
	var strip := _mat(color, 0.3, 0.0, 2.4)
	while d < d1:
		_own(_mi(prefix + "Strip%d" % k, _box(Vector3(4.5, 0.15, 0.5)), strip, _xform_on(d, 0.0, height - 0.2)), parent)
		if k % light_every == 0:
			_light(prefix + "Light%d" % k, _xform_on(d, 0.0, height - 1.5).origin, color, energy, 16.0, parent)
		d += every
		k += 1


func _lot() -> void:
	var g := _group("ParkingLot")
	# The lot surface: solid tiles everywhere except over the tunnel exit.
	var asphalt := _mat(Color(0.2, 0.2, 0.21), 0.95)
	for ix in range(-12, 13):
		for iz in range(0, 9):
			var c := Vector3(ix * 20.0, -0.2, 60.0 + iz * 20.0 + 10.0)
			if c.x > 20.0 and c.x < 90.0 and c.z < 135.0:
				continue   # the tunnel comes up here
			_solid_box("Lot", Vector3(20, 0.3, 20), Transform3D(Basis.IDENTITY, c), asphalt, g)
	# Faded parking lines, lamp posts, cart corrals, medians.
	var line := _mat(Color(0.75, 0.72, 0.6), 0.9)
	for row in 3:
		for k in 22:
			var x := -210.0 + k * 9.0
			var z := 120.0 + row * 45.0
			if absf(z - 190.0) < 18.0 or (x > 20.0 and x < 90.0 and z < 135.0):
				continue
			_own(_mi("Line", _box(Vector3(0.25, 0.05, 6.0)), line, Transform3D(Basis.IDENTITY, Vector3(x, 0.03, z))), g)
	for k in 10:
		var lp := Vector3(-200.0 + k * 42.0, 0, 150.0 + (k % 2) * 70.0)
		_own(_mi("LampPost", _cyl(0.3, 12.0), _mat(Color(0.35, 0.35, 0.37)), Transform3D(Basis.IDENTITY, lp + Vector3(0, 6, 0))), g)
		_own(_mi("Lamp", _box(Vector3(2.0, 0.5, 1.0)), _mat(Color(1.0, 0.85, 0.6), 0.3, 0.0, 2.0), Transform3D(Basis.IDENTITY, lp + Vector3(0.8, 12, 0))), g)
	for k in 5:
		var cp := Vector3(-180.0 + k * 70.0, 0, 228.0)
		_own(_mi("CartCorral", _box(Vector3(3, 1.2, 9)), _mat(Color(0.6, 0.62, 0.65), 0.4, 0.6), Transform3D(Basis.IDENTITY, cp + Vector3(0, 0.6, 0))), g)
	# Potholes and patches on the lot road.
	var d := _nd("start", -60.0)
	while d < _nd("store_door", -10.0):
		if rng.randf() < 0.5:
			_pothole(_xform_on(d, rng.randf_range(-8.0, 8.0), 0.0).origin, rng.randf_range(1.1, 1.7), false, g)
		d += 16.0
	# The recurring runaway shopping cart in the lot.
	_cart(_xform_on(_nd("lot", 10.0), -12.0, 0.0).origin, _xform_on(_nd("lot", 10.0), 12.0, 0.0).origin, g, "LotCart", 3.0)
	# The building's face: the anchor store and the mall front.
	_solid_box("MallFront", Vector3(330, 22, 40), Transform3D(Basis.IDENTITY, Vector3(80, 11, 25)), _mat(Color(0.72, 0.66, 0.58)), g)
	# The anchor store's front, with the doorway the road goes through.
	_solid_box("AnchorWestA", Vector3(38, 18, 4), Transform3D(Basis.IDENTITY, Vector3(-184, 9, 47)), _mat(Color(0.82, 0.78, 0.7)), g)
	_solid_box("AnchorWestB", Vector3(40, 18, 4), Transform3D(Basis.IDENTITY, Vector3(-118, 9, 47)), _mat(Color(0.82, 0.78, 0.7)), g)
	_solid_box("AnchorDoorTop", Vector3(26, 8, 4), Transform3D(Basis.IDENTITY, Vector3(-152, 14, 47)), _mat(Color(0.82, 0.78, 0.7)), g)
	_label("HALLORAN'S", Vector3(-150, 14, 48.5), Vector3(0, 0, 1), 260, Color(0.85, 0.2, 0.2), g)
	_label("MERIDEN SQUARE", Vector3(80, 18, 45.5), Vector3(0, 0, 1), 320, Color(1, 0.95, 0.85), g)
	_own(_mi("Pylon", _box(Vector3(4, 26, 2)), _mat(Color(0.4, 0.4, 0.45)), Transform3D(Basis.IDENTITY, Vector3(130, 13, 215))), g)
	_label("MERIDEN SQUARE", Vector3(130, 24, 216.1), Vector3(0, 0, 1), 90, Color(1, 0.9, 0.6), g)
	# Old garden-center fencing.
	for k in 8:
		_own(_mi("GardenFence", _box(Vector3(6, 3, 0.1)), _mat(Color(0.5, 0.52, 0.5, 0.6), 0.5, 0.6), Transform3D(Basis.IDENTITY, Vector3(-215.0 + k * 6.0, 1.5, 70))), g)


func _cart(a: Vector3, b: Vector3, parent: Node, node_name: String, spd := 4.0) -> void:
	var m := Node3D.new()
	m.name = node_name
	m.set_script(load("res://scripts/mover.gd"))
	m.set("from", a)
	m.set("to", b)
	m.set("speed", spd)
	var cart := Node3D.new()
	cart.name = "Cart"
	cart.add_child(_mi("Basket", _box(Vector3(1.2, 0.9, 1.8)), _mat(Color(0.7, 0.72, 0.75), 0.3, 0.8), Transform3D(Basis.IDENTITY, Vector3(0, 1.0, 0))))
	cart.add_child(_mi("Handle", _box(Vector3(1.3, 0.1, 0.1)), _mat(Color(0.8, 0.1, 0.1)), Transform3D(Basis.IDENTITY, Vector3(0, 1.6, 0.95))))
	for wx: float in [-0.5, 0.5]:
		for wz: float in [-0.75, 0.75]:
			cart.add_child(_mi("Wheel", _sphere(0.15, 6), _mat(Color(0.1, 0.1, 0.1)), Transform3D(Basis.IDENTITY, Vector3(wx, 0.15, wz))))
	m.add_child(cart)
	_own(m, parent)


func _department_store() -> void:
	var g := _group("DepartmentStore")
	var wall := _mat(Color(0.7, 0.66, 0.6))
	var d0 := _nd("store_door", -2.0)
	var d1 := _nd("concourse", -14.0)
	# A big dim room: walls well back from the road, clutter in between.
	_edge_walls("StoreWallL", d0, d1, -1.0, 9.0, wall, g, 14.0, 1.5, 1.0)
	_edge_walls("StoreWallR", d0, d1, 1.0, 9.0, wall, g, 14.0, 1.5, 1.0)
	_ceiling("StoreCeiling", d0, d1, 9.0, _mat(Color(0.45, 0.43, 0.42)), g, 16.0)
	_fluorescent("Store", d0, d1, 9.0, g, 10.0, 2, 1.0)
	var d := d0 + 8.0
	var k := 0
	while d < d1 - 6.0:
		for s: float in [-1.0, 1.0]:
			var x := _xform_on(d, s * (_width_at(d) * 0.5 + 5.0), 0.0)
			if k % 3 == 0:
				_solid_box("Checkout%d" % k, Vector3(3, 1.2, 5), Transform3D(x.basis, x.origin + Vector3(0, 0.6, 0)), _mat(Color(0.6, 0.5, 0.4)), g)
			else:
				_solid_box("Display%d" % k, Vector3(4, 1.6, 4), Transform3D(x.basis, x.origin + Vector3(0, 0.8, 0)), _store_mat(k), g)
			for r in 2:
				_prop("box", (x.origin + x.basis.z * (r * 2.0 - 1.0) * 3.0 + x.basis.x * s * 3.0), Vector3(1.2, 1.8, 0.5), Color(0.5, 0.5, 0.55), g)   # rolling racks
			var col := _xform_on(d, s * (_width_at(d) * 0.5 + 1.0), 0.0).origin
			_solid_cyl("Column%d" % k, 0.7, 9.0, col + Vector3(0, 4.5, 0), _mat(Color(0.8, 0.78, 0.74)), g)
			k += 1
		d += 14.0
	_audio_zone("Store", Vector3(-151, 4, 12), Vector3(40, 10, 110), ["echo"], g)


func _concourse() -> void:
	var g := _group("Concourse")
	var d0 := _nd("concourse", -14.0)
	var d1 := _nd("court_in", -6.0)
	# Storefronts both sides: glass fronts, metal gates, signs. The south
	# side breaks for the electronics store the shortcut goes through.
	var sa := _nd("sc_from", -2.0)
	var sb := _nd("sc_to", 2.0)
	for side: float in [-1.0, 1.0]:
		_edge_walls("ShopsA%d" % int(side), d0, (sa if side > 0.0 else d1), side, 12.0, _store_mat(int(side) + 3), g, 0.4, 1.2, 1.0)
		if side > 0.0:
			_edge_walls("ShopsB", sb, d1, side, 12.0, _store_mat(2), g, 0.4, 1.2, 1.0)
	var d := d0
	var k := 0
	var signs := ["SHOES", "GAMES", "CARDS", "TOYS", "BOOKS", "PRETZELS", "PHONES", "CANDLES", "MUSIC", "VIDEO"]
	while d < d1:
		for side: float in [-1.0, 1.0]:
			if side > 0.0 and d > sa and d < sb:
				continue
			var f := _frame(d)
			var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * side * (_width_at(d) * 0.5 + 0.35)
			var face := -(f[2] as Vector3) * side
			var b := Basis.looking_at(-face, Vector3.UP)
			var closed := rng.randf() < 0.45
			_own(_mi("Front%d" % k, _box(Vector3(9.0, 4.0, 0.12)), _mat(Color(0.5, 0.52, 0.55) if closed else Color(0.65, 0.8, 0.85, 0.45), 0.3, 0.6), Transform3D(b, p + Vector3(0, 2.2, 0))), g)
			_label(signs[k % signs.size()] if not closed else "FOR LEASE", p + Vector3(0, 5.3, 0) + face * 0.1, face, 36, Color(1, 0.9, 0.6) if not closed else Color(0.8, 0.8, 0.8), g)
			k += 1
		d += 11.0
	# Benches, planters and kiosks; the big planter the road bends round.
	_solid_box("BigPlanter", Vector3(26, 1.4, 10), Transform3D(Basis(Vector3.UP, 0.15), Vector3(-36, 0.7, -66)), _mat(Color(0.5, 0.4, 0.3)), g)
	for t in 5:
		_own(_mi("Shrub", _sphere(1.6, 8), _mat(Color(0.25, 0.4, 0.2)), Transform3D(Basis.IDENTITY, Vector3(-46.0 + t * 5.0, 2.2, -66))), g)
	for t in 3:
		var bp := _xform_on(_nd("concourse", 20.0 + t * 30.0), (-1.0 if t % 2 == 0 else 1.0) * (_width_at(_nd("concourse")) * 0.5 - 1.4), 0.0)
		_prop("box", bp.origin, Vector3(3.0, 0.9, 0.8), Color(0.4, 0.3, 0.22), g)   # benches
	# Skylights high above (the upper level runs along the north side).
	_fluorescent("Concourse", d0, d1, 12.0, g, 11.0, 2, 1.2)
	_own(_mi("Skylight", _box(Vector3(190, 0.3, 30)), _mat(Color(0.75, 0.8, 0.7, 0.5), 0.2), Transform3D(Basis.IDENTITY, Vector3(-40, 28, -72))), g)
	# The electronics store: shelves either side of a narrow aisle.
	var sc: Curve3D = shortcut.path.curve
	var a := _snd(shortcut, "shop_a", -6.0)
	var b2 := _snd(shortcut, "shop_b", 8.0)
	var ds := a
	k = 0
	while ds < b2:
		var fr := _frame_on(sc, ds)
		var fwd := Vector3(fr[1].x, 0, fr[1].z).normalized()
		for side: float in [-1.0, 1.0]:
			var sp: Vector3 = (fr[0] as Vector3) + (fr[2] as Vector3) * side * 4.2
			_solid_box("Shelf%d" % k, Vector3(1.6, 3.2, 3.6), Transform3D(Basis.looking_at(fwd, Vector3.UP), sp + Vector3(0, 1.6, 0)), _mat(Color(0.3, 0.3, 0.35)), g)
			_own(_mi("TVs%d" % k, _box(Vector3(0.2, 1.2, 3.0)), _mat(Color(0.2, 0.4, 0.9), 0.2, 0.0, 1.5), Transform3D(Basis.looking_at(fwd, Vector3.UP), sp + Vector3(0, 2.2, 0) - (fr[2] as Vector3) * side * 0.9)), g)
			k += 1
		ds += 3.8
	_label("ELECTRONICS · CLOSING SALE", _frame_on(sc, a)[0] + Vector3(0, 5, 0), -(_frame_on(sc, a)[1] as Vector3), 60, Color(1, 0.4, 0.3), g)
	_audio_zone("Concourse", Vector3(-40, 6, -72), Vector3(200, 14, 34), ["echo", "hush"], g)


func _center_court() -> void:
	var g := _group("CenterCourt")
	var c := Vector3(102, 0, -72)
	# The dry fountain: a stone ring with an empty basin and a dead jet.
	_solid_cyl("FountainRim", 9.0, 1.4, c + Vector3(0, 0.7, 0), _mat(Color(0.65, 0.6, 0.55)), g)
	_own(_mi("Basin", _cyl(8.2, 0.2, -1.0, 24), _mat(Color(0.45, 0.48, 0.5)), Transform3D(Basis.IDENTITY, c + Vector3(0, 1.45, 0))), g)
	_own(_mi("Jet", _cyl(0.6, 4.0, 0.3), _mat(Color(0.6, 0.6, 0.62), 0.3, 0.6), Transform3D(Basis.IDENTITY, c + Vector3(0, 3.4, 0))), g)
	# Kiosks cluttering the lower route.
	for k in 4:
		var kp := _xform_on(_nd("court", -24.0 + k * 16.0), (-1.0 if k % 2 == 0 else 1.0) * 3.5, 0.0).origin
		_solid_box("Kiosk%d" % k, Vector3(2.2, 2.4, 2.2), Transform3D(Basis(Vector3.UP, k * 0.6), kp + Vector3(0, 1.2, 0)), _mat(FUN[k % FUN.size()], 0.5), g)
	# The mezzanine ramp: railings, and the drop to the floor below.
	var uc: Curve3D = upper_route.path.curve
	var u0 := _snd(upper_route, "mezz_a", -18.0)
	var u1 := _snd(upper_route, "mezz_b", 18.0)
	var du := u0
	var k2 := 0
	while du < u1:
		var fr := _frame_on(uc, du)
		var base: Vector3 = fr[0]
		if base.y > 1.0:
			_own(_mi("MezzPillar%d" % k2, _box(Vector3(1.0, base.y, 1.0)), _mat(Color(0.7, 0.68, 0.65)), Transform3D(Basis.IDENTITY, Vector3(base.x, base.y * 0.5 - 0.5, base.z))), g)
		du += 8.0
		k2 += 1
	# A big round atrium roof with a skylight.
	_own(_mi("CourtSkylight", _cyl(36, 0.3, -1.0, 32), _mat(Color(0.8, 0.85, 0.75, 0.5), 0.2), Transform3D(Basis.IDENTITY, c + Vector3(0, 30, 0))), g)
	for k in 6:
		var a := TAU * k / 6.0
		var cp := c + Vector3(cos(a) * 34.0, 15.0, sin(a) * 34.0)
		if _road_clear(cp.x, cp.z) > 3.0:
			_solid_cyl("CourtColumn%d" % k, 1.0, 30.0, cp, _mat(Color(0.75, 0.72, 0.68)), g)
		_light("CourtLight%d" % k, c + Vector3(cos(a) * 18.0, 9.0, sin(a) * 18.0), Color(1.0, 0.92, 0.8), 1.2, 22.0, g)
	_label("CENTER COURT", c + Vector3(0, 9, -30), Vector3(0, 0, 1), 110, Color(1, 0.9, 0.7), g)
	_audio_zone("Court", c + Vector3(0, 8, 0), Vector3(80, 20, 80), ["echo", "hush"], g)


func _food_court() -> void:
	var g := _group("FoodCourt")
	var c := Vector3(195, 0, -82)
	# Fixed tables with loose chairs round them (chairs fly; tables don't).
	var spots := [Vector3(178, 0, -88), Vector3(184, 0, -64), Vector3(206, 0, -72), Vector3(210, 0, -96), Vector3(226, 0, -66), Vector3(170, 0, -100), Vector3(222, 0, -100), Vector3(196, 0, -82)]
	for i in spots.size():
		var p: Vector3 = spots[i]
		if _road_clear(p.x, p.z) < 0.5:
			# A table right on the line: the road weaves past it.
			if _road_clear(p.x, p.z) < -3.0:
				continue
		_solid_cyl("Table%d" % i, 1.3, 1.1, p + Vector3(0, 0.55, 0), _mat(Color(0.85, 0.82, 0.75)), g)
		for ch in 4:
			var a := ch * PI / 2.0 + 0.3
			_prop("box", p + Vector3(cos(a) * 2.0, 0, sin(a) * 2.0), Vector3(0.8, 1.1, 0.8), FUN[(i + ch) % FUN.size()], g, a)
	# Counters and menu boards round the edge.
	var names := ["NOODLES", "PIZZA", "GYROS", "TACOS", "SMOOTHIES", "BURGERS"]
	for k in names.size():
		var a := PI * 0.1 + k * PI / 6.5
		var p := c + Vector3(cos(a) * 46.0, 0, sin(a) * -40.0)
		if _road_clear(p.x, p.z) < 8.0:
			continue   # never on (or right beside) a racing line
		_solid_box("Counter%d" % k, Vector3(12, 3, 4), Transform3D(Basis.looking_at((c - p) * Vector3(1, 0, 1), Vector3.UP), p + Vector3(0, 1.5, 0)), _mat(FUN[k % FUN.size()], 0.6), g)
		_label(names[k], p + Vector3(0, 5.5, 0), (c - p).normalized(), 100, Color(1, 0.95, 0.75), g)
	# The service cart that crosses the food court on its own, every lap.
	_cart(_xform_on(_nd("food", 26.0), -10.0, 0.0).origin, _xform_on(_nd("food", 26.0), 10.0, 0.0).origin, g, "FoodCourtCart", 3.5)
	_light("FoodLight1", c + Vector3(0, 8, 0), Color(1, 0.9, 0.75), 1.6, 40.0, g)
	_light("FoodLight2", c + Vector3(20, 8, -20), Color(1, 0.9, 0.75), 1.2, 30.0, g)
	_ceiling("FoodCeiling", _nd("food", -20.0), _nd("esc_in", -2.0), 11.0, _mat(Color(0.5, 0.48, 0.46)), g, 20.0)
	_label("FOOD COURT", c + Vector3(0, 9, 35), Vector3(0, 0, 1), 140, Color(1, 0.95, 0.75), g)
	_audio_zone("Food", c + Vector3(0, 5, 0), Vector3(80, 12, 80), ["echo", "hush"], g)


func _escalators() -> void:
	var g := _group("Escalators")
	var steel := _mat(Color(0.55, 0.56, 0.58), 0.35, 0.7)
	var rubber := _mat(Color(0.08, 0.08, 0.08), 0.8)
	# Handrails (solid) outside both flights and between them; the gap
	# between the flights drops to the floor below.
	for x in [186.2, 193.6, 196.4, 203.8]:
		var a := Vector3(x, 1.2, -126)
		var b := Vector3(x, UP_Y + 1.2, -166)
		var dv := b - a
		var bx := _solid_box("Rail", Vector3(0.5, 1.2, dv.length()), Transform3D(Basis.looking_at(dv.normalized(), Vector3.UP), (a + b) * 0.5), steel, g)
		bx.get_node("Mesh").material_override = steel
		_own(_mi("Belt", _box(Vector3(0.3, 0.2, dv.length())), rubber, Transform3D(Basis.looking_at(dv.normalized(), Vector3.UP), (a + b) * 0.5 + Vector3(0, 0.7, 0))), g)
	# The steps rattle the car all the way up.
	for x in [190.0, 200.0]:
		var a := Vector3(x, 0.0, -128)
		var b := Vector3(x, UP_Y, -166)
		var dv := b - a
		_rumble("StepRattle", Transform3D(Basis.looking_at(dv.normalized(), Vector3.UP), (a + b) * 0.5 + Vector3(0, 1.0, 0)), Vector3(6, 3, dv.length()), g, 1.6)
	_catch("UnderEscalators", Vector3(195, -4, -146), Vector3(24, 6, 44), 0.0, g)
	# The handrails are grindable: jump up onto one and ride it to the top.
	for x in [186.2, 193.6, 196.4, 203.8]:
		var rail := _grind_rail("HandrailGrind", [Vector3(x, 1.85, -127), Vector3(x, UP_Y * 0.5 + 1.85, -146), Vector3(x, UP_Y + 1.85, -165)], g, false, 18.0)
		rail.set("color", Color(0.75, 0.76, 0.8))
	# A lit sign over the bottom.
	_label("UPPER LEVEL ↑", Vector3(195, 7, -122), Vector3(0, 0, 1), 90, Color(1, 1, 1), g)
	_light("EscLight", Vector3(195, 9, -140), Color(1, 0.95, 0.85), 1.4, 30.0, g)


func _upper_level() -> void:
	var g := _group("UpperLevel")
	var d0 := _nd("esc_top", -4.0)
	var d1 := _nd("upper_end", -2.0)
	# Shops on the north side, a balcony rail on the south (over the void).
	_edge_walls("UpperShops", _nd("esc_top", 18.0), d1, 1.0, 8.0, _store_mat(1), g, 0.4, 1.2, 1.0)   # after the right flight joins
	_edge_walls("UpperRail", d0, d1, -1.0, 1.1, _mat(Color(0.6, 0.62, 0.64), 0.3, 0.6), g, 0.3, 0.4, 0.8)
	_ceiling("UpperCeiling", d0, d1, 8.0, _mat(Color(0.35, 0.34, 0.33)), g, 3.0)
	_fluorescent("Upper", d0, d1, 8.0, g, 12.0, 3, 0.8, Color(0.85, 0.9, 1.0))
	# Roof leaks: puddles on the floor, drips from the ceiling.
	var d := d0 + 20.0
	while d < d1 - 10.0:
		if rng.randf() < 0.6:
			_pothole(_xform_on(d, rng.randf_range(-4.0, 4.0), 0.0).origin, rng.randf_range(1.4, 2.2), true, g)
		d += 18.0
	_edge_catch("UpperDrop", d0, d1, -1.0, g, 10.0, 3.0, 12.0)
	_audio_zone("Upper", Vector3(60, UP_Y + 4, -150), Vector3(300, 10, 100), ["echo", "hush"], g)


func _service_spiral() -> void:
	var g := _group("ServiceSpiral")
	var concrete := _mat(Color(0.5, 0.5, 0.48), 0.95)
	_solid_cyl("ElevatorCore", CORE_R - 4.0 - 0.6, UP_Y + 8.0, Vector3(CORE.x, (UP_Y + 8.0) * 0.5 - 1.0, CORE.y), _mat(Color(0.4, 0.38, 0.36)), g)
	var s0 := _nd("upper_end")
	var s1 := _nd("spiral_out")
	_edge_walls("ShaftWall", s0, s1, -1.0, 5.5, concrete, g, 0.3, 1.2, 1.0)
	var d := s0
	var k := 0
	while d < s1:
		_light("ShaftLight%d" % k, _xform_on(d, 0.0, 4.0).origin, Color(1.0, 0.75, 0.5), 0.9, 9.0, g)
		d += 16.0
		k += 1
	_label("SERVICE ONLY", _xform_on(_nd("upper_end", -8.0), 0.0, 5.0).origin, -(_frame(_nd("upper_end", -8.0))[1] as Vector3), 70, Color(1, 0.85, 0.2), g)
	_audio_zone("Shaft", Vector3(CORE.x, 7, CORE.y), Vector3(30, 18, 30), ["echo", "hush"], g)


func _back_of_house() -> void:
	var g := _group("BackOfHouse")
	var concrete := _mat(Color(0.52, 0.52, 0.5), 0.95)
	var d0 := _nd("spiral_out", 16.0)   # clear of the spiral overhead
	var d1 := _nd("tunnel_out", -4.0)
	# Dock walls stand 7 high; in the tunnel they stop under the mall floor.
	var t0 := _nd("tunnel", -30.0)
	_edge_walls("DockWallL", d0, t0, -1.0, 7.0, concrete, g, 0.4, 1.2, 1.0)
	_edge_walls("DockWallR", d0, t0, 1.0, 7.0, concrete, g, 0.4, 1.2, 1.0)
	_edge_walls("TunnelWallL", t0, d1, -1.0, 5.3, concrete, g, 0.4, 1.2, 1.0)
	_edge_walls("TunnelWallR", t0, d1, 1.0, 5.3, concrete, g, 0.4, 1.2, 1.0)
	_ceiling("DockCeiling", d0, _nd("tunnel", -6.0), 7.0, _mat(Color(0.4, 0.4, 0.4)), g, 1.6)
	_ceiling("TunnelCeiling", _nd("tunnel", -6.0), d1, 5.0, _mat(Color(0.32, 0.32, 0.32)), g, 1.6, 0.4)
	_fluorescent("Tunnel", _nd("tunnel", -6.0), d1, 5.5, g, 12.0, 2, 1.0, Color(1.0, 0.85, 0.55))
	_fluorescent("Dock", d0, _nd("tunnel", -6.0), 7.0, g, 10.0, 2, 1.0)
	# Pallets, dumpsters and pipes along the dock.
	for k in 6:
		var x := _xform_on(_nd("dock", -6.0 + k * 9.0), (-1.0 if k % 2 == 0 else 1.0) * (_width_at(_nd("dock")) * 0.5 - 1.3), 0.0)
		_prop("box", x.origin, Vector3(1.6, 0.6, 1.6), Color(0.6, 0.45, 0.25), g)
	for k in 2:
		_solid_box("Dumpster%d" % k, Vector3(2.5, 2.2, 5), _xform_on(_nd("dock", 30.0 + k * 10.0), _width_at(_nd("dock")) * 0.5 + 1.0, 1.1), _mat(Color(0.15, 0.4, 0.2), 0.6, 0.3), g)
	_label("LOADING DOCK", _xform_on(_nd("dock", -4.0), 0.0, 6.0).origin, -(_frame(_nd("dock", -4.0))[1] as Vector3), 90, Color(1, 0.85, 0.2), g)
	_audio_zone("Tunnel", Vector3(15, -2, -60), Vector3(80, 14, 260), ["echo", "hush"], g)
