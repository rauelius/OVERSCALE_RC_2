extends SceneTree
## Build-time helper: generates scenes/tracks/hubbard_park.tscn.
##
## Track 3 — "Hubbard Park" (Meriden, CT), from Rauel's design doc
## (design/hubbard-park-track-design.md): one big journey per lap.
##   park entrance (start) past Moar's Ice Cream → the pizza corner at Tony's
##   Luna → the daffodil straight through the festival (broadcast booth,
##   football practice) → cracked asphalt → dirt: the boulder climb up the
##   mountain in switchbacks, across three rope bridges (shaking, breaking,
##   and from lap 2 collapsing) → volcano country: steam vents, lava bombs →
##   the summit plaza → up the spiral ramp INSIDE Castle Craig → fired out
##   of the tower across the lake → the island: tight trail, snakes →
##   the return launcher → land back above the park → downhill sprint home.
## The main road starts at the mainland landing and ends at the island's
## return launcher (that jump is the wrap, like the other tracks). The
## summit jump is a gap in the road the AI follows through the air.
##
## Concept pass (M7c, Oct 9; design/concepts/hubbard_park.jpg): a sunny
## afternoon (HDRI sky, warm sun), the mountain road asphalt (was dirt and
## gravel), pines and round trees from the nature kit, granite outcrops on
## the slopes, stone pillars along the mountain barriers, Castle Craig in
## dressed stone with arched windows and a pennant, posts at the bridges,
## docks and rowboats on the lake. (`_concept()`, tools/concept_parts.gd.)
##
## Run:  godot --headless --path . --script res://tools/build_park.gd

const OUT := "res://scenes/tracks/hubbard_park.tscn"
const Kit := preload("res://tools/kit_util.gd")
const CP := preload("res://tools/concept_parts.gd")
const GRID_X0 := -440.0
const GRID_Z0 := -640.0
const GRID_X1 := 480.0
const GRID_Z1 := 500.0
const CELL := 5.0
const LAKE_C := Vector2(245, -170)
const LAKE_R := 175.0
const ISLAND_C := Vector2(252, -168)
const ISLAND_R := 62.0
const TOWER := Vector3(-75, 92, -440)
const TOWER_R := 26.0     # big enough to drive a spiral inside at speed
const HELIX_R := 16.0
const VOLCANO := Vector3(-165, 0, -470)

var _root: Node3D
var main_curve: Curve3D
var main_path: Path3D
var R: Array = []          # route control points: {p, w, style, gap, fill, bar, name}
var dense: Array = []      # {p, w, style, gap, fill, bar, d}
var named := {}            # name -> distance along the dense polyline
var road_len := 0.0
var len_poly := 0.0
var heights := PackedFloat32Array()
var nx := 0
var nz := 0
var launch1: Vector3
var tower_exit: Vector3
var launch1_target: Vector3
var launch2: Vector3
var launch2_target: Vector3
var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.seed = 2026
	_root = Node3D.new()
	_root.name = "HubbardPark"
	_build()
	print("painted signs: %d" % SignArt.swap_all(_root, ["HUBBARD PARK"]))   # (Nov 26)
	SignBoards.fit(_root)   # (Nov 26: each sign fills its board)
	SignOverrides.apply(_root, str(OUT).get_file())   # (Nov 27: single-sign fixes from Rauel's playtest)
	var packed := PackedScene.new()
	assert(packed.pack(_root) == OK)
	print("saved hubbard_park.tscn: ", ResourceSaver.save(packed, OUT))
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

func _mat(color: Color, rough := 0.8, metal := 0.0, emit := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.metallic = metal
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emit
	return m

func _mi(node_name: String, mesh: Mesh, mat: Material, xform := Transform3D.IDENTITY) -> MeshInstance3D:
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

func _cyl(radius: float, height: float, top := -1.0, segs := 16) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = radius if top < 0.0 else top
	c.bottom_radius = radius
	c.height = height
	c.radial_segments = segs
	return c

func _sphere(radius: float, segs := 12) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = segs
	s.rings = segs / 2
	return s

func _solid_box(node_name: String, size: Vector3, xform: Transform3D, mat: Material, parent: Node) -> StaticBody3D:
	var sb := StaticBody3D.new()
	sb.name = node_name
	sb.transform = xform
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	cs.shape = shape
	sb.add_child(cs)
	sb.add_child(_mi("Mesh", _box(size), mat))
	_own(sb, parent)
	return sb

func _label(text: String, pos: Vector3, facing: Vector3, size := 120, color := Color.WHITE, parent: Node = null) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.outline_size = 18
	l.pixel_size = 0.02
	l.modulate = color
	# (Oct 31: not readable backwards from behind the sign.)
	l.double_sided = false
	l.transform = Transform3D(Basis.looking_at(-facing, Vector3.UP), pos)
	_own(l, parent if parent else _root)
	return l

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

## Distance along the built road of a named route point.
func _nd(point_name: String, extra := 0.0) -> float:
	return float(named[point_name]) * road_len / len_poly + extra

func _width_at(d: float) -> float:
	return float(main_path.call("width_at", d))


# ---------------------------------------------------------------- route
# Styles: 0 asphalt, 6 cracked asphalt, 4 dirt, 7 gravel, 8 castle stone,
# 9 grass trail, 1 planks.
func _pt(x: float, y: float, z: float, w: float, style: int, point_name := "", gap := 0, fill := 1) -> void:
	R.append({"p": Vector3(x, y, z), "w": w, "style": style, "gap": gap, "fill": fill, "name": point_name})


func _route() -> void:
	# --- Sector 7 (the road starts here): landing above the park, then the
	# downhill sprint home.
	_pt(150, 16, 18, 30, 0, "land2")
	_pt(140, 14.5, 48, 28, 0)
	_pt(122, 11, 95, 26, 0)
	_pt(114, 7, 148, 26, 0, "sprint_bend")
	_pt(130, 3.5, 208, 26, 0)
	_pt(126, 1.2, 262, 26, 0)
	_pt(102, 0.2, 318, 28, 0)
	_pt(62, 0, 358, 30, 0)
	# --- Sector 1: park entrance. Start line, Moar's Ice Cream, pizza corner.
	_pt(20, 0, 376, 30, 0, "start")
	_pt(-30, 0, 378, 28, 0, "les")
	_pt(-90, 0, 378, 28, 0)
	_pt(-140, 0, 371, 26, 0, "pizza_in")
	_pt(-172, 0, 349, 24, 0, "pizza")
	_pt(-182, 1, 310, 24, 0)
	# --- Sector 2: daffodil straight through the festival (left-right-left).
	_pt(-170, 3, 265, 22, 0, "daffodil")
	_pt(-186, 5, 220, 22, 0, "festival")
	_pt(-166, 7, 176, 22, 0, "broadcast")
	_pt(-178, 9, 132, 22, 6, "cracked")
	_pt(-165, 11, 92, 22, 6)
	_pt(-150, 14, 56, 20, 6)
	_pt(-128, 18, 25, 20, 0, "dirt")
	# --- Sector 3: the boulder climb. Switchbacks up the mountain.
	_pt(-98, 23, -4, 18, 0, "climb1")
	_pt(-62, 29, -30, 18, 0)
	_pt(-34, 33, -56, 18, 0, "hp1_in")
	_pt(-30, 35, -82, 17, 0, "hp1")      # hairpin (left)
	_pt(-48, 37, -100, 17, 0)
	_pt(-85, 41, -106, 17, 0, "climb2")
	_pt(-126, 45, -110, 17, 0)
	_pt(-160, 48, -128, 17, 0, "hp2")    # hairpin (right)
	_pt(-158, 50, -156, 16, 0)
	_pt(-128, 52, -168, 16, 0, "bridge1_a", 1, 0)   # bridge 1: the shaking bridge
	_pt(-82, 53, -172, 16, 0, "bridge1_b")
	_pt(-46, 56, -186, 16, 0, "s_turn")
	_pt(-28, 60, -214, 16, 0)
	_pt(-48, 64, -240, 16, 0)
	_pt(-90, 67, -251, 16, 0, "climb3")
	_pt(-130, 70, -262, 16, 0, "hp3")    # hairpin
	_pt(-145, 73, -292, 16, 0)
	_pt(-118, 75.5, -306, 16, 0, "bridge2_a", 1, 0)  # bridge 2: the breaking bridge
	_pt(-74, 77, -313, 16, 0, "bridge2_b")
	_pt(-44, 80, -324, 16, 0, "vents")
	_pt(-20, 82.5, -338, 15, 0, "bridge3_a", 1, 0)   # bridge 3: the disaster bridge
	_pt(24, 84.5, -356, 15, 0, "bridge3_b")
	# --- Sector 4: summit approach and plaza, round to the tower door.
	_pt(44, 87, -382, 18, 0, "summit_in")
	_pt(36, 90, -412, 24, 8, "plaza")
	_pt(10, 92, -430, 28, 8)
	_pt(-24, 92, -426, 18, 8)
	_pt(-50, 92, -424, 11, 8, "door")
	# --- Castle Craig: the spiral ramp inside the tower (added below), then
	# out of the top onto the launcher.


func _helix_and_launch() -> void:
	# Spiral up inside the tower, counter-clockwise seen from above (angle
	# increasing), from the south side to the exit facing the lake.
	var a0 := deg_to_rad(90.0)
	var a1 := deg_to_rad(90.0 + 360.0 + 224.0)
	var y0 := 92.0
	var y1 := 108.0
	var steps := 48
	# Lead-in from the door to the foot of the spiral, spaced down to the
	# helix's own spacing (Rauel, Oct 11: "a bump at the entry to the tower
	# that sends the player up and off the track"). With the door 28 m from
	# the first helix point and helix points 3.4 m apart, the spline kinked
	# there and folded the road's inner edge into a steep ridge (floor normal
	# 0.53, 0.84, 0.11) that threw cars 3-4 m up.
	for lx in [-58.0, -64.0, -68.5, -71.9]:
		_pt(lx, y0, TOWER.z + HELIX_R, 10.5, 8, "", 0, 1)
	_pt(TOWER.x + HELIX_R * cos(a0), y0, TOWER.z + HELIX_R * sin(a0), 10, 8, "", 0, 0)
	for i in range(1, steps + 1):
		var k := float(i) / steps
		var a := lerpf(a0, a1, k)
		var p := Vector3(TOWER.x + HELIX_R * cos(a), lerpf(y0, y1, k), TOWER.z + HELIX_R * sin(a))
		_pt(p.x, p.y, p.z, 10, 8, "helix_top" if i == steps else ("helix" if i == 1 else ""), 0, 0)
	# Out through the wall onto a short stone ledge: the launcher.
	var a := a1
	var dir := Vector3(-sin(a), 0, cos(a))
	var top := Vector3(TOWER.x + HELIX_R * cos(a), y1, TOWER.z + HELIX_R * sin(a))
	_pt(top.x + dir.x * 12.0, y1, top.z + dir.z * 12.0, 10, 8, "ledge", 0, 0)
	tower_exit = top + dir * sqrt(TOWER_R * TOWER_R - HELIX_R * HELIX_R)
	launch1 = top + dir * 29.0
	_pt(launch1.x, y1, launch1.z, 11, 8, "launch1", 1, 0)
	# The flight to the island (no road; the AI follows the arc).
	launch1_target = Vector3(212, 5.2, -206)
	var t := 4.5
	var g := Vector3.DOWN * 30.0
	var start := launch1 + Vector3.UP * 0.6
	var v := (launch1_target - start - 0.5 * g * t * t) / t
	for i in range(1, 12):
		var tt := t * float(i) / 12.0
		var q := start + v * tt + 0.5 * g * tt * tt
		_pt(q.x, q.y, q.z, 10, 9, "", 1, 0)
	# --- Sector 5: the island. Tight grass trail.
	_pt(212, 4.6, -206, 20, 9, "island_land")
	_pt(230, 4.4, -192, 16, 9)
	_pt(246, 4.6, -184, 12, 9, "isl_left")      # sharp left
	_pt(252, 5, -204, 12, 9)
	_pt(262, 5.2, -222, 12, 9, "isl_hairpin")   # right hairpin
	_pt(280, 5.2, -220, 12, 9)
	_pt(286, 5, -198, 10, 9, "isl_trees")       # narrow tree gap
	_pt(283, 4.8, -162, 12, 9)
	_pt(266, 4.6, -134, 12, 9, "isl_sweep")     # sweeping left
	_pt(244, 4.4, -122, 12, 9, "isl_chicane")   # rocky chicane
	_pt(230, 4.4, -128, 12, 9)
	_pt(219, 4.6, -118, 14, 9)
	launch2 = Vector3(210, 5.0, -104)
	_pt(launch2.x, launch2.y, launch2.z, 14, 9, "launch2")
	launch2_target = R[0].p + Vector3.UP * 0.6


## Smooth the route (Catmull-Rom) and resample every few units.
func _make_dense() -> void:
	_route()
	_helix_and_launch()
	var fine: Array = []   # [Vector3, ctrl index, t]
	for i in R.size() - 1:
		var p0: Vector3 = R[maxi(i - 1, 0)].p
		var p1: Vector3 = R[i].p
		var p2: Vector3 = R[i + 1].p
		var p3: Vector3 = R[mini(i + 2, R.size() - 1)].p
		var n := maxi(int(p1.distance_to(p2) / 1.0), 2)
		for k in n:
			var t := float(k) / n
			var t2 := t * t
			var t3 := t2 * t
			var p := 0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3)
			fine.append([p, i, t])
	fine.append([R[R.size() - 1].p, R.size() - 1, 0.0])
	var fd: Array[float] = []
	var dist := 0.0
	for i in fine.size():
		if i > 0:
			dist += (fine[i][0] as Vector3).distance_to(fine[i - 1][0])
		fd.append(dist)
		var c: Dictionary = R[int(fine[i][1])]
		if fine[i][2] == 0.0 and c.name != "":
			named[c.name] = dist
	len_poly = dist
	dense.clear()
	var j := 0
	var d := 0.0
	while d <= dist + 0.01:
		while j < fine.size() - 2 and fd[j + 1] < d:
			j += 1
		var span := maxf(fd[j + 1] - fd[j], 0.0001)
		var t := clampf((d - fd[j]) / span, 0.0, 1.0)
		var p: Vector3 = (fine[j][0] as Vector3).lerp(fine[j + 1][0], t)
		var ci := int(fine[j][1])
		var c: Dictionary = R[ci]
		var cn: Dictionary = R[mini(ci + 1, R.size() - 1)]
		var tt := float(fine[j][2]) + t / maxf(float(int(R[ci].p.distance_to(cn.p) / 1.0)), 1.0)
		dense.append({"p": p, "w": lerpf(c.w, cn.w, clampf(tt, 0.0, 1.0)), "style": c.style, "gap": c.gap, "fill": c.fill, "d": d})
		d += 3.0
	var last: Dictionary = R[R.size() - 1]
	dense.append({"p": last.p, "w": last.w, "style": last.style, "gap": 0, "fill": last.fill, "d": dist})


