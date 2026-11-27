extends "res://tools/concept_kit.gd"
## Track: GumsWorth Museum of Art (Hartford, CT), from the Connecticut
## track bible part 2. It starts as an elegant indoor course and then
## leaves physical reality. The Gothic front → the slick marble Grand Hall
## → the European galleries (doorway chicanes, rolling display partitions)
## → the glass-roofed Sculpture Court → the Modern Wing (light rooms, the
## mirror room) → an old wooden door that doesn't belong → the void: a
## glowing ribbon through stars and nebulae, floating frames and statues,
## gravity wells, drifting asteroids → a bright opening → straight back
## into the Grand Hall, as if nothing happened → out to the line.
## The void is a long way below the museum, inside its own sky.
## Concept pass (M7c, Oct 9; design/concepts/wadsworth_museum.jpg): a warm
## golden afternoon; the Grand Hall's walls deep red over marble wainscots,
## Corinthian capitals on the columns, painted landscapes in gold frames
## (painting.gdshader) here and in the European wing, marble statues, a
## black rearing horse, topiary in planters and brass stanchions along the
## road; the Gothic front in dressed stone; the court's mobile in reds.
## Run: godot --headless --path . --script res://tools/build_wadsworth_museum.gd

const V := -1500.0                  # the void's height
const VOID_C := Vector3(0, V, 260)
const HALL := [Vector3(5, 8, -20), Vector3(70, 16, 80)]          # x -30..40, z -60..20
# (Oct 8: the wings' walls used to sit exactly on top of each other where
# two rooms meet, and flickered. Each one now stops 0.6 short.)
const EURO := [Vector3(-90, 4.5, -48), Vector3(118.8, 9, 30.8)]   # x -149.4..-30.6, z -63.4..-32.6
const COURT := [Vector3(-135, 7, -107), Vector3(70, 14, 86)]     # x -170..-100, z -150..-64
const MODERN := [Vector3(-54.7, 5, -135), Vector3(89.4, 10, 50)]  # x -99.4..-10, z -160..-110
const SITE := Rect2(-200, -190, 280, 330)
## The void's set pieces (y above V).
const SPIRAL_UP := Vector3(120, 0, 410)      # centre; 60 out at the bottom, 28 at the top
const SPIRAL_DOWN := Vector3(-150, 0, 378)   # 28 at the top, 60 at the bottom
const LOOP1 := Vector3(24, 64, 438)
const LOOP2 := Vector3(-66, 72, 422)
const LOOP_R := 11.0
const LOOP_OFF := 16.0
var loops: Array = []
var portal_in: Transform3D
var portal_out: Transform3D


func _configure() -> void:
	OUT = "res://scenes/tracks/wadsworth_museum.tscn"
	TRACK_ID = "wadsworth_museum"
	TRACK_NAME = "GumsWorth Museum of Art"
	MUSIC = "wadsworth"
	KILL_HEIGHT = V - 220.0
	GRID_X0 = -320.0
	GRID_Z0 = -300.0
	GRID_X1 = 260.0
	GRID_Z1 = 260.0
	TERRAIN_SURFACE = "concrete"
	TERRAIN_PARAMS = {"volcano": Vector2(9999, 9999), "lake": Vector3(9999, 9999, 1),
		"gravel_zone": Vector4(SITE.position.x, SITE.position.y, SITE.end.x, SITE.end.y), "gravel": Color(0.5, 0.5, 0.48)}
	SKY = {"top": Color(0.35, 0.5, 0.75), "horizon": Color(0.8, 0.8, 0.82), "ground": Color(0.3, 0.32, 0.28)}
	SUN = {"color": Color(1.0, 0.95, 0.85), "energy": 1.15, "rot": Vector3(-50, 150, 0)}
	LOOK = {"sky": "table_mountain_2_puresky", "warmth": 0.75, "sun_el": 24.0, "min_sun": 22.0, "haze": 0.0007, "saturation": 1.15, "nature": true}
	FOG = {"color": Color(0.8, 0.82, 0.85), "density": 0.00025}
	CHECKPOINTS = ["start", "grand_hall", "door2", "court", "mirrors", "void", "spiral_top", "loop2_out", "spiral_bottom", "asteroids", "grand_east"]
	PADS = [["void", 20.0, 0.0], ["loop1_in", -24.0, 0.0], ["loop2_in", -24.0, 0.0], ["court", -16.0, 0.0]]
	ITEM_ROWS = [[0, 1, 0.5], [3, 4, 0.4], [7, 8, 0.15], [8, 9, 0.5]]
	AMBIENCE_SPOTS = [["Plaza", Vector3(0, 1, 70)]]
	WIND_DB = -24.0
	ROAD_SIDE_COLOR = Color(0.75, 0.72, 0.68)


