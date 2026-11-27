extends "res://tools/track_kit.gd"
## Track: Mythic Bay Aquarium (Mystic, CT), from the Connecticut track bible
## part 2. A flowing, beautiful one. Across the river mouth and along the
## coast road → in at the aquarium's service gate → the blue main hall
## (tanks either side, rippling light on the floor) → the underwater tunnel
## with sharks overhead → round the beluga pool, down beside the glass
## below the waterline → through the sea lion stadium (along the pool, a
## narrow bridge over the channel, up through the seats) → down to the
## river walk (Mythic Pizza, docks, boats) → over the drawbridge (flat, or
## rising: use it as a ramp) → the whale breaching right over the road →
## past the tall ships and back along the coast.
## Run: godot --headless --path . --script res://tools/build_mystic_aquarium.gd

const PLAZA := Rect2(-300, -320, 225, 360)        # the aquarium's hilltop, y 4
const AQUARIUM := [Vector3(-220, 11, -55), Vector3(120, 14, 150)]   # x -280..-160, z -130..20
const BELUGA := Vector3(-215, 0, -175)
const BELUGA_R := 24.0
const STADIUM := Vector3(-150, 4, -270)
const POOL_R := 13.0
const COVE := Vector3(98, 0, 88)
var leaf: Node3D


func _configure() -> void:
	OUT = "res://scenes/tracks/mystic_aquarium.tscn"
	TRACK_ID = "mystic_aquarium"
	TRACK_NAME = "Mythic Bay Aquarium"
	MUSIC = "aquarium"
	KILL_HEIGHT = -10.0
	GRID_X0 = -360.0
	GRID_Z0 = -440.0
	GRID_X1 = 260.0
	GRID_Z1 = 360.0
	TERRAIN_SURFACE = "grass"
	TERRAIN_PARAMS = {"volcano": Vector2(9999, 9999), "lake": Vector3(9999, 9999, 1), "gravel_zone": Vector4(0, 0, 0, 0), "sea_level": 0.6}
	SKY = {"top": Color(0.25, 0.5, 0.88), "horizon": Color(0.78, 0.88, 0.96), "ground": Color(0.3, 0.38, 0.3)}
	SUN = {"color": Color(1.0, 0.96, 0.88), "energy": 1.2, "rot": Vector3(-46, 160, 0)}
	LOOK = {"sky": "table_mountain_2_puresky", "warmth": 0.7, "nature": true, "kerbs": true}
	FOG = {"color": Color(0.78, 0.86, 0.94), "density": 0.0004}
	CHECKPOINTS = ["start", "service_gate", "main_hall", "tunnel", "beluga", "sealions", "concourse", "riverwalk", "pizza", "bridge_e", "seaport"]
	PADS = [["coast", 10.0, 0.0], ["riverwalk", 20.0, 0.0], ["seaport", 20.0, 0.0]]
	ITEM_ROWS = [[0, 1, 0.5], [3, 4, 0.5], [7, 8, 0.5], [10, 0, 0.5]]
	AMBIENCE_SPOTS = [["Harbour", Vector3(0, 2, 200)], ["River", Vector3(-30, 2, -100)]]
	WIND_DB = -24.0
	ROAD_SIDE_COLOR = Color(0.6, 0.6, 0.6)


# ---------------------------------------------------------------- route
func _route() -> void:
	# The causeway over the river mouth, the start, the coast road.
	_pt(-10, 2.5, 232, 18, 0, "causeway", 0, 0, 3)
	_pt(-60, 2.5, 230, 18, 0, "start", 0, 1, 0)
	_pt(-110, 2.5, 226, 16, 0, "coast", 0, 1, 0)
	_pt(-170, 3.0, 200, 16, 0, "", 0, 1, 0)
	_pt(-215, 3.5, 150, 16, 0, "", 0, 1, 0)
	# Sector 2: the service gate and the staff entrance.
	_pt(-240, 4.0, 100, 14, 13, "service_gate", 0, 1, 3)
	_pt(-248, 4.0, 60, 12, 13, "", 0, 1, 3)
	_pt(-246, 4.0, 30, 11, 27, "staff_door", 0, 1, 3)
	# Sector 3: the main hall, then the underwater tunnel.
	_pt(-245, 4.0, 5, 12, 27, "main_hall", 0, 1, 3)
	_pt(-242, 4.0, -25, 12, 27, "", 0, 1, 3)
	_pt(-225, 4.0, -45, 12, 27, "", 0, 1, 3)
	_pt(-205, 4.0, -55, 11, 27, "tunnel_in", 0, 1, 3)
	_pt(-188, 4.0, -72, 10, 27, "tunnel", 0, 1, 3)
	_pt(-179, 4.0, -96, 10, 27, "tunnel_out", 0, 1, 3)
	_pt(-182, 4.0, -118, 12, 27, "", 0, 1, 3)
	# Sector 4: round the beluga pool, down beside the glass.
	_pt(-185, 4.0, -146, 11, 13, "beluga", 0, 1, 3)
	_pt(-184, 1.2, -170, 10, 27, "viewing", 0, 1, 3)
	_pt(-188, 1.2, -192, 10, 27, "", 0, 1, 3)
	_pt(-203, 4.0, -212, 11, 13, "", 0, 1, 3)
	# Sector 5: the sea lion stadium.
	_pt(-186, 4.0, -238, 11, 13, "stadium_in", 0, 1, 3)
	_pt(-168, 4.0, -250, 10, 13, "", 0, 1, 3)
	_pt(-150, 4.0, -249, 10, 13, "sealions", 0, 1, 3)
	_pt(-135, 4.6, -250, 6.5, 1, "sl_bridge", 0, 0, 3)
	_pt(-122, 5.0, -256, 10, 13, "", 0, 1, 3)
	_pt(-110, 8.0, -276, 10, 13, "", 0, 1, 3)
	_pt(-104, 10.0, -298, 10, 13, "concourse", 0, 1, 3)
	_pt(-82, 8.0, -306, 11, 0, "", 0, 1, 3)
	_pt(-58, 4.0, -294, 12, 0, "", 0, 1, 0)
	# Sector 6: the river walk along the west bank.
	_pt(-40, 1.6, -266, 12, 8, "riverwalk_n", 0, 1, 0)
	_pt(-42, 1.6, -200, 12, 8, "riverwalk", 0, 1, 0)
	_pt(-38, 1.6, -130, 12, 8, "", 0, 1, 0)
	_pt(-42, 1.6, -62, 12, 8, "pizza", 0, 1, 0)
	# Into the bend onto the bridge: wider, with guard rails from here (Oct
	# 11, Rauel: "around the drawbridge I went off track easily and bounced
	# off" - it used to stay 12 wide through the bend and the rails only
	# began at the bridge itself, square on to a car that ran wide).
	_pt(-38, 2.0, -24, 16, 8, "", 0, 1, 3)
	# The drawbridge (its leaf is a moving body, built separately).
	_pt(-30, 2.5, -6, 14, 0, "bridge_w", 0, 0, 3)
	_pt(-12, 2.5, 0, 12, 0, "leaf", 1, 0, 0)
	_pt(12, 2.5, 0, 12, 0, "leaf_end", 0, 0, 3)
	_pt(30, 2.4, 4, 14, 0, "bridge_e", 0, 0, 3)
	# Sector 7: the east bank, the whale, the tall ships, the coast.
	# (Straight on past the bridge first: ramp the rising leaf and this is
	# where you come down, not the field beyond the turn.)
	_pt(54, 2.2, 6, 16, 0, "landing", 0, 1, 0)
	_pt(60, 2.0, 32, 14, 0, "", 0, 1, 0)
	_pt(46, 2.0, 70, 14, 0, "whale", 0, 1, 0)
	_pt(48, 2.0, 120, 14, 0, "seaport", 0, 1, 0)
	_pt(45, 2.0, 180, 16, 0, "", 0, 1, 0)
	_pt(30, 2.5, 222, 18, 0, "coast_e", 0, 1, 3)
	_close()


# ---------------------------------------------------------------- ground
func _rect_dist(x: float, z: float, r: Rect2) -> float:
	var dx := maxf(maxf(r.position.x - x, x - r.end.x), 0.0)
	var dz := maxf(maxf(r.position.y - z, z - r.end.y), 0.0)
	return Vector2(dx, dz).length()

func _base_height(x: float, z: float) -> float:
	var h := 1.6 + _noise(x, z) * 1.2 + 6.0 * smoothstep(150.0, 330.0, Vector2(x + 60.0, z + 40.0).length())
	# The aquarium's hill.
	h = lerpf(3.85, h, smoothstep(0.0, 45.0, _rect_dist(x, z, PLAZA)))
	return h

