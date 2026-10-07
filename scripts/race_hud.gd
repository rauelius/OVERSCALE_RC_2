class_name RaceHUD
extends CanvasLayer
## Race information on screen: lap counter, timers, countdown, checkpoint
## splits, wrong-way warning, the finish screen, and the pause menu.
## The layout is built in code below; tweak sizes and colors there.

signal retry_pressed
signal menu_pressed
signal reset_pressed

const GOOD := Color(0.35, 1.0, 0.45)
const BAD := Color(1.0, 0.35, 0.3)
const GOLD := Color(1.0, 0.8, 0.2)

var _laps := 3
var _lap_label: Label
var _time_label: Label
var _total_label: Label
var _best_label: Label
var _center: Label
var _split: Label
var _wrong: Label
var _offtrack: Label
var _finish: PanelContainer
var _finish_text: Label
var _victory: TextureRect
var _victory_label: Label
var _pause: PanelContainer
var _settings_menu: SettingsMenu
var _place: Label
var _item: Label
var _item_hint: Label
var _slot: TextureRect
var _slot_icon: TextureRect
var _items_on := false
var _roll_left := 0.0
var _roll_item := ""
var _roll_tick := 0.0
const ITEM_ICONS := ["dart", "balloon", "shield", "magnet", "surge", "drone"]
var _center_timer := 0.0
var _split_timer := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var box := VBoxContainer.new()
	box.position = Vector2(24, 20)
	add_child(box)
	_lap_label = _label(box, "LAP 1/3", 44)
	_time_label = _label(box, "0:00.00", 32)
	_total_label = _label(box, "TOTAL 0:00.00", 20)
	_best_label = _label(box, "BEST LAP --:--.--", 20)
	_best_label.modulate = GOLD

	_place = _label(self, "", 64)
	_place.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_place.offset_left = -360
	_place.offset_right = -28
	_place.offset_top = 16
	_place.offset_bottom = 100
	_place.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_place.visible = false

	# The item slot, top middle: the frame, the item's icon in it, its name
	# and the buttons underneath.
	_slot = TextureRect.new()
	_slot.texture = load("res://assets/ui/items/slot_frame.png")
	_slot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_slot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_slot.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_slot.offset_left = -64
	_slot.offset_right = 64
	_slot.offset_top = 10
	_slot.offset_bottom = 138
	_slot.pivot_offset = Vector2(64, 64)
	_slot.visible = false
	add_child(_slot)
	_slot_icon = TextureRect.new()
	_slot_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_slot_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_slot_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_slot_icon.offset_left = 18
	_slot_icon.offset_top = 18
	_slot_icon.offset_right = -18
	_slot_icon.offset_bottom = -18
	_slot.add_child(_slot_icon)
	_item = _label(self, "", 22)
	_item.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_item.offset_left = -220
	_item.offset_right = 220
	_item.offset_top = 138
	_item.offset_bottom = 166
	_item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_item_hint = _label(self, "", 16)
	_item_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_item_hint.offset_left = -260
	_item_hint.offset_right = 260
	_item_hint.offset_top = 164
	_item_hint.offset_bottom = 186
	_item_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_item_hint.modulate = Color(1, 1, 1, 0.75)

	_center = _label(self, "", 140)
	_center.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_center.offset_left = -400
	_center.offset_right = 400
	_center.offset_top = -170
	_center.offset_bottom = 10
	_center.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_split = _label(self, "", 36)
	_split.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_split.offset_left = -300
	_split.offset_right = 300
	_split.offset_top = 190
	_split.offset_bottom = 246
	_split.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_wrong = _label(self, "WRONG WAY", 64)
	_wrong.modulate = BAD
	_wrong.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_wrong.offset_left = -400
	_wrong.offset_right = 400
	_wrong.offset_top = 40
	_wrong.offset_bottom = 120
	_wrong.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_wrong.visible = false

	_offtrack = _label(self, "", 44)
	_offtrack.modulate = GOLD
	_offtrack.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_offtrack.offset_left = -400
	_offtrack.offset_right = 400
	_offtrack.offset_top = 120
	_offtrack.offset_bottom = 180
	_offtrack.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	_finish = _panel()
	var fbox := _finish.get_child(0) as VBoxContainer
	_finish_text = _label(fbox, "", 26)
	_finish_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button(fbox, "Race again", func(): retry_pressed.emit())
	_button(fbox, "Track select", func(): menu_pressed.emit())
	_finish.visible = false
	# The winner's victory pose, left of the results.
	_victory = TextureRect.new()
	_victory.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_victory.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_victory.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	_victory.offset_left = 90
	_victory.offset_right = 470
	_victory.offset_top = -330
	_victory.offset_bottom = 300
	_victory.visible = false
	_victory.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_victory)
	_victory_label = Label.new()
	_victory_label.add_theme_font_override("font", PRUI.font("display"))
	_victory_label.add_theme_font_size_override("font_size", 44)
	_victory_label.add_theme_color_override("font_color", PRUI.ORANGE)
	_victory_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	_victory_label.add_theme_constant_override("outline_size", 8)
	_victory_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	_victory_label.offset_left = 60
	_victory_label.offset_right = 500
	_victory_label.offset_top = 300
	_victory_label.offset_bottom = 360
	_victory_label.visible = false
	add_child(_victory_label)

	_pause = _panel()
	var pbox := _pause.get_child(0) as VBoxContainer
	var ptitle := _label(pbox, "PAUSED", 48)
	ptitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_button(pbox, "Resume", func(): _set_paused(false))
	_button(pbox, "Reset to checkpoint", func():
		_set_paused(false)
		reset_pressed.emit())
	_button(pbox, "Restart", func(): retry_pressed.emit())
	var settings_button := _button(pbox, "Settings", func(): pass)
	settings_button.pressed.connect(func():
		_pause.visible = false
		var m := SettingsMenu.open(self)
		_settings_menu = m
		m.closed.connect(func():
			_pause.visible = true
			settings_button.grab_focus()))
	_button(pbox, "Track select", func(): menu_pressed.emit())
	_pause.visible = false
	var music := get_node_or_null("/root/Music")
	if music:
		music.add_menu_sounds(self)


