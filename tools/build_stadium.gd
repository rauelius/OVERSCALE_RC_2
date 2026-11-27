extends SceneTree
## Build-time helper: generates scenes/tracks/dirt_stadium.tscn.
##
## Track 2 — "Dirt Stadium": an indoor RC dirt track at night, after the
## principles in Rauel's concept doc (design/track-2-dirt-stadium-concept.md),
## on a layout of our own: the road folds back through one rectangular arena.
##   start straight on the south wall: 4 rollers → BIG hill
##   up the west wall, a technical kink, U-turn → a road running right
##     beside the west wall road the other way (berms between)
##   two big hills on a broad bend → wide mogul field (pick your line)
##   tight U-turn → three-hill rhythm → hairpin
##   long central straight: 6 whoops (or the grind rail over them) → a dip
##   back to the east wall, round the north wall, then a climbing ramp that
##   points straight at the central straight: the CROSSOVER JUMP over it
##   (miss it and you drop onto the central straight below)
##   land, a quieter S-bend, the final perimeter bend to the line
## The main road starts on the jump's landing deck and ends at the lip, so
## the jump is the gap between its end and its start (like the canyon).
##
## Run:  godot --headless --path . --script res://tools/build_stadium.gd

const OUT := "res://scenes/tracks/dirt_stadium.tscn"
const ARENA_X := 200.0   # half sizes of the floor inside the walls
const ARENA_Z := 160.0

var _root: Node3D
var main_curve: Curve3D
var main_path: Path3D
var ctrl: Array = []        # control points: [x, z, width]
var ctrl_d: Array = []      # distance along the road of each control point
var dense: Array = []       # [Vector3 position, width, distance]
var road_len := 0.0   # length of the built road
var len2d := 0.0      # length measured flat (what the bump layout uses)


func _init() -> void:
	_root = Node3D.new()
	_root.name = "DirtStadium"
	_build()
	print("painted signs: %d" % SignArt.swap_all(_root, []))   # (Nov 26)
	SignBoards.fit(_root)   # (Nov 26: each sign fills its board)
	SignOverrides.apply(_root, str(OUT).get_file())   # (Nov 27: single-sign fixes from Rauel's playtest)
	var packed := PackedScene.new()
	assert(packed.pack(_root) == OK)
	print("saved dirt_stadium.tscn: ", ResourceSaver.save(packed, OUT))
	quit()


# ---------------------------------------------------------------- helpers
func _own(node: Node, parent: Node) -> Node:
	parent.add_child(node)
	node.owner = _root
	for c in node.get_children():
		_own_rec(c)
	return node

func _own_rec(n: Node) -> void:
	n.owner = _root
	for c in n.get_children():
		_own_rec(c)

func _instance(path: String, parent: Node, node_name: String) -> Node:
	var inst := (load(path) as PackedScene).instantiate()
	inst.name = node_name
	parent.add_child(inst)
	inst.owner = _root
	return inst

func _group(node_name: String, parent: Node = null) -> Node3D:
	var g := Node3D.new()
	g.name = node_name
	_own(g, parent if parent else _root)
	return g

