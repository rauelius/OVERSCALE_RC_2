extends SceneTree
## Watches the race intro: screenshots at the given seconds (SHOT_AT=1,3,...
## game time), prints when the intro ends and the countdown starts.
## Env: TRACK, PLAYERS (split screen), GP=<cup>, SHOTS (path prefix),
## SKIP_AT (seconds: press A then, to test skipping).
## Run with --fixed-fps 10 to step quickly.
var main: Node
var rm: Node
var t := 0.0
var shots: PackedFloat32Array
var prefix := ""
var _countdown_at := -1.0
var _skipped := false
var _told := false


func _initialize() -> void:
	var pl := root.get_node("Players")
	pl.call("_ready")
	prefix = OS.get_environment("SHOTS")
	for s in OS.get_environment("SHOT_AT").split(",", false):
		shots.append(float(s))
	RaceSetup.mode = "race"
	var track := OS.get_environment("TRACK") if OS.get_environment("TRACK") != "" else "gillette_castle"
	if OS.get_environment("GP") != "":
		GrandPrix.start(int(OS.get_environment("GP")))
		RaceSetup.mode = "grand_prix"
	main = load("res://scenes/tracks/%s.tscn" % track).instantiate()
	root.add_child(main)
	rm = main.get_node("RaceManager")


func _process(delta: float) -> bool:
	t += delta
	while shots.size() > 0 and t >= shots[0]:
		var at := shots[0]
		shots.remove_at(0)
		_shot("%s_%04.1f.png" % [prefix, at])
	if OS.has_environment("SKIP_AT") and not _skipped and t >= float(OS.get_environment("SKIP_AT")):
		_skipped = true
		var e := InputEventKey.new()
		e.keycode = KEY_ENTER
		e.pressed = true
		root.push_input(e)
		print("t=%.1f pressed skip" % t)
	var intro := main.get_node_or_null("RaceIntro")
	if intro and not _told:
		_told = true
		var lg := main.find_child("Logo", true, false) as Sprite3D
		print("flight %s; sign %s" % [intro.get("flight_kind"), ("%.1f m wide, bottom %.1f" % [lg.pixel_size * lg.texture.get_width(), lg.position.y - lg.pixel_size * lg.texture.get_height() * 0.5]) if lg else "none"])
	var st := int(rm.get("state"))
	if st == 0 and _countdown_at < 0.0:
		_countdown_at = t
		var logo := main.find_child("StartLogo", true, false)
		print("t=%.1f countdown starts; logo %s at %s" % [t, logo != null, (logo as Node3D).global_position if logo else Vector3.ZERO])
	if _countdown_at >= 0.0 and t > _countdown_at + 1.0 and shots.is_empty():
		quit()
	if t > 60.0:
		print("timeout, state ", st)
		quit()
	return false


func _shot(path: String) -> void:
	root.get_texture().get_image().save_png(path)
	print("t=%.1f shot %s" % [t, path])
