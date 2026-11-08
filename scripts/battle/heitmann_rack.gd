extends Node3D
## The lantern festival's firework launch rack in the garden (Battlesville
## arena 8, "Hong Kong Krunch"). Every `period` seconds it fires a volley at
## the lawn, always with its tell first (`warn` seconds): the rack's warning
## lamps flash, the fuse fizzes along it (sparks, a hiss) and a red ring
## glows and tightens on the grass wherever a shell is going to land. Then
## the rockets go up, arc over and burst on the rings one after another,
## `step` seconds apart: splash damage and knockback within `radius`.
## Targets are this node's Marker3D children (spots on the ground),
## `per_volley` of them a volley, taking turns. The rockets leave from the
## Marker3D named "Muzzle" if there is one (else from the rack's middle).
## `lamps`: the rack's warning lamp material (flashed).
## Builder: tools/build_battle_heitmann.gd.

@export var period := 16.0
@export var warn := 2.4
@export var flight := 1.3
@export var step := 0.45
@export var radius := 6.5
@export var damage := 22.0
@export var knock := 12.0
@export var per_volley := 2
## 0..1: where in its cycle it starts.
@export var phase := 0.0
@export var lamps: StandardMaterial3D

const COLORS := [Color(1.0, 0.2, 0.12), Color(1.0, 0.75, 0.15), Color(0.3, 0.55, 1.0), Color(1.0, 0.3, 0.8), Color(0.4, 1.0, 0.45)]

var _t := 0.0
var _state := 0               # 0 quiet, 1 fuse lit, 2 volley flying
var _targets: Array[Vector3] = []
var _rings: Array[MeshInstance3D] = []
var _ring_mats: Array[StandardMaterial3D] = []
var _next := 0
var _volley: Array[int] = []
var _shots: Array = []        # [node, from, to, t, delay, ring index]
var _muzzle := Vector3.ZERO
var _fuse: CPUParticles3D
var _launched := 0


func _ready() -> void:
	add_to_group("battle_net_sync")
	_t = phase * period
	for c in get_children():
		if c is Marker3D:
			if c.name == "Muzzle":
				_muzzle = (c as Marker3D).position
			else:
				_targets.append((c as Marker3D).global_position)
	for i in _targets.size():
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(1.0, 0.15, 0.08, 0.0)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		var tm := TorusMesh.new()
		tm.inner_radius = radius - 0.7
		tm.outer_radius = radius
		tm.rings = 32
		tm.ring_segments = 6
		var mi := MeshInstance3D.new()
		mi.mesh = tm
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.scale = Vector3(1.0, 0.08, 1.0)
		mi.visible = false
		add_child(mi)
		mi.global_position = _targets[i] + Vector3.UP * 0.12
		# (a dim filled disc inside the ring: the landing spot)
		var disc := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = radius - 0.7
		cm.bottom_radius = radius - 0.7
		cm.height = 0.02
		cm.radial_segments = 32
		disc.mesh = cm
		var dm := m.duplicate() as StandardMaterial3D
		disc.material_override = dm
		disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_child(disc)
		_rings.append(mi)
		_ring_mats.append(m)
	_fuse = CPUParticles3D.new()
	_fuse.amount = 40
	_fuse.lifetime = 0.45
	_fuse.emitting = false
	_fuse.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_fuse.emission_box_extents = Vector3(5.0, 0.3, 0.6)
	_fuse.position = _muzzle + Vector3.DOWN * 0.6
	_fuse.direction = Vector3.UP
	_fuse.spread = 70.0
	_fuse.initial_velocity_min = 2.0
	_fuse.initial_velocity_max = 5.0
	_fuse.gravity = Vector3(0, -9, 0)
	var sm := SphereMesh.new()
	sm.radius = 0.08
	sm.height = 0.16
	sm.radial_segments = 4
	sm.rings = 2
	sm.material = Weapons.lit(Color(1.0, 0.8, 0.3), 0.5, 6.0)
	_fuse.mesh = sm
	add_child(_fuse)
	if lamps:
		lamps.emission_energy_multiplier = 0.2


## (Online, Nov 8) Starts from the top of its cycle at the match's start,
## on every computer at once (BattleManager.hazards_hold, group battle_net_sync).
func net_sync(_seed: int) -> void:
	_t = phase * period


