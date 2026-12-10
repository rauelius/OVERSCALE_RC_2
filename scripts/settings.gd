extends Node
## Player settings: volume levels and button mapping. Registered as the
## autoload "Settings". Loads from user://settings.cfg at startup and applies
## right away; the Settings menu (settings_menu.gd) changes and saves them.

const FILE := "user://settings.cfg"

## Volume sliders: setting name -> audio bus.
## ("Voice": the Connecticut Tour's Shen and Eliza; TourVoice makes the bus
## when a tour level starts and applies this then. Out Oct 15 with the first
## recordings, back Oct 22 with Rauel's new ones.)
const VOLUMES := {"master": "Master", "music": "Music", "sfx": "SFX", "ambience": "Ambience", "voice": "Voice"}
const VOLUME_LABELS := {"master": "Master", "music": "Music", "sfx": "Sound effects", "ambience": "Ambience (crowd, wind)", "voice": "Voices (Connecticut Tour)"}

## Actions you can remap, in menu order, with their labels.
const ACTIONS := [
	["accelerate", "Drive"],
	["brake", "Brake / reverse"],
	["steer_left", "Steer left"],
	["steer_right", "Steer right"],
	["drift", "Drift (tap in the air: slam)"],
	["boost", "Boost"],
	["jump", "Jump (again in the air: hover)"],
	["use_item", "Use item"],
	["use_item_alt", "Use item (second button, racing)"],
	["aim_back", "Fire backward (hold)"],
	["aim_ahead", "Throw ahead (hold: balloon, gum drop)"],
	["pitch_down", "Flip forward (in the air)"],
	["pitch_up", "Flip backward (in the air)"],
	["dump_item", "Drop item (throw it away)"],
	["item_prev", "Item: pick the box to the left"],
	["item_next", "Item: pick the box to the right"],
	["reset", "Reset to the track"],
	["look_back", "Look back (hold)"],
	["cam_left", "Camera: swing left"],
	["cam_right", "Camera: swing right"],
	["pause", "Pause"],
]

const PAD_BUTTONS := {
	JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
	JOY_BUTTON_BACK: "Back", JOY_BUTTON_GUIDE: "Guide", JOY_BUTTON_START: "Start",
	JOY_BUTTON_LEFT_STICK: "Left stick click", JOY_BUTTON_RIGHT_STICK: "Right stick click",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_DPAD_UP: "D-pad up", JOY_BUTTON_DPAD_DOWN: "D-pad down",
	JOY_BUTTON_DPAD_LEFT: "D-pad left", JOY_BUTTON_DPAD_RIGHT: "D-pad right",
}

