extends SceneTree
## (Dec 2) A close look at the tire_flex shader: a car in the test arena, its
## tires forced to full squash and sideways shear (FLEX=1) or left alone
## (FLEX=0), from a low front three-quarter camera. OUT=/path.png
var main: Node
var car: RCCar
var f := 0


func _initialize() -> void:
	main = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(main)


func _process(_d: float) -> bool:
	f += 1
	if f == 5:
		var old := main.get_node_or_null("Car") as RCCar
		if old:
			old.visible = false
			old.process_mode = Node.PROCESS_MODE_DISABLED
		car = (load("res://scenes/car.tscn") as PackedScene).instantiate() as RCCar
		car.use_garage = false
		var id := OS.get_environment("CAR") if OS.get_environment("CAR") != "" else "noah_car"
		for i in Garage.CARS.size():
			if str(Garage.CARS[i].id) == id:
				Garage.apply(car, i)
		main.add_child(car)
		car.global_position = Vector3(0, 0.6, 60)
		car.bot = true
		for n in main.find_children("*", "Camera3D", true, false):
			(n as Camera3D).current = false
	if f == 60:
		car.set_physics_process(false)
		var cam := Camera3D.new()
		main.add_child(cam)
		var p := car.global_position
		if OS.get_environment("SIDE") == "1":
			cam.global_position = p + Vector3(1.6, 0.12, -0.35)
			cam.look_at(p + Vector3(0.3, 0.12, -0.35))
		else:
			cam.global_position = p + Vector3(1.1, 0.35, -1.2)
			cam.look_at(p + Vector3(0.25, 0.1, -0.3))
		cam.fov = 45
		cam.current = true
		if OS.get_environment("FLEX") == "1":
			var rig := car.rc_rig
			var frame := rig.global_basis.orthonormalized()
			for c in rig._corners:
				var rw := (c.wheel as Node3D).global_basis.y.length()
				var sh := frame * Vector3(0.0, 0, float(OS.get_environment("SZ")) if OS.get_environment("SZ") != "" else 0.0) * rw
				for mi in c.tires:
					(mi as MeshInstance3D).set_instance_shader_parameter("flex_down", Vector4(-frame.y.x, -frame.y.y, -frame.y.z, float(OS.get_environment("SQ")) if OS.get_environment("SQ") != "" else 0.10))
					(mi as MeshInstance3D).set_instance_shader_parameter("flex_shear", Vector4(sh.x, sh.y, sh.z, 0))
			rig._flex = false   # (hold it)
			for c in rig._corners:
				for mi in c.tires:
					print("TIRE_STILL mat ", (mi as MeshInstance3D).get_active_material(0), " override ", (mi as MeshInstance3D).get_surface_override_material(0), " mo ", (mi as MeshInstance3D).material_override)
	if f == 75:
		var img := root.get_viewport().get_texture().get_image()
		img.save_png(OS.get_environment("OUT"))
		print("TIRE_STILL saved")
		quit()
	return false
