extends TutorialMode
## (Nov 25) Racing's tutorial on Backyard Canyon. Steps 1-10 are a race with
## no opponents and no end (99 laps, the lap box hidden): each step's target
## is the next matching spot on the road ahead (Q4). The final lap is a fresh
## one-lap race against 3 slow dummies (the level loads again); not first:
## the reminder, then that lap again (Q7).

const SLOW := 0.6          # the dummies' pace (of their top speed)
const GATE_AHEAD := 45.0
const DART_DUMMY_AHEAD := 55.0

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
			_shots = 0
			_give("espresso3")
		"dart":
			_give("dart")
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


func _give(it: String) -> void:
	car().set_item(it)
	car().item_roll_left = 0.0
	car().item_revealed.emit(it)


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
			# All three used (an item box after doesn't count).
			return _shots >= 3 or (_shots >= 1 and not c.item.begins_with("espresso") and not c.item2.begins_with("espresso"))
		"dart":
			if _dummy and is_instance_valid(_dummy) and _dummy._spin_left > 0.0:
				return true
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
