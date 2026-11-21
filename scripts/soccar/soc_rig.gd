class_name SocRig
extends Node
## Soc-Car's controls on top of the racing car (Rauel's Soc-Car design doc,
## Oct 9; "very much the same as Basher Park"). This rig tunes the shared
## controller's steering, powerslide, aerial moves and resources for this mode
## only:
##   RT gas, LT brake / reverse, left stick steer (in the air: pitch & yaw)
##   A jump (hold for a little more height). Once you leave the ground (a
##     jump, or just driving off something) you have DODGE_WINDOW to press A
##     again: a second jump, or with the stick pushed a DODGE that way
##   X boost along the nose, on the ground and in the air (100 lasts ~3 s)
##   LB / RB powerslide on the ground; nothing in the air (Nov 20, Rauel: it
##     used to roll the car)
##   Select (R) ball camera on / off (Nov 20, Rauel: was Y); right stick looks round
##   Y in the air: Racing's air tricks; they fill the orange meter (see
##     TRICK_FILL; design/wheelball-tricks-nov20.md)
## (Oct 14, Rauel: the buttons as in Racing, boost on X and the powerslide on
## the drift button, LB / RB; they were B boost, X powerslide and LB / RB
## air roll, which he found too close to another game and no use here.)
## Boost comes from the 33 you start each kickoff with and from
## powersliding (Rauel, Oct 11: no pads): SLIDE_CHARGE a second at speed in
## a full-lock slide, less when slow or sliding straight, and a little from
## each flip (FLIP_BOOST; none from drafting). The arena's walls hold the car (you
## can drive up them) until you slow right down or jump off.
##
## Boost and dodges (Rauel's Oct 11 write-ups), in this game's units:
##   BOOST is a steady push along the car's nose every tick it's held and the
##   meter lasts (ground, air, mid-dodge). It can't raise the speed ALONG THE
##   NOSE past the boost cap (sideways or dodge speed isn't clipped by it).
##   Let go or run dry and the push stops; the speed stays, and drag,
##   gravity and grip take over.
##   SUPERSONIC: boosting up to top speed sets off a sonic boom (shockwave,
##   flash, boom, camera kick) and a trail while it lasts; it ends below
##   SUPERSONIC_OFF of top speed.
##   A DODGE picks one of 8 directions from the stick (local to the car; how
##   far it's pushed doesn't matter), adds a one-tick DODGE_IMPULSE that way
##   (it can go past the boost cap for a moment) and turns the car a full
##   circle about the matching axis at a fixed rate over DODGE_TIME, with
##   normal air control off. Pull the stick the other way in the first
##   DODGE_CANCEL_TIME to cancel it: the turn stops, the speed stays, air
##   control comes back. A FORWARD flip (Oct 13, Rauel: "the car's weight
##   should help propel it forward"): over the second half of the turn, as
##   the car comes down over its nose, its weight adds FLIP_WEIGHT_PUSH along
##   the flip (scaled
##   down for a diagonal flip). One per time in the air, unless the car's wheels
##   land on the ball (a flip reset).
##
## Oct 15 (Rauel: the cars sometimes slide around; and the feel of the
## speedflip video he sent). Measured by tools/tests/soccar_slide_test.gd and
## soccar_handling_test.gd (numbers before -> after in each constant's note):
##   LATERAL_GRIP      new, 16  (sideways grip 9 -> 25 a second: turn slip at
##                              20 m/s full lock 11.6 -> 3.7 deg; a 7 m/s
##                              sideways landing grips in 0.32 -> 0.13 s)
##   KNOCK_LAT / KNOCK_TIME new, 3 m/s / 0.3 s (a shove still slides you)
##   BODY_FRICTION     new, 22 m/s each second (on its side / roof: was 0)
##   BODY_RIGHT_DELAY  new, 0.15 s; BODY_HOP new, 5 m/s; RIGHT_RATE new,
##                     11 rad/s (on the roof at 9 m/s, stick held: back on
##                     its wheels in 0.55 s after 3.6 m; was never, 22.6 m
##                     slid in 2.5 s; the old 1.2 s / under 3 m/s reset is
##                     still there for a car wedged somewhere)
##   DODGE_CANCEL_TIME 0.2 -> 0.32 s (the half flip)
##   SPEEDFLIP_TIME    new, 0.1 s (kickoff 36 m to the ball: boost run 1.80
##                     -> 1.73 s, best front flip 1.70 -> 1.65, diagonal
##                     speedflip 1.55 -> 1.45, staying within 16 deg of flat)
##   AIR_BOOST_TILT    new, 0.5 (flat air boost 48 -> 27 m/s each second, as
##                     on the ground; 30 deg or more nose up/down still 48: a
##                     hop + boost kickoff 1.50 -> 1.72 s, no longer a shortcut)
##   ROLL_RESPONSE     new, 18 (air roll eased: 90% rate in 0.15 s, was instant)
## Left as they were: the buttons, no pads, DODGE_TIME 0.6 (Rauel slowed it on
## Oct 14; the speedflip doesn't need it quicker, the cancel stops the turn
## in a tick or two), DODGE_IMPULSE, FLIP_WEIGHT_PUSH, the jump, the speeds,
## pitch / yaw response (0.25 s to full rate, stopped 0.27 s after letting
## go: a bit snappier than the reference's ~0.45 s, which suits these
## quicker arcs).

## TACKLED (Nov 1, Rauel: a hard hit "tackles" instead of destroying): the
## car stays on the field, doors and hood fly open (the model's own clips;
## the six newer single-piece cars just smoke), it smokes, drives at
## TACKLE_SPEED of its top speed and can't powerslide or boost for
## TACKLE_TIME. Its boost meter is kept for after. Then it shuts up and
## carries on. SocManager decides who's tackled (the old demolition hit).
const TACKLE_TIME := 5.0
const TACKLE_SPEED := 0.6
var tackled_left := 0.0
var _tackle_smoke: CPUParticles3D

signal ball_cam_toggled(on: bool)
## (Nov 20) Landed after `tricks` air tricks (they went into the meter).
signal trick_landed(tricks: int)
## Boosted up to top speed: the boom (the camera and effects listen).
signal sonic_boom
signal supersonic_changed(on: bool)

