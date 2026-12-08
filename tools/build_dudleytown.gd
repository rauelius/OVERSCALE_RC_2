extends "res://tools/track_kit.gd"
## Track: Dudleytown (Cornwall, CT), from the Connecticut track bible.
## The cursed hollow. Compact, dim, foggy, and quiet: a rutted dirt road
## under the canopy between old stone walls → the village foundations
## (cellar holes, lone chimneys, the well) → the marsh on a narrow broken
## boardwalk, or down through the mud → the manor ruins (falling beams, a
## swinging timber, round the hearth) → down into the flooded cellar (dry
## ramp, or the black-water tunnel) → the graveyard → back through the
## woods. A black dog watches from the marsh, and again from the graves.
## Concept pass (M7c, Oct 9; design/concepts/dudleytown.jpg): a stormy
## golden dusk (was a grey photo sky with its hills showing); mossy dressed
## fieldstone; the boardwalk's edges orange and white, lanterns along it;
## the manor's ruin with chimneys, gables, bare rafters, ivy and warm-lit
## windows; dead trees, mushrooms, a lit stone culvert by the marsh.
## Run: godot --headless --path . --script res://tools/build_dudleytown.gd

const CP := preload("res://tools/concept_parts.gd")
const MARSH := Rect2(180, 60, 140, 155)     # x, z, w, d
const MARSH_Y := -0.1
const MANOR := Rect2(318, 128, 86, 76)
## (Oct 11, Rauel: "way too narrow across the entire track". Every width
## below is the old one; the whole road is built half as wide again.)
const WIDEN := 1.5
const FLOOD_W := 8.0      # the flooded tunnel (the hidden shortcut)
var lower: Dictionary
var flooded: Dictionary
var passage: Dictionary
var low_pts: Array = []
var cellar_pts: Array = []


func _configure() -> void:
	OUT = "res://scenes/tracks/dudleytown.tscn"
	TRACK_ID = "dudleytown"
	TRACK_NAME = "Dudleytown"
	ULTRA_LOOK = true   # (Dec 8) the Ultra quality's extra looks are tuned for this track
	MUSIC = "dudleytown"
	KILL_HEIGHT = -12.0
	GRID_X0 = -420.0
	GRID_Z0 = -330.0
	GRID_X1 = 620.0
	GRID_Z1 = 420.0
	TERRAIN_SURFACE = "leaf"   # (Oct 11, Rauel: no mud effects; forest floor)
	TERRAIN_PARAMS = {"volcano": Vector2(9999, 9999), "lake": Vector3(9999, 9999, 1), "gravel_zone": Vector4(0, 0, 0, 0),
		"grass_a": Color(0.24, 0.25, 0.15), "grass_b": Color(0.17, 0.17, 0.1),
		"marsh_zone": Vector4(MARSH.position.x, MARSH.position.y, MARSH.end.x, MARSH.end.y), "marsh": Color(0.24, 0.26, 0.15)}
	SKY = {"top": Color(0.32, 0.34, 0.38), "horizon": Color(0.5, 0.52, 0.54), "ground": Color(0.18, 0.18, 0.16), "saturation": 0.4}
	SUN = {"color": Color(0.82, 0.86, 0.92), "energy": 0.42, "rot": Vector3(-58, 30, 0)}
	LOOK = {"bare": 0.65, "sky": "belfast_sunset_puresky", "warmth": 0.7, "sky_energy": 0.7, "ambient": 0.45, "saturation": 1.05, "min_sun": 16.0, "nature": true,
		"plank_edges": [Color(0.95, 0.42, 0.12), Color(0.95, 0.94, 0.9)],
		# (Dec 8, Rauel: the SuperTuxKart pack's wood grain on the boardwalk, toy-scale; the game's own plank relief stays: it sets how dark the boards read at dusk; assets/textures/stk/SOURCES.md)
		"plank_detail": "res://assets/textures/stk/wood_planks1_detail.png", "plank_tile": 1.1}
	AMBIENT = 0.42
	FOG = {"color": Color(0.34, 0.32, 0.28), "density": 0.006}
	# (No checkpoints in the graveyard: the cursed passage skips it.)
	CHECKPOINTS = ["start", "forest", "village", "well", "marsh_in", "bw_mid", "manor_in", "hearth", "cellar", "return", "return_w"]
	PADS = [["forest", 10.0, 0.0], ["return", 0.0, 0.0], ["return_w", 20.0, 0.0]]
	ITEM_ROWS = [[0, 1, 0.5], [3, 4, 0.5], [8, 9, 0.62], [9, 10, 0.5]]
	AMBIENCE_SPOTS = []
	WIND_DB = -13.0
	ROAD_SIDE_COLOR = Color(0.25, 0.21, 0.16)


# ---------------------------------------------------------------- route
func _route() -> void:
	# The forest road: dirt, ruts, roots, stone walls, no sky.
	_pt(-250, 0.5, -8, 10, 5, "", 0, 1, 0)
	_pt(-200, 1, 0, 10, 5, "start", 0, 1, 0)
	_pt(-150, 1.5, -10, 9, 4, "", 0, 1, 0)
	_pt(-100, 2, 8, 9, 5, "forest", 0, 1, 0)
	_pt(-55, 2.5, -8, 9, 4, "", 0, 1, 0)
	_pt(-15, 2.5, 6, 9, 5, "village_in", 0, 1, 0)
	# The village: grass between the foundations. Tight right after the well.
	_pt(20, 2, 14, 9, 9, "village", 0, 1, 0)
	_pt(48, 2, -14, 9, 9, "", 0, 1, 0)
	_pt(72, 2, 2, 9, 9, "well", 0, 1, 0)
	_pt(88, 2, 24, 9, 9, "", 0, 1, 0)
	_pt(112, 2, 30, 9, 9, "", 0, 1, 0)
	_pt(130, 2, 6, 9, 9, "", 0, 1, 0)
	_pt(148, 2, -12, 9, 9, "", 0, 1, 0)
	_pt(170, 1.5, 8, 9, 5, "village_out", 0, 1, 0)
	# Into the marsh: the ground gets dark and wet, then the boardwalk.
	_pt(190, 1, 32, 9, 16, "", 0, 1, 0)
	_pt(205, 0.8, 55, 8, 5, "marsh_in", 0, 1, 0)
	_pt(215, 1.3, 75, 6, 1, "boardwalk", 0, 1, 0)
	_pt(221, 1.3, 98, 6, 1, "", 0, 0, 0)
	_pt(222, 1.3, 118, 6, 1, "bw_mid", 0, 0, 0)
	_pt(236, 1.3, 135, 6, 1, "bw_split", 0, 0, 0)
	_pt(258, 1.3, 134, 5.5, 1, "", 0, 0, 0)
	_pt(282, 1.3, 127, 5.5, 1, "", 0, 0, 0)
	_pt(302, 1.3, 143, 5.5, 1, "", 0, 0, 0)
	_pt(310, 1.3, 158, 6, 1, "", 0, 0, 0)
	_pt(318, 1.3, 166, 6.5, 1, "bw_rejoin", 0, 1, 0)
	# The manor ruins: a sequence of broken rooms on old floorboards.
	_pt(325, 1.2, 165, 7, 1, "manor_in", 0, 1, 0)
	_pt(342, 1.2, 158, 7, 1, "", 0, 1, 0)
	_pt(358, 1.2, 170, 7, 1, "", 0, 1, 0)
	_pt(372, 1.2, 186, 7, 1, "hearth", 0, 1, 0)
	_pt(388, 1.2, 178, 7, 1, "", 0, 1, 0)
	_pt(396, 1.2, 160, 7, 8, "manor_out", 0, 1, 0)
	# The floor gives way: down into the cellar.
	_pt(402, 0, 146, 7, 8, "", 0, 1, 0)
	_pt(410, -2.5, 132, 7, 8, "", 0, 1, 0)
	_pt(420, -3.5, 118, 8, 18, "cellar", 0, 1, 0)
	_pt(432, -3.5, 104, 8, 8, "cellar_split", 0, 1, 0)
	# The dry way: a long stone ramp back up to the light.
	_pt(455, -3.0, 88, 7, 8, "", 0, 1, 0)
	_pt(458, -2.0, 62, 7, 8, "", 0, 1, 0)
	_pt(446, -0.5, 42, 7, 8, "dry_exit", 0, 1, 0)
	_pt(425, 0.5, 28, 8, 9, "cellar_join", 0, 1, 0)
	# The graveyard: dirt and grass between leaning stones.
	_pt(400, 0.5, 10, 9, 9, "graveyard", 0, 1, 0)
	_pt(370, 0.5, -12, 9, 4, "", 0, 1, 0)
	_pt(340, 0.5, 4, 9, 9, "graves", 0, 1, 0)
	_pt(310, 0.5, -20, 9, 9, "", 0, 1, 0)
	_pt(280, 0.5, -6, 9, 4, "", 0, 1, 0)
	_pt(250, 0.8, -30, 9, 9, "grave_out", 0, 1, 0)
	# Back through the woods.
	_pt(225, 1.2, -60, 9, 5, "", 0, 1, 0)
	_pt(190, 1.5, -95, 9, 4, "return", 0, 1, 0)
	_pt(130, 2, -112, 9, 5, "", 0, 1, 0)
	_pt(70, 2.5, -100, 9, 4, "", 0, 1, 0)
	_pt(10, 2.5, -118, 9, 5, "", 0, 1, 0)
	_pt(-60, 2, -105, 9, 4, "return_w", 0, 1, 0)
	_pt(-130, 1.5, -118, 9, 5, "", 0, 1, 0)
	_pt(-200, 1, -100, 9, 4, "", 0, 1, 0)
	_pt(-255, 0.8, -75, 9, 5, "", 0, 1, 0)
	_pt(-275, 0.6, -40, 10, 4, "", 0, 1, 0)
	_close()
	for p: Dictionary in R:
		p.w = float(p.w) * WIDEN


func _side_roads() -> void:
	# Down off a broken stretch of boardwalk into the mud: shorter, softer.
	var c: Array = []
	_sp(c, 236, 1.3, 135, 6, 1, "lo_a", 0, 0, 0)
	_sp(c, 244, 0.7, 145, 6, 3, "", 0, 1, 0)
	_sp(c, 255, 0.2, 156, 10, 16, "", 0, 1, 0)
	_sp(c, 271, 0.2, 163, 10, 5, "lo_firm", 0, 1, 0)
	_sp(c, 282, 0.25, 166, 10, 16, "", 0, 1, 0)
	_sp(c, 291, 0.75, 168, 7, 3, "", 0, 1, 0)
	_sp(c, 299, 1.3, 169, 7, 1, "", 0, 0, 0)
	_sp(c, 311, 1.3, 168, 6.5, 1, "", 0, 0, 0)
	_sp(c, 318, 1.3, 166, 6.5, 1, "lo_b", 0, 0, 0)
	for q: Dictionary in c:
		q.w = float(q.w) * WIDEN
	lower = _side_road("MarshMud", c)
	lower.path.set("ai_follow", true)
	for s in lower.dense:
		low_pts.append(s.p)
	# The flooded tunnel: down into the black water to a doorway that
	# shouldn't be there. Through it is the cursed passage (somewhere else
	# entirely), which comes out on the road by the boost pad past the
	# graveyard. The racers don't go this way.
	# (Oct 11, Rauel: it took a hard left or a dead stop to get in. Now it
	# forks off the left side of the cellar road ten metres earlier, at a
	# shallow angle, and runs on nearly straight while the road bends away
	# to the right: a gentle steer at speed. The mouth is hidden behind
	# vines, and something in there is watching.)
	var f: Array = []
	var fa := _frame(_nd("cellar", -10.0))
	var fb := _frame(_nd("cellar", -2.0))
	var p0: Vector3 = (fa[0] as Vector3) - (fa[2] as Vector3) * 2.0
	var p1: Vector3 = (fb[0] as Vector3) - (fb[2] as Vector3) * 3.6
	_sp(f, p0.x, p0.y, p0.z, FLOOD_W, 8, "fl_a", 0, 1, 0)
	_sp(f, p1.x, p1.y, p1.z, FLOOD_W, 18, "", 0, 1, 0)
	_sp(f, 421, -3.7, 100, FLOOD_W, 18, "", 0, 1, 0)
	_sp(f, 422, -3.9, 84, FLOOD_W, 18, "", 0, 1, 0)
	_sp(f, 421, -3.8, 66, FLOOD_W, 18, "", 0, 1, 0)
	_sp(f, 419, -3.8, 50, FLOOD_W, 18, "fl_door", 0, 1, 0)
	flooded = _side_road("FloodedTunnel", f)
	flooded.path.set("ai_follow", false)
	for s in flooded.dense:
		cellar_pts.append(s.p)
	# The cursed passage, out past the edge of the world: winding, pitch
	# black, about 300 m.
	var c2: Array = []
	for q in [[1000, 0.5, 150], [1000, 0.5, 120], [1015, 0.3, 95], [1030, -0.3, 65], [1025, -0.8, 35],
			[1005, -1.0, 15], [985, -0.8, -10], [988, -0.3, -40], [1005, 0.2, -60], [1025, 0.6, -80], [1035, 0.8, -110]]:
		_sp(c2, float(q[0]), float(q[1]), float(q[2]), 8, 8, "", 0, 0, 0)
	passage = _side_road("CursedPassage", c2)
	passage.path.set("ai_follow", false)
	passage.path.set_meta("minimap_hide", true)   # (it's off the edge of the map)
	for s in dense:
		if s.d > float(named["manor_out"]) and s.d < float(named["dry_exit"]):
			cellar_pts.append(s.p)


