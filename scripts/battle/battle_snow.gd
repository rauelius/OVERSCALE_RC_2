extends Node3D
## Flurry Ridge's snowfall (Oct 11, Rauel): light from the start, then
## after 1:22 it gets heavier and heavier, thicker the longer the round
## goes. A box of falling flakes kept over the active camera (the flakes
## themselves stay in the world, so driving through them reads as speed).

const LIGHT := 0.12          # share of the flakes before 1:22
const HEAVY_FROM := 82.0     # seconds
const FULL_AFTER := 150.0    # seconds after that to reach the full storm

var _p: GPUParticles3D
var _t := 0.0


func _ready() -> void:
	_p = GPUParticles3D.new()
	_p.amount = 7000
	_p.lifetime = 7.0
	_p.preprocess = 7.0
	_p.local_coords = false
	_p.visibility_aabb = AABB(Vector3(-60, -40, -60), Vector3(120, 80, 120))
	_p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(45, 2, 45)
	pm.direction = Vector3(0.15, -1, 0.05)
	pm.spread = 12.0
	pm.initial_velocity_min = 2.0
	pm.initial_velocity_max = 3.5
	pm.gravity = Vector3(0.4, -1.2, 0.2)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.turbulence_noise_scale = 6.0
	pm.scale_min = 0.6
	pm.scale_max = 1.4
	_p.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.09, 0.09)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1, 1, 1, 0.9)
	var t := VFX.tex("smoke_puff")
	if t:
		m.albedo_texture = t   # (a soft round flake)
	q.material = m
	_p.draw_pass_1 = q
	_p.amount_ratio = LIGHT
	add_child(_p)


func _process(delta: float) -> void:
	_t += delta
	var cam := get_viewport().get_camera_3d()
	if cam:
		_p.global_position = cam.global_position + Vector3.UP * 16.0
	var k := clampf((_t - HEAVY_FROM) / FULL_AFTER, 0.0, 1.0)
	_p.amount_ratio = lerpf(LIGHT, 1.0, k * k * (3.0 - 2.0 * k)) if _t > HEAVY_FROM else LIGHT
