extends "res://tools/track_kit.gd"
## Track: Foxwood Casino (Mashantucket, CT), from the Connecticut track
## bible part 2. Quiet → overwhelming → quiet. The wooded approach (the
## resort towers growing through the trees) → in by the service entrance
## onto the casino floor (slot-machine chicanes, the giant roulette wheel,
## falling chips) → the long empty bingo hall → up the hotel atrium's
## spiral (or straight across it on the suspended bridge) → the rooftop
## → down through the parking garage → the reservation road home.
## The cultural exhibit in the bingo hall is set well off the racing
## surface: scenery only, never a hazard or a target.
## Run: godot --headless --path . --script res://tools/build_foxwood_casino.gd

const CASINO := [Vector3(-19, 8, -40), Vector3(162, 16, 140)]     # x -100..62, z -110..30
const BINGO := [Vector3(31, 6, -186), Vector3(62, 12, 152)]       # x 0..62, z -262..-110
const ATRIUM := Vector3(5, 0, -300)
const ATRIUM_R := 36.0
const RAMP_R := 26.0
const TOP_Y := 18.0
const PODIUM := Rect2(-40, -420, 130, 80)                           # x -40..90, z -420..-340
const GARAGE := Rect2(100, -380, 92, 97)                            # x 100..192, z -380..-283
const LEVELS := [4.5, 9.0]
const RESORT := Rect2(-120, -430, 330, 470)
const SPLIT_FROM := 337.5   # degrees round the spiral where the bridge leaves
const SPLIT_TO := 472.5
const LANDING := 10.0
var bridge: Dictionary


func _configure() -> void:
	OUT = "res://scenes/tracks/foxwood_casino.tscn"
	TRACK_ID = "foxwood_casino"
	TRACK_NAME = "Foxwood Casino"
	MUSIC = "casino"
	KILL_HEIGHT = -10.0
	GRID_X0 = -380.0
	GRID_Z0 = -560.0
	GRID_X1 = 380.0
	GRID_Z1 = 360.0
	TERRAIN_SURFACE = "grass"
	TERRAIN_PARAMS = {"volcano": Vector2(9999, 9999), "lake": Vector3(9999, 9999, 1),
		"gravel_zone": Vector4(RESORT.position.x, RESORT.position.y, RESORT.end.x, RESORT.end.y),
		"gravel": Color(0.28, 0.28, 0.3)}
	SKY = {"top": Color(0.3, 0.45, 0.75), "horizon": Color(0.85, 0.75, 0.65), "ground": Color(0.25, 0.3, 0.2)}
	SUN = {"color": Color(1.0, 0.88, 0.7), "energy": 1.1, "rot": Vector3(-30, 200, 0)}
	LOOK = {"sky": "rural_asphalt_road", "warmth": 0.5, "haze": 0.001, "nature": true, "kerbs": true}
	FOG = {"color": Color(0.78, 0.76, 0.72), "density": 0.0006}
	CHECKPOINTS = ["start", "service", "chips", "bingo", "spiral_low", "spiral_top", "roof", "g_mid", "garage_out", "reservation"]
	PADS = [["bingo", -30.0, 0.0], ["bingo", 10.0, 0.0], ["reservation", 20.0, 0.0], ["garage_out", 20.0, 0.0]]
	ITEM_ROWS = [[0, 1, 0.55], [3, 4, 0.3], [6, 7, 0.4], [8, 9, 0.5]]
	AMBIENCE_SPOTS = [["Woods", Vector3(-180, 4, 90)], ["Return", Vector3(100, 3, 50)]]
	WIND_DB = -22.0
	ROAD_SIDE_COLOR = Color(0.5, 0.48, 0.45)


# ---------------------------------------------------------------- route
func _ramp_y(deg: float) -> float:
	var t := -deg
	var flat := 0.0
	for c: float in [SPLIT_FROM, SPLIT_TO]:
		flat += clampf(t - (c - LANDING), 0.0, 2.0 * LANDING)
	return 0.5 + (TOP_Y - 0.5) * (t - flat) / (720.0 - 4.0 * LANDING)


func _spiral_at(deg: float, r := RAMP_R) -> Vector3:
	var a := deg_to_rad(deg)
	return Vector3(ATRIUM.x + r * cos(a), _ramp_y(deg), ATRIUM.z + r * sin(a))


