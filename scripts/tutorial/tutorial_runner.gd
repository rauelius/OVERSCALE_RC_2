class_name TutorialRunner
extends Node
## (Nov 25, Rauel) Runs one of Amelia & Jozi's tutorials (see Tutorial): the
## talking box at the top of the screen (their mood portraits, the line, and
## the step's buttons under it), the voices, and the steps.
## - The intro plays with the car held still, then GO (Q27).
## - Each step: its lines, then wait for the player to do it (the mode's
##   TutorialMode says when). Done early: the line playing finishes, the
##   step's other lines are dropped, and the next step starts (its first
##   lines react to it: "Bullseye!").
## - A step's reminder 12 s after its lines end, then every 25 s (Q8).
## - Lines move on when the voice ends (Q25); the box stays up as long as a
##   line runs (the longest are ~7.5 s).
## - The player's own driver stays quiet (Q24); the music dips under them.
## - The goodbye lines, then back to the mode's menu with the checkmark.

## (Tests) Lines take a moment, not their voice's length.
static var test_fast := false

## (Rauel, Nov 25) Lines that only react to the step before: skipped when a
## step is restarted (Q33/Q37).
const REACTIONS := ["tut_racing_21", "tut_racing_22", "tut_racing_39", "tut_racing_40", "tut_battle_26", "tut_battle_27"]

const REMIND_FIRST := 12.0
const REMIND_EVERY := 25.0
const BOX := Rect2(400, 12, 750, 126)   # (between the HUDs' top-left and top-right panels, at 1600 x 900)
const FACE := 100.0

var manager: Node
var mode := ""
var steps: Array = []
var step := -1
var phase := "intro"       # intro, step, goodbye, done
var adapter: TutorialMode
## Lines to play, in order: [speaker, mood, text, file].
var queue: Array = []
var playing: Array = []
var _line_t := 0.0
var _line_len := 0.0
var _lines_over := false     # the step's own lines have all played
var _wait := 0.0             # since the step's lines ended
var _next_reminder := REMIND_FIRST
var _step_done := false
var _hold := false
var reminders_played := 0    # (tests)
var lines_played: Array = [] # (tests) every file played, in order

var _layer: CanvasLayer
var _box: Panel
var _face: TextureRect
var _text: Label
var _screen: Label
var _voice: AudioStreamPlayer


func _ready() -> void:
	steps = (Tutorial.data(mode).get("steps", []) as Array)
	DriverVoice.muted = true
	adapter = _make_adapter()
	adapter.runner = self
	adapter.manager = manager
	_build_box()
	TourVoice.ensure_buses()
	_voice = AudioStreamPlayer.new()
	_voice.bus = TourVoice.BUS
	add_child(_voice)
	add_child(adapter)
	adapter.setup()
	_begin.call_deferred()


func _make_adapter() -> TutorialMode:
	match mode:
		"racing":
			return load("res://scripts/tutorial/tutorial_racing.gd").new()
		"battle":
			return load("res://scripts/tutorial/tutorial_battle.gd").new()
		"basher":
			return load("res://scripts/tutorial/tutorial_basher.gd").new()
	return load("res://scripts/tutorial/tutorial_wheelball.gd").new()


func _exit_tree() -> void:
	DriverVoice.muted = false


func _begin() -> void:
	# (The mode makes its cars a frame or two after the level loads.)
	while adapter.car() == null and is_inside_tree():
		await get_tree().physics_frame
	# (Racing's final lap is a fresh race, and "Restart this step": straight
	# back into that step.)
	if Tutorial.resume != "":
		var at := step_index(Tutorial.resume)
		Tutorial.resume = ""
		if at >= 0:
			_start_step(at, true)
			return
	phase = "intro"
	hold(true)
	queue.append_array(Tutorial.data(mode).get("intro", []))


func step_index(id: String) -> int:
	for i in steps.size():
		if str(steps[i].id) == id:
			return i
	return -1


func step_id() -> String:
	return str(steps[step].id) if step >= 0 and step < steps.size() else ""


## Hold the car still (the intro) or let it go.
func hold(on: bool) -> void:
	_hold = on
	adapter.hold(on)


## Add a line (an id like "tut_racing_43") to play next.
func say(file: String) -> void:
	for l in _all_lines():
		if str(l[3]) == file:
			queue.append(l)
			return


func _all_lines() -> Array:
	var d := Tutorial.data(mode)
	var out: Array = (d.get("intro", []) as Array).duplicate()
	for s in steps:
		out.append_array(s.lines)
		out.append_array(s.reminder)
	out.append_array(d.get("goodbye", []))
	return out


