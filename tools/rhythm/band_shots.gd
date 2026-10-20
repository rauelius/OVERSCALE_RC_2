extends SceneTree
## Music Mode's band on its own (Oct 18): plays a scripted run (walk on,
## strum, an accent, a miss, a streak jump, boost and solo, the win) over a
## background picture on a fake 120 BPM clock, saving one PNG per 1/15 s of
## song time. Needs a renderer:
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . \
##     --rendering-method gl_compatibility -s res://tools/rhythm/band_shots.gd
## env: OUT (folder, default /tmp/band), BG (a 1600 x 900 picture behind),
## BAND (comma ids in the order guitar, bass, drums, mic; default the first
## four with pixel sets). EVERY (save every Nth frame, default 1).
const DT := 1.0 / 15.0
const END := 13.0


func _init() -> void:
	await process_frame
	var out := OS.get_environment("OUT") if OS.has_environment("OUT") else "/tmp/band"
	DirAccess.make_dir_recursive_absolute(out)
	root.size = Vector2i(1600, 900)
	var ui := Control.new()
	ui.size = Vector2(1600, 900)
	root.add_child(ui)
	if OS.has_environment("BG"):
		var bg := TextureRect.new()
		bg.texture = ImageTexture.create_from_image(Image.load_from_file(OS.get_environment("BG")))
		bg.size = Vector2(1600, 900)
		ui.add_child(bg)
	var chart := RhythmChart.new()
	chart.bpm = 120.0
	chart.first_beat = 0.0
	var notes: Array[Dictionary] = []
	for i in 40:
		notes.append({"t": 0.5 + i * 0.25, "lane": i % 5})
	chart.notes = notes
	var band := RhythmBand.new()
	var ids: Array = Array(OS.get_environment("BAND").split(",")) if OS.has_environment("BAND") else RhythmBand.players().slice(0, 4)
	band.setup(chart, "", ids)
	ui.add_child(band)
	band.size = Vector2(1600, 900)
	band.count_in()
	var EVERY := int(OS.get_environment("EVERY")) if OS.has_environment("EVERY") else 1
	var t := -2.5
	var k := 0
	while t < END:
		var before := t
		t += DT
		if before < 2.0 and t >= 2.0:
			band.on_hit(10)
		if before < 3.2 and t >= 3.2:
			band.on_miss(3)
		if before < 4.4 and t >= 4.4:
			band.on_hit(25)
		if before < 6.0 and t >= 6.0:
			band.on_boost()
		if before < 10.5 and t >= 10.5:
			band.finish(true)
		band.update(t, DT, t >= 6.0 and t < 10.0)
		await process_frame
		await RenderingServer.frame_post_draw
		if k % EVERY == 0:
			root.get_texture().get_image().save_png(out.path_join("band_%04d.png" % k))
		k += 1
	print("saved %d frames to %s" % [k, out])
	quit()
