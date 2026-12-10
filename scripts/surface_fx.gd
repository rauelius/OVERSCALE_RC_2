class_name SurfaceFx
extends Node3D
## (Dec 8, Rauel's 40 answers: game-answers-dec8-effects-40q.md, on top of
## the rain fixes' answers; brought into RC 2 with claude/rc2-answers-dec8-
## effects-group1-40q.md) The car's effects from what it's driving on:
##
## - Grind sparks (Q1-Q7; RC 2: the kit's 3D streaks, Rauel's pick): hot
##   white-yellow to orange to red, from
##   where the car touches the rail, thrown back and down; more the better
##   it's balanced; a burst getting on and another getting off; a small
##   orange glow under the car on PC; fewer on phones.
## - Off each rear tire, above a set speed, more when drifting and on
##   landings: dust puffs on dry dirt, gravel and trails; pale sand puffs on
##   sand; mud clumps on mud (always) and on dirt in the rain, which leave
##   small splats on the road that fade (Q21-Q24); thin see-through water
##   streaks with a few drops in the rain and on shallow water (Q25-Q27);
##   bits of leaf on leaf ground (Q14-Q16); a fine snow mist on snow and
##   powder (Q17-Q19). Dust, mud, leaves and snow are off on phones;
##   so are the streaks (rain fixes Q8).
## - Muddy cars (Q30-Q32, rain fixes Q20-Q28): a brown layer rising from the
##   wheels on mud, and on dirt in the rain; a light tan dust film on dry
##   dirt; rain on other roads slowly washes it off. Off on phones. A replay
##   keeps the mud from the finish.
##
## Only cars near a camera (Q5) make any of it. Online, every screen makes
## its own from the cars' movement (Q34); replays show it all (Q35): with the
## cars' physics off, the ground under each car is found with a ray.
## Textures: Kenney's Particle Pack (CC0, assets/vfx/kenney/).

const DIRT := ["sand", "dirt", "gravel", "dust"]   # (dirt roads, styles 4/5/7/9, say "sand"; 34 "dust")
const BEACH := ["wet_sand", "soft_sand"]
const MUD := ["mud", "thick_mud"]
const SNOW := ["snow", "powder"]
const MIN_SPEED := 6.0        # spray starts here...
const FULL_SPEED := 24.0      # ...and is full here
const NEAR := 45.0            # metres from a camera
const MUD_RATE := 0.022       # mud level per second on mud, at speed (about 45 s to fully caked)
const DUST_RATE := 0.02       # dust film per second on dry dirt
const DUST_MAX := 0.75
const WASH_MUD := 0.008       # per second, in the rain on other roads
const WASH_DUST := 0.03
const LEAF_GREEN := [Color(0.24, 0.5, 0.13), Color(0.36, 0.62, 0.19), Color(0.18, 0.42, 0.1)]
const LEAF_AUTUMN := [Color(0.85, 0.42, 0.1), Color(0.7, 0.22, 0.08), Color(0.55, 0.35, 0.12)]
# (RC 2, Q9) Dudleytown: the colours of its own falling leaves (the sprites in
# assets/textures/stk/leaf_sprites.png times LeafFall.tint, measured).
const LEAF_DUDLEYTOWN := [Color(0.52, 0.14, 0.04), Color(0.48, 0.18, 0.0), Color(0.52, 0.20, 0.0)]
## (RC 2, Q39) The safety switch, like CarMotion's: tuning.cfg next to the game,
##   [ground_fx]
##   enabled = false
## turns all of these effects off (grind sparks and their glow, ground spray,
## mud splats, muddy cars, win confetti). Read when a race starts. No file,
## or no line: on.
const CFG_SECTION := "ground_fx"
## The bench's "effects off" steps set this (never saved anywhere).
static var bench_off := false

static var _splats: Array[MeshInstance3D] = []
static var _splat_next := 0
static var _splat_mesh: PlaneMesh
const SPLATS := 40