func set_track(track_name: String, laps: int, best_lap: float) -> void:
	_laps = laps
	_best_label.text = ("BEST %s" if laps == 0 else "BEST LAP %s") % Records.format_time(best_lap)
	_lap_label.text = "SPRINT" if laps == 0 else "LAP 1/%d" % laps


func show_countdown(n: int) -> void:
	_center_text(str(n), Color.WHITE, 1.2)


func show_go() -> void:
	_center_text("GO!", GOOD, 0.8)


func update_times(lap: int, lap_time: float, total: float) -> void:
	_lap_label.text = "SPRINT" if _laps == 0 else "LAP %d/%d" % [lap, _laps]
	_time_label.text = Records.format_time(lap_time)
	_total_label.text = "TOTAL %s" % Records.format_time(total)


func show_split(delta: float) -> void:
	_split.text = ("%+.2f" % delta)
	_split.modulate = GOOD if delta <= 0.0 else BAD
	_split_timer = 2.0


func show_lap(lap: int, lap_time: float, record: bool) -> void:
	if _laps == 0:
		if record:
			_best_label.text = "BEST %s" % Records.format_time(lap_time)
		return
	if record:
		_best_label.text = "BEST LAP %s" % Records.format_time(lap_time)
		_center_text("NEW BEST LAP!", GOLD, 1.8)
	elif lap < _laps:
		_center_text("LAP %d" % (lap + 1), Color.WHITE, 1.2)
	if lap == _laps - 1:
		_center_text("FINAL LAP", GOLD, 1.5)


## The item you're holding ("" empties the slot). A new one spins through
## the icons for a moment first, like a slot machine.
func set_item(item: String) -> void:
	if item != "" and _items_on:
		_roll_item = item
		_roll_left = 0.45
		_roll_tick = 0.0
		_item.text = ""
		_item_hint.text = ""
		return
	_show_item(item)


