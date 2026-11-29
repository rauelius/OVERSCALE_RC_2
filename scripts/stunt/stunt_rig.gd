class_name StuntRig
extends Node
## Basher Park's tricks on top of the RACING car's own controls (Oct 8,
## Rauel: "bring in the racing controls and see if we can adjust them to
## work for the skate park"). The car drives exactly as it does in a race:
## RT gas, LT brake, A jump (and double jump), drift and boost, the stick
## turns and flips you in the air, rails catch you and you balance on them.
## This rig only watches what the car does and scores it, plus a few
## mode-only settings:
##   - faster air spins and flips (and spinning doesn't bend your path)
##   - no racing slam (the drift button in the air does nothing here); (Nov 25,
##     Rauel) LB in the air SLAMS instead: tapped, a SLAM BOUNCE (down to the
##     ground and straight back up, the combo going on); held (0.25 s), a SLAM
##     DRIFT (down into a drift: let go for a clean finish that banks it). The
##     car levels out on the way down. RB + the stick rolls (LB no longer does).
##   - rails catch you from further away (more so holding Y)
##   - Y grabs the nearest rail, lip (a ramp's top edge) or edge (a
##     kicker's sides, a container's top edges) and grinds it, left or
##     right with the stick (else the way you're going); holding Y in the
##     air catches lips and edges too (rails catch you anyway)
##   - up a steep ramp and off the top: straight up (vert air) and back
##     down into it
##   - boost flies: the jet pushes along the car's nose (aim the tail at
##     the ground and it lifts you), the stick steers and pitches
##   - the camera stays upright while you flip (Settings: or flips with you)
##   - (Oct 9, from Rauel's Soc-Car controls) the second jump with the stick
##     pushed is a DODGE: a flip that way with a burst of speed; LB/RB in
##     the air roll the car (Nov 25: RB held + the stick left/right)
##   - jump at a wall (touching it, or just off it): WALL JUMP away from it
##   - landing sideways or backwards is fine: the car swings round
##   - (Oct 9, Rauel's physics notes) MANUAL: pull the stick back on the
##     ground and hold it: a wheelie that keeps the combo alive and keeps
##     your speed; balance it with the throttle (more gas lifts the nose,
##     less drops it); tip too far either way and you bail; let the stick
##     go to put the wheels down (banks the combo); jump out of it into the
##     next trick. Straight out of a landing it's a REVERT.
##   - (Oct 14, Rauel's video notes) Y while grinding hops across to a rail
##     nearby (TRANSFER), and a rail that ends at a corner carries you on
##     round it onto the next; quarter pipes at (near) full speed arc you
##     back toward the ramp so you don't hit the wall above, and the stick
##     spins you about the vertical on the way up; jump onto a wall and you
##     plant on it for a moment, climbing a little (A jumps off it), and wall
##     jumps chain from wall to wall to climb; skim a wall at speed and you
##     ride it for a moment; hovering (A held), the stick and the gas fly the
##     car about like a drone; boost and hover use the meter faster the
##     higher you are above where you took off; no speed kick out of a
##     powerslide in this mode.
##   - (Oct 15, Rauel's career doc) DRIVER SPECIALS: two quick direction
##     taps (D-pad or left-stick flicks) then B in the air or Y on a rail:
##     the driver's own scripted trick (StuntSpecials has the list). B no
##     longer boosts in this mode (X does), so B is free for them.
## Tricks: each full flip (front / back), each half turn of spin, BIG AIR,
## each rail (per second), each wall ride, each lip (per second), and a
## POWERSLIDE (a drift straight out of a landing keeps the combo going).
## Each new kind of trick raises the multiplier by 1; the combo banks when
## you're back on your wheels (and not drifting it on); a sloppy landing
## (a flip only half round), a bail off a rail, or a reset loses it.

signal trick_done(label: String, points: int)
signal combo_changed(base: int, mult: int, names: Array)
signal combo_banked(points: int, base: int, mult: int, names: Array)
signal combo_lost(reason: String)
signal signature_done(rail_id: String)
signal manual_changed(active: bool, balance: float)
## A driver special has started (it scores through trick_done when it's
## done: in the air when the move's finished, on a rail when the slide is).
signal special_started(label: String, points: int, kind: String)

const FLIP_POINTS := 200
const SPIN_POINTS := 100          # per half turn
const BIG_AIR_TIME := 1.4         # seconds in the air for BIG AIR
const RAIL_PAY := 50.0            # per second
const LIP_PAY := 50.0
const LIP_PAY_MAX := 5.0
const SLIDE_PAY := 30.0
const SLAM_HOLD := 0.25          # (Nov 25) LB held this long in a slam = slam-drift
const SLIDE_LINK := 0.6           # start drifting this soon after landing to keep the combo
const LOCK_REACH := 4.5
const JET := 1.08                 # boost thrust, x gravity, along the nose
const JET_GROUND := 0.7           # extra when the tail is near the ground
const BOOST_REFILL := 9.0         # meter a second back while not boosting
const TRANSFER_REACH := 10.0      # Y on a rail: hop to another this close
const CORNER_REACH := 2.5         # off a rail's end: the next one this close carries you on
const VERT_ARC_BACK := 5.0        # vert air at full speed lands this far back toward the ramp
const WALL_STICK_TIME := 0.75     # planted on a wall this long at most
const WALL_CLIMB := 5.0           # ...climbing this fast at first
const WALL_HOLD := 0.75           # ...with this much of gravity held off
const WALL_JUMPS_MAX := 12        # wall jumps in one go (each off a different wall)
const WALL_RIDE_TIME := 1.6
const WALL_RIDE_SPEED := 10.0     # skimming a wall at least this fast rides it
const WALL_RIDE_SINK := 1.5       # ...sliding down it no faster than this
const WALL_RIDE_TILT := 0.55      # how far the body tips out from the wall (of the way to upright)
const HOVER_SPEED := 14.0         # hover flying speed (stick / gas)
const HOVER_ACCEL := 2.5
const HOVER_DRIFT := 0.6          # with no input the hover slowly comes to rest
const HOVER_TURN := 2.6           # turning while hovering (spins are 7)
const ALT_FREE := 3.0             # metres above take-off before the meter drains faster
const ALT_SCALE := 2.5           # ...then +1x drain for each this many metres more

var car: RCCar
var enabled := true

var combo_base := 0.0
var combo_ids := {}
var combo_names: Array[String] = []
var best_combo := 0

var _air := false
var _air_t := 0.0
var _last_pitch := 0.0            # the car's flip angle, last tick in the air
var _flips_counted := 0
var _flip_slot := {}
var _flip_count := {}
var _yaw_acc := 0.0
var _yaw_halves := 0
var _spin_slot := -1
var _last_fwd := Vector3.ZERO
var _big_air := false
var _ground_t := 0.0
var _sliding := false
var _slide_slot := -1
var _slide_t := 0.0
var _grinding := false
var _rail_slot := -1
var _rail_t := 0.0
var _rail_start := 0.0
var _walling := false
var _lip: StuntRail = null
var _lip_d := 0.0
var _lip_t := 0.0
var _lip_xf := Transform3D.IDENTITY
var _blend := 1.0
var _blend_from := Transform3D.IDENTITY
var _lock_cool := 0.0
var _emit_t := 0.0
var _floor_n := Vector3.UP
var _floor_age := 9.0
var _vert := false
var _roll_acc := 0.0
var _vert_cool := 0.0
var _wall_n := Vector3.ZERO
var _wall_t := 9.0
var _wall_jumps := 0
var _jumps_after := -1
var _dodge_axis := Vector3.RIGHT
var _dodge_left := 0.0
var _manual := false
var _man_b := 0.0
var _man_v := 0.0
var _man_speed := 0.0
var _man_emit := 0.0
var _man_t := 0.0
var _landing_left := 0.0
var _landing_target := Basis.IDENTITY
var _stick_left := 0.0
var _stick_n := Vector3.ZERO
var _last_stick_n := Vector3.ZERO
var _last_jump_n := Vector3.ZERO
var _base_y := 0.0
var _hover_drain0 := 30.0
var _steer0 := 7.0
## (Nov 25) The slam: 0 none, 1 falling, 2 landed (telling tap from hold).
var _slam := 0
var _slam_hold := 0.0
var _slam_let_go := false
var _hovering := false
var _ref_nose_up := false
# Driver specials (see StuntSpecials).
var _specials := StuntSpecials.Detector.new()
var _sp := {}                     # the special being done ({} = none)
var _sp_t := 0.0
var _sp_basis0 := Basis.IDENTITY  # air: the pose it started from
var _sp_rail_basis := Basis.IDENTITY   # slide: the grinding pose under it (last tick)
var _sp_lift := 0.0               # slide: how far it's raised to sit on the rail
var _sp_void := false             # bailed / hit during it: it won't count
var _clock := 0.0
const WALL_PUSH := 13.0
const DODGE_PUSH := 13.0
const DODGE_TIME := 0.55
const ROLL_SPEED := 18.0   # (Nov 28, Rauel Q22: a barrel roll in ~0.35 s; was 5.5, ~1.1 s)
const MANUAL_PAY := 40.0          # per second
const MANUAL_INSTAB := 1.0        # how fast a lean grows on its own (more the longer you hold it)
const MANUAL_WOBBLE := 0.8
const MANUAL_GAS := 2.4           # how much the throttle moves the balance
const MANUAL_HOLD := 0.35         # the throttle that holds it level


