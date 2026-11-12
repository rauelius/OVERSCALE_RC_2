extends Node3D
## One of the Finale race's creatures (Nov 12, Rauel): the fire realm's
## demons and dragons now; the sea's, the sky road's and heaven's later.
## Loads its model, sizes it to `height`, and moves it:
##   "circle": round a circle (`radius`, `speed` m/s), facing the way it
##             goes, with an optional bob and bank (walkers, fliers);
##   "still":  stays put, leaning forward `tilt` degrees (the bowing pair).
## It plays `anim` on a loop, if the model has one. Far from the camera it
## hides and stops, so a long road full of them costs little.

@export var model: PackedScene
@export var height := 8.0
@export var mode := "circle"
@export var anim := ""
@export var anim_speed := 1.0
@export var radius := 10.0
@export var speed := 3.0
@export var clockwise := false
@export var bob := 0.0
@export var bank := 0.0
@export var tilt := 0.0
@export var phase := 0.0
## The model's own facing: 0 if it faces +z (most do).
@export var face := 0.0
@export var awake_range := 650.0
## A warm light on it, so it shows in the dark (0: none).
@export var lit := 0.0

var _body: Node3D
var _anim: AnimationPlayer
var _center := Vector3.ZERO
var _t := 0.0
var _awake := true
var _check := 0.0


func _ready() -> void:
	_center = position
	if model == null:
		return
	var holder := Node3D.new()
	holder.name = "Body"
	add_child(holder)
	_body = holder
	var inst := model.instantiate() as Node3D
	holder.add_child(inst)
	# Size it: its height to `height`, its feet at our origin.
	var box := _aabb(inst, Transform3D.IDENTITY)
	if box.size.y > 0.0001:
		var s := height / box.size.y
		inst.scale = Vector3.ONE * s
		inst.position = -Vector3(box.get_center().x, box.position.y, box.get_center().z) * s
	inst.rotation.y = deg_to_rad(face)
	holder.rotation.x = deg_to_rad(tilt)
	_anim = inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if _anim and anim != "":
		var name := anim
		if not _anim.has_animation(name):
			for a in _anim.get_animation_list():
				if a.ends_with(anim):
					name = a
		if _anim.has_animation(name):
			_anim.get_animation(name).loop_mode = Animation.LOOP_LINEAR
			_anim.play(name, -1.0, anim_speed)
			_anim.seek(fmod(phase * 3.7, maxf(_anim.current_animation_length, 0.01)), true)
	for m in inst.find_children("*", "GeometryInstance3D", true, false):
		(m as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_place(0.0)


## The model's box in its own space. A skinned mesh's own box isn't where
## it's drawn (the skeleton places it), so its points are put through the
## skeleton's rest pose. Worked out once per model.
static var _boxes := {}


func _aabb(n: Node, xf: Transform3D) -> AABB:
	if n == null:
		return AABB()
	if xf == Transform3D.IDENTITY and model and _boxes.has(model.resource_path):
		return _boxes[model.resource_path]
	var box := _box(n, xf)
	if xf == Transform3D.IDENTITY and model:
		_boxes[model.resource_path] = box
	return box


func _box(n: Node, xf: Transform3D) -> AABB:
	var t := xf * (n as Node3D).transform if n is Node3D else xf
	var out := AABB()
	var first := true
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		var mi := n as MeshInstance3D
		var sk := mi.get_node_or_null(mi.skeleton) as Skeleton3D if mi.skin else null
		if sk:
			out = _skinned(mi, sk, xf * _rel(n.get_parent(), sk))
		else:
			out = t * mi.get_aabb()
		first = out.size == Vector3.ZERO
	for c in n.get_children():
		var b := _box(c, t)
		if b.size == Vector3.ZERO:
			continue
		out = b if first else out.merge(b)
		first = false
	return out


## `to`'s transform relative to `from` (`to` at or below it).
func _rel(from: Node, to: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	var n := to
	while n != null and n != from:
		if n is Node3D:
			t = (n as Node3D).transform * t
		n = n.get_parent()
	return t if n == from else Transform3D.IDENTITY


## Where a skinned mesh's points are drawn in the rest pose (each point
## follows the bone that holds it most; every few points is plenty).
func _skinned(mi: MeshInstance3D, sk: Skeleton3D, sk_xf: Transform3D) -> AABB:
	var out := AABB()
	var first := true
	var skin := mi.skin
	var binds: Array[Transform3D] = []
	for i in skin.get_bind_count():
		var b := skin.get_bind_bone(i)
		if b < 0:
			b = sk.find_bone(skin.get_bind_name(i))
		binds.append(sk_xf * sk.get_bone_global_rest(maxi(b, 0)) * skin.get_bind_pose(i))
	for s in mi.mesh.get_surface_count():
		var a := mi.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var bones = a[Mesh.ARRAY_BONES]
		var w = a[Mesh.ARRAY_WEIGHTS]
		if bones == null or w == null or v.is_empty():
			continue
		var per: int = (bones as PackedInt32Array).size() / v.size()
		for i in range(0, v.size(), 3):
			var best := 0
			for k in per:
				if w[i * per + k] > w[i * per + best]:
					best = k
			var bi: int = bones[i * per + best]
			if bi < 0 or bi >= binds.size():
				continue
			var p := binds[bi] * v[i]
			if first:
				out = AABB(p, Vector3.ZERO)
				first = false
			else:
				out = out.expand(p)
	return out


func _process(delta: float) -> void:
	_check -= delta
	if _check <= 0.0:
		_check = 0.5 + randf() * 0.2
		var cam := get_viewport().get_camera_3d()
		var awake := cam != null and cam.global_position.distance_to(global_position) < awake_range
		if awake != _awake:
			_awake = awake
			visible = awake
			if _anim:
				_anim.active = awake
	if not _awake:
		return
	_t += delta
	_place(_t)


func _place(t: float) -> void:
	if mode != "circle" or radius <= 0.0:
		return
	var dir := -1.0 if clockwise else 1.0
	var a := phase + dir * t * speed / radius
	var p := _center + Vector3(cos(a), 0.0, sin(a)) * radius
	if bob != 0.0:
		p.y += bob * sin(t * 1.3 + phase * 2.0)
	position = p
	var tangent := Vector3(-sin(a), 0.0, cos(a)) * dir
	rotation = Vector3(0.0, atan2(tangent.x, tangent.z), deg_to_rad(-bank) * dir)
