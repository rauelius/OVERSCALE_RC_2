class_name PinballRun
extends Node3D
## Giant steel pinballs rolling across the playfield. Each lane is a fixed
## channel (world points, already at the surface height); the balls take
## the lanes in a set order, so it looks chaotic but you can learn where
## they usually go. Before each ball the kicker lamp at its lane flashes
## and clunks; the ball rumbles as it rolls and throws a hard shadow.
## Get hit and you spin out.
##
## The node sits where the lanes cross the road (the AI looks here).

@export var lanes: Array = []          ## Array of PackedVector3Array
@export var order := PackedInt32Array([0, 1, 0, 2, 1])
@export var radius := 2.0
@export var speed := 18.0
@export var gap := 2.2                 ## quiet time before each warning
@export var warn := 1.1
@export var phase := 0.0
## Asteroids instead of steel balls (the Wadsworth's void).
@export var rock := false

var _t := 0.0
var _slots: Array = []   # {lane, start, roll_from, end, len}
var _cycle := 1.0
var _ball: Node3D
var _shadow: MeshInstance3D
var _roll: AudioStreamPlayer3D
var _lamps: Array[MeshInstance3D] = []
var _lamp_on: StandardMaterial3D
var _lamp_off: StandardMaterial3D
var _hit := {}
var _last_slot := -1
var _warned := -1


func _ready() -> void:
	add_to_group("timed_hazards")
	var t := 0.0
	for j in order.size():
		var lane: PackedVector3Array = lanes[order[j] % lanes.size()]
		var l := _length(lane)
		var s := {"lane": order[j] % lanes.size(), "start": t, "roll_from": t + gap + warn, "len": l}
		t += gap + warn + l / speed
		s.end = t
		_slots.append(s)
	_cycle = maxf(t, 0.1)
	_t = phase * _cycle
	var steel := Weapons.lit(Color(0.85, 0.86, 0.9), 0.08)
	steel.metallic = 1.0
	if rock:
		steel = Weapons.lit(Color(0.42, 0.38, 0.36), 0.95)
	_ball = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = radius
	sm.height = radius * 2.0
	sm.radial_segments = 20
	sm.rings = 10
	(_ball as MeshInstance3D).mesh = sm
	(_ball as MeshInstance3D).material_override = steel
	add_child(_ball)
	_ball.visible = false
	_shadow = MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = radius * 1.1
	pm.bottom_radius = radius * 1.1
	pm.height = 0.04
	_shadow.mesh = pm
	_shadow.material_override = Weapons.flat_material(Color(0.0, 0.0, 0.0), 0.55)
	add_child(_shadow)
	_shadow.visible = false
	_roll = AudioStreamPlayer3D.new()
	var path := "res://assets/sfx/pinball_roll_loop.wav"
	if ResourceLoader.exists(path):
		_roll.stream = load(path)
	_roll.bus = "SFX"
	_roll.unit_size = 14.0
	_roll.max_distance = 90.0
	_ball.add_child(_roll)
	_lamp_off = Weapons.lit(Color(0.3, 0.1, 0.05), 0.5)
	_lamp_on = Weapons.lit(Color(1.0, 0.35, 0.1), 0.4, 5.0)
	for lane in lanes:
		var pts: PackedVector3Array = lane
		var lamp := MeshInstance3D.new()
		var lm := CylinderMesh.new()
		lm.top_radius = 1.4
		lm.bottom_radius = 1.6
		lm.height = 0.5
		lamp.mesh = lm
		lamp.material_override = _lamp_off
		add_child(lamp)
		lamp.global_position = pts[0] + Vector3(0, -radius + 0.25, 0)
		_lamps.append(lamp)


func _length(pts: PackedVector3Array) -> float:
	var l := 0.0
	for i in range(1, pts.size()):
		l += pts[i].distance_to(pts[i - 1])
	return l


func _along(pts: PackedVector3Array, s: float) -> Vector3:
	for i in range(1, pts.size()):
		var seg := pts[i].distance_to(pts[i - 1])
		if s <= seg:
			return pts[i - 1].lerp(pts[i], s / maxf(seg, 0.001))
		s -= seg
	return pts[pts.size() - 1]


## [slot index, phase "gap"/"warn"/"roll", ball position] at a time.
func _state(t: float) -> Array:
	var u := fposmod(t, _cycle)
	for j in _slots.size():
		var s: Dictionary = _slots[j]
		if u < float(s.end):
			if u < float(s.roll_from) - warn:
				return [j, "gap", Vector3.ZERO]
			if u < float(s.roll_from):
				return [j, "warn", Vector3.ZERO]
			var pts: PackedVector3Array = lanes[int(s.lane)]
			return [j, "roll", _along(pts, (u - float(s.roll_from)) * speed)]
	return [0, "gap", Vector3.ZERO]


func danger_at(p: Vector3, ahead: float) -> bool:
	for dt: float in [0.0, 0.3, 0.6, 0.9]:
		var st := _state(_t + ahead + dt)
		if st[1] == "roll":
			var b: Vector3 = st[2]
			if Vector2(b.x - p.x, b.z - p.z).length() < radius + 3.2:
				return true
	return false


func _physics_process(delta: float) -> void:
	_t += delta
	var st := _state(_t)
	var j: int = st[0]
	var s: Dictionary = _slots[j]
	for i in _lamps.size():
		var lit: bool = st[1] == "warn" and i == int(s.lane) and fposmod(_t * 5.0, 1.0) < 0.6
		_lamps[i].material_override = _lamp_on if lit else _lamp_off
	if st[1] == "warn" and _warned != j:
		_warned = j
		var start: Vector3 = (lanes[int(s.lane)] as PackedVector3Array)[0]
		if _player_near(start, 90.0):
			Weapons.play_at(self, start, "hammer_wind", -2.0)
	var rolling: bool = st[1] == "roll"
	if rolling and _last_slot != j:
		_last_slot = j
		_hit.clear()
		if _roll.stream:
			_roll.play()
		var start2: Vector3 = (lanes[int(s.lane)] as PackedVector3Array)[0]
		if _player_near(start2, 90.0):
			Weapons.play_at(self, start2, "flipper", -2.0)
	if not rolling and _roll.playing:
		_roll.stop()
	_ball.visible = rolling
	_shadow.visible = rolling
	if not rolling:
		return
	var b: Vector3 = st[2]
	# Sit on whatever is below (the road or the playfield).
	var q := PhysicsRayQueryParameters3D.create(b + Vector3.UP * 6.0, b + Vector3.DOWN * 10.0)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty() and not (hit.collider is RCCar):
		b.y = (hit.position as Vector3).y + radius
	var prev := _ball.global_position
	_ball.global_position = b
	_shadow.global_position = b + Vector3(0, -radius + 0.06, 0)
	var mv := b - prev
	mv.y = 0.0
	if mv.length() > 0.001 and mv.length() < 5.0:
		_ball.global_rotate(mv.normalized().cross(Vector3.DOWN).normalized(), mv.length() / radius)
	for c in Weapons.cars(get_tree()):
		var car := c as RCCar
		if _hit.has(car):
			continue
		if (car.global_position + Vector3.UP * 0.5).distance_to(b) < radius + 1.1:
			_hit[car] = true
			if car.take_hit():
				car.velocity += mv.normalized() * 8.0 if mv.length() > 0.001 else Vector3.ZERO
			Weapons.play_at(self, b, "rumble", 0.0)


func _player_near(p: Vector3, dist: float) -> bool:
	for c in Weapons.cars(get_tree()):
		if not (c as RCCar).bot and (c as Node3D).global_position.distance_to(p) < dist:
			return true
	return false
