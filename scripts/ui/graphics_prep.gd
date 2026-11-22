class_name GraphicsPrep
extends Control
## (Nov 20, Rauel: design/graphics-mode-nov20.md, Q17-Q30) The "Preparing
## graphics..." screen. Vulkan stuttered through Rauel's first three races
## while the graphics chip prepared each new look (shader pipelines); once
## prepared they're saved and it ran perfectly. So on the first launch, and
## again after a new build, a driver change or a Graphics Mode change (Q24),
## this screen draws every racing track, every car and the item looks in a
## hidden view while the cast goes by (their victory art, a slow slide and
## fade, name and car, Q22/Q23/Q26/Q27; their own pictures since Nov 20), with a thin progress bar (Q28) and
## music (Q25/Q29). No skip (Q30). Then the main menu.
## Each race's start also prepares its own track (TrackPrep) for anything
## missed here.

const SCENE := "res://scenes/graphics_prep.tscn"
const MENU := "res://scenes/menu.tscn"
const STATE := "user://graphics_state.cfg"
const SLIDE := 2.5            # seconds per driver
const VIEW := Vector2i(960, 540)
const SPOTS := 10             # camera spots along each track
const SETTLE_MAX := 3.0       # longest wait for the chip to finish a track
## (Nov 20, Rauel: the Galaxy A16 froze near the end, on the cars) Limits:
## a step (a track, a group of cars, the items) gets STEP_MAX, the whole
## screen TOTAL_MAX; a step over NOTE_AFTER shows a small note under the bar.
## The cars go in groups of CAR_GROUP, loaded in the background, each group
## removed before the next. On Android a prep that didn't finish last time
## (froze or closed) is skipped once for this build (see needed()).
const STEP_MAX := 20.0
const TOTAL_MAX := 300.0
const NOTE_AFTER := 8.0
const CAR_GROUP := 4
## Music while it works: Rauel's loop when it's in the game, else the menu's.
const SONG := "all_roads_back_home"

var _steps: Array = []        # [{kind, id}]
var _step := -1
var _phase := ""
var _vp: SubViewport
var _cam: Camera3D
var _world: Node3D
var _spots: Array = []
var _spot := 0
var _frames := 0
var _settle := 0.0
var _last_count := -1
var _still := 0
var _quiet := 0
var _loading := ""
var _t0 := 0
var _bar: ColorRect
var _bar_back: ColorRect
var _pics: Array[TextureRect] = []
var _cap: Label
var _cast: Array = []
var _slide_i := -1
var _slide_t := 0.0
var _done := false
var _step_t := 0.0
var _step_t0 := 0
var _total_t := 0.0
var _note: Label
var _gap := 0                 # frames to wait after freeing a world
var _car_paths: Array = []    # this car group's models, loading


## Whether the screen should run now (Q24).
static func needed() -> bool:
	if DisplayServer.get_name() == "headless" or OS.has_environment("NO_PREP"):
		return false
	var cfg := ConfigFile.new()
	cfg.load(STATE)
	var k := key()
	if str(cfg.get_value("prep", "key", "")) == k:
		return false
	# (Nov 20, Android only) Started for this build last time and never
	# finished (it froze, or the app closed): skip it this build.
	if (OS.get_name() == "Android" or OS.has_environment("PREP_AS_ANDROID")) and str(cfg.get_value("prep", "started", "")) == k:
		print("Overscale RC: graphics prep didn't finish last time; skipped for this build")
		_save_key()
		return false
	return true


## What the saved shaders depend on: this build (its file's time), the
## graphics card and driver, and the mode.
static func key() -> String:
	var exe := OS.get_executable_path()
	var built := FileAccess.get_modified_time(exe) if FileAccess.file_exists(exe) else 0
	var drv := OS.get_video_adapter_driver_info()
	var stamp := str(ProjectSettings.get_setting("application/config/build_stamp", ""))   # (Android builds)
	return "%s|%s|%d|%s|%s|%s|%s" % [Edition.version(), "demo" if Edition.is_demo() else "ea", built,
		RenderingServer.get_video_adapter_name(), " ".join(drv), GraphicsMode.running(), stamp]


static func _mark_started() -> void:
	var cfg := ConfigFile.new()
	cfg.load(STATE)
	cfg.set_value("prep", "started", key())
	cfg.save(STATE)


