extends "res://tools/concept_kit.gd"
## Track: Elm City Spiral (New Haven, CT), from the Connecticut track bible.
## THREE LAPS (Oct 8, Rauel's notes; it used to be a point-to-point
## sprint). Long Wharf → under the blue bridge → the downtown grid
## → round the Green (three churches) → the food district → the steep
## university climb → the service entrance and loading area → the interior
## spiral round an atrium → the glass connector over the street → old
## corridors → the parking helix (three turns, one long drift) → the
## rooftop run → the steep descent ramp → a brutal hairpin → the long final
## straight back toward the harbor → down a cutting and under the wharf
## into the secret society's hall (altars, candles, Roman pillars, the
## all-seeing eye, chanting), three ways through it → the straightaway out
## and back up onto the wharf to the line. Morning on lap 1, afternoon on
## lap 2, night on lap 3: the sky changes while you're underground.
## Concept pass (M7c, Oct 9; design/concepts/elm_city_spiral.jpg): brick
## and limestone buildings with rows of framed windows (lit at night),
## cornices, shopfronts with green awnings, rooftop tanks and vents; the
## university in Gothic stone with a great tower; a brick clock tower on
## the Green; the harbor's stone seawall with granite, wooden piers,
## sailboats and buoys; brick warehouses.
## Run: godot --headless --path . --script res://tools/build_elm_city.gd

const SPIRAL_C := Vector2(430, -280)
const SPIRAL_R := 20.0
const HELIX_C := Vector2(215, -338)
const HELIX_R := 28.0
const ROOF_Y := 98.0
## The secret society's hall, 14 below the wharf (x, z).
const HALL := Rect2(-298, 122, 206, 76)
const HALL_Y := -14.0
const HALL_TOP := -3.0
## Where the cuttings meet the tunnels: each portal stands square across a
## straight bit of road on a ground-grid line, the tunnel going +z from A
## and -z from B. (The ground is a height grid, which can't go over a
## tunnel: past a portal it's dropped right down out of the way and a lid
## of the same ground is laid over the top. See _underground_post.)
const MOUTH_A := Vector3(-40, -10, 125)
const MOUTH_B := Vector3(-415, -11, 205)
const PORTAL_HALF := 30.0
var _ugb := {}        # underground road samples, bucketed
var _deep := {}       # grid vertex (Vector2i) -> the ground height for the lid
var _surface := PackedFloat32Array()
var _night_win: Array = []
var _bldgs: Array = []    # [xform, size, shopfront] of each lined building (concept pass)
var _city_mats: Array = []
var _halls: Array = []    # [xform, size] of each university hall


func _configure() -> void:
	OUT = "res://scenes/tracks/elm_city_spiral.tscn"
	TRACK_ID = "elm_city_spiral"
	TRACK_NAME = "Elm City Spiral"
	MUSIC = "elm_city"
	LAPS = 3
	KILL_HEIGHT = -40.0    # (the hall is 14 below the street; the harbor has a catch zone)
	GRID_X0 = -560.0
	GRID_Z0 = -720.0
	GRID_X1 = 620.0
	GRID_Z1 = 420.0
	TERRAIN_PARAMS = {"volcano": Vector2(9999, 9999), "lake": Vector3(-40, 520, 260), "gravel_zone": Vector4(0, 0, 0, 0)}
	SKY = {"top": Color(0.32, 0.5, 0.8), "horizon": Color(0.8, 0.85, 0.9), "ground": Color(0.3, 0.3, 0.3)}
	SUN = {"color": Color(1.0, 0.94, 0.85), "energy": 1.2, "rot": Vector3(-14, 120, 0)}
	# Lap 1: morning (SkyCycle takes it to afternoon, then night).
	LOOK = {"sky": "table_mountain_2_puresky", "sky_energy": 1.2, "warmth": 0.5, "sun_el": 14.0, "min_sun": 12.0, "haze": 0.0008, "nature": true, "kerbs": true}
	CHECKPOINTS = ["start", "downtown", "green", "campus", "loading", "spiral_top", "corridor", "helix_top", "roof_end", "hairpin", "mid_final", "crypt_in", "society", "crypt_out"]
	PADS = [["wharf", 0.0, 0.0], ["bridge", 30.0, 4.0], ["green", 0.0, 0.0], ["food", 0.0, 0.0], ["campus", -20.0, 0.0], ["roof", 0.0, 0.0], ["descent", 40.0, 0.0], ["hairpin", 50.0, 0.0], ["mid_final", -120.0, 0.0], ["mid_final", 60.0, 0.0], ["join", 16.0, 0.0]]
	ITEM_ROWS = [[0, 1, 0.45], [1, 2, 0.65], [2, 3, 0.3], [7, 8, 0.5], [9, 10, 0.4], [10, 11, 0.3], [12, 13, 0.5]]
	AMBIENCE_SPOTS = [["Wharf", Vector3(-200, 0, 255)], ["Green", Vector3(260, 0, -20)], ["Food", Vector3(370, 0, 40)]]
	WIND_DB = -18.0
	ROAD_SIDE_COLOR = Color(0.58, 0.58, 0.56)


# ---------------------------------------------------------------- route
func _spiral(c: Vector2, r: float, a0: float, a1: float, step: float, y0: float, y1: float, w: float, style: int, mid_name: String, end_name: String, bar: int) -> void:
	var n := int(absf(a1 - a0) / step)
	for i in range(1, n + 1):
		var k := float(i) / n
		var a := deg_to_rad(lerpf(a0, a1, k))
		var nm := end_name if i == n else (mid_name if i == n / 2 else "")
		_pt(c.x + r * cos(a), lerpf(y0, y1, k), c.y + r * sin(a), w, style, nm, 0, 0, bar)

func _route() -> void:
	# Long Wharf: cracked industrial asphalt along the harbor.
	_pt(-340, 0, 230, 26, 6)
	_pt(-280, 0, 230, 26, 6, "start")
	_pt(-200, 0, 236, 26, 6, "wharf")
	_pt(-110, 0, 232, 24, 6, "bridge")
	_pt(-20, 0, 228, 22, 0)
	_pt(60, 0, 215, 20, 0)
	_pt(95, 0, 185, 16, 0)
	# Downtown grid: narrow streets, square corners.
	_pt(100, 0, 150, 14, 0, "downtown")
	_pt(104, 0, 120, 14, 0)
	_pt(118, 0, 110, 14, 0)
	_pt(170, 0, 110, 14, 0)
	_pt(186, 0, 104, 14, 0)
	_pt(194, 0, 88, 14, 0)
	_pt(194, 0, 40, 16, 0, "green_in")
	# Round the Green (west and north sides).
	for i in 7:
		var a := deg_to_rad(180.0 + i * 30.0)
		_pt(260 + 66 * cos(a), 0, -20 + 66 * sin(a), 18, 0, "green" if i == 3 else "")
	# The food district.
	_pt(332, 0, 10, 15, 6)
	_pt(370, 0, 20, 14, 6, "food")
	_pt(420, 0, 22, 14, 6)
	_pt(450, 0, 15, 14, 0)
	# University climb: steep, narrow, canyon streets.
	_pt(468, 1, -5, 13, 8)
	_pt(472, 6, -50, 12, 8)
	_pt(468, 14, -95, 12, 8, "campus")
	_pt(474, 22, -140, 12, 8)
	_pt(470, 30, -180, 12, 8)
	_pt(472, 34, -205, 13, 0, "crest")
	# Service entrance and loading area (indoors from here).
	_pt(472, 34, -225, 16, 8, "loading", 0, 0)
	_pt(465, 34, -245, 14, 8, "", 0, 0)
	_pt(450, 34, -258, 11, 8, "", 0, 0)
	_pt(430, 34, -260, 9, 8, "spiral_in", 0, 0, 2)
	# The interior spiral round the atrium: two turns.
	_spiral(SPIRAL_C, SPIRAL_R, 90.0, 810.0, 20.0, 34.0, 62.0, 9.0, 8, "spiral", "spiral_top", 2)
	# The glass connector over the street.
	_pt(405, 62, -260, 9, 8, "connector_a", 0, 0)
	_pt(330, 62, -260, 9, 8, "connector", 0, 0)
	_pt(305, 62, -260, 9, 8, "connector_b", 0, 0)
	# Old corridors: tight and rough.
	_pt(290, 62, -260, 8, 6, "old", 0, 0)
	_pt(281, 62, -270, 8, 6, "", 0, 0)
	_pt(280, 62, -296, 8, 6, "", 0, 0)
	_pt(270, 62, -310, 8, 6, "", 0, 0)
	_pt(240, 62, -310, 10, 6, "corridor", 0, 0)
	# The parking helix: three turns climbing to the roof.
	_spiral(HELIX_C, HELIX_R, 90.0, 1170.0, 15.0, 62.0, ROOF_Y, 12.0, 0, "helix", "helix_top", 2)
	# The rooftop run, across connected roofs.
	_pt(190, ROOF_Y, -310, 18, 0, "roof_in", 0, 0)
	_pt(150, ROOF_Y, -312, 26, 0, "roof", 0, 0)
	_pt(100, ROOF_Y, -315, 20, 0, "", 0, 0)
	_pt(50, ROOF_Y, -318, 18, 0, "", 0, 0)
	_pt(12, ROOF_Y, -322, 16, 0, "roof_end", 0, 0)
	_pt(-6, ROOF_Y - 0.5, -338, 14, 0, "", 0, 0)
	# The steep descent ramp (north), then the hairpin.
	_pt(-12, ROOF_Y - 3, -360, 13, 0, "descent", 0, 0)
	_pt(-12, 72, -425, 13, 0, "", 0, 0)
	_pt(-12, 40, -505, 13, 0, "", 0, 0)
	_pt(-12, 12, -575, 13, 0, "", 0, 0)
	_pt(-12, 2, -608, 14, 0)
	# Barrier on the inside only: overshoot and you run wide onto the
	# pavement instead of getting stuck.
	for i in 5:
		var a := deg_to_rad(-i * 45.0)
		_pt(-27 + 15 * cos(a), lerpf(1.0, 0.0, i / 4.0), -622 + 15 * sin(a), 15, 0, "hairpin" if i == 2 else "", 0, 1, 1)
	# The final straight, back toward the harbor.
	_pt(-42, 0, -590, 18, 0)
	_pt(-45, 0, -450, 26, 0)
	_pt(-40, 0, -300, 26, 0)
	_pt(-45, 0, -150, 26, 0, "mid_final")
	_pt(-42, 0, -20, 26, 0)
	_pt(-40, 0, 45, 22, 0, "sink")
	# Down a cutting (dead straight at the bottom so the portal sits square
	# across it: see MOUTH_A)...
	_pt(-40, -2.5, 78, 18, 8)
	_pt(-40, -7.0, 104, 16, 8)
	# ...into the tunnel (fill 0: underground from here)...
	_pt(-40, -10.0, 125, 16, 8, "crypt_in", 0, 0, 0)
	_pt(-40, -12.0, 140, 16, 8, "", 0, 0, 0)
	_pt(-50, -13.6, 154, 16, 8, "", 0, 0, 0)
	_pt(-68, -14.0, 160, 16, 8, "", 0, 0, 0)
	# ...the society's hall: the middle way (the other two are side roads).
	_pt(-92, -14.0, 160, 16, 8, "hall_in", 0, 0, 0)
	_pt(-108, -14.0, 160, 14, 8, "split", 0, 0, 0)
	_pt(-150, -14.0, 160, 14, 8, "", 0, 0, 0)
	_pt(-195, -14.0, 160, 14, 8, "society", 0, 0, 0)
	_pt(-240, -14.0, 160, 14, 8, "", 0, 0, 0)
	_pt(-282, -14.0, 160, 14, 8, "join", 0, 0, 0)
	_pt(-298, -14.0, 160, 16, 8, "hall_out", 0, 0, 0)
	# The straightaway out, curving round to the exit portal...
	_pt(-330, -14.0, 161, 16, 8, "", 0, 0, 0)
	_pt(-366, -14.0, 167, 16, 8, "", 0, 0, 0)
	_pt(-396, -13.6, 177, 16, 8, "", 0, 0, 0)
	# (Oct 11, Rauel: "another bump here that interrupts flow". This point
	# was at x -415, in line with the portal: the spline overshot west of
	# it and swung back, an S the road's inside edge couldn't follow, so it
	# was held at its old height and left a 0.3-0.5 m step in the climb.)
	_pt(-412, -12.75, 190, 16, 8, "", 0, 0, 0)
	# ...and up a cutting onto the wharf, round to the line.
	_pt(-415, -11.0, 205, 16, 8, "crypt_out")
	_pt(-415, -8.5, 220, 18, 8)
	_pt(-405, -5.0, 234, 20, 8)
	_pt(-385, -2.5, 240, 22, 6)
	_pt(-362, -0.8, 237, 24, 6)
	_close()


# ---------------------------------------------------------------- ground
func _base_height(x: float, z: float) -> float:
	# The campus hill the university and the complex sit on.
	var hx := (x - 450.0) / 130.0
	var hz := (z + 250.0) / 130.0
	var h := 34.0 * exp(-(hx * hx + hz * hz) * 1.3)
	# The harbor: the ground drops away south of the wharf.
	h = lerpf(h, -8.0, smoothstep(262.0, 285.0, z))
	return h

