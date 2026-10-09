extends "res://tools/arena_kit.gd"
## Track: Captain Kidd's Treasure Lane (Charles Island, Milford, CT), from
## the Connecticut track bible part 3. The island is in view from the
## start: along the beach → out along the tombolo (the sandbar, or the
## shallow-water short cut) → round the island's rocky east shore (rock
## falls) → through the ruins (arch, roofless chapel, old cemetery) → the
## treasure cave → up the gangplank onto the galleon (cannons, masts), down
## through the hold and out of the broken hull back onto the island → the
## rough western shore (waves) → back along the return causeway as the
## tide comes in → the beach sprint.
## Run: godot --headless --path . --script res://tools/build_captain_kidd.gd

const Y := 0.4
const SEA_Y := -0.3
const ISLAND := Vector2(20, -220)
const DECK := 8.5
const HOLD := 2.4
const SHIP_X0 := -162.0
const SHIP_X1 := -55.0
const SHIP_Z0 := -414.0
const SHIP_Z1 := -384.0
var arc_targets := {}


func _configure() -> void:
	OUT = "res://scenes/tracks/captain_kidd.tscn"
	TRACK_ID = "captain_kidd"
	TRACK_NAME = "Captain Kidd's Treasure Lane"
	MUSIC = "kidd"
	KILL_HEIGHT = -12.0
	GRID_X0 = -320.0
	GRID_Z0 = -520.0
	GRID_X1 = 300.0
	GRID_Z1 = 420.0
	TERRAIN_SURFACE = "sand"
	TERRAIN_PARAMS = {"volcano": Vector2(9999, 9999), "lake": Vector3(9999, 9999, 1),
		"sea_level": SEA_Y, "sand": Color(0.86, 0.76, 0.56),
		"grass_a": Color(0.34, 0.5, 0.2), "grass_b": Color(0.25, 0.4, 0.15),
		"rock_a": Color(0.62, 0.6, 0.56), "rock_b": Color(0.45, 0.44, 0.42)}
	# Lap 1 is morning; the DayCycle takes it to late afternoon, then night.
	SKY = {"top": Color(0.38, 0.58, 0.88), "horizon": Color(0.92, 0.86, 0.8), "ground": Color(0.3, 0.35, 0.4), "saturation": 1.0}
	SUN = {"color": Color(1.0, 0.9, 0.78), "energy": 1.05, "rot": Vector3(-25, 110, 0)}
	# (Oct 8 restyle, from the level concept: a golden afternoon over
	# turquoise water. Lap 1 is that afternoon; the SkyCycle takes lap 2 to
	# sunset and lap 3 to a moonlit night, switching in the treasure cave.)
	LOOK = {"sky": "table_mountain_2_puresky", "asphalt": Color(2.4, 2.4, 2.6), "warmth": 0.75, "nature": true, "kerbs": true, "roadside": true,
		"min_sun": 30.0, "haze": 0.0009, "saturation": 1.22}
	DRESS_OK = func(_x, _z, gy): return gy > SEA_Y + 1.1
	AMBIENT = 0.8
	FOG = {"color": Color(0.85, 0.84, 0.86), "density": 0.0011}
	CHECKPOINTS = ["start", "tombolo", "island_in", "cliffs", "ruins", "cave", "deck", "hold", "west_shore", "return_in", "return"]
	PADS = [["beach", 0.0, 0.0], ["return", 0.0, 0.0], ["west2", 0.0, 0.0]]
	ITEM_ROWS = [[0, 1, 0.5], [2, 3, 0.5], [5, 6, 0.3], [9, 10, 0.5]]
	AMBIENCE_SPOTS = [["Shore", Vector3(0, 0, 150)]]
	WIND_DB = -16.0
	ROAD_SIDE_COLOR = Color(0.62, 0.55, 0.42)


func _arc(from_name: String, from: Vector3, to: Vector3, t: float, w: float, steps := 6) -> void:
	arc_targets[from_name] = [to, t]
	var g := Vector3.DOWN * 30.0
	var s := from + Vector3.UP * 0.6
	var v := (to - s - 0.5 * g * t * t) / t
	for i in range(1, steps):
		var tt := t * float(i) / steps
		var q := s + v * tt + 0.5 * g * tt * tt
		if i == steps - 1:
			q.y = to.y + 0.3
		_pt(q.x, q.y, q.z, w, 9, "", 1, 0, 0)


# ---------------------------------------------------------------- route
func _route() -> void:
	# Sector 1: the mainland beach, the island across the water.
	_pt(-150, Y, 270, 18, 14, "grid")
	_pt(-115, Y, 270, 18, 14, "start")
	_pt(-40, Y, 266, 18, 14, "beach")
	_pt(30, Y, 256, 16, 14, "")
	_pt(70, Y, 228, 14, 14, "")
	# Sector 2: the tombolo, out to the island (the sand bulges east; the
	# shallow-water short cut runs straight down the inside).
	_pt(86, Y, 190, 12, 14, "tombolo")
	_pt(102, Y, 136, 12, 14, "")
	_pt(98, Y, 80, 12, 14, "causeway_mid")
	_pt(78, Y, 20, 12, 14, "")
	_pt(70, Y, -40, 12, 14, "island_in")
	# Sector 3: the rocky east shore, the island rising on the left.
	_pt(82, 1.0, -112, 12, 0, "shore")
	_pt(122, 1.5, -158, 12, 0, "")
	_pt(140, 2.0, -220, 12, 0, "cliffs")
	_pt(124, 3.0, -282, 12, 0, "")
	# Sector 4: the ruins.
	_pt(90, 6.0, -300, 11, 8, "ruins")
	_pt(60, 7.0, -316, 11, 8, "chapel")
	_pt(34, 5.0, -330, 11, 8, "cemetery")
	# Sector 5: the treasure cave along the north shore.
	_pt(14, 1.6, -345, 11, 9, "cave_in")
	_pt(-15, 0.9, -352, 11, 9, "cave")
	_pt(-42, 0.9, -346, 11, 9, "cave_out")
	# Sector 6: the galleon. Up the gangplank, along the deck to the stern,
	# round, down through the hatch into the hold, out the broken hull.
	_pt(-54, 4.2, -366, 10, 1, "gangplank", 0, 0, 3)
	_pt(-66, DECK, -388, 11, 1, "deck_in", 0, 0, 3)
	_pt(-96, DECK, -392, 11, 1, "deck", 0, 0, 3)
	_pt(-128, DECK, -391, 11, 1, "", 0, 0, 3)
	_pt(-146, DECK, -393, 11, 1, "stern", 0, 0, 3)
	_pt(-153, DECK, -399, 10, 1, "", 0, 0, 3)
	_pt(-146, DECK, -405, 10, 1, "", 0, 0, 3)
	_pt(-130, 6.0, -405, 10, 1, "hatch", 0, 0, 3)
	_pt(-112, HOLD, -405, 10, 1, "hold", 0, 0, 3)
	_pt(-96, HOLD, -404, 10, 1, "", 0, 0, 3)
	_pt(-84, HOLD, -403, 10, 1, "breach", 1, 0, 0)
	_arc("breach", Vector3(-84, HOLD, -403), Vector3(-83, 1.5 + 0.6, -331), 1.0, 12.0)
	# Sector 7: the rough western shore.
	_pt(-80, 1.5, -338, 13, 14, "land", 0, 1, 3)
	_pt(-96, 1.5, -300, 12, 14, "", 0, 1, 3)
	_pt(-114, 1.5, -250, 11, 14, "west_shore", 0, 1, 3)
	_pt(-120, 1.5, -200, 11, 14, "", 0, 1, 3)
	_pt(-106, 1.5, -150, 12, 14, "west2", 0, 1, 3)
	_pt(-82, 1.0, -112, 12, 14, "", 0, 1, 3)
	_pt(-64, Y, -82, 12, 14, "return_in", 0, 1, 3)
	# Sector 8: the return causeway, the tide higher now.
	_pt(-60, Y, -30, 12, 14, "", 0, 1, 3)
	_pt(-58, Y, 40, 12, 14, "return", 0, 1, 3)
	_pt(-60, Y, 120, 12, 14, "", 0, 1, 3)
	_pt(-62, Y, 186, 13, 14, "mainland", 0, 1, 3)
	# Sector 9: the beach sprint.
	_pt(-84, Y, 214, 16, 14, "")
	_pt(-128, Y, 226, 16, 14, "")
	_pt(-168, Y, 246, 16, 14, "")
	_close()


func _side_roads() -> void:
	# The shallow-water short cut down the inside of the tombolo's bend.
	var c: Array = []
	var a := _frame(_nd("tombolo", 8.0))
	var b := _frame(_nd("island_in", -16.0))
	_sp(c, (a[0] as Vector3).x, Y, (a[0] as Vector3).z, 10, 18, "shallow_a", 0, 1, 0)
	_sp(c, 84, 0.0, 120, 9, 18, "", 0, 1, 0)
	_sp(c, 80, 0.0, 60, 9, 18, "", 0, 1, 0)
	_sp(c, 74, 0.0, 10, 9, 18, "", 0, 1, 0)
	_sp(c, (b[0] as Vector3).x, Y, (b[0] as Vector3).z, 10, 14, "shallow_b", 0, 1, 0)
	_side_road("ShallowCut", c)


func _base_height(x: float, z: float) -> float:
	var r := Vector2(x - ISLAND.x, z - ISLAND.y).length()
	var island := -3.0 + 30.0 * (1.0 - smoothstep(55.0, 150.0, r)) + _noise(x, z) * 3.0 * (1.0 - smoothstep(60.0, 140.0, r))
	var mainland := -3.0 + 4.5 * smoothstep(195.0, 230.0, z) + _noise(x * 0.7, z * 0.7) * 1.5 * smoothstep(230.0, 300.0, z)
	return maxf(island, mainland)


func _edge_y(_x: float, z: float) -> float:
	return 1.5 if z > 230.0 else SEA_Y - 3.0


func _rect_dist(x: float, z: float, r: Rect2) -> float:
	var dx := maxf(r.position.x - x, x - r.end.x)
	var dz := maxf(r.position.y - z, z - r.end.y)
	if dx <= 0.0 and dz <= 0.0:
		return maxf(dx, dz)
	return Vector2(maxf(dx, 0.0), maxf(dz, 0.0)).length()


# ---------------------------------------------------------------- features
func _features() -> void:
	_root.set_meta("headlights", true)
	_sea()
	_mainland()
	_east_shore()
	_ruins()
	_cave()
	_ship()
	_west_shore()
	_landing_mud()
	_ufo()
	_sky_cycle()
	_trees(170, -120, -360, 160, -80, func(x, z, gy): return gy > 5.0 and _road_clear(x, z) > 7.0, _root, Color(0.18, 0.36, 0.14), Color(0.28, 0.45, 0.18), 7.0, Vector2(7.0, 13.0), true)
	_rocks(220, -140, -380, 170, -60, func(_x, _z, gy): return gy > SEA_Y - 1.5 and gy < 4.0, _root, Vector2(0.6, 2.6), Color(0.42, 0.4, 0.38), 3.0)
	_sfx_loop("Gulls", "res://assets/sfx/gulls_loop.wav", Vector3(0, 6, 120), -8.0, 120.0, _root)
	_concept()


## The easy-to-miss right turn after the ship: mud either side of it, and
## sit in that too long and a pirate's hook comes up and drags you under.
func _landing_mud() -> void:
	var g := _group("LandingMud")
	_mud_banks("MudBanks", _nd("land", -2.0), _nd("land", 50.0), 18.0, g)
	var areas: Array[Rect2] = [Rect2(-130, -372, 90, 90)]
	_mud_field("MudField", "hook", 4.0, g, areas, 30.0)
	var f := _frame(_nd("land", 16.0))
	var p: Vector3 = (f[0] as Vector3) - (f[2] as Vector3) * (_width_at(_nd("land", 16.0)) * 0.5 + 3.0)
	_label("▶ ▶ ▶", Vector3(p.x, _ground_at(p.x, p.z) + 2.6, p.z), -(f[1] as Vector3) * Vector3(1, 0, 1), 90, Color(1.0, 0.85, 0.3), g)


## Lap 2: a flying saucer arrives over the long straight. Lap 3: it beams
## cars up (boost and jump to get away).
func _ufo() -> void:
	var u := Node3D.new()
	u.name = "UFO"
	u.set_script(load("res://scripts/ufo.gd"))
	var a: Vector3 = _frame(_nd("return_in", 10.0))[0]
	var b: Vector3 = _frame(_nd("mainland", -10.0))[0]
	u.set("a", a)
	u.set("b", b)
	_own(u, _root)


