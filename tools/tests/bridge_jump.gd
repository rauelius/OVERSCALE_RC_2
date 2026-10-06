extends SceneTree
## Mystic drawbridge: ramp the raised leaf at full boost; where do you land?
var main: Node
var car: RCCar
var route: Path3D
var leaf: Node
var f := 0
var air := false
func _initialize() -> void:
	RaceSetup.mode = "time_trial"
	main = load("res://scenes/tracks/mystic_aquarium.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	route = main.get_node("Roads/MainRoad")
	leaf = main.find_child("Leaf", true, false)
	car.respawned.connect(func(): print("RESPAWNED at f=%d" % f))
func _physics_process(_d: float) -> bool:
	f += 1
	if not car.controls_enabled:
		return false
	var c := route.curve
	if f < 400 and not car.has_meta("w"):
		car.set_meta("w", true)
		var d0 := float(OS.get_environment("D0")) if OS.get_environment("D0") != "" else 1095.0
		var p := route.to_global(c.sample_baked(d0))
		var q := route.to_global(c.sample_baked(d0 + 2.0))
		car.warp_to(Transform3D(Basis.looking_at((q - p).normalized(), Vector3.UP), p + Vector3.UP * 0.6))
		car.speed = 48.0
		car.velocity = (q - p).normalized() * 48.0
		# leaf: arriving in ~1 s; be at the top of the rise then
		leaf.set("_t", leaf.down_time + leaf.warn + leaf.rise - 0.8 + float(OS.get_environment("LT") if OS.get_environment("LT") != "" else "0"))
	Input.action_press("accelerate")
	Input.action_press("boost")
	car.boost = 100.0
	var off := c.get_closest_offset(route.to_local(car.global_position))
	var tgt := route.to_global(c.sample_baked(off + 20.0))
	var to := tgt - car.global_position
	var ang := (-car.global_basis.z).signed_angle_to(to * Vector3(1, 0, 1), Vector3.UP)
	Input.action_release("steer_left"); Input.action_release("steer_right")
	if ang > 0.05: Input.action_press("steer_left", clampf(ang * 2.0, 0, 1))
	elif ang < -0.05: Input.action_press("steer_right", clampf(-ang * 2.0, 0, 1))
	if not car.is_on_floor() and not air:
		air = true
		print("takeoff at %s spd %.0f leaf %.1f deg" % [car.global_position.round(), car.velocity.length(), leaf.angle_at(leaf._t)])
	if car.is_on_floor() and air:
		air = false
		print("landed at %s off %.0f (road dist %.1f)" % [car.global_position.round(), off, route.to_global(c.sample_baked(off)).distance_to(car.global_position)])
	if f > 900:
		quit()
	return false