func _ready() -> void:
	car = get_parent() as RCCar
	car.stunt = self
	# Basher Park only: quicker spins and flips, spins don't steer you, no
	# slams, friendlier rails.
	car.air_steer_speed = 7.0
	car.air_turn_response = 12.0
	car.air_carve = 0.0
	car.air_pitch_speed = 8.6
	car.air_flip_guard = 1.0
	# (Oct 11, Rauel: jumps much too high, and "a tiny bit of weight":
	# jump x1.1, was x1.3; a little more gravity and mass.)
	car.jump_velocity *= 1.1
	car.gravity *= 1.1
	car.mass *= 1.15
	car.balance_instability = 2.0
	car.balance_control = 5.5
	car.balance_wobble = 1.0
	car.wall_slam = false
	car.grind_catch_width = 2.0
	car.grind_catch_height = 2.6
	# (Oct 14, Rauel: "in this mode there is no boosting after power
	# slides" - the powerslide still charges the meter and scores.)
	car.drift_kick_min_time = INF
	car.wall_ride_min_speed = WALL_RIDE_SPEED * 0.8
	_hover_drain0 = car.hover_drain
	_steer0 = car.air_steer_speed
	_base_y = car.global_position.y
	car.jumped.connect(_on_jumped)
	# (Oct 15: B no longer boosts here (it did, as in Soc-Car): it's the air
	# specials' button now. X still boosts.)
	car.respawning.connect(_on_respawning)
	# (Nov 20, Rauel: design/basher-big-combo-nov20.md, Q21-Q24/Q33-Q37)
	# Context Y: near a rail it grinds as before; in the air with nothing
	# grindable in reach it's racing's air trick, worth combo points like a
	# flip (racing's chain bonus), no boost. Landing mid-trick is sloppy.
	car.air_tricks = true
	car.trick_by_rig = true
	car.air_trick_boost = 0.0
	car.air_trick_chain_bonus = 0.0
	# (Nov 21, Rauel: "way too strict", 1 in 20 clean) Quicker tricks here,
	# and one 60% round when the wheels come down counts as done (full points).
	car.air_trick_time = 0.45
	car.air_trick_land_ok = 0.6
	car.air_trick_done.connect(_on_air_trick)
	car.air_trick_cut.connect(func():
		_cut = true
		_lose("SLOPPY LANDING"))
	car.bailed.connect(func():
		_sp_void = true
		_lose("BAIL"))
	car.hit_taken.connect(func():
		_sp_void = true
		_lose("SPUN OUT"))
	get_tree().node_added.connect(_on_node_added)


func camera_steady() -> bool:
	# In the air (flipping, spinning, flying) the camera stays upright and
	# you watch the car flip, unless the player chose to flip with it.
	var st := get_node_or_null("/root/Settings")
	if st and str(st.get("basher_cam")) == "follow":
		return false
	# (Oct 24, Rauel: riding a wall, the camera turning on its side with the
	# car was disorienting: it stays upright then too.)
	if _riding_wall():
		return true
	return not car.is_on_floor() and not car.is_grinding


func in_combo() -> bool:
	return not combo_names.is_empty()


func on_rail() -> bool:
	return car.is_grinding


func on_lip() -> bool:
	return _lip != null


## The car asks each tick (the rig never takes the car over now: Y grinds
## the lip instead of holding it).
func take_over(delta: float) -> bool:
	_lock_cool = maxf(_lock_cool - delta, 0.0)
	if not enabled or car.is_grinding:
		return false
	if car._just_pressed("jump") and not car.is_on_floor() and _sp.is_empty():
		if _wall_t < 0.25 and _wall_jumps < WALL_JUMPS_MAX and _new_wall(_wall_n):
			_wall_jump()
		elif car._jumps_left > 0 and _air_t > 0.1:
			var stick := Vector2(car._axis("steer_left", "steer_right"), car._strength("pitch_down") - car._strength("pitch_up"))
			if stick.length() > 0.5:
				_dodge(stick)
	return false


## A wall jump off a different wall from the last one (wall to wall, Mario
## style: you can't climb one wall on its own).
func _new_wall(n: Vector3) -> bool:
	var f := Vector3(n.x, 0, n.z)
	return f.length() > 0.5 and (_last_jump_n == Vector3.ZERO or f.normalized().dot(_last_jump_n) < 0.7)


## Off a wall: away from it and up, turned to face out.
func _wall_jump() -> void:
	var n := Vector3(_wall_n.x, 0, _wall_n.z).normalized()
	if n.length() < 0.5:
		return
	_stick_left = 0.0
	_last_jump_n = n
	var v := car.velocity
	var along := v - n * v.dot(n)
	along.y = 0.0
	car.velocity = n * WALL_PUSH + along * 0.7 + Vector3.UP * car.jump_velocity * 1.1
	var face := (n * WALL_PUSH + along * 0.7).normalized()
	# Turning to face out swings the nose (or tail) through the wall: step
	# out from it first, or the wall shoves the car back along itself and
	# eats half the push (Oct 14: why wall jumps never reached the next wall).
	var was := _flat(-car.global_basis.z)
	car.global_position += n * car.model_length * 0.4 * (1.0 - absf(was.dot(n)))
	car.global_basis = Basis.looking_at(face, Vector3.UP).orthonormalized()
	car.speed = car.velocity.length()
	car._jumps_left = 0       # (this press is the wall jump, not a double jump)
	_jumps_after = 1          # ...but one jump or dodge is left after it
	_wall_t = 9.0
	_wall_jumps += 1
	if not _air:
		_start_air()
	_add_trick("wall_jump", "WALL JUMP", 150)
	car.jumped.emit()


## The Soc-Car dodge: the second jump with the stick pushed. A flip that way
## (forward / back / sideways) and a burst of speed along it.
func _dodge(stick: Vector2) -> void:
	var fwd := Vector3(-car.global_basis.z.x, 0, -car.global_basis.z.z).normalized()
	var right := fwd.cross(Vector3.UP)
	var dir := (fwd * stick.y + right * stick.x).normalized()
	car.velocity = Vector3(car.velocity.x, maxf(car.velocity.y, 0.0) + 2.5, car.velocity.z) + dir * DODGE_PUSH
	car.speed = Vector2(car.velocity.x, car.velocity.z).length()
	car._jumps_left = 0
	# The flip itself: a full turn about the axis across the push.
	_dodge_axis = dir.cross(Vector3.UP).normalized() * -1.0
	_dodge_left = DODGE_TIME
	var label := "FRONT DODGE" if stick.y > 0.5 and absf(stick.x) < 0.5 else ("BACK DODGE" if stick.y < -0.5 and absf(stick.x) < 0.5 else "SIDE DODGE")
	_add_trick("dodge_" + label, label, 120)
	car.jumped.emit()


