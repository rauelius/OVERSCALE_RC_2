extends Node3D
## The Meriden Daffodil Festival's teacup ride (Battlesville arena 7,
## "Field of Screams"). The cups sit still on their turntable (cover you can
## weave between) until the ride wakes up: the bulbs flash, the bell rings
## and the cups creep round for `warn` seconds; then the turntable whirls
## them round for `spin` seconds and a cup that sweeps into a car hits it
## (damage and a shove out of the ride); then it winds down and sleeps.
## Its first child is the turntable (a Node3D the cups hang off: each an
## AnimatableBody3D, its first child the cup's look, which spins on its own
## axis too). `bulbs`: the ride's light material (flashed); an OmniLight3D
## child named "Glow" is flashed with it.
## Builder: tools/build_battle_daffodil.gd.

@export var cup_radius := 2.8
@export var quiet_min := 8.0
@export var quiet_max := 14.0
@export var warn := 2.6
@export var spin := 7.0
@export var top_speed := 1.4      # turntable, radians a second
@export var damage := 14.0
@export var knock := 12.0
@export var bulbs: StandardMaterial3D

var _state := 0                   # 0 quiet, 1 warning, 2 spinning, 3 winding down
var _t := 0.0
var _wait := 5.0
var _w := 0.0
var _table: Node3D
var _cups: Array[Node3D] = []
var _looks: Array[Node3D] = []
var _hit := {}
var _glow: OmniLight3D
var _base_glow := 1.0


func _ready() -> void:
	add_to_group("battle_net_sync")
	_rng.randomize()
	_wait = _rng.randf_range(3.0, quiet_max)
	_table = get_child(0) as Node3D
	if _table:
		for c in _table.get_children():
			if c is Node3D:
				_cups.append(c as Node3D)
				var look: Node3D = null
				for k in c.get_children():
					if k is Node3D and not (k is CollisionShape3D):
						look = k as Node3D
						break
				_looks.append(look)
	_glow = get_node_or_null("Glow") as OmniLight3D
	if _glow:
		_base_glow = _glow.light_energy


## (Online, Nov 8) Its quiet spells from the host's seed, from the match's
## start, so it goes off at the same moments on every computer
## (BattleManager.hazards_hold, group battle_net_sync).
var _rng := RandomNumberGenerator.new()

func net_sync(seed: int) -> void:
	_rng.seed = hash([seed, str(get_path())])
	_state = 0
	_t = 0.0
	_wait = _rng.randf_range(3.0, quiet_max)


func _physics_process(delta: float) -> void:
	if BattleManager.hazards_hold:
		return
	_t += delta
	match _state:
		0:
			_w = maxf(_w - delta * 0.5, 0.0)
			if _t >= _wait:
				_state = 1
				_t = 0.0
				Weapons.play_at(self, global_position + Vector3.UP * 3.0, "bridge_bell", 4.0)
		1:
			# The tell: flashing bulbs, the bell, a slow creep.
			_w = 0.25
			_flash(2.6 if fmod(_t, 0.3) < 0.15 else 0.3)
			if _t >= warn:
				_state = 2
				_t = 0.0
				Weapons.play_at(self, global_position + Vector3.UP * 2.0, "hammer_wind", 2.0)
		2:
			_w = minf(_w + delta * 1.2, top_speed)
			_flash(1.6 + 0.8 * sin(_t * 12.0))
			if _t >= spin:
				_state = 3
				_t = 0.0
		3:
			_w = maxf(_w - delta * 0.6, 0.0)
			_flash(1.0)
			if _w <= 0.0:
				_state = 0
				_t = 0.0
				_wait = _rng.randf_range(quiet_min, quiet_max)
				_hit.clear()
	if _table and _w > 0.0:
		_table.rotate_y(_w * delta)
		for l in _looks:
			if l:
				l.rotate_y(-_w * 2.4 * delta)
	if _state == 2 and _w > 0.6:
		_hits()


func _flash(e: float) -> void:
	if bulbs:
		bulbs.emission_energy_multiplier = e
	if _glow:
		_glow.light_energy = _base_glow * (0.5 + e * 0.6)


func _hits() -> void:
	var now := Time.get_ticks_msec()
	for c in get_tree().get_nodes_in_group("battle_cars"):
		var car := c as Node3D
		if not BattleFX.is_alive(car):
			continue
		for cup in _cups:
			var cp := cup.global_position
			var d := Vector2(car.global_position.x - cp.x, car.global_position.z - cp.z)
			if d.length() > cup_radius + 1.3 or absf(car.global_position.y - cp.y) > 3.0:
				continue
			var key := "%d_%d" % [car.get_instance_id(), cup.get_instance_id()]
			if now - int(_hit.get(key, -100000)) < 900:
				continue
			_hit[key] = now
			# Shoved along the cup's way round and out of the ride.
			var r := Vector3(cp.x - global_position.x, 0, cp.z - global_position.z)
			var tang := Vector3.UP.cross(r).normalized()
			var out := Vector3(car.global_position.x - global_position.x, 0, car.global_position.z - global_position.z).normalized()
			var push := (tang * 0.8 + out * 0.9 + Vector3.UP * 0.3) * knock * (_w / top_speed)
			BattleFX.hurt(car, damage * (_w / top_speed), null, push, "hazard")
			Weapons.play_at(self, car.global_position, "bumper", 2.0)
