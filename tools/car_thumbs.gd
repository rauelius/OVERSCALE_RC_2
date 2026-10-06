extends SceneTree
## Card pictures of every Garage car, in its own paint, on a transparent
## background: assets/ui/cars/<id>.png (front three-quarter view, 480x270).
## Run with a display: xvfb-run godot --path . --script res://tools/car_thumbs.gd
## [-- id ...] to redo only some.

const OUT := "res://assets/ui/cars/"
const SIZE := Vector2i(960, 540)

var vp: SubViewport
var holder: Node3D
var queue: Array = []
var f := 0


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var only := OS.get_cmdline_user_args()
	for c in Garage.CARS:
		if only.is_empty() or c.id in only:
			queue.append(c)
	vp = SubViewport.new()
	vp.size = SIZE
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_8X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.8, 0.85)
	env.environment.ambient_light_energy = 0.75
	env.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 40, 0)
	sun.light_energy = 1.3
	vp.add_child(sun)
	var rim := DirectionalLight3D.new()
	rim.rotation_degrees = Vector3(-15, 200, 0)
	rim.light_energy = 0.6
	vp.add_child(rim)
	var cam := Camera3D.new()
	cam.fov = 24
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(1.55, 0.62, -1.75), Vector3(0, 0.13, 0))
	cam.current = true


func _process(_d: float) -> bool:
	f += 1
	if queue.is_empty():
		quit()
		return false
	var c: Dictionary = queue[0]
	if f == 1:
		if holder:
			holder.queue_free()
		holder = (load(c.model) as PackedScene).instantiate() as Node3D
		RCCar.make_paintable(holder, c.paint)
		# Fit: longest horizontal side to 1 (the classics aren't all length 1).
		var box := AABB()
		var first := true
		for mi in holder.find_children("*", "MeshInstance3D", true, false):
			var b := (mi as MeshInstance3D).get_aabb()
			b = (mi as Node3D).transform * b
			box = b if first else box.merge(b)
			first = false
		var k := 1.0 / maxf(maxf(box.size.x, box.size.z), 0.001)
		holder.scale = Vector3.ONE * k
		holder.position = Vector3(-box.get_center().x * k, -box.position.y * k, -box.get_center().z * k)
		vp.add_child(holder)
	if f == 8:
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		# Crop to the car and fit it to the card, with a little margin.
		var used := img.get_region(img.get_used_rect())
		var w := 480
		var h := 270
		var k := minf(w * 0.84 / used.get_width(), h * 0.84 / used.get_height())
		used.resize(int(used.get_width() * k), int(used.get_height() * k), Image.INTERPOLATE_LANCZOS)
		var card := Image.create(w, h, false, Image.FORMAT_RGBA8)
		card.blit_rect(used, Rect2i(Vector2i.ZERO, used.get_size()), Vector2i((w - used.get_width()) / 2, (h - used.get_height()) / 2 + 6))
		card.save_png(ProjectSettings.globalize_path(OUT + c.id + ".png"))
		print("saved ", c.id)
		queue.pop_front()
		f = 0
	return false
