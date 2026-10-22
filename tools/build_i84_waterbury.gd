extends "res://tools/concept_kit.gd"
## Track: I-84 Waterbury (Waterbury, CT), from the Connecticut track bible
## part 2. The most demanding ground course: the elevated interstate with
## patterned traffic (trucks, cars, a bus, a car merging in, and the one
## old wagon that's always in the left lane) → the left lanes closed for
## the emergency, down Exit 21 → the tight downtown grid (city hall, the
## green, the theater) → the burning shopping mall (fire jets, sprinklers,
## a short hot route through a burning store) → up the parking garage's
## ramps to the roof → back onto I-84 and the finish.
## Concept pass (M7c, Oct 9; design/concepts/i84_waterbury.jpg): a golden
## late afternoon; downtown in brick and limestone with framed windows,
## cornices, rooftop planters and vents; glass office towers; the clock
## tower in brick with a copper top; the mall in cream stone under glass
## vaults; lamps along the interstate, chevrons on the exit ramp, street
## trees in planters.
## Run: godot --headless --path . --script res://tools/build_i84_waterbury.gd

const HW := 13.5                      # the elevated interstate
const CITY := Rect2(-300, 60, 560, 420)   # flat built-up ground
const MALL := [Vector3(-149, 6, 360.5), Vector3(166, 12, 143)]   # centre, size (x -232..-66, z 289..432)
const GARAGE := Rect2(-262, 180, 92, 97)   # x -262..-170, z 180..277
const LEVELS := [4.5, 9.0, 13.5]
var hot: Dictionary
var _bldgs: Array = []    # [xform, size, face normal, width axis] (concept pass)
var _city_mats: Array = []


func _configure() -> void:
	OUT = "res://scenes/tracks/i84_waterbury.tscn"
	TRACK_ID = "i84_waterbury"
	TRACK_NAME = "I-84 Waterbury"
	MUSIC = "i84"
	KILL_HEIGHT = -10.0
	GRID_X0 = -460.0
	GRID_Z0 = -120.0
	GRID_X1 = 460.0
	GRID_Z1 = 600.0
	TERRAIN_SURFACE = "asphalt"
	TERRAIN_PARAMS = {"volcano": Vector2(9999, 9999), "lake": Vector3(9999, 9999, 1),
		"gravel_zone": Vector4(CITY.position.x, CITY.position.y, CITY.end.x, CITY.end.y),
		"gravel": Color(0.27, 0.27, 0.28)}
	SKY = {"top": Color(0.32, 0.36, 0.45), "horizon": Color(0.72, 0.62, 0.52), "ground": Color(0.25, 0.24, 0.22), "saturation": 1.0}
	SUN = {"color": Color(1.0, 0.82, 0.62), "energy": 1.0, "rot": Vector3(-24, 235, 0)}
	LOOK = {"sky": "table_mountain_2_puresky", "warmth": 0.85, "sun_el": 17.0, "min_sun": 15.0, "saturation": 1.15, "haze": 0.0011, "nature": true, "kerbs": true}
	AMBIENT = 0.7
	FOG = {"color": Color(0.55, 0.5, 0.47), "density": 0.0012}
	CHECKPOINTS = ["start", "overpass", "exit", "grand", "green", "theater", "mall_doors", "concourse", "service", "level1", "roof"]
	PADS = [["start", 30.0, 8.0], ["hw1", 40.0, -8.0], ["mall_road", 0.0, 0.0], ["roof", 20.0, 0.0]]
	ITEM_ROWS = [[0, 1, 0.45], [3, 4, 0.5], [6, 7, 0.5], [9, 10, 0.5]]
	AMBIENCE_SPOTS = [["Downtown", Vector3(100, 0, 320)]]
	WIND_DB = -22.0
	ROAD_SIDE_COLOR = Color(0.5, 0.5, 0.5)


# ---------------------------------------------------------------- route
func _route() -> void:
	# The merge from the garage's on-ramp onto I-84.
	_pt(-200, HW, 158, 22, 0, "merge", 0, 0, 3)
	# Sector 1: the interstate. Wide, fast, traffic.
	_pt(-150, HW, 150, 32, 0, "start", 0, 0, 3)
	_pt(-60, HW, 148, 32, 0, "hw1", 0, 0, 3)
	_pt(20, HW, 150, 32, 0, "overpass", 0, 0, 3)
	_pt(100, HW, 150, 32, 0, "hw2", 0, 0, 3)
	# Left lanes closed: everyone off at Exit 21.
	_pt(140, HW, 153, 26, 0, "gore", 0, 0, 3)
	_pt(170, HW - 1.0, 164, 16, 0, "exit", 0, 0, 3)
	_pt(195, 8.5, 184, 14, 0, "", 0, 0, 3)
	_pt(208, 3.6, 212, 14, 6, "", 0, 0, 3)
	_pt(211, 0, 238, 14, 6, "exit_bottom", 0, 1, 3)
	# Sector 2: downtown. Narrow, sharp, rough.
	_pt(211, 0, 256, 18, 6, "i0", 0, 1, 3)
	_pt(182, 0, 258, 12, 6, "grand", 0, 1, 3)
	_pt(142, 0, 257, 12, 6, "", 0, 1, 3)
	_pt(119, 0, 257, 18, 6, "i1", 0, 1, 3)
	_pt(118, 0, 285, 12, 6, "bank", 0, 1, 3)
	_pt(119, 0, 312, 12, 6, "", 0, 1, 3)
	_pt(120, 0, 337, 18, 6, "i2", 0, 1, 3)
	_pt(90, 0, 338, 12, 6, "green", 0, 1, 3)
	_pt(52, 0, 338, 12, 6, "", 0, 1, 3)
	_pt(24, 0, 338, 18, 6, "i3", 0, 1, 3)
	_pt(22, 0, 365, 12, 6, "theater", 0, 1, 3)
	_pt(21, 0, 390, 12, 6, "", 0, 1, 3)
	_pt(20, 0, 414, 18, 6, "i4", 0, 1, 3)
	# Sector 3: the mall approach, across its parking lot.
	_pt(-10, 0, 414, 14, 6, "mall_road", 0, 1, 3)
	_pt(-36, 0, 410, 24, 6, "mall_lot", 0, 1, 3)
	_pt(-56, 0, 402, 16, 6, "", 0, 1, 3)
	# Sector 4: the burning mall.
	_pt(-72, 0, 398, 13, 10, "mall_doors", 0, 1, 3)
	_pt(-96, 0, 398, 12, 10, "anchor", 0, 1, 3)
	_pt(-120, 0, 396, 12, 10, "", 0, 1, 3)
	_pt(-138, 0, 384, 14, 10, "concourse_in", 0, 1, 3)
	_pt(-142, 0, 358, 16, 10, "concourse", 0, 1, 2)
	_pt(-138, 0, 334, 14, 10, "fc_in", 0, 1, 2)
	_pt(-124, 0, 318, 12, 10, "", 0, 1, 3)
	_pt(-128, 0, 300, 12, 10, "food_court", 0, 1, 3)
	_pt(-148, 0, 293, 11, 10, "fc_out", 0, 1, 1)
	_pt(-172, 0, 297, 9, 13, "service", 0, 1, 1)
	_pt(-196, 0, 298, 9, 13, "", 0, 1, 3)
	_pt(-212, 0, 290, 10, 13, "mall_exit", 0, 1, 3)
	# Sector 5: the parking garage, three ramps up to the roof.
	_pt(-215, 0, 272, 11, 13, "garage", 0, 1, 3)
	_pt(-215, 0, 240, 11, 13, "", 0, 1, 3)
	_pt(-212, 0, 205, 11, 13, "", 0, 1, 3)
	_pt(-198, 0, 189, 11, 13, "", 0, 1, 3)
	var y := 0.02
	for i in 3:
		var top: float = LEVELS[i] + 0.02
		var nm: String = ["level1", "level2", "roof"][i]
		_pt(-180, y, 194, 10, 13, "ramp%d" % (i + 1), 0, 0, 3)
		_pt(-176, (y + top) * 0.5, 225, 10, 13, "", 0, 0, 3)
		_pt(-176, top, 252, 10, 13, "", 0, 0, 3)
		_pt(-182, top, 266, 10, 13, "", 0, 0, 3)
		_pt(-197, top, 266, 10, 13, "", 0, 0, 3)
		_pt(-205, top, 252, 10, 13, nm, 0, 0, 3)
		_pt(-206, top, 222, 10, 13, "", 0, 0, 3)
		if i < 2:
			_pt(-204, top, 202, 10, 13, "", 0, 0, 3)
			_pt(-195, top, 189, 10, 13, "", 0, 0, 3)
		y = top
	# The rooftop points straight at the highway: off the edge, on-ramp.
	_pt(-207, HW + 0.02, 196, 11, 13, "roof_edge", 0, 0, 3)
	_pt(-208, HW, 178, 12, 0, "onramp", 0, 0, 3)
	_close()


func _side_roads() -> void:
	# The short hot route: straight through the burning shoe store.
	var c: Array = []
	var a := _frame(_nd("fc_in", 4.0))
	var b := _frame(_nd("service", 6.0))
	_sp(c, (a[0] as Vector3).x, 0, (a[0] as Vector3).z, 9, 10, "hot_a", 0, 1, 0)
	_sp(c, -146, 0, 324, 8, 10, "hot_mid", 0, 1, 3)
	_sp(c, -156, 0, 309, 8, 10, "", 0, 1, 0)
	_sp(c, -163, 0, 300, 8, 10, "", 0, 1, 0)
	_sp(c, (b[0] as Vector3).x, 0, (b[0] as Vector3).z, 9, 13, "hot_b", 0, 1, 0)
	hot = _side_road("HotRoute", c)


