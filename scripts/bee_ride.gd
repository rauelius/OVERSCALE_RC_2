class_name BeeRide
extends Node3D
## (Nov 18, Rauel's Phase 5 batch 3) BEES KNEES: you become a giant bee
## (Amelia's bee: only the model; the effects are racing's own), about 2x a
## car, and fly yourself down the track at car height for 6 s, about as fast
## as a Battery Surge. Autopilot along the route; the stick moves you a
## little side to side to aim at racers. Racers you hit spin out (3 combs; a
## shield stops it, popped). Nothing can touch you meanwhile. Then the car
## pops back where the bee is, keeping its speed.
## (Nov 18, Rauel) It glows a soft, gently pulsing gold (a gold sheen over the
## model and a light on the road), leaves ~12 m of gold and honey sparkle
## dust from its wings, leans into the stick, follows the road's slope, and
## bursts gold when it starts, ends and hits someone.

const TIME := 6.0
const SIDE := 4.0          # how far the stick moves you off the route line
const HIT := 3.2
## (Nov 29, Rauel Q7) It ends this far before a portal.
const PORTAL_STOP := 3.0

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
var _glow: ShaderMaterial
var _light: OmniLight3D
var _wings: Array[CPUParticles3D] = []
var _lean := 0.0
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
	if not car.net_puppet:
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
			_lift = -box.position.y + 0.35
	else:
		var s := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = car.model_length * 0.8
		s.mesh = sm
		s.material_override = Weapons.lit(Color(1.0, 0.8, 0.1))
		_bee.add_child(s)
		_lift = sm.radius + 0.25
	# The gold glow (a sheen over the model) and a light.
	_glow = ShaderMaterial.new()
	_glow.shader = preload("res://shaders/sus_glow.gdshader")
	_glow.set_shader_parameter("color", Color(1.0, 0.78, 0.2))
	_glow.set_shader_parameter("strength", 0.5)
	for mi in _bee.find_children("*", "MeshInstance3D", true, false):
		(mi as MeshInstance3D).material_overlay = _glow
	_light = OmniLight3D.new()
	_light.light_color = Color(1.0, 0.75, 0.25)
	_light.light_energy = 1.6
	_light.omni_range = car.model_length * 3.0
	_bee.add_child(_light)
	# Sparkle dust from the wings (upper back, left and right).
	for side in [-1.0, 1.0]:
		var sp := _sparkles()
		_bee.add_child(sp)
		sp.position = Vector3(side * car.model_length * 0.45, _lift * 0.55, car.model_length * 0.1)
		sp.emitting = true
		_wings.append(sp)
	_buzz = AudioStreamPlayer3D.new()
	_buzz.stream = _buzz_stream()
	_buzz.bus = &"SFX"
	_buzz.unit_size = 30.0
	_buzz.volume_db = 5.0
	add_child(_buzz)
	_buzz.play()
	_gold_pop(car.global_position + Vector3.UP, 1.0)
	if not car.net_puppet:
		_place(0.0)


func _at(o: float) -> Vector3:
	return _route.to_global(_route.curve.sample_baked(fposmod(o, _len)))


