extends SceneTree
## Screenshots of the car model: showroom angles in the arena, plus racing on the track.
const OUT := "/tmp/claude-0/-home-claude/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/car_shots/"
var main: Node
var car: RCCar
var cam: Camera3D
var f := 0
var phase := 0
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	main = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")
func save(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(OUT + n + ".png")
func orbit(angle_deg: float, dist: float, h: float) -> void:
	var c := car.global_position + Vector3(0, 0.4, 0)
	var a := deg_to_rad(angle_deg)
	cam.global_position = c + Vector3(sin(a) * dist, h, cos(a) * dist)
	cam.look_at(c)
func _process(_d: float) -> bool:
	f += 1
	if f == 3:
		car.warp_to(Transform3D(Basis(Vector3.UP, deg_to_rad(30)), Vector3(-100, 0.5, 70)))
		main.get_node("HUD").visible = false
		cam = Camera3D.new()
		cam.fov = 40
		root.add_child(cam)
		cam.make_current()
	if f == 12: orbit(-145, 5.0, 1.6)
	if f == 16: save("01_front_three_quarter")
	if f == 17: orbit(150, 5.0, 1.4)
	if f == 21: save("02_rear_three_quarter")
	if f == 22: orbit(90, 4.6, 0.3)
	if f == 26: save("03_side")
	if f == 27:
		Input.action_press("steer_left")
		Input.action_press("accelerate")
	if f == 70:
		Input.action_release("accelerate")
		car.freeze()
		orbit(-20, 3.4, 1.2)
	if f == 74: save("04_front_wheels_steered")
	if f == 75:
		car.paint_color = Color(0.1, 0.45, 1.0)
		orbit(-145, 5.0, 1.6)
	if f == 79: save("05_paint_color_changed")
	if f == 80:
		car.paint_color = Color(0.95, 0.36, 0.07)
		orbit(180, 6.5, 2.2)
	if f == 84: save("06_chase_view")
	if f == 86: return true
	return false
