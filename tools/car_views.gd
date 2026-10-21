extends SceneTree
## Each cast car's 3D model from five angles (front, back, both sides,
## three-quarter) on a transparent background, the size of the car the same
## in every view: reference pictures for 3D tools (Oct 21, Rauel). Writes
## OUT/<car id>/<car id>_<view>.png. Needs a renderer:
##   xvfb-run -a -s "-screen 0 1280x1024x24" godot --path . \
##     --rendering-method gl_compatibility -s res://tools/car_views.gd
## env: OUT (default /tmp/car_views), SIZE (default 1024).
## (Camera angle around the car; the models face -Z.)
const VIEWS := {"front": 180.0, "side_facing_right": 90.0, "back": 0.0, "side_facing_left": 270.0, "three_quarter": 145.0}


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var out := OS.get_environment("OUT") if OS.get_environment("OUT") != "" else "/tmp/car_views"
	var px := int(OS.get_environment("SIZE")) if OS.get_environment("SIZE") != "" else 1024
	var vp := SubViewport.new()
	vp.size = Vector2i(px, px)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.75, 0.78)
	env.environment.ambient_light_energy = 0.9
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.light_energy = 1.1
	vp.add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-30, 210, 0)
	fill.light_energy = 0.5
	vp.add_child(fill)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	for car: Dictionary in Garage.CARS:
		var id := str(car.id)
		if not id.ends_with("_car") or not ResourceLoader.exists(str(car.get("model", ""))):
			continue
		# (With its wheels and paint, as the garage shows it.)
		var model := (load(str(car.model)) as PackedScene).instantiate() as Node3D
		RCRig.attach(model, car.get("class", "medium"), car.paint)
		RCCar.make_paintable(model, car.paint)
		vp.add_child(model)
		var box := _aabb(model)
		var mid := box.get_center()
		var r := box.size.length() * 0.5
		cam.size = r * 2.05
		DirAccess.make_dir_recursive_absolute(out.path_join(id))
		for v: String in VIEWS:
			var yaw := deg_to_rad(float(VIEWS[v]))
			var up := 0.35 if v == "three_quarter" else 0.0
			var dir := Vector3(sin(yaw), up, cos(yaw)).normalized()
			cam.position = mid + dir * r * 4.0
			cam.look_at(mid, Vector3.UP)
			for k in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			vp.get_texture().get_image().save_png(out.path_join(id).path_join("%s_%s.png" % [id, v]))
		model.queue_free()
		print("CAR_VIEWS ", id)
	quit()


func _aabb(n: Node) -> AABB:
	var box := AABB()
	var first := true
	for m in n.find_children("*", "VisualInstance3D", true, false):
		var vi := m as VisualInstance3D
		var b := vi.global_transform * vi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box
