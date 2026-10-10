extends Control
## Basher Park's level select: the nine parks in order, what you've done in
## each (best run, letters, laptops, goals), and which are built so far.
## You drive the driver and car chosen on the main menu.

const LEVELS := [
	{"id": "airport", "name": "Meriden Markham Municipal Airport", "target": 10000, "scene": "res://scenes/basher/airport.tscn"},
	{"id": "high_school", "name": "Meriden Spartans High School", "target": 15000, "scene": "res://scenes/basher/high_school.tscn"},
	{"id": "mall", "name": "Meriden Square Mall", "target": 20000, "scene": "res://scenes/basher/mall.tscn"},
	{"id": "meriden_skatepark", "name": "Meriden Skatepark", "target": 25000, "scene": "res://scenes/basher/meriden_skatepark.tscn"},
	{"id": "east_haven", "name": "East Haven", "target": 30000, "scene": "res://scenes/basher/east_haven.tscn"},
	{"id": "daffodil", "name": "Daffodil Festival", "target": 35000, "scene": "res://scenes/basher/daffodil.tscn"},
	{"id": "cheshire_skatepark", "name": "Cheshire Skatepark", "target": 40000, "scene": "res://scenes/basher/cheshire_skatepark.tscn"},
	{"id": "orange", "name": "Streets of Orange", "target": 45000, "scene": "res://scenes/basher/orange.tscn"},
	{"id": "twain", "name": "The Mark Twain House and Museum", "target": 50000, "scene": "res://scenes/basher/twain.tscn"},
]


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.045, 0.04, 0.045)
	add_child(bg)
	PRUI.label(self, "BASHER PARK", 70, "display", PRUI.ORANGE).position = Vector2(40, 14)
	PRUI.label(self, "FIVE MINUTES. FLIPS, ROLLS, SPINS, RAILS AND LIPS. LAND IT TO BANK IT.", 20, "heavy", Color(1, 1, 1, 0.7)).position = Vector2(44, 94)
	var d := Roster.current()
	var who := PRUI.label(self, "%s  ·  %s" % [Roster.full_name(d), str(Garage.CARS[maxi(Garage.selected, 0)].name)], 22, "heavy", PRUI.AMBER, HORIZONTAL_ALIGNMENT_RIGHT)
	who.position = Vector2(1000, 40)
	who.size = Vector2(560, 30)
	var col := VBoxContainer.new()
	col.position = Vector2(40, 140)
	col.add_theme_constant_override("separation", 6)
	add_child(col)
	var first: Button = null
	for i in LEVELS.size():
		var lv: Dictionary = LEVELS[i]
		var built: bool = lv.scene != "" and ResourceLoader.exists(lv.scene)
		var rec := StuntManager.progress(lv.id)
		var row := Button.new()
		row.custom_minimum_size = Vector2(1520, 66)
		row.add_theme_stylebox_override("normal", PRUI.box(Color(1, 1, 1, 0.03), Color(0, 0, 0, 0), 0, 0.0, 4))
		for st in ["hover", "focus", "pressed"]:
			row.add_theme_stylebox_override(st, PRUI.box(Color(1, 0.46, 0.07, 0.25), PRUI.ORANGE, 2, 0.0, 4))
		col.add_child(row)
		var n := PRUI.label(row, "%d   %s" % [i + 1, lv.name.to_upper()], 30, "heavy", Color.WHITE if built else Color(1, 1, 1, 0.35))
		n.position = Vector2(18, 14)
		var info := ""
		if built:
			var goals: Dictionary = rec.get("goals", {})
			info = "BEST %s  ·  TARGET %s  ·  LETTERS %d/6  ·  LAPTOPS %d/3  ·  GOALS %d/%d" % [
				StuntHUD._commas(int(rec.get("best", 0))), StuntHUD._commas(int(lv.target)),
				(rec.get("letters", []) as Array).size(), (rec.get("laptops", []) as Array).size(),
				goals.size(), 3 if i < 2 else 4]
		else:
			info = "IN THE WORKS"
		var l2 := PRUI.label(row, info, 20, "medium", PRUI.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
		l2.position = Vector2(760, 22)
		l2.size = Vector2(740, 30)
		if built:
			var scene: String = lv.scene
			row.pressed.connect(func(): get_tree().change_scene_to_file(scene))
			if first == null:
				first = row
		else:
			row.disabled = true
	if first:
		first.grab_focus()
	PRUI.hint_bar(self, [PRUI.A + ["Start the run"], PRUI.B + ["Back"]])
	var music := get_node_or_null("/root/Music")
	if music:
		music.play_track("menu")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file("res://scenes/driver_select.tscn")   # (back to the car)
