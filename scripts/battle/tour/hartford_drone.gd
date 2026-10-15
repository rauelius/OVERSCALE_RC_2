extends Node3D
## Hartford (Connecticut Tour, Level 5): Shen Viento's transport drone and
## the Executive Helipad. Built by tools/build_tour_hartford.gd (the body,
## its rotors in group tour_rotor, a "Block" body that's solid only once
## it's crashed); the level's script starts it and crashes it.
##   Every CYCLE seconds it flies in, comes down on the pad, sits there a
##   while (two ammo crates delivered by the pad, one-time) and takes off
##   again. Low over the pad, its rotor wash shoves cars away from it
##   (lighter ones further): towards the helipad's edges.
##   crash(): the Drone Incident (the control tower's down): it loses
##   control wherever it is, wobbles down onto the helipad's south side,
##   `crash_landed` goes out (the level's script knocks things over and
##   scatters pickups), and it sits there, solid, smoking, blocking that
##   side for BLOCK_TIME seconds; then it's hauled away. No more
##   deliveries after that.

signal crash_landed(at: Vector3)
signal delivered(at: Vector3)

@export var pad := Vector3(110, 12, -76)

const CYCLE := 60.0
const FIRST := 18.0                 # seconds into the round of the first landing run
const T_IN := 7.0
const T_DOWN := 5.0
const T_SIT := 7.0
const T_UP := 4.0
const T_OUT := 7.0
const WASH_R := 13.0
const WASH := 40.0                  # m/s^2 at the middle, on a 1-mass car
const BLOCK_TIME := 30.0
const CRASH_AT := Vector3(-6.0, 0.0, 9.5)   # from the pad: the south-west side

var running := false
var crashed := false
var t := 0.0
var state := "away"
var _body: Node3D
var _block: StaticBody3D
var _rotors: Array[Node3D] = []
var _audio: AudioStreamPlayer3D
var _dust: CPUParticles3D
var _smoke: CPUParticles3D
var _delivered := false
var _crash_t := -1.0
var _crash_from := Vector3.ZERO
var _spin := 0.0


func _ready() -> void:
	_body = get_node_or_null("Body") as Node3D
	_block = get_node_or_null("Block") as StaticBody3D
	for r in find_children("*", "MeshInstance3D", true, false):
		if (r as Node).is_in_group("tour_rotor"):
			_rotors.append(r as Node3D)
	_audio = AudioStreamPlayer3D.new()
	var path := "res://assets/sfx/rotor_loop.wav"
	if ResourceLoader.exists(path):
		_audio.stream = load(path)
	_audio.bus = "SFX"
	_audio.unit_size = 30.0
	_audio.volume_db = -4.0
	add_child(_audio)
	_dust = Weapons.puffs(Color(0.75, 0.75, 0.72, 0.45), 40, 1.2, 1.2)
	_dust.direction = Vector3.UP
	_dust.spread = 90.0
	_dust.initial_velocity_min = 6.0
	_dust.initial_velocity_max = 10.0
	_dust.gravity = Vector3(0, -1, 0)
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_dust.emission_ring_axis = Vector3.UP
	_dust.emission_ring_radius = 5.0
	_dust.emission_ring_inner_radius = 2.0
	_dust.emission_ring_height = 0.2
	add_child(_dust)
	visible = false


func start() -> void:
	running = true
	t = CYCLE - FIRST


## For tests: on the pad now (the start of its sit).
func land_now() -> void:
	running = true
	t = T_IN + T_DOWN + 0.01


func _away() -> Vector3:
	return pad + Vector3(70, 40, -40)


func _hover() -> Vector3:
	return pad + Vector3(0, 20, 0)


func _low() -> Vector3:
	return pad + Vector3(0, 1.6, 0)