var _car: RCCar
var _fx: CarEffects
var _rear: Array[Vector3] = []
var _phone := false
var _amount_k := 1.0          # fewer pieces on Low (Q38) and phones
var _near := true
var _near_t := 0.0
var _spray := {}              # kind -> Array[CPUParticles3D] (one per rear tire)
var _grind: CPUParticles3D
var _grind_burst: CPUParticles3D
var _grind_glow: OmniLight3D
var _was_grinding := false
var _bench_t := 0.0
var _was_air := false
var _land_t := 0.0
var _ray_ground := "asphalt"
var _ray_grounded := true
var _ray_t := 0.0
var _splat_t := 0.0
var _leaf_colors: Array = LEAF_GREEN
var _S: Node   # Settings
## (Dec 8, Rauel's mud answers Q24/Q28; Dec 10, ORC's ground colours, RC 2
## ground-and-walls Q8) The colour of the dirt under the car (looked up every
## half second while it throws something): the dust, mud lumps, splats and
## the mud on the car take it. Dirt roads and dirt floors only; the beach and
## leaf spray keep their own colours.
var ground_color := Color(0.38, 0.25, 0.15)
var _color_t := 0.0
var _color_kind := ""
const STYLE_COLORS := {4: Color(0.38, 0.25, 0.15), 5: Color(0.42, 0.3, 0.19), 7: Color(0.42, 0.37, 0.3),
	9: Color(0.36, 0.27, 0.16), 16: Color(0.3, 0.2, 0.11)}
var _car_mud := Color(0.23, 0.15, 0.08)
var _car_dust := Color(0.66, 0.56, 0.41)
## Mud and dust on the car, 0..1 (read by tests).
var mud := 0.0
var dust := 0.0
var _mud_mat: ShaderMaterial
var _mud_meshes: Array[MeshInstance3D] = []


## Whether the Group 1 effects are on (tuning.cfg, [ground_fx] enabled).
static func enabled() -> bool:
	if bench_off:
		return false
	var cfg := ConfigFile.new()
	if cfg.load(PanBackground.tuning_path()) == OK:
		return bool(cfg.get_value(CFG_SECTION, "enabled", true))
	return true


func setup(car: RCCar, fx: CarEffects, rear: Array[Vector3]) -> void:
	_car = car
	_fx = fx
	_rear = rear
	if not enabled():
		set_process(false)
		return
	var st := get_node_or_null("/root/Settings")
	var q := str(st.quality) if st else "high"
	_phone = q == "phone" or q == "entry" or OS.has_feature("mobile")
	_amount_k = 0.5 if _phone else (0.6 if q == "low" else 1.0)
	_leaf_colors = _leaf_palette()
	_S = st


## (Q15, RC 2 Q9) Leaves match the track: Dudleytown's are the colours of its
## falling leaves; a track whose name says autumn or fall gets autumn ones;
## any other is green.
func _leaf_palette() -> Array:
	var scene := get_tree().current_scene if is_inside_tree() else null
	var n := scene.scene_file_path.to_lower() if scene else ""
	if "dudleytown" in n:
		return LEAF_DUDLEYTOWN
	if "autumn" in n or "fall" in n:
		return LEAF_AUTUMN
	return LEAF_GREEN


func _replaying() -> bool:
	return not _car.is_physics_processing()