func _ground_post(x: float, z: float, h: float, _dmin: float, nearest: Dictionary) -> float:
	# Elevated roads (fill 0) don't drag the ground up to them.
	if not nearest.is_empty() and nearest.fill == 0 and (nearest.p as Vector3).y > _base_height(x, z) + 4.0:
		h = minf(h, _base_height(x, z))
	return _underground_post(x, z, h)

func _ground_follows(_s: Dictionary) -> bool:
	return false


# ---------------------------------------------------------------- features
func _features() -> void:
	_harbor()
	_downtown()
	_green()
	_food()
	_campus()
	_complex()
	_garage()
	_rooftop()
	_descent()
	_final_straight()
	_cuttings_and_tunnels()
	_society_hall()
	_concept()
	_sky_cycle()
	_night_lights()
	_fireworks()


## (Concept pass: red and dark brick, limestone and grey stone, as blocks.)
func _city_mat(i: int) -> Material:
	if _city_mats.is_empty():
		_city_mats = [
			_blocks(Color(0.62, 0.3, 0.22), Color(0.55, 0.26, 0.2), Color(0.78, 0.74, 0.68), Vector2(1.1, 0.48), 0.05),
			_blocks(Color(0.86, 0.8, 0.68), Color(0.8, 0.74, 0.62), Color(0.62, 0.56, 0.48), Vector2(1.6, 0.8), 0.04),
			_blocks(Color(0.5, 0.25, 0.2), Color(0.44, 0.22, 0.18), Color(0.7, 0.66, 0.6), Vector2(1.1, 0.48), 0.05),
			_blocks(Color(0.7, 0.68, 0.64), Color(0.64, 0.62, 0.58), Color(0.5, 0.48, 0.45), Vector2(1.8, 0.9), 0.04),
			_blocks(Color(0.7, 0.42, 0.3), Color(0.64, 0.38, 0.27), Color(0.8, 0.76, 0.7), Vector2(1.1, 0.48), 0.05),
		]
	return _city_mats[i % _city_mats.size()]

## Buildings lining the main road between two distances (both sides).
func _line_buildings(d0: float, d1: float, setback: float, h_min: float, h_max: float, parent: Node, step := 22.0, depth := 16.0, seed_i := 0, sides: Array = [-1.0, 1.0]) -> void:
	var d := d0
	var i := seed_i
	while d < d1:
		var f := _frame(d)
		var w := _width_at(d)
		for side: float in sides:
			var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * side * (w * 0.5 + setback + depth * 0.5)
			var face := -(f[2] as Vector3) * side
			var yaw := atan2(face.x, face.z)
			var h := rng.randf_range(h_min, h_max)
			var gy := _ground_at(p.x, p.z)
			var bx := Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, gy + h * 0.5 - 1.0, p.z))
			if not _box_clear(bx, Vector3(step - 2.0, h, depth), 1.5):
				i += 1
				continue
			_solid_box("Bldg%d" % i, Vector3(step - 2.0, h, depth), bx, _city_mat(i), parent)
			# (Windows, cornice and roof clutter: the concept pass, _dress_building.)
			_bldgs.append([bx, Vector3(step - 2.0, h, depth), gy])
			# (Oct 22: city kit buildings in front of the box's street face.)
			var fc := bx.origin + bx.basis.z * (depth * 0.5)
			fc.y = gy
			var half := bx.basis.x * ((step - 2.0) * 0.5)
			_facade_row(fc - half, fc + half, face, h - 1.0, parent)
			i += 1
		d += step


func _harbor() -> void:
	var g := _group("Harbor")
	# Into the harbor and you're put back (the kill height is way down
	# because of the hall).
	_catch("HarborCatch", Vector3(100, -7.5, 600), Vector3(1600, 3.0, 640), 0.0, g)
	var water := ShaderMaterial.new()
	water.shader = load("res://shaders/water.gdshader")
	var q := PlaneMesh.new()
	q.size = Vector2(1400, 600)
	_own(_mi("HarborWater", q, water, Transform3D(Basis.IDENTITY, Vector3(100, -1.5, 560))), g)
	# Seawall, warehouses, trucks, a food truck, distant cranes.
	_own(_mi("Seawall", _box(Vector3(500, 2.5, 2)), _blocks(Color(0.66, 0.63, 0.58), Color(0.58, 0.56, 0.52), Color(0.42, 0.4, 0.37), Vector2(1.4, 0.7), 0.05), Transform3D(Basis.IDENTITY, Vector3(-90, 0.25, 262))), g)
	for i in 6:
		var x := -330.0 + i * 50.0
		_solid_box("Warehouse%d" % i, Vector3(40, 14, 26), Transform3D(Basis.IDENTITY, Vector3(x, 7, 190)), _city_mat(i * 2), g)
	for i in 3:
		# (Nov 27, Rauel: "Is that supposed to be a food truck? ... these
		# should've been upgraded ages ago": the traffic's models, not boxes.)
		_vehicle("Truck%d" % i, "semi", Vector3(3, 4, 9), Transform3D(Basis(Vector3.UP, 1.4), Vector3(-260.0 + i * 70.0, 2, 210)), FUN[i], g)
	_vehicle("FoodTruck", "boxtruck", Vector3(3, 3.5, 7), Transform3D(Basis(Vector3.UP, 0.1), Vector3(-170, 1.75, 252)), Color(0.95, 0.85, 0.2), g)
	for i in 3:
		var cp := Vector3(220.0 + i * 70.0, 0, 330)
		_own(_mi("CraneTower%d" % i, _box(Vector3(3, 50, 3)), _mat(Color(0.9, 0.3, 0.15)), Transform3D(Basis.IDENTITY, cp + Vector3(0, 25, 0))), g)
		_own(_mi("CraneJib%d" % i, _box(Vector3(40, 2, 2)), _mat(Color(0.9, 0.3, 0.15)), Transform3D(Basis(Vector3.UP, 0.6 + i), cp + Vector3(10, 50, 0))), g)
	# The blue bridge: deck high overhead, two towers, cables.
	var blue := _mat(Color(0.2, 0.4, 0.8), 0.5, 0.3)
	_own(_mi("BridgeDeck", _box(Vector3(18, 2.5, 320)), _mat(Color(0.6, 0.6, 0.62)), Transform3D(Basis.IDENTITY, Vector3(-110, 26, 300))), g)
	for z: float in [190.0, 330.0]:
		for s: float in [-1.0, 1.0]:
			_solid_box("Tower", Vector3(3, 60, 3), Transform3D(Basis.IDENTITY, Vector3(-110 + s * 8.0, 30, z)), blue, g)
		for k in 6:
			for dirz: float in [-1.0, 1.0]:
				var top := Vector3(-110, 58, z)
				var bot := Vector3(-110, 27, z + dirz * (12.0 + k * 12.0))
				var dv := bot - top
				var cable := _mi("Cable", _cyl(0.15, dv.length()), _mat(Color(0.85, 0.85, 0.9)))
				var axis := Vector3.UP.cross(dv.normalized())
				cable.transform = Transform3D(Basis(axis.normalized(), Vector3.UP.angle_to(dv.normalized())), (top + bot) * 0.5)
				_own(cable, g)
	_label("LONG WHARF", Vector3(-250, 10, 205), Vector3(0, 0, 1), 200, Color(1, 1, 1), g)
	# Start banner.
	var sf := _frame(_nd("start"))
	_own(_mi("StartBanner", _box(Vector3(30, 2.0, 0.3)), _mat(Color(0.15, 0.15, 0.2)), Transform3D(Basis.looking_at(sf[1], Vector3.UP), (sf[0] as Vector3) + Vector3(0, 8, 0))), g)
	_label("ELM CITY SPIRAL · START / FINISH", (sf[0] as Vector3) + Vector3(0, 8, 0) - (sf[1] as Vector3) * 0.2, -(sf[1] as Vector3), 100, Color(1, 0.85, 0.3), g)
	var n := 0
	var d := _nd("start", 10.0)
	while d < _nd("wharf", 40.0):
		var p := _xform_on(d, _width_at(d) * 0.5 + 4.0, 0.0).origin
		_person(_on_ground(p.x, p.z), g, n)
		d += 4.0
		n += 1


func _downtown() -> void:
	var g := _group("Downtown")
	_line_buildings(_nd("downtown", -40.0), _nd("green_in", -10.0), 4.0, 18.0, 55.0, g, 20.0, 16.0, 0)
	# Street clutter: traffic lights, bus shelter, a delivery van in a lane.
	for nm in ["downtown", "green_in"]:
		var tp := _xform_on(_nd(nm), _width_at(_nd(nm)) * 0.5 + 1.0, 0.0).origin
		_own(_mi("SignalPole", _cyl(0.2, 6.0), _mat(Color(0.2, 0.2, 0.2)), Transform3D(Basis.IDENTITY, tp + Vector3(0, 3, 0))), g)
		for k in 3:
			_own(_mi("Lamp", _sphere(0.35, 8), _mat([Color(1, 0.2, 0.1), Color(1, 0.8, 0.1), Color(0.2, 1, 0.3)][k], 0.3, 0.0, 2.0), Transform3D(Basis.IDENTITY, tp + Vector3(0, 6.5 - k * 0.8, 0))), g)
	var van := _xform_on(_nd("downtown", 70.0), 3.4, 1.6)
	_vehicle("DeliveryVan", "boxtruck", Vector3(3.0, 3.2, 7.0), van, Color(0.95, 0.95, 0.95), g)
	var d := _nd("downtown", -30.0)
	var n := 0
	while d < _nd("green_in", -20.0):
		var p := _xform_on(d, -(_width_at(d) * 0.5 + 1.5), 0.0).origin
		if n % 3 == 0:
			_prop("box", _on_ground(p.x, p.z), Vector3(0.8, 1.2, 0.6), Color(0.15, 0.3, 0.6), g)   # newspaper box
		_person(_on_ground(p.x, p.z) - (_frame(d)[2] as Vector3) * 2.0, g, n)
		d += 9.0
		n += 1


func _green() -> void:
	var g := _group("TheGreen")
	var c := Vector3(260, 0, -20)
	_own(_mi("Lawn", _cyl(52, 0.12, -1.0, 40), _mat(Color(0.3, 0.55, 0.22)), Transform3D(Basis.IDENTITY, c + Vector3(0, 0.06, 0))), g)
	# Three churches in a row, white steeples.
	for k in 3:
		var p := c + Vector3(-24 + k * 24, 0, 18)
		var col := Color(0.97, 0.97, 0.97) if k != 1 else Color(0.6, 0.35, 0.28)
		_solid_box("Church%d" % k, Vector3(14, 12, 22), Transform3D(Basis.IDENTITY, p + Vector3(0, 6, 0)), _mat(col), g)
		_own(_mi("Tower%d" % k, _box(Vector3(5, 10, 5)), _mat(col), Transform3D(Basis.IDENTITY, p + Vector3(0, 17, -9))), g)
		_own(_mi("Spire%d" % k, _cyl(0.2, 12.0, 3.0, 8), _mat(col), Transform3D(Basis.IDENTITY, p + Vector3(0, 28, -9))), g)
	var tx: Array = []
	var cx: Array = []
	var cc: Array = []
	for k in 60:
		var a := rng.randf() * TAU
		var r := rng.randf_range(8, 48)
		var p := c + Vector3(cos(a) * r, 0, sin(a) * r)
		if absf(p.z - c.z - 18.0) < 15.0 and absf(p.x - c.x) < 40.0:
			continue
		tx.append(Transform3D(Basis.from_scale(Vector3(1, 6, 1)), p + Vector3(0, 3, 0)))
		cx.append(Transform3D(Basis.from_scale(Vector3.ONE * rng.randf_range(4.0, 6.0)), p + Vector3(0, 9, 0)))
		cc.append(Color(0.2, 0.42, 0.15).lerp(Color(0.32, 0.55, 0.2), rng.randf()))
	_scatter("GreenTrunks", _cyl(0.5, 1.0, 0.35, 6), _mat(Color(0.35, 0.24, 0.14)), tx, [], g)
	_scatter("GreenCrowns", _sphere(1.0, 8), _vertex_color_mat(), cx, cc, g)
	_line_buildings(_nd("green", -60.0), _nd("green", 60.0), 6.0, 20.0, 40.0, g, 24.0, 16.0, 40)
	_label("THE GREEN", c + Vector3(0, 6, -40), Vector3(0, 0, -1), 160, Color(1, 1, 0.9), g)