# ---------------------------------------------------------------- route
func _route() -> void:
	# (Oct 11: the lap's first point is in the front doorway now, where the
	# road's start and end meet: the join in the paving shows less there
	# than behind the grid. Sector 1, the plaza, is at the end of the list.)
	_pt(0, 0.5, 20, 14, 8, "threshold", 0, 1, 3)
	# Sector 2: the Grand Hall. Marble: slippery.
	_pt(0, 0.5, 2, 14, 11, "grand_hall", 0, 1, 3)
	_pt(2, 0.5, -28, 14, 11, "", 0, 1, 3)
	_pt(-14, 0.5, -46, 12, 11, "", 0, 1, 3)
	# Sector 3: the European galleries, door to door.
	_pt(-40, 0.5, -46, 11, 8, "euro", 0, 1, 3)
	_pt(-60, 0.5, -40, 10, 8, "door1", 0, 1, 3)
	_pt(-75, 0.5, -48, 10, 8, "", 0, 1, 3)
	_pt(-90, 0.5, -56, 10, 8, "door2", 0, 1, 3)
	_pt(-105, 0.5, -48, 10, 8, "", 0, 1, 3)
	_pt(-120, 0.5, -40, 10, 8, "door3", 0, 1, 3)
	_pt(-138, 0.5, -46, 10, 8, "", 0, 1, 3)
	_pt(-146, 0.5, -62, 11, 8, "", 0, 1, 3)
	# Sector 4: the Sculpture Court, open and fast.
	_pt(-145, 0.5, -82, 16, 11, "court_in", 0, 1, 3)
	_pt(-128, 0.5, -104, 16, 11, "court", 0, 1, 3)
	_pt(-148, 0.5, -128, 16, 11, "", 0, 1, 3)
	_pt(-126, 0.5, -142, 14, 11, "", 0, 1, 3)
	# Sector 5: the Modern Wing: light rooms, the mirror room.
	# (Oct 11, Rauel: a little wider from here to the door.)
	_pt(-96, 0.5, -138, 14, 13, "modern", 0, 1, 3)
	_pt(-78, 0.5, -128, 14, 13, "", 0, 1, 3)
	_pt(-58, 0.5, -136, 14, 13, "mirrors", 0, 1, 3)
	_pt(-34, 0.5, -142, 13, 13, "", 0, 1, 3)
	# Sector 6: the old wooden door. Then nothing. Then the void.
	_pt(-18, 0.5, -140, 11, 1, "door", 0, 1, 3)
	_pt(-13, 0.5, -140, 11, 1, "door_b", 0, 1, 3)
	_pt(-6, 0.5, -140, 11, 1, "portal", 1, 0, 0)
	_pt(-3, 0.5, -140, 11, 1, "", 1, 0, 0)
	_pt(232, V, 470, 16, 28, "", 1, 0, 0)
	# Sector 7: the void (Oct 8, Rauel's layout). A luminous ribbon through
	# space: a spiral climbing round and in (wide to narrow), a straight, a
	# loop, a straight, another loop, a straight, a spiral winding down and
	# out (narrow to wide), a straight, a few turns, and the white light.
	_pt(215, V, 470, 16, 28, "void", 0, 0, 3)
	_pt(170, V, 470, 16, 28, "", 0, 0, 3)
	_pt(140, V, 470, 16, 28, "spiral_in", 0, 0, 3)
	_coil(Vector2(SPIRAL_UP.x, SPIRAL_UP.z), 90.0, 810.0, 60.0, 28.0, 0.0, 64.0, "spiral_up", "spiral_top")
	_pt(92, V + 64, 438, 16, 28, "", 0, 0, 3)
	_pt(56, V + 64, 438, 14, 28, "straight1", 0, 0, 3)
	# (The road stops where each loop's own run-up starts, 6 before it, and
	# starts again where its run-out ends: no overlap to flicker.)
	_pt(LOOP1.x + 6.0, V + LOOP1.y, LOOP1.z, 12, 28, "loop1_in", 1, 0, 3)
	var x1 := _loop_points(Vector3(LOOP1.x, V + LOOP1.y, LOOP1.z), Vector3(-1, 0, 0), Vector3(0, 0, -1), LOOP_R, LOOP_OFF, 12.0, 28, "loop1")
	_pt(x1.x - 6.0, x1.y, x1.z, 12, 28, "", 0, 0, 3)
	_pt(x1.x - 30.0, x1.y + 3.0, x1.z, 14, 28, "straight2", 0, 0, 3)
	_pt(LOOP2.x + 22.0, V + LOOP2.y, LOOP2.z, 14, 28, "", 0, 0, 3)
	_pt(LOOP2.x + 6.0, V + LOOP2.y, LOOP2.z, 12, 28, "loop2_in", 1, 0, 3)
	var x2 := _loop_points(Vector3(LOOP2.x, V + LOOP2.y, LOOP2.z), Vector3(-1, 0, 0), Vector3(0, 0, -1), LOOP_R, LOOP_OFF, 12.0, 28, "loop2")
	_pt(x2.x - 6.0, x2.y, x2.z, 12, 28, "", 0, 0, 3)
	_pt(x2.x - 12.0, x2.y, x2.z, 12, 28, "loop2_out", 0, 0, 3)
	_pt(x2.x - 30.0, x2.y, x2.z, 14, 28, "straight3", 0, 0, 3)
	_pt(SPIRAL_DOWN.x + 22.0, x2.y, SPIRAL_DOWN.z + 28.0, 16, 28, "spiral_down_in", 0, 0, 3)
	_coil(Vector2(SPIRAL_DOWN.x, SPIRAL_DOWN.z), 90.0, 810.0, 28.0, 60.0, x2.y - V, 4.0, "spiral_down", "spiral_bottom")
	# A straight, a few turns, the asteroids, and into the light.
	_pt(-196, V + 3, 440, 16, 28, "", 0, 0, 3)
	_pt(-238, V + 1, 428, 16, 28, "", 0, 0, 3)
	_pt(-266, V - 2, 394, 16, 28, "", 0, 0, 3)
	_pt(-262, V - 4, 346, 16, 28, "", 0, 0, 3)
	_pt(-232, V - 4, 312, 16, 28, "asteroids", 0, 0, 3)
	_pt(-188, V - 2, 292, 16, 28, "", 0, 0, 3)
	_pt(-140, V, 298, 16, 28, "", 0, 0, 3)
	_pt(-90, V + 4, 300, 16, 28, "final", 0, 0, 3)
	_pt(-20, V + 8, 300, 16, 28, "", 0, 0, 3)
	_pt(38, V + 10, 300, 16, 28, "light", 0, 0, 3)
	_pt(60, V + 10, 300, 16, 28, "return", 1, 0, 0)
	_pt(64, V + 10, 300, 16, 28, "", 1, 0, 0)
	# Sector 8-9: back in the Grand Hall's east aisle, out to the plaza.
	_pt(28, 0.5, -66, 12, 11, "", 1, 0, 0)
	_pt(28, 0.5, -54, 12, 11, "grand_east", 0, 1, 3)
	_pt(28, 0.5, -20, 12, 11, "security", 0, 1, 3)
	_pt(30, 0.5, 12, 12, 11, "", 0, 1, 3)
	_pt(32, 0.5, 40, 13, 8, "east_door", 0, 1, 3)
	_pt(24, 0.5, 72, 14, 8, "", 0, 1, 3)
	# (Oct 11: round the hairpin behind the grid on a true arc, radius 13,
	# its last points here and its first ones at the top of the list. The
	# old corner at the plaza was a kink, radius 4.5 for a road 20 wide:
	# the inside edge folded over itself in a fan of stretched paving with a
	# barrier spike in it, on the floor to the right of the grid behind the
	# line.)
	_pt(7.2, 0.5, 93.6, 14, 8, "", 0, 1, 3)
	_pt(1.6, 0.5, 97.3, 15, 8, "", 0, 1, 3)
	_pt(-5.2, 0.5, 97.6, 16, 8, "", 0, 1, 3)
	_pt(-11.1, 0.5, 94.6, 17, 8, "", 0, 1, 3)
	_pt(-14.8, 0.5, 88.9, 17, 8, "", 0, 1, 3)
	# Sector 1: the plaza in front of the Gothic facade. Short.
	# (Wide here so the whole starting grid is on the road.)
	_pt(-15.2, 0.5, 82.2, 18, 8, "plaza", 0, 1, 3)
	_pt(-13.5, 0.5, 78.1, 19, 8, "", 0, 1, 3)
	_pt(0, 0.5, 56, 20, 8, "start", 0, 1, 3)
	_pt(0, 0.5, 30, 14, 8, "doors", 0, 1, 3)
	_close()


## A spiral round centre `c` (x, z): from angle a0 to a1 (degrees, every
## 12), the radius going r0 to r1 and the height y0 to y1 (above V).
## Barriers both sides (it's a long way down).
func _coil(c: Vector2, a0: float, a1: float, r0: float, r1: float, y0: float, y1: float, mid_name: String, end_name: String) -> void:
	var n := int(absf(a1 - a0) / 12.0)
	for i in range(1, n + 1):
		var k := float(i) / n
		var a := deg_to_rad(lerpf(a0, a1, k))
		var r := lerpf(r0, r1, k)
		var nm := end_name if i == n else (mid_name if i == n / 2 else "")
		_pt(c.x + r * cos(a), V + lerpf(y0, y1, smoothstep(0.0, 1.0, k) * 0.3 + k * 0.7), c.y + r * sin(a), 16, 28, nm, 0, 0, 3)


# ---------------------------------------------------------------- ground
func _rect_dist(x: float, z: float, r: Rect2) -> float:
	var dx := maxf(maxf(r.position.x - x, x - r.end.x), 0.0)
	var dz := maxf(maxf(r.position.y - z, z - r.end.y), 0.0)
	return Vector2(dx, dz).length()

func _base_height(x: float, z: float) -> float:
	return lerpf(0.35, 1.0 + _noise(x, z) * 2.0, smoothstep(0.0, 60.0, _rect_dist(x, z, SITE)))

func _ground_post(x: float, z: float, h: float, _dmin: float, nearest: Dictionary) -> float:
	# The void ribbon is far below: it mustn't dig shafts through the city.
	if not nearest.is_empty() and (nearest.p as Vector3).y < -100.0:
		return _base_height(x, z)
	return h

func _edge_y(_x: float, _z: float) -> float:
	return 1.0


# ---------------------------------------------------------------- features
func _features() -> void:
	_facade()
	_grand_hall()
	_euro_wing()
	_sculpture_court()
	_modern_wing()
	_the_door()
	_the_void()
	_city()
	_concept()


var _stone_cache: Material
func _stone() -> Material:
	# (Concept pass: dressed Gothic stone.)
	if _stone_cache == null:
		_stone_cache = _blocks(Color(0.76, 0.72, 0.64), Color(0.7, 0.66, 0.58), Color(0.52, 0.49, 0.44), Vector2(1.4, 0.7), 0.04)
	return _stone_cache


