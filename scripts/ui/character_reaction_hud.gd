class_name CharacterReactionHUD
extends Control
## The driver's reaction portrait, bottom-left during races (Rauel's
## "Character Reaction HUD" directions, Oct 7).
##
##   CharacterReactionHUD
##     EffectLayer       glow + wind streaks + sparks (behind)
##     PortraitContainer
##       PortraitTexture the driver, cut to the frame window by a mask
##     FrameOverlay      the HUD frame (on top)
##     Nameplate         the driver's name in the frame's bottom bar
##
## Live states, highest priority first: INVINCIBILITY, TRIPLE_BOOST, HIT,
## HAPPY, NORMAL. Persistent states (invincibility, triple boost) hold until
## their end_ call; HIT and HAPPY are short and fall back on their own.
## DEFEAT is for the results only (see ReactionArt.full()).
## Hook it to a car with watch(car); the methods below can also be called
## directly.

## On-screen width of the frame (the frame art is 1448 x 1086).
@export var width := 330.0
## (Nov 21, Basher Park) The square frame showing the whole body (head to
## feet) instead of the wide one cropped to head and chest.
@export var full_body := false

enum State { NORMAL, HAPPY, HIT, TRIPLE_BOOST, INVINCIBILITY }

var driver_id := ""
var state := State.NORMAL
var _triple := false
var _invincible := false
var _temp_left := 0.0           # HAPPY / HIT time left
var _temp := State.NORMAL
var _shake_left := 0.0
var _flash := Color(1, 0.2, 0.1, 0.0)
var _pop := 0.0                 # extra scale, decays
var _glow := Color(1, 0.55, 0.15, 0.0)
var _t := 0.0
var _custom := ""               # (Nov 21) a sheet shown for a moment (show_custom)

var effect_layer: Control
var portrait_container: Control
var portrait_texture: ColorRect
var frame_overlay: TextureRect
var nameplate: Label
var _glow_rect: ColorRect
var _streaks: ColorRect
var _sparks: CPUParticles2D
var _mat: ShaderMaterial
var _glow_mat: ShaderMaterial
var _streak_mat: ShaderMaterial
var _base_pos := Vector2.ZERO
## Where the portrait window sits in the frame (set in _ready; wide or full-body frame).
var _win_pos := Vector2.ZERO


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fsize := ReactionArt.FULL_FRAME_SIZE if full_body else ReactionArt.FRAME_SIZE
	var k := width / fsize.x
	var size_px := fsize * k
	custom_minimum_size = size_px
	size = size_px
	set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	offset_left = 6
	offset_right = 6 + size_px.x
	offset_bottom = -2
	offset_top = -2 - size_px.y
	pivot_offset = size_px * 0.5
	var win := Rect2(ReactionArt.WINDOW.position * k, ReactionArt.WINDOW.size * k)
	if full_body:
		win = Rect2(ReactionArt.FULL_WINDOW.position * k, ReactionArt.FULL_WINDOW.size * k)
	_win_pos = win.position

	effect_layer = Control.new()
	effect_layer.name = "EffectLayer"
	effect_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	effect_layer.size = size_px
	add_child(effect_layer)
	_glow_rect = ColorRect.new()
	_glow_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_glow_rect.position = -size_px * 0.15
	_glow_rect.size = size_px * 1.3
	_glow_mat = ShaderMaterial.new()
	_glow_mat.shader = preload("res://shaders/reaction_glow.gdshader")
	_glow_rect.material = _glow_mat
	effect_layer.add_child(_glow_rect)
	_streaks = ColorRect.new()
	_streaks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_streaks.position = Vector2(-size_px.x * 0.1, win.position.y - 6)
	_streaks.size = Vector2(size_px.x * 1.25, win.size.y + 12)
	_streak_mat = ShaderMaterial.new()
	_streak_mat.shader = preload("res://shaders/reaction_streaks.gdshader")
	_streaks.material = _streak_mat
	effect_layer.add_child(_streaks)

	portrait_container = Control.new()
	portrait_container.name = "PortraitContainer"
	portrait_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_container.position = win.position
	portrait_container.size = win.size
	portrait_container.pivot_offset = win.size * 0.5
	add_child(portrait_container)
	portrait_texture = ColorRect.new()
	portrait_texture.name = "PortraitTexture"
	portrait_texture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_texture.size = win.size
	_mat = ShaderMaterial.new()
	_mat.shader = preload("res://shaders/reaction_portrait.gdshader")
	_mat.set_shader_parameter("mask", load(ReactionArt.DIR + (ReactionArt.FULL_MASK if full_body else ReactionArt.MASK)))
	portrait_texture.material = _mat
	portrait_container.add_child(portrait_texture)

	_sparks = CPUParticles2D.new()
	_sparks.position = win.get_center()
	_sparks.emitting = false
	_sparks.amount = 40
	_sparks.lifetime = 0.9
	_sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_sparks.emission_rect_extents = win.size * 0.5
	_sparks.direction = Vector2(0, -1)
	_sparks.spread = 60.0
	_sparks.gravity = Vector2(0, -40)
	_sparks.initial_velocity_min = 20.0
	_sparks.initial_velocity_max = 60.0
	_sparks.scale_amount_min = 1.5
	_sparks.scale_amount_max = 3.5
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 0.95, 0.7, 1))
	ramp.set_color(1, Color(1, 0.6, 0.1, 0))
	_sparks.color_ramp = ramp
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_sparks.material = add
	add_child(_sparks)

	frame_overlay = TextureRect.new()
	frame_overlay.name = "FrameOverlay"
	frame_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame_overlay.texture = load(ReactionArt.DIR + (ReactionArt.FULL_FRAME if full_body else ReactionArt.FRAME))
	frame_overlay.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame_overlay.size = size_px
	add_child(frame_overlay)

	nameplate = Label.new()
	nameplate.name = "Nameplate"
	nameplate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nameplate.position = Vector2(0.41, 0.775) * size_px
	nameplate.size = Vector2(0.45, 0.085) * size_px
	if full_body:
		nameplate.position = Vector2(0.36, 0.855) * size_px
		nameplate.size = Vector2(0.48, 0.07) * size_px
	nameplate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nameplate.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nameplate.add_theme_font_size_override("font_size", int(size_px.y * 0.07))
	nameplate.add_theme_color_override("font_color", Color(1, 0.93, 0.85))
	nameplate.add_theme_color_override("font_outline_color", Color(0, 0, 0))
	nameplate.add_theme_constant_override("outline_size", 6)
	if ResourceLoader.exists("res://assets/fonts/BarlowCondensed-ExtraBoldItalic.ttf"):
		nameplate.add_theme_font_override("font", load("res://assets/fonts/BarlowCondensed-ExtraBoldItalic.ttf"))
	add_child(nameplate)
	_base_pos = position
	_apply_texture()


