class_name RhythmHighway
extends Control
## The note highway (Oct 16, 2026 redesign): a 3D road tilting away from the
## player, drawn in its own transparent SubViewport so whatever is behind it
## (the backdrop now, racing footage later) shows round it.
##
## The neck is calm and dark (Rauel, Oct 16: the road look was too busy):
## thin lane dividers, a soft glow of each lane's colour near the frets,
## beat lines, slim glowing side rails that brighten with the multiplier, a
## thin hit line, and a faint tint from the song's place (RhythmSurface).
## A picture can replace the neck: assets/rhythm/highways/<song id>.png or
## default.png (RhythmSurface.highway_image), tiled along the road.
## Everything is unshaded, so it looks the same on every PC. Notes are little toy wheels in the lane
## colours (one MultiMesh, so a busy song costs one draw call); boost-phrase
## notes are silver with a cyan glow. Five fret buttons sit on the hit line
## and light up when held; a hit throws a ring and sparks.
##
## Everything moves with the song clock: the game sets `now` every frame,
## and both the notes and the road surface are placed from it.

const LANE_W := 1.0           # world units per lane
const LENGTH := 24.0          # how far the road runs away from the hit line
const NEAR := 1.4             # road past the hit line, toward the camera
const ROAD_M := 2.6           # road-shader metres per world unit
const MAX_GEMS := 96
const CAMERA_POS := Vector3(0, 5.2, 6.4)
const CAMERA_LOOK := Vector3(0, 0, -7.0)
const CAMERA_FOV := 44.0
const MAX_BEATS := 32
const GEM_Y := 0.09
const RING_TIME := 0.28
const GRADE_COLORS := {"perfect": Color(1.0, 0.86, 0.3), "great": Color(0.45, 1.0, 0.6), "good": Color(0.55, 0.8, 1.0)}

const NECK_SHADER := preload("res://assets/rhythm/shaders/rhythm_neck.gdshader")
const RAIL_SHADER := preload("res://assets/rhythm/shaders/rhythm_rail.gdshader")
const GEM_SHADER := preload("res://assets/rhythm/shaders/rhythm_gem.gdshader")
const GLOW_SHADER := preload("res://assets/rhythm/shaders/rhythm_glow.gdshader")
const RAIL_COLOR := Color(1.0, 0.5, 0.15)
const BOOST_COLOR := Color(0.35, 0.8, 1.0)
const FADE_SHADER := preload("res://assets/rhythm/shaders/rhythm_fade.gdshader")

## World units per second the notes travel (the highway's scroll speed).
var speed := 9.5
## Song time to draw (set by the game every frame).
var now := 0.0
var chart: RhythmChart
var judge: RhythmJudge
## Lanes held down right now (the game sets these).
var held := PackedByteArray([0, 0, 0, 0, 0])
var show_key_hints := true

var viewport: SubViewport
var camera: Camera3D
var _world: Node3D
var _picture: TextureRect
var _road: MeshInstance3D
var _road_mesh := ImmediateMesh.new()
var _road_mat: ShaderMaterial
var _rail_mats: Array[ShaderMaterial] = []
var _gems: MultiMeshInstance3D
var _beats: MultiMeshInstance3D
var _fret_mats: Array[ShaderMaterial] = []
var _frets: Array[MeshInstance3D] = []
var _ring_mats: Array[ShaderMaterial] = []
var _ring_left := PackedFloat32Array([0, 0, 0, 0, 0])
var _sparks: Array[GPUParticles3D] = []
var _boost_mat: ShaderMaterial
var _hitline_mat: ShaderMaterial
var _gem_mat: ShaderMaterial
var _boost_amount := 0.0
var _boost_on := false
var _glow := 0.0
var _first := 0
var _font: Font
var _hints: Control


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = PRUI.font("heavy")
	viewport = SubViewport.new()
	viewport.transparent_bg = true
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	# Everything in here moves every frame, not on physics ticks, so the
	# project's physics interpolation must stay off: with it on, notes that
	# changed places in the MultiMesh (after a hit) were drawn blended between
	# their old and new spots for a frame, flashing ghost notes on the
	# highway (Rauel's Oct 16 video).
	viewport.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(viewport)
	_picture = TextureRect.new()
	_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_picture.stretch_mode = TextureRect.STRETCH_SCALE
	# (Oct 17, Rauel: on a screen bigger than 1600 x 900 the highway sat far
	# right. The texture is rendered at the screen's real pixel size, and a
	# TextureRect keeps at least its texture's size by default, so it grew
	# past the screen from the top-left corner. It must fit the rect.)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.texture = viewport.get_texture()
	var fade := ShaderMaterial.new()
	fade.shader = FADE_SHADER
	_picture.material = fade
	add_child(_picture)
	_hints = Control.new()
	_hints.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hints.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hints.draw.connect(_draw_hints)
	add_child(_hints)
	_build_world()
	resized.connect(_fit_viewport)
	_fit_viewport()