func _food() -> void:
	var g := _group("FoodDistrict")
	var d := _nd("food", -50.0)
	var i := 0
	var awn := [Color(0.8, 0.15, 0.12), Color(0.15, 0.5, 0.25), Color(0.95, 0.95, 0.9)]
	while d < _nd("food", 70.0):
		var f := _frame(d)
		var w := _width_at(d)
		for side: float in [-1.0, 1.0]:
			var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * side * (w * 0.5 + 12.0)
			var face := -(f[2] as Vector3) * side
			var yaw := atan2(face.x, face.z)
			if not _box_clear(Transform3D(Basis(Vector3.UP, yaw), _on_ground(p.x, p.z, 5.0)), Vector3(18, 10, 14), 1.5):
				i += 1
				continue
			_solid_box("Restaurant%d" % i, Vector3(18, 10, 14), Transform3D(Basis(Vector3.UP, yaw), _on_ground(p.x, p.z, 5.0)), _mat(Color(0.7, 0.5, 0.35).lerp(Color(0.85, 0.82, 0.75), rng.randf())), g)
			_own(_mi("Awning%d" % i, _box(Vector3(16, 0.4, 3)), _mat(awn[i % 3]), Transform3D(Basis(Vector3.UP, yaw), _on_ground(p.x, p.z, 4.0) + face * 8.0)), g)
			_label("APIZZA" if i % 2 == 0 else "BAKERY", _on_ground(p.x, p.z, 7.5) + face * 7.1, face, 90, Color(1, 0.95, 0.8), g)
			# A queue out front and coal-oven smoke from the chimney.
			for k in 5:
				_person(_on_ground(p.x, p.z) + face * 10.0 + (f[1] as Vector3) * (k * 1.5 - 3.0), g, 100 + i * 5 + k)
			if i % 2 == 0:
				var smoke := Weapons.puffs(Color(0.45, 0.43, 0.42), 20, 4.0, 2.0)
				smoke.direction = Vector3.UP
				smoke.initial_velocity_min = 2.0
				smoke.initial_velocity_max = 4.0
				smoke.gravity = Vector3(0.8, 0.6, 0)
				_emitter("OvenSmoke%d" % i, smoke, _on_ground(p.x, p.z, 12.0), g)
			i += 1
		d += 20.0


func _campus() -> void:
	var g := _group("Campus")
	# (Concept pass: Gothic stone blocks.)
	var stone := _blocks(Color(0.7, 0.66, 0.58), Color(0.62, 0.58, 0.51), Color(0.48, 0.45, 0.4), Vector2(1.2, 0.6), 0.05)
	var dark := _mat(Color(0.35, 0.36, 0.4), 0.8)
	var d := _nd("campus", -90.0)
	var i := 0
	while d < _nd("crest", -6.0):
		var f := _frame(d)
		var w := _width_at(d)
		for side: float in [-1.0, 1.0]:
			var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * side * (w * 0.5 + 9.0)
			var face := -(f[2] as Vector3) * side
			var yaw := atan2(face.x, face.z)
			var h := rng.randf_range(20, 32)
			var gy := _ground_at(p.x, p.z)
			if not _box_clear(Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, gy + h * 0.5 - 2.0, p.z)), Vector3(20, h + 7.0, 14), 1.5):
				i += 1
				continue
			_solid_box("Hall%d" % i, Vector3(20, h, 14), Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, gy + h * 0.5 - 2.0, p.z)), stone, g)
			_halls.append([Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, gy + h * 0.5 - 2.0, p.z)), Vector3(20, h, 14)])
			# Gothic touches: pointed gables and a tower now and then.
			var pr := PrismMesh.new()
			pr.size = Vector3(20, 6, 14)
			_own(_mi("Gable%d" % i, pr, dark, Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, gy + h + 1.0, p.z))), g)
			if i % 3 == 0:
				_own(_mi("Spire%d" % i, _box(Vector3(5, 18, 5)), stone, Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, gy + h + 9.0, p.z) - face * 4.0)), g)
				_own(_mi("SpireTop%d" % i, _cyl(0.1, 6.0, 3.0, 4), dark, Transform3D(Basis(Vector3.UP, yaw + PI / 4.0), Vector3(p.x, gy + h + 21.0, p.z) - face * 4.0)), g)
			for k in 3:
				_own(_mi("Arch%d" % i, _box(Vector3(2.2, 4.0, 0.15)), _mat(Color(0.2, 0.22, 0.28), 0.2, 0.3), Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, gy + 8.0, p.z) + face * 7.08 + (f[1] as Vector3) * (k * 5.0 - 5.0))), g)
			i += 1
		d += 22.0
	# The stopped bus: blocks the right lane, same place every lap.
	var bus := _xform_on(_nd("campus", 10.0), 3.0, 1.8)
	_vehicle("StoppedBus", "bus", Vector3(3.4, 3.6, 12.0), bus, Color(0.15, 0.3, 0.6), g)
	_label("UNIVERSITY", _beside("campus", -40.0, 0.0) + Vector3(0, 14, 0), -(_frame(_nd("campus", -40.0))[1] as Vector3), 140, Color(1, 1, 0.9), g)
	for k in 6:
		var bp := _xform_on(_nd("campus", -60.0 + k * 18.0), -(_width_at(_nd("campus")) * 0.5 + 2.5), 0.0).origin
		_person(_on_ground(bp.x, bp.z), g, 200 + k)


func _complex() -> void:
	var g := _group("Complex")
	var concrete := _mat(Color(0.62, 0.62, 0.6), 0.9)
	var light := _mat(Color(1.0, 1.0, 0.95), 0.3, 0.0, 2.5)
	# The loading area: walls, low ceiling, strip lights, pallets and carts.
	var d0 := _nd("loading", -6.0)
	var d1 := _nd("spiral_in", 2.0)
	_edge_walls("LoadingWallL", d0, d1, -1.0, 8.0, concrete, g, 0.5, 1.2, 1.0)
	_edge_walls("LoadingWallR", d0, d1, 1.0, 8.0, concrete, g, 0.5, 1.2, 1.0)
	_ceiling("LoadingRoof", d0, d1, 7.0, concrete, g, 2.0)
	var d := d0
	var k := 0
	while d < d1:
		_own(_mi("Strip%d" % k, _box(Vector3(5, 0.2, 0.6)), light, _xform_on(d, 0.0, 6.7)), g)
		if k % 2 == 0:
			_light("LoadLight%d" % k, _xform_on(d, 0.0, 5.5).origin, Color(0.95, 0.97, 1.0), 1.6, 14.0, g)
		d += 8.0
		k += 1
	for p in 6:
		var pp := _xform_on(_nd("loading", -2.0 + p * 4.0), (-1.0 if p % 2 == 0 else 1.0) * (_width_at(_nd("loading")) * 0.5 - 1.2), 0.0)
		_prop("box", pp.origin, Vector3(1.4, 1.0, 1.4), Color(0.6, 0.45, 0.25), g)
	_label("LOADING DOCK 3", _xform_on(_nd("loading", -8.0), 0.0, 8.5).origin, -(_frame(_nd("loading"))[1] as Vector3), 90, Color(1, 0.85, 0.2), g)
	# The atrium spiral: an outer wall round each level (windows, doors,
	# vending machines), a railing on the inside over the void.
	var s0 := _nd("spiral_in")
	var s1 := _nd("spiral_top")
	_edge_walls("SpiralWall", s0, s1, -1.0, 11.5, _mat(Color(0.8, 0.78, 0.72)), g, 0.4, 1.2, 1.0)
	d = s0
	k = 0
	while d < s1:
		var f := _frame(d)
		if k % 3 == 0:
			_light("AtriumLight%d" % k, (f[0] as Vector3) + Vector3(0, 5.0, 0), Color(1.0, 0.95, 0.85), 1.4, 16.0, g)
		if k % 4 == 1:
			# (Set back into the outer wall: they stood out on the road.)
			_own(_mi("Vending%d" % k, _box(Vector3(0.9, 3.0, 1.6)), _mat(FUN[k % FUN.size()], 0.4, 0.0, 0.6), _xform_on(d, -(_width_at(d) * 0.5 + 0.5), 1.5)), g)
		d += 7.0
		k += 1
	_own(_mi("AtriumFloor", _cyl(SPIRAL_R - 4.0, 0.4, -1.0, 32), _mat(Color(0.75, 0.7, 0.6)), Transform3D(Basis.IDENTITY, Vector3(SPIRAL_C.x, 33.6, SPIRAL_C.y))), g)
	_own(_mi("Skylight", _cyl(SPIRAL_R + 2.0, 0.3, -1.0, 32), _mat(Color(0.7, 0.85, 1.0, 0.35), 0.1), Transform3D(Basis.IDENTITY, Vector3(SPIRAL_C.x, 76.0, SPIRAL_C.y))), g)
	# The glass connector.
	var glass := _mat(Color(0.7, 0.85, 0.95, 0.3), 0.05, 0.2)
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var c0 := _nd("connector_a", -4.0)
	var c1 := _nd("connector_b", 4.0)
	_edge_walls("GlassL", c0, c1, -1.0, 5.0, glass, g, 0.2, 0.3, 0.2)
	_edge_walls("GlassR", c0, c1, 1.0, 5.0, glass, g, 0.2, 0.3, 0.2)
	_ceiling("GlassRoof", c0, c1, 5.2, glass, g, 0.6, 0.3)
	_edge_catch("ConnectorFall", c0, c1, -1.0, g, 6.0, 3.0, 14.0)
	_edge_catch("ConnectorFall2", c0, c1, 1.0, g, 6.0, 3.0, 14.0)
	# The street below it, with traffic.
	for t in 5:
		_solid_box("Traffic%d" % t, Vector3(2.4, 1.8, 5), Transform3D(Basis.IDENTITY, _on_ground(355.0 + (t % 2) * 4.0, -300.0 + t * 22.0, 0.9)), null, g).get_node("Mesh").free()
		_rgs_car("Traffic%d" % t, _on_ground(355.0 + (t % 2) * 4.0, -300.0 + t * 22.0, 0.0), 0.0, t + 1, Vector3(2.4, 1.8, 5.0), FUN[t % FUN.size()], g)
	_rgs_cars_flush(g)
	# Old corridors: brick walls, low ceiling, dim bulbs.
	var brick := _mat(Color(0.55, 0.28, 0.2), 0.95)
	var o0 := _nd("old", -6.0)
	var o1 := _nd("corridor", 6.0)
	_edge_walls("BrickL", o0, o1, -1.0, 6.5, brick, g, 0.4, 1.2, 1.0)
	_edge_walls("BrickR", o0, o1, 1.0, 6.5, brick, g, 0.4, 1.2, 1.0)
	_ceiling("CorridorRoof", o0, o1, 6.0, _mat(Color(0.35, 0.33, 0.3)), g, 1.6)
	d = o0
	k = 0
	while d < o1:
		_light("Bulb%d" % k, _xform_on(d, 0.0, 5.0).origin, Color(1.0, 0.8, 0.55), 1.2, 11.0, g)
		d += 14.0
		k += 1
	# Inside, the music falls away and engines echo.
	for spec in [["LoadingEcho", Vector3(460, 40, -245), Vector3(40, 16, 50)], ["AtriumEcho", Vector3(SPIRAL_C.x, 48, SPIRAL_C.y), Vector3(48, 34, 48)], ["CorridorEcho", Vector3(270, 66, -290), Vector3(50, 12, 60)]]:
		for kind in ["echo", "hush"]:
			var z := Area3D.new()
			z.name = spec[0] + kind
			z.set_script(load("res://scripts/audio_zone.gd"))
			z.set("kind", kind)
			z.set("size", spec[2])
			z.position = spec[1]
			_own(z, g)


func _garage() -> void:
	var g := _group("ParkingGarage")
	var concrete := _mat(Color(0.6, 0.6, 0.58), 0.95)
	var paint := _mat(Color(0.95, 0.85, 0.2), 0.6, 0.0, 0.3)
	# The core the ramp winds round, from the ground to the roof.
	var core_r := HELIX_R - 6.0 - 1.0
	_solid_cyl("Core", core_r, ROOF_Y + 2.0, Vector3(HELIX_C.x, (ROOF_Y + 2.0) * 0.5, HELIX_C.y), concrete, g)
	# Below the ramp: the garage's lower floors, closed in.
	_solid_cyl("LowerFloors", HELIX_R + 7.0, 60.0, Vector3(HELIX_C.x, 30.0, HELIX_C.y), _mat(Color(0.55, 0.55, 0.53)), g)
	# Outer edge: pillars with gaps (daylight flashes past) and a low wall.
	var h0 := _nd("corridor", 4.0)
	var h1 := _nd("helix_top")
	_edge_walls("LowWall", h0, h1, -1.0, 1.1, concrete, g, 0.3, 0.8, 1.0)
	var d := h0
	var k := 0
	while d < h1:
		var p := _xform_on(d, -(_width_at(d) * 0.5 + 0.8), 0.0).origin
		# (Nov 27, Rauel: "This one is an obstruction" - the top pillars came
		# up through the road leaving the helix onto the roof. Each stops
		# under any road above it.)
		var ph := minf(11.0, _road_above(p, 1.5) - p.y - 0.8)
		if ph < 3.0:
			d += 6.0
			k += 1
			continue
		_solid_box("Pillar%d" % k, Vector3(1.2, ph, 1.2), Transform3D(Basis.IDENTITY, p + Vector3(0, ph * 0.5, 0)), concrete, g)
		if k % 2 == 0:
			_own(_mi("Stripe%d" % k, _box(Vector3(0.3, 0.05, 3.0)), paint, _xform_on(d, 0.0, 0.06)), g)
		if k % 4 == 0:
			_light("GarageLight%d" % k, _xform_on(d, 0.0, 8.0).origin, Color(0.95, 1.0, 0.95), 1.0, 14.0, g)
		d += 6.0
		k += 1
	# Parked cars on the inside edge of each level.
	d = h0 + 20.0
	k = 0
	while d < h1 - 20.0:
		if rng.randf() < 0.45:
			# (Oct 24, Rauel: "old background cars are still being used here":
			# Rgsdev's models over the same solid boxes.)
			_solid_box("Parked%d" % k, Vector3(2.4, 1.6, 4.6), _xform_on(d, _width_at(d) * 0.5 + 2.0, 0.8), null, g).get_node("Mesh").free()
			var gx := _xform_on(d, _width_at(d) * 0.5 + 2.0, 0.0)
			_rgs_car("Parked%d" % k, gx.origin, 0.0, k, Vector3(2.4, 1.75, 4.6), FUN[k % FUN.size()], g, false, "", "", gx.basis.orthonormalized())
		d += 7.0
		k += 1
	_rgs_cars_flush(g)
	_label("PARK", Vector3(HELIX_C.x, 70, HELIX_C.y + HELIX_R + 8.0), Vector3(0, 0, 1), 260, Color(1, 1, 1), g)
	var z := Area3D.new()
	z.name = "GarageEcho"
	z.set_script(load("res://scripts/audio_zone.gd"))
	z.set("kind", "echo")
	z.set("size", Vector3(HELIX_R * 2.0 + 14.0, 40, HELIX_R * 2.0 + 14.0))
	z.position = Vector3(HELIX_C.x, 80, HELIX_C.y)
	_own(z, g)


