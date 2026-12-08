extends SceneTree
## Dudleytown's five bench cameras with chosen Ultra extras, for judging the
## look in real Forward+ (software Vulkan is fine for looks, not for speed):
##   UP=ssil,vol,dof,ssr  OUT=name  OUT_DIR=/home/claude/stills  [QUALITY=high] [TRACK=dudleytown]
##   REAL=1 QUALITY=ultra: no hand-made extras; the game's own Ultra path does the work.
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --resolution 960x540 \
##     --rendering-method forward_plus --rendering-driver vulkan -s res://tools/tests/ultra_shots.gd
var main: Node
var cam: Camera3D
var f := 0
var ups: Array = []


func _initialize() -> void:
	ups = Array(OS.get_environment("UP").split(",", false))
	RaceSetup.mode = "time_trial"
	OS.set_environment("INTRO", "0")
	if OS.get_environment("REAL") == "":
		var S := root.get_node("Settings")
		S.set("quality", _quality())
		S.call("apply_graphics")
		_build()


func _quality() -> String:
	return OS.get_environment("QUALITY") if OS.get_environment("QUALITY") != "" else "high"


func _build() -> void:
	var track := OS.get_environment("TRACK") if OS.get_environment("TRACK") != "" else "dudleytown"
	main = (load("res://scenes/tracks/%s.tscn" % track) as PackedScene).instantiate()
	root.add_child(main)
	cam = Camera3D.new()
	cam.far = 4000.0
	main.add_child(cam)
	if OS.get_environment("VIEW") != "":
		# Like the replay and overview cameras: own attributes first, then the track's far blur lent to it.
		cam.attributes = CameraAttributesPractical.new()


func _process(_d: float) -> bool:
	f += 1
	if OS.get_environment("REAL") != "":
		# The way the game does it: quality set and applied with Settings in the tree,
		# then the track comes in and Settings dresses it.
		if f == 1:
			root.get_node("Settings").set("quality", _quality())
			root.get_node("Settings").call("apply_graphics")
			return false
		if f == 2:
			_build()
			return false
		if f == 4 and OS.get_environment("VIEW") != "":
			UltraLook.set_view(self, OS.get_environment("VIEW"))
			UltraLook.lend(self, cam)
	if f == 3 and OS.get_environment("REAL") == "":
		var we := main.find_children("*", "WorldEnvironment", true, false)[0] as WorldEnvironment
		var sun := main.find_children("*", "DirectionalLight3D", true, false)[0] as DirectionalLight3D
		BenchFx.reset(we, sun)
		root.get_node("Settings").call("apply_graphics")
		if ups.size() > 0:
			BenchFx.apply(we, sun, ups)
	for n in main.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	var g := f - 2 if OS.get_environment("REAL") != "" else f
	var k := (g - 6) / 8
	if g >= 6 and k < BenchRunner.CAMS.size():
		var c: Array = BenchRunner.CAMS[k]
		cam.look_at_from_position(c[1], c[2])
		cam.current = true
		if (g - 6) % 8 == 7:
			root.get_texture().get_image().save_png(OS.get_environment("OUT_DIR").path_join("%s_%d.png" % [OS.get_environment("OUT"), k]))
	return g > 6 + BenchRunner.CAMS.size() * 8
