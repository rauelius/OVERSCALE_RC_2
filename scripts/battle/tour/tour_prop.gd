class_name TourProp
extends StaticBody3D
## A breakable thing in a Connecticut Tour level (shopping carts, box
## stacks, traffic cones, barriers, skylights, vending machines, junction
## boxes, HVAC units, signs, supports, shutters...). Hit by:
##   shots (battle_hit, from BattleShot), explosions (battle_blast, from
##   BattleFX.blast / a shot's splash), and cars running into it
##   (battle_ram, from the level's script).
## When its health runs out it breaks: debris flies (on its own physics
## layer: it rolls on the floor, the cars drive through it), it may drop a
## pickup or set off an effect, and `broken` goes out (the level's script
## hangs its secrets and events off that). Built by the tour level's
## builder (the meshes and the collision are its children).

signal broken(prop: TourProp, by: Node)
signal hit(prop: TourProp, by: Node, amount: float)

## What it is (the level's script tells them apart; also how it breaks).
@export var kind := "box"
@export var hp := 20.0
## Only explosions count (concrete barriers, the dock shutter): a shot's
## direct hit counts if it's a missile, the machine gun doesn't.
@export var explosive_only := false
## Explosive hits it takes to break (0 = health instead): the shutter's 3.
@export var hits_needed := 0
## Running into it: damage per m/s over 6 (0 = rams do nothing).
@export var ram_damage := 0.0
## When it breaks: "" none, "weapon" / "health" / "special" a one-time
## pickup, "random" one of those (sometimes).
@export var drop := ""
@export var drop_chance := 1.0
## "" / "sparks" (a live patch for a few seconds) / "steam" (a cloud; the
## body stays) / "cans" (soda cans everywhere) / "fly" (it goes flying,
## no debris: cones) / "keep" (the body stays, dented: the level animates it)
@export var effect := ""
## Pieces of debris and their colour.
@export var debris := 6
@export var debris_color := Color(0.6, 0.6, 0.6)
@export var debris_size := 0.5
## A rough radius (blasts reach things this much further).
@export var radius := 1.0

var dead := false
var _hits := 0
var _last_hit_ms := 0
var _full := 0.0

## The layer debris and thrown props live on: the world rolls them, cars
## don't hit them.
const DEBRIS_LAYER := 1 << 7


func _ready() -> void:
	add_to_group("battle_props")
	set_meta("radius", radius)
	_full = hp


func battle_hit(dmg: float, by: Node) -> void:
	if explosive_only and dmg < 8.0:
		return
	_take(dmg, by, dmg >= 8.0)


func battle_blast(amount: float, by: Node) -> void:
	_take(amount, by, true)


## A car running into it at `speed` m/s.
func battle_ram(car: Node3D, speed: float) -> void:
	if dead:
		return
	if effect == "fly":
		_fly(car, speed)
		return
	if ram_damage <= 0.0 or speed < 6.0:
		return
	_take((speed - 6.0) * ram_damage, car, false)


func _take(amount: float, by: Node, explosive: bool) -> void:
	if dead or amount <= 0.0:
		return
	if effect == "fly":
		_fly(by as Node3D, 14.0)
		return
	if hits_needed > 0:
		if not explosive:
			return
		# (A missile's direct hit and its splash are one hit: a quarter of a
		# second apart at least, in physics frames.)
		var now := Engine.get_physics_frames()
		if _hits > 0 and now - _last_hit_ms < 15:
			return
		_last_hit_ms = now
		_hits += 1
		hit.emit(self, by, amount)
		_shake()
		if _hits >= hits_needed:
			_break(by)
		return
	hp -= amount
	hit.emit(self, by, amount)
	if hp <= 0.0:
		_break(by)
	elif amount > 4.0:
		_shake()


func health_frac() -> float:
	if hits_needed > 0:
		return 1.0 - float(_hits) / float(hits_needed)
	return clampf(hp / maxf(_full, 0.01), 0.0, 1.0)


## Break it now (the level's script does this for scripted collapses).
func smash(by: Node = null) -> void:
	_break(by)


