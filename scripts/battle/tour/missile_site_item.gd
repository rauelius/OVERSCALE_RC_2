extends Area3D
## Connecticut Tour, Meshomasic Missile Site: the level's own one-time finds
## (for you only; the AI drives past), next to the shared TourItem ones
## (the plate, full health):
##   "card"   a military access card (three of them: Authorization Denied)
##   "chip"   the B16 Diecast's control chip (Project B16 Diecast)
##   "nuke"   the Nuclear Option (The Mouse Hole): the level-only weapon
##   "cold"   Cold Storage's prize: a full special meter for 45 seconds
##   "cache"  the Power Missile cache (missiles and homing rockets)
## It spins and glows; drive through it to take it. `picked` goes out and
## the level's script (missile_site_tour.gd) does the rest.

signal picked(item: Area3D, car: RCCar)

@export var kind := "card"
@export var number := 1
@export var hidden_until_shown := false

var taken := false
var _model: Node3D
var _t := 0.0

const COLORS := {"card": Color(1.0, 0.82, 0.2), "chip": Color(0.3, 1.0, 0.6), "nuke": Color(1.0, 0.3, 0.12),
	"cold": Color(0.55, 0.85, 1.0), "cache": Color(1.0, 0.5, 0.15)}


func _ready() -> void:
	add_to_group("ms_items")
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
		"card":
			# A keycard: white with a coloured band and a chip.
			_box(Vector3(1.2, 0.75, 0.05), Color(0.94, 0.94, 0.9), Vector3.ZERO, 0.3)
			_box(Vector3(1.22, 0.18, 0.06), col, Vector3(0, 0.22, 0), 1.2)
			_box(Vector3(0.22, 0.18, 0.07), Color(0.85, 0.7, 0.25), Vector3(-0.35, -0.05, 0), 0.6)
			_label("ACCESS %d" % number, Vector3(0.12, -0.12, 0.04), Color(0.1, 0.12, 0.2))
		"chip":
			_box(Vector3(0.9, 0.12, 0.9), Color(0.08, 0.12, 0.1), Vector3.ZERO, 0.2)
			_box(Vector3(0.5, 0.14, 0.5), col, Vector3(0, 0.02, 0), 1.6)
			for k in 4:
				for s: float in [-1.0, 1.0]:
					_box(Vector3(0.08, 0.04, 0.3), Color(0.85, 0.75, 0.3), Vector3(-0.3 + k * 0.2, -0.02, s * 0.55), 0.4)
		"nuke":
			# A squat warhead with a yellow-and-black band.
			var body := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.42
			cm.bottom_radius = 0.42
			cm.height = 1.1
			body.mesh = cm
			body.material_override = Weapons.lit(Color(0.25, 0.3, 0.2), 0.5, 0.2)
			_model.add_child(body)
			var nose := MeshInstance3D.new()
			var nm := CylinderMesh.new()
			nm.top_radius = 0.0
			nm.bottom_radius = 0.42
			nm.height = 0.6
			nose.mesh = nm
			nose.position.y = 0.85
			nose.material_override = Weapons.lit(col, 0.4, 1.4)
			_model.add_child(nose)
			_box(Vector3(0.88, 0.2, 0.88), Color(1.0, 0.85, 0.1), Vector3(0, 0.1, 0), 1.0)
			_box(Vector3(0.9, 0.08, 0.9), Color(0.05, 0.05, 0.05), Vector3(0, 0.1, 0), 0.0)
		"cold":
			# A frosty canister.
			_box(Vector3(0.7, 1.0, 0.7), Color(0.85, 0.95, 1.0), Vector3.ZERO, 0.8)
			_box(Vector3(0.74, 0.2, 0.74), col, Vector3(0, 0.25, 0), 1.6)
			_box(Vector3(0.3, 0.2, 0.3), Color(0.4, 0.45, 0.5), Vector3(0, 0.6, 0), 0.0)
		"cache":
			# A crate of missiles.
			_box(Vector3(1.4, 0.5, 0.9), Color(0.3, 0.34, 0.2), Vector3(0, -0.2, 0), 0.1)
			for k in 3:
				_box(Vector3(0.2, 0.2, 1.1), Color(0.9, 0.9, 0.88), Vector3(-0.4 + k * 0.4, 0.18, 0), 0.2)
				_box(Vector3(0.22, 0.22, 0.25), col, Vector3(-0.4 + k * 0.4, 0.18, -0.6), 1.4)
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


func _box(size: Vector3, color: Color, pos: Vector3, glow: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = Weapons.lit(color, 0.4, glow)
	mi.position = pos
	_model.add_child(mi)
	return mi


func _label(text: String, pos: Vector3, color: Color) -> void:
	for s: float in [1.0, -1.0]:
		var l := Label3D.new()
		l.text = text
		l.font_size = 40
		l.pixel_size = 0.006
		l.modulate = color
		l.outline_size = 0
		l.position = Vector3(pos.x * s, pos.y, pos.z * s)
		l.rotation.y = 0.0 if s > 0.0 else PI
		_model.add_child(l)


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
	Weapons.play_at(get_parent(), global_position, "item_pickup", 2.0)
	picked.emit(self, b as RCCar)
	var tw := create_tween()
	tw.tween_property(_model, "scale", Vector3.ONE * 1.8, 0.15)
	tw.tween_property(_model, "scale", Vector3.ONE * 0.01, 0.2)
	tw.tween_callback(queue_free)
