class_name StuntPickup
extends Area3D
## Basher Park collectibles: the P O C K E T letters, the hidden laptops
## and (Career only, Oct 15) the Hidden Hard Drive. Picked up once; the
## manager remembers them (even past a crash). The manager hides the hard
## drive outside a career run, and everything in a competition.

@export_enum("letter", "laptop", "hard_drive") var kind := "letter"
## The letter ("P"...), the laptop's number ("1".."N": numbered from 1, as
## many as the park has), or the hard drive's ("HD", one per park).
@export var value := "P"

var _model: Node3D
## The hard drive's model (not `_model`: the kit's toy look, a child with
## ba_pickup_look.gd, restyles `_model` as a letter or a laptop).
var _hd_model: Node3D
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
	if kind == "hard_drive":
		_hd_model = _hard_drive_model()
		add_child(_hd_model)
		body_entered.connect(_on_body)
		return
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
	if _hd_model:
		_hd_model.rotation.y = _t * 2.4
		_hd_model.position.y = sin(_t * 3.0) * 0.25


## The Hidden Hard Drive: a 3.5" drive (dark case, silver lid, the round
## platter showing, a green activity light) on a red glowing ring, tipped up
## so it reads from the side, with a red light: not a laptop, not a letter.
func _hard_drive_model() -> Node3D:
	var m := Node3D.new()
	m.name = "HardDrive"
	var tilt := Node3D.new()
	tilt.position.y = 1.3
	tilt.rotation.x = -1.1
	m.add_child(tilt)
	var case_mi := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.0, 0.26, 1.45)
	case_mi.mesh = cm
	case_mi.material_override = Weapons.lit(Color(0.12, 0.12, 0.14), 0.5)
	tilt.add_child(case_mi)
	var lid := MeshInstance3D.new()
	var lm := BoxMesh.new()
	lm.size = Vector3(0.9, 0.04, 1.3)
	lid.mesh = lm
	lid.material_override = Weapons.lit(Color(0.78, 0.8, 0.84), 0.25)
	lid.position.y = 0.14
	tilt.add_child(lid)
	var plat := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 0.36
	pm.bottom_radius = 0.36
	pm.height = 0.03
	plat.mesh = pm
	plat.material_override = Weapons.lit(Color(0.9, 0.92, 0.98), 0.1, 0.6)
	plat.position = Vector3(0, 0.17, -0.18)
	tilt.add_child(plat)
	var led := MeshInstance3D.new()
	var em := BoxMesh.new()
	em.size = Vector3(0.12, 0.05, 0.06)
	led.mesh = em
	led.material_override = Weapons.lit(Color(0.2, 1.0, 0.35), 0.2, 4.0)
	led.position = Vector3(0.32, 0.17, 0.56)
	tilt.add_child(led)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.95
	tm.outer_radius = 1.12
	ring.mesh = tm
	ring.material_override = Weapons.lit(Color(1.0, 0.18, 0.12), 0.3, 3.0)
	ring.position.y = 1.3
	m.add_child(ring)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.3, 0.2)
	glow.light_energy = 1.6
	glow.omni_range = 5.0
	glow.position.y = 1.3
	m.add_child(glow)
	return m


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