## 0..100 for each slider.
var volume := {"master": 100.0, "music": 100.0, "sfx": 100.0, "ambience": 100.0, "voice": 100.0}
## The race announcer ("3, 2, 1, go!", "you win"). "off", "male" or "female".
var announcer := "male"
## Basher Park's camera when you flip: "watch" (it stays upright and you see
## the car flip) or "follow" (it turns over with the car).
var basher_cam := "watch"
## (Nov 17, Rauel) The race camera: "close" (the default: nearer the car,
## with a slight fisheye for more sense of speed) or "classic" (the old one).
var race_cam := "close"
## Graphics (Oct 9, Rauel: a mode for laptops). "low", "medium", "high";
## "phone" (Nov 16) on Android, where it is the default; (Nov 17) offered on
## PC too as "Phone-Class", for low-end computers.
var quality := default_quality()
## 50..100: the 3D is drawn at this % of the window and scaled up (FSR).
var render_scale := 100.0
## "windowed", "borderless" (borderless full screen), "fullscreen" (exclusive).
var window_mode := "windowed"
var vsync := true
## (Nov 29) The sound mix's version: 2 = effects and ambience 8 dB lower at
## 100% (older saves get those two sliders back at 100% once).
const MIX_VERSION := 2
## (Nov 29, Rauel) Controller rumble (the first one: mega-boost). On to start.
var rumble := true
## (Dec 1, Rauel Q15/Q39) Screen shake (mega-boost's jet shake). On to start.
var screen_shake := true
## (Nov 16, Rauel: "a stable and smooth 30fps on Android to check it out")
## 60: up to 60 frames a second (on phones capped at 60). 30: a steady 30
## frames and 30 physics steps a second (physics interpolation keeps the
## motion smooth; it can change how the cars feel). In Settings on Android
## and (Nov 17) PC ("Normal" there: as fast as the screen allows).
var frame_cap := 60
## (Nov 17, Rauel) The frame-rate readout in the corner, switched in
## Settings on every version; off to start. `-- --perf` shows it on PC too.
var perf_info := false
## (Dec 8, Rauel) "Dudleytown extras": the falling leaves, the stone photo and
## the pine cards the SuperTuxKart pass added. On to start; used from the next race.
var track_effects := true
var _perf: Node = null
const QUALITY := {
	"low": {"scale": 0.7, "shadow_atlas": 2048, "splits": 2, "omni_shadows": false, "ssao": false, "glow": false, "lod": 4.0, "msaa": 0},
	"medium": {"scale": 0.85, "shadow_atlas": 4096, "splits": 4, "omni_shadows": false, "ssao": false, "glow": true, "lod": 2.0, "msaa": 0},
	"high": {"scale": 1.0, "shadow_atlas": 8192, "splits": 4, "omni_shadows": true, "ssao": true, "glow": true, "lod": 1.0, "msaa": 0},
	# (Dec 8, Rauel: "up the bar") Ultra: High, plus the extra looks (bounced
	# light and stronger ambient occlusion, volumetric sun shafts, a soft far
	# blur) on the tracks set up for it (starting with Dudleytown; the others
	# are High). PC only, never the default, never in the Demo or in
	# compatibility mode; nothing automatic for weak cards (Settings says so).
	# Anti-aliasing is the project's MSAA 4x on every PC quality, as before.
	"ultra": {"scale": 1.0, "shadow_atlas": 8192, "splits": 4, "omni_shadows": true, "ssao": true, "glow": true, "lod": 1.0, "msaa": 0, "ultra": true},
	# (Nov 16, Rauel: the Android Demo at 15-20 fps on a Galaxy A54, Racing
	# worst.) No sun shadows; lamps fade out past light_fade metres; the
	# cameras draw out to `far` metres; distant detail drops sooner; plain
	# upscaling (FSR costs a pass on phones). The default on Android; on PC
	# it's "Phone-Class" in Settings (Nov 17).
	# scenery_range (Nov 16): small still scenery (props, bushes, tree
	# clusters, signs under 16 m) stops drawing past this many times its
	# size (40-250 m); cars, pickups, shots and buildings are never cut.
	"phone": {"scale": 0.6, "shadow_atlas": 1024, "splits": 2, "sun_shadows": false, "omni_shadows": false, "ssao": false, "glow": false, "lod": 8.0, "msaa": 0, "light_fade": 40.0, "far": 400.0, "scenery_range": 25.0},
	# (Nov 19, Rauel) "Entry Phone", below Phone-Class, for phones with
	# little memory (the Android default under 4 GB). 3D at 50%, out to
	# 250 m, small scenery at 15x its size; lamps glow but light nothing,
	# half the particles; scattered plants about 20% (ScatterMesh), no
	# parked cars or crowds, and (EntryTrim) the decoration cars can't
	# reach goes. Starts at a steady 30 frames (players can change it).
	"entry": {"scale": 0.5, "shadow_atlas": 1024, "splits": 2, "sun_shadows": false, "omni_shadows": false, "ssao": false, "glow": false, "lod": 12.0, "msaa": 0, "light_fade": 40.0, "far": 250.0, "scenery_range": 15.0, "no_lamps": true, "particles": 0.5, "entry": true},
}
## (Nov 19) Phones' memory line for Entry Phone: reported memory under this
## many bytes. Phones sold as "4 GB" report about 3.6-3.8 GB, so 3.5 GB means
## phones sold with under 4 GB (3 GB and less).
const ENTRY_RAM := 3.5 * 1024.0 * 1024.0 * 1024.0


