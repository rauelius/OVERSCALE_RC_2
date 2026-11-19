class_name CoffeeBlob
extends FoamDart
## (Nov 18, Rauel's Phase 5 batch 2) BLACK-COFFEE: a blob of black coffee shot
## forward that homes in on the racer ahead. Nothing stops it (it splashes
## through shields, gum drops and guarding rings). A hit: a short wobble, and
## for 3 s a dark see-through coffee splotch over that racer's screen (a
## bot steers worse instead). RCCar.coffee_hit.

var _blob: MeshInstance3D


func launch(from: RCCar, backward := false) -> void:
	blockable = false
	bounces = 0
	life = 5.0
	homing = Weapons.racer_ahead(from, 160.0)
	super(from, false)


func _build() -> void:
	_blob = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.34
	s.height = 0.6
	_blob.mesh = s
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.12, 0.06, 0.03)
	m.roughness = 0.08
	m.metallic_specular = 1.0
	_blob.material_override = m
	_blob.scale = Vector3(1.0, 0.85, 1.35)
	add_child(_blob)
	var drips := Weapons.puffs(Color(0.18, 0.09, 0.04, 0.85), 24, 0.45, 0.12)
	drips.gravity = Vector3(0, -9, 0)
	add_child(drips)
	drips.emitting = true   # (after it's in the tree: Godot logs an error otherwise)


func _physics_process(delta: float) -> void:
	super(delta)
	if _blob:
		_blob.scale = Vector3(1.0 + sin(_age * 30.0) * 0.08, 0.85, 1.35 - sin(_age * 30.0) * 0.08)


func _strike(car: RCCar) -> bool:
	return car.coffee_hit(3.0)


func _pop() -> void:
	if is_inside_tree():
		var p := Weapons.puffs(Color(0.15, 0.07, 0.03, 0.95), 26, 0.5, 0.2)
		p.one_shot = true
		p.explosiveness = 0.95
		p.spread = 180.0
		p.gravity = Vector3(0, -9, 0)
		get_parent().add_child(p)
		p.global_position = global_position
		p.emitting = true
		p.finished.connect(p.queue_free)
		Weapons.play_at(get_parent(), global_position, "splash", -6.0)
	queue_free()
