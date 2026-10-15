extends SceneTree
## Screenshots of the Ward Heitmann tour level (scenes/battle/tour/heitmann.tscn;
## needs a display: xvfb-run). Env: OUT (folder, default /tmp/heitmann_shots/),
## SHOTS: cameras "x,y,z>tx,ty,tz;..." in world units.
var main: Node
var mgr: BattleManager
var cam: Camera3D
var shots: Array = []
var i := 0
var t := 0
var out := "/tmp/heitmann_shots/"


func _initialize() -> void:
	CTTour.reset("user://ct_tour_shots_heitmann.json")
	CTTour.begin(7)
	BattleManager.autopilot = true
	if OS.has_environment("OUT"):
		out = OS.get_environment("OUT")
	DirAccess.make_dir_recursive_absolute(out)
	for c in OS.get_environment("SHOTS").split(";", false):
		var parts := c.split(">")
		var p := parts[0].split(",")
		var q := parts[1].split(",")
		shots.append([Vector3(float(p[0]), float(p[1]), float(p[2])), Vector3(float(q[0]), float(q[1]), float(q[2]))])
	main = load("res://scenes/battle/tour/heitmann.tscn").instantiate()
	root.add_child(main)


func _process(_d: float) -> bool:
	if mgr == null:
		mgr = main.get_node_or_null("BattleManager") as BattleManager
		return false
	if mgr.tour == null:
		return false
	t += 1
	if t < 60:
		return false
	for n in main.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	if i >= shots.size():
		print("shots done")
		return true
	if cam == null:
		cam = Camera3D.new()
		cam.far = 3000.0
		cam.fov = 70.0
		root.add_child(cam)
	cam.global_position = shots[i][0]
	cam.look_at(shots[i][1], Vector3.UP)
	cam.make_current()
	if t >= 66:
		root.get_texture().get_image().save_png(out + "shot_%d.png" % i)
		i += 1
		t = 60
	return false
