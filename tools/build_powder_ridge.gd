extends "res://tools/track_kit.gd"
## Track: Powder Ridge (Middlefield, CT), from the Connecticut track bible
## part 3. The snow and trick course: start by the base lodge → the giant
## wooden barrel fires you to the summit → the snowfield and the view →
## the banked snow tunnel (ice, collapsed roof) → the half-pipe (pump the
## walls) → the terrain park (ground line, a kicker, a rail) → the open
## groomed trails (powder, ice, tree lines, snowmaking) → the mid-mountain
## village (a snowcat crossing) → night skiing under floodlights → the long
## final descent to the lodge.
## Run: godot --headless --path . --script res://tools/build_powder_ridge.gd

const Y := 0.4
const PEAK := Vector3(0, 110, -60)
const BASE := Vector2(20, 420)
const PIPE_R := 8.0
var arc_targets := {}


func _configure() -> void:
	OUT = "res://scenes/tracks/powder_ridge.tscn"
	TRACK_ID = "powder_ridge"
	TRACK_NAME = "Powder Ridge"
	MUSIC = "powder"
	KILL_HEIGHT = -15.0
	GRID_X0 = -320.0
	GRID_Z0 = -300.0
	GRID_X1 = 360.0
	GRID_Z1 = 540.0
	TERRAIN_SURFACE = "snow"
	TERRAIN_PARAMS = {"volcano": Vector2(9999, 9999), "lake": Vector3(9999, 9999, 1),
		"grass_a": Color(0.92, 0.94, 0.98), "grass_b": Color(0.84, 0.88, 0.95),
		"rock_a": Color(0.55, 0.56, 0.6), "rock_b": Color(0.4, 0.41, 0.45)}
	SKY = {"top": Color(0.35, 0.55, 0.9), "horizon": Color(0.85, 0.9, 0.97), "ground": Color(0.8, 0.84, 0.9), "saturation": 1.0}
	SUN = {"color": Color(1.0, 0.97, 0.92), "energy": 1.25, "rot": Vector3(-30, 150, 0)}
	LOOK = {"sky": "table_mountain_2_puresky", "warmth": 0.2, "nature": true, "kerbs": true}
	AMBIENT = 0.9
	FOG = {"color": Color(0.85, 0.89, 0.95), "density": 0.0011}
	CHECKPOINTS = ["start", "summit", "tunnel", "pipe", "park", "trails", "trails2", "village", "night", "descent", "base"]
	PADS = [["summit", 30.0, 0.0], ["trails", 0.0, 0.0], ["descent", 0.0, 5.0], ["descent2", 0.0, -5.0]]
	ITEM_ROWS = [[1, 2, 0.4], [4, 5, 0.5], [6, 7, 0.5], [9, 10, 0.5]]
	AMBIENCE_SPOTS = [["Mountain", Vector3(0, 60, 100)]]
	WIND_DB = -14.0
	ROAD_SIDE_COLOR = Color(0.82, 0.86, 0.92)


func _arc(from_name: String, from: Vector3, to: Vector3, t: float, w: float, steps := 12) -> void:
	arc_targets[from_name] = [to, t]
	var g := Vector3.DOWN * 30.0
	var s := from + Vector3.UP * 0.6
	var v := (to - s - 0.5 * g * t * t) / t
	for i in range(1, steps):
		var tt := t * float(i) / steps
		var q := s + v * tt + 0.5 * g * tt * tt
		if i == steps - 1:
			q.y = to.y + 0.3
		_pt(q.x, q.y, q.z, w, 30, "", 1, 0, 0)


