class_name BattleMine
extends Node3D
## A dropped mine: arms after a moment (its light turns red), blows up when
## a car rolls over it, fizzles after a while.

var owner_car: Node3D
var _age := 0.0
var _armed := false
var _light: OmniLight3D
var _cap: MeshInstance3D
const ARM := 0.7
const LIFE := 25.0


func _ready() -> void:
	var body := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.55
	c.bottom_radius = 0.65
	c.height = 0.25
	body.mesh = c
	body.material_override = Weapons.lit(Color(0.15, 0.15, 0.16), 0.5)
	body.position.y = 0.13
	add_child(body)
	_cap = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.14
	s.height = 0.28
	_cap.mesh = s
	_cap.material_override = Weapons.lit(Color(0.3, 1.0, 0.3), 0.3, 4.0)
	_cap.position.y = 0.3
	add_child(_cap)
	_light = OmniLight3D.new()
	_light.light_color = Color(0.3, 1.0, 0.3)
	_light.light_energy = 0.8
	_light.omni_range = 3.0
	_light.position.y = 0.5
	add_child(_light)
	# Settle on the ground.
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3.UP * 1.0, global_position + Vector3.DOWN * 4.0)
	var ex: Array[RID] = []
	for car in get_tree().get_nodes_in_group("battle_cars"):
		ex.append((car as CollisionObject3D).get_rid())
	q.exclude = ex
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		global_position = hit.position


func _physics_process(delta: float) -> void:
	# (Sounds on the mine's parent: they finish if it goes off.)
	if _age == 0.0:   # (first frame: it's where it was dropped by now)
		Weapons.play_at(get_parent(), global_position, "bv_mine_drop", 0.0)
	_age += delta
	if _age > LIFE:
		queue_free()
		return
	if _age < ARM:
		return
	if not _armed:
		_armed = true
		Weapons.play_at(get_parent(), global_position, "bv_mine_arm", 0.0)
	var red := fmod(_age, 0.5) < 0.25
	(_cap.material_override as StandardMaterial3D).emission = Color(1.0, 0.15, 0.1) if red else Color(0.4, 0.05, 0.05)
	_light.light_color = Color(1.0, 0.15, 0.1)
	for c in get_tree().get_nodes_in_group("battle_cars"):
		var car := c as Node3D
		if not BattleFX.is_alive(car):
			continue
		if car.global_position.distance_to(global_position) < 2.4:
			BattleFX.blast(get_tree(), global_position, 5.0, 22.0, 14.0, owner_car, "mine")
			queue_free()
			return
