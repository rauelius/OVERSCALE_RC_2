class_name FallingChip
extends Node3D
## A giant casino chip that drops from the ceiling onto a marked spot on a
## fixed beat. Its shadow appears and tightens first, so you see it coming;
## it lands with a clatter, lies there a moment, then rises back up.
## Under it as it lands and you spin out. The node sits on the floor.

@export var radius := 3.0
@export var drop_height := 14.0
@export var period := 5.0
@export var warn := 1.2
@export var lie := 0.8
@export var phase := 0.0
@export var color := Color(0.85, 0.1, 0.12)
## Which side of the road (+ = right) the AI should pass it on.
@export var side_hint := 0.0
## A boulder instead of a chip (Captain Kidd's cliff falls).
@export var rock := false

const FALL := 0.4
const RISE := 1.2

var _t := 0.0
var _chip: Node3D
var _shadow: MeshInstance3D
var _shadow_mat: StandardMaterial3D
var _was := ""
var _hit := {}


func _ready() -> void:
	add_to_group("timed_hazards")
	_t = phase * period
	_chip = Node3D.new()
	add_child(_chip)
	if rock:
		for k in 3:
			var lump := MeshInstance3D.new()
			var sp := SphereMesh.new()
			sp.radius = radius * (0.75 - k * 0.15)
			sp.height = sp.radius * 1.6
			sp.radial_segments = 7
			sp.rings = 4
			lump.mesh = sp
			lump.material_override = Weapons.lit(color.darkened(k * 0.1), 0.95)
			lump.position = Vector3((k - 1) * radius * 0.35, radius * 0.4 + k * 0.2, (k % 2) * radius * 0.3)
			_chip.add_child(lump)
	if not rock:
		_build_chip()
	_shadow = MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = radius
	sm.bottom_radius = radius
	sm.height = 0.02
	_shadow.mesh = sm
	_shadow_mat = Weapons.flat_material(Color(0, 0, 0), 0.0)
	_shadow.material_override = _shadow_mat
	_shadow.position.y = 0.04
	add_child(_shadow)


func _build_chip() -> void:
	var body := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = 0.8
	cm.radial_segments = 24
	body.mesh = cm
	body.material_override = Weapons.lit(color, 0.4)
	_chip.add_child(body)
	for i in 8:
		var a := TAU * i / 8.0
		var notch := MeshInstance3D.new()
		var nm := BoxMesh.new()
		nm.size = Vector3(0.9, 0.84, 0.5)
		notch.mesh = nm
		notch.material_override = Weapons.lit(Color(0.95, 0.95, 0.92), 0.4)
		notch.transform = Transform3D(Basis(Vector3.UP, -a), Vector3(cos(a), 0, sin(a)) * (radius - 0.2))
		_chip.add_child(notch)
	var face := MeshInstance3D.new()
	var fm := CylinderMesh.new()
	fm.top_radius = radius * 0.6
	fm.bottom_radius = radius * 0.6
	fm.height = 0.82
	face.mesh = fm
	face.material_override = Weapons.lit(Color(0.95, 0.85, 0.4), 0.3)
	_chip.add_child(face)


## "up", "warn", "fall", "lie", "rise"
func state_at(t: float) -> String:
	var u := fposmod(t, period)
	var up := period - warn - FALL - lie - RISE
	if u < up:
		return "up"
	u -= up
	if u < warn:
		return "warn"
	u -= warn
	if u < FALL:
		return "fall"
	u -= FALL
	if u < lie:
		return "lie"
	return "rise"


func danger_at(p: Vector3, ahead: float) -> bool:
	if Vector2(p.x - global_position.x, p.z - global_position.z).length() > radius + 2.2:
		return false
	for dt: float in [0.0, 0.3, 0.6]:
		var s := state_at(_t + ahead + dt)
		if s == "fall" or s == "lie":
			return true
	return false


func pass_offset(_wide: bool) -> float:
	return radius + 1.8 if side_hint != 0.0 else -1.0


func pass_side() -> float:
	return side_hint


func _physics_process(delta: float) -> void:
	_t += delta
	var st := state_at(_t)
	var u := fposmod(_t, period)
	var up := period - warn - FALL - lie - RISE
	var y := drop_height
	match st:
		"warn":
			var k := (u - up) / warn
			y = drop_height - k * 1.0
			_chip.rotation.y += delta * 6.0
			_shadow_mat.albedo_color.a = 0.15 + 0.4 * k
			_shadow.scale = Vector3.ONE * (1.6 - 0.6 * k)
		"fall":
			var k := (u - up - warn) / FALL
			y = lerpf(drop_height - 1.0, 0.4, k * k)
			_shadow_mat.albedo_color.a = 0.6
		"lie":
			y = 0.4
		"rise":
			var k := (u - up - warn - FALL - lie) / RISE
			y = lerpf(0.4, drop_height, smoothstep(0.0, 1.0, k))
			_shadow_mat.albedo_color.a = 0.4 * (1.0 - k)
		_:
			_shadow_mat.albedo_color.a = 0.0
			_shadow.scale = Vector3.ONE
	_chip.position.y = y
	if st != _was:
		if st == "lie" and _player_near(60.0):
			Weapons.play_at(self, global_position, "land", 2.0)
		if st == "fall":
			_hit.clear()
		_was = st
	if st == "fall" or st == "lie":
		for c in Weapons.cars(get_tree()):
			var car := c as RCCar
			if _hit.has(car):
				continue
			var dv := car.global_position - global_position
			if dv.y < y + 1.0 and Vector2(dv.x, dv.z).length() < radius + 0.6:
				_hit[car] = true
				car.take_hit()


func _player_near(dist: float) -> bool:
	for c in Weapons.cars(get_tree()):
		if not (c as RCCar).bot and (c as Node3D).global_position.distance_to(global_position) < dist:
			return true
	return false
