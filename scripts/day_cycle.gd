class_name DayCycle
extends Node
## The light changes lap by lap (Captain Kidd's: morning, late afternoon,
## night). Each lap has its own sun, sky, ambient light and fog; when a new
## lap starts it all slides over to the next set in `blend` seconds.
## (Lap 1's set should match the track's own environment.)

@export var blend := 6.0
## One entry per lap: {"sun_rot", "sun_color", "sun_energy", "ambient",
## "top", "horizon", "ground", "fog"}.
@export var laps: Array[Dictionary] = []

var _env: Environment
var _sky: ProceduralSkyMaterial
var _sun: DirectionalLight3D
var _lap := 1
var _from := {}
var _t := 999.0


func _ready() -> void:
	var root := owner if owner else get_parent()
	var we := root.find_child("WorldEnvironment", true, false) as WorldEnvironment
	if we:
		_env = we.environment
		if _env.sky:
			_sky = _env.sky.sky_material as ProceduralSkyMaterial
	_sun = root.find_child("Sun", true, false) as DirectionalLight3D
	if _env:
		_start = _now()


# The environment belongs to the track scene (shared if the race restarts):
# put lap 1's light back on the way out.
var _start := {}


func _exit_tree() -> void:
	if _start.is_empty() or _env == null:
		return
	_apply(_start, _start, 1.0)


func _process(delta: float) -> void:
	if laps.is_empty() or _env == null:
		return
	var lap := clampi(Weapons.race_lap(get_tree()), 1, laps.size())
	if lap != _lap:
		_lap = lap
		_from = _now()
		_t = 0.0
	if _t >= blend:
		return
	_t += delta
	if DarkZone.any_active():
		return   # in a cave or a hold: carry on once we're out
	var k := smoothstep(0.0, 1.0, clampf(_t / blend, 0.0, 1.0))
	_apply(_from, laps[_lap - 1], k)


func _apply(from: Dictionary, to: Dictionary, k: float) -> void:
	if _sun:
		_sun.rotation_degrees = (from.sun_rot as Vector3).lerp(to.sun_rot, k)
		_sun.light_color = (from.sun_color as Color).lerp(to.sun_color, k)
		_sun.light_energy = lerpf(from.sun_energy, to.sun_energy, k)
	_env.ambient_light_energy = lerpf(from.ambient, to.ambient, k)
	_env.fog_light_color = (from.fog as Color).lerp(to.fog, k)
	if _sky:
		_sky.sky_top_color = (from.top as Color).lerp(to.top, k)
		_sky.sky_horizon_color = (from.horizon as Color).lerp(to.horizon, k)
		_sky.ground_horizon_color = (from.horizon as Color).lerp(to.horizon, k).lerp((from.ground as Color).lerp(to.ground, k), 0.5)
		_sky.ground_bottom_color = (from.ground as Color).lerp(to.ground, k)


func _now() -> Dictionary:
	return {
		"sun_rot": _sun.rotation_degrees if _sun else Vector3.ZERO,
		"sun_color": _sun.light_color if _sun else Color.WHITE,
		"sun_energy": _sun.light_energy if _sun else 1.0,
		"ambient": _env.ambient_light_energy,
		"fog": _env.fog_light_color,
		"top": _sky.sky_top_color if _sky else Color.WHITE,
		"horizon": _sky.sky_horizon_color if _sky else Color.WHITE,
		"ground": _sky.ground_bottom_color if _sky else Color.WHITE,
	}
