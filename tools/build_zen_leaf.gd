extends "res://tools/concept_kit.gd"
## Track: Zen Leaf Shop (Meriden, CT), from the Connecticut track bible
## part 3. A clean, modern retail store that turns into an organic dream:
## the parking lot → the tiny waiting room → the bright retail floor (where
## the decorative leaves keep getting bigger) → the giant leaf platforms
## (springy, launching off the tips; fall off and you carry on along the
## floor beneath) → the glowing leaf cave → the product room, which ripples
## and drifts (the walls only look like they move) → an aggressively normal
## back hallway → out the service door and round the lot to the line.
## Dressed from Rauel's concept (Oct 9): a warm, sunlit greenhouse shop.
## Wooden shelving lit from behind with jars of buds, tall windows onto the
## trees, wicker pendants, potted plants and ivy, giant veined leaves on
## wooden pedestals over pools and waterfalls, post-and-rail fences and
## little green lanterns, the cave a glowing tunnel under a curled leaf.
## Run: godot --headless --path . --script res://tools/build_zen_leaf.gd
## Then (Nov 1, performance): godot --headless --path . -s res://tools/merge_small_scatters.gd -- res://scenes/tracks/zen_leaf.tscn
##   (bakes the thousands of one-off dressing pieces into a few hundred meshes)

const Y := 0.4
const GY := 0.2
const STORE := [Vector3(7.5, 13.2, -180), Vector3(335, 26, 400)]   # x -160..175, z -380..20
const RETAIL := Rect2(0, -80, 134, 100)       # x 0..134, z -80..20 (less the waiting room)
const WAIT := Rect2(88, 0, 24, 20)
const HALL := Rect2(-160, -310, 240, 230)     # the leaf hall: x -160..80, z -310..-80
const PRODUCT := Rect2(85, -380, 90, 150)     # x 85..175, z -380..-230
const CORRIDOR := Rect2(134, -230, 26, 250)   # the back hallway: x 134..160
const RETAIL_CEIL := 17.0
## Glass strips in the roof over the leaf hall: the sun comes in.
const SKYLIGHTS := [Rect2(-150, -126, 220, 16), Rect2(-150, -181, 220, 16), Rect2(-150, -236, 220, 16), Rect2(-150, -291, 220, 16)]
var arc_targets := {}


func _configure() -> void:
	OUT = "res://scenes/tracks/zen_leaf.tscn"
	TRACK_ID = "zen_leaf"
	TRACK_NAME = "Inda-Zone Shop"
	MUSIC = "zenleaf"
	KILL_HEIGHT = -8.0
	GRID_X0 = -300.0
	GRID_Z0 = -500.0
	GRID_X1 = 320.0
	GRID_Z1 = 300.0
	TERRAIN_SURFACE = "concrete"
	TERRAIN_PARAMS = {"volcano": Vector2(9999, 9999), "lake": Vector3(9999, 9999, 1),
		"gravel_zone": Vector4(-175, -395, 190, 165), "gravel": Color(0.36, 0.36, 0.37)}
	SKY = {"top": Color(0.3, 0.52, 0.86), "horizon": Color(0.8, 0.86, 0.92), "ground": Color(0.3, 0.32, 0.28), "saturation": 1.0}
	SUN = {"color": Color(1.0, 0.94, 0.82), "energy": 1.1, "rot": Vector3(-38, 160, 0)}
	LOOK = {"sky": "rural_asphalt_road", "warmth": 0.6, "haze": 0.0006, "nature": true, "asphalt": Color(0.72, 0.72, 0.74), "asphalt_gain": 4.0}
	AMBIENT = 0.8
	FOG = {"color": Color(0.8, 0.85, 0.9), "density": 0.0008}
	CHECKPOINTS = ["start", "doors", "retail", "rear_door", "leaf1", "leaf2", "leaf3", "cave", "product", "hallway", "lot_back"]
	PADS = [["start", 12.0, 0.0], ["hallway", 0.0, 0.0], ["lot_back", 0.0, 0.0]]
	ITEM_ROWS = [[0, 1, 0.5], [2, 3, 0.4], [7, 8, 0.5], [9, 10, 0.5]]
	AMBIENCE_SPOTS = [["Lot", Vector3(20, 0, 90)]]
	WIND_DB = -26.0
	ROAD_SIDE_COLOR = Color(0.5, 0.5, 0.48)


func _arc(from_name: String, from: Vector3, to: Vector3, t: float, w: float, steps := 8) -> void:
	arc_targets[from_name] = [to, t]
	var g := Vector3.DOWN * 30.0
	var s := from + Vector3.UP * 0.6
	var v := (to - s - 0.5 * g * t * t) / t
	for i in range(1, steps):
		var tt := t * float(i) / steps
		var q := s + v * tt + 0.5 * g * tt * tt
		if i == steps - 1:
			q.y = to.y + 0.3
		_pt(q.x, q.y, q.z, w, 29, "", 1, 0, 0)


# ---------------------------------------------------------------- route
func _route() -> void:
	# Sector 1: the parking lot, heading east along the front of the store.
	_pt(-75, Y, 70, 16, 0, "grid")
	_pt(-40, Y, 70, 16, 0, "start")
	_pt(20, Y, 70, 16, 0, "")
	_pt(62, Y, 64, 15, 0, "")
	_pt(90, Y, 46, 13, 0, "")
	_pt(100, Y, 24, 10, 0, "doors")
	# Sector 2: the waiting room. Tiny.
	_pt(100, Y, 10, 9, 10, "waiting")
	_pt(100, Y, -2, 9, 10, "door2")
	# Sector 3: the retail floor: polished concrete, a broad slalom.
	_pt(98, Y, -14, 13, 0, "")
	_pt(80, Y, -34, 14, 0, "retail")
	_pt(56, Y, -26, 14, 0, "")
	_pt(36, Y, -44, 14, 0, "")
	_pt(23, Y, -66, 13, 0, "")
	_pt(20, Y, -82, 12, 0, "rear_door")
	# Sector 4: the giant leaves. A leaf leaning on the floor is the ramp up.
	# (Oct 11, Rauel: the leaves and the cave 2 m wider.)
	_pt(15, Y, -98, 14, 29, "", 0, 0, 0)
	_pt(6, 2.4, -116, 14, 29, "", 0, 0, 0)
	_pt(-2, 5.0, -134, 15, 29, "", 0, 0, 0)
	_pt(-13, 6.0, -152, 16, 29, "leaf1", 0, 0, 0)
	_pt(-29, 6.5, -167, 15, 29, "", 0, 0, 0)
	_pt(-44, 7.0, -176, 13, 29, "launch_a", 1, 0, 0)
	_arc("launch_a", Vector3(-44, 7.0, -176), Vector3(-82, 9.0, -197), 1.5, 14.0)
	_pt(-82, 9.0, -197, 17, 29, "land_a", 0, 0, 0)
	_pt(-99, 9.0, -214, 16, 29, "leaf2", 0, 0, 0)
	_pt(-109, 9.5, -232, 14, 29, "", 0, 0, 0)
	_pt(-112, 10.0, -247, 13, 29, "launch_b", 1, 0, 0)
	_arc("launch_b", Vector3(-112, 10.0, -247), Vector3(-103, 8.0, -287), 1.5, 14.0)
	_pt(-103, 8.0, -287, 17, 29, "leaf3", 0, 0, 0)
	_pt(-90, 7.0, -300, 16, 29, "", 0, 0, 0)
	_pt(-70, 4.2, -310, 15, 29, "", 0, 0, 0)
	_pt(-50, 1.6, -317, 14, 29, "", 0, 0, 0)
	# Sector 5: the glowing leaf cave.
	_pt(-32, Y, -322, 14, 29, "cave_in", 0, 1, 3)
	_pt(-8, Y, -342, 13, 29, "", 0, 1, 3)
	_pt(20, Y, -332, 13, 29, "cave", 0, 1, 3)
	_pt(48, Y, -350, 13, 29, "", 0, 1, 3)
	_pt(74, Y, -337, 13, 29, "", 0, 1, 3)
	# Sector 6: the product room. It ripples. The road doesn't.
	_pt(96, Y, -318, 12, 0, "product_in")
	_pt(116, Y, -292, 12, 0, "product")
	_pt(117, Y, -264, 12, 0, "")
	_pt(129, Y, -245, 11, 0, "")
	# Sector 7: the back hallway. Fluorescent. Normal. Very normal.
	_pt(147, Y, -224, 11, 13, "hall_in")
	_pt(148, Y, -190, 11, 13, "")
	_pt(148, Y, -110, 11, 13, "hallway")
	_pt(148, Y, -30, 11, 13, "")
	_pt(148, Y, 8, 10, 13, "")
	# Sector 8: out the service door, round the lot to the line.
	_pt(148, Y, 30, 12, 0, "service")
	_pt(145, Y, 70, 14, 0, "")
	_pt(128, Y, 108, 15, 0, "")
	_pt(90, Y, 123, 16, 0, "")
	_pt(20, Y, 125, 16, 0, "lot_back")
	_pt(-50, Y, 122, 16, 0, "")
	_pt(-90, Y, 114, 16, 0, "")
	_pt(-108, Y, 96, 16, 0, "")
	_pt(-101, Y, 78, 16, 0, "")
	_close()


func _base_height(x: float, z: float) -> float:
	return GY + _noise(x, z) * 1.5 * smoothstep(20.0, 80.0, _rect_dist(x, z, Rect2(-175, -395, 365, 560)))


func _ground_post(x: float, z: float, h: float, _dmin: float, _nearest: Dictionary) -> float:
	if _rect_dist(x, z, Rect2(-175, -395, 365, 560)) < 10.0:
		return minf(h, GY)
	return h


func _edge_y(_x: float, _z: float) -> float:
	return GY


func _rect_dist(x: float, z: float, r: Rect2) -> float:
	var dx := maxf(r.position.x - x, x - r.end.x)
	var dz := maxf(r.position.y - z, z - r.end.y)
	if dx <= 0.0 and dz <= 0.0:
		return maxf(dx, dz)
	return Vector2(maxf(dx, 0.0), maxf(dz, 0.0)).length()


# ---------------------------------------------------------------- features
func _features() -> void:
	_concept_mats()
	_store()
	_lot()
	_waiting_room()
	_retail()
	_leaf_hall()
	_cave()
	_product_room()
	_back_hallway()
	_launchers()
	_trees(110, GRID_X0, GRID_Z0, GRID_X1, GRID_Z1, func(x, z, _gy): return _rect_dist(x, z, Rect2(-175, -395, 365, 560)) > 6.0 and _road_clear(x, z) > 8.0, _root, Color(0.2, 0.42, 0.16), Color(0.3, 0.5, 0.2), 8.0)
	_concept()


