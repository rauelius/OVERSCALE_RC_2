extends Control
## Cinematics (Rauel, Nov 11): watch the story scenes again. On the left, the
## Finale, each mode's story and every driver; on the right, the chosen
## one's scenes (intros, endings and the rest). Only scenes you've seen
## (Cinematics.groups); in Godot, all of them. A: watch. B: back.

var _groups: Array = []
var _left: VBoxContainer
var _right: VBoxContainer
var _left_buttons: Array[Button] = []
var _title: Label
var _shown := -1


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.045, 0.04, 0.045)
	add_child(bg)
	PRUI.label(self, "CINEMATICS", 70, "display", PRUI.ORANGE).position = Vector2(40, 14)
	PRUI.label(self, "W A T C H   T H E   S T O R Y   A G A I N", 20, "heavy", Color(1, 1, 1, 0.7)).position = Vector2(44, 94)
	_groups = Cinematics.groups(Edition.is_dev())   # (Nov 17: the developer unlock too)
	var lp := PRUI.panel(self, Rect2(40, 140, 560, 680))
	_left = _list(lp, Vector2(536, 656))
	var rp := PRUI.panel(self, Rect2(620, 140, 940, 680))
	_title = PRUI.label(rp, "", 30, "display", PRUI.AMBER)
	_title.position = Vector2(24, 12)
	var rs := _list(rp, Vector2(916, 600))
	rs.get_parent().position.y = 66
	_right = rs
	for i in _groups.size():
		var b := _row(_left, str(_groups[i].name).to_upper(), 520)
		b.focus_entered.connect(func(): _show(i))
		b.pressed.connect(func(): _enter(i))
		_left_buttons.append(b)
	PRUI.hint_bar(self, [PRUI.A + ["Watch"], PRUI.B + ["Back"]])
	var music := get_node_or_null("/root/Music")
	if music:
		music.play_track("menu")
		music.add_menu_sounds(self)
	if _groups.is_empty():
		_title.text = "NOTHING TO WATCH YET"
		return
	var g := clampi(Cinematics.group, 0, _groups.size() - 1)
	_show(g)
	# Back from watching: the entry it was.
	var e := Cinematics.entry
	if Cinematics.group == g and e >= 0 and e < _right.get_child_count():
		(_right.get_child(e) as Button).grab_focus.call_deferred()
	else:
		_left_buttons[g].grab_focus.call_deferred()


func _list(parent: Control, size: Vector2) -> VBoxContainer:
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(12, 12)
	scroll.size = size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	parent.add_child(scroll)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	scroll.add_child(col)
	return col


func _row(parent: Control, text: String, width: float) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(width, 48)
	b.add_theme_stylebox_override("normal", PRUI.box(Color(1, 1, 1, 0.03), Color(0, 0, 0, 0), 0, 0.0, 3))
	for st in ["hover", "focus", "pressed"]:
		b.add_theme_stylebox_override(st, PRUI.box(Color(1, 0.46, 0.07, 0.25), PRUI.ORANGE, 2, 0.0, 3))
	b.mouse_entered.connect(func(): b.grab_focus())
	parent.add_child(b)
	var l := PRUI.label(b, text, 26, "display")
	l.position = Vector2(16, 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


## The group's scenes on the right.
func _show(i: int) -> void:
	if i == _shown:
		return
	_shown = i
	Cinematics.group = i
	_title.text = str(_groups[i].name).to_upper()
	for c in _right.get_children():
		_right.remove_child(c)
		c.queue_free()
	var entries: Array = _groups[i].entries
	for k in entries.size():
		var e: Dictionary = entries[k]
		var b := _row(_right, str(e.name).to_upper(), 900)
		b.pressed.connect(func():
			Cinematics.group = i
			Cinematics.entry = k
			Cinematics.play(e))
		b.focus_neighbor_left = b.get_path_to(_left_buttons[i])
	for b in _left_buttons:
		b.focus_neighbor_right = b.get_path_to(_right.get_child(0)) if _right.get_child_count() > 0 else NodePath("")


func _enter(i: int) -> void:
	_show(i)
	if _right.get_child_count() > 0:
		(_right.get_child(0) as Button).grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	var fo := get_viewport().gui_get_focus_owner()
	if fo and _right.is_ancestor_of(fo) and _shown >= 0:
		_left_buttons[_shown].grab_focus()
		return
	Cinematics.group = 0
	Cinematics.entry = -1
	get_tree().change_scene_to_file("res://scenes/menu.tscn")
