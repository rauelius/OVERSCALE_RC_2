class_name CarAudio
extends Node3D
## All of a car's sounds. Add as a child of an RCCar; it reads the car's
## state every frame and listens to its events.
##
## Every sound is a file in assets/sfx/. To swap in a better recording,
## replace the file with one of the same name (any .wav or .ogg works if
## you also change the extension here).

## Overall loudness of this car (dB). Lower it for AI cars later.
@export var volume_offset_db := 0.0

@export_group("Engine")
## The engine sound files: <prefix>_idle_loop.wav, _low_loop, _mid_loop,
## _high_loop (steady recordings at the RPMs below) and _off_loop (engine
## braking / off the gas). Any that are missing are skipped (an RPM of 0
## also skips one). Give a car its own engine with its own prefix.
## Now: a Ford Mustang V8 (SoundBits library), idle / low / mid only.
@export var engine_prefix := "engine"
## The RPM each recording was made at (idle, low, mid, high), and the
## off-the-gas recording. Set these to match the recordings so the pitch is right.
@export var layer_rpm := PackedFloat32Array([660.0, 1155.0, 1680.0, 0.0])
@export var off_layer_rpm := 0.0
@export var idle_rpm := 700.0
@export var redline_rpm := 3800.0
## Shift up at this RPM. Shift down below shift_down_rpm off the gas, or
## below kickdown_rpm on the gas (so it doesn't lug in a tall gear).
@export var shift_up_rpm := 3600.0
@export var shift_down_rpm := 1600.0
@export var kickdown_rpm := 2300.0
## The car's speed at redline in each gear (game speed units). Normal top
## speed (32) cruises in 4th around 5,500 RPM; boost and Battery Surge use
## 5th and 6th.
@export var gear_top_speed := PackedFloat32Array([13.0, 22.0, 32.0, 44.0, 56.0, 68.0])
## Chance of an exhaust pop on a full-throttle upshift.
@export var backfire_chance := 0.35
## Engine loudness (dB) at full throttle; off the gas is quieter.
@export var engine_db := -12.0
## (Nov 22) The engine's pitch, times this (a 3x Tour boss: 0.7, deeper).
var pitch_mul := 1.0

## Engine voices: file prefix -> the RPMs of its idle/low/mid/high loops.
## "engine" is the Mustang V8 (SoundBits); the others are cut from Rauel's
## friends' cars by tools/make_engine_voices.py (RPMs from engine_voices.json).
const VOICES := {
	"engine": [660.0, 1155.0, 1680.0, 0.0],
	"civic": [933.0, 1354.0, 1965.0, 2850.0],   # Car 01 Jeffs Civic
	"impala": [1410.0, 1548.0, 1704.0, 1886.0],   # Car 02 Carls Impala
	"rx7": [1246.0, 1493.0, 1770.0, 2135.0],   # Car 04 Berts RX-7
	"dodge": [1487.0, 1500.0, 1646.0, 1789.0],   # (Nov 10) Rauel's Dodge: Doctrine, the Finale
}

const SFX := "res://assets/sfx/"
## Loudness of each surface's rolling sound at low speed (dB).
const ROLL_DB := {"asphalt": -20.0, "wood": -16.0, "sand": -17.0, "magnetic": -19.0, "grass": -18.0}
## Extra takes of a one-shot (<name>_2.wav, ...): one is picked at random.
## land/bail: Rauel's toy-car landings next to the bought pack sounds.
const TAKES := {"land": ["land", "land_2", "land_3"], "bail": ["bail", "bail_2"]}

