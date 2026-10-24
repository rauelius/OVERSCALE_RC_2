extends "res://tools/concept_kit.gd"
## Track: Cheshire Cliffs (Cheshire, CT), from the Connecticut track bible.
## Suburban start past Bartlem Park → orchard straight between stone walls
## → the Farmington Canal Trail bridge → the Sleeping Giant climb (five
## switchback legs through the forest, three ravine bridges: shaking,
## breaking, and one with a hole to jump) → the summit vista and tower →
## THE CLIFFS: four narrow ledges stepping down the east face, rock wall
## inside, open drop outside → the quarry pit (machinery, green pools, a
## wet shortcut behind the waterfall) → the wide town return → finish.
## Concept pass (M7c, Oct 9; design/concepts/cheshire_cliffs.jpg): a sunny
## afternoon; granite cliff walls and outcrops with pines on top, every kit
## rock granite; stone walls and piers in dressed stone; stone abutments at
## the ravine bridges; chevrons on the bends; the quarry's stacks of cut
## blocks, a yellow excavator and dump truck, a red steel conveyor tower;
## the town's shops with windows, cornices and awnings.
## Run: godot --headless --path . --script res://tools/build_cheshire.gd

const QUARRY_FLOOR := -4.0
var shortcut: Dictionary
var _stone_cache: Material
var _granite_m: ShaderMaterial
var _chunks: Array = []
var _shops: Array = []   # [xform, size] of the town's shops (concept pass)


func _configure() -> void:
	OUT = "res://scenes/tracks/cheshire_cliffs.tscn"
	TRACK_ID = "cheshire_cliffs"
	TRACK_NAME = "Cheshire Cliffs"
	MUSIC = "cheshire"
	KILL_HEIGHT = -16.0
	GRID_X0 = -320.0
	GRID_Z0 = -420.0
	GRID_X1 = 300.0
	GRID_Z1 = 380.0
	TERRAIN_PARAMS = {"volcano": Vector2(9999, 9999), "lake": Vector3(9999, 9999, 1), "gravel_zone": Vector4(70, -230, 235, -50)}
	TERRAIN_SURFACE = "sand"
	SKY = {"top": Color(0.3, 0.5, 0.82), "horizon": Color(0.78, 0.84, 0.9), "ground": Color(0.25, 0.3, 0.22)}
	SUN = {"color": Color(1.0, 0.93, 0.82), "energy": 1.2, "rot": Vector3(-38, 205, 0)}
	LOOK = {"sky": "table_mountain_2_puresky", "warmth": 0.75, "min_sun": 26.0, "haze": 0.0012, "saturation": 1.2, "nature": true, "roadside": true, "kerbs": true}
	CHECKPOINTS = ["start", "bartlem", "farm", "hpA", "hpC", "summit", "hpF", "quarry_far", "town"]
	PADS = [["start", 40.0, 0.0], ["suburb", 10.0, -5.0], ["orchard", 20.0, 0.0], ["summit", 0.0, 0.0], ["quarry_in", 30.0, 0.0], ["town", -20.0, 4.0], ["school", 20.0, -4.0]]
	ITEM_ROWS = [[0, 1, 0.5], [1, 2, 0.45], [5, 6, 0.12], [7, 8, 0.45], [8, 0, 0.45]]
	AMBIENCE_SPOTS = [["BartlemCrowd", Vector3(-150, 0, 255)], ["TownCrowd", Vector3(160, 0, 60)]]
	WIND_DB = -16.0


# ---------------------------------------------------------------- route
## Points round a hairpin (centre, radius, angles in degrees).
func _hp(cx: float, cz: float, r: float, a0: float, a1: float, y0: float, y1: float, w: float, style: int, mid_name: String, bar := 3) -> void:
	for i in 5:
		var k := float(i) / 4.0
		var a := deg_to_rad(lerpf(a0, a1, k))
		_pt(cx + r * cos(a), lerpf(y0, y1, k), cz + r * sin(a), w, style, mid_name if i == 2 else "", 0, 1, bar)

func _route() -> void:
	# Sector 1: suburbs and Bartlem Park.
	_pt(40, 0, 300, 26, 0)
	_pt(0, 0, 300, 26, 0, "start")
	_pt(-60, 0, 302, 26, 0, "suburb")
	_pt(-115, 0, 296, 24, 0)
	_pt(-158, 0, 282, 22, 0, "bartlem")
	_pt(-192, 0, 258, 20, 0)
	_pt(-212, 0.5, 220, 18, 0)
	# Sector 2: the orchard straight between stone walls (no barriers).
	_pt(-222, 1, 170, 16, 0, "orchard", 0, 1, 0)
	_pt(-226, 2, 110, 16, 0, "", 0, 1, 0)
	_pt(-228, 3, 60, 16, 0, "farm", 0, 1, 0)
	_pt(-230, 3.5, 10, 16, 0, "", 0, 1, 0)
	_pt(-231, 4, -12, 16, 0, "trail")
	_pt(-224, 4.5, -32, 15, 6)
	# Sector 3: the Sleeping Giant climb. Five legs, four hairpins.
	_pt(-205, 5, -40, 14, 6, "climb")
	_pt(-165, 9, -40, 14, 6)
	_hp(-118, -54, 14, 90, -90, 15.5, 19, 14, 6, "hpA")
	_pt(-140, 21, -68, 13, 6)
	_pt(-157, 23, -68, 12, 6, "bridge1_a", 1, 0)
	_pt(-191, 26, -68, 12, 6, "bridge1_b")
	_pt(-215, 28, -68, 13, 6)
	_hp(-235, -82, 14, 90, 270, 29, 33, 13, 6, "hpB")
	_pt(-215, 34, -96, 13, 7)
	_pt(-196, 36, -96, 12, 7, "bridge2_a", 1, 0)
	_pt(-160, 39, -96, 12, 7, "bridge2_b")
	_pt(-140, 41, -96, 13, 7)
	_hp(-118, -110, 14, 90, -90, 42, 46, 13, 7, "hpC")
	_pt(-140, 48, -124, 13, 7)
	_pt(-154, 50, -124, 12, 7, "bridge3_a", 1, 0)
	_pt(-193, 53, -124, 12, 7, "bridge3_b")
	_pt(-215, 56, -124, 13, 7)
	_hp(-235, -138, 14, 90, 270, 57, 61, 13, 7, "hpD")
	_pt(-210, 63, -152, 13, 6)
	_pt(-170, 67, -152, 14, 6)
	_pt(-130, 71, -152, 15, 6)
	# Sector 4: the summit. Wide, flat, the whole valley below.
	_pt(-100, 77, -165, 18, 0)
	_pt(-75, 84, -185, 26, 0, "summit")
	_pt(-55, 86, -200, 24, 0, "vista")
	# Sector 5: THE CLIFFS. Four ledges down the east face; rock inside,
	# open drop outside (barriers only round the hairpins).
	_pt(-40, 86, -218, 13, 6, "cliffs", 0, 1, 3)
	_pt(-40, 84, -240, 12, 6, "C1", 0, 1, 1)
	_pt(-36, 79, -270, 12, 6, "", 0, 1, 1)
	_pt(-40, 74, -300, 12, 6, "", 0, 1, 1)
	_hp(-27, -315, 13, 180, 360, 72, 67, 12, 6, "hpE")
	_pt(-14, 66, -290, 12, 6, "C2", 0, 1, 2)
	_pt(-18, 61, -260, 12, 6, "", 0, 1, 2)
	_pt(-14, 55, -228, 12, 6, "", 0, 1, 2)
	_hp(-1, -210, 13, 180, 0, 53, 48, 12, 6, "hpF")
	_pt(12, 47, -235, 12, 7, "C3", 0, 1, 1)
	_pt(16, 42, -265, 12, 7, "", 0, 1, 1)
	_pt(12, 37, -298, 12, 7, "", 0, 1, 1)
	_hp(25, -315, 13, 180, 360, 35, 30, 12, 6, "hpG")
	_pt(38, 29, -290, 12, 6, "C4", 0, 1, 2)
	_pt(34, 24, -260, 12, 6, "", 0, 1, 2)
	_pt(38, 18, -228, 13, 6, "", 0, 1, 2)
	_pt(42, 14, -205, 14, 6)
	_pt(52, 10, -186, 15, 6, "cliff_out")
	# Sector 6: the quarry pit.
	_pt(75, 3, -176, 18, 7, "quarry_in")
	_pt(108, -2, -188, 18, 7)
	_pt(140, QUARRY_FLOOR, -200, 18, 7, "sc_from", 0, 1, 1)
	_pt(180, QUARRY_FLOOR, -196, 18, 4, "", 0, 1, 1)
	_pt(208, QUARRY_FLOOR, -168, 18, 4, "quarry_far")
	_pt(215, QUARRY_FLOOR, -132, 18, 4, "", 0, 1, 1)
	_pt(200, QUARRY_FLOOR, -100, 18, 7, "sc_to", 0, 1, 1)
	_pt(178, -3.5, -78, 18, 7)
	_pt(160, -2, -48, 20, 7, "quarry_out")
	# Sector 7: town return. Wide and fast.
	_pt(150, 0.5, 0, 24, 0)
	_pt(142, 0, 60, 26, 0, "town")
	_pt(135, 0, 120, 26, 0)
	_pt(120, 0, 185, 26, 0, "school")
	_pt(95, 0, 245, 26, 0)
	_pt(65, 0, 290, 26, 0)
	_close()