## A wall from a to b (x, z) that leaves a doorway wherever a road crosses.
func _wall(node_name: String, a: Vector2, b: Vector2, h: float, mat: Material, parent: Node, thick := 1.0, y0 := GY) -> void:
	var length := a.distance_to(b)
	var n := maxi(1, ceili(length / 1.0))
	var dir := (b - a) / length
	var run_start := -1
	for i in n + 1:
		var open := true
		if i < n:
			var m := a + dir * (float(i) + 0.5) * (length / n)
			open = _road_clear(m.x, m.y) < 0.6
		if not open and run_start < 0:
			run_start = i
		elif open and run_start >= 0:
			var p0 := a + dir * float(run_start) * (length / n)
			var p1 := a + dir * float(i) * (length / n)
			var mid := (p0 + p1) * 0.5
			var l := p0.distance_to(p1)
			_solid_box(node_name, Vector3(thick, h, l), Transform3D(Basis.looking_at(Vector3(dir.x, 0, dir.y), Vector3.UP), Vector3(mid.x, y0 + h * 0.5, mid.y)), mat, parent)
			run_start = -1


func _two_sided(color: Color, rough := 0.7, emit := 0.0) -> StandardMaterial3D:
	var m := _mat(color, rough, 0.0, emit)
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## A big flat leaf shape (serrated, pointed) lying in the plane given by
## centre / along / across, for scenery.
func _leaf_mesh(length: float, width: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 14
	var prev_l := Vector3.ZERO
	var prev_r := Vector3.ZERO
	var prev_c := Vector3(0, 0, -length * 0.5)
	for i in range(1, steps + 1):
		var t := float(i) / steps
		var z := -length * 0.5 + length * t
		var hw := width * 0.5 * pow(sin(PI * t), 0.7) * (0.85 + 0.15 * float(i % 2))
		var c := Vector3(0, sin(PI * t) * 0.15 * width, z)
		var l := Vector3(-hw, c.y + hw * 0.25, z - hw * 0.15)
		var r := Vector3(hw, c.y + hw * 0.25, z - hw * 0.15)
		var t0 := float(i - 1) / steps
		var uc0 := Vector2(0.5, t0)
		var uc := Vector2(0.5, t)
		if i > 1:
			_uv(st, prev_c, uc0); _uv(st, prev_l, Vector2(0, t0)); _uv(st, c, uc)
			_uv(st, prev_l, Vector2(0, t0)); _uv(st, l, Vector2(0, t)); _uv(st, c, uc)
			_uv(st, prev_c, uc0); _uv(st, c, uc); _uv(st, prev_r, Vector2(1, t0))
			_uv(st, prev_r, Vector2(1, t0)); _uv(st, c, uc); _uv(st, r, Vector2(1, t))
		else:
			_uv(st, prev_c, uc0); _uv(st, l, Vector2(0, t)); _uv(st, c, uc)
			_uv(st, prev_c, uc0); _uv(st, c, uc); _uv(st, r, Vector2(1, t))
		prev_l = l
		prev_r = r
		prev_c = c
	st.generate_normals()
	return st.commit()


func _uv(st: SurfaceTool, v: Vector3, uv: Vector2) -> void:
	st.set_uv(uv)
	st.add_vertex(v)


## The leaf you drive on: a blade under the road between d0 and d1, wider
## than the road, its edges curling up, narrowing to a tip.
func _leaf_blade(node_name: String, d0: float, d1: float, maxw: float, parent: Node, flex: Node3D = null) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows: Array = []
	var d := d0 - 6.0
	var end := d1 + 8.0
	while d <= end + 0.01:
		var t := clampf((d - d0 + 6.0) / (end - d0 + 6.0), 0.0, 1.0)
		var f := _frame(clampf(d, d0, d1))
		var o: Vector3 = f[0]
		if d < d0:
			o -= (f[1] as Vector3) * (d0 - d)
		elif d > d1:
			o += (f[1] as Vector3) * (d - d1)
		var rw := _width_at(clampf(d, d0, d1)) * 0.5
		var hw := lerpf(0.3, maxw * 0.5, pow(sin(PI * t), 0.55))
		hw = maxf(hw, minf(rw + 0.6, hw + 6.0)) if t > 0.06 and t < 0.94 else hw
		var row: Array = []
		for k in 7:
			var u := -1.0 + 2.0 * k / 6.0
			var off := u * hw
			var lift := pow(absf(u), 4.0) * 1.6 * sin(PI * t) + 0.0
			if absf(off) < rw:
				lift = 0.0
			row.append([o + (f[2] as Vector3) * off + Vector3(0, -0.35 + lift, 0), Vector2((u + 1.0) * 0.5, t)])
		rows.append(row)
		d += 1.5
	for i in rows.size() - 1:
		for k in 6:
			var a: Array = rows[i][k]
			var b: Array = rows[i][k + 1]
			var c: Array = rows[i + 1][k]
			var e: Array = rows[i + 1][k + 1]
			_uv(st, a[0], a[1]); _uv(st, c[0], c[1]); _uv(st, b[0], b[1])
			_uv(st, b[0], b[1]); _uv(st, c[0], c[1]); _uv(st, e[0], e[1])
	st.generate_normals()
	var bm := _leaf_m.duplicate() as ShaderMaterial
	bm.set_shader_parameter("veins", 7.0)
	var mi := _mi(node_name, st.commit(), bm)
	if flex:
		flex.add_child(mi)
	else:
		_own(mi, parent)


## (Nov 5, Rauel: the lot's box cars become the traffic cars, TrafficLook,
## like the other tracks' parking lots; drawn together by _parked_cars.)
func _parked(pos: Vector3, yaw: float, i: int, into: Array) -> void:
	var c: Color = FUN[i % FUN.size()].darkened(rng.randf_range(0.1, 0.4))
	into.append([Transform3D(Basis(Vector3.UP, yaw), pos), c, TrafficLook.CARS[i % TrafficLook.CARS.size()], 4.4])


# ---- the building
func _store() -> void:
	var g := _group("Store")
	var shell := _mat(Color(0.24, 0.24, 0.25), 0.75)
	_hull("Shell", STORE, shell, g, SKYLIGHTS, 7.5, false)
	var c: Vector3 = STORE[0]
	var s: Vector3 = STORE[1]
	var front := c.z + s.z * 0.5      # z = 20
	# The front: tinted glass, a restrained green band, the name.
	var glass := ShaderMaterial.new()
	glass.shader = load("res://shaders/shop_window.gdshader")
	glass.set_shader_parameter("frame_col", Color(0.45, 0.3, 0.18))
	for i in 8:
		var x := 50.0 + i * 12.0
		if absf(x - 100.0) < 7.0 or absf(x - 148.0) < 7.0:
			continue
		var on_road := false
		for t in 6:
			if _road_clear(x - 5.0 + t * 2.0, front + 0.55) < 0.8:
				on_road = true
		if on_road:
			continue   # (the road through the doors is wider than the gap)
		var q := QuadMesh.new()
		q.size = Vector2(10.0, 6.0)
		_own(_mi("Window", q, glass, Transform3D(Basis.IDENTITY, Vector3(x, GY + 4.0, front + 0.55))), g)
	_own(_mi("Band", _box(Vector3(130.0, 1.4, 0.3)), _mat(Color(0.25, 0.6, 0.35), 0.5, 0.0, 0.3), Transform3D(Basis.IDENTITY, Vector3(100, GY + 9.0, front + 0.6))), g)
	_label("INDA-ZONE", Vector3(100, GY + 13.0, front + 0.7), Vector3(0, 0, 1), 360, Color(0.9, 1.0, 0.9), g)
	_label("MERIDEN", Vector3(100, GY + 10.6, front + 0.7), Vector3(0, 0, 1), 90, Color(0.75, 0.9, 0.78), g)
	_label("STAFF ONLY", Vector3(148, GY + 8.6, front + 0.7), Vector3(0, 0, 1), 60, Color(0.9, 0.9, 0.9), g)
	# Inside: the partitions between the rooms.
	var white := _mat(Color(0.94, 0.94, 0.92), 0.7)
	var green_wall := _mat(Color(0.75, 0.82, 0.74), 0.7)
	_wall("RetailWest", Vector2(0, -80), Vector2(0, 20), 25.5, white, g)
	_wall("RetailBack", Vector2(0, -80), Vector2(134, -80), 25.5, green_wall, g)
	_wall("HallwayWest", Vector2(134, -230), Vector2(134, 20), 25.5, white, g)
	_wall("HallwayEast", Vector2(160, -230), Vector2(160, 20), 25.5, white, g)
	_wall("HallEast", Vector2(80, -310), Vector2(80, -80), 25.5, white, g)
	_wall("ProductNorth", Vector2(80, -230), Vector2(175, -230), 25.5, white, g)
	_wall("ProductWest", Vector2(85, -380), Vector2(85, -230), 25.5, white, g)
	_wall("HallSouth", Vector2(-160, -310), Vector2(85, -310), 25.5, _mat(Color(0.1, 0.22, 0.1), 0.8), g)
	# A dropped ceiling over the ordinary rooms (retail, waiting, hallway).
	var tiles := _mat(Color(0.92, 0.92, 0.9), 0.9)
	_own(_mi("RetailCeiling", _box(Vector3(134, 0.4, 100)), _wood_m, Transform3D(Basis.IDENTITY, Vector3(67, RETAIL_CEIL, -30))), g)
	_own(_mi("HallwayCeiling", _box(Vector3(26, 0.4, 250)), tiles, Transform3D(Basis.IDENTITY, Vector3(147, 7.0, -105))), g)


# ---- Sector 1 and 8: the lot
func _lot() -> void:
	var g := _group("Lot")
	var paint := _mat(Color(0.92, 0.92, 0.88), 0.8)
	var blue := _mat(Color(0.15, 0.35, 0.8), 0.7)
	var island := _mat(Color(0.3, 0.5, 0.22), 0.9)
	var curb := _mat(Color(0.75, 0.75, 0.72), 0.8)
	var pole := _mat(Color(0.25, 0.26, 0.27), 0.4, 0.6)
	var lamp := _mat(Color(1.0, 0.97, 0.9), 0.3, 0.0, 1.5)
	var n := 0
	var parked: Array = []
	for row in 2:
		var rz := 88.0 + row * 18.0
		var x := -70.0
		while x < 132.0:
			for f: float in [-1.0, 1.0]:
				var p := Vector3(x, GY, rz + f * 3.2)
				if _road_clear(p.x, p.z) > 3.5:
					_own(_mi("Bay", _box(Vector3(0.15, 0.04, 6.0)), paint, Transform3D(Basis.IDENTITY, p + Vector3(-1.6, 0.03, 0))), g)
					if n % 9 == 4:
						_own(_mi("Accessible", _box(Vector3(2.6, 0.04, 5.0)), blue, Transform3D(Basis.IDENTITY, p + Vector3(0, 0.03, 0))), g)
					elif rng.randf() < 0.55:
						_parked(p, 0.0 if f > 0.0 else PI, n, parked)
					n += 1
			x += 3.4
		for ix: float in [-74.0, 30.0, 134.0]:
			var p := Vector3(ix, GY, rz)
			if _road_clear(p.x, p.z) > 5.0:
				_solid_box("IslandCurb", Vector3(3.4, 0.4, 7.4), Transform3D(Basis.IDENTITY, p + Vector3(0, 0.2, 0)), curb, g)
				_own(_mi("Island", _box(Vector3(3.0, 0.45, 7.0)), island, Transform3D(Basis.IDENTITY, p + Vector3(0, 0.23, 0))), g)
				_own(_mi("LotPole", _cyl(0.18, 10.0, 0.14, 8), pole, Transform3D(Basis.IDENTITY, p + Vector3(0, 5.0, 0))), g)
				_own(_mi("LotLamp", _box(Vector3(2.0, 0.3, 1.0)), lamp, Transform3D(Basis.IDENTITY, p + Vector3(0, 10.0, 0))), g)
	_parked_cars("Parked", parked, g)
	# Bollards along the storefront, landscaped beds.
	var yellow := _mat(Color(0.95, 0.8, 0.15), 0.5)
	for i in 30:
		var p := Vector3(-60.0 + i * 7.0, GY, 26.0)
		if _road_clear(p.x, p.z) > 1.5:
			_solid_cyl("Bollard", 0.35, 1.2, p + Vector3(0, 0.6, 0), yellow, g)
	for spec in [Rect2(-150, 22, 120, 8), Rect2(160, 22, 18, 8)]:
		var r: Rect2 = spec
		_own(_mi("Bed", _box(Vector3(r.size.x, 0.6, r.size.y)), island, Transform3D(Basis.IDENTITY, Vector3(r.get_center().x, GY + 0.3, r.get_center().y))), g)
	var sign := Vector3(-30, GY, 150)
	for s: float in [-1.0, 1.0]:
		_solid_cyl("SignPost", 0.3, 6.0, sign + Vector3(s * 2.5, 3.0, 0), pole, g)
	_own(_mi("SignBoard", _box(Vector3(7.0, 2.2, 0.4)), _mat(Color(0.18, 0.4, 0.25), 0.5), Transform3D(Basis.IDENTITY, sign + Vector3(0, 6.0, 0))), g)
	for f: float in [-1.0, 1.0]:
		_label("INDA-ZONE", sign + Vector3(0, 6.0, f * 0.22), Vector3(0, 0, f), 90, Color(0.92, 1.0, 0.92), g)


# ---- Sector 2: the waiting room
func _waiting_room() -> void:
	var g := _group("WaitingRoom")
	var white := _mat(Color(0.94, 0.94, 0.92), 0.7)
	_wall("WaitW", Vector2(WAIT.position.x, WAIT.position.y), Vector2(WAIT.position.x, WAIT.end.y), 7.6, white, g, 0.6)
	_wall("WaitE", Vector2(WAIT.end.x, WAIT.position.y), Vector2(WAIT.end.x, WAIT.end.y), 7.6, white, g, 0.6)
	_wall("WaitS", Vector2(WAIT.position.x, WAIT.position.y), Vector2(WAIT.end.x, WAIT.position.y), 7.6, white, g, 0.6)
	var seat := _mat(Color(0.3, 0.55, 0.45), 0.7)
	for side: float in [-1.0, 1.0]:
		for i in 4:
			var p := Vector3(100.0 + side * 8.6, GY, 4.0 + i * 3.6)
			_solid_box("Chair", Vector3(2.0, 1.0, 2.0), Transform3D(Basis.IDENTITY, p + Vector3(0, 0.5, 0)), seat, g)
			_own(_mi("ChairBack", _box(Vector3(0.4, 1.4, 2.0)), seat, Transform3D(Basis.IDENTITY, p + Vector3(side * 0.9, 1.6, 0))), g)
	_solid_box("Desk", Vector3(1.6, 1.6, 6.0), Transform3D(Basis.IDENTITY, Vector3(91.0, GY + 0.8, 2.5)), _mat(Color(0.75, 0.68, 0.55), 0.6), g)
	_own(_mi("Partition", _box(Vector3(0.2, 3.0, 7.0)), _mat(Color(0.8, 0.95, 1.0, 0.3), 0.05, 0.2), Transform3D(Basis.IDENTITY, Vector3(94.0, GY + 1.5, 15.0))), g)
	_own(_mi("TV", _box(Vector3(0.2, 2.2, 3.8)), _mat(Color(0.3, 0.6, 0.9), 0.2, 0.0, 1.5), Transform3D(Basis.IDENTITY, Vector3(111.4, GY + 4.5, 10.0))), g)
	_light("WaitLight", Vector3(100, 6.5, 10), Color(1.0, 0.92, 0.8), 1.6, 16.0, g)
	_audio_zone("WaitHush", Vector3(100, 3, 10), Vector3(24, 7, 20), ["hush"], g)


# ---- Sector 3: the retail floor, and the leaves starting to grow
func _retail() -> void:
	var g := _group("Retail")
	var k := 0
	for ix in 14:
		for iz in 10:
			var x := 4.0 + ix * 9.5 + rng.randf_range(-1.5, 1.5)
			var z := -76.0 + iz * 9.5 + rng.randf_range(-1.5, 1.5)
			if WAIT.grow(4.0).has_point(Vector2(x, z)) or x > 128.0 or z > 14.0:
				continue
			var clear := _road_clear(x, z)
			if clear < 5.5 or clear > 15.0 or rng.randf() < 0.45 or x < 8.0 or z < -72.0:
				continue
			var yaw := rng.randf_range(-0.3, 0.3)
			var cb := Basis(Vector3.UP, yaw)
			_solid_box("Case%d" % k, Vector3(8.0, 2.4, 3.6), Transform3D(cb, Vector3(x, GY + 1.2, z)), _wood_m, g)
			_part(_box(Vector3(7.8, 2.0, 3.4)), _glass, Transform3D(cb, Vector3(x, GY + 3.4, z)))
			_part(_box(Vector3(7.8, 0.1, 0.12)), _led, Transform3D(cb, Vector3(x, GY + 4.35, z) + cb * Vector3(0, 0, 1.6)))
			for j in 3:
				_jar(Vector3(x, GY + 2.4, z) + cb * Vector3(-2.4 + j * 2.4, 0, 0), 0.65)
			# Glass domes on top over a little mound of buds.
			for j in 2:
				var dp := Vector3(x, GY + 4.4, z) + cb * Vector3(-2.0 + j * 4.0, 0, 0)
				_part(_cyl(1.1, 0.25, 1.1, 14), _wood_dark, Transform3D(Basis.IDENTITY, dp + Vector3(0, 0.12, 0)))
				_part(_buds[(k + j) % 6], _bud, Transform3D(Basis.IDENTITY.scaled(Vector3(1.2, 0.9, 1.2)), dp + Vector3(0, 0.25, 0)))
				var dome := SphereMesh.new()
				dome.radius = 1.0
				dome.height = 1.0
				dome.is_hemisphere = true
				dome.radial_segments = 16
				dome.rings = 6
				_part(dome, _glass, Transform3D(Basis.IDENTITY, dp + Vector3(0, 0.25, 0)))
			k += 1
	# Columns, menu boards, the warm lights.
	for ix in 4:
		for iz in 3:
			var p := Vector3(20.0 + ix * 32.0, GY, -66.0 + iz * 30.0)
			if _road_clear(p.x, p.z) > 2.0 and not WAIT.grow(2.0).has_point(Vector2(p.x, p.z)):
				_solid_box("Column", Vector3(1.6, RETAIL_CEIL, 1.6), Transform3D(Basis.IDENTITY, p + Vector3(0, RETAIL_CEIL * 0.5, 0)), _wood_dark, g)
	for i in 4:
		var p := Vector3(2.0, GY + 15.5, -60.0 + i * 18.0)
		_own(_mi("Menu", _box(Vector3(0.2, 2.6, 6.0)), _mat(Color(0.12, 0.14, 0.13), 0.4, 0.0, 0.3), Transform3D(Basis.IDENTITY, p)), g)
		_label("MENU", p + Vector3(0.2, 0.7, 0), Vector3(1, 0, 0), 50, Color(0.75, 1.0, 0.7), g)
	for ix in 4:
		for iz in 3:
			_light("RetailLight", Vector3(15.0 + ix * 34.0, 12.0, -68.0 + iz * 30.0), Color(1.0, 0.82, 0.6), 1.5, 30.0, g)
	# The escalation: little decorative leaves by the displays, then bigger,
	# leaning on the walls, by the back one is as tall as the room.
	var leaf := _leaf_m
	for i in 9:
		var t := float(i) / 8.0
		var size := lerpf(1.2, 7.5, t * t)
		var p := Vector3(lerpf(118.0, 6.0, t), GY, lerpf(-6.0, -78.0, t))
		var lean := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, -0.4 - t * 0.5)
		if _road_clear(p.x, p.z) > size * 0.4 + 1.0:
			_own(_mi("Leaf%d" % i, _leaf_mesh(size * 2.0, size), leaf, Transform3D(lean, p + Vector3(0, size * 0.6, 0))), g)
	# From lap 2 the leaves are out in the store already.
	var more := Node3D.new()
	more.name = "MoreLeaves"
	more.set_script(load("res://scripts/lap_glow.gd"))
	more.set("from_lap", 2)
	_own(more, g)
	for i in 12:
		var p := Vector3(rng.randf_range(8, 128), GY, rng.randf_range(-76, 12))
		if WAIT.grow(3.0).has_point(Vector2(p.x, p.z)) or _road_clear(p.x, p.z) < 3.0:
			continue
		var size := rng.randf_range(2.0, 5.0)
		more.add_child(_mi("Leaf", _leaf_mesh(size * 2.0, size), leaf, Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, -0.7), p + Vector3(0, size * 0.5, 0))))
	_own_rec(more)
	# Rear door into the leaf room: a leaf curling round the frame.
	var rd: Vector3 = _frame(_nd("rear_door"))[0]
	_own(_mi("DoorLeaf", _leaf_mesh(14.0, 7.0), leaf, Transform3D(Basis(Vector3.FORWARD, 0.6) * Basis(Vector3.RIGHT, -1.2), rd + Vector3(-8, 6, 1))), g)


