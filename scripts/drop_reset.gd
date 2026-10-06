class_name DropReset
extends Area3D
## Where you end up after going through a broken glass wall (Meriden
## Square): into the fountain below (a splash, then you're put back at the
## foot of the escalator) or into the tar pit on the building site (you sink,
## stuck, then you're put back at the last checkpoint).

@export var size := Vector3(30, 14, 30)
@export_enum("fountain", "tar") var kind := "fountain"
## Where the fountain sends you (identity = the last checkpoint).
@export var reset_to := Transform3D.IDENTITY

var _busy := {}


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	add_child(cs)



# Polled rather than body_entered, so a car put back inside (or one that was
# already in when it got free) is still caught.
func _physics_process(_delta: float) -> void:
	for b in get_overlapping_bodies():
		if b is RCCar and (b as RCCar).since_respawn() > 0.3:
			_on_body(b)


func _on_body(b: Node) -> void:
	var car := b as RCCar
	if car == null or _busy.has(car) or car.held_left > 0.0:
		return
	_busy[car] = true
	var stamp: int = car._last_respawn_ms
	if kind == "fountain":
		Weapons.play_at(get_parent(), car.global_position, "splash", 4.0)
		car.hold(1.0)
		_splash(car.global_position)
		await get_tree().create_timer(0.9).timeout
	else:
		Weapons.play_at(get_parent(), car.global_position, "mud_squelch", 2.0)
		car.hold(2.4)
		var t := 0.0
		var from := car.global_position
		while t < 2.2 and is_instance_valid(car) and car._last_respawn_ms == stamp:
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
			# Stuck fast, sinking, wheels spinning.
			car.global_position = from + Vector3.DOWN * t * 0.45 + Vector3(sin(t * 40.0) * 0.04, 0, 0)
	# (Unless something else already put the car back meanwhile.)
	if is_instance_valid(car) and car._last_respawn_ms == stamp:
		if kind == "fountain" and reset_to != Transform3D.IDENTITY:
			car.set_respawn_point(reset_to)
		car.respawn()
	_busy.erase(car)


func _splash(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 50
	p.lifetime = 1.2
	p.explosiveness = 0.9
	p.direction = Vector3.UP
	p.spread = 35.0
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 12.0
	p.gravity = Vector3(0, -25, 0)
	var sm := SphereMesh.new()
	sm.radius = 0.25
	sm.height = 0.5
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.7, 0.85, 1.0, 0.7)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.material = m
	p.mesh = sm
	get_parent().add_child(p)
	p.global_position = at
	p.emitting = true
	get_tree().create_timer(1.6).timeout.connect(p.queue_free)
