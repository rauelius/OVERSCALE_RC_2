extends "res://tools/track_kit.gd"
## Track: Jeremy Swamp Road (Southbury, CT), from the Connecticut track
## bible part 2. Water slowly taking back an old road. The narrow rutted
## swamp road → the first timber bridge (it moves) → through the
## abandoned mill (round the machinery, or jump onto the old shaft beam and
## grind across) → the flooded road, driven by its marker posts → the big
## suspension bridge (or drop off it halfway onto the floating pontoons)
## → alligator alley, round the big scarred one → the dry forest sprint.
## Run: godot --headless --path . --script res://tools/build_jeremy_swamp_road.gd

const WATER := 0.0
const MILL := [Vector3(289, 4.5, 110), Vector3(54, 9, 96)]     # x 262..316, z 62..158
const FOREST := Rect2(-260, -120, 210, 260)
var span_a: Array
var span_b: Array
var pontoon_line: Array


func _configure() -> void:
	OUT = "res://scenes/tracks/jeremy_swamp_road.tscn"
	TRACK_ID = "jeremy_swamp_road"
	TRACK_NAME = "Jeremy Swamp Road"
	MUSIC = "swamp"
	KILL_HEIGHT = -12.0
	GRID_X0 = -300.0
	GRID_Z0 = -160.0
	GRID_X1 = 420.0
	GRID_Z1 = 460.0
	TERRAIN_SURFACE = "mud"
	TERRAIN_PARAMS = {"volcano": Vector2(9999, 9999), "lake": Vector3(9999, 9999, 1), "gravel_zone": Vector4(0, 0, 0, 0),
		"marsh_zone": Vector4(-300, -160, 420, 460), "marsh": Color(0.28, 0.3, 0.16)}
	SKY = {"top": Color(0.42, 0.5, 0.52), "horizon": Color(0.72, 0.75, 0.66), "ground": Color(0.22, 0.25, 0.16), "saturation": 1.05}
	SUN = {"color": Color(1.0, 0.92, 0.75), "energy": 1.05, "rot": Vector3(-38, 120, 0)}
	LOOK = {"sky": "rural_evening_road", "warmth": 0.6, "nature": true, "kerbs": true}
	AMBIENT = 0.75
	FOG = {"color": Color(0.62, 0.66, 0.55), "density": 0.0022}
	CHECKPOINTS = ["start", "ruts", "br1_b", "mill", "flood", "flood_out", "alley", "forest", "sprint"]
	PADS = [["sprint", 10.0, 0.0], ["forest", 20.0, 0.0], ["br1_b", 18.0, 0.0]]
	ITEM_ROWS = [[0, 1, 0.5], [3, 4, 0.6], [6, 7, 0.5]]
	AMBIENCE_SPOTS = [["Swamp", Vector3(100, 1, 150)]]
	WIND_DB = -26.0
	ROAD_SIDE_COLOR = Color(0.3, 0.24, 0.16)


# ---------------------------------------------------------------- route
func _route() -> void:
	# Sector 1: the swamp road. Narrow dirt, ruts, mud, water at the edges.
	_pt(-45, 0.6, 6, 12, 7, "road_in", 0, 1, 0)
	_pt(0, 0.6, 0, 12, 9, "start", 0, 1, 0)
	_pt(55, 0.6, -8, 11, 9, "", 0, 1, 0)
	_pt(100, 0.55, 2, 11, 16, "ruts", 0, 1, 0)
	_pt(135, 0.6, 22, 11, 9, "", 0, 1, 0)
	_pt(160, 0.8, 38, 10, 9, "br1_approach", 0, 1, 0)
	# Sector 2: the first timber bridge over the creek.
	_pt(172, 1.2, 44, 9, 1, "br1_a", 1, 0, 0)
	_pt(212, 1.2, 54, 10, 9, "br1_b", 0, 1, 0)
	_pt(240, 0.6, 60, 11, 9, "", 0, 1, 0)
	# Sector 3: the abandoned mill (open on the west side, the beam side).
	_pt(268, 0.6, 72, 11, 1, "mill_in", 0, 1, 1)
	_pt(286, 0.6, 86, 11, 1, "", 0, 1, 1)
	_pt(299, 0.6, 110, 11, 1, "mill", 0, 1, 1)
	_pt(289, 0.6, 134, 11, 1, "", 0, 1, 1)
	_pt(274, 0.6, 152, 11, 9, "mill_out", 0, 1, 0)
	_pt(258, 0.3, 170, 12, 9, "", 0, 1, 0)
	# Sector 4: the road goes under. Follow the posts.
	_pt(240, -0.15, 192, 12, 18, "flood_in", 0, 1, 0)
	_pt(212, -0.15, 220, 12, 18, "", 0, 1, 0)
	_pt(180, -0.15, 236, 12, 18, "flood", 0, 1, 0)
	_pt(150, -0.15, 233, 12, 18, "", 0, 1, 0)
	_pt(125, -0.15, 248, 12, 18, "", 0, 1, 0)
	_pt(102, 0.6, 262, 11, 9, "flood_out", 0, 1, 0)
	# Sector 5: the suspension bridge, two spans round a timber tower.
	_pt(92, 2.4, 266, 10, 1, "br2_ramp", 0, 1, 3)
	_pt(80, 4.0, 272, 10, 1, "br2_a", 1, 0, 0)
	_pt(25, 4.0, 345, 10, 1, "tower_a", 0, 0, 3)
	_pt(13, 4.0, 348, 10, 1, "tower_b", 1, 0, 0)
	_pt(-40, 4.0, 290, 10, 1, "br2_b", 0, 1, 3)
	# Sector 6: alligator alley, between two bodies of water.
	_pt(-55, 0.6, 280, 11, 9, "alley_in", 0, 1, 0)
	_pt(-80, 0.6, 262, 10, 16, "", 0, 1, 0)
	_pt(-105, 0.6, 236, 11, 9, "alley", 0, 1, 0)
	_pt(-128, 0.6, 205, 10, 16, "", 0, 1, 0)
	_pt(-145, 0.6, 172, 11, 9, "alley_out", 0, 1, 0)
	# Sector 7: firm forest road, the clean sprint home.
	_pt(-155, 0.8, 130, 14, 7, "forest", 0, 1, 0)
	_pt(-150, 1.0, 85, 15, 7, "", 0, 1, 0)
	_pt(-128, 0.9, 40, 15, 7, "sprint", 0, 1, 0)
	_pt(-90, 0.7, 15, 14, 7, "", 0, 1, 0)
	_close()
	span_a = [Vector2(80, 272), Vector2(25, 345)]
	span_b = [Vector2(13, 348), Vector2(-40, 290)]
	pontoon_line = [Vector2(46, 304), Vector2(-60, 298)]


