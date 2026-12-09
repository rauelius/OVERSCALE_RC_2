class_name RaceReplay
extends Node
## The race replay (Rauel, Oct 8; cameras redone Oct 16 with his Cinematic
## Camera Kit, addons/cinematic_camera): every car's path is recorded from
## GO until a few seconds after you cross the line. After the results it
## plays like TV coverage of your race: a crane shot over the grid, the
## chase camera, trackside cameras the field drives past, low shots beside
## you, a camera waiting where you land a jump, two-shots when someone's
## alongside, and the finish line. The replay knows what happens next, so
## it sets cameras up before the moment. A skips it, RT/accelerate held
## plays it at 3x, the right stick swings the chase camera round the car.
## At the end it fades back to the results.
##
## Only the cars are replayed (their positions, body lean, steering, speed,
## boost, drift, air, rails); thrown items aren't. The cars' own physics are
## switched off while it plays; the wheels turn with the recorded speed, and
## you hear the cars' engines, tyres and boosts (nothing else from the race).

signal done

const RATE := 30.0
## pos 3, rotation 4, body rotation 4, speed 1, flags 1, steering 1
const STRIDE := 17   # (Nov 23: + the car's effect flags, trick glow and chain)
## Flags: 1 turbo, 2 drifting, 4 in the air, 8 on a rail, 16 spinning out.
const F_TURBO := 1
const F_DRIFT := 2
const F_AIR := 4
const F_RAIL := 8
const F_SPIN := 16
## Recording carries on this long after you cross the line (the finish shot).
const AFTER_FINISH := 3.0
## Letterbox while it plays (0 = full screen).
const ASPECT := 2.2

var cars: Array[RCCar] = []
var _data: Array[PackedFloat32Array] = []
var recording := false
var playing := false
var _tick := 0
var _stop_tick := -1
var _t := 0.0
var _len := 0.0
var _focus := 0
var _rig: CinematicRig
var _mark: Marker3D       # where a trackside camera stands
var _old_cam: Camera3D
var _overlay: CanvasLayer
var _black: ColorRect
var _label: Label
var _hidden: Array[CanvasLayer] = []
var _shown_cars: Array[RCCar] = []
var _shot := ""
var _shot_t := 0.0
var _shot_len := 0.0
var _side := 1.0
var _ending := false
var _prefix := ""
var _orbit := 0.0
var _chase_base := Vector3.ZERO
var _cycle := 0
var _finish_t := -1.0
var _jump_done := -99.0
var _rate := 1.0
var _lost_t := 0.0
## (Tests) each camera used: "kind@replay seconds".
var shots_used: Array[String] = []
## (Nov 23, Rauel Q17-Q27) Moments to show again, per car: [time, kind, n]
## (kind: "trick" with its chain, "land" with the tricks, "hit").
var _events: Array = []
var _ev_next: Array[int] = []
var _fx_was: Array[int] = []
var _route_t := 0.0
## (Q29-Q31) How long the low camera has been unable to see the car.
var _low_lost_t := 0.0


func start_recording(race_cars: Array) -> void:
	cars.clear()
	_data.clear()
	_events.clear()
	for c in race_cars:
		cars.append(c as RCCar)
		_data.append(PackedFloat32Array())
		_events.append([])
		var car := c as RCCar
		# (Nov 23) Tricks and hits, to show again in the replay.
		if not car.air_trick_done.is_connected(_rec_trick):
			car.air_trick_done.connect(_rec_trick.bind(car))
			car.air_trick_landed.connect(_rec_land.bind(car))
			car.hit_taken.connect(_rec_hit.bind(car))
	recording = true
	_tick = 0
	_stop_tick = -1


func _rec_now() -> float:
	return _tick / float(Engine.physics_ticks_per_second)


func _rec(car: RCCar, kind: String, n: int) -> void:
	if not recording or playing:
		return
	var i := cars.find(car)
	if i >= 0 and i < _events.size():
		(_events[i] as Array).append([_rec_now(), kind, n])


func _rec_trick(_name: String, chain: int, _gain: float, car: RCCar) -> void:
	_rec(car, "trick", chain)


func _rec_land(tricks: int, car: RCCar) -> void:
	_rec(car, "land", tricks)


func _rec_hit(car: RCCar) -> void:
	_rec(car, "hit", 0)


## You crossed the line: keep recording a few seconds more (the finish shot),
## then stop (so the replay doesn't end on cars coasting into walls).
func stop_recording_soon() -> void:
	if recording and _stop_tick < 0:
		_stop_tick = _tick + int(AFTER_FINISH * Engine.physics_ticks_per_second)
		_finish_t = _tick / float(Engine.physics_ticks_per_second)


