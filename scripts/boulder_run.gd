class_name BoulderRun
extends Node3D
## Rocks that come down the mountainside and roll across the road.
## Each one is announced first: pebbles trickle down, dust puffs up and the
## ground rumbles at the top of the slope, so you can read it coming.
##   small  - bounces across quickly; clipping one shakes your grip
##   medium - rolls across steadily; it spins you out
##   large  - slow and huge; sometimes it stops ON the road and stays a while
## Placed by the track generator: `from` (up the slope) and `to` (down the
## slope, across the road), both world positions.

@export var from := Vector3.ZERO
@export var to := Vector3.ZERO
## Seconds between rocks on lap 1 (it gets busier on laps 2 and 3).
@export var every_min := 7.0
@export var every_max := 13.0
@export var warn_time := 1.6

var _wait := 3.0
var _warn_left := -1.0
var _rocks: Array[Dictionary] = []   # {node, r, kind, k, speed, lodged, hit}
var _pebbles: CPUParticles3D
var _dust: CPUParticles3D
var _rock_mat: StandardMaterial3D


func _ready() -> void:
	_wait = randf_range(1.0, every_max)
	_rock_mat = Weapons.lit(Color(0.45, 0.42, 0.38), 0.95)
	_dust = Weapons.puffs(Color(0.62, 0.55, 0.45), 30, 1.4, 0.9)
	_dust.direction = Vector3.UP
	_dust.spread = 70.0
	_dust.initial_velocity_min = 1.0
	_dust.initial_velocity_max = 3.0
	_dust.gravity = Vector3(0, 0.5, 0)
	add_child(_dust)
	_pebbles = CPUParticles3D.new()
	_pebbles.emitting = false
	_pebbles.amount = 24
	_pebbles.lifetime = 1.2
	var pm := SphereMesh.new()
	pm.radius = 0.15
	pm.height = 0.3
	pm.material = _rock_mat
	_pebbles.mesh = pm
	_pebbles.direction = (to - from).normalized()
	_pebbles.spread = 25.0
	_pebbles.initial_velocity_min = 4.0
	_pebbles.initial_velocity_max = 8.0
	_pebbles.gravity = Vector3(0, -25, 0)
	add_child(_pebbles)


func _physics_process(delta: float) -> void:
	var lap := Weapons.race_lap(get_tree())
	var busy := 1.0 + 0.5 * (lap - 1)   # lap 2: 1.5x, lap 3: 2x as many
	if _warn_left >= 0.0:
		_warn_left -= delta
		if _warn_left < 0.0:
			_pebbles.emitting = false
			_dust.emitting = false
			_roll()
	else:
		_wait -= delta * busy
		if _wait <= 0.0:
			_wait = randf_range(every_min, every_max)
			_warn_left = warn_time
			_pebbles.global_position = from
			_dust.global_position = from
			_pebbles.emitting = true
			_dust.emitting = true
			if _player_near(from, 70.0):
				Weapons.play_at(self, from, "rumble", -4.0)
	for i in range(_rocks.size() - 1, -1, -1):
		if _update_rock(_rocks[i], delta):
			(_rocks[i].node as Node3D).queue_free()
			_rocks.remove_at(i)


func _roll() -> void:
	var roll := randf()
	var kind := "small" if roll < 0.45 else ("medium" if roll < 0.82 else "large")
	var r := {"small": 0.55, "medium": 1.3, "large": 2.5}[kind] as float
	var spd := {"small": 22.0, "medium": 15.0, "large": 9.0}[kind] as float
	var body := StaticBody3D.new()   # only gets a collider if it lodges
	var m := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 1.8
	s.radial_segments = 10
	s.rings = 6
	m.mesh = s
	m.material_override = _rock_mat
	m.scale = Vector3(1.0, 0.9, 1.1)
	body.add_child(m)
	add_child(body)
	body.global_position = from
	_rocks.append({"node": body, "mesh": m, "r": r, "kind": kind, "k": 0.0, "speed": spd,
		"lodged": -1.0, "will_lodge": kind == "large" and randf() < 0.35, "hit": {}})


## Moves a rock along; returns true when it's done.
func _update_rock(rk: Dictionary, delta: float) -> bool:
	var node: Node3D = rk.node
	var r: float = rk.r
	if rk.lodged >= 0.0:
		rk.lodged -= delta
		if rk.lodged <= 0.0:
			return true   # it crumbles away
		node.scale = Vector3.ONE * clampf(rk.lodged / 1.0, 0.05, 1.0) if rk.lodged < 1.0 else Vector3.ONE
		return false
	var length := from.distance_to(to)
	rk.k += rk.speed * delta / maxf(length, 1.0)
	if rk.k >= 1.0:
		return true
	var p := from.lerp(to, rk.k)
	# Sit on whatever is below (road or slope); small rocks bounce.
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 12.0, p + Vector3.DOWN * 30.0)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var ground := p.y
	if not hit.is_empty() and not (hit.collider is RCCar):
		ground = (hit.position as Vector3).y
	var hop := absf(sin(rk.k * 30.0)) * 1.2 if rk.kind == "small" else 0.0
	node.global_position = Vector3(p.x, ground + r * 0.9 + hop, p.z)
	var dir := (to - from).normalized()
	(rk.mesh as Node3D).rotate(dir.cross(Vector3.UP).normalized(), -rk.speed * delta / r)
	# Big ones sometimes stop right on the road.
	if rk.will_lodge and rk.k > 0.5 and _on_road(node.global_position):
		rk.lodged = 7.0
		var cs := CollisionShape3D.new()
		var sh := SphereShape3D.new()
		sh.radius = r * 0.9
		cs.shape = sh
		node.add_child(cs)
		Weapons.play_at(self, node.global_position, "land", -2.0)
		return false
	for c in Weapons.cars(get_tree()):
		var car := c as RCCar
		if rk.hit.has(car):
			continue
		if (car.global_position + Vector3.UP * 0.5).distance_to(node.global_position) < r + 1.1:
			rk.hit[car] = true
			if rk.kind == "small":
				car.slip()
				car.speed *= 0.85
			else:
				car.take_hit()
	return false


func _on_road(p: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.0, p + Vector3.DOWN * 8.0)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return not hit.is_empty() and hit.collider is StaticBody3D and (hit.collider as Node).get_parent() is RoadPath


func _player_near(p: Vector3, dist: float) -> bool:
	for c in Weapons.cars(get_tree()):
		if not (c as RCCar).bot and (c as Node3D).global_position.distance_to(p) < dist:
			return true
	return false
