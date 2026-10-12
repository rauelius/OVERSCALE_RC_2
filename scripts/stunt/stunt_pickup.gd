class_name StuntPickup
extends Area3D
## Basher Park collectibles: the P O C K E T letters and the hidden laptops.
## Picked up once; the manager remembers them (even past a crash).

@export_enum("letter", "laptop") var kind := "letter"
## The letter ("P"...), or the laptop's number ("1".."3").
@export var value := "P"

var _model: Node3D
var _t := 0.0
var taken := false


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitoring = true
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = 2.0
	cs.shape = sh
	add_child(cs)
	_model = Node3D.new()
	add_child(_model)
	if kind == "letter":
		var l := Label3D.new()
		l.text = value
		l.font_size = 260
		l.pixel_size = 0.012
		l.outline_size = 36
		l.modulate = Color(1.0, 0.78, 0.15)
		l.outline_modulate = Color(0.35, 0.12, 0.0)
		l.double_sided = true
		l.position.y = 1.2
		_model.add_child(l)
	else:
		var base := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.2, 0.08, 0.85)
		base.mesh = bm
		base.material_override = Weapons.lit(Color(0.25, 0.27, 0.3), 0.4)
		base.position.y = 0.9
		_model.add_child(base)
		var lid := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(1.2, 0.8, 0.06)
		lid.mesh = lm
		lid.material_override = Weapons.lit(Color(0.25, 0.27, 0.3), 0.4)
		lid.position = Vector3(0, 1.3, -0.42)
		lid.rotation.x = -0.25
		_model.add_child(lid)
		var screen := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(1.05, 0.66, 0.02)
		screen.mesh = sm
		screen.material_override = Weapons.lit(Color(0.3, 0.8, 1.0), 0.2, 2.5)
		screen.position = Vector3(0, 1.3, -0.385)
		screen.rotation.x = -0.25
		_model.add_child(screen)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.8, 0.3) if kind == "letter" else Color(0.4, 0.85, 1.0)
	glow.light_energy = 1.4
	glow.omni_range = 5.0
	glow.position.y = 1.2
	add_child(glow)
	body_entered.connect(_on_body)
	# Every park gets the kit's toy letter / laptop look (Oct 11); the
	# restyled parks already add it from tools/basher_kit.gd.
	var has_look := false
	for c in get_children():
		if c.get_script() == _LOOK:
			has_look = true
	if not has_look:
		var look := Node3D.new()
		look.name = "KitLook"
		look.set_script(_LOOK)
		add_child(look)


const _LOOK := preload("res://scripts/stunt/ba_pickup_look.gd")


func _process(delta: float) -> void:
	_t += delta
	if _model:
		_model.rotation.y = _t * 1.6
		_model.position.y = sin(_t * 2.2) * 0.2


func _on_body(b: Node) -> void:
	if taken or not (b is RCCar) or (b as RCCar).bot:
		return
	var rm := get_tree().get_first_node_in_group("stunt_manager")
	if rm == null:
		return
	taken = true
	rm.call("collect", kind, value, global_position)
	visible = false
	set_deferred("monitoring", false)
