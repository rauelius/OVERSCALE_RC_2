extends SceneTree
## Hubbard Park screenshots: a few wide views plus spots along the road.
## Args: distances along the main road.
const OUT := "/tmp/claude-0/-home-claude-pocket-racing/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/park_shots/"
var main: Node
var cam: Camera3D
var route: Path3D
var f := 0
var spots := []
var wide := [
	["overview", Vector3(420, 420, 420), Vector3(-20, 20, -120)],
	["park", Vector3(60, 60, 470), Vector3(-90, 0, 330)],
	["mountain", Vector3(160, 150, -120), Vector3(-80, 60, -300)],
	["tower", Vector3(10, 125, -360), Vector3(-75, 100, -440)],
	["island", Vector3(330, 90, -60), Vector3(250, 0, -170)],
	["volcano", Vector3(-110, 125, -380), Vector3(-165, 60, -470)],
	["inside", Vector3(-75, 128, -436), Vector3(-75, 92, -438)],
	["festival", Vector3(-120, 25, 250), Vector3(-185, 2, 215)],
]
func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	RaceSetup.mode = "time_trial"
	main = load("res://scenes/tracks/hubbard_park.tscn").instantiate()
	root.add_child(main)
	route = main.get_node("Roads/MainRoad")
	for s in OS.get_cmdline_user_args():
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
		cam = Camera3D.new(); cam.fov = 60; cam.far = 4000; main.add_child(cam); cam.make_current()
	var k := f - 5
	var n := wide.size() + spots.size()
	if k >= 0 and k < n * 4:
		var i := k / 4
		if k % 4 == 0:
			if i < wide.size():
				cam.look_at_from_position(wide[i][1], wide[i][2])
			else:
				view_at(spots[i - wide.size()])
		elif k % 4 == 3:
			save(wide[i][0] if i < wide.size() else "at_%04d" % int(spots[i - wide.size()]))
	return k >= n * 4