func _route() -> void:
	# Sector 1: the quiet wooded approach.
	# (Wide and straight behind the line, so the whole grid is on the road.)
	_pt(28, 3.0, 106, 20, 0, "road_in", 0, 1, 0)
	_pt(-20, 3.0, 110, 20, 0, "start", 0, 1, 0)
	_pt(-100, 3.0, 112, 14, 0, "towers_view", 0, 1, 3)
	_pt(-150, 2.0, 75, 12, 0, "", 0, 1, 3)
	_pt(-142, 1.0, 35, 12, 13, "service_road", 0, 1, 3)
	# Sector 2: the casino floor.
	_pt(-94, 0.5, 12, 12, 26, "service", 0, 1, 3)
	_pt(-80, 0.5, 4, 11, 26, "slots", 0, 1, 3)
	_pt(-63, 0.5, 16, 11, 26, "", 0, 1, 3)
	_pt(-46, 0.5, 2, 11, 26, "", 0, 1, 3)
	_pt(-28, 0.5, 14, 11, 26, "", 0, 1, 3)
	_pt(-10, 0.5, 2, 16, 26, "", 0, 1, 3)
	_pt(9, 0.5, -12, 22, 26, "roulette", 0, 1, 3)
	_pt(25, 0.5, -32, 14, 26, "", 0, 1, 3)
	_pt(31, 0.5, -58, 14, 26, "chips", 0, 1, 3)
	_pt(31, 0.5, -92, 14, 26, "", 0, 1, 3)
	# Sector 3: the bingo hall, a long empty straight.
	_pt(31, 0.5, -130, 16, 10, "bingo_in", 0, 1, 3)
	_pt(31, 0.5, -196, 16, 10, "bingo", 0, 1, 3)
	_pt(31, 0.5, -262, 14, 10, "atrium_in", 0, 1, 3)
	# Sector 4: the atrium spiral, two turns up round the elevator core.
	var n := 96
	for i in n + 1:
		var deg := -720.0 * float(i) / n
		var nm := ""
		if i == 24:
			nm = "spiral_low"
		elif is_equal_approx(deg, -SPLIT_FROM):
			nm = "split"
		elif is_equal_approx(deg, -SPLIT_TO):
			nm = "rejoin"
		elif i == 84:
			nm = "spiral_top"
		var near_split := absf(deg + SPLIT_FROM) < 14.0 or absf(deg + SPLIT_TO) < 14.0
		var p := _spiral_at(deg)
		_pt(p.x, p.y, p.z, 12.0, 11, nm, 0, 0, 2 if near_split else 3)
	# Out of the top onto the hotel roof.
	_pt(31, TOP_Y + 0.02, -330, 12, 7, "atrium_out", 0, 0, 3)
	_pt(38, TOP_Y + 0.02, -350, 12, 7, "", 0, 0, 3)
	_pt(56, TOP_Y + 0.02, -362, 12, 7, "roof", 0, 0, 3)
	_pt(82, TOP_Y + 0.02, -370, 12, 13, "roof_ramp", 0, 0, 3)
	_pt(112, 15.2, -388, 12, 13, "", 0, 0, 3)
	_pt(138, 11.8, -394, 12, 13, "", 0, 0, 3)
	_pt(153, 9.4, -386, 11, 13, "", 0, 0, 3)
	# Sector 6: down through the parking garage (its ramps stacked in the
	# east bay), round and down, round and down.
	var g := _garage_path()
	for i in g.size():
		var q: Vector3 = g[i][0]
		_pt(q.x, q.y, q.z, 10, 13, g[i][1], 0, 1 if q.y < 0.5 else 0, 3)
	_pt(147, 0.5, -262, 12, 0, "garage_out", 0, 1, 0)
	# Sector 7: the reservation road home through the woods.
	_pt(150, 1.0, -200, 12, 0, "", 0, 1, 0)
	_pt(140, 2.0, -100, 12, 0, "", 0, 1, 0)
	_pt(122, 3.0, 0, 12, 0, "reservation", 0, 1, 0)
	_pt(100, 3.0, 60, 12, 0, "", 0, 1, 0)
	_close()


## The garage route: the I-84 garage's way up, run backwards (down), moved
## to this garage. [position, name]
func _garage_path() -> Array:
	var up: Array = []
	up.append([Vector3(-215, 0.02, 272), "g_ground"])
	up.append([Vector3(-215, 0.02, 240), ""])
	up.append([Vector3(-212, 0.02, 205), ""])
	up.append([Vector3(-198, 0.02, 189), ""])
	var y := 0.02
	for i in LEVELS.size():
		var top: float = LEVELS[i] + 0.02
		up.append([Vector3(-180, y, 194), ""])
		up.append([Vector3(-176, (y + top) * 0.5, 225), ""])
		up.append([Vector3(-176, top, 252), ""])
		up.append([Vector3(-182, top, 266), ""])
		up.append([Vector3(-197, top, 266), ""])
		up.append([Vector3(-205, top, 252), "g_mid" if i == 0 else ("g_top" if i == LEVELS.size() - 1 else "")])
		up.append([Vector3(-206, top, 222), ""])
		if i < LEVELS.size() - 1:
			up.append([Vector3(-204, top, 202), ""])
			up.append([Vector3(-195, top, 189), ""])
		y = top
	up.append([Vector3(-207, y, 196), "g_roof"])
	up.reverse()
	var out: Array = []
	for e in up:
		var p: Vector3 = e[0]
		out.append([Vector3(p.x + 362.0, p.y, p.z - 560.0), e[1]])
	return out


func _side_roads() -> void:
	# The suspended bridge straight across the atrium: shorter, narrow,
	# no rails. Level with the spiral at both ends.
	var c: Array = []
	var r0 := RAMP_R - 3.8
	var p0 := _spiral_at(-SPLIT_FROM, r0)
	var p1 := _spiral_at(-SPLIT_TO, r0)
	var dir := Vector3(p1.x - p0.x, 0, p1.z - p0.z)
	var span := dir.length()
	dir = dir.normalized()
	var ins := 1.5
	var pts := [p0, p0 + dir * ins, p0 + dir * (ins + 2.0)]
	for i in range(1, 6):
		var k := float(i) / 6.0
		var q := p0.lerp(p1, k)
		q.y = lerpf(p0.y, p1.y, (span * k - ins) / (span - 2.0 * ins))
		pts.append(q)
	pts.append(p1 - dir * (ins + 2.0))
	pts.append(p1 - dir * ins)
	pts.append(p1)
	for i in [1, 2]:
		pts[i].y = p0.y
	for i in [pts.size() - 3, pts.size() - 2]:
		pts[i].y = p1.y
	for i in pts.size():
		var q: Vector3 = pts[i]
		_sp(c, q.x, q.y + (0.02 if i == 0 or i == pts.size() - 1 else 0.0), q.z, 4.6, 25, "sb%d" % i, 0, 0, 0)
	bridge = _side_road("SuspendedBridge", c)


# ---------------------------------------------------------------- ground
func _rect_dist(x: float, z: float, r: Rect2) -> float:
	var dx := maxf(maxf(r.position.x - x, x - r.end.x), 0.0)
	var dz := maxf(maxf(r.position.y - z, z - r.end.y), 0.0)
	return Vector2(dx, dz).length()

func _base_height(x: float, z: float) -> float:
	var hills := 3.0 + _noise(x, z) * 6.0 + _noise(x * 0.4, z * 0.4) * 10.0
	return lerpf(0.0, hills, smoothstep(10.0, 120.0, _rect_dist(x, z, RESORT)))

