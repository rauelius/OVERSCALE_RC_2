extends "res://tools/concept_kit.gd"
## Track: Flurry Ridge (Middlefield, CT), from the Connecticut track bible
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
	TRACK_NAME = "Flurry Ridge"
	MUSIC = "powder"
	KILL_HEIGHT = -15.0
	GRID_X0 = -320.0
	GRID_Z0 = -300.0
	GRID_X1 = 360.0
	GRID_Z1 = 540.0
	TERRAIN_SURFACE = "snow"
	TERRAIN_PARAMS = {"volcano": Vector2(9999, 9999), "lake": Vector3(9999, 9999, 1),
		"grass_a": Color(0.88, 0.9, 0.96), "grass_b": Color(0.78, 0.82, 0.92),
		"rock_a": Color(0.55, 0.56, 0.6), "rock_b": Color(0.4, 0.41, 0.45)}
	SKY = {"top": Color(0.35, 0.55, 0.9), "horizon": Color(0.85, 0.9, 0.97), "ground": Color(0.8, 0.84, 0.9), "saturation": 1.0}
	SUN = {"color": Color(1.0, 0.97, 0.92), "energy": 1.25, "rot": Vector3(-30, 150, 0)}
	# (Oct 8 restyle, from the level concept: a pink and gold sunset over
	# the snow, plowed asphalt roads, snowy pines, granite, an ice tunnel,
	# a chalet village with string lights, red gondolas, far mountains.)
	LOOK = {"sky": "bambanani_sunset", "sky_energy": 1.0, "warmth": 0.85, "sun_el": 13.0, "min_sun": 13.0,
		"sun_energy": 1.6, "ambient": 0.6, "haze": 0.0004, "saturation": 1.25, "nature": true, "kerbs": true,
		"asphalt": Color(2.5, 2.5, 2.75)}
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
	_pt(40, Y, 418, 18, 36, "grid")
	_pt(8, Y, 414, 18, 36, "start")
	_pt(-12, Y, 396, 16, 36, "")
	_pt(-12, Y, 365, 14, 36, "barrel_run")
	_pt(-10, 0.8, 334, 12, 30, "barrel", 1, 0, 0)
	_arc("barrel", Vector3(-10, 0.8, 334), Vector3(0, PEAK.y + 0.6, -36), 4.6, 16.0)
	# Sector 2: the summit snowfield, the view, then over the edge.
	_pt(0, PEAK.y, -36, 30, 30, "summit_land", 0, 1, 0)
	_pt(0, PEAK.y, -66, 26, 30, "summit", 0, 1, 0)
	_pt(-18, PEAK.y - 1.0, -96, 18, 36, "", 0, 1, 3)
	_pt(-50, PEAK.y - 4.0, -110, 14, 36, "", 0, 1, 3)
	# The snow tunnel: snow floor, a stretch of ice.
	_pt(-80, 101, -102, 13, 36, "tunnel_in", 0, 1, 3)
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
	_pt(10, 52, 224, 18, 36, "trails", 0, 1, 3)
	_pt(58, 48, 198, 18, 32, "", 0, 1, 3)
	_pt(108, 44, 212, 18, 36, "", 0, 1, 3)
	_pt(150, 40, 180, 18, 31, "trails2", 0, 1, 3)
	_pt(170, 37, 122, 16, 36, "", 0, 1, 3)
	# Sector 6: the mid-mountain village: tight service roads.
	_pt(174, 34, 72, 12, 36, "village", 0, 1, 3)
	_pt(158, 33, 42, 11, 36, "", 0, 1, 3)
	_pt(178, 32, 12, 11, 36, "", 0, 1, 3)
	_pt(200, 30, -18, 12, 36, "village_out", 0, 1, 3)
	# Sector 7: night skiing: dark, icy, narrow.
	_pt(210, 27, -68, 10, 31, "night", 0, 1, 3)
	_pt(190, 24, -108, 10, 31, "", 0, 1, 3)
	_pt(214, 21, -148, 10, 31, "", 0, 1, 3)
	_pt(244, 18, -122, 11, 31, "night_out", 0, 1, 3)
	# Sector 8: the final descent, long and fast, to the lodge.
	_pt(262, 14, -40, 16, 36, "descent", 0, 1, 3)
	_pt(252, 10, 80, 18, 36, "", 0, 1, 3)
	_pt(212, 6, 220, 18, 36, "descent2", 0, 1, 3)
	_pt(142, 3, 336, 18, 36, "", 0, 1, 3)
	_pt(84, 1, 404, 18, 36, "base", 0, 1, 3)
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
	_trees(1300, GRID_X0, GRID_Z0, GRID_X1, GRID_Z1, func(x, z, gy): return _road_clear(x, z) > 9.0 and gy < 95.0 and Vector2(x - BASE.x, z - BASE.y).length() > 90.0, _root, Color(0.12, 0.3, 0.16), Color(0.18, 0.36, 0.2), 9.0, Vector2(8.0, 16.0), true)
	_sfx_loop("SummitWind", "res://assets/sfx/wind_loop.wav", PEAK + Vector3(0, 4, 0), -6.0, 60.0, _root)
	_concept()


func _sign(text: String, pos: Vector3, facing: Vector3, col: Color, parent: Node, size := 60) -> void:
	var pole := _mat(Color(0.35, 0.25, 0.15), 0.8)
	_own(_mi("SignPost", _cyl(0.15, 3.0, -1.0, 6), pole, Transform3D(Basis.IDENTITY, pos + Vector3(0, 1.5, 0))), parent)
	var b := Basis.looking_at(-facing, Vector3.UP)
	_own(_mi("SignBoard", _box(Vector3(3.6, 1.2, 0.15)), _mat(col, 0.6), Transform3D(b, pos + Vector3(0, 3.2, 0))), parent)
	_label(text, pos + Vector3(0, 3.2, 0) + facing * 0.1, facing, size, Color(1, 1, 1), parent)


