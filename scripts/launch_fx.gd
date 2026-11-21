class_name LaunchFx
extends Node
## (Nov 19, Rauel; design/launch-charge-nov19.md) The race start's look and
## sound for one car: the charge (gas at "3" and held) makes the body
## tremble and rock over a slight rear squat while the engine revs; letting
## go settles it; gas too late to charge gives a little throttle shudder; at
## GO a charged launch snaps the nose up with a big exhaust flare (a perfect
## start: a small pop). Only the look and sound: the rewards are the car's
## (charged_start, start_boost).
##
## The car reads pitch / roll / yaw / lift (the body's offsets), spin (the
## rear wheels) and the camera fields; CarEffects reads charge_fx and lod_fx.
## Made by RaceManager for each racer at the countdown (races only).

## The body's offsets this frame (radians, metres: the car adds them).
var pitch := 0.0
var roll := 0.0
var yaw := 0.0
var lift := 0.0
## The rear wheels' spin in place (0..1).
var spin := 0.0
## For CarEffects: how strong the charging effects are (0..1), and the
## particles' share by distance (1 near, 0 far).
var charge_fx := 0.0
var lod_fx := 1.0
## For the chase camera (local players only): a vertical shake (metres) and
## the GO kick backward (metres).
var cam_shake := 0.0
var cam_kick := 0.0
## (Nov 20, Rauel: BattlesVille's rev-up shakes harder) How strong the charge's
## tremble and camera shake are: 1 = racing's.
var intensity := 1.0
## (Nov 21, Rauel: BattlesVille) The camera's shake on its own (x racing's),
## and a left-right tilt (degrees at full charge) rocking with the engine,
## faster as the charge builds. 0 = none (the other modes).
var cam_k := 1.0
var tilt_deg := 0.0
var cam_tilt := 0.0         ## radians this frame (the chase camera rolls by it)

var car: RCCar
## The car's height (for the squat and tremble, which are a share of it).
var _h := 0.6
var _t := 0.0
## Envelopes: the tremble, the squat and the wheelspin follow the charge up,
## and settle at their own speeds when it's let go.
var _trem := 0.0
var _squat := 0.0
var _squat_v := 0.0     # (a spring, for the one tiny rebound)
var _rev := 0.0         # the engine (0 idle .. 1 full)
var _shudder := 0.0     # gas too late: a short shudder, then a light vibration
var _rev_light := 0.0
## The GO pose: time since GO, and which ("charged", "perfect", "").
var _go_t := 99.0
var _go_kind := ""
var _engines: Array[AudioStreamPlayer3D] = []
var _engine_gain := 0.0
var _out_t := 99.0      # the engine after GO: a dip, a rise, then it fades
var _local := false

const LOOPS := ["res://assets/sfx/engine_idle_loop.wav", "res://assets/sfx/engine_low_loop.wav", "res://assets/sfx/engine_mid_loop.wav"]
const DEG := PI / 180.0


## Makes (or returns) `c`'s LaunchFx. `local`: a player on this computer
## (the camera effects and full engine volume).
static func attach(c: RCCar, local: bool) -> LaunchFx:
	if c.launch_fx and is_instance_valid(c.launch_fx):
		c.launch_fx._local = local
		return c.launch_fx
	var fx := LaunchFx.new()
	fx.name = "LaunchFx"
	fx.car = c
	fx._local = local
	c.launch_fx = fx
	c.add_child(fx)
	return fx


func _ready() -> void:
	var body := car.get_node_or_null("Body") as Node3D
	if body:
		var box := AABB()
		var first := true
		for m in body.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			if mi.mesh == null:
				continue
			var b := body.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
			box = b if first else box.merge(b)
			first = false
		if not first:
			_h = clampf(box.size.y, 0.25, 2.5)