## The wet shortcut behind the waterfall, cutting the quarry's east loop.
func _side_roads() -> void:
	var s: Array = []
	_sp(s, 140, QUARRY_FLOOR + 0.04, -200, 9, 7, "", 0, 1, 0)
	_sp(s, 148, QUARRY_FLOOR, -191, 8, 7, "", 0, 1, 0)
	_sp(s, 162, QUARRY_FLOOR, -170, 7, 8, "wet_in", 0, 1, 0)
	_sp(s, 176, QUARRY_FLOOR, -146, 7, 8, "falls", 0, 1, 0)
	_sp(s, 189, QUARRY_FLOOR, -120, 7, 8, "wet_out", 0, 1, 0)
	_sp(s, 197, QUARRY_FLOOR, -107, 9, 7, "", 0, 1, 0)
	_sp(s, 200, QUARRY_FLOOR + 0.04, -100, 10, 7, "", 0, 1, 0)
	shortcut = _flush_side_road("QuarryShortcut", s)


## Like _side_road(), but where the shortcut lies on the main road it is
## tucked 1.5 cm under it everywhere across its width, easing back to its
## own height beyond the main road's edge (Rauel, Oct 11: "big bumps that
## sent the player a bit too high"). Its ends sat 4-6 cm above the quarry
## floor, and that slab edge popped cars ~1 m into the air (vy 6.5 m/s at
## 40 m/s) on the main road at the rejoin and turning in at the split.
## (Roads are level side to side - road_path._frame - so each cross-section
## takes the lowest main-road height under it.)
func _flush_side_road(node_name: String, ctrl: Array) -> Dictionary:
	var d := _densify(ctrl, 1.0)
	var orig: Array = []
	for smp: Dictionary in d.dense:
		orig.append(smp.p)
	for i in d.dense.size():
		var smp: Dictionary = d.dense[i]
		var p: Vector3 = orig[i]
		var a: Vector3 = orig[maxi(i - 1, 0)]
		var b: Vector3 = orig[mini(i + 1, orig.size() - 1)]
		var right := (b - a).cross(Vector3.UP)
		right.y = 0.0
		right = right.normalized()
		var low := INF
		var high := -INF
		var e_min := INF
		var near_y := p.y
		for k in 7:
			var t := p + right * (float(k) / 3.0 - 1.0) * float(smp.w) * 0.55
			var off := main_curve.get_closest_offset(t)
			var q := main_curve.sample_baked(off, true)
			var e := Vector2(t.x - q.x, t.z - q.z).length() - _width_at(off) * 0.5
			if e < 0.0:
				low = minf(low, q.y)
				high = maxf(high, q.y)
			if e < e_min:
				e_min = e
				near_y = q.y
		# Turning in, the shortcut dips under the main road (you roll off its
		# edge onto it); merging back it sits a hair over it (you roll off it
		# onto the main road).
		var exit_end := float(smp.d) > float(d.len) * 0.5
		var tuck := -0.003 if exit_end else -0.015
		if low != INF:
			p.y = low + tuck
		elif e_min < 5.0:
			p.y = lerpf(near_y + tuck, p.y, e_min / 5.0)
		smp.p = p
	var path := _road_node(node_name, d.dense, _root.get_node("Roads"))
	var rec := {"name": node_name, "dense": d.dense, "named": d.named, "path": path, "len": path.curve.get_baked_length(), "len_poly": d.len}
	side_roads.append(rec)
	return rec


# ---------------------------------------------------------------- ground
func _base_height(x: float, z: float) -> float:
	# Sleeping Giant: a big rounded mountain to the north-west...
	var mx := (x + 150.0) / 115.0
	var mz := (z + 175.0) / 120.0
	var h := 95.0 * exp(-(mx * mx + mz * mz))
	# ...whose east face is a long steep slope (the cliffs are cut into it).
	if x > -70.0 and x < 90.0:
		var face := 92.0 - (x + 60.0) * 0.62
		var zin := smoothstep(-160.0, -195.0, z) * smoothstep(-420.0, -370.0, z)
		h = maxf(h, lerpf(h, face, zin))
	# Rolling Connecticut hills everywhere else.
	h += 3.0 * _noise(x * 0.6, z * 0.6) + 2.0
	# The quarry: a pit with a steep rim (open to the cliffs and the town).
	var qx := clampf(x, 70.0, 225.0)
	var qz := clampf(z, -215.0, -60.0)
	var out := Vector2(x - qx, z - qz).length()
	if out < 0.01:
		h = QUARRY_FLOOR - 1.0
	else:
		h = lerpf(QUARRY_FLOOR - 1.0, maxf(h, 24.0), smoothstep(0.0, 22.0, out))
	# Town and suburbs are flat.
	if z > 40.0 or (z > -10.0 and x > 60.0):
		h = lerpf(h, 0.0, smoothstep(-10.0, 60.0, z))
	return h

func _ground_follows(s: Dictionary) -> bool:
	return _bridge_at(float(s.d)) != ""

func _bridge_at(d: float) -> String:
	for b in ["bridge1", "bridge2", "bridge3"]:
		if d >= float(named[b + "_a"]) and d <= float(named[b + "_b"]):
			return b
	return ""

func _ground_post(x: float, z: float, h: float, dmin: float, nearest: Dictionary) -> float:
	if nearest.is_empty():
		return h
	# The ravine under each bridge, running down the mountain.
	if _bridge_at(float(nearest.d)) != "" and dmin < 16.0:
		h = minf(h, (nearest.p as Vector3).y - 15.0 + maxf(dmin, 0.0) * 0.45)
	# The quarry floor is flat (puddles and gravel, no hills).
	if x > 80.0 and x < 225.0 and z > -212.0 and z < -62.0:
		h = minf(h, QUARRY_FLOOR - 0.35)
	return h


