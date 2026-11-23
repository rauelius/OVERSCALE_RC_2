extends Control
## Music Lounge's first screen (Oct 18, Rauel: "It should allow the player to
## pick a character. For the ones that don't have animations yet, just don't
## include them ... we can just use their 2D model here"): who leads the
## band. Everyone the player has with a 3D model (RhythmStage3D.players(),
## Nov 2: all of them) as portrait cards; the highlighted one's headshot,
## big, on the left.
## A picks them (RhythmSession.lead_id) and goes on to the songs; B goes
## back to the main menu.

const CARD := Vector2(132, 166)   # (6 x 3: all 18 drivers, Nov 2)

var _ids: Array = []
var _cards: Array[Button] = []
var _current := ""
var _preview: TextureRect
var _name: Label
var _turn := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	RhythmInput.ensure_actions()
	var bg := ColorRect.new()
	bg.color = Color(0.045, 0.035, 0.07)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	# The stage curtain behind, dimmed.
	var curtain := TextureRect.new()
	curtain.texture = load("res://assets/rhythm/stage/backdrop.webp")
	curtain.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	curtain.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	curtain.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	curtain.modulate = Color(0.45, 0.4, 0.5)
	curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(curtain)

	# (Nov 6, Rauel) With 2-4 people (the join screen), each picks in turn,
	# P1 first; only their controller works the cards meanwhile.
	_turn = Players.picking if Players.count() > 1 else 0
	if Players.count() > 1:
		if _turn == 0:
			RhythmSession.people = []
		Players.lock_menus_to(int(Players.slots[_turn].device))
	RhythmSession.lounge_header(self, ("P%d: WHO'S PLAYING?" % (_turn + 1)) if Players.count() > 1 else "WHO'S PLAYING?")

	# The highlighted player, big, on a spotlight.
	var spot := ColorRect.new()
	spot.position = Vector2(60, 220)
	spot.size = Vector2(600, 560)
	spot.material = _spot_material()
	spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(spot)
	_preview = TextureRect.new()
	_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	_preview.position = Vector2(150, 250)
	_preview.size = Vector2(420, 460)
	_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_preview)
	_name = PRUI.label(self, "", 44, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	_name.position = Vector2(60, 730)
	_name.size = Vector2(600, 56)

	# The cards.
	_ids = RhythmStage3D.players()
	var grid := GridContainer.new()
	grid.columns = 6
	grid.position = Vector2(712, 160)
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	add_child(grid)
	for id in _ids:
		_cards.append(_card(grid, str(id)))
	PRUI.hint_bar(self, [PRUI.A + ["Play as them"], PRUI.B + ["Back"]])
	var music := get_node_or_null("/root/Music")
	if music:
		music.play_track(music.mode_song)   # (Nov 21: the mode you came from; Nov 23: back after the song list)
		music.add_menu_sounds(self)
	if _ids.is_empty():
		return
	# Start on the last pick, else your driver, else the first.
	var start := _ids.find(RhythmSession.lead_id)
	if start < 0 or not Edition.driver_allowed(str(_ids[start])):
		start = _ids.find(str(Roster.current().get("id", "")))
	while start >= 0 and start < _ids.size() - 1 and not Edition.driver_allowed(str(_ids[start])):
		start += 1
	_cards[maxi(start, 0)].grab_focus()


func _card(parent: Node, id: String) -> Button:
	var d: Dictionary = Roster.driver(id)
	var b := PRUI.card(parent, CARD)
	var pic := PRUI.picture(b, Roster.art(d, "portrait"), Rect2(Vector2(4, 4), Vector2(CARD.x - 8, CARD.x - 8)))
	var n := PRUI.label(b, (str(d.first) if str(d.get("first", "")) != "" else str(d.last)).to_upper(), 17, "display", Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	n.position = Vector2(0, CARD.x - 2)
	n.size = Vector2(CARD.x, 34)
	b.focus_entered.connect(func(): _show(id))
	b.pressed.connect(func(): _pick(id))
	# The Demo's four drivers only (Oct 18); the rest still play in the band.
	if not Edition.driver_allowed(id):
		pic.modulate = Color(0.32, 0.32, 0.36)
		PRUI.tab(b, "FULL GAME", Vector2(CARD.x - 112, 6), 13)
	return b


func _show(id: String) -> void:
	if id == _current:
		return
	_current = id
	_preview.texture = Roster.art(Roster.driver(id), "portrait")
	_name.text = Roster.full_name(Roster.driver(id)).to_upper()


func _pick(id: String) -> void:
	if not Edition.driver_allowed(id):
		Music.play_sfx("deny")
		return
	if Players.count() > 1:
		# Not someone already picked by another player.
		for p in RhythmSession.people:
			if str(p.driver) == id:
				Music.play_sfx("deny")
				return
		RhythmSession.people.append({"device": int(Players.slots[_turn].device), "driver": id, "difficulty": RhythmSession.difficulty})
		if _turn == 0:
			RhythmSession.lead_id = id
		Music.play_sfx("car_select")
		DriverVoice.say(id, "select")   # (Nov 23, Rauel Q13-14: as in racing)
		Players.picking = _turn + 1
		if Players.picking < Players.count():
			get_tree().reload_current_scene()
		else:
			Players.lock_menus_to(null)
			get_tree().change_scene_to_file(RhythmSession.DEV_SCENE)
		return
	RhythmSession.people = []
	RhythmSession.lead_id = id
	Music.play_sfx("car_select")
	DriverVoice.say(id, "select")   # (Nov 23, Rauel Q13-14: as in racing)
	get_tree().change_scene_to_file(RhythmSession.DEV_SCENE)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		# (Nov 6) Back a turn, or (P1) to the join screen.
		if Players.count() > 1 and _turn > 0:
			RhythmSession.people.resize(_turn - 1)
			Players.picking = _turn - 1
			get_tree().reload_current_scene()
			return
		Players.lock_menus_to(null)
		if load("res://scripts/ui/player_join.gd").get("music"):
			get_tree().change_scene_to_file("res://scenes/player_join.tscn")
			return
		RhythmSession.to_lounge_menu(get_tree())   # (Nov 5: back to the Music Lounge's menu)


## A soft spotlight on the floor behind the player.
func _spot_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = """
shader_type canvas_item;
void fragment() {
	vec2 p = (UV - vec2(0.5, 0.62)) * vec2(1.0, 1.6);
	float a = smoothstep(0.5, 0.0, length(p)) * 0.55;
	COLOR = vec4(1.0, 0.85, 0.6, a);
}
"""
	m.shader = sh
	return m
