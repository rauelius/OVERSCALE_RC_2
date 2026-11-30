extends SceneTree
## (Nov 29) Close orthographic views of a car's top (rear, side, top) with a
## 5 cm grid (red lines every 10 cm, labels every 10 cm), to read where its top
## pipes' mouths are and which way they lean. Units: the 2.1 m car (k = 1).
## Env: ID, CX/CY/CZ (centre), SIZE (view height m), OUT_DIR.
##   xvfb-run -a godot --path . --resolution 900x900 -s res://tools/boost/pipe_ortho.gd
var car: RCCar
var cam: Camera3D
var f := 0
var out := "/tmp/pipes/"
var c := Vector3(0, 1.4, 0.55)
var size := 0.9
var views := ["rear", "side", "top"]
var vi := 0
var grid: MeshInstance3D
var labels: Node3D

func _initialize() -> void:
	out = OS.get_environment("OUT_DIR") if OS.has_environment("OUT_DIR") else out
	DirAccess.make_dir_recursive_absolute(out)
	if OS.has_environment("CX"):
		c = Vector3(float(OS.get_environment("CX")), float(OS.get_environment("CY")), float(OS.get_environment("CZ")))
	if OS.has_environment("SIZE"):
		size = float(OS.get_environment("SIZE"))
	var w := Node3D.new()
	root.add_child(w)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.15, 0.16, 0.2)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.8, 0.8, 0.8)
	w.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	w.add_child(sun)
	var floor_body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(40, 1, 40)
	cs.shape = bs
	cs.position.y = -0.5
	floor_body.add_child(cs)
	w.add_child(floor_body)
	car = (load("res://scenes/car.tscn") as PackedScene).instantiate()
	Garage.apply(car, Garage.index_of(OS.get_environment("ID")))
	car.set("is_player", false)
	w.add_child(car)
	car.global_position = Vector3.ZERO
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = size
	w.add_child(cam)
	cam.current = true
	grid = MeshInstance3D.new()
	w.add_child(grid)
	labels = Node3D.new()
	w.add_child(labels)

func _place(view: String) -> void:
	var body: Node3D = car.get_node("Body")
	var k := car.model_length / 2.1
	var B := body.global_transform
	var C := B * (c * k)
	var im := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mat.no_depth_test = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	im.surface_begin(Mesh.PRIMITIVE_LINES, mat)
	for l in labels.get_children():
		l.queue_free()
	# Two in-plane axes for this view (car-local), the camera's direction.
	var a1 := Vector3.RIGHT
	var a2 := Vector3.UP
	var look := Vector3.FORWARD     # looking toward -Z: from behind
	if view == "side":
		a1 = Vector3.BACK            # +z (rear) to the right... seen from +X
		a2 = Vector3.UP
		look = Vector3.LEFT
	elif view == "top":
		a1 = Vector3.RIGHT
		a2 = Vector3.FORWARD         # nose up the image
		look = Vector3.DOWN
	var half := size * 0.5
	var n := int(ceil(half / 0.05))
	for axis in 2:
		for i in range(-n, n + 1):
			var u := snappedf((c.dot(a1) if axis == 0 else c.dot(a2)), 0.05) + i * 0.05
			var col := Color(1, 0.25, 0.25, 0.7) if is_zero_approx(fmod(absf(u) + 0.001, 0.1) - 0.001) or absf(fmod(absf(u) + 0.0001, 0.1)) < 0.002 else Color(1, 1, 1, 0.25)
			im.surface_set_color(col)
			var base := c - a1 * c.dot(a1) - a2 * c.dot(a2)
			if axis == 0:
				im.surface_add_vertex(B * ((base + a1 * u + a2 * (c.dot(a2) - half)) * k))
				im.surface_set_color(col)
				im.surface_add_vertex(B * ((base + a1 * u + a2 * (c.dot(a2) + half)) * k))
			else:
				im.surface_add_vertex(B * ((base + a2 * u + a1 * (c.dot(a1) - half)) * k))
				im.surface_set_color(col)
				im.surface_add_vertex(B * ((base + a2 * u + a1 * (c.dot(a1) + half)) * k))
			if col.g < 0.5:
				var lb := Label3D.new()
				lb.text = "%.1f" % u
				lb.pixel_size = size / 900.0 * 1.0
				lb.font_size = 22
				lb.no_depth_test = true
				lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
				lb.modulate = Color(1, 1, 0.3)
				var at := base + (a1 * u + a2 * (c.dot(a2) - half + 0.02)) if axis == 0 else base + (a2 * u + a1 * (c.dot(a1) - half + 0.04))
				lb.position = B * (at * k)
				labels.add_child(lb)
	im.surface_end()
	grid.mesh = im
	var dir := B.basis * look
	if OS.has_environment("DEBUG"):
		var bb := AABB()
		var first := true
		for m in car.find_children("*", "MeshInstance3D", true, false):
			if not (m as MeshInstance3D).is_visible_in_tree(): continue
			var a: AABB = m.global_transform * m.get_aabb()
			bb = a if first else bb.merge(a)
			first = false
		print("car meshes ", bb, " C ", C, " B ", B, " k ", k, " vis ", car.is_visible_in_tree())
	cam.global_position = C - dir * 5.0
	var up := B.basis * (Vector3.FORWARD if view == "top" else Vector3.UP)
	cam.look_at(C, up)

func _process(_d: float) -> bool:
	f += 1
	if f == 30 and vi == 0:
		pass
	if f < 30 and vi == 0 and f >= 4:
		return false
	if f == 4 or (f == 30 and vi == 0):
		_place(views[vi])
	if f == 8 or (f == 34 and vi == 0):
		root.get_viewport().get_texture().get_image().save_jpg(out + OS.get_environment("ID") + "_" + views[vi] + ".jpg", 0.9)
		vi += 1
		f = 3
		if vi >= views.size():
			quit()
			return true
	return false