# ---------------------------------------------------------------- build
func _build() -> void:
	var t0 := Time.get_ticks_msec()
	_make_dense()
	print("  _make_dense: %.1fs" % ((Time.get_ticks_msec() - t0) / 1000.0))
	_environment()
	print("  _environment: %.1fs" % ((Time.get_ticks_msec() - t0) / 1000.0))
	_roads()
	print("  _roads: %.1fs" % ((Time.get_ticks_msec() - t0) / 1000.0))
	_terrain()
	print("  _terrain: %.1fs" % ((Time.get_ticks_msec() - t0) / 1000.0))
	_water()
	print("  _water: %.1fs" % ((Time.get_ticks_msec() - t0) / 1000.0))
	_tower()
	print("  _tower: %.1fs" % ((Time.get_ticks_msec() - t0) / 1000.0))
	_bridges()
	print("  _bridges: %.1fs" % ((Time.get_ticks_msec() - t0) / 1000.0))
	_launchers()
	print("  _launchers: %.1fs" % ((Time.get_ticks_msec() - t0) / 1000.0))
	_race_objects()
	print("  _race_objects: %.1fs" % ((Time.get_ticks_msec() - t0) / 1000.0))
	_hazards()
	print("  _hazards: %.1fs" % ((Time.get_ticks_msec() - t0) / 1000.0))
	_park_landmarks()
	print("  _park_landmarks: %.1fs" % ((Time.get_ticks_msec() - t0) / 1000.0))
	_festival()
	print("  _festival: %.1fs" % ((Time.get_ticks_msec() - t0) / 1000.0))
	_island_dressing()
	print("  _island_dressing: %.1fs" % ((Time.get_ticks_msec() - t0) / 1000.0))
	_trees_and_flowers()
	print("  _trees_and_flowers: %.1fs" % ((Time.get_ticks_msec() - t0) / 1000.0))
	_concept()
	print("  _concept: %.1fs" % ((Time.get_ticks_msec() - t0) / 1000.0))
	_car_camera_hud()
	print("  _car_camera_hud: %.1fs" % ((Time.get_ticks_msec() - t0) / 1000.0))
	_report()
	print("  _report: %.1fs" % ((Time.get_ticks_msec() - t0) / 1000.0))


## The new look (Oct 9, from Rauel's concept): the table_mountain_2 sky
## turned so its sun is ours, a warm afternoon sun, soft shadows, contact
## shadows, warm haze, AgX and a warm grade (as Backyard Canyon).
const SKY_FILE := "res://assets/skies/table_mountain_2_puresky.exr"
const SKY_U := 0.638
const SUN_EL := 32.0
const SUN_YAW := 150.0

func _environment() -> void:
	var pano := ShaderMaterial.new()
	pano.shader = load("res://shaders/sky_clip.gdshader")
	pano.set_shader_parameter("source_panorama", load(SKY_FILE))
	pano.set_shader_parameter("exposure", 1.2)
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
	env.fog_light_color = Color(0.85, 0.82, 0.78)
	env.fog_density = 0.0009
	env.fog_aerial_perspective = 0.85
	env.fog_sky_affect = 0.1
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_strength = 1.0
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.25
	env.adjustment_contrast = 1.08
	var grade := Gradient.new()
	grade.set_color(0, Color(0, 0, 0))
	grade.set_color(1, Color(1, 1, 1))
	grade.add_point(0.62, Color(0.648, 0.628, 0.604))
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
	sun.light_color = Color(1.0, 0.88, 0.72)
	sun.light_energy = 1.9
	sun.rotation_degrees = Vector3(-SUN_EL, SUN_YAW, 0)
	sun.shadow_enabled = true
	sun.light_angular_distance = 1.2
	sun.shadow_blur = 1.5
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 300.0
	sun.directional_shadow_blend_splits = true
	_own(sun, _root)


func _roads() -> void:
	var roads := _group("Roads")
	var pts := []
	var widths := PackedFloat32Array()
	var bars := PackedInt32Array()
	var fills := PackedInt32Array()
	var gaps := PackedInt32Array()
	var styles := PackedInt32Array()
	for s in dense:
		pts.append(s.p)
		widths.append(s.w)
		bars.append(3)
		fills.append(s.fill)
		gaps.append(s.gap)
		styles.append(s.style)
	main_curve = _curve(pts)
	var road := Path3D.new()
	road.name = "MainRoad"
	road.set_script(load("res://scripts/road_path.gd"))
	road.curve = main_curve
	road.set("point_widths", widths)
	road.set("point_barriers", bars)
	road.set("point_fill", fills)
	road.set("point_gap", gaps)
	road.set("point_styles", styles)
	road.set("fill_bottom_y", -3.0)
	road.set("thickness", 1.0)
	road.set("step", 1.5)
	_own(road, roads)
	main_path = road
	road_len = main_curve.get_baked_length()


# ---------------------------------------------------------------- terrain
## Road samples bucketed on a coarse grid for fast "nearest road" lookups.
var _buckets := {}
const BUCKET := 30.0

func _bucket_roads() -> void:
	for s in dense:
		if s.gap == 1 and s.fill == 0 and not _is_bridge(s.d):
			continue   # flying: no ground under it
		var p: Vector3 = s.p
		var key := Vector2i(floori(p.x / BUCKET), floori(p.z / BUCKET))
		if not _buckets.has(key):
			_buckets[key] = []
		_buckets[key].append(s)