func _mat(color: Color, rough := 0.7, metal := 0.0, emit := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emit
	return m

func _mesh_node(node_name: String, mesh: Mesh, mat: Material, xform := Transform3D.IDENTITY) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = xform
	return mi

func _box(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b

func _cyl(radius: float, height: float, top := -1.0) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = radius if top < 0.0 else top
	c.bottom_radius = radius
	c.height = height
	c.radial_segments = 20
	return c

func _solid_box(node_name: String, size: Vector3, xform: Transform3D, mat: Material, parent: Node) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = node_name
	sb.transform = xform
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	sb.add_child(cs)
	sb.add_child(_mesh_node("Mesh", _box(size), mat))
	_own(sb, parent)
	return sb

func _curve(pts: Array) -> Curve3D:
	var c := Curve3D.new()
	c.bake_interval = 0.5
	for i in pts.size():
		var p: Vector3 = pts[i]
		var prev: Vector3 = pts[maxi(i - 1, 0)]
		var next: Vector3 = pts[mini(i + 1, pts.size() - 1)]
		var h := (next - prev) * 0.17
		if i == 0 or i == pts.size() - 1:
			h = (next - prev) * 0.25
		c.add_point(p, -h, h)
	return c

func _frame(d: float) -> Array:
	var total := main_curve.get_baked_length()
	d = clampf(d, 0.0, total)
	var p := main_curve.sample_baked(d, true)
	var a := main_curve.sample_baked(clampf(d - 0.5, 0.0, total), true)
	var b := main_curve.sample_baked(clampf(d + 0.5, 0.0, total), true)
	var fwd := (b - a).normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	var up := right.cross(fwd).normalized()
	return [p, fwd, right, up]

func _xform_on(d: float, lateral := 0.0, lift := 0.0) -> Transform3D:
	var f := _frame(d)
	var pos: Vector3 = f[0] + f[2] * lateral + f[3] * lift
	return Transform3D(Basis.looking_at(f[1], f[3]), pos)

## Distance along the built road of control point i (+ extra).
func _cd(i: int, extra := 0.0) -> float:
	# ctrl_d is measured flat (2D); the built road is a little longer (hills).
	return float(ctrl_d[i]) * road_len / len2d + extra


# ---------------------------------------------------------------- layout
# Control points in driving order: [x, z, width]. x is east, z is south.
# A 4th entry "+" marks an extra shaping point that doesn't get a number
# (so adding one doesn't renumber everything that refers to the points).
func _control_points() -> Array:
	return [
		[100, 12, 26],    # 0  landing deck (after the crossover jump), heading south
		[100, 40, 26],    # 1
		[102, 70, 24],    # 2
		[125, 92, 24],    # 3  quiet S-bend: left...
		[152, 96, 20],    # 4
		[175, 99, 18, "+"],
		[188, 116, 18],   # 5  ...final perimeter bend (a U-turn onto the south wall)
		[175, 133, 20, "+"],
		[150, 136, 28],   # 6  south wall, heading west
		[110, 134, 28],   # 7  START / FINISH
		[60, 134, 28],    # 8  four rollers
		[10, 134, 28],    # 9
		[-40, 134, 28],   # 10 BIG hill
		[-90, 134, 28],   # 11
		[-140, 132, 26],  # 12
		[-172, 114, 24],  # 13 SW corner, turning north
		[-182, 75, 22],   # 14 west wall, heading north
		[-182, 30, 22],   # 15
		[-174, 0, 22],    # 16 technical kink
		[-186, -30, 22],  # 17
		[-180, -62, 22],  # 18 NW U-turn (right)
		[-164, -86, 22],  # 19
		[-141, -91, 22],  # 20
		[-124, -74, 22],  # 21
		[-130, -45, 22],  # 22 heading south, right beside the west-wall road
		[-130, -10, 22],  # 23
		[-130, 22, 24],   # 24 big hill A
		[-124, 54, 24],   # 25 broad left bend
		[-104, 76, 28],   # 26 big hill B on the bend
		[-75, 84, 36],    # 27 MOGUL FIELD (wide)
		[-38, 82, 36],    # 28
		[-4, 80, 34],     # 29
		[22, 78, 26],     # 30 tight U-turn (left)
		[42, 66, 22],     # 31
		[46, 47, 22],     # 32
		[33, 33, 22],     # 33
		[10, 30, 20],     # 34 three-hill rhythm, heading west
		[-20, 30, 20],    # 35
		[-50, 30, 20],    # 36
		[-70, 29, 18],    # 37 hairpin (right)
		[-84, 24, 18, "+"],
		[-90, 10, 18],    # 38
		[-84, -4, 18, "+"],
		[-70, -9, 20],    # 39
		[-55, -10, 24],   # 40 LONG CENTRAL STRAIGHT, heading east: six whoops
		[-20, -10, 24],   # 41
		[20, -10, 24],    # 42
		[60, -10, 24],    # 43 the dip
		[100, -10, 24],   # 44 (the crossover jump flies over here)
		[135, -12, 24],   # 45
		[162, -30, 22],   # 46 back to the east wall, heading north
		[177, -62, 22],   # 47
		[178, -102, 22],  # 48
		[164, -130, 22],  # 49 NE corner, turning west
		[135, -141, 22],  # 50 north wall
		[110, -128, 22],  # 51 turning south toward the central straight...
		[100, -104, 22],  # 52 ...and climbing
		[100, -70, 22],   # 53
		[100, -32, 22],   # 54 the LIP
	]

# Bumps along the road: [type, control point, offset past it, ...]
#   roller/hill: length, height     dip: length, depth
const LANDING_H := 6.5
const LANDING_LEN := 42.0
const LIP_H := 10.5
const RAMP_LEN := 72.0

func _features() -> Array:
	var f := []
	# (About a quarter lower than they were: cars were flying too high off
	# every incline.)
	for k in 4:   # opening rollers
		f.append(["hill", 7, 34.0 + k * 13.0, 9.0, 0.85])
	f.append(["hill", 9, 26.0, 44.0, 3.5])   # the big hill
	f.append(["hill", 23, 14.0, 34.0, 2.7])  # big hill A
	f.append(["hill", 25, 18.0, 30.0, 2.6])  # big hill B (on the bend)
	f.append(["hill", 34, 4.0, 14.0, 1.5])   # three-hill rhythm
	f.append(["hill", 34, 26.0, 16.0, 1.9])
	f.append(["hill", 35, 18.0, 12.0, 1.35])
	for k in 6:   # central whoops
		f.append(["hill", 40, 14.0 + k * 12.5, 8.5, 1.0])
	# (Oct 8: the depression that dipped below the floor is gone. Its
	# barriers and the hole cut in the floor round it drew broken; Rauel's
	# notes. A long, low hump in its place.)
	f.append(["hill", 42, 22.0, 46.0, 1.4])
	return f


func _height_at(d: float, total: float) -> float:
	var y := 0.0
	# Landing deck: starts high, eases down to the floor.
	if d < LANDING_LEN:
		var s := d / LANDING_LEN
		y = LANDING_H * (1.0 - smoothstep(0.0, 1.0, s))
	# The ramp up to the lip at the very end.
	var r := total - d
	if r < RAMP_LEN:
		var s2 := 1.0 - r / RAMP_LEN
		y = maxf(y, LIP_H * pow(s2, 2.2))
	for feat in _features():
		var start: float = ctrl_d[feat[1]] + feat[2]
		var length: float = feat[3]
		var t := (d - start) / length
		if t < 0.0 or t > 1.0:
			continue
		var bump := 0.5 - 0.5 * cos(t * TAU)   # smooth up and down
		if feat[0] == "hill":
			# Big hills get a flat-ish top (a tabletop) so landings are fair.
			if length > 25.0:
				bump = smoothstep(0.0, 0.32, t) * (1.0 - smoothstep(0.68, 1.0, t))
			y += bump * float(feat[4])
		elif feat[0] == "dip":
			y -= bump * float(feat[4])
	return y


## Smooth the control polygon (Catmull-Rom) and resample it every few units,
## giving each sample its height and width.
func _make_dense() -> void:
	var all_pts := _control_points()
	ctrl = all_pts   # every point shapes the road...
	var number := []   # ...but only numbered ones are referred to: number[i] = slot in ctrl_d or -1
	var count := 0
	for c in all_pts:
		if c.size() > 3:
			number.append(-1)
		else:
			number.append(count)
			count += 1
	var pts2: Array[Vector2] = []
	for c in ctrl:
		pts2.append(Vector2(c[0], c[1]))
	var fine: Array = []   # [Vector2, width, ctrl index or -1]
	for i in pts2.size() - 1:
		var p0 := pts2[maxi(i - 1, 0)]
		var p1 := pts2[i]
		var p2 := pts2[i + 1]
		var p3 := pts2[mini(i + 2, pts2.size() - 1)]
		var seg_steps := 24
		for k in seg_steps:
			var t := float(k) / seg_steps
			var t2 := t * t
			var t3 := t2 * t
			var p := 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)
			fine.append([p, lerpf(float(ctrl[i][2]), float(ctrl[i + 1][2]), t), i if k == 0 else -1])
	fine.append([pts2[pts2.size() - 1], float(ctrl[ctrl.size() - 1][2]), ctrl.size() - 1])
	# Distances along the fine polyline.
	var dist := 0.0
	ctrl_d.resize(count)
	var fd: Array[float] = []
	for i in fine.size():
		if i > 0:
			dist += (fine[i][0] as Vector2).distance_to(fine[i - 1][0])
		fd.append(dist)
		if int(fine[i][2]) >= 0 and int(number[int(fine[i][2])]) >= 0:
			ctrl_d[int(number[int(fine[i][2])])] = dist
	road_len = dist
	len2d = dist
	# Resample every 4 units (the road needs dense points for the bumps).
	dense.clear()
	var step := 4.0
	var j := 0
	var d := 0.0
	while d <= dist + 0.01:
		while j < fine.size() - 2 and fd[j + 1] < d:
			j += 1
		var span := maxf(fd[j + 1] - fd[j], 0.0001)
		var t := clampf((d - fd[j]) / span, 0.0, 1.0)
		var p := (fine[j][0] as Vector2).lerp(fine[j + 1][0], t)
		var w := lerpf(float(fine[j][1]), float(fine[j + 1][1]), t)
		dense.append([Vector3(p.x, _height_at(d, dist), p.y), w, d])
		d += step
	var last := pts2[pts2.size() - 1]
	if (dense[dense.size() - 1][0] as Vector3).distance_to(Vector3(last.x, LIP_H, last.y)) > 1.0:
		dense.append([Vector3(last.x, LIP_H, last.y), float(ctrl[ctrl.size() - 1][2]), dist])


# ---------------------------------------------------------------- build
func _build() -> void:
	_environment()
	_floor_and_walls()
	_roads()
	_race_objects()
	_moguls()
	_scenery()
	_concept()
	_car_camera_hud()
	_report()


func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.035, 0.07)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.55, 0.7)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.3
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.05
	env.fog_enabled = true
	env.fog_light_color = Color(0.12, 0.12, 0.18)
	env.fog_density = 0.0012
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	_own(we, _root)
	# The floodlights read as a cool key light from high up, with shadows.
	var key := DirectionalLight3D.new()
	key.name = "Floodlights"
	key.light_color = Color(0.95, 0.97, 1.0)
	key.light_energy = 1.05
	key.rotation_degrees = Vector3(-62, 30, 0)
	key.shadow_enabled = true
	key.directional_shadow_max_distance = 200.0
	_own(key, _root)
	var fill := DirectionalLight3D.new()
	fill.name = "FillLight"
	fill.light_color = Color(1.0, 0.85, 0.7)
	fill.light_energy = 0.35
	fill.rotation_degrees = Vector3(-50, 210, 0)
	_own(fill, _root)