# ---------------------------------------------------------------- ground
func _base_height(x: float, z: float) -> float:
	# A hollow: gentle ground in the middle, wooded hills all round.
	var d := Vector2(x - 100.0, z - 40.0).length()
	return 2.0 + 0.8 * sin(x * 0.031) * cos(z * 0.027) + 14.0 * smoothstep(300.0, 520.0, d)


func _near(pts: Array, x: float, z: float) -> Vector3:
	var best := 1e9
	var bp := Vector3(0, 1e9, 0)
	for p: Vector3 in pts:
		var dd := Vector2(p.x - x, p.z - z).length_squared()
		if dd < best:
			best = dd
			bp = p
	return Vector3(bp.x, bp.y, sqrt(best))


func _ground_post(x: float, z: float, h: float, dmin: float, nearest: Dictionary) -> float:
	var ry := 0.0
	if not nearest.is_empty():
		ry = (nearest.p as Vector3).y
	# The marsh: flat, just under the water, mud and reeds.
	var in_m := _rect_dist(x, z, MARSH)
	if in_m < 20.0:
		h = lerpf(-0.6 + 0.2 * sin(x * 0.2) * sin(z * 0.17), h, smoothstep(0.0, 20.0, in_m))
	# The cellar is a cut under its own stone roof.
	if x > 380.0 and x < 480.0 and z > 15.0 and z < 160.0:
		var c := _near(cellar_pts, x, z)
		var e := c.z - 6.5   # (past the widest cellar road's edge)
		if e < 12.0:
			h = minf(h, lerpf(c.y - 0.3, h, smoothstep(0.0, 12.0, e)))
	# Open-edged roads sit flush with the ground (no kerb to catch on).
	var open_edge := not nearest.is_empty() and int(nearest.bar) == 0 and int(nearest.fill) == 1
	# (Oct 23, Rauel: "a dark splotch on the road" down into the cellar, and
	# Anthony stuck there all race: under the road itself the ground was
	# pulled up to just under it too, and on a slope, between the terrain's
	# 5 m points, it came up through the road.) Under the road down into
	# the cellar it stays well down. (Only there: anywhere else the ground's
	# height decides where the dressing goes, and the level would change.)
	if dmin < 0.0 and x > 392.0 and x < 430.0 and z > 110.0 and z < 165.0:
		return minf(h, ry - 0.6)
	if open_edge and dmin < 7.0 and h < ry - 0.15:
		h = lerpf(ry - 0.15, h, smoothstep(1.5, 7.0, dmin))
	return h


func _rect_dist(x: float, z: float, r: Rect2) -> float:
	var dx := maxf(maxf(r.position.x - x, x - r.end.x), 0.0)
	var dz := maxf(maxf(r.position.y - z, z - r.end.y), 0.0)
	return Vector2(dx, dz).length()


# ---------------------------------------------------------------- features
func _features() -> void:
	_root.set_meta("headlights", true)
	_forest()
	_walls()
	_village()
	_marsh()
	_manor()
	_cellar()
	_passage()
	_graveyard()
	_strange()
	_mud()
	_village_turn()
	_concept()


## Like _edge_walls, but leaves out any piece that would poke into the road
## (round the inside of a sharp bend the edge folds back over itself).
func _safe_walls(node_name: String, d0: float, d1: float, side: float, height: float, mat: Material, parent: Node, out := 0.6, thick := 1.2, base := 1.0) -> void:
	var pts := _edge_points(d0, d1, side, out + thick * 0.5)
	var g := _group(node_name, parent)
	for i in pts.size() - 1:
		var a: Vector3 = pts[i]
		var b: Vector3 = pts[i + 1]
		var mid := (a + b) * 0.5
		var clear := minf(minf(_road_clear(a.x, a.z), _road_clear(b.x, b.z)), _road_clear(mid.x, mid.z))
		if clear < thick * 0.5:
			# On the outside of a bend the straight piece cuts the corner into
			# the road: slide it out until it clears rather than leave a gap
			# (bots sailed off through the gaps). Only skip it if that's not
			# enough (another road right there).
			var fl := Vector3(b.x - a.x, 0.0, b.z - a.z).normalized()
			var perp := Vector3(-fl.z, 0.0, fl.x)
			if _road_clear(mid.x + perp.x, mid.z + perp.z) < _road_clear(mid.x - perp.x, mid.z - perp.z):
				perp = -perp
			var shift := thick * 0.5 - clear + 0.05
			if shift > 1.2:
				continue
			a += perp * shift
			b += perp * shift
			mid = (a + b) * 0.5
		var flat := Vector3(b.x - a.x, 0.0, b.z - a.z)
		var len := flat.length() + 0.4
		if len < 0.5:
			continue
		var low := minf(a.y, b.y) - base
		var top := maxf(a.y, b.y) + height
		_solid_box("W%d" % i, Vector3(thick, top - low, len), Transform3D(Basis.looking_at(flat.normalized(), Vector3.UP), Vector3(mid.x, (low + top) * 0.5, mid.z)), mat, g)


## (Concept pass: dressed grey fieldstone, the moss is laid on top.)
var _field_m: Material
func _fieldstone() -> Material:
	if _field_m == null:
		_field_m = CP.blocks(Color(0.42, 0.41, 0.38), Color(0.33, 0.33, 0.31), Color(0.2, 0.21, 0.18), Vector2(0.7, 0.36), 0.07)
		# (Dec 8, Rauel Q1/Q5/Q9/Q10) Real stone from the SuperTuxKart pack laid
		# under the blocks: toy-scale grain, tinted by the block colours.
		(_field_m as ShaderMaterial).set_shader_parameter("photo", load("res://assets/textures/stk/rockwall.jpg"))
		(_field_m as ShaderMaterial).set_shader_parameter("photo_mix", 0.8)
		(_field_m as ShaderMaterial).set_shader_parameter("photo_tile", 3.0)
		(_field_m as ShaderMaterial).set_shader_parameter("photo_bump", 0.2)
	return _field_m


## (Dec 8, Rauel Q2/Q19/Q20) Wood for the boardwalk piles and the manor's
## timbers: the pack's planks by world position (triplanar), in the colour the
## track already had (the grain is grey and centred, so the colour is doubled).
var _wood_ms := {}
func _wood_mat(color: Color) -> StandardMaterial3D:
	var key := color.to_html()
	if not _wood_ms.has(key):
		var m := _mat(Color(color.r * 2.0, color.g * 2.0, color.b * 2.0), 0.95)
		m.albedo_texture = load("res://assets/textures/stk/wood_planks1_detail.png")
		m.normal_enabled = true
		m.normal_texture = load("res://assets/textures/stk/wood_planks1_nrm.png")
		m.normal_scale = 0.8
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3(0.9, 0.9, 0.9)
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_wood_ms[key] = m
	return _wood_ms[key]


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


func _forest() -> void:
	var g := _group("Forest")
	var ok := func(x: float, z: float, gy: float) -> bool:
		if _rect_dist(x, z, MARSH) < 4.0 and gy < 0.2:
			return false
		if _rect_dist(x, z, MANOR) < 6.0:
			return false
		if x > 5.0 and x < 175.0 and z > -40.0 and z < 55.0:
			return rng.randf() < 0.08   # the village clearing: only a few
		if x > 240.0 and x < 420.0 and z > -45.0 and z < 25.0:
			return rng.randf() < 0.25   # the graveyard: old trees, spaced
		return true
	# Tall, dark, close to the road: the canopy closes over it.
	_trees(3200, -420.0, -330.0, 620.0, 420.0, ok, g, Color(0.1, 0.16, 0.08), Color(0.17, 0.22, 0.1), 3.6, Vector2(15.0, 24.0), true)
	_trees(1400, -420.0, -330.0, 620.0, 420.0, ok, g, Color(0.15, 0.17, 0.08), Color(0.24, 0.24, 0.11), 3.4, Vector2(12.0, 19.0))
	_rocks(500, -420.0, -330.0, 620.0, 420.0, func(_x, _z, gy): return gy > 0.0, g, Vector2(0.5, 1.8), Color(0.32, 0.32, 0.3), 2.5)
	# Dead leaves and roots: small jolts on the old road.
	for spec in [["start", 30.0], ["forest", -20.0], ["forest", 40.0], ["return", 30.0], ["return_w", -40.0], ["return_w", 50.0], ["grave_out", 25.0]]:
		var rd := _nd(spec[0], spec[1])
		_rumble("Roots", _xform_on(rd), Vector3(_width_at(rd), 2, 5), g, 0.9)
	var d := _nd("start", -40.0)
	while d < _nd("village_in"):
		# (Far fewer since Oct 8: they interrupted the racing too much.)
		if rng.randf() < 0.12:
			_pothole(_xform_on(d, rng.randf_range(-2.5, 2.5), 0.0).origin, rng.randf_range(0.8, 1.2), false, g)
		d += 17.0
	d = _nd("grave_out", 10.0)
	while d < road_len - 20.0:
		if rng.randf() < 0.12:
			_pothole(_xform_on(d, rng.randf_range(-2.5, 2.5), 0.0).origin, rng.randf_range(0.8, 1.2), false, g)
		d += 19.0
	# Old lanterns on posts at the blind corners: the only guide.
	for spec in [["forest", 0.0, 1.0], ["village_in", -10.0, -1.0], ["return", 0.0, -1.0], ["return_w", 0.0, 1.0], ["grave_out", 0.0, 1.0], ["marsh_in", 0.0, -1.0]]:
		var p := _beside(spec[0], spec[1], float(spec[2]) * (_width_at(_nd(spec[0], spec[1])) * 0.5 + 1.8))
		_solid_cyl("LanternPost", 0.12, 2.6, p + Vector3(0, 1.3, 0), _mat(Color(0.2, 0.17, 0.14)), g)
		_own(_mi("Lantern", _box(Vector3(0.45, 0.6, 0.45)), _mat(Color(1.0, 0.7, 0.35), 0.5, 0.0, 2.5), Transform3D(Basis.IDENTITY, p + Vector3(0, 2.8, 0))), g)
		_light("LanternLight", p + Vector3(0, 2.8, 0), Color(1.0, 0.7, 0.35), 1.2, 12.0, g)
	_label("OVERSCALE RC · DUDLEYTOWN", _beside("start", 30.0, 0.0) + Vector3(0, 6.5, 0), -(_frame(_nd("start", 30.0))[1] as Vector3), 90, Color(0.75, 0.8, 0.75), g)


