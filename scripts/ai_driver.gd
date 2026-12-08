class_name AIDriver
extends Node
## Drives an RCCar around the track like a player would: follows the main
## road (or the high road / grind rail, depending on its plan), slows for
## sharp bends, drifts through long ones to fill boost, boosts on straights,
## balances on rails, steers around cars in front, and resets itself if it
## gets stuck. It "presses buttons" through the car's bot_input, so it can do
## exactly what you can and nothing more.
##
## The RaceManager creates one per AI racer and fills in the routes.

## "main" = always the main road, "high" = crest kicker -> high road,
## "rail" = rail kicker -> grind cable -> high road.
@export var plan := "main"
## 0.85..1.0: how much throttle it uses (1 = flat out like you).
@export var skill := 1.0
## Preferred distance from the road's center line (negative = left).
@export var lane := 0.0

## (Nov 25) Rob-E is about to steal our item: use it now (rob_e.gd).
var panic_fire := false
var car: RCCar
var main_route: Path3D
var high_route: Path3D
## Where the kickers are: offset along the main road and distance from center.
var high_kick_d := -1.0
var high_kick_lateral := 8.0
var rail_kick_d := -1.0
var rail_kick_lateral := 5.0
## Other racers, to steer around.
var others: Array = []
## Set by the RaceManager each second: < 1 eases off when far ahead of you.
var pace := 1.0
## (Nov 18, Phase 4) RaceDifficulty: 0 EZPZ (as before), 1 Tuff-E (drift,
## short cuts and tricks more, items held for a good shot, shields saved),
## 2 Freakin Hard (the same, plus the one `rival`, whose attacks are for the
## players).
var level := 0
var rival := false
## (Dec 7, Rauel Q7) Fodder thinks every 2nd physics step (the cars take
## turns); the car keeps its last buttons in between. 1 = every step.
var think_every := 1
var _held_dt := 0.0

var _stuck_time := 0.0
var _lost_time := 0.0
var _visited_high := false
var _on_high := false
var _avoid := 0.0
var _route_len := 1.0
var _center_time := 0.0   # after a reset, drive down the middle for a while
var _reverse_time := 0.0  # backing away from a wall
var _tries := 0           # back-ups in a row without getting going again
var _plan_off_time := 0.0 # after a crash, take the main road for a while
var _item_hold := 0.0     # how long we've held the current item
## Whether this bot notices gum drops on the road (some don't, now and then).
var _sees_gum := true
var _shake_t := 0.0
var _off_time := 0.0      # seconds spent off the road, outside its barriers
var _off_tick := 0
var _gum_glance := 0.0
var _waiting := false     # holding back for a timed hazard's gap
var _wait_time := 0.0
var _commit_time := 0.0
var _prog_anchor := -1.0  # where along the main road we last made headway
var _prog_time := 0.0     # ...and how long ago


func _ready() -> void:
	process_physics_priority = -10   # think before the car moves this frame
	if main_route:
		_route_len = main_route.curve.get_baked_length()
	if car:
		car.respawned.connect(_on_respawned)


