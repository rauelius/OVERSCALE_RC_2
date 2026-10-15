extends SceneTree
## Screenshots of a Connecticut Tour level (needs a display: xvfb-run).
## Env: LEVEL (default 0), OUT (folder, default /tmp/tour_shots/),
## PRE / POST: cameras "x,y,z>tx,ty,tz;..." in the layout's own units
## (times the arena's 1.6), PRE before anything's broken, POST after the
## level's events (Meriden: the supports, the shutter, the sign) have gone
## off. HUD=1: the first PRE shot is the game camera with the HUD, during
## Shen's opening transmission.
var main: Node
var mgr: BattleManager
var f := 0
var cam: Camera3D
var pre: Array = []
var post: Array = []
var stage := "wait"
var i := 0
var t := 0
var out := "/tmp/tour_shots/"
const K := 1.6


func _parse(s: String) -> Array:
	var r: Array = []
	for c in s.split(";", false):
		var parts := c.split(">")
		var p := parts[0].split(",")
		var q := parts[1].split(",")
		r.append([Vector3(float(p[0]), float(p[1]), float(p[2])) * K, Vector3(float(q[0]), float(q[1]), float(q[2])) * K])
	return r


func _initialize() -> void:
	CTTour.reset("user://ct_tour_shots.json")
	CTTour.begin(int(OS.get_environment("LEVEL")) if OS.has_environment("LEVEL") else 0)
	BattleManager.autopilot = true
	if OS.has_environment("OUT"):
		out = OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(out)
	pre = _parse(OS.get_environment("PRE")) if OS.has_environment("PRE") else []
	post = _parse(OS.get_environment("POST")) if OS.has_environment("POST") else []
	main = load(CTTour.scene_of(CTTour.level)).instantiate()
	root.add_child(main)


func _process(_d: float) -> bool:
	f += 1
	if mgr == null:
		mgr = main.get_node_or_null("BattleManager") as BattleManager
		return false
	if mgr.tour == null:
		return false
	t += 1
	match stage:
		"wait":
			if t > 90:
				stage = "hud" if OS.get_environment("HUD") == "1" else "pre"
				t = 0
		"hud":
			if t == 30:
				root.get_texture().get_image().save_png(out + "hud.png")
				stage = "pre"
				t = 0
		"pre":
			_layers(false)
			if i < pre.size():
				_aim(pre[i])
				if t >= 6:
					root.get_texture().get_image().save_png(out + "pre_%d.png" % i)
					i += 1
					t = 0
			else:
				stage = "events"
				t = 0
		"events":
			if t == 1:
				mgr._countdown = minf(mgr._countdown, 0.05)
			if t == 30:
				for c in mgr.cars:
					c.controls_enabled = false
				var p := mgr.player
				for n in get_nodes_in_group("tour_support") + get_nodes_in_group("tour_sign"):
					(n as TourProp).battle_blast(500.0, p)
				for n in get_nodes_in_group("tour_shutter"):
					var sh := n as TourProp
					for k in 3:
						sh.set("_last_hit_ms", -100)
						sh.battle_blast(60.0, p)
			if t == 40 and OS.get_environment("FAST") == "1":
				# (Straight to the aftermath: rendering's slow without a GPU.)
				var lv: Node = mgr.tour.level_script
				if lv and lv.has_method("_collapsed"):
					lv.set("collapsed", true)
					lv.call("_collapsed")
				for n in get_nodes_in_group("battle_props"):
					if (n as TourProp).kind == "hoarding" and not (n as TourProp).dead:
						(n as TourProp).smash(null)
			if t > (90 if OS.get_environment("FAST") == "1" else 330):
				stage = "post"
				t = 0
				i = 0
		"post":
			if i < post.size():
				_aim(post[i])
				if t >= 6:
					root.get_texture().get_image().save_png(out + "post_%d.png" % i)
					i += 1
					t = 0
			elif OS.get_environment("RESULTS") == "1":
				stage = "results"
				t = 0
			else:
				print("shots done")
				return true
		"results":
			_layers(true)
			if cam:
				cam.clear_current()
			if t % 20 == 2 and mgr.running:
				for c in mgr.cars:
					if c != mgr.player and not (c.battle as BattleRig).wrecked:
						(c.battle as BattleRig).invulnerable = false
						(c.battle as BattleRig).guard_t = 0.0
						(c.battle as BattleRig).instant_wreck(mgr.player, "missile")
			if mgr._overlay != null and t > 60:
				root.get_texture().get_image().save_png(out + "results.png")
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
