class_name LevelSelect
extends Control
## Track select (Rauel's concept): the highlighted track fills the screen
## behind; a grid of track cards on the left; its details and "PRESS A TO
## RACE" bottom right. The last step before a race (driver -> car ->
## track). LB/RB (or Tab, or the mode switch) flip Race / Time Trial; B goes
## back to the driver select.

const CARD_SIZE := Vector2(176, 138)
## (Nov 24) Phones: room for a two-line name at the phone text size.
const PHONE_CARD_GROW := Vector2(0, 58)
const COLUMNS := 4
const VISIBLE_ROWS := 4   # more rows scroll

var _cards: Array[Button] = []
var _mode_button: Button
var _bg: PanBackground
var _grid: GridContainer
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
## (Dec 7, Rauel Q25/Q38) Mirror Mode's switch (Quick Race only, once it's
## open), and the cards' pictures, flipped while it's on.
var _mirror_button: Button
var _hint: HBoxContainer
var _pics: Array[TextureRect] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var black := ColorRect.new()
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.color = Color(0.03, 0.03, 0.035)
	add_child(black)
	_bg = PanBackground.new()   # (Nov 24: panned, no logo)
	add_child(_bg)
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.material = _shade()
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var mark := PRUI.Checker.new()
	mark.position = Vector2(30, 22)
	mark.size = Vector2(54, 72)
	mark.cell = 14
	add_child(mark)
	if RaceSetup.mode == "grand_prix":
		RaceSetup.mode = "race"   # Arcade: any track, quick race or time trial
	var title := PRUI.label(self, "ARCADE MODE", 66, "display")
	title.position = Vector2(92, 12)
	var who := Roster.current()
	var car: Dictionary = Garage.CARS[maxi(Garage.selected, 0)]
	var sub := PRUI.label(self, "%s  ·  %s" % [Roster.full_name(who).to_upper(), str(car.name).to_upper()], 20, "heavy", PRUI.AMBER)
	if Players.multi():
		var names: Array[String] = []
		for i in Players.slots.size():
			names.append(Players.label(i).to_upper())
		sub.text = "%d-PLAYER SPLIT SCREEN  ·  %s" % [Players.slots.size(), "   ".join(names)]
	sub.position = Vector2(96, 86)

	_mode_button = Button.new()
	_mode_button.custom_minimum_size = Vector2(270, 46)
	_mode_button.position = Vector2(560, 26)
	_mode_button.add_theme_font_override("font", PRUI.font("heavy"))
	_mode_button.add_theme_font_size_override("font_size", 24)
	_mode_button.add_theme_stylebox_override("normal", PRUI.box(Color(0.06, 0.06, 0.07, 0.9), Color(1, 1, 1, 0.12), 2, PRUI.SKEW, 3))
	for st in ["hover", "focus", "pressed"]:
		_mode_button.add_theme_stylebox_override(st, PRUI.box(Color(0.16, 0.09, 0.04, 0.95), PRUI.ORANGE, 2, PRUI.SKEW, 3))
	_mode_button.pressed.connect(_toggle_mode)
	add_child(_mode_button)
	if MirrorView.unlocked():
		_mirror_button = Button.new()
		_mirror_button.position = Vector2(850, 26)
		_mirror_button.custom_minimum_size = Vector2(230, 46)
		_mirror_button.add_theme_font_override("font", PRUI.font("heavy"))
		_mirror_button.add_theme_font_size_override("font_size", 24)
		_mirror_button.add_theme_stylebox_override("normal", PRUI.box(Color(0.06, 0.06, 0.07, 0.9), Color(1, 1, 1, 0.12), 2, PRUI.SKEW, 3))
		for st in ["hover", "focus", "pressed"]:
			_mirror_button.add_theme_stylebox_override(st, PRUI.box(Color(0.16, 0.09, 0.04, 0.95), PRUI.ORANGE, 2, PRUI.SKEW, 3))
		_mirror_button.focus_mode = Control.FOCUS_NONE
		_mirror_button.pressed.connect(_toggle_mirror)
		add_child(_mirror_button)
	else:
		RaceSetup.mirror = false

	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(24, 120)
	_scroll.size = Vector2(COLUMNS * (CARD_SIZE.x + 12) + 24, VISIBLE_ROWS * (CARD_SIZE.y + 12) + 14)
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_scroll.follow_focus = true
	add_child(_scroll)
	var pad := MarginContainer.new()
	for side: String in ["left", "top", "right", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 10)
	_scroll.add_child(pad)
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 12)
	_grid.add_theme_constant_override("v_separation", 12)
	pad.add_child(_grid)
	for i in TrackCatalog.TRACKS.size():
		_cards.append(_make_card(TrackCatalog.TRACKS[i], i))

	_build_detail()
	_update_mode()

	for i in mini(COLUMNS, _cards.size()):
		_cards[i].focus_neighbor_top = _cards[i].get_path_to(_mode_button)
	_mode_button.focus_neighbor_bottom = _mode_button.get_path_to(_cards[0])
	_selected = clampi(last_selected, 0, _cards.size() - 1)
	_cards[_selected].grab_focus()
	_show(_selected)
	_scroll_to.call_deferred(_selected)
	var music := get_node_or_null("/root/Music")
	if music:
		music.play_mode("racing")   # (Nov 21: racing's menu song)
		music.add_menu_sounds(self)
	# (Nov 18) The difficulty step first; B goes back to the driver select.
	_open_picker.call_deferred()