func _process(delta: float) -> void:
	if _car == null or not is_instance_valid(_car):
		return
	delta *= _fx.time_k if _fx else 1.0
	_near_t -= delta
	if _near_t <= 0.0:
		_near_t = 0.25
		var was := _near
		_near = FodderLod.near_camera(_car, NEAR)
		if _near != was and _mud_mat:
			_show_mud(_near)
	var replay := _replaying()
	var ground := _car.surface
	var grounded := _car.is_on_floor()
	if replay:
		_ray_t -= delta
		if _ray_t <= 0.0:
			_ray_t = 0.1
			_ray_down()
		ground = _ray_ground
		grounded = _ray_grounded and not _car.is_grinding
	var air := not grounded and not _car.is_grinding
	if _was_air and not air:
		_land_t = 0.35   # (landings throw more)
	_was_air = air
	_land_t = maxf(_land_t - delta, 0.0)
	_update_grind(delta)
	var kind := _kind(ground) if grounded and _near else ""
	_update_spray(kind, delta)
	if not replay:
		_update_mud(ground, grounded, delta)
	if _mud_mat and _near:
		_mud_mat.set_shader_parameter("car_inv", Transform3D(_car.global_transform.affine_inverse()))


## What this ground throws now ("" for nothing).
func _kind(ground: String) -> String:
	var rain := RaceWeather.raining()
	if ground in MUD:
		return "" if _phone else "mud"
	if ground in DIRT:
		return "" if _phone else ("mud" if rain else "dust")
	if ground in SNOW:
		return "" if _phone else "snow"
	if ground == "leaf":
		# (RC 2, Q10) Follows the "Dudleytown extras" switch in Settings.
		return "" if _phone or (_S != null and not bool(_S.get("track_effects"))) else "leaf"
	if ground == "water":
		return "" if _phone else "water"
	if ground in BEACH:
		# (Damp sand in the rain throws water, not puffs.)
		return "" if _phone else ("water" if rain else "sand")
	if ground == "ice":
		return ""
	return "" if _phone or not rain else "water"


# --- Grind sparks ---------------------------------------------------------------

## The bench (Rauel Q32): a spark burst and a short stream at the car, so the
## "effects on" steps measure what they cost without needing a rail.
func bench_poke() -> void:
	_near = true
	_bench_t = 1.0
	if _grind == null:
		_build_grind()
	_grind_burst.restart()
	_grind_burst.emitting = true


func _update_grind(delta: float) -> void:
	_bench_t = maxf(_bench_t - delta, 0.0)
	var on := (_car.is_grinding and _near) or _bench_t > 0.0
	if on and _grind == null:
		_build_grind()
	if _car.is_grinding != _was_grinding:
		_was_grinding = _car.is_grinding
		if _near:
			if _grind == null:
				_build_grind()
			# (Q4) A burst landing on the rail, and another leaving it.
			_grind_burst.restart()
			_grind_burst.emitting = true
	if _grind == null:
		return
	# (Q3) More the better it's balanced (a replay doesn't keep the balance).
	var bal := 0.6 if _replaying() else 1.0 - clampf(absf(_car.grind_balance), 0.0, 1.0)
	var rate := lerpf(0.35, 1.0, bal) * _amount_k
	_grind.emitting = on and randf() < rate
	if _grind_glow:
		var e := 0.0
		if on:
			e = (0.6 + 0.6 * bal) * (0.75 + 0.5 * randf())
		_grind_glow.light_energy = move_toward(_grind_glow.light_energy, e, delta * 12.0)
		_grind_glow.visible = _grind_glow.light_energy > 0.01