func _physics_process(_delta: float) -> void:
	if not recording or playing:
		return
	_tick += 1
	if _stop_tick >= 0 and _tick >= _stop_tick:
		recording = false
		return
	if _tick % maxi(int(Engine.physics_ticks_per_second / RATE), 1) != 0:   # (Nov 16: the step rate can be 30 on phones)
		return
	for i in cars.size():
		var c := cars[i]
		if not is_instance_valid(c):
			continue
		var p := c.global_position
		var q := c.global_basis.get_rotation_quaternion()
		var body := c.get_node_or_null("Body") as Node3D
		var bq := body.quaternion if body else Quaternion.IDENTITY
		var flags := 0
		if c.is_turbo(): flags |= F_TURBO
		if c.is_drifting: flags |= F_DRIFT
		if not c.is_on_floor() and not c.is_grinding: flags |= F_AIR
		if c.is_grinding: flags |= F_RAIL
		if c.is_spinning(): flags |= F_SPIN
		_data[i].append_array([p.x, p.y, p.z, q.x, q.y, q.z, q.w, bq.x, bq.y, bq.z, bq.w, c.speed, flags, c.net_steer(),
			c.replay_flags(), c.air_trick_glow, c.air_trick_chain])


func frames() -> int:
	return _data[0].size() / STRIDE if not _data.is_empty() else 0


## Plays the recording, following `focus_car`, in `world` (the track).
func play(focus_car: RCCar, world: Node3D, standings: Array[String] = []) -> void:
	if frames() < RATE * 3.0:
		done.emit()
		return
	recording = false
	playing = true
	_ending = false
	UltraLook.set_view(get_tree(), "replay")   # (Ultra: a stronger far blur on its own tracks)
	_orbit = 0.0
	_cycle = 0
	_jump_done = -99.0
	shots_used.clear()
	_hidden.clear()
	_focus = maxi(cars.find(focus_car), 0)
	_ev_next.clear()
	_fx_was.clear()
	for i in cars.size():
		_ev_next.append(0)
		_fx_was.append(0)
	while _events.size() < cars.size():
		_events.append([])
	_prefix = focus_car.input_prefix
	_len = (frames() - 1) / RATE
	_t = 0.0
	# Where you crossed the line, in replay time (the finish shot).
	var fin := _finish_t if _finish_t >= 0.0 else _len - AFTER_FINISH
	_finish_t = clampf(fin, 0.0, _len)
	_shown_cars.clear()
	_saved.clear()
	for c in cars:
		if is_instance_valid(c):
			_saved[c] = _save_car(c)
			c.set_physics_process(false)
			c.controls_enabled = false
			# (Moved every frame by the replay, not on physics ticks: physics
			# interpolation off, or each frame's pose is blended with a stale
			# one and the cars jitter; Rauel, Oct 17.)
			c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			for ch in c.get_children():
				if ch.has_method("_physics_process") and not (ch is Camera3D):
					ch.set_physics_process(false)
			set_car_bus(c, BUS_REPLAY)
			if not c.visible:
				c.visible = true   # (the results hide the field; the replay brings it back)
				_shown_cars.append(c)
				for ch in c.get_children():
					if ch is CarEffects:
						ch.set_process(true)   # (boost flames and drift sparks)
	# Everything on screen goes; the replay's own label comes up.
	for n in world.find_children("*", "CanvasLayer", true, false):
		var cl := n as CanvasLayer
		if cl.visible:
			_hidden.append(cl)
			cl.visible = false
	_old_cam = world.get_viewport().get_camera_3d()
	_mark = Marker3D.new()
	_mark.name = "ReplayCameraMark"
	world.add_child(_mark)
	_rig = CinematicRig.new()
	_rig.name = "ReplayCamera"
	_rig.process_priority = 10   # (after this node has moved the cars)
	_rig.frame_aspect = ASPECT
	_rig.follow_response = 7.0
	_rig.collision_enabled = true
	_rig.collision_mask = 1
	_rig.collision_radius = 0.35
	world.add_child(_rig)
	UltraLook.lend(get_tree(), _rig.camera)   # (Ultra: the replay camera shows the track's far blur)
	_rig.camera.far = 3000.0
	_rig.camera.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF   # (it moves every frame)
	for c in cars:
		if is_instance_valid(c):
			_rig.collision_exclusions.append(c.get_rid())
	_overlay = CanvasLayer.new()
	_overlay.layer = 95   # (over the letterbox)
	add_child(_overlay)
	_label = PRUI.label(_overlay, "REPLAY", 40, "display", Color(1, 0.3, 0.25))
	_label.position = Vector2(40, 30)
	var hint := PRUI.label(_overlay, "A / B  skip      RT  fast forward", 22, "heavy", Color(1, 1, 1, 0.75))
	hint.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	hint.position = Vector2(40, -60)
	hint.offset_top = -60
	hint.offset_bottom = -30
	# The finishing order, small, in the top right corner.
	if not standings.is_empty():
		var box := PRUI.panel(_overlay, Rect2(0, 0, 330, 34 + standings.size() * 26), PRUI.PANEL, PRUI.LINE, PRUI.SKEW)
		box.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		box.offset_left = -360
		box.offset_top = 24
		box.offset_right = -30
		box.offset_bottom = 24 + 34 + standings.size() * 26
		box.modulate.a = 0.9
		for i in standings.size():
			var l := PRUI.label(box, standings[i], 19, "heavy", Color(1, 1, 1, 0.92))
			l.position = Vector2(18, 14 + i * 26)
	_black = ColorRect.new()
	_black.color = Color(0, 0, 0, 1)
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_overlay.add_child(_black)
	var tw := _black.create_tween()
	tw.tween_property(_black, "color:a", 0.0, 0.6)
	_apply(0.0, 0.0)
	_next_shot(true)
	# The race behind the replay is only frozen: its engines, hazards and
	# anything still in flight would keep sounding (Rauel, Oct 11: sounds
	# that don't match the replay). Game sounds off, the music stays.
	_mute_game(true)


