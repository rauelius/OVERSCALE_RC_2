extends Node3D
## Groton Trailer Park's fires (Battlesville arena 4, "Fire Walk"). Each one
## shows its heat before it hurts. Damage goes to the car's battle rig like
## a hazard volume's (credited to whoever hit the car last).
##   "pit"   a fire that always burns (the communal bonfire, a burning
##           trailer): flames, a flickering glow, heat damage within
##           `radius` (full at the middle, half at the edge).
##   "lane"  a Fire Walk strip `length` long (local -Z) and `width` wide, in
##           `cells` coal beds. Every `period` seconds a flare walks down
##           it: each bed glows brighter and spits embers for `warn` seconds
##           (a hiss), then flares for `burn` seconds (damage), the next bed
##           `step` seconds after it.
##   "front" a brush fire: a band of flame `width` across and `depth` deep
##           that creeps along its strip (`length` along local -Z) and back
##           at `speed`, embers drifting behind it; damage in the band.
## Builder: tools/build_battle_trailer_park.gd.

@export_enum("pit", "lane", "front") var kind := "pit"
@export var radius := 6.0
@export var length := 20.0
@export var width := 6.0
@export var depth := 3.0
@export var cells := 5
@export var dps := 14.0
@export var period := 9.0
@export var step := 0.5
@export var warn := 1.0
@export var burn := 1.5
@export var phase := 0.0
@export var speed := 2.5
@export var flame_size := 1.0
## The glow's light energy (0: no light of its own).
@export var glow := 3.0

var _t := 0.0
var _flames: Array[CPUParticles3D] = []
var _embers: Array[CPUParticles3D] = []
var _beds: Array[StandardMaterial3D] = []
var _state: Array[int] = []     # per bed: 0 quiet, 1 warning, 2 burning
var _light: OmniLight3D
var _front := 0.0
var _dir := 1.0


func _ready() -> void:
	add_to_group("battle_net_sync")
	_t = phase * period
	match kind:
		"pit":
			var f := _flame(Vector3.ZERO, Vector3(radius * 0.3, 0.2, radius * 0.3) if radius < 4.0 else Vector3(2.2, 0.3, 2.2), 90, 0.9)
			f.emitting = true
			var e := _ember(Vector3.UP * 1.5, Vector3(radius * 0.3, 0.5, radius * 0.3) if radius < 4.0 else Vector3(2.0, 0.5, 2.0))
			e.emitting = true
			if flame_size >= 1.5:
				# (a smoke column over the big ones)
				var sm := Weapons.puffs(Color(0.16, 0.15, 0.15, 0.5), 30, 4.5, 1.4)
				sm.direction = Vector3.UP
				sm.spread = 10.0
				sm.initial_velocity_min = 3.0
				sm.initial_velocity_max = 5.0
				sm.gravity = Vector3(0.8, 0.6, 0.3)
				sm.position = Vector3.UP * 6.0
				sm.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
				sm.emission_sphere_radius = 1.2
				sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(sm)
				sm.emitting = true
		"lane":
			var cl := length / float(cells)
			for i in cells:
				var c := Vector3(0, 0, -(i + 0.5) * cl)
				_flame(c, Vector3(width * 0.38, 0.1, cl * 0.38), 34, 0.7)
				_ember(c + Vector3.UP * 0.3, Vector3(width * 0.4, 0.1, cl * 0.4))
				# The coal bed (glows; brighter as it's about to go).
				var bed := MeshInstance3D.new()
				var bm := BoxMesh.new()
				bm.size = Vector3(width * 0.6, 0.06, cl * 0.55)
				bed.mesh = bm
				var m := StandardMaterial3D.new()
				m.albedo_color = Color(0.09, 0.05, 0.04)
				m.emission_enabled = true
				m.emission = Color(1.0, 0.32, 0.06)
				m.emission_energy_multiplier = 0.05
				m.roughness = 0.9
				bed.material_override = m
				bed.position = c + Vector3.UP * 0.035
				bed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				add_child(bed)
				_beds.append(m)
				_state.append(0)
		"front":
			var f := _flame(Vector3.ZERO, Vector3(width * 0.45, 0.1, depth * 0.35), 40, 0.85)
			f.emitting = true
			var e := _ember(Vector3.UP * 0.4, Vector3(width * 0.45, 0.2, depth * 0.4))
			e.emitting = true
	if glow > 0.0:
		_light = OmniLight3D.new()
		_light.light_color = Color(1.0, 0.52, 0.2)
		_light.light_energy = glow if kind != "lane" else 0.4
		_light.omni_range = maxf(radius * 3.0, 9.0) if kind == "pit" else (maxf(length * 0.55, 10.0) if kind == "lane" else 12.0)
		_light.omni_attenuation = 1.4
		_light.position = Vector3(0, 2.5, -length * 0.5 if kind == "lane" else 0.0)
		add_child(_light)


