extends "res://tools/track_kit.gd"
## Track: Gillette Castle (East Haddam, CT), from the Connecticut track bible.
## The theatrical, mechanically hostile one. River road along the
## Connecticut (the ferry crossing behind) → three switchbacks up through
## the woods, over the estate railway → the castle reveal → the Grand Hall's
## swinging hammers and fire arms → the tight tower spiral → the rooftop
## terrace → down to the glass conservatory (more fire) → the dark railway
## tunnel, with a wet drainage-channel shortcut → the gravel cliff descent
## → back along the river.
## Run: godot --headless --path . --script res://tools/build_gillette.gd

const RIVER_X := -52.0          # the water starts west of this
const RIVER_Y := -0.8
const PLATEAU := 48.0
# (Oct 11, Rauel: "the spiral going up the tower a bit too tight". The road
# up it is 8.5 wide, was 6, on a wider turn (11 m, was 10); the tower is
# bigger round it (and 2 m further east, clear of the castle's east wall).)
const TOWER := Vector2(177, -10)
const TOWER_R := 16.2           # outer wall (centre of the stone)
const SPIRAL_R := 11.0
const SPIRAL_W := 8.5
const CORE_R := 6.4
const TOWER_TOP := 64.0
const CASTLE := Rect2(80, -40, 80, 60)   # x, z, w, d of the main block
const CONS := Rect2(85, 40, 80, 36)      # the conservatory (wider since Oct 8)
var drain: Dictionary
var drain_pts: Array = []


func _configure() -> void:
	OUT = "res://scenes/tracks/gillette_castle.tscn"
	TRACK_ID = "gillette_castle"
	TRACK_NAME = "Gillette Castle"
	MUSIC = "castle"
	KILL_HEIGHT = -8.0
	GRID_X0 = -420.0
	GRID_Z0 = -380.0
	GRID_X1 = 420.0
	GRID_Z1 = 440.0
	TERRAIN_SURFACE = "sand"
	TERRAIN_PARAMS = {"volcano": Vector2(9999, 9999), "lake": Vector3(9999, 9999, 1), "gravel_zone": Vector4(0, 0, 0, 0),
		"grass_a": Color(0.25, 0.42, 0.16), "grass_b": Color(0.18, 0.32, 0.12)}
	SKY = {"top": Color(0.3, 0.45, 0.72), "horizon": Color(0.78, 0.8, 0.82), "ground": Color(0.25, 0.28, 0.22)}
	SUN = {"color": Color(1.0, 0.9, 0.75), "energy": 1.05, "rot": Vector3(-34, 120, 0)}
	FOG = {"color": Color(0.72, 0.76, 0.8), "density": 0.0005}
	LOOK = {"sky": "rural_asphalt_road", "warmth": 0.75, "sun_el": 32, "nature": true, "roadside": true, "kerbs": true}
	# No roadside bushes in the river, the castle or the conservatory.
	DRESS_OK = func(x, z, gy):
		if x < RIVER_X + 2.0 and gy < RIVER_Y + 0.6:
			return false
		return _rect_dist(x, z, CASTLE.position.x - 6.0, CASTLE.position.y - 6.0, CASTLE.end.x + 20.0, CONS.end.y + 6.0) > 0.5
	CHECKPOINTS = ["start", "river_n", "hp1", "hp2", "hp3", "hall_in", "tower_mid", "terrace", "cons_out", "tunnel_in", "tunnel_out", "hpd1", "hpd2"]
	PADS = [["ferry_view", 0.0, 0.0], ["leg2", 0.0, 0.0], ["terrace", -6.0, 0.0], ["cliff_low", 0.0, 0.0]]
	ITEM_ROWS = [[0, 1, 0.5], [3, 4, 0.45], [8, 9, 0.5], [12, 0, 0.4]]
	AMBIENCE_SPOTS = []
	WIND_DB = -20.0
	ROAD_SIDE_COLOR = Color(0.45, 0.42, 0.38)


