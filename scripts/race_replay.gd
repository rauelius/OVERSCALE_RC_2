class_name RaceReplay
extends Node
## The race replay (Rauel, Oct 8): every car's path is recorded from GO;
## after the finishing order has been up for a few seconds the screen fades
## into a replay of the race that follows your car, like TV: a smooth chase
## camera, now and then a trackside camera the field drives past. A skips
## it, RT/accelerate held plays it at 3x, the right stick swings the camera
## round the car. At the end it fades back to the
## results.
##
## Only the cars are replayed (their positions, body lean, speed, boost and
## drift); thrown items aren't. The cars' own physics are switched off
## while it plays.

signal done

const RATE := 30.0
const STRIDE := 13      # pos 3, rotation 4, body rotation 4, speed 1, flags 1

var cars: Array[RCCar] = []
var _data: Array[PackedFloat32Array] = []
var recording := false
var playing := false
var _tick := 0
var _t := 0.0
var _len := 0.0
var _focus := 0
var _cam: Camera3D
var _old_cam: Camera3D
var _overlay: CanvasLayer
var _black: ColorRect
var _label: Label
var _hidden: Array[CanvasLayer] = []
var _shot := "chase"
var _shot_t := 0.0
var _cam_pos := Vector3.ZERO
var _look := Vector3.ZERO
var _side := 1.0
var _ending := false
var _prefix := ""
var _orbit := 0.0


func start_recording(race_cars: Array) -> void:
	cars.clear()
	_data.clear()
	for c in race_cars:
		cars.append(c as RCCar)
		_data.append(PackedFloat32Array())
	recording = true
	_tick = 0


func _physics_process(_delta: float) -> void:
	if not recording or playing:
		return
	_tick += 1
	if _tick % int(60.0 / RATE) != 0:
		return
	for i in cars.size():
		var c := cars[i]
		if not is_instance_valid(c):
			continue
		var p := c.global_position
		var q := c.global_basis.get_rotation_quaternion()
		var body := c.get_node_or_null("Body") as Node3D
		var bq := body.quaternion if body else Quaternion.IDENTITY
		var flags := (1.0 if c.is_turbo() else 0.0) + (2.0 if c.is_drifting else 0.0)
		_data[i].append_array([p.x, p.y, p.z, q.x, q.y, q.z, q.w, bq.x, bq.y, bq.z, bq.w, c.speed, flags])


func frames() -> int:
	return _data[0].size() / STRIDE if not _data.is_empty() else 0


## Plays the recording, following `focus_car`, in `world` (the track).
func play(focus_car: RCCar, world: Node3D, standings: Array[String] = []) -> void:
	if frames() < RATE * 3.0:
		done.emit()
		return
	recording = false
	playing = true
	# (Watched again from the results: start clean. _ending stayed true from
	# the last time, so the replay never finished and the menu never came
	# back — Rauel, Oct 9, Dirt Stadium.)
	_ending = false
	_orbit = 0.0
	_hidden.clear()
	_focus = maxi(cars.find(focus_car), 0)
	_prefix = focus_car.input_prefix
	_len = (frames() - 1) / RATE
	_t = 0.0
	for c in cars:
		if is_instance_valid(c):
			c.set_physics_process(false)
			c.controls_enabled = false
			for ch in c.get_children():
				if ch.has_method("_physics_process") and not (ch is Camera3D):
					ch.set_physics_process(false)
	# Everything on screen goes; the replay's own label comes up.
	for n in world.find_children("*", "CanvasLayer", true, false):
		var cl := n as CanvasLayer
		if cl.visible:
			_hidden.append(cl)
			cl.visible = false
	_old_cam = world.get_viewport().get_camera_3d()
	_cam = Camera3D.new()
	_cam.name = "ReplayCamera"
	_cam.fov = 62.0
	_cam.far = 3000.0
	world.add_child(_cam)
	_overlay = CanvasLayer.new()
	_overlay.layer = 30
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
	_apply(0.0)
	_start_shot("chase", true)
	_cam.make_current()
	# The race behind the replay is only frozen: its engines, hazards and
	# anything still in flight would keep sounding (Rauel, Oct 11: sounds
	# that don't match the replay). Game sounds off, the music stays.
	_mute_game(true)


var _was_muted := {}


func _mute_game(on: bool) -> void:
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
	var rate := 3.0 if (Input.is_action_pressed(_prefix + "accelerate") or Input.is_action_pressed("accelerate")) else 1.0
	if not _ending and _t > 0.5 and (Input.is_action_just_pressed(_prefix + "jump") or Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("ui_accept") or Input.is_action_just_pressed("ui_cancel")):
		_finish()
		return
	_t = minf(_t + delta * rate, _len)
	_apply(_t)
	_direct(delta * rate, delta)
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
	return [p, q, bq, lerpf(d[o0 + 11], d[o1 + 11], k), int(d[o0 + 12])]


func _apply(t: float) -> void:
	for i in cars.size():
		var c := cars[i]
		if not is_instance_valid(c) or _data[i].size() < STRIDE:
			continue
		var s := _sample(i, t)
		c.global_transform = Transform3D(Basis(s[1] as Quaternion), s[0] as Vector3)
		var body := c.get_node_or_null("Body") as Node3D
		if body:
			body.quaternion = s[2]
		c.speed = s[3]
		c.velocity = -c.global_basis.z * float(s[3])
		c.is_boosting = (int(s[4]) & 1) != 0
		c.is_drifting = (int(s[4]) & 2) != 0