func _build_grind() -> void:
	_grind = _fx._make_sparks()
	_grind.name = "GrindSparks"
	_grind.amount = maxi(8, roundi(90 * _amount_k))
	_grind.lifetime = 0.35
	# (A shower that stays behind the car, seen from the chase camera.)
	_grind.local_coords = true
	_grind.direction = Vector3(0, 0.1, 1)   # back, fanning down off the rail (the car's +Z is backward)
	_grind.spread = 30.0
	_grind.initial_velocity_min = 5.0
	_grind.initial_velocity_max = 12.0
	_grind.position = Vector3(0, 0.04, 0)
	_grind.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_grind.speed_scale = _fx.time_k
	_kit_spark(_grind)
	add_child(_grind)
	_grind_burst = _fx._make_sparks()
	_grind_burst.name = "GrindBurst"
	_grind_burst.one_shot = true
	_grind_burst.explosiveness = 0.9
	_grind_burst.amount = maxi(6, roundi(45 * _amount_k))
	_grind_burst.lifetime = 0.5
	_grind_burst.local_coords = true
	_grind_burst.direction = Vector3(0, 0.4, 0.6)
	_grind_burst.spread = 80.0
	_grind_burst.initial_velocity_min = 3.0
	_grind_burst.initial_velocity_max = 9.0
	_grind_burst.speed_scale = _fx.time_k
	_grind_burst.position = Vector3(0, 0.04, 0)
	_kit_spark(_grind_burst)
	add_child(_grind_burst)
	if not _phone:
		# (Q6) A small orange glow under the car, PC only.
		_grind_glow = OmniLight3D.new()
		_grind_glow.light_color = Color(1.0, 0.55, 0.15)
		_grind_glow.omni_range = 2.6
		_grind_glow.light_energy = 0.0
		_grind_glow.shadow_enabled = false
		_grind_glow.position = Vector3(0, 0.2, 0.1)
		_grind_glow.visible = false
		add_child(_grind_glow)


## (RC 2, Q3/Q15: Rauel picked "B", the kit's streaks, from the side-by-side
## still of Dec 8.) The kit's spark (shaders/fx/fx_spark.gdshader): a thin 3D
## streak on a long thin box that points the way it flies, white-hot at the
## start, orange, then red as it cools (the shader does the colours from the
## spark's age). Only the grind sparks; the drift and scrape sparks stay as
## they were (Q20). `glow` stays at 1.0 (it washes colours out on phones).
const SPARK_LEN := 0.25


func _kit_spark(p: CPUParticles3D) -> void:
	var b := BoxMesh.new()
	b.size = Vector3(0.02, SPARK_LEN, 0.02)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/fx/fx_spark.gdshader")
	m.set_shader_parameter("mesh_length", SPARK_LEN)
	b.material = m
	p.mesh = b
	p.particle_flag_align_y = true
	p.color_ramp = null
	p.color = Color.WHITE
	p.scale_amount_min = 1.0
	p.scale_amount_max = 1.8


# --- Ground spray ---------------------------------------------------------------

func _update_spray(kind: String, delta: float) -> void:
	var speed := absf(_car.speed)
	var k := clampf((speed - MIN_SPEED) / (FULL_SPEED - MIN_SPEED), 0.0, 1.0)
	if kind != "" and _car.is_drifting:
		k = minf(k * 1.6 + 0.25, 1.0)
	if kind != "" and _land_t > 0.0 and speed > 2.0:
		k = 1.0
	if kind != "" and k > 0.0 and not _spray.has(kind):
		_spray[kind] = _build_spray(kind)
		_color_kind = ""
	if (kind == "dust" or kind == "mud") and k > 0.0:
		_color_t -= delta
		if _color_t <= 0.0 or _color_kind != kind:
			_color_t = 0.5
			_color_kind = kind
			_look_ground_color()
			_tint_spray()
	var fwd := Vector3(0, 0, -1.0 if _car.speed >= 0.0 else 1.0)
	for name: String in _spray:
		var on := name == kind and k > 0.0
		for p: CPUParticles3D in _spray[name]:
			# (CPU particles have no rate control: on for a share of frames.)
			p.emitting = on and randf() < (0.25 + 0.75 * k)
			if on and p.get_meta("carry") > 0.0:
				_carry(p, fwd, speed)
	if kind == "mud" and k > 0.0:
		_splat_t -= delta
		if _splat_t <= 0.0:
			_splat_t = lerpf(0.5, 0.18, k)
			_drop_splat()


