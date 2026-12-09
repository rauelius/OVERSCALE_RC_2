class_name RCCar
extends CharacterBody3D
## Arcade RC car controller: driving, drift → boost, jumps, wall and ceiling
## driving on magnetic surfaces, and rail grinding.
##
## The big idea: the car has its own "up" (the green Y arrow of the car).
## Every frame we look at the surface under the car and tilt the car's up
## to match it. On normal ground, gravity still pulls straight down. On
## MAGNETIC surfaces (anything in the "magnetic" group), the surface pulls
## the car in instead, so it sticks to walls, ceilings and loops.
##
## Every number marked @export shows up in the Inspector when you click the
## Car node, so you can tune the feel while the game is running.

signal boost_changed(value: float)
## Emitted when the car is reset or warped, so the camera can snap to it.
signal respawned
## Hit a wall hard (closing speed), or another car (closing speed): for sounds.
signal wall_hit(impact: float)
signal car_bumped(impact: float)
## Same bump, with who it was (Battlesville's ramming damage uses it).
signal rammed(other: Node, impact: float)
## Emitted just before a reset, so the race can still move the respawn point.
signal respawning
# Events for sounds and effects (CarAudio listens to these).
signal jumped
## impact = how hard we hit the ground (downward speed).
signal landed(impact: float)
signal grind_started
signal grind_ended
signal bailed
signal pad_boosted
## (Nov 18) How many of a circling item (OrbitItems) are left; 0 = none.
signal item_count_changed(n: int)
signal ring_boosted
## Weapons: the item you're holding changed ("" = none).
signal item_changed(item: String)
## Used an item (for sounds/tests/HUD).
signal item_used(item: String)
## (Nov 17) A new item has finished rolling in the slot and can be used.
signal item_revealed(item: String)
## (Rauel, Nov 18 evening) The second item slot (the small one).
signal item2_changed(item: String)
signal item2_revealed(item: String)
## (Nov 28) Any slot changed, or the selection moved: (slots, sel, rolls).
signal slots_changed(slots: Array, sel: int, rolls: Array)
## A slot's roll landed on its item.
signal slot_revealed(i: int, item: String)
## (Nov 17, Rauel) Honeycombs held changed (0..MAX_COMBS).
signal combs_changed(n: int)
## (Nov 17, Rauel) An air trick (Y in the air) finished: its name, how many
## in a row this jump, and the boost it gave.
signal air_trick_done(trick_name: String, chain: int, boost_gained: float)
## (Nov 20) Landed while a trick was still turning (Basher Park: sloppy).
signal air_trick_cut
## (Nov 17) Landed after `tricks` air tricks (the speed burst).
signal air_trick_landed(tricks: int)
## Hit by a dart or balloon (spinning out).
signal hit_taken
signal shield_changed(up: bool)
## Landed a flip in the air (flips = how many full turns).
signal trick_landed(flips: int, boost_gained: float)
## Threw away the item without using it.
signal item_dumped(item: String)
## Came out of a powerslide with a speed kick (tier 1, 1.5 or 2).
signal drift_kicked(tier: float)
## This car's item knocked another car out (a dart, balloon, drone, zap,
## gum drop or Track-Sus).
signal scored_hit
## Something bad that isn't a spin-out: a puddle slide, a grab, mud.
signal negative_effect
## Track-Sus (invincibility) started or ended.
signal invincible_changed(on: bool)
## Hyper boost (drift kick + boost pad + boost button chained) started or ended.
signal hyper_changed(on: bool)
## (Nov 29, Rauel) Mega-boost started (true) or ended (false).
signal mega_changed(on: bool)
## Scraping along a wall: `amount` 0..1 (0 = stopped scraping), and where.
signal scraping(amount: float, point: Vector3, normal: Vector3)
## A slam in the air: toward the ground (to_wall false) or onto a wall.
signal slammed(to_wall: bool)

@export_group("Model")
## A 3D model (.glb / .gltf / .tscn) to use instead of the placeholder boxes.
## It's scaled automatically so its length matches Model Length.
@export var model: PackedScene
## Length of the car body in units (the placeholder is 1.9 long).
@export var model_length := 1.9
## Turn the model if it faces the wrong way (degrees around up).
## The car drives toward -Z (Godot's "forward").
@export var model_turn_deg := 0.0
## Raise or lower the model if it floats or sinks into the road.
@export var model_lift := 0.0
## If the model has its own wheels, hide the placeholder wheels.
@export var model_has_wheels := true
## Body color: the "Paint" material of a painted shell, or the paint mask of
## a model made by tools/convert_car.py. Other models keep their own colors.
@export var paint_color := Color(0.95, 0.36, 0.07):
	set(value):
		paint_color = value
		tint(_paint_mat, value)
		if rc_rig:
			rc_rig.set_paint(value)
## Use the car picked in the main menu (turned off for AI racers).
@export var use_garage := true
## The car's hidden class (light / medium / heavy), set from the Garage.
var car_class := "medium"
## How hard it is to shove (car-to-car contact); set by the class and driver.
@export var mass := 1.0
## Who's driving (a Roster id; "" = nobody in particular).
var driver_id := ""
## Engine sound (CarAudio.VOICES key; "" = the default Mustang). Set by Garage.apply.
var engine_voice := ""

@export_group("Weapons")
## How long a hit spins you out (seconds).
@export var spin_time := 1.1
@export_group("Walls")
## Slide along walls with sparks (false = the old behaviour: a head-on hit
## stops you).
@export var wall_scrape := true
## Speed kept when you hit a wall dead-on (glancing hits keep more). The car
## turns to run along the wall instead of stopping.
@export var wall_keep_head_on := 0.5
## Speed lost per second while scraping along a wall.
@export var wall_scrape_drag := 9.0
@export_group("Weapons")
## How long a puddle makes you slide.
@export var slip_time := 1.2
## How long a shield lasts if nothing hits it.
@export var shield_duration := 10.0
## Battery Surge: how long it lasts, and its top speed.
@export var surge_time := 3.5
@export var surge_speed := 56.0
## Gum Drops: how long a car that hits one is stuck in the gum, and how
## slow it crawls meanwhile (a fraction of top speed).
@export var gum_time := 1.4
@export var gum_crawl := 0.4

@export_group("Drafting")
## Tucked in behind another car (within this distance, nearly straight
## behind), the air is easier: top speed and acceleration go up and the
## boost meter fills slowly. Pull out to slingshot past.
@export var draft_reach := 16.0
@export var draft_bonus := 4.5
@export var draft_boost_rate := 6.0

@export_group("Driving")
## Top speed from the engine alone (units per second).
@export var max_speed := 32.0
## How quickly the car gets up to speed.
@export var acceleration := 28.0
## How hard the brake slows you down.
@export var brake_force := 50.0
## Top speed when reversing.
@export var reverse_speed := 12.0
## How quickly the car slows down when you let go of the throttle.
@export var coast_drag := 8.0
## Turning speed in radians per second at full grip.
@export var steer_speed := 2.8
## How fast sideways sliding is cancelled out. Higher = more "on rails".
@export var grip := 12.0

@export_group("Drift and Boost")
## Turning multiplier while drifting (tighter turns).
@export var drift_steer_multiplier := 1.35
## Grip while drifting. Lower = more slide.
@export var drift_grip := 3.2
## Boost meter gained per second of drifting (meter goes 0 to 100).
@export var drift_charge_rate := 35.0
## Let go of a drift held at least this long (seconds) for a speed kick of
## `drift_kick` (x1.5 past 1.2 s, x2 past 2 s).
@export var drift_kick_min_time := 0.5
@export var drift_kick := 6.0
## Top speed while boosting.
@export var boost_speed := 48.0
## How quickly boost pushes you to boost_speed.
@export var boost_acceleration := 70.0
## Boost meter spent per second while boosting.
@export var boost_drain_rate := 40.0
## Meter a boost pad adds as you cross it (half a bar).
@export var pad_boost_meter := 50.0
## Hyper boost: a drift kick, a boost pad and the boost button all within
## this many seconds of each other.
@export var hyper_window := 3.0
## Hyper boost adds this to top speed and boost speed until you touch a wall
## or another car.
@export var hyper_bonus := 7.0
@export_group("Track-Sus")
## Track-Sus (the invincibility item): how long it lasts; each car it knocks
## out adds sus_bonus_time. (No pull since Oct 8: you have to hit them.)
@export var sus_time := 6.67   # (Oct 11, Rauel: was 20; 5 before Oct 8)
@export var sus_bonus_time := 2.0
## Top speed while it's on.
@export var sus_speed := 64.0

@export_group("Air")
## Speed given by a jump, pushing away from whatever you're driving on.
@export var jump_velocity := 10.0
## Number of jumps before you have to land again (2 = jump + hover).
@export var max_jumps := 2
## Hover: press jump again in the air and hold it. It runs on the boost
## meter (this much per second) and holds you up, rising gently. With an
## empty meter the second press is a plain, wobblier jump instead.
@export var hover_drain := 30.0
@export var hover_climb := 0.5
@export var hover_min_boost := 3.0
## How much an empty-meter second jump knocks the car around (turn rate).
@export var rough_jump_wobble := 1.6
## How fast gravity pulls the car down.
@export var gravity := 30.0
## Turning speed while in the air.
@export var air_steer_speed := 2.8
## How quickly your turn in the air changes when you move the stick.
## Lower = the car keeps spinning the way it was turning for longer.
@export var air_turn_response := 4.0
## How much your path keeps curving with the car while airborne.
## 1 = the path follows the nose exactly, 0 = flies dead straight.
@export_range(0.0, 1.0) var air_carve := 0.95
## After landing, grip eases in over this many seconds (no sudden snap).
@export var landing_soften_time := 0.25
## Grip right at the moment of landing, as a fraction of normal grip.
@export_range(0.0, 1.0) var landing_grip := 0.35
## How quickly the car rights itself in the air after leaving a wall or loop.
@export var air_level_speed := 2.5
## Flipping in the air (left stick up/down, or I/K): how fast it turns.
@export var air_pitch_speed := 5.0
## Plane-style air control: how far into a pitch (radians) the flight path
## follows the nose, and how closely.
@export var air_glide_range := 1.0
@export_range(0.0, 1.0) var air_glide_follow := 0.55
## Nose up in the air (within the glide range) lets you fall this much
## slower: a short glide.
@export_range(0.0, 1.0) var air_glide_lift := 0.35
## How far the car banks into a turn in the air (radians at full turn).
@export var air_bank := 0.5
## Boost meter for each full flip you land.
@export var flip_boost := 25.0
## Mid-flip this close to the ground (m), the car is put back on its wheels
## (a forgiving landing). Basher Park makes it shorter, so flips finish.
@export var air_flip_guard := 3.5
## If the car falls below this height, it respawns.
@export var kill_height := -40.0
## (Nov 21, Rauel: "on a few tracks the player just appears back on the
## track instead of being rescued by the drone") Racing turns this on for
## the players: falling past kill_height calls the rescue drone (it stops
## the car where it is and flies it back) instead of putting it back at once.
var kill_rescue := false
## Speed the car is given when it respawns (0 = start from a standstill).
@export var respawn_speed := 0.0

@export_group("Boost Pads")
## How long a boost pad keeps pushing you at boost speed (seconds).
@export var pad_boost_time := 1.0
## Boost meter a boost ring adds.
@export var ring_boost_meter := 15.0
## Extra push a boost ring gives in its direction.
@export var ring_push := 10.0

@export_group("Magnetic Surfaces")
## How quickly the car tilts to match the surface under it.
@export var surface_align_speed := 14.0
## How hard magnetic surfaces pull the car in (this replaces gravity there).
@export var magnet_strength := 40.0
## How far "below" the car (along its own up) we look for a surface.
@export var ground_probe_length := 1.6
## Normal (non-magnetic) slopes steeper than this don't tilt the car.
@export var max_normal_slope_deg := 55.0
## After jumping off a magnetic surface, ignore magnets for this long.
@export var magnet_release_time := 0.4

@export_group("Bumps and Crests")
## When the ground drops away faster than a flying car would fall (over the
## top of a bump, off the end of a steep climb), let go of it and fly,
## keeping this much of the upward speed (1 = full, 0 = stay glued).
@export var bump_pop := 0.75
## How far ahead (seconds of travel) to look for the ground dropping away.
@export var crest_lookahead := 0.08
## The ground has to fall away at least this much more than a free car would.
@export var crest_margin := 0.04
## Below this speed the car always hugs the ground.
@export var crest_min_speed := 10.0

@export_group("Slam and Wall Ride")
## Tap drift in the air to slam: straight down onto the ground, or, while
## steering toward a wall that's close by, sideways into the wall to ride it.
@export var slam_speed := 32.0
## How far away a wall can be and still be slammed onto.
@export var slam_reach := 7.0
## Slamming onto a wall (steer toward it while slamming). Off since Oct 8
## (Rauel: it fired by accident and threw the car about); the slam straight
## down onto the road stays.
@export var wall_slam := false
## How long any wall holds you after a slam (purple magnetic surfaces hold
## you for good). Drop below wall_ride_min_speed and you fall off.
@export var wall_ride_time := 4.0
@export var wall_ride_min_speed := 18.0

@export_group("Grinding")
## How far to the side of a rail (in units) you can be and still land on it.
@export var grind_catch_width := 1.0
## How far above the rail's center the car can be and still land on it.
@export var grind_catch_height := 1.4
## You must be moving at least this much along the rail to land on it
## (1 = perfectly lined up, 0 = any angle). Stops side-on snaps.
@export_range(0.0, 1.0) var grind_min_alignment := 0.5
## Grinding never goes slower than this.
@export var grind_min_speed := 22.0
## Boost meter gained per second of grinding (more when well balanced).
@export var grind_charge_rate := 40.0
## How high the car sits relative to the rail's center line.
@export var grind_height := -0.05
## Seconds after leaving a rail before you can land on one again.
@export var grind_cooldown := 0.35
## Seconds after falling off a rail before you can land on one again.
@export var grind_bail_cooldown := 0.8

@export_subgroup("Balance")
## How strongly a lean grows on its own. Higher = harder to balance.
@export var balance_instability := 3.2
## How strongly steering pushes your lean back. Higher = easier.
@export var balance_control := 4.5
## Random wobble strength. Higher = shakier rails.
@export var balance_wobble := 1.5
## How much curved rails throw you to the outside of the bend.
@export var balance_curve_push := 0.025
## How quickly lean motion settles. Higher = calmer, more forgiving.
@export var balance_damping := 1.2
## Visual lean (degrees) when you're right at the edge of falling.
@export var balance_max_lean_deg := 40.0

## Current forward speed. Negative means reversing.
var speed := 0.0
## Boost meter, 0 to 100.
var boost := 0.0
var is_drifting := false
var is_boosting := false
## 0..1: how much slipstream we're in right now (for the HUD and sound).
var drafting := 0.0
var is_grinding := false
## Grinding lean: 0 = balanced, -1 = falling off right, +1 = falling off left.
var grind_balance := 0.0
## True when the surface under the car is magnetic.
var on_magnetic := false
## A mode rig can own airborne thrust and resource use; racing keeps defaults.
var rig_air_boost := false
## What the wheels are on: "asphalt", "wood", "sand" or "magnetic"
## (for sounds and, later, effects). Set a "surface" metadata on any
## StaticBody3D to tag it.
var surface := "asphalt"
var _stunt_grip := 1.0   # Basher Park's eased surface grip (see _update_surface)
## How each surface drives: [grip multiplier, top-speed multiplier].
## Anything not listed drives like asphalt.
const SURFACE_FEEL := {
	"tile": [0.5, 1.0], "marble": [0.38, 1.0], "carpet": [1.15, 0.9],
	"metal": [0.8, 0.82], "wet_sand": [1.0, 1.04], "soft_sand": [0.75, 0.7],
	"mud": [0.55, 0.68], "water": [0.65, 0.78],
	"playfield": [0.7, 1.04], "glass": [0.85, 1.0], "leaf": [0.85, 0.98],
	"snow": [0.78, 0.97], "ice": [0.42, 1.03], "powder": [0.7, 0.82],
	"dust": [0.5, 0.98], "thick_mud": [0.45, 0.42],
}


func _feel() -> Array:
	if mud_until > Time.get_ticks_msec():
		return SURFACE_FEEL["thick_mud"]
	return SURFACE_FEEL.get(surface, [1.0, 1.0])


## Hand the car over to a set piece for `seconds`: no driving, no physics
## of its own (the set piece moves it, then usually calls respawn()).
func hold(seconds: float) -> void:
	held_left = seconds
	negative_effect.emit()
	if is_grinding:
		_end_grind(Vector3.ZERO)
	is_hovering = false


## Squash the car's body flat (a hand came down on it), or put it back.
func squish(amount: float) -> void:
	if _body:
		_body.scale = Vector3(1.0 + amount * 0.3, maxf(1.0 - amount, 0.15), 1.0 + amount * 0.3)
## When false, the car ignores the player (used for countdowns and finishes).
var controls_enabled := true
## Basher Park (the stunt mode): its StuntRig while the car is in that mode
## (scripts/stunt/stunt_rig.gd). Everything the stunt mode changes about the
## car goes through it: flips, rolls and spins in the air instead of the
## racing air control, the preload jump, rail locks and lip holds, the
## automatic throttle, landings judged. With no rig (racing) none of it
## runs.
var stunt: Node = null
## Battlesville (the battle mode): its BattleRig while the car is in that
## mode (scripts/battle/battle_rig.gd): health, guns, the special, turbo.
## The driving underneath is the racing car's.
var battle: Node = null
## True for AI racers: the car reads bot_input instead of the controller.
var bot := false
## Online (Oct 16): another computer drives this car; it only shows where
## that computer says it is (NetRace moves it; its own physics is off). Hits
## on it are that computer's to decide, so they do nothing here.
var net_puppet := false
## AI controls, by action name: 0..1 (e.g. {"accelerate": 1.0, "steer_left": 0.4}).
var bot_input := {}
var _bot_now := {}
var _bot_last := {}
## (Nov 17, Rauel) A new item rolls in the slot for ITEM_ROLL_TIME before it
## can be used; the fire button stops the roll early (it doesn't fire).
const ITEM_ROLL_TIME := 2.0
## (Nov 28, Rauel Q1-Q9) Three item slots: 0 left, 1 middle, 2 right. `sel`
## is the selected one (drawn big; the middle to start), the one Use and Drop
## act on. Item boxes fill the middle, then the left, then the right; with
## all three full a box gives nothing (no more swapping). D-pad left/right
## (B / N) moves the selection. When the selected slot empties, the next
## filled one (middle, left, right) moves into it, so a player who never
## switches plays as before.
const FILL_ORDER := [1, 0, 2]
var slots: Array[String] = ["", "", ""]
var slot_roll: Array[float] = [0.0, 0.0, 0.0]
var sel := 1
## Weapons: "" (none), "dart", "balloon", "shield", "gum", "surge", "drone",
## "sus", "slam" or "tornado"... (weapons.gd): the selected slot's item.
var item: String:
	get:
		return slots[sel]
	set(v):
		slots[sel] = v
var item_roll_left: float:
	get:
		return slot_roll[sel]
	set(v):
		slot_roll[sel] = v
## (Old two-slot name) the next item after the selected one, or "".
var item2: String:
	get:
		for i in FILL_ORDER:
			if i != sel and slots[i] != "":
				return slots[i]
		return ""
