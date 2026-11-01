extends Control
## Music Mode's song menu (Oct 17, 2026; was a test launcher with a
## drop-down, Oct 13). Reached from the main menu (Early Access) or
## Settings > Music Mode, in every build.
##
## Left: every song with a chart whose level is in this build, grouped by
## where it's from (Racing, Battlesville, WheelBall, Basher Park, More), with
## the best stars earned on it; locked ones (RhythmUnlocks, Oct 17) say how
## to unlock them and can't be played (except in dev runs). Right: the chosen song (place, length, tempo), the three difficulties
## with their note counts (RhythmDifficulty), the best score and stars for
## the chosen difficulty (RhythmSave), and Play. Behind it all, the song's
## own footage (the racing track, WheelBall match or battle it's filmed in;
## RhythmStage), loaded in the background (threaded) a moment after a song
## is chosen, while a preview of the song plays; the play screen then finds
## the scene already loaded (RhythmSession.preloaded).
##
## Controls: up / down choose a song; left / right the difficulty; A or
## Enter plays; Y or C calibrates; LB / RB or S switch the stage between the
## 2D band and the 3D Summers Brew test (Nov 1, RhythmStage3D); Back or Esc goes to the main menu. The
## charting tool (X) and "Record a WheelBall match" are dev tools (editor,
## or a build run with `-- --dev`; Rauel, Oct 17).

const RECORD_WHEELBALL := "res://scenes/rhythm/record_wheelball.tscn"
const BattleSelect := preload("res://scripts/battle/battle_select.gd")
const BasherSelect := preload("res://scripts/stunt/basher_select.gd")
const GROUPS := ["Racing", "Battlesville", "WheelBall", "Basher Park", "More"]
const LIST_W := 660.0
const ROW_H := 62.0
## Seconds a song has to stay chosen before its preview and footage load.
const PREVIEW_WAIT := 0.35
const FOOTAGE_WAIT := 0.6
const PREVIEW_LEN := 24.0

var _ids: Array = []
var _rows := {}               # song id -> its row Button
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

# Preview and footage.
var _preview: AudioStreamPlayer
var _preview_from := 0.0
var _preview_t := 0.0
var _wait := 0.0
var _stage: Node3D
var _world: Node3D
var _cov: RhythmCoverage
var _cov_chart: RhythmChart
var _cov_t := 0.0
var _place := {}              # what's shown behind (RhythmStage.place_for)
var _loading := {}            # what's loading
var _fade: ColorRect
var _fade_to := 0.0


