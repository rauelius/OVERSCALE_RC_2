extends CanvasLayer
## On-screen display: speed, boost meter, what the car is doing, the grind
## balance meter, and controls.

## The car to read speed and boost from. Set this in the Inspector.
@export var car: RCCar
## Show the controls reminder in the top-left corner.
@export var show_controls := true

@onready var _speed_label: Label = $SpeedLabel
@onready var _boost_bar: ProgressBar = $BoostBar
@onready var _state_label: Label = $StateLabel
@onready var _balance: Control = $BalanceMeter
@onready var _needle: ColorRect = $BalanceMeter/Needle


var _trick_text := ""
var _trick_key := ""
## Rauel's status banners (assets/ui/status/<key>.png), sitting on top of the
## boost meter (right of the driver portrait); the plain StateLabel is only
## the fallback for a state without a banner.
var _status: TextureRect
var _status_key := ""
var _status_pop := 0.0
const STATUS_DIR := "res://assets/ui/status/"
const STATUS_W := 290.0      # on-screen width of an ongoing state's banner
const EVENT_W := 340.0       # ...and of a moment (drift boost, flip, slam)
static var _status_tex := {}
var _trick_left := 0.0
var _lines: ColorRect
var _lines_mat: ShaderMaterial
var _map: MiniMap
var _fish: ColorRect
var _fish_mat: ShaderMaterial
var _hyper_t := 0.0
## (Dec 1) Strong but readable edges; the camera widens its view to cancel
## the middle's enlargement (chase_camera.gd _mega_fov), so the car pulls away.
const MEGA_FISH := 1.3   # (keep equal to chase_camera.gd MEGA_FISH)
var _mega_fish := false   # (Nov 29: easing out of a mega-boost bulge)
## Rauel's boost meter (replaces the stock BoostBar, which stays hidden).
var boost_meter: BoostHUD
var _portrait: Control
var _portrait_look := 0


func _ready() -> void:
	$ControlsLabel.visible = false   # (Nov 21, Rauel: no tip line at the bottom any more, in every mode)
	# Speed lines when boosting (under everything else on the HUD).
	_lines = ColorRect.new()
	_lines.name = "SpeedLines"
	_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lines_mat = ShaderMaterial.new()
	_lines_mat.shader = load("res://shaders/speed_lines.gdshader")
	_lines.material = _lines_mat
	_lines_mat.set_shader_parameter("amount", 0.0)
	add_child(_lines)
	move_child(_lines, 0)
	# Hyper boost fisheye: the very first thing drawn, so it bends the 3D view
	# only (HUD stays flat).
	_fish = ColorRect.new()
	_fish.name = "Fisheye"
	_fish.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fish.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fish_mat = ShaderMaterial.new()
	_fish_mat.shader = load("res://shaders/fisheye.gdshader")
	_fish.material = _fish_mat
	_fish_mat.set_shader_parameter("amount", 0.0)
	_fish.visible = false
	add_child(_fish)
	move_child(_fish, 0)
	# The boost meter: bottom-left, beside the driver portrait when there is one.
	_boost_bar.visible = false
	boost_meter = BoostHUD.new()
	boost_meter.name = "BoostHUD"
	add_child(boost_meter)
	boost_meter.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_place_boost_meter(false)
	if car:
		boost_meter.watch(car)
	# The mini-map takes the speedometer's corner.
	_speed_label.visible = false
	_map = MiniMap.new()
	_map.name = "MiniMap"
	_map.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_map.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_map.offset_left = -284
	_map.offset_top = -284
	_map.offset_right = -24
	_map.offset_bottom = -24
	add_child(_map)
	if car:
		_map.setup.call_deferred(car.owner if car.owner else car.get_parent(), car)
	if car:
		car.drift_kicked.connect(func(tier: float):
			if _trick_left <= 0.0:
				_trick_text = "DRIFT BOOST!" if tier < 1.5 else ("SUPER DRIFT BOOST!" if tier < 2.0 else "ULTRA DRIFT BOOST!")
				_trick_key = "drift_boost" if tier < 1.5 else ("super_drift_boost" if tier < 2.0 else "ultra_drift_boost")
				_trick_left = 0.8)
		car.trick_landed.connect(_on_trick)
		car.air_trick_done.connect(_on_air_trick)
		car.hyper_changed.connect(func(on: bool):
			if on:
				_trick_text = "HYPER BOOST!"
				_trick_key = "hyper_boost_big"
				_trick_left = 1.4)
		car.slammed.connect(func(to_wall: bool):
			_trick_text = "WALL SLAM!" if to_wall else "SLAM!"
			_trick_key = "wall_slam" if to_wall else "slam"
			_trick_left = 0.7)


