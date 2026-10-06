extends SceneTree
## A straight-down shot of a track: env TRACK, AT "x,z", H (height), SIZE
## (ortho size). Saves views/top_<track>.png.
const OUT := "/tmp/claude-0/-home-claude-pocket-racing/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/views/"
var f := 0
var main: Node
func _initialize() -> void:
	RaceSetup.mode = "time_trial"
	main = load("res://scenes/tracks/%s.tscn" % OS.get_environment("TRACK")).instantiate()
	root.add_child(main)
func _process(_d: float) -> bool:
	f += 1
	if f == 3:
		var at := OS.get_environment("AT").split(",")
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = float(OS.get_environment("SIZE")) if OS.get_environment("SIZE") != "" else 60.0
		main.add_child(cam)
		cam.global_transform = Transform3D(Basis.looking_at(Vector3.DOWN, Vector3.FORWARD), Vector3(float(at[0]), float(OS.get_environment("H")) if OS.get_environment("H") != "" else 60.0, float(at[1])))
		cam.far = 400.0
		cam.make_current()
		for n in main.find_children("*", "CanvasLayer", true, false):
			(n as CanvasLayer).visible = false
	if f == 12:
		root.get_viewport().get_texture().get_image().save_png(OUT + "top_%s.png" % OS.get_environment("TRACK"))
		quit()
	return false