## The second jump / dodge is there this long after the car leaves the
## ground (Rauel's write-up: ~1.5 s in a game whose single jump hangs much
## longer; ours lands in ~0.9 s even holding A).
const DODGE_WINDOW := 1.25
## Speed added by a dodge in one tick, along its direction (~29% of top
## speed: the write-up's +500 on a 2300 top is 22%; the old forward flip
## gave 6 at takeoff + 5 on landing).
const DODGE_IMPULSE := 8.0
## One full turn over this (10.5 rad/s). The write-up's 0.65 s scaled to
## this game's quicker, heavier arcs (its gravity relative to speed is ~2.5x).
## (0.5 until Oct 14, Rauel: "sometimes the car flips a little too fast";
## a touch more weight.)
const DODGE_TIME := 0.6
## Stick pulled the opposite way within this: the dodge is cancelled.
## (0.2 until Oct 15: 0.32 reaches just past the half turn, so a back flip
## cancelled upside down and rolled over, the half flip, can turn you round.)
const DODGE_CANCEL_TIME := 0.32
## SPEEDFLIP (Oct 15, Rauel's speedflip video): a forward-diagonal dodge
## cancelled within SPEEDFLIP_TIME (the stick pulled straight back at once)
## while boosting. The cancel stops the turn after a tick or two (the car
## stays within ~10 deg of flat, so the boost keeps pushing it on) and the
## dodge's burst is turned along the nose: the angled start and air roll the
## move needs elsewhere, folded in. Without it a cancelled diagonal kept only
## its forward 70% (5.7 of 8 m/s); the sideways part was lost on landing.
const SPEEDFLIP_TIME := 0.1
const DODGE_DEADZONE := 0.45
## Falling when you dodge: only this much of the fall is kept (the flip
## "catches" the car a little, so a late flip still has room to turn).
const DODGE_FALL_KEEP := 0.5
## A forward flip's weight: speed added along it over the second half of the
## turn (a mild burst on top of DODGE_IMPULSE; it may run past the boost cap
## for a moment, like the dodge), and boost added when it's done.
const FLIP_WEIGHT_PUSH := 3.0
## Boost from any finished flip (Oct 14, Rauel: "when you flip you get a
## little extra boost meter, about the same as from a drift"; was 8, forward
## flips only).
const FLIP_BOOST := 12.0
## Flips in a row (Oct 14, Rauel): a flip started within CHAIN_WINDOW of the
## last one ending (landed or not) adds CHAIN_BURST along it on top of the
## dodge, a mild burst ("not a big boost"). The third in a row does again.
const CHAIN_WINDOW := 1.5
const CHAIN_BURST := 5.0
## The sonic boom's gust on other cars (Oct 14, Rauel: "the gust of wind
## should also affect the other driver"): its reach (m, car to car) and the
## shove at point blank (m/s, eased off by the car like any outside push),
## fading with distance squared.
## STATIC CHARGE (Oct 14, Rauel's idea; loose American-football rules):
## powersliding round in circles once the boost is full builds a static
## charge (an orange glow round the car that grows thicker; the HUD's outer
## ring). Full, it lasts STATIC_TIME: a charged car pulls the ball in when
## it's near and it sticks on the nose (SocBall). Carrying it, the charge
## holds until another car knocks the ball away or rams the carrier hard
## enough, or you pass it on with the powerslide button.
const STATIC_FILL := 2.5          ## seconds of circling to fill it
const STATIC_TIME := 5.0          ## seconds a full charge lasts (not carrying)
const STATIC_MIN_STEER := 0.5     ## "in circles": at least this much lock
const STATIC_FADE := 0.3          ## a part charge drains this fast a second off the slide
## AIR TRICKS (Nov 20, Rauel's 40 answers, design/wheelball-tricks-nov20.md):
## Y in the air plays Racing's tricks (the look only; the flight path is
## the same). Each finished one adds TRICK_FILL to the orange meter, the
## next in the same jump TRICK_CHAIN more each (20, 25, 30%...), at any
## boost. They count once the car lands on its wheels; landing mid-trick
## (a sloppy landing) loses that jump's. Banked trick charge stays where it
## is (no drain) until it's used, the car's tackled or the next kickoff.
## Powersliding on top keeps the old rule (full boost, circling), and once
## you do, the whole meter drains when you stop (Rauel, Q17: "fill it or
## lose it"). An A dodge, the ball, a car or a wall cancels a trick (no
## penalty). No tricks while tackled or carrying the ball. (Nov 21) Each
## landed trick also adds TRICK_BOOST to the boost meter.
const TRICK_FILL := 0.20
## (Nov 21, Rauel) Each trick landed on the wheels also adds this much boost
## (of 100).
const TRICK_BOOST := 15.75
const TRICK_CHAIN := 0.05
var trick_pending := 0.0             ## this jump's finished tricks, not banked yet
var tricks_banked := 0               ## (for the tests) tricks that reached the meter
var _trick_hold := false             ## the meter's from tricks: it doesn't drain
var _pending_count := 0
const GUST_RANGE := 10.0
const GUST_KICK := 16.0         # (a shove of about 2 m at point blank: the car eases it off)
## SLIDING (Oct 15, Rauel: "a few times the cars would slide around the
## ground"; tools/tests/soccar_slide_test.gd finds both causes):
## 1. ON ITS SIDE / ROOF: the car's collision is a round capsule, so a car
##    that lands rolled past 50 deg (or on its roof or nose) isn't "on the
##    floor" to the shared controller: it's flying, with no grip and nothing
##    slowing it, so it skated along on its body (seen in AI matches at up to
##    10 m/s), and it only righted itself once below 3 m/s for 1.2 s. Now,
##    touching the floor with its body it scrubs off BODY_FRICTION m/s each
##    second, air control is off, and after BODY_RIGHT_DELAY (or at once on
##    A) it hops BODY_HOP and rolls back onto its wheels at RIGHT_RATE.
## 2. TURNING: the shared grip blends the motion toward the nose at `grip`
##    (9 a second here), so in any real turn the car crabbed outward
##    (atan(turn rate / grip): 10-19 deg, 3-4 m/s sideways at full lock, as
##    long as you held it) and after a powerslide or a sideways landing the
##    leftover sideways speed took ~0.5 s to go. LATERAL_GRIP adds sideways
##    grip: 9 + 16 = 25 a second, ~4 deg of slip at 20 m/s full lock, the
##    car goes where it points. Not while powersliding, for KNOCK_TIME after something shoves
##    it sideways (a bump or tackle still slides it), and it eases in with
##    the landing like the shared grip does. The same extra grip pulls the
##    motion up to the engine's speed when it's behind it (traction: the
##    car's motion trailed the engine by ~3 m/s while boosting, 0.07 s lost
##    over a kickoff); motion ahead of the engine (a shove from behind) is
##    left to the shared grip.
const LATERAL_GRIP := 16.0
const KNOCK_LAT := 3.0           # sideways speed gained in one tick that counts as a shove
const KNOCK_TIME := 0.3
const BODY_FRICTION := 22.0
const BODY_RIGHT_DELAY := 0.15
const BODY_HOP := 5.0
const RIGHT_RATE := 11.0
## The car turns about its middle (the collision capsule's centre).
const COM := Vector3(0, 0.4, 0)
## Supersonic starts at this x BOOST_BASE (reached while boosting) and
## ends below SUPERSONIC_OFF x BOOST_BASE.
const SUPERSONIC_ON := 0.99
const SUPERSONIC_OFF := 0.95
## In the air, sideways/flip speed above the boost cap bleeds off this fast.
const AIR_OVERSPEED_DRAG := 8.0
const HOLD_JUMP_TIME := 0.2
const AIR_BOOST := 1.5           # x gravity, along the nose
## ...but flying flat it pushes like the ground boost (BOOST_ACCEL), rising
## to the full AIR_BOOST with the nose AIR_BOOST_TILT (30 deg) or more up or
## down (Oct 15). At 1.5 g everywhere, a hop at the kickoff accelerated 78%
## harder than driving (1.50 s to the ball against 1.80 s), so just jumping
## beat every real kickoff; flying up (aerials) is unchanged.
const AIR_BOOST_TILT := 0.5
const ROLL_SPEED := 5.5
## Air roll's ease in / out (Oct 15; it was instant both ways): quicker than
## pitch and yaw (ROTATION_RESPONSE), roll being the quick axis: 90% of
## ROLL_SPEED in 0.15 s, stopped 0.15 s after letting go.
const ROLL_RESPONSE := 18.0
const WALL_MIN_SPEED := 8.5       # slower than this on a wall: you drop off
const CEILING_MIN_SPEED := 17.5   # ...on the ceiling (near top speed only)
const WALL_GRAVITY := 1.35        # gravity along the surface, x car gravity
const GROUND_TURN_LOW := 3.1
const GROUND_TURN_FAST := 1.55
const POWERSLIDE_TURN := 3.5
## Boost a second from a powerslide on the ground, at full speed and full
## lock (x 0.45..1 with speed, x 0.5..1 with steering).
const SLIDE_CHARGE := 26.0
const AIR_YAW_RATE := 3.2
const AIR_PITCH_RATE := 4.8
const ROTATION_RESPONSE := 10.0
# Speeds (Rauel, Oct 10: "still seems too fast" at 24 / 34 / 36; about 17%
# down). The field is 100 x 84 m.
const DRIVE_SPEED := 20.0
const BOOST_BASE := 28.0
const BOOST_EXTENDED := 29.6
const ACCEL := 15.0
const BOOST_ACCEL := 27.0

