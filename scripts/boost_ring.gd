@tool
class_name BoostRing
extends Area3D
## A floating ring. Fly through it for a push in the direction it faces
## (-Z), boost speed, and a bit of boost meter. Good for rewarding big jumps.

@export var radius := 4.0:
	set(v):
		radius = v
		_rebuild()


func _ready() -> void:
	_rebuild()
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	var ring := get_node_or_null("Ring") as Node3D
	if ring:
		ring.rotate_object_local(Vector3.UP, delta * 1.5)


func _rebuild() -> void:
	if not is_inside_tree():
		return
	for child in get_children():
		if child.has_meta("generated"):
			remove_child(child)
			child.queue_free()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = 3.0
	var cs := CollisionShape3D.new()
	cs.set_meta("generated", true)
	cs.shape = shape
	cs.rotation_degrees.x = 90.0
	add_child(cs)
	var torus := TorusMesh.new()
	torus.inner_radius = radius - 0.45
	torus.outer_radius = radius
	torus.rings = 48
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.7, 0.1)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.55, 0.05)
	mat.emission_energy_multiplier = 1.4
	var pivot := Node3D.new()
	pivot.set_meta("generated", true)
	pivot.name = "Ring"
	pivot.rotation_degrees.x = 90.0
	var mi := MeshInstance3D.new()
	mi.mesh = torus
	mi.material_override = mat
	pivot.add_child(mi)
	add_child(pivot)


func _on_body_entered(body: Node3D) -> void:
	if body is RCCar:
		body.apply_boost_ring(-global_basis.z)