## (Nov 17, Rauel) Honeycombs: each held adds COMB_SPEED to the top speed
## (1%, up to 10 combs). Picked up on the track (Honeycomb) or 5 from an
## item box; 3 lost when the rescue drone fetches you, 3 knocked onto the
## road when an item hits you.
## (Nov 17, Rauel) Air tricks, tap style: in a race, each tap of Y
## (stunt_lock) in the air does one quick trick: the stick picks it (left or
## right a tail whip, forward a nose pop, back a wheelie pop, centred a
## twirl). Tap again when it's done for another: short hops fit 1, big
## jumps 2-3, the giant ones 6-8. Each trick adds boost to the meter, and
## landing after any gives a speed burst (bigger for more). A tap just
## before the lip counts. Only the visual body moves (the car stays level),
## so landing mid-trick is safe: it straightens out, that one doesn't count.
var air_tricks := false            # (set by the RaceManager)
## (Nov 20, Rauel) Select / R puts the car back on the track. Wheel-Ball
## turns it off (Select is its ball cam there).
var reset_respawns := true
## (Nov 20, Wheel-Ball) Bumping into something mid-trick (the ball, a car,
## a wall) or touching down on a wall just cancels the trick: no sloppy
## landing. Only coming down on the floor mid-trick is one.
var trick_hit_cancels := false
## (Nov 21, Rauel: Basher Park's landings were too strict) How long one air
## trick takes here, and how far round a trick must be when the wheels come
## down for it to count as done (1.0 = racing's: anything short is cut).
var air_trick_time := AIR_TRICK_TIME
var air_trick_land_ok := 1.0
## (Nov 20, Basher Park's context Y, design/basher-big-combo-nov20.md) The
## stunt rig runs the trick's look, score and landing (no boost or landing
## burst here), and blocks a trick while a rail is in reach (Y grinds).
var trick_by_rig := false
var air_trick_blocked := false
const AIR_TRICK_TIME := 0.55   # (Rauel: giant jumps 6-8, big ones 2-3)
const AIR_TRICK_BUFFER := 0.18     # a tap this long before take-off counts
@export var air_trick_boost := 8.0
@export var air_trick_chain_bonus := 2.0
var air_trick := ""                # the one playing now ("" = none)
var air_trick_chain := 0           # finished this jump
var _trick_t := 0.0
var _trick_k := 0.0                # 0..1 through the current trick
var _trick_settle := 0.0           # 1 = fully posed, easing back to 0
var _trick_kind_last := ""
var _trick_tap_left := 0.0         # a buffered tap
var _trick_pose_on := false
var _trick_pre := Transform3D.IDENTITY
## (Nov 18, Rauel: "full air acrobatics", not mild turns.) Every tap is a
## whole stunt: a barrel roll, a front flip, a backflip or a corkscrew (spin
## and roll at once); from the third in a row they're doubles.
const TRICKS := {"roll_l": "BARREL ROLL", "roll_r": "BARREL ROLL", "front": "FRONT FLIP",
	"back": "BACKFLIP", "cork": "CORKSCREW"}
var _trick_turns := 1.0            # 1 = a single, 2 = a double
## (Nov 18, Rauel) Course lock, on the titan jumps only: the computer-guided
## Launcher flights (Falcon Field, Hubbard Park and a few others). Natural
## jumps, however big, keep full air control. While locked the path can't be
## changed: no turning, no carving, no boost steering, no stick flips, no air
## jump or hover. The car turns gently to face the way it's flying, so it
## lands heading on. The stick still swings and banks the body (the feel of
## control). Tricks still work.
var air_locked := false
var cannon_titan := false          # this Launcher flight is a titan jump
const TITAN_BOOST_RATE := 1.25     # boosting: the flight plays this much faster (same landing spot)
var _air_illusion := 0.0
var air_trick_glow := 0.0          # 0..1: the car's glow (CarEffects)
const MAX_COMBS := 10
const COMB_SPEED := 0.01
var combs := 0
var max_combs := MAX_COMBS   # (Nov 27: by difficulty, RaceDifficulty.COMB_CAPS)


func add_combs(n: int) -> void:
	var was := combs
	combs = clampi(combs + n, 0, max_combs)
	if combs != was:
		combs_changed.emit(combs)


## (Nov 18, Rauel) A comb picked up off the road (track or dropped) adds a
## quarter of the gauge, half a boost pad's. Even at 10 combs. Only meter:
## no speed burst, not part of hyper boost. The x5 item and Rob-E's stolen
## combs don't call this. Losing combs keeps the meter.
const COMB_METER := 25.0

func add_comb_meter() -> void:
	_set_boost(boost + COMB_METER)


## Lose up to `n` combs; `drop`: they fall on the road for anyone to grab.
func lose_combs(n: int, drop: bool) -> void:
	var lost := mini(n, combs)
	if lost <= 0:
		return
	combs -= lost
	combs_changed.emit(combs)
	if drop and is_inside_tree():
		Honeycomb.drop_from(self, lost)
## Seconds of shield left (0 = none).
var shield_left := 0.0
var _spin_left := 0.0
## (Nov 18, Phase 5 batch 2) Cold Shot: frozen in an ice cube, sliding on
## with no control. Black-Coffee: the screen splotch (HUD) / a bot's worse
## steering, for coffee_left seconds.
var frozen_left := 0.0
## (Nov 18) Wrenching It: the window (from the first throw; Nov 29, Rauel
## Q1/Q4: 7.5 s like the Golden Espresso Shot, was 2 s), the gap between
## throws (about 8 a second at most).
var wrench_left := 0.0
## (Nov 18 evening) Golden Espresso Shot: unlimited espresso boosts for
## gold_left seconds from the first use; a gold mug glows on the roof.
var gold_left := 0.0
var _gold_mug: Node3D
const GOLD_TIME := 7.5
var _wrench_gap := 0.0
const WRENCH_TIME := 7.5
## (Nov 29, Rauel Q2) When a timed item (wrench, gold) runs out, the item
## that moves into the slot can't fire for this long (a mash doesn't spend it).
const USE_LOCK := 0.5
var use_lock := 0.0
const WRENCH_GAP := 0.125
var coffee_left := 0.0
## (Nov 18, batch 3) Bees Knees: the bee ride flying this car (BeeRide); while
## it's set nothing can touch the car.
var bee: Node = null
## (Nov 18, last batch) Spotlight Shy: shrunk to 1/3 size and speed for
## shrink_left seconds (steer and drift only, no items); run over by a
## full-size car: squashed flat and stopped until it grows back.
var shrink_left := 0.0
var _shrink_seen := false   # (Nov 27: a shrink happened; check the body's back to full size after)
var squashed := false
var _squash_left := 0.0
## (Rauel, Nov 18 evening) Growing back comes in three little steps.
const GROW_STEPS := [0.6, 0.4, 0.2]     # seconds left when each step pops
const GROW_SCALES := [0.55, 0.78, 1.0]
var _grow_step := 0
var _full_shape: Shape3D
var _full_shape_y := 0.0
const SHRINK := 1.0 / 3.0
## Springy: in the air from a spring (ground attacks miss it).
var springing := false
var _spring_request := 0.0
var _spring_air := 0.0
var _ice: MeshInstance3D
signal coffee_splashed
var _spin_angle := 0.0
var _slip_left := 0.0
var _slip_seen := false   # for tests: has this car ever slipped
var _bubble: MeshInstance3D
var _surge_left := 0.0
var _zapped := {}         # cars this surge has already zapped
## Gum Drops trailing behind (GumDrop nodes; the item stays "gum" until the
## last one is used).
var gum_drops: Array = []
## (Nov 18) The triple darts / tops / espresso cups circling the car.
var orbit: OrbitItems = null
var _gum_left := 0.0      # stuck in gum: seconds left
var _goo: Node3D
var _trick_pitch := 0.0   # how far we've flipped this jump (radians)
var _fx: CarEffects

var _jumps_left := 0
## True while hovering on the jump button (see hover_drain).
var is_hovering := false
## Wall ride: seconds left that any surface holds the car like a magnet.
var wall_ride_left := 0.0
var _slam_normal := Vector3.ZERO   # slamming sideways: the wall we're heading for
var _slam_left := 0.0
## (Nov 25, Basher Park) Bounce up off the ground next frame (slam-bounce).
var bounce_request := false
var _on_ride_wall := false        # stuck to an ordinary wall by a wall ride
var _launch_left := 0.0           # just popped off a crest: no floor snapping
## Fired by a Launcher: seconds of cannon flight left (boost and hover don't
## change the arc; steering only nudges you sideways).
var cannon_left := 0.0
## Hazards that deal with you themselves (mud with something lurking in it)
## set this (Time.get_ticks_msec()) so the off-track reset leaves you be.
var offtrack_excused_until := 0
## In thick mud until this time (Time.get_ticks_msec()); set by a MudField.
var mud_until := 0
## Seconds something else is holding (and moving) the car; see hold().
var held_left := 0.0
## Actions switched off for now (Battlesville stuns: an EMP'd car can't
## boost or shoot, a frozen one can't drive). Keys are action names as the
## car asks for them ("boost", "accelerate"...); empty everywhere else.
var blocked_actions := {}
## In a beam (the Drone Attack's red laser, Captain Kidd's UFO): lifted off
## the road and held there for `beam_left` seconds. Shaking the stick left
## and right (and, for the drone, jumping) fills `beam_struggle`; at 1 you
## break free. Whoever holds the car sets `beam_point` and hears the result
## from `beam_ended(escaped)`.
var beam_left := 0.0
var beam_struggle := 0.0
var beam_kind := ""
var beam_point := Vector3.ZERO
var _beam_side := 0
var _beam_t := 0.0
signal beam_ended(escaped: bool)
## Speed going into this frame's move (before any wall took it off): what
## breakable things measure a hit by.
var impact_speed := 0.0
## In a tractor beam until this time (Time.get_ticks_msec()): held to a
## crawl unless boosting, and floaty in the air. Set by the UFO.
var tractor_until := 0
## Top speed in a tractor beam (boost ignores it).
@export var tractor_speed := 20.0
var _last_respawn_ms := -10000
var _snap_length := 0.5           # the car's normal floor snap
var _drift_direction := 0.0
var _spawn_transform: Transform3D
var _magnet_release_left := 0.0
var _grind_rail: Path3D
var _grind_offset := 0.0
var _grind_dir := 1.0
var _grind_cooldown_left := 0.0
var _balance_velocity := 0.0
var _wobble_time := 0.0
var _wobble_phase := Vector3.ZERO
var _guide := Vector3.ZERO
var _pad_boost_left := 0.0
var _air_time := 0.0
var _drift_time := 0.0          # how long the current drift has lasted
var _drift_kick_left := 0.0     # the exhaust flares for a moment after a kick
var _yaw_rate := 0.0
var _air_yaw_step := 0.0
var _since_land := 99.0
# Wheels inside the 3D model (named Wheel_FL / FR / RL / RR), if it has them.
var _model_wheels := {}
var _model_wheel_radius := 0.3
var _paint_mat: Material
const PAINT_SHADER := preload("res://shaders/car_paint.gdshader")
var _wheel_spin := 0.0
## (Nov 17) The charged launch: 0 to 1 while gas has been held since "3" in
## the countdown. The rear wheels spin and glow (CarEffects); RaceManager sets it.
var launch_charge := 0.0
var _rear_spin := 0.0
## (Nov 19) Gas held at "2" or "1", too late to charge (0..1): only a little
## throttle shudder and rev (LaunchFx).
var launch_rev := 0.0
## (Nov 19, Rauel) The race start's look and sound (LaunchFx; RaceManager
## makes it at the countdown).
var launch_fx: LaunchFx = null
## A launch fired (online: the others show it): "charged" or "perfect".
signal launched(kind: String)
## The launch pose's offsets last frame (taken off before the pose code).
var _lfx := Vector4.ZERO   # pitch, roll, yaw, lift
var _visual_steer := 0.0
## The RC basher chassis and suspension (roster shells only; see rc_rig.gd).
var rc_rig: RCRig
## (Dec 2) Replays say whether the car was in the air (its physics is off, so
## is_on_floor() would be stale): -1 = ask the physics, 0 = down, 1 = in the air.
var look_air := -1
## How far the shell sits above where it used to (the RC rig's big wheels).
var _shell_lift := 0.0
## A Drone Attack is coming for this car until this time (msec): HUD warning.
var drone_warning_until := 0
## A Top of Doom is after this car until this time.
var top_warning_until := 0
## True while hyper boost is on (see hyper_window).
var is_hyper := false
## (Nov 29, Rauel) Mega-boost: a players' reward in races (RaceManager sets
## mega_enabled on their cars; never the AI). 7 s of unbroken boost (button,
## pads or rings; in the air and on rails too), or 6 s when the boost started
## right after a trick. Broken by letting the boost lapse, any brake press,
## a wall knock, any car contact, a hit, a respawn or a bail. Looks and sound
## only: no extra speed (MegaBoostFx, the chase camera, the HUD).
var mega_enabled := false
var is_mega := false
const MEGA_TIME := 7.0
const MEGA_TIME_AFTER_TRICK := 6.0
## "Right after a trick": the boost began within this long of the landing.
const MEGA_TRICK_WINDOW := 1.0
var _mega_run := -1.0          # seconds of unbroken boost (-1: not boosting)
var _mega_need := MEGA_TIME
var _t_trick_land := -99.0
var mega_fx: MegaBoostFx
var _clock := 0.0
var _t_kick := -99.0
var _t_pad := -99.0
var _t_boost := -99.0
var _was_boosting := false
var _spin_total := 1.1
## Seconds of Track-Sus left (0 = off).
var sus_left := 0.0
var _sus_t := 0.0
var _sus_hits := {}           # car -> msec it can be hit again
var _fedora: Node3D
var _sus_overlay: ShaderMaterial
var _model_top := 1.0
## Pulls from outside (Track-Sus): added to the motion, fades fast.
var external_velocity := Vector3.ZERO
## The most an outside push can add, and the hard top speed (x boost speed).
const EXTERNAL_MAX := 24.0
const SPEED_CAP := 2.2
var _last_fall_speed := 0.0

@onready var _body: Node3D = $Body
@onready var _front_wheels: Array[Node3D] = [$Body/WheelFL, $Body/WheelFR]
@onready var _all_wheels: Array[Node3D] = [$Body/WheelFL, $Body/WheelFR, $Body/WheelRL, $Body/WheelRR]


func _ready() -> void:
	_snap_length = floor_snap_length
	add_to_group("cars")
	_spawn_transform = global_transform
	_jumps_left = max_jumps
	if use_garage and Garage.selected >= 0:
		Garage.apply(self, Garage.selected)
		if Garage.paint.a > 0.0:
			paint_color = Garage.paint
	if use_garage and Roster.selected >= 0:
		var d := Roster.current()
		driver_id = d.id
		DriverTune.apply(self, d)
	if model:
		_apply_model()
	_setup_effects()
	if OS.has_environment("OLD_WALLS"):
		wall_scrape = false   # tests: the old stop-dead walls
	if OS.has_environment("NO_HYPER"):
		hyper_window = -1.0
	wall_hit.connect(func(_i: float): end_hyper())
	car_bumped.connect(func(_i: float): end_hyper())
	hit_taken.connect(end_hyper)
	respawning.connect(end_hyper)
	bailed.connect(end_hyper)
	# (Nov 29, Rauel Q32) Rumble: item hits, wall crashes, hard bumps, big
	# landings, bails.
	hit_taken.connect(func(): _rumble(0.7, 0.9, 0.4))
	wall_hit.connect(func(i: float): _rumble(0.4, clampf(remap(i, 6.0, 30.0, 0.35, 0.9), 0.35, 0.9), clampf(remap(i, 6.0, 30.0, 0.18, 0.35), 0.18, 0.35)))
	car_bumped.connect(func(i: float):
		if i > 8.0:
			_rumble(0.5, 0.3, 0.18))
	landed.connect(func(i: float):
		if i > 10.0:
			_rumble(0.3, clampf(remap(i, 10.0, 30.0, 0.3, 0.8), 0.3, 0.8), 0.22))
	bailed.connect(func(): _rumble(0.6, 0.7, 0.3))
	# (Nov 29) The same things break a mega-boost run.
	wall_hit.connect(func(_i: float): mega_break())
	car_bumped.connect(func(_i: float): mega_break())
	hit_taken.connect(mega_break)
	respawning.connect(mega_break)
	bailed.connect(mega_break)
	air_trick_landed.connect(func(_n: int): _t_trick_land = _clock)
	trick_landed.connect(func(_f: int, _g: float): _t_trick_land = _clock)
	_maybe_headlights.call_deferred()


## Dark tracks (their scene root has the "headlights" meta) give every car
## a pair of headlamps: a spot light ahead and two glowing lenses.
func _maybe_headlights() -> void:
	var n: Node = get_parent()
	while n and not n.has_meta("headlights"):
		n = n.get_parent()
	if n == null or not bool(n.get_meta("headlights")) or has_node("Headlights"):
		return
	var length := model_length if model else 2.0
	var lamps := Node3D.new()
	lamps.name = "Headlights"
	add_child(lamps)
	var spot := SpotLight3D.new()
	spot.name = "Beam"
	spot.light_color = Color(1.0, 0.93, 0.78)
	spot.light_energy = 3.0
	spot.spot_range = 34.0
	spot.spot_angle = 32.0
	spot.spot_attenuation = 0.8
	spot.shadow_enabled = false
	spot.position = Vector3(0, length * 0.18 + _shell_lift, -length * 0.5)
	spot.rotation_degrees = Vector3(-6, 0, 0)
	lamps.add_child(spot)
	var lens := Weapons.lit(Color(1.0, 0.95, 0.8), 0.3, 3.0)
	# RC shells have their own lit headlights; the add-on lenses would float.
	for s: float in ([] if rc_rig else [-1.0, 1.0]):
		var m := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = length * 0.05
		sm.height = length * 0.1
		m.mesh = sm
		m.material_override = lens
		m.position = Vector3(s * length * 0.2, length * 0.14 + _shell_lift, -length * 0.49)
		lamps.add_child(m)


func _apply_model() -> void:
	# Hide the placeholder body parts and put the real model in their place.
	for part in ["Chassis", "Cabin", "Spoiler", "SpoilerPost"]:
		var n := _body.get_node_or_null(part) as Node3D
		if n:
			n.visible = false
	if model_has_wheels:
		for w in _all_wheels:
			w.visible = false
	var inst := model.instantiate() as Node3D
	inst.name = "Model"
	var holder := Node3D.new()
	holder.name = "ModelHolder"
	holder.rotation_degrees.y = model_turn_deg
	_body.add_child(holder)
	holder.add_child(inst)
	rc_rig = RCRig.attach(inst, car_class, paint_color)
	# The driver in the seat (Oct 14 test: Amelia in the Bee Mobile).
	if not OS.has_environment("NO_DRIVERS"):
		CarDriver.seat(inst, model.resource_path)
	# Fit: measure the model, scale its longest side to model_length, sit it
	# on the ground (y = 0) and center it.
	var box := RCRig.bounds(inst) if rc_rig else _measure(inst)
	if box.size == Vector3.ZERO:
		return
	var longest := maxf(box.size.x, box.size.z)
	var k := model_length / maxf(longest, 0.001)
	inst.scale = Vector3.ONE * k
	var center := box.get_center() * k
	inst.position = Vector3(-center.x, -box.position.y * k + model_lift, -center.z)
	_model_top = box.size.y * k + model_lift
	if rc_rig:
		_shell_lift = -rc_rig.ground_y * k
		# (Dec 2: with the new motion on, the rig finds landings and hits
		# itself, from the car's movement, so replays get them too.)
		landed.connect(func(impact: float): if not rc_rig.new_motion: rc_rig.kick(-clampf(impact / 14.0, 0.0, 1.0) * 5.0))
		car_bumped.connect(func(impact: float): if not rc_rig.new_motion: rc_rig.kick(-0.6, randf_range(-1.0, 1.0) * clampf(impact / 10.0, 0.2, 1.0)))
		wall_hit.connect(func(impact: float): if not rc_rig.new_motion: rc_rig.kick(-0.4, randf_range(-0.8, 0.8) * clampf(impact / 10.0, 0.2, 1.0)))
		respawned.connect(rc_rig.reset_motion)
	# Spinning wheels: find them by name and remember their resting pose.
	for wheel_name in ["Wheel_FL", "Wheel_FR", "Wheel_RL", "Wheel_RR"]:
		var w := inst.find_child(wheel_name, true, false) as Node3D
		if w:
			_model_wheels[wheel_name] = [w, w.basis]
			_model_wheel_radius = maxf((w.position.y - box.position.y) * k, 0.05)
	_setup_paint(inst)