func _physics_process(delta: float) -> void:
	if car == null or not enabled:
		return
	_settle_landing(delta)
	_trick_look(delta)
	# Driver specials: two taps, then B in the air or Y on a rail.
	_clock += delta
	_specials.poll(car, _clock)
	var special_now := false
	if _sp.is_empty():
		if car._just_pressed("use_item") and _air and not car.is_grinding and not car.is_on_floor():
			special_now = _try_special("B")
		elif car._just_pressed("stunt_lock") and car.is_grinding and _grinding:
			special_now = _try_special("Y")
	_tick_special(delta)
	_tick_slam(delta)
	if car._just_pressed("stunt_lock") and _lock_cool <= 0.0 and not special_now:
		if car.is_grinding:
			if _special_slide():
				_end_special(true)   # (Y again mid-slide: off it, and across)
			_transfer()
		else:
			_grab_nearest()
	# On the ground (riding a wall doesn't count): where you took off from.
	var grounded := car.is_on_floor() and not _riding_wall()
	if grounded or car.is_grinding:
		_base_y = car.global_position.y
	# Walls touched lately (for wall jumps); the jump left after one.
	_wall_t += delta
	if car.is_on_wall() and not car.is_grinding:
		_wall_n = car.get_wall_normal()
		_wall_t = 0.0
		if not car.is_on_floor():
			_touch_wall(_wall_n)
	_tick_wall_plant(delta)
	if car.wall_ride_left > 0.0 and not car.is_grinding and car.global_basis.y.y < 0.9:
		car.velocity.y = maxf(car.velocity.y, -WALL_RIDE_SINK)   # (the wall holds you up)
	# (Oct 23, Rauel: "only the wheels on one side (left or right) are
	# supposed to be on the wall so the car looks angled".) The car still
	# rides the wall as before; its body tips back out from it, about the
	# lower side's wheels, which stay on the wall.
	var tilt := 0.0
	if _riding_wall() and not car.is_grinding:
		var up_here := car.global_basis.inverse() * Vector3.UP
		tilt = -atan2(up_here.x, up_here.y) * WALL_RIDE_TILT
	car.body_roll_extra = tilt
	if grounded:
		_wall_jumps = 0
		_last_jump_n = Vector3.ZERO
		_last_stick_n = Vector3.ZERO
	if _jumps_after >= 0:
		car._jumps_left = _jumps_after
		_jumps_after = -1
	# The dodge's flip, and air roll on LB/RB.
	if _dodge_left > 0.0 and not car.is_on_floor():
		var step := TAU * minf(delta, _dodge_left) / DODGE_TIME
		car.global_basis = (Basis(_dodge_axis, step) * car.global_basis).orthonormalized()
		_dodge_left -= delta
	elif car.is_on_floor():
		_dodge_left = 0.0
	# (Nov 25, Rauel) RB held: the stick left/right rolls (not spins); LB slams.
	var rolling := not car.is_on_floor() and not car.is_grinding and car._pressed("stunt_spin_right") and _slam == 0
	car.air_steer_speed = 0.0 if rolling else (HOVER_TURN if _hovering else _steer0)
	if rolling and _dodge_left <= 0.0 and _sp.is_empty():
		var roll := car._strength("steer_right") - car._strength("steer_left")
		if absf(roll) > 0.2:
			var axis := -car.global_basis.z
			car.global_basis = (Basis(axis, -roll * ROLL_SPEED * delta) * car.global_basis).orthonormalized()
			_roll_acc += roll * ROLL_SPEED * delta
			while absf(_roll_acc) >= TAU:
				_roll_acc -= signf(_roll_acc) * TAU
				_add_trick("roll", "BARREL ROLL", 150)
	_hover(delta)
	_jet(delta)
	_limit_ceiling_motion(delta)
	_vert_cool = maxf(_vert_cool - delta, 0.0)
	if not car.is_grinding:
		_check_lip_launch()
	# Vert air: the stick spins you round the vertical (your nose's axis).
	car.air_yaw_axis = Vector3.UP if _vert and not car.is_on_floor() and not car.is_grinding else Vector3.ZERO
	if grounded:
		_floor_n = car.get_floor_normal()
		_floor_age = 0.0
	else:
		_floor_age += delta
	# Holding Y: rails grab you from even further.
	var magnet := car._pressed("stunt_lock")
	car.grind_catch_width = 3.4 if magnet else 2.0
	car.grind_catch_height = 3.8 if magnet else 2.6
	var on := grounded
	# --- rails (the racing car's own grinding) ---
	if car.is_grinding:
		if not _grinding:
			_start_rail()
		_rail_t += delta
		_last_rail = car._grind_rail as StuntRail
		_last_path = car._grind_rail
		_last_rail_off = car._grind_offset
		combo_base += RAIL_PAY * delta
		_emit_throttled()
		_air = false
		return
	elif _grinding:
		var was := _last_path
		var was_off := _last_rail_off
		_end_rail()
		if _corner_carry(was, was_off):
			return
		# Off the rail: back into the air (or straight onto the ground).
		_start_air()
		return
	# --- wall rides ---
	if car.wall_ride_left > 0.0 and not _walling:
		_walling = true
		_add_trick("wall_ride", "WALL RIDE", 150)
	elif car.wall_ride_left <= 0.0:
		_walling = false
	# --- air ---
	if not on and _manual:
		_end_manual(true, false)   # (jumped out of it: the combo carries on)
	if not on:
		_ground_t = 0.0
		if not _air:
			_air_t += delta
			if _air_t > 0.12:
				_start_air()
				_try_vert()
		if _air:
			_air_t += delta
			_track_air()
		return
	# --- on the ground ---
	if _air:
		var tricked := _air_tricks > 0 or _cut
		_bad_landing = _cut
		_cut = false
		_land()
		if tricked and car._fx:
			if _bad_landing:
				car._fx.bail_puff()
			else:
				car._fx.basher_trick_landing(_air_tricks)
		_air_tricks = 0
	if _slam > 0:
		_slam_landed()
	_ground_t += delta
	_air_t = 0.0
	# --- manuals ---
	if not _manual and car._strength("pitch_up") > 0.6 and absf(car.speed) > 5.0 and not car.is_drifting:
		_start_manual()
	if _manual:
		if car._strength("pitch_up") < 0.3:
			_end_manual(true)
		else:
			_tick_manual(delta)
			return
	# A drift straight out of a landing keeps the combo going (and pays).
	if in_combo():
		if car.is_drifting and (_sliding or _ground_t < SLIDE_LINK):
			if not _sliding:
				_sliding = true
				_slide_t = 0.0
				_add_trick("powerslide", "POWERSLIDE", 0)
				_slide_slot = combo_names.size() - 1
			_slide_t += delta
			combo_base += SLIDE_PAY * delta
			_emit_throttled()
		elif _sliding or _ground_t >= SLIDE_LINK:
			_sliding = false
			_bank()


func _start_manual() -> void:
	_manual = true
	_man_b = randf_range(-0.12, 0.12)
	_man_v = 0.0
	_man_speed = absf(car.speed)
	_man_t = 0.0
	if in_combo() and _ground_t < SLIDE_LINK:
		_add_trick("revert", "REVERT", 100)
	_add_trick("manual", "MANUAL", 0)
	manual_changed.emit(true, _man_b)


func _tick_manual(delta: float) -> void:
	var gas := car._strength("accelerate") - car._strength("brake")
	_man_t += delta
	var harder := 1.0 + _man_t * 0.12
	var push := _man_b * MANUAL_INSTAB * harder + randf_range(-1.0, 1.0) * MANUAL_WOBBLE * harder + (gas - MANUAL_HOLD) * MANUAL_GAS
	_man_v = lerpf(_man_v, push, 1.0 - exp(-4.0 * delta))
	_man_b += _man_v * delta
	if absf(_man_b) >= 1.0:
		_end_manual(false)
		return
	combo_base += MANUAL_PAY * delta
	_emit_throttled()
	# Manuals keep your speed (and don't add to it).
	_man_speed *= 1.0 - 0.03 * delta
	car.speed = signf(car.speed) * minf(absf(car.speed), _man_speed)
	car.body_pitch_extra = 0.32 + _man_b * 0.22
	_man_emit += delta
	if _man_emit > 0.05:
		_man_emit = 0.0
		manual_changed.emit(true, _man_b)


