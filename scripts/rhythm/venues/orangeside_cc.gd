extends RhythmVenue
## Orangeside Community College (Nov 22, Rauel's photo 2; design/
## nov22-lounge-stages.md Q9-Q12): a white frame with a tall white arch, a
## blue shell inside, a stone back wall with two doors, low stone wings either
## side with carved plaques (Vice Dean on one, T-Henny on the other), a
## concrete stage, and rows of tan seats full of students. The Basher Park
## pose slide show is projected inside the blue shell behind the band: a new
## pose every 4 bars, Vice Dean and T-Henny taking turns.

const TREES := ["res://assets/openworld/trees/leafy_a.res", "res://assets/openworld/trees/leafy_b.res"]
const SLIDE := Vector3(0.0, 3.62, -6.84)   # the picture's centre, on the shell
const SLIDE_SIZE := 2.4
const BARS := 4
const STARS := ["vice_dean", "thenny"]

var _slide_mat: ShaderMaterial
var _slide := -1
var _fade := 1.0


func _init() -> void:
	walkers = 4
	ambience = "res://assets/sfx/park_loop.ogg"
	ambience_db = -26.0
	haze = 0.004
	truss = false
	spot_height = 6.25
	spot_z = -3.2
	beam_spots = []
	for i in 6:
		beam_spots.append(Vector3(-3.75 + i * 1.5, 5.75, -3.25))
	back_spots = [Vector3(-3.6, 2.6, -6.4), Vector3(3.6, 2.6, -6.4)]
	card_cam = [Vector3(0.0, 2.6, 9.0), Vector3(0.0, 3.0, -5.0)]
	_seat_layout()


func build(stage: Node3D) -> void:
	st = stage
	_sky()
	_ground()
	_shell()
	_wings()
	_seats()
	_campus()
	_slides()


func update(delta: float, _beat: float, _mood: float, _hype: float, _playing: bool) -> void:
	var bpm := 120.0
	var c = st.get("chart")
	if c:
		bpm = maxf(float(c.bpm), 1.0)
	var t: float = st.get("song_time")
	var k := maxi(int(floor(t * bpm / 60.0 / (4.0 * BARS))), 0)
	if k != _slide:
		_show_slide(k)
	if _fade < 1.0:
		_fade = minf(_fade + delta * 2.0, 1.0)
		_slide_mat.set_shader_parameter("fade", _fade)


# ------------------------------------------------------------ the day
func _sky() -> void:
	sky_environment(Color(0.28, 0.5, 0.85), Color(0.78, 0.86, 0.95), Color(0.2, 0.25, 0.15), Color(0.75, 0.78, 0.85), 0.75)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38.0, -28.0, 0.0)
	sun.light_color = Color(1.0, 0.95, 0.86)
	sun.light_energy = 1.1
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 50.0
	st.add_child(sun)


func _ground() -> void:
	var lawn := shader_mat("oc_lawn", "res://shaders/lawn.gdshader", {"grass_a": Color(0.36, 0.58, 0.2), "grass_b": Color(0.26, 0.46, 0.14), "stripe": 3.0})
	var plane := PlaneMesh.new()
	plane.size = Vector2(400, 400)
	mesh(plane, Vector3.ZERO, lawn)
	# The paved plaza in front of the stage, round to the seats.
	var pave := mat("oc_pave", Color(0.62, 0.61, 0.58), 0.9)
	box(Vector3(19.0, 0.04, 3.6), Vector3(0, 0.02, -1.2), pave)
	var ring := CylinderMesh.new()
	ring.top_radius = 6.2
	ring.bottom_radius = 6.2
	ring.height = 0.03
	ring.radial_segments = 48
	mesh(ring, Vector3(0, 0.015, -4.0), pave)


