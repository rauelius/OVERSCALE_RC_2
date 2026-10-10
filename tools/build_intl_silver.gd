extends "res://tools/concept_kit.gd"
## Track: The International Silver Company (Meriden, CT), from the
## Connecticut track bible part 3. A factory that never stopped: the rail
## yard → the main bay (cranes, a cross belt) → the conveyor floor (a fast
## belt one side, a slow one the other) → the press room (three presses in
## rhythm: wait for the gap) → the foundry (furnaces, overhead crucibles,
## pours to one side of the road) → the polishing wing (narrow, dusty and
## slick, climbing) → out onto the loading dock and down the steep ramp →
## the yard sprint.
## Dressed from Rauel's concept (Oct 9): a red-brick silver works on a
## golden afternoon: tall arched windows glowing warm, slate roofs, a brick
## tower and chimneys, a lit skybridge over the yard, a river with a stone
## bridge and a weir below the rail yard, the town on the hills beyond,
## crates of giant spoons and forks, a crane swinging one over the road,
## the spoon conveyor up the wall, olive-green presses.
## Run: godot --headless --path . --script res://tools/build_intl_silver.gd

const Y := 0.4
const GY := 0.2
const DY := 6.0                                   # the loading dock
const RIVER := Vector2(168.0, 206.0)              # z of the banks
const FACTORY := [Vector3(70, 9.1, -100), Vector3(260, 18, 200)]   # x -60..200, z -200..0


func _configure() -> void:
	OUT = "res://scenes/tracks/intl_silver.tscn"
	TRACK_ID = "intl_silver"
	TRACK_NAME = "The International Silver Company"
	MUSIC = "silver"
	KILL_HEIGHT = -10.0
	GRID_X0 = -240.0
	GRID_Z0 = -340.0
	GRID_X1 = 380.0
	GRID_Z1 = 280.0
	TERRAIN_SURFACE = "asphalt"
	TERRAIN_PARAMS = {"volcano": Vector2(9999, 9999), "lake": Vector3(9999, 9999, 1),
		"gravel_zone": Vector4(-90, -215, 260, 160), "gravel": Color(0.4, 0.4, 0.41)}
	SKY = {"top": Color(0.4, 0.48, 0.6), "horizon": Color(0.75, 0.72, 0.68), "ground": Color(0.3, 0.28, 0.26), "saturation": 0.8}
	SUN = {"color": Color(1.0, 0.88, 0.7), "energy": 1.0, "rot": Vector3(-28, 230, 0)}
	LOOK = {"sky": "table_mountain_2_puresky", "warmth": 0.8, "nature": true, "min_sun": 26.0,
		"haze": 0.0008, "saturation": 1.2, "asphalt": Color(0.72, 0.72, 0.76), "asphalt_gain": 4.0}
	AMBIENT = 0.7
	FOG = {"color": Color(0.9, 0.8, 0.66), "density": 0.0007}
	CHECKPOINTS = ["start", "bay", "conveyor", "belt_end", "press", "press_out", "foundry", "foundry_out", "polish2", "dock", "yard_east"]
	PADS = [["yard", 0.0, 0.0], ["yard2", 0.0, 0.0], ["foundry_out", -10.0, 0.0]]
	ITEM_ROWS = [[0, 1, 0.5], [1, 2, 0.6], [6, 7, 0.4], [9, 10, 0.6]]
	AMBIENCE_SPOTS = [["Yard", Vector3(60, 0, 80)]]
	WIND_DB = -24.0
	ROAD_SIDE_COLOR = Color(0.4, 0.38, 0.36)


# ---------------------------------------------------------------- route
func _route() -> void:
	# Sector 1: the loading yard.
	_pt(-45, Y, 72, 18, 0, "grid")
	_pt(-15, Y, 72, 18, 0, "start")
	_pt(35, Y, 72, 18, 0, "yard")
	_pt(78, Y, 62, 16, 0, "")
	_pt(100, Y, 36, 14, 0, "")
	_pt(108, Y, 6, 13, 13, "bay_door")
	# Sector 2: the main bay. A cross belt carries you sideways.
	_pt(108, Y, -16, 14, 13, "bay")
	_pt(98, Y, -38, 15, 13, "")
	# Sector 3: the conveyor floor.
	_pt(80, Y, -50, 16, 13, "conveyor")
	_pt(40, Y, -50, 16, 13, "belts")
	_pt(0, Y, -50, 16, 13, "")
	_pt(-22, Y, -58, 14, 13, "belt_end")
	# Sector 4: the press room.
	_pt(-35, Y, -78, 13, 17, "press_in")
	_pt(-36, Y, -100, 13, 17, "press")
	_pt(-36, Y, -124, 13, 17, "")
	_pt(-34, Y, -145, 13, 17, "press_out")
	# Sector 5: the foundry.
	_pt(-18, Y, -166, 14, 13, "foundry_in")
	_pt(20, Y, -172, 15, 13, "foundry")
	_pt(60, Y, -162, 15, 13, "pour")
	_pt(100, Y, -172, 15, 13, "")
	_pt(128, Y, -162, 13, 13, "foundry_out")
	# Sector 6: the polishing wing: narrow, dusty, climbing to the dock.
	_pt(148, Y, -144, 10, 34, "polish")
	_pt(158, 2.0, -120, 10, 34, "")
	_pt(167, 3.6, -97, 10, 34, "polish2")
	_pt(177, 5.2, -77, 10, 34, "")
	_pt(190, DY, -62, 11, 34, "dock_in")
	# Sector 7: the loading dock, and the steep slick ramp down.
	_pt(206, DY, -52, 13, 17, "dock")
	_pt(216, DY, -36, 13, 17, "")
	_pt(218, 3.2, -14, 12, 34, "ramp")
	_pt(214, Y, 8, 13, 34, "ramp_out")
	# Sector 8: the yard sprint.
	_pt(200, Y, 42, 16, 0, "yard_east")
	_pt(160, Y, 92, 18, 0, "")
	_pt(100, Y, 104, 18, 0, "yard2")
	_pt(40, Y, 104, 18, 0, "")
	_pt(-20, Y, 100, 18, 0, "")
	_pt(-55, Y, 88, 18, 0, "")
	_close()


func _base_height(x: float, z: float) -> float:
	var h := GY + _noise(x, z) * 2.0 * smoothstep(30.0, 120.0, _rect_dist(x, z, Rect2(-90, -215, 350, 375)))
	# The river below the rail yard, and the hills (with the town) beyond.
	h -= 4.5 * (smoothstep(RIVER.x - 6.0, RIVER.x + 2.0, z) - smoothstep(RIVER.y - 2.0, RIVER.y + 6.0, z))
	h += smoothstep(RIVER.y + 15.0, RIVER.y + 90.0, z) * (26.0 + 14.0 * _noise(x * 0.6, z * 0.6))
	return h


func _ground_post(x: float, z: float, h: float, _dmin: float, _nearest: Dictionary) -> float:
	if _rect_dist(x, z, Rect2(-90, -215, 350, 375)) < 5.0:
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
	_factory()
	_yard()
	_main_bay()
	_conveyors()
	_presses()
	_foundry()
	_polishing()
	_dock()
	_trees(150, GRID_X0, GRID_Z0, GRID_X1, GRID_Z1, func(x, z, _gy): return _rect_dist(x, z, Rect2(-90, -215, 350, 375)) > 6.0 and _road_clear(x, z) > 8.0 and (z < RIVER.x - 8.0 or z > RIVER.y + 8.0) and absf(z - 136.0) > 12.0, _root, Color(0.22, 0.4, 0.16), Color(0.36, 0.52, 0.2), 8.0)
	_concept()


func _wall(node_name: String, a: Vector2, b: Vector2, h: float, mat: Material, parent: Node, thick := 1.0, y0 := GY) -> void:
	var length := a.distance_to(b)
	var n := maxi(1, ceili(length))
	var dir := (b - a) / length
	var run_start := -1
	for i in n + 1:
		var open := true
		if i < n:
			var m := a + dir * (float(i) + 0.5) * (length / n)
			open = _road_clear(m.x, m.y) < 0.8
		if not open and run_start < 0:
			run_start = i
		elif open and run_start >= 0:
			var p0 := a + dir * float(run_start) * (length / n)
			var p1 := a + dir * float(i) * (length / n)
			var mid := (p0 + p1) * 0.5
			_solid_box(node_name, Vector3(thick, h, p0.distance_to(p1)), Transform3D(Basis.looking_at(Vector3(dir.x, 0, dir.y), Vector3.UP), Vector3(mid.x, y0 + h * 0.5, mid.y)), mat, parent)
			run_start = -1


