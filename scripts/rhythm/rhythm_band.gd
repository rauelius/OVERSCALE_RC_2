class_name RhythmBand
extends Control
## Music Lounge's stage (Oct 18, Rauel; a four-piece pixel band since Oct
## 20): a small stage left of the highway, over the footage, with the cast's
## small pixel sprites (PixelData, assets/pixel/) playing guitar, bass,
## drums and the mic, reacting to the player. Self-contained: it knows the
## chart (tempo, notes) and is told what happens (hit, miss, boost, the end)
## by RhythmGame.
##
## Who plays (Rauel, Oct 20): the player's own driver (`lead`) on guitar at
## the front, and three others picked at random on bass, drums and the mic.
## (The tall guitar art, DATA, stays on the "Who's playing?" screen and the
## garage.)
##
## What they do:
##   count-in            the drummer, already at the kit, taps the hi-hat on
##                       the beat; the other three walk on from the left
##   notes coming        playing (strum / groove / beat / singing), the
##                       downstroke, pluck, snare or pump on the beat
##   a pause in the song idle (sway, nod, hi-hat), also on the beat
##   a miss              one winces (round robin); breaking a streak of 10+:
##                       all four
##   every 10th note     one does a big accent (round robin)
##   streak 25 / 50 / 100 / every 100: all four hype
##   boost               instruments up (boost), then solos while it lasts
##                       (guitar and bass solos, a drum fill, the big chorus)
##   the end             the win pose or the fail, held on the last frame
##                       (the drummer's win: both sticks up behind the kit)
## Loops are timed to the song's beat, not a fixed rate: each loop's hit
## frames (HITS, from the pose guides the sets were drawn over) land on
## beats (or half / quarter beats for fast loops, whichever is nearest its
## drawn speed).

## The tall guitar art (tools/rhythm/cut_performers.py): the band select
## screen and the garage use it; here only its colour for the lights.
const DATA := preload("res://scripts/rhythm/rhythm_performer_data.gd")
const PIX := preload("res://scripts/ui/pixel_data.gd")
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
## Pixels per sprite pixel (whole numbers keep the pixel art crisp).
const PIXEL_SCALE := 2
## The parts, in the order they're handed out (the lead plays the first).
const ROLES := ["guitar", "bass", "drums", "mic"]
## Where each part stands: [x, how far in front of the floor line (px)].
## The drummer sits at the back, the lead guitar at the front.
const SLOTS := {"guitar": [212.0, 8.0], "bass": [104.0, 0.0], "drums": [292.0, -18.0], "mic": [392.0, 2.0]}
## Each part's playing loop, and what it plays while boosting.
const PLAY := {"guitar": "guitar_strum", "bass": "bass_groove", "drums": "drums_beat", "mic": "mic_sing"}
const SOLO := {"guitar": "guitar_solo", "bass": "bass_solo", "drums": "drums_fill", "mic": "mic_chorus"}
## The beat frames of the loops (0-based), from the pose guides the sets were
## drawn over (Pocket-_Battles tools/pose_sheet_S8_S9.py, S10, S11): the
## guitar's downstroke and the bass's pluck on 0 and 5, the snare on 2 and 7,
## the singer's pump on 1 and 6; the idles sway once a loop.
const HITS := {
	"guitar_strum": [0, 5], "guitar_solo": [0, 5], "guitar_idle": [0],
	"bass_groove": [0, 5], "bass_solo": [0, 5], "bass_idle": [0],
	"drums_beat": [2, 7], "drums_fill": [0, 5], "drums_idle": [0],
	"mic_sing": [0, 5], "mic_chorus": [1, 6], "mic_idle": [0],
}
const WALK_TIME := 1.6

var lead := ""
var chart: RhythmChart
var boosting := false
var performers: Array = []   # [{id, role, tex, moves, x, y, move, t, hold, walk, color}]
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
## The band itself, drawn crisp (nearest filtering) over the stage art.
var _people: Control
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


## Drivers with tall guitar art (the band select screen's list).
static func available() -> Array:
	var out := []
	for id in DATA.DATA:
		if ResourceLoader.exists("res://assets/rhythm/performers/%s.webp" % id):
			out.append(id)
	return out


