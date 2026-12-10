class_name SettingsMenu
extends Control
## The Settings screen: volume sliders and button mapping. Opened from the
## main menu and the pause menu (works while the game is paused). Built in
## code; add it with `open(parent)` and it removes itself on Back.
##
## Rebinding: pick the keyboard or controller box next to an action, then
## press the new key or button. Esc (or waiting 5 seconds) cancels.

signal closed

const SD := preload("res://scripts/settings.gd")   # constants (lists, labels)
# The autoloads, looked up at runtime (so this script also compiles in tests).
@onready var _S: Node = get_node("/root/Settings")
@onready var _music: Node = get_node_or_null("/root/Music")

var _frame_box: OptionButton   # (Nov 19) the frame-rate picker (Entry Phone sets 30)
var _rows := {}            # action -> [keyboard button, controller button]
var _listen_action := ""
var _listen_pad := false
var _listen_left := 0.0
var _listen_delay := 0.0   # ignore the press that opened the prompt
var _prompt: Label
var _first_focus: Control


## `from_main_menu`: also show Records and Credits at the top (Oct 18) and
## the Test Arena button (Rauel, Oct 9: moved here off the main menu).
static func open(parent: Node, from_main_menu := false) -> SettingsMenu:
	var m := SettingsMenu.new()
	m._from_main = from_main_menu
	parent.add_child(m)
	return m


