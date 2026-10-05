class_name Pontoon
extends AnimatableBody3D
## A floating platform (old dock section, pontoon, broken bridge piece):
## it bobs on the water and dips and tilts toward a car sitting on it.
## The shape and mesh children are built by the track generator; `size`
## is its top's footprint (used to tell when a car is on it).

@export var size := Vector3(8, 1, 10)
@export var bob := 0.12
@export var dip := 0.35
@export var phase := 0.0

var _rest: Transform3D
var _t := 0.0
var _load := 0.0
var _lean := Vector2.ZERO


func _ready() -> void:
	sync_to_physics = true
	_rest = transform
	_t = phase * 7.0


func _physics_process(delta: float) -> void:
	_t += delta
	var on := false
	var lean := Vector2.ZERO
	for c in Weapons.cars(get_tree()):
		var lp := (c as Node3D).global_position - _rest.origin
		lp = _rest.basis.inverse() * lp
		if absf(lp.x) < size.x * 0.5 + 0.5 and absf(lp.z) < size.z * 0.5 + 0.5 and lp.y > -0.5 and lp.y < 3.0:
			on = true
			lean += Vector2(lp.x / (size.x * 0.5), lp.z / (size.z * 0.5))
	_load = move_toward(_load, 1.0 if on else 0.0, delta * 3.0)
	_lean = _lean.lerp(lean.limit_length(1.0), 1.0 - exp(-4.0 * delta))
	var y := sin(_t * 1.3) * bob - _load * dip
	var tilt := Basis(Vector3.FORWARD, -_lean.x * 0.05) * Basis(Vector3.RIGHT, _lean.y * 0.05)
	transform = Transform3D(_rest.basis * tilt * Basis(Vector3.FORWARD, sin(_t * 0.9) * 0.012), _rest.origin + Vector3(0, y, 0))
