extends "res://tools/track_kit.gd"
## Track: Hammonasset Beach (Madison, CT), from the Connecticut track bible.
## The accessible surface-management course. Start on the sand by the main
## pavilion → the waterline sprint (packed wet sand is fast, dry sand is
## slow; the line between them is drawn on the beach) → through the dunes →
## the salt marsh (mud, cordgrass, narrow plank bridges over tidal creeks) →
## the Meigs Point boulder slalom → the nature center → the elevated
## boardwalk, with a drop-down beach shortcut → the campground → Route 1's
## clam shack and ice-cream stand → the long park-entrance sprint home.
## Run: godot --headless --path . --script res://tools/build_hammonasset.gd

const SEA_Y := -0.3
const MARSH_Y := -0.15
## Dry land, clockwise; the sea is everything outside it (south and east).
const LAND := [Vector2(-3000, -3000), Vector2(-3000, 25), Vector2(395, 25), Vector2(424, 52),
	Vector2(458, 72), Vector2(494, 68), Vector2(522, 46), Vector2(530, 12), Vector2(533, -120),
	Vector2(536, -420), Vector2(540, -3000)]
## Tidal creeks through the marsh (under the three plank bridges).
const CREEKS := [
	[Vector2(276, -48), Vector2(290, -116), Vector2(298, -165), Vector2(304, -190)],
	[Vector2(304, -190), Vector2(350, -182), Vector2(392, -170), Vector2(423, -149), Vector2(462, -136), Vector2(492, -108), Vector2(545, -96)],
]
const MARSH := Vector4(200, -250, 445, -45)
const DUNES := Vector4(-175, -70, 175, -16)
var lower: Dictionary


func _configure() -> void:
	OUT = "res://scenes/tracks/hammonasset_beach.tscn"
	TRACK_ID = "hammonasset_beach"
	TRACK_NAME = "Hammonasset Beach"
	MUSIC = "beach"
	KILL_HEIGHT = -6.0
	GRID_X0 = -400.0
	GRID_Z0 = -560.0
	GRID_X1 = 700.0
	GRID_Z1 = 320.0
	TERRAIN_SURFACE = "soft_sand"
	HORIZON = false   # our own: land to the north and west, the Sound south and east
	TERRAIN_PARAMS = {"volcano": Vector2(9999, 9999), "lake": Vector3(9999, 9999, 1), "gravel_zone": Vector4(0, 0, 0, 0),
		"sea_level": SEA_Y, "sand": Color(0.86, 0.75, 0.54), "dune_zone": DUNES, "marsh_zone": MARSH,
		"grass_a": Color(0.42, 0.56, 0.22), "grass_b": Color(0.32, 0.46, 0.17)}
	SKY = {"top": Color(0.22, 0.48, 0.88), "horizon": Color(0.78, 0.88, 0.96), "ground": Color(0.4, 0.42, 0.32)}
	SUN = {"color": Color(1.0, 0.95, 0.84), "energy": 1.0, "rot": Vector3(-38, 200, 0)}
	# Golden afternoon over the Sound (Oct 8, Rauel's concept).
	SUN = {"color": Color(1.0, 0.9, 0.74), "energy": 1.2, "rot": Vector3(-26, 30, 0)}
	LOOK = {"sky": "table_mountain_2_puresky", "sky_energy": 1.3, "warmth": 0.9, "sun_el": 22.0, "haze": 0.0005, "nature": true, "kerbs": true,
		"saturation": 1.3, "sun_energy": 2.0, "asphalt": Color(0.45, 0.56, 0.95),
		"plank_edges": [Color(0.82, 0.16, 0.12), Color(0.95, 0.93, 0.88)]}
	FOG = {"color": Color(0.8, 0.88, 0.95), "density": 0.00025}
	CHECKPOINTS = ["start", "beach_end", "marsh", "marsh_mid", "marsh_far", "point_in", "slalom", "meigs", "boardwalk", "boardwalk_end", "campground", "route1", "entrance"]
	PADS = [["beach_a", 20.0, 7.0], ["boardwalk", 0.0, 0.0], ["route1", 20.0, 0.0], ["connector", 0.0, 0.0]]
	ITEM_ROWS = [[0, 1, 0.5], [5, 6, 0.5], [10, 11, 0.5], [12, 0, 0.45]]
	AMBIENCE_SPOTS = [["BeachCrowd", Vector3(-170, 0, -30)], ["CampCrowd", Vector3(360, 0, -400)], ["Route1Crowd", Vector3(90, 0, -480)]]
	WIND_DB = -17.0
	ROAD_SIDE_COLOR = Color(0.62, 0.55, 0.42)


# ---------------------------------------------------------------- route
func _route() -> void:
	# The main beach: wide open sand along the water. The wet strip on the
	# water side (right, heading east) is the fast line.
	_pt(-190, 0, 5, 24, 20, "", 0, 1, 0)
	_pt(-140, 0, 6, 24, 20, "start", 0, 1, 0)
	_pt(-80, 0, 8, 24, 20, "beach_a", 0, 1, 0)
	_pt(0, 0, 4, 24, 20, "", 0, 1, 0)
	_pt(70, 0, 8, 24, 20, "beach_mid", 0, 1, 0)
	_pt(138, 0, 5, 22, 20, "beach_end", 0, 1, 0)
	# Inland through a gap in the dunes: soft dry sand, short.
	_pt(190, 0, -8, 16, 15, "dune_gap", 0, 1, 0)
	_pt(220, 0.3, -42, 12, 9, "", 0, 1, 0)
	# The salt marsh: narrow, darker, softer; cordgrass hides the next bend.
	_pt(240, 0.4, -75, 10, 16, "marsh", 0, 1, 0)
	_pt(262, 0.4, -100, 10, 9, "", 0, 1, 0)
	_pt(280, 0.4, -112, 5.5, 1, "bridge1", 0, 0, 0)
	_pt(300, 0.4, -120, 5.5, 1, "", 0, 0, 0)
	_pt(322, 0.4, -130, 10, 9, "marsh_mid", 0, 1, 0)
	_pt(345, 0.4, -150, 10, 16, "", 0, 1, 0)
	_pt(352, 0.4, -172, 5.0, 1, "bridge2", 0, 0, 0)
	_pt(348, 0.4, -192, 5.0, 1, "", 0, 0, 0)
	_pt(336, 0.4, -212, 10, 9, "marsh_far", 0, 1, 0)
	_pt(352, 0.4, -234, 10, 9, "", 0, 1, 0)
	_pt(385, 0.4, -224, 10, 9, "", 0, 1, 0)
	_pt(408, 0.4, -192, 10, 16, "", 0, 1, 0)
	_pt(420, 0.4, -160, 5.5, 1, "bridge3", 0, 0, 0)
	_pt(426, 0.4, -138, 5.5, 1, "", 0, 0, 0)
	_pt(430, 0.4, -112, 10, 7, "", 0, 1, 0)
	# Meigs Point: the boulder slalom. Gravel and stone; the rocks are the
	# corners.
	_pt(433, 0.4, -82, 14, 7, "point_in", 0, 1, 0)
	_pt(452, 0.4, -56, 14, 7, "", 0, 1, 0)
	_pt(440, 0.4, -26, 14, 8, "", 0, 1, 0)
	_pt(466, 0.4, 0, 14, 8, "slalom", 0, 1, 0)
	_pt(448, 0.4, 24, 14, 7, "", 0, 1, 0)
	_pt(470, 0.4, 48, 14, 8, "meigs", 0, 1, 0)
	_pt(500, 0.4, 38, 14, 8, "", 0, 1, 0)
	_pt(506, 0.4, 10, 14, 7, "", 0, 1, 0)
	_pt(492, 0.4, -16, 14, 7, "nature", 0, 1, 0)
	# Up onto the boardwalk along the east shore (sea on the right).
	_pt(496, 1.6, -40, 9, 1, "boardwalk_in", 0, 1, 0)
	_pt(494, 3, -66, 9, 1, "boardwalk", 0, 1, 0)
	_pt(490, 3, -100, 9, 1, "", 0, 0, 0)
	_pt(488, 3, -128, 9, 1, "split", 0, 0, 0)
	# The upper route bends inland round the marsh pond (longer, sure grip).
	_pt(476, 3, -154, 9, 1, "", 0, 0, 0)
	_pt(450, 3, -190, 9, 1, "", 0, 0, 0)
	_pt(446, 3, -230, 9, 1, "upper_far", 0, 0, 0)
	_pt(466, 3, -264, 9, 1, "", 0, 0, 0)
	_pt(490, 3, -288, 9, 1, "rejoin", 0, 0, 0)
	_pt(494, 3, -315, 9, 1, "boardwalk_end", 0, 1, 0)
	_pt(483, 2.0, -343, 9, 1, "", 0, 1, 0)
	# The campground: narrow paved loop road between the sites.
	_pt(462, 0.6, -364, 10, 0, "campground", 0, 1, 0)
	_pt(432, 0.8, -380, 9, 0, "", 0, 1, 0)
	_pt(402, 0.8, -369, 9, 0, "", 0, 1, 0)
	_pt(372, 0.8, -390, 9, 0, "", 0, 1, 0)
	_pt(342, 0.8, -373, 9, 0, "camp_mid", 0, 1, 0)
	_pt(312, 0.8, -394, 9, 0, "", 0, 1, 0)
	_pt(284, 0.8, -381, 9, 0, "", 0, 1, 0)
	_pt(258, 0.8, -402, 10, 0, "", 0, 1, 0)
	_pt(246, 0.9, -430, 12, 0, "camp_exit")
	# Route 1 (the Boston Post Road): clam shack, ice cream, traffic.
	_pt(220, 1.0, -452, 14, 0, "route1")
	_pt(140, 1.0, -456, 14, 0, "clam_shack")
	_pt(50, 1.0, -452, 14, 0, "ice_cream")
	_pt(-40, 1.0, -456, 14, 0)
	_pt(-130, 1.0, -452, 14, 0, "route1_w")
	_pt(-212, 1.0, -446, 16, 0)
	_pt(-260, 1.0, -418, 18, 0, "entrance")
	# The park entrance road: broad, straight, fast. Back to the beach.
	_pt(-274, 1.0, -360, 18, 0)
	_pt(-277, 1.0, -250, 18, 0, "connector")
	_pt(-277, 0.9, -140, 18, 0)
	_pt(-268, 0.5, -64, 20, 0, "pavilion")
	_pt(-246, 0.1, -20, 22, 20, "", 0, 1, 0)
	_close()


