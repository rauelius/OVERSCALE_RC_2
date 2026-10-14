extends SceneTree
## Does a seated driver (CarDriver, Oct 14) cost the race anything? Eight
## Bee Mobiles (the worst case: a full grid of Amelias) driving in a pack on
## a flat lot, the chase camera behind them; average and worst frame times,
## triangles drawn. Run twice, with and without the drivers:
##   xvfb-run -a godot --path . --resolution 1280x720 -s res://tools/tests/car_driver_perf.gd
##   NO_DRIVERS=1 xvfb-run -a godot --path . --resolution 1280x720 -s res://tools/tests/car_driver_perf.gd
## (Software rendering here: the numbers compare the two runs, they aren't
## what a real PC will see.)
const CARS := 8
var cars: Array = []
var f := 0
var times: Array = []
var prims := 0
var t_last := 0


func _initialize() -> void:
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.55, 0.65, 0.8)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.72, 0.78)
	env.environment = e
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.shadow_enabled = true
	world.add_child(sun)
	var ground := StaticBody3D.new()
	var gcs := CollisionShape3D.new()
	var gb := BoxShape3D.new()
	gb.size = Vector3(400, 1, 2000)
	gcs.shape = gb
	gcs.position.y = -0.5
	ground.add_child(gcs)
	var gm := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(400, 2000)
	gm.mesh = pm
	ground.add_child(gm)
	world.add_child(ground)
	for i in CARS:
		var car := (load("res://scenes/car.tscn") as PackedScene).instantiate() as RCCar
		car.use_garage = false
		car.model = load("res://assets/models/vehicles/amelia.glb")
		car.car_class = "light"
		car.bot = true
		car.position = Vector3((i % 4 - 1.5) * 3.0, 0.3, 900.0 + (i / 4) * 5.0)
		world.add_child(car)
		cars.append(car)
	var cam = (load("res://scripts/chase_camera.gd") as Script).new()
	cam.set("target", cars[CARS - 2])
	world.add_child(cam)
	(cam as Camera3D).make_current()


func _process(_d: float) -> bool:
	f += 1
	for c: RCCar in cars:
		c.bot_input = {"accelerate": 0.8}
	var now := Time.get_ticks_usec()
	if f > 30 and f <= 120:
		times.append((now - t_last) / 1000.0)
		prims = maxi(prims, int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))
	t_last = now
	if f == 121:
		times.sort()
		var sum := 0.0
		for t: float in times:
			sum += t
		var seated := 0
		for c: RCCar in cars:
			if c.find_child("Driver", true, false):
				seated += 1
		print("DRIVER PERF (%s): %d drivers seated; frame avg %.2f ms, 95th %.2f ms, worst %.2f ms; up to %d triangles" % ["no drivers" if OS.has_environment("NO_DRIVERS") else "drivers", seated, sum / times.size(), times[int(times.size() * 0.95)], times[times.size() - 1], prims])
		quit()
	return false
