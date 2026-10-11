class_name Pothole
extends Area3D
## A pothole (or a puddle-filled rut): a dark patch on the road. Drive
## through it and the car gets a jolt and loses a little speed. Placed by
## the track generators; `wet` ones also splash and cost a bit of grip.

@export var radius := 1.6
@export var wet := false
@export var speed_loss := 0.9

var _hit := {}


func _ready() -> void:
	# Puddles are gone game-wide (Oct 11, Rauel: they made you lose control);
	# dry potholes stay. (The Water Balloon's puddle is the Puddle weapon.)
	if wet:
		queue_free()
		return
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var c := CylinderShape3D.new()
	c.radius = radius
	c.height = 1.6
	cs.shape = c
	add_child(cs)
	var m := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = radius
	disc.bottom_radius = radius * 0.8
	disc.height = 0.06
	disc.radial_segments = 14
	m.mesh = disc
	m.position.y = 0.04
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.25, 0.3, 0.32, 0.9) if wet else Color(0.08, 0.07, 0.06)
	mat.roughness = 0.1 if wet else 1.0
	mat.metallic = 0.3 if wet else 0.0
	if wet:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material_override = mat
	m.scale = Vector3(1.0, 1.0, randf_range(0.7, 1.1))
	m.rotation.y = randf() * TAU
	add_child(m)
	body_entered.connect(_on_enter)


func _on_enter(body: Node) -> void:
	var car := body as RCCar
	if car == null or not car.is_on_floor():
		return
	var now := Time.get_ticks_msec()
	if now - int(_hit.get(car, -9999)) < 600:
		return
	_hit[car] = now
	car.speed *= speed_loss
	car.velocity += car.global_basis.y * 2.5   # the jolt
	if wet:
		car.slip()
		Weapons.play_at(get_parent(), global_position, "splash", -10.0)
	else:
		Weapons.play_at(get_parent(), global_position, "land", -12.0)
