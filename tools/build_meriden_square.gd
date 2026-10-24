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
const FOUNTAIN := Vector3(102, 0, -72)   # center court's dry fountain (rim radius 9)
var upper_route: Dictionary
var right_flight: Dictionary
var shortcut: Dictionary


func _configure() -> void:
	OUT = "res://scenes/tracks/meriden_square.tscn"
	TRACK_ID = "meriden_square"
	TRACK_NAME = "The Merry Den Mall"
	MUSIC = "mall"
	KILL_HEIGHT = -14.0
	USE_TERRAIN = false
	SKY = {"top": Color(0.42, 0.45, 0.55), "horizon": Color(0.82, 0.74, 0.66), "ground": Color(0.25, 0.24, 0.24), "saturation": 0.95}
	SUN = {"color": Color(1.0, 0.85, 0.7), "energy": 0.9, "rot": Vector3(-22, 230, 0)}
	# The concept look (Oct 8): a bright, sunny mall under a glass roof.
	LOOK = {"sky": "table_mountain_2_puresky", "sky_energy": 1.2, "warmth": 0.85, "sun_el": 52.0, "sun_energy": 2.3,
		"haze": 0.0004, "saturation": 1.3, "ambient": 0.75, "asphalt": Color(0.5, 0.56, 0.75)}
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
	_pt(-140, 0, -62, 16, 35)
	_pt(-112, 0, -70, 16, 35, "concourse")
	_pt(-76, 0, -71, 16, 35, "sc_from", 0, 1, 1)
	_pt(-40, 0, -86, 16, 35)
	_pt(-8, 0, -84, 16, 35, "", 0, 1, 1)
	_pt(22, 0, -71, 16, 35, "sc_to", 0, 1, 1)
	_pt(58, 0, -70, 18, 35, "court_in", 0, 1, 2)
	# Center court: the lower route round the south side of the fountain.
	_pt(82, 0, -54, 15, 35, "", 0, 1, 2)
	_pt(102, 0, -49, 15, 35, "court", 0, 1, 2)   # (no kerb on the inside: you can cut round the fountain)
	_pt(122, 0, -54, 15, 35, "", 0, 1, 2)
	_pt(142, 0, -70, 18, 35, "court_out", 0, 1, 2)
	# The food court: weave between the tables.
	_pt(168, 0, -74, 20, 35, "food")
	_pt(196, 0, -60, 18, 35)
	_pt(216, 0, -82, 18, 35)
	_pt(204, 0, -106, 16, 35, "", 0, 1, 1)
	_pt(190, 0, -120, 10, 35, "esc_in", 0, 1, 1)
	# The dead escalator (left flight).
	_pt(190, 0.2, -128, 6, 17, "esc", 0, 0)
	_pt(190, UP_Y - 0.2, -166, 6, 17, "", 0, 0, 1)
	_pt(192, UP_Y, -176, 12, 35, "esc_top", 0, 0, 1)
	# The upper level: darker, flowing.
	_pt(178, UP_Y, -186, 14, 35, "", 0, 0, 1)
	_pt(150, UP_Y, -170, 14, 35, "", 0, 0)
	_pt(90, UP_Y, -150, 14, 35, "upper", 0, 0)
	_pt(30, UP_Y, -158, 14, 35, "", 0, 0)
	_pt(-30, UP_Y, -145, 14, 35, "", 0, 0)
	_pt(-80, UP_Y, -112, 12, 35, "", 0, 0)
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
	_sp(u, 58, 0.04, -70, 14, 35, "", 0, 0, 0)
	_sp(u, 66, 0.04, -77, 12, 35, "", 0, 0, 2)
	_sp(u, 78, 2.5, -90, 11, 35, "", 0, 1, 3)
	_sp(u, 90, 6, -97, 11, 35, "mezz_a", 0, 1)
	_sp(u, 114, 6, -97, 11, 35, "mezz_b", 0, 1)
	_sp(u, 126, 2.5, -90, 11, 35, "", 0, 1, 1)
	_sp(u, 136, 0.04, -77, 12, 35, "", 0, 0, 0)
	_sp(u, 142, 0.04, -70, 14, 35, "", 0, 0, 0)
	upper_route = _flush_side_road("FountainRamp", u)
	# The right-hand escalator flight.
	var e: Array = []
	_sp(e, 200, 0.05, -112, 8, 35, "", 0, 0, 0)
	_sp(e, 200, 0.2, -128, 6, 17, "", 0, 0)
	_sp(e, 200, UP_Y - 0.2, -166, 6, 17, "", 0, 0, 2)
	_sp(e, 194, UP_Y + 0.04, -178, 8, 35, "", 0, 0, 0)
	right_flight = _flush_side_road("RightEscalator", e)
	# Through the old electronics store (straight, narrow, shelves).
	var s: Array = []
	_sp(s, -76, 0.04, -71, 8, 10, "", 0, 0, 0)
	_sp(s, -60, 0, -58, 6, 10, "shop_a", 0, 0, 0)
	_sp(s, -26, 0, -58, 6, 10, "shop_b", 0, 0, 0)
	_sp(s, -8, 0, -60, 6, 10, "", 0, 0, 0)
	_sp(s, 22, 0.04, -71, 8, 10, "", 0, 0, 0)
	shortcut = _flush_side_road("ElectronicsShortcut", s)
	# Round the fountain (Oct 11, Rauel: only the fountain should be out of
	# bounds, not the whole plaza round it - "the player should be able to
	# use going around the fountain as a shortcut"). A tiled lane round the
	# fountain's south side, a centimetre over the plaza floor and tucked
	# under the main road where they overlap: the race manager counts it as
	# track (the off-track test; a twin of the "court" checkpoint for a car
	# that cuts inside it), and so do the AI (a bot knocked into the plaza
	# isn't reset). The fountain itself gets a catch zone (_center_court).
	var fc: Array = []
	for k in 13:
		var a := deg_to_rad(lerpf(200.0, -20.0, float(k) / 12.0))
		_sp(fc, FOUNTAIN.x + 14.5 * cos(a), -0.04, FOUNTAIN.z + 14.5 * sin(a), 9, 35, "", 0, 0, 0)
	_side_road("FountainCut", fc)