func _ground_post(x: float, z: float, h: float, dmin: float, nearest: Dictionary) -> float:
	var dev := _rect_dist(x, z, RESORT)
	if dev <= 0.0:
		h = 0.35
	# Open-edged roads sit flush with the ground.
	if not nearest.is_empty() and int(nearest.bar) == 0 and int(nearest.fill) == 1:
		var ry: float = (nearest.p as Vector3).y
		if dmin < 7.0:
			h = lerpf(ry - 0.15, h, smoothstep(1.5, 7.0, dmin))
	return h

func _edge_y(x: float, z: float) -> float:
	return _base_height(x, z)


# ---------------------------------------------------------------- features
func _features() -> void:
	_approach()
	_resort_outside()
	_casino_floor()
	_bingo_hall()
	_atrium()
	_rooftop()
	_garage()
	_white_fox()
	# Knocked off the slots floor into the back of the hall: put back.
	var c := Vector3(-48, 1.0, 36)
	var sz := Vector3(96, 1.6, 22)
	var ok := true
	for x in range(-94, 0, 4):
		for z in range(26, 46, 4):
			if _road_clear(float(x), float(z)) < 1.0:
				ok = false
	if ok:
		_catch("SlotsBackCatch", c, sz, 0.0, _root)
	else:
		push_warning("SlotsBackCatch overlaps the road; skipped")


func _approach() -> void:
	var g := _group("Approach")
	_trees(900, GRID_X0, GRID_Z0, GRID_X1, GRID_Z1, func(x, z, _gy): return _rect_dist(x, z, RESORT) > 12.0, g, Color(0.16, 0.34, 0.13), Color(0.3, 0.46, 0.17), 7.0, Vector2(10.0, 18.0))
	var sf := _frame(_nd("start"))
	_own(_mi("StartBanner", _box(Vector3(18, 1.4, 0.3)), _mat(Color(0.1, 0.25, 0.3)), Transform3D(Basis.looking_at(sf[1], Vector3.UP), (sf[0] as Vector3) + Vector3(0, 7, 0))), g)
	_label("FOXWOOD", (sf[0] as Vector3) + Vector3(0, 7, 0) - (sf[1] as Vector3) * 0.2, -(sf[1] as Vector3), 110, Color(0.95, 0.85, 0.5), g)
	for s: float in [-1.0, 1.0]:
		_own(_mi("BannerPost", _cyl(0.3, 7.5), _mat(Color(0.3, 0.3, 0.32)), Transform3D(Basis.IDENTITY, (sf[0] as Vector3) + (sf[2] as Vector3) * s * 9.0 + Vector3(0, 3.7, 0))), g)
	var sign := _beside("towers_view", 10.0, 10.0)
	_solid_box("ResortSign", Vector3(0.6, 3.0, 8.0), Transform3D(Basis(Vector3.UP, 0.5), sign + Vector3(0, 1.5, 0)), _mat(Color(0.15, 0.3, 0.32)), g)
	_label("FOXWOOD RESORT CASINO →", sign + Vector3(0.4, 2.2, 0), Vector3(1, 0, 0.3).normalized(), 50, Color(1, 0.9, 0.6), g)
	_sfx_loop("WoodsBirds", "res://assets/sfx/swamp_loop.wav", Vector3(-200, 6, 100), -16.0, 30.0, g)


func _resort_outside() -> void:
	var g := _group("Resort")
	# The hotel towers you see growing through the trees, on the podium.
	var glass := _mat(Color(0.35, 0.55, 0.6), 0.15, 0.5)
	_solid_box("Podium", Vector3(PODIUM.size.x, TOP_Y, PODIUM.size.y), Transform3D(Basis.IDENTITY, Vector3(PODIUM.get_center().x, TOP_Y * 0.5, PODIUM.get_center().y)), _mat(Color(0.72, 0.7, 0.66)), g, "concrete")
	for spec in [[Vector3(-12, 0, -400), Vector3(36, 92, 22)], [Vector3(55, 0, -405), Vector3(30, 76, 20)]]:
		var p: Vector3 = spec[0]
		var sz: Vector3 = spec[1]
		_solid_box("Tower", sz, Transform3D(Basis.IDENTITY, p + Vector3(0, TOP_Y + sz.y * 0.5, 0)), glass, g)
		_own(_mi("TowerCrown", _cyl(sz.x * 0.4, 8.0, sz.x * 0.2, 4), _mat(Color(0.3, 0.45, 0.48), 0.2, 0.6), Transform3D(Basis(Vector3.UP, PI * 0.25), p + Vector3(0, TOP_Y + sz.y + 4.0, 0))), g)
		for k in 18:
			var holder := Node3D.new()
			holder.name = "TowerLights%d" % k
			holder.set_script(load("res://scripts/lap_glow.gd"))
			holder.set("flicker", 0.1 * float(k % 3))
			holder.set("seed_val", k)
			holder.position = p + Vector3(0, TOP_Y + 6.0 + k * 4.5, sz.z * 0.5 + 0.1)
			holder.add_child(_mi("Band", _box(Vector3(sz.x - 2.0, 0.6, 0.1)), _mat(Color(1.0, 0.85, 0.55), 0.3, 0.0, 1.2)))
			_own(holder, g)
	_label("FOXWOOD", Vector3(-12, TOP_Y + 80, -388.8), Vector3(0, 0, 1), 900, Color(0.95, 0.85, 0.5), g)
	# The atrium's glass dome above everything.
	_own(_mi("Dome", _sphere(ATRIUM_R + 1.0, 24), _mat(Color(0.6, 0.8, 0.85, 0.35), 0.1, 0.3), Transform3D(Basis.from_scale(Vector3(1, 0.35, 1)), ATRIUM + Vector3(0, 40, 0))), g)
	# Casino frontage: marquee screens and the big sign.
	_label("FOXWOOD RESORT CASINO", Vector3(-19, 13, 30.8), Vector3(0, 0, 1), 260, Color(1.0, 0.8, 0.3), g)
	var screen := _mat(Color(0.4, 0.1, 0.6), 0.4, 0.0, 2.0)
	_own(_mi("Marquee", _box(Vector3(26, 10, 0.4)), screen, Transform3D(Basis.IDENTITY, Vector3(30, 22, 31))), g)
	_own(_mi("MarqueePost", _box(Vector3(2, 18, 2)), _mat(Color(0.3, 0.3, 0.32)), Transform3D(Basis.IDENTITY, Vector3(30, 9, 32))), g)
	# The service yard by the entrance.
	for k in 3:
		_solid_box("Truck%d" % k, Vector3(3, 3.6, 10), Transform3D(Basis(Vector3.UP, 0.2), Vector3(-120.0 + k * 5.0, 1.8, -10.0)), _mat(Color(0.85, 0.85, 0.85), 0.5), g)
	_label("SERVICE ENTRANCE", Vector3(-100.8, 8, 12), Vector3(-1, 0, 0), 70, Color(0.95, 0.95, 0.9), g)