func _facade() -> void:
	var g := _group("Facade")
	var stone := _stone()
	var c: Vector3 = HALL[0]
	var s: Vector3 = HALL[1]
	# Gothic front: towers with crenellations, pointed arches, tall windows.
	for x in [-34.0, 44.0]:
		_solid_box("Tower", Vector3(10, 30, 10), Transform3D(Basis.IDENTITY, Vector3(x, 15, 20)), stone, g)
		for k in 4:
			_own(_mi("Merlon", _box(Vector3(2, 2, 2)), stone, Transform3D(Basis.IDENTITY, Vector3(x - 3.5 + (k % 2) * 7.0, 31, 20 - 3.5 + (k / 2) * 7.0))), g)
		_own(_mi("Spire", _cyl(3.5, 10.0, 0.0, 4), _mat(Color(0.35, 0.38, 0.4), 0.7, 0.3), Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(x, 37, 20))), g)
	for i in 9:
		var x := -26.0 + i * 8.0
		if absf(x) < 8.0 or absf(x - 31.0) < 8.0:
			continue
		var pr := PrismMesh.new()
		pr.size = Vector3(4.0, 3.0, 0.4)
		_own(_mi("Arch%d" % i, pr, _mat(Color(0.25, 0.3, 0.4), 0.3, 0.3), Transform3D(Basis.IDENTITY, Vector3(x, 12.5, 21.0))), g)
		_own(_mi("Window%d" % i, _box(Vector3(4.0, 7.0, 0.3)), _mat(Color(0.25, 0.3, 0.4), 0.3, 0.3, 0.2), Transform3D(Basis.IDENTITY, Vector3(x, 7.5, 21.0))), g)
	_label("GUMSWORTH MUSEUM OF ART", Vector3(c.x, 17.5, 21.2), Vector3(0, 0, 1), 200, Color(0.25, 0.22, 0.2), g)
	# Banners, steps, the plaza and its fountain.
	for x in [-10.0, 18.0]:
		_own(_mi("Banner", _box(Vector3(3, 9, 0.1)), _mat(Color(0.65, 0.12, 0.15)), Transform3D(Basis.IDENTITY, Vector3(x, 10, 21.3))), g)
	_solid_cyl("Fountain", 6.0, 1.0, Vector3(-30, 0.5, 70), _stone(), g)
	_own(_mi("FountainWater", _cyl(5.4, 0.1, -1.0, 24), _mat(Color(0.4, 0.6, 0.75, 0.8), 0.05), Transform3D(Basis.IDENTITY, Vector3(-30, 1.05, 70))), g)
	var sf := _frame(_nd("start"))
	_own(_mi("StartBanner", _box(Vector3(20, 1.4, 0.3)), _mat(Color(0.2, 0.15, 0.12)), Transform3D(Basis.looking_at(sf[1], Vector3.UP), (sf[0] as Vector3) + Vector3(0, 7, 0))), g)
	_label("GUMSWORTH", (sf[0] as Vector3) + Vector3(0, 7, 0) - (sf[1] as Vector3) * 0.2, -(sf[1] as Vector3), 100, Color(0.95, 0.85, 0.55), g)
	for s2: float in [-1.0, 1.0]:
		_own(_mi("BannerPost", _cyl(0.3, 7.5), _stone(), Transform3D(Basis.IDENTITY, (sf[0] as Vector3) + (sf[2] as Vector3) * s2 * 10.0 + Vector3(0, 3.7, 0))), g)


func _grand_hall() -> void:
	var g := _group("GrandHall")
	_hull("HallShell", HALL, _stone(), g, [], 7.5, false)
	var c: Vector3 = HALL[0]
	var s: Vector3 = HALL[1]
	_own(_mi("Ceiling", _box(Vector3(s.x - 1, 0.6, s.z - 1)), _mat(Color(0.82, 0.76, 0.6)), Transform3D(Basis.IDENTITY, Vector3(c.x, 15.0, c.z))), g)
	# Two rows of columns: one each side of the centre line, one between
	# the centre and the east aisle (where you come back).
	var col_mat := _mat(Color(0.92, 0.9, 0.85), 0.5)
	var k := 0
	for x in [-11.0, 15.5]:
		for i in 7:
			var p := Vector3(x, 7.0, 12.0 - i * 11.0)
			if _road_clear(p.x, p.z) < 1.2:
				continue
			_solid_cyl("Column%d" % k, 1.1, 14.0, p, col_mat, g)
			k += 1
	# Paintings, chandeliers, the stair, the security desk.
	var frames := _mat(Color(0.75, 0.6, 0.25), 0.4, 0.6)
	for i in 6:
		var p := Vector3(c.x - s.x * 0.5 + 0.7, 7.0, 10.0 - i * 12.0)
		_own(_mi("Frame%d" % i, _box(Vector3(0.3, 5.0, 7.0)), frames, Transform3D(Basis.IDENTITY, p)), g)
		_own(_mi("Canvas%d" % i, _canvas_quad(Vector2(6.2, 4.2)), _art("grand_hall_%d" % (i + 1)), Transform3D(Basis(Vector3.UP, PI * 0.5), p + Vector3(0.17, 0, 0))), g)
	# Lap 2: one painting now shows a shape from the void.
	var p2 := Vector3(c.x - s.x * 0.5 + 0.9, 7.0, -26.0)
	var swap := Node3D.new()
	swap.name = "VoidPainting"
	swap.set_script(load("res://scripts/lap_glow.gd"))
	swap.set("from_lap", 2)
	swap.position = p2
	swap.add_child(_mi("Night", _box(Vector3(0.1, 4.2, 6.2)), _mat(Color(0.05, 0.02, 0.12))))
	swap.add_child(_mi("Ribbon", _box(Vector3(0.12, 0.4, 5.0)), _mat(Color(0.3, 0.9, 1.0), 0.3, 0.0, 3.0), Transform3D(Basis(Vector3.RIGHT, 0.4), Vector3(0.02, 0, 0))))
	swap.add_child(_mi("Planet", _sphere(0.7, 10), _mat(Color(0.9, 0.5, 0.3), 0.5, 0.0, 1.0), Transform3D(Basis.IDENTITY, Vector3(0.1, 1.2, -1.6))))
	_own(swap, g)
	for i in 4:
		var lp := Vector3(c.x, 13.0, 8.0 - i * 20.0)
		_own(_mi("Chandelier%d" % i, _sphere(1.8, 10), _mat(Color(1.0, 0.92, 0.7), 0.2, 0.3, 2.5), Transform3D(Basis.IDENTITY, lp)), g)
		_light("HallLight%d" % i, lp + Vector3(0, -2, 0), Color(1.0, 0.9, 0.7), 1.8, 26.0, g)
	for i in 8:
		_own(_mi("Stair%d" % i, _box(Vector3(14, 0.5, 1.2)), _stone(), Transform3D(Basis.IDENTITY, Vector3(c.x, 0.5 + i * 0.5, -58.0 + i * 0.0 - i * 0.0 + 0.0))), g)
	_solid_box("SecurityDesk", Vector3(2.0, 1.2, 5.0), Transform3D(Basis.IDENTITY, _beside("security", 0.0, -8.4) + Vector3(0, 0.6, 0)), _mat(Color(0.35, 0.22, 0.14)), g)
	_audio_zone("HallEcho", c, s, ["echo"], g)


## A wall across x = `x` from z0 to z1 with a doorway where the main road
## crosses it.
func _cross_wall(node_name: String, x: float, z0: float, z1: float, h: float, mat: Material, parent: Node) -> void:
	var cz := INF
	var w := 10.0
	for i in dense.size() - 1:
		var a: Vector3 = dense[i].p
		var b: Vector3 = dense[i + 1].p
		if dense[i].gap == 1 or a.y > 5.0:
			continue
		if (a.x - x) * (b.x - x) <= 0.0 and absf(b.x - a.x) > 0.0001:
			var t := (x - a.x) / (b.x - a.x)
			var z := lerpf(a.z, b.z, t)
			if z > z0 and z < z1:
				cz = z
				w = float(dense[i].w)
	var cuts := [z0]
	if cz != INF:
		cuts.append_array([cz - w * 0.5 - 0.2, cz + w * 0.5 + 0.2])
	cuts.append(z1)
	for i in range(0, cuts.size(), 2):
		var a: float = cuts[i]
		var b: float = cuts[i + 1]
		if b - a > 0.3:
			_solid_box("%s%d" % [node_name, i], Vector3(1.0, h, b - a), Transform3D(Basis.IDENTITY, Vector3(x, h * 0.5, (a + b) * 0.5)), mat, parent)
	if cz != INF:
		_own(_mi(node_name + "Lintel", _box(Vector3(1.0, 2.0, w + 0.4)), mat, Transform3D(Basis.IDENTITY, Vector3(x, h - 1.0, cz))), parent)