# ---- Sector 1: the base area
func _base_area() -> void:
	var g := _group("Base")
	var wood := _timber(0)
	var roof := _mat(Color(0.94, 0.96, 1.0), 0.75)
	# The lodge: big A-frame, warm windows.
	var lp := Vector3(70, 0.2, 470)
	_solid_box("Lodge", Vector3(50, 9, 26), Transform3D(Basis.IDENTITY, lp + Vector3(0, 4.5, 0)), wood, g)
	for s: float in [-1.0, 1.0]:
		_own(_mi("Roof", _box(Vector3(54, 0.8, 19)), roof, Transform3D(Basis(Vector3.RIGHT, s * 0.75), lp + Vector3(0, 13.0, s * 6.6))), g)
	for i in 6:
		_own(_mi("Window", _box(Vector3(5.0, 3.2, 0.2)), _mat(Color(1.0, 0.8, 0.45), 0.3, 0.0, 1.4), Transform3D(Basis.IDENTITY, lp + Vector3(-20 + i * 8, 4.0, -13.1))), g)
	_label("FLURRY RIDGE", lp + Vector3(0, 11.0, -13.2), Vector3(0, 0, -1), 260, Color(0.95, 0.3, 0.2), g)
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
	l.set("guard", true)   # (Nov 27, Rauel: every titan jump lands, like Hubbard Park's)
	l.set("lock_line", true)   # (and no steering out of it)
	_own(l, g)
	_label("FLURRY RIDGE  SUMMIT EXPRESS", p + Vector3(0, 15.5, 0) - dir * 2.0, -dir, 120, Color(1.0, 0.9, 0.5), g)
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
	var snow := ShaderMaterial.new()
	snow.shader = load("res://shaders/ice.gdshader")
	var ice := ShaderMaterial.new()
	ice.shader = snow.shader
	ice.set_shader_parameter("glow", 0.8)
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
				_own(_mi("Chunk", _box(Vector3(2.2, 1.4, 2.0)), snow, Transform3D(Basis(Vector3.UP, k * 0.9), (f[0] as Vector3) + (f[2] as Vector3) * (_width_at(d) * 0.5 + 1.0) * (1.0 if k % 2 == 0 else -1.0) + Vector3(0, 0.6, 0))), g)   # (against the wall, not on the road)
		d = dn
		i += 1
	for k in 6:
		_light("TunnelGlow%d" % k, _frame(lerpf(d0, d1, (k + 0.5) / 6.0))[0] + Vector3(0, 5.5, 0), Color(0.45, 0.75, 1.0), 2.2, 18.0, g)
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
			var cx := Transform3D(Basis(Vector3.UP, yaw), p + Vector3(0, s.y * 0.5, 0))
			_solid_box("Chalet%d" % k, s, cx, _timber(k), g)
			_chalets.append([Transform3D(Basis(Vector3.UP, yaw), p), s, -(f[2] as Vector3) * side])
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
		# (Stepped aside until it's clear of every road: one 8 m step put a
		# tower onto the next road over.)
		var x0 := p.x
		for off: float in [0.0, -8.0, 8.0, -16.0, 16.0, -24.0, 24.0, -32.0, 32.0]:
			p.x = x0 + off
			if _road_clear(p.x, p.z) >= 3.0:
				break
		p.y = _ground_at(p.x, p.z)
		_own(_mi("Tower", _cyl(0.5, 12.0, 0.4, 8), _mat(Color(0.3, 0.3, 0.33), 0.45, 0.6), Transform3D(Basis.IDENTITY, p + Vector3(0, 6, 0))), g)
		_own(_mi("Crossarm", _box(Vector3(6.0, 0.5, 0.5)), steel, Transform3D(Basis.IDENTITY, p + Vector3(0, 12, 0))), g)
		tops.append(p + Vector3(0, 12, 0))
	var chair := _mat(Color(0.82, 0.12, 0.1), 0.45)
	var cab_roof := _mat(Color(0.95, 0.95, 0.97), 0.5)
	var cab_glass := _mat(Color(0.2, 0.25, 0.3), 0.15, 0.3)
	for i in n:
		var p0: Vector3 = tops[i]
		var p1: Vector3 = tops[i + 1]
		for s: float in [-2.6, 2.6]:
			var q0 := p0 + Vector3(s, 0, 0)
			var q1 := p1 + Vector3(s, 0, 0)
			_own(_mi("Cable", _cyl(0.05, q0.distance_to(q1), -1.0, 4), steel, Transform3D(Basis.looking_at((q1 - q0).normalized(), Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5), (q0 + q1) * 0.5)), g)
			for k in 2:
				var cp := q0.lerp(q1, 0.33 + k * 0.33)
				var cb := Basis.looking_at(Vector3(q1.x - q0.x, 0, q1.z - q0.z).normalized(), Vector3.UP)
				_part(_box(Vector3(1.5, 1.4, 1.5)), chair, Transform3D(cb, cp + Vector3(0, -2.9, 0)))
				_part(_box(Vector3(1.56, 0.5, 1.2)), cab_glass, Transform3D(cb, cp + Vector3(0, -2.7, 0)))
				_part(_box(Vector3(1.7, 0.18, 1.7)), cab_roof, Transform3D(cb, cp + Vector3(0, -2.15, 0)))
				_own(_mi("Hanger", _cyl(0.04, 2.2, -1.0, 4), steel, Transform3D(Basis.IDENTITY, cp + Vector3(0, -1.1, 0))), g)
	_sfx_loop("LiftHum", "res://assets/sfx/hum_loop.wav", a + Vector3(0, 4, 0), -14.0, 24.0, g)


# ================================================================ concept
# (Oct 8 restyle, from design/concepts/powder_ridge.jpg: sunset light on
# the snow, plowed asphalt, snow-laden pines, granite with snow on top, the
# glowing ice tunnel with icicles and a granite portal, wooden kickers with
# flags, red gondolas, a summit lodge, a chalet village with lit windows,
# string lights and a clock tower, lamps and wooden fences along the road,
# a frozen waterfall, far mountains, forest and a frozen lake.)

var _chalets: Array = []      # [xform at the foot, size, front (toward the road)]
var _granite_m: ShaderMaterial
var _wood: StandardMaterial3D
var _wood_dark: StandardMaterial3D
var _snow_m: StandardMaterial3D
var _glow: StandardMaterial3D
var _iron: StandardMaterial3D
var _boulders: Array[ArrayMesh] = []
var _chunks: Array[ArrayMesh] = []
var _timbers: Array = []
var _pine: ArrayMesh