# ---------------------------------------------------------------- route
func _route() -> void:
	# Sector 1: the base, and the barrel.
	_pt(40, Y, 418, 18, 30, "grid")
	_pt(8, Y, 414, 18, 30, "start")
	_pt(-12, Y, 396, 16, 30, "")
	_pt(-12, Y, 365, 14, 30, "barrel_run")
	_pt(-10, 0.8, 334, 12, 30, "barrel", 1, 0, 0)
	_arc("barrel", Vector3(-10, 0.8, 334), Vector3(0, PEAK.y + 0.6, -36), 4.6, 16.0)
	# Sector 2: the summit snowfield, the view, then over the edge.
	_pt(0, PEAK.y, -36, 30, 30, "summit_land", 0, 1, 0)
	_pt(0, PEAK.y, -66, 26, 30, "summit", 0, 1, 0)
	_pt(-18, PEAK.y - 1.0, -96, 18, 30, "", 0, 1, 3)
	_pt(-50, PEAK.y - 4.0, -110, 14, 30, "", 0, 1, 3)
	# The snow tunnel: snow floor, a stretch of ice.
	_pt(-80, 101, -102, 13, 30, "tunnel_in", 0, 1, 3)
	_pt(-108, 97, -82, 13, 31, "", 0, 1, 3)
	_pt(-126, 93, -52, 13, 31, "tunnel", 0, 1, 3)
	_pt(-137, 89, -22, 13, 30, "tunnel_out", 0, 1, 0)
	# Sector 3: the half-pipe.
	_pt(-144, 86, 4, 12, 30, "pipe_in", 0, 1, 0)
	_pt(-149, 80, 52, 12, 30, "", 0, 1, 0)
	_pt(-151, 74, 100, 12, 30, "pipe", 0, 1, 0)
	_pt(-150, 68, 148, 12, 30, "pipe_out", 0, 1, 3)
	# Sector 4: the terrain park.
	_pt(-140, 64, 186, 16, 30, "park_in", 0, 1, 3)
	_pt(-112, 60, 222, 18, 30, "park", 0, 1, 3)
	_pt(-72, 57, 244, 18, 30, "", 0, 1, 3)
	_pt(-32, 55, 242, 16, 30, "park_out", 0, 1, 3)
	# Sector 5: the open trails: broad, fast, sliding.
	_pt(10, 52, 224, 18, 30, "trails", 0, 1, 3)
	_pt(58, 48, 198, 18, 32, "", 0, 1, 3)
	_pt(108, 44, 212, 18, 30, "", 0, 1, 3)
	_pt(150, 40, 180, 18, 31, "trails2", 0, 1, 3)
	_pt(170, 37, 122, 16, 30, "", 0, 1, 3)
	# Sector 6: the mid-mountain village: tight service roads.
	_pt(174, 34, 72, 12, 30, "village", 0, 1, 3)
	_pt(158, 33, 42, 11, 30, "", 0, 1, 3)
	_pt(178, 32, 12, 11, 30, "", 0, 1, 3)
	_pt(200, 30, -18, 12, 30, "village_out", 0, 1, 3)
	# Sector 7: night skiing: dark, icy, narrow.
	_pt(210, 27, -68, 10, 31, "night", 0, 1, 3)
	_pt(190, 24, -108, 10, 31, "", 0, 1, 3)
	_pt(214, 21, -148, 10, 31, "", 0, 1, 3)
	_pt(244, 18, -122, 11, 31, "night_out", 0, 1, 3)
	# Sector 8: the final descent, long and fast, to the lodge.
	_pt(262, 14, -40, 16, 30, "descent", 0, 1, 3)
	_pt(252, 10, 80, 18, 30, "", 0, 1, 3)
	_pt(212, 6, 220, 18, 30, "descent2", 0, 1, 3)
	_pt(142, 3, 336, 18, 30, "", 0, 1, 3)
	_pt(84, 1, 404, 18, 30, "base", 0, 1, 3)
	_close()


func _base_height(x: float, z: float) -> float:
	var r := Vector2(x - PEAK.x, z - PEAK.z).length()
	var cone := PEAK.y * (1.0 - smoothstep(10.0, 440.0, r)) + _noise(x * 0.5, z * 0.5) * 8.0 * smoothstep(40.0, 200.0, r)
	var base := smoothstep(70.0, 170.0, Vector2(x - BASE.x, z - BASE.y).length())
	return maxf(cone * base, 0.2)


func _ground_post(_x: float, _z: float, h: float, dmin: float, nearest: Dictionary) -> float:
	# Keep the hillside out of the half-pipe so both walls stand clear.
	if not nearest.is_empty() and named.has("pipe_out"):
		var d := float(nearest.d)
		if d > float(named["tunnel_out"]) - 4.0 and d < float(named["pipe_out"]) + 4.0 and dmin < PIPE_R + 2.0:
			return minf(h, (nearest.p as Vector3).y - 0.6)
	return h


func _ground_follows(s: Dictionary) -> bool:
	return s.gap == 0


func _edge_y(_x: float, _z: float) -> float:
	return 0.2


# ---------------------------------------------------------------- features
func _features() -> void:
	_base_area()
	_barrel()
	_summit()
	_tunnel()
	_half_pipe()
	_terrain_park()
	_trails()
	_village()
	_night()
	_chairlift()
	_trees(420, GRID_X0, GRID_Z0, GRID_X1, GRID_Z1, func(x, z, gy): return _road_clear(x, z) > 9.0 and gy < 95.0 and Vector2(x - BASE.x, z - BASE.y).length() > 90.0, _root, Color(0.12, 0.3, 0.16), Color(0.18, 0.36, 0.2), 9.0, Vector2(8.0, 16.0), true)
	_sfx_loop("SummitWind", "res://assets/sfx/wind_loop.wav", PEAK + Vector3(0, 4, 0), -6.0, 60.0, _root)


