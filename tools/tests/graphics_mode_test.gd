extends SceneTree
## (Nov 20) Graphics Mode, the freeze check on Rauel's real logs, the
## "Preparing graphics" screen and each race's TrackPrep.
## Run: godot --headless -s tools/tests/graphics_mode_test.gd   (MODE=parse|prep|race, default all but race)
const GM := preload("res://scripts/graphics_mode.gd")
var fails := 0
var checks := 0
var mode := OS.get_environment("MODE")
var f := 0
var phase := ""
var t0 := 0
var seen_prep := false

func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
	print(("ok   " if c else "FAIL ") + what)

func _initialize() -> void:
	if mode == "" or mode == "parse":
		_parse()
	if mode == "race":
		phase = "race"
		OS.set_environment("INTRO", "0")
		OS.set_environment("NO_REPLAY", "1")
		RaceSetup.mode = "race"
		change_scene_to_file("res://scenes/tracks/backyard_canyon.tscn")
	elif mode == "" or mode == "prep":
		_safety_net()
		phase = "prep"
		t0 = Time.get_ticks_msec()
		change_scene_to_file("res://scenes/graphics_prep.tscn")
	else:
		_end()

## (Nov 20) Android: a prep started for this build that never finished is
## skipped (and marked done); a new build (another key) runs it again.
func _safety_net() -> void:
	var P := GraphicsPrep
	var keep := FileAccess.get_file_as_string(P.STATE) if FileAccess.file_exists(P.STATE) else ""
	OS.set_environment("PREP_AS_ANDROID", "1")
	var cfg := ConfigFile.new()
	cfg.set_value("prep", "started", P.key())
	cfg.save(P.STATE)
	if DisplayServer.get_name() != "headless":
		ok(not P.needed(), "Android: last prep never finished: skipped this build")
		cfg.load(P.STATE)
		ok(str(cfg.get_value("prep", "key", "")) == P.key(), "...and marked done")
		cfg = ConfigFile.new()
		cfg.set_value("prep", "started", "an older build")
		cfg.save(P.STATE)
		ok(P.needed(), "a new build tries once")
	OS.unset_environment("PREP_AS_ANDROID")
	if keep == "":
		DirAccess.remove_absolute(ProjectSettings.globalize_path(P.STATE))
	else:
		var f2 := FileAccess.open(P.STATE, FileAccess.WRITE)
		f2.store_string(keep)
		f2.close()
	# The prep itself runs from scratch below.
	DirAccess.remove_absolute(ProjectSettings.globalize_path(P.STATE))


func _parse() -> void:
	var v := GM.freeze_in(FileAccess.get_file_as_string("res://tools/tests/data/freeze_vulkan.log"))
	ok(v.get("track", "") == "Merry Wall Hospital" and v.get("mode", "") == "Vulkan", "Vulkan freeze found at Merry Wall Hospital: %s" % v)
	var d := GM.freeze_in(FileAccess.get_file_as_string("res://tools/tests/data/freeze_d3d12.log"))
	ok(d.get("track", "") == "Seagull Crossing" and d.get("mode", "") == "DirectX 12", "DirectX 12 freeze found at Seagull Crossing: %s" % d)
	ok(GM.freeze_in(FileAccess.get_file_as_string("res://tools/tests/data/clean.log")).is_empty(), "a clean log shows no freeze")
	# The pick round-trips through the settings-override file.
	var keep := FileAccess.get_file_as_string(GM.FILE) if FileAccess.file_exists(GM.FILE) else ""
	GM.choose(GM.D3D12)
	ok(GM.chosen() == GM.D3D12, "DirectX 12 saved")
	var text := FileAccess.get_file_as_string(GM.FILE)
	ok(text.contains("[rendering]") and text.contains('rendering_device/driver.windows="d3d12"'), "override file has the engine's key")
	GM.choose(GM.VULKAN)
	ok(GM.chosen() == GM.VULKAN, "Vulkan saved")
	if keep == "":
		DirAccess.remove_absolute(ProjectSettings.globalize_path(GM.FILE))
	ok(str(ProjectSettings.get_setting("application/config/project_settings_override")) == GM.FILE, "project reads the override file")
	ok(str(ProjectSettings.get_setting("rendering/rendering_device/driver.windows")) == "vulkan", "Windows default is Vulkan")
	ok(not GM.choosable(), "no Graphics Mode option off Windows")
	var dq: String = preload("res://scripts/settings.gd").default_quality()
	ok(dq == ("medium" if OS.get_name() == "Windows" else "high"), "default quality here: %s" % dq)

func _process(_d: float) -> bool:
	f += 1
	if phase == "prep":
		if current_scene and current_scene.name == "GraphicsPrep":
			seen_prep = true
			var p = current_scene
			if f % 120 == 0:
				print("  step %d/%d" % [p._step + 1, p._steps.size()])
		elif seen_prep and current_scene and current_scene.name != "GraphicsPrep":
			var secs := (Time.get_ticks_msec() - t0) / 1000.0
			ok(true, "prep screen finished and left for %s in %.1f s" % [current_scene.name, secs])
			var cfg := ConfigFile.new()
			cfg.load(GraphicsPrep.STATE)
			ok(str(cfg.get_value("prep", "key", "")) == GraphicsPrep.key(), "prep key saved (won't run again)")
			_end()
		elif Time.get_ticks_msec() - t0 > 600000:
			ok(false, "prep screen never finished (scene: %s)" % (current_scene.name if current_scene else "none"))
			_end()
	elif phase == "race":
		var tp := current_scene.get_node_or_null("TrackPrep") if current_scene else null
		if tp and not seen_prep:
			seen_prep = true
			t0 = f
			ok(tp.get("_spots").size() == TrackPrep.SPOTS, "TrackPrep has %d spots on the route" % TrackPrep.SPOTS)
		if seen_prep and tp == null:
			ok(f - t0 <= int(TrackPrep.LIMIT * 60) + 5, "TrackPrep done in %d frames (limit %d)" % [f - t0, int(TrackPrep.LIMIT * 60)])
			_end()
		elif f > 900:
			ok(false, "TrackPrep never appeared or never ended")
			_end()
	return false

func _end() -> void:
	print("%s: %d checks, %d failed" % ["PASS" if fails == 0 else "FAIL", checks, fails])
	quit(1 if fails else 0)
