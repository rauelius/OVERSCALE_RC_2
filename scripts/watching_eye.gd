extends Node3D
## The all-seeing eye over Elm City's society hall: the eyeball (the node
## named "Ball", iris on its -Z side) turns to follow the nearest player car.

@export var reach := 90.0
var _ball: Node3D


func _ready() -> void:
	_ball = get_node_or_null("Ball") as Node3D


func _process(delta: float) -> void:
	if _ball == null:
		return
	var best: Node3D = null
	var bd := reach
	for c in get_tree().get_nodes_in_group("cars"):
		var car := c as RCCar
		if car == null or car.bot:
			continue
		var d := car.global_position.distance_to(_ball.global_position)
		if d < bd:
			bd = d
			best = car
	var want := _ball.global_basis
	if best:
		var to := best.global_position + Vector3.UP * 0.5 - _ball.global_position
		if to.length() > 0.5:
			want = Basis.looking_at(to.normalized(), Vector3.UP)
	else:
		want = global_basis
	_ball.global_basis = _ball.global_basis.orthonormalized().slerp(want.orthonormalized(), 1.0 - exp(-4.0 * delta))
