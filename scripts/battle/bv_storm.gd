extends Node3D
## Hartford's night storm (Oct 11, Rauel: "the level should have been at
## night, with rain and randomly thunder and lightning"). The builder
## (tools/build_battle_hartford.gd) adds it to the arena; it needs nothing
## from the battle manager.
##   rain: a box of falling streaks kept over each player's camera (split
##     screen: one box per view, the drop budget shared out), the drops in
##     the world so driving through them reads as speed; a heightfield over
##     the whole arena stops them on roofs, decks and the bridge, so it
##     doesn't rain inside the garage or under the bridge
##   lightning: every 12-35 s at random, a few quick strokes: the moon
##     light and the ambient flare up (the light from a random bearing, so
##     the shadows jump), the sky flashes, the rain glints; the thunder
##     follows 0.3-2 s later (louder when it's closer)
## Sounds load only if the files are there (assets/sfx/rain_loop.*,
## thunder_1..3.*, see SOUNDS); without them the storm is silent.

const BUDGET := 6000              # drops, all views together
const RAIN_BOX := Vector3(30, 1, 30)
const RAIN_UP := 14.0             # the box sits this far over the camera
const AHEAD := 9.0                # .. and this far ahead of it
const FLASH_MIN := 12.0
const FLASH_MAX := 35.0
const FIRST_MIN := 6.0
const FIRST_MAX := 14.0
const SOUNDS := {"rain": ["rain_loop"], "thunder": ["thunder_1", "thunder_2", "thunder_3"]}
## The arena's extent for the roof heightfield (x, z centre and size).
@export var area := Rect2(-140, -96, 268, 192)
@export var area_y := Vector2(-14.0, 70.0)

var _env: Environment
var _moon: DirectionalLight3D
var _mgr: Node
var _emitters: Array[GPUParticles3D] = []
var _cams: Array[Camera3D] = []
var _drop_m: StandardMaterial3D
var _drop_alpha := 0.3
var _process_m: ParticleProcessMaterial
var _quad: QuadMesh
var _scan := 0.0
var _rng := RandomNumberGenerator.new()
var _next := 0.0
var _flash_t := -1.0
var _strokes := PackedFloat32Array([0, 0, 0, 0, 0, 0])   # [time, amp] x 3
var _thunder_at := -1.0
var _lit := false
var _thunder_db := 0.0
var _base_moon_e := 0.5
var _base_moon_c := Color(0.6, 0.7, 1.0)
var _base_moon_rot := Vector3.ZERO
var _base_amb := 0.3
var _base_bg := 1.0
var _thunder: Array[AudioStream] = []
var _thunder_player: AudioStreamPlayer
var _rain_player: AudioStreamPlayer


