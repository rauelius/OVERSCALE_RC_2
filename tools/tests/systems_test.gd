extends SceneTree
## Race-system checks: respawn at checkpoint, wrong way, records, ghost.
var main: Node
var car: RCCar
var rm: Node
var hud: Node
var f := 0
var phase := "race1"
var log: Array = []
var reset_at := -1
var turned := false
var ghost_moves := 0
var last_ghost := Vector3.ZERO

func _initialize() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://records.cfg"))
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://ghost_backyard_canyon.bin"))
	_load()

func _load() -> void:
	main = load("res://scenes/tracks/backyard_canyon.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	rm = main.get_node("RaceManager")
	hud = main.get_node("RaceHUD")

func steer(lookahead: float) -> void:
	var route: Path3D = main.get_node("Roads/MainRoad")
	var c := route.curve
	var off := c.get_closest_offset(route.to_local(car.global_position))
	var target := route.to_global(c.sample_baked(minf(off + lookahead, c.get_baked_length())))
	var fwd := -car.global_basis.z
	var to := target - car.global_position
	to.y = 0
	var ang := Vector3(fwd.x, 0, fwd.z).normalized().signed_angle_to(to.normalized(), Vector3.UP)
	var s := clampf(ang * 2.5, -1.0, 1.0)
	Input.action_release("steer_left"); Input.action_release("steer_right")
	if s > 0.05: Input.action_press("steer_left", s)
	elif s < -0.05: Input.action_press("steer_right", -s)

func _physics_process(_d: float) -> bool:
	f += 1
	if phase == "race1":
		Input.action_press("accelerate")
		steer(16.0)
		# Mid-lap, press reset: should respawn at the last checkpoint with speed.
		if rm.get("_next") == 3 and not log.has("seen_cp2"):
			log.append("seen_cp2")
			reset_at = f + 90
		if f == reset_at:
			print("BEFORE RESET: car at %s" % car.global_position.round())
			Input.action_press("reset")
		if f == reset_at + 2:
			Input.action_release("reset")
			var cp: Node3D = main.get_node("Race/Checkpoints/Checkpoint2")
			print("RESET: car at %s, checkpoint2 at %s, dist=%.2f, speed=%.1f" % [car.global_position.round(), cp.global_position.round(), car.global_position.distance_to(cp.global_position), car.speed])
		if rm.state == 2:
			print("RACE1 finished: total=%.2f laps=%s" % [rm.race_time, rm.lap_times])
			var rec := Records.load_track("backyard_canyon")
			var ghost := Records.load_ghost("backyard_canyon")
			print("RECORDS: best_lap=%.2f best_total=%.2f splits=%d ghost_samples=%d" % [rec.best_lap, rec.best_total, rec.best_splits.size(), ghost.size() / 7])
			print("FINISH PANEL visible: ", hud.get("_finish").visible)
			main.queue_free()
			phase = "reload"
			f = 0
	elif phase == "reload":
		if f == 2:
			_load()
			phase = "race2"
			f = 0
	elif phase == "race2":
		Input.action_press("accelerate")
		var gpos: Vector3 = main.get_node("Ghost").global_position
		if gpos.distance_to(last_ghost) > 0.1 and main.get_node("Ghost").visible:
			ghost_moves += 1
		last_ghost = gpos
		# Turn around after a few seconds to trigger the wrong-way warning.
		if f < 600:
			steer(16.0)
		elif not turned:
			Input.action_release("steer_left"); Input.action_press("steer_right")
			var route: Path3D = main.get_node("Roads/MainRoad")
			var off := route.curve.get_closest_offset(car.global_position)
			var tan := (route.curve.sample_baked(off + 1.0) - route.curve.sample_baked(off - 1.0)).normalized()
			if (-car.global_basis.z).dot(tan) < -0.9:
				turned = true
				Input.action_release("steer_right")
				print("turned around at f=%d" % f)
		if f == 520:
			print("RACE2: ghost moved on %d frames so far; best lap shown: %s" % [ghost_moves, hud.get("_best_label").text])
		if turned and f % 30 == 0:
			print("  f=%d pos=%s vel=%s ww=%.2f state=%d" % [f, car.global_position.round(), car.velocity.round(), rm.get("_wrong_way"), rm.state])
		if f > 600 and hud.get("_wrong").visible:
			print("WRONG WAY shown at f=%d" % f)
			return true
		if f > 1100:
			print("WRONG WAY never shown")
			return true
	return false