## (Dec 8) Ultra is offered on PC Early Access in the normal renderer only:
## not on phones, not in the Demo, not in compatibility mode (it has no
## bounced light, volumetric fog or screen-space reflections).
static func ultra_allowed() -> bool:
	return not OS.has_feature("mobile") and not Edition.is_demo() \
		and RenderingServer.get_current_rendering_method() != "gl_compatibility"


## A saved quality this build can't offer (Ultra after a switch to compatibility
## mode, the Demo or a phone) becomes High.
static func usable_quality(q: String) -> String:
	if q == "ultra" and not ultra_allowed():
		return "high"
	return q


## The quality a new player starts on: high on PC; on Android Phone-Class,
## or Entry Phone with little memory (Nov 19, Rauel).
## (Nov 20, Rauel Q31/Q33) Medium on Windows for new players (a saved
## Quality is kept): on his 7900 GRE the card froze on High.
static func default_quality() -> String:
	if OS.get_name() == "Windows":
		return "medium"
	if not OS.has_feature("mobile"):
		return "high"
	var ram := float(OS.get_memory_info().get("physical", 0))
	# (Dec 1 evening, Rauel) Older chips no longer start on Entry: Phone-Class
	# now has their light, short road too (RoadPath.lite_road()).
	return "entry" if ram > 0.0 and ram < ENTRY_RAM else "phone"


## (Dec 1, Rauel Q2/Q5) Android phones with an older graphics chip get the
## light, short road on Entry and Phone-Class: Mali-G71/G72/G76/G77 and the Mali-T ones,
## Adreno 6xx and older (the Galaxy S20 has a Mali-G77 or an Adreno 650).
## Newer chips (the A54's Mali-G68, Adreno 7xx) stay as they were. Android
## only: the PC never asks.
static func older_gpu() -> bool:
	if not OS.has_feature("android"):
		return false
	var chip := RenderingServer.get_video_adapter_name()
	var rx := RegEx.create_from_string("Mali-(T\\d+|G7[1267])\\b|Adreno[^0-9]*[1-6]\\d\\d\\b")
	return rx.search(chip) != null


## Phone-Class or Entry Phone (the checks the two share).
func phoneish() -> bool:
	return quality == "phone" or quality == "entry"


func entry() -> bool:
	return quality == "entry"


func announcer_on() -> bool:
	return announcer != "off"
var _bus_base_db := {}   # each bus's own level from the project (100% = this)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for key in VOLUMES:
		var i := AudioServer.get_bus_index(VOLUMES[key])
		_bus_base_db[key] = AudioServer.get_bus_volume_db(i) if i >= 0 else 0.0
	load_settings()
	TextFloor.install(get_tree())   # (Nov 24: readable menu text on phones)
	GraphicsMode.startup()   # (Nov 20: the mode, why, and last session's freeze)
	if "--perf" in OS.get_cmdline_user_args():
		perf_info = true
	apply_perf_info()
	# Graphics bits that live on nodes (environments, lights): set as each
	# scene's nodes come in.
	get_tree().node_added.connect(_on_node_added)


## (Nov 27, Rauel: "the mouse cursor is still on the screen when I'm using a
## controller ... if it's in an area that could highlight stuff it's still
## there") A controller or the keyboard hides the cursor and parks it in the
## window's top-right corner, so it can't sit over a button and light it up;
## moving or clicking the mouse brings it back where it was.
var _mouse_parked := false
var _mouse_was := Vector2.ZERO
var _parked_frame := 0


func _input(event: InputEvent) -> void:
	if OS.has_feature("mobile"):
		return
	var pad_or_key := event is InputEventJoypadButton and event.is_pressed() \
		or event is InputEventKey and event.is_pressed() \
		or event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.5
	if pad_or_key:
		if not _mouse_parked:
			_mouse_parked = true
			_parked_frame = Engine.get_process_frames()
			var vp := get_viewport()
			_mouse_was = vp.get_mouse_position()
			Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
			vp.warp_mouse(Vector2(vp.get_visible_rect().size.x - 1.0, 0.0))
		return
	if not _mouse_parked:
		return
	# (The park itself sends a mouse move: ignore the next few frames.)
	if Engine.get_process_frames() - _parked_frame < 3:
		return
	var moved := event is InputEventMouseMotion and (event as InputEventMouseMotion).relative.length() > 2.0
	if moved or event is InputEventMouseButton and event.is_pressed():
		_mouse_parked = false
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_viewport().warp_mouse(_mouse_was + ((event as InputEventMouseMotion).relative if moved else Vector2.ZERO))


