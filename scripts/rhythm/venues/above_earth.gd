extends RhythmVenue
## Above the Earth (Nov 22, Rauel: design/nov22-lounge-stages.md Q21-Q23;
## it replaces the black-hole idea): a round stage floating in black space
## with glowing edges, stars all round, and the Finale's Earth big below,
## slowly turning. No crowd; meteors and satellites drift by.

const EARTH := "res://assets/finale/earth_map.jpg"
const CENTRE := Vector3(0.0, 0.0, -4.3)
const R := 5.0

var _earth: MeshInstance3D
var _rim_mat: StandardMaterial3D
var _under: OmniLight3D
var _meteors: Array = []      # [node, velocity]
var _sats: Array = []         # [node, velocity, spin]
var _rng := RandomNumberGenerator.new()


func _init() -> void:
	walkers = 0
	cheers = false   # (no crowd up here)
	strips = false
	truss = false
	haze = 0.0
	spot_height = 3.6
	for i in 6:
		var a := deg_to_rad(25.0 + i * 26.0)
		beam_spots.append(CENTRE + Vector3(cos(a) * (R - 0.35), RhythmStage3D.FLOOR_Y + 2.35, -sin(a) * (R - 0.35)))
	card_cam = [Vector3(0.0, 3.6, 5.2), Vector3(0.0, -0.4, -5.0)]
	_rng.seed = 2026


func build(stage: Node3D) -> void:
	st = stage
	_space()
	_earth_below()
	_platform()
	for i in 4:
		_meteors.append(_meteor(true))
	for i in 3:
		_sats.append(_satellite(true))


func update(delta: float, beat: float, mood: float, _hype: float, _playing: bool) -> void:
	_earth.rotation.y += delta * 0.012
	_rim_mat.emission_energy_multiplier = 2.0 + beat * (1.5 + mood * 3.0)
	_under.light_energy = 1.2 + beat * mood * 1.5
	for i in _meteors.size():
		var m: Array = _meteors[i]
		var n: Node3D = m[0]
		n.position += (m[1] as Vector3) * delta
		if n.position.length() > 420.0:
			n.queue_free()
			_meteors[i] = _meteor(false)
	for i in _sats.size():
		var s: Array = _sats[i]
		var n: Node3D = s[0]
		n.position += (s[1] as Vector3) * delta
		n.rotate_object_local(Vector3(0.3, 1.0, 0.2).normalized(), float(s[2]) * delta)
		if absf(n.position.x) > 120.0:
			n.queue_free()
			_sats[i] = _satellite(false)


# ------------------------------------------------------------ space
const STARS := """
shader_type sky;
// Black space full of stars, a faint band of the galaxy across it.
float hash(vec3 p) { return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
void sky() {
	vec3 d = normalize(EYEDIR);
	vec3 col = vec3(0.0);
	for (int k = 0; k < 2; k++) {
		float sc = k == 0 ? 220.0 : 520.0;
		vec3 c = floor(d * sc);
		float h = hash(c + float(k) * 17.0);
		float th = k == 0 ? 0.9975 : 0.9955;
		if (h > th) {
			vec3 f = fract(d * sc) - 0.5;
			float s = smoothstep(0.42, 0.0, length(f));
			float tw = 0.7 + 0.3 * sin(TIME * (1.0 + h * 5.0) + h * 40.0);
			vec3 tint = mix(vec3(0.75, 0.82, 1.0), vec3(1.0, 0.9, 0.75), fract(h * 91.0));
			col += tint * s * tw * (k == 0 ? 1.6 : 0.7);
		}
	}
	float band = exp(-pow(dot(d, normalize(vec3(0.35, 0.55, -0.75))) * 3.2, 2.0));
	col += vec3(0.12, 0.1, 0.18) * band * (0.6 + 0.4 * hash(floor(d * 60.0)));
	COLOR = col;
}
"""


func _space() -> void:
	var e := environment(Color.BLACK, Color(0.35, 0.38, 0.55), 0.45)
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = STARS
	sm.shader = sh
	var sky := Sky.new()
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.glow_intensity = 0.8
	e.glow_bloom = 0.12
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-30.0, 55.0, 0.0)
	sun.light_color = Color(1.0, 0.97, 0.92)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 30.0
	st.add_child(sun)