## The concept's golden afternoon, then sunset, then a moonlit night: one
## photo sky per lap (SkyCycle). The change happens in the treasure cave,
## so you come out of it into a different time of day.
func _sky_entry(sky: String, exposure: float, el: float, yaw: float, warmth: float, sun_energy: float, ambient: float, fog: Color, haze: float, night := false, sun_color := Color(0, 0, 0, 0)) -> Dictionary:
	var info: Dictionary = SKIES[sky]
	var az := 180.0 - yaw
	var col: Color = sun_color if sun_color.a > 0.0 else (info.sun as Color).lerp(Color(1.0, 0.74, 0.46), warmth)
	return {"sky": sky, "exposure": exposure, "sky_rot": deg_to_rad(float(info.u) * 360.0 - az),
		"sun_rot": Vector3(-el, yaw, 0), "sun_color": col, "sun_energy": sun_energy,
		"ambient": ambient, "fog": fog, "haze": haze, "night": night, "clip": -90.0,
		"ground": info.get("ground", Color(0.15, 0.15, 0.15))}


func _sky_cycle() -> void:
	var sc := Node.new()
	sc.name = "SkyCycle"
	sc.set_script(load("res://scripts/sky_cycle.gd"))
	var info: Dictionary = SKIES["table_mountain_2_puresky"]
	var laps: Array[Dictionary] = [
		_sky_entry("table_mountain_2_puresky", float(info.energy), 30.0, SUN.rot.y, 0.75, 1.9, 0.6, SKY.horizon, 0.0009),
		_sky_entry("belfast_sunset_puresky", 0.75, 13.0, 250.0, 0.6, 1.6, 0.5, Color(0.95, 0.66, 0.48), 0.0011),
		_sky_entry("qwantani_moonrise_puresky", 0.22, 32.0, 290.0, 0.0, 0.38, 0.2, Color(0.06, 0.08, 0.14), 0.0012, true, Color(0.6, 0.7, 1.0)),
	]
	sc.set("laps", laps)
	_own(sc, _root)
	var sw := Area3D.new()
	sw.name = "SkySwitch"
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(14, 10, 14)
	cs.shape = box
	sw.add_child(cs)
	sw.position = (_frame(_nd("cave"))[0] as Vector3) + Vector3(0, 3, 0)
	_own(sw, _root)
	sc.set("switch_area", NodePath("../SkySwitch"))


func _sea() -> void:
	var g := _group("Sea")
	g.set_script(load("res://scripts/tide.gd"))
	g.set("levels", PackedFloat32Array([0.0, 0.22, 0.42]))
	var sea := ShaderMaterial.new()
	sea.shader = load("res://shaders/sea.gdshader")
	sea.set_shader_parameter("shallow", Color(0.1, 0.62, 0.64))
	sea.set_shader_parameter("deep", Color(0.03, 0.3, 0.5))
	sea.set_shader_parameter("shore_point", Vector2(20, -150))
	var q := PlaneMesh.new()
	q.size = Vector2(3000, 3000)
	_own(_mi("Water", q, sea, Transform3D(Basis.IDENTITY, Vector3(0, SEA_Y, -100))), g)
	# Drive off into the Sound and you're put back.
	_catch("SeaCatch", Vector3(0, SEA_Y - 2.4, -100), Vector3(700, 2.0, 900), 0.0, _root)
	# Distant boats.
	for i in 6:
		var p := Vector3(rng.randf_range(-300, 300), SEA_Y, rng.randf_range(-500, 100))
		if absf(p.x) < 200.0 and p.z > -460.0:
			p.x = 260.0 * signf(p.x + 0.01)
		_sailboat(p, rng.randf() * TAU, g)


# ---- Sector 1: the beach
func _mainland() -> void:
	var g := _group("Mainland")
	var wood := _mat(Color(0.55, 0.45, 0.32), 0.9)
	for i in 30:
		var p := Vector3(-260.0 + i * 16.0, 0, 300.0 + rng.randf_range(-4, 4))
		if _road_clear(p.x, p.z) < 3.0:
			continue
		p.y = _ground_at(p.x, p.z)
		_own(_mi("DuneFence", _box(Vector3(14.0, 1.0, 0.1)), wood, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.1, 0.1)), p + Vector3(0, 0.6, 0))), g)
	var grass: Array = []
	for i in 300:
		var p := Vector3(rng.randf_range(-300, 280), 0, rng.randf_range(290, 400))
		if _road_clear(p.x, p.z) < 2.0:
			continue
		p.y = _ground_at(p.x, p.z)
		grass.append(Transform3D(Basis.from_scale(Vector3(0.5, 1.2, 0.5)), p + Vector3(0, 0.5, 0)))
	_scatter("DuneGrass", _cyl(0.4, 1.0, 0.05, 5), _mat(Color(0.55, 0.6, 0.3), 0.9), grass, [], g, false)
	# Fishermen at the water's edge (well off the line), a lifeguard chair.
	for i in 5:
		var p := Vector3(-260.0 + i * 50.0, 0, 205.0)
		if _road_clear(p.x, p.z) < 6.0:
			continue
		p.y = maxf(_ground_at(p.x, p.z), SEA_Y)
		_person(p, g, i)
		_own(_mi("Rod", _cyl(0.04, 5.0, 0.02, 4), _mat(Color(0.2, 0.2, 0.2), 0.5), Transform3D(Basis(Vector3.RIGHT, -0.9), p + Vector3(0, 2.5, -1.8))), g)
	var lc := Vector3(10, 1.5, 300)
	_own(_mi("LifeguardChair", _box(Vector3(2.4, 5.0, 2.4)), _mat(Color(0.95, 0.95, 0.95), 0.7), Transform3D(Basis.IDENTITY, lc + Vector3(0, 2.5, 0))), g)
	_label("CHARLES ISLAND  -  CROSS AT LOW TIDE ONLY", Vector3(-40, 4.0, 284), Vector3(0, 0, -1), 60, Color(0.95, 0.9, 0.7), g)
	_own(_mi("WarnBoard", _box(Vector3(18, 2.2, 0.2)), _mat(Color(0.15, 0.3, 0.45), 0.6), Transform3D(Basis.IDENTITY, Vector3(-40, 4.0, 284.15))), g)
	for s: float in [-1.0, 1.0]:
		_own(_mi("WarnPost", _cyl(0.15, 4.0, -1.0, 6), wood, Transform3D(Basis.IDENTITY, Vector3(-40 + s * 8.5, 2.0, 284.2))), g)


# ---- Sector 3: the east shore, rock falls
func _east_shore() -> void:
	var g := _group("EastShore")
	var k := 0
	for spec in [["cliffs", -16.0, 0.0], ["cliffs", 14.0, 0.45], ["shore", 40.0, 0.7]]:
		var d := _nd(spec[0], float(spec[1]))
		var f := _frame(d)
		# The rock lands on the inland (left) half; pass on the right.
		var p: Vector3 = (f[0] as Vector3) - (f[2] as Vector3) * (_width_at(d) * 0.22)
		var rk := Node3D.new()
		rk.name = "RockFall%d" % k
		rk.set_script(load("res://scripts/falling_chip.gd"))
		rk.set("radius", 2.4)
		rk.set("drop_height", 14.0)
		rk.set("period", 6.0)
		rk.set("warn", 1.4)
		rk.set("lie", 1.6)
		rk.set("phase", float(spec[2]))
		rk.set("color", Color(0.45, 0.42, 0.38))
		rk.set("side_hint", 1.0)
		rk.set("rock", true)
		rk.position = p
		_own(rk, g)
		k += 1
	_sfx_loop("ShoreGulls", "res://assets/sfx/gulls_loop.wav", _frame(_nd("cliffs"))[0] + Vector3(14, 2, 0), -10.0, 40.0, g)


# ---- Sector 4: the ruins
func _ruins() -> void:
	var g := _group("Ruins")
	var stone := _blocks(Color(0.7, 0.68, 0.63), Color(0.56, 0.55, 0.52), Color(0.36, 0.35, 0.33), Vector2(1.6, 0.7), 0.06)
	var moss := _blocks(Color(0.5, 0.56, 0.4), Color(0.4, 0.47, 0.32), Color(0.28, 0.3, 0.24), Vector2(1.6, 0.7), 0.06)
	# The arch over the road.
	var af := _frame(_nd("ruins"))
	var ap: Vector3 = af[0]
	var ab := Basis.looking_at(Vector3(af[1].x, 0, af[1].z).normalized(), Vector3.UP)
	var hw := _width_at(_nd("ruins")) * 0.5 + 1.2
	for s: float in [-1.0, 1.0]:
		_solid_box("ArchPier", Vector3(2.0, 8.0, 2.0), Transform3D(ab, ap + ab * Vector3(s * hw, 4.0, 0)), stone, g)
	_own(_mi("ArchTop", _box(Vector3(hw * 2.0 + 2.0, 1.6, 2.0)), stone, Transform3D(ab, ap + Vector3(0, 8.6, 0))), g)
	# The roofless chapel: four walls with gaps, the road through the nave.
	var cf := _frame(_nd("chapel"))
	var cp: Vector3 = cf[0]
	var cb := Basis.looking_at(Vector3(cf[1].x, 0, cf[1].z).normalized(), Vector3.UP)
	for s: float in [-1.0, 1.0]:
		for k in 4:
			if k == 2 and s > 0.0:
				continue     # fallen section
			_solid_box("NaveWall", Vector3(1.2, 7.0 - k * 0.8, 5.0), Transform3D(cb, cp + cb * Vector3(s * (hw + 1.0), 3.5 - k * 0.4, -9.0 + k * 6.0)), stone, g)
	_own(_mi("Gable", _box(Vector3(hw * 2.0 + 3.0, 4.0, 1.2)), stone, Transform3D(cb, cp + cb * Vector3(0, 9.0, -12.5))), g)
	_own(_mi("RoseWindow", _cyl(1.4, 1.3, -1.0, 12), _mat(Color(0.1, 0.1, 0.12), 0.5), Transform3D(cb * Basis(Vector3.RIGHT, PI * 0.5), cp + cb * Vector3(0, 9.0, -12.5))), g)
	# The cemetery: leaning stones, a low wall.
	var gf := _frame(_nd("cemetery"))
	for i in 18:
		var side := -1.0 if i % 2 == 0 else 1.0
		var p: Vector3 = (gf[0] as Vector3) + (gf[2] as Vector3) * side * (_width_at(_nd("cemetery")) * 0.5 + 3.0 + (i % 3) * 2.2) + (gf[1] as Vector3) * ((i / 2) * 2.4 - 10.0)
		if _road_clear(p.x, p.z) < 2.0:
			continue
		p.y = _ground_at(p.x, p.z)
		_own(_mi("Headstone", _box(Vector3(0.9, 1.3, 0.25)), stone, Transform3D(Basis.looking_at(gf[1], Vector3.UP) * Basis(Vector3.FORWARD, rng.randf_range(-0.2, 0.2)), p + Vector3(0, 0.6, 0))), g)
	# Fragments of old walls in the undergrowth.
	for i in 16:
		var d := rng.randf_range(_nd("ruins", -20.0), _nd("cemetery", 10.0))
		var f := _frame(d)
		var side := -1.0 if i % 2 == 0 else 1.0
		var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * side * (_width_at(d) * 0.5 + rng.randf_range(2.5, 8.0))
		if _road_clear(p.x, p.z) < 2.0:
			continue
		p.y = _ground_at(p.x, p.z)
		var h := rng.randf_range(0.8, 3.0)
		_solid_box("Fragment", Vector3(rng.randf_range(2, 6), h, 0.9), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p + Vector3(0, h * 0.5, 0)), stone if i % 3 else moss, g)


# ---- Sector 5: the treasure cave
func _cave() -> void:
	var g := _group("Cave")
	var d0 := _nd("cave_in", -8.0)
	var d1 := _nd("cave_out", -2.0)
	var rock := _mat(Color(0.3, 0.29, 0.28), 0.95)
	_corridor("CaveWalls", d0, d1, 6.0, rock, g, 0.4)
	_ceiling("CaveRoof", d0, d1, 6.5, rock, g, 3.0, 2.0)
	var gold := _mat(Color(1.0, 0.76, 0.26), 0.25, 0.9, 1.1)
	var wood := _mat(Color(0.4, 0.26, 0.15), 0.8)
	var d := d0 + 4.0
	var k := 0
	while d < d1 - 2.0:
		var f := _frame(d)
		var side := -1.0 if k % 2 == 0 else 1.0
		var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * side * (_width_at(d) * 0.5 - 0.2)
		# Heaps of coins and open chests along the walls.
		_own(_mi("Coins", _sphere(1.2, 8), gold, Transform3D(Basis.from_scale(Vector3(1.3, 0.45, 1.0)), p + Vector3(0, 0.4, 0) + (f[2] as Vector3) * side * 0.8)), g)
		if k % 2 == 0:
			_own(_mi("Chest", _box(Vector3(1.6, 1.0, 1.0)), wood, Transform3D(Basis.looking_at(f[1], Vector3.UP), p + Vector3(0, 0.9, 0) + (f[2] as Vector3) * side * 1.4)), g)
			_own(_mi("ChestGold", _box(Vector3(1.4, 0.3, 0.8)), gold, Transform3D(Basis.looking_at(f[1], Vector3.UP), p + Vector3(0, 1.45, 0) + (f[2] as Vector3) * side * 1.4)), g)
		if k % 3 == 0:
			_light("CaveGlint%d" % k, p + Vector3(0, 2.0, 0), Color(1.0, 0.8, 0.45), 1.2, 9.0, g)
		k += 1
		d += 6.0
	var dz := Area3D.new()
	dz.name = "CaveDark"
	dz.set_script(load("res://scripts/dark_zone.gd"))
	var c: Vector3 = _frame((d0 + d1) * 0.5)[0]
	dz.set("size", Vector3(70, 10, 30))
	dz.set("ambient", 0.1)
	dz.set("sun", 0.0)
	dz.position = c + Vector3(0, 3, 0)
	_own(dz, g)
	_sfx_loop("CaveDrips", "res://assets/sfx/drips_loop.wav", c + Vector3(0, 4, 0), -6.0, 25.0, g)
	_audio_zone("CaveEcho", c + Vector3(0, 3, 0), Vector3(70, 10, 30), ["echo"], g)


