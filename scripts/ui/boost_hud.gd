class_name BoostHUD
extends Control
## The boost meter (Rauel's segmented racing gauge, Oct 7), replacing the
## stock progress bar. Built from his eight-state sheet as layers:
##
##   BoostHUD
##     BoostGlow           overcharge halo (full meter, triple boost)
##     BoostFrame          the dark metallic shell (the 0% art)
##     BoostClipContainer
##       BoostFill         the lit segments (the 100% art), clipped to the
##                         boost value along the slant of the segments
##
## It only shows a value: set_boost(0..100) (or add_boost / consume_boost),
## or hook it to a car with watch(car). Gains ease up and flash, drains
## track the meter, low boost pulses, full boost glows and sweeps, triple
## boost pushes it past normal, invincibility calms it down.

## On-screen width (the art is 724 x 230).
@export var width := 420.0
## (Nov 20, BattlesVille) The gauge in another colour (health green, special
## amber, the target red): its alpha is how much. Clear = the racing orange.
@export var tint := Color(1, 1, 1, 0)

const DIR := "res://assets/ui/boost/"
const ART := Vector2(724, 230)
## Where the segment track runs in the art (along the slanted axis).
const TRACK_X := Vector2(128, 648)
const TRACK_Y := 128.0
const SLANT := 0.33

var value := 0.0              ## the boost resource, 0..100 (what the game says)
var shown := 0.0              ## what the meter shows (eases toward value)
var boosting := false
var triple := false
var invincible := false
var _flash := 0.0             ## a gain's brightening, decays
var _pulse := 0.0             ## frame pulse, decays
var _shake := 0.0
var _t := 0.0
var _sweep := -1.0            ## light streak position (-1 = none)
var _sweep_wait := 2.0
var _car: RCCar

var glow: TextureRect
var frame: TextureRect
var clip_container: Control
var fill: TextureRect
var _fill_mat: ShaderMaterial
var _glow_mat: ShaderMaterial


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var k := width / ART.x
	size = ART * k
	custom_minimum_size = size
	pivot_offset = size * 0.5
	glow = _layer("BoostGlow", "boost_glow.png", self)
	_glow_mat = ShaderMaterial.new()
	_glow_mat.shader = preload("res://shaders/boost_glow.gdshader")
	glow.material = _glow_mat
	frame = _layer("BoostFrame", "boost_frame.png", self)
	clip_container = Control.new()
	clip_container.name = "BoostClipContainer"
	clip_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_container.size = size
	add_child(clip_container)
	fill = _layer("BoostFill", "boost_fill.png", clip_container)
	_fill_mat = ShaderMaterial.new()
	_fill_mat.shader = preload("res://shaders/boost_fill.gdshader")
	_fill_mat.set_shader_parameter("track", Vector4(TRACK_X.x / ART.x, TRACK_X.y / ART.x, TRACK_Y / ART.y, SLANT * ART.y / ART.x))
	fill.material = _fill_mat
	set_tint(tint)


func set_tint(c: Color) -> void:
	tint = c
	if _fill_mat:
		_fill_mat.set_shader_parameter("tint", Vector4(c.r, c.g, c.b, c.a))
	if glow:
		glow.self_modulate = Color(1, 1, 1).lerp(Color(c.r * 1.4, c.g * 1.4, c.b * 1.4), c.a)


func _layer(n: String, file: String, parent: Control) -> TextureRect:
	var t := TextureRect.new()
	t.name = n
	t.texture = load(DIR + file)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.size = size
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(t)
	return t


# ------------------------------------------------------------ the value

func set_boost(v: float) -> void:
	v = clampf(v, 0.0, 100.0)
	var gain := v - value
	if gain > 0.5:
		# Bigger rewards glow brighter (a pad's half bar vs a trickle).
		_flash = maxf(_flash, clampf(gain / 50.0, 0.15, 1.0))
		_pulse = maxf(_pulse, clampf(gain / 40.0, 0.1, 1.0))
	value = v


func add_boost(amount: float) -> void:
	set_boost(value + amount)


func consume_boost(amount: float) -> void:
	set_boost(value - amount)


## Follows a car: its meter, boosting, triple boost, Track-Sus.
func watch(car: RCCar) -> void:
	_car = car
	value = car.boost
	shown = car.boost
	car.boost_changed.connect(set_boost)
	car.hyper_changed.connect(func(on: bool):
		triple = on
		if on:
			_sweep = 0.0)
	car.invincible_changed.connect(func(on: bool): invincible = on)


func _process(delta: float) -> void:
	_t += delta
	if _car:
		boosting = _car.is_boosting
		# Trying to boost on an empty meter: a small shake and flicker.
		if _car.boost <= 0.0 and _car.controls_enabled and _car._pressed("boost") and _shake <= 0.0:
			_shake = 0.25
	# Up: ease in over ~0.2 s. Down: follow the drain closely.
	var rate := 14.0 if value > shown else 30.0
	shown = lerpf(shown, value, 1.0 - exp(-rate * delta))
	if absf(shown - value) < 0.05:
		shown = value
	_flash = move_toward(_flash, 0.0, delta * 2.5)
	_pulse = move_toward(_pulse, 0.0, delta * 2.0)
	_shake = maxf(_shake - delta, 0.0)

	var v := shown / 100.0
	var full := value >= 99.5
	# Hotter as it fills; brighter while boosting; pulsing when low.
	var bright := 0.85 + 0.3 * v + (0.25 if boosting else 0.0) + 0.5 * _flash
	if value > 0.0 and value < 20.0:
		bright *= 0.8 + 0.2 * sin(_t * 6.0)
	if full:
		bright += 0.15 + 0.12 * sin(_t * TAU / 0.8)
	if triple:
		bright += 0.35 + 0.15 * sin(_t * 20.0)
	if invincible:
		bright = minf(bright, 1.1)    # the portrait's gold glow carries that moment
	# A light streak across the bar now and then when full; often in triple boost.
	if _sweep >= 0.0:
		_sweep += delta * (2.2 if triple else 1.2)
		if _sweep > 1.3:
			_sweep = -1.0
	elif full or triple:
		_sweep_wait -= delta
		if _sweep_wait <= 0.0:
			_sweep = 0.0
			_sweep_wait = 0.7 if triple else 2.6
	_fill_mat.set_shader_parameter("value", v)
	_fill_mat.set_shader_parameter("bright", bright)
	_fill_mat.set_shader_parameter("flow", 1.0 if boosting or triple else 0.0)
	_fill_mat.set_shader_parameter("sweep", _sweep)
	var halo := 0.0
	if full:
		halo = 0.55 + 0.3 * sin(_t * TAU / 0.8)
	halo = maxf(halo, _pulse * 0.6)
	if triple:
		halo = 1.0 + 0.3 * sin(_t * 18.0)
	if invincible:
		halo *= 0.5
	_glow_mat.set_shader_parameter("amount", halo)
	frame.self_modulate = Color(1, 1, 1).lerp(Color(1.3, 1.1, 0.85), clampf(_pulse * 0.6 + (0.3 if full else 0.0) + (0.4 if triple else 0.0), 0.0, 1.0))
	var off := Vector2.ZERO
	if _shake > 0.0:
		off.x = sin(_t * 70.0) * 4.0 * (_shake / 0.25)
		frame.self_modulate = frame.self_modulate.darkened(0.25 * (_shake / 0.25))
	if triple:
		off += Vector2(sin(_t * 55.0) * 1.2, sin(_t * 41.0) * 0.6)
	glow.position = off
	frame.position = off
	clip_container.position = off
