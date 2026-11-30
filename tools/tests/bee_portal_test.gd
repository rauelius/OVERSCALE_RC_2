extends SceneTree
## (Nov 29, Rauel Q5-Q8) The bee ends ~3 m before Wadsworth Museum's door and
## the car goes through it into the void as itself (no drone, not lost).
## Run: godot --headless --fixed-fps 60 --path . -s res://tools/tests/bee_portal_test.gd -- --no-dev
var main: Node
var rm: Node
var car: RCCar
var t := 0.0
var phase := 0
var ended_at := Vector3.INF
var fails := 0
var door: Node3D
func _initialize() -> void:
	OS.set_environment("INTRO", "0")
	OS.set_environment("NO_REPLAY", "1")
	RaceSetup.mode = "race"
	main = load("res://scenes/tracks/wadsworth_museum.tscn").instantiate()
	root.add_child(main)
	rm = main.get_node("RaceManager")
func check(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	if not ok: fails += 1
func _physics_process(delta: float) -> bool:
	t += delta
	if car == null:
		car = rm.get("car")
		return false
	if t < 6.0:
		return false
	if phase == 0:
		door = main.find_child("DoorPortal", true, false)
		var route: Path3D = rm.get("main_route")
		var off := route.curve.get_closest_offset(route.to_local(door.global_position))
		var at := route.to_global(route.curve.sample_baked(off - 70.0))
		var nx := route.to_global(route.curve.sample_baked(off - 68.0))
		var f := (nx - at); f.y = 0; f = f.normalized()
		car.global_transform = Transform3D(Basis.looking_at(f, Vector3.UP), at + Vector3.UP * 0.5)
		car.velocity = f * 20.0
		car.speed = 20.0
		car.reset_physics_interpolation()
		check(BeeRide.start(car), "the bee starts 70 m before the door")
		phase = 1
		return false
	if phase == 1:
		if car.bee == null:
			ended_at = car.global_position
			var lp: Vector3 = door.global_transform.affine_inverse() * ended_at
			print("bee ended ", snappedf(t - 6.0, 0.01), " s in, ", snappedf(absf(lp.z), 0.1), " m from the door plane, y ", snappedf(ended_at.y, 0.1))
			check(t - 6.0 < BeeRide.TIME - 0.1, "it ended early (at the door, not the 6 s)")
			check(absf(lp.z) < 6.0, "it ended a few metres before the door")
			phase = 2
			t = 6.0
		elif t > 14.0:
			check(false, "the bee ended")
			quit(1)
			return true
		return false
	if phase == 2 and t > 7.5:
		print("car now at ", car.global_position.snapped(Vector3.ONE * 0.1))
		check(car.global_position.y < -1400.0, "the car went through into the void")
		check(not (preload("res://scripts/rescue_drone.gd") as GDScript).call("busy", car), "no rescue drone")
		print("RESULT ", "PASS" if fails == 0 else "FAIL")
		quit(fails)
		return true
	return false
