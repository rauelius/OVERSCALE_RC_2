extends SceneTree
## The after-race track overview on every track: the first shot (the map
## circle, or the finish line indoors) twice, then the finish-line sweep
## twice. OUT=<folder>, TRACKS (space separated ids, default all), QUICK=1
## for the first shot only.
var ids: Array = []
var k := -1
var f := 0
var main: Node
var ov: RaceOverview
var out := ""

func _initialize() -> void:
	OS.set_environment("INTRO", "0")
	RaceSetup.mode = "race"
	out = OS.get_environment("OUT")
	if OS.get_environment("TRACKS") != "":
		ids = Array(OS.get_environment("TRACKS").split(" "))
	else:
		for t in TrackCatalog.TRACKS:
			if TrackCatalog.is_built(t):
				ids.append(str(t.id))

func _process(_d: float) -> bool:
	f += 1
	if main == null:
		k += 1
		if k >= ids.size():
			return true
		main = load(TrackCatalog.scene_path(TrackCatalog.find(ids[k]))).instantiate()
		var rm := main.get_node_or_null("RaceManager")
		if rm:
			rm.set_process(false); rm.set_physics_process(false)
		root.add_child(main)
		f = 0
		return false
	if f == 3:
		var rm := main.get_node_or_null("RaceManager")
		if rm:
			rm.call("_clear_field")
		for n in main.find_children("*", "CanvasLayer", true, false):
			(n as CanvasLayer).visible = false
		ov = RaceOverview.new()
		main.add_child(ov)
		ov.start(rm.get("main_route"), rm.call("_finish_line"), ids[k])
	# The first shot (the map, or the finish line indoors) at its start and
	# middle, then the finish-line sweep at its start and middle.
	if f == 12:
		_save("1")
		ov.get("_rig").seek(10.0)
	if f == 16:
		_save("2")
		if OS.get_environment("QUICK") != "":
			print("%s: map %s" % [ids[k], ov.get("_has_map")])
			main.queue_free()
			main = null
			return false
		ov.call("_next")
	if f == 20:
		_save("3")
		ov.get("_rig").seek(9.0)
	if f == 24:
		_save("4")
		print("%s: map %s" % [ids[k], ov.get("_has_map")])
		main.queue_free()
		main = null
	return false

func _save(tag: String) -> void:
	root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, ids[k], tag])
