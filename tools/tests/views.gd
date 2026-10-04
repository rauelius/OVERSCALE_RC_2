extends SceneTree
## Screenshots of any track, HUD hidden. Env TRACK. Args, one per shot:
##   <distance>                    chase view along the main road
##   <distance>@<back>,<up>        chase view with a custom offset
##   name=px,py,pz>lx,ly,lz        free camera
## Saves to the scratchpad views/<track>_<name>.png and a contact sheet.
const OUT := "/tmp/claude-0/-home-claude-pocket-racing/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/views/"
var main: Node
var cam: Camera3D
var route: Path3D
var f := 0
var shots: Array = []
var track := ""
var saved: Array = []

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	RaceSetup.mode = "time_trial"
	track = OS.get_environment("TRACK")
	main = load("res://scenes/tracks/%s.tscn" % track).instantiate()
	root.add_child(main)
	route = main.get_node("Roads/MainRoad")
	shots = Array(OS.get_cmdline_user_args())

func _hide_ui(n: Node) -> void:
	for c in n.get_children():
		if c is CanvasLayer:
			(c as CanvasLayer).visible = false
		_hide_ui(c)

func _aim(s: String) -> String:
	if "=" in s:
		var nm := s.split("=")[0]
		var parts := s.split("=")[1].split(">")
		var p := parts[0].split(",")
		var l := parts[1].split(",")
		cam.look_at_from_position(Vector3(float(p[0]), float(p[1]), float(p[2])), Vector3(float(l[0]), float(l[1]), float(l[2])))
		return nm
	var back := 14.0
	var up := 6.0
	var ds := s
	if "@" in s:
		ds = s.split("@")[0]
		var o := s.split("@")[1].split(",")
		back = float(o[0])
		up = float(o[1])
	var c := route.curve
	var L := c.get_baked_length()
	var d := float(ds)
	var p0 := route.to_global(c.sample_baked(fposmod(d, L)))
	var q := route.to_global(c.sample_baked(fposmod(d + 25.0, L)))
	var fwd := (q - p0).normalized()
	cam.look_at_from_position(p0 - fwd * back + Vector3.UP * up, q + Vector3.UP * 1.0)
	return "at_%04d" % int(d)

func _process(_d: float) -> bool:
	f += 1
	if f == 3:
		var cc := main.get_node_or_null("ChaseCamera")
		if cc:
			cc.set_process(false)
			cc.set_physics_process(false)
		cam = Camera3D.new(); cam.fov = 60; cam.far = 4000; main.add_child(cam); cam.make_current()
	if f == 4:
		_hide_ui(root)
	var k := f - 6
	if k >= 0 and k < shots.size() * 4:
		var i := k / 4
		if k % 4 == 0:
			cam.set_meta("nm", _aim(shots[i]))
		elif k % 4 == 3:
			var path := OUT + "%s_%s.png" % [track, cam.get_meta("nm")]
			root.get_viewport().get_texture().get_image().save_png(path)
			saved.append(path)
	if k >= shots.size() * 4:
		# Contact sheet, 2 columns.
		var w := 640
		var h := 360
		var sheet := Image.create(w * 2, h * ((saved.size() + 1) / 2), false, Image.FORMAT_RGB8)
		for i in saved.size():
			var img := Image.load_from_file(saved[i])
			img.convert(Image.FORMAT_RGB8)
			img.resize(w, h)
			sheet.blit_rect(img, Rect2i(0, 0, w, h), Vector2i((i % 2) * w, (i / 2) * h))
		sheet.save_png(OUT + "%s_sheet.png" % track)
		return true
	return false