# ---------------------------------------------------------------- route
func _route() -> void:
	# River Road: narrow, cracked, the Connecticut on the left, stone wall
	# and woods on the right.
	_pt(-36, 0.4, 240, 12, 6, "", 0, 1, 1)
	_pt(-34, 0.4, 165, 12, 6, "start", 0, 1, 1)
	_pt(-38, 0.4, 95, 12, 6, "", 0, 1, 1)
	_pt(-31, 0.4, 25, 12, 6, "ferry_view", 0, 1, 1)
	_pt(-39, 0.4, -45, 12, 6, "", 0, 1, 1)
	_pt(-33, 0.6, -115, 12, 6, "river_n", 0, 1, 1)
	# Up into the woods: three switchbacks, each a little tighter.
	_pt(-20, 1.5, -170, 11, 6)
	_pt(15, 4, -200, 10, 6, "climb")
	_pt(70, 8, -212, 10, 6)
	_pt(125, 12, -206, 10, 6)
	_pt(158, 14, -192, 10, 6)
	_pt(168, 15, -172, 10, 6, "hp1")
	_pt(152, 16, -157, 10, 6)
	_pt(110, 20, -150, 10, 6, "leg2")
	_pt(65, 24, -146, 10, 6)
	_pt(32, 27, -139, 9, 6)
	_pt(21, 28, -123, 9, 6, "hp2")
	_pt(34, 29, -108, 9, 6)
	_pt(70, 33, -104, 9, 6, "rail_x")
	_pt(120, 38, -100, 9, 6)
	_pt(160, 42, -97, 9, 6)
	_pt(190, 44, -88, 9, 6)
	_pt(197, 45, -70, 9, 6, "hp3")
	_pt(184, 47, -56, 10, 6)
	# The castle reveal: along the north face, round the west end, in.
	_pt(150, PLATEAU, -55, 11, 8)
	_pt(110, PLATEAU, -58, 11, 8, "castle_n")
	_pt(78, PLATEAU, -50, 11, 8)
	_pt(64, PLATEAU, -34, 11, 8)
	_pt(70, PLATEAU, -21, 12, 8)
	# The Grand Hall: polished flagstones, hammers and fire.
	_pt(82, PLATEAU, -18, 16, 10, "hall_in", 0, 0, 0)
	_pt(100, PLATEAU, -12, 16, 10, "", 0, 0, 0)
	_pt(118, PLATEAU, -22, 16, 10, "", 0, 0, 0)
	_pt(136, PLATEAU, -13, 16, 10, "", 0, 0, 0)
	_pt(152, PLATEAU, -18, 14, 10, "hall_out", 0, 0, 3)
	_pt(165, PLATEAU, -20, SPIRAL_W, 8, "tower_door", 0, 0, 3)
	# The tower: a tight, steep spiral between stone walls, a turn and a half.
	var n := 54
	for i in range(1, n + 1):
		var k := float(i) / n
		var deg := lerpf(-90.0, 450.0, k)
		var a := deg_to_rad(deg)
		var nm := ""
		if i == n / 2:
			nm = "tower_mid"
		elif i == n:
			nm = "tower_top"
		_pt(TOWER.x + SPIRAL_R * cos(a), lerpf(PLATEAU, TOWER_TOP, k), TOWER.y + SPIRAL_R * sin(a), SPIRAL_W, 8, nm, 0, 0, 0)
	# Out onto the roof: sky at last. Short and fast.
	_pt(160, TOWER_TOP, 0, 9, 8, "tower_exit", 0, 0, 3)
	_pt(138, TOWER_TOP, -2, 10, 8, "terrace", 0, 0, 3)
	_pt(110, TOWER_TOP, 4, 10, 8, "", 0, 0, 3)
	_pt(88, TOWER_TOP, 0, 10, 8, "", 0, 0, 3)
	# Down the stone ramp outside the west wall.
	_pt(71, 62, 8, 9, 8, "", 0, 1, 3)
	_pt(62, 57, 26, 9, 8, "", 0, 1, 3)
	_pt(66, 52, 44, 9, 8, "", 0, 1, 3)
	_pt(78, 49, 56, 9, 8)
	# The conservatory: glass, steam, a slick floor, and fire again.
	# (Oct 8, Rauel: MUCH wider, so the fire can be driven round.)
	_pt(90, PLATEAU, 58, 15, 10, "cons_in", 0, 0, 0)
	_pt(107, PLATEAU, 59, 21, 10, "", 0, 0, 0)
	_pt(124, PLATEAU, 57.5, 22, 10, "", 0, 0, 0)
	_pt(142, PLATEAU, 59, 21, 10, "", 0, 0, 0)
	_pt(158, PLATEAU, 58, 14, 10, "cons_out", 0, 0, 3)
	# The railway yard, and into the tunnel through the ridge. (Barriers
	# from the conservatory door: cars came out wide and wedged themselves
	# against the tunnel's left jamb.)
	_pt(176, 47, 62, 12, 7, "rail_yard")
	_pt(192, 46, 77, 10, 7, "tunnel_in", 0, 0, 0)
	_pt(200, 45, 98, 10, 7, "", 0, 0, 0)
	_pt(203, 44, 114, 10, 7, "split", 0, 0, 0)
	_pt(222, 43, 134, 10, 7, "", 0, 0, 0)
	_pt(226, 42, 150, 10, 7, "", 0, 0, 0)
	_pt(212, 41, 168, 10, 7, "rejoin", 0, 0, 0)
	_pt(190, 38, 186, 10, 7, "", 0, 0, 0)
	_pt(166, 35, 198, 10, 7, "tunnel_out", 0, 0, 0)
	# Out into daylight, already going downhill: gravel switchbacks with the
	# drop on the outside and rock on the inside.
	_pt(130, 32, 206, 10, 7, "cliff", 0, 1, 0)
	_pt(90, 28, 210, 10, 5, "", 0, 1, 0)
	_pt(45, 24, 212, 10, 7, "", 0, 1, 0)
	_pt(18, 22, 220, 9, 7, "", 0, 1,3)
	_pt(14, 21, 238, 9, 5, "hpd1", 0, 1,3)
	_pt(28, 20, 250, 9, 7, "", 0, 1,3)
	_pt(70, 16, 254, 10, 7, "", 0, 1, 0)
	_pt(110, 12, 256, 10, 5, "", 0, 1, 0)
	_pt(140, 10, 262, 9, 7, "", 0, 1,3)
	_pt(145, 9, 280, 9, 5, "hpd2", 0, 1,3)
	_pt(128, 8, 292, 9, 7, "", 0, 1,3)
	_pt(80, 5, 296, 10, 7, "", 0, 1, 0)
	_pt(30, 3, 298, 10, 7, "cliff_low", 0, 1, 0)
	_pt(-10, 1, 292, 11, 6, "", 0, 1, 0)
	# River return.
	_pt(-30, 0.5, 274, 12, 6, "", 0, 1, 1)
	_close()


func _side_roads() -> void:
	# The drainage channel: lower, narrower, straighter, wet.
	var c: Array = []
	_sp(c, 203, 44, 114, 8, 8, "dr_a", 0, 0, 0)
	_sp(c, 203.5, 43.0, 124, 6, 8, "", 0, 0, 0)
	_sp(c, 204, 42.4, 140, 5.5, 8, "dr_mid", 0, 0, 0)
	_sp(c, 207, 41.8, 156, 6, 8, "", 0, 0, 0)
	_sp(c, 212, 41, 168, 8, 8, "dr_b", 0, 0, 0)
	drain = _side_road("Drainage", c)
	drain.path.set("ai_follow", true)
	for s in drain.dense:
		drain_pts.append(s.p)


# ---------------------------------------------------------------- ground
func _rect_dist(x: float, z: float, x0: float, z0: float, x1: float, z1: float) -> float:
	var dx := maxf(maxf(x0 - x, x - x1), 0.0)
	var dz := maxf(maxf(z0 - z, z - z1), 0.0)
	return Vector2(dx, dz).length()


func _base_height(x: float, z: float) -> float:
	# The castle hill: a plateau with a ridge running south, falling away
	# steeply to the river and to the south.
	var dp := _rect_dist(x, z, 40, -80, 210, 70)
	var dr := _rect_dist(x, z, 150, 60, 245, 196)
	var hill := maxf(52.0 * (1.0 - smoothstep(0.0, 150.0, dp)), 54.0 * (1.0 - smoothstep(0.0, 110.0, dr)))
	# Across the river: wooded hills on the far bank.
	var far := 26.0 * smoothstep(-240.0, -380.0, x)
	var h := maxf(hill, far) + 2.0
	# Down to the river.
	if x < RIVER_X + 25.0:
		h = lerpf(RIVER_Y - 2.5, h, smoothstep(RIVER_X - 20.0, RIVER_X + 25.0, x))
	return h


func _in_tunnel(nearest: Dictionary) -> bool:
	if nearest.is_empty() or not nearest.has("d"):
		return false
	var d: float = nearest.d
	return d > float(named["tunnel_in"]) and d < float(named["tunnel_out"])


func _drain_dist(x: float, z: float) -> float:
	var best := 1e9
	for p: Vector3 in drain_pts:
		best = minf(best, Vector2(p.x - x, p.z - z).length())
	return best


func _ground_post(x: float, z: float, h: float, dmin: float, nearest: Dictionary) -> float:
	var ry := 0.0
	if not nearest.is_empty():
		ry = (nearest.p as Vector3).y
	# The tunnel runs in an open cut under its own roof: keep the ground
	# well down along it (the cover rock goes on top).
	var tunnel := _in_tunnel(nearest) and dmin < 30.0
	var dd := 99.0
	if not drain_pts.is_empty() and x > 180.0 and x < 240.0 and z > 100.0 and z < 180.0:
		dd = _drain_dist(x, z) - 4.0
	if tunnel or dd < 30.0:
		var e := minf(dmin if tunnel else 99.0, dd)
		var floor_y := ry - 0.3 if tunnel else 40.5
		if e < 6.0:
			h = minf(h, floor_y)
		else:
			h = minf(h, lerpf(floor_y, h, smoothstep(6.0, 30.0, e)))
	# The tower floor: flush with the bottom of the ramp, so slipping off the
	# first bend is just a bump.
	if Vector2(x - TOWER.x, z - TOWER.y).length() < TOWER_R + 3.0:
		return PLATEAU - 0.04
	# Inside the castle and conservatory the floor is the road; keep the
	# plateau flat round them.
	if _rect_dist(x, z, CASTLE.position.x - 10.0, CASTLE.position.y - 10.0, CASTLE.end.x + 25.0, CONS.end.y + 8.0) < 1.0:
		h = minf(h, PLATEAU - 0.4) if not tunnel else h
	# The river bed.
	if x < RIVER_X:
		h = minf(h, lerpf(RIVER_Y - 0.4, RIVER_Y - 3.0, smoothstep(RIVER_X, RIVER_X - 25.0, x)))
	return h


