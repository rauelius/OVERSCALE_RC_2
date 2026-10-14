class_name RhythmHighway
extends Control
## The five note lanes, drawn in one pass per frame (no node per note): the
## notes scroll down to the hit line, which sits HIT_FROM_BOTTOM px above the
## bottom edge. Only the notes on screen are visited; a cursor skips the ones
## already gone, so the cost doesn't grow with the length of the song.

const LANE_W := 100.0
const NOTE_H := 30.0
const HIT_FROM_BOTTOM := 140.0
const FADE_H := 140.0
const BURST_TIME := 0.28
const GRADE_COLORS := {"perfect": Color(1.0, 0.86, 0.3), "great": Color(0.45, 1.0, 0.6), "good": Color(0.55, 0.8, 1.0)}

## Pixels per second of song.
var scroll_speed := 680.0
## Song time to draw (set by the game every frame).
var now := 0.0
var chart: RhythmChart
var judge: RhythmJudge
var show_key_hints := true

var _first := 0
var _flash := PackedFloat32Array([0, 0, 0, 0, 0])
var _burst := PackedFloat32Array([0, 0, 0, 0, 0])
var _burst_color: Array[Color] = [Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE]
var _note_box: Array[StyleBoxFlat] = []
var _missed_box: StyleBoxFlat
var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = PRUI.font("heavy")
	for c in RhythmSession.LANE_COLORS:
		var b := StyleBoxFlat.new()
		b.bg_color = c
		b.border_color = c.lightened(0.55)
		b.set_border_width_all(3)
		b.set_corner_radius_all(9)
		b.shadow_color = Color(c, 0.45)
		b.shadow_size = 8
		_note_box.append(b)
	_missed_box = StyleBoxFlat.new()
	_missed_box.bg_color = Color(0.3, 0.3, 0.33, 0.6)
	_missed_box.set_corner_radius_all(9)


func setup(c: RhythmChart, j: RhythmJudge) -> void:
	chart = c
	judge = j
	_first = 0


func press(lane: int) -> void:
	_flash[lane] = 1.0


func hit(lane: int, grade: String) -> void:
	_burst[lane] = BURST_TIME
	_burst_color[lane] = GRADE_COLORS.get(grade, Color.WHITE)


func lanes_left() -> float:
	return (size.x - LANE_W * RhythmChart.LANES) * 0.5


func hit_y() -> float:
	return size.y - HIT_FROM_BOTTOM


func _process(delta: float) -> void:
	for i in RhythmChart.LANES:
		_flash[i] = maxf(_flash[i] - delta * 6.0, 0.0)
		_burst[i] = maxf(_burst[i] - delta, 0.0)


func _draw() -> void:
	var x0 := lanes_left()
	var w := LANE_W * RhythmChart.LANES
	var hy := hit_y()
	draw_rect(Rect2(x0 - 10, 0, w + 20, size.y), Color(0.025, 0.025, 0.04, 0.9))
	for i in RhythmChart.LANES:
		var c := RhythmSession.LANE_COLORS[i]
		var lx := x0 + i * LANE_W
		draw_rect(Rect2(lx, 0, LANE_W, size.y), Color(c, 0.035 + 0.16 * _flash[i]))
		if i > 0:
			draw_line(Vector2(lx, 0), Vector2(lx, size.y), Color(1, 1, 1, 0.07), 2.0)
	draw_line(Vector2(x0 - 10, 0), Vector2(x0 - 10, size.y), Color(1.0, 0.46, 0.07, 0.6), 3.0)
	draw_line(Vector2(x0 + w + 10, 0), Vector2(x0 + w + 10, size.y), Color(1.0, 0.46, 0.07, 0.6), 3.0)
	if chart == null:
		return
	var ahead := hy / scroll_speed
	# Beat lines (every bar brighter), from the chart's tempo.
	if chart.bpm > 0.0:
		var period := 60.0 / chart.bpm
		var k := ceili((now - 0.25 - chart.first_beat) / period)
		var t := chart.first_beat + k * period
		while t < now + ahead + 0.1:
			var y := hy - (t - now) * scroll_speed
			var bar := posmod(k, 4) == 0
			draw_line(Vector2(x0, y), Vector2(x0 + w, y), Color(1, 1, 1, 0.13 if bar else 0.05), 2.0 if bar else 1.0)
			k += 1
			t += period
	# Hit line and the five targets.
	draw_line(Vector2(x0, hy), Vector2(x0 + w, hy), Color(1, 1, 1, 0.55), 3.0)
	for i in RhythmChart.LANES:
		var c := RhythmSession.LANE_COLORS[i]
		var center := Vector2(x0 + (i + 0.5) * LANE_W, hy)
		draw_circle(center, 30.0 + 4.0 * _flash[i], Color(c, 0.18 + 0.5 * _flash[i]))
		draw_arc(center, 34.0, 0.0, TAU, 40, Color(c, 0.9), 3.0, true)
	# Notes.
	var notes := chart.notes
	while _first < notes.size() and float(notes[_first].t) < now - 0.6:
		_first += 1
	for i in range(_first, notes.size()):
		var n: Dictionary = notes[i]
		var dt := float(n.t) - now
		if dt > ahead + 0.1:
			break
		var st := judge.states[i] if judge else 0
		if st != RhythmJudge.PENDING and st != RhythmJudge.MISS:
			continue
		var y := hy - dt * scroll_speed
		var r := Rect2(x0 + int(n.lane) * LANE_W + 9, y - NOTE_H * 0.5, LANE_W - 18, NOTE_H)
		draw_style_box(_missed_box if st == RhythmJudge.MISS else _note_box[int(n.lane)], r)
	# Fade the notes in at the top.
	var bg := Color(0.025, 0.025, 0.04, 1.0)
	draw_polygon(PackedVector2Array([Vector2(x0 - 10, 0), Vector2(x0 + w + 10, 0), Vector2(x0 + w + 10, FADE_H), Vector2(x0 - 10, FADE_H)]),
		PackedColorArray([bg, bg, Color(bg, 0.0), Color(bg, 0.0)]))
	# Hit bursts.
	for i in RhythmChart.LANES:
		if _burst[i] > 0.0:
			var f := 1.0 - _burst[i] / BURST_TIME
			var center := Vector2(x0 + (i + 0.5) * LANE_W, hy)
			draw_arc(center, 34.0 + 40.0 * f, 0.0, TAU, 40, Color(_burst_color[i], 1.0 - f), 6.0 * (1.0 - f) + 1.0, true)
	# Which button is which lane.
	if show_key_hints:
		for i in RhythmChart.LANES:
			var cx := x0 + i * LANE_W
			draw_string(_font, Vector2(cx, hy + 66), RhythmInput.KEY_NAMES[i], HORIZONTAL_ALIGNMENT_CENTER, LANE_W, 22, Color(1, 1, 1, 0.75))
			draw_string(_font, Vector2(cx, hy + 94), RhythmInput.PAD_NAMES[i], HORIZONTAL_ALIGNMENT_CENTER, LANE_W, 20, Color(RhythmSession.LANE_COLORS[i], 0.85))
