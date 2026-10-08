class_name BattleHazard
extends Area3D
## A Battlesville hazard volume (a box, `extent` = half size):
##   "lethal"  marked shafts, water, outer drops: an instant wreck
##   "damage"  rebar, live wires, fire: `dps` while you're in it
##   "jam"     smoke / flood pockets: weapons and specials jam (the gun
##             still works), for a second after you leave
## The AI keeps out of the lethal ones (group battle_lethal).

@export_enum("lethal", "damage", "jam") var kind := "lethal"
@export var extent := Vector3(4, 2, 4)
@export var dps := 12.0
## Damage zones that pulse (steam): seconds on, seconds off (0 = always on).
@export var pulse_on := 0.0
@export var pulse_off := 0.0
## The look: "" (none), "steam" (bursts up), "sparks" (live wire), "smoke".
@export var fx := ""

var _inside: Array[Node] = []
var _t := 0.0
var _fx: CPUParticles3D


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	monitorable = false
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = extent * 2.0
	cs.shape = b
	add_child(cs)
	set_meta("extent", extent)
	if kind == "lethal":
		add_to_group("battle_lethal")
	body_entered.connect(func(n: Node):
		if n is RCCar and not n in _inside:
			_inside.append(n)
			if kind == "lethal":
				var r: Node = (n as RCCar).battle
				if r:
					r.call("wreck", r.get("last_hit_by"), "drop"))
	body_exited.connect(func(n: Node): _inside.erase(n))
	match fx:
		"steam":
			_fx = Weapons.puffs(Color(0.92, 0.94, 0.96, 0.7), 40, 1.2, 0.9)
			_fx.direction = Vector3.UP
			_fx.spread = 12.0
			_fx.initial_velocity_min = 5.0
			_fx.initial_velocity_max = 8.0
			_fx.gravity = Vector3(0, 1.0, 0)
			_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			_fx.emission_box_extents = Vector3(extent.x, 0.1, extent.z)
			_fx.position.y = -extent.y
		"sparks":
			_fx = Weapons.puffs(Color(1.0, 0.85, 0.35), 24, 0.35, 0.08)
			_fx.spread = 180.0
			_fx.initial_velocity_min = 3.0
			_fx.initial_velocity_max = 7.0
			_fx.gravity = Vector3(0, -12, 0)
			_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			_fx.emission_box_extents = extent * 0.6
		"smoke":
			_fx = Weapons.puffs(Color(0.35, 0.35, 0.36, 0.6), 30, 3.0, 1.6)
			_fx.direction = Vector3.UP
			_fx.gravity = Vector3(0.6, 0.8, 0)
			_fx.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
			_fx.emission_box_extents = extent * 0.8
	if _fx:
		add_child(_fx)
		_fx.emitting = true


func active() -> bool:
	if pulse_on <= 0.0:
		return true
	return fmod(_t, pulse_on + pulse_off) < pulse_on


func _physics_process(delta: float) -> void:
	_t += delta
	if _fx and pulse_on > 0.0:
		_fx.emitting = active()
	if kind == "lethal" or _inside.is_empty():
		return
	for n in _inside:
		if not is_instance_valid(n):
			continue
		var r: Node = (n as RCCar).battle
		if r == null:
			continue
		if kind == "damage" and active():
			r.call("take_damage", dps * delta, r.get("last_hit_by"), Vector3.ZERO, "hazard")
		elif kind == "jam":
			r.call("jam", 1.0)
