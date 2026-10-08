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
var _trick_left := 0.0
var _lines: ColorRect
var _lines_mat: ShaderMaterial
var _map: MiniMap
var _fish: ColorRect
var _fish_mat: ShaderMaterial
var _hyper_t := 0.0
## Rauel's boost meter (replaces the stock BoostBar, which stays hidden).
var boost_meter: BoostHUD
var _portrait: Control
var _portrait_look := 0


func _ready() -> void:
	$ControlsLabel.visible = show_controls and not (_P() != null and _P().multi())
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
				_trick_left = 0.8)
		car.trick_landed.connect(_on_trick)
		car.hyper_changed.connect(func(on: bool):
			if on:
				_trick_text = "HYPER BOOST!"
				_trick_left = 1.4)
		car.slammed.connect(func(to_wall: bool):
			_trick_text = "WALL SLAM!" if to_wall else "SLAM!"
			_trick_left = 0.7)


func _on_trick(flips: int, gain: float) -> void:
	var word := "FLIP" if flips == 1 else ("DOUBLE FLIP" if flips == 2 else "%dx FLIP" % flips)
	_trick_text = "%s!  +%d BOOST" % [word, roundi(gain)]
	_trick_left = 1.6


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
	var fa := move_toward(float(_fish_mat.get_shader_parameter("amount")), fish_want, delta * (3.0 if car.is_hyper else 2.5))
	_fish_mat.set_shader_parameter("amount", fa)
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
	if _trick_left > 0.0:
		state = _trick_text
	elif car.drone_warning_until > Time.get_ticks_msec():
		state = "DRONE INCOMING!"
	elif car.tractor_until > Time.get_ticks_msec():
		state = "TRACTOR BEAM!  BOOST + JUMP!"
	elif car.is_grinding:
		state = "GRIND!"
	elif car.wall_ride_left > 0.0 and car.is_on_floor() and car.global_basis.y.y < 0.7:
		state = "WALL RIDE"
	elif car.is_hovering:
		state = "HOVER"
	elif car.is_sus():
		state = "TRACK-SUS!"
	elif car.is_surging():
		state = "SURGE!"
	elif car.is_towing():
		state = "MAGNET!"
	elif car.is_hyper:
		state = "HYPER BOOST"
	elif car.is_turbo():
		state = "BOOST!"
	elif car.is_drifting:
		state = "DRIFT"
	elif car.drafting > 0.5:
		state = "DRAFT"
	elif car.on_magnetic and car.global_basis.y.dot(Vector3.UP) < 0.7:
		state = "MAGNET"
	_state_label.text = state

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
