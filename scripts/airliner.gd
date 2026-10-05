class_name Airliner
extends Node3D
## The airliner at Falcon Field. When the race starts it is still far off,
## gliding in over the airport; it eases into formation alongside the drone
## network and holds there, cargo nose up, so the course can run through
## it. It keeps "flying": engines turning, the hull riding a gentle bob,
## cloud wisps streaming past (children named "Bob" and "Fans" move).
## The node's saved transform is the docked one.

@export var arrive_from := Vector3(0, 220, 1700)   ## offset at the start
@export var arrive_time := 18.0

var _t := 0.0
var _docked: Transform3D
var _bob: Node3D
var _fans: Array[Node3D] = []


func _ready() -> void:
	_docked = transform
	if OS.has_environment("POCKET_DOCKED"):
		_t = arrive_time   # tests and screenshots: already in formation
	_bob = get_node_or_null("Bob") as Node3D
	var fans := get_node_or_null("Fans")
	if fans:
		for f in fans.get_children():
			_fans.append(f as Node3D)
	_place()


func _place() -> void:
	var k := clampf(_t / arrive_time, 0.0, 1.0)
	var e := 1.0 - pow(1.0 - k, 3.0)    # fast, then easing into formation
	transform = Transform3D(_docked.basis, _docked.origin + arrive_from * (1.0 - e))


func _physics_process(delta: float) -> void:
	_t += delta
	if _t <= arrive_time + 0.1:
		_place()
	if _bob:
		_bob.position = Vector3(0, sin(_t * 0.6) * 0.25, 0)
		_bob.rotation = Vector3(sin(_t * 0.45) * 0.004, 0, sin(_t * 0.37) * 0.006)
	for f in _fans:
		f.rotate_object_local(Vector3.FORWARD, delta * 25.0)


func docked() -> bool:
	return _t >= arrive_time
