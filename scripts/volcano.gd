class_name Volcano
extends Node3D
## The little volcano by the summit: always smoking, glowing and spitting
## embers, and every so often it lobs a lava bomb at a spot near the road.
## Every bomb is announced: a glowing ring appears where it will land and a
## shadow grows as it comes down, so you can steer clear. Cars caught in the
## blast spin out. It gets angrier each lap (more smoke, more bombs).

## Where bombs can land (world positions near the road).
@export var targets: PackedVector3Array = PackedVector3Array()
@export var crater_radius := 14.0
@export var bomb_every_min := 6.0
@export var bomb_every_max := 10.0
@export var flight_time := 2.6
@export var blast_radius := 3.6

var _smoke: CPUParticles3D
var _embers: CPUParticles3D
var _wait := 4.0
var _bombs: Array[Dictionary] = []
var _lava_mat: StandardMaterial3D
var _ring_mat: StandardMaterial3D
var _t := 0.0
var _lap := 1


func _ready() -> void:
	_lava_mat = Weapons.lit(Color(1.0, 0.35, 0.05), 0.4, 3.0)
	_ring_mat = Weapons.lit(Color(1.0, 0.25, 0.05), 0.5, 2.0)
	_ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# Crater: a dark rocky ring with a glowing lava pool.
	var cone := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = crater_radius
	c.bottom_radius = crater_radius * 2.2
	c.height = 14.0
	c.radial_segments = 24
	c.cap_top = false
	cone.mesh = c
	cone.position.y = 3.0
	cone.material_override = Weapons.lit(Color(0.2, 0.17, 0.16), 1.0)
	add_child(cone)
	var pool := MeshInstance3D.new()
	var pd := CylinderMesh.new()
	pd.top_radius = crater_radius * 0.95
	pd.bottom_radius = crater_radius * 0.95
	pd.height = 0.4
	pool.mesh = pd
	pool.position.y = 7.5
	pool.material_override = _lava_mat
	add_child(pool)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.45, 0.15)
	light.light_energy = 2.0
	light.omni_range = 45.0
	light.position.y = 12.0
	add_child(light)
	_smoke = Weapons.puffs(Color(0.35, 0.33, 0.33), 40, 7.0, 4.0)
	_smoke.position.y = 10.0
	_smoke.direction = Vector3.UP
	_smoke.spread = 18.0
	_smoke.initial_velocity_min = 5.0
	_smoke.initial_velocity_max = 9.0
	_smoke.gravity = Vector3(1.5, 0.8, 0)
	add_child(_smoke)
	_smoke.emitting = true
	_embers = CPUParticles3D.new()
	_embers.amount = 40
	_embers.lifetime = 2.5
	var em := SphereMesh.new()
	em.radius = 0.25
	em.height = 0.5
	em.material = _lava_mat
	_embers.mesh = em
	_embers.position.y = 8.0
	_embers.direction = Vector3.UP
	_embers.spread = 35.0
	_embers.initial_velocity_min = 10.0
	_embers.initial_velocity_max = 20.0
	_embers.gravity = Vector3(0, -15, 0)
	add_child(_embers)
	_embers.emitting = true
	_wait = randf_range(2.0, bomb_every_max)


func _physics_process(delta: float) -> void:
	_t += delta
	var lap := Weapons.race_lap(get_tree())
	if lap != _lap:
		# Angrier each lap: more smoke and embers (changing the amount
		# restarts the emitter, so only on a new lap).
		_lap = lap
		_smoke.amount = int(40 * clampf(0.45 + 0.27 * (lap - 1), 0.2, 1.0) / 0.45)
		_embers.amount = int(40 * clampf(0.4 + 0.3 * (lap - 1), 0.2, 1.0) / 0.4)
	if not targets.is_empty():
		_wait -= delta * (1.0 + 0.5 * (lap - 1))
		if _wait <= 0.0:
			_wait = randf_range(bomb_every_min, bomb_every_max)
			_launch(targets[randi() % targets.size()] + Vector3(randf_range(-3, 3), 0, randf_range(-3, 3)))
	for i in range(_bombs.size() - 1, -1, -1):
		if _update_bomb(_bombs[i], delta):
			_bombs.remove_at(i)


func _launch(target: Vector3) -> void:
	var start := global_position + Vector3(0, 9.0, 0)
	var rock := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 1.1
	s.height = 2.2
	rock.mesh = s
	rock.material_override = _lava_mat
	get_parent().add_child(rock)
	rock.global_position = start
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = blast_radius * 0.85
	t.outer_radius = blast_radius
	ring.mesh = t
	ring.scale = Vector3(1, 0.05, 1)
	ring.material_override = _ring_mat.duplicate()
	get_parent().add_child(ring)
	ring.global_position = target + Vector3.UP * 0.15
	var shadow := MeshInstance3D.new()
	var d := CylinderMesh.new()
	d.top_radius = blast_radius * 0.8
	d.bottom_radius = blast_radius * 0.8
	d.height = 0.03
	shadow.mesh = d
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0, 0, 0, 0.5)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow.material_override = sm
	get_parent().add_child(shadow)
	shadow.global_position = target + Vector3.UP * 0.1
	_bombs.append({"rock": rock, "ring": ring, "shadow": shadow, "from": start, "to": target, "t": 0.0, "boom": -1.0})


func _update_bomb(b: Dictionary, delta: float) -> bool:
	if b.boom >= 0.0:
		b.boom -= delta
		if b.boom < 0.0:
			for k in ["ring", "shadow"]:
				(b[k] as Node).queue_free()
			return true
		return false
	b.t += delta
	var k: float = b.t / flight_time
	var from: Vector3 = b.from
	var to: Vector3 = b.to
	var p := from.lerp(to, k)
	p.y = lerpf(from.y, to.y, k) + 4.0 * 45.0 * k * (1.0 - k)
	(b.rock as Node3D).global_position = p
	(b.shadow as Node3D).scale = Vector3.ONE * clampf(0.2 + k, 0.2, 1.2)
	var pulse := 0.5 + 0.5 * sin(b.t * (8.0 + k * 20.0))
	((b.ring as MeshInstance3D).material_override as StandardMaterial3D).albedo_color.a = 0.4 + 0.5 * pulse
	if k >= 1.0:
		(b.rock as Node).queue_free()
		_explode(to)
		b.boom = 1.2
	return false


func _explode(at: Vector3) -> void:
	var fx := Weapons.puffs(Color(1.0, 0.5, 0.15), 40, 1.0, 1.2)
	fx.one_shot = true
	fx.explosiveness = 0.9
	fx.direction = Vector3.UP
	fx.spread = 80.0
	fx.initial_velocity_min = 6.0
	fx.initial_velocity_max = 14.0
	fx.gravity = Vector3(0, -12, 0)
	get_parent().add_child(fx)
	fx.global_position = at + Vector3.UP * 0.5
	fx.emitting = true
	get_tree().create_timer(2.5).timeout.connect(fx.queue_free)
	Weapons.play_at(get_parent(), at, "rumble", 0.0)
	for c in Weapons.cars(get_tree()):
		var car := c as RCCar
		if car.global_position.distance_to(at) < blast_radius + 0.8:
			car.velocity += Vector3.UP * 6.0
			car.take_hit()
