class_name PinballBumper
extends StaticBody3D
## A giant pop bumper: a solid lit post. Touch it and it kicks you away
## sideways with a pop and a flash, without killing much speed, so a
## glancing hit can even be used to change direction quickly.
## The AI treats it like a post in the road and steers round it.

@export var radius := 2.2
@export var height := 2.4
@export var color := Color(1.0, 0.3, 0.2)
@export var kick := 15.0

var _cool := {}
var _flash := 0.0
var _cap_mat: StandardMaterial3D
var _light: OmniLight3D


func _ready() -> void:
	add_to_group("timed_hazards")
	set_meta("surface", "metal")
	var cs := CollisionShape3D.new()
	var sh := CylinderShape3D.new()
	sh.radius = radius
	sh.height = height
	cs.shape = sh
	cs.position.y = height * 0.5
	add_child(cs)
	var skirt := MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = radius
	sm.bottom_radius = radius * 1.05
	sm.height = height * 0.6
	skirt.mesh = sm
	skirt.material_override = Weapons.lit(Color(0.95, 0.95, 0.95), 0.3)
	skirt.position.y = height * 0.3
	add_child(skirt)
	var ring := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = radius * 1.12
	rm.bottom_radius = radius * 1.12
	rm.height = 0.3
	ring.mesh = rm
	ring.material_override = Weapons.lit(Color(0.75, 0.75, 0.8), 0.25)
	ring.position.y = height * 0.62
	add_child(ring)
	var cap := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius * 0.85
	cm.bottom_radius = radius
	cm.height = height * 0.4
	cap.mesh = cm
	_cap_mat = Weapons.lit(color, 0.3, 1.0)
	cap.material_override = _cap_mat
	cap.position.y = height * 0.8
	add_child(cap)
	_light = OmniLight3D.new()
	_light.light_color = color
	_light.light_energy = 0.6
	_light.omni_range = radius * 4.0
	_light.position.y = height + 1.0
	add_child(_light)


func danger_at(_p: Vector3, _ahead: float) -> bool:
	return false


## How far to one side of the bumper the AI passes it.
func pass_offset(wide: bool) -> float:
	return radius + (3.6 if wide else 2.4)


func _physics_process(delta: float) -> void:
	_flash = maxf(_flash - delta * 3.0, 0.0)
	_cap_mat.emission_energy_multiplier = 1.0 + _flash * 6.0
	_light.light_energy = 0.6 + _flash * 5.0
	for c in _cool.keys():
		_cool[c] = float(_cool[c]) - delta
		if _cool[c] <= 0.0:
			_cool.erase(c)
	for c in Weapons.cars(get_tree()):
		var car := c as RCCar
		if _cool.has(car):
			continue
		var dv := car.global_position - global_position
		if dv.y < -1.0 or dv.y > height + 1.5:
			continue
		dv.y = 0.0
		if dv.length() < radius + 1.3:
			_cool[car] = 0.5
			var away := dv.normalized() if dv.length() > 0.1 else -car.global_basis.z
			car.velocity += away * kick + Vector3.UP * 2.0
			car.speed *= 0.88
			_flash = 1.0
			Weapons.play_at(self, global_position, "bumper", 0.0)