# ---------------------------------------------------------------- features
func _features() -> void:
	_concept_setup()
	_suburbs()
	_bartlem_park()
	_orchard()
	_canal_trail()
	var climb := _group("SleepingGiant")
	_rope_bridge("RavineBridge1", "bridge1_a", "bridge1_b", "shake", climb)
	_rope_bridge("RavineBridge2", "bridge2_a", "bridge2_b", "break", climb)
	var b3 := _rope_bridge("RavineBridge3", "bridge3_a", "bridge3_b", "collapse", climb, 1)
	b3.set("hole_from", 0.4)
	b3.set("hole_to", 0.6)
	_boulders(climb)
	_summit()
	_cliffs()
	_quarry()
	_town()
	_nature()
	_concept()
	_rgs_cars_flush(_group("ParkedModels"))   # (Oct 24: Rgsdev parked cars)


func _stone_mat() -> Material:
	# (Concept pass: dressed grey stone.)
	if _stone_cache == null:
		_stone_cache = _blocks(Color(0.62, 0.6, 0.56), Color(0.54, 0.52, 0.49), Color(0.38, 0.37, 0.35), Vector2(1.0, 0.5), 0.05)
	return _stone_cache


func _suburbs() -> void:
	var g := _group("Suburbs")
	var walls := [Color(0.95, 0.94, 0.9), Color(0.85, 0.78, 0.55), Color(0.6, 0.72, 0.85), Color(0.75, 0.3, 0.25), Color(0.6, 0.65, 0.55), Color(0.92, 0.9, 0.8)]
	var roofs := [Color(0.25, 0.25, 0.28), Color(0.35, 0.22, 0.18), Color(0.2, 0.25, 0.3)]
	var i := 0
	var d := _nd("start", -70.0)
	while d < _nd("bartlem", -10.0):
		for side: float in [-1.0, 1.0]:
			if rng.randf() < 0.15:
				continue
			var f := _frame(d)
			var w := _width_at(d)
			var p: Vector3 = f[0] + (f[2] as Vector3) * side * (w * 0.5 + rng.randf_range(16.0, 22.0))
			var face := -(f[2] as Vector3) * side   # front door faces the road
			var yaw := atan2(face.x, face.z)
			_house(_on_ground(p.x, p.z), yaw, Vector3(rng.randf_range(9, 12), rng.randf_range(6, 8), rng.randf_range(7, 9)), walls[i % walls.size()], roofs[i % roofs.size()], g, i)
			# Mailbox and a trash can at the curb (knock them over).
			var curb: Vector3 = f[0] + (f[2] as Vector3) * side * (w * 0.5 + 2.2)
			_prop("box", _on_ground(curb.x, curb.z, 0.0), Vector3(0.6, 1.3, 0.5), Color(0.15, 0.2, 0.5) if i % 2 == 0 else Color(0.1, 0.1, 0.1), g, yaw)
			if i % 3 == 0:
				var tc := curb + (f[1] as Vector3) * 2.0
				_prop("can", _on_ground(tc.x, tc.z), Vector3(0.9, 1.2, 0.9), Color(0.2, 0.35, 0.25), g)
			if i % 4 == 1:
				# Basketball hoop in the driveway.
				var hp: Vector3 = f[0] + (f[2] as Vector3) * side * (w * 0.5 + 9.0) + (f[1] as Vector3) * 5.0
				_own(_mi("HoopPole%d" % i, _cyl(0.15, 6.0), _mat(Color(0.3, 0.3, 0.32)), Transform3D(Basis.IDENTITY, _on_ground(hp.x, hp.z, 3.0))), g)
				_own(_mi("Board%d" % i, _box(Vector3(2.2, 1.4, 0.15)), _mat(Color(0.95, 0.95, 0.95)), Transform3D(Basis(Vector3.UP, yaw), _on_ground(hp.x, hp.z, 6.2))), g)
			if i % 5 == 2:
				# A car parked in the driveway.
				var cp: Vector3 = f[0] + (f[2] as Vector3) * side * (w * 0.5 + 10.0) - (f[1] as Vector3) * 5.0
				# (Oct 24: Rgsdev's models over the old solid boxes.)
				_solid_box("ParkedCar%d" % i, Vector3(2.4, 1.6, 5.0), Transform3D(Basis(Vector3.UP, yaw), _on_ground(cp.x, cp.z, 0.8)), null, g).get_node("Mesh").free()
				_rgs_car("ParkedCar%d" % i, _on_ground(cp.x, cp.z, 0.0), yaw, i, Vector3(2.4, 1.75, 5.0), FUN[i % FUN.size()], g)
			i += 1
		# Utility poles along one side.
		var up := _xform_on(d, -(_width_at(d) * 0.5 + 4.0), 0.0).origin
		_own(_mi("Pole", _cyl(0.25, 11.0), _mat(Color(0.4, 0.3, 0.2)), Transform3D(Basis.IDENTITY, _on_ground(up.x, up.z, 5.5))), g)
		d += 26.0
	_label("CHESHIRE", _beside("start", 30.0, -18.0) + Vector3(0, 6, 0), -(_frame(_nd("start"))[1] as Vector3), 260, Color(1, 0.95, 0.8), g)


func _bartlem_park() -> void:
	var g := _group("BartlemPark")
	var c := Vector3(-150, 0, 225)
	var grass := _mat(Color(0.3, 0.55, 0.2))
	var dirt := _mat(Color(0.65, 0.45, 0.3))
	# Baseball diamond with backstop and lights.
	_own(_mi("Outfield", _cyl(26.0, 0.1, -1.0, 32), grass, Transform3D(Basis.IDENTITY, c + Vector3(0, 0.08, 0))), g)
	_own(_mi("Infield", _box(Vector3(14, 0.12, 14)), dirt, Transform3D(Basis(Vector3.UP, PI / 4.0), c + Vector3(8, 0.12, 8))), g)
	_own(_mi("Mound", _cyl(1.5, 0.4), dirt, Transform3D(Basis.IDENTITY, c + Vector3(8, 0.2, 8))), g)
	for k in 5:
		var a := PI * 0.75 + (k - 2) * 0.3
		var bp := c + Vector3(14, 0, 14) + Vector3(cos(a), 0, sin(a)) * 6.0
		_own(_mi("Backstop%d" % k, _box(Vector3(3.2, 5.0, 0.1)), _mat(Color(0.6, 0.62, 0.65, 0.5), 0.5, 0.6), Transform3D(Basis(Vector3.UP, -a + PI * 0.5), bp + Vector3(0, 2.5, 0))), g)
	for k in 4:
		var lp := c + Vector3(cos(k * PI / 2.0 + 0.4), 0, sin(k * PI / 2.0 + 0.4)) * 28.0
		_own(_mi("FieldLight%d" % k, _cyl(0.3, 18.0), _mat(Color(0.5, 0.5, 0.52)), Transform3D(Basis.IDENTITY, lp + Vector3(0, 9, 0))), g)
		_own(_mi("Lamps%d" % k, _box(Vector3(3, 1.5, 0.6)), _mat(Color(1, 1, 0.9), 0.3, 0.0, 2.0), Transform3D(Basis.IDENTITY, lp + Vector3(0, 18.5, 0))), g)
	# Tennis courts and a playground.
	for k in 2:
		var tp := Vector3(-120 + k * 14, 0.1, 205)
		_own(_mi("Court%d" % k, _box(Vector3(11, 0.1, 22)), _mat(Color(0.2, 0.45, 0.35)), Transform3D(Basis.IDENTITY, tp)), g)
		_own(_mi("Net%d" % k, _box(Vector3(11, 1.0, 0.08)), _mat(Color(0.95, 0.95, 0.95)), Transform3D(Basis.IDENTITY, tp + Vector3(0, 0.5, 0))), g)
	for k in 6:
		_own(_mi("Play%d" % k, _box(Vector3(2.0, rng.randf_range(1.5, 4.0), 2.0)), _mat(FUN[k % FUN.size()]), Transform3D(Basis(Vector3.UP, k * 0.7), Vector3(-172 + k * 3.5, 1.2, 212 + (k % 2) * 3.0))), g)
	# Fans behind barriers along the road.
	var n := 0
	var d := _nd("bartlem", -40.0)
	while d < _nd("bartlem", 40.0):
		var p := _xform_on(d, _width_at(d) * 0.5 + 6.0, 0.0).origin
		_person(_on_ground(p.x, p.z), g, n)
		d += 3.5
		n += 1
	_label("BARTLEM PARK", c + Vector3(0, 9, 30), Vector3(0, 0, 1), 200, Color(1, 1, 0.85), g)