func _sign(text: String, pos: Vector3, facing: Vector3, col: Color, parent: Node, size := 60) -> void:
	var pole := _mat(Color(0.35, 0.25, 0.15), 0.8)
	_own(_mi("SignPost", _cyl(0.15, 3.0, -1.0, 6), pole, Transform3D(Basis.IDENTITY, pos + Vector3(0, 1.5, 0))), parent)
	var b := Basis.looking_at(-facing, Vector3.UP)
	_own(_mi("SignBoard", _box(Vector3(3.6, 1.2, 0.15)), _mat(col, 0.6), Transform3D(b, pos + Vector3(0, 3.2, 0))), parent)
	_label(text, pos + Vector3(0, 3.2, 0) + facing * 0.1, facing, size, Color(1, 1, 1), parent)


# ---- Sector 1: the base area
func _base_area() -> void:
	var g := _group("Base")
	var wood := _mat(Color(0.5, 0.33, 0.2), 0.8)
	var roof := _mat(Color(0.25, 0.28, 0.32), 0.7)
	# The lodge: big A-frame, warm windows.
	var lp := Vector3(70, 0.2, 470)
	_solid_box("Lodge", Vector3(50, 9, 26), Transform3D(Basis.IDENTITY, lp + Vector3(0, 4.5, 0)), wood, g)
	for s: float in [-1.0, 1.0]:
		_own(_mi("Roof", _box(Vector3(54, 0.8, 19)), roof, Transform3D(Basis(Vector3.RIGHT, s * 0.75), lp + Vector3(0, 13.0, s * 6.6))), g)
	for i in 6:
		_own(_mi("Window", _box(Vector3(5.0, 3.2, 0.2)), _mat(Color(1.0, 0.8, 0.45), 0.3, 0.0, 1.4), Transform3D(Basis.IDENTITY, lp + Vector3(-20 + i * 8, 4.0, -13.1))), g)
	_label("POWDER RIDGE", lp + Vector3(0, 11.0, -13.2), Vector3(0, 0, -1), 260, Color(0.95, 0.3, 0.2), g)
	# Spectators, ski racks, rentals, snowcats, patrol.
	for i in 40:
		var p := Vector3(rng.randf_range(-40, 120), 0.2, rng.randf_range(420, 452))
		if _road_clear(p.x, p.z) < 3.0:
			continue
		_person(p, g, i)
	var rack := _mat(Color(0.3, 0.3, 0.32), 0.5, 0.5)
	for i in 6:
		var p := Vector3(10.0 + i * 12.0, 0.2, 452)
		_own(_mi("SkiRack", _box(Vector3(6.0, 1.4, 0.4)), rack, Transform3D(Basis.IDENTITY, p + Vector3(0, 0.7, 0))), g)
		for k in 6:
			_own(_mi("Ski", _box(Vector3(0.15, 2.0, 0.08)), _mat(FUN[(i + k) % FUN.size()], 0.4), Transform3D(Basis(Vector3.FORWARD, 0.15), p + Vector3(-2.5 + k, 1.0, 0.25))), g)
	for i in 2:
		var p := Vector3(-60.0 + i * 16.0, 0.2, 440)
		_solid_box("Snowcat", Vector3(4.0, 2.6, 6.0), Transform3D(Basis(Vector3.UP, 0.3), p + Vector3(0, 1.6, 0)), _mat(Color(0.9, 0.3, 0.15), 0.6), g)
		_own(_mi("Tracks", _box(Vector3(4.4, 1.0, 6.4)), _mat(Color(0.1, 0.1, 0.1), 0.8), Transform3D(Basis(Vector3.UP, 0.3), p + Vector3(0, 0.5, 0))), g)
	_solid_box("Patrol", Vector3(8, 4, 6), Transform3D(Basis.IDENTITY, Vector3(-40, 2.2, 470)), _mat(Color(0.85, 0.15, 0.15), 0.7), g)
	_label("SKI PATROL", Vector3(-40, 4.8, 466.9), Vector3(0, 0, -1), 60, Color(1, 1, 1), g)
	_solid_box("Rentals", Vector3(14, 5, 8), Transform3D(Basis.IDENTITY, Vector3(130, 2.7, 455)), wood, g)
	_label("RENTALS", Vector3(130, 5.8, 450.9), Vector3(0, 0, -1), 70, Color(1, 0.95, 0.8), g)
	_sfx_loop("LodgeCrowd", "res://assets/sfx/crowd_murmur_loop.wav", Vector3(40, 2, 440), -8.0, 30.0, g)
	_sign("THIS WAY UP", _beside("barrel_run", 0.0, 10.0), Vector3(0, 0, 1), Color(0.9, 0.5, 0.1), g)