func _belt_mat(dir: Vector3, speed: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/belt.gdshader")
	m.set_shader_parameter("dir", dir)
	m.set_shader_parameter("speed", speed)
	return m


# ---- the building
func _factory() -> void:
	var g := _group("Factory")
	var brick := _brick_m
	_hull("Shell", FACTORY, brick, g, [], 7.5, false)
	var c: Vector3 = FACTORY[0]
	var s: Vector3 = FACTORY[1]
	# The name, the smokestacks (windows, roofs and the rest: _concept).
	_label("THE INTERNATIONAL SILVER COMPANY", Vector3(40, 20.2, 1.3), Vector3(0, 0, 1), 300, Color(0.95, 0.9, 0.78), g)
	_label("EST. 1898  -  MERIDEN, CONN.", Vector3(40, 18.9, 1.3), Vector3(0, 0, 1), 90, Color(0.9, 0.84, 0.7), g)
	for i in 3:
		var p := Vector3(-20.0 + i * 45.0, 18.0, -150.0)
		_own(_mi("Stack", _cyl(3.0, 34.0, 2.4, 16), brick, Transform3D(Basis.IDENTITY, p + Vector3(0, 17.0, 0))), g)
		for k in 3:
			_part(_cyl(3.25 - k * 0.2, 0.8, 3.25 - k * 0.2, 16), _stone_m, Transform3D(Basis.IDENTITY, p + Vector3(0, 6.0 + k * 11.0, 0)))
		_part(_cyl(2.9, 1.4, 2.6, 16), _stone_m, Transform3D(Basis.IDENTITY, p + Vector3(0, 34.2, 0)))
		var smoke := Weapons.puffs(Color(0.4, 0.4, 0.42), 30, 6.0, 2.5)
		smoke.direction = Vector3(0.3, 1, 0)
		smoke.initial_velocity_min = 2.0
		smoke.initial_velocity_max = 4.0
		smoke.gravity = Vector3(0.6, 0.4, 0)
		_emitter("Smoke", smoke, p + Vector3(0, 35.0, 0), g)
	# The rooms inside.
	var inner := _brick_in
	for w in [[Vector2(-60, -70), Vector2(135, -70)], [Vector2(-10, -150), Vector2(-10, -70)], [Vector2(-60, -150), Vector2(135, -150)],
			[Vector2(135, -200), Vector2(135, -40)], [Vector2(135, -40), Vector2(200, -40)]]:
		_wall("Wall", w[0], w[1], 17.5, inner, g)


# ---- Sector 1: the yard
func _yard() -> void:
	var g := _group("Yard")
	var rail := _mat(Color(0.45, 0.42, 0.4), 0.4, 0.7)
	var tie := _mat(Color(0.3, 0.22, 0.15), 0.9)
	for z in [130.0, 142.0]:
		for s: float in [-0.75, 0.75]:
			_own(_mi("Rail", _box(Vector3(560, 0.2, 0.15)), rail, Transform3D(Basis.IDENTITY, Vector3(70, GY + 0.25, z + s))), g)
		var ties: Array = []
		for i in 280:
			ties.append(Transform3D(Basis.IDENTITY, Vector3(-210.0 + i * 2.0, GY + 0.08, z)))
		_scatter("Ties", _box(Vector3(0.4, 0.15, 2.6)), tie, ties, [], g)
	var car_cols := [Color(0.5, 0.2, 0.15), Color(0.25, 0.3, 0.35), Color(0.55, 0.45, 0.2)]
	for i in 7:
		var p := Vector3(-140.0 + i * 26.0, GY, 130.0 if i % 2 == 0 else 142.0)
		_solid_box("Boxcar%d" % i, Vector3(22.0, 6.0, 4.2), Transform3D(Basis.IDENTITY, p + Vector3(0, 4.0, 0)), _mat(car_cols[i % 3], 0.85), g)
		_own(_mi("Wheels", _box(Vector3(20.0, 1.0, 3.0)), _mat(Color(0.1, 0.1, 0.1), 0.7), Transform3D(Basis.IDENTITY, p + Vector3(0, 0.6, 0))), g)
	# Pallets, rusted trailers, old signs; a forklift going back and forth.
	var wood := _mat(Color(0.55, 0.42, 0.28), 0.9)
	for i in 30:
		var p := Vector3(rng.randf_range(-80, 250), GY, rng.randf_range(10, 120))
		if _road_clear(p.x, p.z) < 3.0:
			continue
		var stack := rng.randi_range(1, 4)
		for k in stack:
			_own(_mi("Pallet", _box(Vector3(2.4, 0.3, 2.4)), wood, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.2, 0.2)), p + Vector3(0, 0.15 + k * 0.32, 0))), g)
	for i in 3:
		var p := Vector3(-70.0 + i * 120.0, GY, 18.0 if i != 1 else 120.0)
		if _road_clear(p.x, p.z) < 8.0:
			continue
		_solid_box("Trailer", Vector3(14.0, 4.0, 3.2), Transform3D(Basis(Vector3.UP, 0.1 * i), p + Vector3(0, 2.6, 0)), _mat(Color(0.5, 0.35, 0.25), 0.95), g)
	var fl := Node3D.new()
	fl.name = "Forklift"
	fl.set_script(load("res://scripts/mover.gd"))
	fl.set("from", Vector3(140, GY, 22))
	fl.set("to", Vector3(170, GY, 22))
	fl.set("speed", 3.0)
	fl.set("pause", 2.0)
	fl.set("radius", 1.6)
	var body := Node3D.new()
	body.add_child(_mi("Body", _box(Vector3(2.0, 1.6, 3.0)), _mat(Color(0.95, 0.7, 0.1), 0.6), Transform3D(Basis.IDENTITY, Vector3(0, 1.0, 0))))
	body.add_child(_mi("Mast", _box(Vector3(1.4, 3.5, 0.2)), _mat(Color(0.2, 0.2, 0.2), 0.5, 0.5), Transform3D(Basis.IDENTITY, Vector3(0, 1.9, -1.6))))
	fl.add_child(body)
	_own(fl, g)
	var sign_p := Vector3(-30, GY, 46)
	if _road_clear(sign_p.x, sign_p.z) > 3.0:
		_own(_mi("OldSign", _box(Vector3(8.0, 3.0, 0.3)), _mat(Color(0.75, 0.7, 0.55), 0.8), Transform3D(Basis(Vector3.FORWARD, 0.08), sign_p + Vector3(0, 4.0, 0))), g)
		_label("SHIPPING & RECEIVING", sign_p + Vector3(0, 4.0, 0.2), Vector3(0, 0, 1), 46, Color(0.4, 0.15, 0.1), g)