func _is_bridge(d: float) -> bool:
	for b in [["bridge1_a", "bridge1_b"], ["bridge2_a", "bridge2_b"], ["bridge3_a", "bridge3_b"]]:
		if d >= named[b[0]] and d <= named[b[1]]:
			return true
	return false

func _in_tower_area(x: float, z: float) -> bool:
	return Vector2(x - TOWER.x, z - TOWER.z).length() < TOWER_R + 8.0

## Mountain shape far from the roads.
func _mountain(x: float, z: float) -> float:
	var dx := (x + 70.0) / 170.0
	var dz := (z + 330.0) / 230.0
	var h := 100.0 * exp(-(dx * dx + dz * dz) * 1.1)
	h += 22.0 * exp(-(pow((x - VOLCANO.x) / 60.0, 2.0) + pow((z - VOLCANO.z) / 60.0, 2.0)))
	return h

func _noise(x: float, z: float) -> float:
	return sin(x * 0.043 + z * 0.021) * sin(z * 0.037 - x * 0.013) + 0.5 * sin(x * 0.11 + 1.7) * sin(z * 0.09 + 0.3)

func _terrain_h(x: float, z: float) -> float:
	# Nearest road samples nearby (inverse-distance weighted heights).
	var bx := floori(x / BUCKET)
	var bz := floori(z / BUCKET)
	var wsum := 0.0
	var hsum := 0.0
	var dmin := 9999.0
	var nearest: Dictionary = {}
	for ix in range(bx - 3, bx + 4):
		for iz in range(bz - 3, bz + 4):
			var key := Vector2i(ix, iz)
			if not _buckets.has(key):
				continue
			for s in _buckets[key]:
				var p: Vector3 = s.p
				var dd := Vector2(p.x - x, p.z - z).length()
				if dd < dmin:
					dmin = dd
					nearest = s
				if dd < 95.0:
					var w := 1.0 / (dd * dd + 40.0)
					wsum += w
					hsum += w * p.y
	var base := _mountain(x, z)
	if z > 150.0 and x < 220.0:
		base = 0.0 + 0.6 * _noise(x, z)   # the flat park
	var h := base
	if wsum > 0.0:
		var road_h := hsum / wsum
		var far := smoothstep(25.0, 95.0, dmin)
		h = lerpf(road_h, maxf(base, road_h * 0.6), far)
		h += _noise(x, z) * 3.0 * smoothstep(12.0, 50.0, dmin) * clampf(road_h / 30.0, 0.0, 1.0)
	# Keep the ground just under the road, with a shoulder.
	if not nearest.is_empty():
		var hw := float(nearest.w) * 0.5
		var ry: float = (nearest.p as Vector3).y
		if _is_bridge(float(nearest.d)):
			if dmin < hw + 14.0:
				h = minf(h, ry - 14.0 + dmin * 0.4)   # the gully under a bridge
		elif dmin < hw + 2.0:
			h = minf(h, ry - 0.35)
		else:
			# A shoulder that's wider where the ground is far above or below
			# the road, so cuttings and embankments slope instead of cliffs.
			var blend := 7.0 + absf(h - ry) * 0.9
			if dmin < hw + 2.0 + blend:
				h = lerpf(ry - 0.35, h, smoothstep(0.0, 1.0, (dmin - hw - 2.0) / blend))
	# The summit plaza around the tower is flat.
	var td := Vector2(x - TOWER.x, z - TOWER.z).length()
	if td < TOWER_R + 30.0:
		h = lerpf(TOWER.y - 0.3, h, smoothstep(TOWER_R + 16.0, TOWER_R + 30.0, td))
	# Fade to flat at the edges of the map, down onto the horizon plain.
	var edge := minf(minf(x - GRID_X0, GRID_X1 - x), minf(z - GRID_Z0, GRID_Z1 - z))
	h = lerpf(-0.3, h, smoothstep(5.0, 70.0, edge))
	# The lake, with the island in it.
	var ld := Vector2(x, z).distance_to(LAKE_C)
	var idd := Vector2(x, z).distance_to(ISLAND_C)
	if ld < LAKE_R:
		var shore := smoothstep(LAKE_R, LAKE_R - 30.0, ld)
		h = lerpf(h, -8.0, shore)
		if idd < ISLAND_R + 15.0:
			var isl := 4.0 + 0.8 * _noise(x * 2.0, z * 2.0) * smoothstep(ISLAND_R, 0.0, idd)
			h = lerpf(h, isl, smoothstep(ISLAND_R + 15.0, ISLAND_R - 5.0, idd))
	return h

func _terrain() -> void:
	_bucket_roads()
	nx = int((GRID_X1 - GRID_X0) / CELL) + 1
	nz = int((GRID_Z1 - GRID_Z0) / CELL) + 1
	heights.resize(nx * nz)
	for iz in nz:
		for ix in nx:
			heights[iz * nx + ix] = _terrain_h(GRID_X0 + ix * CELL, GRID_Z0 + iz * CELL)
	# Mesh.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for iz in nz:
		for ix in nx:
			var h := heights[iz * nx + ix]
			var hl := heights[iz * nx + maxi(ix - 1, 0)]
			var hr := heights[iz * nx + mini(ix + 1, nx - 1)]
			var hd := heights[maxi(iz - 1, 0) * nx + ix]
			var hu := heights[mini(iz + 1, nz - 1) * nx + ix]
			var n := Vector3(hl - hr, 2.0 * CELL, hd - hu).normalized()
			st.set_normal(n)
			st.set_uv(Vector2(ix, iz))
			st.add_vertex(Vector3(GRID_X0 + ix * CELL, h, GRID_Z0 + iz * CELL))
	for iz in nz - 1:
		for ix in nx - 1:
			var a := iz * nx + ix
			var b := a + 1
			var c := a + nx
			var d := c + 1
			st.add_index(a); st.add_index(b); st.add_index(c)
			st.add_index(b); st.add_index(d); st.add_index(c)
	var mesh := st.commit()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/terrain.gdshader")
	mat.set_shader_parameter("volcano", Vector2(VOLCANO.x, VOLCANO.z))
	mat.set_shader_parameter("lake", Vector3(LAKE_C.x, LAKE_C.y, LAKE_R))
	var body := StaticBody3D.new()
	body.name = "Terrain"
	body.set_meta("surface", "sand")
	var mi := _mi("Ground", mesh, mat)
	body.add_child(mi)
	var shape := HeightMapShape3D.new()
	shape.map_width = nx
	shape.map_depth = nz
	shape.map_data = heights
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.transform = Transform3D(Basis.from_scale(Vector3(CELL, 1.0, CELL)), Vector3((GRID_X0 + GRID_X1) * 0.5, 0, (GRID_Z0 + GRID_Z1) * 0.5))
	body.add_child(cs)
	_own(body, _root)
	# Grassland running off to the horizon past the edge of the map (four
	# strips round the grid, so none of it covers the lake).
	var far := 4000.0
	var cx := (GRID_X0 + GRID_X1) * 0.5
	var cz := (GRID_Z0 + GRID_Z1) * 0.5
	var wx := GRID_X1 - GRID_X0
	var wz := GRID_Z1 - GRID_Z0
	for spec in [[Vector2(wx + far * 2.0, far), Vector2(cx, GRID_Z0 - far * 0.5 + 2.0)], [Vector2(wx + far * 2.0, far), Vector2(cx, GRID_Z1 + far * 0.5 - 2.0)], [Vector2(far, wz), Vector2(GRID_X0 - far * 0.5 + 2.0, cz)], [Vector2(far, wz), Vector2(GRID_X1 + far * 0.5 - 2.0, cz)]]:
		var strip := PlaneMesh.new()
		strip.size = spec[0]
		var at: Vector2 = spec[1]
		_own(_mi("Horizon", strip, mat, Transform3D(Basis.IDENTITY, Vector3(at.x, -0.35, at.y))), _root)


func _ground_at(x: float, z: float) -> float:
	var fx := clampf((x - GRID_X0) / CELL, 0.0, nx - 1.001)
	var fz := clampf((z - GRID_Z0) / CELL, 0.0, nz - 1.001)
	var ix := int(fx)
	var iz := int(fz)
	var tx := fx - ix
	var tz := fz - iz
	var h00 := heights[iz * nx + ix]
	var h10 := heights[iz * nx + ix + 1]
	var h01 := heights[(iz + 1) * nx + ix]
	var h11 := heights[(iz + 1) * nx + ix + 1]
	return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)


func _water() -> void:
	var g := _group("Lake")
	var water := ShaderMaterial.new()
	water.shader = load("res://shaders/water.gdshader")
	var q := PlaneMesh.new()
	q.size = Vector2(LAKE_R * 2.2, LAKE_R * 2.2)
	_own(_mi("Water", q, water, Transform3D(Basis.IDENTITY, Vector3(LAKE_C.x, -1.5, LAKE_C.y))), g)


