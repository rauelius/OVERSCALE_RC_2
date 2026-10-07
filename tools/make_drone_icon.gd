extends SceneTree
## Renders the Drone Attack model for its item icon (raw render; the outline
## and glow are added by tools/finish_icon.py).
## xvfb-run godot --path . --script res://tools/make_drone_icon.gd -- <out.png>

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
		img.save_png(args[0] if args.size() > 0 else "/tmp/drone_raw.png")
		quit()
	return false
