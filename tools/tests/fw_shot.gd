extends SceneTree
## Fireworks check: Elm City at night (SKY_LAP=3), FIREWORKS=1, a fixed
## camera (CAM="x,y,z>tx,ty,tz"), shots at 3, 4, 5, 6 s.
const DIR := "/tmp/claude-0/-home-claude-pocket-racing/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/views/"
var main: Node
var f := 0
var cam: Camera3D
func _initialize() -> void:
	RaceSetup.mode = "time_trial"
	main = load("res://scenes/tracks/elm_city_spiral.tscn").instantiate()
	root.add_child(main)
	cam = Camera3D.new()
	cam.far = 3000.0
	main.add_child(cam)
	var parts := OS.get_environment("CAM").split(">")
	var p := parts[0].split(",")
	var t := parts[1].split(",")
	cam.look_at_from_position(Vector3(float(p[0]), float(p[1]), float(p[2])), Vector3(float(t[0]), float(t[1]), float(t[2])))
func _process(_d: float) -> bool:
	f += 1
	cam.make_current()
	for n in main.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	if OS.has_environment("TEST_BURST") and f == 150:
		var fw := main.get_node("Fireworks")
		fw.call("_burst", cam.global_position - cam.global_basis.z * 60.0, Color(1.0, 0.3, 0.3))
	for s in [160, 180, 240, 300, 360]:
		if f == s:
			root.get_texture().get_image().save_png(DIR + "fwt_%d.png" % s)
	return f > 362
