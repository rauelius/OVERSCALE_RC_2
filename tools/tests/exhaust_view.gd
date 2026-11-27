extends SceneTree
## Each car seen from straight behind and from behind-left (like the garage),
## with a measuring grid, for placing boost exhausts (Nov 27, Rauel).
## Env: CARS (comma ids; default all), OUT_DIR, BOOST=1 to fire the boost
## (shows the exhausts as placed). Writes <id>_rear.jpg, <id>_q.jpg and
## <id>_grid.json (screen points of grid nodes in car-local metres).
##   xvfb-run -a godot --path . --resolution 960x540 -s res://tools/tests/exhaust_view.gd
var cars: Array = []
var i := 0
var f := 0
var car: RCCar
var cam: Camera3D
var world: Node3D
var out := "/tmp/exv/"


func _initialize() -> void:
	out = OS.get_environment("OUT_DIR") if OS.has_environment("OUT_DIR") else out
	DirAccess.make_dir_recursive_absolute(out)
	var want := OS.get_environment("CARS")
	for c in Garage.CARS:
		if want == "" or str(c.id) in want.split(","):
			cars.append(c)
	world = Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.16, 0.17, 0.2)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.7, 0.75)
	e.ambient_light_energy = 0.9
	env.environment = e
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	world.add_child(sun)
	var floor_body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(40, 1, 40)
	cs.shape = bs
	cs.position.y = -0.5
	floor_body.add_child(cs)
	var fm := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	fm.mesh = pm
	floor_body.add_child(fm)
	world.add_child(floor_body)
	cam = Camera3D.new()
	world.add_child(cam)
	cam.current = true


func _spawn() -> void:
	if car:
		car.queue_free()
	car = (load("res://scenes/car.tscn") as PackedScene).instantiate()
	Garage.apply(car, Garage.index_of(str(cars[i].id)))
	car.set("is_player", false)
	world.add_child(car)
	car.global_position = Vector3.ZERO


func _process(_d: float) -> bool:
	if i >= cars.size():
		quit()
		return true
	if f == 0:
		_spawn()
	f += 1
	if OS.get_environment("BOOST") == "1" and car and f > 6:
		car.set_physics_process(false)
		car.velocity = Vector3.ZERO
		car.global_position = Vector3.ZERO
		car.set("_pad_boost_left", 1.0)
		car.speed = car.max_speed * float(OS.get_environment("FAST")) if OS.has_environment("FAST") else 0.0
	var id := str(cars[i].id)
	if f == 30:
		_aim(false)
	elif f == 34:
		_shot(id + "_rear")
	elif f == 36:
		_aim(true)
	elif f == 40:
		_shot(id + "_q")
		i += 1
		f = 0
	return false


func _aim(quarter: bool) -> void:
	var t := car.global_transform
	if quarter and OS.has_environment("CAM"):
		# (Nov 27) A chosen view: CAM / LOOK car-local "x,y,z", FOV.
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		cam.fov = float(OS.get_environment("FOV")) if OS.has_environment("FOV") else 30.0
		var cv := OS.get_environment("CAM").split_floats(",")
		var lv := OS.get_environment("LOOK").split_floats(",")
		cam.look_at_from_position(t * Vector3(cv[0], cv[1], cv[2]), t * Vector3(lv[0], lv[1], lv[2]))
	elif quarter:
		cam.projection = Camera3D.PROJECTION_PERSPECTIVE
		cam.fov = 30.0
		var p := t * Vector3(2.6, 1.9, 4.6)   # (behind-right, like the garage)
		cam.look_at_from_position(p, t * Vector3(0, 0.45, 0.4))
	else:
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = 2.0
		cam.look_at_from_position(t * Vector3(0, 0.7, 8.0), t * Vector3(0, 0.7, 0))


func _shot(name: String) -> void:
	var img := root.get_texture().get_image()
	img.save_jpg(out + name + ".jpg", 0.9)
	# Grid nodes (car-local metres) on the rear plane and up the back.
	var pts := []
	var t := car.global_transform
	for gx in range(-10, 11):
		for gy in range(0, 15):
			for gz: float in [0.95, 0.7, 0.45]:
				var lp := Vector3(gx * 0.1, gy * 0.1, gz)
				var sp := cam.unproject_position(t * lp)
				pts.append([lp.x, lp.y, lp.z, sp.x, sp.y])
	var fa := FileAccess.open(out + name + "_grid.json", FileAccess.WRITE)
	fa.store_string(JSON.stringify(pts))
	fa.close()
