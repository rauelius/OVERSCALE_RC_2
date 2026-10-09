class_name StampingPress
extends Node3D
## A huge stamping press slamming down onto the road (the silver factory).
## Fixed rhythm, always readable: the warning lamp flashes and the ram
## winds up a little before it drops; its shadow shows where. Caught under
## it and you spin out. The AI times the gap.
##
## The node sits on the road's centre line; -Z along the road.

@export var span := 14.0           ## ram width across the road
@export var depth := 6.0           ## ram length along the road
@export var height := 7.0          ## open height of the ram's underside
@export var period := 3.2
@export var warn := 0.8
@export var hold := 0.5
@export var phase := 0.0
## The frame's paint (Intl Silver's concept: olive green).
@export var frame_color := Color(0.55, 0.12, 0.1)

var _t := 0.0
var _ram: Node3D
var _lamp: StandardMaterial3D
var _was := ""
var _hit := {}

const SLAM := 0.18
const RISE := 0.7


func _ready() -> void:
	add_to_group("timed_hazards")
	_t = phase * period
	var steel := Weapons.lit(Color(0.32, 0.33, 0.35), 0.4)
	steel.metallic = 0.7
	var frame := Weapons.lit(frame_color, 0.6)
	# The frame: two columns and the crown.
	for s: float in [-1.0, 1.0]:
		var col := MeshInstance3D.new()
		var cb := BoxMesh.new()
		cb.size = Vector3(1.6, height + 5.0, depth + 1.0)
		col.mesh = cb
		col.material_override = frame
		col.position = Vector3(s * (span * 0.5 + 1.0), (height + 5.0) * 0.5, 0)
		add_child(col)
	var crown := MeshInstance3D.new()
	var crb := BoxMesh.new()
	crb.size = Vector3(span + 3.6, 2.4, depth + 1.0)
	crown.mesh = crb
	crown.material_override = frame
	crown.position = Vector3(0, height + 5.0, 0)
	add_child(crown)
	_ram = Node3D.new()
	_ram.name = "Ram"
	add_child(_ram)
	var ram := MeshInstance3D.new()
	var rb := BoxMesh.new()
	rb.size = Vector3(span, 2.0, depth)
	ram.mesh = rb
	ram.material_override = steel
	ram.position = Vector3(0, 1.0, 0)
	_ram.add_child(ram)
	var rod := MeshInstance3D.new()
	var rdb := BoxMesh.new()
	rdb.size = Vector3(1.2, height + 3.0, 1.2)
	rod.mesh = rdb
	rod.material_override = steel
	rod.position = Vector3(0, 2.0 + (height + 3.0) * 0.5, 0)
	_ram.add_child(rod)
	# Warning lamps on both columns.
	_lamp = StandardMaterial3D.new()
	_lamp.albedo_color = Color(0.3, 0.05, 0.03)
	_lamp.emission_enabled = true
	_lamp.emission = Color(1.0, 0.15, 0.05)
	_lamp.emission_energy_multiplier = 0.0
	for s: float in [-1.0, 1.0]:
		var lamp := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.5
		sm.height = 1.0
		lamp.mesh = sm
		lamp.material_override = _lamp
		lamp.position = Vector3(s * (span * 0.5 + 1.0), height + 1.0, -depth * 0.5 - 0.6)
		add_child(lamp)
	# Hazard stripes where it lands.
	var mark := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(span, depth)
	mark.mesh = pl
	mark.material_override = Weapons.flat_material(Color(0.9, 0.7, 0.05), 0.5)
	mark.position = Vector3(0, 0.04, 0)
	add_child(mark)


func _state(t: float) -> Array:
	var u := fposmod(t, period)
	var idle := period - warn - SLAM - hold - RISE
	if u < idle:
		return ["up", height]
	u -= idle
	if u < warn:
		return ["warn", height + 0.8 * (u / warn)]
	u -= warn
	if u < SLAM:
		var k := u / SLAM
		return ["slam", lerpf(height + 0.8, 0.3, k * k)]
	u -= SLAM
	if u < hold:
		return ["down", 0.3]
	u -= hold
	return ["rise", lerpf(0.3, height, u / RISE)]


func danger_at(p: Vector3, ahead: float) -> bool:
	var l := to_local(p)
	if absf(l.z) > depth * 0.5 + 1.2 or absf(l.x) > span * 0.5 + 1.0:
		return false
	for dt: float in [0.0, 0.25, 0.5]:
		var st: Array = _state(_t + ahead + dt)
		if float(st[1]) < 3.0 or st[0] == "warn":
			return true
	return false


func pass_offset(_wide: bool) -> float:
	return -1.0   # can't go round it: wait for the gap


func _physics_process(delta: float) -> void:
	_t += delta
	var st: Array = _state(_t)
	var nm: String = st[0]
	var y: float = st[1]
	_ram.position = Vector3(0, y, 0)
	_lamp.emission_energy_multiplier = (4.0 if fmod(_t * 8.0, 1.0) < 0.5 else 0.5) if nm == "warn" else (2.0 if nm == "slam" or nm == "down" else 0.0)
	if nm != _was:
		match nm:
			"warn":
				Weapons.play_at(self, global_position + Vector3(0, height, 0), "rattle", -4.0)
			"down":
				Weapons.play_at(self, global_position, "rumble", 4.0)
			"up":
				_hit.clear()
		_was = nm
	if nm != "slam" and nm != "down":
		return
	for c in Weapons.cars(get_tree()):
		var car := c as RCCar
		if _hit.has(car):
			continue
		var l := to_local(car.global_position)
		if absf(l.z) < depth * 0.5 and absf(l.x) < span * 0.5 and l.y < y + 1.0:
			_hit[car] = true
			car.take_hit()
			# Squeezed out the side it's nearer.
			car.velocity += global_basis.z * (6.0 if l.z > 0.0 else -6.0)