func _physics_process(delta: float) -> void:
	if BattleManager.hazards_hold:
		return
	if _targets.is_empty():
		return
	_t += delta
	match _state:
		0:
			if _t >= period - warn:
				_light_fuse()
		1:
			var k := clampf((_t - (period - warn)) / warn, 0.0, 1.0)
			var flash := 0.5 + 0.5 * sin(_t * (14.0 + 16.0 * k))
			if lamps:
				lamps.emission_energy_multiplier = 0.4 + 3.6 * flash
			for i in _volley:
				_ring_mats[i].albedo_color.a = 0.35 + 0.5 * flash
				(_rings[i].get_child(0) as MeshInstance3D).material_override.set("albedo_color", Color(1.0, 0.2, 0.08, 0.1 + 0.15 * k))
				var s := lerpf(1.25, 1.0, k)
				_rings[i].scale = Vector3(s, 0.08, s)
			if _t >= period:
				_fire()
		2:
			var flash2 := 0.5 + 0.5 * sin(_t * 30.0)
			for i in _volley:
				_ring_mats[i].albedo_color.a = 0.5 + 0.4 * flash2
			var done := true
			for s in _shots:
				if not _fly(s, delta):
					done = false
			if done:
				_shots.clear()
				_state = 0
				_t = 0.0
				_fuse.emitting = false
				if lamps:
					lamps.emission_energy_multiplier = 0.2


func _light_fuse() -> void:
	_state = 1
	_volley.clear()
	for k in mini(per_volley, _targets.size()):
		_volley.append(_next)
		_next = (_next + 1) % _targets.size()
	for i in _volley:
		_rings[i].visible = true
	_fuse.emitting = true
	Weapons.play_at(self, to_global(_muzzle), "hiss", 4.0)


func _fire() -> void:
	_state = 2
	_launched = 0
	var k := 0
	for i in _volley:
		var node := Node3D.new()
		var body := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.28
		cm.height = 1.1
		cm.radial_segments = 8
		body.mesh = cm
		body.material_override = Weapons.lit(COLORS[(i + k) % COLORS.size()], 0.5, 1.5)
		body.rotation_degrees = Vector3(-90, 0, 0)
		node.add_child(body)
		var trail := CPUParticles3D.new()
		trail.amount = 30
		trail.lifetime = 0.5
		trail.local_coords = false
		trail.direction = Vector3(0, 0, 1)
		trail.spread = 12.0
		trail.initial_velocity_min = 1.0
		trail.initial_velocity_max = 2.5
		trail.gravity = Vector3(0, -2, 0)
		var tm := SphereMesh.new()
		tm.radius = 0.16
		tm.height = 0.32
		tm.radial_segments = 4
		tm.rings = 2
		tm.material = Weapons.lit(Color(1.0, 0.72, 0.3), 0.5, 5.0)
		trail.mesh = tm
		node.add_child(trail)
		node.visible = false
		add_child(node)
		var from := to_global(_muzzle) + global_basis.x * (float(k) - (_volley.size() - 1) * 0.5) * 2.5
		node.global_position = from
		_shots.append([node, from, _targets[i] + Vector3.UP * 0.5, 0.0, k * step, i])
		k += 1


## One rocket's flight; true once it has landed.
func _fly(s: Array, delta: float) -> bool:
	if not is_instance_valid(s[0]):
		return true
	var node := s[0] as Node3D
	var delay: float = s[4]
	if delay > 0.0:
		s[4] = delay - delta
		return false
	if not node.visible:
		node.visible = true
		(node.get_child(1) as CPUParticles3D).emitting = true
		Weapons.play_at(self, node.global_position, "fireworks", -2.0 if _launched > 0 else 2.0)
		_launched += 1
	var t: float = float(s[3]) + delta / flight
	s[3] = t
	var a: Vector3 = s[1]
	var b: Vector3 = s[2]
	var h := 9.0 + a.distance_to(b) * 0.35
	var u := minf(t, 1.0)
	var p := a.lerp(b, u) + Vector3.UP * h * 4.0 * u * (1.0 - u)
	var ahead := a.lerp(b, minf(u + 0.02, 1.0)) + Vector3.UP * h * 4.0 * minf(u + 0.02, 1.0) * (1.0 - minf(u + 0.02, 1.0))
	node.global_position = p
	if ahead.distance_to(p) > 0.01:
		node.look_at(ahead, Vector3.UP if absf((ahead - p).normalized().y) < 0.98 else Vector3.RIGHT)
	if t < 1.0:
		return false
	var i: int = s[5]
	_rings[i].visible = false
	BattleFX.blast(get_tree(), b, radius, damage, knock, null, "hazard")
	var tint: Color = COLORS[i % COLORS.size()]
	BattleFX.boom(get_tree().current_scene if get_tree().current_scene else get_tree().root, b + Vector3.UP * 1.5, radius * 0.8, tint)
	node.queue_free()
	return true
