extends SceneTree
## Renders an item's model for its icon (raw render; the outline and glow
## are added by tools/finish_icon.py).
## xvfb-run godot --path . --script res://tools/make_item_icon.gd -- <drone|sus> <out.png>

var vp: SubViewport
var f := 0


func _initialize() -> void:
	vp = SubViewport.new()
	vp.size = Vector2i(512, 512)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_8X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.85, 0.85, 0.95)
	env.environment.ambient_light_energy = 0.9
	env.environment.glow_enabled = true
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 35, 0)
	sun.light_energy = 1.6
	vp.add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-10, 210, 0)
	rim.light_energy = 1.0
	rim.light_color = Color(0.6, 0.8, 1.0)
	vp.add_child(rim)
	var args := OS.get_cmdline_user_args()
	if args.size() > 0 and args[0] == "sus":
		vp.add_child(_fedora())
	else:
		var d := DroneAttack.new()
		vp.add_child(d)
		d.process_mode = Node.PROCESS_MODE_DISABLED
		d._build()
		d._hum.stop()
		d.scale = Vector3.ONE
		d.rotation_degrees = Vector3(-12, 30, 8)
	var cam := Camera3D.new()
	cam.fov = 30
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.1, -2.0), Vector3(0, 0, 0))
	cam.current = true


func _process(_d: float) -> bool:
	f += 1
	if f == 30:
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		var args := OS.get_cmdline_user_args()
		img.save_png(args[1] if args.size() > 1 else "/tmp/item_raw.png")
		quit()
	return false


## The Track-Sus fedora, glowing gold.
func _fedora() -> Node3D:
	var hat := Node3D.new()
	var felt := StandardMaterial3D.new()
	felt.albedo_color = Color(0.12, 0.1, 0.09)
	felt.roughness = 0.55
	felt.rim_enabled = true
	felt.rim = 1.0
	felt.rim_tint = 0.0
	var band := StandardMaterial3D.new()
	band.albedo_color = Color(0.85, 0.1, 0.06)
	band.emission_enabled = true
	band.emission = Color(1.0, 0.25, 0.05)
	band.emission_energy_multiplier = 1.2
	for p in [[0.40, 0.42, 0.035, 0.0, felt], [0.21, 0.25, 0.26, 0.15, felt], [0.255, 0.255, 0.07, 0.07, band]]:
		var m := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = p[0]
		cm.bottom_radius = p[1]
		cm.height = p[2]
		cm.radial_segments = 48
		m.mesh = cm
		m.position.y = p[3]
		m.material_override = p[4]
		hat.add_child(m)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.75, 0.2)
	light.light_energy = 3.0
	light.position = Vector3(0.4, 0.5, -0.6)
	hat.add_child(light)
	hat.scale = Vector3.ONE * 1.05
	hat.position = Vector3(0, -0.12, 0)
	hat.rotation_degrees = Vector3(0, 20, 14)
	return hat
