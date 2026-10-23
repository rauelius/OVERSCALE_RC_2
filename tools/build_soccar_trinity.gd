extends "res://tools/concept_kit.gd"
## WheelBall (was Soc-Car) arena 01: Trinity Stadium (Rauel's Soc-Car design doc, Oct 9).
## The shared field (SocField: the floor, the curved floor-to-wall fillet,
## rounded corners, the walls and ceiling, two identical goals, each with a
## 3-point mouth in the wall above it: SocField) on a raised
## demonstration platform in the middle of a full-size stadium at midday:
## bleachers, handrails, light towers and a big scoreboard dwarf it; a
## clear safety enclosure; a blue mat with amber goal trim. Round the
## platform: an equipment bench, transmitter cases, cable reels, a charger
## cart and folded team banners, all below the walls' sightline.
## Scenery outside the shell has no collision.
## Run: godot --headless --path . --script res://tools/build_soccar_trinity.gd

const F := preload("res://scripts/soccar/soc_field.gd")
const PLATFORM_Y := -6.0
const BLUE := Color(0.2, 0.5, 1.0)
const ORANGE := Color(1.0, 0.5, 0.12)
const AMBER := Color(1.0, 0.7, 0.2)
## The other arenas (Oct 23) extend this builder: the same shell, goals and
## pads, their own surroundings (_platform, _stadium, _props) and these looks.
## FIELD: soc_field.gdshader settings (mat_a, mat_b, line); BOARDS: the low
## boards' colour; GLASS: soc_glass.gdshader settings (tint, base_alpha).
var FIELD := {}
var BOARDS := Color(0.86, 0.88, 0.92)
var GLASS := {}