## GO: "charged" (the big launch) or "perfect" (the small pop).
func launch(kind: String) -> void:
	_go_kind = kind
	_go_t = 0.0
	# The GO pose takes over from the pose it's in now (the charge's squat
	# and rocking stop: no hold, no leftover wobble).
	_go_from = Vector2(pitch, lift)
	if kind == "charged":
		_trem = 0.0
		_squat = 0.0
		_squat_v = 0.0
	_out_t = 0.0 if _rev > 0.05 else 99.0
	if car._fx:
		car._fx.launch_burst(kind, lod_fx)
	if kind == "charged":
		_play_once(Synth.bark(), -4.0 if _local else -12.0)
		_chirp_at = randf_range(0.05, 0.12)
	else:
		_play_once(Synth.bark(), -9.0 if _local else -16.0, 1.25)


var _chirp_at := -1.0
var _go_from := Vector2.ZERO   # (pitch, lift) when GO came


func _process(delta: float) -> void:
	if not is_instance_valid(car):
		return
	_t += delta
	var charge := car.launch_charge
	var rev_in := car.launch_rev
	# --- the envelopes (rising with the charge; settling when let go)
	if charge > 0.0:
		_trem = move_toward(_trem, charge, delta * 3.0)
		_squat = move_toward(_squat, 1.0, delta * 2.5)   # (eases in as charging starts)
		_squat_v = 0.0
		spin = charge
	else:
		_trem = move_toward(_trem, 0.0, delta / 0.12)          # tremble: 0.1-0.15 s
		# The squat relaxes over ~0.22 s with one tiny rebound (a soft spring).
		var k := 256.0
		var damp := 26.0
		_squat_v += (-k * _squat - damp * _squat_v) * delta
		_squat += _squat_v * delta
		if absf(_squat) < 0.002 and absf(_squat_v) < 0.02:
			_squat = 0.0
			_squat_v = 0.0
		spin = move_toward(spin, 0.0, delta / 0.2)              # wheelspin: 0.15-0.25 s
	# Gas too late to charge: a short shudder, then a light vibration.
	if rev_in > 0.0 and _rev_light <= 0.0:
		_shudder = 1.0
	_rev_light = rev_in
	_shudder = move_toward(_shudder, 0.0, delta * 4.0)
	var rev_target := maxf(charge, 0.35 * rev_in + 0.25 * _shudder)
	_rev = move_toward(_rev, rev_target, delta * (2.0 if rev_target > _rev else 1.0 / 0.25))
	charge_fx = charge if charge > 0.0 else move_toward(charge_fx, 0.0, delta * 10.0)

	# --- distance (blended): particles 1 → 0.5 at 25-50 m, off for the
	# charge past 50 m; the tremble fades 25-80 m; the squat and GO pose last
	# to 80 m.
	var d := _camera_distance()
	lod_fx = clampf(1.0 - (d - 25.0) / 50.0, 0.0, 1.0) if d < 50.0 else 0.0
	var trem_lod := clampf(1.0 - (d - 25.0) / 55.0, 0.0, 1.0)
	var pose_lod := 1.0 if d < 80.0 else 0.0

	# --- the body
	var a := _trem * trem_lod
	var lv := 0.3 * maxf(rev_in, _shudder) * trem_lod   # (the throttle-only vibration)
	var hz := 10.0 + 1.5 * _trem
	var rock := sin(_t * TAU * 2.5)
	var buzz := sin(_t * TAU * hz) * 0.7 + sin(_t * TAU * hz * 1.37 + 1.3) * 0.3
	var squat_pitch := lerpf(0.5, 1.0, _trem) * DEG * _squat * pose_lod
	pitch = squat_pitch + (rock * lerpf(1.0, 2.0, a) * DEG * a + buzz * 0.25 * DEG * lv) * intensity
	lift = -lerpf(0.01, 0.02, _trem) * _h * _squat * pose_lod + buzz * lerpf(0.0025, 0.005, a) * _h * maxf(a, lv) * intensity
	roll = (sin(_t * TAU * 1.7 + 0.4) * 0.6 + sin(_t * TAU * 3.1 + 2.0) * 0.4) * lerpf(0.3, 0.7, a) * DEG * maxf(a, lv * 0.5) * intensity
	yaw = sin(_t * TAU * 2.1 + 0.9) * 0.2 * DEG * a

	# --- the GO pose: a quick weight transfer, no hold at the peak
	if _go_t < 0.6:
		_go_t += delta
		var p := 0.0
		var dip := 0.0
		if _go_kind == "charged":
			# From where it was, up to 2.5° and the deepest squat by 0.07 s;
			# back by 0.25 s; one tiny rebound; settled at 0.36 s.
			if _go_t < 0.07:
				var k := smoothstep(0.0, 0.07, _go_t)
				p = lerpf(rad_to_deg(_go_from.x), 2.5, k)
				dip = lerpf(-_go_from.y, 0.03 * _h, k)
			elif _go_t < 0.25:
				var k := 1.0 - smoothstep(0.07, 0.25, _go_t)
				p = 2.5 * k
				dip = 0.03 * _h * k
			elif _go_t < 0.36:
				p = -0.4 * sin((_go_t - 0.25) / 0.11 * PI)
			pitch = p * DEG * pose_lod
			lift = -dip * pose_lod
		elif _go_kind == "perfect":
			if _go_t < 0.04:
				p = smoothstep(0.0, 0.04, _go_t)
			elif _go_t < 0.18:
				p = 1.0 - smoothstep(0.04, 0.18, _go_t)
			pitch += p * DEG * pose_lod
	# --- the camera (the car's own player only)
	cam_shake = 0.0
	cam_kick = 0.0
	cam_tilt = 0.0
	if _local:
		# None early; up to ~5 mm (about 0.5-1 px at 1080p) at full charge,
		# vertical, at the tremble's speed.
		cam_shake = sin(_t * TAU * hz) * 0.005 * smoothstep(0.6, 1.0, _trem) * cam_k
		cam_tilt = sin(_t * TAU * (1.5 + 2.5 * _trem)) * tilt_deg * DEG * _trem
		if _go_t < 0.3 and _go_kind != "":
			var amt := 0.07 if _go_kind == "charged" else 0.035
			cam_kick = amt * (smoothstep(0.0, 0.05, _go_t) if _go_t < 0.05 else 1.0 - smoothstep(0.05, 0.23, _go_t))
	if _chirp_at >= 0.0 and _go_t >= _chirp_at:
		_chirp_at = -1.0
		var dirt := car.surface in ["dirt", "grass", "sand", "gravel", "snow", "mud"]
		_play_once(Synth.scuff() if dirt else Synth.chirp(), -14.0 if _local else -20.0)
	_update_engine(delta)


