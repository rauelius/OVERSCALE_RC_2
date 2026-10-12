extends SceneTree
## (ba probe) arena_shot with fewer frames: env SCENE, OUT, CAMS
## ("x,y,z>tx,ty,tz;..." or "game"), WARM (frames before the first shot,
## default 10), EACH (frames per camera, default 4), FOV (default 70).
const DIR := "/tmp/claude-0/-home-claude-pocket-racing/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/views/"
var main: Node
var f := 0
var cams: Array = []
var i := 0
var cam: Camera3D
var warm := 10
var each := 4
var t0 := 0
func _initialize() -> void:
	t0 = Time.get_ticks_msec()
	main = load(OS.get_environment("SCENE")).instantiate()
	root.add_child(main)
	warm = int(OS.get_environment("WARM")) if OS.has_environment("WARM") else 10
	each = int(OS.get_environment("EACH")) if OS.has_environment("EACH") else 4
	for c in OS.get_environment("CAMS").split(";", false):
		if c == "game":
			cams.append([])
			continue
		var parts := c.split(">")
		var p := parts[0].split(",")
		var t := parts[1].split(",")
		cams.append([Vector3(float(p[0]), float(p[1]), float(p[2])), Vector3(float(t[0]), float(t[1]), float(t[2]))])
func _process(_d: float) -> bool:
	f += 1
	for n in main.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = OS.has_environment("HUD")
	if f < warm:
		return false
	if i >= cams.size():
		print("done in %.1fs" % ((Time.get_ticks_msec() - t0) / 1000.0))
		return true
	if cam == null:
		cam = Camera3D.new()
		cam.far = 3000.0
		cam.fov = float(OS.get_environment("FOV")) if OS.has_environment("FOV") else 70.0
		main.add_child(cam)
	if (cams[i] as Array).is_empty():
		for c in main.find_children("*", "Camera3D", true, false):
			if c != cam:
				(c as Camera3D).make_current()
				break
	else:
		cam.current = true
		cam.look_at_from_position(cams[i][0], cams[i][1], Vector3.UP)
	if (f - warm) % each == each - 1:
		root.get_texture().get_image().save_png(DIR + "%s_%d.png" % [OS.get_environment("OUT"), i])
		print("shot %d at %.1fs" % [i, (Time.get_ticks_msec() - t0) / 1000.0])
		i += 1
	return false
