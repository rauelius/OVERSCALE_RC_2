extends SceneTree
## (Nov 28) A close still of level nodes: for each of NODES (paths, comma-
## separated) in TRACK (under scenes/), a camera DIST m off to the node's
## +x side and H m up, looking at it. OUT_DIR/<name>.jpg.
##   xvfb-run -a godot --path . --resolution 960x540 --rendering-driver opengl3 -s res://tools/tests/node_still.gd
var main: Node
var list: Array = []
var i := 0
var f := 0
var cam: Camera3D
var warm := 0

func _initialize() -> void:
	main = load("res://scenes/%s.tscn" % OS.get_environment("TRACK")).instantiate()
	root.add_child(main)
	for np in OS.get_environment("NODES").split(","):
		var n := main.get_node_or_null(np)
		if n:
			list.append(n)
	cam = Camera3D.new()
	cam.far = 2000.0
	main.add_child(cam)

func _process(_d: float) -> bool:
	if i >= list.size():
		quit()
		return false
	warm += 1
	if warm < 360:
		return false   # (past the level's title card)
	f += 1
	var n: Node3D = list[i]
	var dist := float(OS.get_environment("DIST")) if OS.get_environment("DIST") != "" else 10.0
	var h := float(OS.get_environment("H")) if OS.get_environment("H") != "" else 4.0
	var side := n.global_basis.x
	side.y = 0.0
	side = side.normalized() if side.length() > 0.1 else Vector3.RIGHT
	var at := n.global_position
	var cp := at + side * dist + Vector3(0, h, 0) + n.global_basis.z.normalized() * dist * 0.4
	cam.global_transform = Transform3D(Basis.looking_at(at + Vector3(0, 0.8, 0) - cp, Vector3.UP), cp)
	cam.current = true
	if f == 40:
		var img := root.get_texture().get_image()
		img.save_jpg(OS.get_environment("OUT_DIR") + str(n.name) + ".jpg", 0.85)
		i += 1
		f = 0
	return false
