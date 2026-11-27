extends SceneTree
## Build-time helper: generates scenes/tracks/backyard_canyon.tscn.
## Layout follows Rauel's canyon design doc, translated to 1/18 RC scale.

const S := 0.7  # horizontal scale applied to all design coordinates
const OUT := "res://scenes/tracks/backyard_canyon.tscn"
const Kit := preload("res://tools/kit_util.gd")

var _root: Node3D
var main_curve: Curve3D
var main_path: Path3D
var high_curve: Curve3D
var main_pts: Array = []
var high_pts: Array = []


func _init() -> void:
	_root = Node3D.new()
	_root.name = "BackyardCanyon"
	_build()
	print("painted signs: %d" % SignArt.swap_all(_root, []))   # (Nov 26)
	SignBoards.fit(_root)   # (Nov 26: each sign fills its board)
	SignOverrides.apply(_root, str(OUT).get_file())   # (Nov 27: single-sign fixes from Rauel's playtest)
	var packed := PackedScene.new()
	assert(packed.pack(_root) == OK)
	print("saved backyard_canyon.tscn: ", ResourceSaver.save(packed, OUT))
	print("main route length: %.0f units, high road: %.0f units" % [main_curve.get_baked_length(), high_curve.get_baked_length()])
	quit()


# ---------------------------------------------------------------- helpers
func P(x: float, y: float, z: float) -> Vector3:
	return Vector3(x * S, y, z * S)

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

var _rock_mat: ShaderMaterial
## The canyon walls are landscaping blocks now (Rauel's concept, Oct 8).
func _rock() -> ShaderMaterial:
	if _rock_mat == null:
		_rock_mat = ShaderMaterial.new()
		_rock_mat.shader = load("res://shaders/stone_blocks.gdshader")
	return _rock_mat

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

func _cyl(radius: float, height: float, top := -1.0, caps := true) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = radius if top < 0.0 else top
	c.bottom_radius = radius
	c.height = height
	c.cap_top = caps
	c.cap_bottom = caps
	c.radial_segments = 32
	return c