# ---- Sector 4: the giant leaves
func _leaf_hall() -> void:
	var g := _group("LeafHall")
	# The floor beneath (the lower route if you come off) and the light.
	_own(_mi("Boards", _box(Vector3(HALL.size.x - 2.0, 0.1, HALL.size.y - 2.0)), _tex_mat(Color(0.7, 0.5, 0.32), "planks", 0.12, 0.8), Transform3D(Basis.IDENTITY, Vector3(HALL.get_center().x, GY + 0.06, HALL.get_center().y))), g)
	for i in 9:
		_light("HallLight%d" % i, Vector3(HALL.position.x + 30.0 + (i % 3) * 80.0, 20.0, HALL.position.y + 40.0 + (i / 3) * 75.0), Color(1.0, 0.8, 0.55), 1.8, 70.0, g)
	# Come off a leaf onto the moss and you're put back on the course
	# (Rauel, Oct 8: it was a dead end down there). One zone over the whole
	# floor: cars on a road down there (the way in and out) are left alone.
	_catch("MossCatch", Vector3(HALL.get_center().x, GY + 1.3, HALL.get_center().y), Vector3(HALL.size.x - 4.0, 2.6, HALL.size.y - 4.0), 0.0, g)
	# The leaves you drive on. Springy where you land.
	var spans := [["Leaf1", _nd("rear_door", 14.0), _nd("launch_a"), 26.0, ""],
		["Leaf2", _nd("land_a"), _nd("launch_b"), 28.0, "land_a"],
		["Leaf3", _nd("leaf3"), _nd("cave_in", -2.0), 28.0, "leaf3"]]
	for sp in spans:
		var flex: Node3D = null
		if sp[4] != "":
			var f := _frame(_nd(sp[4], 4.0))
			var spring := Area3D.new()
			spring.name = String(sp[0]) + "Spring"
			spring.set_script(load("res://scripts/leaf_spring.gd"))
			spring.set("size", Vector3(22, 5, 22))
			spring.position = f[0]
			flex = Node3D.new()
			flex.name = "Flex"
			flex.position = -(f[0] as Vector3)
			spring.add_child(flex)
			_own(spring, g)
		_leaf_blade(sp[0], float(sp[1]), float(sp[2]), float(sp[3]), g, flex)
		if flex:
			_own_rec(flex)
		# Stems down to the floor, well off the line beneath.
		var d := float(sp[1]) + 8.0
		while d < float(sp[2]) - 4.0:
			var f := _frame(d)
			var top: Vector3 = f[0]
			if top.y > 3.0:
				for s: float in [-1.0, 1.0]:
					var p: Vector3 = top + (f[2] as Vector3) * s * (_width_at(d) * 0.5 + 3.0)
					var hgt := top.y - 0.6 - GY
					_pedestal(Vector3(p.x, GY, p.z), hgt)
			d += 16.0
	# Giant potted plants around the room, ivy hanging from the roof beams.
	for i in 18:
		var p := Vector3(rng.randf_range(HALL.position.x + 10, HALL.end.x - 10), GY, rng.randf_range(HALL.position.y + 10, HALL.end.y - 10))
		if _road_clear(p.x, p.z) < 12.0 or _clear3(p + Vector3(0, 6, 0)) < 10.0:
			continue
		_potted(p, rng.randf_range(2.6, 4.2), i)
	for i in 50:
		var p := Vector3(rng.randf_range(HALL.position.x + 4, HALL.end.x - 4), 25.0, rng.randf_range(HALL.position.y + 4, HALL.end.y - 4))
		var l := rng.randf_range(4.0, 10.0)
		if _clear3(Vector3(p.x, 25.0 - l, p.z)) < 5.0:
			continue
		_ivy(p, l)
	_audio_zone("HallEcho", Vector3(HALL.get_center().x, 12, HALL.get_center().y), Vector3(HALL.size.x, 24, HALL.size.y), ["echo"], g)


