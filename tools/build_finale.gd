extends "res://tools/concept_kit.gd"
## Track: the Finale (Rauel, Nov 10; project doc claude/finale-level-plan.md).
## One on one against Ernesto in Doctrine, his real, full-size car (Finale.
## SCALE times an RC car), point to point. The whole road, in order:
##   A. Connecticut country road (loosely CT Route 89): dawn mist, stone
##      walls, autumn maples, farms, a village green, a covered bridge.
##   B. down into a fire-and-brimstone realm        (part 2)
##   C. back onto normal land, a stretch of coast   (part 2)
##   D. the ocean depths, in a glass tube           (part 2)
##   E. dry land again: the beach meadow             (part 3)
##   F. up into the sky, the Earth far below        (part 3)
##   G. down a spiral to the finish at El Viento Estate (part 3)
## Part 1: section A. Part 2 (Nov 10): the road dives off the end of the
## country road into a cavern of lava and brimstone, climbs back out to a
## stretch of coast with a lighthouse, then runs under the sea in a glass
## tube and comes up on a beach. Part 3 (Nov 10): along the beach meadow,
## then a long climb up through the clouds, high above a round Earth (Rauel's
## picture: centred on the North Pole, its white rim running out almost
## forever; earth_map.jpg, made by tools/make_earth_map.py from public-domain
## land data), and a spiral back down through the clouds to the finish at
## El Viento Estate. The road is wide (W) so Doctrine fits; the
## RC car's way ahead is the farm-track short cut, boost pads and items.
## Run: godot --headless --path . --script res://tools/build_finale.gd

const W := 26.0               # the road (Doctrine is 3.2 m wide, 8.4 m long)
const WALL_OFF := 5.5         # stone walls: this far past the road's edge
const STREAM_Z := 935.0       # the covered bridge's stream (runs along x)
const VILLAGE := Vector2(-40, 720)
## B: the fire realm, a cavern under the ground (x, z, w, h), its lava
## lake's level and the rock ceiling's underside.
const CAVERN := Rect2(300, 2040, 600, 520)
const LAVA_Y := -150.0
const ROOF_Y := -26.0
## D: the sea (east of the coast, south of the far beach), its seabed.
const SEA := Rect2(1330, 1980, 760, 590)
const SEABED_Y := -62.0
## F: the cloud layer, the sky above it (where Connecticut gives way to the
## Earth far below), and the Earth's height under the sky.
const CLOUD_Y := Vector2(150, 290)
const EARTH_Y := -1500.0
const EARTH_R := 3800.0
## G: the spiral down to the estate (centre x, z; radius; top and bottom).
const HELIX := Vector2(1170, 2450)
const HELIX_R := 120.0
const HELIX_TOP := 600.0
const HELIX_BOTTOM := 22.0
const ESTATE := Vector2(1130, 2790)
## Farms: [house spot, barn spot, yaw] (x, z).
const FARMS := [
	[Vector2(150, 200), Vector2(185, 250), 0.6],
	[Vector2(-200, 520), Vector2(-240, 470), 2.2],
	[Vector2(300, 1250), Vector2(260, 1300), -0.4],
	[Vector2(-170, 1760), Vector2(-210, 1820), 1.4],
]
var _stone: StandardMaterial3D
var _wood_red: StandardMaterial3D
var _white: StandardMaterial3D


func _configure() -> void:
	OUT = "res://scenes/tracks/finale.tscn"
	TRACK_ID = "finale"
	TRACK_NAME = "The Finale"
	MUSIC = "finale"
	LAPS = 0                      # point to point: the last checkpoint is the finish
	KILL_HEIGHT = -260.0         # (the fire realm is 150 down: lava and the sea have catch zones)
	GRID_X0 = -380.0
	GRID_Z0 = -200.0
	GRID_X1 = 2080.0
	GRID_Z1 = 2900.0
	CELL = 8.0
	TERRAIN_SURFACE = "grass"
	TERRAIN_PARAMS = {"volcano": Vector2(9999, 9999), "lake": Vector3(9999, 9999, 1), "gravel_zone": Vector4(0, 0, 0, 0),
		"grass_a": Color(0.36, 0.5, 0.2), "grass_b": Color(0.48, 0.5, 0.22)}
	# Dawn (the opening cutscene): low warm sun, mist in the hollows.
	SKY = {"top": Color(0.36, 0.5, 0.78), "horizon": Color(1.0, 0.78, 0.6), "ground": Color(0.3, 0.3, 0.24), "saturation": 1.05}
	# (Nov 11, Rauel: he couldn't see the sun) The dawn sun sits ahead of
	# the start, low and to the left, where you're looking.
	SUN = {"color": Color(1.0, 0.78, 0.55), "energy": 1.1, "rot": Vector3(-12, -8, 0)}
	LOOK = {"sky": "umhlanga_sunrise", "warmth": 1.0, "sun_el": 9.0, "min_sun": 8.0, "haze": 0.0016, "saturation": 1.2,
		"nature": true, "roadside": true, "kerbs": false, "dress_far": 260.0}
	AMBIENT = 0.8
	FOG = {"color": Color(0.95, 0.84, 0.74), "density": 0.0016}
	CHECKPOINTS = ["start", "farm1", "hill1", "village", "bridge", "orchard", "crest", "lake", "barns", "ridge", "edge",
		"dive", "lava_bridge", "brimstone", "climb", "surface", "shore", "tube_in", "deep", "reef", "tube_out", "far_shore",
		"meadow", "sky_ramp", "clouds", "summit", "earth_view", "cruise", "helix_top", "helix_mid", "helix_low", "estate"]
	PADS = [["farm1", 30.0, 6.0], ["village", -60.0, -6.0], ["bridge", 70.0, 0.0], ["crest", -40.0, 6.0], ["lake", 40.0, -6.0], ["ridge", 20.0, 0.0],
		["lava_bridge", 40.0, 0.0], ["brimstone", 60.0, -5.0], ["climb", 30.0, 0.0], ["shore", -30.0, 5.0], ["deep", 50.0, 0.0], ["reef", 40.0, 0.0],
		["meadow", 30.0, 0.0], ["sky_ramp", 0.0, 0.0], ["clouds", 40.0, 0.0], ["summit", 60.0, 0.0], ["cruise", 0.0, -5.0], ["helix_mid", 0.0, 4.0]]
	ITEM_ROWS = [[0, 1, 0.6], [2, 3, 0.5], [4, 5, 0.5], [6, 7, 0.5], [8, 9, 0.5], [11, 12, 0.5], [13, 14, 0.5], [15, 16, 0.5], [17, 18, 0.5], [21, 22, 0.5], [24, 25, 0.5], [25, 26, 0.5], [27, 28, 0.5]]
	AMBIENCE_SPOTS = [["Farm", Vector3(150, 0, 220)], ["Village", Vector3(VILLAGE.x, 0, VILLAGE.y)]]
	WIND_DB = -24.0
	# No bushes and grass in the fire realm or under the sea.
	DRESS_OK = func(x: float, z: float, _gy: float) -> bool:
		return not CAVERN.grow(60.0).has_point(Vector2(x, z)) and not SEA.has_point(Vector2(x, z))
	ROAD_SIDE_COLOR = Color(0.42, 0.4, 0.34)


# ---------------------------------------------------------------- route
func _route() -> void:
	# A. The country road: rolling hills, long sweepers, a crest or two.
	_pt(0, 2.0, -90, W, 0, "grid", 0, 1, 0)
	_pt(0, 2.0, -20, W, 0, "start", 0, 1, 0)
	_pt(14, 2.5, 110, W, 0, "", 0, 1, 0)
	_pt(62, 4.0, 235, W, 0, "farm1", 0, 1, 0)
	_pt(140, 7.0, 330, W, 0, "", 0, 1, 0)
	_pt(180, 11.0, 445, W, 0, "", 0, 1, 0)
	_pt(150, 15.0, 560, W, 0, "hill1", 0, 1, 0)
	_pt(70, 15.0, 650, W, 0, "", 0, 1, 0)
	_pt(-10, 12.0, 712, W, 0, "village", 0, 1, 0)
	_pt(-95, 9.0, 800, W, 0, "", 0, 1, 0)
	_pt(-130, 7.0, 880, W, 0, "bridge_in", 0, 1, 0)
	_pt(-128, 6.5, STREAM_Z, W, 0, "bridge", 0, 1, 0)
	_pt(-110, 7.0, 1000, W, 0, "bridge_out", 0, 1, 0)
	_pt(-60, 10.0, 1080, W, 0, "", 0, 1, 0)
	_pt(0, 13.0, 1150, W, 0, "orchard", 0, 1, 0)
	_pt(85, 18.0, 1235, W, 0, "", 0, 1, 0)
	_pt(165, 23.0, 1335, W, 0, "crest", 0, 1, 0)
	_pt(200, 17.0, 1450, W, 0, "", 0, 1, 0)
	_pt(160, 10.0, 1575, W, 0, "lake", 0, 1, 0)
	_pt(70, 8.0, 1675, W, 0, "", 0, 1, 0)
	_pt(-25, 10.0, 1780, W, 0, "barns", 0, 1, 0)
	_pt(-80, 14.0, 1895, W, 0, "", 0, 1, 0)
	_pt(-60, 18.0, 2015, W, 0, "ridge", 0, 1, 0)
	_pt(10, 20.0, 2110, W, 0, "", 0, 1, 0)
	_pt(60, 20.0, 2170, W, 0, "edge", 0, 1, 0)
	# B. The dive: off the end of the country road and down a trench into
	# the ground, through the cave mouth into the fire realm.
	_pt(110, 14.0, 2220, W, 0, "", 0, 1, 3)
	_pt(185, -12.0, 2252, W, 8, "dive", 0, 1, 3)
	_pt(265, -55.0, 2262, W, 8, "", 0, 1, 3)
	_pt(335, -98.0, 2245, W, 8, "", 0, 1, 3)
	_pt(400, -132.0, 2210, W, 8, "", 0, 1, 3)
	# Across the lava on causeways and basalt bridges, round the brimstone
	# pillars, then the long climb out.
	_pt(470, -140.0, 2150, W, 8, "", 0, 1, 3)
	_pt(565, -138.0, 2120, W, 8, "lava_bridge", 0, 1, 3)
	_pt(655, -134.0, 2185, W, 8, "", 0, 1, 3)
	_pt(700, -131.0, 2300, W, 8, "brimstone", 0, 1, 3)
	_pt(650, -128.0, 2410, W, 8, "", 0, 1, 3)
	_pt(720, -126.0, 2480, W, 8, "", 0, 1, 3)
	_pt(815, -122.0, 2440, W, 8, "climb", 0, 1, 3)
	_pt(900, -88.0, 2395, W, 8, "", 0, 1, 3)
	_pt(975, -40.0, 2360, W, 8, "", 0, 1, 3)
	# C. Back up into daylight: a stretch of coast, dunes and a lighthouse.
	_pt(1045, 4.0, 2335, W, 0, "surface", 0, 1, 0)
	_pt(1140, 6.0, 2300, W, 0, "", 0, 1, 0)
	_pt(1235, 5.0, 2245, W, 0, "shore", 0, 1, 0)
	_pt(1300, 2.0, 2205, W, 0, "", 0, 1, 3)
	# D. Under the sea in a glass tube: down to the reef, along the seabed,
	# and up onto the far beach.
	_pt(1365, -8.0, 2180, W, 0, "tube_in", 0, 1, 3)
	_pt(1450, -32.0, 2150, W, 0, "", 0, 1, 3)
	_pt(1555, -46.0, 2150, W, 0, "deep", 0, 1, 3)
	_pt(1660, -47.0, 2215, W, 0, "", 0, 1, 3)
	_pt(1735, -42.0, 2310, W, 0, "reef", 0, 1, 3)
	_pt(1790, -30.0, 2405, W, 0, "", 0, 1, 3)
	_pt(1830, -12.0, 2490, W, 0, "tube_out", 0, 1, 3)
	_pt(1855, 4.0, 2575, W, 0, "", 0, 1, 0)
	_pt(1880, 7.0, 2650, W, 0, "far_shore", 0, 1, 0)
	# E. Dry land again: along the beach meadow, then turning west.
	_pt(1890, 8.0, 2705, W, 0, "", 0, 1, 0)
	_pt(1835, 10.0, 2752, W, 0, "meadow", 0, 1, 0)
	_pt(1730, 18.0, 2770, W, 0, "", 0, 1, 3)
	# F. Up into the sky: a long climb west, up through the clouds, then
	# round to the south high above the Earth, and back east.
	_pt(1600, 52.0, 2772, W, 0, "sky_ramp", 0, 0, 3)
	_pt(1460, 105.0, 2760, W, 0, "", 0, 0, 3)
	_pt(1320, 165.0, 2735, W, 0, "", 0, 0, 3)
	_pt(1180, 228.0, 2700, W, 0, "clouds", 0, 0, 3)
	_pt(1040, 292.0, 2650, W, 0, "", 0, 0, 3)
	_pt(905, 355.0, 2585, W, 0, "", 0, 0, 3)
	_pt(785, 420.0, 2500, W, 0, "summit", 0, 0, 3)
	_pt(690, 482.0, 2390, W, 0, "", 0, 0, 3)
	_pt(630, 540.0, 2260, W, 0, "", 0, 0, 3)
	_pt(625, 585.0, 2120, W, 0, "earth_view", 0, 0, 3)
	_pt(680, 610.0, 1985, W, 0, "", 0, 0, 3)
	_pt(810, 622.0, 1895, W, 0, "cruise", 0, 0, 3)
	_pt(975, 626.0, 1875, W, 0, "", 0, 0, 3)
	_pt(1135, 622.0, 1925, W, 0, "", 0, 0, 3)
	_pt(1250, 614.0, 2030, W, 0, "", 0, 0, 3)
	_pt(1290, 606.0, 2160, W, 0, "", 0, 0, 3)
	_pt(1293, 603.0, 2300, W, 0, "", 0, 0, 3)
	# G. The spiral down: two and a quarter turns, through the clouds, out
	# heading west at the bottom, then north up the drive to the estate.
	var turns := 2.25
	var steps := 36
	for i in steps + 1:
		var k := float(i) / steps
		var a := deg_to_rad(360.0 * turns * k)
		var y := lerpf(HELIX_TOP, HELIX_BOTTOM, k)
		var nm := ""
		if i == 0:
			nm = "helix_top"
		elif i == steps / 2:
			nm = "helix_mid"
		elif i == steps * 5 / 6:
			nm = "helix_low"
		_pt(HELIX.x + HELIX_R * cos(a), y, HELIX.y + HELIX_R * sin(a), W, 0, nm, 0, 0, 3)
	_pt(1110, 16.0, 2600, W, 0, "", 0, 1, 3)
	_pt(1102, 10.0, 2660, W, 0, "", 0, 1, 0)
	_pt(1115, 8.0, 2725, W, 0, "estate", 0, 1, 0)
	_pt(1125, 8.0, 2755, W, 0, "", 0, 1, 0)