## Drivers with a pixel set that has the instruments: everyone who can play
## in the band. (Oct 31: the six new drivers' sets have only the 12 core
## moves so far, and picking one broke some songs, "The Cabin Has Ears"
## among them. Locked drivers stay out until they're unlocked.)
static func players() -> Array:
	var out := []
	for id in PIX.DATA:
		var moves: Dictionary = PIX.DATA[id]
		var all_roles := ROLES.all(func(r): return moves.has(str(r) + "_idle"))
		if all_roles and ResourceLoader.exists("res://assets/pixel/%s.png" % id) and Roster.is_available(str(id)):
			out.append(id)
	return out


## `picks`: the band in ROLES order (guitar, bass, drums, mic); without
## them, the lead on guitar and three others at random.
func setup(c: RhythmChart, lead_id := "", picks: Array = []) -> void:
	chart = c
	lead = lead_id
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_note_times.clear()
	for n in chart.notes:
		_note_times.append(float(n.t))
	var can := players()
	var pool := picks.filter(func(id): return can.has(str(id)))
	if pool.is_empty():
		pool = can.filter(func(id): return id != lead)
		pool.shuffle()
		if can.has(lead):
			pool.push_front(lead)
	performers.clear()
	for i in mini(pool.size(), ROLES.size()):
		var id := str(pool[i])
		var role: String = ROLES[i]
		var meta: Dictionary = DATA.DATA.get(id, {})
		performers.append({"id": id, "role": role, "tex": load("res://assets/pixel/%s.png" % id), "moves": PIX.DATA[id],
			"x": float(SLOTS[role][0]), "y": FLOOR_Y + float(SLOTS[role][1]), "move": _idle(role), "t": 0.0,
			"hold": false, "hold_at": -1, "walk": 1.0, "color": Color(str(meta.get("color", "ffb050")))})
	# (Lights: the band's colours left to right, as they stand.)
	var lit := performers.duplicate()
	lit.sort_custom(func(a, b): return a.x < b.x)
	_light_colors = lit.map(func(p): return p.color)
	# (Draw order: the back of the stage first.)
	performers.sort_custom(func(a, b): return a.y < b.y)
	_stage = load(STAGE_TEX) if ResourceLoader.exists(STAGE_TEX) else null
	_backdrop = load(BACKDROP_TEX) if ResourceLoader.exists(BACKDROP_TEX) else null
	_lights = load(LIGHTS_TEX) if ResourceLoader.exists(LIGHTS_TEX) else null
	if _people == null:
		_people = Control.new()
		_people.name = "Players"
		_people.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_people.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_people.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_people.draw.connect(_draw_people)
		add_child(_people)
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


var _light_colors: Array = []


func ids() -> Array:
	return performers.map(func(p): return p.id)


## Who plays what: {role: id}.
func lineup() -> Dictionary:
	var out := {}
	for p in performers:
		out[p.role] = p.id
	return out


func _idle(role: String) -> String:
	return role + "_idle"


# ------------------------------------------------------------ events

func count_in() -> void:
	_counting = true
	_walk_from = NAN
	for p in performers:
		if p.role == "drums":
			p.walk = 1.0   # (already at the kit)
			_set_move(p, "drums_idle")
		else:
			p.walk = 0.0
			_set_move(p, p.role + "_walk_on")


func on_hit(combo: int) -> void:
	if _ended or performers.is_empty():
		return
	if combo == 25 or combo == 50 or (combo >= 100 and combo % 100 == 0):
		for p in performers:
			_one_shot(p, p.role + "_hype")
	elif combo > 0 and combo % 10 == 0:
		var p: Dictionary = performers[_accent_turn % performers.size()]
		_accent_turn += 1
		_one_shot(p, p.role + "_accent")


func on_miss(lost_streak: int) -> void:
	if _ended or performers.is_empty():
		return
	if lost_streak >= 10:
		for p in performers:
			_one_shot(p, p.role + "_miss")
	else:
		var p: Dictionary = performers[_miss_turn % performers.size()]
		_miss_turn += 1
		if p.move != p.role + "_miss":
			_one_shot(p, p.role + "_miss")


func on_boost() -> void:
	boosting = true
	for p in performers:
		_one_shot(p, p.role + "_boost")


