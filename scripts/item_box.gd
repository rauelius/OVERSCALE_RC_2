class_name ItemBox
extends Area3D
## A floating, spinning "?" box. Drive through it to get an item (if you
## don't already have one). Every car can take from it (so the pack in front
## of you doesn't empty the row); the same car can take from it again after
## `reuse_time`. It pops and grows back when taken.
## The RaceManager places rows of these across the main road in races.

@export var reuse_time := 8.0

var _cube: MeshInstance3D
var _mark: Label3D
var _mat: StandardMaterial3D
var _grow := 1.0    # 0 = just popped, 1 = full size
var _taken := {}    # car -> seconds until it can take from this box again
var _t := 0.0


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
	_mark = Label3D.new()
	_mark.text = "?"
	_mark.font_size = 160
	_mark.pixel_size = 0.006
	_mark.outline_size = 24
	_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_mark.modulate = Color(1, 0.95, 0.5)
	_mark.no_depth_test = false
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
	_mat.albedo_color = Color.from_hsv(fmod(_t * 0.15, 1.0), 0.6, 1.0, 0.55)
	_mat.emission = Color.from_hsv(fmod(_t * 0.15, 1.0), 0.7, 1.0)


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
		return   # (Nov 18: two slots; with both full a box replaces the 2nd)
	if car.has_meta("finale_boss"):
		return   # (Nov 10: Ernesto's Doctrine is a real car: no items)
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
