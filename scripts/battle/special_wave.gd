class_name SpecialWave
extends Node3D
## A wave from a Battlesville special (Nov 5, Rauel's new moves): a ring
## that spreads out from where it starts ("ring": Winona, Grey) or a wall
## that runs straight ahead ("line": the Vice Dean). Every enemy it passes
## gets `on_hit` once. Drawn from plain shapes, no new art: a thin ring or a
## see-through band, and little music notes (a ball, a stem and a flag) on
## it when `notes` is on.

var owner_car: RCCar
var shape := "ring"
var reach := 20.0          # the ring's last radius, or how far the line runs (m)
var width := 8.0           # the line's width (m)
var time := 0.6            # seconds to reach `reach`
var color := Color(1, 1, 1, 0.6)
var notes := false
var glow := -1.0           # (how much it glows; -1: the shape's own)
var on_hit: Callable       # func(enemy: Node3D)

var _t := 0.0
var _origin := Vector3.ZERO
var _fwd := Vector3.FORWARD
var _right := Vector3.RIGHT
var _started := false
var _hit := {}
var _mesh: MeshInstance3D
var _mat: StandardMaterial3D
var _notes: Array[Node3D] = []


func _ready() -> void:
	_mat = Weapons.lit(color, 0.3, glow if glow >= 0.0 else (1.0 if shape == "line" else 3.0))
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mesh = MeshInstance3D.new()
	if shape == "line":
		var b := BoxMesh.new()
		b.size = Vector3(width, 1.4, 0.35)
		_mesh.mesh = b
		_mesh.position.y = 0.7
	else:
		var tm := TorusMesh.new()
		tm.inner_radius = 0.86
		tm.outer_radius = 1.0
		tm.rings = 48
		_mesh.mesh = tm
		_mesh.position.y = 0.5
	_mesh.material_override = _mat
	_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mesh)
	if notes:
		var n := 5 if shape == "line" else 10
		for i in n:
			var nt := note_mesh(color.lightened(0.3))
			add_child(nt)
			_notes.append(nt)


func _physics_process(delta: float) -> void:
	if not _started:
		_started = true
		_origin = global_position
		if owner_car and is_instance_valid(owner_car):
			_fwd = -owner_car.global_basis.z
		_fwd.y = 0.0
		_fwd = _fwd.normalized() if _fwd.length() > 0.1 else Vector3.FORWARD
		_right = _fwd.cross(Vector3.UP)
		global_basis = Basis.looking_at(_fwd, Vector3.UP)
	_t += delta
	var k := clampf(_t / time, 0.0, 1.0)
	var r := maxf(reach * k, 0.5)
	if shape == "line":
		global_position = _origin + _fwd * r
	else:
		_mesh.scale = Vector3(r, 4.0, r)
	for i in _notes.size():
		var nt := _notes[i]
		var bob := sin(_t * 9.0 + i) * 0.3
		if shape == "line":
			nt.position = Vector3((float(i) / maxf(_notes.size() - 1, 1) - 0.5) * width * 0.8, 2.2 + bob, 0.0)
		else:
			var a := TAU * float(i) / _notes.size() + _t * 0.6
			nt.position = Vector3(cos(a) * r, 1.4 + bob, sin(a) * r)
	_mat.albedo_color.a = color.a * (1.0 - smoothstep(0.75, 1.0, _t / (time + 0.3)))
	if _t <= time + 0.05:
		_check(r)
	if _t > time + 0.3:
		queue_free()


func _check(r: float) -> void:
	if owner_car == null or not is_instance_valid(owner_car) or not on_hit.is_valid():
		return
	for c in get_tree().get_nodes_in_group("battle_cars"):
		var o := c as Node3D
		if o == owner_car or _hit.has(o) or not BattleFX.is_alive(o) or not BattleFX.is_enemy(owner_car, o):
			continue
		var rel := o.global_position - _origin
		if absf(rel.y) > 6.0:
			continue
		var inside := false
		if shape == "line":
			var along := rel.dot(_fwd)
			inside = along > -1.0 and along <= r + 1.0 and absf(rel.dot(_right)) <= width * 0.5 + 0.8
		else:
			inside = Vector2(rel.x, rel.z).length() <= r + 0.8
		if inside:
			_hit[o] = true
			on_hit.call(o)


## A little music note from three plain shapes: a squashed ball, a stem and
## a flag (no new art; the game's fonts have no note sign).
static func note_mesh(c: Color) -> Node3D:
	var root := Node3D.new()
	var m := Weapons.lit(c, 0.4, 2.0)
	var head := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.28
	s.height = 0.4
	s.radial_segments = 12
	s.rings = 6
	head.mesh = s
	head.rotation.z = 0.4
	head.material_override = m
	root.add_child(head)
	var stem := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(0.07, 0.9, 0.07)
	stem.mesh = b
	stem.position = Vector3(0.24, 0.45, 0.0)
	stem.material_override = m
	root.add_child(stem)
	var flag := MeshInstance3D.new()
	var f := BoxMesh.new()
	f.size = Vector3(0.3, 0.09, 0.07)
	flag.mesh = f
	flag.position = Vector3(0.38, 0.82, 0.0)
	flag.rotation.z = -0.6
	flag.material_override = m
	root.add_child(flag)
	for mi in [head, stem, flag]:
		(mi as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root
