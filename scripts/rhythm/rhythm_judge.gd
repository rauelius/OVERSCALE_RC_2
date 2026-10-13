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

const PERFECT_WINDOW := 0.045
const GREAT_WINDOW := 0.09
const GOOD_WINDOW := 0.135
const POINTS := [0, 300, 200, 100, 0]
const MAX_MULTIPLIER := 4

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

var _lane_notes: Array[PackedInt32Array] = []
var _lane_next := PackedInt32Array()


func _init(chart_notes: Array[Dictionary], from_time := -INF) -> void:
	notes = chart_notes
	states.resize(notes.size())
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


func multiplier() -> int:
	return mini(1 + combo / 10, MAX_MULTIPLIER)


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
		_hit(i, grade)
		_lane_next[lane] += 1
		return {"index": i, "lane": lane, "grade": GRADE_NAMES[grade], "dt": dt}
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


func _hit(i: int, grade: int) -> void:
	states[i] = grade
	score += POINTS[grade] * multiplier()
	_base_points += POINTS[grade]
	combo += 1
	max_combo = maxi(max_combo, combo)
	counts[GRADE_NAMES[grade]] += 1
	judged += 1


func _miss(i: int) -> void:
	states[i] = MISS
	combo = 0
	counts.miss += 1
	judged += 1
