extends Control
## Rhythm mode timing calibration (dev test, Oct 13, 2026).
##
## A click plays at 120 BPM (made in code, so the click is exactly on the
## beat). The player taps any lane button on each click: 4 taps to settle in,
## then 16 that count. The median of how early or late those taps land
## (against the audio clock, the same one the game uses) becomes the offset
## saved in user://rhythm.cfg. Taps more than 200 ms off are ignored.
## It measures the whole chain: speakers or headphones, the controller and
## the player's own feel.

const BPM := 120.0
const BEATS_PER_LOOP := 4
const WARM_UP := 4
const COUNTED := 16
const IGNORE_OVER := 0.2
const SCATTER_RANGE := 0.2   # ± seconds shown on the tap bar

var clock: RhythmClock
var lanes := RhythmInput.new()
var _taps := 0
var _errors: PackedFloat32Array = []
var _result_ms := 0.0
var _done := false

var _pulse: Control
var _status: Label
var _readout: Label
var _buttons: VBoxContainer
var _save_button: Button
var _period := 60.0 / BPM


func _ready() -> void:
	RhythmInput.ensure_actions()
	RhythmSession.silence_game_music(get_tree())
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color(0.045, 0.035, 0.07)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	PRUI.label(self, "TIMING CALIBRATION", 56, "display", Color.WHITE).position = Vector2(80, 50)
	var intro := PRUI.label(self, "Tap any lane button (D F Space J K, or LB, D-pad right, X, RB, B) right on each click. Listen, don't watch: the circle is only a guide. Use the speakers or headphones you'll play with.", 24, "body", PRUI.DIM)
	intro.position = Vector2(84, 128)
	intro.size = Vector2(1430, 70)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_pulse = Control.new()
	_pulse.position = Vector2(0, 220)
	_pulse.size = Vector2(1600, 420)
	_pulse.draw.connect(_draw_pulse)
	add_child(_pulse)

	_status = PRUI.label(self, "", 34, "heavy", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_status.position = Vector2(0, 650)
	_status.size = Vector2(1600, 44)
	_readout = PRUI.label(self, "", 26, "body", PRUI.AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	_readout.position = Vector2(0, 700)
	_readout.size = Vector2(1600, 36)

	_buttons = VBoxContainer.new()
	_buttons.position = Vector2(1110, 260)
	_buttons.add_theme_constant_override("separation", 6)
	_buttons.visible = false
	add_child(_buttons)
	_save_button = PRUI.menu_button(_buttons, "Save", 440)
	_save_button.pressed.connect(_save)
	var adjust := HBoxContainer.new()
	adjust.add_theme_constant_override("separation", 8)
	_buttons.add_child(adjust)
	_small_button(adjust, "−5 ms", func(): _nudge(-5.0))
	_small_button(adjust, "+5 ms", func(): _nudge(5.0))
	PRUI.menu_button(_buttons, "Try again", 440).pressed.connect(_restart)
	PRUI.menu_button(_buttons, "Back", 440).pressed.connect(_back)
	var music := get_node_or_null("/root/Music")
	if music:
		music.add_menu_sounds(_buttons)
	PRUI.hint_bar(self, [["II", PRUI.ORANGE, "Back (Esc / Start)"]])

	clock = RhythmClock.new()
	add_child(clock)
	clock.set_stream(click_loop(BPM, BEATS_PER_LOOP))
	_restart()


func _restart() -> void:
	_taps = 0
	_errors.clear()
	_done = false
	_buttons.visible = false
	lanes.release_all()
	clock.start(0.0, 0.0)
	_update_text()


func _process(_delta: float) -> void:
	_pulse.queue_redraw()


func _input(event: InputEvent) -> void:
	# Only Esc / Start leave: B is a lane button here, so it can't mean Back.
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_back()
		return
	if _done:
		return
	var lane := lanes.pressed_lane(event)
	if lane < 0:
		return
	# Handled here so Space / A don't also press a button.
	get_viewport().set_input_as_handled()
	var err := _beat_error(clock.raw_time())
	_taps += 1
	if _taps > WARM_UP and absf(err) <= IGNORE_OVER:
		_errors.append(err)
	if _errors.size() >= COUNTED:
		_finish()
	_update_text()


## How far (seconds) a time is from the nearest click: + = late.
func _beat_error(t: float) -> float:
	return wrapf(t, -_period * 0.5, _period * 0.5)


func _finish() -> void:
	var sorted := _errors.duplicate()
	sorted.sort()
	var n := sorted.size()
	var median := sorted[n / 2] if n % 2 == 1 else (sorted[n / 2 - 1] + sorted[n / 2]) * 0.5
	_result_ms = roundf(median * 1000.0)
	_done = true
	_buttons.visible = true
	_save_button.grab_focus()


func _nudge(ms: float) -> void:
	_result_ms = clampf(_result_ms + ms, -RhythmSave.MAX_OFFSET_MS, RhythmSave.MAX_OFFSET_MS)
	_update_text()


func _save() -> void:
	RhythmSave.set_offset_ms(_result_ms)
	_update_text()
	_status.text = "Saved: %+d ms" % int(_result_ms)


func _back() -> void:
	clock.stop()
	get_tree().change_scene_to_file(RhythmSession.DEV_SCENE)


func _update_text() -> void:
	var saved := "Saved now: %+d ms" % int(RhythmSave.offset_ms())
	if _done:
		var spread := _spread_ms()
		_status.text = "Your taps land %d ms %s" % [absi(int(_result_ms)), "late" if _result_ms >= 0.0 else "early"] if absf(_result_ms) >= 1.0 else "Your taps land right on the beat"
		_readout.text = "Offset %+d ms  ·  taps varied by about ±%d ms  ·  %s" % [int(_result_ms), spread, saved]
	elif _taps < WARM_UP:
		_status.text = "Warm up: %d of %d" % [_taps, WARM_UP]
		_readout.text = saved
	else:
		_status.text = "Counting: %d of %d" % [_errors.size(), COUNTED]
		_readout.text = saved


func _spread_ms() -> int:
	if _errors.size() < 2:
		return 0
	var mean := 0.0
	for e in _errors:
		mean += e
	mean /= _errors.size()
	var v := 0.0
	for e in _errors:
		v += (e - mean) * (e - mean)
	return int(round(sqrt(v / (_errors.size() - 1)) * 1000.0))


func _draw_pulse() -> void:
	var c := Vector2(800, 170)
	var t := clock.raw_time() if clock else 0.0
	var ph := fposmod(t, _period) / _period
	var beat := posmod(int(floor(t / _period)), BEATS_PER_LOOP)
	var f := pow(1.0 - ph, 4.0)
	var col := PRUI.ORANGE if beat == 0 else PRUI.AMBER
	_pulse.draw_circle(c, 60.0 + 50.0 * f, Color(col, 0.15 + 0.6 * f))
	_pulse.draw_arc(c, 120.0, 0.0, TAU, 64, Color(1, 1, 1, 0.25), 3.0, true)
	# Tap scatter: where each counted tap landed, early to the left.
	var bar := Rect2(400, 330, 800, 46)
	_pulse.draw_rect(bar, Color(1, 1, 1, 0.06))
	_pulse.draw_line(Vector2(800, bar.position.y - 6), Vector2(800, bar.end.y + 6), Color(1, 1, 1, 0.6), 2.0)
	var font := PRUI.font("heavy")
	_pulse.draw_string(font, Vector2(bar.position.x, bar.end.y + 30), "EARLY", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, PRUI.DIM)
	_pulse.draw_string(font, Vector2(bar.end.x - 60, bar.end.y + 30), "LATE", HORIZONTAL_ALIGNMENT_RIGHT, 60, 18, PRUI.DIM)
	for e in _errors:
		var x := 800.0 + clampf(e / SCATTER_RANGE, -1.0, 1.0) * bar.size.x * 0.5
		_pulse.draw_line(Vector2(x, bar.position.y + 6), Vector2(x, bar.end.y - 6), PRUI.AMBER, 3.0)
	if _done:
		var x := 800.0 + clampf(_result_ms / 1000.0 / SCATTER_RANGE, -1.0, 1.0) * bar.size.x * 0.5
		_pulse.draw_line(Vector2(x, bar.position.y - 10), Vector2(x, bar.end.y + 10), PRUI.ORANGE, 5.0)


func _small_button(parent: Node, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(216, 48)
	b.add_theme_font_override("font", PRUI.font("heavy"))
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


## A looping click track: a short sine blip on every beat, higher on beat 1.
static func click_loop(bpm: float, beats: int) -> AudioStreamWAV:
	var rate := 44100
	var beat_len := int(round(rate * 60.0 / bpm))
	var total := beat_len * beats
	var data := PackedByteArray()
	data.resize(total * 2)
	var blip := int(rate * 0.04)
	for b in beats:
		var freq := 1760.0 if b == 0 else 1320.0
		for i in blip:
			var env := exp(-float(i) / (rate * 0.008))
			var v := sin(TAU * freq * i / rate) * env * 0.7
			data.encode_s16((b * beat_len + i) * 2, int(v * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	w.loop_begin = 0
	w.loop_end = total
	return w
