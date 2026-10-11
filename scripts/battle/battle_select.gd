extends Control
## Battlesville's arena select: the eight-arena tournament in the doc's
## order (which are built so far, wins in each), and the match type (free
## for all / team battle). You drive the driver and car chosen on the main
## menu; your driver's special is shown.

const ARENAS := [
	{"id": "rooftop", "name": "Meriden Square Mall", "title": "Condemned", "scene": "res://scenes/battle/rooftop.tscn"},
	{"id": "missile_site", "name": "Meshomasic Missile Site", "title": "Suicide Slide", "scene": "res://scenes/battle/missile_site.tscn"},
	{"id": "washington_park", "name": "Washington Park", "title": "Monumental Disaster", "scene": "res://scenes/battle/washington_park.tscn"},
	{"id": "trailer_park", "name": "Groton Trailer Park", "title": "Fire Walk", "scene": "res://scenes/battle/trailer_park.tscn"},
	{"id": "hartford", "name": "Hartford", "title": "The Big Leap", "scene": "res://scenes/battle/hartford.tscn"},
	{"id": "powder_ridge", "name": "Powder Ridge", "title": "The Drop Zone", "scene": "res://scenes/battle/powder_ridge.tscn"},
	{"id": "daffodil", "name": "Meriden Daffodil Festival", "title": "Field of Screams", "scene": "res://scenes/battle/daffodil.tscn"},
	{"id": "heitmann", "name": "Ward Heitmann House Museum", "title": "Hong Kong Krunch", "scene": "res://scenes/battle/heitmann.tscn"},
]

var _mode_label: Label


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.05, 0.04, 0.04)
	add_child(bg)
	PRUI.label(self, "BATTLESVILLE", 70, "display", PRUI.ORANGE).position = Vector2(40, 14)
	PRUI.label(self, "FOUR CARS. NO RESPAWNS. LAST ONE RUNNING WINS.", 20, "heavy", Color(1, 1, 1, 0.7)).position = Vector2(44, 94)
	var d := Roster.current()
	var who := PRUI.label(self, "%s  ·  %s" % [Roster.full_name(d), str(Garage.CARS[maxi(Garage.selected, 0)].name)], 22, "heavy", PRUI.AMBER, HORIZONTAL_ALIGNMENT_RIGHT)
	who.position = Vector2(1000, 30)
	who.size = Vector2(560, 30)
	var sp := PRUI.label(self, "SPECIAL: %s" % BattleSpecials.name_of(str(d.get("id", ""))), 20, "heavy", Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_RIGHT)
	sp.position = Vector2(1000, 62)
	sp.size = Vector2(560, 28)
	_mode_label = PRUI.label(self, "", 22, "heavy", Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	_mode_label.position = Vector2(1000, 94)
	_mode_label.size = Vector2(560, 30)
	_show_mode()
	var col := VBoxContainer.new()
	col.position = Vector2(40, 150)
	col.add_theme_constant_override("separation", 6)
	add_child(col)
	var first: Button = null
	for i in ARENAS.size():
		var a: Dictionary = ARENAS[i]
		var built: bool = a.scene != "" and ResourceLoader.exists(a.scene)
		var rec := BattleManager.progress(a.id)
		var row := Button.new()
		row.custom_minimum_size = Vector2(1520, 70)
		row.add_theme_stylebox_override("normal", PRUI.box(Color(1, 1, 1, 0.03), Color(0, 0, 0, 0), 0, 0.0, 4))
		for st in ["hover", "focus", "pressed"]:
			row.add_theme_stylebox_override(st, PRUI.box(Color(1, 0.46, 0.07, 0.25), PRUI.ORANGE, 2, 0.0, 4))
		col.add_child(row)
		var n := PRUI.label(row, "%d   %s" % [i + 1, str(a.name).to_upper()], 30, "heavy", Color.WHITE if built else Color(1, 1, 1, 0.35))
		n.position = Vector2(18, 8)
		var t := PRUI.label(row, str(a.title), 18, "medium", PRUI.AMBER if built else Color(1, 1, 1, 0.3))
		t.position = Vector2(64, 42)
		var info := ("WINS %d  ·  BEST %d WRECKS IN A ROUND" % [int(rec.get("wins", 0)), int(rec.get("best_kills", 0))]) if built else "IN THE WORKS"
		var l2 := PRUI.label(row, info, 20, "medium", PRUI.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
		l2.position = Vector2(760, 22)
		l2.size = Vector2(740, 30)
		if built:
			var scene: String = a.scene
			row.pressed.connect(func(): get_tree().change_scene_to_file(scene))
			if first == null:
				first = row
		else:
			row.disabled = true
	if first:
		first.grab_focus()
	PRUI.hint_bar(self, [PRUI.A + ["Fight"], PRUI.X + ["Free for all / team battle"], PRUI.B + ["Back"]])
	var music := get_node_or_null("/root/Music")
	if music:
		music.play_track("bv_menu")


func _show_mode() -> void:
	_mode_label.text = "MATCH: " + ("TEAM BATTLE (2 v 2)" if BattleManager.match_mode == "teams" else "FREE FOR ALL")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file("res://scenes/driver_select.tscn")   # (back to the car)
	elif event.is_action_pressed("dump_item") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_X):
		get_viewport().set_input_as_handled()
		BattleManager.match_mode = "ffa" if BattleManager.match_mode == "teams" else "teams"
		_show_mode()