# ---------------------------------------------------------------- ground
func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
	return p.distance_to(a + ab * t)

func _rect_dist(x: float, z: float, r: Rect2) -> float:
	var dx := maxf(maxf(r.position.x - x, x - r.end.x), 0.0)
	var dz := maxf(maxf(r.position.y - z, z - r.end.y), 0.0)
	return Vector2(dx, dz).length()

func _base_height(x: float, z: float) -> float:
	# Swamp just under the water, with wooded hummocks, and firm ground in
	# the forest to the west.
	var h := -1.2 + 0.25 * sin(x * 0.07) * sin(z * 0.06)
	var hum := _noise(x * 1.3, z * 1.3)
	if hum > 0.55:
		h = lerpf(h, 1.4, smoothstep(0.55, 0.8, hum))
	var f := _rect_dist(x, z, FOREST)
	h = lerpf(1.5 + _noise(x, z) * 1.5, h, smoothstep(0.0, 40.0, f))
	var edge := minf(minf(x - GRID_X0, GRID_X1 - x), minf(z - GRID_Z0, GRID_Z1 - z))
	return lerpf(6.0, h, smoothstep(0.0, 60.0, edge))

func _ground_post(x: float, z: float, h: float, dmin: float, nearest: Dictionary) -> float:
	var p := Vector2(x, z)
	# The creek under the first bridge.
	var cd := _seg_dist(p, Vector2(195, -40), Vector2(185, 140))
	if cd < 16.0:
		h = minf(h, lerpf(-5.0, h, smoothstep(6.0, 16.0, cd)))
	# The deep pool under the suspension bridge, except a shallow band
	# under the pontoons (fall in there and you just get wet).
	var sd := minf(_seg_dist(p, span_a[0], span_a[1]), _seg_dist(p, span_b[0], span_b[1]))
	var pd := _seg_dist(p, pontoon_line[0], pontoon_line[1])
	var deep := sd < 24.0 and Vector2(x, z).distance_to(Vector2(80, 272)) > 10.0 and Vector2(x, z).distance_to(Vector2(-40, 290)) > 10.0
	if deep:
		h = minf(h, lerpf(-6.0, h, smoothstep(14.0, 24.0, sd)))
	if pd < 12.0:
		h = lerpf(-0.6, h, smoothstep(8.0, 12.0, pd))
	# Under the tower island: firm.
	if p.distance_to(Vector2(19, 346)) < 9.0:
		h = maxf(h, 1.0)
	# The mill floor is flat and dry.
	var mc: Vector3 = MILL[0]
	var ms: Vector3 = MILL[1]
	if _rect_dist(x, z, Rect2(mc.x - ms.x * 0.5, mc.z - ms.z * 0.5, ms.x, ms.z)) < 2.0:
		h = 0.45
	# The swamp comes right up to the road: only a narrow bank either side.
	if not nearest.is_empty() and _rect_dist(x, z, FOREST) > 30.0 and _rect_dist(x, z, Rect2(mc.x - ms.x * 0.5, mc.z - ms.z * 0.5, ms.x, ms.z)) > 4.0:
		var ry0: float = (nearest.p as Vector3).y
		if ry0 > -0.5 and ry0 < 1.5:
			var swamp := _base_height(x, z)
			if not deep and pd >= 12.0 and cd >= 16.0:
				h = lerpf(minf(h, ry0 - 0.3), minf(h, swamp), smoothstep(1.5, 9.0, dmin))
	# Open-edged roads sit flush with the ground.
	if not nearest.is_empty() and int(nearest.bar) == 0 and int(nearest.fill) == 1:
		var ry: float = (nearest.p as Vector3).y
		if dmin < 6.0 and h < ry - 0.15 and ry > 0.0:
			h = lerpf(ry - 0.15, h, smoothstep(1.5, 6.0, dmin))
	return h

func _edge_y(_x: float, _z: float) -> float:
	return 6.0


# ---------------------------------------------------------------- features
func _features() -> void:
	_water()
	_swamp_road()
	_bridge1()
	_mill()
	_flooded()
	_bridge2()
	_pontoons()
	_alley()
	_forest_road()
	_swamp_life()
	_swamp_mud()


