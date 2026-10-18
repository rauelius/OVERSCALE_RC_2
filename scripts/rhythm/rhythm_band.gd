class_name RhythmBand
extends Control
## Music Mode's stage (Oct 18, Rauel): a small stage left of the highway,
## over the footage, with three drivers playing guitar as 2D animations,
## reacting to the player. Self-contained: it knows the chart (tempo, notes)
## and is told what happens (hit, miss, boost, the end) by RhythmGame.
##
## Who plays (Rauel, Oct 18): the player's own driver (`lead`) in the
## middle, and two others picked at random from the ones with art
## (RhythmPerformerData, made by tools/rhythm/cut_performers.py). A lead
## without art: three at random. Fewer if fewer have art.
##
## What they do (Rauel's OK'd plan, Oct 18):
##   count-in            walk on from the left (guitar_walk_on)
##   notes coming        strum, the downstroke on the beat (guitar_strum)
##   a pause in the song sway (guitar_idle), also on the beat
##   a miss              one winces (round robin); breaking a streak of 10+:
##                       all three
##   every 10th note     one does a big accent strum (round robin)
##   streak 25 / 50 / 100 / every 100: all three jump (guitar_hype)
##   boost               guitars up (guitar_boost), then a solo while it lasts
##   the end             fist up (guitar_win) or a shrug (guitar_fail),
##                       held on the last frame
## Loops are timed to the song's beat, not a fixed rate: each loop's
## marked hit frames land on beats (or half / quarter beats for fast loops,
## whichever is nearest its drawn speed).

const DATA := preload("res://scripts/rhythm/rhythm_performer_data.gd")
const FLOOR_Y := 575.0
const STAGE_X := Vector2(20.0, 390.0)
## Where each performer stands (x) and how big (the middle one a bit bigger).
const SLOTS := [[205.0, 0.80], [92.0, 0.69], [320.0, 0.69]]
const WALK_TIME := 1.6

var lead := ""
var chart: RhythmChart
var boosting := false
var performers: Array = []   # [{id, tex, meta, x, scale, move, t, hold, walk}]
var _miss_turn := 0
var _accent_turn := 0
var _song_t := 0.0
var _counting := false
var _ended := false
var _note_times := PackedFloat32Array()
var _walk_from := NAN   # song time the walk-on started


static func available() -> Array:
	var out := []
	for id in DATA.DATA:
		if ResourceLoader.exists("res://assets/rhythm/performers/%s.webp" % id):
			out.append(id)
	return out


func setup(c: RhythmChart, lead_id := "", picks: Array = []) -> void:
	chart = c
	lead = lead_id
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_note_times.clear()
	for n in chart.notes:
		_note_times.append(float(n.t))
	var pool := picks.duplicate()
	if pool.is_empty():
		pool = available().filter(func(id): return id != lead)
		pool.shuffle()
		if available().has(lead):
			pool.push_front(lead)   # (slot 0 is the middle)
	performers.clear()
	for i in mini(pool.size(), SLOTS.size()):
		var id := str(pool[i])
		var meta: Dictionary = DATA.DATA[id]
		performers.append({"id": id, "tex": load("res://assets/rhythm/performers/%s.webp" % id), "meta": meta,
			"x": float(SLOTS[i][0]), "scale": float(SLOTS[i][1]), "move": "guitar_idle", "t": 0.0,
			"hold": false, "walk": 0.0, "color": Color(str(meta.get("color", "ffb050")))})
	# (Draw order: the side ones behind the middle one.)
	performers.sort_custom(func(a, b): return a.scale < b.scale)


func ids() -> Array:
	return performers.map(func(p): return p.id)


# ------------------------------------------------------------ events

func count_in() -> void:
	_counting = true
	_walk_from = NAN
	for p in performers:
		p.walk = 0.0
		_set_move(p, "guitar_walk_on")


