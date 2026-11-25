class_name RobE
extends Node3D
## (Nov 18, Rauel's Phase 5 batch 3) OH ROB-E: a mini Rob-E (his car model,
## about half a car) flies fast over everything to the nearest racer ahead
## holding an item and steals it: you get it right away (lost if your slot is
## full by then). A rolling item: what it lands on; a circling three: all
## that are left. Nobody ahead has an item: he steals 3 honeycombs from the
## nearest racer ahead and you get them. Shields don't stop him. A
## well-timed Seismic Slam knocks him away (he sparks and flies off).
## (Nov 25, Rauel) First he hovers in front of you, mischievously, for
## TEASE seconds; then he picks his victim (whoever is ahead with an item by
## then), flies to them and hovers in front of their nose for TEASE seconds
## before he grabs. They can still use their item in that time (computer
## racers try it half the time): then he takes 3 honeycombs instead. If they
## finish the race first, he flies off empty-handed.

const ROBE := "res://assets/models/vehicles/mr_e.glb"
@export var cruise_speed := 80.0
@export var height := 5.0
@export var max_time := 18.5   # (Nov 25: 15 s + the two hovers)
const TEASE := 1.75

## (Nov 25) 0: hovering in front of the user, 1: flying to the victim,
## 2: hovering in front of the victim.
var phase := 0
var _phase_t := 0.0
var _forced: RCCar = null
var _forced_combs := false

var owner_car: RCCar
var target: RCCar
var steal_combs := false
var _t := 0.0
var _vel := Vector3.ZERO
var _leaving := false
var _leave_t := 0.0
var _model: Node3D


func launch(car: RCCar) -> void:
	owner_car = car
	add_to_group("rob_e")
	# (Nov 19) Online: the racer the other computer picked. (Nov 25: the
	# victim is picked after the first hover; online it stays theirs.)
	if Weapons.forced_target:
		_forced = Weapons.forced_target
		_forced_combs = Weapons.forced_combs
	global_position = car.global_position + car.global_basis.y * 1.4
	_vel = -car.global_basis.z * maxf(car.speed, 20.0) + Vector3.UP * 8.0
	_model = Weapons.model_sized(ROBE, car.model_length * 0.5)
	add_child(_model)
	Weapons.play_at(car.get_parent(), global_position, "drone_launch", -4.0)


## The nearest racer ahead of `car` (by race place) holding an item, or (not
## `with_item`) just the nearest ahead.
static func pick_target(car: RCCar, with_item: bool) -> RCCar:
	var rm := car.get_tree().get_first_node_in_group("race_manager")
	var my_place: int = rm.place_of(car) if rm and rm.has_method("place_of") else 99
	var best: RCCar = null
	var best_place := -1
	for c in Weapons.cars(car.get_tree()):
		var o := c as RCCar
		if o == null or o == car:
			continue
		if with_item and o.item == "":
			continue
		var place: int = rm.place_of(o) if rm and rm.has_method("place_of") else 1
		if place < my_place and place > best_place:
			best_place = place
			best = o
	return best


## (Nov 25) Now: whoever is ahead with an item, else honeycombs from the
## nearest racer ahead.
func _pick() -> void:
	if _forced and is_instance_valid(_forced):
		target = _forced
		steal_combs = _forced_combs
		return
	target = pick_target(owner_car, true)
	steal_combs = false
	if target == null:
		target = pick_target(owner_car, false)
		steal_combs = true


## (Nov 25) Where he hovers in front of `c`: about a car length ahead of its
## nose at windshield height, bobbing, facing the driver.
func _tease_at(c: RCCar, delta: float) -> void:
	var fwd := -c.global_basis.z
	var p := c.global_position + fwd * (c.model_length * 1.2 + 0.6) + Vector3.UP * (0.9 + sin(_t * 7.0) * 0.15) \
			+ c.global_basis.x * sin(_t * 3.3) * 0.35
	global_position = global_position.lerp(p, 1.0 - exp(-12.0 * delta))
	_vel = c.velocity
	var look := c.global_position + Vector3.UP * 0.6
	if global_position.distance_to(look) > 0.3:
		_model.look_at(look, Vector3.UP)
		_model.rotate_object_local(Vector3.FORWARD, sin(_t * 9.0) * 0.35)   # a cheeky wiggle


## (Nov 25) A racer who has finished the race.
func _finished(c: RCCar) -> bool:
	var rm := c.get_tree().get_first_node_in_group("race_manager")
	if rm == null or not ("racers" in rm):
		return false
	for r in rm.racers:
		if r.get("car") == c:
			return bool(r.get("done", false))
	return false


