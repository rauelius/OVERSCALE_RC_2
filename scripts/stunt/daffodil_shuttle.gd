extends Area3D
## Basher Park, Daffodil Festival: the shuttle stop at the end of the
## shuttle loop (Rauel's design doc: "a signed return trigger takes the car
## back to the overlook while the same timer continues"; "use a fixed
## three-second shuttle return"). Drive into the stop and the shuttle takes
## you: the car is held out of sight for `ride_seconds`, the HUD says where
## you're going, then you're set down at `exit` (the Castle Craig deck),
## facing the opening line. The run clock never stops.

@export var size := Vector3(10, 7, 8)
@export var ride_seconds := 3.0
## Where the shuttle puts you down (facing its -Z).
@export var exit := Transform3D.IDENTITY

var _busy := {}


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	cs.position.y = size.y * 0.5
	add_child(cs)


# (Polled, like DropReset: a car that was already inside still counts.)
func _physics_process(_delta: float) -> void:
	for b in get_overlapping_bodies():
		var car := b as RCCar
		if car and car.since_respawn() > 0.5 and not _busy.has(car) and car.held_left <= 0.0:
			_ride(car)


func _ride(car: RCCar) -> void:
	_busy[car] = true
	var stamp: int = car._last_respawn_ms
	var mgr := StuntManager.for_car(get_tree(), car)   # (Hang-Out: that car's player's)
	if mgr:
		var hud: Variant = mgr.get("hud")
		if hud is Node and (hud as Node).has_method("message"):
			(hud as Node).call("message", "SHUTTLE", "Back up to Castle Craig", PRUI.AMBER, ride_seconds)
	Weapons.play_at(get_parent(), car.global_position, "bridge_bell", -4.0)
	car.hold(ride_seconds + 0.5)
	car.freeze()
	car.visible = false
	await get_tree().create_timer(ride_seconds).timeout
	# (Unless something else already put the car back meanwhile.)
	if is_instance_valid(car) and car._last_respawn_ms == stamp:
		car.warp_to(exit)
	if is_instance_valid(car):
		car.visible = true
	_busy.erase(car)
