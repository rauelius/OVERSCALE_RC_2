extends SceneTree
## (Nov 27, Rauel: "Starting grid should NOT go off the road ... ALL the cars
## should be ON THE ROAD.") Every built racing track, a full race field
## (8 cars): each car on the grid is on the main road (inside its edges,
## at its height) and facing along it.
##   godot --headless --fixed-fps 60 --path . -s res://tools/tests/grid_on_road_test.gd -- --no-dev
var tracks: Array = []
var ti := -1
var main: Node
var f := 0
var fails := 0


func _initialize() -> void:
	for t in TrackCatalog.TRACKS:
		if TrackCatalog.is_built(t) and (OS.get_environment("TRACKS") == "" or str(t.id) in OS.get_environment("TRACKS").split(",")):
			tracks.append(t)
	_next()


func _next() -> void:
	if main:
		main.queue_free()
		main = null
	ti += 1
	if ti >= tracks.size():
		print("GRID ON ROAD: %s (%d tracks, %d fails)" % ["PASS" if fails == 0 else "FAIL", tracks.size(), fails])
		quit(fails)
		return
	RaceSetup.mode = "race"
	OS.set_environment("INTRO", "0")
	main = load(TrackCatalog.scene_path(tracks[ti])).instantiate()
	root.add_child(main)
	f = 0


func _physics_process(_d: float) -> bool:
	if main == null:
		return false
	f += 1
	if f != 20:
		return false
	var rm := main.get_node("RaceManager")
	var road: Path3D = rm.get("main_route")
	var bad: Array = []
	var n := 0
	for r in rm.get("racers"):
		var c := r.car as RCCar
		n += 1
		var lp := road.to_local(c.global_position)
		var d := road.curve.get_closest_offset(lp)
		var on := road.to_global(road.curve.sample_baked(d, true))
		var half := float(road.call("width_at", d)) * 0.5 if road.has_method("width_at") else 8.0
		var flat := Vector2(c.global_position.x - on.x, c.global_position.z - on.z).length()
		var ahead := road.to_global(road.curve.sample_baked(fposmod(d + 2.0, road.curve.get_baked_length()), true)) - on
		ahead.y = 0.0
		var facing := (-c.global_basis.z).dot(ahead.normalized())
		if flat > half - 0.8 or absf(c.global_position.y - on.y) > 3.0 or facing < 0.9:
			bad.append("%s %.1f m from the middle (half %.1f), dy %.1f, facing %.2f" % [c.name, flat, half, c.global_position.y - on.y, facing])
	print("%s %s: %d cars%s" % ["ok  " if bad.is_empty() else "FAIL", tracks[ti].id, n, "" if bad.is_empty() else "  " + "; ".join(bad)])
	if not bad.is_empty():
		fails += 1
	_next()
	return false
