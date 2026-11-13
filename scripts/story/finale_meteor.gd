extends Node3D
## (Nov 12, Rauel) The Finale's epic last surprise, all the way down the
## spiral from heaven: as you come out of the bright orb a giant burning
## meteor swoops in and falls with you, out beyond the spiral, always a
## little ahead of you on the outside, on its way down to El Viento Estate.
## Near the bottom, flying saucers race over the road above you and ram it,
## blowing it to pieces: a flash and Rauel's nuclear blast, which drowns
## out everything (the music too) and then lets it come back, with the run
## to the estate still to drive. (Nov 12, Rauel: no beam from Doctrine: it
## looked wrong; saucers crash into it instead.)
## It's scenery only: it keeps `orbit` metres out from the spiral's middle
## (the road is 120 out), so it never touches the road.
## (Rauel's playtests: it came far too late; it was hidden; it went through
## the cars; then it was over in six seconds. "It should be seen throughout
## that last stretch... following them sort of".)
## This node sits at the estate.

## Route distances: where it starts (inside the orb) and where it's blown up
## (the saucers set off `saucer_time` seconds of your driving before that).
@export var d_trigger := 0.0
@export var d_beam := 0.0
## The spiral's middle (x, z), how far out from it the meteor keeps, how far
## ahead of you along the road it stays (metres of road), and how high above
## the road there.
@export var axis := Vector2.ZERO
@export var orbit := 360.0
@export var lead := 135.0
@export var rise := 50.0
## It swoops in from this far out and up, over this long.
@export var swoop := Vector3(260.0, 320.0, 0.0)
@export var swoop_time := 3.5
@export var saucers := 3
@export var saucer_time := 4.0
## The blast recording opens with two seconds of silence and ten of low
## rumble; the roar itself starts here (Rauel never heard it: the race was
## over first).
@export var blast_from := 12.3
## Everything else drops this far (dB) under the blast, holds, then returns.
@export var duck_db := 30.0
@export var duck_hold := 4.0
@export var duck_back := 5.0
var beam_at := 1.0e9     # when the saucers hit
var _ships: Array = []   # [node, start, side, delay, lamps, light]
var _ships_t := -1.0
var _ducked := 0.0       # dB taken off the other buses right now
var _blast_player: AudioStreamPlayer
var _u := 0.0        # the road distance it's level with
var _route: Path3D
var _car: Node3D
@export var meteor_radius := 45.0
@export var blast: AudioStream
@export var rumble: AudioStream

var _t := -1.0
var _done := false
var _check := 0.0
var _meteor: Node3D
var _trail: GPUParticles3D
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _flash: MeshInstance3D
var _flash_mat: ShaderMaterial
var _screen: ColorRect
var _boomed := false


func _process(delta: float) -> void:
	if _done:
		return
	if _t < 0.0:
		_check -= delta
		if _check > 0.0:
			return
		_check = 0.1
		var rm := get_tree().get_first_node_in_group("race_manager")
		if rm == null:
			return
		var car = rm.get("car")
		var route = rm.get("main_route")
		if car == null or route == null or not is_instance_valid(car):
			return
		var d: float = (route as Path3D).curve.get_closest_offset((route as Path3D).to_local((car as Node3D).global_position))
		if d >= d_trigger or OS.get_environment("METEOR") == "1":
			_start()
		return
	_t += delta
	if OS.get_environment("METEOR_LOG") != "" and _meteor and Engine.get_process_frames() % 15 == 0:
		_log()
	if _meteor and not _boomed:
		var d := _car_d()
		# Ahead of you by `lead`, never going back, and never standing still.
		_u = maxf(_u + 6.0 * delta, lerpf(_u, maxf(_u, d + lead), 1.0 - exp(-3.0 * delta)))
		_meteor.global_position = _spot(_u) + _swoop_offset()
		if _ships_t < 0.0 and d >= d_beam - saucer_time * 45.0:
			_launch()
		_meteor.rotate_x(delta * 0.6)
		_meteor.rotate_z(delta * 0.4)
		_trail.global_position = _meteor.global_position
	if _ships_t >= 0.0:
		_ships_t += delta
		_fly_ships()
		if not _boomed and _ships_t >= saucer_time:
			beam_at = _t
			_boom()
	if _boomed:
		var ft := _t - beam_at
		_duck(ft)
		# (Scenery only: the flash stops short of the road.)
		var s := minf(20.0 + ft * 260.0, maxf(orbit - 180.0, 60.0))
		_flash.scale = Vector3.ONE * s
		_flash_mat.set_shader_parameter("energy", 8.0 * clampf(1.0 - ft / 2.2, 0.0, 1.0))
		if _screen:
			_screen.color.a = clampf(0.6 - ft / 1.5, 0.0, 0.6)
		if ft > 2.4:
			_flash.visible = false
			if _screen:
				_screen.get_parent().queue_free()
				_screen = null
		if ft > duck_hold + duck_back + 0.1:
			_done = true


