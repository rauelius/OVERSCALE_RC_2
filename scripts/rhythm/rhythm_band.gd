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
## The stage art (Rauel's GPT stage, Oct 18), drawn at STAGE_SCALE with its
## top-left at STAGE_POS; the performers stand on FLOOR_Y. LIGHTS: where the
## truss's four clamps are in the art (pixels).
const STAGE_TEX := "res://assets/rhythm/stage/stage.webp"
## The curtain behind the band (Rauel's GPT backdrop), inside the truss.
const BACKDROP_TEX := "res://assets/rhythm/stage/backdrop.webp"
## The stage lights (Rauel's GPT lights): 4 x 2 cells of LIGHT_CELL, the
## pivot at the top middle of each, plain grey on top, coloured below (shown
## while boosting). LIGHT_SCALE: their size on screen; LENS: the lens's
## distance from the pivot in a cell.
const LIGHTS_TEX := "res://assets/rhythm/stage/lights.webp"
const LIGHT_CELL := Vector2(140, 196)
const LIGHT_SCALE := 0.255
const LENS := 174.0
const STAGE_SCALE := 0.31
const STAGE_POS := Vector2(8.0, 306.0)
const FLOOR_Y := 548.0
const LIGHTS := [Vector2(370, 186), Vector2(650, 186), Vector2(905, 186), Vector2(1170, 186)]
## (The backing behind the band, in the art's pixels: inside the truss.)
const BACKING := Rect2(140, 140, 1256, 600)
## Where each performer stands (x) and how big (the middle one a bit bigger).
const SLOTS := [[246.0, 0.70], [148.0, 0.62], [344.0, 0.62]]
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
var _stage: Texture2D
var _backdrop: Texture2D
var _lights: Texture2D
## The light show (Rauel, Oct 18): the four lights sway and shake on the
## beat in the performers' colours; on boost they spin, the beams go
## rainbow and sparkles fall. Drawn additively over the band (_fx).
var _fx: Control
var _sparkles: CPUParticles2D
var _light_angle := [0.0, 0.0, 0.0, 0.0]
var _spin := 0.0          # 0 = swaying, 1 = spinning (eases between)
var _kick := 0.0          # the beat's shake, decays
var _flash := 0.0         # the boost's opening flash
var _last_beat := -1
var _was_boosting := false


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
	_stage = load(STAGE_TEX) if ResourceLoader.exists(STAGE_TEX) else null
	_backdrop = load(BACKDROP_TEX) if ResourceLoader.exists(BACKDROP_TEX) else null
	_lights = load(LIGHTS_TEX) if ResourceLoader.exists(LIGHTS_TEX) else null
	if _fx == null:
		_fx = Control.new()
		_fx.name = "LightShow"
		_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		var add := CanvasItemMaterial.new()
		add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_fx.material = add
		_fx.draw.connect(_draw_fx)
		add_child(_fx)
		_sparkles = _make_sparkles()
		_fx.add_child(_sparkles)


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
	_update_lights(song_t, delta)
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
	_draw_fixtures()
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


func _stage_point(art: Vector2) -> Vector2:
	return STAGE_POS + art * STAGE_SCALE


func _draw_stage() -> void:
	# The curtain inside the truss, so the band reads over the footage
	# (or a dark backing without it).
	var b := Rect2(_stage_point(BACKING.position), BACKING.size * STAGE_SCALE)
	if _backdrop:
		draw_texture_rect(_backdrop, b, false, Color(0.85, 0.85, 0.85))
	else:
		for i in 5:
			draw_rect(b.grow(-float(i) * 6.0), Color(0.02, 0.01, 0.02, 0.16))
	if _stage:
		draw_texture_rect(_stage, Rect2(STAGE_POS, Vector2(_stage.get_size()) * STAGE_SCALE), false)
	else:
		var x0 := STAGE_POS.x + 40.0
		var x1 := STAGE_POS.x + 460.0
		draw_colored_polygon(PackedVector2Array([Vector2(x0, FLOOR_Y), Vector2(x1, FLOOR_Y), Vector2(x1 - 14, FLOOR_Y + 26), Vector2(x0 + 14, FLOOR_Y + 26)]), Color(0.12, 0.085, 0.075, 0.95))
		draw_line(Vector2(x0, FLOOR_Y), Vector2(x1, FLOOR_Y), Color(1.0, 0.6, 0.25), 3.0)


# ------------------------------------------------------------ the light show

func _update_lights(t: float, delta: float) -> void:
	if chart == null:
		return
	var beat := 60.0 / maxf(chart.bpm, 1.0)
	var b := (t - chart.first_beat) / beat
	var whole := int(floor(b))
	if whole != _last_beat:
		_last_beat = whole
		_kick = 1.0
	_kick = move_toward(_kick, 0.0, delta * 5.0)
	if boosting and not _was_boosting:
		_flash = 1.0
	_was_boosting = boosting
	_flash = move_toward(_flash, 0.0, delta * 2.2)
	_spin = move_toward(_spin, 1.0 if boosting else 0.0, delta * 2.5)
	for i in LIGHTS.size():
		# Swaying: out and back over two beats, the pairs mirrored, a shake
		# on every beat. Spinning: a turn every two beats, alternate ways.
		var sway := sin((b * 0.5 + i * 0.25) * PI) * 0.32 * (1.0 if i < 2 else -1.0)
		var shake := sin(t * 55.0 + i) * 0.05 * _kick
		var spin_rate := TAU / (2.0 * beat) * (1.0 if i % 2 == 0 else -1.0)
		if _spin > 0.0:
			_light_angle[i] = wrapf(float(_light_angle[i]) + spin_rate * delta * _spin, -PI, PI)
		var target := sway + shake
		_light_angle[i] = lerp_angle(float(_light_angle[i]), target, 1.0 - _spin) if _spin < 1.0 else float(_light_angle[i])
	if _sparkles:
		_sparkles.emitting = boosting
	if _fx:
		_fx.queue_redraw()