var car: RCCar
var team := 0
var ball_cam := true
var enabled := true
var infinite_boost := false

var _since_jump := 9.0
var _first_jump := false
var _second_used := false
## Time left to use the second jump / dodge (0: none).
var _air_window := 0.0
var _was_on := true
var _dodging := false
var _dodge_axis := Vector3.RIGHT
var _dodge_left := 0.0
var _dodge_t := 0.0
var _dodge_turned := 0.0
var _dodge_stick := Vector2.ZERO
var _dodge_dir := Vector3.ZERO      ## the flip's direction, flat
var _dodge_start := Basis.IDENTITY
var _since_flip := 9.0               ## since the last flip ended
var static_charge := 0.0             ## 0..1 building; 1 while charged
var static_left := 0.0               ## seconds of full charge left (0: none)
var carrying := false                ## the ball's stuck on this car (SocBall)
var carry_t := 0.0                   ## seconds carrying it
var _glow: MeshInstance3D
var chained_flips := 0               ## (for the tests) bursts from flips in a row
var speedflips := 0                  ## (for the tests) cancelled diagonals turned into a run
var _air_steer := 0.0
var _upside_t := 0.0
var _off_t := 0.0
var _pitch_rate := 0.0
var _roll_rate := 0.0
var _dodge_burst := Vector3.ZERO     ## what the dodge added (for a speedflip)
var _boost_hold := 0.0
var _pre_speed := 0.0
## Just after a dodge: the stick still held the dodge's way doesn't pitch
## the car on over (Rauel, G34) until it's let go, for up to this long.
var _post_dodge_hold := 0.0
var _supersonic := false
var _boom_t := 9.0
var _on_body := false        ## lying on its side / roof on the floor (last tick)
var _body_t := 0.0
var _righting := 0.0         ## seconds left turning back onto the wheels
var _knock_t := 0.0
var _lat_prev := 0.0
var _trail: MeshInstance3D
var _trail_mesh: ImmediateMesh
var _trail_pts: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
const TRAIL_LEN := 16
const TRAIL_SIDES := [Vector3(-0.42, 0.32, 0.9), Vector3(0.42, 0.32, 0.9)]


func _ready() -> void:
	car = get_parent() as RCCar
	car.stunt = self
	car.action_map = {}              # (Racing's own buttons, Oct 14)
	car.gravity = 32.0
	car.max_speed = DRIVE_SPEED
	car.boost_speed = BOOST_BASE
	car.acceleration = ACCEL
	car.boost_acceleration = BOOST_ACCEL
	car.reverse_speed = 9.0
	car.brake_force = 38.0
	car.grip = 9.0
	car.mass *= 1.5
	car.jump_velocity = 10.5
	car.max_jumps = 1                # (the second jump/dodge is the rig's)
	car.air_steer_speed = 4.2
	car.air_turn_response = 10.0
	car.air_carve = 0.0
	car.air_pitch_speed = 5.2
	car.air_flip_guard = 1.0
	car.air_glide_range = 0.0
	car.air_level_speed = 0.0        # (in the air the car stays the way you point it)
	car.boost_drain_rate = 33.3
	car.rig_air_boost = true
	car.drift_charge_rate = 0.0
	car.drift_kick = 0.0
	car.flip_boost = 0.0
	car.draft_boost_rate = 0.0
	car.draft_bonus = 0.0
	car.hover_min_boost = 9999.0
	car.wall_slam = false
	car.drift_grip = 1.8
	car.landing_soften_time = 0.12
	car.reset_respawns = false       # (Nov 20: Select is the ball cam)
	car.air_tricks = true            # (Nov 20: Y in the air; see TRICK_FILL)
	car.trick_by_rig = true
	car.trick_hit_cancels = true
	car.air_trick_boost = 0.0
	car.air_trick_chain_bonus = 0.0
	car.air_trick_done.connect(_on_air_trick)
	car.air_trick_cut.connect(func():
		trick_pending = 0.0
		_pending_count = 0)
	_air_steer = car.air_steer_speed
	car.jumped.connect(_on_jumped)
	car.respawned.connect(reset_motion)
	_make_glow()


## Tackled: see TACKLE_TIME.
func tackle() -> void:
	tackled_left = TACKLE_TIME
	car.cancel_air_trick()
	trick_pending = 0.0
	if _trick_hold and static_left <= 0.0 and not carrying:
		static_charge = 0.0   # (Nov 20: a tackle loses the banked trick charge)
	_trick_hold = false
	car.blocked_actions["boost"] = true
	car.blocked_actions["drift"] = true
	car.max_speed = DRIVE_SPEED * TACKLE_SPEED
	car.speed *= 0.35
	car.is_boosting = false
	car.is_drifting = false
	_set_supersonic(false)
	if car.rc_rig:
		car.rc_rig.open_parts(true)
	if _tackle_smoke == null or not is_instance_valid(_tackle_smoke):
		_tackle_smoke = Weapons.puffs(Color(0.2, 0.2, 0.22), 24, 1.6, 0.6)
		_tackle_smoke.direction = Vector3.UP
		_tackle_smoke.gravity = Vector3(0, 2.5, 0)
		_tackle_smoke.position = Vector3(0, 0.35, -0.3)
		car.add_child(_tackle_smoke)
	_tackle_smoke.emitting = true


func is_tackled() -> bool:
	return tackled_left > 0.0


func _end_tackle(now := false) -> void:
	if tackled_left <= 0.0 and not now:
		return
	tackled_left = 0.0
	car.blocked_actions.erase("boost")
	car.blocked_actions.erase("drift")
	car.max_speed = DRIVE_SPEED
	if car.rc_rig:
		car.rc_rig.open_parts(false, now)
	if _tackle_smoke and is_instance_valid(_tackle_smoke):
		_tackle_smoke.emitting = false


