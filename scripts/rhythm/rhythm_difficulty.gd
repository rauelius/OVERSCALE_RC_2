class_name RhythmDifficulty
extends RefCounted
## Music Mode's three difficulties (Rauel, Oct 17, 2026), made from each
## song's one chart until hand-made ones exist:
## - Easy: three lanes (the left two lanes on the first button, the middle
##   on the second, the right two on the third), no chords, at least
##   EASY_GAP seconds between notes.
## - Normal: the chart as it is.
## - Hard: the chart plus a note halfway between two notes about a beat or
##   two apart (the off-beats), at every other such gap, in a lane next to
##   them, never both of theirs.
## Measured over all 56 charts (Oct 17): Easy keeps about 57% of the notes,
## Hard has about 1.3 times as many.
## Deterministic: a song always gets the same Easy and Hard.
## A chart with its own "difficulty" other than "normal" (a hand-made Easy
## or Hard, later) is used as it is.

const LEVELS: Array[String] = ["easy", "normal", "hard"]
const NAMES := {"easy": "Easy", "normal": "Normal", "hard": "Hard"}
const EASY_LANES := [0, 0, 1, 2, 2]
const EASY_GAP := 0.5
## Hard never goes past this many notes a second over any second.
const HARD_MAX_RATE := 9.0


static func make(c: RhythmChart, level: String) -> RhythmChart:
	if c == null or level == "normal" or not level in LEVELS or c.difficulty != "normal":
		return c
	var out := RhythmChart.new()
	out.song = c.song
	out.title = c.title
	out.difficulty = level
	out.bpm = c.bpm
	out.first_beat = c.first_beat
	out.source = c.source
	out.path = c.path
	out.notes = _easy(c.notes) if level == "easy" else _hard(c.notes, c.bpm)
	if c.boost_auto:
		out.auto_boost()
	else:
		out.boost = c.boost.duplicate(true)
	return out


static func _easy(notes: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var last := -INF
	for n in notes:
		var t := float(n.t)
		if t - last < EASY_GAP:
			continue
		out.append({"t": t, "lane": EASY_LANES[clampi(int(n.lane), 0, 4)]})
		last = t
	return out


static func _hard(notes: Array[Dictionary], bpm: float) -> Array[Dictionary]:
	var beat := 60.0 / bpm if bpm > 0.0 else 0.5
	while beat < 0.3:
		beat *= 2.0
	while beat > 0.75:
		beat *= 0.5
	var out: Array[Dictionary] = []
	var gaps := 0
	for i in notes.size():
		var a: Dictionary = notes[i]
		out.append({"t": float(a.t), "lane": int(a.lane)})
		if i + 1 >= notes.size():
			continue
		var b: Dictionary = notes[i + 1]
		var gap := float(b.t) - float(a.t)
		if gap < beat * 0.9 or gap > beat * 2.1:
			continue
		gaps += 1
		if gaps % 2 == 0:
			continue
		var t := float(a.t) + gap * 0.5
		if _count_near(out, notes, i, t) >= HARD_MAX_RATE:
			continue
		out.append({"t": t, "lane": _between(int(a.lane), int(b.lane), i)})
	out.sort_custom(func(x, y): return float(x.t) < float(y.t))
	return out


## A lane next to `la` (toward `lb`), never `la` or `lb`.
static func _between(la: int, lb: int, i: int) -> int:
	var step := 1 if lb > la else (-1 if lb < la else (1 if i % 2 == 0 else -1))
	for d in [step, -step, step * 2, -step * 2]:
		var l: int = la + d
		if l >= 0 and l <= 4 and l != la and l != lb:
			return l
	return (la + 2) % 5


## Notes within half a second either side of `t` (the new ones so far and
## the chart's ahead).
static func _count_near(out: Array[Dictionary], notes: Array[Dictionary], i: int, t: float) -> int:
	var n := 0
	for k in range(out.size() - 1, -1, -1):
		if float(out[k].t) < t - 0.5:
			break
		n += 1
	for k in range(i + 1, notes.size()):
		if float(notes[k].t) > t + 0.5:
			break
		n += 1
	return n


## Stars (Rauel, Oct 17): 1 for finishing, 2 / 3 / 4 / 5 at 50 / 70 / 85 /
## 95% accuracy. `accuracy` is a percentage (RhythmJudge.accuracy()).
static func stars(accuracy: float) -> int:
	if accuracy >= 95.0:
		return 5
	if accuracy >= 85.0:
		return 4
	if accuracy >= 70.0:
		return 3
	if accuracy >= 50.0:
		return 2
	return 1
