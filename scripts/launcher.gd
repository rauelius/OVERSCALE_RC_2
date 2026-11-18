class_name Launcher
extends Area3D
## A launch ramp that fires cars along a set arc to a landing spot: drive
## onto it and you're flying. Every car (and every AI) lands in the same
## place, whatever speed it came in at. In the air, steering nudges you
## sideways a little.
##
## Set `target` (where to land, world position) and `flight_time`. The arc
## is worked out from the car's gravity.

@export var target := Vector3.ZERO
@export var flight_time := 3.0
## The car's speed when it lands.
@export var land_speed := 40.0
## (Nov 18, Rauel) A titan jump: in races the path is locked to the landing.
## MW Hospital's ramp is not one (it keeps the 11/16 feel).
@export var titan := true
@export var size := Vector3(10.0, 3.0, 8.0)
@export var color := Color(1.0, 0.45, 0.1)

var _recent := {}


func _ready() -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = Vector3(0, size.y * 0.5, 0)
	add_child(shape)
	# Glowing chevrons so it reads as "this fires you".
	for k in 3:
		var m := MeshInstance3D.new()
		var prism := PrismMesh.new()
		prism.size = Vector3(size.x * 0.7, 0.08, 1.6)
		m.mesh = prism
		m.rotation_degrees = Vector3(-90, 0, 0)
		m.position = Vector3(0, 0.08, size.z * 0.35 - k * 2.2)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = color
		mat.emission_enabled = true
		mat.emission = color
		mat.emission_energy_multiplier = 2.5
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.material_override = mat
		add_child(m)
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	for c in _recent.keys():
		_recent[c] -= delta
		if _recent[c] <= 0.0:
			_recent.erase(c)


func _on_body_entered(body: Node) -> void:
	var car := body as RCCar
	if car == null or _recent.has(car):
		return
	_recent[car] = 1.0
	var p := car.global_position
	var t := flight_time
	var g := Vector3.DOWN * car.gravity
	var v := (target - p - 0.5 * g * t * t) / t
	car.fire_cannon(v, t, land_speed, titan)
	car.pad_boosted.emit()
	Weapons.play_at(get_parent(), p, "boost_start", 0.0)


## The arc a car fired from `from` follows (for building the AI's route
## through the air, and for checks).
func arc_point(from: Vector3, k: float, gravity := 30.0) -> Vector3:
	var t := flight_time
	var g := Vector3.DOWN * gravity
	var v := (target - from - 0.5 * g * t * t) / t
	var tt := k * t
	return from + v * tt + 0.5 * g * tt * tt
