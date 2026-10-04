extends SceneTree
## Screenshots of the boost flame: straight boost from behind, boost while
## drifting (the body slides sideways; the flame must stay on the exhaust),
## and a few frames in a row to see the tip flutter.
const OUT := "/tmp/claude-0/-home-claude-pocket-racing/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/flame_shots/"
var main: Node
var car: RCCar
var cam: Camera3D
var f := 0
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	main = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")
func save(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(OUT + n + ".png")
func cam_at(back: float, side: float, h: float) -> void:
	# The camera rides on the car, so it's framed the same every shot.
	if cam.get_parent() != car:
		cam.reparent(car, false)
	cam.position = Vector3(side, h, back)
	cam.look_at(car.to_global(Vector3(0, 0.3, 1.0)), car.global_basis.y)
func _physics_process(_d: float) -> bool:
	f += 1
	if f == 3:
		car.warp_to(Transform3D(Basis.IDENTITY, Vector3(-100, 0.5, 120)))
		cam = Camera3D.new(); cam.fov = 45; car.add_child(cam); cam.make_current()
	Input.action_press("accelerate")
	if f == 40:
		car.boost = 100.0
		Input.action_press("boost")
	for i in 4:
		if f == 60 + i * 2:
			cam_at(4.0, 0.0, 1.1); save("0%d_boost_behind" % (i + 1))
	if f == 70:
		Input.action_press("steer_left"); Input.action_press("drift")
	if f == 100: cam_at(4.0, 2.5, 1.2); save("05_boost_drifting")
	if f == 104: cam_at(3.5, -3.0, 1.0); save("06_boost_drifting_side")
	if f == 106: return true
	return false
