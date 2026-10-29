class_name StuntSpecials
extends RefCounted
## Basher Park's driver SPECIAL TRICKS (Oct 15, Rauel's career doc: "D-pad +
## B or Y, and either the D-pad or the analog stick can be used").
##
## Two quick direction taps (D-pad presses or left-stick flicks: the stick
## pushed past STICK_ON from near the centre, diagonals ignored), then
##   B  in the air      -> an AIR special (Big Air / Freestyle)
##   Y  on a rail/ledge -> a SKID-SLIDE special
## all inside WINDOW seconds. Each of the 12 drivers has three specials of
## their own; every trick name is used by one driver only. The StuntRig plays
## the special (a scripted flip / spin / roll, or a slide pose on the rail)
## and scores it through its normal trick path.
##
## Air moves: [axis, degrees, share of the time]. Axes are the car's own:
## "pitch" (+ = backflip), "roll", "yaw" (+ = to the left), "cork_b" /
## "cork_f" (a backflip / frontflip with a roll in it), "whip" (spin round an
## axis tipped toward the nose), "side" (tipped toward the side), "hold" (no
## turn). Flips and rolls are whole turns, so the car ends upright.
## Slide poses: [time 0..1, yaw, pitch (+ = nose up), roll] keyframes from
## the car's normal grinding pose (eased in from 0 and back to 0 / 360).

const WINDOW := 0.6        # first tap to the button, seconds
const STICK_ON := 0.7      # a stick flick: past this...
const STICK_CENTRE := 0.3  # ...from inside this
const STICK_DIAG := 0.45   # the other axis above this as it crosses: a diagonal (ignored)
const COUNT_AT := 0.7      # cut short (landed / off the rail): this far through still counts

const DIR_WORDS := {"U": "UP", "D": "DOWN", "L": "LEFT", "R": "RIGHT"}
const DIR_ARROWS := {"U": "↑", "D": "↓", "L": "←", "R": "→"}