func _side_roads() -> void:
	# The lower route: off the side of the boardwalk, down onto the beach,
	# straight along the water (wet sand if you hold the line), and back up.
	var c: Array = []
	_sp(c, 488, 3, -128, 7, 1, "lo_a", 0, 0, 0)
	_sp(c, 496, 3, -140, 7, 1, "", 0, 0, 0)
	_sp(c, 504, 1.4, -156, 8, 1, "", 0, 0, 0)
	_sp(c, 509, 0.05, -172, 12, 20, "lo_sand", 0, 1, 0)
	_sp(c, 513, 0.05, -205, 12, 20, "", 0, 1, 0)
	_sp(c, 511, 0.05, -240, 12, 20, "", 0, 1, 0)
	_sp(c, 506, 1.4, -258, 8, 1, "lo_ramp", 0, 0, 0)
	_sp(c, 497, 3, -275, 7, 1, "", 0, 0, 0)
	_sp(c, 490, 3, -288, 7, 1, "lo_b", 0, 0, 0)
	lower = _side_road("LowerBeach", c)
	lower.path.set("ai_follow", true)


# ---------------------------------------------------------------- ground
func _base_height(x: float, z: float) -> float:
	return 1.1 + 0.5 * sin(x * 0.013) * cos(z * 0.017)


func _edge_y(x: float, z: float) -> float:
	return SEA_Y - 3.0 if _sea_dist(x, z) > 0.0 else 0.95


