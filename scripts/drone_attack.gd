class_name DroneAttack
extends Node3D
## Drone Attack: a little quadcopter launched off your car that flies to
## whoever is in first place (second place, if that's you), hovers over them
## and shines a red beam down that lifts their car off the road and holds it
## there (Oct 8; it used to dive in for a spin-out). How long depends on
## your boost meter when you launch:
##   full bar        3 s
##   50 - 99 %       2 s
##   under 50 %      0.6 s
## Shaking left and right and jumping gets them out sooner (RCCar.beam_hold).
## A shield: the beam just makes it vanish, and the drone flies off. It flies
## over everything, so it always arrives; it gives up after `max_time` seconds.

@export var cruise_speed := 72.0
@export var height := 6.0
@export var max_time := 18.0

var owner_car: RCCar
var target: RCCar
var spin_seconds := 2.0
var _t := 0.0
var _vel := Vector3.ZERO
var _diving := false
var _state := "chase"    # chase, beam, leave
var _leave_t := 0.0
var _beam: MeshInstance3D
var _rotors: Array[Node3D] = []
var _leds: Array[MeshInstance3D] = []
var _hum: AudioStreamPlayer3D


func launch(car: RCCar) -> void:
	owner_car = car
	add_to_group("drone_attacks")
	spin_seconds = spin_for(car.boost)
	target = pick_target(car)
	global_position = car.global_position + car.global_basis.y * 1.4
	_vel = -car.global_basis.z * maxf(car.speed, 20.0) + Vector3.UP * 8.0
	_build()
	if target:
		target.drone_warning_until = Time.get_ticks_msec() + int(max_time * 1000.0)


## Spin-out length from the launcher's boost meter (0..100).
static func spin_for(meter: float) -> float:
	if meter >= 99.5:
		return 3.0
	if meter >= 50.0:
		return 2.0
	return 0.6


## Whoever is leading the race, other than the launcher (then 2nd place).
static func pick_target(car: RCCar) -> RCCar:
	if Weapons.forced_target != null and is_instance_valid(Weapons.forced_target) and Weapons.forced_target != car:
		return Weapons.forced_target   # (online: the car the other computer picked)
	var rm := car.get_tree().get_first_node_in_group("race_manager")
	var best: RCCar = null
	var best_place := 999
	for c in Weapons.cars(car.get_tree()):
		var other := c as RCCar
		if other == null or other == car:
			continue
		var place: int = rm.place_of(other) if rm and rm.has_method("place_of") else 1
		if place < best_place:
			best_place = place
			best = other
	return best


func _physics_process(delta: float) -> void:
	if owner_car == null:
		return   # not launched (e.g. the icon renderer)
	_t += delta
	for i in _rotors.size():
		_rotors[i].rotate_y((60.0 if i % 2 == 0 else -60.0) * delta)
	var blink := fmod(_t, 0.4) < 0.2
	for i in _leds.size():
		_leds[i].visible = blink == (i % 2 == 0)
	if _state == "leave":
		_leave_t += delta
		_vel = _vel.lerp(Vector3.UP * 14.0 + _vel * Vector3(1, 0, 1), 1.0 - exp(-2.0 * delta))
		global_position += _vel * delta
		if _beam:
			_beam.visible = false
		if _leave_t > 2.5:
			queue_free()
		return
	if target == null or not is_instance_valid(target) or (_t > max_time and _state == "chase"):
		_fizzle()
		return
	if _state == "beam":
		# Hover over the car we're holding, beam on.
		var over := target.global_position + Vector3.UP * 3.6
		global_position = global_position.lerp(over, 1.0 - exp(-6.0 * delta))
		_vel = Vector3.ZERO
		rotation.x = lerpf(rotation.x, 0.0, 0.2)
		_place_beam(target.global_position)
		if not target.in_beam():
			_let_go()
		return
	target.drone_warning_until = Time.get_ticks_msec() + 500
	# Fly over to a spot above the target (a little ahead of it), at
	# cruising height, then drop to beam height.
	var tp := target.global_position + target.velocity * 0.25 + target.global_basis.y * 0.5
	var to := tp - global_position
	var flat := Vector3(to.x, 0.0, to.z)
	var aim := tp + Vector3.UP * (height if flat.length() > 14.0 else 3.6)
	if flat.length() > 14.0:
		var want := (aim - global_position).normalized() * (cruise_speed + target.velocity.length() * 0.8)
		_vel = _vel.lerp(want, 1.0 - exp(-4.0 * delta))
		global_position += _vel * delta
	else:
		# Close in: straight onto the spot over the car.
		var was := global_position
		global_position = global_position.move_toward(aim, (cruise_speed * 0.6 + target.velocity.length()) * delta)
		_vel = (global_position - was) / maxf(delta, 0.001)
	if _vel.length() > 0.5:
		var look := global_position + Vector3(_vel.x, 0.0, _vel.z)
		if look.distance_to(global_position) > 0.1:
			look_at(look, Vector3.UP)
		rotation.x = clampf(-_vel.y * 0.01, -0.5, 0.5) - 0.25    # nose down, like a real one
	if global_position.distance_to(aim) < 1.5:
		_hit()


