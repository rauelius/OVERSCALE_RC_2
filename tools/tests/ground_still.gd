extends SceneTree
## (Dec 10, ground and walls Job 1) Close-up stills of the ground and walls, for
## looking at them (RC 2's version of Overscale RC's ground_still.gd: no
## RaceConditions here, so WEATHER=rainy turns the test-only rain switch on).
## Env: TRACK (a name under scenes/tracks) or SCENE (a full res:// path),
## WEATHER (sunny / rainy), OUT (png), CAM = low | high | chase | scene,
## AT (frame, default 70), ALONG (metres to move the camera along Roads/MainRoad
## from the car, default 0), QUALITY (e.g. phone), STYLE=<n> (the first stretch
## of that road style on any road; SPILL=1 just before it), POS / LOOK ("x,y,z")
## for a camera of your own, and for scenes with no road (battle arenas) the
## camera looks at the middle of the scene's meshes from CAM=scene.
## SIDE=<metres> moves the camera sideways (to the road's right; negative
## left) so the road's edge and what is beside it show.
## ALONE=1 takes the cars out of the picture (and makes a still much cheaper
## to draw on a machine with no graphics card).
var main: Node
var f := 0
var cam: Camera3D


func _initialize() -> void:
	RaceSetup.mode = "race"
	RaceWeather.test_rain = OS.get_environment("WEATHER") == "rainy"
	OS.set_environment("INTRO", "0")
	OS.set_environment("NO_REPLAY", "1")
	# (The scene goes in a couple of frames later, so the autoloads are ready.)


func _add_scene() -> void:
	var path := OS.get_environment("SCENE")
	if path == "":
		var track := OS.get_environment("TRACK") if OS.get_environment("TRACK") != "" else "dirt_stadium"
		path = "res://scenes/tracks/%s.tscn" % track
	main = load(path).instantiate()
	root.add_child(main)
	current_scene = main


func _vec(name: String) -> Vector3:
	var p := OS.get_environment(name).split(",")
	return Vector3(float(p[0]), float(p[1]), float(p[2])) if p.size() == 3 else Vector3.INF


func _middle() -> Vector3:
	var box := AABB()
	var first := true
	for m in main.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		if mi.mesh == null:
			continue
		var b := mi.global_transform * mi.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box.get_center() if not first else Vector3.ZERO


func _process(_d: float) -> bool:
	f += 1
	if f == 3:
		_add_scene()
	if main == null:
		return false
	if OS.has_environment("STILL_DEBUG") and f % 5 == 0:
		print("still frame ", f)
	if f == 5 and OS.get_environment("QUALITY") != "":
		var S := root.get_node("/root/Settings")
		S.set("quality", OS.get_environment("QUALITY"))
		S.call("apply_graphics")
	var at := int(OS.get_environment("AT")) if OS.get_environment("AT") != "" else 70
	if f == at - 10 and OS.get_environment("ALONE") == "1":
		for c in main.find_children("*", "RCCar", true, false):
			(c as Node3D).visible = false
	if f == at - 10:
		var kind := OS.get_environment("CAM") if OS.get_environment("CAM") != "" else "low"
		var from := _vec("POS")
		var to := _vec("LOOK")
		var road := main.get_node_or_null("Roads/MainRoad") as Path3D
		if from != Vector3.INF and to != Vector3.INF:
			kind = "own"
		elif road == null:
			kind = "scene"
		if kind == "own" or kind == "scene":
			if kind == "scene":
				to = _middle()
				from = to + Vector3(0.0, 22.0, 34.0)
			cam = Camera3D.new()
			main.add_child(cam)
			cam.current = true
			cam.fov = 60.0
			cam.global_position = from
			cam.look_at(to)
			print("ground still (own camera) from %s to %s" % [from.round(), to.round()])
		else:
			var along := float(OS.get_environment("ALONG")) if OS.get_environment("ALONG") != "" else 0.0
			var car := main.get_node_or_null("Car") as Node3D
			var off := 0.0
			if car != null:
				off = road.curve.get_closest_offset(road.to_local(car.global_position))
			off += along
			# STYLE=<n>: the first stretch of that road style on any road.
			if OS.get_environment("STYLE") != "":
				var want := int(OS.get_environment("STYLE"))
				var found := false
				for r in main.find_children("*", "Path3D", true, false):
					var rp := r as RoadPath
					if rp == null or rp.curve == null or found:
						continue
					var dd := 0.0
					while dd < rp.curve.get_baked_length():
						if rp._style_at(dd) == want:
							road = rp
							off = dd + (-4.0 if OS.get_environment("SPILL") == "1" else 6.0 + along)
							found = true
							break
						dd += 2.0
			var c := road.curve
			var L := c.get_baked_length()
			var p := road.to_global(c.sample_baked(fposmod(off, L)))
			var ahead := road.to_global(c.sample_baked(fposmod(off + 6.0, L)))
			if kind != "chase":
				cam = Camera3D.new()
				main.add_child(cam)
				cam.current = true
				cam.fov = 60.0
				var side := float(OS.get_environment("SIDE")) if OS.get_environment("SIDE") != "" else 0.0
				var rt := (ahead - p).cross(Vector3.UP).normalized() * side
				if kind == "low":
					cam.global_position = p + rt + Vector3.UP * 0.7
					cam.look_at(ahead + rt * 0.6 + Vector3.UP * 0.0)
				else:
					cam.global_position = p + rt + Vector3.UP * 5.0
					cam.look_at(ahead + rt * 0.6)
			print("ground still at %s, surface %s" % [p.round(), (road as RoadPath).surface_at(p) if road is RoadPath else "?"])
	if f == at:
		root.get_viewport().get_texture().get_image().save_png(OS.get_environment("OUT"))
		quit()
	return false
