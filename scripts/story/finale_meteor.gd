extends Node3D
## (Nov 12, Rauel) The Finale's last surprise: as you leave heaven's bright
## orb and start down the spiral, a giant burning meteor roars past over the
## cars, diving down the middle of the spiral toward El Viento Estate, and
## a bright white beam from Doctrine (Ernesto's car) blows it to pieces over
## the house, long before the finish: a blinding flash and Rauel's nuclear
## blast. (Nov 12, Rauel's playtest: it came far too late, at the finish
## line; it now starts as you leave the orb.)
## Starts when the player passes route distance `d_trigger`. This node sits
## at the estate (where the meteor is headed).

@export var d_trigger := 0.0
## It roars over the road this far ahead of where the player will be when
## it gets there (the spiral turns, so it has to be worked out along the
## road), and this high, on its way to the house.
@export var via_ahead := 110.0
@export var via_above := 45.0
@export var via_xz := Vector2.ZERO   # (no longer used)
## How far behind that it comes from, and how fast (m/s).
@export var lead_in := 380.0
@export var speed := 110.0
## Where it's struck: this far above the estate.
@export var burst_height := 200.0
## The beam fires this long before it would reach the house.
@export var beam_before := 1.0
var fall_time := 8.0
var beam_at := 1.0e9
var _q := Vector3.ZERO
var _t1 := 3.0     # when it's over the road
## After it's gone over you it slows (it's far off, heading for the house),
## and the beam fires once it's in front of your camera (the spiral turns
## you round), or just before it would reach the house.
@export var speed_after := 32.0
@export var meteor_radius := 75.0
@export var blast: AudioStream
@export var rumble: AudioStream

var _t := -1.0
var _done := false
var _check := 0.0
var _meteor: Node3D
var _trail: GPUParticles3D
var _from := Vector3.ZERO
var _to := Vector3.ZERO
var _beam: MeshInstance3D
var _beam_mat: ShaderMaterial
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
		if _t < _t1:
			_meteor.global_position = _from.lerp(_q, _t / _t1)
		else:
			_meteor.global_position = _q.lerp(_to, clampf((_t - _t1) / (fall_time - _t1), 0.0, 1.0))
		if beam_at > 1.0e8 and _t > _t1 + 1.5 and (_t >= fall_time - beam_before or _in_view(_meteor.global_position)):
			beam_at = _t
		_meteor.rotate_x(delta * 0.6)
		_meteor.rotate_z(delta * 0.4)
		_trail.global_position = _meteor.global_position
	if _t >= beam_at and not _boomed:
		_fire_beam()
	if _beam and _beam.visible:
		_aim_beam()
		var bt := _t - beam_at
		_beam_mat.set_shader_parameter("energy", 6.0 * clampf(1.0 - (bt - 0.5) / 0.6, 0.0, 1.0))
		if bt > 1.1:
			_beam.visible = false
	if _t >= beam_at + 0.35 and not _boomed:
		_boom()
	if _boomed:
		var ft := _t - beam_at - 0.35
		var s := 20.0 + ft * 260.0
		_flash.scale = Vector3.ONE * s
		_flash_mat.set_shader_parameter("energy", 8.0 * clampf(1.0 - ft / 2.2, 0.0, 1.0))
		if _screen:
			_screen.color.a = clampf(0.9 - ft / 1.6, 0.0, 0.9)
		if ft > 2.4:
			_flash.visible = false
			if _screen:
				_screen.get_parent().queue_free()
				_screen = null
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