# ---- the launch barrel
func _barrel() -> void:
	var g := _group("Barrel")
	var f := _frame(_nd("barrel"))
	var p: Vector3 = f[0]
	var target: Vector3 = arc_targets["barrel"][0]
	var dir := Vector3(target.x - p.x, 0, target.z - p.z).normalized()
	var basis := Basis.looking_at(dir, Vector3.UP) * Basis(Vector3.RIGHT, 0.32) * Basis(Vector3.RIGHT, PI * 0.5)
	var tube := _cyl(7.0, 18.0, 7.0, 24)
	tube.cap_top = false
	tube.cap_bottom = false
	var wood := _mat(Color(0.55, 0.36, 0.2), 0.8)
	wood.cull_mode = BaseMaterial3D.CULL_DISABLED
	_own(_mi("BarrelBody", tube, wood, Transform3D(basis, p + Vector3(0, 6.5, 0) + dir * 7.0)), g)
	var iron := _mat(Color(0.2, 0.2, 0.22), 0.5, 0.6)
	for k in 3:
		var hoop := _cyl(7.3, 0.6, 7.3, 24)
		hoop.cap_top = false
		hoop.cap_bottom = false
		var m := _mat(Color(0.2, 0.2, 0.22), 0.5, 0.6)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_own(_mi("Hoop", hoop, m, Transform3D(basis, p + Vector3(0, 6.5, 0) + dir * 7.0 + (basis * Vector3(0, -7.0 + k * 7.0, 0)))), g)
	var _unused := iron
	var l := Area3D.new()
	l.name = "BarrelLauncher"
	l.set_script(load("res://scripts/launcher.gd"))
	l.transform = _xform_on(_nd("barrel", -3.0), 0.0, 0.0)
	l.set("target", target)
	l.set("flight_time", arc_targets["barrel"][1])
	l.set("land_speed", 34.0)
	l.set("size", Vector3(14.0, 4.0, 6.0))
	l.set("color", Color(1.0, 0.6, 0.2))
	_own(l, g)
	_label("POWDER RIDGE  SUMMIT EXPRESS", p + Vector3(0, 15.5, 0) - dir * 2.0, -dir, 120, Color(1.0, 0.9, 0.5), g)
	_sfx_loop("BarrelHum", "res://assets/sfx/hum_loop.wav", p, -14.0, 20.0, g)


# ---- Sector 2: the summit
func _summit() -> void:
	var g := _group("Summit")
	var p: Vector3 = _frame(_nd("summit"))[0]
	_sign("SUMMIT", p + Vector3(16, 0, 0), Vector3(0, 0, 1), Color(0.2, 0.45, 0.25), g, 70)
	_sign("EXPERTS ONLY", _beside("summit", 20.0, -11.0), Vector3(0, 0, 1), Color(0.1, 0.1, 0.1), g)
	var steel := _mat(Color(0.6, 0.6, 0.62), 0.4, 0.7)
	_own(_mi("Mast", _cyl(0.6, 30.0, 0.2, 8), steel, Transform3D(Basis.IDENTITY, p + Vector3(30, 15, 10))), g)
	for k in 4:
		_own(_mi("Dish", _cyl(1.6, 0.4, -1.0, 12), steel, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), p + Vector3(30, 10 + k * 5.0, 9))), g)
	# Snow fences along the drop-off.
	var fence := _mat(Color(0.95, 0.4, 0.1), 0.7)
	for i in 14:
		var a := TAU * i / 14.0
		var q := Vector3(PEAK.x + cos(a) * 42.0, 0, PEAK.z + sin(a) * 42.0)
		if _road_clear(q.x, q.z) < 3.0:
			continue
		q.y = _ground_at(q.x, q.z)
		_own(_mi("SnowFence", _box(Vector3(9.0, 1.2, 0.1)), fence, Transform3D(Basis(Vector3.UP, -a + PI * 0.5), q + Vector3(0, 0.8, 0))), g)