func _walls() -> void:
	var g := _group("StoneWalls")
	var stone := _fieldstone()
	# Fieldstone walls along the old roads: intact in stretches, collapsed
	# into rubble in others.
	var stretches := [["start", -45.0, "village_in", -6.0], ["grave_out", 20.0, "", -4.0], ["village_out", 4.0, "marsh_in", -6.0]]
	var k := 0
	for st in stretches:
		var a := _nd(st[0], st[1])
		var b := road_len + float(st[3]) if st[2] == "" else _nd(st[2], st[3])
		for side: float in [-1.0, 1.0]:
			var d := a
			while d < b:
				var run := rng.randf_range(25.0, 60.0)
				var e := minf(d + run, b)
				if rng.randf() < 0.75:
					_safe_walls("Wall%d" % k, d, e, side, rng.randf_range(0.6, 1.0), stone, g, rng.randf_range(0.6, 1.6), 0.9, 0.4)
					k += 1
				else:
					# Collapsed: a low spill of stones, no wall.
					var rr: Array = []
					var dd := d
					while dd < e:
						var p: Vector3 = _xform_on(dd, side * (_width_at(dd) * 0.5 + rng.randf_range(1.0, 2.5)), 0.0).origin
						var s := rng.randf_range(0.4, 0.8)
						rr.append(Transform3D(Basis.from_scale(Vector3(s, s * 0.6, s)).rotated(Vector3.UP, rng.randf() * TAU), _on_ground(p.x, p.z, 0.1)))
						dd += 1.2
					_scatter("Rubble%d" % k, _sphere(1.0, 5), stone, rr, [], g)
					k += 1
				d = e + rng.randf_range(4.0, 12.0)


func _village() -> void:
	var g := _group("Village")
	var stone := _fieldstone()
	# Foundations on the insides of the bends: the ruins are the corners.
	var d0 := _nd("village", -10.0)
	var d1 := _nd("village_out", 0.0)
	var d := d0 + 10.0
	var k := 0
	var pits: Array = []
	while d < d1:
		var fa: Vector3 = _frame(d - 8.0)[1]
		var fb: Vector3 = _frame(d + 8.0)[1]
		var turn := fa.cross(fb).y
		if absf(turn) > 0.25:
			var side := 1.0 if turn < 0.0 else -1.0
			var size := Vector2(rng.randf_range(8.0, 11.0), rng.randf_range(7.0, 10.0))
			var c: Vector3 = _xform_on(d, side * (_width_at(d) * 0.5 + size.x * 0.5 + 0.15), 0.0).origin
			var f := _frame(d)
			var basis := Basis.looking_at(Vector3(f[1].x, 0, f[1].z).normalized(), Vector3.UP)
			var gy := _ground_at(c.x, c.z)
			# Low stone walls round three sides (a gap on the far side).
			var hgt := rng.randf_range(0.7, 1.3)
			for w in [[Vector3(0, 0, -size.y * 0.5), Vector3(size.x, hgt, 0.7)], [Vector3(0, 0, size.y * 0.5), Vector3(size.x, hgt, 0.7)], [Vector3(-side * size.x * 0.5, 0, 0), Vector3(0.7, hgt, size.y)]]:
				var off: Vector3 = basis * (w[0] as Vector3).rotated(Vector3.UP, PI * 0.5)
				_solid_box("Foundation%d" % k, (w[1] as Vector3), Transform3D(basis * Basis(Vector3.UP, PI * 0.5), Vector3(c.x, gy + hgt * 0.5, c.z) + off), stone, g)
				k += 1
			if k % 2 == 0:
				# A lone chimney.
				_solid_box("Chimney%d" % k, Vector3(1.6, 7.0, 1.6), Transform3D(basis, Vector3(c.x, gy + 3.5, c.z) + basis.x * side * 2.0), stone, g)
			d += 26.0
		else:
			d += 3.0
	# Cellar holes: open pits beside the line, rimmed with stones.
	for spec in [["village", 20.0, 1.0], ["well", 26.0, -1.0], ["village_out", -24.0, 1.0]]:
		var sd := _nd(spec[0], spec[1])
		var c: Vector3 = _xform_on(sd, float(spec[2]) * (_width_at(sd) * 0.5 + 4.8), 0.0).origin
		pits.append(c)
	for i in pits.size():
		var c: Vector3 = pits[i]
		var gy := _ground_at(c.x, c.z)
		var rim: Array = []
		for j in 18:
			var a := TAU * j / 18.0
			rim.append(Transform3D(Basis.from_scale(Vector3(0.6, 0.35, 0.6)), Vector3(c.x + cos(a) * 3.6, gy + 0.1, c.z + sin(a) * 3.0)))
		_scatter("PitRim%d" % i, _sphere(1.0, 5), stone, rim, [], g)
		_own(_mi("PitDark%d" % i, _cyl(3.3, 0.1, 3.3, 16), _mat(Color(0.02, 0.02, 0.02), 1.0), Transform3D(Basis.from_scale(Vector3(1, 1, 0.85)), Vector3(c.x, gy - 0.05, c.z))), g)
		_catch("Pit%d" % i, Vector3(c.x, gy - 2.0, c.z), Vector3(5.5, 3.0, 4.6), 0.0, g)
	# The well: stacked stone, a broken roof, the bucket. Right after it,
	# the tight right.
	var wp := _beside("well", -6.0, -(_width_at(_nd("well", -6.0)) * 0.5 + 2.6))
	_solid_cyl("Well", 1.5, 1.1, wp + Vector3(0, 0.55, 0), stone, g)
	for s: float in [-1.0, 1.0]:
		_own(_mi("WellPost", _box(Vector3(0.25, 3.0, 0.25)), _mat(Color(0.25, 0.2, 0.15)), Transform3D(Basis.IDENTITY, wp + Vector3(s * 1.3, 1.5, 0))), g)
	var roof := PrismMesh.new()
	roof.size = Vector3(3.4, 1.0, 2.2)
	_own(_mi("WellRoof", roof, _mat(Color(0.22, 0.18, 0.13)), Transform3D(Basis(Vector3.FORWARD, 0.2), wp + Vector3(0, 3.3, 0))), g)
	_own(_mi("Bucket", _cyl(0.3, 0.45, 0.25, 8), _mat(Color(0.3, 0.25, 0.2), 0.8, 0.3), Transform3D(Basis.IDENTITY, wp + Vector3(0.3, 1.8, 0))), g)
	_label("DUDLEYTOWN", _beside("village", -20.0, -9.0) + Vector3(0, 3.0, 0), -(_frame(_nd("village", -20.0))[1] as Vector3), 70, Color(0.75, 0.75, 0.7), g)


func _dog(node_name: String, pos: Vector3, facing: Vector3, parent: Node) -> void:
	var dog := Node3D.new()
	dog.name = node_name
	dog.set_script(load("res://scripts/dog_watch.gd"))
	dog.transform = Transform3D(Basis.looking_at(Vector3(facing.x, 0, facing.z).normalized(), Vector3.UP).scaled(Vector3.ONE * 1.6), pos)
	var black := _mat(Color(0.03, 0.03, 0.035), 0.6)
	dog.add_child(_mi("Body", _sphere(1.0, 10), black, Transform3D(Basis.from_scale(Vector3(0.55, 0.55, 1.0)), Vector3(0, 1.0, 0.2))))
	for c in [Vector2(-0.3, -0.4), Vector2(0.3, -0.4), Vector2(-0.3, 0.8), Vector2(0.3, 0.8)]:
		dog.add_child(_mi("Leg", _cyl(0.12, 1.0, -1.0, 6), black, Transform3D(Basis.IDENTITY, Vector3(c.x, 0.5, c.y))))
	dog.add_child(_mi("Tail", _cyl(0.07, 0.9, 0.03, 5), black, Transform3D(Basis(Vector3.RIGHT, -0.9), Vector3(0, 1.1, 1.3))))
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 1.45, -0.75)
	head.add_child(_mi("Skull", _sphere(0.35, 8), black))
	head.add_child(_mi("Snout", _box(Vector3(0.28, 0.25, 0.4)), black, Transform3D(Basis.IDENTITY, Vector3(0, -0.07, -0.35))))
	for s: float in [-1.0, 1.0]:
		head.add_child(_mi("Ear", _cyl(0.0, 0.3, 0.1, 4), black, Transform3D(Basis.IDENTITY, Vector3(s * 0.18, 0.35, 0.05))))
		head.add_child(_mi("Eye", _sphere(0.05, 5), _mat(Color(0.6, 0.45, 0.2), 0.3, 0.0, 1.2), Transform3D(Basis.IDENTITY, Vector3(s * 0.13, 0.05, -0.3))))
	dog.add_child(head)
	_own(dog, parent)


func _marsh() -> void:
	var g := _group("Marsh")
	var water := ShaderMaterial.new()
	water.shader = load("res://shaders/sea.gdshader")
	water.set_shader_parameter("shallow", Color(0.1, 0.12, 0.09))
	water.set_shader_parameter("deep", Color(0.05, 0.06, 0.05))
	water.set_shader_parameter("shore_point", MARSH.get_center())
	water.set_shader_parameter("rough", 0.45)
	water.set_shader_parameter("spec", 0.25)
	var q := PlaneMesh.new()
	q.size = MARSH.size + Vector2(40, 40)
	_own(_mi("MarshWater", q, water, Transform3D(Basis.IDENTITY, Vector3(MARSH.get_center().x, MARSH_Y, MARSH.get_center().y))), g)
	# Reeds.
	var reeds: Array = []
	var rc: Array = []
	var tries := 0
	while reeds.size() < 3500 and tries < 30000:
		tries += 1
		var x := rng.randf_range(MARSH.position.x - 10.0, MARSH.end.x + 10.0)
		var z := rng.randf_range(MARSH.position.y - 10.0, MARSH.end.y + 10.0)
		if _road_clear(x, z) < 1.5:
			continue
		var gy := _ground_at(x, z)
		reeds.append(Transform3D(Basis.from_scale(Vector3(0.6, rng.randf_range(2.0, 3.2), 0.6)).rotated(Vector3.UP, rng.randf() * TAU), Vector3(x, gy, z)))
		rc.append(Color(0.3, 0.32, 0.18).lerp(Color(0.42, 0.4, 0.25), rng.randf()))
	_scatter("Reeds", _tuft(), _blade_mat(), reeds, rc, g, false)
	# The boardwalk: low rotten rails in places, missing boards (holes you
	# bump over), loose planks that rattle.
	var wood := _wood_mat(Color(0.28, 0.22, 0.16))
	var a := _nd("boardwalk", 4.0)
	var b := _nd("manor_in", -6.0)
	var piles: Array = []
	var d := a
	while d < b:
		for s: float in [-1.0, 1.0]:
			var p: Vector3 = _xform_on(d, s * (_width_at(d) * 0.5 - 0.2), 0.0).origin
			var gy := _ground_at(p.x, p.z)
			if p.y - gy > 0.5:
				piles.append(Transform3D(Basis.from_scale(Vector3(1, p.y - gy + 0.8, 1)).rotated(Vector3.FORWARD, rng.randf_range(-0.12, 0.12)), Vector3(p.x, (p.y + gy) * 0.5 - 0.4, p.z)))
		d += 3.5
	_scatter("Piles", _cyl(0.18, 1.0, -1.0, 6), wood, piles, [], g)
	d = a + 10.0
	var k := 0
	while d < b - 6.0:
		if rng.randf() < 0.5:
			_rumble("LoosePlanks%d" % k, _xform_on(d), Vector3(_width_at(d), 2, 3), g, 0.8)
		if rng.randf() < 0.06:
			_pothole(_xform_on(d, rng.randf_range(-1.2, 1.2), 0.0).origin, 0.8, true, g)
		d += 9.0
		k += 1
	# Fall off the boardwalk where there's no mud route below and you're put
	# back on it.
	var ds := _nd("bw_split")
	var dr := _nd("bw_rejoin")
	_edge_catch("FallA", a + 14.0, ds - 18.0, -1.0, g, 9.0, 1.2, 4.0)
	_edge_catch("FallB", a + 14.0, ds - 18.0, 1.0, g, 9.0, 1.2, 4.0)
	_edge_catch("FallC", dr + 4.0, b - 4.0, -1.0, g, 9.0, 1.2, 4.0)
	_edge_catch("FallD", dr + 4.0, b - 4.0, 1.0, g, 9.0, 1.2, 4.0)
	# Rotten rails along the twisting middle (except where it's broken for
	# the drop to the mud).
	var rail := _mat(Color(0.3, 0.25, 0.18), 0.95)
	# (Not round the inside of the sharp bend where the routes rejoin.)
	_safe_walls("RailL", a + 2.0, dr - 10.0, -1.0, 1.0, rail, g, 0.05, 0.2, 0.15)
	_safe_walls("RailL2", dr + 10.0, b, -1.0, 1.0, rail, g, 0.05, 0.2, 0.15)
	_safe_walls("RailR0", a + 2.0, ds - 1.0, 1.0, 1.0, rail, g, 0.05, 0.2, 0.15)
	_edge_walls("RailR2", dr + 1.0, b, 1.0, 1.0, rail, g, 0.05, 0.2, 0.15)
	_safe_walls("RailR", ds + 10.0, dr - 12.0, 1.0, 1.0, rail, g, 0.05, 0.2, 0.15)
	# Anywhere else in the marsh: in the water means back on the boards.
	var ci := 0
	var x := MARSH.position.x
	while x < MARSH.end.x:
		var z := MARSH.position.y
		while z < MARSH.end.y:
			var c := Vector3(x + 5.0, 0, z + 5.0)
			var far := _near(low_pts, c.x, c.z).z > 11.0 and _road_clear(c.x, c.z) > 7.0
			if far and _ground_at(c.x, c.z) < 0.0:
				_catch("Mire%d" % ci, Vector3(c.x, MARSH_Y - 2.6, c.z), Vector3(10, 5, 10), 0.0, g)
				ci += 1
			z += 10.0
		x += 10.0
	_label("↓ MUD", (_frame(ds - 8.0)[0] as Vector3) + Vector3(0, 3.0, 0), -(_frame(ds - 8.0)[1] as Vector3), 50, Color(0.7, 0.65, 0.5), g)
	# The black dog, at the edge of the marsh, watching.
	_dog("BlackDog", _on_ground(176.0, 100.0, 0.0), Vector3(1, 0, 0.1), g)
	_audio_zone("MarshHush", Vector3(MARSH.get_center().x, 2, MARSH.get_center().y), Vector3(MARSH.size.x, 8, MARSH.size.y), ["hush"], g)