func _ready() -> void:
	RhythmInput.ensure_actions()
	RhythmSession.silence_game_music(get_tree())
	RhythmSession.test_chart = null
	RhythmSession.start_time = 0.0
	RhythmSession.return_scene = RhythmSession.DEV_SCENE
	_level = RhythmSession.difficulty if RhythmSession.difficulty in RhythmDifficulty.LEVELS else "normal"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_stage = Node3D.new()
	_stage.name = "Stage"
	add_child(_stage)
	var cam := Camera3D.new()   # (until the first footage: a plain view of nothing)
	_stage.add_child(cam)
	var bg := ColorRect.new()
	bg.name = "Backdrop"
	bg.color = Color(0.045, 0.035, 0.07)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_add_shade()

	RhythmSession.lounge_header(self, "PICK A SONG")
	_build_list()
	_build_panel()
	var hints := [PRUI.A + ["Play"], ["◀▶", Color(0.6, 0.6, 0.65), "Difficulty"], ["LB", Color(0.85, 0.85, 0.9), "Stage"], PRUI.Y + ["Calibrate"], PRUI.B + ["Change player"]]
	if RhythmSession.is_dev():
		hints.insert(3, PRUI.X + ["Charting tool"])
	PRUI.hint_bar(self, hints)
	_stage_tab = PRUI.tab(self, "", Vector2(1040, 18), 20)
	_show_stage_choice()

	_preview = AudioStreamPlayer.new()
	_preview.bus = "Music"
	add_child(_preview)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 0)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	move_child(_fade, get_node("Shade").get_index() + 1)   # (over the footage, under the menu)

	var music := get_node_or_null("/root/Music")
	if music:
		music.add_menu_sounds(self)
	var first := RhythmSession.song_id if _rows.has(RhythmSession.song_id) else ""
	if first == "":
		for id in _ids:
			if RhythmUnlocks.unlocked(str(id)):
				first = str(id)
				break
	if first == "" and not _ids.is_empty():
		first = str(_ids[0])
	if first != "":
		_select(first)
		(_rows[first] as Button).grab_focus()
		_scroll_to.call_deferred(first)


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
	_scroll.position = Vector2(56, 146)
	_scroll.size = Vector2(LIST_W + 24, 680)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	add_child(_scroll)
	_list = VBoxContainer.new()
	_list.custom_minimum_size = Vector2(LIST_W, 0)
	_list.add_theme_constant_override("separation", 4)
	_scroll.add_child(_list)
	var by_group := {}
	for g in GROUPS:
		by_group[g] = []
	for id in RhythmSession.song_ids():
		# (Oct 18, Rauel: songs not unlocked yet don't show at all; dev runs
		# list everything.)
		if RhythmChart.has_chart(id) and RhythmUnlocks.in_build(str(id)) and (RhythmUnlocks.unlocked(str(id)) or RhythmSession.is_dev()):
			by_group[_group_of(id)].append(id)
	for g in GROUPS:
		var ids: Array = by_group[g]
		if ids.is_empty():
			continue
		var head := PRUI.label(_list, "%s  ·  %d" % [g.to_upper(), ids.size()], 20, "heavy", PRUI.ORANGE)
		head.custom_minimum_size = Vector2(0, 40)
		head.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		for id in ids:
			_ids.append(id)
			_rows[id] = _make_row(str(id))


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
	var open := _selected != "" and RhythmUnlocks.playable(_selected)
	if open and not _preview.playing and _wait >= PREVIEW_WAIT and _wait - delta < PREVIEW_WAIT:
		_start_preview()
	if _preview.playing:
		_preview_t = _preview.get_playback_position()
		var into := _preview_t - _preview_from
		_preview.volume_db = linear_to_db(clampf(minf(into / 0.8, (PREVIEW_LEN - into) / 1.5), 0.001, 1.0))
		if into >= PREVIEW_LEN:
			_preview.play(_preview_from)
	if open and _wait >= FOOTAGE_WAIT and _wait - delta < FOOTAGE_WAIT:
		_want_footage()
	_poll_loading()
	if _cov:
		_cov_t = _preview_t if _preview.playing else _cov_t + delta
		_cov.update(_cov_t, delta)
	var a := move_toward(_fade.color.a, _fade_to, delta * 4.0)
	_fade.color.a = a
	var bg := get_node("Backdrop") as ColorRect
	bg.visible = _world == null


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


## Start loading the chosen song's place (its scene, in the background).
func _want_footage() -> void:
	var place := RhythmStage.place_for(_selected)
	if place.is_empty():
		return
	if not _place.is_empty() and place.scene == _place.scene and place.footage == _place.footage:
		_cov_chart = _chart   # (same place: keep it; just cut to the new song's bars)
		if _cov:
			_cov.chart = _chart
		return
	_loading = place
	var path := str(place.scene)
	if RhythmSession.preloaded.has(path):
		return
	ResourceLoader.load_threaded_request(path, "PackedScene", true)


func _poll_loading() -> void:
	if _loading.is_empty():
		return
	var path := str(_loading.scene)
	var packed: PackedScene = RhythmSession.preloaded.get(path)
	if packed == null:
		var st := ResourceLoader.load_threaded_get_status(path)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			return
		if st != ResourceLoader.THREAD_LOAD_LOADED:
			_loading = {}
			return
		packed = ResourceLoader.load_threaded_get(path) as PackedScene
		RhythmSession.preloaded = {path: packed}   # (just the latest)
	# Fade to black, swap, fade back.
	_fade_to = 1.0
	if _fade.color.a < 0.95 and _world != null:
		return
	var place := _loading
	_loading = {}
	_show_place(place, packed)
	_fade_to = 0.0


