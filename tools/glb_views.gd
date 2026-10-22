extends SceneTree
## A GLB from anywhere on disk, from four sides plus a close-up of the head,
## in one picture: quick checks of new models (Oct 21). Needs a renderer:
##   GLB=/path/model.glb OUT=/path/out.png xvfb-run -a -s "-screen 0 1280x1024x24" \
##     godot --path . --rendering-method gl_compatibility -s res://tools/glb_views.gd
const CELL := 512


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	if doc.append_from_file(OS.get_environment("GLB"), state) != OK:
		print("GLB_VIEWS could not read the file")
		quit(1)
		return
	var model := doc.generate_scene(state) as Node3D
	var vp := SubViewport.new()
	vp.size = Vector2i(CELL, CELL)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.16, 0.16, 0.19)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.8, 0.82)
	env.environment.ambient_light_energy = 0.8
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	vp.add_child(sun)
	vp.add_child(model)
	var box := AABB()
	var first := true
	for m in model.find_children("*", "VisualInstance3D", true, false):
		var b := (m as VisualInstance3D).global_transform * (m as VisualInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	var mid := box.get_center()
	var shots := [[0.0, box.size.y * 1.08, mid], [90.0, box.size.y * 1.08, mid], [180.0, box.size.y * 1.08, mid], [35.0, box.size.y * 1.08, mid],
		[20.0, box.size.y * 0.22, Vector3(mid.x, box.position.y + box.size.y * 0.88, mid.z)]]
	var sheet := Image.create(CELL * shots.size(), CELL, false, Image.FORMAT_RGBA8)
	for i in shots.size():
		var yaw := deg_to_rad(float(shots[i][0]))
		var at: Vector3 = shots[i][2]
		cam.size = float(shots[i][1])
		# (Far enough to be outside anything: a building is many metres.)
		cam.position = at + Vector3(sin(yaw), 0.0, cos(yaw)) * (box.size.length() + 5.0)
		cam.look_at(at, Vector3.UP)
		cam.far = box.size.length() * 3.0 + 50.0
		for k in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		sheet.blit_rect(vp.get_texture().get_image(), Rect2i(0, 0, CELL, CELL), Vector2i(i * CELL, 0))
	sheet.save_png(OS.get_environment("OUT"))
	print("GLB_VIEWS saved")
	quit()