var _was_muted := {}
## Each car as the replay found it, put back when it ends (Oct 23, Rauel:
## after the replay "the car is in an odd boost mode and stuck": it kept the
## last replayed frame's boost and its driving stayed switched off).
var _saved := {}


func _save_car(c: RCCar) -> Dictionary:
	var kids: Array[Node] = []
	for ch in c.get_children():
		if ch.has_method("_physics_process") and not (ch is Camera3D) and ch.is_physics_processing():
			kids.append(ch)
	var body := c.get_node_or_null("Body") as Node3D
	return {"xf": c.global_transform, "vel": c.velocity, "speed": c.speed,
		"boost": c.is_boosting, "drift": c.is_drifting, "grind": c.is_grinding,
		"phys": c.is_physics_processing(), "controls": c.controls_enabled, "kids": kids,
		"body": body.quaternion if body else Quaternion.IDENTITY}


func _restore_car(c: RCCar) -> void:
	var d: Dictionary = _saved.get(c, {})
	if d.is_empty():
		return
	c.global_transform = d.xf
	c.velocity = d.vel
	c.speed = d.speed
	c.is_boosting = d.boost
	c.is_drifting = d.drift
	c.is_grinding = d.grind
	c.look_air = -1
	if c.rc_rig:
		c.rc_rig.reset_motion()
	var body := c.get_node_or_null("Body") as Node3D
	if body:
		body.quaternion = d.body
	c.set_physics_process(d.phys)
	for ch in d.kids:
		if is_instance_valid(ch):
			(ch as Node).set_physics_process(true)
	c.controls_enabled = d.controls

## Car sounds (Rauel, Oct 16: hear the cars in the replay). The race's SFX
## bus is muted while it plays (the frozen race behind it would keep
## sounding), so the replayed cars' engines, tyres and boosts play on their
## own bus at the SFX volume; after the race, hidden cars sit on a muted one.
const BUS_REPLAY := "ReplayCars"
const BUS_HIDDEN := "CarsHidden"


static func _ensure_bus(bus_name: String, muted: bool) -> int:
	var i := AudioServer.get_bus_index(bus_name)
	if i < 0:
		AudioServer.add_bus()
		i = AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, bus_name)
		AudioServer.set_bus_send(i, "Master")
	if muted:
		AudioServer.set_bus_mute(i, true)
	return i


## Puts a car's sounds on `bus` ("SFX", BUS_REPLAY or BUS_HIDDEN).
static func set_car_bus(c: RCCar, bus: String) -> void:
	if bus == BUS_HIDDEN:
		_ensure_bus(BUS_HIDDEN, true)
	elif bus == BUS_REPLAY:
		_ensure_bus(BUS_REPLAY, false)
	var au := c.get_node_or_null("CarAudio")
	if au == null:
		return
	for p in au.find_children("*", "AudioStreamPlayer3D", true, false):
		(p as AudioStreamPlayer3D).bus = bus


