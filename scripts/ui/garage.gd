class_name GarageScreen
extends Control
## The garage (Rauel's car-select concept): your car big in the garage,
## a carousel of the cars your driver can take along the bottom, the car's
## card and your driver's profile on the right. Left/right (or the
## carousel) to look, A to take that car, X to change the paint, B back.

const CARD := Vector2(250, 150)
const PAINTS := [
	Color(0, 0, 0, 0),   # the car's own colour
	Color(0.95, 0.12, 0.1), Color(1.0, 0.45, 0.08), Color(1.0, 0.82, 0.15), Color(0.3, 0.85, 0.3),
	Color(0.1, 0.75, 0.75), Color(0.15, 0.45, 1.0), Color(0.55, 0.25, 0.9), Color(0.95, 0.35, 0.6),
	Color(0.95, 0.95, 0.95), Color(0.5, 0.52, 0.55), Color(0.08, 0.08, 0.1),
]

var _backdrop: GarageBackdrop
var _pool: Array[int] = []
var _cards: Array[Button] = []
var _shown := 0
var _paint_i := 0
var _name: Label
var _kind: Label
var _who: Label
var _story: ScrollText
var _paint_label: Label
var _swatch: ColorRect
var _taken: Label
## "mine": your driver's cars, to pick and paint; "all": every car, to see
## who can drive which (Garage → All cars).
## Opened from the main menu's Garage list (All Cars / Drivers): Back goes
## back to that list, not the main menu (Oct 20, Rauel).
static var back_to_list := false
static var view := "all"   # (Oct 11, Rauel: "My Car & Paint" is gone; All Cars paints too)
var _mine: Array[int] = []
var _prof_pic: TextureRect
var _prof_name: Label
var _prof_arch: Label
var _prof_bars: Array = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if Garage.selected < 0:
		Garage.selected = Garage.load_choice()
	var d := Roster.current()
	_pool = Garage.pool_for(d)
	# (Oct 29) The developer build: the new drivers' cars too, for anyone.
	_pool += Garage.dev_extras()
	if not Garage.selected in _pool:
		Garage.choose(_pool[0])
	_mine = _pool.duplicate()
	if view == "all":
		_pool = Garage.in_game()
	_paint_i = _paint_index(Garage.CARS[Garage.selected], Garage.paint)

	_backdrop = GarageBackdrop.new()
	add_child(_backdrop)
	_backdrop.frame("garage")
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.material = _shade()
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	PRUI.logo(self, Vector2(40, 26), 0.7)
	var h := PRUI.label(self, "GARAGE" if view == "mine" else "ALL CARS", 60, "display", PRUI.ORANGE)
	h.position = Vector2(44, 150)

	# The car's card.
	var card := PRUI.panel(self, Rect2(1140, 70, 430, 254), PRUI.PANEL, Color(1, 0.5, 0.1, 0.45))
	_name = PRUI.label(card, "", 40, "display")
	_name.position = Vector2(22, 12)
	_kind = PRUI.label(card, "", 18, "heavy", PRUI.DIM)
	_kind.position = Vector2(24, 64)
	_who = PRUI.label(card, "", 18, "heavy", Color(1, 1, 1, 0.85))
	_who.position = Vector2(24, 90)
	_who.size = Vector2(390, 24)
	_who.clip_text = true
	# The car's story (Garage.STORIES; Nov 23: the story session's rewrite,
	# a little taller and smaller so the longest, 190 characters, fits).
	_story = ScrollText.make(card, Rect2(24, 114, 390, 94), 16, "medium", Color(1, 1, 1, 0.8))
	_paint_label = PRUI.label(card, "", 20, "heavy", PRUI.AMBER)
	_paint_label.position = Vector2(64, 212)
	_swatch = ColorRect.new()
	_swatch.position = Vector2(24, 214)
	_swatch.size = Vector2(28, 28)
	card.add_child(_swatch)
	_taken = PRUI.label(card, "", 18, "heavy", Color(0.5, 1.0, 0.55), HORIZONTAL_ALIGNMENT_RIGHT)
	_taken.position = Vector2(220, 216)
	_taken.size = Vector2(190, 24)

	# The driver of the car on show (Oct 11, Rauel: not just the last one
	# you played).
	var prof := PRUI.panel(self, Rect2(1140, 350, 430, 186), PRUI.PANEL, Color(1, 0.5, 0.1, 0.35))
	PRUI.tab(prof, "DRIVER PROFILE", Vector2(-8, -18), 20)
	_prof_pic = PRUI.picture(prof, Roster.art(d, "portrait"), Rect2(14, 26, 140, 140))
	_prof_name = PRUI.label(prof, Roster.full_name(d).to_upper(), 28, "display")
	_prof_name.position = Vector2(168, 24)
	_prof_arch = PRUI.label(prof, str(d.archetype).to_upper(), 18, "heavy", PRUI.AMBER)
	_prof_arch.position = Vector2(170, 62)
	var stats := VBoxContainer.new()
	stats.position = Vector2(170, 92)
	stats.add_theme_constant_override("separation", 0)
	prof.add_child(stats)
	for s in [["Control", d.control], ["Drift", d.drift], ["Boost", d.boost], ["Speed", d.speed]]:
		var row := PRUI.stat_row(stats, s[0], s[1], 244)
		row.get_parent().custom_minimum_size.y = 18
		_prof_bars.append(row)

	# The carousel.
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(30, 622)
	scroll.size = Vector2(1540, 196)
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	scroll.follow_focus = true
	add_child(scroll)
	var pad := MarginContainer.new()
	for side: String in ["left", "top", "right", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 12)
	scroll.add_child(pad)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	pad.add_child(row)
	for idx in _pool:
		var c: Dictionary = Garage.CARS[idx]
		var b := PRUI.card(row, CARD)
		PRUI.picture(b, PRUI.car_picture(c.id), Rect2(6, 4, CARD.x - 12, 108), false)
		var stripe := PRUI.label(b, "//", 22, "display", PRUI.ORANGE)
		stripe.position = Vector2(12, 112)
		var n := PRUI.label(b, str(c.name).to_upper(), 22, "display")
		n.position = Vector2(40, 110)
		var tag := Garage.kind_label(c)
		PRUI.label(b, tag, 14, "heavy", PRUI.DIM).position = Vector2(CARD.x - 12 - 9 * tag.length(), 8)
		b.focus_entered.connect(func(): _show(idx))
		b.pressed.connect(func(): _take(idx))
		_cards.append(b)
	if view == "mine":
		PRUI.hint_bar(self, [PRUI.A + ["Take this car"], PRUI.X + ["Paint"], PRUI.B + ["Back"]])
	else:
		PRUI.hint_bar(self, [PRUI.A + ["Take this car (if your driver can)"], PRUI.X + ["Paint (your cars)"], ["RS", Color(0.85, 0.85, 0.9), "Turn the car"], PRUI.B + ["Back"]])
	# (Nov 9, Rauel) All Cars starts on Amelia's car, not the last one picked.
	var start := Garage.selected
	if view == "all":
		var am := Garage.pool_for(Roster.DRIVERS[maxi(Roster.index_of("amelia"), 0)])
		if not am.is_empty() and _pool.has(am[0]):
			start = am[0]
	var at := maxi(_pool.find(start), 0)
	_cards[at].grab_focus()
	_show(_pool[at])
	var music := get_node_or_null("/root/Music")
	if music:
		music.play_track("menu")
		music.add_menu_sounds(self)