## A low-poly ring (TorusMesh's default is 4,096 triangles); big rings get
## more slices round so they stay round.
func _torus(inner: float, outer: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = inner
	t.outer_radius = outer
	t.rings = clampi(int(outer * 0.6), 14, 96)
	t.ring_segments = 6
	return t


func _configure() -> void:
	OUT = "res://scenes/soccar/trinity.tscn"
	TRACK_ID = "soccar_trinity"
	TRACK_NAME = "Trinity Stadium"
	ARENA = true
	USE_TERRAIN = false
	SUN = {"color": Color(1.0, 0.97, 0.92), "energy": 1.2, "rot": Vector3(-62, 140, 0)}
	SKY = {"top": Color(0.3, 0.52, 0.86), "horizon": Color(0.8, 0.86, 0.92), "ground": Color(0.3, 0.32, 0.28)}
	LOOK = {"sky": "table_mountain_2_puresky", "warmth": 0.15, "haze": 0.0004, "min_sun": 55.0}


func _features() -> void:
	var g := _group("Arena")
	_shell(g)
	_goals(g)
	_platform(g)
	_stadium(g)
	_props(g)
	_flush_parts(g)
	var mgr := _manager("SocManager", "res://scripts/soccar/soc_manager.gd", {"arena_name": TRACK_NAME, "music_track": "stadium"})
	mgr.position = Vector3.ZERO


# ---------------------------------------------------------------- the shell
## The perimeter at the wall plane, anticlockwise from the middle of the
## +X end: points and their outward normals. Breaks at the goal posts.
func _perimeter() -> Array:
	var hx := F.L * 0.5
	var hz := F.W * 0.5
	var rc := F.CORNER
	var pts: Array = []
	var seg := func(a: Vector3, b: Vector3, n: Vector3, breaks: Array) -> void:
		var ts: Array = [0.0]
		var steps := maxi(2, int(a.distance_to(b) / 3.0))
		for i in range(1, steps):
			ts.append(float(i) / steps)
		for t: float in breaks:
			ts.append(t)
		ts.sort()
		for t: float in ts:
			pts.append([a.lerp(b, t), n])
	var arc := func(c: Vector3, a0: float, a1: float) -> void:
		for i in 8:
			var a := lerpf(a0, a1, float(i) / 8.0)
			var n := Vector3(cos(a), 0, sin(a))
			pts.append([c + n * rc, n])
	var gb := (F.GOAL_W * 0.5) / (hz - rc)       # where the posts fall along an end
	var ub := (F.UP_W * 0.5) / (hz - rc)         # ...and the 3-point mouth's sides
	var end_breaks := [0.5 - gb * 0.5, 0.5 + gb * 0.5, 0.5 - ub * 0.5, 0.5 + ub * 0.5]
	# +X end, z from -(hz - rc) to +(hz - rc).
	seg.call(Vector3(hx, 0, -(hz - rc)), Vector3(hx, 0, hz - rc), Vector3.RIGHT, end_breaks)
	arc.call(Vector3(hx - rc, 0, hz - rc), 0.0, PI * 0.5)
	seg.call(Vector3(hx - rc, 0, hz), Vector3(-(hx - rc), 0, hz), Vector3.BACK, [])
	arc.call(Vector3(-(hx - rc), 0, hz - rc), PI * 0.5, PI)
	seg.call(Vector3(-hx, 0, hz - rc), Vector3(-hx, 0, -(hz - rc)), Vector3.LEFT, end_breaks)
	arc.call(Vector3(-(hx - rc), 0, -(hz - rc)), PI, PI * 1.5)
	seg.call(Vector3(-(hx - rc), 0, -hz), Vector3(hx - rc, 0, -hz), Vector3.FORWARD, [])
	arc.call(Vector3(hx - rc, 0, -(hz - rc)), PI * 1.5, TAU)
	# (Drop doubled points.)
	var out: Array = []
	for p: Array in pts:
		if out.is_empty() or ((out[-1] as Array)[0] as Vector3).distance_to(p[0]) > 0.05:
			out.append(p)
	if (out[0][0] as Vector3).distance_to(out[-1][0]) < 0.05:
		out.pop_back()
	return out


## The profile up the wall: [inset from the wall plane, height].
func _profile() -> Array:
	var pr: Array = []
	for k in 7:
		var a := PI * 0.5 * k / 6.0
		pr.append([F.FILLET - F.FILLET * sin(a), F.FILLET - F.FILLET * cos(a)])
	# The straight part of the wall, broken at the crossbar and at the
	# 3-point mouth's bottom and top (the builder leaves that hole open).
	var hs: Array = []
	for h: float in [F.GOAL_H, F.H * 0.5, F.UP_Y0, F.UP_Y1]:
		if not hs.has(h):
			hs.append(h)
	hs.sort()
	for h: float in hs:
		pr.append([0.0, h])
	for k in 7:
		var a := PI * 0.5 * k / 6.0
		pr.append([F.TOP_FILLET * (1.0 - cos(a)), F.H - F.TOP_FILLET + F.TOP_FILLET * sin(a)])
	return pr


func _shell(g0: Node) -> void:
	var g := _group("Shell", g0)
	var per := _perimeter()
	var pro := _profile()
	var hx := F.L * 0.5
	var walls := SurfaceTool.new()      # solid boards (low) + their collision
	walls.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glass := SurfaceTool.new()
	glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wall_faces := PackedVector3Array()
	var n := per.size()
	for i in n:
		var a: Array = per[i]
		var b: Array = per[(i + 1) % n]
		for k in pro.size() - 1:
			var q := [
				(a[0] as Vector3) - (a[1] as Vector3) * float(pro[k][0]) + Vector3.UP * float(pro[k][1]),
				(b[0] as Vector3) - (b[1] as Vector3) * float(pro[k][0]) + Vector3.UP * float(pro[k][1]),
				(b[0] as Vector3) - (b[1] as Vector3) * float(pro[k + 1][0]) + Vector3.UP * float(pro[k + 1][1]),
				(a[0] as Vector3) - (a[1] as Vector3) * float(pro[k + 1][0]) + Vector3.UP * float(pro[k + 1][1])]
			var c: Vector3 = ((q[0] as Vector3) + (q[1] as Vector3) + (q[2] as Vector3) + (q[3] as Vector3)) * 0.25
			# The goal mouths: no fillet or wall there below the crossbar.
			if absf(c.x) > hx - F.FILLET - 0.1 and absf(c.z) < F.GOAL_W * 0.5 and c.y < F.GOAL_H:
				continue
			# The 3-point mouths above them (SocField.add_upper_goals builds
			# the pocket, its car screen and its frame at load).
			if F.wall_hole(c):
				continue
			var tris := [q[0], q[1], q[2], q[0], q[2], q[3]]
			var st := walls if c.y < F.FILLET else glass
			for v: Vector3 in tris:
				st.set_uv(Vector2(c.x + c.z, v.y))
				st.add_vertex(v)
			wall_faces.append_array(PackedVector3Array(tris))
	# The floor: the inset outline, fanned from the middle, plus the strips
	# out into each goal mouth.
	var floor_st := SurfaceTool.new()
	floor_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var floor_faces := PackedVector3Array()
	var ceil_faces := PackedVector3Array()
	var ceil_st := SurfaceTool.new()
	ceil_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n:
		var a: Array = per[i]
		var b: Array = per[(i + 1) % n]
		var fa: Vector3 = (a[0] as Vector3) - (a[1] as Vector3) * F.FILLET
		var fb: Vector3 = (b[0] as Vector3) - (b[1] as Vector3) * F.FILLET
		for v: Vector3 in [Vector3.ZERO, fb, fa]:
			floor_st.set_uv(Vector2(v.x, v.z))
			floor_st.set_normal(Vector3.UP)
			floor_st.add_vertex(v)
			floor_faces.append(v)
		var ca: Vector3 = (a[0] as Vector3) - (a[1] as Vector3) * F.TOP_FILLET + Vector3.UP * F.H
		var cb: Vector3 = (b[0] as Vector3) - (b[1] as Vector3) * F.TOP_FILLET + Vector3.UP * F.H
		for v: Vector3 in [Vector3.UP * F.H, ca, cb]:
			ceil_st.set_uv(Vector2(v.x, v.z))
			ceil_st.add_vertex(v)
			ceil_faces.append(v)
	for sx: float in [-1.0, 1.0]:
		var x0 := sx * (hx - F.FILLET - 0.2)
		var x1 := sx * (hx + F.GOAL_D)
		var gz := F.GOAL_W * 0.5
		var quad := [Vector3(x0, 0, -gz), Vector3(x1, 0, -gz), Vector3(x1, 0, gz), Vector3(x0, 0, gz)]
		var order := [0, 2, 1, 0, 3, 2] if sx > 0.0 else [0, 1, 2, 0, 2, 3]
		for k: int in order:
			var v: Vector3 = quad[k]
			floor_st.set_uv(Vector2(v.x, v.z))
			floor_st.set_normal(Vector3.UP)
			floor_st.add_vertex(v)
			floor_faces.append(v)
	walls.generate_normals()
	glass.generate_normals()
	ceil_st.generate_normals()
	var field := ShaderMaterial.new()
	field.shader = load("res://shaders/soc_field.gdshader")
	for k: String in FIELD:
		field.set_shader_parameter(k, FIELD[k])
	var boards := _mat(BOARDS, 0.55)
	boards.cull_mode = BaseMaterial3D.CULL_DISABLED
	var gl := ShaderMaterial.new()
	gl.shader = load("res://shaders/soc_glass.gdshader")
	for k: String in GLASS:
		gl.set_shader_parameter(k, GLASS[k])
	_own(_mi("Floor", floor_st.commit(), field), g)
	_own(_mi("Boards", walls.commit(), boards), g)
	var gm := _mi("Enclosure", glass.commit(), gl)
	gm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(gm, g)
	var cm := _mi("Ceiling", ceil_st.commit(), gl)
	cm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(cm, g)
	# Collision: floor, walls and ceiling all hold the car (it drives up
	# them; SocRig lets go below the speed each needs).
	var all := PackedVector3Array(floor_faces)
	all.append_array(wall_faces)
	_trimesh_body("ShellBody", all, g, true)
	_trimesh_body("CeilingBody", ceil_faces, g, true)   # (holds you only near top speed: SocRig)
	# Trim: an amber line along the top of the boards, the team colour down
	# each half's sides.
	var trim := _mat(Color(0.95, 0.95, 0.97), 0.4, 0.0, 0.6)
	for i in n:
		var a: Array = per[i]
		var b: Array = per[(i + 1) % n]
		var pa: Vector3 = (a[0] as Vector3) + Vector3.UP * F.FILLET - (a[1] as Vector3) * 0.05
		var pb: Vector3 = (b[0] as Vector3) + Vector3.UP * F.FILLET - (b[1] as Vector3) * 0.05
		var mid := (pa + pb) * 0.5
		if absf(mid.x) > hx - 0.5 and absf(mid.z) < F.GOAL_W * 0.5:
			continue
		var col := _mat(BLUE if mid.x < 0.0 else ORANGE, 0.4, 0.0, 1.2) if absf(mid.x) > 4.0 else trim
		_beam(pa, pb, 0.18, col, 6)


func _trimesh_body(node_name: String, faces: PackedVector3Array, g: Node, magnetic: bool) -> void:
	var sb := StaticBody3D.new()
	sb.name = node_name
	var cs := CollisionShape3D.new()
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	sh.set_faces(faces)
	cs.shape = sh
	sb.add_child(cs)
	sb.set_meta("surface", "concrete")
	_own(sb, g)
	if magnetic:
		sb.add_to_group("magnetic", true)


# ---------------------------------------------------------------- goals
func _goals(g0: Node) -> void:
	var g := _group("Goals", g0)
	var hx := F.L * 0.5
	var gz := F.GOAL_W * 0.5
	for sx: float in [-1.0, 1.0]:
		var team_col := BLUE if sx < 0.0 else ORANGE
		var back_x := sx * (hx + F.GOAL_D)
		var inner := _mat(team_col.darkened(0.55), 0.7, 0.0, 0.25)
		# Back, sides and roof: solid, and plain inside (identical both ends).
		_solid_box("GoalBack", Vector3(1.0, F.GOAL_H + 1.0, F.GOAL_W + 2.0), Transform3D(Basis.IDENTITY, Vector3(back_x + sx * 0.5, (F.GOAL_H + 1.0) * 0.5, 0)), inner, g)
		for sz: float in [-1.0, 1.0]:
			_solid_box("GoalSide", Vector3(F.GOAL_D + 1.0, F.GOAL_H + 1.0, 1.0), Transform3D(Basis.IDENTITY, Vector3(sx * (hx + F.GOAL_D * 0.5 + 0.5), (F.GOAL_H + 1.0) * 0.5, sz * (gz + 0.5))), inner, g)
		_solid_box("GoalRoof", Vector3(F.GOAL_D + 1.0, 1.0, F.GOAL_W + 2.0), Transform3D(Basis.IDENTITY, Vector3(sx * (hx + F.GOAL_D * 0.5 + 0.5), F.GOAL_H + 0.5, 0)), inner, g)
		# The net: a glowing grid on the back wall.
		var net := _mat(team_col, 0.4, 0.0, 1.6)
		for k in 9:
			var z := -gz + k * F.GOAL_W / 8.0
			_part(_box(Vector3(0.12, F.GOAL_H, 0.12)), net, Transform3D(Basis.IDENTITY, Vector3(back_x - sx * 0.05, F.GOAL_H * 0.5, z)))
		for k in 4:
			_part(_box(Vector3(0.12, 0.12, F.GOAL_W)), net, Transform3D(Basis.IDENTITY, Vector3(back_x - sx * 0.05, 1.0 + k * (F.GOAL_H - 1.0) / 3.0, 0)))
		# Amber posts and crossbar round the mouth (the frame you aim at).
		var frame := _mat(AMBER, 0.35, 0.0, 1.4)
		for sz: float in [-1.0, 1.0]:
			_part(_box(Vector3(0.6, F.GOAL_H, 0.6)), frame, Transform3D(Basis.IDENTITY, Vector3(sx * hx, F.GOAL_H * 0.5, sz * gz)))
		_part(_box(Vector3(0.6, 0.6, F.GOAL_W + 0.6)), frame, Transform3D(Basis.IDENTITY, Vector3(sx * hx, F.GOAL_H, 0)))
		# The goal line on the floor.
		_part(_box(Vector3(0.5, 0.04, F.GOAL_W)), _mat(Color(0.95, 0.95, 0.95), 0.6, 0.0, 0.5), Transform3D(Basis.IDENTITY, Vector3(sx * hx, 0.03, 0)))
		var l := _light("GoalLight", Vector3(sx * (hx + F.GOAL_D * 0.5), F.GOAL_H - 1.5, 0), team_col, 1.2, 16.0, g)
		l.shadow_enabled = false
		# Outside: a service tunnel (blue end) and a media gantry (orange).
		var out_x := sx * (hx + F.GOAL_D + 1.2)
		if sx < 0.0:
			# (A low arch over a dark tunnel mouth.)
			_part(_box(Vector3(8.0, 6.0, 20.0)), _mat(Color(0.55, 0.57, 0.6), 0.7), Transform3D(Basis.IDENTITY, Vector3(out_x - 4.0, 3.0, 0)))
			_part(_box(Vector3(8.2, 4.0, 10.0)), _mat(Color(0.05, 0.05, 0.06), 0.9), Transform3D(Basis.IDENTITY, Vector3(out_x - 4.0, 2.0, 0)))
		else:
			for k in 3:
				_part(_box(Vector3(0.5, 16.0, 0.5)), _mat(Color(0.3, 0.3, 0.32), 0.4, 0.7), Transform3D(Basis.IDENTITY, Vector3(out_x + 4.0, 8.0, -12.0 + k * 12.0)))
			_part(_box(Vector3(6.0, 0.6, 30.0)), _mat(Color(0.3, 0.3, 0.32), 0.4, 0.7), Transform3D(Basis.IDENTITY, Vector3(out_x + 4.0, 16.0, 0)))
			for k in 4:
				_part(_box(Vector3(1.4, 1.4, 2.2)), _mat(Color(0.12, 0.12, 0.13), 0.4), Transform3D(Basis.IDENTITY, Vector3(out_x + 4.0, 17.0, -9.0 + k * 6.0)))


# ---------------------------------------------------------------- platform
func _platform(g0: Node) -> void:
	var g := _group("Platform", g0)
	var m := 16.0
	var slab := _mat(Color(0.2, 0.21, 0.24), 0.6)
	_part(_box(Vector3(F.L + F.GOAL_D * 2.0 + m * 2.0, -PLATFORM_Y, F.W + m * 2.0)), slab, Transform3D(Basis.IDENTITY, Vector3(0, PLATFORM_Y * 0.5 - 0.02, 0)))
	_part(_box(Vector3(F.L + F.GOAL_D * 2.0 + m * 2.0 + 0.4, 0.4, F.W + m * 2.0 + 0.4)), _mat(AMBER, 0.4, 0.0, 0.8), Transform3D(Basis.IDENTITY, Vector3(0, -0.25, 0)))
	# Handrails round the platform's edge.
	var rail := _mat(Color(0.8, 0.82, 0.85), 0.3, 0.8)
	var hx := (F.L + F.GOAL_D * 2.0) * 0.5 + m - 1.0
	var hz := F.W * 0.5 + m - 1.0
	for side in 4:
		var a: Vector3
		var b: Vector3
		match side:
			0: a = Vector3(-hx, 0, -hz); b = Vector3(hx, 0, -hz)
			1: a = Vector3(hx, 0, -hz); b = Vector3(hx, 0, hz)
			2: a = Vector3(hx, 0, hz); b = Vector3(-hx, 0, hz)
			_: a = Vector3(-hx, 0, hz); b = Vector3(-hx, 0, -hz)
		var steps := int(a.distance_to(b) / 6.0)
		for i in steps + 1:
			var p := a.lerp(b, float(i) / steps)
			_part(_cyl(0.15, 3.0, 0.15, 6), rail, Transform3D(Basis.IDENTITY, p + Vector3(0, 1.5, 0)))
		_beam(a + Vector3(0, 3.0, 0), b + Vector3(0, 3.0, 0), 0.14, rail, 6)
		_beam(a + Vector3(0, 1.6, 0), b + Vector3(0, 1.6, 0), 0.1, rail, 6)
	# The stadium floor far below the table: turf.
	var turf := _tex_mat(Color(0.26, 0.48, 0.2), "sand", 0.05, 0.95)
	_part(_box(Vector3(900, 1.0, 800)), turf, Transform3D(Basis.IDENTITY, Vector3(0, PLATFORM_Y - 0.5, 0)))


# ---------------------------------------------------------------- stadium
func _stadium(g0: Node) -> void:
	var g := _group("Stadium", g0)
	var concrete := _mat(Color(0.62, 0.62, 0.64), 0.85)
	var seat_cols := [Color(0.15, 0.3, 0.7), Color(0.18, 0.35, 0.75), Color(0.85, 0.85, 0.88)]
	var crowd := [Color(0.9, 0.3, 0.25), Color(0.95, 0.85, 0.3), Color(0.2, 0.4, 0.8), Color(0.95, 0.95, 0.95), Color(0.3, 0.7, 0.4), Color(0.95, 0.55, 0.2), Color(0.15, 0.15, 0.18)]
	# Bleachers on all four sides: rows stepping up and back.
	var specs := [[Vector3(0, 0, -1), 230.0, 150.0], [Vector3(0, 0, 1), 230.0, 150.0], [Vector3(1, 0, 0), 190.0, 190.0], [Vector3(-1, 0, 0), 190.0, 190.0]]
	for sp: Array in specs:
		var out: Vector3 = sp[0]
		var length: float = sp[1]
		var dist: float = sp[2]
		var bas := Basis(out.cross(Vector3.UP) * -1.0, Vector3.UP, out)
		for row in 22:
			var y := PLATFORM_Y + row * 3.0
			var d := dist + row * 5.0
			var c := out * d
			var hgt := 3.0 + row * 3.0
			_part(_box(Vector3(length + row * 6.0, hgt, 5.0)), concrete, Transform3D(bas, c + Vector3(0, PLATFORM_Y + hgt * 0.5, 0)))
			# Seats and people: a band of colour along each row.
			var segs := int((length + row * 6.0) / 4.0)
			for k in segs:
				var u := -((length + row * 6.0) * 0.5) + (k + 0.5) * (length + row * 6.0) / segs
				var p: Vector3 = c + bas.x * u + Vector3(0, y + 3.0, 0) - out * 1.0
				var full := rng.randf() < 0.75
				var col: Color = crowd[rng.randi() % crowd.size()] if full else seat_cols[row % 3]
				_part(_box(Vector3(3.0, 4.2 if full else 1.2, 2.4)), _mat(col, 0.8), Transform3D(bas, p + Vector3(0, 2.1 if full else 0.6, 0)))
		# A roof edge over the top rows.
		_part(_box(Vector3(length + 150.0, 2.0, 30.0)), _mat(Color(0.85, 0.86, 0.9), 0.5, 0.3), Transform3D(bas, out * (dist + 22 * 5.0 - 10.0) + Vector3(0, PLATFORM_Y + 22 * 3.0 + 14.0, 0)))
	# Light towers in the corners.
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var base := Vector3(sx * 215.0, PLATFORM_Y, sz * 180.0)
			_part(_cyl(2.0, 110.0, 1.4, 10), _mat(Color(0.5, 0.52, 0.55), 0.4, 0.6), Transform3D(Basis.IDENTITY, base + Vector3(0, 55.0, 0)))
			var face := Basis.looking_at(-Vector3(base.x, 0, base.z).normalized(), Vector3.UP)
			_part(_box(Vector3(26.0, 16.0, 2.0)), _mat(Color(0.25, 0.25, 0.27), 0.5), Transform3D(face, base + Vector3(0, 112.0, 0)))
			for i in 4:
				for j in 3:
					_part(_box(Vector3(5.0, 3.8, 0.6)), _mat(Color(1.0, 0.98, 0.9), 0.3, 0.0, 4.0), Transform3D(face, base + Vector3(0, 112.0, 0) + face * Vector3(-9.0 + i * 6.0, -5.0 + j * 5.0, -1.2)))
	# The scoreboard over the north stand.
	var sb := Vector3(0, PLATFORM_Y + 100.0, -300.0)
	_part(_box(Vector3(90.0, 36.0, 4.0)), _mat(Color(0.08, 0.08, 0.1), 0.5), Transform3D(Basis.IDENTITY, sb))
	_part(_box(Vector3(84.0, 30.0, 0.4)), _mat(Color(0.1, 0.25, 0.55), 0.3, 0.0, 1.4), Transform3D(Basis.IDENTITY, sb + Vector3(0, 0, 2.2)))
	_label("WHEELBALL", sb + Vector3(0, 6.0, 2.6), Vector3(0, 0, 1), 1400, Color(1.0, 0.75, 0.3), g)
	_label(TRACK_NAME.to_upper(), sb + Vector3(0, -8.0, 2.6), Vector3(0, 0, 1), 520, Color(0.9, 0.95, 1.0), g)
	for s: float in [-1.0, 1.0]:
		_part(_box(Vector3(3.0, 70.0, 3.0)), _mat(Color(0.3, 0.3, 0.32), 0.4, 0.6), Transform3D(Basis.IDENTITY, sb + Vector3(s * 35.0, -45.0, -1.0)))
	# Team banners hanging from the roof edges (they don't move inside).
	for i in 10:
		var x := -100.0 + i * 22.0
		var col := BLUE if i < 5 else ORANGE
		_part(_box(Vector3(12.0, 30.0, 0.4)), _mat(col, 0.7, 0.0, 0.2), Transform3D(Basis.IDENTITY, Vector3(x, PLATFORM_Y + 66.0, 258.0)))


# ---------------------------------------------------------------- props
func _props(g0: Node) -> void:
	var _g := g0
	var hz := F.W * 0.5
	# The equipment bench down the south side, cases on it.
	var wood := _tex_mat(Color(0.72, 0.55, 0.38), "planks", 0.2, 0.8)
	var metal := _mat(Color(0.25, 0.26, 0.28), 0.4, 0.6)
	var bz := hz + 9.0
	_part(_box(Vector3(40.0, 0.5, 4.0)), wood, Transform3D(Basis.IDENTITY, Vector3(0, 2.6, bz)))
	for sx: float in [-18.0, 18.0]:
		_part(_box(Vector3(0.5, 2.6, 3.6)), metal, Transform3D(Basis.IDENTITY, Vector3(sx, 1.3, bz)))
	# Transmitter cases (open, with the sticks and an antenna).
	for i in 3:
		var p := Vector3(-14.0 + i * 12.0, 2.85, bz)
		_part(_box(Vector3(3.2, 1.4, 2.2)), _mat(Color(0.12, 0.12, 0.14), 0.5), Transform3D(Basis.IDENTITY, p + Vector3(0, 0.7, 0)))
		_part(_box(Vector3(3.0, 0.1, 2.0)), _mat(Color(0.35, 0.35, 0.4), 0.8), Transform3D(Basis.IDENTITY, p + Vector3(0, 1.42, 0)))
		_part(_box(Vector3(1.6, 0.8, 1.0)), _mat(BLUE if i != 1 else ORANGE, 0.4), Transform3D(Basis.IDENTITY, p + Vector3(0, 1.8, 0)))
		_part(_cyl(0.05, 3.0, 0.03, 5), metal, Transform3D(Basis(Vector3.RIGHT, -0.2), p + Vector3(0.6, 3.6, -0.3)))
	# Cable reels and a charger cart at the corners of the platform.
	for sx: float in [-1.0, 1.0]:
		var c := Vector3(sx * (F.L * 0.5 + F.GOAL_D + 6.0), 0, hz + 6.0)
		_part(_cyl(2.0, 1.4, 2.0, 16), _mat(Color(0.9, 0.55, 0.15), 0.6), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), c + Vector3(0, 2.0, 0)))
		_part(_cyl(1.3, 1.5, 1.3, 16), _mat(Color(0.1, 0.1, 0.1), 0.7), Transform3D(Basis(Vector3.RIGHT, PI * 0.5), c + Vector3(0, 2.0, 0)))
		var cart := Vector3(sx * (F.L * 0.5 + 4.0), 0, -(hz + 8.0))
		_part(_box(Vector3(5.0, 2.2, 3.0)), _mat(Color(0.75, 0.77, 0.8), 0.4, 0.5), Transform3D(Basis.IDENTITY, cart + Vector3(0, 1.8, 0)))
		for k in 4:
			_part(_box(Vector3(0.8, 0.5, 2.4)), _mat(Color(0.2, 0.9, 0.4) if k % 2 == 0 else Color(1.0, 0.7, 0.2), 0.3, 0.0, 2.0), Transform3D(Basis.IDENTITY, cart + Vector3(-1.8 + k * 1.2, 3.1, 0)))
		for w: float in [-1.8, 1.8]:
			_part(_cyl(0.45, 0.4, 0.45, 10), _mat(Color(0.08, 0.08, 0.08), 0.8), Transform3D(Basis(Vector3.FORWARD, PI * 0.5), cart + Vector3(w, 0.45, 1.6)))
		# A folded team banner leaning on the rail.
		_part(_box(Vector3(6.0, 0.4, 3.0)), _mat(BLUE if sx < 0.0 else ORANGE, 0.7), Transform3D(Basis.IDENTITY, Vector3(sx * 30.0, 0.2, -(hz + 10.0))))
