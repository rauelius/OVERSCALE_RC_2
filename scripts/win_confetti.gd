class_name WinConfetti
extends RefCounted
## (Dec 8, Rauel Q9-Q13, Q37) Win confetti: when a player finishes 1st, one
## big burst of bright mixed-colour confetti pops up around the car at the
## finish line and flutters down for about 4 seconds. It's in the world, so
## every screen that sees the line sees it; fewer pieces on phones and on
## Low. The replay shows it too.

const COLORS := [Color(1.0, 0.2, 0.25), Color(1.0, 0.8, 0.1), Color(0.2, 0.85, 0.35),
	Color(0.2, 0.55, 1.0), Color(0.9, 0.3, 0.95), Color(1.0, 0.55, 0.1), Color(0.3, 0.95, 0.95)]


static func burst(parent: Node, at: Vector3, speed_k := 1.0) -> CPUParticles3D:
	if parent == null or not parent.is_inside_tree():
		return null
	if not SurfaceFx.enabled():   # (RC 2, Q39) tuning.cfg [ground_fx] enabled = false
		return null
	var st := parent.get_node_or_null("/root/Settings")
	var q := str(st.quality) if st else "high"
	var phone := q == "phone" or q == "entry" or OS.has_feature("mobile")
	var p := CPUParticles3D.new()
	p.name = "WinConfetti"
	p.one_shot = true
	p.explosiveness = 0.85
	p.amount = 110 if phone else (170 if q == "low" else 280)
	p.lifetime = 4.0
	p.local_coords = false
	p.speed_scale = speed_k
	p.particle_flag_rotate_y = true
	var quad := QuadMesh.new()
	quad.size = Vector2(0.11, 0.07)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.6
	m.disable_receive_shadows = true
	quad.material = m
	p.mesh = quad
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 1.2
	p.direction = Vector3.UP
	p.spread = 60.0
	p.initial_velocity_min = 3.5
	p.initial_velocity_max = 6.5
	p.gravity = Vector3(0, -3.0, 0)
	p.damping_min = 2.0
	p.damping_max = 3.5
	p.angular_velocity_min = -720.0
	p.angular_velocity_max = 720.0
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.scale_amount_min = 0.8
	p.scale_amount_max = 1.3
	var cols := Gradient.new()
	cols.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	cols.offsets = PackedFloat32Array(range(COLORS.size()).map(func(i): return float(i) / COLORS.size()))
	cols.colors = PackedColorArray(COLORS)
	p.color_initial_ramp = cols
	# (Fades out only at the very end.)
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.85, 1.0])
	fade.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	p.color_ramp = fade
	parent.add_child(p)
	p.global_position = at + Vector3.UP * 0.4
	p.emitting = true
	p.finished.connect(p.queue_free)
	return p
