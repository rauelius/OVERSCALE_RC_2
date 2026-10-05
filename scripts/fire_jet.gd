class_name FireJet
extends Node3D
## A burst of flame from a broken gas line (the burning mall). Fixed
## rhythm, heavily telegraphed: sparks and a hiss for `warn` seconds, then
## a roaring column for `burn` seconds, then quiet. Drive through while
## it's burning and you spin out. The node sits at the base of the flame.
##   blocking = true: it sits across a lane (the AI waits for the gap)
##   blocking = false: it sits at the side of the road (the AI goes round)

@export var period := 4.0
@export var burn := 1.6
@export var warn := 0.9
@export var phase := 0.0
@export var radius := 2.2
@export var height := 6.0
@export var blocking := true
## Steam instead of flame (a burst boiler pipe): white, no glow.
@export var steam := false

var _t := 0.0
var _flame: CPUParticles3D
var _sparks: CPUParticles3D
var _light: OmniLight3D
var _was := ""
var _hit := {}


func _ready() -> void:
	add_to_group("timed_hazards")
	_t = phase * period
	_flame = CPUParticles3D.new()
	_flame.amount = 60
	_flame.lifetime = 0.7
	_flame.emitting = false
	_flame.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_flame.emission_sphere_radius = radius * 0.5
	_flame.direction = Vector3.UP
	_flame.spread = 12.0
	_flame.initial_velocity_min = height * 1.2
	_flame.initial_velocity_max = height * 1.7
	_flame.gravity = Vector3(0, 2, 0)
	_flame.scale_amount_min = 1.2
	_flame.scale_amount_max = 2.4
	var fm := SphereMesh.new()
	fm.radius = 0.6
	fm.height = 1.2
	fm.material = Weapons.lit(Color(0.92, 0.94, 0.96), 0.9, 0.3) if steam else Weapons.lit(Color(1.0, 0.45, 0.1), 0.8, 4.0)
	_flame.mesh = fm
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0.9) if steam else Color(1.0, 0.9, 0.4))
	ramp.set_color(1, Color(0.8, 0.82, 0.85, 0.0) if steam else Color(0.6, 0.1, 0.0, 0.0))
	_flame.color_ramp = ramp
	add_child(_flame)
	_sparks = CPUParticles3D.new()
	_sparks.amount = 24
	_sparks.lifetime = 0.5
	_sparks.emitting = false
	_sparks.direction = Vector3.UP
	_sparks.spread = 50.0
	_sparks.initial_velocity_min = 4.0
	_sparks.initial_velocity_max = 8.0
	_sparks.gravity = Vector3(0, -20, 0)
	var sm := SphereMesh.new()
	sm.radius = 0.08
	sm.height = 0.16
	sm.material = Weapons.lit(Color(1.0, 0.85, 0.3), 0.5, 5.0)
	_sparks.mesh = sm
	add_child(_sparks)
	_light = OmniLight3D.new()
	_light.light_color = Color(0.8, 0.85, 0.9) if steam else Color(1.0, 0.5, 0.15)
	if steam:
		_sparks.amount = 1
	_light.omni_range = radius * 6.0
	_light.light_energy = 0.0
	_light.position.y = 2.0
	add_child(_light)
	# The broken pipe / floor grate it comes out of.
	var grate := MeshInstance3D.new()
	var gm := CylinderMesh.new()
	gm.top_radius = radius * 0.7
	gm.bottom_radius = radius * 0.8
	gm.height = 0.2
	grate.mesh = gm
	grate.material_override = Weapons.lit(Color(0.15, 0.13, 0.12), 0.6)
	add_child(grate)


func state_at(t: float) -> String:
	var u := fposmod(t, period)
	if u < burn:
		return "burn"
	if u > period - warn:
		return "warn"
	return "off"


func danger_at(p: Vector3, ahead: float) -> bool:
	if not blocking:
		return false
	for dt: float in [0.0, 0.3, 0.6]:
		if state_at(_t + ahead + dt) == "burn":
			if Vector2(p.x - global_position.x, p.z - global_position.z).length() < radius + 2.5:
				return true
	return false


## Blocking jets are waited out (negative: the AI doesn't steer round).
func pass_offset(wide: bool) -> float:
	return -1.0 if blocking else radius + (3.4 if wide else 2.4)


func _physics_process(delta: float) -> void:
	_t += delta
	var st := state_at(_t)
	if st != _was:
		_flame.emitting = st == "burn"
		_sparks.emitting = st == "warn"
		if st == "burn":
			_hit.clear()
			if _player_near(70.0):
				Weapons.play_at(self, global_position, "fire_burst", 0.0)
		elif st == "warn" and _player_near(50.0):
			Weapons.play_at(self, global_position, "hiss", -6.0)
		_was = st
	_light.light_energy = move_toward(_light.light_energy, (0.8 if steam else 4.0) if st == "burn" else (0.6 if st == "warn" else 0.0), delta * 12.0)
	if st != "burn":
		return
	for c in Weapons.cars(get_tree()):
		var car := c as RCCar
		if _hit.has(car):
			continue
		var dv := car.global_position - global_position
		if dv.y > -1.0 and dv.y < height and Vector2(dv.x, dv.z).length() < radius + 0.6:
			_hit[car] = true
			car.take_hit()


func _player_near(dist: float) -> bool:
	for c in Weapons.cars(get_tree()):
		if not (c as RCCar).bot and (c as Node3D).global_position.distance_to(global_position) < dist:
			return true
	return false
