class_name RumbleZone
extends Area3D
## A stretch of shaky ground (escalator steps, roots, loose boards): while a
## car is on it, it gets small jolts. Readable, harmless, and it rattles.

@export var size := Vector3(6, 4, 20)
@export var strength := 1.4
@export var every := 0.09

var _cars := {}


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	add_child(cs)
	body_entered.connect(func(b): if b is RCCar: _cars[b] = 0.0)
	body_exited.connect(func(b): _cars.erase(b))


func _physics_process(delta: float) -> void:
	for c in _cars.keys():
		var car := c as RCCar
		if not is_instance_valid(car):
			_cars.erase(c)
			continue
		_cars[c] = float(_cars[c]) - delta
		if _cars[c] <= 0.0 and car.is_on_floor() and absf(car.speed) > 4.0:
			_cars[c] = every * randf_range(0.8, 1.3)
			car.velocity += car.global_basis.y * strength * randf_range(0.6, 1.0)
