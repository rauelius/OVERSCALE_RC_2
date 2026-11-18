class_name BeeRide
extends Node3D
## (Nov 18, Rauel's Phase 5 batch 3) BEES KNEES: you become a giant bee
## (Amelia's bee: only the model; the effects are racing's own), about 2x a
## car, and fly yourself down the track at car height for 6 s, about as fast
## as a Battery Surge. Autopilot along the route; the stick moves you a
## little side to side to aim at racers. Racers you hit spin out (3 combs; a
## shield stops it, popped). Nothing can touch you meanwhile. Then the car
## pops back where the bee is, keeping its speed.

const TIME := 6.0
const SIDE := 4.0          # how far the stick moves you off the route line
const HIT := 3.2

var car: RCCar
var _t := 0.0
var _route: Path3D
var _len := 0.0
var _off := 0.0
var _dirn := 1.0
var _side := 0.0
var _speed := 56.0
var _bee: Node3D
var _mask := 0
var _lift := 1.0           # how high the bee's middle sits so its bottom clears the road
var _buzz: AudioStreamPlayer3D
static var _buzz_wav: AudioStreamWAV


static func start(c: RCCar) -> bool:
	var rm := c.get_tree().get_first_node_in_group("race_manager")
	var route: Path3D = rm.get("main_route") if rm else null
	if route == null or route.curve == null or route.curve.point_count < 2:
		return false
	var b := BeeRide.new()
	b.car = c
	b._route = route
	c.get_parent().add_child(b)
	b._begin()
	return true


func _begin() -> void:
	car.bee = self
	_len = _route.curve.get_baked_length()
	_off = _route.curve.get_closest_offset(_route.to_local(car.global_position))
	var ahead := _at(_off + 2.0) - _at(_off)
	_dirn = 1.0 if ahead.dot(-car.global_basis.z) >= 0.0 else -1.0
	var here := _at(_off)
	var side_dir := _tangent().cross(Vector3.UP).normalized()
	_side = clampf((car.global_position - here).dot(side_dir), -SIDE, SIDE)
	_speed = maxf(car.surge_speed, car.speed)
	_mask = car.collision_mask
	car.collision_mask = 0
	(car.get_node("Body") as Node3D).visible = false
	_bee = Node3D.new()
	add_child(_bee)
	var toy := SpecialModels.make("bee", car.model_length * 2.0)
	if toy:
		_bee.add_child(toy)
		# (Nov 18, Rauel: it sank into the road.) Sit its bottom just above
		# the road: measure the model.
		var box := AABB()
		var first := true
		for mi in toy.find_children("*", "MeshInstance3D", true, false):
			var a: AABB = Weapons._rel(mi as Node3D, _bee) * (mi as MeshInstance3D).get_aabb()
			box = a if first else box.merge(a)
			first = false
		if not first:
			_lift = -box.position.y + 0.25
	else:
		var s := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = car.model_length * 0.8
		s.mesh = sm
		s.material_override = Weapons.lit(Color(1.0, 0.8, 0.1))
		_bee.add_child(s)
		_lift = sm.radius + 0.25
	_buzz = AudioStreamPlayer3D.new()
	_buzz.stream = _buzz_stream()
	_buzz.bus = &"SFX"
	_buzz.unit_size = 30.0
	_buzz.volume_db = -2.0
	add_child(_buzz)
	_buzz.play()
	var pop := Weapons.puffs(Color(1.0, 0.85, 0.2, 0.9), 30, 0.5, 0.35)
	pop.one_shot = true
	pop.explosiveness = 0.95
	pop.spread = 180.0
	car.get_parent().add_child(pop)
	pop.global_position = car.global_position + Vector3.UP
	pop.emitting = true
	pop.finished.connect(pop.queue_free)
	_place(0.0)


func _at(o: float) -> Vector3:
	return _route.to_global(_route.curve.sample_baked(fposmod(o, _len)))


