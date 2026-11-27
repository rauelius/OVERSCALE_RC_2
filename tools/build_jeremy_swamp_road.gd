extends "res://tools/concept_kit.gd"
## Track: Jeremy Swamp Road (Southbury, CT), from the Connecticut track
## bible part 2. Water slowly taking back an old road. The narrow rutted
## swamp road → the first timber bridge (it moves) → through the
## abandoned mill (round the machinery, or jump onto the old shaft beam and
## grind across) → the flooded road, driven by its marker posts → the big
## suspension bridge (or drop off it halfway onto the floating pontoons)
## → alligator alley, round the big scarred one → the dry forest sprint.
## Dressed from Rauel's concept (Oct 9): a golden morning in a misty swamp:
## bald cypresses dripping Spanish moss, cypress knees and lily pads in
## dark water, sunbeams through the mist, an old plank mill with a rusty
## tin roof, its waterwheel running and a wooden crane, a cracked wet
## asphalt road with yellow reflector posts, boardwalk fences.
## Run: godot --headless --path . --script res://tools/build_jeremy_swamp_road.gd
## Then (Nov 1, performance): godot --headless --path . -s res://tools/merge_small_scatters.gd -- res://scenes/tracks/jeremy_swamp_road.tscn
##   (bakes the thousands of one-off dressing pieces into a few hundred meshes)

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
	LOOK = {"sky": "table_mountain_2_puresky", "warmth": 0.8, "nature": true, "kerbs": true, "min_sun": 22.0, "haze": 0.0019, "saturation": 1.15, "asphalt": Color(0.78, 0.76, 0.72), "asphalt_gain": 1.45}
	AMBIENT = 0.75
	FOG = {"color": Color(0.86, 0.8, 0.62), "density": 0.0019}
	CHECKPOINTS = ["start", "ruts", "br1_b", "mill", "flood", "flood_out", "alley", "forest", "sprint"]
	PADS = [["sprint", 10.0, 0.0], ["forest", 20.0, 0.0], ["br1_b", 18.0, 0.0]]
	ITEM_ROWS = [[0, 1, 0.5], [3, 4, 0.6], [6, 7, 0.5]]
	AMBIENCE_SPOTS = [["Swamp", Vector3(100, 1, 150)]]
	WIND_DB = -26.0
	ROAD_SIDE_COLOR = Color(0.3, 0.24, 0.16)


