extends Control
## Music Lounge's stage picker (Nov 22, Rauel: design/nov22-lounge-stages.md):
## before each song and each Music Battle, a row of stage cards with pictures
## rendered from the game; the highlighted one big above them. Starts on the
## stage picked last on this save (RhythmVenue.last_pick). All six are open,
## in the Demo too.
## A plays on it (RhythmSession.stage_id, remembered); B goes back to the songs.

const CARD := Vector2(236, 170)
const PIC := Vector2(228, 128)
const BIG := Rect2(400, 150, 800, 450)

var _cards: Array[Button] = []
var _big: TextureRect
var _blank: ColorRect
var _name: Label
var _current := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	RhythmInput.ensure_actions()
	var bg := ColorRect.new()
	bg.color = Color(0.045, 0.035, 0.07)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	RhythmSession.backdrop(self, "res://assets/ui/rhythm/bg_stage_select.jpg")   # (Nov 23)
	RhythmSession.lounge_header(self, "PICK A STAGE")

	# The highlighted stage, big.
	var frame := ColorRect.new()
	frame.color = Color(1.0, 0.7, 0.18, 0.9)
	frame.position = BIG.position - Vector2(4, 4)
	frame.size = BIG.size + Vector2(8, 8)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)
	_blank = ColorRect.new()
	_blank.color = Color(0.1, 0.09, 0.14)
	_blank.position = BIG.position
	_blank.size = BIG.size
	_blank.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_blank)
	_big = PRUI.picture(self, null, BIG)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.55)
	shade.position = Vector2(BIG.position.x, BIG.end.y - 64)
	shade.size = Vector2(BIG.size.x, 64)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	_name = PRUI.label(self, "", 40, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_name.position = Vector2(BIG.position.x, BIG.end.y - 62)
	_name.size = Vector2(BIG.size.x, 60)

	# The cards, in one row.
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	var n := RhythmVenue.LIST.size()
	row.position = Vector2((1600.0 - (n * CARD.x + (n - 1) * 14)) / 2.0, 628)
	add_child(row)
	for v in RhythmVenue.LIST:
		_cards.append(_card(row, v))
	PRUI.hint_bar(self, [PRUI.A + ["Play here"], PRUI.B + ["Back"]])
	var music := get_node_or_null("/root/Music")
	if music:
		music.add_menu_sounds(self)
	var start := 0
	var last := RhythmVenue.last_pick()
	for i in n:
		if str(RhythmVenue.LIST[i].id) == last:
			start = i
	_cards[start].grab_focus()
	_show(str(RhythmVenue.LIST[start].id))


## (Nov 23) The art session's painting of the stage (Rauel Q17); before it
## came, a picture rendered from the game (tools/rhythm/render_stage_cards.gd).
static func picture_of(id: String) -> Texture2D:
	for p in ["res://assets/ui/rhythm/stages/art/%s.jpg" % id, "res://assets/ui/rhythm/stages/%s.jpg" % id]:
		if ResourceLoader.exists(p):
			return load(p)
	return null


func _card(parent: Node, v: Dictionary) -> Button:
	var id := str(v.id)
	var b := PRUI.card(parent, CARD)
	var tex := picture_of(id)
	if tex:
		PRUI.picture(b, tex, Rect2(Vector2(4, 4), PIC))
	else:
		var c := ColorRect.new()
		c.color = Color(0.12, 0.11, 0.17)
		c.position = Vector2(4, 4)
		c.size = PIC
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(c)
	var l := PRUI.label(b, str(v.name).to_upper(), 14, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	l.position = Vector2(2, PIC.y + 6)
	l.size = Vector2(CARD.x - 4, CARD.y - PIC.y - 8)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	b.focus_entered.connect(func(): _show(id))
	b.pressed.connect(func(): _pick(id))
	return b


func _show(id: String) -> void:
	if id == _current:
		return
	_current = id
	_big.texture = picture_of(id)
	_name.text = str(RhythmVenue.find(id).get("name", id)).to_upper()


func _pick(id: String) -> void:
	RhythmVenue.remember(id)
	RhythmSession.stage_id = id
	Music.play_sfx("car_select")
	get_tree().change_scene_to_file(RhythmSession.after_stage)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file(RhythmSession.DEV_SCENE)