# ---------------------------------------------------------------- ground
func _rect_dist(x: float, z: float, r: Rect2) -> float:
	var dx := maxf(maxf(r.position.x - x, x - r.end.x), 0.0)
	var dz := maxf(maxf(r.position.y - z, z - r.end.y), 0.0)
	return Vector2(dx, dz).length()

func _base_height(x: float, z: float) -> float:
	return 2.0 + _noise(x * 0.6, z * 0.6) * 10.0 * smoothstep(60.0, 300.0, _rect_dist(x, z, CITY))

func _ground_post(x: float, z: float, h: float, _dmin: float, _nearest: Dictionary) -> float:
	var dev := _rect_dist(x, z, CITY)
	return lerpf(-0.2, maxf(h, 0.5), smoothstep(0.0, 50.0, dev))

func _edge_y(_x: float, _z: float) -> float:
	return 3.0


# ---------------------------------------------------------------- features
func _features() -> void:
	_root.set_meta("headlights", true)
	_interstate()
	_traffic()
	_downtown()
	_mall_outside()
	_mall_inside()
	_garage()
	_skyline()
	_concept()


func _concrete() -> StandardMaterial3D:
	return _mat(Color(0.6, 0.59, 0.56), 0.9)


# ---- Sector 1: the interstate
func _interstate() -> void:
	var g := _group("Interstate")
	var conc := _concrete()
	# Piers under every elevated stretch (not the garage), with cap beams.
	var d := 0.0
	var gar0 := _nd("garage")
	var gar1 := _nd("roof_edge")
	while d < road_len:
		var f := _frame(d)
		var p: Vector3 = f[0]
		if p.y > 3.0 and not (d > gar0 - 4.0 and d < gar1 + 6.0):
			var w := _width_at(d)
			var basis := Basis.looking_at(Vector3(f[1].x, 0, f[1].z).normalized(), Vector3.UP)
			_solid_box("Pier", Vector3(3.0, p.y - 1.0, 3.0), Transform3D(basis, Vector3(p.x, (p.y - 1.0) * 0.5, p.z)), conc, g)
			_own(_mi("Cap", _box(Vector3(w * 0.8, 1.4, 3.4)), conc, Transform3D(basis, Vector3(p.x, p.y - 1.7, p.z))), g)
		d += 22.0
	# Pushed over the rail up here: back to the checkpoint.
	var hc_end := _nd("exit")
	while (_frame(hc_end)[0] as Vector3).y > 7.5:
		hc_end += 2.0
	for side: float in [-1.0, 1.0]:
		_edge_catch("FallOff%s" % ("L" if side < 0 else "R"), _nd("start", 4.0), hc_end, side, g, 12.0, 5.0, 6.0)
	# Grey jersey walls just outside the rails, expansion joints, the
	# overpass, sign gantries.
	var hw0 := _nd("merge")
	var hw1 := _nd("exit_bottom")
	for side: float in [-1.0, 1.0]:
		_edge_walls("Jersey%s" % ("L" if side < 0 else "R"), hw0, hw1, side, 1.1, conc, g, 0.9, 0.7, 0.4)
	d = hw0 + 8.0
	while d < _nd("gore"):
		_own(_mi("Joint", _box(Vector3(_width_at(d), 0.03, 0.4)), _mat(Color(0.12, 0.12, 0.12), 0.5, 0.5), _xform_on(d, 0.0, 0.02)), g)
		d += 34.0
	var of := _frame(_nd("overpass"))
	var op: Vector3 = of[0]
	_solid_box("OverpassDeck", Vector3(16, 1.6, 70), Transform3D(Basis.IDENTITY, Vector3(op.x, HW + 9.5, op.z)), conc, g)
	for s: float in [-1.0, 1.0]:
		_solid_box("OverpassPier", Vector3(3, HW + 9.0, 3), Transform3D(Basis.IDENTITY, Vector3(op.x, (HW + 9.0) * 0.5, op.z + s * 23.0)), conc, g)
		_own(_mi("OverpassRail", _box(Vector3(0.5, 1.2, 70)), conc, Transform3D(Basis.IDENTITY, Vector3(op.x + s * 7.8, HW + 10.9, op.z))), g)
	var green := _mat(Color(0.05, 0.4, 0.2), 0.6)
	for spec in [["hw1", -20.0, "I-84 EAST · WATERBURY", "EXIT 21 · DOWNTOWN  1/2 MI"], ["hw2", -36.0, "LEFT LANES CLOSED", "EXIT 21 → ALL TRAFFIC"]]:
		var sd := _nd(spec[0], float(spec[1]))
		var sf := _frame(sd)
		var sw := _width_at(sd)
		var sb := Basis.looking_at(Vector3(sf[1].x, 0, sf[1].z).normalized(), Vector3.UP)
		var sp: Vector3 = sf[0]
		for s: float in [-1.0, 1.0]:
			_own(_mi("GantryPost", _box(Vector3(0.6, 9.0, 0.6)), _mat(Color(0.6, 0.6, 0.62), 0.4, 0.6), Transform3D(sb, sp + sb.x * s * (sw * 0.5 + 1.5) + Vector3(0, 4.5, 0))), g)
		_own(_mi("GantryBeam", _box(Vector3(sw + 3.0, 0.6, 0.6)), _mat(Color(0.6, 0.6, 0.62), 0.4, 0.6), Transform3D(sb, sp + Vector3(0, 9.0, 0))), g)
		for k in 2:
			var cp := sp + sb.x * (-sw * 0.25 + k * sw * 0.5) + Vector3(0, 7.4, 0)
			_own(_mi("SignPanel", _box(Vector3(sw * 0.45, 3.0, 0.2)), green, Transform3D(sb, cp)), g)
			_label(spec[2 + k], cp - sb.z * 0.2, -sb.z, 70, Color(1, 1, 1), g)
	# The closed left lanes: a cone taper, an arrow board, the through
	# lanes beyond the rail blocked by fire trucks.
	var t0 := _nd("hw2", -50.0)
	var t1 := _nd("gore", 4.0)
	d = t0
	var k2 := 0
	while d < t1:
		var k := (d - t0) / (t1 - t0)
		var lat := -_width_at(d) * 0.5 + 1.2 + k * 5.0
		_prop("cone", _xform_on(d, lat, 0.0).origin, Vector3(0.6, 1.0, 0.6), Color(1.0, 0.45, 0.05), g)
		d += 5.0
		k2 += 1
	var ab := _xform_on(_nd("hw2", -60.0), -_width_at(_nd("hw2", -60.0)) * 0.5 + 2.0, 0.0)
	_solid_box("ArrowBoard", Vector3(3.2, 2.0, 0.4), Transform3D(ab.basis, ab.origin + Vector3(0, 2.4, 0)), _mat(Color(0.1, 0.1, 0.1)), g)
	var arrow := _label("→ → →", ab.origin + Vector3(0, 2.4, 0) - ab.basis.z * 0.3, -ab.basis.z, 70, Color(1.0, 0.7, 0.1), g)
	_flicker(arrow, 1, 0.5, 7)
	var thru := _mat(Color(0.1, 0.1, 0.11), 0.9)
	_own(_mi("ThroughLanes", _box(Vector3(330, 1.0, 16)), thru, Transform3D(Basis.IDENTITY, Vector3(255, HW - 0.65, 134))), g)
	for x in range(110, 420, 22):
		_own(_mi("ThroughPier", _box(Vector3(3, HW - 1.0, 3)), conc, Transform3D(Basis.IDENTITY, Vector3(x, (HW - 1.0) * 0.5, 134))), g)
	for k in 3:
		_fire_truck(Vector3(200.0 + k * 3.0, HW - 0.15, 128.0 + k * 6.0), PI * 0.5 + 0.3 * k, g, k)
	# The decor lanes the traffic comes in on, west of the merge.
	_own(_mi("WestLanes", _box(Vector3(260, 1.0, 22)), thru, Transform3D(Basis.IDENTITY, Vector3(-330, HW - 0.65, 147))), g)
	for x in range(-450, -200, 22):
		_own(_mi("WestPier", _box(Vector3(3, HW - 1.0, 3)), conc, Transform3D(Basis.IDENTITY, Vector3(x, (HW - 1.0) * 0.5, 147))), g)
	# The Mixmaster: elevated ramps stacked over and under the highway.
	for spec in [[Vector3(-60, HW + 11.0, 150), 0.9, 300.0], [Vector3(60, HW - 6.5, 150), -0.7, 260.0]]:
		var c: Vector3 = spec[0]
		_own(_mi("Mixmaster", _box(Vector3(14, 1.4, float(spec[2]))), conc, Transform3D(Basis(Vector3.UP, float(spec[1])), c)), g)
		for k in 6:
			var pp := c + Vector3(0, 0, -float(spec[2]) * 0.4 + k * float(spec[2]) * 0.16).rotated(Vector3.UP, float(spec[1]))
			if _road_clear(pp.x, pp.z) > 3.0:
				_own(_mi("MixPier", _box(Vector3(2.6, pp.y, 2.6)), conc, Transform3D(Basis.IDENTITY, Vector3(pp.x, pp.y * 0.5 - 0.7, pp.z))), g)
	# Start banner on the highway.
	var sf2 := _frame(_nd("start"))
	_label("I-84 · WATERBURY", (sf2[0] as Vector3) + Vector3(0, 8, 0), -(sf2[1] as Vector3), 110, Color(1, 0.85, 0.3), g)
	_own(_mi("StartGantry", _box(Vector3(36, 1.6, 0.4)), _mat(Color(0.12, 0.12, 0.15)), Transform3D(Basis.looking_at(sf2[1], Vector3.UP), (sf2[0] as Vector3) + Vector3(0, 8, 0) + (sf2[1] as Vector3) * 0.3)), g)
	_sfx_loop("Roar", "res://assets/sfx/highway_loop.wav", Vector3(-40, HW + 2, 150), -2.0, 40.0, g)
	_sfx_loop("Roar2", "res://assets/sfx/highway_loop.wav", Vector3(100, HW + 2, 150), -2.0, 40.0, g)