# ---- Sector 2: the casino floor
func _casino_floor() -> void:
	var g := _group("CasinoFloor")
	_hull("CasinoShell", CASINO, _mat(Color(0.32, 0.24, 0.3), 0.8), g, [], 7.5, false)
	var c: Vector3 = CASINO[0]
	var s: Vector3 = CASINO[1]
	_own(_mi("Floor", _box(Vector3(s.x - 1, 0.1, s.z - 1)), _mat(Color(0.12, 0.05, 0.08), 0.2, 0.3), Transform3D(Basis.IDENTITY, Vector3(c.x, 0.32, c.z))), g)
	_own(_mi("Ceiling", _box(Vector3(s.x - 1, 0.4, s.z - 1)), _mat(Color(0.25, 0.2, 0.15), 0.6, 0.3), Transform3D(Basis.IDENTITY, Vector3(c.x, 9.0, c.z))), g)
	var dz := Area3D.new()
	dz.name = "CasinoDark"
	dz.set_script(load("res://scripts/dark_zone.gd"))
	dz.set("size", s - Vector3(2, 0, 2))
	dz.set("ambient", 0.3)
	dz.set("sun", 0.0)
	dz.position = c
	_own(dz, g)
	# Slot machines line the chicane (and fill the floor behind them).
	var mats: Array = []
	for col in [Color(1.0, 0.3, 0.3), Color(0.3, 0.8, 1.0), Color(1.0, 0.85, 0.2), Color(0.6, 0.35, 1.0), Color(0.3, 1.0, 0.5)]:
		mats.append(_mat(col, 0.3, 0.0, 2.4))
	var body := _mat(Color(0.15, 0.13, 0.16), 0.3, 0.4)
	var d := _nd("service", 4.0)
	var k := 0
	while d < _nd("roulette", -10.0):
		for side: float in [-1.0, 1.0]:
			var f := _frame(d)
			var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * side * (_width_at(d) * 0.5 + 1.4)
			p.y = 0.35
			if _clear3(p + Vector3(0, 0.5, 0)) < 0.5:
				continue
			var face := -(f[2] as Vector3) * side
			var b := Basis.looking_at(Vector3(face.x, 0, face.z).normalized(), Vector3.UP)
			_slot(p, b, mats[k % mats.size()], body, g, k)
			k += 1
		d += 2.6
	for row in 6:
		for i in 14:
			var p := Vector3(-90.0 + i * 6.5, 0.35, -20.0 - row * 13.0)
			if _road_clear(p.x, p.z) > 2.5 and CASINO_RECT().grow(-3.0).has_point(Vector2(p.x, p.z)):
				_slot(p, Basis(Vector3.UP, PI * float(row % 2)), mats[(row + i) % mats.size()], body, g, k)
				k += 1
	# Gaming tables, screens, signs, chandeliers.
	for i in 8:
		var tp := Vector3(-80.0 + i * 12.0, 0.35, 24.0)
		if _road_clear(tp.x, tp.z) > 3.0:
			_solid_cyl("Table%d" % i, 2.6, 1.0, tp + Vector3(0, 0.5, 0), _mat(Color(0.1, 0.4, 0.2), 0.8), g)
	for spec in [["SLOTS", Vector3(-60, 7, 29.4), Vector3(0, 0, -1)], ["HIGH LIMIT", Vector3(-99.4, 7, -40), Vector3(1, 0, 0)], ["POKER", Vector3(61.4, 7, -10), Vector3(-1, 0, 0)], ["JACKPOT!", Vector3(10, 7.5, -109.4), Vector3(0, 0, 1)]]:
		var l := _label(spec[0], spec[1], spec[2], 140, Color(1.0, 0.85, 0.3), g)
		var _u := l
	for i in 10:
		var lp := Vector3(-85.0 + (i % 5) * 34.0, 8.2, 10.0 - (i / 5) * 60.0)
		_own(_mi("Chandelier%d" % i, _sphere(1.6, 10), _mat(Color(1.0, 0.92, 0.75), 0.2, 0.0, 3.0), Transform3D(Basis.IDENTITY, lp)), g)
		_light("ChandelierLight%d" % i, lp + Vector3(0, -1, 0), Color(1.0, 0.85, 0.6), 1.6, 24.0, g)
	# The giant roulette wheel across the floor.
	var rw := Node3D.new()
	rw.name = "Roulette"
	rw.set_script(load("res://scripts/roulette.gd"))
	rw.set("radius", 9.0)
	rw.set("turns_per_sec", 0.14)
	rw.position = _frame(_nd("roulette"))[0] + Vector3(0, 0.02, 0)
	_own(rw, g)
	_label("ROULETTE · TIME THE GAP", _frame(_nd("roulette", -16.0))[0] + Vector3(0, 6, 0), -(_frame(_nd("roulette", -16.0))[1] as Vector3), 50, Color(1, 0.85, 0.3), g)
	# Falling chips in a set pattern, alternating sides.
	var cd := _nd("chips", -10.0)
	var i2 := 0
	while cd < _nd("bingo_in", -14.0):
		var lat := 3.6 * (-1.0 if i2 % 2 == 0 else 1.0)
		var fc := Node3D.new()
		fc.name = "Chip%d" % i2
		fc.set_script(load("res://scripts/falling_chip.gd"))
		fc.set("phase", fposmod(i2 * 0.27, 1.0))
		fc.set("period", 4.6)
		fc.set("drop_height", 8.0)
		fc.set("color", [Color(0.85, 0.1, 0.12), Color(0.1, 0.25, 0.75), Color(0.1, 0.55, 0.2), Color(0.12, 0.12, 0.12)][i2 % 4])
		fc.set("radius", 2.5)
		fc.set("side_hint", -signf(lat))
		fc.position = _xform_on(cd, lat, 0.02).origin
		_own(fc, g)
		cd += 15.0
		i2 += 1
	_audio_zone("CasinoNoise", c, s, ["echo"], g)
	_sfx_loop("Slots", "res://assets/sfx/slots_loop.wav", Vector3(-50, 3, 5), 0.0, 22.0, g)
	_sfx_loop("Slots2", "res://assets/sfx/slots_loop.wav", Vector3(10, 3, -40), -2.0, 22.0, g)