func _tuft() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 6:
		var a := TAU * float(i) / 6.0 + 0.4 * sin(i * 3.1)
		var lean := Vector3(cos(a), 0, sin(a)) * (0.15 + 0.12 * float(i % 3))
		var side := Vector3(-sin(a), 0, cos(a)) * 0.07
		var base := Vector3(cos(a), 0, sin(a)) * 0.1
		var tip := base + lean + Vector3(0, 0.8 + 0.2 * float((i * 5) % 4) / 3.0, 0)
		st.set_normal(Vector3(cos(a), 0.4, sin(a)).normalized())
		st.add_vertex(base - side)
		st.add_vertex(base + side)
		st.add_vertex(tip)
	return st.commit()


func _blade_mat() -> StandardMaterial3D:
	var m := _vertex_color_mat(0.9)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _manor() -> void:
	var g := _group("Manor")
	var stone := _fieldstone()
	var wood := _wood_mat(Color(0.26, 0.19, 0.13))
	var d0 := _nd("manor_in", -4.0)
	var d1 := _nd("manor_out", 4.0)
	# Ruined walls along both sides: tall in places, broken down in others,
	# and one stretch knocked through (the collapsed wall).
	var d := d0
	var k := 0
	var gap0 := _nd("manor_in", 26.0)
	var gap1 := gap0 + 9.0
	var dh := _nd("hearth")
	while d < d1:
		var e := minf(d + 4.0, d1)
		for side: float in [-1.0, 1.0]:
			if side > 0.0 and d > gap0 and d < gap1:
				continue
			if side < 0.0 and absf(d - dh) < 10.0:
				continue   # the hearth stands free here
			_safe_walls("Ruin%d" % k, d, e, side, rng.randf_range(3.0, 9.0), stone, g, 0.4, 1.4, 0.8)
			k += 1
		d = e
	# Rubble through the knocked-through wall.
	var rr: Array = []
	d = gap0
	while d < gap1:
		var p: Vector3 = _xform_on(d, _width_at(d) * 0.5 + rng.randf_range(1.5, 5.0), 0.0).origin
		var s := rng.randf_range(0.5, 1.1)
		rr.append(Transform3D(Basis.from_scale(Vector3(s * 1.4, s * 0.7, s)).rotated(Vector3.UP, rng.randf() * TAU), p + Vector3(0, -0.6, 0)))
		d += 0.8
	_scatter("WallRubble", _box(Vector3(1, 1, 1)), stone, rr, [], g)
	# The front doorway: just the shape of it left.
	var fe := _frame(d0 + 2.0)
	var fb := Basis.looking_at(Vector3(fe[1].x, 0, fe[1].z).normalized(), Vector3.UP)
	_own(_mi("DoorLintel", _box(Vector3(_width_at(d0) + 3.0, 1.2, 1.4)), stone, Transform3D(fb, (fe[0] as Vector3) + Vector3(0, 5.2, 0))), g)
	# A fallen beam you drive under, leaning across a room.
	var bf := _frame(_nd("manor_in", 34.0))
	_own(_mi("LeaningBeam", _box(Vector3(0.8, 0.8, 14.0)), wood, Transform3D(Basis.looking_at((bf[2] as Vector3), Vector3.UP) * Basis(Vector3.RIGHT, 0.28), (bf[0] as Vector3) + Vector3(0, 4.2, 0))), g)
	# The hearth: a great stone fireplace standing alone; the road goes
	# round it.
	var hf := _frame(_nd("hearth"))
	var hearth: Vector3 = (hf[0] as Vector3) - (hf[2] as Vector3) * (_width_at(_nd("hearth")) * 0.5 + 3.2)
	var hb := Basis.looking_at(Vector3(hf[1].x, 0, hf[1].z).normalized(), Vector3.UP)
	_solid_box("Hearth", Vector3(6, 4.5, 3), Transform3D(hb, hearth + Vector3(0, 2.25, 0)), stone, g)
	_solid_box("HearthStack", Vector3(3, 9, 2.4), Transform3D(hb, hearth + Vector3(0, 8.5, 0)), stone, g)
	_own(_mi("Firebox", _box(Vector3(3.2, 2.2, 0.4)), _mat(Color(0.03, 0.02, 0.02)), Transform3D(hb, hearth + Vector3(0, 1.2, 0) + hb.x * 0.0 + (hf[2] as Vector3) * 1.35)), g)
	# A staircase to nowhere.
	var sp := _beside("manor_out", -10.0, -(_width_at(_nd("manor_out", -10.0)) * 0.5 + 3.5))
	for i in 8:
		_own(_mi("Stair%d" % i, _box(Vector3(2.4, 0.5, 1.0)), wood, Transform3D(hb, sp + Vector3(0, 0.6 + i * 0.55, 0) + hb.z * -float(i) * 0.9)), g)
	# Broken floorboards.
	d = d0 + 8.0
	while d < d1 - 8.0:
		if rng.randf() < 0.15:
			_pothole(_xform_on(d, rng.randf_range(-2.0, 2.0), 0.0).origin, 0.9, false, g)
		d += 6.0
	# The hazards: a beam that drops, a swinging timber round the hearth, a
	# second beam before the floor gives way.
	_beam("Beam1", _nd("manor_in", 14.0), 0.0, g)
	var sw := _frame(_nd("hearth", 16.0))
	var hm := Node3D.new()
	hm.name = "SwingTimber"
	hm.set_script(load("res://scripts/hammer.gd"))
	hm.set("arm", 7.0)
	hm.set("timber", true)
	hm.set("road_half", _width_at(_nd("hearth", 16.0)) * 0.5)
	hm.set("period", 3.8)
	hm.set("hold", 0.9)
	hm.set("head_size", Vector3(2.6, 1.6, 1.6))
	hm.transform = Transform3D(Basis.looking_at(Vector3(sw[1].x, 0, sw[1].z).normalized(), Vector3.UP), (sw[0] as Vector3) + Vector3(0, 8.0, 0))
	_own(hm, g)
	_beam("Beam2", _nd("manor_out", -8.0), 0.45, g)
	# Dust in the air, light falling through where the roof's gone.
	var dust := Weapons.puffs(Color(0.6, 0.58, 0.52), 30, 6.0, 0.12)
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(30, 3, 30)
	dust.direction = Vector3(0, -0.2, 0)
	dust.initial_velocity_min = 0.1
	dust.initial_velocity_max = 0.3
	dust.gravity = Vector3(0, -0.05, 0)
	_emitter("Dust", dust, Vector3(MANOR.get_center().x, 4.0, MANOR.get_center().y), g)
	_audio_zone("ManorEcho", Vector3(MANOR.get_center().x, 4, MANOR.get_center().y), Vector3(MANOR.size.x, 14, MANOR.size.y), ["echo"], g)
	# (Oct 23, Rauel's "Baby Crying") A baby crying somewhere in the ruins,
	# as you come through: about once a lap.
	var cry := Area3D.new()
	cry.name = "Crying"
	cry.set_script(load("res://scripts/cursed_voices.gd"))
	cry.set("size", Vector3(MANOR.size.x + 10.0, 24, MANOR.size.y + 10.0))
	cry.set("sounds", ["baby_crying"] as Array[String])
	cry.set("every", Vector2(7.0, 12.0))
	cry.set("db", 3.0)   # (Oct 24, Rauel didn't hear it at -9: louder, carries further,
	cry.set("unit", 26.0)   # and from up ahead to the side, so you drive past it)
	cry.set("ahead", true)
	cry.position = Vector3(MANOR.get_center().x, 0, MANOR.get_center().y)
	_own(cry, g)
	# The outer shell: tall broken walls, so the ruin reads from the marsh.
	for spec in [[MANOR.position.x, MANOR.position.y, MANOR.end.x, MANOR.position.y], [MANOR.end.x, MANOR.position.y, MANOR.end.x, MANOR.end.y], [MANOR.position.x, MANOR.end.y, MANOR.end.x, MANOR.end.y]]:
		var p0 := Vector2(spec[0], spec[1])
		var p1 := Vector2(spec[2], spec[3])
		var n := int(p0.distance_to(p1) / 4.0)
		for i in n:
			var t := (float(i) + 0.5) / n
			var c := p0.lerp(p1, t)
			if _road_clear(c.x, c.y) < 4.0:
				continue
			var h := rng.randf_range(2.0, 12.0) if rng.randf() < 0.8 else 0.0
			if h <= 0.0:
				continue
			var dir := (p1 - p0).normalized()
			_solid_box("Shell%d" % i, Vector3(4.2, h, 1.4), Transform3D(Basis.looking_at(Vector3(dir.y, 0, -dir.x), Vector3.UP), Vector3(c.x, 1.0 + h * 0.5, c.y)), stone, g)


func _beam(node_name: String, d: float, phase: float, parent: Node) -> void:
	var f := _frame(d)
	var fb := Node3D.new()
	fb.name = node_name
	fb.set_script(load("res://scripts/falling_beam.gd"))
	fb.set("span", _width_at(d) + 2.0)
	fb.set("phase", phase)
	fb.transform = Transform3D(Basis.looking_at(Vector3(f[1].x, 0, f[1].z).normalized(), Vector3.UP), f[0])
	_own(fb, parent)