## The farm-track short cut (narrow dirt: too tight for Doctrine): across
## the orchard's hill, cutting the crest's long loop.
func _side_roads() -> void:
	var c: Array = []
	_sp(c, 0, 13.0, 1150, 9, 4, "cut_in", 0, 1, 0)
	_sp(c, 40, 14.5, 1230, 9, 4, "", 0, 1, 0)
	_sp(c, 75, 15.0, 1330, 9, 4, "", 0, 1, 0)
	_sp(c, 110, 13.0, 1440, 9, 4, "", 0, 1, 0)
	_sp(c, 160, 10.0, 1575, 9, 4, "cut_out", 0, 1, 0)
	_side_road("FarmTrack", c)


func _base_height(x: float, z: float) -> float:
	# Rolling hills, lower toward the stream.
	var h := 10.0 + 9.0 * sin(x / 170.0) * cos(z / 230.0) + 5.0 * sin(z / 95.0 + x / 140.0)
	h -= 6.0 * exp(-pow((z - STREAM_Z) / 40.0, 2.0))
	# C: flattening out to the coast (dunes) east of the fire realm.
	var coast := 5.0 + 1.5 * sin(x / 23.0) * sin(z / 31.0)
	h = lerpf(h, coast, smoothstep(920.0, 1080.0, x))
	# D: the sea floor, sloping down from the shore and the far beach.
	var into := minf(x - SEA.position.x, SEA.end.y - z)
	if into > 0.0 and z > SEA.position.y:
		h = lerpf(h, SEABED_Y + 2.0 * sin(x / 17.0) * cos(z / 21.0), smoothstep(0.0, 90.0, into))
	return h


func _ground_post(x: float, z: float, h: float, dmin: float, _nearest: Dictionary) -> float:
	# The stream's channel under the covered bridge.
	var k := exp(-pow((z - STREAM_Z) / 14.0, 2.0))
	h = lerpf(h, minf(h, -1.5), k)
	# B: the fire realm is a pit under its rock roof, down past the lava;
	# only the road's causeways stand up out of it.
	# (The road stands on its own walls down to the floor: basalt bridges.)
	if CAVERN.has_point(Vector2(x, z)):
		h = LAVA_Y - 24.0
	# D: the tube runs on its piers above the open seabed.
	if SEA.has_point(Vector2(x, z)) and x > SEA.position.x + 40.0 and z < SEA.end.y - 40.0:
		h = minf(h, SEABED_Y - 2.5)
	return h


func _edge_y(x: float, z: float) -> float:
	return _base_height(x, z)


# ---------------------------------------------------------------- features
func _features() -> void:
	_stone = _mat(Color(0.5, 0.47, 0.42), 0.95)
	_wood_red = _mat(Color(0.58, 0.14, 0.1), 0.85)
	_white = _mat(Color(0.93, 0.92, 0.88), 0.8)
	var g := _group("Country", _root)
	_stone_walls(g)
	_stream(g)
	_covered_bridge(g)
	_village(g)
	for i in FARMS.size():
		_farm(i, g)
	_poles(g)
	_maples(g)
	_fire_realm(_group("FireRealm", _root))
	_coast(_group("Coast", _root))
	_sea(_group("Sea", _root))
	_estate(_group("Estate", _root))
	_sky(_group("Sky", _root))
	_weather(_root)
	_finish_banner(g)
	_flush_parts(g)


## Connecticut's dry-stone walls along both sides of the road, with gaps
## for gates, and none through the village or over the bridge.
func _stone_walls(g: Node) -> void:
	var box := BoxMesh.new()
	box.size = Vector3(0.9, 1.0, 3.2)
	var gap_rng := RandomNumberGenerator.new()
	gap_rng.seed = 89
	var skip_until := -1.0
	var d := 0.0
	var end_a := _nd("edge") - 10.0
	while d < end_a:
		d += 3.0
		var near_village := Vector2(_frame(d)[0].x - VILLAGE.x, _frame(d)[0].z - VILLAGE.y).length() < 70.0
		var near_bridge := absf(_frame(d)[0].z - STREAM_Z) < 45.0
		if near_village or near_bridge:
			continue
		if d < skip_until:
			continue
		if gap_rng.randf() < 0.025:
			skip_until = d + 12.0   # a gate
			continue
		var f := _frame(d)
		for side in [-1.0, 1.0]:
			var off := _width_at(d) * 0.5 + WALL_OFF + gap_rng.randf_range(-0.3, 0.3)
			var p: Vector3 = f[0] + (f[2] as Vector3) * side * off
			var gy := _ground_at(p.x, p.z)
			if _road_clear(p.x, p.z) < 2.0:
				continue
			var fwd := Vector3((f[1] as Vector3).x, 0, (f[1] as Vector3).z).normalized()
			var b := Basis.looking_at(fwd, Vector3.UP)
			var hgt := gap_rng.randf_range(0.8, 1.15)
			_part(box, _stone, Transform3D(b.scaled(Vector3(1.0, hgt, 1.0)), Vector3(p.x, gy + hgt * 0.45, p.z)))
			# Capstones: a second, lumpier course on some stretches.
			if gap_rng.randf() < 0.5:
				_part(box, _stone, Transform3D(b.scaled(Vector3(0.7, 0.35, 0.9)), Vector3(p.x, gy + hgt * 0.9 + 0.12, p.z)))


## The stream under the covered bridge, running east-west.
func _stream(g: Node) -> void:
	var water := _mat(Color(0.25, 0.4, 0.45), 0.08, 0.1)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.albedo_color.a = 0.82
	_own(_mi("Stream", _box(Vector3(GRID_X1 - GRID_X0, 0.2, 18.0)), water, Transform3D(Basis.IDENTITY, Vector3((GRID_X0 + GRID_X1) * 0.5, 0.3, STREAM_Z))), g)


## A red covered bridge over the stream: plank sides, a pitched roof, open
## ends. Doctrine just fits.
func _covered_bridge(g: Node) -> void:
	var b := _group("CoveredBridge", g)
	var d0 := _nd("bridge", -22.0)
	var d1 := _nd("bridge", 22.0)
	var dm := (d0 + d1) * 0.5
	var f := _frame(dm)
	var span := d1 - d0
	var c: Vector3 = f[0]
	var basis := Basis.looking_at(f[1], Vector3.UP)
	var half := W * 0.5 + 1.2
	for side in [-1.0, 1.0]:
		_solid_box("BridgeSide", Vector3(0.6, 7.0, span), Transform3D(basis, c + (f[2] as Vector3) * side * half + Vector3(0, 3.5, 0)), _wood_red, b, "wood")
	var roof := PrismMesh.new()
	roof.size = Vector3(W + 5.0, 4.0, span + 2.0)
	_own(_mi("BridgeRoof", roof, _mat(Color(0.3, 0.28, 0.27), 0.9), Transform3D(basis, c + Vector3(0, 9.0, 0))), b)
	_own(_mi("BridgeTie", _box(Vector3(W + 2.6, 0.5, span)), _wood_red, Transform3D(basis, c + Vector3(0, 7.2, 0))), b)
	# Stone piers down into the stream.
	for side in [-1.0, 1.0]:
		var p: Vector3 = c + (f[2] as Vector3) * side * (half - 1.0)
		_solid_box("Pier", Vector3(3.0, 8.0, 3.0), Transform3D(basis, Vector3(p.x, c.y - 4.6, p.z)), _stone, b, "stone")


## The village green: a white church with a steeple, a general store, a few
## houses and a flagpole.
func _village(g: Node) -> void:
	var v := _group("Village", g)
	var p := _on_ground(VILLAGE.x - 70, VILLAGE.y + 10)
	var church := _group("Church", v)
	church.position = p
	_solid_box("Nave", Vector3(14, 10, 24), Transform3D(Basis.IDENTITY, Vector3(0, 5, 0)), _white, church)
	var roof := PrismMesh.new()
	roof.size = Vector3(15, 6, 25)
	_own(_mi("Roof", roof, _mat(Color(0.25, 0.25, 0.27)), Transform3D(Basis.IDENTITY, Vector3(0, 13, 0))), church)
	_solid_box("Tower", Vector3(6, 18, 6), Transform3D(Basis.IDENTITY, Vector3(0, 9, 14)), _white, church)
	_own(_mi("Spire", _cyl(3.4, 12.0, 0.0, 8), _white, Transform3D(Basis.IDENTITY, Vector3(0, 24, 14))), church)
	# The general store (Nov 10, Rauel: it stood in the road): on the green's
	# far side, clear of the road.
	for spot: Vector2 in [Vector2(VILLAGE.x - 40, VILLAGE.y - 80), Vector2(VILLAGE.x + 90, VILLAGE.y - 40), Vector2(VILLAGE.x - 120, VILLAGE.y - 50)]:
		if _road_clear(spot.x, spot.y) > 12.0:
			_house(_on_ground(spot.x, spot.y), 2.6, Vector3(16, 7, 11), Color(0.85, 0.82, 0.7), Color(0.3, 0.2, 0.18), v, 0)
			break
	var houses := [Vector2(VILLAGE.x - 80, VILLAGE.y - 60), Vector2(VILLAGE.x + 70, VILLAGE.y + 40), Vector2(VILLAGE.x - 20, VILLAGE.y + 75), Vector2(VILLAGE.x + 20, VILLAGE.y - 80)]
	var cols := [Color(0.95, 0.94, 0.9), Color(0.6, 0.7, 0.75), Color(0.9, 0.85, 0.6), Color(0.7, 0.3, 0.25)]
	for i in houses.size():
		var h: Vector2 = houses[i]
		if _road_clear(h.x, h.y) < 10.0:
			continue
		_house(_on_ground(h.x, h.y), rng.randf() * TAU, Vector3(10, 6, 8), cols[i], Color(0.22, 0.22, 0.24), v, i + 1)
	var fp := _on_ground(VILLAGE.x - 30, VILLAGE.y - 25)
	if _road_clear(fp.x, fp.z) > 3.0:
		_own(_mi("Flagpole", _cyl(0.15, 14.0, -1.0, 6), _white, Transform3D(Basis.IDENTITY, fp + Vector3(0, 7, 0))), v)