func CASINO_RECT() -> Rect2:
	var c: Vector3 = CASINO[0]
	var s: Vector3 = CASINO[1]
	return Rect2(c.x - s.x * 0.5, c.z - s.z * 0.5, s.x, s.z)


func _slot(p: Vector3, b: Basis, screen: Material, body: Material, parent: Node, i: int) -> void:
	var sb := StaticBody3D.new()
	sb.name = "Slot%d" % i
	sb.set_script(load("res://scripts/coin_bump.gd"))
	sb.set("size", Vector3(1.8, 3.0, 1.6))
	sb.transform = Transform3D(b, p)
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = Vector3(1.8, 3.0, 1.6)
	cs.shape = sh
	cs.position.y = 1.5
	sb.add_child(cs)
	sb.add_child(_mi("Cabinet", _box(Vector3(1.8, 3.0, 1.6)), body, Transform3D(Basis.IDENTITY, Vector3(0, 1.5, 0))))
	sb.add_child(_mi("Screen", _box(Vector3(1.4, 1.1, 0.05)), screen, Transform3D(Basis.IDENTITY, Vector3(0, 2.1, -0.83))))
	sb.add_child(_mi("Topper", _box(Vector3(1.8, 0.5, 1.0)), screen, Transform3D(Basis.IDENTITY, Vector3(0, 3.25, -0.2))))
	_own(sb, parent)


# ---- Sector 3: the bingo hall
func _bingo_hall() -> void:
	var g := _group("BingoHall")
	_hull("BingoShell", BINGO, _mat(Color(0.55, 0.5, 0.45), 0.85), g, [], 7.0, false)
	var c: Vector3 = BINGO[0]
	var s: Vector3 = BINGO[1]
	# Long rows of tables, empty chairs, the number board.
	for row in 2:
		for i in 12:
			for side: float in [-1.0, 1.0]:
				var tp := Vector3(c.x + side * (12.0 + row * 7.0), 0.35, -125.0 - i * 11.5)
				if _road_clear(tp.x, tp.z) > 1.5 and absf(tp.x - c.x) < s.x * 0.5 - 3.0:
					_solid_box("BingoTable", Vector3(2.0, 1.0, 9.0), Transform3D(Basis.IDENTITY, tp + Vector3(0, 0.5, 0)), _mat(Color(0.85, 0.82, 0.75)), g)
	_own(_mi("NumberBoard", _box(Vector3(30, 8, 0.4)), _mat(Color(0.05, 0.05, 0.06)), Transform3D(Basis.IDENTITY, Vector3(c.x, 8, -261.2))), g)
	_label("B 7   I 22   N 41   G 53   O 68", Vector3(c.x, 8, -260.9), Vector3(0, 0, 1), 140, Color(1.0, 0.6, 0.2), g)
	for i in 6:
		_light("HallLamp%d" % i, Vector3(c.x, 10, -125.0 - i * 26.0), Color(1.0, 0.95, 0.85), 0.9, 22.0, g)
	# The cultural exhibit: glass cases on raised plinths along the far
	# walls, roped off, nowhere near the racing line.
	for i in 5:
		for side: float in [-1.0, 1.0]:
			var ep := Vector3(c.x + side * (s.x * 0.5 - 3.0), 0.35, -135.0 - i * 26.0)
			_solid_box("ExhibitPlinth", Vector3(2.4, 1.2, 3.6), Transform3D(Basis.IDENTITY, ep + Vector3(0, 0.6, 0)), _mat(Color(0.4, 0.32, 0.24), 0.8), g)
			_own(_mi("ExhibitCase", _box(Vector3(2.2, 2.0, 3.4)), _mat(Color(0.85, 0.92, 1.0, 0.25), 0.05), Transform3D(Basis.IDENTITY, ep + Vector3(0, 2.2, 0))), g)
			_light("ExhibitLight", ep + Vector3(0, 4.0, 0), Color(1.0, 0.9, 0.75), 0.8, 6.0, g)
	_label("CULTURAL EXHIBIT · PLEASE DO NOT TOUCH", Vector3(c.x - s.x * 0.5 + 0.6, 6, c.z), Vector3(1, 0, 0), 60, Color(0.95, 0.9, 0.8), g)
	_audio_zone("BingoQuiet", c, s, ["echo", "hush"], g)
	# The corridor from the hall into the atrium.
	var d0 := _nd("atrium_in", -2.0)
	var d1 := d0
	while Vector2((_frame(d1)[0] as Vector3).x - ATRIUM.x, (_frame(d1)[0] as Vector3).z - ATRIUM.z).length() > ATRIUM_R - 0.5:
		d1 += 0.5
	_corridor("AtriumPassage", d0, d1 + 1.5, 7.0, _mat(Color(0.55, 0.5, 0.45), 0.85), g)
	_ceiling("AtriumPassageRoof", d0, d1 + 1.5, 7.0, _mat(Color(0.5, 0.46, 0.42)), g, 2.0)