## `surface` is RhythmSurface.for_song(...).
func setup(c: RhythmChart, j: RhythmJudge, surface: Dictionary = {}) -> void:
	chart = c
	judge = j
	_first = 0
	_set_surface(surface if not surface.is_empty() else RhythmSurface.for_song(c.song if c else ""))


func press(lane: int) -> void:
	_frets[lane].position.y = 0.02


func hit(lane: int, grade: String, boost_note := false) -> void:
	_ring_left[lane] = RING_TIME
	var col: Color = GRADE_COLORS.get(grade, Color.WHITE)
	_ring_mats[lane].set_shader_parameter("color", Color(0.85, 0.95, 1.0) if boost_note else RhythmSession.LANE_COLORS[lane].lerp(col, 0.35))
	_sparks[lane].restart()


## A little shake (Oct 23, Rauel: boost shakes the highway, with thunder).
var _shake := 0.0

func shake(strength: float) -> void:
	_shake = clampf(_shake + strength, 0.0, 1.0)


## The multiplier (1-4, before boost) lights the kerbs; boost floods the road.
func set_meter(base_multiplier: int, boost_active: bool) -> void:
	_glow = 0.0 if base_multiplier <= 1 else 0.3 * (base_multiplier - 1)
	_boost_on = boost_active


## Screen position of a lane's fret (for HUD placement).
func fret_screen_pos(lane: int) -> Vector2:
	if camera == null or not is_inside_tree():
		return Vector2.ZERO
	var point := Vector3(_lane_x(lane), 0.0, 0.0)
	# (Before the viewport's first frame the camera has no projection yet.)
	if not camera.is_position_in_frustum(point):
		return Vector2.ZERO
	var p := camera.unproject_position(point)
	return p / Vector2(viewport.size) * size


## Render the highway at the screen's real pixel size (sharp on big screens).
func _fit_viewport() -> void:
	var px := Vector2i((size * get_viewport().get_final_transform().get_scale()).round())
	px = Vector2i(maxi(px.x, 64), maxi(px.y, 64))
	if viewport.size != px:
		viewport.size = px


static func _lane_x(lane: int) -> float:
	return (lane - 2) * LANE_W


# --- Building the 3D highway -----------------------------------------------