func _sphere(radius: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	return s

## A solid (collidable) prop: a StaticBody3D with a box collider and a mesh.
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

func _solid_cyl(node_name: String, radius: float, height: float, pos: Vector3, mat: Material, parent: Node, top := -1.0) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = node_name
	sb.position = pos
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = maxf(radius, top)
	shape.height = height
	cs.shape = shape
	sb.add_child(cs)
	sb.add_child(_mesh_node("Mesh", _cyl(radius, height, top), mat))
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

## Position, forward, right, up on a curve at a distance along it.
func _frame(curve: Curve3D, d: float) -> Array:
	var total := curve.get_baked_length()
	d = clampf(d, 0.0, total)
	var p := curve.sample_baked(d, true)
	var a := curve.sample_baked(clampf(d - 0.5, 0.0, total), true)
	var b := curve.sample_baked(clampf(d + 0.5, 0.0, total), true)
	var fwd := (b - a).normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	var up := right.cross(fwd).normalized()
	return [p, fwd, right, up]

func _xform_on(curve: Curve3D, d: float, lateral := 0.0, lift := 0.0) -> Transform3D:
	var f := _frame(curve, d)
	var pos: Vector3 = f[0] + f[2] * lateral + f[3] * lift
	return Transform3D(Basis.looking_at(f[1], f[3]), pos)

func _offset_of(curve: Curve3D, p: Vector3) -> float:
	return curve.get_closest_offset(p)


# ---------------------------------------------------------------- build
func _build() -> void:
	_environment()
	_ground_and_water()
	_roads()
	_race_objects()
	_scenery()
	_car_camera_hud()


## The new look (Oct 8, from Rauel's concept): a real sky (Poly Haven HDRI,
## its sun turned to match ours), warm late-afternoon sun, soft shadows,
## contact shadows, a little haze, AgX and a warm grade.
const SKY_FILE := "res://assets/skies/table_mountain_2_puresky.exr"
const SKY_U := 0.638
const SUN_EL := 26.0
const SUN_YAW := 140.0

func _environment() -> void:
	var pano := ShaderMaterial.new()
	pano.shader = load("res://shaders/sky_clip.gdshader")
	pano.set_shader_parameter("source_panorama", load(SKY_FILE))
	pano.set_shader_parameter("exposure", 1.25)
	pano.set_shader_parameter("clip_deg", -90.0)
	var sky := Sky.new()
	sky.sky_material = pano
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.sky_rotation = Vector3(0, deg_to_rad(SKY_U * 360.0 - (180.0 - SUN_YAW)), 0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.65
	env.ambient_light_color = Color(1.0, 0.86, 0.7)
	env.ambient_light_sky_contribution = 0.85
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.ssao_enabled = true
	env.ssao_radius = 2.4
	env.ssao_intensity = 2.2
	env.ssao_power = 1.6
	env.ssao_detail = 0.6
	env.ssao_light_affect = 0.15
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(1.0, 0.84, 0.68)
	env.fog_density = 0.0005
	env.fog_aerial_perspective = 0.85
	env.fog_sky_affect = 0.1
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_strength = 1.0
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.3
	env.adjustment_contrast = 1.08
	var grade := Gradient.new()
	grade.set_color(0, Color(0, 0, 0))
	grade.set_color(1, Color(1, 1, 1))
	grade.add_point(0.62, Color(0.655, 0.632, 0.6))
	var lut := GradientTexture1D.new()
	lut.gradient = grade
	lut.width = 256
	env.adjustment_color_correction = lut
	var we := WorldEnvironment.new()
	we.name = "WorldEnvironment"
	we.environment = env
	_own(we, _root)

	var sun := DirectionalLight3D.new()
	sun.name = "Sun"
	sun.light_color = Color(1.0, 0.86, 0.68)
	sun.light_energy = 1.9
	sun.rotation_degrees = Vector3(-SUN_EL, SUN_YAW, 0)
	sun.shadow_enabled = true
	sun.light_angular_distance = 1.2
	sun.shadow_blur = 1.5
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 300.0
	sun.directional_shadow_blend_splits = true
	_own(sun, _root)


func _ground_and_water() -> void:
	var g := _group("Ground")
	var sand := ShaderMaterial.new()
	sand.shader = load("res://shaders/lawn.gdshader")   # (the canyon floor is lawn now)
	var plane := PlaneMesh.new()
	plane.size = Vector2(1600, 1600)
	var floor_body := StaticBody3D.new()
	floor_body.name = "WashFloor"
	floor_body.set_meta("surface", "sand")
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1600, 2, 1600)
	cs.shape = shape
	cs.position = Vector3(0, -13, 0)
	floor_body.add_child(cs)
	floor_body.add_child(_mesh_node("Lawn", plane, sand, Transform3D(Basis.IDENTITY, Vector3(0, -12, 0))))
	_own(floor_body, g)

	var water := ShaderMaterial.new()
	water.shader = load("res://shaders/water.gdshader")
	# Pond under the high road, and a pool under the big jump.
	for spot in [[P(-60, -10.5, -470), Vector2(170, 130)], [P(75, -10.5, 45), Vector2(60, 70)], [P(-200, -10.5, 40), Vector2(90, 60)]]:
		var q := PlaneMesh.new()
		q.size = spot[1]
		_own(_mesh_node("Water", q, water, Transform3D(Basis.IDENTITY, spot[0])), g)


func _roads() -> void:
	var roads := _group("Roads")
	# ---- Main loop (driving order). Starts at the big-jump landing. ----
	# [x, y, z, width, barriers(0 none/1 left/2 right/3 both), fill(1 solid/0 bridge)]
	var M := [
		[112, 19, 44, 30, 3, 1],     # 0 landing zone
		[150, 12, 50, 28, 3, 1],     # 1
		[205, 4, 64, 26, 3, 1],      # 2
		[250, 2, 115, 24, 3, 1],     # 3 sweep right
		[245, 0, 195, 24, 3, 1],     # 4
		[185, 0, 245, 24, 3, 1],     # 5
		[95, 0, 255, 24, 3, 1],      # 6
		[25, 0, 215, 26, 3, 1],      # 7
		[0, 0, 140, 28, 3, 1],       # 8 start straight
		[0, 0, 60, 30, 3, 1],        # 9 start line
		[0, 0, -60, 30, 3, 1],       # 10
		[0, 0, -130, 28, 3, 1],      # 11 climb
		[0, 16, -250, 28, 3, 1],     # 12 crest
		[0, 4, -320, 26, 3, 1],      # 13
		[-20, 0, -390, 24, 3, 1],    # 14 lower canyon
		[-80, 0, -460, 22, 3, 1],    # 15
		[-170, 0, -500, 26, 3, 1],   # 16 merge (high road drops in over the barrier)
		[-280, 6, -480, 26, 3, 1],   # 17 sweeping bend
		[-360, 10, -400, 24, 3, 1],  # 18
		[-400, 12, -300, 22, 3, 1],  # 19 party zone
		[-400, 12, -200, 22, 3, 1],  # 20
		[-370, 8, -140, 20, 3, 1],   # 21 S-curves down
		[-420, 4, -70, 20, 3, 1],    # 22
		[-380, 0, 0, 20, 3, 1],      # 23
		[-330, -6, 70, 20, 3, 1],    # 24 low wash
		[-240, -6, 120, 20, 3, 1],   # 25 bucket tunnel
		[-150, -2, 135, 20, 3, 1],   # 26 climb
		[-90, 12, 120, 18, 3, 1],    # 27
		[-40, 22, 90, 16, 3, 0],     # 28 bridge
		[0, 26, 60, 14, 3, 0],       # 29 high crossing (over the start line)
		[50, 26, 45, 14, 3, 0],      # 30
		[90, 27.5, 40, 14, 3, 0],    # 31 jump lip
	]
	var pts := []
	var widths := PackedFloat32Array()
	var bars := PackedInt32Array()
	var fills := PackedInt32Array()
	for m in M:
		pts.append(P(m[0], m[1], m[2]))
		widths.append(m[3])
		bars.append(m[4])
		fills.append(m[5])
	main_pts = pts
	main_curve = _curve(pts)
	main_path = _road("MainRoad", main_curve, widths, bars, fills, 0, roads)

	# ---- High road: narrow wooden planks across the canyon. ----
	var H := [
		[10, 21, -295, 14], [16, 21.5, -350, 11], [10, 22, -410, 10], [-28, 22.5, -470, 10],
		[-90, 22, -528, 10], [-150, 17, -555, 11], [-205, 12, -545, 12], [-250, 9.8, -515, 12], [-288, 9.2, -494, 12],
	]
	var hp := []
	var hw := PackedFloat32Array()
	for h in H:
		hp.append(P(h[0], h[1], h[2]))
		hw.append(h[3])
	high_pts = hp
	high_curve = _curve(hp)
	var zeros := PackedInt32Array()
	zeros.resize(hp.size())
	_road("HighRoad", high_curve, hw, zeros, zeros, 1, roads)


func _road(node_name: String, curve: Curve3D, widths: PackedFloat32Array, bars: PackedInt32Array, fills: PackedInt32Array, surface: int, parent: Node) -> Path3D:
	var road := Path3D.new()
	road.name = node_name
	road.set_script(load("res://scripts/road_path.gd"))
	road.curve = curve
	road.set("point_widths", widths)
	road.set("point_barriers", bars)
	road.set("point_fill", fills)
	road.set("surface", surface)
	road.set("thickness", 1.2)
	if surface != 1:
		road.set("side_material", _rock())   # (the plank ramp keeps its planks)
	# A cool tint so the asphalt stays charcoal in the warm light (as on the
	# new-look tracks).
	road.set("asphalt_tint", Color(0.45, 0.56, 0.95))
	_own(road, parent)
	return road


func _main_d(index: int, extra := 0.0) -> float:
	return _offset_of(main_curve, main_pts[index]) + extra

func _high_d(index: int, extra := 0.0) -> float:
	return _offset_of(high_curve, high_pts[index]) + extra


func _wedge(node_name: String, length: float, height: float, width: float, xform: Transform3D, color: Color, parent: Node) -> void:
	# Ramp that rises along -Z of xform; xform.origin is the low edge's center.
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


func _race_objects() -> void:
	var race := _group("Race")

	# --- Checkpoints, in order. The first is the start/finish line. ---
	var cps := _group("Checkpoints", race)
	var cp_spots := [_main_d(9), _main_d(11, 15), _main_d(17, -6), _main_d(19, 40), _main_d(24), _main_d(27), _main_d(2), _main_d(6)]
	for i in cp_spots.size():
		var a := Area3D.new()
		a.name = "Checkpoint%d" % i
		a.transform = _xform_on(main_curve, cp_spots[i], 0.0, 0.6)
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(40, 14, 4)
		cs.shape = shape
		cs.position = Vector3(0, 5, 0)
		a.add_child(cs)
		_own(a, cps)

	# --- Boost pads: [main point, distance after it, sideways offset]. ---
	var pads := _group("BoostPads", race)
	var pad_spots := [[9, 30, 6], [10, 15, -6], [11, 55, 8], [16, 25, 0], [20, 5, 0], [22, 0, -5], [25, -15, 4], [27, -20, 0], [30, 0, 0], [5, 0, 0], [1, 10, -6]]
	var n := 0
	for ps in pad_spots:
		_pad("Pad%d" % n, _xform_on(main_curve, _main_d(ps[0], ps[1]), ps[2], 0.0), pads)
		n += 1
	for hs in [[1, 10], [3, 5], [5, 0]]:
		_pad("HighPad%d" % n, _xform_on(high_curve, _high_d(hs[0], hs[1]), 0.0, 0.0), pads)
		n += 1

	# --- The aerial line at the crest: kicker → rings → high road. ---
	var lines := _group("AerialLines", race)
	var crest := _main_d(12)
	var kick := _xform_on(main_curve, crest - 7.0, 8.0, -0.05)
	_wedge("CrestKicker", 7.0, 1.7, 7.0, kick, Color(1.0, 0.6, 0.15), lines)
	var lip := _xform_on(main_curve, crest, 8.0, 0.0)
	var fwd := -lip.basis.z
	var up := lip.basis.y
	_ring("CrestRing1", lip.origin + fwd * 8.0 + up * 4.5, fwd, lines)
	_ring("CrestRing2", lip.origin + fwd * 17.0 + up * 6.5, fwd, lines)
	# Ring over the big jump gap.
	var gap_mid: Vector3 = (main_pts[31] + main_pts[0]) * 0.5 + Vector3(0, 5.5, 0)
	_ring("JumpRing", gap_mid, (main_pts[0] - main_pts[31]).normalized(), lines)

	# --- Grind rail: a long climbing cable from just after the crest that
	# cuts the corner and drops you onto the far end of the high road.
	# Hardest to reach and balance, fastest when you nail it. ---
	var d0 := _main_d(13, 14.0)
	var f0 := _frame(main_curve, d0)
	var f1 := _frame(main_curve, d0 + 40.0)
	var fh_a := _frame(high_curve, _high_d(4, -22.0))
	var fh_b := _frame(high_curve, _high_d(4, -6.0))
	var r0: Vector3 = f0[0] + f0[2] * 5.0 + f0[3] * 1.7
	var r1: Vector3 = f1[0] + f1[2] * 9.0 + f1[3] * 8.0
	var r2: Vector3 = fh_a[0] + fh_a[3] * 3.4
	var r3: Vector3 = fh_b[0] + fh_b[3] * 1.4
	var rail := Path3D.new()
	rail.name = "CanyonRail"
	rail.set_script(load("res://scripts/grind_rail.gd"))
	rail.curve = _curve([r0, r1, r2, r3])
	rail.set("show_posts", false)
	rail.set("min_speed", 60.0)
	_own(rail, lines)
	var kick2 := _xform_on(main_curve, d0 - 9.0, 5.0, -0.05)
	_wedge("RailKicker", 6.0, 1.3, 5.0, kick2, Color(0.8, 0.82, 0.88), lines)
	# Report how close the rail passes to the rock towers (should be > 7).
	var closest := 999.0
	var rc: Curve3D = rail.curve
	for k in 60:
		var rp := rc.sample_baked(rc.get_baked_length() * k / 60.0)
		for d in [_high_d(1), _high_d(2, 10), _high_d(3, 20), _high_d(4), _high_d(5, -10)]:
			var tp: Vector3 = _frame(high_curve, d)[0]
			if rp.y < tp.y + 1.0:
				closest = minf(closest, Vector2(rp.x - tp.x, rp.z - tp.z).length())
	print("rail closest to a tower: %.1f" % closest)
	print("rail: start %s end %s length %.0f" % [r0, r3, rail.curve.get_baked_length()])


func _pad(node_name: String, xform: Transform3D, parent: Node) -> void:
	var pad := Area3D.new()
	pad.name = node_name
	pad.set_script(load("res://scripts/boost_pad.gd"))
	pad.transform = xform
	_own(pad, parent)


func _ring(node_name: String, pos: Vector3, facing: Vector3, parent: Node) -> void:
	var ring := Area3D.new()
	ring.name = node_name
	ring.set_script(load("res://scripts/boost_ring.gd"))
	ring.transform = Transform3D(Basis.looking_at(facing, Vector3.UP), pos)
	ring.set("radius", 4.5)
	_own(ring, parent)


# ---------------------------------------------------------------- scenery
func _scenery() -> void:
	var sc := _group("Scenery")
	_rock_towers(sc)
	_start_area(sc)
	_party_zone(sc)
	_landmarks(sc)
	_backyard_edges(sc)
	_garden(sc)


func _rock_towers(parent: Node) -> void:
	var rocks := _group("Rocks", parent)
	# Towers holding up the high road ("road connects rock to rock").
	var i := 0
	for d in [_high_d(1), _high_d(2, 10), _high_d(3, 20), _high_d(4), _high_d(5, -10)]:
		var f := _frame(high_curve, d)
		var top: Vector3 = f[0]
		var h := top.y - 1.2 + 12.0
		# Thinner where the main road runs close beneath (one used to stand
		# in it); none at all if there's no room.
		var gap := 999.0
		var md := 0.0
		while md < main_curve.get_baked_length():
			var mp := main_curve.sample_baked(md)
			if mp.y < top.y - 3.0:
				gap = minf(gap, Vector2(mp.x - top.x, mp.z - top.z).length() - 12.0)
			md += 2.0
		var radius := minf(6.5, gap)
		if radius >= 1.5:
			_solid_cyl("HighTower%d" % i, radius, h, Vector3(top.x, -12.0 + h * 0.5, top.z), _rock(), rocks, radius * 0.74)
		i += 1
	# Free-standing mesas and spires around the canyon.
	var mesas := [
		[P(60, 0, -330), 14, 40], [P(-130, 0, -380), 18, 30], [P(-260, 0, -600), 22, 46], [P(-470, 0, -420), 20, 38],
		[P(-300, 0, -200), 12, 28], [P(-480, 0, 20), 16, 34], [P(-120, 0, 220), 18, 26], [P(140, 0, -120), 16, 30],
		[P(320, 0, 30), 20, 44], [P(130, 0, 330), 22, 30], [P(-250, 0, 260), 14, 52], [P(60, 0, -560), 20, 36],
	]
	i = 0
	for m in mesas:
		var p: Vector3 = m[0]
		var r: float = m[1]
		var h: float = m[2]
		_blocked.append([Vector2(p.x, p.z), r * 1.3 + 4.0])
		if i % 2 == 0:
			# A giant terracotta flower pot (the concept's garden), plants on top.
			var hh := minf(h, 30.0) + 12.0
			_solid_cyl("Pot%d" % i, r * 0.82, hh, Vector3(p.x, -12.0 + hh * 0.5, p.z), _terracotta(), rocks, r)
			_own(_mesh_node("PotRim", _cyl(r * 1.08, 3.0, r * 1.08), _terracotta(), Transform3D(Basis.IDENTITY, Vector3(p.x, -12.0 + hh - 1.0, p.z))), rocks)
			_own(_mesh_node("PotSoil", _cyl(r * 0.98, 0.6, r * 0.98), _mat(Color(0.24, 0.16, 0.1), 0.95), Transform3D(Basis.IDENTITY, Vector3(p.x, -12.0 + hh + 0.2, p.z))), rocks)
			_pot_plants.append([Vector3(p.x, -12.0 + hh + 0.3, p.z), r])
		else:
			_solid_cyl("Mesa%d" % i, r, h + 12.0, Vector3(p.x, -12.0 + (h + 12.0) * 0.5, p.z), _rock(), rocks, r * 0.8)
			_pot_plants.append([Vector3(p.x, -12.0 + h + 12.0, p.z), r * 0.8])
		i += 1
	# Rock arch over the sweeping bend: "take the bend under the arch".
	var fa := _frame(main_curve, _main_d(18, -10))
	var c: Vector3 = fa[0]
	var right: Vector3 = fa[2]
	for side in [-1.0, 1.0]:
		var base: Vector3 = c + right * side * 17.0
		_solid_cyl("ArchLeg%d" % int(side), 5.5, 46.0, Vector3(base.x, -12.0 + 23.0, base.z), _rock(), rocks, 4.5)
	var span := Transform3D(Basis.looking_at(right, Vector3.UP), c + Vector3(0, 30, 0))
	_solid_box("ArchTop", Vector3(9, 8, 44), span, _rock(), rocks)


func _start_area(parent: Node) -> void:
	var g := _group("StartArea", parent)
	var line := _xform_on(main_curve, _main_d(9), 0.0, 0.0)
	var right := line.basis.x
	var gantry_mat := _mat(Color(0.12, 0.12, 0.14), 0.5, 0.4)
	for side in [-1.0, 1.0]:
		var pos: Vector3 = line.origin + right * side * 17.5 + Vector3(0, 7, 0)
		_solid_box("GantryLeg%d" % int(side), Vector3(1.6, 14, 1.6), Transform3D(line.basis, pos), gantry_mat, g)
	var beam := _mesh_node("GantryBeam", _box(Vector3(36.6, 3.2, 1.6)), _checker_mat(), Transform3D(line.basis, line.origin + Vector3(0, 14, 0)))
	_own(beam, g)
	var label := Label3D.new()
	label.name = "StartLabel"
	label.text = "START  ·  FINISH"
	label.font_size = 160
	label.outline_size = 24
	label.pixel_size = 0.012
	label.transform = Transform3D(line.basis, line.origin + Vector3(0, 14, 0) + line.basis.z * 0.9)
	_own(label, g)
	# Finish line stripe painted across the road.
	var stripe := PlaneMesh.new()
	stripe.size = Vector2(30, 2.4)
	_own(_mesh_node("FinishStripe", stripe, _checker_mat(), Transform3D(line.basis, line.origin + Vector3(0, 0.04, 0))), g)
	# Bleachers with toy spectators beside the start straight.
	var bl := _xform_on(main_curve, _main_d(9, -20), 25.0, 0.0)
	for row in 4:
		var step_pos: Vector3 = bl.origin + bl.basis.x * row * 2.4 + Vector3(0, row * 1.4 + 0.7, 0)
		_solid_box("Bleacher%d" % row, Vector3(2.4, 1.4 + row * 2.8, 40), Transform3D(bl.basis, step_pos - Vector3(0, row * 1.4, 0)), _mat(Color(0.75, 0.75, 0.8), 0.6, 0.3), g)
		for k in 9:
			var fan_pos: Vector3 = step_pos + Vector3(0, row * 1.4 + 1.6, 0) - bl.basis.z * (k * 4.2 - 17.0)
			_spectator(fan_pos, g, row * 9 + k)


func _checker_mat() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nvoid fragment() {\n\tvec2 c = floor(UV * vec2(24.0, 2.0));\n\tALBEDO = vec3(mod(c.x + c.y, 2.0));\n\tROUGHNESS = 0.6;\n}\n"
	var m := ShaderMaterial.new()
	m.shader = sh
	return m


const FUN_COLORS := [Color(0.95, 0.25, 0.3), Color(0.2, 0.55, 0.95), Color(1.0, 0.8, 0.15), Color(0.3, 0.8, 0.4), Color(0.95, 0.45, 0.8), Color(1.0, 0.55, 0.1)]

func _spectator(pos: Vector3, parent: Node, seed_i: int) -> void:
	# A toy figure: body + head.
	var col: Color = FUN_COLORS[seed_i % FUN_COLORS.size()]
	var fig := Node3D.new()
	fig.name = "Fan%d" % seed_i
	fig.position = pos
	fig.add_child(_mesh_node("Body", _cyl(0.55, 1.6), _mat(col)))
	fig.add_child(_mesh_node("Head", _sphere(0.5), _mat(Color(1.0, 0.85, 0.65)), Transform3D(Basis.IDENTITY, Vector3(0, 1.25, 0))))
	_own(fig, parent)


func _balloon(pos: Vector3, radius: float, color: Color, parent: Node, string_len: float) -> void:
	var b := Node3D.new()
	b.name = "Balloon"
	b.position = pos
	b.add_child(_mesh_node("Ball", _sphere(radius), _mat(color, 0.25, 0.0, 0.08), Transform3D(Basis.IDENTITY.scaled(Vector3(1, 1.15, 1)), Vector3.ZERO)))
	b.add_child(_mesh_node("String", _cyl(0.08, string_len), _mat(Color(0.95, 0.95, 0.95)), Transform3D(Basis.IDENTITY, Vector3(0, -radius - string_len * 0.5, 0))))
	_own(b, parent)


func _party_zone(parent: Node) -> void:
	var g := _group("PartyZone", parent)
	var d_start := _main_d(19, -20)
	var d_end := _main_d(20, 15)
	var mid := _xform_on(main_curve, (d_start + d_end) * 0.5, 0.0, 0.0)
	var deck_mat := _mat(Color(0.7, 0.52, 0.34), 0.85)
	var box_mat := _mat(Color(0.78, 0.62, 0.42), 0.9)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for side in [-1.0, 1.0]:
		# A raised wooden deck on each side of the road, at road height.
		var deck_pos: Vector3 = mid.origin + mid.basis.x * side * 30.0
		var deck_h: float = mid.origin.y + 12.0 - 0.6
		var deck := _solid_box("Deck%d" % int(side), Vector3(36, deck_h, 110), Transform3D(mid.basis, Vector3(deck_pos.x, -12.0 + deck_h * 0.5, deck_pos.z)), deck_mat, g)
		deck.set_meta("surface", "wood")
		var top_y: float = mid.origin.y - 0.6
		# Cardboard-box "buildings", stacked.
		for k in 7:
			var along := -45.0 + k * 15.0 + rng.randf_range(-3, 3)
			var sz := Vector3(rng.randf_range(7, 12), rng.randf_range(5, 11), rng.randf_range(7, 11))
			var base: Vector3 = deck_pos + mid.basis.x * side * rng.randf_range(2, 10) - mid.basis.z * along
			_solid_box("Box%d_%d" % [int(side), k], sz, Transform3D(mid.basis.rotated(Vector3.UP, rng.randf_range(-0.3, 0.3)), Vector3(base.x, top_y + sz.y * 0.5, base.z)), box_mat, g)
			if k % 2 == 0:
				var sz2 := sz * 0.6
				_solid_box("BoxTop%d_%d" % [int(side), k], sz2, Transform3D(mid.basis, Vector3(base.x, top_y + sz.y + sz2.y * 0.5, base.z)), box_mat, g)
				_spectator(Vector3(base.x, top_y + sz.y + sz2.y + 0.8, base.z), g, k + 20)
		# Toy tents along the road edge.
		for k in 4:
			var along := -36.0 + k * 24.0
			# (On the road's own frame where each one stands: placed off the
			# middle's frame, the end tents sat out on the bending road.)
			var tx := _xform_on(main_curve, (d_start + d_end) * 0.5 + along, side * 17.0)
			var tp: Vector3 = tx.origin
			var tent := PrismMesh.new()
			tent.size = Vector3(6, 5, 6)
			_own(_mesh_node("Tent%d_%d" % [int(side), k], tent, _mat(FUN_COLORS[(k + int(side) + 2) % 6]), Transform3D(tx.basis, Vector3(tp.x, top_y + 2.5, tp.z))), g)
		# Balloon bunches.
		for k in 3:
			var bp: Vector3 = mid.origin + mid.basis.x * side * rng.randf_range(20, 40) - mid.basis.z * (-40.0 + k * 40.0)
			for b in 4:
				_balloon(bp + Vector3(rng.randf_range(-3, 3), top_y + 22.0 + rng.randf_range(-2, 4), rng.randf_range(-3, 3)) - Vector3(0, 0, 0), 2.6, FUN_COLORS[(b + k) % 6], g, 14.0)
	# Bunting strung across the road.
	for k in 3:
		var tf := _xform_on(main_curve, d_start + 25.0 + k * 35.0, 0.0, 13.0)
		var line := _mesh_node("BuntingLine%d" % k, _box(Vector3(36, 0.12, 0.12)), _mat(Color(0.95, 0.95, 0.95)), tf)
		_own(line, g)
		for f in 12:
			var flag := PrismMesh.new()
			flag.size = Vector3(1.6, 2.0, 0.1)
			var fp: Vector3 = tf.origin + tf.basis.x * (-16.5 + f * 3.0) - Vector3(0, 1.1, 0)
			_own(_mesh_node("Flag%d_%d" % [k, f], flag, _mat(FUN_COLORS[f % 6]), Transform3D(tf.basis.rotated(tf.basis.z, PI), fp)), g)
	# The giant birthday cake: the party's landmark.
	var cake_pos: Vector3 = mid.origin + mid.basis.x * 52.0
	var cake := Node3D.new()
	cake.name = "GiantCake"
	cake.position = Vector3(cake_pos.x, -12.0, cake_pos.z)
	var layers := [[18.0, 30.0, Color(0.96, 0.85, 0.9)], [13.0, 10.0, Color(0.98, 0.95, 0.88)], [9.0, 8.0, Color(0.96, 0.6, 0.75)]]
	var y := 0.0
	for L in layers:
		cake.add_child(_mesh_node("Layer", _cyl(L[0], L[1]), _mat(L[2], 0.6), Transform3D(Basis.IDENTITY, Vector3(0, y + L[1] * 0.5, 0))))
		y += L[1]
	for k in 6:
		var a := TAU * k / 6.0
		var cp := Vector3(cos(a) * 5.0, y + 3.0, sin(a) * 5.0)
		cake.add_child(_mesh_node("Candle%d" % k, _cyl(0.6, 6.0), _mat(FUN_COLORS[k]), Transform3D(Basis.IDENTITY, cp)))
		cake.add_child(_mesh_node("Flame%d" % k, _sphere(0.8), _mat(Color(1.0, 0.7, 0.2), 0.3, 0.0, 3.0), Transform3D(Basis.IDENTITY, cp + Vector3(0, 3.8, 0))))
	_own(cake, g)
	var banner := Label3D.new()
	banner.name = "PartyBanner"
	banner.text = "RACE DAY PARTY!"
	banner.font_size = 200
	banner.outline_size = 30
	banner.pixel_size = 0.03
	banner.modulate = Color(1.0, 0.85, 0.3)
	banner.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	banner.position = cake.position + Vector3(0, y + 14.0, 0)
	_own(banner, g)


func _landmarks(parent: Node) -> void:
	var g := _group("Landmarks", parent)
	# Giant balloon cluster beside the crest: points at the aerial line.
	var crest := _xform_on(main_curve, _main_d(12), 0.0, 0.0)
	var cluster: Vector3 = crest.origin + crest.basis.x * 34.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for k in 6:
		_balloon(Vector3(cluster.x + rng.randf_range(-6, 6), 34.0 + rng.randf_range(-4, 6), cluster.z + rng.randf_range(-6, 6)), 5.0, FUN_COLORS[k], g, 30.0)

	# 5-gallon bucket lying on its side: the low wash runs straight through it.
	var bt := _xform_on(main_curve, _main_d(25, -6), 0.0, 0.0)
	var bucket := Node3D.new()
	bucket.name = "BucketTunnel"
	bucket.transform = Transform3D(bt.basis * Basis(Vector3.RIGHT, PI * 0.5), bt.origin + bt.basis.y * 8.5)
	var shell_mat := _mat(Color(0.12, 0.32, 0.85), 0.45)   # blue, like the concept
	shell_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	bucket.add_child(_mesh_node("Shell", _cyl(14.0, 34.0, 15.0, false), shell_mat))
	for k in 3:
		var rim := TorusMesh.new()
		rim.inner_radius = 14.6
		rim.outer_radius = 15.6
		bucket.add_child(_mesh_node("Rim%d" % k, rim, shell_mat, Transform3D(Basis.IDENTITY, Vector3(0, 17.0 - k * 1.6, 0))))
	_own(bucket, g)

	# Red toolbox beside the S-curves.
	var tb := _xform_on(main_curve, _main_d(22, 10), -42.0, 0.0)
	var box := Node3D.new()
	box.name = "Toolbox"
	box.transform = Transform3D(tb.basis, Vector3(tb.origin.x, -12.0, tb.origin.z))
	box.add_child(_mesh_node("Body", _box(Vector3(22, 18, 40)), _mat(Color(0.82, 0.1, 0.1), 0.35, 0.5), Transform3D(Basis.IDENTITY, Vector3(0, 9, 0))))
	box.add_child(_mesh_node("Lid", _box(Vector3(23, 3, 41)), _mat(Color(0.65, 0.05, 0.05), 0.35, 0.5), Transform3D(Basis.IDENTITY, Vector3(0, 19.5, 0))))
	box.add_child(_mesh_node("Handle", _box(Vector3(2, 6, 20)), _mat(Color(0.15, 0.15, 0.17), 0.4, 0.8), Transform3D(Basis.IDENTITY, Vector3(0, 23.5, 0))))
	_own(box, g)

	# Patio fan towering over the final turn.
	var fan_pos := P(300, -12, 170)
	var fan := Node3D.new()
	fan.name = "PatioFan"
	fan.position = fan_pos
	var fan_mat := _mat(Color(0.92, 0.93, 0.95), 0.4, 0.2)
	fan.add_child(_mesh_node("Pole", _cyl(1.2, 42.0), fan_mat, Transform3D(Basis.IDENTITY, Vector3(0, 21, 0))))
	fan.add_child(_mesh_node("Base", _cyl(9.0, 2.0), fan_mat, Transform3D(Basis.IDENTITY, Vector3(0, 1, 0))))
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 52, 0)
	head.rotation_degrees.y = -60.0
	var cage := TorusMesh.new()
	cage.inner_radius = 13.0
	cage.outer_radius = 14.0
	head.add_child(_mesh_node("Cage", cage, fan_mat, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)))
	var blades := Node3D.new()
	blades.name = "Blades"
	blades.set_script(load("res://scripts/spinner.gd"))
	blades.set("axis", Vector3.FORWARD)
	blades.set("speed", 0.6)
	for k in 3:
		var bl := _mesh_node("Blade%d" % k, _box(Vector3(4.5, 11, 0.4)), _mat(Color(0.3, 0.6, 0.95), 0.4), Transform3D(Basis(Vector3.FORWARD, TAU * k / 3.0), Vector3.ZERO).translated_local(Vector3(0, 6, 0)))
		blades.add_child(bl)
	head.add_child(blades)
	fan.add_child(head)
	_own(fan, g)

	# A toy blimp floating over the high crossing.
	var blimp := Node3D.new()
	blimp.name = "Blimp"
	blimp.position = P(10, 62, 150)
	var body := CapsuleMesh.new()
	body.radius = 9.0
	body.height = 44.0
	blimp.add_child(_mesh_node("Body", body, _mat(Color(0.95, 0.95, 0.98), 0.4), Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3.ZERO)))
	blimp.add_child(_mesh_node("Gondola", _box(Vector3(10, 3, 4)), _mat(Color(0.2, 0.3, 0.8)), Transform3D(Basis.IDENTITY, Vector3(0, -10, 0))))
	for k in 2:
		blimp.add_child(_mesh_node("Fin%d" % k, _box(Vector3(5, 0.5, 12)), _mat(Color(0.95, 0.3, 0.2)), Transform3D(Basis(Vector3.RIGHT, PI * 0.5 * k), Vector3(-20, 0, 0))))
	var bl_text := Label3D.new()
	bl_text.text = "OVERSCALE RC"
	bl_text.font_size = 220
	bl_text.outline_size = 20
	bl_text.pixel_size = 0.04
	bl_text.modulate = Color(0.95, 0.3, 0.2)
	bl_text.position = Vector3(0, 0, 9.3)
	blimp.add_child(bl_text)
	var bl_text2 := bl_text.duplicate() as Label3D
	bl_text2.position = Vector3(0, 0, -9.3)
	bl_text2.rotation_degrees.y = 180.0
	blimp.add_child(bl_text2)
	_own(blimp, g)

	# Kiddie pool beside the low wash.
	var kp := _xform_on(main_curve, _main_d(24, 20), -28.0, 0.0)
	var pool := Node3D.new()
	pool.name = "KiddiePool"
	pool.position = Vector3(kp.origin.x, -12.0, kp.origin.z)
	pool.add_child(_mesh_node("Wall", _cyl(16.0, 5.0), _mat(Color(0.25, 0.6, 1.0), 0.3)))
	var wmat := ShaderMaterial.new()
	wmat.shader = load("res://shaders/water.gdshader")
	var wq := PlaneMesh.new()
	wq.size = Vector2(30, 30)
	pool.add_child(_mesh_node("Water", _cyl(15.2, 0.2), wmat, Transform3D(Basis.IDENTITY, Vector3(0, 2.4, 0))))
	pool.get_child(0).position = Vector3(0, 2.5, 0)
	_own(pool, g)