func _light_color(i: int) -> Color:
	if _spin > 0.0:
		var hue := fmod(_song_t * 0.35 + i * 0.25, 1.0)
		var rainbow := Color.from_hsv(hue, 0.85, 1.0)
		var base := _calm_color(i)
		return base.lerp(rainbow, _spin)
	return _calm_color(i)


func _calm_color(i: int) -> Color:
	if performers.is_empty():
		return Color(1.0, 0.75, 0.45)
	return (performers[i % performers.size()].color as Color).lerp(Color(1.0, 0.85, 0.6), 0.35)


func _draw_fixtures() -> void:
	for i in LIGHTS.size():
		var pivot := _stage_point(LIGHTS[i])
		draw_set_transform(pivot, float(_light_angle[i]))
		if _lights:
			var dst := Rect2(-LIGHT_CELL.x * 0.5 * LIGHT_SCALE, -4.0, LIGHT_CELL.x * LIGHT_SCALE, LIGHT_CELL.y * LIGHT_SCALE)
			draw_texture_rect_region(_lights, dst, Rect2(Vector2(i * LIGHT_CELL.x, 0), LIGHT_CELL))
			if _spin > 0.0:
				draw_texture_rect_region(_lights, dst, Rect2(Vector2(i * LIGHT_CELL.x, LIGHT_CELL.y), LIGHT_CELL), Color(1, 1, 1, _spin))
			draw_set_transform(Vector2.ZERO)
			continue
		draw_rect(Rect2(-7, -2, 14, 6), Color(0.12, 0.12, 0.13))
		draw_rect(Rect2(-9, 3, 18, 15), Color(0.16, 0.16, 0.18))
		draw_rect(Rect2(-9, 3, 18, 15), Color(0.4, 0.38, 0.36), false, 1.0)
		var lens := _light_color(i).lerp(Color.WHITE, 0.5)
		draw_circle(Vector2(0, 18), 6.0, lens)
		draw_set_transform(Vector2.ZERO)


func _draw_fx() -> void:
	if performers.is_empty():
		return
	var strength := lerpf(0.16 + 0.08 * _kick, 0.34 + 0.1 * _kick, _spin)
	for i in LIGHTS.size():
		var pivot := _stage_point(LIGHTS[i])
		var dir := Vector2(0, 1).rotated(float(_light_angle[i]))
		var apex := pivot + dir * (LENS * LIGHT_SCALE - 4.0 if _lights else 18.0)
		var c := _light_color(i)
		var length := 215.0
		for layer in 3:
			var spread := 0.16 + layer * 0.07
			var a := strength * (0.55 if layer == 0 else 0.3)
			var far_l := apex + dir.rotated(-spread) * length
			var far_r := apex + dir.rotated(spread) * length
			_fx.draw_polygon(PackedVector2Array([apex, far_l, far_r]),
				PackedColorArray([Color(c, a), Color(c, 0.0), Color(c, 0.0)]))
		# The pool of light where the beam meets the floor.
		var hit := apex + dir * ((FLOOR_Y - apex.y) / maxf(dir.y, 0.2))
		if dir.y > 0.35:
			_fx.draw_set_transform(hit, 0.0, Vector2(1.0, 0.25))
			_fx.draw_circle(Vector2.ZERO, 38.0, Color(c, strength * 0.45))
			_fx.draw_set_transform(Vector2.ZERO)
	if _flash > 0.0:
		var b := Rect2(_stage_point(BACKING.position), BACKING.size * STAGE_SCALE)
		_fx.draw_rect(b, Color(1, 1, 1, 0.35 * _flash))


func _make_sparkles() -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.use_parent_material = true   # (additive, like the beams)
	p.emitting = false
	p.amount = 70
	p.lifetime = 1.4
	p.position = _stage_point(Vector2(768, 300))
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(600, 160) * STAGE_SCALE
	p.direction = Vector2(0, 1)
	p.spread = 25.0
	p.gravity = Vector2(0, 40)
	p.initial_velocity_min = 10.0
	p.initial_velocity_max = 40.0
	p.angular_velocity_min = -180.0
	p.angular_velocity_max = 180.0
	p.scale_amount_min = 1.5
	p.scale_amount_max = 3.5
	var hues := Gradient.new()
	hues.offsets = PackedFloat32Array([0.0, 0.2, 0.4, 0.6, 0.8, 1.0])
	hues.colors = PackedColorArray([Color(1, 0.3, 0.3), Color(1, 0.8, 0.2), Color(0.4, 1, 0.4), Color(0.3, 0.8, 1), Color(0.7, 0.4, 1), Color(1, 0.4, 0.8)])
	p.color_initial_ramp = hues
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	p.color_ramp = fade
	return p