func _flicker(n: Node3D, from_lap: int, amount: float, seed_i: int) -> void:
	var holder := Node3D.new()
	holder.name = "Flicker%d" % seed_i
	holder.set_script(load("res://scripts/lap_glow.gd"))
	holder.set("from_lap", from_lap)
	holder.set("flicker", amount)
	holder.set("seed_val", seed_i)
	var parent := n.get_parent()
	parent.remove_child(n)
	n.owner = null
	holder.add_child(n)
	_own(holder, parent)


func _fire_truck(p: Vector3, yaw: float, parent: Node, i: int) -> void:
	var b := Basis(Vector3.UP, yaw)
	_solid_box("FireTruck%d" % i, Vector3(3.0, 3.4, 11.0), Transform3D(b, p + Vector3(0, 1.7, 0)), _mat(Color(0.8, 0.08, 0.06), 0.4, 0.3), parent)
	_own(_mi("Ladder%d" % i, _box(Vector3(1.2, 0.4, 9.0)), _mat(Color(0.85, 0.85, 0.85), 0.3, 0.7), Transform3D(b, p + Vector3(0, 3.7, 0))), parent)
	for s: float in [-1.0, 1.0]:
		var holder := Node3D.new()
		holder.name = "Beacon%d" % i
		holder.set_script(load("res://scripts/lap_glow.gd"))
		holder.set("flicker", 0.8)
		holder.set("seed_val", i * 3 + int(s))
		holder.transform = Transform3D(b, p + b * Vector3(s * 1.0, 3.6, -5.0))
		holder.add_child(_mi("Lamp", _box(Vector3(0.6, 0.4, 0.4)), _mat(Color(1.0, 0.1, 0.1) if s < 0 else Color(0.2, 0.4, 1.0), 0.3, 0.0, 6.0)))
		_own(holder, parent)


# ---- traffic
func _traffic() -> void:
	var g := _group("Traffic")
	# Path A: in from the west lanes, along I-84, down Exit 21, then left
	# (away from the race) onto a side street, where it's out of sight.
	var a := [Vector3(-440, HW, 147), Vector3(-330, HW, 148), Vector3(-240, HW, 152)]
	var d := _nd("merge", 6.0)
	while d < _nd("exit_bottom"):
		a.append(_frame(d)[0])
		d += 6.0
	a.append_array([Vector3(213, 0, 252), Vector3(232, 0, 262), Vector3(270, 0, 266), Vector3(340, 0, 266)])
	var pa := _traffic_path("TrafficPathA", a, g)
	# Path B: the merging on-ramp from the Mixmaster, into the left lane.
	var b := [Vector3(-160, HW + 9.0, 70), Vector3(-110, HW + 5.0, 105), Vector3(-75, HW + 1.0, 132), Vector3(-45, HW, 138)]
	d = _nd("hw1", 18.0)
	while d < _nd("exit_bottom"):
		b.append(_frame(d)[0])
		d += 6.0
	b.append_array([Vector3(213, 0, 252), Vector3(232, 0, 262), Vector3(270, 0, 266), Vector3(340, 0, 266)])
	var pb := _traffic_path("TrafficPathB", b, g)
	# The on-ramp itself (scenery).
	for i in 3:
		var p0: Vector3 = b[i]
		var p1: Vector3 = b[i + 1]
		_own(_mi("OnRamp", _box(Vector3(10, 1.0, p0.distance_to(p1) + 1.0)), _mat(Color(0.12, 0.12, 0.13), 0.9), Transform3D(Basis.looking_at((p1 - p0).normalized(), Vector3.UP), (p0 + p1) * 0.5 + Vector3(0, -0.55, 0))), g)
	var la: float = pa.curve.get_baked_length()
	# [kind, speed, lane, fraction along]
	# [kind, speed, lane, distance along the path at the start]. Nobody
	# starts where the grid is (about 200-330 along).
	var fleet := [
		["truck", 15.0, 0.75, 20.0], ["car", 24.0, -0.3, 60.0], ["car", 27.0, 0.2, 100.0],
		["bus", 17.0, 0.35, 140.0], ["truck", 14.0, -0.15, 180.0], ["car", 25.0, 0.65, 350.0],
		["wagon", 10.0, -0.8, 410.0], ["car", 26.0, -0.55, 470.0], ["truck", 16.0, 0.5, 530.0],
		["car", 23.0, 0.0, 600.0],
	]
	var i := 0
	for v in fleet:
		_vehicle(v[0], pa, float(v[1]), float(v[2]), minf(float(v[3]), la - 5.0), g, i)
		i += 1
	var lb: float = pb.curve.get_baked_length()
	for v in [["car", 22.0, -0.6, 0.1], ["car", 24.0, -0.4, 0.55]]:
		var n := _vehicle(v[0], pb, float(v[1]), float(v[2]), float(v[3]) * lb, g, i)
		n.set("merge_from", -1.6)
		n.set("merge_len", 140.0)
		i += 1


func _traffic_path(node_name: String, pts: Array, parent: Node) -> Path3D:
	var p := Path3D.new()
	p.name = node_name
	p.curve = _curve(pts)
	_own(p, parent)
	return p


func _vehicle(kind: String, path: Path3D, speed: float, lane: float, at: float, parent: Node, i: int) -> Node:
	var size: Vector3 = {"truck": Vector3(3.2, 4.2, 13.0), "bus": Vector3(3.2, 3.8, 14.0), "car": Vector3(2.3, 1.7, 4.8), "wagon": Vector3(2.4, 1.9, 5.6)}[kind]
	var v := AnimatableBody3D.new()
	v.name = "%s%d" % [kind.capitalize(), i]
	v.set_script(load("res://scripts/traffic.gd"))
	v.set("size", size)
	v.set("speed", speed)
	v.set("lane", lane)
	v.set("start_at", at)
	var body_col: Color = FUN[i % FUN.size()].darkened(0.2)
	# The look (Oct 13): TrafficLook dresses it when it loads (the Nolen_
	# cars, our box truck and school bus) and fits the collider. One of the
	# cars is a police cruiser; the old wagon has its mattress, hazards and
	# sticker.
	var look := {"bus": "bus_school"}.get(kind, kind) as String
	if kind == "car" and i == 7:
		look = "police"
	v.set("kind", look)
	v.set("look_index", i)
	match kind:
		"bus":
			v.set("paint", Color(0, 0, 0, 0))
		"wagon":
			v.set("paint", Color(0.55, 0.42, 0.28))
			v.set("sticker", "45 MPH IS PLENTY")
		_:
			v.set("paint", body_col)
	_own(v, parent)
	v.set("path", v.get_path_to(path))
	v.set("route", v.get_path_to(main_path))
	return v


