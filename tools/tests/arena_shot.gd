extends SceneTree
## Screenshots of an arena scene (Basher Park, Battlesville): fixed cameras
## from CAMS ("x,y,z>tx,ty,tz;..."), after the mode manager has put the car
## in. Env SCENE (res path), OUT (prefix). HUD hidden unless HUD=1.
const DIR := "/tmp/claude-0/-home-claude-pocket-racing/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/views/"
var main: Node
var f := 0
var cams: Array = []
var i := 0
var cam: Camera3D
func _initialize() -> void:
	main = load(OS.get_environment("SCENE")).instantiate()
	root.add_child(main)
	for c in OS.get_environment("CAMS").split(";", false):
		if c == "game":
			cams.append([])   # (the mode's own camera)
			continue
		var parts := c.split(">")
		var p := parts[0].split(",")
		var t := parts[1].split(",")
		cams.append([Vector3(float(p[0]), float(p[1]), float(p[2])), Vector3(float(t[0]), float(t[1]), float(t[2]))])
func _process(_d: float) -> bool:
	f += 1
	if not OS.has_environment("HUD"):
		for n in main.find_children("*", "CanvasLayer", true, false):
			(n as CanvasLayer).visible = false
	if f < 40:
		return false
	if i >= cams.size():
		return true
	if cam == null:
		cam = Camera3D.new()
		cam.far = 3000.0
		main.add_child(cam)
	if (cams[i] as Array).is_empty():
		var own := main.find_children("*", "Camera3D", true, false)
		for c in own:
			if c != cam:
				(c as Camera3D).make_current()
				break
	else:
		cam.current = true
		cam.look_at_from_position(cams[i][0], cams[i][1], Vector3.UP)
	if f % 12 == 0:
		root.get_texture().get_image().save_png(DIR + "%s_%d.png" % [OS.get_environment("OUT"), i])
		i += 1
	return false
