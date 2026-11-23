extends Control
## End of a Grand Prix: the final standings, your trophy (gold, silver or
## bronze) with the champion's victory pose, or your driver's defeat pose if
## you finished outside the top three.

var _buttons: Array[Button] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var cup := GrandPrix.current_cup()
	var standings := GrandPrix.standings()
	var rank := GrandPrix.player_rank()
	GrandPrix.finish_cup()

	var black := ColorRect.new()
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	black.color = Color(0.03, 0.03, 0.035)
	add_child(black)
	var bg := TextureRect.new()
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.texture = TrackCatalog.background(TrackCatalog.find(str(cup.tracks[4])))
	bg.modulate = Color(0.35, 0.35, 0.4)
	add_child(bg)

	var title := PRUI.label(self, str(cup.name).to_upper() + "  ·  FINAL STANDINGS  ·  " + RaceDifficulty.label(), 52, "display", PRUI.ORANGE)
	title.position = Vector2(40, 20)
	var me := Roster.current()
	var verdict := ""
	var who := "YOU"
	if Players.multi() and rank - 1 < standings.size():
		who = GrandPrix.display_name(str(standings[rank - 1].id)).to_upper()
	if rank <= 3:
		verdict = "%s TROPHY!  %s FINISHED %s" % [GrandPrix.trophy_name(rank), who, RaceHUD.ordinal(rank).to_upper()]
	else:
		verdict = "%s FINISHED %s" % [who, RaceHUD.ordinal(rank).to_upper()]
	var v := PRUI.label(self, verdict, 34, "display", Color(1.0, 0.82, 0.25) if rank <= 3 else Color(0.6, 0.78, 1.0))
	v.position = Vector2(44, 88)

	# Left: the champion's victory pose (you, if you won) or your defeat pose.
	# (Oct 20: their cute pixel sprite celebrating, or sad; PixelActor.)
	var pic := PixelActor.new()
	pic.position = Vector2(40, 150)
	pic.size = Vector2(520, 600)
	add_child(pic)
	var caption := PRUI.label(self, "", 30, "display", PRUI.ORANGE, HORIZONTAL_ALIGNMENT_CENTER)
	caption.position = Vector2(40, 752)
	caption.size = Vector2(520, 40)
	var winner: String = standings[0].id
	if rank > 3 and PixelActor.has_driver(str(me.get("id", ""))):
		if pic.set_driver(str(me.id)):
			pic.play_then("defeat", "defeat_2")
		caption.text = "NOT THIS TIME..."
		caption.add_theme_color_override("font_color", Color(0.6, 0.78, 1.0))
	else:
		var wid: String = str(me.get("id", "")) if winner == "you" else winner
		if GrandPrix.is_human(winner) and winner != "you":
			wid = str(Roster.DRIVERS[int(Players.slots[int(winner.substr(1)) - 1].driver)].id)
		if pic.set_driver(wid):
			pic.play_then("victory", "victory_dance")
		caption.text = "CHAMPION: " + (GrandPrix.display_name(winner).to_upper() if winner != "you" else "YOU!")
		# (Nov 5, Rauel) Won with Casandra or Vincenzo: their secret driver joins.
		if GrandPrix.is_human(winner):
			var joined := Roster.cup_won(wid)
			if joined != "":
				var jd := Roster.driver(joined)
				var jn := (str(jd.first) + " " + str(jd.last)).strip_edges().to_upper()
				var j := PRUI.label(self, "SECRET DRIVER UNLOCKED: " + jn, 26, "display", Color(1.0, 0.82, 0.25), HORIZONTAL_ALIGNMENT_CENTER)
				j.position = Vector2(40, 796)
				j.size = Vector2(520, 40)

	# Right: the table.
	var p := PRUI.panel(self, Rect2(620, 150, 900, 600), Color(0.04, 0.04, 0.05, 0.85), Color(1, 1, 1, 0.1))
	for i in standings.size():
		var r: Dictionary = standings[i]
		var mine := GrandPrix.is_human(str(r.id))
		var nem := str(r.id) == GrandPrix.nemesis
		var col := PRUI.ORANGE if mine else (Color(1.0, 0.45, 0.45) if nem else Color(1, 1, 1, 0.9))
		if i < 3 and not mine:
			col = [Color(1.0, 0.82, 0.25), Color(0.82, 0.86, 0.92), Color(0.85, 0.52, 0.28)][i]
		var a := PRUI.label(p, "%2d.   %s%s" % [i + 1, r.name, "   (NEMESIS)" if nem else ""], 28, "heavy", col)
		a.position = Vector2(40, 20 + i * 46)
		var b := PRUI.label(p, "%d PTS" % int(r.points), 28, "heavy", col, HORIZONTAL_ALIGNMENT_RIGHT)
		b.position = Vector2(640, 20 + i * 46)
		b.size = Vector2(220, 40)

	var row := HBoxContainer.new()
	row.position = Vector2(620, 776)
	row.add_theme_constant_override("separation", 20)
	add_child(row)
	var idx := GrandPrix.cup
	var specs: Array = [["RACE THIS CUP AGAIN", func():
				# (Nov 18) The difficulty first (set for the whole cup).
				var tree := get_tree()
				RaceDifficulty.pick_then(tree, func():
					GrandPrix.start(idx)
					tree.change_scene_to_file(TrackCatalog.scene_path(TrackCatalog.find(GrandPrix.track_id()))))],
			["CUP SELECT", func(): get_tree().change_scene_to_file("res://scenes/grand_prix_select.tscn")],
			["MAIN MENU", func():
				GrandPrix.active = false
				load("res://scripts/menu.gd").call("go_main", get_tree())]]
	if StoryRacing.active:
		# (Story Mode, Oct 31: a trophy opens the cup's boss race.)
		specs = [["STORY: CONTINUE  »" if rank <= StoryRacing.PASS_RANK else "STORY: CONTINUE", func(): StoryRacing.after_cup(rank)],
			["MAIN MENU", func(): StoryRacing.quit(true)]]
	for spec in specs:
		var btn := PRUI.menu_button(row, str(spec[0]), 290.0)
		btn.add_theme_font_size_override("font_size", 26)
		btn.pressed.connect(spec[1])
		_buttons.append(btn)
	for i in _buttons.size():
		_buttons[i].focus_neighbor_left = _buttons[i].get_path_to(_buttons[posmod(i - 1, _buttons.size())])
		_buttons[i].focus_neighbor_right = _buttons[i].get_path_to(_buttons[(i + 1) % _buttons.size()])
	_buttons[0 if StoryRacing.active else 1].grab_focus()
	var music := get_node_or_null("/root/Music")
	if music:
		music.play_mode("racing")   # (Nov 21, Rauel: racing's menu song)
		music.add_menu_sounds(self)
		if rank <= 3:
			music.play_sfx("finish")
