class_name Portal
extends Area3D
## Drive in and you're somewhere else, instantly, at the same speed
## (the Wadsworth's old door into the void, and the bright opening back).
## `exit` is the world transform you come out at, facing its -Z.

@export var size := Vector3(10, 8, 3)
@export var exit := Transform3D.IDENTITY
@export var sound := ""

var _recent := {}


func _ready() -> void:
	add_to_group("portal")
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	cs.position.y = size.y * 0.5
	add_child(cs)
	body_entered.connect(_on_body)


## (Nov 29, Rauel Q5-Q8) True if a portal's doorway is within `reach`
## metres ahead of `p` along `dir` (the bee ends before one).
static func ahead(tree: SceneTree, p: Vector3, dir: Vector3, reach: float) -> bool:
	dir.y = 0.0
	if dir.length() < 0.01:
		return false
	dir = dir.normalized()
	for n in tree.get_nodes_in_group("portal"):
		var pt := n as Portal
		if pt == null or not pt.is_inside_tree():
			continue
		var inv := pt.global_transform.affine_inverse()
		var half := pt.size * 0.5 + Vector3(0.5, 1.0, 0.5)
		var steps := 6
		for i in steps + 1:
			var q: Vector3 = inv * (p + dir * reach * float(i) / steps)
			if absf(q.x) <= half.x and q.y >= -2.0 and q.y <= pt.size.y + 2.0 and absf(q.z) <= half.z:
				return true
	return false


func _process(delta: float) -> void:
	for c in _recent.keys():
		_recent[c] = float(_recent[c]) - delta
		if _recent[c] <= 0.0:
			_recent.erase(c)


func _on_body(body: Node) -> void:
	var car := body as RCCar
	if car == null or _recent.has(car):
		return
	_recent[car] = 1.0
	var from := car.global_position
	var spd := maxf(car.speed, 12.0)
	# Keep any sideways offset through the doorway.
	var lp := global_transform.affine_inverse() * car.global_position
	var out := exit
	out.origin += exit.basis.x * clampf(lp.x, -size.x * 0.4, size.x * 0.4)
	car.global_transform = out
	car.velocity = -out.basis.z * spd
	car.speed = spd
	# A shortcut through somewhere else: the race counts the checkpoints it
	# jumps over, and the car's place follows it at once.
	var rm := get_tree().get_first_node_in_group("race_manager")
	if rm and rm.has_method("teleported"):
		rm.teleported(car, from, out.origin)
	car.set_respawn_point(out)
	car.reset_physics_interpolation()
	if not car.bot:
		var cam: Node = null
		for n in get_tree().get_nodes_in_group("chase_camera"):
			if n.get("target") == car:
				cam = n
		if cam == null:
			cam = get_viewport().get_camera_3d()
		if cam and cam.has_method("snap_to_target"):
			cam.call("snap_to_target")
		if sound != "":
			Weapons.play_at(get_parent(), out.origin, sound, 0.0)