func _cellar() -> void:
	var g := _group("Cellar")
	var stone := _fieldstone()
	var d0 := _nd("manor_out", 10.0)
	var d1 := _nd("dry_exit", -4.0)
	var hgt := 4.4
	var fc: Curve3D = flooded.path.curve
	var fl: float = flooded.len
	var fhw := FLOOD_W * 0.5
	# Where the flooded tunnel forks off the left side; where the cellar's
	# left wall can stand again (clear of the tunnel); and the tunnel's
	# mouth, where its own wall on the road side can start (clear of the
	# road).
	var dfork := _nd("cellar", -10.0)
	var dgore := dfork
	while dgore < d1 and _clear_of(fc, FLOOD_W, _edge_points(dgore, dgore, -1.0, 1.1)[0]) < 1.0:
		dgore += 1.0
	var mouth := 1.0
	while mouth < fl - 12.0:
		var mf := _frame_on(fc, mouth)
		if _main_clear((mf[0] as Vector3) + (mf[2] as Vector3) * (fhw + 1.0)) > 1.0:
			break
		mouth += 1.0
	# Walls and a low vault over the dry way.
	_safe_walls("CellarR", d0, d1, 1.0, hgt, stone, g, 0.3, 1.6, 1.0)
	_safe_walls("CellarL1", d0, dfork, -1.0, hgt, stone, g, 0.3, 1.6, 1.0)
	_safe_walls("CellarL2", dgore, d1, -1.0, hgt, stone, g, 0.3, 1.6, 1.0)
	_ceiling("Vault", d0 + 6.0, d1 - 2.0, hgt, stone, g, 2.0, 1.2)
	# Out of the cellar the road keeps bending right toward the graves: a
	# low wall round the outside (on the wider road bots came up out of the
	# dry way faster and slid off across the field).
	_safe_walls("ExitWall", d1 - 1.0, _nd("graveyard", 12.0), -1.0, 1.1, stone, g, 0.4, 1.0, 1.0)
	# The flooded tunnel: walls and roof of its own. Its outer wall carries
	# on from the cellar's at the fork; the one on the road side starts at
	# the mouth.
	for side: float in [-1.0, 1.0]:
		var pts: Array = []
		var d := 0.0 if side < 0.0 else mouth
		while d <= fl - 6.0:
			var f := _frame_on(fc, d)
			pts.append((f[0] as Vector3) + (f[2] as Vector3) * side * (fhw + 1.0))
			d += 3.0
		for i in pts.size() - 1:
			var p: Vector3 = pts[i]
			var q: Vector3 = pts[i + 1]
			var flat := Vector3(q.x - p.x, 0, q.z - p.z)
			if flat.length() < 0.5:
				continue
			var lo := minf(p.y, q.y) - 1.0
			var hi := maxf(p.y, q.y) + hgt - 0.4
			_solid_box("FloodWall%d_%d" % [int(side), i], Vector3(1.6, hi - lo, flat.length() + 0.4), Transform3D(Basis.looking_at(flat.normalized(), Vector3.UP), Vector3((p.x + q.x) * 0.5, (lo + hi) * 0.5, (p.z + q.z) * 0.5)), stone, g)
	var d := maxf(1.0, mouth - 8.0)
	var k := 0
	while d < fl - 6.0:
		var dn := minf(d + 4.0, fl - 6.0)
		var f := _frame_on(fc, (d + dn) * 0.5)
		_own(_mi("FloodRoof%d" % k, _box(Vector3(FLOOD_W + 3.5, 1.2, dn - d + 0.6)), stone, Transform3D(Basis.looking_at(Vector3(f[1].x, 0, f[1].z).normalized(), Vector3.UP), (f[0] as Vector3) + Vector3(0, hgt - 0.4 + 0.6, 0))), g)
		k += 1
		d = dn
	# Black water on the floor (the road's water style does the grip); a
	# dark sheet over it so you can't see the bottom.
	var black := _mat(Color(0.02, 0.025, 0.03, 0.82), 0.05, 0.3)
	d = maxf(0.0, mouth - 4.0)
	while d < fl:
		var f := _frame_on(fc, d)
		var p: Vector3 = f[0]
		if p.y < -3.0:
			_own(_mi("BlackWater", _box(Vector3(FLOOD_W + 0.2, 0.04, 3.4)), black, Transform3D(Basis.looking_at(Vector3(f[1].x, 0, f[1].z).normalized(), Vector3.UP), p + Vector3(0, 0.12, 0))), g)
		d += 3.0
	d = _nd("cellar", -8.0)
	while d < _nd("cellar_split", 4.0):
		var f := _frame(d)
		_own(_mi("BlackWaterMain", _box(Vector3(_width_at(d) + 0.4, 0.04, 3.4)), black, Transform3D(Basis.looking_at(Vector3(f[1].x, 0, f[1].z).normalized(), Vector3.UP), (f[0] as Vector3) + Vector3(0, 0.12, 0))), g)
		d += 3.0
	# Columns, a single dim lamp, dripping water. Dark for you.
	d = d0 + 10.0
	while d < d1 - 6.0:
		for s: float in [-1.0, 1.0]:
			var p: Vector3 = _xform_on(d, s * (_width_at(d) * 0.5 + 0.2), 0.0).origin
			if _clear_of(fc, FLOOD_W, p) < 1.0:
				continue   # (not in the tunnel's way)
			_solid_cyl("Column", 0.5, hgt, p + Vector3(0, hgt * 0.5, 0), stone, g)
		d += 12.0
	var lp: Vector3 = _xform_on(_nd("cellar_split", 30.0), 0.0, hgt - 0.8).origin
	_light("CellarLamp", lp, Color(0.9, 0.7, 0.4), 0.7, 9.0, g)
	# (Nov 27, Rauel: "I'm supposed to hear a variety of sounds in this
	# location, but I literally hear only the music and the car going.")
	# The cellar's own sounds, loud enough to come through the music (which
	# is never muffled on the racing tracks): water dripping all through it,
	# old timber creaking overhead, and a cold draught at each end.
	_loop_at("Drips", "res://assets/sfx/drips_loop.ogg", _xform_on(_nd("cellar")).origin, 4.0, 16.0, g)
	_loop_at("Drips2", "res://assets/sfx/drips_loop.ogg", (_frame_on(fc, fl * 0.5)[0] as Vector3), 4.0, 16.0, g)
	_loop_at("Drips3", "res://assets/sfx/drips_loop.ogg", _xform_on(_nd("cellar_split", 40.0), 0.0, 3.0).origin, 3.0, 16.0, g)
	_loop_at("CellarCreak", "res://assets/sfx/creak_loop.wav", _xform_on(_nd("cellar_split", 15.0), 0.0, 4.0).origin, 2.0, 18.0, g)
	_loop_at("CellarDraughtIn", "res://assets/sfx/wind_loop.ogg", _xform_on(d0, 0.0, 3.0).origin, -2.0, 14.0, g)
	_loop_at("CellarDraughtOut", "res://assets/sfx/wind_loop.ogg", _xform_on(d1, 0.0, 3.0).origin, -2.0, 14.0, g)
	d = d0 + 4.0
	while d < d1:
		var dn := minf(d + 14.0, d1)
		var f := _frame((d + dn) * 0.5)
		_dark(f[0], Vector3(14, 8, dn - d + 4.0), Basis.looking_at(Vector3(f[1].x, 0, f[1].z).normalized(), Vector3.UP), g)
		d = dn
	d = mouth
	while d < fl - 6.0:
		var dn := minf(d + 14.0, fl - 6.0)
		var f := _frame_on(fc, (d + dn) * 0.5)
		_dark(f[0], Vector3(FLOOD_W + 4.0, 8, dn - d + 4.0), Basis.looking_at(Vector3(f[1].x, 0, f[1].z).normalized(), Vector3.UP), g)
		d = dn
	_audio_zone("CellarEcho", Vector3(435, -1, 80), Vector3(70, 10, 120), ["echo", "hush"], g)
	# The doorway at the end of the flooded tunnel: a stone frame round a
	# darkness the headlights don't reach into.
	var ef := _frame_on(fc, fl - 1.0)
	var eb := Basis.looking_at(Vector3(ef[1].x, 0, ef[1].z).normalized(), Vector3.UP)
	var ep: Vector3 = ef[0]
	for side: float in [-1.0, 1.0]:
		_solid_box("DoorPost", Vector3(1.2, 4.4, 1.2), Transform3D(eb, ep + eb.x * side * (fhw + 0.6) + Vector3(0, 2.2, 0)), stone, g)
	_solid_box("DoorLintel", Vector3(FLOOD_W + 2.4, 1.0, 1.4), Transform3D(eb, ep + Vector3(0, 4.6, 0)), stone, g)
	_solid_box("DoorBack", Vector3(FLOOD_W + 2.4, 6.0, 1.0), Transform3D(eb, ep - eb.z * 3.0 + Vector3(0, 2.5, 0)), stone, g)
	var void_mat := _mat(Color(0, 0, 0), 1.0)
	void_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_own(_mi("TheDark", _box(Vector3(FLOOD_W + 0.2, 4.2, 0.1)), void_mat, Transform3D(eb, ep - eb.z * 0.6 + Vector3(0, 2.1, 0))), g)
	_label("D O N ' T", ep + Vector3(0, 5.6, 0) + eb.z * 0.8, eb.z, 34, Color(0.55, 0.15, 0.1), g)
	var pc: Curve3D = passage.path.curve
	var sf := _frame_on(pc, 2.0)
	var pin := Area3D.new()
	pin.name = "IntoThePassage"
	pin.set_script(load("res://scripts/portal.gd"))
	pin.set("size", Vector3(FLOOD_W + 1.0, 5.0, 2.0))
	pin.set("exit", Transform3D(Basis.looking_at(sf[1], Vector3.UP), (sf[0] as Vector3) + Vector3(0, 0.6, 0)))
	pin.transform = Transform3D(eb, ep + eb.z * 1.6)
	_own(pin, g)
	# (No sign for it any more: Oct 11, "not too obvious".)
	_shortcut_mouth(fc, mouth, hgt - 0.4, dfork, g)


## How far `p` is outside the edge of a road of width `w` along `curve`
## (negative: on it).
func _clear_of(curve: Curve3D, w: float, p: Vector3) -> float:
	var q := curve.get_closest_point(p)
	return Vector2(q.x - p.x, q.z - p.z).length() - w * 0.5


func _main_clear(p: Vector3) -> float:
	var off := main_curve.get_closest_offset(p)
	var q := main_curve.sample_baked(off)
	return Vector2(q.x - p.x, q.z - p.z).length() - _width_at(off) * 0.5


## The shortcut's mouth (Oct 11 notes): a curtain of hanging vines across
## it (drive-through: no collision), a blackness behind, red eyes blinking
## in it, and a whistle from in there as a driver comes down the cellar.
func _shortcut_mouth(fc: Curve3D, mouth: float, top: float, dfork: float, g0: Node) -> void:
	var g := _group("ShortcutMouth", g0)
	var fhw := FLOOD_W * 0.5
	var mf := _frame_on(fc, mouth)
	var mp: Vector3 = mf[0]
	var mb := Basis.looking_at(Vector3(mf[1].x, 0, mf[1].z).normalized(), Vector3.UP)
	# Vines: strands hanging from the lintel in two staggered rows, most of
	# them nearly to the water, leaves all down them; more over the stone
	# either side and trailing over the cellar wall before it. One mesh,
	# swaying a little.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var greens := [Color(0.13, 0.22, 0.07), Color(0.18, 0.28, 0.09), Color(0.1, 0.16, 0.06), Color(0.22, 0.3, 0.1)]
	for row in 2:
		var x := -fhw - 0.6 + row * 0.14
		while x < fhw + 0.6:
			var long := rng.randf() < 0.7
			var length := rng.randf_range(top - 0.8, top - 0.15) if long else rng.randf_range(1.2, 2.8)
			_vine(st, Vector3(x, top, -row * 0.45 + rng.randf_range(-0.1, 0.1)), length, greens)
			x += rng.randf_range(0.2, 0.34)
	# Over the stone round the opening (the walls start ~0.2 past the edge).
	for side: float in [-1.0, 1.0]:
		for j in 6:
			_vine(st, Vector3(side * (fhw + 0.6 + j * 0.3), top + 0.6, 0.85), rng.randf_range(1.0, top), greens)
	var lintel_leaves := 0
	while lintel_leaves < 140:
		_leaf(st, Vector3(rng.randf_range(-fhw - 1.4, fhw + 1.4), top + rng.randf_range(-0.2, 0.9), rng.randf_range(-0.5, 0.9)), rng.randf_range(0.14, 0.24), greens[lintel_leaves % greens.size()])
		lintel_leaves += 1
	var vine_mat := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode cull_disabled;
