extends TutorialMode
## (Nov 25) Racing's tutorial on Backyard Canyon. Steps 1-10 are a race with
## no opponents and no end (99 laps, the lap box hidden): each step's target
## is the next matching spot on the road ahead (Q4). The final lap is a fresh
## one-lap race against 3 slow dummies (the level loads again); not first:
## the reminder, then that lap again (Q7).

const SLOW := 0.6          # the dummies' pace (of their top speed)
const GATE_AHEAD := 45.0
const DART_DUMMY_AHEAD := 55.0
## (Dec 1, Rauel Q33-Q37) The dummy drives on ahead of you, about this far,
## down the middle of the road, until your dart hits it: it waits if you
## stop and never lets you pass.
const DUMMY_GAP := 20.0
var _dummy_off := -1.0

var rm: RaceManager
var final_race := false
var _acc := 0.0
var _flag := false
var _pad_was := 0.0
var _combs0 := 0
var _shots := 0
var _dummy: RCCar
var _dart_gone := 0.0
var _gate: Node3D
var _go_t := -1.0
var _said_43 := false
var _retry := false
static var retry_lap := false


func car() -> RCCar:
	return rm.car if rm else null


func setup() -> void:
	rm = manager as RaceManager
	final_race = Tutorial.resume == "final"
	rm.laps = 1 if final_race else 99
	Tutorial.hold_start = true   # (the countdown waits for the intro / the grid lines)
	rm.car.air_trick_done.connect(func(_n, _c, _b): _flag = true)
	rm.car.slammed.connect(func(_w): _flag = true)
	rm.car.item_used.connect(func(it: String):
		if it.begins_with("espresso"):
			_shots += 1)
	_slow_bots.call_deferred()


func _physics_process(_delta: float) -> void:
	# (Q4) No lap count until the final lap (the HUD keeps setting it).
	if rm and not final_race:
		var lap_box = rm.hud.get("_lap_box")   # (the lap art and its label)
		if lap_box and (lap_box as Control).visible:
			(lap_box as Control).visible = false


func _slow_bots() -> void:
	for r in rm.racers:
		var c := r.car as RCCar
		if c.bot:
			c.max_speed *= SLOW
			c.boost_speed *= SLOW
			var ai := c.get_node_or_null("AIDriver")
			if ai:
				ai.set("level", 0)


func hold(on: bool) -> void:
	Tutorial.hold_start = on
	if on and rm and rm.state == RaceManager.State.RACING:
		rm.car.controls_enabled = false
	elif not on and rm and rm.state == RaceManager.State.RACING and not _finished():
		rm.car.controls_enabled = true


# ------------------------------------------------------------ the road
func _route() -> Path3D:
	return rm.main_route


func _ahead(d: float) -> Array:
	var r := _route()
	var off := rm._offset_of(car().global_position) + d
	var len := r.curve.get_baked_length()
	var p := r.to_global(r.curve.sample_baked(fposmod(off, len)))
	var p2 := r.to_global(r.curve.sample_baked(fposmod(off + 2.0, len)))
	return [p, (p2 - p).normalized()]


# ------------------------------------------------------------ steps
func step_lines(id: String, lines: Array, resumed: bool) -> Array:
	if id != "final":
		return lines
	# 39-40 react to the dart here; 41-42 on the new grid; 43 after GO.
	if not resumed:
		return lines.slice(0, 2)
	if retry_lap:
		return []
	return lines.slice(2, 4)


func begin_step(id: String, resumed: bool) -> void:
	_acc = 0.0
	_flag = false
	if resumed and id != "final":
		Tutorial.hold_start = false   # (Restart this step: no intro, straight to GO)
	match id:
		"drive":
			var a := _ahead(GATE_AHEAD)
			_gate = ring(a[0], a[1], 3.6)
		"boost", "hover":
			car()._set_boost(100.0)
		"pad":
			_pad_was = car()._pad_boost_left
		"combs":
			car().combs = 0
			car().combs_changed.emit(0)
			_combs0 = 0
		"espresso":
			# (Rauel, Nov 25) Both slots x3 (6 shots); the meter emptied so the
			# first shot visibly fills it. Kept there till 3 are used (_keep).
			_shots = 0
			car()._set_boost(0.0)
			_give("espresso3")
			_give2("espresso3")
		"dart":
			_give("dart")
			_give2("")
			_spawn_dummy()
		"final":
			if resumed:
				_retry = retry_lap
				retry_lap = false
				_go_t = -1.0
				_said_43 = _retry


func lines_over(id: String) -> void:
	if id == "final" and final_race:
		Tutorial.hold_start = false   # (go on green)


## An item straight into the big slot (no roll); a circling three starts
## circling, as when an item box's roll ends (that was missing: Rauel, Nov 25,
## the Espresso x3 was used up on the first press).
func _give(it: String) -> void:
	car().set_item(it)
	car().item_roll_left = 0.0
	if OrbitItems.KINDS.has(it):
		OrbitItems.deploy(car(), it)
	car().item_revealed.emit(it)


func _give2(it: String) -> void:
	var c := car()
	if it == "":
		# (Nov 28: three slots) Clear every slot but the selected one.
		for i in 3:
			if i != c.sel:
				c.slots[i] = ""
				c.slot_roll[i] = 0.0
		c._slots_emit()
		return
	c.set_item2(it, true)


