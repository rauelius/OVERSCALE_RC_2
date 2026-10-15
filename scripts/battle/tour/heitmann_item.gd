extends Area3D
## Connecticut Tour, Level 8 (Ward Heitmann): the level's own one-time finds,
## for you only (the AI drives past), the ones TourItem doesn't have:
##   final_hour      the Final Hour (Time Is Running Out, behind the clock)
##   power_trip      Power Trip (the energy chamber, after the generators)
##   power_missiles  the archive's Power Missile cache (with plate 8/8)
##   mega_health     the Mega Health under the damaged elevator (The Fall
##                   of Power before Shen)
##   component       one of the Archivist's three prototype parts (`part`:
##                   motor / chassis / module), out of a real pedestal
## It spins and glows; drive through it to take it. `picked` goes out and the
## level's script (heitmann_tour.gd) applies it: the two weapons go off the
## moment you take them (there's no slot for a level-only weapon on the car).
## Hidden ones (`hidden_until_shown`) appear on reveal().

signal picked(item: Node, car: RCCar)

@export var kind := "final_hour"
@export var part := ""
@export var hidden_until_shown := false

var taken := false
var _model: Node3D
var _t := 0.0

const COLORS := {"final_hour": Color(1.0, 0.8, 0.25), "power_trip": Color(0.4, 0.85, 1.0), "power_missiles": Color(1.0, 0.4, 0.15),
	"mega_health": Color(0.3, 1.0, 0.45), "component": Color(0.8, 0.5, 1.0)}
const NAMES := {"final_hour": "FINAL HOUR", "power_trip": "POWER TRIP", "power_missiles": "POWER MISSILES", "mega_health": "MEGA HEALTH", "component": "PROTOTYPE"}


func _ready() -> void:
	add_to_group("heit_items")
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
	var col: Color = COLORS.get(kind, Color.WHITE)
	match kind:
		"final_hour":
			# A pocket watch.
			_part(_cyl(0.55, 0.16), col, Vector3.ZERO, Basis(Vector3.RIGHT, PI * 0.5), 1.4)
			_part(_cyl(0.45, 0.18), Color(0.95, 0.93, 0.85), Vector3.ZERO, Basis(Vector3.RIGHT, PI * 0.5), 0.3)
			_part(_box(Vector3(0.05, 0.35, 0.2)), Color(0.1, 0.1, 0.1), Vector3(0, 0.12, 0.05), Basis.IDENTITY, 0.0)
			_part(_box(Vector3(0.16, 0.16, 0.16)), col, Vector3(0, 0.62, 0), Basis.IDENTITY, 1.4)
		"power_trip":
			# A lightning cell.
			_part(_box(Vector3(0.5, 1.1, 0.5)), Color(0.15, 0.15, 0.2), Vector3.ZERO, Basis.IDENTITY, 0.2)
			_part(_box(Vector3(0.52, 0.7, 0.52)), col, Vector3.ZERO, Basis.IDENTITY, 2.0)
			_part(_box(Vector3(0.12, 0.5, 0.06)), Color(1, 1, 0.6), Vector3(0, 0.1, 0.28), Basis(Vector3.BACK, 0.5), 2.4)
		"power_missiles":
			for k in 3:
				_part(_box(Vector3(0.22, 0.22, 1.2)), Color(0.85, 0.85, 0.88), Vector3((k - 1) * 0.35, 0, 0), Basis.IDENTITY, 0.2)
				_part(_box(Vector3(0.24, 0.24, 0.25)), col, Vector3((k - 1) * 0.35, 0, -0.6), Basis.IDENTITY, 1.4)
		"mega_health":
			_part(_box(Vector3(1.4, 0.45, 0.45)), col, Vector3.ZERO, Basis.IDENTITY, 2.0)
			_part(_box(Vector3(0.45, 1.4, 0.45)), col, Vector3.ZERO, Basis.IDENTITY, 2.0)
			_part(_box(Vector3(0.7, 0.7, 0.7)), Color(1, 1, 1), Vector3.ZERO, Basis.IDENTITY, 1.0)
		_:
			match part:
				"motor":
					_part(_cyl(0.35, 0.7), Color(0.72, 0.42, 0.22), Vector3.ZERO, Basis(Vector3.FORWARD, PI * 0.5), 0.4)
				"chassis":
					_part(_box(Vector3(1.0, 0.25, 0.6)), Color(0.6, 0.62, 0.66), Vector3.ZERO, Basis.IDENTITY, 0.2)
				_:
					_part(_box(Vector3(0.5, 0.45, 0.5)), Color(0.3, 0.9, 1.0), Vector3.ZERO, Basis.IDENTITY, 1.6)
			_part(_box(Vector3(0.9, 0.06, 0.9)), col, Vector3(0, -0.45, 0), Basis.IDENTITY, 1.6)
	var l := Label3D.new()
	l.text = NAMES.get(kind, kind.to_upper()) if kind != "component" else "PROTOTYPE " + part.to_upper()
	l.font_size = 36
	l.pixel_size = 0.01
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.modulate = col
	l.position.y = 2.4
	add_child(l)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.2
	tm.outer_radius = 1.35
	ring.mesh = tm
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


func _box(s: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = s
	return b


func _cyl(r: float, h: float) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 16
	return c


func _part(mesh: Mesh, color: Color, pos: Vector3, b: Basis, glow: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Weapons.lit(color, 0.4, glow)
	mi.transform = Transform3D(b, pos)
	_model.add_child(mi)


func reveal() -> void:
	_set_shown(true)
	for b in get_overlapping_bodies():
		_on_body(b)


func shown() -> bool:
	return visible and monitoring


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