## (Nov 28, Rauel) The car looks `k` times its size (racing bosses): the
## model and its effects (exhausts, flames) grow from the car's middle on the
## ground; the body, collisions and handling stay as they are.
var look_scale := 1.0
func set_look_scale(k: float) -> void:
	var holder := _body.get_node_or_null("ModelHolder") as Node3D
	if holder == null:
		return
	var r := k / look_scale
	look_scale = k
	holder.scale *= r
	for c in _body.get_children():
		if c != holder and c is Node3D and (_is_effect(c) or c.has_meta("car_fx")):
			(c as Node3D).position *= r
			(c as Node3D).scale *= r
	_vbox = AABB()
	_model_top *= r


func _setup_paint(inst: Node3D) -> void:
	_paint_mat = make_paintable(inst, paint_color)
	if rc_rig:
		rc_rig.set_paint(paint_color)


## Makes the body's paint recolourable. A painted shell (Rauel's, Oct 7) has
## a material named "Paint": it gets its own copy in `color`. A converted body
## has one textured material whose alpha marks the paint: it's swapped for the
## paint shader. Returns the material to pass to tint() (null if the model has
## neither). Also used by the menus.
static func make_paintable(inst: Node3D, color: Color) -> Material:
	var body := inst.find_child("Body", true, false) as MeshInstance3D
	if body == null or body.mesh == null:
		return _make_parts_paintable(inst, color)
	for i in body.mesh.get_surface_count():
		var m := body.mesh.surface_get_material(i)
		if m and m.resource_name == "Paint" and m is BaseMaterial3D:
			var own := (m as BaseMaterial3D).duplicate() as BaseMaterial3D
			own.albedo_color = color
			body.set_surface_override_material(i, own)
			return own
	var src := body.mesh.surface_get_material(0) as BaseMaterial3D
	if src == null or src.albedo_texture == null:
		return null
	var mat := ShaderMaterial.new()
	mat.shader = PAINT_SHADER
	mat.set_shader_parameter("base_tex", src.albedo_texture)
	mat.set_shader_parameter("mr_tex", src.roughness_texture if src.roughness_texture else src.metallic_texture)
	mat.set_shader_parameter("emit_tex", src.emission_texture)
	mat.set_shader_parameter("paint_color", color)
	# (Oct 29) Rauel's Tripo cars (tools/cars/tripo_car.py) keep their own
	# painted texture: the Body says which colour its paint really is
	# (extras "paint_bake"), and has a normal map.
	if src.normal_texture:
		mat.set_shader_parameter("normal_tex", src.normal_texture)
	var ex = body.get_meta("extras", {})
	if ex is Dictionary and ex.has("paint_bake"):
		var b: Array = ex.paint_bake
		mat.set_shader_parameter("bake_color", Color(float(b[0]), float(b[1]), float(b[2])))
	body.set_surface_override_material(0, mat)
	return mat


## A driver car (assets/models/vehicles/, Oct 13) has no single "Body" mesh:
## its "Paint" material is on many parts (body, doors, hood, lid...). They all
## share one copy in `color`, so tint() recolours them together. Null if no
## part uses Paint.
static func _make_parts_paintable(inst: Node3D, color: Color) -> Material:
	var own: BaseMaterial3D = null
	for mi in inst.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(i)
			if src and src.resource_name == "Paint" and src is BaseMaterial3D:
				if own == null:
					own = (src as BaseMaterial3D).duplicate() as BaseMaterial3D
					own.albedo_color = color
				m.set_surface_override_material(i, own)
	return own


## Sets the colour on a material from make_paintable().
static func tint(mat: Material, color: Color) -> void:
	if mat is ShaderMaterial:
		(mat as ShaderMaterial).set_shader_parameter("paint_color", color)
	elif mat is BaseMaterial3D:
		(mat as BaseMaterial3D).albedo_color = color


func _measure(root: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		var xf := _relative_transform(m, root)
		var b := xf * m.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


func _relative_transform(node: Node3D, root: Node3D) -> Transform3D:
	var xf := Transform3D.IDENTITY
	var n: Node = node
	while n != root and n is Node3D:
		xf = (n as Node3D).transform * xf
		n = n.get_parent()
	return xf


func _physics_process(delta: float) -> void:

	if bot:
		_bot_last = _bot_now
		_bot_now = bot_input.duplicate()
	if not bot and controls_enabled and held_left <= 0.0 and reset_respawns and _just_pressed("reset"):
		if battle != null:
			battle.call("right_car")   # (Battlesville: no respawns; just back on its wheels)
		else:
			respawn()   # (the Back / Select button, or R)
		return
	if beam_left > 0.0:
		_update_beam(delta)
		return
	if held_left > 0.0:
		# Something has hold of us (a hand, a head, a hook, a tractor beam):
		# it moves the car; we just wait.
		held_left -= delta
		velocity = Vector3.ZERO
		speed = 0.0
		is_drifting = false
		is_boosting = false
		return
	if stunt != null and stunt.call("take_over", delta):
		return   # (Basher Park: holding a lip)
	_magnet_release_left = maxf(_magnet_release_left - delta, 0.0)
	_grind_cooldown_left = maxf(_grind_cooldown_left - delta, 0.0)
	_pad_boost_left = maxf(_pad_boost_left - delta, 0.0)
	_since_land += delta
	_clock += delta
	if mega_enabled:
		_update_mega(delta)
	_update_weapons(delta)

	if global_position.y < kill_height:
		if kill_rescue and not bot:
			var rd := load("res://scripts/rescue_drone.gd") as GDScript
			if bool(rd.call("busy", self)) or rd.call("rescue", self) != null:
				return
		respawn()
		return

	if is_grinding:
		_update_grind(delta)
		_update_visuals(0.0, delta)
		return

	var throttle := _strength("accelerate") - _strength("brake")
	if battle != null:
		# Battlesville (Oct 8, Rauel): the left stick up is an extra gas
		# pedal, down an extra brake.
		throttle = maxf(_strength("accelerate"), _strength("pitch_down")) - maxf(_strength("brake"), _strength("pitch_up"))
	var steer := _axis("steer_right", "steer_left")
	if _spin_left > 0.0 or frozen_left > 0.0 or squashed:
		throttle = 0.0   # spinning out (or frozen, or squashed flat): no control for a moment
		steer = 0.0
		is_drifting = false
	var on_floor := is_on_floor()

	_update_surface(on_floor, delta)
	_update_draft(on_floor, delta)
	_update_drift(steer, on_floor, delta)
	_update_speed(throttle, on_floor, delta)
	if shrink_left > 0.0:
		# (Spotlight Shy) A third of the speed, boosting or not; flat: stopped.
		speed = 0.0 if squashed else minf(speed, (boost_speed if is_boosting else max_speed) * SHRINK)
	_update_air_lock(steer, on_floor, delta)
	_update_steering(steer, on_floor, delta)
	_update_velocity(on_floor, delta)
	_update_jump(on_floor)
	_update_slam(on_floor, steer, delta)

	_check_crest(on_floor, delta)
	# Tell Godot which way is "up" for this car, so is_on_floor() works on
	# walls and ceilings too.
	up_direction = global_basis.y
	var fall_speed := -velocity.dot(global_basis.y)
	var pre_velocity := velocity
	var pre_position := global_position
	impact_speed = absf(speed)
	# A push from outside (Track-Sus pulling you in) moves you this tick
	# only: it's taken back off afterwards. (It used to stay in the velocity,
	# so in the air, where nothing steers the velocity back, a pull added up
	# every tick and flung cars far off the track.)
	var ext := external_velocity.limit_length(EXTERNAL_MAX)
	if ext.length_squared() > 0.01:
		velocity += ext
		external_velocity = external_velocity.lerp(Vector3.ZERO, 1.0 - exp(-8.0 * delta))
	else:
		ext = Vector3.ZERO
	move_and_slide()
	if ext != Vector3.ZERO:
		velocity -= ext
	# Safety net: nothing on the track should ever have a car going this fast
	# (cannon and launcher flights excepted).
	if cannon_left <= 0.0:
		var cap := boost_speed * SPEED_CAP
		if velocity.length_squared() > cap * cap:
			velocity = velocity.limit_length(cap)
	_shove_cars(pre_velocity)
	_check_wall_hit(pre_velocity)
	_keep_speed_over_seams(on_floor, pre_velocity, pre_position, delta)
	_track_air(on_floor, fall_speed, delta)
	if wall_scrape:
		_scrape_walls(pre_velocity, delta)
	else:
		_sync_speed_after_hits()
	_try_start_grind()
	_update_visuals(steer, delta)


## (Nov 17, Rauel) Air tricks (see air_tricks): taps, play, chain, landing.
func _update_air_trick(delta: float) -> void:
	if not air_tricks or net_puppet:
		return
	var flying := not is_on_floor() and not on_magnetic and not is_grinding
	if controls_enabled and _just_pressed("stunt_lock"):
		_trick_tap_left = AIR_TRICK_BUFFER
	_trick_tap_left = maxf(_trick_tap_left - delta, 0.0)
	if flying and air_trick == "" and _trick_tap_left > 0.0 and _spin_left <= 0.0 and not in_beam() and not air_trick_blocked:
		_trick_tap_left = 0.0
		_start_air_trick()
	if air_trick != "" and trick_hit_cancels:
		if (flying and get_slide_collision_count() > 0) or (not flying and not (is_on_floor() and get_floor_normal().y > 0.7)):
			cancel_air_trick()
	if air_trick != "":
		if not flying and _trick_k < air_trick_land_ok:
			air_trick = ""   # landed mid-trick: no harm, it straightens out
			air_trick_cut.emit()
		else:
			_trick_t += delta
			_trick_k = clampf(_trick_t / air_trick_time, 0.0, 1.0)
			if _trick_k >= 1.0 or not flying:
				air_trick_chain += 1
				var gain := air_trick_boost + air_trick_chain_bonus * (air_trick_chain - 1)
				_set_boost(minf(boost + gain, 100.0))
				air_trick_done.emit(("DOUBLE " if _trick_turns > 1.5 else "") + str(TRICKS[air_trick]), air_trick_chain, gain)
				if _fx:
					_fx.trick_flash(air_trick_chain)
				air_trick = ""
				_trick_k = 0.0
	if air_trick == "" and _trick_k > 0.0:
		_trick_k = move_toward(_trick_k, 0.0 if _trick_k < 0.5 else 1.0, delta * 6.0)   # (straightening out)
		if _trick_k >= 1.0:
			_trick_k = 0.0
	if not flying and air_trick == "" and air_trick_chain > 0:
		if trick_by_rig:
			air_trick_chain = 0
		else:
			_trick_landing()
	# The glow: on while a trick plays (and through a chain), fades after.
	if not trick_by_rig:
		var want_glow := 1.0 if air_trick != "" or (flying and air_trick_chain > 0) else 0.0
		air_trick_glow = move_toward(air_trick_glow, want_glow, delta * (8.0 if want_glow > 0.0 else 2.0))
	if _trick_k <= 0.0:
		return
	# The pose (put back next frame), about the car's middle: a whole turn
	# (or two), fast in the middle, with a little pop up and a squash.
	_trick_pre = _body.transform
	var k := _trick_k
	var e := k * k * k * (k * (k * 6.0 - 15.0) + 10.0)   # smootherstep
	var a := TAU * _trick_turns * e
	var out := sin(k * PI)
	var r := Basis.IDENTITY
	match _trick_kind_last:
		"roll_l":
			r = Basis(Vector3.BACK, a)
		"roll_r":
			r = Basis(Vector3.BACK, -a)
		"front":
			r = Basis(Vector3.RIGHT, -a)
		"back":
			r = Basis(Vector3.RIGHT, a)
		_:
			r = Basis(Vector3.UP, a) * Basis(Vector3.BACK, a)
	r = r * Basis.from_scale(Vector3(1.0 + 0.08 * out, 1.0 - 0.08 * out, 1.0 + 0.08 * out))
	var c := Vector3(0, clampf(float(_model_top) * 0.5, 0.25, 0.7), 0)
	var lift := Vector3.UP * 0.45 * out
	_body.transform = Transform3D(r, c - r * c + lift) * _trick_pre
	_trick_pose_on = true


## (Nov 20, Wheel-Ball) Stops the trick playing now, no penalty: it
## straightens out and doesn't count (the finished ones in this jump do).
func cancel_air_trick() -> void:
	if air_trick == "":
		return
	air_trick = ""
	_trick_tap_left = 0.0


func _start_air_trick() -> void:
	var steer := _strength("steer_left") - _strength("steer_right")
	if mirror_steer and not bot:
		steer = -steer   # (Dec 7: Mirror Mode, a roll the way it looks)
	var pitch := _strength("pitch_down") - _strength("pitch_up")
	var kind := "cork"
	if absf(steer) > 0.4 and absf(steer) >= absf(pitch):
		kind = "roll_l" if steer > 0.0 else "roll_r"
	elif absf(pitch) > 0.4:
		kind = "front" if pitch > 0.0 else "back"
	if bot:
		kind = ["roll_l", "roll_r", "front", "back", "cork"].pick_random()
	air_trick = kind
	_trick_kind_last = kind
	_trick_turns = 2.0 if air_trick_chain >= 2 else 1.0
	_trick_t = 0.0
	_trick_k = 0.0


## Down after tricks: a speed burst, bigger for more of them.
func _trick_landing() -> void:
	var n := air_trick_chain
	air_trick_chain = 0
	_pad_boost_left = maxf(_pad_boost_left, pad_boost_time * clampf(0.45 + 0.12 * n, 0.45, 1.4))
	speed = maxf(speed, max_speed * minf(0.85 + 0.03 * n, 1.0))
	pad_boosted.emit()
	air_trick_landed.emit(n)
	if _fx:
		_fx.trick_landing_flash(n)


## Puts the car back at its spawn point (the last test station you warped to).
func respawn() -> void:
	springing = false
	air_trick = ""          # (Nov 17: no trick burst for being put back)
	air_trick_chain = 0
	_trick_k = 0.0
	if net_puppet:
		return
	var now := Time.get_ticks_msec()
	if OS.has_environment("RESPAWN_TRACE") and now - _last_respawn_ms < 300:
		print("RAPID RESPAWN of %s at %s:" % [name, global_position.round()])
		print_stack()
	var who := OS.get_environment("RESPAWN_WHO")
	if who != "" and (who == name or who == "*"):
		print("RESPAWN of %s at %s:" % [name, global_position.round()])
		print_stack()
	_last_respawn_ms = now
	respawning.emit()
	if is_grinding:
		_end_grind(Vector3.ZERO)
	global_transform = _spawn_transform
	is_hovering = false
	cannon_left = 0.0
	_launch_left = 0.0
	floor_snap_length = _snap_length
	wall_ride_left = 0.0
	_slam_left = 0.0
	speed = respawn_speed
	velocity = -_spawn_transform.basis.z * respawn_speed
	_pad_boost_left = 0.0
	_yaw_rate = 0.0
	_spin_left = 0.0
	_slip_left = 0.0
	_surge_left = 0.0
	if frozen_left > 0.0:
		frozen_left = 0.001   # (thaws on the next tick)
	if sus_left > 0.0:
		sus_left = 0.001   # ends on the next tick
	external_velocity = Vector3.ZERO
	if beam_left > 0.0:
		beam_left = 0.0
		beam_ended.emit(true)
	_gum_left = 0.0
	if not gum_drops.is_empty() and (item == "gum" or item == "gum1"):
		set_item("")   # (a reset loses the trailing gum drops, item and all)
	GumDrop.clear_trail(self)
	is_drifting = false
	is_boosting = false
	on_magnetic = false
	_jumps_left = max_jumps
	up_direction = Vector3.UP
	held_left = 0.0
	mud_until = 0
	squish(0.0)
	visible = true
	reset_physics_interpolation()
	respawned.emit()


## Seconds since the car was last put back at its respawn point.
func since_respawn() -> float:
	return (Time.get_ticks_msec() - _last_respawn_ms) / 1000.0


## Moves the car somewhere new and makes that its respawn point.
func warp_to(target: Transform3D) -> void:
	_spawn_transform = target
	respawn()


## Changes where the car respawns, without moving it (used by checkpoints).
func set_respawn_point(target: Transform3D) -> void:
	_spawn_transform = target


## Where the car will respawn.
func respawn_point() -> Transform3D:
	return _spawn_transform


## Stops the car dead (used at the start of a race).
func freeze() -> void:
	speed = 0.0
	velocity = Vector3.ZERO
	_pad_boost_left = 0.0


## Seconds spent in the air so far (0 on the ground).
func air_time() -> float:
	return _air_time


## How fast the car is sliding sideways (for skid sounds).
func slide_speed() -> float:
	return absf(velocity.dot(global_basis.x))


## True while boosting from the meter or from a pad/ring.
func is_turbo() -> bool:
	return is_boosting or _pad_boost_left > 0.0 or _surge_left > 0.0 or _drift_kick_left > 0.0 or sus_left > 0.0


## Called by boost pads: full boost speed for a moment, no meter needed.
func apply_boost_pad() -> void:
	if net_puppet:
		return
	if _pad_boost_left < pad_boost_time - 0.3:
		pad_boosted.emit()
		_set_boost(boost + pad_boost_meter)
		_t_pad = _clock
		_check_hyper()
	_pad_boost_left = pad_boost_time
	speed = maxf(speed, max_speed)


## Called by boost rings: a push in the ring's direction plus some meter.
func apply_boost_ring(direction: Vector3) -> void:
	if net_puppet:
		return
	ring_boosted.emit()
	_pad_boost_left = pad_boost_time
	speed = maxf(speed, boost_speed)
	velocity += direction.normalized() * ring_push
	_set_boost(boost + ring_boost_meter)


# ------------------------------------------------------------ input
# All player input goes through these, so turning controls off is one switch.
## Split screen: this car's player's actions ("p2_" reads "p2_accelerate"...;
## "" = the shared actions, a solo game). Set by the RaceManager.
var input_prefix := ""
## Split screen: which player drives this car (0 = player 1; -1 = a bot).
var player_index := 0

## A mode can let another button do an action too ({"boost": "use_item"}:
## Basher Park's B boosts, as in the Soc-Car controls).
var action_alias := {}
## A mode can move an action to another button outright (Soc-Car: boost on
## B, powerslide on X: {"boost": "use_item", "drift": "boost"}). Bots and
## the AI are unaffected (they press actions, not buttons).
var action_map := {}
## A mode can tip the visual body nose-up (Basher Park's manuals), radians.
var body_pitch_extra := 0.0
## A mode can roll the visual body over (Basher Park's wall ride, Oct 23:
## only one side's wheels on the wall, the car tilted out from it), radians.
## It turns about the line of the wheels on the side it rolls toward, so
## those wheels stay where they were.
var body_roll_extra := 0.0
var _roll_pivot_on := false

func _pressed(action: String) -> bool:
	if blocked_actions.has(action):
		return false
	if bot:
		return controls_enabled and float(_bot_now.get(action, 0.0)) > 0.5
	if action_map.has(action):
		action = str(action_map[action])
	if action_alias.has(action) and controls_enabled and Input.is_action_pressed(input_prefix + str(action_alias[action])):
		return true
	return controls_enabled and Input.is_action_pressed(input_prefix + action)


func _just_pressed(action: String) -> bool:
	if blocked_actions.has(action):
		return false
	if bot:
		return _pressed(action) and float(_bot_last.get(action, 0.0)) <= 0.5
	if action_map.has(action):
		action = str(action_map[action])
	return controls_enabled and Input.is_action_just_pressed(input_prefix + action)


## (Dec 1, Rauel Q19-Q29) Racing: RB uses the item too, exactly like B
## (RaceManager turns it on for racing's human cars, not in Time Trial).
var item_alt := false

func _item_pressed() -> bool:
	return _just_pressed("use_item") or (item_alt and not bot and not blocked_actions.has("use_item") and _just_pressed("use_item_alt"))


func _strength(action: String) -> float:
	if blocked_actions.has(action):
		return 0.0
	if bot:
		return clampf(float(_bot_now.get(action, 0.0)), 0.0, 1.0) if controls_enabled else 0.0
	if action_map.has(action):
		action = str(action_map[action])
	return Input.get_action_strength(input_prefix + action) if controls_enabled else 0.0


## (Nov 5, T-Henny's RIZZ-QUIZ in Battlesville) Left steers right and right
## steers left while this is on. Off everywhere else.
var steer_reversed := false
## (Dec 7, Rauel Q21-Q38) Mirror Mode: the picture is drawn mirrored, so a
## player's left and right swap to match what they see (MirrorView). Players'
## cars only; the AI drives the real track.
var mirror_steer := false


func _axis(negative: String, positive: String) -> float:
	if (steer_reversed != (mirror_steer and not bot)) and (negative == "steer_right" or negative == "steer_left"):
		var sw := negative
		negative = positive
		positive = sw
	if blocked_actions.has(negative) or blocked_actions.has(positive):
		return _strength(positive) - _strength(negative)
	if bot:
		return _strength(positive) - _strength(negative)
	return Input.get_axis(input_prefix + negative, input_prefix + positive) if controls_enabled else 0.0


# ------------------------------------------------------------ surfaces

func _update_surface(on_floor: bool, delta: float) -> void:
	# Basher Park (Oct 11, Rauel: the car slips drifting from grass onto the
	# road): the surface's grip eases over ~0.25 s and mild surfaces never
	# drop below 80%. Racing still switches at once (stunt is null there).
	if stunt != null:
		var want := maxf(float(_feel()[0]), 0.8)
		_stunt_grip = lerpf(_stunt_grip, want, 1.0 - exp(-10.0 * delta))
	# Shoot a ray "down" from the car (down = opposite of the car's own up)
	# to find out what we're driving on.
	var up := global_basis.y
	var origin := global_position + up * 0.5
	var probe := ground_probe_length if on_floor else ground_probe_length + 1.0
	var query := PhysicsRayQueryParameters3D.create(origin, origin - up * probe)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)

	on_magnetic = false
	_guide = Vector3.ZERO
	var target_up := Vector3.UP
	var rate := air_level_speed
	if not hit.is_empty():
		var normal: Vector3 = hit["normal"]
		var collider := hit["collider"] as Node
		# Which surface: looked up again when we touch something new, or every
		# few ticks (it means finding our spot along the road, which is slow).
		_surf_tick += 1
		if collider != _surf_collider or _surf_tick >= 4:
			surface = _surface_of(collider)
			_surf_collider = collider
			_surf_tick = 0
		var magnetic := collider != null and collider.is_in_group("magnetic")
		_on_ride_wall = false
		if not magnetic and wall_ride_left > 0.0 and absf(speed) >= wall_ride_min_speed and normal.y < 0.8:
			magnetic = true   # wall ride: this wall holds us for now
			_on_ride_wall = true
		if magnetic and _magnet_release_left <= 0.0:
			on_magnetic = true
			target_up = normal
			rate = surface_align_speed
			if collider.has_method("guide_at"):
				_guide = collider.call("guide_at", hit["position"])
			elif collider.has_meta("guided"):
				# Guided surfaces (like loops) steer the car along each piece's
				# own forward direction, so you can't fall off the side.
				var body := collider as CollisionObject3D
				var piece := body.shape_owner_get_owner(body.shape_find_owner(hit["shape"])) as Node3D
				if piece:
					_guide = -piece.global_basis.z
		elif on_floor and normal.angle_to(Vector3.UP) < deg_to_rad(max_normal_slope_deg):
			target_up = normal
			rate = surface_align_speed
	if _slam_left > 0.0 and _slam_normal != Vector3.ZERO:
		if on_floor and global_basis.y.dot(_slam_normal) > 0.9:
			_slam_left = 0.0   # wheels on the wall: the wall ride takes over
		else:
			# Slamming into a wall: turn the wheels toward it and get pulled in.
			on_magnetic = true
			target_up = _slam_normal
			rate = 18.0
	if not on_floor and not on_magnetic and _air_flip(delta):
		return   # flipping: the stick is in charge, don't auto-level
	if not on_floor and _trick_pitch != 0.0:
		rate = maxf(rate, 8.0)   # let go mid-flip: come upright quickly
	_align_up(target_up, 1.0 - exp(-rate * delta))


