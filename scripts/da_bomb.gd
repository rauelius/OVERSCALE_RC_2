class_name DaBomb
extends Node3D
## (Nov 18, Rauel's Phase 5 batch 2) DA BOMB: Tabitha's Black Heart model
## (only the model; the effects are racing's own). Dropped behind you, or
## lobbed about 20 m ahead with the stick forward. It sits blinking over a red
## ring that shows its reach for 0.75 s, then a big fiery blast: every other
## racer within 15 m spins out (3 honeycombs dropped). Nothing stops it, and
## it never hits you.

const FUSE := 0.75
const RADIUS := 15.0
const THROW := 20.0
const LOB_TIME := 0.7

var owner_car: RCCar
var _model: Node3D
var _mat: StandardMaterial3D
var _ring: MeshInstance3D
var _vel := Vector3.ZERO
var _flying := false
var _fuse := -1.0
var _age := 0.0


func launch(from: RCCar, forward: bool) -> void:
	owner_car = from
	add_to_group("da_bombs")
	var b := from.global_basis
	_build()
	if forward:
		_flying = true
		global_position = from.global_position + b.y * 1.2 - b.z * 1.5
		var flat := -b.z
		# Lands THROW m ahead of where the car will be (it keeps the car's own
		# speed), LOB_TIME s later, from 1.2 m up.
		var horiz := flat * (THROW / LOB_TIME) + from.velocity.project(flat)
		_vel = horiz + Vector3.UP * ((9.8 * LOB_TIME * LOB_TIME * 0.5 - 1.2) / LOB_TIME)
		Weapons.play_at(get_parent(), global_position, "balloon_throw", -2.0)
	else:
		global_position = from.global_position + b.z * (from.model_length * 0.5 + 1.2) + b.y * 0.4
		_land()


func _build() -> void:
	_model = Node3D.new()
	add_child(_model)
	var toy := SpecialModels.make("heart", 1.3)
	if toy:
		_model.add_child(toy)
	else:
		var body := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.55
		s.height = 1.1
		body.mesh = s
		body.material_override = Weapons.lit(Color(0.1, 0.0, 0.05), 0.3, 1.0)
		_model.add_child(body)
	# The blink: an overlay that flashes red.
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_mat.albedo_color = Color(1.0, 0.1, 0.1, 0.0)
	for mi in _model.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_overlay = _mat


func _land() -> void:
	_flying = false
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 3.0, global_position + Vector3.DOWN * 12.0)
	var ex: Array[RID] = []
	for c in Weapons.cars(get_tree()):
		ex.append((c as CollisionObject3D).get_rid())
	q.exclude = ex
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		global_position = (hit.position as Vector3) + Vector3.UP * 0.65
	_fuse = FUSE
	# The reach: a red ring on the road.
	_ring = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = RADIUS - 0.5
	t.outer_radius = RADIUS
	t.rings = 64
	_ring.mesh = t
	_ring.scale = Vector3(1.0, 0.05, 1.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.0, 0.1, 0.12, 0.7)
	m.no_depth_test = true
	_ring.material_override = m
	add_child(_ring)
	_ring.position = Vector3(0, -0.55, 0)
	Weapons.play_at(get_parent(), global_position, "dart_fire", -4.0)


func _physics_process(delta: float) -> void:
	_age += delta
	if _flying:
		_vel += Vector3.DOWN * 9.8 * delta
		var step := _vel * delta
		var space := get_world_3d().direct_space_state
		var q := PhysicsRayQueryParameters3D.create(global_position, global_position + step)
		var ex: Array[RID] = []
		for c in Weapons.cars(get_tree()):
			ex.append((c as CollisionObject3D).get_rid())
		q.exclude = ex
		var hit := space.intersect_ray(q)
		_model.rotation.x += delta * 6.0
		if not hit.is_empty() or _age > 3.0:
			if not hit.is_empty():
				global_position = hit.position
			_model.rotation = Vector3.ZERO
			_land()
		else:
			global_position += step
		return
	if _fuse < 0.0:
		return
	_fuse -= delta
	var w := 1.0 - _fuse / FUSE
	var blink := absf(sin(_age * lerpf(14.0, 40.0, w)))
	_mat.albedo_color.a = blink * 0.8
	_model.scale = Vector3.ONE * (1.0 + w * 0.35 + blink * 0.1)
	(_ring.material_override as StandardMaterial3D).albedo_color.a = 0.35 + blink * 0.55
	if _fuse <= 0.0:
		_blast()


func _blast() -> void:
	var world := get_parent()
	var at := global_position
	for c in Weapons.cars(get_tree()):
		var o := c as RCCar
		if o == owner_car or o.springing:
			continue   # never you (and a Springy jump clears it)
		var rel := o.global_position - at
		if Vector2(rel.x, rel.z).length() <= RADIUS and absf(rel.y) < 8.0:
			if o.take_hit(-1.0, true, true) and is_instance_valid(owner_car):
				owner_car.scored_hit.emit()
	fireball(world, at, RADIUS)
	Weapons.play_at(world, at, "bv_explosion_big", 4.0)
	# Shake the cameras that are close.
	for cam in get_tree().get_nodes_in_group("chase_camera"):
		var d := (cam as Node3D).global_position.distance_to(at)
		if d < RADIUS * 2.5 and cam.has_method("shake"):
			cam.call("shake", lerpf(0.5, 0.1, d / (RADIUS * 2.5)))
	queue_free()


## A big fiery blast: a flash, an orange fireball that swells and fades,
## sparks and smoke.
static func fireball(world: Node, at: Vector3, radius: float) -> void:
	var root := Node3D.new()
	world.add_child(root)
	root.global_position = at
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.55, 0.15)
	light.light_energy = 10.0
	light.omni_range = radius * 1.4
	root.add_child(light)
	# The fireball: a glowing core that swells and fades (added light, so it
	# never darkens), and big flame puffs rolling out.
	var ball := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	ball.mesh = s
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(1.0, 0.5, 0.1, 0.9)
	ball.material_override = m
	ball.scale = Vector3.ONE * 0.5
	ball.position.y = 1.0
	root.add_child(ball)
	var fire := Weapons.puffs(Color(1.0, 0.55, 0.12, 1.0), 70, 0.9, 2.4)
	fire.one_shot = true
	fire.explosiveness = 0.95
	fire.spread = 180.0
	fire.initial_velocity_min = radius * 0.6
	fire.initial_velocity_max = radius * 1.1
	fire.damping_min = radius * 0.8
	fire.damping_max = radius * 1.2
	fire.gravity = Vector3(0, 3.0, 0)
	root.add_child(fire)
	fire.position.y = 1.0
	fire.emitting = true
	var smoke := Weapons.puffs(Color(0.35, 0.32, 0.3, 0.55), 26, 1.8, 1.1)
	smoke.one_shot = true
	smoke.explosiveness = 0.6
	smoke.spread = 45.0
	smoke.direction = Vector3.UP
	smoke.initial_velocity_min = 3.0
	smoke.initial_velocity_max = 6.0
	smoke.gravity = Vector3(0, 1.0, 0)
	root.add_child(smoke)
	smoke.position.y = 1.5
	smoke.emitting = true
	var tw := root.create_tween()
	tw.tween_property(ball, "scale", Vector3.ONE * radius * 0.45, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(m, "albedo_color", Color(1.0, 0.3, 0.05, 0.0), 0.45)
	tw.parallel().tween_property(light, "light_energy", 0.0, 0.6)
	tw.tween_callback(ball.queue_free)
	tw.tween_interval(2.0)
	tw.tween_callback(root.queue_free)