## Warm timber walls (planks, triplanar), a few shades.
func _timber(i: int) -> StandardMaterial3D:
	if _timbers.is_empty():
		for c: Color in [Color(0.72, 0.48, 0.3), Color(0.6, 0.38, 0.22), Color(0.78, 0.56, 0.36)]:
			_timbers.append(_tex_mat(c, "planks", 0.3, 0.85))
	return _timbers[i % _timbers.size()]


## A snow-laden pine, 1 m tall: a short trunk, four tiers of dark green
## each with snow on its top, faceted. Vertex colours.
func _pine_mesh() -> ArrayMesh:
	if _pine:
		return _pine
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 8
	var add_tri := func(a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
		for v: Vector3 in [a, b, c]:
			st.set_color(col)
			st.add_vertex(v)
	# Trunk.
	for k in 6:
		var a0 := TAU * k / 6.0
		var a1 := TAU * (k + 1) / 6.0
		var b0 := Vector3(cos(a0), 0, sin(a0)) * 0.045
		var b1 := Vector3(cos(a1), 0, sin(a1)) * 0.045
		var trunk := Color(0.32, 0.22, 0.14)
		add_tri.call(b0, b1 + Vector3.UP * 0.16, b1, trunk)
		add_tri.call(b0, b0 + Vector3.UP * 0.16, b1 + Vector3.UP * 0.16, trunk)
	var green := Color(0.13, 0.32, 0.2)
	var green2 := Color(0.17, 0.38, 0.23)
	var snow := Color(0.94, 0.96, 1.0)
	for t in 4:
		var yb := 0.12 + t * 0.2
		var yt := yb + 0.38
		var rb := 0.38 - t * 0.075
		var ym := yb + (yt - yb) * 0.42
		var rm := rb * 0.55
		var jag := 0.0
		for k in sides:
			var a0 := TAU * (k + 0.5 * (t % 2)) / sides
			var a1 := TAU * (k + 1 + 0.5 * (t % 2)) / sides
			var lo0 := Vector3(cos(a0) * rb, yb - 0.03 * float(k % 2), sin(a0) * rb)
			var lo1 := Vector3(cos(a1) * rb, yb - 0.03 * float((k + 1) % 2), sin(a1) * rb)
			var mi0 := Vector3(cos(a0) * rm, ym, sin(a0) * rm)
			var mi1 := Vector3(cos(a1) * rm, ym, sin(a1) * rm)
			var top := Vector3(0, yt, 0)
			var gc := green if k % 2 == 0 else green2
			add_tri.call(lo0, mi1, lo1, gc)
			add_tri.call(lo0, mi0, mi1, gc)
			# Snow from the middle ring up (a lumpy edge: every other face lower).
			var sc := snow.darkened(0.04 * float(k % 3))
			var dip := 0.04 if k % 2 == 0 else 0.0
			add_tri.call(mi0 + Vector3.UP * (0.005 - dip), top, mi1 + Vector3.UP * 0.005, sc)
			# Underside.
			add_tri.call(lo0, lo1, Vector3(0, yb + 0.02, 0), green.darkened(0.3))
			jag += dip
	st.generate_normals()
	_pine = st.commit()
	return _pine


## Every tree on the track (and the far forest): the snowy pine.
func _kit_trees(trunks: Array, _tints: Array, _conifer: bool, g: Node) -> void:
	var xf: Array = []
	var col: Array = []
	for i in trunks.size():
		var t: Transform3D = trunks[i]
		var h := t.basis.get_scale().y / 0.6 * 1.15
		var base := t.origin - Vector3.UP * (t.basis.get_scale().y / 0.6) * 0.3
		var w := _krng.randf_range(0.85, 1.15)
		xf.append(Transform3D(Basis.from_scale(Vector3(w, 1.0, w) * h).rotated(Vector3.UP, _krng.randf() * TAU), base - Vector3.UP * 0.2))
		var v := _krng.randf_range(0.88, 1.06)
		col.append(Color(v, v, v))
	var m := _vertex_color_mat(0.9)
	_scatter("SnowPines", _pine_mesh(), m, xf, col, g)


func _concept() -> void:
	var g := _group("Concept")
	_granite_m = ShaderMaterial.new()
	_granite_m.shader = load("res://shaders/granite.gdshader")
	_granite_m.set_shader_parameter("wet_y", -100.0)
	_granite_m.set_shader_parameter("light_col", Color(0.6, 0.6, 0.62))
	_granite_m.set_shader_parameter("dark_col", Color(0.38, 0.38, 0.41))
	_granite_m.set_shader_parameter("moss", Color(0.95, 0.97, 1.0))
	_granite_m.set_shader_parameter("moss_amount", 1.0)
	_granite_m.set_shader_parameter("moss_lo", 0.22)
	_granite_m.set_shader_parameter("moss_hi", 0.55)
	_wood = _mat(Color(0.52, 0.34, 0.2), 0.85)
	_wood_dark = _mat(Color(0.32, 0.2, 0.12), 0.85)
	_snow_m = _mat(Color(0.95, 0.97, 1.0), 0.75)
	_glow = _mat(Color(1.0, 0.74, 0.4), 0.3, 0.0, 2.6)
	_iron = _mat(Color(0.08, 0.08, 0.09), 0.45, 0.6)
	_rope = _mat(Color(0.95, 0.85, 0.6), 0.6)
	for i in 6:
		_boulders.append(_boulder_mesh(i * 11 + 3))
		_chunks.append(_chunk_mesh(i * 5 + 1))
	_road_rocks(g)
	_slope_rocks(g)
	_tunnel_dress(g)
	_kickers(g)
	_pipe_dress(g)
	_summit_lodge(g)
	_chalet_dress(g)
	_lodge_dress(g)
	_clock_tower(g)
	_lamps_and_fences(g)
	_frozen_falls(g)
	_far_view(g)
	_flush_parts(g)


func _rock(p: Vector3, size: float, blocky: bool, tall := 1.0) -> void:
	var m: ArrayMesh = (_chunks if blocky else _boulders)[rng.randi() % 6]
	var b := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, rng.randf_range(-0.12, 0.12))
	_part(m, _granite_m, Transform3D(b.scaled(Vector3(size, size * tall, size * rng.randf_range(0.8, 1.1))), p))