## Signed distance to the shoreline: > 0 out in the sea.
func _sea_dist(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var best := 1e9
	var inside := false
	var n := LAND.size()
	for i in n:
		var a: Vector2 = LAND[i]
		var b: Vector2 = LAND[(i + 1) % n]
		var ab := b - a
		var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		best = minf(best, p.distance_to(a + ab * t))
		if (a.y > p.y) != (b.y > p.y) and p.x < a.x + (p.y - a.y) / (b.y - a.y) * (b.x - a.x):
			inside = not inside
	return -best if inside else best


func _creek_dist(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var best := 1e9
	for cr: Array in CREEKS:
		for i in cr.size() - 1:
			var a: Vector2 = cr[i]
			var b: Vector2 = cr[i + 1]
			var ab := b - a
			var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			best = minf(best, p.distance_to(a + ab * t))
	return best


func _in_rect(x: float, z: float, r: Vector4, pad := 0.0) -> bool:
	return x > r.x - pad and x < r.z + pad and z > r.y - pad and z < r.w + pad


func _ground_post(x: float, z: float, h: float, dmin: float, nearest: Dictionary) -> float:
	var ry := 0.0
	var st := -1
	if not nearest.is_empty():
		ry = (nearest.p as Vector3).y
		st = int(nearest.style)
	# Roads without barriers sit flush with the ground (the beach, the
	# marsh trails, the point, the campground): no kerb to get stuck behind.
	var open_edge := not nearest.is_empty() and int(nearest.bar) == 0 and int(nearest.fill) == 1
	if (st in [14, 15, 19, 20] or open_edge) and dmin < 8.0:
		# Only ever raise low ground up to the road; where the ground beyond
		# is higher, keep the usual dip so it can't poke through the road.
		var target := ry - 0.04
		if h < target:
			h = lerpf(target, h, smoothstep(1.5, 8.0, dmin))
	# Dunes behind the main beach: soft hills, kept clear of the road.
	if _in_rect(x, z, DUNES, 10.0):
		var dz := smoothstep(4.0, 22.0, dmin)
		var bump := 2.2 + 1.6 * sin(x * 0.07 + 1.3) * cos(z * 0.13) + 0.8 * sin(x * 0.19)
		var fade := smoothstep(DUNES.x - 10.0, DUNES.x + 20.0, x) * (1.0 - smoothstep(DUNES.z - 20.0, DUNES.z + 10.0, x))
		h += maxf(bump, 0.4) * dz * fade
	# The marsh: dead flat, just above the water, cut by creeks.
	if _in_rect(x, z, MARSH, 20.0):
		var k := 1.0
		k *= smoothstep(MARSH.x - 20.0, MARSH.x + 5.0, x) * (1.0 - smoothstep(MARSH.z - 5.0, MARSH.z + 20.0, x))
		k *= smoothstep(MARSH.y - 20.0, MARSH.y + 5.0, z) * (1.0 - smoothstep(MARSH.w - 5.0, MARSH.w + 20.0, z))
		var flat := 0.08 + 0.1 * sin(x * 0.21) * sin(z * 0.17)
		if open_edge and dmin < 8.0:
			flat = lerpf(ry - 0.04, flat, smoothstep(1.5, 8.0, dmin))
		elif not nearest.is_empty() and int(nearest.fill) == 0 and dmin < 2.0:
			flat = minf(flat, ry - 1.5)   # under a plank bridge: the creek bed
		h = lerpf(h, flat, k)
	var cd := _creek_dist(x, z)
	if cd < 9.0:
		h = minf(h, lerpf(-1.3, h, smoothstep(2.0, 9.0, cd)))
	# The shoreline: down to the waterline, then the sea bed.
	var sd := _sea_dist(x, z)
	if sd > -10.0:
		var shore := lerpf(SEA_Y - 0.05, h, smoothstep(0.0, 10.0, -sd))
		if sd > 0.0:
			shore = SEA_Y - 0.1 - minf(sd * 0.22, 5.0)
		h = minf(h, shore)
	return h


# ---------------------------------------------------------------- features
func _features() -> void:
	# Every rock here: rounded, mossy granite (the kit's are basalt columns).
	for i in 4:
		rock_meshes.append(_boulder_mesh(i * 17 + 3))
	_sea()
	_beach()
	_marsh()
	_meigs()
	_boardwalk()
	_campground()
	_route1()
	_entrance()
	_scenery()
	_concept()
	_rgs_cars_flush(_group("ParkedModels"))   # (Oct 24: Rgsdev parked cars)


func _water_mat(shallow: Color, deep: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/water.gdshader")
	m.set_shader_parameter("shallow", shallow)
	m.set_shader_parameter("deep", deep)
	return m


func _loop_at(node_name: String, file: String, pos: Vector3, db: float, unit: float, parent: Node) -> void:
	var p := AudioStreamPlayer3D.new()
	p.name = node_name
	p.stream = load(file)
	p.bus = "Ambience"
	p.volume_db = db
	p.unit_size = unit
	p.max_distance = unit * 7.0
	p.autoplay = true
	p.position = pos
	_own(p, parent)


func _sea() -> void:
	var g := _group("Sea")
	var sea := ShaderMaterial.new()
	sea.shader = load("res://shaders/sea.gdshader")
	for spec in [[Vector2(-1300, 1040), Vector2(3600, 2040)], [Vector2(1900, 1040), Vector2(2800, 2040)], [Vector2(1920, -1500), Vector2(2780, 3040)]]:
		var q := PlaneMesh.new()
		q.size = spec[1]
		var c: Vector2 = spec[0]
		_own(_mi("Water", q, sea, Transform3D(Basis.IDENTITY, Vector3(c.x, SEA_Y, c.y))), g)
	# Fill the corners between the three sheets along the shore.
	var q2 := PlaneMesh.new()
	q2.size = Vector2(200, 120)
	_own(_mi("WaterPoint", q2, sea, Transform3D(Basis.IDENTITY, Vector3(470, SEA_Y, 80))), g)
	var q3 := PlaneMesh.new()
	q3.size = Vector2(120, 520)
	_own(_mi("WaterEast", q3, sea, Transform3D(Basis.IDENTITY, Vector3(580, SEA_Y, -220))), g)
	# Land beyond the grid, north and west (the sea sheets cover south/east).
	var land := ShaderMaterial.new()
	land.shader = load(TERRAIN_SHADER)
	for k in TERRAIN_PARAMS:
		land.set_shader_parameter(k, TERRAIN_PARAMS[k])
	for spec in [[Vector2(GRID_X0 - 2000.0, GRID_Z0 - 2000.0), Vector2(530.0, GRID_Z0 + 2.0)], [Vector2(GRID_X0 - 4000.0, GRID_Z0 - 2.0), Vector2(GRID_X0 + 2.0, 22.0)]]:
		var lo: Vector2 = spec[0]
		var hi: Vector2 = spec[1]
		_own(_mi("Horizon", _plane(hi - lo), land, Transform3D(Basis.IDENTITY, Vector3((lo.x + hi.x) * 0.5, 0.92, (lo.y + hi.y) * 0.5))), g)
	# Surf rolling up the beach along the whole shoreline.
	var surf := ShaderMaterial.new()
	surf.shader = load("res://shaders/surf.gdshader")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := 0.0
	for i in range(1, LAND.size() - 2):
		var a: Vector2 = LAND[i]
		var b: Vector2 = LAND[i + 1]
		if a.x < -420.0:
			a = Vector2(-420.0, a.y)
		if b.y < -560.0:
			b = Vector2(b.x, -560.0)
		var dir := (b - a).normalized()
		var out := Vector2(-dir.y, dir.x)   # toward the sea (land is on the left going clockwise)
		var l := a.distance_to(b)
		var p0 := a - out * 7.0
		var p1 := b - out * 7.0
		var q0 := a + out * 9.0
		var q1 := b + out * 9.0
		var y := SEA_Y + 0.04
		st.set_uv(Vector2(0, along)); st.add_vertex(Vector3(q0.x, y, q0.y))
		st.set_uv(Vector2(1, along)); st.add_vertex(Vector3(p0.x, y + 0.08, p0.y))
		st.set_uv(Vector2(1, along + l)); st.add_vertex(Vector3(p1.x, y + 0.08, p1.y))
		st.set_uv(Vector2(0, along)); st.add_vertex(Vector3(q0.x, y, q0.y))
		st.set_uv(Vector2(1, along + l)); st.add_vertex(Vector3(p1.x, y + 0.08, p1.y))
		st.set_uv(Vector2(0, along + l)); st.add_vertex(Vector3(q1.x, y, q1.y))
		along += l
	var mi := _mi("Surf", st.commit(), surf)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(mi, g)
	# Drive into the Sound and you're put back on the beach.
	# (Only ground below -0.9 is inside them, so they can overlap the shore.)
	_catch("SeaSouth", Vector3(-1302.5, -5.9, 1027.5), Vector3(3395, 10, 2005), 0.0, g)
	_catch("SeaPoint", Vector3(1697.5, -5.9, 1035), Vector3(2605, 10, 1990), 0.0, g)
	_catch("SeaEast", Vector3(1764, -5.9, -1480), Vector3(2472, 10, 3040), 0.0, g)
	for x in [-300.0, -160.0, -20.0, 120.0, 260.0, 400.0]:
		_loop_at("Waves%d" % int(x), "res://assets/sfx/waves_loop.wav", Vector3(x, 0, 28), -4.0, 26.0, g)
	for z in [40.0, -80.0, -200.0, -320.0]:
		_loop_at("WavesE%d" % int(-z), "res://assets/sfx/waves_loop.wav", Vector3(536, 0, z), -5.0, 24.0, g)
	_loop_at("Gulls1", "res://assets/sfx/gulls_loop.wav", Vector3(-60, 18, 10), -6.0, 30.0, g)
	_loop_at("Gulls2", "res://assets/sfx/gulls_loop.wav", Vector3(480, 18, 30), -8.0, 30.0, g)


## A gull gliding in slow circles (atmosphere only, no collision).
func _gulls(center: Vector3, count: int, parent: Node) -> void:
	var white := _mat(Color(0.96, 0.96, 0.95), 0.7)
	var grey := _mat(Color(0.55, 0.58, 0.62), 0.7)
	for i in count:
		var pivot := Node3D.new()
		pivot.name = "GullPivot%d" % i
		pivot.position = center + Vector3(rng.randf_range(-30, 30), rng.randf_range(0, 10), rng.randf_range(-20, 20))
		pivot.set_script(load("res://scripts/spinner.gd"))
		pivot.set("axis", Vector3.UP)
		pivot.set("speed", rng.randf_range(0.03, 0.06) * (1.0 if i % 2 == 0 else -1.0))
		var bird := Node3D.new()
		bird.name = "Gull"
		var r := rng.randf_range(10.0, 22.0)
		bird.position = Vector3(r, 0, 0)
		bird.rotation = Vector3(0, 0, deg_to_rad(-12.0 if i % 2 == 0 else 12.0))
		bird.add_child(_mi("Body", _box(Vector3(0.5, 0.4, 1.4)), white))
		bird.add_child(_mi("WingL", _box(Vector3(2.0, 0.08, 0.6)), grey, Transform3D(Basis(Vector3.FORWARD, 0.18), Vector3(-1.1, 0.1, 0))))
		bird.add_child(_mi("WingR", _box(Vector3(2.0, 0.08, 0.6)), grey, Transform3D(Basis(Vector3.FORWARD, -0.18), Vector3(1.1, 0.1, 0))))
		pivot.add_child(bird)
		_own(pivot, parent)


func _beach() -> void:
	var g := _group("Beach")
	var wood := _mat(Color(0.62, 0.5, 0.36), 0.9)
	var post := _mat(Color(0.5, 0.4, 0.28), 0.9)
	# Snow fence along the dunes: posts and slats, low enough to see over.
	var d0 := _nd("start", -40.0)
	var d1 := _nd("beach_end", 10.0)
	_edge_walls("DuneFence", d0, d1, -1.0, 0.9, wood, g, 1.0, 0.18, 0.4)
	var d := d0
	var posts: Array = []
	while d < d1:
		var p: Vector3 = _xform_on(d, -(_width_at(d) * 0.5 + 1.1), 0.6).origin
		posts.append(Transform3D(Basis.IDENTITY, p))
		d += 4.0
	_scatter("FencePosts", _cyl(0.14, 1.3, -1.0, 6), post, posts, [], g)
	for spec in [["start", 60.0, "DUNE RESTORATION · KEEP OFF"], ["beach_a", 70.0, "PIPING PLOVER NESTING AREA"], ["beach_mid", 30.0, "PLEASE STAY OFF THE DUNES"]]:
		var sd := _nd(spec[0], spec[1])
		var sp: Vector3 = _xform_on(sd, -(_width_at(sd) * 0.5 + 2.5), 0.0).origin
		_solid_box("SignPost", Vector3(0.25, 2.6, 0.25), Transform3D(Basis.IDENTITY, sp + Vector3(0, 1.3, 0)), post, g)
		_own(_mi("SignBoard", _box(Vector3(4.2, 1.3, 0.15)), _mat(Color(0.9, 0.9, 0.85)), Transform3D(Basis.looking_at(-(_frame(sd)[2] as Vector3), Vector3.UP), sp + Vector3(0, 2.3, 0))), g)
		_label(spec[2], sp + Vector3(0, 2.3, 0) - (_frame(sd)[2] as Vector3) * -0.12, (_frame(sd)[2] as Vector3), 34, Color(0.1, 0.25, 0.15), g)
	# Dune grass on the dunes.
	var grass: Array = []
	var gc: Array = []
	for i in 2600:
		var x := rng.randf_range(DUNES.x, DUNES.z)
		var z := rng.randf_range(DUNES.y, DUNES.w + 4.0)
		if _road_clear(x, z) < 3.0:
			continue
		var gy := _ground_at(x, z)
		var s := rng.randf_range(0.6, 1.3)
		grass.append(Transform3D(Basis.from_scale(Vector3(s, s * rng.randf_range(1.0, 1.8), s)).rotated(Vector3.UP, rng.randf() * TAU), Vector3(x, gy, z)))
		gc.append(Color(0.55, 0.6, 0.3).lerp(Color(0.75, 0.72, 0.45), rng.randf()))
	_scatter("DuneGrass", _tuft(), _blade_mat(), grass, gc, g, false)
	# The main pavilion behind the start, with the boardwalk to the sand.
	var pav := Vector3(-185, 0, -46)
	var wall := _mat(Color(0.93, 0.9, 0.82), 0.85)
	var roof := _mat(Color(0.35, 0.42, 0.5), 0.7)
	_solid_box("Pavilion", Vector3(44, 6, 14), Transform3D(Basis.IDENTITY, _on_ground(pav.x, pav.z, 3.0)), wall, g)
	var pr := PrismMesh.new()
	pr.size = Vector3(48, 5, 18)
	_own(_mi("PavilionRoof", pr, roof, Transform3D(Basis.IDENTITY, _on_ground(pav.x, pav.z, 8.5))), g)
	_solid_cyl("Cupola", 2.2, 4.0, _on_ground(pav.x, pav.z, 12.5), _mat(Color(0.95, 0.95, 0.92)), g)
	_label("WEST BEACH PAVILION", _on_ground(pav.x, pav.z + 7.2, 4.0), Vector3(0, 0, 1), 90, Color(0.2, 0.3, 0.45), g)
	# (The old "HAMMONASSET BEACH / POCKET RACING" lettering by the start is gone: the logo sign does that now.)
	# Umbrellas, towels and beachgoers behind the fence by the pavilion.
	var cols := [Color(0.95, 0.3, 0.25), Color(0.2, 0.55, 0.9), Color(1.0, 0.85, 0.2), Color(0.3, 0.75, 0.45), Color(0.95, 0.95, 0.95)]
	for i in 26:
		var x := rng.randf_range(-230.0, -60.0)
		var z := rng.randf_range(-30.0, -14.0)
		if _road_clear(x, z) < 3.0 or (absf(x - pav.x) < 26.0 and z < -36.0):
			continue
		var gy := _ground_at(x, z)
		var c: Color = cols[i % cols.size()]
		_own(_mi("UmbrellaPole", _cyl(0.06, 2.6, -1.0, 5), _mat(Color(0.9, 0.9, 0.9)), Transform3D(Basis.IDENTITY, Vector3(x, gy + 1.3, z))), g)
		_own(_mi("Umbrella", _cyl(0.05, 0.7, 1.6, 10), _mat(c, 0.7), Transform3D(Basis.IDENTITY, Vector3(x, gy + 2.6, z))), g)
		_own(_mi("Towel", _box(Vector3(1.0, 0.04, 2.0)), _mat(cols[(i + 2) % cols.size()], 0.9), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(x + 1.2, gy + 0.03, z + 0.4))), g)
		if i % 2 == 0:
			_person(Vector3(x + 1.6, gy, z - 0.8), g, i)
	# Lifeguard chairs at the water's edge (beyond the fast line: hug the
	# water and you'll have to steer round them).
	for x in [-100.0, 30.0, 120.0]:
		var zc := 22.0
		var gy := _ground_at(x, zc)
		var white := _mat(Color(0.95, 0.95, 0.92), 0.7)
		_solid_box("LifeguardChair", Vector3(1.6, 3.4, 1.6), Transform3D(Basis.IDENTITY, Vector3(x, gy + 1.7, zc)), white, g)
		_own(_mi("Seat", _box(Vector3(2.0, 0.2, 2.0)), _mat(Color(0.9, 0.2, 0.15)), Transform3D(Basis.IDENTITY, Vector3(x, gy + 3.5, zc))), g)
		_person(Vector3(x, gy + 3.6, zc), g, 70 + int(x), 0.9)
	_gulls(Vector3(-40, 16, 10), 7, g)
	_gulls(Vector3(170, 14, 20), 4, g)
	_audio_zone("DuneHush", Vector3(205, 3, -25), Vector3(40, 12, 50), ["hush"], g)


func _marsh() -> void:
	var g := _group("Marsh")
	var mx0 := MARSH.x - 20.0
	var mx1 := 486.0
	_own(_mi("MarshWater", _plane(Vector2(mx1 - mx0, MARSH.w - MARSH.y + 40.0)), _water_mat(Color(0.32, 0.42, 0.3), Color(0.12, 0.2, 0.15)), Transform3D(Basis.IDENTITY, Vector3((mx0 + mx1) * 0.5, MARSH_Y, (MARSH.y + MARSH.w) * 0.5))), g)
	# The creek out under the boardwalk to the Sound.
	_own(_mi("CreekMouth", _plane(Vector2(70, 40)), _water_mat(Color(0.25, 0.48, 0.45), Color(0.08, 0.25, 0.3)), Transform3D(Basis.IDENTITY, Vector3(505, MARSH_Y - 0.05, -110))), g)
	# Cordgrass: tall, dense, right up to the path edge so it hides the
	# corners.
	var grass: Array = []
	var gc: Array = []
	var tries := 0
	while grass.size() < 7000 and tries < 40000:
		tries += 1
		var x := rng.randf_range(MARSH.x - 10.0, MARSH.z)
		var z := rng.randf_range(MARSH.y - 10.0, MARSH.w + 10.0)
		if _road_clear(x, z) < 1.2 or _creek_dist(x, z) < 4.0:
			continue
		var gy := _ground_at(x, z)
		if gy < -0.2:
			continue
		var s := rng.randf_range(0.7, 1.2)
		grass.append(Transform3D(Basis.from_scale(Vector3(s * 1.3, rng.randf_range(2.0, 3.2), s * 1.3)).rotated(Vector3.UP, rng.randf() * TAU), Vector3(x, gy - 0.1, z)))
		gc.append(Color(0.42, 0.52, 0.22).lerp(Color(0.62, 0.6, 0.32), rng.randf()))
	_scatter("Cordgrass", _tuft(), _blade_mat(), grass, gc, g, false)
	# The plank bridges: low wet rails, algae on the boards (the plank
	# style), and the creek right below. Fall in and you can drive out.
	var rail := _mat(Color(0.35, 0.32, 0.22), 0.95)
	for spec in [["bridge1", 26.0], ["bridge2", 24.0], ["bridge3", 26.0]]:
		var b0 := _nd(spec[0], -2.0)
		var b1 := b0 + float(spec[1])
		for s: float in [-1.0, 1.0]:
			_edge_walls("Rail" + spec[0] + ("L" if s < 0 else "R"), b0, b1, s, 0.45, rail, g, 0.1, 0.2, 0.2)
		var piles: Array = []
		var dd := b0
		while dd < b1:
			for s: float in [-1.0, 1.0]:
				var pp: Vector3 = _xform_on(dd, s * (_width_at(dd) * 0.5 + 0.2), -1.4).origin
				piles.append(Transform3D(Basis.IDENTITY, pp))
			dd += 4.0
		_scatter("Piles" + spec[0], _cyl(0.22, 3.0, -1.0, 6), rail, piles, [], g)
	# Drop into a creek and you're straight back on the trail (a quick
	# recovery, not a long swim).
	var ci := 0
	for cr: Array in CREEKS:
		for i in cr.size() - 1:
			var a: Vector2 = cr[i]
			var b: Vector2 = cr[i + 1]
			var mid := (a + b) * 0.5
			var dir := (b - a)
			_catch("Creek%d" % ci, Vector3(mid.x, -3.25, mid.y), Vector3(7.0, 5.0, dir.length() + 4.0), atan2(dir.x, dir.y), g)
			ci += 1
	_label("SALT MARSH · STAY ON THE TRAIL", _beside("marsh", -8.0, 7.5) + Vector3(0, 2.5, 0), -(_frame(_nd("marsh", -8.0))[1] as Vector3), 60, Color(0.95, 0.95, 0.8), g)
	# An osprey platform on a tall pole: the landmark you see across the reeds.
	var op := Vector3(300, 0, -160)
	_solid_cyl("OspreyPole", 0.35, 14.0, op + Vector3(0, 7.0, 0), rail, g)
	_own(_mi("OspreyNest", _cyl(1.8, 0.8, 1.4, 10), _mat(Color(0.4, 0.3, 0.18)), Transform3D(Basis.IDENTITY, op + Vector3(0, 14.4, 0))), g)
	_gulls(Vector3(320, 20, -150), 3, g)


var _boulder_xf: Array = []
var _boulder_c: Array = []

func _boulder(node_name: String, pos: Vector3, r: float, mat: Material, parent: Node) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.position = pos
	body.set_meta("surface", "concrete")
	# (The look: a rounded granite boulder from the nature kit, drawn with
	# the others as one MultiMesh; this body keeps the collision.)
	_boulder_xf.append(Transform3D(Basis.from_scale(Vector3(r * 2.3, r * 1.9, r * 2.4)).rotated(Vector3.UP, rng.randf() * TAU), pos + Vector3(0, -r * 0.35, 0)))
	var v := rng.randf_range(0.88, 1.08)
	_boulder_c.append(Color(v, v * rng.randf_range(1.0, 1.06), v * 0.96))
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = r * 0.9
	cs.shape = sh
	cs.position = Vector3(0, r * 0.05, 0)
	body.add_child(cs)
	_own(body, parent)


func _granite() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/rock.gdshader")
	m.set_shader_parameter("deep", Color(0.24, 0.23, 0.23))
	m.set_shader_parameter("burnt", Color(0.33, 0.32, 0.31))
	m.set_shader_parameter("bright", Color(0.41, 0.4, 0.38))
	m.set_shader_parameter("gold", Color(0.47, 0.44, 0.41))
	m.set_shader_parameter("layer_size", 3.5)
	return m


func _meigs() -> void:
	var g := _group("MeigsPoint")
	var rock := _granite()
	# Big glacial erratics on the inside of every corner, so the rocks are
	# the corners.
	var d0 := _nd("point_in", -10.0)
	var d1 := _nd("nature", 10.0)
	var d := d0 + 12.0
	var k := 0
	while d < d1:
		var fa: Vector3 = _frame(d - 9.0)[1]
		var fb: Vector3 = _frame(d + 9.0)[1]
		var turn := fa.cross(fb).y
		if absf(turn) > 0.22:
			var side := 1.0 if turn < 0.0 else -1.0
			var r := rng.randf_range(6.5, 9.5)
			var p: Vector3 = _xform_on(d, side * (_width_at(d) * 0.5 + r + 0.8), 0.0).origin   # (clear of the road edge)
			p.y = _ground_at(p.x, p.z)
			if not _box_clear(Transform3D(Basis.IDENTITY, p + Vector3(0, r * 0.5, 0)), Vector3(r * 1.4, r, r * 1.4), 0.3):
				d += 22.0
				continue   # (a tight turn: it would sit on the road coming back)
			_boulder("Erratic%d" % k, p, r, rock, g)
			k += 1
			d += 22.0
		else:
			d += 3.0
	# Smaller boulders crowding both edges: temporary walls, short sightlines.
	d = d0
	while d < d1:
		for s: float in [-1.0, 1.0]:
			if rng.randf() < 0.55:
				var r := rng.randf_range(2.0, 4.5)
				var p: Vector3 = _xform_on(d, s * (_width_at(d) * 0.5 + r * 0.9 + rng.randf_range(0.2, 0.8)), 0.0).origin
				if _road_clear(p.x, p.z) > r * 0.9:
					p.y = _ground_at(p.x, p.z)
					_boulder("Boulder%d" % k, p, r, rock, g)
					k += 1
		d += 7.0
	_rocks(260, 400.0, -110.0, 530.0, 70.0, func(_x, _z, gy): return gy > SEA_Y - 0.8, g, Vector2(0.6, 2.4), Color(0.36, 0.35, 0.34), 2.0)
	# Spray off the rocks at the tip.
	var spray := CPUParticles3D.new()
	spray.amount = 60
	spray.lifetime = 1.6
	spray.mesh = _sphere(0.3, 4)
	spray.direction = Vector3(0, 1, -0.4)
	spray.spread = 35.0
	spray.initial_velocity_min = 4.0
	spray.initial_velocity_max = 8.0
	spray.gravity = Vector3(0, -9.8, 0)
	spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	spray.emission_box_extents = Vector3(18, 0.2, 2)
	spray.material_override = _mat(Color(0.95, 0.97, 1.0, 0.6), 0.3)
	_emitter("Spray", spray, Vector3(475, SEA_Y, 70), g)
	_audio_zone("MeigsEcho", Vector3(470, 4, 0), Vector3(90, 16, 150), ["echo"], g)
	var ml := _label("MEIGS POINT", Vector3(470, 14, 58), -(_frame(_nd("meigs", -40.0))[1] as Vector3), 200, Color(1, 1, 0.92), g)
	ml.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	# The nature center, west of the rocks, with an observation tower.
	var nc := Vector3(395, 0, -52)
	var wall := _mat(Color(0.55, 0.42, 0.3), 0.9)
	_solid_box("NatureCenter", Vector3(16, 6, 24), Transform3D(Basis.IDENTITY, _on_ground(nc.x, nc.z, 3.0)), wall, g)
	var pr := PrismMesh.new()
	pr.size = Vector3(19, 4, 26)
	_own(_mi("NatureRoof", pr, _mat(Color(0.25, 0.35, 0.25)), Transform3D(Basis.IDENTITY, _on_ground(nc.x, nc.z, 8.0))), g)
	_label("MEIGS POINT NATURE CENTER", _on_ground(nc.x + 8.2, nc.z, 4.5), Vector3(1, 0, 0), 70, Color(1, 1, 0.9), g)
	var tw := Vector3(405, 0, -10)
	var tg := _ground_at(tw.x, tw.z)
	for c in [Vector2(-2, -2), Vector2(2, -2), Vector2(-2, 2), Vector2(2, 2)]:
		_solid_cyl("TowerLeg", 0.3, 10.0, Vector3(tw.x + c.x, tg + 5.0, tw.z + c.y), wall, g)
	_own(_mi("TowerDeck", _box(Vector3(6, 0.4, 6)), wall, Transform3D(Basis.IDENTITY, Vector3(tw.x, tg + 10.0, tw.z))), g)
	_own(_mi("TowerRoof", _cyl(0.1, 2.0, 4.5, 4), _mat(Color(0.25, 0.35, 0.25)), Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(tw.x, tg + 12.5, tw.z))), g)
	for i in 4:
		_person(Vector3(tw.x - 1.5 + i, tg + 10.2, tw.z + 1.5), g, 90 + i, 0.8)
	for i in 6:
		var p := _on_ground(nc.x - 14.0 + (i % 3) * 5.0, nc.z + 18.0 + (i / 3) * 5.0)
		_solid_box("Picnic", Vector3(1.6, 0.8, 3.0), Transform3D(Basis.IDENTITY, p + Vector3(0, 0.4, 0)), _mat(Color(0.55, 0.4, 0.25)), g)
	_label("WILDLIFE VIEWING", Vector3(tw.x, tg + 14.0, tw.z), Vector3(1, 0, 0), 60, Color(1, 1, 0.9), g)


func _boardwalk() -> void:
	var g := _group("Boardwalk")
	var wood := _mat(Color(0.5, 0.38, 0.26), 0.9)
	# Wooden rails, open where the lower route drops off and climbs back.
	var a := _nd("boardwalk_in", -2.0)
	var b := _nd("campground", -6.0)
	var s0 := _nd("split", -8.0)
	var s1 := _nd("split", 16.0)
	var r0 := _nd("rejoin", -18.0)
	var r1 := _nd("rejoin", 6.0)
	_edge_walls("RailL", a, b, -1.0, 0.8, wood, g, 0.1, 0.22, 0.25)
	_edge_walls("RailR1", a, s0, 1.0, 0.8, wood, g, 0.1, 0.22, 0.25)
	_edge_walls("RailR2", s1, r0, 1.0, 0.8, wood, g, 0.1, 0.22, 0.25)
	_edge_walls("RailR3", r1, b, 1.0, 0.8, wood, g, 0.1, 0.22, 0.25)
	# Fall off the boardwalk and you're put back on it.
	_edge_catch("FallL", a + 10.0, b - 12.0, -1.0, g, 8.0, 1.8, 6.0)
	_edge_catch("FallR1", a + 10.0, s0, 1.0, g, 8.0, 1.8, 6.0)
	_edge_catch("FallR2", s1 + 15.0, r0 - 15.0, 1.0, g, 8.0, 1.8, 6.0)
	_edge_catch("FallR3", r1, b - 12.0, 1.0, g, 8.0, 1.8, 6.0)
	# And in the gaps where the lower route leaves and rejoins.
	for c: Vector3 in [Vector3(490.5, -1.4, -140), Vector3(490, -1.4, -278)]:
		var gy := _ground_at(c.x, c.z)
		_catch("FallGap", Vector3(c.x, gy - 1.4, c.z), Vector3(13, 5.0, 20), 0.0, g)
	var piles: Array = []
	var d := a
	while d < b:
		for s: float in [-1.0, 1.0]:
			var p: Vector3 = _xform_on(d, s * (_width_at(d) * 0.5 - 0.3), 0.0).origin
			var gy := _ground_at(p.x, p.z)
			var h := p.y - gy
			if h > 0.6:
				piles.append(Transform3D(Basis.from_scale(Vector3(1, h + 1.0, 1)), Vector3(p.x, gy + h * 0.5 - 0.5, p.z)))
		d += 5.0
	_scatter("Pilings", _cyl(0.25, 1.0, -1.0, 6), wood, piles, [], g)
	# Loose boards: a light shake here and there.
	for spec in [["boardwalk", 14.0], ["upper_far", -10.0], ["boardwalk_end", -4.0]]:
		_rumble("LooseBoards", _xform_on(_nd(spec[0], spec[1])), Vector3(9, 2, 8), g, 0.7)
	# The lower route's ramps and sand.
	var lp: Path3D = lower.path
	var ll: float = lower.len
	var lpiles: Array = []
	d = 0.0
	while d < ll:
		var f := _frame_on(lp.curve, d)
		for s: float in [-1.0, 1.0]:
			var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * s * 3.0
			var gy := _ground_at(p.x, p.z)
			if p.y - gy > 0.8:
				lpiles.append(Transform3D(Basis.from_scale(Vector3(1, p.y - gy + 1.0, 1)), Vector3(p.x, (p.y + gy) * 0.5 - 0.5, p.z)))
		d += 5.0
	_scatter("LowerPilings", _cyl(0.25, 1.0, -1.0, 6), wood, lpiles, [], g)
	var f0 := _frame_on(lp.curve, 4.0)
	_label("BEACH ↘", (f0[0] as Vector3) + Vector3(0, 3.2, 0), -(f0[1] as Vector3), 60, Color(1, 0.95, 0.6), g)
	# Bathers and a lifeguard on the east beach (well clear of the line).
	for i in 6:
		var p := Vector3(rng.randf_range(518.0, 524.0), 0, rng.randf_range(-250.0, -170.0))
		_person(_on_ground(p.x, p.z), g, 110 + i)
	_gulls(Vector3(500, 14, -200), 4, g)
	_label("EAST BEACH", Vector3(470, 10, -205), Vector3(1, 0, 0), 120, Color(1, 1, 0.92), g)


func _campground() -> void:
	var g := _group("Campground")
	var tent_cols := [Color(0.9, 0.35, 0.2), Color(0.2, 0.5, 0.85), Color(0.3, 0.7, 0.35), Color(0.95, 0.8, 0.2), Color(0.6, 0.35, 0.75)]
	var d0 := _nd("campground", 4.0)
	var d1 := _nd("camp_exit", -4.0)
	var d := d0
	var k := 0
	while d < d1:
		var f := _frame(d)
		var right: Vector3 = f[2]
		var fwd: Vector3 = f[1]
		for s: float in [-1.0, 1.0]:
			var hw := _width_at(d) * 0.5
			var site: Vector3 = (f[0] as Vector3) + right * s * (hw + 11.0)
			if _road_clear(site.x, site.z) < 9.0:
				continue
			site = _on_ground(site.x, site.z)
			var yaw := atan2(right.x * s, right.z * s)
			var kind := k % 3
			if kind == 0:
				var pr := PrismMesh.new()
				pr.size = Vector3(3.2, 2.2, 3.6)
				_own(_mi("Tent%d" % k, pr, _mat(tent_cols[k % tent_cols.size()], 0.8), Transform3D(Basis(Vector3.UP, yaw), site + Vector3(0, 1.1, 0))), g)
			elif kind == 1:
				var along := Basis.looking_at(Vector3(fwd.x, 0, fwd.z).normalized(), Vector3.UP)
				_solid_box("RV%d" % k, Vector3(3.0, 3.2, 8.0), Transform3D(along, site + Vector3(0, 1.8, 0)), _mat(Color(0.95, 0.94, 0.9), 0.6), g)
				_own(_mi("RVStripe", _box(Vector3(3.05, 0.4, 8.05)), _mat(tent_cols[k % tent_cols.size()]), Transform3D(along, site + Vector3(0, 1.6, 0))), g)
			else:
				var pr := PrismMesh.new()
				pr.size = Vector3(4.5, 2.6, 4.0)
				_own(_mi("BigTent%d" % k, pr, _mat(tent_cols[(k + 2) % tent_cols.size()], 0.8), Transform3D(Basis(Vector3.UP, yaw), site + Vector3(0, 1.3, 0))), g)
				# A clothesline between two poles.
				var c0 := site + fwd * 3.5 - right * s * 2.0
				_own(_mi("Line", _cyl(0.03, 5.0, -1.0, 4), _mat(Color(0.9, 0.9, 0.9)), Transform3D(Basis.looking_at(fwd, Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5), c0 + Vector3(0, 1.8, 0))), g)
				for j in 3:
					_own(_mi("Washing", _box(Vector3(0.6, 0.8, 0.05)), _mat(tent_cols[(k + j) % tent_cols.size()]), Transform3D(Basis.looking_at(right, Vector3.UP), c0 + Vector3(0, 1.4, 0) + fwd * (j - 1) * 1.4)), g)
			# Fire ring and a table at every site.
			var ring := site + fwd * -3.0 - right * s * 3.0
			_own(_mi("FireRing", _cyl(0.8, 0.35, 0.8, 10), _mat(Color(0.25, 0.24, 0.23)), Transform3D(Basis.IDENTITY, _on_ground(ring.x, ring.z, 0.17))), g)
			_solid_box("Table", Vector3(1.6, 0.8, 2.8), Transform3D(Basis(Vector3.UP, yaw), _on_ground(site.x, site.z, 0.4) + fwd * 3.0), _mat(Color(0.55, 0.4, 0.25)), g)
			# Light stuff right at the road edge: coolers, chairs, a grill.
			if k % 2 == 0:
				var edge: Vector3 = (f[0] as Vector3) + right * s * (hw + rng.randf_range(1.0, 2.5)) + fwd * rng.randf_range(-3.0, 3.0)
				_prop("box", _on_ground(edge.x, edge.z), Vector3(0.9, 0.6, 0.6), [Color(0.2, 0.45, 0.85), Color(0.9, 0.2, 0.2), Color(1, 1, 1)][k % 3], g)
			if k % 3 == 1:
				var edge2: Vector3 = (f[0] as Vector3) + right * s * (hw + rng.randf_range(1.2, 2.6)) + fwd * 4.0
				_prop("box", _on_ground(edge2.x, edge2.z), Vector3(0.7, 1.0, 0.7), Color(0.15, 0.5, 0.3), g, yaw)
			if k % 4 == 3:
				var edge3: Vector3 = (f[0] as Vector3) + right * s * (hw + 1.8) - fwd * 5.0
				_prop("can", _on_ground(edge3.x, edge3.z), Vector3(0.7, 1.0, 0.7), Color(0.1, 0.1, 0.1), g)
			if k % 3 == 0:
				_person(site + fwd * 2.0 + right * s * -2.0, g, 130 + k)
			k += 1
		d += 15.0
	_label("HAMMONASSET CAMPGROUND", _beside("campground", 6.0, 9.0) + Vector3(0, 4.5, 0), -(_frame(_nd("campground", 6.0))[1] as Vector3), 90, Color(0.95, 0.9, 0.7), g)
	_solid_box("CampSign", Vector3(6, 2.4, 0.4), Transform3D(Basis.looking_at(-(_frame(_nd("campground", 6.0))[1] as Vector3), Vector3.UP), _beside("campground", 6.0, 9.0) + Vector3(0, 3.0, 0)), _mat(Color(0.35, 0.25, 0.15)), g)
	_trees(260, 230.0, -440.0, 480.0, -340.0, func(_x, _z, gy): return gy > 0.0, g, Color(0.15, 0.32, 0.12), Color(0.25, 0.42, 0.15), 10.0, Vector2(8.0, 13.0), true)
	_emitter("CampSmoke", _smoke(), _beside("camp_mid", 0.0, -12.0), g)


func _smoke() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 24
	p.lifetime = 5.0
	p.mesh = _sphere(0.6, 5)
	p.direction = Vector3(0.2, 1, 0)
	p.spread = 12.0
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 1.8
	p.gravity = Vector3(0.3, 0.2, 0)
	p.scale_amount_min = 0.8
	p.scale_amount_max = 2.0
	p.material_override = _mat(Color(0.8, 0.8, 0.8, 0.35), 1.0)
	return p


func _route1() -> void:
	var g := _group("Route1")
	# Lots in front of the businesses (north side, on the right heading west).
	var lot := _mat(Color(0.2, 0.2, 0.22), 0.9)
	# The clam shack: a giant red lobster on the roof.
	var cs := _beside("clam_shack", 0.0, 34.0)
	cs.y = _ground_at(cs.x, cs.z)
	var face := -(_frame(_nd("clam_shack"))[2] as Vector3)   # toward the road
	var basis := Basis.looking_at(-face, Vector3.UP)
	_own(_mi("ClamLot", _plane(Vector2(40, 14)), lot, Transform3D(basis, cs + face * 13.0 + Vector3(0, 0.03, 0))), g)
	_solid_box("ClamShack", Vector3(22, 6, 12), Transform3D(basis, cs + Vector3(0, 3, 0)), _mat(Color(0.95, 0.93, 0.85)), g)
	_own(_mi("ClamAwning", _box(Vector3(22, 0.3, 3.5)), _mat(Color(0.2, 0.45, 0.75)), Transform3D(basis, cs + Vector3(0, 4.5, 0) + face * 7.2)), g)
	var red := _mat(Color(0.85, 0.15, 0.08), 0.5)
	var top := cs + Vector3(0, 7.5, 0)
	_own(_mi("LobsterBody", _sphere(1.0, 12), red, Transform3D(basis.scaled(Vector3(2.2, 1.4, 4.0)), top)), g)
	_own(_mi("LobsterTail", _sphere(1.0, 10), red, Transform3D(basis.scaled(Vector3(1.6, 0.9, 2.2)), top - basis.z * 5.0)), g)
	for s: float in [-1.0, 1.0]:
		_own(_mi("Arm", _cyl(0.35, 4.0, -1.0, 6), red, Transform3D(Basis(Vector3.UP, s * 0.5) * basis * Basis(Vector3.RIGHT, PI * 0.5), top + basis.z * 4.0 + basis.x * s * 2.2)), g)
		_own(_mi("Claw", _sphere(1.0, 10), red, Transform3D(basis.scaled(Vector3(1.0, 0.8, 2.0)), top + basis.z * 7.0 + basis.x * s * 3.5 + Vector3(0, 0.8, 0))), g)
	_label("CLAM SHACK", cs + Vector3(0, 13.0, 0), face, 200, Color(1, 0.95, 0.85), g)
	_label("LOBSTER ROLLS · CLAMS · CHOWDER", cs + Vector3(0, 5.2, 0) + face * 6.2, face, 70, Color(0.15, 0.25, 0.5), g)
	for i in 7:
		_person(cs + face * 8.5 + basis.x * (i - 3) * 1.4, g, 150 + i)
	for i in 4:
		var t := cs + face * 15.0 + basis.x * (i * 6.0 - 9.0) + Vector3(0, 0.4, 0)
		_solid_box("PicnicTable", Vector3(1.6, 0.8, 3.0), Transform3D(basis, t), _mat(Color(0.2, 0.5, 0.3)), g)
	# The ice-cream stand: a giant cone you can read from a mile away.
	var ic := _beside("ice_cream", 0.0, 28.0)
	ic.y = _ground_at(ic.x, ic.z)
	var face2 := -(_frame(_nd("ice_cream"))[2] as Vector3)
	var b2 := Basis.looking_at(-face2, Vector3.UP)
	_own(_mi("IceLot", _plane(Vector2(34, 12)), lot, Transform3D(b2, ic + face2 * 11.0 + Vector3(0, 0.03, 0))), g)
	_solid_box("IceCreamStand", Vector3(10, 4.5, 8), Transform3D(b2, ic + Vector3(0, 2.25, 0)), _mat(Color(1.0, 0.85, 0.9)), g)
	_own(_mi("Cone", _cyl(3.0, 9.0, 0.2, 16), _mat(Color(0.85, 0.62, 0.32)), Transform3D(Basis(Vector3.RIGHT, PI), ic + Vector3(0, 9.6, 0))), g)
	_own(_mi("Scoop1", _sphere(3.4, 14), _mat(Color(1.0, 0.7, 0.8), 0.6), Transform3D(Basis.IDENTITY, ic + Vector3(0, 15.2, 0))), g)
	_own(_mi("Scoop2", _sphere(2.8, 14), _mat(Color(0.98, 0.96, 0.88), 0.6), Transform3D(Basis.IDENTITY, ic + Vector3(0, 19.4, 0))), g)
	_own(_mi("Cherry", _sphere(0.8, 10), _mat(Color(0.85, 0.05, 0.1), 0.3), Transform3D(Basis.IDENTITY, ic + Vector3(0, 22.4, 0))), g)
	_label("ICE CREAM", ic + Vector3(0, 6.0, 0) + face2 * 4.2, face2, 130, Color(0.55, 0.15, 0.35), g)
	for i in 9:
		_person(ic + face2 * 6.0 + b2.x * (i - 4) * 1.3 + face2 * (0.4 if i % 2 == 0 else 0.0), g, 170 + i)
	# Parked cars and a delivery van along the lots; bushes and poles.
	var car_cols := [Color(0.75, 0.1, 0.1), Color(0.15, 0.3, 0.6), Color(0.85, 0.85, 0.85), Color(0.1, 0.1, 0.12), Color(0.9, 0.75, 0.2)]
	for i in 6:
		var p := cs + face * 17.0 + basis.x * (i * 4.5 - 11.0)
		# (Oct 24: Rgsdev's models over the old solid boxes.)
		_solid_box("ParkedCar", Vector3(2.2, 1.6, 4.4), Transform3D(basis, p + Vector3(0, 0.8, 0)), null, g).get_node("Mesh").free()
		_rgs_car("ParkedCar", p, 0.0, i, Vector3(2.2, 1.7, 4.4), car_cols[i % 5], g, false, "", "", basis.orthonormalized())
	# (Nov 27: a real box truck, not a white box: Rauel "What is that supposed to be?")
	_vehicle("DeliveryVan", "boxtruck", Vector3(2.8, 3.4, 7.0), Transform3D(b2, ic + face2 * 3.0 + b2.x * 11.0 + Vector3(0, 1.7, 0)), Color(0.95, 0.95, 0.95), g)
	_label("FRESH SEAFOOD", ic + face2 * 3.0 + b2.x * 11.0 + Vector3(0, 2.0, 0) + b2.x * 1.45, b2.x, 50, Color(0.1, 0.35, 0.6), g)
	# Telephone poles down both sides of Route 1.
	var d := _nd("route1", -10.0)
	var poles: Array = []
	while d < _nd("entrance", -20.0):
		for s: float in [-1.0, 1.0]:
			var p: Vector3 = _xform_on(d, s * (_width_at(d) * 0.5 + 3.0), 0.0).origin
			if _road_clear(p.x, p.z) > 2.0:
				poles.append(Transform3D(Basis.IDENTITY, _on_ground(p.x, p.z, 5.0)))
		d += 40.0
	_scatter("Poles", _cyl(0.2, 10.0, -1.0, 6), _mat(Color(0.35, 0.27, 0.2)), poles, [], g)
	# Other shops along the strip.
	var shops := [["clam_shack", -60.0, "MINI GOLF", Color(0.3, 0.75, 0.4)], ["ice_cream", -55.0, "BEACH SUPPLY", Color(0.95, 0.6, 0.2)], ["route1_w", 20.0, "SHORE MOTEL", Color(0.4, 0.6, 0.85)], ["route1", -15.0, "PIZZA", Color(0.9, 0.3, 0.2)]]
	for spec in shops:
		var sd := _nd(spec[0], spec[1])
		var p := _beside(spec[0], spec[1], 30.0)
		var fc := -(_frame(sd)[2] as Vector3)
		_house(_on_ground(p.x, p.z), atan2(fc.x, fc.z), Vector3(16, 6, 10), spec[3], Color(0.3, 0.3, 0.32), g, k_shop(spec[2]))
		_label(spec[2], _on_ground(p.x, p.z, 8.5) + fc * 5.5, fc, 110, Color(1, 1, 0.95), g)
	# South side: the park's edge, trees and a split-rail fence.
	_trees(320, -260.0, -430.0, 230.0, -300.0, func(_x, _z, gy): return gy > 0.0, g, Color(0.18, 0.36, 0.13), Color(0.3, 0.48, 0.16), 9.0)
	_trees(200, -260.0, -540.0, 240.0, -480.0, func(_x, _z, gy): return gy > 0.0, g, Color(0.18, 0.36, 0.13), Color(0.3, 0.48, 0.16), 26.0)


func k_shop(s: String) -> int:
	return s.length()


func _entrance() -> void:
	var g := _group("Entrance")
	var stone := _mat(Color(0.6, 0.58, 0.54), 0.95)
	var gd := _nd("entrance", 30.0)
	var f := _frame(gd)
	var right: Vector3 = f[2]
	var hw := _width_at(gd) * 0.5
	for s: float in [-1.0, 1.0]:
		_solid_box("GatePillar", Vector3(2.2, 7.0, 2.2), Transform3D(Basis.IDENTITY, (f[0] as Vector3) + right * s * (hw + 2.5) + Vector3(0, 3.5, 0)), stone, g)
	_own(_mi("GateBeam", _box(Vector3(hw * 2.0 + 7.0, 1.8, 0.6)), _mat(Color(0.25, 0.4, 0.3)), Transform3D(Basis.looking_at(f[1], Vector3.UP), (f[0] as Vector3) + Vector3(0, 8.0, 0))), g)
	_label("HAMMONASSET BEACH STATE PARK", (f[0] as Vector3) + Vector3(0, 8.0, 0) - (f[1] as Vector3) * 0.35, -(f[1] as Vector3), 110, Color(1, 0.95, 0.75), g)
	# Toll booths off to the side.
	for i in 3:
		var p: Vector3 = _xform_on(gd + 22.0, -(hw + 6.0 + i * 5.0), 0.0).origin
		_solid_box("Booth", Vector3(3, 3.2, 4), Transform3D(Basis.IDENTITY, _on_ground(p.x, p.z, 1.6)), _mat(Color(0.85, 0.82, 0.75)), g)
	# Lamp posts and an avenue of trees down the long straight.
	var d := _nd("entrance", 40.0)
	var lamps: Array = []
	while d < _nd("pavilion", -10.0):
		for s: float in [-1.0, 1.0]:
			lamps.append(Transform3D(Basis.IDENTITY, _on_ground(_xform_on(d, s * (_width_at(d) * 0.5 + 2.0)).origin.x, _xform_on(d, s * (_width_at(d) * 0.5 + 2.0)).origin.z, 3.5)))
		d += 30.0
	_scatter("Lamps", _cyl(0.15, 7.0, -1.0, 6), _mat(Color(0.3, 0.32, 0.3)), lamps, [], g)
	_trees(260, -390.0, -420.0, -170.0, -70.0, func(_x, _z, gy): return gy > 0.0, g, Color(0.18, 0.36, 0.13), Color(0.3, 0.48, 0.16), 9.0)
	_label("WEST BEACH ↓", _beside("pavilion", -40.0, 13.0) + Vector3(0, 4.0, 0), -(_frame(_nd("pavilion", -40.0))[1] as Vector3), 80, Color(1, 1, 0.9), g)


func _scenery() -> void:
	var g := _group("Scenery")
	# Trees on the higher ground between the marsh, the campground and Route 1.
	_trees(500, -60.0, -330.0, 210.0, -80.0, func(x, z, gy): return gy > 0.3 and not _in_rect(x, z, DUNES, 6.0), g, Color(0.18, 0.36, 0.13), Color(0.3, 0.48, 0.16), 10.0)
	_trees(140, 420.0, -340.0, 520.0, -250.0, func(x, _z, gy): return gy > 0.3 and x < 470.0, g, Color(0.18, 0.36, 0.13), Color(0.3, 0.48, 0.16), 8.0)
	# Sailboats out on the Sound.
	for i in 9:
		var p := Vector3(rng.randf_range(-300.0, 700.0), SEA_Y, rng.randf_range(90.0, 400.0))
		if i % 3 == 0:
			p = Vector3(rng.randf_range(600.0, 900.0), SEA_Y, rng.randf_range(-400.0, 0.0))
		var hull := _mat(Color(0.95, 0.95, 0.95), 0.5)
		_own(_mi("Hull", _box(Vector3(1.6, 0.8, 5.0)), hull, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p + Vector3(0, 0.3, 0))), g)
		var pr := PrismMesh.new()
		pr.size = Vector3(0.1, 6.0, 3.4)
		_own(_mi("Sail", pr, _mat(Color(1, 1, 0.97), 0.6), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p + Vector3(0, 3.6, 0))), g)


