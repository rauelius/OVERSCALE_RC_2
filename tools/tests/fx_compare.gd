extends SceneTree
## Side-by-side picture for Rauel (Dec 8): the painted shockwave ring and boost
## flames on the left, the code-made ones (shaders/fx/) on the right, at three
## ages each; below them the code-made swirl and sparks (nothing painted to match).
##   OUT=/path/fx_compare.png xvfb-run -a -s "-screen 0 1600x900x24" godot --path . \
##     --resolution 1600x900 --rendering-method forward_plus --rendering-driver vulkan -s res://tools/tests/fx_compare.gd
var f := 0
var cam: Camera3D


func _mat(path: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path) as Shader
	return m


func _initialize() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.2, 0.22, 0.27)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.6, 0.65)
	env.ambient_light_energy = 0.8
	env.glow_enabled = true   # the PC game has glow on
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	root.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 30)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(0.2, 0.2, 0.22)
	ground.material_override = gm
	ground.position = Vector3(0, 0, 4)
	root.add_child(ground)

	# Left: the painted ones, frozen on a frame of their sheet (what the game plays).
	var ring_tex := VFX.tex("ring_heavy_4x4")
	var frames := [3, 7, 11]
	for i in 3:
		var x := -14.6 + 5.2 * i
		var s := Sprite3D.new()
		s.texture = ring_tex
		s.hframes = 4
		s.vframes = 4
		s.frame = frames[i]
		s.pixel_size = 4.2 / (float(ring_tex.get_width()) / 4.0)
		s.material_override = VFX.sprite_material(ring_tex, false)
		(s.material_override as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
		s.axis = Vector3.AXIS_Y
		s.scale = Vector3(1.0, 1.0, 1.6)
		s.position = Vector3(x, 0.12, -4.0)
		root.add_child(s)
		var ft := VFX.tex("boost_flame_%d" % i)
		var c := Sprite3D.new()
		c.texture = ft
		c.pixel_size = 3.0 / float(ft.get_width())
		c.material_override = VFX.sprite_material(ft, true)
		c.position = Vector3(x, 1.2, 3.0)
		root.add_child(c)

	# Right: the code-made ones at the same three stages.
	var ring_m := _mat("res://shaders/fx/fx_ground_ring.gdshader")
	var wall_m := _mat("res://shaders/fx/fx_shock_wall.gdshader")
	var flame_m := _mat("res://shaders/fx/fx_boost_flame.gdshader")
	var swirl_m := _mat("res://shaders/fx/fx_swirl.gdshader")
	flame_m.set_shader_parameter("mesh_height", 2.2)
	wall_m.set_shader_parameter("mesh_height", 1.2)
	var ages := [0.25, 0.55, 0.85]
	var powers := [0.3, 0.65, 1.0]
	for i in 3:
		var x := 4.2 + 5.2 * i
		var r := MeshInstance3D.new()
		var rp := PlaneMesh.new()
		rp.size = Vector2(4.8, 4.8)
		r.mesh = rp
		r.material_override = ring_m
		r.position = Vector3(x, 0.05, -4.0)
		root.add_child(r)
		r.set_instance_shader_parameter("age", ages[i])
		var w := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 2.1
		cm.bottom_radius = 2.1
		cm.height = 1.2
		cm.radial_segments = 48
		cm.rings = 8
		cm.cap_top = false
		cm.cap_bottom = false
		w.mesh = cm
		w.material_override = wall_m
		w.position = Vector3(x, 0.6, -4.0)
		root.add_child(w)
		w.set_instance_shader_parameter("age", ages[i])
		var fl := MeshInstance3D.new()
		var fm := CylinderMesh.new()
		fm.top_radius = 0.0
		fm.bottom_radius = 0.35
		fm.height = 2.2
		fm.radial_segments = 24
		fm.rings = 12
		fm.cap_top = false
		fm.cap_bottom = false
		fl.mesh = fm
		fl.material_override = flame_m
		fl.position = Vector3(x, 1.2, 3.0)
		fl.rotation_degrees = Vector3(0, 0, -90)   # nozzle on the left, tip toward the right
		root.add_child(fl)
		fl.set_instance_shader_parameter("power", powers[i])
		# Row 3: swirl at three ages.
		var sw := MeshInstance3D.new()
		var sp := PlaneMesh.new()
		sp.size = Vector2(3.8, 3.8)
		sw.mesh = sp
		sw.material_override = swirl_m
		sw.position = Vector3(x, 0.05, 10.0)
		root.add_child(sw)
		sw.set_instance_shader_parameter("age", ages[i])

	# Row 3, left: grind sparks.
	var ps := CPUParticles3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.025, 0.25, 0.025)
	bm.material = _mat("res://shaders/fx/fx_spark.gdshader")
	ps.mesh = bm
	ps.amount = 60
	ps.lifetime = 0.9
	ps.preprocess = 0.6
	ps.direction = Vector3(0.6, 1.0, 0.0)
	ps.spread = 35.0
	ps.initial_velocity_min = 3.0
	ps.initial_velocity_max = 6.0
	ps.gravity = Vector3(0, -9.0, 0)
	ps.particle_flag_align_y = true
	ps.position = Vector3(-9.4, 0.2, 10.0)
	root.add_child(ps)

	cam = Camera3D.new()
	cam.fov = 52.0
	root.add_child(cam)
	if OS.get_environment("CAM") == "flames":
		cam.fov = 40.0
		cam.look_at_from_position(Vector3(0, 3.0, 12.0), Vector3(0, 1.2, 3.0))
	else:
		cam.look_at_from_position(Vector3(0, 17, 25), Vector3(0, 0, 3.5))
	cam.current = true


func _process(_d: float) -> bool:
	f += 1
	if f == 12:
		root.get_texture().get_image().save_png(OS.get_environment("OUT"))
		return true
	return false
