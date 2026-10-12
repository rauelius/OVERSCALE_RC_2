extends Area3D
## A box round a spiral (a tower's ramp, an atrium's corkscrew) that sends
## any car that falls off it back to its last checkpoint, like a CatchZone.
## A CatchZone lets a car that's driving on a road go on, so it can't tell
## a car that has dropped from an upper turn onto a lower turn (or onto the
## catwalk across the middle) from one driving there: this one remembers the
## height of the road each car was last on, and a car more than `drop`
## below that (falling, or on the floor underneath) is out of bounds.
## Nothing inside the box may go downhill by more than `drop`. A player's
## car is fetched by the rescue drone, the AI racers are just put back (as
## a CatchZone does).

const RescueDrone := preload("res://scripts/rescue_drone.gd")

@export var size := Vector3(40, 40, 40)
## Only cars within this distance of the box's centre line count (0 = the
## whole box), so the box can stand in for a round tower.
@export var radius := 0.0
## How far below the road you were last on counts as having fallen off.
@export var drop := 3.0

var _ref := {}   # car instance id -> height of the road it was last on


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	add_child(cs)
	body_exited.connect(func(b: Node3D): _ref.erase(b.get_instance_id()))


func _physics_process(_delta: float) -> void:
	for b in get_overlapping_bodies():
		var c := b as RCCar
		if c == null or RescueDrone.busy(c):
			continue
		var id := c.get_instance_id()
		var p := c.global_position
		if radius > 0.0 and Vector2(p.x - global_position.x, p.z - global_position.z).length() > radius:
			_ref.erase(id)
			continue
		# Just put back, carried by something, or riding a rail or a wall:
		# start again from here.
		if not _ref.has(id) or c.since_respawn() < 0.6 or c.held_left > 0.0 \
				or c.is_grinding or c.wall_ride_left > 0.0 or c.cannon_left > 0.0 or c.in_beam():
			_ref[id] = p.y
			continue
		if c.is_on_floor() and _on_road(c):
			_ref[id] = p.y
		elif p.y < float(_ref[id]) - drop:
			_ref.erase(id)
			_send_back(c)


## (The same as a CatchZone does with a car that falls into it.)
func _send_back(c: RCCar) -> void:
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