# ------------------------------------------------------------ hooks

func set_character(id: String) -> void:
	driver_id = id
	var d := Roster.driver(id)
	nameplate.text = (str(d.get("first", "")) if str(d.get("first", "")) != "" else str(d.get("last", ""))).to_upper()
	visible = ReactionArt.index_of(id) >= 0
	_apply_texture()


## Connects the car's events: items, hits, triple boost, Track-Sus.
func watch(car: RCCar) -> void:
	set_character(car.driver_id)
	car.item_changed.connect(func(it: String): if it != "": show_happy())
	car.scored_hit.connect(show_happy)
	car.hit_taken.connect(show_hit)
	car.negative_effect.connect(show_hit)
	car.hyper_changed.connect(func(on: bool): start_triple_boost() if on else end_triple_boost())
	car.invincible_changed.connect(func(on: bool): start_invincibility() if on else end_invincibility())


func show_normal() -> void:
	_temp_left = 0.0
	_refresh()


func show_happy() -> void:
	_glow = Color(1.0, 0.7, 0.2, 0.9)
	_pop = maxf(_pop, 0.1)
	if _persistent():
		return
	if _temp == State.HIT and _temp_left > 0.0:
		return   # a hit outranks being happy
	_temp = State.HAPPY
	_custom = ""
	_temp_left = 0.85
	_refresh()


## (Nov 21, Basher Park) Any ReactionArt sheet for `seconds` (a trick pose,
## laughing, worried), then back to normal. Outranked like happy.
func show_custom(key: String, seconds := 1.5, glow := true) -> void:
	if not ReactionArt.has_sheet(key):
		return
	if glow:
		_glow = Color(1.0, 0.7, 0.2, 0.9)
		_pop = maxf(_pop, 0.1)
	if _persistent():
		return
	_custom = key
	_temp = State.HAPPY
	_temp_left = seconds
	state = State.HAPPY
	_apply_texture()


func show_hit() -> void:
	_flash = Color(1.0, 0.12, 0.08, 0.75)
	_shake_left = 0.25
	if _persistent():
		return   # keep the boost / invincibility portrait, just flash
	_temp = State.HIT
	_custom = ""
	_temp_left = 0.65
	_pop = -0.04
	_refresh()


func start_triple_boost() -> void:
	_triple = true
	_refresh()