func _build_world() -> void:
	_world = Node3D.new()
	viewport.add_child(_world)
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.75, 0.75, 0.82)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	we.environment = env
	_world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, 20, 0)
	sun.light_energy = 1.1
	_world.add_child(sun)

	camera = Camera3D.new()
	camera.fov = CAMERA_FOV
	_world.add_child(camera)
	camera.look_at_from_position(CAMERA_POS, CAMERA_LOOK)
	camera.current = true

	_road = MeshInstance3D.new()
	_road.mesh = _road_mesh
	_world.add_child(_road)

	# Slim rails along both edges.
	var rail_mesh := BoxMesh.new()
	rail_mesh.size = Vector3(0.07, 0.03, LENGTH + NEAR)
	for side in [-1.0, 1.0]:
		var k := MeshInstance3D.new()
		k.mesh = rail_mesh
		var m := ShaderMaterial.new()
		m.shader = RAIL_SHADER
		m.set_shader_parameter("line_color", RAIL_COLOR)
		k.material_override = m
		k.position = Vector3(side * (2.5 * LANE_W + 0.035), 0.015, (NEAR - LENGTH) * 0.5)
		k.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_rail_mats.append(m)
		_world.add_child(k)

	# Beat lines.
	var beat_mesh := QuadMesh.new()
	beat_mesh.size = Vector2(5.0 * LANE_W, 0.05)
	beat_mesh.orientation = PlaneMesh.FACE_Y
	var bmm := MultiMesh.new()
	bmm.transform_format = MultiMesh.TRANSFORM_3D
	bmm.use_custom_data = true
	bmm.instance_count = MAX_BEATS
	bmm.visible_instance_count = 0
	bmm.mesh = beat_mesh
	_beats = MultiMeshInstance3D.new()
	_beats.multimesh = bmm
	var bm := ShaderMaterial.new()
	bm.shader = GLOW_SHADER
	bm.set_shader_parameter("mode", 1)
	bm.set_shader_parameter("color", Color(1, 1, 1))
	bm.set_shader_parameter("amount", 0.55)
	_beats.material_override = bm
	_beats.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world.add_child(_beats)

	# Boost streaks over the road.
	var boost_mesh := QuadMesh.new()
	boost_mesh.size = Vector2(5.0 * LANE_W, LENGTH + NEAR)
	boost_mesh.orientation = PlaneMesh.FACE_Y
	var bq := MeshInstance3D.new()
	bq.mesh = boost_mesh
	_boost_mat = ShaderMaterial.new()
	_boost_mat.shader = GLOW_SHADER
	_boost_mat.set_shader_parameter("mode", 3)
	_boost_mat.set_shader_parameter("color", Color(0.35, 0.8, 1.0))
	_boost_mat.set_shader_parameter("amount", 0.0)
	bq.material_override = _boost_mat
	bq.position = Vector3(0, 0.02, (NEAR - LENGTH) * 0.5)
	bq.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_world.add_child(bq)

	# Hit line.
	var hl := MeshInstance3D.new()
	var hq := QuadMesh.new()
	hq.size = Vector2(5.0 * LANE_W + 0.24, 0.07)
	hq.orientation = PlaneMesh.FACE_Y
	hl.mesh = hq
	_hitline_mat = ShaderMaterial.new()
	_hitline_mat.shader = GLOW_SHADER
	_hitline_mat.set_shader_parameter("mode", 4)
	_hitline_mat.set_shader_parameter("color", Color(1, 1, 1))
	_hitline_mat.set_shader_parameter("amount", 0.55)
	hl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hl.material_override = _hitline_mat
	hl.position = Vector3(0, 0.015, 0)
	_world.add_child(hl)

	# Fret buttons, hit rings and sparks.
	var lane_cols := PackedColorArray()
	for c in RhythmSession.LANE_COLORS:
		lane_cols.append(c)
	var fret_mesh := CylinderMesh.new()
	fret_mesh.top_radius = 0.42
	fret_mesh.bottom_radius = 0.42
	fret_mesh.height = 0.1
	fret_mesh.radial_segments = 40
	fret_mesh.rings = 1
	var ring_mesh := QuadMesh.new()
	ring_mesh.size = Vector2(1.7, 1.7)
	ring_mesh.orientation = PlaneMesh.FACE_Y
	for lane in RhythmChart.LANES:
		var f := MeshInstance3D.new()
		f.mesh = fret_mesh
		var fm := ShaderMaterial.new()
		fm.shader = GEM_SHADER
		fm.set_shader_parameter("mode", 1)
		fm.set_shader_parameter("lane", lane)
		fm.set_shader_parameter("radius", 0.42)
		fm.set_shader_parameter("lane_colors", lane_cols)
		f.material_override = fm
		f.position = Vector3(_lane_x(lane), 0.06, 0.0)
		_world.add_child(f)
		_frets.append(f)
		_fret_mats.append(fm)

		var ring := MeshInstance3D.new()
		ring.mesh = ring_mesh
		var rm := ShaderMaterial.new()
		rm.shader = GLOW_SHADER
		rm.set_shader_parameter("mode", 2)
		rm.set_shader_parameter("progress", 1.0)
		rm.set_shader_parameter("color", RhythmSession.LANE_COLORS[lane])
		ring.material_override = rm
		ring.position = Vector3(_lane_x(lane), 0.14, 0.0)
		ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_world.add_child(ring)
		_ring_mats.append(rm)

		_sparks.append(_make_sparks(lane))

	# Notes.
	var gem_mesh := CylinderMesh.new()
	gem_mesh.top_radius = 0.40
	gem_mesh.bottom_radius = 0.40
	gem_mesh.height = 0.15
	gem_mesh.radial_segments = 32
	gem_mesh.rings = 1
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.instance_count = MAX_GEMS
	mm.visible_instance_count = 0
	mm.mesh = gem_mesh
	_gems = MultiMeshInstance3D.new()
	_gems.multimesh = mm
	_gem_mat = ShaderMaterial.new()
	_gem_mat.shader = GEM_SHADER
	_gem_mat.set_shader_parameter("mode", 0)
	_gem_mat.set_shader_parameter("radius", 0.40)
	_gem_mat.set_shader_parameter("lane_colors", lane_cols)
	_gems.material_override = _gem_mat
	_world.add_child(_gems)

	_set_surface(RhythmSurface.for_song(""))