func _rooftop() -> void:
	var g := _group("Rooftop")
	var roof := _mat(Color(0.45, 0.45, 0.47), 0.9)
	# The buildings under the roof run (tops just under the road).
	var segs := [[178.0, 130.0], [125.0, 70.0], [65.0, 8.0]]
	for i in segs.size():
		var x0: float = segs[i][1]
		var x1: float = segs[i][0]
		_solid_box("Tower%d" % i, Vector3(x1 - x0, ROOF_Y - 1.2, 46), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, (ROOF_Y - 1.2) * 0.5, -318)), _city_mat(i + 3), g)
		# (Concept pass: windows on both long faces.)
		for yaw: float in [0.0, PI]:
			_bldgs.append([Transform3D(Basis(Vector3.UP, yaw), Vector3((x0 + x1) * 0.5, (ROOF_Y - 1.2) * 0.5, -318)), Vector3(x1 - x0, ROOF_Y - 1.2, 46), 0.0, true])
		_own(_mi("RoofTop%d" % i, _box(Vector3(x1 - x0, 0.5, 46)), roof, Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, ROOF_Y - 1.0, -318))), g)
	# Helipad, vents, antennas, warning lights.
	var hp := Vector3(150, ROOF_Y - 0.6, -330)
	_own(_mi("Helipad", _cyl(9.0, 0.1, -1.0, 32), _mat(Color(0.3, 0.3, 0.32)), Transform3D(Basis.IDENTITY, hp)), g)
	for bar in [[Vector3(-3, 0, 0), Vector3(1, 0.05, 8)], [Vector3(3, 0, 0), Vector3(1, 0.05, 8)], [Vector3(0, 0, 0), Vector3(6, 0.05, 1)]]:
		_own(_mi("H", _box(bar[1]), _mat(Color(1, 1, 1)), Transform3D(Basis.IDENTITY, hp + (bar[0] as Vector3) + Vector3(0, 0.1, 0))), g)
	for k in 6:
		var vp := Vector3(30.0 + k * 28.0, ROOF_Y - 0.5, -300.0 + (k % 2) * -36.0)
		if not _box_clear(Transform3D(Basis.IDENTITY, vp + Vector3(0, 1.5, 0)), Vector3(4, 3, 4), 1.0):
			continue
		# (Nov 27, Rauel: "This one is an obstruction ... right before that
		# big ramp down to the hairpin": the roof is all drivable, so no vents
		# anywhere near the run. _box_clear doesn't see this raised road.)
		if _road_near(vp, 16.0):
			continue
		_solid_box("Vent%d" % k, Vector3(4, 3, 4), Transform3D(Basis.IDENTITY, vp + Vector3(0, 1.5, 0)), _mat(Color(0.7, 0.7, 0.72), 0.4, 0.6), g)
		_own(_mi("Antenna%d" % k, _cyl(0.12, 10.0), _mat(Color(0.8, 0.8, 0.82)), Transform3D(Basis.IDENTITY, vp + Vector3(2, 8, 2))), g)
		_own(_mi("Warn%d" % k, _sphere(0.4, 8), _mat(Color(1, 0.1, 0.05), 0.3, 0.0, 3.0), Transform3D(Basis.IDENTITY, vp + Vector3(2, 13.2, 2))), g)
	# Fall off the roof and you go back to the checkpoint.
	_edge_catch("RoofFallL", _nd("roof_in", 25.0), _nd("descent", 10.0), -1.0, g, 30.0, 4.0, 30.0)
	_edge_catch("RoofFallR", _nd("roof_in", 25.0), _nd("descent", 10.0), 1.0, g, 30.0, 4.0, 30.0)
	# The skyline beyond.
	for k in 26:
		var a := rng.randf() * TAU
		var r := rng.randf_range(260, 420)
		var p := Vector3(180 + cos(a) * r, 0, -300 + sin(a) * r)
		if p.z > 200.0:
			continue
		var h := rng.randf_range(40, 120)
		var sz := Vector3(rng.randf_range(20, 40), h, rng.randf_range(20, 40))
		var xf := Transform3D(Basis.IDENTITY, p + Vector3(0, h * 0.5, 0))
		if not _box_clear(xf, sz, 4.0):
			continue    # it would stand on a road
		_own(_mi("Skyline%d" % k, _box(sz), _city_mat(k), xf), g)


func _descent() -> void:
	var g := _group("Descent")
	var concrete := _mat(Color(0.6, 0.6, 0.58), 0.9)
	# Support columns under the ramp.
	var d := _nd("descent", 20.0)
	var k := 0
	while d < _nd("hairpin", -30.0):
		var p: Vector3 = _frame(d)[0]
		if p.y > 6.0:
			_own(_mi("Column%d" % k, _box(Vector3(2.0, p.y, 2.0)), concrete, Transform3D(Basis.IDENTITY, Vector3(p.x, p.y * 0.5 - 0.6, p.z))), g)
		d += 20.0
		k += 1
	_edge_catch("RampFallL", _nd("descent", 10.0), _nd("hairpin", -60.0), -1.0, g, 7.0, 4.0, 30.0)
	_edge_catch("RampFallR", _nd("descent", 10.0), _nd("hairpin", -60.0), 1.0, g, 7.0, 4.0, 30.0)
	# (No "HAIRPIN!" sign any more: Rauel's notes. The chevrons stay.)
	for s: float in [-1.0, 1.0]:
		for c in 4:
			_own(_mi("Chevron", _box(Vector3(1.6, 2.0, 0.2)), _mat(Color(1, 0.3, 0.1), 0.4, 0.0, 1.2), _xform_on(_nd("hairpin", -18.0 + c * 6.0), s * (_width_at(_nd("hairpin")) * 0.5 + 2.0), 1.4)), g)


func _final_straight() -> void:
	var g := _group("FinalStraight")
	# West side all the way; the east side only once clear of the ramp.
	_line_buildings(_nd("hairpin", 60.0), _nd("sink", -30.0), 10.0, 14.0, 45.0, g, 30.0, 18.0, 300, [1.0])
	_line_buildings(_nd("mid_final", -120.0), _nd("sink", -30.0), 10.0, 14.0, 45.0, g, 30.0, 18.0, 500, [-1.0])
	# Trees and street lamps on the way home (none down in the cuttings).
	var tree_ok := func(x: float, z: float, _gy: float) -> bool:
		return z > -650.0 and z < 200.0 and x < 0.0 and _cutting_clear(x, z) > 6.0
	_trees(220, -340.0, -650.0, 0.0, 200.0, tree_ok, g, Color(0.2, 0.4, 0.13), Color(0.35, 0.55, 0.18), 8.0)
	var lot_ok := func(x: float, z: float, _gy: float) -> bool:
		return rng.randf() < 0.5
	_trees(200, 100.0, -200.0, 600.0, 200.0, lot_ok, g, Color(0.2, 0.4, 0.13), Color(0.35, 0.55, 0.18), 10.0)
	_behind_barriers(g)


## Behind the barriers on the way home (Oct 12, race tests: the autopilot
## player sat for 200 s at (-49, -9, 118), still showing 16 m/s, and a bot
## had to be reset there). Running wide out of the hairpin you could carry
## on past where the outside barrier starts again, then drive the whole
## final straight on the grass just behind it (nearer than the 4 m the
## off-track check allows) and down the cutting into the corner between
## the barrier, the bank and the portal: no way back onto the road, and
## nothing to fetch you. Now a strip behind both barriers, from where the
## outside one starts again all the way down to the portal, sends anyone
## who gets there (round the barrier's end, or over it) to the rescue
## drone. (An angled rail at the barrier's start, to steer a wide car back
## on, was tried and made a worse pocket: the road's edge stands 0.35 over
## the grass and the car can't climb it, so it wedged between the two.)
func _behind_barriers(g: Node) -> void:
	# Where the outside barrier starts again after the hairpin.
	var d0 := _nd("hairpin")
	while d0 < _nd("mid_final") and int(main_path.call("_barrier_mask_at", d0)) != 3:
		d0 += 0.5
	var d1 := _nd("crypt_in", -5.0)   # (the portal's front face, 5 before the mouth)
	# The strip: 0.3 to 4.7 m past each edge, from 2 m under the road to 6
	# over it (the cutting's banks rise beside it).
	var k := 0
	for side: float in [-1.0, 1.0]:
		var d := d0
		while d < d1:
			var dn := minf(d + 16.0, d1)
			var f: Array = _frame((d + dn) * 0.5)
			# (The widest the road gets along the piece, so it never laps
			# over the edge where the road narrows into the cutting.)
			var w := maxf(maxf(_width_at(d), _width_at(dn)), _width_at((d + dn) * 0.5))
			var fwd := Vector3((f[1] as Vector3).x, 0.0, (f[1] as Vector3).z).normalized()
			var c: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * side * (w * 0.5 + 2.5) + Vector3.UP * 2.0
			var zone := Area3D.new()
			zone.name = "BehindBarrier%d" % k
			zone.set_script(load("res://scripts/catch_zone.gd"))
			zone.set("size", Vector3(4.4, 8.0, dn - d + 0.5))
			zone.transform = Transform3D(Basis.looking_at(fwd, Vector3.UP), c)
			_own(zone, g)
			d = dn
			k += 1


# ---------------------------------------------------------------- underground
# Underground road (everything below the street) doesn't shape the ground
# the usual way: the cuttings are carved here instead, steep, and under the
# tunnels and the hall the ground is dropped out of the way (a lid of the
# same ground is laid back over the top, see _terrain).
func _bucket_roads() -> void:
	_buckets.clear()
	for s in _all_samples():
		if s.fill == 0 and s.gap == 1 and not _ground_follows(s):
			continue
		var p: Vector3 = s.p
		if p.y < -0.6:
			continue
		var key := Vector2i(floori(p.x / BUCKET), floori(p.z / BUCKET))
		if not _buckets.has(key):
			_buckets[key] = []
		_buckets[key].append(s)


func _ug_init() -> void:
	if not _ugb.is_empty():
		return
	for s in _all_samples():
		var p: Vector3 = s.p
		if p.y >= -0.6:
			continue
		var key := Vector2i(floori(p.x / BUCKET), floori(p.z / BUCKET))
		if not _ugb.has(key):
			_ugb[key] = []
		_ugb[key].append(s)


## [edge distance to the nearest cutting sample, that sample, edge distance
## to the nearest tunnel sample]. (99 = none near.)
func _ug_near(x: float, z: float) -> Array:
	_ug_init()
	var bx := floori(x / BUCKET)
	var bz := floori(z / BUCKET)
	var e1 := 99.0
	var s1: Dictionary = {}
	var e0 := 99.0
	for ix in range(bx - 1, bx + 2):
		for iz in range(bz - 1, bz + 2):
			var key := Vector2i(ix, iz)
			if not _ugb.has(key):
				continue
			for s in _ugb[key]:
				var p: Vector3 = s.p
				var e := Vector2(p.x - x, p.z - z).length() - float(s.w) * 0.5
				if s.fill == 1:
					if e < e1:
						e1 = e
						s1 = s
				elif e < e0:
					e0 = e
	return [e1, s1, e0]


## How far (x, z) is from the edge of a cutting's slopes (negative = in it).
func _cutting_clear(x: float, z: float) -> float:
	var near := _ug_near(x, z)
	if float(near[0]) >= 99.0:
		return 99.0
	var ry: float = (near[1].p as Vector3).y
	return float(near[0]) - (2.0 + absf(ry) * 1.3 + 3.0)


func _past_a(x: float, z: float) -> bool:
	return z >= MOUTH_A.z - 0.01 and Vector2(x - MOUTH_A.x, z - MOUTH_A.z).length() < 75.0

func _past_b(x: float, z: float) -> bool:
	return z <= MOUTH_B.z + 0.01 and Vector2(x - MOUTH_B.x, z - MOUTH_B.z).length() < 75.0

func _near_a(x: float, z: float) -> bool:
	return Vector2(x - MOUTH_A.x, z - MOUTH_A.z).length() < 40.0

func _near_b(x: float, z: float) -> bool:
	return Vector2(x - MOUTH_B.x, z - MOUTH_B.z).length() < 40.0