func _end_manual(clean: bool, bank := true) -> void:
	_manual = false
	car.body_pitch_extra = 0.0
	manual_changed.emit(false, 0.0)
	if not clean:
		car.speed *= 0.35
		_lose("BAILED THE MANUAL")
	elif bank:
		_ground_t = SLIDE_LINK   # (wheels down: it banks now)


## (Nov 20, Rauel: design/basher-effects-launch-nov20.md) Racing's trick
## look in Basher Park: the car glows (half strength, racing's orange) while
## it does flips, rolls and spins in the air; sparks on a clean landing; a
## small dust puff on a bad one. Grinds keep their own sparks (Q4).
var _air_tricks := 0
var _bad_landing := false
## (Nov 20, round 2: full glow; CarEffects.trick_gain makes it 1.5x racing.)
const GLOW := 1.0
const AIR_TRICK_CHAIN := 0.5   # each extra air trick in one jump: +50% (Q24)
var _reach_t := 0
var _cut := false   # (landed while racing's air trick was still turning)


func _note_air_trick() -> void:
	if not _air or car.is_grinding:
		return
	_air_tricks += 1
	if car._fx:
		car._fx.basher_trick_glow(_air_tricks)


func _trick_look(delta: float) -> void:
	var want := GLOW if (_air and _air_tricks > 0) or car.air_trick != "" else 0.0
	car.air_trick_glow = move_toward(car.air_trick_glow, want, delta * (8.0 if want > 0.0 else 2.0))
	# Y grinds when a rail is in reach, so no air trick then (Q21). On a
	# rail, Y is the rail's (specials, transfers): never a buffered trick,
	# and the reach is checked again on the first frame off it.
	if car.is_grinding or _grinding:
		car.air_trick_blocked = true
		car._trick_tap_left = 0.0
		_reach_t = 0
	elif _air:
		_reach_t -= 1
		if _reach_t <= 0:
			_reach_t = 3
			car.air_trick_blocked = _rail_in_reach()
	else:
		car.air_trick_blocked = false


func _rail_in_reach() -> bool:
	var p := car.global_position
	for n in get_tree().get_nodes_in_group("grind_rails"):
		var r := n as Path3D
		if r == null or r.curve == null or r.curve.point_count < 2:
			continue
		var o := r.curve.get_closest_offset(r.to_local(p))
		if r.to_global(r.curve.sample_baked(o, true)).distance_to(p) < LOCK_REACH:
			return true
	return false


## (Nov 20, Q29/Q30) A honeycomb during a combo: +10 base points (so the
## multiplier counts); it doesn't keep the combo alive.
const COMB_POINTS := 10.0


func on_comb() -> void:
	if in_combo():
		combo_base += COMB_POINTS
		_emit_combo()


## Racing's air trick, finished: combo points like a flip, more for each
## extra one in the same jump, its name in the combo list (Q22-Q24, Q37).
func _on_air_trick(trick_name: String, chain: int, _boost: float) -> void:
	var pts := FLIP_POINTS * (1.0 + AIR_TRICK_CHAIN * float(maxi(chain - 1, 0)))
	var id := "air_" + str(car._trick_kind_last)
	if not combo_ids.has(id):
		_add_trick(id, trick_name, pts)
	else:
		combo_base += pts
		_note_air_trick()
		combo_names.append(trick_name)
		trick_done.emit(trick_name, int(pts))
		_emit_combo()


func _start_air() -> void:
	_air_tricks = 0
	_air = true
	_air_t = 0.0
	_last_pitch = 0.0
	_flips_counted = 0
	_flip_count.clear()
	_flip_slot.clear()
	_yaw_acc = 0.0
	_yaw_halves = 0
	_spin_slot = -1
	_big_air = false
	_sliding = false
	_ref_nose_up = absf(car.global_basis.z.y) > 0.7
	_last_fwd = _flat(car.global_basis.y) if _ref_nose_up else _flat(-car.global_basis.z)
	_roll_acc = 0.0


func _flat(v: Vector3) -> Vector3:
	var f := Vector3(v.x, 0, v.z)
	return f.normalized() if f.length() > 0.05 else Vector3.ZERO


func _track_air() -> void:
	# Flips: the racing car's own flip angle (stick up / down).
	var p := car._trick_pitch
	if p != 0.0:
		_last_pitch = p
	var full := int(floor(absf(p) / TAU + 0.0001))
	while full > _flips_counted:
		_flips_counted += 1
		_count_flip("frontflip" if p < 0.0 else "backflip")
	# Spins: how far the nose has turned round (flattened), in half turns.
	# Nose up (vert air) it's the roof that goes round.
	var nose_up := absf(car.global_basis.z.y) > 0.7
	var f := _flat(car.global_basis.y) if nose_up else _flat(-car.global_basis.z)
	if nose_up != _ref_nose_up:
		_ref_nose_up = nose_up
	elif f != Vector3.ZERO and _last_fwd != Vector3.ZERO and (nose_up or car.global_basis.y.y > 0.3) and not _special_air():
		# (A special's own turning isn't counted again as spins.)
		_yaw_acc += _last_fwd.signed_angle_to(f, Vector3.UP)
	if f != Vector3.ZERO:
		_last_fwd = f
	var halves := int(floor((absf(_yaw_acc) + deg_to_rad(20.0)) / PI))
	while halves > _yaw_halves:
		_yaw_halves += 1
		_count_spin()
	if not _big_air and _air_t > BIG_AIR_TIME:
		_big_air = true
		_add_trick("big_air", "BIG AIR", 250)


const FLIP_SLOPPY_FROM := 135.0

func _land() -> void:
	_air = false
	# Down in the middle of a special: judged like a flip. Too far round
	# (more than 110 degrees off your wheels) is sloppy; nearly done counts.
	if _special_air():
		var n := car.get_floor_normal() if car.is_on_floor() else Vector3.UP
		if rad_to_deg(car.global_basis.y.angle_to(n)) > FLIP_SLOPPY_FROM:   # (Nov 21: 135, was 110)
			_sp_void = true
			_end_special(false)
			_lose("SLOPPY LANDING")
			return
		_end_special(true)
	# A flip that's only half round when you hit the ground: sloppy.
	# (Nov 21, Rauel: 135-225 degrees; it was 110-250.)
	var rem := rad_to_deg(fposmod(absf(_last_pitch), TAU))
	if rem > FLIP_SLOPPY_FROM and rem < 360.0 - FLIP_SLOPPY_FROM:
		_lose("SLOPPY LANDING")
		return
	# Nearly round counts.
	if rem >= 360.0 - FLIP_SLOPPY_FROM:
		_count_flip("frontflip" if _last_pitch < 0.0 else "backflip")
	# Back down from vert air onto a steep ramp: nose down it, rolling.
	if _vert:
		_vert = false
		var n := car.get_floor_normal() if car.is_on_floor() else Vector3.UP
		var v3 := car.velocity
		var along := v3 - n * v3.dot(n)
		if along.length() > 2.0:
			# A vert landing must immediately point back down the pipe;
			# easing this turn keeps the engine pushing up and relaunches it.
			_landing_left = 0.0
			car.global_basis = Basis.looking_at(along.normalized(), n).orthonormalized()
			car.speed = maxf(v3.length() * 0.9, 8.0)
		_ground_t = 0.0
		return
	# Facing sideways or backwards? Swing round to where you're going.
	var v := Vector3(car.velocity.x, 0, car.velocity.z)
	var fwd := _flat(-car.global_basis.z)
	if v.length() > 4.0 and fwd != Vector3.ZERO and rad_to_deg(fwd.angle_to(v.normalized())) > 25.0:
		var up := car.global_basis.y
		var target := v.normalized()
		target = (target - up * target.dot(up)).normalized()
		if target.length() > 0.5:
			_queue_landing(target, up)
			car.speed = v.length()
	_ground_t = 0.0