## Granite cuttings: wherever the hill rises beside the road, chunky rocks
## with snow on top line the uphill side (the concept's rocky road cuts).
func _road_rocks(_g0: Node) -> void:
	var d := 20.0
	while d < road_len - 10.0:
		var f := _frame(d)
		var p: Vector3 = f[0]
		var hw := _width_at(d) * 0.5
		for side: float in [-1.0, 1.0]:
			var q: Vector3 = p + (f[2] as Vector3) * side * (hw + 5.0)
			var gy := _ground_at(q.x, q.z)
			if gy < p.y + 1.2 or _road_clear(q.x, q.z) < 3.5:
				continue
			var size := rng.randf_range(4.0, 8.0)
			var r: Vector3 = p + (f[2] as Vector3) * side * (hw + 3.2 + size * 0.5)
			if _road_clear(r.x, r.z) < size * 0.35 + 2.4:
				continue
			_rock(Vector3(r.x, _ground_at(r.x, r.z) - size * 0.3, r.z), size, true, rng.randf_range(0.7, 1.2))
		d += rng.randf_range(9.0, 16.0)


## Outcrops on the open slopes, under the pines.
func _slope_rocks(_g0: Node) -> void:
	var made := 0
	var tries := 0
	while made < 70 and tries < 3000:
		tries += 1
		var x := rng.randf_range(GRID_X0 + 20, GRID_X1 - 20)
		var z := rng.randf_range(GRID_Z0 + 20, GRID_Z1 - 20)
		var gy := _ground_at(x, z)
		if gy < 8.0 or _road_clear(x, z) < 16.0:
			continue
		made += 1
		for k in rng.randi_range(2, 5):
			var size := rng.randf_range(4.0, 11.0)
			var q := Vector3(x + rng.randf_range(-7, 7), 0, z + rng.randf_range(-7, 7))
			if _road_clear(q.x, q.z) < size * 0.6 + 6.0:
				continue
			_rock(Vector3(q.x, _ground_at(q.x, q.z) - size * 0.3, q.z), size, k % 3 != 2, rng.randf_range(0.7, 1.3))


## The ice tunnel's portals (granite with snow piled on top), a snow bank
## over it, icicles all along the roof edges.
func _tunnel_dress(g0: Node) -> void:
	var g := _group("TunnelLook", g0)
	var d0 := _nd("tunnel_in")
	var d1 := _nd("tunnel_out")
	var ice_m := ShaderMaterial.new()
	ice_m.shader = load("res://shaders/ice.gdshader")
	ice_m.set_shader_parameter("glow", 0.9)
	for de: Array in [[d0, 1.0], [d1, -1.0]]:
		var f := _frame(float(de[0]))
		var p: Vector3 = f[0]
		var right: Vector3 = f[2]
		var fwd: Vector3 = (f[1] as Vector3) * float(de[1])
		var hw := _width_at(float(de[0])) * 0.5
		for s: float in [-1.0, 1.0]:
			for k in 3:
				var size := rng.randf_range(4.5, 7.0)
				var q := p + right * s * (hw + 1.0 + size * 0.5) + fwd * rng.randf_range(-1.0, 3.0)
				var gy := _ground_at(q.x, q.z)
				if gy < p.y - 1.5 and k > 0:
					continue
				_rock(Vector3(q.x, maxf(gy, p.y - 1.0) + k * 2.8 - 1.0, q.z), size, true, 0.9)
		for k in 3:
			var size := rng.randf_range(6.0, 8.0)
			_rock(p + right * (k - 1) * hw * 0.8 + fwd * 1.5 + Vector3.UP * 8.6, size, true, 0.6)
	# The bank over the tunnel.
	var d := d0 + 6.0
	while d < d1 - 6.0:
		var f := _frame(d)
		var yaw := atan2((f[1] as Vector3).x, (f[1] as Vector3).z)
		_part(_sphere(1.0, 10), _snow_m, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(_width_at(d) * 0.5 + 11.0, 2.4, 10.0)), (f[0] as Vector3) + Vector3.UP * 9.6))
		d += 9.0
	# Icicles hanging from both roof edges.
	var icicle := _cyl(0.0, 1.0, 0.22, 5)
	icicle.top_radius = 0.22
	icicle.bottom_radius = 0.0
	d = d0 + 1.0
	while d < d1:
		var f := _frame(d)
		var p: Vector3 = f[0]
		var hw := _width_at(d) * 0.5
		for s: float in [-1.0, 1.0]:
			var l := rng.randf_range(0.5, 1.8)
			var q := p + (f[2] as Vector3) * s * (hw - 0.4 - rng.randf_range(0.0, 0.6)) + Vector3.UP * (7.2 - l * 0.5)
			_part(icicle, ice_m, Transform3D(Basis.from_scale(Vector3(1, l, 1)), q))
		d += rng.randf_range(0.9, 1.8)


