extends SceneTree
## (Dec 8) Stills of the new effects, set up on purpose: the player's car is
## driven along a road of the wanted ground the way a replay moves it
## (physics off, so SurfaceFx finds the ground with its ray), the chase
## camera behind it. Env TRACK, WEATHER, OUT, SHOW = spray | grind | confetti
## | mud | drops, GROUND (a surface name for spray), SPEED, FRAMES, MUD, DUST,
## DRIFT=1, SIDE=1 (a side-on camera), ALONE=1 (the other cars hidden),
## (GROUND off the road, like Dudleytown's leaf floor: the car stands on a spot of it.)
var main: Node
var car: RCCar
var f := 0
var show := "spray"
var path: Path3D
var off := 0.0
var speed := 26.0
var frames := 70
var cam: Camera3D
var spot := Vector3.INF


func _initialize() -> void:
	RaceSetup.mode = "race"
	# (RC 2: no weather yet. WEATHER=rainy turns the test rain switch on.)
	RaceWeather.test_rain = OS.get_environment("WEATHER") == "rainy"
	OS.set_environment("INTRO", "0")
	OS.set_environment("NO_REPLAY", "1")
	show = OS.get_environment("SHOW") if OS.get_environment("SHOW") != "" else "spray"
	if OS.get_environment("SPEED") != "":
		speed = float(OS.get_environment("SPEED"))
	if OS.get_environment("FRAMES") != "":
		frames = int(OS.get_environment("FRAMES"))
	var track := OS.get_environment("TRACK") if OS.get_environment("TRACK") != "" else "dirt_stadium"
	main = load("res://scenes/tracks/%s.tscn" % track).instantiate()
	root.add_child(main)
	current_scene = main   # (the leaf colours look at the track's own scene)
	car = main.get_node("Car")


func _find_ground(want: String) -> void:
	for r in main.find_children("*", "Path3D", true, false):
		var road := r as RoadPath
		if road == null or road.curve == null:
			continue
		var L := road.curve.get_baked_length()
		var d := 0.0
		while d < L:
			var p := road.to_global(road.curve.sample_baked(d))
			if road.surface_at(p) == want:
				path = road
				off = d + 4.0
				print("found %s on %s at %.0f" % [want, road.name, d])
				return
			d += 3.0
	print("no %s ground here" % want)
	_find_spot(want)


## (RC 2) Ground that is not on a road, like Dudleytown's leaf floor (the
## terrain body's surface name): a flat spot of it near the first road, found
## with rays. The car then stands there with its speed set, like a car
## spinning its wheels (the spray needs the speed, not the travel).
func _find_spot(want: String) -> void:
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var origin := Vector3.ZERO
	for r in main.find_children("*", "Path3D", true, false):
		if r is RoadPath and (r as RoadPath).curve != null:
			origin = (r as RoadPath).to_global((r as RoadPath).curve.sample_baked(0.0))
			break
	var best := Vector3.INF
	var best_d := 1e9
	var x := -80.0
	while x <= 80.0:
		var z := -80.0
		while z <= 80.0:
			var from := origin + Vector3(x, 60.0, z)
			var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 160.0))
			if hit and (hit.normal as Vector3).y > 0.95:
				var c := hit.collider as Node
				if c and str(c.get_meta("surface", "")) == want and Vector2(x, z).length() < best_d:
					best_d = Vector2(x, z).length()
					best = hit.position
			z += 3.0
		x += 3.0
	if best != Vector3.INF:
		spot = best
		print("found %s ground off the road at %s" % [want, spot])
	else:
		print("no %s ground near the first road either" % want)


func _place() -> void:
	var c := path.curve
	var L := c.get_baked_length()
	var p := path.to_global(c.sample_baked(fposmod(off, L)))
	var ahead := path.to_global(c.sample_baked(fposmod(off + 1.0, L)))
	var up := Vector3.UP
	var dir := ahead - p
	var xf := Transform3D(Basis.looking_at(dir, up), p + up * (0.25 if show == "grind" else 0.02))
	car.global_transform = xf
	car.velocity = -xf.basis.z * speed


func _process(delta: float) -> bool:
	f += 1
	if f == 30:
		car.set_physics_process(false)
		car.controls_enabled = false
		if OS.get_environment("ALONE") == "1":
			# (The other cars away, so the picture shows the one effect.)
			for c in main.find_children("*", "RCCar", true, false):
				if c != car:
					c.visible = false
					c.set_physics_process(false)
					(c as RCCar).global_position = Vector3(0.0, -300.0, 0.0)
		match show:
			"spray":
				_find_ground(OS.get_environment("GROUND") if OS.get_environment("GROUND") != "" else "sand")
			"grind":
				var rails := main.find_children("*", "Path3D", true, false).filter(func(n): return n is GrindRail)
				if not rails.is_empty():
					path = rails[0]
					off = 3.0
		if OS.get_environment("SIDE") == "1" or show == "mud":
			cam = Camera3D.new()
			main.add_child(cam)
			cam.current = true
	if f > 30:
		var fx: SurfaceFx = (car.get_node("Effects") as CarEffects).surface_fx
		if spot != Vector3.INF:
			car.global_transform = Transform3D(Basis.looking_at(Vector3.RIGHT, Vector3.UP), spot + Vector3.UP * 0.05)
			car.speed = speed
			car.velocity = Vector3.RIGHT * speed
			car.animate_wheels(speed, delta)
		if path:
			off += speed * delta
			_place()
			car.speed = speed
			car.is_drifting = OS.get_environment("DRIFT") == "1"
			car.is_grinding = show == "grind"
			car.animate_wheels(speed, delta)
		if show == "mud" and f == 32:
			fx.mud = float(OS.get_environment("MUD")) if OS.get_environment("MUD") != "" else 0.6
			fx.dust = float(OS.get_environment("DUST")) if OS.get_environment("DUST") != "" else 0.0
			fx._build_mud()
			fx._mud_mat.set_shader_parameter("mud", fx.mud)
			fx._mud_mat.set_shader_parameter("dust", fx.dust)
		if show == "confetti" and f == 40:
			WinConfetti.burst(main, car.global_position)
		if show == "drops" and f == 40:
			var vc := root.get_viewport().get_camera_3d()
			var ld := LensDrops.new()
			vc.add_child(ld)
			ld.camera = vc
			ld._ready()
			for i in 5:
				ld._spawn(root.get_viewport().get_visible_rect().size)
		if cam:
			var side := car.global_basis.x
			cam.global_position = car.global_position + side * 2.6 + Vector3.UP * 0.9 + car.global_basis.z * 0.8
			cam.look_at(car.global_position + Vector3.UP * 0.3)
	if f == 30 + frames and OS.get_environment("DEBUG") == "1":
		var dfx: SurfaceFx = (car.get_node("Effects") as CarEffects).surface_fx
		print("DEBUG ground=", dfx._ray_ground, " grounded=", dfx._ray_grounded, " near=", dfx._near, " spray=", dfx._spray.keys(), " pos=", car.global_position)
	if f == 30 + frames:
		root.get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
		quit()
	return false