func reset_motion() -> void:
	_end_tackle(true)
	_boost_hold = 0.0
	car.boost_speed = BOOST_BASE
	_pitch_rate = 0.0
	_roll_rate = 0.0
	car._yaw_rate = 0.0
	_first_jump = false
	_second_used = false
	_air_window = 0.0
	_was_on = true
	_since_jump = 9.0
	_end_dodge()
	_since_flip = 9.0
	lose_charge(false)
	_post_dodge_hold = 0.0
	_off_t = 0.0
	_upside_t = 0.0
	_on_body = false
	_body_t = 0.0
	_righting = 0.0
	_knock_t = 0.0
	_lat_prev = 0.0
	car._trick_pitch = 0.0
	_set_supersonic(false)
	for p in _trail_pts:
		p.clear()
	if _trail:
		_trail.visible = false


## Soccer powerslide loosens grip only while held. There is no racing
## drift-direction bias, charge or release kick (even a zero-strength racing
## kick used to raise a slow car to 80% of normal top speed).
func update_powerslide(steer: float, on: bool, delta: float) -> void:
	_pre_speed = car.speed   # (before the shared controller's speed step)
	car.is_drifting = enabled and on and car._pressed("drift") and absf(car.speed) > 1.5
	if car.is_drifting:
		car._drift_direction = signf(steer)
		car._drift_time += delta
		# Circling with the boost full: static charge.
		if on and car.boost >= 99.5 and absf(steer) >= STATIC_MIN_STEER and static_left <= 0.0 and not carrying:
			static_charge = minf(static_charge + delta / STATIC_FILL, 1.0)
			_trick_hold = false   # (Nov 20: drifting on top; it all drains when you stop)
			if static_charge >= 1.0:
				static_left = STATIC_TIME
				Weapons.play_at(car.get_parent(), car.global_position, "zap", -4.0)
		if on and car.boost < 100.0:
			var fast := clampf(absf(car.speed) / maxf(car.max_speed, 1.0), 0.0, 1.0)
			car._set_boost(minf(100.0, car.boost + SLIDE_CHARGE * delta * lerpf(0.45, 1.0, fast) * lerpf(0.5, 1.0, absf(steer))))
	else:
		car._drift_time = 0.0
	car._drift_kick_left = 0.0


func steering_step(steer: float, on: bool, delta: float) -> void:
	# Boosting already above the cap (off a dodge): boost doesn't pull you
	# back down to it; the extra bleeds off like any other overspeed.
	if on and car.is_boosting and _pre_speed > car.boost_speed and car.speed < _pre_speed:
		car.speed = maxf(car.speed, move_toward(_pre_speed, car.boost_speed, car.coast_drag * 2.0 * delta))
	# A small second stage rewards a sustained straight run, not tapping.
	if car.controls_enabled and car._pressed("boost") and car.boost > 0.0 and absf(steer) < 0.3:
		_boost_hold += delta
	else:
		_boost_hold = 0.0
	car.boost_speed = lerpf(BOOST_BASE, BOOST_EXTENDED, clampf((_boost_hold - 1.2) / 0.4, 0.0, 1.0))
	car._air_yaw_step = 0.0
	var target := 0.0
	if enabled and car.controls_enabled:
		if on:
			var speed_fraction := clampf(absf(car.speed) / car.boost_speed, 0.0, 1.0)
			var rate := lerpf(GROUND_TURN_LOW, GROUND_TURN_FAST, speed_fraction)
			if car.is_drifting:
				rate = POWERSLIDE_TURN
			target = steer * rate * clampf(absf(car.speed) / 6.0, 0.0, 1.0) * signf(car.speed)
		elif not _dodging and not _on_body and _righting <= 0.0:
			target = steer * AIR_YAW_RATE
	car._yaw_rate = lerpf(car._yaw_rate, target, 1.0 - exp(-ROTATION_RESPONSE * delta))
	car.rotate(car.global_basis.y, car._yaw_rate * delta)


func air_pitch_step(delta: float) -> bool:
	if not enabled:
		return false
	if _dodging:
		_pitch_rate = 0.0
		return true
	var pitch := car._strength("pitch_up") - car._strength("pitch_down")
	if _on_body or _righting > 0.0:
		pitch = 0.0
	if _post_dodge_hold > 0.0:
		if absf(pitch) < 0.2 or signf(-pitch) != signf(_dodge_stick.y):
			_post_dodge_hold = 0.0
		else:
			pitch = 0.0
	var target := pitch * AIR_PITCH_RATE if car.controls_enabled else 0.0
	_pitch_rate = lerpf(_pitch_rate, target, 1.0 - exp(-ROTATION_RESPONSE * delta))
	car.rotate(car.global_basis.x, _pitch_rate * delta)
	car._trick_pitch = 0.0
	return true


## The air boost's push right now (m/s each second; see AIR_BOOST_TILT).
func air_boost_accel() -> float:
	var nose := -car.global_basis.z
	return lerpf(BOOST_ACCEL, car.gravity * AIR_BOOST, clampf(absf(nose.y) / AIR_BOOST_TILT, 0.0, 1.0))


func camera_steady() -> bool:
	return false


## The first part of a dodge (the ball takes a dodge hit a little harder).
func dodging() -> bool:
	return _dodging and _dodge_t < 0.3


## Mid-dodge (the whole turn).
func in_dodge() -> bool:
	return _dodging


## Which way the car was heading flat when the dodge began (the camera
## holds it while the car turns over).
func dodge_back() -> Vector3:
	var b := _dodge_start.z
	b.y = 0.0
	return b.normalized() if b.length() > 0.2 else Vector3.ZERO


func is_supersonic() -> bool:
	return _supersonic


## Supersonic: boosted up to top speed (the trail and boom state).
func supersonic() -> bool:
	return _supersonic


## The second press in the air is ours (a jump or a dodge), never the
## racing hover. The car asks each tick, before its own jump.
func take_over(_delta: float) -> bool:
	if not enabled:
		return false
	if car._just_pressed("jump") and not car.is_on_floor() and not car.on_magnetic:
		if _on_body:
			# On its side or roof: A hops it back onto its wheels.
			_start_righting()
		elif not _second_used and _air_window > 0.0 and not _dodging:
			var stick := _stick()
			if stick.length() > DODGE_DEADZONE:
				_dodge(stick)
			else:
				car.velocity += car.global_basis.y * car.jump_velocity * 0.85
				Weapons.play_at(car.get_parent(), car.global_position, "jump", -8.0)
			_second_used = true
		car._jumps_left = 0
	return false


## The left stick as a dodge would read it: x = right, y = forward.
func _stick() -> Vector2:
	return Vector2(car._axis("steer_left", "steer_right"), car._strength("pitch_down") - car._strength("pitch_up"))


func _on_jumped() -> void:
	if car.is_on_floor() or car.on_magnetic or _since_jump > 0.3:
		_first_jump = true
		_second_used = false
		_since_jump = 0.0
		_air_window = DODGE_WINDOW


## Flip reset: SocBall calls this while the ball is pressed against the
## car's underside (all four wheels on it) in the air.
func wheels_on_ball() -> void:
	if not car.is_on_floor() and not car.on_magnetic and not _dodging and _since_jump > 0.15:
		_second_used = false
		_air_window = DODGE_WINDOW


