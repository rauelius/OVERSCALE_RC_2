class_name SocPad
extends Node3D
## A WheelBall boost pad: full (refills to 100, back in 10 s; a glowing orb on
## a ring) or small (+12, back in 4 s; a glowing disc). Dims while it's
## coming back, with a ring that fills up as the timer runs down.

var full := false
var _left := 0.0
var _glow: MeshInstance3D
var _ring: MeshInstance3D
var _mat: StandardMaterial3D
var _t := 0.0


func setup(is_full: bool) -> void:
	full = is_full


func _ready() -> void:
	var base := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 2.4 if full else 1.5
	c.bottom_radius = c.top_radius + 0.2
	c.height = 0.12
	c.radial_segments = 24
	base.mesh = c
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(0.15, 0.15, 0.18)
	bm.roughness = 0.5
	base.material_override = bm
	base.position.y = 0.06
	add_child(base)
	_mat = StandardMaterial3D.new()
	_mat.albedo_color = Color(1.0, 0.72, 0.2)
	_mat.emission_enabled = true
	_mat.emission = Color(1.0, 0.62, 0.15)
	_mat.emission_energy_multiplier = 2.5
	_glow = MeshInstance3D.new()
	if full:
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		_glow.mesh = s
		_glow.position.y = 1.8
	else:
		var d := CylinderMesh.new()
		d.top_radius = 1.1
		d.bottom_radius = 1.1
		d.height = 0.1
		_glow.mesh = d
		_glow.position.y = 0.16
	_glow.material_override = _mat
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glow)
	_ring = MeshInstance3D.new()
	var tr := TorusMesh.new()
	tr.inner_radius = (2.4 if full else 1.5) - 0.25
	tr.outer_radius = (2.4 if full else 1.5)
	_ring.mesh = tr
	_ring.position.y = 0.14
	_ring.material_override = _mat
	add_child(_ring)


func available() -> bool:
	return _left <= 0.0


func radius() -> float:
	return 2.6 if full else 1.8


## Collected: the boost it gives.
func take() -> float:
	_left = 10.0 if full else 4.0
	_glow.visible = false
	_mat.emission_energy_multiplier = 0.4
	return 100.0 if full else 12.0


func reset() -> void:
	_left = 0.0
	_glow.visible = true
	_mat.emission_energy_multiplier = 2.5


func _process(delta: float) -> void:
	_t += delta
	if _left > 0.0:
		_left -= delta
		var back := 1.0 - _left / (10.0 if full else 4.0)
		_ring.scale = Vector3.ONE * lerpf(0.3, 1.0, back)
		if _left <= 0.0:
			reset()
	else:
		_ring.scale = Vector3.ONE
		if full:
			_glow.position.y = 1.8 + sin(_t * 2.4) * 0.25
			_glow.rotation.y = _t