func _launchers() -> void:
	var g := _group("Launchers")
	for nm: String in ["launch_a", "launch_b"]:
		var l := Area3D.new()
		l.name = nm.capitalize().replace(" ", "")
		l.set_script(load("res://scripts/launcher.gd"))
		l.transform = _xform_on(_nd(nm, -3.0), 0.0, 0.0)
		l.set("target", arc_targets[nm][0])
		l.set("flight_time", arc_targets[nm][1])
		l.set("land_speed", 26.0)
		l.set("size", Vector3(_width_at(_nd(nm, -3.0)) + 2.0, 4.0, 6.0))
		l.set("color", Color(0.6, 1.0, 0.3))
		_own(l, g)


# ---- Sector 5: the glowing cave
func _cave() -> void:
	var g := _group("Cave")
	var d0 := _nd("cave_in")
	var d1 := _nd("product_in", -6.0)
	var wall := _mat(Color(0.1, 0.28, 0.09), 0.6, 0.0, 0.2)
	_corridor("CaveWalls", d0, d1, 6.5, wall, g, 0.3)
	_ceiling("CaveRoof", d0, d1, 7.0, _mat(Color(0.08, 0.22, 0.1), 0.8, 0.0, 0.15), g, 4.0)
	var glow_cols := [Color(0.35, 1.0, 0.35), Color(1.0, 0.72, 0.25), Color(0.65, 0.4, 1.0), Color(1.0, 0.85, 0.4)]
	var leaf := _leaf_glow_m
	var d := d0 + 4.0
	var k := 0
	while d < d1 - 2.0:
		var f := _frame(d)
		for s: float in [-1.0, 1.0]:
			var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * s * (_width_at(d) * 0.5 + 0.6)
			var col: Color = glow_cols[k % glow_cols.size()]
			# Overlapping leaves lining the walls, some glowing.
			_own(_mi("WallLeaf", _leaf_mesh(6.0, 3.0), _two_sided(col.darkened(0.5), 0.6, 0.8) if k % 5 == 0 else leaf, Transform3D(Basis.looking_at(f[1], Vector3.UP) * Basis(Vector3.FORWARD, s * 1.2) * Basis(Vector3.RIGHT, -1.4), p + Vector3(0, 2.9 + (k % 2) * 2.0, 0))), g)   # (at 2 m their tips hung into the road at car height)
			k += 1
		if k % 4 == 0:
			_light("CaveLight", (f[0] as Vector3) + Vector3(0, 5.0, 0), glow_cols[(k / 4) % glow_cols.size()], 1.6, 14.0, g)
		d += 4.0
	# From lap 2 the cave pulses brighter: more glowing pods.
	var pods := Node3D.new()
	pods.name = "Pods"
	pods.set_script(load("res://scripts/lap_glow.gd"))
	pods.set("from_lap", 2)
	pods.set("flicker", 0.25)
	_own(pods, g)
	d = d0 + 6.0
	while d < d1 - 4.0:
		var f := _frame(d)
		var s := 1.0 if int(d) % 2 == 0 else -1.0
		pods.add_child(_mi("Pod", _sphere(0.8, 8), _mat(glow_cols[int(d) % glow_cols.size()], 0.3, 0.0, 4.0), Transform3D(Basis.IDENTITY, (f[0] as Vector3) + (f[2] as Vector3) * s * (_width_at(d) * 0.5 - 0.2) + Vector3(0, 5.6, 0))))
		d += 7.0
	_own_rec(pods)
	_audio_zone("CaveEcho", Vector3(20, 4, -335), Vector3(140, 10, 60), ["echo"], g)


# ---- Sector 6: the product room
func _product_room() -> void:
	var g := _group("ProductRoom")
	var d0 := _nd("product_in")
	var d1 := _nd("hall_in", -6.0)
	var shelf_col := [Color(0.72, 0.5, 0.3), Color(0.62, 0.42, 0.25), Color(0.8, 0.6, 0.38)]
	var k := 0
	var d := d0 + 2.0
	while d < d1:
		var f := _frame(d)
		for s: float in [-1.0, 1.0]:
			var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * s * (_width_at(d) * 0.5 + 3.2)
			if not PRODUCT.grow(-2.0).has_point(Vector2(p.x, p.z)):
				continue
			var sm := ShaderMaterial.new()
			sm.shader = load("res://shaders/wobble.gdshader")
			sm.set_shader_parameter("albedo", shelf_col[k % shelf_col.size()])
			sm.set_shader_parameter("amp", 0.35)
			sm.set_shader_parameter("speed", 0.8 + (k % 3) * 0.25)
			var body := _solid_box("Shelf%d" % k, Vector3(1.6, 5.0, 4.2), Transform3D(Basis.looking_at(f[1], Vector3.UP), p + Vector3(0, 2.5, 0)), sm, g)
			var mesh := body.get_node_or_null("Mesh") as MeshInstance3D
			if mesh and mesh.mesh is BoxMesh:
				var bm := (mesh.mesh as BoxMesh).duplicate() as BoxMesh
				bm.subdivide_width = 4
				bm.subdivide_height = 8
				bm.subdivide_depth = 6
				mesh.mesh = bm
			# Containers on the shelves.
			var bud := ShaderMaterial.new()
			bud.shader = sm.shader
			bud.set_shader_parameter("albedo", Color(0.42, 0.62, 0.26))
			bud.set_shader_parameter("amp", 0.35)
			bud.set_shader_parameter("speed", 0.8 + (k % 3) * 0.25)
			for j in 3:
				_own(_mi("Jar", _cyl(0.45, 0.9, -1.0, 10), bud, Transform3D(Basis.IDENTITY, p + Vector3(0, 1.2 + j * 1.5, 0) + (f[1] as Vector3) * (j - 1) * 1.2)), g)
				_part(_box(Vector3(0.12, 0.08, 4.0)), _led, Transform3D(Basis.looking_at(f[1], Vector3.UP), p + Vector3(0, 0.75 + j * 1.5, 0) - (f[2] as Vector3) * s * 0.85))
			k += 1
		d += 5.0
	# The stable markers: glowing floor edges and arrows that never move.
	var edge := _mat(Color(0.2, 1.0, 0.5), 0.3, 0.0, 3.0)
	d = d0
	while d < d1:
		var f := _frame(d)
		for s: float in [-1.0, 1.0]:
			_own(_mi("EdgeGlow", _box(Vector3(0.25, 0.06, 2.2)), edge, Transform3D(Basis.looking_at(f[1], Vector3.UP), (f[0] as Vector3) + (f[2] as Vector3) * s * (_width_at(d) * 0.5 - 0.5) + Vector3(0, 0.04, 0))), g)
		if int(d) % 12 < 3:
			var arrow := _label(">", (f[0] as Vector3) + Vector3(0, 0.08, 0), Vector3(0, 0, 1), 400, Color(0.3, 1.0, 0.6), g)
			arrow.transform = Transform3D(Basis.looking_at(Vector3.DOWN, f[1]) * Basis(Vector3.FORWARD, -PI * 0.5), (f[0] as Vector3) + Vector3(0, 0.08, 0))
			arrow.outline_size = 0
		d += 3.0
	# Industrial lights in a steady row overhead.
	d = d0
	while d < d1:
		var f := _frame(d)
		_own(_mi("Strip", _box(Vector3(0.6, 0.2, 3.0)), _mat(Color(1, 1, 1), 0.3, 0.0, 2.5), Transform3D(Basis.looking_at(f[1], Vector3.UP), (f[0] as Vector3) + Vector3(0, 9.0, 0))), g)
		d += 8.0
	_light("ProductLight1", Vector3(110, 9, -300), Color(1.0, 0.85, 0.65), 1.8, 40.0, g)
	_light("ProductLight2", Vector3(125, 9, -255), Color(1.0, 0.85, 0.65), 1.8, 40.0, g)
	# The walls breathe too; on lap 3 the room goes further.
	var wall := ShaderMaterial.new()
	wall.shader = load("res://shaders/wobble.gdshader")
	wall.set_shader_parameter("albedo", Color(0.82, 0.74, 0.6))
	wall.set_shader_parameter("amp", 0.6)
	wall.set_shader_parameter("hue_drift", 0.15)
	# In 10 m pieces, leaving out any the road runs through (the cave road
	# comes in through the west one: it used to be a wall you drove into).
	for spec in [[Vector3(86.2, 8, -305), Vector3(0.5, 16, 150)], [Vector3(174, 8, -305), Vector3(0.5, 16, 150)]]:
		var c: Vector3 = spec[0]
		var size: Vector3 = spec[1]
		var pieces := int(size.z / 10.0)
		for i in pieces:
			var pc := Vector3(c.x, c.y, c.z - size.z * 0.5 + (i + 0.5) * 10.0)
			var xf := Transform3D(Basis.IDENTITY, pc)
			if not _box_clear(xf, Vector3(size.x, size.y, 10.0), 1.5):
				continue
			var bm := _box(Vector3(size.x, size.y, 10.0))
			bm.subdivide_height = 12
			bm.subdivide_depth = 3
			_own(_mi("WallSkin", bm, wall, xf), g)
	var lap3 := Node3D.new()
	lap3.name = "Lap3Distortion"
	lap3.set_script(load("res://scripts/lap_glow.gd"))
	lap3.set("from_lap", 3)
	_own(lap3, g)
	for i in 10:
		var p := Vector3(rng.randf_range(PRODUCT.position.x + 6, PRODUCT.end.x - 6), rng.randf_range(10, 16), rng.randf_range(PRODUCT.position.y + 8, PRODUCT.end.y - 8))
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shaders/wobble.gdshader")
		sm.set_shader_parameter("albedo", Color.from_hsv(rng.randf(), 0.5, 0.8))
		sm.set_shader_parameter("amp", 1.2)
		sm.set_shader_parameter("hue_drift", 0.9)
		sm.set_shader_parameter("glow", 0.8)
		lap3.add_child(_mi("Drift", _sphere(rng.randf_range(1.5, 3.5), 16), sm, Transform3D(Basis.IDENTITY, p)))
	_own_rec(lap3)
	# A warm wood ceiling and wicker pendants, like the rest of the shop.
	_own(_mi("ProductCeiling", _box(Vector3(PRODUCT.size.x, 0.4, PRODUCT.size.y)), _wood_m, Transform3D(Basis.IDENTITY, Vector3(PRODUCT.get_center().x, 17.0, PRODUCT.get_center().y))), g)
	for i in 10:
		var pp := Vector3(rng.randf_range(PRODUCT.position.x + 8, PRODUCT.end.x - 8), rng.randf_range(11.5, 13.0), rng.randf_range(PRODUCT.position.y + 8, PRODUCT.end.y - 8))
		_pendant(pp, 17.0, rng.randf_range(1.4, 2.0), g)
	_audio_zone("ProductHush", Vector3(PRODUCT.get_center().x, 6, PRODUCT.get_center().y), Vector3(PRODUCT.size.x, 14, PRODUCT.size.y), ["hush"], g)


