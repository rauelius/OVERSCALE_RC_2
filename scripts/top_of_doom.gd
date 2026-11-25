class_name TopOfDoom
extends Node3D
## Top of Doom (Oct 8, Rauel's notes): a red-and-black spinning top that
## hunts down the car just ahead of you in the race (held down when you use
## it: the car just behind). It runs along the track like a heat-seeking
## missile, gaining fast, and spins out the car it reaches (a shield blocks
## it). With nobody to chase it just runs on down the road and fizzles.
## The target sees "TOP OF DOOM!" while it's coming. Made by Weapons.use().

@export var speed := 70.0
@export var life := 12.0
@export var hit_radius := 1.9
@export var spin_seconds := 1.3
## How close (straight-line) before it stops following the track and goes
## straight for the target.
@export var home_in := 22.0

var owner_car: RCCar
var target: RCCar
var _back := false
var _age := 0.0
var _d := 0.0          # where it is along the main road
var _lat := 0.0        # and how far off its middle
var _route: Path3D
var _len := 0.0
var _homing := false
var _vel := Vector3.ZERO
var _model: Node3D
var _whirr: AudioStreamPlayer3D


func launch(car: RCCar, backward: bool) -> void:
	owner_car = car
	add_to_group("tops_of_doom")
	_back = backward
	target = pick_target(car, backward)
	var rm := car.get_tree().get_first_node_in_group("race_manager")
	_route = rm.get("main_route") if rm else null
	var fwd := (car.global_basis.z if backward else -car.global_basis.z)
	global_position = car.global_position + car.global_basis.y * 0.5 + fwd * 2.2
	if _route:
		_len = _route.curve.get_baked_length()
		_d = _route.curve.get_closest_offset(_route.to_local(global_position))
		var f := _frame(_d)
		_lat = (global_position - f[0]).dot(f[2])
	speed = maxf(speed, car.speed + 28.0)
	_vel = fwd * speed
	_build()
	Weapons.play_at(car.get_parent(), car.global_position, "drone_launch", -2.0)
	if target:
		target.top_warning_until = Time.get_ticks_msec() + int(life * 1000.0)


## The car one place ahead of `car` in the race (or one behind).
static func pick_target(car: RCCar, behind: bool) -> RCCar:
	if Weapons.forced_target != null and is_instance_valid(Weapons.forced_target) and Weapons.forced_target != car:
		return Weapons.forced_target   # (online: the car the other computer picked)
	var rm := car.get_tree().get_first_node_in_group("race_manager")
	if rm == null or not rm.has_method("place_of"):
		# (No race: the nearest car in front, or behind.)
		var best: RCCar = null
		var bd := INF
		var fwd := -car.global_basis.z * (-1.0 if behind else 1.0)
		for c in Weapons.cars(car.get_tree()):
			var o := c as RCCar
			if o == car:
				continue
			var rel := o.global_position - car.global_position
			if rel.dot(fwd) > 2.0 and rel.length() < bd:
				bd = rel.length()
				best = o
		return best
	var mine: int = rm.place_of(car)
	var want := mine + (1 if behind else -1)
	for c in Weapons.cars(car.get_tree()):
		var o := c as RCCar
		if o != car and rm.place_of(o) == want:
			return o
	return null


func _frame(d: float) -> Array:
	var c := _route.curve
	var a := _route.to_global(c.sample_baked(fposmod(d, _len)))
	var b := _route.to_global(c.sample_baked(fposmod(d + 1.5, _len)))
	var fwd := (b - a).normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	return [a, fwd, right]


func _physics_process(delta: float) -> void:
	if owner_car == null:
		return
	_age += delta
	if _model:
		_model.rotate_y(delta * 32.0)
		_model.rotation.x = sin(_age * 7.0) * 0.12
	if _age > life or not is_instance_valid(owner_car):
		_fizzle()
		return
	var have_target := target != null and is_instance_valid(target) and target.is_inside_tree()
	if have_target:
		target.top_warning_until = Time.get_ticks_msec() + 300
		if target.global_position.distance_to(global_position) < home_in:
			_homing = true
	if _homing and have_target:
		# Straight for them, turning hard.
		var tp := target.global_position + target.global_basis.y * 0.5
		var want := (tp - global_position).normalized() * maxf(speed, target.velocity.length() + 22.0)
		_vel = _vel.lerp(want, 1.0 - exp(-10.0 * delta))
		global_position += _vel * delta
		_hug_ground()
		if OrbitItems.block(get_tree(), global_position, 1.0, owner_car):
			_burst(Color(1.0, 0.3, 0.25))   # (Nov 18: stopped by a guarding ring)
			if is_instance_valid(target):
				target.top_warning_until = 0
			queue_free()
			return
		if target.springing and global_position.distance_to(tp) < hit_radius * 3.0:
			# (Nov 18) Jumped over with a Springy: it misses and spins away.
			_burst(Color(1.0, 0.3, 0.25))
			target.top_warning_until = 0
			queue_free()
			return
		if global_position.distance_to(tp) < hit_radius:
			_hit(target)
		return
	if _route == null:
		global_position += _vel * delta
		_hug_ground()
		return
	# Along the track, gaining on the target, drifting toward its side of the road.
	var dir := -1.0 if _back else 1.0
	var spd := speed
	if have_target:
		spd = maxf(speed, target.velocity.length() + 26.0)
		var td := _route.curve.get_closest_offset(_route.to_local(target.global_position))
		var tf := _frame(td)
		var tl: float = (target.global_position - tf[0]).dot(tf[2])
		_lat = lerpf(_lat, tl, 1.0 - exp(-1.5 * delta))
	else:
		_lat = lerpf(_lat, 0.0, 1.0 - exp(-1.0 * delta))
	_d += dir * spd * delta
	var f := _frame(_d)
	var p: Vector3 = f[0] + (f[2] as Vector3) * _lat + Vector3.UP * 0.55
	_vel = (p - global_position) / maxf(delta, 0.001)
	global_position = p