func _mute_game(on: bool) -> void:
	if on:
		# The replayed cars: as loud as game sounds are set (and off if those are).
		var sfx := AudioServer.get_bus_index("SFX")
		var r := _ensure_bus(BUS_REPLAY, false)
		if sfx >= 0:
			AudioServer.set_bus_volume_db(r, AudioServer.get_bus_volume_db(sfx))
			AudioServer.set_bus_mute(r, AudioServer.is_bus_mute(sfx))
	for bus_name in ["SFX", "Ambience"]:
		var i := AudioServer.get_bus_index(bus_name)
		if i < 0:
			continue
		if on:
			if not _was_muted.has(bus_name):
				_was_muted[bus_name] = AudioServer.is_bus_mute(i)
			AudioServer.set_bus_mute(i, true)
		else:
			# Back as the player had it (Settings mutes a bus at volume 0).
			AudioServer.set_bus_mute(i, bool(_was_muted.get(bus_name, false)))
	if not on:
		_was_muted.clear()


func _exit_tree() -> void:
	if playing:
		_mute_game(false)


func _process(delta: float) -> void:
	if not playing:
		return
	_rate = 3.0 if (Input.is_action_pressed(_prefix + "accelerate") or Input.is_action_pressed("accelerate")) else 1.0
	if not _ending and _t > 0.5 and (Input.is_action_just_pressed(_prefix + "jump") or Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("ui_cancel")):
		_finish()
		return
	_t = minf(_t + delta * _rate, _len)
	_apply(_t, delta * _rate)
	_direct(delta * _rate, delta)
	_label.modulate.a = 0.55 + 0.45 * absf(sin(Time.get_ticks_msec() * 0.003))
	if _t >= _len and not _ending:
		_finish()


func _sample(i: int, t: float) -> Array:
	var d := _data[i]
	var n := d.size() / STRIDE
	var f := clampf(t * RATE, 0.0, n - 1.001)
	var a := int(f)
	var k := f - a
	var o0 := a * STRIDE
	var o1 := mini(a + 1, n - 1) * STRIDE
	var p := Vector3(d[o0], d[o0 + 1], d[o0 + 2]).lerp(Vector3(d[o1], d[o1 + 1], d[o1 + 2]), k)
	var q := Quaternion(d[o0 + 3], d[o0 + 4], d[o0 + 5], d[o0 + 6]).slerp(Quaternion(d[o1 + 3], d[o1 + 4], d[o1 + 5], d[o1 + 6]), k)
	var bq := Quaternion(d[o0 + 7], d[o0 + 8], d[o0 + 9], d[o0 + 10]).slerp(Quaternion(d[o1 + 7], d[o1 + 8], d[o1 + 9], d[o1 + 10]), k)
	return [p, q, bq, lerpf(d[o0 + 11], d[o1 + 11], k), int(d[o0 + 12]), lerpf(d[o0 + 13], d[o1 + 13], k),
		int(d[o0 + 14]), lerpf(d[o0 + 15], d[o1 + 15], k), int(d[o0 + 16])]


## (Dec 2) Position and velocity at replay time t on a cubic Hermite curve
## through the saved points (tangents from the neighbours). Where the speed
## jumps between samples (a hit, a landing) or the car teleports, that piece
## is a straight line at its own speed instead.
func _smooth(i: int, t: float) -> Array:
	var d := _data[i]
	var n := d.size() / STRIDE
	var f := clampf(t * RATE, 0.0, n - 1.001)
	var a := int(f)
	var k := f - a
	var p0 := _pt(d, a)
	var p1 := _pt(d, mini(a + 1, n - 1))
	var chord := p1 - p0
	if chord.length() > 20.0:
		# (A teleport: stay at the old spot, then the new one.)
		return [p0 if k < 0.5 else p1, (_pt(d, a + 2) - p1) * RATE if a + 2 < n else Vector3.ZERO]
	var m0 := _tangent(d, a, n, chord)
	var m1 := _tangent(d, a + 1, n, chord)
	var k2 := k * k
	var k3 := k2 * k
	var p := (2.0 * k3 - 3.0 * k2 + 1.0) * p0 + (k3 - 2.0 * k2 + k) * m0 + (-2.0 * k3 + 3.0 * k2) * p1 + (k3 - k2) * m1
	var dp := (6.0 * k2 - 6.0 * k) * p0 + (3.0 * k2 - 4.0 * k + 1.0) * m0 + (-6.0 * k2 + 6.0 * k) * p1 + (3.0 * k2 - 2.0 * k) * m1
	return [p, dp * RATE]


static func _pt(d: PackedFloat32Array, j: int) -> Vector3:
	var o := j * STRIDE
	return Vector3(d[o], d[o + 1], d[o + 2])


## The tangent (per sample) at point j for the piece whose chord is given:
## the average of the two pieces either side, unless the speed jumps there.
static func _tangent(d: PackedFloat32Array, j: int, n: int, chord: Vector3) -> Vector3:
	if j <= 0 or j >= n - 1:
		return chord
	var before := _pt(d, j) - _pt(d, j - 1)
	var after := _pt(d, j + 1) - _pt(d, j)
	if before.length() > 20.0 or after.length() > 20.0:
		return chord
	if (after - before).length() > 0.25 * maxf(before.length(), after.length()) + 0.05:
		return chord
	return (before + after) * 0.5


