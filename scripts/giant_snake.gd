class_name GiantSnake
extends Node3D
## A giant desert snake: a show, not an obstacle (it never touches the cars).
## The RaceManager makes one and calls:
##   rise(spot, face)   - bursts out of the sand at `spot`, rears up, turns to
##                        `face` (the road), hisses, and dives back in
##   leap(from, to)     - jumps out of the sand at `from`, arcs high over the
##                        track and dives in at `to`
##   hop(from, to, over, clear, dur, eggs)
##                      - a quick low hop across the road just ahead of you,
##                        `clear` above the road at `over`, dropping `eggs`
##                        SnakeEggs on the road as it passes (they pop)
## The body is a chain of segments that follow the head's path, so it moves
## like a snake: wherever the head went, the body goes.

@export var segments := 46
@export var spacing := 3.0
@export var head_radius := 4.2
@export var ground_y := -12.0

signal finished

var _head: Node3D
var _jaw: Node3D
var _tongue: Node3D
var _body: Array[MeshInstance3D] = []
var _trail: Array[Vector3] = []   # where the head has been, newest first
var _path: Callable               # t (seconds) -> head position
var _look: Callable               # t -> point the head looks at
var _duration := 0.0
var _t := 0.0
var _hiss_at := -1.0
var _hissed := false
var _mouth := 0.0                 # 0 closed .. 1 wide open
var _dust_in: CPUParticles3D
var _dust_out: CPUParticles3D
var _was_above := false

const TAN := Color(0.8, 0.64, 0.38)
const BROWN := Color(0.42, 0.27, 0.13)
const BELLY := Color(0.9, 0.82, 0.62)


func _ready() -> void:
	for i in segments:
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		var k := float(i) / segments
		var r := head_radius * (0.95 if k < 0.6 else lerpf(0.95, 0.25, (k - 0.6) / 0.4))
		s.radius = r
		s.height = r * 2.0
		s.radial_segments = 16
		s.rings = 8
		m.mesh = s
		m.material_override = _mat(BROWN if (i / 2) % 3 == 0 else TAN)
		m.visible = false
		add_child(m)
		_body.append(m)
	_build_head()
	_dust_in = _dust()
	_dust_out = _dust()
	visible = false


func _build_head() -> void:
	_head = Node3D.new()
	add_child(_head)
	var r := head_radius
	var skull := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = r * 1.15
	s.height = r * 1.6
	skull.mesh = s
	skull.scale = Vector3(1.05, 0.85, 1.35)   # long snake head (points -Z)
	skull.position = Vector3(0, r * 0.15, -r * 0.6)
	skull.material_override = _mat(TAN)
	_head.add_child(skull)
	# Lower jaw on a hinge at the back of the head.
	_jaw = Node3D.new()
	_jaw.position = Vector3(0, -r * 0.2, r * 0.1)
	_head.add_child(_jaw)
	var jaw_mesh := MeshInstance3D.new()
	var js := SphereMesh.new()
	js.radius = r * 1.0
	js.height = r * 0.9
	jaw_mesh.mesh = js
	jaw_mesh.scale = Vector3(0.95, 0.5, 1.4)
	jaw_mesh.position = Vector3(0, -r * 0.1, -r * 0.75)
	jaw_mesh.material_override = _mat(BELLY)
	_jaw.add_child(jaw_mesh)
	var mouth := MeshInstance3D.new()
	var ms := SphereMesh.new()
	ms.radius = r * 0.8
	ms.height = r * 0.5
	mouth.mesh = ms
	mouth.scale = Vector3(0.9, 0.4, 1.3)
	mouth.position = Vector3(0, r * 0.05, -r * 0.7)
	mouth.material_override = _mat(Color(0.55, 0.12, 0.15))
	_jaw.add_child(mouth)
	# Eyes.
	for side: float in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var es := SphereMesh.new()
		es.radius = r * 0.3
		es.height = r * 0.6
		eye.mesh = es
		eye.position = Vector3(side * r * 0.78, r * 0.6, -r * 1.0)
		eye.material_override = _mat(Color(0.95, 0.8, 0.2), 0.6)
		_head.add_child(eye)
		var pupil := MeshInstance3D.new()
		var ps := SphereMesh.new()
		ps.radius = r * 0.1
		ps.height = r * 0.5
		pupil.mesh = ps
		pupil.position = eye.position + Vector3(side * r * 0.22, 0, -r * 0.1)
		pupil.material_override = _mat(Color(0.05, 0.03, 0.02))
		_head.add_child(pupil)
	# Forked tongue: flicks out while hissing.
	_tongue = Node3D.new()
	_tongue.position = Vector3(0, 0, -r * 2.0)
	_head.add_child(_tongue)
	for side: float in [-1.0, 1.0]:
		var fork := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = r * 0.03
		c.bottom_radius = r * 0.05
		c.height = r * 1.1
		fork.mesh = c
		fork.rotation_degrees = Vector3(-90, side * 14.0, 0)
		fork.position = Vector3(side * r * 0.1, 0, -r * 0.5)
		fork.material_override = _mat(Color(0.75, 0.1, 0.15))
		_tongue.add_child(fork)
	_tongue.scale = Vector3.ONE * 0.01


