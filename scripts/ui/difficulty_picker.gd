class_name DifficultyPicker
extends Control
## (Nov 18, Rauel) The difficulty step: three big buttons (EZPZ / TUFF-E /
## FREAKIN HARD) with a short line under each, over whatever screen opens it.
## The last pick is remembered and focused. A picks, B goes back (when the
## opener gives a way back).

const CARD := Vector2(400, 300)

var on_pick := Callable()
var on_back := Callable()
var _buttons: Array[Button] = []


## Put the picker over `parent` (a full screen of its own).
static func open(parent: Node, pick: Callable, back := Callable()) -> DifficultyPicker:
	var p := DifficultyPicker.new()
	p.on_pick = pick
	p.on_back = back
	parent.add_child(p)
	return p


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.02, 0.03, 0.86)
	add_child(dim)
	var title := PRUI.label(self, "DIFFICULTY", 66, "display")
	title.position = Vector2(92, 12)
	var sub := PRUI.label(self, "THE COMPUTER RACERS' LEVEL  ·  SET FOR THE WHOLE CUP", 20, "heavy", PRUI.AMBER)
	sub.position = Vector2(96, 86)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 40)
	row.position = Vector2(800 - (CARD.x * 3 + 80) / 2.0, 260)
	add_child(row)
	for i in 3:
		var b := PRUI.card(row, CARD)
		var col: Color = RaceDifficulty.COLORS[i]
		var bar := ColorRect.new()
		bar.color = col
		bar.position = Vector2(0, 0)
		bar.size = Vector2(CARD.x, 14)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(bar)
		var nm := PRUI.label(b, RaceDifficulty.NAMES[i], 52 if i < 2 else 44, "display", col, HORIZONTAL_ALIGNMENT_CENTER)
		nm.position = Vector2(0, 90)
		nm.size = Vector2(CARD.x, 70)
		var bl := PRUI.label(b, RaceDifficulty.BLURBS[i], 26, "medium", Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_CENTER)
		bl.position = Vector2(0, 180)
		bl.size = Vector2(CARD.x, 40)
		var idx := i
		b.pressed.connect(func(): _pick(idx))
		_buttons.append(b)
	for i in 3:
		var b := _buttons[i]
		b.focus_neighbor_left = b.get_path_to(_buttons[posmod(i - 1, 3)])
		b.focus_neighbor_right = b.get_path_to(_buttons[(i + 1) % 3])
		b.focus_neighbor_top = b.get_path_to(b)
		b.focus_neighbor_bottom = b.get_path_to(b)
	var hints: Array = [PRUI.A + ["Select"]]
	if on_back.is_valid():
		hints.append(PRUI.B + ["Back"])
	PRUI.hint_bar(self, hints)
	_focus.call_deferred()
	var music := get_node_or_null("/root/Music")
	if music:
		music.add_menu_sounds(self)


func _focus() -> void:
	if is_inside_tree():
		_buttons[RaceDifficulty.level()].grab_focus()


func _pick(i: int) -> void:
	RaceDifficulty.set_level(i)
	var cb := on_pick
	queue_free()
	if cb.is_valid():
		cb.call()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if on_back.is_valid():
			var cb := on_back
			queue_free()
			cb.call()
	elif event.is_pressed():
		get_viewport().set_input_as_handled()   # (nothing reaches the screen behind)