# ---------------------------------------------------------------- Castle Craig
func _tower() -> void:
	var g := _group("CastleCraig")
	# (Concept pass: dressed stone blocks, grey-brown.)
	var stone := CP.blocks(Color(0.6, 0.56, 0.5), Color(0.5, 0.47, 0.43), Color(0.34, 0.32, 0.3), Vector2(1.6, 0.8), 0.05)
	var dark := CP.blocks(Color(0.52, 0.49, 0.45), Color(0.44, 0.42, 0.38), Color(0.3, 0.28, 0.26), Vector2(1.6, 0.8), 0.05)
	var segs := 40
	var h := 34.0
	# Where the road crosses the wall going in (the door) and coming out.
	var dz := HELIX_R
	var door_a := atan2(dz, sqrt(TOWER_R * TOWER_R - dz * dz))
	var exit_dir := (tower_exit - TOWER)
	var exit_a := atan2(exit_dir.z, exit_dir.x)
	for i in segs:
		var a := TAU * (float(i) + 0.5) / segs
		var near_door := absf(wrapf(a - door_a, -PI, PI)) < 0.36
		var near_exit := absf(wrapf(a - exit_a, -PI, PI)) < 0.32
		var piece_w := TAU * TOWER_R / segs + 0.4
		var basis := Basis(Vector3.UP, -a + PI * 0.5)
		var pos := TOWER + Vector3(cos(a), 0, sin(a)) * TOWER_R
		if near_door:
			# An arch over the door: wall above 7 high.
			_solid_box("Wall%d" % i, Vector3(piece_w, h - 9.0, 2.4), Transform3D(basis, pos + Vector3(0, 9.0 + (h - 9.0) * 0.5, 0)), stone if i % 2 == 0 else dark, g)
		elif near_exit:
			# The exit opening near the top: wall below it and a bit above.
			_solid_box("Wall%d" % i, Vector3(piece_w, 14.0, 2.4), Transform3D(basis, pos + Vector3(0, 7.0, 0)), stone, g)
			_solid_box("WallTop%d" % i, Vector3(piece_w, h - 25.0, 2.4), Transform3D(basis, pos + Vector3(0, 25.0 + (h - 25.0) * 0.5, 0)), dark, g)
		else:
			_solid_box("Wall%d" % i, Vector3(piece_w, h, 2.4), Transform3D(basis, pos + Vector3(0, h * 0.5, 0)), stone if i % 2 == 0 else dark, g)
		# Crenellations on top.
		if i % 2 == 0:
			_own(_mi("Merlon%d" % i, _box(Vector3(piece_w * 0.8, 2.4, 2.6)), stone, Transform3D(basis, pos + Vector3(0, h + 1.2, 0))), g)
	# Central pillar the ramp winds around, and a flag on top.
	_own(_mi("Pillar", _cyl(HELIX_R - 7.5, h + 2.0, -1.0, 24), dark, Transform3D(Basis.IDENTITY, TOWER + Vector3(0, (h + 2.0) * 0.5, 0))), g)
	_own(_mi("FlagPole", _cyl(0.25, 10.0), _mat(Color(0.8, 0.8, 0.82), 0.4, 0.6), Transform3D(Basis.IDENTITY, TOWER + Vector3(0, h + 7.0, 0))), g)
	_label("CASTLE CRAIG", TOWER + Vector3(0, h + 6.0, 0) + Vector3(0, 0, TOWER_R + 1.5), Vector3(0, 0, 1), 220, Color(1, 0.95, 0.8), g)
	# Torches round the inside walls so the spiral isn't a dark hole.
	for k in 8:
		var ta := TAU * float(k) / 8.0
		var tp := TOWER + Vector3(cos(ta), 0, sin(ta)) * (TOWER_R - 2.0) + Vector3(0, 6.0 + k * 1.6, 0)
		var torch := OmniLight3D.new()
		torch.name = "Torch%d" % k
		torch.light_color = Color(1.0, 0.7, 0.4)
		torch.light_energy = 2.2
		torch.omni_range = 22.0
		torch.position = tp
		_own(torch, g)
		_own(_mi("Flame%d" % k, _sphere(0.5, 8), _mat(Color(1.0, 0.6, 0.2), 0.5, 0.0, 4.0), Transform3D(Basis.IDENTITY, tp)), g)
	# Echo inside the tower.
	var zone := Area3D.new()
	zone.name = "TowerEcho"
	zone.set_script(load("res://scripts/audio_zone.gd"))
	zone.set("kind", "echo")
	zone.set("size", Vector3(TOWER_R * 2.0, 22.0, TOWER_R * 2.0))
	zone.position = TOWER + Vector3(0, 10.0, 0)
	_own(zone, g)


# ---------------------------------------------------------------- bridges
func _bridges() -> void:
	var g := _group("Bridges")
	for spec in [["bridge1_a", "bridge1_b", "shake", "ShakingBridge"], ["bridge2_a", "bridge2_b", "break", "BreakingBridge"], ["bridge3_a", "bridge3_b", "collapse", "DisasterBridge"]]:
		var d0 := _nd(spec[0])
		var d1 := _nd(spec[1])
		var pts := PackedVector3Array()
		var n := 16
		for i in n + 1:
			var d := lerpf(d0, d1, float(i) / n)
			var p: Vector3 = _frame(d)[0]
			# A little sag in the middle.
			p.y -= sin(PI * float(i) / n) * 0.6
			pts.append(p)
		var b := Node3D.new()
		b.name = spec[3]
		b.set_script(load("res://scripts/rope_bridge.gd"))
		b.set("mode", spec[2])
		b.call("setup", pts, _width_at((d0 + d1) * 0.5))
		_own(b, g)


func _launchers() -> void:
	var g := _group("Launchers")
	for spec in [["SummitLauncher", "launch1", launch1_target, 4.5, 38.0], ["IslandLauncher", "launch2", launch2_target, 2.0, 40.0]]:
		var l := Area3D.new()
		l.name = spec[0]
		l.set_script(load("res://scripts/launcher.gd"))
		var xf := _xform_on(_nd(spec[1], -3.0), 0.0, 0.0)
		l.transform = xf
		l.set("target", spec[2])
		l.set("flight_time", spec[3])
		l.set("land_speed", spec[4])
		l.set("size", Vector3(_width_at(_nd(spec[1])) + 2.0, 4.0, 7.0))
		l.set("guard", spec[0] == "SummitLauncher")   # (Nov 26: never into the lake)
		_own(l, g)


func _arc(from: Vector3, to: Vector3, t: float, k: float) -> Vector3:
	var g := Vector3.DOWN * 30.0
	var v := (to - from - 0.5 * g * t * t) / t
	var tt := k * t
	return from + v * tt + 0.5 * g * tt * tt


# ---------------------------------------------------------------- race
func _race_objects() -> void:
	var race := _group("Race")
	var cps := _group("Checkpoints", race)
	var cp_points := ["start", "pizza", "cracked", "climb2", "climb3", "plaza", "isl_hairpin", "isl_chicane"]
	for i in cp_points.size():
		var d := _nd(cp_points[i])
		var a := Area3D.new()
		a.name = "Checkpoint%d" % i
		a.transform = _xform_on(d, 0.0, 0.6)
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(_width_at(d) + 3.0, 14, 4)
		col.shape = box
		col.position = Vector3(0, 5, 0)
		a.add_child(col)
		_own(a, cps)
	# Boost pads.
	var pads := _group("BoostPads", race)
	var k := 0
	for s in [["start", 30, 0], ["daffodil", 10, -5], ["festival", 18, 4], ["dirt", 10, 0], ["climb2", 6, 0], ["climb3", 4, 0], ["summit_in", 0, 0], ["isl_sweep", 6, 0], ["sprint_bend", 10, 0], ["land2", 30, 0]]:
		var pad := Area3D.new()
		pad.name = "Pad%d" % k
		pad.set_script(load("res://scripts/boost_pad.gd"))
		pad.transform = _xform_on(_nd(s[0], s[1]), s[2], 0.0)
		_own(pad, pads)
		k += 1
	# A ring high on the summit jump, for the brave who steer through it.
	var top := _arc(launch1 + Vector3.UP * 0.6, launch1_target, 4.5, 0.5)
	var ring := Area3D.new()
	ring.name = "SummitRing"
	ring.set_script(load("res://scripts/boost_ring.gd"))
	ring.transform = Transform3D(Basis.looking_at((launch1_target - launch1).normalized() * Vector3(1, 0, 1), Vector3.UP), top)
	ring.set("radius", 6.0)
	_own(ring, race)
	# The fallen log on the island: a short grind shortcut through the sweep.
	var f0 := _frame(_nd("isl_sweep", -26.0))
	var f1 := _frame(_nd("isl_sweep", -4.0))
	# (Just off the road's inside edge: 3 m in from the middle, cars drove
	# through its ends where it crossed the road.)
	var lw0 := _width_at(_nd("isl_sweep", -26.0)) * 0.5 + 1.2
	var lw1 := _width_at(_nd("isl_sweep", -4.0)) * 0.5 + 1.2
	var log_pts := [f0[0] - (f0[2] as Vector3) * lw0 + Vector3.UP * 1.6, f1[0] - (f1[2] as Vector3) * lw1 + Vector3.UP * 1.6]
	var rail := Path3D.new()
	rail.name = "FallenLog"
	rail.set_script(load("res://scripts/grind_rail.gd"))
	rail.curve = _curve(log_pts)
	rail.set("show_posts", false)
	_own(rail, race)
	var logm := _mi("LogMesh", _cyl(0.55, (log_pts[1] - log_pts[0]).length() + 2.0), _mat(Color(0.35, 0.24, 0.14)))
	var dir: Vector3 = (log_pts[1] - log_pts[0]).normalized()
	logm.transform = Transform3D(Basis(Vector3.UP.cross(dir).normalized(), Vector3.UP.angle_to(dir)), (log_pts[0] + log_pts[1]) * 0.5 + Vector3.DOWN * 0.7)
	_own(logm, race)


# ---------------------------------------------------------------- hazards
func _uphill_side(d: float) -> float:
	var f := _frame(d)
	var p: Vector3 = f[0]
	var right: Vector3 = f[2]
	var l := _ground_at(p.x - right.x * 22.0, p.z - right.z * 22.0)
	var r := _ground_at(p.x + right.x * 22.0, p.z + right.z * 22.0)
	return 1.0 if r > l else -1.0