var _from_main := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.02, 0.05, 0.92)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 160
	scroll.offset_right = -160
	scroll.offset_top = 40
	scroll.offset_bottom = -40
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	add_child(scroll)
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 12)
	scroll.add_child(col)

	_heading(col, "SETTINGS", 56)
	# Records and Credits (Oct 18, Rauel: moved off the main menu, "right
	# under the word Settings"). From the main menu only: from a race's
	# pause menu they'd leave the race.
	if _from_main:
		var top := HBoxContainer.new()
		top.add_theme_constant_override("separation", 16)
		col.add_child(top)
		_first_focus = _button(top, "Records", func():
			close()
			get_tree().change_scene_to_file("res://scenes/records.tscn"))
		_button(top, "Credits", func():
			close()
			get_tree().change_scene_to_file("res://scenes/credits.tscn"))
	_heading(col, "Volume", 32)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 10)
	col.add_child(grid)
	for key in SD.VOLUMES:
		_text(grid, SD.VOLUME_LABELS[key], 24, 360)
		var slider := HSlider.new()
		slider.min_value = 0
		slider.max_value = 100
		slider.step = 5
		slider.value = _S.volume[key]
		slider.custom_minimum_size = Vector2(420, 40)
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.focus_mode = Control.FOCUS_ALL
		grid.add_child(slider)
		var readout := _text(grid, "%d%%" % int(slider.value), 24, 90)
		slider.value_changed.connect(func(v: float):
			_S.set_volume(key, v)
			readout.text = "%d%%" % int(v)
			if key != "music" and _music:
				_music.play_sfx("ui_move", -6.0))   # hear the level
		if _first_focus == null:
			_first_focus = slider

	# The announcer: off / male voice / female voice.
	var arow := HBoxContainer.new()
	arow.add_theme_constant_override("separation", 24)
	col.add_child(arow)
	_text(arow, "Announcer", 24, 360)
	var ann := OptionButton.new()
	for o in [["Male voice", "male"], ["Female voice", "female"], ["Off", "off"]]:
		ann.add_item(o[0])
		ann.set_item_metadata(ann.item_count - 1, o[1])
		if o[1] == _S.announcer:
			ann.select(ann.item_count - 1)
	ann.custom_minimum_size = Vector2(300, 40)
	ann.focus_mode = Control.FOCUS_ALL
	ann.item_selected.connect(func(i: int): _S.announcer = str(ann.get_item_metadata(i)))
	arow.add_child(ann)

	# Basher Park: does the camera flip over with the car?
	# (Nov 17, Rauel) The race camera: close with a slight fisheye (new), or
	# the classic one.
	var rcrow := HBoxContainer.new()
	rcrow.add_theme_constant_override("separation", 24)
	col.add_child(rcrow)
	_text(rcrow, "Race camera", 24, 360)
	var rcb := OptionButton.new()
	for o in [["Close (more speed)", "close"], ["Classic", "classic"]]:
		rcb.add_item(o[0])
		rcb.set_item_metadata(rcb.item_count - 1, o[1])
		if o[1] == _S.race_cam:
			rcb.select(rcb.item_count - 1)
	rcb.custom_minimum_size = Vector2(300, 40)
	rcb.focus_mode = Control.FOCUS_ALL
	rcb.item_selected.connect(func(i: int): _S.race_cam = str(rcb.get_item_metadata(i)))
	rcrow.add_child(rcb)
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 24)
	col.add_child(brow)
	_text(brow, "Basher Park flip camera", 24, 360)
	var bc := OptionButton.new()
	for o in [["Watch the car flip", "watch"], ["Flip with the car", "follow"]]:
		bc.add_item(o[0])
		bc.set_item_metadata(bc.item_count - 1, o[1])
		if o[1] == _S.basher_cam:
			bc.select(bc.item_count - 1)
	bc.custom_minimum_size = Vector2(300, 40)
	bc.focus_mode = Control.FOCUS_ALL
	bc.item_selected.connect(func(i: int): _S.basher_cam = str(bc.get_item_metadata(i)))
	brow.add_child(bc)

	# Graphics (Oct 9): a quality preset for laptops, the 3D render scale,
	# the window mode and vsync. Applied straight away.
	_heading(col, "Graphics", 32)
	var qrow := HBoxContainer.new()
	qrow.add_theme_constant_override("separation", 24)
	col.add_child(qrow)
	_text(qrow, "Quality", 24, 360)
	var qb := OptionButton.new()
	# (Nov 16) "phone": Android's level; (Nov 17, Rauel) on PC too, for
	# low-end computers, named Phone-Class.
	var levels := [["High (desktop)", "high"], ["Medium", "medium"], ["Low (laptops)", "low"], ["Phone-Class", "phone"], ["Entry Phone", "entry"]]
	# (Dec 8, Rauel) Ultra, first in the list: PC Early Access, normal renderer only.
	if _S.ultra_allowed():
		levels.push_front(["Ultra (strong graphics card)", "ultra"])
	# The note goes in before the picker's handler is made: a handler keeps the
	# value its variables had when it was made, so the label must exist by then.
	var ultra_note: Label
	if _S.ultra_allowed():
		ultra_note = _text(col, "Needs a strong graphics card (about RX 480 or better). Sun shafts, bounced light and a soft far blur on the tracks set up for it, starting with Dudleytown.", 18, 900)
		ultra_note.modulate = Color(1, 1, 1, 0.7)
		ultra_note.autowrap_mode = TextServer.AUTOWRAP_WORD
		ultra_note.visible = _S.quality == "ultra"
	for o in levels:
		qb.add_item(o[0])
		qb.set_item_metadata(qb.item_count - 1, o[1])
		if o[1] == "ultra":
			qb.set_item_tooltip(qb.item_count - 1, "Needs a strong graphics card (about RX 480 or better)")
		if o[1] == _S.quality:
			qb.select(qb.item_count - 1)
	qb.custom_minimum_size = Vector2(300, 40)
	qb.focus_mode = Control.FOCUS_ALL
	qb.item_selected.connect(func(i: int):
		_S.quality = str(qb.get_item_metadata(i))
		_S.apply_graphics()
		if ultra_note:
			ultra_note.visible = _S.quality == "ultra"
		# (Nov 19) Entry Phone starts at a steady 30 (still changeable).
		if _S.quality == "entry" and _S.frame_cap != 30:
			_S.frame_cap = 30
			_S.apply_frame_rate()
			if _frame_box:
				for k in _frame_box.item_count:
					if int(_frame_box.get_item_metadata(k)) == 30:
						_frame_box.select(k))
	qrow.add_child(qb)
	# (Nov 16) A steady 30 to try against 60: Android, and (Nov 17) PC too.
	var frow := HBoxContainer.new()
	frow.add_theme_constant_override("separation", 24)
	col.add_child(frow)
	_text(frow, "Frame rate", 24, 360)
	var fb := OptionButton.new()
	# (On PC the first is the usual: as fast as the screen allows.)
	for o in [["Smooth 60" if OS.has_feature("mobile") else "Normal", 60], ["Steady 30", 30]]:
		fb.add_item(o[0])
		fb.set_item_metadata(fb.item_count - 1, o[1])
		if int(o[1]) == _S.frame_cap:
			fb.select(fb.item_count - 1)
	fb.custom_minimum_size = Vector2(300, 40)
	fb.focus_mode = Control.FOCUS_ALL
	_frame_box = fb
	fb.item_selected.connect(func(i: int):
		_S.frame_cap = int(fb.get_item_metadata(i))
		_S.apply_frame_rate())
	frow.add_child(fb)
	var srow := HBoxContainer.new()
	srow.add_theme_constant_override("separation", 24)
	col.add_child(srow)
	_text(srow, "Render scale (3D)", 24, 360)
	var ss := HSlider.new()
	ss.min_value = 50
	ss.max_value = 100
	ss.step = 5
	ss.value = _S.render_scale
	ss.custom_minimum_size = Vector2(420, 40)
	ss.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ss.focus_mode = Control.FOCUS_ALL
	srow.add_child(ss)
	var sread := _text(srow, "%d%%" % int(ss.value), 24, 90)
	ss.value_changed.connect(func(v: float):
		_S.render_scale = v
		sread.text = "%d%%" % int(v)
		_S.apply_graphics())
	var wrow := HBoxContainer.new()
	wrow.add_theme_constant_override("separation", 24)
	col.add_child(wrow)
	_text(wrow, "Window", 24, 360)
	var wb := OptionButton.new()
	for o in [["Windowed", "windowed"], ["Borderless full screen", "borderless"], ["Full screen", "fullscreen"]]:
		wb.add_item(o[0])
		wb.set_item_metadata(wb.item_count - 1, o[1])
		if o[1] == _S.window_mode:
			wb.select(wb.item_count - 1)
	wb.custom_minimum_size = Vector2(300, 40)
	wb.focus_mode = Control.FOCUS_ALL
	wb.item_selected.connect(func(i: int):
		_S.window_mode = str(wb.get_item_metadata(i))
		_S.apply_graphics())
	wrow.add_child(wb)
	var vrow := HBoxContainer.new()
	vrow.add_theme_constant_override("separation", 24)
	col.add_child(vrow)
	_text(vrow, "VSync", 24, 360)
	var vb := CheckButton.new()
	vb.button_pressed = _S.vsync
	vb.focus_mode = Control.FOCUS_ALL
	vb.toggled.connect(func(on: bool):
		_S.vsync = on
		_S.apply_graphics())
	vrow.add_child(vb)
	# (Nov 17) The frame-rate readout in the corner, on every version.
	var prow := HBoxContainer.new()
	prow.add_theme_constant_override("separation", 24)
	col.add_child(prow)
	_text(prow, "Performance info", 24, 360)
	var pb := CheckButton.new()
	pb.button_pressed = _S.perf_info
	pb.focus_mode = Control.FOCUS_ALL
	pb.toggled.connect(func(on: bool):
		_S.perf_info = on
		_S.apply_perf_info())
	prow.add_child(pb)
	# (Dec 8, Rauel) Dudleytown's new extras (leaves, stone photo, pine cards), from the next race.
	var trow := HBoxContainer.new()
	trow.add_theme_constant_override("separation", 24)
	col.add_child(trow)
	_text(trow, "Dudleytown extras", 24, 360)
	var tb := CheckButton.new()
	tb.button_pressed = _S.track_effects
	tb.focus_mode = Control.FOCUS_ALL
	tb.tooltip_text = "Falling leaves and pine cards (the stone photo was replaced by the new stone look, Dec 10). Used from the next race."
	tb.toggled.connect(func(on: bool):
		_S.track_effects = on)
	trow.add_child(tb)
	# (Nov 20, Rauel Q3-Q13) Graphics Mode, Windows only, at the bottom of
	# Graphics: used from the next launch (the engine picks it at start).
	if GraphicsMode.choosable():
		var grow := HBoxContainer.new()
		grow.add_theme_constant_override("separation", 24)
		col.add_child(grow)
		_text(grow, "Graphics Mode", 24, 360)
		var gb := OptionButton.new()
		for o in [["Vulkan (Recommended)", GraphicsMode.VULKAN], ["DirectX 12 (Experimental)", GraphicsMode.D3D12]]:
			gb.add_item(o[0])
			gb.set_item_metadata(gb.item_count - 1, o[1])
			if o[1] == GraphicsMode.chosen():
				gb.select(gb.item_count - 1)
		gb.custom_minimum_size = Vector2(300, 40)
		gb.focus_mode = Control.FOCUS_ALL
		grow.add_child(gb)
		var gnote := _text(col, "", 20, 0)
		gnote.modulate = Color(1, 1, 1, 0.7)
		var note_of := func() -> String:
			var t := "Now running: %s" % GraphicsMode.label(GraphicsMode.running())
			if GraphicsMode.chosen() != GraphicsMode.running() and GraphicsMode.source != "shortcut":
				t += "    Restart the game to switch."
			return t
		gnote.text = note_of.call()
		gb.item_selected.connect(func(i: int):
			GraphicsMode.choose(str(gb.get_item_metadata(i)))
			gnote.text = note_of.call())

	_heading(col, "Controls", 32)
	# (Nov 29, Rauel) Controller rumble (game-wide since Nov 29 Q32: scripts/rumble.gd). On to start.
	var rrow := HBoxContainer.new()
	rrow.add_theme_constant_override("separation", 24)
	col.add_child(rrow)
	_text(rrow, "Rumble", 24, 360)
	var rb := CheckButton.new()
	rb.button_pressed = _S.rumble
	rb.focus_mode = Control.FOCUS_ALL
	rb.toggled.connect(func(on: bool):
		_S.rumble = on
		_S.save_settings()
		if on:
			Rumble.test())   # (Nov 29, Rauel Q30: a short strong shake to confirm)
	rrow.add_child(rb)
	# (Dec 1, Rauel Q15/Q39) Screen shake, next to Rumble. On to start.
	var shrow := HBoxContainer.new()
	shrow.add_theme_constant_override("separation", 24)
	col.add_child(shrow)
	_text(shrow, "Screen shake", 24, 360)
	var shb := CheckButton.new()
	shb.button_pressed = _S.screen_shake
	shb.focus_mode = Control.FOCUS_ALL
	shb.toggled.connect(func(on: bool):
		_S.screen_shake = on
		_S.save_settings())
	shrow.add_child(shb)
	# (Nov 29, Rauel Q33) The controllers as the game reads them.
	var pads := _text(col, Rumble.pad_names(), 18, 0)
	pads.modulate = Color(1, 1, 1, 0.55)
	Input.joy_connection_changed.connect(func(_d: int, _c: bool):
		if is_instance_valid(pads):
			pads.text = Rumble.pad_names())
	var hint := _text(col, "Pick a box, then press the new key or button.  Esc or waiting 5 s cancels.", 20, 0)
	hint.modulate = Color(1, 1, 1, 0.7)
	var cgrid := GridContainer.new()
	cgrid.columns = 3
	cgrid.add_theme_constant_override("h_separation", 18)
	cgrid.add_theme_constant_override("v_separation", 8)
	col.add_child(cgrid)
	_text(cgrid, "", 20, 0)
	_text(cgrid, "Keyboard", 22, 0).modulate = Color(1, 0.85, 0.4)
	_text(cgrid, "Controller", 22, 0).modulate = Color(1, 0.85, 0.4)
	for pair in SD.ACTIONS:
		var action: String = pair[0]
		_text(cgrid, pair[1], 22, 380)
		var kb := _box(cgrid, func(): _listen(action, false))
		var pad := _box(cgrid, func(): _listen(action, true))
		_rows[action] = [kb, pad]
	_refresh()

	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 20)
	col.add_child(buttons)
	_button(buttons, "Reset controls", func():
		_S.reset_controls()
		_refresh())
	# The Test Arena (Nov 10, Rauel): in every version (Demo, Early Access,
	# full game), for players to find on their own; from the main menu.
	if _from_main:
		_button(buttons, "Test Arena", func():
			_S.save_settings()
			get_tree().change_scene_to_file("res://scenes/test_arena.tscn"))
	# (Nov 10, Rauel) No Music Lounge button here any more: it has its own
	# place on the main menu.
	_button(buttons, "Back", close)

	_prompt = Label.new()
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.add_theme_font_size_override("font_size", 40)
	_prompt.add_theme_color_override("font_outline_color", Color.BLACK)
	_prompt.add_theme_constant_override("outline_size", 10)
	_prompt.visible = false
	add_child(_prompt)

	var music := get_node_or_null("/root/Music")
	if music:
		music.add_menu_sounds(self)
	if _first_focus:
		_first_focus.grab_focus()
	# (Nov 9, Rauel) The bottom row: left and right go straight along it, up
	# goes to the last controls row, and down stays put (it used to wrap back
	# to the top of the menu).
	var row: Array = buttons.get_children().filter(func(n): return n is Button)
	var last: Array = _rows[SD.ACTIONS[SD.ACTIONS.size() - 1][0]] if not SD.ACTIONS.is_empty() else []
	for i in row.size():
		var b: Button = row[i]
		b.focus_neighbor_left = b.get_path_to(row[maxi(i - 1, 0)])
		b.focus_neighbor_right = b.get_path_to(row[mini(i + 1, row.size() - 1)])
		b.focus_neighbor_bottom = b.get_path_to(b)
		if not last.is_empty():
			b.focus_neighbor_top = b.get_path_to(last[0] if i < row.size() / 2 else last[1])
	for box in last:
		(box as Control).focus_neighbor_bottom = (box as Control).get_path_to(row[0] if box == last[0] else row[row.size() - 1])