func _euro_wing() -> void:
	var g := _group("EuropeanWing")
	var wall := _mat(Color(0.6, 0.12, 0.13), 0.8)    # deep red gallery walls
	_hull("EuroShell", EURO, wall, g, [], 7.0, false)
	var c: Vector3 = EURO[0]
	var s: Vector3 = EURO[1]
	_own(_mi("Ceiling", _box(Vector3(s.x - 1, 0.5, s.z - 1)), _mat(Color(0.85, 0.8, 0.7)), Transform3D(Basis.IDENTITY, Vector3(c.x, 8.5, c.z))), g)
	for x in [-60.0, -90.0, -120.0]:
		_cross_wall("Partition%d" % int(-x), x, c.z - s.z * 0.5, c.z + s.z * 0.5, 7.0, wall, g)
	# Paintings on the walls, statues and cases at the corners.
	var gold := _mat(Color(0.75, 0.6, 0.25), 0.4, 0.6)
	var k := 0
	for i in 8:
		for side: float in [-1.0, 1.0]:
			var p := Vector3(-140.0 + i * 15.0, 4.5, c.z + side * (s.z * 0.5 - 0.6))
			_own(_mi("Frame%d" % k, _box(Vector3(5.0, 3.6, 0.3)), gold, Transform3D(Basis.IDENTITY, p)), g)
			_own(_mi("Canvas%d" % k, _canvas_quad(Vector2(4.4, 3.0)), _art("european_wing_%d" % (k + 1)), Transform3D(Basis(Vector3.UP, 0.0 if side < 0.0 else PI), p - Vector3(0, 0, side * 0.17))), g)
			k += 1
	for spec in [Vector3(-52, 0.5, -60), Vector3(-82, 0.5, -36), Vector3(-112, 0.5, -60), Vector3(-130, 0.5, -36)]:
		if _road_clear(spec.x, spec.z) > 2.0:
			_solid_box("Plinth", Vector3(2.0, 1.2, 2.0), Transform3D(Basis.IDENTITY, spec + Vector3(0, 0.6, 0)), _mat(Color(0.9, 0.88, 0.84)), g)
			_person(spec + Vector3(0, 1.2, 0), g, k, 1.3)
	# Rolling display partitions crossing two of the rooms (the AI waits).
	for spec in [["door1", 10.0, 0.0], ["door3", -9.0, 0.5]]:
		var d := _nd(spec[0], float(spec[1]))
		var f := _frame(d)
		var a: Vector3 = (f[0] as Vector3) - (f[2] as Vector3) * 7.5
		var b: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * 7.5
		var m := Node3D.new()
		m.name = "RollingPartition"
		m.set_script(load("res://scripts/mover.gd"))
		m.set("from", Vector3(a.x, 0.5, a.z))
		m.set("to", Vector3(b.x, 0.5, b.z))
		m.set("speed", 4.0)
		m.set("pause", 2.5 + float(spec[2]) * 2.0)
		m.set("radius", 1.8)
		m.set("ai_wait", true)
		var panel := Node3D.new()
		panel.add_child(_mi("Panel", _box(Vector3(0.4, 4.0, 3.4)), _mat(Color(0.92, 0.9, 0.85)), Transform3D(Basis.IDENTITY, Vector3(0, 2.4, 0))))
		panel.add_child(_mi("Wheels", _box(Vector3(1.2, 0.4, 3.0)), _mat(Color(0.2, 0.2, 0.2)), Transform3D(Basis.IDENTITY, Vector3(0, 0.2, 0))))
		m.add_child(panel)
		_own(m, g)
	for i in 5:
		_light("EuroLight%d" % i, Vector3(-140.0 + i * 25.0, 7.0, c.z), Color(1.0, 0.88, 0.7), 1.4, 18.0, g)
	_audio_zone("EuroEcho", c, s, ["echo"], g)
	_indoors("EuroIndoors", c, s, g)


func _sculpture_court() -> void:
	var g := _group("SculptureCourt")
	_hull("CourtShell", COURT, _stone(), g, [], 7.0, false)
	var c: Vector3 = COURT[0]
	var s: Vector3 = COURT[1]
	# The glass ceiling: light floods in (the hull's top is glass here).
	var top := g.get_node_or_null("CourtShell")
	if top:
		for n in top.get_children():
			if String(n.name).begins_with("Top"):
				var mesh := n.get_node_or_null("Mesh") as MeshInstance3D
				if mesh:
					mesh.material_override = _mat(Color(0.8, 0.92, 1.0, 0.2), 0.05, 0.1)
				(n as StaticBody3D).collision_layer = 0
	for i in 8:
		_own(_mi("Rafter%d" % i, _box(Vector3(0.6, 0.8, s.z)), _mat(Color(0.3, 0.32, 0.35), 0.4, 0.6), Transform3D(Basis.IDENTITY, Vector3(c.x - s.x * 0.5 + 4.0 + i * 9.0, c.y + s.y * 0.5 - 0.6, c.z))), g)
	# Large sculptures dividing the surface.
	var k := 0
	for spec in [["court_in", 10.0, 0.0, "arch"], ["court", 0.0, 3.5, "orb"], ["court", 24.0, -3.0, "stack"]]:
		var d := _nd(spec[0], float(spec[1]))
		var p := _xform_on(d, float(spec[2]), 0.0).origin
		var holder := Node3D.new()
		holder.name = "Sculpture%d" % k
		holder.set_script(load("res://scripts/animatronic.gd"))
		holder.set("watch", true)
		holder.set("turn_lap", 3 if k == 1 else 0)
		holder.set("turn_deg", 35.0)
		holder.position = p
		var bronze := _mat(Color(0.55, 0.38, 0.2), 0.4, 0.7)
		match spec[3]:
			"arch":
				holder.add_child(_mi("Body", _cyl(1.6, 6.0, 0.8, 10), bronze, Transform3D(Basis.IDENTITY, Vector3(0, 3.0, 0))))
			"orb":
				holder.add_child(_mi("Body", _sphere(2.2, 14), _mat(Color(0.85, 0.85, 0.88), 0.1, 1.0), Transform3D(Basis.IDENTITY, Vector3(0, 2.4, 0))))
			_:
				for b in 3:
					holder.add_child(_mi("Block%d" % b, _box(Vector3(2.6 - b * 0.5, 1.6, 2.6 - b * 0.5)), bronze, Transform3D(Basis(Vector3.UP, b * 0.5), Vector3(0, 0.8 + b * 1.6, 0))))
		holder.add_child(_mi("Head", _sphere(0.01, 4), bronze))
		_own(holder, g)
		_solid_cyl("SculptureBase%d" % k, 1.8, 1.0, p + Vector3(0, 0.5, 0), _stone(), g)
		var post := Node3D.new()
		post.name = "SculpturePost%d" % k
		post.set_script(load("res://scripts/road_post.gd"))
		post.set("half_width", 1.8)
		post.position = p
		_own(post, g)
		k += 1
	# The great mobile overhead, turning: moving shadows only.
	var mobile := Node3D.new()
	mobile.name = "Mobile"
	mobile.set_script(load("res://scripts/spinner.gd"))
	mobile.set("axis", Vector3.UP)
	mobile.set("speed", 0.05)
	mobile.position = Vector3(c.x, 11.0, c.z)
	for i in 6:
		var a := TAU * i / 6.0
		mobile.add_child(_mi("Arm%d" % i, _box(Vector3(0.15, 0.15, 16.0)), _mat(Color(0.1, 0.1, 0.1)), Transform3D(Basis(Vector3.UP, a), Vector3(cos(a), 0, -sin(a)) * 8.0)))
		mobile.add_child(_mi("Leaf%d" % i, _box(Vector3(5.0, 0.2, 3.0)), _mat([Color(0.9, 0.2, 0.15), Color(0.1, 0.3, 0.8), Color(0.95, 0.8, 0.1)][i % 3]), Transform3D(Basis(Vector3.UP, a), Vector3(cos(a), -1.5 - (i % 2), -sin(a)) * Vector3(15.0, 1.0, 15.0))))
	_own(mobile, g)
	_trees(10, c.x - s.x * 0.5 + 3.0, c.z - s.z * 0.5 + 3.0, c.x + s.x * 0.5 - 3.0, c.z + s.z * 0.5 - 3.0, func(_x, _z, _gy): return true, g, Color(0.2, 0.42, 0.18), Color(0.3, 0.5, 0.2), 5.0, Vector2(5.0, 8.0))