# ---- Sector 2: the main bay
func _main_bay() -> void:
	var g := _group("MainBay")
	var steel := _mat(Color(0.45, 0.45, 0.46), 0.5, 0.6)
	var yellow := _mat(Color(0.9, 0.7, 0.1), 0.5, 0.3)
	# Gantry cranes running along the bay, trolleys going back and forth.
	for i in 3:
		var x := -40.0 + i * 70.0
		_own(_mi("CraneBeam", _box(Vector3(2.0, 1.5, 68.0)), yellow, Transform3D(Basis.IDENTITY, Vector3(x, 15.5, -35))), g)
		var tr := Node3D.new()
		tr.name = "Trolley%d" % i
		tr.set_script(load("res://scripts/mover.gd"))
		tr.set("from", Vector3(x, 14.0, -6))
		tr.set("to", Vector3(x, 14.0, -64))
		tr.set("speed", 4.0 + i)
		tr.set("pause", 1.5)
		tr.set("radius", 0.1)
		var tb := Node3D.new()
		tb.add_child(_mi("Trolley", _box(Vector3(3.0, 1.4, 3.0)), steel))
		tb.add_child(_mi("Hook", _cyl(0.08, 6.0, -1.0, 4), steel, Transform3D(Basis.IDENTITY, Vector3(0, -3.6, 0))))
		tb.add_child(_mi("Load", _box(Vector3(3.0, 1.2, 3.0)), _mat(Color(0.75, 0.76, 0.78), 0.3, 0.8), Transform3D(Basis.IDENTITY, Vector3(0, -7.0, 0))))
		tr.add_child(tb)
		_own(tr, g)
	# Pipes and ducts, hanging lights.
	for i in 5:
		_own(_mi("Duct", _cyl(0.9, 190.0, -1.0, 10), steel, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(37, 13.0 + (i % 2) * 1.5, -8.0 - i * 13.0))), g)
	for i in 8:
		_light("BayLight%d" % i, Vector3(-40.0 + (i % 4) * 50.0, 12.0, -20.0 - (i / 4) * 30.0), Color(1.0, 0.92, 0.75), 1.6, 34.0, g)
	# The cross belt in the bay: it carries you to the right.
	var f := _frame(_nd("bay"))
	var right: Vector3 = f[2]
	var cv := Area3D.new()
	cv.name = "CrossBelt"
	cv.set_script(load("res://scripts/conveyor.gd"))
	cv.set("size", Vector3(_width_at(_nd("bay")) + 4.0, 2.0, 6.0))
	cv.set("direction", right)
	cv.set("belt_speed", 5.0)
	cv.transform = Transform3D(Basis.looking_at(f[1], Vector3.UP), f[0])
	_own(cv, g)
	_own(_mi("CrossBeltMesh", _box(Vector3(_width_at(_nd("bay")) + 6.0, 0.08, 6.0)), _belt_mat(right, 5.0), Transform3D(Basis.looking_at(f[1], Vector3.UP), (f[0] as Vector3) + Vector3(0, 0.05, 0))), g)
	# Machines idle in the corners: lathes, crates of flatware.
	for i in 14:
		var p := Vector3(rng.randf_range(-55, 130), GY, rng.randf_range(-66, -4))
		if _road_clear(p.x, p.z) < 4.0:
			continue
		var s := Vector3(rng.randf_range(2.5, 6), rng.randf_range(2, 4), rng.randf_range(2.5, 6))
		_solid_box("Machine", s, Transform3D(Basis.IDENTITY, p + Vector3(0, s.y * 0.5, 0)), _mat(Color(0.35, 0.42, 0.38), 0.6, 0.4), g)
	_sfx_loop("BayMachines", "res://assets/sfx/mill_loop.wav", Vector3(40, 4, -35), -6.0, 50.0, g)
	_audio_zone("BayEcho", Vector3(37, 8, -35), Vector3(195, 16, 70), ["echo"], g)


# ---- Sector 3: the conveyor floor
func _conveyors() -> void:
	var g := _group("Conveyors")
	var d0 := _nd("conveyor", 4.0)
	var d1 := _nd("belt_end", -14.0)
	var f0 := _frame(d0)
	var f1 := _frame(d1)
	var along: Vector3 = (f1[0] as Vector3) - (f0[0] as Vector3)
	var length := along.length()
	var fwd := along.normalized()
	var right: Vector3 = fwd.cross(Vector3.UP).normalized()
	var mid: Vector3 = ((f0[0] as Vector3) + (f1[0] as Vector3)) * 0.5
	var hw := _width_at(d0) * 0.5
	# Right half runs with you (fast, green); left half against you (slow,
	# red) - until the BeltSwitch swaps them, now and then, mid-race.
	for spec in [[1.0, 1.0, 9.0], [-1.0, -1.0, 5.0]]:
		var side := float(spec[0])
		var dir := fwd * float(spec[1])
		var c := mid + right * side * hw * 0.5
		var cv := Area3D.new()
		cv.name = "BeltA" if side > 0.0 else "BeltB"
		cv.set_script(load("res://scripts/conveyor.gd"))
		cv.set("size", Vector3(hw - 0.4, 2.0, length))
		cv.set("direction", dir)
		cv.set("belt_speed", float(spec[2]))
		cv.transform = Transform3D(Basis.looking_at(fwd, Vector3.UP), c)
		_own(cv, g)
		_own(_mi("BeltMeshA" if side > 0.0 else "BeltMeshB", _box(Vector3(hw - 0.4, 0.08, length)), _belt_mat(dir, float(spec[2])), Transform3D(Basis.looking_at(fwd, Vector3.UP), c + Vector3(0, 0.05, 0))), g)
	var sw := Node.new()
	sw.name = "BeltSwitch"
	sw.set_script(load("res://scripts/belt_switch.gd"))
	var bp: Array[NodePath] = [NodePath("../BeltA"), NodePath("../BeltB")]
	var mp: Array[NodePath] = [NodePath("../BeltMeshA"), NodePath("../BeltMeshB")]
	sw.set("belts", bp)
	sw.set("meshes", mp)
	sw.set("forward", fwd)
	_own(sw, g)
	_own(_mi("Divider", _box(Vector3(0.4, 0.1, length)), _mat(Color(0.95, 0.75, 0.1), 0.5, 0.0, 0.4), Transform3D(Basis.looking_at(fwd, Vector3.UP), mid + Vector3(0, 0.08, 0))), g)
	# More belts crossing the hall overhead and beside the road, carrying
	# trays of silverware.
	for k in 3:
		var z := -20.0 - k * 14.0
		var a := Vector3(-55, 5.0 + k * 1.5, z)
		var b := Vector3(130, 5.0 + k * 1.5, z)
		if k == 2:
			continue
		_own(_mi("HighBelt", _box(Vector3(185, 0.3, 3.0)), _belt_mat(Vector3(1 if k % 2 == 0 else -1, 0, 0), 3.0), Transform3D(Basis.IDENTITY, (a + b) * 0.5)), g)
		for s: float in [-1.0, 1.0]:
			_own(_mi("HighBeltRail", _box(Vector3(185, 0.4, 0.2)), _mat(Color(0.4, 0.4, 0.42), 0.4, 0.7), Transform3D(Basis.IDENTITY, (a + b) * 0.5 + Vector3(0, 0.2, s * 1.6))), g)
		for i in 12:
			var p := a.lerp(b, (i + 0.5) / 12.0) + Vector3(0, 0.35, 0)
			if i % 2 == 0:
				_spoon(Transform3D(Basis(Vector3.UP, PI * 0.5), p), 1.0)
			else:
				_fork(Transform3D(Basis(Vector3.UP, PI * 0.5), p), 1.0)
	_sign_post("GREEN FAST · RED SLOW", mid + right * (hw + 2.0) - fwd * length * 0.45, -fwd, g)


func _sign_post(text: String, pos: Vector3, facing: Vector3, g: Node) -> void:
	_own(_mi("Post", _cyl(0.12, 3.0, -1.0, 6), _mat(Color(0.3, 0.3, 0.3), 0.5, 0.5), Transform3D(Basis.IDENTITY, pos + Vector3(0, 1.5, 0))), g)
	_own(_mi("Board", _box(Vector3(maxf(3.6, text.length() * 0.5), 1.0, 0.1)), _mat(Color(0.95, 0.75, 0.1), 0.5), Transform3D(Basis.looking_at(-facing, Vector3.UP), pos + Vector3(0, 3.2, 0))), g)
	_label(text, pos + Vector3(0, 3.2, 0) + facing * 0.08, facing, 44, Color(0.05, 0.05, 0.05), g)


# ---- Sector 4: the press room
func _presses() -> void:
	var g := _group("PressRoom")
	var d0 := _nd("press_in", 10.0)
	var d1 := _nd("press_out", -6.0)
	for i in 3:
		var d := lerpf(d0, d1, float(i) / 2.0)
		var f := _frame(d)
		var pr := Node3D.new()
		pr.name = "Press%d" % i
		pr.set_script(load("res://scripts/press.gd"))
		pr.set("span", _width_at(d) + 1.0)
		# A green wave: each press opens a beat after the one before.
		pr.set("phase", fposmod(-float(i) * 0.27, 1.0))
		pr.set("period", 4.0)
		pr.set("frame_color", Color(0.4, 0.43, 0.22))
		pr.set("warn", 0.7)
		pr.transform = Transform3D(Basis.looking_at(Vector3(f[1].x, 0, f[1].z).normalized(), Vector3.UP), f[0])
		_own(pr, g)
	for i in 3:
		_light("PressLight%d" % i, _frame(lerpf(d0, d1, (i + 0.5) / 3.0))[0] + Vector3(6, 12, 0), Color(1.0, 0.85, 0.7), 1.6, 26.0, g)
	_sfx_loop("PressRoar", "res://assets/sfx/mill_loop.wav", _frame((d0 + d1) * 0.5)[0] + Vector3(0, 6, 0), -4.0, 30.0, g)
	_audio_zone("PressEcho", Vector3(-35, 8, -110), Vector3(50, 16, 80), ["echo"], g)


