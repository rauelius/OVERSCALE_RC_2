extends Area3D
## A one-time find in the Daffodil Festival tour level (Level 7), for you
## only (the AI drives past), like TourItem but this level's own: a golden
## Best in Show ribbon (three of them), the Pollen Apocalypse and the
## Kernel Panic (level-only weapons: the level's script keeps and fires
## them), three Power Missiles. It spins and glows; drive through it.
## `picked` goes out; the level's script (daffodil_tour.gd) does the rest.
## Hidden ones (`hidden_until_shown`) appear when the script calls reveal().

signal picked(item: Area3D, car: RCCar)

@export_enum("ribbon", "pollen", "kernel", "missiles") var kind := "ribbon"
@export var number := 1
@export var hidden_until_shown := false

var taken := false
var _model: Node3D
var _t := 0.0

const COLORS := {"ribbon": Color(1.0, 0.8, 0.2), "pollen": Color(1.0, 0.92, 0.25), "kernel": Color(1.0, 0.97, 0.8), "missiles": Color(1.0, 0.45, 0.15)}


func _ready() -> void:
	add_to_group("daffodil_items")
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 1.6
	cs.shape = sh
	cs.position.y = 0.8
	add_child(cs)
	_model = Node3D.new()
	_model.position.y = 1.1
	add_child(_model)
	var col: Color = COLORS[kind]
	match kind:
		"ribbon":
			# A rosette and two tails.
			var ros := _part(_cyl(0.5, 0.08), col, Vector3.ZERO, 1.2)
			ros.rotation.x = PI * 0.5
			var mid := _part(_cyl(0.22, 0.1), Color(0.2, 0.35, 0.85), Vector3(0, 0, 0.03), 0.6)
			mid.rotation.x = PI * 0.5
			for s: float in [-1.0, 1.0]:
				var tail := _part(_box(Vector3(0.2, 0.7, 0.04)), col, Vector3(s * 0.15, -0.6, 0), 1.0)
				tail.rotation.z = s * 0.25
		"pollen":
			for k in 7:
				var a := TAU * k / 7.0
				_part(_sphere(0.35), col, Vector3(cos(a) * 0.4, sin(a) * 0.4, 0), 1.4)
			_part(_sphere(0.4), Color(0.95, 0.6, 0.1), Vector3.ZERO, 1.2)
		"kernel":
			for k in 5:
				_part(_sphere(0.32 + 0.05 * (k % 2)), col, Vector3(randf_range(-0.35, 0.35), randf_range(-0.3, 0.3), randf_range(-0.3, 0.3)), 0.6)
			_part(_sphere(0.2), Color(1.0, 0.75, 0.2), Vector3(0, -0.35, 0), 0.8)
		"missiles":
			for s: float in [-0.4, 0.0, 0.4]:
				_part(_box(Vector3(0.22, 0.22, 1.2)), Color(0.85, 0.85, 0.88), Vector3(s, 0, 0), 0.2)
				_part(_box(Vector3(0.24, 0.24, 0.25)), col, Vector3(s, 0, -0.6), 1.4)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.2
	tm.outer_radius = 1.35
	ring.mesh = tm
	ring.material_override = Weapons.lit(col, 0.4, 1.4)
	ring.position.y = 0.08
	add_child(ring)
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = 1.4
	l.omni_range = 6.0
	l.position.y = 1.4
	add_child(l)
	body_entered.connect(_on_body)
	if hidden_until_shown:
		_set_shown(false)


func _cyl(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 16
	return c


func _box(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b


func _sphere(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = 10
	s.rings = 5
	return s


func _part(mesh: Mesh, color: Color, pos: Vector3, glow: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Weapons.lit(color, 0.4, glow)
	mi.position = pos
	_model.add_child(mi)
	return mi


func reveal() -> void:
	_set_shown(true)
	for b in get_overlapping_bodies():
		_on_body(b)


func _set_shown(on: bool) -> void:
	visible = on
	monitoring = on


func _process(delta: float) -> void:
	_t += delta
	_model.rotation.y = _t * 1.6
	_model.position.y = 1.1 + sin(_t * 2.2) * 0.15


func _on_body(b: Node) -> void:
	if taken or not visible or not (b is RCCar) or not (b as Node).is_in_group("human_cars"):
		return
	var rig: Node = (b as RCCar).battle
	if rig == null or bool(rig.get("wrecked")):
		return
	taken = true
	if kind == "missiles":
		rig.call("give_ammo", "missile", 3)
		rig.set("selected", BattleRig.WEAPONS.find("missile"))
	Weapons.play_at(get_parent(), global_position, "item_pickup", 2.0)
	picked.emit(self, b as RCCar)
	var tw := create_tween()
	tw.tween_property(_model, "scale", Vector3.ONE * 1.8, 0.15)
	tw.tween_property(_model, "scale", Vector3.ONE * 0.01, 0.2)
	tw.tween_callback(queue_free)