# ---- Sector 6: the galleon
func _ship() -> void:
	var g := _group("Galleon")
	var hull := _tex_mat(Color(0.62, 0.42, 0.27), "planks", 0.25, 0.85)
	var dark := _mat(Color(0.22, 0.14, 0.08), 0.85)
	var cx := (SHIP_X0 + SHIP_X1) * 0.5
	var cz := (SHIP_Z0 + SHIP_Z1) * 0.5
	var lx := SHIP_X1 - SHIP_X0
	var lz := SHIP_Z1 - SHIP_Z0
	# The bottom (the hold's floor sits on it) and the sides.
	_solid_box("Keel", Vector3(lx, HOLD + 3.0 - 0.6, lz), Transform3D(Basis.IDENTITY, Vector3(cx, (-3.0 + HOLD - 0.6) * 0.5, cz)), hull, g)
	_solid_box("PortSide", Vector3(lx, DECK + 3.0, 1.0), Transform3D(Basis.IDENTITY, Vector3(cx, (DECK - 3.0) * 0.5, SHIP_Z0)), hull, g)
	# The south side (toward the island) has the broken section.
	var breach := Vector2(-98.0, -70.0)
	# (open from the breach to x -58: the broken hull, then the gangplank)
	for seg in [[SHIP_X0, breach.x], [-58.0, SHIP_X1]]:
		var a := float(seg[0])
		var b := float(seg[1])
		_solid_box("StarboardSide", Vector3(b - a, DECK + 3.0, 1.0), Transform3D(Basis.IDENTITY, Vector3((a + b) * 0.5, (DECK - 3.0) * 0.5, SHIP_Z1)), hull, g)
	_solid_box("StarboardLow", Vector3(breach.y - breach.x, 2.0, 1.0), Transform3D(Basis.IDENTITY, Vector3((breach.x + breach.y) * 0.5, -2.0, SHIP_Z1)), hull, g)
	# Bow and stern.
	_solid_box("Transom", Vector3(1.0, DECK + 6.0, lz), Transform3D(Basis.IDENTITY, Vector3(SHIP_X0, (DECK + 6.0 - 6.0) * 0.5 + 0.0, cz)), hull, g)
	_own(_mi("Bowsprit", _cyl(0.5, 18.0, 0.2, 8), dark, Transform3D(Basis(Vector3.FORWARD, PI * 0.5 - 0.25), Vector3(SHIP_X1 + 6.0, DECK + 2.0, cz))), g)
	# The deck: planks over everything but the hatch (x -150..-112 on the
	# hold side) and the breach.
	var deck_y := DECK - 0.55
	for spec in [[Rect2(SHIP_X0, SHIP_Z0, lx, 13.0), true], [Rect2(SHIP_X0, SHIP_Z0 + 13.0, lx, lz - 13.0), false]]:
		var r: Rect2 = spec[0]
		if bool(spec[1]):
			# The hold side of the deck: open over the hatch and the breach.
			for seg in [[SHIP_X0, -150.0], [-112.0, breach.x], [breach.y, SHIP_X1]]:
				var a := float(seg[0])
				var b := float(seg[1])
				_solid_box("Deck", Vector3(b - a, 0.6, r.size.y), Transform3D(Basis.IDENTITY, Vector3((a + b) * 0.5, deck_y, r.get_center().y)), dark, g, "wood")
		else:
			# A notch where the gangplank comes aboard (the road is the deck there).
			var nx := -74.0
			_solid_box("Deck", Vector3(nx - SHIP_X0, 0.6, r.size.y), Transform3D(Basis.IDENTITY, Vector3((SHIP_X0 + nx) * 0.5, deck_y, r.get_center().y)), dark, g, "wood")
			_solid_box("Deck", Vector3(SHIP_X1 - nx, 0.6, r.size.y - 8.0), Transform3D(Basis.IDENTITY, Vector3((nx + SHIP_X1) * 0.5, deck_y, r.position.y + (r.size.y - 8.0) * 0.5)), dark, g, "wood")
	# Masts, sails, rigging.
	var k := 0
	for mx in [-80.0, -106.0, -134.0]:
		var mp := Vector3(mx, DECK, -392.0)
		_solid_cyl("Mast%d" % k, 0.8, 32.0, mp + Vector3(0, 16.0, 0), dark, g)
		var post := Node3D.new()
		post.name = "MastPost%d" % k
		post.set_script(load("res://scripts/road_post.gd"))
		post.set("half_width", 0.8)
		post.set("side", 1.0 if k % 2 == 0 else -1.0)
		post.position = mp
		_own(post, g)
		for y in [14.0, 24.0]:
			_own(_mi("Yard", _cyl(0.3, 20.0, -1.0, 6), dark, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), mp + Vector3(0, y, 0))), g)
		k += 1
	# The ship's guns along both sides (scenery), barrels and crates.
	for i in 6:
		for s: float in [-1.0, 1.0]:
			var p := Vector3(-150.0 + i * 16.0, DECK + 0.6, -399.0 + s * 13.0)
			_own(_mi("Gun", _cyl(0.5, 3.0, 0.4, 8), _mat(Color(0.12, 0.12, 0.12), 0.5, 0.6), Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * s), p)), g)
	for i in 14:
		var p := Vector3(rng.randf_range(SHIP_X0 + 3, SHIP_X1 - 3), HOLD, rng.randf_range(-412, -399))
		if _clear3(p + Vector3(0, 1, 0)) < 1.5:
			continue
		_solid_box("Crate", Vector3(1.6, 1.6, 1.6), Transform3D(Basis(Vector3.UP, rng.randf()), p + Vector3(0, 0.8, 0)), _mat(Color(0.5, 0.36, 0.2), 0.9), g)
	for i in 8:
		_light("HoldLantern%d" % i, Vector3(-150.0 + i * 11.0, HOLD + 4.0, -404.0), Color(1.0, 0.7, 0.35), 1.2, 10.0, g)
	# A rail along the deck edge to grind.
	_grind_rail("ShipRail", [Vector3(-72, DECK + 1.4, -388.6), Vector3(-92, DECK + 1.6, -388.4), Vector3(-120, DECK + 1.4, -388.6)], g, false, 18.0)
	_audio_zone("HoldEcho", Vector3(cx, HOLD + 2.5, -405), Vector3(lx, 6, 16), ["echo"], g)
	_sfx_loop("HullCreak", "res://assets/sfx/creak_loop.wav", Vector3(cx, DECK, cz), -6.0, 40.0, g)
	# Cannons: the fort on the island's west point fires on the deck.
	var fort := Vector3(-140, 6.0, -330)
	_solid_box("Fort", Vector3(16, 6, 12), Transform3D(Basis.IDENTITY, fort + Vector3(0, -3.0, 0)), _blocks(Color(0.7, 0.68, 0.63), Color(0.56, 0.55, 0.52), Color(0.36, 0.35, 0.33), Vector2(1.6, 0.7), 0.06), g)
	k = 0
	for spec in [["deck", -12.0, -1.0, 0.0], ["deck", 14.0, 1.0, 0.5], ["west_shore", 10.0, 1.0, 0.25]]:
		var d := _nd(spec[0], float(spec[1]))
		var f := _frame(d)
		var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * float(spec[2]) * (_width_at(d) * 0.24)
		var muzzle := fort + Vector3(-4.0 + k * 4.0, 1.5, -6.0 if spec[0] == "deck" else 6.0)
		_own(_mi("FortGun", _cyl(0.6, 3.4, 0.5, 8), _mat(Color(0.1, 0.1, 0.1), 0.4, 0.7), Transform3D(Basis.looking_at((p - muzzle).normalized(), Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5), muzzle)), g)
		var shot := Node3D.new()
		shot.name = "CannonShot%d" % k
		shot.set_script(load("res://scripts/cannon_shot.gd"))
		shot.set("muzzle", muzzle)
		shot.set("phase", float(spec[3]))
		shot.set("side_hint", -float(spec[2]))
		shot.position = p
		_own(shot, g)
		k += 1


# ---- Sector 7: the west shore: waves over the road
func _west_shore() -> void:
	var g := _group("WestShore")
	# The landing out of the broken hull: a firm rock shelf under the road.
	_solid_box("LandingShelf", Vector3(30, 3.0, 34), Transform3D(Basis(Vector3.UP, 0.4), Vector3(-84, 1.46 - 1.5, -330)), _mat(Color(0.72, 0.64, 0.46), 0.95), g, "sand")
	for spec in [["west_shore", -20.0], ["west_shore", 25.0], ["west2", 10.0]]:
		var d := _nd(spec[0], float(spec[1]))
		var f := _frame(d)
		var seaward: Vector3 = f[2]    # heading south down the west shore, the sea is on the right
		var w := Area3D.new()
		w.name = "Wave"
		w.set_script(load("res://scripts/wind_zone.gd"))
		w.set("size", Vector3(_width_at(d) + 6.0, 4.0, 14.0))
		w.set("direction", -seaward)
		w.set("strength", 14.0)
		w.set("gust", 1.0)
		w.set("gust_period", 4.5)
		w.set("air_factor", 0.2)
		w.set("streaks", false)
		w.transform = Transform3D(Basis.looking_at(f[1], Vector3.UP), (f[0] as Vector3) + Vector3(0, 1.0, 0))
		_own(w, g)
		var spray := CPUParticles3D.new()
		spray.amount = 40
		spray.lifetime = 1.4
		spray.direction = -seaward + Vector3(0, 1.4, 0)
		spray.spread = 25.0
		spray.initial_velocity_min = 6.0
		spray.initial_velocity_max = 11.0
		spray.gravity = Vector3(0, -12, 0)
		spray.scale_amount_min = 0.6
		spray.scale_amount_max = 1.6
		var sm := SphereMesh.new()
		sm.radius = 0.5
		sm.height = 1.0
		sm.material = _mat(Color(0.95, 0.97, 1.0, 0.6), 0.6)
		spray.mesh = sm
		_emitter("Spray", spray, (f[0] as Vector3) + seaward * (_width_at(d) * 0.5 + 2.0), g)
	_sfx_loop("WestWind", "res://assets/sfx/wind_loop.wav", _frame(_nd("west_shore"))[0], -8.0, 50.0, g)


# ================================================================ concept
# (Oct 8 restyle, from design/concepts/captain_kidd.jpg: grey granite and
# pines and palms, rope-wrapped pilings and wooden docks, lanterns on
# posts, barrels, crates and treasure chests, a glowing treasure cave, a
# crane with a hanging crate, the galleon in brown and gold under tattered
# black sails with the skull and crossbones, a wreck in the surf, seagulls,
# turquoise water with foam, and a lighthouse on a far headland.)

var _parts := {}
var _unit_box := BoxMesh.new()
var _granite_m: ShaderMaterial
var _hull_m: ShaderMaterial
var _wood: StandardMaterial3D
var _wood_dark: StandardMaterial3D
var _rope: StandardMaterial3D
var _iron: StandardMaterial3D
var _gold: StandardMaterial3D
var _glow: StandardMaterial3D
var _planks: StandardMaterial3D
var _white: StandardMaterial3D
var _foam: StandardMaterial3D
var _boulders: Array[ArrayMesh] = []
var _chunks: Array[ArrayMesh] = []
var _night: Node3D
var _night_lights := 0


func _part(mesh: Mesh, mat: Material, xf: Transform3D) -> void:
	if mesh is BoxMesh:
		var sz := (mesh as BoxMesh).size
		xf = Transform3D(Basis(xf.basis.x * sz.x, xf.basis.y * sz.y, xf.basis.z * sz.z), xf.origin)
		mesh = _unit_box
	var mk := "%s|%s|%s" % [mesh.get_class(), mesh.get_aabb().size.snappedf(0.001), _mesh_key(mesh)]
	if not (mesh is PrimitiveMesh) or mesh is PrismMesh:
		mk = "%d" % mesh.get_instance_id()
	var m := mat as StandardMaterial3D
	var key := mk + ("|%s|%.3f|%.3f|%s|%.2f|%s|%d" % [m.albedo_color, m.roughness, m.metallic, m.emission_enabled, m.emission_energy_multiplier, m.transparency, m.albedo_texture.get_instance_id() if m.albedo_texture else 0] if m else "|%d" % mat.get_instance_id())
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


