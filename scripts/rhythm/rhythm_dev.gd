extends Control
## Music Mode's song menu (Oct 17, 2026; was a test launcher with a
## drop-down, Oct 13). Reached from the main menu (Early Access) or
## Settings > Music Mode, in every build.
##
## Left: the songs with a chart whose level is in this build, one page at
## a time (Nov 2, Rauel): the five cups in order (the menu song with the
## Initiate Cup), then Battlesville, Basher Park and WheelBall; each with the
## best stars earned on it; locked ones (RhythmUnlocks, Oct 17) say how to
## unlock them and can't be played (except in dev runs). Right: the chosen
## song (place, length, tempo), the three difficulties with their note
## counts (RhythmDifficulty), the best score and stars for the chosen
## difficulty (RhythmSave), and Play. Behind it all, the Summers Brew cafe,
## dark, nobody on stage, a few customers wandering (RhythmStage3D's idle
## mode; built once: no loading between songs), while a preview plays.
##
## Controls: up / down choose a song; LB / RB (or Q / E) the page; left /
## right the difficulty; A or Enter plays; Y or C calibrates; Back or Esc
## goes back to who's playing. The
## charting tool (X) and "Record a WheelBall match" are dev tools (editor,
## or a build run with `-- --dev`; Rauel, Oct 17).

const RECORD_WHEELBALL := "res://scenes/rhythm/record_wheelball.tscn"
const BattleSelect := preload("res://scripts/battle/battle_select.gd")
const BasherSelect := preload("res://scripts/stunt/basher_select.gd")
const LIST_W := 660.0
const ROW_H := 62.0
## Seconds a song has to stay chosen before its preview starts.
const PREVIEW_WAIT := 0.35
const PREVIEW_LEN := 24.0

var _ids: Array = []          # the songs on the page shown
var _rows := {}               # song id -> its row Button (the page shown)
var _pages: Array = []        # {name, ids}
var _page := 0
var _page_label: Label
var _list: VBoxContainer
var _scroll: ScrollContainer
var _selected := ""
var _level := "normal"
var _chart: RhythmChart

# The right-hand panel.
var _place_label: Label
var _title_label: Label
var _credit_label: Label
var _info_label: Label
var _level_buttons := {}      # level -> Button
var _level_counts := {}       # level -> Label
var _best_stars: RhythmStars
var _best_label: Label
var _play: Button
var _calibrate: Button
## (Nov 5) Set Up Playlist: the songs picked so far, under the Add button.
var _playlist_label: Label

# Preview and the cafe behind.
var _preview: AudioStreamPlayer
var _preview_from := 0.0
var _preview_t := 0.0
var _wait := 0.0
var _t := 0.0
var _lounge: RhythmStage3D


