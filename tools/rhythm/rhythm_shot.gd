extends SceneTree
## Screenshot of a rhythm mode scene (visual check).
## env: SCENE=game|dev|calibration|chart_editor (default game)
##      WAIT=seconds before the shot (default 6)   OUT=/path/file.png
##      AUTOPLAY=1  (game only: presses every note on time, to show hits)
##      GROOVE=1    (game only: holds the combo at 20 so the driver dances)
## Needs a rendering driver (not --headless), e.g.
##   xvfb-run -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 --script res://tools/rhythm/rhythm_shot.gd


func _init() -> void:
	await process_frame
	var which := OS.get_environment("SCENE") if OS.has_environment("SCENE") else "game"
	var wait := float(OS.get_environment("WAIT")) if OS.has_environment("WAIT") else 6.0
	var out := OS.get_environment("OUT") if OS.has_environment("OUT") else "user://rhythm_%s.png" % which
	root.size = Vector2i(1600, 900)
	RhythmSession.song_id = "race"
	var node := (load("res://scenes/rhythm/rhythm_%s.tscn" % which) as PackedScene).instantiate()
	root.add_child(node)
	var auto := which == "game" and OS.get_environment("AUTOPLAY") == "1"
	var start := Time.get_ticks_msec()
	var next := 0
	while Time.get_ticks_msec() - start < int(wait * 1000.0):
		await process_frame
		if which == "game" and OS.get_environment("GROOVE") == "1" and node.get("judge") != null:
			node.judge.combo = 20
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
