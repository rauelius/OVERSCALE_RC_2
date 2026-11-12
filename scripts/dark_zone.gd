class_name DarkZone
extends Area3D
## Somewhere properly dark (a railway tunnel, deep woods at night): while
## your car is inside, the sky light and the sun fade right down so only
## lamps, fire and headlights light the way. Fades back on the way out.

@export var size := Vector3(20, 12, 40)
@export var ambient := 0.06        ## sky light inside (the track's is ~0.8)
@export var sun := 0.05            ## sun energy inside
@export var fade := 0.5            ## seconds
## Pitch black: the fog goes black too and the sky stops lighting anything,
## so only lamps and headlights show (Dudleytown's cursed passage).
@export var black := false
## Headlights this many times brighter in here (so they cut the black).
@export var beam_boost := 4.0
## (Nov 10, the Finale) A colour to wash the fog to while inside (alpha 0 =
## none): deep blue under the sea, red in the fire realm; and its density.
@export var tint := Color(0, 0, 0, 0)
@export var tint_density := 0.0
## Take the light outside again each time you come in (a day/night cycle).
## Off: always come back to the track's light from the start (the Finale's
## clouds, which sit next to the sky's own RealmZone).
@export var recapture := true
var _base_density := 0.0
var _base_sky_affect := 0.0
var _beam: SpotLight3D
var _beam_base := 0.0

var _inside := 0
var _amount := 0.0
var _env: Environment
var _sun: DirectionalLight3D
var _base_ambient := 0.0
var _base_sun := 0.0
var _base_bg := 1.0
var _base_fog := Color.WHITE
var _base_sky_contrib := 1.0
## Several zones can overlap; only one drives the lighting at a time.
static var _active: DarkZone


func _ready() -> void:
	add_to_group("dark_zones")
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	add_child(cs)
	body_entered.connect(_on_enter)
	body_exited.connect(func(b): if b is RCCar and not (b as RCCar).bot: _inside = maxi(_inside - 1, 0))
	var root := owner if owner else get_parent()
	var we := root.find_child("WorldEnvironment", true, false) as WorldEnvironment
	if we:
		_env = we.environment
		_base_ambient = _env.ambient_light_energy
		_base_bg = _env.background_energy_multiplier
		_base_fog = _env.fog_light_color
		_base_sky_contrib = _env.ambient_light_sky_contribution
		_base_density = _env.fog_density
		_base_sky_affect = _env.fog_sky_affect
	_sun = root.find_child("Sun", true, false) as DirectionalLight3D
	if _sun:
		_base_sun = _sun.light_energy


func _capture_base() -> void:
	if _env:
		_base_density = _env.fog_density
		_base_ambient = _env.ambient_light_energy
		_base_bg = _env.background_energy_multiplier
		_base_fog = _env.fog_light_color
		_base_sky_contrib = _env.ambient_light_sky_contribution
		_base_sky_affect = _env.fog_sky_affect
	if _sun:
		_base_sun = _sun.light_energy


## (Nov 11, the Finale's weather) Everything outside changed (day to a
## stormy night, then a clear day): come back up to these instead.
func rebase_env(ambient_energy: float, sun_energy: float, fog_color: Color, fog_density: float, sky_affect: float) -> void:
	_base_ambient = ambient_energy
	_base_sun = sun_energy
	_base_fog = fog_color
	_base_density = fog_density
	_base_sky_affect = sky_affect


## The zone darkening things right now, if any.
static func active_zone() -> DarkZone:
	return _active


## The light outside changed while we're holding it down (SkyCycle: a new
## time of day): come back up to this instead. True if we're holding it.
func rebase(ambient_energy: float, sun_energy: float) -> bool:
	_base_ambient = ambient_energy
	_base_sun = sun_energy
	return _amount > 0.0


## Is any dark zone darkening things right now?
static func any_active() -> bool:
	return _active != null


func _on_enter(b: Node) -> void:
	if not (b is RCCar) or (b as RCCar).bot:
		return
	_inside += 1
	if black and _beam == null:
		_beam = b.get_node_or_null("Headlights/Beam") as SpotLight3D
		if _beam:
			_beam_base = _beam.light_energy


func _process(delta: float) -> void:
	var target := 1.0 if _inside > 0 else 0.0
	if target > 0.0 and _amount <= 0.0 and recapture:
		_capture_base()   # (the light outside may have changed: day to night)
	if target > 0.0:
		_active = self
	if _active != self and _amount <= 0.0:
		return
	_amount = move_toward(_amount, target, delta / maxf(fade, 0.01))
	if _env:
		_env.ambient_light_energy = lerpf(_base_ambient, ambient, _amount)
		if black:
			if is_instance_valid(_beam):
				_beam.light_energy = lerpf(_beam_base, _beam_base * beam_boost, _amount)
			_env.fog_light_color = _base_fog.lerp(Color.BLACK, _amount)
			_env.ambient_light_sky_contribution = lerpf(_base_sky_contrib, 0.0, _amount)
			_env.background_energy_multiplier = lerpf(_base_bg, 0.0, _amount)
		elif tint.a > 0.0:
			_env.fog_light_color = _base_fog.lerp(Color(tint.r, tint.g, tint.b), _amount)
			_env.fog_density = lerpf(_base_density, tint_density, _amount)
			# (Nov 11) The sky goes the fog's colour too: from under the sea
			# no daylight shows through the water's surface.
			_env.fog_sky_affect = lerpf(_base_sky_affect, 1.0, _amount)
	if _sun:
		_sun.light_energy = lerpf(_base_sun, sun, _amount)
	if _amount <= 0.0 and _active == self:
		_active = null


func _exit_tree() -> void:
	if _env:
		_env.ambient_light_energy = _base_ambient
		if black:
			_env.fog_light_color = _base_fog
			_env.ambient_light_sky_contribution = _base_sky_contrib
			_env.background_energy_multiplier = _base_bg
		elif tint.a > 0.0:
			_env.fog_light_color = _base_fog
			_env.fog_density = _base_density
			_env.fog_sky_affect = _base_sky_affect
	if _sun:
		_sun.light_energy = _base_sun