func _ground_post(x: float, z: float, h: float, dmin: float, nearest: Dictionary) -> float:
	var p := Vector2(x, z)
	# The river (narrower at the bridge abutments) and the sea.
	var half := 25.0
	if absf(z) < 14.0:
		half = 12.0
	var rd := absf(x) - half
	if z > -440.0 and z < 240.0:
		h = minf(h, lerpf(-5.0, h, smoothstep(0.0, 6.0, rd)))
	var sea := z - 238.0
	if absf(x) > 24.0 or z > 236.0:
		h = minf(h, lerpf(h, -5.0, smoothstep(0.0, 14.0, sea)))
	# The whale's cove.
	var cd := p.distance_to(Vector2(COVE.x, COVE.z))
	h = minf(h, lerpf(-5.0, h, smoothstep(22.0, 32.0, cd)))
	# The pools.
	var bd := p.distance_to(Vector2(BELUGA.x, BELUGA.z))
	if bd < BELUGA_R:
		h = -6.0
	var sd := p.distance_to(Vector2(STADIUM.x, STADIUM.z))
	if sd < POOL_R:
		h = 1.0
	if x > -138.0 and x < -132.0 and z > -262.0 and z < -236.0:
		h = 1.0
	# Inside the aquarium: its floor.
	if _rect_dist(x, z, Rect2(-280, -130, 120, 150)) < 1.0 and dmin > 1.0:
		h = 3.85
	# Open-edged roads sit flush.
	if not nearest.is_empty() and int(nearest.bar) == 0 and int(nearest.fill) == 1:
		var ry: float = (nearest.p as Vector3).y
		if dmin < 7.0:
			h = lerpf(ry - 0.15, h, smoothstep(1.5, 7.0, dmin))
	return h

func _edge_y(x: float, z: float) -> float:
	return 8.0 if z < 230.0 else -3.0


# ---------------------------------------------------------------- features
func _features() -> void:
	_water()
	_coast()
	_aquarium()
	_beluga()
	_stadium()
	_riverwalk()
	_drawbridge()
	_whale()
	_seaport()
	_town()
	_concept()
	_shoulders()


## Grass shoulders along the open road edges (Oct 11, Rauel: "a lip when you
## get a little off-road that makes it rough getting back on the road"). The
## ground beside an open edge sits 0.15 below the road (_ground_post), a
## step a car climbing back on hits square. Each shoulder is a strip of the
## same ground that slopes from just under the road edge down into the
## ground 3 m out, so coming back on is a gentle ramp, not a kerb that
## stopped a car dead (33 m/s to 0 in the probe, 20 degrees back on).
## Where the ground beside drops away (banks, water) there is none.
const SHOULDER_W := 3.0
const SHOULDER_DROP := 0.45

func _shoulders() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var prev := {-1: [], 1: []}
	var d := 0.0
	while d <= road_len:
		var smp: Dictionary = dense[clampi(int(round(d * len_poly / road_len / 3.0)), 0, dense.size() - 1)]
		var f := _frame(d)
		var p: Vector3 = f[0]
		var right: Vector3 = f[2]
		var w := _width_at(d)
		for side: int in [-1, 1]:
			var open := int(smp.fill) == 1 and int(smp.gap) == 0 and (int(smp.bar) & (1 if side < 0 else 2)) == 0
			var inner := p + right * float(side) * (w * 0.5 - 0.05)
			inner.y = p.y - 0.01
			var near := p + right * float(side) * (w * 0.5 + 0.3)
			var g_near := _ground_at(near.x, near.z)
			# (Only where there's a lip to soften, and the strip's outer
			# edge ends up buried in the ground: narrower and a little
			# steeper where the ground falls away toward the water.)
			open = open and g_near < p.y - 0.04 and g_near > p.y - 0.6
			var outer := Vector3.INF
			if open:
				for sw: Vector2 in [Vector2(SHOULDER_W, SHOULDER_DROP), Vector2(2.0, 0.36), Vector2(1.4, 0.32)]:
					var o := p + right * float(side) * (w * 0.5 + sw.x)
					o.y = p.y - sw.y
					if _ground_at(o.x, o.z) > o.y + 0.04:
						outer = o
						break
			open = open and outer != Vector3.INF
			# A flatter first metre off the road edge (1 in 17), then 1 in 7
			# down into the ground: two gentle creases instead of one.
			var mid := inner.lerp(outer, 1.2 / (outer - inner).length())
			mid.y = p.y - 0.08
			var last: Array = prev[side]
			if open and not last.is_empty():
				for strip: Array in [[last[0], last[1], mid, inner], [last[1], last[2], outer, mid]]:
					var quad: Array[Vector3] = [strip[0], strip[1], strip[2], strip[0], strip[2], strip[3]]
					var n := ((quad[1] - quad[0]).cross(quad[2] - quad[0])).normalized()
					if n.y < 0.0:
						quad.reverse()
						n = -n
					for v in quad:
						st.set_normal(n)
						st.add_vertex(v)
						faces.append(v)
			prev[side] = [inner, mid, outer] if open else []
		d += 1.5
	if faces.is_empty():
		return
	var mat := ShaderMaterial.new()
	mat.shader = load(TERRAIN_SHADER)
	for k in TERRAIN_PARAMS:
		mat.set_shader_parameter(k, TERRAIN_PARAMS[k])
	var body := StaticBody3D.new()
	body.name = "Shoulders"
	body.set_meta("surface", TERRAIN_SURFACE)
	body.add_child(_mi("Mesh", st.commit(), mat))
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision = true
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	_own(body, _root)


## The ground's height at x, z (bilinear over the height grid).
func _ground_at(x: float, z: float) -> float:
	var fx := clampf((x - GRID_X0) / CELL, 0.0, nx - 1.001)
	var fz := clampf((z - GRID_Z0) / CELL, 0.0, nz - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx - ix
	var tz := fz - iz
	var h00 := heights[iz * nx + ix]
	var h10 := heights[iz * nx + ix + 1]
	var h01 := heights[(iz + 1) * nx + ix]
	var h11 := heights[(iz + 1) * nx + ix + 1]
	return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)


func _glass() -> StandardMaterial3D:
	var m := _mat(Color(0.75, 0.9, 1.0, 0.2), 0.03, 0.1)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _tank_water() -> StandardMaterial3D:
	var m := _mat(Color(0.15, 0.45, 0.65, 0.35), 0.1)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _water() -> void:
	var g := _group("Water")
	var water := ShaderMaterial.new()
	water.shader = load("res://shaders/sea.gdshader")
	water.set_shader_parameter("shallow", Color(0.12, 0.62, 0.72))   # (turquoise, like the concept)
	water.set_shader_parameter("deep", Color(0.04, 0.3, 0.52))
	water.set_shader_parameter("shore_point", Vector2(0, 0))
	var q := PlaneMesh.new()
	q.size = Vector2(GRID_X1 - GRID_X0 + 2000.0, GRID_Z1 - GRID_Z0 + 2000.0)
	q.subdivide_width = 40
	q.subdivide_depth = 40
	_own(_mi("Sea", q, water, Transform3D(Basis.IDENTITY, Vector3((GRID_X0 + GRID_X1) * 0.5, 0.0, (GRID_Z0 + GRID_Z1) * 0.5))), g)
	# The river and harbour catch anyone who goes in.
	_catch("RiverCatch", Vector3(0, -4.0, -100), Vector3(50, 6, 680), 0.0, g)
	_catch("HarbourCatch", Vector3(0, -4.0, 300), Vector3(500, 6, 120), 0.0, g)
	_sfx_loop("Gulls", "res://assets/sfx/gulls_loop.wav", Vector3(0, 10, 200), -4.0, 40.0, g)
	_sfx_loop("Waves", "res://assets/sfx/waves_loop.wav", Vector3(-60, 1, 250), -6.0, 30.0, g)