func _physics_process(delta: float) -> void:
	if car == null or main_route == null:
		return
	if think_every > 1:
		_held_dt += delta
		if (Engine.get_physics_frames() + get_instance_id()) % think_every != 0:
			return   # car.bot_input keeps the last step's
		delta = _held_dt
		_held_dt = 0.0
	var input := {}
	if not car.controls_enabled:
		car.bot_input = input
		_stuck_time = 0.0
		return

	var pos := car.global_position
	var main_d := _offset_on(main_route, pos)
	var main_point := main_route.to_global(main_route.curve.sample_baked(main_d))
	_check_progress(delta, main_d)
	var high_d := 0.0
	var high_dist := 999.0
	if high_route:
		high_d = _offset_on(high_route, pos)
		high_dist = high_route.to_global(high_route.curve.sample_baked(high_d)).distance_to(pos)
	_on_high = high_dist < 3.5 and car.is_on_floor()
	if _on_high:
		_visited_high = true
	if car.is_on_floor() and _visited_high and high_dist > 8.0:
		_visited_high = false   # back down on the main road

	if car.is_grinding:
		_balance(input)
		car.bot_input = input
		return
	if car.in_beam():
		# Held in a beam: shake left and right (and jump) to get out.
		_shake_t += delta
		var sgn := 1.0 if fmod(_shake_t, 0.6) < 0.3 else -1.0
		input["steer_left" if sgn > 0.0 else "steer_right"] = 1.0
		if car.beam_kind == "drone" and fmod(_shake_t, 1.0) < 0.1:
			input["jump"] = 1.0
		car.bot_input = input
		return

	# --- Where to aim.
	var speed := car.velocity.length()
	var target: Vector3
	var bend := 0.0
	var high_len := high_route.curve.get_baked_length() if high_route else 0.0
	if _on_high and high_d > high_len - 35.0:
		# End of the high road: it drops onto the main road's edge, so line up
		# with the middle of the main road before going over.
		target = _point_on(main_route, main_d + maxf(12.0, speed * 0.5), 0.0)
	elif _on_high or (_visited_high and not car.is_on_floor() and high_d < high_len - 25.0):
		target = _point_on(high_route, high_d + maxf(14.0, speed * 0.45), 0.0)
		bend = _bend(high_route, high_d, speed)
	elif plan != "main" and not car.is_on_floor() and high_dist < 25.0 and pos.y > main_point.y + 6.0:
		# Flying off a kicker toward the high road: keep lined up with it.
		target = _point_on(high_route, high_d + 20.0, 0.0)
	else:
		var side := _side_route_at(pos, main_point)
		if not side.is_empty():
			# Ended up on a side road (a shortcut, or knocked onto it): follow
			# it to where it comes back, rather than driving at a wall.
			var sr: Path3D = side[0]
			target = _point_on(sr, float(side[1]) + maxf(10.0, speed * 0.45), 0.0)
			bend = _bend(sr, float(side[1]), speed)
		else:
			var lateral := _lane_for(main_d)
			target = _point_on(main_route, main_d + maxf(12.0, speed * 0.5), lateral)
			bend = _bend(main_route, main_d, speed)

	# --- Steering.
	var up := car.global_basis.y
	var fwd := -car.global_basis.z
	var to := target - pos
	to -= up * to.dot(up)
	var ang := fwd.signed_angle_to(to.normalized(), up) if to.length() > 0.1 else 0.0
	var steer := clampf(ang * 2.6 + _whiskers(speed), -1.0, 1.0)
	if not car.is_on_floor():
		steer *= 0.5   # gentle in the air: a hard turn mid-jump lands you off the road
	if car.coffee_left > 0.0:
		# (Nov 18) Black-Coffee in the face: steering worse (late and wobbly).
		var k := clampf(car.coffee_left / 1.0, 0.0, 1.0)
		steer = clampf(steer * lerpf(1.0, 0.45, k) + sin(car.coffee_left * 7.0) * 0.55 * k, -1.0, 1.0)
	if steer > 0.0:
		input["steer_left"] = steer
	else:
		input["steer_right"] = -steer

	# --- Stuck against something: back up, turning the nose toward the road.
	if _reverse_time > 0.0:
		_reverse_time -= delta
		input.clear()
		input["brake"] = 1.0
		if ang > 0.0:
			input["steer_right"] = 1.0   # reversing flips the steering
		else:
			input["steer_left"] = 1.0
		car.bot_input = input
		_check_stuck(delta, 99.0, pos.distance_to(main_point), high_dist)
		return
	# (Getting back up to speed only counts as unstuck once we're also making
	# headway along the road: see _check_progress. Otherwise a car shut out
	# behind a barrier backs off, runs at it again and never gives up.)
	if _stuck_time > 0.7 and car.is_on_floor():
		_stuck_time = 0.0
		_tries += 1
		if _tries >= 3:
			_reset()
		else:
			_reverse_time = 0.9

	# --- Throttle, braking, drifting, boost.
	# Easing off never applies on a stunt line: those need full speed.
	var on_line := _on_high or _visited_high or (plan != "main" and _lane_for(main_d) != _plain_lane(main_d))
	var throttle := skill * (1.0 if on_line else pace)
	if absf(ang) > 0.9 and car.speed > 18.0 and car.is_on_floor():
		input["brake"] = 0.6
		throttle = 0.0
	elif bend > 1.1 and car.speed > 30.0:
		throttle *= 0.75
	input["accelerate"] = throttle
	# Timed hazards (castle hammers, fire arms): see it, read the rhythm,
	# wait for the gap, then commit.
	_waiting = _hazard_ahead(pos, fwd, speed) and _commit_time <= 0.0
	_wait_time = _wait_time + delta if _waiting else 0.0
	_commit_time = maxf(_commit_time - delta, 0.0)
	if _wait_time > 3.0:
		_commit_time = 2.0   # waited long enough: go for it
		_wait_time = 0.0
	if _waiting:
		input["accelerate"] = 0.0
		if car.speed > 10.0:
			input["brake"] = 0.8
	if _on_high and bend > 0.5:
		input["accelerate"] = minf(throttle, 0.8)   # no barriers up there
	var drifting_corner := bend > 0.55 and car.speed > 22.0 and absf(steer) > 0.35 and car.is_on_floor()
	if level >= 1:   # (Tuff-E and up: drift into more corners, for the boost)
		drifting_corner = bend > 0.4 and car.speed > 20.0 and absf(steer) > 0.25 and car.is_on_floor()
	# (Not on narrow roads: boardwalks and bridges have nowhere to slide to.)
	var narrow := main_route.has_method("width_at") and float(main_route.call("width_at", main_d)) < 8.5 and pos.distance_to(main_point) < 8.0
	# Hold a drift only while it's still a drift: off the road or slowed
	# right down, let go so the car can steer back (it used to slide on,
	# full lock, until the stuck timer reset it; Oct 11).
	var keep_drift := car.is_drifting and absf(steer) > 0.2 and car.speed > 20.0 and _off_time <= 0.0
	if not _on_high and not narrow and (drifting_corner or keep_drift):
		input["drift"] = 1.0
	var straight := bend < 0.25 and absf(ang) < 0.15
	var wants_boost := car.boost > (20.0 if pace >= 1.0 or on_line else 60.0)
	if wants_boost and straight and car.is_on_floor() and not car.is_drifting:
		input["boost"] = 1.0
	if plan != "main" and _approaching_kicker(main_d) and car.boost > 5.0:
		input["boost"] = 1.0   # need the speed to make the jump

	_think_item(delta, input, straight and not on_line)
	_think_trick(input)
	car.bot_input = input
	_check_stuck(delta, speed, pos.distance_to(main_point), high_dist)


