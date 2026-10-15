extends Area3D
## Connecticut Tour, Groton Trailer Park: the level's own one-time finds,
## for you only (the AI drives past), like TourItem:
##   "motor" / "transmitter" / "tire": the three missing RC components
##     (Child Support), taken to the hobbyist's workbench
##   "inferno": Inferno-Tsunami, "water": Water Logged (level-only weapons:
##     held, then let go with d-pad up; the level's script does the rest)
##   "fireproof": the Fireproof Shield (fire can't hurt your car any more)
## It spins and glows; drive through it. `picked` goes out (the level's
## script, scripts/battle/tour/trailer_park_tour.gd, handles it). Hidden
## ones (`hidden_until_shown`) appear when the script calls reveal().

signal picked(item: Area3D, car: RCCar)

@export_enum("motor", "transmitter", "tire", "inferno", "water", "fireproof") var kind := "motor"
@export var hidden_until_shown := false

var taken := false
var _model: Node3D
var _t := 0.0

const COLORS := {"motor": Color(0.4, 1.0, 0.35), "transmitter": Color(0.4, 1.0, 0.35), "tire": Color(0.4, 1.0, 0.35),
	"inferno": Color(1.0, 0.35, 0.08), "water": Color(0.25, 0.6, 1.0), "fireproof": Color(1.0, 0.75, 0.2)}


func _ready() -> void:
	add_to_group("tp_items")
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
	var dark := Color(0.12, 0.12, 0.14)
	match kind:
		"motor":
			# An electric motor: a can, its end bell, the shaft and pinion.
			var can := _part(CylinderMesh.new(), Color(0.7, 0.7, 0.74), Vector3.ZERO, 0.3)
			(can.mesh as CylinderMesh).top_radius = 0.35
			(can.mesh as CylinderMesh).bottom_radius = 0.35
			(can.mesh as CylinderMesh).height = 0.8
			can.rotation.z = PI * 0.5
			_box(Vector3(0.12, 0.6, 0.6), col, Vector3(0.45, 0, 0), 1.2)
			_box(Vector3(0.3, 0.08, 0.08), Color(0.85, 0.85, 0.8), Vector3(0.65, 0, 0), 0.2)
			_box(Vector3(0.1, 0.22, 0.22), Color(0.8, 0.6, 0.2), Vector3(0.8, 0, 0), 0.3)
		"transmitter":
			# A hand-held transmitter: the box, two sticks, the antenna.
			_box(Vector3(0.9, 0.55, 0.25), dark, Vector3.ZERO, 0.2)
			_box(Vector3(0.92, 0.12, 0.27), col, Vector3(0, -0.2, 0), 1.2)
			for s: float in [-0.22, 0.22]:
				_box(Vector3(0.06, 0.22, 0.06), Color(0.8, 0.8, 0.8), Vector3(s, 0.05, 0.16), 0.2)
			_box(Vector3(0.04, 0.9, 0.04), Color(0.8, 0.8, 0.82), Vector3(0.35, 0.65, 0), 0.2)
		"tire":
			# An oversized monster-truck tyre.
			var tm := TorusMesh.new()
			tm.inner_radius = 0.28
			tm.outer_radius = 0.75
			var ty := MeshInstance3D.new()
			ty.mesh = tm
			ty.material_override = Weapons.lit(dark, 0.9, 0.0)
			ty.rotation.x = PI * 0.5
			_model.add_child(ty)
			_box(Vector3(0.5, 0.5, 0.3), col, Vector3.ZERO, 1.2)
		"inferno":
			# A canister with fire painted on, a nozzle.
			_box(Vector3(0.6, 1.0, 0.6), Color(0.6, 0.08, 0.04), Vector3.ZERO, 0.6)
			_box(Vector3(0.62, 0.3, 0.62), col, Vector3(0, 0.15, 0), 1.6)
			_box(Vector3(0.2, 0.3, 0.2), Color(0.3, 0.3, 0.32), Vector3(0, 0.62, 0), 0.0)
		"water":
			# A water tank: blue barrel, white bands.
			_box(Vector3(0.7, 1.0, 0.7), col, Vector3.ZERO, 1.0)
			for y: float in [-0.3, 0.3]:
				_box(Vector3(0.72, 0.08, 0.72), Color(0.95, 0.97, 1.0), Vector3(0, y, 0), 0.6)
		"fireproof":
			# A shield badge.
			_box(Vector3(1.0, 1.1, 0.12), col, Vector3.ZERO, 1.4)
			_box(Vector3(0.6, 0.7, 0.14), Color(0.9, 0.25, 0.08), Vector3(0, 0.05, 0), 0.8)
	var label := Label3D.new()
	label.text = {"motor": "MOTOR", "transmitter": "TRANSMITTER", "tire": "TIRE", "inferno": "INFERNO-TSUNAMI", "water": "WATER LOGGED", "fireproof": "FIREPROOF"}[kind]
	label.font_size = 48
	label.pixel_size = 0.008
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = col.lightened(0.3)
	label.position.y = 1.0
	_model.add_child(label)
	var ring := MeshInstance3D.new()
	var tr := TorusMesh.new()
	tr.inner_radius = 1.2
	tr.outer_radius = 1.35
	ring.mesh = tr
	ring.material_override = Weapons.lit(col, 0.4, 1.4)
	ring.position.y = 0.08
	add_child(ring)
	var light := OmniLight3D.new()
	light.light_color = col
	light.light_energy = 1.4
	light.omni_range = 6.0
	light.position.y = 1.4
	add_child(light)
	body_entered.connect(_on_body)
	if hidden_until_shown:
		_set_shown(false)


func _part(mesh: Mesh, color: Color, pos: Vector3, glow: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Weapons.lit(color, 0.4, glow)
	mi.position = pos
	_model.add_child(mi)
	return mi


func _box(size: Vector3, color: Color, pos: Vector3, glow: float) -> MeshInstance3D:
	var bm := BoxMesh.new()
	bm.size = size
	return _part(bm, color, pos, glow)


func reveal() -> void:
	if taken:
		return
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
	Weapons.play_at(get_parent(), global_position, "item_pickup", 2.0)
	picked.emit(self, b as RCCar)
	var tw := create_tween()
	tw.tween_property(_model, "scale", Vector3.ONE * 1.8, 0.15)
	tw.tween_property(_model, "scale", Vector3.ONE * 0.01, 0.2)
	tw.tween_callback(queue_free)