func _orchard() -> void:
	var g := _group("Orchard")
	var d0 := _nd("orchard", -10.0)
	var d1 := _nd("trail", -14.0)
	_edge_walls("StoneWallL", d0, d1, -1.0, 0.9, _stone_mat(), g, 0.3, 1.0, 0.6, "")
	_edge_walls("StoneWallR", d0, d1, 1.0, 0.9, _stone_mat(), g, 0.3, 1.0, 0.6, "")
	# Apple trees in rows beyond the walls, apples dotted on the crowns.
	var tx: Array = []
	var cx: Array = []
	var cc: Array = []
	var apples: Array = []
	for side: float in [-1.0, 1.0]:
		var d := d0
		while d < d1:
			for row in 4:
				var p := _xform_on(d, side * (_width_at(d) * 0.5 + 6.0 + row * 7.0), 0.0).origin
				var gy := _ground_at(p.x, p.z)
				tx.append(Transform3D(Basis.from_scale(Vector3(0.6, 1.8, 0.6)), Vector3(p.x, gy + 0.9, p.z)))
				cx.append(Transform3D(Basis.from_scale(Vector3(2.6, 2.2, 2.6)), Vector3(p.x, gy + 3.2, p.z)))
				cc.append(Color(0.25, 0.48, 0.15).lerp(Color(0.32, 0.55, 0.2), rng.randf()))
				for a in 5:
					var off := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 0.8), rng.randf_range(-1, 1)).normalized() * 2.4
					apples.append(Transform3D(Basis.from_scale(Vector3.ONE * 0.28), Vector3(p.x, gy + 3.2, p.z) + off))
			d += 7.0
	_scatter("AppleTrunks", _cyl(0.5, 1.0, 0.4, 6), _mat(Color(0.35, 0.24, 0.14)), tx, [], g)
	_scatter("AppleCrowns", _sphere(1.0, 8), _vertex_color_mat(), cx, cc, g)
	_scatter("Apples", _sphere(1.0, 6), _mat(Color(0.85, 0.1, 0.08), 0.5), apples, [], g, false)
	# The farm stand: shed, pumpkins, crates, cider sign.
	var f := _frame(_nd("farm"))
	var sp: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * (_width_at(_nd("farm")) * 0.5 + 5.0)
	var face := -(f[2] as Vector3)
	var yaw := atan2(face.x, face.z)
	var stand := _on_ground(sp.x, sp.z)
	_solid_box("FarmStand", Vector3(8, 3.5, 4), Transform3D(Basis(Vector3.UP, yaw), stand + Vector3(0, 1.75, 0)), _mat(Color(0.6, 0.2, 0.15)), g)
	var pr := PrismMesh.new()
	pr.size = Vector3(9, 1.6, 5)
	_own(_mi("StandRoof", pr, _mat(Color(0.3, 0.25, 0.2)), Transform3D(Basis(Vector3.UP, yaw), stand + Vector3(0, 4.3, 0))), g)
	for k in 14:
		var pk: Vector3 = stand + (f[1] as Vector3) * rng.randf_range(-7, 7) - face * rng.randf_range(-3.0, -1.0)
		_own(_mi("Pumpkin%d" % k, _sphere(rng.randf_range(0.4, 0.7), 8), _mat(Color(0.95, 0.5, 0.08)), Transform3D(Basis.from_scale(Vector3(1, 0.8, 1)), _on_ground(pk.x, pk.z, 0.4))), g)
	for k in 4:
		var cr: Vector3 = stand + (f[1] as Vector3) * (k * 1.6 - 2.4) + face * 2.6
		_prop("box", _on_ground(cr.x, cr.z), Vector3(1.2, 0.9, 1.2), Color(0.6, 0.45, 0.25), g)
	_label("FARM STAND · CIDER · PUMPKINS", stand + Vector3(0, 6.5, 0), face, 90, Color(1, 0.85, 0.4), g)
	# (Oct 22) Cows and a few sheep grazing in the field behind the farm
	# stand (Quaternius' farm animals, CC0; looks only, well off the road).
	# (Their own random numbers, so the rest of the level stays as it was.)
	var hr := RandomNumberGenerator.new()
	hr.seed = 1022
	var herd := 0
	for k in 9:
		var q: Vector3 = _xform_on(_nd("farm", -36.0 + k * 9.0 + hr.randf_range(-3.0, 3.0)), _width_at(_nd("farm")) * 0.5 + hr.randf_range(16.0, 34.0), 0.0).origin
		if _road_clear(q.x, q.z) < 10.0 or q.distance_to(stand) < 12.0:
			continue
		_animal("Grazer%d" % herd, "cow" if k % 3 != 2 else "sheep", Transform3D(Basis(Vector3.UP, hr.randf() * TAU), _on_ground(q.x, q.z)), g)
		herd += 1
	# Deer at the edge of the orchard (they just watch).
	for k in 2:
		var dp := _xform_on(_nd("farm", 30.0 + k * 50.0), -(_width_at(_nd("farm")) * 0.5 + 9.0 + k * 4.0), 0.0).origin
		var deer := Node3D.new()
		deer.name = "Deer%d" % k
		deer.position = _on_ground(dp.x, dp.z)
		deer.rotation.y = rng.randf() * TAU
		deer.add_child(_mi("Body", _box(Vector3(0.7, 0.8, 1.8)), _mat(Color(0.55, 0.38, 0.22)), Transform3D(Basis.IDENTITY, Vector3(0, 1.4, 0))))
		deer.add_child(_mi("Neck", _box(Vector3(0.35, 1.0, 0.35)), _mat(Color(0.55, 0.38, 0.22)), Transform3D(Basis.IDENTITY, Vector3(0, 2.1, 0.8))))
		for lx: float in [-0.25, 0.25]:
			for lz: float in [-0.7, 0.7]:
				deer.add_child(_mi("Leg", _box(Vector3(0.15, 1.1, 0.15)), _mat(Color(0.4, 0.28, 0.16)), Transform3D(Basis.IDENTITY, Vector3(lx, 0.55, lz))))
		_own(deer, g)


func _canal_trail() -> void:
	var g := _group("CanalTrail")
	var d := _nd("trail")
	var f := _frame(d)
	var p: Vector3 = f[0]
	var right: Vector3 = f[2]
	var w := _width_at(d)
	var steel := _mat(Color(0.25, 0.35, 0.3), 0.5, 0.5)
	# A truss footbridge carrying the trail over the road.
	var span := w + 10.0
	var basis := Basis.looking_at(right, Vector3.UP)
	_own(_mi("TrailDeck", _box(Vector3(4.0, 0.4, span)), _mat(Color(0.5, 0.45, 0.4)), Transform3D(basis, p + Vector3(0, 7.0, 0))), g)
	for s: float in [-1.0, 1.0]:
		_own(_mi("Truss", _box(Vector3(0.3, 1.6, span)), steel, Transform3D(basis, p + Vector3(0, 8.0, 0) + (f[1] as Vector3) * s * 2.0)), g)
		var pier := p + right * s * (span * 0.5)
		_solid_box("Pier", Vector3(3, 7.0, 3), Transform3D(Basis.IDENTITY, Vector3(pier.x, p.y + 3.5, pier.z)), _stone_mat(), g)
	# The trail running off either side, with cyclists and runners.
	for s: float in [-1.0, 1.0]:
		for k in 6:
			var tp := p + right * s * (span * 0.5 + 4.0 + k * 6.0)
			_own(_mi("Trail", _box(Vector3(6.2, 0.15, 3.5)), _mat(Color(0.55, 0.52, 0.47)), Transform3D(basis, _on_ground(tp.x, tp.z, 0.08))), g)
		var bp := p + right * s * (span * 0.5 + 12.0)
		_person(_on_ground(bp.x, bp.z), g, 40 + int(s))
	for k in 3:
		_person(p + Vector3(0, 7.2, 0) + right * (k - 1) * 3.0, g, 50 + k, 0.9)
	_label("FARMINGTON CANAL TRAIL", p + Vector3(0, 9.6, 0), -(f[1] as Vector3), 110, Color(0.95, 1, 0.9), g)


