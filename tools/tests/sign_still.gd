extends SceneTree
## (Nov 26) Stills of painted signs, straight on: TRACK (scene path under
## scenes/, e.g. tracks/berlin_turnpike), SIGNS (sign ids, comma-separated;
## the first of each in the level) or BOARDS=1 (one still of every board
## with painted signs on it, framed whole), DIST (metres in front; default:
## the board or sign fills most of the frame), LAP (the race lap for neon,
## default 1), OUT_DIR, PREFIX.
## The camera stands on the sign's readable side, upright to it; nothing
## more than 1.5 m in front of the board is drawn (so walls in the way vanish).
##   xvfb-run -a godot --path . --resolution 960x540 --rendering-driver opengl3 -s res://tools/tests/sign_still.gd
var main: Node
var cam: Camera3D
## Shots: [name, centre, out (towards the camera), up, width, height].
var shots: Array = []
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
	cam.fov = 60.0
	cam.near = 0.05
	root.add_child(cam)
	cam.current = true
	for h in main.find_children("*", "CanvasLayer", true, false):
		(h as CanvasLayer).visible = false


func _plan() -> void:
	var signs := main.find_children("*", "SignArt", true, false)
	if OS.get_environment("BOARDS") != "":
		# The fit's own sorting, on a fresh copy (in the level's own space:
		# nothing added or moved at run time).
		var copy: Node = (load(main.scene_file_path) as PackedScene).instantiate()
		SignBoards.fit(copy)
		var boxes := SignBoards._boxes(copy)
		var seen := {}
		for s in copy.find_children("*", "SignArt", true, false):
			if not str(SignBoards.why.get(s, "")).begins_with("board"):
				continue
			var bd := SignBoards.board_of(s, copy, boxes)
			if bd.is_empty():
				continue
			var key := "%d|%s" % [(bd.node as Node).get_instance_id(), (bd.n as Vector3).snapped(Vector3.ONE * 0.01)]
			if seen.has(key):
				continue
			seen[key] = true
			var o: Vector3 = (main as Node3D).global_transform * (bd.o as Vector3) if main is Node3D else bd.o
			shots.append([s.sign_id, o, bd.n, bd.v, bd.fw, bd.fh])
		copy.free()
		return
	for id in OS.get_environment("SIGNS").split(","):
		var s: SignArt = null
		for n in signs:
			if (n as SignArt).sign_id == id:
				s = n
				break
		if s == null:
			# (A level from before the swap: the lettering with those words.)
			for n in main.find_children("*", "Label3D", true, false):
				if SignArt.id_for((n as Label3D).text) == id:
					var bb := (n as Label3D).get_aabb()
					shots.append([id, n.global_transform * bb.get_center(), n.global_basis.z.normalized(),
						n.global_basis.y.normalized(), bb.size.x * n.global_basis.x.length(), bb.size.y * n.global_basis.y.length()])
					break
			continue
		var sz: Vector2 = s.size() * Vector2(s.global_basis.x.length(), s.global_basis.y.length())
		shots.append([id, s.global_transform * Vector3(s.center.x, s.center.y, s.depth), s.global_basis.z.normalized(),
			s.global_basis.y.normalized(), sz.x, sz.y])


func _process(_d: float) -> bool:
	f += 1
	if f < 40:
		return false
	if f == 40:
		_plan()
		print("%d shots" % shots.size())
		# (The level's own cameras take over each frame otherwise.)
		for c in main.find_children("*", "Camera3D", true, false):
			if c != cam:
				c.process_mode = Node.PROCESS_MODE_DISABLED
				(c as Camera3D).clear_current(false)
		for h in main.find_children("*", "CanvasLayer", true, false):
			(h as CanvasLayer).visible = false
	cam.make_current()
	if i >= shots.size():
		quit()
		return true
	var sh: Array = shots[i]
	var c: Vector3 = sh[1]
	var n: Vector3 = sh[2]
	var up: Vector3 = sh[3]
	var aspect := 16.0 / 9.0
	var d := float(OS.get_environment("DIST")) if OS.get_environment("DIST") != "" \
		else maxf(float(sh[4]), float(sh[5]) * aspect) * 0.5 / tan(deg_to_rad(cam.fov * 0.5)) / aspect * 1.25 + 0.3
	# Nothing more than 1.5 m in front of the board is drawn (walls, poles
	# and roofs between the camera and it), so the board is always seen.
	cam.global_position = c + n * d
	cam.near = maxf(0.05, d - 1.5)
	cam.look_at(c, up if absf(up.dot(n)) < 0.95 else Vector3.UP)
	if f % 20 == 0 and f > 40:
		var img := root.get_viewport().get_texture().get_image()
		var out := OS.get_environment("OUT_DIR") + "%s%02d_%s.png" % [OS.get_environment("PREFIX"), i, sh[0]]
		img.save_png(out)
		print("saved %s" % out)
		i += 1
	return false
