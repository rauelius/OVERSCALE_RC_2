extends SceneTree
## Captain Kidd's: force lap 2 (the UFO arrives, late afternoon), then lap 3
## (night, the beam): drive the straight without boosting and see if it
## takes you. MODE=escape boosts and jumps instead. Shots in views/ufo_*.png.
const OUT := "/tmp/claude-0/-home-claude-pocket-racing/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/views/"
var main: Node
var car: RCCar
var rm: Node
var route: Path3D
var f := 0
var t0 := -1
var saved: Array = []
var taken := false
func _initialize() -> void:
	RaceSetup.mode = "time_trial"
	main = load("res://scenes/tracks/captain_kidd.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	rm = main.get_node("RaceManager")
	route = main.get_node("Roads/MainRoad")
	car.respawned.connect(func(): if t0 > 0: taken = true; print("TAKEN (respawned) at f=%d" % (f - t0)))
func _shot(nm: String) -> void:
	var path := OUT + "ufo_%s.png" % nm
	root.get_viewport().get_texture().get_image().save_png(path)
	saved.append(path)
func _warp(d: float) -> void:
	var c := route.curve
	var p := route.to_global(c.sample_baked(d))
	var q := route.to_global(c.sample_baked(d + 2.0))
	car.warp_to(Transform3D(Basis.looking_at((q - p).normalized(), Vector3.UP), p + Vector3.UP * 0.6))
	car.speed = 20.0
func _physics_process(_d: float) -> bool:
	f += 1
	if not car.controls_enabled:
		return false
	if t0 < 0:
		t0 = f
		rm.set("lap", 2)
		_warp(route.curve.get_closest_offset(route.to_local(Vector3(-62, 0.4, -40))))
	var k := f - t0
	if k == 60 * 7:
		_shot("lap2")
	if k == 60 * 8:
		rm.set("lap", 3)
		_warp(route.curve.get_closest_offset(route.to_local(Vector3(-62, 0.4, -60))))
	if k > 60 * 8:
		var escape := OS.get_environment("MODE") == "escape"
		Input.action_press("accelerate", 0.7)
		if escape:
			car.boost = 100.0
			Input.action_press("boost")
			if k % 40 == 0: Input.action_press("jump")
			elif k % 40 == 3: Input.action_release("jump")
		var c := route.curve
		var off := c.get_closest_offset(route.to_local(car.global_position))
		var tgt := route.to_global(c.sample_baked(off + 15.0))
		var ang := (-car.global_basis.z).signed_angle_to((tgt - car.global_position) * Vector3(1, 0, 1), Vector3.UP)
		Input.action_release("steer_left"); Input.action_release("steer_right")
		if ang > 0.05: Input.action_press("steer_left", clampf(ang * 2.0, 0, 1))
		elif ang < -0.05: Input.action_press("steer_right", clampf(-ang * 2.0, 0, 1))
		if k % 60 == 0:
			print("t=%.0f pos %s spd %.0f tractor %s held %.1f" % [(k - 480) / 60.0, car.global_position.round(), car.velocity.length(), car.tractor_until > Time.get_ticks_msec(), car.held_left])
	if k == 60 * 14 or k == 60 * 16:
		_shot("lap3_%d" % k)
	if k > 60 * 18:
		print("taken: ", taken)
		var w := 640
		var h := 360
		var sheet := Image.create(w * 2, h * ((saved.size() + 1) / 2), false, Image.FORMAT_RGB8)
		for i in saved.size():
			var im := Image.load_from_file(saved[i])
			im.resize(w, h)
			im.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(im, Rect2i(0, 0, w, h), Vector2i((i % 2) * w, (i / 2) * h))
		sheet.save_png(OUT + "ufo_sheet.png")
		quit()
	return false