## Flip the car nose over tail in the air. Returns true while the player is
## flipping. Close to the ground while upside down, auto-level takes over so
## you can't land on your roof.
## Fire the car along `v` (a Launcher's arc) for `seconds`, then let it land
## at `land_speed`.
func fire_cannon(v: Vector3, seconds: float, land_speed: float, titan := false) -> void:
	cannon_titan = titan
	if is_grinding:
		_end_grind(Vector3.ZERO)
	velocity = v
	speed = land_speed
	cannon_left = seconds
	is_hovering = false
	is_drifting = false
	_launch_left = 0.35
	floor_snap_length = 0.0
	_jumps_left = 0
	# Point the nose along the flight.
	var flat := Vector3(v.x, 0.0, v.z)
	if flat.length() > 1.0:
		look_at(global_position + flat, Vector3.UP)


## Over a crest: if the ground ahead falls away faster than the car would on
## its own, stop pressing it into the road and let it fly.
## The upward speed a crest launches you with is capped to give at most
## CREST_BUMP_AIR metres of air, or CREST_AIR_PER_M times the height of
## what you're going over (measured CREST_LOOK_BACK metres back), if more.
## Not in Basher Park, where every little kicker is meant for air.
const CREST_BUMP_AIR := 0.7
const CREST_AIR_PER_M := 1.5
const CREST_LOOK_BACK := 6.0
func _check_crest(on_floor: bool, delta: float) -> void:
	if _launch_left > 0.0:
		_launch_left -= delta
		if _launch_left <= 0.0:
			floor_snap_length = _snap_length
	if not on_floor or on_magnetic or is_grinding or _launch_left > 0.0:
		return
	var up := global_basis.y
	if up.y < 0.7:
		return   # on a steep wall or a loop: that's the magnets' job
	var along := velocity + up * 1.0   # undo the little press into the road
	# Measure along the ground itself: on a steep slope the car's velocity can
	# lag the slope for a moment, and that isn't a crest.
	var n := get_floor_normal()
	if n.length() > 0.5:
		along -= n * along.dot(n)
	var spd := along.length()
	if spd < crest_min_speed:
		return
	var t := crest_lookahead
	var space := get_world_3d().direct_space_state
	var here := _ground_y(space, global_position)
	var ahead_pos := global_position + Vector3(along.x, 0.0, along.z) * t
	var ahead := _ground_y(space, ahead_pos)
	if is_nan(here) or is_nan(ahead):
		return
	# Height (relative to now) a free car would be at after t, and where the
	# ground will be.
	var free_h := along.y * t - 0.5 * gravity * t * t
	if sus_left > 0.0:
		return   # Track-Sus sticks to the road (at its speed every crest was a launch)
	if ahead - here < free_h - crest_margin:
		_launch_left = 0.12
		floor_snap_length = 0.0
		var vy := along.y * bump_pop if along.y > 0.0 else along.y
		if stunt == null and vy > sqrt(2.0 * gravity * CREST_BUMP_AIR):
			# (Oct 11, Rauel: ordinary bumps flung cars high.) Only as much
			# air as the thing you're going over is tall: the climb behind
			# you plus any drop ahead (a kicker's lip). A roller or a seam
			# gives a hop; a real ramp keeps its launch.
			var bp := global_position - Vector3(along.x, 0.0, along.z).normalized() * CREST_LOOK_BACK
			var bq := PhysicsRayQueryParameters3D.create(bp + Vector3.UP * 2.0, bp + Vector3.DOWN * 8.0)
			bq.exclude = [get_rid()]
			var bh := space.intersect_ray(bq)
			var climb := here - (bh.position as Vector3).y if not bh.is_empty() else 0.0
			var tall := maxf(here - ahead, 0.0) + maxf(climb, 0.0)
			var cap := sqrt(2.0 * gravity * maxf(CREST_BUMP_AIR, tall * CREST_AIR_PER_M))
			vy = minf(vy, cap)
		velocity = Vector3(along.x, vy, along.z)


func _ground_y(space: PhysicsDirectSpaceState3D, p: Vector3) -> float:
	var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 2.0, p + Vector3.DOWN * 4.0)
	q.exclude = [get_rid()]
	var hit := space.intersect_ray(q)
	return NAN if hit.is_empty() else (hit.position as Vector3).y


func _update_slam(on_floor: bool, steer: float, delta: float) -> void:
	_slam_left = maxf(_slam_left - delta, 0.0)
	if wall_ride_left > 0.0:
		wall_ride_left = maxf(wall_ride_left - delta, 0.0)
		# Back on level ground, or too slow: the wall ride is over.
		if (on_floor and global_basis.y.y > 0.85) or absf(speed) < wall_ride_min_speed * 0.8:
			wall_ride_left = 0.0
	if on_floor or is_grinding or _spin_left > 0.0 or battle != null or stunt != null or not _just_pressed("drift"):
		return   # (Battlesville: no air tricks; Basher Park: no slam at all)
	if _air_time < 0.12:
		return   # just left the ground: that drift press is for the landing
	is_hovering = false
	_trick_pitch = 0.0
	# Steering toward a wall that's close by? Slam onto it.
	if wall_slam and absf(steer) > 0.3:
		var side := -global_basis.x * signf(steer)   # steer > 0 is left
		side.y = 0.0
		if side.length() > 0.1:
			side = side.normalized()
			var from := global_position + Vector3.UP * 0.4
			var q := PhysicsRayQueryParameters3D.create(from, from + side * slam_reach)
			q.exclude = [get_rid()]
			var hit := get_world_3d().direct_space_state.intersect_ray(q)
			if not hit.is_empty():
				var n: Vector3 = hit["normal"]
				if absf(n.y) < 0.6:   # steep enough to be a wall
					_slam_normal = n
					_slam_left = 0.6
					_yaw_rate = 0.0   # don't carry the turn onto the wall (it'd point you up it)
					wall_ride_left = wall_ride_time
					_magnet_release_left = 0.0
					var along := velocity - n * velocity.dot(n)
					along.y = maxf(along.y, 0.0)
					velocity = along - n * slam_speed
					speed = maxf(absf(speed), wall_ride_min_speed + 4.0)
					slammed.emit(true)
					return
	# Otherwise: straight down.
	velocity.y = minf(velocity.y, -slam_speed)
	slammed.emit(false)


func _air_flip(delta: float) -> bool:
	if air_trick != "" or air_locked:
		return false   # (Nov 17-18: mid Y trick / locked course: no stick flips)
	if stunt != null and stunt.has_method("air_pitch_step"):
		return bool(stunt.call("air_pitch_step", delta))
	var pitch := _strength("pitch_down") - _strength("pitch_up")
	if battle != null:
		# Battlesville: the stick is the gas and brake; in the air it only
		# tips the nose a little (no flips in this mode).
		if absf(_trick_pitch) > 0.45 and signf(-pitch) == signf(_trick_pitch):
			pitch = 0.0
		pitch *= 0.4
	if absf(pitch) < 0.15:
		return false
	var origin := global_position + Vector3.UP * 0.5
	var q := PhysicsRayQueryParameters3D.create(origin, origin + Vector3.DOWN * air_flip_guard)
	q.exclude = [get_rid()]
	var near_ground := not get_world_3d().direct_space_state.intersect_ray(q).is_empty()
	if near_ground and global_basis.y.dot(Vector3.UP) < 0.6:
		_align_up(Vector3.UP, 1.0 - exp(-10.0 * delta))
		return true
	var step := -pitch * air_pitch_speed * delta   # + = nose up
	rotate(global_basis.x, step)
	_trick_pitch += step
	# Like a plane: for the first part of the pitch the flight path follows
	# the nose (push down to dive at the landing, pull up to stretch a jump a
	# little); past that it's a flip and the path is left alone. Pulling up
	# can't add climb, only take away fall.
	if absf(_trick_pitch) < air_glide_range:
		var right := global_basis.x
		var turned := velocity.rotated(right, step * air_glide_follow)
		if step < 0.0 or turned.y <= maxf(velocity.y, 0.0):
			velocity = turned
	return true


func _setup_effects() -> void:
	var rl := Vector3(-0.55, 0.05, 0.7)
	var rr := Vector3(0.55, 0.05, 0.7)
	var exhaust := Vector3(0, 0.35, 1.0)
	if _model_wheels.has("Wheel_RL") and _model_wheels.has("Wheel_RR"):
		rl = to_local((_model_wheels["Wheel_RL"][0] as Node3D).global_position)
		rr = to_local((_model_wheels["Wheel_RR"][0] as Node3D).global_position)
		rl.y = 0.05
		rr.y = 0.05
	if model:
		exhaust = Vector3(0, model_length * 0.12 + _shell_lift, model_length * 0.49)
	_fx = CarEffects.new()
	_fx.name = "Effects"
	add_child(_fx)
	_fx.setup(self, rl, rr, exhaust, _body)
	_fx.use_exhausts(BoostExhausts.car_id_for(model))


func _surface_of(collider: Node) -> String:
	if collider == null:
		return "asphalt"
	if collider.is_in_group("magnetic"):
		return "magnetic"
	if collider.has_meta("surface"):
		return String(collider.get_meta("surface"))
	var road := collider.get_parent() as RoadPath
	if road and not road.point_styles.is_empty():
		return road.surface_at(global_position)
	if road:
		match road.surface:
			RoadPath.Surface.WOOD_PLANK:
				return "wood"
			RoadPath.Surface.MAGNETIC:
				return "magnetic"
			RoadPath.Surface.DIRT:
				return "sand"   # loose dirt: the sand/gravel sounds
	return "asphalt"


func _align_up(target_up: Vector3, weight: float) -> void:
	# Tilt the whole car so its up points toward target_up, keeping the
	# direction it's facing as unchanged as possible.
	var current := global_basis.y
	if current.dot(target_up) < -0.95:
		# Exactly upside down: nudge sideways so the tilt has a direction.
		target_up = (target_up + global_basis.x * 0.3).normalized()
	var new_up := current.slerp(target_up, weight).normalized()
	if new_up.is_zero_approx() or current.is_equal_approx(new_up):
		return
	global_basis = (Basis(Quaternion(current, new_up)) * global_basis).orthonormalized()


# ------------------------------------------------------------ driving

## (Nov 17, Rauel) The powerslide's stage, for the sparks: 0 too short for
## a kick yet, 1 deep red (a kick), 2 yellow (super), 3 blue (ultra, the
## most). -1 when another system runs the powerslide (Basher Park).
func drift_stage() -> int:
	if stunt != null and stunt.has_method("update_powerslide"):
		return -1
	if not is_drifting or _drift_time < drift_kick_min_time:
		return 0
	return 1 if _drift_time < 1.2 else (2 if _drift_time < 2.0 else 3)


func _update_drift(steer: float, on_floor: bool, delta: float) -> void:
	if stunt != null and stunt.has_method("update_powerslide"):
		stunt.call("update_powerslide", steer, on_floor, delta)
		return
	var wants_drift := _pressed("drift" if battle == null else "battle_drift")   # (Battlesville: RB is the gun; LB drifts)
	_drift_kick_left = maxf(_drift_kick_left - delta, 0.0)
	if not is_drifting:
		# Start a drift: drift button held, turning, on the ground, moving fast enough.
		if wants_drift and on_floor and absf(steer) > 0.3 and speed > 10.0:
			is_drifting = true
			_drift_direction = signf(steer)
			_drift_time = 0.0
	elif not wants_drift or speed < 6.0:
		is_drifting = false
		# Coming out of a good powerslide: a little kick of speed (more for a
		# longer slide). The extra bleeds off on its own.
		if wants_drift == false and on_floor and speed >= 6.0 and _drift_time >= drift_kick_min_time:
			var tier := 1.0 if _drift_time < 1.2 else (1.5 if _drift_time < 2.0 else 2.0)
			speed = minf(maxf(speed, max_speed * 0.8) + drift_kick * tier, boost_speed)
			_drift_kick_left = 0.25 * tier
			drift_kicked.emit(tier)
			_t_kick = _clock
			_check_hyper()

	if is_drifting and on_floor:
		_drift_time += delta
		_set_boost(boost + drift_charge_rate * delta)


func _update_speed(throttle: float, on_floor: bool, delta: float) -> void:
	if frozen_left > 0.0:
		# In an ice cube: sliding on, slowly losing speed.
		is_boosting = false
		_pad_boost_left = 0.0
		speed = move_toward(speed, 0.0, 4.0 * delta)
		return
	if _spin_left > 0.0:
		is_boosting = false
		_pad_boost_left = 0.0
		speed = move_toward(speed, 0.0, 22.0 * delta)
		return
	if sus_left > 0.0 and throttle > 0.1:
		# Track-Sus: massive top speed while you're on the gas, no meter used
		# (off the gas or braking it drives normally, so you can stop).
		is_boosting = false
		speed = move_toward(speed, sus_speed, boost_acceleration * 1.5 * delta)
		return
	if _surge_left > 0.0 and throttle >= 0.0:
		# Battery Surge: faster than boost, no meter used (brake to cancel).
		is_boosting = false
		speed = move_toward(speed, surge_speed, boost_acceleration * 1.3 * delta)
		return
	if _gum_left > 0.0:
		# Stuck in gum: a crawl, no boost.
		is_boosting = false
		_pad_boost_left = 0.0
		speed = move_toward(speed, max_speed * gum_crawl * maxf(throttle, 0.0), acceleration * 2.0 * delta)
		return
	is_boosting = _pressed("boost") and boost > 0.0
	if rig_air_boost and not on_floor and not on_magnetic:
		return   # Soc-Car supplies nose-directed thrust, once per physics tick.
	if is_boosting and not _was_boosting:
		_t_boost = _clock
		_check_hyper()
	_was_boosting = is_boosting
	var hyper := hyper_bonus if is_hyper else 0.0
	if is_boosting:
		speed = move_toward(speed, boost_speed + hyper, boost_acceleration * delta)
		_set_boost(boost - boost_drain_rate * delta)
		return
	if _pad_boost_left > 0.0:
		# A boost pad is pushing us: free boost speed, no meter used.
		speed = move_toward(speed, boost_speed + hyper, boost_acceleration * delta)
		return

	if not on_floor:
		return  # Wheels can't push against air. Keep your momentum.

	var top := max_speed * float(_feel()[1]) * (1.0 + COMB_SPEED * combs) + draft_bonus * drafting + (hyper_bonus if is_hyper else 0.0)
	if tractor_until > Time.get_ticks_msec():
		top = minf(top, tractor_speed)
	if drafting > 0.3 and throttle > 0.5:
		_set_boost(minf(boost + draft_boost_rate * drafting * delta, 100.0))
	if speed > top:
		# Coming down from a boost (or onto soft ground): bleed off the extra
		# speed smoothly (faster in deep sand and mud).
		speed = move_toward(speed, top, coast_drag * (2.0 if top >= max_speed else 4.0) * delta)
	elif throttle > 0.0:
		speed = move_toward(speed, top * throttle, acceleration * delta)
	elif throttle < 0.0:
		if speed > 0.5:
			speed = move_toward(speed, 0.0, brake_force * delta)
		else:
			speed = move_toward(speed, -reverse_speed * -throttle, acceleration * 0.6 * delta)
	else:
		speed = move_toward(speed, 0.0, coast_drag * delta)


