extends "res://tools/track_kit.gd"
## Track: Elm City Spiral (New Haven, CT), from the Connecticut track bible.
## POINT TO POINT. Long Wharf → under the blue bridge → the downtown grid
## → round the Green (three churches) → the food district → the steep
## university climb → the service entrance and loading area → the interior
## spiral round an atrium → the glass connector over the street → old
## corridors → the parking helix (three turns, one long drift) → the
## rooftop run → the steep descent ramp → a brutal hairpin → the long final
## straight back toward the harbor.
## Run: godot --headless --path . --script res://tools/build_elm_city.gd

const SPIRAL_C := Vector2(430, -280)
const SPIRAL_R := 20.0
const HELIX_C := Vector2(215, -338)
const HELIX_R := 28.0
const ROOF_Y := 98.0


func _configure() -> void:
	OUT = "res://scenes/tracks/elm_city_spiral.tscn"
	TRACK_ID = "elm_city_spiral"
	TRACK_NAME = "Elm City Spiral"
	MUSIC = "elm_city"
	LAPS = 0
	KILL_HEIGHT = -6.0
	GRID_X0 = -380.0
	GRID_Z0 = -720.0
	GRID_X1 = 620.0
	GRID_Z1 = 420.0
	TERRAIN_PARAMS = {"volcano": Vector2(9999, 9999), "lake": Vector3(-40, 520, 260), "gravel_zone": Vector4(0, 0, 0, 0)}
	SKY = {"top": Color(0.32, 0.5, 0.8), "horizon": Color(0.8, 0.85, 0.9), "ground": Color(0.3, 0.3, 0.3)}
	SUN = {"color": Color(1.0, 0.94, 0.85), "energy": 1.2, "rot": Vector3(-42, 160, 0)}
	LOOK = {"sky": "qwantani_dusk_2_puresky", "warmth": 0.6, "haze": 0.0008, "nature": true, "kerbs": true}
	CHECKPOINTS = ["start", "downtown", "green", "campus", "loading", "spiral_top", "corridor", "helix_top", "roof_end", "hairpin", "mid_final", "finish"]
	PADS = [["wharf", 0.0, 0.0], ["bridge", 30.0, 4.0], ["green", 0.0, 0.0], ["food", 0.0, 0.0], ["campus", -20.0, 0.0], ["roof", 0.0, 0.0], ["descent", 40.0, 0.0], ["hairpin", 50.0, 0.0], ["mid_final", -120.0, 0.0], ["mid_final", 60.0, 0.0]]
	ITEM_ROWS = [[0, 1, 0.45], [1, 2, 0.65], [2, 3, 0.3], [7, 8, 0.5], [9, 10, 0.4], [10, 11, 0.3]]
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
	_pt(-42, 0, 0, 26, 0)
	_pt(-40, 0, 110, 26, 0, "finish")
	_pt(-40, 0, 150, 24, 0)
	_pt(-30, 0, 178, 22, 0, "end")


# ---------------------------------------------------------------- ground
func _base_height(x: float, z: float) -> float:
	# The campus hill the university and the complex sit on.
	var hx := (x - 450.0) / 130.0
	var hz := (z + 250.0) / 130.0
	var h := 34.0 * exp(-(hx * hx + hz * hz) * 1.3)
	# The harbor: the ground drops away south of the wharf.
	h = lerpf(h, -8.0, smoothstep(262.0, 285.0, z))
	return h

func _ground_post(x: float, z: float, h: float, dmin: float, nearest: Dictionary) -> float:
	if nearest.is_empty():
		return h
	# Elevated roads (fill 0) don't drag the ground up to them.
	if nearest.fill == 0 and (nearest.p as Vector3).y > _base_height(x, z) + 4.0:
		return minf(h, _base_height(x, z))
	return h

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


func _city_mat(i: int) -> StandardMaterial3D:
	var cols := [Color(0.62, 0.6, 0.58), Color(0.55, 0.36, 0.28), Color(0.75, 0.72, 0.65), Color(0.4, 0.45, 0.5), Color(0.68, 0.55, 0.42), Color(0.5, 0.52, 0.55)]
	return _mat(cols[i % cols.size()], 0.85)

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
			# Windows: a lit band on the street face.
			for b in int(h / 6.0):
				_own(_mi("Win", _box(Vector3(step - 4.0, 1.4, 0.1)), _mat(Color(0.7, 0.8, 0.9), 0.15, 0.4), Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, gy + 4.0 + b * 6.0, p.z) + face * (depth * 0.5 + 0.06))), parent)
			i += 1
		d += step