## Distance to the nearest player camera.
func _camera_distance() -> float:
	var best := INF
	for c in car.get_tree().get_nodes_in_group("chase_camera"):
		if c is Node3D and (c as Node3D).is_inside_tree():
			best = minf(best, (c as Node3D).global_position.distance_to(car.global_position))
	if best == INF:
		var cam := car.get_viewport().get_camera_3d()
		best = cam.global_position.distance_to(car.global_position) if cam else 0.0
	return best


# ------------------------------------------------------------ the engine
## The rev from the idle → low → mid loops, crossfaded, driven by the charge
## (not the speed). The last 20% of a charge adds a ±1% flutter at 6-8 Hz.
## After GO: a tiny dip, a rise, then it ducks out under the boost sound.
func _update_engine(delta: float) -> void:
	var want := _rev > 0.02 or _out_t < 1.0
	if want and _engines.is_empty():
		for p in LOOPS:
			var a := AudioStreamPlayer3D.new()
			a.stream = load(p)
			a.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
			a.unit_size = 8.0 if _local else 3.0
			a.volume_db = -80.0
			add_child(a)
			a.play()
			_engines.append(a)
	if _engines.is_empty():
		return
	var r := _rev
	var p := 0.85 + 0.3 * r
	if _out_t < 1.0:
		_out_t += delta
		# a tiny dip as the tyres catch, then a rise, ducking away
		p = (0.85 + 0.3 * r) * (0.94 if _out_t < 0.06 else 1.0 + 0.25 * smoothstep(0.06, 0.4, _out_t))
		r = maxf(r, 1.0 - smoothstep(0.2, 1.0, _out_t))
	elif r > 0.8:
		var fl := smoothstep(0.8, 1.0, r)
		p *= 1.0 + 0.01 * fl * (sin(_t * TAU * 7.0) * 0.7 + sin(_t * TAU * 5.3 + 1.1) * 0.3)
	var base := -6.0 if _local else -16.0   # (others' engines softer)
	if _out_t < 1.0:
		base -= 6.0   # (under the boost sound)
	var w := [clampf(1.0 - r * 2.0, 0.0, 1.0), clampf(1.0 - absf(r - 0.5) * 2.0, 0.0, 1.0), clampf(r * 2.0 - 1.0, 0.0, 1.0)]
	var any := 0.0
	for i in _engines.size():
		var e := _engines[i]
		var g := float(w[i]) * (0.6 + 0.4 * r) if (_rev > 0.02 or _out_t < 1.0) else 0.0
		any = maxf(any, g)
		e.volume_db = linear_to_db(maxf(g, 0.0001)) + base
		e.pitch_scale = maxf(p, 0.1)
	if any <= 0.0 and _out_t >= 1.0 and _rev <= 0.02:
		for e in _engines:
			e.queue_free()
		_engines.clear()