func _hazards() -> void:
	var g := _group("Hazards")
	# Rolling boulders on the climb.
	var n := 0
	for spec in [["climb1", 20.0], ["climb2", 10.0], ["s_turn", 22.0], ["climb3", 12.0], ["vents", 6.0]]:
		var d := _nd(spec[0], spec[1])
		var f := _frame(d)
		var p: Vector3 = f[0]
		var right: Vector3 = f[2]
		var side := _uphill_side(d)
		var from := p + right * side * 26.0
		from.y = _ground_at(from.x, from.z) + 3.0
		var to := p - right * side * 30.0
		to.y = _ground_at(to.x, to.z)
		var b := Node3D.new()
		b.name = "Boulders%d" % n
		b.set_script(load("res://scripts/boulder_run.gd"))
		b.set("from", from)
		b.set("to", to)
		_own(b, g)
		n += 1
	# Steam vents at the corners of the upper mountain, half on the road.
	n = 0
	for spec in [["s_turn", 30.0, -1.0], ["hp3", 0.0, 1.0], ["vents", 10.0, -1.0], ["summit_in", -6.0, 1.0]]:
		var d := _nd(spec[0], spec[1])
		var w := _width_at(d)
		var xf := _xform_on(d, spec[2] * (w * 0.5 - 2.2), 0.05)
		var v := Node3D.new()
		v.name = "SteamVent%d" % n
		v.set_script(load("res://scripts/steam_vent.gd"))
		v.transform = Transform3D(Basis.IDENTITY, xf.origin)
		_own(v, g)
		n += 1
	# The volcano and where its lava bombs land.
	var targets := PackedVector3Array()
	for spec in [["climb3", 20.0, 1.0], ["hp3", 10.0, -1.0], ["bridge2_b", 12.0, 1.0], ["vents", 0.0, 1.0], ["bridge3_b", 10.0, -1.0], ["summit_in", 10.0, -1.0], ["plaza", 0.0, 1.0]]:
		var d := _nd(spec[0], spec[1])
		var w := _width_at(d)
		targets.append(_xform_on(d, spec[2] * (w * 0.5 - 3.0), 0.0).origin)
	var vol := Node3D.new()
	vol.name = "Volcano"
	vol.set_script(load("res://scripts/volcano.gd"))
	vol.position = Vector3(VOLCANO.x, _ground_at(VOLCANO.x, VOLCANO.z) - 2.0, VOLCANO.z)
	vol.set("targets", targets)
	_own(vol, g)
	# Snakes on the island.
	n = 0
	for spec in [["isl_left", 6.0], ["isl_trees", -4.0], ["isl_sweep", -10.0], ["isl_chicane", 8.0], ["island_land", 26.0]]:
		var d := _nd(spec[0], spec[1])
		var f := _frame(d)
		var w := _width_at(d)
		var sn := Node3D.new()
		sn.name = "Snake%d" % n
		sn.set_script(load("res://scripts/snake_critter.gd"))
		sn.set("from", (f[0] as Vector3) + (f[2] as Vector3) * (w * 0.5 + 2.0))
		sn.set("to", (f[0] as Vector3) - (f[2] as Vector3) * (w * 0.5 + 2.0))
		_own(sn, g)
		n += 1
	# Footballs from practice, across the daffodil straight.
	var fd := _nd("festival", 30.0)
	var ff := _frame(fd)
	var ball := Node3D.new()
	ball.name = "FootballPractice"
	ball.set_script(load("res://scripts/football_toss.gd"))
	ball.set("from", (ff[0] as Vector3) - (ff[2] as Vector3) * 45.0)
	ball.set("to", (ff[0] as Vector3) + (ff[2] as Vector3) * 16.0)
	_own(ball, g)
	# The island hush: music drops back so tyres, water and snakes come forward.
	var hush := Area3D.new()
	hush.name = "IslandHush"
	hush.set_script(load("res://scripts/audio_zone.gd"))
	hush.set("kind", "hush")
	hush.set("size", Vector3(ISLAND_R * 2.2, 30.0, ISLAND_R * 2.2))
	hush.position = Vector3(ISLAND_C.x, 8.0, ISLAND_C.y)
	_own(hush, g)


# ---------------------------------------------------------------- dressing
const FUN := [Color(0.95, 0.25, 0.3), Color(0.2, 0.55, 0.95), Color(1.0, 0.8, 0.15), Color(0.3, 0.8, 0.4), Color(0.95, 0.45, 0.8), Color(1.0, 0.55, 0.1)]

func _person(pos: Vector3, parent: Node, i: int, scale := 1.0) -> void:
	var fig := Node3D.new()
	fig.name = "Person%d" % i
	fig.position = pos
	fig.scale = Vector3.ONE * scale
	fig.add_child(_mi("Body", _cyl(0.55, 1.6, -1.0, 8), _mat(FUN[i % FUN.size()])))
	fig.add_child(_mi("Head", _sphere(0.5, 8), _mat(Color(1.0, 0.85, 0.65)), Transform3D(Basis.IDENTITY, Vector3(0, 1.25, 0))))
	_own(fig, parent)

func _on_ground(x: float, z: float, lift := 0.0) -> Vector3:
	return Vector3(x, _ground_at(x, z) + lift, z)

## A spot beside the road: `lateral` from the centre (+ right).
func _beside(point_name: String, extra: float, lateral: float) -> Vector3:
	var o := _xform_on(_nd(point_name, extra), lateral, 0.0).origin
	return _on_ground(o.x, o.z)

func _prop(kind: String, pos: Vector3, size: Vector3, color: Color, parent: Node, yaw := 0.0) -> void:
	var p := RigidBody3D.new()
	p.name = "Prop"
	p.set_script(load("res://scripts/breakable_prop.gd"))
	p.set("size", size)
	p.set("color", color)
	p.set("shape_kind", kind)
	p.transform = Transform3D(Basis(Vector3.UP, yaw), pos)
	_own(p, parent)

func _park_landmarks() -> void:
	var g := _group("Park")
	# --- Moar's Ice Cream: north side of the start straight.
	var les := _beside("les", 0.0, -24.0)
	var face := Vector3(0, 0, 1)
	var stand := _group("MoarsIceCream", g)
	_own(_mi("Stand", _box(Vector3(12, 5, 7)), _mat(Color(1.0, 0.85, 0.9)), Transform3D(Basis.IDENTITY, les + Vector3(0, 2.5, 0))), stand)
	_own(_mi("Stripes", _box(Vector3(12.2, 1.2, 7.2)), _mat(Color(0.95, 0.4, 0.55)), Transform3D(Basis.IDENTITY, les + Vector3(0, 4.6, 0))), stand)
	_own(_mi("Window", _box(Vector3(6, 2.2, 0.2)), _mat(Color(0.1, 0.12, 0.15)), Transform3D(Basis.IDENTITY, les + Vector3(0, 2.6, 3.55))), stand)
	_own(_mi("Cone", _cyl(1.6, 5.0, 0.1, 12), _mat(Color(0.85, 0.62, 0.35)), Transform3D(Basis(Vector3.RIGHT, PI), les + Vector3(0, 8.0, 0))), stand)
	_own(_mi("Scoop", _sphere(1.9), _mat(Color(1.0, 0.75, 0.85)), Transform3D(Basis.IDENTITY, les + Vector3(0, 11.0, 0))), stand)
	_label("MOAR'S ICE CREAM", les + Vector3(0, 6.2, 3.7), face, 150, Color(1, 0.95, 0.4), stand)
	_label("CONES · SUNDAES · SHAKES", les + Vector3(0, 1.0, 3.7), face, 70, Color(1, 1, 1), stand)
	for i in 4:
		var u := les + Vector3(-9 + i * 6, 0, 8.5)
		_own(_mi("Umbrella%d" % i, _cyl(0.1, 3.2), _mat(Color(0.9, 0.9, 0.9)), Transform3D(Basis.IDENTITY, u + Vector3(0, 1.6, 0))), stand)
		_own(_mi("Canopy%d" % i, _cyl(2.2, 0.8, 0.05, 12), _mat(FUN[i]), Transform3D(Basis.IDENTITY, u + Vector3(0, 3.3, 0))), stand)
		# Picnic tables right at the road's edge: you can clip them.
		_prop("box", _beside("les", -18.0 + i * 12.0, -16.5) + Vector3(0, 0.02, 0), Vector3(2.4, 0.9, 1.4), Color(0.55, 0.38, 0.22), stand, 0.2 * i)
	for i in 6:
		_person(les + Vector3(-4 + i * 1.3, 0, 5.0 + (i % 2) * 0.6), stand, i)   # the queue
	for i in 3:
		_prop("can", _beside("les", 26.0 + i * 3.0, -16.0), Vector3(0.9, 1.3, 0.9), Color(0.2, 0.45, 0.25), stand)
	# String lights between the umbrellas.
	for i in 12:
		var lp := les + Vector3(-11 + i * 2.0, 4.0 - 0.6 * sin(PI * i / 11.0), 9.0)
		_own(_mi("Bulb%d" % i, _sphere(0.18, 6), _mat(FUN[i % FUN.size()], 0.5, 0.0, 2.0), Transform3D(Basis.IDENTITY, lp)), stand)
	# --- Tony's Lunar Pizza: on the outside of the pizza corner.
	var piz := _beside("pizza", 0.0, 30.0)
	var pg := _group("TonysLunarPizza", g)
	var to_road := (_xform_on(_nd("pizza"), 0.0, 0.0).origin - piz)
	to_road.y = 0
	to_road = to_road.normalized()
	var pb := Basis.looking_at(-to_road, Vector3.UP)
	_own(_mi("Building", _box(Vector3(18, 8, 12)), _mat(Color(0.95, 0.9, 0.78)), Transform3D(pb, piz + Vector3(0, 4, 0))), pg)
	_own(_mi("Roof", _box(Vector3(19, 0.8, 13)), _mat(Color(0.5, 0.2, 0.15)), Transform3D(pb, piz + Vector3(0, 8.3, 0))), pg)
	_own(_mi("Awning", _box(Vector3(18, 0.3, 3.5)), _mat(Color(0.85, 0.1, 0.1)), Transform3D(pb.rotated(pb.x, 0.35), piz + to_road * 7.5 + Vector3(0, 5.0, 0))), pg)
	_label("TONY'S LUNAR PIZZA", piz + to_road * 6.2 + Vector3(0, 7.0, 0), to_road, 150, Color(1, 0.95, 0.85), pg)
	for i in 4:
		var t := piz + to_road * 10.5 + pb.x * (-6 + i * 4.0)
		_prop("box", _on_ground(t.x, t.z), Vector3(1.6, 0.9, 1.6), Color(0.9, 0.9, 0.92), pg)
	_own(_mi("Van", _box(Vector3(3.2, 3.2, 6.5)), _mat(Color(0.9, 0.15, 0.15)), Transform3D(pb, piz - pb.x * 13.0 + to_road * 4.0 + Vector3(0, 1.8, 0))), pg)
	for i in 2:
		_prop("box", _on_ground(piz.x + pb.x.x * (12 + i * 2.5) + to_road.x * 9.0, piz.z + pb.x.z * (12 + i * 2.5) + to_road.z * 9.0), Vector3(0.8, 1.2, 2.0), Color(0.3, 0.6, 0.9), pg)   # scooters
	for i in 3:
		var bx := piz + to_road * 8.0 + pb.x * 7.5 + Vector3(0, 0.25 + i * 0.32, 0)
		_own(_mi("PizzaBox%d" % i, _box(Vector3(1.4, 0.28, 1.4)), _mat(Color(0.9, 0.82, 0.62)), Transform3D(Basis.IDENTITY, _on_ground(bx.x, bx.z, 0.15 + i * 0.3))), pg)
	# --- Lampposts and benches along the park roads.
	var lamp_mat := _mat(Color(0.12, 0.13, 0.14), 0.5, 0.5)
	var bulb := _mat(Color(1.0, 0.95, 0.8), 0.4, 0.0, 1.5)
	var i := 0
	for spec in [["start", -10], ["start", 40], ["les", 30], ["pizza_in", -10], ["daffodil", -30], ["daffodil", 20], ["sprint_bend", 30], ["sprint_bend", 80], ["land2", 120], ["land2", 170]]:
		for side: float in [-1.0, 1.0]:
			var w := _width_at(_nd(spec[0], spec[1]))
			var p := _beside(spec[0], spec[1], side * (w * 0.5 + 3.0))
			_own(_mi("Lamp%d" % i, _cyl(0.18, 6.0, 0.12, 8), lamp_mat, Transform3D(Basis.IDENTITY, p + Vector3(0, 3.0, 0))), g)
			_own(_mi("LampHead%d" % i, _sphere(0.5, 8), bulb, Transform3D(Basis.IDENTITY, p + Vector3(0, 6.2, 0))), g)
			if i % 3 == 0:
				var bp := _beside(spec[0], spec[1] + 5.0, side * (w * 0.5 + 3.5))
				_own(_mi("Bench%d" % i, _box(Vector3(3.0, 0.8, 1.0)), _mat(Color(0.45, 0.32, 0.2)), Transform3D(Basis.IDENTITY, bp + Vector3(0, 0.5, 0))), g)
			i += 1
	# Spectators behind the start line fences, and parked cars by the entrance.
	var line := _xform_on(_nd("start"), 0.0, 0.0)
	for k in 30:
		var side := -1.0 if k % 2 == 0 else 1.0
		var along := (k / 2) * 3.0 - 20.0
		var sp := line.origin + line.basis.x * side * 20.0 - line.basis.z * along
		_person(_on_ground(sp.x, sp.z), g, k + 20)
	for k in 8:
		var cp := _on_ground(70.0 + k * 6.0, 405.0)
		_own(_mi("ParkedCar%d" % k, _box(Vector3(3.0, 2.0, 5.5)), _mat(FUN[k % FUN.size()], 0.4, 0.3), Transform3D(Basis.IDENTITY, cp + Vector3(0, 1.0, 0))), g)
	_label("HUBBARD PARK", _beside("start", 14.0, -19.0) + Vector3(0, 5.0, 0), line.basis.z, 260, Color(1, 1, 1), g)


