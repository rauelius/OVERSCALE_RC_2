extends SceneTree
## Screenshots of the Oct 7 effects: boost static, hyper boost fisheye, wall
## scrape sparks, and a Drone Attack on its way to a car ahead.
## Env: TRACK (default berlin_turnpike), AT (route fraction), CAR (garage id).
const DIR := "/tmp/claude-0/-home-claude-pocket-racing/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/views/"
var main: Node
var car: RCCar
var route: Path3D
var f := 0
var stage := 0
var t0 := 0
var cam: Camera3D
var dummy: RCCar


func _initialize() -> void:
	RaceSetup.mode = "time_trial"
	for k in Garage.CARS.size():
		if Garage.CARS[k].id == OS.get_environment("CAR"):
			Garage.selected = k
	var track := OS.get_environment("TRACK") if OS.get_environment("TRACK") != "" else "berlin_turnpike"
	main = load("res://scenes/tracks/%s.tscn" % track).instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	route = main.get_node("Roads/MainRoad")


func _physics_process(_d: float) -> bool:
	f += 1
	var rm := main.get_node_or_null("RaceManager")
	if not car.controls_enabled:
		if f == 4 and rm and rm.has_method("_go"):
			rm.call("_go")
		return false
	if t0 == 0:
		t0 = f
		_setup(0)
	var local := f - t0
	Input.action_press("accelerate")
	if stage == 0 or stage == 1:
		Input.action_press("boost")
		car.boost = 100.0
	else:
		Input.action_release("boost")
	if stage == 3 and cam:
		var d: Node3D = null
		for n in main.get_children():
			if n is DroneAttack:
				d = n
		if d:
			cam.look_at_from_position(d.global_position + Vector3(-3.5, 1.6, 3.5), d.global_position)
	elif cam:
		var side := -3.2 if stage == 2 else 3.2
		var back := 4.2 if stage != 2 else -4.5
		cam.look_at_from_position(car.global_transform * Vector3(side, 1.3, back), car.global_transform * Vector3(0, 0.5, -0.5), car.global_basis.y)
	var at := 50 if stage == 3 else (int(OS.get_environment("SCRAPE_AT")) if stage == 2 and OS.get_environment("SCRAPE_AT") != "" else 40)
	if local == at:
		root.get_texture().get_image().save_png(DIR + "fx2_%d.png" % stage)
		stage += 1
		t0 = f
		if stage > 3:
			quit()
			return true
		_setup(stage)
	return false


func _setup(k: int) -> void:
	for n in main.find_children("*", "CanvasLayer", true, false):
		if k != 1:
			(n as CanvasLayer).visible = false
		else:
			(n as CanvasLayer).visible = true
	var c := route.curve
	var at := float(OS.get_environment("AT")) if OS.get_environment("AT") != "" else 0.1
	var d := c.get_baked_length() * at
	var p := route.to_global(c.sample_baked(d))
	var q := route.to_global(c.sample_baked(d + 2.0))
	var fwd := (q - p).normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	if cam == null:
		cam = Camera3D.new()
		cam.fov = 45
		main.add_child(cam)
	cam.current = k != 1
	match k:
		0, 1:
			car.warp_to(Transform3D(Basis.looking_at(fwd, Vector3.UP), p + Vector3.UP * 0.5))
			car.speed = 40.0
			car.velocity = fwd * 40.0
			if k == 1:
				car.is_hyper = true
				car.hyper_changed.emit(true)
		2:
			car.end_hyper()
			var half := 8.0
			if route.has_method("width_at"):
				half = float(route.call("width_at", d)) * 0.5
			var dir := fwd.rotated(Vector3.UP, -deg_to_rad(40.0))
			car.warp_to(Transform3D(Basis.looking_at(dir, Vector3.UP), p + right * (half - 3.0) + Vector3.UP * 0.5))
			car.speed = 32.0
			car.velocity = dir * 32.0
		3:
			car.warp_to(Transform3D(Basis.looking_at(fwd, Vector3.UP), p + Vector3.UP * 0.5))
			car.speed = 20.0
			dummy = (load("res://scenes/car.tscn") as PackedScene).instantiate() as RCCar
			dummy.use_garage = false
			main.add_child(dummy)
			dummy.warp_to(Transform3D(Basis.looking_at(fwd, Vector3.UP), p + fwd * 60.0 + Vector3.UP * 0.5))
			dummy.controls_enabled = false
			var drone := DroneAttack.new()
			main.add_child(drone)
			drone.owner_car = car
			drone.launch(car)
			drone.target = dummy
