class_name SocField
extends RefCounted
## The one shared Soc-Car field (Rauel's Soc-Car design doc, "Standard arena
## layout"): every arena uses this geometry and pickup plan, only the
## surroundings change. The doc's 5.00 x 4.20 x 1.10 m tabletop (from the
## source's 50 x 42 x 11) is scaled here to our car's speed: about three
## seconds end to end flat out, two boosting. X runs along the length
## (goals at each end), Z across, Y up; the centre of the floor is 0.

const L := 100.0          # end wall to end wall
const W := 84.0           # side wall to side wall
const H := 24.0           # floor to ceiling
const CORNER := 12.0      # rounded corners (plan radius)
const FILLET := 5.0       # the smooth floor-to-wall curve
const TOP_FILLET := 4.0   # wall to ceiling
const GOAL_W := 24.0      # goal mouth
const GOAL_H := 9.0
const GOAL_D := 10.0      # how deep the goal goes past the end wall

## Pads: [x, z, full?]. Four full in the corners, ten small along the
## lanes, mirrored.
static func pads() -> Array:
	var out: Array = []
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			out.append([sx * 42.0, sz * 29.0, true])
			out.append([sx * 26.0, sz * 21.0, false])
	for x: float in [-11.0, 0.0, 11.0]:
		for sz: float in [-1.0, 1.0]:
			out.append([x, sz * 21.0, false])
	return out


## Kickoff lanes for a team (0 = blue, defends -X; 1 = orange, defends +X).
static func lanes(team: int) -> Array[Vector3]:
	var x := -36.0 if team == 0 else 36.0
	return [Vector3(x, 0.6, 0.0), Vector3(x, 0.6, -12.0), Vector3(x, 0.6, 12.0)]


## Which lanes a team of n uses (symmetric picks).
static func lane_order(n: int) -> Array[int]:
	if n == 1:
		return [0]
	if n == 2:
		return [1, 2]
	return [0, 1, 2]


## The centre of the goal a team defends (on the goal line).
static func own_goal(team: int) -> Vector3:
	return Vector3(-L * 0.5 if team == 0 else L * 0.5, 0, 0)
