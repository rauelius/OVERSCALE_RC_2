extends Node3D
## The Field of Screams' mudslide (Battlesville arena 7): now and then the
## daffodil hill's mud lane lets go. First the top of the lane rumbles:
## dust puffs up and pebbles trickle down it for `warn` seconds while the
## mud heaves up; then the wave (this node's first child) slides down the
## lane (local -Z, `length` long, `width` wide) at `speed`. A car it
## catches takes `damage`, is shoved downhill and bogged in thick mud for a
## moment. The wave sinks back at the bottom; the lane is quiet again for
## `quiet_min`..`quiet_max` seconds.
## Builder: tools/build_battle_daffodil.gd (the node sits at the top of the
## lane on the slope, -Z pointing downhill along it).

@export var length := 70.0
@export var width := 10.0
@export var speed := 13.0
@export var quiet_min := 14.0
@export var quiet_max := 22.0
@export var warn := 2.4
@export var damage := 16.0
@export var knock := 11.0

var _state := 0          # 0 quiet, 1 warning, 2 sliding, 3 sinking
var _t := 0.0
var _wait := 8.0
var _front := 0.0
var _wave: Node3D
var _dust: CPUParticles3D
var _pebbles: CPUParticles3D
var _spray: CPUParticles3D
var _hit := {}


func _ready() -> void:
	add_to_group("battle_net_sync")
	_rng.randomize()
	_wait = _rng.randf_range(6.0, quiet_max)
	_wave = get_child(0) as Node3D if get_child_count() > 0 else null
	if _wave:
		_wave.visible = false
	_dust = Weapons.puffs(Color(0.42, 0.33, 0.24, 0.55), 30, 1.6, 1.4)
	_dust.direction = Vector3.UP
	_dust.gravity = Vector3(0, 1.2, 0)
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(width * 0.5, 0.3, 2.0)
	_dust.position = Vector3(0, 0.5, -1.5)
	add_child(_dust)
	_pebbles = Weapons.puffs(Color(0.3, 0.24, 0.18), 24, 1.4, 0.22)
	_pebbles.direction = Vector3(0, 0.2, -1)
	_pebbles.spread = 25.0
	_pebbles.initial_velocity_min = 4.0
	_pebbles.initial_velocity_max = 8.0
	_pebbles.gravity = Vector3(0, -9, 0)
	_pebbles.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_pebbles.emission_box_extents = Vector3(width * 0.4, 0.2, 1.0)
	_pebbles.position = Vector3(0, 0.6, -2.0)
	add_child(_pebbles)
	_spray = Weapons.puffs(Color(0.33, 0.24, 0.15, 0.8), 30, 0.7, 0.6)
	_spray.direction = Vector3(0, 1, 0.4)
	_spray.spread = 40.0
	_spray.initial_velocity_min = 3.0
	_spray.initial_velocity_max = 6.0
	_spray.gravity = Vector3(0, -10, 0)
	_spray.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_spray.emission_box_extents = Vector3(width * 0.5, 0.3, 0.5)
	add_child(_spray)
	for p in [_dust, _pebbles, _spray]:
		(p as CPUParticles3D).emitting = false


## (Online, Nov 8) Its quiet spells from the host's seed, from the match's
## start, so it goes off at the same moments on every computer
## (BattleManager.hazards_hold, group battle_net_sync).
var _rng := RandomNumberGenerator.new()

func net_sync(seed: int) -> void:
	_rng.seed = hash([seed, str(get_path())])
	_state = 0
	_t = 0.0
	_wait = _rng.randf_range(6.0, quiet_max)


func _physics_process(delta: float) -> void:
	if BattleManager.hazards_hold:
		return
	_t += delta
	match _state:
		0:
			if _t >= _wait:
				_state = 1
				_t = 0.0
				_dust.emitting = true
				_pebbles.emitting = true
				Weapons.play_at(self, global_position + Vector3.UP, "rumble", 6.0)
				if _wave:
					_wave.visible = true
					_wave.position = Vector3(0, -1.6, 0)
		1:
			# The tell: the mud heaves up at the top of the lane.
			if _wave:
				_wave.position = Vector3(randf_range(-0.1, 0.1), lerpf(-1.6, 0.0, minf(_t / warn, 1.0)), 0)
			if _t >= warn:
				_state = 2
				_t = 0.0
				_front = 0.0
				_hit.clear()
				_pebbles.emitting = false
				_spray.emitting = true
				Weapons.play_at(self, global_position + Vector3.UP, "mud_squelch", 6.0)
		2:
			_front = minf(_front + speed * delta, length)
			if _wave:
				_wave.position = Vector3(0, 0, -_front)
			_spray.position = Vector3(0, 0.6, -_front + 1.0)
			if _t > 0.6:
				_dust.emitting = false
			_hits()
			if _front >= length:
				_state = 3
				_t = 0.0
				_spray.emitting = false
		3:
			if _wave:
				_wave.position = Vector3(0, lerpf(0.0, -2.0, minf(_t / 0.8, 1.0)), -length)
			if _t >= 0.8:
				if _wave:
					_wave.visible = false
				_state = 0
				_t = 0.0
				_wait = _rng.randf_range(quiet_min, quiet_max)


func _hits() -> void:
	var inv := global_transform.affine_inverse()
	var down := -global_basis.z.normalized()
	for c in get_tree().get_nodes_in_group("battle_cars"):
		var car := c as Node3D
		if _hit.has(car) or not BattleFX.is_alive(car):
			continue
		var lp := inv * car.global_position
		if absf(lp.x) > width * 0.5 + 0.8 or lp.y < -2.0 or lp.y > 3.5:
			continue
		if lp.z > -_front + 2.5 or lp.z < -_front - 3.0:
			continue
		_hit[car] = true
		var push := (Vector3(down.x, 0, down.z).normalized() + Vector3.UP * 0.35) * knock
		BattleFX.hurt(car, damage, null, push, "hazard")
		if "mud_until" in car:
			car.set("mud_until", Time.get_ticks_msec() + 1600)
		Weapons.play_at(self, car.global_position, "mud_squelch", 2.0)
