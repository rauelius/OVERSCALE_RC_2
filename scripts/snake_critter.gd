class_name SnakeCritter
extends Node3D
## A small snake on the island: wildlife, not an enemy. Every so often it
## slithers across the road from one side to the other (with a hiss you can
## hear coming), then waits in the grass. Run over it and you lose some grip
## and a bit of speed, so steer around it.
## Placed by the track generator with `from` and `to` (either side of the road).

@export var from := Vector3.ZERO
@export var to := Vector3.ZERO
@export var speed := 3.2
@export var wait_min := 2.0
@export var wait_max := 6.0
@export var segments := 12

var _k := 0.0
var _dir := 1.0
var _wait := 2.0
var _moving := false
var _parts: Array[MeshInstance3D] = []
var _hit := {}
var _t := 0.0


func _ready() -> void:
	var a := Weapons.lit(Color(0.25, 0.45, 0.12))   # bright bands so it reads at speed
	var b := Weapons.lit(Color(0.95, 0.78, 0.15))
	for i in segments:
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		var r := lerpf(0.26, 0.1, float(i) / segments)
		s.radius = r
		s.height = r * 2.0
		s.radial_segments = 8
		s.rings = 4
		m.mesh = s
		m.material_override = a if i % 2 == 0 else b
		add_child(m)
		_parts.append(m)
	# Eyes on the head.
	for side: float in [-1.0, 1.0]:
		var e := MeshInstance3D.new()
		var es := SphereMesh.new()
		es.radius = 0.07
		es.height = 0.14
		e.mesh = es
		e.material_override = Weapons.lit(Color(0.05, 0.05, 0.05))
		e.position = Vector3(side * 0.12, 0.12, -0.12)
		_parts[0].add_child(e)
	_wait = randf_range(0.0, wait_max)
	_place()


func _physics_process(delta: float) -> void:
	_t += delta
	if not _moving:
		_wait -= delta
		if _wait <= 0.0:
			_moving = true
			_hit.clear()
			if _player_near(30.0):
				Weapons.play_at(self, global_position, "hiss", -14.0)
		_place()
		return
	_k += _dir * speed * delta / maxf(from.distance_to(to), 0.1)
	if _k >= 1.0 or _k <= 0.0:
		_k = clampf(_k, 0.0, 1.0)
		_dir = -_dir
		_moving = false
		_wait = randf_range(wait_min, wait_max)
	_place()
	for c in Weapons.cars(get_tree()):
		var car := c as RCCar
		if _hit.has(car):
			continue
		if car.global_position.distance_to(_parts[0].global_position) < 1.4 or car.global_position.distance_to(_parts[segments / 2].global_position) < 1.3:
			_hit[car] = true
			car.slip()
			car.speed *= 0.8
			Weapons.play_at(self, car.global_position, "hiss", -6.0)


## Lay the body out behind the head along the crossing line, wiggling.
func _place() -> void:
	var line := to - from
	var flat := Vector3(line.x, 0.0, line.z).normalized() * _dir
	var side := flat.cross(Vector3.UP)
	var head := from.lerp(to, _k)
	for i in _parts.size():
		var back := float(i) * 0.3
		var p := head - flat * back
		var wig := sin(_t * (9.0 if _moving else 1.5) - i * 0.9) * (0.35 if _moving else 0.08)
		var pos := p + side * wig
		var q := PhysicsRayQueryParameters3D.create(pos + Vector3.UP * 3.0, pos + Vector3.DOWN * 6.0)
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and not (hit.collider is RCCar):
			pos.y = (hit.position as Vector3).y + 0.15
		_parts[i].global_position = pos
	if _parts.size() > 1:
		var d := _parts[0].global_position - _parts[1].global_position
		if d.length() > 0.01:
			_parts[0].look_at(_parts[0].global_position + d, Vector3.UP)


func _player_near(dist: float) -> bool:
	for c in Weapons.cars(get_tree()):
		if not (c as RCCar).bot and (c as Node3D).global_position.distance_to(global_position) < dist:
			return true
	return false