func _underground_post(x: float, z: float, h: float) -> float:
	var near := _ug_near(x, z)
	var key := Vector2i(roundi((x - GRID_X0) / CELL), roundi((z - GRID_Z0) / CELL))
	var on_grid := absf(GRID_X0 + key.x * CELL - x) < 0.01 and absf(GRID_Z0 + key.y * CELL - z) < 0.01
	var pa := _past_a(x, z)
	var pb := _past_b(x, z)
	var in_hall := HALL.grow(7.0).has_point(Vector2(x, z))
	var by_tunnel := float(near[2]) < 7.0 and (pa or not _near_a(x, z)) and (pb or not _near_b(x, z))
	if in_hall or by_tunnel:
		if on_grid:
			_deep[key] = maxf(h, -0.3)
		return -34.0
	if pa or pb:
		return h      # (the cuttings stop dead at the portals)
	if float(near[0]) < 99.0:
		var ry: float = (near[1].p as Vector3).y
		var e: float = near[0]
		var depth := maxf(h - ry, 0.0)
		var span := depth * 1.3 + 3.0
		var cut := ry - 0.35 if e < 2.0 else lerpf(ry - 0.35, h, smoothstep(0.0, 1.0, (e - 2.0) / span))
		h = minf(h, cut)
	return h


func _terrain() -> void:
	super()
	_surface = heights.duplicate()
	for key: Vector2i in _deep:
		_surface[key.y * nx + key.x] = _deep[key]
	_lid()


## The ground over the tunnels and the hall: the same ground (same shader,
## same heights it would have had), as its own mesh with its own collision.
func _lid() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var cells := 0
	for iz in nz - 1:
		for ix in nx - 1:
			var corners := [Vector2i(ix, iz), Vector2i(ix + 1, iz), Vector2i(ix, iz + 1), Vector2i(ix + 1, iz + 1)]
			var any := false
			for c: Vector2i in corners:
				if _deep.has(c):
					any = true
			if not any:
				continue
			var x0 := GRID_X0 + ix * CELL
			var z0 := GRID_Z0 + iz * CELL
			var cx := x0 + CELL * 0.5
			var cz := z0 + CELL * 0.5
			# (Not in front of a portal: the portal's own block covers that.)
			if _near_a(cx, cz) and z0 < MOUTH_A.z - 0.01:
				continue
			if _near_b(cx, cz) and z0 + CELL > MOUTH_B.z + 0.01:
				continue
			var v: Array[Vector3] = []
			for c: Vector2i in corners:
				v.append(Vector3(GRID_X0 + c.x * CELL, _surface[c.y * nx + c.x] + 0.06, GRID_Z0 + c.y * CELL))
			for tri in [[0, 1, 2], [1, 3, 2]]:
				for k: int in tri:
					var c: Vector2i = corners[k]
					var hl := _surface[c.y * nx + maxi(c.x - 1, 0)]
					var hr := _surface[c.y * nx + mini(c.x + 1, nx - 1)]
					var hd := _surface[maxi(c.y - 1, 0) * nx + c.x]
					var hu := _surface[mini(c.y + 1, nz - 1) * nx + c.x]
					st.set_normal(Vector3(hl - hr, 2.0 * CELL, hd - hu).normalized())
					st.set_uv(Vector2(c.x, c.y))
					st.add_vertex(v[k])
					faces.append(v[k])
			cells += 1
	if cells == 0:
		return
	var mat := ShaderMaterial.new()
	mat.shader = load(TERRAIN_SHADER)
	for k in TERRAIN_PARAMS:
		mat.set_shader_parameter(k, TERRAIN_PARAMS[k])
	var body := StaticBody3D.new()
	body.name = "GroundLid"
	body.set_meta("surface", TERRAIN_SURFACE)
	body.add_child(_mi("Ground", st.commit(), mat))
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	shape.backface_collision = true
	var cs := CollisionShape3D.new()
	cs.shape = shape
	body.add_child(cs)
	_own(body, _root)
	print("  ground lid: %d cells over the tunnels and the hall" % cells)


func _ground_at(x: float, z: float) -> float:
	if _surface.is_empty():
		return super(x, z)
	var fx := clampf((x - GRID_X0) / CELL, 0.0, nx - 1.001)
	var fz := clampf((z - GRID_Z0) / CELL, 0.0, nz - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx - ix
	var tz := fz - iz
	var h00 := _surface[iz * nx + ix]
	var h10 := _surface[iz * nx + ix + 1]
	var h01 := _surface[(iz + 1) * nx + ix]
	var h11 := _surface[(iz + 1) * nx + ix + 1]
	return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)


# The other two ways through the hall: north and south of the middle one.
func _side_roads() -> void:
	for side: float in [-1.0, 1.0]:
		var c: Array = []
		var z := 160.0 + side * 20.0
		_sp(c, -110, HALL_Y, 160.0 + side * 3.0, 12, 8, "", 0, 0, 0)
		_sp(c, -124, HALL_Y, 160.0 + side * 12.0, 12, 8, "", 0, 0, 0)
		_sp(c, -140, HALL_Y, z - side * 0.8, 12, 8, "", 0, 0, 0)
		_sp(c, -165, HALL_Y, z, 12, 8, "", 0, 0, 0)
		_sp(c, -225, HALL_Y, z, 12, 8, "", 0, 0, 0)
		_sp(c, -250, HALL_Y, z - side * 0.8, 12, 8, "", 0, 0, 0)
		_sp(c, -266, HALL_Y, 160.0 + side * 12.0, 12, 8, "", 0, 0, 0)
		_sp(c, -280, HALL_Y, 160.0 + side * 3.0, 12, 8, "", 0, 0, 0)
		var rec := _side_road("HallWay" + ("North" if side < 0 else "South"), c)
		rec.path.set("ai_follow", true)


# ---------------------------------------------------------------- the cuttings, tunnels and portals
func _cuttings_and_tunnels() -> void:
	var g := _group("Underground")
	var stone := _mat(Color(0.36, 0.33, 0.3), 0.95)
	var dark := _mat(Color(0.2, 0.18, 0.17), 0.95)
	# Tunnels: stone walls, a vault overhead, a floor under the road.
	for span in [[_nd("crypt_in", -6.0), _nd("hall_in", 2.0), "TunnelIn"], [_nd("hall_out", -2.0), _nd("crypt_out", 6.0), "TunnelOut"]]:
		var d0: float = span[0]
		var d1: float = span[1]
		_edge_walls(span[2] + "L", d0, d1, -1.0, 8.0, stone, g, 0.6, 1.2, 3.0, "stone")
		_edge_walls(span[2] + "R", d0, d1, 1.0, 8.0, stone, g, 0.6, 1.2, 3.0, "stone")
		_ceiling(span[2] + "Roof", d0, d1, 7.5, dark, g, 2.4, 1.0)
		_ceiling(span[2] + "Floor", d0, d1, -1.7, dark, g, 2.4, 1.0)   # (low: its flat pieces tilt past the road on the slopes)
		# Torches on the walls.
		var d := d0 + 10.0
		var k := 0
		while d < d1 - 6.0:
			var side := -1.0 if k % 2 == 0 else 1.0
			_torch(_xform_on(d, side * (_width_at(d) * 0.5 + 0.55), 4.2).origin, -(_frame(d)[2] as Vector3) * side, g, k % 2 == 0)
			d += 16.0
			k += 1
	_audio_zone("TunnelInSound", Vector3(-55, -10, 145), Vector3(60, 14, 60), ["echo", "hush"], g)
	_audio_zone("TunnelOutSound", Vector3(-370, -11, 180), Vector3(120, 14, 60), ["echo", "hush"], g)
	# The portals.
	_portal("PortalIn", MOUTH_A, 1.0, g)
	_portal("PortalOut", MOUTH_B, -1.0, g)
	# Kerb chevrons into the cutting, so you see it coming.
	var warn := _mat(Color(1, 0.3, 0.1), 0.4, 0.0, 1.2)
	for s: float in [-1.0, 1.0]:
		for c in 3:
			var d := _nd("sink", -20.0 + c * 8.0)
			_own(_mi("CutChevron", _box(Vector3(1.4, 1.6, 0.2)), warn, _xform_on(d, s * (_width_at(d) * 0.5 + 2.0), 1.2)), g)
	# Dark down there: lamps, torches and headlights.
	var dz := Area3D.new()
	dz.name = "UndergroundDark"
	dz.set_script(load("res://scripts/dark_zone.gd"))
	dz.set("size", Vector3(410, 15, 160))
	dz.set("ambient", 0.1)
	dz.set("sun", 0.04)
	dz.set("fade", 1.2)
	dz.position = Vector3(-228, -11.5, 172)
	_own(dz, g)


## A portal: a block of stone right across the end of a cutting (the ground
## grid's step down to the tunnel is inside it), with the tunnel mouth
## through it, an arch round that and the society's eye over it.
## `dir` = which way along z the tunnel goes from `m`.
func _portal(node_name: String, m: Vector3, dir: float, parent: Node) -> void:
	var g := _group(node_name, parent)
	var stone := _mat(Color(0.46, 0.43, 0.38), 0.95)
	var trim := _mat(Color(0.62, 0.58, 0.5), 0.9)
	var top := _ground_at(m.x + PORTAL_HALF + 4.0, m.z - dir * 8.0)
	top = maxf(top, 0.0) + 1.2
	var bottom := -36.0
	var hw := 8.0 + 0.6       # the tunnel's inside: road half width + the gap to the walls
	var hole_lo := m.y - 1.5
	var hole_hi := m.y + 7.5
	var z0 := m.z - dir * 5.0     # front face (cutting side)
	var z1 := m.z + dir * 0.4
	var zc := (z0 + z1) * 0.5
	var zs := absf(z1 - z0)
	var x0 := m.x - PORTAL_HALF
	var x1 := m.x + PORTAL_HALF
	for spec in [[x0, m.x - hw, bottom, top], [m.x + hw, x1, bottom, top], [m.x - hw, m.x + hw, hole_hi, top], [m.x - hw, m.x + hw, bottom, hole_lo]]:
		var w: float = spec[1] - spec[0]
		var h: float = spec[3] - spec[2]
		_solid_box("Block", Vector3(w, h, zs), Transform3D(Basis.IDENTITY, Vector3((spec[0] + spec[1]) * 0.5, (spec[2] + spec[3]) * 0.5, zc)), stone, g, "stone")
	# Arch trim, pilasters and a cornice on the face.
	var face_z := z0 - dir * 0.3
	for sx: float in [-1.0, 1.0]:
		_own(_mi("Pilaster", _box(Vector3(1.6, hole_hi - m.y + 0.8, 0.6)), trim, Transform3D(Basis.IDENTITY, Vector3(m.x + sx * (hw + 0.8), (m.y - 0.2 + hole_hi + 0.6) * 0.5, face_z))), g)
	_own(_mi("Lintel", _box(Vector3(hw * 2.0 + 3.2, 1.2, 0.7)), trim, Transform3D(Basis.IDENTITY, Vector3(m.x, hole_hi + 0.6, face_z))), g)
	_own(_mi("Cornice", _box(Vector3(PORTAL_HALF * 2.0 + 0.4, 0.6, 1.0)), trim, Transform3D(Basis.IDENTITY, Vector3(m.x, top - 0.3, z0 - dir * 0.2))), g)
	for k in 6:
		var rx := m.x + (-PORTAL_HALF + 4.0 + k * ((PORTAL_HALF * 2.0 - 8.0) / 5.0))
		if absf(rx - m.x) < hw + 3.0:
			continue
		_own(_mi("Rib", _box(Vector3(1.0, top - m.y + 1.0, 0.5)), trim, Transform3D(Basis.IDENTITY, Vector3(rx, (top + m.y - 1.0) * 0.5, face_z))), g)
	var facing := Vector3(0, 0, -dir)
	_eye_emblem(Vector3(m.x, hole_hi + 2.3, face_z - dir * 0.2), facing, 3.0, g, 2.0)
	for sx: float in [-1.0, 1.0]:
		_torch(Vector3(m.x + sx * (hw + 3.0), m.y + 4.0, face_z - dir * 0.4), facing, g, true)


## A wall torch: a bracket, a bowl and a flame, and a flickering light.
func _torch(pos: Vector3, facing: Vector3, parent: Node, with_light := true) -> void:
	var iron := _mat(Color(0.12, 0.11, 0.1), 0.6, 0.6)
	var b := Basis.looking_at(facing.normalized(), Vector3.UP)
	_own(_mi("TorchBracket", _box(Vector3(0.18, 0.18, 0.7)), iron, Transform3D(b, pos + facing.normalized() * 0.3 - Vector3(0, 0.25, 0))), parent)
	var bowl := pos + facing.normalized() * 0.6
	_own(_mi("TorchBowl", _cyl(0.32, 0.3, 0.18, 10), iron, Transform3D(Basis.IDENTITY, bowl)), parent)
	_own(_mi("TorchFlame", _sphere(1.0, 8), _mat(Color(1.0, 0.55, 0.15), 0.5, 0.0, 6.0), Transform3D(Basis.from_scale(Vector3(0.22, 0.45, 0.22)), bowl + Vector3(0, 0.45, 0))), parent)
	if with_light:
		var l := _light("TorchLight", bowl + Vector3(0, 0.8, 0) + facing.normalized() * 0.6, Color(1.0, 0.62, 0.32), 2.2, 16.0, parent)
		l.set_script(load("res://scripts/flicker_light.gd"))
		l.set("base", 2.2)