# ------------------------------------------------------------ the shell
func _shell() -> void:
	var stone := shader_mat("oc_stone", "res://shaders/stone_blocks.gdshader", {"stone_a": Color(0.7, 0.64, 0.55), "stone_b": Color(0.56, 0.52, 0.47), "joint": Color(0.42, 0.4, 0.37), "block": Vector2(0.42, 0.19), "joint_w": 0.025})
	var white := mat("oc_white", Color(0.88, 0.88, 0.86), 0.6)
	var blue := mat("oc_blue", Color(0.33, 0.52, 0.86), 0.8)
	var conc := mat("oc_slab", Color(0.56, 0.55, 0.53), 0.85)
	var y := RhythmStage3D.FLOOR_Y
	# The stage, with steps all along the front.
	box(Vector3(11.0, y, 4.5), Vector3(0, y * 0.5, -4.75), conc)
	box(Vector3(11.0, y * 0.66, 0.34), Vector3(0, y * 0.33, -2.33), conc)
	box(Vector3(11.0, y * 0.33, 0.34), Vector3(0, y * 0.165, -1.99), conc)
	# The stone back wall and its two doors.
	box(Vector3(11.0, 2.4, 0.4), Vector3(0, 1.2, -7.2), stone)
	var door := mat("oc_door", Color(0.5, 0.26, 0.18), 0.6)
	for x in [-1.0, 2.7]:
		box(Vector3(0.56, 1.25, 0.05), Vector3(x, y + 0.62, -6.98), door)
	# The blue shell: the back above the wall, the sides, the sloping ceiling.
	box(Vector3(10.6, 3.6, 0.1), Vector3(0, 4.2, -6.95), blue)
	for sx in [-1.0, 1.0]:
		box(Vector3(0.1, 5.6, 4.1), Vector3(sx * 5.3, 4.0, -4.95), blue)
	var ceil := BoxMesh.new()
	var drop := Vector2(4.1, 1.2)
	ceil.size = Vector3(10.6, 0.1, drop.length())
	var c := mesh(ceil, Vector3(0, 6.2, -4.95), blue)
	c.rotation.x = -atan2(drop.y, drop.x)   # (higher at the front)
	# Little round downlights in the ceiling.
	var can := mat("oc_can", Color(0.12, 0.12, 0.13), 0.5)
	for i in 5:
		for j in 2:
			var z := -5.9 + j * 1.6
			var cy := 6.2 + (z + 4.95) * (drop.y / drop.x) - 0.06
			cyl(0.09, 0.03, Vector3(-3.2 + i * 1.6, cy, z), can)
	# The white frame: two posts and the top beam, the shell's front.
	box(Vector3(0.6, 5.15, 0.7), Vector3(-5.6, 4.97, -3.0), white)
	box(Vector3(0.6, 5.15, 0.7), Vector3(5.6, 4.97, -3.0), white)
	box(Vector3(11.8, 0.7, 0.7), Vector3(0, 7.2, -3.0), white)
	box(Vector3(11.8, 0.7, 4.6), Vector3(0, 7.2, -5.0), white)
	# Speakers up in the top corners.
	var spk := mat("oc_speaker", Color(0.08, 0.08, 0.09), 0.6)
	box(Vector3(0.4, 0.5, 0.35), Vector3(-4.7, 6.3, -3.4), spk)
	box(Vector3(0.4, 0.5, 0.35), Vector3(4.7, 6.3, -3.4), spk)
	# The tall white arch, standing on the stone at each side.
	_arch(Vector3(0, 2.4, -2.7), 5.4, 4.5, 0.17, white)


## A round white tube bent into a tall half-ellipse.
func _arch(base: Vector3, rx: float, ry: float, r: float, m: Material) -> void:
	var sf := SurfaceTool.new()
	sf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 48
	var sides := 10
	var rings: Array = []
	for i in segs + 1:
		var a := PI * float(i) / segs
		var p := Vector3(cos(a) * rx, sin(a) * ry, 0)
		var tan := Vector3(-sin(a) * rx, cos(a) * ry, 0).normalized()
		var side := Vector3(0, 0, 1)
		var up := side.cross(tan).normalized()
		var ring: Array = []
		for k in sides:
			var b := TAU * float(k) / sides
			var n := (up * cos(b) + side * sin(b)).normalized()
			ring.append([p + n * r, n])
		rings.append(ring)
	for i in segs:
		for k in sides:
			var k2 := (k + 1) % sides
			var q := [rings[i][k], rings[i + 1][k], rings[i + 1][k2], rings[i][k], rings[i + 1][k2], rings[i][k2]]
			for v in q:
				sf.set_normal(v[1])
				sf.add_vertex(v[0])
	mesh(sf.commit(), base, m)