func _make_sparks(lane: int) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 22
	p.lifetime = 0.45
	p.one_shot = true
	p.explosiveness = 1.0
	p.emitting = false
	p.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3(0, 1, 0.4)
	pm.spread = 55.0
	pm.initial_velocity_min = 2.5
	pm.initial_velocity_max = 5.5
	pm.gravity = Vector3(0, -14, 0)
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 1))
	ramp.set_color(1, Color(RhythmSession.LANE_COLORS[lane], 0.0))
	var gt := GradientTexture1D.new()
	gt.gradient = ramp
	pm.color_ramp = gt
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.16, 0.16)
	var sm := StandardMaterial3D.new()
	sm.albedo_texture = _spark_texture()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.vertex_color_use_as_albedo = true
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	quad.material = sm
	p.draw_pass_1 = quad
	p.position = Vector3(_lane_x(lane), 0.15, 0.0)
	_world.add_child(p)
	return p


static var _spark_tex: Texture2D

## A soft round dot for the sparks.
static func _spark_texture() -> Texture2D:
	if _spark_tex == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		g.add_point(0.35, Color(1, 1, 1, 0.9))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		t.width = 32
		t.height = 32
		_spark_tex = t
	return _spark_tex


func _set_surface(s: Dictionary) -> void:
	_road_mat = ShaderMaterial.new()
	_road_mat.shader = NECK_SHADER
	_road_mat.render_priority = -1
	var lane_cols := PackedColorArray()
	for c in RhythmSession.LANE_COLORS:
		lane_cols.append(c)
	_road_mat.set_shader_parameter("lane_colors", lane_cols)
	_road_mat.set_shader_parameter("tint", s.get("tint", Color(0.5, 0.5, 0.5)))
	var img: Texture2D = s.get("image", null)
	_road_mat.set_shader_parameter("has_image", img != null)
	if img:
		_road_mat.set_shader_parameter("image", img)
		# One copy of the picture covers the road's width at its own shape.
		var aspect := float(img.get_height()) / maxf(img.get_width(), 1.0)
		_road_mat.set_shader_parameter("image_metres", 5.0 * LANE_W * ROAD_M * aspect)


# --- Every frame ---------------------------------------------------------------

func _process(delta: float) -> void:
	_fit_viewport()   # cheap; catches window resizes and the first layout
	if camera and (_shake > 0.0 or camera.position != CAMERA_POS):
		_shake = maxf(_shake - delta * 1.1, 0.0)
		var k := _shake * _shake * 0.22
		var ms := Time.get_ticks_msec() * 0.001
		var jolt := Vector3(sin(ms * 53.0) + sin(ms * 31.0) * 0.5, sin(ms * 47.0 + 1.3) * 0.7, 0.0) * k
		camera.look_at_from_position(CAMERA_POS + jolt, CAMERA_LOOK + jolt * 0.4)
	var scroll := now * speed
	_update_road(scroll)
	_boost_amount = move_toward(_boost_amount, 1.0 if _boost_on else 0.0, delta * 3.0)
	var beat := 0.0
	if chart and chart.bpm > 0.0:
		var period := 60.0 / chart.bpm
		beat = pow(1.0 - fposmod(now - chart.first_beat, period) / period, 4.0)
	for m in _rail_mats:
		m.set_shader_parameter("glow", _glow + _boost_amount * 0.6)
		m.set_shader_parameter("beat", beat)
		m.set_shader_parameter("line_color", RAIL_COLOR.lerp(BOOST_COLOR, _boost_amount))
	_road_mat.set_shader_parameter("hit_m", scroll * ROAD_M)
	_road_mat.set_shader_parameter("boost", _boost_amount * 0.6)
	_boost_mat.set_shader_parameter("amount", _boost_amount * 0.7)
	_boost_mat.set_shader_parameter("scroll", scroll * 4.0)
	_hitline_mat.set_shader_parameter("color", Color.WHITE.lerp(BOOST_COLOR, _boost_amount))
	_gem_mat.set_shader_parameter("time", now)
	for lane in RhythmChart.LANES:
		var down := held[lane] != 0
		_fret_mats[lane].set_shader_parameter("lit", 1.0 if down else 0.0)
		_frets[lane].position.y = move_toward(_frets[lane].position.y, 0.025 if down else 0.06, delta * 1.5)
		if _ring_left[lane] > 0.0:
			_ring_left[lane] = maxf(_ring_left[lane] - delta, 0.0)
		_ring_mats[lane].set_shader_parameter("progress", 1.0 - _ring_left[lane] / RING_TIME)
	_update_beats()
	_update_gems()
	_hints.queue_redraw()


