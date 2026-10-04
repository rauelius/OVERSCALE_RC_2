class_name SwingHammer
extends Node3D
## A huge castle hammer on a chain-hung arm that swings right across the
## road like a pendulum (Gillette Castle's Grand Hall). Heavily telegraphed:
## it stops at the top of each swing, the ratchet clanks and the warning
## lamp on the side it will sweep toward lights up, then it drops through
## the bottom fast. Get hit and you're knocked across the floor.
##
## The node sits at the pivot, above the middle of the road; its -Z axis
## points along the road, so the hammer swings in its local X/Y plane.

@export var arm := 8.0             ## pivot to the middle of the head
@export var swing_deg := 68.0      ## how far out each side it swings
@export var period := 3.4          ## a full there-and-back, seconds
@export var hold := 0.75           ## pause at the top of each swing
@export var phase := 0.0           ## 0..1, to offset hammers in a row
@export var head_size := Vector3(3.2, 2.6, 3.0)
@export var road_half := 8.0       ## half the road width (for the lamps)
## Ruin version: a hanging timber on chains instead of the iron hammer
## (no lamps; the chains creak instead).
@export var timber := false

var _t := 0.0
var _swing: Node3D
var _head: Node3D
var _lamp_l: MeshInstance3D
var _lamp_r: MeshInstance3D
var _lamp_on: StandardMaterial3D
var _lamp_off: StandardMaterial3D
var _hit := {}
var _last_side := 0
var _shadow: MeshInstance3D


func _ready() -> void:
	add_to_group("timed_hazards")
	_t = phase * period
	var iron := Weapons.lit(Color(0.22, 0.21, 0.22), 0.5)
	iron.metallic = 0.6
	var wood := Weapons.lit(Color(0.36, 0.24, 0.14), 0.9)
	var head_mat: Material = Weapons.lit(Color(0.27, 0.19, 0.12), 0.95) if timber else iron
	# The beam it hangs from, spanning the road.
	var beam := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(road_half * 2.0 + 4.0, 1.0, 1.2)
	beam.mesh = bm
	beam.material_override = wood
	beam.position = Vector3(0, 0.9, 0)
	add_child(beam)
	# A gear wheel at the pivot.
	var gear := MeshInstance3D.new()
	var gm := CylinderMesh.new()
	gm.top_radius = 1.3
	gm.bottom_radius = 1.3
	gm.height = 0.5
	gm.radial_segments = 12
	gear.mesh = gm
	gear.material_override = iron
	gear.rotation = Vector3(PI * 0.5, 0, 0)
	gear.name = "Gear"
	add_child(gear)
	_swing = Node3D.new()
	_swing.name = "Swing"
	add_child(_swing)
	var rod := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(0.12, arm, 0.12) if timber else Vector3(0.5, arm, 0.5)
	rod.mesh = rm
	rod.material_override = iron
	rod.position = Vector3(0, -arm * 0.5, 0)
	_swing.add_child(rod)
	_head = Node3D.new()
	_head.name = "Head"
	_head.position = Vector3(0, -arm, 0)
	_swing.add_child(_head)
	var hm := MeshInstance3D.new()
	var hb := CylinderMesh.new()
	hb.top_radius = head_size.y * 0.5
	hb.bottom_radius = head_size.y * 0.5
	hb.height = head_size.x
	hb.radial_segments = 14
	hm.mesh = hb
	if timber:
		var tb := BoxMesh.new()
		tb.size = Vector3(head_size.y * 0.8, head_size.x, head_size.y * 0.8)
		hm.mesh = tb
	hm.material_override = head_mat
	hm.rotation = Vector3(0, 0, PI * 0.5)   # lies across the swing direction
	_head.add_child(hm)
	for s: float in ([] if timber else [-1.0, 1.0]):
		var band := MeshInstance3D.new()
		var bb := CylinderMesh.new()
		bb.top_radius = head_size.y * 0.53
		bb.bottom_radius = head_size.y * 0.53
		bb.height = 0.35
		band.mesh = bb
		band.material_override = Weapons.lit(Color(0.75, 0.55, 0.2), 0.4)
		band.rotation = Vector3(0, 0, PI * 0.5)
		band.position = Vector3(s * head_size.x * 0.4, 0, 0)
		_head.add_child(band)
	# Warning lamps on posts at both road edges.
	_lamp_off = Weapons.lit(Color(0.35, 0.12, 0.05), 0.6)
	_lamp_on = Weapons.lit(Color(1.0, 0.45, 0.1), 0.4, 4.0)
	for s: float in [-1.0, 1.0]:
		var lamp := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.45
		sm.height = 0.9
		lamp.mesh = sm
		lamp.material_override = _lamp_off
		lamp.position = Vector3(s * (road_half + 1.2), 0.3, 0)
		lamp.visible = not timber
		add_child(lamp)
		if s < 0.0:
			_lamp_l = lamp
		else:
			_lamp_r = lamp
	# A dark mark on the floor under the bottom of the swing.
	_shadow = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(head_size.x + 2.0, head_size.z + 1.0)
	_shadow.mesh = pm
	var sh := Weapons.flat_material(Color(0.05, 0.03, 0.02), 0.45)
	_shadow.material_override = sh
	_shadow.position = Vector3(0, -arm - head_size.y * 0.5 + 0.06, 0)
	add_child(_shadow)