func _open_picker() -> void:
	DifficultyPicker.open(self, func(): _cards[_selected].grab_focus(), _back)


func _make_card(t: Dictionary, index: int) -> Button:
	var built := TrackCatalog.is_built(t) and Edition.track_allowed(t.id)
	var b := PRUI.card(_grid, CARD_SIZE)
	var pic := PRUI.picture(b, TrackCatalog.thumbnail(t), Rect2(5, 5, CARD_SIZE.x - 10, 84))
	_pics.append(pic)
	if not built:
		pic.modulate = Color(0.35, 0.35, 0.4)
		PRUI.tab(b, ("LOCKED" if t.id in Edition.DEMO_LATER_TRACKS else "FULL GAME") if not Edition.track_allowed(t.id) else "COMING SOON", Vector2(CARD_SIZE.x - 124, 6), 13)
	var nm := TrackCatalog.card_name(t).to_upper()
	var name_l := PRUI.label(b, nm, 20 if nm.length() <= 15 else (18 if nm.length() <= 19 else 16), "display")
	name_l.position = Vector2(10, 90)
	name_l.size = Vector2(CARD_SIZE.x - 16, 24)
	name_l.clip_text = true
	var stars := PRUI.label(b, TrackCatalog.stars_text(t), 15, "body", PRUI.AMBER if built else Color(0.6, 0.55, 0.5))
	stars.position = Vector2(11, 114)
	if TextFloor.wanted():
		# (Nov 24, Rauel) On phones: the name at the phone size on up to two
		# lines, the stars below it, the card taller (PHONE_CARD_GROW).
		name_l.add_theme_font_size_override("font_size", TextFloor.MIN)
		name_l.set_meta("tf_size", TextFloor.MIN)
		name_l.clip_text = false
		name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_l.max_lines_visible = 2
		name_l.size = Vector2(CARD_SIZE.x - 16, 70)
		name_l.position = Vector2(10, 88)
		stars.position = Vector2(11, 88 + 70)
		b.custom_minimum_size = CARD_SIZE + PHONE_CARD_GROW
		b.size = b.custom_minimum_size
	b.pressed.connect(func(): _start(index))
	b.focus_entered.connect(func(): _show(index))
	return b


func _scroll_to(index: int) -> void:
	await get_tree().process_frame
	_scroll.ensure_control_visible(_cards[index])


var _detail_logo: TextureRect