func _wings() -> void:
	var stone := shader_mat("oc_stone", "res://shaders/stone_blocks.gdshader")
	var cap := mat("oc_cap", Color(0.8, 0.79, 0.76), 0.8)
	for sx in [-1.0, 1.0]:
		box(Vector3(3.6, 3.1, 4.0), Vector3(sx * 7.7, 1.55, -5.3), stone)
		box(Vector3(3.76, 0.14, 4.16), Vector3(sx * 7.7, 3.17, -5.3), cap)
		# A low stone pier at the stage's front corner.
		box(Vector3(0.9, 2.4, 0.9), Vector3(sx * 5.6, 1.2, -2.6), stone)
	# The plaques: carved stone portraits on the wings' fronts (Q11).
	_plaque(Vector3(-7.7, 1.85, -3.29), STARS[0])
	_plaque(Vector3(7.7, 1.85, -3.29), STARS[1])


func _plaque(at: Vector3, who: String) -> void:
	var frame := mat("oc_plaque_frame", Color(0.76, 0.74, 0.7), 0.85)
	box(Vector3(1.16, 1.16, 0.06), at, frame)
	var sheet := ReactionArt.sheet("normal")
	var size := Vector2(sheet.get_width(), sheet.get_height())
	var p := ReactionArt.portrait(who, "normal")
	var side := minf(p.size.x, p.size.y) * 1.05
	var sq := Rect2(p.get_center() - Vector2(side, side) * 0.5, Vector2(side, side))
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/stone_relief.gdshader")
	m.set_shader_parameter("sheet", sheet)
	m.set_shader_parameter("stone", Color(0.6, 0.57, 0.51))
	m.set_shader_parameter("depth", 14.0)
	m.set_shader_parameter("rect", Vector4(sq.position.x / size.x, sq.position.y / size.y, sq.size.x / size.x, sq.size.y / size.y))
	var q := QuadMesh.new()
	q.size = Vector2(1.0, 1.0)
	mesh(q, at + Vector3(0, 0, 0.035), m)


# ------------------------------------------------------------ the seats
var _seat_at: Array = []


## Rows of seats in arcs round the stage, an aisle up the middle; students in
## most of them (sitting, so lower).
func _seat_layout() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1965
	for row in 12:
		var r := 6.6 + row * 0.62
		var span := 0.62
		var n := int(r * span * 2.0 / 0.44)
		for i in n:
			var a := -span + (float(i) + 0.5) * span * 2.0 / n
			var p := Vector3(sin(a) * r, 0, -4.0 + cos(a) * r)
			if absf(p.x) < 0.5:
				continue
			_seat_at.append([p, a])
			if rng.randf() < 0.62:
				crowd_watch.append(p + Vector3(0, 0.02, -0.05))
	crowd_spots = [Vector3(0, 0, 3.2), Vector3(0, 0, 6.5), Vector3(-7.5, 0, -1.2), Vector3(7.5, 0, -1.2), Vector3(0, 0, 9.0)]


func _seats() -> void:
	var sf := SurfaceTool.new()
	sf.begin(Mesh.PRIMITIVE_TRIANGLES)
	# One seat: a pan, a back leaning back, two legs; facing -z (the stage).
	for b in [[Vector3(0.38, 0.05, 0.34), Vector3(0, 0.25, 0.0), 0.0], [Vector3(0.38, 0.36, 0.05), Vector3(0, 0.45, 0.2), 0.18],
			[Vector3(0.04, 0.25, 0.04), Vector3(-0.17, 0.12, 0.05), 0.0], [Vector3(0.04, 0.25, 0.04), Vector3(0.17, 0.12, 0.05), 0.0]]:
		var bm := BoxMesh.new()
		bm.size = b[0]
		var xf := Transform3D(Basis(Vector3.RIGHT, b[2]), b[1])
		sf.append_from(bm, 0, xf)
	var seat := sf.commit()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = seat
	mm.instance_count = _seat_at.size()
	for i in _seat_at.size():
		var p: Vector3 = _seat_at[i][0]
		var a: float = _seat_at[i][1]
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, a), p))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat("oc_seat", Color(0.74, 0.6, 0.42), 0.6)
	st.add_child(mmi)
	# The rail along the right-hand aisle.
	var rail := mat("oc_rail", Color(0.2, 0.2, 0.22), 0.4, 0.7)
	for k in 7:
		var a := 0.66
		var r := 6.6 + k * 1.2
		cyl(0.03, 0.55, Vector3(sin(a) * r, 0.27, -4.0 + cos(a) * r), rail)