## A clump of grass blades, 1 unit tall, standing on its origin.
func _tuft() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7:
		var a := TAU * float(i) / 7.0 + 0.4 * sin(i * 3.1)
		var lean := Vector3(cos(a), 0, sin(a)) * (0.2 + 0.15 * float(i % 3))
		var side := Vector3(-sin(a), 0, cos(a)) * 0.09
		var base := Vector3(cos(a), 0, sin(a)) * 0.12
		var tip := base + lean + Vector3(0, 0.75 + 0.25 * float((i * 5) % 4) / 3.0, 0)
		st.set_normal(Vector3(cos(a), 0.4, sin(a)).normalized())
		st.add_vertex(base - side)
		st.add_vertex(base + side)
		st.add_vertex(tip)
	return st.commit()


func _blade_mat() -> StandardMaterial3D:
	var m := _vertex_color_mat(0.9)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _plane(size: Vector2) -> PlaneMesh:
	var q := PlaneMesh.new()
	q.size = size
	return q


# ================================================================ the concept look
# Rauel's level concept (Oct 8, design/concepts/hammonasset_beach.jpg):
# golden afternoon, warm sand, rope-and-post fences, the boardwalk's edges
# in red and white, big rounded granite boulders, a lighthouse island out
# on the Sound.
func _concept() -> void:
	var g := _group("Concept")
	# The boulders (collision bodies made in _boulder), drawn with rock_meshes.
	_kit_scatter("Granite", KIT_ROCKS, _boulder_xf, _boulder_c, g, 1.0)
	_rope_fence(g)
	_lighthouse_island(g)