# ---------------------------------------------------------------- features
func _features() -> void:
	_root.set_meta("headlights", true)
	_river()
	_river_road()
	_woods_and_rail()
	_castle()
	_grand_hall()
	_tower()
	_terrace()
	_conservatory()
	_tunnel()
	_cliff()


var _stone_mat: ShaderMaterial


## Grey fieldstone with faint courses (the rock shader, re-coloured).
func _stone() -> Material:
	if _stone_mat == null:
		_stone_mat = ShaderMaterial.new()
		_stone_mat.shader = load("res://shaders/rock.gdshader")
		_stone_mat.set_shader_parameter("deep", Color(0.3, 0.29, 0.27))
		_stone_mat.set_shader_parameter("burnt", Color(0.42, 0.4, 0.37))
		_stone_mat.set_shader_parameter("bright", Color(0.52, 0.5, 0.46))
		_stone_mat.set_shader_parameter("gold", Color(0.58, 0.55, 0.5))
		_stone_mat.set_shader_parameter("layer_size", 1.1)
	return _stone_mat


func _river() -> void:
	var g := _group("River")
	var water := ShaderMaterial.new()
	water.shader = load("res://shaders/sea.gdshader")
	water.set_shader_parameter("shallow", Color(0.2, 0.32, 0.3))
	water.set_shader_parameter("deep", Color(0.08, 0.17, 0.2))
	water.set_shader_parameter("shore_point", Vector2(RIVER_X, 0))
	_own(_mi("Water", _plane(Vector2(2600, 3000)), water, Transform3D(Basis.IDENTITY, Vector3(RIVER_X - 1300.0 + 4.0, RIVER_Y, 0))), g)
	_catch("RiverCatch", Vector3(RIVER_X - 1306.0, RIVER_Y - 5.9, 0), Vector3(2600, 10, 3000), 0.0, g)
	# The ferry: a flat barge with a wheelhouse and a couple of cars, going
	# slowly back and forth across the river.
	var mover := Node3D.new()
	mover.name = "Ferry"
	mover.set_script(load("res://scripts/mover.gd"))
	mover.set("from", Vector3(RIVER_X - 22.0, RIVER_Y + 0.4, 35))
	mover.set("to", Vector3(-235, RIVER_Y + 0.4, 55))
	mover.set("speed", 3.0)
	mover.set("pause", 6.0)
	mover.set("radius", 6.0)
	var boat := Node3D.new()
	boat.name = "Boat"
	boat.add_child(_mi("Deck", _box(Vector3(9, 1.2, 22)), _mat(Color(0.25, 0.3, 0.35), 0.7)))
	boat.add_child(_mi("Rail", _box(Vector3(9.2, 0.6, 22.2)), _mat(Color(0.85, 0.85, 0.8)), Transform3D(Basis.IDENTITY, Vector3(0, 0.9, 0))))
	boat.add_child(_mi("Wheelhouse", _box(Vector3(3, 3, 3)), _mat(Color(0.9, 0.9, 0.85)), Transform3D(Basis.IDENTITY, Vector3(5.6, 2.0, 0))))
	boat.add_child(_mi("CarA", _box(Vector3(2.2, 1.5, 4.4)), _mat(Color(0.7, 0.1, 0.1), 0.4, 0.3), Transform3D(Basis.IDENTITY, Vector3(-1.5, 1.4, -5))))
	boat.add_child(_mi("CarB", _box(Vector3(2.2, 1.5, 4.4)), _mat(Color(0.15, 0.3, 0.6), 0.4, 0.3), Transform3D(Basis.IDENTITY, Vector3(-1.5, 1.4, 4))))
	mover.add_child(boat)
	_own(mover, g)
	_label("CHESTER–HADLYME FERRY", Vector3(RIVER_X - 10.0, 3.0, 30), Vector3(1, 0, 0), 70, Color(1, 1, 0.9), g)
	# Ferry landing on this bank.
	_solid_box("Landing", Vector3(14, 1.0, 12), Transform3D(Basis.IDENTITY, Vector3(RIVER_X - 4.0, RIVER_Y + 0.6, 32)), _mat(Color(0.4, 0.38, 0.35)), g)
	for z in [200.0, 90.0, -20.0, -130.0, 280.0]:
		_loop_at("River%d" % int(z), "res://assets/sfx/river_loop.ogg", Vector3(RIVER_X - 6.0, 0, z), -8.0, 24.0, g)
	# Far bank woods.
	_trees(900, -420.0, -380.0, -110.0, 440.0, func(x, _z, gy): return x < RIVER_X - 60.0 and gy > RIVER_Y + 0.5, g, Color(0.14, 0.3, 0.12), Color(0.24, 0.4, 0.15), 6.0, Vector2(9.0, 15.0), true)


func _loop_at(node_name: String, file: String, pos: Vector3, db: float, unit: float, parent: Node) -> void:
	var p := AudioStreamPlayer3D.new()
	p.name = node_name
	p.stream = load(file)
	p.bus = "Ambience"
	p.volume_db = db
	p.unit_size = unit
	p.max_distance = unit * 6.0
	p.autoplay = true
	p.position = pos
	_own(p, parent)


func _river_road() -> void:
	var g := _group("RiverRoad")
	# An old fieldstone wall on the uphill side.
	_edge_walls("StoneWall", _nd("start", -80.0), _nd("river_n", 30.0), 1.0, 1.0, _stone(), g, 0.8, 0.9, 0.6)
	_edge_walls("StoneWallSouth", _nd("cliff_low", 40.0), road_len - 0.5, 1.0, 1.0, _stone(), g, 0.8, 0.9, 0.6)
	_label("GILLETTE CASTLE STATE PARK ↑", _beside("river_n", 30.0, 10.0) + Vector3(0, 4, 0), -(_frame(_nd("river_n", 30.0))[1] as Vector3), 80, Color(0.95, 0.9, 0.7), g)
	_label("OVERSCALE RC · GILLETTE CASTLE", _beside("start", 25.0, 0.0) + Vector3(0, 7, 0), -(_frame(_nd("start", 25.0))[1] as Vector3), 110, Color(1, 0.85, 0.35), g)
	for i in 14:
		var d := _nd("start", -60.0 + i * 22.0)
		_pothole(_xform_on(d, rng.randf_range(-3.5, 3.5), 0.0).origin, rng.randf_range(0.9, 1.3), false, g)


