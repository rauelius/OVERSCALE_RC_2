extends Control
## Garage → Drivers: all twelve drivers. Left/right through them; each with
## their portrait, archetype, skill level, stats, the five cars that are
## theirs, their Battlesville special and a bio panel
## (Rauel is writing the bios: the blurb shows until then). A makes them
## your driver.

## Bios, by driver id (empty: not written yet).
const BIOS := {}

var _i := 0
var _cards: Array[Button] = []
var _pic: TextureRect
var _face: TextureRect
var _name: Label
var _arch: Label
var _skill: Label
var _stats: VBoxContainer
var _cars: Label
var _special: Label
var _bio: Label
var _yours: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.05, 0.045, 0.05)
	add_child(bg)
	PRUI.logo(self, Vector2(40, 26), 0.6)
	PRUI.label(self, "DRIVERS", 60, "display", PRUI.ORANGE).position = Vector2(44, 128)
	_i = Roster.selected if Roster.selected >= 0 else Roster.load_choice()

	var big := PRUI.panel(self, Rect2(40, 210, 520, 380), PRUI.PANEL, Color(1, 0.5, 0.1, 0.4))
	# (Oct 11, Rauel: the full-body art filling this box cropped to the
	# middle - now the face portrait big and the full figure uncropped.)
	_face = PRUI.picture(big, null, Rect2(10, 20, 340, 340))
	_pic = PRUI.picture(big, null, Rect2(352, 10, 158, 360), false)
	var info := PRUI.panel(self, Rect2(590, 210, 970, 380), PRUI.PANEL, Color(1, 0.5, 0.1, 0.3))
	_name = PRUI.label(info, "", 46, "display")
	_name.position = Vector2(24, 12)
	_arch = PRUI.label(info, "", 22, "heavy", PRUI.AMBER)
	_arch.position = Vector2(26, 70)
	_skill = PRUI.label(info, "", 18, "heavy", PRUI.DIM)
	_skill.position = Vector2(26, 100)
	_yours = PRUI.label(info, "", 18, "heavy", Color(0.5, 1.0, 0.55), HORIZONTAL_ALIGNMENT_RIGHT)
	_yours.position = Vector2(700, 24)
	_yours.size = Vector2(240, 24)
	_stats = VBoxContainer.new()
	_stats.position = Vector2(26, 134)
	_stats.add_theme_constant_override("separation", 2)
	info.add_child(_stats)
	PRUI.label(info, "BIO", 18, "heavy", PRUI.AMBER).position = Vector2(420, 130)
	_bio = PRUI.label(info, "", 19, "medium", Color(1, 1, 1, 0.88))
	_bio.position = Vector2(420, 156)
	_bio.size = Vector2(520, 120)
	_bio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_special = PRUI.label(info, "", 19, "heavy", Color(0.85, 0.6, 1.0))
	_special.position = Vector2(420, 282)
	_cars = PRUI.label(info, "", 18, "medium", Color(1, 1, 1, 0.75))
	_cars.position = Vector2(26, 312)
	_cars.size = Vector2(920, 60)
	_cars.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	# The row of portraits.
	var row := HBoxContainer.new()
	row.position = Vector2(40, 620)
	row.add_theme_constant_override("separation", 8)
	add_child(row)
	for k in Roster.DRIVERS.size():
		var d: Dictionary = Roster.DRIVERS[k]
		var b := PRUI.card(row, Vector2(119, 170))
		PRUI.picture(b, Roster.art(d, "portrait"), Rect2(4, 4, 111, 128))
		var n := PRUI.label(b, (str(d.first) if str(d.first) != "" else str(d.last)).to_upper(), 17, "heavy", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		n.position = Vector2(0, 136)
		n.size = Vector2(119, 24)
		var idx := k
		b.focus_entered.connect(func(): _show(idx))
		b.pressed.connect(func(): _pick(idx))
		_cards.append(b)
	PRUI.hint_bar(self, [PRUI.A + ["Drive as them"], PRUI.B + ["Back"]])
	_cards[_i].grab_focus()
	_show(_i)
	var music := get_node_or_null("/root/Music")
	if music:
		music.play_track("menu")
		music.add_menu_sounds(self)


func _show(k: int) -> void:
	_i = k
	var d: Dictionary = Roster.DRIVERS[k]
	var vic := Roster.art(d, "victory")
	_pic.texture = vic
	_face.texture = Roster.art(d, "portrait")
	_name.text = Roster.full_name(d).to_upper()
	_arch.text = str(d.archetype).to_upper()
	_skill.text = "SKILL: %s   ·   %s" % [str(d.skill).to_upper(), str(d.bias).to_upper()]
	for c in _stats.get_children():
		c.queue_free()
	for s in [["Control", d.control], ["Drift", d.drift], ["Boost", d.boost], ["Speed", d.speed]]:
		PRUI.stat_row(_stats, s[0], s[1], 360)
	var bio := str(BIOS.get(d.id, ""))
	_bio.text = bio if bio != "" else str(d.blurb) + "\n\n(Full bio and story coming soon.)"
	_special.text = "BATTLESVILLE SPECIAL: " + str(BattleSpecials.NAMES.get(d.id, "—"))
	var names: Array[String] = []
	for id in d.cars:
		names.append(str(Garage.car(id).name))
	_cars.text = "CARS: " + ", ".join(names)
	_yours.text = "YOUR DRIVER" if k == Roster.selected else ""


func _pick(k: int) -> void:
	Roster.choose(k)
	var pool := Garage.pool_for(Roster.DRIVERS[k])
	if Garage.selected < 0 or not Garage.selected in pool:
		Garage.choose(pool[0])
		Garage.set_paint(Color(0, 0, 0, 0))
	Music.play_sfx("car_select")
	_show(k)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file("res://scenes/menu.tscn")