var _side_routes: Array = []
var _side_routes_found := false


## [route, offset] if we're on one of the track's other roads (not the
## main road or the high road), away from where it joins the main road.
func _side_route_at(pos: Vector3, main_point: Vector3) -> Array:
	if not _side_routes_found:
		_side_routes_found = true
		for n in main_route.get_parent().get_children():
			if n is Path3D and n != main_route and n != high_route and bool(n.get("ai_follow")):
				_side_routes.append(n)
	var main_dist := main_point.distance_to(pos)
	if main_dist < 2.5:
		return []
	for r: Path3D in _side_routes:
		var off := r.curve.get_closest_offset(r.to_local(pos))
		var len := r.curve.get_baked_length()
		if off < 6.0 or off > len - 8.0:
			continue
		var p := r.to_global(r.curve.sample_baked(off))
		if p.distance_to(pos) < 3.5 and p.distance_to(pos) < main_dist - 1.0:
			return [r, off]
	return []


## A timed hazard just ahead that will be in our way when we get there.
## Once we're nearly on it we commit (stopping in the swing is worse).
func _hazard_ahead(pos: Vector3, fwd: Vector3, speed: float) -> bool:
	for h in get_tree().get_nodes_in_group("timed_hazards"):
		var hp: Vector3 = (h as Node3D).global_position
		var to := hp - pos
		to.y = 0.0
		var dist := to.length()
		if dist > 34.0 or dist < 5.0:
			continue
		if to.dot(Vector3(fwd.x, 0, fwd.z)) < dist * 0.5:
			continue
		# Where we'll be as we pass it: our line, level with the hazard.
		var along := Vector3(fwd.x, 0, fwd.z).normalized()
		var spot := pos + along * to.dot(along)
		var eta := maxf(to.dot(along), 0.0) / maxf(speed, 9.0)
		if h.call("danger_at", spot, eta):
			return true
	return false


## Use the item when it would hit someone (after a human-ish pause).
## (Nov 17) Air tricks (tap Y): on a jump with room under it, the bots tap
## one trick after another while there's time for another (not on small hops,
## and not every jump).
var _trick_check := 0
var _trick_jump := false    # this jump: going to trick at all?
var _was_air := false
var _tap_next := false
const TRICK_CHANCE := 0.75

func _think_trick(input: Dictionary) -> void:
	if not car.air_tricks or car.is_on_floor() or car.is_grinding:
		_was_air = false
		return
	if not _was_air:
		_was_air = true
		_trick_jump = randf() < (0.95 if level >= 1 else TRICK_CHANCE)
	if not _trick_jump or car.air_trick != "" or car._air_time < 0.06:
		return
	# Room for a whole trick: well clear of the ground, or still rising.
	_trick_check += 1
	var from := car.global_position + Vector3.UP * 0.3
	var reach := maxf(1.2, -car.velocity.y * RCCar.AIR_TRICK_TIME + 1.0)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * reach)
	q.exclude = [car.get_rid()]
	var room := car.velocity.y > 2.0 or car.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	# A tap is a press: alternate pressed / not pressed so each counts.
	_tap_next = not _tap_next
	if room and _tap_next:
		input["stunt_lock"] = 1.0