func _festival() -> void:
	var g := _group("Festival")
	# Tents and food stands along the daffodil straight.
	var k := 0
	for spec in [["daffodil", -10.0, 1], ["daffodil", 20.0, 1], ["festival", -20.0, 1], ["festival", 10.0, 1], ["broadcast", -30.0, -1], ["daffodil", 40.0, -1]]:
		var w := _width_at(_nd(spec[0], spec[1]))
		var p := _beside(spec[0], spec[1], spec[2] * (w * 0.5 + 12.0))
		var col: Color = FUN[k % FUN.size()]
		_own(_mi("Tent%d" % k, _cyl(5.0, 4.0, 0.2, 4), _mat(col), Transform3D(Basis(Vector3.UP, PI / 4.0), p + Vector3(0, 5.0, 0))), g)
		_own(_mi("TentBase%d" % k, _box(Vector3(7, 3, 7)), _mat(Color(0.95, 0.95, 0.95)), Transform3D(Basis.IDENTITY, p + Vector3(0, 1.5, 0))), g)
		k += 1
	_label("HUBBARD PARK DAFFODIL FESTIVAL", _beside("daffodil", 0.0, 0.0) + Vector3(0, 11.0, 0), _frame(_nd("daffodil"))[1] * -1.0, 200, Color(1, 0.9, 0.2), g)
	var ban := _xform_on(_nd("daffodil"), 0.0, 0.0)
	for side: float in [-1.0, 1.0]:
		var pp := ban.origin + ban.basis.x * side * 13.0
		_own(_mi("BannerPole%d" % int(side), _cyl(0.3, 12.0), _mat(Color(0.3, 0.3, 0.32), 0.5, 0.5), Transform3D(Basis.IDENTITY, _on_ground(pp.x, pp.z, 6.0))), g)
	# The stage with speakers.
	var st := _beside("festival", 40.0, 30.0)
	_own(_mi("Stage", _box(Vector3(16, 1.5, 9)), _mat(Color(0.25, 0.22, 0.25)), Transform3D(Basis.IDENTITY, st + Vector3(0, 0.75, 0))), g)
	for side: float in [-1.0, 1.0]:
		_own(_mi("Speaker%d" % int(side), _box(Vector3(2, 4, 2)), _mat(Color(0.08, 0.08, 0.1)), Transform3D(Basis.IDENTITY, st + Vector3(side * 7.0, 3.5, 3.0))), g)
	for p in 6:
		_person(st + Vector3(-5 + p * 2.0, 1.5, 0), g, p + 60)
	# Local TV broadcast booth: platform, camera, van with a dish.
	var bc := _beside("broadcast", 0.0, 17.0)
	var bg := _group("Broadcast", g)
	_own(_mi("Platform", _box(Vector3(6, 4, 6)), _mat(Color(0.6, 0.6, 0.62), 0.5, 0.4), Transform3D(Basis.IDENTITY, bc + Vector3(0, 2.0, 0))), bg)
	_own(_mi("Camera", _box(Vector3(1.2, 1.2, 2.4)), _mat(Color(0.1, 0.1, 0.12)), Transform3D(Basis.IDENTITY, bc + Vector3(0, 5.0, 0))), bg)
	_own(_mi("Van", _box(Vector3(3.4, 3.4, 7)), _mat(Color(0.95, 0.95, 0.97)), Transform3D(Basis.IDENTITY, bc + Vector3(7, 1.8, 0))), bg)
	_own(_mi("Dish", _cyl(1.6, 0.4, 1.8, 12), _mat(Color(0.85, 0.85, 0.88), 0.3, 0.6), Transform3D(Basis(Vector3.RIGHT, 0.8), bc + Vector3(7, 4.4, 0))), bg)
	_label("NEWS 18 · LIVE", bc + Vector3(7, 2.4, 3.6), Vector3(0, 0, 1), 80, Color(0.9, 0.2, 0.2), bg)
	for k2 in 3:
		_own(_mi("Light%d" % k2, _box(Vector3(1.2, 1.2, 0.4)), _mat(Color(1, 1, 0.9), 0.3, 0.0, 3.0), Transform3D(Basis.IDENTITY, bc + Vector3(-2 + k2 * 2, 6.5, 2.5))), bg)
	# The athletic field with football practice.
	var fc := _beside("festival", 30.0, -48.0)
	var fg := _group("AthleticField", g)
	var field_mat := _mat(Color(0.2, 0.55, 0.22))
	_own(_mi("Field", _box(Vector3(40, 0.1, 70)), field_mat, Transform3D(Basis.IDENTITY, fc + Vector3(0, 0.1, 0))), fg)
	for l in 7:
		_own(_mi("Line%d" % l, _box(Vector3(40, 0.12, 0.4)), _mat(Color(0.95, 0.95, 0.95)), Transform3D(Basis.IDENTITY, fc + Vector3(0, 0.12, -30 + l * 10))), fg)
	for side: float in [-1.0, 1.0]:
		var gp := fc + Vector3(0, 0, side * 36.0)
		_own(_mi("Goal%d" % int(side), _box(Vector3(8, 0.4, 0.4)), _mat(Color(1, 0.85, 0.1)), Transform3D(Basis.IDENTITY, gp + Vector3(0, 4.0, 0))), fg)
		for s2 in [-1.0, 1.0]:
			_own(_mi("Upright", _cyl(0.2, 8.0), _mat(Color(1, 0.85, 0.1)), Transform3D(Basis.IDENTITY, gp + Vector3(s2 * 4.0, 5.0, 0))), fg)
	for p in 14:
		_person(fc + Vector3(rng.randf_range(-15, 15), 0.1, rng.randf_range(-25, 25)), fg, p + 80)
	for c in 8:
		_own(_mi("Cone%d" % c, _cyl(0.3, 0.8, 0.05, 8), _mat(Color(1, 0.5, 0.1)), Transform3D(Basis.IDENTITY, fc + Vector3(-10 + c * 3, 0.5, 12))), fg)


func _island_dressing() -> void:
	var g := _group("IslandDressing")
	var rock := _mat(Color(0.45, 0.43, 0.4), 0.95)
	# Rocks lining the chicane, reeds along the shore.
	for k in 10:
		var d := _nd("isl_chicane", -10.0 + k * 3.0)
		var w := _width_at(d)
		var side := -1.0 if k % 2 == 0 else 1.0
		var p := _xform_on(d, side * (w * 0.5 + 1.8), 0.0).origin
		var r := rng.randf_range(1.0, 1.8)
		var sb := StaticBody3D.new()
		sb.name = "ChicaneRock%d" % k
		sb.position = _on_ground(p.x, p.z, r * 0.4)
		var cs := CollisionShape3D.new()
		var sh := SphereShape3D.new()
		sh.radius = r
		cs.shape = sh
		sb.add_child(cs)
		sb.add_child(_mi("Mesh", _sphere(r, 8), rock))
		_own(sb, g)
	for k in 160:
		var a := rng.randf() * TAU
		var r2 := ISLAND_R + rng.randf_range(-4.0, 6.0)
		var p := Vector3(ISLAND_C.x + cos(a) * r2, 0, ISLAND_C.y + sin(a) * r2)
		_own(_mi("Reed", _cyl(0.08, rng.randf_range(1.5, 3.0), 0.03, 4), _mat(Color(0.35, 0.5, 0.2)), Transform3D(Basis.IDENTITY, Vector3(p.x, -1.0, p.z))), g)
	# A little root ramp on the hairpin's inside: a cheeky shortcut hop.
	var rr := _xform_on(_nd("isl_hairpin", -10.0), -3.5, -0.05)
	var prism := PrismMesh.new()
	prism.left_to_right = 1.0
	prism.size = Vector3(4.0, 0.9, 3.0)
	var sb2 := StaticBody3D.new()
	sb2.name = "RootRamp"
	sb2.transform = rr
	var wx := Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)), Vector3(0, 0.4, -2.0))
	var cs2 := CollisionShape3D.new()
	cs2.shape = prism.create_convex_shape()
	cs2.transform = wx
	sb2.add_child(cs2)
	sb2.add_child(_mi("Mesh", prism, _mat(Color(0.4, 0.28, 0.16)), wx))
	_own(sb2, g)