# ---- Sector 5: the foundry
func _foundry() -> void:
	var g := _group("Foundry")
	var glow := _mat(Color(1.0, 0.45, 0.1), 0.4, 0.0, 4.0)
	var dark := _mat(Color(0.18, 0.16, 0.15), 0.8, 0.4)
	# Furnaces along the walls, mouths glowing.
	for i in 6:
		var x := -40.0 + i * 30.0
		for s: float in [-1.0, 1.0]:
			var z := -175.0 + s * 20.0
			var p := Vector3(x, GY, z)
			if _road_clear(p.x, p.z) < 6.0:
				continue
			_solid_box("Furnace", Vector3(10, 10, 8), Transform3D(Basis.IDENTITY, p + Vector3(0, 5, 0)), dark, g)
			_own(_mi("Mouth", _box(Vector3(5, 3, 0.3)), glow, Transform3D(Basis.IDENTITY, p + Vector3(0, 3, -s * 4.1))), g)
	for i in 6:
		_light("FurnaceGlow%d" % i, Vector3(-40.0 + i * 30.0, 6.0, -175.0), Color(1.0, 0.5, 0.15), 2.6, 28.0, g)
	# Overhead crucibles on a track, moving molten metal across.
	for i in 2:
		var cr := Node3D.new()
		cr.name = "Crucible%d" % i
		cr.set_script(load("res://scripts/mover.gd"))
		cr.set("from", Vector3(-20.0 + i * 70.0, 13.0, -192))
		cr.set("to", Vector3(-20.0 + i * 70.0, 13.0, -154))
		cr.set("speed", 3.0)
		cr.set("pause", 2.0)
		cr.set("radius", 0.1)
		var cb := Node3D.new()
		cb.add_child(_mi("Pot", _cyl(2.2, 3.0, 1.6, 12), dark))
		cb.add_child(_mi("Melt", _cyl(2.0, 0.2, -1.0, 12), glow, Transform3D(Basis.IDENTITY, Vector3(0, 1.45, 0))))
		cr.add_child(cb)
		_own(cr, g)
	# The pours: molten metal coming down on one side of the road at a time
	# (the AI takes the other side).
	var k := 0
	for spec in [["foundry", 6.0, -1.0, 0.0], ["pour", 0.0, 1.0, 0.5], ["pour", 24.0, -1.0, 0.25]]:
		var d := _nd(spec[0], float(spec[1]))
		var f := _frame(d)
		var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * float(spec[2]) * (_width_at(d) * 0.25)
		var pour := Node3D.new()
		pour.name = "Pour%d" % k
		pour.set_script(load("res://scripts/fire_jet.gd"))
		pour.set("blocking", false)
		pour.set("radius", 2.6)
		pour.set("height", 7.0)
		pour.set("period", 4.0)
		pour.set("burn", 1.6)
		pour.set("phase", float(spec[3]))
		pour.position = p
		_own(pour, g)
		# The ladle above it.
		_own(_mi("Ladle", _cyl(1.8, 2.0, 1.2, 12), dark, Transform3D(Basis(Vector3.FORWARD, 0.5), p + Vector3(0, 10.0, 0))), g)
		k += 1
	# Hot spots: molten splashes off the line.
	for i in 12:
		var d := rng.randf_range(_nd("foundry_in"), _nd("foundry_out"))
		var f := _frame(d)
		var side := -1.0 if i % 2 == 0 else 1.0
		_own(_mi("Splash", _cyl(rng.randf_range(0.4, 1.0), 0.05, -1.0, 10), glow, Transform3D(Basis.IDENTITY, (f[0] as Vector3) + (f[2] as Vector3) * side * (_width_at(d) * 0.5 + 1.5) + Vector3(0, 0.05, 0))), g)
	_sfx_loop("FurnaceRoar", "res://assets/sfx/fire_loop.wav", Vector3(50, 4, -175), -6.0, 50.0, g)


# ---- Sector 6: the polishing wing
func _polishing() -> void:
	var g := _group("Polishing")
	var steel := _mat(Color(0.82, 0.84, 0.88), 0.15, 0.95)
	var green := _mat(Color(0.25, 0.4, 0.35), 0.6, 0.3)
	var d := _nd("polish", 4.0)
	var k := 0
	while d < _nd("dock_in", -4.0):
		var f := _frame(d)
		for s: float in [-1.0, 1.0]:
			var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * s * (_width_at(d) * 0.5 + 2.8)
			if _road_clear(p.x, p.z) < 1.5:
				continue
			var base_y := maxf(p.y - 0.4, GY)
			_solid_box("Polisher%d" % k, Vector3(2.4, 2.4, 3.0), Transform3D(Basis.looking_at(f[1], Vector3.UP), Vector3(p.x, base_y + 1.2, p.z)), green, g)
			var wheel := Node3D.new()
			wheel.name = "Wheel%d" % k
			wheel.set_script(load("res://scripts/spinner.gd"))
			wheel.set("axis", Vector3.RIGHT)
			wheel.set("speed", 3.0)
			wheel.transform = Transform3D(Basis.looking_at(f[1], Vector3.UP), Vector3(p.x, base_y + 3.0, p.z))
			wheel.add_child(_mi("Disc", _cyl(1.0, 0.3, -1.0, 16), steel, Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3.ZERO)))
			_own(wheel, g)
			# Finished pieces gleaming on the racks.
			_own(_mi("Teapot", _sphere(0.5, 10), steel, Transform3D(Basis.IDENTITY, Vector3(p.x, base_y + 2.7, p.z) + (f[1] as Vector3) * 1.0)), g)
			k += 1
		d += 7.0
	for i in 5:
		_light("PolishLight%d" % i, _frame(lerpf(_nd("polish"), _nd("dock_in"), (i + 0.5) / 5.0))[0] + Vector3(0, 8, 0), Color(0.85, 0.9, 1.0), 1.8, 18.0, g)
	_sfx_loop("Polishers", "res://assets/sfx/buzz_loop.wav", _frame(_nd("polish2"))[0] + Vector3(0, 3, 0), -10.0, 22.0, g)
	# The walls close in.
	_corridor("PolishWalls", _nd("polish", 2.0), _nd("dock_in", -2.0), 7.0, _brick_in, g, 4.2)


# ---- Sector 7: the loading dock
func _dock() -> void:
	var g := _group("Dock")
	var concrete := _mat(Color(0.55, 0.54, 0.5), 0.9)
	_solid_box("DockSlab", Vector3(34, DY - GY, 50), Transform3D(Basis.IDENTITY, Vector3(217, GY + (DY - GY) * 0.5 - 0.35, -60)), concrete, g)
	for i in 5:
		var p := Vector3(225.0, DY, -82.0 + i * 8.0)
		if _road_clear(p.x, p.z) < 3.0:
			continue
		_solid_box("Container", Vector3(5.0, 5.0, 7.0), Transform3D(Basis.IDENTITY, p + Vector3(0, 2.5, 0)), _mat(FUN[i % FUN.size()].darkened(0.4), 0.8, 0.3), g)
	for i in 4:
		if _road_clear(200.4, -90.0 + i * 9.0) < 3.5:
			continue   # (the road comes in through this bay)
		_own(_mi("BayDoor", _box(Vector3(0.3, 5.0, 6.0)), _mat(Color(0.5, 0.52, 0.55), 0.6, 0.5), Transform3D(Basis.IDENTITY, Vector3(200.4, DY + 2.5, -90.0 + i * 9.0))), g)
	_label("DOCK 4", Vector3(200.6, DY + 6.0, -72), Vector3(1, 0, 0), 80, Color(0.95, 0.85, 0.2), g)
	_sign_post("SLOW - RAMP", _beside("dock", 10.0, 8.0), Vector3(0, 0, -1), g)


# ================================================================ the concept
var _brick_m: ShaderMaterial
var _brick_in: ShaderMaterial
var _stone_m: ShaderMaterial
var _slate_m: ShaderMaterial
var _win_lo: ShaderMaterial
var _win_hi: ShaderMaterial
var _iron_m: StandardMaterial3D
var _chrome: StandardMaterial3D
var _crate_m: StandardMaterial3D
var _lampglow: StandardMaterial3D
var _yellow_m: StandardMaterial3D
var _water_m: ShaderMaterial
var _fall_m: ShaderMaterial
var _lamps := 0