static func _save_key() -> void:
	var cfg := ConfigFile.new()
	cfg.load(STATE)
	cfg.set_value("prep", "key", key())
	cfg.save(STATE)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_t0 = Time.get_ticks_msec()
	_mark_started()
	_build_ui()
	_build_view()
	for t in TrackCatalog.TRACKS:
		if TrackCatalog.is_built(t) and Edition.track_allowed(str(t.id)):
			_steps.append({"kind": "track", "id": str(t.id)})
	var models: Array = []
	for c: Dictionary in Garage.CARS:
		if ResourceLoader.exists(str(c.model)):
			models.append(str(c.model))
	for i in range(0, models.size(), CAR_GROUP):
		_steps.append({"kind": "cars", "id": "cars %d-%d" % [i + 1, mini(i + CAR_GROUP, models.size())] if i + 1 < models.size() else "car %d" % models.size(), "models": models.slice(i, i + CAR_GROUP)})
	_steps.append({"kind": "items", "id": "items"})
	var music := get_node_or_null("/root/Music")
	if music:
		music.play_track(SONG if Music.TRACKS.has(SONG) else "menu")
	_next_step()


# ------------------------------------------------------------------ screen


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	for i in 2:
		var p := TextureRect.new()
		p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		p.size = Vector2(1100, 640)
		p.position = Vector2(250, 60)
		p.modulate.a = 0.0
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(p)
		_pics.append(p)
	_cap = PRUI.label(self, "", 34, "heavy", PRUI.AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	_cap.position = Vector2(0, 712)
	_cap.size = Vector2(1600, 48)
	_cap.modulate.a = 0.0
	var msg := PRUI.label(self, "Preparing graphics...", 22, "medium", Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_CENTER)
	msg.position = Vector2(0, 800)
	msg.size = Vector2(1600, 32)
	_bar_back = ColorRect.new()
	_bar_back.color = Color(1, 1, 1, 0.15)
	_bar_back.position = Vector2(500, 842)
	_bar_back.size = Vector2(600, 4)
	add_child(_bar_back)
	_bar = ColorRect.new()
	_bar.color = PRUI.AMBER
	_bar.position = _bar_back.position
	_bar.size = Vector2(0, 4)
	add_child(_bar)
	_note = PRUI.label(self, "This device needs a little longer...", 18, "medium", Color(1, 1, 1, 0.55), HORIZONTAL_ALIGNMENT_CENTER)
	_note.position = Vector2(0, 856)
	_note.size = Vector2(1600, 26)
	_note.visible = false
	for d in Roster.DRIVERS:
		# (Nov 20, Rauel) The screen's own pictures (assets/ui/prep), the
		# victory art if one's missing.
		var pic := "res://assets/ui/prep/%s.jpg" % str(d.id)
		var tex: Texture2D = load(pic) if ResourceLoader.exists(pic) else Roster.art(d, "victory")
		if tex:
			_cast.append({"tex": tex, "text": _caption(d)})


static func _caption(d: Dictionary) -> String:
	var name := Roster.full_name(d)
	var cars: Array = d.get("cars", [])
	if cars.is_empty():
		return name
	var c := Garage.car(str(cars[0]))
	return name if c.is_empty() else "%s — %s" % [name, str(c.get("name", ""))]


func _slide(delta: float) -> void:
	if _cast.is_empty():
		return
	_slide_t -= delta
	if _slide_t > 0.0:
		return
	_slide_t = SLIDE
	_slide_i = (_slide_i + 1) % _cast.size()
	var c: Dictionary = _cast[_slide_i]
	var inn := _pics[_slide_i % 2]
	var out := _pics[(_slide_i + 1) % 2]
	inn.texture = c.tex
	inn.position = Vector2(280, 60)
	inn.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(inn, "modulate:a", 1.0, 0.6)
	tw.tween_property(inn, "position:x", 220.0, SLIDE + 0.6)
	tw.tween_property(out, "modulate:a", 0.0, 0.6)
	_cap.text = str(c.text)
	_cap.modulate.a = 0.0
	create_tween().tween_property(_cap, "modulate:a", 1.0, 0.6)


# ------------------------------------------------------------------ work


func _build_view() -> void:
	_vp = SubViewport.new()
	_vp.size = VIEW
	_vp.own_world_3d = true
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	# The same drawing settings as the game's screen, so the prepared looks
	# are the ones a race uses.
	var root := get_tree().root
	_vp.msaa_3d = root.msaa_3d
	_vp.screen_space_aa = root.screen_space_aa
	_vp.use_taa = root.use_taa
	_vp.use_debanding = root.use_debanding
	_vp.use_hdr_2d = root.use_hdr_2d
	_vp.scaling_3d_mode = root.scaling_3d_mode
	_vp.audio_listener_enable_3d = false
	add_child(_vp)
	_cam = Camera3D.new()
	_cam.far = 2000.0
	_vp.add_child(_cam)
	_cam.current = true


func _process(delta: float) -> void:
	_slide(delta)
	_mute()
	if _done:
		return
	# (Real time, not frames: a phone that stalls for a while in one frame
	# still counts it.)
	var now := Time.get_ticks_msec()
	_total_t = (now - _t0) / 1000.0
	_step_t = (now - _step_t0) / 1000.0
	if _total_t >= TOTAL_MAX:
		print("Overscale RC: graphics prep hit its %d s limit at step %d/%d" % [int(TOTAL_MAX), _step + 1, _steps.size()])
		_finish()
		return
	_note.visible = _step_t >= NOTE_AFTER
	if _step_t >= STEP_MAX and _phase != "gap":
		print("Overscale RC: prep step %d/%d (%s) over %d s, moving on" % [_step + 1, _steps.size(), _step_name(), int(STEP_MAX)])
		_next_step()
		return
	match _phase:
		"gap":
			_gap -= 1
			if _gap <= 0:
				_begin_step()
		"load":
			_poll_load()
		"cars_load":
			_poll_cars()
		"spots":
			_frames += 1
			if _frames >= 2:
				_frames = 0
				_spot += 1
				if _spot >= _spots.size():
					_phase = "settle"
					_settle = 0.0
					_last_count = -1
				else:
					_aim(_spots[_spot])
		"settle":
			# Wait until the chip has stopped preparing new looks.
			_settle += delta
			var n := _compiles()
			_still = _still + 1 if n == _last_count else 0
			_last_count = n
			if _still >= 10 or _settle >= SETTLE_MAX:
				_next_step()


func _compiles() -> int:
	var n := 0
	for k in [RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_CANVAS, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_MESH,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SURFACE, RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_DRAW,
			RenderingServer.RENDERING_INFO_PIPELINE_COMPILATIONS_SPECIALIZATION]:
		n += RenderingServer.get_rendering_info(k)
	return n


func _step_name() -> String:
	return str(_steps[_step].id) if _step >= 0 and _step < _steps.size() else ""


func _next_step() -> void:
	if _step >= 0 and _step < _steps.size():
		print("Overscale RC: prep step %d/%d (%s) %.1f s" % [_step + 1, _steps.size(), _step_name(), _step_t])
	_step += 1
	_step_t = 0.0
	_step_t0 = Time.get_ticks_msec()
	_note.visible = false
	_bar.size.x = _bar_back.size.x * float(_step) / float(maxi(_steps.size(), 1))
	if _step >= _steps.size():
		if _world:
			_world.queue_free()
			_world = null
		_finish()
		return
	# The last world's gone before the next one loads (a frame between).
	if _world:
		_world.queue_free()
		_world = null
		_phase = "gap"
		_gap = 2
		return
	_begin_step()


func _begin_step() -> void:
	_step_t = 0.0
	_step_t0 = Time.get_ticks_msec()
	var s: Dictionary = _steps[_step]
	if s.kind == "track":
		_loading = "res://scenes/tracks/%s.tscn" % s.id
		if ResourceLoader.load_threaded_request(_loading, "PackedScene", true) != OK:
			_phase = ""
			_next_step.call_deferred()
			return
		_phase = "load"
	elif s.kind == "cars":
		_car_paths = []
		for m in s.models:
			if ResourceLoader.load_threaded_request(str(m), "PackedScene", true) == OK:
				_car_paths.append(str(m))
		_phase = "cars_load"
	else:
		_build_items()
		_start_spots()


func _poll_load() -> void:
	var st := ResourceLoader.load_threaded_get_status(_loading)
	if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		return
	_phase = ""
	if st != ResourceLoader.THREAD_LOAD_LOADED:
		_next_step()
		return
	var packed := ResourceLoader.load_threaded_get(_loading) as PackedScene
	var id := str(_steps[_step].id)
	_world = RhythmStage.build_world({"kind": "track", "id": id, "scene": _loading}, packed)
	if _world == null:
		_next_step()
		return
	_vp.add_child(_world)
	RaceReplay._ensure_bus(RaceReplay.BUS_HIDDEN, true)
	_quiet = 60
	# Spots along the longest route in the track, looking ahead along it.
	var best: Path3D = null
	for p: Path3D in _world.find_children("*", "Path3D", true, false):
		if p.curve and (best == null or p.curve.get_baked_length() > best.curve.get_baked_length()):
			best = p
	_spots.clear()
	if best:
		var len := best.curve.get_baked_length()
		for i in SPOTS:
			var a := best.to_global(best.curve.sample_baked(len * float(i) / SPOTS))
			var b := best.to_global(best.curve.sample_baked(fmod(len * (float(i) + 0.3) / SPOTS, len)))
			_spots.append([a + Vector3.UP * 1.2, b])
	else:
		_spots.append([Vector3(0, 30, 40), Vector3.ZERO])
	_start_spots()


func _start_spots() -> void:
	_spot = 0
	_frames = 0
	_phase = "spots"
	_aim(_spots[0])


func _aim(s: Array) -> void:
	_cam.global_position = s[0]
	if (s[1] - s[0]).length() > 0.01:
		_cam.look_at(s[1], Vector3.UP)


## A little lit stage of its own: a sun and a lamp (both with shadows) and
## a floor, as the cars and the items are drawn in a race.
func _stage() -> void:
	_world = Node3D.new()
	_vp.add_child(_world)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.2, 0.2, 0.25)
	_world.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.rotation_degrees = Vector3(-50, 30, 0)
	_world.add_child(sun)
	var lamp := OmniLight3D.new()
	lamp.shadow_enabled = true
	lamp.omni_range = 20.0
	lamp.position = Vector3(0, 3, 2)
	_world.add_child(lamp)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(60, 60)
	ground.mesh = plane
	_world.add_child(ground)