func _coast() -> void:
	var g := _group("Coast")
	var conc := _mat(Color(0.65, 0.64, 0.6))
	# Causeway piers, the lighthouse at the river mouth, boats offshore.
	var d := 0.0
	while d < _nd("start"):
		var p: Vector3 = _frame(d)[0]
		if absf(p.x) < 30.0:
			_own(_mi("Pier", _box(Vector3(2.4, 7.0, 3.0)), conc, Transform3D(Basis.IDENTITY, Vector3(p.x, -2.0, p.z))), g)
		d += 10.0
	d = _nd("coast_e")
	while d < road_len:
		var p: Vector3 = _frame(d)[0]
		if absf(p.x) < 30.0:
			_own(_mi("Pier", _box(Vector3(2.4, 7.0, 3.0)), conc, Transform3D(Basis.IDENTITY, Vector3(p.x, -2.0, p.z))), g)
		d += 10.0
	var lh := Vector3(-72, 1.6, 256)
	_solid_cyl("LighthouseRock", 5.0, 8.0, lh + Vector3(0, -4.0, 0), _mat(Color(0.5, 0.48, 0.45), 0.95), g, 4.0)
	_solid_cyl("Lighthouse", 2.6, 16.0, lh + Vector3(0, 8, 0), _mat(Color(0.95, 0.95, 0.92)), g, 2.0)
	_own(_mi("LanternRoom", _cyl(2.2, 2.4), _mat(Color(1.0, 0.95, 0.7), 0.2, 0.0, 2.0), Transform3D(Basis.IDENTITY, lh + Vector3(0, 17.2, 0))), g)
	_own(_mi("LanternCap", _cyl(2.6, 1.4, 0.4, 10), _mat(Color(0.2, 0.2, 0.22)), Transform3D(Basis.IDENTITY, lh + Vector3(0, 19.0, 0))), g)
	for i in 8:
		var bp := Vector3(rng.randf_range(-180, 200), 0.0, rng.randf_range(260, 340))
		_boat(bp, rng.randf() * TAU, g, i)
	var sf := _frame(_nd("start"))
	_own(_mi("StartBanner", _box(Vector3(24, 1.4, 0.3)), _mat(Color(0.1, 0.3, 0.5)), Transform3D(Basis.looking_at(sf[1], Vector3.UP), (sf[0] as Vector3) + Vector3(0, 7, 0))), g)
	_label("MYTHIC BAY AQUARIUM", (sf[0] as Vector3) + Vector3(0, 7, 0) - (sf[1] as Vector3) * 0.2, -(sf[1] as Vector3), 100, Color(1, 1, 1), g)
	for s: float in [-1.0, 1.0]:
		_own(_mi("BannerPost", _cyl(0.3, 7.5), _mat(Color(0.85, 0.85, 0.88)), Transform3D(Basis.IDENTITY, (sf[0] as Vector3) + (sf[2] as Vector3) * s * 12.0 + Vector3(0, 3.7, 0))), g)


func _boat(p: Vector3, yaw: float, parent: Node, i: int) -> void:
	var b := Node3D.new()
	b.name = "Boat%d" % i
	b.transform = Transform3D(Basis(Vector3.UP, yaw), p)
	b.add_child(_mi("Hull", _box(Vector3(3.0, 1.4, 9.0)), _mat(Color(0.95, 0.95, 0.95) if i % 2 else Color(0.2, 0.3, 0.55)), Transform3D(Basis.IDENTITY, Vector3(0, 0.4, 0))))
	b.add_child(_mi("Cabin", _box(Vector3(2.2, 1.4, 3.0)), _mat(Color(0.9, 0.9, 0.88)), Transform3D(Basis.IDENTITY, Vector3(0, 1.6, 0.8))))
	if i % 3 == 0:
		b.add_child(_mi("Mast", _cyl(0.1, 10.0), _mat(Color(0.8, 0.8, 0.8)), Transform3D(Basis.IDENTITY, Vector3(0, 6.0, -0.8))))
		b.add_child(_mi("Sail", _box(Vector3(0.05, 7.0, 3.6)), _mat(Color(0.98, 0.97, 0.94)), Transform3D(Basis.IDENTITY, Vector3(0, 5.5, 0.6))))
	_own(b, parent)


# ---- Sectors 2-3: the aquarium
func _aquarium() -> void:
	var g := _group("Aquarium")
	var wall := _mat(Color(0.82, 0.86, 0.9), 0.7)
	_hull("Building", AQUARIUM, wall, g, [], 7.5, false)
	var c: Vector3 = AQUARIUM[0]
	var s: Vector3 = AQUARIUM[1]
	# Outside: the murals and the sign, ticket booths, landscaping.
	_label("MYTHIC BAY AQUARIUM", Vector3(c.x, 19.5, c.z + s.z * 0.5 + 0.6), Vector3(0, 0, 1), 260, Color(0.1, 0.35, 0.6), g)
	for i in 4:
		var mxf := Transform3D(Basis.IDENTITY, Vector3(c.x - 45.0 + i * 30.0, 9.5, c.z + s.z * 0.5 + 0.15))
		if not _box_clear(mxf, Vector3(18, 8, 0.2), 1.0):
			continue   # (not across the doorway the road goes in by)
		_own(_mi("Mural%d" % i, _box(Vector3(18, 8, 0.2)), _mat([Color(0.2, 0.5, 0.8), Color(0.1, 0.6, 0.6), Color(0.3, 0.4, 0.85), Color(0.15, 0.55, 0.7)][i], 0.6), mxf), g)
	# The staff entrance's sign: a teal board over the door, the words on it.
	_own(_mi("StaffSign", _box(Vector3(9.5, 2.0, 0.3)), _mat(Color(0.1, 0.6, 0.6), 0.6), Transform3D(Basis.IDENTITY, Vector3(-246, 9.5, 20.45))), g)
	for i in 3:
		_solid_box("Ticket%d" % i, Vector3(3, 3, 3), Transform3D(Basis.IDENTITY, Vector3(-225.0 + i * 8.0, 5.5, 34.0)), _mat(Color(0.95, 0.85, 0.4)), g)
	_label("STAFF ONLY", Vector3(-246, 9.5, 20.7), Vector3(0, 0, 1), 60, Color(1, 1, 1), g)
	# Inside: dim and blue.
	var dz := Area3D.new()
	dz.name = "AquariumDim"
	dz.set_script(load("res://scripts/dark_zone.gd"))
	dz.set("size", s - Vector3(2, 0, 2))
	dz.set("ambient", 0.22)
	dz.set("sun", 0.0)
	dz.position = c
	_own(dz, g)
	_own(_mi("Ceiling", _box(Vector3(s.x - 1, 0.4, s.z - 1)), _mat(Color(0.12, 0.16, 0.22)), Transform3D(Basis.IDENTITY, Vector3(c.x, c.y + s.y * 0.5 - 1.5, c.z))), g)
	_lights_along("BlueLamp", _nd("staff_door", 4.0), _nd("tunnel_out", 8.0), 12.0, 7.5, Color(0.4, 0.7, 1.0), 1.4, 16.0, g)
	# The main hall: tall tanks along both walls, fish in them.
	var d := _nd("main_hall", -18.0)
	var k := 0
	while d < _nd("tunnel_in", -4.0):
		for side: float in [-1.0, 1.0]:
			var f := _frame(d)
			var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * side * (_width_at(d) * 0.5 + 4.0)
			p.y = 4.0
			if _clear3(p + Vector3(0, 1, 0)) < 2.5:
				continue
			var b := Basis.looking_at(Vector3(f[1].x, 0, f[1].z).normalized(), Vector3.UP)
			_solid_box("TankFrame%d" % k, Vector3(5.0, 1.0, 9.0), Transform3D(b, p + Vector3(0, 0.5, 0)), _mat(Color(0.15, 0.18, 0.22)), g)
			# (Bottom a touch above the frame's top: the two used to fight.)
			_own(_mi("Tank%d" % k, _box(Vector3(4.6, 7.9, 8.6)), _tank_water(), Transform3D(b, p + Vector3(0, 5.03, 0))), g)
			_light("TankLight%d" % k, p + Vector3(0, 9.5, 0), Color(0.3, 0.75, 1.0), 1.2, 10.0, g)
			var fish := Node3D.new()
			fish.name = "Fish%d" % k
			fish.set_script(load("res://scripts/swimmers.gd"))
			fish.transform = Transform3D(b, p + Vector3(0, 5.0, 0))
			for i in 6:
				var fm := _fish_mesh(rng.randf_range(0.3, 0.6), FUN[(i + k) % FUN.size()])
				fm.set_meta("rx", rng.randf_range(0.8, 1.6))
				fm.set_meta("rz", rng.randf_range(2.0, 3.6))
				fm.set_meta("speed", rng.randf_range(0.4, 0.9) * (1.0 if i % 2 else -1.0))
				fm.set_meta("y", rng.randf_range(-2.5, 2.5))
				fm.set_meta("phase", rng.randf() * TAU)
				fish.add_child(fm)
			_own(fish, g)
			k += 1
		d += 10.0
	# The underwater tunnel: a glass tube through a big tank, sharks and
	# rays circling overhead, the floor rippling with light.
	var t0 := _nd("tunnel_in", -2.0)
	var t1 := _nd("tunnel_out", 4.0)
	d = t0
	var glass := _glass()
	while d < t1:
		var dn := minf(d + 3.0, t1)
		var f := _frame((d + dn) * 0.5)
		var b := Basis.looking_at(Vector3(f[1].x, 0, f[1].z).normalized(), Vector3.UP)
		# Open-ended: capped pieces put a glass disc across the road every 3 m.
		var tube := _cyl(7.2, dn - d + 0.2, -1.0, 20)
		tube.cap_top = false
		tube.cap_bottom = false
		_own(_mi("Tube", tube, glass, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), (f[0] as Vector3))), g)
		d = dn
	_corridor("TunnelWalls", t0, t1, 4.5, _mat(Color(0.1, 0.14, 0.2), 0.4), g, 0.4)
	var tc: Vector3 = (_frame(_nd("tunnel"))[0] as Vector3)
	# (Its floor just under the road, not level with it.)
	_own(_mi("BigTank", _box(Vector3(46, 13, 66)), _tank_water(), Transform3D(Basis(Vector3.UP, 0.6), tc + Vector3(0, 6.2, 0))), g)
	var sea := Node3D.new()
	sea.name = "TunnelLife"
	sea.set_script(load("res://scripts/swimmers.gd"))
	sea.position = tc
	for i in 10:
		var shark := i < 3
		var m := _shark_mesh() if shark else _fish_mesh(rng.randf_range(0.6, 1.2), [Color(0.95, 0.75, 0.2), Color(0.4, 0.6, 0.85), Color(0.9, 0.4, 0.3)][i % 3])
		m.set_meta("rx", rng.randf_range(10.0, 16.0))
		m.set_meta("rz", rng.randf_range(14.0, 24.0))
		m.set_meta("speed", rng.randf_range(0.12, 0.25) * (1.0 if i % 2 else -1.0))
		m.set_meta("y", rng.randf_range(8.0, 11.5))
		m.set_meta("bob", 0.6)
		m.set_meta("phase", rng.randf() * TAU)
		sea.add_child(m)
	_own(sea, g)
	_light("TunnelGlow", tc + Vector3(0, 10, 0), Color(0.3, 0.7, 1.0), 2.4, 30.0, g)
	_audio_zone("AquariumInside", c, s, ["echo", "hush"], g)
	_sfx_loop("Underwater", "res://assets/sfx/underwater_loop.wav", tc + Vector3(0, 3, 0), -2.0, 18.0, g)
	_sfx_loop("Filtration", "res://assets/sfx/hum_loop.wav", Vector3(-245, 6, -10), -10.0, 14.0, g)


