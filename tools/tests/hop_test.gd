extends SceneTree
## Backyard's last lap: the giant snake hopping across the road ahead of the
## player and dropping eggs. Jumps the race straight to the snake lap, drives
## the player on autopilot, counts hops / eggs / hits, and (with a display)
## saves views/hop_sheet.png. Env SECS (default 30).
const OUT := "/tmp/claude-0/-home-claude-pocket-racing/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/views/"
var main: Node
var car: RCCar
var rm: Node
var route: Path3D
var f := 0
var t0 := -1
var hops := 0
var eggs := 0
var hits := {}
var saved: Array = []
var seen_snakes := {}
var seen_eggs := {}
func _initialize() -> void:
	RaceSetup.mode = "race"
	main = load("res://scenes/tracks/backyard_canyon.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	rm = main.get_node("RaceManager")
	route = main.get_node("Roads/MainRoad")
func steer_toward(path: Path3D, lookahead: float) -> void:
	var c := path.curve
	var off := c.get_closest_offset(path.to_local(car.global_position))
	var target := path.to_global(c.sample_baked(fposmod(off + lookahead, c.get_baked_length())))
	var fwd := -car.global_basis.z
	var to := target - car.global_position
	var up := car.global_basis.y
	to -= up * to.dot(up)
	var s := clampf(fwd.signed_angle_to(to.normalized(), up) * 2.5, -1.0, 1.0)
	Input.action_release("steer_left"); Input.action_release("steer_right")
	if s > 0.05: Input.action_press("steer_left", s)
	elif s < -0.05: Input.action_press("steer_right", -s)
func _physics_process(_d: float) -> bool:
	f += 1
	if not car.controls_enabled:
		return false
	if t0 < 0:
		t0 = f
		for r in rm.racers:
			var nm: String = r.name
			hits[nm] = 0
			(r.car as RCCar).hit_taken.connect(func(): hits[nm] += 1; print("  f=%d %s HIT at %s" % [f - t0, nm, (r.car as Node3D).global_position.round()]))
		rm.set("lap", rm.get("giant_snake_lap"))
		rm.set("_snake_rose", true)
		rm.call("_giant_snake_rise")
		rm.set("_hop_wait", 3.0)
	var k := f - t0
	Input.action_press("accelerate")
	steer_toward(route, maxf(16.0, car.velocity.length() * 0.45))
	for n in main.get_parent().get_children() + main.get_children():
		if n is GiantSnake and not seen_snakes.has(n):
			seen_snakes[n] = true
			hops += 1
			print("  f=%d snake #%d, car at %s" % [k, hops, car.global_position.round()])
		elif n is SnakeEgg and not seen_eggs.has(n):
			seen_eggs[n] = true
			eggs += 1
	if DisplayServer.get_name() != "headless" and k % int(OS.get_environment("EVERY") if OS.get_environment("EVERY") != "" else "30") == 0 and k > int(OS.get_environment("FROM") if OS.get_environment("FROM") != "" else "200") and saved.size() < 16:
		var path := OUT + "hop_%d.png" % k
		root.get_viewport().get_texture().get_image().save_png(path)
		saved.append(path)
	var secs := int(OS.get_environment("SECS")) if OS.get_environment("SECS") != "" else 30
	if k > secs * 60:
		print("hops=%d eggs=%d hits=%s lap=%d" % [hops, eggs, hits, rm.get("lap")])
		if not saved.is_empty():
			var w := 640
			var h := 360
			var sheet := Image.create(w * 2, h * ((saved.size() + 1) / 2), false, Image.FORMAT_RGB8)
			for i in saved.size():
				var im := Image.load_from_file(saved[i])
				im.resize(w, h)
				im.convert(Image.FORMAT_RGB8)
				sheet.blit_rect(im, Rect2i(0, 0, w, h), Vector2i((i % 2) * w, (i / 2) * h))
			sheet.save_png(OUT + "hop_sheet.png")
		quit()
	return false