func _woods_and_rail() -> void:
	var g := _group("Woods")
	# Dense forest on the hill, clear of the roads and the castle grounds.
	var forest := func(x: float, z: float, gy: float) -> bool:
		if x < RIVER_X + 8.0:
			return false
		if _rect_dist(x, z, CASTLE.position.x - 26.0, CASTLE.position.y - 26.0, 235.0, CONS.end.y + 20.0) < 1.0:
			return false
		if x > 175.0 and x < 245.0 and z > 60.0 and z < 205.0 and gy < 46.0:
			return false   # the tunnel cut
		if x > 30.0 and x < 215.0 and z > -97.0 and z < -40.0:
			return false   # open lawn below the castle: the reveal from the climb
		return true
	_trees(2400, -40.0, -380.0, 420.0, 440.0, forest, g, Color(0.12, 0.28, 0.1), Color(0.22, 0.38, 0.14), 6.0, Vector2(10.0, 17.0), true)
	_trees(900, -40.0, -380.0, 420.0, 440.0, forest, g, Color(0.2, 0.36, 0.13), Color(0.32, 0.48, 0.17), 6.5, Vector2(8.0, 13.0))
	_rocks(220, -40.0, -260.0, 300.0, 380.0, func(_x, _z, gy): return gy > 2.0, g, Vector2(0.8, 2.6), Color(0.42, 0.4, 0.37), 4.0)
	# The estate's narrow-gauge railway: across the road on the third leg,
	# into the woods both ways. (You'll be driving its tunnel later.)
	var rail := _mat(Color(0.3, 0.27, 0.25), 0.4, 0.7)
	var tie := _mat(Color(0.3, 0.22, 0.15), 0.95)
	var line := [Vector2(-10, -126), Vector2(30, -116), Vector2(70, -104), Vector2(110, -88), Vector2(150, -78)]
	var ties: Array = []
	var rails: Array = []
	for i in line.size() - 1:
		var a: Vector2 = line[i]
		var b: Vector2 = line[i + 1]
		var dir := (b - a).normalized()
		var side := Vector2(-dir.y, dir.x)
		var l := a.distance_to(b)
		var t := 0.0
		while t < l:
			var p := a + dir * t
			var on_road := _road_clear(p.x, p.y) < 0.5
			var gy := _ground_at(p.x, p.y)
			if on_road:
				gy = _main_y_near(p.x, p.y)
			var basis := Basis.looking_at(Vector3(side.x, 0, side.y), Vector3.UP)
			ties.append(Transform3D(basis, Vector3(p.x, gy + 0.03, p.y)))
			for s: float in [-0.75, 0.75]:
				var rp := p + side * s
				rails.append(Transform3D(Basis.looking_at(Vector3(dir.x, 0, dir.y), Vector3.UP), Vector3(rp.x, gy + 0.09, rp.y)))
			t += 1.6
	_scatter("Ties", _box(Vector3(0.25, 0.08, 2.4)), tie, ties, [], g)
	_scatter("Rails", _box(Vector3(0.12, 0.1, 1.7)), rail, rails, [], g)
	# Crossing signs and a little locomotive on a siding.
	var rx := _beside("rail_x", -14.0, 6.5)
	_solid_cyl("CrossingPost", 0.15, 3.2, rx + Vector3(0, 1.6, 0), _mat(Color(0.9, 0.9, 0.9)), g)
	_label("✕ RAILROAD CROSSING", rx + Vector3(0, 3.4, 0), -(_frame(_nd("rail_x", -14.0))[1] as Vector3), 50, Color(1, 1, 1), g)
	var loco := _on_ground(118.0, -76.0)
	var lb := Basis.looking_at(Vector3(0.9, 0, 0.35).normalized(), Vector3.UP)
	var green := _mat(Color(0.12, 0.3, 0.18), 0.5, 0.3)
	var black := _mat(Color(0.08, 0.08, 0.08), 0.5, 0.5)
	_solid_box("LocoFrame", Vector3(2.4, 1.0, 7.0), Transform3D(lb, loco + Vector3(0, 0.9, 0)), black, g)
	_own(_mi("Boiler", _cyl(0.9, 4.2, -1.0, 12), green, Transform3D(lb * Basis(Vector3.RIGHT, PI * 0.5), loco + Vector3(0, 2.1, 0) + lb.z * 1.0)), g)
	_own(_mi("Cab", _box(Vector3(2.4, 2.4, 2.2)), green, Transform3D(lb, loco + Vector3(0, 2.6, 0) - lb.z * 2.2)), g)
	_own(_mi("Stack", _cyl(0.35, 1.4, 0.5, 8), black, Transform3D(lb, loco + Vector3(0, 3.3, 0) + lb.z * 2.6)), g)
	var smoke := Weapons.puffs(Color(0.85, 0.85, 0.85), 14, 3.0, 0.6)
	smoke.direction = Vector3(0, 1, 0)
	smoke.initial_velocity_min = 1.0
	smoke.initial_velocity_max = 1.6
	smoke.gravity = Vector3(0.4, 0.3, 0)
	_emitter("LocoSmoke", smoke, loco + Vector3(0, 4.2, 0) + lb.z * 2.6, g)


## Height of the main road's surface near a point (for things laid on it).
func _main_y_near(x: float, z: float) -> float:
	var best := 1e9
	var y := 0.0
	for s in dense:
		var p: Vector3 = s.p
		var dd := Vector2(p.x - x, p.z - z).length_squared()
		if dd < best:
			best = dd
			y = p.y
	return y