func _boulders(parent: Node) -> void:
	var n := 0
	for spec in [["hpB", 20.0], ["hpC", 28.0], ["hpD", 30.0]]:
		var d := _nd(spec[0], spec[1])
		var f := _frame(d)
		var p: Vector3 = f[0]
		var right: Vector3 = f[2]
		var l := _ground_at(p.x - right.x * 18.0, p.z - right.z * 18.0)
		var r := _ground_at(p.x + right.x * 18.0, p.z + right.z * 18.0)
		var side := 1.0 if r > l else -1.0
		var from := p + right * side * 22.0
		from.y = _ground_at(from.x, from.z) + 3.0
		var to := p - right * side * 22.0
		to.y = _ground_at(to.x, to.z)
		var b := Node3D.new()
		b.name = "RollingStones%d" % n
		b.set_script(load("res://scripts/boulder_run.gd"))
		b.set("from", from)
		b.set("to", to)
		b.set("every_min", 9.0)
		b.set("every_max", 16.0)
		_own(b, parent)
		n += 1


func _summit() -> void:
	var g := _group("Summit")
	var f := _frame(_nd("summit"))
	var right: Vector3 = f[2]
	var tp: Vector3 = (f[0] as Vector3) - right * (_width_at(_nd("summit")) * 0.5 + 14.0)
	tp = _on_ground(tp.x, tp.z)
	# The stone observation tower.
	var stone := _stone_mat()
	for k in 3:
		_solid_box("TowerFloor%d" % k, Vector3(10 - k * 1.5, 6, 10 - k * 1.5), Transform3D(Basis(Vector3.UP, 0.3), tp + Vector3(0, 3 + k * 6, 0)), stone, g)
		for a in 4:
			var ap := tp + Vector3(0, 3 + k * 6, 0) + Basis(Vector3.UP, 0.3 + a * PI / 2.0) * Vector3(0, 0, (10 - k * 1.5) * 0.5 + 0.05)
			_own(_mi("Arch", _box(Vector3(2.4, 3.2, 0.2)), _mat(Color(0.12, 0.12, 0.14)), Transform3D(Basis(Vector3.UP, 0.3 + a * PI / 2.0), ap)), g)
	for k in 8:
		var mp := tp + Basis(Vector3.UP, 0.3) * Vector3((k % 3 - 1) * 2.8, 18.9, (k / 3 - 1) * 2.8)
		_own(_mi("Merlon", _box(Vector3(1.2, 1.4, 1.2)), stone, Transform3D(Basis.IDENTITY, mp)), g)
	_label("SLEEPING GIANT", tp + Vector3(0, 23, 0), right, 200, Color(1, 0.95, 0.85), g)
	# A low stone railing and benches at the overlook.
	var d := _nd("summit", -10.0)
	while d < _nd("vista", 6.0):
		var rp := _xform_on(d, _width_at(d) * 0.5 + 1.5, 0.0).origin
		_solid_box("Rail", Vector3(1.0, 1.0, 3.2), _xform_on(d, _width_at(d) * 0.5 + 1.5, 0.5), stone, g)
		if int(d) % 3 == 0:
			_person(_on_ground(rp.x, rp.z) + right * 3.0, g, int(d))
		d += 3.0


func _cliffs() -> void:
	var g := _group("Cliffs")
	var rock := _granite_m
	var post := _mat(Color(0.95, 0.95, 0.95), 0.4, 0.0, 0.6)
	var red := _mat(Color(0.95, 0.15, 0.1), 0.4, 0.0, 1.5)
	# Each ledge: rock wall on the inside (mountain side), reflector posts
	# and catch zones on the open outside.
	for spec in [["C1", "hpE", -1.0], ["C2", "hpF", 1.0], ["C3", "hpG", -1.0], ["C4", "cliff_out", 1.0]]:
		var d0 := _nd(spec[0], -14.0)
		var d1 := _nd(spec[1], -16.0)
		var inside: float = spec[2]
		_edge_walls("RockWall" + spec[0], d0, d1, inside, 7.0, rock, g, 0.4, 2.5, 2.0, "")
		_edge_catch("Drop" + spec[0], d0, d1 + 10.0, -inside, g, 9.0, 5.0, 9.0)
		var d := d0
		var k := 0
		while d < d1:
			var pp := _xform_on(d, -inside * (_width_at(d) * 0.5 + 0.6), 0.6).origin
			_own(_mi("Post%d" % k, _box(Vector3(0.25, 1.2, 0.25)), post, Transform3D(Basis.IDENTITY, pp)), g)
			_own(_mi("Reflector%d" % k, _box(Vector3(0.3, 0.2, 0.3)), red, Transform3D(Basis.IDENTITY, pp + Vector3(0, 0.5, 0))), g)
			d += 9.0
			k += 1
	# Rock walls round the outside of the hairpins too (they have barriers;
	# this is the cliff face behind them).
	_label("CAUTION · CLIFF ROAD", _xform_on(_nd("cliffs", 6.0), _width_at(_nd("cliffs")) * 0.5 + 2.0, 3.5).origin, -(_frame(_nd("cliffs"))[1] as Vector3), 80, Color(1, 0.85, 0.2), g)


