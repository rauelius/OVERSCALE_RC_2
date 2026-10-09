extends Control
## The Soc-Car menu: the match (1v1, 2v2, 3v3 against the AI, or Practice),
## how good the AI is, and the arena (Trinity Stadium first; the other
## eleven from Rauel's doc are listed, in the works). You drive the driver
## and car chosen before this.

const ARENAS := [
	["Trinity Stadium", "res://scenes/soccar/trinity.tscn"],
	["Butternut Hollow Park", ""], ["Spartan's Field", ""], ["Middletown Industrial", ""],
	["Cresponia Coliseum", ""], ["Neo Canada", ""], ["Meriden Transfer Station", ""],
	["Mystic Aquarium", ""], ["VanDrek Observatory", ""], ["Wallingford Farm", ""],
	["Secret Temple", ""], ["East Haven Beaches", ""],
]
const SKILLS := [["ROOKIE", 0.35], ["PRO", 0.6], ["ALL-STAR", 0.9]]

var _skill_i := 1
var _skill_btn: Button


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.04, 0.05, 0.08)
	add_child(bg)
	PRUI.label(self, "SOC-CAR", 70, "display", PRUI.ORANGE).position = Vector2(40, 14)
	PRUI.label(self, "RC CAR SOCCER. FIVE MINUTES. HIT THE BALL INTO THEIR GOAL.", 20, "heavy", Color(1, 1, 1, 0.7)).position = Vector2(44, 94)
	var d := Roster.current()
	var who := PRUI.label(self, "%s  ·  %s" % [Roster.full_name(d), str(Garage.CARS[maxi(Garage.selected, 0)].name)], 22, "heavy", PRUI.AMBER, HORIZONTAL_ALIGNMENT_RIGHT)
	who.position = Vector2(1000, 40)
	who.size = Vector2(560, 30)
	for i in SKILLS.size():
		if is_equal_approx(float(SKILLS[i][1]), SocManager.skill):
			_skill_i = i
	var col := VBoxContainer.new()
	col.position = Vector2(40, 150)
	col.add_theme_constant_override("separation", 8)
	add_child(col)
	var buttons: Array[Button] = []
	for spec: Array in [["1 V 1", 1, false], ["2 V 2", 2, false], ["3 V 3", 3, false], ["PRACTICE", 1, true]]:
		var b := _row(col, str(spec[0]), "you and %s against %s" % ["the AI" if int(spec[1]) == 1 else "%d AI" % (int(spec[1]) - 1), "%d AI" % int(spec[1])] if not bool(spec[2]) else "just you and the ball: unlimited boost, set-up shots")
		var n := int(spec[1])
		var pr := bool(spec[2])
		b.pressed.connect(func(): _start(n, pr))
		buttons.append(b)
	_skill_btn = _row(col, "AI: " + str(SKILLS[_skill_i][0]), "press to change: rookie, pro, all-star")
	_skill_btn.pressed.connect(func():
		_skill_i = (_skill_i + 1) % SKILLS.size()
		SocManager.skill = float(SKILLS[_skill_i][1])
		(_skill_btn.get_child(0) as Label).text = "AI: " + str(SKILLS[_skill_i][0]))
	buttons.append(_skill_btn)
	SocManager.skill = float(SKILLS[_skill_i][1])
	# The arenas.
	var al := PRUI.label(self, "ARENAS", 24, "heavy", PRUI.AMBER)
	al.position = Vector2(1000, 150)
	for i in ARENAS.size():
		var built: bool = str(ARENAS[i][1]) != "" and ResourceLoader.exists(str(ARENAS[i][1]))
		var l := PRUI.label(self, "%2d  %s%s" % [i + 1, str(ARENAS[i][0]).to_upper(), "" if built else "   ·  in the works"], 20, "heavy", Color.WHITE if built else Color(1, 1, 1, 0.35))
		l.position = Vector2(1000, 190 + i * 34)
	buttons[0].grab_focus()
	PRUI.hint_bar(self, [PRUI.A + ["Start"], PRUI.B + ["Back"]])
	var music := get_node_or_null("/root/Music")
	if music:
		music.play_track("menu")


func _row(parent: Node, title: String, info: String) -> Button:
	var row := Button.new()
	row.custom_minimum_size = Vector2(900, 74)
	row.add_theme_stylebox_override("normal", PRUI.box(Color(1, 1, 1, 0.03), Color(0, 0, 0, 0), 0, 0.0, 4))
	for st in ["hover", "focus", "pressed"]:
		row.add_theme_stylebox_override(st, PRUI.box(Color(1, 0.46, 0.07, 0.25), PRUI.ORANGE, 2, 0.0, 4))
	parent.add_child(row)
	var n := PRUI.label(row, title, 34, "heavy", Color.WHITE)
	n.position = Vector2(18, 14)
	var l2 := PRUI.label(row, info, 19, "medium", PRUI.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	l2.position = Vector2(300, 26)
	l2.size = Vector2(580, 30)
	return row


func _start(n: int, pr: bool) -> void:
	SocManager.team_size = n
	SocManager.practice = pr
	get_tree().change_scene_to_file(str(ARENAS[0][1]))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file("res://scenes/driver_select.tscn")