func _start() -> void:
	var rm0 := get_tree().get_first_node_in_group("race_manager")
	var car = rm0.get("car") if rm0 else null
	var route = rm0.get("main_route") if rm0 else null
	_to = global_position + Vector3.UP * burst_height
	var q := global_position + Vector3.UP * 500.0
	if car and route and is_instance_valid(car):
		# Where the car will be when the meteor gets there, then on along
		# the road from that: ahead of the camera at that moment.
		var c: Curve3D = (route as Path3D).curve
		var d := c.get_closest_offset((route as Path3D).to_local((car as Node3D).global_position))
		var v := clampf(((car as Node3D).get("velocity") as Vector3).length(), 20.0, 70.0) if (car as Node3D).get("velocity") != null else 40.0
		var at := minf(d + v * lead_in / speed + via_ahead, c.get_baked_length())
		q = (route as Path3D).to_global(c.sample_baked(at)) + Vector3.UP * via_above
	var dir := (_to - q).normalized()
	_q = q
	_from = q - dir * lead_in
	_t1 = lead_in / speed
	fall_time = _t1 + q.distance_to(_to) / speed_after
	beam_at = 1.0e9
	_t = float(OS.get_environment("METEOR_SKIP")) if OS.get_environment("METEOR_SKIP") != "" else 0.0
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
	pm.emission_sphere_radius = meteor_radius * 0.8
	pm.gravity = Vector3.ZERO
	pm.initial_velocity_min = 2.0
	pm.initial_velocity_max = 8.0
	pm.scale_min = 0.7
	pm.scale_max = 1.3
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 2.4))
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
	puff.radius = meteor_radius * 0.6
	puff.height = meteor_radius * 1.2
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
		roar.volume_db = 10.0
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


## Doctrine: the one car that isn't the player's.
func _doctrine() -> Node3D:
	var rm := get_tree().get_first_node_in_group("race_manager")
	var mine = rm.get("car") if rm else null
	for c in get_tree().get_nodes_in_group("cars"):
		if c != mine:
			return c as Node3D
	return null


func _fire_beam() -> void:
	if _beam:
		return
	if OS.get_environment("METEOR_LOG") != "":
		print("METEOR BEAM at t=%.1f" % _t)
		_log()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 7.0
	cyl.bottom_radius = 3.0
	cyl.height = 1.0
	cyl.radial_segments = 16
	cyl.cap_top = false
	cyl.cap_bottom = false
	_beam_mat = _glow(Color(1.0, 1.0, 1.0), 6.0)
	_beam = MeshInstance3D.new()
	_beam.name = "Beam"
	_beam.mesh = cyl
	_beam.material_override = _beam_mat
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_beam)
	var outer := CylinderMesh.new()
	outer.top_radius = 18.0
	outer.bottom_radius = 8.0
	outer.height = 1.0
	outer.radial_segments = 16
	outer.cap_top = false
	outer.cap_bottom = false
	var om := _glow(Color(0.75, 0.88, 1.0), 1.2, true)
	om.set_shader_parameter("alpha", 0.45)
	var glow := MeshInstance3D.new()
	glow.mesh = outer
	glow.material_override = om
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_beam.add_child(glow)
	_aim_beam()


func _aim_beam() -> void:
	var doc := _doctrine()
	var a := (doc.global_position if doc else global_position) + Vector3.UP * 3.0
	var b := _meteor.global_position if _meteor else _to
	var v := b - a
	var len := v.length()
	if len < 1.0:
		return
	var up := v / len
	var side := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	var basis := Basis(side, up, side.cross(up)) * Basis.from_scale(Vector3(1.0, len, 1.0))
	_beam.global_transform = Transform3D(basis, a + v * 0.5)


func _boom() -> void:
	_boomed = true
	var at := _meteor.global_position
	_meteor.queue_free()
	_meteor = null
	_trail.emitting = false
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
	_screen.color = Color(1.0, 1.0, 0.97, 0.9)
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	_screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(_screen)
	add_child(cl)
	if blast:
		var s := AudioStreamPlayer.new()
		s.stream = blast
		s.bus = "SFX"
		s.volume_db = 2.0
		add_child(s)
		s.play()
	for cam in get_tree().get_nodes_in_group("chase_camera"):
		if cam.has_method("shake"):
			cam.call("shake", 1.0)


## Is it in front of the camera, well inside the picture?
func _in_view(p: Vector3) -> bool:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return false
	var to := (p - cam.global_position).normalized()
	return (-cam.global_basis.z).dot(to) > cos(deg_to_rad(28.0))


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
