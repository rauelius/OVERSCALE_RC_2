class_name HammerWave
extends Node3D
## (Nov 18, Rauel's Phase 5 batch 3) HAMMER OF TYRONE: Tyrone's hammer (only
## the model, a bit smaller than in Battlesville) appears over your car and
## slams the road just in front; a ground shock (cracks and a wall of dust)
## rolls ahead the whole width of the road, about 80 m in 2 s (along the
## track's route, so it follows the bends; straight ahead if there's none). Racers in
## front that it reaches are tossed up, then spin out (3 honeycombs). A
## shield stops it (popped). Your own car keeps driving.

const REACH := 80.0
const TIME := 2.0
const HALF_WIDTH := 12.0     # "the whole road"
const SWING := 0.35          # the hammer coming down

var owner_car: RCCar
var _t := 0.0
var _hammer: Node3D
var _origin := Vector3.ZERO
var _dir := Vector3.FORWARD
var _right := Vector3.RIGHT
var _done := {}
var _dust: CPUParticles3D
var _slammed := false
var _cracks_at := 0.0
var _route: Path3D
var _len := 0.0
var _o0 := 0.0


func launch(car: RCCar) -> void:
	owner_car = car
	_build()
	_follow()
	Weapons.play_at(car.get_parent(), car.global_position, "hammer_wind", -2.0)


func _build() -> void:
	_hammer = Node3D.new()
	add_child(_hammer)
	var toy := SpecialModels.make("hammer", 7.0)
	if toy:
		_hammer.add_child(toy)
	else:
		var head := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(2.0, 2.0, 3.6)
		head.mesh = b
		head.material_override = Weapons.lit(Color(0.55, 0.35, 0.2))
		_hammer.add_child(head)


## Before the slam the hammer rides over the car.
func _follow() -> void:
	var b := owner_car.global_basis
	global_position = owner_car.global_position
	global_basis = Basis(b.x, Vector3.UP, b.x.cross(Vector3.UP)).orthonormalized()


func _physics_process(delta: float) -> void:
	_t += delta
	if not _slammed:
		if not is_instance_valid(owner_car):
			queue_free()
			return
		_follow()
		# Raised high behind, then swung down onto the road ahead.
		var k := clampf(_t / SWING, 0.0, 1.0)
		var ang := lerpf(-1.9, 0.0, k * k)
		_hammer.position = Vector3(0, 4.5, -3.0)
		_hammer.rotation = Vector3(ang, PI * 0.5, 0)
		if k >= 1.0:
			_slam()
		return
	var run := _t - SWING
	var front := minf(run / TIME, 1.0) * REACH
	# The hammer lifts away and fades out of the way.
	_hammer.scale = Vector3.ONE * maxf(1.0 - run * 2.5, 0.01)
	# The shock: dust wall at the front, cracks behind it.
	var at := _point(front)
	_dust.global_position = _ground(at) + Vector3.UP * 0.4
	_dust.global_basis = Basis.looking_at(_tangent(front), Vector3.UP)
	if front - _cracks_at > 5.0:
		_cracks_at = front
		_crack(_ground(at), _tangent(front))
	for c in Weapons.cars(get_tree()):
		var o := c as RCCar
		if o == owner_car or _done.has(o):
			continue
		var along := _along(o.global_position)
		if along < 0.0 or along > front:
			continue
		var near := _point(along)
		var off := o.global_position - near
		if Vector2(off.x, off.z).length() > HALF_WIDTH or absf(off.y) > 6.0:
			continue
		_done[o] = true
		if o.take_hit(-1.0, true):
			o.toss_up(9.0)
			if is_instance_valid(owner_car):
				owner_car.scored_hit.emit()
	if run >= TIME:
		_dust.emitting = false
		if run >= TIME + 1.2:
			queue_free()


