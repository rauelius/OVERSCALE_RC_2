class_name FallingBeam
extends Node3D
## A roof timber in a ruined house that keeps coming down across the road
## (Dudleytown's manor). Always telegraphed: the wood creaks and shakes and
## dust trickles from above for a good second before it drops; then it
## lies there a moment and the old chain hauls it back up. Caught under it
## and you spin out.
##
## The node sits on the road's centre line; -Z along the road. The beam
## falls across the road (along local X).

@export var span := 10.0           ## beam length (a bit more than the road)
@export var height := 7.0          ## where it hangs above the road
@export var period := 5.0          ## one full cycle, seconds
@export var warn := 1.3            ## shaking before the drop
@export var lie := 1.0             ## on the floor before it's hauled back
@export var phase := 0.0           ## 0..1

var _t := 0.0
var _beam: Node3D
var _dust: CPUParticles3D
var _hit := {}
var _was := ""

const FALL := 0.35
const RISE := 1.4


func _ready() -> void:
	add_to_group("timed_hazards")
	_t = phase * period
	var wood := Weapons.lit(Color(0.28, 0.2, 0.13), 0.95)
	var iron := Weapons.lit(Color(0.2, 0.19, 0.18), 0.5)
	_beam = Node3D.new()
	_beam.name = "Beam"
	add_child(_beam)
	var log := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(span, 0.9, 0.9)
	log.mesh = bm
	log.material_override = wood
	_beam.add_child(log)
	# Splintered ends.
	for s: float in [-1.0, 1.0]:
		var end := MeshInstance3D.new()
		var pm := PrismMesh.new()
		pm.size = Vector3(0.9, 0.9, 0.9)
		end.mesh = pm
		end.material_override = wood
		end.position = Vector3(s * (span * 0.5 + 0.3), 0, 0)
		end.rotation = Vector3(0, 0, -s * PI * 0.5)
		_beam.add_child(end)
	# The chain it hangs from, up into the dark.
	var chain := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.07
	cm.bottom_radius = 0.07
	cm.height = height + 6.0
	chain.mesh = cm
	chain.material_override = iron
	chain.position = Vector3(0, (height + 6.0) * 0.5, 0)
	chain.name = "Chain"
	_beam.add_child(chain)
	_dust = Weapons.puffs(Color(0.55, 0.5, 0.42), 26, 1.6, 0.25)
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(span * 0.4, 0.2, 0.4)
	_dust.direction = Vector3(0, -1, 0)
	_dust.initial_velocity_min = 0.5
	_dust.initial_velocity_max = 1.2
	_dust.gravity = Vector3(0, -3.0, 0)
	_dust.position = Vector3(0, height + 0.6, 0)
	add_child(_dust)
	# A shadow mark on the floor where it lands.
	var mark := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(span, 1.6)
	mark.mesh = pl
	mark.material_override = Weapons.flat_material(Color(0.05, 0.04, 0.03), 0.4)
	mark.position = Vector3(0, 0.05, 0)
	add_child(mark)


## Height of the beam's underside above the road at a time.
func _state(t: float) -> Array:
	var u := fposmod(t, period)
	var idle := period - warn - FALL - lie - RISE
	if u < idle:
		return ["up", height]
	u -= idle
	if u < warn:
		return ["warn", height]
	u -= warn
	if u < FALL:
		var k := u / FALL
		return ["fall", lerpf(height, 0.45, k * k)]
	u -= FALL
	if u < lie:
		return ["down", 0.45]
	u -= lie
	return ["rise", lerpf(0.45, height, u / RISE)]


## Will the beam be coming down (or lying) over this spot at now + ahead?
func danger_at(p: Vector3, ahead: float) -> bool:
	var l := to_local(p)
	if absf(l.z) > 2.2 or absf(l.x) > span * 0.5 + 1.0:
		return false
	for dt: float in [0.0, 0.3, 0.6]:
		var st: Array = _state(_t + ahead + dt)
		if float(st[1]) < 2.5 or st[0] == "warn":
			return true
	return false


func _physics_process(delta: float) -> void:
	_t += delta
	var st: Array = _state(_t)
	var phase_name: String = st[0]
	var y: float = st[1]
	var shake := Vector3.ZERO
	if phase_name == "warn":
		shake = Vector3(sin(_t * 47.0) * 0.08, sin(_t * 31.0) * 0.05, 0)
	_beam.position = Vector3(0, y + 0.45, 0) + shake
	_beam.rotation = Vector3(0, 0, sin(_t * 23.0) * 0.03 if phase_name == "warn" else 0.0)
	if phase_name != _was:
		match phase_name:
			"warn":
				_dust.emitting = true
				Weapons.play_at(self, global_position + Vector3(0, height, 0), "rattle", -2.0)
			"fall":
				_dust.emitting = false
			"down":
				Weapons.play_at(self, global_position, "rumble", 3.0)
			"up":
				_hit.clear()
		_was = phase_name
	if phase_name != "fall" and phase_name != "down":
		return
	for c in Weapons.cars(get_tree()):
		var car := c as RCCar
		if _hit.has(car):
			continue
		var l := to_local(car.global_position)
		if absf(l.z) < 1.4 and absf(l.x) < span * 0.5 and l.y < y + 1.0:
			_hit[car] = true
			car.take_hit()