func _quarry() -> void:
	var g := _group("Quarry")
	var rust := _mat(Color(0.55, 0.3, 0.15), 0.9, 0.3)
	var yellow := _mat(Color(0.9, 0.7, 0.1), 0.6, 0.2)
	var gravel := _mat(Color(0.6, 0.57, 0.52), 1.0)
	var y := QUARRY_FLOOR
	# Gravel piles.
	for p in [Vector3(110, y, -150), Vector3(125, y, -140), Vector3(235, y, -200), Vector3(150, y, -75), Vector3(230, y, -80)]:
		_own(_mi("Gravel", _cyl(0.5, 9.0, 9.0, 12), gravel, Transform3D(Basis(Vector3.RIGHT, PI), p + Vector3(0, 4.5, 0))), g)
	# A conveyor up to the rim, and old machinery.
	var c0 := Vector3(100, y + 1, -140)
	var c1 := Vector3(80, y + 22, -110)
	var dir := (c1 - c0)
	_own(_mi("Conveyor", _box(Vector3(2.0, 0.6, dir.length())), rust, Transform3D(Basis.looking_at(dir.normalized(), Vector3.UP), (c0 + c1) * 0.5)), g)
	for k in 4:
		var lp := c0.lerp(c1, (k + 0.5) / 4.0)
		_own(_mi("ConveyorLeg", _cyl(0.25, lp.y - y), rust, Transform3D(Basis.IDENTITY, Vector3(lp.x, (lp.y + y) * 0.5, lp.z))), g)
	_solid_box("Crusher", Vector3(8, 7, 6), Transform3D(Basis(Vector3.UP, 0.4), Vector3(118, y + 3.5, -125)), rust, g)
	_solid_box("Truck", Vector3(5, 4.5, 9), Transform3D(Basis(Vector3.UP, 1.1), Vector3(122, y + 2.25, -100)), yellow, g).visible = false   # (drawn by the concept pass)
	_solid_box("Shed", Vector3(10, 5, 7), Transform3D(Basis(Vector3.UP, -0.2), Vector3(235, y + 2.5, -120)), _mat(Color(0.5, 0.5, 0.5), 0.7, 0.3), g)
	_solid_box("Excavator", Vector3(4, 4, 6), Transform3D(Basis(Vector3.UP, 2.3), Vector3(100, y + 2, -95)), yellow, g).visible = false   # (drawn by the concept pass)
	# Pools of green water.
	var pool := _mat(Color(0.25, 0.5, 0.35, 0.85), 0.05, 0.2)
	for p in [Vector3(150, y + 0.05, -140), Vector3(95, y + 0.05, -170), Vector3(225, y + 0.05, -95)]:
		_own(_mi("Pool", _cyl(rng.randf_range(7, 11), 0.1, -1.0, 24), pool, Transform3D(Basis.from_scale(Vector3(1, 1, 0.7)), p)), g)
	# Potholes on the quarry road.
	var d := _nd("quarry_in", 20.0)
	while d < _nd("quarry_out", -10.0):
		if rng.randf() < 0.55:
			var lat := rng.randf_range(-1, 1) * (_width_at(d) * 0.5 - 2.0)
			_pothole(_xform_on(d, lat, 0.0).origin, rng.randf_range(1.2, 1.8), false, g)
		d += 14.0
	# The shortcut: a wet rock passage behind the waterfall. Rock walls
	# both sides, a stone lintel at the falls, water on the floor.
	var sc_curve: Curve3D = shortcut.path.curve
	var rock := _granite_m
	var s0 := _snd(shortcut, "wet_in", -6.0)
	var s1 := _snd(shortcut, "wet_out", 6.0)
	var ds := s0
	var k := 0
	while ds < s1:
		var fr := _frame_on(sc_curve, ds)
		var fwd: Vector3 = fr[1]
		var right: Vector3 = fr[2]
		for side: float in [-1.0, 1.0]:
			var wp: Vector3 = (fr[0] as Vector3) + right * side * 5.2
			_solid_box("Passage%d" % k, Vector3(2.2, 9.0, 3.4), Transform3D(Basis.looking_at(Vector3(fwd.x, 0, fwd.z).normalized(), Vector3.UP), wp + Vector3(0, 4.0, 0)), rock, g)
			k += 1
		if rng.randf() < 0.5:
			_pothole((fr[0] as Vector3) + right * rng.randf_range(-2.0, 2.0), 1.4, true, g)
		ds += 3.0
	var fall := _frame_on(sc_curve, _snd(shortcut, "falls"))
	var fpos: Vector3 = fall[0]
	var fright: Vector3 = fall[2]
	var fbasis := Basis.looking_at(Vector3(fall[1].x, 0, fall[1].z).normalized(), Vector3.UP)
	_own(_mi("Lintel", _box(Vector3(14, 3, 6)), rock, Transform3D(fbasis, fpos + Vector3(0, 9.5, 0))), g)
	# The waterfall itself, pouring down beside the passage (outside it).
	var water := _mat(Color(0.75, 0.88, 1.0, 0.55), 0.05, 0.1, 0.3)
	water.cull_mode = BaseMaterial3D.CULL_DISABLED
	for side: float in [1.0]:
		_own(_mi("Waterfall", _box(Vector3(0.4, 22.0, 9.0)), water, Transform3D(fbasis, fpos + fright * side * 7.0 + Vector3(0, 11.0, 0))), g)
	var spray := Weapons.puffs(Color(0.85, 0.92, 1.0), 40, 1.5, 1.4)
	_emitter("Spray", spray, fpos + fright * 7.0 + Vector3(0, 0.5, 0), g)
	_label("SHORTCUT →", _frame_on(sc_curve, 6.0)[0] + Vector3(0, 4, 0), -(_frame_on(sc_curve, 6.0)[1] as Vector3), 70, Color(0.6, 0.9, 1.0), g)
	# Quiet in the pit: the music drops back, engines echo.
	var zone := Area3D.new()
	zone.name = "QuarryEcho"
	zone.set_script(load("res://scripts/audio_zone.gd"))
	zone.set("kind", "echo")
	zone.set("size", Vector3(170, 30, 170))
	zone.position = Vector3(150, y + 10, -135)
	_own(zone, g)


func _town() -> void:
	var g := _group("Town")
	var d := _nd("quarry_out", 30.0)
	var i := 0
	var shop_cols := [Color(0.7, 0.25, 0.2), Color(0.25, 0.4, 0.6), Color(0.85, 0.8, 0.6), Color(0.35, 0.5, 0.35), Color(0.6, 0.6, 0.62)]
	while d < _nd("school", 60.0):
		var f := _frame(d)
		var w := _width_at(d)
		for side: float in [-1.0, 1.0]:
			var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * side * (w * 0.5 + 12.0)
			var face := -(f[2] as Vector3) * side
			var yaw := atan2(face.x, face.z)
			var h := rng.randf_range(7, 13)
			_solid_box("Shop%d" % i, Vector3(16, h, 10), Transform3D(Basis(Vector3.UP, yaw), _on_ground(p.x, p.z, h * 0.5)), _mat(shop_cols[i % shop_cols.size()]), g)
			_shops.append([Transform3D(Basis(Vector3.UP, yaw), _on_ground(p.x, p.z, h * 0.5)), Vector3(16, h, 10)])
			_own(_mi("Awning%d" % i, _box(Vector3(14, 0.3, 3)), _mat(FUN[i % FUN.size()]), Transform3D(Basis(Vector3.UP, yaw), _on_ground(p.x, p.z, 3.5) + face * 6.0)), g)
			var sw: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * side * (w * 0.5 + 3.0)
			_own(_mi("Sidewalk%d" % i, _box(Vector3(26.0, 0.25, 4.0)), _mat(Color(0.7, 0.7, 0.68)), Transform3D(Basis(Vector3.UP, yaw), _on_ground(sw.x, sw.z, 0.12))), g)   # (was 4 x 26: it lay across the road)
			i += 1
		d += 26.0
	# Town hall with columns, a white church with a steeple, the school.
	var th := _beside("town", 0.0, -(_width_at(_nd("town")) * 0.5 + 30.0))
	var ff := _frame(_nd("town"))
	var face2 := (ff[2] as Vector3)
	var y2 := atan2(face2.x, face2.z)
	_solid_box("TownHall", Vector3(30, 14, 18), Transform3D(Basis(Vector3.UP, y2), th + Vector3(0, 7, 0)), _mat(Color(0.93, 0.92, 0.88)), g)
	for k in 6:
		_own(_mi("Column%d" % k, _cyl(0.8, 12.0), _mat(Color(0.97, 0.97, 0.95)), Transform3D(Basis.IDENTITY, th + Basis(Vector3.UP, y2) * Vector3(-12.5 + k * 5.0, 6.0, 10.5))), g)
	var ch := _beside("school", -40.0, _width_at(_nd("school")) * 0.5 + 26.0)
	_solid_box("Church", Vector3(14, 12, 24), Transform3D(Basis.IDENTITY, ch + Vector3(0, 6, 0)), _mat(Color(0.97, 0.97, 0.97)), g)
	_own(_mi("Steeple", _cyl(0.2, 16.0, 3.0, 8), _mat(Color(0.97, 0.97, 0.97)), Transform3D(Basis.IDENTITY, ch + Vector3(0, 20, -8))), g)
	var sc := _beside("school", 20.0, -(_width_at(_nd("school")) * 0.5 + 30.0))
	_solid_box("School", Vector3(46, 10, 16), Transform3D(Basis(Vector3.UP, y2), sc + Vector3(0, 5, 0)), _mat(Color(0.6, 0.28, 0.2)), g)
	_label("CHESHIRE HIGH SCHOOL", sc + Vector3(0, 12, 0), face2, 120, Color(1, 1, 1), g)
	_label("WELCOME TO CHESHIRE · BEDDING PLANT CAPITAL OF CONNECTICUT", _beside("town", -60.0, 0.0) + Vector3(0, 13, 0), -(_frame(_nd("town", -60.0))[1] as Vector3), 90, Color(0.9, 1.0, 0.8), g)
	# Banner over the road at the start.
	var sf := _frame(_nd("start"))
	_own(_mi("StartBanner", _box(Vector3(30, 2.0, 0.3)), _mat(Color(0.15, 0.15, 0.2)), Transform3D(Basis.looking_at(sf[1], Vector3.UP), (sf[0] as Vector3) + Vector3(0, 8, 0))), g)
	_label("OVERSCALE RC · CHESHIRE CLIFFS", (sf[0] as Vector3) + Vector3(0, 8, 0) - (sf[1] as Vector3) * 0.2, -(sf[1] as Vector3), 100, Color(1, 0.85, 0.3), g)
	for s: float in [-1.0, 1.0]:
		var bp: Vector3 = (sf[0] as Vector3) + (sf[2] as Vector3) * s * 15.0
		_own(_mi("BannerPole", _cyl(0.35, 9.0), _mat(Color(0.3, 0.3, 0.32)), Transform3D(Basis.IDENTITY, bp + Vector3(0, 4.5, 0))), g)