# ---- Sector 7: the back hallway
func _back_hallway() -> void:
	var g := _group("BackHallway")
	var tube := _mat(Color(0.95, 0.98, 1.0), 0.3, 0.0, 2.2)
	for i in 14:
		var z := -220.0 + i * 17.0
		_own(_mi("Tube", _box(Vector3(1.0, 0.15, 4.0)), tube, Transform3D(Basis.IDENTITY, Vector3(147, 6.7, z))), g)
		if i % 3 == 0:
			_light("Fluor%d" % i, Vector3(147, 6.2, z), Color(0.92, 0.97, 1.0), 1.2, 20.0, g)
	var door := _mat(Color(0.6, 0.62, 0.65), 0.5, 0.3)
	var names := ["BREAK ROOM", "OFFICE", "STORAGE", "STAFF", "OFFICE", "JANITOR", "ELECTRICAL", "RESTROOM"]
	for i in names.size():
		var z := -200.0 + i * 26.0
		var s := -1.0 if i % 2 == 0 else 1.0
		var x := 147.0 + s * 12.6
		_own(_mi("Door", _box(Vector3(0.15, 4.2, 2.4)), door, Transform3D(Basis.IDENTITY, Vector3(x, GY + 2.1, z))), g)
		_label(names[i], Vector3(x - s * 0.1, GY + 4.9, z), Vector3(-s, 0, 0), 30, Color(0.15, 0.15, 0.15), g)
	_sfx_loop("FluorescentHum", "res://assets/sfx/buzz_loop.wav", Vector3(147, 5, -110), -16.0, 20.0, g)


# ================================================================ the concept
# (Rauel's concept shot, Oct 9: a warm, sunny greenhouse of a shop.)
var _leaf_m: ShaderMaterial
var _leaf_glow_m: ShaderMaterial
var _wood_m: StandardMaterial3D
var _wood_dark: StandardMaterial3D
var _wood_light: StandardMaterial3D
var _wicker: StandardMaterial3D
var _led: StandardMaterial3D
var _glass: StandardMaterial3D
var _bud: StandardMaterial3D
var _lids: Array[StandardMaterial3D] = []
var _pots: Array[StandardMaterial3D] = []
var _soil: StandardMaterial3D
var _stem: StandardMaterial3D
var _bulb: StandardMaterial3D
var _lantern: StandardMaterial3D
var _granite_m: ShaderMaterial
var _fall_m: ShaderMaterial
var _pool_m: ShaderMaterial
var _view_m: ShaderMaterial
var _ivy_mesh: ArrayMesh
var _plant_leaves: Array[ArrayMesh] = []
var _boulders: Array[ArrayMesh] = []
var _buds: Array[ArrayMesh] = []
var _lamp_lights := 0


func _concept_mats() -> void:
	_leaf_m = ShaderMaterial.new()
	_leaf_m.shader = load("res://shaders/leaf.gdshader")
	_leaf_glow_m = _leaf_m.duplicate() as ShaderMaterial
	_leaf_glow_m.set_shader_parameter("glow", 0.9)
	_leaf_glow_m.set_shader_parameter("base", Color(0.3, 0.62, 0.16))
	_wood_m = _tex_mat(Color(0.86, 0.62, 0.4), "planks", 0.14, 0.75)
	_wood_light = _tex_mat(Color(0.95, 0.74, 0.5), "planks", 0.1, 0.7)
	_wood_dark = _tex_mat(Color(0.55, 0.36, 0.22), "planks", 0.14, 0.8)
	_wicker = _two_sided(Color(0.8, 0.6, 0.38), 0.85)
	_led = _mat(Color(1.0, 0.72, 0.42), 0.4, 0.0, 3.0)
	_glass = _mat(Color(0.86, 0.96, 0.95, 0.22), 0.04, 0.0)
	_glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	_bud = _mat(Color(0.45, 0.62, 0.26), 0.85)
	for c: Color in [Color(0.12, 0.1, 0.09), Color(0.92, 0.9, 0.86), Color(0.5, 0.33, 0.2)]:
		_lids.append(_mat(c, 0.5))
	for c: Color in [Color(0.9, 0.86, 0.78), Color(0.74, 0.43, 0.28), Color(0.56, 0.56, 0.53), Color(0.32, 0.33, 0.31)]:
		_pots.append(_mat(c, 0.7))
	_soil = _mat(Color(0.2, 0.14, 0.1), 0.95)
	_stem = _mat(Color(0.3, 0.5, 0.18), 0.8)
	_bulb = _mat(Color(1.0, 0.8, 0.5), 0.3, 0.0, 5.0)
	_lantern = _mat(Color(0.78, 1.0, 0.38), 0.3, 0.0, 2.6)
	_rope = _mat(Color(0.18, 0.15, 0.12), 0.6)
	_granite_m = ShaderMaterial.new()
	_granite_m.shader = load("res://shaders/granite.gdshader")
	_granite_m.set_shader_parameter("wet_y", -100.0)
	_granite_m.set_shader_parameter("light_col", Color(0.62, 0.6, 0.58))
	_granite_m.set_shader_parameter("dark_col", Color(0.4, 0.39, 0.38))
	_granite_m.set_shader_parameter("moss", Color(0.32, 0.5, 0.18))
	_granite_m.set_shader_parameter("moss_amount", 0.6)
	_fall_m = ShaderMaterial.new()
	_fall_m.shader = load("res://shaders/falling_water.gdshader")
	_pool_m = ShaderMaterial.new()
	_pool_m.shader = load("res://shaders/water.gdshader")
	_view_m = ShaderMaterial.new()
	_view_m.shader = load("res://shaders/window_view.gdshader")
	_ivy_mesh = _leaf_mesh(1.5, 1.0)
	for l: Vector2 in [Vector2(8.0, 4.2), Vector2(6.5, 3.6), Vector2(10.0, 4.6)]:
		_plant_leaves.append(_leaf_mesh(l.x, l.y))
	for i in 6:
		_boulders.append(_boulder_mesh(i * 13 + 5))
		_buds.append(_boulder_mesh(i * 7 + 101))


func _concept() -> void:
	var g := _group("Concept")
	_hall_shell(g)
	_hall_walls()
	_hall_water()
	_cave_portal(g)
	_cave_ribs()
	_retail_dress(g)
	_fences_and_lanterns(g)
	_lot_dress()
	_flush_parts(g)


## Solid but invisible: a pot or a planter you can bump into.
func _blocker(pos: Vector3, r: float, h: float, g: Node) -> void:
	var sb := StaticBody3D.new()
	sb.name = "Planter"
	sb.position = pos + Vector3(0, h * 0.5, 0)
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = r
	sh.height = h
	cs.shape = sh
	sb.add_child(cs)
	_own(sb, g)


## A round wooden pedestal holding up a leaf, on a ring of stone.
func _pedestal(foot: Vector3, h: float) -> void:
	_part(_cyl(1.25, h, 1.1, 12), _wood_m, Transform3D(Basis.IDENTITY, foot + Vector3(0, h * 0.5, 0)))
	_part(_cyl(1.9, 0.5, 1.9, 12), _wood_dark, Transform3D(Basis.IDENTITY, foot + Vector3(0, h - 0.25, 0)))
	_part(_cyl(1.9, 0.7, 1.6, 12), _pots[2], Transform3D(Basis.IDENTITY, foot + Vector3(0, 0.35, 0)))
	if rng.randf() < 0.4:
		_ivy(foot + Vector3(rng.randf_range(-1, 1), h - 0.4, 1.3), minf(h - 1.0, rng.randf_range(2.0, 5.0)))


