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


func _ready() -> void:
	$ControlsLabel.visible = show_controls
	if car:
		car.trick_landed.connect(_on_trick)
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
	_speed_label.text = "%d" % roundi(car.velocity.length() * 3.0)
	_boost_bar.value = car.boost

	var state := ""
	if _trick_left > 0.0:
		state = _trick_text
	elif car.is_grinding:
		state = "GRIND!"
	elif car.wall_ride_left > 0.0 and car.is_on_floor() and car.global_basis.y.y < 0.7:
		state = "WALL RIDE"
	elif car.is_hovering:
		state = "HOVER"
	elif car.is_surging():
		state = "SURGE!"
	elif car.is_towing():
		state = "MAGNET!"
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
