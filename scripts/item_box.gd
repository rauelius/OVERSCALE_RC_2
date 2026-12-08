class_name ItemBox
extends Area3D
## A floating, spinning item cube. Drive through it to get an item (if you
## don't already have one). Every car can take from it (so the pack in front
## of you doesn't empty the row); the same car can take from it again after
## `reuse_time`. It pops and grows back when taken.
## The RaceManager places rows of these across the main road in races.

@export var reuse_time := 8.0

var _cube: MeshInstance3D
var _mark: MeshInstance3D
var _mat: StandardMaterial3D
var _grow := 1.0    # 0 = just popped, 1 = full size
var _taken := {}    # car -> seconds until it can take from this box again
var _t := 0.0


## (Dec 7) How often a fodder car drives through a box and gets nothing.
const FODDER_SKIP := 0.5


func _ready() -> void:
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.5
	shape.shape = sphere
	add_child(shape)
	_cube = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3.ONE * 1.3
	_cube.mesh = box
	_mat = Weapons.flat_material(Color(1, 1, 1), 0.55, 0.8)
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_cube.material_override = _mat
	_cube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_cube)
	# (Nov 28, Rauel Q4/Q42) Our own mark: an orange lightning bolt, always
	# facing you, on an orange-glowing cube (no "?", no rainbow).
	_mark = MeshInstance3D.new()
	_mark.mesh = bolt_mesh()
	_mark.material_override = _bolt_material()
	_mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mark)
	body_entered.connect(_on_body_entered)
	_t = randf() * 10.0


func _process(delta: float) -> void:
	_t += delta
	for c in _taken.keys():
		_taken[c] -= delta
		if _taken[c] <= 0.0:
			_taken.erase(c)
	_grow = minf(_grow + delta * 1.8, 1.0)
	var k := ease(_grow, 0.4)
	_cube.scale = Vector3.ONE * k
	_mark.scale = Vector3.ONE * k
	_cube.rotation = Vector3(_t * 0.7, _t * 1.1, 0.0)
	_cube.position.y = sin(_t * 2.0) * 0.15
	var pulse := 0.5 + 0.5 * sin(_t * 3.0)
	_mat.albedo_color = Color(1.0, 0.5 + 0.08 * pulse, 0.1, 0.55)
	_mat.emission = Color(1.0, 0.42, 0.05) * (0.8 + 0.5 * pulse)


func _on_body_entered(body: Node) -> void:
	if not (body is RCCar):
		return
	var car := body as RCCar
	if car.net_puppet:
		# Online: another computer's car. The box pops here too, but the item
		# is rolled on that computer.
		if not _taken.has(car):
			_taken[car] = reuse_time
			_grow = 0.0
		return
	if _taken.has(car):
		return
	if car.has_meta("finale_boss"):
		return   # (Nov 10: Ernesto's Doctrine is a real car: no items)
	if not car.can_take_item():
		return   # (Nov 28, Rauel Q1: all three slots full - the box stays for others)
	if car.has_meta("fodder") and randf() < FODDER_SKIP:
		return   # (Dec 7, Rauel Q6: fodder gets items less often; the box stays)
	_taken[car] = reuse_time
	_grow = 0.0
	var rm := get_tree().get_first_node_in_group("race_manager")
	var place := 1
	var total := 1
	if rm and rm.has_method("place_of"):
		place = rm.place_of(car)
		total = rm.racers.size()
	car.give_item(Weapons.roll(place, total, car))
	if not car.bot:
		Weapons.play_at(get_parent(), global_position, "item_pickup", -2.0)


## The bolt: a flat zig-zag (with a dark rim behind it), about 1 m tall.
const BOLT := [Vector2(0.10, 0.62), Vector2(-0.30, -0.02), Vector2(-0.04, -0.02), Vector2(-0.16, -0.62), Vector2(0.30, 0.08), Vector2(0.04, 0.08), Vector2(0.20, 0.62)]
static var _bolt: ArrayMesh
static func bolt_mesh() -> ArrayMesh:
	if _bolt:
		return _bolt
	_bolt = ArrayMesh.new()
	for layer in [[1.16, Color(0.25, 0.08, 0.0), -0.01], [1.0, Color(1.0, 0.72, 0.15), 0.0]]:
		var pts := PackedVector2Array()
		var c := Vector2.ZERO
		for p: Vector2 in BOLT:
			c += p
		c /= BOLT.size()
		for p: Vector2 in BOLT:
			pts.append(c + (p - c) * float(layer[0]))
		var idx := Geometry2D.triangulate_polygon(pts)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_color(layer[1])
		for i in idx:
			st.add_vertex(Vector3(pts[i].x, pts[i].y, float(layer[2])))
		st.commit(_bolt)
	return _bolt


static func _bolt_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m
