class_name ColdShot
extends FoamDart
## (Nov 18, Rauel's Phase 5 batch 2) COLD SHOT: a snowball that flies like the
## Foam Dart (straight, forward or back, bounces off walls; gum drops, guarding
## rings and shields stop it). A hit freezes the racer in an ice cube for
## 1.2 s, sliding on with no control, then it shatters (RCCar.ice_up).

static var _snow_mat: StandardMaterial3D


func _build() -> void:
	add_child(snowball(0.32))


## A snowball (also the stand-in icon).
static func snowball(radius: float) -> MeshInstance3D:
	var ball := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	ball.mesh = s
	if _snow_mat == null:
		var noise := FastNoiseLite.new()
		noise.frequency = 0.06
		noise.fractal_octaves = 4
		var tex := NoiseTexture2D.new()
		tex.width = 128
		tex.height = 128
		tex.seamless = true
		tex.noise = noise
		var ramp := Gradient.new()
		ramp.set_color(0, Color(0.78, 0.86, 0.97))
		ramp.set_color(1, Color(1.0, 1.0, 1.0))
		tex.color_ramp = ramp
		_snow_mat = StandardMaterial3D.new()
		_snow_mat.albedo_texture = tex
		_snow_mat.roughness = 0.95
		_snow_mat.emission_enabled = true
		_snow_mat.emission = Color(0.55, 0.7, 0.9)
		_snow_mat.emission_energy_multiplier = 0.25
	ball.material_override = _snow_mat
	return ball


func _physics_process(delta: float) -> void:
	super(delta)
	rotate_object_local(Vector3.RIGHT, -delta * 14.0)


func _strike(car: RCCar) -> bool:
	return car.ice_up(1.2, _owner_car if is_instance_valid(_owner_car) else null)


func _pop() -> void:
	if is_inside_tree():
		var p := Weapons.puffs(Color(0.92, 0.97, 1.0, 0.9), 18, 0.5, 0.16)
		p.one_shot = true
		p.explosiveness = 0.9
		p.spread = 180.0
		get_parent().add_child(p)
		p.global_position = global_position
		p.emitting = true
		p.finished.connect(p.queue_free)
	queue_free()