## The spray is carried along with the car a little and then drops behind
## it (drag), so it trails out behind the wheels instead of vanishing behind
## the camera at once. Each emitter keeps its own throw (up and back) in
## its meta.
func _carry(p: CPUParticles3D, fwd: Vector3, speed: float) -> void:
	var base: Vector3 = p.get_meta("dir")
	var c := float(p.get_meta("carry")) * speed
	var lo: Vector3 = base * float(p.get_meta("vmin")) + fwd * c
	var hi: Vector3 = base * float(p.get_meta("vmax")) + fwd * c
	p.direction = (lo + hi).normalized()
	p.initial_velocity_min = lo.length()
	p.initial_velocity_max = hi.length()
	p.damping_min = c / 1.4
	p.damping_max = c / 1.0


func _build_spray(kind: String) -> Array:
	var out: Array = []
	for i in _rear.size():
		var p: CPUParticles3D
		match kind:
			"dust":
				p = _puffs(Color(0.78, 0.66, 0.5, 0.7), 0.75)
			"sand":
				p = _puffs(Color(0.9, 0.82, 0.64, 0.6), 0.65)
			"snow":
				p = _puffs(Color(0.95, 0.97, 1.0, 0.4), 0.8)
				p.initial_velocity_min = 1.2
				p.initial_velocity_max = 3.0
				p.lifetime = 0.9
			"mud":
				p = _clumps()
			"water":
				p = _streaks()
			"leaf":
				p = _leaves()
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.set_meta("dir", p.direction.normalized())
		p.set_meta("vmin", p.initial_velocity_min)
		p.set_meta("vmax", p.initial_velocity_max)
		p.set_meta("carry", {"dust": 0.8, "sand": 0.8, "snow": 0.8, "mud": 0.0, "water": 0.0, "leaf": 0.75}[kind])
		p.name = "Spray_%s_%d" % [kind, i]
		p.position = _rear[i] + Vector3(0, 0.02, 0.05)
		p.speed_scale = _fx.time_k
		add_child(p)
		out.append(p)
	return out


func _lit_material(tex: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.albedo_texture = tex
	m.roughness = 1.0
	m.disable_receive_shadows = true
	return m


## Soft puffs (dust, sand, snow mist): lit by the scene (rain fixes Q22).
func _puffs(color: Color, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = maxi(8, roundi(40 * _amount_k))
	p.lifetime = 0.9
	p.local_coords = false
	var q := QuadMesh.new()
	q.size = Vector2.ONE * size
	q.material = _lit_material(VFX.tex("kenney/smoke_04"))
	p.mesh = q
	p.direction = Vector3(0, 0.6, 1)
	p.spread = 30.0
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 2.4
	p.gravity = Vector3(0, 0.4, 0)
	p.damping_min = 1.5
	p.damping_max = 3.0
	p.angle_min = 0.0
	p.angle_max = 360.0
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.6))
	grow.add_point(Vector2(1, 2.0))
	p.scale_amount_curve = grow
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.3
	var fade := Gradient.new()
	fade.set_color(0, color)
	fade.set_color(1, Color(color.r, color.g, color.b, 0.0))
	p.color_ramp = fade
	return p


## Mud clumps: thrown up and back, falling fast (rain fixes Q17, Q23):
## little lumps of wet mud, lit by the scene.
func _clumps() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = maxi(6, roundi(22 * _amount_k))
	p.lifetime = 0.6
	# (A rooster tail that stays behind the car, seen from the chase camera.)
	p.local_coords = true
	var sphere := SphereMesh.new()
	sphere.radius = 0.045
	sphere.height = 0.05   # (squashed: lumps, not balls)
	sphere.radial_segments = 6
	sphere.rings = 3
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.7
	m.disable_receive_shadows = true
	sphere.material = m
	p.mesh = sphere
	p.direction = Vector3(0, 0.75, 1)
	p.spread = 22.0
	p.initial_velocity_min = 3.5
	p.initial_velocity_max = 6.5
	p.gravity = Vector3(0, -14, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.7
	var cols := Gradient.new()
	cols.set_color(0, Color(0.2, 0.12, 0.06))
	cols.set_color(1, Color(0.32, 0.21, 0.11))
	p.color_initial_ramp = cols
	return p


## Water streaks (rain fixes Q1-Q7, Q25-Q27): thin and see-through, up and
## back, a short rooster tail; the drops are the streaks seen end-on.
func _streaks() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = maxi(6, roundi(34 * _amount_k))
	p.lifetime = 0.45
	# (A rooster tail that stays behind the car, seen from the chase camera.)
	p.local_coords = true
	p.particle_flag_align_y = true
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/streak.gdshader")
	m.set_shader_parameter("tex", VFX.tex("kenney/circle_05"))
	m.set_shader_parameter("width", 0.045)
	m.set_shader_parameter("streak_length", 0.4)
	q.material = m
	p.mesh = q
	p.direction = Vector3(0, 0.8, 1)
	p.spread = 14.0
	p.initial_velocity_min = 3.5
	p.initial_velocity_max = 6.0
	p.gravity = Vector3(0, -9.8, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.2
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.9))
	fade.set_color(1, Color(1, 1, 1, 0.0))
	p.color_ramp = fade
	return p