# ------------------------------------------------------------ the campus
func _campus() -> void:
	var leaf := vc_mat("oc_tree", 0.95)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for t in [[Vector3(-13.0, 0, -6.0), 9.0], [Vector3(-16.0, 0, 3.0), 11.0], [Vector3(13.5, 0, -7.0), 10.0], [Vector3(16.0, 0, 2.0), 12.0],
			[Vector3(-9.0, 0, -13.0), 10.0], [Vector3(9.5, 0, -14.0), 11.0], [Vector3(-2.0, 0, -16.0), 9.0], [Vector3(4.0, 0, -18.0), 10.0]]:
		var mi := mesh(load(TREES[rng.randi() % 2]), t[0], leaf)
		mi.scale = Vector3.ONE * float(t[1])
		mi.rotation.y = rng.randf() * TAU
	# College buildings beyond the trees: brick, rows of windows.
	var brick := mat("oc_brick", Color(0.58, 0.32, 0.24), 0.9)
	var glass := mat("oc_glass", Color(0.2, 0.28, 0.36), 0.2, 0.3)
	var trim := mat("oc_trim", Color(0.85, 0.84, 0.8), 0.8)
	for b in [[Vector3(-26, 0, -12), Vector3(14, 7, 9), 0.3], [Vector3(24, 0, -20), Vector3(16, 9, 10), -0.25], [Vector3(-4, 0, -34), Vector3(22, 8, 10), 0.0]]:
		var at: Vector3 = b[0]
		var sz: Vector3 = b[1]
		var rot: float = b[2]
		box(sz, at + Vector3(0, sz.y * 0.5, 0), brick, rot)
		box(Vector3(sz.x + 0.3, 0.4, sz.z + 0.3), at + Vector3(0, sz.y + 0.2, 0), trim, rot)
		var fwd := Vector3(sin(rot), 0, cos(rot))
		var right := Vector3(cos(rot), 0, -sin(rot))
		for fl in int(sz.y / 2.6):
			for w in int(sz.x / 2.0):
				var p := at + fwd * (sz.z * 0.5 + 0.03) + right * (-sz.x * 0.5 + 1.0 + w * 2.0) + Vector3(0, 1.4 + fl * 2.6, 0)
				box(Vector3(1.0, 1.3, 0.05), p, glass, rot)


# ------------------------------------------------------------ the slide show
func _slides() -> void:
	_slide_mat = ShaderMaterial.new()
	_slide_mat.shader = load("res://shaders/slide_projection.gdshader")
	var q := QuadMesh.new()
	q.size = Vector2(SLIDE_SIZE, SLIDE_SIZE)
	var mi := mesh(q, SLIDE, _slide_mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_show_slide(0)
	_fade = 1.0
	_slide_mat.set_shader_parameter("fade", 1.0)


## Slide k: Vice Dean and T-Henny taking turns, each going through poses 1-5.
static func slide_of(k: int) -> Array:
	return [STARS[k % 2], ReactionArt.POSES[(k / 2) % ReactionArt.POSES.size()]]


func _show_slide(k: int) -> void:
	var old: Array = slide_of(maxi(_slide, 0))
	var now: Array = slide_of(k)
	_slide_mat.set_shader_parameter("sheet_a", ReactionArt.sheet(old[1]))
	_slide_mat.set_shader_parameter("rect_a", _uv(old[0], old[1]))
	_slide_mat.set_shader_parameter("sheet_b", ReactionArt.sheet(now[1]))
	_slide_mat.set_shader_parameter("rect_b", _uv(now[0], now[1]))
	_slide_mat.set_shader_parameter("fade", 0.0)
	_fade = 0.0 if _slide >= 0 else 1.0
	_slide = k


static func _uv(who: String, pose: String) -> Vector4:
	var sheet := ReactionArt.sheet(pose)
	var size := Vector2(sheet.get_width(), sheet.get_height())
	var c := ReactionArt.cell(who, pose)
	return Vector4(c.position.x / size.x, c.position.y / size.y, c.size.x / size.x, c.size.y / size.y)