func _modern_wing() -> void:
	var g := _group("ModernWing")
	var white := _mat(Color(0.97, 0.97, 0.97), 0.6)
	_hull("ModernShell", MODERN, white, g, [], 7.0, false)
	var c: Vector3 = MODERN[0]
	var s: Vector3 = MODERN[1]
	_own(_mi("Ceiling", _box(Vector3(s.x - 1, 0.4, s.z - 1)), white, Transform3D(Basis.IDENTITY, Vector3(c.x, 9.6, c.z))), g)
	# Light rooms: coloured floods; geometric installations.
	var cols := [Color(1.0, 0.2, 0.4), Color(0.2, 0.5, 1.0), Color(0.3, 1.0, 0.5)]
	for i in 3:
		_light("RoomLight%d" % i, Vector3(-92.0 + i * 12.0, 7.0, -134.0), cols[i], 2.2, 14.0, g)
	for i in 6:
		var p := Vector3(-95.0 + i * 13.0, 0.5, -152.0 if i % 2 == 0 else -116.0)
		# (Well clear of the road: tilted, they used to hang out over it.)
		if _road_clear(p.x, p.z) > 5.5:
			var b := Basis(Vector3.UP, i * 0.7) * Basis(Vector3.RIGHT, 0.4)
			_own(_mi("Form%d" % i, _box(Vector3(3, 3, 3)), _mat(cols[i % 3], 0.2, 0.0, 0.6), Transform3D(b, p + Vector3(0, 3.0, 0))), g)
	# The mirror room: polished walls along the line, lit floor edges, and
	# (from lap 3) stars in the reflections.
	# (Oct 8: the walls were separate slabs that stuck out at angles on the
	# bends, and with nothing to reflect but the sky they flashed white. Now
	# continuous walls along both edges, softer polish, and a reflection
	# probe so they mirror the room.)
	var mirror := _mat(Color(0.78, 0.83, 0.9), 0.2, 0.45)
	var m0 := _nd("mirrors", -14.0)
	var m1 := _nd("mirrors", 18.0)
	_edge_walls("MirrorWallL", m0, m1, -1.0, 6.0, mirror, g, 0.6, 0.6, 0.6)
	_edge_walls("MirrorWallR", m0, m1, 1.0, 6.0, mirror, g, 0.6, 0.6, 0.6)

	var d := m0
	var k := 0
	while d < m1:
		for side: float in [-1.0, 1.0]:
			var p := _xform_on(d, side * (_width_at(d) * 0.5 + 0.85), 3.0).origin
			var holder := Node3D.new()
			holder.name = "MirrorStars%d" % k
			holder.set_script(load("res://scripts/lap_glow.gd"))
			holder.set("from_lap", 3)
			holder.set("flicker", 0.6)
			holder.set("seed_val", k)
			holder.position = p
			for st in 4:
				holder.add_child(_mi("Star", _sphere(0.12, 4), _mat(Color(1, 1, 1), 0.2, 0.0, 6.0), Transform3D(Basis.IDENTITY, Vector3(0, rng.randf_range(-2, 2), rng.randf_range(-1.5, 1.5)))))
			_own(holder, g)
			# Reflected "cars": faint copies of light streaking in the glass.
			_own(_mi("Glint%d" % k, _box(Vector3(0.05, 0.4, 2.0)), _mat(Color(1.0, 0.9, 0.7, 0.4), 0.1, 0.0, 1.5), Transform3D(Basis.looking_at((_frame(d)[1] as Vector3), Vector3.UP), p + Vector3(0, -1.6, 0))), g)
			k += 1
		d += 4.0
	_label("MIRROR ROOM", _frame(m0)[0] + Vector3(0, 7.6, 0), -(_frame(m0)[1] as Vector3), 50, Color(0.2, 0.2, 0.25), g)
	_audio_zone("ModernEcho", c, s, ["echo"], g)
	_indoors("ModernIndoors", c, s, g, 0.8)


## Indoors (Oct 8): the low sun came in through the doorways and lit the
## gallery walls in jagged patches. Inside, no sun: just the room's lights.
func _indoors(node_name: String, c: Vector3, s: Vector3, parent: Node, ambient := 0.55) -> void:
	var dz := Area3D.new()
	dz.name = node_name
	dz.set_script(load("res://scripts/dark_zone.gd"))
	dz.set("size", s - Vector3(2, 0, 2))
	dz.set("ambient", ambient)
	dz.set("sun", 0.0)
	dz.set("fade", 0.6)
	dz.position = c
	_own(dz, parent)


func _the_door() -> void:
	var g := _group("TheDoor")
	# An old wooden door in the white wall. No sign. It's just there.
	var dp: Vector3 = _frame(_nd("door"))[0]
	var wood := _mat(Color(0.32, 0.2, 0.12), 0.85)
	# (The frame follows the road's width: Oct 11, wider.)
	var hw := _width_at(_nd("door")) * 0.5 + 0.4
	for s: float in [-1.0, 1.0]:
		_own(_mi("Jamb", _box(Vector3(0.6, 7.0, 0.8)), wood, Transform3D(Basis.IDENTITY, Vector3(-10.4, 4.0, dp.z + s * hw))), g)
	_own(_mi("Lintel", _box(Vector3(0.8, 0.8, hw * 2.0 + 0.8)), wood, Transform3D(Basis.IDENTITY, Vector3(-10.4, 7.6, dp.z))), g)
	_own(_mi("Leaf", _box(Vector3(0.25, 6.6, 4.6)), wood, Transform3D(Basis(Vector3.UP, 1.2), Vector3(-8.5, 3.8, dp.z + hw + 1.3))), g)
	_own(_mi("Knob", _sphere(0.18, 6), _mat(Color(0.75, 0.6, 0.3), 0.3, 0.8), Transform3D(Basis.IDENTITY, Vector3(-7.4, 3.6, dp.z + hw + 2.7))), g)
	# Behind it: a small black room. Nothing. Then the void.
	# (Oct 11: its sides and roof began at x -10.5, flush with the Modern
	# Wing's wall face: two black slabs flickered on the white wall either
	# side of the door. They start inside the wall now, at -10.)
	var black := _mat(Color(0.0, 0.0, 0.0), 1.0)
	var half := hw + 2.1
	_solid_box("VoidRoomBack", Vector3(1.0, 9, half * 2.0), Transform3D(Basis.IDENTITY, Vector3(1.0, 4.5, dp.z)), black, g)
	for s: float in [-1.0, 1.0]:
		_solid_box("VoidRoomSide", Vector3(11.5, 9, 1.0), Transform3D(Basis.IDENTITY, Vector3(-4.25, 4.5, dp.z + s * half)), black, g)
	_own(_mi("VoidRoomRoof", _box(Vector3(11.5, 1, half * 2.0 + 1.0)), black, Transform3D(Basis.IDENTITY, Vector3(-4.25, 9.5, dp.z))), g)
	var dz := Area3D.new()
	dz.name = "Nothing"
	dz.set_script(load("res://scripts/dark_zone.gd"))
	dz.set("size", Vector3(10, 8, half * 2.0 - 1.0))
	dz.set("ambient", 0.0)
	dz.set("sun", 0.0)
	dz.set("fade", 0.1)
	dz.position = Vector3(-4.5, 4.0, dp.z)
	_own(dz, g)
	_audio_zone("Silence", Vector3(-4.5, 4.0, dp.z), Vector3(10, 8, half * 2.0 - 1.0), ["hush"], g)
	# The way through.
	var exit := _frame(_nd("void"))
	portal_in = Transform3D(Basis.looking_at(exit[1], Vector3.UP), (exit[0] as Vector3) + Vector3(0, 0.6, 0))
	var pa := Area3D.new()
	pa.name = "DoorPortal"
	pa.set_script(load("res://scripts/portal.gd"))
	pa.set("size", Vector3(half * 2.0 - 2.0, 7, 2))
	pa.set("exit", portal_in)
	pa.transform = Transform3D(Basis.looking_at(Vector3(1, 0, 0), Vector3.UP), Vector3(-5.0, 0.0, dp.z))
	_own(pa, g)


