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
## Cone: the burst's strength, how long it takes to settle, the faint level.
const BURST_ALPHA := 0.95
const BURST_TIME := 1.0
const FAINT_ALPHA := 0.15
## Ring: grows to RING_LENGTHS car lengths across over RING_TIME.
const RING_TIME := 0.5
const RING_LENGTHS := 4.0

var _car: RCCar
var _len := 1.0
var _cone: MeshInstance3D
var _cone_mat: ShaderMaterial
var _ring: MeshInstance3D
var _ring_mat: ShaderMaterial
var _sound: AudioStreamPlayer
var _on := false
var _t := 0.0          # since the start
var _alpha := 0.0
var _ring_t := -1.0


func setup(car: RCCar) -> void:
	_car = car
	set_meta("car_fx", true)   # (the bubble shield ignores it)
	_len = maxf(float(car.get("model_length")) if car.get("model_length") != null else 1.0, 0.4)
	var shader := _shader()
	# The vapor cone: open both ends, narrow just ahead of the middle, wide at
	# the tail, round the car's body (nose toward -Z).
	var cm := CylinderMesh.new()
	cm.top_radius = _len * 0.22
	cm.bottom_radius = _len * 0.75
	cm.height = _len * 0.9
	cm.cap_top = false
	cm.cap_bottom = false
	cm.radial_segments = 40
	cm.rings = 6
	_cone = MeshInstance3D.new()
	_cone.mesh = cm
	_cone_mat = ShaderMaterial.new()
	_cone_mat.shader = shader
	_cone_mat.set_shader_parameter("alpha", 0.0)
	_cone_mat.set_shader_parameter("cone", 1.0)
	_cone.material_override = _cone_mat
	_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Cylinder's +Y (its top) turned to point at the nose (-Z).
	_cone.rotation = Vector3(-PI * 0.5, 0.0, 0.0)
	_cone.position = Vector3(0.0, _len * 0.15, _len * 0.1)
	_cone.visible = false
	add_child(_cone)
	# The shock ring: a thin ring standing across the direction of travel.
	var tm := TorusMesh.new()
	tm.inner_radius = 0.86
	tm.outer_radius = 1.0
	tm.rings = 48
	tm.ring_segments = 8
	_ring = MeshInstance3D.new()
	_ring.mesh = tm
	_ring_mat = ShaderMaterial.new()
	_ring_mat.shader = shader
	_ring_mat.set_shader_parameter("alpha", 0.0)
	_ring_mat.set_shader_parameter("cone", 0.0)
	_ring.material_override = _ring_mat
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ring.rotation = Vector3(PI * 0.5, 0.0, 0.0)
	_ring.position = Vector3(0.0, _len * 0.15, 0.0)
	_ring.visible = false
	add_child(_ring)
	set_process(false)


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
	var want := 0.0
	if _on:
		want = lerpf(BURST_ALPHA, FAINT_ALPHA, clampf(_t / BURST_TIME, 0.0, 1.0))
		_alpha = want if _t <= BURST_TIME + 0.05 else move_toward(_alpha, want, delta)
	else:
		_alpha = move_toward(_alpha, 0.0, delta / 0.4 * FAINT_ALPHA * 2.0 + delta)
	_cone_mat.set_shader_parameter("alpha", _alpha)
	_cone_mat.set_shader_parameter("time_off", _t)
	# The cone flares a little wider during the burst.
	var flare := 1.0 + 0.25 * (1.0 - clampf(_t / BURST_TIME, 0.0, 1.0)) if _on else 1.0
	_cone.scale = Vector3(flare, 1.0, flare)
	_cone.visible = _alpha > 0.005
	if _ring_t >= 0.0:
		_ring_t += delta
		var k := clampf(_ring_t / RING_TIME, 0.0, 1.0)
		var r := lerpf(_len * 0.6, _len * RING_LENGTHS * 0.5, 1.0 - pow(1.0 - k, 2.0))
		_ring.scale = Vector3(r, r * 0.6, r)
		_ring_mat.set_shader_parameter("alpha", 1.0 - k * k)
		if k >= 1.0:
			_ring_t = -1.0
			_ring.visible = false
	if not _on and _alpha <= 0.005 and _ring_t < 0.0:
		set_process(false)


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
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix, shadows_disabled;
uniform float alpha = 0.0;
uniform float cone = 1.0;      // 1: the vapor cone (fades along its length), 0: the ring
uniform float time_off = 0.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	// Soft at the edges seen side-on, misty streaks along the flow.
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.5);
	float mist = 0.75 + 0.25 * noise(vec2(UV.x * 18.0, UV.y * 4.0 - time_off * 6.0));
	float along = cone > 0.5 ? smoothstep(0.0, 0.25, UV.y) * (1.0 - smoothstep(0.55, 1.0, UV.y)) : 1.0;
	ALBEDO = vec3(0.95, 0.97, 1.0);
	ALPHA = clamp(alpha * mist * along * mix(0.6, 1.0, rim) * 1.2, 0.0, 1.0);
}
"""
	return _shared