## This group's cars, once they're loaded in the background.
func _poll_cars() -> void:
	for m in _car_paths:
		if ResourceLoader.load_threaded_get_status(str(m)) == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
	_phase = ""
	_stage()
	var i := 0
	for m in _car_paths:
		if ResourceLoader.load_threaded_get_status(str(m)) != ResourceLoader.THREAD_LOAD_LOADED:
			continue
		var scene := ResourceLoader.load_threaded_get(str(m)) as PackedScene
		var car := scene.instantiate() as Node3D if scene else null
		if car == null:
			continue
		_world.add_child(car)
		car.position = Vector3(float(i) * 1.4 - 2.1, 0.0, 0.0)
		i += 1
	_car_paths = []
	_spots = [[Vector3(0, 2.5, 5), Vector3(0, 0, -1)], [Vector3(-5, 1.5, 1), Vector3(0, 0, 0)], [Vector3(5, 1.5, -3), Vector3(0, 0, 0)]]
	_start_spots()


## The item looks (RaceWarmup) on the stage.
func _build_items() -> void:
	_stage()
	_spots = [[Vector3(0, 2.5, 5), Vector3(0, 0, -2)]]
	_cam.global_position = _spots[0][0]
	_world.add_child(RaceWarmup.new())


func _mute() -> void:
	if _quiet <= 0 or _world == null:
		return
	_quiet -= 1
	for p in _world.find_children("*", "AudioStreamPlayer3D", true, false):
		(p as AudioStreamPlayer3D).bus = RaceReplay.BUS_HIDDEN
	for p in _world.find_children("*", "AudioStreamPlayer", true, false):
		(p as AudioStreamPlayer).bus = RaceReplay.BUS_HIDDEN


func _finish() -> void:
	_done = true
	_save_key()
	print("Overscale RC: prepared graphics in %.1f s (%d steps, %d pipelines)" % [(Time.get_ticks_msec() - _t0) / 1000.0, _steps.size(), _compiles()])
	var fade := ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fade)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 1.0, 0.6)
	tw.tween_callback(func(): get_tree().change_scene_to_file(SaveScreen.after_boot()))   # (Nov 22: the save screen when no save is loaded, Q5)
