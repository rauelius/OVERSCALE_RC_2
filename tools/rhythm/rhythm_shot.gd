extends SceneTree
## Screenshot of a rhythm mode scene (visual check).
## env: SCENE=game|dev|calibration|chart_editor (default game)
##      WAIT=seconds before the shot (default 6)   OUT=/path/file.png
##      AUTOPLAY=1  (game only: presses every note on time, to show hits)
##      SONG=<song id>  (default race)
##      BOOST=1     (game only: fills the boost meter and sets it off)
##      STRIKE=1    (game only: a lightning bolt just before the picture)
## Needs a rendering driver (not --headless), e.g.
##   xvfb-run -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 --script res://tools/rhythm/rhythm_shot.gd


func _init() -> void:
	await process_frame
	var which := OS.get_environment("SCENE") if OS.has_environment("SCENE") else "game"
	var wait := float(OS.get_environment("WAIT")) if OS.has_environment("WAIT") else 6.0
	var out := OS.get_environment("OUT") if OS.has_environment("OUT") else "user://rhythm_%s.png" % which
	root.size = Vector2i(1600, 900)
	RhythmSession.song_id = OS.get_environment("SONG") if OS.has_environment("SONG") else "race"
	var node := (load("res://scenes/rhythm/rhythm_%s.tscn" % which) as PackedScene).instantiate()
	root.add_child(node)
	var auto := which == "game" and OS.get_environment("AUTOPLAY") == "1"
	var start := Time.get_ticks_msec()
	var next := 0
	var struck := false
	while Time.get_ticks_msec() - start < int(wait * 1000.0):
		await process_frame
		# STRIKE=1: a lightning bolt just before the picture (Oct 24).
		if which == "game" and OS.get_environment("STRIKE") == "1" and not struck and Time.get_ticks_msec() - start > int(wait * 1000.0) - 120:
			struck = true
			node._highway._bolt()
		if which == "game" and OS.get_environment("BOOST") == "1" and node.get("judge") != null and not node.judge.boost_active:
			node.judge.boost_meter = 1.0
			node.judge.combo = 35
			node.judge.activate_boost(node.clock.time())
			node._highway.set_meter(node.judge.base_multiplier(), true)
		if auto and node.get("clock") != null:
			var t: float = node.clock.time()
			var notes: Array = node.chart.notes
			while next < notes.size() and float(notes[next].t) <= t:
				var lane := int(notes[next].lane)
				var e := InputEventAction.new()
				e.action = RhythmInput.ACTIONS[lane]
				e.pressed = true
				node._unhandled_input(e)
				e = InputEventAction.new()
				e.action = RhythmInput.ACTIONS[lane]
				e.pressed = false
				node._unhandled_input(e)
				next += 1
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.save_png(out)
	print("saved ", out)
	quit()