func _castle() -> void:
	var g := _group("Castle")
	var stone := _stone()
	var dark := _mat(Color(0.4, 0.37, 0.33), 0.95)
	var timber := _mat(Color(0.3, 0.2, 0.12), 0.9)
	var x0 := CASTLE.position.x
	var z0 := CASTLE.position.y
	var x1 := CASTLE.end.x
	var z1 := CASTLE.end.y
	var top := TOWER_TOP - 0.5
	var h := top - PLATEAU
	# Outer walls, with the doors cut where the road goes in and out.
	_solid_box("WallN", Vector3(x1 - x0, h + 2.5, 2), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, PLATEAU + (h + 2.5) * 0.5, z0)), stone, g)
	_solid_box("WallS", Vector3(x1 - x0, h + 2.5, 2), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, PLATEAU + (h + 2.5) * 0.5, z1)), stone, g)
	var door_z := -18.0
	var dw := 18.0
	# The parapet over the west wall opens where the terrace ramp leaves.
	_solid_box("ParapetW1", Vector3(2, 3.7, 3), Transform3D(Basis.IDENTITY, Vector3(x0, PLATEAU + h - 1.2 + 1.85, -7.5)), stone, g)
	_solid_box("ParapetW2", Vector3(2, 3.7, 6), Transform3D(Basis.IDENTITY, Vector3(x0, PLATEAU + h - 1.2 + 1.85, 17.0)), stone, g)
	for spec in [[x0, "W", h - 1.2], [x1, "E", h - 1.2]]:
		# (The east wall stops at the roof: the terrace road crosses it.)
		var x: float = spec[0]
		var wh: float = spec[2]
		var na := (door_z - dw * 0.5) - z0
		var nb := z1 - (door_z + dw * 0.5)
		_solid_box("Wall%sa" % spec[1], Vector3(2, wh, na), Transform3D(Basis.IDENTITY, Vector3(x, PLATEAU + wh * 0.5, z0 + na * 0.5)), stone, g)
		_solid_box("Wall%sb" % spec[1], Vector3(2, wh, nb), Transform3D(Basis.IDENTITY, Vector3(x, PLATEAU + wh * 0.5, z1 - nb * 0.5)), stone, g)
		_solid_box("Lintel%s" % spec[1], Vector3(2, wh - 12.0, dw), Transform3D(Basis.IDENTITY, Vector3(x, PLATEAU + 12.0 + (wh - 12.0) * 0.5, door_z)), stone, g)
	# The roof slab (the terrace road runs on it) and a parapet.
	_solid_box("Roof", Vector3(x1 - x0, 1.0, z1 - z0), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, top - 0.6, (z0 + z1) * 0.5)), dark, g)
	# Battlements along the top of the walls.
	var crenels: Array = []
	var x := x0
	while x <= x1:
		for zz in [z0, z1]:
			crenels.append(Transform3D(Basis.IDENTITY, Vector3(x, top + 2.6, zz)))
		x += 3.0
	var zc := z0
	while zc <= z1:
		if zc < -8.0 or zc > 15.0:
			crenels.append(Transform3D(Basis.IDENTITY, Vector3(x0, top + 2.6, zc)))
		zc += 3.0
	_scatter("Crenels", _box(Vector3(1.4, 1.4, 1.4)), stone, crenels, [], g)
	# Round corner towers with conical tops, and a timber-framed upper floor
	# over the west door: the odd mix that makes the place recognisable.
	for c in [Vector2(x0, z0), Vector2(x0, z1), Vector2(x1, z1)]:
		_solid_cyl("CornerTower", 5.0, h + 14.0, Vector3(c.x, PLATEAU + (h + 14.0) * 0.5, c.y), stone, g)
		_own(_mi("TowerCap", _cyl(0.2, 7.0, 6.2, 12), _mat(Color(0.3, 0.33, 0.3), 0.7), Transform3D(Basis.IDENTITY, Vector3(c.x, PLATEAU + h + 17.5, c.y))), g)
		for k in 3:
			_own(_mi("Slit", _box(Vector3(0.8, 2.2, 0.4)), _mat(Color(0.08, 0.07, 0.06)), Transform3D(Basis(Vector3.UP, k * 2.1), Vector3(c.x, PLATEAU + 6.0 + k * 6.0, c.y) + Basis(Vector3.UP, k * 2.1).z * 5.0)), g)
	_own(_mi("TimberFloor", _box(Vector3(6, 6, 26)), _mat(Color(0.82, 0.76, 0.62), 0.9), Transform3D(Basis.IDENTITY, Vector3(x0 - 1.0, top + 1.0, door_z))), g)
	for k in 6:
		_own(_mi("Beam", _box(Vector3(6.2, 6.2, 0.5)), timber, Transform3D(Basis.IDENTITY, Vector3(x0 - 1.0, top + 1.0, door_z - 12.0 + k * 4.8))), g)
	# Windows on the long walls.
	var wins: Array = []
	x = x0 + 6.0
	while x < x1 - 4.0:
		for spec in [[z0 - 1.05, 0.0], [z1 + 1.05, 0.0]]:
			for wy in [PLATEAU + 5.0, PLATEAU + 11.0]:
				wins.append(Transform3D(Basis.IDENTITY, Vector3(x, wy, spec[0])))
		x += 7.0
	_scatter("Windows", _box(Vector3(1.6, 2.6, 0.3)), _mat(Color(0.12, 0.14, 0.18), 0.2, 0.3), wins, [], g)
	# The grounds: lawn edges, a low stone wall round the plateau rim, a
	# gravel forecourt.
	var gl := _label("GILLETTE CASTLE", Vector3(110, top + 10.0, z0 - 2.0), Vector3(0, 0, -1), 260, Color(1, 0.95, 0.8), g)
	gl.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	for i in 8:
		var p := _beside("castle_n", -50.0 + i * 12.0, 8.0)
		_person(p, g, 300 + i)


func _grand_hall() -> void:
	var g := _group("GrandHall")
	var d0 := _nd("hall_in", -2.0)
	var d1 := _nd("hall_out", 2.0)
	var stone := _stone()
	_edge_walls("HallL", d0, d1, -1.0, 13.0, stone, g, 0.5, 1.5, 1.0)
	_edge_walls("HallR", d0, d1, 1.0, 13.0, stone, g, 0.5, 1.5, 1.0)
	_ceiling("HallCeiling", d0, d1, 13.5, _mat(Color(0.32, 0.22, 0.14), 0.9), g, 3.0)
	# A short stone passage from the hall's east door to the tower.
	_edge_walls("PassageL", d1 - 1.0, _nd("tower_door", 2.5), -1.0, 7.5, stone, g, 0.5, 1.5, 1.0)
	_edge_walls("PassageR", d1 - 1.0, _nd("tower_door", 2.5), 1.0, 7.5, stone, g, 0.5, 1.5, 1.0)
	# (Nov 27, Rauel: "Another hole in the building": the left wall stopped
	# short of the tower's door edge, leaving a gap to the outside. A piece
	# from its end to the door edge; same as the fix saved in the scene.)
	var pl: Node3D = g.get_node("PassageL").get_child(g.get_node("PassageL").get_child_count() - 1)
	var ha := Vector3(164.0, 0, -25.75)
	var hb := Vector3(TOWER.x + cos(deg_to_rad(247.5)) * (TOWER_R + 0.4), 0, TOWER.y + sin(deg_to_rad(247.5)) * (TOWER_R + 0.4))
	var hlen := (hb - ha).length() + 0.6
	var htall := 7.5 + 1.0
	_solid_box("HoleFill", Vector3(1.5, htall, hlen), Transform3D(Basis.looking_at((hb - ha).normalized(), Vector3.UP), Vector3((ha.x + hb.x) * 0.5, pl.position.y, (ha.z + hb.z) * 0.5)), stone, g.get_node("PassageL"))
	# Dark timber ceiling beams, a fireplace, suits of armour, banners.
	var d := d0 + 4.0
	var k := 0
	while d < d1:
		var f := _frame(d)
		var basis := Basis.looking_at(Vector3(f[1].x, 0, f[1].z).normalized(), Vector3.UP)
		_own(_mi("Beam%d" % k, _box(Vector3(_width_at(d) + 3.0, 0.9, 0.9)), _mat(Color(0.22, 0.15, 0.09)), Transform3D(basis, (f[0] as Vector3) + Vector3(0, 12.6, 0))), g)
		if k % 2 == 0:
			for s: float in [-1.0, 1.0]:
				var side_p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * s * (_width_at(d) * 0.5 + 0.2)
				_own(_mi("Armour", _cyl(0.5, 2.6, 0.35, 8), _mat(Color(0.7, 0.72, 0.75), 0.25, 0.9), Transform3D(Basis.IDENTITY, side_p + Vector3(0, 1.3, 0))), g)
				_own(_mi("Banner", _box(Vector3(0.1, 4.0, 2.0)), _mat([Color(0.55, 0.1, 0.1), Color(0.15, 0.2, 0.45)][k % 2]), Transform3D(basis, side_p + (f[2] as Vector3) * s * 0.3 + Vector3(0, 7.5, 0))), g)
		k += 1
		d += 8.0
	# Chandeliers.
	for t in [0.25, 0.75]:
		var cd := lerpf(d0, d1, t)
		var cp: Vector3 = (_frame(cd)[0] as Vector3) + Vector3(0, 10.0, 0)
		_own(_mi("Chandelier", _cyl(1.6, 0.4, 1.6, 12), _mat(Color(0.8, 0.6, 0.2), 0.3, 0.8, 0.8), Transform3D(Basis.IDENTITY, cp)), g)
		_light("ChandelierLight", cp + Vector3(0, -0.8, 0), Color(1.0, 0.8, 0.55), 2.2, 22.0, g)
	# The hazards: hammer, fire, hammer. Each has a learnable rhythm.
	var hl := d1 - d0
	_hammer("Hammer1", d0 + hl * 0.2, 0.0, g)
	_fire("Fire1", d0 + hl * 0.5, 2, 4.8, 0.2, 0.0, g)
	_hammer("Hammer2", d0 + hl * 0.8, 0.5, g)
	_audio_zone("HallEcho", (_frame((d0 + d1) * 0.5)[0] as Vector3) + Vector3(0, 6, 0), Vector3(80, 14, 30), ["echo"], g)
	_label("THE GRAND HALL", (_frame(d0 + 3.0)[0] as Vector3) + Vector3(0, 9.5, 0), -(_frame(d0 + 3.0)[1] as Vector3), 90, Color(1, 0.85, 0.5), g)