func _apply(t: float, dt: float) -> void:
	for i in cars.size():
		var c := cars[i]
		if not is_instance_valid(c) or _data[i].size() < STRIDE:
			continue
		var s := _sample(i, t)
		var was := c.global_position
		var motion := c.rc_rig != null and c.rc_rig.new_motion
		var pv: Array = []
		if motion:
			# (Dec 2, Rauel's document section 11) A smooth curve through the
			# saved points, its speed continuous; straight lines at hits and
			# teleports, so nothing overshoots into a wall.
			pv = _smooth(i, t)
			s[0] = pv[0]
		c.global_transform = Transform3D(Basis(s[1] as Quaternion), s[0] as Vector3)
		c.speed = s[3]
		# (The real motion, sideways slides and jumps included: the RC
		# suspension leans and squats with it.)
		if motion:
			c.velocity = pv[1] if dt > 0.0 else -c.global_basis.z * float(s[3])
			# (Dec 2) In the air or down, as it was: the springs and wheels
			# rebuild the rest. A cut or a teleport isn't motion.
			c.look_air = 1 if int(s[4]) & F_AIR != 0 else 0
			if dt <= 0.0 or was.distance_to(c.global_position) >= 30.0:
				c.rc_rig.reset_motion()
		else:
			var ahead: Vector3 = _sample(i, t + 1.0 / RATE)[0]
			c.velocity = (ahead - (s[0] as Vector3)) * RATE if dt > 0.0 else -c.global_basis.z * float(s[3])
		c.is_boosting = (int(s[4]) & F_TURBO) != 0
		c.is_drifting = (int(s[4]) & F_DRIFT) != 0
		c.is_grinding = (int(s[4]) & F_RAIL) != 0
		if dt > 0.0 and was.distance_to(c.global_position) < 30.0:
			c.animate_wheels(float(s[5]), dt)
		var body := c.get_node_or_null("Body") as Node3D
		if body:
			body.quaternion = s[2]
		_effects(i, c, t, dt, s)
	_route_t -= dt
	if _route_t <= 0.0:
		_route_t = 0.3
		for c in cars:
			if is_instance_valid(c):
				_route(c, BUS_REPLAY)


## (Nov 23, Rauel Q17-Q27) The car's shine and status effects as they were,
## and its moments (tricks, landings, hits) when they happened. The effects
## run at the replay's speed.
func _effects(i: int, c: RCCar, t: float, dt: float, s: Array) -> void:
	# (Nov 23, Rauel Q2: the attract mode crashed) Recorded footage (the
	# attract mode's races, matches and games) has no effect data: it plays
	# exactly as before, no effects step.
	if i >= _fx_was.size() or i >= _ev_next.size() or i >= _events.size():
		return
	var f := int(s[6])
	c.replay_show(f, float(s[7]), int(s[8]), dt)
	var fx: CarEffects = null
	for ch in c.get_children():
		if ch is CarEffects:
			fx = ch
	if fx:
		fx.set_time_k(_rate)
	var was: int = _fx_was[i]
	_fx_was[i] = f
	if f & 8 != 0 and was & 8 == 0 and dt > 0.0:
		_sound(c, "surge_start", -1.0)
		VFX.ring(c.get_parent(), c.global_position, "electric", 9.0, 0.6)
	if f & 16 != 0 and was & 16 == 0 and dt > 0.0:
		_sound(c, "sus_start", 0.0)
	var evs: Array = _events[i]
	while _ev_next[i] < evs.size() and float(evs[_ev_next[i]][0]) <= t:
		var e: Array = evs[_ev_next[i]]
		_ev_next[i] += 1
		if t - float(e[0]) > 0.5:
			continue   # (long past: skipped over, not shown late)
		match str(e[1]):
			"trick":
				if fx:
					fx.trick_flash(int(e[2]))
			"land":
				if fx:
					fx.trick_landing_flash(int(e[2]))
			"confetti":
				WinConfetti.burst(c.get_parent(), c.global_position, _rate)   # (Dec 8, Rauel Q35)
			"hit":
				VFX.flash(c.get_parent(), c.global_position + c.global_basis.y * 0.6, 2.4, Color(1.0, 0.75, 0.4), 0.3)
				_sound(c, "spin_out", 0.0)


## A sound at the car, heard with the replayed cars.
func _sound(c: RCCar, sound: String, db: float) -> void:
	var path := SfxPath.sfx(sound)
	if not ResourceLoader.exists(path):
		return
	var pl := AudioStreamPlayer3D.new()
	pl.stream = load(path)
	pl.bus = BUS_REPLAY
	pl.volume_db = db
	pl.unit_size = 25.0
	pl.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_DISABLED
	c.get_parent().add_child(pl)
	pl.global_position = c.global_position
	pl.finished.connect(pl.queue_free)
	pl.play()


