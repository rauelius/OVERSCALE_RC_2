extends Node
## The Finale's weather and time of day (Rauel, Nov 11). The race starts in
## the dawn light it always had; as you drive, the sun slides away, day
## turns to a stormy night (dark rolling clouds, the moon rising, heavy
## rain, lightning and thunder), and it's fully dark by the dive into the
## fire realm. No rain underground or in the glass tube. While you're under
## the sea the storm clears, and you come up into a bright, clear day.
##
## Driven by how far the player is along the road (distances set by the
## track builder, tools/build_finale.gd). The light is handed to the dark
## zones (the fire realm, the sea, the clouds) as their "outside" light
## while one is active, and left alone up in the sky realm.

## Route distances (metres) of the stages.
@export var d_slide := 200.0       ## the sun starts sliding away
@export var d_dusk := 700.0        ## the sun's gone: dusk, clouds gather
@export var d_rain := 900.0        ## the rain starts
@export var d_night := 1500.0      ## full night, the moon up
@export var d_under := 3000.0      ## underground (fire realm): no rain
@export var d_surface := 3600.0    ## back up on the coast: the storm again
@export var d_tube := 3800.0       ## into the glass tube: no rain
@export var d_clear := 4100.0      ## under the sea: the storm clears
@export var d_tube_end := 4600.0   ## out of the tube: bright day
@export var d_sky := 5000.0        ## the sky road (the sky realm's own light)
## (Nov 12, Rauel) Coming down the spiral from heaven, the day turns to dusk
## for the estate (and its fireworks and saucers).
@export var d_eve := 9000.0
@export var d_eve_full := 9600.0

var _env: Environment
var _sun: DirectionalLight3D
var _moon: DirectionalLight3D
var _sky: ShaderMaterial
var _route: Path3D
var _rm: Node
var _rain: GPUParticles3D
var _rain_snd: AudioStreamPlayer
var _thunder: AudioStreamPlayer
var _thunder_streams: Array[AudioStream] = []
var _flash := 0.0
var _next_strike := 6.0
var _thunder_in := -1.0
var _realm: Node
var _realm_fog := Color(0.62, 0.74, 0.9)

# The start's light (the photo's dawn), taken at _ready.
var _base_ambient := 0.8
var _base_sun := 1.9
var _base_fog := Color.WHITE
var _base_density := 0.0016
var _base_sky_affect := 0.12
var _base_sun_rot := Vector3.ZERO
var _base_sky_rot := 0.0
var _base_sun_color := Color.WHITE
var _base_bg := 1.0


func _ready() -> void:
	var root := owner if owner else get_parent()
	var we := root.find_child("WorldEnvironment", true, false) as WorldEnvironment
	if we:
		_env = we.environment
		_sky = _env.sky.sky_material as ShaderMaterial if _env.sky else null
		_base_ambient = _env.ambient_light_energy
		_base_fog = _env.fog_light_color
		_base_density = _env.fog_density
		_base_sky_affect = _env.fog_sky_affect
		_base_sky_rot = _env.sky_rotation.y
		_base_bg = _env.background_energy_multiplier
	_sun = root.find_child("Sun", true, false) as DirectionalLight3D
	if _sun:
		_base_sun = _sun.light_energy
		_base_sun_rot = _sun.rotation
		_base_sun_color = _sun.light_color
	_realm = root.find_child("SkyRealm", true, false)
	if _realm:
		_realm_fog = _realm.get("fog_color")
	_moon = DirectionalLight3D.new()
	_moon.name = "Moon"
	_moon.light_color = Color(0.62, 0.7, 0.95)
	_moon.light_energy = 0.0
	_moon.shadow_enabled = false
	add_child(_moon)
	_make_rain()
	for f in ["thunder_roll", "thunder_sharp", "lightning_strike"]:
		_thunder_streams.append(load("res://assets/sfx/finale/%s.ogg" % f))
	_thunder = AudioStreamPlayer.new()
	_thunder.bus = "Ambience"
	add_child(_thunder)