## A potted plant: a big pot, soil and a fan of veined leaves on stems.
func _potted(p: Vector3, r: float, i: int, solid_g: Node = null) -> void:
	var pot: StandardMaterial3D = _pots[i % _pots.size()]
	var h := r * 1.15
	_part(_cyl(r * 0.78, h, r, 16), pot, Transform3D(Basis.IDENTITY, p + Vector3(0, h * 0.5, 0)))
	_part(_cyl(r * 1.06, r * 0.18, r * 1.06, 16), pot, Transform3D(Basis.IDENTITY, p + Vector3(0, h, 0)))
	_part(_cyl(r * 0.95, 0.1, r * 0.95, 12), _soil, Transform3D(Basis.IDENTITY, p + Vector3(0, h + 0.02, 0)))
	if solid_g:
		_blocker(p, r, h, solid_g)
	var n := 7 + i % 5
	var sc := r / 3.0
	for k in n:
		var a := TAU * k / n + rng.randf_range(-0.25, 0.25)
		var up := rng.randf_range(0.25, 1.0)
		var reach := r * rng.randf_range(0.3, 0.8)
		var top := p + Vector3(0, h + rng.randf_range(1.0, 3.5) * sc * (1.6 - up * 0.5), 0) + Vector3(sin(a), 0, cos(a)) * reach
		_beam(p + Vector3(0, h, 0), top, 0.12 * sc, _stem, 5)
		var m: ArrayMesh = _plant_leaves[(k + i) % _plant_leaves.size()]
		var b := (Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, -up * 0.9) * Basis(Vector3.FORWARD, rng.randf_range(-0.3, 0.3))).scaled(Vector3.ONE * sc)
		var half: float = m.get_aabb().size.z * 0.5
		_part(m, _leaf_m, Transform3D(b, top + b * Vector3(0, 0, half * 0.9)))


## A strand of ivy hanging `length` metres down from `top`.
func _ivy(top: Vector3, length: float) -> void:
	var prev := top
	var y := 0.0
	var ph := rng.randf() * TAU
	while y < length:
		y += 0.75
		var q := top + Vector3(sin(ph + y * 0.6) * 0.35, -y, cos(ph + y * 0.5) * 0.3)
		_beam(prev, q, 0.05, _stem, 4)
		var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(0.6, 1.3))
		_part(_ivy_mesh, _leaf_m, Transform3D(b.scaled(Vector3.ONE * rng.randf_range(0.7, 1.2)), q))
		prev = q


## A glass jar of buds with a lid, standing on `foot`.
func _jar(foot: Vector3, s := 1.0) -> void:
	var bud: ArrayMesh = _buds[rng.randi() % _buds.size()]
	_part(bud, _bud, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(1.7, 1.5, 1.7) * s), foot + Vector3(0, 0.05, 0)))
	_part(_cyl(1.0 * s, 2.3 * s, 1.0 * s, 14), _glass, Transform3D(Basis.IDENTITY, foot + Vector3(0, 1.15 * s, 0)))
	_part(_cyl(1.04 * s, 0.32 * s, 1.04 * s, 14), _lids[rng.randi() % _lids.size()], Transform3D(Basis.IDENTITY, foot + Vector3(0, 2.4 * s, 0)))


## Tall wooden shelving against a wall from a to b (x, z), `inward` into
## the room: a warm LED strip under each shelf and along its back, jars of
## buds, bottles and little plants on the shelves, ivy over the top.
func _shelving(a: Vector2, b: Vector2, inward: Vector2, top: float, y0 := GY) -> void:
	var length := a.distance_to(b)
	var along := (b - a) / length
	var bays := maxi(1, int(length / 8.0))
	var bw := length / bays
	var depth := 3.2
	var inw := Vector3(inward.x, 0, inward.y)
	var bas := Basis(Vector3.UP.cross(inw), Vector3.UP, inw)
	var levels := maxi(1, int((top - 1.5) / 4.4))
	for i in bays:
		var c := a + along * (i + 0.5) * bw
		var w := Vector3(c.x, y0, c.y)
		var mid := w + inw * depth * 0.5
		if _road_clear(mid.x, mid.z) < 3.0 or _road_clear(w.x - along.x * bw * 0.5, w.z - along.y * bw * 0.5) < 2.0 or _road_clear(w.x + along.x * bw * 0.5, w.z + along.y * bw * 0.5) < 2.0:
			continue
		_part(_box(Vector3(bw, top, 0.3)), _wood_light, Transform3D(bas, w + inw * 0.2 + Vector3(0, top * 0.5, 0)))
		_part(_box(Vector3(0.4, top, depth)), _wood_m, Transform3D(bas, w + inw * depth * 0.5 + Vector3(0, top * 0.5, 0) - Vector3(along.x, 0, along.y) * bw * 0.5))
		_part(_box(Vector3(0.4, top, depth)), _wood_m, Transform3D(bas, w + inw * depth * 0.5 + Vector3(0, top * 0.5, 0) + Vector3(along.x, 0, along.y) * bw * 0.5))
		for l in levels + 1:
			var y := 1.0 + l * 4.4
			if y > top - 0.2:
				y = top - 0.2
			var board := w + inw * depth * 0.5 + Vector3(0, y, 0)
			_part(_box(Vector3(bw - 0.4, 0.35, depth)), _wood_m, Transform3D(bas, board))
			if l > 0:
				# The warm glow: under the shelf's front edge and along its back.
				_part(_box(Vector3(bw - 0.6, 0.08, 0.14)), _led, Transform3D(bas, board + inw * (depth * 0.5 - 0.15) - Vector3(0, 0.22, 0)))
				_part(_box(Vector3(bw - 0.6, 0.22, 0.06)), _led, Transform3D(bas, w + inw * 0.4 + Vector3(0, y - 0.35, 0)))
			if l == levels:
				if rng.randf() < 0.45:
					_ivy(board + inw * (depth * 0.5 - 0.3) + Vector3(rng.randf_range(-2, 2), 0, 0), rng.randf_range(3.0, 8.0))
				if rng.randf() < 0.5:
					_potted(board + Vector3(0, 0.18, 0), 1.0, i + l)
				continue
			var n := 3
			for k in n:
				var u := (k - (n - 1) * 0.5) * bw / n
				var foot := board + Vector3(along.x, 0, along.y) * u + Vector3(0, 0.18, 0)
				var r := rng.randf()
				if r < 0.62:
					_jar(foot, rng.randf_range(0.8, 1.0))
				elif r < 0.82:
					for j in 3:
						var bp := foot + Vector3(along.x, 0, along.y) * (j - 1) * 0.7 + inw * rng.randf_range(-0.4, 0.4)
						var bh := rng.randf_range(1.4, 2.0)
						_part(_cyl(0.32, bh, 0.32, 8), _lids[2] if j == 1 else _mat(Color(0.55, 0.32, 0.12, 0.7), 0.1), Transform3D(Basis.IDENTITY, bp + Vector3(0, bh * 0.5, 0)))
						_part(_cyl(0.16, 0.5, 0.12, 8), _lids[0], Transform3D(Basis.IDENTITY, bp + Vector3(0, bh + 0.25, 0)))
				else:
					_potted(foot, 0.75, i * 7 + k)


## A wicker pendant lamp hanging from `ceil_y` with its shade at `p`.
func _pendant(p: Vector3, ceil_y: float, r: float, g: Node) -> void:
	_beam(Vector3(p.x, ceil_y, p.z), p + Vector3(0, r * 0.75, 0), 0.05, _rope, 4)
	_part(_cyl(r, r * 0.8, r * 0.35, 18), _wicker, Transform3D(Basis.IDENTITY, p + Vector3(0, r * 0.4, 0)))
	_part(_cyl(r * 0.96, 0.06, r * 0.96, 18), _led, Transform3D(Basis.IDENTITY, p + Vector3(0, 0.05, 0)))
	_part(_sphere(r * 0.32, 10), _bulb, Transform3D(Basis.IDENTITY, p + Vector3(0, 0.05, 0)))
	if _lamp_lights < 14 and rng.randf() < 0.5:
		var l := _light("Pendant%d" % _lamp_lights, p - Vector3(0, 0.8, 0), Color(1.0, 0.75, 0.48), 1.4, 22.0, g)
		l.shadow_enabled = false
		_lamp_lights += 1


# ---- the leaf hall: glass roof, windows, beams, sunbeams, pendants
func _hall_shell(g0: Node) -> void:
	var g := _group("HallShell", g0)
	var y := 25.0
	# Wood ceiling between the skylights.
	var zs := [HALL.position.y]
	for r: Rect2 in SKYLIGHTS:
		zs.append_array([r.position.y, r.end.y])
	zs.append(HALL.end.y)
	zs.sort()
	for i in range(0, zs.size(), 2):
		var z0: float = zs[i]
		var z1: float = zs[i + 1]
		if z1 - z0 > 0.5:
			_part(_box(Vector3(HALL.size.x, 0.4, z1 - z0)), _wood_m, Transform3D(Basis.IDENTITY, Vector3(HALL.get_center().x, y, (z0 + z1) * 0.5)))
	var glass := _mat(Color(0.85, 0.95, 1.0, 0.15), 0.05)
	for r: Rect2 in SKYLIGHTS:
		var q := QuadMesh.new()
		q.size = r.size
		q.orientation = PlaneMesh.FACE_Y
		_own(_mi("Skylight", q, glass, Transform3D(Basis.IDENTITY, Vector3(r.get_center().x, 26.1, r.get_center().y))), g)
		var x := r.position.x
		while x <= r.end.x + 0.1:
			_part(_box(Vector3(0.35, 0.5, r.size.y)), _rope, Transform3D(Basis.IDENTITY, Vector3(x, 25.9, r.get_center().y)))
			x += 5.0
		for z: float in [r.position.y, r.get_center().y, r.end.y]:
			_part(_box(Vector3(r.size.x, 0.5, 0.35)), _rope, Transform3D(Basis.IDENTITY, Vector3(r.get_center().x, 25.9, z)))
	# Big beams across, glasshouse-style.
	var bx := HALL.position.x + 10.0
	while bx < HALL.end.x - 5.0:
		_part(_box(Vector3(1.2, 1.4, HALL.size.y)), _wood_dark, Transform3D(Basis.IDENTITY, Vector3(bx, 24.2, HALL.get_center().y)))
		bx += 20.0
	# Shafts of sun slanting in through the glass.
	var sun := _root.get_node_or_null("Sun") as DirectionalLight3D
	var to_sun := Vector3(0.27, 0.62, -0.74).normalized()
	if sun:
		to_sun = -(sun.transform.basis * Vector3(0, 0, -1)).normalized()
	if to_sun.y > 0.2:
		var mat := ShaderMaterial.new()
		mat.shader = load("res://shaders/light_shaft.gdshader")
		mat.set_shader_parameter("strength", 0.05)
		for r: Rect2 in SKYLIGHTS:
			for i in 4:
				var top := Vector3(rng.randf_range(r.position.x + 10, r.end.x - 10), 26.0, rng.randf_range(r.position.y + 3, r.end.y - 3))
				var len := 25.5 / to_sun.y
				var foot := top - to_sun * len
				var xa := to_sun.cross(Vector3.UP).normalized()
				var za := xa.cross(to_sun)
				var w := rng.randf_range(2.5, 5.0)
				var beam := _mi("Sunbeam", _cyl(1.0, 1.0, -1.0, 12), mat, Transform3D(Basis(xa * w, to_sun * len, za * w), (top + foot) * 0.5))
				beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				_own(beam, g)
	# Wicker pendants hanging between the beams, well above the jumps.
	for i in 40:
		var p := Vector3(rng.randf_range(HALL.position.x + 8, HALL.end.x - 8), rng.randf_range(18.5, 21.0), rng.randf_range(HALL.position.y + 8, HALL.end.y - 8))
		if _clear3(p) < 6.0 or _clear3(p - Vector3(0, 4, 0)) < 6.0:
			continue
		_pendant(p, y, rng.randf_range(1.6, 2.6), g)


