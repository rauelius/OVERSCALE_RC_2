extends SceneTree
## Amelia seated in the Bee Mobile (CarDriver, Oct 14): pictures of the car
## from the side, front three-quarter and above, and her size and seat.
## Run (with a display):
##   OUT=/tmp/driver xvfb-run -a godot --path . --resolution 1280x720 -s res://tools/tests/car_driver_shots.gd
var car: RCCar
var cam: Camera3D
var out := ""
var shots := [
	["side", Vector3(-3.2, 0.9, 0.0), Vector3(0, 0.45, 0)],
	["front", Vector3(-1.9, 1.3, -2.6), Vector3(0, 0.45, 0)],
	["above", Vector3(-0.6, 3.0, 1.2), Vector3(0, 0.3, -0.1)],
	["chase", Vector3(0.0, 1.5, 4.2), Vector3(0, 0.5, -1.0)],
]
var i := 0
var frames := 0


func _initialize() -> void:
	out = OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	var world := Node3D.new()
	root.add_child(world)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.55, 0.65, 0.8)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.7, 0.72, 0.78)
	e.ambient_light_energy = 0.7
	env.environment = e
	world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.shadow_enabled = true
	world.add_child(sun)
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(40, 40)
	floor_mi.mesh = pm
	floor_mi.material_override = Weapons.lit(Color(0.35, 0.36, 0.38))
	world.add_child(floor_mi)
	var ground := StaticBody3D.new()
	var gcs := CollisionShape3D.new()
	var gb := BoxShape3D.new()
	gb.size = Vector3(40, 1, 40)
	gcs.shape = gb
	gcs.position.y = -0.5
	ground.add_child(gcs)
	world.add_child(ground)
	car = (load("res://scenes/car.tscn") as PackedScene).instantiate() as RCCar
	car.use_garage = false
	car.model = load("res://assets/models/vehicles/amelia.glb")
	car.paint_color = Color(1.0, 0.812, 0.0)
	car.car_class = "light"
	world.add_child(car)
	car.bot = true
	cam = Camera3D.new()
	cam.fov = 40.0
	world.add_child(cam)
	cam.make_current()



func _standing(d: Node3D) -> float:
	# The model's height standing (from its mesh bounds, unposed).
	var box := AABB()
	var first := true
	for mi in d.find_children("*", "MeshInstance3D", true, false):
		var b := (mi as MeshInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box.size.y


func _process(_d: float) -> bool:
	frames += 1
	if i >= shots.size():
		quit()
		return false
	if i == 0 and frames == 1:
		print("car visible %s at %s, model %s" % [car.is_visible_in_tree(), car.global_position, car.find_child("Model", true, false)])
		var d := car.find_child("Driver", true, false) as Node3D
		if d:
			print("driver: scale %.4f in the car model (x %.3f to the car); standing she'd be %.3f units tall (the car's %.2f long)" % [d.scale.x, (car.find_child("Model", true, false) as Node3D).scale.x, _standing(d) * d.global_transform.basis.get_scale().x, car.model_length])
		else:
			print("no driver seated")
	if frames == 1:
		cam.look_at_from_position(shots[i][1], shots[i][2], Vector3.UP)
	elif frames == (60 if i == 0 else 8):
		root.get_texture().get_image().save_png("%s_%s.png" % [out, shots[i][0]])
		print("saved ", shots[i][0])
		i += 1
		frames = 0
	return false