# ---- the snow tunnel
func _tunnel() -> void:
	var g := _group("SnowTunnel")
	var d0 := _nd("tunnel_in")
	var d1 := _nd("tunnel_out")
	var snow := _mat(Color(0.9, 0.93, 0.98), 0.85)
	var ice := _mat(Color(0.6, 0.8, 0.95, 0.85), 0.1, 0.1, 0.2)
	_corridor("TunnelWalls", d0, d1, 7.0, snow, g, 0.3)
	# The roof: snow, with collapsed sections letting light in.
	var d := d0
	var i := 0
	while d < d1:
		var dn := minf(d + 6.0, d1)
		if i % 5 != 3:
			var f := _frame((d + dn) * 0.5)
			var w := _width_at((d + dn) * 0.5) + 4.0
			_own(_mi("Roof", _box(Vector3(w, 1.2, dn - d + 0.6)), snow if i % 3 else ice, Transform3D(Basis.looking_at(Vector3(f[1].x, 0, f[1].z).normalized(), Vector3.UP), (f[0] as Vector3) + Vector3(0, 7.8, 0))), g)
		else:
			# The collapse: a heap of snow blocks beside the line.
			var f := _frame((d + dn) * 0.5)
			for k in 3:
				_own(_mi("Chunk", _box(Vector3(2.2, 1.4, 2.0)), snow, Transform3D(Basis(Vector3.UP, k * 0.9), (f[0] as Vector3) + (f[2] as Vector3) * (_width_at(d) * 0.5 - 0.6) * (1.0 if k % 2 == 0 else -1.0) + Vector3(0, 0.6, 0))), g)
		d = dn
		i += 1
	for k in 6:
		_light("TunnelGlow%d" % k, _frame(lerpf(d0, d1, (k + 0.5) / 6.0))[0] + Vector3(0, 5.5, 0), Color(0.6, 0.8, 1.0), 1.2, 16.0, g)
	_audio_zone("TunnelEcho", _frame(lerpf(d0, d1, 0.5))[0] + Vector3(0, 3, 0), Vector3(80, 12, 100), ["echo"], g)


# ---- Sector 3: the half-pipe
func _half_pipe() -> void:
	var g := _group("HalfPipe")
	var d0 := _nd("tunnel_out")
	var d1 := _nd("pipe_out")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	var steps := 8
	for side: float in [-1.0, 1.0]:
		var prev: Array = []
		var d := d0
		while d <= d1 + 0.01:
			var f := _frame(d)
			var o: Vector3 = f[0]
			var right: Vector3 = f[2]
			var up: Vector3 = f[3]
			var hw := _width_at(d) * 0.5 - 0.2
			var row: Array = []
			for k in steps + 1:
				var phi := PI * 0.5 * k / steps
				row.append(o + right * side * (hw + PIPE_R * sin(phi)) + up * (PIPE_R * (1.0 - cos(phi)) - 0.02))
			row.append(o + right * side * (hw + PIPE_R + 3.0) + up * PIPE_R)
			if not prev.is_empty():
				for k in row.size() - 1:
					var a: Vector3 = prev[k]
					var b: Vector3 = prev[k + 1]
					var c: Vector3 = row[k]
					var e: Vector3 = row[k + 1]
					var tri := [a, c, b, b, c, e] if side > 0.0 else [a, b, c, b, e, c]
					for v in tri:
						st.add_vertex(v)
						faces.append(v)
			prev = row
			d += 2.0
	st.generate_normals()
	var mesh := st.commit()
	var body := StaticBody3D.new()
	body.name = "PipeWalls"
	body.set_meta("surface", "snow")
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	cs.shape = shape
	body.add_child(cs)
	var mat := _mat(Color(0.9, 0.93, 0.99), 0.7)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	body.add_child(_mi("Mesh", mesh, mat))
	_own(body, g)
	# Coping lights along the lips; banners; spectators on the decks.
	var d := d0 + 4.0
	var i := 0
	while d < d1:
		var f := _frame(d)
		for side: float in [-1.0, 1.0]:
			var lip: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * side * (_width_at(d) * 0.5 + PIPE_R + 1.5) + (f[3] as Vector3) * (PIPE_R + 0.1)
			if i % 3 == 0:
				_person(lip, g, i)
			if i % 4 == 0:
				_own(_mi("Flag", _box(Vector3(0.1, 2.4, 1.6)), _mat(FUN[i % FUN.size()], 0.6), Transform3D(Basis.IDENTITY, lip + Vector3(0, 1.8, 0))), g)
			i += 1
		d += 8.0
	_label("HALF-PIPE", _frame(_nd("pipe_in"))[0] + Vector3(0, PIPE_R + 5.0, 0), -(_frame(_nd("pipe_in"))[1] as Vector3), 160, Color(0.2, 0.4, 0.9), g)


