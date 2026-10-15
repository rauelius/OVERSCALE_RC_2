class_name TourItem
extends Area3D
## A one-time find in a Connecticut Tour level, for you only (the AI drives
## past): a Connecticut license plate, a battery pack, a full-health kit,
## a secret weapon. It spins and glows; drive through it to take it.
## `picked` goes out (the level's script does the rest: saving the plate,
## counting the batteries...). Hidden ones (`hidden_until_shown`) appear
## when the level's script calls reveal().

signal picked(item: TourItem, car: RCCar)

@export_enum("plate", "battery", "full_health", "ricochet") var kind := "plate"
## The plate's number (1-8), or the battery's.
@export var number := 1
@export var hidden_until_shown := false

var taken := false
var _model: Node3D
var _t := 0.0
var _light: OmniLight3D

const COLORS := {"plate": Color(0.35, 0.6, 1.0), "battery": Color(0.4, 1.0, 0.35), "full_health": Color(0.3, 1.0, 0.45), "ricochet": Color(1.0, 0.55, 0.15)}


func _ready() -> void:
	add_to_group("tour_items")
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
		"plate":
			# A Connecticut plate: white with a blue band and lettering.
			_box(Vector3(1.5, 0.75, 0.06), Color(0.95, 0.95, 0.92), Vector3.ZERO, 0.3)
			_box(Vector3(1.5, 0.12, 0.07), Color(0.12, 0.3, 0.75), Vector3(0, 0.3, 0), 0.6)
			var l := Label3D.new()
			l.text = "CT %d/8" % number
			l.font_size = 64
			l.pixel_size = 0.006
			l.modulate = Color(0.1, 0.2, 0.55)
			l.outline_size = 0
			l.position = Vector3(0, -0.05, 0.05)
			_model.add_child(l)
			var l2 := l.duplicate() as Label3D
			l2.rotation.y = PI
			l2.position.z = -0.05
			_model.add_child(l2)
		"battery":
			_box(Vector3(0.7, 1.0, 0.45), Color(0.15, 0.15, 0.17), Vector3.ZERO, 0.2)
			_box(Vector3(0.72, 0.35, 0.47), col, Vector3(0, 0.15, 0), 1.2)
			_box(Vector3(0.14, 0.16, 0.14), Color(0.8, 0.2, 0.15), Vector3(-0.18, 0.58, 0), 0.4)
			_box(Vector3(0.14, 0.16, 0.14), Color(0.2, 0.2, 0.2), Vector3(0.18, 0.58, 0), 0.0)
		"full_health":
			_box(Vector3(1.2, 0.4, 0.4), col, Vector3.ZERO, 1.6)
			_box(Vector3(0.4, 1.2, 0.4), col, Vector3.ZERO, 1.6)
		"ricochet":
			_box(Vector3(0.3, 0.3, 1.4), Color(0.85, 0.85, 0.88), Vector3.ZERO, 0.2)
			_box(Vector3(0.32, 0.32, 0.3), col, Vector3(0, 0, -0.7), 1.4)
			for s: float in [-1.0, 1.0]:
				var fin := _box(Vector3(0.7, 0.05, 0.3), col, Vector3(0, 0, 0.55), 1.0)
				fin.rotation.z = s * 0.8
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.2
	tm.outer_radius = 1.35
	ring.mesh = tm
	ring.material_override = Weapons.lit(col, 0.4, 1.4)
	ring.position.y = 0.08
	add_child(ring)
	_light = OmniLight3D.new()
	_light.light_color = col
	_light.light_energy = 1.4
	_light.omni_range = 6.0
	_light.position.y = 1.4
	add_child(_light)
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
	match kind:
		"full_health":
			rig.call("heal", 100.0)
		"ricochet":
			rig.call("give_ammo", "ricochet", 4)
			rig.set("selected", BattleRig.WEAPONS.find("ricochet"))
	Weapons.play_at(get_parent(), global_position, "item_pickup", 2.0)
	picked.emit(self, b as RCCar)
	var tw := create_tween()
	tw.tween_property(_model, "scale", Vector3.ONE * 1.8, 0.15)
	tw.tween_property(_model, "scale", Vector3.ONE * 0.01, 0.2)
	tw.tween_callback(queue_free)
