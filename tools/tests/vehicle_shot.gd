extends SceneTree
## Screenshots of a driver-car model (assets/models/vehicles/) on the game's
## real RC car: RCRig chassis and tyres, three paints, everything opened,
## all dents at full. Looks only; it changes nothing.
##
##   VEHICLE=res://assets/models/vehicles/amelia.glb CLASS=light \
##   PAINTS="1,0.812,0;0.278,0.553,0.851;0.906,0.902,0.886" OUT=/tmp/shots/amelia \
##   xvfb-run -a godot --path . --rendering-driver vulkan --resolution 900x700 \
##     --script res://tools/tests/vehicle_shot.gd

var main: Node
var car: RCCar
var cam: Camera3D
var f := 0
var out := ""
var paints: Array[Color] = []
var steps: Array = []
var following := false


func _initialize() -> void:
	out = OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(out.get_base_dir())
	for p in OS.get_environment("PAINTS").split(";", false):
		var v := p.split(",")
		paints.append(Color(float(v[0]), float(v[1]), float(v[2])))
	if paints.is_empty():
		paints.append(Color(0.9, 0.3, 0.1))
	main = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(main)
	var old := main.get_node_or_null("Car") as RCCar
	if old:
		old.visible = false
		old.process_mode = Node.PROCESS_MODE_DISABLED
	car = (load("res://scenes/car.tscn") as PackedScene).instantiate() as RCCar
	car.use_garage = false
	var gid := OS.get_environment("GARAGE_ID")
	if gid != "":
		# Through the garage, as the game does (model, class, paint).
		for i in Garage.CARS.size():
			if str(Garage.CARS[i].id) == gid:
				Garage.apply(car, i)
				if OS.get_environment("PAINTS") == "":
					paints.clear()
					for c in Garage.CARS[i].paints:
						paints.append(c)
	else:
		car.model = load(OS.get_environment("VEHICLE"))
		car.car_class = OS.get_environment("CLASS") if OS.get_environment("CLASS") != "" else "medium"
	car.paint_color = paints[0]
	main.add_child(car)
	# The shot list: [frame action, name].
	steps = [
		["orbit", -145.0, 4.6, 1.5], ["save", "01_front_three_quarter"],
		["orbit", 180.0, 4.4, 0.5], ["save", "02_front"],
		["orbit", 90.0, 4.4, 0.4], ["save", "03_side"],
		["orbit", 35.0, 4.6, 1.5], ["save", "04_rear_three_quarter"],
	]
	for i in range(1, paints.size()):
		steps.append(["paint", i])
		steps.append(["orbit", -145.0, 4.6, 1.5])
		steps.append(["save", "05_paint_%d" % i])
	steps.append(["paint", 0])
	if OS.get_environment("DRIVE") != "":
		# Mid-turn: the body leans on RCRig's springs; its parts should too.
		steps.append(["drive"])
		for w in 10:
			steps.append(["wait"])
		steps.append(["follow"])
		steps.append(["save", "08_turning"])
		steps.append(["stop"])
	steps.append(["open"])
	steps.append(["orbit", -130.0, 4.2, 1.8])
	steps.append(["save", "06_all_open"])
	steps.append(["dent"])
	steps.append(["orbit", -145.0, 4.6, 1.5])
	steps.append(["save", "07_dents_full"])


func _orbit(angle_deg: float, dist: float, h: float) -> void:
	var c := car.global_position + Vector3(0, 0.45, 0)
	var a := deg_to_rad(angle_deg)
	cam.global_position = c + Vector3(sin(a) * dist, h, cos(a) * dist)
	cam.look_at(c)


func _model() -> Node:
	return car.find_child("Model", true, false)


func _process(_d: float) -> bool:
	f += 1
	if f == 3:
		car.warp_to(Transform3D(Basis.IDENTITY, Vector3(-100, 0.5, 70)))
		var hud := main.get_node_or_null("HUD")
		if hud:
			hud.visible = false
		cam = Camera3D.new()
		cam.fov = 38
		root.add_child(cam)
		cam.make_current()
	if f == 20:
		car.freeze()
	if following:
		# (Every frame: headless frames are slow, so the car covers ground.)
		var b := car.global_basis
		cam.global_position = car.global_position + b.z * 3.2 + b.x * -1.8 + Vector3.UP * 1.0
		cam.look_at(car.global_position + Vector3.UP * 0.4)
	if f < 24 or f % 4 != 0:
		return false
	if steps.is_empty():
		return true
	var s: Array = steps.pop_front()
	match str(s[0]):
		"orbit":
			_orbit(float(s[1]), float(s[2]), float(s[3]))
		"save":
			root.get_viewport().get_texture().get_image().save_png(out + "_" + str(s[1]) + ".png")
		"paint":
			car.paint_color = paints[int(s[1])]
		"open":
			for ap in _model().find_children("*", "AnimationPlayer", true, false):
				var p := ap as AnimationPlayer
				for clip in p.get_animation_list():
					if str(clip).ends_with("_Open"):
						var anim := p.get_animation(clip)
						# Several clips at once: apply each one's end pose directly.
						for t in anim.get_track_count():
							var node := p.get_node(p.root_node).get_node_or_null(NodePath(str(anim.track_get_path(t)).get_slice(":", 0))) as Node3D
							if node and anim.track_get_type(t) == Animation.TYPE_ROTATION_3D:
								node.quaternion = anim.rotation_track_interpolate(t, anim.length)
		"drive":
			Input.action_press("accelerate")
			Input.action_press("steer_left")
		"stop":
			following = false
			Input.action_release("accelerate")
			Input.action_release("steer_left")
			car.freeze()
			car.warp_to(Transform3D(Basis.IDENTITY, Vector3(-100, 0.5, 70)))
		"follow":
			following = true
		"dent":
			for mi in car.find_children("*", "MeshInstance3D", true, false):
				var m := mi as MeshInstance3D
				if m.mesh == null:
					continue
				for b in m.get_blend_shape_count():
					m.set_blend_shape_value(b, 1.0)
	return false