func _floor_and_walls() -> void:
	var g := _group("Arena")
	var floor_mat := ShaderMaterial.new()
	floor_mat.shader = load("res://shaders/dirt_floor.gdshader")
	var floor_body := StaticBody3D.new()
	floor_body.name = "Floor"
	floor_body.set_meta("surface", "sand")
	# The floor has a hole where the depression dips below it (it used to
	# cover the dip, so cars rode flat over the top and got popped up at its
	# edges). Pieces round the hole, then dirt walls down into it.
	var x0 := -(ARENA_X + 10.0)
	var x1 := ARENA_X + 10.0
	var z0 := -(ARENA_Z + 10.0)
	var z1 := ARENA_Z + 10.0
	var hole := Rect2()
	var have_hole := false
	if dense.is_empty():
		_make_dense()
	for pt in dense:
		var p: Vector3 = pt[0]
		if p.y > -0.05:
			continue
		var hw := float(pt[1]) * 0.5 + 0.4
		var r := Rect2(p.x - hw, p.z - hw, hw * 2.0, hw * 2.0)
		hole = r if not have_hole else hole.merge(r)
		have_hole = true
	var pieces: Array = []
	if have_hole:
		var hx0 := hole.position.x
		var hx1 := hole.end.x
		var hz0 := hole.position.y
		var hz1 := hole.end.y
		pieces = [Rect2(x0, z0, hx0 - x0, z1 - z0), Rect2(hx1, z0, x1 - hx1, z1 - z0),
			Rect2(hx0, z0, hx1 - hx0, hz0 - z0), Rect2(hx0, hz1, hx1 - hx0, z1 - hz1)]
	else:
		pieces = [Rect2(x0, z0, x1 - x0, z1 - z0)]
	for r: Rect2 in pieces:
		if r.size.x < 0.05 or r.size.y < 0.05:
			continue
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(r.size.x, 2.0, r.size.y)
		cs.shape = shape
		cs.position = Vector3(r.get_center().x, -1.0, r.get_center().y)
		floor_body.add_child(cs)
		var plane := PlaneMesh.new()
		plane.size = r.size
		floor_body.add_child(_mesh_node("Dirt", plane, floor_mat, Transform3D(Basis.IDENTITY, Vector3(r.get_center().x, -0.02, r.get_center().y))))
	_own(floor_body, g)
	if have_hole:
		var wall_mat := StandardMaterial3D.new()
		wall_mat.albedo_color = Color(0.45, 0.3, 0.18)
		wall_mat.roughness = 1.0
		for spec in [[Vector3(hole.get_center().x, -2.5, hole.position.y), Vector3(hole.size.x, 5.0, 0.4)],
				[Vector3(hole.get_center().x, -2.5, hole.end.y), Vector3(hole.size.x, 5.0, 0.4)],
				[Vector3(hole.position.x, -2.5, hole.get_center().y), Vector3(0.4, 5.0, hole.size.y)],
				[Vector3(hole.end.x, -2.5, hole.get_center().y), Vector3(0.4, 5.0, hole.size.y)]]:
			var bm := BoxMesh.new()
			bm.size = spec[1]
			_own(_mesh_node("DipWall", bm, wall_mat, Transform3D(Basis.IDENTITY, spec[0])), g)

	# Arena walls: bright, striped, with sponsor-style boards (all made up).
	var colors := [Color(0.95, 0.2, 0.25), Color(0.15, 0.45, 0.95), Color(1.0, 0.8, 0.1), Color(0.2, 0.75, 0.35)]
	var words := ["OVERSCALE RC", "DIRT DAYS", "1/18 CHAMPIONSHIP", "RC NIGHT FINALS", "FULL SEND", "MUD & GLORY"]
	var n := 0
	for side in [[Vector3(0, 0, -ARENA_Z), 0.0, ARENA_X], [Vector3(0, 0, ARENA_Z), 180.0, ARENA_X], [Vector3(ARENA_X, 0, 0), -90.0, ARENA_Z], [Vector3(-ARENA_X, 0, 0), 90.0, ARENA_Z]]:
		var center: Vector3 = side[0]
		var basis := Basis(Vector3.UP, deg_to_rad(side[1]))
		var half: float = side[2]
		var panels := int(half * 2.0 / 40.0)
		for k in panels:
			var along := -half + (k + 0.5) * (half * 2.0 / panels)
			var pos := center + basis.x * along + Vector3(0, 3.0, 0)
			var col: Color = colors[(k + n) % colors.size()]
			_solid_box("Wall%d" % n, Vector3(half * 2.0 / panels + 0.2, 6.0, 2.0), Transform3D(basis, pos), _mat(col, 0.5, 0.0, 0.25), g)
			var label := Label3D.new()
			label.name = "Board%d" % n
			label.text = words[(k + n * 3) % words.size()]
			label.font_size = 140
			label.outline_size = 20
			label.pixel_size = 0.03
			label.modulate = Color(1, 1, 1)
			label.transform = Transform3D(basis, pos + basis.z * 1.05)
			_own(label, g)
			n += 1


func _roads() -> void:
	_make_dense()
	var roads := _group("Roads")
	var pts := []
	var widths := PackedFloat32Array()
	var bars := PackedInt32Array()
	var fills := PackedInt32Array()
	for s in dense:
		pts.append(s[0])
		widths.append(s[1])
		bars.append(3)
		fills.append(1)
	main_curve = _curve(pts)
	var road := Path3D.new()
	road.name = "MainRoad"
	road.set_script(load("res://scripts/road_path.gd"))
	road.curve = main_curve
	road.set("point_widths", widths)
	road.set("point_barriers", bars)
	road.set("point_fill", fills)
	road.set("surface", 3)   # RoadPath.Surface.DIRT
	road.set("fill_bottom_y", -0.3)
	road.set("thickness", 1.0)
	road.set("step", 1.5)
	_own(road, roads)
	main_path = road
	road_len = main_curve.get_baked_length()


func _race_objects() -> void:
	var race := _group("Race")
	# --- Checkpoints, in order. The first is the start/finish line. Each is
	# only as wide as its road, so the parallel roads can't trip them.
	var cps := _group("Checkpoints", race)
	var cp_points := [7, 12, 17, 22, 28, 35, 41, 49]
	for i in cp_points.size():
		var d := _cd(cp_points[i])
		var a := Area3D.new()
		a.name = "Checkpoint%d" % i
		a.transform = _xform_on(d, 0.0, 0.6)
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(float(main_path.call("width_at", d)) + 3.0, 14, 4)
		col.shape = box
		col.position = Vector3(0, 5, 0)
		a.add_child(col)
		_own(a, cps)

	# --- Boost pads: [control point, offset, lateral].
	var pads := _group("BoostPads", race)
	var spots := [[7, 10, 0], [40, 6, 0], [46, 10, 0], [50, 12, 0], [52, 6, -6.5], [52, 6, 0], [52, 6, 6.5], [53, 22, -6.5], [53, 22, 0], [53, 22, 6.5], [2, 0, 0], [26, 0, -5]]
	var k := 0
	for s in spots:
		var pad := Area3D.new()
		pad.name = "Pad%d" % k
		pad.set_script(load("res://scripts/boost_pad.gd"))
		pad.transform = _xform_on(_cd(s[0], s[1]), s[2], 0.0)
		_own(pad, pads)
		k += 1

	# --- A ring in the middle of the crossover jump.
	var lip: Vector3 = dense[dense.size() - 1][0]
	var land: Vector3 = dense[0][0]
	var ring := Area3D.new()
	ring.name = "JumpRing"
	ring.set_script(load("res://scripts/boost_ring.gd"))
	var mid := (lip + land) * 0.5 + Vector3(0, 6.5, 0)
	ring.transform = Transform3D(Basis.looking_at((land - lip).normalized(), Vector3.UP), mid)
	ring.set("radius", 4.5)
	_own(ring, race)

	# --- Grind rail along the north barrier of the central straight, over
	# the whoops: faster than bouncing over them, but narrow.
	var r_pts := []
	var d0 := _cd(40, 6.0)
	var d1 := _cd(42, 2.0)
	var n := 6
	for i in n + 1:
		var d := lerpf(d0, d1, float(i) / n)
		var f := _frame(d)
		var p: Vector3 = f[0] - (f[2] as Vector3) * 8.5
		p.y = 1.7
		r_pts.append(p)
	var rail := Path3D.new()
	rail.name = "WhoopRail"
	rail.set_script(load("res://scripts/grind_rail.gd"))
	rail.curve = _curve(r_pts)
	_own(rail, race)
	var kick := _xform_on(d0 - 8.0, -8.5, -0.05)
	_wedge("RailKicker", 6.0, 1.3, 4.5, kick, Color(0.8, 0.82, 0.88), race)


func _wedge(node_name: String, length: float, height: float, width: float, xform: Transform3D, color: Color, parent: Node) -> void:
	var prism := PrismMesh.new()
	prism.left_to_right = 1.0
	prism.size = Vector3(length, height, width)
	var sb := StaticBody3D.new()
	sb.name = node_name
	sb.transform = xform
	var wedge_xform := Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)), Vector3(0, height / 2.0 - 0.05, -length / 2.0))
	var cs := CollisionShape3D.new()
	cs.shape = prism.create_convex_shape()
	cs.transform = wedge_xform
	sb.add_child(cs)
	sb.add_child(_mesh_node("Mesh", prism, _mat(color, 0.5), wedge_xform))
	_own(sb, parent)