func _flame(at: Vector3, box: Vector3, amount: int, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = life
	p.emitting = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box
	p.direction = Vector3.UP
	p.spread = 10.0
	p.initial_velocity_min = 2.0 + 1.5 * flame_size
	p.initial_velocity_max = 3.5 + 2.5 * flame_size
	p.gravity = Vector3(0, 3.0, 0)
	p.damping_min = 1.0
	p.damping_max = 2.0
	p.scale_amount_min = 0.55 * flame_size
	p.scale_amount_max = 1.1 * flame_size
	var grow := Curve.new()
	grow.add_point(Vector2(0, 1.0))
	grow.add_point(Vector2(1, 0.25))
	p.scale_amount_curve = grow
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.7
	sm.radial_segments = 8
	sm.rings = 4
	var m := Weapons.lit(Color(1.0, 0.5, 0.12), 0.8, 1.6)
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.material = m
	p.mesh = sm
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.95, 0.6, 1.0))
	ramp.set_color(1, Color(0.45, 0.06, 0.02, 0.0))
	ramp.add_point(0.35, Color(1.0, 0.55, 0.12, 0.9))
	p.color_ramp = ramp
	p.position = at
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	_flames.append(p)
	return p


func _ember(at: Vector3, box: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = 16
	p.lifetime = 1.4
	p.emitting = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = box
	p.direction = Vector3.UP
	p.spread = 35.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 4.0
	p.gravity = Vector3(0.4, 1.2, 0)
	var sm := SphereMesh.new()
	sm.radius = 0.07
	sm.height = 0.14
	sm.radial_segments = 4
	sm.rings = 2
	sm.material = Weapons.lit(Color(1.0, 0.7, 0.25), 0.5, 6.0)
	p.mesh = sm
	p.position = at
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	_embers.append(p)
	return p


func _bed_state(i: int, t: float) -> int:
	var u := fposmod(t - i * step, period)
	if u < warn:
		return 1
	if u < warn + burn:
		return 2
	return 0


## (Online, Nov 8) Starts from the top of its cycle at the match's start,
## on every computer at once (BattleManager.hazards_hold, group battle_net_sync).
func net_sync(_seed: int) -> void:
	_t = phase * period


func _physics_process(delta: float) -> void:
	if BattleManager.hazards_hold:
		return
	_t += delta
	match kind:
		"pit":
			if _light:
				_light.light_energy = glow * (0.85 + 0.15 * sin(_t * 13.0) * sin(_t * 7.3))
			_hurt(delta)
		"lane":
			var burning := 0
			for i in cells:
				var s := _bed_state(i, _t)
				if s != _state[i]:
					_flames[i].emitting = s == 2
					_embers[i].emitting = s == 1
					if i == 0 and s == 1 and _player_near(60.0):
						Weapons.play_at(self, global_position, "hiss", -4.0)
					elif s == 2 and i % 2 == 0 and _player_near(60.0):
						Weapons.play_at(self, to_global(Vector3(0, 0, -(i + 0.5) * length / cells)), "fire_burst", -6.0)
					_state[i] = s
				if s == 2:
					burning += 1
				_beds[i].emission_energy_multiplier = 0.05 if s == 0 else (0.5 + 0.9 * absf(sin(_t * 9.0)) if s == 1 else 1.8)
			if _light:
				_light.light_energy = move_toward(_light.light_energy, 0.4 + glow * minf(burning / 2.0, 1.0), delta * 10.0)
			_hurt(delta)
		"front":
			_front += _dir * speed * delta
			if _front >= length or _front <= 0.0:
				_front = clampf(_front, 0.0, length)
				_dir = -_dir
			var at := Vector3(0, 0, -_front)
			for p in _flames:
				p.position = at
			for p in _embers:
				p.position = at + Vector3.UP * 0.4
			if _light:
				_light.position = at + Vector3.UP * 2.0
				_light.light_energy = glow * (0.85 + 0.15 * sin(_t * 11.0))
			_hurt(delta)


## How much of the fire's heat (0..1) reaches a car at `lp` (local).
func _heat(lp: Vector3) -> float:
	if lp.y > 5.0 or lp.y < -1.5:
		return 0.0
	match kind:
		"pit":
			var d := Vector2(lp.x, lp.z).length()
			return 0.0 if d > radius else 1.0 - 0.5 * d / radius
		"lane":
			if lp.z > 0.0 or lp.z < -length or absf(lp.x) > width * 0.5:
				return 0.0
			var i := clampi(int(-lp.z / (length / float(cells))), 0, cells - 1)
			return 1.0 if _state[i] == 2 else 0.0
		"front":
			return 1.0 if absf(lp.z + _front) < depth * 0.5 and absf(lp.x) < width * 0.5 else 0.0
	return 0.0


## Damage to every live car in the heat.
func _hurt(delta: float) -> void:
	var inv := global_transform.affine_inverse()
	for c in get_tree().get_nodes_in_group("battle_cars"):
		if not BattleFX.is_alive(c):
			continue
		var k := _heat(inv * (c as Node3D).global_position)
		if k <= 0.0:
			continue
		var r: Node = (c as RCCar).battle
		if r:
			r.call("take_damage", dps * k * delta, r.get("last_hit_by"), Vector3.ZERO, "hazard")


func _player_near(dist: float) -> bool:
	for c in Weapons.cars(get_tree()):
		if not (c as RCCar).bot and (c as Node3D).global_position.distance_to(global_position) < dist:
			return true
	return false
