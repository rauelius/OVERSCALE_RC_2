class_name SocAI
extends Node
## A WheelBall opponent (or team-mate). Like every AI here it only presses
## the car's buttons (bot_input), so it plays with exactly the car you have.
##   the one nearest the ball (on its team) goes for it: lines up behind
##     the ball toward the other goal and drives through it, boosting on
##     long straight runs, jumping for a ball in the air in front, and a
##     front dodge into it when it's close (the hard shot)
##   the others support (between the ball and their own goal, a little
##     back) or cover (back near their own goal)
##   ball on the wrong side (between it and its own goal): races back the
##     goal-side way round to get between the ball and the net
##   kickoffs: straight at the ball, boost, dodge into it
##   powerslides through turns to charge boost when it's low (no pads since
##     Oct 11; it still takes a full pad if USE_PADS brings them back)
##   backs out when it's stuck against a wall
##   (Oct 15) now and then, with the ball up in the air near their end, it
##     goes for the 3-point mouth: jumps higher and flies at the ball from
##     below so the hit sends it up (_go_high); the cover car clears a high
##     ball dropping toward its own upper mouth the same way
##   (Oct 15) an opponent carrying the ball: sometimes the attacker tackles
##     instead of going for the ball, boosting into the carrier's body
## A child of the car (SocManager adds it).

const F := preload("res://scripts/soccar/soc_field.gd")

## 0..1: reactions, how readily it boosts and jumps, how well it lines up.
@export var skill := 0.6

var car: RCCar
var rig: SocRig
var ball: SocBall
var manager: Node
var team := 0
var role := "attack"
var kickoff := false
var _stuck_t := 0.0
var _reverse_t := 0.0
var _jump_hold := 0.0
var _dodge_wait := -1.0
var _think := 0.0
var _rng := RandomNumberGenerator.new()
var _aim := Vector3.ZERO
var _go_high := false        ## this attack is for the 3-point mouth
var _high_t := 0.0           ## until it thinks about that again
var _tackle := false         ## going for the carrier (not the ball)
var _tackle_on: RCCar = null ## ...this carrier (decided once per carry)
var high_tries := 0          ## (for the tests) jumps made for an upper shot / clearance
var tackles_tried := 0


func _ready() -> void:
	car = get_parent() as RCCar
	_rng.randomize()