var _car: RCCar
var _layers: Array[AudioStreamPlayer3D] = []   # the recordings found, low to high
var _layer_rpms: Array[float] = []
var _off_layer: AudioStreamPlayer3D   # null if there's no off-the-gas recording
## Engine state (read by tests and the HUD later).
var rpm := 900.0
var gear := 1
var _shift_left := 0.0     # seconds left in a gear change
var _limiter_t := 0.0
var _load := 1.0           # 1 = on the gas, 0 = off
var _roll := {}            # surface name -> rolling-sound player
var _skid: AudioStreamPlayer3D
var _dirt_skid: AudioStreamPlayer3D
var _wind: AudioStreamPlayer3D
var _boost: AudioStreamPlayer3D
var _grind: AudioStreamPlayer3D
var _scrape: AudioStreamPlayer3D
var _scrape_amount := 0.0
var _oneshots: Array[AudioStreamPlayer3D] = []
var _streams := {}
var _takes := {}           # sound -> [AudioStream, ...] (see TAKES)
var _was_turbo := false


func _ready() -> void:
	_car = get_parent() as RCCar
	for n in ["jump", "land", "bail", "pad", "ring", "boost_start", "gear_shift", "backfire", "wall_hit", "car_bump"]:
		if ResourceLoader.exists(SFX + n + ".wav"):
			_streams[n] = load(SFX + n + ".wav")
	for n in TAKES:
		var list: Array[AudioStream] = []
		for f in TAKES[n]:
			if ResourceLoader.exists(SFX + f + ".wav"):
				list.append(load(SFX + f + ".wav"))
		if list.size() > 1:
			_takes[n] = list
	# The engine waits a frame: the car picks its voice in its own _ready
	# (after this one runs).
	_build_engine.call_deferred()
	rpm = idle_rpm
	# One rolling sound per surface; they crossfade as you drive between them.
	_roll = {
		"asphalt": _loop("road_loop", -80.0),
		"wood": _loop("wood_roll_loop", -80.0),
		"sand": _loop("sand_roll_loop", -80.0),
		"magnetic": _loop("magnet_roll_loop", -80.0),
		"grass": _loop("grass_roll_loop", -80.0),
	}
	_skid = _loop("skid_loop", -80.0)
	_dirt_skid = _loop("dirt_skid_loop", -80.0)
	_wind = _loop("wind_rush_loop", -80.0)
	_boost = _loop("boost_loop", -80.0)
	_grind = _loop("grind_loop", -80.0)
	_scrape = _loop("wall_scrape_loop", -80.0)
	_car.scraping.connect(func(a: float, _p: Vector3, _n: Vector3): _scrape_amount = a)
	_car.hyper_changed.connect(func(on: bool): if on: _play("boost_start", 0.0, 0.78))
	for i in 4:
		var p := _player()
		_oneshots.append(p)
	_car.jumped.connect(func(): _play("jump", -6.0, randf_range(0.95, 1.08)))
	_car.landed.connect(_on_landed)
	_car.bailed.connect(func(): _play("bail", -2.0))
	_car.pad_boosted.connect(func(): _play("pad", -5.0))
	_car.ring_boosted.connect(func(): _play("ring", -4.0))
	_car.grind_started.connect(func(): _play("land", -10.0, 1.4))
	# Knocks: louder the harder the hit; scrapes along a wall stay quiet.
	_car.wall_hit.connect(func(v: float): _play("wall_hit", clampf(remap(v, 6.0, 40.0, -14.0, -2.0), -14.0, -2.0), randf_range(0.92, 1.08)))
	_car.car_bumped.connect(func(v: float): _play("car_bump", clampf(remap(v, 2.0, 25.0, -14.0, -3.0), -14.0, -3.0), randf_range(0.9, 1.1)))
	_car.respawned.connect(func():
		_was_turbo = false
		gear = _gear_for(_car.velocity.length())
		rpm = _rpm_in(gear, _car.velocity.length()))


