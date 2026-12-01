class_name MegaBoostFx
extends Node3D
## (Nov 29, Rauel) Mega-boost's look on the car, like a jet breaking the sound
## barrier: a white vapor cone round the car (a burst, then a faint cone that
## stays while it lasts) and one shock ring bursting out at the start, plus
## the Sonic Boom sound (music dipped 2 s). Code-made, no art files.
## Every screen sees the cone and ring (split screen, online); only the
## player's own camera and HUD bend (chase_camera.gd, hud.gd).

const SOUND := "res://assets/sfx/sonic_boom.mp3"
## The file starts with 0.9 s of silence: skipped so the boom lands at once.
const SOUND_SKIP := 0.9
const SOUND_FADE := 0.4
## Cone: the burst's strength, how long it takes to settle, the faint level
## (Nov 29, Rauel Q26/Q27: strong but misty, then wisps you notice).
## (Dec 1, Rauel Q3-Q5) The boom is one thick puff, like a real jet's: full
## for 1.5 s, then it fades over 1 s and is gone (no cone left behind; the
## camera's pull-away and fisheye carry the rest of the run).
const BURST_ALPHA := 1.35
const BURST_TIME := 1.5
const BURST_FADE := 1.0
const RING_ALPHA := 0.75
## Ring: grows to RING_LENGTHS car lengths across over RING_TIME.
const RING_TIME := 0.5
const RING_LENGTHS := 4.0

var _car: RCCar
var _len := 1.0
## (Nov 29, Rauel Q25-Q29, Q39) The vapor cone and the shock ring are made of
## soft white puffs that always face the camera (like Dudleytown's fog),
## not a solid shape: ragged drifting edges, no hard lines.
const CONE_PUFFS := 56
const RING_PUFFS := 28
var _cone: MultiMeshInstance3D
var _cone_mat: ShaderMaterial
var _ring: MultiMeshInstance3D
var _ring_mat: ShaderMaterial
var _cone_seed: Array[Vector3] = []   # per puff: start along (0-1), angle, size jitter
var _ring_seed: Array[Vector2] = []
var _sound: AudioStreamPlayer
var _on := false
var _t := 0.0          # since the start
var _alpha := 0.0
var _ring_t := -1.0
var _flow := 0.0


func setup(car: RCCar) -> void:
	_car = car
	set_meta("car_fx", true)   # (the bubble shield ignores it)
	_len = maxf(float(car.get("model_length")) if car.get("model_length") != null else 1.0, 0.4)
	var phone := false
	var S := car.get_node_or_null("/root/Settings")
	if S and S.has_method("phoneish"):
		phone = bool(S.call("phoneish"))
	var nc := CONE_PUFFS / (2 if phone else 1)
	var nr := RING_PUFFS / (2 if phone else 1)
	_cone_mat = _puff_material()
	_cone = _puff_mesh(nc, _cone_mat)
	add_child(_cone)
	for i in nc:
		_cone_seed.append(Vector3(float(i) / nc + randf() * 0.05, randf() * TAU, randf_range(0.8, 1.25)))
	_ring_mat = _puff_material()
	_ring = _puff_mesh(nr, _ring_mat)
	add_child(_ring)
	for i in nr:
		_ring_seed.append(Vector2(TAU * float(i) / nr + randf() * 0.15, randf_range(0.8, 1.2)))
	set_process(false)


func _puff_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader()
	m.set_shader_parameter("alpha", 0.0)
	return m


func _puff_mesh(n: int, mat: ShaderMaterial) -> MultiMeshInstance3D:
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = n
	for i in n:
		mm.set_instance_custom_data(i, Color(randf(), randf(), 0, 0))
		mm.set_instance_color(i, Color(1, 1, 1, 0))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visible = false
	# (Big enough not to be culled while puffs drift.)
	mi.custom_aabb = AABB(Vector3.ONE * -_len * 4.0, Vector3.ONE * _len * 8.0)
	return mi


## Mega-boost begins: the burst, the ring and (on this computer's own cars)
## the sound. Remote cars online show the look only (with_sound false).
func start(with_sound: bool) -> void:
	_on = true
	_t = 0.0
	_ring_t = 0.0
	_cone.visible = true
	_ring.visible = true
	set_process(true)
	if with_sound:
		_play_sound()


## Mega-boost is over: the cone fades out, the sound fades fast.
func stop() -> void:
	_on = false
	if _sound and _sound.playing:
		var tw := create_tween()
		tw.tween_property(_sound, "volume_db", -60.0, SOUND_FADE)
		tw.tween_callback(_sound.stop)


func _process(delta: float) -> void:
	_t += delta
	if _on:
		_alpha = BURST_ALPHA * (1.0 - clampf((_t - BURST_TIME) / BURST_FADE, 0.0, 1.0))
	else:
		_alpha = move_toward(_alpha, 0.0, delta * BURST_ALPHA / 0.4)   # (ended early: gone in 0.4 s)
	_cone_mat.set_shader_parameter("alpha", _alpha)
	_cone.visible = _alpha > 0.005
	if _cone.visible:
		_place_cone(delta)
	if _ring_t >= 0.0:
		_ring_t += delta
		var k := clampf(_ring_t / RING_TIME, 0.0, 1.0)
		_ring_mat.set_shader_parameter("alpha", (1.0 - k * k) * RING_ALPHA)
		_place_ring(k)
		if k >= 1.0:
			_ring_t = -1.0
			_ring.visible = false
	if not _on and _alpha <= 0.005 and _ring_t < 0.0:
		set_process(false)