func _blocks(a: Color, b: Color, j: Color, block: Vector2, jw: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/stone_blocks.gdshader")
	m.set_shader_parameter("stone_a", a)
	m.set_shader_parameter("stone_b", b)
	m.set_shader_parameter("joint", j)
	m.set_shader_parameter("block", block)
	m.set_shader_parameter("joint_w", jw)
	return m


## A cylinder from a to b (ropes, rigging, braces).
func _beam(a: Vector3, b: Vector3, r: float, mat: Material, segs := 6) -> void:
	var d := b - a
	var l := d.length()
	if l < 0.01:
		return
	var y := d / l
	var x := y.cross(Vector3.UP if absf(y.y) < 0.95 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	_part(_cyl(r, l, -1.0, segs), mat, Transform3D(Basis(x, y, z), (a + b) * 0.5))


## A rope hanging between two points (a few straight bits, sagging).
func _swag(a: Vector3, b: Vector3, sag: float, r := 0.06) -> void:
	var n := 4
	var prev := a
	for i in range(1, n + 1):
		var t := float(i) / n
		var q := a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
		_beam(prev, q, r, _rope, 5)
		prev = q


func _concept() -> void:
	var g := _group("Concept")
	_night = _group("NightLights", g)
	_night.add_to_group("night_only", true)
	_night.visible = false
	_granite_m = ShaderMaterial.new()
	_granite_m.shader = load("res://shaders/granite.gdshader")
	_granite_m.set_shader_parameter("wet_y", SEA_Y)
	_hull_m = ShaderMaterial.new()
	_hull_m.shader = load("res://shaders/galleon_hull.gdshader")
	_hull_m.set_shader_parameter("rail_y", DECK + 1.2)
	_hull_m.set_shader_parameter("stripe_y", DECK - 1.6)
	_hull_m.set_shader_parameter("port_y", 4.6)
	_hull_m.set_shader_parameter("port_x0", -158.0)
	_hull_m.set_shader_parameter("port_x1", -60.0)
	_wood = _mat(Color(0.5, 0.34, 0.2), 0.85)
	_wood_dark = _mat(Color(0.3, 0.19, 0.11), 0.85)
	_rope = _mat(Color(0.78, 0.66, 0.45), 0.95)
	_iron = _mat(Color(0.1, 0.09, 0.09), 0.45, 0.6)
	_gold = _mat(Color(1.0, 0.76, 0.3), 0.3, 0.9)
	_glow = _mat(Color(1.0, 0.72, 0.36), 0.3, 0.0, 2.4)
	_planks = _tex_mat(Color(0.72, 0.55, 0.38), "planks", 0.25, 0.85)
	_white = _mat(Color(0.95, 0.94, 0.9), 0.7)
	_foam = _mat(Color(0.97, 0.99, 1.0, 0.55), 0.6)
	_foam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_foam.cull_mode = BaseMaterial3D.CULL_DISABLED
	for i in 6:
		_boulders.append(_boulder_mesh(i * 13 + 5))
		_chunks.append(_chunk_mesh(i * 7 + 2))
	# Every rock on the island (the scattered ones and the roadside stones):
	# the concept's granite.
	rock_meshes.clear()
	for m in _boulders:
		var mm := m.duplicate() as ArrayMesh
		mm.surface_set_material(0, _granite_m)
		rock_meshes.append(mm)
	_surf(g)
	_island_rocks(g)
	_palms(g)
	_ship_dress(g)
	_wreck(g)
	_pier(g)
	_causeway_pilings(g)
	_gangplank_pilings(g)
	_lanterns(g)
	_cave_dress(g)
	_crane(g)
	_props(g)
	_gulls(g)
	_headland(g)
	_far_view(g)
	_flush_parts(g)


# ---------------------------------------------------------------- rocks
## A rounded granite boulder: 1 m wide, bottom at y = 0, flat faces.
func _boulder_mesh(seed_n: int) -> ArrayMesh:
	var r2 := RandomNumberGenerator.new()
	r2.seed = seed_n
	var pts := PackedVector3Array()
	for i in 22:
		var v := Vector3(r2.randfn(), r2.randfn(), r2.randfn()).normalized() * r2.randf_range(0.85, 1.05)
		v.y = maxf(v.y * 0.72, -0.25)
		pts.append(v)
	return _fit_unit(pts)


## A blocky granite chunk (the concept's cliffs): chamfered, a bit skewed.
func _chunk_mesh(seed_n: int) -> ArrayMesh:
	var r2 := RandomNumberGenerator.new()
	r2.seed = seed_n
	var sz := Vector3(1.0, r2.randf_range(0.55, 0.9), r2.randf_range(0.6, 0.95))
	var pts := PackedVector3Array()
	for cx: float in [-0.5, 0.5]:
		for cy: float in [-0.5, 0.5]:
			for cz: float in [-0.5, 0.5]:
				var c := Vector3(cx, cy, cz) * sz + Vector3(r2.randf_range(-0.07, 0.07), r2.randf_range(-0.07, 0.07), r2.randf_range(-0.07, 0.07))
				var ch := r2.randf_range(0.08, 0.2)
				pts.append(c - Vector3(signf(cx) * ch, 0, 0))
				pts.append(c - Vector3(0, signf(cy) * ch * 0.7, 0))
				pts.append(c - Vector3(0, 0, signf(cz) * ch))
	return _fit_unit(pts)


func _fit_unit(pts: PackedVector3Array) -> ArrayMesh:
	var lo := Vector3(INF, INF, INF)
	var hi := -lo
	for p in pts:
		lo = lo.min(p)
		hi = hi.max(p)
	var k := 1.0 / maxf(hi.x - lo.x, hi.z - lo.z)
	var c := Vector3((lo.x + hi.x) * 0.5, lo.y, (lo.z + hi.z) * 0.5)
	for i in pts.size():
		pts[i] = (pts[i] - c) * k
	return _hull_mesh(pts)


## A rock `size` wide (height in proportion), turned at random, sunk a bit.
func _rock(p: Vector3, size: float, blocky: bool, tall := 1.0) -> void:
	var m: ArrayMesh = (_chunks if blocky else _boulders)[rng.randi() % 6]
	var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.12))
	_part(m, _granite_m, Transform3D(b.scaled(Vector3(size, size * tall, size * rng.randf_range(0.8, 1.1))), p))


## The island's shore all round: where the ground goes under the sea, by
## angle from the island's middle (-1 where there's no shore that way).
var _shore := PackedFloat32Array()

func _shore_r(deg: float) -> float:
	if _shore.is_empty():
		for i in 180:
			var a := deg_to_rad(i * 2.0)
			var found := -1.0
			var r := 40.0
			while r < 190.0:
				if _ground_at(ISLAND.x + cos(a) * r, ISLAND.y + sin(a) * r) < SEA_Y + 0.1:
					found = r
					break
				r += 1.0
			_shore.append(found)
	return _shore[int(posmod(roundi(deg / 2.0), 180))]


func _island_rocks(_g0: Node) -> void:
	# Granite all along the island's shore: big blocky chunks at the water's
	# edge, rounded boulders out in the surf (with foam round them).
	for i in 240:
		var deg := i * 1.5 + rng.randf_range(-0.6, 0.6)
		var rs := _shore_r(deg)
		if rs < 0.0:
			continue
		var a := deg_to_rad(deg)
		var dir := Vector3(cos(a), 0, sin(a))
		var base := Vector3(ISLAND.x, 0, ISLAND.y) + dir * rs
		# Chunks on the edge (a cliff of them where it's steep).
		for k in 2:
			var size := rng.randf_range(3.5, 9.0)
			var q := base + dir * rng.randf_range(-7.0, 2.0) + dir.cross(Vector3.UP) * rng.randf_range(-3.0, 3.0)
			if _road_clear(q.x, q.z) < size * 0.6 + 3.0:
				continue
			_rock(Vector3(q.x, maxf(_ground_at(q.x, q.z), SEA_Y - 1.0) - size * 0.2, q.z), size, true, rng.randf_range(0.7, 1.3))
		if i % 3 == 0:
			var size := rng.randf_range(2.0, 6.0)
			var q := base + dir * rng.randf_range(4.0, 22.0)
			if _road_clear(q.x, q.z) > size + 3.0:
				_rock(Vector3(q.x, SEA_Y - size * 0.3, q.z), size, false)
				_foam_ring(Vector3(q.x, SEA_Y + 0.05, q.z), size * 0.75)
	# Outcrops higher up: stacks of chunks, cliffs under the pines.
	var made := 0
	var tries := 0
	while made < 34 and tries < 900:
		tries += 1
		var a := rng.randf() * TAU
		var r := rng.randf_range(30.0, 105.0)
		var x := ISLAND.x + cos(a) * r
		var z := ISLAND.y + sin(a) * r
		var gy := _ground_at(x, z)
		if gy < 4.0 or _road_clear(x, z) < 14.0:
			continue
		made += 1
		for k in rng.randi_range(3, 6):
			var size := rng.randf_range(4.0, 10.0)
			var q := Vector3(x + rng.randf_range(-6, 6), 0, z + rng.randf_range(-6, 6))
			if _road_clear(q.x, q.z) < size * 0.6 + 4.0:
				continue
			_rock(Vector3(q.x, _ground_at(q.x, q.z) - size * 0.25 + k * 0.6, q.z), size, true, rng.randf_range(0.8, 1.5))
	# The mainland beach: a few boulders at the water's edge, east and west
	# of the causeways.
	for i in 26:
		var x := rng.randf_range(-300.0, 290.0)
		var z := 200.0 + rng.randf_range(-14.0, 6.0)
		if _road_clear(x, z) < 12.0 or absf(x) < 8.0:
			continue
		var size := rng.randf_range(2.0, 5.5)
		_rock(Vector3(x, maxf(_ground_at(x, z), SEA_Y - 0.6) - size * 0.2, z), size, i % 3 == 0)
		if _ground_at(x, z) < SEA_Y + 0.3:
			_foam_ring(Vector3(x, SEA_Y + 0.05, z), size * 0.7)


# ---------------------------------------------------------------- water
var _sea_g: Node3D

func _foam_ring(p: Vector3, r: float) -> void:
	if _sea_g == null:
		_sea_g = _root.get_node("Sea") as Node3D
	var t := TorusMesh.new()
	t.inner_radius = 0.75
	t.outer_radius = 1.0
	t.rings = 12
	t.ring_segments = 3
	# (In the sea's own space: it rides the tide with it.)
	var f := _mi("Foam", t, _foam, Transform3D(Basis.from_scale(Vector3(r * 1.25, 0.05, r * 1.25)), p - _sea_g.position))
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(f, _sea_g)


## Surf rolling in all round the island and along the mainland beach.
func _surf(_g0: Node) -> void:
	if _sea_g == null:
		_sea_g = _root.get_node("Sea") as Node3D
	var surf := ShaderMaterial.new()
	surf.shader = load("res://shaders/surf.gdshader")
	var lines: Array = []
	var ring: Array[Vector2] = []
	for i in 181:
		var deg := float(i % 180) * 2.0
		var rs := _shore_r(deg)
		if rs < 0.0:
			if ring.size() > 1:
				lines.append(ring)
			ring = []
			continue
		var a := deg_to_rad(deg)
		ring.append(ISLAND + Vector2(cos(a), sin(a)) * rs)
	if ring.size() > 1:
		lines.append(ring)
	# The mainland: march north from the sea to the sand.
	var beach: Array[Vector2] = []
	var x := 300.0
	while x > -320.0:
		var z := 150.0
		while z < 260.0 and _ground_at(x, z) < SEA_Y + 0.1:
			z += 1.0
		if z < 259.0:
			beach.append(Vector2(x, z))
		x -= 6.0
	lines.append(beach)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for line: Array in lines:
		var along := 0.0
		for i in line.size() - 1:
			var a: Vector2 = line[i]
			var b: Vector2 = line[i + 1]
			var l := a.distance_to(b)
			if l > 40.0:
				continue
			var dir := (b - a) / maxf(l, 0.01)
			var mid := (a + b) * 0.5
			var out := Vector2(-dir.y, dir.x)
			# (outward = away from the land: test which side is lower)
			if _ground_at(mid.x + out.x * 6.0, mid.y + out.y * 6.0) > _ground_at(mid.x - out.x * 6.0, mid.y - out.y * 6.0):
				out = -out
			var p0 := a - out * 5.0
			var p1 := b - out * 5.0
			var q0 := a + out * 11.0
			var q1 := b + out * 11.0
			var y := 0.04
			st.set_uv(Vector2(0, along)); st.add_vertex(Vector3(q0.x, y, q0.y))
			st.set_uv(Vector2(1, along)); st.add_vertex(Vector3(p0.x, y + 0.06, p0.y))
			st.set_uv(Vector2(1, along + l)); st.add_vertex(Vector3(p1.x, y + 0.06, p1.y))
			st.set_uv(Vector2(0, along)); st.add_vertex(Vector3(q0.x, y, q0.y))
			st.set_uv(Vector2(1, along + l)); st.add_vertex(Vector3(p1.x, y + 0.06, p1.y))
			st.set_uv(Vector2(0, along + l)); st.add_vertex(Vector3(q1.x, y, q1.y))
			along += l
	var mi := _mi("Surf", st.commit(), surf, Transform3D(Basis.IDENTITY, Vector3(0, SEA_Y, 0) - _sea_g.position))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(mi, _sea_g)


