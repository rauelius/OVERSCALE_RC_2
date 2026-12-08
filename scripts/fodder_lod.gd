class_name FodderLod
extends Node
## (Dec 7, Rauel Q8-Q10) A fodder racer's looks, sound and effects only near
## a camera. Child of the fodder's RCCar (RaceManager adds it). A few times a
## second it checks whether any camera that matters (RCRig.cameras: one per
## split-screen player; else the screen's own camera) is within NEAR:
##   far:  the body motion is skipped (lean, bounce, wheels, the rig's
##         springs: RCCar.fodder_far), the engine and its other sounds are
##         paused (CarAudio), and the effects (dust, boost flames, sparks,
##         tire marks: the car's "Effects") are hidden and stopped;
##   near: all of it as normal.
## The driving itself (physics, AI) is never touched. When the race is over
## it puts everything back and stops (the results and replay take over).

## The same distance the springs' wheel rays use (RCRig._near_camera).
const NEAR := 55.0
## Seconds between checks (each fodder car its own phase).
const EVERY := 0.25

var _car: RCCar
var _t := 0.0
var _far := false


func _ready() -> void:
	name = "FodderLod"
	_car = get_parent() as RCCar
	_t = randf() * EVERY


func _process(delta: float) -> void:
	if _car == null:
		return
	# Once the race is over, everything back as normal and hands off: the
	# results, the replay and the overview look after the cars from there.
	var rm := get_tree().get_first_node_in_group("race_manager")
	if rm and int(rm.get("state")) == RaceManager.State.FINISHED:
		if _far:
			_set_far(false)
		set_process(false)
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = EVERY
	var far := not near_camera(_car, NEAR)
	if far != _far:
		_set_far(far)


func _set_far(far: bool) -> void:
	_far = far
	_car.fodder_far = far
	var mode := Node.PROCESS_MODE_DISABLED if far else Node.PROCESS_MODE_INHERIT
	var audio := _car.get_node_or_null("CarAudio")
	if audio:
		audio.process_mode = mode   # (its players pause with it)
	var fx := _car.get_node_or_null("Effects") as Node3D
	if fx:
		fx.process_mode = mode
		fx.visible = not far


## Is `car` within `dist` of a camera that's showing the race?
static func near_camera(car: Node3D, dist: float) -> bool:
	var list: Array = RCRig.cameras.filter(func(c): return is_instance_valid(c) and (c as Camera3D).is_inside_tree())
	if list.is_empty():
		var vp := car.get_viewport()
		var vc := vp.get_camera_3d() if vp else null
		if vc:
			list = [vc]
	if list.is_empty():
		return true
	for c in list:
		if (c as Camera3D).global_position.distance_squared_to(car.global_position) < dist * dist:
			return true
	return false


func is_far() -> bool:
	return _far