func _hall_walls() -> void:
	# West: tall windows onto the trees, wooden mullions.
	var x := HALL.position.x + 1.0
	var z := HALL.position.y + 2.0
	var pane := 7.5
	while z < HALL.end.y - 2.0:
		var q := QuadMesh.new()
		q.size = Vector2(pane, 22.0)
		_part(q, _view_m, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, 12.6, z + pane * 0.5)))
		_part(_box(Vector3(0.8, 24.5, 0.8)), _wood_dark, Transform3D(Basis.IDENTITY, Vector3(x + 0.3, 12.4, z)))
		z += pane
	for y: float in [1.2, 8.6, 16.0, 23.6]:
		_part(_box(Vector3(0.9, 0.6 if y > 2.0 else 2.0, HALL.size.y - 4.0)), _wood_dark, Transform3D(Basis.IDENTITY, Vector3(x + 0.35, y, HALL.get_center().y)))
	# The other walls: shelving to the roof.
	_shelving(Vector2(HALL.position.x + 1, HALL.end.y - 0.6), Vector2(HALL.end.x - 1, HALL.end.y - 0.6), Vector2(0, -1), 23.0)
	_shelving(Vector2(HALL.position.x + 1, HALL.position.y + 0.6), Vector2(HALL.end.x - 1, HALL.position.y + 0.6), Vector2(0, 1), 23.0)
	_shelving(Vector2(HALL.end.x - 0.6, HALL.position.y + 4), Vector2(HALL.end.x - 0.6, HALL.end.y - 4), Vector2(-1, 0), 23.0)


## Pools on the floor below the leaves, waterfalls tumbling off wooden
## planters into them, stones round the edges, little cairns.
func _hall_water() -> void:
	var made := 0
	for _tries in 60:
		if made >= 5:
			break
		var c := Vector3(rng.randf_range(HALL.position.x + 22, HALL.end.x - 22), GY, rng.randf_range(HALL.position.y + 20, HALL.end.y - 20))
		if _road_clear(c.x, c.z) < 16.0:
			continue
		var sx := rng.randf_range(16.0, 24.0)
		var sz := rng.randf_range(12.0, 16.0)
		_part(_box(Vector3(sx, 0.2, sz)), _pool_m, Transform3D(Basis.IDENTITY, c + Vector3(0, 0.12, 0)))
		# Stones round the rim.
		var per := 2.0 * (sx + sz)
		var t := 0.0
		while t < per:
			var e: Vector3
			if t < sx:
				e = Vector3(-sx * 0.5 + t, 0, -sz * 0.5)
			elif t < sx + sz:
				e = Vector3(sx * 0.5, 0, -sz * 0.5 + t - sx)
			elif t < 2.0 * sx + sz:
				e = Vector3(sx * 0.5 - (t - sx - sz), 0, sz * 0.5)
			else:
				e = Vector3(-sx * 0.5, 0, sz * 0.5 - (t - 2.0 * sx - sz))
			var s := rng.randf_range(1.2, 2.4)
			_part(_boulders[rng.randi() % 6], _granite_m, Transform3D((Basis(Vector3.UP, rng.randf() * TAU)).scaled(Vector3(s, s * 0.7, s)), c + e))
			t += rng.randf_range(1.6, 2.6)
		# The planter tower at the back, its waterfall pouring in.
		var h := rng.randf_range(7.0, 11.0)
		var back := c + Vector3(0, 0, -sz * 0.5 - 2.5)
		_part(_box(Vector3(9.0, h, 5.0)), _wood_m, Transform3D(Basis.IDENTITY, back + Vector3(0, h * 0.5, 0)))
		_part(_box(Vector3(9.4, 0.5, 5.4)), _wood_dark, Transform3D(Basis.IDENTITY, back + Vector3(0, h, 0)))
		_potted(back + Vector3(-2.2, h, 0), 1.4, made)
		_potted(back + Vector3(2.4, h, 0.2), 1.2, made + 2)
		for k in 3:
			_ivy(back + Vector3(rng.randf_range(-4, 4), h, 2.6), rng.randf_range(2.0, h - 1.0))
		var q := QuadMesh.new()
		q.size = Vector2(4.5, h)
		_part(q, _fall_m, Transform3D(Basis.IDENTITY, back + Vector3(0, h * 0.5, 2.7)))
		var q2 := QuadMesh.new()
		q2.size = Vector2(5.0, 1.6)
		q2.orientation = PlaneMesh.FACE_Y
		_part(q2, _fall_m, Transform3D(Basis.IDENTITY, back + Vector3(0, 0.3, 3.6)))
		# A cairn of flat stones on the rim.
		var cp := c + Vector3(sx * 0.5 - 1.5, 0.2, sz * 0.5 - 1.0)
		var cy := 0.0
		for k in 5:
			var s := 1.8 - k * 0.3
			_part(_boulders[(k + made) % 6], _granite_m, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * 0.4, s)), cp + Vector3(0, cy, 0)))
			cy += s * 0.36
		_light("PoolGlow%d" % made, c + Vector3(0, 3.0, 0), Color(0.6, 0.95, 1.0), 0.8, 16.0, _root)
		made += 1
	# Loose rocks and plants along the floor-level road.
	for span: Array in [["rear_door", "leaf1"], ["leaf3", "cave_in"]]:
		var d := _nd(span[0])
		while d < _nd(span[1]):
			var f := _frame(d)
			var p: Vector3 = f[0]
			if p.y < 3.0 and HALL.has_point(Vector2(p.x, p.z)):
				for side: float in [-1.0, 1.0]:
					var q: Vector3 = p + (f[2] as Vector3) * side * (_width_at(d) * 0.5 + rng.randf_range(3.0, 6.0))
					if _road_clear(q.x, q.z) > 2.0 and rng.randf() < 0.6:
						var s := rng.randf_range(1.0, 2.6)
						_part(_boulders[rng.randi() % 6], _granite_m, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * 0.75, s)), Vector3(q.x, GY, q.z)))
			d += 6.0


## Where the last leaf comes down through the hall's south wall, the cave
## opens: a glowing green ring under a giant curled leaf, set in a wooden
## planter block with plants and ivy on top (the concept's tunnel).
func _cave_portal(g0: Node) -> void:
	var g := _group("CavePortal", g0)
	var d := _nd("leaf3")
	var d1 := _nd("cave_in")
	while d < d1 and (_frame(d)[0] as Vector3).z > HALL.position.y:
		d += 0.5
	var f := _frame(d)
	var o: Vector3 = f[0]
	var fwd := Vector3((f[1] as Vector3).x, 0, (f[1] as Vector3).z).normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	var R := _width_at(d) * 0.5 + 3.0
	var tube := 1.3
	var ring := _mat(Color(0.45, 0.95, 0.3), 0.4, 0.0, 1.8)
	for k in 3:
		_own(_mi("PortalRing", _arch_mesh(R + k * 0.2, tube * (1.0 - k * 0.15)), ring if k != 1 else _leaf_glow_m, Transform3D(Basis(right, Vector3.UP, -fwd), o + fwd * (-1.0 + k * 3.5))), g)
	for s: float in [-1.0, 1.0]:
		var leg := o.y - GY + 0.4
		_part(_cyl(tube, leg, tube, 10), ring, Transform3D(Basis.IDENTITY, Vector3(o.x, GY + leg * 0.5, o.z) + right * s * R - fwd))
	# The curled leaf over the top.
	_own(_mi("CurledLeaf", _curled_leaf(R + tube + 0.8, 11.0), _leaf_m, Transform3D(Basis(right, Vector3.UP, -fwd), o + fwd * 1.5)), g)
	# The planter block: wood either side and over the top, filling the
	# doorway in the wall.
	var top := o.y + R + tube + 2.0
	var side_w := 12.0
	for s: float in [-1.0, 1.0]:
		var c := o + right * s * (R + tube + side_w * 0.5 - 0.5)
		_part(_box(Vector3(side_w, top - GY + 4.0, 7.0)), _wood_m, Transform3D(Basis(right, Vector3.UP, -fwd), Vector3(c.x, GY + (top - GY + 4.0) * 0.5, c.z) + fwd * 1.0))
	# Fill between the round arch and the square block.
	var rr := R + tube
	var y := o.y
	while y < top:
		var hc := sqrt(maxf(rr * rr - (y + 0.4 - o.y) * (y + 0.4 - o.y), 0.0))
		var wfill := rr - hc + 0.6
		for s: float in [-1.0, 1.0]:
			if wfill > 0.7:
				_part(_box(Vector3(wfill, 0.85, 6.6)), _wood_m, Transform3D(Basis(right, Vector3.UP, -fwd), o + right * s * (hc + wfill * 0.5 - 0.3) + Vector3(0, y + 0.4 - o.y, 0) + fwd * 1.0))
		y += 0.8
	var tc := o + Vector3(0, top + 2.0 - o.y, 0)
	_part(_box(Vector3((R + tube + side_w) * 2.0, 4.0, 7.0)), _wood_m, Transform3D(Basis(right, Vector3.UP, -fwd), tc + fwd * 1.0))
	_part(_box(Vector3((R + tube + side_w) * 2.0 + 0.6, 0.6, 7.6)), _wood_dark, Transform3D(Basis(right, Vector3.UP, -fwd), tc + Vector3(0, 2.1, 0) + fwd * 1.0))
	for k in 6:
		_potted(tc + Vector3(0, 2.3, 0) + right * (-15.0 + k * 6.0 + rng.randf_range(-1, 1)) + fwd * 1.0, rng.randf_range(1.6, 2.4), k)
	for k in 14:
		_ivy(tc + right * rng.randf_range(-R - 6.0, R + 6.0) + Vector3(0, 2.0, 0) + fwd * 4.6, rng.randf_range(3.0, 9.0))
	# The wall above the block, so the gap is closed all the way up.
	if 25.5 - top - 4.0 > 0.5:
		_part(_box(Vector3((R + tube + side_w) * 2.0, 25.5 - top - 4.0, 1.0)), _wood_light, Transform3D(Basis(right, Vector3.UP, -fwd), Vector3(o.x, (top + 4.0 + 25.5) * 0.5, o.z) + fwd * 2.0))
	_light("PortalGlow", o + Vector3(0, 4.0, 0) + fwd * 2.0, Color(0.5, 1.0, 0.4), 2.0, 22.0, g)


