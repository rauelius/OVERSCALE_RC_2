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
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	cs.position.y = size.y * 0.5
	add_child(cs)
	body_entered.connect(_on_body)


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