## Every sound on the car (its effects' too, made after the replay began)
## on `bus`.
static func _route(c: RCCar, bus: String) -> void:
	for pl in c.find_children("*", "AudioStreamPlayer3D", true, false):
		var a := pl as AudioStreamPlayer3D
		if a.bus == "SFX" or a.bus == BUS_REPLAY:
			a.bus = bus


func _flags_at(t: float) -> int:
	return int(_sample(_focus, t)[4])


# ------------------------------------------------------------ the director

func _car_at(i: int, t: float) -> Vector3:
	return _sample(i, t)[0]


func _flat_fwd(t: float) -> Vector3:
	var a := _car_at(_focus, maxf(t - 0.2, 0.0))
	var b := _car_at(_focus, minf(t + 0.2, _len))
	var f := Vector3(b.x - a.x, 0, b.z - a.z)
	if f.length() < 0.05:
		var q: Quaternion = _sample(_focus, t)[1]
		f = -(Basis(q).z)
		f.y = 0.0
	return f.normalized() if f.length() > 0.01 else Vector3.FORWARD


## A jump coming up: [take-off time, landing time] within `look` seconds,
## at least `min_air` long (or [] if none).
func _jump_ahead(look: float, min_air := 0.55) -> Array:
	var step := 1.0 / RATE
	var t := _t
	var start := -1.0
	while t < minf(_t + look, _len):
		var air := _flags_at(t) & F_AIR != 0
		if air and start < 0.0:
			start = t
		elif not air and start >= 0.0:
			if t - start >= min_air:
				return [start, t]
			start = -1.0
		t += step
	return []


## Another car close by for the next couple of seconds (its index, or -1).
func _rival_near(within := 8.0, hold := 2.0) -> int:
	var best := -1
	var best_d := within
	for i in cars.size():
		if i == _focus or _data[i].size() < STRIDE:
			continue
		var close := true
		var d_now := 0.0
		for k in 4:
			var tt := minf(_t + hold * k / 3.0, _len)
			var d := _car_at(i, tt).distance_to(_car_at(_focus, tt))
			if k == 0:
				d_now = d
			if d > within:
				close = false
				break
		if close and d_now < best_d:
			best_d = d_now
			best = i
	return best