## The mogul field: lots of small mounds on the wide section. The left side
## (north edge) is smoother, the middle and right are busy: pick your line.
func _moguls() -> void:
	var g := _group("Moguls")
	var rng := RandomNumberGenerator.new()
	rng.seed = 18
	var mound := SphereMesh.new()
	mound.radius = 1.0
	mound.height = 2.0
	mound.radial_segments = 14
	mound.rings = 7
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/dirt_floor.gdshader")
	mat.set_shader_parameter("base_color", Color(0.42, 0.28, 0.17))
	mat.set_shader_parameter("dark_color", Color(0.26, 0.16, 0.09))
	var d0 := _cd(27, 4.0)
	var d1 := _cd(29, 6.0)
	var count := 0
	var d := d0
	while d < d1:
		var f := _frame(d)
		var w := float(main_path.call("width_at", d))
		for k in 3:
			var lat := rng.randf_range(-w * 0.5 + 4.0, w * 0.5 - 4.0)
			if lat < -w * 0.5 + 9.0 and rng.randf() < 0.75:
				continue   # the smooth (but long way round) line on the left
			# A wide, deeply sunk dome: only a gentle cap (0.6-0.9 high) shows,
			# so it bumps you instead of stopping you.
			var r := rng.randf_range(4.0, 5.2)
			var h := 2.6
			var cap := rng.randf_range(0.6, 0.9)
			var pos: Vector3 = f[0] + (f[2] as Vector3) * lat
			var sb := StaticBody3D.new()
			sb.name = "Mogul%d" % count
			sb.set_meta("surface", "sand")
			sb.position = pos + Vector3(0, cap - h, 0)
			var mi := _mesh_node("Mesh", mound, mat, Transform3D(Basis.from_scale(Vector3(r, h, r * rng.randf_range(0.8, 1.2))), Vector3.ZERO))
			sb.add_child(mi)
			var cs := CollisionShape3D.new()
			var shape := ConcavePolygonShape3D.new()
			var faces := mound.get_faces()
			var scaled := PackedVector3Array()
			for v in faces:
				scaled.append(mi.transform * v)
			shape.set_faces(scaled)
			cs.shape = shape
			sb.add_child(cs)
			_own(sb, g)
			count += 1
		d += rng.randf_range(6.0, 9.0)
	print("moguls: %d" % count)


func _scenery() -> void:
	var g := _group("Scenery")
	_grandstands(g)
	_light_towers(g)
	_berms(g)
	_start_gantry(g)   # (only its finish stripe is drawn now: see _concept)


## Grandstands all the way round, packed with a toy crowd.
func _grandstands(parent: Node) -> void:
	var g := _group("Grandstands", parent)
	var stand_mat := _mat(Color(0.22, 0.23, 0.28), 0.6, 0.2)
	var crowd := MultiMesh.new()
	crowd.transform_format = MultiMesh.TRANSFORM_3D
	crowd.use_colors = true
	var fan := CapsuleMesh.new()
	fan.radius = 0.55
	fan.height = 2.1
	fan.radial_segments = 6
	fan.rings = 2
	crowd.mesh = fan
	var xforms: Array[Transform3D] = []
	var cols: Array[Color] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var palette := [Color(0.95, 0.25, 0.3), Color(0.2, 0.55, 0.95), Color(1.0, 0.8, 0.15), Color(0.3, 0.8, 0.4), Color(0.95, 0.45, 0.8), Color(1.0, 0.55, 0.1), Color(0.9, 0.9, 0.92), Color(0.15, 0.15, 0.2)]
	for side in [[Vector3(0, 0, -ARENA_Z), 0.0, ARENA_X], [Vector3(0, 0, ARENA_Z), 180.0, ARENA_X], [Vector3(ARENA_X, 0, 0), -90.0, ARENA_Z], [Vector3(-ARENA_X, 0, 0), 90.0, ARENA_Z]]:
		var center: Vector3 = side[0]
		var basis := Basis(Vector3.UP, deg_to_rad(side[1]))
		var half: float = side[2] + 10.0
		var out := -basis.z   # away from the arena
		for row in 8:
			var depth := 6.0 + row * 4.0
			var h := 6.0 + row * 3.0
			var pos := center + out * depth + Vector3(0, h * 0.5, 0)
			_own(_mesh_node("Stand%d_%d" % [int(side[1]), row], _box(Vector3(half * 2.0, h, 4.0)), stand_mat, Transform3D(basis, pos)), g)
			var x := -half + 1.5
			while x < half - 1.5:
				if rng.randf() < 0.82:
					var p := center + out * depth + basis.x * x + Vector3(0, h + 1.05, 0)
					xforms.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU), p))
					cols.append(palette[rng.randi() % palette.size()])
				x += rng.randf_range(1.5, 2.3)
	var mmi: MultiMeshInstance3D = load("res://scripts/scatter_mesh.gd").make("Crowd", fan, xforms, cols)
	var cm := StandardMaterial3D.new()
	cm.vertex_color_use_as_albedo = true
	cm.roughness = 0.8
	mmi.material_override = cm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(mmi, g)
	print("crowd: %d fans" % xforms.size())


## Big floodlight towers at the corners and sides.
func _light_towers(parent: Node) -> void:
	var g := _group("LightTowers", parent)
	var pole_mat := _mat(Color(0.35, 0.36, 0.4), 0.4, 0.6)
	var lamp_mat := _mat(Color(1.0, 0.97, 0.88), 0.2, 0.0, 6.0)
	var spots := [Vector3(-ARENA_X - 20, 0, -ARENA_Z - 20), Vector3(ARENA_X + 20, 0, -ARENA_Z - 20), Vector3(-ARENA_X - 20, 0, ARENA_Z + 20), Vector3(ARENA_X + 20, 0, ARENA_Z + 20), Vector3(0, 0, -ARENA_Z - 40), Vector3(0, 0, ARENA_Z + 40)]
	var n := 0
	for s in spots:
		var top := 70.0
		_own(_mesh_node("Pole%d" % n, _cyl(1.6, top, 1.0), pole_mat, Transform3D(Basis.IDENTITY, s + Vector3(0, top * 0.5, 0))), g)
		var to_center: Vector3 = (-(s as Vector3)).normalized()
		var lamp_basis := Basis.looking_at(Vector3(to_center.x, -0.6, to_center.z).normalized(), Vector3.UP)
		_own(_mesh_node("Lamps%d" % n, _box(Vector3(14, 8, 1.5)), lamp_mat, Transform3D(lamp_basis, s + Vector3(0, top + 2.0, 0))), g)
		var light := OmniLight3D.new()
		light.name = "Light%d" % n
		light.light_color = Color(1.0, 0.95, 0.85)
		light.light_energy = 1.4
		light.omni_range = 260.0
		light.omni_attenuation = 1.2
		light.position = s + Vector3(0, top - 4.0, 0) + to_center * 25.0
		_own(light, g)
		n += 1


## Dirt berms between the west-wall road and the road running beside it.
func _berms(parent: Node) -> void:
	var g := _group("Berms", parent)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/dirt_floor.gdshader")
	mat.set_shader_parameter("base_color", Color(0.45, 0.31, 0.19))
	var mound := SphereMesh.new()
	mound.radius = 1.0
	mound.height = 2.0
	for z in range(-50, 70, 16):
		var t := Transform3D(Basis.from_scale(Vector3(7.5, 3.2, 9.5)), Vector3(-156, -0.4, float(z)))
		_own(_mesh_node("Berm", mound, mat, t), g)