## The paints to cycle through for a car: its factory colours, the custom
## swatches, then the Connecticut Tour paints it's earned (CTTour: a level
## won without losing a life in this car). Index 0 is the car's own colour
## (saved as "no paint").
func _paints_for(c: Dictionary) -> Array:
	var out: Array = [Color(0, 0, 0, 0)]
	var factory := Garage.paints_of(c)
	for k in range(1, factory.size()):
		out.append(factory[k])
	for k in range(1, PAINTS.size()):
		out.append(PAINTS[k])
	if Edition.is_dev():
		# (Oct 29) Rauel's developer build: every Connecticut Tour paint.
		for k in CTTour.PAINT_ORDER:
			out.append(CTTour.PAINTS[k].color)
	else:
		out.append_array(CTTour.paint_colors(str(c.id)))
	return out


func _paint_index(c: Dictionary, col: Color) -> int:
	return maxi(_paints_for(c).find(col), 0)


func _show(idx: int) -> void:
	_shown = idx
	var c: Dictionary = Garage.CARS[idx]
	var mine := idx == Garage.selected
	var paint: Color = _paints_for(c)[_paint_i] if mine else Color(0, 0, 0, 0)
	_backdrop.show_car(idx, paint)
	_name.text = str(c.name).to_upper()
	_kind.text = Garage.kind_label(c)
	var drivers: Array[String] = []
	for d in Roster.DRIVERS:
		if c.id in d.cars:
			drivers.append(Roster.full_name(d))
	_who.text = ("Driven by " + ", ".join(drivers) + ".") if not drivers.is_empty() else "Every driver can take this one."
	_story.set_text(str(Garage.STORIES.get(c.id, "")))
	var owner_d := Roster.current()
	if view == "all":
		for dd in Roster.DRIVERS:
			if c.id in dd.cars:
				owner_d = dd
				break
	_show_driver(owner_d)
	# Their 3D model stands by the car (Oct 13, Rauel).
	_backdrop.show_driver(str(owner_d.get("id", "")))
	_taken.text = "YOUR CAR" if mine else ("" if idx in _mine else "NOT %s'S" % str(Roster.current().get("first", "YOUR DRIVER")).to_upper())
	_update_paint()


