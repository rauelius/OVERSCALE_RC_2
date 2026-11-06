class_name RhythmJudge
extends RefCounted
## Timing windows, score and combo for one play of a chart. Pure logic (no
## nodes), so tools/rhythm/rhythm_test.gd can check it headless.
##
## A press judges the earliest unplayed note in its lane:
##   within 45 ms  PERFECT  300
##   within 90 ms  GREAT    200
##   within 135 ms GOOD     100
## A note nobody hits by 135 ms after its time is a MISS and breaks the
## combo. Pressing with no note near is free (no penalty) for now; that's a
## feel choice to try with a controller.
## Points are multiplied by 1 + combo / 10 (x1 to x4, before the hit counts).
##
## Boost (Rauel, Oct 16): the chart's boost phrases (RhythmChart.boost). Hit
## every note in a phrase and the boost meter fills by a quarter. With the
## meter at half or more, RT (or L) sets it off: the multiplier doubles
## (up to x8) while the meter drains, half a meter every 16 beats. Phrases
## completed while boosting top it up.

const PERFECT_WINDOW := 0.045
const GREAT_WINDOW := 0.09
const GOOD_WINDOW := 0.135
const POINTS := [0, 300, 200, 100, 0]
const MAX_MULTIPLIER := 4
const BOOST_PER_PHRASE := 0.25
## (Nov 6, Rauel: "every level should be boostable") Usable from the first
## quarter (one boost phrase); each quarter is a level, 1-4.
const BOOST_MIN := 0.25
const BOOST_BEATS_PER_HALF := 16.0

enum { PENDING, PERFECT, GREAT, GOOD, MISS, SKIPPED }
const GRADE_NAMES: Array[String] = ["", "perfect", "great", "good", "miss", ""]

var notes: Array[Dictionary]
## One per note: PENDING, PERFECT ... MISS, or SKIPPED (before a mid-song start).
var states := PackedByteArray()
var score := 0
var combo := 0
var max_combo := 0
var counts := {"perfect": 0, "great": 0, "good": 0, "miss": 0}
var total := 0
var judged := 0
var _base_points := 0

## 0..1. Usable from BOOST_MIN.
var boost_meter := 0.0
var boost_active := false
## Per note: its boost phrase (index into phrases) or -1.
var note_phrase := PackedInt32Array()
## Per phrase: 0 = in play, 1 = done (meter filled), 2 = broken by a miss.
var phrase_state := PackedByteArray()
var phrases_done := 0
var _phrase_left := PackedInt32Array()
var _boost_drain := 0.5 / 8.0   # meter per second; set from the tempo
var _boost_last_t := NAN

var _lane_notes: Array[PackedInt32Array] = []
var _lane_next := PackedInt32Array()


func _init(chart_notes: Array[Dictionary], from_time := -INF, boost_phrases: Array = [], bpm := 0.0) -> void:
	notes = chart_notes
	states.resize(notes.size())
	note_phrase.resize(notes.size())
	note_phrase.fill(-1)
	phrase_state.resize(boost_phrases.size())
	_phrase_left.resize(boost_phrases.size())
	if bpm > 0.0:
		_boost_drain = 0.5 / (BOOST_BEATS_PER_HALF * 60.0 / bpm)
	for lane in RhythmChart.LANES:
		_lane_notes.append(PackedInt32Array())
	_lane_next.resize(RhythmChart.LANES)
	for i in notes.size():
		if float(notes[i].t) < from_time:
			states[i] = SKIPPED
			continue
		states[i] = PENDING
		total += 1
		_lane_notes[int(notes[i].lane)].append(i)
	# Which notes belong to which boost phrase (phrases are sorted, as are notes).
	var p := 0
	for i in notes.size():
		var t := float(notes[i].t)
		while p < boost_phrases.size() and t > float(boost_phrases[p][1]):
			p += 1
		if p >= boost_phrases.size():
			break
		if t >= float(boost_phrases[p][0]):
			note_phrase[i] = p
			_phrase_left[p] += 1
			if states[i] == SKIPPED:
				phrase_state[p] = 2
	for k in phrase_state.size():
		if _phrase_left[k] == 0:
			phrase_state[k] = 2


## Is this note part of a boost phrase that can still be completed?
func is_boost_note(i: int) -> bool:
	var p := note_phrase[i]
	return p >= 0 and phrase_state[p] == 0