func _play_once(stream: AudioStream, db: float, pitch_scale := 1.0) -> void:
	if stream == null:
		return
	var a := AudioStreamPlayer3D.new()
	a.stream = stream
	a.volume_db = db
	a.pitch_scale = pitch_scale
	a.unit_size = 8.0 if _local else 3.0
	a.bus = "SFX" if AudioServer.get_bus_index("SFX") >= 0 else "Master"
	add_child(a)
	a.play()
	a.finished.connect(a.queue_free)


## The short sounds the game didn't have, made in code (like the item tick).
class Synth:
	static var _bark: AudioStreamWAV
	static var _chirp: AudioStreamWAV
	static var _scuff: AudioStreamWAV

	## A short exhaust bark: a low thump with a burst of noise.
	static func bark() -> AudioStreamWAV:
		if _bark == null:
			_bark = _make(0.16, func(t: float, n: float) -> float:
				var env := exp(-t * 28.0)
				return (sin(TAU * 70.0 * t) * 0.6 + n * 0.55) * env)
		return _bark

	## One quick catch of grip on a hard road.
	static func chirp() -> AudioStreamWAV:
		if _chirp == null:
			_chirp = _make(0.08, func(t: float, n: float) -> float:
				var f := lerpf(1900.0, 1300.0, t / 0.08)
				var env := sin(PI * t / 0.08)
				return (sin(TAU * f * t) * 0.5 + n * 0.25) * env * 0.7)
		return _chirp

	## On dirt: a soft scuff.
	static func scuff() -> AudioStreamWAV:
		if _scuff == null:
			var lp := [0.0]
			_scuff = _make(0.1, func(t: float, n: float) -> float:
				lp[0] = lerpf(lp[0], n, 0.25)
				return lp[0] * sin(PI * t / 0.1) * 0.9)
		return _scuff

	static func _make(seconds: float, f: Callable) -> AudioStreamWAV:
		var rate := 22050
		var n := int(seconds * rate)
		var data := PackedByteArray()
		data.resize(n * 2)
		var rng := RandomNumberGenerator.new()
		rng.seed = 19
		for i in n:
			var v := clampf(float(f.call(float(i) / rate, rng.randf_range(-1.0, 1.0))), -1.0, 1.0)
			data.encode_s16(i * 2, int(v * 32000.0))
		var w := AudioStreamWAV.new()
		w.format = AudioStreamWAV.FORMAT_16_BITS
		w.mix_rate = rate
		w.stereo = false
		w.data = data
		return w
