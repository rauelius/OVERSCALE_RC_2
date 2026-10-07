extends SceneTree
## Drives the car into the road's barrier at a few angles and reports what
## happens: speed after 0.25 s and 1.2 s, how far it got, wall-hit count.
## Env: TRACK (default gillette_castle), AT (route fraction), OLD=1 for the
## old stop-dead behaviour.
var main: Node
var car: RCCar
var route: Path3D
var f := 0
var trial := 0
var angles := [20.0, 45.0, 70.0, 88.0]
var start_pos := Vector3.ZERO
var hits := 0
var log_speed := []

func _initialize() -> void:
	RaceSetup.mode = "time_trial"
	var track := OS.get_environment("TRACK") if OS.get_environment("TRACK") != "" else "gillette_castle"
	main = load("res://scenes/tracks/%s.tscn" % track).instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	route = main.get_node("Roads/MainRoad")
	car.wall_hit.connect(func(_v): hits += 1)

func _physics_process(_d: float) -> bool:
	f += 1
	var rm := main.get_node_or_null("RaceManager")
	if not car.controls_enabled:
		if f == 4 and rm and rm.has_method("_go"):
			rm.call("_go")
		return false
	if OS.has_environment("OLD"):
		car.wall_scrape = false
	if trial >= angles.size():
		quit()
		return true
	var local := f % 120
	if local == 1:
		_place(angles[trial])
		hits = 0
	Input.action_press("accelerate")
	if local == 15:
		log_speed.append(car.speed)
	if local == 72:
		log_speed.append(car.speed)
	if local == 119:
		print("angle %2d deg: speed 30 -> %.1f (0.25 s) -> %.1f (1.2 s), moved %.1f m, wall hits %d, scraping %.2f" % [angles[trial], log_speed[0], log_speed[1], car.global_position.distance_to(start_pos), hits, car._scraping])
		log_speed.clear()
		trial += 1
	return false

func _place(angle: float) -> void:
	var c := route.curve
	var at := float(OS.get_environment("AT")) if OS.get_environment("AT") != "" else 0.05
	var d := c.get_baked_length() * at
	var p := route.to_global(c.sample_baked(d))
	var q := route.to_global(c.sample_baked(d + 2.0))
	var fwd := (q - p).normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	var half := 8.0
	if route.has_method("width_at"):
		half = float(route.call("width_at", d)) * 0.5
	var dir := fwd.rotated(Vector3.UP, -deg_to_rad(angle))   # angled toward the right edge
	var pos := p + right * (half - 4.0) + Vector3.UP * 0.5
	car.warp_to(Transform3D(Basis.looking_at(dir, Vector3.UP), pos))
	car.speed = 30.0
	car.velocity = dir * 30.0
	start_pos = pos
