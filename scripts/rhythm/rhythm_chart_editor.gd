extends Control
## Rhythm mode charting tool (dev only, Oct 13, 2026).
##
## Record: play the song (Enter), press R, and tap the lane buttons along with
## it; each tap becomes a note, corrected by your saved calibration offset.
## Tidy: notes sit on a timeline (time left to right, lanes top to bottom)
## with the beat grid from the chart's BPM and first beat.
##
## Mouse: click a note to select (Shift adds), drag to move it in time and
## lane (snaps to the grid unless Snap is off), drag on empty space to box-
## select, click empty space to move the playhead, double-click to add a
## note, right-click to delete, wheel to scroll, Ctrl+wheel to zoom.
## Keys: Enter play/pause · R record · , . nudge 10 ms (Shift 1 ms, Ctrl one
## grid step) · Up/Down change lane · Q snap to grid · Delete · Left/Right
## move a beat (Shift: a bar) · Home/End · Ctrl+A/Z/Y/S · T play-test from
## the playhead.
##
## Saves to assets/rhythm/charts/<song id>.json from the editor (an exported
## dev build saves to user://rhythm_charts/ instead; see RhythmChart).
##
## Boost phrases (Oct 16) show as cyan bands. P turns the selected notes
## into a boost phrase, or removes the phrases they're in. A chart with no
## phrases of its own has automatic ones; the first P edit keeps those as
## real phrases you can change.

const RULER_H := 40.0
const NOTE_W := 14.0
const MIN_PPS := 30.0
const MAX_PPS := 1600.0
const SNAPS := [["Snap: off", 0], ["Snap: 1 beat", 1], ["Snap: 1/2", 2], ["Snap: 1/4", 4], ["Snap: 1/3", 3]]
const MAX_UNDO := 60

## Kept across a play-test so unsaved work survives the trip.
static var _carry_playhead := 0.0
static var _carry_view := 0.0
static var _carry_pps := 160.0
static var _carry_dirty := false
static var _carry_snap := 3

var chart: RhythmChart
var clock: RhythmClock
var lanes := RhythmInput.new()
var playhead := 0.0
var view_start := 0.0
var pps := 160.0
var selection: Array[Dictionary] = []
var recording := false
var dirty := false

var _ids: Array = []
var _songs: OptionButton
var _snap: OptionButton
var _bpm: SpinBox
var _first_beat: SpinBox
var _tl: Control
var _status: Label
var _message: Label
var _message_left := 0.0
var _confirm: ConfirmationDialog
var _confirm_action := Callable()
var _confirm_cancel := Callable()
var _undo: Array = []
var _redo: Array = []
var _song_len := 0.0
var _syncing_fields := false

var _drag := false
var _drag_origin := Vector2.ZERO
var _drag_notes: Array = []     # [[note, t, lane], ...]
var _drag_primary := {}
var _drag_moved := false
var _boxing := false
var _box_to := Vector2.ZERO
var _press_pos := Vector2.ZERO
var _font: Font


func _ready() -> void:
	if not RhythmSession.is_dev():
		get_tree().change_scene_to_file.call_deferred(RhythmSession.MAIN_MENU)
		return
	RhythmInput.ensure_actions()
	RhythmSession.silence_game_music(get_tree())
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_font = PRUI.font("heavy")
	_build_ui()
	clock = RhythmClock.new()
	add_child(clock)
	clock.offset = RhythmSave.offset_ms() / 1000.0
	clock.song_finished.connect(_stop)
	var carry := RhythmSession.test_chart
	if carry and carry.song == RhythmSession.song_id:
		_open_song(RhythmSession.song_id, carry)
		playhead = _carry_playhead
		view_start = _carry_view
		pps = _carry_pps
		dirty = _carry_dirty
	else:
		_open_song(RhythmSession.song_id)
	RhythmSession.test_chart = null
	_snap.select(_carry_snap)