## Like _side_road(), but where the side road lies on the main road it is
## tucked just under it everywhere across its width, easing back to its own
## height past the main road's edge (Oct 11: bumps flinging cars up). The
## ends sat 4-5 cm over the main road and their slab edges popped cars on
## the main road 0.7-0.95 m into the air (vy 6.5 m/s at 40 m/s) where the
## fountain ramp, the electronics shortcut and the right escalator leave and
## rejoin it. (Roads are level side to side - road_path._frame - so each
## cross-section takes the lowest main-road height under it. Same as
## tools/build_cheshire.gd.)
func _flush_side_road(node_name: String, ctrl: Array) -> Dictionary:
	var d := _densify(ctrl, 1.0)
	var orig: Array = []
	for smp: Dictionary in d.dense:
		orig.append(smp.p)
	for i in d.dense.size():
		var smp: Dictionary = d.dense[i]
		var p: Vector3 = orig[i]
		var a: Vector3 = orig[maxi(i - 1, 0)]
		var b: Vector3 = orig[mini(i + 1, orig.size() - 1)]
		var right := (b - a).cross(Vector3.UP)
		right.y = 0.0
		right = right.normalized()
		var low := INF
		var e_min := INF
		var near_y := p.y
		for k in 7:
			var t := p + right * (float(k) / 3.0 - 1.0) * float(smp.w) * 0.55
			var off := main_curve.get_closest_offset(t)
			var q := main_curve.sample_baked(off, true)
			if absf(q.y - p.y) > 3.0:
				continue   # (a level above or below: not this junction)
			var e := Vector2(t.x - q.x, t.z - q.z).length() - _width_at(off) * 0.5
			if e < 0.0:
				low = minf(low, q.y)
			if e < e_min:
				e_min = e
				near_y = q.y
		var exit_end := float(smp.d) > float(d.len) * 0.5
		var tuck := -0.003 if exit_end else -0.015
		if low != INF:
			p.y = low + tuck
		elif e_min < 5.0:
			p.y = lerpf(near_y + tuck, p.y, e_min / 5.0)
		smp.p = p
	var path := _road_node(node_name, d.dense, _root.get_node("Roads"))
	var rec := {"name": node_name, "dense": d.dense, "named": d.named, "path": path, "len": path.curve.get_baked_length(), "len_poly": d.len}
	side_roads.append(rec)
	return rec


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
	_concept()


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
	_label("MERRY DEN MALL", Vector3(80, 18, 45.5), Vector3(0, 0, 1), 320, Color(1, 0.95, 0.85), g)
	_own(_mi("Pylon", _box(Vector3(4, 26, 2)), _mat(Color(0.4, 0.4, 0.45)), Transform3D(Basis.IDENTITY, Vector3(130, 13, 215))), g)
	_label("MERRY DEN MALL", Vector3(130, 24, 216.1), Vector3(0, 0, 1), 90, Color(1, 0.9, 0.6), g)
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
			var closed := rng.randf() < 0.08   # (the concept: a busy mall, nearly every shop open)
			_shop_window("Front%d" % k, Transform3D(b, p + Vector3(0, 3.3, 0) + face * 0.05), Vector2(9.0, 6.2), closed, g)
			_label(signs[k % signs.size()] if not closed else "FOR LEASE", p + Vector3(0, 7.2, 0) + face * 0.15, face, 44, Color(1, 0.95, 0.8) if not closed else Color(0.8, 0.8, 0.8), g)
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
	var c := FOUNTAIN
	# The dry fountain: a stone ring with an empty basin and a dead jet.
	_solid_cyl("FountainRim", 9.0, 1.4, c + Vector3(0, 0.7, 0), _mat(Color(0.65, 0.6, 0.55)), g)
	# Land in it (off the ramp) and you're out of bounds: two square boxes
	# inside the rim, from just under its top up (a car on the plaza floor
	# never reaches them).
	for yaw: float in [0.0, PI * 0.25]:
		_catch("FountainCatch%d" % int(yaw * 10.0), c + Vector3(0, 3.2, 0), Vector3(11.4, 4.0, 11.4), yaw, g)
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


# ================================================================ the concept look
# Rauel's level concept (Oct 8, design/concepts/meriden_square.jpg): the mall
# in full swing on a sunny afternoon. A glass roof on white steel with glass
# pyramids, sunbeams, polished tile in cream with coloured squares, marble
# columns with teal bands, lit shop windows, planters of clipped topiary
# along the track, umbrellas over the food court, big coloured balls hanging
# in the atrium, glass balcony rails upstairs. The racing line is unchanged.
const ROOF_Y := 31.0
var _solids: Array = []   # [AABB] of everything solid (for placing planters)