func _concept_mats() -> void:
	_brick_m = _blocks(Color(0.66, 0.31, 0.22), Color(0.52, 0.24, 0.17), Color(0.74, 0.68, 0.6), Vector2(1.3, 0.5), 0.07)
	_brick_in = _blocks(Color(0.56, 0.3, 0.23), Color(0.46, 0.24, 0.19), Color(0.6, 0.55, 0.5), Vector2(1.3, 0.5), 0.07)
	_stone_m = _blocks(Color(0.74, 0.7, 0.62), Color(0.62, 0.58, 0.52), Color(0.45, 0.42, 0.38), Vector2(2.4, 1.0), 0.06)
	_slate_m = _blocks(Color(0.27, 0.29, 0.33), Color(0.22, 0.24, 0.28), Color(0.14, 0.15, 0.17), Vector2(0.9, 0.5), 0.05)
	_win_lo = ShaderMaterial.new()
	_win_lo.shader = load("res://shaders/window_arch.gdshader")
	_win_lo.set_shader_parameter("aspect", 9.0 / 5.4)
	_win_lo.set_shader_parameter("warm", Color(1.0, 0.62, 0.26))
	_win_lo.set_shader_parameter("glow", 0.95)
	_win_hi = _win_lo.duplicate() as ShaderMaterial
	_win_hi.set_shader_parameter("aspect", 5.6 / 5.4)
	_iron_m = _mat(Color(0.1, 0.1, 0.11), 0.45, 0.6)
	_chrome = _mat(Color(0.86, 0.87, 0.9), 0.18, 0.9)
	_crate_m = _tex_mat(Color(0.82, 0.62, 0.4), "planks", 0.25, 0.85)
	_lampglow = _mat(Color(1.0, 0.8, 0.5), 0.3, 0.0, 4.0)
	_yellow_m = _mat(Color(0.95, 0.72, 0.1), 0.5, 0.3)
	_rope = _mat(Color(0.12, 0.11, 0.1), 0.5, 0.7)
	_water_m = ShaderMaterial.new()
	_water_m.shader = load("res://shaders/water.gdshader")
	_water_m.set_shader_parameter("shallow", Color(0.25, 0.62, 0.7))
	_water_m.set_shader_parameter("deep", Color(0.06, 0.3, 0.42))
	_fall_m = ShaderMaterial.new()
	_fall_m.shader = load("res://shaders/falling_water.gdshader")


func _concept() -> void:
	var g := _group("Concept")
	var x0: float = FACTORY[0].x - FACTORY[1].x * 0.5
	var x1: float = FACTORY[0].x + FACTORY[1].x * 0.5
	var z0: float = FACTORY[0].z - FACTORY[1].z * 0.5
	var z1: float = FACTORY[0].z + FACTORY[1].z * 0.5
	var top: float = FACTORY[0].y + FACTORY[1].y * 0.5
	_facade(Vector2(x0, z1), Vector2(x1, z1), Vector2(0, 1), top)
	_facade(Vector2(x1, z1), Vector2(x1, z0), Vector2(1, 0), top)
	_facade(Vector2(x0, z0), Vector2(x0, z1), Vector2(-1, 0), top)
	_facade(Vector2(x1, z0), Vector2(x0, z0), Vector2(0, -1), top)
	_roofs(x0, x1, z0, z1, top)
	_tower(Vector3(x0 + 8.0, GY, z1 - 8.0), g)
	_annex_and_bridge(g)
	_river(g)
	_town(g)
	_yard_dress(g)
	_crane(Vector3(62, GY, 121), Vector3(62, 0, 98))
	_spoon_conveyor()
	_inside_dress(g)
	_dock_dress(g)
	_flush_parts(g)


## One brick wall of the works from a to b (the wall plane), `out` its
## outward normal: pilasters, two rows of arched windows (tall below), stone
## sills, a plinth and a cornice, gooseneck lamps.
func _facade(a: Vector2, b: Vector2, out: Vector2, top: float) -> void:
	var length := a.distance_to(b)
	var along := (b - a) / length
	var o3 := Vector3(out.x, 0, out.y)
	var a3 := Vector3(along.x, 0, along.y)
	var bas := Basis(a3, Vector3.UP, o3)
	var bays := int(length / 9.0)
	var bw := length / bays
	for i in bays + 1:
		var c := a + along * i * bw
		if _road_clear(c.x + out.x * 0.85, c.y + out.y * 0.85) < 0.8:
			continue   # (not in the doorway the road comes through)
		_part(_box(Vector3(1.3, top - GY, 0.7)), _brick_m, Transform3D(bas, Vector3(c.x, (top + GY) * 0.5, c.y) + o3 * 0.85))
	for i in bays:
		var c := a + along * (i + 0.5) * bw
		var w := Vector3(c.x, GY, c.y) + o3 * 0.56
		# Where the road comes through the wall, a big door, no windows.
		if _road_clear(c.x + out.x * 1.5, c.y + out.y * 1.5) < 4.0:
			_part(_box(Vector3(bw - 1.2, 1.2, 0.8)), _stone_m, Transform3D(bas, w + Vector3(0, 9.6, 0) + o3 * 0.3))
			continue
		var q := QuadMesh.new()
		q.size = Vector2(5.4, 9.0)
		_part(q, _win_lo, Transform3D(bas, w + Vector3(0, 1.6 + 4.5, 0)))
		var q2 := QuadMesh.new()
		q2.size = Vector2(5.4, 5.6)
		_part(q2, _win_hi, Transform3D(bas, w + Vector3(0, 10.4 + 2.8, 0)))
		for y: float in [1.45, 10.25]:
			_part(_box(Vector3(6.2, 0.35, 0.6)), _stone_m, Transform3D(bas, w + Vector3(0, y, 0) + o3 * 0.2))
		# Gooseneck lamps over the lower windows, every other bay.
		if i % 2 == 0:
			var lp := w + Vector3(0, 11.2 + 4.6, 0) + o3 * 0.2
			_beam(lp, lp + o3 * 1.4 + Vector3(0, 0.4, 0), 0.08, _iron_m, 5)
			_part(_cyl(0.25, 0.5, 0.75, 10), _iron_m, Transform3D(Basis.IDENTITY, lp + o3 * 1.5 + Vector3(0, 0.15, 0)))
			_part(_sphere(0.24, 8), _lampglow, Transform3D(Basis.IDENTITY, lp + o3 * 1.5 - Vector3(0, 0.05, 0)))
			if _lamps < 16 and out.y > 0.5:
				var l := _light("WallLamp%d" % _lamps, lp + o3 * 1.6 - Vector3(0, 0.6, 0), Color(1.0, 0.78, 0.5), 1.2, 12.0, _root)
				l.shadow_enabled = false
				_lamps += 1
	# Plinth and cornice along the whole wall.
	# (The plinth stops either side of a doorway the road comes through: it
	# ran straight across it.)
	var runs: Array = []
	var r0 := -0.7
	var t := -0.7
	while t <= length + 0.7:
		var cpt := a + along * t + out * 0.9
		if _road_clear(cpt.x, cpt.y) < 0.6:
			if t - r0 > 0.5:
				runs.append([r0, t])
			r0 = t + 1.0
		t += 1.0
	if length + 0.7 - r0 > 0.5:
		runs.append([r0, length + 0.7])
	for run: Array in runs:
		var rm := a + along * (float(run[0]) + float(run[1])) * 0.5
		_part(_box(Vector3(float(run[1]) - float(run[0]), 1.4, 0.9)), _stone_m, Transform3D(bas, Vector3(rm.x, GY + 0.7, rm.y) + o3 * 0.9))
	var mid := (a + b) * 0.5
	_part(_box(Vector3(length + 2.0, 0.9, 1.6)), _stone_m, Transform3D(bas, Vector3(mid.x, top - 0.2, mid.y) + o3 * 1.0))
	var k := 0.0
	while k < length:
		var c := a + along * k
		_part(_box(Vector3(0.6, 0.6, 0.7)), _stone_m, Transform3D(bas, Vector3(c.x, top - 1.0, c.y) + o3 * 0.75))
		k += 2.2


