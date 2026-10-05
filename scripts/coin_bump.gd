class_name CoinBump
extends StaticBody3D
## A slot machine that pays out when you hit it: brush it and it bursts
## coins (just for show) and you lose a little speed. It stays put.

@export var size := Vector3(2.0, 3.0, 2.0)
var _cool := {}
var _coins: CPUParticles3D


func _ready() -> void:
	_coins = CPUParticles3D.new()
	_coins.emitting = false
	_coins.one_shot = true
	_coins.amount = 24
	_coins.lifetime = 0.9
	_coins.explosiveness = 0.9
	_coins.direction = Vector3.UP
	_coins.spread = 60.0
	_coins.initial_velocity_min = 4.0
	_coins.initial_velocity_max = 8.0
	_coins.gravity = Vector3(0, -22, 0)
	var cm := CylinderMesh.new()
	cm.top_radius = 0.18
	cm.bottom_radius = 0.18
	cm.height = 0.05
	cm.material = Weapons.lit(Color(1.0, 0.82, 0.25), 0.3, 1.5)
	_coins.mesh = cm
	_coins.position = Vector3(0, size.y * 0.6, 0)
	add_child(_coins)


func _physics_process(delta: float) -> void:
	for k in _cool.keys():
		_cool[k] = float(_cool[k]) - delta
		if _cool[k] <= 0.0:
			_cool.erase(k)
	for c in Weapons.cars(get_tree()):
		var car := c as RCCar
		if _cool.has(car):
			continue
		var l := to_local(car.global_position)
		if absf(l.x) < size.x * 0.5 + 1.0 and absf(l.z) < size.z * 0.5 + 1.0 and l.y > -1.0 and l.y < size.y:
			_cool[car] = 1.0
			car.speed *= 0.9
			_coins.restart()
			Weapons.play_at(self, global_position, "item_pickup", -8.0)