# ---------------------------------------------------------------- palms
var _palm: ArrayMesh

## A palm, 1 m tall (scaled to height): a curving ringed trunk, eight
## drooping fronds, a few coconuts. Vertex colours.
func _palm_mesh() -> ArrayMesh:
	if _palm:
		return _palm
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 9
	var sides := 6
	var spine: Array[Vector3] = []
	for i in segs + 1:
		var t := float(i) / segs
		spine.append(Vector3(0.12 * t * t, t * 0.86, 0))
	for i in segs:
		var r0 := lerpf(0.045, 0.028, float(i) / segs)
		var r1 := lerpf(0.045, 0.028, float(i + 1) / segs)
		var c := Color(0.5, 0.38, 0.25) if i % 2 == 0 else Color(0.4, 0.3, 0.2)
		for k in sides:
			var a0 := TAU * k / sides
			var a1 := TAU * (k + 1) / sides
			var v00 := spine[i] + Vector3(cos(a0), 0, sin(a0)) * r0 * 1.15
			var v01 := spine[i] + Vector3(cos(a1), 0, sin(a1)) * r0 * 1.15
			var v10 := spine[i + 1] + Vector3(cos(a0), 0, sin(a0)) * r1
			var v11 := spine[i + 1] + Vector3(cos(a1), 0, sin(a1)) * r1
			for v: Vector3 in [v00, v10, v11, v00, v11, v01]:
				st.set_color(c)
				st.add_vertex(v)
	var top := spine[segs]
	for f in 9:
		var a := TAU * f / 9.0 + 0.3 * sin(f * 2.1)
		var dir := Vector3(cos(a), 0, sin(a))
		var side := dir.cross(Vector3.UP)
		var n := 6
		var lift := 0.12 + 0.05 * sin(f * 1.7)
		var prev: Array[Vector3] = []
		for j in n + 1:
			var t := float(j) / n
			var p := top + dir * (0.48 * t) + Vector3.UP * (lift * sin(t * PI * 0.6) - 0.34 * t * t)
			var w := 0.11 * sin(clampf(t * 1.1, 0.0, 1.0) * PI) + 0.01
			var rib := p + Vector3.UP * 0.02
			var cur: Array[Vector3] = [p - side * w + Vector3.DOWN * 0.03, rib, p + side * w + Vector3.DOWN * 0.03]
			if j > 0:
				var c0 := Color(0.32, 0.6, 0.2).lerp(Color(0.5, 0.72, 0.24), t)
				var c1 := c0.darkened(0.25)
				for e in 2:
					var cc := c0 if e == 0 else c1
					for v: Vector3 in [prev[e], cur[e], cur[e + 1], prev[e], cur[e + 1], prev[e + 1]]:
						st.set_color(cc)
						st.add_vertex(v)
			prev = cur
	# Coconuts.
	for k in 3:
		var a := TAU * k / 3.0
		var c := top + Vector3(cos(a) * 0.04, -0.035, sin(a) * 0.04)
		for f in 4:
			var a0 := TAU * f / 4.0
			var a1 := TAU * (f + 1) / 4.0
			var e0 := c + Vector3(cos(a0), 0, sin(a0)) * 0.03
			var e1 := c + Vector3(cos(a1), 0, sin(a1)) * 0.03
			for v: Vector3 in [c + Vector3.UP * 0.03, e0, e1, c + Vector3.DOWN * 0.03, e1, e0]:
				st.set_color(Color(0.36, 0.25, 0.12))
				st.add_vertex(v)
	st.generate_normals()
	_palm = st.commit()
	return _palm


func _palms(g0: Node) -> void:
	var g := _group("Palms", g0)
	var xf: Array = []
	var col: Array = []
	var tries := 0
	# Round the island's lower slopes and shore, and behind the mainland beach.
	while xf.size() < 70 and tries < 4000:
		tries += 1
		var x: float
		var z: float
		if xf.size() < 52:
			var a := rng.randf() * TAU
			var r := rng.randf_range(60.0, 150.0)
			x = ISLAND.x + cos(a) * r
			z = ISLAND.y + sin(a) * r
		else:
			x = rng.randf_range(-300.0, 280.0)
			z = rng.randf_range(282.0, 330.0)
		var gy := _ground_at(x, z)
		if gy < SEA_Y + 1.0 or gy > 9.0 or _road_clear(x, z) < 5.0:
			continue
		var h := rng.randf_range(8.0, 13.0)
		xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * h), Vector3(x, gy - 0.2, z)))
		var v := rng.randf_range(0.85, 1.1)
		col.append(Color(v, v, v * 0.95))
	var m := _vertex_color_mat(0.85)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	_scatter("Palms", _palm_mesh(), m, xf, col, g)


# ---------------------------------------------------------------- the galleon
## A hull: stations [x, half width] along the ship, the same cross-section
## at each ([y, fraction of the half width] from keel to rail), both sides
## (each side only between its own x ranges), the open stern end capped.
## In the ship's own space (x along, y up from the waterline, z across).
func _hull_loft(stations: Array, profile: Array, ranges: Dictionary, cap_stern := true) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		var ok: Array = ranges[side]
		for i in stations.size() - 1:
			var s0: Vector2 = stations[i]
			var s1: Vector2 = stations[i + 1]
			var inside := false
			for rg: Vector2 in ok:
				if s0.x >= rg.x - 0.01 and s1.x <= rg.y + 0.01:
					inside = true
			if not inside:
				continue
			for j in profile.size() - 1:
				var p0: Vector2 = profile[j]
				var p1: Vector2 = profile[j + 1]
				var a := Vector3(s0.x, p0.x, side * s0.y * p0.y)
				var b := Vector3(s1.x, p0.x, side * s1.y * p0.y)
				var c := Vector3(s1.x, p1.x, side * s1.y * p1.y)
				var d := Vector3(s0.x, p1.x, side * s0.y * p1.y)
				var tri: Array = [a, b, c, a, c, d] if side > 0.0 else [a, c, b, a, d, c]
				for v: Vector3 in tri:
					st.add_vertex(v)
	if cap_stern:
		var s0: Vector2 = stations[0]
		for j in profile.size() - 1:
			var p0: Vector2 = profile[j]
			var p1: Vector2 = profile[j + 1]
			var a := Vector3(s0.x, p0.x, -s0.y * p0.y)
			var b := Vector3(s0.x, p0.x, s0.y * p0.y)
			var c := Vector3(s0.x, p1.x, s0.y * p1.y)
			var d := Vector3(s0.x, p1.x, -s0.y * p1.y)
			for v: Vector3 in [a, c, b, a, d, c]:
				st.add_vertex(v)
	st.generate_normals()
	return st.commit()


## A tattered sail, w wide and h tall, billowing out along +x, hung from
## its top edge at the origin (in the zy plane).
func _sail_mesh(w: float, h: float, billow: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nu := 8
	var nv := 6
	var grid: Array = []
	for j in nv + 1:
		var row: Array = []
		for i in nu + 1:
			var u := float(i) / nu
			var v := float(j) / nv
			row.append([Vector3(billow * sin(PI * u) * sin(PI * clampf(v * 0.9 + 0.1, 0.0, 1.0)), -v * h, (u - 0.5) * w), Vector2(u, v)])
		grid.append(row)
	for j in nv:
		for i in nu:
			var q: Array = [grid[j][i], grid[j][i + 1], grid[j + 1][i + 1], grid[j][i], grid[j + 1][i + 1], grid[j + 1][i]]
			for e: Array in q:
				st.set_uv(e[1])
				st.add_vertex(e[0])
	st.generate_normals()
	return st.commit()


func _cloth_mat(tex: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/%s.png" % tex)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.95
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return m


func _ship_dress(g0: Node) -> void:
	var g := _group("GalleonLook", g0)
	var cz := (SHIP_Z0 + SHIP_Z1) * 0.5
	var hw := (SHIP_Z1 - SHIP_Z0) * 0.5 + 1.6
	# The hull outside the walls: planks, a gold rail and stripe, gun ports,
	# a pointed bow; the starboard side is open at the gangplank and broken
	# at the breach (the old walls are still the solid part).
	var stations: Array = [Vector2(-167, hw - 1.4), Vector2(-160, hw - 0.4), Vector2(-150, hw), Vector2(-130, hw), Vector2(-110, hw), Vector2(-98, hw),
		Vector2(-84, hw), Vector2(-70, hw), Vector2(-56, hw), Vector2(-49, hw - 1.6), Vector2(-43, hw - 5.0), Vector2(-38, hw - 9.0), Vector2(-34, hw - 13.0), Vector2(-31, 0.4)]
	var profile: Array = [Vector2(-3.0, 0.62), Vector2(0.0, 0.92), Vector2(3.5, 1.0), Vector2(7.0, 0.97), Vector2(DECK + 1.2, 0.93)]
	var ranges := {-1.0: [Vector2(-167, -30.5)], 1.0: [Vector2(-167, -98), Vector2(-56, -30.5)]}
	var hull := _hull_loft(stations, profile, ranges)
	var hm := _mi("Hull", hull, _hull_m, Transform3D(Basis.IDENTITY, Vector3(0, 0, cz)))
	_own(hm, g)
	# The foredeck over the bow.
	var fd := SurfaceTool.new()
	fd.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(8, stations.size() - 1):
		var s0: Vector2 = stations[i]
		var s1: Vector2 = stations[i + 1]
		var y := DECK - 0.3
		var k := 0.93
		for v: Vector3 in [Vector3(s0.x, y, -s0.y * k), Vector3(s1.x, y, s1.y * k), Vector3(s0.x, y, s0.y * k), Vector3(s0.x, y, -s0.y * k), Vector3(s1.x, y, -s1.y * k), Vector3(s1.x, y, s1.y * k)]:
			fd.set_uv(Vector2(v.x, v.z) * 0.25)
			fd.add_vertex(v)
	fd.generate_normals()
	_own(_mi("Foredeck", fd.commit(), _planks, Transform3D(Basis.IDENTITY, Vector3(0, 0, cz))), g)
	# A gold figurehead line on the bow, the bowsprit's gold band.
	_part(_box(Vector3(5.0, 0.5, 0.5)), _gold, Transform3D(Basis(Vector3.FORWARD, -0.5), Vector3(-30.0, DECK - 0.5, cz)))
	# Broken planks at the breach, sticking out.
	for e: float in [-98.0, -70.0]:
		for k in 7:
			var l := rng.randf_range(2.0, 5.0)
			var y := rng.randf_range(-0.5, DECK - 0.5)
			var b := Basis(Vector3.FORWARD, rng.randf_range(-0.5, 0.5)) * Basis(Vector3.UP, rng.randf_range(-0.4, 0.4))
			_part(_box(Vector3(l, 0.35, 0.22)), _wood_dark, Transform3D(b, Vector3(e + signf(-84.0 - e) * l * 0.4, y, SHIP_Z1 + 1.0 + rng.randf_range(0.0, 1.2))))
	# The stern castle: a raised cabin out over the stern, lit gold windows,
	# gold trim, three big stern lanterns.
	var sc := Vector3(-166.5, DECK + 2.0, cz)
	_part(_box(Vector3(8.0, 6.0, hw * 2.0 - 3.0)), _tex_mat(Color(0.55, 0.36, 0.22), "planks", 0.25, 0.85), Transform3D(Basis.IDENTITY, sc))
	_part(_box(Vector3(9.0, 0.5, hw * 2.0 - 2.0)), _wood_dark, Transform3D(Basis.IDENTITY, sc + Vector3(-0.3, 3.2, 0)))
	_part(_box(Vector3(0.3, 0.4, hw * 2.0 - 2.4)), _gold, Transform3D(Basis.IDENTITY, sc + Vector3(-4.6, 3.6, 0)))
	_part(_box(Vector3(0.3, 0.4, hw * 2.0 - 2.4)), _gold, Transform3D(Basis.IDENTITY, sc + Vector3(-4.6, -1.6, 0)))
	for k in 6:
		var z := cz - 11.0 + k * 4.4
		_part(_box(Vector3(0.2, 2.2, 1.8)), _glow, Transform3D(Basis.IDENTITY, Vector3(-170.6, DECK + 2.6, z)))
		_part(_box(Vector3(0.25, 2.6, 2.2)), _gold, Transform3D(Basis.IDENTITY, Vector3(-170.5, DECK + 2.6, z)))
	for z: float in [cz - 12.0, cz, cz + 12.0]:
		_lantern_at(Vector3(-171.5, DECK + 6.4, z), 0.9, g)
	# Black tattered sails with the skull and crossbones, a crow's nest, the
	# Jolly Roger, rigging.
	var skull := _cloth_mat("kidd_sail_skull")
	var plain := _cloth_mat("kidd_sail")
	var flag := _cloth_mat("kidd_flag")
	var big := _sail_mesh(18.0, 9.5, 1.6)
	var small := _sail_mesh(15.0, 7.5, 1.3)
	var k := 0
	for mx: float in [-80.0, -106.0, -134.0]:
		var mp := Vector3(mx, DECK, -392.0)
		_own(_mi("SailLow%d" % k, big, skull if mx == -106.0 else plain, Transform3D(Basis.IDENTITY, mp + Vector3(0.5, 14.0, 0))), g)
		_own(_mi("SailTop%d" % k, small, plain, Transform3D(Basis.IDENTITY, mp + Vector3(0.5, 24.0, 0))), g)
		# Gold bands on the mast, the yard ends.
		for y: float in [3.0, 13.4, 23.4]:
			_part(_cyl(0.95, 0.35, -1.0, 10), _gold, Transform3D(Basis.IDENTITY, mp + Vector3(0, y, 0)))
		# Shrouds down to both rails.
		for side: float in [-1.0, 1.0]:
			for j in 3:
				var top := mp + Vector3(0, 29.5, side * 0.6)
				var foot := Vector3(mx - 4.0 + j * 4.0, DECK + 1.2, cz + side * (hw - 0.4))
				_beam(top, foot, 0.06, _rope, 4)
			_beam(mp + Vector3(0, 14.0, side * 9.8), Vector3(mx + 3.0, DECK + 1.2, cz + side * (hw - 0.4)), 0.05, _rope, 4)
		k += 1
	# Stays, mast top to mast top and out to the bowsprit.
	_beam(Vector3(-134, DECK + 31.5, -392), Vector3(-106, DECK + 31.5, -392), 0.06, _rope, 4)
	_beam(Vector3(-106, DECK + 31.5, -392), Vector3(-80, DECK + 31.5, -392), 0.06, _rope, 4)
	_beam(Vector3(-80, DECK + 31.5, -392), Vector3(SHIP_X1 + 14.0, DECK + 4.2, cz), 0.06, _rope, 4)
	var nest := Vector3(-106.0, DECK + 28.0, -392.0)
	_part(_cyl(1.8, 1.8, 2.0, 12), _wood_dark, Transform3D(Basis.IDENTITY, nest))
	_part(_cyl(2.05, 0.3, -1.0, 12), _gold, Transform3D(Basis.IDENTITY, nest + Vector3(0, 0.85, 0)))
	_part(_cyl(0.12, 4.0, -1.0, 5), _wood_dark, Transform3D(Basis.IDENTITY, Vector3(-106.0, DECK + 33.5, -392.0)))
	var fm := _sail_mesh(5.5, 3.4, 0.5)
	_own(_mi("JollyRoger", fm, flag, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-106.0, DECK + 35.4, -392.0) + Vector3(-2.75, 0, 0))), g)