## (Nov 19) How fast it's flying (online: sent as the car's velocity, so the
## other computers move it smoothly between messages).
func velocity_now() -> Vector3:
	return _tangent() * _speed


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
	_lean = lerpf(_lean, steer, 1.0 - exp(-6.0 * delta))
	# The gentle pulse.
	var pulse := 0.5 + 0.5 * sin(_t * 5.0)
	_glow.set_shader_parameter("strength", 0.35 + 0.3 * pulse)
	_light.light_energy = 1.2 + 0.9 * pulse
	if car.net_puppet:
		# (Nov 19) Online, a car another computer drives: that computer flies
		# it (its messages move the car); the bee just rides along on it.
		var t := -car.global_basis.z
		t.y = 0.0
		if t.length() > 0.01:
			global_basis = Basis.looking_at(t.normalized(), Vector3.UP)
		global_position = car.global_position + Vector3.UP * (_lift - 0.1)
		_bee.position.y = 0.15 + sin(_t * 9.0) * 0.15
		_bee.rotation.z = sin(_t * 5.0) * 0.05
	else:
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
			_gold_pop(o.global_position + Vector3.UP * 0.8, 0.8)
	# (Nov 29, Rauel Q5-Q8) A portal just ahead: the bee ends about 3 m before
	# it and the car drives through as itself (the rest of the time is lost).
	var fwd := velocity_now() if not car.net_puppet else -car.global_basis.z
	if _t >= TIME or Portal.ahead(get_tree(), car.global_position, fwd, PORTAL_STOP + _speed * delta):
		_end()


func _place(delta: float) -> void:
	var t := _tangent()
	var side_dir := t.cross(Vector3.UP).normalized()
	var p := _at(_off) + side_dir * _side
	p = _ground(p)
	# Follow the road's slope: the ground a little ahead and behind.
	var reach := car.model_length * 0.9
	var nose := _ground(p + t * reach + Vector3.UP * 2.0)
	var tail := _ground(p - t * reach + Vector3.UP * 2.0)
	var along := nose - tail
	if along.length() < 0.5 or absf(along.normalized().y) > 0.7:
		along = t
	along = along.normalized()
	car.global_transform = Transform3D(Basis.looking_at(t, Vector3.UP), p + Vector3.UP * 0.1)
	car.velocity = t * _speed
	car.speed = _speed
	global_position = p + Vector3.UP * _lift
	global_basis = Basis.looking_at(along, Vector3.UP)
	# Bob, and lean into the stick a little.
	_bee.position.y = 0.15 + sin(_t * 9.0) * 0.15   # (bobbing, never below the road)
	_bee.rotation.z = sin(_t * 5.0) * 0.05 + _lean * 0.3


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
		if not car.net_puppet:
			car.collision_mask = _mask
		(car.get_node("Body") as Node3D).visible = true
		if not car.net_puppet:
			var t := _tangent()
			car.velocity = t * _speed
			car.speed = _speed
		_gold_pop(car.global_position + Vector3.UP, 1.0)
	queue_free()


## Gold and honey sparkle dust (the trail from the wings: about 12 m at the
## bee's speed).
func _sparkles() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 70
	p.lifetime = 12.0 / maxf(_speed, 20.0)
	p.local_coords = false
	p.spread = 30.0
	p.direction = Vector3(0, 0.3, 1)
	p.initial_velocity_min = 1.0
	p.initial_velocity_max = 3.0
	p.gravity = Vector3(0, -1.5, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.22
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	var t := VFX.tex("star_flash")
	if t:
		m.albedo_texture = t
	q.material = m
	p.mesh = q
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.9, 0.45, 1.0))
	ramp.add_point(0.5, Color(1.0, 0.62, 0.12, 0.9))   # honey orange
	ramp.set_color(ramp.get_point_count() - 1, Color(1.0, 0.55, 0.1, 0.0))
	p.color_ramp = ramp
	return p


## A burst of gold sparkles (start, end, a hit).
func _gold_pop(at: Vector3, size: float) -> void:
	var p := Weapons.puffs(Color(1.0, 0.82, 0.25, 1.0), 40, 0.6, 0.3 * size)
	p.one_shot = true
	p.explosiveness = 0.95
	p.spread = 180.0
	p.initial_velocity_min = 3.0 * size
	p.initial_velocity_max = 7.0 * size
	var world := get_parent() if is_inside_tree() else car.get_parent()
	world.add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.8, 0.3)
	l.light_energy = 4.0 * size
	l.omni_range = 6.0 * size
	world.add_child(l)
	l.global_position = at
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.4)
	tw.tween_callback(l.queue_free)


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