func _dodge(stick: Vector2) -> void:
	car.cancel_air_trick()   # (Nov 20, Rauel: a dodge stops a trick, no penalty)
	# One of eight directions; how far the stick is pushed doesn't matter.
	var a := snappedf(stick.angle(), PI * 0.25)
	var s := Vector2(cos(a), sin(a))
	s = Vector2(snappedf(s.x, 0.001), snappedf(s.y, 0.001)).normalized()
	var fwd := -car.global_basis.z
	var right := car.global_basis.x
	var dir := (fwd * s.y + right * s.x).normalized()
	if car.velocity.y < 0.0:
		car.velocity.y *= DODGE_FALL_KEEP
	car.velocity += dir * DODGE_IMPULSE
	_dodge_burst = dir * DODGE_IMPULSE
	# The second flip in a row: a mild extra burst.
	if _since_flip < CHAIN_WINDOW:
		car.velocity += dir * CHAIN_BURST
		_dodge_burst += dir * CHAIN_BURST
		chained_flips += 1
		Weapons.play_at(car.get_parent(), car.global_position, "boost_start", -8.0)
		VFX.flash(car.get_parent(), car.global_position + car.global_basis.y * 0.4 - dir * 1.0, 1.6, Color(1.0, 0.72, 0.3), 0.15)
	car.speed = car.velocity.dot(fwd)
	_dodge_axis = -dir.cross(car.global_basis.y).normalized()
	_dodge_start = car.global_basis.orthonormalized()
	_dodge_stick = s
	_dodge_dir = Vector3(dir.x, 0.0, dir.z).normalized() if Vector3(dir.x, 0.0, dir.z).length() > 0.1 else Vector3.ZERO
	_dodging = true
	_dodge_t = 0.0
	_dodge_turned = 0.0
	_dodge_left = DODGE_TIME
	_pitch_rate = 0.0
	car._yaw_rate = 0.0
	# Tumbling, the floor can come at the car side-on: the racing wall
	# scrape would read it as a wall and swing the car along it.
	car.wall_scrape = false
	Weapons.play_at(car.get_parent(), car.global_position, "jump", -6.0)
	if OS.has_environment("SOC_TRACE_DODGE"):
		print("DODGE %s stick %s dir %s v %s" % [car.name, s, dir.snappedf(0.01), car.velocity.snappedf(0.1)])


## A diagonal dodge cancelled at once: its burst goes along the nose (flat).
func _speedflip() -> void:
	var nose := -_dodge_start.z
	nose.y = 0.0
	if nose.length() < 0.2:
		return
	car.velocity += nose.normalized() * _dodge_burst.length() - _dodge_burst
	_dodge_burst = Vector3.ZERO
	speedflips += 1


func _end_dodge(cancelled := false) -> void:
	if _dodging and not cancelled and absf(_dodge_stick.y) > 0.3:
		_post_dodge_hold = 0.4
	# A flip done (turned, or landed on the way round): a little boost, and
	# the next one soon after is a flip in a row.
	if _dodging and not cancelled and _dodge_turned > PI:
		car._set_boost(minf(car.boost + FLIP_BOOST, 100.0))
	if _dodging:
		_since_flip = 0.0
	_dodging = false
	car.wall_scrape = true
	_dodge_left = 0.0
	_dodge_t = 0.0
	_pitch_rate = 0.0


## Sideways grip on the wheels (see LATERAL_GRIP): only the motion across the
## car is pulled in, eased in over the landing like the shared grip.
func _grip_step(on: bool, delta: float) -> void:
	_knock_t = maxf(_knock_t - delta, 0.0)
	if not on or _dodging:
		_lat_prev = 0.0
		return
	var side := car.global_basis.x
	var lat := car.velocity.dot(side)
	# Shoved sideways (a bump, a tackle): let it slide for a moment.
	if absf(lat) > absf(_lat_prev) + KNOCK_LAT and car._since_land > 0.05:
		_knock_t = KNOCK_TIME
	_lat_prev = lat
	if car.is_drifting or _knock_t > 0.0:
		return
	var soft := clampf(car._since_land / maxf(car.landing_soften_time, 0.001), 0.0, 1.0)
	var k := 1.0 - exp(-LATERAL_GRIP * lerpf(car.landing_grip, 1.0, soft) * delta)
	car.velocity -= side * lat * k
	# Traction: the motion catching up with the engine (accelerating,
	# boosting, back up to speed after a knock) gets the same extra grip;
	# motion ahead of the engine (a shove from behind) is left to the shared grip.
	var fwd := -car.global_basis.z
	var along := car.velocity.dot(fwd)
	if along * car.speed >= 0.0 and absf(along) < absf(car.speed):
		car.velocity += fwd * (car.speed - along) * k
	_lat_prev = car.velocity.dot(side)


## Lying on its side / roof / nose on the floor (see BODY_FRICTION): it
## scrubs speed, and soon hops back onto its wheels.
func _body_step(on: bool, delta: float) -> void:
	_on_body = not on and not car.on_magnetic and not _dodging and _body_touching()
	if _on_body:
		_body_t += delta
		var flat := Vector3(car.velocity.x, 0.0, car.velocity.z).move_toward(Vector3.ZERO, BODY_FRICTION * delta)
		car.velocity = Vector3(flat.x, car.velocity.y, flat.z)
		if _body_t > BODY_RIGHT_DELAY and _righting <= 0.0:
			_start_righting()
	else:
		_body_t = 0.0
	if _righting > 0.0:
		_righting -= delta
		if on or car.global_basis.y.y > 0.985:
			_righting = 0.0
		else:
			_right_step(delta)


## The car's body (not its wheels) is against floor-like ground this tick.
func _body_touching() -> bool:
	if car.global_basis.y.y > 0.8:
		return false
	for i in car.get_slide_collision_count():
		var k := car.get_slide_collision(i)
		if k.get_normal().y > 0.5 and not (k.get_collider() is RCCar):
			return true
	return false


func _start_righting() -> void:
	_righting = 0.7
	_body_t = 0.0
	car.velocity.y = maxf(car.velocity.y, BODY_HOP)
	car._jumps_left = 0


## Turn the car's up toward the sky about its middle, the shortest way (a
## car on its side rolls over; on its roof it rolls about its nose).
func _right_step(delta: float) -> void:
	var up := car.global_basis.y
	var ang := up.angle_to(Vector3.UP)
	if ang < 0.01:
		return
	var axis := up.cross(Vector3.UP)
	if axis.length() < 0.05:
		axis = -car.global_basis.z
	axis = axis.normalized()
	var center := car.global_position + car.global_basis * COM
	var nb := (Basis(axis, minf(ang, RIGHT_RATE * delta)) * car.global_basis).orthonormalized()
	car.global_basis = nb
	car.global_position = center - nb * COM


## Seconds until the car's wheels would reach the floor below, falling as
## it is (INF if there's nothing close below).
func _time_to_floor() -> float:
	var from := car.global_position + car.global_basis * COM
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 6.0, 1)
	q.exclude = [car.get_rid()]
	var hit := car.get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return INF
	var h := from.distance_to(hit.position as Vector3) - COM.y
	if h <= 0.0:
		return 0.0
	var vy := car.velocity.y
	var g := car.gravity
	return (vy + sqrt(vy * vy + 2.0 * g * h)) / g