func end_triple_boost() -> void:
	_triple = false
	_refresh()


func start_invincibility() -> void:
	_invincible = true
	_glow = Color(1.0, 0.85, 0.4, 1.0)
	_pop = 0.12
	_refresh()


func end_invincibility() -> void:
	_invincible = false
	_refresh()


## The post-race defeat pose (results only): the whole cell, for a TextureRect.
func defeat_texture() -> Texture2D:
	return ReactionArt.full(driver_id, "defeat")


# ------------------------------------------------------------ inner workings

func _persistent() -> bool:
	return _invincible or _triple


func _refresh() -> void:
	var s := State.NORMAL
	if _invincible:
		s = State.INVINCIBILITY
	elif _triple:
		s = State.TRIPLE_BOOST
	elif _temp_left > 0.0:
		s = _temp
	if s != state:
		state = s
		_apply_texture()


func _state_key() -> String:
	match state:
		State.HAPPY: return _custom if _custom != "" else "happy"
		State.HIT: return "hit"
		State.TRIPLE_BOOST: return "triple"
		State.INVINCIBILITY: return "invincible"
	return "normal"


func _apply_texture() -> void:
	if _mat == null:
		return
	var key := _state_key()
	var tex := ReactionArt.sheet(key)
	var r := ReactionArt.cell(driver_id, key) if full_body else ReactionArt.portrait(driver_id, key)
	var ts := Vector2(tex.get_width(), tex.get_height())
	_mat.set_shader_parameter("sheet", tex)
	_mat.set_shader_parameter("region", Vector4(r.position.x / ts.x, r.position.y / ts.y, r.size.x / ts.x, r.size.y / ts.y))


func _process(delta: float) -> void:
	_t += delta
	if _temp_left > 0.0:
		_temp_left -= delta
		if _temp_left <= 0.0:
			_custom = ""
			_refresh()
	_shake_left = maxf(_shake_left - delta, 0.0)
	_flash.a = move_toward(_flash.a, 0.0, delta * 5.0)
	_pop = move_toward(_pop, 0.0, delta * 0.35)
	var offset := Vector2.ZERO
	var tilt := 0.0
	var breathe := 1.0 + 0.008 * sin(_t * 1.6)
	var want_glow := Color(1.0, 0.5, 0.12, 0.12 + 0.05 * sin(_t * 2.0))   # faint idle glow
	var bright := 1.0
	match state:
		State.TRIPLE_BOOST:
			# Hanging on in a gale: fast small vibration, pushed back and forth.
			offset = Vector2(sin(_t * 60.0) * 1.6 + sin(_t * 7.0) * 3.0, sin(_t * 47.0) * 0.8)
			tilt = -0.03 + 0.01 * sin(_t * 9.0)
			want_glow = Color(1.0, 0.5, 0.05, 0.45 + 0.25 * absf(sin(_t * 14.0)))
		State.INVINCIBILITY:
			# Light-possessed: floats, glows white-gold, sparks rise.
			offset = Vector2(0, sin(_t * 2.2) * 2.5)
			want_glow = Color(1.0, 0.85, 0.45, 0.75 + 0.25 * sin(_t * 6.0))
			bright = 1.08 + 0.06 * sin(_t * 6.0)
		State.HAPPY:
			offset = Vector2(0, -3.0 * clampf(_temp_left / 0.85, 0.0, 1.0)) if _custom == "" else Vector2.ZERO
	if _shake_left > 0.0:
		var k := _shake_left / 0.25
		offset += Vector2(randf_range(-5.0, 5.0) * k, randf_range(-1.2, 1.2) * k)
	portrait_container.position = _win_pos + offset
	portrait_container.rotation = tilt
	scale = Vector2.ONE * (breathe + _pop)
	_glow = _glow.lerp(want_glow, 1.0 - exp(-6.0 * delta))
	_glow_mat.set_shader_parameter("color", _glow)
	_mat.set_shader_parameter("flash", _flash)
	_mat.set_shader_parameter("bright", bright)
	_mat.set_shader_parameter("glow", Color(_glow.r, _glow.g, _glow.b, _glow.a * 0.45))
	_streak_mat.set_shader_parameter("amount", 1.0 if state == State.TRIPLE_BOOST else 0.0)
	_streaks.visible = state == State.TRIPLE_BOOST
	_sparks.emitting = state == State.INVINCIBILITY
	frame_overlay.self_modulate = Color(1, 1, 1).lerp(Color(1.25, 1.1, 0.8), clampf(_glow.a - 0.2, 0.0, 1.0))
