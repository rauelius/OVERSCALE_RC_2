extends SceneTree
## Park the car in the mud beside the main road and wait for the mud's
## monster. Env TRACK, D, LAT (metres from the road's centre), SHOTS=1 for
## pictures of the grab. Prints when it grabs and when the car is put back.
const OUT := "/tmp/claude-0/-home-claude-pocket-racing/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/views/"
var main: Node
var car: RCCar
var route: Path3D
var f := 0
var n := 0
var placed := false
var grabbed := -1
var saved: Array = []
func _initialize() -> void:
	RaceSetup.mode = "time_trial"
	main = load("res://scenes/tracks/%s.tscn" % OS.get_environment("TRACK")).instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	route = main.get_node("Roads/MainRoad")
	car.respawned.connect(func(): if placed: print("RESPAWNED after %.1f s" % (n / 60.0)))
func _physics_process(_d: float) -> bool:
	f += 1
	if not car.controls_enabled:
		return false
	if not placed:
		placed = true
		var c := route.curve
		var d := float(OS.get_environment("D"))
		var p := route.to_global(c.sample_baked(d))
		var q := route.to_global(c.sample_baked(d + 2.0))
		var fwd := (q - p).normalized()
		var right := fwd.cross(Vector3.UP).normalized()
		var at := p + right * float(OS.get_environment("LAT")) + Vector3.UP * 3.0
		var hit := car.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3.DOWN * 20.0))
		if not hit.is_empty():
			at = (hit.position as Vector3) + Vector3.UP * 0.6
		car.warp_to(Transform3D(Basis.looking_at(fwd, Vector3.UP), at))
		print("parked at ", at.round())
		return false
	n += 1
	if n == 30:
		print("in mud: %s (feel %s)" % [car.mud_until > Time.get_ticks_msec(), car.call("_feel")])
	if grabbed < 0 and car.held_left > 0.0:
		grabbed = n
		print("GRABBED after %.1f s" % (n / 60.0))
	if OS.get_environment("SHOTS") == "1" and grabbed > 0 and (n - grabbed) % 12 == 0 and n - grabbed <= 96:
		var path := OUT + "mud_%02d.png" % saved.size()
		root.get_viewport().get_texture().get_image().save_png(path)
		saved.append(path)
	if n > 60 * 11:
		if not saved.is_empty():
			var w := 640
			var h := 360
			var sheet := Image.create(w * 2, h * ((saved.size() + 1) / 2), false, Image.FORMAT_RGB8)
			for i in saved.size():
				var im := Image.load_from_file(saved[i])
				im.resize(w, h)
				im.convert(Image.FORMAT_RGB8)
				sheet.blit_rect(im, Rect2i(0, 0, w, h), Vector2i((i % 2) * w, (i / 2) * h))
			sheet.save_png(OUT + "mud_sheet.png")
		quit()
	return false
