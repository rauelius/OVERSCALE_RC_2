extends SceneTree
## (Nov 28) Stills of a level from given cameras: LEVEL (res path), SHOTS =
## "name:px,py,pz:tx,ty,tz;..." -> OUT_DIR/<name>.jpg. HIDE="path;..." hides nodes.
var main: Node
var shots: Array = []
var i := 0
var f := 0
var cam: Camera3D

func _initialize() -> void:
	main = load(OS.get_environment("LEVEL")).instantiate()
	root.add_child(main)
	for h in OS.get_environment("HIDE").split(";", false):
		var hn := main.get_node_or_null(h)
		if hn:
			hn.visible = false
	cam = Camera3D.new()
	cam.fov = 60
	cam.far = 800
	root.add_child(cam)
	for s in OS.get_environment("SHOTS").split(";"):
		var p := s.split(":")
		var a := p[1].split_floats(","); var b := p[2].split_floats(",")
		shots.append([p[0], Vector3(a[0], a[1], a[2]), Vector3(b[0], b[1], b[2])])

func _process(_d: float) -> bool:
	f += 1
	if f < 20:
		return false
	if i >= shots.size():
		quit(); return false
	var s = shots[i]
	cam.global_transform = Transform3D(Basis.looking_at(s[2] - s[1], Vector3.UP), s[1])
	cam.current = true
	if f % 6 == 0:
		root.get_texture().get_image().save_jpg(OS.get_environment("OUT_DIR") + s[0] + ".jpg", 0.85)
		i += 1
	return false
