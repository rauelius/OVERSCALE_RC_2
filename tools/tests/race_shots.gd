extends SceneTree
## Screenshots of a race: the starting grid, racing in traffic, and the
## results panel.
const OUT := "/tmp/claude-0/-home-claude/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/race_shots/"
var main: Node
var car: RCCar
var rm: Node
var route: Path3D
var f := 0
var cam: Camera3D
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	RaceSetup.mode = "race"
	main = load("res://scenes/tracks/backyard_canyon.tscn").instantiate()
	root.add_child(main)
	car = main.get_node("Car")
	rm = main.get_node("RaceManager")
	route = main.get_node("Roads/MainRoad")
func save(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(OUT + n + ".png")
func _physics_process(_d: float) -> bool:
	f += 1
	if f > 180:
		Input.action_press("accelerate")
		var c := route.curve
		var off := c.get_closest_offset(route.to_local(car.global_position))
		var target := route.to_global(c.sample_baked(fposmod(off + 18.0, c.get_baked_length())))
		var ang := (-car.global_basis.z).signed_angle_to((target - car.global_position) * Vector3(1, 0, 1), Vector3.UP)
		Input.action_release("steer_left"); Input.action_release("steer_right")
		var s := clampf(ang * 2.5, -1, 1)
		if s > 0.05: Input.action_press("steer_left", s)
		elif s < -0.05: Input.action_press("steer_right", -s)
	if f == 60:
		cam = Camera3D.new()
		main.add_child(cam)
		var start: Transform3D = main.get_node("Race/Checkpoints/Checkpoint0").global_transform
		cam.look_at_from_position(start.origin + start.basis.z * -8.0 + Vector3(9, 6, 0), start.origin + start.basis.z * 18.0)
		cam.make_current()
	if f == 64: save("01_grid")
	if f == 66: main.get_node("ChaseCamera").make_current()
	if f == 250: save("02_go")
	if f == 420: save("03_racing")
	if f == 520: save("04_racing")
	if f == 522:
		rm.get("hud").show_race_finish(rm.call("_standings_lines"), rm.place, true)
	if f == 526:
		save("05_results_panel")
		return true
	return false