func _show_place(place: Dictionary, packed: PackedScene) -> void:
	_clear_stage()
	var footage := RhythmFootage.load_file(str(place.footage))
	var world := RhythmStage.build_world(place, packed) if footage else null
	if world == null:
		return
	_stage.add_child(world)
	_world = world
	_cov = RhythmStage.make_coverage(place)
	# (In the menu the game sounds stay on for the buttons; the footage
	# itself makes none: its cars are silent, its explosions too.)
	_cov.mute_game = false
	if _cov is RhythmBattleCoverage:
		(_cov as RhythmBattleCoverage).quiet = true
	_stage.add_child(_cov)
	_cov.setup(world, footage, _chart)
	_place = place
	_cov_t = _preview_t if _preview.playing else 30.0


func _clear_stage() -> void:
	if _cov:
		_cov.queue_free()
		_cov = null
	if _world:
		_world.queue_free()
		_world = null
	_place = {}


# --- Input and leaving -------------------------------------------------------------

var _stage_tab: Panel


## The stage the songs play on: the 2D band, or the 3D cafe test.
func _show_stage_choice() -> void:
	if _stage_tab:
		_stage_tab.queue_free()
	var on := RhythmSave.stage_3d() and RhythmStage3D.is_available()
	_stage_tab = PRUI.tab(self, ("STAGE: 3D SUMMERS BREW (TEST)" if on else "STAGE: 2D BAND") + "   LB", Vector2(1010, 18), 20)


## (_input, not _unhandled_input: left / right would otherwise move the
## focus first.)
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_leave(RhythmSession.BAND_SELECT_SCENE)   # (back to who's playing, Oct 18)
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		get_viewport().set_input_as_handled()
		var i := RhythmDifficulty.LEVELS.find(_level) + (1 if event.is_action_pressed("ui_right") else -1)
		_set_level(RhythmDifficulty.LEVELS[clampi(i, 0, RhythmDifficulty.LEVELS.size() - 1)])
	elif (event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_C) \
			or (event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_Y):
		get_viewport().set_input_as_handled()
		_calibrate_timing()
	elif (event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_S) \
			or (event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]):
		get_viewport().set_input_as_handled()
		if RhythmStage3D.is_available():
			RhythmSave.set_stage_3d(not RhythmSave.stage_3d())
			_show_stage_choice()
	elif RhythmSession.is_dev() and event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_X:
		get_viewport().set_input_as_handled()
		_charting_tool()


func _start_game() -> void:
	if _selected == "" or not RhythmUnlocks.playable(_selected):
		return
	RhythmSession.song_id = _selected
	RhythmSession.difficulty = _level
	RhythmSession.start_time = 0.0
	RhythmSession.test_chart = null
	RhythmSession.return_scene = RhythmSession.DEV_SCENE
	_leave(RhythmSession.GAME_SCENE)


func _calibrate_timing() -> void:
	_leave(RhythmSession.CALIBRATION_SCENE)


func _charting_tool() -> void:
	RhythmSession.song_id = _selected
	_leave(RhythmSession.EDITOR_SCENE)


func _leave(scene: String) -> void:
	_preview.stop()
	_clear_stage()
	get_tree().change_scene_to_file(scene)


# --- Song facts --------------------------------------------------------------------

static func _group_of(id: String) -> String:
	if id.begins_with("bv_"):
		return "Battlesville"
	if id.begins_with("sc_"):
		return "WheelBall"
	if id.begins_with("bp_"):
		return "Basher Park"
	if str(RhythmSurface.for_song(id).get("from", "")) != "":
		return "Racing"
	return "More"


## Where a song plays in the game: its track, arena or park.
static func _place_name(id: String) -> String:
	if id == "bv_menu":
		return "Battlesville menu"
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
	return {"menu": "Main menu"}.get(id, id.replace("_", " ").capitalize())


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