## Trees everywhere that isn't road, water or field; daffodils in waves.
func _trees_and_flowers() -> void:
	var g := _group("Nature")
	var trunk := MultiMesh.new()
	trunk.transform_format = MultiMesh.TRANSFORM_3D
	trunk.mesh = _cyl(0.6, 1.0, 0.4, 6)
	var crown := MultiMesh.new()
	crown.transform_format = MultiMesh.TRANSFORM_3D
	crown.use_colors = true
	crown.mesh = _sphere(1.0, 8)
	var tx: Array[Transform3D] = []
	var cx: Array[Transform3D] = []
	var cc: Array[Color] = []
	var tries := 0
	while tx.size() + cx.size() < 1500 and tries < 30000:
		tries += 1
		var x := rng.randf_range(GRID_X0 + 20, GRID_X1 - 20)
		var z := rng.randf_range(GRID_Z0 + 20, GRID_Z1 - 20)
		var on_island := Vector2(x, z).distance_to(ISLAND_C) < ISLAND_R - 6.0
		if Vector2(x, z).distance_to(LAKE_C) < LAKE_R + 4.0 and not on_island:
			continue
		if _in_tower_area(x, z):
			continue
		if _road_clear(x, z) < (6.0 if on_island else 9.0):
			continue
		if z > 150.0 and x > -230.0 and x < 220.0 and rng.randf() < 0.75:
			continue   # the park is lawn, with only some trees
		var gy := _ground_at(x, z)
		if gy > 86.0 and rng.randf() < 0.7:
			continue   # sparse near the summit
		# (Concept pass: kit pines, mostly, and round trees in the park.)
		var v := rng.randf_range(0.85, 1.08)
		var in_park := z > 150.0 and x > -230.0 and x < 220.0
		if rng.randf() < (0.35 if in_park else 0.75):
			var h := rng.randf_range(12.0, 24.0) * (0.75 if on_island else 1.0)
			var w := rng.randf_range(0.8, 1.1)
			tx.append(Transform3D(Basis.from_scale(Vector3(w, 1.0, w) * h).rotated(Vector3.UP, rng.randf() * TAU), Vector3(x, gy - 0.2, z)))
			cc.append(Color(v, v, v * 0.95))
		else:
			var h := rng.randf_range(10.0, 17.0)
			cx.append(Transform3D(Basis.from_scale(Vector3.ONE * h).rotated(Vector3.UP, rng.randf() * TAU), Vector3(x, gy - 0.2, z)))
	var S := load("res://scripts/scatter_mesh.gd")
	var rcols: Array = []
	for _i in cx.size():
		rcols.append(Color(1, 1, 1))
	for m in Kit.scatter("Pine", Kit.PINES, tx, cc, rng, true):
		_own(m, g)
	for m in Kit.scatter("RoundTree", Kit.ROUND, cx, rcols, rng, true):
		_own(m, g)
	print("trees: %d, road %.0f, dense %d, buckets %d" % [tx.size(), road_len, dense.size(), _buckets.size()])
	# Daffodils: broad waves of yellow and white either side of the straight.
	var fl := MultiMesh.new()
	fl.transform_format = MultiMesh.TRANSFORM_3D
	fl.use_colors = true
	fl.mesh = _sphere(0.35, 6)
	var fx: Array[Transform3D] = []
	var fc: Array[Color] = []
	var d0 := _nd("pizza", 20.0)
	var d1 := _nd("cracked", 10.0)
	tries = 0
	while fx.size() < 9000 and tries < 60000:
		tries += 1
		var d := rng.randf_range(d0, d1)
		var w := _width_at(d)
		var side := -1.0 if rng.randf() < 0.5 else 1.0
		var lat := side * (w * 0.5 + 2.0 + pow(rng.randf(), 1.6) * 34.0)
		var p := _xform_on(d, lat, 0.0).origin
		if _road_clear(p.x, p.z) < 2.5:
			continue
		# waves: thin out in bands so it reads as drifts of colour
		if sin(p.x * 0.08 + p.z * 0.05) < -0.35 and rng.randf() < 0.8:
			continue
		var s := rng.randf_range(0.7, 1.3)
		fx.append(Transform3D(Basis.from_scale(Vector3(s, s * 0.8, s)), _on_ground(p.x, p.z, 0.45)))
		fc.append(Color(1.0, 0.85, 0.1) if rng.randf() < 0.8 else Color(0.98, 0.98, 0.92))

	var fm: MultiMeshInstance3D = S.make("Daffodils", fl.mesh, fx, fc)
	var flm := StandardMaterial3D.new()
	flm.vertex_color_use_as_albedo = true
	flm.roughness = 0.6
	fm.material_override = flm
	fm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_own(fm, g)
	# Mountain rocks.
	var rocks := MultiMesh.new()
	rocks.transform_format = MultiMesh.TRANSFORM_3D
	rocks.mesh = _sphere(1.0, 6)
	var rx: Array[Transform3D] = []
	tries = 0
	while rx.size() < 500 and tries < 20000:
		tries += 1
		var x := rng.randf_range(-260, 80)
		var z := rng.randf_range(-560, 20)
		if _road_clear(x, z) < 8.0 or _in_tower_area(x, z):
			continue
		var gy := _ground_at(x, z)
		if gy < 18.0:
			continue
		var r := rng.randf_range(0.8, 3.0)
		rx.append(Transform3D(Basis.from_scale(Vector3(r, r * 0.7, r * 1.1)).rotated(Vector3.UP, rng.randf() * TAU), Vector3(x, gy + r * 0.2, z)))

	var granite := ShaderMaterial.new()
	granite.shader = load("res://shaders/granite.gdshader")
	var cp: RefCounted = CP.new()
	var meshes := [CP.boulder_mesh(4101), CP.boulder_mesh(4102), CP.chunk_mesh(4103), CP.chunk_mesh(4104)]
	for i in rx.size():
		var xf: Transform3D = rx[i]
		cp.part(meshes[i % meshes.size()], granite, Transform3D(xf.basis * Basis.from_scale(Vector3(1.4, 2.0, 1.3)), xf.origin - Vector3(0, xf.basis.get_scale().y * 0.5, 0)))
	cp.flush(g, _root)


## How far (x, z) is from the edge of the nearest road (negative = on it).
func _road_clear(x: float, z: float) -> float:
	var bx := floori(x / BUCKET)
	var bz := floori(z / BUCKET)
	var best := 9999.0
	for ix in range(bx - 1, bx + 2):
		for iz in range(bz - 1, bz + 2):
			var key := Vector2i(ix, iz)
			if not _buckets.has(key):
				continue
			for s in _buckets[key]:
				var p: Vector3 = s.p
				best = minf(best, Vector2(p.x - x, p.z - z).length() - float(s.w) * 0.5)
	return best


func _car_camera_hud() -> void:
	var start := _xform_on(_nd("start", -12.0), 0.0, 0.5)
	var car := _instance("res://scenes/car.tscn", _root, "Car") as Node3D
	car.transform = start
	car.set("kill_height", -5.0)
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
	amb.set("wind_db", -20.0)
	_own(amb, _root)
	for spot in [["StartCrowd", _beside("start", 0.0, 20.0)], ["LesCrowd", _beside("les", 0.0, -20.0)], ["Festival", _beside("festival", 0.0, 20.0)], ["Stage", _beside("festival", 40.0, 30.0)]]:
		var m := Marker3D.new()
		m.name = spot[0]
		m.position = spot[1] + Vector3(0, 3, 0)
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
	rm.set("track_id", "hubbard_park")
	rm.set("track_name", "Hubbard Park")
	rm.set("music_track", "park")
	rm.set("item_rows", [[0, 1, 0.45], [1, 2, 0.55], [2, 3, 0.4], [4, 5, 0.5], [7, 0, 0.6]])
	rm.set("snake_fields", [])
	rm.set("giant_snake_lap", 0)
	_own(rm, _root)


# ---------------------------------------------------------------- checks
func _report() -> void:
	print("road length: %.0f units (canyon ~1780, stadium ~1830)" % road_len)
	var worst := 999.0
	var where := ""
	for i in range(0, dense.size(), 2):
		if dense[i].gap == 1:
			continue
		for j in range(i + 2, dense.size(), 2):
			if dense[j].gap == 1:
				continue
			var gap_along := absf(float(dense[j].d) - float(dense[i].d))
			if gap_along < 70.0 or len_poly - gap_along < 70.0:
				continue
			var a: Vector3 = dense[i].p
			var b: Vector3 = dense[j].p
			if absf(a.y - b.y) > 5.0:
				continue
			var clear := Vector2(a.x - b.x, a.z - b.z).length() - (float(dense[i].w) + float(dense[j].w)) * 0.5
			if clear < worst:
				worst = clear
				where = "%.0f / %.0f along (%s / %s)" % [dense[i].d, dense[j].d, a.round(), b.round()]
	print("closest edges of different stretches (same height): %.1f, at %s" % [worst, where])
	print("summit launcher %s -> island %s ; island launcher %s -> landing %s" % [launch1.round(), launch1_target.round(), launch2.round(), launch2_target.round()])
	for nm in ["start", "dirt", "hp1", "hp2", "bridge1_a", "hp3", "bridge3_a", "plaza", "door", "helix_top", "launch1", "island_land", "launch2"]:
		print("  %-12s at %6.0f along, y %.1f" % [nm, _nd(nm), _frame(_nd(nm))[0].y])