## Big wooden kickers on the hillside by the terrain park, snow on top,
## red flags; the park's own kicker gets a wooden frame.
func _kicker_at(foot: Vector3, yaw: float, length: float, width: float, height: float) -> void:
	var b := Basis(Vector3.UP, yaw)
	var pts := PackedVector3Array([Vector3(-width * 0.5, 0, length * 0.5), Vector3(width * 0.5, 0, length * 0.5), Vector3(-width * 0.5, 0, -length * 0.5), Vector3(width * 0.5, 0, -length * 0.5),
		Vector3(-width * 0.5, height, -length * 0.5), Vector3(width * 0.5, height, -length * 0.5)])
	_part(_hull_mesh(pts), _snow_m, Transform3D(b, foot))
	# The timber frame under the lip, cross braces on both sides.
	for s: float in [-1.0, 1.0]:
		var x := s * (width * 0.5 + 0.15)
		for k in 3:
			var z := -length * 0.5 + k * length * 0.25
			var h := height * (0.5 - z / length)
			_part(_box(Vector3(0.3, h, 0.3)), _wood, Transform3D(b, foot + b * Vector3(x, h * 0.5, z)))
		_beam(foot + b * Vector3(x, 0.2, -length * 0.5), foot + b * Vector3(x, height * 0.55, 0.0), 0.12, _wood_dark, 4)
		_beam(foot + b * Vector3(x, 0.2, 0.0), foot + b * Vector3(x, height * 0.9, -length * 0.4), 0.12, _wood_dark, 4)
		# Flags on the lip.
		var fp := foot + b * Vector3(s * (width * 0.5 + 0.6), height, -length * 0.5)
		_part(_cyl(0.05, 3.0, -1.0, 4), _iron, Transform3D(Basis.IDENTITY, fp + Vector3.UP * 1.5))
		_part(_box(Vector3(0.05, 0.8, 1.2)), _mat(Color(0.9, 0.15, 0.1), 0.6), Transform3D(b, fp + Vector3.UP * 2.6 + b * Vector3(0, 0, 0.6)))
	# A blue mountain mark on the face.
	var mark := PrismMesh.new()
	mark.size = Vector3(width * 0.45, height * 0.5, 0.05)
	_part(mark, _mat(Color(0.25, 0.45, 0.85), 0.5), Transform3D(b * Basis(Vector3.RIGHT, -atan2(height, length)), foot + b * Vector3(0, height * 0.5 + 0.08, 0.05)))


func _kickers(_g0: Node) -> void:
	var made := 0
	for spec: Array in [["park_in", -10.0, -1.0], ["park", -5.0, 1.0], ["park_out", 0.0, 1.0], ["trails", 30.0, -1.0], ["pipe_out", 0.0, 1.0]]:
		var d := _nd(spec[0], float(spec[1]))
		var f := _frame(d)
		var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * float(spec[2]) * (_width_at(d) * 0.5 + 18.0)
		if _road_clear(p.x, p.z) < 10.0:
			continue
		var yaw := atan2(-(f[2] as Vector3).x * float(spec[2]), -(f[2] as Vector3).z * float(spec[2])) + rng.randf_range(-0.4, 0.4)
		_kicker_at(Vector3(p.x, _ground_at(p.x, p.z) - 0.3, p.z), yaw, 12.0, 7.0, 4.0)
		made += 1


## Red and white poles with rope along both lips of the half-pipe.
func _pipe_dress(_g0: Node) -> void:
	var d := _nd("tunnel_out", 4.0)
	var d1 := _nd("pipe_out", -2.0)
	var prev := {}
	var red := _mat(Color(0.9, 0.15, 0.1), 0.5)
	var k := 0
	while d < d1:
		var f := _frame(d)
		for s: float in [-1.0, 1.0]:
			var lip: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * s * (_width_at(d) * 0.5 + PIPE_R + 2.2) + (f[3] as Vector3) * PIPE_R
			_part(_cyl(0.07, 1.4, -1.0, 6), red if k % 2 == 0 else _snow_m, Transform3D(Basis.IDENTITY, lip + Vector3.UP * 0.7))
			if prev.has(s):
				_swag(prev[s] + Vector3.UP * 1.2, lip + Vector3.UP * 1.2, 0.25, 0.03)
			prev[s] = lip
		d += 6.0
		k += 1


# ---------------------------------------------------------------- chalets
## A chalet's dressing over its box: a steep gable roof under snow with dark
## eaves, a white plaster base, lit windows with frames and shutters, a
## door, a balcony, a chimney.
func _dress_chalet(xf: Transform3D, s: Vector3, front: Vector3) -> void:
	var b := xf.basis
	var foot := xf.origin
	# Which local axis faces the road: the windows and door go on that side.
	var fz := (b.z).dot(front)
	var fx := (b.x).dot(front)
	var face_z := absf(fz) >= absf(fx)
	var sgn := signf(fz if face_z else fx)
	var roof_h := s.z * 0.55 if s.x >= s.z else s.x * 0.55
	var pr := PrismMesh.new()
	if s.x >= s.z:
		pr.size = Vector3(s.z + 1.6, roof_h, s.x + 1.4)
		_part(pr, _snow_m, Transform3D(b * Basis(Vector3.UP, PI * 0.5), foot + b * Vector3(0, s.y + roof_h * 0.5, 0)))
		var eave := PrismMesh.new()
		eave.size = Vector3(s.z + 1.8, roof_h + 0.15, s.x + 1.2)
		_part(eave, _wood_dark, Transform3D(b * Basis(Vector3.UP, PI * 0.5), foot + b * Vector3(0, s.y + roof_h * 0.5 - 0.22, 0)))
	else:
		pr.size = Vector3(s.x + 1.6, roof_h, s.z + 1.4)
		_part(pr, _snow_m, Transform3D(b, foot + b * Vector3(0, s.y + roof_h * 0.5, 0)))
		var eave := PrismMesh.new()
		eave.size = Vector3(s.x + 1.8, roof_h + 0.15, s.z + 1.2)
		_part(eave, _wood_dark, Transform3D(b, foot + b * Vector3(0, s.y + roof_h * 0.5 - 0.22, 0)))
	# Plaster base.
	_part(_box(Vector3(s.x + 0.12, 1.4, s.z + 0.12)), _mat(Color(0.92, 0.9, 0.85), 0.85), Transform3D(b, foot + b * Vector3(0, 0.7, 0)))
	# Windows on the front (two rows when tall enough), a door in the middle.
	var along := s.x if face_z else s.z
	var depth := s.z if face_z else s.x
	var n := maxi(2, int(along / 3.2))
	var rows := 2 if s.y > 5.0 else 1
	for r in rows:
		for i in n:
			var u := -along * 0.5 + along * (i + 0.5) / n
			if r == 0 and i == n / 2:
				continue
			var y := 2.2 + r * 2.4
			var lp := Vector3(u, y, sgn * (depth * 0.5 + 0.06)) if face_z else Vector3(sgn * (depth * 0.5 + 0.06), y, u)
			var ws := Vector3(1.1, 1.2, 0.08) if face_z else Vector3(0.08, 1.2, 1.1)
			var fs := Vector3(1.4, 1.5, 0.06) if face_z else Vector3(0.06, 1.5, 1.4)
			_part(_box(fs), _wood_dark, Transform3D(b, foot + b * (lp - (Vector3(0, 0, sgn * 0.02) if face_z else Vector3(sgn * 0.02, 0, 0)))))
			_part(_box(ws), _glow, Transform3D(b, foot + b * lp))
	var dp := Vector3(0, 1.1, sgn * (depth * 0.5 + 0.06)) if face_z else Vector3(sgn * (depth * 0.5 + 0.06), 1.1, 0)
	_part(_box(Vector3(1.2, 2.2, 0.1) if face_z else Vector3(0.1, 2.2, 1.2)), _wood_dark, Transform3D(b, foot + b * dp))
	# Balcony on tall ones.
	if rows == 2:
		var bp := Vector3(0, 3.6, sgn * (depth * 0.5 + 0.7)) if face_z else Vector3(sgn * (depth * 0.5 + 0.7), 3.6, 0)
		_part(_box(Vector3(along * 0.7, 0.2, 1.3) if face_z else Vector3(1.3, 0.2, along * 0.7)), _wood, Transform3D(b, foot + b * bp))
		_part(_box(Vector3(along * 0.7, 0.9, 0.1) if face_z else Vector3(0.1, 0.9, along * 0.7)), _wood_dark, Transform3D(b, foot + b * (bp + (Vector3(0, 0.5, sgn * 0.6) if face_z else Vector3(sgn * 0.6, 0.5, 0)))))
	# Chimney.
	_part(_box(Vector3(0.9, roof_h + 1.2, 0.9)), _blocks(Color(0.6, 0.58, 0.55), Color(0.48, 0.46, 0.44), Color(0.3, 0.3, 0.3), Vector2(0.5, 0.25), 0.04), Transform3D(b, foot + b * Vector3(s.x * 0.25, s.y + roof_h * 0.5 + 0.4, s.z * 0.15)))


