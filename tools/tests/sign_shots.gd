extends SceneTree
## (Nov 28) A still of every painted sign in a level, from in front of it
## (far enough to see what it's on and around it): OUT_DIR/<n>_<id>.jpg, and
## OUT_DIR/index.txt (n, path, id, w x h). LEVEL (res path); MIN_DIST and
## DIST_K (m, x width; default 10 and 1.6) for closer shots.
##   xvfb-run -a godot --path . --resolution 640x360 --rendering-driver opengl3 -s res://tools/tests/sign_shots.gd
var main: Node
var signs: Array = []
var i := 0
var f := 0
var warm := 0
var cam: Camera3D
var out := ""
var index := []

func _initialize() -> void:
	out = OS.get_environment("OUT_DIR")
	DirAccess.make_dir_recursive_absolute(out)
	main = load(OS.get_environment("LEVEL")).instantiate()
	root.add_child(main)
	signs = main.find_children("*", "SignArt", true, false)
	cam = Camera3D.new()
	cam.far = 3000.0
	cam.fov = 60.0
	main.add_child(cam)

func _process(_d: float) -> bool:
	warm += 1
	if warm < 30:
		return false
	if i >= signs.size():
		var fa := FileAccess.open(out + "index.txt", FileAccess.WRITE)
		fa.store_string("\n".join(index))
		fa.close()
		quit()
		return false
	var s: SignArt = signs[i]
	if not s.is_inside_tree() or not s.visible:
		i += 1
		return false
	var c := s.global_transform * Vector3(s.center.x, s.center.y, 0.0)
	var n := s.global_basis.z.normalized()
	var w := s.width * s.global_basis.get_scale().x
	var dist := clampf(w * float(OS.get_environment("DIST_K")) if OS.has_environment("DIST_K") else w * 1.6, float(OS.get_environment("MIN_DIST")) if OS.has_environment("MIN_DIST") else 10.0, 120.0)
	var p := c + n * dist + Vector3(0, dist * 0.18, 0)
	if absf(n.y) > 0.9:
		p = c + Vector3(0, dist, 0.01)
	cam.global_transform = Transform3D(Basis.looking_at(c - p, Vector3.UP), p)
	cam.current = true
	f += 1
	if f == 6:
		var name := "%03d_%s" % [i, s.sign_id]
		root.get_texture().get_image().save_jpg(out + name + ".jpg", 0.8)
		index.append("%d\t%s\t%s\t%.1f" % [i, str(main.get_path_to(s)), s.sign_id, w])
		i += 1
		f = 0
	return false
