extends "res://tools/track_kit.gd"
## Track: Zen Leaf Shop (Meriden, CT), from the Connecticut track bible
## part 3. A clean, modern retail store that turns into an organic dream:
## the parking lot → the tiny waiting room → the bright retail floor (where
## the decorative leaves keep getting bigger) → the giant leaf platforms
## (springy, launching off the tips; fall off and you carry on along the
## floor beneath) → the glowing leaf cave → the product room, which ripples
## and drifts (the walls only look like they move) → an aggressively normal
## back hallway → out the service door and round the lot to the line.
## Run: godot --headless --path . --script res://tools/build_zen_leaf.gd

const Y := 0.4
const GY := 0.2
const STORE := [Vector3(7.5, 13.2, -180), Vector3(335, 26, 400)]   # x -160..175, z -380..20
const RETAIL := Rect2(0, -80, 134, 100)       # x 0..134, z -80..20 (less the waiting room)
const WAIT := Rect2(88, 0, 24, 20)
const HALL := Rect2(-160, -310, 240, 230)     # the leaf hall: x -160..80, z -310..-80
const PRODUCT := Rect2(85, -380, 90, 150)     # x 85..175, z -380..-230
const CORRIDOR := Rect2(134, -230, 26, 250)   # the back hallway: x 134..160
var arc_targets := {}


func _configure() -> void:
	OUT = "res://scenes/tracks/zen_leaf.tscn"
	TRACK_ID = "zen_leaf"
	TRACK_NAME = "Zen Leaf Shop"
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
	LOOK = {"sky": "rural_asphalt_road", "warmth": 0.4, "haze": 0.0006, "nature": true}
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
	_pt(98, Y, -14, 13, 13, "")
	_pt(80, Y, -34, 14, 13, "retail")
	_pt(56, Y, -26, 14, 13, "")
	_pt(36, Y, -44, 14, 13, "")
	_pt(23, Y, -66, 13, 13, "")
	_pt(20, Y, -82, 12, 13, "rear_door")
	# Sector 4: the giant leaves. A leaf leaning on the floor is the ramp up.
	_pt(15, Y, -98, 12, 29, "", 0, 0, 0)
	_pt(6, 2.4, -116, 12, 29, "", 0, 0, 0)
	_pt(-2, 5.0, -134, 13, 29, "", 0, 0, 0)
	_pt(-13, 6.0, -152, 14, 29, "leaf1", 0, 0, 0)
	_pt(-29, 6.5, -167, 13, 29, "", 0, 0, 0)
	_pt(-44, 7.0, -176, 11, 29, "launch_a", 1, 0, 0)
	_arc("launch_a", Vector3(-44, 7.0, -176), Vector3(-82, 9.0, -197), 1.5, 12.0)
	_pt(-82, 9.0, -197, 15, 29, "land_a", 0, 0, 0)
	_pt(-99, 9.0, -214, 14, 29, "leaf2", 0, 0, 0)
	_pt(-109, 9.5, -232, 12, 29, "", 0, 0, 0)
	_pt(-112, 10.0, -247, 11, 29, "launch_b", 1, 0, 0)
	_arc("launch_b", Vector3(-112, 10.0, -247), Vector3(-103, 8.0, -287), 1.5, 12.0)
	_pt(-103, 8.0, -287, 15, 29, "leaf3", 0, 0, 0)
	_pt(-90, 7.0, -300, 14, 29, "", 0, 0, 0)
	_pt(-70, 4.2, -310, 13, 29, "", 0, 0, 0)
	_pt(-50, 1.6, -317, 12, 29, "", 0, 0, 0)
	# Sector 5: the glowing leaf cave.
	_pt(-32, Y, -322, 12, 29, "cave_in", 0, 1, 3)
	_pt(-8, Y, -342, 11, 29, "", 0, 1, 3)
	_pt(20, Y, -332, 11, 29, "cave", 0, 1, 3)
	_pt(48, Y, -350, 11, 29, "", 0, 1, 3)
	_pt(74, Y, -337, 11, 29, "", 0, 1, 3)
	# Sector 6: the product room. It ripples. The road doesn't.
	_pt(96, Y, -318, 12, 13, "product_in")
	_pt(116, Y, -292, 12, 13, "product")
	_pt(117, Y, -264, 12, 13, "")
	_pt(129, Y, -245, 11, 13, "")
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
		if i > 1:
			st.add_vertex(prev_c); st.add_vertex(prev_l); st.add_vertex(c)
			st.add_vertex(prev_l); st.add_vertex(l); st.add_vertex(c)
			st.add_vertex(prev_c); st.add_vertex(c); st.add_vertex(prev_r)
			st.add_vertex(prev_r); st.add_vertex(c); st.add_vertex(r)
		else:
			st.add_vertex(prev_c); st.add_vertex(l); st.add_vertex(c)
			st.add_vertex(prev_c); st.add_vertex(c); st.add_vertex(r)
		prev_l = l
		prev_r = r
		prev_c = c
	st.generate_normals()
	return st.commit()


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
			row.append(o + (f[2] as Vector3) * off + Vector3(0, -0.35 + lift, 0))
		rows.append(row)
		d += 1.5
	for i in rows.size() - 1:
		for k in 6:
			var a: Vector3 = rows[i][k]
			var b: Vector3 = rows[i][k + 1]
			var c: Vector3 = rows[i + 1][k]
			var e: Vector3 = rows[i + 1][k + 1]
			st.add_vertex(a); st.add_vertex(c); st.add_vertex(b)
			st.add_vertex(b); st.add_vertex(c); st.add_vertex(e)
	st.generate_normals()
	var mi := _mi(node_name, st.commit(), _two_sided(Color(0.16, 0.45, 0.15), 0.6))
	if flex:
		flex.add_child(mi)
	else:
		_own(mi, parent)