func _harbor() -> void:
	var g := _group("Harbor")
	var water := ShaderMaterial.new()
	water.shader = load("res://shaders/water.gdshader")
	var q := PlaneMesh.new()
	q.size = Vector2(1400, 600)
	_own(_mi("HarborWater", q, water, Transform3D(Basis.IDENTITY, Vector3(100, -1.5, 560))), g)
	# Seawall, warehouses, trucks, a food truck, distant cranes.
	_own(_mi("Seawall", _box(Vector3(560, 2.5, 2)), _mat(Color(0.5, 0.5, 0.5)), Transform3D(Basis.IDENTITY, Vector3(-120, 0.25, 262))), g)
	for i in 6:
		var x := -330.0 + i * 50.0
		_solid_box("Warehouse%d" % i, Vector3(40, 14, 26), Transform3D(Basis.IDENTITY, Vector3(x, 7, 190)), _mat(Color(0.55, 0.3 + i * 0.03, 0.25)), g)
	for i in 3:
		_solid_box("Truck%d" % i, Vector3(3, 4, 9), Transform3D(Basis(Vector3.UP, 1.4), Vector3(-260.0 + i * 70.0, 2, 210)), _mat(FUN[i]), g)
	_solid_box("FoodTruck", Vector3(3, 3.5, 7), Transform3D(Basis(Vector3.UP, 0.1), Vector3(-170, 1.75, 252)), _mat(Color(0.95, 0.85, 0.2)), g)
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
	_label("ELM CITY SPIRAL · START", (sf[0] as Vector3) + Vector3(0, 8, 0) - (sf[1] as Vector3) * 0.2, -(sf[1] as Vector3), 100, Color(1, 0.85, 0.3), g)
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
	_solid_box("DeliveryVan", Vector3(3.0, 3.2, 7.0), van, _mat(Color(0.95, 0.95, 0.95)), g)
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
	var stone := _mat(Color(0.62, 0.58, 0.5), 0.95)
	var dark := _mat(Color(0.45, 0.42, 0.38), 0.95)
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
	_solid_box("StoppedBus", Vector3(3.4, 3.6, 12.0), bus, _mat(Color(0.15, 0.3, 0.6), 0.4, 0.2), g)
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
			_own(_mi("Vending%d" % k, _box(Vector3(1.6, 3.0, 1.0)), _mat(FUN[k % FUN.size()], 0.4, 0.0, 0.6), _xform_on(d, -(_width_at(d) * 0.5 - 0.3), 1.5)), g)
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
		_solid_box("Traffic%d" % t, Vector3(2.4, 1.8, 5), Transform3D(Basis.IDENTITY, _on_ground(355.0 + (t % 2) * 4.0, -300.0 + t * 22.0, 0.9)), _mat(FUN[t % FUN.size()], 0.4, 0.3), g)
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
		_solid_box("Pillar%d" % k, Vector3(1.2, 11.0, 1.2), Transform3D(Basis.IDENTITY, p + Vector3(0, 5.5, 0)), concrete, g)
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
			_solid_box("Parked%d" % k, Vector3(2.4, 1.6, 4.6), _xform_on(d, _width_at(d) * 0.5 + 2.0, 0.8), _mat(FUN[k % FUN.size()], 0.4, 0.3), g)
		d += 7.0
		k += 1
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
	_label("HAIRPIN!", _xform_on(_nd("hairpin", -60.0), 0.0, 7.0).origin, -(_frame(_nd("hairpin", -60.0))[1] as Vector3), 160, Color(1, 0.3, 0.2), g)
	for s: float in [-1.0, 1.0]:
		for c in 4:
			_own(_mi("Chevron", _box(Vector3(1.6, 2.0, 0.2)), _mat(Color(1, 0.3, 0.1), 0.4, 0.0, 1.2), _xform_on(_nd("hairpin", -18.0 + c * 6.0), s * (_width_at(_nd("hairpin")) * 0.5 + 2.0), 1.4)), g)


func _final_straight() -> void:
	var g := _group("FinalStraight")
	# West side all the way; the east side only once clear of the ramp.
	_line_buildings(_nd("hairpin", 60.0), _nd("finish", -40.0), 10.0, 14.0, 45.0, g, 30.0, 18.0, 300, [1.0])
	_line_buildings(_nd("mid_final", -120.0), _nd("finish", -40.0), 10.0, 14.0, 45.0, g, 30.0, 18.0, 500, [-1.0])
	var ff := _frame(_nd("finish"))
	_own(_mi("FinishBanner", _box(Vector3(34, 2.5, 0.3)), _mat(Color(0.1, 0.1, 0.12)), Transform3D(Basis.looking_at(ff[1], Vector3.UP), (ff[0] as Vector3) + Vector3(0, 9, 0))), g)
	_label("FINISH", (ff[0] as Vector3) + Vector3(0, 9, 0) - (ff[1] as Vector3) * 0.2, -(ff[1] as Vector3), 200, Color(1, 1, 1), g)
	for s: float in [-1.0, 1.0]:
		var bp: Vector3 = (ff[0] as Vector3) + (ff[2] as Vector3) * s * 16.0
		_own(_mi("FinishPole", _cyl(0.4, 10.0), _mat(Color(0.3, 0.3, 0.32)), Transform3D(Basis.IDENTITY, bp + Vector3(0, 5, 0))), g)
	for k in 30:
		var p := _xform_on(_nd("finish", -30.0 + k * 2.0), (1.0 if k % 2 == 0 else -1.0) * (_width_at(_nd("finish")) * 0.5 + 4.0), 0.0).origin
		_person(_on_ground(p.x, p.z), g, 400 + k)
	# Trees and street lamps on the way home.
	var tree_ok := func(x: float, z: float, _gy: float) -> bool:
		return z > -650.0 and z < 200.0 and x < 0.0
	_trees(220, -340.0, -650.0, 0.0, 200.0, tree_ok, g, Color(0.2, 0.4, 0.13), Color(0.35, 0.55, 0.18), 8.0)
	var lot_ok := func(x: float, z: float, _gy: float) -> bool:
		return rng.randf() < 0.5
	_trees(200, 100.0, -200.0, 600.0, 200.0, lot_ok, g, Color(0.2, 0.4, 0.13), Color(0.35, 0.55, 0.18), 10.0)