## Over the target: beam down. A shield just vanishes and we fly off;
## otherwise the car is lifted and held.
func _hit() -> void:
	var world := get_parent()
	target.drone_warning_until = 0
	Weapons.play_at(world, global_position, "zap", 0.0)
	_place_beam(target.global_position)
	if target.shield_left > 0.0:
		target.call("_drop_shield")
		Weapons.play_at(world, target.global_position, "shield_pop", 0.0)
		_burst(Color(0.45, 1.0, 0.85))
		_let_go()
		return
	if target.in_cannon_flight() or target.is_sus() or target.is_surging() or target.in_beam():
		_let_go()
		return
	target.beam_hold(spin_seconds, target.global_position + Vector3.UP * 1.3, "drone")
	target.lose_combs(3, true)   # (Nov 17: an item hit knocks 3 honeycombs loose)
	_state = "beam"
	if owner_car and is_instance_valid(owner_car):
		owner_car.item_used.emit("drone_hit")
		owner_car.scored_hit.emit()
	Weapons.play_at(world, global_position, "drone_hit", -2.0)


## (Nov 18) Knocked away by a well-timed Seismic Slam: sparks, flies off.
func knock_away() -> void:
	if _state != "chase":
		return
	if target and is_instance_valid(target):
		target.drone_warning_until = 0
	_burst(Color(1.0, 0.7, 0.3))
	Weapons.play_at(get_parent(), global_position, "drone_hit", -4.0)
	_let_go()


func _let_go() -> void:
	_state = "leave"
	_leave_t = 0.0
	_vel = Vector3(randf_range(-6, 6), 10.0, randf_range(-6, 6))


## The red laser, from the drone down to the car.
func _place_beam(to: Vector3) -> void:
	if _beam == null:
		_beam = MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.12
		cm.bottom_radius = 0.6
		cm.height = 1.0
		cm.radial_segments = 12
		_beam.mesh = cm
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 0.1, 0.08, 0.35)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_beam.material_override = m
		_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_beam.top_level = true
		add_child(_beam)
	var a := global_position
	var len := maxf(a.distance_to(to), 0.1)
	_beam.global_transform = Transform3D(Basis(Vector3.RIGHT, Vector3.UP * len, Vector3.BACK), (a + to) * 0.5)
	_beam.visible = true


func _fizzle() -> void:
	if target and is_instance_valid(target):
		target.drone_warning_until = 0
	_burst(Color(1.0, 0.7, 0.3))
	queue_free()


func _burst(color: Color) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = 40
	p.lifetime = 0.5
	p.explosiveness = 1.0
	p.spread = 180.0
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 10.0
	p.gravity = Vector3(0, -12, 0)
	var q := QuadMesh.new()
	q.size = Vector2(0.12, 0.12)
	var m := Weapons.lit(color, 0.0, 4.0)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	p.mesh = q
	get_parent().add_child(p)
	p.global_position = global_position
	p.finished.connect(p.queue_free)


func _build() -> void:
	var body_mat := Weapons.flat_material(Color(0.12, 0.12, 0.14))
	var arm_mat := Weapons.flat_material(Color(0.2, 0.2, 0.22))
	var accent := Weapons.flat_material(Color(1.0, 0.35, 0.1))
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.36, 0.14, 0.48)
	body.mesh = bm
	body.material_override = body_mat
	add_child(body)
	var stripe := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.38, 0.04, 0.2)
	stripe.mesh = sm
	stripe.material_override = accent
	stripe.position = Vector3(0, 0.06, -0.08)
	add_child(stripe)
	var eye := MeshInstance3D.new()
	var em := SphereMesh.new()
	em.radius = 0.06
	em.height = 0.12
	eye.mesh = em
	eye.material_override = Weapons.lit(Color(1.0, 0.15, 0.1), 0.0, 3.0)
	eye.position = Vector3(0, -0.02, -0.25)
	add_child(eye)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var arm := MeshInstance3D.new()
			var am := BoxMesh.new()
			am.size = Vector3(0.05, 0.04, 0.5)
			arm.mesh = am
			arm.material_override = arm_mat
			arm.position = Vector3(sx * 0.2, 0.0, sz * 0.2)
			arm.rotation.y = sx * sz * deg_to_rad(45.0)
			add_child(arm)
			var hub := Node3D.new()
			hub.position = Vector3(sx * 0.36, 0.06, sz * 0.36)
			add_child(hub)
			var disc := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.17
			cm.bottom_radius = 0.17
			cm.height = 0.01
			disc.mesh = cm
			disc.material_override = Weapons.flat_material(Color(0.8, 0.85, 0.9), 0.35)
			hub.add_child(disc)
			var blade := MeshInstance3D.new()
			var bl := BoxMesh.new()
			bl.size = Vector3(0.34, 0.012, 0.04)
			blade.mesh = bl
			blade.material_override = arm_mat
			hub.add_child(blade)
			_rotors.append(hub)
			var led := MeshInstance3D.new()
			var lm := SphereMesh.new()
			lm.radius = 0.03
			lm.height = 0.06
			led.mesh = lm
			led.material_override = Weapons.lit(Color(0.2, 0.5, 1.0) if sz < 0 else Color(1.0, 0.2, 0.2), 0.0, 4.0)
			led.position = Vector3(sx * 0.36, -0.03, sz * 0.36)
			add_child(led)
			_leds.append(led)
	scale = Vector3.ONE * 1.6
	_hum = AudioStreamPlayer3D.new()
	_hum.stream = load("res://assets/sfx/drone_loop.wav")
	_hum.bus = "SFX"
	_hum.volume_db = -6.0
	_hum.unit_size = 18.0
	_hum.doppler_tracking = AudioStreamPlayer3D.DOPPLER_TRACKING_PHYSICS_STEP
	add_child(_hum)
	_hum.play()
