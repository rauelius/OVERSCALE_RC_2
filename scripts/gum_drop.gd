class_name GumDrop
extends Node3D
## Gum Drops (the item that replaced the Magnet, Oct 8): three sugared gum
## drops, red, green and yellow, pop out behind the car and trail it.
##   Trailing, they're a defense: a dart or a balloon that reaches one is
##   stopped by it (that drop is gone), and a car that runs into one gets
##   stuck in the gum.
##   Use the item again to drop one right behind you, or hold up (aim_ahead)
##   to throw one ahead (it lands on the road a little in front: a trap for
##   whoever's ahead, and for you if you drive into it). While they trail you
##   the chase camera pulls back so you can see all three.
##   Get spun out (or dump the item) and the trailing ones fall where they are.
## A car that hits a gum drop is stuck for RCCar.gum_time: crawling, no boost,
## gum on its wheels (RCCar.get_gummed).
## Made by Weapons.use(); `deploy` puts the three behind a car.

enum { TRAIL, FLY, SET }

const COLORS := [Color(0.95, 0.12, 0.2), Color(0.22, 0.85, 0.28), Color(1.0, 0.8, 0.12)]
const COUNT := 3
## How big a drop is (the model is made 1.1 wide, then scaled by this).
const SIZE := 0.55

@export var hit_radius := 1.15
@export var life := 25.0
@export var throw_speed := 30.0
@export var throw_up := 8.0
@export var gravity := 30.0

var state := TRAIL
var owner_car: RCCar
var slot := 0
var color := Color.RED
var _vel := Vector3.ZERO
var _up := Vector3.UP
var _age := 0.0
var _spare := 0.0       # the owner can't hit it for this long
var _model: Node3D
var _t := 0.0

static var _mats := {}


## Three gum drops (or `count`: the single Gumdrop, Nov 18) pop out behind
## `car` and trail it.
static func deploy(car: RCCar, count := COUNT) -> void:
	clear_trail(car)
	var world := car.get_parent()
	for i in count:
		var d := GumDrop.new()
		d.owner_car = car
		d.slot = i
		d.color = COLORS[i]
		world.add_child(d)
		d.global_position = car.global_position + car.global_basis.y * 0.4 + car.global_basis.z * (car.model_length * 0.6)
		d._pop_in(i)
		car.gum_drops.append(d)
	Weapons.play_at(world, car.global_position, "egg_pop", 0.0)


## The trailing drops fall onto the road where they are (knocked loose).
static func release_trail(car: RCCar) -> void:
	for d in car.gum_drops:
		if is_instance_valid(d):
			(d as GumDrop)._settle(1.0)
	car.gum_drops.clear()


## The trailing drops vanish (a reset).
static func clear_trail(car: RCCar) -> void:
	for d in car.gum_drops:
		if is_instance_valid(d):
			(d as Node).queue_free()
	car.gum_drops.clear()


## Use the last trailing drop: thrown ahead, or dropped behind.
static func use_one(car: RCCar, backward: bool) -> void:
	while not car.gum_drops.is_empty() and not is_instance_valid(car.gum_drops.back()):
		car.gum_drops.pop_back()
	if car.gum_drops.is_empty():
		return
	var d: GumDrop = car.gum_drops.pop_back()
	if backward:
		d.global_position = car.global_position + car.global_basis.y * 0.5 + car.global_basis.z * (car.model_length * 0.5 + 1.0)
		d._settle(1.2)
	else:
		d._throw()


## A dart or a balloon at `pos`: stopped by a gum drop there (trailing or on
## the road, but not the shooter's own trailing ones)? The drop is used up.
static func block(tree: SceneTree, pos: Vector3, radius: float, shooter: RCCar) -> bool:
	for n in tree.get_nodes_in_group("gum_drops"):
		var d := n as GumDrop
		if d.state == FLY or (d.state == TRAIL and d.owner_car == shooter):
			continue
		if d.global_position.distance_to(pos) < radius + 0.5:
			d._burst()
			return true
	return false