func on_hit(combo: int) -> void:
	if _ended or performers.is_empty():
		return
	if combo == 25 or combo == 50 or (combo >= 100 and combo % 100 == 0):
		for p in performers:
			_one_shot(p, "guitar_hype")
	elif combo > 0 and combo % 10 == 0:
		var p: Dictionary = performers[_accent_turn % performers.size()]
		_accent_turn += 1
		_one_shot(p, "guitar_accent")


func on_miss(lost_streak: int) -> void:
	if _ended or performers.is_empty():
		return
	if lost_streak >= 10:
		for p in performers:
			_one_shot(p, "guitar_miss")
	else:
		var p: Dictionary = performers[_miss_turn % performers.size()]
		_miss_turn += 1
		if p.move != "guitar_miss":
			_one_shot(p, "guitar_miss")


func on_boost() -> void:
	boosting = true
	for p in performers:
		_one_shot(p, "guitar_boost")


func finish(won: bool) -> void:
	_ended = true
	for p in performers:
		_set_move(p, "guitar_win" if won else "guitar_fail")
		p.hold = true


# ------------------------------------------------------------ playing

func update(song_t: float, delta: float, boost_on: bool) -> void:
	_song_t = song_t
	boosting = boost_on
	var started := chart != null and song_t >= chart.first_beat - 0.05 and song_t > 0.0
	if _counting and started:
		_counting = false
	if _counting and is_nan(_walk_from):
		_walk_from = song_t
	# (The walk-on runs on the song's clock, so they're in place for the
	# first note however the count-in went.)
	var walk := clampf((song_t - _walk_from) / WALK_TIME, 0.0, 1.0) if not is_nan(_walk_from) else 1.0
	for p in performers:
		p.walk = walk if not started else 1.0
		p.t += delta
		var m: Dictionary = p.meta.moves[p.move]
		if p.hold:
			continue
		if not bool(m.loop):
			# A one-shot plays at its own speed, then back to the base move.
			if p.t * float(m.fps) >= float(m.frames):
				if p.move == "guitar_boost" and boosting:
					_set_move(p, "guitar_solo")
				else:
					_set_move(p, _base_move())
		elif p.move != _base_move() and not (p.move == "guitar_walk_on" and p.walk < 1.0):
			_set_move(p, _base_move())
	queue_redraw()


func _base_move() -> String:
	if _counting:
		return "guitar_walk_on"
	if boosting:
		return "guitar_solo"
	return "guitar_strum" if _notes_near(_song_t) else "guitar_idle"


## Notes being played around now: one just gone or one coming within a beat.
func _notes_near(t: float) -> bool:
	if _note_times.is_empty():
		return false
	var beat := 60.0 / maxf(chart.bpm, 1.0)
	var i := _note_times.bsearch(t - 1.5 * beat)
	return i < _note_times.size() and _note_times[i] <= t + 1.0 * beat


func _set_move(p: Dictionary, move: String) -> void:
	p.move = move
	p.t = 0.0
	p.hold = false


func _one_shot(p: Dictionary, move: String) -> void:
	if p.hold:
		return
	_set_move(p, move)


## The frame to show: one-shots by their own clock; loops by the beat.
func frame_of(p: Dictionary) -> int:
	var m: Dictionary = p.meta.moves[p.move]
	var n := int(m.frames)
	if not bool(m.loop) or p.move == "guitar_walk_on":
		var f := int(p.t * float(m.fps))
		return clampi(f, 0, n - 1) if not bool(m.loop) else f % n
	var hits: Array = m.hits
	var k := maxi(hits.size(), 1)
	var per_hit := float(n) / float(k)                 # frames between hits
	var beat := 60.0 / maxf(chart.bpm, 1.0)
	# One hit per quarter, half, whole or two beats: whichever plays the
	# frames closest to their drawn speed.
	var best := 1.0
	var best_err := INF
	for sub in [0.25, 0.5, 1.0, 2.0]:
		var fps: float = per_hit / (float(sub) * beat)
		var err := absf(log(fps / float(m.fps)))
		if err < best_err:
			best_err = err
			best = sub
	var b := (_song_t - chart.first_beat) / (best * beat)   # hits since the first beat
	# Between two hits, step through the frames between them (hits needn't
	# be evenly spaced: a quick downstroke, a slower lift).
	var j := posmod(int(floor(b)), k)
	var h := int(hits[j]) if not hits.is_empty() else 0
	var nxt := int(hits[(j + 1) % k]) if not hits.is_empty() else n
	var gap := posmod(nxt - h, n) if k > 1 else n
	if gap == 0:
		gap = n
	return posmod(h + int(floor((b - floor(b)) * gap)), n)


