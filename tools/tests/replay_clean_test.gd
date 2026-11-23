extends SceneTree
## Replay clean-up (Oct 16): a 1-lap race on autopilot. Checks: the cars go
## and the overview camera comes up after the finish (no car moving or
## making a sound); the replay shows the cars again, turns their wheels and
## uses its cameras; after it, back to the overview with the cars gone.
## TRACK (default backyard_canyon). SHOTS=<folder> saves pictures (renderer).
var main: Node
var car: RCCar
var rm: Node
var route: Path3D
var f := 0
var fin_f := -1
var phase := "race"
var rep_f := -1
var wheel_turns := 0.0
var last_spin := 0.0
var fails: Array[String] = []
var shot_n := 0
var FPS := 60.0
var stolen := false

## (QUICK_FINISH=<s>: you "cross the line" this many seconds in, for a
## shorter run with pictures. FPS: the --fixed-fps used.)

func _initialize() -> void:
	RaceSetup.mode = "race"
	OS.set_environment("INTRO", "0")
	if OS.get_environment("FPS") != "":
		FPS = float(OS.get_environment("FPS"))
	main = load("res://scenes/tracks/%s.tscn" % (OS.get_environment("TRACK") if OS.get_environment("TRACK") != "" else "backyard_canyon")).instantiate()
	main.get_node("RaceManager").set("laps", 1)
	root.add_child(main)
	car = main.get_node("Car")
	rm = main.get_node("RaceManager")
	route = main.get_node("Roads/MainRoad")

func steer() -> void:
	var c := route.curve
	var off := c.get_closest_offset(route.to_local(car.global_position))
	var target := route.to_global(c.sample_baked(fposmod(off + 18.0, c.get_baked_length())))
	var to := target - car.global_position
	var up := car.global_basis.y
	to -= up * to.dot(up)
	var s := clampf((-car.global_basis.z).signed_angle_to(to.normalized(), up) * 2.5, -1.0, 1.0)
	Input.action_release("steer_left"); Input.action_release("steer_right")
	if s > 0.05: Input.action_press("steer_left", s)
	elif s < -0.05: Input.action_press("steer_right", -s)

func _shot(tag: String) -> void:
	if OS.get_environment("SHOTS") == "":
		return
	shot_n += 1
	root.get_texture().get_image().save_png("%s/%02d_%s.png" % [OS.get_environment("SHOTS"), shot_n, tag])

func _cars_quiet() -> String:
	var bad := []
	for r in rm.get("racers"):
		var c: RCCar = r.car
		if c.visible: bad.append("%s visible" % c.name)
		if c == car and c.is_physics_processing(): bad.append("your car still driving")
		for p in c.find_children("*", "AudioStreamPlayer3D", true, false):
			var a := p as AudioStreamPlayer3D
			if a.playing and a.bus != RaceReplay.BUS_HIDDEN and AudioServer.get_bus_index(a.bus) >= 0 and not AudioServer.is_bus_mute(AudioServer.get_bus_index(a.bus)):
				bad.append("%s heard: %s" % [c.name, a.stream.resource_path if a.stream else "?"])
	for n in main.find_children("*", "CanvasLayer", false, false):
		if n.name == "HUD" and (n as CanvasLayer).visible: bad.append("driving HUD showing")
	return ", ".join(bad)

