extends Control
## Records: your best lap and best total on every track (time trials save
## them; races don't).

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.045, 0.04, 0.045)
	add_child(bg)
	var t1 := PRUI.label(self, "RECORDS", 70, "display", PRUI.ORANGE)
	t1.position = Vector2(40, 14)
	PRUI.label(self, "B E S T   T I M E S   F R O M   T I M E   T R I A L S", 20, "heavy", Color(1, 1, 1, 0.7)).position = Vector2(44, 94)

	var panel := PRUI.panel(self, Rect2(40, 140, 1520, 680))
	var head := HBoxContainer.new()
	head.position = Vector2(24, 14)
	panel.add_child(head)
	for spec in [["TRACK", 520], ["PLACE", 360], ["LAPS", 140], ["BEST LAP", 220], ["BEST TOTAL", 220]]:
		var l := PRUI.label(head, spec[0], 20, "heavy", PRUI.AMBER)
		l.custom_minimum_size.x = spec[1]
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(12, 50)
	scroll.size = Vector2(1496, 620)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	panel.add_child(scroll)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	scroll.add_child(col)
	var first: Button = null
	for t in TrackCatalog.TRACKS:
		if not TrackCatalog.is_built(t):
			continue
		var rec := Records.load_track(t.id)
		var row := Button.new()
		row.custom_minimum_size = Vector2(1470, 40)
		row.add_theme_stylebox_override("normal", PRUI.box(Color(1, 1, 1, 0.02), Color(0, 0, 0, 0), 0, 0.0, 3))
		for st in ["hover", "focus", "pressed"]:
			row.add_theme_stylebox_override(st, PRUI.box(Color(1, 0.46, 0.07, 0.25), PRUI.ORANGE, 2, 0.0, 3))
		row.mouse_entered.connect(func(): row.grab_focus())
		col.add_child(row)
		var h := HBoxContainer.new()
		h.position = Vector2(12, 4)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(h)
		var lap := Records.format_time(rec.best_lap) if int(t.laps) > 0 else "—"
		for spec in [[str(t.name).to_upper(), 520, "display", 26], [str(t.place), 360, "medium", 22], [TrackCatalog.laps_text(t), 140, "medium", 22], [lap, 220, "heavy", 24], [Records.format_time(rec.best_total), 220, "heavy", 24]]:
			var l := PRUI.label(h, spec[0], spec[3], spec[2])
			l.custom_minimum_size.x = spec[1]
		if first == null:
			first = row
	if first:
		first.grab_focus()
	PRUI.hint_bar(self, [PRUI.B + ["Back"]])
	var music := get_node_or_null("/root/Music")
	if music:
		music.play_track("menu")
		music.add_menu_sounds(self)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		get_tree().change_scene_to_file("res://scenes/menu.tscn")