func _dodge_step(delta: float) -> void:
	_dodge_t += delta
	# Pulled the stick the other way early on: cancelled (the speed stays).
	if _dodge_t <= DODGE_CANCEL_TIME:
		var s := _stick()
		if s.length() > DODGE_DEADZONE and s.normalized().dot(_dodge_stick) < -0.5:
			if _dodge_t <= SPEEDFLIP_TIME and _dodge_stick.y > 0.3 and absf(_dodge_stick.x) > 0.3:
				_speedflip()
			_end_dodge(true)
			return
	var rate := TAU / DODGE_TIME
	var remaining := TAU - _dodge_turned
	# About to touch down on the last part of the turn: finish it in time
	# to land on the wheels.
	if remaining < PI:
		var tc := _time_to_floor()
		if tc < remaining / rate:
			rate = minf(remaining / maxf(tc, delta), rate * 2.5)
	var step := minf(rate * delta, remaining)
	var center := car.global_position + car.global_basis * COM
	var nb := (Basis(_dodge_axis, step) * car.global_basis).orthonormalized()
	# A forward flip: the car's weight coming down over the nose pushes it
	# on, spread over the second half of the turn.
	if _dodge_stick.y > 0.3 and _dodge_dir != Vector3.ZERO:
		var half := clampf(_dodge_turned + step, PI, TAU) - clampf(_dodge_turned, PI, TAU)
		if half > 0.0:
			car.velocity += _dodge_dir * FLIP_WEIGHT_PUSH * _dodge_stick.y * half / PI
	_dodge_turned += step
	if _dodge_turned >= TAU - 0.0001:
		nb = _dodge_start
	car.global_basis = nb
	car.global_position = center - nb * COM
	_dodge_left = maxf(DODGE_TIME - _dodge_t, 0.0)
	if _dodge_turned >= TAU - 0.0001 or _dodge_t > DODGE_TIME * 2.0:
		_end_dodge()


func _physics_process(delta: float) -> void:
	if car == null or not enabled:
		return
	_since_jump += delta
	_since_flip += delta
	if tackled_left > 0.0:
		tackled_left -= delta
		if tackled_left <= 0.0:
			tackled_left = 0.001
			_end_tackle()
	_tick_static(delta)
	_tick_tricks(delta)
	_boom_t += delta
	_post_dodge_hold = maxf(_post_dodge_hold - delta, 0.0)
	var on := car.is_on_floor()
	# The arena holds the car only while its wheels are on it: once it's
	# been off for a moment (a jump, off the top of a bounce) it flies.
	_off_t = 0.0 if on else _off_t + delta
	if _off_t > 0.12 or (not on and _since_jump < 0.5):
		car._magnet_release_left = maxf(car._magnet_release_left, 0.05)
		car.on_magnetic = false
		on = false
	var grounded := on or car.on_magnetic
	if grounded and _since_jump > 0.15:
		if not _was_on:
			# Touched down: the engine carries on at the speed we land with.
			var fwd := -car.global_basis.z
			car.speed = car.velocity.dot(fwd)
			_bank_tricks()
		_first_jump = false
		_second_used = false
		_air_window = 0.0
		if _dodging:
			_end_dodge()
	elif not grounded:
		if _was_on and _since_jump > 0.15:
			# Drove off something (or it fell away): the dodge is there too.
			_air_window = DODGE_WINDOW
			_second_used = false
		_air_window = maxf(_air_window - delta, 0.0)
	_was_on = grounded
	# Ball camera.
	if car._just_pressed("reset") and not car.bot:
		ball_cam = not ball_cam
		ball_cam_toggled.emit(ball_cam)
	# Holding the first jump: a little higher.
	if _first_jump and not _second_used and _since_jump < HOLD_JUMP_TIME and car._pressed("jump"):
		car.velocity += car.global_basis.y * car.gravity * 0.7 * delta
	# The dodge's turn.
	if _dodging and not grounded:
		_dodge_step(delta)
	_grip_step(on, delta)
	_body_step(on, delta)
	# Air roll: the powerslide button held turns the stick's left/right into
	# roll (Oct 14: no separate roll buttons any more).
	var airborne := not on and not car.on_magnetic
	var roll := 0.0
	if not airborne or _dodging or _on_body or _righting > 0.0:
		_roll_rate = 0.0
	if airborne and (_on_body or _righting > 0.0):
		car.air_steer_speed = _air_steer
		car._trick_pitch = 0.0
	elif airborne and not _dodging:
		# (Nov 20, Rauel) The powerslide button does nothing in the air (it
		# used to roll the car, which tipped it onto its side for landing):
		# the stick steers as usual; it slides once the wheels are down.
		car.air_steer_speed = _air_steer
		# No racing auto-level: the car keeps the attitude you give it. Just
		# before touching down with the stick let go, it eases its wheels
		# toward the floor (so a casual landing lands).
		car._trick_pitch = 0.0
		var stick := absf(car._axis("steer_left", "steer_right")) + car._strength("pitch_up") + car._strength("pitch_down")
		if stick < 0.2 and absf(roll) < 0.15 and not car._pressed("boost") and car.velocity.y < 0.0 and _near_floor(1.2):
			var want := Basis.looking_at(Vector3(-car.global_basis.z.x, 0, -car.global_basis.z.z).normalized() if Vector3(car.global_basis.z.x, 0, car.global_basis.z.z).length() > 0.2 else Vector3.FORWARD, Vector3.UP)
			car.global_basis = car.global_basis.orthonormalized().slerp(want, 1.0 - exp(-5.0 * delta)).orthonormalized()
		roll = clampf(roll, -1.0, 1.0)
		# (Eased in and out like pitch and yaw since Oct 15; it was full
		# speed the instant the stick moved and dead still the instant it let go.)
		_roll_rate = lerpf(_roll_rate, roll * ROLL_SPEED if absf(roll) > 0.15 else 0.0, 1.0 - exp(-ROLL_RESPONSE * delta))
		if absf(_roll_rate) > 0.01:
			car.global_basis = (Basis(-car.global_basis.z, -_roll_rate * delta) * car.global_basis).orthonormalized()
	else:
		car.air_steer_speed = _air_steer
	# Boost: the racing boost on the ground (a push to the cap along the
	# nose); in the air the same push along the nose, here.
	if infinite_boost:
		car._set_boost(100.0)
	if airborne and car._pressed("boost") and car.boost > 0.0 and car.controls_enabled:
		var nose := -car.global_basis.z
		var boost_time := minf(delta, car.boost / car.boost_drain_rate)
		var along := car.velocity.dot(nose)
		var add := clampf(car.boost_speed - along, 0.0, air_boost_accel() * boost_time)
		car.velocity += nose * add
		car._set_boost(maxf(car.boost - car.boost_drain_rate * delta, 0.0))
		car.is_boosting = true
	if airborne:
		# Flat speed past the cap (a dodge's burst) bleeds back down to it.
		var flat := Vector3(car.velocity.x, 0.0, car.velocity.z)
		var cap := car.boost_speed
		if flat.length() > cap:
			var keep := maxf(flat.length() - AIR_OVERSPEED_DRAG * delta, cap)
			flat = flat.normalized() * keep
			car.velocity = Vector3(flat.x, car.velocity.y, flat.z)
		var heading := Vector3(-car.global_basis.z.x, 0.0, -car.global_basis.z.z)
		if heading.length() > 0.3:
			car.speed = flat.dot(heading.normalized())
	# Walls and the ceiling (Rauel, Oct 9): momentum carries you up, gravity
	# pulls you back along the surface (climbing slows you, more than the
	# engine can make up; only boost keeps you climbing), and too slow on a
	# wall, or anything short of near top speed on the ceiling, you drop off.
	if on:
		var up := car.global_basis.y
		if up.y < 0.95:
			var fwd := -car.global_basis.z
			car.speed += (Vector3.DOWN * car.gravity).dot(fwd) * WALL_GRAVITY * delta
		var need := CEILING_MIN_SPEED if up.y < -0.3 else (WALL_MIN_SPEED if up.y < 0.5 else 0.0)
		if need > 0.0 and absf(car.speed) < need:
			# Off it: let go and come away from the surface, so the wheels
			# don't keep driving you up it.
			car._magnet_release_left = 0.6
			car.on_magnetic = false
			car.velocity += up * 4.0
			_off_t = 0.2
	# Stuck on the roof (or a side): after a moment, back on the wheels.
	if car.global_basis.y.y < 0.3 and car.velocity.length() < 3.0 and _near_floor(1.6):
		_upside_t += delta
		if _upside_t > 1.2:
			_upside_t = 0.0
			var f := Vector3(-car.global_basis.z.x, 0, -car.global_basis.z.z)
			if f.length() < 0.1:
				f = Vector3.FORWARD
			car.global_position += Vector3.UP * 1.2
			car.global_basis = Basis.looking_at(f.normalized(), Vector3.UP)
			car.velocity = Vector3.UP * 4.0
	else:
		_upside_t = 0.0
	_update_supersonic(on)
	if _supersonic or not _trail_pts[0].is_empty():
		_sample_trail()


