extends SceneTree
## Screenshots: the snake-hole field (tail striking), the giant snake
## rising beside the start straight, and leaping over the track.
const OUT := "/tmp/claude-0/-home-claude-pocket-racing/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/snake_shots/"
var main: Node
var car: RCCar
var rm: Node
var cam: Camera3D
var f := 0
var holes: Array = []
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	RaceSetup.mode = "time_trial"
	main = load("res://scenes/tracks/backyard_canyon.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	rm = main.get_node("RaceManager")
func save(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(OUT + n + ".png")
func road(d: float) -> Array:
	return rm.call("_road_at", d)
func _physics_process(_d: float) -> bool:
	f += 1
	if f == 5:
		holes = main.find_children("*", "", true, false).filter(func(n): return n is SnakeHole)
		cam = Camera3D.new(); cam.fov = 60; main.add_child(cam); cam.make_current()
		# make every hole strike soon, staggered
		for i in holes.size():
			holes[i].set("_wait", 0.3 + i * 0.25)
			holes[i].set("_t", 0.0)
	if f == 6:
		var h: Node3D = holes[4]
		var back: Vector3 = h.global_basis.z
		cam.look_at_from_position(h.global_position - h.global_basis.z * -14.0 + Vector3.UP * 5.0, h.global_position + Vector3.UP * 1.0)
		car.warp_to(Transform3D(h.global_basis, h.global_position + h.global_basis.z * 8.0 + Vector3.UP * 0.6))
		car.freeze()
	for i in [60, 75, 90, 105]:
		if f == i: save("hole_%03d" % i)
	if f == 120:
		# from above
		var h: Node3D = holes[4]
		cam.look_at_from_position(h.global_position + Vector3(0, 40, 1), h.global_position)
		save("holes_above")
	if f == 130:
		rm.call("_giant_snake_rise")
		var info: Array = road(rm.get("_start_offset") + 20.0)
		var p: Vector3 = info[0]
		var ahead: Array = road(rm.get("_start_offset") + 150.0)
		cam.look_at_from_position(p + Vector3.UP * 3.0, (ahead[0] as Vector3) + (ahead[1] as Vector3) * 50.0 + Vector3.UP * 18.0)
	for i in [200, 260, 330, 400, 470]:
		if f == i: save("rise_%03d" % i)
	if f == 560:
		rm.call("_giant_snake_leap")
		var cp: Vector3 = rm.get("_checkpoints")[2].global_position
		var d: float = rm.call("_offset_of", cp)
		var p: Vector3 = road(d + 15.0)[0]
		var target: Vector3 = road(d + 70.0)[0]
		cam.look_at_from_position(p + Vector3.UP * 4.0, target + Vector3.UP * 25.0)
	for i in [600, 640, 680, 720, 760]:
		if f == i: save("leap_%03d" % i)
	if f == 761: return true
	return false