func _queue_landing(forward: Vector3, up: Vector3) -> void:
	_landing_target = Basis.looking_at(forward, up).orthonormalized()
	_landing_left = 0.18


func _settle_landing(delta: float) -> void:
	if _landing_left <= 0.0:
		return
	if not car.is_on_floor() or car.is_grinding or absf(car._axis("steer_left", "steer_right")) > 0.2:
		_landing_left = 0.0
		return
	var weight := clampf(delta / _landing_left, 0.0, 1.0)
	car.global_basis = car.global_basis.orthonormalized().slerp(_landing_target, weight).orthonormalized()
	_landing_left = maxf(_landing_left - delta, 0.0)


## A scripted dodge or jet flight already owns pitch. Applying the shared
## stick flip simultaneously doubled rotation and distorted the trick.
func air_pitch_step(delta: float) -> bool:
	if _dodge_left > 0.0 or _flying or car.is_hovering or _special_air():
		return true   # (hovering: the stick flies the car, see _hover)
	var pitch := car._strength("pitch_up") - car._strength("pitch_down")
	if absf(pitch) < 0.15:
		return false
	var origin := car.global_position + Vector3.UP * 0.5
	var q := PhysicsRayQueryParameters3D.create(origin, origin + Vector3.DOWN * car.air_flip_guard)
	q.exclude = [car.get_rid()]
	if not car.get_world_3d().direct_space_state.intersect_ray(q).is_empty() and car.global_basis.y.y < 0.6:
		car._align_up(Vector3.UP, 1.0 - exp(-10.0 * delta))
		return true
	var step := pitch * car.air_pitch_speed * delta
	car.rotate(car.global_basis.x, step)
	car._trick_pitch += step
	if absf(car._trick_pitch) < car.air_glide_range:
		var turned := car.velocity.rotated(car.global_basis.x, step * car.air_glide_follow)
		if step < 0.0 or turned.y <= maxf(car.velocity.y, 0.0):
			car.velocity = turned
	return true


func _count_flip(name: String) -> void:
	var n := int(_flip_count.get(name, 0)) + 1
	_flip_count[name] = n
	var base := "FRONTFLIP" if name == "frontflip" else "BACKFLIP"
	var label: String = base if n == 1 else ({2: "DOUBLE ", 3: "TRIPLE "}.get(n, "%dx " % n) as String) + base
	if n == 1:
		_add_trick(name, label, FLIP_POINTS)
		_flip_slot[name] = combo_names.size() - 1
	else:
		combo_base += FLIP_POINTS
		_note_air_trick()
		var i: int = _flip_slot.get(name, -1)
		if i >= 0 and i < combo_names.size():
			combo_names[i] = label
		trick_done.emit(label, FLIP_POINTS)
		_emit_combo()


func _count_spin() -> void:
	var left := _yaw_acc > 0.0
	var label := "%s %d" % ["LEFT" if left else "RIGHT", _yaw_halves * 180]
	if _spin_slot < 0:
		_add_trick("spin_left" if left else "spin_right", label, SPIN_POINTS)
		_spin_slot = combo_names.size() - 1
	else:
		combo_base += SPIN_POINTS
		_note_air_trick()
		combo_names[_spin_slot] = label
		trick_done.emit(label, SPIN_POINTS)
		_emit_combo()


func _start_rail() -> void:
	_grinding = true
	_rail_t = 0.0
	_rail_start = car._grind_offset
	var r := car._grind_rail as StuntRail
	var id := "rail:" + (r.rail_id if r else "rail")
	_add_trick(id, r.display if r else "RAIL", 0)
	_rail_slot = combo_names.size() - 1


func _end_rail() -> void:
	_grinding = false
	# The signature rail: ridden end to end in one go.
	var r := _last_rail
	if r and r.signature:
		var ln := r.curve.get_baked_length()
		if (_rail_start < 1.5 and _last_rail_off > ln - 1.5) or (_rail_start > ln - 1.5 and _last_rail_off < 1.5):
			signature_done.emit(r.rail_id)
	_last_rail = null


var _last_rail: StuntRail = null
var _last_path: Path3D = null
var _last_rail_off := 0.0


func _add_trick(id: String, label: String, points: float) -> void:
	if not id.begins_with("rail") and id != "big_air" and id != "wall_ride":
		_note_air_trick()
	combo_base += points
	combo_ids[id] = true
	combo_names.append(label)
	trick_done.emit(label, int(points))
	_emit_combo()


func multiplier() -> int:
	return maxi(combo_ids.size(), 1)


func _emit_combo() -> void:
	combo_changed.emit(int(combo_base), multiplier(), combo_names)


func _emit_throttled() -> void:
	_emit_t += get_physics_process_delta_time()
	if _emit_t > 0.1:
		_emit_t = 0.0
		_emit_combo()


func _bank() -> void:
	var pts := int(round(combo_base)) * multiplier()
	if pts > 0:
		best_combo = maxi(best_combo, pts)
		combo_banked.emit(pts, int(round(combo_base)), multiplier(), combo_names.duplicate())
	_clear_combo()


func _clear_combo() -> void:
	combo_base = 0.0
	combo_ids.clear()
	combo_names.clear()
	_spin_slot = -1
	_slide_slot = -1
	_rail_slot = -1
	_flip_slot.clear()
	_emit_combo()


func _lose(reason: String) -> void:
	if reason.contains("LANDING"):
		_bad_landing = true
	elif reason == "BAIL" and _air_tricks > 0:
		# (A crash out of a trick: the puff now, no sparks when it comes down.)
		_air_tricks = 0
		if car._fx:
			car._fx.bail_puff()
	if not in_combo():
		return
	combo_lost.emit(reason)
	_clear_combo()
	_sliding = false


func crashed() -> bool:
	return false


func _on_respawning() -> void:
	_stick_left = 0.0
	car.wall_ride_left = 0.0
	car.body_roll_extra = 0.0
	car.air_yaw_axis = Vector3.ZERO
	_vert = false
	_landing_left = 0.0
	_dodge_left = 0.0
	_flying = false
	_sp = {}
	_specials.clear()
	if _manual:
		_manual = false
		car.body_pitch_extra = 0.0
		manual_changed.emit(false, 0.0)
	_lip = null
	_air = false
	_grinding = false
	_lose("RESET")


# ------------------------------------------------------------ Y: grab and grind
## The nearest rail, lip or edge within reach: grind it, along the stick's
## left/right if it's pushed, else the way the car is going.
func _grab_nearest() -> void:
	var p := car.global_position
	var best: Path3D = null
	var bd := LOCK_REACH
	var off := 0.0
	for n in get_tree().get_nodes_in_group("grind_rails"):
		var r := n as Path3D
		if r == null or r.curve == null or r.curve.point_count < 2:
			continue
		var o := r.curve.get_closest_offset(r.to_local(p))
		var ln := r.curve.get_baked_length()
		o = clampf(o, 0.3, ln - 0.3)
		var q := r.to_global(r.curve.sample_baked(o, true))
		var d := q.distance_to(p)
		if d < bd:
			bd = d
			best = r
			off = o
	if best == null:
		return
	var ln2 := best.curve.get_baked_length()
	var a := best.to_global(best.curve.sample_baked(clampf(off - 0.3, 0.0, ln2), true))
	var b := best.to_global(best.curve.sample_baked(clampf(off + 0.3, 0.0, ln2), true))
	var t := (b - a).normalized()
	var stick := car._axis("steer_right", "steer_left")
	var dir := 1.0
	if absf(stick) > 0.3:
		# Stick right = grind toward the car's right.
		dir = signf(t.dot(car.global_basis.x) * -stick) if absf(t.dot(car.global_basis.x)) > 0.1 else signf(t.dot(-car.global_basis.z))
	else:
		var v := car.velocity
		dir = signf(v.dot(t)) if absf(v.dot(t)) > 1.0 else signf(t.dot(-car.global_basis.z) + 0.001)
	var spd := maxf(Vector3(car.velocity.x, 0, car.velocity.z).length(), 12.0)
	_lock_cool = 0.3
	_air = false
	car.start_grind_on(best, off, dir, spd)
	Weapons.play_at(car.get_parent(), car.global_position, "magnet_lock", -8.0)