# ---------------------------------------------------------------- concept
## The concept pass: granite outcrops, stone pillars on the mountain,
## Castle Craig dressed, bridge posts, docks on the lake.
func _concept() -> void:
	var g := _group("Concept")
	var cp: RefCounted = CP.new()
	var granite := ShaderMaterial.new()
	granite.shader = load("res://shaders/granite.gdshader")
	var chunks := [CP.chunk_mesh(5101), CP.chunk_mesh(5102), CP.chunk_mesh(5103), CP.boulder_mesh(5104)]
	var pillar := CP.blocks(Color(0.62, 0.58, 0.52), Color(0.52, 0.49, 0.45), Color(0.36, 0.34, 0.31), Vector2(0.8, 0.4), 0.06)
	var wood := _mat(Color(0.42, 0.28, 0.17), 0.9)
	# Along the mountain road.
	var d := 0.0
	var k := 0
	while d < road_len:
		var f := _frame(d)
		var p: Vector3 = f[0]
		var right: Vector3 = f[2]
		var dp := d * len_poly / road_len
		# (Not where the road flies: the jumps off the tower and the summit.)
		var on_mtn := p.y > 14.0 and p.y < 89.0 and not _in_tower_area(p.x, p.z) and p.y - _ground_at(p.x, p.z) < 5.0
		if on_mtn and not _is_bridge(dp):
			var w := _width_at(d) * 0.5
			# Granite outcrops, mostly on the uphill side.
			if k % 2 == 0:
				var side := _uphill_side(d) if rng.randf() < 0.8 else -_uphill_side(d)
				var s := rng.randf_range(5.0, 12.0)
				var q := p + right * side * (w + 3.0 + s * 0.6 + rng.randf_range(0.0, 8.0))
				if _road_clear(q.x, q.z) > s * 0.55 + 1.5:
					var gy := _ground_at(q.x, q.z)
					var b := Basis(Vector3.UP, rng.randf() * TAU)
					cp.part(chunks[k % chunks.size()], granite, Transform3D(b.scaled(Vector3(s, s * rng.randf_range(0.7, 1.3), s)), Vector3(q.x, gy - s * 0.2, q.z)))
					if rng.randf() < 0.4:
						var s2 := s * 0.6
						cp.part(chunks[(k + 1) % chunks.size()], granite, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s2, s2, s2)), Vector3(q.x, gy + s * 0.5, q.z) + right * side * s * 0.3))
			# Stone pillars along the barriers, both sides, every 10 m.
			if k % 5 == 0:
				for sd: float in [-1.0, 1.0]:
					var q := p + right * sd * (w + 0.75)
					var gy := minf(_ground_at(q.x, q.z), p.y - 0.3)
					var ph := p.y + 1.9 - gy
					cp.part(CP.box(Vector3(0.9, ph, 0.9)), pillar, Transform3D(Basis.IDENTITY, Vector3(q.x, gy + ph * 0.5, q.z)))
					cp.part(CP.box(Vector3(1.1, 0.25, 1.1)), pillar, Transform3D(Basis.IDENTITY, Vector3(q.x, p.y + 2.0, q.z)))
		d += 2.0
		k += 1
	# Posts at both ends of each rope bridge.
	for b in [["bridge1_a", "bridge1_b"], ["bridge2_a", "bridge2_b"], ["bridge3_a", "bridge3_b"]]:
		for nm: String in b:
			var bd := _nd(nm)
			var f := _frame(bd)
			var w := _width_at(bd) * 0.5
			for sd: float in [-1.0, 1.0]:
				var q: Vector3 = (f[0] as Vector3) + (f[2] as Vector3) * sd * (w + 0.9)
				var gy := minf(_ground_at(q.x, q.z), (f[0] as Vector3).y - 0.5)
				var ph := (f[0] as Vector3).y + 5.0 - gy
				cp.part(CP.cyl(0.45, ph, 0.4, 8), wood, Transform3D(Basis.IDENTITY, Vector3(q.x, gy + ph * 0.5, q.z)))
				cp.part(CP.cyl(0.55, 0.3, 0.55, 8), wood, Transform3D(Basis.IDENTITY, Vector3(q.x, gy + ph - 0.6, q.z)))
	_castle_dress(cp)
	_docks(cp, wood)
	cp.flush(g, _root)


## Castle Craig: arched windows round the outside, a corbelled ring under
## the battlements, a stone ring wall round the plaza, a red pennant.
func _castle_dress(cp: RefCounted) -> void:
	var h := 34.0
	var stone := CP.blocks(Color(0.6, 0.56, 0.5), Color(0.5, 0.47, 0.43), Color(0.34, 0.32, 0.3), Vector2(1.6, 0.8), 0.05)
	var dark := _mat(Color(0.08, 0.07, 0.07), 0.9)
	var exit_dir := (tower_exit - TOWER)
	var exit_a := atan2(exit_dir.z, exit_dir.x)
	var door_a := atan2(HELIX_R, sqrt(TOWER_R * TOWER_R - HELIX_R * HELIX_R))
	# The corbel ring and the battlement ring a little proud of the wall.
	var segs := 40
	for i in segs:
		var a := TAU * (float(i) + 0.5) / segs
		var basis := Basis(Vector3.UP, -a + PI * 0.5)
		var pos := TOWER + Vector3(cos(a), 0, sin(a)) * (TOWER_R + 1.0)
		var w := TAU * (TOWER_R + 1.0) / segs + 0.3
		cp.part(CP.box(Vector3(w, 1.4, 1.2)), stone, Transform3D(basis, pos + Vector3(0, h - 0.4, 0)))
		if i % 2 == 0:
			cp.part(CP.box(Vector3(0.7, 0.9, 0.8)), stone, Transform3D(basis, pos + Vector3(0, h - 1.5, 0)))
	# Arched windows, three rows, clear of the door and the exit.
	for row in 3:
		var y := 12.0 + row * 7.0
		for i in 10:
			var a := TAU * (float(i) + 0.25 * row) / 10.0
			if absf(wrapf(a - door_a, -PI, PI)) < 0.5 or absf(wrapf(a - exit_a, -PI, PI)) < 0.45:
				continue
			var basis := Basis(Vector3.UP, -a + PI * 0.5)
			var pos := TOWER + Vector3(cos(a), 0, sin(a)) * (TOWER_R + 1.22)
			cp.part(CP.box(Vector3(1.6, 2.4, 0.1)), dark, Transform3D(basis, pos + Vector3(0, y, 0)))
			cp.part(CP.cyl(0.8, 0.1, 0.8, 10), dark, Transform3D(basis * Basis(Vector3.RIGHT, PI * 0.5), pos + Vector3(0, y + 1.2, 0)))
			cp.part(CP.box(Vector3(2.2, 0.3, 0.4)), stone, Transform3D(basis, pos + Vector3(0, y - 1.3, 0)))
	# A low crenellated ring wall round the plaza edge (not across roads).
	var rr := TOWER_R + 26.0
	var n := 72
	for i in n:
		var a := TAU * (float(i) + 0.5) / n
		var q := TOWER + Vector3(cos(a), 0, sin(a)) * rr
		if _road_clear(q.x, q.z) < 2.0:
			continue
		var basis := Basis(Vector3.UP, -a + PI * 0.5)
		var gy := _ground_at(q.x, q.z)
		var top := maxf(TOWER.y + 1.4, gy + 1.4)
		var hh := top - (gy - 2.0)
		cp.part(CP.box(Vector3(TAU * rr / n + 0.2, hh, 1.4)), stone, Transform3D(basis, Vector3(q.x, gy - 2.0 + hh * 0.5, q.z)))
		if i % 2 == 0:
			cp.part(CP.box(Vector3(1.4, 0.9, 1.5)), stone, Transform3D(basis, Vector3(q.x, top + 0.45, q.z)))
	# The pennant: a long red triangle off the flagpole.
	var pen := PrismMesh.new()
	pen.size = Vector3(3.0, 6.0, 0.08)
	pen.left_to_right = 0.5
	cp.part(pen, _mat(Color(0.9, 0.15, 0.12), 0.8), Transform3D(Basis(Vector3.BACK, -PI * 0.5), TOWER + Vector3(3.2, h + 10.5, 0)))


## Little wooden docks and rowboats round the lake shore.
func _docks(cp: RefCounted, wood: Material) -> void:
	var planks := _mat(Color(0.55, 0.4, 0.26), 0.85)
	var boat_cols := [Color(0.85, 0.2, 0.15), Color(0.2, 0.45, 0.8), Color(0.95, 0.95, 0.9), Color(0.25, 0.6, 0.35)]
	var made := 0
	for i in 16:
		if made >= 6:
			break
		var a := TAU * i / 16.0 + 0.2
		var dir := Vector3(cos(a), 0, sin(a))
		var shore := Vector3(LAKE_C.x, 0, LAKE_C.y) + dir * (LAKE_R - 24.0)
		if _road_clear(shore.x, shore.z) < 20.0:
			continue
		var tip := Vector3(LAKE_C.x, 0, LAKE_C.y) + dir * (LAKE_R - 46.0)
		if Vector2(tip.x, tip.z).distance_to(ISLAND_C) < ISLAND_R + 20.0:
			continue
		var b := Basis.looking_at(-dir, Vector3.UP)
		var mid := (shore + tip) * 0.5
		cp.part(CP.box(Vector3(4.0, 0.3, shore.distance_to(tip))), planks, Transform3D(b, Vector3(mid.x, -0.7, mid.z)))
		var t := 0.0
		while t <= 1.0:
			var q := shore.lerp(tip, t)
			for sd: float in [-1.0, 1.0]:
				cp.part(CP.cyl(0.2, 3.0, 0.2, 6), wood, Transform3D(Basis.IDENTITY, Vector3(q.x, -1.8, q.z) + b.x * sd * 1.8))
			t += 0.2
		var bp := tip + b.x * 4.0 - dir * 2.0
		var hull := CP.cyl(1.0, 4.4, 1.0, 10)
		var bb := b * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(1.0, 1.0, 0.45))
		cp.part(hull, _mat(boat_cols[made % boat_cols.size()], 0.6), Transform3D(bb, Vector3(bp.x, -1.25, bp.z)))
		cp.part(CP.box(Vector3(1.8, 0.1, 3.8)), planks, Transform3D(b, Vector3(bp.x, -1.05, bp.z)))
		made += 1
