extends Control
## Rhythm mode dev launcher (Oct 13, 2026): the only way in until the mode is
## merged, so it stays hidden from players. Open scenes/rhythm/rhythm_dev.tscn
## in the editor and press F6 (Run Current Scene), or run
##   godot --path . res://scenes/rhythm/rhythm_dev.tscn
## In an exported build it only opens with `-- --dev`, like the Test Arena.

var _songs: OptionButton
var _ids: Array = []
var _play: Button


func _ready() -> void:
	if not RhythmSession.is_dev():
		get_tree().change_scene_to_file.call_deferred(RhythmSession.MAIN_MENU)
		return
	RhythmInput.ensure_actions()
	RhythmSession.silence_game_music(get_tree())
	RhythmSession.test_chart = null
	RhythmSession.start_time = 0.0
	RhythmSession.return_scene = RhythmSession.DEV_SCENE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var bg := ColorRect.new()
	bg.color = Color(0.045, 0.035, 0.07)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	PRUI.label(self, "RHYTHM MODE", 72, "display", Color.WHITE).position = Vector2(110, 70)
	PRUI.label(self, "Dev test  ·  working title  ·  hidden from players until it's merged", 24, "medium", PRUI.DIM).position = Vector2(114, 160)

	var col := VBoxContainer.new()
	col.position = Vector2(110, 240)
	col.add_theme_constant_override("separation", 10)
	add_child(col)
	PRUI.label(col, "SONG", 22, "heavy", PRUI.ORANGE)
	_songs = OptionButton.new()
	_songs.custom_minimum_size = Vector2(520, 52)
	_songs.add_theme_font_override("font", PRUI.font("heavy"))
	_songs.add_theme_font_size_override("font_size", 26)
	col.add_child(_songs)
	for id in RhythmSession.song_ids():
		if RhythmChart.has_chart(id):
			_ids.append(id)
			_songs.add_item(RhythmSession.title(id))
	if _ids.has(RhythmSession.song_id):
		_songs.select(_ids.find(RhythmSession.song_id))
	var d := Roster.current()
	PRUI.label(col, "DRIVER: %s  (the one picked in the garage)" % Roster.full_name(d).to_upper(), 22, "heavy", PRUI.DIM)
	col.add_child(_gap(14))

	_play = PRUI.menu_button(col, "Play", 520)
	_play.pressed.connect(_start_game)
	_play.disabled = _ids.is_empty()
	PRUI.menu_button(col, "Calibrate timing  (%+d ms)" % int(RhythmSave.offset_ms()), 520).pressed.connect(
		func(): get_tree().change_scene_to_file(RhythmSession.CALIBRATION_SCENE))
	PRUI.menu_button(col, "Charting tool", 520).pressed.connect(func():
		RhythmSession.song_id = _selected()
		get_tree().change_scene_to_file(RhythmSession.EDITOR_SCENE))
	PRUI.menu_button(col, "Main menu", 520).pressed.connect(
		func(): get_tree().change_scene_to_file(RhythmSession.MAIN_MENU))

	var notes := PRUI.label(self, "Lanes: D  F  Space  J  K   ·   LB  D-pad right  A  RB  B\nCharts: assets/rhythm/charts/<song id>.json\nOnly songs with a chart are listed. Make more in the charting tool.", 22, "body", PRUI.DIM)
	notes.position = Vector2(760, 250)
	notes.size = Vector2(760, 120)

	var music := get_node_or_null("/root/Music")
	if music:
		music.add_menu_sounds(self)
	(_play if not _play.disabled else _songs).grab_focus()


func _selected() -> String:
	return str(_ids[_songs.selected]) if not _ids.is_empty() and _songs.selected >= 0 else RhythmSession.song_id


func _start_game() -> void:
	RhythmSession.song_id = _selected()
	RhythmSession.start_time = 0.0
	RhythmSession.test_chart = null
	RhythmSession.return_scene = RhythmSession.DEV_SCENE
	get_tree().change_scene_to_file(RhythmSession.GAME_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file(RhythmSession.MAIN_MENU)


static func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c
