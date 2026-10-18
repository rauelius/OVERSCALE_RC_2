extends SceneTree
## Watching the others race (Oct 18, RaceSpectate): an offline race where
## the spectator cameras start a few seconds in, on the AI racers (your car
## sits on the grid), so the shots can be seen without two computers.
## Saves a picture every 2 s of race time for 26 s and prints the cameras
## used. Needs a renderer; run at a fixed frame rate:
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --fixed-fps 30 \
##     --rendering-method gl_compatibility -s res://tools/tests/spectate_shots.gd
## env: OUT (folder, default /tmp/spectate), TRACK (default backyard_canyon).
var main: Node
var rm: RaceManager
var spec: RaceSpectate
var out := ""
var t := 0.0
var started := -1.0
var next_shot := 0.0
var n := 0


func _initialize() -> void:
	RaceSetup.mode = "race"
	OS.set_environment("INTRO", "0")
	OS.set_environment("NO_REPLAY", "1")
	out = OS.get_environment("OUT") if OS.get_environment("OUT") != "" else "/tmp/spectate"
	DirAccess.make_dir_recursive_absolute(out)
	var track := OS.get_environment("TRACK") if OS.get_environment("TRACK") != "" else "backyard_canyon"
	main = load("res://scenes/tracks/%s.tscn" % track).instantiate()
	main.get_node("RaceManager").set("laps", 2)
	root.add_child(main)
	rm = main.get_node("RaceManager")


func _process(delta: float) -> bool:
	if rm.state != RaceManager.State.RACING:
		return false
	t += delta
	if spec == null and t > 3.0:
		spec = RaceSpectate.new()
		rm.add_child(spec)
		spec.start(rm, main, rm.car.input_prefix)
		started = t
		next_shot = t + 0.5
	if spec and t >= next_shot:
		next_shot += 2.0
		n += 1
		root.get_texture().get_image().save_png(out.path_join("watch_%02d.png" % n))
	if started > 0.0 and t - started > 26.0:
		print("SPECTATE_SHOTS active=%s saved=%d cameras=%s" % [spec.active, n, spec.shots_used])
		return true
	return false