# ---- Sector 4: the atrium
func _atrium() -> void:
	var g := _group("Atrium")
	var wall := _mat(Color(0.82, 0.78, 0.7), 0.8)
	var h := 46.0
	var segs := 48
	for i in segs:
		var a := TAU * (float(i) + 0.5) / segs
		var piece_w := TAU * ATRIUM_R / segs + 0.4
		var basis := Basis(Vector3.UP, -a + PI * 0.5)
		var pos := Vector3(ATRIUM.x + cos(a) * ATRIUM_R, 0, ATRIUM.z + sin(a) * ATRIUM_R)
		var in_door := absf(pos.x - 31.0) < 9.5 and pos.z > ATRIUM.z
		var out_door := absf(pos.x - 31.0) < 9.5 and pos.z < ATRIUM.z
		if in_door:
			_solid_box("Wall%d" % i, Vector3(piece_w, h - 8.0, 1.6), Transform3D(basis, pos + Vector3(0, 8.0 + (h - 8.0) * 0.5, 0)), wall, g)
		elif out_door:
			_solid_box("Wall%d" % i, Vector3(piece_w, TOP_Y - 0.6, 1.6), Transform3D(basis, pos + Vector3(0, (TOP_Y - 0.6) * 0.5, 0)), wall, g)
			_solid_box("WallTop%d" % i, Vector3(piece_w, h - TOP_Y - 8.0, 1.6), Transform3D(basis, pos + Vector3(0, TOP_Y + 8.0 + (h - TOP_Y - 8.0) * 0.5, 0)), wall, g)
		else:
			_solid_box("Wall%d" % i, Vector3(piece_w, h, 1.6), Transform3D(basis, pos + Vector3(0, h * 0.5, 0)), wall, g)
	# Hotel floors: balcony rings with lit doorways all the way up.
	for f in 8:
		var y := 6.0 + f * 5.0
		var ring := _mat(Color(0.75, 0.68, 0.55), 0.6)
		for i in segs:
			var a := TAU * (float(i) + 0.5) / segs
			var p := Vector3(ATRIUM.x + cos(a) * (ATRIUM_R - 1.4), y, ATRIUM.z + sin(a) * (ATRIUM_R - 1.4))
			# Nothing across the doorways the road comes in and goes out by
			# (a balcony and a lit door used to hang in the top exit).
			var wp := Vector3(ATRIUM.x + cos(a) * ATRIUM_R, 0, ATRIUM.z + sin(a) * ATRIUM_R)
			if absf(wp.x - 31.0) < 11.0:
				if wp.z > ATRIUM.z and y < 9.0:
					continue
				if wp.z < ATRIUM.z and y > TOP_Y - 3.5 and y < TOP_Y + 8.5:
					continue
			_own(_mi("Balcony", _box(Vector3(TAU * ATRIUM_R / segs + 0.3, 0.4, 1.4)), ring, Transform3D(Basis(Vector3.UP, -a + PI * 0.5), p)), g)
			if (i + f) % 3 == 0:
				_own(_mi("Door", _box(Vector3(1.4, 2.6, 0.1)), _mat(Color(1.0, 0.85, 0.55), 0.4, 0.0, 0.8), Transform3D(Basis(Vector3.UP, -a + PI * 0.5), Vector3(ATRIUM.x + cos(a) * (ATRIUM_R - 0.85), y + 1.5, ATRIUM.z + sin(a) * (ATRIUM_R - 0.85)))), g)
	# The glass elevator core and its car going up and down.
	var core_glass := _mat(Color(0.7, 0.85, 0.9, 0.3), 0.05, 0.3)
	_solid_cyl("Core", 5.0, h, ATRIUM + Vector3(0, h * 0.5, 0), core_glass, g)
	var lift := Node3D.new()
	lift.name = "Elevator"
	lift.set_script(load("res://scripts/mover.gd"))
	lift.set("from", ATRIUM + Vector3(0, 2.0, 0))
	lift.set("to", ATRIUM + Vector3(0, 40.0, 0))
	lift.set("speed", 3.0)
	lift.set("pause", 4.0)
	lift.set("radius", 0.01)
	lift.add_child(_mi("Car", _box(Vector3(4.0, 3.2, 4.0)), _mat(Color(0.95, 0.85, 0.5), 0.3, 0.6, 0.6)))
	_own(lift, g)
	# Fountain and planters on the atrium floor (fall in there and you're
	# put back on the spiral).
	_solid_cyl("Fountain", 11.0, 1.0, ATRIUM + Vector3(0, 0.5, 0), _mat(Color(0.75, 0.72, 0.68)), g)
	_own(_mi("FountainWater", _cyl(10.4, 0.1, -1.0, 32), _mat(Color(0.4, 0.65, 0.8, 0.8), 0.05), Transform3D(Basis.IDENTITY, ATRIUM + Vector3(0, 1.05, 0))), g)
	_catch("AtriumFloor", ATRIUM + Vector3(0, 2.0, 0), Vector3(26, 4.0, 26), 0.0, g)
	_sfx_loop("FountainSound", "res://assets/sfx/river_loop.wav", ATRIUM + Vector3(0, 2, 0), -10.0, 20.0, g)
	_audio_zone("AtriumEcho", ATRIUM + Vector3(0, 20, 0), Vector3(ATRIUM_R * 2.0, 42, ATRIUM_R * 2.0), ["echo"], g)
	for i in 10:
		var a := TAU * i / 10.0
		_light("AtriumLamp%d" % i, ATRIUM + Vector3(cos(a) * 20.0, 4.0 + i * 3.5, sin(a) * 20.0), Color(1.0, 0.88, 0.65), 1.6, 20.0, g)
	# The suspended bridge: steel, lit from below, visible from the
	# spiral well before the split.
	var bc: Curve3D = bridge.path.curve
	_light("BridgeGlow", _frame_on(bc, bridge.len * 0.5)[0] + Vector3(0, -3, 0), Color(0.6, 0.85, 1.0), 2.4, 18.0, g)
	for i in 6:
		var p: Vector3 = _frame_on(bc, bridge.len * (i + 0.5) / 6.0)[0]
		_own(_mi("BridgeCable", _box(Vector3(0.08, h - p.y, 0.08)), _mat(Color(0.2, 0.2, 0.22), 0.4, 0.6), Transform3D(Basis.IDENTITY, Vector3(p.x, (p.y + h) * 0.5, p.z))), g)
	_label("← BRIDGE", _frame(_nd("split", -14.0))[0] + Vector3(0, 3.2, 0), -(_frame(_nd("split", -14.0))[1] as Vector3), 50, Color(0.6, 0.9, 1.0), g)