const DRIVERS := {
	"anthony": [
		{"name": "540 Chassis Spin", "dirs": "LL", "button": "B", "points": 3000, "kind": "Big Air", "time": 0.75,
			"moves": [["yaw", 540, 1.0]]},
		{"name": "900 Chassis Spin", "dirs": "DR", "button": "B", "points": 4500, "kind": "Big Air", "time": 1.15,
			"moves": [["yaw", 900, 1.0]]},
		{"name": "Corkscrew Backflip", "dirs": "RD", "button": "B", "points": 3500, "kind": "Big Air", "time": 0.85,
			"moves": [["cork_b", 360, 1.0]]},
	],
	"olivia": [
		{"name": "Stalled Backflip", "dirs": "UD", "button": "B", "points": 3500, "kind": "Big Air", "time": 0.95,
			"moves": [["pitch", 90, 0.3], ["hold", 0, 0.25], ["pitch", 270, 0.45]]},
		{"name": "Whip to Flat Landing", "dirs": "LR", "button": "B", "points": 3000, "kind": "Big Air", "time": 0.7,
			"moves": [["whip", -360, 1.0]]},
		{"name": "Offset Skid Slide", "dirs": "RR", "button": "Y", "points": 2500, "kind": "Skid Slide", "time": 0.8,
			"pose": [[0.2, 45, 0, 0], [0.8, 45, 0, 0], [1.0, 0, 0, 0]]},
	],
	"samantha": [
		{"name": "Floating Frontflip", "dirs": "DU", "button": "B", "points": 3000, "kind": "Big Air", "time": 0.95,
			"moves": [["pitch", -360, 1.0]]},
		{"name": "Barrel Roll to Backflip", "dirs": "RR", "button": "B", "points": 4000, "kind": "Freestyle", "time": 1.1,
			"moves": [["roll", 360, 0.5], ["pitch", 360, 0.5]]},
		{"name": "Roof Slide", "dirs": "DU", "button": "Y", "points": 4000, "kind": "Skid Slide", "time": 1.1,
			"pose": [[0.25, 0, 0, 180], [0.75, 0, 0, 180], [1.0, 0, 0, 360]]},
	],
	"tyrone": [
		{"name": "Nose-Down Backflip", "dirs": "UD", "button": "B", "points": 3250, "kind": "Big Air", "time": 0.9,
			"moves": [["pitch", -45, 0.2], ["pitch", 405, 0.8]]},
		{"name": "Rear Bumper Slide", "dirs": "LD", "button": "Y", "points": 3500, "kind": "Skid Slide", "time": 1.0,
			"pose": [[0.2, 0, 60, 0], [0.8, 0, 60, 0], [1.0, 0, 0, 0]]},
		{"name": "Reverse Skid Slide", "dirs": "UD", "button": "Y", "points": 3000, "kind": "Skid Slide", "time": 1.0,
			"pose": [[0.3, 180, 0, 0], [0.7, 180, 0, 0], [1.0, 360, 0, 0]]},
	],
	"tabitha": [
		{"name": "Corkscrew Flip", "dirs": "RR", "button": "B", "points": 3500, "kind": "Big Air", "time": 0.85,
			"moves": [["cork_f", 360, 1.0]]},
		{"name": "Double Frontflip", "dirs": "UU", "button": "B", "points": 4500, "kind": "Big Air", "time": 1.1,
			"moves": [["pitch", -720, 1.0]]},
		{"name": "Front Skid Slide", "dirs": "UR", "button": "Y", "points": 2750, "kind": "Skid Slide", "time": 0.9,
			"pose": [[0.2, 90, -15, 0], [0.8, 90, -15, 0], [1.0, 0, 0, 0]]},
	],
	"casandra": [
		{"name": "Frontflip to Barrel Roll", "dirs": "UR", "button": "B", "points": 4000, "kind": "Freestyle", "time": 1.0,
			"moves": [["pitch", -360, 0.5], ["roll", -360, 0.5]]},
		{"name": "Front Skid Slide to Pivot", "dirs": "RL", "button": "Y", "points": 3750, "kind": "Skid Slide", "time": 1.0,
			"pose": [[0.2, 90, -10, 0], [0.5, 90, -10, 0], [0.8, 270, -10, 0], [1.0, 360, 0, 0]]},
		{"name": "Knife-Edge Slide", "dirs": "RD", "button": "Y", "points": 4250, "kind": "Skid Slide", "time": 1.0,
			"pose": [[0.25, 90, 0, 90], [0.75, 90, 0, 90], [1.0, 0, 0, 0]]},
	],
	"chase": [
		{"name": "Double Backflip", "dirs": "DD", "button": "B", "points": 4500, "kind": "Big Air", "time": 1.1,
			"moves": [["pitch", 720, 1.0]]},
		{"name": "Switch-Side Skid Slide", "dirs": "LR", "button": "Y", "points": 3250, "kind": "Skid Slide", "time": 1.0,
			"pose": [[0.2, 90, 0, 0], [0.45, 90, 0, 0], [0.7, -90, 0, 0], [0.85, -90, 0, 0], [1.0, 0, 0, 0]]},
		{"name": "Wheelie Skid Slide", "dirs": "DD", "button": "Y", "points": 3500, "kind": "Skid Slide", "time": 1.0,
			"pose": [[0.2, 90, 35, 0], [0.8, 90, 35, 0], [1.0, 0, 0, 0]]},
	],
	"amelia": [
		{"name": "Double Barrel Roll", "dirs": "RL", "button": "B", "points": 4000, "kind": "Freestyle", "time": 1.0,
			"moves": [["roll", 720, 1.0]]},
		{"name": "Frontflip to 360 Chassis Spin", "dirs": "UL", "button": "B", "points": 4000, "kind": "Freestyle", "time": 1.05,
			"moves": [["pitch", -360, 0.5], ["yaw", 360, 0.5]]},
		{"name": "Two-Wheel Slide", "dirs": "LU", "button": "Y", "points": 2750, "kind": "Skid Slide", "time": 0.9,
			"pose": [[0.2, 0, 0, 35], [0.8, 0, 0, 35], [1.0, 0, 0, 0]]},
	],
	"vincenzo": [
		{"name": "Backflip to 540 Chassis Spin", "dirs": "DL", "button": "B", "points": 4750, "kind": "Freestyle", "time": 1.2,
			"moves": [["pitch", 360, 0.45], ["yaw", 540, 0.55]]},
		{"name": "Triple Barrel Roll", "dirs": "RU", "button": "B", "points": 5000, "kind": "Freestyle", "time": 1.25,
			"moves": [["roll", -1080, 1.0]]},
		{"name": "Nose Slide", "dirs": "UU", "button": "Y", "points": 3250, "kind": "Skid Slide", "time": 0.9,
			"pose": [[0.2, 0, -50, 0], [0.8, 0, -50, 0], [1.0, 0, 0, 0]]},
	],
	"snakes": [
		{"name": "Sidewinder Spin", "dirs": "LD", "button": "B", "points": 4500, "kind": "Freestyle", "time": 1.1,
			"moves": [["side", 720, 1.0]]},
		{"name": "Snake Skid Slide", "dirs": "DL", "button": "Y", "points": 3250, "kind": "Skid Slide", "time": 1.1,
			"pose": [[0.15, 60, 0, -10], [0.35, -60, 0, 10], [0.55, 60, 0, -10], [0.75, -60, 0, 10], [1.0, 0, 0, 0]]},
		{"name": "Rail Roll", "dirs": "RU", "button": "Y", "points": 4500, "kind": "Skid Slide", "time": 0.9,
			"pose": [[0.15, 0, 0, 30], [0.85, 0, 0, 330], [1.0, 0, 0, 360]]},
	],
	"wilson": [
		{"name": "Backflip to 360 Chassis Spin", "dirs": "LU", "button": "B", "points": 4000, "kind": "Freestyle", "time": 1.05,
			"moves": [["pitch", 360, 0.5], ["yaw", -360, 0.5]]},
		{"name": "Long Haul Skid Slide", "dirs": "LL", "button": "Y", "points": 3000, "kind": "Skid Slide", "time": 1.3,
			"pose": [[0.15, -90, 0, 0], [0.85, -90, 0, 0], [1.0, 0, 0, 0]]},
		{"name": "Corner Slide", "dirs": "UL", "button": "Y", "points": 3500, "kind": "Skid Slide", "time": 1.0,
			"pose": [[0.2, 20, -30, 30], [0.8, 20, -30, 30], [1.0, 0, 0, 0]]},
	],
	"noah": [
		{"name": "Heavy-Duty Frontflip", "dirs": "DU", "button": "B", "points": 3000, "kind": "Big Air", "time": 0.9,
			"moves": [["pitch", -180, 0.4], ["hold", 0, 0.2], ["pitch", -180, 0.4]]},
		{"name": "Backflip to Flat Landing", "dirs": "DD", "button": "B", "points": 2500, "kind": "Big Air", "time": 0.8,
			"moves": [["pitch", 360, 0.8], ["hold", 0, 0.2]]},
		{"name": "Sidewall Slide", "dirs": "DR", "button": "Y", "points": 3500, "kind": "Skid Slide", "time": 1.0,
			"pose": [[0.25, 0, 0, -90], [0.75, 0, 0, -90], [1.0, 0, 0, 0]]},
	],
}


