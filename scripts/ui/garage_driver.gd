class_name GarageDriver
extends Node3D
## A driver standing by their car in the garage (Oct 13, Rauel: "the
## character I created for them standing next to the car and moving around").
## Holds one of the driver models (assets/models/characters/<id>.glb, CC0,
## SOURCES.md there) at real-life scale beside the car, and keeps them busy:
## idling, now and then a gesture of their own (Anthony kneels to fix
## something, Tyrone dances...), a stroll to another spot round the car,
## a glance at the car, blinks and the odd smile.
## GarageBackdrop makes one per driver shown (show_driver()).

const LIB := "res://assets/animations/ual_library.res"
## Rauel's Articulated Motion Studio actions (Oct 17), baked for the two base
## rigs by tools/bake_driver_motions.gd: "motion/<action>".
const MOTION_LIB := "res://assets/animations/motion_%s.res"
## Where they can stand: points on an arc on the turntable, on the camera's
## side (the camera looks along +Z from -Z; x > 0 is screen left). About
## 0.95 from the centre: on the platform (GarageBackdrop makes it bigger in
## the garage) and just clear of the turning cars (they reach about 0.74).
## (Oct 13, Rauel: she was "far away from the car, and off the platform".)
const SPOTS := [Vector3(0.94, 0, -0.13), Vector3(0.81, 0, -0.5), Vector3(0.93, 0, 0.21), Vector3(0.6, 0, -0.74)]
## Closest they come to the centre when walking between spots. The cars
## reach about 0.74 from it as they turn (measured Oct 13, all twelve).
const MIN_R := 0.9
## Walking pace in heights per second (0.28 x 0.6 m = 0.17 m/s), so a
## taller driver strides further and the feet don't slide.
const WALK_SPEED := 0.28
## Gestures every driver may do ([clip, seconds or 0 = once]) and each
## driver's own extras (picked more often).
const COMMON := [["ual/Idle_Talking", 4.0], ["ual/Interact", 0.0], ["ual/PickUp_Table", 0.0]]
const OWN := {
	"amelia": [["ual/Dance", 4.0], ["ual/Jump", 0.0]],
	# (Oct 17, Rauel: Anthony's wrench flourish and salute, from the studio.)
	"anthony": [["ual/Fixing_Kneeling", 5.0], ["ual/Interact", 0.0], ["motion/blade_flourish", 0.0], ["motion/weapon_salute", 0.0]],
	"casandra": [["ual/Spell_Simple_Idle", 3.5], ["ual/Idle_Talking", 4.0]],
	"chase": [["ual/Jump", 0.0], ["ual/Idle_Talking", 4.0]],
	"noah": [["ual/Push", 0.0], ["ual/Fixing_Kneeling", 4.0]],
	"olivia": [["ual/Interact", 0.0], ["ual/Idle_Torch", 4.0]],
	"samantha": [["ual/Jump", 0.0], ["ual/Dance", 3.5]],
	"snakes": [["ual/Crouch_Idle", 4.0], ["ual/Idle_Torch", 3.5]],
	"tabitha": [["ual/Idle_Talking", 4.0], ["ual/Punch_Jab", 0.0]],
	"tyrone": [["ual/Dance", 5.0], ["ual/Jump", 0.0]],
	"vincenzo": [["ual/Idle_Talking", 4.0], ["ual/Interact", 0.0]],
	"wilson": [["ual/Idle_Talking", 5.0], ["ual/Interact", 0.0]],
}
## Clips that loop while they last (the rest play once).
const LOOPS := ["Idle", "Walk_InPlace", "ual/Idle", "ual/Walk", "ual/Walk_Formal", "ual/Idle_Talking", "ual/Dance", "ual/Fixing_Kneeling", "ual/Crouch_Idle", "ual/Idle_Torch", "ual/Spell_Simple_Idle"]
## How each strolls (default: their own Walk_InPlace clip).
const WALK := {"vincenzo": "ual/Walk_Formal", "wilson": "ual/Walk_Formal"}

var driver_id := ""
var _height := 0.6
var _model: Node3D
var _ap: AnimationPlayer
var _rng := RandomNumberGenerator.new()
var _state := "idle"
var _t := 0.0
var _spot := 0
var _target := Vector3.ZERO
var _face_yaw := 0.0
var _blink_t := 2.0
var _blink := 0.0
var _smile := 0.0
var _smile_to := 0.0
var _blinks: Array = []      # [[MeshInstance3D, blink L index, blink R index, smile index]]