## (Nov 28, Rauel Q7) With three slots the AI picks the best item for the
## moment: a shield when someone's on its tail, an attack with someone just
## ahead, otherwise a boost-type item; it switches to it (like the D-pad).
var _pick_t := 0.0
func _pick_slot(delta: float) -> void:
	_pick_t -= delta
	if _pick_t > 0.0:
		return
	_pick_t = 0.7
	var best := car.sel
	var best_score := _slot_score(car.item) + 0.5 if car.item != "" and car.item_roll_left <= 0.0 else -1.0
	for i in 3:
		if i == car.sel or car.slots[i] == "" or car.slot_roll[i] > 0.0:
			continue
		var sc := _slot_score(car.slots[i])
		if sc > best_score:
			best = i
			best_score = sc
	if best != car.sel and car.select_slot(best):
		_item_hold = 0.6   # (ready to use it)


func _slot_score(it: String) -> float:
	match it:
		"shield":
			return 3.0 if _target_behind(25.0, 0.35, 2.0) else 0.2
		"dart", "top", "tornado", "balloon", "dart3", "top3", "bomb", "hammer", "cold":
			return 2.0 if _target_ahead(50.0, 0.15) else 0.4
		"combs", "espresso", "espresso3", "coffee", "gold":
			return 1.0
		"surge":
			return 1.0 if car.is_on_floor() else 0.1
	return 0.5


func _think_item(delta: float, input: Dictionary, clear_straight := false) -> void:
	if car.slots[0] != "" or car.slots[2] != "" or car.slots[1] != "":
		_pick_slot(delta)
	if car.item == "" or car.item_roll_left > 0.0:
		_item_hold = 0.0   # (Nov 17: nothing to use while it's still rolling)
		return
	_item_hold += delta
	if _item_hold < 0.6:
		return
	var fire := false
	var back := false
	var ahead := false
	# Tuff-E and up hold an attack longer, waiting for a good shot.
	var w := 2.0 if level >= 1 else 1.0
	match car.item:
		"shield":
			# Tuff-E and up save it for when someone's on our tail.
			fire = level == 0 or _target_behind(25.0, 0.35, 2.0) or _item_hold > 12.0
		"dart":
			fire = _target_ahead(50.0, 0.1) or _item_hold > 15.0 * w
			if not fire and _item_hold > 3.0 and _target_behind(40.0, 0.1):
				fire = true
				back = true
		"balloon":
			fire = _target_ahead(26.0, 0.2, 12.0)   # where the lob lands
			ahead = fire
			if not fire and (_item_hold > 12.0 * w or (_item_hold > 2.0 and _target_behind(18.0, 0.25, 3.0))):
				fire = true   # drop it in front of whoever's on our tail
		"gum", "gum1":
			if car.gum_drops.is_empty():
				fire = true   # out they come: a defense straight away
			elif _target_ahead(32.0, 0.15, 10.0):
				fire = true   # lob one in front of whoever's ahead
				ahead = true
			elif _item_hold > 2.0 and _target_behind(14.0, 0.25, 3.0):
				fire = true   # drop one in the face of whoever's on our tail
			elif _item_hold > 20.0 * w:
				fire = true
		"surge":
			fire = (clear_straight or _item_hold > 14.0) and car.is_on_floor() and not car.is_grinding
		"drone":
			fire = _item_hold > 1.5 and Weapons.can_use(car)
		"top":
			if _item_hold > 1.2 and TopOfDoom.pick_target(car, false) != null:
				fire = true
			elif _item_hold > 3.0 and _target_behind(30.0, 0.3, 3.0):
				fire = true
				back = true
			elif _item_hold > 14.0 * w:
				fire = true
		"slam":
			# When there's company close by: two cars within 11 m, or one right beside.
			var near := 0
			var closest := INF
			for c in Weapons.cars(car.get_tree()):
				if c == car:
					continue
				var dd := (c as Node3D).global_position.distance_to(car.global_position)
				closest = minf(closest, dd)
				if dd < 11.0:
					near += 1
			fire = near >= 2 or closest < 6.0 or _item_hold > 18.0 * w
			# (Nov 18) Or a Drone Attack / Rob-E coming for us is within reach.
			for g in ["drone_attacks", "rob_e"]:
				for d in car.get_tree().get_nodes_in_group(g):
					if d.get("target") == car and (d as Node3D).global_position.distance_to(car.global_position) < 12.0:
						fire = true
		"tornado":
			fire = _target_ahead(70.0, 0.4, 6.0) or _item_hold > 8.0 * w
		"combs":
			fire = true   # (Nov 17: five honeycombs, use them straight away)
		# (Nov 18) The circling three are a guard: keep them up, fire one
		# when someone's close ahead (or right behind).
		"dart3":
			fire = _target_ahead(30.0, 0.1)
			if not fire and _item_hold > 2.0 and _target_behind(20.0, 0.15):
				fire = true
				back = true
		"top3":
			fire = _item_hold > 1.2 and _target_ahead(60.0, 0.5, 10.0) and TopOfDoom.pick_target(car, false) != null
			if not fire and _item_hold > 2.0 and _target_behind(25.0, 0.3, 3.0):
				fire = true
				back = true
		# (Nov 18, batch 2) Like the dart: at someone ahead; the bomb when
		# someone's close behind (or lobbed at someone just ahead).
		"cold":
			if _target_ahead(70.0, 0.15):
				fire = true
			elif _item_hold > 1.5 and _target_behind(30.0, 0.15):
				fire = true
				back = true
			elif _item_hold > 15.0 * w:
				fire = true
		"coffee":
			fire = (_item_hold > 1.0 and Weapons.racer_ahead(car, 120.0) != null) or _item_hold > 15.0 * w
		"bomb":
			if _target_behind(18.0, 0.3, 4.0):
				fire = true
				back = true
			elif _target_ahead(26.0, 0.3, 4.0):
				fire = true
				ahead = true   # (lobbed ahead)
			elif _item_hold > 18.0 * w:
				fire = true
				back = true
		"wrench":
			fire = car.wrench_left > 0.0 or _target_ahead(30.0, 0.2) or _item_hold > 12.0 * w
		"gold":
			# (Nov 18) Golden Espresso Shot: start it on a straight, then keep tapping.
			fire = car.gold_left > 0.0 or ((clear_straight or _item_hold > 10.0) and car.is_on_floor())
		"espresso", "espresso3":
			# Like Battery Surge: on a straight.
			fire = (clear_straight or _item_hold > 14.0) and car.is_on_floor() and not car.is_grinding
		# (Nov 18, batch 3)
		"hammer":
			fire = _target_ahead(70.0, 0.35, 6.0) or _item_hold > 15.0 * w
		"bee":
			fire = (clear_straight or _item_hold > 12.0) and car.is_on_floor() and not car.is_grinding
		"robe":
			fire = (_item_hold > 1.0 and RobE.pick_target(car, true) != null) or _item_hold > 10.0 * w
		# (Nov 18, last batch)
		"spot":
			var rm := car.get_tree().get_first_node_in_group("race_manager")
			var place: int = rm.place_of(car) if rm and rm.has_method("place_of") else 9
			fire = (_item_hold > 1.0 and place > 3) or _item_hold > 25.0
		"spring":
			fire = car.is_on_floor() and (_ground_danger() or (_item_hold > 15.0 and clear_straight))
		"sus":
			# Huge speed: only where there's room for it (or it's been held a while).
			fire = (clear_straight or _item_hold > 10.0) and car.is_on_floor() and not car.is_grinding
	# (Nov 25) Rob-E is hovering in our face: use it before he takes it.
	if panic_fire:
		panic_fire = false
		fire = true
	if fire:
		input["use_item"] = 1.0
		if back:
			input["aim_back"] = 1.0
		if ahead:
			input["aim_ahead"] = 1.0
		if car.item == "gum" or car.item == "gum1" or OrbitItems.KINDS.has(car.item):
			_item_hold = 0.0   # (a pause before the next one)
		elif car.item == "gold":
			_item_hold = 0.1   # (a tap about every half second)
		elif car.item == "wrench":
			_item_hold = 0.45   # (a short release before the next throw)