func _physics_process(delta: float) -> void:
	var input := {}
	if rig == null or ball == null or not car.controls_enabled or not car.visible:
		car.bot_input = input
		return
	var pos := car.global_position
	var bp := ball.global_position
	var fwd := -car.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()
	var opp := F.own_goal(1 - team)
	var own := F.own_goal(team)
	var target := bp
	_think -= delta
	# Now and then: this attack is for the 3-point mouth (a clean chance:
	# the ball up in the air near their end, roughly central).
	_high_t -= delta
	if _high_t <= 0.0:
		_high_t = 1.0
		var near_end := absf(bp.x - opp.x) < 34.0 and absf(bp.z) < 18.0
		var up_ball := bp.y > 3.0 or ball.linear_velocity.y > 5.0
		_go_high = role == "attack" and not kickoff and near_end and up_ball and _rng.randf() < 0.25 + 0.4 * skill
	# An opponent carrying the ball: tackle sometimes (decided once a carry).
	var carrier: RCCar = ball.carrier
	var enemy_carry := carrier != null and is_instance_valid(carrier) and carrier != car and manager != null and int((manager.get("teams") as Dictionary).get(carrier, team)) != team
	if not enemy_carry:
		_tackle_on = null
		_tackle = false
	elif _tackle_on != carrier:
		_tackle_on = carrier
		_tackle = _rng.randf() < 0.25 + 0.5 * skill
		if _tackle:
			tackles_tried += 1
	# A high ball dropping toward our own end: the cover car clears it.
	var defend_high := role == "cover" and bp.y > 6.0 and absf(bp.x - own.x) < 30.0 and absf(bp.z) < 16.0 and ball.linear_velocity.x * signf(own.x) > -2.0
	# Where to go.
	if kickoff:
		target = bp
	elif _tackle and role == "attack":
		# Into the carrier's body from the side or behind (the ball's on its
		# nose: meeting that first would only knock the ball, no tackle).
		# In front of it: step aside first, then cut in.
		var cp := carrier.global_position
		var cf := -carrier.global_basis.z
		cf.y = 0.0
		cf = cf.normalized() if cf.length() > 0.1 else Vector3.RIGHT
		var cside := Vector3(-cf.z, 0, cf.x)
		var from := pos - cp
		from.y = 0.0
		var lateral := from.dot(cside)
		var s_side := signf(lateral) if lateral != 0.0 else 1.0
		if from.dot(cf) > -1.0 and absf(lateral) < 7.0 and from.length() < 24.0:
			# Ahead of it or level, close: get out wide on our side first.
			target = cp + cside * s_side * 8.0 - cf * 2.0
		else:
			# Its back half, where it'll be when we get there.
			var cv := carrier.velocity
			var tgo := clampf(from.length() / maxf(car.velocity.length(), 18.0), 0.0, 1.5)
			target = cp - cf * 1.6 + Vector3(cv.x, 0, cv.z) * tgo * 0.6
	elif defend_high:
		# Under it, goal side.
		target = Vector3(lerpf(bp.x, own.x * 0.9, 0.35), 0, clampf(bp.z, -8.0, 8.0))
	elif role == "attack":
		# Lead the ball a little, then line up behind it toward their goal.
		var t := clampf(pos.distance_to(bp) / maxf(car.velocity.length(), 12.0), 0.0, 1.2) * (0.4 + skill * 0.6)
		var lead := bp + ball.linear_velocity * t
		lead.y = maxf(lead.y, SocBall.RADIUS)
		lead = F.clamp_drive_target(lead)
		var shot_dir := (opp - lead)
		shot_dir.y = 0.0
		shot_dir = shot_dir.normalized()
		_aim = shot_dir
		# On the right side of it (it's between us and their goal): drive
		# at it, a touch off-centre so the hit sends it goalward. Else go
		# round, back behind it on the side we're on.
		var to_lead := lead - pos
		to_lead.y = 0.0
		var right_side := to_lead.length() < 0.5 or to_lead.normalized().dot(shot_dir) > 0.1
		if right_side or to_lead.length() < 4.0:
			target = lead
		else:
			var perp := Vector3(-shot_dir.z, 0, shot_dir.x)
			var side := signf((pos - lead).dot(perp))
			side = side if side != 0.0 else 1.0
			target = lead - shot_dir * 9.0 + perp * side * 7.0
	elif role == "support":
		target = bp.lerp(own, 0.45)
		target.x = clampf(target.x, -F.L * 0.5 + 8.0, F.L * 0.5 - 8.0)
	else:
		target = own.lerp(bp, 0.18)
		target.x = own.x * 0.82
	# Low on boost, a full pad near the way: take it (the attacker only if
	# the ball's well away).
	if not kickoff and car.boost < 25.0 and manager and manager.has_method("nearest_full_pad") and (role != "attack" or (pos.distance_to(bp) > 30.0 and car.boost < 15.0)):
		var pad: Vector3 = manager.call("nearest_full_pad", pos)
		if pad != Vector3.INF and pos.distance_to(pad) < (30.0 if role != "attack" else 16.0):
			target = pad
	target = F.clamp_drive_target(target)
	var to := target - pos
	to.y = 0.0
	var dist := to.length()
	var ang := fwd.signed_angle_to(to.normalized(), Vector3.UP) if dist > 0.5 else 0.0
	var steer := clampf(-ang * 2.4, -1.0, 1.0)
	var throttle := 1.0
	# Way behind us and close: reverse round rather than a big loop.
	if absf(ang) > 2.4 and dist < 10.0:
		throttle = -1.0
		steer = -steer
	if role != "attack" and dist < 4.0:
		throttle = 0.0
	# Turning hard near the target: ease off so the turn is tight enough
	# (no circling round the ball forever).
	if throttle > 0.0 and absf(ang) > 0.5 and dist < 20.0:
		throttle = clampf(1.25 - absf(ang) * 0.65, 0.2, 1.0)
		# Coast alone cannot shed enough speed for the new turning radius.
		# Brake before the turn; keep forward steering while slowing down.
		var turn_speed := clampf(dist * 1.5, 6.0, 16.0)
		if car.speed > turn_speed + 2.0:
			throttle = -1.0
	# Stuck (against a wall, in a corner): back out.
	if car.velocity.length() < 2.5 and throttle > 0.0 and car.is_on_floor():
		_stuck_t += delta
	else:
		_stuck_t = 0.0
	if _stuck_t > 1.0:
		_reverse_t = 0.9
		_stuck_t = 0.0
	if _reverse_t > 0.0:
		_reverse_t -= delta
		throttle = -1.0
		steer = -steer
	if throttle > 0.0:
		input["accelerate"] = throttle
	elif throttle < 0.0:
		input["brake"] = -throttle
	if steer < 0.0:
		input["steer_left"] = -steer
	elif steer > 0.0:
		input["steer_right"] = steer
	var on := car.is_on_floor() or car.on_magnetic
	# Powerslide round a tight turn.
	if on and absf(ang) > 0.8 and dist < 20.0 and car.speed > 6.0 and _reverse_t <= 0.0:
		input["drift"] = 1.0
	# Low on boost: slide through any real turn to charge it (Oct 11: the
	# only way to get boost back), and carve a little on long runs.
	elif on and not kickoff and car.boost < 40.0 and car.speed > 9.0 and _reverse_t <= 0.0 and (absf(ang) > 0.35 or (dist > 30.0 and role != "attack")):
		input["drift"] = 1.0
		if absf(ang) <= 0.35:
			var carve := signf(sin(Time.get_ticks_msec() * 0.0021 + float(get_instance_id() % 7)))
			input["steer_left" if carve > 0.0 else "steer_right"] = 0.7
	# Boost: kickoffs, long straight runs at the ball, getting back.
	var boost_ok := car.boost > (5.0 if kickoff else 20.0 - skill * 12.0)
	if boost_ok and absf(ang) < 0.3 and throttle > 0.0 and (kickoff or dist > 20.0 or (role == "attack" and dist < 14.0 and _rng.randf() < skill * 0.2)):
		input["boost"] = 1.0
	# A tackle: boost right into it (a hit needs boost to knock it loose).
	if _tackle and role == "attack" and car.boost > 3.0 and absf(ang) < 0.35 and dist < 30.0 and throttle > 0.0:
		input["boost"] = 1.0
	# Jumps and the dodge into the ball.
	var rel := bp - pos
	var flat := Vector3(rel.x, 0, rel.z)
	var ahead := flat.length() > 0.1 and fwd.dot(flat.normalized()) > 0.85
	if _jump_hold > 0.0:
		_jump_hold -= delta
		input["jump"] = 1.0
	if _dodge_wait >= 0.0:
		_dodge_wait -= delta
		if _dodge_wait < 0.0 and not on:
			input["jump"] = 1.0
			input["pitch_down"] = 1.0
	elif on and ahead and _think <= 0.0 and not (_tackle and role == "attack"):
		var close := flat.length()
		var high := rel.y
		var stalled := role == "attack" and close < 5.0 and high < 3.2 and car.velocity.length() < 6.0 and _stuck_t > 0.35
		if stalled or (kickoff and close < 9.0) or (role == "attack" and close < 6.5 and high < 3.2 and car.velocity.length() > 14.0 and _rng.randf() < 0.5 + skill * 0.5):
			# The front dodge into it.
			_jump_hold = 0.06
			_dodge_wait = 0.12
			_think = 1.2
		elif role == "attack" and close < 9.0 and high > 3.5 and high < 9.0 and ball.linear_velocity.y < 6.0 and _rng.randf() < skill:
			_jump_hold = 0.22
			_think = 1.4
			if high > 6.0 and car.boost > 20.0:
				_dodge_wait = -1.0
		elif (_go_high or defend_high) and close < 12.0 and high > 3.5 and high < 15.0 and car.boost > 15.0:
			# Up after it (the upper mouth, or clearing ours): a full jump,
			# then the air boost below does the rest.
			_jump_hold = 0.22
			_think = 1.6
			high_tries += 1
	# In the air going for a high ball: nose up a touch and boost at it.
	var flying_high := (_go_high or defend_high) and rel.y > 1.0 and flat.length() < 14.0 and car.boost > 5.0
	if not on and not rig.in_dodge() and (flying_high or (role == "attack" and rel.y > 2.0 and flat.length() < 10.0 and car.boost > 10.0 and skill > 0.5)):
		var nose := -car.global_basis.z
		# Going for the upper mouth: at a point a little under the ball, so
		# the touch sends it up.
		var want := (rel - Vector3.UP * (0.9 if _go_high else 0.0)).normalized()
		if nose.dot(want) > 0.75:
			input["boost"] = 1.0
		if want.y > nose.y + 0.1:
			input["pitch_up"] = 0.6
	_think_trick(delta, input, on, (bp - pos).length(), ang)
	car.bot_input = input