## Off the road the swamp is thick mud: you crawl, and go in too deep (stay
## in it too long) and a great head comes up out of it and swallows the car.
## Not in the dry forest at the end.
func _swamp_mud() -> void:
	var g := _group("SwampMud")
	# (Oct 8, Rauel: too easy to get off the map. Mud beside every road now,
	# the dry forest too, and a wall of fog along the edges that drags a car
	# flying off the road back down like mud.)
	var mf := _mud_field("MudField", "head", 4.5, g, [], 40.0)
	mf.set("air_drag", 2.4)
	_fog_curtains(g, 6.5, 9.0, 5.0, Color(0.56, 0.62, 0.55))


func _wood() -> StandardMaterial3D:
	return _mat(Color(0.36, 0.27, 0.18), 0.95)


func _water() -> void:
	var g := _group("Water")
	var water := ShaderMaterial.new()
	water.shader = load("res://shaders/sea.gdshader")
	water.set_shader_parameter("shallow", Color(0.2, 0.22, 0.12))
	water.set_shader_parameter("deep", Color(0.08, 0.1, 0.06))
	water.set_shader_parameter("shore_point", Vector2(100, 150))
	var q := PlaneMesh.new()
	q.size = Vector2(GRID_X1 - GRID_X0, GRID_Z1 - GRID_Z0)
	q.subdivide_width = 40
	q.subdivide_depth = 40
	_own(_mi("SwampWater", q, water, Transform3D(Basis.IDENTITY, Vector3((GRID_X0 + GRID_X1) * 0.5, WATER, (GRID_Z0 + GRID_Z1) * 0.5))), g)


func _swamp_road() -> void:
	var g := _group("SwampRoad")
	# Puddles across the line, roots that rattle, ruts in the mud stretch.
	var d := _nd("start", 20.0)
	var k := 0
	while d < _nd("br1_approach"):
		if k % 3 == 1:
			_pothole(_xform_on(d, rng.randf_range(-3.0, 3.0), 0.0).origin, 1.3, true, g)
		if k % 4 == 2:
			_rumble("Roots%d" % k, _xform_on(d), Vector3(10, 2, 3), g, 0.9)
		d += 11.0
		k += 1
	_rumble("Ruts", _xform_on(_nd("ruts")), Vector3(10, 2, 30), g, 1.3)
	# Standing water creeping onto the edges.
	d = _nd("start", -10.0)
	while d < _nd("br1_approach"):
		var s := -1.0 if int(d / 23.0) % 2 == 0 else 1.0
		var p := _xform_on(d, s * (_width_at(d) * 0.5 - 1.2), 0.03)
		_own(_mi("EdgeWater", _box(Vector3(3.2, 0.02, 7.0)), _mat(Color(0.2, 0.22, 0.14, 0.75), 0.05), p), g)
		d += 23.0
	var sf := _frame(_nd("start"))
	_own(_mi("StartBanner", _box(Vector3(18, 1.4, 0.3)), _mat(Color(0.3, 0.22, 0.14)), Transform3D(Basis.looking_at(sf[1], Vector3.UP), (sf[0] as Vector3) + Vector3(0, 6.5, 0))), g)
	_label("JEREMY SWAMP RD", (sf[0] as Vector3) + Vector3(0, 6.5, 0) - (sf[1] as Vector3) * 0.2, -(sf[1] as Vector3), 90, Color(0.95, 0.85, 0.55), g)
	for s: float in [-1.0, 1.0]:
		_own(_mi("BannerPost", _cyl(0.35, 7.0), _wood(), Transform3D(Basis.IDENTITY, (sf[0] as Vector3) + (sf[2] as Vector3) * s * 9.5 + Vector3(0, 3.5, 0))), g)
	var road_sign := _beside("start", 18.0, 9.0)
	_own(_mi("SignPost", _cyl(0.12, 3.0), _wood(), Transform3D(Basis.IDENTITY, road_sign + Vector3(0, 1.5, 0))), g)
	_label("JEREMY SWAMP RD", road_sign + Vector3(0, 3.0, 0), -(sf[1] as Vector3), 30, Color(1, 1, 1), g)


func _bridge1() -> void:
	var g := _group("TimberBridge")
	# Shaky, but forgiving: it teaches you that bridges move here.
	var b := _rope_bridge("FirstBridge", "br1_a", "br1_b", "shake", g, 2, 0.5)
	# Sunken supports and an incomplete rail.
	var wood := _wood()
	for i in 4:
		var p: Vector3 = _frame(lerpf(_nd("br1_a"), _nd("br1_b"), (i + 0.5) / 4.0))[0]
		for s: float in [-1.0, 1.0]:
			var r: Vector3 = _frame(lerpf(_nd("br1_a"), _nd("br1_b"), (i + 0.5) / 4.0))[2]
			_own(_mi("Pile", _cyl(0.35, 7.0, -1.0, 6), wood, Transform3D(Basis(Vector3.FORWARD, rng.randf_range(-0.12, 0.12)), p + r * s * 5.2 + Vector3(0, -3.0, 0))), g)
			if (i + int(s)) % 3 != 0:
				_own(_mi("RailPost", _box(Vector3(0.2, 1.2, 0.2)), wood, Transform3D(Basis.IDENTITY, p + r * s * 4.9 + Vector3(0, 0.4, 0))), g)
	_sfx_loop("Creak1", "res://assets/sfx/creak_loop.wav", _frame(_nd("br1_a", 18.0))[0], -6.0, 12.0, g)
	_sfx_loop("Creek", "res://assets/sfx/river_loop.wav", Vector3(192, 0, 50), -8.0, 16.0, g)
	var _u := b