func close() -> void:
	_S.save_settings()
	closed.emit()
	queue_free()


func _listen(action: String, pad: bool) -> void:
	_listen_action = action
	_listen_pad = pad
	_listen_left = 5.0
	_listen_delay = 0.25
	_prompt.text = "Press a %s for:  %s" % ["controller button" if pad else "key", _label_of(action)]
	_prompt.visible = true


func _process(delta: float) -> void:
	if _listen_action == "":
		return
	_listen_delay = maxf(_listen_delay - delta, 0.0)
	_listen_left -= delta
	if _listen_left <= 0.0:
		_stop_listening()


func _input(event: InputEvent) -> void:
	if _listen_action == "":
		if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
			close()
			get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()   # don't let the menu act on it
	if _listen_delay > 0.0:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).physical_keycode == KEY_ESCAPE:
			_stop_listening()
			return
		if not _listen_pad:
			_S.rebind(_listen_action, event, false)
			_stop_listening()
		return
	if not _listen_pad:
		return
	if event is InputEventJoypadButton and event.pressed:
		_S.rebind(_listen_action, event, true)
		_stop_listening()
	elif event is InputEventJoypadMotion and absf((event as InputEventJoypadMotion).axis_value) > 0.6:
		_S.rebind(_listen_action, event, true)
		_stop_listening()


