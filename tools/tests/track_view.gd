extends SceneTree
## (Nov 27) A driver's-eye walk along a track: a still every STEP metres of
## the racing road (the RoadPath the AI follows, else the longest), seen from
## a chase-camera spot (3 m up, looking 30 m ahead), for checking what a
## racer sees: signs, boxes, holes. TRACK (scene path under scenes/), STEP
## (default 40), FROM / TO (metres along the road), H (camera height),
## LOOK (metres ahead), OUT_DIR, PREFIX, W x H of the stills by --resolution.
## NODES (node paths, comma-separated; or "signs" for every painted sign):
## instead, a still of each from the road BACK metres before it (default
## 30), looking at it, named after it. EYE ("x,y,z"): all stills taken from
## there instead (levels with no racing road).
##   xvfb-run -a godot --path . --resolution 800x450 --rendering-driver opengl3 -s res://tools/tests/track_view.gd
var main: Node
var cam: Camera3D
var road: Path3D
var spots: Array = []
var sign_nodes: Array = []   # (NODES: the nodes, in still order)
var aims: Array = []   # (NODES: what each still looks at)
var fronts: Array = []   # (NODES + FRONT=1: a spot straight in front of each)
var names: Array = []
var i := 0
var f := 0


func _initialize() -> void:
	var path := OS.get_environment("TRACK")
	RaceSetup.mode = "battle" if path.contains("battle/") else "basher" if path.contains("basher/") \
		else "soccar" if path.contains("soccar/") else "time_trial"
	OS.set_environment("INTRO", "0")
	main = load(path if path.begins_with("res://") else "res://scenes/%s.tscn" % path).instantiate()
	root.add_child(main)
	cam = Camera3D.new()
	cam.fov = 70.0
	cam.far = 1500.0
	root.add_child(cam)


func _plan() -> void:
	# The race's main route (RaceManager.main_route), else the longest road.
	var rm := main.find_child("RaceManager", true, false)
	if rm and rm.get("main_route") is Path3D:
		road = rm.get("main_route")
	if road == null:
		var best_len := 0.0
		for n in main.find_children("*", "Path3D", true, false):
			var p := n as Path3D
			if p.curve and p.curve.point_count > 1 and p.curve.get_baked_length() > best_len:
				road = p
				best_len = p.curve.get_baked_length()
	if road == null:
		return
	if OS.get_environment("NODES") != "":
		var back := float(OS.get_environment("BACK")) if OS.get_environment("BACK") != "" else 30.0
		var list: Array = []
		if OS.get_environment("NODES") == "signs":
			list = main.find_children("*", "SignArt", true, false)
		else:
			for np in OS.get_environment("NODES").split(","):
				var n := main.get_node_or_null(np)
				if n:
					list.append(n)
		var L0 := road.curve.get_baked_length()
		sign_nodes = list
		for n in list:
			var at: Vector3 = (n as Node3D).global_position
			if n is SignArt:
				at = (n as SignArt).global_transform * Vector3((n as SignArt).center.x, (n as SignArt).center.y, 0.0)
			var off := road.curve.get_closest_offset(road.to_local(at))
			spots.append(fposmod(off - back, L0))
			aims.append(at)
			# (FRONT: from straight in front of the sign instead, far enough
			# back to see what it's mounted on.)
			if n is SignArt:
				var sz: Vector2 = (n as SignArt).size() * (n as SignArt).global_basis.x.length()
				fronts.append(at + (n as SignArt).global_basis.z.normalized() * maxf(maxf(sz.x, sz.y) * 1.6, 8.0) + Vector3(0, 1.0, 0))
			else:
				fronts.append(at + Vector3(0, 3, 12))
			names.append(str(n.get("sign_id")) if n is SignArt else str(n.name))
		_hide()
		return
	var step := float(OS.get_environment("STEP")) if OS.get_environment("STEP") != "" else 40.0
	var from := float(OS.get_environment("FROM")) if OS.get_environment("FROM") != "" else 0.0
	var to := float(OS.get_environment("TO")) if OS.get_environment("TO") != "" else road.curve.get_baked_length()
	var d := from
	while d <= to:
		spots.append(d)
		d += step
	_hide()