## (Nov 20, Rauel's Wheel-Ball tricks) Only well away from the ball, and
## better bots more: now and then a hop on a straight run, then a trick
## while there's room for a whole one (they fill the orange meter by the
## same rules as yours). Not on kickoffs, tackled, carrying or charged.
const TRICK_FAR := 22.0
var _trick_hop_t := 0.0
var _tap_next := false
var trick_hops := 0          ## (for the tests)

func _think_trick(delta: float, input: Dictionary, on: bool, dist: float, ang: float) -> void:
	if kickoff or _tackle or dist < TRICK_FAR or rig.is_tackled() or rig.carrying or rig.is_charged():
		return
	# Far off, don't fill it to full (the charge would run out before the ball).
	if dist > 35.0 and rig.meter() > 0.75:
		return
	if on:
		_trick_hop_t -= delta
		if _trick_hop_t <= 0.0:
			_trick_hop_t = 1.0
			if absf(ang) < 0.25 and car.speed > 8.0 and _jump_hold <= 0.0 and _dodge_wait < 0.0 and _rng.randf() < skill * 0.35:
				_jump_hold = 0.22
				trick_hops += 1
		return
	if rig.in_dodge() or car.air_trick != "" or _dodge_wait >= 0.0 or car._air_time < 0.04:
		return
	var from := car.global_position + Vector3.UP * 0.3
	var reach := maxf(1.2, -car.velocity.y * RCCar.AIR_TRICK_TIME + 1.0)
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * reach, 1)
	q.exclude = [car.get_rid()]
	var room := car.velocity.y > 2.0 or car.get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	_tap_next = not _tap_next
	if room and _tap_next:
		input["stunt_lock"] = 1.0
