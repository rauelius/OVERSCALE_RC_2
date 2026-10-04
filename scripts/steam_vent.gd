class_name SteamVent
extends Node3D
## A volcanic steam vent beside (or in) the road. Mostly quiet; it wisps and
## hisses for a second, then blasts a column of steam. Drive through the
## blast and it bumps the car up and costs a little grip and speed.

@export var radius := 2.6
@export var quiet_min := 3.0
@export var quiet_max := 7.0
@export var warn_time := 1.0
@export var blast_time := 1.5

enum { QUIET, WARN, BLAST }
var _state := QUIET
var _t := 0.0
var _wait := 3.0
var _wisp: CPUParticles3D
var _column: CPUParticles3D
var _glow: MeshInstance3D
var _hit := {}


func _ready() -> void:
	_wait = randf_range(0.5, quiet_max)
	# A cracked, faintly glowing hole.
	var rim := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = radius * 0.35
	t.outer_radius = radius * 0.7
	rim.mesh = t
	rim.scale = Vector3(1, 0.4, 1)
	rim.material_override = Weapons.lit(Color(0.25, 0.22, 0.2), 1.0)
	add_child(rim)
	_glow = MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = radius * 0.4
	disc.bottom_radius = radius * 0.4
	disc.height = 0.04
	_glow.mesh = disc
	_glow.position.y = 0.05
	_glow.material_override = Weapons.lit(Color(1.0, 0.4, 0.1), 0.8, 1.5)
	add_child(_glow)
	_wisp = Weapons.puffs(Color(0.9, 0.9, 0.92), 10, 1.2, 0.35)
	_wisp.direction = Vector3.UP
	_wisp.spread = 15.0
	_wisp.initial_velocity_min = 1.0
	_wisp.initial_velocity_max = 2.0
	_wisp.gravity = Vector3(0, 1, 0)
	add_child(_wisp)
	_column = Weapons.puffs(Color(0.95, 0.95, 0.97), 60, 1.4, 0.9)
	_column.direction = Vector3.UP
	_column.spread = 12.0
	_column.initial_velocity_min = 9.0
	_column.initial_velocity_max = 15.0
	_column.gravity = Vector3(0, 2, 0)
	add_child(_column)


func _physics_process(delta: float) -> void:
	_t += delta
	var busy := 1.0 + 0.4 * (Weapons.race_lap(get_tree()) - 1)
	match _state:
		QUIET:
			_wait -= delta * busy
			if _wait <= 0.0:
				_state = WARN
				_t = 0.0
				_wisp.emitting = true
				if _player_near(50.0):
					Weapons.play_at(self, global_position, "hiss", -10.0)
		WARN:
			if _t >= warn_time:
				_state = BLAST
				_t = 0.0
				_wisp.emitting = false
				_column.emitting = true
				_hit.clear()
		BLAST:
			for c in Weapons.cars(get_tree()):
				var car := c as RCCar
				if _hit.has(car):
					continue
				var rel := car.global_position - global_position
				if Vector2(rel.x, rel.z).length() < radius and rel.y < 6.0:
					_hit[car] = true
					car.velocity += Vector3.UP * 9.0
					car.speed *= 0.9
					car.slip()
			if _t >= blast_time:
				_state = QUIET
				_t = 0.0
				_column.emitting = false
				_wait = randf_range(quiet_min, quiet_max)
	var glow_k := 1.0 if _state == BLAST else (0.6 if _state == WARN else 0.25)
	(_glow.material_override as StandardMaterial3D).emission_energy_multiplier = 0.5 + glow_k * 2.0 + 0.3 * sin(_t * 8.0)


func _player_near(dist: float) -> bool:
	for c in Weapons.cars(get_tree()):
		if not (c as RCCar).bot and (c as Node3D).global_position.distance_to(global_position) < dist:
			return true
	return false