uniform float top_y = 4.0;
void vertex() {
	float hang = clamp((top_y - VERTEX.y) / 4.0, 0.0, 1.0);
	float ph = VERTEX.x * 1.7 + VERTEX.z * 0.6;
	VERTEX.z += sin(TIME * 1.1 + ph) * 0.07 * hang * hang;
	VERTEX.x += sin(TIME * 0.8 + ph * 1.3) * 0.04 * hang * hang;
}
void fragment() {
	ALBEDO = pow(COLOR.rgb, vec3(2.2));   // (vertex colours are sRGB)
	ROUGHNESS = 0.85;
}
"""
	vine_mat.shader = sh
	vine_mat.set_shader_parameter("top_y", top)
	st.generate_normals()
	var vines := _mi("Vines", st.commit(), vine_mat, Transform3D(mb, mp))
	vines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(vines, g)
	# Trailing over the cellar's left wall in the last stretch before the
	# fork: the vines look like they belong to the place.
	var st2 := SurfaceTool.new()
	st2.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dd := dfork - 26.0
	while dd < dfork:
		var f := _frame(dd)
		var p: Vector3 = (f[0] as Vector3) - (f[2] as Vector3) * (_width_at(dd) * 0.5 + 0.5)   # (on the wall's face)
		if rng.randf() < 0.6:
			_vine(st2, p + Vector3(0, top, 0) - mp, rng.randf_range(0.8, 2.6), greens)
		dd += rng.randf_range(0.6, 1.4)
	st2.generate_normals()
	var wall_vines := _mi("WallVines", st2.commit(), vine_mat, Transform3D(Basis.IDENTITY, mp))
	wall_vines.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(wall_vines, g)
	# The blackness: veils of dark, each darker, a few metres apart inside.
	for i in 3:
		var vd := mouth + 2.4 + i * 3.0
		var vf := _frame_on(fc, vd)
		var veil := StandardMaterial3D.new()
		veil.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		veil.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		veil.cull_mode = BaseMaterial3D.CULL_DISABLED
		veil.albedo_color = Color(0, 0, 0, [0.55, 0.68, 0.8][i])
		var q := QuadMesh.new()
		q.size = Vector2(FLOOD_W + 0.6, top + 0.2)
		var vb := Basis.looking_at(Vector3(vf[1].x, 0, vf[1].z).normalized(), Vector3.UP)
		var vm := _mi("Blackness%d" % i, q, veil, Transform3D(vb, (vf[0] as Vector3) + Vector3(0, (top + 0.2) * 0.5 - 0.05, 0)))
		vm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_own(vm, g)
	# Eyes in the dark: red, blinking at random.
	var eyes := Node3D.new()
	eyes.name = "Eyes"
	eyes.set_script(load("res://scripts/rw_eyes.gd"))
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.2, 0.0, 0.0)
	red.emission_enabled = true
	red.emission = Color(1.0, 0.03, 0.01)
	red.emission_energy_multiplier = 9.0
	var eye := _sphere(0.11, 8)
	# (Up the sides and high: over the cars' heads where they drive through.)
	var spots := [[2.0, -2.4, 1.9], [2.1, 3.0, 1.4], [4.9, 0.4, 2.9], [5.1, -3.1, 1.3], [5.0, 2.7, 2.2], [7.9, -2.9, 2.6], [8.1, 1.1, 2.4]]
	for i in spots.size():
		var s: Array = spots[i]
		var ef := _frame_on(fc, mouth + float(s[0]))
		var eb := Basis.looking_at(-Vector3(ef[1].x, 0, ef[1].z).normalized(), Vector3.UP)   # facing out
		var pair := Node3D.new()
		pair.name = "Pair%d" % i
		var sep := rng.randf_range(0.24, 0.34)
		pair.transform = Transform3D(eb.rotated(Vector3.UP, rng.randf_range(-0.3, 0.3)), (ef[0] as Vector3) + (ef[2] as Vector3) * float(s[1]) + Vector3(0, float(s[2]), 0))
		for side: float in [-1.0, 1.0]:
			var m := _mi("Eye", eye, red, Transform3D(Basis.from_scale(Vector3(1.25, 0.8, 0.6)).rotated(Vector3.FORWARD, side * 0.12), Vector3(side * sep * 0.5, 0, 0)))
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			pair.add_child(m)
		eyes.add_child(pair)
	eyes.set("seed_val", 1011)
	_own(eyes, g)
	# The whistle: comes out of the mouth as a player drives down past the
	# manor's last room toward it (about a second and a half away).
	var wd := dfork - 34.0
	var wf := _frame(wd)
	var wh := Area3D.new()
	wh.name = "Whistle"
	wh.set_script(load("res://scripts/rw_whistle.gd"))
	wh.set("size", Vector3(_width_at(wd) + 6.0, 6.0, 3.0))
	wh.set("source", mp + Vector3(0, 2.0, 0) + (mf[1] as Vector3) * 2.0)
	wh.transform = Transform3D(Basis.looking_at(Vector3(wf[1].x, 0, wf[1].z).normalized(), Vector3.UP), wf[0])
	_own(wh, g)


## One hanging vine into `st`: a thin strand from `at` (local to the mesh)
## `length` down, wandering a little, leaves all the way down.
func _vine(st: SurfaceTool, at: Vector3, length: float, greens: Array) -> void:
	var c: Color = greens[rng.randi() % greens.size()]
	var lean := Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12))
	var n := maxi(2, int(length / 0.25))
	var prev := at
	for i in n:
		var t := float(i + 1) / n
		var p := at + Vector3(sin(t * 7.0 + at.x * 3.0) * 0.05, -length * t, 0) + lean * t * length * 0.3
		_strand(st, prev, p, 0.035, c.darkened(0.25))
		if rng.randf() < 0.85:
			_leaf(st, p + Vector3(rng.randf_range(-0.08, 0.08), 0, rng.randf_range(-0.08, 0.08)), rng.randf_range(0.1, 0.19), greens[rng.randi() % greens.size()])
		prev = p


func _strand(st: SurfaceTool, a: Vector3, b: Vector3, r: float, c: Color) -> void:
	var d := (b - a).normalized()
	var s1 := d.cross(Vector3.FORWARD).normalized() * r if absf(d.dot(Vector3.FORWARD)) < 0.9 else d.cross(Vector3.RIGHT).normalized() * r
	var s2 := d.cross(s1).normalized() * r
	st.set_color(c)
	for q in [[s1, s2], [s2, -s1], [-s1, -s2], [-s2, s1]]:
		var u: Vector3 = q[0]
		var v: Vector3 = q[1]
		st.add_vertex(a + u)
		st.add_vertex(b + u)
		st.add_vertex(b + v)
		st.add_vertex(a + u)
		st.add_vertex(b + v)
		st.add_vertex(a + v)


## A leaf: a small pointed diamond, turned at random.
func _leaf(st: SurfaceTool, p: Vector3, s: float, c: Color) -> void:
	var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-1.0, 1.0)) * Basis(Vector3.FORWARD, rng.randf_range(-0.6, 0.6))
	var tip := b * Vector3(0, -s * 1.1, 0)
	var l := b * Vector3(-s * 0.45, -s * 0.35, 0)
	var r := b * Vector3(s * 0.45, -s * 0.35, 0)
	st.set_color(c.lightened(rng.randf_range(0.0, 0.12)))
	st.add_vertex(p)
	st.add_vertex(p + l)
	st.add_vertex(p + tip)
	st.add_vertex(p)
	st.add_vertex(p + tip)
	st.add_vertex(p + r)


## The cursed passage: walls, roof and floor all black, no light but your
## own. Whispering all the way; voices out of the dark; a drill somewhere
## ahead that gets louder the nearer you are to the way out, which brings
## you up on the road by the boost pad past the graveyard.
func _passage() -> void:
	var g := _group("CursedPassage")
	var pc: Curve3D = passage.path.curve
	var pl: float = passage.len
	var black := _mat(Color(0.02, 0.02, 0.024), 1.0)
	var floor_mat := _mat(Color(0.09, 0.085, 0.08), 1.0)   # just enough for the headlights to show
	var hgt := 5.0
	for side: float in [-1.0, 1.0]:
		var pts: Array = []
		var d := 0.0
		while d <= pl:
			var f := _frame_on(pc, d)
			pts.append((f[0] as Vector3) + (f[2] as Vector3) * side * 4.8)
			d += 3.0
		for i in pts.size() - 1:
			var p: Vector3 = pts[i]
			var q: Vector3 = pts[i + 1]
			var flat := Vector3(q.x - p.x, 0, q.z - p.z)
			if flat.length() < 0.5:
				continue
			_solid_box("PassageWall%d_%d" % [int(side), i], Vector3(1.4, hgt + 3.0, flat.length() + 0.5), Transform3D(Basis.looking_at(flat.normalized(), Vector3.UP), Vector3((p.x + q.x) * 0.5, minf(p.y, q.y) - 2.0 + (hgt + 3.0) * 0.5, (p.z + q.z) * 0.5)), black, g)
	var d := 0.0
	while d < pl:
		var dn := minf(d + 4.0, pl)
		var f := _frame_on(pc, (d + dn) * 0.5)
		var b := Basis.looking_at(Vector3(f[1].x, 0, f[1].z).normalized(), Vector3.UP)
		_own(_mi("PassageRoof", _box(Vector3(11.0, 1.0, dn - d + 0.8)), black, Transform3D(b, (f[0] as Vector3) + Vector3(0, hgt + 0.5, 0))), g)
		_own(_mi("PassageFloor", _box(Vector3(9.2, 0.04, dn - d + 0.6)), floor_mat, Transform3D(b, (f[0] as Vector3) + Vector3(0, 0.03, 0))), g)
		d = dn
	# End walls (behind the start, past the way out).
	for spec in [[0.0, 1.0], [pl, -1.0]]:
		var f := _frame_on(pc, float(spec[0]))
		var b := Basis.looking_at(Vector3(f[1].x, 0, f[1].z).normalized(), Vector3.UP)
		_solid_box("PassageEnd", Vector3(11.0, hgt + 2.0, 1.0), Transform3D(b, (f[0] as Vector3) - (f[1] as Vector3) * float(spec[1]) * 3.0 + Vector3(0, hgt * 0.5, 0)), black, g)
	# Pitch dark the whole way (fog and sky too).
	var dz := Area3D.new()
	dz.name = "PitchDark"
	dz.set_script(load("res://scripts/dark_zone.gd"))
	dz.set("size", Vector3(140, 30, 330))
	dz.set("ambient", 0.04)
	dz.set("sun", 0.0)
	dz.set("black", true)
	dz.set("fade", 0.15)
	dz.position = Vector3(1010, 0, 20)
	_own(dz, g)
	# Whispering all along it; voices out of the dark; the drill ahead.
	d = 20.0
	var k := 0
	while d < pl - 20.0:
		var f := _frame_on(pc, d)
		_loop_at("Whispers%d" % k, "res://assets/sfx/whisper_loop.wav", (f[0] as Vector3) + (f[2] as Vector3) * (3.5 if k % 2 == 0 else -3.5) + Vector3(0, 2.5, 0), -6.0, 9.0, g)
		d += 45.0
		k += 1
	var cv := Area3D.new()
	cv.name = "Voices"
	cv.set_script(load("res://scripts/cursed_voices.gd"))
	cv.set("size", Vector3(140, 30, 330))
	cv.position = Vector3(1010, 0, 20)
	_own(cv, g)
	var ef := _frame_on(pc, pl - 2.0)
	_loop_at("Drill", "res://assets/sfx/drill_loop.wav", (ef[0] as Vector3) + Vector3(0, 2.0, 0), 2.0, 24.0, g)
	_audio_zone("PassageEcho", Vector3(1010, 0, 20), Vector3(140, 30, 330), ["echo"], g)
	# The way out: back on the road, just before the boost pad.
	var jd := _nd("return", -18.0)
	var jf := _frame(jd)
	var out := Transform3D(Basis.looking_at(jf[1], Vector3.UP), (jf[0] as Vector3) + Vector3(0, 0.6, 0))
	var pout := Area3D.new()
	pout.name = "OutOfThePassage"
	pout.set_script(load("res://scripts/portal.gd"))
	pout.set("size", Vector3(9.0, 5.0, 2.0))
	pout.set("exit", out)
	pout.transform = Transform3D(Basis.looking_at(ef[1], Vector3.UP), (ef[0] as Vector3) - (ef[1] as Vector3) * 1.0)
	_own(pout, g)
	# Where you come out: a crypt arch over the road.
	var stone := _fieldstone()
	var ab := Basis.looking_at(Vector3(jf[1].x, 0, jf[1].z).normalized(), Vector3.UP)
	var ap: Vector3 = jf[0]
	var hw := _width_at(jd) * 0.5
	for side: float in [-1.0, 1.0]:
		_solid_box("CryptPillar", Vector3(1.6, 6.5, 1.6), Transform3D(ab, ap + ab.x * side * (hw + 1.3) + Vector3(0, 3.0, 0)), stone, g)
	_solid_box("CryptLintel", Vector3(hw * 2.0 + 4.2, 1.4, 2.0), Transform3D(ab, ap + Vector3(0, 6.6, 0)), stone, g)
	_label("† † †", ap + Vector3(0, 7.8, 0) - ab.z * 1.05, -ab.z, 60, Color(0.6, 0.62, 0.6), g)


## Thick mud lying along the sides of the road: slow going, and stay in it
## too long and a hand comes up out of it.
func _mud() -> void:
	var g := _group("Mud")
	_mud_banks("MudBanksA", 4.0, _nd("marsh_in", -6.0), 16.0, g)
	_mud_banks("MudBanksB", _nd("grave_out", 4.0), road_len - 4.0, 16.0, g)
	var field := _mud_field("MudField", "hand", 7.0, g, [], 24.0)
	field.set("bog", false)   # (Oct 11: no bogging or hand; the fog drag stays)
	# Not the marsh: that has its own mud route, and falling in there just
	# puts you back on the boards.
	var ex: Array[Rect2] = [MARSH.grow(4.0)]
	field.set("exclude_areas", ex)
	# (Nov 27, Rauel: no special off-road effect here either; the fog stays
	# as scenery, off the road the drone fetches you like every other level.)
	field.set("air_drag", 0.0)
	var marsh := MARSH.grow(6.0)
	# (Oct 23, Rauel: the curtains looked like translucent sheets: banks of
	# soft puffs now.)
	var fog_ok := func(x: float, z: float) -> bool: return not marsh.has_point(Vector2(x, z)) and x < 900.0
	_fog_curtains(g, 6.0, 8.0, 5.0, Color(0.48, 0.5, 0.5), fog_ok, 1.0, true)
	_fog_banks(g, 6.0, 6.0, 4.0, Color(0.48, 0.5, 0.5), fog_ok)


## The tight turn after the DUDLEYTOWN sign: a low wall round the outside
## and chevrons, so you see it coming and don't sail off.
func _village_turn() -> void:
	var g := _group("VillageTurn")
	var d := _nd("village")
	var fa: Vector3 = _frame(d - 8.0)[1]
	var fb: Vector3 = _frame(d + 8.0)[1]
	var outside := -1.0 if fa.cross(fb).y < 0.0 else 1.0
	_safe_walls("TurnWall", d - 14.0, d + 22.0, outside, 1.1, _fieldstone(), g, 0.4, 1.0, 1.0)
	var f := _frame(d + 4.0)
	var fwd := Vector3((f[1] as Vector3).x, 0, (f[1] as Vector3).z).normalized()
	var p := _beside("village", 4.0, outside * (_width_at(d) * 0.5 + 2.0))
	var arrow := "◀ ◀ ◀" if outside > 0.0 else "▶ ▶ ▶"
	_own(_mi("ChevronBoard", _box(Vector3(5.0, 1.4, 0.15)), _mat(Color(0.12, 0.12, 0.1), 0.8), Transform3D(Basis.looking_at(-fwd, Vector3.UP), p + Vector3(0, 2.4, 0))), g)
	_label(arrow, p + Vector3(0, 2.4, 0) - fwd * 0.12, -fwd, 80, Color(0.95, 0.8, 0.3), g)
	for s: float in [-1.0, 1.0]:
		_own(_mi("ChevronPost", _box(Vector3(0.15, 2.4, 0.15)), _mat(Color(0.2, 0.18, 0.15)), Transform3D(Basis.IDENTITY, p + Vector3(0, 1.2, 0) + (f[2] as Vector3) * s * 2.0)), g)


func _dark(pos: Vector3, size: Vector3, basis: Basis, parent: Node) -> void:
	var zone := Area3D.new()
	zone.name = "Dark"
	zone.set_script(load("res://scripts/dark_zone.gd"))
	zone.set("size", size)
	zone.set("ambient", 0.04)
	zone.set("sun", 0.02)
	zone.transform = Transform3D(basis, pos + Vector3(0, 2.0, 0))
	_own(zone, parent)


func _graveyard() -> void:
	var g := _group("Graveyard")
	var stone := _fieldstone()
	var pale := _mat(Color(0.5, 0.5, 0.47), 0.9)
	# Leaning headstones in rough rows, low walls, an iron fence, monuments.
	var stones: Array = []
	var tries := 0
	while stones.size() < 260 and tries < 6000:
		tries += 1
		var x := rng.randf_range(250.0, 410.0)
		var z := rng.randf_range(-45.0, 25.0)
		if _road_clear(x, z) < 2.5:
			continue
		var gy := _ground_at(x, z)
		var lean := Basis(Vector3.RIGHT, rng.randf_range(-0.25, 0.25)) * Basis(Vector3.FORWARD, rng.randf_range(-0.2, 0.2))
		var s := rng.randf_range(0.8, 1.3)
		stones.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.3, 0.3)) * lean * Basis.from_scale(Vector3(s, s, s)), Vector3(x, gy + 0.55 * s, z)))
	_scatter("Headstones", _box(Vector3(0.9, 1.2, 0.22)), pale, stones, [], g)
	for i in 5:
		var md := _nd("graves", -60.0 + i * 30.0)
		var p := _beside("graves", -60.0 + i * 30.0, (1.0 if i % 2 == 0 else -1.0) * (_width_at(md) * 0.5 + 2.5))
		_solid_box("Monument%d" % i, Vector3(1.4, 3.5 + i * 0.4, 1.4), Transform3D(Basis.IDENTITY, p + Vector3(0, 1.75 + i * 0.2, 0)), stone, g)
	# The iron fence along the edge, rusted, bent.
	var bars: Array = []
	for x in range(250, 412, 2):
		for z in [-48.0, 28.0]:
			if _road_clear(float(x), z) > 3.0:
				bars.append(Transform3D(Basis(Vector3.FORWARD, rng.randf_range(-0.15, 0.15)), _on_ground(float(x), z, 0.9)))
	_scatter("Fence", _cyl(0.05, 1.8, -1.0, 4), _mat(Color(0.12, 0.1, 0.09), 0.5, 0.6), bars, [], g)
	# The dog again, on the far side, in plain view as you come.
	var dp := _beside("grave_out", 6.0, 10.0)
	_dog("BlackDog2", dp, (_frame(_nd("grave_out", -30.0))[0] as Vector3) - dp, g)


func _strange() -> void:
	var g := _group("Lights")
	# Lights above the trees. They drift. Nobody says what they are.
	var glow := _mat(Color(0.75, 0.9, 0.85), 0.2, 0.0, 4.0)
	for i in 3:
		var pivot := Node3D.new()
		pivot.name = "Drift%d" % i
		pivot.position = [Vector3(60, 34, -60), Vector3(330, 38, 80), Vector3(-120, 36, -60)][i]
		pivot.set_script(load("res://scripts/spinner.gd"))
		pivot.set("axis", Vector3.UP)
		pivot.set("speed", [0.012, -0.009, 0.015][i])
		var orb := Node3D.new()
		orb.position = Vector3([80.0, 60.0, 90.0][i], 0, 0)
		orb.add_child(_mi("Orb", _sphere(0.9, 8), glow))
		var l := OmniLight3D.new()
		l.light_color = Color(0.7, 0.9, 0.85)
		l.light_energy = 1.5
		l.omni_range = 28.0
		orb.add_child(l)
		pivot.add_child(orb)
		_own(pivot, g)


func _plane(size: Vector2) -> PlaneMesh:
	var q := PlaneMesh.new()
	q.size = size
	return q


# ---------------------------------------------------------------- concept
func _concept() -> void:
	var g := _group("Concept")
	var cp: RefCounted = CP.new()
	_moss_on_walls(cp)
	_boardwalk_lanterns(cp, g)
	_manor_dress(cp, g)
	_dead_trees(cp)
	_mushrooms(cp)
	_culvert(cp, g)
	cp.flush(g, _root)
	_stk_dressing()


## Moss along the tops of every stone wall, ruin and foundation.
func _moss_on_walls(cp: RefCounted) -> void:
	var moss := _mat(Color(0.24, 0.32, 0.12), 0.95)
	var stack: Array = [_root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		for c in n.get_children():
			stack.append(c)
		var sb := n as StaticBody3D
		if sb == null or sb.get_child_count() < 2:
			continue
		var mi := sb.get_child(1) as MeshInstance3D
		if mi == null or mi.material_override != _fieldstone() or not (mi.mesh is BoxMesh):
			continue
		var sz := (mi.mesh as BoxMesh).size
		if sz.y > 16.0:
			continue
		var xf := sb.global_transform if sb.is_inside_tree() else sb.transform
		# (Groups sit at the origin: the body's own transform is enough.)
		cp.part(CP.box(Vector3(sz.x + 0.1, 0.22, sz.z + 0.1)), moss, Transform3D(xf.basis, xf.origin + xf.basis.y * (sz.y * 0.5 + 0.06)))
		if rng.randf() < 0.15:
			cp.part(CP.box(Vector3(sz.x + 0.06, sz.y * 0.35, minf(sz.z, 1.2))), moss, Transform3D(xf.basis, xf.origin + xf.basis.y * (sz.y * 0.25) + xf.basis.z * rng.randf_range(-0.3, 0.3) * sz.z + xf.basis.x * 0.02))


## Lanterns on posts along the boardwalk, alternating sides.
func _boardwalk_lanterns(cp: RefCounted, g: Node) -> void:
	var post := _mat(Color(0.22, 0.17, 0.12), 0.9)
	var glow := _mat(Color(1.0, 0.72, 0.38), 0.4, 0.0, 3.5)
	var iron := _mat(Color(0.08, 0.08, 0.08), 0.5, 0.6)
	var d := _nd("boardwalk", 8.0)
	var k := 0
	var lights := 0
	while d < _nd("manor_in", -10.0):
		var f := _frame(d)
		var s := 1.0 if k % 2 == 0 else -1.0
		var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * s * (_width_at(d) * 0.5 + 0.5)
		if _road_clear(p.x, p.z) > 0.3:
			var gy := minf(_ground_at(p.x, p.z), p.y - 0.4)
			var ph := p.y + 2.6 - gy
			cp.part(CP.box(Vector3(0.28, ph, 0.28)), post, Transform3D(Basis.IDENTITY, Vector3(p.x, gy + ph * 0.5, p.z)))
			cp.part(CP.box(Vector3(0.42, 0.55, 0.42)), glow, Transform3D(Basis.IDENTITY, Vector3(p.x, p.y + 2.95, p.z)))
			cp.part(CP.cyl(0.36, 0.3, 0.05, 4), iron, Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3(p.x, p.y + 3.38, p.z)))
			if lights < 12 and k % 2 == 0:
				_light("BoardwalkLamp%d" % lights, Vector3(p.x, p.y + 2.95, p.z), Color(1.0, 0.68, 0.36), 1.3, 11.0, g)
				lights += 1
		d += 16.0
		k += 1


## The manor: chimneys at the corners, gable ends with bare rafters on the
## shell, ivy, windows glowing where someone (something) left a lamp.
func _manor_dress(cp: RefCounted, g: Node) -> void:
	var stone := _fieldstone()
	var wood := _wood_mat(Color(0.24, 0.17, 0.11))
	var ivy := _mat(Color(0.2, 0.34, 0.12), 0.95)
	var warm := _mat(Color(1.0, 0.66, 0.32), 0.4, 0.0, 2.6)
	var dark := _mat(Color(0.05, 0.05, 0.05), 0.9)
	var m := MANOR
	var corners := [Vector2(m.position.x + 3.0, m.position.y + 3.0), Vector2(m.end.x - 3.0, m.position.y + 3.0), Vector2(m.end.x - 3.0, m.end.y - 3.0), Vector2(m.position.x + 3.0, m.end.y - 3.0)]
	for c: Vector2 in corners:
		if _road_clear(c.x, c.y) < 4.0:
			continue
		var gy := _ground_at(c.x, c.y)
		cp.part(CP.box(Vector3(3.2, 18.0, 3.2)), stone, Transform3D(Basis.IDENTITY, Vector3(c.x, gy + 9.0, c.y)))
		for k in 2:
			cp.part(CP.cyl(0.55, 1.6, 0.5, 8), _mat(Color(0.45, 0.25, 0.18), 0.9), Transform3D(Basis.IDENTITY, Vector3(c.x - 0.7 + k * 1.4, gy + 18.8, c.y)))
	# Gables with rafters along the back (north) wall of the shell.
	var z := m.end.y
	var x := m.position.x + 10.0
	while x < m.end.x - 8.0:
		if _road_clear(x, z) > 5.0:
			var gy := _ground_at(x, z)
			var tri := PrismMesh.new()
			tri.size = Vector3(10.0, 6.0, 1.4)
			cp.part(tri, stone, Transform3D(Basis.IDENTITY, Vector3(x, gy + 14.0, z)))
			cp.part(CP.box(Vector3(10.0, 11.0, 1.4)), stone, Transform3D(Basis.IDENTITY, Vector3(x, gy + 5.5, z)))
			for r in 4:
				var rx := x - 4.0 + r * 2.7
				var top := Vector3(x, gy + 16.5, z - 4.0)
				cp.beam(Vector3(rx, gy + 11.0, z - 0.4), top + Vector3(rx - x, 0, 0) * 0.3, 0.16, wood, 4)
			# Two windows, one lit.
			for wx: float in [-2.5, 2.5]:
				cp.part(CP.box(Vector3(1.4, 2.2, 0.08)), warm if wx < 0.0 else dark, Transform3D(Basis.IDENTITY, Vector3(x + wx, gy + 7.0, z - 0.75)))
				cp.part(CP.box(Vector3(1.4, 2.2, 0.08)), dark if wx < 0.0 else warm, Transform3D(Basis.IDENTITY, Vector3(x + wx, gy + 7.0, z + 0.75)))
			# Ivy down one side.
			cp.part(CP.box(Vector3(rng.randf_range(1.2, 2.2), rng.randf_range(4.0, 8.0), 1.6)), ivy, Transform3D(Basis.IDENTITY, Vector3(x + rng.randf_range(-3.0, 3.0), gy + 4.0, z)))
		x += 14.0
	_light("ManorWindowGlow", Vector3(m.get_center().x, 6.0, m.end.y - 4.0), Color(1.0, 0.62, 0.3), 1.4, 18.0, g)


## Bare dead trees round the marsh and the village.
func _dead_trees(cp: RefCounted) -> void:
	var bark := _mat(Color(0.25, 0.21, 0.17), 0.95)
	var n := 0
	for _tries in 2000:
		if n >= 45:
			break
		var x := rng.randf_range(MARSH.position.x - 40.0, MARSH.end.x + 60.0)
		var z := rng.randf_range(-40.0, MARSH.end.y + 40.0)
		if _road_clear(x, z) < 4.0 or _rect_dist(x, z, MANOR) < 4.0:
			continue
		var gy := _ground_at(x, z)
		var h := rng.randf_range(7.0, 13.0)
		var base := Vector3(x, gy - 0.3, z)
		var top := base + Vector3(rng.randf_range(-0.6, 0.6), h, rng.randf_range(-0.6, 0.6))
		cp.beam(base, top, h * 0.035, bark, 6)
		for b in 5:
			var t := rng.randf_range(0.45, 0.9)
			var p0 := base.lerp(top, t)
			var a := rng.randf() * TAU
			var l := h * rng.randf_range(0.2, 0.4)
			var p1 := p0 + Vector3(cos(a) * l, l * rng.randf_range(0.3, 0.8), sin(a) * l)
			cp.beam(p0, p1, h * 0.012, bark, 4)
			var p2 := p1 + Vector3(cos(a + 0.6) * l * 0.4, l * 0.35, sin(a + 0.6) * l * 0.4)
			cp.beam(p1, p2, h * 0.007, bark, 4)
		n += 1


## Clusters of mushrooms by the road.
func _mushrooms(cp: RefCounted) -> void:
	var stem := _mat(Color(0.9, 0.86, 0.78), 0.8)
	var caps := [_mat(Color(0.75, 0.18, 0.12), 0.6), _mat(Color(0.55, 0.38, 0.22), 0.7), _mat(Color(0.85, 0.7, 0.45), 0.7)]
	var d := 10.0
	var k := 0
	while d < road_len - 10.0:
		if rng.randf() < 0.35:
			var f := _frame(d)
			var s := 1.0 if rng.randf() < 0.5 else -1.0
			var c: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * s * (_width_at(d) * 0.5 + rng.randf_range(1.5, 4.0))
			if _road_clear(c.x, c.z) > 1.0:
				for j in rng.randi_range(2, 5):
					var q := c + Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(-0.6, 0.6))
					var gy := _ground_at(q.x, q.z)
					var hh := rng.randf_range(0.2, 0.5)
					cp.part(CP.cyl(0.05, hh, 0.04, 6), stem, Transform3D(Basis.IDENTITY, Vector3(q.x, gy + hh * 0.5, q.z)))
					var r := rng.randf_range(0.12, 0.26)
					var cap := SphereMesh.new()
					cap.radius = r
					cap.height = r
					cap.is_hemisphere = true
					cap.radial_segments = 8
					cap.rings = 3
					cp.part(cap, caps[k % caps.size()], Transform3D(Basis.IDENTITY, Vector3(q.x, gy + hh, q.z)))
			k += 1
		d += 9.0


## A stone culvert under the bank by the marsh, a lamp glowing inside.
func _culvert(cp: RefCounted, g: Node) -> void:
	var stone := _fieldstone()
	var dark := _mat(Color(0.03, 0.03, 0.03), 0.9)
	var glow := _mat(Color(1.0, 0.65, 0.3), 0.4, 0.0, 3.0)
	for _tries in 300:
		var x := rng.randf_range(MARSH.position.x - 6.0, MARSH.position.x + 10.0)
		var z := rng.randf_range(MARSH.position.y + 20.0, MARSH.end.y - 20.0)
		if _road_clear(x, z) < 6.0:
			continue
		var gy := _ground_at(x, z)
		var b := Basis(Vector3.UP, PI * 0.5)
		var p := Vector3(x, gy, z)
		cp.part(CP.box(Vector3(9.0, 4.5, 2.0)), stone, Transform3D(b, p + Vector3(0, 1.5, 0)))
		cp.part(CP.box(Vector3(2.6, 2.2, 0.1)), dark, Transform3D(b, p + b * Vector3(0, 1.0, 1.02)))
		cp.part(CP.cyl(1.3, 0.1, 1.3, 12), dark, Transform3D(b * Basis(Vector3.RIGHT, PI * 0.5), p + b * Vector3(0, 2.1, 1.02)))
		cp.part(CP.box(Vector3(0.4, 0.5, 0.1)), glow, Transform3D(b, p + b * Vector3(0, 1.2, 1.05)))
		for k in 5:
			cp.part(CP.box(Vector3(0.08, 2.4, 0.08)), _mat(Color(0.12, 0.1, 0.08), 0.6, 0.5), Transform3D(b, p + b * Vector3(-1.0 + k * 0.5, 1.2, 1.1)))
		_light("CulvertGlow", p + b * Vector3(0, 1.4, 2.0), Color(1.0, 0.6, 0.3), 1.2, 9.0, g)
		return


## (Dec 8, Rauel's SuperTuxKart pass) Pine branches over the forest road, the
## falling leaves, and the phone swap for the photo textures.
const LEAF_ZONES := [Rect2(-300, -50, 285, 70), Rect2(-300, -135, 545, 80), Rect2(240, -45, 200, 75)]

func _stk_dressing() -> void:
	var g := _group("StkDressing")
	_pine_cards(g)
	var leaves := Node3D.new()
	leaves.name = "LeafFall"
	leaves.set_script(load("res://scripts/leaf_fall.gd"))
	var zs: Array[Rect2] = []
	for z: Rect2 in LEAF_ZONES:
		zs.append(z)
	leaves.set("zones", zs)
	leaves.set("sprites", load("res://assets/textures/stk/leaf_sprites.png"))
	_own(leaves, _root)
	var ph := Node.new()
	ph.name = "PhoneTextures"
	ph.set_script(load("res://scripts/phone_half_textures.gd"))
	_own(ph, _root)


## Low pine branches hanging over the forest road, a crossed pair of cards
## each (tree_1.png, CC0). Sparse: one every ~30 m on alternating sides.
func _pine_cards(parent: Node) -> void:
	var mesh := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for ang: float in [0.0, PI * 0.5]:
		var ax := Vector3(cos(ang), 0, sin(ang)) * 1.4
		var up := Vector3(0, 0.0, 0)
		var a := -ax
		var b := ax
		var h := Vector3(0, 2.2, 0)
		var quad := [[a, Vector2(0, 1)], [b, Vector2(1, 1)], [b + h, Vector2(1, 0)], [a + h, Vector2(0, 0)]]
		for i: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(Vector3.UP)
			st.set_uv(quad[i][1])
			st.add_vertex(quad[i][0] + up)
	st.generate_tangents()
	mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/stk/tree_1.png")
	m.albedo_color = Color(0.62, 0.7, 0.58)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	var prng := RandomNumberGenerator.new()   # (its own, so nothing else on the track moves)
	prng.seed = 81208
	var xf: Array = []
	var side := 1.0
	for spec in [["start", -60.0, 130.0], ["return", -10.0, 100.0], ["return_w", -60.0, 120.0]]:
		var d0 := _nd(spec[0], spec[1])
		var d1 := d0 + float(spec[2])
		var d := d0
		while d < d1:
			var half := _width_at(d) * 0.5
			var t := _xform_on(d, side * (half + 1.2), 0.0)
			var gy: float = t.origin.y
			var pos := t.origin + Vector3(0, 4.2 + prng.randf_range(0.0, 1.4), 0)
			# Reach out over the road a little.
			pos += t.basis.x.normalized() * (-side * prng.randf_range(0.6, 1.8))
			var bas := Basis(Vector3.UP, prng.randf() * TAU).scaled(Vector3.ONE * prng.randf_range(0.9, 1.5))
			xf.append(Transform3D(bas, pos))
			side = -side
			d += prng.randf_range(24.0, 36.0)
	if xf.is_empty():
		return
	var mm: MultiMeshInstance3D = load("res://scripts/scatter_mesh.gd").make("PineCards", mesh, xf, [])
	mm.material_override = m
	mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(mm, parent)