func _the_void() -> void:
	var g := _group("TheVoid")
	# Its own sky: a huge sphere of stars and nebulae, seen from inside.
	var sky := ShaderMaterial.new()
	sky.shader = load("res://shaders/starfield.gdshader")
	_own(_mi("Starfield", _sphere(760.0, 32), sky, Transform3D(Basis.IDENTITY, VOID_C)), g)
	var dz := Area3D.new()
	dz.name = "VoidLight"
	dz.set_script(load("res://scripts/dark_zone.gd"))
	dz.set("size", Vector3(700, 200, 700))
	dz.set("ambient", 0.35)
	dz.set("sun", 0.5)
	dz.position = VOID_C
	_own(dz, g)
	_catch("Fall", VOID_C + Vector3(0, -70, 0), Vector3(700, 20, 700), 0.0, g)
	# Planets and nebulae for scale.
	for spec in [[Vector3(-320, V + 80, 520), 70.0, Color(0.85, 0.45, 0.25)], [Vector3(280, V - 60, 40), 45.0, Color(0.3, 0.55, 0.85)], [Vector3(-120, V + 160, 120), 26.0, Color(0.7, 0.7, 0.75)]]:
		_own(_mi("Planet", _sphere(float(spec[1]), 24), _mat(spec[2], 0.7, 0.0, 0.25), Transform3D(Basis.IDENTITY, spec[0])), g)
	_own(_mi("Rings", _cyl(120.0, 0.6, -1.0, 48), _mat(Color(0.9, 0.75, 0.5, 0.5), 0.5, 0.0, 0.3), Transform3D(Basis(Vector3.FORWARD, 0.35), Vector3(-320, V + 80, 520))), g)
	for i in 8:
		var np := VOID_C + Vector3(rng.randf_range(-300, 300), rng.randf_range(-80, 120), rng.randf_range(-250, 250))
		_own(_mi("Nebula%d" % i, _sphere(rng.randf_range(30, 70), 12), _mat(Color.from_hsv(rng.randf_range(0.6, 0.95), 0.6, 0.9, 0.08), 1.0, 0.0, 0.8), Transform3D(Basis.IDENTITY, np)), g)
	# The museum, drifting: empty gold frames, statues, a column, a huge
	# bust, a painting - slowly turning.
	var gold := _mat(Color(0.85, 0.68, 0.3), 0.3, 0.8, 0.4)
	var marble := _mat(Color(0.92, 0.9, 0.86), 0.4, 0.0, 0.2)
	var placed := 0
	for i in 40:
		if placed >= 14:
			break
		var d := lerpf(_nd("void", 30.0), _nd("light", -30.0), float(i) / 39.0)
		var f := _frame(d)
		var side := -1.0 if i % 2 == 0 else 1.0
		var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * side * rng.randf_range(24.0, 44.0) + Vector3(0, rng.randf_range(-10.0, 18.0), 0)
		# (Clear of every turn of the spirals and of the loops.)
		if _void_clear(p) < 18.0:
			continue
		placed += 1
		var n := Node3D.new()
		n.name = "Drift%d" % i
		n.set_script(load("res://scripts/spinner.gd"))
		n.set("axis", Vector3(rng.randf(), 1.0, rng.randf()).normalized())
		n.set("speed", rng.randf_range(0.02, 0.06))
		n.position = p
		var sc := rng.randf_range(0.9, 2.0)
		match i % 4:
			0:
				for e in 4:
					var horiz := e < 2
					n.add_child(_mi("Bar", _box(Vector3(8.0 * sc, 0.6 * sc, 0.6 * sc) if horiz else Vector3(0.6 * sc, 6.0 * sc, 0.6 * sc)), gold, Transform3D(Basis.IDENTITY, Vector3(0, (3.0 if e == 0 else -3.0) * sc, 0) if horiz else Vector3((4.0 if e == 2 else -4.0) * sc, 0, 0))))
			1:
				n.add_child(_mi("Column", _cyl(1.0 * sc, 8.0 * sc, 0.9 * sc, 12), marble))
				n.add_child(_mi("Capital", _box(Vector3(2.6, 0.8, 2.6) * sc), marble, Transform3D(Basis.IDENTITY, Vector3(0, 4.2 * sc, 0))))
			2:
				n.add_child(_mi("Bust", _sphere(2.0 * sc, 12), marble, Transform3D(Basis.IDENTITY, Vector3(0, 2.0 * sc, 0))))
				n.add_child(_mi("Shoulders", _box(Vector3(5.0, 1.6, 2.4) * sc), marble))
			_:
				n.add_child(_mi("Painting", _box(Vector3(7.0, 5.0, 0.3) * sc), _mat(Color.from_hsv(rng.randf(), 0.5, 0.6), 0.6, 0.0, 0.3)))
				# (Nov 26, Rauel) The first three carry real paintings (spares
				# 1, 4 and 5 of the list), softly lit on the slab's front.
				if void_art < VOID_ART.size():
					var am := _art(VOID_ART[void_art])
					am.emission_enabled = true
					am.emission_texture = am.albedo_texture
					am.emission_energy_multiplier = 0.35
					n.add_child(_mi("Canvas", _canvas_quad(Vector2(7.0, 5.0) * sc * 0.98), am, Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.15 * sc + 0.012))))
					void_art += 1
				n.add_child(_mi("PFrame", _box(Vector3(7.8, 5.8, 0.25) * sc), gold, Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.05 * sc))))
		_own(n, g)
	# Debris everywhere; electrical storms in the nebula.
	var debris: Array = []
	for i in 400:
		var p := VOID_C + Vector3(rng.randf_range(-330, 330), rng.randf_range(-90, 140), rng.randf_range(-260, 260))
		if _void_clear(p) < 7.0:
			continue
		var r := rng.randf_range(0.5, 3.0)
		debris.append(Transform3D(Basis.from_scale(Vector3(r, r * 0.7, r * 1.2)).rotated(Vector3(0.3, 1, 0.2).normalized(), rng.randf() * TAU), p))
	_scatter("Debris", _sphere(1.0, 6), _mat(Color(0.45, 0.4, 0.42), 0.9), debris, [], g)
	var nf := _frame(_nd("spiral_up"))
	for i in 6:
		var holder := Node3D.new()
		holder.name = "Storm%d" % i
		holder.set_script(load("res://scripts/lap_glow.gd"))
		holder.set("flicker", 0.85)
		holder.set("seed_val", 300 + i)
		holder.position = (nf[0] as Vector3) + Vector3(rng.randf_range(-40, 40), rng.randf_range(15, 40), rng.randf_range(-40, 40))
		var l := OmniLight3D.new()
		l.light_color = Color(0.7, 0.8, 1.0)
		l.light_energy = 5.0
		l.omni_range = 60.0
		holder.add_child(l)
		holder.add_child(_mi("Bolt", _box(Vector3(0.3, 18.0, 0.3)), _mat(Color(0.8, 0.9, 1.0), 0.2, 0.0, 6.0), Transform3D(Basis(Vector3.FORWARD, rng.randf_range(-0.4, 0.4)), Vector3.ZERO)))
		_own(holder, g)
	# The two loops (the route goes round them; these are the loops).
	var ribbon := _mat(Color(0.35, 0.85, 1.0), 0.3, 0.1)
	ribbon.emission_enabled = true
	ribbon.emission = Color(0.3, 0.75, 1.0)
	ribbon.emission_energy_multiplier = 0.45
	for spec in [["Loop1", LOOP1], ["Loop2", LOOP2]]:
		var e := Vector3(spec[1].x, V + spec[1].y, spec[1].z)
		# (Long, slightly raised run-up and run-out: they cover the road's
		# ends, so there's no gap to drop through.)
		# The run-out follows the road it lands on (the road climbs away
		# from the loop: a flat run-out left a step at its end that stopped
		# cars dead).
		var out_end := e + Vector3(-11.0, 0, -LOOP_OFF)
		var out_slope := (_road_y_near(out_end, e.y) - e.y) / 11.0
		var in_end := e + Vector3(11.0, 0, 0)
		var in_slope := (e.y - _road_y_near(in_end, e.y)) / 11.0
		_vertical_loop(String(spec[0]), e, Vector3(-1, 0, 0), Vector3(0, 0, -1), LOOP_R, LOOP_OFF, 12.0, g, ribbon, 96, in_slope, out_slope, 11.0, 0.05)
		var halo := TorusMesh.new()
		halo.inner_radius = LOOP_R + 2.4
		halo.outer_radius = LOOP_R + 3.0
		halo.rings = 48
		for zo: float in [0.0, -LOOP_OFF]:
			_own(_mi("LoopHalo", halo, _mat(Color(0.6, 0.9, 1.0), 0.2, 0.0, 3.0), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), e + Vector3(0, LOOP_R, zo + 4.0 * signf(zo + 0.01)))), g)
	# The spirals' cores: a slow column of light up each one.
	for c: Vector3 in [SPIRAL_UP, SPIRAL_DOWN]:
		var core := _mat(Color(0.6, 0.85, 1.0, 0.18), 0.5, 0.0, 2.0)
		core.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		core.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		core.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_own(_mi("SpiralCore", _cyl(6.0, 110.0, 2.5, 24), core, Transform3D(Basis.IDENTITY, Vector3(c.x, V + 34.0, c.z))), g)
		_light("SpiralLight", Vector3(c.x, V + 36.0, c.z), Color(0.6, 0.85, 1.0), 4.0, 70.0, g)
	# Asteroids drifting across the ribbon on set paths.
	var af := _frame(_nd("asteroids"))
	var ap: Vector3 = af[0]
	var ar: Vector3 = af[2]
	var afw: Vector3 = af[1]
	var lanes: Array = []
	for o in [-14.0, 0.0, 14.0]:
		var pts := PackedVector3Array()
		pts.append(ap + afw * o - ar * 30.0 + Vector3(0, 4, 0))
		pts.append(ap + afw * (o + 4.0) + Vector3(0, 4, 0))
		pts.append(ap + afw * (o + 8.0) + ar * 30.0 + Vector3(0, 4, 0))
		lanes.append(pts)
	var run := Node3D.new()
	run.name = "Asteroids"
	run.set_script(load("res://scripts/pinball_run.gd"))
	run.set("lanes", lanes)
	run.set("rock", true)
	run.set("radius", 2.6)
	run.set("speed", 14.0)
	run.position = ap
	_own(run, g)
	# The bright opening at the end, and the way back.
	var lf := _frame(_nd("return"))
	var lp: Vector3 = lf[0]
	var ring := _mat(Color(1.0, 0.98, 0.9), 0.2, 0.0, 6.0)
	_own(_mi("Opening", _cyl(14.0, 0.4, -1.0, 40), _mat(Color(1.0, 1.0, 1.0, 0.9), 0.2, 0.0, 8.0), Transform3D(Basis.looking_at(lf[1], Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5), lp + Vector3(0, 6, 0) + (lf[1] as Vector3) * 3.0)), g)
	_own(_mi("OpeningRing", _cyl(15.5, 0.6, -1.0, 40), ring, Transform3D(Basis.looking_at(lf[1], Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5), lp + Vector3(0, 6, 0) + (lf[1] as Vector3) * 2.6)), g)
	_light("OpeningLight", lp + Vector3(0, 6, 0), Color(1.0, 0.97, 0.9), 6.0, 60.0, g)
	var back := _frame(_nd("grand_east"))
	portal_out = Transform3D(Basis.looking_at(back[1], Vector3.UP), (back[0] as Vector3) + Vector3(0, 0.6, 0))
	var pb := Area3D.new()
	pb.name = "ReturnPortal"
	pb.set_script(load("res://scripts/portal.gd"))
	pb.set("size", Vector3(18, 9, 3))
	pb.set("exit", portal_out)
	pb.transform = Transform3D(Basis.looking_at(Vector3(lf[1].x, 0, lf[1].z).normalized(), Vector3.UP), lp + Vector3(0, -1.0, 0))
	_own(pb, g)
	_sfx_loop("VoidHum", "res://assets/sfx/hum_loop.wav", VOID_C + Vector3(0, 10, 0), -14.0, 200.0, g)