## Long slate roofs over the works, ridges along X, with a row of lit
## monitor windows on the ridges.
func _roofs(x0: float, x1: float, z0: float, z1: float, top: float) -> void:
	var n := 5
	var dz := (z1 - z0) / n
	for i in n:
		var cz := z0 + (i + 0.5) * dz
		var pr := PrismMesh.new()
		pr.size = Vector3(dz + 1.6, 9.0, x1 - x0 + 1.6)
		_part(pr, _slate_m, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3((x0 + x1) * 0.5, top + 4.5, cz)))
		# The monitor on the ridge: a lit strip.
		_part(_box(Vector3(x1 - x0 - 30.0, 2.2, 3.0)), _brick_m, Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, top + 9.2, cz)))
		_part(_box(Vector3(x1 - x0 - 31.0, 1.2, 3.1)), _mat(Color(1.0, 0.75, 0.42), 0.4, 0.0, 1.6), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, top + 9.2, cz)))
		_part(_box(Vector3(x1 - x0 - 29.0, 0.4, 4.0)), _slate_m, Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, top + 10.4, cz)))


## The brick tower at the front corner: arched windows, a slate pyramid.
func _tower(base: Vector3, _g: Node) -> void:
	var w := 14.0
	var h := 44.0
	_part(_box(Vector3(w, h, w)), _brick_m, Transform3D(Basis.IDENTITY, base + Vector3(0, h * 0.5, 0)))
	for side in 4:
		var n := Vector3(sin(side * PI * 0.5), 0, cos(side * PI * 0.5))
		var bas := Basis(n.cross(Vector3.UP) * -1.0, Vector3.UP, n)
		for fl in 3:
			var q := QuadMesh.new()
			q.size = Vector2(3.4, 5.6)
			_part(q, _win_hi, Transform3D(bas, base + n * (w * 0.5 + 0.06) + Vector3(0, 22.0 + fl * 7.0, 0)))
		_part(_box(Vector3(w + 1.4, 1.0, 1.0)), _stone_m, Transform3D(bas, base + n * (w * 0.5 + 0.2) + Vector3(0, h - 0.5, 0)))
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = w * 0.78
	cone.height = 12.0
	cone.radial_segments = 4
	_part(cone, _slate_m, Transform3D(Basis(Vector3.UP, PI * 0.25), base + Vector3(0, h + 6.0, 0)))
	_part(_cyl(0.12, 6.0, 0.12, 6), _iron_m, Transform3D(Basis.IDENTITY, base + Vector3(0, h + 14.5, 0)))


## A brick annex across the yard and the lit skybridge to it over the road.
func _annex_and_bridge(g: Node) -> void:
	var a0 := Vector3(-60, GY, 118)
	var size := Vector3(92, 15, 10)
	var c := a0 + Vector3(size.x * 0.5, 0, size.z * 0.5)
	_solid_box("Annex", size, Transform3D(Basis.IDENTITY, c + Vector3(0, size.y * 0.5, 0)), _brick_m, g)
	var i := 0.0
	while i < size.x - 6.0:
		var q := QuadMesh.new()
		q.size = Vector2(4.6, 7.6)
		_part(q, _win_lo, Transform3D(Basis(Vector3.UP, PI), Vector3(a0.x + 5.0 + i, GY + 5.4, a0.z - 0.06)))
		_part(_box(Vector3(1.1, size.y, 0.6)), _brick_m, Transform3D(Basis.IDENTITY, Vector3(a0.x + 1.8 + i, GY + size.y * 0.5, a0.z - 0.2)))
		i += 7.0
	var pr := PrismMesh.new()
	pr.size = Vector3(size.z + 1.4, 6.0, size.x + 1.4)
	_part(pr, _slate_m, Transform3D(Basis(Vector3.UP, PI * 0.5), c + Vector3(0, size.y + 3.0, 0)))
	_part(_box(Vector3(size.x + 1.4, 0.8, 1.2)), _stone_m, Transform3D(Basis.IDENTITY, Vector3(c.x, GY + size.y - 0.3, a0.z - 0.3)))
	# The skybridge, z 0 -> 118 at x = -28.
	var bx := -28.0
	var by := 11.5
	var length := a0.z
	var bc := Vector3(bx, by + 1.8, length * 0.5)
	_part(_box(Vector3(5.0, 3.6, length)), _mat(Color(0.18, 0.17, 0.17), 0.6, 0.4), Transform3D(Basis.IDENTITY, bc))
	_part(_box(Vector3(5.6, 0.5, length + 0.4)), _slate_m, Transform3D(Basis.IDENTITY, bc + Vector3(0, 2.0, 0)))
	var z := 2.0
	while z < length - 2.0:
		for s: float in [-1.0, 1.0]:
			_part(_box(Vector3(0.1, 1.6, 2.6)), _mat(Color(1.0, 0.66, 0.32), 0.4, 0.0, 1.0), Transform3D(Basis.IDENTITY, Vector3(bx + s * 2.52, by + 2.0, z + 1.5)))
		z += 3.5
	# Steel truss under it and columns where the road leaves room.
	_beam(Vector3(bx - 2.2, by, 0), Vector3(bx - 2.2, by, length), 0.25, _iron_m, 6)
	_beam(Vector3(bx + 2.2, by, 0), Vector3(bx + 2.2, by, length), 0.25, _iron_m, 6)
	z = 6.0
	while z < length - 6.0:
		_beam(Vector3(bx - 2.2, by, z), Vector3(bx - 2.2, by - 1.6, z + 5.0), 0.12, _iron_m, 4)
		_beam(Vector3(bx + 2.2, by, z), Vector3(bx + 2.2, by - 1.6, z + 5.0), 0.12, _iron_m, 4)
		z += 10.0
	_beam(Vector3(bx - 2.2, by - 1.6, 0), Vector3(bx - 2.2, by - 1.6, length), 0.18, _iron_m, 6)
	_beam(Vector3(bx + 2.2, by - 1.6, 0), Vector3(bx + 2.2, by - 1.6, length), 0.18, _iron_m, 6)
	for cz: float in [36.0, 48.0, 112.0]:
		if _road_clear(bx, cz) > 3.0:
			_solid_box("BridgeCol", Vector3(1.2, by - 1.6 - GY, 1.2), Transform3D(Basis.IDENTITY, Vector3(bx, GY + (by - 1.6 - GY) * 0.5, cz)), _iron_m, g)


## The river below the rail yard: stone banks, a weir with a waterfall, a
## stone bridge carrying a lane over to the town.
func _river(g: Node) -> void:
	var cz := (RIVER.x + RIVER.y) * 0.5
	var wz := RIVER.y - RIVER.x
	var wy := GY - 2.6
	_part(_box(Vector3(GRID_X1 - GRID_X0 + 200.0, 0.2, wz + 4.0)), _water_m, Transform3D(Basis.IDENTITY, Vector3((GRID_X0 + GRID_X1) * 0.5, wy, cz)))
	for z: float in [RIVER.x - 0.6, RIVER.y + 0.6]:
		_part(_box(Vector3(GRID_X1 - GRID_X0 + 200.0, 4.2, 1.4)), _stone_m, Transform3D(Basis.IDENTITY, Vector3((GRID_X0 + GRID_X1) * 0.5, GY - 1.9, z)))
	# The weir and its fall.
	var wx := -70.0
	_part(_box(Vector3(3.0, 1.6, wz)), _stone_m, Transform3D(Basis.IDENTITY, Vector3(wx, wy + 0.6, cz)))
	var q := QuadMesh.new()
	q.size = Vector2(wz - 1.0, 1.9)
	_part(q, _fall_m, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(wx + 1.6, wy + 0.5, cz)))
	for i in 18:
		var s := rng.randf_range(1.0, 2.4)
		var b := _boulder_mesh(i + 40)
		_part(b, _stone_m, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * 0.6, s)), Vector3(wx + rng.randf_range(2.5, 9.0), wy - 0.3, rng.randf_range(RIVER.x + 2.0, RIVER.y - 2.0))))
	# The stone bridge: piers, deck, parapets, round arches under it.
	var bx := 140.0
	var deck_y := GY + 1.2
	_solid_box("StoneBridge", Vector3(10.0, 1.4, wz + 10.0), Transform3D(Basis.IDENTITY, Vector3(bx, deck_y - 0.7, cz)), _stone_m, g)
	for s: float in [-1.0, 1.0]:
		_part(_box(Vector3(0.8, 1.2, wz + 10.0)), _stone_m, Transform3D(Basis.IDENTITY, Vector3(bx + s * 4.6, deck_y + 0.6, cz)))
	for k in 3:
		var pz := RIVER.x + (k + 0.5) * wz / 3.0
		_part(_box(Vector3(9.0, 4.0, 2.4)), _stone_m, Transform3D(Basis.IDENTITY, Vector3(bx, wy + 1.0, pz - wz / 6.0)))
	# Lamps on the parapet.
	for k in 4:
		var lp := Vector3(bx - 4.6, deck_y + 1.2, RIVER.x - 2.0 + k * (wz + 4.0) / 3.0)
		_part(_cyl(0.12, 3.0, 0.12, 6), _iron_m, Transform3D(Basis.IDENTITY, lp + Vector3(0, 1.5, 0)))
		_part(_box(Vector3(0.5, 0.6, 0.5)), _lampglow, Transform3D(Basis.IDENTITY, lp + Vector3(0, 3.2, 0)))