## Bits of leaf (Q14-Q16): flicked up, fluttering down.
func _leaves() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.amount = maxi(4, roundi(12 * _amount_k))
	p.lifetime = 1.3
	p.local_coords = false
	p.particle_flag_rotate_y = true
	var q := QuadMesh.new()
	q.size = Vector2(0.1, 0.065)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.8
	m.disable_receive_shadows = true
	q.material = m
	p.mesh = q
	p.direction = Vector3(0, 1.0, 0.7)
	p.spread = 35.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.5
	p.gravity = Vector3(0, -2.2, 0)
	p.damping_min = 1.0
	p.damping_max = 2.0
	p.angular_velocity_min = -400.0
	p.angular_velocity_max = 400.0
	p.angle_min = 0.0
	p.angle_max = 360.0
	var cols := Gradient.new()
	cols.set_color(0, _leaf_colors[0])
	cols.add_point(0.5, _leaf_colors[1])
	cols.set_color(cols.get_point_count() - 1, _leaf_colors[2])
	p.color_initial_ramp = cols
	return p


## (Q24) A small brown splat on the road where clumps land, fading out.
func _drop_splat() -> void:
	var space := get_world_3d().direct_space_state if is_inside_tree() else null
	if space == null or _rear.is_empty():
		return
	var tire := _rear[randi() % _rear.size()]
	var back := 0.9 + randf() * 0.8
	var from := to_global(tire + Vector3(randf_range(-0.15, 0.15), 0.6, back))
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 1.6)
	q.exclude = [_car.get_rid()]
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return
	var s := _splat()
	if s == null:
		return
	var n: Vector3 = hit.normal
	var b := Basis.looking_at(n.cross(Vector3.RIGHT if absf(n.x) < 0.9 else Vector3.FORWARD), n)
	b = b.rotated(n, randf() * TAU)
	var size := randf_range(0.25, 0.45)
	s.global_transform = Transform3D(b.scaled(Vector3(size, 1.0, size)), (hit.position as Vector3) + n * 0.015)
	s.set_instance_shader_parameter("fade", 1.0)
	s.set_instance_shader_parameter("tint", mud_tint())
	s.visible = true
	s.set_meta("t", 0.0)


static func _splat_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/splat.gdshader")
	m.set_shader_parameter("tex", VFX.tex("kenney/scorch_01"))
	return m


## The shared pool of splats (oldest reused first).
func _splat() -> MeshInstance3D:
	_splats = _splats.filter(func(x): return is_instance_valid(x))
	if _splats.size() < SPLATS:
		if _splat_mesh == null:
			_splat_mesh = PlaneMesh.new()
			_splat_mesh.size = Vector2.ONE
			_splat_mesh.material = _splat_material()
		var root := _car.get_parent()
		if root == null:
			return null
		var mi := MeshInstance3D.new()
		mi.name = "MudSplat"
		mi.mesh = _splat_mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_script(preload("res://scripts/mud_splat.gd"))
		root.add_child(mi)
		_splats.append(mi)
		return mi
	_splat_next = (_splat_next + 1) % _splats.size()
	return _splats[_splat_next]