## Sugar-coated candy: a soft, sparkly, slightly see-through material.
static func sugar_material(c: Color) -> StandardMaterial3D:
	var key := c.to_html()
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.75
	m.rim_enabled = true
	m.rim = 0.6
	m.rim_tint = 0.2
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 0.25
	m.subsurf_scatter_enabled = true
	m.subsurf_scatter_strength = 0.4
	_mats[key] = m
	return m


func _ready() -> void:
	add_to_group("gum_drops")
	_build()


func _build() -> void:
	_model = Node3D.new()
	add_child(_model)
	var inner := Node3D.new()
	inner.scale = Vector3.ONE * SIZE
	_model.add_child(inner)
	# A gum drop: a squat dome on a flat base, sugar crystals on top.
	var body := MeshInstance3D.new()
	var dome := CylinderMesh.new()
	dome.top_radius = 0.32
	dome.bottom_radius = 0.55
	dome.height = 0.55
	dome.radial_segments = 14
	dome.rings = 2
	body.mesh = dome
	body.position.y = 0.275
	body.material_override = sugar_material(color)
	inner.add_child(body)
	var cap := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.33
	s.height = 0.4
	s.radial_segments = 14
	s.rings = 6
	s.is_hemisphere = true
	cap.mesh = s
	cap.position.y = 0.55
	cap.material_override = body.material_override
	inner.add_child(cap)
	var sugar := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3.ONE * 0.06
	sugar.mesh = bx
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(1, 1, 1)
	sm.emission_enabled = true
	sm.emission = Color(1, 1, 1)
	sm.emission_energy_multiplier = 0.6
	sugar.material_override = sm
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = bx
	mm.instance_count = 14
	var r := RandomNumberGenerator.new()
	r.seed = slot * 31 + 7
	for i in mm.instance_count:
		var a := r.randf() * TAU
		var h := r.randf()
		var rad := lerpf(0.52, 0.3, h) + 0.02
		var p := Vector3(cos(a) * rad, 0.1 + h * 0.5, sin(a) * rad)
		if i > 9:
			p = Vector3(cos(a) * 0.15, 0.68 + r.randf() * 0.04, sin(a) * 0.15)
		mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(r.randf(), r.randf(), r.randf()) * TAU), p))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = sm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inner.add_child(mmi)
	sugar.free()


func _pop_in(i: int) -> void:
	_model.scale = Vector3.ONE * 0.05
	var tw := create_tween()
	tw.tween_interval(0.08 * i)
	tw.tween_property(_model, "scale", Vector3.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _throw() -> void:
	state = FLY
	_age = 0.0
	var car := owner_car
	var up := car.global_basis.y
	var fwd := -car.global_basis.z
	_vel = fwd * throw_speed + up * throw_up + car.velocity * 0.85
	global_position = car.global_position + up * 1.2 + fwd * 1.5
	_spare = 0.6
	Weapons.play_at(get_parent(), global_position, "balloon_throw", -2.0)


## Onto the road under it (raycast down); the owner is spared for a moment.
func _settle(spare: float) -> void:
	var from := global_position + Vector3.UP * 1.5
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 8.0)
	q.exclude = _car_rids()
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		_land(hit.position, hit.normal)
	else:
		state = FLY   # nothing under it: let it fall
		_vel = Vector3.ZERO
	_spare = spare


