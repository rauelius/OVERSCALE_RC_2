extends "res://tools/track_kit.gd"
## Track: The International Silver Company (Meriden, CT), from the
## Connecticut track bible part 3. A factory that never stopped: the rail
## yard → the main bay (cranes, a cross belt) → the conveyor floor (a fast
## belt one side, a slow one the other) → the press room (three presses in
## rhythm: wait for the gap) → the foundry (furnaces, overhead crucibles,
## pours to one side of the road) → the polishing wing (narrow, dusty and
## slick, climbing) → out onto the loading dock and down the steep ramp →
## the yard sprint.
## Run: godot --headless --path . --script res://tools/build_intl_silver.gd

const Y := 0.4
const GY := 0.2
const DY := 6.0                                   # the loading dock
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
		"gravel_zone": Vector4(-90, -215, 260, 160), "gravel": Color(0.32, 0.3, 0.28)}
	SKY = {"top": Color(0.4, 0.48, 0.6), "horizon": Color(0.75, 0.72, 0.68), "ground": Color(0.3, 0.28, 0.26), "saturation": 0.8}
	SUN = {"color": Color(1.0, 0.88, 0.7), "energy": 1.0, "rot": Vector3(-28, 230, 0)}
	LOOK = {"sky": "rural_evening_road", "warmth": 0.35, "haze": 0.0006, "nature": true}
	AMBIENT = 0.7
	FOG = {"color": Color(0.68, 0.64, 0.6), "density": 0.0016}
	CHECKPOINTS = ["start", "bay", "conveyor", "belt_end", "press", "press_out", "foundry", "foundry_out", "polish2", "dock", "yard_east"]
	PADS = [["yard", 0.0, 0.0], ["yard2", 0.0, 0.0], ["foundry_out", -10.0, 0.0]]
	ITEM_ROWS = [[0, 1, 0.5], [1, 2, 0.6], [6, 7, 0.4], [9, 10, 0.6]]
	AMBIENCE_SPOTS = [["Yard", Vector3(60, 0, 80)]]
	WIND_DB = -24.0
	ROAD_SIDE_COLOR = Color(0.4, 0.38, 0.36)


# ---------------------------------------------------------------- route
func _route() -> void:
	# Sector 1: the loading yard.
	_pt(-45, Y, 72, 18, 6, "grid")
	_pt(-15, Y, 72, 18, 6, "start")
	_pt(35, Y, 72, 18, 6, "yard")
	_pt(78, Y, 62, 16, 6, "")
	_pt(100, Y, 36, 14, 6, "")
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
	_pt(200, Y, 42, 16, 6, "yard_east")
	_pt(160, Y, 92, 18, 6, "")
	_pt(100, Y, 104, 18, 6, "yard2")
	_pt(40, Y, 104, 18, 6, "")
	_pt(-20, Y, 100, 18, 6, "")
	_pt(-55, Y, 88, 18, 6, "")
	_close()


func _base_height(x: float, z: float) -> float:
	return GY + _noise(x, z) * 2.0 * smoothstep(30.0, 120.0, _rect_dist(x, z, Rect2(-90, -215, 350, 375)))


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
	_factory()
	_yard()
	_main_bay()
	_conveyors()
	_presses()
	_foundry()
	_polishing()
	_dock()
	_trees(80, GRID_X0, GRID_Z0, GRID_X1, GRID_Z1, func(x, z, _gy): return _rect_dist(x, z, Rect2(-90, -215, 350, 375)) > 6.0 and _road_clear(x, z) > 8.0, _root, Color(0.22, 0.38, 0.16), Color(0.3, 0.45, 0.2), 8.0)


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
	var brick := _mat(Color(0.55, 0.26, 0.2), 0.9)
	_hull("Shell", FACTORY, brick, g, [], 7.5, false)
	var c: Vector3 = FACTORY[0]
	var s: Vector3 = FACTORY[1]
	# Rows of dirty windows, the name, smokestacks.
	var dirty := _mat(Color(0.35, 0.38, 0.32), 0.4, 0.2)
	for fl in 2:
		for i in 22:
			var x := c.x - s.x * 0.5 + 8.0 + i * 11.5
			if absf(x - 108.0) < 9.0 and fl == 0:
				continue
			_own(_mi("Window", _box(Vector3(7.0, 3.4, 0.2)), dirty, Transform3D(Basis.IDENTITY, Vector3(x, 4.5 + fl * 7.0, 0.55))), g)
	_label("THE INTERNATIONAL SILVER COMPANY", Vector3(40, 15.4, 0.7), Vector3(0, 0, 1), 300, Color(0.92, 0.88, 0.75), g)
	_label("EST. 1898  -  MERIDEN, CONN.", Vector3(40, 13.0, 0.7), Vector3(0, 0, 1), 110, Color(0.85, 0.8, 0.68), g)
	for i in 3:
		var p := Vector3(-20.0 + i * 45.0, 18.0, -150.0)
		_own(_mi("Stack", _cyl(3.0, 34.0, 2.4, 16), brick, Transform3D(Basis.IDENTITY, p + Vector3(0, 17.0, 0))), g)
		var smoke := Weapons.puffs(Color(0.4, 0.4, 0.42), 30, 6.0, 2.5)
		smoke.direction = Vector3(0.3, 1, 0)
		smoke.initial_velocity_min = 2.0
		smoke.initial_velocity_max = 4.0
		smoke.gravity = Vector3(0.6, 0.4, 0)
		_emitter("Smoke", smoke, p + Vector3(0, 35.0, 0), g)
	# The rooms inside.
	var inner := _mat(Color(0.5, 0.3, 0.25), 0.9)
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
	var tray := _mat(Color(0.82, 0.84, 0.88), 0.2, 0.9)
	for k in 3:
		var z := -20.0 - k * 14.0
		var a := Vector3(-55, 5.0 + k * 1.5, z)
		var b := Vector3(130, 5.0 + k * 1.5, z)
		if k == 2:
			continue
		_own(_mi("HighBelt", _box(Vector3(185, 0.3, 3.0)), _belt_mat(Vector3(1 if k % 2 == 0 else -1, 0, 0), 3.0), Transform3D(Basis.IDENTITY, (a + b) * 0.5)), g)
		for s: float in [-1.0, 1.0]:
			_own(_mi("HighBeltRail", _box(Vector3(185, 0.4, 0.2)), _mat(Color(0.4, 0.4, 0.42), 0.4, 0.7), Transform3D(Basis.IDENTITY, (a + b) * 0.5 + Vector3(0, 0.2, s * 1.6))), g)
		for i in 10:
			var p := a.lerp(b, (i + 0.5) / 10.0) + Vector3(0, 0.4, 0)
			_own(_mi("Tray", _box(Vector3(2.0, 0.3, 1.4)), tray, Transform3D(Basis.IDENTITY, p)), g)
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
	_corridor("PolishWalls", _nd("polish", 2.0), _nd("dock_in", -2.0), 7.0, _mat(Color(0.6, 0.62, 0.6), 0.7), g, 4.2)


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
		_own(_mi("BayDoor", _box(Vector3(0.3, 5.0, 6.0)), _mat(Color(0.5, 0.52, 0.55), 0.6, 0.5), Transform3D(Basis.IDENTITY, Vector3(200.4, DY + 2.5, -90.0 + i * 9.0))), g)
	_label("DOCK 4", Vector3(200.6, DY + 6.0, -72), Vector3(1, 0, 0), 80, Color(0.95, 0.85, 0.2), g)
	_sign_post("SLOW - RAMP", _beside("dock", 10.0, 8.0), Vector3(0, 0, -1), g)