## A farm: white farmhouse, red barn, a silo, fences, hay bales and animals.
func _farm(i: int, g: Node) -> void:
	var e: Array = FARMS[i]
	var f := _group("Farm%d" % i, g)
	var hp: Vector2 = e[0]
	var bp: Vector2 = e[1]
	var yaw := float(e[2])
	if _road_clear(hp.x, hp.y) > 10.0:
		_house(_on_ground(hp.x, hp.y), yaw, Vector3(12, 8, 10), Color(0.94, 0.93, 0.88), Color(0.25, 0.25, 0.27), f, 10 + i)
	if _road_clear(bp.x, bp.y) > 14.0:
		var bpos := _on_ground(bp.x, bp.y)
		var barn := _group("Barn", f)
		barn.transform = Transform3D(Basis(Vector3.UP, yaw), bpos)
		_solid_box("Walls", Vector3(18, 10, 26), Transform3D(Basis.IDENTITY, Vector3(0, 5, 0)), _wood_red, barn, "wood")
		var roof := PrismMesh.new()
		roof.size = Vector3(20, 7, 27)
		_own(_mi("Roof", roof, _mat(Color(0.32, 0.3, 0.3)), Transform3D(Basis.IDENTITY, Vector3(0, 13.5, 0))), barn)
		_own(_mi("DoorTrim", _box(Vector3(8, 8, 0.3)), _white, Transform3D(Basis.IDENTITY, Vector3(0, 4, 13.1))), barn)
		_solid_cyl("Silo", 3.2, 20.0, bpos + Basis(Vector3.UP, yaw) * Vector3(13, 10, -6), _mat(Color(0.7, 0.72, 0.7), 0.6, 0.3), f)
	# Hay bales and a few animals in the pasture.
	var bale := _cyl(1.0, 1.4, -1.0, 12)
	var bale_mat := _mat(Color(0.82, 0.7, 0.38), 0.95)
	var n := 0
	var tries := 0
	while n < 8 and tries < 60:
		tries += 1
		var q := Vector2(bp.x + rng.randf_range(-45, 45), bp.y + rng.randf_range(-45, 45))
		if _road_clear(q.x, q.y) < 8.0:
			continue
		var gy := _ground_at(q.x, q.y)
		_part(bale, bale_mat, Transform3D(Basis(Vector3.FORWARD, PI * 0.5).rotated(Vector3.UP, rng.randf() * TAU), Vector3(q.x, gy + 1.0, q.y)))
		n += 1
	var kinds := ["cow", "cow", "horse", "sheep"]
	for k in 4:
		var q := Vector2(hp.x + rng.randf_range(-50, 50), hp.y + rng.randf_range(-50, 50))
		if _road_clear(q.x, q.y) < 10.0:
			continue
		_animal("Grazer%d" % k, kinds[(i + k) % kinds.size()], Transform3D(Basis(Vector3.UP, rng.randf() * TAU), _on_ground(q.x, q.y)), f)


## Old telephone poles down one side of the road.
func _poles(g: Node) -> void:
	var pole := _cyl(0.22, 1.0, -1.0, 6)
	var bar := BoxMesh.new()
	bar.size = Vector3(2.6, 0.18, 0.18)
	var wood := _mat(Color(0.32, 0.25, 0.18), 0.95)
	var d := 30.0
	while d < _nd("edge") - 20.0:
		var f := _frame(d)
		var p: Vector3 = f[0] + (f[2] as Vector3) * (_width_at(d) * 0.5 + WALL_OFF + 3.0)
		if _road_clear(p.x, p.z) > 2.5:
			var gy := _ground_at(p.x, p.z)
			_part(pole, wood, Transform3D(Basis.from_scale(Vector3(1, 11, 1)), Vector3(p.x, gy + 5.5, p.z)))
			var fwd := Vector3((f[1] as Vector3).x, 0, (f[1] as Vector3).z).normalized()
			_part(bar, wood, Transform3D(Basis.looking_at(fwd, Vector3.UP), Vector3(p.x, gy + 10.2, p.z)))
		d += 42.0


const FALL := [Color(0.86, 0.3, 0.08), Color(0.93, 0.52, 0.1), Color(0.95, 0.72, 0.16), Color(0.72, 0.16, 0.08), Color(0.6, 0.55, 0.16), Color(0.82, 0.42, 0.12)]


## Autumn maples and oaks everywhere off the road and out of the fields:
## lollipop trees in fall colours, and some still-green kit trees.
func _maples(g: Node) -> void:
	var ok := func(x: float, z: float, _gy: float) -> bool:
		for e in FARMS:
			if (e[1] as Vector2).distance_to(Vector2(x, z)) < 55.0:
				return false
		if Vector2(x, z).distance_to(VILLAGE) < 60.0:
			return false
		if x > CAVERN.position.x - 30.0:
			return false   # (the fire realm's roof, the coast, the sea)
		return absf(z - STREAM_Z) > 12.0
	var trunks: Array = []
	var crowns: Array = []
	var cols: Array = []
	var n := 0
	var tries := 0
	while n < 1100 and tries < 20000:
		tries += 1
		var x := rng.randf_range(GRID_X0 + 20, GRID_X1 - 20)
		var z := rng.randf_range(GRID_Z0 + 20, GRID_Z1 - 20)
		if _road_clear(x, z) < 9.0:
			continue
		var gy := _ground_at(x, z)
		if not ok.call(x, z, gy):
			continue
		var h := rng.randf_range(10.0, 17.0)
		var p := Vector3(x, gy, z)
		trunks.append(Transform3D(Basis.from_scale(Vector3(0.05 * h + 0.25, h * 0.6, 0.05 * h + 0.25)), p + Vector3(0, h * 0.3, 0)))
		var col: Color = FALL[rng.randi() % FALL.size()]
		for k in 3:
			var off := Vector3(0, h * 0.74, 0) if k == 0 else Vector3(rng.randf_range(-0.22, 0.22) * h, (0.62 + k * 0.13) * h, rng.randf_range(-0.22, 0.22) * h)
			var r := h * (0.33 - k * 0.06)
			crowns.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(r, r * 1.05, r)), p + off))
			cols.append(col.lightened(0.06 * k) if rng.randf() < 0.75 else (FALL[rng.randi() % FALL.size()] as Color))
		n += 1
	var tg := _group("AutumnTrees", g)
	_scatter("Trunks", _cyl(1.0, 1.0, 0.7, 7), _mat(Color(0.3, 0.21, 0.14), 0.95), trunks, [], tg)
	_scatter("Crowns", _sphere(1.0, 10), _vertex_color_mat(0.9), crowns, cols, tg)
	_trees(260, GRID_X0 + 20, GRID_Z0 + 20, GRID_X1 - 20, GRID_Z1 - 20, ok, g, Color(0.25, 0.42, 0.15), Color(0.55, 0.5, 0.15), 9.0, Vector2(9.0, 15.0))


## The finish: a banner across the drive at El Viento Estate.
func _finish_banner(g: Node) -> void:
	var d := _nd("estate")
	var f := _frame(d)
	var basis := Basis.looking_at(f[1], Vector3.UP)
	var half := _width_at(d) * 0.5 + 2.0
	var post := _mat(Color(0.15, 0.15, 0.16), 0.5, 0.6)
	for side in [-1.0, 1.0]:
		_solid_box("FinishPost", Vector3(1.0, 12.0, 1.0), Transform3D(basis, (f[0] as Vector3) + (f[2] as Vector3) * side * half + Vector3(0, 6, 0)), post, g)
	var check := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode cull_disabled;\nvoid fragment(){ vec2 c = floor(UV * vec2(24.0, 3.0)); ALBEDO = mod(c.x + c.y, 2.0) < 1.0 ? vec3(0.95) : vec3(0.05); ROUGHNESS = 0.8; }"
	check.shader = sh
	_own(_mi("FinishBanner", _box(Vector3(half * 2.0, 2.4, 0.3)), check, Transform3D(basis, (f[0] as Vector3) + Vector3(0, 11, 0))), g)