# ------------------------------------------------------------ static charge

func is_charged() -> bool:
	return static_left > 0.0


func _tick_static(delta: float) -> void:
	if carrying:
		carry_t += delta
		static_charge = 1.0
		# Pass it on: the powerslide button again (a moment after the catch).
		if carry_t > 0.35 and car._just_pressed("drift") and car.controls_enabled:
			var ball := car.get_tree().get_first_node_in_group("soc_ball")
			if ball and ball.has_method("fling"):
				ball.call("fling", car)
		return
	carry_t = 0.0
	if static_left > 0.0:
		static_left -= delta
		if static_left <= 0.0:
			lose_charge()
	elif static_charge > 0.0 and not car.is_drifting and not _trick_hold:
		static_charge = maxf(static_charge - STATIC_FADE * delta, 0.0)


## The charge's gone (knocked loose, passed on, run out, a kickoff).
func lose_charge(sound := true) -> void:
	if sound and (static_left > 0.0 or carrying) and car and car.is_inside_tree():
		Weapons.play_at(car.get_parent(), car.global_position, "magnet_release", -8.0)
	static_left = 0.0
	static_charge = 0.0
	carrying = false
	carry_t = 0.0
	trick_pending = 0.0
	_pending_count = 0
	_trick_hold = false


## The orange meter as shown (the HUD ring, the glow, online): the charge
## plus this jump's finished tricks.
func meter() -> float:
	if static_left > 0.0 or carrying:
		return 1.0
	return minf(static_charge + trick_pending, 1.0)


# ------------------------------------------------------------ air tricks

func _tick_tricks(delta: float) -> void:
	if car.net_puppet:
		return
	car.air_trick_blocked = is_tackled() or carrying or _dodging or not car.controls_enabled
	if car.air_trick != "" and car.air_trick_blocked:
		car.cancel_air_trick()
	# Racing's glow (the car leaves it to the rig when trick_by_rig).
	var flying := not car.is_on_floor() and not car.on_magnetic
	var want := 1.0 if car.air_trick != "" or (flying and car.air_trick_chain > 0) else 0.0
	car.air_trick_glow = move_toward(car.air_trick_glow, want, delta * (8.0 if want > 0.0 else 2.0))


func _on_air_trick(_trick_name: String, chain: int, _boost: float) -> void:
	trick_pending += TRICK_FILL + TRICK_CHAIN * (chain - 1)
	_pending_count = chain


## Down on the wheels: this jump's tricks go into the meter, and it holds.
func _bank_tricks() -> void:
	if trick_pending <= 0.0:
		return
	tricks_banked += _pending_count
	car._set_boost(minf(car.boost + TRICK_BOOST * _pending_count, 100.0))
	if car._fx:
		car._fx.trick_landing_flash(_pending_count)
	trick_landed.emit(_pending_count)
	if static_left <= 0.0 and not carrying:
		static_charge = minf(static_charge + trick_pending, 1.0)
		_trick_hold = true
		if static_charge >= 1.0:
			static_left = STATIC_TIME
			Weapons.play_at(car.get_parent(), car.global_position, "zap", -4.0)
	trick_pending = 0.0
	_pending_count = 0