func _start_step(i: int, resumed := false) -> void:
	if step >= 0 and step < steps.size():
		adapter.end_step(step_id())
	step = i
	phase = "step"
	_lines_over = false
	_step_done = false
	_wait = 0.0
	_next_reminder = REMIND_FIRST
	var s: Dictionary = steps[i]
	_screen.text = str(s.screen)
	var ls := adapter.step_lines(str(s.id), s.lines, resumed)
	if resumed:
		ls = ls.filter(func(l): return not REACTIONS.has(str(l[3])))
	queue.append_array(ls)
	adapter.begin_step(str(s.id), resumed)


func _goodbye() -> void:
	if step >= 0:
		adapter.end_step(step_id())
	phase = "goodbye"
	_screen.text = ""
	queue.append_array(Tutorial.data(mode).get("goodbye", []))


## The step's done (TutorialMode says so, or the tests).
func complete_step() -> void:
	if phase != "step" or _step_done:
		return
	_step_done = true
	# The step's own lines that haven't started yet are dropped.
	var mine: Array = (steps[step].lines as Array) + (steps[step].reminder as Array)
	queue = queue.filter(func(l): return not mine.has(l))


func _physics_process(delta: float) -> void:
	if _hold:
		adapter.hold(true)
	_tick_line(delta)
	if phase == "step" and not _step_done:
		if adapter.check(step_id(), delta):
			complete_step()
		elif _lines_over and playing.is_empty():
			_wait += delta
			if _wait >= _next_reminder and adapter.reminder_ok(step_id()):
				_next_reminder = _wait + REMIND_EVERY
				reminders_played += 1
				queue.append_array(steps[step].reminder)
	if not playing.is_empty() or not queue.is_empty():
		return
	# Nothing playing and nothing queued.
	match phase:
		"intro":
			hold(false)
			_start_step(0)
		"step":
			if _step_done:
				if adapter.after_step(step_id()):
					return   # (the mode moves on by itself: Racing's final lap)
				if step + 1 < steps.size():
					_start_step(step + 1)
				else:
					_goodbye()
			elif not _lines_over:
				_lines_over = true
				adapter.lines_over(step_id())
		"goodbye":
			phase = "done"
			adapter.end_step("")
			Tutorial.leave(get_tree(), true)


# ------------------------------------------------------------ lines
func _tick_line(delta: float) -> void:
	if not playing.is_empty():
		_line_t += delta
		var voiced := _voice.stream != null
		if (voiced and not _voice.playing and _line_t > 0.15) or (not voiced and _line_t >= _line_len) or _line_t > 12.0:
			playing = []
	if playing.is_empty() and not queue.is_empty():
		_play(queue.pop_front())


func _play(l: Array) -> void:
	playing = l
	lines_played.append(str(l[3]))
	_line_t = 0.0
	var who := str(l[0])
	var did := str(StoryRacing.SPEAKERS.get(who, ""))
	if did != "":
		var at := AtlasTexture.new()
		at.atlas = ReactionArt.sheet(str(l[1]))
		at.region = ReactionArt.portrait(did, str(l[1]))
		_face.texture = at
	_text.text = "%s: %s" % [who.capitalize(), str(l[2])]
	_box.visible = true
	var path := Tutorial.VOICE % str(l[3])
	_voice.stream = load(path) if ResourceLoader.exists(path) and not test_fast else null
	_line_len = _voice.stream.get_length() if _voice.stream else (0.05 if test_fast else 2.0 + str(l[2]).length() * 0.05)
	if _voice.stream:
		_voice.play()
	var music := get_node_or_null("/root/Music")
	if music and music.has_method("duck"):
		music.duck(_line_len, -8.0)


func _build_box() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 6
	add_child(_layer)
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(root)
	var at := BOX
	at.position.y = adapter.box_top()
	_box = PRUI.panel(root, at, Color(0.03, 0.03, 0.06, 0.82), PRUI.ORANGE)
	_box.visible = false
	var frame := PRUI.panel(_box, Rect2(12, 13, FACE, FACE), Color(0, 0, 0, 0.5), PRUI.AMBER)
	_face = TextureRect.new()
	_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_face.position = Vector2(3, 3)
	_face.size = Vector2(FACE - 6, FACE - 6)
	frame.add_child(_face)
	_text = PRUI.label(_box, "", 24, "medium", Color.WHITE)
	_text.position = Vector2(126, 10)
	_text.size = Vector2(BOX.size.x - 140, 72)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_screen = PRUI.label(_box, "", 18, "medium", PRUI.AMBER)
	_screen.position = Vector2(126, 86)
	_screen.size = Vector2(BOX.size.x - 140, 30)
	_screen.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_screen.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_screen.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


## (Basher Park's special step) Different text under the line.
func set_screen(t: String) -> void:
	_screen.text = t
