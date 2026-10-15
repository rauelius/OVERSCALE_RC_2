extends Node3D
## Little Meriden's model train (Washington Park, Connecticut Tour level 3):
## the engine (a TourProp: shoot it and it derails) and two carriages
## shuttling along the main street's track (local x, from x_min to x_max:
## where the engine's centre goes), a stop at each end. Cars in its way are
## knocked aside and take a hit. The last carriage carries a souvenir token
## (a washington_park_find child of it). Built by
## tools/build_tour_washington_park.gd.

signal derailed

@export var x_min := -26.5
@export var x_max := -8.6
@export var speed := 5.0
@export var stop_time := 4.0
@export var damage := 10.0
@export var knock := 9.0

## Where the carriages sit behind the engine's centre.
const GAPS := [3.0, 5.8]

var head := 0.0
var dir := -1.0
var wait := 0.0
var off := false
var engine: Node3D
var carriages: Array[Node3D] = []
var _cool := {}
var _mgr: Node


func _ready() -> void:
	engine = get_node_or_null("Engine") as Node3D
	for c in get_children():
		if c is AnimatableBody3D:
			carriages.append(c as Node3D)
	head = x_max
	wait = stop_time
	if engine and engine.has_signal("broken"):
		engine.connect("broken", _on_engine_broken)
	_place()


func _physics_process(delta: float) -> void:
	if off:
		return
	if not _running():
		return
	if wait > 0.0:
		wait -= delta
	else:
		head += dir * speed * delta
		if head <= x_min or head >= x_max:
			head = clampf(head, x_min, x_max)
			dir = -dir
			wait = stop_time
		_place()
	_bump(delta)


## (Still till the round's on.)
func _running() -> bool:
	if _mgr == null or not is_instance_valid(_mgr):
		_mgr = get_parent()
		while _mgr and _mgr.get_node_or_null("BattleManager") == null:
			_mgr = _mgr.get_parent()
		_mgr = _mgr.get_node_or_null("BattleManager") if _mgr else null
		if _mgr == null:
			return true
	return _mgr.get("running") == true


func moving() -> bool:
	return not off and wait <= 0.0


func _place() -> void:
	if engine and is_instance_valid(engine) and not bool(engine.get("dead")):
		engine.position = Vector3(head, 0, 0)
	for i in carriages.size():
		carriages[i].position = Vector3(head - float(GAPS[i]), 0, 0)


## Cars it runs into: knocked along and sideways, a hit (once a second each).
func _bump(delta: float) -> void:
	for k in _cool.keys():
		_cool[k] = float(_cool[k]) - delta
	if not moving():
		return
	var x0 := head - float(GAPS[GAPS.size() - 1]) - 1.4
	var x1 := head + 1.9
	for c in get_tree().get_nodes_in_group("battle_cars"):
		var car := c as Node3D
		var p := to_local(car.global_position)
		if p.x < x0 or p.x > x1 or absf(p.z) > 1.4 or p.y > 2.4 or p.y < -0.5:
			continue
		if float(_cool.get(car, 0.0)) > 0.0:
			continue
		_cool[car] = 1.0
		var side := signf(p.z) if absf(p.z) > 0.05 else 1.0
		var push := global_basis * (Vector3(dir * 0.7, 0.35, side).normalized() * knock)
		BattleFX.hurt(car, damage, null, push, "train")
		Weapons.play_at(get_parent(), car.global_position, "car_bump", 0.0)


## The engine's been shot to bits: the train stops, the carriages tip over
## off the rails (wreckage); the token stays where its carriage lies.
func _on_engine_broken(_p: Node, _by: Node) -> void:
	if off:
		return
	off = true
	for i in carriages.size():
		var c := carriages[i]
		var to := c.transform
		var side := 1.0 if i % 2 == 0 else -1.0
		to.basis = Basis(Vector3.RIGHT, side * 1.25) * Basis(Vector3.UP, side * 0.3)
		to.origin += Vector3(0, 0.1, side * 1.1)
		var tw := c.create_tween()
		tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(c, "transform", to, 0.6)
		# (the token in it lands upright on the ground beside it)
		for f in c.get_children():
			if f is Area3D:
				var fp := (f as Node3D).global_position
				var tf := (f as Node3D).create_tween()
				tf.tween_interval(0.6)
				tf.tween_callback(func():
					if is_instance_valid(f):
						(f as Node3D).global_transform = Transform3D(Basis.IDENTITY, Vector3(fp.x, global_position.y, fp.z + side * 2.4)))
	BattleFX.boom(get_parent(), global_position + Vector3(head, 1.0, 0), 4.0, Color(0.9, 0.7, 0.4))
	derailed.emit()
