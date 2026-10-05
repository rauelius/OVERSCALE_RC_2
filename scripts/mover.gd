class_name Mover
extends Node3D
## Something that trundles back and forth across the track on its own (a
## runaway shopping cart, a service cart): slow, regular, easy to read.
## Bump into it and you lose a bit of speed and get nudged aside.
## The first child is what moves (built by the track generator).

@export var from := Vector3.ZERO
@export var to := Vector3.ZERO
@export var speed := 4.0
@export var pause := 1.5
@export var radius := 1.4
## The AI waits for it to pass instead of driving into it.
@export var ai_wait := false

var _k := 0.0
var _dir := 1.0
var _wait := 0.0
var _hit := {}


func _ready() -> void:
	if ai_wait:
		add_to_group("timed_hazards")


## Where it'll be `ahead` seconds from now (follows the same back-and-forth).
func _pos_at(ahead: float) -> Vector3:
	var k := _k
	var dir := _dir
	var wait := _wait
	var t := ahead
	var span := maxf(from.distance_to(to), 0.1)
	while t > 0.0:
		if wait > 0.0:
			var w := minf(wait, t)
			wait -= w
			t -= w
			continue
		var step := minf(t, 0.1)
		k += dir * speed * step / span
		if k >= 1.0 or k <= 0.0:
			k = clampf(k, 0.0, 1.0)
			dir = -dir
			wait = pause
		t -= step
	return from.lerp(to, k)


func danger_at(p: Vector3, ahead: float) -> bool:
	if not ai_wait:
		return false
	for dt: float in [0.0, 0.5, 1.0]:
		var q := _pos_at(ahead + dt)
		if Vector2(q.x - p.x, q.z - p.z).length() < radius + 3.0:
			return true
	return false


func pass_offset(_wide: bool) -> float:
	return -1.0


func _physics_process(delta: float) -> void:
	if get_child_count() == 0:
		return
	var thing := get_child(0) as Node3D
	if _wait > 0.0:
		_wait -= delta
	else:
		_k += _dir * speed * delta / maxf(from.distance_to(to), 0.1)
		if _k >= 1.0 or _k <= 0.0:
			_k = clampf(_k, 0.0, 1.0)
			_dir = -_dir
			_wait = pause
			_hit.clear()
	var p := from.lerp(to, _k)
	thing.global_position = p
	var flat := (to - from) * _dir
	flat.y = 0.0
	if flat.length() > 0.01:
		thing.look_at(p + flat, Vector3.UP)
	for c in Weapons.cars(get_tree()):
		var car := c as RCCar
		if _hit.has(car):
			continue
		var dv := car.global_position - p
		dv.y = 0.0
		if dv.length() < radius + 0.8:
			_hit[car] = true
			car.speed *= 0.8
			car.velocity += dv.normalized() * 6.0
			Weapons.play_at(self, p, "land", -6.0)