## The town up the hills beyond the river, a church steeple among it.
func _town(g: Node) -> void:
	var walls := [Color(0.92, 0.88, 0.8), Color(0.62, 0.3, 0.22), Color(0.85, 0.82, 0.74), Color(0.7, 0.72, 0.74), Color(0.9, 0.84, 0.66)]
	var roofs := [Color(0.25, 0.26, 0.3), Color(0.45, 0.2, 0.15), Color(0.3, 0.3, 0.32)]
	var n := 0
	for tries in 200:
		if n >= 46:
			break
		var x := rng.randf_range(GRID_X0 + 10.0, GRID_X1 - 10.0)
		var z := rng.randf_range(RIVER.y + 22.0, GRID_Z1 - 6.0)
		var y := _ground_at(x, z)
		var sz := Vector3(rng.randf_range(7, 12), rng.randf_range(6, 10), rng.randf_range(7, 11))
		_house(Vector3(x, y - 0.3, z), rng.randf_range(-0.3, 0.3) + (PI if tries % 2 == 0 else 0.0), sz, walls[n % walls.size()], roofs[n % roofs.size()], g, n)
		n += 1
	# The church.
	var cp := Vector3(210, 0, RIVER.y + 48.0)
	cp.y = _ground_at(cp.x, cp.z)
	_part(_box(Vector3(12, 12, 22)), _mat(Color(0.94, 0.93, 0.9), 0.7), Transform3D(Basis.IDENTITY, cp + Vector3(0, 6, 0)))
	var pr := PrismMesh.new()
	pr.size = Vector3(13, 6, 23)
	_part(pr, _mat(Color(0.25, 0.26, 0.3), 0.7), Transform3D(Basis.IDENTITY, cp + Vector3(0, 15, 0)))
	_part(_box(Vector3(6, 20, 6)), _mat(Color(0.94, 0.93, 0.9), 0.7), Transform3D(Basis.IDENTITY, cp + Vector3(0, 10, -12)))
	var sp := CylinderMesh.new()
	sp.top_radius = 0.0
	sp.bottom_radius = 4.2
	sp.height = 16.0
	sp.radial_segments = 8
	_part(sp, _mat(Color(0.25, 0.26, 0.3), 0.6), Transform3D(Basis.IDENTITY, cp + Vector3(0, 28, -12)))


## A giant spoon (1 = about 4 m long), lying along local -Z.
func _spoon(xf: Transform3D, s: float) -> void:
	var b := xf.basis
	_part(_sphere(1.0, 12), _chrome, Transform3D(b * Basis.from_scale(Vector3(0.75, 0.22, 1.05) * s), xf.origin + b * Vector3(0, 0.1, -1.4) * s))
	_part(_box(Vector3(0.3, 0.12, 2.8)), _chrome, Transform3D(b.scaled(Vector3.ONE * s), xf.origin + b * Vector3(0, 0.12, 0.8) * s))
	_part(_box(Vector3(0.45, 0.12, 0.7)), _chrome, Transform3D(b.scaled(Vector3.ONE * s), xf.origin + b * Vector3(0, 0.12, 2.3) * s))


## A giant fork, along local -Z.
func _fork(xf: Transform3D, s: float) -> void:
	var b := xf.basis
	_part(_box(Vector3(0.3, 0.12, 2.6)), _chrome, Transform3D(b.scaled(Vector3.ONE * s), xf.origin + b * Vector3(0, 0.12, 0.9) * s))
	_part(_box(Vector3(0.9, 0.12, 0.5)), _chrome, Transform3D(b.scaled(Vector3.ONE * s), xf.origin + b * Vector3(0, 0.12, -0.6) * s))
	for k in 4:
		_part(_box(Vector3(0.12, 0.1, 1.3)), _chrome, Transform3D(b.scaled(Vector3.ONE * s), xf.origin + b * Vector3(-0.36 + k * 0.24, 0.12, -1.45) * s))


## A slatted wooden crate heaped with spoons and forks.
func _crate(p: Vector3, yaw: float, size: Vector3, g: Node, solid := true) -> void:
	var bas := Basis(Vector3.UP, yaw)
	if solid:
		_solid_box("Crate", size, Transform3D(bas, p + Vector3(0, size.y * 0.5, 0)), _crate_m, g)
	else:
		_part(_box(size), _crate_m, Transform3D(bas, p + Vector3(0, size.y * 0.5, 0)))
	for y: float in [0.25, 0.75]:
		for s: float in [-1.0, 1.0]:
			_part(_box(Vector3(size.x + 0.1, 0.25, 0.12)), _mat(Color(0.5, 0.36, 0.22), 0.9), Transform3D(bas, p + Vector3(0, size.y * y, 0) + bas * Vector3(0, 0, s * (size.z * 0.5 + 0.02))))
	var n := int(size.x * size.z / 2.0)
	for k in n:
		var at := p + bas * Vector3(rng.randf_range(-0.4, 0.4) * size.x, size.y - 0.1, rng.randf_range(-0.4, 0.4) * size.z)
		var tilt := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(0.7, 1.35))
		if k % 2 == 0:
			_spoon(Transform3D(tilt, at), rng.randf_range(0.6, 0.85))
		else:
			_fork(Transform3D(tilt, at), rng.randf_range(0.6, 0.85))


func _yard_dress(g: Node) -> void:
	# Crates of flatware along the yard roads.
	var placed := 0
	for _tries in 160:
		if placed >= 18:
			break
		var p := Vector3(rng.randf_range(-70, 240), GY, rng.randf_range(8, 122))
		var c := _road_clear(p.x, p.z)
		if c < 3.5 or c > 14.0 or (absf(p.x + 28.0) < 6.0):
			continue
		_crate(p, rng.randf_range(-0.4, 0.4), Vector3(rng.randf_range(3.5, 5.5), rng.randf_range(2.2, 3.2), rng.randf_range(3.0, 4.0)), g)
		placed += 1
	# Stone retaining walls and planters along the factory front.
	var x := -58.0
	while x < 198.0:
		if _road_clear(x, 4.5) > 2.0:
			_part(_box(Vector3(6.0, 1.4, 2.2)), _stone_m, Transform3D(Basis.IDENTITY, Vector3(x, GY + 0.7, 4.0)))
			_part(_box(Vector3(5.6, 0.3, 1.8)), _mat(Color(0.25, 0.42, 0.16), 0.9), Transform3D(Basis.IDENTITY, Vector3(x, GY + 1.5, 4.0)))
			for k in 2:
				var bs := rng.randf_range(0.9, 1.4)
				_part(_sphere(1.0, 8), _mat(Color(0.22, 0.42, 0.15).lerp(Color(0.35, 0.5, 0.2), rng.randf()), 0.9), Transform3D(Basis.from_scale(Vector3(bs, bs * 0.8, bs)), Vector3(x - 1.5 + k * 3.0, GY + 2.0, 4.0)))
		x += 7.0
	# The forklift gets wheels, a cage and forks.
	var fl := g.get_parent().get_node_or_null("Yard/Forklift")
	if fl:
		var body := fl.get_child(0) as Node3D
		for w: Vector3 in [Vector3(-1.0, 0.4, -0.9), Vector3(1.0, 0.4, -0.9), Vector3(-1.0, 0.4, 1.0), Vector3(1.0, 0.4, 1.0)]:
			body.add_child(_mi("Wheel", _cyl(0.45, 0.4, -1.0, 12), _mat(Color(0.08, 0.08, 0.08), 0.8), Transform3D(Basis(Vector3.FORWARD, PI * 0.5), w)))
		for cx: float in [-0.9, 0.9]:
			for cz: float in [-0.6, 1.2]:
				body.add_child(_mi("Cage", _box(Vector3(0.1, 1.8, 0.1)), _iron_m, Transform3D(Basis.IDENTITY, Vector3(cx, 2.6, cz))))
		body.add_child(_mi("Roof", _box(Vector3(2.0, 0.1, 2.0)), _iron_m, Transform3D(Basis.IDENTITY, Vector3(0, 3.5, 0.3))))
		for fx: float in [-0.45, 0.45]:
			body.add_child(_mi("Fork", _box(Vector3(0.18, 0.1, 1.8)), _iron_m, Transform3D(Basis.IDENTITY, Vector3(fx, 0.25, -2.4))))
		_own_rec(fl)
	# Yellow rails along the dock's edge.
	var d := _nd("dock_in")
	while d < _nd("ramp"):
		var f := _frame(d)
		for s: float in [-1.0, 1.0]:
			var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * s * (_width_at(d) * 0.5 + 1.2)
			if _road_clear(p.x, p.z) > 0.8:
				_part(_box(Vector3(0.14, 1.3, 0.14)), _yellow_m, Transform3D(Basis.IDENTITY, p + Vector3(0, 0.65, 0)))
				var nf := _frame(d + 2.5)
				var q: Vector3 = (nf[0] as Vector3) + (nf[2] as Vector3) * s * (_width_at(d + 2.5) * 0.5 + 1.2)
				_beam(p + Vector3(0, 1.25, 0), q + Vector3(0, 1.25, 0), 0.07, _yellow_m, 5)
		d += 2.5