# ------------------------------------------------------------ drawing

func _draw() -> void:
	if performers.is_empty():
		return
	_draw_stage()
	for p in performers:
		var m: Dictionary = p.meta.moves[p.move]
		var cell: Array = p.meta.cell
		var anchor: Array = p.meta.anchor
		var f := frame_of(p)
		var src := Rect2(f * float(cell[0]), int(m.row) * float(cell[1]), float(cell[0]), float(cell[1]))
		var s: float = p.scale
		var x: float = p.x
		if p.walk < 1.0:
			x = lerpf(-120.0, p.x, ease(p.walk, -1.6))
		var dst := Rect2(x - float(anchor[0]) * s, FLOOR_Y - float(anchor[1]) * s, float(cell[0]) * s, float(cell[1]) * s)
		# A soft shadow under their feet.
		draw_set_transform(Vector2(x, FLOOR_Y + 2.0), 0.0, Vector2(1.0, 0.22))
		draw_circle(Vector2.ZERO, 46.0 * s, Color(0, 0, 0, 0.35))
		draw_set_transform(Vector2.ZERO)
		draw_texture_rect_region(p.tex, dst, src)


func _draw_stage() -> void:
	var x0 := STAGE_X.x
	var x1 := STAGE_X.y
	var y := FLOOR_Y
	# A dim backing so the band reads over the footage (not a box: it fades).
	for i in 6:
		var g := float(i) / 6.0
		draw_rect(Rect2(x0 - 10 + i * 4, y - 300 + i * 10, x1 - x0 + 20 - i * 8, 330 - i * 14), Color(0, 0, 0, 0.07))
	# The light rig.
	draw_rect(Rect2(x0 - 6, y - 268, x1 - x0 + 12, 8), Color(0.16, 0.16, 0.19, 0.95))
	for k in 4:
		var lx := x0 + 20 + k * (x1 - x0 - 40) / 3.0
		draw_rect(Rect2(lx - 2, y - 262, 4, 8), Color(0.2, 0.2, 0.22))
		draw_circle(Vector2(lx, y - 252), 8.0, Color(1.0, 0.86, 0.62, 0.95))
	# Amps at the back corners.
	for ax in [x0 + 4.0, x1 - 44.0]:
		draw_rect(Rect2(ax, y - 46, 40, 46), Color(0.09, 0.09, 0.1, 0.96))
		draw_rect(Rect2(ax, y - 46, 40, 46), Color(0.35, 0.35, 0.38), false, 1.5)
		draw_circle(Vector2(ax + 20, y - 22), 13.0, Color(0.05, 0.05, 0.06))
		draw_circle(Vector2(ax + 20, y - 22), 5.0, Color(0.2, 0.2, 0.22))
	# The platform: a front edge lit orange.
	var top := PackedVector2Array([Vector2(x0, y), Vector2(x1, y), Vector2(x1 - 14, y + 26), Vector2(x0 + 14, y + 26)])
	draw_colored_polygon(top, Color(0.12, 0.085, 0.075, 0.95))
	draw_line(Vector2(x0, y), Vector2(x1, y), Color(1.0, 0.6, 0.25), 3.0)