## A half ring (an arch) of radius r round the z axis, standing on y = 0.
func _arch_mesh(r: float, tube: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var na := 20
	var nb := 10
	for i in na:
		for j in nb:
			var a0 := PI * i / na
			var a1 := PI * (i + 1) / na
			var b0 := TAU * j / nb
			var b1 := TAU * (j + 1) / nb
			var p := func(a: float, b: float) -> Vector3:
				var rr := r + tube * cos(b)
				return Vector3(cos(a) * rr, sin(a) * rr, tube * sin(b))
			var v00: Vector3 = p.call(a0, b0)
			var v10: Vector3 = p.call(a1, b0)
			var v01: Vector3 = p.call(a0, b1)
			var v11: Vector3 = p.call(a1, b1)
			_uv(st, v00, Vector2(float(j) / nb, float(i) / na)); _uv(st, v10, Vector2(float(j) / nb, float(i + 1) / na)); _uv(st, v01, Vector2(float(j + 1) / nb, float(i) / na))
			_uv(st, v01, Vector2(float(j + 1) / nb, float(i) / na)); _uv(st, v10, Vector2(float(j) / nb, float(i + 1) / na)); _uv(st, v11, Vector2(float(j + 1) / nb, float(i + 1) / na))
	st.generate_normals()
	return st.commit()


## A giant leaf curled over an arch of radius r, `width` deep (along z):
## it rises from one side, rolls over the top and droops past the other.
func _curled_leaf(r: float, width: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nv := 26
	var nu := 8
	var rows: Array = []
	for i in nv + 1:
		var v := float(i) / nv
		var a := lerpf(-0.15, PI + 0.55, v)
		var hw := width * 0.5 * pow(sin(PI * clampf(v * 0.95 + 0.03, 0.0, 1.0)), 0.6) + 0.2
		var rr := r + 0.6 * sin(PI * v)
		var row: Array = []
		for k in nu + 1:
			var u := -1.0 + 2.0 * k / nu
			var cup := pow(absf(u), 2.0) * 0.9
			row.append([Vector3(cos(a) * (rr + cup), sin(a) * (rr + cup), u * hw), Vector2((u + 1.0) * 0.5, v)])
		rows.append(row)
	for i in nv:
		for k in nu:
			var a: Array = rows[i][k]
			var b: Array = rows[i][k + 1]
			var c: Array = rows[i + 1][k]
			var e: Array = rows[i + 1][k + 1]
			_uv(st, a[0], a[1]); _uv(st, c[0], c[1]); _uv(st, b[0], b[1])
			_uv(st, b[0], b[1]); _uv(st, c[0], c[1]); _uv(st, e[0], e[1])
	st.generate_normals()
	return st.commit()


## Glowing green ribs down the cave, like the concept's tunnel.
func _cave_ribs() -> void:
	var d0 := _nd("cave_in")
	var d1 := _nd("product_in", -6.0)
	var rib := _mat(Color(0.5, 1.0, 0.35), 0.4, 0.0, 2.2)
	var d := d0 + 3.0
	while d < d1 - 2.0:
		var f := _frame(d)
		var o: Vector3 = f[0]
		var fwd: Vector3 = f[1]
		var right: Vector3 = f[2]
		var hw := _width_at(d) * 0.5 + 0.1
		var bas := Basis.looking_at(Vector3(fwd.x, 0, fwd.z).normalized(), Vector3.UP)
		for s: float in [-1.0, 1.0]:
			_part(_box(Vector3(0.35, 4.6, 0.7)), rib, Transform3D(bas, o + right * s * hw + Vector3(0, 2.3, 0)))
			var corner := o + right * s * (hw - 0.9) + Vector3(0, 5.5, 0)
			_part(_box(Vector3(0.35, 2.6, 0.7)), rib, Transform3D(bas * Basis(Vector3.FORWARD, s * 0.8), corner))
		_part(_box(Vector3(hw * 2.0 - 3.2, 0.35, 0.7)), rib, Transform3D(bas, o + Vector3(0, 6.6, 0)))
		d += 5.0


# ---- the retail floor
func _retail_dress(g0: Node) -> void:
	var g := _group("RetailDress", g0)
	# Shelving round the walls (under the menus on the west wall).
	_shelving(Vector2(0.6, -78), Vector2(0.6, 18), Vector2(1, 0), 13.0)
	_shelving(Vector2(2, -79.4), Vector2(132, -79.4), Vector2(0, 1), 15.0)
	_shelving(Vector2(133.4, -76), Vector2(133.4, 18), Vector2(-1, 0), 15.0)
	# The front: windows onto the lot and the trees, wooden mullions.
	var x := 2.0
	while x < 132.0:
		if not (x > WAIT.position.x - 6.0 and x < WAIT.end.x + 2.0):
			var q := QuadMesh.new()
			q.size = Vector2(7.5, 15.0)
			_part(q, _view_m, Transform3D(Basis(Vector3.UP, PI), Vector3(x + 3.75, GY + 8.5, 19.3)))
			_part(_box(Vector3(0.7, RETAIL_CEIL, 0.7)), _wood_dark, Transform3D(Basis.IDENTITY, Vector3(x, RETAIL_CEIL * 0.5, 19.0)))
		x += 7.5
	# Pendants over the floor.
	for ix in 7:
		for iz in 5:
			var p := Vector3(10.0 + ix * 19.0 + rng.randf_range(-3, 3), rng.randf_range(11.5, 13.0), -70.0 + iz * 20.0 + rng.randf_range(-3, 3))
			if WAIT.grow(4.0).has_point(Vector2(p.x, p.z)):
				continue
			_pendant(p, RETAIL_CEIL, rng.randf_range(1.3, 1.9), g)
	# Potted plants off the line.
	var n := 0
	for _tries in 60:
		if n >= 10:
			break
		var p := Vector3(rng.randf_range(8, 126), GY, rng.randf_range(-72, 12))
		if WAIT.grow(5.0).has_point(Vector2(p.x, p.z)) or _road_clear(p.x, p.z) < 6.0:
			continue
		_potted(p, rng.randf_range(1.8, 2.8), n, g)
		n += 1


## Wooden post-and-rail fences outside the barriers and little green
## lanterns on posts, along the floor-level road (the concept's look).
func _fences_and_lanterns(g0: Node) -> void:
	var g := _group("Fences", g0)
	var lights := 0
	for span: Array in [["start", "doors"], ["retail", "rear_door"], ["rear_door", "leaf1"], ["leaf3", "cave_in"], ["product_in", "hall_in"], ["service", "lot_back"]]:
		var d0 := _nd(span[0])
		var d1 := _nd(span[1])
		var d := d0 + 2.0
		var k := 0
		while d < d1 - 3.0:
			var f := _frame(d)
			var p: Vector3 = f[0]
			if p.y > 2.5:
				d += 3.0
				continue
			var hw := _width_at(d) * 0.5
			for s: float in [-1.0, 1.0]:
				var fq: Vector3 = p + (f[2] as Vector3) * s * (hw + 1.8)
				var nf := _frame(d + 3.0)
				var nq: Vector3 = (nf[0] as Vector3) + (nf[2] as Vector3) * s * (_width_at(d + 3.0) * 0.5 + 1.8)
				if _road_clear(fq.x, fq.z) > 1.2 and _road_clear(nq.x, nq.z) > 1.2 and (nf[0] as Vector3).y < 2.5:
					var a := Vector3(fq.x, GY, fq.z)
					var b := Vector3(nq.x, GY, nq.z)
					_part(_box(Vector3(0.3, 1.7, 0.3)), _wood_dark, Transform3D(Basis.IDENTITY, a + Vector3(0, 0.85, 0)))
					_part(_box(Vector3(0.4, 0.12, 0.4)), _wood_m, Transform3D(Basis.IDENTITY, a + Vector3(0, 1.74, 0)))
					for y: float in [0.75, 1.4]:
						_beam(a + Vector3(0, y, 0), b + Vector3(0, y, 0), 0.1, _wood_m, 4)
				if k % 3 == (0 if s > 0.0 else 1):
					var lq: Vector3 = p + (f[2] as Vector3) * s * (hw + 0.9)
					if _road_clear(lq.x, lq.z) > 0.4:
						var foot := Vector3(lq.x, GY, lq.z)
						_part(_box(Vector3(0.32, 1.0, 0.32)), _wood_dark, Transform3D(Basis.IDENTITY, foot + Vector3(0, 0.5, 0)))
						_part(_box(Vector3(0.55, 0.6, 0.55)), _lantern, Transform3D(Basis.IDENTITY, foot + Vector3(0, 1.3, 0)))
						_part(_box(Vector3(0.75, 0.12, 0.75)), _wood_dark, Transform3D(Basis.IDENTITY, foot + Vector3(0, 1.66, 0)))
						if lights < 10 and k % 6 == 0:
							var l := _light("Lantern%d" % lights, foot + Vector3(0, 1.4, 0), Color(0.7, 1.0, 0.4), 0.8, 6.0, g)
							l.shadow_enabled = false
							lights += 1
			d += 3.0
			k += 1


func _lot_dress() -> void:
	# Planters along the storefront beds.
	var i := 0
	var x := -144.0
	while x < 176.0:
		if (x < -34.0 or x > 162.0) and _road_clear(x, 24.0) > 4.0:
			_potted(Vector3(x, GY + 0.6, 24.5), rng.randf_range(1.4, 2.0), i)
			i += 1
		x += rng.randf_range(9.0, 14.0)
	# Wood cladding on the front between the windows.
	for k in 26:
		var px := -150.0 + k * 12.5
		if px > 30.0:
			continue
		_part(_box(Vector3(10.0, 12.0, 0.3)), _wood_m, Transform3D(Basis.IDENTITY, Vector3(px, GY + 6.5, 20.8)))
