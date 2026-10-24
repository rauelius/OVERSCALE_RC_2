extends Node3D
## Connecticut Tour, Level 6 (Flurry Ridge): the Snowball Effect, the
## level's secret one-time weapon. An enormous snowball rolls off ahead of
## the car that let it go and follows the ground: downhill speeds it up and
## turns it toward the low side, it leans toward enemy cars near its way,
## and every enemy car it rolls over takes a heavy hit and is thrown aside
## (into whatever's next to it). Breakables it rolls through break. It lasts
## 15 seconds, or till it stops at the bottom of a slope or drops off
## something. Fired by powder_ridge_tour.gd.

var owner_car: Node3D
var dir := Vector3.FORWARD
var speed := 17.0
var radius := 3.0
var life := 15.0
const DAMAGE := 45.0

var _t := 0.0
var _slow := 0.0
var _hit := {}
var _ball: MeshInstance3D
var _trail: CPUParticles3D
var _prop_t := 0.0
var _ex: Array[RID] = []


func _ready() -> void:
	dir.y = 0.0
	dir = dir.normalized() if dir.length() > 0.1 else Vector3.FORWARD
	_ball = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 20
	sm.rings = 10
	_ball.mesh = sm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.95, 0.97, 1.0)
	m.roughness = 1.0
	_ball.material_override = m
	add_child(_ball)
	# (lumps on it, so the roll shows)
	for k in 8:
		var lump := MeshInstance3D.new()
		var ls := SphereMesh.new()
		ls.radius = radius * 0.35
		ls.height = radius * 0.7
		lump.mesh = ls
		lump.material_override = m
		var a := TAU * k / 8.0
		lump.position = Vector3(cos(a), sin(a * 1.7), sin(a)).normalized() * radius * 0.85
		_ball.add_child(lump)
	_trail = Weapons.puffs(Color(0.95, 0.97, 1.0, 0.7), 40, 1.2, 1.0)
	_trail.direction = Vector3.UP
	_trail.spread = 60.0
	_trail.initial_velocity_min = 1.0
	_trail.initial_velocity_max = 3.0
	_trail.gravity = Vector3(0, -1.0, 0)
	_trail.position = Vector3(0, -radius * 0.8, 0)
	add_child(_trail)
	_trail.emitting = true
	for c in get_tree().get_nodes_in_group("battle_cars"):
		_ex.append((c as CollisionObject3D).get_rid())
	Weapons.play_at(get_parent(), global_position, "rumble", 4.0)


## The ground's height under (x, z), or -INF off the edge of everything.
func _ground(p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, p.y + 6.0, p.z), Vector3(p.x, p.y - 40.0, p.z))
	q.collision_mask = 1
	q.exclude = _ex
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return float(hit.position.y) if not hit.is_empty() else -INF


func _physics_process(delta: float) -> void:
	_t += delta
	if _t > life:
		_end()
		return
	var p := global_position
	var foot := p + Vector3.DOWN * radius
	var gy := _ground(foot)
	if gy == -INF:
		_end()
		return
	var side := dir.cross(Vector3.UP).normalized()
	var ahead := _ground(foot + dir * 2.5)
	var gl := _ground(foot - side * 2.5)
	var gr := _ground(foot + side * 2.5)
	if ahead != -INF:
		# Downhill pulls it on (and uphill slows it).
		var fall := (gy - ahead) / 2.5
		speed = clampf(speed + fall * 26.0 * delta - 0.8 * delta, 0.0, 32.0)
	if gl != -INF and gr != -INF:
		dir = (dir + side * clampf((gl - gr) * 0.25, -1.0, 1.0) * delta * 2.0).normalized()
	# It leans toward an enemy car near its way.
	var best: Node3D = null
	var bd := 40.0
	for c in get_tree().get_nodes_in_group("battle_cars"):
		var car := c as Node3D
		if car == owner_car or not BattleFX.is_alive(car) or (owner_car != null and not BattleFX.is_enemy(owner_car, car)):
			continue
		var to := car.global_position - p
		to.y = 0.0
		if to.length() < bd and to.normalized().dot(dir) > 0.5:
			bd = to.length()
			best = car
	if best:
		var to := best.global_position - p
		to.y = 0.0
		dir = dir.slerp(to.normalized(), clampf(0.9 * delta, 0.0, 1.0)).normalized()
	dir.y = 0.0
	dir = dir.normalized()
	var np := p + dir * speed * delta
	var ny := _ground(Vector3(np.x, p.y, np.z) + Vector3.DOWN * radius)
	if ny == -INF or ny < gy - 4.0:
		_end()   # (over an edge: gone in a burst)
		return
	global_position = Vector3(np.x, ny + radius * 0.9, np.z)
	_ball.rotate(side.normalized(), -speed * delta / radius)
	if speed < 1.5 and _t > 2.0:
		_slow += delta
		if _slow > 1.0:
			_end()
			return
	else:
		_slow = 0.0
	# Enemy cars in its way: flattened and thrown aside.
	for c in get_tree().get_nodes_in_group("battle_cars"):
		var car := c as Node3D
		if car == owner_car or _hit.has(car) or not BattleFX.is_alive(car):
			continue
		if owner_car != null and not BattleFX.is_enemy(owner_car, car):
			continue
		var d := car.global_position - global_position
		var flat := Vector2(d.x, d.z).length()
		if flat < radius + 1.3 and absf(d.y) < radius + 1.5:
			_hit[car] = true
			var away := Vector3(d.x, 0, d.z).normalized() if flat > 0.2 else side
			BattleFX.hurt(car, DAMAGE, owner_car, dir * 12.0 + away * 9.0 + Vector3.UP * 7.0, "snowball")
			Weapons.play_at(get_parent(), car.global_position, "hand_slam", 2.0)
	# Breakables it rolls through.
	_prop_t -= delta
	if _prop_t <= 0.0:
		_prop_t = 0.15
		for n in get_tree().get_nodes_in_group("battle_props"):
			if n is TourProp and not (n as TourProp).dead and (n as Node3D).global_position.distance_to(global_position) < radius + float((n as Node).get_meta("radius", 1.0)):
				(n as TourProp).battle_blast(40.0, owner_car)


func _end() -> void:
	set_physics_process(false)
	var poof := Weapons.puffs(Color(0.95, 0.97, 1.0, 0.8), 50, 1.6, 1.6)
	poof.one_shot = true
	poof.explosiveness = 0.9
	poof.spread = 180.0
	poof.initial_velocity_min = 3.0
	poof.initial_velocity_max = 8.0
	poof.gravity = Vector3(0, -4, 0)
	get_parent().add_child(poof)
	poof.global_position = global_position
	poof.emitting = true
	get_tree().create_timer(2.5, false).timeout.connect(poof.queue_free)
	Weapons.play_at(get_parent(), global_position, "glass_shatter", 0.0)
	queue_free()