func _slam() -> void:
	_slammed = true
	var b := owner_car.global_basis
	_dir = Vector3(-b.z.x, 0.0, -b.z.z).normalized()
	_right = Vector3(b.x.x, 0.0, b.x.z).normalized()
	_origin = owner_car.global_position + _dir * 3.0
	var rm := get_tree().get_first_node_in_group("race_manager")
	_route = rm.get("main_route") if rm else null
	if _route and _route.curve and _route.curve.point_count > 1:
		_len = _route.curve.get_baked_length()
		_o0 = _route.curve.get_closest_offset(_route.to_local(_origin))
		# Which way along the route is "ahead"?
		var t := _route.to_global(_route.curve.sample_baked(fposmod(_o0 + 2.0, _len))) - _route.to_global(_route.curve.sample_baked(_o0))
		if t.dot(_dir) < 0.0:
			_len = -_len   # (the route runs backward here: walk it the other way)
	else:
		_route = null
	# Detach: the shock rolls on by itself.
	var hammer_at := _hammer.global_transform
	top_level = true
	_hammer.global_transform = hammer_at
	var world := get_parent()
	_dust = Weapons.puffs(Color(0.72, 0.62, 0.48, 0.85), 90, 0.9, 1.3)
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(HALF_WIDTH, 0.3, 0.6)
	_dust.direction = Vector3.UP
	_dust.spread = 25.0
	_dust.initial_velocity_min = 4.0
	_dust.initial_velocity_max = 9.0
	_dust.gravity = Vector3(0, -4.0, 0)
	_dust.local_coords = false
	world.add_child(_dust)
	_dust.global_basis = Basis.looking_at(_dir, Vector3.UP)
	_dust.global_position = _ground(_origin)
	_dust.emitting = true
	tree_exiting.connect(func():
		if is_instance_valid(_dust):
			_dust.emitting = false
			_dust.get_tree().create_timer(1.2).timeout.connect(_dust.queue_free))
	Weapons.play_at(world, _origin, "hand_slam", 6.0)
	Weapons.play_at(world, _origin, "rumble", 2.0)
	VFX.ring(world, _ground(_origin), "heavy", 9.0, 0.6)
	for cam in get_tree().get_nodes_in_group("chase_camera"):
		if (cam as Node3D).global_position.distance_to(_origin) < 30.0 and cam.has_method("shake"):
			cam.call("shake", 0.35)


## Where the shock is, `d` metres on from where it started.
func _point(d: float) -> Vector3:
	if _route == null:
		return _origin + _dir * d
	return _route.to_global(_route.curve.sample_baked(_wrap(_o0 + d * signf(_len))))


func _tangent(d: float) -> Vector3:
	var a := _point(d)
	var b := _point(d + 1.0)
	var t := Vector3(b.x - a.x, 0.0, b.z - a.z)
	return t.normalized() if t.length() > 0.01 else _dir


## How far on from the start a racer at `p` is (negative: behind).
func _along(p: Vector3) -> float:
	if _route == null:
		return (p - _origin).dot(_dir)
	var o := _route.curve.get_closest_offset(_route.to_local(p))
	var L := absf(_len)
	var d := (o - _o0) * signf(_len)
	return fposmod(d + L * 0.5, L) - L * 0.5   # (a loop: the near way round)


func _wrap(o: float) -> float:
	var L := absf(_len)
	return fposmod(o, L) if L > 0.0 else o


## A row of dark cracks across the road at `p`, fading after a while.
func _crack(p: Vector3, dir: Vector3) -> void:
	var world := get_parent()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.12, 0.09, 0.07, 0.85)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var root := Node3D.new()
	world.add_child(root)
	root.global_position = p + Vector3.UP * 0.06
	for i in 6:
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(randf_range(2.5, 5.0), 0.04, randf_range(0.18, 0.35))
		mi.mesh = bm
		mi.material_override = m
		root.add_child(mi)
		var side := dir.cross(Vector3.UP).normalized()
		mi.global_position = p + Vector3.UP * 0.06 + side * randf_range(-HALF_WIDTH * 0.9, HALF_WIDTH * 0.9) + dir * randf_range(-2.0, 2.0)
		mi.global_basis = Basis.looking_at(dir.rotated(Vector3.UP, randf_range(-0.6, 0.6)), Vector3.UP)
	var tw := root.create_tween()
	tw.tween_interval(2.5)
	tw.tween_property(m, "albedo_color:a", 0.0, 1.0)
	tw.tween_callback(root.queue_free)


func _ground(p: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 6.0, p + Vector3.DOWN * 12.0)
	var ex: Array[RID] = []
	for c in Weapons.cars(get_tree()):
		ex.append((c as CollisionObject3D).get_rid())
	q.exclude = ex
	var hit := space.intersect_ray(q)
	return hit.position if not hit.is_empty() else p
