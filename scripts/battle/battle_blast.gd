extends Node3D
## Battlesville set-piece hazards (first made for Washington Park, arena 3;
## also Groton Trailer Park's propane and ceilings, Hartford's burning cars
## and falling lamp). Each one gives its tell before it hurts:
##   "car"   an abandoned car leaking fuel (it always smokes a little): a
##           car coming within `trigger` sets it off - thick smoke, a hiss
##           and a flickering glow for `warn` seconds, then it bursts
##           (splash damage and knockback within `radius`). It smoulders,
##           then re-arms after `rearm` seconds.
##   "drop"  loose roof tiles / a loose monument block over a spot: a car
##           underneath (within `trigger`) and the piece (this node's first
##           child) rattles with dust trickling down for `warn` seconds,
##           then falls `drop_height`: damage to whoever's still under it.
##           It lies there a moment and is gone, back up after `rearm`.
## Builders: tools/build_battle_washington_park.gd.

@export_enum("car", "drop") var kind := "car"
@export var trigger := 7.0
@export var radius := 9.0
@export var damage := 26.0
@export var knock := 12.0
@export var warn := 1.6
@export var rearm := 25.0
@export var drop_height := 5.0

var _state := "armed"   # armed, warning, down, spent
var _t := 0.0
var _scan := 0.0
var _smoke: CPUParticles3D
var _wisp: CPUParticles3D
var _glow: OmniLight3D
var _piece: Node3D
var _home := Vector3.ZERO


func _ready() -> void:
	if kind == "drop":
		_piece = get_child(0) as Node3D if get_child_count() > 0 else null
		if _piece:
			_home = _piece.position
		_smoke = Weapons.puffs(Color(0.72, 0.68, 0.6, 0.55), 18, 1.0, 0.35)
		_smoke.direction = Vector3.DOWN
		_smoke.gravity = Vector3(0, -6, 0)
		_smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_smoke.emission_box_extents = Vector3(1.6, 0.1, 1.6)
		_smoke.position = _home
		add_child(_smoke)
	else:
		_smoke = Weapons.puffs(Color(0.2, 0.2, 0.2, 0.7), 26, 1.6, 0.9)
		_smoke.direction = Vector3.UP
		_smoke.gravity = Vector3(0.3, 2.5, 0)
		_smoke.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_smoke.emission_box_extents = Vector3(1.5, 0.4, 2.5)
		_smoke.position = Vector3.UP * 3.0
		add_child(_smoke)
		# (the leak: a thin wisp, always)
		_wisp = Weapons.puffs(Color(0.45, 0.45, 0.45, 0.35), 6, 2.2, 0.35)
		_wisp.direction = Vector3.UP
		_wisp.gravity = Vector3(0.2, 1.2, 0)
		_wisp.position = Vector3.UP * 3.2
		add_child(_wisp)
		_wisp.emitting = true
		_glow = OmniLight3D.new()
		_glow.light_color = Color(1.0, 0.5, 0.15)
		_glow.light_energy = 0.0
		_glow.omni_range = 9.0
		_glow.position = Vector3.UP * 2.0
		add_child(_glow)


func _physics_process(delta: float) -> void:
	_t += delta
	match _state:
		"armed":
			_scan -= delta
			if _scan <= 0.0:
				_scan = 0.2
				if _car_near(trigger):
					_state = "warning"
					_t = 0.0
					_smoke.emitting = true
					Weapons.play_at(self, global_position + Vector3.UP, "hiss" if kind == "car" else "rattle", 2.0)
		"warning":
			if kind == "car":
				_glow.light_energy = 2.5 + 2.0 * sin(_t * 40.0)
			elif _piece:
				_piece.position = _home + Vector3(randf_range(-0.12, 0.12), randf_range(-0.04, 0.04), randf_range(-0.12, 0.12))
			if _t >= warn:
				_go()
		"down":
			# (the dropped piece lies there a moment)
			if _piece and _t < 0.3:
				_piece.position = _home + Vector3.DOWN * drop_height * minf(_t / 0.3, 1.0) * minf(_t / 0.3, 1.0)
			elif _piece and _t >= 0.3 and _piece.has_meta("landed") == false:
				_piece.set_meta("landed", true)
				_land()
			if _t > 1.8:
				if _piece:
					_piece.visible = false
				_state = "spent"
				_t = 0.0
		"spent":
			if kind == "car":
				_glow.light_energy = maxf(_glow.light_energy - delta * 1.5, 0.4 if _t < rearm * 0.5 else 0.0)
			if _t >= rearm and not _car_near(trigger + 4.0):
				_state = "armed"
				_smoke.emitting = false
				if _piece:
					_piece.position = _home
					_piece.visible = true
					_piece.remove_meta("landed")
				if _glow:
					_glow.light_energy = 0.0


func _go() -> void:
	_t = 0.0
	if kind == "car":
		_state = "spent"
		_glow.light_energy = 3.0
		BattleFX.blast(get_tree(), global_position + Vector3.UP * 1.5, radius, damage, knock, null, "hazard")
	else:
		_state = "down"
		_smoke.emitting = false


func _land() -> void:
	var at := global_position + _home + Vector3.DOWN * drop_height
	for c in get_tree().get_nodes_in_group("battle_cars"):
		var car := c as Node3D
		if not BattleFX.is_alive(car):
			continue
		var d := Vector2(car.global_position.x - at.x, car.global_position.z - at.z).length()
		if d < radius and absf(car.global_position.y - at.y) < 3.0:
			var away := Vector3(car.global_position.x - at.x, 0, car.global_position.z - at.z).normalized()
			BattleFX.hurt(car, damage * (1.0 - d / radius * 0.5), null, (away + Vector3.UP * 0.3) * knock, "hazard")
	var dust := Weapons.puffs(Color(0.7, 0.66, 0.58, 0.6), 16, 1.2, 0.9)
	dust.one_shot = true
	dust.explosiveness = 0.9
	dust.spread = 180.0
	dust.initial_velocity_min = 2.0
	dust.initial_velocity_max = 5.0
	dust.gravity = Vector3(0, 0.5, 0)
	add_child(dust)
	dust.global_position = at + Vector3.UP * 0.5
	dust.emitting = true
	get_tree().create_timer(2.0).timeout.connect(dust.queue_free)
	Weapons.play_at(self, at, "wall_hit", 4.0)


func _car_near(reach: float) -> bool:
	var p := global_position + (_home if kind == "drop" else Vector3.ZERO)
	for c in get_tree().get_nodes_in_group("battle_cars"):
		var car := c as Node3D
		if not BattleFX.is_alive(car):
			continue
		var d := Vector2(car.global_position.x - p.x, car.global_position.z - p.z).length()
		if d < reach and absf(car.global_position.y - (p.y - (drop_height if kind == "drop" else 0.0))) < 3.5:
			return true
	return false