func _concept() -> void:
	var g := _group("Concept")
	_collect_solids()
	_concept_floor_and_ceilings()
	_glass_roof(g)
	_sunbeams(g)
	_marble_columns(g)
	_planters(g)
	_umbrellas(g)
	_hanging_balls(g)
	_balcony_glass(g)
	_upper_windows(g)
	_lot_greenery(g)
	_wall_windows(g)
	_kiosk_awnings(g)
	_flush_windows(g)
	_flush_parts(g)
	_batch(g)


## A lit shop window (shaders/shop_window.gdshader) on a quad facing +Z of
## `xf`, with a fascia over it in a shop colour; a closed one gets a grey
## roll-down gate. Collected, then drawn as a few MultiMeshes (_flush_windows).
var _windows := {}    # Vector2 size -> [Transform3D]
var _fascias := {}    # colour index -> [Transform3D] (unit boxes, scaled)

func _shop_window(node_name: String, xf: Transform3D, size: Vector2, closed: bool, parent: Node) -> void:
	if closed:
		var q := QuadMesh.new()
		q.size = size
		_own(_mi(node_name, q, _mat(Color(0.55, 0.56, 0.58), 0.4, 0.6), xf), parent)
	else:
		if not _windows.has(size):
			_windows[size] = []
		(_windows[size] as Array).append(xf)
	var ci := absi(hash(node_name)) % FUN.size()
	if not _fascias.has(ci):
		_fascias[ci] = []
	(_fascias[ci] as Array).append(Transform3D(Basis(xf.basis.x * (size.x + 0.4), xf.basis.y * 0.9, xf.basis.z * 0.3), xf.origin + xf.basis.y * (size.y * 0.5 + 0.45) + xf.basis.z * 0.1))


func _flush_windows(g: Node) -> void:
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/shop_window.gdshader")
	var i := 0
	for size: Vector2 in _windows:
		var q := QuadMesh.new()
		q.size = size
		_scatter("ShopWindows%d" % i, q, sm, _windows[size], [], g, false)
		i += 1
	for ci: int in _fascias:
		_scatter("Fascias%d" % ci, _box(Vector3.ONE), _mat((FUN[ci] as Color).lerp(Color(0.95, 0.92, 0.85), 0.25), 0.6), _fascias[ci], [], g)
	_windows.clear()
	_fascias.clear()


## Where the builder's own world transform for a node is (the scene isn't in
## a tree while it's built).
func _wxf(n: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var c := n
	while c != null and c != _root:
		if c is Node3D:
			t = (c as Node3D).transform * t
		c = c.get_parent()
	return t


func _collect_solids() -> void:
	_solids.clear()
	var stack: Array = [_root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		if not (n is CollisionShape3D):
			continue
		var body := n.get_parent()
		if not (body is StaticBody3D):
			continue
		var bn := String(body.name)
		if bn.begins_with("Floor") or bn.begins_with("Lot") or bn == "RoadBody" or bn.begins_with("Road"):
			continue
		var sh := (n as CollisionShape3D).shape
		var local := AABB()
		if sh is BoxShape3D:
			var sz := (sh as BoxShape3D).size
			local = AABB(-sz * 0.5, sz)
		elif sh is CylinderShape3D:
			var r := (sh as CylinderShape3D).radius
			var h := (sh as CylinderShape3D).height
			local = AABB(Vector3(-r, -h * 0.5, -r), Vector3(r * 2.0, h, r * 2.0))
		elif sh is SphereShape3D:
			var r := (sh as SphereShape3D).radius
			local = AABB(Vector3.ONE * -r, Vector3.ONE * r * 2.0)
		else:
			continue
		_solids.append(_wxf(n) * local)


func _space_free(box: AABB) -> bool:
	for b: AABB in _solids:
		if b.intersects(box):
			return false
	return true


## Hide a node's meshes (it keeps its collision, if it has any).
func _hide(path: String) -> void:
	var n := _root.get_node_or_null(path)
	if n == null:
		return
	if n is MeshInstance3D:
		(n as MeshInstance3D).visible = false
	for m in n.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).visible = false


func _concept_floor_and_ceilings() -> void:
	# The floor: polished tile with coloured squares.
	var tile := ShaderMaterial.new()
	tile.shader = load("res://shaders/mall_floor.gdshader")
	var floors := _root.get_node("Floors")
	for c in floors.get_children():
		if c is StaticBody3D and c.get_meta("surface", "") == "tile":
			var m := c.get_node_or_null("Mesh") as MeshInstance3D
			if m:
				m.material_override = tile
	# Open up the atrium: the old flat roof, the dim ceilings over the food
	# court and the upper level, and the old skylights go (the glass roof
	# replaces them). The anchor store, the dock and the tunnel keep theirs.
	_hide("Floors/Roof")
	_hide("FoodCourt/FoodCeiling")
	_hide("UpperLevel/UpperCeiling")
	_hide("Concourse/Skylight")
	_hide("CenterCourt/CourtSkylight")
	# The fluorescent tubes hung in mid-air under the old roof go too (their
	# lights stay, as the shops' glow).
	for gname in ["Concourse", "UpperLevel"]:
		var grp := _root.get_node_or_null(gname)
		if grp:
			for c in grp.get_children():
				if c is MeshInstance3D and String(c.name).contains("Strip"):
					(c as MeshInstance3D).visible = false
	# The anchor store: cream walls, a pale ceiling.
	var ds := _root.get_node_or_null("DepartmentStore")
	if ds:
		for n in ds.find_children("*", "MeshInstance3D", true, false):
			var p := String(n.get_parent().name)
			if p.begins_with("StoreWall") or n.get_parent().get_parent() != null and String(n.get_parent().get_parent().name).begins_with("StoreWall"):
				(n as MeshInstance3D).material_override = _mat(Color(0.92, 0.88, 0.8), 0.7)
		var sc := ds.get_node_or_null("StoreCeiling")
		if sc:
			for n in sc.get_children():
				(n as MeshInstance3D).material_override = _mat(Color(0.9, 0.88, 0.84), 0.8)
	# Warm, cream walls instead of grey-brown.
	var outer := _mat(Color(0.93, 0.88, 0.8), 0.7)
	for wn in ["WallNorth", "WallWest", "WallEast", "WallSouthEast"]:
		var w := floors.get_node_or_null(wn)
		if w:
			(w.get_node("Mesh") as MeshInstance3D).material_override = outer


## The glass roof: white steel beams in a grid with three glass pyramids over
## the concourse, center court and the food court.
func _glass_roof(g0: Node) -> void:
	var g := _group("GlassRoof", g0)
	var steel := _mat(Color(0.95, 0.95, 0.93), 0.4, 0.3)
	var glass := _mat(Color(0.75, 0.88, 0.95, 0.12), 0.05)
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var x0 := -208.0
	var x1 := 252.0
	var z0 := -205.0
	var z1 := 45.0
	var pane := _mi("RoofGlass", _box(Vector3(x1 - x0, 0.1, z1 - z0)), glass, Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, ROOF_Y + 0.2, (z0 + z1) * 0.5)))
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(pane, g)
	var along_z: Array = []
	var x := x0 + 5.0
	while x < x1:
		along_z.append(Transform3D(Basis.IDENTITY, Vector3(x, ROOF_Y, (z0 + z1) * 0.5)))
		x += 10.0
	_scatter("BeamsZ", _box(Vector3(0.45, 0.8, z1 - z0)), steel, along_z, [], g)
	var along_x: Array = []
	var z := z0 + 5.0
	while z < z1:
		along_x.append(Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, ROOF_Y - 0.1, z)))
		z += 10.0
	_scatter("BeamsX", _box(Vector3(x1 - x0, 0.6, 0.35)), steel, along_x, [], g)
	for p: Array in [[Vector3(-40, ROOF_Y, -74), 44.0], [Vector3(102, ROOF_Y, -72), 58.0], [Vector3(195, ROOF_Y, -84), 48.0]]:
		_pyramid(p[0], p[1], glass, steel, g)