## The eye in the triangle, with rays: gold, `size` across, facing `facing`.
func _eye_emblem(pos: Vector3, facing: Vector3, size: float, parent: Node, glow := 1.0) -> Node3D:
	var g := Node3D.new()
	g.name = "Eye"
	g.transform = Transform3D(Basis.looking_at(-facing.normalized(), Vector3.UP), pos)
	_own(g, parent)
	var gold := _mat(Color(0.95, 0.72, 0.25), 0.35, 0.8, glow)
	var white := _mat(Color(0.95, 0.93, 0.85), 0.4, 0.0, glow * 0.6)
	var iris := _mat(Color(0.05, 0.12, 0.25), 0.3, 0.0, glow * 0.3)
	var pr := PrismMesh.new()
	pr.size = Vector3(size, size * 0.87, 0.18)
	_own(_mi("Triangle", pr, gold), g)
	var inner := PrismMesh.new()
	inner.size = Vector3(size * 0.78, size * 0.68, 0.2)
	_own(_mi("Inner", inner, _mat(Color(0.12, 0.08, 0.05), 0.8)), g)
	inner.size = Vector3(size * 0.78, size * 0.68, 0.2)
	g.get_node("Inner").position = Vector3(0, -size * 0.04, 0.02)
	_own(_mi("White", _sphere(1.0, 12), white, Transform3D(Basis.from_scale(Vector3(size * 0.2, size * 0.1, 0.06)), Vector3(0, -size * 0.1, 0.14))), g)
	_own(_mi("Iris", _sphere(1.0, 10), iris, Transform3D(Basis.from_scale(Vector3(size * 0.075, size * 0.075, 0.05)), Vector3(0, -size * 0.1, 0.2))), g)
	for k in 12:
		var a := TAU * k / 12.0
		var ray := _mi("Ray", _box(Vector3(size * 0.04, size * 0.45, 0.05)), gold)
		ray.transform = Transform3D(Basis(Vector3.BACK, a), Vector3(sin(-a), cos(a), 0.0) * size * 0.72 + Vector3(0, -size * 0.08, -0.08))
		_own(ray, g)
	return g


# ---------------------------------------------------------------- the hall
func _society_hall() -> void:
	var g := _group("SocietyHall")
	var stone := _mat(Color(0.42, 0.39, 0.35), 0.95)
	var marble := _mat(Color(0.78, 0.75, 0.7), 0.5)
	var floor_mat := _mat(Color(0.5, 0.46, 0.41), 0.75)
	var red := _mat(Color(0.42, 0.04, 0.05), 0.85)
	var gold := _mat(Color(0.95, 0.72, 0.25), 0.35, 0.8, 0.4)
	var cx := HALL.get_center().x
	var cz := HALL.get_center().y
	# The room: walls with openings where the road comes in and goes out,
	# the ceiling, and a floor flush with the roads.
	_hull("Walls", [Vector3(cx, (HALL_TOP + -36.0) * 0.5, cz), Vector3(HALL.size.x, HALL_TOP + 36.0, HALL.size.y)], stone, g, [], 8.5, false)
	# (Its top a little under the roads' so they always show on top.)
	_solid_box("HallFloor", Vector3(HALL.size.x, 2.0, HALL.size.y), Transform3D(Basis.IDENTITY, Vector3(cx, HALL_Y - 1.12, cz)), floor_mat, g, "stone")
	# A great mosaic under the eye: red with gold rings.
	for spec in [[17.0, -0.1, Color(0.75, 0.55, 0.2)], [15.5, -0.09, Color(0.42, 0.04, 0.05)], [9.0, -0.08, Color(0.75, 0.55, 0.2)], [8.0, -0.07, Color(0.1, 0.06, 0.06)]]:
		_own(_mi("Mosaic", _cyl(float(spec[0]), 0.02, -1.0, 48), _mat(spec[2], 0.5, 0.3), Transform3D(Basis.IDENTITY, Vector3(-195, HALL_Y + float(spec[1]) - 0.01, cz))), g)
	# Ceiling beams.
	var x := HALL.position.x + 7.0
	while x < HALL.end.x - 3.0:
		_own(_mi("Beam", _box(Vector3(1.4, 1.2, HALL.size.y)), _mat(Color(0.25, 0.2, 0.17), 0.9), Transform3D(Basis.IDENTITY, Vector3(x, HALL_TOP - 1.6, cz))), g)
		x += 14.0
	# The colonnades along both long walls, with banners and torches
	# between the columns.
	var k := 0
	x = HALL.position.x + 7.0
	while x < HALL.end.x - 3.0:
		for side: float in [-1.0, 1.0]:
			var wz := cz + side * (HALL.size.y * 0.5 - 3.0)
			_column(Vector3(x, HALL_Y - 0.12, wz), HALL_TOP - 2.2 - HALL_Y + 0.12, 1.0, marble, g)
			var mid := x + 7.0
			if mid < HALL.end.x - 4.0:
				var wall_z := cz + side * (HALL.size.y * 0.5 - 0.6)
				var facing := Vector3(0, 0, -side)
				if k % 2 == 0:
					_own(_mi("Banner", _box(Vector3(3.2, 6.5, 0.1)), red, Transform3D(Basis.IDENTITY, Vector3(mid, HALL_Y + 6.2, wall_z - side * 0.05))), g)
					_own(_mi("BannerHem", _box(Vector3(3.4, 0.3, 0.14)), gold, Transform3D(Basis.IDENTITY, Vector3(mid, HALL_Y + 9.4, wall_z - side * 0.08))), g)
					_eye_emblem(Vector3(mid, HALL_Y + 6.8, wall_z - side * 0.2), facing, 1.8, g, 0.6)
				else:
					_torch(Vector3(mid, HALL_Y + 5.0, wall_z), facing, g, k % 4 == 1)
				# Candles on the floor along the wall.
				_candle_cluster(Vector3(mid, HALL_Y - 0.12, wall_z - side * 1.4), 7, 1.4, g)
		x += 14.0
		k += 1
	# The two dividers between the three ways: raised daises with columns,
	# altars, candles and the society at its rites.
	for side: float in [-1.0, 1.0]:
		var dz := cz + side * 10.5
		var d0 := -246.0
		var d1 := -144.0
		_solid_box("Dais", Vector3(d1 - d0, 0.82, 5.4), Transform3D(Basis.IDENTITY, Vector3((d0 + d1) * 0.5, HALL_Y + 0.29, dz)), stone, g, "stone")
		_own(_mi("DaisTrim", _box(Vector3(d1 - d0 + 0.2, 0.12, 5.6)), gold, Transform3D(Basis.IDENTITY, Vector3((d0 + d1) * 0.5, HALL_Y + 0.72, dz))), g)
		for px: float in [-150.0, -172.0, -218.0, -240.0]:
			_column(Vector3(px, HALL_Y + 0.7, dz), HALL_TOP - 2.2 - HALL_Y - 0.7, 0.95, marble, g)
		for ax: float in [-161.0, -195.0, -229.0]:
			_altar(Vector3(ax, HALL_Y + 0.7, dz), side, g)
		# Pointed stone noses on both ends of the dais (Oct 8: cars cutting
		# the corner where the three ways split and join hit its square end
		# and the end columns and got stuck): they glance you off instead.
		for e: Array in [[d1, 1.0], [d0, -1.0]]:
			var x0: float = e[0]
			var dir: float = e[1]
			var nose := PackedVector3Array([Vector3(0, 0, -2.7), Vector3(0, 0, 2.7), Vector3(dir * 9.0, 0, 0),
				Vector3(0, 1.3, -2.7), Vector3(0, 1.3, 2.7), Vector3(dir * 9.0, 0.5, 0)])
			_hull_body("DaisNose", nose, Transform3D(Basis.IDENTITY, Vector3(x0, HALL_Y - 0.12, dz)), stone, g, "stone")
		# A kerb all round the dais so cars slide along it, not up onto it.
		for zs: float in [-1.0, 1.0]:
			var kerb := StaticBody3D.new()
			kerb.name = "DaisKerb"
			kerb.set_meta("surface", "stone")
			var ks := CollisionShape3D.new()
			var kb := BoxShape3D.new()
			kb.size = Vector3(d1 - d0, 1.6, 0.3)
			ks.shape = kb
			kerb.add_child(ks)
			kerb.position = Vector3((d0 + d1) * 0.5, HALL_Y + 0.68, dz + zs * 2.6)
			_own(kerb, g)
	# The eye over it all: it follows you.
	var eye := Node3D.new()
	eye.name = "AllSeeingEye"
	eye.set_script(load("res://scripts/watching_eye.gd"))
	eye.position = Vector3(-195, HALL_Y + 7.4, cz)
	_own(eye, g)
	var frame_gold := _mat(Color(1.0, 0.78, 0.3), 0.3, 0.9, 1.6)
	for k2 in 3:
		var a := TAU * k2 / 3.0
		var bar := _mi("Frame", _box(Vector3(0.35, 6.2, 0.35)), frame_gold)
		# A triangle standing up, seen from the east (the way cars come).
		var mid_pt := Vector3(0, cos(a + PI) * 1.8, sin(a + PI) * 1.8)
		bar.transform = Transform3D(Basis(Vector3.RIGHT, a + PI * 0.5), mid_pt)
		_own(bar, eye)
	var ball := Node3D.new()
	ball.name = "Ball"
	_own(ball, eye)
	_own(_mi("Eyeball", _sphere(1.3, 20), _mat(Color(0.97, 0.95, 0.9), 0.3, 0.0, 0.9)), ball)
	_own(_mi("Iris", _cyl(0.62, 0.1, -1.0, 24), _mat(Color(0.1, 0.35, 0.75), 0.3, 0.0, 1.5), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, -1.25))), ball)
	_own(_mi("Pupil", _cyl(0.28, 0.12, -1.0, 16), _mat(Color(0.01, 0.01, 0.02), 0.2), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, -1.31))), ball)
	var glow := _light("EyeGlow", Vector3(0, 0, 0), Color(1.0, 0.8, 0.45), 3.0, 26.0, eye)
	glow.set_script(load("res://scripts/flicker_light.gd"))
	glow.set("base", 3.0)
	glow.set("amount", 0.08)
	# Rays of light from it (soft, additive).
	var beam := _mat(Color(1.0, 0.8, 0.4, 0.06), 1.0, 0.0, 1.0)
	beam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam.cull_mode = BaseMaterial3D.CULL_DISABLED
	_own(_mi("EyeShaft", _cyl(0.8, 7.0, 6.0, 20), beam, Transform3D(Basis.IDENTITY, Vector3(0, -3.6, 0))), eye)
	# Big emblems on the long walls, facing the middle way.
	for side: float in [-1.0, 1.0]:
		_eye_emblem(Vector3(-195, HALL_Y + 6.5, cz + side * (HALL.size.y * 0.5 - 0.5)), Vector3(0, 0, -side), 6.0, g, 1.2)
	# The far walls: an emblem over each doorway.
	_eye_emblem(Vector3(HALL.end.x - 0.6, HALL_Y + 9.6, cz), Vector3(-1, 0, 0), 3.0, g, 1.2)
	_eye_emblem(Vector3(HALL.position.x + 0.6, HALL_Y + 9.6, cz), Vector3(1, 0, 0), 3.0, g, 1.2)
	# Chanting, and the room's echo.
	_sfx_loop("Chant", "res://assets/sfx/society_chant.wav", Vector3(-195, HALL_Y + 4.0, cz), 2.0, 34.0, g)
	_audio_zone("HallSound", Vector3(cx, HALL_Y + 5.0, cz), Vector3(HALL.size.x, 12.0, HALL.size.y), ["echo", "hush"], g)
	# Candlelight: a few warm lights down the hall (the altars have their own).
	for lx: float in [-115.0, -275.0]:
		for side: float in [-1.0, 1.0]:
			var l := _light("HallLight", Vector3(lx, HALL_Y + 4.0, cz + side * 22.0), Color(1.0, 0.6, 0.3), 2.0, 22.0, g)
			l.set_script(load("res://scripts/flicker_light.gd"))
			l.set("base", 2.0)


## A Roman column: plinth, fluted-looking shaft, capital. Solid.
func _column(base: Vector3, height: float, r: float, mat: Material, parent: Node) -> void:
	_solid_box("Plinth", Vector3(r * 2.7, 0.6, r * 2.7), Transform3D(Basis.IDENTITY, base + Vector3(0, 0.3, 0)), mat, parent, "stone")
	_own(_mi("Torus", _cyl(r * 1.15, 0.35, r * 1.15, 20), mat, Transform3D(Basis.IDENTITY, base + Vector3(0, 0.78, 0))), parent)
	_solid_cyl("Shaft", r, height - 1.9, base + Vector3(0, 0.95 + (height - 1.9) * 0.5, 0), mat, parent, r * 0.88)
	_own(_mi("Echinus", _cyl(r * 0.9, 0.5, r * 1.25, 20), mat, Transform3D(Basis.IDENTITY, base + Vector3(0, height - 0.85, 0))), parent)
	_own(_mi("Abacus", _box(Vector3(r * 2.8, 0.6, r * 2.8)), mat, Transform3D(Basis.IDENTITY, base + Vector3(0, height - 0.3, 0))), parent)