func _backyard_edges(parent: Node) -> void:
	# A wooden fence and the house far away: the reminder that this whole
	# canyon is somebody's backyard.
	var g := _group("Backyard", parent)
	var wood := _mat(Color(0.62, 0.42, 0.26), 0.9)
	var half := 640.0
	var fence_h := 50.0
	# Vertical slats with a little gap, two rails behind (Oct 8, the concept's
	# garden fence), as two MultiMeshes.
	var slats: Array = []
	var rails: Array = []
	for side in 4:
		var along_x := side % 2 == 0
		var side_sign := -1.0 if side < 2 else 1.0
		var t := -half
		var k := 0
		while t < half:
			var hh := fence_h + (2.5 if k % 2 == 0 else 0.0)
			var pos := Vector3(t + 2.6, -12.0 + hh * 0.5, side_sign * half) if along_x else Vector3(side_sign * half, -12.0 + hh * 0.5, t + 2.6)
			var sz := Vector3(5.2, hh, 1.0) if along_x else Vector3(1.0, hh, 5.2)
			slats.append(Transform3D(Basis.from_scale(sz), pos))
			t += 6.2
			k += 1
		for ry in [10.0, 38.0]:
			var rp := Vector3(0, -12.0 + ry, side_sign * (half + 1.2)) if along_x else Vector3(side_sign * (half + 1.2), -12.0 + ry, 0)
			rails.append(Transform3D(Basis.from_scale(Vector3(half * 2.0, 2.4, 1.4) if along_x else Vector3(1.4, 2.4, half * 2.0)), rp))
	var mm: MultiMeshInstance3D = load("res://scripts/scatter_mesh.gd").make("FenceSlats", _box(Vector3.ONE), slats, [])
	mm.material_override = wood
	_own(mm, g)
	var mr: MultiMeshInstance3D = load("res://scripts/scatter_mesh.gd").make("FenceRails", _box(Vector3.ONE), rails, [])
	mr.material_override = _mat(Color(0.5, 0.33, 0.2), 0.9)
	_own(mr, g)
	var house := _mesh_node("House", _box(Vector3(600, 260, 60)), _mat(Color(0.86, 0.74, 0.6), 0.9), Transform3D(Basis.IDENTITY, Vector3(-60, 118, -half - 260)))
	_own(house, g)
	var roof := PrismMesh.new()
	roof.size = Vector3(640, 120, 90)
	_own(_mesh_node("HouseRoof", roof, _mat(Color(0.45, 0.22, 0.16), 0.8), Transform3D(Basis.IDENTITY, Vector3(-60, 308, -half - 260))), g)
	for k in 12:
		_own(_mesh_node("Siding", _box(Vector3(602, 1.2, 61)), _mat(Color(0.76, 0.64, 0.5), 0.9), Transform3D(Basis.IDENTITY, Vector3(-60, 0 + k * 20.0, -half - 260))), g)
	for k in 3:
		var win := _mesh_node("Window%d" % k, _box(Vector3(90, 80, 2)), _mat(Color(0.5, 0.7, 0.9), 0.1, 0.3), Transform3D(Basis.IDENTITY, Vector3(-260 + k * 200, 150, -half - 229)))
		_own(win, g)