func _update_draft(on_floor: bool, delta: float) -> void:
	var want := 0.0
	if on_floor and speed > max_speed * 0.6:
		var fwd := -global_basis.z
		for c in get_tree().get_nodes_in_group("cars"):
			if c == self or not (c is Node3D):
				continue
			var to: Vector3 = (c as Node3D).global_position - global_position
			var dist := to.length()
			if dist < 2.0 or dist > draft_reach or absf(to.y) > 2.5:
				continue
			var ahead := to.dot(fwd) / dist
			if ahead < 0.94:
				continue
			# Their nose has to point the same way too.
			if (-(c as Node3D).global_basis.z).dot(fwd) < 0.85:
				continue
			want = maxf(want, clampf((ahead - 0.94) / 0.04, 0.0, 1.0) * (1.0 - dist / draft_reach * 0.5))
	var was := drafting
	drafting = move_toward(drafting, want, (1.5 if want > drafting else 3.0) * delta)
	if was < 0.5 and drafting >= 0.5 and OS.has_environment("TRACE_DRAFT"):
		print("DRAFT %s at %s spd %.1f" % [name, global_position.snapped(Vector3.ONE * 0.1), speed])


## (Nov 18) See air_locked. Titan jumps = Launcher flights only.
func _update_air_lock(steer: float, _on_floor: bool, delta: float) -> void:
	# Races only (air_tricks is on in races), titan launchers only, bots too.
	var lock := cannon_left > 0.0 and cannon_titan and air_tricks and not net_puppet
	if lock and not air_locked:
		_yaw_rate = 0.0
		is_hovering = false
	air_locked = lock
	if lock:
		_air_illusion = lerpf(_air_illusion, steer, 1.0 - exp(-6.0 * delta))
	else:
		_air_illusion = move_toward(_air_illusion, 0.0, delta * 4.0)


func _update_steering(steer: float, on_floor: bool, delta: float) -> void:
	if air_locked:
		# Locked course: face the way we're flying (gently), no turning.
		_yaw_rate = 0.0
		_air_yaw_step = 0.0
		var flat := Vector3(velocity.x, 0.0, velocity.z)
		var fwd := -global_basis.z
		fwd.y = 0.0
		if flat.length() > 2.0 and fwd.length() > 0.2:
			var ang := fwd.normalized().signed_angle_to(flat.normalized(), Vector3.UP)
			rotate(Vector3.UP, ang * (1.0 - exp(-3.0 * delta)))
		return
	if stunt != null and stunt.has_method("steering_step"):
		stunt.call("steering_step", steer, on_floor, delta)
		return
	# We turn around the car's OWN up axis, so steering works the same on a
	# wall or ceiling as it does on the floor.
	var up := global_basis.y
	_air_yaw_step = 0.0
	if on_floor and _guide != Vector3.ZERO:
		# On a guided surface: turn smoothly to follow its lane.
		var fwd := -global_basis.z
		var lane := _guide - up * _guide.dot(up)
		if lane.dot(fwd) < 0.0:
			lane = -lane
		var angle := fwd.signed_angle_to(lane.normalized(), up)
		rotate(up, angle * (1.0 - exp(-12.0 * delta)))
		_yaw_rate = 0.0
		return
	if on_floor:
		# Steering gets stronger as you speed up, so you can't spin in place.
		var speed_factor := clampf(absf(speed) / 8.0, 0.0, 1.0)
		_yaw_rate = _turn_rate(steer, steer_speed) * speed_factor * (signf(speed) if not is_drifting else 1.0)
	else:
		# In the air the turn keeps its momentum: the spin you had on takeoff
		# carries on and only changes gradually as you move the stick.
		var target := _turn_rate(steer, air_steer_speed)
		_yaw_rate = lerpf(_yaw_rate, target, 1.0 - exp(-air_turn_response * delta))
		_air_yaw_step = _yaw_rate * delta
		if air_yaw_axis != Vector3.ZERO:
			up = air_yaw_axis
	rotate(up, _yaw_rate * delta)


## Turning rate for a steering input. While drifting, the car always leans
## into the drift direction and your steering tightens or widens the arc.
func _turn_rate(steer: float, strength: float) -> float:
	if is_drifting:
		return (_drift_direction * 0.55 + steer * 0.45) * strength * drift_steer_multiplier
	return steer * strength


func _update_velocity(on_floor: bool, delta: float) -> void:
	var up := global_basis.y
	var forward := -global_basis.z
	# Split our motion into "along the surface" and "away from the surface".
	var away_speed := velocity.dot(up)
	var along := velocity - up * away_speed

	if cannon_left > 0.0:
		cannon_left -= delta
		if on_floor and _air_time == 0.0 and cannon_left < 0.0:
			cannon_left = 0.0
		elif not (on_floor and _since_land > 0.0 and _launch_left <= 0.0):
			if air_locked:
				# A titan jump: the arc is set and the car flies straight to the
				# landing. The stick only moves the look. Boost plays the flight
				# a bit faster: same path, same landing spot, there sooner.
				var k := TITAN_BOOST_RATE if is_boosting else 1.0
				if k > 1.0:
					cannon_left -= (k - 1.0) * delta
					global_position += velocity * (k - 1.0) * delta
				velocity += Vector3.DOWN * gravity * k * delta
				return
			# Flying off a launcher: the arc is set; steering nudges you sideways.
			var side := Vector3(-forward.z, 0.0, forward.x).normalized()   # car's right, flat
			var steer_in := _axis("steer_right", "steer_left")
			velocity -= side * steer_in * 7.0 * delta
			velocity += Vector3.DOWN * gravity * delta
			return
		else:
			cannon_left = 0.0   # touched down
			# Land flat: no bounce back up off the landing (Flurry Ridge's
			# summit), and stick to the road straight away.
			away_speed = 0.0
			velocity = along
			_launch_left = 0.0
			floor_snap_length = _snap_length
	if on_floor:
		is_hovering = false
		var current_grip := (drift_grip if is_drifting else grip) * (_stunt_grip if stunt != null else float(_feel()[0]))
		if sus_left > 0.0:
			current_grip = maxf(current_grip, grip * 3.0)   # Track-Sus: on rails
		if _slip_left > 0.0:
			current_grip *= 0.12   # in a puddle: barely any grip
		if frozen_left > 0.0:
			current_grip *= 0.04   # an ice cube slides
		# Just landed: let grip build up instead of snapping to the nose.
		current_grip *= lerpf(landing_grip, 1.0, clampf(_since_land / maxf(landing_soften_time, 0.001), 0.0, 1.0))
		# Blend the actual motion toward where the car is pointing.
		along = along.lerp(forward * speed, 1.0 - exp(-current_grip * delta))
		# Press gently into the surface so we stay attached over bumps.
		velocity = along - up * 1.0
		if _on_ride_wall:
			# Riding an ordinary wall: you slowly slide down it.
			velocity += (Vector3.DOWN - up * Vector3.DOWN.dot(up)) * 1.0
		return

	if _trick_pitch != 0.0:
		# Mid-flip: the car's own axes are spinning, so work in world terms.
		# Steering still curves the path sideways and boost pushes you along,
		# but flipping can't be used to fly upward.
		up = Vector3.UP
		away_speed = velocity.y
		along = Vector3(velocity.x, 0.0, velocity.z)
		forward = Vector3(forward.x, 0.0, forward.z)
		forward = forward.normalized() if forward.length() > 0.2 else along.normalized()
	# Keep the pull of the turn: the path curves along with the car.
	if _air_yaw_step != 0.0 and along.length() > 0.5:
		along = along.rotated(up, _air_yaw_step * air_carve)
		velocity = along + up * away_speed
	if is_boosting and not rig_air_boost and not air_locked:
		along = along.lerp(forward * speed, 1.0 - exp(-3.0 * delta))
		velocity = along + up * away_speed
	if is_hovering:
		if _pressed("jump") and boost > 0.0 and not on_magnetic:
			# Hovering: gravity is cancelled and the car rises gently.
			velocity.y = move_toward(velocity.y, hover_climb, (gravity + 15.0) * delta)
			_set_boost(boost - hover_drain * delta)
			return
		is_hovering = false
	if on_magnetic:
		velocity -= up * magnet_strength * delta  # Pulled toward the magnetic surface.
		if _on_ride_wall:
			velocity += Vector3.DOWN * gravity * 0.2 * delta   # ordinary walls: slowly slide down
	else:
		# Nose held up (not flipping over) while falling: a little lift.
		var lift := 0.0
		if _trick_pitch > 0.1 and _trick_pitch < air_glide_range and velocity.y < 0.0 \
				and _strength("pitch_up") > 0.15:
			lift = air_glide_lift * clampf(_trick_pitch / 0.5, 0.0, 1.0)
		if tractor_until > Time.get_ticks_msec():
			lift = 0.65   # the beam holds you up
		velocity += Vector3.DOWN * gravity * (1.0 - lift) * delta


func _update_jump(on_floor: bool) -> void:
	if _spin_left > 0.0 or frozen_left > 0.0 or squashed:
		return
	var up := global_basis.y
	var away_speed := velocity.dot(up)
	if _spring_request > 0.0 and on_floor:
		# (Springy) A very high jump, up and forward.
		velocity += up * (_spring_request - away_speed)
		_spring_request = 0.0
		springing = true
		_spring_air = 0.0
		_jumps_left = 0
		jumped.emit()
		return
	if springing:
		_spring_air += get_physics_process_delta_time()
		if on_floor and _spring_air > 0.3:
			springing = false
	if on_floor and away_speed <= 0.5:
		_jumps_left = max_jumps
	# (Nov 25, Basher Park) A slam-bounce: straight back up like a jump off
	# the ground (the second jump is left). See StuntRig._slam_landed().
	if bounce_request and on_floor:
		bounce_request = false
		velocity += up * (jump_velocity - away_speed)
		_jumps_left = max_jumps - 1
		jumped.emit()
		return
	if _just_pressed("jump") and _jumps_left > 0 and not air_locked:
		# Jump away from whatever we're on: up from the floor, out from a wall,
		# down from a ceiling.
		if not on_floor and _trick_pitch != 0.0:
			# Mid-flip the car's "up" could point anywhere: jump straight up.
			velocity.y = maxf(velocity.y, jump_velocity)
		elif not on_floor and not on_magnetic:
			if boost >= hover_min_boost and cannon_left <= 0.0:
				# Second press in the air: hover on the boost meter.
				is_hovering = true
				velocity.y = maxf(velocity.y, 2.5)
			else:
				# No boost: a plain jump, but the car gets knocked about.
				velocity.y = maxf(velocity.y, jump_velocity * 0.9)
				_yaw_rate += randf_range(-rough_jump_wobble, rough_jump_wobble)
				_body.rotation.z += randf_range(-0.35, 0.35)
		else:
			var new_away := jump_velocity if on_floor else maxf(away_speed, jump_velocity)
			velocity += up * (new_away - away_speed)
		_jumps_left -= 1
		jumped.emit()
		if on_magnetic:
			_magnet_release_left = magnet_release_time
			on_magnetic = false


func _track_air(was_on_floor: bool, fall_speed: float, delta: float) -> void:
	if is_on_floor():
		if not was_on_floor and _air_time > 0.2:
			landed.emit(maxf(fall_speed, 0.0))
		if not was_on_floor:
			var flips := int(floor(absf(_trick_pitch) / deg_to_rad(300.0)))
			if flips > 0:
				var gain := flip_boost * flips
				_set_boost(boost + gain)
				trick_landed.emit(flips, gain)
		_trick_pitch = 0.0
		if not was_on_floor:
			_since_land = 0.0
		_air_time = 0.0
	else:
		_air_time += delta


## The road's collision is a triangle mesh; now and then the car catches a
## seam between two triangles of the same smooth road and the physics stops
## it dead for a frame (felt as a stutter, worst on long ribbons like the
## Wadsworth void). If we were on the road before and after, touched
## nothing but floor, and still lost most of our speed, it was a seam: keep
## the speed.
func _keep_speed_over_seams(was_on_floor: bool, before: Vector3, from: Vector3, delta: float) -> void:
	if not was_on_floor or not is_on_floor() or is_on_wall() or before.length() < 10.0 or OS.has_environment("NOSEAM"):
		return
	for i in get_slide_collision_count():
		var k := get_slide_collision(i)
		if k.get_normal().dot(up_direction) < 0.85 or not (k.get_collider() is StaticBody3D):
			return
	var n := get_floor_normal()
	var along := before - n * before.dot(n)
	# Lost most of the speed: keep it.
	if velocity.length() < before.length() * 0.7:
		velocity = along
	# Caught short this frame: finish the move along the road if it's free.
	var want := along * delta
	var moved := global_position - from
	moved -= n * moved.dot(n)
	if moved.length() < want.length() * 0.6:
		var rest := want - moved
		var lift := n * 0.06
		var xf := global_transform
		xf.origin += lift
		if not test_move(xf, rest):
			global_position += lift + rest


## Running into another car: both get pushed apart, the lighter one more
## (mass: light cars get knocked about, heavy ones hold their line).
var _shove_cool := {}


func _shove_cars(before: Vector3) -> void:
	var now := Time.get_ticks_msec()
	for i in get_slide_collision_count():
		var k := get_slide_collision(i)
		var other := k.get_collider() as RCCar
		if other == null or int(_shove_cool.get(other, 0)) > now:
			continue
		var n := k.get_normal()
		n -= global_basis.y * n.dot(global_basis.y)
		if n.length() < 0.2:
			continue
		n = n.normalized()
		var closing := (before - other.velocity).dot(-n)
		if closing < 2.0:
			continue
		_shove_cool[other] = now + 250
		car_bumped.emit(closing)
		other.mega_break()   # (Nov 29: any car contact, either way)
		rammed.emit(other, closing)
		other._shove_cool[self] = now + 250
		var total := maxf(mass + other.mass, 0.01)
		var push := minf(closing, 30.0) * 0.55
		velocity += n * push * (other.mass / total)
		if other.net_puppet:
			NetRace.send_bump(self, other, -n * push * (mass / total), closing)   # (their computer moves them)
		else:
			other.velocity -= n * push * (mass / total)


## A hard knock into anything solid that isn't a car or the floor.
var _wall_cool := 0
var _scraping := 0.0            # 0..1, how hard we're scraping a wall right now
var _was_on_wall := false
var _scrape_normal := Vector3.ZERO
var _surf_collider: Node
var _surf_tick := 0
func _check_wall_hit(before: Vector3) -> void:
	if not is_on_wall() or Time.get_ticks_msec() < _wall_cool:
		return
	var n := get_wall_normal()
	if absf(n.dot(up_direction)) > 0.6:
		return
	for i in get_slide_collision_count():
		if get_slide_collision(i).get_collider() is RCCar:
			return   # that's a bump (car_bumped)
	var closing := -before.dot(n)
	if closing > 6.0:
		_wall_cool = Time.get_ticks_msec() + 300
		wall_hit.emit(closing)


## Hyper boost: three kinds of boost (drift kick, pad, boost button) chained
## within hyper_window seconds. Holds until a wall, a car or a hit.
func _check_hyper() -> void:
	if is_hyper:
		return
	var times := [_t_kick, _t_pad, _t_boost]
	if times.max() - times.min() <= hyper_window:
		is_hyper = true
		hyper_changed.emit(true)


## (Nov 29) Mega-boost's count: unbroken boost with no brake.
func _update_mega(delta: float) -> void:
	var on_boost := (_pressed("boost") and boost > 0.0) or _pad_boost_left > 0.0
	if not on_boost or _strength("brake") > 0.05 or not controls_enabled:
		mega_break()
		return
	if _mega_run < 0.0:
		_mega_run = 0.0
		_mega_need = MEGA_TIME_AFTER_TRICK if _clock - _t_trick_land <= MEGA_TRICK_WINDOW else MEGA_TIME
	_mega_run += delta
	if not is_mega and _mega_run >= _mega_need:
		is_mega = true
		_mega_fx().start(true)
		_mega_rumble()
		mega_changed.emit(true)


## Ends a mega-boost and its count (the next run starts from zero).
func mega_break() -> void:
	_mega_run = -1.0
	if is_mega:
		is_mega = false
		if mega_fx:
			mega_fx.stop()
		mega_changed.emit(false)


func _mega_fx() -> MegaBoostFx:
	if mega_fx == null:
		mega_fx = MegaBoostFx.new()
		add_child(mega_fx)
		mega_fx.setup(self)
	return mega_fx


## A strong rumble with the boom (Settings; Rumble picks the controllers).
func _mega_rumble() -> void:
	if not bot and not net_puppet:
		Rumble.shake(self, 0.6, 1.0, 1.0)   # (Dec 1, Q13: with the 1 s screen shake)


## (Nov 29, Rauel Q32) Rumble on hits, crashes and big landings (a human's
## own car only; the Settings switch turns it off).
func _rumble(weak: float, strong: float, seconds: float) -> void:
	if bot or net_puppet:
		return
	Rumble.shake(self, weak, strong, seconds)


func end_hyper() -> void:
	if is_hyper:
		is_hyper = false
		_t_kick = -99.0
		_t_pad = -99.0
		_t_boost = -99.0
		hyper_changed.emit(false)


## Hitting a wall: instead of stopping dead, the car turns to run along it,
## loses some speed (more the straighter you hit it), and scrapes along it
## with sparks while it keeps touching.
func _scrape_walls(pre_velocity: Vector3, delta: float) -> void:
	var touching := false
	var n := Vector3.ZERO
	var point := Vector3.ZERO
	if is_on_wall() and wall_ride_left <= 0.0 and not on_magnetic and _slam_left <= 0.0:
		n = get_wall_normal()
		if absf(n.dot(up_direction)) < 0.6:
			touching = true
			for i in get_slide_collision_count():
				var k := get_slide_collision(i)
				if k.get_collider() is RCCar:
					touching = false
					break
				if absf(k.get_normal().dot(up_direction)) < 0.6:
					point = k.get_position()
	if not touching or absf(speed) < 3.0:
		_was_on_wall = false
		if _scraping > 0.0:
			# Contact flickers on and off along a wall: fade out at the last spot.
			_scraping = move_toward(_scraping, 0.0, delta * 6.0)
			scraping.emit(_scraping, _scrape_spot(_scrape_normal), _scrape_normal)
		return
	var up := up_direction
	var dir := signf(speed)
	var forward := -global_basis.z * dir
	var flat_n := (n - up * n.dot(up)).normalized()
	var into := clampf(-forward.dot(flat_n), 0.0, 1.0)     # 1 = dead-on
	if not _was_on_wall:
		# The hit: keep most of the speed on a glancing blow, half dead-on.
		var closing := clampf(-pre_velocity.dot(flat_n) / maxf(pre_velocity.length(), 0.1), 0.0, 1.0)
		speed *= lerpf(1.0, wall_keep_head_on, closing * closing)
	_was_on_wall = true
	# Turn the nose to run along the wall.
	var along := forward - flat_n * forward.dot(flat_n)
	along -= up * along.dot(up)
	if along.length() < 0.15:
		# Straight into it: slide off to whichever side we were already turning.
		along = up.cross(flat_n) * (signf(_yaw_rate) if absf(_yaw_rate) > 0.05 else (1.0 if randf() < 0.5 else -1.0))
	along = along.normalized()
	var angle := forward.signed_angle_to(along, up)
	if into > 0.05:
		rotate(up, angle * (1.0 - exp(-14.0 * delta)))
		_yaw_rate = 0.0
		velocity += flat_n * 1.5            # ease off the wall so it can't pin us
	# Scraping costs speed while we keep rubbing.
	speed = move_toward(speed, 0.0, wall_scrape_drag * delta * (0.4 + into))
	_scraping = clampf(0.3 + 0.7 * absf(speed) / maxf(max_speed, 1.0), 0.0, 1.0)
	_scrape_normal = flat_n
	scraping.emit(_scraping, _scrape_spot(flat_n), flat_n)
	velocity = velocity.lerp(along * absf(speed) + up * velocity.dot(up), 0.5)


