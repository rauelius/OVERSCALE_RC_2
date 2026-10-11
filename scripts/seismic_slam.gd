class_name SeismicSlam
extends Node3D
## Seismic Slam as a racing item (Oct 8, Rauel: try Anthony's battle special
## in racing). You hop, then slam the road: every car close round you (in
## front, beside or behind) spins out and is shoved away from you. A
## shield blocks it. A defence when you're boxed in, a way to clear the
## pack. Made by Weapons.use().

@export var radius := 13.0
@export var spin_seconds := 1.1
@export var shove := 14.0

var owner_car: RCCar
var _t := 0.0
var _slammed := false
var _ring: MeshInstance3D


func launch(car: RCCar) -> void:
	owner_car = car
	car.velocity += car.global_basis.y * 6.5
	car.floor_snap_length = 0.0
	car.set("_launch_left", 0.3)
	global_position = car.global_position
	Weapons.play_at(car.get_parent(), car.global_position, "hammer_wind", -2.0)


func _physics_process(delta: float) -> void:
	if owner_car == null or not is_instance_valid(owner_car):
		queue_free()
		return
	_t += delta
	if not _slammed:
		global_position = owner_car.global_position
		# Down hard, and slam on the landing (or after a moment anyway).
		if _t > 0.18:
			owner_car.velocity -= owner_car.global_basis.y * 40.0 * delta
		if (_t > 0.25 and owner_car.is_on_floor()) or _t > 0.7:
			_slam()
		return
	if _ring:
		var k := clampf((_t - 0.0) / 0.45, 0.0, 1.0)
		_ring.scale = Vector3.ONE * lerpf(0.1, 1.0, k)
		(_ring.material_override as StandardMaterial3D).albedo_color.a = 0.8 * (1.0 - k)
		if k >= 1.0:
			queue_free()


func _slam() -> void:
	_slammed = true
	_t = 0.0
	var p := owner_car.global_position
	global_position = p
	var hits := 0
	for c in Weapons.cars(get_tree()):
		var o := c as RCCar
		if o == owner_car:
			continue
		var rel := o.global_position - p
		if rel.length() > radius or absf(rel.dot(owner_car.global_basis.y)) > 4.0:
			continue
		var away := rel - owner_car.global_basis.y * rel.dot(owner_car.global_basis.y)
		away = away.normalized() if away.length() > 0.2 else owner_car.global_basis.x
		if o.take_hit(spin_seconds):
			hits += 1
			o.velocity += away * shove * (1.0 - rel.length() / radius * 0.5) + owner_car.global_basis.y * 3.0
	if hits > 0:
		owner_car.scored_hit.emit()
	# The look: an expanding ring of dust and a thump (and Rauel's heavy
	# impact ring, Oct 11).
	VFX.ring(get_parent(), p, "heavy", radius * 2.3, 0.75)
	var t := TorusMesh.new()
	t.inner_radius = radius - 1.2
	t.outer_radius = radius
	t.rings = 40
	t.ring_segments = 6
	_ring = MeshInstance3D.new()
	_ring.mesh = t
	var m := Weapons.lit(Color(1.0, 0.65, 0.25), 0.6, 1.5)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring.material_override = m
	_ring.scale = Vector3.ONE * 0.1
	add_child(_ring)
	_ring.global_basis = owner_car.global_basis.orthonormalized() * Basis.from_scale(Vector3(1, 0.3, 1))
	var dust := Weapons.puffs(Color(0.7, 0.6, 0.45, 0.8), 40, 0.8, 0.6)
	dust.one_shot = true
	dust.explosiveness = 0.95
	dust.direction = Vector3.UP
	dust.spread = 80.0
	dust.initial_velocity_min = 6.0
	dust.initial_velocity_max = 14.0
	add_child(dust)
	dust.emitting = true
	Weapons.play_at(get_parent(), p, "hand_slam", 4.0)
	Weapons.play_at(get_parent(), p, "rumble", 0.0)