## Up a quarter pipe (anything with a lip) and over its top edge: straight
## up into the sky (vert air) to trick, and back down into the pipe,
## instead of rolling out onto the deck. (Y at the top grinds the lip.)
func _check_lip_launch() -> void:
	if _vert_cool > 0.0 or car.velocity.y < 2.0 or car._pressed("stunt_lock"):
		return
	var p := car.global_position
	for n in get_tree().get_nodes_in_group("stunt_rails"):
		var r := n as StuntRail
		if r.kind != "lip" or r.outward == Vector3.ZERO:
			continue
		var o := r.outward.normalized()
		var q := r.point_at(r.closest_offset(p))
		var rel := p - q
		var out := Vector3(rel.x, 0, rel.z).dot(o)
		if out < -2.5 or out > 1.0 or rel.y < -3.0 or rel.y > 3.0:
			continue
		var v := car.velocity
		if v.dot(o) <= 0.0:
			continue
		# (Oct 11: was 1.25x your speed, at least 18 m/s straight up - at full
		# speed ~27 m of air, through the airport hangar's roof.)
		var spd := maxf(v.length() * 0.95, 12.0)
		# Nose straight up, wheels to the wall, a little off it: the car's
		# own driving then carries it up and off (and the air keeps it).
		car.global_basis = Basis.looking_at(Vector3.UP, -o).orthonormalized()
		var shift := -o * (maxf(out + 0.6, 0.0) + 0.3)
		var obstruction := KinematicCollision3D.new()
		if car.test_move(car.global_transform, shift, obstruction):
			shift = obstruction.get_travel()
		car.global_position = p + shift
		car.speed = spd
		# (Oct 14) At full speed, arc back a little toward the ramp so you
		# don't meet the wall above it.
		car.velocity = Vector3.UP * spd - o * _arc_back(v.length(), spd)
		_vert = true
		_vert_cool = 1.2
		if not _air:
			_start_air()
		return


## Off the top of a steep ramp going up: straight up, so you come back down
## into it (vert air) instead of sailing onto the deck.
func _try_vert() -> void:
	if _floor_age > 0.25 or _floor_n.y > 0.55 or car.velocity.y < 3.0:
		return
	var inward := Vector3(_floor_n.x, 0, _floor_n.z).normalized()
	if inward.length() < 0.5:
		return
	car.velocity = Vector3.UP * car.velocity.y + inward * _arc_back(car.velocity.length(), car.velocity.y)
	_vert = true


## Sweep the actual car shape before an upward step, including thin roofs.
func _limit_ceiling_motion(delta: float) -> void:
	if car.velocity.y <= 0.0 or car.is_grinding:
		return
	var hit := KinematicCollision3D.new()
	if car.test_move(car.global_transform, Vector3.UP * (car.velocity.y * delta + 0.08), hit):
		for i in hit.get_collision_count():
			if hit.get_normal(i).y < -0.4:
				car.velocity.y = minf(car.velocity.y, maxf(hit.get_travel().y - 0.08, 0.0) / delta)
				_vert = false
				return


## Boost flies (Basher Park): thrust along the nose, more when the tail is
## near the ground (the jet pushing off it). The meter comes back slowly.
func _jet(delta: float) -> void:
	# Vert air hangs a little at the top (more time for tricks).
	if _vert and not car.is_on_floor() and car.velocity.y > -4.0:
		car.velocity.y += car.gravity * 0.35 * delta
	var flying := car._pressed("boost") and car.boost > 0.0 and not car.is_on_floor() and not car.is_grinding and not _special_air()
	if not flying:
		_flying = false
		# (Nov 25, Rauel: hovering was endless: this refill kept the meter
		# just above empty) No refill while hovering.
		if not car.is_boosting and not car.is_hovering and car.boost < 100.0:
			car._set_boost(minf(car.boost + BOOST_REFILL * delta, 100.0))
		return
	car._set_boost(maxf(car.boost - car.boost_drain_rate * _alt_factor() * delta, 0.0))
	if not _flying:
		_flying = true
		_fly_basis = car.global_basis.orthonormalized()
		_fly_pitch_hold = car._trick_pitch
	# Flown like a plane: stick back/forward pitches the nose and it stays
	# there, left/right turns (banking); no flips counted while flying.
	var pitch := car._strength("pitch_up") - car._strength("pitch_down")
	var turn := car._axis("steer_right", "steer_left")
	var right := _fly_basis.x
	_fly_basis = Basis(right, pitch * FLY_PITCH * delta) * _fly_basis
	_fly_basis = Basis(Vector3.UP, turn * FLY_TURN * delta) * _fly_basis
	_fly_basis = _fly_basis.orthonormalized()
	car.global_basis = _fly_basis
	car._trick_pitch = _fly_pitch_hold
	var nose := -_fly_basis.z
	var push := car.gravity * JET
	# The jet pushing off the ground when the tail's near it.
	var tail := car.global_position + _fly_basis.z * 0.8
	var q := PhysicsRayQueryParameters3D.create(tail, tail + _fly_basis.z * 3.5)
	q.exclude = [car.get_rid()]
	if not car.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
		push += car.gravity * JET_GROUND
	var v := car.velocity + nose * push * delta
	# Lift: the flight path swings round toward where the nose points.
	v = v.lerp(nose * v.length(), 1.0 - exp(-1.6 * delta))
	var cap := car.boost_speed * 1.15
	if v.length() > cap:
		v = v.normalized() * cap
	car.velocity = v
	car.speed = v.length()


var _flying := false
var _fly_basis := Basis.IDENTITY
var _fly_pitch_hold := 0.0
const FLY_PITCH := 1.7
const FLY_TURN := 1.5


# ------------------------------------------------------------ Oct 14 notes
## How much faster the meter goes (boost and hover) for how high you are
## above where you took off (not above sea level): normal for the first
## ALT_FREE metres, then +1x every ALT_SCALE metres, so a full meter can't
## carry you up into the sky.
func _alt_factor() -> float:
	return 1.0 + maxf(car.global_position.y - _base_y - ALT_FREE, 0.0) / ALT_SCALE


## Off a quarter pipe at (near) full speed: the sideways speed back toward
## the ramp that lands you VERT_ARC_BACK metres back from where you left.
func _arc_back(speed_now: float, up_speed: float) -> float:
	var frac := clampf((speed_now - car.max_speed * 0.8) / (car.max_speed * 0.2), 0.0, 1.0)
	var air := 2.0 * maxf(up_speed, 0.0) / maxf(car.gravity * 0.65, 1.0)
	return frac * VERT_ARC_BACK / maxf(air, 0.6)


func _on_jumped() -> void:
	if car.wall_ride_left > 0.0:
		car.wall_ride_left = 0.0   # (jumped off the wall you were riding)


func _riding_wall() -> bool:
	return car.wall_ride_left > 0.0 and car.global_basis.y.y < 0.75


## Hit a wall in the air: skimming it fast, ride it; else plant on it.
func _touch_wall(n: Vector3) -> void:
	if not _air or _vert or _stick_left > 0.0 or car.wall_ride_left > 0.0 or _flying or car.is_hovering or _dodge_left > 0.0 or _special_air():
		return
	var nf := Vector3(n.x, 0, n.z)
	if absf(n.y) > 0.5 or nf.length() < 0.5:
		return
	nf = nf.normalized()
	if _last_stick_n != Vector3.ZERO and nf.dot(_last_stick_n) > 0.7:
		return   # (the wall you just left)
	_last_stick_n = nf
	var v := car.velocity
	var along := v - nf * v.dot(nf)
	along.y = 0.0
	var fwd := _flat(-car.global_basis.z)
	if along.length() >= WALL_RIDE_SPEED and absf(fwd.dot(nf)) < 0.6:
		_start_wall_ride(nf, along)
	else:
		_start_wall_plant(nf)


