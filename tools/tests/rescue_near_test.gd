extends SceneTree
## The rescue drone puts you back near where you went off (Oct 23, Rauel:
## "Sometimes the retrieval drone brings the player way too far back").
## Powder Ridge's first two checkpoints are 550 m apart: drive 7 s on
## autopilot, get put off the road right beside where you are, and the drone
## should set you down on the road a little behind that (RaceManager
## RESCUE_BACK), not back at the checkpoint. TRACK (default powder_ridge).
const RescueDrone := preload("res://scripts/rescue_drone.gd")
var main: Node
var car: RCCar
var rm: Node
var route: Path3D
var f := 0
var step := "race"
var t0 := 0
var went_off := 0.0
var reached := 0.0
var fails: Array[String] = []

func _initialize() -> void:
	RaceSetup.mode = "race"
	OS.set_environment("INTRO", "0")
	main = load("res://scenes/tracks/%s.tscn" % (OS.get_environment("TRACK") if OS.get_environment("TRACK") != "" else "dudleytown")).instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	rm = main.get_node("RaceManager")
	route = main.get_node("Roads/MainRoad")

func _steer() -> void:
	var c := route.curve
	var off := c.get_closest_offset(route.to_local(car.global_position))
	var target := route.to_global(c.sample_baked(fposmod(off + maxf(16.0, car.velocity.length() * 0.45), c.get_baked_length())))
	var to := target - car.global_position
	var up := car.global_basis.y
	to -= up * to.dot(up)
	var s := clampf((-car.global_basis.z).signed_angle_to(to.normalized(), up) * 2.5, -1.0, 1.0)
	Input.action_press("accelerate")
	Input.action_release("steer_left"); Input.action_release("steer_right")
	if s > 0.05: Input.action_press("steer_left", s)
	elif s < -0.05: Input.action_press("steer_right", -s)

func _release() -> void:
	for a in ["accelerate", "steer_left", "steer_right"]:
		Input.action_release(a)

func _physics_process(_d: float) -> bool:
	f += 1
	match step:
		"race":
			if int(rm.get("state")) == 1:
				_steer()
				if float(rm.get("race_time")) > float(OS.get_environment("DRIVE") if OS.get_environment("DRIVE") != "" else "30"):
					_release()
					# Off to the side, onto open ground beside where you are.
					var off: float = rm.call("_offset_of", car.global_position)
					reached = off
					var space := car.get_world_3d().direct_space_state
					for k in 40:
						var d := fposmod(off - k * 8.0, route.curve.get_baked_length())
						var p := route.to_global(route.curve.sample_baked(d))
						var q := route.to_global(route.curve.sample_baked(d + 2.0))
						var side := (q - p).cross(Vector3.UP).normalized()
						var half := float(route.call("width_at", d)) * 0.5
						for sgn in [1.0, -1.0]:
							var at: Vector3 = p + side * sgn * (half + 14.0)
							var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 6.0, at + Vector3.DOWN * 8.0))
							if hit.is_empty() or (hit.normal as Vector3).y < 0.9 or not rm.call("_far_from_roads", (hit.position as Vector3) + Vector3.UP * 0.4):
								continue
							went_off = d
							car.global_transform = Transform3D(Basis.looking_at(side * sgn, Vector3.UP), (hit.position as Vector3) + Vector3.UP * 0.4)
							car.velocity = side * sgn * 12.0
							car.speed = 12.0
							car.reset_physics_interpolation()
							print("went off at %.0f m along (the checkpoint you'd go back to before: %.0f m)" % [d, rm.call("_offset_of", car.respawn_point().origin)])
							step = "rescue"
							t0 = f
							return false
					fails.append("no open ground beside the road")
					step = "done"
		"rescue":
			if f - t0 == 90:
				var h: Dictionary = rm.get("humans")[0]
				print("  (prog_best %.0f, respawn point at %.0f)" % [float(h.get("prog_best", -1.0)), rm.call("_offset_of", car.respawn_point().origin)])
			if f - t0 > 60 * 8 and not RescueDrone.busy(car):
				var back: float = rm.call("_offset_of", car.global_position)
				var behind := went_off - back
				print("put back at %.0f m along: %.0f m behind where you went off" % [back, behind])
				if behind > 70.0:
					fails.append("put back %.0f m behind" % behind)
				if rm.call("_far_from_roads", car.global_position):
					fails.append("not on the road")
				step = "done"
		"done":
			print("RESCUE_NEAR_TEST %s" % ("PASS" if fails.is_empty() else "FAIL: " + "; ".join(fails)))
			return true
	return f > 60 * 120