## How far `p` is from the void's road (every turn of it, at any height
## nearby) and from the loops.
func _void_clear(p: Vector3) -> float:
	var best := 9999.0
	for s in dense:
		var q: Vector3 = s.p
		if q.y > -100.0 or absf(q.y - p.y) > 14.0:
			continue
		best = minf(best, Vector2(q.x - p.x, q.z - p.z).length() - float(s.w) * 0.5)
	for l: Vector3 in [LOOP1, LOOP2]:
		var lc := Vector3(l.x, V + l.y + LOOP_R, l.z - LOOP_OFF * 0.5)
		best = minf(best, p.distance_to(lc) - LOOP_R - 8.0)
	return best


func _city() -> void:
	var g := _group("Hartford")
	for i in 40:
		var x := rng.randf_range(GRID_X0 + 30.0, GRID_X1 - 30.0)
		var z := rng.randf_range(GRID_Z0 + 30.0, GRID_Z1 - 30.0)
		if _rect_dist(x, z, SITE) < 25.0:
			continue
		var h := rng.randf_range(12, 50)
		_own(_mi("Block%d" % i, _box(Vector3(rng.randf_range(16, 30), h, rng.randf_range(16, 30))), _mat(Color(0.62, 0.58, 0.52).lerp(Color(0.5, 0.42, 0.38), rng.randf())), Transform3D(Basis.IDENTITY, Vector3(x, _ground_at(x, z) + h * 0.5, z))), g)
	_trees(160, GRID_X0, GRID_Z0, GRID_X1, GRID_Z1, func(x, z, _gy): return _rect_dist(x, z, SITE) > 10.0 or z > 60.0 and _road_clear(x, z) > 8.0, g, Color(0.2, 0.4, 0.16), Color(0.3, 0.5, 0.2), 8.0)


## The main road's height at the sample nearest (in plan) to `p`, among
## those within 6 m of height `near_y` (the loops' level, not the museum).
func _road_y_near(p: Vector3, near_y: float) -> float:
	var best := INF
	var y := near_y
	for smp in dense:
		var q: Vector3 = smp.p
		if absf(q.y - near_y) > 6.0:
			continue
		var d := Vector2(q.x - p.x, q.z - p.z).length()
		if d < best:
			best = d
			y = q.y
	return y


# ---------------------------------------------------------------- concept
func _canvas_quad(size: Vector2) -> QuadMesh:
	var q := QuadMesh.new()
	q.size = size
	return q


## (Nov 26, Rauel) The real paintings (public domain; assets/textures/
## paintings/CREDITS.md): lit like the rest of the hall.
const VOID_ART := ["spare_1", "spare_4", "spare_5"]
var void_art := 0


func _art(file: String) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/paintings/%s.jpg" % file)
	m.roughness = 0.8
	return m