func _glow(c: Color, energy: float, additive := false) -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled, depth_draw_never%s;
uniform vec3 col : source_color = vec3(1.0);
uniform float energy = 1.0;
uniform float alpha = 1.0;
void fragment() {
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = col * energy;
	ALPHA = alpha * clamp(energy, 0.0, 1.0) * mix(0.35, 1.0, facing);
}
""" % (", blend_add" if additive else "")
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("col", Vector3(c.r, c.g, c.b))
	m.set_shader_parameter("energy", energy)
	return m


## How far along the road the player is.
func _car_d() -> float:
	if _car == null or not is_instance_valid(_car) or _route == null:
		return _u - lead
	return _route.curve.get_closest_offset(_route.to_local(_car.global_position))


## Its place when level with road distance `u`: straight out from the
## spiral's middle through the road there, `orbit` out.
func _spot(u: float) -> Vector3:
	var p := _route.to_global(_route.curve.sample_baked(clampf(u, 0.0, _route.curve.get_baked_length())))
	var out := Vector2(p.x - axis.x, p.z - axis.y).normalized()
	return Vector3(axis.x + out.x * orbit, p.y + rise, axis.y + out.y * orbit)


## Swooping in at the start: further out and high above, easing in.
func _swoop_offset() -> Vector3:
	var k := 1.0 - smoothstep(0.0, swoop_time, _t)
	if k <= 0.0:
		return Vector3.ZERO
	var at := _spot(_u)
	var out := Vector3(at.x - axis.x, 0.0, at.z - axis.y).normalized()
	return (out * swoop.x + Vector3.UP * swoop.y) * k * k


func _start() -> void:
	var rm0 := get_tree().get_first_node_in_group("race_manager")
	_car = rm0.get("car") if rm0 else null
	_route = rm0.get("main_route") if rm0 else null
	beam_at = 1.0e9
	_t = 0.0
	_u = _car_d() + lead
	_to = global_position
	_from = _spot(_u) + _swoop_offset()
	# The meteor: a big dark rock, burning orange, in a fiery glow.
	_meteor = Node3D.new()
	_meteor.name = "Meteor"
	add_child(_meteor)
	var rock := SphereMesh.new()
	rock.radius = meteor_radius
	rock.height = meteor_radius * 1.7
	rock.radial_segments = 9
	rock.rings = 6
	var rm := StandardMaterial3D.new()
	rm.albedo_color = Color(0.22, 0.16, 0.12)
	rm.roughness = 1.0
	rm.emission_enabled = true
	rm.emission = Color(1.0, 0.35, 0.05)
	rm.emission_energy_multiplier = 1.4
	var mi := MeshInstance3D.new()
	mi.mesh = rock
	mi.material_override = rm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_meteor.add_child(mi)
	var halo := SphereMesh.new()
	halo.radius = meteor_radius * 1.45
	halo.height = meteor_radius * 2.9
	var hm := MeshInstance3D.new()
	hm.mesh = halo
	var hmat := _glow(Color(1.0, 0.45, 0.1), 1.6, true)
	hmat.set_shader_parameter("alpha", 0.5)
	hm.material_override = hmat
	_meteor.add_child(hm)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.5, 0.2)
	l.light_energy = 6.0
	l.omni_range = 400.0
	_meteor.add_child(l)
	# Its fiery trail.
	_trail = GPUParticles3D.new()
	_trail.amount = 260
	_trail.lifetime = 2.6
	_trail.local_coords = false
	_trail.visibility_aabb = AABB(Vector3(-3000, -2000, -3000), Vector3(6000, 4000, 6000))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = meteor_radius * 0.5
	pm.gravity = Vector3.ZERO
	pm.initial_velocity_min = 2.0
	pm.initial_velocity_max = 8.0
	pm.scale_min = 0.7
	pm.scale_max = 1.3
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 1.6))
	var ct := CurveTexture.new()
	ct.curve = curve
	pm.scale_curve = ct
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 0.85, 0.4, 1.0))
	grad.set_color(1, Color(0.25, 0.1, 0.05, 0.0))
	grad.add_point(0.3, Color(1.0, 0.4, 0.05, 0.9))
	var gt := GradientTexture1D.new()
	gt.gradient = grad
	pm.color_ramp = gt
	_trail.process_material = pm
	var puff := SphereMesh.new()
	# (Small puffs: the trail mustn't billow over a road.)
	puff.radius = meteor_radius * 0.35
	puff.height = meteor_radius * 0.7
	puff.radial_segments = 8
	puff.rings = 4
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.vertex_color_use_as_albedo = true
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	puff.material = pmat
	_trail.draw_pass_1 = puff
	add_child(_trail)
	_trail.global_position = _from
	_trail.emitting = true
	_meteor.global_position = _from
	# Its roar, going by.
	if ResourceLoader.exists("res://assets/sfx/fire_loop.wav"):
		var roar := AudioStreamPlayer3D.new()
		roar.stream = load("res://assets/sfx/fire_loop.wav")
		roar.bus = "SFX"
		roar.volume_db = 5.0
		roar.unit_size = 220.0
		roar.max_distance = 2500.0
		_meteor.add_child(roar)
		roar.play()
	if rumble:
		var r := AudioStreamPlayer.new()
		r.stream = rumble
		r.bus = "SFX"
		r.volume_db = -3.0
		add_child(r)
		r.play()


## The saucers: they come from behind and above you, race over the road
## over your head and out to the meteor, and ram it.
func _launch() -> void:
	_ships_t = 0.0
	var ufo := load("res://scripts/story/finale_ufos.gd")
	var fwd := Vector3.FORWARD
	var at := global_position
	if _car and is_instance_valid(_car):
		fwd = -_car.global_basis.z
		at = _car.global_position
	fwd.y = 0.0
	fwd = fwd.normalized()
	var right := fwd.cross(Vector3.UP)
	for i in saucers:
		var n := Node3D.new()
		n.name = "Rammer%d" % i
		add_child(n)
		var made: Array = ufo.build(n)
		n.scale = Vector3.ONE * 1.6
		var side := (float(i) - float(saucers - 1) * 0.5) * 26.0
		var start := at - fwd * (150.0 + 30.0 * i) + right * side + Vector3.UP * (38.0 + 8.0 * i)
		n.global_position = start
		if i == 0 and ResourceLoader.exists("res://assets/sfx/ufo_hum_loop.wav"):
			var hum := AudioStreamPlayer3D.new()
			hum.stream = load("res://assets/sfx/ufo_hum_loop.wav")
			hum.bus = "SFX"
			hum.volume_db = 4.0
			hum.unit_size = 60.0
			hum.max_distance = 800.0
			hum.pitch_scale = 1.5
			n.add_child(hum)
			hum.play()
		_ships.append([n, start, side, 0.12 * i, made[0], made[1]])


func _fly_ships() -> void:
	if _boomed and _ships.is_empty():
		return
	var target := _meteor.global_position if _meteor else _to
	for sh: Array in _ships:
		var n := sh[0] as Node3D
		if not is_instance_valid(n):
			continue
		# From behind you, low over the road over your head, then out and
		# up to the meteor, faster and faster.
		var k := clampf((_ships_t - float(sh[3])) / (saucer_time - float(sh[3])), 0.0, 1.0)
		k = pow(k, 1.5)
		var a: Vector3 = sh[1]
		var over := a
		if _car and is_instance_valid(_car):
			var f := -_car.global_basis.z
			f.y = 0.0
			over = _car.global_position + f.normalized() * 60.0 + f.cross(Vector3.UP).normalized() * float(sh[2]) + Vector3.UP * 30.0
		var p := a.lerp(over, k).lerp(over.lerp(target, k), k)
		var was := n.global_position
		n.global_position = p
		n.rotation = Vector3(0.0, _t * 3.0, 0.0)
		var v := p - was
		if v.length() > 0.01:
			n.rotation.z = clampf(v.normalized().y, -0.5, 0.5)
		load("res://scripts/story/finale_ufos.gd").blink(sh[4], sh[5] as OmniLight3D, _t * 2.0, float(sh[3]) * 5.0, k > 0.8)


## Everything but the blast drops under it, holds, then comes back
## (the Music, SFX, Ambience and Voice buses; the blast plays on Master).
## The change is tracked, so the player's own volume settings are kept.
func _duck(ft: float) -> void:
	var want := duck_db * (clampf(ft / 0.15, 0.0, 1.0) if ft < duck_hold else clampf(1.0 - (ft - duck_hold) / duck_back, 0.0, 1.0))
	_set_duck(want)
	if _blast_player and is_instance_valid(_blast_player) and ft > duck_hold:
		_blast_player.volume_db = lerpf(3.0, -30.0, clampf((ft - duck_hold) / (duck_back + 4.0), 0.0, 1.0))


func _set_duck(want: float) -> void:
	if is_equal_approx(want, _ducked):
		return
	for bus in ["Music", "SFX", "Ambience", "Voice"]:
		var i := AudioServer.get_bus_index(bus)
		if i >= 0:
			AudioServer.set_bus_volume_db(i, AudioServer.get_bus_volume_db(i) - (want - _ducked))
	_ducked = want


func _exit_tree() -> void:
	_set_duck(0.0)


func _boom() -> void:
	_boomed = true
	var at := _meteor.global_position
	_meteor.queue_free()
	_meteor = null
	_trail.emitting = false
	for sh: Array in _ships:
		if is_instance_valid(sh[0]):
			(sh[0] as Node).queue_free()
	_ships.clear()
	# A white flash swelling out where it was, and the screen whited out.
	var sp := SphereMesh.new()
	sp.radius = 1.0
	sp.height = 2.0
	_flash_mat = _glow(Color(1.0, 0.98, 0.92), 8.0, true)
	_flash = MeshInstance3D.new()
	_flash.mesh = sp
	_flash.material_override = _flash_mat
	add_child(_flash)
	_flash.global_position = at
	var cl := CanvasLayer.new()
	cl.layer = 60
	_screen = ColorRect.new()
	_screen.color = Color(1.0, 1.0, 0.97, 0.6)   # (a flash, the road still seen)
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(_screen)
	add_child(cl)
	if blast:
		_blast_player = AudioStreamPlayer.new()
		_blast_player.stream = blast
		_blast_player.bus = "Master"
		_blast_player.volume_db = 3.0
		add_child(_blast_player)
		_blast_player.play(blast_from)
	_duck(0.15)
	for cam in get_tree().get_nodes_in_group("chase_camera"):
		if cam.has_method("shake"):
			cam.call("shake", 1.0)


## (Testing: METEOR_LOG=1) Where the meteor is from the player's car.
func _log() -> void:
	var rm := get_tree().get_first_node_in_group("race_manager")
	var car = rm.get("car") if rm else null
	if car == null or not is_instance_valid(car):
		return
	var c := car as Node3D
	var to := _meteor.global_position - c.global_position
	var fwd := -c.global_basis.z
	var route: Path3D = rm.get("main_route")
	var d := route.curve.get_closest_offset(route.to_local(c.global_position))
	print("METEOR t=%.1f dist=%d ahead_angle=%d up=%d car_d=%d of %d" % [_t, int(to.length()),
		int(rad_to_deg(Vector2(fwd.x, fwd.z).angle_to(Vector2(to.x, to.z)))), int(to.y), int(d), int(route.curve.get_baked_length())])
