class_name CatchZone
extends Area3D
## An invisible box that sends any car falling into it back to its last
## checkpoint (under cliff edges, into ravines, off a roof...). A player's
## car is fetched by the rescue drone (scripts/rescue_drone.gd, Oct 11);
## the AI racers are just put back.

const RescueDrone := preload("res://scripts/rescue_drone.gd")

@export var size := Vector3(10, 8, 10)


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	add_child(cs)
	# (Checked every frame rather than on entering: a car put back at a
	# checkpoint that happens to sit inside the box, still on the road,
	# mustn't be sent back again and again.)


func _physics_process(_delta: float) -> void:
	for b in get_overlapping_bodies():
		var c := b as RCCar
		if c == null or c.held_left > 0.0 or RescueDrone.busy(c):
			continue
		if c.since_respawn() < 0.6 or (c.is_on_floor() and _on_road(c)):
			continue   # only just put back, or driving across it on a road
		if c.bot or RescueDrone.rescue(c) == null:
			c.respawn()


func _on_road(c: RCCar) -> bool:
	var q := PhysicsRayQueryParameters3D.create(c.global_position + c.global_basis.y * 0.5, c.global_position - c.global_basis.y * 1.5)
	q.exclude = [c.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return false
	var n := hit.collider as Node
	while n:
		if String(n.name) == "Roads":
			return true
		n = n.get_parent()
	return false