func _on_trick(flips: int, gain: float) -> void:
	var word := "FLIP" if flips == 1 else ("DOUBLE FLIP" if flips == 2 else "%dx FLIP" % flips)
	_trick_text = "%s!  +%d BOOST" % [word, roundi(gain)]
	# Rauel's banners show 25 boost a flip, 1x to 5x (what the car gives).
	_trick_key = ("flip_%dx" % flips) if flips >= 1 and flips <= 5 and absf(gain - 25.0 * flips) < 0.5 else ("double_flip" if flips == 2 else "flip")
	_trick_left = 1.6


## (Nov 17) A Y air trick finished: its name, the chain and the boost.
func _on_air_trick(trick_name: String, chain: int, gain: float) -> void:
	_trick_text = ("%s!" % trick_name if chain <= 1 else "%dx  %s!" % [chain, trick_name]) + "  +%d BOOST" % roundi(gain)
	_trick_key = ""
	_trick_left = 0.9


func _process(delta: float) -> void:
	if not car:
		return
	_trick_left = maxf(_trick_left - delta, 0.0)
	var want := 0.0
	if car.is_turbo():
		want = clampf((car.velocity.length() - car.max_speed * 0.8) / maxf(car.boost_speed - car.max_speed * 0.8, 1.0), 0.25, 1.0)
	var amt := move_toward(float(_lines_mat.get_shader_parameter("amount")), want, delta * (4.0 if want > 0.0 else 2.0))
	_lines_mat.set_shader_parameter("amount", amt)
	_lines_mat.set_shader_parameter("aspect", _lines.size.x / maxf(_lines.size.y, 1.0))
	_lines.visible = amt > 0.01
	# Full bulge as hyper boost kicks in, then it settles to a gentler one
	# for as long as it lasts.
	_hyper_t = _hyper_t + delta if car.is_hyper else 0.0
	var fish_want := (1.0 if _hyper_t < 1.2 else 0.5) if car.is_hyper else 0.0
	# (Nov 29, Rauel) Mega-boost holds the full bulge the whole time (not on
	# phones / Phone-Class: that pass costs too much there); eases off in ~1 s.
	var S := get_node_or_null("/root/Settings")
	var mega: bool = car.is_mega and not (S and S.phoneish())
	if mega:
		fish_want = MEGA_FISH   # (Dec 1, Rauel Q9/Q10: 1.6x the bend, in with the pull-away)
		_mega_fish = true
	# (Nov 17) The close race camera keeps a slight bend all the time.
	var cam := get_viewport().get_camera_3d()
	var fish_base := 0.0
	if cam and "fisheye_base" in cam:
		fish_base = float(cam.get("fisheye_base"))
		fish_want = maxf(fish_want, fish_base)
	var fish_rate := (MEGA_FISH / 0.6 if mega else 3.0) if car.is_hyper or mega else 2.5
	if _mega_fish and not mega:
		fish_rate = MEGA_FISH   # (coming out of mega-boost: about 1 s)
	var fa := move_toward(float(_fish_mat.get_shader_parameter("amount")), fish_want, delta * fish_rate)
	if not mega and fa <= fish_want + 0.001:
		_mega_fish = false
	_fish_mat.set_shader_parameter("amount", fa)
	_fish_mat.set_shader_parameter("tint", clampf((minf(fa, 1.0) - fish_base) / maxf(1.0 - fish_base, 0.01), 0.0, 1.0))
	_fish_mat.set_shader_parameter("aspect", _fish.size.x / maxf(_fish.size.y, 1.0))
	_fish.visible = fa > 0.005
	_boost_bar.value = car.boost
	_portrait_look -= 1
	if _portrait_look <= 0:
		_portrait_look = 30
		if _portrait == null:
			# (In this view: split screen, each player's HUD has its own.)
			_portrait = get_viewport().find_child("CharacterReactionHUD", true, false) as Control
		_place_boost_meter(_portrait != null and _portrait.is_visible_in_tree())

	var state := ""
	var key := ""
	if _trick_left > 0.0:
		state = _trick_text
		key = _trick_key
	elif car.in_beam():
		state = "SHAKE LEFT AND RIGHT!" if car.beam_kind == "ufo" else "SHAKE + JUMP!"
		key = "tractor_beam"
	elif car.drone_warning_until > Time.get_ticks_msec():
		state = "DRONE INCOMING!"
		key = "drone_incoming"
	elif car.top_warning_until > Time.get_ticks_msec():
		state = "TOP OF DOOM!"
		key = "top_incoming"
	elif car.tractor_until > Time.get_ticks_msec():
		state = "TRACTOR BEAM!"
		key = "tractor_beam"
	elif car.is_grinding:
		state = "GRIND!"
		key = "grind"
	elif car.wall_ride_left > 0.0 and car.is_on_floor() and car.global_basis.y.y < 0.7:
		state = "WALL RIDE"
		key = "wall_ride"
	elif car.is_hovering:
		state = "HOVER"
		key = "hover"
	elif car.is_sus():
		state = "TRACK-SUS!"
		key = "track_sus"
	elif car.is_surging():
		state = "SURGE!"
		key = "surge"
	elif car.is_gummed():
		state = "GUMMED UP!"
		key = "gummed"
	elif car.is_hyper:
		state = "HYPER BOOST"
		key = "hyper_boost"
	elif car.is_turbo():
		state = "BOOST!"
		key = "boost"
	elif car.is_drifting:
		state = "DRIFT"
		key = "drift"
	elif car.drafting > 0.5:
		state = "DRAFT"
		key = "draft"
	elif car.on_magnetic and car.global_basis.y.dot(Vector3.UP) < 0.7:
		state = "MAGNET"
		key = "magnet_wall"
	_show_status(key, state, _trick_left > 0.0, delta)

	# Balance meter: the needle slides toward the side you're leaning.
	# Keep it in the green middle by steering the other way.
	_balance.visible = car.is_grinding
	if car.is_grinding:
		var lean := clampf(car.grind_balance, -1.0, 1.0)
		var width := _balance.size.x
		_needle.position.x = (0.5 - 0.5 * lean) * width - _needle.size.x * 0.5
		var danger := absf(lean)
		_needle.color = Color(0.3, 1.0, 0.4).lerp(Color(1.0, 0.25, 0.2), clampf(danger * 1.4, 0.0, 1.0))