## A jib crane over the yard road, a crate of spoons swinging on its chain.
func _crane(base: Vector3, over: Vector3) -> void:
	var h := 26.0
	var mast_top := base + Vector3(0, h, 0)
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			_beam(base + Vector3(cx * 1.4, 0, cz * 1.4), mast_top + Vector3(cx * 1.0, 0, cz * 1.0), 0.18, _yellow_m, 5)
	var y := 0.0
	while y < h - 2.0:
		_beam(base + Vector3(-1.3, y, -1.3), base + Vector3(1.3, y + 3.0, 1.3), 0.08, _yellow_m, 4)
		_beam(base + Vector3(1.3, y, -1.3), base + Vector3(-1.3, y + 3.0, 1.3), 0.08, _yellow_m, 4)
		y += 3.0
	var tip := Vector3(over.x, base.y + h, over.z)
	var back := mast_top + (mast_top - tip).normalized() * 8.0
	_beam(back, tip, 0.35, _yellow_m, 6)
	_part(_box(Vector3(3.0, 2.2, 3.0)), _mat(Color(0.3, 0.3, 0.32), 0.6, 0.4), Transform3D(Basis.IDENTITY, back + Vector3(0, -1.0, 0)))
	var hook := tip + Vector3(0, -12.0, 0)
	_beam(tip, hook + Vector3(-0.8, 0, 0), 0.08, _rope, 4)
	_beam(tip, hook + Vector3(0.8, 0, 0), 0.08, _rope, 4)
	for s: float in [-1.0, 1.0]:
		for t: float in [-1.0, 1.0]:
			_beam(hook, hook + Vector3(s * 2.0, -2.0, t * 1.6), 0.06, _rope, 4)
	_crate(hook + Vector3(0, -4.4, 0), 0.2, Vector3(4.2, 2.4, 3.4), _root, false)


## The spoon conveyor climbing the works' front wall into an upper window.
func _spoon_conveyor() -> void:
	var a := Vector3(-48, GY + 1.0, 44)
	var b := Vector3(-48, GY + 12.0, 1.5)
	var dir := (b - a).normalized()
	var length := a.distance_to(b)
	var bas := Basis(Vector3.RIGHT, Vector3.RIGHT.cross(dir).normalized(), -dir).orthonormalized()
	var mid := (a + b) * 0.5
	_part(_box(Vector3(3.4, 0.3, length)), _mat(Color(0.12, 0.12, 0.13), 0.6), Transform3D(bas, mid))
	for s: float in [-1.0, 1.0]:
		_part(_box(Vector3(0.2, 0.7, length)), _iron_m, Transform3D(bas, mid + bas.x * s * 1.8 + bas.y * 0.3))
	var t := 0.05
	while t < 0.95:
		var p := a.lerp(b, t) + bas.y * 0.3
		_spoon(Transform3D(bas * Basis(Vector3.UP, PI * 0.5), p), 0.55)
		t += 0.09
	for t2: float in [0.15, 0.45, 0.75]:
		var p := a.lerp(b, t2)
		_beam(p + Vector3(-1.4, 0, 0), Vector3(p.x - 1.4, GY, p.z), 0.14, _iron_m, 4)
		_beam(p + Vector3(1.4, 0, 0), Vector3(p.x + 1.4, GY, p.z), 0.14, _iron_m, 4)


func _inside_dress(g: Node) -> void:
	# A dark timber-and-steel roof inside instead of brick overhead.
	var x0: float = FACTORY[0].x - FACTORY[1].x * 0.5
	var x1: float = FACTORY[0].x + FACTORY[1].x * 0.5
	var z0: float = FACTORY[0].z - FACTORY[1].z * 0.5
	var z1: float = FACTORY[0].z + FACTORY[1].z * 0.5
	var ry: float = FACTORY[0].y + FACTORY[1].y * 0.5 - 1.05
	_part(_box(Vector3(x1 - x0 - 1.0, 0.2, z1 - z0 - 1.0)), _tex_mat(Color(0.42, 0.32, 0.24), "planks", 0.12, 0.9), Transform3D(Basis.IDENTITY, Vector3((x0 + x1) * 0.5, ry, (z0 + z1) * 0.5)))
	var tx := x0 + 6.0
	while tx < x1 - 4.0:
		_part(_box(Vector3(0.8, 1.2, z1 - z0 - 1.0)), _iron_m, Transform3D(Basis.IDENTITY, Vector3(tx, ry - 0.7, (z0 + z1) * 0.5)))
		tx += 12.0
	# Industrial pendant shades under the bay lights, chains up to the roof.
	for l in g.get_parent().find_children("BayLight*", "OmniLight3D", true, false):
		var p := (l as Node3D).position
		_part(_cyl(0.3, 0.9, 1.4, 12), _mat(Color(0.25, 0.32, 0.28), 0.5, 0.4), Transform3D(Basis.IDENTITY, p + Vector3(0, 0.6, 0)))
		_part(_sphere(0.35, 8), _lampglow, Transform3D(Basis.IDENTITY, p + Vector3(0, 0.1, 0)))
		_beam(p + Vector3(0, 1.0, 0), p + Vector3(0, 5.5, 0), 0.04, _rope, 4)
	# Crates of finished flatware by the bay's walls.
	var n := 0
	for _tries in 80:
		if n >= 10:
			break
		var p := Vector3(rng.randf_range(-55, 130), GY, rng.randf_range(-66, -6))
		if _road_clear(p.x, p.z) < 4.0:
			continue
		_crate(p, rng.randf_range(-0.3, 0.3), Vector3(4.0, 2.4, 3.2), g)
		n += 1


func _dock_dress(g: Node) -> void:
	# A trailer backed up to the dock, crates waiting.
	var tp := Vector3(222, DY, -100)
	if _road_clear(tp.x, tp.z) > 4.0:
		_solid_box("Trailer", Vector3(14.0, 4.2, 3.4), Transform3D(Basis.IDENTITY, tp + Vector3(0, 2.6, 0)), _mat(Color(0.92, 0.92, 0.9), 0.5, 0.2), g)
		for w: float in [-5.0, -3.6, 4.0]:
			for s: float in [-1.0, 1.0]:
				_part(_cyl(0.55, 0.4, 0.55, 12), _mat(Color(0.08, 0.08, 0.08), 0.8), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), tp + Vector3(w, 0.55, s * 1.5)))
	for i in 4:
		var p := Vector3(rng.randf_range(204, 230), DY, rng.randf_range(-84, -30))
		if _road_clear(p.x, p.z) > 3.0:
			_crate(p, rng.randf_range(-0.3, 0.3), Vector3(3.6, 2.2, 3.0), g)
	# The dock's retaining wall in stone.
	_part(_box(Vector3(34.4, DY - GY, 0.6)), _stone_m, Transform3D(Basis.IDENTITY, Vector3(217, GY + (DY - GY) * 0.5 - 0.35, -84.9)))
