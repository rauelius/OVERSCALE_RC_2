extends Node
## (Nov 25, 2026; Rauel Q20-Q23) The Estate duel: the Vice Dean's car,
## Sliver, driving the park at the same time as you. It cruises between the
## park's recovery spots, and every 15-20 s goes for you for a few seconds.
## A hard bump ends your combo (Q22). It only presses the car's own buttons
## (bot_input), like the other AIs.

const BURST_EVERY := Vector2(15.0, 20.0)
const BURST_TIME := 4.5
const BUMP_DIST := 3.2
const BUMP_SPEED := 4.0
const BUMP_COOLDOWN := 3.0

var car: RCCar
var target: RCCar
var rig: Node
var _goal := Vector3.ZERO
var _spots: Array = []
var _burst := 0.0
var _next_burst := 0.0
var _stuck := 0.0
var _reverse := 0.0
var _bump_cd := 0.0


func _ready() -> void:
	_next_burst = randf_range(BURST_EVERY.x, BURST_EVERY.y)
	var root := car.get_parent() if car else null
	if root:
		for n in root.find_children("Recover*", "Node3D", true, false):
			_spots.append((n as Node3D).global_position)
	_pick()


func _pick() -> void:
	if _spots.is_empty():
		_goal = target.global_position if target else Vector3.ZERO
	else:
		_goal = _spots[randi() % _spots.size()]


func _physics_process(delta: float) -> void:
	if car == null or not is_instance_valid(car) or target == null:
		return
	_bump_cd = maxf(_bump_cd - delta, 0.0)
	_next_burst -= delta
	if _next_burst <= 0.0 and _burst <= 0.0:
		_burst = BURST_TIME
		_next_burst = randf_range(BURST_EVERY.x, BURST_EVERY.y)
	var chasing := _burst > 0.0
	_burst = maxf(_burst - delta, 0.0)
	var goal := target.global_position if chasing else _goal
	if not chasing and car.global_position.distance_to(_goal) < 8.0:
		_pick()
	var fwd := -car.global_transform.basis.z
	var to := goal - car.global_position
	to.y = 0.0
	var side := fwd.cross(Vector3.UP).dot(to.normalized()) if to.length() > 0.1 else 0.0
	var steer := clampf(-side * 2.0, -1.0, 1.0)
	var speed := car.velocity.length()
	# Stuck against something: back out for a moment.
	if speed < 1.0 and _reverse <= 0.0:
		_stuck += delta
		if _stuck > 1.5:
			_reverse = 1.0
			_stuck = 0.0
			if not chasing:
				_pick()
	else:
		_stuck = 0.0
	var inp := {}
	if _reverse > 0.0:
		_reverse -= delta
		inp["brake"] = 1.0
		inp["steer_left" if steer < 0.0 else "steer_right"] = absf(steer)
	else:
		inp["accelerate"] = 1.0
		if steer > 0.0:
			inp["steer_left"] = steer
		elif steer < 0.0:
			inp["steer_right"] = -steer
	car.bot_input = inp
	# A hard bump ends your combo (Q22).
	var d := car.global_position.distance_to(target.global_position)
	if d < BUMP_DIST and _bump_cd <= 0.0:
		var closing := (car.velocity - target.velocity).length()
		if closing > BUMP_SPEED:
			_bump_cd = BUMP_COOLDOWN
			var push := (target.global_position - car.global_position).normalized() * 6.0
			target.velocity += Vector3(push.x, 2.0, push.z)
			if rig and rig.has_method("_lose"):
				rig.call("_lose", "SLIVER BUMP")