## A low-poly granite boulder: a lumpy, flat-shaded icosphere, 1 m wide,
## sitting on y = 0, grey with speckles and moss where it faces the sky.
func _boulder_mesh(seed_n: int) -> ArrayMesh:
	var t := (1.0 + sqrt(5.0)) * 0.5
	var verts: Array[Vector3] = [Vector3(-1, t, 0), Vector3(1, t, 0), Vector3(-1, -t, 0), Vector3(1, -t, 0),
		Vector3(0, -1, t), Vector3(0, 1, t), Vector3(0, -1, -t), Vector3(0, 1, -t),
		Vector3(t, 0, -1), Vector3(t, 0, 1), Vector3(-t, 0, -1), Vector3(-t, 0, 1)]
	var faces: Array = [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8],
		[3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
	for i in verts.size():
		verts[i] = verts[i].normalized()
	for _s in 2:
		var mid := {}
		var nf: Array = []
		for f: Array in faces:
			var m: Array[int] = []
			for e in 3:
				var a: int = f[e]
				var b: int = f[(e + 1) % 3]
				var key := Vector2i(mini(a, b), maxi(a, b))
				if not mid.has(key):
					verts.append(((verts[a] + verts[b]) * 0.5).normalized())
					mid[key] = verts.size() - 1
				m.append(mid[key])
			nf.append_array([[f[0], m[0], m[2]], [f[1], m[1], m[0]], [f[2], m[2], m[1]], [m[0], m[1], m[2]]])
		faces = nf
	var nz := FastNoiseLite.new()
	nz.seed = seed_n
	nz.frequency = 0.9
	var r2 := RandomNumberGenerator.new()
	r2.seed = seed_n
	var squash := Vector3(r2.randf_range(0.9, 1.1), r2.randf_range(0.62, 0.8), r2.randf_range(0.85, 1.05))
	for i in verts.size():
		var p := verts[i]
		var k := 1.0 + 0.22 * nz.get_noise_3dv(p * 1.6) + 0.07 * nz.get_noise_3dv(p * 4.5 + Vector3(9, 9, 9))
		p = p * k * squash
		p.y = maxf(p.y, -0.35)   # (a flat bottom, sunk into the ground)
		verts[i] = p
	# Fit: 1 m wide, bottom at 0.
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for p in verts:
		lo = lo.min(p)
		hi = hi.max(p)
	var k2 := 1.0 / maxf(hi.x - lo.x, hi.z - lo.z)
	var c := Vector3((lo.x + hi.x) * 0.5, lo.y, (lo.z + hi.z) * 0.5)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var grey := Color(0.46, 0.45, 0.43)
	var moss := Color(0.36, 0.45, 0.2)
	for f: Array in faces:
		var a: Vector3 = (verts[f[0]] - c) * k2
		var b: Vector3 = (verts[f[1]] - c) * k2
		var d: Vector3 = (verts[f[2]] - c) * k2
		var n := (d - a).cross(b - a).normalized()
		if n.dot(a + b + d - Vector3(0, 0.3, 0) * 3.0) < 0.0:
			n = -n
		var col := grey.darkened(r2.randf_range(-0.08, 0.16))
		var up := n.y + 0.25 * nz.get_noise_3dv((a + b + d) * 3.0)
		if up > 0.7:
			col = col.lerp(moss.darkened(r2.randf_range(0.0, 0.2)), clampf((up - 0.7) * 3.5, 0.0, 0.8))
		st.set_color(col)
		st.set_normal(n)
		# (Godot's front faces wind clockwise: (v2 - v0) x (v1 - v0) points out.)
		for v: Vector3 in [a, b, d] if (d - a).cross(b - a).dot(n) > 0.0 else [a, d, b]:
			st.add_vertex(v)
	var out := st.commit()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	mat.metallic_specular = 0.12
	out.surface_set_material(0, mat)
	return out


## The dune fence: chunky posts with two ropes (the old slat wall keeps
## its collision but isn't drawn).
func _rope_fence(g0: Node) -> void:
	var g := _group("RopeFence", g0)
	var beach := _root.get_node_or_null("Beach")
	if beach:
		var wall := beach.get_node_or_null("DuneFence")
		if wall:
			for m in wall.find_children("*", "MeshInstance3D", true, false):
				(m as MeshInstance3D).visible = false
		var old := beach.get_node_or_null("FencePosts")
		if old:
			(old as GeometryInstance3D).visible = false
	var posts: Array = []
	var ropes: Array = []
	var d := _nd("start", -40.0)
	var d1 := _nd("beach_end", 10.0)
	var prev := Vector3.INF
	while d < d1:
		var p: Vector3 = _xform_on(d, -(_width_at(d) * 0.5 + 1.1), 0.0).origin
		p.y = _ground_at(p.x, p.z)
		posts.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.1, 0.1)), p + Vector3(0, 0.75, 0)))
		if prev != Vector3.INF:
			for h in [0.75, 1.3]:
				var a: Vector3 = prev + Vector3(0, h, 0)
				var b: Vector3 = p + Vector3(0, h, 0)
				var mid := (a + b) * 0.5 - Vector3(0, 0.12, 0)
				var dir := b - a
				if dir.length() > 0.1:
					ropes.append(Transform3D(Basis(Quaternion(Vector3.UP, dir.normalized())) * Basis.from_scale(Vector3(1.0, dir.length(), 1.0)), mid))
		prev = p
		d += 4.0
	_scatter("RopePosts", _box(Vector3(0.32, 1.5, 0.32)), _mat(Color(0.48, 0.34, 0.22), 0.9), posts, [], g)
	_scatter("Ropes", _cyl(0.05, 1.0, -1.0, 5), _mat(Color(0.78, 0.68, 0.48), 0.9), ropes, [], g, false)