func _start_gantry(parent: Node) -> void:
	var g := _group("StartArea", parent)
	var line := _xform_on(_cd(7), 0.0, 0.0)
	var right := line.basis.x
	var gantry_mat := _mat(Color(0.12, 0.12, 0.14), 0.5, 0.4)
	for side in [-1.0, 1.0]:
		var pos: Vector3 = line.origin + right * side * 16.5 + Vector3(0, 7, 0)
		_solid_box("GantryLeg%d" % int(side), Vector3(1.6, 14, 1.6), Transform3D(line.basis, pos), gantry_mat, g)
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nvoid fragment() {\n\tvec2 c = floor(UV * vec2(24.0, 2.0));\n\tALBEDO = vec3(mod(c.x + c.y, 2.0));\n\tEMISSION = ALBEDO * 0.3;\n\tROUGHNESS = 0.6;\n}\n"
	var checker := ShaderMaterial.new()
	checker.shader = sh
	_own(_mesh_node("GantryBeam", _box(Vector3(34.6, 3.2, 1.6)), checker, Transform3D(line.basis, line.origin + Vector3(0, 14, 0))), g)
	var label := Label3D.new()
	label.name = "StartLabel"
	label.text = "START  ·  FINISH"
	label.font_size = 160
	label.outline_size = 24
	label.pixel_size = 0.012
	label.transform = Transform3D(line.basis, line.origin + Vector3(0, 14, 0) + line.basis.z * 0.9)
	_own(label, g)
	var stripe := PlaneMesh.new()
	stripe.size = Vector2(28, 2.4)
	_own(_mesh_node("FinishStripe", stripe, checker, Transform3D(line.basis, line.origin + Vector3(0, 0.05, 0))), g)


func _car_camera_hud() -> void:
	var start := _xform_on(_cd(7, -12.0), 0.0, 0.5)
	var car := _instance("res://scenes/car.tscn", _root, "Car") as Node3D
	car.transform = start
	car.set("kill_height", -9.0)

	var ghost := Node3D.new()
	ghost.name = "Ghost"
	ghost.set_script(load("res://scripts/ghost_car.gd"))
	_own(ghost, _root)

	var cam := Camera3D.new()
	cam.name = "ChaseCamera"
	cam.set_script(load("res://scripts/chase_camera.gd"))
	cam.set("target", car)
	cam.far = 1500.0
	_own(cam, _root)

	var hud := _instance("res://scenes/hud.tscn", _root, "HUD")
	hud.set("car", car)
	hud.set("show_controls", false)

	var race_hud := CanvasLayer.new()
	race_hud.name = "RaceHUD"
	race_hud.set_script(load("res://scripts/race_hud.gd"))
	_own(race_hud, _root)

	# Indoors: no wind, and the crowd is all the way round.
	var amb := Node3D.new()
	amb.name = "Ambience"
	amb.set_script(load("res://scripts/track_ambience.gd"))
	amb.set("wind_db", -80.0)
	amb.set("crowd_range", 90.0)
	_own(amb, _root)
	var spots := [Vector3(0, 8, -ARENA_Z - 10), Vector3(0, 8, ARENA_Z + 10), Vector3(ARENA_X + 10, 8, 0), Vector3(-ARENA_X - 10, 8, 0),
		Vector3(-120, 8, ARENA_Z + 10), Vector3(120, 8, ARENA_Z + 10), Vector3(-120, 8, -ARENA_Z - 10), Vector3(120, 8, -ARENA_Z - 10)]
	for i in spots.size():
		var m := Marker3D.new()
		m.name = "Crowd%d" % i
		m.position = spots[i]
		_own(m, amb)

	var rm := Node.new()
	rm.name = "RaceManager"
	rm.set_script(load("res://scripts/race_manager.gd"))
	rm.set("car", car)
	rm.set("checkpoints_root", _root.get_node("Race/Checkpoints"))
	rm.set("main_route", main_path)
	rm.set("hud", race_hud)
	rm.set("ghost", ghost)
	rm.set("ambience", amb)
	rm.set("track_id", "dirt_stadium")
	rm.set("track_name", "Dirt Stadium")
	rm.set("music_track", "stadium")
	rm.set("item_rows", [[0, 1, 0.55], [1, 2, 0.5], [3, 4, 0.75], [5, 6, 0.4], [7, 0, 0.6]])
	rm.set("snake_fields", [])
	rm.set("giant_snake_lap", 0)
	_own(rm, _root)


# ---------------------------------------------------------------- checks
func _report() -> void:
	print("road length: %.0f units (canyon main loop is ~1780)" % road_len)
	# Roads that pass close to each other (not neighbours along the road).
	var worst := 999.0
	var where := ""
	for i in range(0, dense.size(), 2):
		for j in range(i + 2, dense.size(), 2):
			var gap_along := absf(float(dense[j][2]) - float(dense[i][2]))
			if gap_along < 90.0 or road_len - gap_along < 90.0:
				continue
			var a: Vector3 = dense[i][0]
			var b: Vector3 = dense[j][0]
			if absf(a.y - b.y) > 5.0:
				continue   # one passes over the other
			var clear := Vector2(a.x - b.x, a.z - b.z).length() - (float(dense[i][1]) + float(dense[j][1])) * 0.5
			if clear < worst:
				worst = clear
				where = "%.0f and %.0f along (%s / %s)" % [dense[i][2], dense[j][2], a.round(), b.round()]
	print("closest edges of different stretches: %.1f units, at %s" % [worst, where])
	# Inside the walls?
	var out_x := 0.0
	var out_z := 0.0
	for s in dense:
		var p: Vector3 = s[0]
		var hw := float(s[1]) * 0.5 + 1.0
		out_x = maxf(out_x, absf(p.x) + hw - ARENA_X)
		out_z = maxf(out_z, absf(p.z) + hw - ARENA_Z)
	print("past the walls by (should be <= 0): x %.1f, z %.1f" % [out_x, out_z])
	# The crossover jump: launch along the lip's slope at a few speeds.
	var lip: Vector3 = dense[dense.size() - 1][0]
	var before: Vector3 = dense[dense.size() - 3][0]
	var dir := (lip - before).normalized()
	var land: Vector3 = dense[0][0]
	for spd in [32.0, 40.0, 48.0]:
		var v: Vector3 = dir * spd
		var p := lip + Vector3.UP * 0.4
		var t := 0.0
		var result := "falls short onto the floor"
		while t < 4.0:
			t += 1.0 / 120.0
			v.y -= 30.0 / 120.0
			p += v / 120.0
			var along := (p - lip).dot(Vector3(dir.x, 0, dir.z).normalized())
			var to_land := (land - lip).dot(Vector3(dir.x, 0, dir.z).normalized())
			if along >= to_land:
				var deck_y := _height_at(clampf(along - to_land, 0.0, LANDING_LEN), len2d)
				if p.y >= deck_y:
					result = "makes it (lands %.0f onto the deck, %.1f high)" % [along - to_land, p.y]
					# keep flying until it actually comes down on the deck
					while p.y > _height_at(clampf((p - lip).dot(Vector3(dir.x, 0, dir.z).normalized()) - to_land, 0.0, LANDING_LEN), len2d) and t < 4.0:
						t += 1.0 / 120.0
						v.y -= 30.0 / 120.0
						p += v / 120.0
					result = "makes it: touches down %.0f along the deck" % ((p - lip).dot(Vector3(dir.x, 0, dir.z).normalized()) - to_land)
				break
			if p.y < -0.5:
				break
		print("jump at speed %.0f: %s" % [spd, result])


# ================================================================ the concept look
# Rauel's level concept (Oct 8, design/concepts/dirt_stadium.jpg): an indoor
# dirt track in a big old warehouse on a sunny afternoon. Daylight through
# tall windows, rusty steel roof trusses, floodlight towers on lattice legs,
# strings of bunting, flags on poles, infield islands of grass with little
# pines and boulders, stacked tyres and hay bales along the barriers,
# colourful tents by the stands, wooden bleachers. The track is unchanged.
const Kit := preload("res://tools/kit_util.gd")
const HALL_X := 268.0     # the warehouse walls (half sizes)
const HALL_Z := 228.0
const HALL_H := 62.0
var _crng := RandomNumberGenerator.new()
## Repeated parts (struts, mullions, lamps, grass discs...) gathered by
## mesh and material, then drawn as one MultiMesh each (_flush_parts).
var _parts := {}
var _unit_box := BoxMesh.new()
var _unit_cyl := CylinderMesh.new()


func _part(mesh: Mesh, mat: Material, xf: Transform3D, shadows := true) -> void:
	var key := "%d|%d|%s" % [mesh.get_instance_id(), mat.get_instance_id(), shadows]
	if not _parts.has(key):
		_parts[key] = [mesh, mat, [], shadows]
	(_parts[key][2] as Array).append(xf)