# ---- Sector 2: downtown
func _downtown() -> void:
	var g := _group("Downtown")
	var paint := _mat(Color(0.92, 0.92, 0.88), 0.8)
	# Buildings line the streets behind the sidewalks.
	var d := _nd("i0", 10.0)
	var n := 0
	var cols := [Color(0.55, 0.32, 0.25), Color(0.62, 0.58, 0.5), Color(0.45, 0.42, 0.4), Color(0.7, 0.65, 0.55), Color(0.5, 0.38, 0.3)]
	var slot := 0
	var skip := {-1.0: false, 1.0: false}   # (a big building takes the next slot too)
	while d < _nd("mall_road"):
		for side: float in [-1.0, 1.0]:
			var f := _frame(d)
			var w := _width_at(d)
			var fwd := Vector3(f[1].x, 0, f[1].z).normalized()
			var basis := Basis.looking_at(fwd, Vector3.UP)
			# (The random draws stay, in order, so the rest of the track
			# comes out as before.)
			var _depth := rng.randf_range(14.0, 22.0)
			var _bw := rng.randf_range(11.0, 15.0)
			var _h := rng.randf_range(10.0, 34.0)
			slot += 1
			if skip[side]:
				skip[side] = false
			else:
				# Oct 22 (Rauel): Quaternius' Downtown City buildings (CC0) along
				# the downtown streets, their fronts to the street.
				var kb := _city_basis(f[2] as Vector3, side)
				# (Neighbours mustn't poke into each other (Rauel, Oct 22: glitches
				# on the bends): too wide for the gap, the narrow one; still no
				# room, none.)
				var kit := _city_pick(slot)
				var kp := _city_origin(f, w, side, kit, kb)
				if _city_overlaps(kp, kb, kit):
					kit = _city_pick(0)
					kp = _city_origin(f, w, side, kit, kb)
				var ok := not _city_overlaps(kp, kb, kit)
				for c in _city_corners(kp, kb, kit):
					if _road_clear(c.x, c.z) < 4.0:
						ok = false
				var mid := kp + kb * (kit.aabb as AABB).get_center()
				if ok and _rect_dist(mid.x, mid.z, Rect2(40, 340, 76, 60)) > 2.0:
					_city_building("Bldg%d" % n, kit, kb, kp, n, g)
					_city_placed.append(_city_footprint(kp, kb, kit))
					if str(kit.name) == "Building_Large_2":
						skip[side] = true
					n += 1
			# Sidewalk strip (visual).
			var sw: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * side * (w * 0.5 + 2.5)
			_own(_mi("Sidewalk", _box(Vector3(4.0, 0.3, 14.5)), _mat(Color(0.62, 0.6, 0.57), 0.9), Transform3D(basis, Vector3(sw.x, 0.0, sw.z))), g)
		d += 14.0
	# Crosswalks at the intersections, potholes, utility covers, a bus lane.
	for nm in ["i0", "i1", "i2", "i3", "i4"]:
		for off: float in [-11.0, 11.0]:
			var cd := _nd(nm, off)
			var cf := _frame(cd)
			for k in 7:
				var lat := -_width_at(cd) * 0.5 + 1.2 + k * (_width_at(cd) - 2.4) / 6.0
				_own(_mi("Zebra", _box(Vector3(0.9, 0.03, 3.0)), paint, Transform3D(Basis.looking_at(cf[1], Vector3.UP), (cf[0] as Vector3) + (cf[2] as Vector3) * lat + Vector3(0, 0.02, 0))), g)
	var holes := [["grand", 10.0, 2.5], ["bank", 6.0, -2.0], ["green", 14.0, 2.8], ["theater", 8.0, -2.5], ["theater", 22.0, 2.0]]
	for h in holes:
		_pothole(_xform_on(_nd(h[0], float(h[1])), float(h[2]), 0.02).origin, 1.4, false, g)
	for h in [["grand", 24.0, -3.0], ["bank", 18.0, 2.5], ["green", 30.0, -1.5]]:
		_own(_mi("Manhole", _cyl(0.9, 0.04, -1.0, 14), _mat(Color(0.18, 0.17, 0.16), 0.5, 0.6), _xform_on(_nd(h[0], float(h[1])), float(h[2]), 0.03)), g)
	var bl0 := _nd("grand", -6.0)
	while bl0 < _nd("i1", -10.0):
		_own(_mi("BusLane", _box(Vector3(3.0, 0.02, 3.2)), _mat(Color(0.55, 0.2, 0.18), 0.9), _xform_on(bl0, _width_at(bl0) * 0.5 - 1.8, 0.02)), g)
		bl0 += 3.0
	var bus := _label("BUS", _xform_on(_nd("grand", 12.0), _width_at(_nd("grand")) * 0.5 - 1.8, 0.05).origin, Vector3(0, 0, 1), 120, Color(0.95, 0.95, 0.9), g)
	bus.transform = Transform3D(Basis.looking_at(Vector3.DOWN, (_frame(_nd("grand", 12.0))[1] as Vector3)), bus.transform.origin)
	# Landmarks: city hall, the bank, the green, the theater, the museum,
	# the old brass mill, Union Station's clock tower by the highway.
	var ch := Vector3(150, 0, 290)
	_solid_box("CityHall", Vector3(30, 16, 22), Transform3D(Basis.IDENTITY, ch + Vector3(0, 8, 0)), _city_mat(1), g)
	for k in 6:
		_own(_mi("CHColumn", _cyl(0.7, 12.0), _mat(Color(0.95, 0.93, 0.88)), Transform3D(Basis.IDENTITY, ch + Vector3(-14.5, 6, -9.0 + k * 3.6))), g)
	_label("CITY HALL", ch + Vector3(-15.2, 14, 0), Vector3(-1, 0, 0), 100, Color(0.3, 0.25, 0.2), g)
	# The green: grass, trees, a fountain and a monument.
	var gr := Rect2(42, 345, 72, 52)
	_own(_mi("Green", _box(Vector3(gr.size.x, 0.3, gr.size.y)), _mat(Color(0.3, 0.48, 0.22), 1.0), Transform3D(Basis.IDENTITY, Vector3(gr.get_center().x, 0.0, gr.get_center().y))), g)
	_solid_cyl("Monument", 1.6, 16.0, Vector3(78, 8, 372), _mat(Color(0.8, 0.78, 0.74)), g)
	_solid_cyl("Fountain", 4.0, 1.0, Vector3(60, 0.5, 382), _mat(Color(0.75, 0.73, 0.7)), g)
	_trees(16, gr.position.x, gr.position.y, gr.end.x, gr.end.y, func(_x, _z, _gy): return true, g, Color(0.2, 0.4, 0.15), Color(0.3, 0.5, 0.18), 3.0, Vector2(8.0, 12.0))
	_label("THE GREEN", Vector3(78, 3, 349), Vector3(0, 0, -1), 60, Color(1, 1, 1), g)
	var th: Vector3 = _xform_on(_nd("theater", 10.0), _width_at(_nd("theater")) * 0.5 + 6.0, 0.0).origin
	_own(_mi("Marquee", _box(Vector3(1.6, 3.0, 16)), _mat(Color(0.12, 0.1, 0.1)), Transform3D(Basis.IDENTITY, th + Vector3(-1.0, 6.0, 0))), g)
	var mq := _label("PALACE · TONIGHT: EVACUATION DRILL", th + Vector3(-1.9, 6.0, 0), Vector3(-1, 0, 0), 55, Color(1.0, 0.85, 0.4), g)
	_flicker(mq, 2, 0.3, 21)
	for k in 10:
		_own(_mi("Bulb", _sphere(0.2, 6), _mat(Color(1.0, 0.9, 0.5), 0.3, 0.0, 4.0), Transform3D(Basis.IDENTITY, th + Vector3(-1.9, 7.6, -7.0 + k * 1.55))), g)
	var mu := Vector3(-30, 0, 360)
	_solid_box("Museum", Vector3(30, 12, 26), Transform3D(Basis.IDENTITY, mu + Vector3(0, 6, 0)), _mat(Color(0.75, 0.72, 0.68)), g)
	_label("MUSEUM", mu + Vector3(15.2, 9, 0), Vector3(1, 0, 0), 90, Color(0.2, 0.2, 0.22), g)
	var mill := Vector3(250, 0, 320)
	_solid_box("BrassMill", Vector3(36, 14, 60), Transform3D(Basis.IDENTITY, mill + Vector3(0, 7, 0)), _city_mat(0), g)
	_solid_cyl("MillStack", 2.4, 40.0, mill + Vector3(10, 20, -20), _mat(Color(0.45, 0.24, 0.18), 0.95), g, 1.8)
	_label("SCOVILL BRASS", mill + Vector3(-18.2, 11, 0), Vector3(-1, 0, 0), 90, Color(0.9, 0.85, 0.7), g)
	var tw := Vector3(160, 0, 200)
	_solid_box("ClockTower", Vector3(8, 70, 8), Transform3D(Basis.IDENTITY, tw + Vector3(0, 35, 0)), _city_mat(0), g)
	_own(_mi("TowerTop", _box(Vector3(10, 8, 10)), _city_mat(1), Transform3D(Basis.IDENTITY, tw + Vector3(0, 74, 0))), g)
	for f in [Vector3(0, 0, 1), Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(-1, 0, 0)]:
		_own(_mi("Clock", _cyl(3.0, 0.3, -1.0, 20), _mat(Color(0.95, 0.93, 0.85), 0.5, 0.0, 0.4), Transform3D(Basis.looking_at(f, Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5), tw + Vector3(0, 66, 0) + f * 4.1)), g)
	_own(_mi("Spire", _cyl(5.0, 10.0, 0.0, 4), _mat(Color(0.36, 0.6, 0.5), 0.5, 0.3), Transform3D(Basis(Vector3.UP, PI * 0.25), tw + Vector3(0, 83, 0))), g)   # (copper green)
	_sfx_loop("Siren", "res://assets/sfx/siren_loop.wav", Vector3(60, 10, 330), -10.0, 50.0, g)


## The downtown buildings (Oct 22): Quaternius' Downtown City Megakit (CC0,
## assets/models/city_kit/, made ready by tools/city_kit/make_city_kit.gd).
## Built in metres like this track. Each one's front (+Z, with the door) faces
## the street; up close it's the kit model, from CITY_NEAR on a plain box of
## the same size (also its collision), so the detail only costs nearby.
const CITY_NEAR := 170.0
const CITY_KIT := ["Building_Small_1", "Building_Medium_2_001", "Building_Small_1", "Building_Large_2", "Building_Medium_2_001", "Building_Small_1", "Building_Medium_2_001"]
var _city_cache := {}
var _city_placed: Array = []   # the footprints so far (PackedVector2Array)


## A building for the slot: {name, mesh, aabb}. (Not from rng, so the
## track's other random choices stay as they were.)
func _city_pick(slot: int) -> Dictionary:
	var nm: String = CITY_KIT[(slot * 5 + slot / 3) % CITY_KIT.size()]
	if not _city_cache.has(nm):
		var m := load("res://assets/models/city_kit/%s.res" % nm) as Mesh
		_city_cache[nm] = {"name": nm, "mesh": m, "aabb": m.get_aabb()}
	return _city_cache[nm]


## The kit's front is its +Z side: +Z to the street, X along it.
func _city_basis(lat: Vector3, side: float) -> Basis:
	var z := -Vector3(lat.x, 0, lat.z).normalized() * side
	return Basis(Vector3.UP.cross(z).normalized(), Vector3.UP, z)


## Where the model's origin goes: its front 5 m back from the road's edge
## (where the old boxes stood), centred on the slot.
func _city_origin(f: Array, w: float, side: float, kit: Dictionary, kb: Basis) -> Vector3:
	var a: AABB = kit.aabb
	var c: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * side * (w * 0.5 + 5.0)
	c.y = 0.0
	return c - kb.z * a.end.z - kb.x * (a.position.x + a.size.x * 0.5)


