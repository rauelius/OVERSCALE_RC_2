extends SceneTree
## What the player actually sees: the real chase camera, autopilot on the
## main road, a screenshot each time the car passes one of the distances.
## Env TRACK; args: <d1> <d2> ... ; env START=<d> warps the car there first
## (default: 40 before the first shot). LOOK=back holds look-back.
## Saves views/<track>_cam_<d>.png and views/<track>_camsheet.png.
const OUT := "/tmp/claude-0/-home-claude-pocket-racing/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/views/"
var main: Node
var car: RCCar
var route: Path3D
var f := 0
var shots: Array = []
var next_shot := 0
var track := ""
var saved: Array = []
var last_off := -1.0
var warped := false
var timeout := 0


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	RaceSetup.mode = "time_trial"
	track = OS.get_environment("TRACK")
	main = load("res://scenes/tracks/%s.tscn" % track).instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	route = main.get_node("Roads/MainRoad")
	for a in OS.get_cmdline_user_args():
		shots.append(float(a))
	shots.sort()


func _steer(lookahead: float) -> void:
	var c := route.curve
	var off := c.get_closest_offset(route.to_local(car.global_position))
	var target := route.to_global(c.sample_baked(fposmod(off + lookahead, c.get_baked_length())))
	var fwd := -car.global_basis.z
	var to := target - car.global_position
	var up := car.global_basis.y
	to -= up * to.dot(up)
	var ang := fwd.signed_angle_to(to.normalized(), up)
	var s := clampf(ang * 2.5, -1.0, 1.0)
	Input.action_release("steer_left"); Input.action_release("steer_right")
	if s > 0.05: Input.action_press("steer_left", s)
	elif s < -0.05: Input.action_press("steer_right", -s)


func _xform_at(d: float) -> Transform3D:
	var c := route.curve
	var L := c.get_baked_length()
	var p := route.to_global(c.sample_baked(fposmod(d, L), true))
	var q := route.to_global(c.sample_baked(fposmod(d + 2.0, L), true))
	var up := route.global_basis * c.sample_baked_up_vector(fposmod(d, L), true)
	return Transform3D(Basis.looking_at((q - p).normalized(), up), p + up * 0.8)


func _hide_ui(n: Node) -> void:
	for c in n.get_children():
		if c is CanvasLayer:
			(c as CanvasLayer).visible = false
		_hide_ui(c)


func _physics_process(_d: float) -> bool:
	f += 1
	if f == 3:
		_hide_ui(root)
	if not car.controls_enabled:
		return false
	if not warped:
		warped = true
		var start: float = float(OS.get_environment("START")) if OS.get_environment("START") != "" else float(shots[0]) - 40.0
		car.warp_to(_xform_at(maxf(start, 1.0)))
		car.speed = 30.0
		car.velocity = -car.global_basis.z * 30.0
		return false
	Input.action_press("accelerate")
	if OS.get_environment("LOOK") == "back":
		Input.action_press("look_back")
	_steer(maxf(16.0, car.velocity.length() * 0.45))
	var off := route.curve.get_closest_offset(route.to_local(car.global_position))
	timeout += 1
	if next_shot < shots.size() and last_off >= 0.0 and last_off <= shots[next_shot] and off > shots[next_shot] and off - last_off < 30.0:
		var path := OUT + "%s_cam_%04d.png" % [track, int(shots[next_shot])]
		root.get_viewport().get_texture().get_image().save_png(path)
		saved.append(path)
		print("shot %d at %s (off %.0f)" % [shots[next_shot], car.global_position.round(), off])
		var cam := main.get_node("ChaseCamera") as Camera3D
		var faded: Array = []
		for g in cam.get("_faded"):
			faded.append("%s=%.2f" % [main.get_path_to(g), float(cam.get("_faded")[g])])
		print("   cam %s faded %s" % [cam.global_position.round(), faded])
		var space := cam.get_world_3d().direct_space_state
		var ex: Array[RID] = [car.get_rid()]
		var focus := car.global_position + car.global_basis.y * 0.8
		for _i in 6:
			var q := PhysicsRayQueryParameters3D.create(focus, cam.global_position)
			q.exclude = ex
			var hit := space.intersect_ray(q)
			if hit.is_empty():
				break
			print("   ray hits ", main.get_path_to(hit.collider), " at ", (hit.position as Vector3).round())
			ex.append(hit.rid)
		next_shot += 1
		timeout = 0
	last_off = off
	if next_shot >= shots.size() or timeout > 60 * 40:
		if timeout > 60 * 40:
			print("gave up waiting for d=%s (car at off %.0f %s)" % [shots[next_shot], off, car.global_position.round()])
		_sheet()
		return true
	return false


func _sheet() -> void:
	if saved.is_empty():
		quit()
		return
	var w := 640
	var h := 360
	var sheet := Image.create(w * 2, h * ((saved.size() + 1) / 2), false, Image.FORMAT_RGB8)
	for i in saved.size():
		var im := Image.load_from_file(saved[i])
		im.resize(w, h)
		im.convert(Image.FORMAT_RGB8)
		sheet.blit_rect(im, Rect2i(0, 0, w, h), Vector2i((i % 2) * w, (i / 2) * h))
	sheet.save_png(OUT + "%s_camsheet.png" % track)
	print("sheet ", OUT + "%s_camsheet.png" % track)
	quit()
