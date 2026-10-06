extends SceneTree
## Drop the car onto a rail and see if it grinds: env TRACK, AT "x,y,z",
## DIR "x,y,z", SPEED. Prints is_grinding and position every 10 frames.
var main: Node
var car: RCCar
var f := 0
var t0 := -1
func _v(s: String) -> Vector3:
	var p := s.split(",")
	return Vector3(float(p[0]), float(p[1]), float(p[2]))
func _initialize() -> void:
	RaceSetup.mode = "time_trial"
	main = load("res://scenes/tracks/%s.tscn" % OS.get_environment("TRACK")).instantiate()
	root.add_child(main)
	car = main.get_node("Car")
func _physics_process(_d: float) -> bool:
	f += 1
	if not car.controls_enabled:
		return false
	if t0 < 0:
		t0 = f
		var dir := _v(OS.get_environment("DIR")).normalized()
		car.warp_to(Transform3D(Basis.looking_at(Vector3(dir.x, 0, dir.z).normalized(), Vector3.UP), _v(OS.get_environment("AT"))))
		var sp := float(OS.get_environment("SPEED"))
		car.velocity = dir * sp
		car.speed = sp
	var k := f - t0
	Input.action_press("accelerate")
	if k % 10 == 0:
		print("k=%d grind=%s pos=%s spd=%.1f" % [k, car.is_grinding, car.global_position.snapped(Vector3.ONE * 0.1), car.velocity.length()])
	if k > 150:
		quit()
	return false