# ---------------------------------------------------------------- route
func _route() -> void:
	# Sector 1: the swamp road. Narrow dirt, ruts, mud, water at the edges.
	_pt(-45, 0.6, 6, 12, 6, "road_in", 0, 1, 0)
	_pt(0, 0.6, 0, 12, 6, "start", 0, 1, 0)
	_pt(55, 0.6, -8, 11, 6, "", 0, 1, 0)
	_pt(100, 0.55, 2, 11, 16, "ruts", 0, 1, 0)
	_pt(135, 0.6, 22, 11, 6, "", 0, 1, 0)
	_pt(160, 0.8, 38, 10, 6, "br1_approach", 0, 1, 0)
	# Sector 2: the first timber bridge over the creek.
	_pt(172, 1.2, 44, 9, 1, "br1_a", 1, 0, 0)
	_pt(212, 1.2, 54, 10, 6, "br1_b", 0, 1, 0)
	_pt(240, 0.6, 60, 11, 6, "", 0, 1, 0)
	# Sector 3: the abandoned mill (open on the west side, the beam side).
	_pt(268, 0.6, 72, 11, 1, "mill_in", 0, 1, 1)
	_pt(286, 0.6, 86, 11, 1, "", 0, 1, 1)
	_pt(299, 0.6, 110, 11, 1, "mill", 0, 1, 1)
	_pt(289, 0.6, 134, 11, 1, "", 0, 1, 1)
	_pt(274, 0.6, 152, 11, 6, "mill_out", 0, 1, 0)
	_pt(258, 0.3, 170, 12, 6, "", 0, 1, 0)
	# Sector 4: the road goes under. Follow the posts.
	_pt(240, -0.15, 192, 12, 18, "flood_in", 0, 1, 0)
	_pt(212, -0.15, 220, 12, 18, "", 0, 1, 0)
	_pt(180, -0.15, 236, 12, 18, "flood", 0, 1, 0)
	_pt(150, -0.15, 233, 12, 18, "", 0, 1, 0)
	_pt(125, -0.15, 248, 12, 18, "", 0, 1, 0)
	_pt(102, 0.6, 262, 11, 6, "flood_out", 0, 1, 0)
	# Sector 5: the suspension bridge, two spans round a timber tower.
	_pt(92, 2.4, 266, 10, 1, "br2_ramp", 0, 1, 3)
	_pt(80, 4.0, 272, 10, 1, "br2_a", 1, 0, 0)
	_pt(25, 4.0, 345, 10, 1, "tower_a", 0, 0, 3)
	_pt(13, 4.0, 348, 10, 1, "tower_b", 1, 0, 0)
	_pt(-40, 4.0, 290, 10, 1, "br2_b", 0, 1, 3)
	# Sector 6: alligator alley, between two bodies of water.
	_pt(-55, 0.6, 280, 11, 6, "alley_in", 0, 1, 0)
	_pt(-80, 0.6, 262, 10, 16, "", 0, 1, 0)
	_pt(-105, 0.6, 236, 11, 6, "alley", 0, 1, 0)
	_pt(-128, 0.6, 205, 10, 16, "", 0, 1, 0)
	_pt(-145, 0.6, 172, 11, 6, "alley_out", 0, 1, 0)
	# Sector 7: firm forest road, the clean sprint home.
	_pt(-155, 0.8, 130, 14, 6, "forest", 0, 1, 0)
	_pt(-150, 1.0, 85, 15, 6, "", 0, 1, 0)
	_pt(-128, 0.9, 40, 15, 6, "sprint", 0, 1, 0)
	_pt(-90, 0.7, 15, 14, 6, "", 0, 1, 0)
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
	_concept()


## Off the road the swamp is thick mud: you crawl, and go in too deep (stay
## in it too long) and a great head comes up out of it and swallows the car.
## Not in the dry forest at the end.
func _swamp_mud() -> void:
	var g := _group("SwampMud")
	# (Oct 8, Rauel: too easy to get off the map. Mud beside every road now,
	# the dry forest too, and a wall of fog along the edges that drags a car
	# flying off the road back down like mud.)
	var mf := _mud_field("MudField", "head", 4.5, g, [], 40.0)
	# (Nov 27, Rauel: the alligator eating a car in the water too long, and
	# the fog's drag, got in the way of falling off and the drone; off the
	# road works like every other level now: the drone fetches you.)
	mf.set("bog", false)
	mf.set("air_drag", 0.0)
	# (Oct 9: low, warm morning mist rather than tall grey walls.)
	# (Oct 24, Rauel: all the fog, like Dudleytown's: soft banks, not
	# sheets. The dry pass keeps the rest of the layout as it was.)
	_fog_curtains(g, 8.0, 4.5, 6.0, Color(0.9, 0.86, 0.72), _not_mill, 0.6, true)
	_fog_banks(g, 8.0, 4.0, 4.5, Color(0.9, 0.86, 0.72), _not_mill, 0.7)


func _not_mill(x: float, z: float) -> bool:
	var mc: Vector3 = MILL[0]
	var ms: Vector3 = MILL[1]
	return _rect_dist(x, z, Rect2(mc.x - ms.x * 0.5, mc.z - ms.z * 0.5, ms.x, ms.z)) > 4.0


func _wood() -> StandardMaterial3D:
	return _mat(Color(0.36, 0.27, 0.18), 0.95)


