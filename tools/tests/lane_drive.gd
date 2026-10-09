extends SceneTree
## Drive a stretch at a fixed offset from a road's centre line, to find
## places a car gets stuck. Env TRACK, ROAD (Roads/ child, default
## MainRoad), FROM (route point name on the main road or a distance), LAT
## (metres right of centre, comma list), SECONDS. Prints progress and any
## stall (under 4 m in 1.5 s), respawns.
var main: Node
var car: RCCar
var road: Path3D
var f := 0
var lats: PackedFloat32Array
var li := 0
var start_d := 0.0
var t := 0
var last_d := 0.0
var hist: Array = []
var seconds := 20.0
var started := false

func _initialize() -> void:
	RaceSetup.mode = "time_trial"
	main = load("res://scenes/tracks/%s.tscn" % OS.get_environment("TRACK")).instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	road = main.get_node("Roads/" + (OS.get_environment("ROAD") if OS.get_environment("ROAD") != "" else "MainRoad"))
	for s in OS.get_environment("LAT").split(",", false):
		lats.append(float(s))
	if OS.get_environment("SECONDS") != "":
		seconds = float(OS.get_environment("SECONDS"))
	car.respawning.connect(func(): print("  RESPAWN at %s" % car.global_position.round()))

func _frame_at(d: float) -> Array:
	var c := road.curve
	var L := c.get_baked_length()
	var p := road.to_global(c.sample_baked(fposmod(d, L)))
	var q := road.to_global(c.sample_baked(fposmod(d + 1.0, L)))
	var fwd := (q - p).normalized()
	return [p, fwd, fwd.cross(Vector3.UP).normalized()]

func _start_run() -> void:
	var fr := OS.get_environment("FROM")
	start_d = float(fr) if fr.is_valid_float() else 0.0
	if not fr.is_valid_float():
		# Find the checkpoint box of that name.
		var cp := main.find_child(fr, true, false) as Node3D
		if cp:
			start_d = road.curve.get_closest_offset(road.to_local(cp.global_position))
	var a := _frame_at(start_d)
	var pos: Vector3 = (a[0] as Vector3) + (a[2] as Vector3) * lats[li] + Vector3.UP * 0.8
	car.warp_to(Transform3D(Basis.looking_at(a[1], Vector3.UP), pos))
	car.velocity = (a[1] as Vector3) * 20.0
	car.speed = 20.0
	t = 0
	last_d = start_d
	hist.clear()
	print("lat %.1f from d=%.0f" % [lats[li], start_d])

func _physics_process(_d: float) -> bool:
	f += 1
	var rm := main.get_node("RaceManager")
	if not started:
		if int(rm.get("state")) != 1:
			return false
		started = true
		_start_run()
		Input.action_press("accelerate")
	t += 1
	var c := road.curve
	var d := c.get_closest_offset(road.to_local(car.global_position))
	var a := _frame_at(d + 12.0)
	var target: Vector3 = (a[0] as Vector3) + (a[2] as Vector3) * lats[li]
	var fwd := -car.global_basis.z
	var to := target - car.global_position
	to.y = 0
	var ang := Vector3(fwd.x, 0, fwd.z).signed_angle_to(to.normalized(), Vector3.UP)
	var s := clampf(ang * 2.5, -1.0, 1.0)
	Input.action_release("steer_left"); Input.action_release("steer_right")
	if s > 0.05: Input.action_press("steer_left", s)
	elif s < -0.05: Input.action_press("steer_right", -s)
	hist.append(car.global_position)
	if hist.size() > 90 and hist[hist.size() - 91].distance_to(car.global_position) < 4.0 and t % 30 == 0:
		var hits: Array = []
		for i in car.get_slide_collision_count():
			var col := car.get_slide_collision(i)
			hits.append("%s n=%s" % [main.get_path_to(col.get_collider() as Node), col.get_normal().snappedf(0.01)])
		print("  STALL t=%.1f at %s d=%.0f speed=%.1f spd=%.1f floor=%s held=%.1f hits=%s" % [t / 60.0, car.global_position.round(), d, car.velocity.length(), car.speed, car.is_on_floor(), car.held_left, hits])
	if t % 120 == 0:
		print("  t=%.0f d=%.0f pos=%s" % [t / 60.0, d, car.global_position.round()])
	if t > seconds * 60:
		li += 1
		if li >= lats.size():
			return true
		_start_run()
	return false