func finish(won: bool) -> void:
	_ended = true
	for p in performers:
		if won and p.role == "drums":
			# (The drums' win was drawn standing up without the kit, so the
			# kit would vanish: they throw both sticks up behind it instead.)
			_set_move(p, "drums_boost")
			p.hold_at = 1
		else:
			_set_move(p, p.role + ("_win" if won else "_fail"))
		p.hold = true


## The frame a finished performer holds.
func end_frame(p: Dictionary) -> int:
	return int(p.hold_at) if int(p.get("hold_at", -1)) >= 0 else int(p.moves[p.move].frames) - 1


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
		if p.role != "drums":
			p.walk = walk if not started else 1.0
		p.t += delta
		if p.hold:
			continue
		var base := _base_move(p)
		if _one_shot_move(p.move):
			# A one-shot plays at its own speed, then back to the base move.
			var m: Dictionary = p.moves[p.move]
			if p.t * float(m.fps) >= float(m.frames):
				_set_move(p, base)
		elif p.move != base:
			_set_move(p, base)
	queue_redraw()
	if _people:
		_people.queue_redraw()


func _base_move(p: Dictionary) -> String:
	var role: String = p.role
	if _counting:
		return role + "_walk_on" if p.walk < 1.0 else _idle(role)
	if boosting:
		return SOLO[role]
	return PLAY[role] if _notes_near(_song_t) else _idle(role)


## A move that plays once at its own speed (everything but the beat loops
## and the walk-on).
func _one_shot_move(m: String) -> bool:
	return not HITS.has(m) and not m.ends_with("_walk_on")


## Notes being played around now: one just gone or one coming within a beat.
func _notes_near(t: float) -> bool:
	if _note_times.is_empty():
		return false
	var beat := 60.0 / maxf(chart.bpm, 1.0)
	var i := _note_times.bsearch(t - 1.5 * beat)
	return i < _note_times.size() and _note_times[i] <= t + 1.0 * beat


func _set_move(p: Dictionary, move: String) -> void:
	if not (p.moves as Dictionary).has(move):
		move = _idle(p.role)
	p.move = move
	p.t = 0.0
	p.hold = false
	p.hold_at = -1


func _one_shot(p: Dictionary, move: String) -> void:
	if p.hold:
		return
	_set_move(p, move)


## The frame of the move to show (0 = its first): one-shots and the walk-on
## by their own clock; the beat loops by the song's beat.
func frame_of(p: Dictionary) -> int:
	var m: Dictionary = p.moves[p.move]
	var n := int(m.frames)
	if not HITS.has(p.move):
		var f := int(p.t * float(m.fps))
		if p.move.ends_with("_walk_on"):
			return f % n
		return clampi(f, 0, end_frame(p) if p.hold else n - 1)
	var hits: Array = HITS[p.move]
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
	# be evenly spaced).
	var j := posmod(int(floor(b)), k)
	var h := int(hits[j])
	var nxt := int(hits[(j + 1) % k])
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


func _draw_people() -> void:
	var s := float(PIXEL_SCALE)
	var cell := float(PIX.CELL)
	for p in performers:
		var m: Dictionary = p.moves[p.move]
		var c := int(m.start) + frame_of(p)
		var src := Rect2((c % PIX.COLS) * cell, (c / PIX.COLS) * cell, cell, cell)
		var x: float = p.x
		if p.walk < 1.0:
			x = lerpf(-60.0, p.x, ease(p.walk, -1.6))
		var y: float = p.y
		# A soft shadow under their feet.
		_people.draw_set_transform(Vector2(x, y + 2.0), 0.0, Vector2(1.0, 0.22))
		_people.draw_circle(Vector2.ZERO, (40.0 if p.role == "drums" else 26.0) * s, Color(0, 0, 0, 0.35))
		_people.draw_set_transform(Vector2.ZERO)
		var dst := Rect2(roundf(x - cell * s * 0.5), roundf(y - float(PIX.FEET_Y) * s), cell * s, cell * s)
		_people.draw_texture_rect_region(p.tex, dst, src)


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
	if _light_colors.is_empty():
		return Color(1.0, 0.75, 0.45)
	return (_light_colors[i % _light_colors.size()] as Color).lerp(Color(1.0, 0.85, 0.6), 0.35)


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