func _chalet_dress(_g0: Node) -> void:
	for c: Array in _chalets:
		_dress_chalet(c[0], c[1], c[2])
	# String lights between neighbouring chalets on the same side.
	var bulb := _mat(Color(1.0, 0.82, 0.5), 0.3, 0.0, 3.0)
	for i in _chalets.size() - 2:
		var a: Array = _chalets[i]
		var b: Array = _chalets[i + 2]
		var pa: Vector3 = (a[0] as Transform3D).origin + Vector3.UP * ((a[1] as Vector3).y + 0.3) + (a[2] as Vector3) * ((a[1] as Vector3).z * 0.5)
		var pb: Vector3 = (b[0] as Transform3D).origin + Vector3.UP * ((b[1] as Vector3).y + 0.3) + (b[2] as Vector3) * ((b[1] as Vector3).z * 0.5)
		if pa.distance_to(pb) > 40.0:
			continue
		_swag(pa, pb, 1.6, 0.02)
		for k in 14:
			var t := (k + 0.5) / 14.0
			var q := pa.lerp(pb, t) + Vector3.DOWN * 1.6 * 4.0 * t * (1.0 - t)
			_part(_sphere(0.14, 6), bulb, Transform3D(Basis.IDENTITY, q + Vector3.DOWN * 0.15))


## The base lodge: snow on its roof, eaves, lights over the windows.
func _lodge_dress(_g0: Node) -> void:
	var lp := Vector3(70, 0.2, 470)
	var pr := PrismMesh.new()
	pr.size = Vector3(28.0, 9.0, 56.0)
	_part(pr, _snow_m, Transform3D(Basis(Vector3.UP, PI * 0.5), lp + Vector3(0, 13.6, 0)))
	var eave := PrismMesh.new()
	eave.size = Vector3(28.4, 9.2, 54.0)
	_part(eave, _wood_dark, Transform3D(Basis(Vector3.UP, PI * 0.5), lp + Vector3(0, 13.35, 0)))
	_part(_box(Vector3(50.2, 1.6, 26.2)), _mat(Color(0.92, 0.9, 0.85), 0.85), Transform3D(Basis.IDENTITY, lp + Vector3(0, 0.8, 0)))
	var bulb := _mat(Color(1.0, 0.82, 0.5), 0.3, 0.0, 3.0)
	for k in 40:
		_part(_sphere(0.16, 6), bulb, Transform3D(Basis.IDENTITY, lp + Vector3(-24.5 + k * 1.25, 8.6 - 0.4 * sin(PI * fmod(k, 8.0) / 8.0), -13.4)))


## The summit lodge, up past the snowfield's edge (the concept's hilltop
## chalet).
func _summit_lodge(g0: Node) -> void:
	var g := _group("SummitLodge", g0)
	for spec: Array in [[Vector3(52, 0, -30), 0.3, Vector3(16, 6.5, 11)], [Vector3(-44, 0, -16), -0.4, Vector3(10, 5.0, 8)]]:
		var c := PEAK + (spec[0] as Vector3)
		if _road_clear(c.x, c.z) < 12.0:
			continue
		c.y = _ground_at(c.x, c.z) - 0.4
		var s: Vector3 = spec[2]
		var xf := Transform3D(Basis(Vector3.UP, float(spec[1])), c)
		_solid_box("Chalet", s, Transform3D(xf.basis, c + Vector3(0, s.y * 0.5, 0)), _timber(1), g)
		_dress_chalet(xf, s, (PEAK - c) * Vector3(1, 0, 1))


