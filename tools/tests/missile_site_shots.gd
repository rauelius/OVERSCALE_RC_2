extends SceneTree
## Screenshots of the Connecticut Tour's Meshomasic Missile Site (needs a
## display: xvfb-run). tour_shots.gd for this level's scene (the tour scene
## isn't wired into CTTour yet) and its events.
## Env: OUT (folder), PRE / POST: cameras "x,y,z>tx,ty,tz;..." (metres),
## PRE before anything's broken, POST after the Missile Malfunction, the
## depot doors and the crane (FAST=1: straight to the missile's impact).
## Run: FAST=1 OUT=/tmp/shots/ PRE="..." POST="..." xvfb-run -a godot --path . --resolution 1600x900 --fixed-fps 60 -s res://tools/tests/missile_site_shots.gd
var main: Node
var mgr: BattleManager
var cam: Camera3D
var pre: Array = []
var post: Array = []
var stage := "wait"
var i := 0
var t := 0
var out := "/tmp/missile_site_shots/"


func _parse(s: String) -> Array:
	var r: Array = []
	for c in s.split(";", false):
		var parts := c.split(">")
		var p := parts[0].split(",")
		var q := parts[1].split(",")
		r.append([Vector3(float(p[0]), float(p[1]), float(p[2])), Vector3(float(q[0]), float(q[1]), float(q[2]))])
	return r


func _initialize() -> void:
	CTTour.reset("user://ct_tour_shots_missile_site.json")
	CTTour.begin(1)
	BattleManager.autopilot = true
	if OS.has_environment("OUT"):
		out = OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(out)
	pre = _parse(OS.get_environment("PRE")) if OS.has_environment("PRE") else []
	post = _parse(OS.get_environment("POST")) if OS.has_environment("POST") else []
	main = load("res://scenes/battle/tour/missile_site.tscn").instantiate()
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
			if t > 60:
				stage = "pre"
				t = 0
		"pre":
			_layers(false)
			if i < pre.size():
				_aim(pre[i])
				if t >= 6:
					root.get_texture().get_image().save_png(out + "pre_%d.png" % i)
					print("shot pre_%d" % i)
					i += 1
					t = 0
			else:
				stage = "events"
				t = 0
		"events":
			if t == 1:
				mgr._countdown = minf(mgr._countdown, 0.05)
			if t == 20:
				for c in mgr.cars:
					c.controls_enabled = false
				var p := mgr.player
				for g in ["ms_coupling", "ms_lock", "ms_crane", "ms_rack", "ms_blast_door"]:
					for n in get_nodes_in_group(g):
						(n as TourProp).battle_blast(500.0, p)
				for n in get_nodes_in_group("ms_panel"):
					(n as TourProp).battle_blast(500.0, p)
			if t == 30 and OS.get_environment("FAST") == "1":
				var lv: Node = mgr.tour.level_script
				if lv:
					lv.call("_impact")
			if t > (60 if OS.get_environment("FAST") == "1" else 420):
				stage = "post"
				t = 0
				i = 0
		"post":
			if i < post.size():
				_aim(post[i])
				if t >= 6:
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


func _layers(on: bool) -> void:
	for n in main.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = on
	for n in mgr.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = on