func load_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(FILE)
	for key in volume:
		volume[key] = clampf(float(cfg.get_value("audio", key, volume[key])), 0.0, 100.0)
	# (Nov 29, Rauel: the music was too quiet; he kept effects and ambience at
	# 35-40%.) Their 100% is now 8 dB lower (default_bus_layout.tres), so
	# older saves start again from 100% once.
	if int(cfg.get_value("audio", "mix_version", 1)) < MIX_VERSION:
		volume["sfx"] = 100.0
		volume["ambience"] = 100.0
	apply_volumes()
	rumble = bool(cfg.get_value("controls_extra", "rumble", rumble))
	screen_shake = bool(cfg.get_value("controls_extra", "screen_shake", screen_shake))
	announcer = str(cfg.get_value("audio", "announcer", announcer))
	basher_cam = str(cfg.get_value("gameplay", "basher_cam", basher_cam))
	race_cam = "classic" if str(cfg.get_value("gameplay", "race_cam", race_cam)) == "classic" else "close"
	quality = str(cfg.get_value("graphics", "quality", quality))
	if not QUALITY.has(quality):
		quality = default_quality()
	quality = usable_quality(quality)
	# (Dec 1 evening, Rauel Q6) An older-chip phone the game moved to Entry
	# earlier today (older_gpu_moved) goes back to Phone-Class once, now that
	# Phone-Class has the light road on those chips; later picks are kept.
	# Low-memory phones stay on Entry. Android only.
	var back := bool(cfg.get_value("graphics", "older_gpu_phone", false))
	if not back and older_gpu():
		cfg.set_value("graphics", "older_gpu_phone", true)
		var ram := float(OS.get_memory_info().get("physical", 0))
		if quality == "entry" and bool(cfg.get_value("graphics", "older_gpu_moved", false)) and not (ram > 0.0 and ram < ENTRY_RAM):
			quality = "phone"
			cfg.set_value("graphics", "frame_cap", 60)
			cfg.set_value("graphics", "quality", quality)
		cfg.save(FILE)
	render_scale = clampf(float(cfg.get_value("graphics", "render_scale", render_scale)), 50.0, 100.0)
	window_mode = str(cfg.get_value("graphics", "window_mode", window_mode))
	vsync = bool(cfg.get_value("graphics", "vsync", vsync))
	# (Nov 19) Entry Phone starts at a steady 30.
	frame_cap = 30 if int(cfg.get_value("graphics", "frame_cap", 30 if quality == "entry" else frame_cap)) == 30 else 60
	perf_info = bool(cfg.get_value("graphics", "perf_info", perf_info))
	track_effects = bool(cfg.get_value("graphics", "track_effects", track_effects))
	apply_frame_rate()
	apply_graphics()
	if cfg.has_section("controls"):
		for action in cfg.get_section_keys("controls"):
			if InputMap.has_action(action):
				var codes: Array = cfg.get_value("controls", action, [])
				_set_events(action, codes)
	_refresh_player_controls()


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.load(FILE)   # keep the other sections (the garage's car, ...)
	for key in volume:
		cfg.set_value("audio", key, volume[key])
	cfg.set_value("audio", "mix_version", MIX_VERSION)
	cfg.set_value("controls_extra", "rumble", rumble)
	cfg.set_value("controls_extra", "screen_shake", screen_shake)
	cfg.set_value("audio", "announcer", announcer)
	cfg.set_value("gameplay", "basher_cam", basher_cam)
	cfg.set_value("gameplay", "race_cam", race_cam)
	cfg.set_value("graphics", "quality", quality)
	cfg.set_value("graphics", "render_scale", render_scale)
	cfg.set_value("graphics", "window_mode", window_mode)
	cfg.set_value("graphics", "vsync", vsync)
	cfg.set_value("graphics", "frame_cap", frame_cap)
	cfg.set_value("graphics", "perf_info", perf_info)
	cfg.set_value("graphics", "track_effects", track_effects)
	if cfg.has_section("controls"):
		cfg.erase_section("controls")
	var defaults := _default_events()
	for pair in ACTIONS:
		var action: String = pair[0]
		var now := _codes(InputMap.action_get_events(action))
		if now != defaults.get(action, []):
			cfg.set_value("controls", action, now)
	cfg.save(FILE)


