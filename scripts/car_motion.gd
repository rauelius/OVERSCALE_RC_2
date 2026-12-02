class_name CarMotion
extends RefCounted
## (Dec 2, Rauel's "Vehicle physics, suspension dynamics & replay realism"
## document, his 40 answers) The cars' looks-only motion, take two: springs
## tuned per car class, the body reacting to the car's real acceleration,
## each wheel over its own bumps, per-corner landings, hits, boosts, rails,
## spin-outs, tire squash and flex, camber, wheelspin, the body's ground tilt
## from all four wheels, and replays that rebuild all of it from the recorded
## path (smooth curves through the saved points).
##
## LOOKS ONLY: the car's collision, handling and every gameplay number stay
## exactly as they were.
##
## One switch turns it all off (the cars then look exactly as they did on
## Dec 1): tuning.cfg next to the game,
##   [car_motion]
##   enabled = false
## No file, or no line: on.

const SECTION := "car_motion"

static var _on := true
static var _read_ms := -100000


## Whether the new motion is on (tuning.cfg, read at most every 2 seconds).
static func enabled() -> bool:
	var now := Time.get_ticks_msec()
	if now - _read_ms > 2000:
		_read_ms = now
		var cfg := ConfigFile.new()
		_on = true
		if cfg.load(PanBackground.tuning_path()) == OK:
			_on = bool(cfg.get_value(SECTION, "enabled", true))
	return _on


## Tire squash and flex: not on phones' Entry and Phone-Class levels (Rauel,
## Dec 2 Q15). Everywhere else, yes.
static func tire_flex_allowed() -> bool:
	if not OS.has_feature("android"):
		return true
	var tree := Engine.get_main_loop() as SceneTree
	var S := tree.root.get_node_or_null("/root/Settings") if tree else null
	if S == null:
		return false
	return not (bool(S.call("entry")) or str(S.get("quality")) == "phone")


## The document's section 14 profiles, at the showy end of each range (Rauel,
## Dec 2 Q14). Travel is the body's up/down room as a fraction of the wheel's
## diameter; hz and zeta are the springs' frequency and damping ratio (the
## low end of each range: the most bounce); roll/pitch in degrees; squash and
## flex as fractions of the tire's radius.
const PROFILES := {
	"road":  {"travel": 0.07, "hz": 6.0, "zeta": 0.65, "roll": 5.0,  "accel_pitch": 3.0, "brake_pitch": 4.0, "squash": 0.05, "flex": 0.06},
	"buggy": {"travel": 0.12, "hz": 4.0, "zeta": 0.55, "roll": 8.0,  "accel_pitch": 5.0, "brake_pitch": 6.0, "squash": 0.07, "flex": 0.09},
	"truck": {"travel": 0.18, "hz": 3.0, "zeta": 0.45, "roll": 12.0, "accel_pitch": 7.0, "brake_pitch": 9.0, "squash": 0.10, "flex": 0.12},
}


## A car class's profile (Q13: the in-between classes blend; Q16: the
## Finale's real car is a road racer).
static func profile(car_class: String) -> Dictionary:
	match car_class:
		"light", "real":
			return PROFILES["road"]
		"medium", "perfect":
			return PROFILES["buggy"]
		"heavy":
			return PROFILES["truck"]
		"medium_light":
			return _blend(PROFILES["road"], PROFILES["buggy"], 0.5)
		"medium_heavy":
			return _blend(PROFILES["buggy"], PROFILES["truck"], 0.5)
		"heavy_plus":
			return _blend(PROFILES["buggy"], PROFILES["truck"], 1.25)   # (a bit past heavy)
	return PROFILES["buggy"]


static func _blend(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	var out := {}
	for k in a:
		out[k] = lerpf(float(a[k]), float(b[k]), t)
	# (Past the truck end, the frequency and damping don't drop further.)
	out.hz = maxf(float(out.hz), 2.6)
	out.zeta = maxf(float(out.zeta), 0.4)
	return out


## Rough ground (Q17: the loose and rough surfaces): [bump height in tire
## radii, bump spacing in world units]. Anything not listed is smooth.
const BUMPS := {
	"sand": [0.06, 0.25], "wood": [0.07, 0.18], "soft_sand": [0.05, 0.30], "wet_sand": [0.04, 0.30],
	"mud": [0.06, 0.35], "thick_mud": [0.07, 0.40], "snow": [0.05, 0.30], "powder": [0.04, 0.30],
	"leaf": [0.04, 0.20], "dust": [0.04, 0.25], "carpet": [0.025, 0.12],
}

## Soft ground (Q18): how far the tires sink, in tire radii. Looks only.
const SINK := {"soft_sand": 0.08, "mud": 0.07, "thick_mud": 0.12, "snow": 0.08, "powder": 0.06}


## A bump field that depends only on where you are (the same bumps every
## time you drive over the same spot, in a race and in its replay), -1..1.
static func bump_noise(p: Vector3, spacing: float) -> float:
	var k := TAU / maxf(spacing, 0.01)
	var a := sin(p.x * k + sin(p.z * k * 0.61) * 1.7)
	var b := sin(p.z * k * 1.13 + p.x * k * 0.37 + 1.3)
	var c := sin((p.x - p.z) * k * 0.71 + 2.1)
	return (a * 0.45 + b * 0.35 + c * 0.2)