# ------------------------------------------------------------ the camera
func _car_at(t: float) -> Vector3:
	return _sample(_focus, t)[0]


func _start_shot(kind: String, snap := false) -> void:
	_shot = kind
	_shot_t = 0.0
	var p := _car_at(_t)
	var fwd := _flat_fwd()
	if kind == "trackside":
		# Ahead of where the car will be in a couple of seconds, off to the
		# side, a little up; the car drives past it.
		var ahead := _car_at(minf(_t + 2.6, _len))
		var fa := (_car_at(minf(_t + 2.8, _len)) - ahead)
		fa = Vector3(fa.x, 0, fa.z).normalized() if fa.length() > 0.1 else fwd
		var right := fa.cross(Vector3.UP).normalized()
		_side = -_side
		_cam_pos = ahead + right * _side * 9.0 + Vector3.UP * 2.6
		if not _clear(_cam_pos, ahead + Vector3.UP):
			_cam_pos = ahead - right * _side * 9.0 + Vector3.UP * 2.6
			if not _clear(_cam_pos, ahead + Vector3.UP):
				_start_shot("chase", snap)
				return
		_look = p + Vector3.UP * 0.8
	elif snap:
		_cam_pos = p - fwd * 8.5 + Vector3.UP * 3.2
		_look = p + Vector3.UP * 0.8 + fwd * 3.0


func _flat_fwd() -> Vector3:
	var a := _car_at(maxf(_t - 0.2, 0.0))
	var b := _car_at(minf(_t + 0.2, _len))
	var f := Vector3(b.x - a.x, 0, b.z - a.z)
	if f.length() < 0.05:
		var q: Quaternion = _sample(_focus, _t)[1]
		f = -(Basis(q).z)
		f.y = 0.0
	return f.normalized() if f.length() > 0.01 else Vector3.FORWARD


func _direct(dt: float, real_dt: float) -> void:
	_shot_t += dt
	var p := _car_at(_t)
	var fwd := _flat_fwd()
	match _shot:
		"chase":
			# The right stick swings the camera round the car (springs back).
			var sx := Input.get_action_strength(_prefix + "cam_right") - Input.get_action_strength(_prefix + "cam_left")
			if absf(sx) > 0.1:
				_orbit = clampf(_orbit + sx * 2.2 * real_dt, -PI, PI)
				_shot_t = 0.0
			else:
				_orbit = move_toward(_orbit, 0.0, 1.5 * real_dt)
			var back := (-fwd).rotated(Vector3.UP, _orbit)
			var want := p + back * 7.5 + Vector3.UP * 3.0
			# Keep a wall from coming between: pull in along the line.
			var hit := _ray(p + Vector3.UP * 1.0, want)
			if not hit.is_empty():
				want = (hit.position as Vector3) + (p - want).normalized() * 0.6
			_cam_pos = _cam_pos.lerp(want, 1.0 - exp(-7.0 * real_dt))
			_look = _look.lerp(p + Vector3.UP * 0.8 + fwd * 3.0, 1.0 - exp(-6.0 * real_dt))
			if _shot_t > 7.0:
				_start_shot("trackside")
		"trackside":
			_look = _look.lerp(p + Vector3.UP * 0.8, 1.0 - exp(-7.0 * real_dt))
			var far := _cam_pos.distance_to(p) > 45.0 and _shot_t > 2.0
			if far or _shot_t > 6.5 or not _clear(_cam_pos, p + Vector3.UP):
				_start_shot("chase", true)
	if _cam_pos.distance_to(_look) > 0.1:
		_cam.look_at_from_position(_cam_pos, _look, Vector3.UP)


func _ray(a: Vector3, b: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	var ex: Array[RID] = []
	for c in cars:
		if is_instance_valid(c):
			ex.append(c.get_rid())
	q.exclude = ex
	return _cam.get_world_3d().direct_space_state.intersect_ray(q)


func _clear(a: Vector3, b: Vector3) -> bool:
	return _ray(a, b).is_empty()


func _finish() -> void:
	_ending = true
	# (The pieces of this showing, so a replay started again straight away
	# doesn't get its new camera and overlay freed by this one's fade.)
	var ov := _overlay
	var cam := _cam
	var black := _black
	var label := _label
	var tw := _black.create_tween()
	tw.tween_property(_black, "color:a", 1.0, 0.5)
	tw.tween_callback(func():
		playing = false
		_mute_game(false)
		for cl in _hidden:
			if is_instance_valid(cl):
				cl.visible = true
		_hidden.clear()
		if is_instance_valid(_old_cam):
			_old_cam.make_current()
		label.visible = false
		var tw2 := black.create_tween()
		tw2.tween_property(black, "color:a", 0.0, 0.5)
		tw2.tween_callback(func():
			if is_instance_valid(ov):
				ov.queue_free()
			if is_instance_valid(cam):
				cam.queue_free()
			done.emit()))
