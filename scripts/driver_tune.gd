class_name DriverTune
extends RefCounted
## A driver is the car's personality (Rauel's roster matrix): their four
## stats tune whatever car they're in, and the car's hidden class (light /
## medium / heavy) changes the feel on top. "Noticeable but fair": a 7-8 in
## a stat drives like the cars always have; each point away moves it a bit.
##
##   Control  grip and steering response            about +-12% over the roster
##   Drift    how readily it rotates and slides, and how fast drifting fills boost
##   Boost    boost push, meter fill and the drift kick
##   Speed    top speed                              about +-4%
##
## A few drivers' "signature bias" adds one small extra (see SIGNATURE).
## Tune the numbers here; the AI racers get exactly the same treatment.

const MID := 7.5

## class -> multipliers (and "mass" for car-to-car shoves).
const CLASS_FEEL := {
	"light": {"acceleration": 1.08, "steer_speed": 1.05, "max_speed": 0.99, "mass": 0.8, "spin_time": 1.05},
	"medium": {},
	"heavy": {"acceleration": 0.9, "steer_speed": 0.94, "grip": 1.04, "max_speed": 1.01, "mass": 1.3, "spin_time": 0.9},
	# (Oct 29) Rauel's classes for his new cars: in between, past heavy, and
	# "Perfect" (best at everything). Starting values for playtests.
	"medium_light": {"acceleration": 1.04, "steer_speed": 1.025, "max_speed": 0.995, "mass": 0.9, "spin_time": 1.025},
	"medium_heavy": {"acceleration": 0.95, "steer_speed": 0.97, "grip": 1.02, "max_speed": 1.005, "mass": 1.15, "spin_time": 0.95},
	"heavy_plus": {"acceleration": 0.85, "steer_speed": 0.91, "grip": 1.06, "max_speed": 1.015, "mass": 1.5, "spin_time": 0.85},
	"perfect": {"acceleration": 1.05, "steer_speed": 1.04, "grip": 1.04, "max_speed": 1.01, "mass": 1.1, "spin_time": 0.9},
}

## driver id -> extra multipliers for their signature bias.
const SIGNATURE := {
	"anthony": {"acceleration": 1.05},           # precision acceleration
	"olivia": {"steer_speed": 1.04},             # ultra-precise steering
	"samantha": {},                              # all-round consistency
	"tyrone": {"drift_grip": 1.12},              # natural drift recovery (the slide catches itself)
	"tabitha": {"mass": 1.15},                   # line holding
	"casandra": {"pad_boost_time": 1.15},        # short burst power
	"chase": {"spin_time": 0.8, "respawn_speed": 1.2},   # comeback handling
	"amelia": {"spin_time": 0.85},               # fast recovery
	"vincenzo": {"draft_bonus": 1.2},            # front-running momentum
	"snakes": {"slip_time": 0.7},                # item / route trickery
	"wilson": {"boost_drain_rate": 0.85},        # boost efficiency
	"noah": {"mass": 1.2},                       # contact stability
	"winona": {"drift_charge_rate": 1.12},       # chains drifts into boosts (Nov 3)
	"mr_e": {"pad_boost_meter": 1.3},            # boost pads charge more (Nov 5)
	"grey": {"spin_time": 0.8},                  # steady under hits: shorter spins, keeps more speed (Nov 5)
}


## Tune `car` (an RCCar, before it races) for `driver` (a Roster entry).
## The car's class comes from car.car_class (Garage.apply sets it).
static func apply(car: Node, driver: Dictionary) -> void:
	if driver.is_empty():
		return
	var c := float(driver.get("control", MID)) - MID
	var d := float(driver.get("drift", MID)) - MID
	var b := float(driver.get("boost", MID)) - MID
	var s := float(driver.get("speed", MID)) - MID
	var m := {
		"grip": 1.0 + 0.04 * c,
		"steer_speed": 1.0 + 0.03 * c,
		"drift_steer_multiplier": 1.0 + 0.035 * d,
		"drift_grip": 1.0 - 0.035 * d,
		"drift_charge_rate": 1.0 + 0.05 * d,
		"boost_acceleration": 1.0 + 0.06 * b,
		"drift_kick": 1.0 + 0.06 * b,
		"ring_boost_meter": 1.0 + 0.04 * b,
		"max_speed": 1.0 + 0.014 * s,
		"boost_speed": 1.0 + 0.012 * s + 0.007 * b,
	}
	var cls: String = str(car.get("car_class")) if car.get("car_class") != null else "medium"
	for table in [CLASS_FEEL.get(cls, {}), SIGNATURE.get(str(driver.get("id", "")), {})]:
		for k in table:
			m[k] = float(m.get(k, 1.0)) * float(table[k])
	for k in m:
		var base = car.get(k)
		if base == null:
			continue
		car.set(k, float(base) * float(m[k]))


## One line for the HUD / tests: what the tune did to the headline numbers.
static func describe(car: Node) -> String:
	return "top %.1f boost %.1f grip %.1f steer %.2f drift %.2f mass %.2f" % [
		car.get("max_speed"), car.get("boost_speed"), car.get("grip"), car.get("steer_speed"),
		car.get("drift_steer_multiplier"), car.get("mass")]
