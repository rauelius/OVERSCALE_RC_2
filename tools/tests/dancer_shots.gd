extends SceneTree
## The Tripo drivers dancing (Oct 26): a row of them, all on the same clip,
## shot at a few moments. env OUT (prefix), IDS (comma list), CLIP, SHOTS
## (comma list of frames; default 20,45,70,95).
##   xvfb-run -a godot --path . --rendering-method gl_compatibility -s res://tools/tests/dancer_shots.gd
var f := 0
var ds: Array = []
var shots := [20, 45, 70, 95]
func _initialize() -> void:
	if OS.has_environment("SHOTS"):
		shots = Array(OS.get_environment("SHOTS").split(",")).map(func(s): return int(s))
	var w := Node3D.new()
	root.add_child(w)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.25, 0.27, 0.3)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.6, 0.6, 0.6)
	env.environment = e
	w.add_child(env)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-40, 30, 0)
	w.add_child(l)
	var ids := (OS.get_environment("IDS") if OS.has_environment("IDS") else "amelia,chase,olivia,noah,tabitha,wilson").split(",")
	var x := -(ids.size() - 1) * 0.5 * 0.7
	for id in ids:
		var d := TripoDancer.make(id, 0.85)
		w.add_child(d)
		d.position = Vector3(x, 0, 0)
		if OS.has_environment("CLIP"):
			d._t = 9999.0
			d._play(OS.get_environment("CLIP"), 0.0)
		ds.append(d)
		x += 0.7
	var floor := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(8, 4)
	floor.mesh = pm
	w.add_child(floor)
	var cam := Camera3D.new()
	cam.position = Vector3(0.35, 0.5, 1.9)
	cam.look_at(Vector3(0, 0.45, 0))
	w.add_child(cam)
	cam.make_current()
func _process(_d: float) -> bool:
	f += 1
	if f in shots:
		for d in ds: print(f, " ", d.driver_id, " ", d._ap.current_animation, " ", snappedf(d._ap.current_animation_position, 0.01), " proc ", d.is_processing())
		root.get_viewport().get_texture().get_image().save_png("%s_%d.png" % [OS.get_environment("OUT"), f])
	return f > shots[-1]