func _update_road(scroll: float) -> void:
	# One quad from the near edge to the far end; UV.y is road distance, so
	# the surface (lines, grain, planks) slides toward the player with the notes.
	var w := 5.0 * LANE_W
	var x0 := -w * 0.5
	var x1 := w * 0.5
	var zn := NEAR
	var zf := -LENGTH
	var dn := (scroll - zn) * ROAD_M
	var df := (scroll - zf) * ROAD_M
	var width_m := w * ROAD_M
	_road_mesh.clear_surfaces()
	_road_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES, _road_mat)
	var corners := [[x0, zn, 0.0, dn], [x1, zn, 1.0, dn], [x1, zf, 1.0, df], [x0, zf, 0.0, df]]
	for idx in [0, 1, 2, 0, 2, 3]:
		var v: Array = corners[idx]
		_road_mesh.surface_set_normal(Vector3.UP)
		_road_mesh.surface_set_tangent(Plane(1, 0, 0, 1))
		_road_mesh.surface_set_uv(Vector2(v[2], v[3]))
		_road_mesh.surface_set_uv2(Vector2(width_m, 0.0))
		_road_mesh.surface_add_vertex(Vector3(v[0], 0.0, v[1]))
	_road_mesh.surface_end()


func _update_beats() -> void:
	var mm := _beats.multimesh
	if chart == null or chart.bpm <= 0.0:
		mm.visible_instance_count = 0
		return
	var period := 60.0 / chart.bpm
	var ahead := LENGTH / speed
	var k := ceili((now - NEAR / speed - chart.first_beat) / period)
	var t := chart.first_beat + k * period
	var n := 0
	while t < now + ahead and n < MAX_BEATS:
		var z := -(t - now) * speed
		mm.set_instance_transform(n, Transform3D(Basis.IDENTITY, Vector3(0, 0.008, z)))
		var bar := posmod(k, 4) == 0
		mm.set_instance_custom_data(n, Color(0.55 if bar else 0.2, 0, 0, 0))
		n += 1
		k += 1
		t += period
	mm.visible_instance_count = n


func _update_gems() -> void:
	var mm := _gems.multimesh
	if chart == null:
		mm.visible_instance_count = 0
		return
	var notes := chart.notes
	var behind := NEAR / speed
	while _first < notes.size() and float(notes[_first].t) < now - behind:
		_first += 1
	var ahead := LENGTH / speed
	var n := 0
	for i in range(_first, notes.size()):
		var note: Dictionary = notes[i]
		var dt := float(note.t) - now
		if dt > ahead:
			break
		var st := judge.states[i] if judge else RhythmJudge.PENDING
		if st != RhythmJudge.PENDING and st != RhythmJudge.MISS:
			continue
		if n >= MAX_GEMS:
			break
		var lane := int(note.lane)
		mm.set_instance_transform(n, Transform3D(Basis.IDENTITY, Vector3(_lane_x(lane), GEM_Y, -dt * speed)))
		var state := 2.0 if st == RhythmJudge.MISS else (1.0 if judge and judge.is_boost_note(i) else 0.0)
		mm.set_instance_custom_data(n, Color(lane, state, 0, 0))
		n += 1
	mm.visible_instance_count = n


func _draw_hints() -> void:
	if not show_key_hints or camera == null:
		return
	for lane in RhythmChart.LANES:
		var p := fret_screen_pos(lane)
		var c := RhythmSession.LANE_COLORS[lane]
		_hints.draw_string(_font, p + Vector2(-60, 62), RhythmInput.KEY_NAMES[lane], HORIZONTAL_ALIGNMENT_CENTER, 120, 20, Color(1, 1, 1, 0.7))
		_hints.draw_string(_font, p + Vector2(-60, 86), RhythmInput.PAD_NAMES[lane], HORIZONTAL_ALIGNMENT_CENTER, 120, 18, Color(c, 0.85))