func _water() -> void:
	var g := _group("Water")
	var water := ShaderMaterial.new()
	water.shader = load("res://shaders/sea.gdshader")
	water.set_shader_parameter("shallow", Color(0.16, 0.26, 0.24))
	water.set_shader_parameter("deep", Color(0.04, 0.1, 0.12))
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
		# (A soft-edged oval puddle, dark and glassy, not a grey slab.)
		p.basis = p.basis * Basis.from_scale(Vector3(1.5, 1.0, 3.4))
		_own(_mi("EdgeWater", _cyl(1.0, 0.02, 1.0, 18), _mat(Color(0.1, 0.12, 0.08, 0.7), 0.03, 0.3), p), g)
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
	var wood := _tex_mat(Color(0.5, 0.4, 0.3), "planks", 0.18, 0.95)
	var c: Vector3 = MILL[0]
	var s: Vector3 = MILL[1]
	# Holes in the roof where it's fallen in: shafts of sunlight.
	var holes := [Rect2(275, 95, 10, 8), Rect2(295, 125, 8, 12), Rect2(300, 75, 9, 7)]
	_hull("MillShell", MILL, wood, g, holes, 7.0, false)
	for h: Rect2 in holes:
		var top := Vector3(h.get_center().x, c.y + s.y * 0.5, h.get_center().y)
		# (Only where it doesn't stand in the road: a pale box across the road
		# read as a ramp you could drive up.)
		var beam_xf := Transform3D(Basis(Vector3.FORWARD, 0.25), top + Vector3(-1.2, -s.y * 0.5, 0))
		if _box_clear(beam_xf, Vector3(h.size.x * 0.8, s.y, h.size.y * 0.8), 1.0):
			# (Oct 9: a soft additive shaft, not a pale glass box.)
			var sm := ShaderMaterial.new()
			sm.shader = load("res://shaders/light_shaft.gdshader")
			sm.set_shader_parameter("strength", 0.16)
			sm.set_shader_parameter("color", Color(1.0, 0.9, 0.65))
			var sb := _mi("Sunbeam", _cyl(1.0, 1.0, -1.0, 14), sm, Transform3D(beam_xf.basis * Basis.from_scale(Vector3(h.size.x * 0.4, s.y, h.size.y * 0.4)), beam_xf.origin))
			sb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_own(sb, g)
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
				var dk := lerpf(_nd(spec[2]), _nd(spec[3]), k)
				var r: Vector3 = _frame(dk)[2]
				# (Hung just outside the deck's edge: at 5.2 m they came down
				# onto the road where it's narrower.)
				var hw := maxf(_width_at(dk) * 0.5 + 0.4, 5.2)
				var dp := deck + r * s * hw
				var tpp := top + r * s * maxf(hw, 6.5)
				# (Straight up from the deck's edge: halfway to the cable over a
				# curving deck put some on the road.)
				_own(_mi("Hanger", _box(Vector3(0.08, maxf(tpp.y - dp.y, 0.5), 0.08)), cable, Transform3D(Basis.IDENTITY, Vector3(dp.x, (dp.y + tpp.y) * 0.5, dp.z))), g)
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
		# A solid one is drawn to fit its box: a shorter tail, legs tucked in
		# (they stuck out of it and cars drove through them). The box stays
		# the size the AI's way past is set for (wider, the player's car
		# caught on it in Alligator Alley).
		var tail := body.get_node_or_null("Tail") as MeshInstance3D
		if tail:
			tail.mesh = _cyl(0.5 * s, 1.6 * s, 0.1 * s, 8)
			tail.position = Vector3(0, 0.4, 2.9) * s
		for c in body.get_children():
			var mi := c as MeshInstance3D
			if mi and mi.mesh is BoxMesh and ((mi.mesh as BoxMesh).size - Vector3(0.5, 0.35, 0.6) * s).length() < 0.01:
				mi.position.x = signf(mi.position.x) * 0.72 * s   # (a leg)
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
	_trees(220, GRID_X0, GRID_Z0, GRID_X1, GRID_Z1, func(x, z, gy): return gy > 0.3 and _rect_dist(x, z, FOREST) > 10.0, g, Color(0.16, 0.26, 0.12), Color(0.26, 0.34, 0.16), 5.0, Vector2(9.0, 16.0))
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


