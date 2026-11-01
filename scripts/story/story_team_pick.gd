extends Control
## Wheel-Ball Story Mode's team picker (Nov 1, Rauel: "you drive one, pick
## two friends to drive the others; light, heavy or a blend"). Every driver
## you have, but yours: their face, name and car's weight. Pick two (A
## toggles), then KICK OFF. B: back to the match card, team unchanged.
## Then SocStory.team_picked().

const CARD := Vector2(232, 196)
const COLS := 6

var _picked: Array = []
var _cards := {}       # id -> Button
var _info: Label
var _go: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.03, 0.03, 0.04)
	add_child(bg)
	var tex := SocStory.still("wb_open")
	if tex:
		var pic := PRUI.picture(self, tex, Rect2(0, 0, 1600, 900))
		pic.modulate = Color(0.22, 0.22, 0.25)
	PRUI.label(self, "PICK YOUR TEAM-MATES", 54, "display", PRUI.ORANGE).position = Vector2(60, 28)
	_info = PRUI.label(self, "", 24, "heavy", Color(1, 1, 1, 0.85))
	_info.position = Vector2(62, 96)
	_info.size = Vector2(1480, 30)
	var grid := GridContainer.new()
	grid.columns = COLS
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	grid.position = Vector2(60, 140)
	add_child(grid)
	_picked = SocStory.mates().duplicate()
	for d in Roster.DRIVERS:
		var id := str(d.id)
		if id == SocStory.driver:
			continue
		var b := PRUI.card(grid, CARD)
		var at := AtlasTexture.new()
		at.atlas = ReactionArt.sheet("normal")
		at.region = ReactionArt.portrait(id, "normal")
		PRUI.picture(b, at, Rect2(6, 6, CARD.x - 12, 140))
		var nm := PRUI.label(b, (str(d.first) if str(d.get("first", "")) != "" else str(d.last)).to_upper(), 22, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		nm.position = Vector2(0, 146)
		nm.size = Vector2(CARD.x, 26)
		var cls := _weight(d)
		var w := PRUI.label(b, cls, 15, "heavy", PRUI.DIM, HORIZONTAL_ALIGNMENT_CENTER)
		w.position = Vector2(0, 172)
		w.size = Vector2(CARD.x, 20)
		b.pressed.connect(func(): _toggle(id))
		_cards[id] = b
	var row := HBoxContainer.new()
	row.position = Vector2(60, 790)
	row.add_theme_constant_override("separation", 24)
	add_child(row)
	_go = PRUI.menu_button(row, "KICK OFF", 300.0)
	_go.pressed.connect(func(): _done(true))
	PRUI.hint_bar(self, [PRUI.A + ["Pick / unpick"], PRUI.B + ["Back"]])
	var music := get_node_or_null("/root/Music")
	if music:
		music.add_menu_sounds(self)
	_refresh()
	var first: Button = _cards.get(_picked[0] if not _picked.is_empty() else "", null)
	if first == null and not _cards.is_empty():
		first = _cards.values()[0]
	if first:
		first.grab_focus.call_deferred()


## "LIGHT", "MEDIUM", "HEAVY" (their first car's class).
static func _weight(d: Dictionary) -> String:
	var cars: Array = d.get("cars", [])
	var i := Garage.index_of(str(cars[0])) if not cars.is_empty() else -1
	return str(Garage.CARS[i].get("class", "medium")).to_upper().replace("_PLUS", "+").replace("_", "-") if i >= 0 else "MEDIUM"


func _toggle(id: String) -> void:
	if _picked.has(id):
		_picked.erase(id)
	else:
		_picked.append(id)
		if _picked.size() > 2:
			_picked.pop_front()
	_refresh()
	if _picked.size() == 2:
		_go.grab_focus()


func _refresh() -> void:
	for id in _cards:
		var on := _picked.has(id)
		(_cards[id] as Button).modulate = Color(1, 1, 1) if on else Color(0.62, 0.62, 0.66)
		var tagged := (_cards[id] as Button).get_node_or_null("Tag")
		if on and tagged == null:
			var t := PRUI.tab(_cards[id], "ON YOUR TEAM", Vector2(8, 8), 14)
			t.name = "Tag"
		elif not on and tagged:
			tagged.queue_free()
	var names := []
	for id in _picked:
		var d := Roster.driver(str(id))
		names.append((str(d.first) if str(d.get("first", "")) != "" else str(d.last)) + " (" + _weight(d).to_lower() + ")")
	_info.text = ("You, " + " and ".join(names)) if _picked.size() == 2 else "Pick %d more." % (2 - _picked.size())
	_go.disabled = _picked.size() != 2


func _done(ok: bool) -> void:
	set_process_unhandled_input(false)
	SocStory.team_picked(_picked if ok and _picked.size() == 2 else [])


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_done(false)
