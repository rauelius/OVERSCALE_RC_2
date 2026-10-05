extends Control
## Track select: a grid of track cards on the left, details of the
## highlighted track on the right. Opened from the main menu's Race or
## Time Trial button (RaceSetup.mode says which). LB/RB (or Tab / the mode
## button) switch between Race and Time Trial; B / Esc goes back.

const CARD_SIZE := Vector2(180, 148)
const COLUMNS := 5
const VISIBLE_ROWS := 4   # more rows scroll (25 tracks = 5 rows)
const GOLD := Color(1.0, 0.85, 0.35)

var _cards: Array[Button] = []
var _mode_button: Button
var _detail_thumb: TextureRect
var _detail_name: Label
var _detail_place: Label
var _detail_stars: Label
var _detail_info: Label
var _detail_blurb: Label
var _detail_times: Label
var _detail_go: Label
var _detail_count: Label
var _selected := 0
var _scroll: ScrollContainer
static var last_selected := 0   # come back to the same card after a race


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	var grad := ShaderMaterial.new()
	grad.shader = load("res://shaders/menu_bg.gdshader")
	bg.material = grad
	add_child(bg)
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.05, 0.02, 0.08, 0.45)
	add_child(shade)

	# Header: title, mode switch, back.
	var title := _label(self, "PICK A TRACK", 44)
	title.add_theme_color_override("font_color", GOLD)
	title.position = Vector2(40, 18)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_mode_button = Button.new()
	_mode_button.custom_minimum_size = Vector2(300, 46)
	_mode_button.position = Vector2(440, 26)
	_mode_button.add_theme_font_size_override("font_size", 24)
	_mode_button.pressed.connect(_toggle_mode)
	add_child(_mode_button)
	var back := Button.new()
	back.text = "Back"
	back.custom_minimum_size = Vector2(130, 46)
	back.add_theme_font_size_override("font_size", 24)
	back.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	back.offset_left = -170
	back.offset_right = -40
	back.offset_top = 26
	back.offset_bottom = 72
	back.pressed.connect(_back)
	add_child(back)
	_update_mode()

	# The card grid.
	# Inside a scroll box that follows the focused card, so any number of
	# tracks fits; the margin keeps the gold focus border from being clipped.
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(34, 94)
	scroll.size = Vector2(COLUMNS * (CARD_SIZE.x + 14) + 14, VISIBLE_ROWS * (CARD_SIZE.y + 14) + 4)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	add_child(scroll)
	_scroll = scroll
	var pad := MarginContainer.new()
	for side: String in ["left", "top", "right", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 6)
	scroll.add_child(pad)
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	pad.add_child(grid)
	for i in TrackCatalog.TRACKS.size():
		var card := _make_card(TrackCatalog.TRACKS[i], i)
		grid.add_child(card)
		_cards.append(card)

	_build_detail()
	var hint := _label(self, "A / Enter: start     LB / RB: race or time trial     B / Esc: back", 16)
	hint.modulate = Color(1, 1, 1, 0.6)
	hint.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	hint.offset_left = 40
	hint.offset_right = 900
	hint.offset_top = -36
	hint.offset_bottom = -12
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

	# Up from the top row lands on the mode switch.
	for i in mini(COLUMNS, _cards.size()):
		_cards[i].focus_neighbor_top = _cards[i].get_path_to(_mode_button)
	_mode_button.focus_neighbor_bottom = _mode_button.get_path_to(_cards[0])
	_mode_button.focus_neighbor_right = _mode_button.get_path_to(back)
	back.focus_neighbor_bottom = back.get_path_to(_cards[mini(COLUMNS - 1, _cards.size() - 1)])
	_selected = clampi(last_selected, 0, _cards.size() - 1)
	_cards[_selected].grab_focus()
	_show(_selected)
	_scroll_to.call_deferred(_selected)
	var music := get_node_or_null("/root/Music")
	if music:
		music.play_track("menu")
		music.add_menu_sounds(self)