# ================================================================ the concept
var _bark: StandardMaterial3D
var _moss_m: StandardMaterial3D
var _crowns: Array[StandardMaterial3D] = []
var _knee_m: StandardMaterial3D
var _plank_m: StandardMaterial3D
var _rust_m: ShaderMaterial
var _reflect_m: StandardMaterial3D


func _concept() -> void:
	var g := _group("Concept")
	_bark = _mat(Color(0.36, 0.26, 0.18), 0.95)
	_moss_m = _mat(Color(0.6, 0.64, 0.44), 0.95)
	for c: Color in [Color(0.28, 0.4, 0.14), Color(0.36, 0.48, 0.16), Color(0.24, 0.36, 0.13)]:
		_crowns.append(_mat(c, 0.9))
	_knee_m = _mat(Color(0.42, 0.3, 0.2), 0.95)
	_plank_m = _tex_mat(Color(0.55, 0.42, 0.3), "planks", 0.2, 0.9)
	_rust_m = _blocks(Color(0.58, 0.3, 0.16), Color(0.44, 0.24, 0.15), Color(0.3, 0.17, 0.1), Vector2(0.45, 3.2), 0.06)
	_reflect_m = _mat(Color(1.0, 0.8, 0.1), 0.4, 0.0, 1.6)
	_rope = _mat(Color(0.3, 0.26, 0.2), 0.9)
	_cypresses()
	_knees_and_logs()
	_cattails()
	_mill_dress()
	_reflector_posts()
	_bridge_fences()
	_sunbeams(g)
	_flush_parts(g)


## A bald cypress: a flared, buttressed base, a straight trunk, flat
## layered crowns and Spanish moss hanging from the branches.
func _cypress(p: Vector3, h: float) -> void:
	var r := h * 0.035
	_part(_cyl(r * 3.0, h * 0.18, r * 1.2, 10), _bark, Transform3D(Basis.IDENTITY, p + Vector3(0, h * 0.09, 0)))
	_part(_cyl(r * 1.2, h * 0.85, r * 0.55, 8), _bark, Transform3D(Basis.IDENTITY, p + Vector3(0, h * 0.18 + h * 0.42, 0)))
	var layers := 2 + rng.randi() % 3
	for k in layers:
		var y := h * (0.62 + 0.13 * k)
		var a := rng.randf() * TAU
		var off := Vector3(cos(a), 0, sin(a)) * h * 0.08
		var w := h * (0.34 - 0.06 * k) * rng.randf_range(0.85, 1.15)
		var top := p + Vector3(0, y, 0) + off
		_beam(p + Vector3(0, y - h * 0.05, 0), top, r * 0.5, _bark, 5)
		_part(_sphere(1.0, 10), _crowns[(k + int(h)) % _crowns.size()], Transform3D(Basis.from_scale(Vector3(w, w * 0.3, w * 0.9)), top))
		# Moss trailing under each crown.
		for m in 4:
			var ma := rng.randf() * TAU
			var mp := top + Vector3(cos(ma), 0, sin(ma)) * w * rng.randf_range(0.3, 0.8) - Vector3(0, w * 0.2, 0)
			var ml := rng.randf_range(2.0, 4.5) * h / 14.0
			_part(_cyl(0.05, ml, 0.28, 5), _moss_m, Transform3D(Basis(Vector3.FORWARD, rng.randf_range(-0.1, 0.1)), mp - Vector3(0, ml * 0.5, 0)))


