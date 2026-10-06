extends SceneTree
## Drive a side road on autopilot (and whatever it leads to), with the real
## camera, taking a shot every SHOT_EVERY frames. Env TRACK, PATHS (comma
## list of Roads/ children to follow, first = start), START (d on it),
## FRAMES, SHOT_EVERY. Prints jumps (portals) and respawns.
const OUT := "/tmp/claude-0/-home-claude-pocket-racing/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/views/"
var main: Node
var car: RCCar
var paths: Array[Path3D] = []
var f := 0
var n := 0
var warped := false
var last := Vector3.ZERO
var saved: Array = []
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	RaceSetup.mode = "time_trial"
	main = load("res://scenes/tracks/%s.tscn" % OS.get_environment("TRACK")).instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	for nm in OS.get_environment("PATHS").split(","):
		paths.append(main.get_node("Roads/" + nm) as Path3D)
	car.respawned.connect(func(): print("RESPAWN n=%d at %s" % [n, car.global_position.round()]))
func _hide_ui(nd: Node) -> void:
	for c in nd.get_children():
		if c is CanvasLayer and c.name != "HUD":
			(c as CanvasLayer).visible = false
		_hide_ui(c)
func _nearest() -> Path3D:
	var best: Path3D = null
	var bd := INF
	for p in paths:
		var off := p.curve.get_closest_offset(p.to_local(car.global_position))
		var dd := p.to_global(p.curve.sample_baked(off)).distance_to(car.global_position)
		if dd < bd:
			bd = dd
			best = p
	return best
func _physics_process(_d: float) -> bool:
	f += 1
	if f == 3:
		_hide_ui(root)
	if not car.controls_enabled:
		return false
	if not warped:
		warped = true
		var p0 := paths[0]
		var d0 := float(OS.get_environment("START"))
		var a := p0.to_global(p0.curve.sample_baked(d0))
		var b := p0.to_global(p0.curve.sample_baked(d0 + 2.0))
		car.warp_to(Transform3D(Basis.looking_at((b - a).normalized(), Vector3.UP), a + Vector3.UP * 0.6))
		car.speed = 25.0
		last = car.global_position
		return false
	n += 1
	if n == 1 and OS.has_environment("BEAM"):
		var b := car.get_node_or_null("Headlights/Beam") as SpotLight3D
		if b:
			b.light_energy = float(OS.get_environment("BEAM"))
	if car.global_position.distance_to(last) > 8.0:
		print("JUMP n=%d %s -> %s" % [n, last.round(), car.global_position.round()])
	last = car.global_position
	Input.action_press("accelerate")
	var p := _nearest()
	var c := p.curve
	var off := c.get_closest_offset(p.to_local(car.global_position))
	var tgt := p.to_global(c.sample_baked(minf(off + maxf(12.0, car.velocity.length() * 0.4), c.get_baked_length())))
	var to := tgt - car.global_position
	var up := car.global_basis.y
	to -= up * to.dot(up)
	var ang := (-car.global_basis.z).signed_angle_to(to.normalized(), up)
	Input.action_release("steer_left"); Input.action_release("steer_right")
	var s := clampf(ang * 2.5, -1, 1)
	if s > 0.05: Input.action_press("steer_left", s)
	elif s < -0.05: Input.action_press("steer_right", -s)
	var every := int(OS.get_environment("SHOT_EVERY")) if OS.get_environment("SHOT_EVERY") != "" else 60
	if n % every == 0:
		var path := OUT + "side_%03d.png" % (n / every)
		root.get_viewport().get_texture().get_image().save_png(path)
		saved.append(path)
		print("shot %d n=%d on %s d=%.0f pos %s spd %.0f" % [saved.size(), n, p.name, off, car.global_position.round(), car.velocity.length()])
	if n >= int(OS.get_environment("FRAMES")):
		var w := 640
		var h := 360
		var sheet := Image.create(w * 2, h * ((saved.size() + 1) / 2), false, Image.FORMAT_RGB8)
		for i in saved.size():
			var im := Image.load_from_file(saved[i])
			im.resize(w, h)
			im.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(im, Rect2i(0, 0, w, h), Vector2i((i % 2) * w, (i / 2) * h))
		sheet.save_png(OUT + "side_sheet.png")
		quit()
	return false
