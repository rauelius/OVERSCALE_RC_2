class_name GlassWall
extends StaticBody3D
## A glass safety wall (Meriden Square): it stops you, but every hit cracks
## it a little more, and the fifth hit breaks it - and whoever broke it goes
## through. A few seconds later it's put back, good as new. Panels are the
## CollisionShape3D / MeshInstance3D pairs the track builder adds (named
## "Panel<n>" and "Panel<n>Col").

@export var hits_to_break := 5
@export var reset_time := 4.0
## Which way is "through" (world, flat): the side away from the road.
@export var outward := Vector3(0, 0, -1)

var hits := 0
var _cool := {}
var _broken_left := 0.0
var _cracks: Array[Node3D] = []
var _panels: Array[MeshInstance3D] = []
var _shapes: Array[CollisionShape3D] = []
var _glass_mat: StandardMaterial3D
var _layer := 1
var _crack_mat: StandardMaterial3D


func _ready() -> void:
	set_meta("surface", "glass")
	for c in get_children():
		if c is MeshInstance3D:
			_panels.append(c as MeshInstance3D)
		elif c is CollisionShape3D:
			_shapes.append(c as CollisionShape3D)
	_crack_mat = StandardMaterial3D.new()
	_crack_mat.albedo_color = Color(0.95, 0.98, 1.0, 0.9)
	_crack_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_crack_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


func _physics_process(delta: float) -> void:
	for c in _cool.keys():
		_cool[c] = float(_cool[c]) - delta
		if _cool[c] <= 0.0:
			_cool.erase(c)
	if _broken_left > 0.0:
		_broken_left -= delta
		if _broken_left <= 0.0:
			_repair()
		return
	for node in get_tree().get_nodes_in_group("cars"):
		var car := node as RCCar
		if car == null or _cool.has(car):
			continue
		for i in car.get_slide_collision_count():
			var k := car.get_slide_collision(i)
			if k.get_collider() != self:
				continue
			# A real knock, not a scrape along it.
			if car.impact_speed < 8.0 or k.get_normal().dot(-car.global_basis.z) > -0.25:
				continue
			_cool[car] = 0.5
			_hit(car, k.get_position())
			break


func _hit(car: RCCar, at: Vector3) -> void:
	hits += 1
	if hits >= hits_to_break:
		_shatter(car, at)
		return
	Weapons.play_at(get_parent(), at, "glass_crack", 0.0)
	# Cracks spread from where you hit, more each time.
	var panel := _nearest_panel(at)
	if panel == null:
		return
	for j in 3 + hits * 2:
		var crack := MeshInstance3D.new()
		var bm := BoxMesh.new()
		# Panels are thin along their local x and run along local z, so a
		# crack is a sliver in the y-z face, poking out of both sides.
		bm.size = Vector3(0.32, 0.05, randf_range(0.6, 2.4) * (0.6 + hits * 0.25))
		crack.mesh = bm
		crack.material_override = _crack_mat
		var local := panel.global_transform.affine_inverse() * at
		var half := ((panel.mesh as BoxMesh).size * 0.5) if panel.mesh is BoxMesh else Vector3(0.2, 1.6, 2.0)
		var cy := clampf(local.y + randf_range(-0.7, 0.7), -half.y + 0.2, half.y - 0.2)
		var cz := clampf(local.z + randf_range(-0.9, 0.9), -half.z + 0.2, half.z - 0.2)
		crack.transform = Transform3D(Basis(Vector3.RIGHT, randf() * TAU), Vector3(0.0, cy, cz))
		panel.add_child(crack)
		_cracks.append(crack)


## (Nov 27, Rauel: "In battlesville, the glass should be able to be
## shattered with gun-fire, not just by crashing into it.") A BattlesVille
## shot that hits it (BattleShot): each round cracks it like a knock (the
## fifth breaks it); a rocket or a missile (12+ damage) breaks it at once.
func battle_hit_at(damage: float, _by: Node, at: Vector3) -> void:
	if _broken_left > 0.0:
		return
	if damage >= 12.0:
		_shatter(null, at)
	else:
		_hit(null, at)


func battle_hit(damage: float, by: Node) -> void:
	battle_hit_at(damage, by, global_position)


func _shatter(car: RCCar, at: Vector3) -> void:
	Weapons.play_at(get_parent(), at, "glass_shatter", 3.0)
	for p in _panels:
		p.visible = false
	for s in _shapes:
		s.disabled = true
	_layer = collision_layer
	collision_layer = 0      # gone this very frame, so the car isn't stopped twice
	_broken_left = reset_time
	# Shards.
	var shards := CPUParticles3D.new()
	shards.one_shot = true
	shards.amount = 60
	shards.lifetime = 1.6
	shards.explosiveness = 0.95
	shards.direction = Vector3(outward.x, 0.6, outward.z)
	shards.spread = 55.0
	shards.initial_velocity_min = 6.0
	shards.initial_velocity_max = 14.0
	shards.gravity = Vector3(0, -30, 0)
	var sm := BoxMesh.new()
	sm.size = Vector3(0.25, 0.04, 0.2)
	sm.material = _crack_mat
	shards.mesh = sm
	get_parent().add_child(shards)
	shards.global_position = at
	shards.emitting = true
	get_tree().create_timer(2.0).timeout.connect(shards.queue_free)
	# Through you go.
	# The car's already been stopped by the glass: give it back most of the
	# speed it hit with, on through the gap. (Shot out: no car to push.)
	if car == null:
		return
	var o := Vector3(outward.x, 0, outward.z).normalized()
	var keep := maxf(car.impact_speed * 0.7, 10.0)
	car.speed = maxf(car.speed, keep)
	var along := car.velocity - o * car.velocity.dot(o)
	along.y = 0.0
	car.velocity = along + o * keep + Vector3.UP * 2.0


func _repair() -> void:
	hits = 0
	for c in _cracks:
		if is_instance_valid(c):
			c.queue_free()
	_cracks.clear()
	for p in _panels:
		p.visible = true
	for s in _shapes:
		s.disabled = false
	collision_layer = _layer


func _nearest_panel(at: Vector3) -> MeshInstance3D:
	var best: MeshInstance3D = null
	var bd := INF
	for p in _panels:
		var d := p.global_position.distance_to(at)
		if d < bd:
			bd = d
			best = p
	return best
