class_name TrafficCar
extends AnimatableBody3D
## A civilian vehicle (I-84, Berlin Turnpike): a moving obstacle, not a simulation. It
## drives along `path` (a Path3D) at a steady speed in a fixed lane
## (`lane` = -1..1 across the road's usable width, which follows the
## track's road width at that point via `route`), and at the end of the
## path it starts over from the beginning. Patterned, so you learn it.
## Running into one costs you speed and shoves you aside; the AI steers
## round it like a post.
## Its look: with `kind` set, TrafficLook dresses it (the Nolen_ cars, our
## trucks and buses; Oct 13) and the collider is fitted to that; with no
## `kind`, the track generator's mesh children are its look and the box
## collider is `size`.

@export var path: NodePath
@export var route: NodePath          ## the main road (for its width)
@export var route_from := 0.0        ## where `path` starts along the main road
@export var speed := 20.0
@export var lane := 0.5
@export var start_at := 0.0          ## distance along the path at the start
@export var size := Vector3(2.4, 1.8, 5.0)
@export var merge_from := 0.0        ## lane at the path's start (merging cars)
@export var merge_len := 0.0         ## over this distance it eases into `lane`
## "car", "police", "limo", "wagon", "truck", "bus_school", "bus_city"
## (TrafficLook.dress), or "" for the generator's own meshes.
@export var kind := ""
@export var look_index := 0          ## which car model (kind "car")
@export var paint := Color(0, 0, 0, 0)   ## alpha 0 = the kind's own colour
@export var sticker := ""            ## a bumper sticker (the wagon)

var _p: Path3D
var _r: RoadPath
var _d := 0.0
var _len := 1.0
var _hit := {}
var _wheels: Array = []              ## [[Node3D, radius], ...] (they turn)
## (Nov 21, Rauel: on I-84 the traffic shoved the field about at the start)
## Ghosts: from the countdown until GHOST_TIME seconds after GO the racers
## drive through traffic (it looks the same; the AI still steers round it).
## A racer inside it when it turns solid stays a ghost to it until clear.
const GHOST_TIME := 10.0
var ghost := false
var _rm: Node
var _ghost_for := {}                 ## car -> true: still passing through


func _ready() -> void:
	add_to_group("timed_hazards")
	collision_layer = 1
	collision_mask = 0
	sync_to_physics = false
	if kind != "":
		var look := TrafficLook.dress(self, kind, look_index, size, paint, sticker)
		size = look.size
		_wheels = look.wheels
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	cs.position.y = size.y * 0.5
	add_child(cs)
	_p = get_node_or_null(path) as Path3D
	_r = get_node_or_null(route) as RoadPath
	if _p:
		_len = _p.curve.get_baked_length()
	_d = start_at
	_place()
	_rm = _find_rm()
	_set_ghost(_rm != null)


func _find_rm() -> Node:
	var n: Node = get_parent()
	while n:
		var rm := n.get_node_or_null("RaceManager")
		if rm:
			return rm
		n = n.get_parent()
	return null


func _set_ghost(on: bool) -> void:
	ghost = on
	collision_layer = 0 if on else 1


## Ghost time's up: solid, except to a racer still inside it.
func _ghost_check() -> void:
	if not ghost:
		return
	if _rm == null or not is_instance_valid(_rm):
		_set_ghost(false)
		return
	var st := int(_rm.get("state"))
	if st == RaceManager.State.COUNTDOWN or st == RaceManager.State.INTRO or float(_rm.get("race_time")) < GHOST_TIME:
		return
	for c in Weapons.cars(get_tree()):
		if _inside(c as RCCar):
			_ghost_for[c] = true
			(c as RCCar).add_collision_exception_with(self)
	_set_ghost(false)


func _inside(car: RCCar) -> bool:
	var lp := to_local(car.global_position)
	return absf(lp.x) < size.x * 0.5 + 1.0 and absf(lp.z) < size.z * 0.5 + 1.2 and lp.y > -1.0 and lp.y < size.y + 1.0


func danger_at(_pos: Vector3, _ahead: float) -> bool:
	return false


func pass_offset(wide: bool) -> float:
	return size.x * 0.5 + (3.4 if wide else 2.4)


func _lane_now() -> float:
	if merge_len > 0.0 and _d < merge_len:
		return lerpf(merge_from, lane, smoothstep(0.0, 1.0, _d / merge_len))
	return lane


func _place() -> void:
	if _p == null:
		return
	var c := _p.curve
	var d := fposmod(_d, _len)
	var p := _p.to_global(c.sample_baked(d, true))
	var q := _p.to_global(c.sample_baked(minf(d + 1.0, _len), true))
	if d + 1.0 > _len:
		q = p + (p - _p.to_global(c.sample_baked(d - 1.0, true)))
	var fwd := (q - p).normalized()
	var right := fwd.cross(Vector3.UP).normalized()
	var half := 6.0
	if _r:
		var rd := _r.curve.get_closest_offset(_r.to_local(p))
		half = maxf(_r.width_at(rd) * 0.5 - size.x * 0.5 - 1.2, 0.0)
	global_transform = Transform3D(Basis.looking_at(fwd, Vector3.UP), p + right * _lane_now() * half)


func _physics_process(delta: float) -> void:
	_d += speed * delta
	for w: Array in _wheels:
		(w[0] as Node3D).rotation.x -= speed / float(w[1]) * delta
	if _d >= _len:
		_d -= _len
		_hit.clear()
	_place()
	_ghost_check()
	if ghost:
		return
	# Bumping into it: you lose speed and slide off it.
	for c in Weapons.cars(get_tree()):
		var car := c as RCCar
		var lp := to_local(car.global_position)
		if _ghost_for.has(car):
			if _inside(car):
				continue
			_ghost_for.erase(car)
			if is_instance_valid(car):
				car.remove_collision_exception_with(self)
		if absf(lp.x) < size.x * 0.5 + 1.0 and absf(lp.z) < size.z * 0.5 + 1.2 and lp.y > -1.0 and lp.y < size.y + 1.0:
			if _hit.has(car) and float(_hit[car]) > 0.0:
				continue
			_hit[car] = 0.6
			car.speed *= 0.7
			var side := signf(lp.x) if absf(lp.x) > 0.2 else 1.0
			car.velocity += global_basis.x * side * 7.0
			Weapons.play_at(self, car.global_position, "land", -4.0)
	for k in _hit.keys():
		_hit[k] = float(_hit[k]) - delta