## Jumped onto a wall: stick to it a moment, climbing a little, then slide;
## A jumps off it (a wall jump: on to the next wall).
func _start_wall_plant(nf: Vector3) -> void:
	_stick_left = WALL_STICK_TIME
	_stick_n = nf
	car.velocity = Vector3(0, maxf(car.velocity.y * 0.4, WALL_CLIMB), 0) - nf * 1.0
	car.speed = 0.0
	car._yaw_rate = 0.0
	_add_trick("wall_plant", "WALL PLANT", 100)


func _tick_wall_plant(delta: float) -> void:
	if _stick_left <= 0.0:
		return
	_stick_left -= delta
	if car.is_on_floor() or car.is_grinding:
		_stick_left = 0.0
		return
	car.velocity.x = -_stick_n.x
	car.velocity.z = -_stick_n.z
	car.velocity.y = maxf(car.velocity.y + car.gravity * WALL_HOLD * delta, -3.0)
	_wall_t = 0.0
	_wall_n = _stick_n


## Skimming a wall at speed: wheels onto it (whichever side faces it) and
## ride along it for WALL_RIDE_TIME (the racing car's wall ride), then drop
## off; A jumps off it.
func _start_wall_ride(nf: Vector3, along: Vector3) -> void:
	car.global_basis = Basis.looking_at(along.normalized(), Vector3.UP).orthonormalized()
	car.wall_ride_left = WALL_RIDE_TIME
	car._slam_normal = nf
	car._slam_left = 0.35
	car._magnet_release_left = 0.0
	car._yaw_rate = 0.0
	car.velocity = along + Vector3.UP * clampf(car.velocity.y, 0.0, 4.0) - nf * 6.0
	car.speed = maxf(along.length(), WALL_RIDE_SPEED)


## Hovering (A held in the air): fly it like a drone - the stick forward /
## back and the gas / brake move it along, left / right turns it, and it
## comes slowly to rest with nothing pressed. The meter drains as before.
func _hover(delta: float) -> void:
	var on := car.is_hovering and not car.is_on_floor() and not car.is_grinding
	if on != _hovering:
		_hovering = on
		car.air_steer_speed = HOVER_TURN if on else _steer0
		if not on:
			car.body_pitch_extra = 0.0
	car.hover_drain = _hover_drain0 * _alt_factor()
	if not on:
		return
	var go := clampf(car._strength("pitch_down") - car._strength("pitch_up") + car._strength("accelerate") - car._strength("brake"), -1.0, 1.0)
	var fwd := _flat(-car.global_basis.z)
	if fwd == Vector3.ZERO:
		return
	var h := Vector3(car.velocity.x, 0, car.velocity.z)
	var rate := HOVER_ACCEL if absf(go) > 0.1 else HOVER_DRIFT
	h = h.lerp(fwd * go * HOVER_SPEED, 1.0 - exp(-rate * delta))
	car.velocity.x = h.x
	car.velocity.z = h.z
	car.speed = h.dot(fwd)
	car.body_pitch_extra = lerpf(car.body_pitch_extra, -0.18 * go, 1.0 - exp(-8.0 * delta))


## (Nov 25, Rauel) LB in the air: slam straight down, the car levelling out on
## the way (a trick half done doesn't count, and isn't sloppy either). What
## happens on landing is _slam_landed()'s. Not in a driver special.
func _tick_slam(delta: float) -> void:
	if _slam == 0:
		if car._just_pressed("stunt_slam") and _air and not car.is_on_floor() and not car.is_grinding \
				and _sp.is_empty() and not car.air_locked:
			_slam = 1
			_slam_hold = 0.0
			_slam_let_go = false
			car.is_hovering = false
			_dodge_left = 0.0
			car.velocity.y = minf(car.velocity.y, -car.slam_speed)
			car.slammed.emit(false)   # (racing's slam look and sound)
		return
	if car._pressed("stunt_slam") and not _slam_let_go:
		_slam_hold += delta
	else:
		_slam_let_go = true
	if _slam == 2:
		_slam_landed()
		return
	if car.is_grinding:
		_slam = 0   # (a rail caught you: grind it)
		return
	if not car.is_on_floor():
		car.velocity.y = minf(car.velocity.y, -car.slam_speed)
		var fwd := _flat(-car.global_basis.z)
		if fwd == Vector3.ZERO:
			fwd = _flat(car.velocity)
		if fwd != Vector3.ZERO:
			var level := Basis.looking_at(fwd, Vector3.UP)
			car.global_basis = car.global_basis.slerp(level, 1.0 - exp(-25.0 * delta)).orthonormalized()
		_last_pitch = 0.0
		car._trick_pitch = 0.0


## Down from a slam: let go already (a tap) = SLAM BOUNCE, straight back up;
## held 0.25 s = SLAM DRIFT into a drift (the stick's way, else the way
## you're turning, else straight). Still held but not long enough yet: wait.
func _slam_landed() -> void:
	if _slam == 1:
		# Down: wheels flat on the ground, whatever was left of the levelling.
		var n := car.get_floor_normal() if car.is_on_floor() else Vector3.UP
		var fwd := _flat(-car.global_basis.z)
		if fwd == Vector3.ZERO:
			fwd = _flat(car.velocity)
		if fwd != Vector3.ZERO:
			fwd = (fwd - n * fwd.dot(n)).normalized()
			car.global_basis = Basis.looking_at(fwd, n).orthonormalized()
	_slam = 2
	if _slam_let_go:
		_slam = 0
		car.bounce_request = true
		_add_trick("slam_bounce", "SLAM BOUNCE", 100)
	elif _slam_hold >= SLAM_HOLD:
		_slam = 0
		var stick := car._strength("steer_left") - car._strength("steer_right")
		var dir := signf(stick) if absf(stick) > 0.3 else (signf(car._yaw_rate) if absf(car._yaw_rate) > 0.2 else 0.0)
		car.is_drifting = true
		car._drift_direction = dir
		car._drift_time = 0.0
		_add_trick("slam_drift", "SLAM DRIFT", 150)


## Y while grinding: hop across to the best rail within TRANSFER_REACH (the
## nearest, a little keener on ones ahead, much keener on the side the stick
## points), carrying on the way you're going.
func _transfer() -> void:
	var cur := car._grind_rail as Path3D
	var p := car.global_position
	var v := car.velocity
	var stick := car._axis("steer_right", "steer_left")   # + = left
	var best: Path3D = null
	var best_s := INF
	var off := 0.0
	var dist := 0.0
	for n in get_tree().get_nodes_in_group("grind_rails"):
		var r := n as Path3D
		if r == null or r == cur or r.curve == null or r.curve.point_count < 2:
			continue
		var ln := r.curve.get_baked_length()
		if ln < 1.2:
			continue
		var o := clampf(r.curve.get_closest_offset(r.to_local(p)), 0.5, ln - 0.5)
		var q := r.to_global(r.curve.sample_baked(o, true))
		var d := q.distance_to(p)
		if d > TRANSFER_REACH:
			continue
		var to := q - p
		var sc := d - clampf(to.dot(v.normalized()), 0.0, 4.0) * 0.4
		if absf(stick) > 0.3:
			sc += -3.0 if signf(to.dot(-car.global_basis.x)) == signf(stick) else 3.0
		if sc < best_s:
			best_s = sc
			best = r
			off = o
			dist = d
	if best == null:
		return
	var spd := maxf(absf(car.speed), 12.0)
	_end_rail()
	_lock_cool = 0.3
	car.start_grind_on(best, off, _ride_dir(best, off, v), spd, clampf(dist / 22.0, 0.15, 0.45), clampf(dist * 0.3, 0.4, 2.5))
	_start_rail()
	_add_trick("transfer", "TRANSFER", 150)
	Weapons.play_at(car.get_parent(), car.global_position, "magnet_lock", -8.0)


