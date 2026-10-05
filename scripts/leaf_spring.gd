class_name LeafSpring
extends Area3D
## A giant leaf's springy landing zone (Zen Leaf Shop): come down on it
## hard and it gives under you, then springs back and bounces you a little.
## The visible leaf (child "Flex", if any) dips and wobbles; the road itself
## doesn't move, so landings stay predictable.

@export var size := Vector3(14, 4, 20)
@export var bounce := 0.32          ## share of the landing speed given back
@export var max_bounce := 7.0

var _flex: Node3D
var _base := Vector3.ZERO
var _t := 10.0
var _depth := 0.0
var _recent := {}


func _ready() -> void:
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	cs.position.y = size.y * 0.5 - 1.0
	add_child(cs)
	_flex = get_node_or_null("Flex") as Node3D
	if _flex:
		_base = _flex.position
	body_entered.connect(_on_body)


func _on_body(body: Node) -> void:
	var car := body as RCCar
	if car == null or _recent.has(car):
		return
	var vy := car.velocity.y
	if vy > -4.0:
		return
	_recent[car] = 0.8
	car.velocity.y = minf(-vy * bounce, max_bounce)
	_depth = clampf(-vy * 0.05, 0.3, 1.2)
	_t = 0.0
	Weapons.play_at(self, car.global_position, "land", -6.0)


func _process(delta: float) -> void:
	for c in _recent.keys():
		_recent[c] = float(_recent[c]) - delta
		if float(_recent[c]) <= 0.0:
			_recent.erase(c)
	if _flex == null:
		return
	_t += delta
	# A damped spring: down, overshoot up, settle.
	var y := -_depth * exp(-_t * 3.5) * cos(_t * 11.0)
	_flex.position = _base + Vector3(0, y, 0)