## An altar on a dais: a stone block with a red cloth, candles, a bowl of
## fire and two of the society in their robes.
func _altar(p: Vector3, side: float, parent: Node) -> void:
	var stone := _mat(Color(0.55, 0.52, 0.47), 0.9)
	var red := _mat(Color(0.5, 0.05, 0.06), 0.8)
	_solid_box("Altar", Vector3(3.4, 1.3, 2.0), Transform3D(Basis.IDENTITY, p + Vector3(0, 0.65, 0)), stone, parent, "stone")
	_own(_mi("AltarCloth", _box(Vector3(3.6, 0.08, 2.2)), red, Transform3D(Basis.IDENTITY, p + Vector3(0, 1.34, 0))), parent)
	_own(_mi("AltarRunner", _box(Vector3(0.9, 1.0, 2.24)), red, Transform3D(Basis.IDENTITY, p + Vector3(0, 0.85, 0))), parent)
	_own(_mi("FireBowl", _cyl(0.5, 0.35, 0.28, 12), _mat(Color(0.7, 0.55, 0.25), 0.4, 0.8), Transform3D(Basis.IDENTITY, p + Vector3(0, 1.55, 0))), parent)
	_own(_mi("Fire", _sphere(1.0, 8), _mat(Color(1.0, 0.5, 0.12), 0.5, 0.0, 7.0), Transform3D(Basis.from_scale(Vector3(0.35, 0.6, 0.35)), p + Vector3(0, 2.0, 0))), parent)
	_candle_cluster(p + Vector3(0, 1.38, 0), 8, 1.4, parent, 0.6)
	_candle_cluster(p + Vector3(0, 0.0, 0), 10, 2.6, parent, 1.0, 1.8)
	var l := _light("AltarLight", p + Vector3(0, 3.0, 0), Color(1.0, 0.58, 0.28), 2.6, 18.0, parent)
	l.set_script(load("res://scripts/flicker_light.gd"))
	l.set("base", 2.6)
	for sx: float in [-1.0, 1.0]:
		_cultist(p + Vector3(sx * 2.4, 0.0, 0.0), Vector3(-sx, 0, 0), parent)


## Candles round a spot: `n` of them within `r` (none closer than `inner`).
func _candle_cluster(c: Vector3, n: int, r: float, parent: Node, size := 1.0, inner := 0.0) -> void:
	var wax: Array = []
	var flames: Array = []
	for i in n:
		var a := rng.randf() * TAU
		var d := rng.randf_range(inner, maxf(r, inner + 0.3))
		var h := rng.randf_range(0.25, 0.8) * size
		var w := rng.randf_range(0.07, 0.13) * size
		var p := c + Vector3(cos(a) * d, 0.0, sin(a) * d)
		wax.append(Transform3D(Basis.from_scale(Vector3(w, h, w)), p + Vector3(0, h * 0.5, 0)))
		flames.append(Transform3D(Basis.from_scale(Vector3(0.05, 0.11, 0.05) * size), p + Vector3(0, h + 0.09 * size, 0)))
	_scatter("Candles", _cyl(1.0, 1.0, -1.0, 8), _mat(Color(0.92, 0.88, 0.75), 0.6), wax, [], parent, false)
	_scatter("Flames", _sphere(1.0, 6), _mat(Color(1.0, 0.65, 0.2), 0.5, 0.0, 8.0), flames, [], parent, false)


## One of the society: a hooded robe, face in shadow.
func _cultist(p: Vector3, facing: Vector3, parent: Node) -> void:
	var robe := _mat(Color(0.3, 0.03, 0.05), 0.9)
	var b := Basis.looking_at(facing.normalized(), Vector3.UP)
	_own(_mi("Robe", _cyl(0.72, 2.0, 0.3, 12), robe, Transform3D(b, p + Vector3(0, 1.0, 0))), parent)
	_own(_mi("Hood", _sphere(0.4, 10), robe, Transform3D(b, p + Vector3(0, 2.2, 0))), parent)
	_own(_mi("HoodTip", _cyl(0.02, 0.5, 0.3, 8), robe, Transform3D(b * Basis(Vector3.RIGHT, -0.5), p + Vector3(0, 2.5, 0) - facing.normalized() * 0.12)), parent)
	_own(_mi("Face", _sphere(0.26, 8), _mat(Color(0.02, 0.02, 0.02), 1.0), Transform3D(b, p + Vector3(0, 2.15, 0) + facing.normalized() * 0.2)), parent)
	_own(_mi("Sash", _box(Vector3(0.12, 1.4, 0.05)), _mat(Color(0.95, 0.72, 0.25), 0.35, 0.8, 0.3), Transform3D(b, p + Vector3(0, 1.4, 0) + facing.normalized() * 0.5)), parent)


# ---------------------------------------------------------------- time of day
func _sky_entry(sky: String, exposure: float, el: float, yaw: float, warmth: float, sun_energy: float, ambient: float, fog: Color, haze: float, night := false, sun_color := Color(0, 0, 0, 0)) -> Dictionary:
	var info: Dictionary = SKIES[sky]
	var az := 180.0 - yaw
	var col: Color = sun_color if sun_color.a > 0.0 else (info.sun as Color).lerp(Color(1.0, 0.74, 0.46), warmth)
	var clip := float(info.get("clip", -90.0))
	var e := {"sky": sky, "exposure": exposure, "sky_rot": deg_to_rad(float(info.u) * 360.0 - az),
		"sun_rot": Vector3(-el, yaw, 0), "sun_color": col, "sun_energy": sun_energy,
		"ambient": ambient, "fog": fog, "haze": haze, "night": night,
		"clip": clip, "ground": info.get("ground", Color(0.15, 0.15, 0.15))}
	if clip > -90.0:
		e["band"] = _sky_band("res://assets/skies/%s.exr" % sky, clip)
	return e


## Morning, afternoon, night (SkyCycle). The switch happens in the hall.
func _sky_cycle() -> void:
	var sc := Node.new()
	sc.name = "SkyCycle"
	sc.set_script(load("res://scripts/sky_cycle.gd"))
	var laps: Array[Dictionary] = [
		_sky_entry("table_mountain_2_puresky", 1.2, 14.0, SUN.rot.y, 0.5, 1.9, 0.6, SKY.horizon, 0.0008),
		_sky_entry("rural_asphalt_road", 1.0, 45.3, 205.0, 0.2, 2.0, 0.65, Color(0.78, 0.84, 0.92), 0.0007),
		_sky_entry("qwantani_moonrise_puresky", 0.28, 32.0, 290.0, 0.0, 0.55, 0.3, Color(0.06, 0.08, 0.14), 0.0011, true, Color(0.6, 0.7, 1.0)),
	]
	sc.set("laps", laps)
	_own(sc, _root)
	var sw := Area3D.new()
	sw.name = "SkySwitch"
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(10, 10, HALL.size.y)
	cs.shape = box
	sw.add_child(cs)
	sw.position = Vector3(-200, HALL_Y + 3.0, HALL.get_center().y)
	_own(sw, _root)
	sc.set("switch_area", NodePath("../SkySwitch"))


## At night the city lights up: every window band glows, and the street
## lamps come on. (Shown and hidden by SkyCycle.)
func _night_lights() -> void:
	var g := _group("NightLights")
	g.add_to_group("night_only", true)
	g.visible = false
	if not _night_win.is_empty():
		var colors: Array = []
		for i in _night_win.size():
			colors.append(Color(1.0, 0.85, 0.55).lerp(Color(0.75, 0.85, 1.0), rng.randf() * 0.6) * rng.randf_range(0.5, 1.0))
		var m := _vertex_color_mat(0.5)
		m.emission_enabled = true
		m.emission_energy_multiplier = 2.2
		m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		m.emission = Color(1, 1, 1)
		_scatter("Windows", _box(Vector3.ONE), m, _night_win, colors, g, false)
	# Street lamps along the main road at street level: poles always, the
	# heads lit at night.
	var poles: Array = []
	var heads: Array = []
	var d := 0.0
	var k := 0
	while d < road_len:
		var f := _frame(d)
		var p: Vector3 = f[0]
		if p.y > -0.5 and p.y < 2.0:
			var side := -1.0 if k % 2 == 0 else 1.0
			var r: Vector3 = f[2]
			var q := p + r * side * (_width_at(d) * 0.5 + 1.6)
			var gy := _ground_at(q.x, q.z)
			if _box_clear(Transform3D(Basis.IDENTITY, Vector3(q.x, gy + 3.5, q.z)), Vector3(0.6, 7.0, 0.6), 0.6):
				poles.append(Transform3D(Basis.from_scale(Vector3(0.16, 7.0, 0.16)), Vector3(q.x, gy + 3.5, q.z)))
				var yaw := atan2(-r.x * side, -r.z * side)
				heads.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(0.45, 0.22, 1.4)), Vector3(q.x, gy + 7.0, q.z) - r * side * 0.6))
		d += 34.0
		k += 1
	var street := _group("StreetLamps")
	_scatter("LampPoles", _cyl(1.0, 1.0, -1.0, 8), _mat(Color(0.25, 0.26, 0.28), 0.5, 0.6), poles, [], street)
	var day_heads := _group("DayHeads", street)
	day_heads.add_to_group("day_only", true)
	_scatter("LampHeads", _box(Vector3.ONE), _mat(Color(0.8, 0.8, 0.78), 0.4, 0.2), heads, [], day_heads, false)
	_scatter("LampHeads", _box(Vector3.ONE), _mat(Color(1.0, 0.85, 0.55), 0.4, 0.0, 6.0), heads, [], g, false)


## Lap 3 (night): fireworks over the city from the parking-garage spiral to
## the end of the race, seen through the gaps between its pillars.
func _fireworks() -> void:
	var a := Area3D.new()
	a.name = "FireworksTrigger"
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(HELIX_R * 2.0 + 20.0, ROOF_Y - 58.0, HELIX_R * 2.0 + 20.0)
	cs.shape = box
	a.add_child(cs)
	a.position = Vector3(HELIX_C.x, (ROOF_Y + 58.0) * 0.5, HELIX_C.y)
	_own(a, _root)
	var fw := Node3D.new()
	fw.name = "Fireworks"
	fw.set_script(load("res://scripts/fireworks_show.gd"))
	fw.set("trigger", NodePath("../FireworksTrigger"))
	fw.set("center", Vector3(HELIX_C.x, 0, HELIX_C.y))
	_own(fw, _root)


# ---------------------------------------------------------------- concept
var _glass_m: StandardMaterial3D
var _trim_m: StandardMaterial3D


func _concept() -> void:
	var g := _group("Concept")
	_glass_m = _mat(Color(0.2, 0.27, 0.36), 0.12, 0.45)
	_trim_m = _mat(Color(0.93, 0.9, 0.84), 0.6)
	for i in _bldgs.size():
		var b: Array = _bldgs[i]
		_dress_building(b[0], b[1], i, b.size() > 3 and bool(b[3]))
	for h in _halls:
		_dress_hall(h[0], h[1])
	_churches()
	_clock_tower(g)
	_great_tower(g)
	_harbor_dress()
	_flush_parts(g)


## A street building: rows of framed windows on the street face (each lit
## at night), a cornice, a shopfront with an awning on some, and a water
## tank or vents on the roof.
func _dress_building(bx: Transform3D, size: Vector3, i: int, road_on_roof := false) -> void:
	var b := bx.basis
	var front := bx.origin + b.z * (size.z * 0.5)
	var base_y := bx.origin.y - size.y * 0.5
	var top_y := bx.origin.y + size.y * 0.5
	var cols := maxi(2, int(size.x / 3.4))
	var floors := int((size.y - 6.0) / 4.0)
	for fl in floors:
		var y := base_y + 6.5 + fl * 4.0
		if y > top_y - 2.0:
			break
		for c in cols:
			var x := -size.x * 0.5 + size.x * (c + 0.5) / cols
			var p := front + b.x * x + Vector3(0, y - front.y, 0)
			_part(_box(Vector3(1.5, 2.2, 0.06)), _glass_m, Transform3D(b, p + b.z * 0.04))
			_part(_box(Vector3(1.9, 0.22, 0.3)), _trim_m, Transform3D(b, p + b.z * 0.12 - Vector3(0, 1.2, 0)))
			_part(_box(Vector3(1.9, 0.3, 0.2)), _trim_m, Transform3D(b, p + b.z * 0.1 + Vector3(0, 1.25, 0)))
			_night_win.append(Transform3D(b.scaled(Vector3(1.4, 2.0, 0.05)), p + b.z * 0.09))
	# Cornice.
	_part(_box(Vector3(size.x + 0.8, 0.8, 1.0)), _trim_m, Transform3D(b, Vector3(front.x, top_y - 0.3, front.z)))
	# Shopfront and awning on every other building.
	if i % 2 == 0:
		var sp := Vector3(front.x, base_y + 3.4, front.z)
		_part(_box(Vector3(size.x - 3.0, 2.6, 0.06)), _mat(Color(1.0, 0.86, 0.6), 0.2, 0.0, 0.7), Transform3D(b, sp + b.z * 0.04))
		var awn := PrismMesh.new()
		awn.size = Vector3(1.8, 0.9, size.x - 2.4)   # (high edge on the wall, sloping out)
		awn.left_to_right = 0.0
		_part(awn, _mat(Color(0.1, 0.36, 0.22), 0.7), Transform3D(b * Basis(Vector3.UP, -PI * 0.5), sp + b.z * 0.95 + Vector3(0, 1.9, 0)))
	# Roof clutter (not on the buildings the rooftop run drives across: Oct
	# 11, Rauel found "this water tower in the middle of the road").
	var roof := Vector3(bx.origin.x, top_y, bx.origin.z)
	# (Nov 27, Rauel: "This one is an obstruction" - a vent box on a roof
	# the road crosses near the descent. None where a road runs.)
	var tank_at := roof + b.x * size.x * 0.2
	var box_at := roof - b.x * size.x * 0.2 + Vector3(0, 0.9, 0)
	if road_on_roof:
		pass
	elif i % 4 == 1 and _road_near(tank_at, 3.5):
		print("roof tank skipped (road): ", tank_at)
	elif i % 4 == 3 and _road_near(box_at, 2.5):
		print("roof box skipped (road): ", box_at)
	elif i % 4 == 1:
		var wood := _mat(Color(0.45, 0.32, 0.22), 0.9)
		var tp := tank_at
		for lx: float in [-1.0, 1.0]:
			for lz: float in [-1.0, 1.0]:
				_part(_box(Vector3(0.2, 3.0, 0.2)), _trim_m, Transform3D(b, tp + b.x * lx * 1.4 + b.z * lz * 1.4 + Vector3(0, 1.5, 0)))
		_part(_cyl(2.0, 3.6, 2.0, 12), wood, Transform3D(Basis.IDENTITY, tp + Vector3(0, 4.8, 0)))
		_part(_cyl(2.1, 1.2, 0.2, 12), wood, Transform3D(Basis.IDENTITY, tp + Vector3(0, 7.2, 0)))
	elif i % 4 == 3:
		_part(_box(Vector3(3.0, 1.8, 2.4)), _mat(Color(0.7, 0.71, 0.72), 0.4, 0.6), Transform3D(b, box_at))


