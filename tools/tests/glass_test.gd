extends SceneTree
## Ram a Meriden Square glass wall again and again: does it crack, break on
## the fifth, drop you in (fountain / tar) and put you back? Env WALL
## (UpperGlass / ServiceGlass). Shots in views/glass_*.png.
const OUT := "/tmp/claude-0/-home-claude-pocket-racing/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/views/"
var main: Node
var car: RCCar
var wall: Node
var f := 0
var t0 := -1
var tries := 0
var saved: Array = []
func _initialize() -> void:
	RaceSetup.mode = "time_trial"
	main = load("res://scenes/tracks/meriden_square.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	wall = main.find_child(OS.get_environment("WALL"), true, false)
	car.respawned.connect(func(): if t0 > 0: print("respawned at %s (f=%d)" % [car.global_position.round(), f - t0]))
func _ram() -> void:
	var outward: Vector3 = wall.get("outward")
	var panel := wall.get_child(wall.get_child_count() / 2) as Node3D
	var target := panel.global_position
	var start := target - outward * float(OS.get_environment("BACK") if OS.get_environment("BACK") != "" else "3.5")
	start.y = target.y - 1.0
	var hit := car.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(start + Vector3.UP * 3.0, start + Vector3.DOWN * 6.0))
	if not hit.is_empty():
		start = (hit.position as Vector3) + Vector3.UP * 0.6
	print("wall out=%s panel=%s start=%s" % [outward, target, start])
	car.warp_to(Transform3D(Basis.looking_at(outward, Vector3.UP), start))
	car.velocity = outward * 26.0
	car.speed = 26.0
	car.reset_physics_interpolation()
	var cam := main.get_node("ChaseCamera")
	cam.call("snap_to_target")
func _physics_process(_d: float) -> bool:
	f += 1
	if not car.controls_enabled:
		return false
	if t0 < 0:
		t0 = f
	var k := f - t0
	Input.action_press("accelerate")
	if OS.get_environment("DBG") != "" and tries >= 5 and tries <= 6 and k % 3 == 0 and (k % 90) < 40:
		var hits_s := []
		for i in car.get_slide_collision_count():
			var c := car.get_slide_collision(i)
			hits_s.append("%s n=%s" % [(c.get_collider() as Node).name, c.get_normal().snapped(Vector3.ONE * 0.01)])
		print("  k=%d pos=%s v=%s imp=%.1f %s" % [k, car.global_position.snapped(Vector3.ONE * 0.1), car.velocity.snapped(Vector3.ONE * 0.1), car.impact_speed, hits_s])
	if k % 90 == 1 and tries < 10:
		tries += 1
		_ram()
	if k % 90 == 30:
		print("try %d: hits=%d  car %s held %.1f" % [tries, wall.get("hits"), car.global_position.round(), car.held_left])
		var path := OUT + "glass_%d.png" % tries
		root.get_viewport().get_texture().get_image().save_png(path)
		saved.append(path)
	if false:
		var path := OUT + "glass_break_%d.png" % k
		root.get_viewport().get_texture().get_image().save_png(path)
		saved.append(path)
	if k > 90 * 11:
		var w := 640
		var h := 360
		var sheet := Image.create(w * 2, h * ((saved.size() + 1) / 2), false, Image.FORMAT_RGB8)
		for i in saved.size():
			var im := Image.load_from_file(saved[i])
			im.resize(w, h)
			im.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(im, Rect2i(0, 0, w, h), Vector2i((i % 2) * w, (i / 2) * h))
		sheet.save_png(OUT + "glass_sheet.png")
		quit()
	return false
