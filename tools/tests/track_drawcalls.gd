extends SceneTree
## Draw calls on a track (Nov 1, Rauel: Inda-Zone runs worse than the
## others): loads SCENE, puts a camera at each spot in SPOTS ("x,y,z,yaw;..."
## yaw in degrees, 0 looks down -z) or, without SPOTS, at the race's start,
## and prints the renderer's draw calls, objects and triangles there.
##   SCENE=res://scenes/tracks/zen_leaf.tscn xvfb-run -a godot --path . --rendering-driver opengl3 -s res://tools/tests/track_drawcalls.gd
## SHOT_DIR=<folder>: also a screenshot at each spot (spot_<n>.png).
## Prints DRAWCALLS <spot> draws=N objects=N tris=N, and DRAWCALLS_NODES.

var spots: Array = []
var i := -1
var f := 0
var cam: Camera3D


func _initialize() -> void:
	var p := OS.get_environment("SCENE")
	for s in OS.get_environment("SPOTS").split(";", false):
		var v := s.split(",")
		spots.append([Vector3(float(v[0]), float(v[1]), float(v[2])), float(v[3])])
	change_scene_to_file(p)


func _process(_d: float) -> bool:
	f += 1
	if f == 30:
		var n := 0
		for c in current_scene.find_children("*", "GeometryInstance3D", true, false):
			n += 1
		print("DRAWCALLS_NODES geometry nodes=%d" % n)
		# Freeze the race (a camera of our own).
		for c in current_scene.find_children("*", "Camera3D", true, false):
			(c as Camera3D).current = false
		cam = Camera3D.new()
		cam.far = 900.0
		current_scene.add_child(cam)
		cam.make_current()
		if spots.is_empty():
			# Along the longest road: 8 spots, 3 m up, looking down the road.
			var best: Path3D = null
			for pth in current_scene.find_children("*", "Path3D", true, false):
				var c := (pth as Path3D).curve
				if c and (best == null or c.get_baked_length() > best.curve.get_baked_length()):
					best = pth
			if best:
				var L := best.curve.get_baked_length()
				for k in 8:
					var d := L * (k + 0.5) / 8.0
					var a := best.global_transform * best.curve.sample_baked(d)
					var b := best.global_transform * best.curve.sample_baked(minf(d + 8.0, L))
					var fwd := (b - a).normalized()
					spots.append([a + Vector3.UP * 3.0 - fwd * 4.0, rad_to_deg(atan2(-fwd.x, -fwd.z))])
			else:
				spots.append([Vector3(0, 3, 6), 0.0])
		_next()
	elif f > 30 and (f - 30) % 20 == 0:
		var s: Array = spots[i]
		if OS.get_environment("SHOT_DIR") != "":
			root.get_texture().get_image().save_png("%s/spot_%d.png" % [OS.get_environment("SHOT_DIR"), i])
		print("DRAWCALLS %s draws=%d objects=%d tris=%d" % [s[0], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
		_next()
	return false


func _next() -> void:
	i += 1
	if i >= spots.size():
		quit()
		return
	var s: Array = spots[i]
	cam.global_position = s[0]
	cam.rotation = Vector3(deg_to_rad(-8.0), deg_to_rad(float(s[1])), 0)