## (Nov 18) A ground attack about to get us (for Springy): a Top of Doom
## closing in, a bomb about to blow nearby, the hammer's road roll coming.
func _ground_danger() -> bool:
	if car.top_warning_until > Time.get_ticks_msec():
		for t in car.get_tree().get_nodes_in_group("tops_of_doom"):
			if t.get("target") == car and (t as Node3D).global_position.distance_to(car.global_position) < 18.0:
				return true
	for b in car.get_tree().get_nodes_in_group("da_bombs"):
		if b.get("owner_car") != car and (b as Node3D).global_position.distance_to(car.global_position) < DaBomb.RADIUS + 2.0 \
				and float(b.get("_fuse")) > 0.0 and float(b.get("_fuse")) < 0.4:
			return true
	for h in car.get_tree().get_nodes_in_group("hammer_waves"):
		if h.get("owner_car") != car and h.has_method("front_near") and h.front_near(car, 14.0):
			return true
	return false


func _target_behind(reach: float, cone: float, near := 4.0) -> bool:
	var fwd := car.global_basis.z
	var right := car.global_basis.x
	var up := car.global_basis.y
	for o in others:
		if o == car or not is_instance_valid(o):
			continue
		if rival and not (o as Node).is_in_group("human_cars"):
			continue   # (Freakin Hard's rival: its attacks are for you)
		var rel: Vector3 = (o as Node3D).global_position - car.global_position
		var behind := rel.dot(fwd)
		if behind > near and behind < reach and absf(rel.dot(right)) < 1.2 + behind * cone and absf(rel.dot(up)) < 3.0:
			return true
	return false