func _show_item(item: String) -> void:
	_roll_left = 0.0
	_item.visible = item != ""
	_item_hint.visible = item != ""
	_slot.modulate = Color(1, 1, 1, 1.0 if item != "" else 0.45)
	_slot_icon.texture = _icon(item) if item != "" else null
	if item != "":
		_item.text = Weapons.NAMES.get(item, item.to_upper())
		_item.modulate = Weapons.COLORS.get(item, Color.WHITE)
		var pad := Input.get_connected_joypads().size() > 0
		_item_hint.text = "%s use   ·   %s drop" % [_S().binding_text("use_item", pad), _S().binding_text("dump_item", pad)]
		_slot.scale = Vector2(1.25, 1.25)
		create_tween().tween_property(_slot, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _icon(item: String) -> Texture2D:
	var path := "res://assets/ui/items/%s.png" % item
	return load(path) if ResourceLoader.exists(path) else null


func _S() -> Node:
	return get_node("/root/Settings")


func set_place_visible(on: bool) -> void:
	_place.visible = on
	# Items are a race thing: the slot shows in races only.
	_items_on = on
	_slot.visible = on


## Your position in a race, e.g. "3rd / 6".
func set_place(place: int, total: int) -> void:
	_place.text = "%s / %d" % [ordinal(place), total]
	_place.modulate = GOLD if place == 1 else Color.WHITE


static func ordinal(n: int) -> String:
	var suffix := "th"
	if n % 100 < 11 or n % 100 > 13:
		suffix = ["th", "st", "nd", "rd", "th", "th", "th", "th", "th", "th"][n % 10]
	return "%d%s" % [n, suffix]


## The winner's victory pose beside the results (driver_id "" = none).
func show_victory(driver_id: String, caption: String) -> void:
	if driver_id == "":
		return
	var tex := Roster.art(Roster.driver(driver_id), "victory")
	if tex == null:
		return
	_victory.texture = tex
	_victory.visible = true
	_victory_label.text = caption
	_victory_label.visible = true


## The race results; called again as the AI racers cross the line.
func show_race_finish(lines: Array[String], place: int, first_time: bool) -> void:
	var text := ["YOU FINISHED %s!" % ordinal(place).to_upper(), ""]
	text.append_array(lines)
	_finish_text.text = "\n".join(text)
	if first_time:
		_center.text = ""
		_finish.visible = true
		(_finish.get_child(0).get_child(1) as Button).grab_focus()


func set_wrong_way(on: bool) -> void:
	_wrong.visible = on


## Off the track: "BACK TO THE TRACK" with the seconds left ("" hides it).
func set_off_track(seconds_left: float) -> void:
	_offtrack.text = "" if seconds_left < 0.0 else "BACK TO THE TRACK  %d" % ceili(seconds_left)


func show_finish(total: float, lap_times: Array[float], best_lap: float, best_total: float, total_record: bool) -> void:
	var lines := ["FINISH!", ""]
	for i in lap_times.size():
		if _laps == 0:
			break
		lines.append("Lap %d   %s" % [i + 1, Records.format_time(lap_times[i])])
	if _laps == 0:
		lines.append("Time   %s%s" % [Records.format_time(total), "   NEW RECORD!" if total_record else ""])
		lines.append("Best   %s" % Records.format_time(best_total))
		_finish_text.text = "\n".join(lines)
		return
	lines.append("")
	lines.append("Total   %s%s" % [Records.format_time(total), "   NEW RECORD!" if total_record else ""])
	lines.append("Best lap   %s" % Records.format_time(best_lap))
	lines.append("Best total   %s" % Records.format_time(best_total))
	_finish_text.text = "\n".join(lines)
	_center.text = ""
	_finish.visible = true
	(_finish.get_child(0).get_child(1) as Button).grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if _finish.visible or is_instance_valid(_settings_menu):
		return
	if event.is_action_pressed("pause") or (get_tree().paused and event.is_action_pressed("ui_cancel")):
		_set_paused(not get_tree().paused)
		get_viewport().set_input_as_handled()


func _set_paused(on: bool) -> void:
	get_tree().paused = on
	_pause.visible = on
	if on:
		(_pause.get_child(0).get_child(1) as Button).grab_focus()


func _process(delta: float) -> void:
	if _roll_left > 0.0:
		_roll_left -= delta
		_roll_tick -= delta
		if _roll_left <= 0.0:
			_show_item(_roll_item)
		elif _roll_tick <= 0.0:
			_roll_tick = 0.07
			_slot.modulate = Color.WHITE
			_slot_icon.texture = _icon(ITEM_ICONS[randi() % ITEM_ICONS.size()])
	if _center_timer > 0.0:
		_center_timer -= delta
		if _center_timer <= 0.0:
			_center.text = ""
	if _split_timer > 0.0:
		_split_timer -= delta
		if _split_timer <= 0.0:
			_split.text = ""


func _center_text(text: String, color: Color, seconds: float) -> void:
	_center.text = text
	_center.modulate = color
	_center_timer = seconds


func _label(parent: Node, text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", maxi(6, size / 5))
	parent.add_child(l)
	return l


func _panel() -> PanelContainer:
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.05, 0.08, 0.85)
	style.set_corner_radius_all(16)
	style.set_content_margin_all(32)
	panel.add_theme_stylebox_override("panel", style)
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)
	add_child(panel)
	return panel


func _button(parent: Node, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(320, 56)
	b.add_theme_font_size_override("font_size", 26)
	b.pressed.connect(action)
	parent.add_child(b)
	return b