func _make_rain() -> void:
	_rain = GPUParticles3D.new()
	_rain.name = "Rain"
	_rain.amount = 5000
	_rain.lifetime = 0.9
	_rain.preprocess = 0.9
	_rain.local_coords = false
	_rain.visibility_aabb = AABB(Vector3(-50, -60, -50), Vector3(100, 90, 100))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(40, 1, 40)
	pm.direction = Vector3(0.12, -1, 0.05)
	pm.spread = 3.0
	pm.initial_velocity_min = 55.0
	pm.initial_velocity_max = 70.0
	pm.gravity = Vector3(0, -20, 0)
	_rain.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 1.6)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.75, 0.8, 0.9, 0.32)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.billboard_keep_scale = true
	q.material = m
	_rain.draw_pass_1 = q
	_rain.emitting = false
	add_child(_rain)
	_rain_snd = AudioStreamPlayer.new()
	_rain_snd.stream = load("res://assets/sfx/finale/heavy_rain.ogg")
	_rain_snd.bus = "Ambience"
	_rain_snd.volume_db = -60.0
	add_child(_rain_snd)


## How far along the road the player is (metres).
func _progress() -> float:
	if _rm == null or not is_instance_valid(_rm):
		_rm = get_tree().get_first_node_in_group("race_manager")
	if _rm == null:
		return 0.0
	var car = _rm.get("car")
	_route = _rm.get("main_route")
	if car == null or _route == null or not is_instance_valid(car):
		return 0.0
	return _route.curve.get_closest_offset(_route.to_local((car as Node3D).global_position))