func _physics_process(delta: float) -> void:
	if _crash_t >= 0.0:
		_crashing(delta)
		return
	if not running or crashed:
		return
	t += delta
	if t >= CYCLE:
		t -= CYCLE
		_delivered = false
	var p := _away()
	var tilt := Vector3.ZERO
	var s := t
	if s < T_IN:
		state = "in"
		var k := _ease(s / T_IN)
		p = _away().lerp(_hover(), k)
		tilt = Vector3(0.18 * (1.0 - k), 0, 0)
	elif s < T_IN + T_DOWN:
		state = "down"
		p = _hover().lerp(_low(), _ease((s - T_IN) / T_DOWN))
	elif s < T_IN + T_DOWN + T_SIT:
		state = "sit"
		p = _low()
		if not _delivered:
			_delivered = true
			delivered.emit(pad)
	elif s < T_IN + T_DOWN + T_SIT + T_UP:
		state = "up"
		p = _low().lerp(_hover(), _ease((s - T_IN - T_DOWN - T_SIT) / T_UP))
	elif s < T_IN + T_DOWN + T_SIT + T_UP + T_OUT:
		state = "out"
		var k := _ease((s - T_IN - T_DOWN - T_SIT - T_UP) / T_OUT)
		p = _hover().lerp(_away(), k)
		tilt = Vector3(-0.18 * k, 0, 0)
	else:
		state = "away"
	visible = state != "away"
	global_position = p
	rotation = tilt
	_spin += delta * 40.0
	for r in _rotors:
		r.rotation.y = _spin
	var low := state in ["down", "sit", "up"] and p.y - pad.y < 15.0
	_dust.emitting = low
	_dust.global_position = Vector3(pad.x, pad.y + 0.2, pad.z)
	if visible and not _audio.playing and _audio.stream:
		_audio.play()
	elif not visible and _audio.playing:
		_audio.stop()
	if low:
		_wash(p, delta)


## The rotor wash: cars near and under it shoved outwards.
func _wash(p: Vector3, delta: float) -> void:
	var height_k := clampf(1.0 - (p.y - pad.y - 1.6) / 14.0, 0.2, 1.0)
	for c in get_tree().get_nodes_in_group("battle_cars"):
		var car := c as RCCar
		if car == null or not BattleFX.is_alive(car):
			continue
		var d := Vector3(car.global_position.x - p.x, 0, car.global_position.z - p.z)
		var dist := d.length()
		if dist > WASH_R or car.global_position.y < pad.y - 1.0 or car.global_position.y > pad.y + 8.0:
			continue
		var dir := d / dist if dist > 0.3 else Vector3.RIGHT
		car.velocity += dir * WASH * (1.0 - dist / WASH_R) * height_k * delta / maxf(car.mass, 0.5)


## The Drone Incident: out of control, down onto the helipad.
func crash() -> void:
	if crashed:
		return
	crashed = true
	running = false
	visible = true
	_crash_from = global_position if state != "away" else _hover() + Vector3(20, 10, -10)
	global_position = _crash_from
	_crash_t = 0.0
	if _audio.stream and not _audio.playing:
		_audio.play()


func _crashing(delta: float) -> void:
	var dur := 2.6
	if _crash_t < dur:
		_crash_t += delta
		var k := clampf(_crash_t / dur, 0.0, 1.0)
		var to := pad + CRASH_AT + Vector3(0, 1.4, 0)
		var p := _crash_from.lerp(to, k * k)
		p += Vector3(sin(_crash_t * 9.0), 0, cos(_crash_t * 7.0)) * 1.2 * (1.0 - k)
		global_position = p
		rotation = Vector3(sin(_crash_t * 6.0) * 0.35 * (1.0 - k), _crash_t * 2.0, cos(_crash_t * 5.0) * 0.3 * (1.0 - k))
		_spin += delta * 25.0
		for r in _rotors:
			r.rotation.y = _spin
		if _crash_t >= dur:
			global_position = to
			rotation = Vector3(0.22, rotation.y, -0.18)
			if _block:
				_block.collision_layer = 1
			_audio.stop()
			_smoke = Weapons.puffs(Color(0.2, 0.2, 0.2, 0.7), 30, 3.0, 1.6)
			_smoke.direction = Vector3.UP
			_smoke.gravity = Vector3(0.6, 2.5, 0)
			add_child(_smoke)
			_smoke.emitting = true
			crash_landed.emit(to)
			get_tree().create_timer(BLOCK_TIME, false).timeout.connect(_haul_away)
		return


## After a while: lifted off and gone (the helipad's clear again).
func _haul_away() -> void:
	if _block:
		_block.collision_layer = 0
	var tw := create_tween()
	tw.tween_property(self, "global_position", global_position + Vector3(0, 60, 0), 4.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(func(): visible = false)
	_crash_t = -1.0


static func _ease(k: float) -> float:
	k = clampf(k, 0.0, 1.0)
	return k * k * (3.0 - 2.0 * k)
