extends SceneTree
## (Dec 8, RC 2 Q3/Q15) Grind sparks side by side on a real rail. VARIANT=current
## is what Overscale RC ships (plain glowing squares, hot orange ramp, the same
## as the drift sparks, no texture); VARIANT=kit swaps in the kit's fx_spark
## (a 3D streak that points the way it flies). Same pose, camera and spray.
## OUT is a prefix: <OUT>_1.png and <OUT>_2.png (two moments).
## (Dec 8) Stills of the new effects, set up on purpose: the player's car is
## driven along a road of the wanted ground the way a replay moves it
## (physics off, so SurfaceFx finds the ground with its ray), the chase
## camera behind it. Env TRACK, WEATHER, OUT, SHOW = spray | grind | confetti
## | mud | drops, GROUND (a surface name for spray), SPEED, FRAMES, MUD, DUST,
## DRIFT=1, SIDE=1 (a side-on camera).
var main: Node
var car: RCCar
var f := 0
var show := "spray"
var path: Path3D
var off := 0.0
var speed := 26.0
var frames := 70
var cam: Camera3D
var _swapped := false


## The kit's spark on a thin box that is long along Y, pointing along its flight.
func _kit(p: CPUParticles3D, length: float) -> void:
	var b := BoxMesh.new()
	b.size = Vector3(0.02, length, 0.02)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/fx/fx_spark.gdshader") as Shader
	m.set_shader_parameter("mesh_length", length)
	b.material = m
	p.mesh = b
	p.particle_flag_align_y = true
	p.color_ramp = null
	p.color = Color.WHITE
	p.scale_amount_min = 1.0
	p.scale_amount_max = 1.8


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
	car = main.get_node("Car")
	seed(7)   # the same random sparks for both variants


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


func _place() -> void:
	var c := path.curve
	var L := c.get_baked_length()
	var p := path.to_global(c.sample_baked(fposmod(off, L)))
	var ahead := path.to_global(c.sample_baked(fposmod(off + 1.0, L)))
	var up := Vector3.UP
	var xf := Transform3D(Basis.looking_at(ahead - p, up), p + up * (0.25 if show == "grind" else 0.02))
	car.global_transform = xf
	car.velocity = -xf.basis.z * speed


func _process(delta: float) -> bool:
	f += 1
	if f == 30:
		# Only the player's car in the picture, and no HUD: nothing but the sparks differ.
		for c in get_nodes_in_group("cars"):
			if c != car:
				c.queue_free()
		for cl in root.find_children("*", "CanvasLayer", true, false):
			(cl as CanvasLayer).visible = false
		car.set_physics_process(false)
		car.controls_enabled = false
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
		if OS.get_environment("VARIANT") == "kit" and fx._grind != null and not _swapped:
			_swapped = true
			_kit(fx._grind, 0.25)
			_kit(fx._grind_burst, 0.25)
		if cam:
			var side := car.global_basis.x
			cam.global_position = car.global_position + side * 2.1 + Vector3.UP * 0.7 + car.global_basis.z * 1.3
			cam.look_at(car.global_position + Vector3.UP * 0.1 + car.global_basis.z * 0.9)
	if f == 30 + frames or f == 30 + frames + 7:
		var n := 1 if f == 30 + frames else 2
		root.get_viewport().get_texture().get_image().save_png("%s_%d.png" % [OS.get_environment("OUT"), n])
		if n == 2:
			quit()
	return false