## Swing angle (radians) at a time; positive swings toward +X.
func angle_at(t: float) -> float:
	var a := deg_to_rad(swing_deg)
	var half := period * 0.5
	var u := fposmod(t, period)
	var dir := 1.0
	if u >= half:
		u -= half
		dir = -1.0
	if u < hold:
		return -a * dir                       # waiting at the top
	var s := (u - hold) / (half - hold)
	return -a * dir * cos(PI * s)             # through the bottom, fast


func head_at(t: float) -> Vector3:
	var ang := angle_at(t)
	return to_global(Vector3(sin(ang) * arm, -cos(ang) * arm, 0))


## Will the head be near this spot `ahead` seconds from now? (For the AI.)
func danger_at(p: Vector3, ahead: float) -> bool:
	for dt: float in [0.0, 0.25, 0.5]:
		var h := head_at(_t + ahead + dt)
		var low := h.y < global_position.y - arm * 0.75
		var flat := Vector2(h.x - p.x, h.z - p.z).length()
		if low and flat < head_size.x * 0.5 + 2.2:
			return true
	return false


func _physics_process(delta: float) -> void:
	_t += delta
	var ang := angle_at(_t)
	_swing.rotation = Vector3(0, 0, ang)
	var gear := get_node_or_null("Gear") as Node3D
	if gear:
		gear.rotation = Vector3(PI * 0.5, ang * 2.0, 0)
	# Telegraph: while holding at the top, the lamp on the side it's about
	# to sweep toward glows, and the ratchet clanks once.
	var u := fposmod(_t, period * 0.5)
	var holding := u < hold
	var going := 1 if fposmod(_t, period) < period * 0.5 else -1
	_lamp_l.material_override = _lamp_on if holding and going < 0 else _lamp_off
	_lamp_r.material_override = _lamp_on if holding and going > 0 else _lamp_off
	var side := 1 if holding else 0
	if side != _last_side and holding:
		Weapons.play_at(self, global_position, "hammer_wind", -4.0)
	if side != _last_side and not holding:
		Weapons.play_at(self, global_position + Vector3(0, -arm, 0), "hammer_swing", -2.0)
		_hit.clear()
	_last_side = side
	# The shadow darkens as the head comes down.
	var low := clampf(1.0 - absf(ang) / deg_to_rad(swing_deg), 0.0, 1.0)
	_shadow.scale = Vector3.ONE * (0.6 + low * 0.6)
	if holding:
		return
	# Hit anything the head passes through.
	var h := _head.global_position
	var vel_dir := (head_at(_t + 0.02) - head_at(_t)).normalized()
	for c in Weapons.cars(get_tree()):
		var car := c as RCCar
		if _hit.has(car):
			continue
		var dv := car.global_position - h
		if absf(dv.y) < head_size.y * 0.5 + 0.9 and Vector2(dv.x, dv.z).length() < head_size.x * 0.5 + 1.0:
			_hit[car] = true
			car.get_repelled(car.global_position - vel_dir * 3.0)
			car.velocity += Vector3(vel_dir.x, 0, vel_dir.z).normalized() * 10.0
			Weapons.play_at(self, h, "rumble", 2.0)