## The ground under the car, for replays (the car's physics is off).
func _ray_down() -> void:
	var space := get_world_3d().direct_space_state if is_inside_tree() else null
	if space == null:
		return
	var from := _car.global_position + _car.global_basis.y * 0.5
	var q := PhysicsRayQueryParameters3D.create(from, from - _car.global_basis.y * 1.1)
	q.exclude = [_car.get_rid()]
	var hit := space.intersect_ray(q)
	_ray_grounded = not hit.is_empty()
	if _ray_grounded:
		_ray_ground = _car._surface_of(hit.collider as Node)


# --- Muddy cars -------------------------------------------------------------------

func _update_mud(ground: String, grounded: bool, delta: float) -> void:
	if _phone:
		return
	var rain := RaceWeather.raining()
	var moving := absf(_car.speed) > 2.0
	var k := clampf(absf(_car.speed) / FULL_SPEED, 0.3, 1.0) * (1.5 if _car.is_drifting else 1.0)
	if grounded and moving and (ground in MUD or (rain and ground in DIRT)):
		mud = minf(mud + MUD_RATE * k * delta, 1.0)
	elif grounded and moving and (ground in DIRT or ground in BEACH):
		# (RC 2, Q27) The beach's soft sand leaves the light film too.
		dust = minf(dust + DUST_RATE * k * delta, DUST_MAX)
	elif rain and grounded and not RaceWeather.sheltered(_car):
		# (Rain fixes Q26) Slowly washed off in the rain on other roads.
		mud = maxf(mud - WASH_MUD * delta, 0.0)
		dust = maxf(dust - WASH_DUST * delta, 0.0)
	if (mud > 0.005 or dust > 0.005) and _mud_mat == null:
		_build_mud()
		if _mud_mat and not _near:
			_show_mud(false)
	if _mud_mat:
		# (Q24/Q28) The car's mud and dust drift toward the colour of the
		# ground it's picking them up from.
		if grounded and (ground in MUD or ground in DIRT):
			var k2 := clampf(delta * 0.5, 0.0, 1.0)
			_car_mud = _car_mud.lerp(mud_tint(), k2)
			_car_dust = _car_dust.lerp(dust_tint(), k2)
			_mud_mat.set_shader_parameter("mud_color", _car_mud)
			_mud_mat.set_shader_parameter("dust_color", _car_dust)
		_mud_mat.set_shader_parameter("mud", mud)
		_mud_mat.set_shader_parameter("dust", dust)
		_mud_mat.set_shader_parameter("wet", 1.0 if rain else 0.0)


## The overlay on every part of the car's body (not its effects). Track-Sus
## and the trick glow use the same slot: they put the mud back when done.
func _build_mud() -> void:
	var body := _car.get_node_or_null("Body") as Node3D
	if body == null:
		return
	_mud_mat = ShaderMaterial.new()
	_mud_mat.shader = preload("res://shaders/mud_layer.gdshader")
	var inv := _car.global_transform.affine_inverse()
	var lo := INF
	var hi := -INF
	var parts: Array[MeshInstance3D] = []
	for mi in body.find_children("*", "MeshInstance3D", true, false):
		var g := mi as MeshInstance3D
		if _car._is_effect(g) or g.mesh == null or not g.is_visible_in_tree():
			continue
		parts.append(g)
		var box := (inv * g.global_transform) * g.get_aabb()
		lo = minf(lo, box.position.y)
		hi = maxf(hi, box.end.y)
	# (Each part drawn again: tiny bits like bolts and badges are left clean.)
	for g in parts:
		var box := (inv * g.global_transform) * g.get_aabb()
		if box.get_longest_axis_size() < (hi - lo) * 0.12:
			continue
		_mud_meshes.append(g)
		if g.material_overlay == null:
			g.material_overlay = _mud_mat
	if lo == INF:
		lo = 0.0
		hi = 1.0
	_mud_mat.set_shader_parameter("base", lo)
	_mud_mat.set_shader_parameter("height", maxf(hi - lo, 0.1))
	_mud_mat.set_shader_parameter("car_inv", Transform3D(inv))
	_car.set_meta("mud_overlay", _mud_mat)