## `model`: the driver's loaded scene; `height`: how tall to stand (m).
func setup(id: String, model: PackedScene, height: float) -> void:
	driver_id = id
	_height = height
	_rng.seed = hash(id) + Time.get_ticks_msec()
	_model = model.instantiate() as Node3D
	add_child(_model)
	# The models face +Z, the camera is at -Z: turn them to face it.
	_model.rotation.y = PI
	var tall := _height_of(_model)
	scale = Vector3.ONE * (height / maxf(tall, 0.1))
	var aps := _model.find_children("*", "AnimationPlayer", true, false)
	if not aps.is_empty():
		_ap = aps[0]
		if not _ap.has_animation_library("ual") and ResourceLoader.exists(LIB):
			_ap.add_animation_library("ual", load(LIB))
		var base := "rowan" if _model.has_node("Rowan_Humanoid") else "mara"
		if not _ap.has_animation_library("motion") and ResourceLoader.exists(MOTION_LIB % base):
			_ap.add_animation_library("motion", load(MOTION_LIB % base))
		# Idles and walks loop (the models' own clips come in as one-shots).
		for clip in LOOPS:
			if _ap.has_animation(clip):
				_ap.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
	for m: MeshInstance3D in _model.find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		if m.mesh and m.mesh.get_blend_shape_count() > 0:
			var e := [m, -1, -1, -1]
			for i in m.mesh.get_blend_shape_count():
				match str(m.mesh.get_blend_shape_name(i)):
					"Blink_Left": e[1] = i
					"Blink_Right": e[2] = i
					"Smile": e[3] = i
			if e[1] >= 0 or e[3] >= 0:
				_blinks.append(e)
	_spot = 0
	position = SPOTS[0]
	_face_yaw = _yaw_to_camera(position)
	rotation.y = _face_yaw
	_play("Idle", 0.0)
	_t = _rng.randf_range(2.5, 4.5)


func _height_of(n: Node3D) -> float:
	var top := 0.0
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var a := m.get_aabb()
		var t := Transform3D.IDENTITY
		var x: Node = m
		while x != null and x != n:
			if x is Node3D:
				t = (x as Node3D).transform * t
			x = x.get_parent()
		top = maxf(top, (t * a).end.y)
	return top if top > 0.0 else 1.75


## Facing: the yaw that points this holder's -Z (where the model, turned
## half round, faces) at the camera (about x 0.9, z -5.4).
func _yaw_to_camera(p: Vector3) -> float:
	var to := Vector3(0.9, 0, -5.4) - p
	return atan2(-to.x, -to.z)


func _yaw_toward(p: Vector3, at: Vector3) -> float:
	var to := at - p
	return atan2(-to.x, -to.z)


func _play(clip: String, blend := 0.35) -> void:
	if _ap == null:
		return
	if not _ap.has_animation(clip):
		clip = "Idle" if _ap.has_animation("Idle") else "ual/Idle"
	_ap.play(clip, blend)


func _process(delta: float) -> void:
	_t -= delta
	match _state:
		"idle":
			if _t <= 0.0:
				_next()
		"gesture", "look":
			if _t <= 0.0 or (_ap and not _ap.is_playing()):
				_state = "idle"
				_play("Idle")
				_smile_to = 0.0
				_t = _rng.randf_range(3.0, 6.0)
				_face_yaw = _yaw_to_camera(position)
		"walk":
			var to := _target - position
			to.y = 0.0
			if to.length() < 0.02:
				position = _target
				_state = "idle"
				_play("Idle")
				_face_yaw = _yaw_to_camera(position)
				_t = _rng.randf_range(2.5, 5.0)
			else:
				var was := position
				position += to.normalized() * minf(WALK_SPEED * _height * delta, to.length())
				# Round the car, not through it: stay outside its sweep.
				var r := Vector2(position.x, position.z).length()
				if r < MIN_R and r > 0.01:
					position *= MIN_R / r
				if (position - was).length() > 0.0001:
					_face_yaw = _yaw_toward(was, position)
	rotation.y = lerp_angle(rotation.y, _face_yaw, 1.0 - exp(-5.0 * delta))
	_face(delta)


## Pick what to do next: mostly a gesture or a stroll, sometimes a look at
## the car.
func _next() -> void:
	var r := _rng.randf()
	if r < 0.35:
		var next := _spot
		while next == _spot:
			next = _rng.randi() % SPOTS.size()
		_spot = next
		_target = SPOTS[next]
		_state = "walk"
		_play(str(WALK.get(driver_id, "Walk_InPlace" if _ap and _ap.has_animation("Walk_InPlace") else "ual/Walk")))
	elif r < 0.5:
		_state = "look"
		_face_yaw = _yaw_toward(position, Vector3.ZERO)
		_play("Idle")
		_t = _rng.randf_range(2.0, 3.0)
	else:
		var pool: Array = OWN.get(driver_id, []) + OWN.get(driver_id, []) + COMMON
		var g: Array = pool[_rng.randi() % pool.size()]
		_state = "gesture"
		_play(str(g[0]))
		var length := 0.0
		if _ap and _ap.has_animation(str(g[0])):
			length = _ap.get_animation(str(g[0])).length
		_t = float(g[1]) if float(g[1]) > 0.0 else maxf(length - 0.2, 1.0)
		_smile_to = 0.6 if _rng.randf() < 0.5 else 0.0


## Blinks every few seconds; a smile eases in and out with some gestures.
func _face(delta: float) -> void:
	if _blinks.is_empty():
		return
	_blink_t -= delta
	if _blink_t <= 0.0:
		_blink = 1.0
		_blink_t = _rng.randf_range(2.0, 5.0)
	_blink = maxf(_blink - delta * 8.0, 0.0)
	var b := 1.0 - absf(_blink * 2.0 - 1.0)   # (closes then opens)
	_smile = move_toward(_smile, _smile_to, delta * 1.5)
	for e: Array in _blinks:
		var m := e[0] as MeshInstance3D
		if int(e[1]) >= 0:
			m.set_blend_shape_value(int(e[1]), b)
		if int(e[2]) >= 0:
			m.set_blend_shape_value(int(e[2]), b)
		if int(e[3]) >= 0:
			m.set_blend_shape_value(int(e[3]), _smile)
