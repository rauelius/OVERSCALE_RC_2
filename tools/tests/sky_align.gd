extends SceneTree
## Which way does a panorama face? Looks along a direction with the sky
## rotated by -- <exr> <yaw_deg> <sky_rot_deg> <elev_deg>, and prints where the brightest
## pixel lands (centre = aligned).
func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var vp := root
	var env := Environment.new()
	var sky := Sky.new()
	var pm := PanoramaSkyMaterial.new()
	pm.panorama = load(a[0])
	sky.sky_material = pm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.sky_rotation = Vector3(0, deg_to_rad(float(a[2])), 0)
	env.tonemap_exposure = 0.003   # only the sun itself stays white
	var we := WorldEnvironment.new()
	we.environment = env
	vp.add_child(we)
	var cam := Camera3D.new()
	cam.fov = 60
	vp.add_child(cam)
	var yaw := deg_to_rad(float(a[1]))
	var el := deg_to_rad(float(a[3]))
	# az measured as atan2(x, -z)
	var d := Vector3(sin(yaw) * cos(el), sin(el), -cos(yaw) * cos(el))
	cam.look_at_from_position(Vector3.ZERO, d)
	cam.current = true
func _process(_d: float) -> bool:
	if Engine.get_process_frames() < 8:
		return false
	var img := root.get_texture().get_image()
	# centre of the clipped (white) blob
	var sum := Vector2()
	var n := 0
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			var c := img.get_pixel(x, y)
			if c.r + c.g + c.b > 2.97:
				sum += Vector2(x, y)
				n += 1
	var px := sum / maxf(n, 1)
	var cam := get_root().get_camera_3d()
	var d := cam.project_ray_normal(px)
	print(RenderingServer.get_current_rendering_method(), " ", RenderingServer.get_video_adapter_name())
	print("sun blob centre %s (%d px); world dir %s  az(atan2(x,-z))=%.1f elev=%.1f" % [px, n, d, rad_to_deg(atan2(d.x, -d.z)), rad_to_deg(asin(d.y))])
	return true