func _lights_along(node_name: String, d0: float, d1: float, every: float, lift: float, color: Color, energy: float, rng_m: float, parent: Node) -> void:
	var d := d0
	var k := 0
	while d < d1:
		_light("%s%d" % [node_name, k], _xform_on(d, 0.0, lift).origin, color, energy, rng_m, parent)
		d += every
		k += 1


func _fish_mesh(s: float, col: Color) -> Node3D:
	var n := Node3D.new()
	n.name = "Fish"
	n.add_child(_mi("Body", _sphere(1.0, 8), _mat(col, 0.4), Transform3D(Basis.from_scale(Vector3(0.45, 0.7, 1.2) * s), Vector3.ZERO)))
	var tail := PrismMesh.new()
	tail.size = Vector3(1.0, 0.9, 0.2) * s
	n.add_child(_mi("Tail", tail, _mat(col.darkened(0.2), 0.4), Transform3D(Basis(Vector3.FORWARD, PI * 0.5) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, 1.3 * s))))
	return n


func _shark_mesh() -> Node3D:
	var n := Node3D.new()
	n.name = "Shark"
	var skin := _mat(Color(0.45, 0.5, 0.55), 0.5)
	n.add_child(_mi("Body", _sphere(1.0, 10), skin, Transform3D(Basis.from_scale(Vector3(0.9, 0.9, 3.6)), Vector3.ZERO)))
	n.add_child(_mi("Fin", _box(Vector3(0.15, 1.4, 1.0)), skin, Transform3D(Basis(Vector3.RIGHT, 0.4), Vector3(0, 1.1, 0.2))))
	n.add_child(_mi("Tail", _box(Vector3(0.15, 1.8, 0.8)), skin, Transform3D(Basis(Vector3.RIGHT, -0.3), Vector3(0, 0.2, 3.6))))
	for s: float in [-1.0, 1.0]:
		n.add_child(_mi("Pectoral", _box(Vector3(1.6, 0.1, 0.7)), skin, Transform3D(Basis(Vector3.FORWARD, s * 0.3), Vector3(s * 1.2, -0.3, -0.6))))
	return n


# ---- Sector 4: the beluga habitat
func _beluga() -> void:
	var g := _group("Belugas")
	var pool := _mat(Color(0.2, 0.55, 0.7, 0.6), 0.05)
	_own(_mi("PoolSurface", _cyl(BELUGA_R, 0.1, -1.0, 40), pool, Transform3D(Basis.IDENTITY, BELUGA + Vector3(0, 3.0, 0))), g)
	_own(_mi("PoolVolume", _cyl(BELUGA_R - 0.2, 8.8, -1.0, 40), _tank_water(), Transform3D(Basis.IDENTITY, BELUGA + Vector3(0, -1.4, 0))), g)
	# The rock-work rim, the glass wall on the side the road passes.
	var rock := _mat(Color(0.6, 0.58, 0.55), 0.95)
	for i in 40:
		var a := TAU * i / 40.0
		var p := BELUGA + Vector3(cos(a) * (BELUGA_R + 0.8), 3.4, sin(a) * (BELUGA_R + 0.8))
		var near_road := _clear3(Vector3(p.x, 2.0, p.z)) < 3.0
		if near_road:
			_solid_box("Glass%d" % i, Vector3(1.0, 5.4, TAU * BELUGA_R / 40.0 + 0.6), Transform3D(Basis(Vector3.UP, -a), Vector3(p.x, 1.0, p.z)), _glass(), g)
		else:
			_solid_box("Rim%d" % i, Vector3(1.6, 1.4, TAU * BELUGA_R / 40.0 + 0.6), Transform3D(Basis(Vector3.UP, -a), p), rock, g)
	# The viewing tunnel beside the glass, below the waterline.
	var v0 := _nd("viewing", -10.0)
	var v1 := _nd("viewing", 26.0)
	_ceiling("ViewingRoof", v0, v1, 3.4, _mat(Color(0.7, 0.72, 0.75)), g, 1.5)
	_lights_along("ViewLamp", v0, v1, 9.0, 2.8, Color(0.5, 0.85, 1.0), 1.2, 9.0, g)
	# The belugas: big, white, round-headed, slow.
	var sw := Node3D.new()
	sw.name = "BelugaPod"
	sw.set_script(load("res://scripts/swimmers.gd"))
	sw.position = BELUGA
	for i in 3:
		var b := _beluga_mesh()
		b.set_meta("rx", 13.0 + i * 3.0)
		b.set_meta("rz", 14.0 + i * 2.5)
		b.set_meta("speed", 0.16 + i * 0.03)
		b.set_meta("y", -1.0 + i * 0.7)
		b.set_meta("bob", 0.8)
		b.set_meta("phase", i * 2.1)
		sw.add_child(b)
	_own(sw, g)
	_label("BELUGA WHALES", BELUGA + Vector3(BELUGA_R + 6.0, 7.5, 6.0), Vector3(1, 0, 0), 70, Color(1, 1, 1), g)
	_catch("BelugaPoolCatch", BELUGA + Vector3(0, -2.0, 0), Vector3(BELUGA_R * 1.4, 4.0, BELUGA_R * 1.4), 0.0, g)
	_sfx_loop("PoolWater", "res://assets/sfx/underwater_loop.wav", BELUGA + Vector3(BELUGA_R, 1, 0), -6.0, 16.0, g)