## The footprint seen from above, 0.3 m in from the walls (so buildings
## that just touch still count as clear).
func _city_footprint(o: Vector3, kb: Basis, kit: Dictionary) -> PackedVector2Array:
	var a: AABB = kit.aabb
	var out := PackedVector2Array()
	for c: Vector2 in [Vector2(a.position.x + 0.3, a.position.z + 0.3), Vector2(a.end.x - 0.3, a.position.z + 0.3), Vector2(a.end.x - 0.3, a.end.z - 0.3), Vector2(a.position.x + 0.3, a.end.z - 0.3)]:
		var w := o + kb * Vector3(c.x, 0, c.y)
		out.append(Vector2(w.x, w.z))
	return out


func _city_overlaps(o: Vector3, kb: Basis, kit: Dictionary) -> bool:
	var fp := _city_footprint(o, kb, kit)
	for p: PackedVector2Array in _city_placed:
		if not Geometry2D.intersect_polygons(fp, p).is_empty():
			return true
	return false


func _city_corners(o: Vector3, kb: Basis, kit: Dictionary) -> Array:
	var a: AABB = kit.aabb
	var out := []
	for x: float in [a.position.x, a.end.x]:
		for z: float in [a.position.z, a.end.z]:
			out.append(o + kb * Vector3(x, 0, z))
	return out