func _ready() -> void:
	# (Nov 3) Back from a 5-star song with the Wheel-Ball story won: Winona
	# joins (WinonaJoin), then this list again.
	if WinonaJoin.check(RhythmSession.DEV_SCENE):
		set_process(false)
		set_process_input(false)
		set_process_unhandled_input(false)
		return
	RhythmInput.ensure_actions()
	RhythmSession.silence_game_music(get_tree())
	RhythmSession.test_chart = null
	RhythmSession.start_time = 0.0
	RhythmSession.return_scene = RhythmSession.DEV_SCENE
	_level = RhythmSession.difficulty if RhythmSession.difficulty in RhythmDifficulty.LEVELS else "normal"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	if RhythmStage3D.is_available():
		_lounge = RhythmStage3D.new()
		_lounge.venue_id = "summers_brew"   # (the song list stays in the cafe)
		_lounge.name = "Lounge"
		add_child(_lounge)
		_lounge.setup_idle()
	else:
		var bg := ColorRect.new()
		bg.name = "Backdrop"
		bg.color = Color(0.045, 0.035, 0.07)
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg)
	_add_shade()

	var pl := RhythmSession.playlist_mode
	RhythmSession.lounge_header(self, "SET UP A PLAYLIST" if pl else ("MUSIC BATTLES" if RhythmSession.battle_mode else "PICK A SONG"))
	_build_list()
	_build_panel()
	var hints := [PRUI.A + ["Play"], ["LB", Color(0.85, 0.85, 0.9), ""], ["RB", Color(0.85, 0.85, 0.9), "Page"], ["◀▶", Color(0.6, 0.6, 0.65), "Difficulty"], PRUI.Y + ["Calibrate"], PRUI.B + ["Change player"]]
	if RhythmSession.battle_mode:
		_play.text = "Battle"
		hints = [PRUI.A + ["Battle"], ["LB", Color(0.85, 0.85, 0.9), ""], ["RB", Color(0.85, 0.85, 0.9), "Page"], ["◀▶", Color(0.6, 0.6, 0.65), "Difficulty"], PRUI.B + ["Change player"]]
	elif pl:
		hints = [PRUI.A + ["Add song"], PRUI.X + ["Start playlist"], ["LB", Color(0.85, 0.85, 0.9), ""], ["RB", Color(0.85, 0.85, 0.9), "Page"], ["◀▶", Color(0.6, 0.6, 0.65), "Difficulty"], PRUI.B + ["Remove last song"]]
		_refresh_playlist()
	elif RhythmSession.is_dev():
		hints.insert(3, PRUI.X + ["Charting tool"])
	PRUI.hint_bar(self, hints)

	_preview = AudioStreamPlayer.new()
	_preview.bus = "Music"
	add_child(_preview)

	var music := get_node_or_null("/root/Music")
	if music:
		music.add_menu_sounds(self)
		# (Nov 23, Rauel Q15) The song list plays only the previews: the
		# Lounge theme fades away here and comes back on the band select.
		music.fade_away(1.0)
	# Open on the page with the last song played, else the first page with
	# an unlocked song.
	var first := ""
	var page := -1
	for i in _pages.size():
		if (_pages[i].ids as Array).has(RhythmSession.song_id):
			first = RhythmSession.song_id
			page = i
	if page < 0:
		for i in _pages.size():
			for id in _pages[i].ids:
				if page < 0 and RhythmUnlocks.unlocked(str(id)):
					first = str(id)
					page = i
	if page < 0 and not _pages.is_empty():
		page = 0
	if page >= 0:
		_show_page(page, first)


# --- Layout --------------------------------------------------------------------