## A square glass pyramid, `size` across, its ribs and rings in steel.
func _pyramid(base: Vector3, size: float, glass: Material, steel: Material, g: Node) -> void:
	var h := size * 0.32
	var r := size * 0.5 * sqrt(2.0)
	var shell := _mi("Pyramid", _cyl(r, h, 0.0, 4), glass, Transform3D(Basis(Vector3.UP, PI * 0.25), base + Vector3(0, h * 0.5 + 0.3, 0)))
	shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(shell, g)
	var apex := base + Vector3(0, h + 0.3, 0)
	var half := size * 0.5
	var corners := [Vector3(-half, 0, -half), Vector3(half, 0, -half), Vector3(half, 0, half), Vector3(-half, 0, half)]
	for i in 4:
		var a: Vector3 = base + corners[i] + Vector3(0, 0.3, 0)
		_strut(a, apex, 0.35, steel, g)
		# Rings round it at a third and two thirds of the way up, and a few
		# ribs up the middle of each face.
		var b: Vector3 = base + corners[(i + 1) % 4] + Vector3(0, 0.3, 0)
		for k in [1, 2]:
			var t: float = k / 3.0
			_strut(a.lerp(apex, t), b.lerp(apex, t), 0.22, steel, g)
		for k in [1, 2, 3]:
			var m := a.lerp(b, k / 4.0)
			_strut(m, apex, 0.16, steel, g)
	_part(_sphere(0.7, 10), _mat(Color(0.95, 0.75, 0.3), 0.3, 0.8), Transform3D(Basis.IDENTITY, apex + Vector3(0, 0.5, 0)))


## A steel bar from a to b.
func _strut(a: Vector3, b: Vector3, thick: float, mat: Material, g: Node) -> void:
	var d := b - a
	var len := d.length()
	if len < 0.05:
		return
	var y := d / len
	var xa := y.cross(Vector3.UP)
	if xa.length() < 0.01:
		xa = y.cross(Vector3.RIGHT)
	xa = xa.normalized()
	var za := xa.cross(y)
	_part(_box(Vector3(thick, len, thick)), mat, Transform3D(Basis(xa, y, za), (a + b) * 0.5))


## Shafts of sunlight slanting down from the pyramids.
func _sunbeams(g0: Node) -> void:
	var g := _group("Sunbeams", g0)
	var el := float(LOOK.sun_el)
	var to_sun := -(Basis.from_euler(Vector3(deg_to_rad(-el), deg_to_rad(float(SUN.rot.y)), 0.0)) * Vector3(0, 0, -1))
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/light_shaft.gdshader")
	mat.set_shader_parameter("strength", 0.07)
	var r2 := RandomNumberGenerator.new()
	r2.seed = 77
	for c: Vector3 in [Vector3(-40, 0, -74), Vector3(102, 0, -72), Vector3(195, 0, -84)]:
		for i in 5:
			var top := c + Vector3(r2.randf_range(-16, 16), ROOF_Y + 2.0, r2.randf_range(-16, 16))
			var len := (ROOF_Y + 2.0) / maxf(to_sun.y, 0.2)
			var foot := top - to_sun * len
			var y := to_sun
			var xa := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
			var za := xa.cross(y)
			var w := r2.randf_range(1.6, 3.4)
			var beam := _mi("Beam", _cyl(1.0, 1.0, -1.0, 12), mat, Transform3D(Basis(xa * w, y * len, za * w), (top + foot) * 0.5))
			beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_own(beam, g)