func _beluga_mesh() -> Node3D:
	var n := Node3D.new()
	n.name = "Beluga"
	var skin := _mat(Color(0.95, 0.95, 0.93), 0.5)
	n.add_child(_mi("Body", _sphere(1.0, 12), skin, Transform3D(Basis.from_scale(Vector3(1.4, 1.3, 3.6)), Vector3.ZERO)))
	n.add_child(_mi("Melon", _sphere(1.1, 10), skin, Transform3D(Basis.IDENTITY, Vector3(0, 0.3, -3.0))))
	for s: float in [-1.0, 1.0]:
		n.add_child(_mi("Flipper", _box(Vector3(1.4, 0.15, 0.7)), skin, Transform3D(Basis(Vector3.FORWARD, s * 0.4), Vector3(s * 1.4, -0.5, -1.4))))
	n.add_child(_mi("Flukes", _box(Vector3(2.6, 0.15, 0.9)), skin, Transform3D(Basis.IDENTITY, Vector3(0, 0, 3.8))))
	return n


# ---- Sector 5: the sea lion stadium
func _stadium() -> void:
	var g := _group("SeaLionStadium")
	var pool := _mat(Color(0.2, 0.55, 0.7, 0.7), 0.05)
	_own(_mi("Pool", _cyl(POOL_R, 0.1, -1.0, 32), pool, Transform3D(Basis.IDENTITY, STADIUM + Vector3(0, -1.0, 0))), g)
	_own(_mi("Channel", _box(Vector3(6, 0.1, 26)), pool, Transform3D(Basis.IDENTITY, Vector3(-135, 3.0, -249))), g)
	_catch("PoolCatch", STADIUM + Vector3(0, -2.5, 0), Vector3(POOL_R * 1.6, 3.0, POOL_R * 1.6), 0.0, g)
	_catch("ChannelCatch", Vector3(-135, 1.5, -249), Vector3(6, 2.0, 26), 0.0, g)
	# Seating tiers in a horseshoe round the far side of the pool.
	var seat := _mat(Color(0.25, 0.45, 0.7), 0.7)
	var k := 0
	for tier in 6:
		var r := 17.0 + tier * 3.0
		var y := 4.0 + tier * 1.1
		for i in 30:
			var a := deg_to_rad(150.0 + i * 8.0)
			var p := STADIUM + Vector3(cos(a) * r, 0, sin(a) * r)
			p.y = y
			if _road_clear(p.x, p.z) < 2.0:
				continue
			var sh := y - 3.4
			_solid_box("Seat%d" % k, Vector3(3.2, sh, 2.6), Transform3D(Basis(Vector3.UP, -a + PI * 0.5), Vector3(p.x, 3.4 + sh * 0.5, p.z)), seat, g)
			k += 1
	# The stage rocks with sea lions basking, two swimming.
	for i in 5:
		var a := deg_to_rad(-20.0 + i * 18.0)
		var rp := STADIUM + Vector3(cos(a) * (POOL_R - 3.0), 0, sin(a) * (POOL_R - 3.0))
		rp.y = 1.6
		_own(_mi("Rock%d" % i, _sphere(2.2, 7), _mat(Color(0.55, 0.52, 0.48), 0.95), Transform3D(Basis.from_scale(Vector3(1.2, 0.6, 1.0)), rp)), g)
		_own(_sealion(rp + Vector3(0, 1.6, 0), a + PI * 0.5), g)
	var swim := Node3D.new()
	swim.name = "SeaLionsSwimming"
	swim.set_script(load("res://scripts/swimmers.gd"))
	swim.position = STADIUM
	for i in 2:
		var sl := _sealion(Vector3.ZERO, 0.0)
		sl.set_meta("rx", 8.0 - i * 2.0)
		sl.set_meta("rz", 8.0 - i * 2.0)
		sl.set_meta("speed", 0.6 + i * 0.2)
		sl.set_meta("y", -0.4)
		sl.set_meta("bob", 0.5)
		sl.set_meta("phase", i * 3.0)
		swim.add_child(sl)
	_own(swim, g)
	_label("SEA LION SHOW · 2PM", STADIUM + Vector3(0, 9, -POOL_R - 6.0), Vector3(0, 0, 1), 80, Color(1, 0.9, 0.4), g)
	_sfx_loop("Barks", "res://assets/sfx/sealion_loop.wav", STADIUM + Vector3(0, 3, 0), 0.0, 24.0, g)
	_audio_zone("StadiumEcho", STADIUM + Vector3(0, 6, 0), Vector3(70, 14, 70), ["echo"], g)


func _sealion(p: Vector3, yaw: float) -> Node3D:
	var n := Node3D.new()
	n.name = "SeaLion"
	n.transform = Transform3D(Basis(Vector3.UP, yaw), p)
	var skin := _mat(Color(0.32, 0.24, 0.17), 0.4, 0.2)
	n.add_child(_mi("Body", _sphere(1.0, 10), skin, Transform3D(Basis.from_scale(Vector3(0.7, 0.7, 1.6)), Vector3.ZERO)))
	n.add_child(_mi("Head", _sphere(0.45, 8), skin, Transform3D(Basis.IDENTITY, Vector3(0, 0.7, -1.4))))
	n.add_child(_mi("Nose", _sphere(0.2, 6), _mat(Color(0.1, 0.08, 0.06)), Transform3D(Basis.IDENTITY, Vector3(0, 0.7, -1.85))))
	return n


# ---- Sector 6: the river walk
func _riverwalk() -> void:
	var g := _group("RiverWalk")
	var d0 := _nd("riverwalk_n", 6.0)
	var d1 := _nd("bridge_w", -6.0)
	# Shops and restaurants on the town side, docks on the river side.
	var d := d0
	var k := 0
	var names := ["MYTHIC PIZZA", "ICE CREAM", "BAIT & TACKLE", "CHOWDER HOUSE", "GALLERY", "SAILS & ROPE", "BAKERY", "OYSTER BAR"]
	var cols := [Color(0.95, 0.95, 0.92), Color(0.85, 0.3, 0.25), Color(0.4, 0.55, 0.7), Color(0.95, 0.85, 0.55), Color(0.55, 0.7, 0.55)]
	while d < d1:
		var f := _frame(d)
		var w := _width_at(d)
		var fwd := Vector3(f[1].x, 0, f[1].z).normalized()
		var b := Basis.looking_at(fwd, Vector3.UP)
		# (Heading south, the road's right is the town side, its left the river.)
		var town: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * (w * 0.5 + 8.0)
		var gy := _ground_at(town.x, town.z)
		if _road_clear(town.x, town.z) > 4.0:
			_house(Vector3(town.x, gy, town.z), atan2(fwd.x, fwd.z) + PI * 0.5, Vector3(10, 8, 9), cols[k % cols.size()], Color(0.35, 0.3, 0.3), g, k)
			var nm: String = names[k % names.size()]
			if k == 3:
				nm = "MYTHIC PIZZA"
			if k % 2 == 1 or k == 3:
				_label(nm, Vector3(town.x, gy + 9.5, town.z) - (f[2] as Vector3) * 5.5, -(f[2] as Vector3), 70, Color(0.9, 0.2, 0.15) if nm == "MYTHIC PIZZA" else Color(0.15, 0.2, 0.3), g)
		# Railing between the walk and the people; tables; pedestrians.
		var rail: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * (w * 0.5 + 1.6)
		_own(_mi("Railing", _box(Vector3(0.1, 1.0, 12.0)), _mat(Color(0.2, 0.2, 0.22), 0.4, 0.6), Transform3D(b, Vector3(rail.x, _ground_at(rail.x, rail.z) + 0.5, rail.z))), g)
		if k % 2 == 0:
			var pp: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * (w * 0.5 + 3.0)
			_person(_on_ground(pp.x, pp.z), g, k, 0.9)
		# Docks out over the river, boats tied up, a fisherman.
		var dock: Vector3 = (f[0] as Vector3) - (f[2] as Vector3) * (w * 0.5 + 5.0)
		if k % 2 == 1 and absf(dock.x) < 30.0:
			_own(_mi("Dock%d" % k, _box(Vector3(10, 0.4, 3.0)), _mat(Color(0.5, 0.38, 0.25)), Transform3D(b * Basis(Vector3.UP, PI * 0.5), Vector3(dock.x, 1.2, dock.z))), g)
			_boat(dock - (f[2] as Vector3) * 6.0 + Vector3(0, -dock.y, 0), atan2(fwd.x, fwd.z), g, 20 + k)
			if k % 4 == 1:
				_person(Vector3(dock.x, 1.4, dock.z) - (f[2] as Vector3) * 3.0, g, k + 7, 0.9)
		d += 14.0
		k += 1
	_sfx_loop("Crowd", "res://assets/sfx/crowd_murmur_loop.wav", _frame(_nd("pizza"))[0] + Vector3(-12, 2, 0), -8.0, 20.0, g)