func _hide() -> void:
	# (Speed: these stills are for checking what's where, not the look. The
	# software renderer here is slow with the screen-space effects.)
	if OS.get_environment("FULL") == "":
		for we in main.find_children("*", "WorldEnvironment", true, false):
			var env := (we as WorldEnvironment).environment
			if env:
				env.ssr_enabled = false
				env.ssao_enabled = false
				env.ssil_enabled = false
				env.sdfgi_enabled = false
				env.glow_enabled = false
				env.volumetric_fog_enabled = false
		for l in main.find_children("*", "Light3D", true, false):
			(l as Light3D).shadow_enabled = false
	for c in main.find_children("*", "Camera3D", true, false):
		c.process_mode = Node.PROCESS_MODE_DISABLED
		(c as Camera3D).clear_current(false)
	for h in main.find_children("*", "CanvasLayer", true, false):
		(h as CanvasLayer).visible = false
	for c in main.find_children("*", "VehicleBody3D", true, false) + main.find_children("*", "RigidBody3D", true, false):
		if c.is_in_group("cars") or c.name.begins_with("Car") or c.get("is_player") != null:
			(c as Node3D).visible = false


func _process(_d: float) -> bool:
	f += 1
	if f < 40:
		return false
	if f == 40:
		_plan()
		print("road %s, %d stills" % [road.get_path() if road else "none", spots.size()])
	cam.make_current()
	if i >= spots.size():
		quit()
		return true
	var d: float = spots[i]
	var L := road.curve.get_baked_length()
	var h := float(OS.get_environment("H")) if OS.get_environment("H") != "" else 3.0
	var look := float(OS.get_environment("LOOK")) if OS.get_environment("LOOK") != "" else 30.0
	var at := road.global_transform * road.curve.sample_baked(fmod(d, L), true)
	var ahead := road.global_transform * road.curve.sample_baked(fmod(d + look, L), true)
	cam.global_position = at + Vector3(0, h, 0)
	if OS.get_environment("EYE") != "":
		# (EYE "x,y,z": every still from there, e.g. for levels without a
		# racing road: the Basher parks.)
		var e := OS.get_environment("EYE").split_floats(",")
		cam.global_position = Vector3(e[0], e[1], e[2])
	if OS.get_environment("FRONT") != "" and i < fronts.size():
		cam.global_position = fronts[i]
	var target := ahead + Vector3(0, 1.2, 0) if aims.is_empty() else aims[i] as Vector3
	if target.distance_to(cam.global_position) > 0.5:
		cam.look_at(target, Vector3.UP)
	# (Not on frame 40: that picture is still the game's own camera.)
	if f > 40 and f % (12 if OS.get_environment("FULL") != "" else 4) == 0:
		var img := root.get_viewport().get_texture().get_image()
		var out := OS.get_environment("OUT_DIR") + ("%s%05d.jpg" % [OS.get_environment("PREFIX"), int(d)] if names.is_empty() else "%s%03d_%s.jpg" % [OS.get_environment("PREFIX"), i, names[i]])
		img.save_jpg(out, 0.8)
		if not names.is_empty() and i < sign_nodes.size() and sign_nodes[i] is SignArt:
			# (Where the sign is in the still, and whether it shows its face:
			# for review sheets that crop to each sign.)
			var sa := sign_nodes[i] as SignArt
			var sz := sa.size()
			var r := Rect2()
			var first := true
			for c in [Vector2(-0.5, -0.5), Vector2(0.5, -0.5), Vector2(0.5, 0.5), Vector2(-0.5, 0.5)]:
				var wp := sa.global_transform * Vector3(sa.center.x + c.x * sz.x, sa.center.y + c.y * sz.y, sa.depth)
				var sp := cam.unproject_position(wp) if not cam.is_position_behind(wp) else Vector2(-1, -1)
				if first:
					r = Rect2(sp, Vector2.ZERO)
					first = false
				else:
					r = r.expand(sp)
			var k := Vector2(img.get_size()) / root.get_viewport().get_visible_rect().size
			r = Rect2(r.position * k, r.size * k)
			var front := (cam.global_position - sa.global_position).dot(sa.global_basis.z) > 0.0
			var fr := FileAccess.open(OS.get_environment("OUT_DIR") + "rects.txt", FileAccess.READ_WRITE if FileAccess.file_exists(OS.get_environment("OUT_DIR") + "rects.txt") else FileAccess.WRITE)
			fr.seek_end()
			var cp := cam.global_position
			fr.store_line("%s %d %d %d %d %s %s %.1f,%.1f,%.1f" % [out.get_file(), int(r.position.x), int(r.position.y), int(r.end.x), int(r.end.y), "front" if front else "BACK", "two" if sa.two_sided else "one", cp.x, cp.y, cp.z])
			fr.close()
		i += 1
	return false