## The cone's puffs drift from just ahead of the middle to the tail, round
## the body, wider and bigger toward the tail; it flares a little wider
## during the burst. (Nose toward -Z.)
func _place_cone(delta: float) -> void:
	_flow += delta * (1.4 if _on else 0.8)
	var flare := 1.0 + 0.25 * (1.0 - clampf(_t / (BURST_TIME + BURST_FADE), 0.0, 1.0)) if _on else 1.0
	var mm := _cone.multimesh
	var L := _len
	for i in _cone_seed.size():
		var sd := _cone_seed[i]
		var u := fposmod(sd.x + _flow * 0.55, 1.0)
		var z := lerpf(-0.35, 0.55, u) * L
		var r := lerpf(0.22, 0.75, u) * L * flare
		var ang := sd.y + _flow * 0.35
		# (Above the road: the lower part of the ring is squashed up.)
		var p := Vector3(cos(ang) * r, maxf(L * 0.2 + sin(ang) * r * 0.75, L * 0.08), z)
		var size := lerpf(0.28, 0.6, u) * L * sd.z
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), p))
		# Fades in past the narrow end and out toward the tail.
		var a := smoothstep(0.0, 0.25, u) * (1.0 - smoothstep(0.6, 1.0, u))
		mm.set_instance_color(i, Color(1, 1, 1, a))


## The shock ring: puffs on a ring across the direction of travel, growing
## to RING_LENGTHS car lengths across.
func _place_ring(k: float) -> void:
	var mm := _ring.multimesh
	var r := lerpf(_len * 0.6, _len * RING_LENGTHS * 0.5, 1.0 - pow(1.0 - k, 2.0))
	for i in _ring_seed.size():
		var sd := _ring_seed[i]
		var p := Vector3(cos(sd.x) * r, maxf(_len * 0.2 + sin(sd.x) * r * 0.6, _len * 0.08), 0.0)
		var size := _len * lerpf(0.35, 0.7, k) * sd.y
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), p))
		mm.set_instance_color(i, Color(1, 1, 1, 1))


func _play_sound() -> void:
	if not ResourceLoader.exists(SOUND):
		return
	if _sound == null:
		_sound = AudioStreamPlayer.new()
		_sound.bus = "SFX"
		_sound.stream = load(SOUND)
		add_child(_sound)
	_sound.volume_db = 0.0
	_sound.play(SOUND_SKIP)
	var music := get_node_or_null("/root/Music")
	if music and music.has_method("duck"):
		music.call("duck", 2.0)


static var _shared: Shader
static func _shader() -> Shader:
	if _shared == null:
		_shared = Shader.new()
		_shared.code = """
shader_type spatial;
// (Nov 29, Rauel Q25: the cone was 'very noticeably a translucent polygon')
// A soft vapor puff, like the fog in Dudleytown: a quad that always faces
// the camera, round and soft with drifting wisps, fading where it cuts into
// the road and when the camera is close. Many overlap into the cone.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix, fog_disabled;
uniform float alpha = 0.0;
uniform float soft = 0.3;
uniform float near_fade = 1.6;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
varying float seed;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() {
	seed = INSTANCE_CUSTOM.x;
	// Face the camera, keeping the puff's size.
	float sc = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * sc, INV_VIEW_MATRIX[1] * sc, INV_VIEW_MATRIX[2] * sc, MODEL_MATRIX[3]);
	MODELVIEW_NORMAL_MATRIX = mat3(MODELVIEW_MATRIX);
}
void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	vec2 q = c * 1.6 + vec2(seed * 13.0 + TIME * 0.5, seed * 7.0 - TIME * 0.3);
	float n = noise(q) * 0.55 + noise(q * 2.3 + 5.0) * 0.3 + noise(q * 5.1 + 9.0) * 0.15;
	float r = length(c) + (n - 0.5) * 0.5;
	float blob = 1.0 - smoothstep(0.05, 0.8, r);
	float wisps = smoothstep(0.2, 0.85, n);
	float d = texture(depth_tex, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 sp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d * 2.0 - 1.0, 1.0);
#else
	vec4 sp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
#endif
	float scene_z = -sp.z / sp.w;
	float edge = clamp((scene_z + VERTEX.z) / soft, 0.0, 1.0);
	float near = smoothstep(near_fade * 0.4, near_fade, -VERTEX.z);
	ALBEDO = vec3(0.95, 0.97, 1.0) * (0.92 + 0.1 * n);
	ALPHA = clamp(alpha * COLOR.a * blob * (0.55 + 0.6 * wisps) * edge * near * 1.5, 0.0, 0.9);
}
"""
	return _shared