# ---- Sector 4: the terrain park
func _terrain_park() -> void:
	var g := _group("TerrainPark")
	# The jump route: a packed kicker on the right lane, to a tabletop.
	var kd := _nd("park_in", 6.0)
	var kf := _frame(kd)
	var kp: Vector3 = (kf[0] as Vector3) + (kf[2] as Vector3) * 4.5
	var target: Vector3 = _xform_on(_nd("park", 24.0), 3.0, 0.6).origin
	var l := Area3D.new()
	l.name = "Kicker"
	l.set_script(load("res://scripts/launcher.gd"))
	l.transform = Transform3D(Basis.looking_at(Vector3(target.x - kp.x, 0, target.z - kp.z).normalized(), Vector3.UP), kp)
	l.set("target", target)
	l.set("flight_time", 1.5)
	l.set("land_speed", 34.0)
	l.set("size", Vector3(5.0, 3.0, 4.0))
	l.set("color", Color(0.3, 0.6, 1.0))
	_own(l, g)
	var snow := _mat(Color(0.93, 0.95, 1.0), 0.8)
	_own(_mi("KickerRamp", _box(Vector3(5.0, 1.0, 5.0)), snow, Transform3D(Basis.looking_at(Vector3(target.x - kp.x, 0, target.z - kp.z).normalized(), Vector3.UP) * Basis(Vector3.RIGHT, 0.25), kp + Vector3(0, 0.2, 0))), g)
	# The grind route: a long rail across the inside of the bend.
	var a: Vector3 = _xform_on(_nd("park_in", 10.0), -4.0, 0.0).origin
	var b: Vector3 = _xform_on(_nd("park_out", -6.0), -4.0, 0.0).origin
	var pts: Array = []
	for k in 6:
		var t := k / 5.0
		var q := a.lerp(b, t)
		q.y = lerpf(a.y, b.y, t) + 1.6 + sin(PI * t) * 1.5
		pts.append(q)
	_grind_rail("ParkRail", pts, g, true, 16.0)
	# Boxes, tubes, tabletops off the line.
	var colors := [Color(0.9, 0.2, 0.2), Color(0.2, 0.4, 0.9), Color(0.95, 0.8, 0.1)]
	for i in 16:
		var p := Vector3(rng.randf_range(-160, -20), 0, rng.randf_range(170, 280))
		var clear := _road_clear(p.x, p.z)
		if clear < 4.0 or clear > 30.0:
			continue
		p.y = _ground_at(p.x, p.z)
		match i % 3:
			0:
				_solid_box("FunBox", Vector3(3.0, 1.0, 8.0), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p + Vector3(0, 0.5, 0)), _mat(colors[i % 3], 0.5), g)
			1:
				var tb := _cyl(1.4, 7.0, 1.4, 14)
				_own(_mi("Tube", tb, _mat(colors[i % 3], 0.4, 0.3), Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, PI * 0.5), p + Vector3(0, 1.4, 0))), g)
			_:
				_solid_box("Tabletop", Vector3(8.0, 2.0, 10.0), Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p + Vector3(0, 0.6, 0)), snow, g)
	_sign("TERRAIN PARK", _beside("park_in", -4.0, -12.0), Vector3(0, 0, -1), Color(0.95, 0.5, 0.1), g)