func _process(delta: float) -> void:
	var d := _progress()
	# The stages, 0..1 each.
	var slide := smoothstep(d_slide, d_dusk, d)          # the sun slides off
	var night := smoothstep(d_dusk - 100.0, d_night, d)  # dusk to night
	var storm := smoothstep(d_dusk, d_rain + 300.0, d)
	var clear := smoothstep(d_clear - 60.0, d_clear + 60.0, d)
	var eve := smoothstep(d_eve, d_eve_full, d)
	night *= 1.0 - clear
	storm *= 1.0 - clear
	var underground := d > d_under and d < d_surface
	var in_tube := d > d_tube and d < d_tube_end
	var raining := storm > 0.4 and not underground and not in_tube and clear < 0.5
	# Lightning in the storm: a double flash, thunder a moment later.
	_next_strike -= delta
	if storm > 0.6 and not underground and _next_strike <= 0.0:
		_next_strike = randf_range(3.0, 8.0)
		_flash = 1.0
		_thunder_in = randf_range(0.25, 1.4)
	if _thunder_in > 0.0:
		_thunder_in -= delta
		if _thunder_in <= 0.0 and not in_tube:
			_thunder.stream = _thunder_streams[randi() % _thunder_streams.size()]
			_thunder.volume_db = randf_range(-6.0, 0.0) if not underground else -18.0
			_thunder.play()
	_flash = maxf(_flash - delta * 3.5, 0.0)
	var fl := _flash * (0.6 + 0.4 * absf(sin(_flash * 18.0)))
	# The sky.
	if _sky:
		_sky.set_shader_parameter("night", night)
		_sky.set_shader_parameter("storm", storm)
		_sky.set_shader_parameter("clear_day", clear)
		_sky.set_shader_parameter("evening", eve)
		_sky.set_shader_parameter("flash", fl)
	var sky_rot := _base_sky_rot + deg_to_rad(-75.0) * slide * (1.0 - clear)
	# (Nov 11, Rauel: "I didn't see the sun or the moon") Both sit ahead of
	# you over the road: the dawn sun low ahead and to the right (the track
	# lights from there: tools/build_finale.gd), the moon rising ahead and to
	# the right over the night stretch (the road runs north, +z).
	var moon_el := lerpf(-8.0, 13.0, smoothstep(d_dusk, d_night, d))
	var mh := Vector3(-0.4, 0.0, 1.0).normalized()
	var me := deg_to_rad(moon_el)
	var moon_world := Vector3(mh.x * cos(me), sin(me), mh.z * cos(me))
	# (Nov 12: the dusk sun sinks low.)
	var day_rot := Vector3(deg_to_rad(-62.0), deg_to_rad(150.0), 0.0).lerp(Vector3(deg_to_rad(-10.0), deg_to_rad(110.0), 0.0), eve)
	var sun_world := Basis.from_euler(day_rot) * Vector3.BACK
	# The light: the sun slides away with the sky and goes; the moon gives a
	# little cold light; the clear day is high and bright.
	var amb := lerpf(_base_ambient, 0.3, night) + fl * 1.5
	var sun_e := _base_sun * (1.0 - smoothstep(0.0, 0.8, slide)) * (1.0 - night)
	var fog := _base_fog.lerp(Color(0.05, 0.06, 0.09), night).lerp(Color(0.12, 0.13, 0.16), storm * 0.5)
	var dens := lerpf(_base_density, 0.004, storm)
	var aff := lerpf(_base_sky_affect, 0.22, storm)   # (the moon shows through)
	if clear > 0.0:
		amb = lerpf(amb, 0.85, clear)
		sun_e = lerpf(sun_e, 1.8, clear)
		fog = fog.lerp(Color(0.52, 0.7, 1.0), clear)
		dens = lerpf(dens, 0.0007, clear)
		aff = lerpf(aff, 0.15, clear)
	if eve > 0.0:
		# (Nov 12, Rauel: "should be darker": late dusk, nearly night.)
		amb = lerpf(amb, 0.24, eve)
		sun_e = lerpf(sun_e, 0.6, eve)
		fog = fog.lerp(Color(0.3, 0.2, 0.28), eve)
		dens = lerpf(dens, 0.0015, eve)
		aff = lerpf(aff, 0.3, eve)
	var dawn_world := Vector3.UP
	if _sun:
		var rot := _base_sun_rot
		rot.y += deg_to_rad(-75.0) * slide
		rot.x = lerpf(_base_sun_rot.x, deg_to_rad(4.0), slide)   # (dipping under)
		# (The drawn sun: where the light comes from, before the clear day.)
		dawn_world = Basis.from_euler(rot) * Vector3.BACK
		if clear > 0.0:
			rot = rot.lerp(day_rot, clear)
		_sun.rotation = rot
		_sun.light_color = _base_sun_color.lerp(Color(1.0, 0.97, 0.9), clear).lerp(Color(1.0, 0.55, 0.32), eve)
	if _sky:
		var to_sky := Basis(Vector3.UP, -sky_rot)
		_sky.set_shader_parameter("moon_dir", to_sky * moon_world)
		_sky.set_shader_parameter("sun_dir", to_sky * sun_world)
		var dawn := to_sky * dawn_world
		_sky.set_shader_parameter("dawn_sun", Vector4(dawn.x, dawn.y, dawn.z, (1.0 - night) * (1.0 - clear)))
	_moon.global_transform.basis = Basis.looking_at(-Vector3(moon_world.x, maxf(moon_world.y, 0.05), moon_world.z))
	_moon.light_energy = 0.5 * night * smoothstep(-5.0, 10.0, moon_el) + fl * 1.2
	var realm_on := _realm != null and bool(_realm.get("_on"))
	if _env:
		_env.sky_rotation.y = sky_rot
		_env.background_energy_multiplier = lerpf(lerpf(_base_bg, 1.0, clear), 0.5, eve)
		var dz := DarkZone.active_zone()
		if realm_on:
			# (Up in the sky the realm has the fog; coming down the spiral
			# the light still turns to dusk.)
			if eve > 0.0:
				_env.ambient_light_energy = amb
				if _sun:
					_sun.light_energy = sun_e
			if _realm:
				_realm.set("fog_color", _realm_fog.lerp(Color(0.3, 0.2, 0.28), eve))
		elif dz != null:
			dz.rebase_env(amb, sun_e, fog, dens, aff)
		else:
			_env.ambient_light_energy = amb
			_env.fog_light_color = fog
			_env.fog_density = dens
			_env.fog_sky_affect = aff
			if _sun:
				_sun.light_energy = sun_e
	# The rain follows the camera; its sound fades in and out.
	var cam := get_viewport().get_camera_3d()
	if cam:
		_rain.global_position = cam.global_position + Vector3(0, 22, 0) - cam.global_basis.z * 14.0
	_rain.emitting = raining
	var target_db := lerpf(-40.0, -2.0, clampf((storm - 0.4) / 0.6, 0.0, 1.0)) if raining else -60.0
	_rain_snd.volume_db = move_toward(_rain_snd.volume_db, target_db, delta * 30.0)
	if _rain_snd.volume_db > -55.0 and not _rain_snd.playing:
		_rain_snd.play()
	elif _rain_snd.volume_db <= -59.0 and _rain_snd.playing:
		_rain_snd.stop()