func _process(delta: float) -> void:
	if _car == null:
		return
	var speed := _car.velocity.length()
	var frac := clampf(speed / _car.max_speed, 0.0, 1.6)
	var throttle := _car._strength("accelerate") if _car.controls_enabled else 0.0
	var grounded := _car.is_on_floor() or _car.is_grinding

	_update_engine(speed, throttle, grounded, delta)

	# Tires rolling: a different sound for each surface, crossfaded.
	var rolling := _car.is_on_floor() and not _car.is_grinding and speed > 1.0
	var surf := _car.surface
	if _car.mud_until > Time.get_ticks_msec():
		surf = "mud"
	if surf in ["wet_sand", "soft_sand", "mud", "thick_mud"]:
		surf = "sand"
	elif surf == "carpet":
		surf = "wood"
	elif surf == "leaf":
		surf = "grass"
	if not _roll.has(surf):
		surf = "asphalt"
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
	_set_vol(_boost, (-4.0 if _car.is_hyper else -7.0) if turbo else (-15.0 if _car.is_hovering else -80.0), delta, 10.0)
	_boost.pitch_scale = 0.9 if _car.is_hyper else 1.0

	# Scraping along a wall: grinding metal, louder and brighter the faster.
	_set_vol(_scrape, (-16.0 + 12.0 * _scrape_amount) if _scrape_amount > 0.05 else -80.0, delta, 18.0)
	_scrape.pitch_scale = 0.8 + 0.4 * _scrape_amount

	# Grinding scrape: louder and harsher the more you lean.
	if _car.is_grinding:
		var lean := absf(_car.grind_balance)
		_set_vol(_grind, -9.0 + 5.0 * lean, delta, 20.0)
		_grind.pitch_scale = 0.85 + 0.35 * minf(frac, 1.2) + 0.15 * lean
	else:
		_set_vol(_grind, -80.0, delta, 20.0)


# ------------------------------------------------------------ engine
# A simple gearbox: speed and the current gear give the RPM; the RPM picks
# which recordings play (crossfading between the two nearest) and how much
# each is sped up or slowed down.

func _update_engine(speed: float, throttle: float, grounded: bool, delta: float) -> void:
	var on_gas := throttle > 0.1 or _car.is_turbo()
	_load = lerpf(_load, 1.0 if on_gas else 0.0, 1.0 - exp(-10.0 * delta))
	var top := gear_top_speed[gear - 1]
	var target := idle_rpm + (redline_rpm - idle_rpm) * clampf(absf(speed) / top, 0.0, 1.0)
	if not grounded and not _car.is_grinding:
		# Wheels off the ground: the engine spins free.
		target = lerpf(rpm, redline_rpm * 0.97 if on_gas else idle_rpm * 1.6, 0.6)
	elif _car.is_drifting:
		target += 700.0 * throttle   # wheelspin
	if not on_gas and grounded:
		target = maxf(target, idle_rpm)

	# Shift gears (only with the wheels on the ground).
	_shift_left = maxf(_shift_left - delta, 0.0)
	if grounded and _shift_left <= 0.0:
		var shift_target := idle_rpm + (redline_rpm - idle_rpm) * clampf(absf(speed) / top, 0.0, 1.0)
		if shift_target > shift_up_rpm and gear < gear_top_speed.size():
			_shift(1, throttle)
		elif shift_target < lerpf(shift_down_rpm, kickdown_rpm, throttle) and gear > 1:
			var lower := idle_rpm + (redline_rpm - idle_rpm) * clampf(absf(speed) / gear_top_speed[gear - 2], 0.0, 1.0)
			if lower < shift_up_rpm - 400.0:
				_shift(-1, throttle)

	# RPM chases the target: fast on the gas, slower when lifting, and it
	# drops quickly while the clutch is in during an upshift.
	var rate := 14.0 if target > rpm else 6.0
	if _shift_left > 0.0:
		rate = 22.0
	rpm = lerpf(rpm, target, 1.0 - exp(-rate * delta))
	# Rev limiter: bounce off redline.
	if rpm > redline_rpm - 60.0 and on_gas:
		_limiter_t += delta
		rpm = redline_rpm - (180.0 if fmod(_limiter_t, 0.07) < 0.035 else 0.0)
	rpm = clampf(rpm, idle_rpm * 0.9, redline_rpm)

	# Crossfade the two recordings nearest this RPM (equal power).
	var weights := _layer_weights(rpm)
	var base := engine_db - 5.0 * (1.0 - _load) - (4.0 if _shift_left > 0.06 else 0.0)
	for i in _layers.size():
		var p := _layers[i]
		var w: float = weights[i]
		_set_vol(p, (base + linear_to_db(w)) if w > 0.01 else -80.0, delta, 20.0)
		p.pitch_scale = clampf(rpm / _layer_rpms[i], 0.4, 3.0) * pitch_mul
	# Off the gas: engine-braking burble, above idle only.
	if _off_layer:
		var off := (1.0 - _load) * clampf((rpm - idle_rpm * 1.4) / 1500.0, 0.0, 1.0)
		_set_vol(_off_layer, (engine_db - 4.0 + linear_to_db(off)) if off > 0.02 else -80.0, delta, 12.0)
		_off_layer.pitch_scale = clampf(rpm / off_layer_rpm, 0.4, 3.0) * pitch_mul


