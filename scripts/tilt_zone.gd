class_name TiltZone
extends Area3D
## A tilted surface (the giant pinball table): while a car is on the
## ground inside, it is pushed gently toward the low side, so crossing the
## table you drift downhill and have to countersteer. Grip settles the push
## into a steady sideways slide of about strength / grip (3 m/s at 36).

@export var size := Vector3(100, 30, 100)
## Downhill, in world space (flat).
@export var downhill := Vector3(1, 0, 0)
@export var strength := 36.0

var _cars := {}


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	add_child(cs)
	body_entered.connect(func(b): if b is RCCar: _cars[b] = true)
	body_exited.connect(func(b): _cars.erase(b))


func _physics_process(delta: float) -> void:
	var dir := Vector3(downhill.x, 0.0, downhill.z).normalized()
	for c in _cars.keys():
		var car := c as RCCar
		if not is_instance_valid(car):
			_cars.erase(c)
			continue
		if not car.is_on_floor() or car.in_cannon_flight() or car.is_grinding:
			continue
		var up := car.global_basis.y
		var push := dir - up * dir.dot(up)
		car.velocity += push * strength * delta