func _target_ahead(reach: float, cone: float, near := 4.0) -> bool:
	var fwd := -car.global_basis.z
	var right := car.global_basis.x
	var up := car.global_basis.y
	for o in others:
		if o == car or not is_instance_valid(o):
			continue
		if rival and not (o as Node).is_in_group("human_cars"):
			continue   # (Freakin Hard's rival: its attacks are for you)
		var rel: Vector3 = (o as Node3D).global_position - car.global_position
		var ahead := rel.dot(fwd)
		if ahead > near and ahead < reach and absf(rel.dot(right)) < 1.2 + ahead * cone and absf(rel.dot(up)) < 3.0:
			return true
	return false


## Keep balanced on a grind rail (lean against where it's about to tip).
func _balance(input: Dictionary) -> void:
	var predicted: float = car.grind_balance + 0.35 * float(car.get("_balance_velocity"))
	if predicted > 0.06:
		input["steer_right"] = 1.0
	elif predicted < -0.06:
		input["steer_left"] = 1.0


func _plain_lane(d: float) -> float:
	var saved := plan
	plan = "main"
	var l := _lane_for(d)
	plan = saved
	return l


## Which side of the road to drive on at this point of the main road.
func _lane_for(d: float) -> float:
	var lateral := lane if _center_time <= 0.0 else 0.0
	var plan := self.plan if _plan_off_time <= 0.0 else "main"
	# Hold the kicker's line from well before it until we're off the end.
	if plan == "high" and high_kick_d >= 0.0 and _ahead(d, high_kick_d + 30.0, 0.0, 150.0):
		lateral = high_kick_lateral
	elif plan == "rail" and rail_kick_d >= 0.0:
		if _ahead(d, rail_kick_d + 25.0, 0.0, 70.0):
			lateral = rail_kick_lateral
		elif _ahead(d, rail_kick_d, 45.0, 200.0):
			lateral = -6.0   # boost pad on the climb, then cut across to the kicker
	# Stay on the road where it's narrow.
	var half := 12.0
	if main_route.has_method("width_at"):
		half = float(main_route.call("width_at", d)) * 0.5
	# Lean toward the faster surface (wet sand on the beach).
	if main_route.has_method("line_bias_at") and plan == "main":
		var bias := float(main_route.call("line_bias_at", d))
		if bias != 0.0:
			lateral = lateral * 0.35 + bias
	lateral = clampf(lateral + _avoid, -(half - 3.0), half - 3.0)
	# A post in the road (the castle's fire arms): go round it, close in or
	# wide depending on the driver.
	var hz := _hazard_lane(d)
	if hz != INF:
		lateral = clampf(hz, -(half - 1.4), half - 1.4)
	return lateral


func _hazard_lane(d: float) -> float:
	# The nearest post ahead (or just passing) decides the line.
	var best := INF
	var best_ahead := INF
	for h in get_tree().get_nodes_in_group("timed_hazards"):
		if not h.has_method("pass_offset"):
			continue
		var hp: Vector3 = (h as Node3D).global_position
		var hd := _hazard_offset(h as Node3D, hp)
		var ahead := hd - d
		if ahead < -6.0 or ahead > 34.0 or ahead >= best_ahead:
			continue
		var c := main_route.curve
		var p := c.sample_baked(hd, true)
		var q := c.sample_baked(minf(hd + 1.0, c.get_baked_length()), true)
		var right := (q - p).normalized().cross(Vector3.UP).normalized()
		var lat := (main_route.to_local(hp) - p).dot(right)
		var side := 1.0 if lane >= 0.0 else -1.0
		if h.has_method("pass_side") and float(h.call("pass_side")) != 0.0:
			side = signf(float(h.call("pass_side")))   # only one side is open
		var po := float(h.call("pass_offset", absf(lane) > 2.5))
		if po < 0.0:
			continue   # a hazard to wait out, not to steer round
		best_ahead = ahead
		best = lat + side * po
	return best


## Where a hazard sits along the main road. Worked out once and shared by
## every bot (it only changes if the hazard moves): finding the closest point
## on a long road is slow, and 9-11 bots asked for every post every tick.
static var _hazard_d := {}


func _hazard_offset(h: Node3D, hp: Vector3) -> float:
	var key := h.get_instance_id()
	var e = _hazard_d.get(key)
	if e != null and (e[0] as Vector3).distance_squared_to(hp) < 0.25 and e[2] == main_route:
		return float(e[1])
	var hd := main_route.curve.get_closest_offset(main_route.to_local(hp))
	_hazard_d[key] = [hp, hd, main_route]
	return hd