## (Before Nov 26: a landscape painted by the shader, every canvas its own.)
func _painting(i: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/painting.gdshader")
	m.set_shader_parameter("seed", float(i) * 1.37 + 0.5)
	return m


func _concept() -> void:
	var g := _group("Concept")
	_hall_dress()
	_statues(g)
	_planters_and_stanchions()
	_flush_parts(g)


## The Grand Hall: red walls over a marble wainscot with a gold rail,
## Corinthian capitals and bases on the columns.
func _hall_dress() -> void:
	var c: Vector3 = HALL[0]
	var s: Vector3 = HALL[1]
	var red := _mat(Color(0.62, 0.12, 0.13), 0.85)
	var marble := _mat(Color(0.93, 0.9, 0.84), 0.35)
	var gold := _mat(Color(0.9, 0.7, 0.3), 0.3, 0.85)
	# A polished marble floor with a red carpet band round the walls.
	var gy := _ground_at(c.x, c.z)
	_part(_box(Vector3(s.x - 1.2, 0.06, s.z - 1.2)), _mat(Color(0.86, 0.82, 0.74), 0.22), Transform3D(Basis.IDENTITY, Vector3(c.x, gy + 0.03, c.z)))
	for spec in [[Vector3(c.x - s.x * 0.5 + 2.6, 0, c.z), Vector3(2.4, 0.07, s.z - 2.0)], [Vector3(c.x + s.x * 0.5 - 2.6, 0, c.z), Vector3(2.4, 0.07, s.z - 2.0)]]:
		_part(_box(spec[1]), _mat(Color(0.62, 0.08, 0.1), 0.9), Transform3D(Basis.IDENTITY, (spec[0] as Vector3) + Vector3(0, gy + 0.05, 0)))
	var walls := [
		[Vector3(c.x - s.x * 0.5 + 0.55, 0, 0), Vector3(1, 0, 0), c.z - s.z * 0.5, c.z + s.z * 0.5, true],
		[Vector3(c.x + s.x * 0.5 - 0.55, 0, 0), Vector3(-1, 0, 0), c.z - s.z * 0.5, c.z + s.z * 0.5, true],
		[Vector3(0, 0, c.z - s.z * 0.5 + 0.55), Vector3(0, 0, 1), c.x - s.x * 0.5, c.x + s.x * 0.5, false],
	]
	for w in walls:
		var plane: Vector3 = w[0]
		var inn: Vector3 = w[1]
		var along_z: bool = w[4]
		var u: float = float(w[2]) + 1.5
		while u < float(w[3]) - 1.5:
			var p := Vector3(plane.x, 0, u) if along_z else Vector3(u, 0, plane.z)
			if _road_clear(p.x, p.z) > 3.0:
				var b := Basis.looking_at(-inn, Vector3.UP)
				_part(_box(Vector3(3.05, 11.0, 0.06)), red, Transform3D(b, p + Vector3(0, 9.0, 0)))
				_part(_box(Vector3(3.05, 3.4, 0.12)), marble, Transform3D(b, p + Vector3(0, 1.9, 0)))
				_part(_box(Vector3(3.05, 0.25, 0.2)), gold, Transform3D(b, p + Vector3(0, 3.65, 0)))
				_part(_box(Vector3(3.05, 0.5, 0.25)), marble, Transform3D(b, p + Vector3(0, 14.4, 0)))
			u += 3.0
	for x in [-11.0, 15.5]:
		for i in 7:
			var p := Vector3(x, 0.0, 12.0 - i * 11.0)
			if _road_clear(p.x, p.z) < 1.2:
				continue
			_part(_box(Vector3(2.8, 0.8, 2.8)), marble, Transform3D(Basis.IDENTITY, p + Vector3(0, 0.4, 0)))
			_part(_cyl(1.25, 0.5, 1.25, 16), marble, Transform3D(Basis.IDENTITY, p + Vector3(0, 0.95, 0)))
			_part(_cyl(1.1, 1.4, 1.6, 16), marble, Transform3D(Basis.IDENTITY, p + Vector3(0, 13.1, 0)))
			_part(_box(Vector3(3.4, 0.6, 3.4)), marble, Transform3D(Basis.IDENTITY, p + Vector3(0, 14.1, 0)))
			for k in 8:
				var a := TAU * k / 8.0
				_part(_sphere(0.35, 6), gold, Transform3D(Basis.IDENTITY, p + Vector3(cos(a) * 1.45, 13.3, sin(a) * 1.45)))


## Marble statues on plinths and a black rearing horse in the hall.
func _statues(g: Node) -> void:
	var marble := _mat(Color(0.94, 0.92, 0.88), 0.4)
	var bronze := _mat(Color(0.1, 0.1, 0.11), 0.3, 0.6)
	var c: Vector3 = HALL[0]
	var s: Vector3 = HALL[1]
	var n := 0
	for _tries in 300:
		if n >= 5:
			break
		var p := Vector3(rng.randf_range(c.x - s.x * 0.5 + 4.0, c.x + s.x * 0.5 - 4.0), 0.0, rng.randf_range(c.z - s.z * 0.5 + 4.0, c.z + s.z * 0.5 - 4.0))
		if _road_clear(p.x, p.z) < 3.5:
			continue
		p.y = _ground_at(p.x, p.z)
		var b := Basis(Vector3.UP, rng.randf() * TAU)
		_solid_box("StatuePlinth%d" % n, Vector3(2.4, 2.0, 2.4), Transform3D(b, p + Vector3(0, 1.0, 0)), marble, g)
		var top := p + Vector3(0, 2.0, 0)
		if n == 0:
			# The horse, rearing.
			var hb := b * Basis(Vector3.RIGHT, -0.5)
			_part(_sphere(1.0, 12), bronze, Transform3D(hb * Basis.from_scale(Vector3(0.7, 0.75, 1.5)), top + Vector3(0, 2.2, 0)))
			_part(_cyl(0.35, 2.0, 0.28, 8), bronze, Transform3D(hb * Basis(Vector3.RIGHT, -0.4), top + hb * Vector3(0, 1.0, -1.6) + Vector3(0, 2.2, 0)))
			_part(_box(Vector3(0.45, 0.5, 1.1)), bronze, Transform3D(hb, top + hb * Vector3(0, 1.9, -2.3) + Vector3(0, 2.2, 0)))
			for lx: float in [-0.35, 0.35]:
				_part(_cyl(0.16, 1.8, 0.12, 6), bronze, Transform3D(Basis.IDENTITY, top + b * Vector3(lx, 0.9, 0.9)))
				_part(_cyl(0.16, 1.4, 0.12, 6), bronze, Transform3D(hb * Basis(Vector3.RIGHT, 1.1), top + hb * Vector3(lx, -0.2, -1.2) + Vector3(0, 2.2, 0)))
			_part(_cyl(0.2, 1.6, 0.05, 6), bronze, Transform3D(b * Basis(Vector3.RIGHT, 0.9), top + b * Vector3(0, 1.4, 1.6)))
		else:
			# A standing figure: legs, robe, torso, arms, head.
			_part(_cyl(0.55, 1.6, 0.45, 10), marble, Transform3D(Basis.IDENTITY, top + Vector3(0, 0.8, 0)))
			_part(_cyl(0.42, 1.4, 0.5, 10), marble, Transform3D(Basis.IDENTITY, top + Vector3(0, 2.3, 0)))
			_part(_sphere(0.32, 10), marble, Transform3D(Basis.IDENTITY, top + Vector3(0, 3.35, 0)))
			for sx: float in [-1.0, 1.0]:
				_part(_cyl(0.12, 1.3, 0.1, 6), marble, Transform3D(b * Basis(Vector3.FORWARD, sx * 0.25), top + b * Vector3(sx * 0.55, 2.3, 0)))
		n += 1


## Topiary balls in dark planters and brass stanchions with red rope along
## the road in the Grand Hall.
func _planters_and_stanchions() -> void:
	var pot := _mat(Color(0.18, 0.18, 0.2), 0.5, 0.3)
	var leaf := _mat(Color(0.24, 0.45, 0.16), 0.9)
	var brass := _mat(Color(0.82, 0.62, 0.25), 0.3, 0.85)
	var rope := _mat(Color(0.65, 0.08, 0.1), 0.7)
	var c: Vector3 = HALL[0]
	var s: Vector3 = HALL[1]
	var hall := Rect2(c.x - s.x * 0.5, c.z - s.z * 0.5, s.x, s.z)
	var d := 0.0
	var k := 0
	while d < road_len:
		var f := _frame(d)
		var p: Vector3 = f[0]
		if hall.grow(-2.0).has_point(Vector2(p.x, p.z)) and p.y < 3.0:
			for sd: float in [-1.0, 1.0]:
				var q: Vector3 = p + (f[2] as Vector3) * sd * (_width_at(d) * 0.5 + 1.0)
				if _road_clear(q.x, q.z) < 0.5:
					continue
				var gy := _ground_at(q.x, q.z)
				if k % 4 == 0:
					var pq: Vector3 = p + (f[2] as Vector3) * sd * (_width_at(d) * 0.5 + 2.4)
					if _road_clear(pq.x, pq.z) > 1.4:
						_part(_box(Vector3(1.4, 1.1, 1.4)), pot, Transform3D(Basis.IDENTITY, Vector3(pq.x, gy + 0.55, pq.z)))
						_part(_sphere(0.9, 10), leaf, Transform3D(Basis.IDENTITY, Vector3(pq.x, gy + 1.9, pq.z)))
						_part(_sphere(0.6, 10), leaf, Transform3D(Basis.IDENTITY, Vector3(pq.x, gy + 2.9, pq.z)))
				_part(_cyl(0.07, 1.1, 0.07, 6), brass, Transform3D(Basis.IDENTITY, Vector3(q.x, gy + 0.55, q.z)))
				_part(_sphere(0.12, 6), brass, Transform3D(Basis.IDENTITY, Vector3(q.x, gy + 1.15, q.z)))
				_part(_cyl(0.25, 0.08, 0.25, 8), brass, Transform3D(Basis.IDENTITY, Vector3(q.x, gy + 0.04, q.z)))
				var nf := _frame(d + 2.5)
				var q2: Vector3 = (nf[0] as Vector3) + (nf[2] as Vector3) * sd * (_width_at(d + 2.5) * 0.5 + 1.0)
				_beam(Vector3(q.x, gy + 1.0, q.z), Vector3(q2.x, _ground_at(q2.x, q2.z) + 1.0, q2.z), 0.04, rope, 4)
		d += 2.5
		k += 1
