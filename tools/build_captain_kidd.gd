extends "res://tools/track_kit.gd"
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
		"sea_level": SEA_Y, "sand": Color(0.78, 0.7, 0.52)}
	# Lap 1 is morning; the DayCycle takes it to late afternoon, then night.
	SKY = {"top": Color(0.38, 0.58, 0.88), "horizon": Color(0.92, 0.86, 0.8), "ground": Color(0.3, 0.35, 0.4), "saturation": 1.0}
	SUN = {"color": Color(1.0, 0.9, 0.78), "energy": 1.05, "rot": Vector3(-25, 110, 0)}
	LOOK = {"warmth": 0.6, "nature": true, "kerbs": true}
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
	_pt(82, 1.0, -112, 12, 9, "shore")
	_pt(122, 1.5, -158, 12, 9, "")
	_pt(140, 2.0, -220, 12, 9, "cliffs")
	_pt(124, 3.0, -282, 12, 9, "")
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
	_day_cycle()
	_trees(170, -120, -360, 160, -80, func(x, z, gy): return gy > 3.0 and _road_clear(x, z) > 7.0, _root, Color(0.18, 0.36, 0.14), Color(0.28, 0.45, 0.18), 7.0)
	_rocks(220, -140, -380, 170, -60, func(_x, _z, gy): return gy > SEA_Y - 1.5 and gy < 4.0, _root, Vector2(0.6, 2.6), Color(0.42, 0.4, 0.38), 3.0)
	_sfx_loop("Gulls", "res://assets/sfx/gulls_loop.wav", Vector3(0, 6, 120), -8.0, 120.0, _root)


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


## Morning, late afternoon, night: one light for each lap.
func _day_cycle() -> void:
	var dc := Node.new()
	dc.name = "DayCycle"
	dc.set_script(load("res://scripts/day_cycle.gd"))
	var laps: Array[Dictionary] = [
		{"sun_rot": SUN.rot, "sun_color": SUN.color, "sun_energy": SUN.energy, "ambient": AMBIENT,
			"top": SKY.top, "horizon": SKY.horizon, "ground": SKY.ground, "fog": FOG.color},
		{"sun_rot": Vector3(-13, 250, 0), "sun_color": Color(1.0, 0.66, 0.38), "sun_energy": 0.95, "ambient": 0.6,
			"top": Color(0.32, 0.4, 0.68), "horizon": Color(1.0, 0.64, 0.4), "ground": Color(0.28, 0.24, 0.24), "fog": Color(0.95, 0.72, 0.55)},
		{"sun_rot": Vector3(-50, 300, 0), "sun_color": Color(0.55, 0.65, 0.95), "sun_energy": 0.22, "ambient": 0.2,
			"top": Color(0.015, 0.025, 0.07), "horizon": Color(0.07, 0.09, 0.17), "ground": Color(0.02, 0.02, 0.04), "fog": Color(0.07, 0.09, 0.15)},
	]
	dc.set("laps", laps)
	_own(dc, _root)


func _sea() -> void:
	var g := _group("Sea")
	g.set_script(load("res://scripts/tide.gd"))
	g.set("levels", PackedFloat32Array([0.0, 0.22, 0.42]))
	var sea := ShaderMaterial.new()
	sea.shader = load("res://shaders/sea.gdshader")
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
		_own(_mi("Boat", _box(Vector3(3, 1.4, 9)), _mat(Color(0.92, 0.92, 0.9), 0.5), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p + Vector3(0, 0.4, 0))), _root)
		_own(_mi("Sail", _box(Vector3(0.1, 7, 4)), _mat(Color(0.98, 0.97, 0.94), 0.8), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p + Vector3(0, 4.5, 0))), _root)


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
	var stone := _mat(Color(0.6, 0.58, 0.52), 0.95)
	var moss := _mat(Color(0.35, 0.42, 0.25), 0.95)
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
	var gold := _mat(Color(0.95, 0.75, 0.25), 0.25, 0.9, 0.4)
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
	var hull := _mat(Color(0.36, 0.22, 0.12), 0.8)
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
	var sail := _mat(Color(0.92, 0.88, 0.78), 0.9)
	sail.cull_mode = BaseMaterial3D.CULL_DISABLED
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
			_own(_mi("Sail", _box(Vector3(0.15, 8.0, 18.0)), sail, Transform3D(Basis.IDENTITY, mp + Vector3(0.6, y - 4.2, 0))), g)
		k += 1
	_own(_mi("Flag", _box(Vector3(0.1, 3.0, 5.0)), _mat(Color(0.05, 0.05, 0.05), 0.8), Transform3D(Basis.IDENTITY, Vector3(-106.0, DECK + 34.0, -394.5))), g)
	_label("X", Vector3(-106.0, DECK + 34.0, -397.1), Vector3(0, 0, -1), 160, Color(0.95, 0.95, 0.9), g)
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
	_solid_box("Fort", Vector3(16, 6, 12), Transform3D(Basis.IDENTITY, fort + Vector3(0, -3.0, 0)), _mat(Color(0.55, 0.52, 0.46), 0.95), g)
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