func _break(by: Node) -> void:
	if dead:
		return
	dead = true
	var world := get_tree().current_scene if get_tree().current_scene else get_parent()
	var at := global_position
	_debris(world, at)
	match effect:
		"sparks":
			var h := BattleHazard.new()
			h.kind = "damage"
			h.extent = Vector3(3.2, 1.2, 3.2)
			h.dps = 18.0
			h.fx = "sparks"
			world.add_child(h)
			h.global_position = at + Vector3.UP * 0.8
			# (Nov 1 crash fix: cleanups belong to the node itself, so they
			# die with it if the level ends first; SceneTree timers outlived it.)
			h.create_tween().tween_callback(h.queue_free).set_delay(6.0)
		"steam":
			var s := Weapons.puffs(Color(0.92, 0.94, 0.96, 0.8), 70, 5.0, 3.0)
			s.direction = Vector3.UP
			s.spread = 30.0
			s.initial_velocity_min = 3.0
			s.initial_velocity_max = 7.0
			s.gravity = Vector3(0.5, 0.6, 0)
			s.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			s.emission_box_extents = Vector3(radius, 0.5, radius)
			world.add_child(s)
			s.global_position = at + Vector3.UP * 2.0
			s.emitting = true
			var tw := s.create_tween()
			tw.tween_callback(func(): s.emitting = false).set_delay(10.0)
			tw.tween_callback(s.queue_free).set_delay(6.0)
		"cans":
			for k in 12:
				var can := _piece(Vector3(0.35, 0.6, 0.35), Color.from_hsv(randf(), 0.8, 0.9), at + Vector3(randf_range(-1, 1), 1.0 + randf(), randf_range(-1, 1)))
				world.add_child(can)
				can.global_position = at + Vector3(randf_range(-1, 1), 1.0 + randf(), randf_range(-1, 1))
				can.linear_velocity = Vector3(randf_range(-8, 8), randf_range(2, 6), randf_range(-8, 8))
	if drop != "" and randf() <= drop_chance:
		var k := drop
		if k == "random":
			k = ["weapon", "weapon", "health", "special"][randi() % 4]
		var p := BattlePickup.new()
		p.kind = k
		p.set_meta("once", true)
		world.add_child(p)
		p.global_position = at + Vector3.UP * 0.2
	BattleFX.boom(world, at + Vector3.UP * 0.6, clampf(radius * 1.4, 1.5, 5.0), Color(0.9, 0.75, 0.5))
	broken.emit(self, by)
	if effect == "steam" or effect == "keep":
		# The body stays (cover): dented.
		for mi in find_children("*", "MeshInstance3D", true, false):
			(mi as Node3D).scale.y *= 0.85
		return
	collision_layer = 0
	collision_mask = 0
	visible = false
	get_tree().create_timer(0.5, false).timeout.connect(queue_free)


func _debris(world: Node, at: Vector3) -> void:
	# (Nov 16) Half as many pieces on phones: each is a body of its own.
	var count := debris if not OS.has_feature("mobile") else (debris + 1) / 2
	for k in count:
		var s := debris_size * randf_range(0.6, 1.4)
		var p := _piece(Vector3(s, s * randf_range(0.3, 1.0), s * randf_range(0.6, 1.2)), debris_color.darkened(randf() * 0.3), at)
		world.add_child(p)
		p.global_position = at + Vector3(randf_range(-radius, radius), randf_range(0.3, 1.5), randf_range(-radius, radius))
		p.linear_velocity = Vector3(randf_range(-7, 7), randf_range(3, 9), randf_range(-7, 7))
		p.angular_velocity = Vector3(randf_range(-8, 8), randf_range(-8, 8), randf_range(-8, 8))


## A loose piece: rolls on the floor, cars go through it, gone in a while.
func _piece(size: Vector3, color: Color, _at: Vector3) -> RigidBody3D:
	var rb := RigidBody3D.new()
	rb.collision_layer = DEBRIS_LAYER
	rb.collision_mask = 1
	rb.mass = 0.4
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	rb.add_child(cs)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.8
	mi.material_override = m
	rb.add_child(mi)
	# Gone in a while (shrinks away). A Timer on the piece itself: it goes
	# with it if the level ends first.
	var tm := Timer.new()
	tm.wait_time = randf_range(4.0, 6.0)
	tm.one_shot = true
	tm.autostart = true
	tm.timeout.connect(func():
		var tw := rb.create_tween()
		tw.tween_property(mi, "scale", Vector3.ONE * 0.05, 0.6)
		tw.tween_callback(rb.queue_free))
	rb.add_child(tm)
	return rb


## A cone (or anything light): knocked flying, gone from the cars' way.
func _fly(by: Node3D, speed: float) -> void:
	if dead:
		return
	dead = true
	var world := get_tree().current_scene if get_tree().current_scene else get_parent()
	var rb := RigidBody3D.new()
	rb.collision_layer = DEBRIS_LAYER
	rb.collision_mask = 1
	rb.mass = 0.3
	world.add_child(rb)
	# (Bodies don't take scale: the pieces carry the arena's scale instead.)
	var s := global_basis.get_scale()
	rb.global_transform = Transform3D(global_basis.orthonormalized(), global_position)
	for c in get_children():
		if c is MeshInstance3D:
			var dup := c.duplicate() as MeshInstance3D
			dup.transform = Transform3D(Basis.from_scale(s) * (c as Node3D).transform.basis, (c as Node3D).transform.origin * s)
			rb.add_child(dup)
	var cs := CollisionShape3D.new()
	var sph := SphereShape3D.new()
	sph.radius = 0.35 * s.x
	cs.shape = sph
	cs.position.y = 0.4 * s.y
	rb.add_child(cs)
	var dir := Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized()
	if by and is_instance_valid(by):
		var v: Variant = by.get("velocity")
		var flat := Vector3.ZERO
		if v is Vector3:
			flat = Vector3((v as Vector3).x, 0, (v as Vector3).z)
		dir = flat.normalized() if flat.length() > 1.0 else (global_position - by.global_position).normalized()
	rb.linear_velocity = dir * clampf(speed * 0.9, 8.0, 26.0) + Vector3.UP * randf_range(5, 10)
	rb.angular_velocity = Vector3(randf_range(-12, 12), randf_range(-6, 6), randf_range(-12, 12))
	var tm := Timer.new()
	tm.wait_time = 5.0
	tm.one_shot = true
	tm.autostart = true
	tm.timeout.connect(rb.queue_free)
	rb.add_child(tm)
	broken.emit(self, by)
	collision_layer = 0
	visible = false
	queue_free()


func _shake() -> void:
	var tw := create_tween()
	var base := position
	tw.tween_property(self, "position", base + Vector3(0.08, 0, 0.05), 0.04)
	tw.tween_property(self, "position", base, 0.06)