func _city_building(node_name: String, kit: Dictionary, kb: Basis, o: Vector3, i: int, parent: Node) -> void:
	var a: AABB = kit.aabb
	var size := Vector3(a.size.x, a.end.y, a.size.z)
	var mid := Vector3(a.get_center().x, a.end.y * 0.5, a.get_center().z)
	# The box: collision always, and what's drawn from CITY_NEAR on.
	var sb := _solid_box(node_name, size, Transform3D(kb, o + kb * mid), _city_mat(i), parent)
	var far := sb.get_node("Mesh") as GeometryInstance3D
	far.visibility_range_begin = CITY_NEAR
	far.visibility_range_begin_margin = 10.0
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The shadow: the same box, shadow only, at every distance (one draw per
	# shadow pass instead of the model's dozen parts).
	var sh := MeshInstance3D.new()
	sh.name = "Shadow"
	# (A little inside the walls and under the roof, so the building's own
	# faces don't fall in its shadow.)
	sh.mesh = _box(size - Vector3(1.2, 1.2, 1.2))
	sh.position = Vector3(0, -0.6, 0)
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_own(sh, sb)
	var mi := MeshInstance3D.new()
	mi.name = "Kit"
	mi.mesh = kit.mesh
	mi.transform = sb.transform.affine_inverse() * Transform3D(kb, o)
	mi.visibility_range_end = CITY_NEAR
	mi.visibility_range_end_margin = 10.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(mi, sb)


# ---- Sector 3: the mall approach
func _mall_outside() -> void:
	var g := _group("MallOutside")
	# Fire trucks, an ambulance, police: parked well off the line, lights
	# going. People behind barriers on the far side.
	var lot := _frame(_nd("mall_lot"))
	for k in 4:
		var p := _xform_on(_nd("mall_lot", -12.0 + k * 9.0), (-1.0 if k % 2 == 0 else 1.0) * (_width_at(_nd("mall_lot")) * 0.5 + 8.0), 0.0).origin
		_fire_truck(p, rng.randf_range(0, TAU), g, 10 + k)
	for k in 10:
		var pp := Vector3(-30.0 + k * 3.0, 0, 440.0)
		if _road_clear(pp.x, pp.z) > 6.0:
			_person(pp, g, k, 0.9)
	_solid_box("CrowdBarrier", Vector3(34, 1.1, 0.4), Transform3D(Basis.IDENTITY, Vector3(-16, 0.55, 437)), _mat(Color(0.9, 0.9, 0.2)), g)
	# The smoke column, visible from the highway; an orange glow.
	var mc: Vector3 = MALL[0]
	var smoke := CPUParticles3D.new()
	smoke.amount = 90
	smoke.lifetime = 14.0
	smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = 10.0
	smoke.direction = Vector3(0.15, 1, 0)
	smoke.spread = 12.0
	smoke.initial_velocity_min = 5.0
	smoke.initial_velocity_max = 8.0
	smoke.gravity = Vector3(0.4, 0.6, 0)
	smoke.scale_amount_min = 4.0
	smoke.scale_amount_max = 9.0
	var sm := SphereMesh.new()
	sm.radius = 2.0
	sm.height = 4.0
	sm.material = _mat(Color(0.15, 0.14, 0.14, 0.6), 1.0)
	smoke.mesh = sm
	_emitter("SmokeColumn", smoke, mc + Vector3(-10, 14, -20), g)
	_light("RoofGlow", mc + Vector3(-10, 16, -20), Color(1.0, 0.45, 0.1), 4.0, 50.0, g)
	_sfx_loop("SirensLot", "res://assets/sfx/siren_loop.wav", lot[0], -6.0, 30.0, g)
	_audio_zone("Approach", Vector3(-20, 5, 410), Vector3(60, 14, 50), ["hush"], g)


# ---- Sector 4: inside the mall
func _mall_inside() -> void:
	var g := _group("Mall")
	var wall := _city_mat(1)
	_hull("Shell", MALL, wall, g, [], 7.0, false)
	var inner := _mat(Color(0.75, 0.72, 0.66), 0.8)
	var d0 := _nd("mall_doors", -3.0)
	var d1 := _nd("mall_exit", 2.0)
	_ceiling("MallCeiling", d0, d1, 8.0, _mat(Color(0.55, 0.53, 0.5), 0.8), g, 6.0)
	# Storefronts along the corridors (solid), with the names lit, some
	# smashed, some burning.
	var shops := ["SHOE PALACE", "BOOKS & MORE", "TOY DEPOT", "CINNAMON TWIST", "RADIO HUT", "GAMEZONE", "JEANS CO.", "PRETZELS", "PERFUME", "PHONE FIX"]
	var d := d0 + 4.0
	var k := 0
	while d < d1 - 4.0:
		for side: float in [-1.0, 1.0]:
			var f := _frame(d)
			var w := _width_at(d)
			var fwd := Vector3(f[1].x, 0, f[1].z).normalized()
			var b := Basis.looking_at(fwd, Vector3.UP)
			var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * side * (w * 0.5 + 1.2)
			p.y = 0.0
			if _clear3(p + Vector3(0, 0.5, 0)) < 0.9 or (hot and _hot_clear(p) < 1.5):
				continue
			_solid_box("Shopfront%d" % k, Vector3(1.0, 7.5, 6.6), Transform3D(b, p + Vector3(0, 3.75, 0)), inner, g)
			var lit := k % 3 != 0
			var sign := _label(shops[k % shops.size()], p + Vector3(0, 6.2, 0) - (f[2] as Vector3) * side * 0.6, -(f[2] as Vector3) * side, 40, Color(1.0, 0.85, 0.6) if lit else Color(0.4, 0.38, 0.35), g)
			if lit and k % 4 == 1:
				_flicker(sign, 1, 0.4, 30 + k)
			_own(_mi("Glass%d" % k, _box(Vector3(0.1, 4.0, 5.6)), _mat(Color(0.6, 0.7, 0.75, 0.35), 0.05), Transform3D(b, p + Vector3(0, 2.2, 0) - (f[2] as Vector3) * side * 0.56)), g)
			k += 1
		d += 7.0
	# The food court island (between the main route and the hot route):
	# tables, a fountain, the fire is in there.
	for i in 8:
		var tp := Vector3(-138.0 + (i % 3) * 5.0, 0, 318.0 - (i / 3) * 6.0)
		if _road_clear(tp.x, tp.z) > 4.0:
			_solid_box("Table%d" % i, Vector3(2.4, 1.0, 2.4), Transform3D(Basis.IDENTITY, tp + Vector3(0, 0.5, 0)), _mat(Color(0.75, 0.3, 0.2)), g)
	# Fire on the main line: jets at the edges (go round them) ...
	for spec in [["concourse", -10.0, 1.0, 0.0], ["concourse", 12.0, -1.0, 0.5], ["anchor", 14.0, 1.0, 0.25]]:
		var fd := _nd(spec[0], float(spec[1]))
		var fp := _xform_on(fd, float(spec[2]) * (_width_at(fd) * 0.5 - 2.6), 0.02).origin
		_jet(fp, true, float(spec[3]), g)
	# ... and right across the hot route (wait for the gap, or don't).
	var hc: Curve3D = hot.path.curve
	var hl: float = hot.len
	for spec in [[0.35, 0.0], [0.62, 0.5]]:
		var hp: Vector3 = _frame_on(hc, hl * float(spec[0]))[0]
		_jet(hp, true, float(spec[1]), g, 3.4)
	# The burning store the hot route goes through: walls, rubble, boxes
	# to smash through.
	_hot_walls(g)
	for i in 4:
		var bp: Vector3 = _frame_on(hc, hl * (0.48 + i * 0.03))[0]
		var right: Vector3 = _frame_on(hc, hl * (0.48 + i * 0.03))[2]
		_prop("box", bp + right * (-2.0 + i * 1.3) + Vector3(0, 0.5, 0), Vector3(1.2, 1.0, 1.2), Color(0.55, 0.42, 0.25), g)
	_label("⚠ FIRE ⚠", (_frame_on(hc, 6.0)[0] as Vector3) + Vector3(0, 5.5, 0), -(_frame_on(hc, 6.0)[1] as Vector3), 50, Color(1.0, 0.5, 0.1), g)
	# Sprinklers in the anchor corridor; a wet floor.
	for i in 3:
		var sp := _xform_on(_nd("anchor", -8.0 + i * 12.0), 0.0, 7.6).origin
		var spray := CPUParticles3D.new()
		spray.amount = 40
		spray.lifetime = 0.8
		spray.direction = Vector3.DOWN
		spray.spread = 35.0
		spray.initial_velocity_min = 4.0
		spray.initial_velocity_max = 7.0
		spray.gravity = Vector3(0, -20, 0)
		var dm := SphereMesh.new()
		dm.radius = 0.05
		dm.height = 0.1
		dm.material = _mat(Color(0.7, 0.85, 1.0, 0.6), 0.1)
		spray.mesh = dm
		_emitter("Sprinkler%d" % i, spray, sp, g)
	_pothole(_xform_on(_nd("anchor", 4.0), 3.0, 0.02).origin, 2.2, true, g)
	_sfx_loop("Spray", "res://assets/sfx/spray_loop.wav", _xform_on(_nd("anchor"), 0.0, 6.0).origin, -6.0, 12.0, g)
	# Emergency lights: red strobes, more on lap 3; damage that grows.
	d = d0 + 6.0
	k = 0
	while d < d1:
		var lp := _xform_on(d, 0.0, 7.4).origin
		for lap in [1, 3]:
			var holder := Node3D.new()
			holder.name = "Strobe%d_%d" % [k, lap]
			holder.set_script(load("res://scripts/lap_glow.gd"))
			holder.set("from_lap", lap)
			holder.set("flicker", 0.6)
			holder.set("seed_val", k * 2 + lap)
			holder.position = lp + Vector3(0, 0, 2.0 * (lap - 2))
			var l := OmniLight3D.new()
			l.light_color = Color(1.0, 0.15, 0.1)
			l.light_energy = 2.2
			l.omni_range = 14.0
			holder.add_child(l)
			holder.add_child(_mi("Strobe", _box(Vector3(0.6, 0.3, 0.6)), _mat(Color(1.0, 0.1, 0.05), 0.3, 0.0, 5.0)))
			_own(holder, g)
		d += 14.0
		k += 1
	_lights_dim(d0, d1, g)
	k = 0
	for spec in [["concourse_in", 6.0, 1.0, 2], ["concourse", 0.0, -1.0, 2], ["fc_in", 6.0, 1.0, 3], ["food_court", -6.0, -1.0, 3], ["anchor", 0.0, -1.0, 2], ["service", 8.0, 1.0, 3]]:
		var cd := _nd(spec[0], float(spec[1]))
		var cp := _xform_on(cd, float(spec[2]) * (_width_at(cd) * 0.5 + 3.0), 0.0)
		var holder := Node3D.new()
		holder.name = "Collapse%d" % k
		holder.set_script(load("res://scripts/lap_glow.gd"))
		holder.set("from_lap", int(spec[3]))
		holder.transform = cp
		holder.add_child(_mi("Slab", _box(Vector3(4.0, 0.4, 3.0)), _mat(Color(0.5, 0.48, 0.45)), Transform3D(Basis(Vector3.FORWARD, 0.4), Vector3(0, 0.8, 0))))
		holder.add_child(_mi("Beam", _box(Vector3(0.4, 0.4, 5.0)), _mat(Color(0.3, 0.3, 0.32), 0.4, 0.6), Transform3D(Basis(Vector3.RIGHT, 0.5), Vector3(0.5, 1.5, 0))))
		_own(holder, g)
		k += 1
	# Haze up high (never over the road surface), alarms, fire roar.
	var haze := CPUParticles3D.new()
	haze.amount = 30
	haze.lifetime = 8.0
	haze.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	haze.emission_box_extents = Vector3(70, 0.5, 60)
	haze.direction = Vector3(1, 0, 0)
	haze.initial_velocity_min = 0.5
	haze.initial_velocity_max = 1.5
	haze.gravity = Vector3.ZERO
	haze.scale_amount_min = 4.0
	haze.scale_amount_max = 8.0
	var hm := SphereMesh.new()
	hm.radius = 1.0
	hm.height = 1.0
	hm.material = _mat(Color(0.25, 0.22, 0.2, 0.25), 1.0)
	haze.mesh = hm
	_emitter("Haze", haze, (MALL[0] as Vector3) + Vector3(0, 4.0, 0), g)
	_audio_zone("MallInside", MALL[0], MALL[1], ["echo", "hush"], g)
	_sfx_loop("Alarm", "res://assets/sfx/alarm_loop.wav", _xform_on(_nd("concourse"), 0.0, 6.0).origin, -4.0, 22.0, g)
	_sfx_loop("Alarm2", "res://assets/sfx/alarm_loop.wav", _xform_on(_nd("anchor"), 0.0, 6.0).origin, -6.0, 18.0, g)
	_sfx_loop("FireRoar", "res://assets/sfx/fire_loop.wav", _frame_on(hc, hl * 0.5)[0], -2.0, 16.0, g)
	# Firefighters at the service door, behind a barrier, out of the way.
	for i in 3:
		var fp := _xform_on(_nd("service", 4.0 + i * 3.0), _width_at(_nd("service")) * 0.5 + 2.5, 0.0).origin
		if _clear3(fp + Vector3(0, 0.5, 0)) > 1.5:
			_person(fp, g, 2, 0.9)


func _lights_dim(d0: float, d1: float, parent: Node) -> void:
	var d := d0 + 10.0
	var k := 0
	while d < d1:
		_light("MallLamp%d" % k, _xform_on(d, 0.0, 7.0).origin, Color(1.0, 0.85, 0.65), 0.9, 14.0, parent)
		d += 18.0
		k += 1


func _hot_clear(p: Vector3) -> float:
	var best := 9999.0
	for s in hot.dense:
		var q: Vector3 = s.p
		best = minf(best, Vector2(q.x - p.x, q.z - p.z).length() - float(s.w) * 0.5)
	return best


func _hot_walls(parent: Node) -> void:
	var g := _group("HotStore", parent)
	var hc: Curve3D = hot.path.curve
	var hl: float = hot.len
	var char := _mat(Color(0.2, 0.17, 0.15), 0.95)
	var d := 6.0
	var k := 0
	while d < hl - 6.0:
		var f := _frame_on(hc, d)
		var fwd := Vector3(f[1].x, 0, f[1].z).normalized()
		for side: float in [-1.0, 1.0]:
			var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * side * (_width_at_hot(d) * 0.5 + 1.0)
			if _clear3(p + Vector3(0, 0.5, 0)) < 1.0:
				continue
			_solid_box("HotWall%d" % k, Vector3(1.0, 6.0, 3.2), Transform3D(Basis.looking_at(fwd, Vector3.UP), p + Vector3(0, 3.0, 0)), char, g)
			k += 1
		d += 3.0
	var hp: Vector3 = _frame_on(hc, hl * 0.5)[0]
	_light("HotGlow", hp + Vector3(0, 4.0, 0), Color(1.0, 0.45, 0.12), 3.0, 18.0, g)


func _width_at_hot(_d: float) -> float:
	return 8.0


func _jet(p: Vector3, blocking: bool, phase: float, parent: Node, r := 2.2) -> void:
	var j := Node3D.new()
	j.name = "FireJet"
	j.set_script(load("res://scripts/fire_jet.gd"))
	j.set("blocking", blocking)
	j.set("phase", phase)
	j.set("radius", r)
	j.set("period", 4.4 if blocking else 3.6)
	j.set("burn", 1.8 if blocking else 1.4)
	j.position = p
	_own(j, parent)


# ---- Sector 5: the parking garage
func _garage() -> void:
	var g := _group("Garage")
	var conc := _mat(Color(0.62, 0.62, 0.6), 0.95)
	var r := GARAGE
	# Floor slabs for each level: north strip, main deck, south strip (the
	# ramp bay on the east side stays open between them).
	for y: float in LEVELS:
		for spec in [[Rect2(r.position.x, r.position.y, r.size.x, 16.0)], [Rect2(r.position.x, r.position.y + 16.0, r.size.x - 12.0, 60.0)], [Rect2(r.position.x, r.position.y + 76.0, r.size.x, r.size.y - 76.0)]]:
			var rr: Rect2 = spec[0]
			_solid_box("Deck", Vector3(rr.size.x, 1.0, rr.size.y), Transform3D(Basis.IDENTITY, Vector3(rr.get_center().x, y - 0.5, rr.get_center().y)), conc, g, "concrete")
	# Columns through all levels, clear of every level's lanes.
	var k := 0
	for cx in range(int(r.position.x) + 6, int(r.end.x) - 4, 12):
		for cz in range(int(r.position.y) + 6, int(r.end.y) - 4, 12):
			if _road_clear(cx, cz) < 1.6 or (cx > r.end.x - 14.0 and cz > r.position.y + 14.0 and cz < r.position.y + 78.0):
				continue
			_solid_box("Column%d" % k, Vector3(1.4, LEVELS[2] - 0.5, 1.4), Transform3D(Basis.IDENTITY, Vector3(cx, (LEVELS[2] - 0.5) * 0.5, cz)), conc, g)
			k += 1
	# Low parapets round each level (open where the route leaves).
	for y: float in [0.0] + LEVELS:
		for spec in [["N", Vector3(r.get_center().x, y + 0.6, r.position.y), Vector3(r.size.x, 1.2, 0.6)], ["W", Vector3(r.position.x, y + 0.6, r.get_center().y), Vector3(0.6, 1.2, r.size.y)], ["E", Vector3(r.end.x, y + 0.6, r.get_center().y), Vector3(0.6, 1.2, r.size.y)], ["S", Vector3(r.get_center().x, y + 0.6, r.end.y), Vector3(r.size.x, 1.2, 0.6)]]:
			var c: Vector3 = spec[1]
			var sz: Vector3 = spec[2]
			if y == 0.0 and spec[0] == "S":
				# The way in from the mall.
				_solid_box("ParapetS0a", Vector3(r.end.x - (-209.0), 1.2, 0.6), Transform3D(Basis.IDENTITY, Vector3((r.end.x + -209.0) * 0.5, 0.6, r.end.y)), conc, g)
				_solid_box("ParapetS0b", Vector3(-221.0 - r.position.x, 1.2, 0.6), Transform3D(Basis.IDENTITY, Vector3((r.position.x + -221.0) * 0.5, 0.6, r.end.y)), conc, g)
				continue
			if y == LEVELS[2] and spec[0] == "N":
				_solid_box("ParapetRoofNa", Vector3(-213.5 - r.position.x, 1.2, 0.6), Transform3D(Basis.IDENTITY, Vector3((r.position.x + -213.5) * 0.5, y + 0.6, r.position.y)), conc, g)
				_solid_box("ParapetRoofNb", Vector3(r.end.x - (-200.5), 1.2, 0.6), Transform3D(Basis.IDENTITY, Vector3((r.end.x + -200.5) * 0.5, y + 0.6, r.position.y)), conc, g)
				continue
			if y == 0.0 and spec[0] != "S":
				sz.y = LEVELS[0]
				c.y = LEVELS[0] * 0.5
			_solid_box("Parapet" + spec[0], sz, Transform3D(Basis.IDENTITY, c), conc, g)
	# Parked and abandoned cars along the aisles: the Nolen_ traffic cars
	# (Oct 13; were boxes), solid.
	var n := 0
	var parked: Array = []
	for y: float in [0.0] + LEVELS:
		for i in 14:
			var p := Vector3(rng.randf_range(r.position.x + 4.0, r.end.x - 16.0), y, rng.randf_range(r.position.y + 18.0, r.end.y - 20.0))
			if _clear3(p + Vector3(0, 0.5, 0)) < 2.6 or _road_clear(p.x, p.z) < 2.6 and y > 0.0 and _clear3(p + Vector3(0, 0.5, 0)) < 2.6:
				continue
			if _clear3(p + Vector3(0, 0.5, 0)) < 2.6:
				continue
			var col: Color = FUN[n % FUN.size()].darkened(0.3)
			parked.append([Transform3D(Basis(Vector3.UP, PI * 0.5 * float(n % 2)), p), col, TrafficLook.CARS[n % TrafficLook.CARS.size()], 4.4])
			n += 1
	var placed := _parked_cars("Parked", parked, g)
	for pk in placed.size():
		if placed[pk][0] == null:
			continue
		var sb := StaticBody3D.new()
		sb.name = "Parked%d" % pk
		var t: Transform3D = placed[pk][0]
		var sz: Vector3 = placed[pk][1]
		sb.transform = t
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = sz
		cs.shape = bs
		cs.position.y = sz.y * 0.5
		sb.add_child(cs)
		_own(sb, g)
	# Sodium lights under each deck, level signs, drips and echo.
	for i in 3:
		var y: float = [0.0, LEVELS[0], LEVELS[1]][i]
		for j in 4:
			_light("GarageLamp%d_%d" % [i, j], Vector3(r.position.x + 15.0 + j * 20.0, y + 3.4, r.get_center().y), Color(1.0, 0.78, 0.45), 1.0, 16.0, g)
		_label("LEVEL %d" % (i + 1), Vector3(r.position.x + 0.5, y + 2.4, r.get_center().y), Vector3(1, 0, 0), 80, Color(0.95, 0.85, 0.2), g)
	_label("ROOF ▲ I-84", _frame(_nd("ramp3", -4.0))[0] + Vector3(0, 3.2, 0), -(_frame(_nd("ramp3", -4.0))[1] as Vector3), 50, Color(0.95, 0.85, 0.2), g)
	_audio_zone("GarageEcho", Vector3(r.get_center().x, 6, r.get_center().y), Vector3(r.size.x, 12, r.size.y), ["echo"], g)
	_sfx_loop("Drips", "res://assets/sfx/drips_loop.wav", Vector3(r.get_center().x, 2, r.get_center().y), -6.0, 14.0, g)
	_label("I-84 ▶", _frame(_nd("roof_edge", -6.0))[0] + Vector3(0, 4, 0), -(_frame(_nd("roof_edge", -6.0))[1] as Vector3), 90, Color(0.2, 0.9, 0.4), g)


# ---- the city beyond
func _skyline() -> void:
	var g := _group("Skyline")
	# Blocks of buildings out to the edges; hills beyond.
	for i in 70:
		var x := rng.randf_range(GRID_X0 + 40.0, GRID_X1 - 40.0)
		var z := rng.randf_range(GRID_Z0 + 40.0, GRID_Z1 - 40.0)
		if _road_clear(x, z) < 30.0 or _rect_dist(x, z, GARAGE) < 10.0 or _rect_dist(x, z, Rect2(-232, 289, 166, 143)) < 10.0:
			continue
		if absf(z - 150.0) < 40.0:
			continue
		var h := rng.randf_range(10.0, 45.0)
		var gy := _ground_at(x, z)
		var bsz := Vector3(rng.randf_range(16, 30), h, rng.randf_range(16, 30))
		var bxf := Transform3D(Basis.IDENTITY, Vector3(x, gy + h * 0.5, z))
		_own(_mi("Block%d" % i, _box(bsz), _city_mat(i), bxf), g)
		# (Windows on the two faces most seen: the concept pass.)
		_bldgs.append([bxf, bsz, Vector3(0, 0, -1), Vector3(1, 0, 0)])
		_bldgs.append([bxf, bsz, Vector3(1, 0, 0), Vector3(0, 0, 1)])
	_trees(300, GRID_X0, GRID_Z0, GRID_X1, GRID_Z1, func(x, z, _gy): return _rect_dist(x, z, CITY) > 10.0, g, Color(0.22, 0.32, 0.15), Color(0.32, 0.42, 0.2), 10.0)


# ---------------------------------------------------------------- concept
## Red and dark brick, limestone, grey stone (stone_blocks).
func _city_mat(i: int) -> Material:
	if _city_mats.is_empty():
		_city_mats = [
			_blocks(Color(0.62, 0.3, 0.22), Color(0.55, 0.26, 0.2), Color(0.78, 0.74, 0.68), Vector2(1.1, 0.48), 0.05),
			_blocks(Color(0.88, 0.82, 0.7), Color(0.82, 0.76, 0.64), Color(0.64, 0.58, 0.5), Vector2(1.6, 0.8), 0.04),
			_blocks(Color(0.5, 0.25, 0.2), Color(0.44, 0.22, 0.18), Color(0.7, 0.66, 0.6), Vector2(1.1, 0.48), 0.05),
			_blocks(Color(0.72, 0.7, 0.66), Color(0.66, 0.64, 0.6), Color(0.52, 0.5, 0.47), Vector2(1.8, 0.9), 0.04),
			_blocks(Color(0.7, 0.42, 0.3), Color(0.64, 0.38, 0.27), Color(0.8, 0.76, 0.7), Vector2(1.1, 0.48), 0.05),
		]
	return _city_mats[i % _city_mats.size()]


func _concept() -> void:
	var g := _group("Concept")
	var glass := _mat(Color(0.2, 0.27, 0.36), 0.12, 0.45)
	var trim := _mat(Color(0.93, 0.9, 0.84), 0.6)
	for i in _bldgs.size():
		var b: Array = _bldgs[i]
		_dress(b[0], b[1], b[2], b[3], i, glass, trim)
	_glass_towers(g)
	_mall_vaults()
	_highway_lamps(g)
	_ramp_chevrons()
	_street_trees()
	_flush_parts(g)


## Framed windows on one face of a building, a cornice, a rooftop planter
## or vents.
func _dress(bx: Transform3D, size: Vector3, n: Vector3, wa: Vector3, i: int, glass: Material, trim: Material) -> void:
	var b := bx.basis
	# The face's half-depth (along n) and width (along wa) in the box's frame.
	var local_n := (b.inverse() * n).abs()
	var local_w := (b.inverse() * wa).abs()
	var half_d := local_n.dot(size) * 0.5
	var width := local_w.dot(size)
	var front := bx.origin + n * half_d
	var base_y := bx.origin.y - size.y * 0.5
	var top_y := bx.origin.y + size.y * 0.5
	var fb := Basis(wa.normalized(), Vector3.UP, n.normalized())   # +Z out of the face
	var cols := maxi(2, int(width / 3.4))
	var floors := int((size.y - 5.0) / 4.0)
	for fl in floors:
		var y := base_y + 5.5 + fl * 4.0
		if y > top_y - 2.0:
			break
		for c in cols:
			var x := -width * 0.5 + width * (c + 0.5) / cols
			var p := Vector3(front.x, y, front.z) + wa.normalized() * x
			_part(_box(Vector3(1.5, 2.2, 0.06)), glass, Transform3D(fb, p + n * 0.04))
			_part(_box(Vector3(1.9, 0.22, 0.3)), trim, Transform3D(fb, p + n * 0.12 - Vector3(0, 1.2, 0)))
			_part(_box(Vector3(1.9, 0.3, 0.2)), trim, Transform3D(fb, p + n * 0.1 + Vector3(0, 1.25, 0)))
	_part(_box(Vector3(width + 0.6, 0.7, 0.9)), trim, Transform3D(fb, Vector3(front.x, top_y - 0.3, front.z)))
	var roof := Vector3(bx.origin.x, top_y, bx.origin.z)
	if i % 3 == 0:
		_part(_box(Vector3(3.0, 0.8, 3.0)), _mat(Color(0.55, 0.5, 0.45), 0.8), Transform3D(Basis.IDENTITY, roof + Vector3(0, 0.4, 0)))
		_part(_sphere(1.8, 8), _mat(Color(0.28, 0.48, 0.18), 0.9), Transform3D(Basis.IDENTITY, roof + Vector3(0, 2.2, 0)))
	elif i % 3 == 1:
		_part(_box(Vector3(3.2, 1.8, 2.4)), _mat(Color(0.7, 0.71, 0.72), 0.4, 0.6), Transform3D(Basis.IDENTITY, roof + Vector3(0, 0.9, 0)))


## Two glass office towers among the downtown blocks.
func _glass_towers(g: Node) -> void:
	var glass := _mat(Color(0.35, 0.55, 0.72), 0.06, 0.6)
	var frame := _mat(Color(0.75, 0.77, 0.8), 0.3, 0.7)
	var n := 0
	for _tries in 200:
		if n >= 2:
			break
		var x := rng.randf_range(-100.0, 240.0)
		var z := rng.randf_range(230.0, 470.0)
		var h := rng.randf_range(60.0, 85.0)
		var xf := Transform3D(Basis.IDENTITY, Vector3(x, h * 0.5, z))
		if _road_clear(x, z) < 20.0 or not _box_clear(xf, Vector3(20, h, 20), 4.0) or _rect_dist(x, z, Rect2(-232, 289, 166, 143)) < 12.0:
			continue
		_solid_box("GlassTower%d" % n, Vector3(20, h, 20), xf, glass, g)
		var y := 4.0
		while y < h:
			_part(_box(Vector3(20.2, 0.3, 20.2)), frame, Transform3D(Basis.IDENTITY, Vector3(x, y, z)))
			y += 4.0
		for k in 5:
			for side in 4:
				var a := side * PI * 0.5
				var o := Vector3(cos(a), 0, sin(a))
				var t := Vector3(-o.z, 0, o.x)
				_part(_box(Vector3(0.3, h, 0.3)), frame, Transform3D(Basis.IDENTITY, Vector3(x, h * 0.5, z) + o * 10.05 + t * (-8.0 + k * 4.0)))
		n += 1


## Glass vaults over the mall roof.
func _mall_vaults() -> void:
	var c: Vector3 = MALL[0]
	var s: Vector3 = MALL[1]
	var top := c.y + s.y * 0.5
	var glass := _mat(Color(0.55, 0.72, 0.85, 0.75), 0.05, 0.4)
	var frame := _mat(Color(0.78, 0.8, 0.82), 0.3, 0.7)
	# (Oct 11, Rauel: "tubes of water showing in the ceiling" inside the mall.
	# These were whole cylinders turned the wrong way, 18 tall and 11 wide,
	# so their lower halves hung 9 m down through the roof into the mall.
	# Now each is the half barrel its frames outline: 18 wide, 5.4 high,
	# all above the roof.)
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var vault := _vault_mesh(s.x * 0.7, 9.0, 5.4, 20)
	for k in 3:
		var z := c.z - s.z * 0.3 + k * s.z * 0.3
		_part(vault, glass, Transform3D(Basis.IDENTITY, Vector3(c.x, top + 0.2, z)))
		var x := c.x - s.x * 0.35
		while x <= c.x + s.x * 0.35:
			for j in 7:
				var a := PI * (j + 0.5) / 7.0
				_part(_box(Vector3(0.3, 0.3, 0.3)), frame, Transform3D(Basis.IDENTITY, Vector3(x, top + 0.2 + sin(a) * 5.4, z - cos(a) * 9.0)))
			_part(_box(Vector3(0.25, 5.6, 18.2)), frame, Transform3D(Basis.IDENTITY, Vector3(x, top + 2.9, z)))
			x += 8.0


## A half barrel vault along x: `length` long, `half_w` either side of its
## axis, `height` tall, its springing line at y 0, with end caps.
func _vault_mesh(length: float, half_w: float, height: float, segs: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hx := length * 0.5
	var arc: Array[Vector3] = []
	var nrm: Array[Vector3] = []
	for i in segs + 1:
		var a := PI * float(i) / segs
		arc.append(Vector3(0.0, sin(a) * height, -cos(a) * half_w))
		nrm.append(Vector3(0.0, sin(a) / height, -cos(a) / half_w).normalized())
	for i in segs:
		var quad := [[-hx, i], [hx, i], [hx, i + 1], [-hx, i], [hx, i + 1], [-hx, i + 1]]
		for v: Array in quad:
			st.set_normal(nrm[int(v[1])])
			st.add_vertex(arc[int(v[1])] + Vector3(float(v[0]), 0.0, 0.0))
	for end: float in [-1.0, 1.0]:
		for i in segs:
			for v: Vector3 in [Vector3.ZERO, arc[i], arc[i + 1]]:
				st.set_normal(Vector3(end, 0.0, 0.0))
				st.add_vertex(v + Vector3(hx * end, 0.0, 0.0))
	return st.commit()


## Lamps on the jersey walls along the interstate.
func _highway_lamps(g: Node) -> void:
	var pole := _mat(Color(0.55, 0.56, 0.58), 0.4, 0.6)
	var head := _mat(Color(1.0, 0.85, 0.55), 0.3, 0.0, 3.0)
	var d := _nd("merge", 6.0)
	var k := 0
	while d < _nd("exit"):
		var f := _frame(d)
		var s := 1.0 if k % 2 == 0 else -1.0
		var q: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * s * (_width_at(d) * 0.5 + 1.3)
		_part(_cyl(0.16, 8.0, 0.12, 8), pole, Transform3D(Basis.IDENTITY, q + Vector3(0, 4.5, 0)))
		var arm := q + Vector3(0, 8.4, 0) - (f[2] as Vector3) * s * 1.6
		_beam(q + Vector3(0, 8.3, 0), arm, 0.08, pole, 5)
		_part(_box(Vector3(0.5, 0.25, 1.2)), head, Transform3D(Basis.looking_at(f[1], Vector3.UP), arm - Vector3(0, 0.15, 0)))
		d += 30.0
		k += 1


## Yellow chevrons round the exit ramp's bend.
func _ramp_chevrons() -> void:
	var iron := _mat(Color(0.1, 0.1, 0.11), 0.5, 0.5)
	var yellow := _mat(Color(1.0, 0.78, 0.1), 0.5)
	var black := _mat(Color(0.05, 0.05, 0.05), 0.6)
	var d := 12.0
	var last := -100.0
	while d < road_len - 12.0:
		var f := _frame(d)
		var f0 := _frame(d - 12.0)
		var f1 := _frame(d + 12.0)
		var h0 := Vector2((f0[1] as Vector3).x, (f0[1] as Vector3).z).normalized()
		var h1 := Vector2((f1[1] as Vector3).x, (f1[1] as Vector3).z).normalized()
		if absf(h0.angle_to(h1)) > 0.6 and d - last > 10.0 and (f[0] as Vector3).y > 2.0:
			var p: Vector3 = f[0]
			var dh := Vector3(h1.x - h0.x, 0, h1.y - h0.y)
			var s := -signf((f[2] as Vector3).dot(dh))
			var q: Vector3 = p + (f[2] as Vector3) * s * (_width_at(d) * 0.5 + 1.4)
			if _road_clear(q.x, q.z) > 0.6:
				var bb := Basis.looking_at(Vector3(h0.x, 0, h0.y), Vector3.UP)
				_part(_box(Vector3(0.12, 1.4, 0.12)), iron, Transform3D(Basis.IDENTITY, q + Vector3(0, 1.4, 0)))
				_part(_box(Vector3(1.4, 1.0, 0.08)), black, Transform3D(bb, q + Vector3(0, 2.4, 0)))
				var dirx := -s
				for j in 2:
					var cp := q + Vector3(0, 2.4, 0) + bb.x * (-0.3 + j * 0.4) * dirx + bb.z * 0.05
					_part(_box(Vector3(0.14, 0.62, 0.04)), yellow, Transform3D(bb * Basis(Vector3.BACK, 0.6 * dirx), cp + Vector3(0, 0.15, 0)))
					_part(_box(Vector3(0.14, 0.62, 0.04)), yellow, Transform3D(bb * Basis(Vector3.BACK, -0.6 * dirx), cp + Vector3(0, -0.15, 0)))
				last = d
		d += 4.0


## Street trees in square planters along the downtown sidewalks.
func _street_trees() -> void:
	var pot := _mat(Color(0.6, 0.57, 0.52), 0.8)
	var trunk := _mat(Color(0.36, 0.25, 0.16), 0.9)
	var crowns := [_mat(Color(0.28, 0.46, 0.17), 0.9), _mat(Color(0.34, 0.52, 0.2), 0.9)]
	var d := _nd("i0", 6.0)
	var k := 0
	while d < _nd("mall_road", -6.0):
		var f := _frame(d)
		for sd: float in [-1.0, 1.0]:
			if (k + int(sd)) % 2 != 0:
				continue
			var q: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * sd * (_width_at(d) * 0.5 + 3.0)
			if _road_clear(q.x, q.z) < 1.5:
				continue
			_part(_box(Vector3(1.6, 0.7, 1.6)), pot, Transform3D(Basis.IDENTITY, Vector3(q.x, 0.35, q.z)))
			_part(_cyl(0.18, 3.0, 0.14, 6), trunk, Transform3D(Basis.IDENTITY, Vector3(q.x, 2.0, q.z)))
			_part(_sphere(1.8, 10), crowns[k % 2], Transform3D(Basis.from_scale(Vector3(1.0, 1.1, 1.0)), Vector3(q.x, 4.4, q.z)))
		d += 14.0
		k += 1
