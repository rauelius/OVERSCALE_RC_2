extends SceneTree
## (Dec 1) How big the car looks on screen (height, after the fisheye) with
## no boost vs during mega-boost, from the race camera, plus stills.
## Target: mega = 57% of normal boost (75% further away), which from a
## standing start (no boost, 70 deg) is about 0.35 of the no-boost size.
## OUT=/path/prefix  xvfb-run -a godot --path . -s res://tools/tests/mega_size_probe.gd
var car: RCCar
var f := 0
var base_h := 0.0
func _initialize() -> void:
	RaceSetup.mode = "race"
	root.add_child(load("res://scenes/tracks/dirt_stadium.tscn").instantiate())

func _bulge_out(uv: Vector2, k: float, aspect: float) -> Vector2:
	# The fisheye maps output p to input p*((1-k)+k*r2); invert by iteration.
	var p_in := uv - Vector2(0.5, 0.5)
	p_in.x *= aspect
	var norm := 0.25 * (aspect * aspect + 1.0)
	var p := p_in
	for i in 30:
		var s := (1.0 - k) + k * p.dot(p) / norm
		p = p_in / s
	p.x /= aspect
	return p + Vector2(0.5, 0.5)

func _height() -> float:
	var cam := root.get_viewport().get_camera_3d()
	var hud := root.find_children("*", "CanvasLayer", true, false).filter(func(n): return n.get("_fish_mat") != null)
	var k := 0.0
	if hud.size():
		var m: ShaderMaterial = hud[0].get("_fish_mat")
		k = 0.42 * float(m.get_shader_parameter("amount")) if (hud[0].get("_fish") as Control).visible else 0.0
	var vs := root.get_viewport().get_visible_rect().size
	var aspect := vs.x / vs.y
	var bb := AABB()
	var first := true
	for mi in car.find_children("*", "MeshInstance3D", true, false):
		if not (mi as MeshInstance3D).is_visible_in_tree() or (mi as MeshInstance3D).mesh == null: continue
		var a: AABB = mi.global_transform * mi.get_aabb()
		if a.size.length() > 6.0: continue
		bb = a if first else bb.merge(a)
		first = false
	var lo := 1e9
	var hi := -1e9
	for i in 8:
		var sp := cam.unproject_position(bb.get_endpoint(i)) / vs
		var o := _bulge_out(sp, k, aspect)
		lo = minf(lo, o.y)
		hi = maxf(hi, o.y)
	print("   fov %.1f  fisheye k %.3f" % [cam.fov, k])
	return hi - lo

func _process(_d: float) -> bool:
	f += 1
	var out := OS.get_environment("OUT")
	if f == 55:
		for c in root.find_children("*", "RCCar", true, false):
			if not (c as RCCar).bot:
				car = c
		car.mega_enabled = false
		car.is_mega = true
		car._mega_fx().start(false)
	if f == 150:
		base_h = _height()
		print("mega (in the race camera): car height %.3f of the screen" % base_h)
		root.get_texture().get_image().save_jpg(out + "_b_mega.jpg", 0.9)
		car.is_mega = false
		car._mega_fx().stop()
	if f == 205:
		var h := _height()
		var nb := h * tan(deg_to_rad(35.0)) * 7.0 / (tan(deg_to_rad(44.0)) * 8.4)
		print("no boost (race camera): car height %.3f; normal boost at speed would be %.3f; mega = %.2f of normal boost (target 0.57: 75%% further away)" % [h, nb, base_h / nb])
		root.get_texture().get_image().save_jpg(out + "_a_noboost.jpg", 0.9)
		quit()
	return false