func rise(spot: Vector3, face: Vector3) -> void:
	# Bursts out of the sand further out, rears up in a curve toward the road,
	# sways, hisses at the cars, then dives back in away from the road.
	var to_face := face - spot
	to_face.y = 0.0
	to_face = to_face.normalized()
	var side := to_face.cross(Vector3.UP).normalized()
	var out := Vector3(spot.x, ground_y - 6.0, spot.z) - to_face * 26.0
	var top := 44.0
	var dur := 8.0
	var path := func(t: float) -> Vector3:
		var k := t / dur
		if k < 0.38:   # burst up, curling in toward the road
			var a := smoothstep(0.0, 0.38, k)
			return out + Vector3.UP * top * sin(a * PI * 0.5) + to_face * 26.0 * a * a + side * 7.0 * sin(a * PI)
		if k < 0.72:   # reared up, swaying, looking at the cars
			var b := (k - 0.38) / 0.34
			return out + to_face * (26.0 + 4.0 * sin(b * PI)) + Vector3.UP * (top + 3.0 * sin(b * TAU)) + side * 5.0 * sin(b * TAU)
		var c := smoothstep(0.72, 1.0, k)   # arch over and dive back in, away from the road
		var q := out + to_face * 26.0
		return q - to_face * 40.0 * c + Vector3.UP * (top + 10.0 * sin(c * PI) - (top + 20.0) * c * c)
	var look := func(t: float) -> Vector3:
		if t < dur * 0.72:
			return face
		return _head.global_position + Vector3.DOWN * 12.0 - to_face * 10.0
	_start(dur, path, look)
	_hiss_at = dur * 0.45


func leap(from: Vector3, to: Vector3) -> void:
	var a := Vector3(from.x, ground_y - 8.0, from.z)
	var b := Vector3(to.x, ground_y - 8.0, to.z)
	var apex := 48.0 + maxf(from.y, to.y) - ground_y
	var dur := 4.2
	var path := func(t: float) -> Vector3:
		var k := t / dur
		var p := a.lerp(b, k)
		p.y = lerpf(a.y, b.y, k) + 4.0 * apex * k * (1.0 - k)
		return p
	var look := func(t: float) -> Vector3:
		return path.call(minf(t + 0.25, dur))
	_start(dur, path, look)
	_hiss_at = dur * 0.45


func hop(from: Vector3, to: Vector3, over: Vector3, clear: float, dur: float, eggs: int) -> void:
	ground_y = minf(from.y, to.y)
	var a := from + Vector3.DOWN * 7.0
	var b := to + Vector3.DOWN * 7.0
	var top := over.y + clear
	var h := top - lerpf(a.y, b.y, 0.5)
	var path := func(t: float) -> Vector3:
		var k := t / dur
		var p := a.lerp(b, k)
		p.y = lerpf(a.y, b.y, k) + 4.0 * h * k * (1.0 - k)
		return p
	var look := func(t: float) -> Vector3:
		return path.call(minf(t + 0.2, dur)) + Vector3.DOWN * 0.5
	_start(dur, path, look)
	_hiss_at = dur * 0.3
	# Eggs fall from it while it's over the road.
	_egg_times.clear()
	for i in eggs:
		_egg_times.append(dur * lerpf(0.32, 0.68, (float(i) + 0.5) / eggs))
	# Smaller sand bursts than the big show: they'd hide the road.
	for d in [_dust_in, _dust_out]:
		d.amount = 26
		d.scale_amount_min = 0.8
		d.scale_amount_max = 1.8
		d.initial_velocity_max = 12.0


