class_name ItemOdds
extends RefCounted
## (Rauel, Nov 18 evening) Item-box odds by place tier, gap to 1st and race
## time (offline races; online keeps the older table in Weapons.roll).
##
## 1. Tier from your place and the field size (by share of the field; in a
##    six-racer race: 1st, 2nd, 3rd, 4th, 5th-6th).
## 2. Your gap to 1st (metres along the route): CLOSE, MID, FAR rows are
##    blended by the gap (FAR is about 250 m: ~8% of a 3 km lap).
## 3. Time gates: the strong items only after 30 s; Triple Top of Doom, Cold
##    Shot and Wrenching It after 20 s.
## 4. Limits: one Drone Attack at a time and 20 s between them; one
##    Spotlight Shy per 25 s; never the same strong item in both slots.
## 5. Pick from what's left (the chances re-spread over it).
## Rauel gave the CLOSE row of every tier and the FAR row of 5th-6th; the
## rest (marked "filled") follow his rules: 2nd favours tops, Spotlight Shy
## and the Drone Attack only in the bottom tier, 3rd/4th shift to catch-up
## items as the gap grows. "A or B" lines are split evenly. Tweak freely:
## each row is a percentage table (it needn't add to exactly 100).

const CLOSE := 15.0
const MID := 120.0
const FAR := 250.0

## Strong items: held back the first 30 s, never in both slots.
const STRONG := ["drone", "sus", "surge", "bee", "spot", "robe", "gold", "hammer"]
const GATE_30 := ["drone", "sus", "surge", "bee", "spot", "robe", "gold"]
const GATE_20 := ["top3", "cold", "wrench"]
const DRONE_GAP := 20.0
const SPOT_GAP := 25.0

static var _last_drone := -1000.0
static var _last_spot := -1000.0

## Tier rows: "close", "mid", "far" (1st place is always "close": no gap).
const TABLE := {
	0: {   # 1st (Rauel)
		"close": {"combs": 69.7, "gum1/balloon": 15.1, "dart": 8.8, "top": 4.2, "slam": 2.2},
	},
	1: {   # 2nd (close: Rauel; mid/far: filled)
		"close": {"top": 36.9, "combs": 15.4, "gum1/balloon": 14.7, "espresso/shield": 11.8, "dart": 10.8,
			"slam": 6.1, "bomb": 3.7, "coffee/tornado/hammer": 0.6},
		"mid": {"top": 34.0, "top3": 6.0, "combs": 10.0, "gum1/balloon": 10.0, "espresso/shield": 14.0, "dart": 8.0,
			"cold": 4.0, "wrench": 3.0, "slam": 4.0, "bomb": 4.0, "coffee/tornado/hammer": 3.0},
		"far": {"top": 30.0, "top3": 10.0, "espresso/shield": 14.0, "espresso3": 6.0, "cold": 6.0, "wrench": 5.0,
			"gum1/balloon": 6.0, "dart": 4.0, "bomb": 6.0, "coffee/tornado/hammer": 7.0, "slam": 2.0, "combs": 4.0},
	},
	2: {   # 3rd (close: Rauel, without the unfinished plant item; mid/far: filled)
		"close": {"espresso/shield": 24.0, "top": 20.9, "dart": 18.3, "gum1/balloon": 15.7, "slam": 8.7, "bomb": 5.2, "gum": 2.8},
		"mid": {"espresso/shield": 22.0, "top": 18.0, "dart": 8.0, "dart3": 8.0, "top3": 6.0, "cold": 5.0, "wrench": 5.0,
			"gum1/balloon": 8.0, "gum": 4.0, "slam": 5.0, "bomb": 5.0, "coffee/tornado/hammer": 4.0, "espresso3": 2.0},
		"far": {"espresso/shield": 14.0, "espresso3": 12.0, "top": 10.0, "top3": 10.0, "dart3": 8.0, "cold": 6.0,
			"wrench": 6.0, "bomb": 6.0, "coffee/tornado/hammer": 8.0, "sus/surge": 8.0, "gold": 6.0, "robe/spring": 6.0},
	},
	3: {   # 4th (close: Rauel; mid/far: filled)
		"close": {"espresso/shield": 57.0, "top": 24.9, "bomb": 6.2, "coffee/tornado/hammer": 6.2, "sus/surge": 5.7},
		"mid": {"espresso/shield": 30.0, "espresso3": 10.0, "top": 14.0, "top3": 8.0, "dart3": 8.0, "cold": 5.0,
			"wrench": 5.0, "bomb": 5.0, "coffee/tornado/hammer": 7.0, "sus/surge": 8.0},
		"far": {"espresso/shield": 10.0, "espresso3": 18.0, "gold": 14.0, "top3": 8.0, "dart3": 6.0, "cold": 4.0,
			"wrench": 4.0, "coffee/tornado/hammer": 8.0, "sus/surge": 16.0, "bee": 6.0, "robe/spring": 6.0},
	},
	4: {   # 5th-6th (close and far: Rauel, without the unfinished eight-item one; mid: filled)
		"close": {"espresso/shield": 100.0},
		"mid": {"espresso/shield": 25.0, "espresso3": 25.0, "gold": 12.0, "sus/surge": 14.0, "bee": 6.0, "drone": 4.0,
			"spot": 2.0, "coffee/tornado/hammer": 6.0, "robe/spring": 6.0},
		"far": {"espresso/shield": 1.1, "espresso3": 16.7, "gold": 22.4, "drone": 5.5, "sus/surge": 27.9, "bee": 12.9,
			"spot": 3.5, "robe/spring": 4.0},
	},
}