func _hammer(node_name: String, d: float, phase: float, parent: Node) -> void:
	var f := _frame(d)
	var hm := Node3D.new()
	hm.name = node_name
	hm.set_script(load("res://scripts/hammer.gd"))
	var arm := 10.0
	hm.set("arm", arm)
	hm.set("phase", phase)
	hm.set("road_half", _width_at(d) * 0.5)
	hm.transform = Transform3D(Basis.looking_at(Vector3(f[1].x, 0, f[1].z).normalized(), Vector3.UP), (f[0] as Vector3) + Vector3(0, arm + 1.4, 0))
	_own(hm, parent)


func _fire(node_name: String, d: float, arms: int, length: float, speed: float, phase: float, parent: Node, lateral := 0.0) -> void:
	var f := _frame(d)
	var fa := Node3D.new()
	fa.name = node_name
	fa.set_script(load("res://scripts/fire_arm.gd"))
	fa.set("arms", arms)
	fa.set("length", length)
	fa.set("turns_per_sec", speed)
	fa.set("phase", phase)
	fa.position = (f[0] as Vector3) + (f[2] as Vector3) * lateral
	_own(fa, parent)


func _tower() -> void:
	var g := _group("Tower")
	var stone := _stone()
	var top := TOWER_TOP + 10.0
	var low := PLATEAU - 1.0
	# The central core: solid stone (no drop in the middle, just walls both
	# sides).
	_solid_cyl("Core", CORE_R, top - low, Vector3(TOWER.x, (top + low) * 0.5, TOWER.y), stone, g)
	# The outer wall, in pieces, with the two doors (bottom north, top south)
	# and little windows letting in flashes of daylight.
	var segs := 32
	var piece_w := TAU * TOWER_R / segs + 0.4
	var lit := _mat(Color(1.0, 0.95, 0.8), 0.5, 0.0, 2.5)
	for i in segs:
		var a := TAU * (float(i) + 0.5) / segs
		var deg := rad_to_deg(a)
		var pos := Vector3(TOWER.x + cos(a) * TOWER_R, 0, TOWER.y + sin(a) * TOWER_R)
		var basis := Basis(Vector3.UP, -a + PI * 0.5)
		# The doors sit where the straight roads in and out cross the wall.
		var north := deg > 193.0 and deg < 247.0
		var south := deg > 108.0 and deg < 166.0
		var y0 := low
		var y1 := top
		if north:
			y0 = PLATEAU + 7.0
		if south:
			_solid_box("WallLow%d" % i, Vector3(piece_w, TOWER_TOP - low, 2.0), Transform3D(basis, pos + Vector3(0, (low + TOWER_TOP) * 0.5, 0)), stone, g)
			y0 = TOWER_TOP + 7.0
		_solid_box("Wall%d" % i, Vector3(piece_w, y1 - y0, 2.0), Transform3D(basis, pos + Vector3(0, (y0 + y1) * 0.5, 0)), stone, g)
		if i % 4 == 1:
			var wy := PLATEAU + 4.0 + float(i % 3) * 5.0
			var inner := Vector3(TOWER.x + cos(a) * (TOWER_R - 1.05), wy, TOWER.y + sin(a) * (TOWER_R - 1.05))
			_own(_mi("Window%d" % i, _box(Vector3(0.9, 1.6, 0.1)), lit, Transform3D(basis, inner)), g)
			_light("WindowLight%d" % i, inner + Vector3(cos(a + PI), 0, sin(a + PI)) * 1.0, Color(1.0, 0.95, 0.85), 1.4, 7.0, g)
	# A conical roof and a flag.
	_own(_mi("TowerRoof", _cyl(0.3, 9.0, TOWER_R + 1.5, 16), _mat(Color(0.3, 0.33, 0.3), 0.7), Transform3D(Basis.IDENTITY, Vector3(TOWER.x, top + 4.5, TOWER.y))), g)
	_own(_mi("Flag", _box(Vector3(0.05, 1.4, 2.4)), _mat(Color(0.75, 0.15, 0.1)), Transform3D(Basis.IDENTITY, Vector3(TOWER.x, top + 10.0, TOWER.y + 1.2))), g)
	_audio_zone("TowerEcho", Vector3(TOWER.x, (PLATEAU + TOWER_TOP) * 0.5, TOWER.y), Vector3(TOWER_R * 2.0, TOWER_TOP - PLATEAU + 8.0, TOWER_R * 2.0), ["echo"], g)


func _terrace() -> void:
	var g := _group("Terrace")
	var stone := _stone()
	# Pots of flowers along the parapet, a flagpole, a telescope on a stand.
	var d0 := _nd("tower_exit")
	var d1 := _nd("cons_in", -10.0)
	var d := d0 + 6.0
	while d < _nd("terrace", 45.0):
		for s: float in [-1.0, 1.0]:
			var p: Vector3 = _xform_on(d, s * (_width_at(d) * 0.5 + 1.8), 0.0).origin
			_own(_mi("Pot", _cyl(0.6, 0.9, 0.8, 10), _mat(Color(0.65, 0.35, 0.2)), Transform3D(Basis.IDENTITY, p + Vector3(0, 0.45, 0))), g)
			_own(_mi("Flowers", _sphere(0.7, 8), _mat([Color(0.85, 0.2, 0.3), Color(0.95, 0.8, 0.2), Color(0.6, 0.3, 0.8)][int(d) % 3]), Transform3D(Basis.IDENTITY, p + Vector3(0, 1.2, 0))), g)
		d += 9.0
	_label("THE TERRACE", (_frame(_nd("terrace", 10.0))[0] as Vector3) + Vector3(0, 5.0, 0), -(_frame(_nd("terrace", 10.0))[1] as Vector3), 80, Color(1, 0.95, 0.8), g)
	var _unused := d1