func _ready() -> void:
	_rng.randomize()
	var root := get_parent()
	var we := root.find_child("WorldEnvironment", false, false) as WorldEnvironment
	if we:
		_env = we.environment
		_base_amb = _env.ambient_light_energy
		_base_bg = _env.background_energy_multiplier
	_moon = root.find_child("Sun", false, false) as DirectionalLight3D
	if _moon:
		_base_moon_e = _moon.light_energy
		_base_moon_c = _moon.light_color
		_base_moon_rot = _moon.rotation
	_next = _rng.randf_range(FIRST_MIN, FIRST_MAX)
	# The drops: thin streaks standing along their fall (fixed-Y
	# billboards), brighter at the bottom end.
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 0.0))
	grad.set_color(1, Color(1, 1, 1, 1.0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0, 0)
	tex.fill_to = Vector2(0, 1)
	tex.width = 4
	tex.height = 32
	_drop_m = StandardMaterial3D.new()
	_drop_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_drop_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_drop_m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	_drop_m.billboard_keep_scale = true
	_drop_m.albedo_texture = tex
	_drop_m.albedo_color = Color(0.72, 0.78, 0.9, _drop_alpha)
	_drop_m.disable_receive_shadows = true
	_quad = QuadMesh.new()
	_quad.size = Vector2(0.03, 0.75)
	_quad.material = _drop_m
	_process_m = ParticleProcessMaterial.new()
	_process_m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_process_m.emission_box_extents = RAIN_BOX
	_process_m.direction = Vector3(0.08, -1, 0.04)
	_process_m.spread = 2.0
	_process_m.initial_velocity_min = 24.0
	_process_m.initial_velocity_max = 30.0
	_process_m.gravity = Vector3(0, -6.0, 0)
	_process_m.scale_min = 0.8
	_process_m.scale_max = 1.3
	_process_m.collision_mode = ParticleProcessMaterial.COLLISION_HIDE_ON_CONTACT
	# Roofs and decks: one heightfield over the whole arena, drawn once
	# (it never moves).
	var hf := GPUParticlesCollisionHeightField3D.new()
	hf.name = "RainRoofs"
	hf.size = Vector3(area.size.x, area_y.y - area_y.x, area.size.y)
	hf.resolution = GPUParticlesCollisionHeightField3D.RESOLUTION_1024
	hf.update_mode = GPUParticlesCollisionHeightField3D.UPDATE_MODE_WHEN_MOVED
	hf.follow_camera_enabled = false
	add_child(hf)
	hf.global_position = Vector3(area.get_center().x, (area_y.x + area_y.y) * 0.5, area.get_center().y)
	# Sounds, if there are any.
	var rain := _stream(SOUNDS.rain)
	if rain:
		_rain_player = AudioStreamPlayer.new()
		_rain_player.stream = rain
		_rain_player.bus = "Ambience"
		_rain_player.volume_db = -8.0
		add_child(_rain_player)
		_rain_player.finished.connect(_rain_player.play)
		_rain_player.play()
	for n: String in SOUNDS.thunder:
		var s := _stream([n])
		if s:
			_thunder.append(s)
	if not _thunder.is_empty():
		_thunder_player = AudioStreamPlayer.new()
		_thunder_player.bus = "Ambience"
		add_child(_thunder_player)


func _exit_tree() -> void:
	# (the environment is the arena scene's own, shared by a restarted
	# round: never leave it mid-flash)
	if _moon:
		_moon.light_energy = _base_moon_e
		_moon.light_color = _base_moon_c
		_moon.rotation = _base_moon_rot
	if _env:
		_env.ambient_light_energy = _base_amb
		_env.background_energy_multiplier = _base_bg


func _stream(names: Array) -> AudioStream:
	for n: String in names:
		for ext: String in ["wav", "ogg", "mp3"]:
			var p := "res://assets/sfx/%s.%s" % [n, ext]
			if ResourceLoader.exists(p):
				return load(p) as AudioStream
	return null


## The cameras showing the arena: each split-screen view's, or the one.
func _find_cams() -> void:
	_cams.clear()
	if _mgr == null:
		_mgr = get_tree().get_first_node_in_group("battle_manager")
	var split: Node = _mgr.get("_split") if _mgr else null
	if split:
		for c: Camera3D in split.get("cameras"):
			_cams.append(c)
	if _cams.is_empty():
		var c := get_viewport().get_camera_3d()
		if c:
			_cams.append(c)
	if _cams.size() != _emitters.size():
		for e in _emitters:
			e.queue_free()
		_emitters.clear()
		for i in _cams.size():
			var p := GPUParticles3D.new()
			p.name = "Rain%d" % (i + 1)
			p.amount = BUDGET / _cams.size()
			p.lifetime = 1.1
			p.preprocess = 1.1
			p.local_coords = false
			p.visibility_aabb = AABB(Vector3(-40, -50, -40), Vector3(80, 70, 80))
			p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			p.collision_base_size = 0.05
			p.process_material = _process_m
			p.draw_pass_1 = _quad
			add_child(p)
			_emitters.append(p)


func _process(delta: float) -> void:
	_scan -= delta
	if _scan <= 0.0:
		_scan = 1.0
		_find_cams()
	for i in mini(_cams.size(), _emitters.size()):
		var c := _cams[i]
		if not is_instance_valid(c):
			_scan = 0.0
			continue
		var f := -c.global_basis.z
		f.y = 0.0
		_emitters[i].global_position = c.global_position + Vector3.UP * RAIN_UP + f.normalized() * AHEAD
	_lightning(delta)


func _lightning(delta: float) -> void:
	if _flash_t < 0.0:
		_next -= delta
		if _next <= 0.0:
			_strike()
		return
	_flash_t += delta
	# Each stroke flares and dies away fast; the flash is the brightest.
	var k := 0.0
	for s in (3 if _lit else 0):
		var t0 := _strokes[s * 2]
		if _flash_t >= t0:
			k = maxf(k, _strokes[s * 2 + 1] * exp(-(_flash_t - t0) / 0.07))
	if _moon and _lit:
		_moon.light_energy = _base_moon_e + 2.4 * k
		_moon.light_color = _base_moon_c.lerp(Color(0.86, 0.9, 1.0), clampf(k, 0.0, 1.0))
	if _env and _lit:
		_env.ambient_light_energy = _base_amb + 0.9 * k
		_env.background_energy_multiplier = _base_bg * (1.0 + 6.0 * k)
	if _lit:
		_drop_m.albedo_color.a = _drop_alpha * (1.0 + 1.5 * k)
	if _thunder_at >= 0.0 and _flash_t >= _thunder_at:
		_thunder_at = -1.0
		if _thunder_player:
			_thunder_player.stream = _thunder[_rng.randi() % _thunder.size()]
			_thunder_player.volume_db = _thunder_db
			_thunder_player.pitch_scale = _rng.randf_range(0.85, 1.1)
			_thunder_player.play()
	if _flash_t > 0.8 and _lit:
		# (the light's back to the moon before the thunder comes)
		_lit = false
		if _moon:
			_moon.light_energy = _base_moon_e
			_moon.light_color = _base_moon_c
			_moon.rotation = _base_moon_rot
		if _env:
			_env.ambient_light_energy = _base_amb
			_env.background_energy_multiplier = _base_bg
		_drop_m.albedo_color.a = _drop_alpha
	if not _lit and _thunder_at < 0.0:
		_flash_t = -1.0
		_next = _rng.randf_range(FLASH_MIN, FLASH_MAX)


func _strike() -> void:
	_flash_t = 0.0
	_lit = true
	# Two or three strokes in the first third of a second.
	var n := _rng.randi_range(2, 3)
	var t := 0.0
	for s in 3:
		_strokes[s * 2] = t if s < n else 99.0
		_strokes[s * 2 + 1] = (1.0 if s == 0 else _rng.randf_range(0.45, 0.85))
		t += _rng.randf_range(0.09, 0.18)
	if _moon:
		# (the bolt's light from somewhere new each time)
		_moon.rotation = Vector3(deg_to_rad(-_rng.randf_range(48.0, 72.0)), _rng.randf() * TAU, 0.0)
	# Thunder: near strikes soon and loud, far ones later and softer.
	var near := _rng.randf()
	_thunder_at = lerpf(0.3, 2.0, near)
	_thunder_db = lerpf(-2.0, -12.0, near)