## A driver's three specials (none for an unknown id).
static func for_driver(driver_id: String) -> Array:
	return DRIVERS.get(Roster.specials_of(driver_id), [])   # (Oct 29: a new driver's stand-in)


static func is_air(sp: Dictionary) -> bool:
	return str(sp.get("button", "")) == "B"


## "LEFT, LEFT + B" (the game's fonts have no arrows).
static func input_text(sp: Dictionary, arrows := false) -> String:
	var words := []
	for c in str(sp.dirs):
		words.append(DIR_ARROWS[c] if arrows else DIR_WORDS[c])
	return ", ".join(words) + " + " + str(sp.button)


## The trick's label in the combo (upper case, like the rig's own tricks).
static func label(sp: Dictionary) -> String:
	return str(sp.name).to_upper()


## One line per special, for the pause menu / run start.
static func describe(driver_id: String) -> PackedStringArray:
	var out := PackedStringArray()
	for sp: Dictionary in for_driver(driver_id):
		out.append("%s   %s   (%s, %s)" % [sp.name, input_text(sp), "in the air" if is_air(sp) else "on a rail", _thousands(int(sp.points))])
	return out


static func _thousands(n: int) -> String:
	var s := str(n)
	return s.substr(0, s.length() - 3) + "," + s.substr(s.length() - 3) if s.length() > 3 else s


# ------------------------------------------------------------ the poses
const _AXES := {
	"pitch": Vector3(1, 0, 0),
	"roll": Vector3(0, 0, -1),
	"yaw": Vector3(0, 1, 0),
	"cork_b": Vector3(0.7071, 0, -0.7071),
	"cork_f": Vector3(-0.7071, 0, -0.7071),
	"whip": Vector3(0, 0.944, -0.33),
	"side": Vector3(0.447, 0.894, 0),
}


## An air special's turn from its starting pose, `u` (0..1) of the way through.
static func air_turn(sp: Dictionary, u: float) -> Basis:
	var b := Basis.IDENTITY
	var t0 := 0.0
	for m: Array in sp.moves:
		var share := float(m[2])
		var k := clampf((u - t0) / maxf(share, 0.001), 0.0, 1.0)
		t0 += share
		if str(m[0]) == "hold" or k <= 0.0:
			continue
		var e := k * k * (3.0 - 2.0 * k) * 0.5 + k * 0.5   # a little ease in and out
		b = b * Basis((_AXES[str(m[0])] as Vector3).normalized(), deg_to_rad(float(m[1]) * e))
	return b.orthonormalized()