## The tier for a place in a field of `total` (by share of the field).
static func tier(place: int, total: int) -> int:
	if place <= 1 or total <= 1:
		return 0
	var share := float(place - 1) / float(total - 1)
	if share <= 0.3:
		return 1
	if share <= 0.5:
		return 2
	if share <= 0.7:
		return 3
	return 4


## The blended chances (item -> %) for a tier and a gap in metres.
static func chances(t: int, gap: float) -> Dictionary:
	var rows: Dictionary = TABLE[t]
	if not rows.has("mid") or gap <= CLOSE:
		return _expand(rows["close"])
	if gap <= MID:
		return _blend(_expand(rows["close"]), _expand(rows["mid"]), (gap - CLOSE) / (MID - CLOSE))
	if gap <= FAR:
		return _blend(_expand(rows["mid"]), _expand(rows["far"]), (gap - MID) / (FAR - MID))
	return _expand(rows["far"])


## "a/b" entries split evenly.
static func _expand(row: Dictionary) -> Dictionary:
	var out := {}
	for k in row:
		var names: PackedStringArray = str(k).split("/")
		for n in names:
			out[n] = float(out.get(n, 0.0)) + float(row[k]) / names.size()
	return out


static func _blend(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var out := {}
	for n in a:
		out[n] = float(a[n]) * (1.0 - k)
	for n in b:
		out[n] = float(out.get(n, 0.0)) + float(b[n]) * k
	return out


## Pick an item for `car` in `place` of `total`.
static func pick(place: int, total: int, car: RCCar) -> String:
	var tree := Engine.get_main_loop() as SceneTree
	var rm := tree.get_first_node_in_group("race_manager") if tree else null
	var gap := 0.0
	var race_t := 999.0
	if rm and car:
		gap = gap_to_leader(rm, car)
		race_t = float(rm.get("race_time")) if rm.get("race_time") != null else 999.0
	var c := chances(tier(place, total), gap)
	_filter(c, car, race_t, tree)
	var sum := 0.0
	for k in c:
		sum += float(c[k])
	if sum <= 0.0:
		return "espresso"
	var r := randf() * sum
	for k in c:
		r -= float(c[k])
		if r <= 0.0:
			_note(k, race_t)
			return k
	return "espresso"


static func gap_to_leader(rm: Node, car: RCCar) -> float:
	var best := -INF
	var mine := 0.0
	for r in rm.get("racers"):
		var p := float(r.get("progress", 0.0))
		best = maxf(best, p)
		if r.car == car:
			mine = p
	return maxf(best - mine, 0.0)


## Time gates, limits, and no strong item twice.
static func _filter(c: Dictionary, car: RCCar, race_t: float, tree: SceneTree) -> void:
	for k in c.keys():
		if race_t < 30.0 and GATE_30.has(k):
			c.erase(k)
		elif race_t < 20.0 and GATE_20.has(k):
			c.erase(k)
		elif STRONG.has(k) and car and (car.item == k or car.item2 == k):
			c.erase(k)
	if c.has("drone"):
		var busy := race_t - _last_drone < DRONE_GAP
		if tree and not tree.get_nodes_in_group("drone_attacks").is_empty():
			busy = true
		if tree:
			for o in Weapons.cars(tree):
				if (o as RCCar).item == "drone" or (o as RCCar).item2 == "drone":
					busy = true
		if busy:
			c.erase("drone")
	if c.has("spot") and race_t - _last_spot < SPOT_GAP:
		c.erase("spot")


static func _note(k: String, race_t: float) -> void:
	if k == "drone":
		_last_drone = race_t
	elif k == "spot":
		_last_spot = race_t


## A new race: forget the limits' clocks.
static func reset() -> void:
	_last_drone = -1000.0
	_last_spot = -1000.0