## The combo multiplier, x1-x4 (before boost).
func base_multiplier() -> int:
	return mini(1 + combo / 10, MAX_MULTIPLIER)


## What points are multiplied by now: x1-x4, doubled while boosting.
func multiplier() -> int:
	return base_multiplier() * (2 if boost_active else 1)


func can_boost() -> bool:
	return not boost_active and boost_meter >= BOOST_MIN - 0.0001


## The boost level the meter is at: 1 per quarter (0 under a quarter). In a
## Music Battle it's the attack's strength.
func boost_level() -> int:
	return clampi(int(floor(boost_meter * 4.0 + 0.0001)), 0, 4)


## Set off the boost (RT / L). Returns false if the meter's under a quarter.
func activate_boost(t: float) -> bool:
	if not can_boost():
		return false
	boost_active = true
	_boost_last_t = t
	return true


## Drains the meter while boosting; call every frame with the song time.
## Returns true on the frame the boost runs out.
func update_boost(t: float) -> bool:
	if not boost_active:
		return false
	if is_nan(_boost_last_t):
		_boost_last_t = t
	var dt := maxf(t - _boost_last_t, 0.0)
	_boost_last_t = t
	boost_meter = maxf(boost_meter - dt * _boost_drain, 0.0)
	if boost_meter <= 0.0:
		boost_active = false
		return true
	return false


## Judge a press of `lane` at song time `t`. Returns {} if no note is near,
## else {"index", "lane", "grade", "dt"} (dt < 0: early).
func press(lane: int, t: float) -> Dictionary:
	var list := _lane_notes[lane]
	while _lane_next[lane] < list.size():
		var i := list[_lane_next[lane]]
		if states[i] != PENDING:
			_lane_next[lane] += 1
			continue
		var dt := t - float(notes[i].t)
		if dt < -GOOD_WINDOW:
			return {}
		if dt > GOOD_WINDOW:
			_miss(i)
			_lane_next[lane] += 1
			continue
		var ad := absf(dt)
		var grade := PERFECT if ad <= PERFECT_WINDOW else (GREAT if ad <= GREAT_WINDOW else GOOD)
		var gained := _hit(i, grade)
		_lane_next[lane] += 1
		return {"index": i, "lane": lane, "grade": GRADE_NAMES[grade], "dt": dt, "boost_gained": gained}
	return {}


## Marks every note that's now too late as missed; returns their indices.
func update(t: float) -> PackedInt32Array:
	var missed := PackedInt32Array()
	for lane in RhythmChart.LANES:
		var list := _lane_notes[lane]
		while _lane_next[lane] < list.size():
			var i := list[_lane_next[lane]]
			if states[i] != PENDING:
				_lane_next[lane] += 1
			elif t - float(notes[i].t) > GOOD_WINDOW:
				_miss(i)
				missed.append(i)
				_lane_next[lane] += 1
			else:
				break
	return missed


func done() -> bool:
	return judged >= total


## 0-100: points earned without the combo multiplier, against all PERFECTs.
func accuracy() -> float:
	return 100.0 * _base_points / (POINTS[PERFECT] * total) if total > 0 else 0.0


func rank() -> String:
	var a := accuracy()
	if counts.miss == 0 and total > 0 and a >= 95.0:
		return "S"
	if a >= 90.0:
		return "A"
	if a >= 80.0:
		return "B"
	if a >= 65.0:
		return "C"
	return "D"


## Returns true if this hit completed a boost phrase.
func _hit(i: int, grade: int) -> bool:
	states[i] = grade
	score += POINTS[grade] * multiplier()
	_base_points += POINTS[grade]
	combo += 1
	max_combo = maxi(max_combo, combo)
	counts[GRADE_NAMES[grade]] += 1
	judged += 1
	var p := note_phrase[i]
	if p >= 0 and phrase_state[p] == 0:
		_phrase_left[p] -= 1
		if _phrase_left[p] <= 0:
			phrase_state[p] = 1
			phrases_done += 1
			boost_meter = minf(boost_meter + BOOST_PER_PHRASE, 1.0)
			return true
	return false


func _miss(i: int) -> void:
	states[i] = MISS
	combo = 0
	var p := note_phrase[i]
	if p >= 0 and phrase_state[p] == 0:
		phrase_state[p] = 2
	counts.miss += 1
	judged += 1