# ---- the drawbridge
func _drawbridge() -> void:
	var g := _group("Drawbridge")
	var steel := _mat(Color(0.3, 0.35, 0.38), 0.4, 0.6)
	var hinge := Vector3(-12, 2.5, 0)
	var lb := AnimatableBody3D.new()
	lb.name = "Leaf"
	lb.set_script(load("res://scripts/drawbridge.gd"))
	lb.transform = Transform3D(Basis.looking_at(Vector3(1, 0, 0), Vector3.UP), hinge)
	lb.set("length", 24.0)
	lb.set("max_deg", 10.0)
	lb.set_meta("surface", "metal")
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(12, 1.0, 24.4)
	cs.shape = sh
	cs.position = Vector3(0, -0.5, -12.0)
	lb.add_child(cs)
	lb.add_child(_mi("Deck", _box(Vector3(12, 1.0, 24.4)), _mat(Color(0.25, 0.26, 0.28), 0.6, 0.5), Transform3D(Basis.IDENTITY, Vector3(0, -0.5, -12.0))))
	lb.add_child(_mi("Grid", _box(Vector3(11.6, 0.04, 24.0)), _mat(Color(0.5, 0.52, 0.55), 0.4, 0.7), Transform3D(Basis.IDENTITY, Vector3(0, 0.02, -12.0))))
	for s: float in [-1.0, 1.0]:
		lb.add_child(_mi("Truss", _box(Vector3(0.5, 2.4, 24.4)), steel, Transform3D(Basis.IDENTITY, Vector3(s * 6.3, 0.7, -12.0))))
		# (The trusses are the leaf's guard rails: solid, in line with the
		# approach rails, so you can't slip off the leaf into the river.)
		var tc := CollisionShape3D.new()
		tc.name = "TrussShape"
		var tb := BoxShape3D.new()
		tb.size = Vector3(0.5, 2.4, 24.4)
		tc.shape = tb
		tc.position = Vector3(s * 6.3, 0.7, -12.0)
		lb.add_child(tc)
	_own(lb, g)
	leaf = lb
	# The counterweight towers and the operator's house on the west bank.
	for s: float in [-1.0, 1.0]:
		_solid_box("Tower", Vector3(1.6, 20, 1.6), Transform3D(Basis.IDENTITY, Vector3(-15, 10, s * 7.4)), steel, g)
	_own(_mi("Counterweight", _box(Vector3(6, 4, 16)), _mat(Color(0.55, 0.55, 0.52)), Transform3D(Basis.IDENTITY, Vector3(-15, 18, 0))), g)
	_solid_box("OperatorHouse", Vector3(5, 5, 5), Transform3D(Basis.IDENTITY, Vector3(-30, 4.1, 14)), _mat(Color(0.85, 0.82, 0.75)), g)
	# Warning lights (they flash while it goes up) and bells.
	var lights := Node3D.new()
	lights.name = "BridgeLights"
	for s: float in [-1.0, 1.0]:
		for e: float in [-1.0, 1.0]:
			lights.add_child(_mi("Lamp", _sphere(0.4, 8), _mat(Color(1.0, 0.1, 0.05), 0.3, 0.0, 6.0), Transform3D(Basis.IDENTITY, Vector3(e * 20.0, 5.0, s * _lamp_z(e * 20.0)))))
	_own(lights, g)
	for s: float in [-1.0, 1.0]:
		for e: float in [-1.0, 1.0]:
			_own(_mi("LampPost", _cyl(0.15, 2.6), steel, Transform3D(Basis.IDENTITY, Vector3(e * 20.0, 3.6, s * _lamp_z(e * 20.0)))), g)
	lb.set("lights", lb.get_path_to(lights))
	_label("DRAWBRIDGE · RAMP IT", _frame(_nd("bridge_w", -20.0))[0] + Vector3(0, 6, 0), -(_frame(_nd("bridge_w", -20.0))[1] as Vector3), 60, Color(1, 0.85, 0.3), g)
	# Approach-span piers.
	for x in [-24.0, -18.0, 18.0, 24.0]:
		_own(_mi("SpanPier", _box(Vector3(2.0, 7.0, 10)), _mat(Color(0.6, 0.6, 0.58)), Transform3D(Basis.IDENTITY, Vector3(x, -1.5, 0))), g)


## How far out from the bridge's line a lamp post stands clear of the road
## (at 7.2 m one stood on the wider approach).
func _lamp_z(x: float) -> float:
	var z := 7.2
	while z < 14.0 and (_road_clear(x, z) < 0.6 or _road_clear(x, -z) < 0.6):
		z += 0.2
	return z


# ---- Sector 7: the whale
func _whale() -> void:
	var g := _group("Whale")
	var w := Node3D.new()
	w.name = "Breach"
	w.set_script(load("res://scripts/whale_breach.gd"))
	w.set("from", Vector3(4, -1.0, 62))
	w.set("to", COVE + Vector3(0, -1.0, 0))
	w.set("peak", 26.0)
	w.set("period", 24.0)
	var body := Node3D.new()
	body.name = "Whale"
	var dark := _mat(Color(0.18, 0.2, 0.24), 0.5)
	var belly := _mat(Color(0.85, 0.85, 0.82), 0.6)
	body.add_child(_mi("Body", _sphere(1.0, 14), dark, Transform3D(Basis.from_scale(Vector3(3.4, 3.0, 11.0)), Vector3.ZERO)))
	body.add_child(_mi("Belly", _sphere(1.0, 12), belly, Transform3D(Basis.from_scale(Vector3(2.8, 2.0, 9.6)), Vector3(0, -1.2, -0.6))))
	for s: float in [-1.0, 1.0]:
		body.add_child(_mi("Flipper", _box(Vector3(7.0, 0.4, 1.8)), belly, Transform3D(Basis(Vector3.FORWARD, s * 0.5), Vector3(s * 5.5, -1.0, -3.0))))
	body.add_child(_mi("Flukes", _box(Vector3(9.0, 0.4, 2.6)), dark, Transform3D(Basis.IDENTITY, Vector3(0, 0, 11.5))))
	w.add_child(body)
	_own(w, g)
	# People on the east bank who stop to watch.
	for i in 8:
		var p := _beside("whale", -10.0 + i * 4.0, 11.0)
		_person(p, g, i, 0.9)
	_solid_box("ViewBarrier", Vector3(0.4, 1.0, 34), Transform3D(Basis.IDENTITY, _beside("whale", 4.0, 9.5) + Vector3(0, 0.5, 0)), _mat(Color(0.9, 0.9, 0.85)), g)


func _seaport() -> void:
	var g := _group("Seaport")
	# The historic tall ships moored along the east bank.
	for i in 3:
		var p := Vector3(14.0, 0.0, 100.0 + i * 34.0)
		var ship := Node3D.new()
		ship.name = "TallShip%d" % i
		ship.position = p
		var black := _mat(Color(0.1, 0.1, 0.11), 0.6)
		var wood := _mat(Color(0.45, 0.32, 0.2), 0.8)
		ship.add_child(_mi("Hull", _box(Vector3(7, 4.5, 28)), black, Transform3D(Basis.IDENTITY, Vector3(0, 1.2, 0))))
		ship.add_child(_mi("Deck", _box(Vector3(6.6, 0.3, 27)), wood, Transform3D(Basis.IDENTITY, Vector3(0, 3.5, 0))))
		ship.add_child(_mi("Bowsprit", _cyl(0.25, 10.0, 0.12, 6), wood, Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.3), Vector3(0, 4.6, -18.0))))
		for m in 3:
			var mz := -9.0 + m * 9.0
			var mh: float = 24.0 - absf(m - 1.0) * 3.0
			ship.add_child(_mi("Mast", _cyl(0.35, mh, 0.2, 8), wood, Transform3D(Basis.IDENTITY, Vector3(0, 3.5 + mh * 0.5, mz))))
			for y in 3:
				ship.add_child(_mi("Yard", _cyl(0.15, 12.0 - y * 2.5, -1.0, 6), wood, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0, 9.0 + y * 5.0, mz))))
		for r in 6:
			ship.add_child(_mi("Rigging", _box(Vector3(0.05, 22.0, 0.05)), _mat(Color(0.2, 0.18, 0.15)), Transform3D(Basis(Vector3.RIGHT, 0.35 * (1.0 if r % 2 else -1.0)), Vector3((r % 3 - 1) * 3.0, 13.0, -6.0 + r * 2.4))))
		_own(ship, g)
	_label("MYTHIC BAY SEAPORT", Vector3(60, 9, 130), Vector3(-1, 0, 0), 120, Color(0.3, 0.25, 0.2), g)
	_sfx_loop("Rigging", "res://assets/sfx/creak_loop.wav", Vector3(16, 6, 134), -10.0, 18.0, g)


