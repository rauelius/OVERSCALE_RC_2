class_name BreakableProp
extends RigidBody3D
## Light park furniture (picnic tables, chairs, trash cans, signs) that cars
## can knock flying. The car doesn't bump into it like a wall (props are on
## their own collision layer); instead hitting one sends it tumbling and
## costs the car a little speed. Props drift back to where they were after a
## while, when no one is near.

@export var size := Vector3(1.6, 1.0, 1.0)
@export var color := Color(0.6, 0.4, 0.25)
@export var shape_kind := "box"   # "box" or "can"

var _home: Transform3D
var _knocked := -1.0
var _area: Area3D


func _ready() -> void:
	_home = global_transform
	collision_layer = 8          # layer 4: props
	collision_mask = 1 | 8       # the world and other props (not cars)
	mass = 0.6
	freeze = true                # sits still until a car hits it
	var cs := CollisionShape3D.new()
	var mesh := MeshInstance3D.new()
	if shape_kind == "can":
		var c := CylinderShape3D.new()
		c.radius = size.x * 0.5
		c.height = size.y
		cs.shape = c
		var cm := CylinderMesh.new()
		cm.top_radius = size.x * 0.5
		cm.bottom_radius = size.x * 0.45
		cm.height = size.y
		mesh.mesh = cm
	else:
		var b := BoxShape3D.new()
		b.size = size
		cs.shape = b
		var bm := BoxMesh.new()
		bm.size = size
		mesh.mesh = bm
	cs.position.y = size.y * 0.5
	mesh.position.y = size.y * 0.5
	mesh.material_override = Weapons.lit(color)
	add_child(cs)
	add_child(mesh)
	_area = Area3D.new()
	_area.collision_layer = 0
	_area.collision_mask = 1
	var ac := CollisionShape3D.new()
	var ab := BoxShape3D.new()
	ab.size = size + Vector3(0.6, 0.6, 0.6)
	ac.shape = ab
	ac.position.y = size.y * 0.5
	_area.add_child(ac)
	add_child(_area)
	_area.body_entered.connect(_on_hit)


func _on_hit(body: Node) -> void:
	var car := body as RCCar
	if car == null or _knocked > 0.0:
		return
	_knocked = 12.0
	freeze = false
	var push := car.velocity * 0.9 + Vector3.UP * (3.0 + car.velocity.length() * 0.15)
	apply_central_impulse(push * mass)
	apply_torque_impulse(Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 2.0)
	car.speed *= 0.93
	Weapons.play_at(get_parent(), global_position, "land", -6.0)


func _physics_process(delta: float) -> void:
	if _knocked <= 0.0:
		return
	_knocked -= delta
	if _knocked <= 0.0:
		for c in Weapons.cars(get_tree()):
			if (c as Node3D).global_position.distance_to(_home.origin) < 25.0:
				_knocked = 3.0   # wait until the coast is clear
				return
		freeze = true
		linear_velocity = Vector3.ZERO
		angular_velocity = Vector3.ZERO
		global_transform = _home
