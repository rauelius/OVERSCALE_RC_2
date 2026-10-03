extends SceneTree
## Counts crowd cheers over a 3-lap race by wrapping TrackAmbience.cheer().
var main: Node
var f := 0
var rm: Node
var calls := []
var car: RCCar
var route: Path3D
func _initialize() -> void:
	main = load("res://scenes/tracks/backyard_canyon.tscn").instantiate()
	root.add_child(main)
	rm = main.get_node("RaceManager")
	car = main.get_node("Car")
	route = main.get_node("Roads/MainRoad")
func _physics_process(_d: float) -> bool:
	f += 1
	if f == 2:
		var amb: Node = main.get_node("Ambience")
		var cheer: AudioStreamPlayer = amb.get("_cheer")
		cheer.finished.connect(func(): pass)
		# Record every time the cheer player is (re)started.
		amb.set_meta("count", 0)
	var cheer: AudioStreamPlayer = main.get_node("Ambience").get("_cheer")
	var key: String = cheer.stream.resource_path.get_file() if cheer.stream else ""
	if cheer.playing and (calls.is_empty() or calls[-1][1] != rm.lap or calls[-1][2] != key or rm.state == 2 and calls[-1][3] != 2):
		calls.append([f, rm.lap, key, rm.state])
	Input.action_press("accelerate")
	var c := route.curve
	var off := c.get_closest_offset(route.to_local(car.global_position))
	var target := route.to_global(c.sample_baked(minf(off + 16.0, c.get_baked_length())))
	var fwd := -car.global_basis.z
	var to := target - car.global_position
	to.y = 0
	var ang := Vector3(fwd.x, 0, fwd.z).normalized().signed_angle_to(to.normalized(), Vector3.UP)
	Input.action_release("steer_left"); Input.action_release("steer_right")
	if ang > 0.02: Input.action_press("steer_left", clampf(ang * 2.5, 0, 1))
	elif ang < -0.02: Input.action_press("steer_right", clampf(-ang * 2.5, 0, 1))
	if rm.state == 2:
		if f % 10 == 0 and calls.size() > 0 and calls[-1][3] == 2:
			print("cheers [frame, lap, sound, state]: ", calls)
			print("music volume now: %.1f dB (normal is -7)" % root.get_node("Music").player.volume_db)
			return true
	return f > 60 * 200