# ------------------------------------------------------------ graphics


## (Nov 17) Shows or hides the frame-rate readout (perf_info).
func apply_perf_info() -> void:
	if perf_info and _perf == null:
		_perf = load("res://scripts/ui/perf_overlay.gd").new()
		add_child(_perf)
	elif not perf_info and _perf != null:
		_perf.queue_free()
		_perf = null


## (Nov 16) The frame cap and the physics rate (see frame_cap). Works
## headless too, so tests can run the game at 30 steps a second.
func apply_frame_rate() -> void:
	var ticks: int = ProjectSettings.get_setting("physics/common/physics_ticks_per_second", 60)
	if frame_cap == 30:
		Engine.max_fps = 30
		Engine.physics_ticks_per_second = 30
	else:
		Engine.max_fps = 60 if OS.has_feature("mobile") else 0
		Engine.physics_ticks_per_second = ticks

## Applies the window mode, vsync, the render scale and the quality preset
## (and redoes the environments and lights already in the scene).
func apply_graphics() -> void:
	if DisplayServer.get_name() == "headless":
		return
	match window_mode:
		"borderless":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		"fullscreen":
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN)
		_:
			if DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_WINDOWED:
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync else DisplayServer.VSYNC_DISABLED)
	var q: Dictionary = QUALITY[quality]
	# (Dec 10, ORC's Dec 8 mud answers Q14/Q16 and RC 2's ground-and-walls Q22)
	# The road pictures for this quality (half-size on phones), and the ground's
	# depth: grooves catch light and shadow on PC, flat on phones.
	GroundLook.apply_globals()
	var vp := get_viewport()
	var scale := float(q.scale) * render_scale / 100.0
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if scale < 0.99 and not phoneish() else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = scale
	vp.mesh_lod_threshold = float(q.lod)
	vp.positional_shadow_atlas_size = 4096 if bool(q.omni_shadows) else 2048
	RenderingServer.directional_shadow_atlas_set_size(int(q.shadow_atlas), true)
	# (Oct 31, Rauel's Basher Park screenshots: grainy speckle on floors and
	# ceilings in shade.) Ambient occlusion and its bounced light at full
	# size with more smoothing, not Godot's half-size default.
	if bool(q.ssao):
		RenderingServer.environment_set_ssao_quality(RenderingServer.ENV_SSAO_QUALITY_HIGH, false, 0.5, 3, 50.0, 300.0)
		RenderingServer.environment_set_ssil_quality(RenderingServer.ENV_SSIL_QUALITY_MEDIUM, false, 0.5, 4, 50.0, 300.0)
	if is_inside_tree():
		for n in get_tree().root.find_children("*", "WorldEnvironment", true, false):
			_on_node_added(n)
		for n in get_tree().root.find_children("*", "Light3D", true, false):
			_on_node_added(n)
		for n in get_tree().root.find_children("*", "Camera3D", true, false):
			_on_node_added(n)
		for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
			_on_node_added(n)


## (Dec 8) The extra looks (BenchFx has the values, and the bench measures each)
## on a track whose WorldEnvironment carries the "ultra_look" mark.
const ULTRA_SET := ["ssil", "vol", "dof"]


func _ultra_look(we: WorldEnvironment) -> void:
	if not is_instance_valid(we) or not we.is_inside_tree() or we.environment == null:
		return
	var suns := we.get_parent().find_children("*", "DirectionalLight3D", true, false) if we.get_parent() else []
	var sun: DirectionalLight3D = suns[0] if suns.size() > 0 else null
	UltraLook.view = "race"   # (a track just loaded: its race comes first)
	BenchFx.reset(we, sun)   # the track's own values (the on/off flags were set by _on_node_added)
	if quality == "ultra" and we.has_meta("ultra_look"):
		BenchFx.apply(we, sun, ULTRA_SET)
		UltraLook.set_view(get_tree(), UltraLook.view)