func _build_detail() -> void:
	# The track's logo (Rauel's, Oct 7) above its details.
	_detail_logo = TextureRect.new()
	_detail_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_detail_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_detail_logo.position = Vector2(1000, 250)
	_detail_logo.size = Vector2(400, 214)
	add_child(_detail_logo)
	var p := PRUI.panel(self, Rect2(820, 470, 750, 340), Color(0.04, 0.04, 0.05, 0.82), Color(1, 1, 1, 0.1))
	_detail_count = PRUI.label(p, "", 15, "heavy", PRUI.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	_detail_count.position = Vector2(520, 14)
	_detail_count.size = Vector2(210, 20)
	_detail_name = PRUI.label(p, "", 58, "display")
	_detail_name.position = Vector2(24, 4)
	_detail_place = PRUI.label(p, "", 22, "medium", Color(1, 1, 1, 0.85))
	_detail_place.position = Vector2(26, 70)
	_detail_stars = PRUI.label(p, "", 26, "body", PRUI.AMBER)
	_detail_stars.position = Vector2(26, 100)
	_detail_info = PRUI.label(p, "", 20, "heavy")
	_detail_info.position = Vector2(26, 140)
	_detail_blurb = PRUI.label(p, "", 19, "medium", Color(1, 1, 1, 0.85))
	_detail_blurb.position = Vector2(26, 172)
	_detail_blurb.size = Vector2(700, 70)
	_detail_blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_times = PRUI.label(p, "", 18, "heavy", Color(1, 1, 1, 0.8))
	_detail_times.position = Vector2(26, 290)
	var go := Panel.new()
	go.position = Vector2(300, 278)
	go.size = Vector2(430, 50)
	go.add_theme_stylebox_override("panel", PRUI.box(PRUI.ORANGE, Color(1, 0.8, 0.5, 0.6), 1, PRUI.SKEW, 3))
	go.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(go)
	_detail_go = PRUI.label(go, "", 28, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_detail_go.size = Vector2(430, 50)
	_detail_go.vertical_alignment = VERTICAL_ALIGNMENT_CENTER


func _show(index: int) -> void:
	_selected = index
	var t: Dictionary = TrackCatalog.TRACKS[index]
	var built := TrackCatalog.is_built(t) and Edition.track_allowed(t.id)
	_bg.show_picture(TrackCatalog.background(t), Color.WHITE if built else Color(0.4, 0.4, 0.45))
	_detail_name.text = str(t.name).to_upper()
	var lp := "res://assets/ui/logos/%s.png" % t.id
	_detail_logo.texture = load(lp) if ResourceLoader.exists(lp) else null
	_detail_count.text = "TRACK %d OF %d" % [index + 1, TrackCatalog.TRACKS.size()]
	_detail_place.text = t.place
	_detail_stars.text = TrackCatalog.stars_text(t)
	var song := String(Music.CREDITS.get(t.music, "")).trim_prefix("Music: ")
	_detail_info.text = "%s   |   %s   |   %s" % [TrackCatalog.laps_text(t).to_upper(), "RACE" if RaceSetup.mode == "race" else ("VERSUS, NO AI" if Players.multi() else "TIME TRIAL"), song]
	_detail_blurb.text = t.blurb
	if built:
		var rec := Records.load_track(t.id)
		if int(t.laps) == 0:
			_detail_times.text = "BEST  %s" % Records.format_time(rec.best_total)
		else:
			_detail_times.text = "LAP  %s   TOTAL  %s" % [Records.format_time(rec.best_lap), Records.format_time(rec.best_total)]
		_detail_go.text = "PRESS A TO %s  »" % ("RACE" if RaceSetup.mode == "race" else "START")
	else:
		_detail_times.text = ""
		_detail_go.text = ("UNLOCK ALL 8 DRIVERS FIRST" if t.id in Edition.DEMO_LATER_TRACKS else "IN THE FULL GAME") if not Edition.track_allowed(t.id) else "COMING SOON"   # (Nov 9: the Demo's Aspirant tracks)


func _start(index: int) -> void:
	var t: Dictionary = TrackCatalog.TRACKS[index]
	if not TrackCatalog.is_built(t) or not Edition.track_allowed(t.id):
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
	_mode_button.text = "◂   %s   ▸" % ("QUICK RACE" if RaceSetup.mode == "race" else ("VERSUS" if Players.multi() else "TIME TRIAL"))
	var can_mirror := _mirror_button != null and RaceSetup.mode == "race"
	if _mirror_button:
		_mirror_button.visible = can_mirror
		_mirror_button.text = "MIRROR: %s" % ("ON" if RaceSetup.mirror else "OFF")
	var shown := can_mirror and RaceSetup.mirror
	for pic in _pics:
		pic.flip_h = shown
	if _hint:
		_hint.queue_free()
	var items := [PRUI.A + ["Select"], ["LB", Color(0.85, 0.85, 0.9), "Race / Time trial"]]
	if can_mirror:
		items.append(PRUI.Y + ["Mirror"])
	items.append(PRUI.B + ["Back"])
	_hint = PRUI.hint_bar(self, items)


func _toggle_mirror() -> void:
	if _mirror_button == null or RaceSetup.mode != "race":
		return
	RaceSetup.mirror = not RaceSetup.mirror
	_update_mode()


func _back() -> void:
	get_tree().change_scene_to_file("res://scenes/driver_select.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_back()
	elif _is_mode_switch(event):
		_toggle_mode()
		get_viewport().set_input_as_handled()
	elif _is_mirror_switch(event) and _mirror_button and _mirror_button.visible:
		_toggle_mirror()
		get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	# (Nov 10, Rauel: too sensitive) One step per push of the stick.
	if StickGate.repeat(event):
		get_viewport().set_input_as_handled()
		return
	# Left/right on the mode button flips the mode instead of moving focus.
	if _mode_button.has_focus() and (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")):
		_toggle_mode()
		get_viewport().set_input_as_handled()
	elif _mirror_button and _mirror_button.has_focus() and (event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right")):
		_toggle_mirror()
		get_viewport().set_input_as_handled()


## (Dec 7) Y (or M) flips Mirror Mode.
static func _is_mirror_switch(event: InputEvent) -> bool:
	if event is InputEventJoypadButton and event.pressed:
		return event.button_index == JOY_BUTTON_Y
	if event is InputEventKey and event.pressed and not event.echo:
		return event.keycode == KEY_M
	return false


func _is_mode_switch(event: InputEvent) -> bool:
	if event is InputEventJoypadButton and event.pressed:
		return event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]
	if event is InputEventKey and event.pressed and not event.echo:
		return event.keycode == KEY_TAB
	return false


func _shade() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
void fragment() {
	float l = smoothstep(0.62, 0.05, UV.x) * 0.9;
	float b = smoothstep(0.45, 1.0, UV.y) * 0.5;
	float t = smoothstep(0.14, 0.0, UV.y) * 0.6;
	COLOR = vec4(0.02, 0.02, 0.03, clamp(max(max(l, b), t), 0.0, 0.95));
}
"""
	m.shader = sh
	return m