func _cypresses() -> void:
	var n := 0
	for tries in 6000:
		if n >= 170:
			break
		var x := rng.randf_range(GRID_X0 + 25.0, GRID_X1 - 25.0)
		var z := rng.randf_range(GRID_Z0 + 25.0, GRID_Z1 - 25.0)
		if _rect_dist(x, z, FOREST) < 15.0:
			continue
		var c := _road_clear(x, z)
		if c < 6.0:
			continue
		var gy := _ground_at(x, z)
		if gy < -2.0 or gy > 2.0:
			continue
		# Thicker near the road (that's what you see), tall ones further out.
		if c > 50.0 and tries % 3 != 0:
			continue
		var h := rng.randf_range(12.0, 22.0) if c < 40.0 else rng.randf_range(20.0, 30.0)
		_cypress(Vector3(x, minf(gy, WATER + 0.3), z), h)
		# Knees round the trunk.
		for k in rng.randi_range(2, 5):
			var a := rng.randf() * TAU
			var q := Vector3(x, WATER - 0.2, z) + Vector3(cos(a), 0, sin(a)) * rng.randf_range(1.5, 4.0)
			var kh := rng.randf_range(0.6, 1.8)
			_part(_cyl(kh * 0.28, kh, 0.04, 6), _knee_m, Transform3D(Basis.IDENTITY, q + Vector3(0, kh * 0.5, 0)))
		n += 1


## Cypress knees and mossy logs in the water along the road.
func _knees_and_logs() -> void:
	var d := 0.0
	while d < road_len:
		var f := _frame(d)
		var p: Vector3 = f[0]
		if p.y < 2.0 and _rect_dist(p.x, p.z, FOREST) > 20.0:
			for s: float in [-1.0, 1.0]:
				if rng.randf() < 0.55:
					var q: Vector3 = p + (f[2] as Vector3) * s * (_width_at(d) * 0.5 + rng.randf_range(3.0, 8.0))
					if _road_clear(q.x, q.z) > 2.0 and _ground_at(q.x, q.z) < 0.3:
						var kh := rng.randf_range(0.6, 2.0)
						_part(_cyl(kh * 0.3, kh, 0.05, 6), _knee_m, Transform3D(Basis.IDENTITY, Vector3(q.x, WATER - 0.3 + kh * 0.5, q.z)))
				if rng.randf() < 0.12:
					var q: Vector3 = p + (f[2] as Vector3) * s * (_width_at(d) * 0.5 + rng.randf_range(4.0, 10.0))
					if _road_clear(q.x, q.z) > 3.0:
						var ll := rng.randf_range(5.0, 10.0)
						var lb := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, PI * 0.5)
						_part(_cyl(0.5, ll, 0.45, 8), _bark, Transform3D(lb, Vector3(q.x, WATER + 0.15, q.z)))
						_part(_box(Vector3(0.7, 0.12, ll * 0.8)), _mat(Color(0.3, 0.45, 0.15), 0.95), Transform3D(Basis(Vector3.UP, lb.get_euler().y), Vector3(q.x, WATER + 0.6, q.z)))
		d += 7.0


func _cattails() -> void:
	var n := 0
	for _tries in 8000:
		if n >= 500:
			break
		var x := rng.randf_range(GRID_X0 + 20.0, GRID_X1 - 20.0)
		var z := rng.randf_range(GRID_Z0 + 20.0, GRID_Z1 - 20.0)
		var c := _road_clear(x, z)
		if c < 1.5 or c > 18.0 or not _not_mill(x, z):
			continue
		var gy := _ground_at(x, z)
		if gy < -1.0 or gy > 0.9:
			continue
		var h := rng.randf_range(1.6, 2.8)
		var base := Vector3(x, maxf(gy, WATER - 0.2), z)
		_part(_cyl(0.035, h, 0.03, 4), _mat(Color(0.38, 0.48, 0.2), 0.9), Transform3D(Basis(Vector3.FORWARD, rng.randf_range(-0.12, 0.12)), base + Vector3(0, h * 0.5, 0)))
		_part(_cyl(0.11, 0.55, 0.11, 6), _mat(Color(0.45, 0.28, 0.14), 0.9), Transform3D(Basis.IDENTITY, base + Vector3(0, h - 0.3, 0)))
		n += 1


