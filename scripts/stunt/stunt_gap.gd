extends Node3D
## Basher Park: a named GAP (Oct 15, the career doc's "El Viento Gap",
## "Bridge Skid Slide"...). Two zones: the TAKE-OFF and the LANDING. Leave
## the take-off in the air or on a rail (grinding), then land, or grind,
## inside the landing zone within `max_seconds`: the gap's name is scored as
## a trick worth `points` in the combo in progress (it banks with it, the
## multiplier counts it, a bail loses it; in a competition the repetition
## penalty applies). Works in every Basher run (Free Play, career,
## competition). Touching the ground anywhere else first, or running out of
## time, and the attempt is off.
##
## No class_name (see basher_career.gd): builders set the script by path.
## The zones are boxes in this node's space: `takeoff` / `landing` (AABBs:
## position = the box's min corner, size), each turned `takeoff_yaw` /
## `landing_yaw` about its own centre. Or give the node two Area3D children
## named "TakeOff" and "Landing" (with their shapes) and those are used.
## Make the zones tall enough to catch the car (about 3 m over the surface).
## Group "stunt_gaps".

@export var gap_name := "GAP"
@export var points := 1000
@export var max_seconds := 3.0
## A stable id (defaults to the name): repeats and records use it.
@export var gap_id := ""
@export var takeoff := AABB(Vector3(-2, 0, -2), Vector3(4, 3, 4))
@export var takeoff_yaw := 0.0
@export var landing := AABB(Vector3(-2, 0, 8), Vector3(4, 3, 4))
@export var landing_yaw := 0.0
## Grinding into the landing zone counts as landing there.
@export var grind_lands := true

var _take: Area3D
var _land: Area3D
var _in_take := {}     # car -> true
var _in_land := {}
var _armed := {}       # car -> seconds since it left the take-off (-1: still over it)
var _ground_t := {}    # car -> time on the ground outside both zones
var _cool := {}        # car -> seconds before it can score this gap again
## How many times it's been made (this scene).
var made := 0

signal gap_made(car: Node, gap: Node)


func _ready() -> void:
	add_to_group("stunt_gaps")
	if gap_id == "":
		gap_id = gap_name.to_lower().replace(" ", "_")
	_take = get_node_or_null("TakeOff") as Area3D
	if _take == null:
		_take = _zone("TakeOff", takeoff, takeoff_yaw)
	_land = get_node_or_null("Landing") as Area3D
	if _land == null:
		_land = _zone("Landing", landing, landing_yaw)
	for a: Area3D in [_take, _land]:
		a.collision_layer = 0
		a.collision_mask = 1
		a.monitoring = true
		a.monitorable = false
	_take.body_entered.connect(_enter.bind(_in_take))
	_take.body_exited.connect(_exit.bind(_in_take))
	_land.body_entered.connect(_enter.bind(_in_land))
	_land.body_exited.connect(_exit.bind(_in_land))


func _enter(b: Node, inside: Dictionary) -> void:
	if _is_car(b):
		inside[b] = true


func _exit(b: Node, inside: Dictionary) -> void:
	inside.erase(b)


func _zone(n: String, box: AABB, yaw: float) -> Area3D:
	var a := Area3D.new()
	a.name = n
	a.position = box.get_center()
	a.rotation.y = yaw
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = box.size.abs()
	cs.shape = sh
	a.add_child(cs)
	add_child(a)
	return a


func _is_car(b: Node) -> bool:
	return b is RCCar and not (b as RCCar).bot


func _physics_process(delta: float) -> void:
	for c in _cool.keys():
		_cool[c] = float(_cool[c]) - delta
		if float(_cool[c]) <= 0.0:
			_cool.erase(c)
	# Cars over the take-off, in the air or on a rail: armed.
	for c in _in_take.keys():
		if not is_instance_valid(c):
			_in_take.erase(c)
			continue
		var car := c as RCCar
		if _flying(car):
			_armed[car] = -1.0
			_ground_t[car] = 0.0
		elif car.is_on_floor():
			_armed.erase(car)   # still rolling over the take-off
	for c in _armed.keys():
		if not is_instance_valid(c):
			_armed.erase(c)
			continue
		var car := c as RCCar
		if _in_take.has(car):
			continue
		var t := float(_armed[car])
		t = delta if t < 0.0 else t + delta
		_armed[car] = t
		if _in_land.has(car) and (car.is_on_floor() or (grind_lands and car.is_grinding)):
			_armed.erase(car)
			if not _cool.has(car):
				_cool[car] = 1.0
				_made(car)
			continue
		if t > max_seconds:
			_armed.erase(car)
			continue
		if car.is_on_floor() and not car.is_grinding and not _in_land.has(car):
			_ground_t[car] = float(_ground_t.get(car, 0.0)) + delta
			if float(_ground_t[car]) > 0.12:
				_armed.erase(car)   # landed somewhere else
		else:
			_ground_t[car] = 0.0


func _flying(car: RCCar) -> bool:
	return car.is_grinding or not car.is_on_floor()


func _made(car: RCCar) -> void:
	made += 1
	gap_made.emit(car, self)
	var mgr := StuntManager.for_car(get_tree(), car)   # (Hang-Out: that car's player's)
	if mgr and mgr.has_method("gap_made"):
		mgr.call("gap_made", self, car)


## For tests: score it now, as if the car had made it.
func force(car: RCCar) -> void:
	_made(car)
