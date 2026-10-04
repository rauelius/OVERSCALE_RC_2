class_name DarkZone
extends Area3D
## Somewhere properly dark (a railway tunnel, deep woods at night): while
## your car is inside, the sky light and the sun fade right down so only
## lamps, fire and headlights light the way. Fades back on the way out.

@export var size := Vector3(20, 12, 40)
@export var ambient := 0.06        ## sky light inside (the track's is ~0.8)
@export var sun := 0.05            ## sun energy inside
@export var fade := 0.5            ## seconds

var _inside := 0
var _amount := 0.0
var _env: Environment
var _sun: DirectionalLight3D
var _base_ambient := 0.0
var _base_sun := 0.0
var _base_bg := 1.0
## Several zones can overlap; only one drives the lighting at a time.
static var _active: DarkZone


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	add_child(cs)
	body_entered.connect(func(b): if b is RCCar and not (b as RCCar).bot: _inside += 1)
	body_exited.connect(func(b): if b is RCCar and not (b as RCCar).bot: _inside = maxi(_inside - 1, 0))
	var root := owner if owner else get_parent()
	var we := root.find_child("WorldEnvironment", true, false) as WorldEnvironment
	if we:
		_env = we.environment
		_base_ambient = _env.ambient_light_energy
		_base_bg = _env.background_energy_multiplier
	_sun = root.find_child("Sun", true, false) as DirectionalLight3D
	if _sun:
		_base_sun = _sun.light_energy


func _process(delta: float) -> void:
	var target := 1.0 if _inside > 0 else 0.0
	if target > 0.0:
		_active = self
	if _active != self and _amount <= 0.0:
		return
	_amount = move_toward(_amount, target, delta / maxf(fade, 0.01))
	if _env:
		_env.ambient_light_energy = lerpf(_base_ambient, ambient, _amount)
	if _sun:
		_sun.light_energy = lerpf(_base_sun, sun, _amount)
	if _amount <= 0.0 and _active == self:
		_active = null


func _exit_tree() -> void:
	if _env:
		_env.ambient_light_energy = _base_ambient
	if _sun:
		_sun.light_energy = _base_sun