## Where the sparks come off: the car's front corner on the wall side.
func _scrape_spot(wall_normal: Vector3) -> Vector3:
	var side := -wall_normal * model_length * 0.24
	return global_position + global_basis.y * (model_length * 0.1 + _shell_lift * 0.6) + side - global_basis.z * model_length * 0.3


func _sync_speed_after_hits() -> void:
	# If we ran into a wall head-on, the engine speed should drop to match,
	# otherwise the car would keep "pushing" at full speed against it.
	# Scraping along a wall at a shallow angle just slides; no speed loss
	# beyond what the slide itself costs.
	if not is_on_wall():
		return
	var forward := -global_basis.z * signf(speed if speed != 0.0 else 1.0)
	if get_wall_normal().dot(forward) > -0.5:
		return
	var actual := velocity.dot(-global_basis.z)
	if absf(actual) < absf(speed):
		speed = actual


# ------------------------------------------------------------ grinding

func _try_start_grind() -> void:
	# Rails only catch you while you're in the air, coming down onto them
	# (or level), roughly lined up with them, and close to their center line.
	if is_on_floor() or _grind_cooldown_left > 0.0 or velocity.y > 3.0:
		return
	var center := global_position + global_basis.y * 0.4
	for node in get_tree().get_nodes_in_group("grind_rails"):
		var rail := node as Path3D
		if rail == null or rail.curve == null or rail.curve.point_count < 2:
			continue
		# (Basher Park's ledges and lips: only while Y is held.)
		if rail.has_meta("needs_lock") and not (stunt != null and _pressed("stunt_lock")):
			continue
		# (Nov 28, Rauel Q21) Basher Park: no rail ever catches a player
		# without Y held - grinding is the player's choice. (Bots unchanged.)
		if stunt != null and not bot and not _pressed("stunt_lock"):
			continue
		var offset := rail.curve.get_closest_offset(rail.to_local(center))
		var rail_length := rail.curve.get_baked_length()
		if offset < 0.5 or offset > rail_length - 0.5:
			continue  # Can't land on the very tip of a rail.
		var point := rail.to_global(rail.curve.sample_baked(offset, true))
		var tangent := _rail_tangent(rail, offset)
		var side := Vector3.UP.cross(tangent).normalized()
		var to_car := center - point
		var sideways := to_car.dot(side)
		var above := to_car.dot(Vector3.UP)
		if absf(sideways) > grind_catch_width or above < -0.3 or above > grind_catch_height:
			continue
		var travel := velocity.normalized()
		if absf(travel.dot(tangent)) < grind_min_alignment:
			continue
		_start_grind(rail, offset, sideways)
		return


func _start_grind(rail: Path3D, offset: float, sideways: float) -> void:
	is_hovering = false
	var tangent := _rail_tangent(rail, offset)
	# Ride the rail in whichever direction we were already heading.
	var heading := velocity + -global_basis.z * 0.1
	_grind_dir = 1.0 if heading.dot(tangent) >= 0.0 else -1.0
	speed = maxf(absf(velocity.dot(tangent)), grind_min_speed)
	_grind_rail = rail
	_grind_offset = offset
	_grind_blend = 1.0
	is_grinding = true
	grind_started.emit()
	is_drifting = false
	on_magnetic = false
	_jumps_left = max_jumps
	# Landing off-center starts you already leaning (a sloppy landing is
	# harder to save). side points left, so landing left = leaning left.
	grind_balance = clampf(sideways / grind_catch_width * 0.45 * _grind_dir + randf_range(-0.08, 0.08), -0.6, 0.6)
	_balance_velocity = 0.0
	_wobble_time = 0.0
	_wobble_phase = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)


func _update_grind(delta: float) -> void:
	var rail := _grind_rail
	if not is_instance_valid(rail):
		_end_grind(Vector3.ZERO)
		return
	var length := rail.curve.get_baked_length()
	var tangent := _rail_tangent(rail, _grind_offset) * _grind_dir
	var left := Vector3.UP.cross(tangent).normalized()

	# --- Balance -------------------------------------------------------
	# Think of balancing a broom on your hand: the further you lean, the
	# faster you tip. Steering pushes your lean back the other way.
	var steer := _axis("steer_right", "steer_left")
	_wobble_time += delta
	var w := _wobble_phase
	var wobble := (sin(_wobble_time * 2.3 + w.x) + 0.6 * sin(_wobble_time * 5.1 + w.y) + 0.3 * sin(_wobble_time * 9.7 + w.z)) * balance_wobble
	# Bends throw you to the outside of the curve, more at high speed.
	var ahead := _rail_tangent(rail, clampf(_grind_offset + 1.0 * _grind_dir, 0.0, length)) * _grind_dir
	var bend := (ahead - tangent).dot(left)  # > 0 when the rail turns left
	var curve_push := -bend * speed * speed * balance_curve_push
	var push := grind_balance * balance_instability + wobble + curve_push + steer * balance_control
	_balance_velocity += push * delta
	_balance_velocity *= exp(-balance_damping * delta)
	grind_balance += _balance_velocity * delta
	if absf(grind_balance) >= 1.0:
		_bail(tangent, left)
		return

	# --- Speed and boost -----------------------------------------------
	# Downhill speeds you up, uphill slows you down, but never below the minimum.
	speed += -tangent.y * gravity * 0.5 * delta
	is_boosting = _pressed("boost") and boost > 0.0
	if is_boosting:
		speed = move_toward(speed, boost_speed, boost_acceleration * delta)
		_set_boost(boost - boost_drain_rate * delta)
	else:
		# Staying well balanced charges boost faster.
		var balance_bonus := 1.5 - absf(grind_balance)
		_set_boost(boost + grind_charge_rate * balance_bonus * delta)
	var floor_speed := grind_min_speed
	if rail is GrindRail:
		floor_speed = maxf(floor_speed, (rail as GrindRail).min_speed)
	speed = clampf(speed, floor_speed, maxf(boost_speed, floor_speed))

	if _just_pressed("jump"):
		_end_grind(tangent * speed + Vector3.UP * jump_velocity + left * grind_balance * 3.0)
		jumped.emit()
		_jumps_left = max_jumps - 1
		return

	_grind_offset += speed * _grind_dir * delta / maxf(rail.global_basis.get_scale().x, 0.01)   # (a scaled-up level: offsets are the rail's own units)
	if _grind_offset <= 0.0 or _grind_offset >= length:
		# Ran off the end of the rail: launch forward with a little pop.
		_end_grind(tangent * speed + Vector3.UP * 4.0)
		return

	var point := rail.to_global(rail.curve.sample_baked(_grind_offset, true))
	var up := (Vector3.UP - tangent * tangent.dot(Vector3.UP)).normalized()
	var xf := Transform3D(Basis.looking_at(tangent, up), point + up * grind_height)
	if _grind_blend < 1.0:
		# Eased onto the rail (a grab from the ground, not a hard snap).
		_grind_blend = minf(_grind_blend + delta / _grind_ease, 1.0)
		var e := 1.0 - pow(1.0 - _grind_blend, 3.0)
		xf = _grind_from.interpolate_with(xf, e)
		xf.origin += Vector3.UP * _grind_hop * sin(PI * _grind_blend)
	global_transform = xf
	velocity = tangent * speed


var _grind_blend := 1.0
var _grind_from := Transform3D()
var _grind_ease := 0.2
var _grind_hop := 0.0
## Basher Park: turn in the air about this (world) axis instead of the car's
## own up, when set (vert air: nose up, the stick spins you round it).
var air_yaw_axis := Vector3.ZERO

## Grab a rail from where the car is (Basher Park's Y): ride it in direction
## `dir` (+1 / -1 along the curve) at `at_speed`, eased on over `ease_time`
## seconds (a hop `hop` metres high on the way, for a transfer).
func start_grind_on(rail: Path3D, offset: float, dir: float, at_speed: float, ease_time := 0.2, hop := 0.0) -> void:
	var tangent := _rail_tangent(rail, offset)
	velocity = tangent * dir * at_speed
	_start_grind(rail, offset, 0.0)
	speed = maxf(at_speed, grind_min_speed)
	grind_balance = randf_range(-0.08, 0.08)
	_grind_from = global_transform
	_grind_blend = 0.0
	_grind_ease = maxf(ease_time, 0.02)
	_grind_hop = hop


func _bail(tangent: Vector3, left: Vector3) -> void:
	# Lost your balance: tumble off the side you were leaning toward.
	var fall_side := signf(grind_balance)
	_end_grind(tangent * speed * 0.85 + left * fall_side * 5.0 + Vector3.UP * 2.0)
	bailed.emit()
	_grind_cooldown_left = grind_bail_cooldown
	_jumps_left = 0
	global_position += left * fall_side * 0.6


func _end_grind(launch_velocity: Vector3) -> void:
	if is_grinding:
		grind_ended.emit()
	is_grinding = false
	_grind_rail = null
	_grind_cooldown_left = grind_cooldown
	velocity = launch_velocity
	grind_balance = 0.0
	_balance_velocity = 0.0


func _rail_tangent(rail: Path3D, offset: float) -> Vector3:
	var length := rail.curve.get_baked_length()
	var a := rail.curve.sample_baked(clampf(offset - 0.25, 0.0, length), true)
	var b := rail.curve.sample_baked(clampf(offset + 0.25, 0.0, length), true)
	return (rail.global_basis * (b - a)).normalized()


# ------------------------------------------------------------ looks

## body_roll_extra's pivot: the body is moved so the wheels on the low side
## of the roll stay put (only while a roll is on, and until it's back level).
func _roll_about_wheels() -> void:
	var a := _body.rotation.z
	_roll_pivot_on = body_roll_extra != 0.0 or absf(a) > 0.03
	if not _roll_pivot_on:
		_body.position = Vector3.ZERO
		return
	var half := 0.0
	var axle := 0.0
	for w in _all_wheels:
		half = maxf(half, absf(w.position.x))
		axle += w.position.y / _all_wheels.size()
	var pivot := Vector3(-signf(a) * half, axle, 0.0)
	_body.position = pivot - Basis(Vector3(0, 0, 1), a) * pivot

## (Dec 7, Rauel Q8) A fodder racer far from every camera (FodderLod): the
## body motion (lean, bounce, wheels, the rig's springs) is skipped.
var fodder_far := false


func _update_visuals(steer: float, delta: float) -> void:
	if fodder_far:
		return
	# (Nov 17) Take last frame's trick turn back off first: the rest of this
	# works on the body's own pose (see _update_air_trick).
	if _trick_pose_on:
		_body.transform = _trick_pre
		_trick_pose_on = false
	_update_visuals_inner(steer, delta)
	_update_air_trick(delta)


func _update_visuals_inner(steer: float, delta: float) -> void:
	# Lean into turns, swing the tail out while drifting, and smooth out
	# small bumps. Only the visual Body moves here.
	var ground_normal := get_floor_normal() if is_on_floor() else global_basis.y
	if rc_rig and rc_rig.new_motion and is_on_floor():
		# (Dec 2) The ground's tilt through all four wheels, when they're known.
		var n := rc_rig.support_normal()
		if n != Vector3.ZERO:
			ground_normal = n
	var local_normal := global_basis.inverse() * ground_normal
	var target_pitch := atan2(local_normal.z, local_normal.y) + body_pitch_extra
	var lean := 0.0 if rc_rig else steer * 0.06 * clampf(speed / max_speed, 0.0, 1.0)
	var target_roll := -atan2(local_normal.x, local_normal.y) - lean
	if is_grinding:
		target_roll = grind_balance * deg_to_rad(balance_max_lean_deg)
	elif not is_on_floor() and not on_magnetic:
		# Bank into turns in the air, like a plane.
		target_roll = clampf(_yaw_rate / maxf(air_steer_speed, 0.1), -1.0, 1.0) * air_bank
		if air_locked:
			target_roll = _air_illusion * air_bank   # (locked course: the look only)
	target_roll += body_roll_extra
	var target_yaw := _drift_direction * 0.45 if is_drifting else 0.0
	if air_locked:
		target_yaw = _air_illusion * 0.35

	var t := 1.0 - exp(-10.0 * delta)
	# (Nov 19, Rauel) The race start's tremble, squat and GO pose (LaunchFx)
	# ride on top of the pose: last frame's come off first (it replaces the
	# Nov 17 tail shimmy).
	_body.rotation.x -= _lfx.x
	_body.rotation.z -= _lfx.y
	_body.rotation.y -= _lfx.z
	_body.position.y -= _lfx.w
	_body.rotation.x = lerp_angle(_body.rotation.x, target_pitch, t)
	_body.rotation.z = lerp_angle(_body.rotation.z, target_roll, t)
	_body.rotation.y = lerp_angle(_body.rotation.y, target_yaw, 1.0 - exp(-12.0 * delta))   # snappy tail swing
	if body_roll_extra != 0.0 or _roll_pivot_on:
		_roll_about_wheels()
	_lfx = Vector4(launch_fx.pitch, launch_fx.roll, launch_fx.yaw, launch_fx.lift) if launch_fx and is_instance_valid(launch_fx) else Vector4.ZERO
	_body.rotation.x += _lfx.x
	_body.rotation.z += _lfx.y
	_body.rotation.y += _lfx.z
	_body.position.y += _lfx.w
	if _spin_left > 0.0:
		# Spinning out: two full turns a second or so, then it eases back straight.
		var turns := clampf(roundf(_spin_total * 1.8), 1.0, 6.0)
		_spin_angle += delta * TAU * turns / maxf(_spin_total, 0.1)
		_body.rotation.y = wrapf(_spin_angle, -PI, PI)
	if _bubble:
		var pulse := 1.0
		if shield_left < 2.0:
			pulse = 0.35 + 0.65 * (0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.03))   # about to run out
		(_bubble.material_override as ShaderMaterial).set_shader_parameter("strength", pulse)

	animate_wheels(steer, delta)


## The wheels: front ones steer, all of them roll with the speed, and the RC
## suspension rig moves. (Split out of _update_visuals so the race replay can
## turn a replayed car's wheels: its physics is off then.)
func animate_wheels(steer: float, delta: float) -> void:
	var t := 1.0 - exp(-10.0 * delta)
	for wheel in _front_wheels:
		wheel.rotation.y = lerp_angle(wheel.rotation.y, steer * 0.45, t)
	# (charged launch: the rear wheels spin in place; Nov 19: they slow to a
	# stop when it's let go)
	var rev := (launch_fx.spin if launch_fx and is_instance_valid(launch_fx) else launch_charge) * 40.0 * delta
	for wheel in _all_wheels:
		var tire := wheel.get_child(0) as Node3D
		tire.rotate_x(-speed * delta / 0.35 - (rev if not wheel in _front_wheels else 0.0))
	if not _model_wheels.is_empty():
		_wheel_spin = wrapf(_wheel_spin - speed * delta / _model_wheel_radius, -PI, PI)
		_rear_spin = wrapf(_rear_spin - rev, -PI, PI)
		var motion := rc_rig != null and rc_rig.new_motion
		if motion:
			# (Dec 2) Wheelspin: the rear wheels a little faster on hard
			# speed-ups and in drifts.
			_rear_spin = wrapf(_rear_spin - speed * delta / _model_wheel_radius * rc_rig.rear_slip, -PI, PI)
		_visual_steer = lerpf(_visual_steer, steer * 0.45, t)
		for wheel_name in _model_wheels:
			var w: Node3D = _model_wheels[wheel_name][0]
			var rest: Basis = _model_wheels[wheel_name][1]
			var front: bool = wheel_name.ends_with("FL") or wheel_name.ends_with("FR")
			var turn := _visual_steer if front else 0.0
			var roll := _wheel_spin + (0.0 if front else _rear_spin)
			if motion:
				# (Dec 2) Camber with the suspension's travel.
				w.basis = Basis(Vector3.BACK, rc_rig.camber(wheel_name)) * Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, roll) * rest
			else:
				w.basis = Basis(Vector3.UP, turn) * Basis(Vector3.RIGHT, roll) * rest
	if rc_rig:
		rc_rig.drive(self, delta)


# ------------------------------------------------------------ weapons

func _update_weapons(delta: float) -> void:
	if sus_left > 0.0:
		_update_sus(delta)
	_spin_left = maxf(_spin_left - delta, 0.0)
	_slip_left = maxf(_slip_left - delta, 0.0)
	coffee_left = maxf(coffee_left - delta, 0.0)
	if shrink_left <= 0.0 and _shrink_seen and _body and held_left <= 0.0 and not net_puppet:
		# (Nov 27, Rauel: "I've had the 'spotlight' shrink effect stick on my
		# character. The car drove like it was normal size but the car
		# itself was still tiny.") The shrink is over: whatever left the
		# body evenly small (the shrink's look, not a squash), it's full
		# size again.
		var s := _body.scale
		if s.x < 0.99 and absf(s.x - s.y) < 0.01 and absf(s.x - s.z) < 0.01:
			_body.scale = Vector3.ONE
	if shrink_left > 0.0:
		shrink_left = maxf(shrink_left - delta, 0.0)
		if squashed:
			_squash_left -= delta
			if _squash_left <= 0.0:
				squashed = false   # (flat for ~1.5 s, then small again)
				_set_small_scale()
		if shrink_left <= 0.0:
			_grow_back()
		elif not squashed:
			_check_squash()
			while _grow_step < GROW_STEPS.size() and shrink_left <= float(GROW_STEPS[_grow_step]):
				_grow_step += 1
				_set_small_scale()
				Weapons.play_at(get_parent(), global_position, "egg_pop", -2.0 + _grow_step * 2.0)
	_wrench_gap = maxf(_wrench_gap - delta, 0.0)
	if gold_left > 0.0:
		gold_left = maxf(gold_left - delta, 0.0)
		if _gold_mug:
			_gold_mug.rotation.y += delta * 3.0
		if gold_left <= 0.0:
			_end_gold()
			if item == "gold":
				set_item("")   # (time's up)
				use_lock = USE_LOCK
	if wrench_left > 0.0:
		wrench_left = maxf(wrench_left - delta, 0.0)
		if wrench_left <= 0.0 and item == "wrench":
			set_item("")   # (time's up)
			use_lock = USE_LOCK
	use_lock = maxf(use_lock - delta, 0.0)
	if frozen_left > 0.0:
		frozen_left = maxf(frozen_left - delta, 0.0)
		if frozen_left <= 0.0:
			_thaw()
	if shield_left > 0.0:
		shield_left -= delta
		if shield_left <= 0.0:
			_drop_shield()
	if _slip_left > 0.0 and is_on_floor():
		# Wobble while sliding through water.
		rotate(global_basis.y, sin(_slip_left * 14.0) * 1.4 * delta)
	if _surge_left > 0.0:
		_surge_left = maxf(_surge_left - delta, 0.0)
		_slip_left = 0.0   # a surging car doesn't slide in puddles
		_zap_nearby()
	if _goo and _goo.visible and _gum_left <= 0.0:
		_goo.visible = false   # (a reset, shield or surge can clear the gum early)
	if _gum_left > 0.0:
		_gum_left = maxf(_gum_left - delta, 0.0)
		if _goo:
			_goo.visible = _gum_left > 0.0
			var k := minf(_gum_left / 0.3, 1.0)
			_goo.scale = Vector3(1.0, 0.6 + 0.4 * sin(_gum_left * 18.0) * k, 1.0) * maxf(k, 0.05)
	for i in 3:
		# (Nov 28) The other slots roll on their own.
		if i != sel and slot_roll[i] > 0.0:
			slot_roll[i] = maxf(slot_roll[i] - delta, 0.0)
			if slot_roll[i] <= 0.0:
				slot_revealed.emit(i, slots[i])
	if not bot and not net_puppet and (slots[0] != "" or slots[1] != "" or slots[2] != ""):
		if _just_pressed("item_prev"):
			select_slot(sel - 1)
		elif _just_pressed("item_next"):
			select_slot(sel + 1)
	if item_roll_left > 0.0:
		# Still rolling: the fire button stops it on the item (bots wait).
		item_roll_left = maxf(item_roll_left - delta, 0.0)
		if not bot and _item_pressed():
			item_roll_left = 0.0
		if item_roll_left <= 0.0:
			_reveal_selected()
		return
	if item != "" and _just_pressed("dump_item"):
		# Don't want it? Throw it away (and pick up another at the next boxes).
		var old := item
		GumDrop.release_trail(self)   # (trailing gum drops fall where they are)
		set_item("")
		item_dumped.emit(old)
		Weapons.play_at(get_parent(), global_position, "deny", -10.0)
		return
	if item != "" and _spin_left <= 0.0 and _item_pressed():
		if use_lock > 0.0:
			pass   # (Nov 29, Rauel Q2: the mash that ran the wrench/gold out)
		elif Weapons.can_use(self):
			Weapons.use(self)
		else:
			Weapons.play_at(get_parent(), global_position, "deny", -4.0)   # drone: no one to send it at