## Follow the floor under it (when not riding the road's own line).
func _hug_ground() -> void:
	var space := get_world_3d().direct_space_state
	var ex: Array[RID] = []
	for c in Weapons.cars(get_tree()):
		ex.append((c as CollisionObject3D).get_rid())
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 2.0, global_position + Vector3.DOWN * 3.0)
	q.exclude = ex
	var hit := space.intersect_ray(q)
	if not hit.is_empty():
		global_position.y = lerpf(global_position.y, (hit.position as Vector3).y + 0.55, 0.5)


func _hit(c: RCCar) -> void:
	var landed := c.take_hit(spin_seconds, true, false, owner_car if is_instance_valid(owner_car) else null)
	Weapons.play_at(get_parent(), global_position, "drone_hit", 0.0)
	if landed and is_instance_valid(owner_car):
		owner_car.scored_hit.emit()
	c.top_warning_until = 0
	_burst(Color(1.0, 0.3, 0.25))
	queue_free()


func _fizzle() -> void:
	if target and is_instance_valid(target):
		target.top_warning_until = 0
	_burst(Color(0.6, 0.6, 0.6))
	queue_free()


func _burst(color: Color) -> void:
	var p := Weapons.puffs(color, 18, 0.5, 0.2)
	p.one_shot = true
	p.explosiveness = 0.9
	p.spread = 180.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 6.0
	get_parent().add_child(p)
	p.global_position = global_position
	p.emitting = true
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)


func _build() -> void:
	_model = build_model()
	add_child(_model)
	_whirr = AudioStreamPlayer3D.new()
	_whirr.stream = load("res://assets/sfx/drill_loop.wav")
	_whirr.bus = "SFX"
	_whirr.volume_db = -8.0
	_whirr.pitch_scale = 1.6
	_whirr.unit_size = 16.0
	add_child(_whirr)
	_whirr.play()


## The top itself (also the small ones circling a car: OrbitItems).
static func build_model(with_light := true) -> Node3D:
	var _model := Node3D.new()
	var red := Weapons.lit(Color(0.85, 0.08, 0.1), 0.35, 0.6)
	var black := Weapons.lit(Color(0.06, 0.05, 0.06), 0.3)
	var gold := Weapons.lit(Color(1.0, 0.75, 0.25), 0.25, 1.2)
	# A classic top: a cone to its point, a wide rim, a domed top and a knob.
	var cone := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.55
	cm.bottom_radius = 0.02
	cm.height = 0.55
	cm.radial_segments = 16
	cone.mesh = cm
	cone.material_override = red
	cone.position.y = -0.1
	_model.add_child(cone)
	var rim := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 0.62
	rm.bottom_radius = 0.62
	rm.height = 0.12
	rm.radial_segments = 16
	rim.mesh = rm
	rim.material_override = gold
	rim.position.y = 0.22
	_model.add_child(rim)
	var dome := MeshInstance3D.new()
	var dm := SphereMesh.new()
	dm.radius = 0.55
	dm.height = 0.5
	dm.is_hemisphere = true
	dm.radial_segments = 16
	dm.rings = 6
	dome.mesh = dm
	dome.material_override = black
	dome.position.y = 0.27
	_model.add_child(dome)
	for k in 4:
		var stripe := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.1, 0.3, 0.9)
		stripe.mesh = sm
		stripe.material_override = red
		stripe.position.y = 0.35
		stripe.rotation.y = k * PI * 0.25
		_model.add_child(stripe)
	var knob := MeshInstance3D.new()
	var km := CylinderMesh.new()
	km.top_radius = 0.08
	km.bottom_radius = 0.1
	km.height = 0.3
	knob.mesh = km
	knob.material_override = gold
	knob.position.y = 0.65
	_model.add_child(knob)
	var eye := OmniLight3D.new()
	eye.light_color = Color(1.0, 0.25, 0.2)
	eye.light_energy = 1.2
	eye.omni_range = 4.0
	eye.position.y = 0.6
	if with_light:
		_model.add_child(eye)
	else:
		eye.free()
	_model.scale = Vector3.ONE * 1.25
	return _model