func _stop_listening() -> void:
	var row: Array = _rows.get(_listen_action, [])
	var pad := _listen_pad
	_listen_action = ""
	_prompt.visible = false
	_refresh()
	if not row.is_empty():
		(row[1 if pad else 0] as Button).grab_focus()


func _refresh() -> void:
	for action in _rows:
		(_rows[action][0] as Button).text = _S.binding_text(action, false)
		(_rows[action][1] as Button).text = _S.binding_text(action, true)


func _label_of(action: String) -> String:
	for pair in SD.ACTIONS:
		if pair[0] == action:
			return pair[1]
	return action


func _heading(parent: Node, text: String, size: int) -> Label:
	var l := _text(parent, text, size, 0)
	l.add_theme_color_override("font_color", Color(1.0, 0.85, 0.35))
	return l


func _text(parent: Node, text: String, size: int, width: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color(0.2, 0.08, 0.05))
	l.add_theme_constant_override("outline_size", maxi(4, size / 8))
	if width > 0:
		l.custom_minimum_size = Vector2(width, 0)
	parent.add_child(l)
	return l


func _box(parent: Node, action: Callable) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(360, 44)
	b.add_theme_font_size_override("font_size", 20)
	b.clip_text = true
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _button(parent: Node, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(300, 56)
	b.add_theme_font_size_override("font_size", 26)
	b.pressed.connect(action)
	parent.add_child(b)
	return b
