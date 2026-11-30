extends SceneTree
## (Nov 29) A Basher park from straight above with its out-of-bounds line
## (yellow; EDGE_GRACE grown: orange) and a 50 m grid, for checking the line
## against the real fence. Env: LEVEL, OUT, POLY (optional "x,z;x,z;..." drawn cyan).
##   xvfb-run -a godot --path . --resolution 1000x1000 -s res://tools/tests/park_topdown.gd
var main: Node
var f := 0
func _initialize() -> void:
	main = load(OS.get_environment("LEVEL")).instantiate()
	root.add_child(main)
func _line(im: ImmediateMesh, pts: PackedVector2Array, col: Color, y: float) -> void:
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		im.surface_set_color(col)
		im.surface_add_vertex(Vector3(a.x, y, a.y))
		im.surface_set_color(col)
		im.surface_add_vertex(Vector3(b.x, y, b.y))
func _process(_d: float) -> bool:
	f += 1
	if f == 5:
		var sm := root.find_children("*", "", true, false).filter(func(n): return n.get("bounds_polygon") != null)
		var poly: PackedVector2Array = sm[0].get("bounds_polygon") if sm.size() else PackedVector2Array()
		var mn := Vector2(INF, INF)
		var mx := Vector2(-INF, -INF)
		for p in poly:
			mn = mn.min(p); mx = mx.max(p)
		var c := (mn + mx) * 0.5
		var span := maxf(mx.x - mn.x, mx.y - mn.y) * 1.15
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = span
		cam.far = 2000.0
		root.add_child(cam)
		cam.global_position = Vector3(c.x, 600, c.y)
		cam.look_at(Vector3(c.x, 0, c.y), Vector3.FORWARD)
		cam.current = true
		var im := ImmediateMesh.new()
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.vertex_color_use_as_albedo = true
		mat.no_depth_test = true
		im.surface_begin(Mesh.PRIMITIVE_LINES, mat)
		var g0 := Vector2(floor((c.x - span) / 50.0) * 50.0, floor((c.y - span) / 50.0) * 50.0)
		for i in int(span * 2 / 50.0) + 2:
			var gx := g0.x + i * 50.0
			var gz := g0.y + i * 50.0
			im.surface_set_color(Color(1, 1, 1, 0.3)); im.surface_add_vertex(Vector3(gx, 300, c.y - span)); im.surface_set_color(Color(1, 1, 1, 0.3)); im.surface_add_vertex(Vector3(gx, 300, c.y + span))
			im.surface_set_color(Color(1, 1, 1, 0.3)); im.surface_add_vertex(Vector3(c.x - span, 300, gz)); im.surface_set_color(Color(1, 1, 1, 0.3)); im.surface_add_vertex(Vector3(c.x + span, 300, gz))
		_line(im, poly, Color(1, 0.9, 0.1), 300)
		if OS.has_environment("POLY"):
			var pp := PackedVector2Array()
			for pr in OS.get_environment("POLY").split(";"):
				var xy := pr.split_floats(",")
				pp.append(Vector2(xy[0], xy[1]))
			_line(im, pp, Color(0.2, 1, 1), 301)
		im.surface_end()
		var mi := MeshInstance3D.new()
		mi.mesh = im
		root.add_child(mi)
		for gi in int(span * 2 / 50.0) + 2:
			for gj in int(span * 2 / 50.0) + 2:
				if (gi + gj) % 2 == 0 and gi % 2 == 0:
					var lb := Label3D.new()
					lb.text = "%d,%d" % [g0.x + gi * 50.0, g0.y + gj * 50.0]
					lb.pixel_size = span / 1000.0 * 0.9
					lb.font_size = 18
					lb.no_depth_test = true
					lb.modulate = Color(1, 1, 1, 0.8)
					lb.rotation_degrees.x = -90
					lb.position = Vector3(g0.x + gi * 50.0 + 6, 302, g0.y + gj * 50.0 + 4)
					root.add_child(lb)
	if f == 12:
		root.get_viewport().get_texture().get_image().save_jpg(OS.get_environment("OUT"), 0.9)
		quit()
		return true
	return false