## The village's clock tower (between the chalets, off the road).
func _clock_tower(g0: Node) -> void:
	var g := _group("ClockTower", g0)
	var d := _nd("village", -14.0)
	var f := _frame(d)
	var best := Vector3.ZERO
	for side: float in [1.0, -1.0]:
		var q: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * side * (_width_at(d) * 0.5 + 16.0)
		if _road_clear(q.x, q.z) > 9.0:
			best = q
			break
	if best == Vector3.ZERO:
		return
	best.y = _ground_at(best.x, best.z) - 0.3
	var s := Vector3(7, 16, 7)
	var face: Vector3 = ((f[0] as Vector3) - best) * Vector3(1, 0, 1)
	var b := Basis(Vector3.UP, atan2(face.x, face.z))
	_solid_box("ClockTower", s, Transform3D(b, best + Vector3(0, s.y * 0.5, 0)), _timber(2), g)
	var pr := PrismMesh.new()
	pr.size = Vector3(8.6, 5.0, 8.6)
	_part(pr, _snow_m, Transform3D(b, best + Vector3(0, s.y + 2.5, 0)))
	_part(pr, _snow_m, Transform3D(b * Basis(Vector3.UP, PI * 0.5), best + Vector3(0, s.y + 2.5, 0)))
	_part(_box(Vector3(7.4, 1.2, 7.4)), _wood_dark, Transform3D(b, best + Vector3(0, s.y - 0.4, 0)))
	# Clock faces on all four sides, lit.
	for k in 4:
		var kb := b * Basis(Vector3.UP, k * PI * 0.5)
		var cp := best + kb * Vector3(0, s.y - 3.0, 3.56)
		_part(_cyl(1.6, 0.12, -1.0, 16), _mat(Color(1.0, 0.96, 0.85), 0.4, 0.0, 1.6), Transform3D(kb * Basis(Vector3.RIGHT, PI * 0.5), cp))
		_part(_cyl(1.8, 0.1, -1.0, 16), _mat(Color(0.75, 0.6, 0.25), 0.3, 0.8), Transform3D(kb * Basis(Vector3.RIGHT, PI * 0.5), cp - kb * Vector3(0, 0, 0.04)))
		_part(_box(Vector3(0.12, 1.2, 0.05)), _iron, Transform3D(kb, cp + kb * Vector3(0, 0.5, 0.1)))
		_part(_box(Vector3(0.9, 0.12, 0.05)), _iron, Transform3D(kb, cp + kb * Vector3(0.4, 0, 0.12)))
	_part(_cyl(0.06, 3.0, -1.0, 4), _iron, Transform3D(Basis.IDENTITY, best + Vector3(0, s.y + 6.4, 0)))


# ---------------------------------------------------------------- along the road
## Black lantern lamps along the base, the village and the final descent,
## and wooden post-and-rail fences on the downhill side.
func _lamps_and_fences(g0: Node) -> void:
	var g := _group("Lamps", g0)
	var lamps := 0
	for span: Array in [["base", "start", 0.0], ["start", "barrel_run", 0.0], ["trails2", "village_out", 0.0], ["descent", "base", 0.0], ["summit", "tunnel_in", 0.0]]:
		var d0 := _nd(span[0])
		var d1 := _nd(span[1])
		if d1 < d0:
			d1 += road_len
		var d := d0 + 8.0
		var k := 0
		while d < d1 - 4.0:
			var dd := fposmod(d, road_len)
			var f := _frame(dd)
			var p: Vector3 = f[0]
			var hw := _width_at(dd) * 0.5
			# The lower side gets the fence, the other the lamps.
			var gl := _ground_at(p.x - (f[2] as Vector3).x * (hw + 3.0), p.z - (f[2] as Vector3).z * (hw + 3.0))
			var gr := _ground_at(p.x + (f[2] as Vector3).x * (hw + 3.0), p.z + (f[2] as Vector3).z * (hw + 3.0))
			var low := -1.0 if gl < gr else 1.0
			if k % 3 == 0:
				var q: Vector3 = p - (f[2] as Vector3) * low * (hw + 2.0)
				var gy := _ground_at(q.x, q.z)
				if absf(gy - p.y) < 1.5 and _box_clear(Transform3D(Basis.IDENTITY, Vector3(q.x, gy + 2.5, q.z)), Vector3(0.5, 5.0, 0.5), 0.6):
					var top := Vector3(q.x, gy + 4.6, q.z)
					_part(_cyl(0.11, 4.6, 0.08, 6), _iron, Transform3D(Basis.IDENTITY, Vector3(q.x, gy + 2.3, q.z)))
					_part(_cyl(0.06, 0.25, 0.32, 6), _iron, Transform3D(Basis.IDENTITY, top + Vector3(0, 0.55, 0)))
					_part(_box(Vector3(0.42, 0.55, 0.42)), _glow, Transform3D(Basis.IDENTITY, top + Vector3(0, 0.15, 0)))
					_part(_box(Vector3(0.5, 0.06, 0.5)), _iron, Transform3D(Basis.IDENTITY, top - Vector3(0, 0.14, 0)))
					if lamps < 24:
						var l := _light("Lamp%d" % lamps, top + Vector3(0, 0.1, 0), Color(1.0, 0.75, 0.45), 1.3, 9.0, g)
						l.shadow_enabled = false
						lamps += 1
			# Fence: posts every 3 m with two rails, a bit outside the barrier.
			var fq: Vector3 = p + (f[2] as Vector3) * low * (hw + 1.8)
			var fgy := _ground_at(fq.x, fq.z)
			if fgy > p.y - 3.0 and _road_clear(fq.x, fq.z) > 1.2:
				var nf := _frame(fposmod(d + 3.0, road_len))
				var nq: Vector3 = (nf[0] as Vector3) + (nf[2] as Vector3) * low * (_width_at(fposmod(d + 3.0, road_len)) * 0.5 + 1.8)
				var ngy := _ground_at(nq.x, nq.z)
				var top_a := Vector3(fq.x, maxf(fgy, p.y - 0.3), fq.z)
				var top_b := Vector3(nq.x, maxf(ngy, (nf[0] as Vector3).y - 0.3), nq.z)
				_part(_box(Vector3(0.22, 1.4, 0.22)), _wood, Transform3D(Basis.IDENTITY, top_a + Vector3(0, 0.55, 0)))
				for y: float in [0.6, 1.1]:
					_beam(top_a + Vector3(0, y, 0), top_b + Vector3(0, y, 0), 0.08, _wood, 4)
				_part(_box(Vector3(0.3, 0.12, 0.3)), _snow_m, Transform3D(Basis.IDENTITY, top_a + Vector3(0, 1.3, 0)))
			d += 3.0
			k += 1