# ---- Sector 5: the trails, snowmaking, trail signs
func _trails() -> void:
	var g := _group("Trails")
	_sign("BLUE SQUARE", _beside("trails", 0.0, 12.0), Vector3(-1, 0, 0), Color(0.15, 0.35, 0.85), g)
	_sign("GREEN CIRCLE", _beside("trails2", -20.0, -12.0), Vector3(-1, 0, 0), Color(0.2, 0.6, 0.3), g)
	_sign("BLACK DIAMOND", _beside("night", -10.0, 9.0), Vector3(0, 0, 1), Color(0.08, 0.08, 0.08), g)
	# Snow guns: clouds drifting over the trail.
	for spec in [["trails", 30.0, 1.0], ["trails2", -30.0, -1.0], ["descent", 40.0, 1.0]]:
		var d := _nd(spec[0], float(spec[1]))
		var f := _frame(d)
		var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * float(spec[2]) * (_width_at(d) * 0.5 + 6.0)
		_own(_mi("GunPole", _cyl(0.25, 6.0, -1.0, 8), _mat(Color(0.4, 0.4, 0.42), 0.5, 0.5), Transform3D(Basis.IDENTITY, p + Vector3(0, 3.0, 0))), g)
		_own(_mi("Gun", _cyl(1.0, 1.4, 0.8, 12), _mat(Color(0.95, 0.75, 0.1), 0.5), Transform3D(Basis(Vector3.RIGHT, PI * 0.5) * Basis(Vector3.FORWARD, 0.4), p + Vector3(0, 6.2, 0))), g)
		var cloud := CPUParticles3D.new()
		cloud.amount = 50
		cloud.lifetime = 5.0
		cloud.preprocess = 5.0
		cloud.direction = -(f[2] as Vector3) * float(spec[2]) + Vector3(0, 0.3, 0)
		cloud.spread = 25.0
		cloud.initial_velocity_min = 5.0
		cloud.initial_velocity_max = 9.0
		cloud.gravity = Vector3(0, -0.3, 0)
		cloud.scale_amount_min = 2.0
		cloud.scale_amount_max = 5.0
		var cm := SphereMesh.new()
		cm.radius = 0.8
		cm.height = 1.6
		cm.material = _mat(Color(1, 1, 1, 0.3), 1.0)
		cloud.mesh = cm
		_emitter("SnowCloud", cloud, p + Vector3(0, 6.2, 0), g)
		_sfx_loop("SnowGun", "res://assets/sfx/spray_loop.wav", p + Vector3(0, 5, 0), -10.0, 18.0, g)


# ---- Sector 6: the mid-mountain village
func _village() -> void:
	var g := _group("Village")
	var cols := [Color(0.55, 0.35, 0.2), Color(0.7, 0.25, 0.2), Color(0.45, 0.4, 0.35)]
	var names := ["PATROL", "WARMING HUT", "SHOP", "MAINTENANCE", "COCOA", "LIFT OPS"]
	var k := 0
	var d := _nd("trails2", 30.0)
	while d < _nd("village_out", 10.0):
		var f := _frame(d)
		for side: float in [-1.0, 1.0]:
			var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * side * (_width_at(d) * 0.5 + 9.0)
			if _road_clear(p.x, p.z) < 5.0:
				continue
			p.y = _ground_at(p.x, p.z)
			var s := Vector3(rng.randf_range(8, 12), rng.randf_range(4, 6), rng.randf_range(7, 10))
			var yaw := atan2((f[1] as Vector3).x, (f[1] as Vector3).z)
			_solid_box("Chalet%d" % k, s, Transform3D(Basis(Vector3.UP, yaw), p + Vector3(0, s.y * 0.5, 0)), _mat(cols[k % cols.size()], 0.8), g)
			for r: float in [-1.0, 1.0]:
				_own(_mi("Roof", _box(Vector3(s.x + 1.0, 0.5, s.z * 0.6)), _mat(Color(0.95, 0.96, 1.0), 0.8), Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, r * 0.6), p + Vector3(0, s.y + s.z * 0.15, 0) + Basis(Vector3.UP, yaw) * Vector3(0, 0, r * s.z * 0.24))), g)
			_label(names[k % names.size()], p + Vector3(0, s.y * 0.7, 0) - (f[2] as Vector3) * side * (s.x * 0.5 + 0.1), -(f[2] as Vector3) * side, 50, Color(1, 0.95, 0.85), g)
			k += 1
		d += 22.0
	# A snowcat crossing on the service road (the AI waits for it).
	var cd := _nd("village", 20.0)
	var cf := _frame(cd)
	var a: Vector3 = (cf[0] as Vector3) - (cf[2] as Vector3) * 12.0
	var b: Vector3 = (cf[0] as Vector3) + (cf[2] as Vector3) * 12.0
	var m := Node3D.new()
	m.name = "SnowcatCrossing"
	m.set_script(load("res://scripts/mover.gd"))
	m.set("from", a)
	m.set("to", b)
	m.set("speed", 5.0)
	m.set("pause", 2.5)
	m.set("radius", 2.4)
	m.set("ai_wait", true)
	var body := Node3D.new()
	body.add_child(_mi("Cab", _box(Vector3(3.6, 2.4, 3.0)), _mat(Color(0.95, 0.35, 0.15), 0.6), Transform3D(Basis.IDENTITY, Vector3(0, 1.8, 0))))
	body.add_child(_mi("Treads", _box(Vector3(4.0, 0.9, 3.6)), _mat(Color(0.1, 0.1, 0.1), 0.8), Transform3D(Basis.IDENTITY, Vector3(0, 0.45, 0))))
	body.add_child(_mi("Blade", _box(Vector3(0.3, 1.2, 4.0)), _mat(Color(0.8, 0.8, 0.8), 0.4, 0.6), Transform3D(Basis.IDENTITY, Vector3(2.2, 0.7, 0))))
	m.add_child(body)
	_own(m, g)