func _on_node_added(n: Node) -> void:
	if n is MeshInstance3D or n is MultiMeshInstance3D:
		if QUALITY[quality].has("scenery_range") or n.has_meta("pr_vr"):
			_scenery_range.call_deferred(n)   # (deferred: built meshes get their mesh after adding)
		if entry() or n.has_meta("pr_entry"):
			EntryTrim.check.call_deferred(n, entry())
		return
	if n is GPUParticles3D or n is CPUParticles3D:
		if QUALITY[quality].has("particles") or n.has_meta("pr_amt"):
			_particles.call_deferred(n)   # (deferred: effects set their amount after adding)
		return
	if not (n is WorldEnvironment or n is Light3D or n is Camera3D):
		return
	var q: Dictionary = QUALITY[quality]
	if n is WorldEnvironment:
		var env := (n as WorldEnvironment).environment
		if env == null:
			return
		if not env.has_meta("pr_ssao"):
			env.set_meta("pr_ssao", env.ssao_enabled)
			env.set_meta("pr_glow", env.glow_enabled)
			env.set_meta("pr_ssil", env.ssil_enabled)
			env.set_meta("pr_vol", env.volumetric_fog_enabled)
		env.ssao_enabled = bool(env.get_meta("pr_ssao")) and bool(q.ssao)
		env.ssil_enabled = bool(env.get_meta("pr_ssil")) and (quality == "high" or quality == "ultra")
		env.glow_enabled = bool(env.get_meta("pr_glow")) and bool(q.glow)
		env.volumetric_fog_enabled = bool(env.get_meta("pr_vol")) and (quality == "medium" or quality == "high" or quality == "ultra")
		# (Dec 8) Ultra's extra looks, on the tracks set up for them; any other
		# quality gets the track's own values back. (Deferred: the track's sun
		# is added after its environment.)
		_ultra_look.call_deferred(n as WorldEnvironment)
		# (Dec 10, ORC's ground and walls) This scene's grass and wall pictures,
		# its brick and its tufts (scripts/ground_grain.gd, surface_dress.gd).
		GroundGrain.apply.call_deferred(n, quality)
		SurfaceDress.apply.call_deferred(n)
	elif n is DirectionalLight3D:
		var d := n as DirectionalLight3D
		d.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if int(q.splits) == 2 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
		if not d.has_meta("pr_shadow"):
			d.set_meta("pr_shadow", d.shadow_enabled)
		d.shadow_enabled = bool(d.get_meta("pr_shadow")) and bool(q.get("sun_shadows", true))
	elif n is OmniLight3D or n is SpotLight3D:
		var l := n as Light3D
		if not l.has_meta("pr_shadow"):
			l.set_meta("pr_shadow", l.shadow_enabled)
			l.set_meta("pr_fade", [l.distance_fade_enabled, l.distance_fade_begin, l.distance_fade_length])
		l.shadow_enabled = bool(l.get_meta("pr_shadow")) and bool(q.omni_shadows)
		# (Nov 19) Entry Phone: lamps glow (their own meshes) but light
		# nothing. Lights on cars, shots and pickups stay.
		if bool(q.get("no_lamps", false)) and not _moves(l):
			if not l.has_meta("pr_vis"):
				l.set_meta("pr_vis", l.visible)
			l.visible = false
		elif l.has_meta("pr_vis"):
			l.visible = bool(l.get_meta("pr_vis"))
			l.remove_meta("pr_vis")
		var fade: Array = l.get_meta("pr_fade")
		if q.has("light_fade"):
			# (Nov 16) Lamps past this distance from the camera are skipped.
			var begin: float = float(q.light_fade)
			if bool(fade[0]):
				begin = minf(begin, float(fade[1]))
			l.distance_fade_enabled = true
			l.distance_fade_begin = begin
			l.distance_fade_length = 10.0
		else:
			l.distance_fade_enabled = bool(fade[0])
			l.distance_fade_begin = float(fade[1])
			l.distance_fade_length = float(fade[2])
	elif n is Camera3D:
		# Deferred: the scripts that make cameras set their own far after
		# adding them.
		_camera_far.call_deferred(n)