func _rooftop() -> void:
	var g := _group("Rooftop")
	var metal := _mat(Color(0.65, 0.67, 0.7), 0.4, 0.6)
	var k := 0
	for i in 20:
		var p := Vector3(rng.randf_range(PODIUM.position.x + 4.0, PODIUM.end.x - 4.0), TOP_Y, rng.randf_range(PODIUM.position.y + 4.0, PODIUM.end.y - 4.0))
		if _clear3(p + Vector3(0, 0.5, 0)) < 3.0 or (p.z < -378.0 and (p.x < 32.0 or p.x > 38.0)):
			continue
		var sz := Vector3(rng.randf_range(3, 6), rng.randf_range(1.5, 3.0), rng.randf_range(3, 6))
		_solid_box("HVAC%d" % k, sz, Transform3D(Basis.IDENTITY, p + Vector3(0, sz.y * 0.5, 0)), metal, g)
		k += 1
	for i in 4:
		var dp := Vector3(-20.0 + i * 25.0, TOP_Y, -346.0)
		if _clear3(dp + Vector3(0, 0.5, 0)) > 3.0:
			_own(_mi("Dish%d" % i, _cyl(2.0, 0.3, 0.6, 14), _mat(Color(0.9, 0.9, 0.9), 0.4, 0.3), Transform3D(Basis(Vector3.RIGHT, -0.8), dp + Vector3(0, 2.5, 0))), g)
	_sfx_loop("RoofWind", "res://assets/sfx/wind_loop.wav", Vector3(50, TOP_Y + 2, -360), -2.0, 30.0, g)
	_edge_catch("RoofRampFallL", _nd("roof_ramp", 4.0), _nd("roof_ramp", 70.0), -1.0, g, 12.0, 5.0, 6.0)
	for i in 4:
		var d := lerpf(_nd("roof_ramp", 6.0), _nd("g_roof", -6.0), (i + 0.5) / 4.0)
		var p: Vector3 = _frame(d)[0]
		_own(_mi("RampPier", _box(Vector3(2.4, p.y - 1.0, 2.4)), _mat(Color(0.6, 0.6, 0.58)), Transform3D(Basis.IDENTITY, Vector3(p.x, (p.y - 1.0) * 0.5, p.z))), g)


