extends SceneTree
## Screenshots of Connecticut Tour level 6, Powder Ridge (needs a display:
## xvfb-run). PRE cameras, then the basin as it is after the Big Thaw (the
## ice the thaw takes gone at once, the walkways and the frozen ramp up),
## POST cameras. Env: OUT (folder), PRE / POST: "x,y,z>tx,ty,tz;..." (world).
## Run: OUT=/tmp/shots/ PRE="..." POST="..." xvfb-run -a godot --path . --resolution 1600x900 --fixed-fps 60 -s res://tools/tests/powder_ridge_shots.gd
var main: Node
var mgr: BattleManager
var cam: Camera3D
var pre: Array = []
var post: Array = []
var stage := "wait"
var i := 0
var t := 0
var out := "/tmp/powder_ridge_shots/"


func _parse(s: String) -> Array:
	var r: Array = []
	for c in s.split(";", false):
		var parts := c.split(">")
		var p := parts[0].split(",")
		var q := parts[1].split(",")
		r.append([Vector3(float(p[0]), float(p[1]), float(p[2])), Vector3(float(q[0]), float(q[1]), float(q[2]))])
	return r


func _initialize() -> void:
	CTTour.reset("user://ct_tour_shots_powder_ridge.json")
	CTTour.begin(5)
	BattleManager.autopilot = true
	if OS.has_environment("OUT"):
		out = OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(out)
	pre = _parse(OS.get_environment("PRE")) if OS.has_environment("PRE") else []
	post = _parse(OS.get_environment("POST")) if OS.has_environment("POST") else []
	main = load("res://scenes/battle/tour/powder_ridge.tscn").instantiate()
	root.add_child(main)


func _process(_d: float) -> bool:
	if mgr == null:
		mgr = main.get_node_or_null("BattleManager") as BattleManager
		return false
	if mgr.tour == null:
		return false
	t += 1
	match stage:
		"wait":
			if t > 20:
				stage = "pre"
				t = 0
				for n in main.find_children("*", "CanvasLayer", true, false):
					(n as CanvasLayer).visible = false
		"pre":
			if i < pre.size():
				_aim(pre[i])
				if t >= 5:
					root.get_texture().get_image().save_png(out + "pre_%d.png" % i)
					print("shot pre_%d" % i)
					i += 1
					t = 0
			else:
				# The basin after the Big Thaw, at once.
				for p in get_nodes_in_group("pr_ice"):
					if bool(p.get("thaw")):
						p.call("_gone")
				for w in get_nodes_in_group("pr_walkway"):
					(w as Node3D).position.y = 0.0
				for r in get_nodes_in_group("pr_thaw_ramp"):
					(r as Node3D).visible = true
				for v in get_nodes_in_group("pr_valve"):
					(v as TourProp).smash(null)
				stage = "post"
				i = 0
				t = 0
		"post":
			if i < post.size():
				_aim(post[i])
				if t >= 5:
					root.get_texture().get_image().save_png(out + "post_%d.png" % i)
					print("shot post_%d" % i)
					i += 1
					t = 0
			else:
				print("shots done")
				return true
	return false


func _aim(c: Array) -> void:
	if cam == null:
		cam = Camera3D.new()
		cam.far = 3000.0
		cam.fov = 70.0
		root.add_child(cam)
	cam.global_position = c[0]
	cam.look_at(c[1], Vector3.UP)
	cam.make_current()