## Beside the portrait (its bottom bar lines up with the meter) or, without
## one, in the corner.
func _place_boost_meter(beside_portrait: bool) -> void:
	var w := boost_meter.size
	var x := 318.0 if beside_portrait else 10.0
	boost_meter.offset_left = x
	boost_meter.offset_right = x + w.x
	boost_meter.offset_bottom = -6.0
	boost_meter.offset_top = -6.0 - w.y


## The Players autoload (looked up rather than named, so the track builders,
## which run before autoloads exist, can still load this script).
func _P() -> Node:
	return (Engine.get_main_loop() as SceneTree).root.get_node_or_null("Players")


func _status_texture(key: String) -> Texture2D:
	if key == "":
		return null
	if not _status_tex.has(key):
		var p := STATUS_DIR + key + ".png"
		_status_tex[key] = load(p) if ResourceLoader.exists(p) else null
	return _status_tex[key]


## Shows a state's banner (pops in when it changes, fades when it ends).
func _show_status(key: String, text: String, event: bool, delta: float) -> void:
	if _status == null:
		_status = TextureRect.new()
		_status.name = "StatusBanner"
		_status.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_status.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_status.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		add_child(_status)
		move_child(_status, _state_label.get_index())
	var tex := _status_texture(key)
	if key != _status_key:
		_status_key = key
		if tex:
			var w := EVENT_W if event else STATUS_W
			var h := w * float(tex.get_height()) / float(tex.get_width())
			_status.texture = tex
			_status.size = Vector2(w, h)
			_status.pivot_offset = Vector2(w * 0.2, h)
			_status_pop = 1.0
			_status.modulate.a = 1.0
	# Just above the boost meter, lined up with its left end (the meter
	# moves when the portrait comes and goes).
	var bw := _status.size
	var x := boost_meter.offset_left + 14.0
	var bottom := boost_meter.offset_top + 36.0   # (the meter art has room above its frame)
	_status.offset_left = x
	_status.offset_right = x + bw.x
	_status.offset_bottom = bottom
	_status.offset_top = bottom - bw.y
	# Pop: in big and settle; a moment's banner also gives a little shake.
	_status_pop = move_toward(_status_pop, 0.0, delta * 5.0)
	var k := 1.0 + 0.28 * _status_pop * _status_pop
	_status.scale = Vector2(k, k)
	_status.rotation = sin(_status_pop * 18.0) * 0.03 * _status_pop if event else 0.0
	if tex:
		_status.visible = true
		_status.modulate.a = move_toward(_status.modulate.a, 1.0, delta * 8.0)
		_state_label.text = text if car.in_beam() else ""   # (in a beam: how to get out)
	else:
		# Nothing (or no banner for it): fade the last one out, text fallback.
		_status.modulate.a = move_toward(_status.modulate.a, 0.0, delta * 6.0)
		_status.visible = _status.modulate.a > 0.01
		_state_label.text = text