## Marble columns with teal bands (all the old plain ones), and capitals.
func _marble_columns(g0: Node) -> void:
	var g := _group("Columns", g0)
	var marble := ShaderMaterial.new()
	marble.shader = load("res://shaders/mall_column.gdshader")
	var gold := _mat(Color(0.92, 0.74, 0.36), 0.3, 0.8)
	var stack: Array = [_root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		var nm := String(n.name)
		if n is StaticBody3D and (nm.begins_with("Column") or nm.begins_with("CourtColumn")):
			var m := n.get_node_or_null("Mesh") as MeshInstance3D
			if m:
				m.material_override = marble
				var cyl := m.mesh as CylinderMesh
				if cyl:
					var top := _wxf(n).origin + Vector3(0, cyl.height * 0.5, 0)
					_part(_cyl(cyl.bottom_radius * 1.35, 0.5, cyl.bottom_radius * 1.6, 16), gold, Transform3D(Basis.IDENTITY, top - Vector3(0, 0.25, 0)))
					var foot := _wxf(n).origin - Vector3(0, cyl.height * 0.5, 0)
					_part(_cyl(cyl.bottom_radius * 1.3, 0.6, -1.0, 16), _mat(Color(0.82, 0.78, 0.72), 0.3), Transform3D(Basis.IDENTITY, foot + Vector3(0, 0.3, 0)))
		elif n is MeshInstance3D and nm.begins_with("MezzPillar"):
			(n as MeshInstance3D).material_override = marble
	# New columns round center court and the food court (off the line).
	for c: Array in [[Vector3(102, 0, -72), 30.0, 8], [Vector3(195, 0, -84), 34.0, 8], [Vector3(-40, 0, -74), 26.0, 0]]:
		for k in int(c[2]):
			var a := TAU * (k + 0.5) / float(c[2])
			var p: Vector3 = c[0] + Vector3(cos(a) * float(c[1]), 0, sin(a) * float(c[1]))
			var box := AABB(p - Vector3(2.5, 0, 2.5), Vector3(5, 28, 5))
			if not _box_clear(Transform3D(Basis.IDENTITY, p + Vector3(0, 14, 0)), Vector3(3, 28, 3), 3.0) or not _space_free(box):
				continue
			var col := _solid_cyl("MallColumn%d" % k, 1.2, ROOF_Y, p + Vector3(0, ROOF_Y * 0.5, 0), marble, g)
			_solids.append(box)
			_part(_cyl(1.6, 0.6, 1.95, 16), gold, Transform3D(Basis.IDENTITY, p + Vector3(0, ROOF_Y - 0.3, 0)))
			_part(_cyl(1.55, 0.7, -1.0, 16), _mat(Color(0.82, 0.78, 0.72), 0.3), Transform3D(Basis.IDENTITY, p + Vector3(0, 0.35, 0)))


## Planters of clipped topiary (cones and balls) just outside the track's
## barriers wherever the floor is free, and the concourse's big planter.
func _planters(g0: Node) -> void:
	var g := _group("Planters", g0)
	var stone := _mat(Color(0.88, 0.84, 0.76), 0.55)
	var wood := _mat(Color(0.62, 0.42, 0.26), 0.75)
	var soil := _mat(Color(0.25, 0.17, 0.1), 1.0)
	var cones: Array = []
	var balls: Array = []
	var bushes: Array = []
	var tints: Array = []
	var btints: Array = []
	var bbt: Array = []
	var placed: Array = []
	var r2 := RandomNumberGenerator.new()
	r2.seed = 4242
	var roads: Array = [{"samples": dense}]
	for rec in [upper_route, shortcut]:
		roads.append({"samples": rec.dense})
	for rd: Dictionary in roads:
		var smp: Array = rd.samples
		var i := 0
		while i < smp.size():
			var s0: Dictionary = smp[i]
			var s1: Dictionary = smp[mini(i + 1, smp.size() - 1)]
			i += 4   # ~12 m
			var p: Vector3 = s0.p
			if p.y > 0.6 or p.y < -0.5 or p.z > 0.0 or p.x < -200.0 or p.x > 245.0 or p.z < -198.0:
				continue   # inside, on the ground floor only
			if int(s0.style) != 35 and int(s0.style) != 10:
				continue
			var fwd: Vector3 = (s1.p as Vector3) - p
			fwd.y = 0.0
			if fwd.length() < 0.1:
				continue
			fwd = fwd.normalized()
			var right := fwd.cross(Vector3.UP).normalized()
			for side: float in [-1.0, 1.0]:
				if r2.randf() < 0.3:
					continue
				var big := r2.randf() < 0.35
				var size := Vector3(4.2, 1.0, 2.4) if big else Vector3(2.4, 1.0, 2.4)
				var c := p + right * side * (float(s0.w) * 0.5 + 2.2 + size.z * 0.5)
				c.y = 0.0
				if (c.x > -80.0 and c.x < -20.0 and c.z > -185.0 and c.z < -145.0) or (c.x > 175.0 and c.x < 215.0 and c.z > -175.0 and c.z < -120.0):
					continue   # no floor there
				var xf := Transform3D(Basis.looking_at(fwd, Vector3.UP), c + Vector3(0, size.y * 0.5, 0))
				var box := AABB(c - Vector3(2.6, 0, 2.6), Vector3(5.2, 3.0, 5.2))
				if not _box_clear(xf, size, 1.6) or not _space_free(box):
					continue
				var crowded := false
				for q: Vector3 in placed:
					if q.distance_to(c) < 7.0:
						crowded = true
						break
				if crowded:
					continue
				placed.append(c)
				_solids.append(box)
				var round_tub := not big and r2.randf() < 0.3
				if round_tub:
					_solid_cyl("Tub", 1.15, 1.0, c + Vector3(0, 0.5, 0), wood, g)
				else:
					_solid_box("Planter", size, xf, stone, g)
				_part(_box(Vector3(size.x - 0.3, 0.1, size.z - 0.3)), soil, Transform3D(xf.basis, c + Vector3(0, size.y + 0.02, 0)))
				var n := 2 if big else 1
				for k in n:
					var off := xf.basis.x * ((k - (n - 1) * 0.5) * 2.0)
					var at := c + off + Vector3(0, size.y, 0)
					var t := Color(1, 1, 1) * r2.randf_range(0.85, 1.1)
					if r2.randf() < 0.55:
						var h := r2.randf_range(2.4, 3.6)
						cones.append(Transform3D(Basis.from_scale(Vector3(0.95, h, 0.95)), at + Vector3(0, h * 0.5, 0)))
						tints.append(t)
					else:
						var rr := r2.randf_range(0.8, 1.1)
						balls.append(Transform3D(Basis.from_scale(Vector3.ONE * rr), at + Vector3(0, rr * 0.9 + 0.6, 0)))
						btints.append(t)
						# (a short trunk under the ball)
						_part(_cyl(0.1, 0.8, -1.0, 6), wood, Transform3D(Basis.IDENTITY, at + Vector3(0, 0.4, 0)))
				# Low bushes round the edge.
				for k in 2:
					var bp := c + xf.basis.x * (size.x * 0.5 - 0.5) * (1.0 if k == 0 else -1.0) + xf.basis.z * 0.5 + Vector3(0, size.y, 0)
					bushes.append(Transform3D(Basis.from_scale(Vector3(0.6, 0.45, 0.6)), bp + Vector3(0, 0.25, 0)))
					bbt.append(Color(1, 1, 1) * r2.randf_range(0.8, 1.05))
	# The concourse's big planter: stone, planted with topiary.
	var bp0 := _root.get_node_or_null("Concourse/BigPlanter")
	if bp0:
		(bp0.get_node("Mesh") as MeshInstance3D).material_override = stone
		for sh in _root.get_node("Concourse").get_children():
			if sh is MeshInstance3D and (sh as MeshInstance3D).mesh is SphereMesh and absf(((sh as MeshInstance3D).mesh as SphereMesh).radius - 1.6) < 0.01:
				(sh as MeshInstance3D).visible = false   # (the old round shrubs)
		for t in 5:
			var at := Transform3D(Basis(Vector3.UP, 0.15), Vector3(-36, 0, -66)) * Vector3(-10.0 + t * 5.0, 1.4, 0)
			if t % 2 == 0:
				cones.append(Transform3D(Basis.from_scale(Vector3(1.2, 4.2, 1.2)), at + Vector3(0, 2.1, 0)))
				tints.append(Color(1, 1, 1))
			else:
				balls.append(Transform3D(Basis.from_scale(Vector3.ONE * 1.4), at + Vector3(0, 1.5, 0)))
				btints.append(Color(1, 1, 1))
	var leaf := ShaderMaterial.new()
	leaf.shader = load("res://shaders/topiary.gdshader")
	var cone_mesh := _cyl(1.0, 1.0, 0.0, 12)
	cone_mesh.rings = 3
	_scatter("TopiaryCones", cone_mesh, leaf, cones, tints, g)
	_scatter("TopiaryBalls", _sphere(1.0, 12), leaf, balls, btints, g)
	_scatter("Bushes", _sphere(1.0, 8), leaf, bushes, bbt, g)
	print("  planters: %d" % placed.size())


## Umbrellas over the food court's tables.
func _umbrellas(g0: Node) -> void:
	var g := _group("Umbrellas", g0)
	var fc := _root.get_node_or_null("FoodCourt")
	if fc == null:
		return
	var cols := [Color(0.95, 0.45, 0.38), Color(1.0, 0.78, 0.3), Color(0.3, 0.68, 0.66), Color(0.98, 0.6, 0.3)]
	var pole := _mat(Color(0.9, 0.9, 0.88), 0.4, 0.5)
	var k := 0
	for c in fc.get_children():
		if not String(c.name).begins_with("Table"):
			continue
		var p := _wxf(c).origin
		_part(_cyl(0.09, 3.4, -1.0, 6), pole, Transform3D(Basis.IDENTITY, p + Vector3(0, 2.2, 0)))
		var col: Color = cols[k % cols.size()]
		_part(_cyl(2.9, 0.9, 0.08, 10), _mat(col, 0.7), Transform3D(Basis.IDENTITY, p + Vector3(0, 3.85, 0)))
		_part(_cyl(2.92, 0.25, -1.0, 10), _mat(col.darkened(0.15), 0.7), Transform3D(Basis.IDENTITY, p + Vector3(0, 3.3, 0)))
		k += 1


## Big coloured balls and gold pendant lamps hanging in the atrium.
func _hanging_balls(g0: Node) -> void:
	var g := _group("Hanging", g0)
	var cable := _mat(Color(0.2, 0.2, 0.2), 0.5, 0.6)
	var r2 := RandomNumberGenerator.new()
	r2.seed = 9
	var cols := [Color(0.95, 0.3, 0.25), Color(1.0, 0.75, 0.2), Color(0.3, 0.55, 0.95), Color(0.98, 0.55, 0.2), Color(0.85, 0.75, 0.95)]
	for c: Vector3 in [Vector3(102, 0, -72), Vector3(-40, 0, -74), Vector3(195, 0, -84)]:
		for i in 6:
			var p := c + Vector3(r2.randf_range(-12, 12), r2.randf_range(17.0, 24.0), r2.randf_range(-12, 12))
			var rr := r2.randf_range(1.0, 2.0)
			var col: Color = cols[i % cols.size()]
			_part(_sphere(rr, 16), _mat(col, 0.25, 0.1, 0.15), Transform3D(Basis.IDENTITY, p))
			# A stripe round it, in white.
			_part(_cyl(rr * 1.005, rr * 0.35, -1.0, 16), _mat(Color(0.98, 0.96, 0.92), 0.3), Transform3D(Basis.IDENTITY, p))
			_strut(p + Vector3(0, rr, 0), Vector3(p.x, ROOF_Y, p.z), 0.05, cable, g)
		for i in 3:
			var a := TAU * i / 3.0 + 0.4
			var p := c + Vector3(cos(a) * 17.0, 20.0, sin(a) * 17.0)
			var dome := SphereMesh.new()
			dome.radius = 2.4
			dome.height = 1.6
			dome.is_hemisphere = true
			_part(dome, _mat(Color(0.95, 0.72, 0.3), 0.3, 0.7), Transform3D(Basis.IDENTITY, p))
			_part(_cyl(2.2, 0.1, -1.0, 16), _mat(Color(1.0, 0.9, 0.7), 0.5, 0.0, 3.0), Transform3D(Basis.IDENTITY, p + Vector3(0, -0.02, 0)))
			_strut(p + Vector3(0, 0.8, 0), Vector3(p.x, ROOF_Y, p.z), 0.06, cable, g)
			_light("PendantLight", p + Vector3(0, -1.0, 0), Color(1.0, 0.85, 0.6), 1.2, 18.0, g)


## The upper level's balcony: glass panels with a chrome rail (over the old
## grey wall, which stays as the invisible barrier).
func _balcony_glass(g0: Node) -> void:
	var g := _group("Balcony", g0)
	var rail_g := _root.get_node_or_null("UpperLevel/UpperRail")
	if rail_g == null:
		return
	var glass := _mat(Color(0.7, 0.88, 0.95, 0.28), 0.05, 0.2)
	var chrome := _mat(Color(0.85, 0.86, 0.88), 0.2, 0.9)
	for w in rail_g.get_children():
		var m := w.get_node_or_null("Mesh") as MeshInstance3D
		if m:
			m.material_override = glass
			var bb := (m.mesh as BoxMesh).size
			var xf := _wxf(w)
			_part(_box(Vector3(0.25, 0.2, bb.z)), chrome, Transform3D(xf.basis, xf.origin + Vector3(0, bb.y * 0.5 + 0.1, 0)))
	# The balcony's front edge: a cream fascia band below the floor line.
	var d0 := _nd("esc_top", -4.0)
	var d1 := _nd("upper_end", -2.0)
	var pts := _edge_points(d0, d1, -1.0, 1.0, 4.0)
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var flat := Vector3(b.x - a.x, 0.0, b.z - a.z)
		if flat.length() < 0.3:
			continue
		_part(_box(Vector3(0.5, 2.2, flat.length() + 0.1)), _mat(Color(0.95, 0.92, 0.85), 0.5), Transform3D(Basis.looking_at(flat.normalized(), Vector3.UP), (a + b) * 0.5 + Vector3(0, -1.6, 0)))


## Lit shop windows along the upper level's shops.
func _upper_windows(g0: Node) -> void:
	var g := _group("UpperWindows", g0)
	var d := _nd("esc_top", 24.0)
	var d1 := _nd("upper_end", -12.0)
	var k := 0
	var signs := ["BOUTIQUE", "SHOES", "JEWELRY", "HOME", "SPORTS", "GIFTS", "TOYS", "BOOKS"]
	while d < d1:
		var f := _frame(d)
		var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * (_width_at(d) * 0.5 + 0.35)
		var face := -(f[2] as Vector3)
		face.y = 0.0
		face = face.normalized()
		_shop_window("UpperFront%d" % k, Transform3D(Basis.looking_at(-face, Vector3.UP), p + Vector3(0, 2.9, 0) + face * 0.05), Vector2(8.0, 5.0), false, g)
		_label(signs[k % signs.size()], p + Vector3(0, 6.3, 0) + face * 0.2, face, 40, Color(1, 0.95, 0.8), g)
		k += 1
		d += 12.0


## The parking lot (the start): sunny, with planted islands and a proper
## entrance on the mall.
func _lot_greenery(g0: Node) -> void:
	var g := _group("LotGreen", g0)
	var trunks: Array = []
	var tints: Array = []
	var r2 := RandomNumberGenerator.new()
	r2.seed = 31
	var grass := _mat(Color(0.32, 0.55, 0.22), 0.9)
	var kerb := _mat(Color(0.82, 0.8, 0.76), 0.8)
	for row in 3:
		for k in 11:
			var p := Vector3(-205.0 + k * 40.0 + (row % 2) * 20.0, 0, 100.0 + row * 50.0)
			if p.z > 230.0 or p.z < 60.0:
				continue
			var xf := Transform3D(Basis.IDENTITY, p + Vector3(0, 0.15, 0))
			if not _box_clear(xf, Vector3(6, 0.3, 6), 3.0) or (p.x > 20.0 and p.x < 90.0 and p.z < 135.0):
				continue
			_part(_box(Vector3(6.4, 0.32, 6.4)), kerb, xf)
			_part(_box(Vector3(5.6, 0.36, 5.6)), grass, xf)
			var h := r2.randf_range(8.0, 12.0)
			trunks.append(Transform3D(Basis.from_scale(Vector3(h * 0.04, h * 0.6, h * 0.04)), p + Vector3(0, h * 0.3, 0)))
			tints.append(Color(1, 1, 1) * r2.randf_range(0.85, 1.1))
	_kit_trees(trunks, tints, false, g)
	# The entrance: a glass canopy on posts and bright banners on the front.
	var front_z := 45.5
	_part(_box(Vector3(60, 0.5, 10)), _mat(Color(0.75, 0.88, 0.95, 0.4), 0.05, 0.2), Transform3D(Basis.IDENTITY, Vector3(80, 7.5, front_z + 5.0)))
	for x in [52.0, 68.0, 92.0, 108.0]:
		_part(_cyl(0.3, 7.5, -1.0, 10), _mat(Color(0.95, 0.95, 0.93), 0.4, 0.3), Transform3D(Basis.IDENTITY, Vector3(x, 3.75, front_z + 9.5)))
	var doors := ShaderMaterial.new()
	doors.shader = load("res://shaders/shop_window.gdshader")
	var q := QuadMesh.new()
	q.size = Vector2(56, 7)
	_part(q, doors, Transform3D(Basis.IDENTITY, Vector3(80, 3.5, front_z + 0.05)))
	var cols := [Color(0.95, 0.35, 0.3), Color(0.25, 0.6, 0.62), Color(1.0, 0.78, 0.25), Color(0.4, 0.6, 0.9)]
	for k in 8:
		var x := -60.0 + k * 40.0
		if absf(x - 80.0) < 34.0:
			continue
		_part(_box(Vector3(3.0, 9.0, 0.15)), _mat(cols[k % cols.size()], 0.7), Transform3D(Basis.IDENTITY, Vector3(x, 12.0, front_z + 0.2)))
	# A cream coat of paint on the mall's front.
	var mf := _root.get_node_or_null("ParkingLot/MallFront")
	if mf:
		(mf.get_node("Mesh") as MeshInstance3D).material_override = _mat(Color(0.93, 0.88, 0.8), 0.7)


## Rows of lit shop windows round the inside of the outer walls, on both
## floors (the walls were a blank cliff behind the track).
func _wall_windows(g0: Node) -> void:
	var g := _group("WallWindows", g0)
	var k := 0
	# [start, end, inward normal]
	for w: Array in [[Vector3(-200, 0, -203.9), Vector3(245, 0, -203.9), Vector3(0, 0, 1)],
			[Vector3(-206.9, 0, -195), Vector3(-206.9, 0, 0), Vector3(1, 0, 0)],
			[Vector3(250.9, 0, -195), Vector3(250.9, 0, 40), Vector3(-1, 0, 0)]]:
		var a: Vector3 = w[0]
		var b: Vector3 = w[1]
		var n: Vector3 = w[2]
		var dir := (b - a).normalized()
		var len := a.distance_to(b)
		var t := 6.0
		while t < len - 6.0:
			var p := a + dir * t
			for floor_y: float in [0.0, UP_Y]:
				var c := p + Vector3(0, floor_y + 3.4, 0) + n * 0.05
				# Not behind the track or anything solid in front of the wall.
				var half := Vector3(5, 2.5, 5) - n.abs() * 2.0
				var probe := AABB(c + n * 4.6 - half, half * 2.0)
				if not _space_free(probe):
					continue
				_shop_window("WallShop%d" % k, Transform3D(Basis.looking_at(-n, Vector3.UP), c), Vector2(10.0, 6.0), k % 11 == 5, g)
				k += 1
			t += 13.0


## The kiosks in center court get striped awnings and a counter top.
func _kiosk_awnings(g0: Node) -> void:
	var g := _group("Kiosks", g0)
	var cc := _root.get_node_or_null("CenterCourt")
	if cc == null:
		return
	var white := _mat(Color(0.97, 0.95, 0.9), 0.6)
	for c in cc.get_children():
		if not String(c.name).begins_with("Kiosk"):
			continue
		var xf := _wxf(c)
		var col: Material = (c.get_node("Mesh") as MeshInstance3D).material_override
		_part(_box(Vector3(2.5, 0.12, 2.5)), _mat(Color(0.85, 0.8, 0.72), 0.4), Transform3D(xf.basis, xf.origin + Vector3(0, 0.3, 0)))
		for k in 4:
			var post := xf.basis * Vector3((k % 2) * 2.0 - 1.0, 0, (k / 2) * 2.0 - 1.0) * 1.05
			_part(_cyl(0.05, 1.6, -1.0, 6), white, Transform3D(Basis.IDENTITY, xf.origin + post + Vector3(0, 2.0, 0)))
		for k in 6:
			var stripe := xf.basis * Vector3(-1.5 + (k + 0.5) * 0.5, 0, 0)
			_part(_box(Vector3(0.5, 0.12, 3.0)), col if k % 2 == 0 else white, Transform3D(xf.basis.rotated(xf.basis.x.normalized(), 0.12), xf.origin + stripe + Vector3(0, 2.85, 0)))


## Small parts (struts, rails, capitals, umbrellas...) collected by look and
## drawn as one MultiMesh each (_flush_parts): hundreds of draws fewer.
## Boxes become one unit box, scaled.
var _parts := {}
var _unit_box := BoxMesh.new()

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