func _nature() -> void:
	var g := _group("Nature")
	# Dense forest on the mountain: the climb runs under the trees.
	var forest := func(x: float, z: float, gy: float) -> bool:
		if x > 60.0 and z > -230.0:
			return false
		return gy > 6.0 or z < -30.0
	_trees(1900, -300.0, -400.0, 60.0, 20.0, forest, g, Color(0.12, 0.3, 0.1), Color(0.22, 0.42, 0.14), 4.5, Vector2(9.0, 16.0), true)
	var lowland := func(x: float, z: float, _gy: float) -> bool:
		if x < -195.0 and x > -265.0 and z > -10.0 and z < 200.0:
			return false   # the orchard
		return rng.randf() < 0.55
	_trees(900, -300.0, -60.0, 280.0, 370.0, lowland, g, Color(0.2, 0.4, 0.13), Color(0.35, 0.55, 0.18), 10.0)
	_rocks(260, -60.0, -400.0, 90.0, -160.0, func(x: float, z: float, gy: float) -> bool: return gy > 8.0, g, Vector2(1.0, 3.5))
	_rocks(120, 60.0, -240.0, 250.0, -40.0, func(x: float, z: float, gy: float) -> bool: return true, g, Vector2(0.8, 2.6), Color(0.55, 0.53, 0.5))


# ---------------------------------------------------------------- concept
## Before anything is built: the granite, and every kit rock made granite.
func _concept_setup() -> void:
	_granite_m = ShaderMaterial.new()
	_granite_m.shader = load("res://shaders/granite.gdshader")
	rock_meshes.clear()
	for i in 5:
		var m := _boulder_mesh(i * 11 + 3)
		var mm := m.duplicate() as ArrayMesh
		mm.surface_set_material(0, _granite_m)
		rock_meshes.append(mm)
		_chunks.append(_chunk_mesh(i * 7 + 1))


func _concept() -> void:
	var g := _group("Concept")
	_outcrops()
	_bridge_abutments()
	_chevrons()
	_quarry_dress(g)
	for sh in _shops:
		_dress_shop(sh[0], sh[1])
	_flush_parts(g)


## Granite outcrops along the climb and the cliff ledges, on the uphill
## side, a pine or two on top.
func _outcrops() -> void:
	var d := _nd("hpA", -60.0)
	var k := 0
	var pine := _mat(Color(0.14, 0.32, 0.15), 0.9)
	var bark := _mat(Color(0.36, 0.25, 0.16), 0.9)
	while d < _nd("cliff_out", 10.0):
		var f := _frame(d)
		var p: Vector3 = f[0]
		var right: Vector3 = f[2]
		var l := _ground_at(p.x - right.x * 20.0, p.z - right.z * 20.0)
		var r := _ground_at(p.x + right.x * 20.0, p.z + right.z * 20.0)
		var side := 1.0 if r > l else -1.0
		if k % 2 == 0 and p.y - _ground_at(p.x, p.z) < 3.0:
			var s := rng.randf_range(6.0, 13.0)
			var q := p + right * side * (_width_at(d) * 0.5 + 3.5 + s * 0.55 + rng.randf_range(0.0, 5.0))
			if _road_clear(q.x, q.z) > s * 0.55 + 1.5:
				var gy := _ground_at(q.x, q.z)
				var hs := s * rng.randf_range(0.8, 1.5)
				_part(_chunks[k % _chunks.size()], _granite_m, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, hs, s)), Vector3(q.x, gy - s * 0.25, q.z)))
				if rng.randf() < 0.5:
					var top := Vector3(q.x, gy - s * 0.25 + hs * 0.9, q.z)
					var h := rng.randf_range(5.0, 9.0)
					_part(_cyl(h * 0.04, h * 0.3, h * 0.03, 6), bark, Transform3D(Basis.IDENTITY, top + Vector3(0, h * 0.15, 0)))
					for t in 3:
						var kk := t / 3.0
						_part(_cyl(h * (0.28 - 0.18 * kk), h * 0.36, 0.0, 8), pine, Transform3D(Basis.IDENTITY, top + Vector3(0, h * (0.22 + 0.6 * kk) + h * 0.18, 0)))
		d += 6.0
		k += 1


## Dressed-stone abutments at both ends of the ravine bridges.
func _bridge_abutments() -> void:
	for b in [["bridge1_a", "bridge1_b"], ["bridge2_a", "bridge2_b"], ["bridge3_a", "bridge3_b"]]:
		for nm: String in b:
			var d := _nd(nm)
			var f := _frame(d)
			var p: Vector3 = f[0]
			var w := _width_at(d) * 0.5
			for sd: float in [-1.0, 1.0]:
				var q: Vector3 = p + (f[2] as Vector3) * sd * (w + 1.2)
				var gy := minf(_ground_at(q.x, q.z), p.y - 1.0)
				var ph := p.y + 2.4 - (gy - 6.0)
				_part(_box(Vector3(2.0, ph, 2.0)), _stone_mat(), Transform3D(Basis.looking_at(f[1], Vector3.UP), Vector3(q.x, gy - 6.0 + ph * 0.5, q.z)))
				_part(_box(Vector3(2.4, 0.4, 2.4)), _stone_mat(), Transform3D(Basis.looking_at(f[1], Vector3.UP), Vector3(q.x, p.y + 2.6, q.z)))


