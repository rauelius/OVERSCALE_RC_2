extends SceneTree
## Stadium screenshots: from above, and from a few spots along the road.
const OUT := "/tmp/claude-0/-home-claude-pocket-racing/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/stadium_shots/"
var main: Node
var cam: Camera3D
var route: Path3D
var f := 0
var spots := []
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	RaceSetup.mode = "time_trial"
	main = load("res://scenes/tracks/dirt_stadium.tscn").instantiate()
	root.add_child(main)
	route = main.get_node("Roads/MainRoad")
	var a := OS.get_cmdline_user_args()
	for s in a:
		spots.append(float(s))
func save(n: String) -> void:
	root.get_viewport().get_texture().get_image().save_png(OUT + n + ".png")
func view_at(d: float, back := 14.0, h := 6.0) -> void:
	var c := route.curve
	var L := c.get_baked_length()
	var p := route.to_global(c.sample_baked(fposmod(d, L)))
	var q := route.to_global(c.sample_baked(fposmod(d + 25.0, L)))
	var fwd := (q - p).normalized()
	cam.look_at_from_position(p - fwd * back + Vector3.UP * h, q + Vector3.UP * 1.0)
func _process(_d: float) -> bool:
	f += 1
	if f == 3:
		main.get_node("ChaseCamera").set_process(false)
		main.get_node("ChaseCamera").set_physics_process(false)
		cam = Camera3D.new(); cam.fov = 60; cam.far = 3000; main.add_child(cam); cam.make_current()
		cam.look_at_from_position(Vector3(0, 380, 60), Vector3(0, 0, 0))
	if f == 8: save("overview")
	for i in spots.size():
		if f == 10 + i * 3: view_at(spots[i])
		if f == 12 + i * 3: save("at_%04d" % int(spots[i]))
	if f == 14 + spots.size() * 3: return true
	return false