var _egg_times: Array[float] = []


func _drop_eggs() -> void:
	while not _egg_times.is_empty() and _t >= _egg_times[0]:
		_egg_times.pop_front()
		var egg := SnakeEgg.new()
		get_parent().add_child(egg)
		var p: Vector3 = _path.call(_t)
		var q: Vector3 = _path.call(_t + 0.05)
		egg.global_position = p + Vector3.DOWN * head_radius * 0.8
		egg.velocity = (q - p) / 0.05 * 0.2 + Vector3.DOWN * 3.0


func _start(duration: float, path: Callable, look: Callable) -> void:
	_path = path
	_look = look
	_duration = duration
	_t = 0.0
	_hissed = false
	_trail.clear()
	var p0: Vector3 = path.call(0.0)
	for i in segments * 6:
		_trail.append(p0 + Vector3.DOWN * i * 0.5)
	visible = true
	Weapons.play_at(self, Vector3(p0.x, ground_y, p0.z), "rumble", 4.0)


func _process(delta: float) -> void:
	if not visible or not _path.is_valid():
		return
	_t += delta
	if _t > _duration + 3.0:
		visible = false
		finished.emit()
		queue_free()
		return
	var head_pos: Vector3 = _path.call(minf(_t, _duration))
	if not _egg_times.is_empty():
		_drop_eggs()
	if _t > _duration:
		head_pos += Vector3.DOWN * (_t - _duration) * 25.0   # keep going down, out of sight
	_trail.push_front(head_pos)
	if _trail.size() > segments * 12:
		_trail.resize(segments * 12)
	_head.global_position = head_pos
	var look_at_pt: Vector3 = _look.call(minf(_t, _duration))
	if look_at_pt.distance_to(head_pos) > 0.5:
		var up := Vector3.UP if absf((look_at_pt - head_pos).normalized().y) < 0.95 else Vector3.FORWARD
		_head.look_at(look_at_pt, up)
	# Body segments along the trail, `spacing` apart.
	var dist := 0.0
	var idx := 0
	for i in _body.size():
		var want := (i + 1) * spacing
		while idx < _trail.size() - 1 and dist + _trail[idx].distance_to(_trail[idx + 1]) < want:
			dist += _trail[idx].distance_to(_trail[idx + 1])
			idx += 1
		var p := _trail[mini(idx, _trail.size() - 1)]
		_body[i].global_position = p
		_body[i].visible = p.y > ground_y - head_radius
	# Hiss: mouth opens, tongue flicks.
	if _hiss_at >= 0.0 and _t >= _hiss_at and not _hissed:
		_hissed = true
		Weapons.play_at(self, head_pos, "hiss", 6.0)
	var hissing := _hissed and _t < _hiss_at + 1.6
	_mouth = move_toward(_mouth, 1.0 if hissing else 0.0, delta * 4.0)
	_jaw.rotation.x = deg_to_rad(38.0) * _mouth
	var flick := (0.6 + 0.4 * sin(_t * 30.0)) if hissing else 0.0
	_tongue.scale = Vector3.ONE * maxf(flick * _mouth, 0.01)
	# Sand bursts where it breaks the surface.
	var above := head_pos.y > ground_y
	if above != _was_above:
		var d := _dust_out if above else _dust_in
		d.global_position = Vector3(head_pos.x, ground_y + 0.5, head_pos.z)
		d.restart()
		d.emitting = true
	_was_above = above


func _dust() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.85
	p.amount = 60
	p.lifetime = 2.2
	p.direction = Vector3.UP
	p.spread = 55.0
	p.initial_velocity_min = 8.0
	p.initial_velocity_max = 20.0
	p.gravity = Vector3(0, -14, 0)
	p.scale_amount_min = 1.5
	p.scale_amount_max = 4.0
	var s := SphereMesh.new()
	s.radius = 0.6
	s.height = 1.2
	p.mesh = s
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.86, 0.7, 0.48, 0.85)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.roughness = 1.0
	s.material = m
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0.9))
	ramp.set_color(1, Color(1, 1, 1, 0.0))
	p.color_ramp = ramp
	add_child(p)
	return p


func _mat(color: Color, emit := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.6
	if emit > 0.0:
		m.emission_enabled = true
		m.emission = color
		m.emission_energy_multiplier = emit
	return m