func _land(pos: Vector3, normal: Vector3) -> void:
	state = SET
	_age = 0.0
	_up = normal.normalized()
	var side := _up.cross(Vector3.FORWARD)
	if side.length() < 0.1:
		side = _up.cross(Vector3.RIGHT)
	side = side.normalized()
	global_transform = Transform3D(Basis(side, _up, side.cross(_up)).orthonormalized().rotated(_up, randf() * TAU), pos)
	_model.scale = Vector3(1.25, 0.7, 1.25)
	create_tween().tween_property(_model, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _car_rids() -> Array[RID]:
	var out: Array[RID] = []
	for c in Weapons.cars(get_tree()):
		out.append((c as CollisionObject3D).get_rid())
	return out


func _physics_process(delta: float) -> void:
	_age += delta
	_t += delta
	_spare = maxf(_spare - delta, 0.0)
	match state:
		TRAIL:
			_trail(delta)
		FLY:
			_fly(delta)
		SET:
			if _age > life:
				queue_free()
				return
			if _age > life - 1.0:
				_model.scale = Vector3.ONE * maxf(life - _age, 0.05)
	if state != FLY:
		_touch()


## Follow in a chain behind the owner, each drop behind the one before.
func _trail(delta: float) -> void:
	var car := owner_car
	if not is_instance_valid(car) or not car.is_inside_tree():
		queue_free()
		return
	var up := car.global_basis.y
	var lead := car.global_position + car.global_basis.z * (car.model_length * 0.5)
	var spacing := 0.58
	var idx := car.gum_drops.find(self)
	if idx > 0 and is_instance_valid(car.gum_drops[idx - 1]):
		lead = (car.gum_drops[idx - 1] as Node3D).global_position
		lead -= up * (lead - car.global_position).dot(up)
	var me := global_position - up * (global_position - car.global_position).dot(up)
	var away := me - lead
	var back := car.global_basis.z
	if away.length() < 0.01 or away.length() > 12.0 or away.normalized().dot(back) < 0.2:
		away = back   # (keep the chain behind the car, never alongside or in front)
	var want := lead + away.normalized() * spacing + up * (0.15 + 0.06 * sin(_t * 7.0 + slot))
	if global_position.distance_to(want) > 15.0:
		global_position = want   # (a portal or a reset: catch up at once)
	global_position = global_position.lerp(want, 1.0 - exp(-14.0 * delta))
	var f := (lead - me)
	if f.length() > 0.05:
		look_at(global_position + f, up)


func _fly(delta: float) -> void:
	if _age > 6.0:
		queue_free()
		return
	_vel += Vector3.DOWN * gravity * delta
	var step := _vel * delta
	var q := PhysicsRayQueryParameters3D.create(global_position, global_position + step)
	q.exclude = _car_rids()
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	for c in Weapons.cars(get_tree()):
		var car := c as RCCar
		if car == owner_car and _spare > 0.0:
			continue
		if (car.global_position + car.global_basis.y * 0.5).distance_to(global_position + step * 0.5) < hit_radius + 0.4:
			_stick(car)
			return
	if not hit.is_empty():
		var n: Vector3 = hit.normal
		if n.dot(Vector3.UP) > 0.5:
			_land(hit.position, n)
		else:
			_vel = _vel.bounce(n) * 0.3   # off a wall
		return
	global_position += step
	_model.rotate_y(delta * 5.0)


## A car touching it gets stuck in the gum.
func _touch() -> void:
	var me := global_position
	for c in Weapons.cars(get_tree()):
		var car := c as RCCar
		if car == owner_car and (state == TRAIL or _spare > 0.0):
			continue
		var rel := car.global_position - me
		var up := car.global_basis.y
		if absf(rel.dot(up)) < 1.5 and (rel - up * rel.dot(up)).length() < hit_radius:
			_stick(car)
			return


func _stick(car: RCCar) -> void:
	if car.get_gummed(color) and is_instance_valid(owner_car) and car != owner_car:
		owner_car.scored_hit.emit()
	_burst()


func _burst() -> void:
	if is_instance_valid(owner_car):
		owner_car.gum_drops.erase(self)
		if state == TRAIL and owner_car.gum_drops.is_empty() and (owner_car.item == "gum" or owner_car.item == "gum1"):
			owner_car.set_item("")
	var puff := Weapons.puffs(color.lightened(0.3), 14, 0.5, 0.18)
	get_parent().add_child(puff)
	puff.global_position = global_position + Vector3.UP * 0.3
	puff.one_shot = true
	puff.explosiveness = 0.9
	puff.spread = 180.0
	puff.initial_velocity_min = 1.5
	puff.initial_velocity_max = 4.0
	puff.gravity = Vector3(0, -4.0, 0)
	puff.emitting = true
	get_tree().create_timer(1.2).timeout.connect(puff.queue_free)
	Weapons.play_at(get_parent(), global_position, "egg_pop", -3.0)
	queue_free()