func _flush_parts(g: Node) -> void:
	var i := 0
	for key in _parts:
		var e: Array = _parts[key]
		var mm: MultiMeshInstance3D = load("res://scripts/scatter_mesh.gd").make("Parts%d" % i, e[0], e[2], [])
		mm.material_override = e[1]
		if not e[3]:
			mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_own(mm, g)
		i += 1
	_parts.clear()


## How far (x, z) is from the nearest road edge (negative: on it).
func _clear(x: float, z: float) -> float:
	var best := INF
	for smp in dense:
		var p: Vector3 = smp[0]
		best = minf(best, Vector2(p.x - x, p.z - z).length() - float(smp[1]) * 0.5)
	return best


func _concept() -> void:
	_crng.seed = 4021
	var g := _group("Concept")
	_daylight()
	_warehouse(g)
	_restyle_arena()
	_lattice_towers(g)
	_bunting(g)
	_islands(g)
	_trackside(g)
	_tents(g)
	_dirt_skirts(g)
	_flush_parts(g)


func _daylight() -> void:
	var we := _root.get_node("WorldEnvironment") as WorldEnvironment
	var env := we.environment
	var sky := Sky.new()
	var pano := PanoramaSkyMaterial.new()
	pano.panorama = load("res://assets/skies/table_mountain_2_puresky.exr")
	pano.energy_multiplier = 1.2
	sky.sky_material = pano
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(1.0, 0.88, 0.74)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.ssao_enabled = true
	env.ssao_radius = 2.2
	env.ssao_intensity = 2.0
	env.fog_light_color = Color(0.85, 0.72, 0.55)
	env.fog_density = 0.0009
	env.adjustment_saturation = 1.25
	env.adjustment_contrast = 1.06
	# Afternoon sun slanting in through the windows (the roof doesn't throw a
	# shadow, its trusses do), plus the floodlights' cool fill.
	var key := _root.get_node("Floodlights") as DirectionalLight3D
	key.light_color = Color(1.0, 0.84, 0.64)
	key.light_energy = 1.9
	key.rotation_degrees = Vector3(-44, 52, 0)
	key.light_angular_distance = 1.0
	key.shadow_blur = 1.5
	key.directional_shadow_max_distance = 320.0
	var fill := _root.get_node("FillLight") as DirectionalLight3D
	fill.light_color = Color(0.8, 0.88, 1.0)
	fill.light_energy = 0.4


func _box_mi(_node_name: String, size: Vector3, mat: Material, xf: Transform3D, _parent: Node, shadows := true) -> void:
	_part(_unit_box, mat, Transform3D(Basis(xf.basis.x * size.x, xf.basis.y * size.y, xf.basis.z * size.z), xf.origin), shadows)


## The warehouse round it all: block walls, a tall band of windows with the
## day outside, a roof (no shadow) on rusty steel trusses (which do).
func _warehouse(g0: Node) -> void:
	var g := _group("Warehouse", g0)
	var block := _mat(Color(0.62, 0.58, 0.52), 0.9)
	var steel := _mat(Color(0.5, 0.3, 0.2), 0.6, 0.5)
	var roof := _mat(Color(0.36, 0.33, 0.3), 0.9)
	var glass := _mat(Color(0.75, 0.86, 0.95), 0.3, 0.0, 1.4)
	var low := 18.0
	var win_top := HALL_H - 6.0
	for side in [[Vector3(0, 0, -HALL_Z), Vector3(1, 0, 0), HALL_X], [Vector3(0, 0, HALL_Z), Vector3(1, 0, 0), HALL_X],
			[Vector3(-HALL_X, 0, 0), Vector3(0, 0, 1), HALL_Z], [Vector3(HALL_X, 0, 0), Vector3(0, 0, 1), HALL_Z]]:
		var c: Vector3 = side[0]
		var along: Vector3 = side[1]
		var half: float = side[2]
		var b := Basis(along, Vector3.UP, along.cross(Vector3.UP))
		_box_mi("WallLow", Vector3(half * 2.0 + 2.0, low, 1.5), block, Transform3D(b, c + Vector3(0, low * 0.5, 0)), g, false)
		_box_mi("WallTop", Vector3(half * 2.0 + 2.0, HALL_H - win_top, 1.5), block, Transform3D(b, c + Vector3(0, (win_top + HALL_H) * 0.5, 0)), g, false)
		# The window band: panes of daylight between steel mullions.
		_box_mi("Windows", Vector3(half * 2.0, win_top - low, 0.4), glass, Transform3D(b, c + Vector3(0, (low + win_top) * 0.5, 0)), g, false)
		var n := int(half * 2.0 / 12.0)
		for k in n + 1:
			var x := -half + k * (half * 2.0 / n)
			_box_mi("Mullion", Vector3(1.2, win_top - low, 1.0), steel, Transform3D(b, c + along * x + Vector3(0, (low + win_top) * 0.5, 0)), g, false)
		for y in [low + (win_top - low) * 0.5]:
			_box_mi("Transom", Vector3(half * 2.0, 0.8, 1.0), steel, Transform3D(b, c + Vector3(0, y, 0)), g, false)
	_box_mi("Roof", Vector3(HALL_X * 2.0 + 4.0, 1.0, HALL_Z * 2.0 + 4.0), roof, Transform3D(Basis.IDENTITY, Vector3(0, HALL_H + 0.5, 0)), g, false)
	# Trusses across the hall every 24 m: top and bottom chords and diagonals.
	var x := -HALL_X + 12.0
	var tk := 0
	while x < HALL_X:
		var top := HALL_H - 0.5
		var bot := HALL_H - 7.0
		_box_mi("TrussTop", Vector3(0.8, 0.8, HALL_Z * 2.0), steel, Transform3D(Basis.IDENTITY, Vector3(x, top, 0)), g)
		_box_mi("TrussBot", Vector3(0.6, 0.6, HALL_Z * 2.0), steel, Transform3D(Basis.IDENTITY, Vector3(x, bot, 0)), g)
		var z := -HALL_Z
		var flip := 1.0
		while z < HALL_Z:
			var a := Vector3(x, bot, z)
			var bpt := Vector3(x, top, z + 9.0)
			if flip < 0.0:
				a = Vector3(x, top, z)
				bpt = Vector3(x, bot, z + 9.0)
			_strut(a, bpt, 0.45, steel, g)
			z += 9.0
			flip = -flip
		x += 24.0
		tk += 1
	# Purlins along the hall.
	var z2 := -HALL_Z + 20.0
	while z2 < HALL_Z:
		_box_mi("Purlin", Vector3(HALL_X * 2.0, 0.5, 0.5), steel, Transform3D(Basis.IDENTITY, Vector3(0, HALL_H - 0.8, z2)), g)
		z2 += 40.0


func _strut(a: Vector3, b: Vector3, thick: float, mat: Material, g: Node) -> void:
	var d := b - a
	var len := d.length()
	if len < 0.05:
		return
	var y := d / len
	var xa := y.cross(Vector3.UP)
	if xa.length() < 0.01:
		xa = y.cross(Vector3.RIGHT)
	xa = xa.normalized()
	var za := xa.cross(y)
	_part(_unit_box, mat, Transform3D(Basis(xa * thick, y * len, za * thick), (a + b) * 0.5))


