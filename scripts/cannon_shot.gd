class_name CannonShot
extends Node3D
## A cannon firing on a fixed beat at a marked spot (Captain Kidd's): the
## fuse fizzes and the target ring glows first, then the muzzle flashes,
## smoke puffs, and the ball flies a fixed arc to the mark. Caught where it
## lands and you spin out. The node sits at the impact point; `muzzle` is
## where the shot comes from (world space). The cannon itself is scenery.

@export var muzzle := Vector3.ZERO
@export var radius := 2.6
@export var period := 5.0
@export var warn := 1.2
@export var flight := 1.1
@export var phase := 0.0
## Which side of the road (+ = right) the AI should pass it on.
@export var side_hint := 0.0

var _t := 0.0
var _ball: MeshInstance3D
var _ring: MeshInstance3D
var _ring_mat: StandardMaterial3D
var _smoke: CPUParticles3D
var _blast: CPUParticles3D
var _was := ""
var _hit := {}


func _ready() -> void:
	add_to_group("timed_hazards")
	_t = phase * period
	_ball = MeshInstance3D.new()
	var bm := SphereMesh.new()
	bm.radius = 0.7
	bm.height = 1.4
	_ball.mesh = bm
	_ball.material_override = Weapons.lit(Color(0.1, 0.1, 0.1), 0.4)
	_ball.visible = false
	add_child(_ball)
	_ring = MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = radius
	rm.bottom_radius = radius
	rm.height = 0.03
	_ring.mesh = rm
	_ring_mat = Weapons.flat_material(Color(1.0, 0.3, 0.05), 0.0, 2.0)
	_ring.material_override = _ring_mat
	_ring.position.y = 0.06
	add_child(_ring)
	_smoke = Weapons.puffs(Color(0.8, 0.8, 0.8), 20, 1.5, 0.8)
	_smoke.one_shot = true
	_smoke.emitting = false
	_smoke.top_level = true
	add_child(_smoke)
	_blast = Weapons.puffs(Color(0.55, 0.5, 0.42), 24, 1.0, 0.7)
	_blast.initial_velocity_min = 4.0
	_blast.initial_velocity_max = 8.0
	_blast.direction = Vector3.UP
	_blast.spread = 70.0
	_blast.one_shot = true
	_blast.emitting = false
	add_child(_blast)


func _smoke_at_muzzle() -> void:
	_smoke.global_position = muzzle


## "idle", "warn", "flight", "impact"
func state_at(t: float) -> String:
	var u := fposmod(t, period)
	var idle := period - warn - flight - 0.4
	if u < idle:
		return "idle"
	u -= idle
	if u < warn:
		return "warn"
	u -= warn
	if u < flight:
		return "flight"
	return "impact"


func danger_at(p: Vector3, ahead: float) -> bool:
	if Vector2(p.x - global_position.x, p.z - global_position.z).length() > radius + 2.2:
		return false
	for dt: float in [0.0, 0.3, 0.6]:
		var s := state_at(_t + ahead + dt)
		if s == "impact" or (s == "flight" and fposmod(_t + ahead + dt, period) > period - 0.4 - flight * 0.4):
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
	var idle := period - warn - flight - 0.4
	match st:
		"warn":
			var k := (u - idle) / warn
			_ring_mat.albedo_color.a = 0.2 + 0.5 * k * (0.6 + 0.4 * sin(_t * 30.0))
			_ball.visible = false
		"flight":
			var k := (u - idle - warn) / flight
			var start := to_local(muzzle)
			var p := start.lerp(Vector3(0, 0.7, 0), k)
			p.y += sin(PI * k) * maxf(8.0, start.length() * 0.25)
			_ball.position = p
			_ball.visible = true
			_ring_mat.albedo_color.a = 0.8
		"impact":
			_ball.visible = false
			_ring_mat.albedo_color.a = maxf(_ring_mat.albedo_color.a - delta * 2.0, 0.0)
		_:
			_ring_mat.albedo_color.a = 0.0
			_ball.visible = false
	if st != _was:
		match st:
			"flight":
				_smoke_at_muzzle()
				_smoke.restart()
				if _player_near(90.0):
					Weapons.play_at(self, muzzle, "rumble", 2.0)
			"impact":
				_blast.restart()
				_hit.clear()
				if _player_near(70.0):
					Weapons.play_at(self, global_position, "land", 3.0)
		_was = st
	if st == "impact":
		for c in Weapons.cars(get_tree()):
			var car := c as RCCar
			if _hit.has(car):
				continue
			var dv := car.global_position - global_position
			if absf(dv.y) < 2.5 and Vector2(dv.x, dv.z).length() < radius + 0.6:
				_hit[car] = true
				car.take_hit()


func _player_near(dist: float) -> bool:
	for c in Weapons.cars(get_tree()):
		if not (c as RCCar).bot and (c as Node3D).global_position.distance_to(global_position) < dist:
			return true
	return false
