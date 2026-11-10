extends "res://tools/concept_kit.gd"
## Track: the Finale (Rauel, Nov 10; project doc claude/finale-level-plan.md).
## One on one against Ernesto in Doctrine, his real, full-size car (Finale.
## SCALE times an RC car), point to point. The whole road, in order:
##   A. Connecticut country road (loosely CT Route 89): dawn mist, stone
##      walls, autumn maples, farms, a village green, a covered bridge.
##   B. down into a fire-and-brimstone realm        (part 2, to come)
##   C. back onto normal land                       (part 2)
##   D. the ocean depths, in a glass tube           (part 2)
##   E. dry land again                              (part 3)
##   F. up into the sky, the Earth far below        (part 3)
##   G. down to the finish at El Viento Estate      (part 3)
## Part 1 (this): section A, ending at a temporary finish at the ravine where
## part 2's road will dive down. The road is wide (W) so Doctrine fits; the
## RC car's way ahead is the farm-track short cut, boost pads and items.
## Run: godot --headless --path . --script res://tools/build_finale.gd

const W := 26.0               # the road (Doctrine is 3.2 m wide, 8.4 m long)
const WALL_OFF := 5.5         # stone walls: this far past the road's edge
const STREAM_Z := 935.0       # the covered bridge's stream (runs along x)
const VILLAGE := Vector2(-40, 720)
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
	KILL_HEIGHT = -30.0
	GRID_X0 = -380.0
	GRID_Z0 = -200.0
	GRID_X1 = 460.0
	GRID_Z1 = 2260.0
	CELL = 6.0
	TERRAIN_SURFACE = "grass"
	TERRAIN_PARAMS = {"volcano": Vector2(9999, 9999), "lake": Vector3(9999, 9999, 1), "gravel_zone": Vector4(0, 0, 0, 0),
		"grass_a": Color(0.36, 0.5, 0.2), "grass_b": Color(0.48, 0.5, 0.22)}
	# Dawn (the opening cutscene): low warm sun, mist in the hollows.
	SKY = {"top": Color(0.36, 0.5, 0.78), "horizon": Color(1.0, 0.78, 0.6), "ground": Color(0.3, 0.3, 0.24), "saturation": 1.05}
	SUN = {"color": Color(1.0, 0.78, 0.55), "energy": 1.1, "rot": Vector3(-12, 160, 0)}
	LOOK = {"sky": "umhlanga_sunrise", "warmth": 1.0, "sun_el": 10.0, "min_sun": 9.0, "haze": 0.0016, "saturation": 1.2,
		"nature": true, "roadside": true, "kerbs": false, "dress_far": 260.0}
	AMBIENT = 0.8
	FOG = {"color": Color(0.95, 0.84, 0.74), "density": 0.0016}
	CHECKPOINTS = ["start", "farm1", "hill1", "village", "bridge", "orchard", "crest", "lake", "barns", "ridge", "edge"]
	PADS = [["farm1", 30.0, 6.0], ["village", -60.0, -6.0], ["bridge", 70.0, 0.0], ["crest", -40.0, 6.0], ["lake", 40.0, -6.0], ["ridge", 20.0, 0.0]]
	ITEM_ROWS = [[0, 1, 0.6], [2, 3, 0.5], [4, 5, 0.5], [6, 7, 0.5], [8, 9, 0.5]]
	AMBIENCE_SPOTS = [["Farm", Vector3(150, 0, 220)], ["Village", Vector3(VILLAGE.x, 0, VILLAGE.y)]]
	WIND_DB = -24.0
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
	_pt(85, 20.0, 2200, W, 0, "", 0, 1, 0)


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
	return h


func _ground_post(x: float, z: float, h: float, _dmin: float, _nearest: Dictionary) -> float:
	# The stream's channel under the covered bridge.
	var k := exp(-pow((z - STREAM_Z) / 14.0, 2.0))
	return lerpf(h, minf(h, -1.5), k)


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
	while d < road_len - 10.0:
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
	var gp := _on_ground(VILLAGE.x + 60, VILLAGE.y - 30)
	_house(gp, 2.6, Vector3(16, 7, 11), Color(0.85, 0.82, 0.7), Color(0.3, 0.2, 0.18), v, 0)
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
	while d < road_len - 20.0:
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


## The finish (for now): a banner across the road at the ravine's edge.
func _finish_banner(g: Node) -> void:
	var d := _nd("edge")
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