## The arena: blue sponsor boards, wooden bleachers, warmer dirt, and the old
## start gantry gone (the logo sign is over the line now).
func _restyle_arena() -> void:
	var arena := _root.get_node("Arena")
	var blues := [Color(0.16, 0.36, 0.78), Color(0.95, 0.95, 0.92), Color(0.85, 0.18, 0.2), Color(0.98, 0.78, 0.15)]
	var i := 0
	for c in arena.get_children():
		if c is StaticBody3D and String(c.name).begins_with("Wall"):
			var m := c.get_node_or_null("Mesh") as MeshInstance3D
			if m:
				m.material_override = _mat(blues[0] if i % 3 != 2 else blues[2 + (i / 3) % 2], 0.6)
			i += 1
	var stands := _root.get_node_or_null("Scenery/Grandstands")
	if stands:
		var wood := _mat(Color(0.55, 0.38, 0.22), 0.8)
		for c in stands.get_children():
			if c is MeshInstance3D and String(c.name).begins_with("Stand"):
				(c as MeshInstance3D).material_override = wood
	var start := _root.get_node_or_null("Scenery/StartArea")
	if start:
		for c in start.get_children():
			if String(c.name) != "FinishStripe":
				if c is Node3D:
					(c as Node3D).visible = false
				if c is CollisionObject3D:
					(c as CollisionObject3D).collision_layer = 0
	# Warmer, more orange dirt.
	var fl := _root.get_node("Arena/Floor")
	for c in fl.get_children():
		if c is MeshInstance3D:
			var sm := ((c as MeshInstance3D).material_override as ShaderMaterial)
			if sm:
				sm.set_shader_parameter("base_color", Color(0.66, 0.42, 0.22))
				sm.set_shader_parameter("dark_color", Color(0.45, 0.27, 0.13))


## Floodlight towers on four-legged lattice frames, each with a grid of lamps.
func _lattice_towers(g0: Node) -> void:
	var g := _group("Towers", g0)
	var lt := _root.get_node("Scenery/LightTowers")
	var steel := _mat(Color(0.25, 0.25, 0.27), 0.5, 0.6)
	var lamp := _mat(Color(1.0, 0.97, 0.88), 0.2, 0.0, 7.0)
	var frame := _mat(Color(0.15, 0.15, 0.16), 0.5, 0.5)
	for c in lt.get_children():
		var nm := String(c.name)
		if not nm.begins_with("Pole"):
			if nm.begins_with("Lamps") and c is MeshInstance3D:
				(c as MeshInstance3D).visible = false
			continue
		(c as MeshInstance3D).visible = false
		var base := (c as Node3D).position
		base.y = 0.0
		var top := 52.0
		var w := 3.0
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]:
				_strut(base + Vector3(sx * w, 0, sz * w), base + Vector3(sx * w * 0.5, top, sz * w * 0.5), 0.4, steel, g)
		var y := 4.0
		while y < top - 4.0:
			var k := 1.0 - y / top * 0.5
			for e in 4:
				var a := Vector3(-1, 0, -1) if e == 0 else (Vector3(1, 0, -1) if e == 1 else (Vector3(1, 0, 1) if e == 2 else Vector3(-1, 0, 1)))
				var b := Vector3(1, 0, -1) if e == 0 else (Vector3(1, 0, 1) if e == 1 else (Vector3(-1, 0, 1) if e == 2 else Vector3(-1, 0, -1)))
				_strut(base + a * w * k + Vector3(0, y, 0), base + b * w * (1.0 - (y + 5.0) / top * 0.5) + Vector3(0, y + 5.0, 0), 0.22, steel, g)
			y += 5.0
		# The lamp head: a frame with a 3 x 4 grid of round lamps, aimed in.
		var to_c := (-base).normalized()
		var hb := Basis.looking_at(Vector3(to_c.x, -0.5, to_c.z).normalized(), Vector3.UP)
		var head := base + Vector3(0, top + 3.0, 0)
		_box_mi("LampFrame", Vector3(12, 8.5, 0.8), frame, Transform3D(hb, head), g)
		for r in 3:
			for q in 4:
				var lp := head + hb * Vector3(-4.5 + q * 3.0, -2.6 + r * 2.6, -0.5)
				_part(_unit_cyl, lamp, Transform3D(hb * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(2.2, 0.4, 2.2)), lp), false)


## Strings of pennant bunting criss-crossing over the arena.
func _bunting(g0: Node) -> void:
	var g := _group("Bunting", g0)
	var xf: Array = []
	var cols: Array = []
	var line_xf: Array = []
	var palette := [Color(0.92, 0.2, 0.2), Color(1.0, 0.78, 0.15), Color(0.2, 0.45, 0.9), Color(0.98, 0.55, 0.15), Color(0.3, 0.75, 0.4)]
	var y := 30.0
	var specs: Array = []
	for k in 7:
		var z := -ARENA_Z + 20.0 + k * (ARENA_Z * 2.0 - 40.0) / 6.0
		specs.append([Vector3(-ARENA_X - 30.0, y, z), Vector3(ARENA_X + 30.0, y, z + _crng.randf_range(-30.0, 30.0))])
	for k in 5:
		var x := -ARENA_X + 30.0 + k * (ARENA_X * 2.0 - 60.0) / 4.0
		specs.append([Vector3(x, y + 3.0, -ARENA_Z - 30.0), Vector3(x + _crng.randf_range(-40.0, 40.0), y + 3.0, ARENA_Z + 30.0)])
	for sp in specs:
		var a: Vector3 = sp[0]
		var b: Vector3 = sp[1]
		var len := a.distance_to(b)
		var n := int(len / 3.2)
		var sag := minf(len * 0.03, 7.0)   # (long lines used to sag right down through the floor)
		var dir := (b - a).normalized()
		var prev := a
		for i in n + 1:
			var t := float(i) / n
			var p := a.lerp(b, t) + Vector3.DOWN * sag * 4.0 * t * (1.0 - t)
			if i > 0:
				var seg := p - prev
				var mid := (p + prev) * 0.5
				var yb := seg.normalized()
				var xb := yb.cross(Vector3.UP).normalized()
				line_xf.append(Transform3D(Basis(xb * 0.08, yb * seg.length(), xb.cross(yb) * 0.08), mid))
			prev = p
			if i < n:
				# A pennant: a triangle hanging from the line.
				var side := dir.cross(Vector3.UP).normalized()
				var fb := Basis(dir * 2.2, Vector3.UP * 2.6, side * 0.1)
				xf.append(Transform3D(fb, p + Vector3.DOWN * 1.3 + dir * 1.6))
				cols.append(palette[i % palette.size()])
	var pennant := PrismMesh.new()
	pennant.size = Vector3(1, 1, 1)
	pennant.left_to_right = 0.5
	var flag_mat := StandardMaterial3D.new()
	flag_mat.vertex_color_use_as_albedo = true
	flag_mat.roughness = 0.8
	flag_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	# (Upside down: the point hangs.)
	var hang: Array = []
	for t: Transform3D in xf:
		hang.append(Transform3D(t.basis * Basis(Vector3.FORWARD, PI), t.origin))
	var mm: MultiMeshInstance3D = load("res://scripts/scatter_mesh.gd").make("Pennants", pennant, hang, cols)
	mm.material_override = flag_mat
	mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(mm, g)
	var cord: MultiMeshInstance3D = load("res://scripts/scatter_mesh.gd").make("Cords", _box(Vector3.ONE), line_xf, [])
	cord.material_override = _mat(Color(0.2, 0.2, 0.2), 0.8)
	cord.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(cord, g)


## The infield: islands of grass with little pines and grey boulders,
## wherever there's room between the roads.
func _islands(g0: Node) -> void:
	var g := _group("Islands", g0)
	var grass := _mat(Color(0.34, 0.55, 0.22), 0.9)
	var pines: Array = []
	var pine_c: Array = []
	var rocks: Array = []
	var rock_c: Array = []
	var cell := 14.0
	var x := -ARENA_X + cell
	var made := 0
	while x < ARENA_X - cell * 0.5:
		var z := -ARENA_Z + cell
		while z < ARENA_Z - cell * 0.5:
			var px := x + _crng.randf_range(-3.0, 3.0)
			var pz := z + _crng.randf_range(-3.0, 3.0)
			var c := _clear(px, pz)
			if c > 7.0:
				var r := minf(c - 3.0, 9.0)
				_part(_unit_cyl, grass, Transform3D(Basis(Vector3.UP, _crng.randf() * TAU) * Basis.from_scale(Vector3(r * 2.0, 0.25, r * 2.0 * _crng.randf_range(0.7, 1.0))), Vector3(px, 0.1, pz)), false)
				made += 1
				var n := 1 + _crng.randi() % 3
				for k in n:
					var a := _crng.randf() * TAU
					var rr := _crng.randf_range(0.0, r * 0.6)
					var h := _crng.randf_range(5.0, 9.0)
					pines.append(Transform3D(Basis.from_scale(Vector3(h * 0.55, h, h * 0.55)).rotated(Vector3.UP, _crng.randf() * TAU), Vector3(px + cos(a) * rr, 0.2, pz + sin(a) * rr)))
					pine_c.append(Color(1, 1, 1) * _crng.randf_range(0.85, 1.1))
				if _crng.randf() < 0.7:
					var a2 := _crng.randf() * TAU
					var rs := _crng.randf_range(2.0, 3.6)
					rocks.append(Transform3D(Basis.from_scale(Vector3(rs, rs * 0.7, rs * 1.1)).rotated(Vector3.UP, _crng.randf() * TAU), Vector3(px + cos(a2) * r * 0.5, 0.0, pz + sin(a2) * r * 0.5)))
					rock_c.append(Color(0.7, 0.7, 0.72))
			z += cell
		x += cell
	for mm in Kit.scatter("Pines", Kit.PINES.slice(0, 3), pines, pine_c, _crng, true):
		_own(mm, g)
	for mm in Kit.scatter("Boulders", [Kit.ROCKS[3]], rocks, rock_c, _crng, false):
		_own(mm, g)
	print("islands: %d" % made)