# ---------------------------------------------------------------- B: the fire realm
## A lava shader: slow glowing churn, dark crust drifting over it.
func _lava_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded;
float h(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p){ vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void fragment(){
	vec2 p = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xz * 0.04;
	float a = n(p + TIME * 0.05) * 0.6 + n(p * 2.3 - TIME * 0.08) * 0.4;
	float crust = smoothstep(0.55, 0.7, a);
	vec3 hot = mix(vec3(1.0, 0.62, 0.12), vec3(0.85, 0.16, 0.02), a);
	ALBEDO = mix(hot * 1.15, vec3(0.07, 0.025, 0.02), crust);
}
"""
	m.shader = sh
	return m


func _fire_realm(g: Node) -> void:
	var rock := _mat(Color(0.16, 0.09, 0.07), 0.95)
	var basalt := _mat(Color(0.1, 0.08, 0.08), 0.9)
	var c := Vector3(CAVERN.get_center().x, 0, CAVERN.get_center().y)
	# The lava lake, and a catch zone in it (a fall respawns you).
	_own(_mi("Lava", _box(Vector3(CAVERN.size.x, 0.4, CAVERN.size.y)), _lava_mat(), Transform3D(Basis.IDENTITY, Vector3(c.x, LAVA_Y, c.z))), g)
	_catch("LavaCatch", Vector3(c.x, LAVA_Y - 2.0, c.z), Vector3(CAVERN.size.x, 8.0, CAVERN.size.y), 0.0, g)
	# The rock roof, with its skin of stalactites; walls round the edge.
	_solid_box("Roof", Vector3(CAVERN.size.x + 40.0, 36.0, CAVERN.size.y + 40.0), Transform3D(Basis.IDENTITY, Vector3(c.x, ROOF_Y + 18.0, c.z)), rock, g, "stone")
	for side in [[Vector3(c.x, 0, CAVERN.position.y - 4.0), Vector3(CAVERN.size.x + 40.0, 0, 8.0)], [Vector3(c.x, 0, CAVERN.end.y + 4.0), Vector3(CAVERN.size.x + 40.0, 0, 8.0)]]:
		var at: Vector3 = side[0]
		var sz: Vector3 = side[1]
		_own(_mi("CaveWall", _box(Vector3(sz.x, ROOF_Y - LAVA_Y + 40.0, sz.z)), rock, Transform3D(Basis.IDENTITY, Vector3(at.x, (ROOF_Y + LAVA_Y - 40.0) * 0.5, at.z))), g)
	var cone := _cyl(1.0, 1.0, 0.0, 7)
	for i in 260:
		var x := rng.randf_range(CAVERN.position.x + 10, CAVERN.end.x - 10)
		var z := rng.randf_range(CAVERN.position.y + 10, CAVERN.end.y - 10)
		var r := rng.randf_range(2.0, 7.0)
		var hgt := rng.randf_range(10.0, 40.0)
		# Hanging tip down (a cone flipped over).
		_part(cone, rock, Transform3D(Basis(Vector3.RIGHT, PI).scaled(Vector3(r, hgt, r)), Vector3(x, ROOF_Y - hgt * 0.5, z)))
	# Brimstone pillars from the lava to the roof, off the road.
	var placed := 0
	var tries := 0
	while placed < 34 and tries < 400:
		tries += 1
		var x := rng.randf_range(CAVERN.position.x + 15, CAVERN.end.x - 15)
		var z := rng.randf_range(CAVERN.position.y + 15, CAVERN.end.y - 15)
		if _road_clear(x, z) < 12.0:
			continue
		var r := rng.randf_range(5.0, 14.0)
		_part(_cyl(1.0, 1.0, 0.75, 9), basalt, Transform3D(Basis.from_scale(Vector3(r, ROOF_Y - LAVA_Y, r)), Vector3(x, (ROOF_Y + LAVA_Y) * 0.5, z)))
		# Sulphur crusts glowing yellow round their feet.
		_part(_cyl(1.0, 1.0, 1.0, 9), _mat(Color(0.95, 0.85, 0.2), 0.6, 0.0, 1.2), Transform3D(Basis.from_scale(Vector3(r * 1.3, 1.5, r * 1.3)), Vector3(x, LAVA_Y + 0.6, z)))
		placed += 1
	# Lavafalls pouring from cracks in the roof.
	var lavamat := _lava_mat()
	for i in 9:
		var x := rng.randf_range(CAVERN.position.x + 30, CAVERN.end.x - 30)
		var z := rng.randf_range(CAVERN.position.y + 30, CAVERN.end.y - 30)
		if _road_clear(x, z) < 20.0:
			continue
		_own(_mi("Lavafall", _box(Vector3(rng.randf_range(6.0, 14.0), ROOF_Y - LAVA_Y, 3.0)), lavamat, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(x, (ROOF_Y + LAVA_Y) * 0.5, z))), g)
	# Fire jets beside the road (they spin you if you drive through them).
	var jets := 0
	var d := _nd("lava_bridge", -60.0)
	while d < _nd("climb") and jets < 10:
		var f := _frame(d)
		var side := 1.0 if jets % 2 == 0 else -1.0
		var jet := Node3D.new()
		jet.name = "FireJet%d" % jets
		jet.set_script(load("res://scripts/fire_jet.gd"))
		jet.set("phase", float(jets) * 0.7)
		jet.set("period", 4.5)
		jet.position = (f[0] as Vector3) + (f[2] as Vector3) * side * (_width_at(d) * 0.25)
		_own(jet, g)
		jets += 1
		d += 95.0
	# Red light along the road, and the glow off the lava.
	d = _nd("dive", 40.0)
	while d < _nd("surface", -30.0):
		var f := _frame(d)
		_light("Glow", (f[0] as Vector3) + Vector3(0, 14, 0), Color(1.0, 0.35, 0.1), 2.2, 70.0, g)
		d += 70.0
	# Embers rising off the lava.
	var em := CPUParticles3D.new()
	em.amount = 400
	em.lifetime = 7.0
	em.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	em.emission_box_extents = Vector3(CAVERN.size.x * 0.5, 1.0, CAVERN.size.y * 0.5)
	em.direction = Vector3.UP
	em.spread = 25.0
	em.gravity = Vector3(0, 2.5, 0)
	em.initial_velocity_min = 2.0
	em.initial_velocity_max = 6.0
	em.scale_amount_min = 0.25
	em.scale_amount_max = 0.6
	var qm := QuadMesh.new()
	qm.size = Vector2(0.5, 0.5)
	var emat := _mat(Color(1.0, 0.5, 0.1), 1.0, 0.0, 3.0)
	emat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	emat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.material = emat
	em.mesh = qm
	_emitter("Embers", em, Vector3(c.x, LAVA_Y + 2.0, c.z), g)
	# Dark in here: only fire lights the way.
	var dz := Area3D.new()
	dz.name = "FireDark"
	dz.set_script(load("res://scripts/dark_zone.gd"))
	dz.set("size", Vector3(CAVERN.size.x + 120.0, 200.0, CAVERN.size.y + 40.0))
	dz.set("ambient", 0.18)
	dz.set("sun", 0.0)
	dz.set("tint", Color(0.4, 0.09, 0.03, 1.0))
	dz.set("tint_density", 0.006)
	dz.position = Vector3(c.x, (ROOF_Y + LAVA_Y) * 0.5, c.z)
	_own(dz, g)
	_demons(g)
	_sfx_loop("LavaRoar", "res://assets/sfx/fire_loop.wav", Vector3(c.x, LAVA_Y + 10.0, c.z), 0.0, 120.0, g)
	_sfx_loop("Rumble", "res://assets/sfx/rumble.wav", Vector3(c.x, ROOF_Y - 10.0, c.z), -6.0, 120.0, g)


# ---------------------------------------------------------------- C: the coast
func _coast(g: Node) -> void:
	# A red and white lighthouse on the point.
	var lp := _on_ground(1250, 2330)
	var lh := _group("Lighthouse", g)
	lh.position = lp
	for i in 6:
		var col := Color(0.92, 0.92, 0.9) if i % 2 == 0 else Color(0.75, 0.12, 0.1)
		var r0 := 6.0 - i * 0.45
		_own(_mi("Band%d" % i, _cyl(r0, 6.0, r0 - 0.45, 16), _mat(col, 0.7), Transform3D(Basis.IDENTITY, Vector3(0, 3.0 + i * 6.0, 0))), lh)
	_own(_mi("Lamp", _cyl(2.6, 4.0, -1.0, 12), _mat(Color(1.0, 0.92, 0.6), 0.2, 0.0, 3.0), Transform3D(Basis.IDENTITY, Vector3(0, 38.0, 0))), lh)
	_own(_mi("Cap", _cyl(3.4, 3.0, 0.0, 12), _mat(Color(0.15, 0.15, 0.17)), Transform3D(Basis.IDENTITY, Vector3(0, 41.5, 0))), lh)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shp := CylinderShape3D.new()
	shp.radius = 6.0
	shp.height = 36.0
	cs.shape = shp
	cs.position.y = 18.0
	body.add_child(cs)
	lh.add_child(body)
	# Beach grass and driftwood on the dunes.
	var grass := _cyl(0.5, 1.0, 0.0, 5)
	var gm := _mat(Color(0.7, 0.66, 0.38), 0.95)
	for i in 400:
		var x := rng.randf_range(1000, 1330)
		var z := rng.randf_range(2080, 2560)
		if _road_clear(x, z) < 4.0:
			continue
		var gy := _ground_at(x, z)
		_part(grass, gm, Transform3D(Basis.from_scale(Vector3(0.6, rng.randf_range(1.0, 2.2), 0.6)), Vector3(x, gy + 0.6, z)))
	# (Part 3: the cottages that stood here went: the spiral comes down here.)
	_sfx_loop("Waves", "res://assets/sfx/waves_loop.ogg", Vector3(1320, 2.0, 2250), -4.0, 60.0, g)


# ---------------------------------------------------------------- D: the sea
func _sea(g: Node) -> void:
	var c := Vector3(SEA.get_center().x, 0, SEA.get_center().y)
	_atlantis = _atlantis_spot()
	# The sea's surface and the water itself (seen from the tube, everything
	# out there is blue).
	var surf := _mat(Color(0.12, 0.38, 0.55, 0.78), 0.05, 0.1)
	surf.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	surf.cull_mode = BaseMaterial3D.CULL_DISABLED
	# (Nov 11, Rauel: still a glitch going under, and a flash coming out)
	# The camera rode the tube through the water's surface: the surface now
	# has a gap where the tube passes through it, so it's only ever seen
	# from inside the glass.
	_own(_sea_surface(surf, Rect2(SEA.position.x, c.z - 100.0 - (SEA.size.y + 400.0) * 0.5, SEA.size.x + 4000.0, SEA.size.y + 400.0)), g)
	# (Nov 10, Rauel: "polygon mess" going under: the water was a big see-
	# through box the camera passed into. The blue now comes from the fog
	# while you're down there, SeaDim below.)
	# A fall into the sea (out of the tube) respawns you.
	_catch("SeaCatch", Vector3(c.x, SEABED_Y + 2.0, c.z), Vector3(SEA.size.x, 10.0, SEA.size.y), 0.0, g)
	# The glass tube round the road, with steel ribs.
	var glass := _mat(Color(0.75, 0.9, 1.0, 0.16), 0.03, 0.1)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var steel := _mat(Color(0.55, 0.6, 0.65), 0.35, 0.8)
	# (Nov 11, Rauel) The tube starts out on dry land, then goes under.
	var t0 := _nd("shore", -90.0)
	var t1 := _nd("far_shore", 30.0)
	var rad := W * 0.5 + 3.0
	var d := t0
	var k := 0
	while d < t1:
		var dn := minf(d + 6.0, t1)
		var f := _frame((d + dn) * 0.5)
		var b := Basis.looking_at(f[1], f[3])
		var tube := _cyl(rad, dn - d + 0.3, -1.0, 28)
		tube.cap_top = false
		tube.cap_bottom = false
		_own(_mi("Tube", tube, glass, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), (f[0] as Vector3) + (f[3] as Vector3) * (rad * 0.45))), g)
		if k % 3 == 0:
			var rib := TorusMesh.new()
			rib.inner_radius = rad - 0.25
			rib.outer_radius = rad + 0.45
			rib.rings = 28
			rib.ring_segments = 6
			_own(_mi("Rib", rib, steel, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), (f[0] as Vector3) + (f[3] as Vector3) * (rad * 0.45))), g)
			_light("TubeLight", (f[0] as Vector3) + (f[3] as Vector3) * (rad * 1.2), Color(0.4, 0.75, 1.0), 1.2, 40.0, g)
		d = dn
		k += 1
	# The seabed: sand, kelp, coral, rocks, and fish going round.
	var sand := _mat(Color(0.72, 0.65, 0.48), 0.95)
	_own(_mi("Sand", _box(Vector3(SEA.size.x, 0.3, SEA.size.y)), sand, Transform3D(Basis.IDENTITY, Vector3(c.x, SEABED_Y + 0.4, c.z))), g)
	var kelp := _mat(Color(0.2, 0.42, 0.18), 0.8)
	var coral := [Color(0.95, 0.4, 0.45), Color(0.98, 0.65, 0.25), Color(0.6, 0.35, 0.85), Color(0.3, 0.8, 0.75)]
	for i in 500:
		var x := rng.randf_range(SEA.position.x + 60, SEA.end.x - 10)
		var z := rng.randf_range(SEA.position.y + 10, SEA.end.y - 60)
		if _road_clear(x, z) < 6.0 or Vector2(x - _atlantis.x, z - _atlantis.z).length() < ATLANTIS_R + 4.0:
			continue
		if i % 3 == 0:
			var hgt := rng.randf_range(8.0, 26.0)
			_part(_box(Vector3(0.8, 1.0, 0.3)), kelp, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1, hgt, 1)), Vector3(x, SEABED_Y + hgt * 0.5, z)))
		elif i % 3 == 1:
			var r := rng.randf_range(1.0, 3.5)
			_part(_sphere(1.0, 8), _mat(coral[i % coral.size()], 0.7), Transform3D(Basis.from_scale(Vector3(r, r * 0.7, r)), Vector3(x, SEABED_Y + r * 0.4, z)))
		else:
			var r := rng.randf_range(1.5, 5.0)
			_part(_sphere(1.0, 6), _mat(Color(0.35, 0.36, 0.38), 0.95), Transform3D(Basis.from_scale(Vector3(r, r * 0.6, r)), Vector3(x, SEABED_Y + r * 0.3, z)))
	for school in 6:
		var at: Vector3 = (_frame(lerpf(_nd("tube_in", 80.0), _nd("tube_out", -80.0), (float(school) + 0.5) / 6.0))[0] as Vector3)
		var top := -8.0 - at.y          # room above the road, under the surface
		if top < 30.0:
			continue
		var sea := Node3D.new()
		sea.name = "Fish%d" % school
		sea.set_script(load("res://scripts/swimmers.gd"))
		sea.position = at
		for i in 8:
			var big := school == 2 and i == 0
			var fish := Node3D.new()
			var fm := MeshInstance3D.new()
			fm.mesh = _sphere(1.0, 8)
			fm.material_override = _mat(Color(0.25, 0.28, 0.33) if big else [Color(0.95, 0.75, 0.2), Color(0.4, 0.6, 0.85), Color(0.9, 0.45, 0.3)][i % 3], 0.5)
			fm.scale = Vector3(3.0, 2.4, 11.0) if big else Vector3(0.5, 0.6, 1.4)
			fish.add_child(fm)
			fish.set_meta("rx", rng.randf_range(26.0, 40.0) if big else rng.randf_range(16.0, 30.0))
			fish.set_meta("rz", rng.randf_range(30.0, 50.0) if big else rng.randf_range(18.0, 34.0))
			fish.set_meta("speed", (0.05 if big else rng.randf_range(0.12, 0.25)) * (1.0 if i % 2 else -1.0))
			fish.set_meta("y", rng.randf_range(24.0, top - 2.0))
			fish.set_meta("bob", 0.8)
			fish.set_meta("phase", rng.randf() * TAU)
			sea.add_child(fish)
		_own(sea, g)
	# Blue and dim down here.
	var dz := Area3D.new()
	dz.name = "SeaDim"
	dz.set_script(load("res://scripts/dark_zone.gd"))
	dz.set("size", Vector3(SEA.size.x, -SEABED_Y + 10.0, SEA.size.y))
	dz.set("ambient", 0.45)
	dz.set("sun", 0.35)
	dz.set("tint", Color(0.03, 0.2, 0.33, 1.0))
	dz.set("tint_density", 0.011)   # (Nov 12: clearer, to see the creatures)
	dz.set("fade", 1.2)   # (Nov 11: a gentle change, no flash, going in and out)
	dz.position = Vector3(c.x, SEABED_Y * 0.5 - 4.0, c.z)
	_own(dz, g)
	_sfx_loop("Underwater", "res://assets/sfx/underwater_loop.wav", _frame(_nd("deep"))[0] as Vector3, 0.0, 120.0, g)
	_ocean_life(g)


## (Nov 12, Rauel) Atlantis: a sunken city on the seabed inside the tube's
## bend, close enough to be seen through the water.
const ATLANTIS_R := 65.0
var _atlantis := Vector3.ZERO
var _tube_pts: Array[Vector3] = []


## How far (x, z) is from the side of the road through the sea (the
## kit's _road_clear only looks a bucket or two away).
func _tube_clear(x: float, z: float) -> float:
	if _tube_pts.is_empty():
		var d := _nd("shore", -120.0)
		while d < _nd("far_shore", 60.0):
			_tube_pts.append(_frame(d)[0])
			d += 4.0
	var best := INF
	for q in _tube_pts:
		best = minf(best, Vector2(q.x - x, q.z - z).length())
	return best - W * 0.5


func _atlantis_spot() -> Vector3:
	var reef: Vector3 = _frame(_nd("reef"))[0]
	var best := Vector3(SEA.get_center().x, SEABED_Y, SEA.get_center().y)
	var best_d := INF
	var x := SEA.position.x + ATLANTIS_R + 10.0
	while x < SEA.end.x - ATLANTIS_R - 10.0:
		var z := SEA.position.y + ATLANTIS_R + 10.0
		while z < SEA.end.y - ATLANTIS_R - 10.0:
			if _tube_clear(x, z) > ATLANTIS_R + 18.0:
				var dd := Vector2(x - reef.x, z - reef.z).length()
				if dd < best_d:
					best_d = dd
					best = Vector3(x, SEABED_Y, z)
			z += 5.0
		x += 5.0
	return best


## A circle of `r` round `at` that stays `margin` off the road (and the
## tube), inside the sea and clear of Atlantis.
func _swim_ok(at: Vector3, r: float, margin: float) -> bool:
	for k in 16:
		var a := TAU * float(k) / 16.0
		var x := at.x + cos(a) * r
		var z := at.z + sin(a) * r
		if not SEA.grow(-15.0).has_point(Vector2(x, z)) or _tube_clear(x, z) < margin:
			return false
		if Vector2(x - _atlantis.x, z - _atlantis.z).length() < ATLANTIS_R + 8.0:
			return false
	return true


## (Nov 12, Rauel) The sea's life: whales, giant turtles, squid, manta
## rays, eels, kraken tentacles rising from the seabed, a pair of sea
## monsters, mermaids round Atlantis, and giant dolphins swimming beside the
## tube for a while (scripts/story/finale_creature.gd).
func _ocean_life(g: Node) -> void:
	var path := "res://assets/models/finale/"
	var mk := func(nm: String, file: String, at: Vector3, props: Dictionary) -> Node3D:
		var n := Node3D.new()
		n.name = nm
		n.set_script(load("res://scripts/story/finale_creature.gd"))
		n.set("model", load(path + file))
		for k in props:
			n.set(k, props[k])
		n.position = at
		_own(n, g)
		return n
	# Somewhere in the sea at height `y0..y1`, a circle of `r` that's clear.
	var spot := func(r: float, margin: float, y0: float, y1: float, near: float) -> Vector3:
		for t in 400:
			var at := Vector3(rng.randf_range(SEA.position.x, SEA.end.x), rng.randf_range(y0, y1), rng.randf_range(SEA.position.y, SEA.end.y))
			if _tube_clear(at.x, at.z) > near + r:
				continue
			if _swim_ok(at, r, margin):
				return at
		return Vector3.INF
	var n := 0
	# Whales, slow and huge.
	for i in 2:
		var r := rng.randf_range(70.0, 100.0)
		var at: Vector3 = spot.call(r, 40.0, -38.0, -26.0, 60.0)
		if at != Vector3.INF:
			mk.call("Whale%d" % i, "whale.glb", at, {"length": 38.0, "anim": "Swim", "anim_speed": 0.5, "radius": r, "speed": 7.0,
				"clockwise": i == 1, "bob": 2.0, "bank": 6.0, "phase": rng.randf() * TAU})
	# Giant turtles.
	for i in 5:
		var r := rng.randf_range(22.0, 40.0)
		var at: Vector3 = spot.call(r, 28.0, -45.0, -16.0, 45.0)
		if at != Vector3.INF:
			mk.call("Turtle%d" % i, "turtle.glb", at, {"length": rng.randf_range(10.0, 14.0), "radius": r, "speed": rng.randf_range(4.0, 6.0),
				"clockwise": i % 2 == 0, "bob": 1.5, "bank": 10.0, "phase": rng.randf() * TAU})
	# Giant squid, mantle first.
	for i in 2:
		var r := rng.randf_range(28.0, 40.0)
		var at: Vector3 = spot.call(r, 30.0, -34.0, -20.0, 50.0)
		if at != Vector3.INF:
			mk.call("Squid%d" % i, "giant_squid.glb", at, {"length": 28.0, "face": 180.0, "radius": r, "speed": 3.5,
				"clockwise": i == 0, "bob": 2.5, "phase": rng.randf() * TAU})
	# Manta rays gliding.
	for i in 4:
		var r := rng.randf_range(30.0, 55.0)
		var at: Vector3 = spot.call(r, 28.0, -30.0, -14.0, 50.0)
		if at != Vector3.INF:
			mk.call("Manta%d" % i, "manta_ray.glb", at, {"length": rng.randf_range(14.0, 18.0), "anim": "Swim", "anim_speed": 0.7,
				"radius": r, "speed": 6.0, "clockwise": i % 2 == 1, "bob": 2.0, "bank": 14.0, "phase": rng.randf() * TAU})
	# Eels along the seabed.
	for i in 3:
		var r := rng.randf_range(14.0, 24.0)
		var at: Vector3 = spot.call(r, 22.0, SEABED_Y + 5.0, SEABED_Y + 9.0, 40.0)
		if at != Vector3.INF:
			mk.call("Eel%d" % i, "eel.glb", at, {"length": 16.0, "radius": r, "speed": 5.0, "clockwise": i == 1, "bob": 1.0, "phase": rng.randf() * TAU})
	# Kraken tentacles rising from the seabed beside the tube, swaying.
	n = 0
	for t in 600:
		if n >= 6:
			break
		var d := rng.randf_range(_nd("tube_in", 60.0), _nd("tube_out", -50.0))
		var f := _frame(d)
		var sd := -1.0 if rng.randf() < 0.5 else 1.0
		var base: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * sd * rng.randf_range(30.0, 42.0)
		base.y = SEABED_Y - 1.0
		if not SEA.grow(-10.0).has_point(Vector2(base.x, base.z)) or _tube_clear(base.x, base.z) < 26.0:
			continue
		var tn: Node3D = mk.call("Tentacle%d" % n, "tentacle.glb", base, {"mode": "still", "height": rng.randf_range(24.0, 34.0), "sway": 7.0,
			"phase": rng.randf() * TAU})
		var to_road: Vector3 = (f[0] as Vector3) - base
		tn.rotation.y = atan2(to_road.x, to_road.z) + PI * 0.5
		n += 1
	# Two sea monsters rearing up out in the deep.
	n = 0
	for t in 600:
		if n >= 2:
			break
		var at := Vector3(rng.randf_range(SEA.position.x + 30, SEA.end.x - 30), SEABED_Y - 2.0, rng.randf_range(SEA.position.y + 30, SEA.end.y - 30))
		var clear := _tube_clear(at.x, at.z)
		if clear < 55.0 or clear > 85.0 or Vector2(at.x - _atlantis.x, at.z - _atlantis.z).length() < ATLANTIS_R + 30.0:
			continue
		var road := at
		var near_d := INF
		var dd := _nd("tube_in")
		while dd < _nd("tube_out"):
			var q: Vector3 = _frame(dd)[0]
			if Vector2(q.x - at.x, q.z - at.z).length() < near_d:
				near_d = Vector2(q.x - at.x, q.z - at.z).length()
				road = q
			dd += 10.0
		var pm: Node3D = mk.call("SeaMonster%d" % n, "plesiomonster.glb", at, {"mode": "still", "height": 50.0, "sway": 3.0, "phase": float(n) * 2.0})
		pm.rotation.y = atan2(road.x - at.x, road.z - at.z)
		n += 1
	# Atlantis, its lights, and mermaids swimming round it.
	mk.call("Atlantis", "atlantis.glb", _atlantis, {"mode": "still", "height": ATLANTIS_R * 2.0 * 349.0 / 872.0,
		"tint": Color(0.82, 0.9, 0.94), "glow": 0.18, "awake_range": 900.0})
	for k in 6:
		var a := TAU * float(k) / 6.0
		_light("AtlantisLight", _atlantis + Vector3(cos(a) * ATLANTIS_R * 0.7, 18.0, sin(a) * ATLANTIS_R * 0.7), Color(0.45, 0.95, 1.0), 2.5, 55.0, g)
	for i in 5:
		var at := _atlantis + Vector3(rng.randf_range(-15.0, 15.0), rng.randf_range(22.0, 34.0), rng.randf_range(-15.0, 15.0))
		mk.call("Mermaid%d" % i, "mermaid.glb", at, {"height": 7.0, "radius": rng.randf_range(ATLANTIS_R * 0.5, ATLANTIS_R * 0.95), "speed": 4.0,
			"clockwise": i % 2 == 0, "bob": 1.8, "bank": 8.0, "phase": TAU * float(i) / 5.0,
			"tint": Color(0.86, 0.96, 0.93), "glow": 0.35})
	# Giant dolphins swimming beside the tube from the way in to the reef,
	# then off up and away.
	var rad := W * 0.5 + 3.0
	for i in 4:
		var sd := -1.0 if i % 2 == 0 else 1.0
		mk.call("Dolphin%d" % i, "dolphin.glb", _frame(_nd("tube_in", 10.0))[0], {"mode": "follow", "length": 13.0, "anim": "Swim",
			"d0": _nd("tube_in", 10.0), "d1": _nd("reef"), "lead": 24.0 + 7.0 * float(i), "side": sd * (rad + rng.randf_range(4.0, 7.0)),
			"rise": rng.randf_range(0.0, 6.0), "bob": 2.5, "phase": float(i) * 1.7})


## (Nov 12, Rauel) The fire realm's demons: walking round their rock islands
## in the lava, flying round under the roof with dragons, and a giant pair
## bowing either side of the road at the way out
## (scripts/story/finale_creature.gd).
func _demons(g: Node) -> void:
	var demon: PackedScene = load("res://assets/models/finale/demon.glb")
	var flyer: PackedScene = load("res://assets/models/finale/demon_flyer.glb")
	var dragon: PackedScene = load("res://assets/models/finale/red_dragon.glb")
	var basalt := _mat(Color(0.12, 0.08, 0.07), 0.9)
	var glow := _mat(Color(0.95, 0.45, 0.1), 0.6, 0.0, 1.4)
	var mk := func(nm: String, scene: PackedScene, at: Vector3, props: Dictionary) -> Node3D:
		var n := Node3D.new()
		n.name = nm
		n.set_script(load("res://scripts/story/finale_creature.gd"))
		n.set("model", scene)
		for k in props:
			n.set(k, props[k])
		n.position = at
		_own(n, g)
		return n
	# Walkers: on islands of black rock in the lava, off the road.
	var placed := 0
	var tries := 0
	while placed < 14 and tries < 2000:
		tries += 1
		var x := rng.randf_range(CAVERN.position.x + 40, CAVERN.end.x - 40)
		var z := rng.randf_range(CAVERN.position.y + 40, CAVERN.end.y - 40)
		# (Near enough the road to be seen through the smoke.)
		var clear := _road_clear(x, z)
		if clear < 34.0 or clear > 100.0:
			continue
		var r := rng.randf_range(8.0, 12.0)
		# (A rock stack up to about the road's height, so they're seen over
		# the kerbs.)
		var top := LAVA_Y + rng.randf_range(19.0, 24.0)
		_part(_cyl(0.8, 1.0, 0.85, 10), basalt, Transform3D(Basis.from_scale(Vector3(r + 4.0, top - LAVA_Y + 3.0, r + 4.0)), Vector3(x, (top + LAVA_Y - 3.0) * 0.5, z)))
		_part(_cyl(1.0, 1.0, 1.0, 10), glow, Transform3D(Basis.from_scale(Vector3(r + 7.0, 0.6, r + 7.0)), Vector3(x, LAVA_Y + 0.3, z)))
		mk.call("Demon%d" % placed, demon, Vector3(x, top, z), {"height": rng.randf_range(13.0, 16.0), "anim": "Walk", "lit": 3.0,
			"radius": r, "speed": rng.randf_range(2.5, 4.0), "clockwise": placed % 2 == 0, "phase": rng.randf() * TAU})
		placed += 1
	# Fliers: demons on their wings, and red dragons, circling under the roof.
	var c := Vector3(CAVERN.get_center().x, 0, CAVERN.get_center().y)
	var flown := 0
	tries = 0
	while flown < 10 and tries < 2000:
		tries += 1
		var at := Vector3(rng.randf_range(CAVERN.position.x + 60, CAVERN.end.x - 60), LAVA_Y + rng.randf_range(35.0, 75.0), rng.randf_range(CAVERN.position.y + 60, CAVERN.end.y - 60))
		if _road_clear(at.x, at.z) > 70.0:
			continue
		var i := flown
		flown += 1
		mk.call("FlyingDemon%d" % i, flyer, at, {"height": rng.randf_range(8.0, 10.0), "anim": "Fast_Flying", "lit": 1.5,
			"radius": rng.randf_range(25.0, 60.0), "speed": rng.randf_range(10.0, 16.0), "clockwise": i % 2 == 1,
			"bob": 3.0, "bank": 14.0, "phase": rng.randf() * TAU})
	for i in 3:
		var at := c + Vector3(rng.randf_range(-120.0, 120.0), LAVA_Y + rng.randf_range(55.0, 80.0), rng.randf_range(-90.0, 90.0))
		mk.call("Dragon%d" % i, dragon, at, {"height": 14.0, "lit": 3.0, "radius": rng.randf_range(80.0, 120.0), "speed": 24.0,
			"clockwise": i == 1, "bob": 4.0, "bank": 22.0, "phase": float(i) * 2.1})
	# The pair at the way out, on rock pillars either side of the road,
	# bowing as you pass (nodding low, again and again).
	var d := _nd("climb", -15.0)
	var f := _frame(d)
	for side in [-1.0, 1.0]:
		var base: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * side * (W * 0.5 + 13.0)
		var top := (f[0] as Vector3).y - 1.0
		var r := 9.0
		_part(_cyl(1.0, 1.0, 0.8, 10), basalt, Transform3D(Basis.from_scale(Vector3(r, top - LAVA_Y, r)), Vector3(base.x, (top + LAVA_Y) * 0.5, base.z)))
		var n: Node3D = mk.call("BowingDemon%s" % ("L" if side < 0.0 else "R"), demon, Vector3(base.x, top, base.z),
			{"mode": "still", "height": 17.0, "anim": "Yes", "anim_speed": 0.5, "tilt": 32.0, "lit": 4.0})
		# Facing the road.
		var to_road: Vector3 = (f[0] as Vector3) - base
		n.rotation.y = atan2(to_road.x, to_road.z)


## The sea's surface, flat at y 0, with a gap round the tube where it goes
## down through it and comes back up (route points within a tube's reach
## of the surface): 40 m squares, cut into 4 m ones near the gap.
func _sea_surface(mat: Material, area: Rect2) -> MeshInstance3D:
	var rad := W * 0.5 + 3.0
	var pts: Array[Vector2] = []
	var d := _nd("shore", -120.0)
	while d < _nd("far_shore", 60.0):
		var p: Vector3 = _frame(d)[0]
		if p.y > -rad * 1.6 and p.y < rad * 0.7:
			pts.append(Vector2(p.x, p.z))
		d += 3.0
	var clear := rad + 1.5
	var near := func(x: float, z: float, r: float) -> bool:
		for q in pts:
			if absf(q.x - x) < r and absf(q.y - z) < r and q.distance_to(Vector2(x, z)) < r:
				return true
		return false
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var quad := func(x0: float, z0: float, s: float) -> void:
		var a := Vector3(x0, 0, z0)
		var b := Vector3(x0 + s, 0, z0)
		var cc := Vector3(x0 + s, 0, z0 + s)
		var dd := Vector3(x0, 0, z0 + s)
		for v in [a, b, cc, a, cc, dd]:
			st.add_vertex(v)
	var big := 40.0
	var x := area.position.x
	while x < area.end.x:
		var z := area.position.y
		while z < area.end.y:
			if not near.call(x + big * 0.5, z + big * 0.5, clear + big):
				quad.call(x, z, big)
			else:
				var sx := 0.0
				while sx < big:
					var sz := 0.0
					while sz < big:
						if not near.call(x + sx + 2.0, z + sz + 2.0, clear):
							quad.call(x + sx, z + sz, 4.0)
						sz += 4.0
					sx += 4.0
			z += big
		x += big
	var mi := MeshInstance3D.new()
	mi.name = "SeaSurface"
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## (Nov 11, Rauel) The weather and time of day: dawn, the sun sliding away,
## a stormy night by the fire realm, and a bright day after the sea
## (scripts/story/finale_weather.gd, the sky in shaders/finale_sky.gdshader).
func _weather(g: Node) -> void:
	var we := _root.find_child("WorldEnvironment", true, false) as WorldEnvironment
	if we and we.environment.sky and we.environment.sky.sky_material is ShaderMaterial:
		(we.environment.sky.sky_material as ShaderMaterial).shader = load("res://shaders/finale_sky.gdshader")
	var w := Node.new()
	w.name = "Weather"
	w.set_script(load("res://scripts/story/finale_weather.gd"))
	w.set("d_slide", _nd("farm1", -60.0))
	w.set("d_dusk", _nd("hill1", 60.0))
	w.set("d_rain", _nd("village"))
	w.set("d_night", _nd("orchard"))
	w.set("d_under", _nd("dive", -40.0))
	w.set("d_surface", _nd("surface", -60.0))
	w.set("d_tube", _nd("shore", -90.0))
	w.set("d_clear", _nd("deep"))
	w.set("d_tube_end", _nd("far_shore", 30.0))
	w.set("d_sky", _nd("sky_ramp"))
	# (Through the orb: you come out of heaven's light into dusk.)
	w.set("d_eve", _nd("helix_top", -240.0))
	w.set("d_eve_full", _nd("helix_top", 120.0))
	_own(w, g)


# ---------------------------------------------------------------- G: El Viento Estate
func _estate(g: Node) -> void:
	var stone := _mat(Color(0.86, 0.82, 0.74), 0.8)
	var roofm := _mat(Color(0.24, 0.26, 0.3), 0.7)
	var p := _on_ground(ESTATE.x, ESTATE.y)
	var h := _group("Mansion", g)
	h.position = p
	# The main house, two wings, a columned portico and a pitched roof.
	_solid_box("Main", Vector3(56, 20, 26), Transform3D(Basis.IDENTITY, Vector3(0, 10, 0)), stone, h)
	for side in [-1.0, 1.0]:
		_solid_box("Wing", Vector3(26, 14, 34), Transform3D(Basis.IDENTITY, Vector3(side * 40, 7, 4)), stone, h)
		var wr := PrismMesh.new()
		wr.size = Vector3(28, 6, 36)
		_own(_mi("WingRoof", wr, roofm, Transform3D(Basis.IDENTITY, Vector3(side * 40, 17, 4))), h)
	var rf := PrismMesh.new()
	rf.size = Vector3(58, 9, 28)
	_own(_mi("Roof", rf, roofm, Transform3D(Basis(Vector3.UP, PI * 0.5).scaled(Vector3(28.0 / 58.0, 1, 58.0 / 28.0)), Vector3(0, 24.5, 0))), h)
	for i in 6:
		_own(_mi("Column", _cyl(1.0, 18, -1.0, 12), _mat(Color(0.96, 0.95, 0.92), 0.6), Transform3D(Basis.IDENTITY, Vector3(-15 + i * 6, 9, -16))), h)
	var ped := PrismMesh.new()
	ped.size = Vector3(40, 6, 6)
	_own(_mi("Pediment", ped, stone, Transform3D(Basis.IDENTITY, Vector3(0, 21, -16))), h)
	for i in 14:
		for row in 2:
			_own(_mi("Window", _box(Vector3(2.4, 3.6, 0.3)), _mat(Color(1.0, 0.85, 0.55), 0.3, 0.0, 0.6), Transform3D(Basis.IDENTITY, Vector3(-26 + i * 4, 6 + row * 8, -13.2))), h)
	# A fountain in the forecourt, cypresses lining the drive, gate pillars.
	var fp := _on_ground(ESTATE.x - 8, ESTATE.y - 48)
	if _road_clear(fp.x, fp.z) > 6.0:
		_solid_cyl("FountainBasin", 8.0, 1.6, fp + Vector3(0, 0.8, 0), stone, g)
		_own(_mi("FountainWater", _cyl(7.2, 0.3, -1.0, 24), _mat(Color(0.3, 0.55, 0.7), 0.05, 0.2), Transform3D(Basis.IDENTITY, fp + Vector3(0, 1.5, 0))), g)
		_own(_mi("FountainTier", _cyl(1.2, 5.0, 0.6, 12), stone, Transform3D(Basis.IDENTITY, fp + Vector3(0, 3.6, 0))), g)
	var cyp := _cyl(1.0, 1.0, 0.0, 8)
	var cmat := _mat(Color(0.12, 0.28, 0.12), 0.9)
	var d := _nd("helix_low", 60.0)
	while d < _nd("estate", -6.0):
		var f := _frame(d)
		if (f[0] as Vector3).y < 30.0:
			for side in [-1.0, 1.0]:
				var q: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * side * (_width_at(d) * 0.5 + 5.0)
				if _road_clear(q.x, q.z) > 2.5:
					var gy := _ground_at(q.x, q.z)
					_part(cyp, cmat, Transform3D(Basis.from_scale(Vector3(2.2, 16, 2.2)), Vector3(q.x, gy + 8, q.z)))
		d += 14.0
	var gate := _frame(_nd("estate", -70.0))
	for side in [-1.0, 1.0]:
		var q: Vector3 = (gate[0] as Vector3) + (gate[2] as Vector3) * side * (_width_at(_nd("estate", -70.0)) * 0.5 + 3.0)
		_solid_box("GatePillar", Vector3(3, 9, 3), Transform3D(Basis.IDENTITY, Vector3(q.x, _ground_at(q.x, q.z) + 4.5, q.z)), stone, g)
	# Hedged gardens, wind-swept.
	var hedge := _box(Vector3(1.0, 1.0, 1.0))
	var hm := _mat(Color(0.2, 0.36, 0.16), 0.9)
	for i in 40:
		var x := ESTATE.x + rng.randf_range(-110, 110)
		var z := ESTATE.y + rng.randf_range(-90, 40)
		if _road_clear(x, z) < 6.0 or absf(x - ESTATE.x) < 60.0 and z > ESTATE.y - 20.0:
			continue
		var gy := _ground_at(x, z)
		_part(hedge, hm, Transform3D(Basis(Vector3.UP, rng.randf() * PI).scaled(Vector3(rng.randf_range(6, 14), 2.2, 1.6)), Vector3(x, gy + 1.1, z)))
	_estate_show(g, p)


## (Nov 12, Rauel) The celebration at the estate: flying saucers circling
## the house with flashing lights, fireworks over it as you come down the
## spiral, and the meteor rammed by flying saucers near the bottom
## (scripts/story/finale_ufos.gd, fireworks_show.gd, finale_meteor.gd).
func _estate_show(g: Node, p: Vector3) -> void:
	var ufos := Node3D.new()
	ufos.name = "Saucers"
	ufos.set_script(load("res://scripts/story/finale_ufos.gd"))
	ufos.position = p
	_own(ufos, g)
	var a := Area3D.new()
	a.name = "FireworksTrigger"
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(HELIX_R * 2.0 + 120.0, 160.0, HELIX_R * 2.0 + 300.0)
	cs.shape = box
	a.add_child(cs)
	a.position = Vector3(HELIX.x, 70.0, HELIX.y + 120.0)
	_own(a, g)
	var fw := Node3D.new()
	fw.name = "Fireworks"
	fw.set_script(load("res://scripts/fireworks_show.gd"))
	fw.set("trigger", NodePath("../FireworksTrigger"))
	fw.set("start_lap", 0)
	fw.set("center", p)
	fw.set("radius", Vector2(70.0, 200.0))
	fw.set("height", Vector2(60.0, 140.0))
	fw.set("every", 0.28)
	fw.set("spark_scale", 1.6)
	_own(fw, g)
	var m := Node3D.new()
	m.name = "Meteor"
	m.set_script(load("res://scripts/story/finale_meteor.gd"))
	# (Nov 12, Rauel: "It should be seen throughout that last stretch...
	# following them sort of... purely a background effect") It falls with
	# you all the way down the spiral, 360 m out from its middle (the road is
	# 120 out), and flying saucers ram it near the bottom, with the run to
	# the estate still to drive.
	m.set("d_trigger", _nd("helix_top", -110.0))   # (inside the orb: it's there as you come out)
	m.set("d_beam", _nd("helix_low", -100.0))
	m.set("axis", HELIX)
	# (360 out and 50 up keeps it 90 m or more from every road, the sky
	# ramp you climbed earlier included: it runs up beside the spiral.)
	m.set("orbit", 360.0)
	m.set("rise", 50.0)
	print("meteor: from %.0f, shot down at %.0f, %.0f m before the finish" % [_nd("helix_top", -110.0), _nd("helix_low", -100.0), _nd("estate") - _nd("helix_low", -100.0)])
	m.set("blast", load("res://assets/sfx/finale/nuclear_blast.ogg"))
	m.set("rumble", load("res://assets/sfx/finale/thunder_roll.ogg"))
	m.position = p
	# (Nov 12, CONFIRMED bug: Rauel never saw the meteor or the beam. The
	# Estate group is hidden while you're up in the sky, and the meteor was
	# in it. It gets its own group, never hidden.)
	_own(m, _group("MeteorShow", _root))


# ---------------------------------------------------------------- F: the sky
func _sky(g: Node) -> void:
	var box_c := Vector3(1170, 0, 2300)
	var box_s := Vector2(1900, 1300)
	# The Earth far below (shown only up in the sky: RealmZone).
	var earth := _group("EarthBelow", g)
	earth.add_to_group("realm_sky", true)
	earth.visible = false
	var em := StandardMaterial3D.new()
	em.albedo_texture = load("res://assets/finale/earth_map.jpg")
	em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var plane := PlaneMesh.new()
	plane.size = Vector2(EARTH_R * 2.0, EARTH_R * 2.0)
	var under := Vector3(950, EARTH_Y, 2250)
	_own(_mi("Earth", plane, em, Transform3D(Basis.IDENTITY, under)), earth)
	var rim := PlaneMesh.new()
	rim.size = Vector2(500000, 500000)
	var rm := _mat(Color(0.95, 0.96, 0.98), 1.0)
	rm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_own(_mi("WhiteRim", rim, rm, Transform3D(Basis.IDENTITY, under + Vector3(0, -8, 0))), earth)
	# The cloud layer: billows of white everywhere at CLOUD_Y, off the roads.
	var puffs: Array = []
	var cols: Array = []
	var n := 0
	var tries := 0
	while n < 360 and tries < 6000:
		tries += 1
		var x := box_c.x + rng.randf_range(-box_s.x * 0.5, box_s.x * 0.5)
		var z := box_c.z + rng.randf_range(-box_s.y * 0.5, box_s.y * 0.5)
		if _road_clear(x, z) < 30.0:
			continue
		# (A clear view of the Earth from the high road: no layer under it.)
		if Vector2(x, z).distance_to(Vector2(960, 2120)) < 520.0:
			continue
		var y := rng.randf_range(CLOUD_Y.x + 15.0, CLOUD_Y.y - 20.0)
		for k in 4:
			var r := rng.randf_range(14.0, 34.0)
			puffs.append(Transform3D(Basis.from_scale(Vector3(r * 1.4, r * 0.75, r * 1.2)), Vector3(x + rng.randf_range(-30, 30), y + rng.randf_range(-8, 10), z + rng.randf_range(-30, 30))))
			var v := rng.randf_range(0.9, 1.0)
			cols.append(Color(v, v, v * 1.02))
		n += 1
	# Islands of cloud up beside the sky road too.
	var d := _nd("summit")
	while d < _nd("helix_top"):
		var f := _frame(d)
		for side in [-1.0, 1.0]:
			if rng.randf() < 0.6:
				var q: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * side * rng.randf_range(60.0, 160.0) + Vector3(0, rng.randf_range(-70, 30), 0)
				# (Nov 12: none in front of the throne.)
				if Vector2(q.x - _throne_spot().x, q.z - _throne_spot().z).length() < 170.0:
					continue
				for k in 3:
					var r := rng.randf_range(12.0, 26.0)
					puffs.append(Transform3D(Basis.from_scale(Vector3(r * 1.4, r * 0.7, r * 1.2)), q + Vector3(rng.randf_range(-20, 20), rng.randf_range(-5, 6), rng.randf_range(-20, 20))))
					cols.append(Color(1, 1, 1))
		d += 70.0
	var cm := _vertex_color_mat(1.0)
	cm.emission_enabled = true
	cm.emission = Color(0.35, 0.36, 0.4)
	_scatter("Clouds", _sphere(1.0, 12), cm, puffs, cols, g, false)
	# Inside the cloud layer: white-out.
	var cz := Area3D.new()
	cz.name = "CloudFog"
	cz.set_script(load("res://scripts/dark_zone.gd"))
	cz.set("size", Vector3(box_s.x + 400.0, CLOUD_Y.y - CLOUD_Y.x, box_s.y + 400.0))
	cz.set("ambient", 1.0)
	cz.set("sun", 1.0)
	cz.set("tint", Color(0.93, 0.94, 0.96, 1.0))
	cz.set("tint_density", 0.03)
	cz.set("recapture", false)
	cz.position = Vector3(box_c.x, (CLOUD_Y.x + CLOUD_Y.y) * 0.5, box_c.z)
	_own(cz, g)
	# Above it: the sky, Connecticut gone, the Earth below.
	var rz := Area3D.new()
	rz.name = "SkyRealm"
	rz.set_script(load("res://scripts/realm_zone.gd"))
	rz.set("size", Vector3(box_s.x + 400.0, 1400.0, box_s.y + 400.0))
	rz.set("far", 14000.0)
	rz.position = Vector3(box_c.x, CLOUD_Y.y + 700.0, box_c.z)
	_own(rz, g)
	# A fall off the sky road respawns you on it.
	for side in [-1.0, 1.0]:
		_edge_catch("SkyCatch%s" % ("L" if side < 0 else "R"), _nd("sky_ramp", 40.0), _nd("helix_low"), side, g, 18.0, 8.0, 14.0)
	_sfx_loop("SkyWind", "res://assets/sfx/wind_rush_loop.wav", _frame(_nd("cruise"))[0] as Vector3, -4.0, 200.0, g)
	_meadow_life(g)
	_heaven(g)


## Adds a Finale creature (scripts/story/finale_creature.gd).
func _creature(nm: String, file: String, at: Vector3, props: Dictionary, g: Node) -> Node3D:
	var n := Node3D.new()
	n.name = nm
	n.set_script(load("res://scripts/story/finale_creature.gd"))
	n.set("model", load("res://assets/models/finale/" + file))
	for k in props:
		n.set(k, props[k])
	n.position = at
	_own(n, g)
	return n


## The first mesh in a model file (for the angels drawn many times over).
func _model_mesh(file: String) -> Mesh:
	var inst := (load("res://assets/models/finale/" + file) as PackedScene).instantiate()
	var mi := inst.find_child("*", true, false) as MeshInstance3D
	for c in inst.find_children("*", "MeshInstance3D", true, false):
		mi = c
		break
	var m: Mesh = mi.mesh if mi else null
	inst.free()
	return m


## (Nov 12, Rauel) After the sea: giant dinosaurs walking beside the road
## through the beach meadow, and giant birds flying alongside the climb
## into the sky.
func _meadow_life(g: Node) -> void:
	var gg := _group("MeadowLife", g)
	var a := _nd("far_shore", -20.0)
	var b := _nd("sky_ramp", 40.0)
	# Somewhere beside this stretch, `near..far` metres off the road, on the
	# ground and off the sea.
	var spot := func(near: float, far: float, r: float) -> Vector3:
		for t in 300:
			var f := _frame(rng.randf_range(a, b))
			var sd := -1.0 if rng.randf() < 0.5 else 1.0
			var q: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * sd * rng.randf_range(near, far)
			if SEA.grow(20.0).has_point(Vector2(q.x, q.z)):
				continue
			var ok := true
			for k in 8:
				var ang := TAU * float(k) / 8.0
				var x := q.x + cos(ang) * r
				var z := q.z + sin(ang) * r
				if _road_clear(x, z) < near * 0.6 or SEA.grow(10.0).has_point(Vector2(x, z)):
					ok = false
					break
			if ok:
				return Vector3(q.x, _ground_at(q.x, q.z), q.z)
		return Vector3.INF
	var walkers := [
		["TRex", "t_rex.glb", 2, 16.0, 20.0, "Walk", 5.0],
		["Stegosaurus", "stegosaurus.glb", 2, 10.0, 12.0, "Walk", 3.5],
		["Raptor", "velociraptor.glb", 4, 6.0, 7.0, "Run", 9.0],
	]
	for w in walkers:
		for i in int(w[2]):
			var r := rng.randf_range(14.0, 24.0)
			var at: Vector3 = spot.call(30.0, 70.0, r)
			if at == Vector3.INF:
				continue
			_creature("%s%d" % [w[0], i], str(w[1]), at, {"height": rng.randf_range(float(w[3]), float(w[4])), "anim": str(w[5]),
				"radius": r, "speed": float(w[6]), "clockwise": i % 2 == 0, "phase": rng.randf() * TAU}, gg)
	# Long-necks standing in the meadow, heads swaying, and an armoured one.
	for i in 3:
		var at: Vector3 = spot.call(45.0, 90.0, 12.0)
		if at != Vector3.INF:
			var dn: Node3D = _creature("Diplodocus%d" % i, "diplodocus.glb", at, {"mode": "still", "height": rng.randf_range(26.0, 34.0), "sway": 2.5, "phase": float(i)}, gg)
			dn.rotation.y = rng.randf() * TAU
	var al: Vector3 = spot.call(35.0, 60.0, 10.0)
	if al != Vector3.INF:
		var an: Node3D = _creature("Allosaurus", "allosaurus.glb", al, {"mode": "still", "height": 14.0, "sway": 2.0}, gg)
		var rd: Vector3 = _frame(_nd("meadow"))[0]
		an.rotation.y = atan2(rd.x - al.x, rd.z - al.z)
	# Giant birds: macaws flying alongside the climb up into the clouds,
	# and black birds wheeling over the meadow.
	for i in 4:
		var sd := -1.0 if i % 2 == 0 else 1.0
		_creature("Macaw%d" % i, "parrot.glb", _frame(_nd("meadow"))[0], {"mode": "follow", "length": 9.0,
			"d0": _nd("meadow"), "d1": _nd("clouds", -30.0), "lead": 28.0 + 10.0 * float(i), "side": sd * rng.randf_range(24.0, 34.0),
			"rise": rng.randf_range(8.0, 18.0), "bob": 3.0, "phase": float(i) * 1.3}, gg)
	for i in 6:
		var f := _frame(rng.randf_range(a, b))
		var at: Vector3 = (f[0] as Vector3) + Vector3(rng.randf_range(-60.0, 60.0), rng.randf_range(35.0, 70.0), rng.randf_range(-60.0, 60.0))
		# (Nov 12, Rauel: they "kinda just stayed there": now quicker, in
		# tighter swooping circles.)
		# (Nov 12, CONFIRMED: the crow model lay on its side, body along x and
		# wings up and down, so they flew sideways, wings on edge: "flying
		# awkwardly". The model file is turned the right way up, head to +z;
		# `length` is now really nose to tail, and the circles are wider.)
		_creature("Bird%d" % i, "bird.glb", at, {"length": rng.randf_range(15.0, 20.0), "radius": rng.randf_range(40.0, 65.0), "speed": rng.randf_range(22.0, 28.0),
			"clockwise": i % 2 == 0, "bob": 5.0, "bank": 22.0, "phase": rng.randf() * TAU}, gg)


## Where the throne stands: on past the high view of the Earth, in line
## with the road up from the gates, so it's ahead of you all the way up.
func _throne_spot() -> Vector3:
	var ev: Vector3 = _frame(_nd("earth_view"))[0]
	var gp: Vector3 = _frame(_nd("summit", -70.0))[0]
	var ahead := Vector3(ev.x - gp.x, 0.0, ev.z - gp.z).normalized()
	return Vector3(ev.x, ev.y - 35.0, ev.z) + ahead * 290.0


## (Nov 12, Rauel) Heaven, above the clouds: the pearly gates opening as
## the cars arrive, rows of angels with trumpets along the road, a giant
## empty throne with winged angels round it, and a huge bright white orb the
## road runs straight through (Wadsworth's bright opening, ten times over).
func _heaven(g: Node) -> void:
	var gg := _group("Heaven", g)
	# (Nov 12, Rauel: the angels and the gates glowing gold.)
	var pearl := _mat(Color(1.0, 0.78, 0.3), 0.3, 0.5, 1.1)
	var gold := _mat(Color(1.0, 0.8, 0.35), 0.25, 0.7, 1.6)
	var puff := _mat(Color(1.0, 1.0, 1.0), 1.0, 0.0, 0.35)
	# The gates, across the road as you come up out of the clouds.
	var gd := _nd("summit", -70.0)
	var gf := _frame(gd)
	var fwd: Vector3 = gf[1]
	fwd.y = 0.0
	fwd = fwd.normalized()
	var gate := Node3D.new()
	gate.name = "PearlyGates"
	gate.set_script(load("res://scripts/story/finale_gate.gd"))
	gate.set("gate_sound", load("res://assets/sfx/finale/gate_open.ogg"))
	gate.set("fanfare", load("res://assets/sfx/finale/trumpets.ogg"))
	gate.set("trigger", 130.0)
	gate.set("open_time", 2.2)
	# (Its x along the road, its z across it: the model's doors span z.)
	gate.transform = Transform3D(Basis(fwd, Vector3.UP, fwd.cross(Vector3.UP)), (gf[0] as Vector3) + Vector3(0, -0.4, 0))
	var gs := (W + 16.0) / 8.0          # the model is 8 wide
	var posts := MeshInstance3D.new()
	posts.name = "Posts"
	posts.mesh = _model_mesh("gate_posts.glb")
	posts.material_override = pearl
	posts.scale = Vector3.ONE * gs
	gate.add_child(posts)
	for side in ["L", "R"]:
		var hinge := Node3D.new()
		hinge.name = "Door" + side
		var hz := 3.8616 * gs
		hinge.position = Vector3(0, 0, -hz if side == "L" else hz)
		hinge.rotation.y = 0.0 if side == "L" else PI
		var door := MeshInstance3D.new()
		door.name = "Bars"
		door.mesh = _model_mesh("gate_door.glb")
		door.material_override = gold
		door.scale = Vector3.ONE * gs
		hinge.add_child(door)
		gate.add_child(hinge)
	_own(gate, gg)
	_light("GateGlow", (gf[0] as Vector3) + Vector3(0, 14, 0), Color(1.0, 0.95, 0.8), 3.0, 70.0, gg)
	# A winged angel on a cloud either side of the gates.
	var gright := fwd.cross(Vector3.UP)
	for k in 2:
		var sd := -1.0 if k == 0 else 1.0
		var at: Vector3 = (gf[0] as Vector3) + gright * sd * (W * 0.5 + 22.0) + Vector3(0, -2.0, 0)
		var an: Node3D = _creature("GateAngel%d" % k, ["angel1.glb", "angel9.glb"][k], at, {"mode": "still", "height": 24.0,
			"tint": Color(1.0, 0.78, 0.3), "glow": 1.2, "awake_range": 1200.0}, gg)
		an.rotation.y = atan2(-fwd.x, -fwd.z)
		_part(_sphere(1.0, 10), puff, Transform3D(Basis.from_scale(Vector3(14, 5, 12)), at + Vector3(0, -2.5, 0)))
	# Rows of angels with trumpets, on little clouds both sides of the road,
	# from the gates to the high view of the Earth.
	var tm := _model_mesh("trumpet_angel.glb")
	var th := 13.0
	var ts := th / 12.8                  # (the model is 12.8 tall)
	var xfs: Array[Transform3D] = []
	var d := gd + 45.0
	while d < _nd("earth_view", -30.0):
		var f := _frame(d)
		var fw: Vector3 = f[1]
		fw.y = 0.0
		fw = fw.normalized()
		for sd in [-1.0, 1.0]:
			var at: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * sd * (W * 0.5 + 9.0) + Vector3(0, -1.0, 0)
			# Facing across the road, trumpets raised over it (the model's
			# trumpet points along +z).
			var face := Basis(Vector3.UP, atan2(-sd * (f[2] as Vector3).x, -sd * (f[2] as Vector3).z))
			xfs.append(Transform3D(face.scaled(Vector3.ONE * ts), at))
			_part(_sphere(1.0, 8), puff, Transform3D(Basis.from_scale(Vector3(6, 2.4, 6)), at + Vector3(0, -1.2, 0)))
		d += 34.0
	var whites: Array = []
	for i in xfs.size():
		whites.append(Color.WHITE)
	var mmi: MultiMeshInstance3D = load("res://scripts/scatter_mesh.gd").make("TrumpetAngels", tm, xfs, whites)
	mmi.material_override = pearl
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(mmi, gg)
	# The throne: giant, golden and empty, on a bank of cloud straight ahead
	# at the end of the angels' road (the road turns away just before it),
	# facing you all the way up.
	var cruise: Vector3 = _frame(gd)[0]       # (what it faces: the gates)
	var tc := _throne_spot()
	var tn: Node3D = _creature("Throne", "throne.glb", tc, {"mode": "still", "height": 260.0, "tint": Color(1.0, 0.82, 0.4), "glow": 0.45,
		"awake_range": 3000.0}, gg)
	tn.rotation.y = atan2(cruise.x - tc.x, cruise.z - tc.z)
	for k in 14:
		var ang := TAU * float(k) / 14.0
		var r := rng.randf_range(60.0, 105.0)
		var q := tc + Vector3(cos(ang) * r, rng.randf_range(-12.0, 2.0), sin(ang) * r)
		_part(_sphere(1.0, 12), puff, Transform3D(Basis.from_scale(Vector3(rng.randf_range(40, 60), rng.randf_range(14, 22), rng.randf_range(40, 60))), q))
	_light("ThroneGlow", tc + Vector3(0, 70, 0) + (cruise - tc).normalized() * 60.0, Color(1.0, 0.9, 0.7), 4.0, 220.0, gg)
	# Winged angels round it, standing guard on the clouds.
	var faces := (cruise - tc).normalized()
	var models := ["angel1.glb", "angel4.glb", "angel5.glb", "angel6.glb", "angel9.glb", "angel4.glb"]
	for k in 6:
		var ang := atan2(faces.z, faces.x) + deg_to_rad(-75.0 + 30.0 * float(k))
		var at := tc + Vector3(cos(ang) * 120.0, 18.0, sin(ang) * 120.0)
		var an: Node3D = _creature("ThroneAngel%d" % k, models[k], at, {"mode": "still", "height": 34.0,
			"tint": Color(1.0, 0.78, 0.3), "glow": 1.2, "awake_range": 3000.0}, gg)
		an.rotation.y = atan2(cruise.x - at.x, cruise.z - at.z)
		_part(_sphere(1.0, 10), puff, Transform3D(Basis.from_scale(Vector3(18, 7, 16)), at + Vector3(0, -3.0, 0)))
	# The orb: the road runs straight through it, and inside it everything
	# but the road is white light.
	var od := _nd("helix_top", -120.0)
	var oc: Vector3 = _frame(od)[0]
	var orb_r := 120.0
	# (Nov 12, Rauel: "it's grey, instead of a blinding golden/white")
	var om := ShaderMaterial.new()
	om.shader = load("res://shaders/finale_orb.gdshader")
	_own(_mi("Orb", _sphere(orb_r, 32), om, Transform3D(Basis.IDENTITY, oc)), gg)
	var halo := StandardMaterial3D.new()
	halo.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	halo.albedo_color = Color(1.0, 0.85, 0.45, 0.3)
	halo.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo.cull_mode = BaseMaterial3D.CULL_FRONT
	_own(_mi("OrbHalo", _sphere(orb_r * 1.25, 32), halo, Transform3D(Basis.IDENTITY, oc)), gg)
	_light("OrbLight", oc, Color(1.0, 0.98, 0.92), 6.0, orb_r * 2.2, gg)


## (Nov 27, Rauel) Heaven's road is clear glass, like Jester's Courtyard's
## crossing over the ball pit: thick panes (6 m) sloped with the road, steel
## seams, low glass rails, from the summit to the orb.
func _heaven_glass(g: Node) -> void:
	var glass := _mat(Color(0.82, 0.93, 1.0, 0.22), 0.03, 0.1)
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var steel := _mat(Color(0.85, 0.75, 0.45), 0.3, 0.8)
	var d0 := _nd("summit")
	var d1 := _nd("helix_top")
	# No deck there (set on the finished road, not its control points: those
	# would shift the rest of the level's random dressing). The road builds
	# its mesh when the level loads.
	var mp := main_path as Path3D
	var gaps: PackedInt32Array = mp.get("point_gap")
	var bars: PackedInt32Array = mp.get("point_barriers")
	if gaps.size() != mp.curve.point_count:
		gaps.resize(mp.curve.point_count)
	for i in mp.curve.point_count:
		var off := mp.curve.get_closest_offset(mp.curve.get_point_position(i))
		if off >= d0 - 0.5 and off < d1 - 0.5:
			gaps[i] = 1
			if i < bars.size():
				bars[i] = 0
	mp.set("point_gap", gaps)
	mp.set("point_barriers", bars)
	var d := d0
	var k := 0
	while d < d1 - 0.5:
		var dn := minf(d + 6.0, d1)
		var a: Vector3 = _frame(d)[0]
		var b: Vector3 = _frame(dn)[0]
		var w := _width_at((d + dn) * 0.5)
		var fwd := (b - a).normalized()
		var basis := Basis.looking_at(fwd, Vector3.UP)
		var p := (a + b) * 0.5 - basis.y * 0.15
		var pane := _solid_box("Glass%d" % k, Vector3(w, 0.3, a.distance_to(b) + 0.15), Transform3D(basis, p), glass, g, "glass")
		pane.set_meta("surface", "glass")
		if k % 2 == 0:
			_own(_mi("Seam%d" % k, _box(Vector3(w, 0.32, 0.25)), steel, Transform3D(basis, p + basis * Vector3(0, 0.01, a.distance_to(b) * 0.5))), g)
		for side: float in [-1.0, 1.0]:
			_solid_box("Rail%d_%d" % [k, int(side)], Vector3(0.25, 1.3, a.distance_to(b) + 0.2), Transform3D(basis, p + basis * Vector3(side * (w * 0.5 + 0.12), 0.8, 0)), glass, g)
		d = dn
		k += 1


## Everything of Connecticut's (the ground, the sea, the scenery, and the
## roads below the clouds) is hidden while you're up in the sky.
func _roadside_dressing() -> void:
	super._roadside_dressing()
	# The sky road gets its own meshes (road_path.gd split_y): the ones below
	# it are hidden up there with the rest.
	main_path.set("split_y", CLOUD_Y.x)
	for sr in side_roads:
		(sr.path as Node).set("split_y", CLOUD_Y.x)
	# (Nov 27) Heaven's glass road, last of all (no random draws after it).
	_heaven_glass(_group("HeavenGlass"))
	for c in _root.get_children():
		var nm := str(c.name)
		if nm in ["Terrain", "Country", "FireRealm", "Coast", "Sea", "Estate", "Roadside"] or nm.begins_with("Horizon") or (c is MeshInstance3D and nm.begins_with("@")):
			c.add_to_group("realm_ground", true)