func set_item(new_item: String) -> void:
	if orbit and is_instance_valid(orbit) and new_item != orbit.kind:
		orbit.clear()   # (dumped, or replaced: the circling ones go)
	if new_item != "wrench":
		wrench_left = 0.0
	if new_item != "gold" and gold_left > 0.0:
		_end_gold()
	if new_item == "" and _promote():
		return   # (the next filled slot's item moves into the selected one)
	item = new_item
	# (Nov 17) A new one rolls first (races; online copies just show it).
	item_roll_left = ITEM_ROLL_TIME if new_item != "" and not net_puppet else 0.0
	item_changed.emit(item)
	_slots_emit()


## (Nov 28, Rauel Q1/Q2) An item from a box: into the middle, then the left,
## then the right slot. False (nothing taken) when all three are full.
func give_item(new_item: String) -> bool:
	if new_item == "":
		return false
	for i in FILL_ORDER:
		if slots[i] == "":
			if i == sel:
				set_item(new_item)
			else:
				slots[i] = new_item
				slot_roll[i] = ITEM_ROLL_TIME if not net_puppet else 0.0
				_slots_emit()
			return true
	return false


## Room for another item (an item box only pops for a car that can take it).
func can_take_item() -> bool:
	return slots[0] == "" or slots[1] == "" or slots[2] == ""


## True if `kind` is in any slot.
func holds(kind: String) -> bool:
	return slots.has(kind)


## (Old two-slot call: tutorials, Rob-E) An item straight into a side slot
## (the first empty one not selected; the last side one if all are full),
## already revealed when `revealed`.
func set_item2(new_item: String, revealed := false) -> void:
	var at := -1
	for i in FILL_ORDER:
		if i != sel and slots[i] == "":
			at = i
			break
	if at < 0:
		at = 2 if sel != 2 else 0
	slots[at] = new_item
	slot_roll[at] = 0.0 if revealed or net_puppet or new_item == "" else ITEM_ROLL_TIME
	_slots_emit()
	if revealed and new_item != "":
		slot_revealed.emit(at, new_item)


## All slots emptied (Spotlight Shy, a reset).
func clear_items() -> void:
	for i in 3:
		if i != sel:
			slots[i] = ""
			slot_roll[i] = 0.0
	set_item("")


## (Nov 28, Rauel Q5) Moves the selection to slot `i` (0-2). Not while the
## selected item is busy (circling three, a running wrench or gold).
func select_slot(i: int) -> bool:
	i = clampi(i, 0, 2)
	if i == sel:
		return false
	if _slot_busy():
		if not bot:
			Weapons.play_at(get_parent(), global_position, "deny", -8.0)
		return false
	sel = i
	if item != "" and item_roll_left <= 0.0 and OrbitItems.KINDS.has(item):
		OrbitItems.deploy(self, item)
	item_changed.emit(item)
	_slots_emit()
	if not bot:
		Weapons.play_at(get_parent(), global_position, "ui_move", -10.0)
	return true


func _slot_busy() -> bool:
	return (orbit != null and is_instance_valid(orbit)) or wrench_left > 0.0 or gold_left > 0.0


func _reveal_selected() -> void:
	if OrbitItems.KINDS.has(item):
		OrbitItems.deploy(self, item)   # (Nov 18: the three start circling)
	item_revealed.emit(item)
	slot_revealed.emit(sel, item)


func _slots_emit() -> void:
	slots_changed.emit(slots.duplicate(), sel, slot_roll.duplicate())


## The selected slot is empty: the next filled one (middle, left, right)
## moves into it, still rolling if it was. False if all are empty.
func _promote() -> bool:
	var from := -1
	for i in FILL_ORDER:
		if i != sel and slots[i] != "":
			from = i
			break
	if from < 0:
		return false
	var it := slots[from]
	var left := slot_roll[from]
	slots[from] = ""
	slot_roll[from] = 0.0
	item = it
	item_roll_left = left
	item_changed.emit(item)
	_slots_emit()
	if left <= 0.0:
		_reveal_selected()
	return true


## Hit by a dart or a balloon. Returns false if a shield (or an ongoing
## spin) took it.
## Fired from a launcher: the flight is fixed, nothing can knock it off.
func in_cannon_flight() -> bool:
	return cannon_left > 0.0


## A hit spins you out for `seconds` (default spin_time). Returns false if
## something stopped it (a shield, a surge, already spinning).
## `by_item` (Nov 17): a weapon hit, which also knocks 3 honeycombs loose
## (track hazards don't).
## `force` (Nov 18: Da Bomb, the wrenches): shields, Battery Surge and
## Track-Sus don't stop it.
## (Nov 25) `by`: the car whose weapon it was, if known (relationship lines).
func take_hit(seconds := -1.0, by_item := false, force := false, by: RCCar = null) -> bool:
	if bee != null:
		return false   # (a Bees Knees bee: untouchable)
	if net_puppet:
		return false   # (online: the computer driving it decides)
	if has_meta("finale_boss"):
		return false   # (Nov 10, Rauel: Ernesto's real car shrugs off the toys' weapons)
	if in_cannon_flight() or beam_left > 0.0:
		return false
	if shield_left > 0.0 and not force:
		_drop_shield()
		Weapons.play_at(get_parent(), global_position, "shield_pop", 0.0)
		return false
	if _spin_left > 0.0:
		return false
	if (_surge_left > 0.0 or sus_left > 0.0) and not force:
		return false   # nothing stops a Battery Surge or Track-Sus
	if frozen_left > 0.0:
		frozen_left = 0.001   # (a hit breaks the ice)
	if is_grinding:
		_end_grind(velocity * 0.5 + global_basis.y * 3.0)   # knocked off the rail
		bailed.emit()
	GumDrop.release_trail(self)   # knocked loose: they stay on the road
	if by_item:
		lose_combs(3, true)
	if item == "gum" or item == "gum1":
		set_item("")
	if orbit and is_instance_valid(orbit):
		set_item("")   # (Nov 18: a spin-out loses the circling three)
	_gum_left = 0.0
	is_hovering = false
	_spin_total = spin_time if seconds <= 0.0 else seconds
	_spin_left = _spin_total
	_spin_angle = _body.rotation.y
	speed *= 0.35 if _spin_total >= 1.0 else 0.6
	is_drifting = false
	is_boosting = false
	hit_taken.emit()
	Weapons.play_at(get_parent(), global_position, "spin_out", 0.0)
	if not bot:
		DriverVoice.say(driver_id, "hit", -1, by)   # (Nov 6: the players' drivers; Nov 25: about `by`)
	return true


## (Nov 18) Spotlight Shy: shrink to 1/3 size and speed for `seconds`.
## Lose the item (and any circling three); knocked off a rail. Not the bee,
## Battery Surge or Track-Sus. Nothing else stops it. True if shrunk.
func shrink_down(seconds := 5.0) -> bool:
	if bee != null or net_puppet or has_meta("finale_boss") or _surge_left > 0.0 or sus_left > 0.0:
		return false
	if shrink_left > 0.0:
		shrink_left = maxf(shrink_left, seconds)
		return true
	clear_items()   # (both slots)
	if is_grinding:
		_end_grind(velocity * 0.5 + global_basis.y * 2.0)
		bailed.emit()
	is_hovering = false
	shrink_left = seconds
	_shrink_seen = true
	squashed = false
	_grow_step = 0
	if _body:
		_body.scale = Vector3.ONE * SHRINK
	var col := get_node_or_null("Collision") as CollisionShape3D
	if col and col.shape:
		_full_shape = col.shape
		_full_shape_y = col.position.y
		var small := col.shape.duplicate() as Shape3D
		if small is CapsuleShape3D:
			(small as CapsuleShape3D).radius *= SHRINK
			(small as CapsuleShape3D).height *= SHRINK
		elif small is BoxShape3D:
			(small as BoxShape3D).size *= SHRINK
		elif small is SphereShape3D:
			(small as SphereShape3D).radius *= SHRINK
		col.shape = small
		col.position.y = _full_shape_y * SHRINK
	negative_effect.emit()
	return true


## The body's size while small: 1/3, or the growth step reached.
func _set_small_scale() -> void:
	if _body == null or squashed:
		return
	var k := SHRINK if _grow_step == 0 else float(GROW_SCALES[_grow_step - 1])
	_body.scale = Vector3.ONE * k


func _grow_back() -> void:
	squashed = false
	_squash_left = 0.0
	_grow_step = 0
	if _body:
		_body.scale = Vector3.ONE
	var col := get_node_or_null("Collision") as CollisionShape3D
	if col and _full_shape:
		col.shape = _full_shape
		col.position.y = _full_shape_y
		global_position += global_basis.y * (_full_shape_y * (1.0 - SHRINK))
	_full_shape = null
	Weapons.play_at(get_parent(), global_position, "egg_pop", 2.0)


## A full-size car driving over us while we're small: squashed flat.
func _check_squash() -> void:
	for c in Weapons.cars(get_tree()):
		var o := c as RCCar
		if o == self or o.shrink_left > 0.0 or o.bee != null:
			continue
		var rel := o.global_position - global_position
		if Vector2(rel.x, rel.z).length() < o.model_length * 0.55 and absf(rel.y) < 1.5 and o.speed > 4.0:
			squashed = true
			_squash_left = 1.5
			speed = 0.0
			velocity = Vector3.ZERO
			if _body:
				_body.scale = Vector3(1.35, 0.12, 1.35) * SHRINK
			lose_combs(3, true)
			is_drifting = false
			is_boosting = false
			Weapons.play_stream(get_parent(), global_position, Weapons.squish_wav(), 0.0)
			hit_taken.emit()
			if is_instance_valid(o):
				o.scored_hit.emit()
			return


## (Nov 18) Springy: a very high jump (about `height` m) up and forward, with
## a speed-pad boost. Only from the ground. True if it went.
func spring_jump(height := 20.0) -> bool:
	if not is_on_floor() or squashed or _spin_left > 0.0 or frozen_left > 0.0:
		return false
	_spring_request = sqrt(2.0 * gravity * height)
	_pad_boost_left = maxf(_pad_boost_left, pad_boost_time)
	speed = maxf(speed, max_speed * 0.9)
	pad_boosted.emit()
	return true


## (Nov 18) Hit by a Cold Shot: frozen in an ice cube for `seconds`, sliding
## on with no control, then it shatters. Drops 3 honeycombs. Stopped like a
## dart hit (shield, Surge, Track-Sus). True if it froze us.
func ice_up(seconds := 1.2, by: RCCar = null) -> bool:
	if bee != null:
		return false   # (a Bees Knees bee: untouchable)
	if net_puppet or has_meta("finale_boss") or in_cannon_flight() or beam_left > 0.0:
		return false
	if shield_left > 0.0:
		_drop_shield()
		Weapons.play_at(get_parent(), global_position, "shield_pop", 0.0)
		return false
	if _spin_left > 0.0 or frozen_left > 0.0 or _surge_left > 0.0 or sus_left > 0.0:
		return false
	if is_grinding:
		_end_grind(velocity * 0.5 + global_basis.y * 3.0)
		bailed.emit()
	GumDrop.release_trail(self)
	lose_combs(3, true)
	if item == "gum" or item == "gum1" or (orbit and is_instance_valid(orbit)):
		set_item("")
	is_hovering = false
	is_drifting = false
	is_boosting = false
	frozen_left = seconds
	_ice_box()
	_ice.visible = true
	hit_taken.emit()
	Weapons.play_at(get_parent(), global_position, "glass_crack", -2.0)
	if not bot:
		DriverVoice.say(driver_id, "hit", -1, by)   # (Nov 25: about `by`)
	return true


func _thaw() -> void:
	if _ice == null or not _ice.visible:
		return
	_ice.visible = false
	# Shatter: ice chunks fly off, and a crack.
	var p := Weapons.puffs(Color(0.8, 0.95, 1.0, 0.9), 40, 0.8, 0.22)
	p.one_shot = true
	p.explosiveness = 0.95
	p.spread = 180.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 7.0
	p.gravity = Vector3(0, -14, 0)
	get_parent().add_child(p)
	p.global_position = global_position + global_basis.y * 0.6
	p.emitting = true
	p.finished.connect(p.queue_free)
	Weapons.play_at(get_parent(), global_position, "glass_shatter", -2.0)


## The ice cube around the car (made once).
func _ice_box() -> void:
	if _ice == null:
		_ice = MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(model_length * 0.8, 1.15, model_length * 1.12)
		_ice.mesh = box
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.7, 0.9, 1.0, 0.55)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.metallic_specular = 1.0
		m.roughness = 0.08
		m.emission_enabled = true
		m.emission = Color(0.35, 0.6, 0.9)
		m.emission_energy_multiplier = 0.6
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_ice.material_override = m
		_ice.position = Vector3(0, 0.55, 0)
		add_child(_ice)


## (Nov 18) Hit by a Black-Coffee: a short wobble, and for 3 s the screen
## splotch (people) or worse steering (bots). Nothing stops it.
func coffee_hit(seconds := 3.0) -> bool:
	if bee != null:
		return false   # (a Bees Knees bee: untouchable)
	if net_puppet or has_meta("finale_boss") or in_cannon_flight() or beam_left > 0.0:
		return false
	coffee_left = seconds
	_slip_left = maxf(_slip_left, 0.45)   # the wobble
	coffee_splashed.emit()
	Weapons.play_at(get_parent(), global_position, "splash", 0.0)
	return true


## Driving through a puddle: lose grip and wobble for a moment.
func slip() -> void:
	if bee != null:
		return
	if net_puppet or has_meta("finale_boss"):
		return
	if shield_left > 0.0 or _spin_left > 0.0 or in_cannon_flight() or sus_left > 0.0:
		return
	negative_effect.emit()
	_slip_left = slip_time
	_slip_seen = true
	Weapons.play_at(get_parent(), global_position, "splash", -8.0)


func raise_shield() -> void:
	shield_left = shield_duration
	if _bubble == null:
		_bubble = MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 1.0
		s.height = 2.0
		s.radial_segments = 32
		s.rings = 16
		_bubble.mesh = s
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/shield_bubble.gdshader")
		m.set_shader_parameter("color", Weapons.COLORS.shield)
		_bubble.material_override = m
		_bubble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Big enough for the whole car, wheels and all (some are wide and tall).
		var box := _visual_box()
		var half := box.size * 0.5 * Vector3(1.32, 1.45, 1.22) + Vector3.ONE * 0.12
		half.x = maxf(half.x, model_length * 0.4)
		half.y = maxf(half.y, model_length * 0.32)
		half.z = maxf(half.z, model_length * 0.62)
		_bubble.scale = half
		_bubble.position = box.get_center()
		_body.add_child(_bubble)
	shield_changed.emit(true)
	Weapons.play_at(get_parent(), global_position, "shield_up", -2.0)


## The car's look (body, shell, wheels) as a box in the Body's space.
var _vbox := AABB()

func _visual_box() -> AABB:
	if _vbox.size != Vector3.ZERO:
		return _vbox
	var first := true
	var inv := _body.global_transform.affine_inverse()
	for n in _body.find_children("*", "VisualInstance3D", true, false):
		if n == _bubble or not (n as Node3D).visible or n is GPUParticles3D or n is CPUParticles3D or n is Light3D:
			continue
		if _is_effect(n):
			continue   # (Nov 28, Rauel Q14: the exhausts never size the shield)
		var vi := n as VisualInstance3D
		var b := (inv * vi.global_transform) * vi.get_aabb()
		if b.size.length() > model_length * 4.0:
			continue   # (an effect, not the car)
		_vbox = b if first else _vbox.merge(b)
		first = false
	if first:
		_vbox = AABB(Vector3(-model_length * 0.3, 0.0, -model_length * 0.5), Vector3(model_length * 0.6, model_length * 0.4, model_length))
	return _vbox


## Boost flames, exhaust pipes' jets, ribbons and arcs: effects on the body,
## not the car's shape.
func _is_effect(n: Node) -> bool:
	var x := n
	while x != null and x != _body:
		if x is BoostExhausts or x is CarEffects or x.has_meta("car_fx"):
			return true
		x = x.get_parent()
	return false


func _drop_shield() -> void:
	shield_left = 0.0
	if _bubble:
		_bubble.queue_free()
		_bubble = null
	shield_changed.emit(false)


func is_spinning() -> bool:
	return _spin_left > 0.0


## Holding down (stick down / K) while using an item fires it backward.
func aiming_back() -> bool:
	return _strength("aim_back") > 0.5


## Holding up (stick up / I) while using a balloon or a gum drop throws it
## ahead (they drop behind you otherwise).
func aiming_ahead() -> bool:
	return _strength("aim_ahead") > 0.5


func in_beam() -> bool:
	return beam_left > 0.0


## Caught in a beam: held (rising toward `point`) for `seconds`. `kind`:
## "drone" (jumping helps you out too) or "ufo".
func beam_hold(seconds: float, point: Vector3, kind: String) -> void:
	if bee != null:
		return
	if net_puppet:
		return
	if is_grinding:
		_end_grind(Vector3.ZERO)
	is_hovering = false
	is_drifting = false
	is_boosting = false
	beam_left = seconds
	beam_struggle = 0.0
	beam_kind = kind
	beam_point = point
	_beam_side = 0
	_beam_t = 0.0
	speed = 0.0
	velocity = Vector3.ZERO
	negative_effect.emit()


func _update_beam(delta: float) -> void:
	beam_left -= delta
	_beam_t += delta
	var s := _axis("steer_right", "steer_left")
	var side := 0 if absf(s) < 0.5 else (1 if s > 0.0 else -1)
	if side != 0 and side != _beam_side:
		beam_struggle += 0.12 if beam_kind == "drone" else 0.15
		_beam_side = side
	if beam_kind == "drone" and _just_pressed("jump"):
		beam_struggle += 0.15
	global_position = global_position.lerp(beam_point, 1.0 - exp(-(3.0 if beam_kind == "drone" else 1.1) * delta))
	rotate(Vector3.UP, sin(_beam_t * 9.0) * 1.2 * delta + side * 2.0 * delta)
	velocity = Vector3.ZERO
	speed = 0.0
	is_drifting = false
	is_boosting = false
	if beam_struggle >= 1.0 or beam_left <= 0.0:
		var escaped := beam_struggle >= 1.0
		beam_left = 0.0
		velocity = Vector3.DOWN * 2.0
		beam_ended.emit(escaped)


## A perfect start (gas right on GO): a burst of boost and a full meter.
## (Nov 20) Wheel-Ball's kickoff passes its own numbers (boost kept at 33,
## a smaller burst, no lingering pad boost).
func start_boost(boost_to := 100.0, speed_k := 0.6, pad_k := 1.4) -> void:
	_set_boost(boost_to)
	_pad_boost_left = pad_boost_time * pad_k
	speed = maxf(speed, max_speed * speed_k)
	pad_boosted.emit()
	Weapons.play_at(get_parent(), global_position, "boost_start", -5.0)   # (Nov 19: lighter than the charged launch's)
	# (Nov 19) The small pop.
	if launch_fx and is_instance_valid(launch_fx):
		launch_fx.launch("perfect")
	launched.emit("perfect")