# --- Building the screen ------------------------------------------------------

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.04, 0.035, 0.06)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	var bar := HBoxContainer.new()
	bar.position = Vector2(20, 14)
	bar.add_theme_constant_override("separation", 10)
	add_child(bar)
	_songs = OptionButton.new()
	_songs.custom_minimum_size = Vector2(330, 44)
	bar.add_child(_songs)
	for id in RhythmSession.song_ids():
		_ids.append(id)
		_songs.add_item(("● " if RhythmChart.has_chart(id) else "○ ") + RhythmSession.title(id))
	_songs.item_selected.connect(func(i: int): _guard(func(): _open_song(str(_ids[i])), func(): _songs.select(_ids.find(chart.song))))
	_label(bar, "BPM")
	_bpm = _spin(bar, 30.0, 300.0, 0.01, func(v: float): _set_field("bpm", v))
	_label(bar, "First beat")
	_first_beat = _spin(bar, 0.0, 30.0, 0.001, func(v: float): _set_field("first_beat", v))
	_snap = OptionButton.new()
	_snap.custom_minimum_size = Vector2(150, 44)
	for s in SNAPS:
		_snap.add_item(s[0])
	_snap.item_selected.connect(_on_snap_selected)
	bar.add_child(_snap)
	_button(bar, "Save", _save)
	_button(bar, "Play-test", _play_test)
	_button(bar, "Back", func(): _guard(_leave))

	_status = PRUI.label(self, "", 20, "medium", PRUI.DIM)
	_status.position = Vector2(22, 66)
	_status.size = Vector2(1560, 28)
	_message = PRUI.label(self, "", 20, "heavy", PRUI.AMBER, HORIZONTAL_ALIGNMENT_RIGHT)
	_message.position = Vector2(820, 66)
	_message.size = Vector2(760, 28)

	_tl = Control.new()
	_tl.position = Vector2(20, 100)
	_tl.size = Vector2(1560, 600)
	_tl.clip_contents = true
	_tl.focus_mode = Control.FOCUS_CLICK
	_tl.draw.connect(_draw_timeline)
	_tl.gui_input.connect(_timeline_input)
	add_child(_tl)

	var help := PRUI.label(self, "Enter play/pause  ·  R record (tap D F Space J K / LB, D-pad right, X, RB, B)  ·  T play-test from the playhead  ·  Ctrl+S save  ·  Ctrl+Z undo  ·  Ctrl+Y redo\n"
		+ "Click select (Shift adds)  ·  drag move  ·  drag on empty box-select  ·  double-click add  ·  right-click delete  ·  wheel scroll, Ctrl+wheel zoom\n"
		+ ", .  nudge 10 ms (Shift 1 ms, Ctrl one grid step)  ·  Up/Down lane  ·  Q snap selection  ·  P boost phrase  ·  Del delete  ·  Left/Right a beat (Shift a bar)  ·  Ctrl+A all  ·  Esc deselect", 19, "body", PRUI.DIM)
	help.position = Vector2(22, 716)
	help.size = Vector2(1560, 100)
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	_confirm = ConfirmationDialog.new()
	_confirm.dialog_text = "This chart has unsaved changes. Discard them?"
	_confirm.ok_button_text = "Discard"
	_confirm.confirmed.connect(_on_confirmed)
	_confirm.canceled.connect(_on_canceled)
	add_child(_confirm)


func _label(parent: Node, text: String) -> void:
	var l := PRUI.label(parent, text, 20, "heavy", PRUI.DIM)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER


func _spin(parent: Node, lo: float, hi: float, step: float, on_change: Callable) -> SpinBox:
	var s := SpinBox.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.custom_minimum_size = Vector2(130, 44)
	s.value_changed.connect(on_change)
	parent.add_child(s)
	return s


