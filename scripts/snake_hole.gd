class_name SnakeHole
extends Node3D
## A snake hole in the road. Every few seconds the hole rattles (a warning),
## then a snake tail whips up out of it and sweeps across, spinning out any
## car it catches (a shield blocks it). The RaceManager places fields of
## these (see snake_fields there).

## Seconds between strikes (random in this range).
@export var wait_min := 2.5
@export var wait_max := 6.5
## Warning time before the tail comes out.
@export var rattle_time := 0.7
@export var strike_time := 0.9
@export var tail_length := 3.8

enum { HIDDEN, RATTLE, STRIKE, RETRACT }
var _state := HIDDEN
var _t := 0.0
var _wait := 3.0
var _sweep_dir := 1.0
var _tail: Node3D            # pivot at the hole
var _segments: Array[Node3D] = []
var _dust: CPUParticles3D
var _hit_this_strike := {}

const SAND := Color(0.78, 0.6, 0.38)
const DARK := Color(0.16, 0.1, 0.06)
const SCALE_A := Color(0.55, 0.42, 0.2)
const SCALE_B := Color(0.32, 0.22, 0.1)


func _ready() -> void:
	_wait = randf_range(0.5, wait_max)
	# Sand spilled around where it broke through the road.
	var patch := MeshInstance3D.new()
	var pd := CylinderMesh.new()
	pd.top_radius = 1.9
	pd.bottom_radius = 1.9
	pd.height = 0.02
	pd.radial_segments = 14
	patch.mesh = pd
	patch.position.y = 0.01
	patch.scale = Vector3(1.0, 1.0, 0.8)
	patch.rotation.y = randf() * TAU
	patch.material_override = _mat(SAND.darkened(0.08))
	add_child(patch)
	# The hole: a dark opening with a little raised rim of sand.
	var rim := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.55
	torus.outer_radius = 0.95
	torus.rings = 16
	torus.ring_segments = 8
	rim.mesh = torus
	rim.scale = Vector3(1.0, 0.35, 1.0)
	rim.material_override = _mat(SAND)
	add_child(rim)
	var hole := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.6
	disc.bottom_radius = 0.6
	disc.height = 0.02
	hole.mesh = disc
	hole.position.y = 0.02
	hole.material_override = _mat(DARK)
	add_child(hole)

	# The tail: segments that taper to a rattle, each bending a bit more.
	_tail = Node3D.new()
	add_child(_tail)
	var parent: Node3D = _tail
	var n := 6
	var seg_len := tail_length / n
	for i in n:
		var pivot := Node3D.new()
		pivot.position = Vector3(0, 0.0 if i == 0 else seg_len, 0)
		parent.add_child(pivot)
		var m := MeshInstance3D.new()
		var c := CylinderMesh.new()
		var r0 := lerpf(0.5, 0.14, float(i) / n)
		c.bottom_radius = r0
		c.top_radius = lerpf(0.5, 0.14, float(i + 1) / n)
		c.height = seg_len * 1.05
		c.radial_segments = 10
		m.mesh = c
		m.position.y = seg_len * 0.5
		m.material_override = _mat(SCALE_A if i % 2 == 0 else SCALE_B)
		pivot.add_child(m)
		_segments.append(pivot)
		parent = pivot
	# The rattle on the tip: three beads.
	for k in 3:
		var bead := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.17 - k * 0.025
		s.height = s.radius * 2.4
		bead.mesh = s
		bead.position.y = seg_len + 0.12 + k * 0.2
		bead.material_override = _mat(Color(0.85, 0.75, 0.55))
		parent.add_child(bead)
	_tail.visible = false

	_dust = CPUParticles3D.new()
	_dust.emitting = false
	_dust.amount = 24
	_dust.lifetime = 0.6
	_dust.one_shot = false
	_dust.direction = Vector3.UP
	_dust.spread = 60.0
	_dust.initial_velocity_min = 1.5
	_dust.initial_velocity_max = 3.5
	_dust.gravity = Vector3(0, -4, 0)
	var q := SphereMesh.new()
	q.radius = 0.12
	q.height = 0.24
	_dust.mesh = q
	var dm := _mat(SAND)
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.vertex_color_use_as_albedo = true
	q.material = dm
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0.9))
	ramp.set_color(1, Color(1, 1, 1, 0.0))
	_dust.color_ramp = ramp
	add_child(_dust)


func _physics_process(delta: float) -> void:
	_t += delta
	match _state:
		HIDDEN:
			if _t >= _wait:
				_go(RATTLE)
				_dust.emitting = true
				if _player_near(45.0):
					Weapons.play_at(self, global_position, "rattle", -6.0)
		RATTLE:
			# The very tip pokes out and shakes.
			_tail.visible = true
			_pose(0.18 + 0.05 * sin(_t * 60.0), 0.0, 0.0)
			if _t >= rattle_time:
				_go(STRIKE)
				_sweep_dir = 1.0 if randf() < 0.5 else -1.0
				_hit_this_strike.clear()
				_dust.emitting = false
		STRIKE:
			var k := _t / strike_time
			var rise := clampf(k / 0.25, 0.0, 1.0)
			# Up, then whip across: from one side, over the top, down the other.
			var sweep := lerpf(-1.0, 1.0, smoothstep(0.15, 0.9, k)) * _sweep_dir
			_pose(rise, sweep, k)
			_check_hits()
			if _t >= strike_time:
				_go(RETRACT)
		RETRACT:
			var k := 1.0 - _t / 0.4
			_pose(maxf(k, 0.0) * 0.8, _sweep_dir * k, 1.0)
			if _t >= 0.4:
				_tail.visible = false
				_go(HIDDEN)
				_wait = randf_range(wait_min, wait_max)


func _go(state: int) -> void:
	_state = state
	_t = 0.0


## rise 0..1 (how far out), sweep -1..1 (lean from one side to the other),
## curl 0..1 (how much the tip curls as it whips).
func _pose(rise: float, sweep: float, curl: float) -> void:
	_tail.scale = Vector3.ONE * maxf(rise, 0.01)
	_tail.rotation = Vector3(0, 0, sweep * deg_to_rad(65.0))
	for i in _segments.size():
		if i == 0:
			continue
		var bend := deg_to_rad(10.0 + 14.0 * curl) * -sweep * (float(i) / _segments.size())
		_segments[i].rotation = Vector3(sin(curl * 9.0 + i) * 0.12, 0, bend)


func _check_hits() -> void:
	if _tail.scale.x < 0.6:
		return
	var base := _tail.global_position
	var tip := (_segments[_segments.size() - 1] as Node3D).to_global(Vector3(0, tail_length / _segments.size(), 0))
	for c in Weapons.cars(get_tree()):
		var car := c as RCCar
		if _hit_this_strike.has(car):
			continue
		var center := car.global_position + car.global_basis.y * 0.45
		var closest := Geometry3D.get_closest_point_to_segment(center, base, tip)
		if closest.distance_to(center) < car.model_length * 0.5:
			_hit_this_strike[car] = true
			Weapons.play_at(self, car.global_position, "zap", -8.0)
			car.take_hit()


func _player_near(dist: float) -> bool:
	for c in Weapons.cars(get_tree()):
		if not (c as RCCar).bot and (c as Node3D).global_position.distance_to(global_position) < dist:
			return true
	return false


func _mat(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.85
	return m
