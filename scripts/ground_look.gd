class_name GroundLook
## (Dec 10, 2026; RC 2 ground and walls, Rauel's answers Q10/Q14/Q15/Q22/Q27)
## The switches and the picture sizes for ORC's new ground and wall looks.
##
## tuning.cfg, next to the game (no menu; read when a race starts):
##   [ground_look]
##   ground = true      the grass pictures on lawns and terrain
##   walls = true       the stone and brick on walls (and cobble, none yet)
##   tufts = true       the grass tufts along road edges (Medium and up)
##   mud_roads = true   the real mud, dirt and gravel (roads, banks, dirt
##                      floors, the swamp strips); off = plain flat dirt
## No file, or no line: on. (The quality still decides: Entry Phone has no
## grass or walls, tufts need Medium or better, phones' ground is flat.)
##
## Phone-Class and Entry Phone get the half-size (512) copies of the pictures
## ("name_half.png" next to each one, made by tools/make_half_textures.py);
## PC the full 1024.

const CFG_SECTION := "ground_look"
const KEYS := ["ground", "walls", "tufts", "mud_roads"]
const TEX := "res://assets/textures/"

## The Bench's "off" steps set one of these to true (never saved anywhere).
static var bench_off := {}
## Tests: act as a phone for the picture sizes (also FORCE_PHONE_TEXTURES=1).
static var force_phone := false

## What was last set for each shader global (Godot can't read them back in a
## running game: the tests look here).
static var last := {}

static var _cache := {}
static var _read_ms := -100000
static var _pics := {}
static var _neutral := {}


## Is this look on (tuning.cfg, then the Bench's override)? Read at most
## every 2 seconds.
static func on(key: String) -> bool:
	if bench_off.get(key, false):
		return false
	if Time.get_ticks_msec() - _read_ms > 2000:
		_read_ms = Time.get_ticks_msec()
		_cache = {}
		var cfg := ConfigFile.new()
		if cfg.load(PanBackground.tuning_path()) == OK:
			for k in KEYS:
				_cache[k] = bool(cfg.get_value(CFG_SECTION, k, true))
	return bool(_cache.get(key, true))


## Forget the tuning.cfg reading (the next on() reads it again).
static func reread() -> void:
	_read_ms = -100000


static func _settings() -> Node:
	var tree := Engine.get_main_loop() as SceneTree
	return tree.root.get_node_or_null("Settings") if tree else null


## Phone-Class or Entry Phone (or a test pretending).
static func phone() -> bool:
	if force_phone or OS.has_environment("FORCE_PHONE_TEXTURES"):
		return true
	var s := _settings()
	return s != null and bool(s.call("phoneish"))


## A picture: the full one, or on phones the "_half" copy beside it.
static func pic(path: String) -> Texture2D:
	var p := path
	if phone():
		var half := path.get_basename() + "_half." + path.get_extension()
		if ResourceLoader.exists(half):
			p = half
	if not _pics.has(p):
		_pics[p] = load(p)
	return _pics[p]


## A flat picture for a look that is switched off: "mat" is neutral grain
## (R 0.5, which the shaders double to 1.0), a high floor (no puddles) and
## mid roughness; "nrm" is a flat normal map.
static func neutral(kind: String) -> Texture2D:
	if not _neutral.has(kind):
		var c := Color(0.5, 0.6, 0.6) if kind == "mat" else Color(0.5, 0.5, 1.0)
		var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		img.fill(c)
		_neutral[kind] = ImageTexture.create_from_image(img)
	return _neutral[kind]


## The road pictures (mud, dirt, gravel) and the depth, for this quality.
## Called by Settings when the graphics are applied, and by GroundGrain at
## each race (tuning.cfg is read again there).
static func apply_globals() -> void:
	var roads := on("mud_roads")
	for k in ["mud", "dirt", "gravel"]:
		for t in ["mat", "nrm"]:
			var tex: Texture2D = pic(TEX + "ground_%s_%s.png" % [k, t]) if roads else neutral(t)
			set_global("g_ground_%s_%s" % [k, t], tex)
	# (ORC, Dec 8 Q14/Q16) The ground's depth: grooves catch light and shadow
	# on PC, flat on phones.
	set_global("g_ground_depth", 0.0 if phone() else 1.0)
	# (Dec 10, Rauel Q7/Q34) The wet look is ported but dormant: nothing in the
	# game sets g_wet (the weather job will). Tests and stills see it with
	# RaceWeather.test_rain, which is never set in a real race. The weather job
	# takes this line out (the real RaceWeather sets g_wet itself).
	if RaceWeather.test_rain:
		set_global("g_wet", 1.0)


## Sets a shader global and remembers it in `last`.
static func set_global(name: String, value: Variant) -> void:
	last[name] = value
	RenderingServer.global_shader_parameter_set(name, value)
