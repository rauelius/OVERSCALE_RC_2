extends SceneTree
## Rendering load at a spot: warps the whole field there (bunched behind
## you) and prints draw calls / objects / primitives. Env: TRACK, AT (route
## fraction), GP=1 for a Grand Prix field, else an arcade race.
var main: Node
var f := 0
var rm: Node

func _initialize() -> void:
	Roster.selected = Roster.index_of("amelia")
	Garage.selected = Garage.pool_for(Roster.current())[0]
	if OS.get_environment("GP") != "":
		GrandPrix.start(2)
		RaceSetup.mode = "grand_prix"
	else:
		RaceSetup.mode = "race"
	main = load("res://scenes/tracks/%s.tscn" % OS.get_environment("TRACK")).instantiate()
	root.add_child(main)

func _process(_d: float) -> bool:
	f += 1
	rm = main.get_node("RaceManager")
	if f == 4:
		rm.call("_go")
	if f == 10:
		var route: Path3D = main.get_node("Roads/MainRoad")
		var c := route.curve
		var d := c.get_baked_length() * float(OS.get_environment("AT"))
		var k := 0
		for r in rm.racers:
			var dd := d - k * 5.0
			var p := route.to_global(c.sample_baked(dd))
			var q := route.to_global(c.sample_baked(dd + 2.0))
			var right := (q - p).normalized().cross(Vector3.UP)
			(r.car as RCCar).warp_to(Transform3D(Basis.looking_at(q - p, Vector3.UP), p + Vector3.UP * 0.5 + right * ((k % 3) - 1) * 3.0))
			k += 1
	if f == 30 and OS.has_environment("CARSHADOW_OFF"):
		for r in rm.racers:
			for m in (r.car as Node).find_children("*", "GeometryInstance3D", true, false):
				(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if f == 30 and OS.has_environment("NOCARS"):
		for r in rm.racers:
			(r.car as Node3D).visible = false
	if f >= 40 and f % 10 == 0:
		print("%s %s cars=%d draws=%d objects=%d prims=%dk fps=%d" % [OS.get_environment("TRACK"), "GP" if OS.get_environment("GP") != "" else "arcade", rm.racers.size(),
			Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000), Engine.get_frames_per_second()])
	if f >= 70:
		quit()
		return true
	return false