func _car_camera_hud() -> void:
	var start := _xform_on(main_curve, _main_d(9, -12.0), 0.0, 0.5)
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
	cam.far = 2500.0
	_own(cam, _root)

	var hud := _instance("res://scenes/hud.tscn", _root, "HUD")
	hud.set("car", car)
	hud.set("show_controls", false)

	var race_hud := CanvasLayer.new()
	race_hud.name = "RaceHUD"
	race_hud.set_script(load("res://scripts/race_hud.gd"))
	_own(race_hud, _root)

	var amb := Node3D.new()
	amb.name = "Ambience"
	amb.set_script(load("res://scripts/track_ambience.gd"))
	_own(amb, _root)
	# Crowd murmur comes from the bleachers and both sides of the party zone.
	var bl := _xform_on(main_curve, _main_d(9, -20), 28.0, 3.0)
	var party := _xform_on(main_curve, _main_d(19, 20), 0.0, 3.0)
	for spot in [["Bleachers", bl.origin], ["PartyLeft", party.origin - party.basis.x * 28.0], ["PartyRight", party.origin + party.basis.x * 28.0]]:
		var m := Marker3D.new()
		m.name = spot[0]
		m.position = spot[1]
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
	# Snake holes in the low wash, and the giant snake on the last lap.
	rm.set("snake_fields", [[4, 5, 0.12, 3, 3]])
	rm.set("giant_snake_lap", 3)
	_own(rm, _root)


