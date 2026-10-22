extends SceneTree
## Any level from fixed cameras, with the drawing cost at each (Oct 22, for
## judging the city kit level by level). Saves OUT_DIR/<OUT>_<n>.png and
## prints SCENE_CAM <OUT> <n> draw_calls=.. primitives=..
## env: SCENE (res:// path), CAMS ("x,y,z>tx,ty,tz;..."), OUT, OUT_DIR,
## MODE (RaceSetup.mode, default "time_trial"), FOLLOW ("Node1,Node2":
## extra shots of moving things by node name, from their side). Needs a renderer:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --resolution 1280x720 \
##     --rendering-method gl_compatibility -s res://tools/tests/scene_cam_shots.gd
var f := 0
var cam: Camera3D
var main: Node
var cams: Array = []


func _initialize() -> void:
	RaceSetup.mode = OS.get_environment("MODE") if OS.get_environment("MODE") != "" else "time_trial"
	main = (load(OS.get_environment("SCENE")) as PackedScene).instantiate()
	root.add_child(main)
	cam = Camera3D.new()
	cam.far = 4000.0
	main.add_child(cam)
	for c in OS.get_environment("CAMS").split(";", false):
		var p := c.split(">")
		var a := p[0].split(",")
		var b := p[1].split(",")
		cams.append([Vector3(float(a[0]), float(a[1]), float(a[2])), Vector3(float(b[0]), float(b[1]), float(b[2]))])
	for nm in OS.get_environment("FOLLOW").split(",", false):
		cams.append(nm)


func _process(_d: float) -> bool:
	f += 1
	for n in main.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	var k := (f - 30) / 20
	if f >= 30 and k < cams.size():
		cam.current = true
		if cams[k] is String:
			var n := main.find_child(cams[k], true, false) as Node3D
			if n:
				var t := n.global_transform.orthonormalized()
				cam.look_at_from_position(t.origin + t.basis.x * 14.0 - t.basis.z * 6.0 + Vector3.UP * 4.0, t.origin + Vector3.UP * 1.5)
		else:
			cam.look_at_from_position(cams[k][0], cams[k][1])
		if (f - 30) % 20 == 19:
			var out := OS.get_environment("OUT")
			root.get_texture().get_image().save_png(OS.get_environment("OUT_DIR").path_join("%s_%d.png" % [out, k]))
			print("SCENE_CAM %s %d draw_calls=%d primitives=%d" % [out, k,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	return f > 30 + cams.size() * 20