## A slide special's pose (from the grinding pose), `u` (0..1) of the way.
static func slide_pose(sp: Dictionary, u: float) -> Basis:
	var prev := [0.0, 0.0, 0.0, 0.0]
	var a := Vector3.ZERO
	for key: Array in sp.pose:
		if u <= float(key[0]):
			var k := clampf((u - float(prev[0])) / maxf(float(key[0]) - float(prev[0]), 0.001), 0.0, 1.0)
			k = k * k * (3.0 - 2.0 * k)
			a = Vector3(lerpf(prev[1], key[1], k), lerpf(prev[2], key[2], k), lerpf(prev[3], key[3], k))
			return _ypr(a)
		prev = key
	return _ypr(Vector3(prev[1], prev[2], prev[3]))


static func _ypr(a: Vector3) -> Basis:
	return (Basis(Vector3.UP, deg_to_rad(a.x)) * Basis(Vector3.RIGHT, deg_to_rad(a.y)) * Basis(Vector3(0, 0, -1), deg_to_rad(a.z))).orthonormalized()


# ------------------------------------------------------------ the input
## Watches one player's D-pad and left stick for direction taps. poll() every
## physics tick; take() when B or Y is pressed.
class Detector:
	extends RefCounted
	var taps: Array = []        # [[dir, time], ...] newest last
	var _dpad := {}             # button -> held last tick
	var _stick_armed := true

	const DPAD := {JOY_BUTTON_DPAD_UP: "U", JOY_BUTTON_DPAD_DOWN: "D", JOY_BUTTON_DPAD_LEFT: "L", JOY_BUTTON_DPAD_RIGHT: "R"}

	func clear() -> void:
		taps.clear()

	func poll(car: RCCar, now: float) -> void:
		if car == null or car.bot or not car.controls_enabled:
			_stick_armed = true
			return
		# D-pad: a press is a tap.
		var devs := _devices(car)
		for btn: int in DPAD:
			var held := false
			for d: int in devs:
				if Input.is_joy_button_pressed(d, btn):
					held = true
					break
			if held and not bool(_dpad.get(btn, false)):
				_tap(DPAD[btn], now)
			_dpad[btn] = held
		# Left stick (or the keys that stand in for it): a flick out from the
		# centre past STICK_ON, not on a diagonal. Back near the centre re-arms.
		var p := car.input_prefix
		var x := Input.get_action_raw_strength(p + "steer_right") - Input.get_action_raw_strength(p + "steer_left")
		var y := Input.get_action_raw_strength(p + "pitch_down") - Input.get_action_raw_strength(p + "pitch_up")   # (+ = stick up)
		var big := maxf(absf(x), absf(y))
		if _stick_armed:
			if big >= StuntSpecials.STICK_ON:
				_stick_armed = false
				if minf(absf(x), absf(y)) <= StuntSpecials.STICK_DIAG:
					if absf(x) > absf(y):
						_tap("R" if x > 0.0 else "L", now)
					else:
						_tap("U" if y > 0.0 else "D", now)
		elif big < StuntSpecials.STICK_CENTRE:
			_stick_armed = true
		# Old taps fall out of the window.
		while not taps.is_empty() and now - float(taps[0][1]) > StuntSpecials.WINDOW:
			taps.pop_front()

	func _tap(dir: String, now: float) -> void:
		taps.append([dir, now])
		if taps.size() > 4:
			taps.pop_front()

	## B or Y was pressed: the driver's special for the last two taps (if
	## they're quick enough), or {} (and the taps are kept for nothing).
	func take(driver_id: String, button: String, now: float) -> Dictionary:
		if taps.size() < 2:
			return {}
		var a: Array = taps[taps.size() - 2]
		var b: Array = taps[taps.size() - 1]
		if now - float(a[1]) > StuntSpecials.WINDOW:
			return {}
		var dirs := str(a[0]) + str(b[0])
		for sp: Dictionary in StuntSpecials.for_driver(driver_id):
			if str(sp.dirs) == dirs and str(sp.button) == button:
				taps.clear()
				return sp
		return {}

	## Which pads to read: player 1 alone reads every pad (the shared actions
	## do); in split screen only this player's own.
	static func _devices(car: RCCar) -> Array:
		if car.input_prefix != "":
			var pl := car.get_node_or_null("/root/Players")
			if pl and car.player_index >= 0 and car.player_index < pl.slots.size():
				var d := int(pl.slots[car.player_index].device)
				return [d] if d >= 0 else []
			return []
		var pads := Input.get_connected_joypads()
		return pads if not pads.is_empty() else [0]