func _parked(pos: Vector3, yaw: float, i: int, g: Node) -> void:
	var c: Color = FUN[i % FUN.size()].darkened(rng.randf_range(0.1, 0.4))
	var b := Basis(Vector3.UP, yaw)
	_own(_mi("ParkedBody", _box(Vector3(2.2, 1.0, 4.6)), _mat(c, 0.35, 0.4), Transform3D(b, pos + Vector3(0, 0.7, 0))), g)
	_own(_mi("ParkedCabin", _box(Vector3(2.0, 0.8, 2.4)), _mat(Color(0.2, 0.24, 0.3), 0.15, 0.4), Transform3D(b, pos + Vector3(0, 1.5, 0) + b * Vector3(0, 0, 0.3))), g)


# ---- the building
func _store() -> void:
	var g := _group("Store")
	var shell := _mat(Color(0.32, 0.33, 0.34), 0.75)
	_hull("Shell", STORE, shell, g, [], 7.5, false)
	var c: Vector3 = STORE[0]
	var s: Vector3 = STORE[1]
	var front := c.z + s.z * 0.5      # z = 20
	# The front: tinted glass, a restrained green band, the name.
	var glass := _mat(Color(0.12, 0.18, 0.2), 0.08, 0.6)
	for i in 8:
		var x := 50.0 + i * 12.0
		if absf(x - 100.0) < 7.0 or absf(x - 148.0) < 7.0:
			continue
		_own(_mi("Window", _box(Vector3(10.0, 6.0, 0.2)), glass, Transform3D(Basis.IDENTITY, Vector3(x, GY + 4.0, front + 0.55))), g)
	_own(_mi("Band", _box(Vector3(130.0, 1.4, 0.3)), _mat(Color(0.25, 0.6, 0.35), 0.5, 0.0, 0.3), Transform3D(Basis.IDENTITY, Vector3(100, GY + 9.0, front + 0.6))), g)
	_label("ZEN LEAF", Vector3(100, GY + 13.0, front + 0.7), Vector3(0, 0, 1), 360, Color(0.9, 1.0, 0.9), g)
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
	_own(_mi("RetailCeiling", _box(Vector3(134, 0.4, 100)), tiles, Transform3D(Basis.IDENTITY, Vector3(67, 8.0, -30))), g)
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
						_parked(p, 0.0 if f > 0.0 else PI, n, g)
					n += 1
			x += 3.4
		for ix: float in [-74.0, 30.0, 134.0]:
			var p := Vector3(ix, GY, rz)
			if _road_clear(p.x, p.z) > 5.0:
				_solid_box("IslandCurb", Vector3(3.4, 0.4, 7.4), Transform3D(Basis.IDENTITY, p + Vector3(0, 0.2, 0)), curb, g)
				_own(_mi("Island", _box(Vector3(3.0, 0.45, 7.0)), island, Transform3D(Basis.IDENTITY, p + Vector3(0, 0.23, 0))), g)
				_own(_mi("LotPole", _cyl(0.18, 10.0, 0.14, 8), pole, Transform3D(Basis.IDENTITY, p + Vector3(0, 5.0, 0))), g)
				_own(_mi("LotLamp", _box(Vector3(2.0, 0.3, 1.0)), lamp, Transform3D(Basis.IDENTITY, p + Vector3(0, 10.0, 0))), g)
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
		_label("ZEN LEAF", sign + Vector3(0, 6.0, f * 0.22), Vector3(0, 0, f), 90, Color(0.92, 1.0, 0.92), g)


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
	var wood := _mat(Color(0.72, 0.6, 0.45), 0.6)
	var glass := _mat(Color(0.8, 0.95, 1.0, 0.35), 0.05, 0.2)
	var k := 0
	for ix in 14:
		for iz in 10:
			var x := 4.0 + ix * 9.5 + rng.randf_range(-1.5, 1.5)
			var z := -76.0 + iz * 9.5 + rng.randf_range(-1.5, 1.5)
			if WAIT.grow(4.0).has_point(Vector2(x, z)) or x > 128.0 or z > 14.0:
				continue
			var clear := _road_clear(x, z)
			if clear < 3.0 or clear > 14.0 or rng.randf() < 0.35:
				continue
			var yaw := rng.randf_range(-0.3, 0.3)
			_solid_box("Case%d" % k, Vector3(5.0, 1.3, 2.2), Transform3D(Basis(Vector3.UP, yaw), Vector3(x, GY + 0.65, z)), wood, g)
			_own(_mi("CaseGlass", _box(Vector3(4.8, 0.9, 2.0)), glass, Transform3D(Basis(Vector3.UP, yaw), Vector3(x, GY + 1.75, z))), g)
			k += 1
	# Columns, menu boards, the warm lights.
	for ix in 4:
		for iz in 3:
			var p := Vector3(20.0 + ix * 32.0, GY, -66.0 + iz * 30.0)
			if _road_clear(p.x, p.z) > 2.0 and not WAIT.grow(2.0).has_point(Vector2(p.x, p.z)):
				_solid_box("Column", Vector3(1.6, 7.8, 1.6), Transform3D(Basis.IDENTITY, p + Vector3(0, 3.9, 0)), _mat(Color(0.95, 0.95, 0.93), 0.6), g)
	for i in 4:
		var p := Vector3(2.0, GY + 5.0, -60.0 + i * 18.0)
		_own(_mi("Menu", _box(Vector3(0.2, 2.6, 6.0)), _mat(Color(0.12, 0.14, 0.13), 0.4, 0.0, 0.3), Transform3D(Basis.IDENTITY, p)), g)
		_label("MENU", p + Vector3(0.2, 0.7, 0), Vector3(1, 0, 0), 50, Color(0.75, 1.0, 0.7), g)
	for ix in 4:
		for iz in 3:
			_light("RetailLight", Vector3(15.0 + ix * 34.0, 7.2, -68.0 + iz * 30.0), Color(1.0, 0.9, 0.75), 1.4, 26.0, g)
	# The escalation: little decorative leaves by the displays, then bigger,
	# leaning on the walls, by the back one is as tall as the room.
	var leaf := _two_sided(Color(0.2, 0.5, 0.18), 0.6)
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
	_own(_mi("Moss", _box(Vector3(HALL.size.x - 2.0, 0.1, HALL.size.y - 2.0)), _mat(Color(0.14, 0.3, 0.12), 0.95), Transform3D(Basis.IDENTITY, Vector3(HALL.get_center().x, GY + 0.06, HALL.get_center().y))), g)
	var cols := [Color(0.5, 1.0, 0.4), Color(1.0, 0.75, 0.3), Color(0.7, 0.45, 1.0)]
	for i in 9:
		_light("HallLight%d" % i, Vector3(HALL.position.x + 30.0 + (i % 3) * 80.0, 20.0, HALL.position.y + 40.0 + (i / 3) * 75.0), cols[i % 3], 3.2, 70.0, g)
	# Dark living walls and canopy instead of the store's grey shell.
	var canopy := _mat(Color(0.05, 0.14, 0.06), 0.9, 0.0, 0.05)
	var cx := HALL.get_center().x
	var cz := HALL.get_center().y
	_own(_mi("Canopy", _box(Vector3(HALL.size.x, 0.3, HALL.size.y)), canopy, Transform3D(Basis.IDENTITY, Vector3(cx, 25.2, cz))), g)
	for spec in [[Vector3(HALL.position.x + 0.7, 13, cz), Vector3(0.3, 25, HALL.size.y)], [Vector3(cx, 13, HALL.end.y - 0.7), Vector3(HALL.size.x, 25, 0.3)],
			[Vector3(HALL.end.x - 0.7, 13, cz), Vector3(0.3, 25, HALL.size.y)], [Vector3(cx, 13, HALL.position.y + 0.7), Vector3(HALL.size.x, 25, 0.3)]]:
		var sz: Vector3 = spec[1]
		var c: Vector3 = spec[0]
		# Upper part only, so the doorways stay clear.
		_own(_mi("LivingWall", _box(Vector3(sz.x, 16, sz.z)), canopy, Transform3D(Basis.IDENTITY, c + Vector3(0, 4.5, 0))), g)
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
					_own(_mi("Stem", _cyl(0.5, hgt, 0.7, 8), _mat(Color(0.3, 0.5, 0.2), 0.8), Transform3D(Basis.IDENTITY, Vector3(p.x, GY + hgt * 0.5, p.z))), g)
			d += 16.0
	# Giant plants around the room: stalks with fans of leaves.
	var leaf := _two_sided(Color(0.18, 0.48, 0.16), 0.6)
	for i in 14:
		var p := Vector3(rng.randf_range(HALL.position.x + 8, HALL.end.x - 8), GY, rng.randf_range(HALL.position.y + 8, HALL.end.y - 8))
		if _road_clear(p.x, p.z) < 10.0:
			continue
		var h := rng.randf_range(12.0, 22.0)
		_solid_cyl("Stalk", 0.9, h, p + Vector3(0, h * 0.5, 0), _mat(Color(0.32, 0.52, 0.22), 0.8), g)
		var fan := Node3D.new()
		fan.name = "Fan"
		fan.position = p + Vector3(0, h, 0)
		for k in 7:
			var a := TAU * k / 7.0
			fan.add_child(_mi("FanLeaf", _leaf_mesh(12.0, 3.4), leaf, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.5), Vector3(sin(a), 0, cos(a)) * 5.0)))
		_own(fan, g)
	# Hanging vines from the dark ceiling.
	var vine := _mat(Color(0.2, 0.42, 0.18), 0.8)
	for i in 40:
		var p := Vector3(rng.randf_range(HALL.position.x + 4, HALL.end.x - 4), 0, rng.randf_range(HALL.position.y + 4, HALL.end.y - 4))
		var l := rng.randf_range(4.0, 12.0)
		if _clear3(Vector3(p.x, 25.0 - l, p.z)) < 4.0:
			continue
		_own(_mi("Vine", _cyl(0.12, l, 0.06, 5), vine, Transform3D(Basis.IDENTITY, Vector3(p.x, 25.6 - l * 0.5, p.z))), g)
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
	var wall := _mat(Color(0.1, 0.3, 0.1), 0.7, 0.0, 0.25)
	_corridor("CaveWalls", d0, d1, 6.5, wall, g, 0.3)
	_ceiling("CaveRoof", d0, d1, 7.0, _mat(Color(0.08, 0.22, 0.1), 0.8, 0.0, 0.15), g, 4.0)
	var glow_cols := [Color(0.35, 1.0, 0.35), Color(1.0, 0.72, 0.25), Color(0.65, 0.4, 1.0), Color(1.0, 0.85, 0.4)]
	var leaf := _two_sided(Color(0.15, 0.4, 0.15), 0.6, 0.2)
	var d := d0 + 4.0
	var k := 0
	while d < d1 - 2.0:
		var f := _frame(d)
		for s: float in [-1.0, 1.0]:
			var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * s * (_width_at(d) * 0.5 + 0.6)
			var col: Color = glow_cols[k % glow_cols.size()]
			# Overlapping leaves lining the walls, some glowing.
			_own(_mi("WallLeaf", _leaf_mesh(6.0, 3.0), _two_sided(col.darkened(0.6), 0.6, 0.8) if k % 3 == 0 else leaf, Transform3D(Basis.looking_at(f[1], Vector3.UP) * Basis(Vector3.FORWARD, s * 1.2) * Basis(Vector3.RIGHT, -1.4), p + Vector3(0, 2.0 + (k % 2) * 2.0, 0))), g)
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
	var shelf_col := [Color(0.55, 0.58, 0.62), Color(0.7, 0.55, 0.35), Color(0.45, 0.6, 0.5)]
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
			for j in 3:
				_own(_mi("Jar", _cyl(0.4, 0.8, -1.0, 8), sm, Transform3D(Basis.IDENTITY, p + Vector3(0, 1.2 + j * 1.5, 0) + (f[1] as Vector3) * (j - 1) * 1.2)), g)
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
	_light("ProductLight1", Vector3(110, 9, -300), Color(0.9, 1.0, 0.9), 1.8, 40.0, g)
	_light("ProductLight2", Vector3(125, 9, -255), Color(0.95, 0.9, 1.0), 1.8, 40.0, g)
	# The walls breathe too; on lap 3 the room goes further.
	var wall := ShaderMaterial.new()
	wall.shader = load("res://shaders/wobble.gdshader")
	wall.set_shader_parameter("albedo", Color(0.6, 0.62, 0.6))
	wall.set_shader_parameter("amp", 0.6)
	wall.set_shader_parameter("hue_drift", 0.5)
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