func _approaching_kicker(d: float) -> bool:
	if _plan_off_time > 0.0:
		return false
	var k := high_kick_d if plan == "high" else rail_kick_d
	return k >= 0.0 and _ahead(d, k, 0.0, 30.0)


## True if `target` is between `near` and `far` units ahead of `d` on the loop.
func _ahead(d: float, target: float, near: float, far: float) -> bool:
	var gap := fposmod(target - d, _route_len)
	return gap >= near and gap <= far


## How much the road turns over the next stretch (radians), looking further
## ahead the faster we go.
func _bend(route: Path3D, d: float, speed: float) -> float:
	var c := route.curve
	var length := c.get_baked_length()
	var span := maxf(20.0, speed * 1.1)
	var a := _tangent(route, d + 6.0, length)
	var b := _tangent(route, d + 6.0 + span, length)
	a.y = 0.0
	b.y = 0.0
	if a.length() < 0.01 or b.length() < 0.01:
		return 0.0
	return absf(a.normalized().signed_angle_to(b.normalized(), Vector3.UP))


func _tangent(route: Path3D, d: float, length: float) -> Vector3:
	var p0 := route.curve.sample_baked(_wrap(route, d, length))
	var p1 := route.curve.sample_baked(_wrap(route, d + 2.0, length))
	return route.global_basis * (p1 - p0)


func _point_on(route: Path3D, d: float, lateral: float) -> Vector3:
	var length := route.curve.get_baked_length()
	var p := route.curve.sample_baked(_wrap(route, d, length))
	var t := route.curve.sample_baked(_wrap(route, d + 1.0, length)) - p
	var right := t.normalized().cross(Vector3.UP).normalized()
	return route.to_global(p + right * lateral)


func _wrap(route: Path3D, d: float, length: float) -> float:
	# The main road is a loop; the high road isn't.
	return fposmod(d, length) if route == main_route else clampf(d, 0.0, length)


func _offset_on(route: Path3D, pos: Vector3) -> float:
	return route.curve.get_closest_offset(route.to_local(pos))


## Nudge sideways around a car close in front, and reset if stuck or lost.
func _check_stuck(delta: float, speed: float, main_dist: float, high_dist: float) -> void:
	_gum_glance -= delta
	if _gum_glance <= 0.0:
		_gum_glance = 2.0
		_sees_gum = randf() < 0.75
	var fwd := -car.global_basis.z
	var right := car.global_basis.x
	var want := 0.0
	for o in others:
		if o == car or not is_instance_valid(o):
			continue
		var rel: Vector3 = (o as Node3D).global_position - car.global_position
		var ahead := rel.dot(fwd)
		var side := rel.dot(right)
		if ahead > 0.0 and ahead < 14.0 and absf(side) < 3.2:
			want = -4.0 if side > 0.0 else 4.0
	# Gum drops on the road ahead: steer round them (most of the time).
	if want == 0.0 and _sees_gum:
		for n in get_tree().get_nodes_in_group("gum_drops"):
			var gd := n as GumDrop
			if gd.state != GumDrop.SET:
				continue
			var rel: Vector3 = gd.global_position - car.global_position
			var ahead := rel.dot(fwd)
			var side := rel.dot(right)
			if ahead > 2.0 and ahead < 22.0 and absf(side) < 2.4:
				want = -3.5 if side > 0.0 else 3.5
				break
	_avoid = move_toward(_avoid, want, 8.0 * delta)

	_center_time = maxf(_center_time - delta, 0.0)
	_plan_off_time = maxf(_plan_off_time - delta, 0.0)
	# (Waiting for a hammer or a fire arm to pass isn't being stuck.)
	_stuck_time = _stuck_time + delta if speed < 4.0 and not _waiting and car.held_left <= 0.0 else 0.0
	var lost := minf(main_dist, high_dist) > 35.0
	_lost_time = _lost_time + delta if lost else 0.0
	# Out past the barriers (scraping along the outside of one, trying to get
	# back in): after a few seconds, put back on the road.
	# (Checked every 6th tick: finding the road's width costs a lookup.)
	_off_tick += 1
	if _off_tick % 6 == 0:
		var outside := false
		if main_dist > 7.0 and high_dist > 8.0 and car.is_on_floor() and car.held_left <= 0.0 and car.cannon_left <= 0.0:
			var md := _offset_on(main_route, car.global_position)
			var half := float(main_route.call("width_at", md)) * 0.5 if main_route.has_method("width_at") else 8.0
			outside = main_dist > half + 4.0 and not _on_any_road()
		_off_time = _off_time + delta * 6.0 if outside else 0.0
	if _off_time > 3.0:
		_off_time = 0.0
		if OS.has_environment("AIDBG"):
			print("AIDBG %s off-road reset at %s main_dist %.1f" % [car.name, car.global_position.round(), main_dist])
		_reset()
		return
	if _stuck_time > 4.0 or _lost_time > 3.0:
		_reset()