# ---- Sector 7: night skiing
func _night() -> void:
	var g := _group("NightSkiing")
	var d0 := _nd("village_out", 8.0)
	var d1 := _nd("night_out", 8.0)
	var c: Vector3 = _frame((d0 + d1) * 0.5)[0]
	var dz := Area3D.new()
	dz.name = "Night"
	dz.set_script(load("res://scripts/dark_zone.gd"))
	dz.set("size", Vector3(110, 40, 160))
	dz.set("ambient", 0.12)
	dz.set("sun", 0.04)
	dz.set("fade", 0.8)
	dz.position = c + Vector3(0, 6, 0)
	_own(dz, g)
	# Floodlights on tall poles, alternating sides: long shadows.
	var pole := _mat(Color(0.3, 0.3, 0.32), 0.5, 0.6)
	var d := d0
	var i := 0
	while d < d1:
		var f := _frame(d)
		var side := -1.0 if i % 2 == 0 else 1.0
		var base: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * side * (_width_at(d) * 0.5 + 3.0)
		_own(_mi("FloodPole", _cyl(0.25, 12.0, 0.2, 8), pole, Transform3D(Basis.IDENTITY, base + Vector3(0, 6.0, 0))), g)
		_own(_mi("Lamp", _box(Vector3(1.6, 0.8, 0.8)), _mat(Color(1.0, 0.98, 0.9), 0.3, 0.0, 4.0), Transform3D(Basis.IDENTITY, base + Vector3(0, 12.2, 0))), g)
		var l := SpotLight3D.new()
		l.name = "Flood%d" % i
		l.light_color = Color(0.85, 0.92, 1.0)
		l.light_energy = 6.0
		l.spot_range = 40.0
		l.spot_angle = 38.0
		l.shadow_enabled = true
		var aim: Vector3 = (f[0] as Vector3) + (f[1] as Vector3) * 10.0
		l.transform = Transform3D(Basis.looking_at((aim - (base + Vector3(0, 12, 0))).normalized(), Vector3.UP), base + Vector3(0, 12.0, 0))
		_own(l, g)
		d += 22.0
		i += 1


# ---- the chairlift up the face
func _chairlift() -> void:
	var g := _group("Chairlift")
	var a := Vector3(-60, 0, 400)
	var b := Vector3(-30, 0, -40)
	var steel := _mat(Color(0.5, 0.5, 0.52), 0.4, 0.7)
	var n := 12
	var tops: Array = []
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		p.y = _ground_at(p.x, p.z)
		if _road_clear(p.x, p.z) < 3.0:
			p.x -= 8.0
			p.y = _ground_at(p.x, p.z)
		_own(_mi("Tower", _cyl(0.5, 12.0, 0.4, 8), steel, Transform3D(Basis.IDENTITY, p + Vector3(0, 6, 0))), g)
		_own(_mi("Crossarm", _box(Vector3(6.0, 0.5, 0.5)), steel, Transform3D(Basis.IDENTITY, p + Vector3(0, 12, 0))), g)
		tops.append(p + Vector3(0, 12, 0))
	var chair := _mat(Color(0.2, 0.3, 0.6), 0.5)
	for i in n:
		var p0: Vector3 = tops[i]
		var p1: Vector3 = tops[i + 1]
		for s: float in [-2.6, 2.6]:
			var q0 := p0 + Vector3(s, 0, 0)
			var q1 := p1 + Vector3(s, 0, 0)
			_own(_mi("Cable", _cyl(0.05, q0.distance_to(q1), -1.0, 4), steel, Transform3D(Basis.looking_at((q1 - q0).normalized(), Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5), (q0 + q1) * 0.5)), g)
			for k in 2:
				var cp := q0.lerp(q1, 0.33 + k * 0.33)
				_own(_mi("Chair", _box(Vector3(1.6, 0.3, 1.0)), chair, Transform3D(Basis.IDENTITY, cp + Vector3(0, -2.2, 0))), g)
				_own(_mi("Hanger", _cyl(0.04, 2.2, -1.0, 4), steel, Transform3D(Basis.IDENTITY, cp + Vector3(0, -1.1, 0))), g)
	_sfx_loop("LiftHum", "res://assets/sfx/hum_loop.wav", a + Vector3(0, 4, 0), -14.0, 24.0, g)