## (Nov 16) On "phone", small still scenery stops drawing past
## scenery_range times its size; other presets give it back.
func _scenery_range(g: GeometryInstance3D) -> void:
	if not is_instance_valid(g) or not g.is_inside_tree():
		return
	var q: Dictionary = QUALITY[quality]
	if q.has("scenery_range"):
		if g.has_meta("pr_vr") or _moves(g):
			return
		var s := g.get_aabb().size * g.global_basis.get_scale()
		var l := maxf(s.x, maxf(s.y, s.z))
		if l <= 0.0 or l >= 16.0:
			return
		var own := g.visibility_range_end   # some levels set their own (0 = none)
		var r := clampf(l * float(q.scenery_range), 40.0, 250.0)
		if own > 0.0:
			r = minf(r, own)
		g.set_meta("pr_vr", own)
		g.visibility_range_end = r
	elif g.has_meta("pr_vr"):
		g.visibility_range_end = float(g.get_meta("pr_vr"))
		g.remove_meta("pr_vr")


## (Nov 19) Entry Phone: fewer particles (the preset's share).
func _particles(p: Node) -> void:
	if not is_instance_valid(p):
		return
	var q: Dictionary = QUALITY[quality]
	var amt := int(p.get("amount"))
	if q.has("particles"):
		if p.has_meta("pr_amt"):
			return
		p.set_meta("pr_amt", amt)
		p.set("amount", maxi(1, roundi(amt * float(q.particles))))
	elif p.has_meta("pr_amt"):
		p.set("amount", int(p.get_meta("pr_amt")))
		p.remove_meta("pr_amt")


## Part of something that moves or matters at any distance: a car, a
## pickup or trigger, a body, a shot or mine.
static func _moves(n: Node) -> bool:
	var p := n.get_parent()
	while p:
		if p is CharacterBody3D or p is RigidBody3D or p is Area3D or p is BattleShot or p is BattleMine:
			return true
		p = p.get_parent()
	return false


## (Nov 16) On "phone", cameras draw out to the preset's `far` metres;
## other presets get each camera's own distance back.
func _camera_far(cam: Camera3D) -> void:
	if not is_instance_valid(cam) or cam.projection != Camera3D.PROJECTION_PERSPECTIVE:
		return
	var q: Dictionary = QUALITY[quality]
	if q.has("far"):
		if cam.far > float(q.far):
			if not cam.has_meta("pr_far"):
				cam.set_meta("pr_far", cam.far)
			cam.far = float(q.far)
	elif cam.has_meta("pr_far"):
		cam.far = float(cam.get_meta("pr_far"))
		cam.remove_meta("pr_far")


# ------------------------------------------------------------ volume

func set_volume(key: String, value: float) -> void:
	volume[key] = clampf(value, 0.0, 100.0)
	apply_volumes()


func apply_volumes() -> void:
	for key in VOLUMES:
		var i := AudioServer.get_bus_index(VOLUMES[key])
		if i < 0:
			continue
		var v: float = volume[key] / 100.0
		AudioServer.set_bus_mute(i, v <= 0.001)
		AudioServer.set_bus_volume_db(i, float(_bus_base_db.get(key, 0.0)) + linear_to_db(maxf(v, 0.001)))


# ------------------------------------------------------------ controls

## Replace an action's keyboard (pad = false) or controller (pad = true)
## binding with `event`, keeping the other kind as it is.
func rebind(action: String, event: InputEvent, pad: bool) -> void:
	var keep: Array[InputEvent] = []
	for e in InputMap.action_get_events(action):
		if _is_pad(e) != pad:
			keep.append(e)
	InputMap.action_erase_events(action)
	for e in keep:
		InputMap.action_add_event(action, e)
	InputMap.action_add_event(action, _clean(event))
	_refresh_player_controls()


func reset_controls() -> void:
	InputMap.load_from_project_settings()
	_refresh_player_controls()


## Split-screen actions are copies of the shared bindings. Refresh them
## immediately when settings change, including while a race is paused.
func _refresh_player_controls() -> void:
	var players := get_node_or_null("/root/Players")
	if players:
		players.build_actions()