func _mill() -> void:
	var g := _group("Mill")
	var wood := _mat(Color(0.32, 0.24, 0.16), 0.95)
	var c: Vector3 = MILL[0]
	var s: Vector3 = MILL[1]
	# Holes in the roof where it's fallen in: shafts of sunlight.
	var holes := [Rect2(275, 95, 10, 8), Rect2(295, 125, 8, 12), Rect2(300, 75, 9, 7)]
	_hull("MillShell", MILL, wood, g, holes, 7.0, false)
	for h: Rect2 in holes:
		var top := Vector3(h.get_center().x, c.y + s.y * 0.5, h.get_center().y)
		var shaft := _mat(Color(1.0, 0.95, 0.75, 0.12), 1.0, 0.0, 0.6)
		shaft.cull_mode = BaseMaterial3D.CULL_DISABLED
		# (Only where it doesn't stand in the road: a pale box across the road
		# read as a ramp you could drive up.)
		var beam_xf := Transform3D(Basis(Vector3.FORWARD, 0.25), top + Vector3(-1.2, -s.y * 0.5, 0))
		if _box_clear(beam_xf, Vector3(h.size.x * 0.8, s.y, h.size.y * 0.8), 1.0):
			_own(_mi("Sunbeam", _box(Vector3(h.size.x * 0.8, s.y, h.size.y * 0.8)), shaft, beam_xf), g)
		_light("ShaftLight", top + Vector3(0, -6, 0), Color(1.0, 0.92, 0.7), 1.6, 12.0, g)
	# Machinery the road weaves round: great gears turning, millstones,
	# drive shafts overhead, a broken stair, a fallen loft floor.
	var iron := _mat(Color(0.32, 0.28, 0.25), 0.6, 0.6)
	var k := 0
	for spec in [[Vector3(305, 4.0, 88), 3.6], [Vector3(310, 4.5, 120), 4.2], [Vector3(272, 3.5, 112), 3.0]]:
		var gp: Vector3 = spec[0]
		var r: float = spec[1]
		if _road_clear(gp.x, gp.z) < 1.5:
			continue
		var gear := Node3D.new()
		gear.name = "Gear%d" % k
		gear.set_script(load("res://scripts/spinner.gd"))
		gear.set("axis", Vector3.RIGHT)
		gear.set("speed", 0.08 * (1.0 if k % 2 == 0 else -1.0))
		gear.position = gp
		gear.add_child(_mi("Wheel", _cyl(r, 0.7, -1.0, 20), wood, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3.ZERO)))
		for t in 12:
			var a := TAU * t / 12.0
			gear.add_child(_mi("Tooth", _box(Vector3(0.7, 0.9, 0.9)), wood, Transform3D(Basis(Vector3.RIGHT, a), Vector3(0, cos(a) * (r + 0.3), sin(a) * (r + 0.3)))))
		_own(gear, g)
		_solid_box("GearFrame%d" % k, Vector3(1.2, gp.y + r, 2.0), Transform3D(Basis.IDENTITY, Vector3(gp.x, (gp.y + r) * 0.5, gp.z + r + 1.2)), iron, g)
		k += 1
	for mp in [Vector3(304, 0.45, 104), Vector3(278, 0.45, 96), Vector3(280, 0.45, 126)]:
		if _road_clear(mp.x, mp.z) > 2.5:
			_solid_cyl("Millstone", 2.4, 1.0, mp + Vector3(0, 0.5, 0), _mat(Color(0.55, 0.53, 0.5), 0.95), g)
	_own(_mi("DriveShaft", _cyl(0.4, 80.0, -1.0, 8), iron, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(290, 7.0, 110))), g)
	for i in 6:
		_own(_mi("Pulley", _cyl(1.0, 0.4, -1.0, 12), iron, Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.UP, 0.0), Vector3(290, 7.0, 75.0 + i * 14.0))), g)
	var loft_xf := Transform3D(Basis(Vector3.FORWARD, 0.28), Vector3(270, 3.0, 145))
	if _box_clear(loft_xf, Vector3(18, 0.5, 14), 1.0):
		_solid_box("Loft", Vector3(18, 0.5, 14), loft_xf, wood, g)
	for i in 6:
		_own(_mi("Stair", _box(Vector3(3.0, 0.3, 1.0)), wood, Transform3D(Basis.IDENTITY, Vector3(312, 0.6 + i * 0.8, 140.0 - i * 1.1))), g)
	# The old shaft beam: jump on and grind straight across the mill.
	var rail := _grind_rail("ShaftBeam", [Vector3(276, 1.8, 82), Vector3(279, 2.5, 96), Vector3(280, 2.6, 108), Vector3(277, 2.3, 120), Vector3(272, 1.8, 130)], g, true, 12.0)
	rail.set("color", Color(0.45, 0.38, 0.3))
	_label("↑ BEAM", Vector3(276, 3.5, 78), Vector3(0, 0, -1), 40, Color(0.95, 0.85, 0.5), g)
	# The waterwheel on the east side and its race.
	var ww := Node3D.new()
	ww.name = "Waterwheel"
	ww.set_script(load("res://scripts/spinner.gd"))
	ww.set("axis", Vector3.RIGHT)
	ww.set("speed", 0.12)
	ww.position = Vector3(c.x + s.x * 0.5 + 3.0, 3.0, 110)
	ww.add_child(_mi("Rim", _cyl(6.0, 2.4, -1.0, 24), wood, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3.ZERO)))
	for t in 14:
		var a := TAU * t / 14.0
		ww.add_child(_mi("Paddle", _box(Vector3(2.6, 0.2, 2.2)), wood, Transform3D(Basis(Vector3.RIGHT, a), Vector3(0, cos(a) * 6.3, sin(a) * 6.3))))
	_own(ww, g)
	_own(_mi("Race", _box(Vector3(4, 0.4, 70)), _mat(Color(0.22, 0.24, 0.15, 0.85), 0.1), Transform3D(Basis.IDENTITY, Vector3(c.x + s.x * 0.5 + 3.0, 0.1, 110))), g)
	for i in 4:
		_light("MillLamp%d" % i, Vector3(285.0 + (i % 2) * 14.0, 6.0, 80.0 + i * 20.0), Color(1.0, 0.85, 0.6), 1.2, 18.0, g)
	_audio_zone("MillInside", c, s, ["echo"], g)
	_sfx_loop("MillWorks", "res://assets/sfx/mill_loop.wav", c + Vector3(0, -2, 0), -4.0, 18.0, g)
	_label("OLD MILL", Vector3(268, 7.5, 61.4), Vector3(0, 0, -1), 120, Color(0.85, 0.78, 0.6), g)


