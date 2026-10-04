extends SceneTree
## Screenshots: drift sparks (orange, then blue with a full meter), boost
## flame, and a mid-air flip.
const OUT := "/tmp/claude-0/-home-claude-pocket-racing/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/fx_shots/"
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
func side_cam(back: float, side: float, h: float) -> void:
	var c := car.global_position
	cam.look_at_from_position(c + car.global_basis.z * back + car.global_basis.x * side + Vector3.UP * h, c + Vector3.UP * 0.4)
func _physics_process(_d: float) -> bool:
	f += 1
	if f == 3:
		car.warp_to(Transform3D(Basis.IDENTITY, Vector3(-100, 0.5, 120)))
		main.get_node("HUD").visible = true
		cam = Camera3D.new(); cam.fov = 50; main.add_child(cam); cam.make_current()
	Input.action_press("accelerate")
	if f > 30 and f < 80:
		Input.action_press("steer_left"); Input.action_press("drift")
	if f == 70: side_cam(5.0, 3.5, 1.6)
	if f == 72: save("01_drift_sparks")
	if f == 74: car.boost = 100.0
	if f == 76: side_cam(5.0, 3.5, 1.6)
	if f == 78: save("02_sparks_full_meter")
	if f == 80: Input.action_release("steer_left"); Input.action_release("drift")
	if f > 84 and f < 110:
		car.boost = 100.0; Input.action_press("boost")
	if f == 104: side_cam(5.5, -2.5, 1.2)
	if f == 106: save("03_boost_flame")
	if f == 110:
		Input.action_release("boost")
		car.warp_to(Transform3D(Basis.IDENTITY, Vector3(-100, 25.0, 120)))
		car.velocity = Vector3(0, 0, -30); car.speed = 30.0
	if f > 110 and f < 150: Input.action_press("pitch_down")
	if f == 132: side_cam(6.0, 6.0, 0.5)
	if f == 134: save("04_flip")
	if f == 150: Input.action_release("pitch_down")
	if f == 175: side_cam(6.0, 3.0, 1.5)
	if f == 177:
		save("05_flip_landed")
		return true
	return false
