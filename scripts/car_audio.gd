class_name CarAudio
extends Node3D
## All of a car's sounds. Add as a child of an RCCar; it reads the car's
## state every frame and listens to its events.
##
## Every sound is a file in assets/sfx/. To swap in a better recording,
## replace the file with one of the same name (any .wav or .ogg works if
## you also change the extension here).

## Engine pitch at a standstill and at top speed.
@export var engine_pitch_idle := 0.55
@export var engine_pitch_top := 1.55
## Overall loudness of this car (dB). Lower it for AI cars later.
@export var volume_offset_db := 0.0

const SFX := "res://assets/sfx/"
## Loudness of each surface's rolling sound at low speed (dB).
const ROLL_DB := {"asphalt": -20.0, "wood": -16.0, "sand": -17.0, "magnetic": -19.0}

var _car: RCCar
var _engine: AudioStreamPlayer3D
var _roll := {}            # surface name -> rolling-sound player
var _skid: AudioStreamPlayer3D
var _dirt_skid: AudioStreamPlayer3D
var _wind: AudioStreamPlayer3D
var _boost: AudioStreamPlayer3D
var _grind: AudioStreamPlayer3D
var _oneshots: Array[AudioStreamPlayer3D] = []
var _streams := {}
var _was_turbo := false
var _pitch := 0.55


func _ready() -> void:
	_car = get_parent() as RCCar
	for n in ["jump", "land", "bail", "pad", "ring", "boost_start"]:
		_streams[n] = load(SFX + n + ".wav")
	_engine = _loop("engine_loop", -8.0)
	# One rolling sound per surface; they crossfade as you drive between them.
	_roll = {
		"asphalt": _loop("road_loop", -80.0),
		"wood": _loop("wood_roll_loop", -80.0),
		"sand": _loop("sand_roll_loop", -80.0),
		"magnetic": _loop("magnet_roll_loop", -80.0),
	}
	_skid = _loop("skid_loop", -80.0)
	_dirt_skid = _loop("dirt_skid_loop", -80.0)
	_wind = _loop("wind_rush_loop", -80.0)
	_boost = _loop("boost_loop", -80.0)
	_grind = _loop("grind_loop", -80.0)
	for i in 4:
		var p := _player()
		_oneshots.append(p)
	_car.jumped.connect(func(): _play("jump", -6.0, randf_range(0.95, 1.08)))
	_car.landed.connect(_on_landed)
	_car.bailed.connect(func(): _play("bail", -2.0))
	_car.pad_boosted.connect(func(): _play("pad", -5.0))
	_car.ring_boosted.connect(func(): _play("ring", -4.0))
	_car.grind_started.connect(func(): _play("land", -10.0, 1.4))
	_car.respawned.connect(func(): _was_turbo = false)


func _process(delta: float) -> void:
	if _car == null:
		return
	var speed := _car.velocity.length()
	var frac := clampf(speed / _car.max_speed, 0.0, 1.6)
	var throttle := _car._strength("accelerate") if _car.controls_enabled else 0.0
	var grounded := _car.is_on_floor() or _car.is_grinding

	# Engine: pitch follows speed, revs up a little with throttle, spins
	# free (higher) in the air, and screams while boosting.
	var target := lerpf(engine_pitch_idle, engine_pitch_top, minf(frac, 1.0))
	target += 0.12 * throttle
	if not grounded and throttle > 0.1:
		target += 0.25
	if _car.is_turbo():
		target += 0.25
	_pitch = lerpf(_pitch, target, 1.0 - exp(-8.0 * delta))
	_engine.pitch_scale = maxf(_pitch, 0.1)
	_set_vol(_engine, -12.0 + 6.0 * throttle + 3.0 * minf(frac, 1.0), delta)

	# Tires rolling: a different sound for each surface, crossfaded.
	var rolling := _car.is_on_floor() and not _car.is_grinding and speed > 1.0
	var surf := _car.surface if _roll.has(_car.surface) else "asphalt"
	for name in _roll:
		var p: AudioStreamPlayer3D = _roll[name]
		var level: float = float(ROLL_DB.get(name, -14.0)) + 10.0 * minf(frac, 1.0)
		_set_vol(p, level if rolling and name == surf else -80.0, delta, 10.0)
		p.pitch_scale = 0.75 + 0.55 * minf(frac, 1.2)

	# Sliding: rubber squeal on hard surfaces, scrubbing spray in sand.
	var sliding := _car.is_drifting or (_car.is_on_floor() and _car.slide_speed() > 9.0)
	var soft := surf == "sand"
	_set_vol(_skid, -10.0 if sliding and not soft else -80.0, delta, 14.0)
	_set_vol(_dirt_skid, -8.0 if sliding and soft else -80.0, delta, 14.0)

	# Wind rushing past: grows with speed, louder and brighter in the air.
	var airborne := not _car.is_on_floor() and not _car.is_grinding
	var rush := clampf(pow(minf(speed / _car.boost_speed, 1.3), 2.0) + (0.3 if airborne else 0.0), 0.0, 1.4)
	_set_vol(_wind, linear_to_db(maxf(rush * 0.55, 0.0001)) - 4.0, delta, 4.0)
	_wind.pitch_scale = 0.7 + 0.5 * minf(rush, 1.2)

	# Boost rush, plus a whoosh when it kicks in.
	var turbo := _car.is_turbo()
	if turbo and not _was_turbo:
		_play("boost_start", -4.0)
	_was_turbo = turbo
	_set_vol(_boost, -9.0 if turbo else -80.0, delta, 10.0)

	# Grinding scrape: louder and harsher the more you lean.
	if _car.is_grinding:
		var lean := absf(_car.grind_balance)
		_set_vol(_grind, -9.0 + 5.0 * lean, delta, 20.0)
		_grind.pitch_scale = 0.85 + 0.35 * minf(frac, 1.2) + 0.15 * lean
	else:
		_set_vol(_grind, -80.0, delta, 20.0)


func _on_landed(impact: float) -> void:
	if impact < 2.0:
		return
	var loud := clampf(remap(impact, 2.0, 25.0, -16.0, -2.0), -16.0, -2.0)
	_play("land", loud, randf_range(0.9, 1.1))


func _loop(sound: String, db: float) -> AudioStreamPlayer3D:
	var p := _player()
	# Looping is switched on in each *_loop.wav file's import settings.
	p.stream = load(SFX + sound + ".wav")
	p.volume_db = db + volume_offset_db
	p.autoplay = true
	return p


func _player() -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new()
	p.bus = "SFX"
	# The camera is a few units behind the car; keep the car loud and steady
	# from there instead of fading with distance.
	p.unit_size = 25.0
	p.max_db = 3.0
	p.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	p.attenuation_filter_cutoff_hz = 20500.0
	add_child(p)
	return p


func _play(sound: String, db: float, pitch := 1.0) -> void:
	var stream: AudioStream = _streams.get(sound)
	if stream == null:
		return
	for p in _oneshots:
		if not p.playing:
			p.stream = stream
			p.volume_db = db + volume_offset_db
			p.pitch_scale = pitch
			p.play()
			return
	_oneshots[0].stop()
	_oneshots[0].stream = stream
	_oneshots[0].play()


func _set_vol(p: AudioStreamPlayer3D, db: float, delta: float, rate := 8.0) -> void:
	var target := db + volume_offset_db
	p.volume_db = lerpf(p.volume_db, target, 1.0 - exp(-rate * delta))