## Ran off a rail's end where another starts (a corner): carry on round onto
## it. (Ledges, lips and edges only while Y is held, as when catching them.)
func _corner_carry(was: Path3D, off: float) -> bool:
	if was == null or not is_instance_valid(was) or was.curve == null:
		return false
	var ln := was.curve.get_baked_length()
	if (off > 1.0 and off < ln - 1.0) or car.velocity.y > car.jump_velocity * 0.6:
		return false   # (jumped or fell off mid-rail)
	var p := car.global_position
	var best: Path3D = null
	var bd := CORNER_REACH
	var bo := 0.0
	for n in get_tree().get_nodes_in_group("grind_rails"):
		var r := n as Path3D
		if r == null or r == was or r.curve == null or r.curve.point_count < 2:
			continue
		if r.has_meta("needs_lock") and not car._pressed("stunt_lock"):
			continue
		# (Nov 28, Rauel Q21) A player only carries round a corner with Y held.
		if not car.bot and not car._pressed("stunt_lock"):
			continue
		var rl := r.curve.get_baked_length()
		if rl < 1.2:
			continue
		var o := clampf(r.curve.get_closest_offset(r.to_local(p)), 0.5, rl - 0.5)
		var d := r.to_global(r.curve.sample_baked(o, true)).distance_to(p)
		if d < bd:
			bd = d
			best = r
			bo = o
	if best == null:
		return false
	car.start_grind_on(best, bo, _ride_dir(best, bo, car.velocity), maxf(absf(car.speed), 12.0), 0.12)
	_start_rail()
	return true


## Which way to ride a rail caught at `off`: the way you're moving along it,
## or, caught near one end and moving across it (a corner), away from that end.
func _ride_dir(r: Path3D, off: float, v: Vector3) -> float:
	var ln := r.curve.get_baked_length()
	var a := r.to_global(r.curve.sample_baked(clampf(off - 0.3, 0.0, ln), true))
	var b := r.to_global(r.curve.sample_baked(clampf(off + 0.3, 0.0, ln), true))
	var along := v.dot((b - a).normalized())
	if absf(along) < v.length() * 0.7:
		if off < 2.0:
			return 1.0
		if off > ln - 2.0:
			return -1.0
	return 1.0 if along >= 0.0 else -1.0


# ------------------------------------------------------------ driver specials
## (Oct 15) Two quick taps then B in the air / Y on a rail: the driver's own
## special (StuntSpecials). It takes the car's turning over while it plays
## (a scripted flip / spin / roll, or a slide pose on the rail) and hands it
## back after. It counts once it's done (or nearly done, COUNT_AT, when the
## ground or the rail's end cuts it short) and goes into the combo like any
## trick: banked on a clean landing, lost on a bail or a sloppy landing.
func _try_special(button: String) -> bool:
	if button == "B" and (_flying or car.is_hovering or _dodge_left > 0.0 or _stick_left > 0.0 or car.wall_ride_left > 0.0):
		return false
	var sp := _specials.take(car.driver_id, button, _clock)
	if sp.is_empty():
		return false
	_sp = sp
	_sp_t = 0.0
	_sp_void = false
	_sp_lift = 0.0
	_sp_basis0 = car.global_basis.orthonormalized()
	_sp_rail_basis = _sp_basis0
	_sp_posed = Basis()
	car._yaw_rate = 0.0
	special_started.emit(StuntSpecials.label(sp), int(sp.points), str(sp.kind))
	if button == "B":
		_note_air_trick()   # (an air special; Y specials are on rails)
	return true


var _sp_posed := Basis()          # the pose the rig last put the car in (slides)


func _special_air() -> bool:
	return not _sp.is_empty() and StuntSpecials.is_air(_sp)


func _special_slide() -> bool:
	return not _sp.is_empty() and not StuntSpecials.is_air(_sp)


func _tick_special(delta: float) -> void:
	if _sp.is_empty():
		return
	if _special_air():
		if car.is_on_floor():
			return   # (_land judges it, this tick)
		if car.is_grinding or _stick_left > 0.0 or car.wall_ride_left > 0.0:
			_end_special(true)   # (caught a rail or a wall: cut short)
			return
		_sp_t += delta
		var u := minf(_sp_t / float(_sp.time), 1.0)
		car.global_basis = (_sp_basis0 * StuntSpecials.air_turn(_sp, u)).orthonormalized()
		car._yaw_rate = 0.0
		if u >= 1.0:
			_end_special(true)
		return
	# A slide: off the rail (jumped, ran out, bailed) ends it.
	if not car.is_grinding:
		_end_special(true)
		return
	# The car put itself back in its grinding pose this tick (unless it
	# didn't move at all): the slide pose goes on top of that.
	if not car.global_basis.is_equal_approx(_sp_posed):
		_sp_rail_basis = car.global_basis.orthonormalized()
	else:
		car.global_position -= _sp_rail_basis.y * _sp_lift
	_sp_t += delta
	var u2 := minf(_sp_t / float(_sp.time), 1.0)
	var pose := StuntSpecials.slide_pose(_sp, u2)
	_sp_lift = _lift_for(pose)
	_sp_posed = (_sp_rail_basis * pose).orthonormalized()
	car.global_basis = _sp_posed
	car.global_position += _sp_rail_basis.y * _sp_lift
	if u2 >= 1.0:
		_end_special(true)


## Over (`count`: and it may score, if it got far enough and nothing voided it).
func _end_special(count: bool) -> void:
	if _sp.is_empty():
		return
	var sp := _sp
	var u := _sp_t / maxf(float(sp.time), 0.01)
	_sp = {}
	if StuntSpecials.is_air(sp):
		car._yaw_rate = 0.0
		_ref_nose_up = absf(car.global_basis.z.y) > 0.7
		_last_fwd = _flat(car.global_basis.y) if _ref_nose_up else _flat(-car.global_basis.z)
	else:
		# Back to the car's own grinding pose (it carries on from there).
		car.global_basis = _sp_rail_basis
		car.global_position -= _sp_rail_basis.y * _sp_lift
		_sp_lift = 0.0
	if count and not _sp_void and u >= StuntSpecials.COUNT_AT:
		_add_trick("special:" + str(sp.name), StuntSpecials.label(sp), float(sp.points))
	_sp_void = false


## How far to raise the car so the slide pose sits on the rail (on its roof,
## its side, a bumper) instead of through it.
func _lift_for(pose: Basis) -> float:
	var box: AABB = car._visual_box()
	if box.size == Vector3.ZERO:
		box = AABB(Vector3(-0.4, 0.0, -car.model_length * 0.5), Vector3(0.8, 0.6, car.model_length))
	var low := INF
	for i in 8:
		low = minf(low, (pose * box.get_endpoint(i)).y)
	return maxf(box.position.y - low, 0.0)


## The driver's specials, one per line ("540 Chassis Spin   LEFT, LEFT + B
## (in the air, 3,000)"), for a HUD or menu to show.
func specials_text() -> String:
	return "\n".join(StuntSpecials.describe(car.driver_id if car else ""))


## The pause menu (ModePause) shows this driver's specials beside it, so
## they can be learnt in the run.
func _on_node_added(n: Node) -> void:
	if n is ModePause and car != null and not StuntSpecials.for_driver(car.driver_id).is_empty():
		_add_specials_panel.call_deferred(n)


func _add_specials_panel(m: Node) -> void:
	if not is_instance_valid(m) or car == null:
		return
	var list := StuntSpecials.for_driver(car.driver_id)
	var idx := clampi(car.player_index, 0, 3)
	var p := PRUI.panel(m, Rect2(1050, 210 + idx * 30, 500, 300))
	p.name = "SpecialsPanel"
	var col := VBoxContainer.new()
	col.position = Vector2(20, 12)
	col.add_theme_constant_override("separation", 2)
	p.add_child(col)
	var who := Roster.full_name(Roster.driver(car.driver_id)).to_upper()
	PRUI.label(col, who + ("' SPECIALS" if who.ends_with("S") else "'S SPECIALS"), 28, "heavy", PRUI.AMBER)
	for sp: Dictionary in list:
		PRUI.label(col, str(sp.name), 24, "body")
		PRUI.label(col, "%s   %s   %s pts" % [StuntSpecials.input_text(sp), "in the air" if StuntSpecials.is_air(sp) else "on a rail", StuntSpecials._thousands(int(sp.points))], 19, "medium", PRUI.DIM)
	PRUI.label(col, "Two quick taps on the D-pad or flicks of the left stick,\nthen B in the air or Y while grinding.", 17, "medium", PRUI.DIM)
