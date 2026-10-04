extends SceneTree
## Autopilot race test. Args: <mode> [max_seconds]
##   main   : follow the main road for a full 3-lap race
##   high   : boost pad → crest kicker → high road
##   rail   : kicker → grind rail → high road (balances automatically)
var main: Node
var car: RCCar
var rm: Node
var route: Path3D
var high: Path3D
var f := 0
var mode := "main"
var max_frames := 60 * 240
var respawns := 0
var last_lap := 1
var last_next := 0
var events: Array = []
var on_high := false
var max_y := -99.0
var rail_done := false
var cheer_logged := false
var visited_high := false
var last_ground := Vector3.ZERO
var was_grinding := false

func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	mode = a[0]
	if a.size() > 1: max_frames = int(a[1]) * 60
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://records.cfg"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://ghost_backyard_canyon.bin"))
	main = load("res://scenes/tracks/backyard_canyon.tscn").instantiate()
	if OS.get_environment("SNAKES") != "1":
		main.get_node("RaceManager").set("snake_fields", [])   # keep lap times repeatable
	root.add_child(main)
	car = main.get_node("Car")
	rm = main.get_node("RaceManager")
	route = main.get_node("Roads/MainRoad")
	high = main.get_node("Roads/HighRoad")
	car.respawned.connect(func(): respawns += 1; events.append("RESPAWN f=%d (fell near %s)" % [f, last_ground.round()]))

func steer_toward(path: Path3D, lookahead: float) -> void:
	var c := path.curve
	var off := c.get_closest_offset(path.to_local(car.global_position))
	var target := path.to_global(c.sample_baked(minf(off + lookahead, c.get_baked_length())))
	var fwd := -car.global_basis.z
	var to := target - car.global_position
	var up := car.global_basis.y
	to -= up * to.dot(up)
	var ang := fwd.signed_angle_to(to.normalized(), up)
	var s := clampf(ang * 2.5, -1.0, 1.0)
	Input.action_release("steer_left"); Input.action_release("steer_right")
	if s > 0.05: Input.action_press("steer_left", s)
	elif s < -0.05: Input.action_press("steer_right", -s)

func _physics_process(_d: float) -> bool:
	f += 1
	max_y = maxf(max_y, car.global_position.y)
	if car.is_on_floor(): last_ground = car.global_position
	Input.action_press("accelerate")
	var hd := high.curve.get_closest_offset(high.to_local(car.global_position))
	var hp := high.to_global(high.curve.sample_baked(hd))
	var near_high := hp.distance_to(car.global_position) < 3.0 and car.is_on_floor()
	if near_high and not on_high:
		events.append("ON HIGH ROAD f=%d at %s" % [f, car.global_position.round()])
	on_high = near_high
	if on_high: visited_high = true

	if car.is_grinding:
		Input.action_release("steer_left"); Input.action_release("steer_right")
		var pred: float = car.grind_balance + 0.35 * car.get("_balance_velocity")
		if pred > 0.06: Input.action_press("steer_right")
		elif pred < -0.06: Input.action_press("steer_left")
	elif mode == "main":
		steer_toward(route, 16.0)
	elif mode != "main" and (rm.get("_next") >= 3 or (visited_high and not on_high and car.is_on_floor() and car.global_position.x < -150.0)):
		steer_toward(route, maxf(16.0, car.velocity.length() * 0.45))
	elif mode == "high":
		if on_high or (rm.get("_next") >= 2 and not on_high and car.global_position.y > 15.0):
			steer_toward(high, maxf(14.0, car.velocity.length() * 0.45))
		else:
			_follow_lane(8.0)
	elif mode == "rail":
		if rail_done or on_high:
			steer_toward(high, maxf(14.0, car.velocity.length() * 0.45))
		elif car.global_position.z < -205.0:
			_follow_lane(5.0)
		else:
			_follow_lane(-6.0)
	if mode != "main" and not car.is_grinding and car.boost > 25.0 and car.is_on_floor():
		Input.action_press("boost")
	else:
		Input.action_release("boost")
	if car.is_grinding and not was_grinding:
		events.append("GRIND START f=%d at %s" % [f, car.global_position.round()])
	if was_grinding and not car.is_grinding:
		events.append("GRIND END f=%d at %s balance=%.2f" % [f, car.global_position.round(), car.grind_balance])
		rail_done = true
	was_grinding = car.is_grinding

	if mode == "rail" and rail_done and f % 15 == 0 and rm.get("_next") < 3:
		events.append("  trace f=%d pos=%s spd=%.1f vel=%.1f floor=%s boost=%.0f turbo=%s" % [f, car.global_position.round(), car.speed, car.velocity.length(), car.is_on_floor(), car.boost, car.is_turbo()])
	var ca: Node = car.get_node("CarAudio")
	if f % 120 == 0 or (car.is_grinding and f % 30 == 0):
		events.append("  audio f=%d spd=%.0f engine gear=%d rpm=%.0f | road=%.1f skid=%.1f boost=%.1f grind=%.1f | grinding=%s turbo=%s" % [f, car.velocity.length(), ca.get("gear"), ca.get("rpm"), ca.get("_roll")["asphalt"].volume_db, ca.get("_skid").volume_db, ca.get("_boost").volume_db, ca.get("_grind").volume_db, car.is_grinding, car.is_turbo()])
	var amb: Node = main.get_node("Ambience")
	var cheer: AudioStreamPlayer = amb.get("_cheer")
	if cheer.playing and not cheer_logged:
		cheer_logged = true
		events.append("  CHEER playing f=%d stream=%s music_db=%.1f" % [f, cheer.stream.resource_path.get_file(), root.get_node("Music").player.volume_db])
	if not cheer.playing: cheer_logged = false
	if rm.lap != last_lap or rm.get("_next") != last_next:
		events.append("f=%d t=%.2f lap=%d next_cp=%d pos=%s" % [f, rm.race_time, rm.lap, rm.get("_next"), car.global_position.round()])
		last_lap = rm.lap
		last_next = rm.get("_next")
	if rm.state == 2 or f >= max_frames:
		print("MODE ", mode)
		for e in events: print("  ", e)
		print("  state=%d race_time=%.2f laps=%s respawns=%d max_y=%.1f" % [rm.state, rm.race_time, rm.lap_times, respawns, max_y])
		return true
	if (mode == "high" or mode == "rail") and f > 60 * 40:
		print("MODE ", mode)
		for e in events: print("  ", e)
		print("  respawns=%d max_y=%.1f" % [respawns, max_y])
		return true
	return false

## Drive along the main road but offset to one side (to hit kickers/pads).
func _follow_lane(lateral: float) -> void:
	var c := route.curve
	var off := c.get_closest_offset(route.to_local(car.global_position))
	var total := c.get_baked_length()
	var a := c.sample_baked(clampf(off + 15.0, 0, total))
	var b := c.sample_baked(clampf(off + 16.0, 0, total))
	var fwd_c := (b - a).normalized()
	var right := fwd_c.cross(Vector3.UP).normalized()
	var target := route.to_global(a + right * lateral)
	var fwd := -car.global_basis.z
	var to := target - car.global_position
	var up := car.global_basis.y
	to -= up * to.dot(up)
	var ang := fwd.signed_angle_to(to.normalized(), up)
	var s := clampf(ang * 2.5, -1.0, 1.0)
	Input.action_release("steer_left"); Input.action_release("steer_right")
	if s > 0.05: Input.action_press("steer_left", s)
	elif s < -0.05: Input.action_press("steer_right", -s)