## The orange glow round the car: a rim that grows thicker as the charge
## builds, pulsing once it's full.
func _make_glow() -> void:
	_glow = MeshInstance3D.new()
	_glow.name = "StaticGlow"
	var sp := SphereMesh.new()
	sp.radius = 1.0
	sp.height = 2.0
	sp.radial_segments = 24
	sp.rings = 12
	_glow.mesh = sp
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_back;
uniform float amount = 0.0;
uniform vec4 tint : source_color = vec4(1.0, 0.5, 0.12, 1.0);
void fragment() {
	float rim = 1.0 - abs(dot(NORMAL, VIEW));
	float f = pow(rim, mix(5.0, 1.4, amount));
	ALBEDO = tint.rgb * f * (0.4 + 1.8 * amount);
}
"""
	var m := ShaderMaterial.new()
	m.shader = sh
	_glow.material_override = m
	_glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glow.scale = Vector3(1.25, 0.8, 1.7)
	_glow.position = COM
	_glow.visible = false
	car.add_child.call_deferred(_glow)


func _update_glow() -> void:
	if _glow == null:
		return
	var a := meter()
	if static_left > 0.0 or carrying:
		a = 0.85 + 0.15 * sin(Time.get_ticks_msec() * 0.012)
	_glow.visible = a > 0.02 and car.visible
	if _glow.visible:
		(_glow.material_override as ShaderMaterial).set_shader_parameter("amount", a)


func _near_floor(reach: float) -> bool:
	var q := PhysicsRayQueryParameters3D.create(car.global_position + Vector3.UP * 0.3, car.global_position + Vector3.DOWN * reach, 1)
	q.exclude = [car.get_rid()]
	return not car.get_world_3d().direct_space_state.intersect_ray(q).is_empty()


# ------------------------------------------------------------ supersonic

func _update_supersonic(on: bool) -> void:
	if not car.visible:
		_set_supersonic(false)
		return
	if not _supersonic:
		# On the ground the engine's speed (the real motion trails it a
		# moment while the grip catches up: it has to be past the end
		# threshold too, or it would end at once); in the air the motion.
		var along := car.speed if on else car.velocity.dot(-car.global_basis.z)
		if car.is_boosting and along >= BOOST_BASE * SUPERSONIC_ON and car.velocity.length() >= BOOST_BASE * SUPERSONIC_OFF:
			_set_supersonic(true)
			if _boom_t > 1.5:
				_boom_t = 0.0
				_boom()
	elif car.velocity.length() < BOOST_BASE * SUPERSONIC_OFF:
		_set_supersonic(false)


func _set_supersonic(on: bool) -> void:
	if on == _supersonic:
		return
	_supersonic = on
	supersonic_changed.emit(on)


## The sonic boom: a shockwave ring across the path, a flash at the nose, a
## ring on the ground if it's there, the boom, and (SocCamera) a kick.
func _boom() -> void:
	sonic_boom.emit()
	# Its shockwave knocks the ball (Oct 13, Rauel).
	var ball := car.get_tree().get_first_node_in_group("soc_ball") if car.is_inside_tree() else null
	if ball and ball.has_method("shockwave"):
		ball.call("shockwave", car)
	# ...and the other cars nearby, like a gust of wind (Oct 14, Rauel).
	if car.is_inside_tree():
		for o in Weapons.cars(car.get_tree()):
			var other := o as RCCar
			if other == null or other == car or not other.visible:
				continue
			var to := other.global_position - car.global_position
			var fade := 1.0 - to.length() / GUST_RANGE
			if fade <= 0.0 or to.length() < 0.01:
				continue
			other.external_velocity += (to.normalized() + Vector3.UP * 0.2).normalized() * GUST_KICK * fade * fade
			if other.rc_rig:
				other.rc_rig.kick(-0.5 * fade, randf_range(-1.0, 1.0) * fade)
	var world := car.get_parent()
	if world == null:
		return
	var up := car.global_basis.y
	var dir := car.velocity.normalized() if car.velocity.length() > 1.0 else -car.global_basis.z
	var at := car.global_position + up * 0.45
	Weapons.play_at(world, at, "sonic_boom", 0.0)
	# (Bigger since Oct 14, Rauel: "it needs a bigger effect".)
	for k in 2:
		var s := VFX.flipbook(world, at - dir * (0.6 + 1.4 * k), "ring_sonic_4x4", 9.0 + 3.0 * k, 0.55 + 0.15 * k, true, Color(0.85, 0.95, 1.0))
		if s:
			(s.material_override as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
			s.axis = Vector3.AXIS_Z
			var ref_up := up if absf(dir.dot(up)) < 0.9 else -car.global_basis.z
			s.global_basis = Basis.looking_at(dir, ref_up)
			s.scale = Vector3(1.0, 1.75, 1.0)
			var tw := s.create_tween()
			tw.tween_property(s, "scale", Vector3(2.4, 4.2, 1.0), 0.55 + 0.15 * k).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	VFX.flash(world, at - car.global_basis.z * 1.3, 4.5, Color(0.8, 0.92, 1.0), 0.28)
	_gust_shell(world, car.global_position + up * 0.6)
	if up.y > 0.8 and _near_floor(3.0):
		VFX.ring(world, car.global_position, "sonic", GUST_RANGE * 2.0, 0.7)


## The shockwave's reach, seen: a pale shell blowing out to GUST_RANGE and
## fading (what's inside it gets the gust).
static var _shell_shader: Shader


func _gust_shell(world: Node, at: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 1.0
	sp.height = 2.0
	sp.radial_segments = 24
	sp.rings = 12
	mi.mesh = sp
	if _shell_shader == null:
		_shell_shader = Shader.new()
		_shell_shader.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, cull_disabled;
uniform float fade = 1.0;
void fragment() {
	float rim = 1.0 - abs(dot(NORMAL, VIEW));
	ALBEDO = vec3(0.65, 0.85, 1.0) * (0.12 + 1.6 * pow(rim, 3.0)) * fade;
}
"""
	var m := ShaderMaterial.new()
	m.shader = _shell_shader
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_child(mi)
	mi.global_position = at
	mi.scale = Vector3.ONE * 1.5
	var tw := mi.create_tween()
	tw.set_parallel(true)
	tw.tween_property(mi, "scale", Vector3.ONE * GUST_RANGE, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(v: float): m.set_shader_parameter("fade", v), 1.0, 0.0, 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(mi.queue_free)


## Two streaks from the back corners while supersonic (and a moment after,
## as they shrink away).
func _sample_trail() -> void:
	if not car.visible:
		for p in _trail_pts:
			p.clear()
		return
	for i in 2:
		var pts := _trail_pts[i]
		if _supersonic:
			pts.insert(0, car.global_transform * (TRAIL_SIDES[i] as Vector3))
			if pts.size() > TRAIL_LEN:
				pts.resize(TRAIL_LEN)
		else:
			pts.resize(maxi(pts.size() - 2, 0))
		_trail_pts[i] = pts
	if _trail == null:
		_trail_mesh = ImmediateMesh.new()
		_trail = MeshInstance3D.new()
		_trail.name = "SupersonicTrail"
		_trail.top_level = true
		_trail.mesh = _trail_mesh
		_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.disable_receive_shadows = true
		_trail.material_override = m
		car.add_child(_trail)
		_trail.global_transform = Transform3D.IDENTITY


func _process(_delta: float) -> void:
	_update_glow()
	if _trail == null:
		return
	_trail_mesh.clear_surfaces()
	var any := _trail_pts[0].size() >= 2
	_trail.visible = any and car.visible
	if not _trail.visible:
		return
	var cam := car.get_viewport().get_camera_3d()
	var eye := cam.global_position if cam else car.global_position + Vector3.UP * 3.0
	var xf := car.get_global_transform_interpolated()
	var verts := PackedVector3Array()
	var cols := PackedColorArray()
	for i in 2:
		var pts := _trail_pts[i].duplicate()
		if pts.size() < 2:
			continue
		pts[0] = xf * (TRAIL_SIDES[i] as Vector3)   # (the head rides the drawn car)
		var n := pts.size()
		for k in n - 1:
			var a: Vector3 = pts[k]
			var b: Vector3 = pts[k + 1]
			var seg := b - a
			if seg.length() < 0.001:
				continue
			var fa := 1.0 - float(k) / float(n - 1)
			var fb := 1.0 - float(k + 1) / float(n - 1)
			var side_a := seg.cross(eye - a).normalized() * 0.16 * (0.4 + 0.6 * fa)
			var side_b := seg.cross(eye - b).normalized() * 0.16 * (0.4 + 0.6 * fb)
			var ca := Color(0.75, 0.9, 1.0, 0.7 * fa)
			var cb := Color(0.75, 0.9, 1.0, 0.7 * fb)
			verts.append_array([a - side_a, a + side_a, b + side_b, a - side_a, b + side_b, b - side_b])
			cols.append_array([ca, ca, cb, ca, cb, cb])
	if verts.is_empty():
		return
	_trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in verts.size():
		_trail_mesh.surface_set_color(cols[v])
		_trail_mesh.surface_add_vertex(verts[v])
	_trail_mesh.surface_end()