# ================================================================ the garden
# Rauel's concept (Oct 8, design/concepts/backyard_canyon.jpg): a sunny
# backyard. Lawn, landscaping-block walls, a big deck with a tree and string
# lights, cypress and round trees, bushes and flower beds along the track,
# solar garden lights, sunflowers by the fence, a patio umbrella and a
# cooler, a watering can, a kiddie pool with a rubber duck and a beach
# ball, the blue bucket tunnel, the plank ramp, hot air balloons.

const GROUND_Y := -12.0
var _blocked: Array = []          # [Vector2 centre, radius]: keep clear
var _pot_plants: Array = []       # [top centre, radius]: mesas/pots to plant
var _samples: Array = []          # [Vector2, half width] along both roads
var _grng := RandomNumberGenerator.new()


## A cheap sphere for things there are thousands of (flowers, bulbs).
func _lowsphere() -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = 1.0
	m.height = 2.0
	m.radial_segments = 8
	m.rings = 4
	return m


func _terracotta() -> StandardMaterial3D:
	return _mat(Color(0.74, 0.38, 0.22), 0.85)


func _road_samples() -> void:
	for pair in [[main_curve, 15.0], [high_curve, 13.0]]:
		var c: Curve3D = pair[0]
		var d := 0.0
		while d < c.get_baked_length():
			var p := c.sample_baked(d)
			_samples.append([Vector2(p.x, p.z), float(pair[1])])
			d += 4.0