func _conservatory() -> void:
	var g := _group("Conservatory")
	var d0 := _nd("cons_in", -3.0)
	var d1 := _nd("cons_out", 3.0)
	var glass := _mat(Color(0.75, 0.9, 0.95, 0.28), 0.05, 0.2)
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var frame := _mat(Color(0.9, 0.9, 0.88), 0.5, 0.3)
	_edge_walls("GlassL", d0, d1, -1.0, 8.0, glass, g, 0.5, 0.3, 1.0)
	_edge_walls("GlassR", d0, d1, 1.0, 8.0, glass, g, 0.5, 0.3, 1.0)
	_ceiling("GlassRoof", d0, d1, 8.5, glass, g, 1.5, 0.2)
	# White iron frames, big tropical plants, steam.
	var d := d0
	var k := 0
	while d < d1:
		var f := _frame(d)
		var basis := Basis.looking_at(Vector3(f[1].x, 0, f[1].z).normalized(), Vector3.UP)
		_own(_mi("Rib%d" % k, _box(Vector3(_width_at(d) + 2.0, 0.25, 0.25)), frame, Transform3D(basis, (f[0] as Vector3) + Vector3(0, 8.6, 0))), g)
		for s: float in [-1.0, 1.0]:
			var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * s * (_width_at(d) * 0.5 + 0.7)
			_own(_mi("Post", _box(Vector3(0.25, 8.6, 0.25)), frame, Transform3D(basis, p + Vector3(0, 4.3, 0))), g)
			if k % 2 == 1:
				# A palm: trunk and a fan of leaves leaning over the road.
				var palm := p + (f[2] as Vector3) * s * 0.6
				_own(_mi("Trunk", _cyl(0.3, 5.0, 0.22, 7), _mat(Color(0.4, 0.3, 0.2)), Transform3D(Basis.IDENTITY, palm + Vector3(0, 2.5, 0))), g)
				for j in 5:
					var ang := TAU * j / 5.0
					var leaf_dir := Vector3(cos(ang), 0, sin(ang))
					_own(_mi("Leaf", _box(Vector3(0.9, 0.08, 3.6)), _mat(Color(0.15, 0.45, 0.18), 0.6), Transform3D(Basis.looking_at(leaf_dir, Vector3.UP) * Basis(Vector3.RIGHT, -0.35), palm + Vector3(0, 5.0, 0) + leaf_dir * 1.6)), g)
			else:
				# (Out behind the post: at the post it bulged over the road.)
				_own(_mi("Fern", _sphere(1.3, 8), _mat(Color(0.2, 0.5, 0.2), 0.7), Transform3D(Basis.from_scale(Vector3(1, 0.7, 1)), p + (f[2] as Vector3) * s * 1.1 + Vector3(0, 0.7, 0))), g)
		k += 1
		d += 6.0
	# Condensation: wet patches that make you slide.
	d = d0 + 8.0
	while d < d1 - 6.0:
		_pothole(_xform_on(d, rng.randf_range(-6.0, 6.0), 0.0).origin, 1.2, true, g)
		d += 16.0
	var steam := Weapons.puffs(Color(0.92, 0.95, 0.97), 30, 4.0, 1.2)
	steam.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	steam.emission_box_extents = Vector3(30, 0.5, 8)
	steam.direction = Vector3(0, 1, 0)
	steam.initial_velocity_min = 0.3
	steam.initial_velocity_max = 0.7
	steam.gravity = Vector3(0, 0.1, 0)
	_emitter("Steam", steam, (CONS.get_center().x) * Vector3(1, 0, 0) + Vector3(0, PLATEAU + 2.0, CONS.get_center().y), g)
	# Fire, conservatory style: long arms that fill the passage. Pick a
	# side and time it.
	var cl := d1 - d0
	# Off to one side each, so there's always a clear way round.
	_fire("ConsFire1", d0 + cl * 0.3, 2, 4.6, 0.16, 0.0, g, -4.5)
	_fire("ConsFire2", d0 + cl * 0.72, 2, 4.6, 0.16, 0.25, g, 4.5)
	_label("THE CONSERVATORY", (_frame(d0 + 2.0)[0] as Vector3) + Vector3(0, 6.5, 0), -(_frame(d0 + 2.0)[1] as Vector3), 70, Color(0.85, 1.0, 0.85), g)
	# The glass box outside, so it reads as a building from the grounds.
	_light("ConsLight", Vector3(CONS.get_center().x, PLATEAU + 6.0, CONS.get_center().y), Color(1.0, 0.95, 0.8), 1.5, 40.0, g)