## A wreck in the surf off the west shore: listing, half sunk, a broken
## mast still flying a tattered skull sail.
func _wreck(g0: Node) -> void:
	var g := _group("Wreck", g0)
	var w := 8.5
	var stations: Array = [Vector2(-22, w - 1.2), Vector2(-16, w), Vector2(-4, w), Vector2(8, w), Vector2(14, w - 0.8), Vector2(18, w - 3.0), Vector2(21, w - 6.0), Vector2(23, 0.5)]
	var profile: Array = [Vector2(-4.0, 0.5), Vector2(-1.0, 0.92), Vector2(2.0, 1.0), Vector2(5.0, 0.96), Vector2(7.0, 0.9)]
	var ranges := {-1.0: [Vector2(-22, 23)], 1.0: [Vector2(-22, -4), Vector2(8, 23)]}
	var m := ShaderMaterial.new()
	m.shader = _hull_m.shader
	m.set_shader_parameter("rail_y", 7.0)
	m.set_shader_parameter("stripe_y", 4.4)
	m.set_shader_parameter("port_y", 2.6)
	m.set_shader_parameter("port_step", 5.0)
	m.set_shader_parameter("port_x0", -18.0)
	m.set_shader_parameter("port_x1", 14.0)
	var xf := Transform3D(Basis(Vector3.UP, 0.75) * Basis(Vector3.RIGHT, 0.3) * Basis(Vector3.FORWARD, -0.08), Vector3(-212, SEA_Y - 2.4, -196))
	var root := Node3D.new()
	root.name = "WreckHull"
	root.transform = xf
	_own(root, g)
	_own(_mi("Hull", _hull_loft(stations, profile, ranges), m), root)
	# A broken deck inside, broken ribs where the side's stove in.
	_own(_mi("Deck", _box(Vector3(30, 0.4, w * 1.7)), _planks, Transform3D(Basis(Vector3.FORWARD, 0.05), Vector3(-5, 5.2, 0))), root)
	for k in 5:
		_own(_mi("Rib", _box(Vector3(0.5, 6.5, 0.5)), _wood_dark, Transform3D(Basis(Vector3.RIGHT, rng.randf_range(-0.5, -0.1)), Vector3(-3.0 + k * 2.6, 3.0, w - 0.3))), root)
	# The main mast, leaning, its crow's nest and skull sail; a stump forward.
	var mast := Node3D.new()
	mast.name = "Mast"
	mast.transform = Transform3D(Basis(Vector3.FORWARD, 0.22), Vector3(-6, 5.0, 0))
	_own(mast, root)
	_own(_mi("Pole", _cyl(0.55, 24.0, 0.4, 8), _wood_dark, Transform3D(Basis.IDENTITY, Vector3(0, 12.0, 0))), mast)
	_own(_mi("Yard", _cyl(0.25, 15.0, -1.0, 6), _wood_dark, Transform3D(Basis(Vector3.UP, 0.25) * Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.FORWARD, 0.25), Vector3(0, 18.0, 0))), mast)
	_own(_mi("Sail", _sail_mesh(13.5, 9.0, 1.2), _cloth_mat("kidd_sail_skull"), Transform3D(Basis(Vector3.UP, 0.25) * Basis(Vector3.RIGHT, -0.25), Vector3(0.4, 18.0, 0))), mast)
	_own(_mi("Nest", _cyl(1.4, 1.5, 1.6, 10), _wood_dark, Transform3D(Basis.IDENTITY, Vector3(0, 21.5, 0))), mast)
	_own(_mi("NestGold", _cyl(1.62, 0.25, -1.0, 10), _gold, Transform3D(Basis.IDENTITY, Vector3(0, 22.2, 0))), mast)
	_own(_mi("Flag", _sail_mesh(4.0, 2.4, 0.4), _cloth_mat("kidd_flag"), Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-2.0, 24.6, 0))), mast)
	_own(_mi("Stump", _cyl(0.5, 6.0, 0.35, 8), _wood_dark, Transform3D(Basis(Vector3.RIGHT, 0.3), Vector3(10, 7.5, 0))), root)
	_own(_mi("Bowsprit", _cyl(0.35, 10.0, 0.2, 6), _wood_dark, Transform3D(Basis(Vector3.FORWARD, PI * 0.5 - 0.3), Vector3(26, 7.5, 0))), root)
	# Rocks and foam round it, and floating wreckage.
	var c := xf.origin
	for k in 9:
		var a := TAU * k / 9.0 + rng.randf_range(-0.2, 0.2)
		var r := rng.randf_range(14.0, 26.0)
		var size := rng.randf_range(3.0, 7.0)
		var q := c + Vector3(cos(a) * r, 0, sin(a) * r)
		_rock(Vector3(q.x, SEA_Y - size * 0.3, q.z), size, k % 2 == 0)
		_foam_ring(Vector3(q.x, SEA_Y + 0.05, q.z), size * 0.75)
	_foam_ring(Vector3(c.x, SEA_Y + 0.05, c.z), 22.0)
	for k in 6:
		var q := c + Vector3(rng.randf_range(-30, 30), 0, rng.randf_range(-30, 30))
		_part(_box(Vector3(rng.randf_range(2, 5), 0.3, 0.6)), _wood_dark, Transform3D(Basis(Vector3.UP, rng.randf() * TAU), Vector3(q.x, SEA_Y + 0.1, q.z)))
		_part(_cyl(0.5, 1.2, -1.0, 8), _wood, Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.FORWARD, rng.randf()), Vector3(q.x + 3.0, SEA_Y + 0.15, q.z)))


## A little sailboat for the far water.
func _sailboat(p: Vector3, yaw: float, parent: Node) -> void:
	var b := Node3D.new()
	b.name = "Boat"
	b.transform = Transform3D(Basis(Vector3.UP, yaw), p + Vector3(0, 0.1, 0))
	_own(b, parent)
	var hull := _hull_loft([Vector2(-4, 1.3), Vector2(-2, 1.5), Vector2(2, 1.4), Vector2(3.6, 0.8), Vector2(4.6, 0.1)], [Vector2(-0.6, 0.5), Vector2(0.0, 0.9), Vector2(1.0, 1.0)], {-1.0: [Vector2(-4, 4.6)], 1.0: [Vector2(-4, 4.6)]})
	_own(_mi("Hull", hull, _mat(Color(0.95, 0.95, 0.93), 0.5)), b)
	_own(_mi("Mast", _cyl(0.07, 9.0, -1.0, 5), _mat(Color(0.8, 0.8, 0.8), 0.4, 0.5), Transform3D(Basis.IDENTITY, Vector3(0.6, 5.0, 0))), b)
	var sail := PrismMesh.new()
	sail.left_to_right = 0.0
	sail.size = Vector3(4.2, 8.0, 0.06)
	_own(_mi("Sail", sail, _mat(Color(0.98, 0.97, 0.93), 0.8), Transform3D(Basis.IDENTITY, Vector3(-1.5, 5.2, 0))), b)


# ---------------------------------------------------------------- docks
## A rope-wrapped piling from the sea bed up to `top`.
func _piling(top: Vector3, r := 0.42, gull := false) -> void:
	var bottom := SEA_Y - 2.0
	var h := top.y - bottom
	_part(_cyl(r, h, r * 0.92, 8), _wood, Transform3D(Basis.IDENTITY, Vector3(top.x, bottom + h * 0.5, top.z)))
	_part(_cyl(r * 1.0, 0.12, -1.0, 8), _wood_dark, Transform3D(Basis.IDENTITY, Vector3(top.x, top.y + 0.04, top.z)))
	for y: float in [0.6, 1.2]:
		_part(_cyl(r + 0.06, 0.28, -1.0, 8), _rope, Transform3D(Basis.IDENTITY, Vector3(top.x, top.y - y, top.z)))
	if gull:
		_gull_at(top + Vector3(0, 0.1, 0), rng.randf() * TAU)


## The fishing pier off the mainland beach, east of the return causeway:
## a plank deck on rope-wrapped pilings, rope rails, barrels and chests, a
## crane over the end, a rowboat tied up, gulls on the posts.
func _pier(g0: Node) -> void:
	var g := _group("Pier", g0)
	var x := 2.0
	var z0 := 214.0
	var z1 := 150.0
	var y := 1.5
	var deck := _mi("Deck", _box(Vector3(5.6, 0.3, z0 - z1)), _planks, Transform3D(Basis.IDENTITY, Vector3(x, y, (z0 + z1) * 0.5)))
	_own(deck, g)
	_own(_mi("End", _box(Vector3(14.0, 0.3, 10.0)), _planks, Transform3D(Basis.IDENTITY, Vector3(x, y, z1 - 4.0))), g)
	var k := 0
	var z := z0
	var prev := {}
	while z >= z1 - 9.0:
		for s: float in [-1.0, 1.0]:
			var w := 2.9 if z > z1 else 7.0
			var top := Vector3(x + s * w, y + 1.4, z)
			_piling(top, 0.42, k % 3 == 1 and s > 0.0)
			if prev.has(s):
				_swag(prev[s] + Vector3(0, -0.5, 0), top + Vector3(0, -0.5, 0), 0.4)
			prev[s] = top
		k += 1
		z -= 8.0
	# The far end's crane, cargo, a rowboat.
	_crane_at(Vector3(x + 5.0, y + 0.15, z1 - 6.0), Vector3(1, 0, -0.3).normalized(), g)
	_barrels(Vector3(x - 4.5, y + 0.15, z1 - 7.0), 3)
	_chest(Vector3(x - 2.0, y + 0.15, z1 - 7.5), 0.3, true)
	_crate(Vector3(x - 4.0, y + 0.15, z1 - 2.5), 0.2, 1.3)
	_crate(Vector3(x - 4.0, y + 1.45, z1 - 2.5), 0.6, 1.0)
	_lantern_post(Vector3(x + 2.6, y + 0.15, 196.0), Vector3(-1, 0, 0), g)
	_lantern_post(Vector3(x - 2.6, y + 0.15, 172.0), Vector3(1, 0, 0), g)
	var boat := _hull_loft([Vector2(-2.4, 0.9), Vector2(-1.4, 1.1), Vector2(1.0, 1.0), Vector2(2.2, 0.5), Vector2(2.8, 0.1)], [Vector2(-0.4, 0.55), Vector2(0.0, 0.9), Vector2(0.6, 1.0)], {-1.0: [Vector2(-2.4, 2.8)], 1.0: [Vector2(-2.4, 2.8)]})
	var bm := ShaderMaterial.new()
	bm.shader = _hull_m.shader
	bm.set_shader_parameter("rail_y", 0.45)
	bm.set_shader_parameter("stripe_y", -9.0)
	bm.set_shader_parameter("port_x0", 99.0)
	bm.set_shader_parameter("plank", 0.25)
	_own(_mi("Rowboat", boat, bm, Transform3D(Basis(Vector3.UP, 1.4), Vector3(x - 6.5, SEA_Y + 0.25, 180.0))), g)
	_swag(Vector3(x - 2.9, y + 0.9, 182.0), Vector3(x - 6.4, SEA_Y + 0.7, 182.6), 0.5, 0.04)