func _flooded() -> void:
	var g := _group("Flooded")
	# Marker posts on both edges (white tops, red bands): the road you
	# can't see.
	var post := _wood()
	var white := _mat(Color(0.95, 0.95, 0.9), 0.5, 0.0, 0.4)
	var red := _mat(Color(0.85, 0.15, 0.1), 0.6)
	var d := _nd("flood_in", -6.0)
	var k := 0
	while d < _nd("flood_out", 2.0):
		for s: float in [-1.0, 1.0]:
			var p := _xform_on(d, s * (_width_at(d) * 0.5 + 0.6), 0.0).origin
			_solid_cyl("Marker%d" % k, 0.18, 2.4, Vector3(p.x, 1.0, p.z), post, g)
			_own(_mi("MarkerTop%d" % k, _cyl(0.2, 0.4), white, Transform3D(Basis.IDENTITY, Vector3(p.x, 2.3, p.z))), g)
			_own(_mi("MarkerBand%d" % k, _cyl(0.2, 0.25), red, Transform3D(Basis.IDENTITY, Vector3(p.x, 1.7, p.z))), g)
			k += 1
		d += 9.0
	# The road's water is lighter (shallower) than the swamp's.
	d = _nd("flood_in", -4.0)
	while d < _nd("flood_out"):
		_own(_mi("Shallows", _box(Vector3(_width_at(d), 0.02, 3.4)), _mat(Color(0.42, 0.4, 0.28, 0.4), 0.1), _xform_on(d, 0.0, 0.17)), g)
		d += 3.0
	# What the water hides (always in the same places): ruts, holes, and
	# stones at the edges.
	_rumble("SunkRuts1", _xform_on(_nd("flood", -14.0), 2.5), Vector3(4, 2, 16), g, 1.2)
	_rumble("SunkRuts2", _xform_on(_nd("flood", 26.0), -2.5), Vector3(4, 2, 14), g, 1.2)
	for spec in [["flood_in", 10.0, -2.8], ["flood", 6.0, 3.0], ["flood", 40.0, -3.0], ["flood_out", -16.0, 2.5]]:
		_pothole(_xform_on(_nd(spec[0], float(spec[1])), float(spec[2]), 0.0).origin, 1.5, true, g)
	_rocks(40, 110.0, 180.0, 260.0, 270.0, func(x, z, _gy): return _road_clear(x, z) > 1.0 and _road_clear(x, z) < 6.0, g, Vector2(0.6, 1.4), Color(0.45, 0.43, 0.38), 1.0)
	_sfx_loop("FloodWater", "res://assets/sfx/river_loop.wav", _frame(_nd("flood"))[0], -10.0, 20.0, g)