func _tunnel() -> void:
	var g := _group("Tunnel")
	var rock := _mat(Color(0.3, 0.28, 0.26), 1.0)
	var d0 := _nd("tunnel_in", -2.0)
	var d1 := _nd("tunnel_out", 2.0)
	var ds := _nd("split", 4.0)
	var dr := _nd("rejoin", -4.0)
	var hgt := 7.5
	# Main bore: the old rail bed. Left wall all the way; the right wall
	# opens where the drainage channel leaves and comes back.
	# (The side walls start well before the mouth so there's no gap
	# between the barriers and the bore to get stuck in.)
	_edge_walls("BoreL", d0 - 8.0, d1, -1.0, hgt, rock, g, 0.4, 2.0, 2.0)
	_edge_walls("BoreR1", d0 - 8.0, ds - 4.0, 1.0, hgt, rock, g, 0.4, 2.0, 2.0)
	_edge_walls("BoreR2", ds + 8.0, dr - 8.0, 1.0, hgt, rock, g, 0.4, 2.0, 2.0)
	_edge_walls("BoreR3", dr + 4.0, d1, 1.0, hgt, rock, g, 0.4, 2.0, 2.0)
	_ceiling("BoreRoof", d0, d1, hgt, rock, g, 3.5, 1.5)
	# Drainage bore: both walls and its own roof.
	var dc: Curve3D = drain.path.curve
	var dl: float = drain.len
	for side: float in [-1.0, 1.0]:
		var a := 6.0 if side < 0.0 else 2.0
		var b := dl - (6.0 if side < 0.0 else 2.0)
		var pts: Array = []
		var d := a
		while d <= b:
			var f := _frame_on(dc, d)
			pts.append((f[0] as Vector3) + (f[2] as Vector3) * side * 4.2)
			d += 3.0
		for i in pts.size() - 1:
			var p: Vector3 = pts[i]
			var q: Vector3 = pts[i + 1]
			var flat := Vector3(q.x - p.x, 0, q.z - p.z)
			if flat.length() < 0.5:
				continue
			var lo := minf(p.y, q.y) - 2.0
			var hi := maxf(p.y, q.y) + hgt
			_solid_box("DrainWall%d_%d" % [int(side), i], Vector3(2.0, hi - lo, flat.length() + 0.4), Transform3D(Basis.looking_at(flat.normalized(), Vector3.UP), Vector3((p.x + q.x) * 0.5, (lo + hi) * 0.5, (p.z + q.z) * 0.5)), rock, g)
	var d := 0.0
	var k := 0
	while d < dl:
		var dn := minf(d + 4.0, dl)
		var f := _frame_on(dc, (d + dn) * 0.5)
		_own(_mi("DrainRoof%d" % k, _box(Vector3(11.0, 1.5, dn - d + 0.6)), rock, Transform3D(Basis.looking_at(Vector3(f[1].x, 0, f[1].z).normalized(), Vector3.UP), (f[0] as Vector3) + Vector3(0, hgt * 0.85 + 0.75, 0))), g)
		k += 1
		d = dn
	# Standing water and algae in the channel.
	d = 12.0
	while d < dl - 10.0:
		_pothole((_frame_on(dc, d)[0] as Vector3) + (_frame_on(dc, d)[2] as Vector3) * rng.randf_range(-1.2, 1.2), 1.3, true, g)
		d += 9.0
	# Rock over the cut, so the hill looks whole from outside.
	d = d0 + 8.0
	k = 0
	while d < d1 - 8.0:
		var f := _frame(d)
		_own(_mi("Cover%d" % k, _box(Vector3(46, 4.0, 12.5)), _mat(Color(0.26, 0.36, 0.18), 1.0), Transform3D(Basis.looking_at(Vector3(f[1].x, 0, f[1].z).normalized(), Vector3.UP), (f[0] as Vector3) + Vector3(0, hgt + 3.5, 0))), g)
		k += 1
		d += 10.0
	# Rails along the old bed, rotting ties, a maintenance trolley.
	var rail := _mat(Color(0.28, 0.25, 0.22), 0.5, 0.6)
	var ties: Array = []
	var rails: Array = []
	d = d0
	while d < d1:
		var f := _frame(d)
		var basis := Basis.looking_at(Vector3(f[1].x, 0, f[1].z).normalized(), Vector3.UP)
		ties.append(Transform3D(basis, (f[0] as Vector3) + Vector3(0, 0.03, 0)))
		for s: float in [-0.75, 0.75]:
			rails.append(Transform3D(basis, (f[0] as Vector3) + (f[2] as Vector3) * s + Vector3(0, 0.08, 0)))
		d += 1.6
	_scatter("TunnelTies", _box(Vector3(2.4, 0.07, 0.25)), _mat(Color(0.25, 0.18, 0.12), 0.95), ties, [], g)
	_scatter("TunnelRails", _box(Vector3(0.12, 0.08, 1.7)), rail, rails, [], g)
	var tp: Vector3 = _xform_on(_nd("split", -14.0), -3.6, 0.6).origin
	_solid_box("Trolley", Vector3(1.6, 1.2, 2.6), Transform3D(Basis.IDENTITY, tp), _mat(Color(0.45, 0.25, 0.15), 0.8, 0.4), g)
	# A few dim old lamps (it's mostly headlights in here) and dripping water.
	for t in [0.12, 0.42, 0.7, 0.92]:
		var lp: Vector3 = _xform_on(lerpf(d0, d1, t), -(_width_at(d0) * 0.5 - 0.3), hgt - 1.0).origin
		_own(_mi("Lamp", _sphere(0.25, 6), _mat(Color(1.0, 0.7, 0.3), 0.5, 0.0, 3.0), Transform3D(Basis.IDENTITY, lp)), g)
		_light("TunnelLamp", lp, Color(1.0, 0.65, 0.3), 0.8, 9.0, g)
		_loop_at("Drips", "res://assets/sfx/drips_loop.ogg", lp, -6.0, 10.0, g)
	_light("DrainLamp", (_frame_on(dc, dl * 0.5)[0] as Vector3) + Vector3(0, hgt - 1.5, 0), Color(0.5, 0.8, 0.7), 0.7, 8.0, g)
	# Dark inside (for you): the sky and sun fade out.
	d = d0 + 5.0
	k = 0
	while d < d1 - 3.0:
		var dn := minf(d + 16.0, d1 - 3.0)
		var c: Vector3 = _frame((d + dn) * 0.5)[0]
		var zone := Area3D.new()
		zone.name = "Dark%d" % k
		zone.set_script(load("res://scripts/dark_zone.gd"))
		zone.set("size", Vector3(30, 12, dn - d + 6.0))
		var f := _frame((d + dn) * 0.5)
		zone.transform = Transform3D(Basis.looking_at(Vector3(f[1].x, 0, f[1].z).normalized(), Vector3.UP), c + Vector3(0, 3.0, 0))
		_own(zone, g)
		k += 1
		d = dn
	_audio_zone("TunnelEcho", (_frame((d0 + d1) * 0.5)[0] as Vector3) + Vector3(0, 3, 0), Vector3(70, 12, 140), ["echo", "hush"], g)
	# Portals: dressed stone arches.
	for spec in [[d0 + 1.0, "In"], [d1 - 1.0, "Out"]]:
		var f := _frame(spec[0])
		var basis := Basis.looking_at(Vector3(f[1].x, 0, f[1].z).normalized(), Vector3.UP)
		var w := _width_at(spec[0])
		var p: Vector3 = f[0]
		_own(_mi("Arch" + spec[1], _box(Vector3(w + 9.0, 4.0, 2.2)), _stone(), Transform3D(basis, p + Vector3(0, hgt + 2.0, 0))), g)
		for s: float in [-1.0, 1.0]:
			_own(_mi("Jamb" + spec[1], _box(Vector3(3.0, hgt + 4.0, 2.2)), _stone(), Transform3D(basis, p + (f[2] as Vector3) * s * (w * 0.5 + 2.4) + Vector3(0, (hgt + 4.0) * 0.5 - 1.0, 0))), g)
	_label("DRAIN ↘", (_frame(_nd("split", -6.0))[0] as Vector3) + Vector3(0, 5.0, 0) + (_frame(_nd("split", -6.0))[2] as Vector3) * 3.0, -(_frame(_nd("split", -6.0))[1] as Vector3), 50, Color(0.6, 0.9, 0.8), g)


func _cliff() -> void:
	var g := _group("Cliff")
	var rock := _mat(Color(0.38, 0.35, 0.32), 1.0)
	var d0 := _nd("cliff", -10.0)
	var d1 := _nd("cliff_low", 10.0)
	# Rock on the inside (uphill): the next leg up sits above you.
	var legs := [["cliff", -12.0, "hpd1", -30.0, 1.0], ["hpd1", 30.0, "hpd2", -30.0, -1.0], ["hpd2", 30.0, "cliff_low", 20.0, 1.0]]
	for i in legs.size():
		var L: Array = legs[i]
		var a := _nd(L[0], L[1])
		var b := _nd(L[2], L[3])
		var inside: float = L[4]
		_edge_walls("CliffRock%d" % i, a, b, inside, 3.5, rock, g, 0.6, 2.5, 2.0)
		# The drop on the outside: fall and you're back on the road.
		_edge_catch("CliffDrop%d" % i, a, b, -inside, g, 12.0, 3.0, 10.0)
		# Wooden posts along the edge, every so often (not a barrier).
		var d := a
		var posts: Array = []
		while d < b:
			var p: Vector3 = _xform_on(d, -inside * (_width_at(d) * 0.5 + 0.8), 0.6).origin
			posts.append(Transform3D(Basis.IDENTITY, p))
			d += 9.0
		_scatter("EdgePosts%d" % i, _cyl(0.18, 1.4, -1.0, 6), _mat(Color(0.45, 0.35, 0.22)), posts, [], g)
	_label("CAUTION · STEEP GRADE", _beside("cliff", 4.0, 6.5) + Vector3(0, 3.0, 0), -(_frame(_nd("cliff", 4.0))[1] as Vector3), 60, Color(1, 0.85, 0.2), g)
	_label("↶", _beside("hpd1", -14.0, 0.0) + Vector3(0, 4.0, 0), -(_frame(_nd("hpd1", -14.0))[1] as Vector3), 200, Color(1, 0.85, 0.2), g)
	_label("↷", _beside("hpd2", -14.0, 0.0) + Vector3(0, 4.0, 0), -(_frame(_nd("hpd2", -14.0))[1] as Vector3), 200, Color(1, 0.85, 0.2), g)
	var _u := d0 + d1


func _plane(size: Vector2) -> PlaneMesh:
	var q := PlaneMesh.new()
	q.size = size
	return q