## What's bound to an action, as text: keyboard or controller side.
func binding_text(action: String, pad: bool) -> String:
	var names: Array[String] = []
	for e in InputMap.action_get_events(action):
		if _is_pad(e) == pad:
			names.append(event_name(e))
	return ", ".join(names) if not names.is_empty() else "—"


static func event_name(e: InputEvent) -> String:
	if e is InputEventKey:
		var k := e as InputEventKey
		if k.physical_keycode != KEY_NONE:
			return OS.get_keycode_string(k.physical_keycode)
		return OS.get_keycode_string(k.keycode)
	if e is InputEventJoypadButton:
		return PAD_BUTTONS.get((e as InputEventJoypadButton).button_index, "Button %d" % (e as InputEventJoypadButton).button_index)
	if e is InputEventJoypadMotion:
		var m := e as InputEventJoypadMotion
		var neg := m.axis_value < 0.0
		match m.axis:
			JOY_AXIS_LEFT_X: return "Left stick " + ("left" if neg else "right")
			JOY_AXIS_LEFT_Y: return "Left stick " + ("up" if neg else "down")
			JOY_AXIS_RIGHT_X: return "Right stick " + ("left" if neg else "right")
			JOY_AXIS_RIGHT_Y: return "Right stick " + ("up" if neg else "down")
			JOY_AXIS_TRIGGER_LEFT: return "LT"
			JOY_AXIS_TRIGGER_RIGHT: return "RT"
		return "Axis %d" % m.axis
	if e is InputEventMouseButton:
		return "Mouse %d" % (e as InputEventMouseButton).button_index
	return e.as_text()


static func _is_pad(e: InputEvent) -> bool:
	return e is InputEventJoypadButton or e is InputEventJoypadMotion


## A plain copy of an event for the input map (any device, no pressure).
static func _clean(e: InputEvent) -> InputEvent:
	if e is InputEventKey:
		var k := InputEventKey.new()
		k.physical_keycode = (e as InputEventKey).physical_keycode if (e as InputEventKey).physical_keycode != KEY_NONE else (e as InputEventKey).keycode
		return k
	if e is InputEventJoypadButton:
		var b := InputEventJoypadButton.new()
		b.button_index = (e as InputEventJoypadButton).button_index
		b.device = -1
		return b
	if e is InputEventJoypadMotion:
		var m := InputEventJoypadMotion.new()
		m.axis = (e as InputEventJoypadMotion).axis
		m.axis_value = 1.0 if (e as InputEventJoypadMotion).axis_value > 0.0 else -1.0
		m.device = -1
		return m
	return e


# Saved form: "key:<physical keycode>", "btn:<index>", "axis:<axis>:<+1/-1>".
static func _codes(events: Array) -> Array:
	var out := []
	for e in events:
		if e is InputEventKey:
			var k := e as InputEventKey
			out.append("key:%d" % (k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode))
		elif e is InputEventJoypadButton:
			out.append("btn:%d" % (e as InputEventJoypadButton).button_index)
		elif e is InputEventJoypadMotion:
			var m := e as InputEventJoypadMotion
			out.append("axis:%d:%d" % [m.axis, 1 if m.axis_value > 0.0 else -1])
	return out


func _set_events(action: String, codes: Array) -> void:
	InputMap.action_erase_events(action)
	for c in codes:
		var parts := str(c).split(":")
		var e: InputEvent = null
		match parts[0]:
			"key":
				var k := InputEventKey.new()
				k.physical_keycode = int(parts[1]) as Key
				e = k
			"btn":
				var b := InputEventJoypadButton.new()
				b.button_index = int(parts[1]) as JoyButton
				b.device = -1
				e = b
			"axis":
				var m := InputEventJoypadMotion.new()
				m.axis = int(parts[1]) as JoyAxis
				m.axis_value = float(parts[2])
				m.device = -1
				e = m
		if e:
			InputMap.action_add_event(action, e)


func _default_events() -> Dictionary:
	var out := {}
	for pair in ACTIONS:
		var setting = ProjectSettings.get_setting("input/" + pair[0])
		out[pair[0]] = _codes(setting["events"]) if setting else []
	return out
