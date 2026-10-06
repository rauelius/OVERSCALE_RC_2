extends SceneTree
## The race start as the player sees it (real camera, HUD hidden).
## Env TRACK. Saves views/<track>_start.png; prints where the grid is.
const OUT := "/tmp/claude-0/-home-claude-pocket-racing/768a8394-1089-594f-88a4-fff29b66b574/scratchpad/views/"
var main: Node
var f := 0
func _initialize() -> void:
	RaceSetup.mode = "race"
	main = load("res://scenes/tracks/%s.tscn" % OS.get_environment("TRACK")).instantiate()
	root.add_child(main)
func _hide_ui(n: Node) -> void:
	for c in n.get_children():
		if c is CanvasLayer:
			(c as CanvasLayer).visible = false
		_hide_ui(c)
func _process(_d: float) -> bool:
	f += 1
	if f == 3:
		_hide_ui(root)
	if f == 40:
		var route := main.get_node("Roads/MainRoad") as Path3D
		var rm := main.get_node("RaceManager")
		for r in rm.racers:
			var p: Vector3 = (r.car as Node3D).global_position
			var off := route.curve.get_closest_offset(route.to_local(p))
			var q := route.to_global(route.curve.sample_baked(off))
			var hw: float = route.call("width_at", off) * 0.5
			print("   pos %s  gap to you %.1f" % [p.round(), p.distance_to((rm.car as Node3D).global_position)])
			print("%-10s d=%.0f lateral=%.1f (half width %.1f)%s" % [r.name, off, Vector2(p.x - q.x, p.z - q.z).length(), hw, "  OFF ROAD" if Vector2(p.x - q.x, p.z - q.z).length() > hw - 1.0 else ""])
		root.get_viewport().get_texture().get_image().save_png(OUT + "%s_start.png" % OS.get_environment("TRACK"))
		quit()
	return false