## The Finale's Earth (the same map), big and far below, turning.
func _earth_below() -> void:
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D map : source_color, filter_linear_mipmap;
void fragment() {
	float r = length(UV - 0.5);
	if (r > 0.49) { discard; }
	vec3 c = texture(map, UV).rgb;
	// A thin blue haze of air round the edge.
	c = mix(c, vec3(0.55, 0.72, 1.0), smoothstep(0.38, 0.49, r) * 0.45);
	ALBEDO = c;
}
"""
	m.shader = sh
	m.set_shader_parameter("map", load(EARTH))
	var plane := PlaneMesh.new()
	plane.size = Vector2(2300, 2300)
	_earth = mesh(plane, Vector3(60, -380, -820), m)
	_earth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ------------------------------------------------------------ the stage
func _platform() -> void:
	var y := RhythmStage3D.FLOOR_Y
	var top := mat("ae_top", Color(0.13, 0.14, 0.18), 0.35, 0.6)
	var body := mat("ae_body", Color(0.2, 0.21, 0.26), 0.4, 0.8)
	_rim_mat = mat("ae_rim", Color(0.3, 0.85, 1.0), 0.3, 0.0, 2.5)
	var glow2 := mat("ae_core", Color(0.75, 0.4, 1.0), 0.3, 0.0, 3.0)
	# The deck: a flat disc, then the underside tapering to a glowing core.
	cyl(R, 0.12, CENTRE + Vector3(0, y - 0.06, 0), top)
	cyl(R, 0.9, CENTRE + Vector3(0, y - 0.57, 0), body, R - 0.2)
	cyl(R - 0.2, 1.2, CENTRE + Vector3(0, y - 1.62, 0), body, 2.0)
	cyl(2.0, 0.3, CENTRE + Vector3(0, y - 2.37, 0), glow2, 1.4)
	# Rings of light round the edge and on the floor.
	_ring(CENTRE + Vector3(0, y - 0.02, 0), R, 0.06, _rim_mat)
	_ring(CENTRE + Vector3(0, y - 0.62, 0), R - 0.1, 0.05, _rim_mat)
	_ring(CENTRE + Vector3(0, y + 0.005, 0), R - 0.9, 0.025, glow2)
	# Light posts for the beams, round the back.
	var post := mat("ae_post", Color(0.25, 0.26, 0.3), 0.3, 0.8)
	for p: Vector3 in beam_spots:
		cyl(0.05, 2.3, Vector3(p.x, y + 1.15, p.z), post)
	_under = OmniLight3D.new()
	_under.position = CENTRE + Vector3(0, y - 3.0, 0)
	_under.light_color = Color(0.6, 0.45, 1.0)
	_under.omni_range = 9.0
	st.add_child(_under)


## A glowing ring (a thin torus) lying flat.
func _ring(at: Vector3, r: float, thick: float, m: Material) -> void:
	var t := TorusMesh.new()
	t.inner_radius = r - thick
	t.outer_radius = r + thick
	t.rings = 96
	t.ring_segments = 8
	var mi := mesh(t, at, m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# ------------------------------------------------------------ passers-by
## A meteor: a hot head and a long fading tail, crossing far off.
func _meteor(anywhere: bool) -> Array:
	var n := Node3D.new()
	var side := -1.0 if _rng.randf() < 0.5 else 1.0
	var start := Vector3(-side * _rng.randf_range(150.0, 300.0), _rng.randf_range(10.0, 120.0), -_rng.randf_range(120.0, 320.0))
	var vel := Vector3(side * _rng.randf_range(25.0, 60.0), -_rng.randf_range(2.0, 14.0), _rng.randf_range(-6.0, 6.0))
	if anywhere:
		start += vel * _rng.randf_range(0.0, 6.0)
	n.position = start
	st.add_child(n)
	var head := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = _rng.randf_range(0.8, 1.6)
	s.height = s.radius * 2.0
	head.mesh = s
	head.material_override = mat("ae_meteor", Color(1.0, 0.7, 0.35), 0.5, 0.0, 6.0)
	n.add_child(head)
	var tail := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = s.radius * 0.8
	c.bottom_radius = 0.0
	c.height = s.radius * 26.0
	tail.mesh = c
	var tm := mat("ae_tail", Color(1.0, 0.55, 0.3, 0.45), 0.5, 0.0, 3.0)
	tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tail.material_override = tm
	tail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(tail)
	# (The tail streams out behind: the cylinder's thin end away from the head.)
	var back := -vel.normalized()
	tail.basis = Basis(Quaternion(Vector3.DOWN, back))
	tail.position = back * c.height * 0.5
	return [n, vel]


## A satellite: a body, two blue solar wings, a dish; drifting and tumbling.
func _satellite(anywhere: bool) -> Array:
	var n := Node3D.new()
	var side := -1.0 if _rng.randf() < 0.5 else 1.0
	n.position = Vector3(-side * 110.0, _rng.randf_range(-6.0, 22.0), -_rng.randf_range(30.0, 90.0))
	var vel := Vector3(side * _rng.randf_range(2.5, 5.0), _rng.randf_range(-0.3, 0.3), 0)
	if anywhere:
		n.position.x += side * _rng.randf_range(20.0, 180.0)
	st.add_child(n)
	var gold := mat("ae_foil", Color(0.85, 0.65, 0.25), 0.3, 0.9)
	var panel := mat("ae_panel", Color(0.1, 0.2, 0.55), 0.2, 0.6)
	var grey := mat("ae_sat", Color(0.7, 0.7, 0.72), 0.4, 0.7)
	var k := _rng.randf_range(0.9, 1.6)
	for part in [[Vector3(1.2, 1.2, 1.6), Vector3.ZERO, gold], [Vector3(4.2, 0.06, 1.3), Vector3(-2.9, 0, 0), panel],
			[Vector3(4.2, 0.06, 1.3), Vector3(2.9, 0, 0), panel], [Vector3(0.8, 0.08, 0.08), Vector3(-0.8, 0, 0), grey],
			[Vector3(0.8, 0.08, 0.08), Vector3(0.8, 0, 0), grey]]:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = part[0] * k
		mi.mesh = b
		mi.material_override = part[2]
		mi.position = part[1] * k
		n.add_child(mi)
	var dish := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 0.7 * k
	dm.bottom_radius = 0.1 * k
	dm.height = 0.35 * k
	dish.mesh = dm
	dish.material_override = grey
	dish.position = Vector3(0, 0.9 * k, 0)
	n.add_child(dish)
	n.rotation = Vector3(_rng.randf() * TAU, _rng.randf() * TAU, 0)
	return [n, vel, _rng.randf_range(0.05, 0.2)]
