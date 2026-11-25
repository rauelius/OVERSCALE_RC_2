class_name OrbitItems
extends Node3D
## (Nov 18, Rauel's Phase 5, batch 1) Items that circle the car, close, about
## one turn a second:
##   dart3      TRIPLE FOAM DART: three foam darts. Each use fires one (forward,
##              or back with the stick held back) as a normal Foam Dart.
##   top3       TRIPLE TOP OF DOOM: three tops at 1/3 size. Each use sends one
##              off full size, hunting like the normal Top of Doom.
##   espresso3  ESPRESSO SHOT x3: three small mugs; each use is a full
##              Espresso Shot (Weapons.espresso_shot).
## Darts and tops guard you: an incoming dart, balloon or top that reaches the
## ring is stopped and uses one up (OrbitItems.block). They also hit a racer
## you bump into (that one is used up). The mugs don't block or hit.
## Get hit by anything else (a spin-out) and you lose them all; dumping the
## item drops them all. The item stays in the slot until the last one is used
## (the slot shows how many are left). Races only, offline only (for now).
## Made by RCCar when the item roll lands (deploy).

const KINDS := ["dart3", "top3", "espresso3"]
const COUNT := 3
const TURN := TAU          # radians a second: one turn a second
const BUMP := 1.15         # how close a racer has to come to a dart/top

var owner_car: RCCar
var kind := ""
var _models: Array[Node3D] = []
var _angle := 0.0


## Three of `kind` start circling `car`.
static func deploy(car: RCCar, kind_: String) -> void:
	if car.orbit and is_instance_valid(car.orbit):
		car.orbit.queue_free()
	var o := OrbitItems.new()
	o.owner_car = car
	o.kind = kind_
	car.get_parent().add_child(o)
	car.orbit = o
	o._build()
	o.global_position = car.global_position
	car.item_count_changed.emit(COUNT)
	Weapons.play_at(car.get_parent(), car.global_position, "egg_pop", -4.0)


## Stopped by a ring? Used by darts, balloons and tops: true if `pos` (with
## `radius`) reached another car's dart/top ring, which uses one up.
static func block(tree: SceneTree, pos: Vector3, radius: float, shooter: RCCar) -> bool:
	for n in tree.get_nodes_in_group("orbit_items"):
		var o := n as OrbitItems
		if o.owner_car == shooter or o.kind == "espresso3" or o._models.is_empty():
			continue
		if not is_instance_valid(o.owner_car):
			continue
		var c := o.owner_car.global_position + o.owner_car.global_basis.y * 0.5
		if pos.distance_to(c) < o._ring_radius() + radius + 0.5:
			o._spend(o._nearest(pos), true)
			return true
	return false


func _ring_radius() -> float:
	return owner_car.model_length * 0.5 + 0.35


func _build() -> void:
	add_to_group("orbit_items")
	for i in COUNT:
		var m := _make_model()
		add_child(m)
		_models.append(m)