func _bridge2() -> void:
	var g := _group("SuspensionBridge")
	var wood := _wood()
	var a := _rope_bridge("SpanA", "br2_a", "tower_a", "shake", g, 2, 1.3)
	var b := _rope_bridge("SpanB", "tower_b", "br2_b", "shake", g, 2, 1.3)
	# The tower island and its timber tower; towers at both ends; the
	# suspension cables.
	var tower_mat := _mat(Color(0.3, 0.22, 0.15), 0.95)
	_solid_box("TowerIsland", Vector3(16, 4.5, 12), Transform3D(Basis(Vector3.UP, 0.1), Vector3(19, 1.25, 346)), _mat(Color(0.35, 0.33, 0.28), 0.95), g)
	var tops: Array = []
	for spec in [[Vector3(19, 0, 346), 18.0], [Vector3(84, 0, 268), 12.0], [Vector3(-44, 0, 293), 12.0]]:
		var tp: Vector3 = spec[0]
		var th: float = spec[1]
		# Legs either side of the deck, across the road's direction there.
		var best := 0.0
		var bd := 1e9
		var dd := _nd("br2_ramp")
		while dd < _nd("alley_in"):
			var q: Vector3 = _frame(dd)[0]
			var dist := Vector2(q.x - tp.x, q.z - tp.z).length()
			if dist < bd:
				bd = dist
				best = dd
			dd += 1.0
		var tf := _frame(best)
		var across: Vector3 = tf[2]
		var centre: Vector3 = tf[0]
		centre.y = 0.0
		var lb := Basis.looking_at(Vector3(tf[1].x, 0, tf[1].z).normalized(), Vector3.UP)
		for s: float in [-1.0, 1.0]:
			_solid_box("TowerLeg", Vector3(1.2, th, 1.2), Transform3D(lb, centre + across * s * 6.8 + Vector3(0, th * 0.5 + 3.0, 0)), tower_mat, g)
		_own(_mi("TowerBeam", _box(Vector3(14.6, 1.0, 1.4)), tower_mat, Transform3D(lb, centre + Vector3(0, th + 3.0, 0))), g)
		tops.append(centre + Vector3(0, th + 3.0, 0))
	var cable := _mat(Color(0.2, 0.18, 0.15), 0.8)
	for spec in [[tops[1], tops[0], "br2_a", "tower_a"], [tops[0], tops[2], "tower_b", "br2_b"]]:
		var t0: Vector3 = spec[0]
		var t1: Vector3 = spec[1]
		for i in 10:
			var k := (i + 0.5) / 10.0
			var top := t0.lerp(t1, k) + Vector3(0, -sin(k * PI) * 7.0, 0)
			var deck: Vector3 = _frame(lerpf(_nd(spec[2]), _nd(spec[3]), k))[0] + Vector3(0, -sin(k * PI) * 1.3, 0)
			for s: float in [-1.0, 1.0]:
				var r: Vector3 = _frame(lerpf(_nd(spec[2]), _nd(spec[3]), k))[2]
				var dp := deck + r * s * 5.2
				var tpp := top + r * s * 6.5
				_own(_mi("Hanger", _box(Vector3(0.08, maxf(tpp.y - dp.y, 0.5), 0.08)), cable, Transform3D(Basis.IDENTITY, Vector3((dp.x + tpp.x) * 0.5, (dp.y + tpp.y) * 0.5, (dp.z + tpp.z) * 0.5))), g)
	# The marker for the drop: halfway across span A, a broken rail.
	var mid: Vector3 = _frame(lerpf(_nd("br2_a"), _nd("tower_a"), 0.45))[0]
	_label("↙ PONTOONS", mid + Vector3(0, 4.0, 0), -(_frame(lerpf(_nd("br2_a"), _nd("tower_a"), 0.4))[1] as Vector3), 50, Color(0.95, 0.85, 0.5), g)
	_sfx_loop("Creak2", "res://assets/sfx/creak_loop.wav", mid, -2.0, 18.0, g)
	_sfx_loop("Creak3", "res://assets/sfx/creak_loop.wav", _frame(lerpf(_nd("tower_b"), _nd("br2_b"), 0.5))[0], -3.0, 18.0, g)
	var _u := [a, b]


func _pontoons() -> void:
	var g := _group("Pontoons")
	# Old dock sections, pontoon drums, a broken bridge piece: they float,
	# bob, and dip under you. Gaps of open water between some of them.
	var p0: Vector2 = pontoon_line[0]
	var p1: Vector2 = pontoon_line[1]
	var n := 8
	var dir := (p1 - p0).normalized()
	var yaw := atan2(-dir.x, -dir.y)
	for i in n:
		var k := float(i) / (n - 1)
		var c := p0.lerp(p1, k) + Vector2(-dir.y, dir.x) * sin(k * PI * 2.0) * 3.0
		var size := Vector3(8.0, 0.8, 9.6) if i % 3 != 1 else Vector3(7.0, 0.8, 8.0)
		var pt := AnimatableBody3D.new()
		pt.name = "Pontoon%d" % i
		pt.set_script(load("res://scripts/pontoon.gd"))
		pt.set("size", size)
		pt.set("phase", float(i) * 0.37)
		pt.transform = Transform3D(Basis(Vector3.UP, yaw + sin(i * 1.7) * 0.15), Vector3(c.x, 0.35 - size.y * 0.5, c.y))
		pt.set_meta("surface", "wood")
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = size
		cs.shape = sh
		pt.add_child(cs)
		var col := Color(0.42, 0.32, 0.2) if i % 3 != 1 else Color(0.35, 0.36, 0.38)
		pt.add_child(_mi("Deck", _box(size), _mat(col, 0.9, 0.0 if i % 3 != 1 else 0.4)))
		for b in 3:
			pt.add_child(_mi("Drum", _cyl(0.7, size.x - 0.6, -1.0, 10), _mat(Color(0.25, 0.3, 0.32), 0.6, 0.5), Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0, -0.6, -size.z * 0.3 + b * size.z * 0.3))))
		_own(pt, g)
	# The landing dock at the far end, back onto the road.
	var end := Vector3(-70, 0.3, 281)
	var to_road := Vector2(-80, 262) - Vector2(-62, 296)
	yaw = atan2(-to_road.x, -to_road.y)
	_solid_box("Dock", Vector3(10, 0.6, 18), Transform3D(Basis(Vector3.UP, yaw), end), _wood(), g, "wood")
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			_own(_mi("DockPile", _cyl(0.3, 3.0, -1.0, 6), _wood(), Transform3D(Basis.IDENTITY, end + Basis(Vector3.UP, yaw) * Vector3(s * 4.6, -1.0, t * 7.4))), g)