## (Nov 17, Rauel) A charged launch: gas pressed at "3" and held to GO. A
## bigger reward than the perfect start: a longer, faster boost, a full
## meter, and flames out of both sides.
func charged_start(boost_to := 100.0, speed_k := 0.85, pad_k := 2.2) -> void:
	launch_charge = 0.0
	_set_boost(boost_to)
	_pad_boost_left = pad_boost_time * pad_k
	speed = maxf(speed, max_speed * speed_k)
	pad_boosted.emit()
	Weapons.play_at(get_parent(), global_position, "boost_start", 0.0)
	if _fx:
		_fx.launch_flames(1.6)
	# (Nov 19) The GO pose, the exhaust flare, the bark.
	if launch_fx and is_instance_valid(launch_fx):
		launch_fx.launch("charged")
	launched.emit("charged")


## (Nov 18) Knocked into the air (the Hammer of Tyrone's wave): a short
## ballistic hop on the launcher-flight path (not a titan jump).
func toss_up(up_speed: float) -> void:
	var flat := Vector3(velocity.x, 0.0, velocity.z) * 0.4
	var t := 2.0 * up_speed / maxf(gravity, 1.0)
	fire_cannon(flat + Vector3.UP * up_speed, t, speed)


## (Nov 18 evening) Golden Espresso Shot: the first use starts ~7.5 s;
## every tap in that time is a full Espresso Shot (no limit).
func golden_shot() -> bool:
	if gold_left <= 0.0:
		gold_left = GOLD_TIME
		_show_gold_mug()
	Weapons.espresso_shot(self)
	return true


## The gold mug spinning on the roof (the Golden Espresso Shot).
func _show_gold_mug() -> void:
	if _gold_mug == null:
		_gold_mug = Weapons.mug_model(0.55)
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color(1.0, 0.8, 0.2)
		glow.metallic = 1.0
		glow.roughness = 0.2
		glow.emission_enabled = true
		glow.emission = Color(1.0, 0.75, 0.2)
		glow.emission_energy_multiplier = 1.4
		for mi in _gold_mug.find_children("*", "MeshInstance3D", true, false):
			(mi as MeshInstance3D).material_override = glow
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.8, 0.3)
		l.light_energy = 1.2
		l.omni_range = 4.0
		_gold_mug.add_child(l)
		add_child(_gold_mug)
		_gold_mug.position = Vector3(0, 1.05, 0.1)


func _end_gold() -> void:
	gold_left = 0.0
	if _gold_mug:
		_gold_mug.queue_free()
		_gold_mug = null


## (Nov 18) Wrenching It: throw one (the first starts the 2 s). False if too
## soon after the last.
func throw_wrench() -> bool:
	if wrench_left <= 0.0:
		wrench_left = WRENCH_TIME
	if _wrench_gap > 0.0:
		return false
	_wrench_gap = WRENCH_GAP
	var w := WrenchToss.new()
	get_parent().add_child(w)
	w.launch(self)
	Weapons.play_at(get_parent(), global_position, "balloon_throw", -6.0)
	return true


## (Nov 18) An Espresso Shot: full meter and a speed-pad boost, with flames.
func espresso() -> void:
	_set_boost(100.0)
	_pad_boost_left = maxf(_pad_boost_left, pad_boost_time)
	speed = maxf(speed, max_speed * 0.8)
	pad_boosted.emit()
	Weapons.play_at(get_parent(), global_position, "boost_start", -2.0)
	if _fx:
		_fx.launch_flames(1.0)


## Shoved away from `from` (a castle hammer): loses most of its speed and
## skids sideways. A shield blocks it.
func get_repelled(from: Vector3) -> void:
	if bee != null:
		return
	if net_puppet:
		return
	if in_cannon_flight():
		return
	if shield_left > 0.0:
		_drop_shield()
		Weapons.play_at(get_parent(), global_position, "shield_pop", 0.0)
		return
	if is_grinding:
		_end_grind(velocity * 0.5 + global_basis.y * 3.0)
		bailed.emit()
	var away := global_position - from
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else global_basis.z
	speed *= 0.45
	velocity = velocity * 0.45 + away * 14.0 + Vector3.UP * 4.0
	_slip_left = 0.8   # a wobble as it skids
	hit_taken.emit()


func is_surging() -> bool:
	return _surge_left > 0.0


func is_gummed() -> bool:
	return _gum_left > 0.0


## Ran into a gum drop: stuck for gum_time, crawling. Returns false if
## something stopped it (a shield, a surge, Track-Sus, a cannon flight).
func get_gummed(color: Color) -> bool:
	if net_puppet:
		return false
	if in_cannon_flight() or _surge_left > 0.0 or sus_left > 0.0:
		return false
	if shield_left > 0.0:
		_drop_shield()
		Weapons.play_at(get_parent(), global_position, "shield_pop", 0.0)
		return false
	if _gum_left > 0.0 or _spin_left > 0.0:
		return false
	if is_grinding:
		_end_grind(velocity * 0.4 + global_basis.y * 2.0)
		bailed.emit()
	is_hovering = false
	is_drifting = false
	is_boosting = false
	_gum_left = gum_time
	speed *= 0.4
	velocity *= 0.5
	_show_goo(color)
	hit_taken.emit()
	Weapons.play_at(get_parent(), global_position, "gum_stick", 2.0)
	return true


## Gum stuck on the wheels and under the car while gummed.
func _show_goo(color: Color) -> void:
	if _goo == null:
		_goo = Node3D.new()
		_goo.name = "Goo"
		_body.add_child(_goo)
		var blob := SphereMesh.new()
		blob.radius = 0.5
		blob.height = 0.7
		blob.radial_segments = 10
		blob.rings = 5
		var w := model_length * 0.26
		var l := model_length * 0.33
		var wy := model_length * 0.1
		for p: Vector3 in [Vector3(-w, wy, -l), Vector3(w, wy, -l), Vector3(-w, wy, l), Vector3(w, wy, l), Vector3(0, 0.03, 0)]:
			var m := MeshInstance3D.new()
			m.mesh = blob
			m.position = p
			var sz := model_length * (0.24 if p.x != 0.0 else 0.5)
			m.scale = Vector3(sz, sz * (0.55 if p.x != 0.0 else 0.18), sz * (1.0 if p.x != 0.0 else 1.6))
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_goo.add_child(m)
	var mat := GumDrop.sugar_material(color)
	for m in _goo.get_children():
		(m as MeshInstance3D).material_override = mat
	_goo.visible = true


## Battery Surge: a fresh battery. Top speed above boost for a few seconds,
## a full boost meter, no puddles, and any car you touch gets zapped.
func start_surge() -> void:
	_surge_left = surge_time
	_zapped.clear()
	_set_boost(100.0)
	_gum_left = 0.0
	Weapons.play_at(get_parent(), global_position, "surge_start", -1.0)
	VFX.ring(get_parent(), global_position, "electric", 9.0, 0.6)   # (looks only)


func _zap_nearby() -> void:
	var me := global_position + global_basis.y * 0.5
	for c in Weapons.cars(get_tree()):
		var other := c as RCCar
		if other == self or _zapped.has(other):
			continue
		if (other.global_position + other.global_basis.y * 0.5).distance_to(me) < model_length * 1.25:
			_zapped[other] = true
			Weapons.play_at(get_parent(), other.global_position, "zap", 0.0)
			if other.take_hit(-1.0, true, false, self):
				scored_hit.emit()


## Track-Sus: a fedora drops onto the car, it glows red then gold, and for
## sus_time seconds it's untouchable, handles perfectly and tops out at
## sus_speed. Cars you run into are knocked into a spin; each one adds
## sus_bonus_time.
func start_track_sus() -> void:
	var was := sus_left > 0.0
	sus_left = maxf(sus_left, 0.0) + sus_time
	_sus_t = 0.0 if not was else _sus_t
	_sus_hits.clear()
	_gum_left = 0.0
	_spin_left = 0.0
	_slip_left = 0.0
	if is_grinding:
		pass
	_ensure_fedora()
	_fedora.visible = true
	_set_sus_overlay(true)
	Weapons.play_at(get_parent(), global_position, "sus_start", 0.0)
	if not was:
		invincible_changed.emit(true)


func is_sus() -> bool:
	return sus_left > 0.0


func _update_sus(delta: float) -> void:
	sus_left -= delta
	_sus_t += delta
	if sus_left <= 0.0:
		sus_left = 0.0
		if _fedora:
			_fedora.visible = false
		_set_sus_overlay(false)
		invincible_changed.emit(false)
		return
	# Red as it kicks in, then gold; it pulses, and flickers in the last second.
	var gold := clampf((_sus_t - 0.35) / 0.5, 0.0, 1.0)
	var col := Color(1.0, 0.12, 0.08).lerp(Color(1.0, 0.72, 0.15), gold)
	var pulse := 0.75 + 0.25 * sin(_sus_t * 12.0)
	if sus_left < 1.0:
		pulse *= 0.5 + 0.5 * sin(_sus_t * 40.0)
	if _sus_overlay:
		_sus_overlay.set_shader_parameter("color", col)
		_sus_overlay.set_shader_parameter("strength", 2.2 * pulse)
	if _fedora:
		_fedora.rotation.y += delta * 2.0
	# Cars we run into get knocked out.
	var me := global_position
	var now := Time.get_ticks_msec()
	for c in Weapons.cars(get_tree()):
		var other := c as RCCar
		if other == self or other.in_cannon_flight() or other.is_sus():
			continue
		var rel := me - other.global_position
		var d := rel.length()
		if d > model_length * 1.3 or d < 0.01:
			continue
		var flat := rel - other.global_basis.y * rel.dot(other.global_basis.y)
		if d < model_length * 1.3 and int(_sus_hits.get(other, 0)) < now:
			_sus_hits[other] = now + 1500
			other.velocity += (-flat.normalized() + Vector3.UP * 0.4) * 9.0   # knocked away (one shove, not a push that keeps adding up)
			if other.take_hit(1.4, true, false, self):
				sus_left += sus_bonus_time
				scored_hit.emit()
				Weapons.play_at(get_parent(), other.global_position, "zap", 0.0)


func _ensure_fedora() -> void:
	if _fedora:
		return
	_fedora = Node3D.new()
	_fedora.name = "Fedora"
	var felt := StandardMaterial3D.new()
	felt.albedo_color = Color(0.09, 0.08, 0.08)
	felt.roughness = 0.8
	var band := StandardMaterial3D.new()
	band.albedo_color = Color(0.75, 0.08, 0.06)
	band.roughness = 0.5
	band.emission_enabled = true
	band.emission = Color(1.0, 0.2, 0.05)
	band.emission_energy_multiplier = 0.6
	var parts := [
		[0.40, 0.42, 0.035, 0.0, felt],      # brim
		[0.21, 0.25, 0.26, 0.15, felt],      # crown
		[0.255, 0.255, 0.07, 0.07, band],    # band
	]
	for p in parts:
		var m := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = p[0]
		cm.bottom_radius = p[1]
		cm.height = p[2]
		cm.radial_segments = 24
		m.mesh = cm
		m.position.y = p[3]
		m.material_override = p[4]
		_fedora.add_child(m)
	var dent := MeshInstance3D.new()      # the pinch on top
	var dm := BoxMesh.new()
	dm.size = Vector3(0.06, 0.04, 0.3)
	dent.mesh = dm
	dent.position.y = 0.28
	dent.material_override = band
	_fedora.add_child(dent)
	_fedora.scale = Vector3.ONE * (model_length / 2.1) * 1.15
	_fedora.position = Vector3(0, _model_top - 0.02, model_length * 0.04)
	_fedora.rotation.z = 0.12
	_body.add_child(_fedora)


func _set_sus_overlay(on: bool) -> void:
	if on and _sus_overlay == null:
		_sus_overlay = ShaderMaterial.new()
		_sus_overlay.shader = preload("res://shaders/sus_glow.gdshader")
	for mi in _body.find_children("*", "MeshInstance3D", true, false):
		var g := mi as MeshInstance3D
		if _fedora and _fedora.is_ancestor_of(g):
			continue
		g.material_overlay = _sus_overlay if on else (get_meta("mud_overlay") if has_meta("mud_overlay") else null)   # (Dec 8: the mud stays)


func _set_boost(value: float) -> void:
	var clamped := clampf(value, 0.0, 100.0)
	if not is_equal_approx(clamped, boost):
		boost = clamped
		boost_changed.emit(boost)


# ------------------------------------------------------------ replays

## (Nov 23, Rauel Q17-Q27) The after-race replay shows each car's effects as
## they were: looks only (no hits, no timers, nothing touching other cars).
## `f` is net_flags() plus REPLAY_GOLD / REPLAY_TRICK; `glow` and `chain`
## are the air-trick glow and the tricks chained this jump.
const REPLAY_GOLD := 1 << 17
const REPLAY_TRICK := 1 << 18


func replay_show(f: int, glow: float, chain: int, dt: float) -> void:
	air_trick_glow = glow
	air_trick = "replay" if f & REPLAY_TRICK != 0 else ""
	air_trick_chain = chain
	launch_charge = move_toward(launch_charge, 1.0 if f & 16384 != 0 else 0.0, dt * 1.5)
	launch_rev = 1.0 if f & 32768 != 0 else 0.0
	# Cold Shot's ice.
	if f & 4096 != 0:
		_ice_box()
		_ice.visible = true
	elif _ice:
		_ice.visible = false
	# Spotlight Shy: small, growing back smoothly.
	if _body:
		var want := SHRINK if f & 8192 != 0 else 1.0
		_body.scale = Vector3.ONE * move_toward(_body.scale.x, want, dt * 2.5)
	# The shield bubble.
	if f & 4 != 0:
		if _bubble == null:
			raise_shield()
		shield_left = maxf(shield_left, 1.0)
	elif _bubble != null:
		_drop_shield()
	# Battery Surge (CarEffects draws its arcs and sparks from this).
	_surge_left = 1.0 if f & 8 != 0 else 0.0
	# Track-Sus: the fedora and the glow.
	if f & 16 != 0:
		_ensure_fedora()
		_fedora.visible = true
		if sus_left <= 0.0:
			_set_sus_overlay(true)
		sus_left = 1.0
	elif sus_left > 0.0:
		sus_left = 0.0
		if _fedora:
			_fedora.visible = false
		_set_sus_overlay(false)
	# Stuck in gum.
	if f & 32 != 0:
		if _goo == null or not _goo.visible:
			_show_goo(GumDrop.COLORS[0])
		_goo.visible = true
	elif _goo:
		_goo.visible = false
	# The gold mug.
	if f & REPLAY_GOLD != 0:
		if _gold_mug == null:
			_show_gold_mug()
		_gold_mug.rotation.y += dt * 3.0
	elif _gold_mug:
		_end_gold()


## Back to plain after a replay (nothing it showed carries on).
func replay_clear() -> void:
	replay_show(0, 0.0, 0, 100.0)
	air_trick_glow = 0.0
	launch_charge = 0.0
	if _body:
		_body.scale = Vector3.ONE


# ------------------------------------------------------------ online

## Online: what the computer driving this car says it's doing (NetRace's
## flags: boost, drift, shield, surge, Track-Sus, gum, grinding, hovering).
func net_apply_flags(f: int) -> void:
	is_boosting = f & 1 != 0
	# (Nov 19) Its air-trick glow and a Cold Shot's ice cube.
	air_trick_glow = move_toward(air_trick_glow, 1.0 if f & 2048 != 0 else 0.0, 0.08)
	if f & 4096 != 0:
		_ice_box()
		_ice.visible = true
	elif _ice and _ice.visible:
		_ice.visible = false
	# (Nov 19) Charging at the start (the look is animated here, LaunchFx).
	launch_charge = move_toward(launch_charge, 1.0 if f & 16384 != 0 else 0.0, 0.025)
	launch_rev = 1.0 if f & 32768 != 0 else 0.0
	# Shrunk by a Spotlight Shy (its computer shrinks it; here it just looks
	# small, growing back smoothly).
	if _body:
		var want := SHRINK if f & 8192 != 0 else 1.0
		_body.scale = Vector3.ONE * move_toward(_body.scale.x, want, 0.04)
	is_drifting = f & 2 != 0
	is_grinding = f & 64 != 0
	is_hovering = f & 128 != 0
	if f & 4 != 0 and shield_left <= 0.0:
		raise_shield()
	elif f & 4 == 0 and shield_left > 0.0:
		_drop_shield()
	if f & 4 != 0:
		shield_left = maxf(shield_left, 3.0)   # (the bubble pulses near the end: not here)
	if f & 8 != 0:
		if _surge_left <= 0.0:
			start_surge()
		_surge_left = 1.0
	else:
		_surge_left = 0.0
	if f & 16 != 0:
		if sus_left <= 0.0:
			start_track_sus()
		sus_left = maxf(sus_left, 1.5)
	elif sus_left > 0.0:
		sus_left = 0.0001   # (ends on the next tick: fedora off, glow off)
	if f & 32 != 0 and _gum_left <= 0.0:
		_gum_left = 0.4
		_show_goo(GumDrop.COLORS[0])
	elif f & 32 != 0:
		_gum_left = 0.4
	elif _gum_left > 0.0:
		_gum_left = 0.0


## Online: one tick of a car another computer drives: the wheels and the
## lean, and its Track-Sus or Battery Surge touching cars here (they land on
## this computer's own car only: hits on other remote cars do nothing).
func net_puppet_tick(steer: float, delta: float) -> void:
	if sus_left > 0.0:
		_update_sus(delta)
	# (Nov 19) The timers of the new items it used here (Wrenching It's
	# throws, the Golden Espresso Shot's gold mug).
	_wrench_gap = maxf(_wrench_gap - delta, 0.0)
	wrench_left = maxf(wrench_left - delta, 0.0)
	if gold_left > 0.0:
		gold_left = maxf(gold_left - delta, 0.0)
		if _gold_mug:
			_gold_mug.rotation.y += delta * 3.0
		if gold_left <= 0.0:
			_end_gold()
	if _surge_left > 0.0:
		_zap_nearby()
	if _goo:
		_goo.visible = _gum_left > 0.0
	_update_visuals(steer, delta)


## Online: this car's flags for NetRace (see net_apply_flags).
func net_flags() -> int:
	var f := 0
	if is_boosting: f |= 1
	if is_drifting: f |= 2
	if shield_left > 0.0: f |= 4
	if _surge_left > 0.0: f |= 8
	if sus_left > 0.0: f |= 16
	if _gum_left > 0.0: f |= 32
	if is_grinding: f |= 64
	if is_hovering: f |= 128
	if _spin_left > 0.0: f |= 1024
	if air_trick_glow > 0.3: f |= 2048   # (Nov 19: tricking, for the glow)
	if frozen_left > 0.0: f |= 4096      # (Nov 19: in a Cold Shot's ice)
	if shrink_left > 0.0 or squashed: f |= 8192   # (Nov 19: Spotlight Shy)
	if launch_charge > 0.05: f |= 16384   # (Nov 19: charging at the start)
	if launch_rev > 0.05: f |= 32768      # (gas too late to charge)
	return f


## (Nov 23) The flags the replay records: online's, plus the gold mug and
## an air trick playing (replay_show).
func replay_flags() -> int:
	var f := net_flags()
	if gold_left > 0.0: f |= REPLAY_GOLD
	if air_trick != "": f |= REPLAY_TRICK
	return f


## Online: the steering this tick (for the other computers' wheels).
func net_steer() -> float:
	if not controls_enabled or _spin_left > 0.0:
		return 0.0
	return _axis("steer_right", "steer_left")