## The lowest road over `p` (within `r` of its edge, at least 1 m up), or
## a long way up if none.
func _road_above(p: Vector3, r: float) -> float:
	var best := p.y + 1000.0
	for sm in _all_samples():
		var q: Vector3 = sm.p
		if q.y < p.y + 1.0 or q.y >= best:
			continue
		if Vector2(q.x - p.x, q.z - p.z).length() < float(sm.w) * 0.5 + r:
			best = q.y
	return best


## Is any road (elevated ones too: _box_clear skips those) within `r` of
## the edge of the road near `p`, about level with it?
func _road_near(p: Vector3, r: float) -> bool:
	for sm in _all_samples():
		var q: Vector3 = sm.p
		if absf(q.y - p.y) > 6.0:
			continue
		if Vector2(q.x - p.x, q.z - p.z).length() < float(sm.w) * 0.5 + r:
			return true
	return false


## A university hall: tall pointed windows in rows, a stone string course.
func _dress_hall(bx: Transform3D, size: Vector3) -> void:
	var b := bx.basis
	var front := bx.origin + b.z * (size.z * 0.5)
	var base_y := bx.origin.y - size.y * 0.5
	var dark := _mat(Color(0.16, 0.18, 0.24), 0.2, 0.3)
	for row in 2:
		var y := base_y + 12.0 + row * 8.0
		if y > base_y + size.y - 4.0:
			continue
		for c in 4:
			var p := front + b.x * (-7.5 + c * 5.0) + Vector3(0, y - front.y, 0)
			_part(_box(Vector3(1.8, 3.6, 0.06)), dark, Transform3D(b, p + b.z * 0.04))
			var tip := PrismMesh.new()
			tip.size = Vector3(1.8, 1.2, 0.06)
			_part(tip, dark, Transform3D(b, p + b.z * 0.04 + Vector3(0, 2.4, 0)))
			_night_win.append(Transform3D(b.scaled(Vector3(1.6, 3.4, 0.05)), p + b.z * 0.09))
		_part(_box(Vector3(size.x + 0.4, 0.4, 0.5)), _trim_m, Transform3D(b, Vector3(front.x, y - 2.4, front.z)))


## A brick clock tower on the Green, a clock on each face, a slate spire.
func _clock_tower(g: Node) -> void:
	var c := Vector3(260, 0, -20)
	var p := c + Vector3(30, 0, -22)
	if _road_clear(p.x, p.z) < 8.0:
		p = c + Vector3(-30, 0, -22)
	if _road_clear(p.x, p.z) < 8.0:
		return
	var gy := _ground_at(p.x, p.z)
	p.y = gy
	_solid_box("ClockTower", Vector3(7, 30, 7), Transform3D(Basis.IDENTITY, p + Vector3(0, 15, 0)), _city_mat(0), g)
	_part(_box(Vector3(8.0, 1.0, 8.0)), _trim_m, Transform3D(Basis.IDENTITY, p + Vector3(0, 30.5, 0)))
	_part(_box(Vector3(6.0, 5.0, 6.0)), _trim_m, Transform3D(Basis.IDENTITY, p + Vector3(0, 33.5, 0)))
	_part(_cyl(4.6, 9.0, 0.0, 4), _mat(Color(0.25, 0.27, 0.32), 0.6), Transform3D(Basis(Vector3.UP, PI * 0.25), p + Vector3(0, 40.5, 0)))
	_part(_cyl(0.12, 3.0, 0.05, 6), _mat(Color(0.9, 0.7, 0.25), 0.3, 0.8), Transform3D(Basis.IDENTITY, p + Vector3(0, 46.5, 0)))
	var black := _mat(Color(0.05, 0.05, 0.05), 0.5)
	for k in 4:
		var n := Vector3(cos(k * PI * 0.5), 0, sin(k * PI * 0.5))
		var fb := Basis.looking_at(-n, Vector3.UP)
		var cp := p + Vector3(0, 26.0, 0) + n * 3.56
		_part(_cyl(2.0, 0.1, 2.0, 20), _mat(Color(0.97, 0.95, 0.88), 0.4, 0.0, 0.4), Transform3D(fb * Basis(Vector3.RIGHT, PI * 0.5), cp))
		_part(_box(Vector3(0.18, 1.6, 0.06)), black, Transform3D(fb * Basis(Vector3.BACK, 0.4), cp + n * 0.08 + Vector3(0, 0.6, 0)))
		_part(_box(Vector3(0.18, 1.1, 0.06)), black, Transform3D(fb * Basis(Vector3.BACK, -1.6), cp + n * 0.08 + Vector3(0.35, 0.2, 0).rotated(Vector3.UP, -k * PI * 0.5)))
		for y: float in [8.0, 16.0]:
			_part(_box(Vector3(1.2, 2.6, 0.06)), _glass_m, Transform3D(fb, p + Vector3(0, y, 0) + n * 3.53))


## The university's great Gothic tower, standing over the campus climb.
func _great_tower(g: Node) -> void:
	var stone := _blocks(Color(0.72, 0.68, 0.6), Color(0.64, 0.6, 0.53), Color(0.5, 0.47, 0.42), Vector2(1.2, 0.6), 0.05)
	var dark := _mat(Color(0.16, 0.18, 0.24), 0.2, 0.3)
	for off: float in [60.0, -60.0, 100.0]:
		var p := _beside("campus", 0.0, off)
		if _road_clear(p.x, p.z) < 18.0:
			continue
		var gy := _ground_at(p.x, p.z)
		p.y = gy
		var xf := Transform3D(Basis.IDENTITY, p + Vector3(0, 28, 0))
		if not _box_clear(xf, Vector3(14, 56, 14), 2.0):
			continue
		_solid_box("GreatTower", Vector3(14, 56, 14), xf, stone, g)
		_part(_box(Vector3(11, 14, 11)), stone, Transform3D(Basis.IDENTITY, p + Vector3(0, 63, 0)))
		for cx: float in [-1.0, 1.0]:
			for cz: float in [-1.0, 1.0]:
				var q := p + Vector3(cx * 6.5, 0, cz * 6.5)
				_part(_box(Vector3(2.2, 74, 2.2)), stone, Transform3D(Basis.IDENTITY, q + Vector3(0, 37, 0)))
				_part(_cyl(1.3, 6.0, 0.0, 4), _mat(Color(0.35, 0.36, 0.4), 0.7), Transform3D(Basis(Vector3.UP, PI * 0.25), q + Vector3(0, 77, 0)))
		for k in 4:
			var n := Vector3(cos(k * PI * 0.5), 0, sin(k * PI * 0.5))
			var fb := Basis.looking_at(-n, Vector3.UP)
			for y: float in [20.0, 36.0, 62.0]:
				var wp := p + Vector3(0, y, 0) + n * (7.04 if y < 56.0 else 5.54)
				_part(_box(Vector3(2.4, 7.0, 0.06)), dark, Transform3D(fb, wp))
				var tip := PrismMesh.new()
				tip.size = Vector3(2.4, 2.0, 0.06)
				_part(tip, dark, Transform3D(fb, wp + Vector3(0, 4.5, 0)))
		return


## The harbor: granite at the foot of the seawall, wooden piers on posts,
## sailboats and red buoys out on the water.
func _harbor_dress() -> void:
	var granite := ShaderMaterial.new()
	granite.shader = load("res://shaders/granite.gdshader")
	var rocks := [_boulder_mesh(9101), _boulder_mesh(9102), _chunk_mesh(9103)]
	for i in 60:
		var x := -335.0 + i * 8.3 + rng.randf_range(-2.0, 2.0)
		var s := rng.randf_range(1.6, 3.2)
		_part(rocks[i % rocks.size()], granite, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * 0.7, s)), Vector3(x, -1.9, 264.5 + rng.randf_range(0.0, 2.0))))
	var wood := _mat(Color(0.48, 0.34, 0.22), 0.9)
	var white := _mat(Color(0.97, 0.97, 0.95), 0.4)
	var sail := _mat(Color(0.98, 0.97, 0.94), 0.8)
	sail.cull_mode = BaseMaterial3D.CULL_DISABLED
	var red := _mat(Color(0.9, 0.15, 0.15), 0.5)
	for k in 5:
		var px := -300.0 + k * 52.0
		if absf(px + 110.0) < 20.0:
			continue   # (the bridge towers)
		_part(_box(Vector3(4.0, 0.4, 26.0)), wood, Transform3D(Basis.IDENTITY, Vector3(px, 0.2, 276.0)))
		for j in 5:
			for sd: float in [-1.0, 1.0]:
				_part(_cyl(0.22, 3.2, 0.22, 6), wood, Transform3D(Basis.IDENTITY, Vector3(px + sd * 1.8, -1.2, 265.0 + j * 5.5)))
		for sd: float in [-1.0, 1.0]:
			if rng.randf() < 0.7:
				var bp := Vector3(px + sd * 6.0, -1.5, 278.0 + rng.randf_range(-6.0, 6.0))
				_part(_box(Vector3(2.4, 1.1, 8.0)), white, Transform3D(Basis.IDENTITY, bp + Vector3(0, 0.4, 0)))
				_part(_cyl(0.09, 10.0, 0.07, 6), white, Transform3D(Basis.IDENTITY, bp + Vector3(0, 5.6, 0)))
				var tri := PrismMesh.new()
				tri.size = Vector3(0.05, 8.5, 4.4)
				tri.left_to_right = 0.0
				_part(tri, sail, Transform3D(Basis.IDENTITY, bp + Vector3(0, 5.6, 2.2)))
	for i in 10:
		var bp := Vector3(rng.randf_range(-320.0, 200.0), -1.5, rng.randf_range(300.0, 380.0))
		_part(_cyl(0.5, 1.6, 0.05, 8), red, Transform3D(Basis.IDENTITY, bp + Vector3(0, 0.6, 0)))


## The three churches on the Green: tall arched windows down the sides,
## a door and a round window on the front, a clock on the brick one.
func _churches() -> void:
	var c := Vector3(260, 0, -20)
	var dark := _mat(Color(0.18, 0.2, 0.28), 0.2, 0.3)
	var door := _mat(Color(0.35, 0.18, 0.12), 0.7)
	for k in 3:
		var p := c + Vector3(-24 + k * 24, 0, 18)
		for sx: float in [-1.0, 1.0]:
			for j in 3:
				var wp := p + Vector3(sx * 7.04, 6.0, -6.0 + j * 6.0)
				var fb := Basis.looking_at(Vector3(-sx, 0, 0), Vector3.UP)
				_part(_box(Vector3(1.6, 4.4, 0.06)), dark, Transform3D(fb, wp))
				_part(_cyl(0.8, 0.06, 0.8, 10), dark, Transform3D(fb * Basis(Vector3.RIGHT, PI * 0.5), wp + Vector3(0, 2.2, 0)))
		# Front (the tower side faces -z).
		var fb2 := Basis.looking_at(Vector3(0, 0, 1), Vector3.UP)
		_part(_box(Vector3(2.4, 4.0, 0.08)), door, Transform3D(fb2, p + Vector3(3.6, 2.0, -11.04)))
		_part(_box(Vector3(2.4, 4.0, 0.08)), door, Transform3D(fb2, p + Vector3(-3.6, 2.0, -11.04)))
		_part(_cyl(1.4, 0.08, 1.4, 16), dark, Transform3D(fb2 * Basis(Vector3.RIGHT, PI * 0.5), p + Vector3(4.2, 9.0, -11.04)))
		_part(_box(Vector3(5.4, 0.4, 5.4)), _trim_m, Transform3D(Basis.IDENTITY, p + Vector3(0, 22.2, -9)))
		_part(_box(Vector3(1.0, 3.0, 0.08)), dark, Transform3D(fb2, p + Vector3(0, 18.0, -11.54)))