# ---- Sector 6: alligator alley
func _alley() -> void:
	var g := _group("AlligatorAlley")
	# The big scarred one, always here, lying across the left of the road.
	var ad := _nd("alley")
	var af := _frame(ad)
	var w := _width_at(ad)
	var gp: Vector3 = (af[0] as Vector3) - (af[2] as Vector3) * (w * 0.5 - 1.8)
	var fwd := (af[1] as Vector3)
	_gator("BigScar", Vector3(gp.x, 0.6, gp.z), Basis.looking_at(Vector3(fwd.x, 0, fwd.z).rotated(Vector3.UP, 0.35).normalized(), Vector3.UP), 1.7, g, true, true)
	var post := Node3D.new()
	post.name = "BigScarPost"
	post.set_script(load("res://scripts/road_post.gd"))
	post.set("half_width", 2.4)
	post.set("margin", 2.2)
	post.set("side", 1.0)
	post.position = gp
	_own(post, g)
	_label("!", gp + Vector3(0, 4.0, 0), -fwd, 80, Color(1, 0.8, 0.3), g)
	# Two that cross the road, slowly, now and then (the AI waits).
	for spec in [["alley_in", 16.0, 0.0], ["alley", 34.0, 0.5]]:
		var cd := _nd(spec[0], float(spec[1]))
		var cf := _frame(cd)
		var cw := _width_at(cd)
		var a: Vector3 = (cf[0] as Vector3) - (cf[2] as Vector3) * (cw * 0.5 + 5.0)
		var b: Vector3 = (cf[0] as Vector3) + (cf[2] as Vector3) * (cw * 0.5 + 5.0)
		var m := Node3D.new()
		m.name = "Crosser"
		m.set_script(load("res://scripts/mover.gd"))
		m.set("from", Vector3(a.x, 0.5, a.z))
		m.set("to", Vector3(b.x, 0.5, b.z))
		m.set("speed", 2.4)
		m.set("pause", 6.0 + float(spec[2]) * 4.0)
		m.set("radius", 2.2)
		m.set("ai_wait", true)
		m.position = (a + b) * 0.5
		var body := _gator_mesh(1.1)
		m.add_child(body)
		_own(m, g)
	# Resting on the banks, floating, half in the mud.
	var k := 0
	for i in 40:
		var d := lerpf(_nd("alley_in"), _nd("alley_out"), rng.randf())
		var s := -1.0 if i % 2 == 0 else 1.0
		var off := _width_at(d) * 0.5 + rng.randf_range(3.0, 14.0)
		var p := _xform_on(d, s * off, 0.0).origin
		var gy := _ground_at(p.x, p.z)
		var yaw := rng.randf() * TAU
		if gy > -0.2:
			_gator("Bank%d" % k, Vector3(p.x, gy, p.z), Basis(Vector3.UP, yaw), rng.randf_range(0.8, 1.2), g, _road_clear(p.x, p.z) < 6.0, false)
		else:
			_floater(Vector3(p.x, WATER, p.z), yaw, g)
		k += 1
	_sfx_loop("AlleySwamp", "res://assets/sfx/swamp_loop.wav", af[0], -2.0, 26.0, g)


func _gator_mesh(s: float) -> Node3D:
	var n := Node3D.new()
	n.name = "Gator"
	var skin := _mat(Color(0.2, 0.24, 0.14), 0.85)
	var belly := _mat(Color(0.5, 0.48, 0.32), 0.9)
	n.add_child(_mi("Body", _box(Vector3(1.6, 0.8, 4.2) * s), skin, Transform3D(Basis.IDENTITY, Vector3(0, 0.45, 0) * s)))
	n.add_child(_mi("Belly", _box(Vector3(1.4, 0.3, 3.8) * s), belly, Transform3D(Basis.IDENTITY, Vector3(0, 0.15, 0) * s)))
	n.add_child(_mi("Head", _box(Vector3(1.0, 0.55, 1.4) * s), skin, Transform3D(Basis.IDENTITY, Vector3(0, 0.45, -2.7) * s)))
	n.add_child(_mi("Snout", _box(Vector3(0.75, 0.4, 1.6) * s), skin, Transform3D(Basis.IDENTITY, Vector3(0, 0.35, -4.1) * s)))
	for side: float in [-1.0, 1.0]:
		n.add_child(_mi("Eye", _sphere(0.16 * s, 6), _mat(Color(0.85, 0.75, 0.2), 0.3), Transform3D(Basis.IDENTITY, Vector3(side * 0.35, 0.8, -2.9) * s)))
		for z in [-1.4, 1.2]:
			n.add_child(_mi("Leg", _box(Vector3(0.5, 0.35, 0.6) * s), skin, Transform3D(Basis(Vector3.UP, side * 0.5), Vector3(side * 1.0, 0.2, z) * s)))
	for i in 6:
		n.add_child(_mi("Ridge", _box(Vector3(0.3, 0.25, 0.4) * s), skin, Transform3D(Basis.IDENTITY, Vector3(0, 0.95, -1.6 + i * 0.7) * s)))
	n.add_child(_mi("Tail", _cyl(0.5 * s, 4.0 * s, 0.1 * s, 8), skin, Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.FORWARD, 0.0), Vector3(0, 0.4, 4.0) * s)))
	return n


func _gator(node_name: String, p: Vector3, basis: Basis, s: float, parent: Node, solid: bool, scarred: bool) -> void:
	var body := _gator_mesh(s)
	body.name = node_name
	body.transform = Transform3D(basis, p)
	if scarred:
		for i in 4:
			body.add_child(_mi("Scar", _box(Vector3(1.4, 0.05, 0.12) * s), _mat(Color(0.65, 0.62, 0.5)), Transform3D(Basis(Vector3.UP, 0.4 * (i - 1.5)), Vector3(0.1, 0.87, -0.8 + i * 0.6) * s)))
	_own(body, parent)
	if solid:
		_solid_box(node_name + "Body", Vector3(1.8, 1.2, 8.5) * s, Transform3D(basis, p + basis * (Vector3(0, 0.6, -0.5) * s)), _mat(Color(0, 0, 0, 0.0)), parent)