func _town() -> void:
	var g := _group("Town")
	var k := 0
	for i in 70:
		var x := rng.randf_range(-320, 240)
		var z := rng.randf_range(-420, 220)
		if absf(x) < 40.0 or _road_clear(x, z) < 10.0 or _rect_dist(x, z, PLAZA) < 10.0 or Vector2(x, z).distance_to(Vector2(COVE.x, COVE.z)) < 36.0:
			continue
		var gy := _ground_at(x, z)
		if gy < 1.0:
			continue
		_house(Vector3(x, gy, z), rng.randf() * TAU, Vector3(rng.randf_range(8, 12), rng.randf_range(6, 9), rng.randf_range(8, 11)), [Color(0.95, 0.95, 0.92), Color(0.85, 0.82, 0.72), Color(0.7, 0.75, 0.8), Color(0.75, 0.35, 0.3)][k % 4], Color(0.3, 0.3, 0.32), g, 100 + k)
		k += 1
	# (Oct 8 concept: mostly pines, some round trees.)
	var tree_ok := func(x, z, gy): return gy > 1.2 and absf(x) > 30.0 and _rect_dist(x, z, PLAZA) > 6.0
	_trees(380, GRID_X0, GRID_Z0, GRID_X1, GRID_Z1, tree_ok, g, Color(0.12, 0.32, 0.14), Color(0.2, 0.42, 0.18), 7.0, Vector2(9.0, 16.0), true)
	_trees(220, GRID_X0, GRID_Z0, GRID_X1, GRID_Z1, tree_ok, g, Color(0.22, 0.45, 0.16), Color(0.34, 0.55, 0.2), 7.0, Vector2(7.0, 12.0))


# ================================================================ the concept look
# Rauel's level concept (Oct 8, design/concepts/mystic_aquarium.jpg): a
# bright summer coast. Pines on the hills, grey granite along every shore
# with sea lions sunning on it, rope-and-post fences, black street lamps,
# a great glass tank on the aquarium's front with a beluga in it, a blue
# steel drawbridge with a white operator's house, a wooden pier with
# boats, and a lighthouse on its rocks.
func _concept() -> void:
	var g := _group("Concept")
	_shore_rocks(g)
	_coast_fences(g)
	_street_lamps(g)
	_front_tank(g)
	_bridge_paint(g)
	_pier(g)
	_lighthouse_dress(g)


## Granite along the waterline: anywhere the ground slips down into the
## river or the sea, off the road. A few have sea lions on top.
func _shore_rocks(g0: Node) -> void:
	var g := _group("ShoreRocks", g0)
	var xf: Array = []
	var lions := 0
	var tries := 0
	while xf.size() < 420 and tries < 30000:
		tries += 1
		var x := rng.randf_range(GRID_X0 + 20.0, GRID_X1 - 20.0)
		var z := rng.randf_range(GRID_Z0 + 20.0, GRID_Z1 + 0.0)
		var gy := _ground_at(x, z)
		if gy < -1.2 or gy > 1.4 or _road_clear(x, z) < 4.5:
			continue
		if _rect_dist(x, z, PLAZA) < 4.0 or Vector2(x, z).distance_to(Vector2(BELUGA.x, BELUGA.z)) < BELUGA_R + 4.0 or Vector2(x, z).distance_to(Vector2(STADIUM.x, STADIUM.z)) < 40.0:
			continue
		var r := rng.randf_range(1.6, 4.5)
		xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(r, r * rng.randf_range(0.6, 1.0), r)), Vector3(x, minf(gy, 0.4) - 0.3, z)))
		if r > 3.6 and lions < 9 and absf(x) > 30.0:
			var sl := _sealion(Vector3(x, minf(gy, 0.4) - 0.3 + r * 0.75, z), rng.randf() * TAU)
			sl.scale = Vector3.ONE * 0.9
			_own(sl, g)
			lions += 1
	_kit_scatter("Granite", KIT_ROCKS, xf, [], g, 1.0)


## Rope-and-post fences along the water side of the coast roads and the
## river walk (behind the kerbs).
func _coast_fences(g0: Node) -> void:
	var g := _group("RopeFences", g0)
	var posts: Array = []
	var ropes: Array = []
	for side: float in [-1.0, 1.0]:
		var prev := Vector3.INF
		var d := 0.0
		while d < road_len:
			var f := _frame(d)
			var p0: Vector3 = f[0]
			var w := _width_at(d)
			var q: Vector3 = p0 + (f[2] as Vector3) * side * (w * 0.5 + 1.5)
			var far: Vector3 = p0 + (f[2] as Vector3) * side * (w * 0.5 + 7.0)
			var indoor := _rect_dist(q.x, q.z, Rect2(-282, -132, 124, 154)) < 2.0
			var watery := _ground_at(far.x, far.z) < 0.9 and p0.y < 3.2
			if watery and not indoor and _road_clear(q.x, q.z) > 0.8:
				var y := maxf(_ground_at(q.x, q.z), p0.y - 0.4)
				var p := Vector3(q.x, y, q.z)
				posts.append(Transform3D(Basis.IDENTITY, p + Vector3(0, 0.6, 0)))
				if prev != Vector3.INF and prev.distance_to(p) < 6.0:
					for h in [0.55, 1.05]:
						var a: Vector3 = prev + Vector3(0, h, 0)
						var b: Vector3 = p + Vector3(0, h, 0)
						var dir := b - a
						if dir.length() > 0.1:
							ropes.append(Transform3D(Basis(Quaternion(Vector3.UP, dir.normalized())) * Basis.from_scale(Vector3(1.0, dir.length(), 1.0)), (a + b) * 0.5 - Vector3(0, 0.08, 0)))
				prev = p
			else:
				prev = Vector3.INF
			d += 4.0
	_scatter("FencePosts", _cyl(0.14, 1.2, 0.17, 8), _mat(Color(0.2, 0.17, 0.14), 0.8), posts, [], g)
	_scatter("FenceRopes", _cyl(0.04, 1.0, -1.0, 5), _mat(Color(0.72, 0.62, 0.45), 0.9), ropes, [], g, false)


## Black lamp posts with lantern heads along the outdoor roads.
func _street_lamps(g0: Node) -> void:
	var g := _group("StreetLamps", g0)
	var poles: Array = []
	var heads: Array = []
	var caps: Array = []
	var d := 8.0
	var k := 0
	while d < road_len:
		var f := _frame(d)
		var p0: Vector3 = f[0]
		var side := 1.0 if k % 2 == 0 else -1.0
		var q: Vector3 = p0 + (f[2] as Vector3) * side * (_width_at(d) * 0.5 + 2.4)
		var gy := _ground_at(q.x, q.z)
		var inside := _rect_dist(q.x, q.z, Rect2(-282, -132, 124, 154)) < 3.0 or Vector2(q.x, q.z).distance_to(Vector2(STADIUM.x, STADIUM.z)) < 50.0 or Vector2(q.x, q.z).distance_to(Vector2(BELUGA.x, BELUGA.z)) < 40.0
		if not inside and gy > 0.8 and absf(gy - p0.y) < 2.0 and _box_clear(Transform3D(Basis.IDENTITY, Vector3(q.x, gy + 2.5, q.z)), Vector3(0.6, 5.0, 0.6), 0.4):
			poles.append(Transform3D(Basis.IDENTITY, Vector3(q.x, gy + 2.5, q.z)))
			heads.append(Transform3D(Basis.IDENTITY, Vector3(q.x, gy + 5.35, q.z)))
			caps.append(Transform3D(Basis.IDENTITY, Vector3(q.x, gy + 5.95, q.z)))
		d += 22.0
		k += 1
	var iron := _mat(Color(0.08, 0.08, 0.09), 0.5, 0.6)
	_scatter("LampPoles", _cyl(0.1, 5.0, 0.16, 8), iron, poles, [], g)
	_scatter("LampHeads", _cyl(0.28, 0.75, 0.2, 6), _mat(Color(1.0, 0.9, 0.62), 0.3, 0.0, 1.6), heads, [], g, false)
	_scatter("LampCaps", _cyl(0.05, 0.45, 0.38, 6), iron, caps, [], g, false)