## The mill from the concept: weathered plank walls under a rusty tin
## roof (broken where the sunlight comes in), small windows, a lean-to,
## the flume feeding the waterwheel, and a wooden crane with its bucket.
func _mill_dress() -> void:
	var c: Vector3 = MILL[0]
	var s: Vector3 = MILL[1]
	var top := c.y + s.y * 0.5
	var holes := [Rect2(275, 95, 10, 8), Rect2(295, 125, 8, 12), Rect2(300, 75, 9, 7)]
	var rise := 11.0
	var half := s.x * 0.5 + 1.5
	var slope := Vector2(half, rise).length()
	var ang := atan2(rise, half)
	var seg := 8.0
	var z := c.z - s.z * 0.5 - 1.5
	while z < c.z + s.z * 0.5 + 1.5:
		for side: float in [-1.0, 1.0]:
			var cx := c.x + side * half * 0.5
			var hit := false
			for h: Rect2 in holes:
				if h.end.y > z and h.position.y < z + seg and ((side < 0.0 and h.position.x < c.x) or (side > 0.0 and h.end.x > c.x)):
					hit = true
			if hit and rng.randf() < 0.85:
				continue
			var b := Basis(Vector3.FORWARD, side * ang)
			_part(_box(Vector3(slope, 0.35, seg + 0.1)), _rust_m, Transform3D(b, Vector3(cx, top + rise * 0.5, z + seg * 0.5)))
		z += seg
	_part(_box(Vector3(0.6, 0.6, s.z + 3.0)), _plank_m, Transform3D(Basis.IDENTITY, Vector3(c.x, top + rise + 0.1, c.z)))
	# Gable ends.
	for zz: float in [c.z - s.z * 0.5 - 0.3, c.z + s.z * 0.5 + 0.3]:
		var pr := PrismMesh.new()
		pr.size = Vector3(s.x, rise, 0.4)
		_part(pr, _plank_m, Transform3D(Basis.IDENTITY, Vector3(c.x, top + rise * 0.5, zz)))
	# Small windows along the long walls, shutters askew.
	for side: float in [-1.0, 1.0]:
		var wx := c.x + side * (s.x * 0.5 + 0.55)
		var wz := c.z - s.z * 0.5 + 8.0
		while wz < c.z + s.z * 0.5 - 6.0:
			if _road_clear(wx, wz) > 3.0:
				_part(_box(Vector3(0.2, 2.6, 2.2)), _mat(Color(0.1, 0.09, 0.07), 0.6), Transform3D(Basis.IDENTITY, Vector3(wx, 5.6, wz)))
				_part(_box(Vector3(0.3, 2.9, 0.25)), _plank_m, Transform3D(Basis.IDENTITY, Vector3(wx + side * 0.05, 5.6, wz - 1.2)))
				_part(_box(Vector3(0.3, 2.9, 0.25)), _plank_m, Transform3D(Basis.IDENTITY, Vector3(wx + side * 0.05, 5.6, wz + 1.2)))
				_part(_box(Vector3(0.3, 0.25, 2.6)), _plank_m, Transform3D(Basis.IDENTITY, Vector3(wx + side * 0.05, 7.0, wz)))
				if rng.randf() < 0.5:
					_part(_box(Vector3(0.15, 2.6, 1.1)), _plank_m, Transform3D(Basis(Vector3.UP, side * 0.9), Vector3(wx + side * 0.6, 5.6, wz + 1.7)))
			# Ivy up the planks.
			if rng.randf() < 0.4:
				var iv := rng.randf_range(3.0, 8.0)
				_part(_box(Vector3(0.25, iv, rng.randf_range(1.0, 2.4))), _mat(Color(0.24, 0.42, 0.14), 0.9), Transform3D(Basis.IDENTITY, Vector3(wx + side * 0.1, iv * 0.5, wz + 3.5)))
			wz += 9.0
	# The flume: a wooden trough on stilts bringing water to the wheel.
	var wheel := Vector3(c.x + s.x * 0.5 + 3.0, 3.0, 110)
	var f0 := Vector3(wheel.x, 9.8, wheel.z + 40.0)
	var f1 := Vector3(wheel.x, 9.6, wheel.z - 1.5)
	_part(_box(Vector3(2.4, 0.4, f0.distance_to(f1))), _plank_m, Transform3D(Basis.IDENTITY, (f0 + f1) * 0.5))
	for sx: float in [-1.0, 1.0]:
		_part(_box(Vector3(0.2, 1.0, f0.distance_to(f1))), _plank_m, Transform3D(Basis.IDENTITY, (f0 + f1) * 0.5 + Vector3(sx * 1.1, 0.5, 0)))
	_part(_box(Vector3(2.0, 0.1, f0.distance_to(f1))), _mat(Color(0.55, 0.75, 0.8, 0.8), 0.1), Transform3D(Basis.IDENTITY, (f0 + f1) * 0.5 + Vector3(0, 0.3, 0)))
	var k := 0.0
	while k < f0.distance_to(f1):
		var q := f0.lerp(f1, k / f0.distance_to(f1))
		for sx: float in [-1.0, 1.0]:
			_beam(q + Vector3(sx * 1.0, 0, 0), Vector3(q.x + sx * 1.6, WATER - 1.0, q.z), 0.15, _plank_m, 5)
		k += 6.0
	var fall := QuadMesh.new()
	fall.size = Vector2(2.0, 7.0)
	var fm := ShaderMaterial.new()
	fm.shader = load("res://shaders/falling_water.gdshader")
	_part(fall, fm, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(wheel.x, 6.2, wheel.z - 2.8)))
	var splash := QuadMesh.new()
	splash.size = Vector2(4.0, 3.0)
	splash.orientation = PlaneMesh.FACE_Y
	_part(splash, fm, Transform3D(Basis.IDENTITY, Vector3(wheel.x, WATER + 0.05, wheel.z - 4.0)))
	# The lean-to on the south end.
	var lt := Vector3(c.x + 14.0, 0.45, c.z + s.z * 0.5 + 5.0)
	if _road_clear(lt.x, lt.z) > 6.0:
		_part(_box(Vector3(14.0, 5.0, 8.0)), _plank_m, Transform3D(Basis.IDENTITY, lt + Vector3(0, 2.5, 0)))
		_part(_box(Vector3(15.0, 0.3, 9.4)), _rust_m, Transform3D(Basis(Vector3.RIGHT, -0.25), lt + Vector3(0, 5.6, 0.3)))
		for b in 4:
			_part(_cyl(0.7, 1.2, 0.7, 10), _mat(Color(0.4, 0.28, 0.16), 0.9), Transform3D(Basis.IDENTITY, lt + Vector3(-5.0 + b * 1.6, 0.6, 5.0)))
	# The wooden crane by the water, its bucket hanging.
	var cb := Vector3(c.x + s.x * 0.5 + 12.0, 0.4, c.z + 34.0)
	if _road_clear(cb.x, cb.z) > 6.0:
		var mast := cb + Vector3(0, 12.0, 0)
		_beam(cb, mast, 0.35, _plank_m, 6)
		_beam(cb + Vector3(0, 2.0, 0), mast + Vector3(-9.0, 1.0, -2.0), 0.28, _plank_m, 6)
		_beam(mast, mast + Vector3(-9.0, 1.0, -2.0), 0.12, _rope, 4)
		for sx: float in [-1.0, 1.0]:
			_beam(cb + Vector3(sx * 3.0, 0, 2.5), mast + Vector3(0, -2.0, 0), 0.18, _plank_m, 5)
		var tip := mast + Vector3(-9.0, 1.0, -2.0)
		_beam(tip, tip + Vector3(0, -6.0, 0), 0.06, _rope, 4)
		_part(_cyl(0.9, 1.4, 1.1, 10), _plank_m, Transform3D(Basis.IDENTITY, tip + Vector3(0, -6.7, 0)))


