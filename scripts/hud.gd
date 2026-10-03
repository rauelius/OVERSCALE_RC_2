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


func _ready() -> void:
	$ControlsLabel.visible = show_controls


func _process(_delta: float) -> void:
	if not car:
		return
	_speed_label.text = "%d" % roundi(car.velocity.length() * 3.0)
	_boost_bar.value = car.boost

	var state := ""
	if car.is_grinding:
		state = "GRIND!"
	elif car.is_turbo():
		state = "BOOST!"
	elif car.is_drifting:
		state = "DRIFT"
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