func _process(_d: float) -> bool:
	f += 1
	var rep: Node = rm.get("_replay")
	var cam := root.get_viewport().get_camera_3d()
	match phase:
		"race":
			if int(rm.get("state")) == 1:
				Input.action_press("accelerate")
				steer()
				if OS.get_environment("QUICK_FINISH") != "" and float(rm.get("race_time")) > float(OS.get_environment("QUICK_FINISH")):
					rm.call("_human_finished", rm.get("humans")[0])
			if int(rm.get("state")) == 2:
				Input.action_release("accelerate")
				Input.action_release("steer_left"); Input.action_release("steer_right")
				fin_f = f
				phase = "finish"
				print("finished at %.1f s" % float(rm.get("race_time")))
				_shot("finish")
		"finish":
			if (f - fin_f) == int(FPS * 4):
				print("4 s after the finish: camera %s; cars: %s" % [cam.get_parent().name if cam else "none", _cars_quiet()])
				if not cam or cam.get_parent().name != "OverviewCamera": fails.append("no overview camera")
				if _cars_quiet() != "": fails.append("cars not cleared: " + _cars_quiet())
				print("standings: ", rm.call("_standings_lines"))
				_shot("overview")
			if rep and bool(rep.get("playing")):
				rep_f = f
				phase = "replay"
				last_spin = float(car.get("_wheel_spin"))
				print("replay started %.1f s after the finish, %.1f s long" % [(f - fin_f) / FPS, float(rep.get("_len"))])
		"replay":
			if int((f - rep_f)) == int(FPS * 3):
				var heard := 0
				for p in car.find_children("*", "AudioStreamPlayer3D", true, false):
					if (p as AudioStreamPlayer3D).playing and (p as AudioStreamPlayer3D).bus == RaceReplay.BUS_REPLAY:
						heard += 1
				var bi := AudioServer.get_bus_index(RaceReplay.BUS_REPLAY)
				print("replay: your car has %d sounds playing on the replay bus (bus muted: %s)" % [heard, AudioServer.is_bus_mute(bi) if bi >= 0 else "none"])
				if heard == 0 or bi < 0 or AudioServer.is_bus_mute(bi): fails.append("no car sounds in the replay")
			var spin := float(car.get("_wheel_spin"))
			wheel_turns += absf(wrapf(spin - last_spin, -PI, PI))
			last_spin = spin
			var t := (f - rep_f) / FPS
			# (Oct 23, Rauel: the cars vanished after a wide shot: the overview's
			# camera took over mid-replay.) The replay's camera stays on.
			if bool(rep.get("playing")) and not bool(rep.get("_ending")) and cam and cam.get_parent().name != "ReplayCamera" and not stolen:
				stolen = true
				fails.append("camera %s took over the replay at %.1f s" % [cam.get_parent().name, t])
			# (Nov 23) LOW_SHOT=1: straight to the low camera beside the wheels
			# (pictures 0.5, 1.7 and 3.0 s into it), then end.
			if OS.get_environment("LOW_SHOT") != "":
				if absf(t - 2.0) < 0.5 / FPS:
					rep.set("_cycle", 3)
					rep.call("_next_shot")
				for at in [2.5, 3.7, 5.0]:
					if absf(t - at) < 0.5 / FPS:
						_shot("replay_%s" % str(rep.get("_shot")))
				if t > 5.2:
					print("LOW_SHOT done: %s" % [rep.get("shots_used")])
					quit()
			for at in [1.0, 4.5, 9.0, 14.0, 20.0, 26.0, 33.0, 40.0]:
				if absf(t - at) < 0.5 / FPS:
					_shot("replay_%s" % str(rep.get("_shot")))
			if not bool(rep.get("playing")):
				print("replay over at %.1f s; shots: %s" % [t, rep.get("shots_used")])
				print("wheel turned %.1f radians during the replay" % wheel_turns)
				if wheel_turns < 20.0: fails.append("wheels didn't turn")
				if (rep.get("shots_used") as Array).size() < 4: fails.append("few camera shots")
				phase = "after"
				rep_f = f
		"after":
			if f - rep_f == int(FPS * 1.5):
				print("1.5 s after the replay: camera %s; cars: %s" % [cam.get_parent().name if cam else "none", _cars_quiet()])
				if not cam or cam.get_parent().name != "OverviewCamera": fails.append("not back on the overview")
				if _cars_quiet() != "": fails.append("cars back after the replay: " + _cars_quiet())
				_shot("after")
				print("REPLAY_CLEAN_TEST %s" % ("PASS" if fails.is_empty() else "FAIL: " + "; ".join(fails)))
				return true
	if f > FPS * 300:
		print("REPLAY_CLEAN_TEST FAIL: timeout in phase ", phase)
		return true
	return false