func _make_card(t: Dictionary, index: int) -> Button:
	var built := TrackCatalog.is_built(t)
	var b := Button.new()
	b.custom_minimum_size = CARD_SIZE
	b.focus_mode = Control.FOCUS_ALL
	b.clip_contents = true
	var normal := _box(Color(0.12, 0.07, 0.12, 0.85), Color(1, 1, 1, 0.08), 2)
	var focus := _box(Color(0.2, 0.11, 0.16, 0.95), GOLD, 4)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", focus)
	b.add_theme_stylebox_override("pressed", focus)
	b.add_theme_stylebox_override("focus", focus)
	var col := VBoxContainer.new()
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = 6
	col.offset_right = -6
	col.offset_top = 6
	col.offset_bottom = -6
	col.add_theme_constant_override("separation", 2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(col)
	var pic := TextureRect.new()
	pic.custom_minimum_size = Vector2(CARD_SIZE.x - 12, 92)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex := TrackCatalog.thumbnail(t)
	if tex:
		pic.texture = tex
		if not built:
			pic.modulate = Color(0.35, 0.35, 0.4)
	col.add_child(pic)
	if tex == null:
		# No picture yet: a tinted panel with the track's initials.
		var ph := ColorRect.new()
		ph.color = Color.from_hsv(fposmod(index * 0.137, 1.0), 0.45, 0.32)
		ph.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ph.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pic.add_child(ph)
		var pl := _label(ph, String(t.place), 20)
		pl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		pl.offset_bottom = -22
		pl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		pl.modulate = Color(1, 1, 1, 0.7)
	if not built:
		var soon := _label(pic, "COMING SOON", 15)
		soon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		soon.offset_top = 52
		soon.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		soon.add_theme_color_override("font_color", GOLD)
	var nm := TrackCatalog.card_name(t)
	var name_l := _label(col, nm, 17 if nm.length() <= 15 else (15 if nm.length() <= 20 else 14))
	name_l.clip_text = true
	var stars := _label(col, TrackCatalog.stars_text(t), 14)
	stars.add_theme_color_override("font_color", GOLD if built else Color(0.7, 0.65, 0.55))
	b.pressed.connect(func(): _start(index))
	b.focus_entered.connect(func(): _show(index))
	b.mouse_entered.connect(func(): b.grab_focus())
	return b


## Coming back from a race to a card further down: scroll to it once
## the grid has its size.
func _scroll_to(index: int) -> void:
	await get_tree().process_frame
	_scroll.ensure_control_visible(_cards[index])


func _build_detail() -> void:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _box(Color(0.1, 0.05, 0.1, 0.85), Color(1, 1, 1, 0.1), 2))
	panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	panel.offset_left = -470
	panel.offset_right = -40
	panel.offset_top = 100
	panel.offset_bottom = 100 + VISIBLE_ROWS * (CARD_SIZE.y + 14) - 14
	add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	panel.add_child(col)
	_detail_thumb = TextureRect.new()
	_detail_thumb.custom_minimum_size = Vector2(410, 200)
	_detail_thumb.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_thumb.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	col.add_child(_detail_thumb)
	_detail_count = _label(col, "", 14)
	_detail_count.modulate = Color(1, 1, 1, 0.55)
	_detail_name = _label(col, "", 30)
	_detail_name.add_theme_color_override("font_color", GOLD)
	_detail_place = _label(col, "", 18)
	_detail_place.modulate = Color(1, 1, 1, 0.8)
	_detail_stars = _label(col, "", 20)
	_detail_stars.add_theme_color_override("font_color", GOLD)
	_detail_info = _label(col, "", 16)
	_detail_blurb = _label(col, "", 16)
	_detail_blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_blurb.custom_minimum_size = Vector2(410, 0)
	_detail_blurb.modulate = Color(1, 1, 1, 0.85)
	_detail_times = _label(col, "", 16)
	_detail_go = _label(col, "", 18)
	_detail_go.add_theme_color_override("font_color", GOLD)


func _show(index: int) -> void:
	_selected = index
	var t: Dictionary = TrackCatalog.TRACKS[index]
	var built := TrackCatalog.is_built(t)
	_detail_thumb.texture = TrackCatalog.thumbnail(t)
	_detail_thumb.modulate = Color.WHITE if built else Color(0.4, 0.4, 0.45)
	_detail_name.text = t.name
	_detail_count.text = "Track %d of %d" % [index + 1, TrackCatalog.TRACKS.size()]
	_detail_place.text = t.place
	_detail_stars.text = TrackCatalog.stars_text(t)
	var song := String(Music.CREDITS.get(t.music, "")).trim_prefix("Music: ")
	_detail_info.text = "%s   ·   %s" % [TrackCatalog.laps_text(t), song]
	_detail_blurb.text = t.blurb
	if built:
		var rec := Records.load_track(t.id)
		if int(t.laps) == 0:
			_detail_times.text = "Best time %s" % Records.format_time(rec.best_total)
		else:
			_detail_times.text = "Best lap %s   ·   best %d laps %s" % [Records.format_time(rec.best_lap), int(t.laps), Records.format_time(rec.best_total)]
		_detail_go.text = "Press A to %s" % ("race" if RaceSetup.mode == "race" else "start the time trial")
	else:
		_detail_times.text = ""
		_detail_go.text = "Coming soon"


func _start(index: int) -> void:
	var t: Dictionary = TrackCatalog.TRACKS[index]
	if not TrackCatalog.is_built(t):
		Music.play_sfx("deny")
		return
	last_selected = index
	get_tree().change_scene_to_file(TrackCatalog.scene_path(t))


func _toggle_mode() -> void:
	RaceSetup.mode = "time_trial" if RaceSetup.mode == "race" else "race"
	_update_mode()
	if _detail_go:
		_show(_selected)


func _update_mode() -> void:
	_mode_button.text = "◂  %s  ▸" % ("RACE" if RaceSetup.mode == "race" else "TIME TRIAL")


func _back() -> void:
	get_tree().change_scene_to_file("res://scenes/menu.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()
	elif _is_mode_switch(event):
		_toggle_mode()
		get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	# Left/right on the mode button flips the mode instead of moving focus.
	if _mode_button.has_focus() and (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")):
		_toggle_mode()
		get_viewport().set_input_as_handled()


func _is_mode_switch(event: InputEvent) -> bool:
	if event is InputEventJoypadButton and event.pressed:
		return event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]
	if event is InputEventKey and event.pressed and not event.echo:
		return event.keycode == KEY_TAB
	return false


func _label(parent: Node, text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color(0.2, 0.08, 0.05))
	l.add_theme_constant_override("outline_size", maxi(4, size / 8))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


func _box(fill: Color, border: Color, width: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(width)
	s.set_corner_radius_all(8)
	return s