func _build_engine() -> void:
	var voice := str(_car.get("engine_voice")) if _car.get("engine_voice") else ""
	if voice != "" and VOICES.has(voice):
		engine_prefix = voice
		layer_rpm = PackedFloat32Array(VOICES[voice])
	var parts := ["idle", "low", "mid", "high"]
	for i in parts.size():
		var file := "%s_%s_loop" % [engine_prefix, parts[i]]
		if i < layer_rpm.size() and layer_rpm[i] > 0.0 and ResourceLoader.exists(SFX + file + ".wav"):
			_layers.append(_loop(file, -80.0))
			_layer_rpms.append(layer_rpm[i])
	if off_layer_rpm > 0.0 and ResourceLoader.exists(SFX + engine_prefix + "_off_loop.wav"):
		_off_layer = _loop(engine_prefix + "_off_loop", -80.0)


func _rpm_in(g: int, speed: float) -> float:
	return idle_rpm + (redline_rpm - idle_rpm) * clampf(absf(speed) / gear_top_speed[g - 1], 0.0, 1.0)


## The gear you'd be in at this speed (lowest gear below the upshift point).
func _gear_for(speed: float) -> int:
	for g in range(1, gear_top_speed.size() + 1):
		if _rpm_in(g, speed) < shift_up_rpm:
			return g
	return gear_top_speed.size()


func _layer_weights(r: float) -> Array:
	var L := _layer_rpms
	var w := []
	w.resize(L.size())
	w.fill(0.0)
	if L.is_empty():
		return w
	if r <= L[0]:
		w[0] = 1.0
		return w
	for i in L.size() - 1:
		if r <= L[i + 1]:
			var t := (r - L[i]) / (L[i + 1] - L[i])
			w[i] = cos(t * PI * 0.5)
			w[i + 1] = sin(t * PI * 0.5)
			return w
	w[L.size() - 1] = 1.0
	return w


func _shift(dir: int, throttle: float) -> void:
	gear += dir
	_shift_left = 0.12 if dir > 0 else 0.08
	_play("gear_shift", -14.0, randf_range(0.95, 1.05))
	if dir > 0 and throttle > 0.8 and randf() < backfire_chance:
		_play("backfire", -9.0, randf_range(0.9, 1.1))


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
	# Start it now: the player is already in the tree, so autoplay (which
	# only fires on entering the tree) would never start it.
	p.autoplay = true
	if p.is_inside_tree():
		p.play()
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
	if _takes.has(sound):
		stream = _takes[sound].pick_random()
	if stream == null and ResourceLoader.exists(SFX + sound + ".wav"):
		stream = load(SFX + sound + ".wav")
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