## A dark shade over the footage, strongest behind the list (left), so the
## text reads on any background.
func _add_shade() -> void:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.42, 0.62, 1.0])
	g.colors = PackedColorArray([Color(0.02, 0.015, 0.03, 0.9), Color(0.02, 0.015, 0.03, 0.78), Color(0.02, 0.015, 0.03, 0.5), Color(0.02, 0.015, 0.03, 0.62)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 256
	tex.height = 4
	var shade := TextureRect.new()
	shade.name = "Shade"
	shade.texture = tex
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)


func _build_list() -> void:
	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(56, 192)
	_scroll.size = Vector2(LIST_W + 24, 634)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	add_child(_scroll)
	_list = VBoxContainer.new()
	_list.custom_minimum_size = Vector2(LIST_W, 0)
	_list.add_theme_constant_override("separation", 4)
	_scroll.add_child(_list)
	# The page name, with LB / RB either side.
	_page_label = PRUI.label(self, "", 24, "heavy", PRUI.ORANGE)
	_page_label.position = Vector2(56, 148)
	_page_label.size = Vector2(LIST_W, 36)
	# The pages: the cups in order, then Battlesville, Basher Park, WheelBall,
	# the Finale.
	var ids: Array = []
	for id in RhythmSession.song_ids():
		# (Oct 18, Rauel: songs not unlocked yet don't show at all; dev runs
		# list everything.)
		if RhythmChart.has_chart(id) and RhythmUnlocks.in_build(str(id)) and (RhythmUnlocks.unlocked(str(id)) or RhythmSession.is_dev() or Edition.dev_unlocked()):   # (Nov 17: the developer unlock lists them all)
			ids.append(id)
	_pages = song_pages(ids)


## `ids` in pages: [{name, ids}], the cups in order, then Battlesville,
## Basher Park, WheelBall (empty pages left out). (Nov 9: also the online
## Music Battle lobby's song picker, NetLobby.)
static func song_pages(ids: Array) -> Array:
	var by := {}
	for c in GrandPrix.CUPS:
		by[str(c.name)] = []
	for g in ["Battlesville", "Basher Park", "WheelBall", "Finale"]:
		by[g] = []
	for id in ids:
		var g := _group_of(str(id))
		if g == "Racing":
			# (Nov 28) Racing's credits song with the last cup.
			g = str(GrandPrix.CUPS[-1].name) if str(id) == "credits_racing" else _cup_of(str(id))
		elif g == "More":
			g = str(GrandPrix.CUPS[0].name)   # (the menu song: with the Initiate Cup, Rauel)
		by[g].append(str(id))
	# (The menu song last on its page.)
	var first_page: Array = by[str(GrandPrix.CUPS[0].name)]
	if first_page.has("menu"):
		first_page.erase("menu")
		first_page.append("menu")
	var out: Array = []
	for g in by:
		if not (by[g] as Array).is_empty():
			out.append({"name": g, "ids": by[g]})
	return out


## The cup a racing song's track is in (the Initiate Cup if none).
static func _cup_of(id: String) -> String:
	var from := str(RhythmSurface.for_song(id).get("from", ""))
	for c in GrandPrix.CUPS:
		if (c.tracks as Array).has(from):
			return str(c.name)
	return str(GrandPrix.CUPS[0].name)


## Shows page `i` (wrapping round), with `focus` (or its first song) chosen.
func _show_page(i: int, focus := "") -> void:
	if _pages.is_empty():
		return
	_page = posmod(i, _pages.size())
	for ch in _list.get_children():
		ch.queue_free()
	_ids = []
	_rows = {}
	var pg: Dictionary = _pages[_page]
	_page_label.text = "◀ LB    %s  ·  %d / %d    RB ▶" % [str(pg.name).to_upper(), _page + 1, _pages.size()]
	for id in pg.ids:
		_ids.append(id)
		_rows[id] = _make_row(str(id))
	if not _rows.has(focus):
		focus = str(_ids[0])
	_select(focus)
	(_rows[focus] as Button).grab_focus.call_deferred()
	_scroll_to.call_deferred(focus)


func _make_row(id: String) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(LIST_W, ROW_H)
	b.focus_mode = Control.FOCUS_ALL
	var idle := PRUI.box(Color(1, 1, 1, 0.035), Color(0, 0, 0, 0), 0, 0.0, 4)
	var hot := PRUI.box(Color(1.0, 0.46, 0.07, 0.9), Color(1, 0.8, 0.5, 0.7), 1, 0.0, 4)
	hot.shadow_color = Color(1, 0.4, 0.05, 0.35)
	hot.shadow_size = 8
	b.add_theme_stylebox_override("normal", idle)
	for st in ["hover", "focus", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(st, hot)
	var t := PRUI.label(b, RhythmSession.title(id), 26, "heavy", Color.WHITE)
	t.position = Vector2(18, 6)
	t.size = Vector2(LIST_W - 190, 32)
	t.clip_text = true
	var locked := not RhythmUnlocks.unlocked(id)
	if locked:
		t.add_theme_color_override("font_color", Color(1, 1, 1, 0.45))
	var place := PRUI.label(b, ("LOCKED  ·  " + RhythmUnlocks.how(id)) if locked else _place_name(id), 16, "medium", Color(1, 0.75, 0.4, 0.75) if locked else Color(1, 1, 1, 0.6))
	place.position = Vector2(19, 36)
	place.size = Vector2(LIST_W - 190, 22)
	place.clip_text = true
	var stars := RhythmStars.new()
	stars.star_size = 20.0
	stars.count = RhythmSave.best_stars(id)
	stars.gold = _any_gold(id)
	stars.position = Vector2(LIST_W - 140, (ROW_H - 20) * 0.5)
	stars.size = stars.custom_minimum_size
	b.add_child(stars)
	b.focus_entered.connect(func(): _select(id))
	b.mouse_entered.connect(func(): b.grab_focus())
	b.pressed.connect(_start_game)
	_list.add_child(b)
	return b


func _build_panel() -> void:
	var p := PRUI.panel(self, Rect2(770, 146, 774, 640), Color(0.04, 0.035, 0.05, 0.82), Color(1, 1, 1, 0.08))
	_place_label = PRUI.label(p, "", 20, "heavy", PRUI.ORANGE)
	_place_label.position = Vector2(40, 30)
	_place_label.size = Vector2(700, 28)
	_title_label = PRUI.label(p, "", 58, "display", Color.WHITE)
	_title_label.position = Vector2(38, 58)
	_title_label.size = Vector2(700, 76)
	_title_label.clip_text = true
	_credit_label = PRUI.label(p, "", 22, "medium", PRUI.DIM)
	_credit_label.position = Vector2(40, 134)
	_credit_label.size = Vector2(700, 30)
	_info_label = PRUI.label(p, "", 22, "heavy", Color(1, 1, 1, 0.8))
	_info_label.position = Vector2(40, 170)
	_info_label.size = Vector2(700, 30)

	PRUI.label(p, "DIFFICULTY", 18, "heavy", PRUI.DIM).position = Vector2(40, 226)
	for i in RhythmDifficulty.LEVELS.size():
		var level: String = RhythmDifficulty.LEVELS[i]
		var b := Button.new()
		b.text = RhythmDifficulty.NAMES[level].to_upper()
		b.position = Vector2(40 + i * 236, 254)
		b.size = Vector2(220, 64)
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_override("font", PRUI.font("display"))
		b.add_theme_font_size_override("font_size", 30)
		b.pressed.connect(func(): _set_level(level))
		p.add_child(b)
		_level_buttons[level] = b
		var n := PRUI.label(p, "", 16, "medium", PRUI.DIM, HORIZONTAL_ALIGNMENT_CENTER)
		n.position = Vector2(40 + i * 236, 320)
		n.size = Vector2(220, 24)
		_level_counts[level] = n

	PRUI.label(p, "YOUR BEST", 18, "heavy", PRUI.DIM).position = Vector2(40, 372)
	_best_stars = RhythmStars.new()
	_best_stars.star_size = 40.0
	_best_stars.gap = 8.0
	_best_stars.position = Vector2(40, 402)
	_best_stars.size = _best_stars.custom_minimum_size
	p.add_child(_best_stars)
	_best_label = PRUI.label(p, "", 26, "heavy", Color.WHITE)
	_best_label.position = Vector2(290, 404)
	_best_label.size = Vector2(450, 40)

	var col := VBoxContainer.new()
	col.position = Vector2(40, 470)
	col.add_theme_constant_override("separation", 6)
	p.add_child(col)
	_play = PRUI.menu_button(col, "Play", 694)
	_play.focus_mode = Control.FOCUS_NONE
	_play.add_theme_stylebox_override("normal", _play.get_theme_stylebox("focus"))   # (always lit: it's what A does)
	_play.pressed.connect(_start_game)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	col.add_child(row)
	if RhythmSession.playlist_mode:
		# (Nov 5) The playlist so far, under the Add button (calibrating stays on Y).
		row.visible = false
		_playlist_label = PRUI.label(p, "", 19, "heavy", Color(1, 1, 1, 0.85))
		_playlist_label.position = Vector2(40, 546)
		_playlist_label.size = Vector2(694, 84)
		_playlist_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_calibrate = _small_button(row, "Calibrate timing  (%+d ms)" % int(RhythmSave.offset_ms()), _calibrate_timing)
	if RhythmSession.is_dev():
		_small_button(row, "Charting tool", _charting_tool)
	if RhythmSession.is_dev() and ResourceLoader.exists(RECORD_WHEELBALL):
		_small_button(row, "Record a WheelBall match", func(): _leave(RECORD_WHEELBALL))


func _small_button(parent: Node, text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 40)
	b.add_theme_font_override("font", PRUI.font("heavy"))
	b.add_theme_font_size_override("font_size", 17)
	b.add_theme_stylebox_override("normal", PRUI.box(Color(1, 1, 1, 0.06), Color(1, 1, 1, 0.12), 1, 0.0, 4))
	b.add_theme_stylebox_override("hover", PRUI.box(Color(1.0, 0.46, 0.07, 0.8), Color(1, 0.8, 0.5, 0.6), 1, 0.0, 4))
	b.pressed.connect(on_press)
	parent.add_child(b)
	return b


# --- The chosen song ------------------------------------------------------------

func _select(id: String) -> void:
	if id == _selected:
		return
	_selected = id
	RhythmSession.song_id = id
	_chart = RhythmChart.load_song(id)
	_place_label.text = "%s  ·  %s" % [_group_of(id).to_upper(), _place_name(id).to_upper()]
	_title_label.text = RhythmSession.title(id).to_upper()
	var credit := RhythmSession.credit(id)
	var by := credit.find(" by ")
	_credit_label.text = credit.substr(by + 1) if by >= 0 else credit
	var length := _chart.end_time() if _chart else 0.0
	var stream_len := 0.0
	var s := RhythmSession.load_song(id)
	if s:
		stream_len = s.get_length()
	_info_label.text = "%s  ·  %d BPM" % [RhythmSession.clock_text(maxf(stream_len, length), false), roundi(_chart.bpm if _chart else 0.0)]
	for level in RhythmDifficulty.LEVELS:
		var c := RhythmDifficulty.make(_chart, level)
		(_level_counts[level] as Label).text = "%d notes" % (c.notes.size() if c else 0)
	var how := RhythmUnlocks.how(id)
	if how != "":
		_info_label.text = "LOCKED: " + how + ("   (dev: playable)" if RhythmSession.is_dev() else "")
	_play.disabled = not RhythmUnlocks.playable(id)
	_refresh_level()
	_wait = 0.0
	_preview.stop()


func _set_level(level: String) -> void:
	if not level in RhythmDifficulty.LEVELS:
		return
	_level = level
	RhythmSession.difficulty = level
	_refresh_level()


func _refresh_level() -> void:
	for level in _level_buttons:
		var b := _level_buttons[level] as Button
		var on: bool = level == _level
		var st := PRUI.box(PRUI.ORANGE if on else Color(1, 1, 1, 0.05), Color(1, 0.8, 0.5, 0.7) if on else Color(1, 1, 1, 0.12), 1, PRUI.SKEW, 3)
		for k in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			b.add_theme_stylebox_override(k, st)
		b.add_theme_color_override("font_color", Color.WHITE if on else Color(1, 1, 1, 0.55))
		b.add_theme_color_override("font_hover_color", Color.WHITE)
	var best := RhythmSave.best(_selected, _level)
	_best_stars.count = int(best.get("stars", 0))
	_best_stars.gold = bool(best.get("gold", false))
	if best.is_empty():
		_best_label.text = "Not played yet"
		_best_label.add_theme_color_override("font_color", PRUI.DIM)
	else:
		_best_label.text = "%s  ·  %.1f%%" % [_thousands(int(best.get("score", 0))), float(best.get("accuracy", 0.0))]
		_best_label.add_theme_color_override("font_color", Color.WHITE)


func _scroll_to(id: String) -> void:
	if _rows.has(id):
		_scroll.ensure_control_visible(_rows[id])


# --- Preview and footage ----------------------------------------------------------

func _process(delta: float) -> void:
	_wait += delta
	_t += delta
	if _lounge:
		_lounge.update(_t, delta, false)
	var open := _selected != "" and RhythmUnlocks.playable(_selected)
	if open and not _preview.playing and _wait >= PREVIEW_WAIT and _wait - delta < PREVIEW_WAIT:
		_start_preview()
	if _preview.playing:
		_preview_t = _preview.get_playback_position()
		var into := _preview_t - _preview_from
		_preview.volume_db = linear_to_db(clampf(minf(into / 0.8, (PREVIEW_LEN - into) / 1.5), 0.001, 1.0)) + RhythmSession.MUSIC.song_gain(_preview.stream.resource_path if _preview.stream else "")
		if into >= PREVIEW_LEN:
			_preview.play(_preview_from)


## The song from a bit into it (its first boost phrase, or a third of the
## way in), fading in, then round again.
func _start_preview() -> void:
	var s := RhythmSession.load_song(_selected)
	if s == null:
		return
	_preview.stream = s
	_preview_from = s.get_length() * 0.3
	if _chart and not _chart.boost.is_empty():
		_preview_from = clampf(float(_chart.boost[0][0]) - 2.0, 0.0, maxf(s.get_length() - PREVIEW_LEN, 0.0))
	_preview.volume_db = -60.0
	_preview.play(_preview_from)


# --- Input and leaving -------------------------------------------------------------

## (_input, not _unhandled_input: left / right would otherwise move the
## focus first.)
func _input(event: InputEvent) -> void:
	# (Nov 10, Rauel: the difficulty was too sensitive) One step per push of
	# the stick, here and in the ready room (StickGate).
	if StickGate.repeat(event):
		get_viewport().set_input_as_handled()
		return
	if is_instance_valid(_versus):
		_ready_input(event)
		return
	if RhythmSession.playlist_mode and event.is_action_pressed("ui_cancel") and not RhythmSession.playlist.is_empty():
		# (Nov 5) B takes the last song off the playlist; with none left, back as usual.
		get_viewport().set_input_as_handled()
		RhythmSession.playlist.pop_back()
		_refresh_playlist()
	elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_leave(RhythmSession.BAND_SELECT_SCENE)   # (back to who's playing, Oct 18)
	elif RhythmSession.playlist_mode and ((event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_X) \
			or (event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_X)):
		get_viewport().set_input_as_handled()
		_start_playlist()
	elif (event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode in [KEY_Q, KEY_E]) \
			or (event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]):
		get_viewport().set_input_as_handled()
		var right := (event is InputEventKey and (event as InputEventKey).keycode == KEY_E) or (event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == JOY_BUTTON_RIGHT_SHOULDER)
		_show_page(_page + (1 if right else -1))
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		get_viewport().set_input_as_handled()
		var i := RhythmDifficulty.LEVELS.find(_level) + (1 if event.is_action_pressed("ui_right") else -1)
		_set_level(RhythmDifficulty.LEVELS[clampi(i, 0, RhythmDifficulty.LEVELS.size() - 1)])
	elif (event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_C) \
			or (event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_Y):
		get_viewport().set_input_as_handled()
		_calibrate_timing()
	elif RhythmSession.is_dev() and event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_X:
		get_viewport().set_input_as_handled()
		_charting_tool()


func _start_game() -> void:
	if _selected == "" or not RhythmUnlocks.playable(_selected):
		return
	if RhythmSession.playlist_mode:
		# (Nov 5) A adds the song; the fifth one starts the playlist.
		if RhythmSession.playlist.size() < RhythmSession.PLAYLIST_MAX:
			RhythmSession.playlist.append(_selected)
		_refresh_playlist()
		if RhythmSession.playlist.size() >= RhythmSession.PLAYLIST_MAX:
			_start_playlist()
		return
	if RhythmSession.battle_mode or RhythmSession.people_now().size() > 1:
		_go_split(_selected)
		return
	RhythmSession.song_id = _selected
	RhythmSession.difficulty = _level
	RhythmSession.start_time = 0.0
	RhythmSession.test_chart = null
	RhythmSession.return_scene = RhythmSession.DEV_SCENE
	_leave(RhythmSession.GAME_SCENE)


## (Nov 6, Rauel) More than one person, or a Music Battle: the split-screen
## battle scene. With 2-4 people, first the ready room: each picks their own
## difficulty with their own controller (left / right) and presses A; the
## song starts once everyone's ready. Alone in a Music Battle, straight in at
## the difficulty shown. Computer players fill a battle's empty seats.
var _versus: Control
var _ready_cols: Array = []   # [{device, driver, level, ready, label}]


func _go_split(first_song: String) -> void:
	RhythmSession.song_id = first_song
	RhythmSession.difficulty = _level
	RhythmSession.start_time = 0.0
	RhythmSession.test_chart = null
	RhythmSession.return_scene = RhythmSession.DEV_SCENE
	var people := RhythmSession.people_now()
	if people.size() <= 1:
		_launch([{"device": -2, "driver": _me(), "level": _level}])
		return
	_ready_cols = []
	for p in people:
		_ready_cols.append({"device": int(p.device), "driver": str(p.driver), "level": _level if _ready_cols.is_empty() else str(p.get("difficulty", _level)), "ready": false})
	_versus = Control.new()
	_versus.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_versus)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_versus.add_child(dim)
	var head := PRUI.label(_versus, RhythmSession.title(first_song).to_upper(), 48, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	head.position = Vector2(0, 150)
	head.size = Vector2(1600, 60)
	var sub := PRUI.label(_versus, "EVERYONE: PICK YOUR DIFFICULTY (LEFT / RIGHT), THEN A", 24, "heavy", PRUI.AMBER, HORIZONTAL_ALIGNMENT_CENTER)
	sub.position = Vector2(0, 214)
	sub.size = Vector2(1600, 34)
	var n := _ready_cols.size()
	var w := 330.0
	var x0 := (1600.0 - n * w - (n - 1) * 24.0) * 0.5
	for k in n:
		var col: Dictionary = _ready_cols[k]
		var c: Color = Players.COLORS[k]
		var p := PRUI.panel(_versus, Rect2(x0 + k * (w + 24.0), 290, w, 330), c.darkened(0.82), c, 0.0)
		var who := PRUI.label(p, "P%d  ·  %s" % [k + 1, _first_name(str(col.driver)).to_upper()], 28, "display", c, HORIZONTAL_ALIGNMENT_CENTER)
		who.position = Vector2(0, 24)
		who.size = Vector2(w, 40)
		var lv := PRUI.label(p, "", 40, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		lv.position = Vector2(0, 120)
		lv.size = Vector2(w, 56)
		var st := PRUI.label(p, "", 26, "heavy", PRUI.DIM, HORIZONTAL_ALIGNMENT_CENTER)
		st.position = Vector2(0, 230)
		st.size = Vector2(w, 40)
		col["label"] = lv
		col["state"] = st
	_refresh_ready()


func _refresh_ready() -> void:
	for col in _ready_cols:
		(col.label as Label).text = "◀  %s  ▶" % str(RhythmDifficulty.NAMES.get(col.level, col.level)).to_upper()
		(col.state as Label).text = "READY!" if col.ready else "PRESS A"
		(col.state as Label).add_theme_color_override("font_color", PRUI.AMBER if col.ready else PRUI.DIM)


## The ready room's input: each person's own controller.
func _ready_input(event: InputEvent) -> void:
	var pressed: bool = (event is InputEventKey and event.pressed and not event.echo) or (event is InputEventJoypadButton and event.pressed) or (event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > InputMap.action_get_deadzone("ui_up"))
	if not pressed:
		return
	get_viewport().set_input_as_handled()
	var dev := Players.device_of(event)
	var k := -1
	for i in _ready_cols.size():
		if int(_ready_cols[i].device) == dev:
			k = i
	if k < 0:
		return
	var col: Dictionary = _ready_cols[k]
	if event.is_action_pressed("ui_cancel"):
		if col.ready:
			col.ready = false
		elif k == 0:
			_versus.queue_free()
			_versus = null
			if _rows.has(_selected):
				(_rows[_selected] as Button).grab_focus()
			return
	elif event.is_action_pressed("ui_accept"):
		col.ready = true
		Music.play_sfx("car_select")
	elif not col.ready and (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")):
		var i := RhythmDifficulty.LEVELS.find(str(col.level)) + (1 if event.is_action_pressed("ui_right") else -1)
		col.level = RhythmDifficulty.LEVELS[clampi(i, 0, RhythmDifficulty.LEVELS.size() - 1)]
	else:
		return
	_refresh_ready()
	if _ready_cols.all(func(c): return bool(c.ready)):
		var seats: Array = []
		for c in _ready_cols:
			seats.append({"device": int(c.device), "driver": str(c.driver), "level": str(c.level)})
		_launch(seats)


## The battle scene with `humans` ([{device, driver, level}]) and, in a
## Music Battle, computer players up to RhythmSession.battle_total.
func _launch(humans: Array) -> void:
	var seats: Array = []
	var used: Array = []
	for h in humans:
		seats.append({"driver": str(h.driver), "cpu": false, "device": int(h.device), "difficulty": str(h.level)})
		used.append(str(h.driver))
	if RhythmSession.battle_mode:
		var pool: Array = []
		for d in Roster.DRIVERS:
			if not used.has(str(d.id)) and Edition.driver_allowed(str(d.id)):
				pool.append(str(d.id))
		pool.shuffle()
		while seats.size() < RhythmSession.battle_total and not pool.is_empty():
			seats.append({"driver": str(pool.pop_front()), "cpu": true, "difficulty": str(humans[0].level)})
	RhythmSession.battle_seats = seats
	RhythmSession.difficulty = str(humans[0].level)
	_leave(RhythmSession.BATTLE_SCENE)


func _me() -> String:
	return RhythmSession.lead_id if RhythmSession.lead_id != "" else str(Roster.current().get("id", "chase"))


static func _first_name(id: String) -> String:
	var d := Roster.driver(id)
	return str(d.get("first", "")) if str(d.get("first", "")) != "" else str(d.get("last", id))


## (Nov 5) Plays the playlist from its first song (at the difficulty shown).
func _start_playlist() -> void:
	if RhythmSession.playlist.is_empty():
		Music.play_sfx("deny")
		return
	RhythmSession.playlist_at = 0
	if RhythmSession.people_now().size() > 1:
		_go_split(str(RhythmSession.playlist[0]))   # (Nov 6: split screen)
		return
	RhythmSession.song_id = str(RhythmSession.playlist[0])
	RhythmSession.difficulty = _level
	RhythmSession.start_time = 0.0
	RhythmSession.test_chart = null
	RhythmSession.return_scene = RhythmSession.DEV_SCENE
	_leave(RhythmSession.GAME_SCENE)


func _refresh_playlist() -> void:
	if _playlist_label == null:
		return
	var n := RhythmSession.playlist.size()
	_play.text = "Add to playlist  (%d / %d)" % [n, RhythmSession.PLAYLIST_MAX]
	if n == 0:
		_playlist_label.text = "Pick up to %d songs. They play in a row." % RhythmSession.PLAYLIST_MAX
		return
	var names := []
	for i in n:
		names.append("%d. %s" % [i + 1, RhythmSession.title(str(RhythmSession.playlist[i]))])
	_playlist_label.text = "   ".join(names)


func _calibrate_timing() -> void:
	_leave(RhythmSession.CALIBRATION_SCENE)


func _charting_tool() -> void:
	RhythmSession.song_id = _selected
	_leave(RhythmSession.EDITOR_SCENE)


func _leave(scene: String) -> void:
	_preview.stop()
	# (Nov 22, Rauel) Songs and Music Battles pick their stage first.
	if scene == RhythmSession.GAME_SCENE or scene == RhythmSession.BATTLE_SCENE:
		RhythmSession.after_stage = scene
		scene = RhythmSession.STAGE_SCENE
	get_tree().change_scene_to_file(scene)


# --- Song facts --------------------------------------------------------------------

static func _group_of(id: String) -> String:
	if id in RhythmUnlocks.FINALE_SONGS:
		return "Finale"   # (Nov 10: the Finale's race song and the True Credits')
	# (Nov 3) A boss's song goes with their level: Racing (their cup's page),
	# Battlesville or Basher Park.
	if id.begins_with("boss_"):
		var lvl: String = RhythmSession.MUSIC.level_of(id.trim_prefix("boss_"))
		return "Battlesville" if lvl.begins_with("bv_") else ("Basher Park" if lvl.begins_with("bp_") else "Racing")
	if id == "credits_racing":
		return "Racing"   # (Nov 28: the modes' credits songs, on their pages)
	if id == "credits_battlesville":
		return "Battlesville"
	if id == "credits_basher":
		return "Basher Park"
	if id == "credits_wheelball":
		return "WheelBall"
	if id.begins_with("bv_") or id == "theme_battlesville":
		return "Battlesville"
	if id.begins_with("sc_") or id == "theme_wheelball":
		return "WheelBall"
	if id.begins_with("bp_") or id == "theme_basher":
		return "Basher Park"
	if str(RhythmSurface.for_song(id).get("from", "")) != "":
		return "Racing"
	return "More"


## Where a song plays in the game: its track, arena or park.
static func _place_name(id: String) -> String:
	if id.begins_with("boss_"):
		var boss := id.trim_prefix("boss_")
		var lvl: String = RhythmSession.MUSIC.level_of(boss)
		var place := _place_name(lvl) if lvl.begins_with("bv_") or lvl.begins_with("bp_") else str(TrackCatalog.find(lvl).get("name", lvl))
		return "Boss: %s  ·  %s" % [Roster.full_name(Roster.driver(boss)), place]
	if id == "bv_menu":
		return "Battlesville (the old menu song)"
	if id.begins_with("bv_"):
		for a in BattleSelect.ARENAS:
			if "bv_" + str(a.id) == id:
				return str(a.name)
	if id.begins_with("bp_"):
		for l in BasherSelect.LEVELS:
			if "bp_" + str(l.id) == id:
				return str(l.name)
	if id.begins_with("sc_"):
		return id.trim_prefix("sc_").replace("_", " ").capitalize()
	var from := str(RhythmSurface.for_song(id).get("from", ""))
	if from != "":
		for t in TrackCatalog.TRACKS:
			if str(t.id) == from:
				return str(t.name)
		return from.replace("_", " ").capitalize()
	return {"menu": "Main menu", "all_roads_back_home": "Preparing graphics", "theme_racing": "Racing menu", "theme_basher": "Basher Park menu",
		"theme_wheelball": "WheelBall menu", "theme_battlesville": "Battlesville menu", "theme_lounge": "Music Lounge menu",
		"credits_racing": "Racing credits", "credits_battlesville": "Battlesville credits", "credits_basher": "Basher Park credits", "credits_wheelball": "WheelBall credits"}.get(id, id.replace("_", " ").capitalize())


static func _any_gold(id: String) -> bool:
	for level in RhythmDifficulty.LEVELS:
		if bool(RhythmSave.best(id, level).get("gold", false)):
			return true
	return false


static func _thousands(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(s.length() - 3)
	return s + out