func _floater(p: Vector3, yaw: float, parent: Node) -> void:
	var n := Node3D.new()
	n.name = "Floater"
	n.transform = Transform3D(Basis(Vector3.UP, yaw), p)
	var skin := _mat(Color(0.18, 0.22, 0.13), 0.7)
	n.add_child(_mi("Snout", _box(Vector3(0.7, 0.2, 2.2)), skin, Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0))))
	for side: float in [-1.0, 1.0]:
		n.add_child(_mi("Eye", _sphere(0.15, 6), _mat(Color(0.85, 0.75, 0.2), 0.3), Transform3D(Basis.IDENTITY, Vector3(side * 0.3, 0.15, 1.0))))
	n.add_child(_mi("Back", _box(Vector3(1.0, 0.1, 2.6)), skin, Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 2.6))))
	_own(n, parent)


func _forest_road() -> void:
	var g := _group("ForestRoad")
	_trees(260, FOREST.position.x, FOREST.position.y, FOREST.end.x, FOREST.end.y, func(_x, _z, gy): return gy > 0.6, g, Color(0.14, 0.3, 0.12), Color(0.22, 0.38, 0.15), 6.0, Vector2(10.0, 18.0))
	_sfx_loop("ForestBirds", "res://assets/sfx/swamp_loop.wav", _frame(_nd("forest"))[0], -8.0, 24.0, g)


func _swamp_life() -> void:
	var g := _group("SwampLife")
	# Cypress-like trees on the hummocks, dead trunks standing in the water,
	# lily pads, reeds, hanging moss.
	_trees(420, GRID_X0, GRID_Z0, GRID_X1, GRID_Z1, func(x, z, gy): return gy > 0.3 and _rect_dist(x, z, FOREST) > 10.0, g, Color(0.16, 0.26, 0.12), Color(0.26, 0.34, 0.16), 5.0, Vector2(9.0, 16.0))
	var dead: Array = []
	var pads: Array = []
	var pc: Array = []
	var reeds: Array = []
	var rc: Array = []
	var tries := 0
	while (dead.size() < 120 or pads.size() < 900 or reeds.size() < 2600) and tries < 40000:
		tries += 1
		var x := rng.randf_range(GRID_X0 + 20.0, GRID_X1 - 20.0)
		var z := rng.randf_range(GRID_Z0 + 20.0, GRID_Z1 - 20.0)
		var clear := _road_clear(x, z)
		if clear < 2.0:
			continue
		var gy := _ground_at(x, z)
		if gy < -0.2 and dead.size() < 120 and rng.randf() < 0.05 and clear > 6.0:
			var h := rng.randf_range(4.0, 10.0)
			dead.append(Transform3D(Basis.from_scale(Vector3(1, h, 1)).rotated(Vector3.FORWARD, rng.randf_range(-0.15, 0.15)), Vector3(x, gy + h * 0.5, z)))
		elif gy < -0.1 and pads.size() < 900 and rng.randf() < 0.5:
			pads.append(Transform3D(Basis.from_scale(Vector3(1, 1, 1) * rng.randf_range(0.5, 1.1)), Vector3(x, WATER + 0.02, z)))
			pc.append(Color(0.25, 0.42, 0.18).lerp(Color(0.38, 0.5, 0.22), rng.randf()))
		elif gy > -0.6 and gy < 0.8 and reeds.size() < 2600:
			reeds.append(Transform3D(Basis.from_scale(Vector3(0.6, rng.randf_range(1.6, 2.8), 0.6)).rotated(Vector3.UP, rng.randf() * TAU), Vector3(x, maxf(gy, WATER - 0.2), z)))
			rc.append(Color(0.3, 0.33, 0.17).lerp(Color(0.45, 0.42, 0.24), rng.randf()))
	_scatter("DeadTrunks", _cyl(0.35, 1.0, 0.2, 6), _mat(Color(0.3, 0.27, 0.22), 0.95), dead, [], g)
	_scatter("LilyPads", _cyl(0.6, 0.02, -1.0, 8), _vertex_color_mat(0.8), pads, pc, g, false)
	_scatter("Reeds", _tuft(), _blade_mat(), reeds, rc, g, false)
	for spot in [Vector3(80, 1, 80), Vector3(200, 1, 300), Vector3(-80, 1, 150), Vector3(330, 1, 220)]:
		_sfx_loop("Swamp", "res://assets/sfx/swamp_loop.wav", spot, -4.0, 30.0, g)
	_audio_zone("SwampHush", Vector3(100, 2, 180), Vector3(400, 10, 400), ["hush"], g)


func _tuft() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var a := TAU * float(i) / 6.0 + 0.4 * sin(i * 3.1)
		var lean := Vector3(cos(a), 0, sin(a)) * (0.15 + 0.12 * float(i % 3))
		var side := Vector3(-sin(a), 0, cos(a)) * 0.07
		var base := Vector3(cos(a), 0, sin(a)) * 0.1
		var tip := base + lean + Vector3(0, 0.8 + 0.2 * float((i * 5) % 4) / 3.0, 0)
		st.set_normal(Vector3(cos(a), 0.4, sin(a)).normalized())
		st.add_vertex(base - side)
		st.add_vertex(base + side)
		st.add_vertex(tip)
	return st.commit()


func _blade_mat() -> StandardMaterial3D:
	var m := _vertex_color_mat(0.9)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