## How far a spot on the lawn is from the nearest road edge (or obstacle).
func _clear(x: float, z: float) -> float:
	var best := 9999.0
	var q := Vector2(x, z)
	for s in _samples:
		best = minf(best, q.distance_to(s[0]) - float(s[1]))
	for b in _blocked:
		best = minf(best, q.distance_to(b[0]) - float(b[1]))
	return best


func _garden(parent: Node) -> void:
	var g := _group("Garden", parent)
	_grng.seed = 1808
	_road_samples()
	# Keep clear of the start area, the party decks, the pools, the toolbox.
	var line := _xform_on(main_curve, _main_d(9), 0.0, 0.0)
	_blocked.append([Vector2(line.origin.x, line.origin.z) + Vector2(line.basis.x.x, line.basis.x.z) * 34.0, 30.0])
	var party := _xform_on(main_curve, (_main_d(19, -20) + _main_d(20, 15)) * 0.5, 0.0, 0.0)
	for side in [-1.0, 1.0]:
		var pp: Vector3 = party.origin + party.basis.x * side * 30.0
		_blocked.append([Vector2(pp.x, pp.z), 62.0])
	_blocked.append([Vector2(party.origin.x, party.origin.z) + Vector2(party.basis.x.x, party.basis.x.z) * 52.0, 24.0])
	for spot in [[P(-60, 0, -470), 85.0], [P(75, 0, 45), 40.0], [P(-200, 0, 40), 50.0]]:
		_blocked.append([Vector2(spot[0].x, spot[0].z), spot[1]])
	var tb := _xform_on(main_curve, _main_d(22, 10), -42.0, 0.0)
	_blocked.append([Vector2(tb.origin.x, tb.origin.z), 26.0])
	var kp := _xform_on(main_curve, _main_d(24, 20), -28.0, 0.0)
	_blocked.append([Vector2(kp.origin.x, kp.origin.z), 22.0])
	_deck(g, line)
	_pool_toys(g, kp)
	_trees(g)
	_roadside(g)
	_solar_lights(g)
	_sunflowers(g)
	_balloons_sky(g)
	_plant_pots(g)


# ---- the deck, the big tree and string lights (top left in the concept)
func _deck(g0: Node, line: Transform3D) -> void:
	var g := _group("Deck", g0)
	var c: Vector3 = line.origin - line.basis.x * 95.0 + line.basis.z * 30.0
	c.y = GROUND_Y
	if _clear(c.x, c.z) < 40.0:
		c = line.origin - line.basis.x * 130.0
		c.y = GROUND_Y
	var b := line.basis
	var wood := _mat(Color(0.6, 0.38, 0.22), 0.8)
	var dark := _mat(Color(0.42, 0.26, 0.15), 0.85)
	var h := 32.0
	var size := Vector3(70, 3, 54)
	_blocked.append([Vector2(c.x, c.z), 52.0])
	var deck := _solid_box("DeckFloor", size, Transform3D(b, c + Vector3(0, h, 0)), wood, g)
	deck.set_meta("surface", "wood")
	for ix in [-1.0, 0.0, 1.0]:
		for iz in [-1.0, 1.0]:
			var p: Vector3 = c + b.x * ix * (size.x * 0.5 - 2.0) + b.z * iz * (size.z * 0.5 - 2.0)
			_solid_box("DeckPost", Vector3(2.6, h, 2.6), Transform3D(b, p + Vector3(0, h * 0.5, 0)), dark, g)
	# Railings round three sides, the string lights strung above them.
	var bulbs: Array = []
	for e in [[b.z, size.z * 0.5, b.x, size.x], [-b.z, size.z * 0.5, b.x, size.x], [b.x, size.x * 0.5, b.z, size.z]]:
		var n: Vector3 = e[0]
		var off: float = e[1]
		var along: Vector3 = e[2]
		var len_e: float = e[3]
		var base: Vector3 = c + n * off + Vector3(0, h + 1.5, 0)
		_own(_mesh_node("Rail", _box(Vector3.ONE), dark, Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP)).scaled(Vector3(len_e, 0.8, 0.8)), base + Vector3(0, 6.0, 0))), g)
		var k := 0
		while k <= int(len_e / 5.0):
			var pp: Vector3 = base - along * (len_e * 0.5) + along * k * 5.0
			_own(_mesh_node("Baluster", _box(Vector3(0.7, 6.5, 0.7)), wood, Transform3D(b, pp + Vector3(0, 3.0, 0))), g)
			k += 1
		for t in 24:
			var u := float(t) / 23.0
			var sag := sin(u * PI) * 3.0
			bulbs.append(Transform3D(Basis.from_scale(Vector3.ONE * 0.6), base - along * (len_e * 0.5) + along * u * len_e + Vector3(0, 16.0 - sag, 0)))
	var lamp := _mat(Color(1.0, 0.86, 0.55), 0.3, 0.0, 3.0)
	var mm: MultiMeshInstance3D = load("res://scripts/scatter_mesh.gd").make("StringLights", _lowsphere(), bulbs, [])
	mm.material_override = lamp
	mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(mm, g)
	# Light posts for the strings at the corners.
	for ix in [-1.0, 1.0]:
		for iz in [-1.0, 1.0]:
			var p: Vector3 = c + b.x * ix * (size.x * 0.5) + b.z * iz * (size.z * 0.5)
			_own(_mesh_node("LightPost", _box(Vector3(1.2, 17.0, 1.2)), dark, Transform3D(b, p + Vector3(0, h + 9.0, 0))), g)
	# The big tree beside the deck: a thick trunk and a wide round crown.
	var tp: Vector3 = c - b.x * (size.x * 0.5 + 18.0) - b.z * 10.0
	_solid_cyl("TreeTrunk", 8.0, 120.0, tp + Vector3(0, 60.0, 0), _mat(Color(0.4, 0.28, 0.18), 0.95), g, 6.0)
	var crown: Array = Kit.scatter("BigTree", [Kit.ROUND[0]], [Transform3D(Basis.from_scale(Vector3(1.3, 1.0, 1.3) * 210.0), tp - Vector3(0, 0, 0))], [Color(1, 1, 1)], _grng, true)
	for m in crown:
		_own(m, g)
	_blocked.append([Vector2(tp.x, tp.z), 30.0])
	# Under the deck's edge: a patio umbrella, a table, a red cooler.
	var u0: Vector3 = c + b.x * (size.x * 0.5 + 22.0) + b.z * 4.0
	_own(_mesh_node("UmbrellaPole", _cyl(0.5, 30.0), _mat(Color(0.9, 0.9, 0.9), 0.4, 0.5), Transform3D(Basis.IDENTITY, u0 + Vector3(0, 15.0, 0))), g)
	var canopy := Node3D.new()
	canopy.name = "UmbrellaCanopy"
	canopy.position = u0 + Vector3(0, 29.0, 0)
	canopy.add_child(_mesh_node("Cone", _cyl(14.0, 5.0, 0.6), _mat(Color(0.88, 0.16, 0.14), 0.7)))
	canopy.add_child(_mesh_node("Band", _cyl(10.2, 1.4, 8.4), _mat(Color(0.97, 0.95, 0.9), 0.7), Transform3D(Basis.IDENTITY, Vector3(0, 0.75, 0))))
	canopy.add_child(_mesh_node("Fringe", _cyl(14.1, 0.8, 14.1), _mat(Color(0.97, 0.95, 0.9), 0.7), Transform3D(Basis.IDENTITY, Vector3(0, -2.6, 0))))
	_own(canopy, g)
	_own(_mesh_node("Table", _cyl(8.0, 1.0), _mat(Color(0.96, 0.96, 0.96), 0.5), Transform3D(Basis.IDENTITY, u0 + Vector3(0, 9.0, 0))), g)
	_own(_mesh_node("TableLeg", _cyl(0.8, 9.0), _mat(Color(0.8, 0.8, 0.82), 0.4, 0.6), Transform3D(Basis.IDENTITY, u0 + Vector3(0, 4.5, 0))), g)
	var cool: Vector3 = u0 + b.z * 22.0
	_solid_box("Cooler", Vector3(18, 12, 11), Transform3D(b, cool + Vector3(0, 6.0, 0)), _mat(Color(0.85, 0.1, 0.12), 0.45), g)
	_own(_mesh_node("CoolerLid", _box(Vector3(18.6, 2.4, 11.6)), _mat(Color(0.97, 0.97, 0.97), 0.5), Transform3D(b, cool + Vector3(0, 13.0, 0))), g)
	_blocked.append([Vector2(u0.x, u0.z), 22.0])


