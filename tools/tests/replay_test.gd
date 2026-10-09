extends SceneTree
## The race replay: a 1-lap race on autopilot (TRACK, default backyard
## canyon); after the finish, the replay should start, follow the player,
## and (SKIP_AT seconds into it: press A) end and give the results back.
## SHOTS=prefix saves a few frames of the replay (needs a renderer).
var main: Node
var car: RCCar
var rm: Node
var route: Path3D
var f := 0
var fin_f := -1
var rep_f := -1
var shots := 0
var done_f := -1
var FPS := 60.0   # (frames per second of game time: --fixed-fps)

func _initialize() -> void:
	if OS.has_environment("FPS"):
		FPS = float(OS.get_environment("FPS"))
	RaceSetup.mode = "race"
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

var again := 0


func _process(_d: float) -> bool:
	f += 1
	var rep: Node = rm.get("_replay")
	if fin_f < 0:
		if int(rm.get("state")) == 1:
			Input.action_press("accelerate")
			steer()
		# QUICK=<s>: don't wait for the finish, replay the first s seconds.
		if OS.has_environment("QUICK") and int(rm.get("state")) == 1 and float(rm.get("race_time")) > float(OS.get_environment("QUICK")) and not bool(rep.get("playing")):
			rep.call("play", car, main)
		if int(rm.get("state")) == 2 or (rep and bool(rep.get("playing"))):
			fin_f = f
			Input.action_release("accelerate")
			Input.action_release("steer_left"); Input.action_release("steer_right")
			print("finished at %.1f s game time, %d replay frames" % [float(rm.get("race_time")), rep.call("frames")])
	elif rep_f < 0:
		if rep and bool(rep.get("playing")):
			rep_f = f
			print("replay started %.1f s after the finish" % ((f - fin_f) / FPS))
	else:
		var t := (f - rep_f) / float(Engine.get_frames_per_second() if false else FPS)
		if OS.has_environment("SHOTS") and shots < 4 and t > 1.0 + shots * 2.5:
			root.get_texture().get_image().save_png("%s_%d.png" % [OS.get_environment("SHOTS"), shots])
			shots += 1
		var skip := float(OS.get_environment("SKIP_AT")) if OS.has_environment("SKIP_AT") else 14.0
		if absf(t - skip) < 0.01:
			Input.action_press("jump")
		if absf(t - skip - 0.1) < 0.01:
			Input.action_release("jump")
		if done_f < 0 and not bool(rep.get("playing")):
			print("replay ended %.1f s in; camera %s" % [t, root.get_viewport().get_camera_3d().name])
			# AGAIN=1: watch it again from the results (Oct 9 bug: the second
			# one never ended), skip it again, check the results come back.
			if OS.has_environment("AGAIN") and again == 0:
				again = 1
				if OS.has_environment("QUICK"):
					rep.call("play", car, main)
				else:
					rm.call("_start_replay", false)
				rep_f = -1
				return false
			done_f = f
			return true
	if f > 60 * 400:
		print("TIMEOUT fin %d rep %d" % [fin_f, rep_f])
		return true
	return false