func _clear(a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	var ex: Array[RID] = []
	for c in cars:
		if is_instance_valid(c):
			ex.append(c.get_rid())
	q.exclude = ex
	return _rig.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


## A spot beside the track `ahead_s` seconds on, `side_m` to the side,
## `up_m` up, with a clear view of the car there (null if none).
func _trackside_spot(at_t: float, side_m: float, up_m: float) -> Variant:
	var p := _car_at(_focus, at_t)
	var a := _car_at(_focus, maxf(at_t - 0.15, 0.0))
	var b := _car_at(_focus, minf(at_t + 0.15, _len))
	var fwd := Vector3(b.x - a.x, 0, b.z - a.z)
	fwd = fwd.normalized() if fwd.length() > 0.05 else _flat_fwd(at_t)
	var right := fwd.cross(Vector3.UP).normalized()
	for sgn in [_side, -_side]:
		var spot: Vector3 = p + right * side_m * sgn + Vector3.UP * up_m + fwd * 2.0
		if _clear(spot, p + Vector3.UP * 0.8) and _clear(p + Vector3.UP * 0.8, spot):
			_side = -sgn
			return spot
	return null


## Which side the low shot can go (1 right, -1 left, 0 neither): a clear
## view of the car from 3 m off its side all through the next 3.5 s.
func _low_side() -> float:
	for sgn in [-_side, _side]:
		var ok := true
		for k in 5:
			var tt := minf(_t + 3.5 * k / 4.0, _len)
			var p := _car_at(_focus, tt) + Vector3.UP * 0.45
			var q: Quaternion = _sample(_focus, tt)[1]
			var b := Basis(q)
			var right := b.x
			right.y = 0.0
			right = right.normalized() if right.length() > 0.1 else Vector3.RIGHT
			if not _clear(p + right * 3.0 * sgn, p):
				ok = false
				break
		if ok:
			return sgn
	return 0.0


func _shot_base(label: String, seconds: float) -> CinematicShot:
	var s := CinematicShot.new()
	s.label = label
	s.duration = seconds
	s.easing = CinematicShot.Easing.SINE
	s.aim_offset = Vector3(0, 0.6, 0)
	s.far_clip = 3000.0
	s.near_clip = 0.05
	return s


## Picks the next camera. `opening`: the first shot of the replay.
func _next_shot(opening := false) -> void:
	var car := cars[_focus]
	_rig.aim_target = null
	_rig.framing_targets.clear()
	_rig.target = car
	var s: CinematicShot
	var blend := 0.0
	var kind := ""
	var jump := _jump_ahead(2.2)
	var to_finish := _finish_t - _t
	if opening:
		# Over the grid: start low behind you, rise and pull back as the
		# field launches.
		kind = "crane"
		s = _shot_base("Grid crane", 4.0)
		s.motion = CinematicShot.Motion.TRANSLATE
		s.start_offset = Vector3(1.5, 1.0, 4.5)
		s.end_offset = Vector3(7.0, 9.0, 16.0)
		s.start_fov = 50.0
		s.end_fov = 58.0
		s.follow_target = true
	elif to_finish > 0.6 and to_finish < 3.4 and _shot != "finish":
		# The line: a camera waiting beside it.
		var spot = _trackside_spot(_finish_t, 7.0, 1.4)
		if spot != null:
			kind = "finish"
			s = _trackside(spot, to_finish + AFTER_FINISH, 46.0, 30.0)
	elif not jump.is_empty() and _t - _jump_done > 4.0:
		# A jump coming: wait where you'll land, looking up as you fly over.
		var mid := (float(jump[0]) + float(jump[1])) * 0.5
		var spot = _trackside_spot(mid, 8.0, 0.6)
		if spot != null:
			kind = "jump"
			_jump_done = float(jump[1])
			s = _trackside(spot, float(jump[1]) - _t + 1.2, 58.0, 44.0)
	if s == null:
		var rival := _rival_near()
		var order := ["chase", "trackside", "chase", "low", "chase", "leading", "chase", "rival"]
		kind = order[_cycle % order.size()]
		_cycle += 1
		if kind == "rival" and rival < 0:
			kind = "low"
		if _flags_at(_t) & F_RAIL != 0:
			kind = "low"   # (on a rail: down beside the wheels)
		if kind == "low":
			var side := _low_side()
			if side == 0.0:
				kind = "leading"   # (a barrier or a wall right beside: no room down there)
			else:
				_side = side
		match kind:
			"chase":
				s = _shot_base("Chase", 6.0)
				s.follow_target = true
				_chase_base = Vector3(0, 2.4, 6.5)
				s.start_offset = _chase_base
				s.aim_offset = Vector3(0, 0.7, -3.0)
				s.start_fov = 62.0
				blend = 0.0 if _shot == "" else 0.35
			"low":
				# (Nov 23, Rauel Q29-Q30: it lost the car) 40% farther out, a
				# touch higher (just over the roof line), and it stays a little
				# behind the car, always looking forward at it.
				s = _shot_base("Low beside", 3.5)
				s.follow_target = true
				s.start_offset = Vector3(4.2 * _side, 0.8, 2.8)
				s.end_offset = Vector3(3.4 * _side, 0.85, 1.0)
				s.motion = CinematicShot.Motion.TRANSLATE
				s.aim_offset = Vector3(0, 0.45, -0.6)
				s.start_fov = 60.0
			"leading":
				s = _shot_base("Leading", 3.5)
				s.follow_target = true
				s.start_offset = Vector3(0.8, 1.2, -7.5)
				s.aim_offset = Vector3(0, 0.6, 0)
				s.start_fov = 50.0
			"rival":
				s = _shot_base("Two shot", 4.0)
				s.follow_target = true
				s.frame_group = true
				s.group_subject_radius = 1.6
				s.frame_fill = 0.75
				s.start_offset = Vector3(2.5 * _side, 3.0, 8.0)
				_rig.framing_targets = [cars[rival]]
				s.start_fov = 55.0
			"trackside":
				var spot = _trackside_spot(minf(_t + 2.4, _len), 9.0, 2.4)
				if spot == null:
					kind = "chase"
					s = _shot_base("Chase", 5.0)
					s.follow_target = true
					s.start_offset = Vector3(0, 2.4, 6.5)
					s.aim_offset = Vector3(0, 0.7, -3.0)
					s.start_fov = 62.0
				else:
					s = _trackside(spot, 4.5, 50.0, 38.0)
	_shot = kind
	_shot_t = 0.0
	_lost_t = 0.0
	_shot_len = s.duration
	shots_used.append("%s@%.1f" % [kind, _t])
	_rig.playback_speed = _rate
	# (Nov 23, Q16) The low camera turns faster to keep the car in frame.
	_rig.follow_response = 16.0 if kind == "low" else 7.0
	_low_lost_t = 0.0
	_rig.play(s, blend)


## A fixed camera at `spot` that turns to follow the car (and zooms in a
## little, `fov_from` -> `fov_to`).
func _trackside(spot: Vector3, seconds: float, fov_from: float, fov_to: float) -> CinematicShot:
	_mark.global_position = spot
	_rig.target = _mark
	_rig.aim_target = cars[_focus]
	var s := _shot_base("Trackside", maxf(seconds, 1.0))
	s.relative_to_target = false
	s.start_offset = Vector3.ZERO
	s.aim_offset = Vector3.ZERO
	s.start_fov = fov_from
	s.end_fov = fov_to
	s.easing = CinematicShot.Easing.LINEAR
	return s


func _direct(dt: float, real_dt: float) -> void:
	_shot_t += dt
	_rig.playback_speed = _rate
	if _shot == "chase":
		# The right stick swings the camera round the car (springs back).
		var sx := Input.get_action_strength(_prefix + "cam_right") - Input.get_action_strength(_prefix + "cam_left")
		if absf(sx) > 0.1:
			_orbit = clampf(_orbit + sx * 2.2 * real_dt, -PI, PI)
			_shot_t = minf(_shot_t, 1.0)   # (stay on the chase while steering it)
		else:
			_orbit = move_toward(_orbit, 0.0, 1.5 * real_dt)
		if _rig._shot:
			_rig._shot.start_offset = _chase_base.rotated(Vector3.UP, _orbit)
	if _shot == "trackside" or _shot == "jump" or _shot == "finish":
		# Lost sight of the car (a wall, a hill): cut back to the chase.
		var p := cars[_focus].global_position + Vector3.UP * 0.8
		var lost := not _clear(_mark.global_position, p) or _mark.global_position.distance_to(p) > 70.0
		_lost_t = _lost_t + real_dt if lost else 0.0
		if _shot_t > 0.8 and _lost_t > 0.5 and _shot != "finish":
			_shot_t = _shot_len
	if _shot == "low" and _rig.camera:
		# (Nov 23, Q31-Q32) Can't see the car (off screen or behind a wall)
		# for half a second: a new shot.
		var cp := cars[_focus].global_position + cars[_focus].global_basis.y * 0.4
		var cam := _rig.camera
		var seen := cam.is_position_in_frustum(cp) and _clear(cam.global_position, cp)
		_low_lost_t = 0.0 if seen else _low_lost_t + real_dt
		if _shot_t > 0.3 and _low_lost_t > 0.5:
			_shot_t = _shot_len
	# A jump coming up interrupts a running chase; the finish coming up
	# interrupts anything.
	var to_finish := _finish_t - _t
	if _shot != "finish" and _shot_t > 0.8 and to_finish < 3.2 and to_finish > 0.8:
		_shot_t = _shot_len
	elif _shot == "chase" and _shot_t > 1.5 and not _jump_ahead(1.6).is_empty() and _t - _jump_done > 4.0:
		_shot_t = _shot_len
	if _shot_t >= _shot_len and _t < _len - 0.3:
		_next_shot()


func _finish() -> void:
	_ending = true
	var ov := _overlay
	var rig := _rig
	var mark := _mark
	var black := _black
	var label := _label
	var tw := _black.create_tween()
	tw.tween_property(_black, "color:a", 1.0, 0.5)
	tw.tween_callback(func():
		playing = false
		UltraLook.set_view(get_tree(), "overview")
		_mute_game(false)
		for cl in _hidden:
			if is_instance_valid(cl):
				cl.visible = true
		_hidden.clear()
		if is_instance_valid(rig):
			rig.stop(false)
		if is_instance_valid(_old_cam):
			_old_cam.make_current()
		for c in cars:
			if is_instance_valid(c):
				_restore_car(c)
				c.replay_clear()   # (Nov 23, Q27: nothing from the replay stays on)
				for ch in c.get_children():
					if ch is CarEffects:
						(ch as CarEffects).set_time_k(1.0)
				_route(c, "SFX")
				set_car_bus(c, "SFX" if not c in _shown_cars else BUS_HIDDEN)
				c.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
				c.reset_physics_interpolation()
		for c in _shown_cars:
			if is_instance_valid(c):
				c.visible = false   # (gone again: the results show the empty track)
				for ch in c.get_children():
					if ch is CarEffects:
						ch.set_process(false)
		_shown_cars.clear()
		_saved.clear()
		label.visible = false
		done.emit()
		var tw2 := black.create_tween()
		tw2.tween_property(black, "color:a", 0.0, 0.5)
		tw2.tween_callback(func():
			if is_instance_valid(ov):
				ov.queue_free()
			if is_instance_valid(rig):
				rig.queue_free()
			if is_instance_valid(mark):
				mark.queue_free()))
