extends Area3D
## A one-time find in Hartford (Connecticut Tour, Level 5), for you only
## (the AI drives past), like TourItem but this level's own kinds:
##   "badge"           an employee ID badge (number 1-3): three of them open
##                     the TownPlace display case
##   "red_tape"        Red Tape: every opponent out there wrapped up (the
##                     level's script does it the moment you take it)
##   "power_missiles"  three missiles behind Tinker's Tower's clock face
## It spins and glows; drive through it to take it. `picked` goes out (the
## level's script does the rest). Hidden ones appear on reveal().

signal picked(item: Area3D, car: RCCar)

@export_enum("badge", "red_tape", "power_missiles") var kind := "badge"
@export var number := 1
@export var hidden_until_shown := false

var taken := false
var _model: Node3D
var _t := 0.0

const COLORS := {"badge": Color(0.35, 0.75, 1.0), "red_tape": Color(1.0, 0.2, 0.15), "power_missiles": Color(1.0, 0.6, 0.15)}


func _ready() -> void:
	add_to_group("hartford_items")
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
		"badge":
			# An oversized ID card on a lanyard clip: photo, name strip.
			_box(Vector3(1.0, 1.4, 0.06), Color(0.95, 0.95, 0.93), Vector3.ZERO, 0.3)
			_box(Vector3(1.02, 0.3, 0.07), col, Vector3(0, 0.55, 0), 0.8)
			_box(Vector3(0.45, 0.5, 0.07), Color(0.55, 0.45, 0.4), Vector3(-0.2, 0.05, 0), 0.0)
			_box(Vector3(0.7, 0.08, 0.07), Color(0.2, 0.2, 0.22), Vector3(0, -0.45, 0), 0.0)
			_box(Vector3(0.2, 0.25, 0.08), Color(0.7, 0.7, 0.72), Vector3(0, 0.78, 0), 0.4)
			var l := Label3D.new()
			l.text = "EMPLOYEE\n%d/3" % number
			l.font_size = 40
			l.pixel_size = 0.006
			l.outline_size = 0
			l.modulate = Color(0.1, 0.15, 0.3)
			l.position = Vector3(0.22, -0.05, 0.05)
			_model.add_child(l)
		"red_tape":
			# A huge roll of red tape.
			var roll := MeshInstance3D.new()
			var cm := CylinderMesh.new()
			cm.top_radius = 0.6
			cm.bottom_radius = 0.6
			cm.height = 0.5
			roll.mesh = cm
			roll.material_override = Weapons.lit(col, 0.5, 1.2)
			roll.rotation.x = PI * 0.5
			_model.add_child(roll)
			_box(Vector3(0.5, 0.06, 1.1), col, Vector3(0, -0.6, 0.5), 1.0)
			var l := Label3D.new()
			l.text = "RED TAPE"
			l.font_size = 48
			l.pixel_size = 0.006
			l.outline_size = 8
			l.modulate = Color(1, 1, 1)
			l.position = Vector3(0, 0, 0.27)
			_model.add_child(l)
		"power_missiles":
			for i in 3:
				var x := (i - 1) * 0.45
				_box(Vector3(0.25, 0.25, 1.3), Color(0.85, 0.85, 0.88), Vector3(x, 0, 0), 0.2)
				_box(Vector3(0.27, 0.27, 0.3), col, Vector3(x, 0, -0.65), 1.4)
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
	if kind == "power_missiles":
		rig.call("give_ammo", "missile", 3)
		rig.set("selected", BattleRig.WEAPONS.find("missile"))
	Weapons.play_at(get_parent(), global_position, "item_pickup", 2.0)
	picked.emit(self, b as RCCar)
	var tw := create_tween()
	tw.tween_property(_model, "scale", Vector3.ONE * 1.8, 0.15)
	tw.tween_property(_model, "scale", Vector3.ONE * 0.01, 0.2)
	tw.tween_callback(queue_free)