# ---- Sector 6: the parking garage
func _garage() -> void:
	var g := _group("Garage")
	var conc := _mat(Color(0.62, 0.62, 0.6), 0.95)
	var r := GARAGE
	for y: float in LEVELS:
		for spec in [[Rect2(r.position.x, r.position.y, r.size.x, 16.0)], [Rect2(r.position.x, r.position.y + 16.0, r.size.x - 12.0, 60.0)], [Rect2(r.position.x, r.position.y + 76.0, r.size.x, r.size.y - 76.0)]]:
			var rr: Rect2 = spec[0]
			_solid_box("Deck", Vector3(rr.size.x, 1.0, rr.size.y), Transform3D(Basis.IDENTITY, Vector3(rr.get_center().x, y - 0.5, rr.get_center().y)), conc, g, "concrete")
	var k := 0
	for cx in range(int(r.position.x) + 6, int(r.end.x) - 4, 12):
		for cz in range(int(r.position.y) + 6, int(r.end.y) - 4, 12):
			if _road_clear(cx, cz) < 1.6 or (cx > r.end.x - 14.0 and cz > r.position.y + 14.0 and cz < r.position.y + 78.0):
				continue
			_solid_box("Column%d" % k, Vector3(1.4, LEVELS[-1] - 0.5, 1.4), Transform3D(Basis.IDENTITY, Vector3(cx, (LEVELS[-1] - 0.5) * 0.5, cz)), conc, g)
			k += 1
	# Parapets: open where the ramp comes onto the roof (north) and where
	# the way out leaves at the bottom (south).
	var x_in := 155.0
	var x_out := 147.0
	for y: float in [0.0] + LEVELS:
		var top := y == LEVELS[-1]
		var ground := y == 0.0
		var hgt := LEVELS[0] if ground else 1.2
		var cy := hgt * 0.5 if ground else y + 0.6
		if top:
			_solid_box("ParapetNa", Vector3(x_in - 6.5 - r.position.x, 1.2, 0.6), Transform3D(Basis.IDENTITY, Vector3((r.position.x + x_in - 6.5) * 0.5, cy, r.position.y)), conc, g)
			_solid_box("ParapetNb", Vector3(r.end.x - (x_in + 6.5), 1.2, 0.6), Transform3D(Basis.IDENTITY, Vector3((r.end.x + x_in + 6.5) * 0.5, cy, r.position.y)), conc, g)
		else:
			_solid_box("ParapetN", Vector3(r.size.x, hgt, 0.6), Transform3D(Basis.IDENTITY, Vector3(r.get_center().x, cy, r.position.y)), conc, g)
		if ground:
			_solid_box("ParapetSa", Vector3(x_out - 6.5 - r.position.x, hgt, 0.6), Transform3D(Basis.IDENTITY, Vector3((r.position.x + x_out - 6.5) * 0.5, cy, r.end.y)), conc, g)
			_solid_box("ParapetSb", Vector3(r.end.x - (x_out + 6.5), hgt, 0.6), Transform3D(Basis.IDENTITY, Vector3((r.end.x + x_out + 6.5) * 0.5, cy, r.end.y)), conc, g)
		else:
			_solid_box("ParapetS", Vector3(r.size.x, hgt, 0.6), Transform3D(Basis.IDENTITY, Vector3(r.get_center().x, cy, r.end.y)), conc, g)
		_solid_box("ParapetW", Vector3(0.6, hgt, r.size.y), Transform3D(Basis.IDENTITY, Vector3(r.position.x, cy, r.get_center().y)), conc, g)
		_solid_box("ParapetE", Vector3(0.6, hgt, r.size.y), Transform3D(Basis.IDENTITY, Vector3(r.end.x, cy, r.get_center().y)), conc, g)
	var n := 0
	for y: float in [0.0] + LEVELS:
		for i in 14:
			var p := Vector3(rng.randf_range(r.position.x + 4.0, r.end.x - 16.0), y, rng.randf_range(r.position.y + 18.0, r.end.y - 20.0))
			if _clear3(p + Vector3(0, 0.5, 0)) < 2.6:
				continue
			var b := _solid_box("Parked%d" % n, Vector3(2.2, 1.3, 4.6), Transform3D(Basis(Vector3.UP, PI * 0.5 * float(n % 2)), p + Vector3(0, 0.65, 0)), _mat(FUN[n % FUN.size()].darkened(0.3), 0.4, 0.4), g)
			b.add_child(_mi("Cabin", _box(Vector3(2.0, 0.9, 2.6)), _mat(Color(0.2, 0.25, 0.3), 0.1, 0.3), Transform3D(Basis.IDENTITY, Vector3(0, 1.0, 0.2))))
			_own_rec(b)
			n += 1
	for i in LEVELS.size():
		var y: float = ([0.0] + LEVELS)[i]
		for j in 4:
			_light("GarageLamp%d_%d" % [i, j], Vector3(r.position.x + 15.0 + j * 20.0, y + 3.4, r.get_center().y), Color(1.0, 0.78, 0.45), 1.0, 16.0, g)
	_audio_zone("GarageEcho", Vector3(r.get_center().x, 6, r.get_center().y), Vector3(r.size.x, 12, r.size.y), ["echo", "hush"], g)
	_sfx_loop("GarageHum", "res://assets/sfx/hum_loop.wav", Vector3(r.get_center().x, 2, r.get_center().y), -8.0, 16.0, g)
	_label("EXIT ▼", _frame(_nd("g_ground", -6.0))[0] + Vector3(0, 3.0, 0), -(_frame(_nd("g_ground", -6.0))[1] as Vector3), 60, Color(0.95, 0.85, 0.2), g)


func _white_fox() -> void:
	var g := _group("WhiteFox")
	# A white fox at the edge of the woods by the start and on the way
	# home. It just watches.
	for spec in [["start", 26.0, 8.5], ["reservation", 30.0, -8.5]]:
		var d := _nd(spec[0], float(spec[1]))
		var p := _xform_on(d, float(spec[2]), 0.0).origin
		p = _on_ground(p.x, p.z)
		var to_road: Vector3 = _frame(d)[0] - p
		var fox := Node3D.new()
		fox.name = "Fox"
		fox.set_script(load("res://scripts/dog_watch.gd"))
		fox.transform = Transform3D(Basis.looking_at(Vector3(to_road.x, 0, to_road.z).normalized(), Vector3.UP), p)
		var fur := _mat(Color(0.96, 0.96, 0.94), 0.8)
		fox.add_child(_mi("Body", _box(Vector3(0.6, 0.55, 1.4)), fur, Transform3D(Basis.IDENTITY, Vector3(0, 0.6, 0.2))))
		fox.add_child(_mi("Tail", _cyl(0.25, 1.2, 0.08, 6), fur, Transform3D(Basis(Vector3.RIGHT, 1.1), Vector3(0, 0.75, 1.3))))
		for lx in [-0.2, 0.2]:
			for lz in [-0.3, 0.6]:
				fox.add_child(_mi("Leg", _box(Vector3(0.14, 0.45, 0.14)), fur, Transform3D(Basis.IDENTITY, Vector3(lx, 0.22, lz))))
		var head := Node3D.new()
		head.name = "Head"
		head.position = Vector3(0, 0.95, -0.55)
		head.add_child(_mi("Skull", _box(Vector3(0.5, 0.4, 0.5)), fur))
		head.add_child(_mi("Snout", _box(Vector3(0.22, 0.2, 0.4)), fur, Transform3D(Basis.IDENTITY, Vector3(0, -0.06, -0.4))))
		head.add_child(_mi("Nose", _sphere(0.06, 6), _mat(Color(0.05, 0.05, 0.05)), Transform3D(Basis.IDENTITY, Vector3(0, -0.04, -0.62))))
		for ex in [-0.16, 0.16]:
			head.add_child(_mi("Ear", _cyl(0.1, 0.3, 0.0, 4), fur, Transform3D(Basis.IDENTITY, Vector3(ex, 0.32, 0.05))))
			head.add_child(_mi("Eye", _sphere(0.04, 6), _mat(Color(0.1, 0.1, 0.1)), Transform3D(Basis.IDENTITY, Vector3(ex * 0.8, 0.06, -0.26))))
		fox.add_child(head)
		_own(fox, g)