## (Rauel, Nov 25: tutorial only) The step's item stays: an item box, a
## spin-out, anything that changes the slots puts it back at once (Q2, Q9,
## Q10, Q16): Espresso x3 in both slots, a full 3 again (Q3, Q4); the dart
## in the big slot, the small one empty. A thrown dart that missed: another
## 3 s after the slot empties (Q17).
func _keep(id: String) -> void:
	var c := car()
	match id:
		"espresso":
			if c.item != "espresso3" or c.orbit == null or not is_instance_valid(c.orbit):
				_give("espresso3")
			if c.item2 != "espresso3":
				# (An item box: Q4, a full 3 again in both.)
				_give2("espresso3")
				_give("espresso3")
		"dart":
			if c.item != "" and c.item != "dart":
				_give("dart")
			if c.item2 != "":
				_give2("")


func _spawn_dummy() -> void:
	if _dummy and is_instance_valid(_dummy):
		_dummy.queue_free()
	_dummy = (load("res://scenes/car.tscn") as PackedScene).instantiate() as RCCar
	_dummy.name = "TutorialDummy"
	_dummy.bot = true
	_dummy.use_garage = false
	Garage.apply(_dummy, 0)
	_dummy.paint_color = Color(0.85, 0.85, 0.9)
	rm.get_parent().add_child(_dummy)
	var a := _ahead(DART_DUMMY_AHEAD)
	var p := ground_at(a[0]) + Vector3.UP * 0.4
	_dummy.warp_to(Transform3D(Basis.looking_at(a[1], Vector3.UP), p))
	_dummy.controls_enabled = false
	_dummy_off = -1.0


## (Dec 1, Rauel Q33-Q37) Keep the dummy DUMMY_GAP ahead of you on the
## route's middle line: it moves with you, waits when you stop.
func _hold_dummy(delta: float) -> void:
	if _dummy == null or not is_instance_valid(_dummy) or car() == null:
		return
	var r := _route()
	var L := r.curve.get_baked_length()
	var me := rm._offset_of(car().global_position)
	if _dummy_off < 0.0:
		_dummy_off = rm._offset_of(_dummy.global_position)
	var gap := fposmod(_dummy_off - me, L)
	if gap > L * 0.5:
		gap -= L   # (it's behind you: catch up in front)
	var was := _dummy_off
	if gap < DUMMY_GAP:
		_dummy_off = fposmod(me + DUMMY_GAP, L)
	var moved := fposmod(_dummy_off - was, L)
	var p := r.to_global(r.curve.sample_baked(_dummy_off))
	var p2 := r.to_global(r.curve.sample_baked(fposmod(_dummy_off + 2.0, L)))
	var fwd := p2 - p
	fwd.y = 0.0
	if fwd.length() < 0.01:
		return
	fwd = fwd.normalized()
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 20.0, p + Vector3.DOWN * 40.0)
	q.exclude = [car().get_rid(), _dummy.get_rid()]
	var hit := _dummy.get_world_3d().direct_space_state.intersect_ray(q)
	var g: Vector3 = hit.position if not hit.is_empty() else p
	_dummy.global_transform = Transform3D(Basis.looking_at(fwd, Vector3.UP), g + Vector3.UP * 0.4)
	_dummy.velocity = fwd * (moved / maxf(delta, 0.001))
	_dummy.speed = moved / maxf(delta, 0.001)


func check(id: String, delta: float) -> bool:
	var c := car()
	if c == null:
		return false
	match id:
		"drive":
			return at_ring(_gate, 6.0)
		"drift":
			return c.is_drifting and c._drift_time >= 1.0
		"boost":
			if c.is_boosting:
				_acc += delta
			return _acc >= 1.0
		"pad":
			var now := c._pad_boost_left
			var hit := now > 0.0 and _pad_was <= 0.0
			_pad_was = now
			return hit
		"combs":
			return c.combs - _combs0 >= 4
		"hover":
			if c.is_hovering:
				_acc += delta
			return _acc >= 0.5
		"trick", "slam":
			return _flag
		"espresso":
			if _shots >= 3:
				return true   # (Q6: 3 shots, wherever they came from)
			_keep(id)
			return false
		"dart":
			if _dummy and is_instance_valid(_dummy) and _dummy._spin_left > 0.0:
				return true
			_hold_dummy(delta)
			_keep(id)
			# (Q6) Missed: another dart.
			if c.item == "" and c.item2 == "":
				_dart_gone += delta
				if _dart_gone > 3.0:
					_dart_gone = 0.0
					_give("dart")
			else:
				_dart_gone = 0.0
			return false
		"final":
			if not final_race:
				return runner._lines_over   # (the reaction lines, then the new race: after_step)
			if rm.state == RaceManager.State.RACING and _go_t < 0.0:
				_go_t = 0.0
			if _go_t >= 0.0:
				_go_t += delta
				if _go_t > 4.0 and not _said_43:
					_said_43 = true
					runner.say("tut_racing_43")
			if _finished():
				if rm.place_of(c) == 1:
					return true
				_lap_again()
	return false


func reminder_ok(id: String) -> bool:
	if id == "final":
		return final_race and rm.state == RaceManager.State.RACING and rm.place_of(car()) > 1
	return true


func after_step(id: String) -> bool:
	if id == "final" and not final_race:
		_fresh_race()
		return true
	return false


func _finished() -> bool:
	return not rm.humans.is_empty() and bool(rm.humans[0].get("done", false))


var _restarting := false


## Not first at the line: the reminder, then the lap again (Q7).
func _lap_again() -> void:
	if _restarting:
		return
	_restarting = true
	runner.queue.append_array(runner.steps[runner.step].reminder)
	await get_tree().create_timer(4.5).timeout
	retry_lap = true
	_fresh_race()


func _fresh_race() -> void:
	Tutorial.resume = "final"
	Tutorial.launch(get_tree())


func end_step(id: String) -> void:
	super.end_step(id)
	if id == "dart" and _dummy and is_instance_valid(_dummy):
		_dummy.queue_free()
	if id == "":
		Tutorial.hold_start = false