## Little wooden posts with yellow reflectors along the open-edged road.
func _reflector_posts() -> void:
	var d := 0.0
	var k := 0
	while d < road_len:
		var f := _frame(d)
		var p: Vector3 = f[0]
		if p.y > -0.4 and p.y < 2.0 and _rect_dist(p.x, p.z, FOREST) > 5.0:
			for s: float in [-1.0, 1.0]:
				var q: Vector3 = p + (f[2] as Vector3) * s * (_width_at(d) * 0.5 + 0.9)
				if _road_clear(q.x, q.z) > 0.5 and (k + int(s)) % 2 == 0:
					var gy := maxf(_ground_at(q.x, q.z), WATER - 0.3)
					var hh := p.y + 1.1 - gy
					_part(_box(Vector3(0.22, hh, 0.22)), _plank_m, Transform3D(Basis.IDENTITY, Vector3(q.x, gy + hh * 0.5, q.z)))
					_part(_box(Vector3(0.24, 0.3, 0.24)), _reflect_m, Transform3D(Basis.IDENTITY, Vector3(q.x, p.y + 0.95, q.z)))
		d += 10.0
		k += 1


## Post-and-rail fences on the road either side of each bridge.
func _bridge_fences() -> void:
	for spec: Array in [["br1_approach", "br1_a"], ["br1_b", "br1_b"], ["flood_out", "br2_a"], ["br2_b", "alley_in"]]:
		var d0 := _nd(spec[0], -14.0)
		var d1 := _nd(spec[1], 14.0)
		var d := d0
		while d < d1:
			var f := _frame(d)
			var nf := _frame(d + 3.0)
			for s: float in [-1.0, 1.0]:
				var a: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * s * (_width_at(d) * 0.5 + 0.4)
				var b: Vector3 = (nf[0] as Vector3) + (nf[2] as Vector3) * s * (_width_at(d + 3.0) * 0.5 + 0.4)
				if _road_clear(a.x, a.z) < 0.1:
					continue
				var gy := maxf(_ground_at(a.x, a.z), WATER - 0.5)
				_part(_box(Vector3(0.28, a.y + 1.3 - gy, 0.28)), _plank_m, Transform3D(Basis.IDENTITY, Vector3(a.x, (gy + a.y + 1.3) * 0.5, a.z)))
				_beam(a + Vector3(0, 1.1, 0), b + Vector3(0, 1.1, 0), 0.09, _plank_m, 4)
				_beam(a + Vector3(0, 0.55, 0), b + Vector3(0, 0.55, 0), 0.08, _plank_m, 4)
			d += 3.0


