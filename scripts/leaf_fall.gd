class_name LeafFall
extends Node3D
## (Dec 8, Rauel's Dudleytown pass) A few leaves drifting down around every
## camera that is looking at the forest road or the graveyard: one small
## volume per player in split screen (Q25), and it follows whichever camera
## is live, replays and the overview too (Q26). Sparse, fewer on phones (Q8).
## Builds up lap by lap (Q23): few, more, most, with a sideways wind on the
## last. Picture only: no collision, no grip, no gameplay (Q24).
## Sprites: assets/textures/stk/leaf_sprites.png (2x2 atlas; credits in
## assets/textures/stk/SOURCES.md).

## Where leaves fall: ground rectangles (x, z, width, depth).
@export var zones: Array[Rect2] = []
## Leaves in one camera's volume at full strength (phones get half).
@export var amount := 56
## Share of `amount` by lap (index 0 = lap 1).
@export var lap_share := PackedFloat32Array([0.35, 0.65, 1.0])
## Sideways drift per lap (the wind, last lap strongest).
@export var lap_wind := PackedFloat32Array([0.0, 0.25, 0.9])
@export var sprites: Texture2D
@export var tint := Color(0.62, 0.48, 0.36)

const HEIGHT := 7.0
const BOX := Vector3(8.0, 1.0, 8.0)
const AHEAD := 7.0

var _emitters := {}     # Camera3D -> GPUParticles3D
var _mat: ParticleProcessMaterial
var _draw: QuadMesh
var _t := 0.0


func _ready() -> void:
	var phone := OS.has_feature("mobile")
	_mat = ParticleProcessMaterial.new()
	_mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	_mat.emission_box_extents = BOX
	_mat.direction = Vector3(0, -1, 0)
	_mat.spread = 25.0
	_mat.initial_velocity_min = 0.2
	_mat.initial_velocity_max = 0.7
	_mat.gravity = Vector3(0, -0.9, 0)
	_mat.damping_min = 0.4
	_mat.damping_max = 0.9
	_mat.angle_min = -180.0
	_mat.angle_max = 180.0
	_mat.angular_velocity_min = -60.0
	_mat.angular_velocity_max = 60.0
	_mat.scale_min = 0.5
	_mat.scale_max = 1.0
	_mat.anim_offset_min = 0.0   # the 2x2 atlas: a random sprite each
	_mat.anim_offset_max = 0.99
	# (Dec 8) The "Dudleytown extras" switch in Settings: off, no leaves at all.
	var S := get_node_or_null("/root/Settings")
	if S != null and not bool(S.get("track_effects")):
		set_process(false)
		return
	_draw = QuadMesh.new()
	_draw.size = Vector2(0.36, 0.36)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.alpha_scissor_threshold = 0.5
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.particles_anim_h_frames = 2
	m.particles_anim_v_frames = 2
	m.particles_anim_loop = false
	m.albedo_texture = sprites
	m.albedo_color = tint
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_draw.material = m
	if phone:
		amount = maxi(8, amount / 2)


func _process(delta: float) -> void:
	_t += delta
	if _t >= 0.5:
		_t = 0.0
		_refresh()
	var lap_i := clampi(_lap() - 1, 0, lap_share.size() - 1)
	var share := lap_share[lap_i]
	var wind := lap_wind[mini(lap_i, lap_wind.size() - 1)]
	_mat.gravity = Vector3(wind, -0.9, wind * 0.3)
	for cam in _emitters.keys():
		# (A camera that was freed, like the countdown's at the start of a race,
		# is no longer a Camera3D: ask before using it.)
		if not is_instance_valid(cam) or not (cam as Camera3D).is_inside_tree():
			continue
		var cam3 := cam as Camera3D
		var e: GPUParticles3D = _emitters[cam]
		var p := cam3.global_position
		# Centred a little ahead of the lens so the whole volume is in view.
		var fwd := -cam3.global_transform.basis.z
		fwd.y = 0.0
		fwd = fwd.normalized() * AHEAD if fwd.length() > 0.01 else Vector3.ZERO
		e.global_position = Vector3(p.x, p.y + HEIGHT, p.z) + fwd
		e.amount_ratio = share
		e.emitting = _in_zone(p)


## A particle emitter for each live camera, none for the ones that went away.
func _refresh() -> void:
	var live: Array[Camera3D] = []
	for n in get_tree().root.find_children("*", "Camera3D", true, false):
		var c := n as Camera3D
		if c != null and c.current and c.is_inside_tree():
			live.append(c)
	for c in live:
		if not _emitters.has(c):
			var e := GPUParticles3D.new()
			e.name = "Leaves%d" % _emitters.size()
			e.amount = amount
			e.lifetime = 9.0
			e.local_coords = false
			e.process_material = _mat
			e.draw_pass_1 = _draw
			e.visibility_aabb = AABB(Vector3(-24, -HEIGHT - 4, -24), Vector3(48, HEIGHT + 8, 48))
			e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			e.emitting = false
			add_child(e)
			_emitters[c] = e
	for c in _emitters.keys():
		if not is_instance_valid(c) or not live.has(c):
			var e: GPUParticles3D = _emitters[c]
			_emitters.erase(c)
			if is_instance_valid(e):
				e.queue_free()


func _in_zone(p: Vector3) -> bool:
	for z in zones:
		if z.has_point(Vector2(p.x, p.z)):
			return true
	return false


## Which lap the race is on (1 when there is no race).
func _lap() -> int:
	var rm := get_parent().get_node_or_null("RaceManager") if get_parent() != null else null
	if rm != null:
		var l = rm.get("lap")
		if l != null:
			return int(l)
	return 1
