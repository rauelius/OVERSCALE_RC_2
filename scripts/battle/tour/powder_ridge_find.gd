extends Area3D
## Connecticut Tour, Level 6 (Flurry Ridge): the level's own one-time finds
## for you (the AI drives past them), the ones TourItem doesn't have:
##   "absolute_zero"  the secret weapon: every enemy frozen for 12 s
##   "snowball"       the secret weapon: the Snowball Effect
##   "power"          the rare Power Missile cache
##   "tires" / "battery" / "chassis"   Frostbite's three missing parts
## It spins and glows; drive through it to take it. `picked` goes out and
## the level's script (powder_ridge_tour.gd) does the rest. Hidden ones
## (`hidden_until_shown`) appear when the script calls reveal().

signal picked(item: Node, car: RCCar)

@export var kind := "absolute_zero"
@export var hidden_until_shown := false

var taken := false
var _model: Node3D
var _t := 0.0

const COLORS := {"absolute_zero": Color(0.45, 0.85, 1.0), "snowball": Color(0.95, 0.97, 1.0), "power": Color(1.0, 0.25, 0.15),
	"tires": Color(0.4, 1.0, 0.6), "battery": Color(1.0, 0.6, 0.15), "chassis": Color(0.7, 0.8, 1.0)}
const NAMES := {"absolute_zero": "ABSOLUTE ZERO", "snowball": "SNOWBALL EFFECT", "power": "POWER MISSILE CACHE",
	"tires": "SNOW TIRES", "battery": "THERMAL BATTERY", "chassis": "REINFORCED CHASSIS PLATE"}


func _ready() -> void:
	add_to_group("pr_finds")
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 1.7
	cs.shape = sh
	cs.position.y = 0.8
	add_child(cs)
	_model = Node3D.new()
	_model.position.y = 1.2
	add_child(_model)
	var col: Color = COLORS.get(kind, Color.WHITE)
	match kind:
		"absolute_zero":
			# A cold crystal in a ring of snowflake spokes.
			var c := _mesh(_cone(0.5, 0.8), col, Vector3(0, 0.4, 0), 2.0)
			c.rotation.x = 0.0
			var c2 := _mesh(_cone(0.5, 0.8), col, Vector3(0, -0.4, 0), 2.0)
			c2.rotation.x = PI
			for k in 6:
				var s := _mesh(_boxm(Vector3(0.08, 0.08, 1.5)), Color(0.85, 0.95, 1.0), Vector3.ZERO, 1.2)
				s.rotation.y = TAU * k / 6.0
		"snowball":
			var sm := SphereMesh.new()
			sm.radius = 0.75
			sm.height = 1.5
			_mesh(sm, col, Vector3.ZERO, 0.5)
			_mesh(_boxm(Vector3(1.7, 0.12, 0.12)), Color(0.4, 0.8, 1.0), Vector3.ZERO, 1.5)
		"power":
			_mesh(_boxm(Vector3(1.3, 0.7, 0.9)), Color(0.25, 0.27, 0.3), Vector3.ZERO, 0.0)
			for x: float in [-0.35, 0.0, 0.35]:
				var m := _mesh(_boxm(Vector3(0.22, 0.22, 1.1)), col, Vector3(x, 0.45, 0), 1.6)
				m.rotation.x = 0.0
		"tires":
			for x: float in [-0.35, 0.35]:
				var tm := TorusMesh.new()
				tm.inner_radius = 0.22
				tm.outer_radius = 0.5
				var t := _mesh(tm, Color(0.08, 0.08, 0.09), Vector3(x, 0, 0), 0.0)
				t.rotation.z = PI * 0.5
			_mesh(_boxm(Vector3(1.0, 0.1, 0.1)), col, Vector3.ZERO, 1.4)
		"battery":
			_mesh(_boxm(Vector3(0.8, 0.9, 0.5)), Color(0.15, 0.15, 0.17), Vector3.ZERO, 0.0)
			_mesh(_boxm(Vector3(0.82, 0.3, 0.52)), col, Vector3(0, 0.1, 0), 1.6)
			_mesh(_boxm(Vector3(0.14, 0.18, 0.14)), Color(0.8, 0.2, 0.15), Vector3(-0.2, 0.55, 0), 0.4)
		"chassis":
			_mesh(_boxm(Vector3(1.4, 0.12, 0.8)), Color(0.55, 0.58, 0.62), Vector3.ZERO, 0.3)
			for x: float in [-0.5, 0.5]:
				_mesh(_boxm(Vector3(0.1, 0.16, 0.82)), col, Vector3(x, 0.08, 0), 1.2)
	var ring := MeshInstance3D.new()
	var tr := TorusMesh.new()
	tr.inner_radius = 1.2
	tr.outer_radius = 1.35
	ring.mesh = tr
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


func _boxm(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b


func _cone(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.bottom_radius = r
	c.top_radius = 0.0
	c.height = h
	c.radial_segments = 6
	return c


func _mesh(m: Mesh, color: Color, pos: Vector3, glow: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = Weapons.lit(color, 0.4, glow)
	mi.position = pos
	_model.add_child(mi)
	return mi


func display_name() -> String:
	return str(NAMES.get(kind, kind.to_upper()))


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
	_model.position.y = 1.2 + sin(_t * 2.2) * 0.15


func _on_body(b: Node) -> void:
	if taken or not visible or not (b is RCCar) or not (b as Node).is_in_group("human_cars"):
		return
	var rig: Node = (b as RCCar).battle
	if rig == null or bool(rig.get("wrecked")):
		return
	taken = true
	Weapons.play_at(get_parent(), global_position, "item_pickup", 2.0)
	picked.emit(self, b as RCCar)
	var tw := create_tween()
	tw.tween_property(_model, "scale", Vector3.ONE * 1.8, 0.15)
	tw.tween_property(_model, "scale", Vector3.ONE * 0.01, 0.2)
	tw.tween_callback(queue_free)