## Shafts of morning sun slanting down through the mist.
func _sunbeams(g0: Node) -> void:
	var g := _group("Sunbeams", g0)
	var sun := _root.get_node_or_null("Sun") as DirectionalLight3D
	var to_sun := Vector3(0.5, 0.4, 0.75).normalized()
	if sun:
		to_sun = -(sun.transform.basis * Vector3(0, 0, -1)).normalized()
	if to_sun.y < 0.15:
		to_sun = Vector3(to_sun.x, 0.3, to_sun.z).normalized()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/light_shaft.gdshader")
	mat.set_shader_parameter("strength", 0.06)
	mat.set_shader_parameter("color", Color(1.0, 0.86, 0.58))
	for i in 26:
		var d := rng.randf() * road_len
		var f := _frame(d)
		var foot: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * rng.randf_range(-30.0, 30.0)
		foot.y = WATER
		var len := 40.0 / to_sun.y
		var top := foot + to_sun * len
		var xa := to_sun.cross(Vector3.UP).normalized()
		var za := xa.cross(to_sun)
		var w := rng.randf_range(2.0, 4.5)
		var beam := _mi("Sunbeam", _cyl(1.0, 1.0, -1.0, 12), mat, Transform3D(Basis(xa * w, to_sun * len, za * w), (top + foot) * 0.5))
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_own(beam, g)