# ---- the kiddie pool's rubber duck and a beach ball
func _pool_toys(g0: Node, kp: Transform3D) -> void:
	var g := _group("PoolToys", g0)
	var c := Vector3(kp.origin.x, GROUND_Y, kp.origin.z)
	var yellow := _mat(Color(1.0, 0.82, 0.1), 0.35)
	var duck := Node3D.new()
	duck.name = "RubberDuck"
	duck.position = c + Vector3(4.0, 5.2, -3.0)
	duck.rotation.y = 0.6
	duck.add_child(_mesh_node("Body", _sphere(3.6), yellow, Transform3D(Basis.from_scale(Vector3(1.0, 0.75, 1.25)), Vector3.ZERO)))
	duck.add_child(_mesh_node("Head", _sphere(2.2), yellow, Transform3D(Basis.IDENTITY, Vector3(0, 3.4, -2.6))))
	duck.add_child(_mesh_node("Beak", _sphere(1.1), _mat(Color(1.0, 0.45, 0.08), 0.4), Transform3D(Basis.from_scale(Vector3(1.0, 0.45, 1.3)), Vector3(0, 3.1, -4.6))))
	for sx in [-1.0, 1.0]:
		duck.add_child(_mesh_node("Eye", _sphere(0.35), _mat(Color(0.05, 0.05, 0.05), 0.3), Transform3D(Basis.IDENTITY, Vector3(sx * 0.95, 4.0, -4.3))))
	duck.add_child(_mesh_node("Tail", _sphere(1.2), yellow, Transform3D(Basis.from_scale(Vector3(0.8, 0.8, 1.2)), Vector3(0, 1.6, 4.4))))
	_own(duck, g)
	# The beach ball, on the grass beside the pool.
	var bp: Vector3 = c + kp.basis.z * 26.0 + Vector3(0, 6.0, 0)
	var ball := Node3D.new()
	ball.name = "BeachBall"
	ball.position = bp
	ball.add_child(_mesh_node("Ball", _sphere(6.0), _mat(Color(0.97, 0.97, 0.95), 0.35)))
	var cols := [Color(0.9, 0.12, 0.15), Color(1.0, 0.8, 0.1), Color(0.15, 0.4, 0.9)]
	for k in 3:
		var band := TorusMesh.new()
		band.inner_radius = 5.2
		band.outer_radius = 6.12
		band.rings = 32
		ball.add_child(_mesh_node("Band", band, _mat(cols[k], 0.35), Transform3D(Basis(Vector3.UP, TAU * k / 6.0) * Basis(Vector3.FORWARD, PI * 0.5).scaled(Vector3(1.0, 1.6, 1.0)), Vector3.ZERO)))
	_own(ball, g)
	var body := StaticBody3D.new()
	body.name = "BallBody"
	body.position = bp
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 5.8
	cs.shape = sh
	body.add_child(cs)
	_own(body, g)
	# A green watering can by the flower bed past the pool.
	var wc: Vector3 = c - kp.basis.z * 30.0 + kp.basis.x * 6.0
	var green := _mat(Color(0.2, 0.55, 0.32), 0.4, 0.3)
	_solid_cyl("WateringCan", 5.0, 9.0, wc + Vector3(0, 4.5, 0), green, g)
	var spout := _mesh_node("Spout", _cyl(0.6, 10.0, 0.9), green, Transform3D(Basis(Vector3.FORWARD, -0.9), wc + Vector3(7.0, 6.5, 0)))
	_own(spout, g)
	_own(_mesh_node("Rose", _cyl(1.4, 1.2), green, Transform3D(Basis(Vector3.FORWARD, -0.9), wc + Vector3(10.8, 9.6, 0))), g)
	var handle := TorusMesh.new()
	handle.inner_radius = 3.2
	handle.outer_radius = 4.0
	_own(_mesh_node("Handle", handle, green, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), wc + Vector3(-1.0, 10.0, 0))), g)


# ---- cypress, pines and round trees on the lawn
func _trees(g0: Node) -> void:
	var g := _group("Trees", g0)
	var pine_xf: Array = []
	var round_xf: Array = []
	var cols: Array = []
	var rcols: Array = []
	var tries := 0
	while (pine_xf.size() < 170 or round_xf.size() < 80) and tries < 9000:
		tries += 1
		var x := _grng.randf_range(-610, 610)
		var z := _grng.randf_range(-610, 610)
		var cl := _clear(x, z)
		if cl < 16.0:
			continue
		var v := _grng.randf_range(0.85, 1.08)
		if pine_xf.size() < 170 and (_grng.randf() < 0.68 or round_xf.size() >= 80):
			var h := _grng.randf_range(26.0, 58.0) * (1.0 if cl > 30.0 else 0.75)
			var w := _grng.randf_range(0.55, 0.8)
			pine_xf.append(Transform3D(Basis.from_scale(Vector3(w, 1.0, w) * h).rotated(Vector3.UP, _grng.randf() * TAU), Vector3(x, GROUND_Y, z)))
			cols.append(Color(v, v, v * 0.95))
		elif cl > 26.0:
			var h := _grng.randf_range(44.0, 80.0)
			round_xf.append(Transform3D(Basis.from_scale(Vector3.ONE * h).rotated(Vector3.UP, _grng.randf() * TAU), Vector3(x, GROUND_Y, z)))
			rcols.append(Color(v, v, v * 0.95))
	for m in Kit.scatter("Cypress", Kit.PINES.slice(0, 3), pine_xf, cols, _grng, true):
		_own(m, g)
	for m in Kit.scatter("RoundTree", Kit.ROUND, round_xf, rcols, _grng, true):
		_own(m, g)


# ---- bushes, flowers and stones along the track
func _roadside(g0: Node) -> void:
	var g := _group("Roadside", g0)
	var bush: Array = []
	var bc: Array = []
	var flowers: Array = []
	var fc: Array = []
	var stones: Array = []
	var petal := [Color(1.0, 0.45, 0.72), Color(1.0, 0.85, 0.2), Color(0.75, 0.45, 1.0), Color(1.0, 0.35, 0.3), Color(1.0, 1.0, 1.0)]
	var d := 0.0
	var total := main_curve.get_baked_length()
	while d < total:
		d += _grng.randf_range(6.0, 11.0)
		var f := _frame(main_curve, d)
		var p: Vector3 = f[0]
		var right: Vector3 = f[2]
		for side in [-1.0, 1.0]:
			var off := 15.0 + _grng.randf_range(5.0, 24.0)
			var q: Vector3 = p + right * side * off
			if _clear(q.x, q.z) < 3.0:
				continue
			var roll := _grng.randf()
			if roll < 0.55:
				var r := _grng.randf_range(4.0, 9.0)
				bush.append(Transform3D(Basis(Vector3.UP, _grng.randf() * TAU).scaled(Vector3(r, r * 0.85, r)), Vector3(q.x, GROUND_Y - 0.4, q.z)))
				var v := _grng.randf_range(0.82, 1.05)
				bc.append(Color(v, v, v * 0.9))
				# Some bushes are in flower.
				if _grng.randf() < 0.45:
					var pc: Color = petal[_grng.randi() % petal.size()]
					for k in 7:
						var a := _grng.randf() * TAU
						var rr := sqrt(_grng.randf()) * r * 0.42
						flowers.append(Transform3D(Basis.from_scale(Vector3.ONE * _grng.randf_range(0.7, 1.2)), Vector3(q.x + cos(a) * rr, GROUND_Y + r * _grng.randf_range(0.62, 0.78), q.z + sin(a) * rr)))
						fc.append(pc)
			elif roll < 0.7:
				var r := _grng.randf_range(2.5, 6.0)
				stones.append(Transform3D(Basis(Vector3.UP, _grng.randf() * TAU).scaled(Vector3.ONE * r), Vector3(q.x, GROUND_Y - 0.3 * r, q.z)))
			else:
				# A little flower bed: low leaves, flowers on top.
				for k in 3:
					var lr := _grng.randf_range(2.6, 4.2)
					var la := _grng.randf() * TAU
					bush.append(Transform3D(Basis(Vector3.UP, _grng.randf() * TAU).scaled(Vector3(lr, lr * 0.5, lr)), Vector3(q.x + cos(la) * 2.5, GROUND_Y - 0.3, q.z + sin(la) * 2.5)))
					bc.append(Color(0.95, 1.0, 0.9))
				var pc: Color = petal[_grng.randi() % petal.size()]
				for k in 14:
					var a := _grng.randf() * TAU
					var rr := sqrt(_grng.randf()) * 5.0
					flowers.append(Transform3D(Basis.from_scale(Vector3.ONE * _grng.randf_range(0.8, 1.3)), Vector3(q.x + cos(a) * rr, GROUND_Y + _grng.randf_range(1.0, 2.2), q.z + sin(a) * rr)))
					fc.append(pc)
	for m in Kit.scatter("Bush", Kit.BUSHES, bush, bc, _grng):
		_own(m, g)
	for m in Kit.scatter("Stone", Kit.ROCKS, stones, [], _grng):
		_own(m, g)
	var fm := StandardMaterial3D.new()
	fm.vertex_color_use_as_albedo = true
	fm.vertex_color_is_srgb = true
	fm.roughness = 0.6
	var mm: MultiMeshInstance3D = load("res://scripts/scatter_mesh.gd").make("Flowers", _lowsphere(), flowers, fc)
	mm.material_override = fm
	mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(mm, g)


