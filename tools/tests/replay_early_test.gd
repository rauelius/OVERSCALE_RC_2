extends SceneTree
## (Oct 23) "Watch replay" pressed the moment you cross the line, boosting:
## the cars stay on screen all through the replay (the after-race clear-out
## waits for it), and afterwards no car is left in the replay's boost or
## frozen with its driving off. TRACK (default powder_ridge).
var main: Node
var car: RCCar
var rm: Node
var route: Path3D
var f := 0
var phase := "race"
var fails: Array[String] = []
var before := {}
var rep_f := 0

func _initialize() -> void:
	RaceSetup.mode = "race"
	OS.set_environment("INTRO", "0")
	main = load("res://scenes/tracks/%s.tscn" % (OS.get_environment("TRACK") if OS.get_environment("TRACK") != "" else "powder_ridge")).instantiate()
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

func _process(_d: float) -> bool:
	f += 1
	var rep: RaceReplay = rm.get("_replay")
	match phase:
		"race":
			if int(rm.get("state")) == 1:
				Input.action_press("accelerate")
				steer()
				if float(rm.get("race_time")) > 25.0:
					rm.call("_human_finished", rm.get("humans")[0])
			if int(rm.get("state")) == 2:
				Input.action_release("accelerate")
				Input.action_release("steer_left"); Input.action_release("steer_right")
				for r in rm.get("racers"):
					var c: RCCar = r.car
					before[c] = [c.is_physics_processing(), c.is_boosting]
				rm.call("_start_replay", false)
				rm.get("_replay").done.connect(func():
					for r2 in rm.get("racers"):
						var c2: RCCar = r2.car
						if c2.is_boosting and not bool((before.get(c2, [false, false]) as Array)[1]): fails.append("%s left boosting" % c2.name))
				phase = "replay"
				rep_f = f
		"replay":
			if rep.playing:
				var hidden := 0
				for r in rm.get("racers"):
					if not (r.car as RCCar).visible: hidden += 1
				if hidden > 0 and not "cars vanished" in str(fails):
					fails.append("cars vanished %.1f s into the replay" % ((f - rep_f) / 60.0))
				if f - rep_f == 60 * 8:
					rep.call("_finish")   # (skip, as A does)
			else:
				phase = "after"
				rep_f = f
		"after":
			if f - rep_f == 60 * 5:
				for r in rm.get("racers"):
					var c: RCCar = r.car
					var b: Array = before.get(c, [])
					if c != car and bool(b[0]) and not c.is_physics_processing(): fails.append("%s left frozen" % c.name)
					if c.visible: fails.append("%s still showing after the clear-out" % c.name)
				var cam := root.get_viewport().get_camera_3d()
				if not cam or cam.get_parent().name != "OverviewCamera": fails.append("not on the overview after")
				print("REPLAY_EARLY_TEST %s" % ("PASS" if fails.is_empty() else "FAIL: " + "; ".join(fails)))
				return true
	if f > 60 * 200:
		print("REPLAY_EARLY_TEST FAIL: timeout in ", phase)
		return true
	return false