func _tangent() -> Vector3:
	var t := (_at(_off + 1.5 * _dirn) - _at(_off))
	t.y = 0.0
	return t.normalized() if t.length() > 0.01 else -car.global_basis.z


func _physics_process(delta: float) -> void:
	if not is_instance_valid(car):
		queue_free()
		return
	_t += delta
	car.held_left = 0.1   # (the car waits; the bee moves it)
	var steer := 0.0
	if car.bot:
		steer = 0.0
	elif car.controls_enabled:
		steer = car._axis("steer_right", "steer_left")
	_side = clampf(_side - steer * 7.0 * delta, -SIDE, SIDE)
	_off += _speed * delta * _dirn
	_place(delta)
	# Hit racers.
	var me := car.global_position
	for c in Weapons.cars(get_tree()):
		var o := c as RCCar
		if o == car:
			continue
		if o.global_position.distance_to(me) < HIT and o.take_hit(-1.0, true):
			car.scored_hit.emit()
			Weapons.play_at(get_parent(), o.global_position, "wall_hit", 0.0)
	if _t >= TIME:
		_end()


func _place(delta: float) -> void:
	var t := _tangent()
	var side_dir := t.cross(Vector3.UP).normalized()
	var p := _at(_off) + side_dir * _side
	p = _ground(p)
	car.global_transform = Transform3D(Basis.looking_at(t, Vector3.UP), p + Vector3.UP * 0.1)
	car.velocity = t * _speed
	car.speed = _speed
	global_position = p + Vector3.UP * _lift
	global_basis = Basis.looking_at(t, Vector3.UP)
	# Bob and wobble a little.
	_bee.position.y = 0.15 + sin(_t * 9.0) * 0.15   # (bobbing, never below the road)
	_bee.rotation.z = sin(_t * 5.0) * 0.08 - _side * 0.0


func _ground(p: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 4.0, p + Vector3.DOWN * 10.0)
	var ex: Array[RID] = []
	for c in Weapons.cars(get_tree()):
		ex.append((c as CollisionObject3D).get_rid())
	q.exclude = ex
	var hit := space.intersect_ray(q)
	return hit.position if not hit.is_empty() else p


func _end() -> void:
	if is_instance_valid(car):
		car.bee = null
		car.held_left = 0.0
		car.collision_mask = _mask
		(car.get_node("Body") as Node3D).visible = true
		var t := _tangent()
		car.velocity = t * _speed
		car.speed = _speed
		var pop := Weapons.puffs(Color(1.0, 0.85, 0.2, 0.9), 30, 0.5, 0.35)
		pop.one_shot = true
		pop.explosiveness = 0.95
		pop.spread = 180.0
		car.get_parent().add_child(pop)
		pop.global_position = car.global_position + Vector3.UP
		pop.emitting = true
		pop.finished.connect(pop.queue_free)
	queue_free()


## A bee buzz made in code: a low sawtooth with a fast flutter, looping.
static func _buzz_stream() -> AudioStreamWAV:
	if _buzz_wav:
		return _buzz_wav
	var rate := 22050
	var n := rate   # one second, loops
	var data := PackedByteArray()
	data.resize(n * 2)
	var ph := 0.0
	for i in n:
		var t := float(i) / rate
		var f := 150.0 + sin(TAU * 6.0 * t) * 6.0   # 6 Hz vibrato (whole cycles a second)
		ph = fmod(ph + f / rate, 1.0)
		var saw := ph * 2.0 - 1.0
		var flutter := 0.75 + 0.25 * sin(TAU * 30.0 * t)
		data.encode_s16(i * 2, int(saw * flutter * 0.42 * 32767.0))
	_buzz_wav = AudioStreamWAV.new()
	_buzz_wav.format = AudioStreamWAV.FORMAT_16_BITS
	_buzz_wav.mix_rate = rate
	_buzz_wav.data = data
	_buzz_wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	_buzz_wav.loop_end = n
	return _buzz_wav
