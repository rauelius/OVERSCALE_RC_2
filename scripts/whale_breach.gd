class_name WhaleBreach
extends Node3D
## A huge whale leaps out of the river, arcs right over the road and
## comes down in the cove on the far side: a wonder, never a weapon (it
## doesn't touch anyone). Before it breaks the surface the water boils and
## goes quiet; its shadow crosses the road; it lands in a tower of spray
## with a rainbow mist hanging after. On a steady cycle.

@export var from := Vector3.ZERO     ## where it leaves the water
@export var to := Vector3.ZERO       ## where it comes down
@export var peak := 30.0             ## height of the arc above the water
@export var flight := 2.6
@export var period := 26.0
@export var phase := 0.4

var _t := 0.0
var _whale: Node3D
var _shadow: MeshInstance3D
var _boil: CPUParticles3D
var _splash_a: CPUParticles3D
var _splash_b: CPUParticles3D
var _mist: MeshInstance3D
var _mist_mat: StandardMaterial3D
var _was := ""


func _ready() -> void:
	_t = phase * period
	_whale = get_node_or_null("Whale") as Node3D
	_shadow = MeshInstance3D.new()
	var sm := CylinderMesh.new()
	sm.top_radius = 6.0
	sm.bottom_radius = 6.0
	sm.height = 0.04
	_shadow.mesh = sm
	_shadow.scale = Vector3(0.6, 1, 2.0)
	_shadow.material_override = Weapons.flat_material(Color(0, 0, 0), 0.0)
	add_child(_shadow)
	_boil = _spray(40, 1.5, 4.0, 0.6)
	_splash_a = _spray(80, 1.6, 16.0, 1.4)
	_splash_b = _spray(120, 2.0, 22.0, 1.8)
	_mist = MeshInstance3D.new()
	var mm := SphereMesh.new()
	mm.radius = 14.0
	mm.height = 16.0
	_mist.mesh = mm
	_mist_mat = Weapons.flat_material(Color(1.0, 0.9, 0.95), 0.0)
	_mist.material_override = _mist_mat
	add_child(_mist)
	_mist.global_position = to + Vector3(0, 6, 0)
	if _whale:
		_whale.visible = false


func _spray(n: int, life: float, speed: float, size: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.amount = n
	p.lifetime = life
	p.explosiveness = 0.85
	p.direction = Vector3.UP
	p.spread = 25.0
	p.initial_velocity_min = speed * 0.6
	p.initial_velocity_max = speed
	p.gravity = Vector3(0, -18, 0)
	p.scale_amount_min = size
	p.scale_amount_max = size * 2.0
	var m := SphereMesh.new()
	m.radius = 0.5
	m.height = 1.0
	m.material = Weapons.flat_material(Color(0.92, 0.97, 1.0), 0.7)
	p.mesh = m
	add_child(p)
	return p


func _arc(k: float) -> Vector3:
	var p := from.lerp(to, k)
	p.y = from.y + sin(k * PI) * peak
	return p


func _process(delta: float) -> void:
	_t += delta
	var u := fposmod(_t, period)
	var warn := 2.0
	var start := period - flight - 4.0
	var st := "wait"
	if u > start - warn and u < start:
		st = "boil"
	elif u >= start and u < start + flight:
		st = "fly"
	elif u >= start + flight and u < start + flight + 4.0:
		st = "after"
	if st != _was:
		if st == "boil":
			_boil.global_position = from
			_boil.restart()
		elif st == "fly":
			_splash_a.global_position = from
			_splash_a.restart()
			Weapons.play_at(self, from, "splash", 6.0)
			Weapons.play_at(self, from, "whale_call", 4.0)
		elif st == "after":
			_splash_b.global_position = to
			_splash_b.restart()
			Weapons.play_at(self, to, "splash", 10.0)
			Weapons.play_at(self, to, "rumble", 0.0)
		_was = st
	if _whale:
		_whale.visible = st == "fly"
	if st == "fly":
		var k := (u - start) / flight
		var p := _arc(k)
		_whale.global_position = p
		var nxt := _arc(minf(k + 0.02, 1.0))
		if k > 0.98:
			nxt = p + (p - _arc(k - 0.02))
		_whale.look_at(nxt, Vector3.UP)
		_whale.rotate_object_local(Vector3.FORWARD, sin(k * PI) * 0.5)
		# The shadow, straight below on the ground/road.
		_shadow.global_position = Vector3(p.x, 2.6, p.z)
		var sa := clampf(1.0 - p.y / (peak * 1.4), 0.15, 0.5)
		(_shadow.material_override as StandardMaterial3D).albedo_color.a = sa
		_shadow.look_at(Vector3(nxt.x, 2.6, nxt.z) + Vector3(0.001, 0, 0), Vector3.UP)
	else:
		(_shadow.material_override as StandardMaterial3D).albedo_color.a = 0.0
	# The mist (with its rainbow tint) after it lands.
	var mist_a := 0.0
	if st == "after":
		mist_a = 0.25 * (1.0 - (u - start - flight) / 4.0)
	_mist_mat.albedo_color = Color.from_hsv(fposmod(_t * 0.2, 1.0), 0.25, 1.0, mist_a)