## Yellow-and-black chevrons on the outside of the hard bends.
func _chevrons() -> void:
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
		if absf(h0.angle_to(h1)) > 0.6 and d - last > 10.0 and (f[3] as Vector3).y > 0.95:
			var p: Vector3 = f[0]
			var dh := Vector3(h1.x - h0.x, 0, h1.y - h0.y)
			var s := -signf((f[2] as Vector3).dot(dh))
			var q: Vector3 = p + (f[2] as Vector3) * s * (_width_at(d) * 0.5 + 1.8)
			if _road_clear(q.x, q.z) > 0.8:
				var bb := Basis.looking_at(Vector3(h0.x, 0, h0.y), Vector3.UP)
				var gy := minf(_ground_at(q.x, q.z), p.y)
				_part(_box(Vector3(0.12, p.y - gy + 1.3, 0.12)), iron, Transform3D(Basis.IDENTITY, Vector3(q.x, (gy + p.y + 1.3) * 0.5, q.z)))
				_part(_box(Vector3(1.4, 1.0, 0.08)), black, Transform3D(bb, Vector3(q.x, p.y + 1.9, q.z)))
				var dirx := -s
				for j in 2:
					var cp := Vector3(q.x, p.y + 1.9, q.z) + bb.x * (-0.3 + j * 0.4) * dirx + bb.z * 0.05
					_part(_box(Vector3(0.14, 0.62, 0.04)), yellow, Transform3D(bb * Basis(Vector3.BACK, 0.6 * dirx), cp + Vector3(0, 0.15, 0)))
					_part(_box(Vector3(0.14, 0.62, 0.04)), yellow, Transform3D(bb * Basis(Vector3.BACK, -0.6 * dirx), cp + Vector3(0, -0.15, 0)))
				last = d
		d += 4.0


## The quarry: stacks of cut blocks, an excavator with its arm, a dump
## truck, a red steel conveyor tower.
func _quarry_dress(g: Node) -> void:
	var y := QUARRY_FLOOR
	var cut := _blocks(Color(0.84, 0.8, 0.72), Color(0.78, 0.74, 0.66), Color(0.6, 0.57, 0.5), Vector2(2.0, 1.0), 0.04)
	var yellow := _mat(Color(0.95, 0.72, 0.1), 0.5, 0.2)
	var dark := _mat(Color(0.12, 0.12, 0.13), 0.6)
	var red := _mat(Color(0.7, 0.18, 0.12), 0.6, 0.4)
	var glass := _mat(Color(0.3, 0.4, 0.5), 0.1, 0.4)
	# Block stacks where the pit floor is clear.
	var n := 0
	for _tries in 400:
		if n >= 14:
			break
		var x := rng.randf_range(80.0, 240.0)
		var z := rng.randf_range(-220.0, -60.0)
		if _road_clear(x, z) < 7.0 or absf(_ground_at(x, z) - y) > 1.5:
			continue
		var b := Basis(Vector3.UP, rng.randf() * PI)
		for lx in 3:
			for lz in 2:
				for ly in 1 + rng.randi() % 3:
					if rng.randf() < 0.2:
						continue
					_part(_box(Vector3(2.0, 1.1, 1.6)), cut, Transform3D(b, Vector3(x, y + 0.55 + ly * 1.12, z) + b * Vector3(-2.1 + lx * 2.1, 0, -0.85 + lz * 1.7)))
		n += 1
	# An excavator beside the old one's spot, arm raised over a pile.
	var ex := Vector3(100, y, -95)
	if _road_clear(ex.x, ex.z) > 4.0:
		var eb := Basis(Vector3.UP, 2.3)
		_part(_box(Vector3(4.6, 1.0, 5.6)), dark, Transform3D(eb, ex + Vector3(0, 0.5, 0)))
		_part(_box(Vector3(4.0, 2.0, 4.4)), yellow, Transform3D(eb, ex + Vector3(0, 2.2, 0)))
		_part(_box(Vector3(1.8, 1.8, 1.8)), glass, Transform3D(eb, ex + eb * Vector3(1.0, 3.8, -1.2)))
		var a0 := ex + eb * Vector3(-0.8, 3.0, -2.2)
		var a1 := a0 + eb * Vector3(0, 4.5, -4.0)
		var a2 := a1 + eb * Vector3(0, -4.0, -2.4)
		_beam(a0, a1, 0.45, yellow, 6)
		_beam(a1, a2, 0.35, yellow, 6)
		_part(_box(Vector3(1.8, 1.2, 1.2)), dark, Transform3D(eb, a2 + Vector3(0, -0.4, 0)))
	# A dump truck with a load of rubble.
	var tp := Vector3(122, y, -100)
	if _road_clear(tp.x, tp.z) > 4.0:
		var tb := Basis(Vector3.UP, 1.1)
		_part(_box(Vector3(3.4, 1.4, 4.0)), yellow, Transform3D(tb, tp + tb * Vector3(0, 2.4, -3.0)))
		_part(_box(Vector3(3.0, 1.2, 1.6)), glass, Transform3D(tb, tp + tb * Vector3(0, 3.6, -4.0)))
		_part(_box(Vector3(3.8, 2.0, 6.0)), yellow, Transform3D(tb, tp + tb * Vector3(0, 3.0, 2.0)))
		_part(_box(Vector3(3.4, 0.8, 5.4)), _mat(Color(0.6, 0.57, 0.52), 1.0), Transform3D(tb, tp + tb * Vector3(0, 4.2, 2.0)))
		for wz: float in [-3.0, 1.0, 3.6]:
			for wx: float in [-1.0, 1.0]:
				_part(_cyl(0.9, 0.7, 0.9, 12), dark, Transform3D(tb * Basis(Vector3.FORWARD, PI * 0.5), tp + tb * Vector3(wx * 1.8, 0.9, wz)))
	# The conveyor tower: a red steel lattice frame up to the rim.
	var base := Vector3(80, y, -110)
	var top_y := y + 26.0
	for cx: float in [-2.0, 2.0]:
		for cz: float in [-2.0, 2.0]:
			_beam(base + Vector3(cx, 0, cz), Vector3(base.x + cx, top_y, base.z + cz), 0.22, red, 6)
	var hh := y + 4.0
	while hh < top_y:
		for e in [[Vector3(-2, 0, -2), Vector3(2, 0, -2)], [Vector3(2, 0, -2), Vector3(2, 0, 2)], [Vector3(2, 0, 2), Vector3(-2, 0, 2)], [Vector3(-2, 0, 2), Vector3(-2, 0, -2)]]:
			_beam(Vector3(base.x, hh, base.z) + e[0], Vector3(base.x, hh, base.z) + e[1], 0.12, red, 4)
			_beam(Vector3(base.x, hh - 4.0, base.z) + e[0], Vector3(base.x, hh, base.z) + e[1], 0.08, red, 4)
		hh += 4.0
	_part(_box(Vector3(6.0, 3.0, 6.0)), red, Transform3D(Basis.IDENTITY, Vector3(base.x, top_y + 1.5, base.z)))


## A town shop: windows above, a lit shop window, a cornice.
func _dress_shop(bx: Transform3D, size: Vector3) -> void:
	var b := bx.basis
	var front := bx.origin + b.z * (size.z * 0.5)
	var base_y := bx.origin.y - size.y * 0.5
	var top_y := bx.origin.y + size.y * 0.5
	var glass := _mat(Color(0.2, 0.27, 0.36), 0.12, 0.45)
	var trim := _mat(Color(0.95, 0.93, 0.88), 0.6)
	_part(_box(Vector3(size.x - 3.0, 2.4, 0.06)), _mat(Color(1.0, 0.86, 0.6), 0.2, 0.0, 0.6), Transform3D(b, Vector3(front.x, base_y + 1.8, front.z) + b.z * 0.04))
	if size.y > 8.0:
		for c in 4:
			var p := Vector3(front.x, base_y + 6.2, front.z) + b.x * (-6.0 + c * 4.0)
			_part(_box(Vector3(1.4, 1.8, 0.06)), glass, Transform3D(b, p + b.z * 0.04))
			_part(_box(Vector3(1.8, 0.2, 0.25)), trim, Transform3D(b, p + b.z * 0.1 - Vector3(0, 1.0, 0)))
	_part(_box(Vector3(size.x + 0.6, 0.6, 0.8)), trim, Transform3D(b, Vector3(front.x, top_y - 0.2, front.z)))