## Far from every camera the mud layer isn't drawn (it costs a pass per part).
func _show_mud(on: bool) -> void:
	for g in _mud_meshes:
		if not is_instance_valid(g):
			continue
		if on and g.material_overlay == null:
			g.material_overlay = _mud_mat
		elif not on and g.material_overlay == _mud_mat:
			g.material_overlay = null
	if on:
		_car.set_meta("mud_overlay", _mud_mat)
	else:
		_car.remove_meta("mud_overlay")


# --- The ground's colour (Q24/Q28) -------------------------------------------------

## Mud from this ground: darker and browner (as the road shader's mud).
func mud_tint() -> Color:
	var c := ground_color * Color(0.62, 0.52, 0.44)
	var g := (c.r + c.g + c.b) / 3.0
	return Color(lerpf(c.r, g, 0.15), lerpf(c.g, g, 0.15), lerpf(c.b, g, 0.15))


## Dust from this ground: paler.
func dust_tint() -> Color:
	var c := ground_color
	return Color(minf(c.r * 1.75, 0.92), minf(c.g * 1.75, 0.86), minf(c.b * 1.75, 0.78))


func _look_ground_color() -> void:
	var space := get_world_3d().direct_space_state if is_inside_tree() else null
	if space == null:
		return
	var from := _car.global_position + _car.global_basis.y * 0.5
	var q := PhysicsRayQueryParameters3D.create(from, from - _car.global_basis.y * 1.2)
	q.exclude = [_car.get_rid()]
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return
	var col := hit.collider as Node
	var road := col.get_parent() as RoadPath if col else null
	if road and road.curve:
		var st := road._style_at(road.curve.get_closest_offset(road.to_local(hit.position)))
		if STYLE_COLORS.has(st):
			ground_color = STYLE_COLORS[st]
		return
	# A dirt floor (Dirt Stadium's, BattlesVille's, Basher Park's): its own colour.
	for n in ([col] + (col.get_children() as Array) + ((col.get_parent().get_children() as Array) if col.get_parent() else [])):
		var mi := n as MeshInstance3D
		if mi == null:
			continue
		var m := mi.material_override as ShaderMaterial
		if m == null and mi.mesh and mi.mesh.get_surface_count() > 0:
			m = mi.mesh.surface_get_material(0) as ShaderMaterial
		if m and m.shader and m.shader.resource_path.ends_with("dirt_floor.gdshader"):
			var b: Variant = m.get_shader_parameter("base_color")
			var d: Variant = m.get_shader_parameter("dark_color")
			var bc: Color = b if b is Color else Color(0.5, 0.36, 0.23)
			var dc: Color = d if d is Color else Color(0.33, 0.22, 0.13)
			ground_color = bc.lerp(dc, 0.4)
			return


## The dust puffs and mud lumps take the ground's colour.
func _tint_spray() -> void:
	if _spray.has("dust"):
		var c := dust_tint()
		for p: CPUParticles3D in _spray["dust"]:
			var g := p.color_ramp
			if g:
				g.set_color(0, Color(c.r, c.g, c.b, 0.7))
				g.set_color(g.get_point_count() - 1, Color(c.r, c.g, c.b, 0.0))
	if _spray.has("mud"):
		var m := mud_tint()
		for p: CPUParticles3D in _spray["mud"]:
			var g := p.color_initial_ramp
			if g:
				g.set_color(0, m * 0.8)
				g.set_color(g.get_point_count() - 1, m * 1.25)
