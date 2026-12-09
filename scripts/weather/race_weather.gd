class_name RaceWeather
extends RefCounted
## STAND-IN (Dec 8, 2026, Rauel: "No weather yet: stand-in, never raining").
## RC 2 has no weather job yet (RaceWeather, RaceConditions, rain, wet roads).
## The Group 1 effects (SurfaceFx's water streaks, mud on dirt in the rain,
## washing, and the drops on the camera) ask these two questions; here the
## answers are "no rain, nobody under a roof", so those parts stay dormant in
## a real race.
##
## The weather job REPLACES THIS FILE with Overscale RC's real one
## (scripts/weather/race_weather.gd in rauelius/pocket-racing), which has the
## same two static functions, and puts the camera-drop hook (LensDrops, in
## its `_find_cams`) back where it belongs.

## Tests only: pretend it is raining. Never set in the game itself.
static var test_rain := false
## The real RaceWeather node of the race (null here: there is none yet).
## LensDrops looks at it, so with no weather the drops never appear.
static var current: RaceWeather = null
## Phones (the real one sets this); LensDrops asks.
var _phone := false


## Is it raining in this race?
static func raining() -> bool:
	return test_rain


## Is this car under a roof (no wind, no spray)?
static func sheltered(_c: RCCar) -> bool:
	return false
