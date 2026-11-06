class_name RhythmHud
extends Control
## Music Mode's play HUD (Oct 16, 2026), placed around the highway:
## - left of the hit line: the score, a multiplier dial (ten notches fill
##   toward the next multiplier) and the note streak;
## - right of it: the boost gauge, a nitrous-style bottle in four quarters
##   (one per completed boost phrase) with a line at half, where RT / L
##   sets it off;
## - top left: the song, its writer and how far through it you are;
## - call-outs in the middle ("50 NOTE STREAK", "BOOST READY", "BOOST!").
## Everything is drawn in _draw() from the values the game sets.

const BOOST_COLOR := Color(0.35, 0.85, 1.0)

var title := ""
var credit := ""
var progress := 0.0
var score := 0
var base_multiplier := 1
var multiplier := 1
var combo := 0
var boost_meter := 0.0
var boost_active := false
var can_boost := false
## Screen x of the highway's left and right edges at the hit line, and the
## hit line's y (from RhythmHighway.fret_screen_pos).
var left_x := 560.0
var right_x := 1040.0
var hit_y := 760.0

var _shown_score := 0.0
var _time := 0.0
var _callout: Label
var _callout_tween: Tween
var _judge: Label
var _judge_tween: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_callout = PRUI.label(self, "", 58, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_callout.size = Vector2(900, 80)
	_callout.pivot_offset = Vector2(450, 40)
	_callout.modulate.a = 0.0
	_judge = PRUI.label(self, "", 30, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_judge.size = Vector2(500, 44)
	_judge.pivot_offset = Vector2(250, 22)
	_judge.modulate.a = 0.0


func _process(delta: float) -> void:
	_time += delta
	_shown_score = move_toward(_shown_score, score, maxf(absf(score - _shown_score) * delta * 12.0, 40.0))
	var cx := (left_x + right_x) * 0.5
	_callout.position = Vector2(cx - 450, hit_y - 430)
	_judge.position = Vector2(cx - 250, hit_y - 150)
	queue_redraw()


## A big message in the middle that pops and fades.
func callout(text: String, color := Color.WHITE) -> void:
	_callout.text = text
	_callout.add_theme_color_override("font_color", color)
	_callout.modulate.a = 1.0
	_callout.scale = Vector2(1.35, 1.35)
	if _callout_tween:
		_callout_tween.kill()
	_callout_tween = create_tween().set_parallel()
	_callout_tween.tween_property(_callout, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_callout_tween.tween_property(_callout, "modulate:a", 0.0, 0.5).set_delay(1.0)


## The small timing word above the hit line (PERFECT, GREAT EARLY...).
func judgement(text: String, color: Color) -> void:
	_judge.text = text
	_judge.add_theme_color_override("font_color", color)
	_judge.modulate.a = 1.0
	_judge.scale = Vector2(1.2, 1.2)
	if _judge_tween:
		_judge_tween.kill()
	_judge_tween = create_tween().set_parallel()
	_judge_tween.tween_property(_judge, "scale", Vector2.ONE, 0.1)
	_judge_tween.tween_property(_judge, "modulate:a", 0.0, 0.3).set_delay(0.3)


func _draw() -> void:
	_draw_song()
	_draw_dial(Vector2(left_x - 200, hit_y - 40))
	_draw_gauge(Vector2(right_x + 110, hit_y - 30))


func _draw_song() -> void:
	var p := Vector2(44, 34)
	draw_rect(Rect2(p - Vector2(14, 10), Vector2(460, 104)), PRUI.PANEL)
	draw_rect(Rect2(p - Vector2(14, 10), Vector2(6, 104)), PRUI.ORANGE)
	draw_string(PRUI.font("display"), p + Vector2(4, 38), title.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, 430, 36, Color.WHITE)
	draw_string(PRUI.font("medium"), p + Vector2(6, 66), credit, HORIZONTAL_ALIGNMENT_LEFT, 430, 18, PRUI.DIM)
	draw_rect(Rect2(p + Vector2(6, 80), Vector2(420, 5)), Color(1, 1, 1, 0.12))
	draw_rect(Rect2(p + Vector2(6, 80), Vector2(420 * clampf(progress, 0.0, 1.0), 5)), PRUI.ORANGE)


func _draw_dial(c: Vector2) -> void:
	var col := BOOST_COLOR if boost_active else PRUI.ORANGE
	var heavy := PRUI.font("heavy")
	var display := PRUI.font("display")
	# Score above the dial.
	draw_string(display, c + Vector2(-190, -98), _thousands(int(_shown_score)), HORIZONTAL_ALIGNMENT_RIGHT, 300, 54, Color.WHITE)
	draw_string(heavy, c + Vector2(-190, -150), "SCORE", HORIZONTAL_ALIGNMENT_RIGHT, 300, 18, PRUI.DIM)
	# The dial: ten notches toward the next multiplier.
	draw_circle(c, 64.0, Color(0.03, 0.03, 0.05, 0.85))
	draw_arc(c, 64.0, 0.0, TAU, 64, Color(col, 0.6), 3.0, true)
	var fill := 10 if base_multiplier >= RhythmJudge.MAX_MULTIPLIER else combo % 10
	for i in 10:
		var a0 := -PI * 0.5 + i * TAU / 10.0 + 0.05
		var a1 := a0 + TAU / 10.0 - 0.1
		draw_arc(c, 52.0, a0, a1, 8, col if i < fill else Color(1, 1, 1, 0.12), 9.0, true)
	var mtext := "x%d" % multiplier
	draw_string(display, c + Vector2(-60, 18), mtext, HORIZONTAL_ALIGNMENT_CENTER, 120, 50, col if multiplier > 1 else Color.WHITE)
	# Streak under it.
	if combo >= 2:
		draw_string(heavy, c + Vector2(-100, 98), "%d NOTE STREAK" % combo, HORIZONTAL_ALIGNMENT_CENTER, 200, 20, Color(1, 1, 1, 0.8))


func _draw_gauge(base: Vector2) -> void:
	var heavy := PRUI.font("heavy")
	var h := 250.0
	var w := 44.0
	var r := Rect2(base - Vector2(w * 0.5, h), Vector2(w, h))
	var full := can_boost
	var pulse := 0.5 + 0.5 * sin(_time * 8.0)
	draw_rect(r.grow(5.0), Color(0.03, 0.03, 0.05, 0.85))
	if full or boost_active:
		draw_rect(r.grow(7.0), Color(BOOST_COLOR, 0.25 + 0.35 * pulse), false, 3.0)
	var fill_h := h * clampf(boost_meter, 0.0, 1.0)
	draw_rect(Rect2(r.position.x, r.end.y - fill_h, w, fill_h), BOOST_COLOR if (full or boost_active) else BOOST_COLOR.darkened(0.35))
	for q in [0.25, 0.5, 0.75]:
		var y: float = r.end.y - h * q
		draw_line(Vector2(r.position.x, y), Vector2(r.end.x, y), Color(0, 0, 0, 0.7), 2.0)
	# (Nov 6) Boostable from the first quarter: the white mark sits there now.
	var half_y := r.end.y - h * RhythmJudge.BOOST_MIN
	draw_line(Vector2(r.position.x - 10, half_y), Vector2(r.end.x + 10, half_y), Color(1, 1, 1, 0.8), 2.0)
	draw_string(heavy, Vector2(r.position.x - 40, r.end.y + 30), "BOOST", HORIZONTAL_ALIGNMENT_CENTER, w + 80, 20, Color.WHITE)
	var hint := "%s / %s" % [RhythmInput.BOOST_PAD_NAME, RhythmInput.BOOST_KEY_NAME]
	draw_string(heavy, Vector2(r.position.x - 40, r.end.y + 54), hint, HORIZONTAL_ALIGNMENT_CENTER, w + 80, 18, Color(BOOST_COLOR, 0.6 + 0.4 * pulse) if full else PRUI.DIM)


static func _thousands(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return s + out