## Pilings with rope rails both sides of the return causeway, where it's
## out over the water: it reads as a pier.
func _causeway_pilings(_g0: Node) -> void:
	var d := _nd("return_in", 10.0)
	var d1 := _nd("mainland", -10.0)
	var prev := {}
	var k := 0
	while d < d1:
		var f := _frame(d)
		var p: Vector3 = f[0]
		for s: float in [-1.0, 1.0]:
			var q: Vector3 = p + (f[2] as Vector3) * s * (_width_at(d) * 0.5 + 2.6)
			if _ground_at(q.x, q.z) > SEA_Y + 0.5 or _road_clear(q.x, q.z) < 1.6:
				prev.erase(s)
				continue
			var top := Vector3(q.x, p.y + 2.3, q.z)
			_piling(top, 0.3, k % 4 == 2)
			if prev.has(s):
				_swag(prev[s] + Vector3(0, -0.7, 0), top + Vector3(0, -0.7, 0), 0.5)
			prev[s] = top
		d += 9.0
		k += 1


## Pilings under the gangplank, rope rails along it.
func _gangplank_pilings(_g0: Node) -> void:
	var d := _nd("cave_out", 4.0)
	var d1 := _nd("deck_in", -4.0)
	var prev := {}
	while d < d1:
		var f := _frame(d)
		var p: Vector3 = f[0]
		for s: float in [-1.0, 1.0]:
			var q: Vector3 = p + (f[2] as Vector3) * s * (_width_at(d) * 0.5 + 0.9)
			var top := Vector3(q.x, p.y + 1.4, q.z)
			_piling(top, 0.36)
			if prev.has(s):
				_swag(prev[s] + Vector3(0, -0.4, 0), top + Vector3(0, -0.4, 0), 0.35)
			prev[s] = top
		d += 6.0


# ---------------------------------------------------------------- lanterns
## A hanging lantern: iron cap and base, warm glass; lit at night.
func _lantern_at(p: Vector3, s: float, _g: Node) -> void:
	_part(_cyl(0.05 * s, 0.22 * s, 0.32 * s, 6), _iron, Transform3D(Basis.IDENTITY, p + Vector3(0, 0.36 * s, 0)))
	_part(_box(Vector3(0.36, 0.5, 0.36) * s), _glow, Transform3D(Basis.IDENTITY, p))
	_part(_box(Vector3(0.44, 0.07, 0.44) * s), _iron, Transform3D(Basis.IDENTITY, p + Vector3(0, -0.28 * s, 0)))
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			_part(_box(Vector3(0.05, 0.52, 0.05) * s), _iron, Transform3D(Basis.IDENTITY, p + Vector3(cx * 0.19, 0, cz * 0.19) * s))
	if _night_lights < 40:
		var l := _light("Lantern%d" % _night_lights, p, Color(1.0, 0.72, 0.4), 1.8, 10.0 * s, _night)
		l.shadow_enabled = false
		_night_lights += 1


## A post with an arm, the lantern hanging off it toward `toward`.
func _lantern_post(foot: Vector3, toward: Vector3, g: Node) -> void:
	_part(_cyl(0.15, 3.8, 0.12, 6), _wood, Transform3D(Basis.IDENTITY, foot + Vector3(0, 1.9, 0)))
	var arm_end := foot + Vector3(0, 3.6, 0) + toward * 1.0
	_beam(foot + Vector3(0, 3.6, 0), arm_end, 0.07, _wood_dark, 4)
	_beam(foot + Vector3(0, 2.9, 0), foot + Vector3(0, 3.6, 0) + toward * 0.6, 0.05, _wood_dark, 4)
	_beam(arm_end, arm_end + Vector3(0, -0.35, 0), 0.02, _iron, 4)
	_lantern_at(arm_end + Vector3(0, -0.7, 0), 1.0, g)


func _lanterns(g0: Node) -> void:
	var g := _group("Lanterns", g0)
	for span: Array in [["island_in", "cave_in"], ["land", "return_in"]]:
		var d := _nd(span[0], 12.0)
		var d1 := _nd(span[1], -6.0)
		var k := 0
		while d < d1:
			var f := _frame(d)
			var p: Vector3 = f[0]
			var s := -1.0 if k % 2 == 0 else 1.0
			var q: Vector3 = p + (f[2] as Vector3) * s * (_width_at(d) * 0.5 + 2.2)
			var gy := _ground_at(q.x, q.z)
			if absf(gy - p.y) < 1.6 and _box_clear(Transform3D(Basis.IDENTITY, Vector3(q.x, gy + 2.0, q.z)), Vector3(0.6, 4.0, 0.6), 0.8):
				_lantern_post(Vector3(q.x, gy, q.z), -(f[2] as Vector3) * s, g)
			d += 34.0
			k += 1


# ---------------------------------------------------------------- the cave
func _cave_dress(g0: Node) -> void:
	var g := _group("CaveLook", g0)
	var d0 := _nd("cave_in", -8.0)
	var f := _frame(d0)
	var p: Vector3 = f[0]
	var fwd: Vector3 = f[1]
	var right: Vector3 = f[2]
	var hw := _width_at(d0) * 0.5
	# The mouth: big granite blocks either side and over the top.
	for s: float in [-1.0, 1.0]:
		for k in 4:
			var size := rng.randf_range(5.0, 8.0)
			var q := p + right * s * (hw + 1.2 + size * 0.5) + fwd * rng.randf_range(-3.0, 6.0) + Vector3.UP * (k * 3.2 - 1.5)
			_rock(q, size, true, rng.randf_range(0.8, 1.2))
	for k in 4:
		var size := rng.randf_range(6.0, 9.0)
		var q := p + right * rng.randf_range(-hw, hw) + fwd * rng.randf_range(0.0, 7.0) + Vector3.UP * (7.4 + k * 1.2)
		_rock(q, size, true, 0.7)
	# Granite heaped over the cave's roof all the way along.
	var dd := d0 + 2.0
	var d_end := _nd("cave_out", -2.0)
	while dd < d_end:
		var ff := _frame(dd)
		var pp: Vector3 = ff[0]
		for s: float in [-1.0, 0.0, 1.0]:
			var size := rng.randf_range(6.0, 10.0)
			_rock(pp + (ff[2] as Vector3) * s * (hw + 1.0) + Vector3.UP * (7.2 - absf(s) * 1.7), size, true, 0.65)
		dd += 5.0
	# The hoard just inside, glowing.
	var hoard_m := _mat(Color(1.0, 0.76, 0.26), 0.25, 0.9, 1.6)
	for s: float in [-1.0, 1.0]:
		var q := p + fwd * 7.0 + right * s * (hw - 0.8)
		for k in 5:
			_part(_sphere(1.0, 8), hoard_m, Transform3D(Basis.from_scale(Vector3(1.4, 0.45, 1.1) * rng.randf_range(0.7, 1.2)), q + fwd * rng.randf_range(-2, 2) + right * s * rng.randf_range(-0.3, 0.6) + Vector3(0, 0.15, 0)))
		_chest(q + fwd * 1.5 + right * s * 0.3 + Vector3(0, 0.5, 0), atan2(-right.x * s, -right.z * s), true)
	# Lanterns at the mouth, barrels and crates outside it.
	for s: float in [-1.0, 1.0]:
		var foot := p - fwd * 4.0 + right * s * (hw + 1.6)
		_lantern_post(Vector3(foot.x, _ground_at(foot.x, foot.z), foot.z), -right * s, g)
	var out := p - fwd * 10.0 - right * (hw + 3.0)
	_barrels(Vector3(out.x, _ground_at(out.x, out.z), out.z), 4)
	var c2 := p - fwd * 14.0 - right * (hw + 2.6)
	_crate(Vector3(c2.x, _ground_at(c2.x, c2.z), c2.z), 0.4, 1.4)


## The crane by the north shore before the cave (the concept's gibbet
## with its hanging crate).
func _crane(g0: Node) -> void:
	var g := _group("Crane", g0)
	var d := _nd("cave_in", -26.0)
	var f := _frame(d)
	var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * (_width_at(d) * 0.5 + 4.0)
	_crane_at(Vector3(p.x, maxf(_ground_at(p.x, p.z), SEA_Y), p.z), f[2], g)


func _crane_at(foot: Vector3, out: Vector3, _g: Node) -> void:
	var h := 8.5
	_part(_box(Vector3(0.7, h, 0.7)), _wood, Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), foot + Vector3(0, h * 0.5, 0)))
	var top := foot + Vector3(0, h - 0.4, 0)
	var tip := top + out * 6.0
	_beam(top - out * 0.8, tip, 0.25, _wood, 6)
	_beam(foot + Vector3(0, h - 3.4, 0), top + out * 2.6, 0.16, _wood, 6)
	_beam(tip, tip + Vector3(0, -2.6, 0), 0.04, _rope, 4)
	for c: float in [-1.0, 1.0]:
		_beam(tip + Vector3(0, -2.6, 0), tip + Vector3(0, -3.4, 0) + out.cross(Vector3.UP) * 0.6 * c, 0.03, _rope, 4)
	_crate(tip + Vector3(0, -4.6, 0), 0.3, 1.3)
	_part(_box(Vector3(2.2, 0.6, 2.2)), _wood_dark, Transform3D(Basis.IDENTITY, foot + Vector3(0, 0.3, 0)))


# ---------------------------------------------------------------- props
func _barrels(p: Vector3, n: int) -> void:
	for i in n:
		var q := p + Vector3(rng.randf_range(-1.3, 1.3), 0, rng.randf_range(-1.3, 1.3))
		_part(_cyl(0.48, 1.2, 0.48, 10), _wood, Transform3D(Basis(Vector3.UP, rng.randf()), q + Vector3(0, 0.6, 0)))
		_part(_cyl(0.53, 1.0, 0.53, 10), _wood, Transform3D(Basis.IDENTITY, q + Vector3(0, 0.6, 0)))
		for y: float in [0.2, 1.0]:
			_part(_cyl(0.52, 0.08, -1.0, 10), _iron, Transform3D(Basis.IDENTITY, q + Vector3(0, y, 0)))