## Moving but getting nowhere (circling, pinned somewhere inside something
## that moves, wedged while the wheels spin): if a long while passes without
## 15 m of headway along the road, start again from the checkpoint.
## Going round in circles (a spiral, a loop, back and forth along a wall)
## isn't progress: if the race's own count of how far along we are hasn't
## gone up by 15 m in 25 s, start again from the checkpoint.
var _best_p := -INF
var _best_t := 0.0
var _rm: Node

func _check_circles(delta: float) -> void:
	if _rm == null:
		_rm = get_tree().get_first_node_in_group("race_manager")
		if _rm == null:
			return
	if int(_rm.get("state")) != 1 or car.held_left > 0.0 or car.in_beam():
		_best_t = 0.0
		return
	var p := -INF
	for r in _rm.get("racers"):
		if r.car == car:
			p = float(r.progress)
			if float(r.finish_time) >= 0.0:
				return
			break
	if p > _best_p + 15.0:
		_best_p = p
		_best_t = 0.0
		return
	_best_t += delta
	if _best_t > 25.0:
		_best_t = 0.0
		_best_p = p
		if OS.has_environment("AIDBG"):
			print("AIDBG %s no progress in 25 s at %s" % [car.name, car.global_position.round()])
		_reset()


func _check_progress(delta: float, main_d: float) -> void:
	_check_circles(delta)
	var gain := absf(main_d - _prog_anchor)
	gain = minf(gain, _route_len - gain)
	if _prog_anchor < 0.0 or gain > 15.0 or _waiting or car.held_left > 0.0 or car.cannon_left > 0.0 or car.is_grinding:
		if gain > 15.0:
			_tries = 0
		_prog_anchor = main_d
		_prog_time = 0.0
		return
	_prog_time += delta
	if _prog_time > 12.0:
		_prog_time = 0.0
		_reset()


func _reset() -> void:
	car.respawn()


## Is there road (any RoadPath: main, side, high) right under the car?
func _on_any_road() -> bool:
	var from := car.global_position + car.global_basis.y * 0.8
	var q := PhysicsRayQueryParameters3D.create(from, from - car.global_basis.y * 3.0)
	q.exclude = [car.get_rid()]
	var hit := car.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return false
	var n := hit.collider as Node
	for _i in 3:
		if n == null:
			return false
		if n is Path3D:
			return true
		n = n.get_parent()
	return false


## Back at a checkpoint after a crash or fall: settle down, skip the stunt
## route this time round, drive down the middle for a bit.
func _on_respawned() -> void:
	_best_p = -INF
	_best_t = 0.0
	_prog_anchor = -1.0
	_stuck_time = 0.0
	_lost_time = 0.0
	_tries = 0
	_reverse_time = 0.0
	_visited_high = false
	if car.controls_enabled:
		_center_time = 10.0
		_plan_off_time = 30.0


## Three feelers out the front: steer away from walls, props and cars that
## are about to be hit. Returns a steering nudge (+ = left).
func _whiskers(speed: float) -> float:
	var space := car.get_world_3d().direct_space_state
	var up := car.global_basis.y
	var fwd := -car.global_basis.z
	var origin := car.global_position + up * 0.6 + fwd * 1.2
	var reach := 6.0 + speed * 0.45
	var nudge := 0.0
	for spec in [[0.0, 1.0], [0.42, 0.8], [-0.42, 0.8]]:
		var dir := fwd.rotated(up, spec[0])
		var q := PhysicsRayQueryParameters3D.create(origin, origin + dir * reach * float(spec[1]))
		q.exclude = [car.get_rid()]
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			continue
		var n: Vector3 = hit.normal
		if absf(n.dot(up)) > 0.6:
			continue   # ground or a ramp, fine to drive onto
		var col := hit.collider as Node
		if col and col.get_parent() and col.get_parent().has_method("width_at"):
			continue   # the road's own barriers: the route already keeps us off them
		var closeness := 1.0 - origin.distance_to(hit.position) / (reach * float(spec[1]))
		if spec[0] == 0.0:
			# Straight ahead: turn the way the obstacle's face points (+ = left).
			var side := n.dot(car.global_basis.x)
			nudge += (-1.0 if side > 0.0 else 1.0) * closeness * 1.2
		else:
			nudge += (-1.0 if spec[0] > 0.0 else 1.0) * closeness * 1.0
	return nudge