func _physics_process(delta: float) -> void:
	if owner_car == null:
		return
	_t += delta
	if _leaving:
		_model.rotation.y += delta * 3.0
	if _leaving:
		_leave_t += delta
		_vel = _vel.lerp(Vector3.UP * 14.0 + _vel * Vector3(1, 0, 1), 1.0 - exp(-2.0 * delta))
		global_position += _vel * delta
		if _leave_t > 2.0:
			queue_free()
		return
	_phase_t += delta
	if phase == 0:
		if not is_instance_valid(owner_car):
			knock_away()
			return
		_tease_at(owner_car, delta)
		if _phase_t >= TEASE:
			_pick()
			phase = 1
			_phase_t = 0.0
			_vel = -owner_car.global_basis.z * maxf(owner_car.speed, 20.0) + Vector3.UP * 8.0
			Weapons.play_at(get_parent(), global_position, "drone_launch", -4.0)
		return
	if target == null or not is_instance_valid(target) or _t > max_time or _finished(target):
		knock_away()
		return
	if phase == 2:
		_tease_at(target, delta)
		if _phase_t >= TEASE:
			# Used their item in time? Then it's honeycombs.
			if not steal_combs and target.item == "":
				steal_combs = true
			_grab()
		return
	_model.rotation.y += delta * 3.0
	var tp := target.global_position + target.velocity * 0.2 + Vector3.UP * 1.2
	var to := tp - global_position
	var flat := Vector3(to.x, 0.0, to.z)
	var aim := tp + Vector3.UP * (height if flat.length() > 12.0 else 0.0)
	var want := (aim - global_position).normalized() * (cruise_speed + target.velocity.length())
	_vel = _vel.lerp(want, 1.0 - exp(-5.0 * delta))
	global_position += _vel * delta
	if global_position.distance_to(tp) < 4.0:
		# (Nov 25) In their face for TEASE seconds first; computer racers
		# try to use the item half the time.
		phase = 2
		_phase_t = 0.0
		if target.bot and not steal_combs and target.item != "" and randf() < 0.5:
			var ai := target.get_node_or_null("AIDriver")
			if ai and "panic_fire" in ai:
				ai.panic_fire = true


func _grab() -> void:
	var world := get_parent()
	Weapons.play_at(world, global_position, "zap", -2.0)
	# (Nov 19) Online: the computer that drives the target does the stealing
	# (here he only flies off) and tells the thief's computer what he got.
	var remote_target := target.net_puppet and NetRace.racing()
	if is_instance_valid(owner_car) and not remote_target:
		var it := ""
		var count := 0
		var n := 0
		if not steal_combs and target.item != "":
			it = target.item
			if target.orbit and is_instance_valid(target.orbit):
				count = target.orbit._models.size()
			target.item_roll_left = 0.0
			target.set_item("")
		else:
			n = mini(3, target.combs)
			if n > 0:
				target.lose_combs(n, false)
		if owner_car.net_puppet and NetRace.racing():
			NetRace.send_robbed(owner_car, it, count, n)
		else:
			give(owner_car, it, count, n)
	_leaving = true
	_vel = Vector3(randf_range(-6, 6), 10.0, randf_range(-6, 6))


## What Rob-E took goes to `owner_car`: the item (into a free slot; `count`:
## how many of a circling three were left) or `n` combs.
static func give(owner_car: RCCar, it: String, count: int, n: int) -> void:
	if it != "":
		if owner_car.item == "":
			owner_car.set_item(it)
			owner_car.item_roll_left = 0.0   # (no roll: you see it at once)
			if OrbitItems.KINDS.has(it):
				OrbitItems.deploy(owner_car, it)
				while count > 0 and owner_car.orbit and owner_car.orbit._models.size() > count:
					var m: Node3D = owner_car.orbit._models.pop_back()
					m.queue_free()
				owner_car.item_count_changed.emit(owner_car.orbit._models.size() if owner_car.orbit else 0)
			owner_car.item_revealed.emit(it)
		elif owner_car.item2 == "":
			# (Nov 18) Into the small slot (a circling three starts circling
			# once it moves up).
			owner_car.set_item2(it)
			owner_car.item2_roll_left = 0.0
			owner_car.item2_revealed.emit(it)
		owner_car.item_used.emit("robe_steal")
	elif n > 0:
		owner_car.add_combs(n)
	owner_car.scored_hit.emit()


## Knocked away (a Seismic Slam) or gave up: sparks, then flies off.
func knock_away() -> void:
	if _leaving:
		return
	var p := Weapons.puffs(Color(1.0, 0.75, 0.3, 1.0), 24, 0.4, 0.2)
	p.one_shot = true
	p.explosiveness = 0.95
	p.spread = 180.0
	get_parent().add_child(p)
	p.global_position = global_position
	p.emitting = true
	p.finished.connect(p.queue_free)
	Weapons.play_at(get_parent(), global_position, "drone_hit", -4.0)
	_leaving = true
	_vel = Vector3(randf_range(-6, 6), 12.0, randf_range(-6, 6))