## The great glass tank on the aquarium's front (seen from the coast road):
## blue steel frame, water, rock and weed, a beluga and two dolphins.
func _front_tank(g0: Node) -> void:
	var g := _group("FrontTank", g0)
	var c := Vector3(-198, 4.0, 25.0)
	var size := Vector3(56, 11, 7)
	if not _box_clear(Transform3D(Basis.IDENTITY, c + Vector3(0, size.y * 0.5, 0)), size, 0.5):
		print("  front tank: in the way, skipped")
		return
	var steel := _mat(Color(0.16, 0.3, 0.58), 0.45, 0.5)
	_solid_box("TankBase", Vector3(size.x + 1.0, 1.2, size.z + 1.0), Transform3D(Basis.IDENTITY, c + Vector3(0, 0.6, 0)), _mat(Color(0.62, 0.6, 0.56), 0.9), g)
	_solid_box("TankGlass", Vector3(size.x, size.y, size.z), Transform3D(Basis.IDENTITY, c + Vector3(0, 1.2 + size.y * 0.5, 0)), _glass(), g)
	var water := _mat(Color(0.05, 0.42, 0.78, 0.72), 0.1, 0.0, 0.3)
	water.cull_mode = BaseMaterial3D.CULL_DISABLED
	_own(_mi("TankWater", _box(size - Vector3(0.3, 0.8, 0.3)), water, Transform3D(Basis.IDENTITY, c + Vector3(0, 1.2 + size.y * 0.5 - 0.4, 0))), g)
	_own(_mi("TankTop", _box(Vector3(size.x + 1.2, 0.8, size.z + 1.2)), steel, Transform3D(Basis.IDENTITY, c + Vector3(0, 1.2 + size.y + 0.4, 0))), g)
	for i in 5:
		var x := c.x - size.x * 0.5 + i * size.x / 4.0
		_own(_mi("TankPost", _box(Vector3(1.0, size.y + 1.2, 1.0)), steel, Transform3D(Basis.IDENTITY, Vector3(x, c.y + (size.y + 1.2) * 0.5 + 0.6, c.z + size.z * 0.5))), g)
	for i in 3:
		_own(_mi("TankLamp", _cyl(0.6, 0.5, 0.3, 10), _mat(Color(0.75, 0.78, 0.8), 0.3, 0.7), Transform3D(Basis.IDENTITY, Vector3(c.x - 18.0 + i * 18.0, c.y + size.y + 0.4, c.z + size.z * 0.5 + 0.8))), g)
	# Rocks and weed on the floor of it.
	var rx: Array = []
	var weed: Array = []
	for i in 22:
		var p := c + Vector3(rng.randf_range(-size.x * 0.45, size.x * 0.45), 1.2, rng.randf_range(-size.z * 0.35, size.z * 0.35))
		var r := rng.randf_range(0.8, 2.2)
		rx.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(r, r * 0.8, r)), p))
		var h := rng.randf_range(2.0, 6.0)
		weed.append(Transform3D(Basis(Vector3.FORWARD, rng.randf_range(-0.15, 0.15)).scaled(Vector3(0.18, h, 0.18)), p + Vector3(rng.randf_range(-1, 1), h * 0.5, 0)))
	_kit_scatter("TankRocks", KIT_ROCKS, rx, [], g, 1.0)
	_scatter("Weed", _cyl(1.0, 1.0, 0.4, 6), _mat(Color(0.2, 0.55, 0.3), 0.8), weed, [], g, false)
	var life := Node3D.new()
	life.name = "TankLife"
	life.set_script(load("res://scripts/swimmers.gd"))
	life.position = c + Vector3(0, 6.5, 0)
	var bel := _beluga_mesh()
	bel.scale = Vector3.ONE * 1.3
	bel.set_meta("rx", 20.0)
	bel.set_meta("rz", 1.4)
	bel.set_meta("speed", 0.12)
	bel.set_meta("y", 0.5)
	bel.set_meta("bob", 1.2)
	life.add_child(bel)
	for i in 2:
		var dol := _fish_mesh(1.6, Color(0.6, 0.66, 0.72))
		dol.set_meta("rx", 16.0)
		dol.set_meta("rz", 1.2)
		dol.set_meta("speed", -0.18 - i * 0.04)
		dol.set_meta("y", -1.5 + i * 2.5)
		dol.set_meta("phase", 1.5 + i)
		life.add_child(dol)
	for i in 14:
		var fm := _fish_mesh(rng.randf_range(0.3, 0.6), FUN[i % FUN.size()])
		fm.set_meta("rx", rng.randf_range(6.0, 24.0))
		fm.set_meta("rz", rng.randf_range(0.8, 2.2))
		fm.set_meta("speed", rng.randf_range(0.2, 0.5) * (1.0 if i % 2 else -1.0))
		fm.set_meta("y", rng.randf_range(-3.5, 3.5))
		fm.set_meta("phase", rng.randf() * TAU)
		life.add_child(fm)
	_own(life, g)
	_light("TankGlowOut", c + Vector3(0, 8.0, size.z * 0.5 + 3.0), Color(0.4, 0.8, 1.0), 1.4, 20.0, g)


## The drawbridge in blue steel, with a white operator's house (blue roof).
func _bridge_paint(_g0: Node) -> void:
	var g := _root.get_node_or_null("Drawbridge")
	if g == null:
		return
	var blue := _mat(Color(0.2, 0.36, 0.62), 0.45, 0.5)
	for n in g.find_children("*", "MeshInstance3D", true, false):
		var nm := String(n.get_parent().name) + "/" + String(n.name)
		if nm.contains("Tower") or nm.contains("Truss") or nm.contains("LampPost"):
			(n as MeshInstance3D).material_override = blue
	var house := g.get_node_or_null("OperatorHouse")
	if house:
		var m := house.get_node_or_null("Mesh") as MeshInstance3D
		if m:
			m.material_override = _mat(Color(0.95, 0.94, 0.9), 0.7)
		var roof := PrismMesh.new()
		roof.size = Vector3(6.2, 2.4, 6.2)
		_own(_mi("HouseRoof", roof, _mat(Color(0.1, 0.2, 0.45), 0.6)), house)
		(house.get_node("HouseRoof") as Node3D).position = Vector3(0, 3.7, 0)
		for k in 4:
			var a := k * PI * 0.5
			var win := _mi("HouseWindow", _box(Vector3(2.4, 1.4, 0.08)), _mat(Color(0.35, 0.5, 0.65), 0.1, 0.3))
			win.transform = Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * 2.53, 0.8, cos(a) * 2.53))
			_own(win, house)


## A wooden pier out into the harbour with boats alongside.
func _pier(g0: Node) -> void:
	var g := _group("Pier", g0)
	var wood := _mat(Color(0.5, 0.36, 0.22), 0.9)
	var x := 92.0
	var z0 := 238.0
	var z1 := 282.0
	if _road_clear(x, z0) < 3.0:
		return
	_solid_box("PierDeck", Vector3(5.0, 0.4, z1 - z0), Transform3D(Basis.IDENTITY, Vector3(x, 1.6, (z0 + z1) * 0.5)), wood, g)
	var posts: Array = []
	var z := z0
	while z <= z1:
		for s: float in [-1.0, 1.0]:
			posts.append(Transform3D(Basis.IDENTITY, Vector3(x + s * 2.6, 0.6, z)))
		z += 4.0
	_scatter("PierPosts", _cyl(0.22, 5.0, 0.25, 8), _mat(Color(0.38, 0.27, 0.17), 0.9), posts, [], g)
	for i in 3:
		_boat(Vector3(x + (5.5 if i % 2 == 0 else -5.5), 0.0, z0 + 10.0 + i * 12.0), rng.randf_range(-0.1, 0.1), g, 40 + i)


## The lighthouse on a heap of rocks, with a black gallery.
func _lighthouse_dress(g0: Node) -> void:
	var g := _group("LighthouseDress", g0)
	var lh := Vector3(-72, 1.6, 256)
	var rx: Array = []
	for i in 12:
		var a := TAU * i / 12.0 + rng.randf() * 0.3
		var r := rng.randf_range(1.8, 3.4)
		rx.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(r, r * 0.8, r)), lh + Vector3(cos(a) * 6.0, -1.8, sin(a) * 6.0)))
	_kit_scatter("LighthouseRocks", KIT_ROCKS, rx, [], g, 1.0)
	_own(_mi("Gallery", _cyl(3.2, 0.4, -1.0, 16), _mat(Color(0.08, 0.08, 0.09), 0.5, 0.5), Transform3D(Basis.IDENTITY, lh + Vector3(0, 16.0, 0))), g)
	_own(_mi("Band", _cyl(2.62, 2.0, 2.5, 16), _mat(Color(0.12, 0.2, 0.35), 0.6), Transform3D(Basis.IDENTITY, lh + Vector3(0, 12.0, 0))), g)
