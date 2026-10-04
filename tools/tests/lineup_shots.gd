extends SceneTree
## Showroom shots of every car in the Garage: front and rear three-quarter.
const OUT := "/tmp/claude-0/-home-claude/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/lineup/"
var main: Node
var car: RCCar
var cam: Camera3D
var f := 0
var idx := 0
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	load_car()
func load_car() -> void:
	if main:
		main.queue_free()
	Garage.selected = idx
	main = load("res://scenes/test_arena.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	f = 0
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
		main.add_child(cam)
		cam.make_current()
	if f == 12: orbit(-145, 4.6, 1.5)
	if f == 16: root.get_viewport().get_texture().get_image().save_png(OUT + "%d_front.png" % idx)
	if f == 17: orbit(150, 4.6, 1.3)
	if f == 21:
		root.get_viewport().get_texture().get_image().save_png(OUT + "%d_rear.png" % idx)
		idx += 1
		if idx >= Garage.CARS.size():
			return true
		load_car()
	return false
