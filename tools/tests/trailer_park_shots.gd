extends SceneTree
## Screenshots of the Connecticut Tour's Groton Trailer Park (needs a
## display: xvfb-run; tools/tests/tour_shots.gd for this level's scene).
## Before: Lot 13 and Barbecue Row, the full pool, the Maintenance Yard.
## After the Great Barbecue and the pool draining: the crater and the
## tunnel's mouth by the smoker. Env: OUT (folder, default /tmp/tp_shots/).
## Run: xvfb-run -a godot --path . --resolution 1600x900 --fixed-fps 60 -s res://tools/tests/trailer_park_shots.gd
var main: Node
var mgr: BattleManager
var cam: Camera3D
var stage := "wait"
var i := 0
var t := 0
var out := "/tmp/tp_shots/"
const PRE := [[Vector3(20, 15, -40), Vector3(48, 1.5, -72)], [Vector3(-28, 13, 30), Vector3(-53, -1, 50)], [Vector3(-48, 12, -55), Vector3(-66, 1, -71)]]
const POST := [[Vector3(78, 16, -52), Vector3(58, 0, -74)]]


func _initialize() -> void:
	CTTour.reset("user://ct_tour_shots_trailer_park.json")
	CTTour.begin(3)
	BattleManager.autopilot = true
	if OS.has_environment("OUT"):
		out = OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(out)
	main = load("res://scenes/battle/tour/trailer_park.tscn").instantiate()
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
			if i < PRE.size():
				_aim(PRE[i])
				if t >= 5:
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
				for n in get_nodes_in_group("battle_props"):
					var tp := n as TourProp
					if tp.kind in ["vent", "pool_wall"]:
						tp.battle_blast(500.0, p)
			if t == 26:
				for n in get_nodes_in_group("tp_smoker"):
					(n as TourProp).battle_blast(100.0, mgr.player)
			if t > 50:
				stage = "post"
				t = 0
				i = 0
		"post":
			if i < POST.size():
				_aim(POST[i])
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


func _layers(on: bool) -> void:
	for n in main.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = on
	for n in mgr.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = on
