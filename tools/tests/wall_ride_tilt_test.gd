extends SceneTree
## Basher Park's wall ride tips the car out from the wall (Oct 23, Rauel:
## "only the wheels on one side (left or right) are supposed to be on the
## wall so the car looks angled while wall-riding"). On the airport level a
## car is put in the air beside the hangar's south wall, skimming along it:
## it rides the wall; while it does, the body is rolled part way back
## upright, the wheels on the low side stay against the wall and the high
## side's stand off it. SHOT=<png> saves a picture (needs a renderer).
var main: Node
var mgr: Node
var car: RCCar
var rig: Node
var f := 0
var t0 := -1
var n := Vector3.ZERO
var plane_d := 0.0
var fails: Array[String] = []
var rode := false
var ride_f := -1
var cam: Camera3D

func _initialize() -> void:
	main = load("res://scenes/basher/airport.tscn").instantiate()
	root.add_child(main)

func _physics_process(_d: float) -> bool:
	f += 1
	if car == null:
		mgr = main.get_node_or_null("StuntManager")
		car = main.get_node_or_null("Car1") as RCCar
		if car:
			car.bot = true
			car.bot_input = {}
			rig = car.get_node("StuntRig")
		return false
	if not bool(mgr.get("running")):
		return false
	if t0 < 0:
		t0 = f
		var wall := main.find_child("WallS", true, false) as Node3D
		var inside := wall.global_position + Vector3(0, 3.0, -20.0)
		var hit := car.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(inside, inside + Vector3(0, 0, 40.0)))
		n = hit.normal
		plane_d = n.dot(hit.position)
		var along := n.cross(Vector3.UP).normalized()
		car.global_transform = Transform3D(Basis.looking_at(along, Vector3.UP), (hit.position as Vector3) + n * 2.6 + Vector3(0, 0.5, 0) - along * 12.0)
		car.velocity = along * 22.0 - n * 4.0 + Vector3.UP * 2.0
		car.speed = 22.0
		car.reset_physics_interpolation()
		car.bot_input["accelerate"] = 1.0
		if OS.get_environment("SHOT") != "":
			cam = Camera3D.new()
			main.add_child(cam)
			cam.current = true
		return false
	var t := f - t0
	if OS.has_environment("DBG") and t % 5 == 0:
		print("t=%d ride %.2f up.y %.2f extra %.2f rot %s floor %s mag %s grind %s" % [t, car.wall_ride_left, car.global_basis.y.y, car.body_roll_extra, (car.get_node("Body") as Node3D).rotation.snapped(Vector3.ONE * 0.01), car.is_on_floor(), car.on_magnetic, car.is_grinding])
	if cam:
		cam.look_at_from_position(car.global_position + n * 9.0 - car.global_basis.z * -7.0 + Vector3.UP * 3.0, car.global_position)
	if car.wall_ride_left > 0.0 and ride_f < 0:
		ride_f = f
	if ride_f > 0 and f - ride_f >= 35 and car.wall_ride_left > 0.0:
		var wheels: Array = car.get("_all_wheels")
		var ds: Array = []
		for w: Node3D in wheels:
			ds.append(n.dot(w.global_position) - plane_d)
		ds.sort()
		var body := car.get_node("Body") as Node3D
		if not rode:
			rode = true
			print("riding: roll extra %.2f rad, body roll %.2f; wheel centres off the wall %s" % [car.body_roll_extra, body.rotation.z, ds.map(func(v): return snappedf(v, 0.01))])
			if absf(car.body_roll_extra) < 0.3: fails.append("body not tipped (%.2f)" % car.body_roll_extra)
			# (Oct 24: the camera stays upright while you ride the wall.)
			var vc := root.get_viewport().get_camera_3d()
			if vc and cam == null:
				print("camera up.y %.2f" % vc.global_basis.y.y)
				if vc.global_basis.y.y < 0.85: fails.append("camera turned on its side (up.y %.2f)" % vc.global_basis.y.y)
			if float(ds[3]) - float(ds[0]) < 0.8: fails.append("all four wheels against the wall")
			if float(ds[0]) > 1.2: fails.append("low wheels off the wall (%.2f m)" % ds[0])
			if OS.get_environment("SHOT") != "":
				root.get_texture().get_image().save_png(OS.get_environment("SHOT"))
	if t > 150:
		if not rode: fails.append("never rode the wall")
		print("WALL_RIDE_TILT_TEST %s" % ("PASS" if fails.is_empty() else "FAIL: " + "; ".join(fails)))
		return true
	return false