func _crate(p: Vector3, yaw: float, s: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	_part(_box(Vector3.ONE * s), _planks, Transform3D(b, p + Vector3(0, s * 0.5, 0)))
	for e: Vector3 in [Vector3(1, 0, 1), Vector3(-1, 0, 1), Vector3(1, 0, -1), Vector3(-1, 0, -1)]:
		_part(_box(Vector3(0.12, s + 0.02, 0.12)), _wood_dark, Transform3D(b, p + b * (e * s * 0.47) + Vector3(0, s * 0.5, 0)))


func _chest(p: Vector3, yaw: float, open: bool) -> void:
	var b := Basis(Vector3.UP, yaw)
	_part(_box(Vector3(1.4, 0.8, 0.9)), _wood, Transform3D(b, p + Vector3(0, 0.4, 0)))
	_part(_box(Vector3(1.44, 0.1, 0.94)), _gold, Transform3D(b, p + Vector3(0, 0.78, 0)))
	for x: float in [-0.5, 0.5]:
		_part(_box(Vector3(0.1, 0.82, 0.94)), _gold, Transform3D(b, p + b * Vector3(x, 0.4, 0)))
	if open:
		_part(_box(Vector3(1.3, 0.2, 0.8)), _mat(Color(1.0, 0.78, 0.3), 0.25, 0.9, 1.4), Transform3D(b, p + Vector3(0, 0.82, 0)))
		_part(_cyl(0.45, 1.4, -1.0, 8), _wood, Transform3D(b * Basis(Vector3.FORWARD, PI * 0.5) * Basis(Vector3.RIGHT, 0.0), p + b * Vector3(0, 1.1, -0.62)))
	else:
		_part(_cyl(0.45, 1.4, -1.0, 8), _wood, Transform3D(b * Basis(Vector3.FORWARD, PI * 0.5), p + Vector3(0, 0.8, 0)))


func _props(_g0: Node) -> void:
	# Along the island road: barrels, crates and a chest here and there.
	for spec: Array in [["island_in", 30.0, 1.0], ["shore", 20.0, -1.0], ["cliffs", -30.0, 1.0], ["ruins", 22.0, 1.0], ["chapel", 8.0, -1.0], ["west_shore", -12.0, -1.0], ["west2", 20.0, 1.0]]:
		var d := _nd(spec[0], float(spec[1]))
		var f := _frame(d)
		var s := float(spec[2])
		var q: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * s * (_width_at(d) * 0.5 + 3.5)
		if _road_clear(q.x, q.z) < 2.0:
			continue
		var gy := _ground_at(q.x, q.z)
		_barrels(Vector3(q.x, gy, q.z), 2)
		_crate(Vector3(q.x, gy, q.z) + (f[1] as Vector3) * 2.0, rng.randf(), 1.2)
		if int(spec[1]) % 2 == 0:
			_chest(Vector3(q.x, gy, q.z) - (f[1] as Vector3) * 2.2, atan2((f[2] as Vector3).x * s, (f[2] as Vector3).z * s), false)


# ---------------------------------------------------------------- gulls
var _gull_sit: ArrayMesh
var _gull_fly: ArrayMesh

func _gull_mesh(flying: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var white := Color(0.96, 0.96, 0.95)
	var grey := Color(0.62, 0.65, 0.7)
	var tri := func(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
		for v: Vector3 in [a, b, c, a, c, b]:
			st.set_color(col)
			st.add_vertex(v)
	# Body: a stretched diamond along +z (head forward).
	var n := Vector3(0, 0, 0.32)
	var t := Vector3(0, 0.02, -0.3)
	var ring: Array[Vector3] = [Vector3(0.09, 0, 0), Vector3(0, 0.1, 0), Vector3(-0.09, 0, 0), Vector3(0, -0.08, 0)]
	for i in 4:
		tri.call(n, ring[i], ring[(i + 1) % 4], white)
		tri.call(t, ring[(i + 1) % 4], ring[i], white if i != 1 else grey)
	tri.call(n + Vector3(0, 0.02, 0.0), n + Vector3(0.02, 0, 0.1), n + Vector3(-0.02, 0, 0.1), Color(1.0, 0.7, 0.2))
	if flying:
		for s: float in [-1.0, 1.0]:
			tri.call(Vector3(s * 0.05, 0.05, 0.08), Vector3(s * 0.05, 0.05, -0.08), Vector3(s * 0.32, 0.12, 0.0), grey)
			tri.call(Vector3(s * 0.32, 0.12, 0.0), Vector3(s * 0.32, 0.12, -0.08), Vector3(s * 0.55, 0.02, -0.06), grey.darkened(0.3))
	else:
		for s: float in [-1.0, 1.0]:
			tri.call(Vector3(s * 0.09, 0.06, 0.1), Vector3(s * 0.09, 0.06, -0.12), Vector3(s * 0.05, 0.0, -0.34), grey)
		tri.call(Vector3(0.02, -0.08, 0), Vector3(-0.02, -0.08, 0), Vector3(0, -0.2, 0.02), Color(0.9, 0.6, 0.2))
	st.generate_normals()
	return st.commit()


func _gull_at(p: Vector3, yaw: float) -> void:
	if _gull_sit == null:
		_gull_sit = _gull_mesh(false)
	_part(_gull_sit, _gull_vc(), Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * 1.6), p + Vector3(0, 0.32, 0)))


var _gull_m: StandardMaterial3D

func _gull_vc() -> StandardMaterial3D:
	if _gull_m == null:
		_gull_m = _vertex_color_mat(0.8)
		_gull_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _gull_m


func _gulls(g0: Node) -> void:
	var g := _group("Gulls", g0)
	if _gull_fly == null:
		_gull_fly = _gull_mesh(true)
	# Gulls on the ship's yards and rail.
	for k in 6:
		_gull_at(Vector3(-130.0 + k * 9.0, DECK + 1.3, SHIP_Z1 + 1.4), rng.randf() * TAU)
	# Flocks circling over the beach, the island and the ship.
	var k := 0
	for c: Vector3 in [Vector3(-40, 26, 230), Vector3(60, 34, 120), Vector3(20, 48, -230), Vector3(-110, 42, -400), Vector3(130, 30, -240), Vector3(-90, 30, -150)]:
		var pivot := Node3D.new()
		pivot.name = "Flock%d" % k
		pivot.set_script(load("res://scripts/spinner.gd"))
		pivot.set("axis", Vector3.UP)
		pivot.set("speed", 0.035 + 0.015 * (k % 3))
		pivot.position = c
		pivot.rotation.y = rng.randf() * TAU
		_own(pivot, g)
		for j in 4:
			var r := rng.randf_range(10.0, 26.0)
			var a := rng.randf() * TAU
			var q := Vector3(cos(a) * r, rng.randf_range(-4.0, 4.0), sin(a) * r)
			# Flying round the circle (tangent), banked in.
			var tangent := Vector3(-sin(a), 0, cos(a))
			var b := Basis.looking_at(-tangent, Vector3.UP) * Basis(Vector3.FORWARD, 0.35)
			var gm := _mi("Gull", _gull_fly, _gull_vc(), Transform3D(b.scaled(Vector3.ONE * 2.4), q))
			gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_own(gm, pivot)
		k += 1


# ---------------------------------------------------------------- the far view
## The far headland across the water: granite cliffs, a white lighthouse
## with a red top (its beam turns at night), white houses with red roofs,
## pines.
func _headland(g0: Node) -> void:
	var g := _group("Headland", g0)
	var c := Vector3(360, 0, -430)
	var top_y := 18.0
	for k in 40:
		var a := TAU * k / 40.0 + rng.randf_range(-0.05, 0.05)
		var r := rng.randf_range(46.0, 60.0)
		var size := rng.randf_range(14.0, 24.0)
		_rock(c + Vector3(cos(a) * r, SEA_Y - 3.0, sin(a) * r), size, true, (top_y + 3.0) / size * rng.randf_range(0.85, 1.15))
		if k % 2 == 0:
			_foam_ring(c + Vector3(cos(a) * (r + 6.0), SEA_Y + 0.05, sin(a) * (r + 6.0)), size * 0.6)
	for k in 14:
		var a := rng.randf() * TAU
		var r := rng.randf_range(0.0, 34.0)
		var size := rng.randf_range(16.0, 26.0)
		_rock(c + Vector3(cos(a) * r, top_y - size * 0.55, sin(a) * r), size, true, 0.7)
	# The green top.
	var cap := PackedVector3Array()
	for k in 14:
		var a := TAU * k / 14.0
		cap.append(Vector3(cos(a) * 54.0, 0, sin(a) * 54.0))
		cap.append(Vector3(cos(a + 0.2) * 40.0, 3.0, sin(a + 0.2) * 40.0))
	_own(_mi("Top", _hull_mesh(cap), _mat(Color(0.32, 0.47, 0.2), 0.95), Transform3D(Basis.IDENTITY, c + Vector3(0, top_y - 1.0, 0))), g)
	var ground := top_y + 2.0
	# The lighthouse.
	var lh := c + Vector3(-18, ground, 12)
	_part(_cyl(3.6, 3.0, 3.6, 16), _white, Transform3D(Basis.IDENTITY, lh + Vector3(0, 1.5, 0)))
	_part(_cyl(3.2, 22.0, 2.4, 16), _white, Transform3D(Basis.IDENTITY, lh + Vector3(0, 14.0, 0)))
	var red := _mat(Color(0.78, 0.14, 0.12), 0.6)
	for y: float in [9.0, 17.0]:
		_part(_cyl(3.0 - (y - 3.0) * 0.036, 1.6, 2.9 - (y - 3.0) * 0.036, 16), red, Transform3D(Basis.IDENTITY, lh + Vector3(0, y, 0)))
	_part(_cyl(3.6, 0.6, -1.0, 16), red, Transform3D(Basis.IDENTITY, lh + Vector3(0, 25.3, 0)))
	_part(_cyl(2.0, 3.0, -1.0, 12), _mat(Color(1.0, 0.92, 0.6), 0.2, 0.0, 2.5), Transform3D(Basis.IDENTITY, lh + Vector3(0, 27.1, 0)))
	_part(_cyl(0.3, 2.6, 2.4, 12), red, Transform3D(Basis.IDENTITY, lh + Vector3(0, 29.9, 0)))
	_part(_cyl(0.12, 2.0, -1.0, 4), _iron, Transform3D(Basis.IDENTITY, lh + Vector3(0, 32.0, 0)))
	var beam := Node3D.new()
	beam.name = "Beam"
	beam.set_script(load("res://scripts/spinner.gd"))
	beam.set("axis", Vector3.UP)
	beam.set("speed", 0.12)
	beam.position = lh + Vector3(0, 27.1, 0)
	_own(beam, _night)
	var bm := _mat(Color(1.0, 0.95, 0.7, 0.12), 0.5, 0.0, 1.5)
	bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	for s: float in [-1.0, 1.0]:
		var cone := _mi("Ray", _cyl(9.0, 160.0, 1.0, 12), bm, Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * s), Vector3(0, 0, -s * 80.0)))
		cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_own(cone, beam)
	_light("LighthouseLamp", lh + Vector3(0, 27.1, 0), Color(1.0, 0.9, 0.6), 4.0, 60.0, _night)
	# White houses with red roofs.
	var roof := _mat(Color(0.72, 0.18, 0.14), 0.7)
	for k in 6:
		var a := 0.6 + k * 0.7
		var hp := c + Vector3(cos(a) * rng.randf_range(10.0, 30.0), ground, sin(a) * rng.randf_range(10.0, 30.0))
		var sz := Vector3(rng.randf_range(7, 10), rng.randf_range(4, 6), rng.randf_range(6, 8))
		var hb := Basis(Vector3.UP, rng.randf_range(-0.6, 0.6))
		_part(_box(sz), _white, Transform3D(hb, hp + Vector3(0, sz.y * 0.5, 0)))
		var pr := PrismMesh.new()
		pr.size = Vector3(sz.x + 1.0, sz.y * 0.6, sz.z + 1.0)
		_part(pr, roof, Transform3D(hb, hp + Vector3(0, sz.y + sz.y * 0.3, 0)))
		_part(_box(Vector3(1.2, 1.6, 0.1)), _glow, Transform3D(hb, hp + hb * Vector3(0, 2.0, sz.z * 0.5 + 0.05)))
	# Pines round the houses.
	var trunks: Array = []
	for k in 30:
		var a := rng.randf() * TAU
		var r := rng.randf_range(8.0, 44.0)
		var tp := c + Vector3(cos(a) * r, ground - 0.5, sin(a) * r)
		if tp.distance_to(lh) < 8.0:
			continue
		var hh := rng.randf_range(9.0, 15.0)
		trunks.append(Transform3D(Basis.from_scale(Vector3(1, hh * 0.6, 1)), tp + Vector3.UP * hh * 0.3))
	_kit_trees(trunks, [], true, g)


## Low hills all round on the far shores, across the water.
func _far_view(g0: Node) -> void:
	var g := _group("FarView", g0)
	var hills: Array = []
	var hc: Array = []
	for k in 30:
		var a := TAU * k / 30.0 + rng.randf_range(-0.06, 0.06)
		var r := rng.randf_range(1150.0, 1450.0)
		var s := rng.randf_range(240.0, 420.0)
		hills.append(Transform3D(Basis.from_scale(Vector3(s, s * rng.randf_range(0.14, 0.24), s)), Vector3(cos(a) * r, -s * 0.06, -100.0 + sin(a) * r)))
		hc.append(Color(0.32, 0.46, 0.26).lerp(Color(0.26, 0.4, 0.3), rng.randf()))
	_scatter("Hills", _sphere(1.0, 16), _vertex_color_mat(0.95), hills, hc, g)
	# A couple of islets on the way out.
	for c: Vector3 in [Vector3(-330, 0, -520), Vector3(250, 0, -640), Vector3(-480, 0, -260)]:
		for k in 6:
			var size := rng.randf_range(10.0, 22.0)
			_rock(c + Vector3(rng.randf_range(-18, 18), SEA_Y - 2.0, rng.randf_range(-18, 18)), size, k % 2 == 0, 0.7)
		var trunks: Array = []
		for k in 6:
			var hh := rng.randf_range(8.0, 12.0)
			trunks.append(Transform3D(Basis.from_scale(Vector3(1, hh * 0.6, 1)), c + Vector3(rng.randf_range(-12, 12), 7.0, rng.randf_range(-12, 12)) + Vector3.UP * hh * 0.3))
		_kit_trees(trunks, [], true, g)