## A frozen waterfall down a granite face across from the village (the
## concept's icefall), a frozen pool at its foot.
func _frozen_falls(g0: Node) -> void:
	var g := _group("FrozenFalls", g0)
	var ice_m := ShaderMaterial.new()
	ice_m.shader = load("res://shaders/ice.gdshader")
	ice_m.set_shader_parameter("glow", 0.6)
	# Find a steep spot: uphill from the trails, off the road.
	var best := Vector3.ZERO
	var best_drop := 0.0
	for i in 400:
		var x := rng.randf_range(40.0, 200.0)
		var z := rng.randf_range(60.0, 260.0)
		if _road_clear(x, z) < 24.0:
			continue
		var gy := _ground_at(x, z)
		var dir := Vector2(x - PEAK.x, z - PEAK.z).normalized()
		var lo := _ground_at(x + dir.x * 20.0, z + dir.y * 20.0)
		if _road_clear(x + dir.x * 20.0, z + dir.y * 20.0) < 14.0:
			continue
		if gy - lo > best_drop:
			best_drop = gy - lo
			best = Vector3(x, gy, z)
	if best == Vector3.ZERO:
		return
	var out := Vector3(best.x - PEAK.x, 0, best.z - PEAK.z).normalized()
	var side := out.cross(Vector3.UP)
	var top := best
	var foot := best + out * 20.0
	foot.y = _ground_at(foot.x, foot.z)
	# The rock face either side and behind.
	for k in 9:
		var size := rng.randf_range(7.0, 12.0)
		var t := rng.randf_range(0.0, 1.0)
		var q := top.lerp(foot, t) + side * (rng.randf_range(5.0, 10.0) * (1.0 if k % 2 == 0 else -1.0))
		_rock(Vector3(q.x, _ground_at(q.x, q.z) - size * 0.4, q.z), size, true, 1.2)
	for k in 4:
		var size := rng.randf_range(8.0, 12.0)
		_rock(top - out * 3.0 + side * (k - 1.5) * 6.0 + Vector3.DOWN * size * 0.2, size, true, 1.0)
	# The ice: stacked flattened columns down the face.
	for k in 14:
		var t := float(k) / 13.0
		var q := top.lerp(foot, t) + side * rng.randf_range(-2.5, 2.5)
		q.y = lerpf(top.y + 3.0, foot.y + 0.5, t)
		var h := (top.y - foot.y) * 0.22 + 3.0
		_part(_cyl(1.2, h, 1.6, 7), ice_m, Transform3D(Basis(Vector3.UP, rng.randf()).scaled(Vector3(rng.randf_range(1.0, 2.2), 1.0, 1.0)), q))
	_part(_cyl(9.0, 0.3, -1.0, 16), ice_m, Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 0.7)), foot + out * 6.0 + Vector3.UP * 0.1))


# ---------------------------------------------------------------- the far view
## Snow-capped mountains all round, a frozen lake and forest on the plain.
func _mountain_mesh(seed_n: int) -> ArrayMesh:
	var r2 := RandomNumberGenerator.new()
	r2.seed = seed_n
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 13
	var ring0: Array[Vector3] = []
	var ring1: Array[Vector3] = []
	for k in sides:
		var a := TAU * k / sides + r2.randf_range(-0.12, 0.12)
		ring0.append(Vector3(cos(a), 0, sin(a)) * r2.randf_range(0.75, 1.15))
		# Ridges: every other point of the upper ring reaches out and up.
		var ridge := k % 2 == 0
		ring1.append(Vector3(cos(a + 0.1), 0, sin(a + 0.1)) * (r2.randf_range(0.42, 0.6) if ridge else r2.randf_range(0.2, 0.32)) + Vector3.UP * (r2.randf_range(0.48, 0.62) if ridge else r2.randf_range(0.36, 0.46)))
	var peak := Vector3(r2.randf_range(-0.15, 0.15), 1.0, r2.randf_range(-0.15, 0.15))
	var rock := Color(0.22, 0.25, 0.36)
	var snow := Color(0.93, 0.95, 1.0)
	for k in sides:
		var a0 := ring0[k]
		var a1 := ring0[(k + 1) % sides]
		var b0 := ring1[k]
		var b1 := ring1[(k + 1) % sides]
		var lc := rock.lerp(snow, 0.25 if k % 2 == 0 else 0.0)
		for v: Vector3 in [a0, b1, a1, a0, b0, b1]:
			st.set_color(lc)
			st.add_vertex(v)
		for v: Vector3 in [b0, peak, b1]:
			st.set_color(snow)
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()


func _far_view(g0: Node) -> void:
	var g := _group("FarView", g0)
	var meshes: Array[ArrayMesh] = []
	for i in 4:
		meshes.append(_mountain_mesh(i * 31 + 7))
	var buckets: Array = [[], [], [], []]
	for k in 34:
		var a := TAU * k / 34.0 + rng.randf_range(-0.05, 0.05)
		var r := rng.randf_range(1350.0, 1900.0)
		var w := rng.randf_range(300.0, 560.0)
		var h := w * rng.randf_range(0.5, 0.8)
		(buckets[k % 4] as Array).append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(w, h, w)), Vector3(20 + cos(a) * r, -10.0, 120 + sin(a) * r)))
	for i in 4:
		_scatter("Mountains%d" % i, meshes[i], _vertex_color_mat(0.9), buckets[i], [], g)
	# The frozen lake off to the south-west, catching the sunset.
	var ice := _mat(Color(0.78, 0.85, 0.95), 0.08, 0.2)
	_own(_mi("FrozenLake", _cyl(1.0, 0.2, -1.0, 32), ice, Transform3D(Basis.from_scale(Vector3(260, 1, 170)), Vector3(-560, 0.35, 620))), g)
	# Forest on the plain all round.
	var trunks: Array = []
	var tries := 0
	while trunks.size() < 900 and tries < 6000:
		tries += 1
		var a := rng.randf() * TAU
		var r := rng.randf_range(420.0, 1100.0)
		var x := 20.0 + cos(a) * r
		var z := 120.0 + sin(a) * r
		if Vector2(x + 560.0, (z - 620.0) * 1.5).length() < 300.0:
			continue
		var hh := rng.randf_range(10.0, 20.0)
		trunks.append(Transform3D(Basis.from_scale(Vector3(1, hh * 0.6, 1)), Vector3(x, 0.2 + hh * 0.3, z)))
	_kit_trees(trunks, [], true, g)