func _make_model() -> Node3D:
	match kind:
		"dart3":
			var d := Node3D.new()
			var body := MeshInstance3D.new()
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.1
			cyl.bottom_radius = 0.1
			cyl.height = 0.7
			body.mesh = cyl
			body.material_override = Weapons.flat_material(Weapons.COLORS.dart, 1.0, 0.6)
			body.rotation_degrees.x = 90.0
			d.add_child(body)
			var tip := MeshInstance3D.new()
			var cup := SphereMesh.new()
			cup.radius = 0.13
			cup.height = 0.16
			tip.mesh = cup
			tip.material_override = Weapons.flat_material(Color(0.95, 0.15, 0.15))
			tip.position = Vector3(0, 0, -0.4)
			d.add_child(tip)
			return d
		"top3":
			# The Top of Doom's own model at 1/3 size (no light, no whirr).
			var model := TopOfDoom.build_model(false)
			var holder := Node3D.new()
			holder.add_child(model)
			model.scale = Vector3.ONE * 1.25 / 3.0
			return holder
		_:
			return Weapons.mug_model(0.45)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(owner_car) or owner_car.orbit != self:
		queue_free()
		return
	_angle = fmod(_angle + TURN * delta, TAU)
	var b := owner_car.global_basis
	var up := b.y
	var r := _ring_radius()
	var c := owner_car.global_position + up * 0.55
	global_position = owner_car.global_position
	for i in _models.size():
		var a := _angle + TAU * float(i) / float(COUNT)
		var off := (b.x * cos(a) + b.z * sin(a)) * r
		var m := _models[i]
		m.global_position = c + off
		var tangent := (b.x * -sin(a) + b.z * cos(a)).normalized()
		if kind == "dart3":
			m.look_at(m.global_position + tangent, up)
		elif kind == "top3":
			m.rotate_object_local(Vector3.UP, delta * 20.0)
		else:
			m.global_basis = b.rotated(up, -a)
	# Darts and tops hit a racer you bump into.
	if kind == "espresso3":
		return
	for car in Weapons.cars(get_tree()):
		var other := car as RCCar
		if other == owner_car:
			continue
		var oc := other.global_position + other.global_basis.y * 0.5
		for m in _models:
			if m.global_position.distance_to(oc) < BUMP + 0.5:
				if other.take_hit(-1.0, true, false, owner_car if is_instance_valid(owner_car) else null) and is_instance_valid(owner_car):
					owner_car.scored_hit.emit()
				_spend(m, true)
				return


func _nearest(pos: Vector3) -> Node3D:
	var best: Node3D = null
	var bd := INF
	for m in _models:
		var d := m.global_position.distance_to(pos)
		if d < bd:
			bd = d
			best = m
	return best


## The model nearest the front (or the back), to fire it from there.
func _end_one(back: bool) -> Node3D:
	var b := owner_car.global_basis
	var want := owner_car.global_position + (b.z if back else -b.z) * 3.0
	return _nearest(want)


## One is gone (used to block or hit, `burst`), or fired.
func _spend(m: Node3D, burst: bool) -> void:
	if m == null:
		return
	if burst:
		var p := Weapons.puffs(Weapons.COLORS.get(kind, Color.WHITE), 14, 0.4, 0.18)
		p.one_shot = true
		p.explosiveness = 0.9
		p.spread = 180.0
		get_parent().add_child(p)
		p.global_position = m.global_position
		p.emitting = true
		get_tree().create_timer(1.2).timeout.connect(p.queue_free)
		Weapons.play_at(get_parent(), m.global_position, "shield_pop", -4.0)
	_models.erase(m)
	m.queue_free()
	_after_spend()


func _after_spend() -> void:
	if not is_instance_valid(owner_car):
		return
	owner_car.item_count_changed.emit(_models.size())
	if _models.is_empty():
		owner_car.orbit = null
		if owner_car.item == kind:
			owner_car.set_item("")
		queue_free()


## Use one: fire a dart, send a top, or drink an espresso.
func use_one(back: bool) -> void:
	if _models.is_empty():
		return
	var m := _end_one(back)
	var world := owner_car.get_parent()
	var car := owner_car
	_models.erase(m)
	var from := m.global_position
	m.queue_free()
	match kind:
		"dart3":
			var dart := FoamDart.new()
			world.add_child(dart)
			dart.launch(car, back)
			Weapons.play_at(world, from, "dart_fire", -2.0)
		"top3":
			var top := TopOfDoom.new()
			world.add_child(top)
			top.launch(car, back)
		"espresso3":
			Weapons.espresso_shot(car)
	_after_spend()


## All gone at once (a spin-out, a dump, a reset).
func clear() -> void:
	for m in _models:
		if is_instance_valid(m):
			m.queue_free()
	_models.clear()
	if is_instance_valid(owner_car) and owner_car.orbit == self:
		owner_car.orbit = null
		owner_car.item_count_changed.emit(0)
	queue_free()