## A small rocky island with a lighthouse, far out on the Sound.
func _lighthouse_island(g0: Node) -> void:
	var g := _group("LighthouseIsland", g0)
	var c := Vector3(360, SEA_Y, 760)
	_own(_mi("Island", _sphere(1.0, 20), _mat(Color(0.36, 0.46, 0.25), 0.95), Transform3D(Basis.from_scale(Vector3(90, 9, 50)), c)), g)
	var lh := c + Vector3(30, 7.5, 0)
	_own(_mi("Tower", _cyl(2.6, 18.0, 1.9, 16), _mat(Color(0.97, 0.97, 0.95), 0.55), Transform3D(Basis.IDENTITY, lh + Vector3(0, 9.0, 0))), g)
	_own(_mi("Lantern", _cyl(1.6, 2.4, -1.0, 12), _mat(Color(1.0, 0.92, 0.65), 0.2, 0.0, 3.0), Transform3D(Basis.IDENTITY, lh + Vector3(0, 19.2, 0))), g)
	_own(_mi("Cap", _cyl(0.2, 1.8, 2.0, 12), _mat(Color(0.7, 0.15, 0.12), 0.6), Transform3D(Basis.IDENTITY, lh + Vector3(0, 21.3, 0))), g)
	var pines: Array = []
	for i in 30:
		var a := rng.randf() * TAU
		var rr := sqrt(rng.randf()) * 0.75
		var p := c + Vector3(cos(a) * rr * 90.0, 0, sin(a) * rr * 50.0)
		var top := sqrt(maxf(1.0 - rr * rr, 0.0)) * 9.0
		var h := rng.randf_range(8.0, 15.0)
		pines.append(Transform3D(Basis.from_scale(Vector3(0.6, 1.0, 0.6) * h), Vector3(p.x, c.y + top - 0.6, p.z)))
	_kit_scatter("IslandPines", KIT_PINES.slice(0, 3), pines, [], g, 1.0, true)
