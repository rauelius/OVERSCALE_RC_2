extends SceneTree
## Renders track-select thumbnails (HUD hidden).
## Args: <track id> <out png> road <distance> <back> <up> [ahead]
##   or: <track id> <out png> at <px> <py> <pz> <lx> <ly> <lz>
var main: Node
var cam: Camera3D
var f := 0
var a: PackedStringArray

func _initialize() -> void:
	a = OS.get_cmdline_user_args()
	RaceSetup.mode = "time_trial"
	main = load("res://scenes/tracks/%s.tscn" % a[0]).instantiate()
	root.add_child(main)

func _hide_ui(n: Node) -> void:
	for c in n.get_children():
		if c is CanvasLayer:
			(c as CanvasLayer).visible = false
		_hide_ui(c)

func _process(_d: float) -> bool:
	f += 1
	if f == 3:
		var cc := main.get_node_or_null("ChaseCamera")
		if cc:
			cc.set_process(false)
			cc.set_physics_process(false)
		cam = Camera3D.new(); cam.fov = 55; cam.far = 4000
		main.add_child(cam); cam.make_current()
		if a[2] == "road":
			var route: Path3D = main.get_node("Roads/MainRoad")
			var c := route.curve
			var L := c.get_baked_length()
			var d := float(a[3])
			var ahead := float(a[6]) if a.size() > 6 else 30.0
			var p := route.to_global(c.sample_baked(fposmod(d, L)))
			var q := route.to_global(c.sample_baked(fposmod(d + ahead, L)))
			var fwd := (q - p).normalized()
			cam.look_at_from_position(p - fwd * float(a[4]) + Vector3.UP * float(a[5]), q)
		else:
			cam.look_at_from_position(Vector3(float(a[3]), float(a[4]), float(a[5])), Vector3(float(a[6]), float(a[7]), float(a[8])))
	if f == 4:
		_hide_ui(root)
	if f == 12:
		var img := root.get_viewport().get_texture().get_image()
		img.resize(480, 270, Image.INTERPOLATE_LANCZOS)
		img.save_png(a[1])
		return true
	return false