## Along the barriers: stacks of tyres, hay bales, and flags on tall poles.
func _trackside(g0: Node) -> void:
	var g := _group("Trackside", g0)
	var tyre := _mat(Color(0.08, 0.08, 0.09), 0.85)
	var hay := _mat(Color(0.86, 0.72, 0.38), 0.95)
	var pole := _mat(Color(0.5, 0.36, 0.22), 0.8)
	var flag_cols := [Color(0.9, 0.2, 0.2), Color(0.2, 0.45, 0.9), Color(1.0, 0.75, 0.15), Color(0.95, 0.5, 0.15)]
	var tyres: Array = []
	var bales: Array = []
	var d := 6.0
	var k := 0
	while d < road_len - 6.0:
		var f := _frame(d)
		var w := float(main_path.call("width_at", d))
		var side := -1.0 if k % 2 == 0 else 1.0
		var p: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * side * (w * 0.5 + 3.2)
		p.y = 0.0
		if (f[0] as Vector3).y < 1.0 and _clear(p.x, p.z) > 2.2 and absf(p.x) < ARENA_X - 4.0 and absf(p.z) < ARENA_Z - 4.0:
			var roll := _crng.randf()
			if roll < 0.45:
				for t in 3:
					tyres.append(Transform3D(Basis.IDENTITY, p + Vector3(0, 0.35 + t * 0.62, 0)))
				tyres.append(Transform3D(Basis.IDENTITY, p + (f[1] as Vector3) * 1.5 + Vector3(0, 0.35, 0)))
			elif roll < 0.75:
				var b := Basis.looking_at(Vector3((f[1] as Vector3).x, 0, (f[1] as Vector3).z).normalized(), Vector3.UP)
				bales.append(Transform3D(b, p + Vector3(0, 0.6, 0)))
				bales.append(Transform3D(b, p + b.z * 2.2 + Vector3(0, 0.6, 0)))
				bales.append(Transform3D(b, p + b.z * 1.1 + Vector3(0, 1.8, 0)))
			elif roll < 0.9:
				_own(_mesh_node("FlagPole", _cyl(0.15, 10.0), pole, Transform3D(Basis.IDENTITY, p + Vector3(0, 5.0, 0))), g)
				var fb := Basis.looking_at(Vector3((f[2] as Vector3).x, 0, (f[2] as Vector3).z).normalized(), Vector3.UP)
				_own(_mesh_node("Flag", _box(Vector3(0.08, 3.6, 2.2)), _mat(flag_cols[k % flag_cols.size()], 0.8), Transform3D(fb, p + Vector3(0, 8.0, 0) + fb.z * 1.2)), g)
		d += 14.0
		k += 1
	var tm: MultiMeshInstance3D = load("res://scripts/scatter_mesh.gd").make("Tyres", _cyl(0.9, 0.6), tyres, [])
	tm.material_override = tyre
	_own(tm, g)
	var hm: MultiMeshInstance3D = load("res://scripts/scatter_mesh.gd").make("HayBales", _box(Vector3(1.4, 1.2, 2.2)), bales, [])
	hm.material_override = hay
	_own(hm, g)


## Striped tents by the stands, at the corners of the arena floor.
func _tents(g0: Node) -> void:
	var g := _group("Tents", g0)
	var cols := [Color(0.9, 0.2, 0.2), Color(0.2, 0.4, 0.85), Color(1.0, 0.75, 0.15), Color(0.95, 0.5, 0.15)]
	var white := _mat(Color(0.95, 0.94, 0.9), 0.7)
	var k := 0
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			for j in 3:
				var p := Vector3(sx * (ARENA_X - 14.0 - j * 13.0), 0, sz * (ARENA_Z - 12.0))
				if _clear(p.x, p.z) < 6.0:
					continue
				var col: Color = cols[k % cols.size()]
				_own(_mesh_node("TentRoof", _cyl(6.5, 3.2, 0.2), _mat(col, 0.7), Transform3D(Basis(Vector3.UP, PI * 0.25), p + Vector3(0, 5.6, 0))), g)
				_own(_mesh_node("TentValance", _cyl(6.6, 0.8), white, Transform3D(Basis(Vector3.UP, PI * 0.25), p + Vector3(0, 3.8, 0))), g)
				for q in 4:
					var a := PI * 0.25 + q * PI * 0.5
					_own(_mesh_node("TentPost", _cyl(0.12, 4.2), white, Transform3D(Basis.IDENTITY, p + Vector3(cos(a) * 4.4, 2.1, sin(a) * 4.4))), g)
				_own(_mesh_node("Table", _box(Vector3(4.0, 1.0, 1.4)), white, Transform3D(Basis.IDENTITY, p + Vector3(0, 0.5, 0))), g)
				k += 1



## The raised stretches (the big hill, the landing deck, the climb to the
## jump) stood on sheer brown walls. Packed-dirt slopes down to the floor
## now, as in the concept (the look only: the road's own sides still hold).
func _dirt_skirts(g0: Node) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var quads := 0
	for i in dense.size() - 1:
		var a: Array = dense[i]
		var b: Array = dense[i + 1]
		var pa: Vector3 = a[0]
		var pb: Vector3 = b[0]
		if maxf(pa.y, pb.y) < 0.5:
			continue
		var fwd := Vector3(pb.x - pa.x, 0.0, pb.z - pa.z)
		if fwd.length() < 0.01:
			continue
		fwd = fwd.normalized()
		var right := fwd.cross(Vector3.UP).normalized()
		for side: float in [-1.0, 1.0]:
			var ea := pa + right * side * (float(a[1]) * 0.5 + 0.6)
			var eb := pb + right * side * (float(b[1]) * 0.5 + 0.6)
			# Out to the floor at a 40 degree-ish slope, short of other roads.
			var oa := ea + right * side * maxf(pa.y, 0.0) * 1.2
			var ob := eb + right * side * maxf(pb.y, 0.0) * 1.2
			for k in 6:
				if _clear(oa.x, oa.z) > 1.5 and _clear(ob.x, ob.z) > 1.5:
					break
				oa = ea.lerp(oa, 0.7)
				ob = eb.lerp(ob, 0.7)
			oa.y = -0.05
			ob.y = -0.05
			var n := (eb - ea).cross(oa - ea).normalized()
			if n.y < 0.0:
				n = -n
			for v in ([ea, eb, ob, ea, ob, oa] if side > 0.0 else [ea, ob, eb, ea, oa, ob]):
				st.set_normal(n)
				st.set_uv(Vector2((v as Vector3).x, (v as Vector3).z) * 0.1)
				st.add_vertex(v)
			quads += 1
	if quads == 0:
		return
	var mi := MeshInstance3D.new()
	mi.name = "DirtSlopes"
	mi.mesh = st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/dirt_floor.gdshader")
	mat.set_shader_parameter("base_color", Color(0.6, 0.38, 0.2))
	mat.set_shader_parameter("dark_color", Color(0.42, 0.26, 0.13))
	mi.material_override = mat
	_own(mi, g0)
	print("dirt slopes: %d quads" % quads)