# ---- solar garden lights along both sides of the main road
func _solar_lights(g0: Node) -> void:
	var g := _group("SolarLights", g0)
	var posts: Array = []
	var heads: Array = []
	var lens: Array = []
	var d := 8.0
	var total := main_curve.get_baked_length()
	while d < total:
		var f := _frame(main_curve, d)
		var p: Vector3 = f[0]
		var right: Vector3 = f[2]
		var hw := 16.5
		for side in [-1.0, 1.0]:
			var q: Vector3 = p + right * side * hw
			posts.append(Transform3D(Basis.IDENTITY, q + Vector3(0, 1.6, 0)))
			heads.append(Transform3D(Basis.IDENTITY, q + Vector3(0, 3.6, 0)))
			lens.append(Transform3D(Basis.IDENTITY, q + Vector3(0, 3.0, 0)))
		d += 34.0
	var black := _mat(Color(0.08, 0.08, 0.09), 0.5, 0.4)
	var lit := _mat(Color(1.0, 0.9, 0.62), 0.3, 0.0, 2.5)
	for spec in [["SolarPosts", _cyl(0.22, 3.2), black, posts], ["SolarHeads", _cyl(0.55, 0.5, 0.75), black, heads], ["SolarLens", _cyl(0.5, 0.8), lit, lens]]:
		var mm: MultiMeshInstance3D = load("res://scripts/scatter_mesh.gd").make(spec[0], spec[1], spec[3], [])
		mm.material_override = spec[2]
		mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_own(mm, g)


# ---- sunflowers along the fence
func _sunflowers(g0: Node) -> void:
	var g := _group("Sunflowers", g0)
	var stems: Array = []
	var heads: Array = []
	var middles: Array = []
	var half := 640.0 - 8.0
	for side in 4:
		var t := -half + 10.0
		while t < half - 10.0:
			t += _grng.randf_range(10.0, 22.0)
			var x := t if side % 2 == 0 else (half if side == 1 else -half)
			var z := (half if side == 0 else -half) if side % 2 == 0 else t
			if _clear(x, z) < 8.0:
				continue
			var h := _grng.randf_range(24.0, 38.0)
			stems.append(Transform3D(Basis.from_scale(Vector3(1, h, 1)), Vector3(x, GROUND_Y + h * 0.5, z)))
			var face := Vector3(-x, 0, -z).normalized()
			var hb := Basis.looking_at(face, Vector3.UP) * Basis(Vector3.RIGHT, PI * 0.5)
			heads.append(Transform3D(hb.scaled(Vector3(4.2, 0.6, 4.2)), Vector3(x, GROUND_Y + h, z)))
			middles.append(Transform3D(hb.scaled(Vector3(2.0, 0.8, 2.0)), Vector3(x, GROUND_Y + h, z) + face * 0.3))
	for spec in [["SunStems", _cyl(0.5, 1.0), _mat(Color(0.3, 0.55, 0.18), 0.8), stems], ["SunHeads", _cyl(1.0, 1.0), _mat(Color(1.0, 0.78, 0.08), 0.6), heads], ["SunMiddles", _cyl(1.0, 1.0), _mat(Color(0.35, 0.2, 0.08), 0.9), middles]]:
		var mm: MultiMeshInstance3D = load("res://scripts/scatter_mesh.gd").make(spec[0], spec[1], spec[3], [])
		mm.material_override = spec[2]
		_own(mm, g)


# ---- hot air balloons over the fence
func _balloons_sky(g0: Node) -> void:
	var g := _group("HotAirBalloons", g0)
	var specs := [[Vector3(260, 230, -420), 34.0, [Color(0.95, 0.75, 0.1), Color(0.9, 0.2, 0.2), Color(0.2, 0.45, 0.9)]],
		[Vector3(430, 280, -160), 24.0, [Color(0.95, 0.4, 0.6), Color(1.0, 0.9, 0.85), Color(0.4, 0.7, 0.95)]],
		[Vector3(520, 200, -540), 18.0, [Color(1.0, 0.6, 0.2), Color(0.95, 0.95, 0.9), Color(0.9, 0.3, 0.2)]],
		[Vector3(-420, 260, -560), 26.0, [Color(0.3, 0.75, 0.4), Color(1.0, 0.85, 0.2), Color(0.9, 0.3, 0.3)]]]
	for sp in specs:
		var c: Vector3 = sp[0]
		var r: float = sp[1]
		var cols: Array = sp[2]
		var b := Node3D.new()
		b.name = "Balloon"
		b.position = c
		# The envelope in bands, a basket under it on its ropes.
		b.add_child(_mesh_node("Envelope", _sphere(r), _mat(cols[0], 0.55), Transform3D(Basis.from_scale(Vector3(1.0, 1.12, 1.0)), Vector3.ZERO)))
		for k in 2:
			b.add_child(_mesh_node("Band", _cyl(r * (0.97 - k * 0.16), r * 0.32, r * (0.9 - k * 0.2)), _mat(cols[1 + k], 0.55), Transform3D(Basis.IDENTITY, Vector3(0, -r * (0.18 + k * 0.42), 0))))
		b.add_child(_mesh_node("Skirt", _cyl(r * 0.35, r * 0.4, r * 0.22), _mat(cols[2], 0.6), Transform3D(Basis.IDENTITY, Vector3(0, -r * 1.12, 0))))
		b.add_child(_mesh_node("Basket", _box(Vector3(r * 0.32, r * 0.24, r * 0.32)), _mat(Color(0.55, 0.36, 0.2), 0.9), Transform3D(Basis.IDENTITY, Vector3(0, -r * 1.75, 0))))
		_own(b, g)


# ---- plants on top of the stone columns and the pots
func _plant_pots(g0: Node) -> void:
	var g := _group("PotPlants", g0)
	var xf: Array = []
	var cols: Array = []
	var fl: Array = []
	var fc: Array = []
	var petal := [Color(1.0, 0.45, 0.72), Color(1.0, 0.85, 0.2), Color(0.75, 0.45, 1.0), Color(1.0, 0.35, 0.3)]
	for pp in _pot_plants:
		var top: Vector3 = pp[0]
		var r: float = pp[1]
		for k in 4:
			var a := TAU * k / 4.0 + _grng.randf() * 0.5
			var rr := r * 0.45 * (0.0 if k == 0 else 1.0)
			var s := r * _grng.randf_range(0.65, 0.95)
			xf.append(Transform3D(Basis(Vector3.UP, _grng.randf() * TAU).scaled(Vector3(s, s * 0.8, s)), top + Vector3(cos(a) * rr, -0.3, sin(a) * rr)))
			cols.append(Color(1, 1, 1))
		var pc: Color = petal[_grng.randi() % petal.size()]
		for k in 16:
			var a := _grng.randf() * TAU
			var rr := sqrt(_grng.randf()) * r * 0.8
			fl.append(Transform3D(Basis.from_scale(Vector3.ONE * _grng.randf_range(1.0, 1.6)), top + Vector3(cos(a) * rr, r * _grng.randf_range(0.45, 0.7), sin(a) * rr)))
			fc.append(pc)
	for m in Kit.scatter("PotBush", Kit.BUSHES, xf, cols, _grng):
		_own(m, g)
	var fm := StandardMaterial3D.new()
	fm.vertex_color_use_as_albedo = true
	fm.vertex_color_is_srgb = true
	fm.roughness = 0.6
	var mm: MultiMeshInstance3D = load("res://scripts/scatter_mesh.gd").make("PotFlowers", _lowsphere(), fl, fc)
	mm.material_override = fm
	mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(mm, g)
