class_name SnakeEgg
extends Node3D
## An egg the giant snake drops as it hops over the road (Backyard Canyon,
## last lap). It falls, lands on the road, wobbles and blinks for a moment,
## then pops with a small blast: anyone close is knocked into a spin. Drive
## into one and it goes off right away.

@export var fuse := 1.5
@export var radius := 3.2

var velocity := Vector3.ZERO
var _landed := false
var _t := 0.0
var _shell: MeshInstance3D
var _mat: StandardMaterial3D
var _life := 0.0


func _ready() -> void:
	_shell = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.7
	s.height = 1.4
	_shell.mesh = s
	_shell.scale = Vector3(1.0, 1.25, 1.0)
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color(0.95, 0.9, 0.78)
	_mat.roughness = 0.5
	_mat.emission_enabled = true
	_mat.emission = Color(1.0, 0.25, 0.1)
	_mat.emission_energy_multiplier = 0.0
	_shell.material_override = _mat
	add_child(_shell)
	# Brown speckles.
	for i in 7:
		var sp := MeshInstance3D.new()
		var ss := SphereMesh.new()
		ss.radius = 0.13
		ss.height = 0.1
		sp.mesh = ss
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.45, 0.3, 0.15)
		sp.material_override = m
		var a := TAU * i / 7.0 + 0.4
		var y := randf_range(-0.5, 0.6)
		var r := sqrt(maxf(1.0 - y * y / 0.8, 0.1)) * 0.68
		sp.position = Vector3(cos(a) * r, y * 1.1, sin(a) * r)
		sp.look_at_from_position(sp.position, sp.position * 2.0, Vector3.UP if absf(y) < 0.6 else Vector3.RIGHT)
		_shell.add_child(sp)


func _physics_process(delta: float) -> void:
	_life += delta
	if _life > 12.0:
		queue_free()
		return
	if not _landed:
		velocity += Vector3.DOWN * 30.0 * delta
		var from := global_position
		var to := from + velocity * delta
		var q := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 0.2, to + Vector3.DOWN * 0.8)
		q.collision_mask = 1
		q.exclude = _car_rids()
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty() and (hit.normal as Vector3).y > 0.5:
			global_position = (hit.position as Vector3) + Vector3.UP * 0.85
			_landed = true
			Weapons.play_at(get_parent(), global_position, "mud_squelch", -6.0)
		else:
			global_position = to
			rotate_x(delta * 5.0)
		if _hits_car(1.7):
			_pop()
		return
	# Sitting on the road: upright, wobbling harder and blinking faster.
	_t += delta
	var k := clampf(_t / fuse, 0.0, 1.0)
	rotation = Vector3(sin(_t * (14.0 + 26.0 * k)) * 0.25 * k, 0.0, cos(_t * (11.0 + 22.0 * k)) * 0.2 * k)
	var blink := 0.5 + 0.5 * sin(_t * lerpf(8.0, 40.0, k))
	_mat.emission_energy_multiplier = blink * (0.5 + 2.5 * k)
	if _t >= fuse or _hits_car(1.7):
		_pop()


func _car_rids() -> Array[RID]:
	var out: Array[RID] = []
	for c in Weapons.cars(get_tree()):
		out.append((c as CollisionObject3D).get_rid())
	return out


func _hits_car(r: float) -> bool:
	for c in Weapons.cars(get_tree()):
		if (c as Node3D).global_position.distance_to(global_position) < r:
			return true
	return false


func _pop() -> void:
	var at := global_position
	Weapons.play_at(get_parent(), at, "egg_pop", 4.0)
	var fx := Weapons.puffs(Color(1.0, 0.8, 0.35), 34, 0.9, 1.0)
	fx.one_shot = true
	fx.explosiveness = 0.95
	fx.direction = Vector3.UP
	fx.spread = 85.0
	fx.initial_velocity_min = 5.0
	fx.initial_velocity_max = 11.0
	fx.gravity = Vector3(0, -14, 0)
	get_parent().add_child(fx)
	fx.global_position = at
	fx.emitting = true
	get_tree().create_timer(2.0).timeout.connect(fx.queue_free)
	# Shell bits.
	var shell := CPUParticles3D.new()
	shell.one_shot = true
	shell.amount = 18
	shell.lifetime = 1.2
	shell.explosiveness = 1.0
	shell.direction = Vector3.UP
	shell.spread = 70.0
	shell.initial_velocity_min = 6.0
	shell.initial_velocity_max = 12.0
	shell.gravity = Vector3(0, -25, 0)
	var bm := BoxMesh.new()
	bm.size = Vector3(0.3, 0.06, 0.25)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.95, 0.9, 0.78)
	bm.material = sm
	shell.mesh = bm
	get_parent().add_child(shell)
	shell.global_position = at
	shell.emitting = true
	get_tree().create_timer(1.6).timeout.connect(shell.queue_free)
	for c in Weapons.cars(get_tree()):
		var car := c as RCCar
		if car.global_position.distance_to(at) < radius:
			car.velocity += Vector3.UP * 5.0
			car.take_hit()
	queue_free()