func _button(parent: Node, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(110, 44)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(action)
	parent.add_child(b)
	return b


# --- Files ------------------------------------------------------------------------

func _open_song(id: String, existing: RhythmChart = null) -> void:
	_stop()
	chart = existing if existing else RhythmChart.load_song(id)
	if chart == null:
		chart = RhythmChart.blank(id)
	RhythmSession.song_id = id
	var stream := RhythmSession.load_song(id)
	clock.set_stream(stream)
	_song_len = clock.length()
	selection.clear()
	_undo.clear()
	_redo.clear()
	dirty = false
	playhead = 0.0
	view_start = 0.0
	_songs.select(_ids.find(id))
	_syncing_fields = true
	_bpm.value = chart.bpm
	_first_beat.value = chart.first_beat
	_syncing_fields = false
	if stream == null:
		_say("Can't load the audio for " + id)


func _save() -> void:
	if chart.source.begins_with("Auto first pass"):
		chart.source = "Charted by Rauel in the charting tool (started from the auto first pass)."
	elif chart.source == "":
		chart.source = "Charted by Rauel in the charting tool."
	var err := chart.save()
	if err != OK:
		_say("Save failed (%s)" % error_string(err))
		return
	dirty = false
	_songs.set_item_text(_ids.find(chart.song), "● " + RhythmSession.title(chart.song))
	_say("Saved " + chart.path)


func _play_test() -> void:
	_stop()
	RhythmSession.test_chart = chart
	RhythmSession.start_time = maxf(playhead, 0.0)
	RhythmSession.return_scene = RhythmSession.EDITOR_SCENE
	_carry_playhead = playhead
	_carry_view = view_start
	_carry_pps = pps
	_carry_dirty = dirty
	get_tree().change_scene_to_file(RhythmSession.GAME_SCENE)


func _leave() -> void:
	_stop()
	RhythmSession.test_chart = null
	RhythmSession.start_time = 0.0
	RhythmSession.return_scene = RhythmSession.DEV_SCENE
	_carry_dirty = false
	get_tree().change_scene_to_file(RhythmSession.DEV_SCENE)


## Run `action`, asking first if there are unsaved changes (`cancel` runs if
## the player keeps them).
func _guard(action: Callable, cancel := Callable()) -> void:
	if not dirty:
		action.call()
		return
	_confirm_action = action
	_confirm_cancel = cancel
	_confirm.popup_centered()


func _on_confirmed() -> void:
	if _confirm_action.is_valid():
		_confirm_action.call()


func _on_canceled() -> void:
	if _confirm_cancel.is_valid():
		_confirm_cancel.call()


func _on_snap_selected(i: int) -> void:
	_carry_snap = i
	_tl.queue_redraw()


func _set_field(field: String, v: float) -> void:
	if _syncing_fields or chart == null:
		return
	chart.set(field, v)
	dirty = true
	_tl.queue_redraw()


func _say(text: String) -> void:
	_message.text = text
	_message_left = 4.0


# --- Playback and recording -----------------------------------------------------

func _toggle_play() -> void:
	if clock.state == RhythmClock.PLAYING or clock.state == RhythmClock.LEAD_IN:
		_stop()
	else:
		_play_from(playhead)


func _play_from(t: float) -> void:
	if clock.player.stream == null:
		return
	clock.start(clampf(t, 0.0, maxf(_song_len - 0.05, 0.0)), 0.0)


func _stop() -> void:
	if clock and clock.state != RhythmClock.IDLE:
		playhead = maxf(clock.time(), 0.0) if clock.state != RhythmClock.DONE else _song_len
		clock.stop()
	if recording:
		recording = false
		_say("Recording stopped")


func _toggle_record() -> void:
	if recording:
		recording = false
		_say("Recording stopped")
		return
	_push_undo()
	recording = true
	lanes.release_all()
	if clock.state != RhythmClock.PLAYING:
		_play_from(playhead)
	_say("Recording: tap the lanes")


func _record_tap(lane: int) -> void:
	var t := clock.time()
	if t < 0.0:
		return
	var i := _lower_bound(t - 0.03)
	while i < chart.notes.size() and float(chart.notes[i].t) <= t + 0.03:
		if int(chart.notes[i].lane) == lane:
			return   # already a note here
		i += 1
	var n := {"t": snappedf(t, 0.001), "lane": lane}
	chart.notes.insert(_lower_bound(n.t), n)
	dirty = true


func _process(delta: float) -> void:
	if clock == null:
		return
	if clock.state == RhythmClock.PLAYING or clock.state == RhythmClock.LEAD_IN:
		playhead = clock.time()
		var span := _view_len()
		if playhead > view_start + span * 0.85 or playhead < view_start:
			view_start = maxf(playhead - span * 0.15, 0.0)
	if _message_left > 0.0:
		_message_left -= delta
		if _message_left <= 0.0:
			_message.text = ""
	_status.text = "%s  ·  %s / %s  ·  %d notes%s%s%s" % [
		chart.path if chart.path != "" else "new chart (not saved yet)",
		RhythmSession.clock_text(playhead), RhythmSession.clock_text(_song_len, false), chart.notes.size(),
		"  ·  %d selected" % selection.size() if not selection.is_empty() else "",
		"  ·  UNSAVED" if dirty else "", "  ·  ● REC" if recording else ""]
	_tl.queue_redraw()


# --- Keys ---------------------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if chart == null or _confirm.visible:
		return
	if get_viewport().gui_get_focus_owner() is LineEdit:
		return
	var lane := lanes.pressed_lane(event)
	if lane >= 0:
		get_viewport().set_input_as_handled()
		if recording and clock.state == RhythmClock.PLAYING:
			_record_tap(lane)
		return
	if not (event is InputEventKey) or not event.pressed:
		return
	var k := event as InputEventKey
	var ctrl := k.ctrl_pressed or k.meta_pressed
	var handled := true
	match k.keycode:
		KEY_ENTER, KEY_KP_ENTER:
			_toggle_play()
		KEY_R:
			_toggle_record()
		KEY_T:
			_play_test()
		KEY_DELETE, KEY_BACKSPACE:
			_delete_selection()
		KEY_COMMA, KEY_PERIOD:
			var dir := -1.0 if k.keycode == KEY_COMMA else 1.0
			var step := chart.grid_step(maxi(_snap_division(), 1)) if ctrl else (0.001 if k.shift_pressed else 0.01)
			_nudge(dir * step)
		KEY_UP, KEY_DOWN:
			_move_lanes(-1 if k.keycode == KEY_UP else 1)
		KEY_LEFT, KEY_RIGHT:
			var beat := chart.grid_step(1) if chart.bpm > 0.0 else 0.5
			var t := playhead + (-1.0 if k.keycode == KEY_LEFT else 1.0) * beat * (4.0 if k.shift_pressed else 1.0)
			_seek(t)
		KEY_HOME:
			_seek(0.0)
		KEY_END:
			_seek(chart.end_time())
		KEY_Q:
			_snap_selection()
		KEY_P:
			_toggle_boost_phrase()
		KEY_EQUAL, KEY_KP_ADD:
			_zoom(1.25, _tl.size.x * 0.5)
		KEY_MINUS, KEY_KP_SUBTRACT:
			_zoom(0.8, _tl.size.x * 0.5)
		KEY_ESCAPE:
			if selection.is_empty():
				handled = false
			selection.clear()
		KEY_A when ctrl:
			selection.assign(chart.notes)
		KEY_Z when ctrl:
			if k.shift_pressed:
				_redo_step()
			else:
				_undo_step()
		KEY_Y when ctrl:
			_redo_step()
		KEY_S when ctrl:
			_save()
		_:
			handled = false
	if handled:
		get_viewport().set_input_as_handled()


func _seek(t: float) -> void:
	playhead = clampf(t, 0.0, maxf(_song_len, chart.end_time()))
	if clock.state == RhythmClock.PLAYING:
		_play_from(playhead)
	var span := _view_len()
	if playhead < view_start or playhead > view_start + span:
		view_start = maxf(playhead - span * 0.3, 0.0)


func _snap_division() -> int:
	return int(SNAPS[_snap.selected][1])


# --- Editing ------------------------------------------------------------------------

func _snapshot() -> Dictionary:
	return {"notes": chart.duplicate_notes(), "boost": chart.boost.duplicate(true), "auto": chart.boost_auto}


func _push_undo() -> void:
	_undo.append(_snapshot())
	if _undo.size() > MAX_UNDO:
		_undo.pop_front()
	_redo.clear()


func _restore(snap: Dictionary) -> void:
	chart.notes.clear()
	for n in snap.notes:
		chart.notes.append(n)
	chart.boost = snap.boost
	chart.boost_auto = snap.auto
	selection.clear()
	dirty = true


func _undo_step() -> void:
	if _undo.is_empty():
		_say("Nothing to undo")
		return
	_redo.append(_snapshot())
	_restore(_undo.pop_back())


func _redo_step() -> void:
	if _redo.is_empty():
		return
	_undo.append(_snapshot())
	_restore(_redo.pop_back())


func _delete_selection() -> void:
	if selection.is_empty():
		return
	_push_undo()
	for n in selection:
		chart.notes.erase(n)
	selection.clear()
	dirty = true


func _nudge(dt: float) -> void:
	if selection.is_empty():
		return
	_push_undo()
	for n in selection:
		n.t = snappedf(maxf(float(n.t) + dt, 0.0), 0.001)
	chart.sort()
	dirty = true


func _move_lanes(d: int) -> void:
	if selection.is_empty():
		return
	_push_undo()
	for n in selection:
		n.lane = clampi(int(n.lane) + d, 0, RhythmChart.LANES - 1)
	dirty = true


## P: make the selected notes a boost phrase, or remove the phrases they're in.
func _toggle_boost_phrase() -> void:
	if selection.is_empty():
		_say("Select notes first, then P makes them a boost phrase")
		return
	var t0 := INF
	var t1 := -INF
	for n in selection:
		t0 = minf(t0, float(n.t))
		t1 = maxf(t1, float(n.t))
	_push_undo()
	chart.boost_auto = false
	var kept: Array = []
	for ph in chart.boost:
		if float(ph[1]) < t0 or float(ph[0]) > t1:
			kept.append(ph)
	if kept.size() < chart.boost.size():
		chart.boost = kept
		_say("Boost phrase removed")
	else:
		kept.append([snappedf(t0 - 0.01, 0.001), snappedf(t1 + 0.01, 0.001)])
		kept.sort_custom(func(a, b): return a[0] < b[0])
		chart.boost = kept
		_say("Boost phrase: %d notes" % selection.size())
	dirty = true


func _snap_selection() -> void:
	var div := maxi(_snap_division(), 1)
	if selection.is_empty():
		_say("Select notes first (Ctrl+A for all)")
		return
	_push_undo()
	for n in selection:
		n.t = snappedf(maxf(chart.snap_time(float(n.t), div), 0.0), 0.001)
	chart.sort()
	dirty = true
	_say("Snapped %d notes to 1/%d beat" % [selection.size(), div])


# --- Timeline -----------------------------------------------------------------------

func _view_len() -> float:
	return _tl.size.x / pps


func _row_h() -> float:
	return (_tl.size.y - RULER_H) / RhythmChart.LANES


func _x_of(t: float) -> float:
	return (t - view_start) * pps


func _t_of(x: float) -> float:
	return view_start + x / pps


func _note_rect(n: Dictionary) -> Rect2:
	var rh := _row_h()
	return Rect2(_x_of(float(n.t)) - NOTE_W * 0.5, RULER_H + int(n.lane) * rh + 8.0, NOTE_W, rh - 16.0)


## First note index at or after time t.
func _lower_bound(t: float) -> int:
	var lo := 0
	var hi := chart.notes.size()
	while lo < hi:
		var mid := (lo + hi) / 2
		if float(chart.notes[mid].t) < t:
			lo = mid + 1
		else:
			hi = mid
	return lo


func _note_at(pos: Vector2) -> Dictionary:
	var t := _t_of(pos.x)
	var slack := (NOTE_W * 0.5 + 3.0) / pps
	var i := _lower_bound(t - slack)
	while i < chart.notes.size() and float(chart.notes[i].t) <= t + slack:
		if _note_rect(chart.notes[i]).grow(3.0).has_point(pos):
			return chart.notes[i]
		i += 1
	return {}


func _zoom(factor: float, at_x: float) -> void:
	var t := _t_of(at_x)
	pps = clampf(pps * factor, MIN_PPS, MAX_PPS)
	view_start = maxf(t - at_x / pps, 0.0)


func _timeline_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		var ctrl := mb.ctrl_pressed or mb.meta_pressed
		if mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			var up := mb.button_index == MOUSE_BUTTON_WHEEL_UP
			if ctrl:
				_zoom(1.15 if up else 1.0 / 1.15, mb.position.x)
			else:
				view_start = maxf(view_start + (-1.0 if up else 1.0) * _view_len() * 0.1, 0.0)
			_tl.accept_event()
			return
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
			var n := _note_at(mb.position)
			if not n.is_empty():
				_push_undo()
				chart.notes.erase(n)
				selection.erase(n)
				dirty = true
			_tl.accept_event()
			return
		if mb.button_index != MOUSE_BUTTON_LEFT:
			return
		_tl.accept_event()
		if mb.pressed:
			_press_pos = mb.position
			var n := _note_at(mb.position)
			if mb.double_click and n.is_empty() and mb.position.y > RULER_H:
				_add_note_at(mb.position)
				return
			if not n.is_empty():
				if mb.shift_pressed:
					if selection.has(n):
						selection.erase(n)
					else:
						selection.append(n)
					return
				if not selection.has(n):
					selection.assign([n])
				_drag = true
				_drag_moved = false
				_drag_origin = mb.position
				_drag_primary = n
				_drag_notes.clear()
				for s in selection:
					_drag_notes.append([s, float(s.t), int(s.lane)])
			else:
				if not mb.shift_pressed:
					selection.clear()
				_boxing = true
				_box_to = mb.position
		else:
			if _drag:
				_drag = false
				if _drag_moved:
					chart.sort()
			elif _boxing:
				_boxing = false
				if mb.position.distance_to(_press_pos) < 4.0:
					_seek(_t_of(mb.position.x))
				else:
					_box_select(Rect2(_press_pos, mb.position - _press_pos).abs())
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if _drag:
			_drag_to(mm.position)
		elif _boxing:
			_box_to = mm.position


func _add_note_at(pos: Vector2) -> void:
	var lane := clampi(int((pos.y - RULER_H) / _row_h()), 0, RhythmChart.LANES - 1)
	var t := maxf(chart.snap_time(_t_of(pos.x), _snap_division()), 0.0)
	_push_undo()
	var n := {"t": snappedf(t, 0.001), "lane": lane}
	chart.notes.insert(_lower_bound(n.t), n)
	selection.assign([n])
	dirty = true


func _drag_to(pos: Vector2) -> void:
	var d := pos - _drag_origin
	if not _drag_moved:
		if d.length() < 3.0:
			return
		_push_undo()
		_drag_moved = true
	var dt := d.x / pps
	var base := 0.0
	var dl := int(round(d.y / _row_h()))
	for e in _drag_notes:
		if e[0] == _drag_primary:
			base = e[1]
	var new_t := chart.snap_time(base + dt, _snap_division())
	var shift := new_t - base
	for e in _drag_notes:
		var n: Dictionary = e[0]
		n.t = snappedf(maxf(float(e[1]) + shift, 0.0), 0.001)
		n.lane = clampi(int(e[2]) + dl, 0, RhythmChart.LANES - 1)
	dirty = true


func _box_select(r: Rect2) -> void:
	var i := _lower_bound(_t_of(r.position.x))
	var t_end := _t_of(r.end.x)
	while i < chart.notes.size() and float(chart.notes[i].t) <= t_end:
		var n: Dictionary = chart.notes[i]
		if r.intersects(_note_rect(n)) and not selection.has(n):
			selection.append(n)
		i += 1


func _draw_timeline() -> void:
	var w := _tl.size.x
	var h := _tl.size.y
	var rh := _row_h()
	_tl.draw_rect(Rect2(0, 0, w, h), Color(0.07, 0.065, 0.09))
	for lane in RhythmChart.LANES:
		var y := RULER_H + lane * rh
		var c := RhythmSession.LANE_COLORS[lane]
		_tl.draw_rect(Rect2(0, y, w, rh), Color(c, 0.05 if lane % 2 == 0 else 0.08))
		_tl.draw_rect(Rect2(0, y, 5, rh), c)
	_tl.draw_rect(Rect2(0, 0, w, RULER_H), Color(0.03, 0.03, 0.04))
	if _song_len > 0.0:
		var end_x := _x_of(_song_len)
		if end_x < w:
			_tl.draw_rect(Rect2(end_x, RULER_H, w - end_x, h - RULER_H), Color(0, 0, 0, 0.5))
	var t0 := view_start
	var t1 := _t_of(w)
	# Beat grid: subdivisions faint, beats brighter, bars brightest.
	if chart.bpm > 0.0:
		var div := maxi(_snap_division(), 1)
		var step := chart.grid_step(div)
		if step * pps >= 6.0:
			var k := ceili((t0 - chart.first_beat) / step)
			var t := chart.first_beat + k * step
			while t <= t1:
				var x := _x_of(t)
				var on_beat := posmod(k, div) == 0
				var on_bar := on_beat and posmod(k / div, 4) == 0
				_tl.draw_line(Vector2(x, RULER_H), Vector2(x, h), Color(1, 1, 1, 0.22 if on_bar else (0.1 if on_beat else 0.04)), 2.0 if on_bar else 1.0)
				k += 1
				t += step
	# Ruler.
	var tick := 0.1
	for s in [0.1, 0.25, 0.5, 1.0, 2.0, 5.0, 10.0, 30.0]:
		tick = s
		if s * pps >= 80.0:
			break
	var tt := ceilf(t0 / tick) * tick
	while tt <= t1:
		var x := _x_of(tt)
		_tl.draw_line(Vector2(x, RULER_H - 10), Vector2(x, RULER_H), Color(1, 1, 1, 0.5), 1.0)
		_tl.draw_string(_font, Vector2(x + 4, RULER_H - 14), RhythmSession.clock_text(tt, tick < 1.0), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.6))
		tt += tick
	# Boost phrases (cyan bands; dimmer while they're the automatic ones).
	for ph in chart.boost:
		var bx0 := _x_of(float(ph[0]))
		var bx1 := _x_of(float(ph[1]))
		if bx1 < 0.0 or bx0 > w:
			continue
		var band := Rect2(bx0 - NOTE_W, RULER_H, bx1 - bx0 + NOTE_W * 2.0, h - RULER_H)
		_tl.draw_rect(band, Color(0.35, 0.85, 1.0, 0.07 if chart.boost_auto else 0.14))
		_tl.draw_rect(Rect2(band.position.x, RULER_H - 6, band.size.x, 6), Color(0.35, 0.85, 1.0, 0.5 if chart.boost_auto else 0.95))
	# Notes.
	var i := _lower_bound(t0 - 0.05)
	while i < chart.notes.size() and float(chart.notes[i].t) <= t1 + 0.05:
		var n: Dictionary = chart.notes[i]
		var r := _note_rect(n)
		var c := RhythmSession.LANE_COLORS[int(n.lane)]
		_tl.draw_rect(r, c)
		if selection.has(n):
			_tl.draw_rect(r.grow(3.0), Color.WHITE, false, 3.0)
		i += 1
	# Box selection.
	if _boxing and _box_to.distance_to(_press_pos) >= 4.0:
		var br := Rect2(_press_pos, _box_to - _press_pos).abs()
		_tl.draw_rect(br, Color(1, 1, 1, 0.08))
		_tl.draw_rect(br, Color(1, 1, 1, 0.5), false, 1.0)
	# Playhead.
	var px := _x_of(playhead)
	var pc := Color(1, 0.25, 0.25) if recording else PRUI.ORANGE
	_tl.draw_line(Vector2(px, 0), Vector2(px, h), pc, 2.0)
	_tl.draw_colored_polygon(PackedVector2Array([Vector2(px - 7, 0), Vector2(px + 7, 0), Vector2(px, 10)]), pc)
