class_name Animatronic
extends Node3D
## A worn stage animatronic doing the same few moves forever: the head
## tilts, an arm waves, the body sways - always the same loop, never
## leaving its spot. Children named "Head", "ArmL", "ArmR" are moved if
## present. With `watch` it slowly turns its head toward the player
## instead (the jester), and on `turn_lap` its whole body has quietly
## turned `turn_deg` as well.

@export var tempo := 1.0
@export var offset := 0.0
@export var watch := false
@export var watch_range := 80.0
@export var turn_lap := 0
@export var turn_deg := 0.0

var _t := 0.0
var _head: Node3D
var _arm_l: Node3D
var _arm_r: Node3D
var _base_yaw := 0.0
var _car: Node3D


func _ready() -> void:
	_head = get_node_or_null("Head") as Node3D
	_arm_l = get_node_or_null("ArmL") as Node3D
	_arm_r = get_node_or_null("ArmR") as Node3D
	_base_yaw = rotation.y
	_t = offset


func _process(delta: float) -> void:
	_t += delta * tempo
	if turn_lap > 0:
		var want := _base_yaw + (deg_to_rad(turn_deg) if Weapons.race_lap(get_tree()) >= turn_lap else 0.0)
		rotation.y = want   # it happens while nobody's looking
	if watch:
		_watch(delta)
		return
	# The loop: stiff, jerky steps (quantised), like old pneumatics.
	var beat := floorf(_t * 4.0) / 4.0
	if _head:
		_head.rotation = Vector3(sin(beat * 1.6) * 0.18, sin(beat * 0.8) * 0.35, sin(beat * 1.6 + 1.0) * 0.15)
	if _arm_l:
		_arm_l.rotation.z = 0.4 + absf(sin(beat * 1.6)) * 1.1
	if _arm_r:
		_arm_r.rotation.z = -0.4 - absf(sin(beat * 1.6 + 1.6)) * 0.6
	rotation.z = sin(beat * 0.8) * 0.04


func _watch(delta: float) -> void:
	if _head == null:
		return
	if _car == null or not is_instance_valid(_car):
		for c in Weapons.cars(get_tree()):
			if not (c as RCCar).bot:
				_car = c
	if _car == null:
		return
	var to := to_local(_car.global_position)
	to.y = 0.0
	if to.length() > watch_range or to.length() < 0.5:
		return
	var want := clampf(atan2(-to.x, -to.z), -1.3, 1.3)
	_head.rotation.y = lerp_angle(_head.rotation.y, want, minf(delta * 1.5, 1.0))