func _update_paint() -> void:
	var c: Dictionary = Garage.CARS[_shown]
	var mine := _shown == Garage.selected
	var list := _paints_for(c)
	var i := _paint_i if mine else 0
	var col: Color = list[i] if i > 0 else c.paint
	_swatch.color = col
	var factory := Garage.paints_of(c).size()
	var what := "CUSTOM"
	if i < factory:
		what = "FACTORY" if factory == 1 else "FACTORY %d OF %d" % [i + 1, factory]
	var tour := CTTour.paint_named(col) if i > 0 else ""
	if tour != "":
		what = "CONNECTICUT TOUR: " + tour.to_upper()
	_paint_label.text = "PAINT: " + what + ("   (X TO CHANGE)" if _shown in _mine else "")


func _take(idx: int) -> void:
	if not idx in _mine:
		Music.play_sfx("deny")
		return
	if idx != Garage.selected:
		Garage.choose(idx)
		_paint_i = 0
		Garage.set_paint(Color(0, 0, 0, 0))
		Music.play_sfx("car_select")
	_show(idx)


func _cycle_paint() -> void:
	if _shown != Garage.selected:
		_take(_shown)
	var c: Dictionary = Garage.CARS[_shown]
	var list := _paints_for(c)
	_paint_i = (_paint_i + 1) % list.size()
	Garage.set_paint(list[_paint_i])
	_backdrop.set_paint(list[_paint_i] if _paint_i > 0 else c.paint)
	_update_paint()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file("res://scenes/menu.tscn")
	elif (event.is_action_pressed("dump_item") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_X)) and _shown in _mine:
		get_viewport().set_input_as_handled()
		_cycle_paint()


## The driver panel: the driver of the car on show.
func _show_driver(d: Dictionary) -> void:
	_prof_pic.texture = Roster.art(d, "portrait")
	_prof_name.text = Roster.full_name(d).to_upper()
	_prof_arch.text = str(d.archetype).to_upper()
	var vals := [d.control, d.drift, d.boost, d.speed]
	for i in mini(vals.size(), _prof_bars.size()):
		_prof_bars[i].value = int(vals[i])


## The right stick turns the car on show (Oct 11, Rauel).
func _process(delta: float) -> void:
	var x := 0.0
	for pad in Input.get_connected_joypads():
		var a := Input.get_joy_axis(pad, JOY_AXIS_RIGHT_X)
		if absf(a) > absf(x):
			x = a
	if absf(x) > 0.15:
		_backdrop.turn(x * 3.0 * delta)


func _shade() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
void fragment() {
	float l = smoothstep(0.3, 0.0, UV.x) * 0.7;
	float r = smoothstep(0.66, 1.0, UV.x) * 0.55;
	float b = smoothstep(0.62, 1.0, UV.y) * 0.75;
	COLOR = vec4(0.02, 0.02, 0.03, max(max(l, r), b));
}
"""
	m.shader = sh
	return m
